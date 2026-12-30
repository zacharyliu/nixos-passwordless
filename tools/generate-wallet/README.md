# Passwordless KDE wallet fixture

`pkgs.callPackage ./templates { }` packages only the two files in `templates/kwallet`. The 56 zero bytes in the salt mark a public template, not proof of its contents. The wallet has an empty password and two empty folders. Anyone with the files can open it. Never replace the fixture with a personal wallet.

The module uses systemd-tmpfiles to copy both files into a missing or empty wallet directory. The helper below is only for maintainers. Do not symlink a live wallet to the Nix store.

## Maintainer check (from repository root on NixOS)

```sh
set -eu
pkg=$(nix-build --no-out-link -E '(import <nixpkgs> {}).callPackage ./tools/generate-wallet {}')
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work" XDG_DATA_HOME="$work/data"
mkdir -p "$XDG_DATA_HOME/kwalletd"
install -m600 templates/kwallet/kdewallet.{kwl,salt} "$XDG_DATA_HOME/kwalletd/"
"$pkg/bin/kwallet-seed-helper" --verify
```

To generate a candidate instead, skip the install, create only `$XDG_DATA_HOME` and run `--generate` then `--verify`. Use a disposable directory. KDE may randomize the wallet bytes even with a fixed salt. Only the static template packaging is intended to be byte-reproducible. The maintainer tool uses KDE private headers; tested on KWallet 6.32.0.
