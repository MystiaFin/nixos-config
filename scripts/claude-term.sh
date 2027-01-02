#!/usr/bin/env bash

VAULT="$HOME/orchestrator"
WARM="claude-warm"

# one claude always sits started in a detached tmux session, so the key only attaches
start_warm() {
	tmux new-session -d -s "$WARM" -c "$VAULT" fish -i -c "claude; exec fish"
}

if [ "${1:-}" = "--warm" ]; then
	tmux has-session -t "=$WARM" 2>/dev/null || start_warm
	exit 0
fi

if ! tmux has-session -t "=$WARM" 2>/dev/null; then
	start_warm
fi

session="orchestrator"

# resurrect can restore this session at boot, and renaming onto a taken name fails
if tmux has-session -t "=$session" 2>/dev/null; then
	exec foot \
		@TERMINAL_FLAGS@ \
		tmux attach-session -t "=$session"
fi

tmux rename-session -t "=$WARM" "$session"

start_warm

# closing the window kills the session instead of leaving it detached
exec foot \
	@TERMINAL_FLAGS@ \
	tmux attach-session -t "=$session" \; set-option destroy-unattached on
