-- lua/renmons/options.lua
vim.g.mapleader = " "
vim.g.maplocalleader = ","

vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.tabstop = 2 -- a tab displays as 2 columns (use 4 if you prefer wider)
vim.opt.softtabstop = 0 -- off, so <Tab>/<BS> insert and delete real tabs
vim.opt.shiftwidth = 0 -- 0 = take the tabstop value (for >>, <<, = etc.)
vim.opt.expandtab = false -- keep real tabs
vim.opt.smartindent = true

vim.opt.wrap = false
vim.opt.linebreak = true
vim.opt.breakindent = true

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.incsearch = true

vim.opt.swapfile = false
vim.opt.undofile = true
vim.opt.undodir = vim.fn.stdpath("state") .. "/undo"

vim.opt.termguicolors = true
vim.opt.spelllang = { "en_us" } --, "de_de" }
vim.opt.spell = false

-- Make the current position easier to track
vim.opt.cursorline = true
vim.opt.cursorlineopt = "both"
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8

-- everything unfolded on start
vim.opt.foldlevelstart = 99

vim.opt.showmode = false -- lualine already shows the mode
vim.opt.laststatus = 3 -- global statusline, matches globalstatus = true

vim.opt.mousescroll = "ver:3,hor:6"

vim.opt.signcolumn = "yes" -- text doesn't shift when git or error marks appear
vim.opt.updatetime = 250 -- default 4000; CursorHold fires sooner
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.inccommand = "split" -- live preview of :s
vim.opt.confirm = true -- ask instead of failing on :q with unsaved changes

-- guicursor + cursor colors: ui.lua

-- no plugins need these hosts; silences their :checkhealth warnings
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0 -- inkmath runs its own node worker, no provider needed
vim.g.loaded_python3_provider = 0

vim.opt.autoread = true

-- Nerd Font glyphs only when the terminal has a patched font. On by default
-- (macOS). On a server or container without one set NVIM_NERD_FONT=0.
-- LC_NERD_FONT is the same environment convention as the reference dotfiles.
local nerd = vim.env.NVIM_NERD_FONT or vim.env.LC_NERD_FONT
vim.g.have_nerd_font = not (nerd == "0" or nerd == "false")

-- Yank to the system clipboard, but only when one is really reachable.
-- In a container without a clipboard every yank would fail.
local function clipboard_reachable()
	if vim.fn.has("mac") == 1 then
		return vim.fn.executable("pbcopy") == 1
	end
	if vim.env.WAYLAND_DISPLAY then
		return vim.fn.executable("wl-copy") == 1
	end
	return vim.env.DISPLAY ~= nil and (vim.fn.executable("xclip") == 1 or vim.fn.executable("xsel") == 1)
end

-- Over SSH yanks go back to the local terminal as OSC 52 (through tmux with
-- set-clipboard on) and land in the Mac clipboard. Reading the clipboard that
-- way blocks or gets refused, so p pastes this nvim's last yank; Cmd V pastes
-- the Mac clipboard.
local function osc52_clipboard()
	local osc52 = require("vim.ui.clipboard.osc52")
	local last = {}
	local function copy(reg)
		local send = osc52.copy(reg)
		return function(lines, regtype)
			last[reg] = { lines, regtype }
			send(lines)
		end
	end
	local function paste(reg)
		return function()
			return last[reg] or { { "" }, "v" }
		end
	end
	return {
		name = "OSC 52",
		copy = { ["+"] = copy("+"), ["*"] = copy("*") },
		paste = { ["+"] = paste("+"), ["*"] = paste("*") },
	}
end

if (vim.env.SSH_TTY or "") ~= "" or (vim.env.SSH_CONNECTION or "") ~= "" then
	vim.g.clipboard = osc52_clipboard()
	vim.opt.clipboard = "unnamedplus"
elseif clipboard_reachable() then
	vim.opt.clipboard = "unnamedplus"
end

-- Load a project's .nvim.lua / .nvimrc (e.g. clangd in a container, another
-- JDK). Neovim asks once per file before it runs one.
vim.opt.exrc = true
