{ config, pkgs, inputs, ... }:

{
  environment.systemPackages = with pkgs; [
    git
    wget
    curl
    ripgrep
    gcc
    tree
    inputs.home-manager.packages.${pkgs.stdenv.hostPlatform.system}.home-manager
    opencode
  ];

  programs.fish.enable = true;

  # lets prebuilt binaries like claude code's native build find a dynamic loader
  programs.nix-ld.enable = true;

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  services.openssh.enable = true;

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          capslock = "overload(control, esc)";
          esc = "capslock";
        };
      };
    };
  };
}
