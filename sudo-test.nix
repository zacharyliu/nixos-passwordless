# Run with nix-build --no-out-link sudo-test.nix on a NixOS KVM host.
{ pkgs ? import <nixpkgs> { } }:
pkgs.testers.runNixOSTest {
  name = "passwordless-sudo";
  nodes.machine = {
    imports = [ ./module.nix ];
    passwordless = { enable = true; user = "demo"; };
    users.mutableUsers = false;
    users.users = {
      demo = { isNormalUser = true; extraGroups = [ "wheel" ]; };
      other = { isNormalUser = true; extraGroups = [ "wheel" ]; password = "vm-only"; };
      control = { isNormalUser = true; extraGroups = [ "wheel" ]; hashedPassword = ""; };
      guest = { isNormalUser = true; hashedPassword = ""; };
    };
    security.sudo.wheelNeedsPassword = true;
    security.sudo.extraConfig = "Defaults lecture = never";
  };
  testScript = ''
    machine.start()
    machine.wait_for_unit("multi-user.target")
    machine.succeed("grep '^auth .*pam_unix.so .*nullok' /etc/pam.d/sudo")
    # -k ignores cached credentials. EOF makes even one prompt fail.
    assert machine.succeed("su - demo -c 'sudo -kS id -u' </dev/null").strip() == "0"
    machine.fail("su - other -c 'sudo -kS id -u' </dev/null")
    assert machine.succeed("echo vm-only | su - other -c 'sudo -kS id -u'").strip() == "0"
    machine.fail("su - guest -c 'sudo -kS id -u' </dev/null")
    machine.succeed("timeout 10 su - demo -c 'script -qec \"sudo -k true\" /dev/null' </dev/null")
    # Both wheel members have empty passwords, but only demo opts into sudo -n.
    assert machine.succeed("su - demo -c 'sudo -kn id -u'").strip() == "0"
    machine.fail("su - control -c 'sudo -kn id -u'")
  '';
}
