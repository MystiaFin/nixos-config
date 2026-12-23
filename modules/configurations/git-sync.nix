{ config, pkgs, ... }:

let
  user = config.custom.username;

  pull = pkgs.writeShellScript "config-pull" (builtins.readFile ../../scripts/config-pull.sh);

  push = pkgs.writeShellScript "config-push" (builtins.readFile ../../scripts/config-push.sh);
in
{
  # pulls at boot (waiting for internet), pushes in ExecStop at shutdown.
  # Type=simple so the wait doesn't hold up boot; ordered after network-online,
  # so it stops before the network goes down.
  systemd.services.git-sync = {
    description = "Pull ~/nixos and ~/orchestrator at boot, push them at shutdown";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [
      pkgs.git
      pkgs.openssh
    ];
    serviceConfig = {
      Type = "simple";
      RemainAfterExit = true;
      User = user;
      ExecStart = pull;
      ExecStop = push;
      TimeoutStopSec = 60;
    };
  };
}
