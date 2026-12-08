-- Markdown rendered in the buffer (headings, tables, checkboxes, code blocks); the cursor
-- line stays raw. Math is inkmath's: render-markdown's own latex would draw over its images.
local nerd = vim.g.have_nerd_font

-- Nerd Font glyphs in headings/checkboxes/code/link only with a patched font.
-- Plain Unicode (bullets, borders, table lines) stays either way.
local ascii = {
	sign = { enabled = false },
	-- an empty inline icon still hides the `#` marker; a nil icon would not
	heading = { position = "inline", icons = { "" }, sign = false },
	checkbox = {
		unchecked = { icon = "[ ]" },
		checked = { icon = "[x]" },
		custom = { todo = { rendered = "[-]" } },
	},
	code = { language_icon = false, sign = false },
	link = { enabled = false },
	callout = {},
}
-- callout titles: the plain name instead of an icon plus the name
for _, name in ipairs({
	"note",
	"tip",
	"important",
	"warning",
	"caution",
	"abstract",
	"summary",
	"tldr",
	"info",
	"todo",
	"hint",
	"success",
	"check",
	"done",
	"question",
	"help",
	"faq",
	"attention",
	"failure",
	"fail",
	"missing",
	"danger",
	"error",
	"bug",
	"example",
	"quote",
	"cite",
}) do
	ascii.callout[name] = { rendered = name:sub(1, 1):upper() .. name:sub(2) }
end

return {
	"MeanderingProgrammer/render-markdown.nvim",
	ft = { "markdown", "quarto", "rmd" }, -- same filetypes as inkmath
	dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
	opts = function()
		local base = {
			file_types = { "markdown", "quarto", "rmd" },
			latex = { enabled = false },
		}
		return nerd and base or vim.tbl_deep_extend("force", base, ascii)
	end,
	keys = {
		{
			"<leader>ur",
			"<cmd>RenderMarkdown toggle<cr>",
			ft = { "markdown", "quarto", "rmd" },
			desc = "Markdown: rendered / raw",
		},
	},
}
