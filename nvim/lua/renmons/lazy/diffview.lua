return {
	"sindrets/diffview.nvim",
	cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
	keys = {
		{ "<leader>gv", "<cmd>DiffviewOpen<cr>", desc = "Diffview: working tree" },
		{ "<leader>gV", "<cmd>DiffviewClose<cr>", desc = "Diffview: close" },
		{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "History of this file" },
		{ "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "History of the repo / branch" },
		{ "<leader>gc", "<cmd>DiffviewOpen HEAD~1<cr>", desc = "Diffview: last commit" },
		{ "<leader>gC", "<cmd>DiffviewOpen HEAD<cr>", desc = "Diffview: last commit vs working tree" },
		{ "<leader>gm", "<cmd>DiffviewOpen origin/main...HEAD<cr>", desc = "Diffview: branch vs origin/main" },
		{
			"<leader>gx",
			function()
				local root = vim.trim(vim.fn.system({ "git", "rev-parse", "--show-toplevel" }))
				if vim.v.shell_error ~= 0 then
					return vim.notify("Not in a git repo", vim.log.levels.WARN)
				end
				local files = vim.fn.systemlist({ "git", "-C", root, "diff", "--name-only", "--diff-filter=U" })
				if #files == 0 then
					return vim.notify("No merge conflicts", vim.log.levels.INFO)
				end
				local args = { "--untracked-files=no", "--" }
				for _, f in ipairs(files) do
					table.insert(args, vim.fn.fnameescape(root .. "/" .. f))
				end
				vim.cmd("DiffviewOpen " .. table.concat(args, " "))
			end,
			desc = "Diffview: only files with merge conflicts",
		},
	},
	init = function()
		-- :q inside a diffview tab closes the whole view instead of a single window
		vim.keymap.set("c", "<CR>", function()
			if vim.fn.getcmdtype() == ":" and package.loaded["diffview"] then
				local cmd = vim.trim(vim.fn.getcmdline())
				local is_quit = cmd:match("^q!?$") or cmd:match("^quit!?$")
				if is_quit and require("diffview.lib").get_current_view() then
					return "<C-u>DiffviewClose<CR>"
				end
			end
			return "<CR>"
		end, { expr = true, desc = "Close diffview on :q" })
	end,
	opts = {
		enhanced_diff_hl = true,
		view = {
			default = { winbar_info = true },
			merge_tool = { winbar_info = true },
			file_history = { winbar_info = true },
		},
		file_panel = {
			listing_style = "tree",
			tree_options = { flatten_dirs = true, folder_statuses = "always" },
			win_config = { width = 45 },
		},
	},
}
