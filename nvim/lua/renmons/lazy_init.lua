local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local clone = vim
		.system({
			"git",
			"clone",
			"--filter=blob:none",
			"https://github.com/folke/lazy.nvim.git",
			"--branch=stable", -- latest stable release
			lazypath,
		})
		:wait()
	if clone.code ~= 0 then
		vim.notify("lazy.nvim clone failed", vim.log.levels.ERROR)
	end

	-- `Lazy! restore` (install.sh) does not move lazy.nvim itself, so check out
	-- the commit from lazy-lock.json here. Else a fresh install records the tip
	-- of `stable` in the lockfile and the plugin manager drifts.
	local lockfile = io.open(vim.fn.stdpath("config") .. "/lazy-lock.json", "r")
	if lockfile then
		local ok, lock = pcall(vim.json.decode, lockfile:read("*a"))
		lockfile:close()
		local commit = ok and lock["lazy.nvim"] and lock["lazy.nvim"].commit
		if commit then
			local co = vim.system({ "git", "-C", lazypath, "checkout", "--quiet", commit }):wait()
			if co.code ~= 0 then
				vim.notify("lazy.nvim: checkout of " .. commit .. " failed", vim.log.levels.WARN)
			end
		end
	end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	spec = "renmons.plugins",
	change_detection = { notify = false },
})
