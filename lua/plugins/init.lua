return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main", -- configs.treesitter uses the main-branch API
		lazy = false,
		build = function()
			-- same as :TSUpdate, but bounded (see configs/treesitter.lua)
			require("nvim-treesitter")
				.update(nil, { max_jobs = 2 })
				:wait(600000)
		end,
		config = function()
			require("configs.treesitter")
		end,
	},
	{
		"neovim/nvim-lspconfig",
		config = function()
			require("configs.lspconfig")
		end,
	},
	{
		"mfussenegger/nvim-lint",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			require("configs.lint")
		end,
	},
	{
		require("configs.conform"),
	},

	{
		-- LSPs/formatters/linters are provided by the home-manager nvchad
		-- wrapper (programs.nvchad.extraPackages), never by mason: disabled
		-- so NvChad can't put mason/bin ahead of the nix tools on PATH
		"mason-org/mason.nvim",
		enabled = false,
	},

	-- My Plugins --
	{
		"kevinhwang91/nvim-ufo",
		event = "VeryLazy",
		dependencies = {
			"kevinhwang91/promise-async",
		},
		config = function()
			require("ufo").setup({
				provider_selector = function(buf)
					if require("bigfile").is_big(buf) then
						return ""
					end
					return { "treesitter", "indent" }
				end,
			})
		end,
	},
	{
		"folke/todo-comments.nvim",
		event = "VeryLazy",
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = {
			signs = true, -- show icons in the signs column
			sign_priority = 8, -- sign priority
			-- keywords recognized as todo comments
			keywords = {
				FIX = {
					icon = " ", -- icon used for the sign, and in search results
					color = "error", -- can be a hex color, or a named color (see below)
					alt = { "FIXME", "BUG", "FIXIT", "ISSUE" }, -- a set of other keywords
					-- signs = false, -- configure signs for some keywords individually
				},
				TODO = { icon = " ", color = "info" },
				WARN = {
					icon = " ",
					color = "warning",
					alt = { "WARNING", "XXX" },
				},
				HACK = { icon = " ", color = "hint" },
				PERF = {
					icon = " ",
					color = "hint",
					alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" },
				},
				NOTE = { icon = " ", color = "hint", alt = { "INFO" } },
				TEST = {
					icon = "󰂓 ",
					color = "test",
					alt = { "TESTING", "PASSED", "FAILED" },
				},
			},
			colors = {
				error = { "TodoError" },
				warning = { "TodoWarn" },
				info = { "TodoInfo" },
				hint = { "TodoHint" },
				test = { "TodoTest" },
				default = { "TodoDefault" },
			},
		},
	},
	{
		"folke/ts-comments.nvim",
		event = "VeryLazy",
		opts = {
			lang = {
				terraform = { "# %s" },
				yuck = { "; %s" },
				ron = { "// %s" },
			},
		},
	},
	{
		"towolf/vim-helm",
		ft = "helm",
	},
	{
		"rachartier/tiny-code-action.nvim",
		dependencies = {
			{ "nvim-lua/plenary.nvim" },
			{ "nvim-telescope/telescope.nvim" },
		},
		lazy = true, -- loaded by <leader>da (configs/lspconfig.lua)
		config = function()
			require("tiny-code-action").setup()
		end,
	},

	-- Nice UI additions
	{
		require("configs.nvimtree"),
	},
	{
		require("configs.neominimap"),
	},
	{
		"rcarriga/nvim-notify",
		keys = {
			{
				"<leader>nn",
				function()
					require("notify").dismiss()
				end,
				desc = "Dismiss notifications",
			},
		},
		config = function()
			require("notify").setup({
				background_colour = "#000000",
			})
		end,
	},
	{
		"folke/noice.nvim",
		event = "VeryLazy", -- was the largest cost before the first screen
		dependencies = {
			"MunifTanjim/nui.nvim",
			"rcarriga/nvim-notify",
		},
		config = function()
			return require("configs.noice")
		end,
	},

	-- git helpers
	{
		"NeogitOrg/neogit",
		-- also keeps telescope and diffview out of startup
		cmd = {
			"Neogit",
			"NeogitCommit",
			"NeogitLogCurrent",
			"NeogitResetState",
		},
		dependencies = {
			"nvim-lua/plenary.nvim", -- required
			"sindrets/diffview.nvim", -- optional - Diff integration
			"nvim-telescope/telescope.nvim", -- optional
		},
		config = function()
			require("neogit").setup()
		end,
	},
	{
		"Juksuu/worktrees.nvim",
		-- <leader>gws loads it through its telescope extension
		cmd = {
			"GitWorktreeCreate",
			"GitWorktreeCreateExisting",
			"GitWorktreeRemove",
			"GitWorktreeSwitch",
		},
		config = function()
			require("worktrees").setup()
		end,
	},

	{
		"hrsh7th/nvim-cmp",
		event = "InsertEnter",
		opts = function()
			return require("configs.cmp")
		end,
	},
	{
		"L3MON4D3/LuaSnip",
		version = "v2.*",
		build = "make install_jsregexp",
		init = function()
			-- picked up by nvchad.configs.luasnip (lazy-loaded per filetype)
			vim.g.lua_snippets_path = vim.fn.expand("~/Documents/NeoVim/snip/")
		end,
	},

	{
		"lervag/vimtex",
		lazy = false,
		keys = {
			{ "<leader>ml", "<Cmd>VimtexCompile<CR>", desc = "Toggle Latex" },
		},
		init = function()
			vim.g.vimtex_view_method = "zathura"
			vim.g.vimtex_compiler_method = "latexmk"
			-- vim.g.vimtex_compiler_latexmk = {
			-- 	options = {
			-- 		"-xelatex",
			-- 		"-verbose",
			-- 		"-file-line-error",
			-- 		"-synctex=1",
			-- 		"-interaction=nonstopmode",
			-- 	},
			-- }
			vim.g.vimtex_compiler_latexmk_engines = {
				-- _ = "-xelatex",
				_ = "-lualatex",
			}
		end,
	},
	{
		"nvim-tree/nvim-web-devicons",
		-- custom icons through the public API (merged with NvChad's opts)
		-- instead of patching plugin files in `build`, which left the repo
		-- dirty and broke `git checkout` on plugin updates
		opts = {
			override_by_extension = {
				dataviewjs = {
					icon = "",
					color = "#CBCB41",
					cterm_color = "185",
					name = "DV",
				},
				base = {
					icon = "",
					color = "#CBCB41",
					cterm_color = "185",
					name = "Base",
				},
			},
		},
		config = function(_, opts)
			local devicons = require("nvim-web-devicons")
			devicons.setup(opts)
			devicons.set_icon_by_filetype({
				dataviewjs = "dataviewjs",
				base = "base",
			})
		end,
	},

	{
		"obsidian-nvim/obsidian.nvim", -- fork changes live in configs/obsidian.lua
		-- event = nvim-obsidian-script enables it
		version = "*", --latest
		init = require("configs.obsidian").init,
		keys = require("configs.obsidian").keys,
		opts = require("configs.obsidian").opts,
	},
	{
		"MeanderingProgrammer/render-markdown.nvim",
		-- event = nvim-obsidian-script enables it
		-- apply quote callout patch
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
			"nvim-tree/nvim-web-devicons",
		},
		init = require("configs.markdown").init,
		keys = require("configs.markdown").keys,
		opts = require("configs.markdown").opts,
	},
	{
		"hedyhli/outline.nvim",
		lazy = true,
		cmd = { "Outline", "OutlineOpen" },
		keys = {
			{ "<leader>mo", "<cmd>Outline<CR>", desc = "Toggle outline" },
		},
		opts = {
			width = 10,
			preview_window = {
				auto_preview = true,
			},
		},
	},
	{
		"nvim-mini/mini.ai",
		version = "*", --stable
		event = "VeryLazy",
		config = function()
			require("mini.ai").setup()
		end,
	},
	{
		"nvim-mini/mini.surround",
		version = "*", --stable
		event = "VeryLazy",
		opts = {
			silent = true,
			mappings = {
				replace = "ss",
			},
		},
		config = function(_, opts)
			require("mini.surround").setup(opts)
			vim.keymap.set("n", "s", "<Nop>")
		end,
	},
}
