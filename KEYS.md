# Keys

Cheat sheet for this config. Inside nvim, press `<leader>` (Space) and wait: which-key shows
the same groups live. `<leader>?` shows the keys of the current buffer only.

German layout: `[` is `⌥5`, `]` is `⌥6`. Everything below has a `[`-free version.

## Neovim

Leader is `Space`, local leader is `,`.

### Moving around

| Key | What |
| --- | --- |
| `Ctrl h/j/k/l` | Move between splits **and** tmux panes |
| `Ctrl d` / `Ctrl u` | Half page down / up, cursor stays centred |
| `<leader>e` / `-` | Folder of the current file in oil, cursor on the file (see below) |
| `<leader>nt` | Toggle a floating oil window |
| `<leader>ff` | Find file |
| `<leader>fF` | Find file, including ignored ones (e.g. `node_modules`) |
| `<leader>fg` | Grep the project |
| `<leader>fb` | Open buffers |
| `<leader>fr` | Recent files |
| `<leader>fw` | Grep the word under the cursor |
| `<leader>ft` | All TODOs / FIXMEs in the project |
| `<leader>f.` | Back to the last search |
| `<leader>fk` | Search all shortcuts by key or description (`Enter` runs it) |
| `<leader>fh` | Search the help (`:help` tags) |
| `<leader>fc` | Search all `:` commands (`Enter` runs it) |
| `<leader>bn` / `bp` / `bd` | Next / previous / close buffer |
| `<leader>sv` / `sh` | Split vertical / horizontal |
| `<leader>se` / `sx` | Equal split sizes / close split |
| `Ctrl w` then `>` / `<` | Split wider / narrower; keep pressing `>` `<` without `Ctrl w`, stops after a 1 s pause or any other key |
| `<leader>to` / `tx` / `tn` / `tp` | New / close / next / previous tab |
| `<leader>t1` … `t9` / `tf` / `tO` | Go to tab N / current buffer in a new tab / close all other tabs |
| `<leader>t<` / `t>` | Move the current tab left / right |
| `<leader>nh` | Clear search highlight |

### Editing

| Key | What |
| --- | --- |
| `J` / `K` (visual) | Move selected lines down / up |
| `<` / `>` (visual) | Indent and keep the selection |
| `gc` / `gcc` | Toggle comment (selection / line) |
| `af` / `if` | Whole function / its body, after `d`, `c`, `y` or `v` (`daf` deletes the function) |
| `ac` / `ic` | Whole class / its body, same way |
| `<leader>cf` | Format file (on save only in projects with a formatter config, see README "Format on save") |
| `Tab` / `Shift Tab` | Next / previous completion item, or jump inside a snippet |
| `Ctrl j` / `Ctrl k` | Next / previous completion item |
| `Enter` | Accept completion |
| `Ctrl Space` / `Ctrl e` | Open / close completion menu (in tmux press `Ctrl Space` twice, once is the tmux prefix) |

### Code (any language with an LSP)

| Key | What |
| --- | --- |
| `gd` | Go to definition |
| `gD` / `gs` | Go to definition in a new tab / in a right split |
| `K` | Docs for the symbol under the cursor |
| `grr` | References (or `<leader>xr` for a list) |
| `gri` | Go to implementation |
| `<leader>rn` | Rename symbol everywhere |
| `<leader>ca` | Code actions (quick fixes, imports, refactors) |
| `gO` | Symbols in this file |
| `Ctrl s` (insert) | Function signature |
| `<leader>ce` | ESLint: fix everything (also on save) |
| `<leader>uh` | Toggle inlay hints (parameter names, types) |
| `<leader>cm` | Mason (installed language servers / tools) |

### Problems (`<leader>x`)

| Key | What |
| --- | --- |
| `<leader>xj` / `xk` | Next / previous error or warning |
| `<leader>xx` | All problems in the project |
| `<leader>xb` | Problems in this file |
| `<leader>xr` | Where the symbol under the cursor is used |
| `<leader>xs` | Outline of the file |
| `<leader>xq` | Quickfix list |
| `<leader>ud` | Diagnostics: full text below the line ↔ short at the end of the line |

### Folders (oil)

