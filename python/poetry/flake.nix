{
  description = "Python application using poetry and poetry2nix";

  inputs = {
    nixpkgs     = { url = "github:nixos/nixpkgs/nixpkgs-unstable"; };
    flake-utils = { url = "github:numtide/flake-utils"; };
    poetry2nix = {
      url = "github:nix-community/poetry2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, poetry2nix, ... }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      inherit (poetry2nix.lib.mkPoetry2Nix { inherit pkgs; }) mkPoetryApplication mkPoetryEnv defaultPoetryOverrides;

      python = pkgs.python313;
      projectDir = ./.;
      myOverrides = defaultPoetryOverrides.extend (final: prev: {
        # Python dependency overrides go here
      });

      packageName = "changeme";
    in {

      packages.${packageName} = mkPoetryApplication {
        inherit python projectDir;
        overrides = myOverrides;
        propogatedBuildInputs = [];
      };

      packages.default = self.packages.${system}.${packageName};

      devShells.default = pkgs.mkShell {
        buildInputs = [
          (mkPoetryEnv {
            inherit python projectDir;
            overrides = myOverrides;
          })
          pkgs.poetry
        ];
      };

    });
}
