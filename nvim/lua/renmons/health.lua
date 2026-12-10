-- :checkhealth renmons -- what this config needs from the machine.
local M = {}

local util = require("renmons.util")

local function tool(name, required, hint)
	local path = vim.fn.exepath(name)
	if path ~= "" then
		vim.health.ok(("%s: %s"):format(name, path))
	elseif required then
		vim.health.error(("%s not found"):format(name), hint and { hint } or nil)
	else
		vim.health.info(("%s not installed (optional)"):format(name))
	end
end

function M.check()
	vim.health.start("renmons: environment")

	local version = vim.version()
	if vim.fn.has("nvim-0.11") == 1 then
		vim.health.ok(("Neovim %d.%d.%d"):format(version.major, version.minor, version.patch))
	else
		vim.health.error("Neovim 0.11+ is required (vim.lsp.config, vim.diagnostic.config)")
	end

	local provider = type(vim.g.clipboard) == "table" and (" via " .. vim.g.clipboard.name) or ""
	vim.health.info(
		"clipboard: " .. (vim.o.clipboard ~= "" and vim.o.clipboard .. provider or "off (no reachable clipboard)")
	)
	vim.health.info("Nerd Font glyphs: " .. (vim.g.have_nerd_font and "on" or "off (NVIM_NERD_FONT=0)"))

	local mason = util.mason_path()
	if vim.fn.isdirectory(mason) == 1 then
		vim.health.ok("mason packages: " .. mason)
	else
		vim.health.warn("mason packages missing at " .. mason, { "run install.sh" })
	end

	vim.health.start("renmons: external tools")
	tool("git", true, "brew install git")
	tool("rg", true, "brew install ripgrep (live grep)")
	tool("fd", true, "brew install fd (find files)")
	tool("node", true, "brew install node (mason: pyright, vtsls, prettierd, graphql)")
	tool("tree-sitter", true, "brew install tree-sitter-cli (parser builds)")
	tool("lazygit", false)
	tool("latexmk", false)
	if vim.fn.has("mac") == 1 then
		if vim.fn.isdirectory("/Applications/Skim.app") == 1 or vim.fn.executable("skim") == 1 then
			vim.health.ok("skim: /Applications/Skim.app")
		else
			vim.health.info("skim not installed (optional, VimTeX PDF viewer)")
		end
	end
end

return M