| Key | What |
| --- | --- |
| `-` / `<leader>e` | Open the folder of this file as a buffer (`-` again goes up) |
| `<leader>nt` | Same as a floating window (toggle) |
| `Enter` / `q` | Open the entry / close oil |
| `<C-x>` / `<C-s>` | Open the entry in a horizontal / vertical split |
| `g.` | Show gitignored files (`.git` and `.DS_Store` always stay hidden) |
| `gd` | Show / hide size and modification time |
| `gy` | Copy the full path of the entry |
| `<leader>ff` / `<leader>fg` | Find files / grep in this folder (Telescope) |

`nvim .` and `:e <folder>` open oil as well. The two columns left of the names show the git status (index, working tree). Changes made outside nvim show up by themselves.

Edit the list like text: rename a line = rename the file, `dd` = delete, cut and paste into another folder = move. Nothing happens until you `:w`. Deleted files go to the macOS Trash. Renaming or moving a source file lets the language server fix imports and references (if it supports that, e.g. jdtls); files it changes are saved unless they had unsaved edits.

### Git (`<leader>g`)

A *hunk* is one block of changed lines; the coloured bar in the left column marks it.

| Key | What |
| --- | --- |
| `<leader>gg` | lazygit |
| `<leader>gj` / `gk` | Next / previous hunk (also `]h` / `[h`) |
| `<leader>gp` | Preview the hunk (what changed) |
| `<leader>gs` / `gr` | Stage / undo the hunk (works on a selection too) |
| `<leader>gS` / `gR` | Stage / undo the whole file |
| `<leader>gb` / `gB` | Blame this line / blame inline for every line |
| `<leader>gl` / `gf` | lazygit log / lazygit for this file's repo |

#### Diff (`<leader>gd`)

Diffview opens side-by-side diffs in a new tab. Each window's top bar says which side it is: `◀ OLD` / `NEW ▶` with the revision (`Working tree`, `Index (staged)` or `HEAD~1 (origin/main) · a1b2c3d "subject"`: position, branches/tags on it, hash, subject); in a merge `OURS` / `THEIRS` / `BASE` / `RESULT`.

