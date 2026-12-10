-- LaTeX only: load on tex buffers instead of on every start
return {
	"lervag/vimtex",
	ft = { "tex", "plaintex", "latex" },
	init = function()
		vim.g.vimtex_quickfix_open_on_warning = 0

		-- enable folding
		vim.g.vimtex_fold_enabled = 1

		-- big files folding
		vim.g.vimtex_fold_manual = 1

		-- macOS PDF viewer, only when Skim is actually installed (the app, not a CLI on $PATH)
		if
			vim.fn.has("mac") == 1
			and (vim.fn.isdirectory("/Applications/Skim.app") == 1 or vim.fn.executable("skim") == 1)
		then
			vim.g.vimtex_view_method = "skim"
		end
	end,
}
