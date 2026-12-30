# nix-instantiate --eval --strict tests.nix
let
  module = (import ./flake.nix).outputs { self = {}; };
  evaluate = extra: (import <nixpkgs/nixos> {
    configuration = {
      imports = [ module.nixosModules.default extra ];
      system.stateVersion = "26.11";
      users.users.demo = { isNormalUser = true; extraGroups = [ "wheel" ]; };
      boot.isContainer = true;
    };
  }).config;
  walletRules = cfg: builtins.filter (line: builtins.match ".*/home/demo/\\.local.*" line != null) cfg.systemd.tmpfiles.rules;
  off = evaluate {};
  local = evaluate {
    passwordless = { enable = true; user = "demo"; };
    security.polkit.enable = false;
  };
  sshCase = enabled: optIn: evaluate {
    passwordless = { enable = true; user = "demo"; ssh = optIn; };
    services.openssh = {
      enable = enabled;
      openFirewall = false;
      settings.PasswordAuthentication = false;
    };
  };
  noServer = sshCase false true;
  noOptIn = sshCase true false;
  restricted = sshCase true true;
  desktop = evaluate {
    services.openssh.enable = true;
    passwordless = { enable = true; user = "demo"; ssh = true; };
    users.mutableUsers = false;
    services.desktopManager.plasma6.enable = true;
    services.displayManager.sddm.enable = true;
  };
  invalid = evaluate {
    passwordless = { enable = true; user = "demo"; };
    users.users.demo.hashedPasswordFile = "/run/secrets/demo";
  };
in
assert off.users.users.demo.hashedPassword == null;
assert local.users.users.demo.hashedPassword == "";
assert local.users.mutableUsers && !local.services.openssh.enable;
assert !(local.security.pam.services ? polkit-1);
assert walletRules local == [];
assert builtins.any (w: builtins.match "passwordless: .*" w != null) local.warnings;
assert builtins.any (a: !a.assertion && a.message == "Remove conflicting password settings for passwordless.user.") invalid.assertions;
assert !noServer.services.openssh.enable;
assert !(noServer.security.pam.services ? sshd);
assert !(noOptIn.services.openssh.settings.PermitEmptyPasswords or false);
assert !noOptIn.security.pam.services.sshd.allowNullPassword;
assert !restricted.services.openssh.settings.PasswordAuthentication;
assert !restricted.services.openssh.openFirewall;
assert builtins.any (w: builtins.match "passwordless.ssh: PasswordAuthentication is disabled.*" w != null) restricted.warnings;
assert desktop.services.openssh.enable && desktop.services.openssh.settings.PermitEmptyPasswords;
assert desktop.security.pam.services.sshd.allowNullPassword;
assert desktop.security.pam.services.polkit-1.allowNullPassword;
assert desktop.security.sudo.wheelNeedsPassword && !desktop.services.displayManager.autoLogin.enable;
assert builtins.length (walletRules desktop) == 5;
assert !(desktop.system.activationScripts ? passwordlessWallet);
assert builtins.all (a: a.assertion) desktop.assertions;
true
