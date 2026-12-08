-- One place for diagnostic display: setup at startup and the <leader>ud toggle.
local M = {}

local inline = {
	virtual_lines = false,
	virtual_text = { spacing = 4, source = "if_many", prefix = "●" },
}

local below = {
	virtual_lines = { current_line = true }, -- full message below the cursor line
	virtual_text = false,
}

function M.setup()
	local base = {
		underline = true,
		update_in_insert = false, -- no flicker while typing
		severity_sort = true,
		float = { border = "rounded", source = true },
	}
	vim.diagnostic.config(vim.tbl_deep_extend("force", base, below))
end

-- <leader>ud: short messages at the end of the line <-> full message below the line
function M.toggle()
	local using_lines = vim.diagnostic.config().virtual_lines
	vim.diagnostic.config(using_lines and inline or below)
	vim.notify("Diagnostics: " .. (using_lines and "inline" or "lines below"))
end

return M
