typeset -U path PATH

path=(
  /opt/homebrew/bin
  /opt/homebrew/sbin
  "$HOME/.local/bin"
  $path
)

export PATH

# Java: native (arm64) JDK 21 from brew; the one in ~/Library/Java is an x86 build
if [ -d /opt/homebrew/opt/openjdk@21 ]; then
  export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home
  path=("$JAVA_HOME/bin" $path)
fi

# History: /etc/zshrc caps SAVEHIST at 1000 (HISTFILESIZE is bash-only).
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt extended_history   # start time and duration per entry
setopt share_history      # append right away, other panes see new commands
setopt hist_ignore_all_dups hist_reduce_blanks
setopt hist_ignore_space  # " cmd" stays out of the history (tokens, one-offs)

nconf() { (cd ~/.config/nvim && nvim init.lua) }  # subshell: the cd stays inside
fzf_history() { eval "$(history | fzf +s --tac | sed 's/ *[0-9]* *//')"; }

alias mtest='npm test -- --no-bail'
alias rhis="fzf_history"
alias zconf="nvim ~/.zshrc"
alias rsource="source ~/.zshrc"
alias ls="eza --group-directories-first"
alias ll="eza -lah --git --group-directories-first"
alias lt="eza --tree -L2"
alias cat="bat --paging=never"
alias fman='compgen -c | fzf | xargs man'
alias suml='awk "{ sum+=\$1 } END { print sum }"'
alias sshpw="ssh -o PreferredAuthentications=password"
alias ..='cd ..'
alias ...='cd ../..'

# Init scripts of zoxide, fzf and starship are cached: generating them costs ~100 ms each.
# The cache is rebuilt when the tool's binary is newer (e.g. after brew upgrade).
_cached_init() {
  local name=$1; shift
  local bin=${commands[$1]} cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/$name.zsh
  [[ -n $bin ]] || return
  if [[ ! -s $cache || $bin -nt $cache ]]; then
    mkdir -p ${cache:h} && "$@" >| $cache
  fi
  source $cache
}

_cached_init zoxide zoxide init zsh

# Slow lookups (~90-180 ms) run once in the shell that starts tmux; every tmux pane inherits them.
[[ -z $DBUS_LAUNCHD_SESSION_BUS_SOCKET ]] &&
  export DBUS_LAUNCHD_SESSION_BUS_SOCKET=$(launchctl getenv DBUS_LAUNCHD_SESSION_BUS_SOCKET)

# Load Angular CLI autocompletion.
# Defer Angular completion; generate once and reuse a file instead of subshell every startup
if [[ ! -s ~/.zsh/completions/_ng ]] && command -v ng >/dev/null 2>&1; then
  mkdir -p ~/.zsh/completions
  ng completion script > ~/.zsh/completions/_ng 2>/dev/null || true
fi
fpath=(~/.zsh/completions $fpath)


# Machine-local config, not in this repo: work setup (AWS, company tokens), secrets.
# Loaded before tmux starts, so every tmux pane inherits what it exports.
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
for f in ~/.zshrc.d/*.zsh(N); do source $f; done
unset f

# persistent tmux session on startup if not open already
# only in the real terminals: shells in IDEs or app panels (Claude, IntelliJ, VS Code) stay plain
if [[ -o interactive ]] && command -v tmux >/dev/null 2>&1 && [[ -z "$TMUX" ]] &&
  [[ "$TERM_PROGRAM" == ghostty || -n "$ALACRITTY_WINDOW_ID" ]]; then
  # main already open in a terminal window: a second window would only mirror it,
  # so it gets its own session (prefix w switches between them).
  # Ghostty restores several windows at once, so the choice runs under a lock and the chosen
  # session is claimed with this shell's pid (the tmux client's pid after exec); without that,
  # every window sees main free and they all attach to it.
  _tmux_taken() {
    local info pid
    info=$(tmux display -p -t "=$1:" '#{session_attached} #{@autostart_claim}' 2>/dev/null) || return 1
    (( ${info%% *} > 0 )) && return 0
    pid=${info#* }
    # claimed by a shell that has not attached yet
    [[ -n $pid ]] && kill -0 $pid 2>/dev/null &&
      ! tmux list-clients -F '#{client_pid}' 2>/dev/null | grep -qx -- $pid
  }
  _tmux_target= _tmux_lock_file="${TMUX_TMPDIR:-${TMPDIR:-/tmp}}/tmux-autostart-$UID.lock"
  if zmodload zsh/system 2>/dev/null && : >> $_tmux_lock_file &&
    zsystem flock -t 5 -f _tmux_lock $_tmux_lock_file 2>/dev/null; then
    if ! tmux has-session -t '=main' 2>/dev/null; then
      tmux new-session -d -s main && _tmux_target=main
    elif ! _tmux_taken main; then
      _tmux_target=main
    else
      _tmux_target=$(tmux new-session -d -P -F '#{session_name}')
    fi
    [[ -n $_tmux_target ]] && tmux set -t "=$_tmux_target:" @autostart_claim $$
    zsystem flock -u $_tmux_lock
  fi
  unfunction _tmux_taken
  unset _tmux_lock _tmux_lock_file
  [[ -n $_tmux_target ]] && exec tmux attach -t "=$_tmux_target"
  # no lock (zsh/system missing, timeout): unguarded fallback
  [[ -n "$(tmux list-clients -t main 2>/dev/null)" ]] && exec tmux new-session
  exec tmux new-session -A -s main
fi

# Docker CLI completions (Docker Desktop)
fpath=("$HOME/.docker/completions" $fpath)

autoload -Uz compinit
# full security check (compaudit) only once a day, otherwise reuse the dump
_zcomp_stale=(~/.zcompdump(N.mh+24))
if (( $#_zcomp_stale )) || [[ ! -s ~/.zcompdump ]]; then
  compinit -d ~/.zcompdump
else
  compinit -C -d ~/.zcompdump
fi
unset _zcomp_stale

# Tab completion through fzf (brew install fzf-tab). Loaded after compinit and before
# fzf's own init (its ** completion falls back to fzf-tab) and the widget-wrapping plugins.
if [[ -f /opt/homebrew/share/fzf-tab/fzf-tab.zsh ]]; then
  source /opt/homebrew/share/fzf-tab/fzf-tab.zsh
  zstyle ':completion:*' menu no                      # fzf-tab replaces the menu
  zstyle ':completion:*:descriptions' format '[%d]'   # group headers, F1 / F2 switch groups
  zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
  zstyle ':fzf-tab:*' use-fzf-default-opts yes        # colors from FZF_DEFAULT_OPTS below
  zstyle ':fzf-tab:complete:(cd|z|__zoxide_z):*' fzf-preview 'eza -1 --color=always --group-directories-first $realpath'
fi

export PATH="$HOME/bin:$PATH"

# fzf: fd for file lists (respects .gitignore, shows dotfiles), bat preview, Tokyo Night colors
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border --color=bg+:#292e42,fg+:#c0caf5,hl:#7aa2f7,hl+:#7dcfff,pointer:#ff9e64,prompt:#7aa2f7,info:#565f89'
export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree -L2 --color=always {}'"
_cached_init fzf fzf --zsh
_cached_init starship starship init zsh

# brew install zsh-autosuggestions (Brewfile)
[[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Node versions per project (.node-version, .nvmrc or engines.node), switched on cd.
# Not cached like the inits above: the output holds a per-shell path.
if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --use-on-cd --version-file-strategy=recursive --resolve-engines)"
fi

# Syntax highlighting while typing (brew install zsh-syntax-highlighting).
# Has to be sourced last: it wraps every widget defined before it.
[[ -f /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
