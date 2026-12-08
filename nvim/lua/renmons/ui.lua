-- UI: tab bar, mode-dependent cursor and their colours.
-- Colours come from the active tokyonight palette, so switching style/theme
-- does not leave stale hex values behind; the constants are only a fallback.
local M = {}

local fallback = {
	bg = "#1e1e2e",
	bg_highlight = "#292e42",
	orange = "#ff9e64",
	green = "#9ece6a",
	red = "#f7768e",
	diff_delete = "#330000",
}

-- Palette of the loaded colourscheme (tokyonight), or the fallback values.
function M.palette()
	if package.loaded["tokyonight"] then
		local ok, colors = pcall(function()
			return require("tokyonight.colors").setup()
		end)
		if ok and type(colors) == "table" then
			return {
				bg = colors.bg,
				bg_highlight = colors.bg_highlight,
				orange = colors.orange,
				green = colors.green,
				red = colors.red,
				diff_delete = colors.diff and colors.diff.delete or fallback.diff_delete,
			}
		end
	end
	return fallback
end

-- Tab bar (only shown with 2+ tabs): "1 Foo.java ●" per tab, clickable
function _G.renmons_tabline()
	local s = ""
	for i = 1, vim.fn.tabpagenr("$") do
		local win = vim.fn.tabpagewinnr(i)
		local buf = vim.fn.tabpagebuflist(i)[win]
		local name = vim.fn.fnamemodify(vim.fn.bufname(buf), ":t")
		if name == "" then
			name = "[No Name]"
		end
		-- a raw % starts a tabline item, and long names push the bar apart
		name = name:gsub("%%", "%%%%")
		if vim.fn.strdisplaywidth(name) > 24 then
			name = vim.fn.strcharpart(name, 0, 23) .. "…"
		end
		local modified = vim.bo[buf].modified and " ●" or ""
		local hl = i == vim.fn.tabpagenr() and "%#TabLineSel#" or "%#TabLine#"
		s = s .. hl .. "%" .. i .. "T " .. i .. " " .. name .. modified .. " "
	end
	return s .. "%#TabLineFill#%T"
end

local function apply_highlights()
	local p = M.palette()

	-- Normal mode: strong orange block, insert: green, replace: red
	vim.api.nvim_set_hl(0, "Cursor", { fg = p.bg, bg = p.orange, bold = true })
	vim.api.nvim_set_hl(0, "InsertCursor", { fg = p.bg, bg = p.green })
	vim.api.nvim_set_hl(0, "ReplaceCursor", { fg = p.bg, bg = p.red })

	vim.api.nvim_set_hl(0, "CursorLine", { bg = p.bg_highlight })

	-- Current line number in the same orange, so the cursor line is easy to find
	vim.api.nvim_set_hl(0, "CursorLineNr", { fg = p.orange, bold = true })
end

function M.setup()
	vim.o.showtabline = 1
	vim.o.tabline = "%!v:lua.renmons_tabline()"

	vim.opt.guicursor = table.concat({
		"n-v-c:block-Cursor",
		"i-ci-ve:ver30-InsertCursor",
		"r-cr:hor25-ReplaceCursor",
		"o:hor50-Cursor",
		"a:blinkwait700-blinkoff300-blinkon250",
	}, ",")

	apply_highlights()
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("CursorVisuals", { clear = true }),
		callback = apply_highlights,
	})
end

return M
