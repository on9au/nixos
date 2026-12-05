{
  config,
  pkgs,
  ...
}: let
  # Built from package-lock.json, so a dependency bump needs no hash.
  nextTram = pkgs.buildNpmPackage {
    name = "vicinae-next-tram";
    src = ./next-tram;
    npmDeps = pkgs.importNpmLock {npmRoot = ./next-tram;};
    npmConfigHook = pkgs.importNpmLock.npmConfigHook;
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };
in {
  # Raycast-style launcher on ALT + Space (hypr/binds.lua); hypr/autostart.lua
  # starts the server. fuzzel stays for the dmenu pickers.
  home.packages = with pkgs; [
    vicinae
  ];

  # Vicinae rewrites settings.json whenever its settings window changes
  # something, dropping comments, so the whys live here:
  # - glass: 85% Mocha base and its own rounded border, blurred by Hyprland
  #   through ext-background-effect, as the bar and notifications are.
  # - clipboard provider and monitoring off: cliphist keeps the history
  #   (SUPER + SHIFT + V) and leaves out copies made in Brave.
  # - input server off: it reads /dev/input for snippet expansion and
  #   paste-into-window, neither of which is used; pasting falls back to copy.
  # - Ctrl+K for actions, Raycast's key.
  # - font: needs qt6ct's font set too (catppuccin/home.nix), or qt6ct's
  #   default Sans Serif wins over it.
  xdg.configFile."vicinae".source = config.lib.dotfiles.link ./config;
  xdg.dataFile."vicinae/themes/mocha-glass.toml".source = config.lib.dotfiles.link ./themes/mocha-glass.toml;
  # A store copy, not a live link: vici has to build it first.
  xdg.dataFile."vicinae/extensions/next-tram".source = nextTram;
}
