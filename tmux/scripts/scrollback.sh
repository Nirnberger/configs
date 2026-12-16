#!/usr/bin/env bash
# prefix e: the pane's whole scrollback as plain text in nvim, in a popup, cursor at the end.
# Usage: scrollback.sh <pane id> <client name>
# A script instead of a plain display-popup bind: tmux 3.4 doesn't expand formats in the popup
# command, so it couldn't name the pane to capture.
pane=$1 client=$2
file=$(mktemp "${TMPDIR:-/tmp}/tmux-scrollback.XXXXXX") || exit 1
trap 'rm -f "$file"' EXIT

# -J joins wrapped lines but keeps trailing spaces: strip them and the empty rows below the prompt
tmux capture-pane -pJ -S - -t "$pane" |
  awk '{ sub(/[ \t]+$/, "") } $0 == "" { blank++; next } { while (blank) { print ""; blank-- } print }' >"$file" ||
  exit 1

# nofile: no "save changes?" on quit, and persistence.nvim leaves the folder's session alone
printf -v cmd 'nvim + -c %q %q' 'setlocal buftype=nofile' "$file"
# waits until the popup closes, so the trap only removes the file afterwards
tmux display-popup -c "$client" -t "$pane" -E -w 90% -h 90% -b rounded -T ' scrollback ' \
  -d '#{pane_current_path}' "$cmd"
