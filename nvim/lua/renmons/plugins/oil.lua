-- File explorer: edit a folder like a buffer, rename / move / delete by editing lines, save with :w
return {
	"stevearc/oil.nvim",
	dependencies = { "nvim-tree/nvim-web-devicons" },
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
		-- the icon column is devicons-only: without a Nerd Font skip it
		columns = vim.g.have_nerd_font and { "icon" } or {},
		default_file_explorer = true,
		skip_confirm_for_simple_edits = true,
		delete_to_trash = true,
		watch_for_changes = true,
		view_options = { show_hidden = true },
		keymaps = {
			["q"] = "actions.close",
			["<C-h>"] = false, -- keep Ctrl h/j/k/l for tmux-navigator
			["<C-l>"] = false,
		},
	},
}
