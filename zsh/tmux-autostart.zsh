# Sourced by .zshrc: start tmux in the real terminals (Ghostty, Alacritty); shells in IDEs or app
# panels (Claude, IntelliJ, VS Code) stay plain. Each terminal window gets a session of its own,
# never one that is already shown in another window (that would only mirror it):
#   1. main, if no window shows it
#   2. otherwise the most recently used session that no window shows (never the scratch popup)
#   3. otherwise a new numbered session (prefix w switches between them)
# Ghostty restores several windows at once, so the choice runs under a lock and the chosen session
# is claimed with this shell's pid (the tmux client's pid after exec); without that, every window
# sees main free and they all attach to it.
[[ -o interactive && -z $TMUX && ( $TERM_PROGRAM == ghostty || -n $ALACRITTY_WINDOW_ID ) ]] &&
  command -v tmux >/dev/null 2>&1 || return 0

# _tmux_free <session>: it exists, no client shows it and no starting window has claimed it
_tmux_free() {
  local info pid
  info=$(tmux display -p -t "=$1:" '#{session_attached} #{@autostart_claim}' 2>/dev/null) || return 1
  [[ -n $info ]] && (( ${info%% *} == 0 )) || return 1
  pid=${info#* }
  # a claim counts until that shell has become a tmux client (or died)
  ! { [[ -n $pid ]] && kill -0 $pid 2>/dev/null &&
    ! tmux list-clients -F '#{client_pid}' 2>/dev/null | grep -qx -- $pid }
}

_tmux_pick() {
  local dir since s
  if ! tmux has-session 2>/dev/null; then
    # first window after tmux starts: continuum restores the saved sessions in the background.
    # Flag it, so the windows starting alongside wait for those sessions instead of creating new
    # ones; the post-restore hook in tmux.conf clears the flag.
    tmux new-session -d -s main || return
    dir=$(tmux show -gqv @resurrect-dir)
    dir=${dir/#\~/$HOME}
    dir=${dir:-${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect}
    [[ $(tmux show -gqv @continuum-restore) == on && -e $dir/last ]] &&
      tmux set -g @autostart_restoring $EPOCHSECONDS
    print main
    return
  fi
  # restore skipped or stuck: give up waiting after a few seconds
  while since=$(tmux show -gqv @autostart_restoring) && [[ -n $since ]] &&
    (( EPOCHSECONDS - since < 8 )); do
    sleep 0.1
  done
  _tmux_free main && { print main; return }
  for s in ${(f)"$(tmux list-sessions -F '#{?session_last_attached,#{session_last_attached},0} #{session_activity} #{session_name}' 2>/dev/null |
    sort -rn -k1,1 -k2,2 | cut -d' ' -f3-)"}; do
    [[ $s != (main|scratch) ]] && _tmux_free $s && { print -r -- $s; return }
  done
  if tmux has-session -t '=main' 2>/dev/null; then
    tmux new-session -d -P -F '#{session_name}'
  else
    tmux new-session -d -s main && print main
  fi
}

_tmux_target= _tmux_lock_file="${TMUX_TMPDIR:-${TMPDIR:-/tmp}}/tmux-autostart-$UID.lock"
# the lock fd is close-on-exec (no -e), so neither the tmux client nor the server keeps it
if zmodload zsh/system zsh/datetime 2>/dev/null && : >>$_tmux_lock_file &&
  zsystem flock -t 15 -i 0.05 -f _tmux_lock $_tmux_lock_file 2>/dev/null; then
  _tmux_target=$(_tmux_pick)
  [[ -n $_tmux_target ]] && tmux set -t "=$_tmux_target:" @autostart_claim $$
  zsystem flock -u $_tmux_lock
fi
unfunction _tmux_free _tmux_pick
unset _tmux_lock _tmux_lock_file
[[ -n $_tmux_target ]] && exec tmux attach -t "=$_tmux_target"
unset _tmux_target
# no lock (timeout): a new session is safe, attaching main could mirror another window
exec tmux new-session
