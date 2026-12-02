{
  config,
  pkgs,
  ...
}: {
  gtk = {
    enable = true;
    theme = {
      name = "catppuccin-mocha-mauve-standard";
      package = pkgs.catppuccin-gtk.override {
        accents = ["mauve"];
        variant = "mocha";
      };
    };
    # libadwaita ignores gtk-theme-name; this imports the theme's CSS instead.
    gtk4.theme = config.gtk.theme;
    # After that import, so the glass overrides the theme's floating layer.
    gtk4.extraCss = ''@import url("file://${config.xdg.configHome}/gtk-4.0/glass.css");'';
    # The bar's face, for every GTK app's interface.
    font = {
      name = "SF Pro Text";
      size = 11;
    };
  };

  # Live links, so edits to the glass apply to newly opened windows without
  # a rebuild. GTK 3 loads gtk.css on top of the theme by itself.
  xdg.configFile = {
    "gtk-3.0/gtk.css".source = config.lib.dotfiles.link ./config/gtk-3.0/gtk.css;
    "gtk-4.0/glass.css".source = config.lib.dotfiles.link ./config/gtk-4.0/glass.css;
  };

  # GTK4/libadwaita apps take dark mode from here, not from gtk.theme.
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  qt = {
    enable = true;

    # qt5ct/qt6ct, not the gtk3 platform theme this replaces (see uwsm/env):
    # gtk3 hands Qt the GTK palette, which paints over whatever the widget
    # style draws, so Kvantum's colours would never show. Never `kde`: outside
    # Plasma, KIO's "Open With" dialog then lists nothing.
    platformTheme.name = "qtct";
    style.name = "kvantum";

    kvantum = {
      enable = true;
      themes = [
        (pkgs.catppuccin-kvantum.override {
          accent = "mauve";
          variant = "mocha";
        })
      ];
      settings.General.theme = "catppuccin-mocha-mauve";
    };

    # standard_dialogs keeps the GTK file picker the gtk3 platform theme gave.
    # Fonts as gtk.font: without one qt5ct/qt6ct hand every Qt app Sans Serif
    # (DejaVu), over even an app's own choice, as with vicinae's. Quoted, or
    # QSettings reads the commas as a list.
    qt5ctSettings = {
      Appearance = {
        standard_dialogs = "gtk3";
        style = "kvantum";
      };
      Fonts.general = ''"SF Pro Text,11,-1,5,50,0,0,0,0,0"'';
    };
    qt6ctSettings = {
      Appearance = {
        standard_dialogs = "gtk3";
        style = "kvantum";
      };
      Fonts.general = ''"SF Pro Text,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"'';
    };
  };
}
