{
  description = "Python application using poetry and poetry2nix";

  inputs = {
    nixpkgs     = { url = "github:nixos/nixpkgs/nixpkgs-unstable"; };
    flake-utils = { url = "github:numtide/flake-utils"; };
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
    poetry2nix = {
      url = "github:nix-community/poetry2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, poetry2nix, ... }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      inherit (poetry2nix.lib.mkPoetry2Nix { inherit pkgs; }) mkPoetryApplication mkPoetryEnv overrides;

      python = pkgs.python310;
      projectDir = ./.;
      myOverrides = overrides.withDefaults (final: prev: {
        # Python dependency overrides go here
      });

      packageName = "changeme";
    in {

      packages.${packageName} = mkPoetryApplication {
        inherit python projectDir;
        overrides = myOverrides;
        # Other dependencies here
        propogatedBuildInputs = [];
      };

      defaultPackage = self.packages.${system}.${packageName};

      devShell = pkgs.mkShell {
        buildInputs = [
          (mkPoetryEnv {
            inherit python projectDir;
            overrides = myOverrides;
          })
          pkgs.python310Packages.poetry
        ];
      };

    });
}
