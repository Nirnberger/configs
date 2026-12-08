return {
	{
		"mason-org/mason.nvim",
		build = ":MasonUpdate",
		keys = { { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" } },
		opts = {}, -- mason itself has no ensure_installed
	},

	-- only for the lspconfig -> mason name mapping below; loaded together with
	-- nvim-lspconfig, not at startup
	{
		"mason-org/mason-lspconfig.nvim",
		lazy = true,
		dependencies = { "mason-org/mason.nvim" },
		opts = { automatic_enable = false },
	},

	-- One list for everything, so install.sh can install it headless (:MasonToolsInstallSync)
	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		-- install.sh runs :MasonToolsInstallSync headless, so nothing has to be
		-- checked on every start; the commands stay available for manual runs
		cmd = { "MasonToolsInstall", "MasonToolsInstallSync", "MasonToolsUpdate", "MasonToolsUpdateSync" },
		dependencies = { "mason-org/mason.nvim", "mason-org/mason-lspconfig.nvim" },
		opts = {
			run_on_start = false, -- no installs/registry work when the plugin does load
			ensure_installed = {
				-- language servers (lspconfig names)
				"lua_ls",
				"pyright",
				"vtsls",
				"eslint",
				"jsonls",
				"yamlls",
				"rust_analyzer",
				"clangd",
				"graphql",
				-- formatters, linters, debuggers
				"stylua",
				"shfmt",
				"ruff",
				"prettierd",
				"jdtls",
				"java-debug-adapter",
				"java-test", -- java.lua (nvim-jdtls)
				"js-debug-adapter",
				"debugpy",
				"codelldb", -- dap.lua
			},
		},
	},
}
