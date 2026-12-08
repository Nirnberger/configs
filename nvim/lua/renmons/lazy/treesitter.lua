return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false, -- the FileType autocmd has to exist before the first buffer
	build = ":TSUpdate",
	config = function()
		-- Parsers are installed by install.sh (:TSInstall ...), not on every start.
		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
			callback = function(args)
				-- tex: vimtex's syntax highlighting, not treesitter's (the latex parser is
				-- installed only for inkmath, which needs no highlighting)
				if args.match == "tex" then
					return
				end
				-- pcall: silently skip filetypes without a parser (chadtree, ...)
				if pcall(vim.treesitter.start, args.buf) then
					vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})
	end,
}
