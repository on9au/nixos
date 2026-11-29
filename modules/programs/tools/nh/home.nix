{
  config,
  osConfig,
  ...
}: {
  # For nix-darwin, which has no nh module; NixOS hosts use default.nix instead.
  programs.nh = {
    enable = true;
    # nh darwin picks the config by LocalHostName, which Bonjour renames (MBP-DYLAN-2) on a name conflict.
    darwinFlake = "${config.home.homeDirectory}/nixos#${osConfig.networking.hostName}";
    flake = "${config.home.homeDirectory}/nixos";
  };
}
