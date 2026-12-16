#configs

Lives directly in `~/.config`. `.gitignore` ignores everything except the folders listed in it,
so the other apps' config dirs never get committed.

| Folder | What |
| --- | --- |
| `nvim/` | Neovim (lazy.nvim, plugins pinned in `lazy-lock.json`) |
| `tmux/` | tmux, plugins via TPM (installed, not committed) |
| `ghostty/` | Ghostty terminal (installed by the `Brewfile`) |
| `zsh/` | `.zshrc`, symlinked to `~/.zshrc` by `install.sh`; `tmux-autostart.zsh`, sourced by it |

All key bindings: [KEYS.md](KEYS.md).

## New Mac

```bash
mkdir -p ~/.config && cd ~/.config
git init -b main
git remote add origin https://github.com/Nirnberger/configs.git
git fetch origin
git checkout -f main
./install.sh
```

Uses HTTPS since the new Mac has no SSH key yet. After adding one:
`git remote set-url origin git@github.com:Nirnberger/configs.git`.

Then:

- Open Ghostty: it starts zsh, which starts tmux. Only Ghostty and Alacritty do that; terminals
  inside IDEs or app panels stay a plain zsh.
- `install.sh` installs the nvim plugins, every Treesitter parser listed in `TS_PARSERS` in
  `install.sh` and every Mason package (language servers, formatters, debuggers).
- Dev boxes (`prefix D` in tmux) need Tailscale, `Host homeserver` (or `DEV_HOST` in `~/.zshenv`)
  in `~/.ssh/config`, and `~/bin/dev` from the server, which isn't in this repo. `install.sh`
  fetches it when the server is reachable; otherwise set those up and run it again. Until then
  `prefix D` only shows what's missing.
- tmux installs its plugins on first start. Later, `prefix + I` re-installs and `prefix + U` updates them. The prefix is `Ctrl+Space`.

## nvim layout

`nvim/init.lua` only loads `lua/renmons`, split by concern:

| File | What |
| --- | --- |
| `init.lua` | entry point: loads the modules below, then `nvim/local.lua` if present |
| `options.lua` | every `vim.opt` / `vim.g` (leader, editing, clipboard, `exrc`, Nerd Font flag) |
| `keymaps.lua` | global keymaps only |
| `ui.lua` | tab bar, mode cursor, highlights derived from the active colourscheme |
| `spell.lua` | spell checking for text filetypes and the `<leader>zz` walk-through |
| `diagnostics.lua` | diagnostic display setup and the `<leader>ud` toggle |
| `util.lua` | small helpers shared by the modules and plugin specs |
| `autocmds.lua` | trailing whitespace, reload files changed outside nvim |
| `lazy_init.lua` | lazy.nvim bootstrap and pinning |
| `plugins/*.lua` | one file per plugin: spec, opts, keys |

## Checks

`./check` runs every check; `./check nvim`, `./check shell` or `./check health` run one group.
It runs all steps of a group and lists the failed ones at the end. CI calls the same script:
`.github/workflows/nvim.yml` runs `./check nvim` when `nvim/` changes, `.github/workflows/shell.yml`
runs `./check shell` when `zsh/`, `install.sh`, `tmux/tmux.conf`, `tmux/scripts/` or `tmux/tests/`
change (both also when `check` itself changes).

- `nvim`:
  - `stylua --check nvim/lua nvim/tests`
  - every Lua file compiles (`loadfile`)
  - `:Lazy! restore` must not change `nvim/lazy-lock.json`
  - the spell unit checks in `nvim/tests/spell.lua`
  - blink.cmp finishes `setup()`
  - `nvim/tests/config.lua`: startup without errors, colourscheme, tab bar, diagnostics toggle,
    spell rules, no heavy plugin loaded at startup, no duplicate global keymaps, and every
    `<leader>` map has a description for which-key
- `shell`:
  - `zsh -n` on the zsh files and tests
  - `zsh/tests/tmux-autostart.zsh` (`zsh/tmux-autostart.zsh`: terminal windows that start together
    each get their own tmux session, detached sessions are reused)
  - `tmux/tests/detach-on-destroy.zsh` (closing a session's last pane closes only that terminal
    window)
  - `tmux/tests/scrollback.zsh` (`prefix e` opens the pane's whole scrollback in nvim, then removes
    the temp file)
  - `shellcheck check install.sh tmux/scripts/*.sh`

  The tmux tests run on private sockets and never touch the real tmux server.
- `health` (local only):
  - `:checkhealth renmons`, an environment report that fails on errors.
    `nvim "+checkhealth renmons"` shows it interactively.
  - `brew bundle check --no-upgrade` against the `Brewfile`: lists and fails on missing entries
    (outdated ones are fine), skipped when `brew` is not installed.
    `brew bundle --file ~/.config/Brewfile` installs them.

