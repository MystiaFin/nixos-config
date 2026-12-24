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
      pkgs.gnugrep
      pkgs.nix
      pkgs.systemd
      pkgs.util-linux
    ];
    text = builtins.readFile ../../scripts/nixos-update.sh;
  };

  environment = {
    STATE = state;
    MAIN_USER = user;
    NIXOS_HOST = host;
  };
in
{
  # updater builds stay out of the way of whatever is running
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  # owned by the user so the Updates app can write "later" without sudo
  systemd.tmpfiles.rules = [ "d ${state} 0755 ${user} users -" ];

  # lets the Updates app start the update, pause and resume it without a password
  security.polkit.extraConfig = ''
    polkit.addRule(function (action, subject) {
      var units = ["nixos-update.service", "nixos-update-pause.service", "nixos-update-resume.service"];

      if (action.id == "org.freedesktop.systemd1.manage-units"
          && units.indexOf(action.lookup("unit")) >= 0
          && subject.user == "${user}") {
        return polkit.Result.YES;
      }
    });
  '';

  # nix flake update, nrs and hms, started by the Updates app
  systemd.services.nixos-update = {
    description = "Update";
    inherit environment;
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "/home/${user}/nixos";
      ExecStart = "${update}/bin/nixos-update";
      # /run/nixos-update holds the progress files for the shell; systemd deletes it when the service stops
      RuntimeDirectory = "nixos-update";
    };
  };

  # the 14-day reminder
  systemd.services.nixos-update-check = {
    description = "Check whether 14 days passed since the last update";
    inherit environment;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${update}/bin/nixos-update check";
    };
  };

  systemd.timers.nixos-update-check = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  # systemd's dbus policy lets only root freeze a unit, so the app starts these root services instead;
  # the builds run inside nix-daemon, so it is frozen along with the updater
  systemd.services.nixos-update-pause = {
    description = "Pause the running update";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl freeze nixos-update.service nix-daemon.service";
    };
  };

  systemd.services.nixos-update-resume = {
    description = "Resume the paused update";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl thaw nixos-update.service nix-daemon.service";
    };
  };

  # the hms half of the install; home-manager has to activate inside your user session
  systemd.user.services.nixos-update-home = {
    description = "Activate the home-manager generation built by nixos-update";
    unitConfig.ConditionUser = user;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${state}/home/activate";
    };
  };
}
