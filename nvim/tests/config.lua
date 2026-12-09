-- Checks that need the real config (startup, lazy loading, tab bar, diagnostics,
-- spell). Run: nvim --headless "+lua dofile('nvim/tests/config.lua')" +qa
local checks, failures = 0, 0

local function check(ok, label)
	checks = checks + 1
	if not ok then
		failures = failures + 1
		print("FAIL " .. label)
	end
end

check(vim.v.errmsg == "", "startup errors: " .. vim.inspect(vim.v.errmsg))
check(vim.g.mapleader == " ", "leader is space")
check(vim.g.colors_name == "tokyonight-moon", "colourscheme: " .. tostring(vim.g.colors_name))
check(vim.o.tabline:find("renmons_tabline", 1, true) ~= nil, "tabline option points at ui.lua")

-- tab bar: "<current tab marker> 1 <name>" and the trailing fill group
check(type(_G.renmons_tabline) == "function", "tabline function exists")
local tabline = _G.renmons_tabline()
check(type(tabline) == "string" and tabline:find("%1T", 1, true) ~= nil, "tabline renders the tab: " .. tabline)
check(tabline:sub(-2) == "%T", "tabline ends with the fill group")

-- diagnostics: full text below the cursor line, toggle switches to inline and back
local diagnostics = require("renmons.diagnostics")
local lines = vim.diagnostic.config().virtual_lines
check(type(lines) == "table" and lines.current_line == true, "diagnostics start below the line")
diagnostics.toggle()
check(vim.diagnostic.config().virtual_lines == false, "toggle: lines -> inline")
check(type(vim.diagnostic.config().virtual_text) == "table", "toggle: inline text set")
diagnostics.toggle()
check(vim.diagnostic.config().virtual_lines.current_line == true, "toggle: back to lines")

-- spell per filetype, and off again in another window
vim.cmd("enew")
vim.bo.filetype = "markdown"
check(vim.wo.spell == true, "spell on in markdown")
check(vim.bo.spelllang:find("de_de", 1, true) ~= nil, "spelllang: " .. tostring(vim.bo.spelllang))
vim.cmd("new")
vim.bo.filetype = "lua"
check(vim.wo.spell == false, "spell off in lua")

-- shared helpers from util.lua (used by the plugin specs)
local util = require("renmons.util")
check(util.git_root() ~= nil, "git_root finds the repo")
check(util.mason_path():find("mason", 1, true) ~= nil, "mason_path: " .. util.mason_path())
local test_map = util.mapper("Test", { buffer = 0 })
test_map("n", "<Plug>(renmons-test)", function() end, "prefix")
test_map("n", "<Plug>(renmons-test2)", function() end, "second")
check(vim.fn.maparg("<Plug>(renmons-test)", "n", false, true).desc == "Test: prefix", "mapper prefixes descs")
check(vim.fn.maparg("<Plug>(renmons-test2)", "n", false, true).desc == "Test: second", "mapper keeps each desc")

-- nothing heavy may load at startup; plugin specs must keep a trigger
for _, name in ipairs({ "blink.cmp", "mason", "telescope", "oil", "vimtex", "dap", "conform", "neotest" }) do
	check(package.loaded[name] == nil, name .. " loaded at startup")
end

-- no duplicate global keymaps (same mode + lhs twice; the later one silently wins)
-- and every <leader> map has a description for which-key
local seen, duplicates, no_desc = {}, {}, {}
for _, m in ipairs(vim.fn.maplist()) do
	if m.buffer == 0 then
		local key = m.mode .. "\t" .. m.lhs
		if seen[key] then
			table.insert(duplicates, key)
		end
		seen[key] = true
		if m.lhs:sub(1, 7) == "<Space>" and m.lhs ~= "<Space>" and (m.desc == nil or m.desc == "") then
			table.insert(no_desc, m.mode .. " " .. m.lhs)
		end
	end
end
check(#duplicates == 0, "duplicate keymaps: " .. vim.inspect(duplicates))
check(#no_desc == 0, "<leader> maps without desc: " .. vim.inspect(no_desc))

-- whitespace trim on save skips buffers that can't be changed instead of raising E21
-- (last: writing lazy-loads conform)
vim.cmd("enew")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "trailing  " })
vim.bo.modifiable = false
local readonly_file = vim.fn.tempname()
local write_ok, write_err = pcall(vim.cmd, "silent write " .. readonly_file)
check(write_ok, "write nomodifiable buffer: " .. tostring(write_err))
check(vim.fn.readfile(readonly_file)[1] == "trailing  ", "nomodifiable buffer written unchanged")
vim.fn.delete(readonly_file)

if failures > 0 then
	print(("%d/%d config checks failed"):format(failures, checks))
	os.exit(1)
end

print(("%d config checks passed"):format(checks))
