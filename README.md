# nixos-passwordless

Set an empty login password for a NixOS user. The module integrates with sudo, Polkit, and Plasma 6 automatically. SSH support is opt-in.

## Usage

Add the flake input:

```nix
inputs.passwordless.url = "github:zacharyliu/nixos-passwordless";
```

Include `passwordless` in your `outputs` arguments, then import the module in `nixosSystem`:

```nix
modules = [
  ./configuration.nix
  passwordless.nixosModules.default
  {
    users.users.demo.isNormalUser = true;
    passwordless = {
      enable = true;
      user = "demo";
    };
  }
];
```

Remove other password settings for this account.

- **New account:** NixOS creates it with an empty password.
- **Existing account:** By default, rebuilding leaves its password unchanged. To apply the empty password on every rebuild, set `users.mutableUsers = false`. This makes NixOS manage passwords for **all users**, so review their login settings first.

## Options

| Option | Default | Effect |
| --- | --- | --- |
| `passwordless.enable` | `false` | Sets `hashedPassword = ""` for the selected account. |
| `passwordless.user` | Required when enabled | Name of a normal, non-root user. |
| `passwordless.ssh` | `false` | Allows empty passwords on an existing SSH server if it accepts password logins (the NixOS default). |

> [!WARNING]
> With `passwordless.ssh = true`, anyone who can reach the server may be able to log in as **any SSH user with an empty password**, not just the user you selected. With passwordless sudo, that can mean remote root access.

## Integrations

**sudo:** Users with sudo privileges and an empty password can run `sudo` without a prompt. The selected user can also run `sudo -n` in scripts without first authenticating in a terminal.

**Polkit:** If your desktop uses Polkit for administrator prompts, any account with an empty password can authenticate without typing one. Polkit still decides which accounts can approve each action.

**Plasma 6:** Creates a [passwordless KWallet](tools/generate-wallet/README.md) on first setup and preserves existing wallet contents. Anyone who can read the passwordless wallet file can open it.

## Development

Module evaluation, sudo VM tests, and KWallet template verification passed on NixOS 26.11.

```sh
nix flake check
nix-instantiate --eval --strict tests.nix  # requires <nixpkgs> on NIX_PATH
nix-build --no-out-link sudo-test.nix      # NixOS VM test, requires KVM
```
