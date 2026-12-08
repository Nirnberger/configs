return {
	"VVoruganti/today.nvim",
	cmd = { "Today" },
	opts = {
		-- override with NVIM_JOURNAL when the notes live elsewhere
		local_root = vim.env.NVIM_JOURNAL or vim.fn.expand("~/Documents/jornal"),
	},
}