## Adding a plugin

1. Add one spec file `nvim/lua/renmons/plugins/<name>.lua`. Always give it a trigger (`event`, `cmd`,
   `ft` or `keys`) so it does not load at startup.
2. `:Lazy` installs it; restart nvim and check the trigger actually fires.
3. Commit the spec and `nvim/lazy-lock.json`. If it adds keymaps, add them to `KEYS.md`.
4. Needs a binary? Add it to the `Brewfile` or to `ensure_installed` in
   `nvim/lua/renmons/plugins/mason.lua`.

## Troubleshooting

- `:checkhealth renmons` checks the Neovim version, clipboard, Nerd Font flag, mason and the
  external tools (`rg`, `fd`, `node`, `tree-sitter`, ...).
- `:Lazy` shows a plugin's log when it failed to build; `:messages` has the startup errors.
- `./install.sh` re-installs plugins, treesitter parsers and every Mason package.

## Keeping it in sync
- New brew package you want everywhere: add it to `Brewfile`.
- After `:Lazy update`, commit `nvim/lazy-lock.json` so the other machine gets the same versions.
- `blink.cmp` follows the v1 tags (`version = "1.*"`) because v2 is still in development; the
  lockfile still pins the exact commit.
- Neovim itself is pinned with `brew pin neovim` (`install.sh` does this), so `brew upgrade`
  cannot move it by accident and `lazy-lock.json` stays meaningful. Update on purpose:
  `brew unpin neovim && brew upgrade neovim && brew pin neovim`, then `:Lazy update` and
  commit the new lockfile.

## Machine-specific config

The repo holds only what every Mac shares. Work tools, company tokens, secrets and tools that are
installed on one machine only (extra `PATH` entries, SDK env scripts) go into a `local.<ext>` file
next to the shared config of that tool. `.gitignore` ignores every `local.*`, so they never get
committed:

| File | Loaded by |
| --- | --- |
| `zsh/local.zsh` | `.zshrc`, before tmux starts (tmux panes inherit the exports) |
| `nvim/local.lua` | nvim at startup |
| `sesh/local.toml` | the project switcher (`prefix F` adds projects there) |
| `git/local.gitconfig` | git, via `[include]` in `git/config`: e.g. the work `[user]` name and email |

All of them are optional; without them you get the plain shared setup. There is no `~/.gitconfig`:
git reads `git/config` as the global config, so `git config --global …` writes into the repo; put
machine settings into `git/local.gitconfig` with `git config -f ~/.config/git/local.gitconfig …`.
Commits in this repo use the private name and email from its own `.git/config`
(`git -C ~/.config config user.email …`; `install.sh` reminds you if it's missing).

## Project-local nvim settings

`nvim` runs with `exrc` enabled: a `.nvim.lua` (or `.nvimrc`) in the directory nvim starts in, or
any parent of it, is loaded at startup. Neovim asks once per file before running it: `(v)iew`,
then `:trust`. The answer is kept in `~/.local/state/nvim/trust`, keyed on the file's content, so
it asks again after the file changes. Useful for running clangd in a container or pinning a JDK
per repository.

### Format on save

Format on save (conform, LSP as fallback) and the trailing-whitespace trim only run in projects
that ship a formatter config, so saving a file in someone else's repo doesn't reformat it:
`stylua.toml`, `.prettierrc*` / `prettier.config.*`, `ruff.toml`, `.clang-format`,
`rustfmt.toml`, a `prettier` key in `package.json`, `[tool.ruff]` / `[tool.black]` in
`pyproject.toml`, or spotless / formatter-maven-plugin in `pom.xml` / `build.gradle`. Files in
this repo are always formatted. `<leader>cf` formats by hand anywhere.

Override per project in its `.nvim.lua`:

```lua
vim.g.autoformat = true -- format on save even without a formatter config
-- vim.g.autoformat = false -- never, not even with one
```

At runtime, `:let b:autoformat = v:false` (this buffer) or `:let g:autoformat = v:true` does
the same.

## Nerd Fonts

The nvim config uses Nerd Font glyphs (oil folders, completion kinds, which-key, markdown).
On a machine without a patched font set `NVIM_NERD_FONT=0` (or `LC_NERD_FONT=0`): oil,
completion, which-key, lualine, todo signs and markdown rendering fall back to ASCII.
Clipboard is only wired to the system clipboard when one is reachable (local Mac, X11 or
Wayland), so yanks in a bare container session do not fail. Over SSH, yanks travel back as
OSC 52 (through tmux with `set-clipboard on`) into the local clipboard; `p` there pastes the
last yank of that nvim, `Cmd V` the local clipboard.
