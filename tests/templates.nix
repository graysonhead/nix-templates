# What tests/template.nix checks for each template, by template name.
{ nixpkgs, system }:
let
  # The template's own checks that can run inside the VM: everything but the
  # nested `vm` test, which the top-level flake runs on the host instead
  naerskChecks = [ "clippy" "fmt" "unit" ];
  naersk = binName: {
    inherit binName;
    expectedOutput = "Hello, world!";
    preload = templateFlake: map (n: templateFlake.checks.${system}.${n}) naerskChecks;
    script = _: ''

      with subtest("the template's checks pass"):
          machine.succeed("cd /project && nix build --offline -L ${
            toString (map (n: ".#checks.${system}.${n}") naerskChecks)
          }")

      with subtest("the dev shell builds the project"):
          machine.succeed("cd /project && nix develop --offline -c cargo build --offline")
    '';
  };
in
{
  rust-naersk = naersk "app";
  rust-naersk-nightly = naersk "naersk-nightly";

  rust-cargo2nix = {
    binName = "changeme";
    expectedOutput = "Hello world";
    script = _: ''

      with subtest("the committed Cargo.nix is what cargo2nix generates"):
          machine.succeed("cd /project && nix develop --offline -c cargo2nix --locked --stdout > /tmp/Cargo.nix")
          machine.succeed("diff -u /project/Cargo.nix /tmp/Cargo.nix")
    '';
  };

  python-poetry = {
    binName = "changeme";
    expectedOutput = "Hello, world!";
    script = _: ''

      with subtest("the dev shell runs the tests"):
          machine.succeed("cd /project && nix develop --offline -c python -m pytest")
    '';
  };

  # A game needs a display: log alice into X and check the window stays up
  rust-bevy = {
    binName = "bevy_template";
    machine = {
      imports = [
        "${nixpkgs}/nixos/tests/common/x11.nix"
        "${nixpkgs}/nixos/tests/common/user-account.nix"
      ];
      test-support.displayManager.auto.user = "alice";
      # Mesa's software Vulkan (lavapipe) for wgpu
      hardware.graphics.enable = true;
    };
    script = _: ''

      with subtest("the game opens a window and keeps running"):
          machine.wait_for_x()
          machine.succeed("xauth merge ~alice/.Xauthority")
          machine.succeed(
              "su - alice -c 'DISPLAY=:0 /project/result*/bin/bevy_template > /tmp/bevy.log 2>&1 &'"
          )
          machine.wait_for_window("bevy_template")
          machine.sleep(10)
          print(machine.succeed("cat /tmp/bevy.log"))
          machine.succeed("pgrep -x bevy_template")
          machine.screenshot("bevy")

      with subtest("the dev shell has the toolchain"):
          machine.succeed("cd /project && nix develop --offline -c cargo --version")
    '';
  };
}
