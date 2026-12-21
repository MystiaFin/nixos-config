{ config, pkgs, ... }:
{
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    shellWrapperName = "y";
    plugins = with pkgs.yaziPlugins; {
      smart-enter.package = smart-enter;
    };
  };
}
