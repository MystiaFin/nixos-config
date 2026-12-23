#!/usr/bin/env bash

NIXOS_DIR="$HOME/nixos"
AGENT_DIR="$HOME/orchestrator"

dirs=("$NIXOS_DIR" "$AGENT_DIR")

# network-online only means a connection is up, not that github answers
until git -C "$NIXOS_DIR" ls-remote origin HEAD; do
	sleep 10
done

for element in "${dirs[@]}"; do
	if [ ! -d "$element" ]; then
		continue
	fi

	git -C "$element" pull
done
