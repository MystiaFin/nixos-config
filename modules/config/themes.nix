{
  config,
  pkgs,
  inputs,
  ...
}:

let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  spotifyThemeAdapter = builtins.readFile ./spotify-theme.css;
  amaneThemeExtension = {
    src = pkgs.writeTextDir "spicetify-amane-theme.js" ''
      (function amaneTheme() {
          const endpoint = "http://127.0.0.1:17384/spotify.css";
          const styleId = "amane-dynamic-theme";
          const adapterCss = ${builtins.toJSON spotifyThemeAdapter};
          let currentCss = "";

          async function refreshTheme() {
              try {
                  const response = await fetch(endpoint, { cache: "no-store" });
                  if (!response.ok)
                      return;

                  const css = await response.text();
                  if (css === currentCss)
                      return;

                  currentCss = css;
                  let style = document.getElementById(styleId);
                  if (!style) {
                      style = document.createElement("style");
                      style.id = styleId;
                      document.documentElement.appendChild(style);
                  }
                  style.textContent = css + "\n" + adapterCss;
              } catch (_) {
                  // The local bridge may not be ready yet; the next poll retries.
              }
          }

          refreshTheme();
          setInterval(refreshTheme, 1500);
      })();
    '';
    name = "spicetify-amane-theme.js";
  };

  # shared by gtk 3 and 4; the cursor follows home.pointerCursor so it changes per host
  gtkSettings = ''
    [Settings]
    gtk-theme-name=AmaneDynamicDark
    gtk-icon-theme-name=AmaneSidebarDark
    gtk-font-name=Noto Sans 11
    gtk-cursor-theme-name=${config.home.pointerCursor.name}
    gtk-cursor-theme-size=${toString config.home.pointerCursor.size}
    gtk-application-prefer-dark-theme=1
  '';
in
{
  imports = [
    inputs.spicetify-nix.homeManagerModules.default
    inputs.pjsk-cursors.homeManagerModules.default
  ];

  home.packages = with pkgs; [
    catppuccin-qt5ct
    catppuccin-cursors.mochaDark
    dconf
    papirus-icon-theme
    kdePackages.qt6ct
    kdePackages.qtsvg
    (catppuccin-kde.override {
      flavour = [
        "mocha"
        "macchiato"
        "frappe"
        "latte"
      ];
      accents = [ "blue" ];
    })
  ];

  # kdeglobals and qt6ct.conf are written by amane's qt integration, from the wallpaper

  programs.spicetify = {
    enable = true;
    enabledExtensions =
      (with spicePkgs.extensions; [
        fullAppDisplay
        shuffle
        hidePodcasts
        adblock
      ])
      ++ [ amaneThemeExtension ];
  };

  systemd.user.services.amane-theme-server = {
    Unit = {
      Description = "Serve amane application theme CSS";
      After = [ "graphical-session-pre.target" ];
    };
    Service = {
      ExecStart = "${pkgs.darkhttpd}/bin/darkhttpd %h/.cache/amane/theme --addr 127.0.0.1 --port 17384 --header \"Access-Control-Allow-Origin: *\" --no-listing";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # each host picks its character in its own home config
  pjsk-cursor = {
    enable = true;
		size = 36;
  };

  # gtk apps on wayland read the cursor from here, not from home.pointerCursor
  dconf.settings."org/gnome/desktop/interface" = {
    cursor-theme = config.home.pointerCursor.name;
    cursor-size = config.home.pointerCursor.size;
  };

  # x11 apps (spotify through xwayland-satellite) have no dconf, so gtk reads these instead
  # force: replaces the settings.ini files a settings tool wrote before
  xdg.configFile."gtk-3.0/settings.ini" = {
    force = true;
    text = gtkSettings + ''
      gtk-toolbar-style=GTK_TOOLBAR_ICONS
      gtk-toolbar-icon-size=GTK_ICON_SIZE_LARGE_TOOLBAR
      gtk-button-images=0
      gtk-menu-images=0
      gtk-enable-event-sounds=1
      gtk-enable-input-feedback-sounds=0
      gtk-xft-antialias=1
      gtk-xft-hinting=1
      gtk-xft-hintstyle=hintslight
      gtk-xft-rgba=rgb
    '';
  };

  xdg.configFile."gtk-4.0/settings.ini" = {
    force = true;
    text = gtkSettings;
  };

  home.sessionVariables = {
    QT_QPA_PLATFORMTHEME = "qt6ct";
    FREETYPE_PROPERTIES = "cff:no-stem-darkening=0 autofitter:no-stem-darkening=0";
  };
}
