#!/usr/bin/env bash

NIXOS_DIR="$HOME/nixos"
AGENT_DIR="$HOME/orchestrator"

dirs=("$NIXOS_DIR" "$AGENT_DIR")

COMMIT_MSG="Auto Commit $(date +"%d %b %Y")"

# no internet at shutdown: skip everything
for element in "${dirs[@]}"; do
	if [ ! -d "$element" ]; then
		continue
	fi

	if ! git -C "$element" ls-remote origin HEAD; then
		exit 0
	fi
done

for element in "${dirs[@]}"; do
	if [ ! -d "$element" ]; then
		continue
	fi

	git -C "$element" add .
	git -C "$element" commit -m "$COMMIT_MSG"
	git -C "$element" push
done
