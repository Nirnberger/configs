#!/usr/bin/env zsh
# Tests <prefix> e from tmux/tmux.conf: the pane's whole scrollback opens as text in nvim in a
# popup, cursor at the end, and the temp file is gone once the popup closes.
# Runs on private sockets with only the bind line of tmux.conf and a fake nvim that records its
# file, never the real tmux server.
# Usage: zsh tmux/tests/scrollback.zsh
emulate -R zsh

repo=${0:A:h:h}
# short path: unix socket paths are limited to ~104 bytes on macOS
tmp=$(mktemp -d /tmp/tmux-sb.XXXXXX) || exit 1
outer=(tmux -S $tmp/outer.sock -f /dev/null)
inner() { env -u TMUX TMPDIR=$tmp/t PATH=$tmp/bin:$PATH tmux -S $tmp/inner.sock -f /dev/null "$@" }
cleanup() {
  inner kill-server 2>/dev/null
  $outer kill-server 2>/dev/null
  rm -rf $tmp
}
trap cleanup EXIT

failures=0 checks=0
check() { # check <description> <command...>
  (( checks++ ))
  if "${@:2}"; then print "ok   $1"; else print "FAIL $1"; (( failures++ )); fi
}
wait_for() {
  local i
  for (( i = 0; i < 50; i++ )); do eval $1 && return; sleep 0.1; done
}

# the bind, pointed at this checkout's scripts (in CI the repo isn't ~/.config)
grep -E '^bind e ' $repo/tmux.conf | sed "s|~/.config/tmux|$repo|" >$tmp/bind.conf
[[ -s $tmp/bind.conf ]] || { print "FAIL no 'bind e' line in $repo/tmux.conf"; exit 1 }

mkdir -p $tmp/bin $tmp/t
# fake nvim: keeps a copy of its file and its arguments, then quits (closes the popup)
cat >$tmp/bin/nvim <<EOF
#!/bin/sh
printf '%s\n' "\$@" >$tmp/args
for f; do :; done
cp "\$f" $tmp/seen
EOF
chmod +x $tmp/bin/nvim

# more lines than the window shows, one line wider than it (wraps), empty rows below the end
inner new-session -d -s main "seq 1 100; printf 'x%.0s' \$(seq 1 150); echo; echo last-line; exec sleep 600"
inner source-file $tmp/bind.conf
$outer new-session -d -x 80 -y 24 "env -u TMUX tmux -S $tmp/inner.sock attach -t '=main'"
wait_for "inner list-clients | grep -q ."
wait_for "inner capture-pane -p -t '=main:' | grep -q last-line"

check "prefix e is bound" eval "inner list-keys -T prefix e | grep -q scrollback.sh"

$outer send-keys C-b e
wait_for "[[ -s $tmp/seen ]]"
check "nvim got the scrollback file" [ -s $tmp/seen ]
check "it holds the lines above the window" [ "$(head -1 $tmp/seen)" = 1 ]
check "the wrapped line is one line" eval "grep -qx 'x\{150\}' $tmp/seen"
check "it ends at the last output, no empty rows" [ "$(tail -1 $tmp/seen)" = last-line ]
check "nvim starts at the end, buffer not saved in sessions" \
  [ "$(head -3 $tmp/args | xargs)" = "+ -c setlocal buftype=nofile" ]
wait_for "[[ -z \$(ls $tmp/t) ]]"
check "temp file removed after the popup closes: $(ls $tmp/t)" [ -z "$(ls $tmp/t)" ]

print "$checks checks, $failures failed"
(( failures == 0 ))
