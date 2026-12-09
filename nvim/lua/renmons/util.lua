-- Shared helpers for the config and the plugin specs.
local M = {}

-- vim.keymap.set with a "<Group>: " description prefix and extra opts, e.g.
--   local map = require("renmons.util").mapper("Git", { buffer = bufnr })
--   map("n", "]h", fn, "Next hunk")  -->  desc = "Git: Next hunk"
function M.mapper(prefix, opts)
	return function(mode, lhs, rhs, desc)
		local map_opts = vim.tbl_extend("force", opts or {}, { desc = prefix .. ": " .. desc })
		return vim.keymap.set(mode, lhs, rhs, map_opts)
	end
end

-- Mason's data directory, overridable with $MASON.
function M.mason_path()
	return vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")
end

-- Root of the current git worktree, or nil outside a repo.
function M.git_root()
	local root = vim.fn.systemlist({ "git", "rev-parse", "--show-toplevel" })
	if vim.v.shell_error ~= 0 or not root[1] or root[1] == "" then
		return nil
	end
	return root[1]
end

-- Files that mean "this project wants its code formatted".
local formatter_configs = {
	"stylua.toml",
	".stylua.toml",
	".prettierrc",
	".prettierrc.json",
	".prettierrc.json5",
	".prettierrc.yaml",
	".prettierrc.yml",
	".prettierrc.toml",
	".prettierrc.js",
	".prettierrc.cjs",
	".prettierrc.mjs",
	"prettier.config.js",
	"prettier.config.cjs",
	"prettier.config.mjs",
	"prettier.config.ts",
	"ruff.toml",
	".ruff.toml",
	".clang-format",
	"rustfmt.toml",
	".rustfmt.toml",
}

-- Build files that can carry the formatter config inside them.
local formatter_sections = {
	["package.json"] = { '"prettier"%s*:' },
	["pyproject.toml"] = { "%[tool%.ruff", "%[tool%.black%]" },
	["pom.xml"] = { "spotless%-maven%-plugin", "formatter%-maven%-plugin" },
	["build.gradle"] = { "spotless" },
	["build.gradle.kts"] = { "spotless" },
}

-- Format and trim on save? Only where the project ships a formatter config, so saving in
-- someone else's repo doesn't reformat whole files. Files in this config repo always.
-- Override with vim.b.autoformat / vim.g.autoformat (e.g. in a project's .nvim.lua).
function M.autoformat(bufnr)
	bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
	if vim.b[bufnr].autoformat ~= nil then
		return vim.b[bufnr].autoformat
	end
	if vim.g.autoformat ~= nil then
		return vim.g.autoformat
	end

	local name = vim.api.nvim_buf_get_name(bufnr)
	if name == "" or vim.bo[bufnr].buftype ~= "" then
		return false
	end
	-- realpath: ~/.zshrc is a symlink into the config repo
	local file = vim.fs.normalize(vim.uv.fs_realpath(name) or vim.fn.fnamemodify(name, ":p"))
	local config_dir = vim.fs.dirname(vim.uv.fs_realpath(vim.fn.stdpath("config")) or vim.fn.stdpath("config"))
	if vim.startswith(file, config_dir .. "/") then
		return true
	end

	local dir = vim.fs.dirname(file)
	if #vim.fs.find(formatter_configs, { upward = true, path = dir }) > 0 then
		return true
	end
	local build_files = vim.fs.find(vim.tbl_keys(formatter_sections), { upward = true, path = dir, limit = math.huge })
	for _, build_file in ipairs(build_files) do
		local ok, lines = pcall(vim.fn.readfile, build_file)
		local content = ok and table.concat(lines, "\n") or ""
		for _, pattern in ipairs(formatter_sections[vim.fs.basename(build_file)]) do
			if content:find(pattern) then
				return true
			end
		end
	end
	return false
end

return M
