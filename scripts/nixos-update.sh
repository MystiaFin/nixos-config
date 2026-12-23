#!/usr/bin/env bash

# STATE, MAIN_USER and NIXOS_HOST come from the nixos-update service in auto-update.nix;
# RUNTIME_DIRECTORY is /run/nixos-update, which systemd deletes when the service stops

SYSTEM_TARGET=".#nixosConfigurations.$NIXOS_HOST.config.system.build.toplevel"
HOME_TARGET=".#homeConfigurations.$NIXOS_HOST.activationPackage"

# the pending file makes zsh and the Updates app ask you again, 14 days after the last update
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

# a failed step puts the old flake.lock back and tells zsh and the Updates app
restore_lock() {
	# cp onto the existing file keeps it owned by the user
	cp "$STATE/flake.lock.old" flake.lock
	touch "$STATE/failed"
}

# what the Updates app shows as the current step
write_step() {
	echo "$1" > "$RUNTIME_DIRECTORY/step"
}

# turns nix's internal-json log into the files the Updates app reads:
# progress (a percent from $1 to $1 + $2, from the build and download counts)
# and activity (the package being built or downloaded);
# nix's messages go on to the journal as plain text, where the app reads them on a failure
write_log() {
	awk -v base="$1" -v span="$2" \
		-v progress="$RUNTIME_DIRECTORY/progress" \
		-v activity="$RUNTIME_DIRECTORY/activity" '
		function write(file, text) {
			print text > file
			close(file)
		}

		# the first store path in the line, without /nix/store/<32-character hash>- and .drv
		function package(line) {
			match(line, /\/nix\/store\/[^"]+/)
			name = substr(line, RSTART + 44, RLENGTH - 44)
			sub(/\.drv$/, "", name)
			return name
		}

		# the builds (104) and downloads (103) counters
		/"action":"start"/ && /"type":10[34]}$/ {
			match($0, /"id":[0-9]+/)
			tracked[substr($0, RSTART + 5, RLENGTH - 5)] = 1
			next
		}

		# one package being built
		/"action":"start"/ && /"type":105}$/ {
			write(activity, "Building " package($0))
			next
		}

		# one package being downloaded
		/"action":"start"/ && /"type":108}$/ {
			write(activity, "Downloading " package($0))
			next
		}

		# [done, expected, running, failed] for a counter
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
				write(progress, int(base + span * all_done / all_expected))
			}

			next
		}

		# the message text without its json escapes and terminal colors
		/"action":"msg"/ {
			match($0, /"msg":"([^"\\]|\\.)*"/)
			text = substr($0, RSTART + 7, RLENGTH - 8)
			gsub(/\\u001b\[[0-9;]*m/, "", text)
			gsub(/\\n/, "\n", text)
			gsub(/\\"/, "\"", text)
			print text
		}
	'
}

# `sysup yes` and the Updates app create the accepted file and start this service right away;
# the 15-minute timer only marks the update as pending
if [ ! -e "$STATE/accepted" ]; then
	mark_pending
	exit 0
fi

rm "$STATE/accepted"
echo 0 > "$RUNTIME_DIRECTORY/progress"
cp flake.lock "$STATE/flake.lock.old"

write_step "Checking for new versions"

if ! runuser -u "$MAIN_USER" -- nix flake update --log-format internal-json 2>&1 | write_log 0 0; then
	restore_lock
	exit 0
fi

# run as the user like the flake update, git refuses a repo owned by someone else;
# the out-links keep both builds alive until the reboot; the system build is 0-90%, home 90-100%
write_step "Downloading and building the system"

if ! runuser -u "$MAIN_USER" -- nix build --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/system" "$SYSTEM_TARGET" 2>&1 | write_log 0 90; then
	restore_lock
	exit 0
fi

write_step "Downloading and building your apps and settings"

if ! runuser -u "$MAIN_USER" -- nix build --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/home" "$HOME_TARGET" 2>&1 | write_log 90 10; then
	restore_lock
	exit 0
fi

# make the new system the default boot entry, without switching to it now
write_step "Setting up the next boot"

SYSTEM=$(readlink "$STATE/system")
nix-env --profile /nix/var/nix/profiles/system --set "$SYSTEM"
"$STATE/system/bin/switch-to-configuration" boot

# home-manager has no boot mode, so the login service activates it later
touch "$STATE/home-pending"
rm -f "$STATE/failed"
date +%s > "$STATE/last"
