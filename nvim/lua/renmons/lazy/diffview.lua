-- Winbar labels: every diff window says which side it is (OLD/NEW, OURS/BASE/THEIRS/RESULT)
-- and which revision it shows, instead of diffview's bare "<hash>:<path>".

local EMPTY_TREE = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
local SUBJECT_MAX = 50

-- Per-view cache ("<toplevel>\0<sha>" -> description); cleared on view_opened because HEAD may have moved.
local cache = {}

local function git(top, args)
	local res = vim.system(vim.list_extend({ "git", "-C", top }, args), { text = true }):wait()
	if res.code ~= 0 then
		return nil
	end
	return vim.trim(res.stdout)
end

local function truncate(s, max)
	if vim.fn.strchars(s) <= max then
		return s
	end
	return vim.fn.strcharpart(s, 0, max - 1) .. "…"
end

-- Human name for a commit: HEAD~n on the first-parent line, else the nearest ref (name-rev).
local function ref_name(top, sha)
	local key = top .. "\0first-parents"
	cache[key] = cache[key]
		or vim.split(git(top, { "rev-list", "--first-parent", "--max-count=100", "HEAD" }) or "", "\n")
	for i, c in ipairs(cache[key]) do
		if c == sha then
			return i == 1 and "HEAD" or ("HEAD~" .. (i - 1))
		end
	end
	local name = git(top, { "name-rev", "--name-only", "--no-undefined", sha })
	return name and (name:gsub("^remotes/", ""):gsub("^tags/", ""):gsub("%^0$", ""))
end

-- 'HEAD~1 · a1b2c3d "subject"'
local function describe_commit(top, sha)
	if sha == EMPTY_TREE then
		return "empty tree (before the first commit)"
	end
	local key = top .. "\0" .. sha
	if not cache[key] then
		local log = git(top, { "log", "-1", "--format=%h%x00%s", sha }) or ""
		local short, subject = log:match("^(%x+)%z(.*)$")
		local desc = short or sha:sub(1, 7)
		if subject and subject ~= "" then
			desc = desc .. ' "' .. truncate(subject, SUBJECT_MAX) .. '"'
		end
		local name = ref_name(top, sha)
		cache[key] = name and (name .. " · " .. desc) or desc
	end
	return cache[key]
end

local function describe_rev(top, rev)
	local RevType = require("diffview.vcs.rev").RevType
	if rev.type == RevType.LOCAL then
		return "Working tree"
	elseif rev.type == RevType.STAGE then
		return "Index (staged)"
	elseif rev.commit then
		return describe_commit(top, rev.commit)
	end
	return "?"
end

local function winbar_for(view, file, symbol)
	local top = view.adapter.ctx.toplevel
	local tag, group, what

	local merge = view.merge_ctx
	if file.kind == "conflicting" and merge then
		local sides = {
			a = { "OURS", "Ours", merge.ours },
			b = { "RESULT", "Result" },
			c = { "THEIRS", "Theirs", merge.theirs },
			d = { "BASE", "Base", merge.base },
		}
		local side = sides[symbol]
		if not side then
			return nil
		end
		tag, group = side[1], side[2]
		what = side[3] and side[3].hash and describe_commit(top, side[3].hash) or describe_rev(top, file.rev)
	else
		if symbol == "a" then
			tag, group = "◀ OLD", "Old"
		else
			tag, group = "NEW ▶", "New"
		end
		what = describe_rev(top, file.rev)
	end

	if file.nulled then
		what = what .. " · (file does not exist here)"
	end
	return ("%%#DiffviewWinbar%s# %s %%* %s"):format(group, tag, (what:gsub("%%", "%%%%")))
end

local function set_highlights()
	local function fg(name)
		return vim.api.nvim_get_hl(0, { name = name, link = false }).fg
	end
	local sources = {
		Old = "diffRemoved",
		New = "diffAdded",
		Ours = "diffAdded",
		Theirs = "diffChanged",
		Base = "Comment",
		Result = "Title",
	}
	for group, src in pairs(sources) do
		vim.api.nvim_set_hl(0, "DiffviewWinbar" .. group, { fg = fg(src), bold = true })
	end
end

local function toggle_working_tree()
	if require("diffview.lib").get_current_view() then
		vim.cmd("DiffviewClose")
	else
		vim.cmd("DiffviewOpen")
	end
end

local function open_conflicts()
	local root = require("renmons.util").git_root()
	if not root then
		return vim.notify("Not in a git repo", vim.log.levels.WARN)
	end
	local files = vim.fn.systemlist({ "git", "-C", root, "diff", "--name-only", "--diff-filter=U" })
	if #files == 0 then
		return vim.notify("No merge conflicts", vim.log.levels.INFO)
	end
	local args = { "--untracked-files=no", "--" }
	for _, f in ipairs(files) do
		table.insert(args, vim.fn.fnameescape(root .. "/" .. f))
	end
	vim.cmd("DiffviewOpen " .. table.concat(args, " "))
