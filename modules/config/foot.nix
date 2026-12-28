{ config, pkgs, hostName, ... }:

let
  ini = pkgs.lib.generators.toINI { };
  cfg = ini {
    main = {
      font = "Iosevka Nerd Font:size=${if hostName == "mafuyu" then "13" else "14"}";
      letter-spacing = if hostName == "mafuyu" then 1 else 0;
      include = "${config.home.homeDirectory}/.local/state/amane/terminal-colors-foot.ini";
      pad = "8x8";
    };
    bell = {
      system = false;
      urgent = false;
      notify = false;
    };
    scrollback = {
      lines = 10000;
    };
    cursor = {
      style = "block";
      blink = false;
    };
  };
in {
  home.packages = [ pkgs.foot ];

  home.sessionVariables.TERMINAL = "foot";

  xdg.configFile."foot/foot.ini".text = cfg;
}
