{ config, pkgs, ... }:

let
  user = config.custom.username;
  host = config.networking.hostName;
  state = "/var/lib/nixos-update";

  update = pkgs.writeShellApplication {
    name = "nixos-update";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gawk
      pkgs.git
      pkgs.nix
      pkgs.util-linux
    ];
    text = builtins.readFile ../../scripts/nixos-update.sh;
  };
in
{
  # updater builds stay out of the way of whatever is running
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  # owned by the user so `sysup` can answer without sudo
  systemd.tmpfiles.rules = [ "d ${state} 0755 ${user} users -" ];

  # lets the user start the update and pause it (freezing nix-daemon too, where the builds run) without a password
  security.polkit.extraConfig = ''
    polkit.addRule(function (action, subject) {
      var units = ["nixos-update.service", "nix-daemon.service"];

      if (action.id == "org.freedesktop.systemd1.manage-units"
          && units.indexOf(action.lookup("unit")) >= 0
          && subject.user == "${user}") {
        return polkit.Result.YES;
      }
    });
  '';

  systemd.services.nixos-update = {
    description = "Update ~/nixos and stage the new generation for the next boot";
    environment = {
      STATE = state;
      MAIN_USER = user;
      NIXOS_HOST = host;
    };
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "/home/${user}/nixos";
      ExecStart = "${update}/bin/nixos-update";
      # /run/nixos-update holds the progress files for the shell; systemd deletes it when the service stops
      RuntimeDirectory = "nixos-update";
    };
  };

  systemd.timers.nixos-update = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = "*:0/15";
  };

  # home-manager has no boot mode, so the staged home generation activates at the next login
  systemd.user.services.nixos-update-home = {
    description = "Activate the home-manager generation staged by nixos-update";
    wantedBy = [ "default.target" ];
    unitConfig = {
      ConditionUser = user;
      ConditionPathExists = "${state}/home-pending";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${state}/home/activate";
      ExecStartPost = "${pkgs.coreutils}/bin/rm ${state}/home-pending";
    };
  };
}
