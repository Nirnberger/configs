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

return M
