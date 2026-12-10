#!/usr/bin/env zsh
# Tests the detach-on-destroy setting from tmux/tmux.conf: closing the last pane of a session in
# one terminal window must close only that window (or move it to a session no window shows),
# never move it onto the session another window shows.
# Runs on private sockets with only that one line of tmux.conf, never the real tmux server.
# Usage: zsh tmux/tests/detach-on-destroy.zsh
emulate -R zsh

conf=${0:A:h:h}/tmux.conf
# short path: unix socket paths are limited to ~104 bytes on macOS
tmp=$(mktemp -d /tmp/tmux-dod.XXXXXX) || exit 1
outer=(tmux -S $tmp/outer.sock -f /dev/null)
inner() { env -u TMUX tmux -S $tmp/inner.sock -f /dev/null "$@" }
cleanup() {
  inner kill-server 2>/dev/null
  $outer kill-server 2>/dev/null
  rm -rf $tmp
}
trap cleanup EXIT

grep -E '^set(-option)? -g detach-on-destroy ' $conf >$tmp/dod.conf
[[ -s $tmp/dod.conf ]] || { print "FAIL no global detach-on-destroy line in $conf"; exit 1 }

failures=0 checks=0
check() { # check <description> <command...>
  (( checks++ ))
  if "${@:2}"; then print "ok   $1"; else print "FAIL $1"; (( failures++ )); fi
}

# setup <sessions...>: a fresh server with these sessions and the setting from tmux.conf;
# the first two get a "terminal window" each (a pane of the outer tmux running a client)
setup() {
  inner kill-server 2>/dev/null; $outer kill-server 2>/dev/null; sleep 0.2
  local s
  for s in "$@"; do inner new-session -d -s $s; done
  inner source-file $tmp/dod.conf
  # quoted: the pane runs this with zsh, where a bare =name is an EQUALS expansion
  $outer new-session -d -x 80 -y 24 "env -u TMUX tmux -S $tmp/inner.sock attach -t '=$1'"
  $outer new-window -d "env -u TMUX tmux -S $tmp/inner.sock attach -t '=$2'"
  wait_for "[[ \$(clients) = '${${(o)@[1,2]}}' ]]"
}

wait_for() {
  local i
  for (( i = 0; i < 50; i++ )); do eval $1 && return; sleep 0.1; done
}

clients() { inner list-clients -F '#{client_session}' 2>/dev/null | sort | xargs }
windows() { $outer list-windows 2>/dev/null | grep -c . }
close_last_pane() { inner kill-pane -t "=$1:"; sleep 0.7 }

setup main freegraph
close_last_pane main
check "closing main leaves the other window on freegraph alone: $(clients)" [ "$(clients)" = freegraph ]
check "the window that showed main closes" [ "$(windows)" = 1 ]

setup main freegraph boxes
close_last_pane main
check "closing main moves that window to the detached session: $(clients)" [ "$(clients)" = "boxes freegraph" ]

# the scratch popup turns detach-on-destroy on for its session: ending it closes the popup
setup scratch freegraph main
inner set -t '=scratch:' detach-on-destroy on
inner kill-session -t '=scratch'
sleep 0.7
check "ending scratch closes its client even with a detached session: $(clients)" [ "$(clients)" = freegraph ]

print "$checks checks, $failures failed"
(( failures == 0 ))
