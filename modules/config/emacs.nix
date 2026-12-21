{
  pkgs,
  ...
}:

{
  programs.emacs = {
    enable = true;
    # native wayland build, the X11 one runs through xwayland under niri
    package = pkgs.emacs-pgtk;
  };

	home.packages = with pkgs; [ git ripgrep fd];

	home.sessionPath = [ "$HOME/.config/emacs/bin" ];

  # one emacs keeps running in the background, every window is a client of it
  services.emacs = {
    enable = true;
    startWithUserSession = "graphical";
  };

  # the Emacs launcher opens a client window instead of a new emacs
  xdg.desktopEntries.emacs = {
    name = "Emacs";
    genericName = "Text Editor";
    icon = "emacs";
    exec = "emacsclient -c %F";
    categories = [ "Development" "TextEditor" ];
  };

  # emacs ships its own client launcher, which is now the same as the one above
  xdg.desktopEntries.emacsclient = {
    name = "Emacs (Client)";
    exec = "emacsclient -c %F";
    noDisplay = true;
  };
}
