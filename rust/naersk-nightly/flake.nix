{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    naersk.url = "github:nix-community/naersk";
    rust-overlay.url = "github:oxalica/rust-overlay";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, flake-utils, naersk, nixpkgs, rust-overlay }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = (import nixpkgs) {
          inherit system overlays;
        };

        # This sets up the rust suite, automatically selecting the latest nightly version
        toolchain = pkgs.rust-bin.selectLatestNightlyWith
          (toolchain: toolchain.default.override {
            extensions = [ "rust-src" "clippy" ];
          });
        naersk' = pkgs.callPackage naersk {
          cargo = toolchain;
          rustc = toolchain;
        };

        # Release-please bumps the version in Cargo.toml; the package takes it from there.
        cargoToml = builtins.fromTOML (builtins.readFile ./Cargo.toml);

        buildInputs = with pkgs; [
        ];
        nativeBuildInputs = [
          toolchain
        ];

        # Builds the crate with naersk; `args` override the defaults (e.g. `mode`).
        crate = args: naersk'.buildPackage ({
          src = ./.;
          inherit (cargoToml.package) version;
          inherit nativeBuildInputs buildInputs;
        } // args);
      in
      {
        # For `nix build` & `nix run`:
        packages = rec {
          naersk-nightly = crate { };
          default = naersk-nightly;
        };

        # Run all of these with `nix flake check`, or one with e.g.
        # `nix build .#checks.x86_64-linux.vm -L`. CI runs `nix flake check` on every PR.
        checks = {
          clippy = crate {
            mode = "clippy";
            cargoBuildOptions = opts: opts ++ [ "--all-targets" ];
          };
          fmt = pkgs.runCommand "naersk-nightly-fmt" { nativeBuildInputs = [ toolchain ]; } ''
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

        # For `nix develop`:
        devShells.default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            cargo-expand
            nixpkgs-fmt
            cmake
          ] ++ buildInputs ++ nativeBuildInputs;
        };
      }
    );
}