end

-- Diffview's defaults put <leader>e, <leader>b and <leader>c* on buffers, shadowing the
-- global file tree, buffer and code (e.g. <leader>ca code action) maps. Move them under <leader>g.
local function keymaps()
	local actions = require("diffview.actions")
	local function off(lhs)
		return { "n", lhs, false }
	end

	local shared = {
		{ "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close diffview" } },
		{ "n", "]f", actions.select_next_entry, { desc = "Open the diff for the next file" } },
		{ "n", "[f", actions.select_prev_entry, { desc = "Open the diff for the previous file" } },
		off("<leader>e"),
		off("<leader>b"),
		{ "n", "<leader>gdf", actions.focus_files, { desc = "Diffview: focus the file panel" } },
		{ "n", "<leader>gdt", actions.toggle_files, { desc = "Diffview: toggle the file panel" } },
	}

	local whole_file = {}
	for _, c in ipairs({ { "O", "ours" }, { "T", "theirs" }, { "B", "base" }, { "A", "all" } }) do
		table.insert(whole_file, off("<leader>c" .. c[1]))
		table.insert(whole_file, {
			"n",
			"<leader>gc" .. c[1],
			actions.conflict_choose_all(c[2]),
			{ desc = "Conflict: take " .. c[2]:upper() .. " for the whole file" },
		})
	end

	local view = vim.list_extend(vim.deepcopy(shared), whole_file)
	for _, c in ipairs({ { "o", "ours" }, { "t", "theirs" }, { "b", "base" }, { "a", "all" } }) do
		table.insert(view, off("<leader>c" .. c[1]))
		table.insert(view, {
			"n",
			"<leader>gc" .. c[1],
			actions.conflict_choose(c[2]),
			{ desc = "Conflict: take " .. c[2]:upper() },
		})
	end

	return {
		view = view,
		file_panel = vim.list_extend(vim.deepcopy(shared), whole_file),
		file_history_panel = vim.deepcopy(shared),
	}
end

return {
	"sindrets/diffview.nvim",
	cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
	keys = {
		{ "<leader>gdd", toggle_working_tree, desc = "Diffview: working tree changes (toggle)" },
		{ "<leader>gdc", "<cmd>DiffviewOpen HEAD^!<cr>", desc = "Diffview: last commit" },
		{ "<leader>gdm", "<cmd>DiffviewOpen origin/main...HEAD<cr>", desc = "Diffview: branch vs origin/main" },
		{ "<leader>gdx", open_conflicts, desc = "Diffview: only files with merge conflicts" },
		{ "<leader>gdh", "<cmd>DiffviewFileHistory %<cr>", desc = "Diffview: history of this file" },
		{ "<leader>gdH", "<cmd>DiffviewFileHistory<cr>", desc = "Diffview: history of the repo / branch" },
	},
	init = function()
		-- :q inside a diffview tab closes the whole view instead of a single window
		vim.keymap.set("c", "<CR>", function()
			if vim.fn.getcmdtype() == ":" and package.loaded["diffview"] then
				local cmd = vim.trim(vim.fn.getcmdline())
				local is_quit = cmd:match("^q!?$") or cmd:match("^quit!?$")
				if is_quit and require("diffview.lib").get_current_view() then
					return "<C-u>DiffviewClose<CR>"
				end
			end
			return "<CR>"
		end, { expr = true, desc = "Close diffview on :q" })
	end,
	opts = function()
		return {
			enhanced_diff_hl = true,
			view = {
				default = { winbar_info = true },
				merge_tool = { winbar_info = true },
				file_history = { winbar_info = true },
			},
			file_panel = {
				listing_style = "tree",
				tree_options = { flatten_dirs = true, folder_statuses = "always" },
				win_config = { width = 45 },
			},
			keymaps = keymaps(),
			hooks = {
				view_opened = function()
					cache = {}
				end,
				-- Runs after diffview set its own winbar; replace it with the labelled one.
				diff_buf_win_enter = function(_, winid, ctx)
					local view = require("diffview.lib").get_current_view()
					local win = view and view.cur_layout and view.cur_layout[ctx.symbol]
					if win and win.file and win.id == winid and win.file.rev then
						local winbar = winbar_for(view, win.file, ctx.symbol)
						if winbar then
							vim.wo[winid].winbar = winbar
						end
					end
				end,
			},
		}
	end,
	config = function(_, opts)
		set_highlights()
		vim.api.nvim_create_autocmd("ColorScheme", {
			group = vim.api.nvim_create_augroup("renmons_diffview_winbar", { clear = true }),
			callback = set_highlights,
		})
		require("diffview").setup(opts)
	end,
}
