return {
	"stevearc/conform.nvim",
	event = "BufWritePre",
	cmd = "ConformInfo",
	keys = {
		{
			"<leader>cf",
			function()
				require("conform").format({ async = true, lsp_format = "fallback" })
			end,
			desc = "Format file",
		},
	},
	opts = {
		formatters_by_ft = {
			lua = { "stylua" },
			python = { "ruff_organize_imports", "ruff_format" },
			javascript = { "prettierd", "prettier", stop_after_first = true },
			javascriptreact = { "prettierd", "prettier", stop_after_first = true },
			typescript = { "prettierd", "prettier", stop_after_first = true },
			typescriptreact = { "prettierd", "prettier", stop_after_first = true },
			json = { "prettierd", "prettier", stop_after_first = true },
			sh = { "shfmt" },
		},
		-- rust, c, etc. have no entry, so they fall back to their LSP formatter.
		-- Only in projects that ship a formatter config, see renmons.util.autoformat.
		format_on_save = function(bufnr)
			if not require("renmons.util").autoformat(bufnr) then
				return
			end
			return { timeout_ms = 2000, lsp_format = "fallback" }
		end,
	},
}
