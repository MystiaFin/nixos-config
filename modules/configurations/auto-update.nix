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
    text = ''
      now=$(date +%s)
      last=$(cat ${state}/last 2>/dev/null || echo 0)

      if [ ! -e ${state}/accepted ]; then
        # ask again once the 14-day cooldown is over; `sysup` answers
        if [ $((now - last)) -ge $((14 * 86400)) ]; then
          touch ${state}/pending
        fi

        exit 0
      fi

      # light use = 5-minute load under a quarter of the cores
      read -r _ load5 _ < /proc/loadavg

      if ! awk -v load="$load5" -v cores="$(nproc)" 'BEGIN { exit !(load < cores / 4) }'; then
        exit 0
      fi

      rm ${state}/accepted

      cp flake.lock ${state}/flake.lock.old

      runuser -u ${user} -- nix flake update

      # the out-links keep both builds alive until the reboot
      if nix build --max-jobs 1 --cores 4 --out-link ${state}/system ".#nixosConfigurations.${host}.config.system.build.toplevel" \
        && nix build --max-jobs 1 --cores 4 --out-link ${state}/home ".#homeConfigurations.${host}.activationPackage"; then
        nix-env --profile /nix/var/nix/profiles/system --set "$(readlink ${state}/system)"

        ${state}/system/bin/switch-to-configuration boot

        touch ${state}/home-pending

        rm -f ${state}/failed

        date +%s > ${state}/last
      else
        # cp onto the existing file keeps it owned by the user
        cp ${state}/flake.lock.old flake.lock

        touch ${state}/failed
      fi
    '';
  };
in
{
  # updater builds stay out of the way of whatever is running
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  # owned by the user so `sysup` can answer without sudo
  systemd.tmpfiles.rules = [ "d ${state} 0755 ${user} users -" ];

  systemd.services.nixos-update = {
    description = "Update ~/nixos and stage the new generation for the next boot";
    unitConfig.ConditionACPower = true;
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "/home/${user}/nixos";
      ExecStart = "${update}/bin/nixos-update";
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
