{
  config,
  pkgs,
  inputs,
  stateVersion,
  ...
}:

let
  unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [
    ./hardware-configuration.nix
    ../../configurations/desktop.nix
    ./mouse-debounce.nix
    ./rexus-side-buttons.nix
    ../../configurations/malware-vm.nix
  ];

  networking.hostName = "kanade";

  features.desktop = true;
  features.game = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    protonplus
  ];

  networking.networkmanager.wifi.powersave = false;

  # amdgpu's TTM pool caches freed GPU pages (by design, see kernel bugzilla 214425), up to half of RAM
  # by default, and kernels < 7.1 report it as "used". Cap it at 64 MB (16384 x 4 KiB pages).
  boot.kernelParams = [ "ttm.page_pool_size=16384" ];

  # docker (and its containers) start on first `docker` command via docker.socket, not at boot
  virtualisation.docker.enableOnBoot = false;

  boot.extraModprobeConfig = ''
    options mt7921e disable_aspm=1
  '';

  # mt7921 firmware hangs ("driver own failed") when woken from its own low-power states
  systemd.services.mt7921-disable-pm = {
    wantedBy = [ "sys-subsystem-net-devices-wlp3s0.device" ];
    after = [
      "sys-subsystem-net-devices-wlp3s0.device"
      "sys-kernel-debug.mount"
    ];
    serviceConfig.Type = "oneshot";
    script = ''
      for p in /sys/kernel/debug/ieee80211/phy*/mt76; do
        echo 0 > $p/runtime-pm
        echo 0 > $p/deep-sleep
      done
    '';
  };

  # for io.mrarm.mcpelauncher (nixpkgs mcpelauncher-ui-qt lags upstream; old builds break google sign-in)
  services.flatpak.enable = true;

  hardware.opentabletdriver.enable = true;

  # hyprland 0.56 from unstable, to test amane against it (amane issue #7)
  programs.hyprland = {
    enable = true;
    package = unstable.hyprland;
    portalPackage = unstable.xdg-desktop-portal-hyprland;
  };

  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    powerManagement.enable = true;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  system.stateVersion = stateVersion;
}
