#!/usr/bin/env bash

# STATE, MAIN_USER and NIXOS_HOST come from auto-update.nix;
# RUNTIME_DIRECTORY is /run/nixos-update, which systemd deletes when the service stops

# `nixos-update check` is the daily timer: 14 days after the last update,
# the pending file makes zsh and the Updates app say an update is available
if [ "${1:-}" = "check" ]; then
	LAST=0

	if [ -e "$STATE/last" ]; then
		LAST=$(cat "$STATE/last")
	fi

	DAYS=$(( ($(date +%s) - LAST) / 86400 ))

	if [ "$DAYS" -ge 14 ]; then
		touch "$STATE/pending"
	fi

	exit 0
fi

# what the Updates app shows as the current step
write_step() {
	echo "$1" > "$RUNTIME_DIRECTORY/step"
}

# turns nix's internal-json log into the files the Updates page reads:
# progress (a percent from $1 to $1 + $2, from the build and download counts),
# activity (the package being built or downloaded)
# and packages (every package of this step, a state and a name per line);
# nix's messages go on to the journal as plain text, where the page reads them on a failure
write_log() {
	awk -v base="$1" -v span="$2" \
		-v progress="$RUNTIME_DIRECTORY/progress" \
		-v activity="$RUNTIME_DIRECTORY/activity" \
		-v packages="$RUNTIME_DIRECTORY/packages" \
		-v apps="$RUNTIME_DIRECTORY/apps" '
		function write(file, text) {
			print text > file
			close(file)
		}

		# the apps you launch, from the apps file; libraries and other dependencies stay off the list
		BEGIN {
			while ((getline app < apps) > 0) {
				is_app[app] = 1
			}
		}

		# waiting, downloading, building or done
		function set_state(name, new_state) {
			# "firefox-133.0" is listed as the app "firefox"
			base = name
			sub(/-[0-9].*$/, "", base)

			if (!(base in is_app)) {
				return
			}

			if (!(name in state)) {
				count++
				order[count] = name
			}

			state[name] = new_state

			for (i = 1; i <= count; i++) {
				print state[order[i]] "\t" order[i] > packages
			}

			close(packages)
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
			name = package($0)

			match($0, /"id":[0-9]+/)
			ids[substr($0, RSTART + 5, RLENGTH - 5)] = name

			set_state(name, "building")

			building = "Building " name
			write(activity, building)
			next
		}

		# a build or download finished
		/"action":"stop"/ {
			match($0, /"id":[0-9]+/)
			id = substr($0, RSTART + 5, RLENGTH - 5)

			if (id in ids) {
				set_state(ids[id], "done")
			}

			next
		}

		# a line of the build output of that package, like "Compiling serde v1.0.228" from cargo
		/"action":"result"/ && /"type":101}$/ {
			match($0, /"fields":\["([^"\\]|\\.)*"/)
			line = substr($0, RSTART + 11, RLENGTH - 12)
			gsub(/\\u001b\[[0-9;]*m/, "", line)
			write(activity, building ": " line)
			next
		}

		# one package being downloaded
		/"action":"start"/ && /"type":108}$/ {
			name = package($0)

			match($0, /"id":[0-9]+/)
			ids[substr($0, RSTART + 5, RLENGTH - 5)] = name

			set_state(name, "downloading")

			write(activity, "Downloading " name)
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

			# "these 12 derivations will be built:" and "these 340 paths will be fetched:"
			# list every package of this step, one store path per line
			if (text ~ /will be (built|fetched)/) {
				total = split(text, lines, "\n")

				for (j = 1; j <= total; j++) {
					if (lines[j] ~ /\/nix\/store\//) {
						set_state(package(lines[j]), "waiting")
					}
				}
			}
		}
	'
}

# the Updates app starts this: nix flake update, then nrs, then hms.
# nrs and hms are split into nix build plus activation, because nix build is what can write
# the internal-json log the progress bar and the clean log come from
echo 0 > "$RUNTIME_DIRECTORY/progress"

# the apps you launch are the packages behind the desktop entries in these folders
APP_FOLDERS=(
	/run/current-system/sw/share/applications
	"/etc/profiles/per-user/$MAIN_USER/share/applications"
	"/home/$MAIN_USER/.nix-profile/share/applications"
)

# a folder that doesn't exist gives no entries instead of a literal *.desktop
shopt -s nullglob

for FOLDER in "${APP_FOLDERS[@]}"; do
	for ENTRY in "$FOLDER"/*.desktop; do
		# /nix/store/<hash>-firefox-133.0/share/applications/firefox.desktop
		STORE_PATH=$(readlink -f "$ENTRY")

		# firefox-133.0/share/applications/firefox.desktop
		PACKAGE=${STORE_PATH#/nix/store/*-}

		# firefox-133.0
		PACKAGE=${PACKAGE%%/*}

		# firefox
		echo "${PACKAGE%%-[0-9]*}"
	done
done > "$RUNTIME_DIRECTORY/apps"

# a retry after a failure keeps the versions the failed run already fetched
if [ ! -e "$STATE/failed" ]; then
	# what "Roll back" on the Updates page puts back
	cp flake.lock "$STATE/flake.lock.before"

	# the names of the flake's inputs from flake.lock, like nixpkgs and home-manager
	NAMES_EXPR="builtins.attrNames (builtins.fromJSON (builtins.readFile $PWD/flake.lock)).nodes.root.inputs"

	NAMES=$(nix eval --raw --impure --expr "builtins.concatStringsSep \" \" ($NAMES_EXPR)")

	read -ra ALL <<< "$NAMES"

	# every input minus the ones pinned on the Updates page
	INPUTS=()

	for INPUT in "${ALL[@]}"; do
		if ! grep -qxs "$INPUT" "$STATE/pinned"; then
			INPUTS+=("$INPUT")
		fi
	done

	# nix flake update with no names would update every input, so with everything pinned it is skipped
	if [ "${#INPUTS[@]}" -gt 0 ]; then
		write_step "Checking for new versions"

		if ! runuser -u "$MAIN_USER" -- nix flake update "${INPUTS[@]}" --log-format internal-json 2>&1 | write_log 0 0; then
			touch "$STATE/failed"
			exit 0
		fi
	fi
fi

# run as the user, git refuses a repo owned by someone else; the system build is 0-90%, home 90-100%;
# --keep-going finishes every other package when one fails, so a retry only builds what failed
write_step "Building the system"

if ! runuser -u "$MAIN_USER" -- nix build --keep-going --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/system" ".#nixosConfigurations.$NIXOS_HOST.config.system.build.toplevel" 2>&1 | write_log 0 90; then
	touch "$STATE/failed"
	exit 0
fi

write_step "Building your apps and settings"

if ! runuser -u "$MAIN_USER" -- nix build --keep-going --max-jobs 1 --cores 4 --log-format internal-json --out-link "$STATE/home" ".#homeConfigurations.$NIXOS_HOST.activationPackage" 2>&1 | write_log 90 10; then
	touch "$STATE/failed"
	exit 0
fi

# the activation half of nrs
write_step "Installing"

SYSTEM=$(readlink "$STATE/system")
nix-env --profile /nix/var/nix/profiles/system --set "$SYSTEM"
"$STATE/system/bin/switch-to-configuration" switch

# the activation half of hms, inside your user session
systemctl --machine "$MAIN_USER@" --user start nixos-update-home.service

rm -f "$STATE/failed" "$STATE/pending"
date +%s > "$STATE/last"
