#!/usr/bin/env bash

# STATE, MAIN_USER and NIXOS_HOST come from the nixos-update service in auto-update.nix

SYSTEM_TARGET=".#nixosConfigurations.$NIXOS_HOST.config.system.build.toplevel"
HOME_TARGET=".#homeConfigurations.$NIXOS_HOST.activationPackage"

# the pending file makes zsh ask you again, 14 days after the last update
mark_pending() {
	LAST=0
	NOW=$(date +%s)

	if [ -e "$STATE/last" ]; then
		LAST=$(cat "$STATE/last")
	fi

	DAYS=$(( (NOW - LAST) / 86400 ))

	if [ "$DAYS" -ge 14 ]; then
		touch "$STATE/pending"
	fi
}

# a failed build puts the old flake.lock back and tells zsh
restore_lock() {
	# cp onto the existing file keeps it owned by the user
	cp "$STATE/flake.lock.old" flake.lock
	touch "$STATE/failed"
}

# `sysup yes` creates the accepted file
if [ ! -e "$STATE/accepted" ]; then
	mark_pending
	exit 0
fi

# only update when idle: 5-minute load below a quarter of the cores
LOAD=$(cut -d ' ' -f 2 /proc/loadavg | cut -d . -f 1)
CORES=$(nproc)

if [ "$LOAD" -ge $((CORES / 4)) ]; then
	exit 0
fi

rm "$STATE/accepted"
cp flake.lock "$STATE/flake.lock.old"
runuser -u "$MAIN_USER" -- nix flake update

# the out-links keep both builds alive until the reboot
if ! nix build --max-jobs 1 --cores 4 --out-link "$STATE/system" "$SYSTEM_TARGET"; then
	restore_lock
	exit 0
fi

if ! nix build --max-jobs 1 --cores 4 --out-link "$STATE/home" "$HOME_TARGET"; then
	restore_lock
	exit 0
fi

# make the new system the default boot entry, without switching to it now
SYSTEM=$(readlink "$STATE/system")
nix-env --profile /nix/var/nix/profiles/system --set "$SYSTEM"
"$STATE/system/bin/switch-to-configuration" boot

# home-manager has no boot mode, so the login service activates it later
touch "$STATE/home-pending"
rm -f "$STATE/failed"
date +%s > "$STATE/last"
