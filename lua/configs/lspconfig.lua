-- lua/configs/lspconfig.lua
local nvlsp = require("nvchad.configs.lspconfig")
local map = vim.keymap.set
local nomap = vim.keymap.del

local custom_on_attach = function(_, bufnr)
	local function opts(desc)
		return { buffer = bufnr, desc = "LSP " .. desc }
	end
	-- drop nvim's gr* defaults in favour of the g* set below
	for _, lhs in ipairs({ "gri", "grt", "grr", "grn", "gra" }) do
		pcall(nomap, "n", lhs)
	end
	-- gD and gd come from NvChad's own LspAttach
	map("n", "gi", vim.lsp.buf.implementation, opts("Go to implementation"))
	map("n", "gt", vim.lsp.buf.type_definition, opts("Go to type definition"))
	map("n", "gr", vim.lsp.buf.references, opts("Show references"))
	map("n", "gn", vim.lsp.buf.rename, opts("Rename"))
	map("n", "gh", vim.lsp.buf.hover, opts("Show hover"))
	map("n", "<leader>da", function()
		require("tiny-code-action").code_action()
	end, opts("Code action"))

	-- Toggle signature help. Options go straight to signature_help(): since
	-- 0.11 it no longer routes through vim.lsp.handlers, so the old
	-- per-attach vim.lsp.config("*", { handlers = ... }) override was a no-op.
	map({ "n", "i" }, "<C-k>", function()
		-- vim.lsp.util tracks the buffer's open LSP float in this variable
		local win = vim.b.lsp_floating_preview
		if win and vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
			return
		end
		vim.lsp.buf.signature_help({
			border = "single",
			max_height = 7,
			focusable = false,
			silent = true,
		})
	end, opts("Toggle signature help"))
end

-- Override for all. This file loads when a file is already open, and
-- vim.lsp.enable() then starts matching servers at once: every config() call
-- must come before the enable() that uses it. defaults() enables lua_ls.
vim.lsp.config("*", {
	capabilities = nvlsp.capabilities,
	on_init = nvlsp.on_init,
	on_attach = custom_on_attach,
})
nvlsp.defaults()

-- list of all servers, enabled at the end of this file.
-- https://github.com/neovim/nvim-lspconfig/tree/master/lsp
local enabled_servers = {
	"bashls",
	"nil_ls",
	"pyright",
	-- "gopls",
	-- WebDev
	"svelte",
	"ts_ls",
	"nginx_language_server",
	-- DevOps
	"helm_ls",
	"terraformls",
	"yamlls",
	"gitlab_ci_ls",
	"docker_compose_language_service",
	"dockerls",
	-- Markdown
	"markdown_oxide",
	"harper_ls",
}

vim.lsp.config("yamlls", {
	filetypes = { "yaml" },
	settings = {
		yaml = {
			schemaStore = {
				enable = true,
				url = "https://www.schemastore.org/api/json/catalog.json",
			},
			schemas = {
				-- use this if you want to match all '*.yaml' files
				-- [require('kubernetes').yamlls_schema()] = { "*manifest.yaml", "*/manifests/*.yaml" },
				-- ArgoCD ApplicationSet CRD
				-- ["https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/crds/applicationset-crd.yaml"] = "*/argo/*.yaml",
				-- ArgoCD Application CRD
				["https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/crds/application-crd.yaml"] = "*/argo/*.yaml",
				-- -- Kubernetes strict schemas
				-- ["https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/v1.29.3-standalone-strict/all.json"] = "",
			},
			validate = true,
			completion = true,
			hover = true,
			format = {
				enable = true,
				bracketSpacing = true,
				printWidth = 80,
				proseWrap = "preserve",
				singleQuote = true,
			},
			customTags = {
				"!Ref",
				"!Sub sequence",
				"!Sub mapping",
				"!GetAtt",
			},
			disableAdditionalProperties = false,
			maxItemsComputed = 5000,
		},
		redhat = {
			telemetry = {
				enabled = false,
			},
		},
	},
})

-- Handeled from vim-helm plugin
vim.lsp.config("helm_ls", {
	filetypes = { "helm", "yaml.helm-values", "mustache" },
})

-- https://oxide.md/README#Neovim
vim.lsp.config("markdown_oxide", {
	filetypes = { "markdown" },
	cmd = { "markdown-oxide" },
	capabilities = vim.tbl_deep_extend("force", nvlsp.capabilities, {
		workspace = {
			didChangeWatchedFiles = {
				dynamicRegistration = true,
			},
		},
		textDocument = {
			codeLens = {
				dynamicRegistration = true,
			},
		},
	}),
	on_attach = function(client, bufnr)
		custom_on_attach(client, bufnr)
		for _, cmd in ipairs({ "today", "tomorrow", "yesterday" }) do
			vim.api.nvim_buf_create_user_command(
				bufnr,
				cmd:gsub("^%l", string.upper),
				function()
					client:exec_cmd({
						title = ("Markdown-Oxide-%s"):format(cmd),
						command = "jump",
						arguments = { cmd },
					}, { bufnr = bufnr })
				end,
				{ desc = ("Open %s daily note"):format(cmd) }
			)
		end
	end,
})
-- enable codelens once per buffer when markdown_oxide attaches
-- (was re-enabled on every TextChanged/InsertLeave/CursorHold/BufEnter)
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup(
		"markdown_oxide_codelens",
		{ clear = true }
	),
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if client and client.name == "markdown_oxide" then
			vim.lsp.codelens.enable(true, { bufnr = args.buf })
		end
	end,
})

