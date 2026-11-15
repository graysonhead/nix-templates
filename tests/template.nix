# Smoke test for a flake template.
#
# Boots a VM with no network access, instantiates the template with
# `nix flake init`, builds it, runs the result and checks what it prints, then
# runs the template-specific `script` (its checks, its dev shell, ...).
#
# Everything the VM needs is preloaded into its store from the host: the
# template's locked inputs (taken from its own flake.lock, so we test exactly
# what users get) plus the build-time closure of its package, its dev shell and
# whatever else `preload` names. Those derivations themselves are NOT
# preloaded, so the VM really has to build them.
{ pkgs
, self
, nixpkgs
, flake-compat
, # Attribute name under `templates` in this flake
  template
, # Binary in the package's bin/ to run
  binName
, # Text the built binary is expected to print, or null to skip running it here
  expectedOutput ? null
, # templateFlake -> derivations the VM builds, beyond the package and dev shell
  preload ? _: [ ]
, # Extra NixOS configuration for the VM
  machine ? { }
, # templateFlake -> Python test script run after the package is built
  script ? _: ""
}:
let
  inherit (pkgs) lib;
  inherit (pkgs.stdenv.hostPlatform) system;

  src = self.templates.${template}.path;

  # Evaluate the template on the host using its own flake.lock
  templateFlake = (import flake-compat { inherit src; }).defaultNix;
  package = templateFlake.packages.${system}.default;
  devShell = templateFlake.devShells.${system}.default;
  # `nix develop` uses bashInteractive from the flake's own nixpkgs
  bashInteractive = templateFlake.inputs.nixpkgs.legacyPackages.${system}.bashInteractive;

  # Source trees for every node in the template's lock file, so the VM can
  # resolve its inputs without fetching anything
  lock = lib.importJSON (src + "/flake.lock");
  lockedSources = lib.mapAttrsToList
    (_: node: (builtins.fetchTree node.locked).outPath)
    (removeAttrs lock.nodes [ lock.root ]);
in
pkgs.testers.runNixOSTest {
  name = "template-${template}";

  nodes.machine = {
    imports = [ machine ];

    virtualisation = {
      memorySize = 4096;
      diskSize = 16384;
      cores = 4;
      writableStore = true;
      additionalPaths = lockedSources ++ bashInteractive.all ++ [
        # Needed to evaluate `templates` from this flake
        self.outPath
        nixpkgs.outPath
      ] ++ map (drv: drv.inputDerivation) ([ package devShell ] ++ preload templateFlake);
    };

    nix.settings = {
      experimental-features = [ "nix-command" "flakes" ];
      substituters = lib.mkForce [ ];
    };

    environment.systemPackages = [ pkgs.git ];
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")

    with subtest("nix flake init"):
        machine.succeed("mkdir /project")
        machine.succeed("cd /project && nix flake init --offline -t path:${self.outPath}#${template}")

    with subtest("nix build"):
        machine.succeed("cd /project && nix build --offline -L")
        # `result`, or `result-bin` for a package's `bin` output
        machine.succeed("test -x /project/result*/bin/${binName}")
  '' + lib.optionalString (expectedOutput != null) ''

    with subtest("the package runs"):
        output = machine.succeed("/project/result*/bin/${binName}")
        assert "${expectedOutput}" in output, f"unexpected output: {output!r}"
  '' + script templateFlake;
}
