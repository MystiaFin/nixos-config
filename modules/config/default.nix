{
  stateVersion,
  ...
}:

{
  imports = [
    ./fish.nix
    ./niri.nix
    ./foot.nix
    ./fontconfig.nix
    ./themes.nix
    ./tmux.nix
    ./nvim.nix
    ./git.nix
    ./emacs.nix
    ./bottom.nix
    ./yazi.nix
  ];

  home.stateVersion = stateVersion;
}
