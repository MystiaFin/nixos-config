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

PROGRESS="$RUNTIME_DIRECTORY/progress"

# nix's internal-json log reports [done, expected, ...] for its builds (type 104) and downloads (type 103);
# this writes their sum as a percent from $1 to $1 + $2, and passes nix's messages on to the journal
write_progress() {
	awk -v base="$1" -v span="$2" -v out="$PROGRESS" '
		/"action":"start"/ && /"type":10[34]}$/ {
			match($0, /"id":[0-9]+/)
			tracked[substr($0, RSTART + 5, RLENGTH - 5)] = 1
			next
		}

		/"action":"result"/ && /"type":105}$/ {
			match($0, /"id":[0-9]+/)
			id = substr($0, RSTART + 5, RLENGTH - 5)

			if (!(id in tracked)) {
				next
			}

			match($0, /"fields":\[[0-9,]+\]/)
			split(substr($0, RSTART + 10, RLENGTH - 11), fields, ",")

			done[id] = fields[1]
			expected[id] = fields[2]

			all_done = 0
			all_expected = 0

			for (key in done) {
				all_done += done[key]
				all_expected += expected[key]
			}

			if (all_expected > 0) {
				print int(base + span * all_done / all_expected) > out
				close(out)
			}

			next
		}

		/"action":"msg"/ {
			print
		}
	'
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
echo 0 > "$PROGRESS"
cp flake.lock "$STATE/flake.lock.old"
runuser -u "$MAIN_USER" -- nix flake update

# the out-links keep both builds alive until the reboot; the system build is 0-90%, home 90-100%
if ! nix build --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/system" "$SYSTEM_TARGET" 2>&1 | write_progress 0 90; then
	restore_lock
	exit 0
fi

if ! nix build --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/home" "$HOME_TARGET" 2>&1 | write_progress 90 10; then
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
