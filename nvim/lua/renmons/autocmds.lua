-- Global autocommands: whitespace cleanup and reloading files changed outside nvim.

vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("TrimTrailingWhitespace", { clear = true }),
	pattern = "*",
	desc = "Remove trailing whitespace on save",
	callback = function(args)
		-- :w of a read-only view (checkhealth, help, jdt:// classes) would fail with E21
		if not vim.bo.modifiable then
			return
		end
		-- same gate as format on save: no whitespace diffs in foreign repos
		if not require("renmons.util").autoformat(args.buf) then
			-- and keep a missing newline at the end of the file, unless .editorconfig asks for one
			if (vim.b[args.buf].editorconfig or {}).insert_final_newline == nil then
				vim.bo[args.buf].fixendofline = false
			end
			return
		end
		if vim.bo.filetype == "markdown" or vim.bo.filetype == "diff" then
			return
		end

		-- save cursor/window position, keep the search register and jumplist
		local view = vim.fn.winsaveview()
		vim.cmd([[keeppatterns keepjumps %s/\s\+$//e]])
		vim.fn.winrestview(view)
	end,
})

-- Reload files changed outside nvim (git, another agent, ...). One handler for
-- focus changes and idle time; needs focus-events in tmux.conf.
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI", "TermClose", "TermLeave" }, {
	group = vim.api.nvim_create_augroup("ReloadChangedFiles", { clear = true }),
	callback = function()
		if vim.o.buftype ~= "nofile" and vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then
			vim.cmd("checktime")
		end
	end,
})

vim.api.nvim_create_autocmd("FileChangedShellPost", {
	group = vim.api.nvim_create_augroup("ReloadNotify", { clear = true }),
	callback = function()
		vim.notify("Reloaded: " .. vim.fn.expand("<afile>"), vim.log.levels.WARN)
	end,
})
