-- File explorer: edit a folder like a buffer, rename / move / delete by editing lines, save with :w
-- Gitignored names per folder, so is_hidden_file asks git once per folder and not per entry.
-- Keyed on the folder's mtime: new, renamed or deleted entries (watcher, :w, a build) refresh it.
local ignored_cache = {}
local function gitignored(dir)
	local stat = vim.uv.fs_stat(dir)
	-- the folder can vanish while oil still renders it, and vim.system fails on a missing cwd
	if not stat then
		return {}
	end
	local mtime = stat.mtime.sec .. "." .. stat.mtime.nsec
	local cached = ignored_cache[dir]
	if cached and cached.mtime == mtime then
		return cached.names
	end
	local names = {}
	-- outside a git repo git fails and nothing counts as ignored
	local result = vim
		.system({ "git", "ls-files", "--ignored", "--exclude-standard", "--others", "--directory" }, { cwd = dir, text = true })
		:wait()
	if result.code == 0 then
		for line in vim.gsplit(result.stdout, "\n", { plain = true, trimempty = true }) do
			names[(line:gsub("/$", ""))] = true
		end
	end
	ignored_cache[dir] = { mtime = mtime, names = names }
	return names
end

local function base_columns()
	-- the icon column is devicons-only: without a Nerd Font skip it
	return vim.g.have_nerd_font and { "icon" } or {}
end
local show_details = false

-- Telescope picker scoped to the folder shown in oil
local function telescope_here(picker, theme)
	return function()
		local opts = { cwd = require("oil").get_current_dir() }
		if theme then
			opts = require("telescope.themes")["get_" .. theme](opts)
		end
		require("telescope.builtin")[picker](opts)
	end
end

