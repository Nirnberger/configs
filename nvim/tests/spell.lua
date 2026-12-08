-- Unit checks for the pure parts of the spell module.
-- Run: nvim --headless --clean -l tests/spell.lua
local source = debug.getinfo(1, "S").source:sub(2)
vim.opt.rtp:prepend(vim.fn.fnamemodify(source, ":h:h"))

local spell = require("renmons.spell")

local checks, failures = 0, 0

local function eq(actual, expected, label)
	checks = checks + 1
	if actual ~= expected then
		failures = failures + 1
		print(("FAIL %s\n  expected: %s\n  actual:   %s"):format(label, vim.inspect(expected), vim.inspect(actual)))
	end
end

-- context(): a window around the cursor, with … where the line was cut
eq(spell.context("hello", 0), "hello", "whole short line")
eq(spell.context("hello", 0, 3), "hell…", "cut at the end")
eq(spell.context("hello", 4, 3), "…ello", "cut at the start")
eq(spell.context("hello world", 6, 3), "…lo worl…", "cut on both sides")
eq(spell.context("", 0, 5), "", "empty line")

-- replace_word(): the occurrence at/after the cursor, plain text matching
eq(spell.replace_word("foo bar foo", 0, "foo", "baz"), "baz bar foo", "first occurrence")
eq(spell.replace_word("foo bar foo", 8, "foo", "baz"), "foo bar baz", "occurrence after the cursor")
eq(spell.replace_word("foo foo", 1, "foo", "x"), "x foo", "cursor inside the word")
eq(spell.replace_word("a.c x", 0, "a.c", "b"), "b x", "dots are not patterns")
eq(spell.replace_word("foo bar", 0, "nope", "x"), nil, "word not on the line")
eq(spell.replace_word("foo", 0, "", "x"), nil, "empty word")

if failures > 0 then
	print(("%d/%d spell checks failed"):format(failures, checks))
	os.exit(1)
end

print(("%d spell checks passed"):format(checks))
