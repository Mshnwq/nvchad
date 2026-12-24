return {
	defaults = { lazy = true },
	install = { colorscheme = { "nvchad" } },
	-- no plugin here needs luarocks; disabling it also stops lazy.nvim from
	-- ever compiling Lua via hererocks on this machine
	rocks = { enabled = false },

	ui = {
		icons = {
			ft = "",
			lazy = "󰂠 ",
			loaded = "",
			not_loaded = "",
		},
	},

	performance = {
		rtp = {
			-- names of files in $VIMRUNTIME/plugin
			disabled_plugins = {
				"gzip",
				"matchit",
				"netrwPlugin",
				"rplugin",
				"tarPlugin",
				"tutor",
				"zip",
			},
		},
	},
}
