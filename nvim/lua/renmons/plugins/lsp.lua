return {
	{
		"folke/lazydev.nvim", -- replaces the archived neodev.nvim
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
	},

	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"mason-org/mason.nvim",
			"mason-org/mason-lspconfig.nvim",
			"b0o/SchemaStore.nvim", -- JSON/YAML schemas (package.json, tsconfig, CloudFormation, GH Actions, ...)
		},
		-- Neovim 0.11+ sends its own LSP capabilities (snippets included), no cmp helper needed.
		-- Diagnostic display (setup + <leader>ud) lives in lua/renmons/diagnostics.lua.
		init = function()
			-- oil sends workspace/willRenameFiles + didRenameFiles on renames and moves, so the
			-- server fixes imports and references. Neovim itself declares them unsupported and
			-- servers only offer them when the client does. At startup: java.lua reuses this.
			vim.lsp.config("*", {
				capabilities = { workspace = { fileOperations = { willRename = true, didRename = true } } },
			})
		end,
		config = function()
			vim.lsp.config("lua_ls", {
				settings = {
					Lua = {
						completion = { callSnippet = "Replace" },
					},
				},
			})

			vim.lsp.config("vtsls", {
				settings = {
					typescript = {
						updateImportsOnFileMove = { enabled = "always" },
						inlayHints = {
							parameterNames = { enabled = "literals" },
							variableTypes = { enabled = false },
							functionLikeReturnTypes = { enabled = true },
						},
					},
					-- vtsls reads this one for moved folders and .js files
					javascript = { updateImportsOnFileMove = { enabled = "always" } },
					vtsls = { autoUseWorkspaceTsdk = true }, -- the project's own typescript version
				},
			})

			vim.lsp.config("jsonls", {
				settings = {
					json = {
						schemas = require("schemastore").json.schemas(),
						validate = { enable = true },
					},
				},
			})

			-- CloudFormation / SAM short-form intrinsics, otherwise yamlls flags them as unknown tags
			local cfn_tags = {}
			for _, tag in ipairs({ "Ref", "Condition", "GetAZs", "ImportValue", "Base64" }) do
				table.insert(cfn_tags, "!" .. tag)
			end
			for _, tag in ipairs({
				"Sub",
				"GetAtt",
				"Join",
				"If",
				"Equals",
				"Select",
				"Split",
				"FindInMap",
				"Cidr",
				"And",
				"Or",
				"Not",
				"Transform",
			}) do
				table.insert(cfn_tags, "!" .. tag)
				table.insert(cfn_tags, "!" .. tag .. " sequence")
				table.insert(cfn_tags, "!" .. tag .. " mapping")
			end

			-- lspconfig also lists filetypes nvim never sets (c.doxygen, yaml.gitlab, ...),
			-- which :checkhealth vim.lsp reports as unknown
			vim.lsp.config("clangd", { filetypes = { "c", "cpp", "objc", "objcpp", "cuda" } })

			vim.lsp.config("yamlls", {
				filetypes = { "yaml" },
				settings = {
					yaml = {
						schemaStore = { enable = false, url = "" }, -- SchemaStore.nvim provides them
						schemas = require("schemastore").yaml.schemas(),
						customTags = cfn_tags,
						keyOrdering = false,
					},
				},
			})

			-- Keymaps for every attached server
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspKeymaps", { clear = true }),
				callback = function(args)
					local map = function(keys, func, desc)
						vim.keymap.set("n", keys, func, { buffer = args.buf, desc = "LSP: " .. desc })
					end

					-- open the definition with `open_cmd` (e.g. "tabedit", "rightbelow vsplit"); several results go to the quickfix list
					local function definition_in(open_cmd)
						return function()
							vim.lsp.buf.definition({
								on_list = function(opts)
									if #opts.items == 1 then
										local item = opts.items[1]
										vim.cmd(open_cmd .. " " .. vim.fn.fnameescape(item.filename))
										vim.api.nvim_win_set_cursor(0, { item.lnum, item.col - 1 })
										vim.cmd("normal! zz")
									else
										vim.fn.setqflist({}, " ", opts)
										vim.cmd("copen")
									end
								end,
							})
						end
					end

					map("gd", vim.lsp.buf.definition, "Goto definition")
					map("gD", definition_in("tabedit"), "Goto definition in new tab")
					map("gs", definition_in("rightbelow vsplit"), "Goto definition in right split")
					map("<leader>rn", vim.lsp.buf.rename, "Rename")
					map("<leader>ca", vim.lsp.buf.code_action, "Code action")

					-- eslint: apply all auto-fixes before saving (conform/prettier formats afterwards)
					local client = vim.lsp.get_client_by_id(args.data.client_id)
					if client and client.name == "eslint" then
						map("<leader>ce", "<cmd>LspEslintFixAll<cr>", "ESLint fix all")
						vim.api.nvim_create_autocmd("BufWritePre", {
							buffer = args.buf,
							group = vim.api.nvim_create_augroup("UserEslintFix" .. args.buf, { clear = true }),
							command = "silent! LspEslintFixAll",
						})
					end
				end,
			})

			vim.lsp.enable({
				"lua_ls",
				"pyright",
				"vtsls",
				"eslint",
				"jsonls",
				"yamlls",
				"rust_analyzer",
				"clangd",
				"graphql",
			})
		end,
	},
}
