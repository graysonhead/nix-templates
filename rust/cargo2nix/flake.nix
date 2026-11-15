{
    description = "changeme";

    inputs = {
        cargo2nix.url = "github:cargo2nix/cargo2nix/release-0.12";
        flake-utils.url = "github:numtide/flake-utils";
        rust-overlay.url = "github:oxalica/rust-overlay";
        rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
        cargo2nix.inputs.rust-overlay.follows = "rust-overlay";
        cargo2nix.inputs.nixpkgs.follows = "nixpkgs";
        nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    };

    outputs = inputs: with inputs;

        flake-utils.lib.eachDefaultSystem (system:
            let
                package_name = "changeme";
                pkgs = import nixpkgs {
                    inherit system;
                    overlays = [
                        cargo2nix.overlays.default
                    ];
                };

                # Bootstrap shell provides cargo2nix to generate Cargo.nix.
                # Run `nix develop` before your first build, then run `cargo2nix -f`
                # to generate Cargo.nix, after which `nix build` will work.
                bootstrapShell = pkgs.mkShell {
                    packages = [
                        cargo2nix.packages.${system}.cargo2nix
                        pkgs.rustfmt
                        pkgs.cargo
                        pkgs.rustc
                    ];
                };

                hasCargoNix = builtins.pathExists ./Cargo.nix;

                rustPkgs = if hasCargoNix then pkgs.rustBuilder.makePackageSet {
                    rustVersion = "1.87.0";
                    packageFun = import ./Cargo.nix;
                    extraRustComponents = [ "clippy" ];
                } else null;

                workspaceShell = if hasCargoNix then rustPkgs.workspaceShell {
                    packages = with pkgs; [
                        rustfmt
                        cargo2nix.packages.${system}.cargo2nix
                    ];
                } else bootstrapShell;

            in {
                packages = if hasCargoNix then rec {
                    changeme = (rustPkgs.workspace.changeme {}).bin;
                    default = changeme;
                } else { };

                devShells.default = workspaceShell;
            }
        );
}
