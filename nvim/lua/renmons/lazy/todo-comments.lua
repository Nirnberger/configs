-- Highlights TODO/FIXME/HACK/NOTE/WARN/PERF comments and lists them project-wide
return {
	"folke/todo-comments.nvim",
	event = { "BufReadPost", "BufNewFile" },
	dependencies = { "nvim-lua/plenary.nvim" },
	opts = {
		-- the keyword icons are Nerd Font glyphs; without one skip the signs
		signs = vim.g.have_nerd_font,
	},
	keys = {
		{
			"]t",
			function()
				require("todo-comments").jump_next()
			end,
			desc = "Next TODO",
		},
		{
			"[t",
			function()
				require("todo-comments").jump_prev()
			end,
			desc = "Previous TODO",
		},
		{ "<leader>ft", "<cmd>TodoTelescope<cr>", desc = "Find TODOs" },
		{ "<leader>xt", "<cmd>Trouble todo toggle<cr>", desc = "TODO list" },
	},
}
