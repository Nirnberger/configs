require("renmons.options")
require("renmons.keymaps")
require("renmons.ui").setup()
require("renmons.spell").setup()
require("renmons.diagnostics").setup()
require("renmons.lazy_init")
require("renmons.autocmds")

-- Machine-local extras, not in this repo (e.g. work tools): ~/.config/nvim/local.lua
local local_file = vim.fn.stdpath("config") .. "/local.lua"
if vim.uv.fs_stat(local_file) then
	local ok, err = pcall(dofile, local_file)
	if not ok then
		vim.notify("nvim/local.lua: " .. err, vim.log.levels.ERROR)
	end
end