-- Code lens at end of line (0.13 draws a virtual line above, with no option
-- to change that). The Provider class is reachable via the capability
-- registry since 0.13, so no runtime patch is needed; `_Provider` is the
-- fallback for older runtimes patched to export it. Both are private APIs:
-- this mirrors 0.13's Provider:on_win and only swaps the rendering.
require("vim.lsp.codelens") -- registers the class
local Provider = vim.tbl_get(vim.lsp, "_capability", "all", "codelens")
	or vim.lsp.codelens._Provider
if Provider and Provider.name == "codelens" then
	local api = vim.api
	local buf_versions = require("vim.lsp.util").buf_versions
	function Provider:on_win(toprow, botrow)
		local bufnr = self.bufnr
		for row = toprow, botrow do
			for client_id, state in pairs(self.client_state) do
				if state.version == buf_versions[bufnr] then
					local row_lenses = state.row_lenses[row]
					if not row_lenses then
						api.nvim_buf_clear_namespace(
							bufnr,
							state.namespace,
							row,
							row + 1
						)
					elseif row_lenses.version ~= state.version then
						row_lenses.version = state.version
						table.sort(row_lenses.lenses, function(x, y)
							return x.range.start.character
								< y.range.start.character
						end)
						local client = vim.lsp.get_client_by_id(client_id)
						local titles, unresolved = {}, false
						for _, lens in ipairs(row_lenses.lenses) do
							if lens.command then
								titles[#titles + 1] = lens.command.title
							else
								unresolved = true
								if client then
									self:resolve(client, lens) -- redraws the row when done
								end
							end
						end
						-- keep the previous text while lenses resolve (no flicker)
						local had_extmark = #api.nvim_buf_get_extmarks(
							bufnr,
							state.namespace,
							{ row, 0 },
							{ row, -1 },
							{}
						) > 0
						if not unresolved or not had_extmark then
							api.nvim_buf_clear_namespace(
								bufnr,
								state.namespace,
								row,
								row + 1
							)
							if #titles > 0 then
								api.nvim_buf_set_extmark(
									bufnr,
									state.namespace,
									row,
									0,
									{
										virt_text = {
											{
												"  "
													.. table.concat(
														titles,
														" | "
													),
												"LspCodeLens",
											},
										},
										virt_text_pos = "eol",
										hl_mode = "combine",
									}
								)
							end
						end
					end
				end
			end
		end
		-- clear extmarks beyond the bottom of the buffer
		if botrow == api.nvim_buf_line_count(bufnr) - 1 then
			for _, state in pairs(self.client_state) do
				api.nvim_buf_clear_namespace(
					bufnr,
					state.namespace,
					botrow + 1,
					-1
				)
			end
		end
	end
end

vim.lsp.config("harper_ls", {
	filetypes = { "markdown" },
	root_markers = { ".obsidian" },
	workspace_required = true, -- vault only, not every Markdown file
	-- quitting while harper-ls is still starting left it running (170 MB each):
	-- kill it if it has not stopped after this many ms
	exit_timeout = 200,
	settings = {
		["harper-ls"] = {
			userDictPath = "~/Documents/NeoVim/spell/en.utf-8.add",
			-- https://writewithharper.com/docs/rules
			linters = {
				-- https://github.com/Automattic/harper/issues/1573#issuecomment-3777776431
				ToDoHyphen = false,
			},
			codeActions = {
				ForceStable = false,
			},
			markdown = {
				-- [ignores this part]()
				IgnoreLinkTitle = true,
			},
			isolateEnglish = true,
		},
	},
})

vim.lsp.enable(enabled_servers)

vim.api.nvim_create_autocmd("FileType", {
	pattern = "markdown",
	callback = function()
		vim.keymap.set("n", "zG", function()
			vim.lsp.buf.code_action({
				filter = function(action)
					return action.title:lower():find("to the user dictionary")
						~= nil
				end,
				apply = true,
			})
		end, { buffer = true, desc = "Harper: add word to user dictionary" })
		vim.keymap.set("n", "zw", function()
			vim.lsp.buf.code_action({
				filter = function(action)
					return action.title:lower():find("ignore") ~= nil
				end,
				apply = true,
			})
		end, { buffer = true, desc = "Harper: Ignore" })
	end,
})
