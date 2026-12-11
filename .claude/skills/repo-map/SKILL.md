---
name: repo-map
description: Load the project map before exploring. Use when starting work in this repo (NvChad-based Neovim 0.13 config) or when you need to know where things live.
---

# Project map

NvChad v2.5 user config ("starter") for Neovim 0.13. Deployed by home-manager
(nix4nvchad, dotfiles `config/home-manager/programs/neovim/default.nix`) as a
copy in `~/.config/nvim`; developed here in a devenv sandbox.

## Layout

- `init.lua` — bootstraps lazy.nvim, imports NvChad + `lua/plugins`, loads base46 cache
- `lua/plugins/init.lua` — all plugin specs (single file)
- `lua/configs/` — one file per plugin's opts/setup (`lspconfig`, `conform`, `lint`,
  `treesitter`, `obsidian`, `markdown` = render-markdown, `cmp`, `noice`, `nvimtree`, ...)
- `lua/configs/lazy.lua` — lazy.nvim options (luarocks disabled)
- `lua/chadrc.lua` — NvChad/base46 options (theme `chadwal`, statusline, ui)
- `lua/options.lua`, `lua/mappings.lua`, `lua/autocmds.lua` — editor settings
- `lua/patch.lua` — in-memory source patches for plugin modules (`patch.module(plugin, mod, subs)`)
- `lua/wal.lua` — pywal integration: reads `~/.cache/wal`, watches it, live reload
- `lua/themes/chadwal.lua` — base46 theme from wal; onedark fallback
- `lazy-lock.json` — plugin pins (shipped to `~/.config/nvim` by home-manager)
- `devenv.nix` / `devenv.yaml` / `devenv.lock` — dev sandbox (prebuilt nvim 0.13.0)
- `stylua.toml` — formatting (tabs; not dot-prefixed so nix4nvchad copies it)

## Commands

- sandbox nvim: `devenv shell -- nvim` (config = this repo; data/state/cache in `.nvim/`, gitignored)
- update plugins: in the sandbox `:Lazy update`, then commit `lazy-lock.json`
- headless check: `devenv shell -- nvim --headless "+Lazy! sync" +qa`
- format: git hooks run on commit (stylua, nixfmt, rumdl fmt, prettier for yaml);
  whole repo: `devenv shell -- prek run --all-files`
- deploy: commit + push, bump `nvchad-starter` rev in dotfiles `flake.nix`, home-manager switch,
  then `:Lazy restore` once in the real nvim

## Conventions

- LSP: native `vim.lsp.config()` / `vim.lsp.enable()` (list in `configs/lspconfig.lua`)
- tools (LSPs, formatters, linters) come from the nix wrapper's PATH; mason.nvim is disabled
- never edit files inside plugin checkouts: lazy.nvim refuses to update dirty plugins;
  use `lua/patch.lua` (warns when a pattern stops matching) or a plugin option
- plugin keys go in lazy `keys` specs; per-plugin config lives in `lua/configs/<name>.lua`
- Lua style: tabs, double quotes, stylua
- never run nix builds that compile (laptop crashes): only substituted/prebuilt, dry-run first

## Where to look

- LSP servers, codelens end-of-line renderer, `<C-k>` signature: `lua/configs/lspconfig.lua`
- formatters: `lua/configs/conform.lua`; linters: `lua/configs/lint.lua`
- treesitter parsers (main branch, `ensure_installed`): `lua/configs/treesitter.lua`
- obsidian vault, templates, footer outlinks, fork replacements: `lua/configs/obsidian.lua`
- render-markdown quote patch: `lua/configs/markdown.lua`
- theme / highlights: `lua/chadrc.lua`, `lua/wal.lua`, wal templates in dotfiles `config/wal/templates`
- yank to wl-copy, markdown folding, filetype rules: `lua/autocmds.lua`
- migration notes 0.12 -> 0.13: `MIGRATION.md`
