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
-- Without a German spell file (fresh CI), spell-checked buffers would ask
-- "Download? [y/N]" and block the headless run forever.
pcall(vim.api.nvim_del_augroup_by_name, "nvim.spellfile")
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

-- diff keys live under <leader>gd; the old flat ones are gone, and no <leader> map is a
-- prefix of another (which-key would wait for a timeout before running the shorter one)
for _, k in ipairs({ "dd", "dc", "dm", "dx", "dh", "dH", "db", "dC", "dr" }) do
	check(vim.fn.maparg("<leader>g" .. k, "n") ~= "", "<leader>g" .. k .. " mapped")
end
for _, k in ipairs({ "v", "V", "c", "C", "m", "h", "H", "x", "d", "D" }) do
	check(vim.fn.maparg("<leader>g" .. k, "n") == "", "old <leader>g" .. k .. " removed")
end
local leader_maps, prefixes = {}, {}
for _, m in ipairs(vim.fn.maplist()) do
	if m.buffer == 0 and m.mode:find("n") and m.lhs:sub(1, 7) == "<Space>" and m.rhs ~= "<Nop>" then
		table.insert(leader_maps, m.lhs)
	end
end
for _, a in ipairs(leader_maps) do
	for _, b in ipairs(leader_maps) do
		if a ~= b and b:sub(1, #a) == a then
			table.insert(prefixes, a .. " shadows " .. b)
		end
	end
end
check(#prefixes == 0, "prefix-colliding <leader> maps: " .. vim.inspect(prefixes))

-- The <leader>f pickers open and list what they promise; entries are { ordinal, value }.
local function picker_entries(keys)
	vim.api.nvim_feedkeys(vim.keycode(keys), "mx", false)
	local entries = {}
	vim.wait(5000, function()
		local picker = require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf())
		if not (picker and picker.manager) then
			return false
		end
		entries = {}
		for entry in picker.manager:iter() do
			table.insert(entries, { ordinal = entry.ordinal, value = entry.value })
		end
		return #entries > 0
	end)
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
	return entries
end

-- <leader>fk lists keymaps by description, e.g. the lazy-loaded diff keys
local keymap_lines = picker_entries("<Space>fk")
local found_gdb, found_plug = false, false
for _, line in ipairs(keymap_lines) do
	found_gdb = found_gdb
		or (line.ordinal:find("<Space>gdb", 1, true) and line.ordinal:find("pick a branch", 1, true)) ~= nil
	found_plug = found_plug or line.value.lhs:find("<Plug>", 1, true) ~= nil
end
check(found_gdb, "<leader>fk lists <leader>gdb with its desc (" .. #keymap_lines .. " entries)")
check(not found_plug, "<leader>fk hides <Plug> targets")

local function has_ordinal(entries, ordinal)
	for _, e in ipairs(entries) do
		if e.ordinal == ordinal then
			return true
		end
	end
	return false
end
check(has_ordinal(picker_entries("<Space>fh"), "lua-guide"), "<leader>fh lists help tags")
-- lazy-loaded plugin commands are there before the plugin loads
check(has_ordinal(picker_entries("<Space>fc"), "DiffviewOpen"), "<leader>fc lists commands")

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

-- format/trim on save only in projects with a formatter config (or this config repo)
local autoformat = require("renmons.util").autoformat
local tmp = vim.fn.tempname()
local function project_file(rel, files)
	for name, content in pairs(files or {}) do
		vim.fn.mkdir(vim.fs.dirname(tmp .. "/" .. name), "p")
		vim.fn.writefile(vim.split(content, "\n"), tmp .. "/" .. name)
	end
	vim.fn.mkdir(vim.fs.dirname(tmp .. "/" .. rel), "p")
	vim.cmd("edit " .. vim.fn.fnameescape(tmp .. "/" .. rel))
	return vim.api.nvim_get_current_buf()
end
local foreign = project_file("foreign/src/A.txt", { ["foreign/pom.xml"] = "<project></project>" })
check(not autoformat(foreign), "autoformat off without formatter config")
check(autoformat(project_file("stylua/lua/a.txt", { ["stylua/stylua.toml"] = "" })), "autoformat with stylua.toml")
check(
	autoformat(project_file("spotless/src/B.txt", { ["spotless/pom.xml"] = "<artifactId>spotless-maven-plugin" })),
	"autoformat with spotless in pom.xml"
)
check(
	autoformat(project_file("pkg/x.txt", { ["pkg/package.json"] = '{ "prettier": {} }' })),
	"autoformat with prettier key in package.json"
)
check(
	autoformat(project_file("pkg2/x.txt", { ["pkg2/package.json"] = "{}" })) == false,
	"plain package.json is no opt-in"
)
vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.stdpath("config") .. "/init.lua"))
check(autoformat(0), "autoformat in the config repo")
vim.g.autoformat = true
check(autoformat(foreign), "vim.g.autoformat = true forces it on")
vim.g.autoformat = nil
vim.b[foreign].autoformat = true
check(autoformat(foreign), "vim.b.autoformat = true forces it on")
vim.g.autoformat = false
check(not autoformat(0), "vim.g.autoformat = false turns it off")
vim.g.autoformat = nil
vim.cmd("silent! %bwipeout!")

