# Rules For This Repo

## When pair programming with the user outside of Github workflow:
- Never Make A Commit yourself. You can suggest a simple concise message, but this always a point where human review of code is required.
- Use Test Driven Development principles. Write failing tests first, allow the human to review, then make them pass. But don't overdo it and make pedantic tests. Each test should test one thing and the name of the test should sufficiently describe what it does.

## When acting independently in a Github workflow:
- Use Conventional commits (CONVENTIONAL_COMMITS.md) for commit messages and PR titles. release-please builds the changelog and version bumps from them.
- Push only once `nix flake check` passes.
- Working from an issue, open the PR yourself with `gh pr create` once the branch is pushed: a conventional-commit title, and `Closes #<issue>` in the body.
- On a PR, address each review comment with new commits on the PR branch.
- Never merge, approve, or close a PR. A human always merges.

## Checks
`nix flake check` runs everything in `checks` in flake.nix: clippy (warnings are errors), rustfmt, the unit tests, and the NixOS VM tests. Run one with `nix build .#checks.x86_64-linux.<name> -L`.

## Always
- Do not tolerate duplicated code, don't repeat yourself.
- Commits should be atomic and complete.
- No speculative code. Any functions added must be used in the same commit.
- Use NixOS Tests for full-stack Integration Tests whenever possible. They live in `nix/tests/` (start from `nix/tests/vm.nix`) and are wired into `checks` in flake.nix. If the program runs as a service, give it a NixOS module and test the module in a VM.
- Ensure code is well tested, but do not include pedantic self-evident tests.
- Insert comments sparingly and only when the code is not obvious and cannot be made to be obvious (for example, changing the name of a test, Class/struct, or Variable to be more clear)
