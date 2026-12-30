{
  description = "Passwordless NixOS accounts with optional SSH and automatic Plasma integration";

  # Use the host's nixpkgs, including its PAM and Plasma modules.
  outputs = { self }: {
    nixosModules.default = import ./module.nix;
  };
}
