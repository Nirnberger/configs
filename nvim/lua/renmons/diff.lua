-- Opening Diffview, directly or from Telescope pickers (branch, commit, any two refs).
local M = {}

-- Extra winbar text for the next view, e.g. { a = "merge base with feature" }: the merge base
-- of A...B has no name of its own, so the side would otherwise look like a random commit.
local next_note

function M.take_note()
	local note = next_note
	next_note = nil
	return note
end

function M.open(args, note)
	next_note = note
	local ok, err = pcall(vim.cmd, "DiffviewOpen " .. args)
	next_note = nil
	if not ok then
		vim.notify(err, vim.log.levels.ERROR)
	end
end

-- A...B: OLD is the merge base of A and B, NEW is B.
function M.open_since_merge_base(ref, head)
	head = head or "HEAD"
	M.open(vim.fn.fnameescape(ref .. "..." .. head), { a = "merge base with " .. ref })
end

local function picked(prompt_bufnr)
	local entry = require("telescope.actions.state").get_selected_entry()
	require("telescope.actions").close(prompt_bufnr)
	return entry and entry.value
end

function M.pick_branch()
	local actions = require("telescope.actions")
	require("telescope.builtin").git_branches({
		prompt_title = "Diff branch · <CR> since merge base · <C-d> tip vs working tree",
		attach_mappings = function(_, map)
			actions.select_default:replace(function(prompt_bufnr)
				local branch = picked(prompt_bufnr)
				if branch then
					M.open_since_merge_base(branch)
				end
			end)
			-- replaces the picker's own <C-d> (delete branch)
			map({ "i", "n" }, "<C-d>", function(prompt_bufnr)
				local branch = picked(prompt_bufnr)
				if branch then
					M.open(vim.fn.fnameescape(branch))
				end
			end)
			return true
		end,
	})
end

function M.pick_commit()
	local actions = require("telescope.actions")
	require("telescope.builtin").git_commits({
		prompt_title = "Diff commit",
		attach_mappings = function()
			actions.select_default:replace(function(prompt_bufnr)
				local sha = picked(prompt_bufnr)
				if sha then
					M.open(sha .. "^!")
				end
			end)
			return true
		end,
	})
end

-- Branches, remote branches and tags, then the last commits of HEAD.
local function ref_entries(root)
	local entries = {}
	local refs = vim.fn.systemlist({
		"git",
		"-C",
		root,
		"for-each-ref",
		"--sort=-committerdate",
		"--format=%(refname)\t%(refname:short)\t%(objectname:short)\t%(contents:subject)",
		"refs/heads",
		"refs/remotes",
		"refs/tags",
	})
	for _, line in ipairs(refs) do
		local full, short, sha, subject = line:match("^(.-)\t(.-)\t(.-)\t(.*)$")
		if full and not full:match("^refs/remotes/.*/HEAD$") then
			local kind = full:match("^refs/tags/") and "tag" or (full:match("^refs/remotes/") and "remote" or "branch")
			table.insert(entries, { value = short, kind = kind, sha = sha, subject = subject })
		end
	end
	for _, line in ipairs(vim.fn.systemlist({ "git", "-C", root, "log", "--max-count=300", "--format=%h\t%s" })) do
		local sha, subject = line:match("^(.-)\t(.*)$")
		if sha then
			table.insert(entries, { value = sha, kind = "commit", sha = sha, subject = subject })
		end
	end
	return entries
end

local function pick_ref(root, title, on_pick)
	local pickers = require("telescope.pickers")
	local finders = require("telescope.finders")
	local previewers = require("telescope.previewers")
	local actions = require("telescope.actions")
	local conf = require("telescope.config").values
	local displayer = require("telescope.pickers.entry_display").create({
		separator = " ",
		items = { { width = 6 }, { width = 30 }, { width = 9 }, { remaining = true } },
	})

	pickers
		.new({}, {
			prompt_title = title,
			finder = finders.new_table({
				results = ref_entries(root),
				entry_maker = function(e)
					return {
						value = e.value,
						ordinal = e.value .. " " .. e.subject,
						display = function()
							return displayer({
								{ e.kind, "TelescopeResultsComment" },
								{ e.kind == "commit" and "" or e.value, "TelescopeResultsIdentifier" },
								{ e.sha, "TelescopeResultsNumber" },
								e.subject,
							})
						end,
					}
				end,
			}),
			sorter = conf.generic_sorter({}),
			previewer = previewers.new_termopen_previewer({
				get_command = function(entry)
					return { "git", "-C", root, "log", "--oneline", "--decorate", "--graph", "--color", "-n", "100", entry.value }
				end,
			}),
			attach_mappings = function()
				actions.select_default:replace(function(prompt_bufnr)
					local ref = picked(prompt_bufnr)
					if ref then
						on_pick(ref)
					end
				end)
				return true
			end,
		})
		:find()
end

function M.pick_range()
	local root = require("renmons.util").git_root()
	if not root then
		return vim.notify("Not in a git repo", vim.log.levels.WARN)
	end
	pick_ref(root, "Diff from (OLD)", function(from)
		-- schedule: the first picker must be fully closed before the second opens
		vim.schedule(function()
			pick_ref(root, "Diff to (NEW) · from " .. from, function(to)
				M.open(vim.fn.fnameescape(from .. ".." .. to))
			end)
		end)
	end)
end

return M
