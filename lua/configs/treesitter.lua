-- lua/configs/treesitter.lua
local ensure_installed = {
	"bash",
	"lua",
	"luadoc",
	"markdown",
	"markdown_inline",
	"typescript",
	"javascript",
	"printf",
	"python",
	"toml",
	"rust",
	"xml",
	"dart",
	"terraform",
	"vim",
	"vimdoc",
	"yaml",
	"yuck",
	"nginx",
	"make",
	"json",
	"helm",
	"groovy",
	"go",
	"gomod",
	"gosum",
	"gotmpl",
	"gowork",
	"gitignore",
	"bicep",
	"awk",
	"ron",
	"svelte",
	"nix",
}

-- nvim-treesitter `main` branch: setup() only takes install_dir; the old
-- `highlight`/`indent` module options are gone. Highlighting is started by
-- NvChad (nvchad.autocmds: FileType -> vim.treesitter.start); indent is ours.
require("nvim-treesitter").setup()
-- install() reloads the whole parser list even when nothing is missing, so
-- only call it when needed. Async. max_jobs: the default (100) compiles every
-- parser at once, which can exhaust RAM on a fresh install.
local installed = require("nvim-treesitter").get_installed("parsers")
local missing = vim.tbl_filter(function(lang)
	return not vim.list_contains(installed, lang)
end, ensure_installed)
if #missing > 0 then
	require("nvim-treesitter").install(missing, { max_jobs = 2 })
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("treesitter_indent", { clear = true }),
	callback = function(args)
		if require("bigfile").is_big(args.buf) then
			return
		end
		local ok, parser =
			pcall(vim.treesitter.get_parser, args.buf, nil, { error = false })
		if ok and parser then
			vim.bo[args.buf].indentexpr =
				"v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})

vim.treesitter.language.register("gotmpl", "mustache")
vim.treesitter.language.register("javascript", "dataviewjs")
vim.treesitter.language.register("yaml", "base")
