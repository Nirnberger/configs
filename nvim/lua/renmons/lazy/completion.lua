-- Completion menu (blink.cmp) and snippets (friendly-snippets, expanded with vim.snippet)

-- Plain letters instead of Nerd Font glyphs when the terminal has none.
local plain_icons = {
	Text = "T",
	Method = "M",
	Function = "F",
	Constructor = "C",
	Field = "f",
	Variable = "v",
	Property = "p",
	Class = "c",
	Interface = "I",
	Struct = "S",
	Module = "m",
	Unit = "u",
	Value = "V",
	Enum = "E",
	EnumMember = "M",
	Keyword = "K",
	Constant = "C",
	Snippet = "s",
	Color = "#",
	File = "f",
	Reference = "r",
	Folder = "d",
	Event = "e",
	Operator = "o",
	TypeParameter = "t",
}

return {
	{
		"saghen/blink.cmp",
		-- v2 is still in development; the v1 tag also ships a prebuilt fuzzy binary
		version = "1.*",
		event = { "InsertEnter", "CmdlineEnter" }, -- cmdline completion works immediately
		dependencies = { "rafamadriz/friendly-snippets" },
		opts = {
			keymap = {
				preset = "default", -- C-space, C-e, C-y, C-p/C-n, C-b/C-f, Up/Down
				["<CR>"] = { "accept", "fallback" }, -- no selection: plain newline
				["<C-j>"] = { "select_next", "fallback" },
				["<C-k>"] = { "select_prev", "fallback" },
				-- Tab: next menu item, otherwise expand/jump a snippet, otherwise Tab
				["<Tab>"] = {
					function(cmp)
						if cmp.is_menu_visible() then
							cmp.select_next()
							return true
						end
					end,
					"snippet_forward",
					"fallback",
				},
				["<S-Tab>"] = {
					function(cmp)
						if cmp.is_menu_visible() then
							cmp.select_prev()
							return true
						end
					end,
					"snippet_backward",
					"fallback",
				},
			},
			appearance = {
				nerd_font_variant = "mono",
				kind_icons = (not vim.g.have_nerd_font) and plain_icons or nil,
			},
			completion = {
				-- nothing preselected: Enter only accepts an item you picked
				list = { selection = { preselect = false } },
				documentation = {
					auto_show = true,
					auto_show_delay_ms = 200,
					window = { border = "rounded" },
				},
				menu = { border = "rounded" },
			},
			signature = {
				enabled = true,
				window = { border = "rounded" },
			},
			sources = {
				default = { "lazydev", "lsp", "path", "snippets", "buffer" },
				providers = {
					lazydev = {
						name = "LazyDev",
						module = "lazydev.integrations.blink",
						score_offset = 100, -- above lua_ls so `require` modules come first
					},
				},
			},
		},
		opts_extend = { "sources.default" },
	},
}
