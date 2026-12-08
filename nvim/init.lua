-- vim.lsp.config and vim.diagnostic.config need 0.11+. Fail with a readable
-- message instead of a stack trace deep inside a plugin.
if vim.fn.has("nvim-0.11") == 0 then
	vim.notify("This config needs Neovim 0.11 or newer", vim.log.levels.ERROR)
	return
end

require("renmons")
