#!/usr/bin/env zsh
# Tests zsh/tmux-autostart.zsh: terminal windows that start at the same time (Ghostty restoring
# its windows) must each end up in their own session, never two on one.
# Runs on private sockets with an empty HOME, so neither the real tmux server nor tmux.conf is used.
# Usage: zsh zsh/tests/tmux-autostart.zsh
emulate -R zsh
zmodload zsh/system

snippet=${0:A:h:h}/tmux-autostart.zsh
# short path: unix socket paths are limited to ~104 bytes on macOS
tmp=$(mktemp -d /tmp/tmux-autostart.XXXXXX) || exit 1
outer=(tmux -S $tmp/outer.sock -f /dev/null)
inner_env=(HOME=$tmp/home XDG_CONFIG_HOME=$tmp/home/.config TMUX_TMPDIR=$tmp/inner TERM=xterm-256color)
inner() { env -u TMUX $inner_env tmux "$@" }
cleanup() {
  inner kill-server 2>/dev/null
  $outer kill-server 2>/dev/null
  rm -rf $tmp
}
trap cleanup EXIT
mkdir -p $tmp/home $tmp/inner

failures=0 checks=0
check() { # check <description> <command...>
  (( checks++ ))
  if "${@:2}"; then print "ok   $1"; else print "FAIL $1"; (( failures++ )); fi
}

# start_windows <n>: n "terminal windows" (panes of an outer tmux) start their shell at once
start_windows() {
  local i cmd before=$(client_count)
  rm -f $tmp/go
  # every shell waits for the go file (10 ms polls), so they all run the autostart at once
  cmd="env -u TMUX $inner_env TERM_PROGRAM=ghostty zsh -f -i -c 'zmodload zsh/zselect; until [[ -e $tmp/go ]]; do zselect -t 1; done; source $snippet'"
  $outer has-session 2>/dev/null && $outer new-window -d $cmd || $outer new-session -d -x 100 -y 30 $cmd
  for (( i = 2; i <= $1; i++ )); do $outer new-window -d $cmd; done
  sleep 1
  : >$tmp/go
  wait_clients $(( before + $1 ))
}

wait_clients() {
  local i
  for (( i = 0; i < 50; i++ )); do
    (( $(client_count) >= $1 )) && break
    sleep 0.1
  done
  sleep 0.5 # let late (wrong) attaches show up too
}

client_count() { inner list-clients 2>/dev/null | grep -c . }
client_sessions() { inner list-clients -F '#{client_session}' 2>/dev/null | sort }
clients_distinct() {
  local all=$(client_sessions)
  [[ $(print -r -- $all | grep -c .) -eq $1 && $(print -r -- $all | sort -u | grep -c .) -eq $1 ]]
}
lock_free() {
  local fd
  : >>$tmp/inner/tmux-autostart-$UID.lock
  zsystem flock -t 0 -f fd $tmp/inner/tmux-autostart-$UID.lock 2>/dev/null && zsystem flock -u $fd
}
reset() { inner kill-server 2>/dev/null; $outer kill-server 2>/dev/null; sleep 0.3 }

start_windows 1
check "a single window attaches to main" [ "$(client_sessions)" = main ]

reset
start_windows 3
check "3 windows started at once get 3 different sessions: $(client_sessions | xargs)" clients_distinct 3
check "one of them is main" eval 'client_sessions | grep -qx main'
check "the lock is free while the clients run (tmux does not inherit it)" lock_free

inner detach-client -s main
start_windows 1
check "a new window takes main again once its window is gone" eval 'inner list-clients -t main | grep -q .'

# detached sessions are reused: main first, then the most recently used one, never scratch
reset
inner new-session -d -s old
sleep 1.1 # session_activity has a resolution of seconds
inner new-session -d -s freegraph
inner new-session -d -s scratch
inner new-session -d -s main
start_windows 2
check "2 windows take main and the most recent detached session: $(client_sessions | xargs)" \
  [ "$(client_sessions | xargs)" = "freegraph main" ]
start_windows 2
check "then the older one, then a new session: $(client_sessions | xargs)" \
  eval '[[ $(client_sessions | grep -c .) -eq 4 ]] && client_sessions | grep -qx old && clients_distinct 4'
check "the scratch popup session is never taken" eval '! client_sessions | grep -qx scratch'

# tmux start with a saved state: windows starting alongside wait for the restored sessions.
# A stand-in for continuum restores freegraph after a second and runs the post-restore hook.
reset
mkdir -p $tmp/home/.config/tmux $tmp/home/.local/share/tmux/resurrect
touch $tmp/home/.local/share/tmux/resurrect/last
cat >$tmp/home/.config/tmux/tmux.conf <<'CONF'
set -g @continuum-restore on
run-shell -b 'sleep 1; tmux new-session -d -s freegraph; tmux set -gu @autostart_restoring'
CONF
start_windows 2
check "after a restore the windows show main and the restored session: $(client_sessions | xargs)" \
  [ "$(client_sessions | xargs)" = "freegraph main" ]
rm -r $tmp/home/.config/tmux

print "$checks checks, $failures failed"
(( failures == 0 ))
