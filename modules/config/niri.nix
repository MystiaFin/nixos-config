{ config, pkgs, lib, ... }:

let
  cfg = config.custom.niri;
  cursor = config.home.pointerCursor;
  rawConfig = builtins.readFile ./niri.kdl;
  finalConfig = builtins.replaceStrings
    [ "@CURSOR_THEME@" "@CURSOR_SIZE@" ]
    [ cursor.name (toString cursor.size) ]
    rawConfig;
in {
  options.custom.niri = {
    outputConfig = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Niri output configuration block";
    };
  };

  config = {
    xdg.configFile."niri/config.kdl".text = ''
      spawn-at-startup "tmux-boot"

      ${cfg.outputConfig}

      ${finalConfig}
    '';
  };
}
