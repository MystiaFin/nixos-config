#!/bin/bash

if tmux list-sessions >/dev/null 2>&1; then
    claude-term --warm
    exit 0
fi

tmux new-session -d -s revival

restore_script="$(tmux show-options -gqv @resurrect-restore-script-path)"
if [ -n "$restore_script" ]; then
    tmux run-shell "$restore_script"
fi

tmux kill-session -t revival 2>/dev/null || true

# resurrect brings claude-warm back as a plain shell, so start it fresh
tmux kill-session -t =claude-warm 2>/dev/null || true
claude-term --warm
