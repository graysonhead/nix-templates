# nix-templates


This is a collection of Flake templates I commonly use to set up software envrionments, you can use them like so:

## Python Poetry
```
nix flake new --template github:graysonhead/nix-templates#python-poetry ./project-folder
```

## Rust Naersk

```
nix flake new --template github:graysonhead/nix-templates#rust-naersk ./project-folder
```

Or, if you want to use a nightly version of Rust:

```
nix flake new --template github:graysonhead/nix-templates#rust-naersk-nightly ./project-folder
```

Both naersk templates come with:

- `checks` for clippy (warnings are errors), rustfmt, unit tests and a NixOS VM test (`nix/tests/vm.nix`), all run by `nix flake check`
- GitHub workflows: `nix flake check` on PRs and `main`, release-please (version lives in `Cargo.toml`), and Claude Code (`@claude` mentions plus automatic PR review)
- `CLAUDE.md` and `CONVENTIONAL_COMMITS.md` describing how agents should work in the repo

The workflows run on a self-hosted runner labelled `[self-hosted, nix]` (it needs KVM for the VM tests) and expect the repository secrets `CLAUDE_CODE_OAUTH_TOKEN` and `RELEASE_PLEASE_TOKEN` (a PAT, so the release PR triggers the checks).

## Rust Cargo2nix

```
nix flake new --template github:graysonhead/nix-templates#rust-cargo2nix ./project-folder
cd project-folder
chmod +x init.sh && ./init.sh
```

## Testing

Every template has a NixOS VM smoke test so it can't bitrot unnoticed. With no network access, the VM instantiates the template with `nix flake init`, builds it, runs the result and then checks what's specific to that template (`tests/templates.nix`):

- **rust-naersk, rust-naersk-nightly**: the template's own clippy/fmt/unit checks pass, and `cargo build` works in the dev shell
- **rust-cargo2nix**: the committed `Cargo.nix` matches what `cargo2nix` generates
- **python-poetry**: `pytest` passes in the dev shell
- **rust-bevy**: the game opens a window under X (software Vulkan) and keeps running

The naersk templates' own VM tests run alongside, and `shared-files` checks that the files both naersk templates carry are identical.

```
nix flake check -L
# or a single template
nix build .#checks.x86_64-linux.rust-naersk -L
```

Feel free to use and modify them for work or personal projects. This repo is MIT licensed.