-- oil (d3733d9) applies willRenameFiles edits before the move, i.e. to the buffer of the old path,
-- and its autosave then writes that buffer back to the old path: the old file reappears with the
-- edits (e.g. the new class name) and the moved file keeps its old content. Hand the edited text
-- to the buffer of the new path first, so oil only saves the other files the server edited.
local function move_lsp_edits_to_new_paths()
	local helpers = require("oil.lsp.helpers")
	local will_perform = helpers.will_perform_file_operations
	helpers.will_perform_file_operations = function(actions)
		local moves = {}
		for _, action in ipairs(actions) do
			local src_scheme, src = require("oil.util").parse_url(action.src_url or "")
			local dest_scheme, dest = require("oil.util").parse_url(action.dest_url or "")
			if action.type == "move" and src_scheme == "oil://" and dest_scheme == "oil://" then
				table.insert(moves, { src = src, dest = dest })
			end
		end
		local was_modified = {}
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			was_modified[buf] = vim.bo[buf].modified
		end
		local did_perform = will_perform(actions)
		return function()
			for _, buf in ipairs(vim.api.nvim_list_bufs()) do
				local name = vim.api.nvim_buf_get_name(buf)
				if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == "" then
					for _, move in ipairs(moves) do
						-- a moved file, or a file inside a moved folder (folder paths end in "/")
						local new = name == move.src and move.dest
							or (vim.endswith(move.src, "/") and vim.startswith(name, move.src))
								and move.dest .. name:sub(#move.src + 1)
						if new and vim.uv.fs_stat(new) and not vim.uv.fs_stat(name) then
							local target = vim.fn.bufadd(new)
							vim.fn.bufload(target)
							vim.api.nvim_buf_set_lines(target, 0, -1, true, vim.api.nvim_buf_get_lines(buf, 0, -1, true))
							vim.bo[buf].modified = false
							-- oil's autosave runs :update on the old path next, which writes even an
							-- unmodified buffer when its file is missing; nofile buffers are skipped
							vim.bo[buf].buftype = "nofile"
							-- same rule as autosave_changes = "unmodified"
							if not was_modified[buf] then
								vim.api.nvim_buf_call(target, function()
									vim.cmd.update({ mods = { emsg_silent = true, noautocmd = true } })
								end)
							end
							break
						end
					end
				end
			end
			did_perform()
		end
	end
end

return {
	"stevearc/oil.nvim",
	dependencies = {
		"nvim-tree/nvim-web-devicons",
		-- git status of each entry in two sign columns (index, working tree)
		"refractalize/oil-git-status.nvim",
	},
	keys = {
		{ "-", "<cmd>Oil<cr>", desc = "Parent folder (oil)" },
		-- cursor lands on the current file
		{
			"<leader>e",
			function()
				require("oil").open()
			end,
			desc = "Folder of this file (oil)",
		},
		{
			"<leader>nt",
			function()
				require("oil").toggle_float()
			end,
			desc = "Toggle folder float (oil)",
		},
	},
	init = function()
		-- oil replaces netrw for `nvim .` and `:e dir` but stays lazy otherwise
		vim.g.loaded_netrw = 1
		vim.g.loaded_netrwPlugin = 1
		-- a directory argument: load oil now, before nvim reads the argument buffers
		for _, arg in ipairs(vim.fn.argv()) do
			if vim.fn.isdirectory(arg) == 1 then
				require("oil")
				return
			end
		end
		-- otherwise on the first directory buffer; its setup takes that buffer over
		vim.api.nvim_create_autocmd("BufEnter", {
			group = vim.api.nvim_create_augroup("renmons.oil_hijack", { clear = true }),
			nested = true,
			callback = function(args)
				if vim.fn.isdirectory(vim.api.nvim_buf_get_name(args.buf)) == 0 then
					return
				end
				require("oil")
				-- after startup oil reads the buffer itself; during startup (`+e dir`) it waits
				-- for a read that already happened
				if vim.v.vim_did_enter == 0 then
					vim.cmd.edit()
				end
				return true
			end,
		})
	end,
	opts = {
		columns = base_columns(),
		default_file_explorer = true,
		skip_confirm_for_simple_edits = true,
		delete_to_trash = true,
		watch_for_changes = true,
		-- renames and moves send workspace/willRenameFiles, so jdtls / vtsls fix the imports;
		-- "unmodified" writes the files the server edited unless they had unsaved changes of yours
		lsp_file_methods = { enabled = true, autosave_changes = "unmodified" },
		-- two sign columns for oil-git-status
		win_options = { signcolumn = "yes:2" },
		view_options = {
			-- dotfiles stay visible; gitignored entries are hidden until `g.`
			show_hidden = false,
			is_hidden_file = function(name, bufnr)
				local dir = require("oil").get_current_dir(bufnr)
				return dir ~= nil and gitignored(dir)[name] == true
			end,
			is_always_hidden = function(name)
				return name == ".DS_Store" or name == ".git"
			end,
		},
		keymaps = {
			["q"] = "actions.close",
			["<C-h>"] = false, -- keep Ctrl h/j/k/l for tmux-navigator
			["<C-l>"] = false,
			["<C-x>"] = { "actions.select", opts = { horizontal = true }, desc = "Open in a horizontal split" },
			["gy"] = { "actions.yank_entry", desc = "Yank the full path" },
			["gd"] = {
				desc = "Toggle size and date columns",
				callback = function()
					show_details = not show_details
					local cols = base_columns()
					if show_details then
						vim.list_extend(cols, { "size", "mtime" })
					end
					require("oil").set_columns(cols)
				end,
			},
			["<leader>ff"] = { callback = telescope_here("find_files", "dropdown"), desc = "Find files in this folder" },
			["<leader>fg"] = { callback = telescope_here("live_grep"), desc = "Grep in this folder" },
		},
	},
	config = function(_, opts)
		require("oil").setup(opts)
		move_lsp_edits_to_new_paths()
		local git_status = require("oil-git-status")
		git_status.setup()
		-- oil-git-status (a3e2ccb) writes signs into its buffer once `git status` returns and
		-- refreshes buffers it marked on :w, without checking that the buffer still exists.
		-- Deleting an oil buffer meanwhile (<leader>bd, session save) raises "Invalid buffer id".
		-- Its helpers are locals, so guard them through refresh_buffer's upvalues.
		for i = 1, math.huge do
			local name, fn = debug.getupvalue(git_status.refresh_buffer, i)
			if not name then
				break
			end
			if name == "is_valid_oil_buffer" or name == "add_status_extmarks" then
				debug.setupvalue(git_status.refresh_buffer, i, function(buf, ...)
					if not vim.api.nvim_buf_is_valid(buf) then
						return false
					end
					return fn(buf, ...)
				end)
				vim.g.oil_git_status_guarded = (vim.g.oil_git_status_guarded or 0) + 1
			end
		end
	end,
}
