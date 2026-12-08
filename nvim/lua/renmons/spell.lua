-- <leader>zz: walk through spelling mistakes one by one and pick a fix from a list
local M = {}

-- Replace the occurrence of `word` at or after `col` (0-based) in `line`.
-- Returns the new line, or nil when the word is empty or not found.
function M.replace_word(line, col, word, new_word)
	if word == nil or word == "" then
		return nil
	end

	local cursor = col + 1 -- string positions are 1-based
	local start = 1
	while true do
		local s, e = line:find(word, start, true) -- plain find, no patterns
		if not s then
			return nil
		end
		if e >= cursor then
			return line:sub(1, s - 1) .. new_word .. line:sub(e + 1)
		end
		start = e + 1
	end
end

-- A short slice of `line` around `col` (0-based) for the selection prompt.
function M.context(line, col, radius)
	radius = radius or 50

	local cursor = col + 1 -- string positions are 1-based
	local start_col = math.max(1, cursor - radius)
	local end_col = math.min(#line, cursor + radius)

	local context = line:sub(start_col, end_col)
	if start_col > 1 then
		context = "…" .. context
	end
	if end_col < #line then
		context = context .. "…"
	end
	return context
end

local function replace_current_word(new_word)
	local word = vim.fn.expand("<cword>")
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	local replaced = M.replace_word(vim.api.nvim_get_current_line(), col, word, new_word)
	if replaced then
		vim.api.nvim_buf_set_lines(0, row - 1, row, false, { replaced })
	end
end

local function get_spelling_context(radius)
	local _, col = unpack(vim.api.nvim_win_get_cursor(0))
	return M.context(vim.api.nvim_get_current_line(), col, radius)
end

local function fix_next_spelling_mistake()
	local before = vim.api.nvim_win_get_cursor(0)

	vim.cmd("silent! normal! ]s")

	local after = vim.api.nvim_win_get_cursor(0)

	if before[1] == after[1] and before[2] == after[2] then
		vim.notify("No more spelling mistakes")
		return
	end

	local word = vim.fn.expand("<cword>")
	local bad = vim.fn.spellbadword(word)

	if bad[1] == "" then
		vim.notify("No spelling mistake under cursor")
		return
	end

	local suggestions = vim.fn.spellsuggest(word, 10)

	table.insert(suggestions, "✍ Custom correction...")
	table.insert(suggestions, "✓ Add word as correct")
	table.insert(suggestions, "⏭ Skip word")

	local context = get_spelling_context(20)

	vim.ui.select(suggestions, {
		prompt = string.format("Context: %s\n", context),
	}, function(choice)
		if not choice then
			return
		end

		if choice == "✍ Custom correction..." then
			vim.ui.input({
				prompt = "Correction for '" .. word .. "': ",
				default = word,
			}, function(input)
				if not input or input == "" then
					return
				end

				replace_current_word(input)
				vim.schedule(fix_next_spelling_mistake)
			end)

			return
		end

		if choice == "✓ Add word as correct" then
			vim.cmd("normal! zg")
			vim.schedule(fix_next_spelling_mistake)
			return
		end

		if choice == "⏭ Skip word" then
			vim.schedule(fix_next_spelling_mistake)
			return
		end

		replace_current_word(choice)
		vim.schedule(fix_next_spelling_mistake)
	end)
end

M.fix_next = fix_next_spelling_mistake

-- Text files get spell checking; the highlight follows the active colourscheme.
function M.setup()
	local group = vim.api.nvim_create_augroup("SpellSettings", { clear = true })

	local function highlight()
		vim.api.nvim_set_hl(0, "SpellBad", {
			bg = require("renmons.ui").palette().diff_delete,
			bold = true,
			underline = false,
			nocombine = true,
		})
	end

	highlight()
	vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlight })
	vim.api.nvim_create_autocmd("FileType", {
		group = group,
		pattern = { "markdown", "tex", "latex", "text", "gitcommit" },
		callback = function()
			vim.opt_local.spell = true
			vim.opt_local.spelllang = { "en_us", "de_de" }
		end,
	})
end

return M
