{
  inputs,
  pkgs,
  ...
}: {
  nixpkgs.overlays = [inputs.chinese-fonts-overlay.overlays.default];

  fonts.packages = with pkgs; [
    applePackages.pingfang # Chinese, to go with SF Pro
    caladea # metric-compatible Cambria for Office files
    carlito # metric-compatible Calibri for Office files
    corefonts # Arial/Times/Verdana, for documents and sites that assume them
    dejavu_fonts
    inputs.apple-fonts.packages.${stdenv.hostPlatform.system}.sf-pro # the bar, launcher, notifications and lock screen
    liberation_ttf # metric-compatible Arial/Times/Courier for LibreOffice
    nerd-fonts.fira-code
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    open-sans
    ttf-bitstream-vera
  ];

  # Han fallback otherwise lands on the Korean or Japanese variant.
  fonts.fontconfig.defaultFonts = {
    # nix-style: ignore-order
    sansSerif = ["SF Pro Text" "PingFang SC" "Noto Sans CJK SC"];
    # nix-style: ignore-order
    serif = ["Noto Serif" "Noto Serif CJK SC"];
    # nix-style: ignore-order
    monospace = ["FiraCode Nerd Font Mono" "Noto Sans Mono CJK SC"];
  };
}
