{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };
  };
  description = "Grayson's flake templates";
  outputs = { self, nixpkgs, flake-compat }:
    let
      pkgs = (import nixpkgs) {
        system = "x86_64-linux";
      };
      # A smoke test per template; tests/templates.nix says what each one checks
      templateTests = pkgs.lib.mapAttrs
        (template: args: import ./tests/template.nix ({
          inherit pkgs self nixpkgs flake-compat template;
        } // args))
        (import ./tests/templates.nix { inherit nixpkgs; system = "x86_64-linux"; });
      # A template's own checks, evaluated with its own flake.lock
      templateChecks = template:
        (import flake-compat { src = self.templates.${template}.path; }).defaultNix.checks.x86_64-linux;
      # Files every naersk template carries identical copies of (`nix flake init`
      # copies files, so they can't be symlinks to one shared copy)
      sharedFiles = [
        ".github/workflows/check.yml"
        ".github/workflows/claude.yml"
        ".github/workflows/claude-code-review.yml"
        ".github/workflows/release-please.yml"
        ".envrc"
        ".gitignore"
        ".release-please-manifest.json"
        "CLAUDE.md"
        "CONVENTIONAL_COMMITS.md"
        "nix/tests/vm.nix"
        "release-please-config.json"
        "src/main.rs"
      ];
    in
    {
      templates = {
        python-poetry = {
          description = "Python project with poetry, vscode, and direnv";
          path = ./python/poetry;
        };
        rust-cargo2nix = {
          description = "Rust project with cargo2nix";
          path = ./rust/cargo2nix;
        };
        rust-bevy = {
          description = "Rust and Bevy";
          path = ./rust/bevy;
        };
        rust-naersk = {
          description = "Rust Naersk";
          path = ./rust/naersk;
        };
        rust-naersk-nightly = {
          description = "Rust Naersk Nightly";
          path = ./rust/naersk-nightly;
        };
      };
      # Run with `nix flake check`, or a single test with
      # `nix build .#checks.x86_64-linux.rust-naersk -L`
      checks.x86_64-linux = templateTests // {
        # The templates' own NixOS VM tests, which can't run nested in the smoke tests
        rust-naersk-vm = (templateChecks "rust-naersk").vm;
        rust-naersk-nightly-vm = (templateChecks "rust-naersk-nightly").vm;
        shared-files = pkgs.runCommand "shared-files" { } ''
          ${pkgs.lib.concatMapStringsSep "\n" (f: "diff ${./rust/naersk}/${f} ${./rust/naersk-nightly}/${f}") sharedFiles}
          touch $out
        '';
      };
      devShell = {
        x86_64-linux = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            nixpkgs-fmt
          ];
        };
      };
    };
}
