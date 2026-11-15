{
  # This is our input set, it contains the channels we will construct the flake from.
  inputs = {
    # Flake-utils allows us to easily support multiple architectures.
    flake-utils.url = "github:numtide/flake-utils";
    # Naersk is a zero-configuration zero-codegen solution to packaging Rust.
    naersk.url = "github:nix-community/naersk";
    # Nixpkgs is the main package repo for Nix, we will use it to bring in all of our
    # libraries and tools.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  # This is the output set, Nix and other Flakes will be able to consume the attributes
  # in the output set.
  outputs = { self, flake-utils, naersk, nixpkgs }:
    # We wrap the entire output set in this flake-utils function, which builds the flake
    # for each architecture type supported by nix.
    flake-utils.lib.eachDefaultSystem (system:
      let
        # This sets up nixpkgs, where we will pull our dependencies from
        pkgs = (import nixpkgs) {
          # You can insert overlays here by calling `inherit system overlays;`
          inherit system;
        };

        # This sets up naersk, which we will use later.
        naersk' = pkgs.callPackage naersk { };

        # Release-please bumps the version in Cargo.toml; the package takes it from there.
        cargoToml = builtins.fromTOML (builtins.readFile ./Cargo.toml);

        # Here we can add non-rust dependencies that our program requires *at run time*.
        buildInputs = with pkgs; [

        ];

        # here we can add non-rust dependencies that our program requires *at build time*.
        nativeBuildInputs = with pkgs; [

        ];

        # Builds the crate with naersk; `args` override the defaults (e.g. `mode`).
        crate = args: naersk'.buildPackage ({
          # Naersk will look for a `Cargo.toml` in this directory
          src = ./.;
          inherit (cargoToml.package) version;
          # Our buildinputs from above are specified here
          inherit nativeBuildInputs buildInputs;
        } // args);
      in
      {
        # Build this with `nix build`, run it with `nix run`
        packages = rec {
          app = crate { };
          container = pkgs.dockerTools.buildImage
            {
              name = "app";
              config = {
                entrypoint = [ "${app}/bin/app" ];
              };
            };
          default = app;
        };

        # Run all of these with `nix flake check`, or one with e.g.
        # `nix build .#checks.x86_64-linux.vm -L`. CI runs `nix flake check` on every PR.
        checks = {
          clippy = crate {
            mode = "clippy";
            cargoBuildOptions = opts: opts ++ [ "--all-targets" ];
          };
          fmt = pkgs.runCommand "app-fmt" { nativeBuildInputs = [ pkgs.rustfmt ]; } ''
            rustfmt --check --edition ${cargoToml.package.edition} $(find ${./.} -name '*.rs')
            touch $out
          '';
          unit = crate { mode = "test"; };
        } // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          # Full-stack integration tests run in NixOS VMs; see nix/tests/vm.nix.
          vm = import ./nix/tests/vm.nix {
            inherit pkgs;
            package = self.packages.${system}.default;
            binName = cargoToml.package.name;
          };
        };

        # This will be entered by direnv, or by manually running `nix shell`. This ensures
        # that our development environment will have all the correct tools at the correct
        # version for this project.
        devShells.default = pkgs.mkShell {
          # Here we add any tools that we want in our dev-shell but aren't required to build
          # our application.
          nativeBuildInputs = with pkgs;
            [
              nixpkgs-fmt
              cmake
              rustc
              cargo
              clippy
              rustfmt
            ] ++ buildInputs ++ nativeBuildInputs;
          # The above line merges our buildInputs into the devshell, so we have them when
          # using cargo tools from inside our devshell.
        };
      }
    );
}
