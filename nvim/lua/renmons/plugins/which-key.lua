return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	dependencies = { { "nvim-mini/mini.icons", opts = {} } }, -- which-key's preferred icon source

	opts = {
		preset = "modern",

		-- mini.icons glyphs per mapping and the C-/S- key glyphs need a Nerd
		-- Font; without one use plain labels and no mapping icons
		icons = vim.g.have_nerd_font and {} or {
			mappings = false,
			keys = {
				Up = "↑ ",
				Down = "↓ ",
				Left = "← ",
				Right = "→ ",
				C = "C-",
				M = "M-",
				D = "D-",
				S = "S-",
				CR = "CR",
				Esc = "Esc",
				NL = "CR",
				BS = "BS",
				Space = "Spc",
				Tab = "Tab",
				ScrollWheelUp = "ScrollUp ",
				ScrollWheelDown = "ScrollDown ",
				F1 = "F1",
				F2 = "F2",
				F3 = "F3",
				F4 = "F4",
				F5 = "F5",
				F6 = "F6",
				F7 = "F7",
				F8 = "F8",
				F9 = "F9",
				F10 = "F10",
				F11 = "F11",
				F12 = "F12",
			},
		},

		keys = {
			scroll_down = "<c-j>",
			scroll_up = "<c-k>",
		},

		spec = {
			{ "<leader>b", group = "buffers" },
			{ "<leader>c", group = "code" },
			{ "<leader>d", "<Nop>", group = "debug" }, -- <Nop>: a mistyped <leader>d... must not run as a delete
			{ "<leader>f", group = "find" },
			{ "<leader>g", group = "git" },
			{ "<leader>gd", group = "diff" },
			{ "<leader>gc", group = "conflict (in diffview)" },
			{ "<leader>j", group = "java" },
			{ "<leader>n", group = "notes / folders / search" },
			{ "<leader>q", group = "sessions" },
			{ "<leader>s", group = "splits" },
			{ "<leader>t", group = "tabs / today" },
			{ "<leader>T", group = "tests" },
			{ "<leader>u", group = "ui toggles" },
			{ "<leader>v", group = "vimtex" },
			{ "<leader>x", group = "problems / diagnostics" },
			{ "<leader>z", group = "spelling" },
		},
	},

	keys = {
		{
			"<leader>?",
			function()
				require("which-key").show({ global = false })
			end,
			desc = "Show buffer-local keymaps",
		},
	},
}