| Key | What |
| --- | --- |
| `<leader>gdd` | All working tree changes; again closes the view |
| `<leader>gdc` | The last commit (`HEAD^!`: `HEAD~1` vs `HEAD`) |
| `<leader>gdm` | This branch vs `origin/main` (since the merge base) |
| `<leader>gdb` | Pick a branch: `Enter` = this branch since the merge base with it, `Ctrl-d` = the branch tip vs the working tree |
| `<leader>gdC` | Pick a commit and show it |
| `<leader>gdr` | Pick two refs (branch, tag or commit): first the OLD side, then the NEW side |
| `<leader>gdx` | Only the files with merge conflicts |
| `<leader>gdh` / `gdH` | Commit history of this file / of the repo (Enter opens a commit's diff) |
| `<leader>gdi` / `gdp` | This file only, in place: vs the staged version / vs `HEAD~1` |

Inside a diffview:

| Key | What |
| --- | --- |
| `q` (or `:q`) | Close the whole view |
| `]f` / `[f` | Next / previous file (also `<Tab>` / `<S-Tab>`) |
| `<leader>gdf` / `gdt` | Focus / toggle the file panel |
| `]x` / `[x` | Next / previous conflict |
| `<leader>gco` / `gct` / `gcb` / `gca` | Conflict: take OURS / THEIRS / BASE / all (`dx`: none) |
| `<leader>gcO` / `gcT` / `gcB` / `gcA` | Same for every conflict in the file (`dX`: none) |
| `-` | File panel: stage / unstage the file |
| `g?` | All diffview keys |

### Debug (`<leader>d`)

Java, TS/JS, Python, Rust/C/C++. Set a breakpoint, then `<leader>dc` and pick what to run.

A Java app started outside nvim: add
`-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=127.0.0.1:5005` after `java`, then
`<leader>dc` → *Attach to localhost:5005*. `suspend=y` waits for nvim, for breakpoints during startup.

| Key | What |
| --- | --- |
| `<leader>db` or `dd` / `dB` | Breakpoint / breakpoint with a condition |
| `<leader>dc` | Start, or continue to the next breakpoint |
| `<leader>dn` / `di` / `do` | Step over / into / out of |
| `<leader>dC` | Run to the cursor |
| `<leader>de` | Value of the expression under the cursor (or selection) |
| `<leader>du` | Show / hide the debug windows (variables, watches, call stack, REPL); stay open after the program ends |
| `<leader>dv` / `ds` | Variables / call stack in a popup, without the side panel |
| `<leader>dw` | Watch the expression under the cursor |
| `<leader>dr` / `dl` / `dq` | Restart / run last again / stop |

### Tests (`<leader>T`)

Vitest, Jest, pytest. Java uses `<leader>jt` / `jT`.

| Key | What |
| --- | --- |
| `<leader>Tr` | Run the test under the cursor |
| `<leader>Tf` | Run the file |
| `<leader>Tl` | Run the last test again |
| `<leader>Td` | Debug the test under the cursor |
| `<leader>Ts` | Test tree with pass / fail |
| `<leader>To` / `TO` | Output of the test / output panel |
| `<leader>Tw` | Rerun the file on every save |
| `<leader>Tq` | Stop |

### Java (`<leader>j`, only in `.java` files)

jdtls keeps `.project`, `.classpath`, `.settings/` and `.factorypath` in its own cache, not in the
project. Files an older setup left in a project can be deleted; the global git ignore
(`git/ignore`) hides them anyway.

| Key | What |
| --- | --- |
| `<leader>jo` | Organize imports |
| `<leader>jv` / `jc` | Extract variable / constant (normal or visual) |
| `<leader>jm` (visual) | Extract method |
| `<leader>jt` / `jT` | Test method / class |
| `<leader>ju` | Reload after editing `pom.xml` / `build.gradle` |

### Toggles, spelling, notes

| Key | What |
| --- | --- |
| `<leader>uw` / `uc` / `us` | Toggle wrap / conceal / spell check |
| `<leader>um` | Math as images in `.tex` and Markdown on / off (inkmath, needs Ghostty or kitty) |
| `<leader>ur` | Markdown: rendered (headings, tables, checkboxes) ↔ raw text; the cursor line is always raw |
| `<leader>zz` | Fix spelling mistakes one by one |
| `<leader>zn` / `zp` | Next / previous spelling mistake |
| `<leader>zs` / `zg` / `zw` | Suggestions / add word / mark word wrong |
| `<leader>tt` | Today's note (`~/Documents/jornal`) |
| `,ll` / `,lv` | VimTeX: compile / show PDF in Skim |
| `<leader>v>` / `v<` | Next / previous LaTeX warning |

### Sessions (`<leader>q`)

nvim saves the open files and splits per folder (and git branch) when it quits. `nvim` without a
file reopens them; `nvim file` starts fresh with just that file.

| Key | What |
| --- | --- |
| `<leader>qs` | Restore this folder's session |
| `<leader>qS` | Pick any saved session |
| `<leader>ql` | Restore the last session (any folder) |
| `<leader>qd` | Don't save this time (e.g. before quitting a messy layout) |

## tmux

Prefix is `Ctrl Space`: press it, let go, then the key. While tmux waits for that key, the session
name on the left of the status bar turns orange.

| Key | What |
| --- | --- |
| `prefix t` / `g` | Split side by side / top and bottom |
| `prefix c` or `Cmd t` | New window (`Cmd` only in Ghostty) |
| `prefix 1…9` or `Cmd 1…9` | Go to window (`Cmd` only in Ghostty) |
| `prefix Ctrl p` / `Ctrl n` or `Ctrl Shift Tab` / `Ctrl Tab` | Previous / next window (`Ctrl Tab` only in Ghostty) |
| `prefix x` | Close pane. Closing a session's last pane moves this window to a session no other window shows, otherwise closes only this terminal window |
| `prefix h/j/k/l` | Go to pane (or `Ctrl h/j/k/l` without the prefix) |
| `prefix H/J/K/L` | Resize pane (hold and repeat) |
| `prefix <` / `>` | Resize left / right (in nvim: resizes the nvim split, like `Ctrl w <` / `>`) |
| `prefix z` | Zoom pane to full size and back |
| `prefix s` | Move pane to its own window |
| `prefix S` / `B` | Send this pane to another window / bring a pane from another window (enter the number) |
| `prefix f` | **Project switcher**: running sessions + your projects. Opens nvim + a shell window |
| `prefix F` | Add the current folder (its git repo) as a project |
| `prefix D` | Dev boxes: go to the `boxes` session and pick a box; each box gets its own window |
| `prefix w` | All sessions and windows as a tree, with preview. Each terminal window (`Cmd N`, or Ghostty restoring its windows) gets a session no other window shows: `main`, else the most recently used session without a window (not `scratch`), else a new numbered one. Sessions stay after closing the window (`Ctrl d` in `prefix f` closes one) |
| `prefix G` | lazygit in a popup (current folder) |
| `prefix e` | This pane's whole scrollback as text in nvim (popup, cursor at the end): search, copy, `gf` on paths. Nothing runs again; `:q` closes |
| `prefix p` | Scratch shell in a popup, `exit` closes it |
| `prefix Space` | Pick a hash / URL / path / ARN from the screen: `Enter` copies, `Tab` types it |
| `prefix d` | Detach, asks first (`y`): hides tmux **and closes the terminal window** (zsh starts tmux with exec); sessions keep running |
| `prefix Ctrl l` | Clear the screen (`Ctrl l` alone moves to the pane on the right) |
| `prefix r` | Reload `tmux.conf` |
| `prefix I` / `U` | Install / update plugins |
| `prefix Ctrl s` / `Ctrl r` | Save / restore sessions incl. the text in each pane (also automatic every 15 min, restored when tmux starts). Panes with nvim get their files back (see Sessions under Neovim) |
| Mouse wheel | Scroll back (enters copy mode, `q` leaves) |

In a split window every pane has a title bar (`1 nvim · configs`); the active pane's is blue.

### Project switcher (`prefix f`)

Shows running sessions and the projects in `~/.config/sesh/sesh.toml`, not every folder you've visited.

| Key | What |
| --- | --- |
| type + `Enter` | Open the project (any folder name works too, via zoxide) |
| `Ctrl a` | Show all folders you've visited |
| `Ctrl d` | Close the selected session |
| `Ctrl e` | Edit the project list (remove old ones there) |

### Copy mode

Works on one pane only, so a copy never picks up the pane next to it. Everything copied
lands in the macOS clipboard (`⌘V` anywhere).

| Key | What |
| --- | --- |
| `prefix v` | Enter copy mode (`q` leaves) |
| `h j k l`, `w b`, `/` `?` | Move / search like in vim |
| `v` / `V` / `Ctrl v` | Select characters / whole lines / a block |
| `y` or `Enter` | Copy and leave |
| Mouse drag | Select inside the pane, copies on release |
| Double / triple click | Copy word / line |

Holding `Shift` while dragging bypasses tmux and lets the terminal select across the whole window,
panes included. Leave it out to stay inside the pane.

## Shell (zsh)

| Command | What |
| --- | --- |
| `z <part of path>` | Jump to a directory you've been to (zoxide) |
| `rhis` | Search history with fzf and run the result |
| `..` / `...` | Up one / two directories |
| `nconf` / `zconf` | Edit nvim config / `.zshrc` |
| `rsource` | Reload `.zshrc` |
| `→` (right arrow) | Accept the grey autosuggestion |
| `ll` / `lt` / `ls` | eza: long list with git status / tree (2 levels) / list |
| `cat <file>` | bat: syntax highlighting, line numbers |
| `Ctrl t` / `Alt c` | fzf: pick a file (with preview) / jump to a folder |
| `Ctrl r` | fzf history search |
| `Tab` | Completion in fzf (type to filter, folders with a preview, `F1` / `F2` switch groups); `**<Tab>` still does fzf's path search |
| `git lg` / `st` / `amend` / `undo` / `last` | Log graph / short status / amend without editing / undo last commit (changes stay staged) / last commit with files |
| `git diff`, `git show` | Shown through delta (`n` / `N` next / previous file) |

Typing a command that has an alias (e.g. `source ~/.zshrc`, alias `rsource`) prints a reminder of the alias
(zsh-you-should-use); the command still runs.