-- a write in a foreign project keeps trailing whitespace and a missing final newline
local foreign_file = tmp .. "/foreign/src/C.txt"
vim.fn.writefile({ "trailing  " }, foreign_file, "b")
vim.cmd("edit " .. vim.fn.fnameescape(foreign_file))
vim.cmd("silent write")
local written = io.open(foreign_file, "rb")
local foreign_content = written and written:read("*a")
if written then
	written:close()
end
check(foreign_content == "trailing  ", "foreign file written unchanged: " .. vim.inspect(foreign_content))
vim.fn.delete(tmp, "rf")

-- oil is the file explorer: `nvim <dir>`, `:e <dir>` and <leader>e open it
check(vim.fn.maparg("<leader>E", "n") == "", "<leader>E removed (<leader>nt is the float)")
local oil_dir = vim.fn.tempname()
vim.fn.mkdir(oil_dir .. "/sub", "p")
vim.fn.writefile({}, oil_dir .. "/b.txt")
vim.fn.writefile({}, oil_dir .. "/sub/c.txt")
vim.fn.writefile({}, oil_dir .. "/a.txt")
local oil_out = vim.fn.tempname()
vim
	.system({
		vim.v.progpath,
		"--headless",
		oil_dir,
		"+lua vim.defer_fn(function() vim.fn.writefile({ vim.bo.filetype }, '" .. oil_out .. "') vim.cmd('qa!') end, 1000)",
	})
	:wait(20000)
check((vim.fn.readfile(oil_out)[1] or "") == "oil", "nvim <dir> opens oil")
vim.fn.delete(oil_out)
local function wait_oil()
	return vim.wait(5000, function()
		return vim.bo.filetype == "oil" and vim.api.nvim_buf_line_count(0) > 1
	end)
