require("nvchad.options")

-- tools come from the nix wrapper (home-manager), not mason: drop the
-- mason/bin PATH entry NvChad prepends so it can never shadow them
vim.env.PATH = vim.env.PATH:gsub(
	vim.pesc(vim.fn.stdpath("data") .. "/mason/bin") .. "[:;]?",
	""
)

-- o.cursorlineopt ='both' -- to enable cursorline!
local o = vim.o

o.spell = false -- using harper-ls
o.spellfile = vim.fn.expand("~/Documents/NeoVim/spell/en.utf-8.add")
o.relativenumber = true

-- Indenting
-- o.shiftwidth = 2
-- o.tabstop = 2
-- o.softtabstop = 2

o.swapfile = false
o.backup = false

o.foldcolumn = "0"
o.foldlevel = 99
o.foldlevelstart = 99
o.foldenable = true

-- o.colorcolumn = "88"
-- o.end_line = 10
-- o.id = 1
-- o.virt_text = { { "demo", "IncSearch" } }
-- o.virt_text_pos = "overlay"
-- o.virt_text_win_col = 20
