{ config, lib, pkgs, ... }:
let
  cfg = config.passwordless;
  user = config.users.users.${cfg.user};
  template = pkgs.callPackage ./templates { };
  wallet = "${user.home}/.local/share/kwalletd";
  path = value: builtins.toJSON (lib.replaceStrings [ "%" ] [ "%%" ] value);
in {
  options.passwordless = {
    enable = lib.mkEnableOption "an intentionally empty login password";
    user = lib.mkOption {
      type = lib.types.nonEmptyStr;
      example = "z";
      description = "Existing normal NixOS user to configure. Do not set other password options for this account.";
    };
    ssh = lib.mkEnableOption "empty-password logins on an already enabled OpenSSH server";
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      users.users.${cfg.user}.hashedPassword = "";
      assertions = [
        {
          assertion = user.isNormalUser && user.name == cfg.user && cfg.user != "root" && user.uid != 0;
          message = "passwordless.user must name a declared normal, non-root account.";
        }
        {
          assertion = user.hashedPassword == "" && user.password == null
            && user.hashedPasswordFile == null && user.initialPassword == null
            && (user.initialHashedPassword == null || user.initialHashedPassword == "");
          message = "Remove conflicting password settings for passwordless.user.";
        }
      ];
      warnings = lib.optional config.users.mutableUsers
        "passwordless: With users.mutableUsers = true, NixOS sets the empty password only when creating the account. Rebuilding leaves an existing password unchanged.";
    }

    (lib.mkIf config.security.sudo.enable {
      security.pam.services.sudo.allowNullPassword = true;
      # Let sudo -n try PAM without prompting, only for the selected account.
      security.sudo.extraConfig = ''
        Defaults:"${user.name}" noninteractive_auth
      '';
    })

    (lib.mkIf config.security.polkit.enable {
      security.pam.services.polkit-1.allowNullPassword = true;
    })

    (lib.mkIf (cfg.ssh && config.services.openssh.enable) {
      services.openssh.settings.PermitEmptyPasswords = true;
      security.pam.services.sshd.allowNullPassword = true;
      warnings = [
        (if config.services.openssh.settings.PasswordAuthentication == false then
          "passwordless.ssh: PasswordAuthentication is disabled; empty-password SSH login requires it. The module leaves it disabled."
        else
          "passwordless.ssh can allow anyone who can reach sshd to log in to accounts with empty passwords. This is not limited to passwordless.user.")
      ];
    })

    (lib.mkIf config.services.desktopManager.plasma6.enable {
      # z accepts globs. Never apply ownership or mode changes across homes.
      assertions = [ {
        assertion = !lib.any (c: lib.hasInfix c user.home) [ "*" "?" "[" "\\" ];
        message = "passwordless: Plasma wallet provisioning requires a home path without glob characters.";
      } ];
      systemd.tmpfiles.rules = [
        # Only set parent metadata when creating the directories.
        "d ${path "${user.home}/.local"} :0700 :${user.name} :${user.group} -"
        "d ${path "${user.home}/.local/share"} :0700 :${user.name} :${user.group} -"
        # C (not C+) skips non-empty directories. Store files start read-only.
        "C ${path wallet} 0700 ${user.name} ${user.group} - ${template}"
        "z ${path "${wallet}/kdewallet.kwl"} 0600 ${user.name} ${user.group} -"
        "z ${path "${wallet}/kdewallet.salt"} 0600 ${user.name} ${user.group} -"
      ];
    })
  ]);
}
