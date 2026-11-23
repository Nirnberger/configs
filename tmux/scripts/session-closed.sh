#!/usr/bin/env bash
# Runs after a session is closed: save the sessions that are left, or, when none is left,
# forget the save so the closed sessions don't come back on the next start.
dir="$(tmux show -gqv @resurrect-dir)"
dir="${dir:-$HOME/.local/share/tmux/resurrect}"
dir="${dir/#\~/$HOME}"
if [ -z "$(tmux list-sessions 2>/dev/null)" ]; then
  rm -f "$dir/last"
  tmux kill-server
else
  ~/.config/tmux/plugins/tmux-resurrect/scripts/save.sh
fi
