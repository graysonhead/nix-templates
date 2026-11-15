# NixOS VM test: boots a machine with the package installed and checks what it
# prints. This is the place for full-stack integration tests: add a NixOS module
# and assert on its systemd service, open ports and HTTP responses, or add more
# nodes to test them talking to each other. Each test is a check in flake.nix.
{ pkgs, package, binName }:
pkgs.testers.runNixOSTest {
  name = "${binName}-vm";

  nodes.machine = {
    environment.systemPackages = [ package ];
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")

    with subtest("prints a greeting"):
        output = machine.succeed("${binName}")
        assert "Hello, world!" in output, f"unexpected output: {output!r}"
  '';
}