end
vim.cmd("edit " .. vim.fn.fnameescape(oil_dir .. "/sub"))
check(wait_oil(), ":e <dir> opens oil")
vim.cmd("edit " .. vim.fn.fnameescape(oil_dir .. "/b.txt"))
vim.api.nvim_feedkeys(vim.keycode("<Space>e"), "mx", false)
check(
	wait_oil() and vim.api.nvim_get_current_line():find("b.txt", 1, true) ~= nil,
	"<leader>e puts the cursor on the file"
)
vim.api.nvim_exec_autocmds("User", { pattern = "PersistenceSavePre" })
local oil_bufs = vim.tbl_filter(function(b)
	return vim.api.nvim_buf_get_name(b):match("^oil://") ~= nil
end, vim.api.nvim_list_bufs())
check(#oil_bufs == 0, "oil buffers stay out of sessions")
vim.cmd("silent! %bwipeout!")
vim.fn.delete(oil_dir, "rf")

-- oil hides .git/.DS_Store always and gitignored entries until g.; plain folders show everything
local function oil_entries()
	local names = {}
	for i = 1, vim.api.nvim_buf_line_count(0) do
		local entry = require("oil").get_entry_on_line(0, i)
		if entry then
			names[entry.name] = true
		end
	end
	return names
end
-- (oil-git-status raced with buffers wiped by these switches, see the check further down)
vim.cmd("messages clear")
local oil_repo = vim.fn.tempname()
vim.fn.mkdir(oil_repo, "p")
oil_repo = vim.fn.resolve(oil_repo)
vim.system({ "git", "init", "-q", oil_repo }):wait()
vim.fn.writefile({ "ignored.log" }, oil_repo .. "/.gitignore")
for _, name in ipairs({ "kept.txt", "ignored.log", ".DS_Store" }) do
	vim.fn.writefile({}, oil_repo .. "/" .. name)
end
vim.cmd("edit " .. vim.fn.fnameescape(oil_repo))
wait_oil()
local shown = oil_entries()
check(shown["kept.txt"] and shown[".gitignore"], "oil lists normal files and dotfiles")
check(not shown["ignored.log"], "oil hides gitignored files")
check(not shown[".git"] and not shown[".DS_Store"], "oil hides .git and .DS_Store")
require("oil").toggle_hidden()
vim.wait(2000, function()
	return oil_entries()["ignored.log"] ~= nil
end)
shown = oil_entries()
check(shown["ignored.log"], "g. shows gitignored files")
check(not shown[".git"] and not shown[".DS_Store"], "g. keeps .git and .DS_Store hidden")
require("oil").toggle_hidden()
local plain_dir = vim.fn.tempname()
vim.fn.mkdir(plain_dir, "p")
vim.fn.writefile({}, plain_dir .. "/ignored.log")
vim.cmd("edit " .. vim.fn.fnameescape(plain_dir))
wait_oil()
check(oil_entries()["ignored.log"], "oil works outside git repos")

-- buffer-local oil keys
vim.cmd("edit " .. vim.fn.fnameescape(oil_repo))
wait_oil()
for _, lhs in ipairs({ "gd", "gy", "<C-x>", "<leader>ff", "<leader>fg" }) do
	check(vim.fn.maparg(lhs, "n", false, true).buffer == 1, "oil maps " .. lhs .. " in its buffer")
end
local columns = #require("oil.config").columns
vim.api.nvim_feedkeys("gd", "mx", false)
check(#require("oil.config").columns == columns + 2, "gd shows size and mtime")
vim.api.nvim_feedkeys("gd", "mx", false)
check(#require("oil.config").columns == columns, "gd hides them again")
vim.fn.search("kept.txt")
vim.api.nvim_feedkeys('"agy', "mx", false)
check(vim.fn.getreg("a") == oil_repo .. "/kept.txt", "gy yanks the full path: " .. vim.fn.getreg("a"))

-- oil-git-status must not fail when an oil buffer is gone before `git status` returns
check(vim.g.oil_git_status_guarded == 2, "oil-git-status guards found")
vim.api.nvim_create_autocmd("User", {
	pattern = "OilEnter",
	once = true,
	callback = function(args)
		vim.schedule(function()
			pcall(vim.api.nvim_buf_delete, args.data.buf, { force = true })
		end)
	end,
})
vim.cmd("edit " .. vim.fn.fnameescape(plain_dir .. "/"))
vim.cmd("edit " .. vim.fn.fnameescape(oil_repo .. "/"))
vim.wait(1000)
local oil_messages = vim.fn.execute("messages")
check(not oil_messages:find("Invalid buffer", 1, true), "wiping an oil buffer early: " .. oil_messages)
vim.cmd("silent! %bwipeout!")

-- LSP edits for a renamed file land in the new file; oil's autosave must not recreate the old one
check(
	vim.tbl_get(vim.lsp.config["*"], "capabilities", "workspace", "fileOperations", "willRename") == true,
	"LSP clients offer willRename"
)
local old_file, new_file = oil_repo .. "/old.txt", oil_repo .. "/new.txt"
vim.fn.writefile({ "old" }, old_file)
local lsp_workspace = require("oil.lsp.workspace")
local will_rename = lsp_workspace.will_rename_files
lsp_workspace.will_rename_files = function()
	local buf = vim.fn.bufadd(old_file)
	vim.fn.bufload(buf)
	vim.api.nvim_buf_set_lines(buf, 0, -1, true, { "new" })
	local edit = { changes = { [vim.uri_from_fname(old_file)] = {} } }
	return { { edit = edit, offset_encoding = "utf-16" } }
end
local did_perform = require("oil.lsp.helpers").will_perform_file_operations({
	{ type = "move", entry_type = "file", src_url = "oil://" .. old_file, dest_url = "oil://" .. new_file },
})
lsp_workspace.will_rename_files = will_rename
vim.uv.fs_rename(old_file, new_file)
did_perform()
check(vim.fn.filereadable(old_file) == 0, "rename leaves no old file behind")
check(vim.fn.readfile(new_file)[1] == "new", "rename saves the LSP edit in the new file")

vim.cmd("silent! %bwipeout!")
vim.fn.delete(oil_repo, "rf")
vim.fn.delete(plain_dir, "rf")

-- vtsls only implements didRename (moved folders included) and fixes the imports afterwards
-- through workspace/applyEdit; those files must be saved, not left modified in hidden buffers
-- outside a git repo and deleted at the end: gitsigns still attaches to the edited file
local rename_root = vim.fn.resolve(vim.fn.tempname())
vim.fn.mkdir(rename_root .. "/lib", "p")
local importer = rename_root .. "/importer.txt"
vim.fn.writefile({ "lib" }, importer)
local renamed
local fake_id = vim.lsp.start({
	name = "fake-did-rename",
	root_dir = rename_root,
	cmd = function(dispatchers)
		local closing = false
		return {
			request = function(method, _, callback)
				local folders = { { pattern = { glob = "**/*", matches = "folder" } } }
				callback(nil, method == "initialize" and {
					capabilities = { workspace = { fileOperations = { didRename = { filters = folders } } } },
				} or nil)
				return true, 1
			end,
			notify = function(method, params)
				if method == "workspace/didRenameFiles" then
					renamed = params.files
					local range = { start = { line = 0, character = 0 }, ["end"] = { line = 0, character = 3 } }
					vim.schedule(function()
						dispatchers.server_request("workspace/applyEdit", {
							edit = { changes = { [vim.uri_from_fname(importer)] = { { range = range, newText = "core" } } } },
						})
					end)
				end
				return true
			end,
			is_closing = function()
				return closing
			end,
			terminate = function()
				closing = true
			end,
		}
	end,
}, { attach = false })
vim.wait(2000, function()
	return fake_id and vim.lsp.get_client_by_id(fake_id).initialized
end)
local did_move = require("oil.lsp.helpers").will_perform_file_operations({
	{
		type = "move",
		entry_type = "directory",
		src_url = "oil://" .. rename_root .. "/lib/",
		dest_url = "oil://" .. rename_root .. "/core/",
	},
})
vim.uv.fs_rename(rename_root .. "/lib", rename_root .. "/core")
did_move()
vim.wait(2000, function()
	return vim.fn.readfile(importer)[1] == "core"
end)
check(renamed ~= nil, "a moved folder reaches didRename servers")
check(vim.fn.readfile(importer)[1] == "core", "late rename edits are saved")
check(vim.fn.bufexists(importer) == 0, "late rename edits leave no hidden buffer")
vim.lsp.get_client_by_id(fake_id):stop(true)

-- gitsigns' per-file diff maps sit in the same <leader>gd group
vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.stdpath("config") .. "/init.lua"))
check(
	vim.wait(5000, function()
		return vim.fn.maparg("<leader>gdi", "n") ~= ""
	end),
	"gitsigns maps <leader>gdi"
)
check(vim.fn.maparg("<leader>gdp", "n") ~= "", "gitsigns maps <leader>gdp")
check(vim.fn.maparg("<leader>gd", "n") == "", "gitsigns no longer maps <leader>gd")

-- diffview: in-view keys stay out of the global <leader> groups (e, b, c = code) and every
-- diff window is labelled with its side and revision
vim.cmd("Lazy load diffview.nvim")
local dv_keys = require("diffview.config").get_config().keymaps
for _, panel in ipairs({ "view", "file_panel", "file_history_panel" }) do
	local lhs = {}
	for _, km in ipairs(dv_keys[panel]) do
		lhs[km[2]] = true
		if km[2]:find("^<leader>") then
			check(km[2]:find("^<leader>g") ~= nil, "diffview " .. panel .. " map outside <leader>g: " .. km[2])
		end
	end
	for _, want in ipairs({ "q", "]f", "[f", "<leader>gdf" }) do
		check(lhs[want], "diffview " .. panel .. " maps " .. want)
	end
end

local repo = vim.fn.tempname()
local function git(...)
	local res =
		vim.system(vim.list_extend({ "git", "-C", repo, "-c", "user.name=t", "-c", "user.email=t@t" }, { ... })):wait()
	assert(res.code == 0, table.concat({ ... }, " ") .. ": " .. res.stderr)
end
vim.fn.mkdir(repo, "p")
git("init", "-q")
vim.fn.writefile({ "one" }, repo .. "/f.txt")
git("add", ".")
git("commit", "-qm", "first")
vim.fn.writefile({ "two" }, repo .. "/f.txt")
git("commit", "-qam", "second 100%")
git("tag", "-a", "v1", "-m", "v1", "HEAD~1")
vim.cmd("DiffviewOpen -C=" .. vim.fn.fnameescape(repo) .. " HEAD^!")
local function winbars()
	local bars = {}
	for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.wo[w].winbar ~= "" then
			table.insert(bars, vim.wo[w].winbar)
		end
	end
	return bars
end
vim.wait(5000, function()
	return #winbars() == 2
end)
local bars = winbars()
check(
	#bars == 2 and bars[1]:find("OLD", 1, true) and bars[1]:find('HEAD~1 %(v1%) · %x+ "first"'),
	"old side: " .. vim.inspect(bars[1])
)
check(
	#bars == 2 and bars[2]:find("NEW", 1, true) and bars[2]:find('HEAD %([%w/]+%) · %x+ "second 100%%%%"'),
	"new side: " .. vim.inspect(bars[2])
)
vim.cmd("DiffviewClose")

-- the merge base of A...B is labelled as such (gdm, gdb)
require("renmons.diff").open("-C=" .. vim.fn.fnameescape(repo) .. " v1...HEAD", { a = "merge base with v1" })
vim.wait(5000, function()
	return #winbars() == 2
end)
bars = winbars()
check(
	bars[1] and bars[1]:find("merge base with v1 · HEAD~1 (v1)", 1, true),
	"merge base side: " .. vim.inspect(bars[1])
)
check(require("renmons.diff").take_note() == nil, "note is used by one view only")
vim.cmd("DiffviewClose")
vim.fn.delete(repo, "rf")

-- runInTerminal reuses dap-ui's console: a second run (<leader>jt again while the
-- test still runs, and later runs) must still be able to start its terminal job
require("lazy").load({ plugins = { "nvim-dap" } })
local terminal_win_cmd = require("dap").defaults.fallback.terminal_win_cmd
local function start_in(buf, cmd)
	return pcall(vim.api.nvim_buf_call, buf, function()
		vim.fn.jobstart(cmd, { term = true })
	end)
