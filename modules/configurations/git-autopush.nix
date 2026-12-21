{ config, pkgs, ... }:

let
  user = config.custom.username;

  push = pkgs.writeShellScript "nixos-autopush" ''
    git add .

    # nothing to commit is not an error
    git commit -m "commit" || true

    git push
  '';
in
{
  # starts at boot and does nothing; the work happens in ExecStop at shutdown.
  # ordered after network-online, so it stops before the network goes down.
  systemd.services.nixos-autopush = {
    description = "Commit and push ~/nixos on shutdown";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [
      pkgs.git
      pkgs.openssh
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = user;
      WorkingDirectory = "/home/${user}/nixos";
      ExecStart = "${pkgs.coreutils}/bin/true";
      ExecStop = push;
      TimeoutStopSec = 60;
    };
  };
}