end
local console = terminal_win_cmd()
check(start_in(console, { "sleep", "2" }), "dap console starts the first terminal job")
local ok, err = start_in(terminal_win_cmd(), { "true" })
check(ok, "dap terminal while the console job still runs: " .. tostring(err))
vim.fn.jobwait({ vim.b[console].terminal_job_id }, 5000)
local reused = terminal_win_cmd()
ok, err = start_in(reused, { "true" })
check(reused == console and ok, "dap console reused after its job exited: " .. tostring(err))

-- over SSH yanks go out as OSC 52; p must not wait for the terminal to answer
local ssh_file, ssh_out = vim.fn.tempname(), vim.fn.tempname()
vim.fn.writefile({ "one", "two" }, ssh_file)
local ssh_env = vim.fn.environ()
ssh_env.SSH_TTY = "/dev/null"
local ssh_run = vim
	.system({
		vim.v.progpath,
		"--headless",
		ssh_file,
		"+lua local r = { vim.g.clipboard and vim.g.clipboard.name or 'none', vim.o.clipboard }"
			.. " vim.cmd('normal! p') vim.cmd('normal! Gyyp')"
			.. " vim.list_extend(r, vim.api.nvim_buf_get_lines(0, 0, -1, false))"
			.. " vim.fn.writefile(r, '"
			.. ssh_out
			.. "') vim.cmd('qa!')",
	}, { env = ssh_env, clear_env = true })
	:wait(20000)
local ssh_result = vim.fn.filereadable(ssh_out) == 1 and vim.fn.readfile(ssh_out) or {}
check(
	vim.deep_equal(ssh_result, { "OSC 52", "unnamedplus", "one", "two", "two" }),
	"ssh clipboard: " .. vim.inspect(ssh_result) .. " " .. tostring(ssh_run.stderr)
)
vim.fn.delete(ssh_file)
vim.fn.delete(ssh_out)
vim.fn.delete(rename_root, "rf")

if failures > 0 then
	print(("%d/%d config checks failed"):format(failures, checks))
	os.exit(1)
end

print(("%d config checks passed"):format(checks))
