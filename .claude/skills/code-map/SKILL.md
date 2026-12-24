---
name: code-map
description: Load the project map before exploring. Use when starting work in this repo (NvChad-based Neovim 0.13 config) or when you need to know where things live, how it loads, or how to run it.
---

# Code map

NvChad v2.5 user config for Neovim 0.13. Developed here in a devenv sandbox,
deployed by home-manager (nix4nvchad) as a copy in `~/.config/nvim`.
Hard rules are in `CLAUDE.md`; read those first.

## Layout

- `init.lua`: bootstraps lazy.nvim, imports NvChad and `lua/plugins`, loads the
  base46 cache, then options, autocmds and (scheduled) mappings
- `lua/plugins/init.lua`: every plugin spec, in one file
- `lua/configs/<name>.lua`: per-plugin config. `conform`, `nvimtree` and
  `neominimap` return whole specs; the others are opts or setup code
- `lua/configs/lazy.lua`: lazy.nvim options (lazy by default, luarocks off)
- `lua/chadrc.lua`: NvChad/base46 options, statusline and tabufline modules
- `lua/options.lua`, `lua/mappings.lua`, `lua/autocmds.lua`: editor settings
- `lua/patch.lua`: in-memory patches for plugin modules
- `lua/bigfile.lua`: line limits above which costly features turn off
- `lua/wal.lua`, `lua/themes/chadwal.lua`: pywal theme (onedark fallback)
- `lazy-lock.json`: plugin pins, shipped with the config
- `devenv.nix`, `devenv.yaml`, `devenv.lock`: sandbox and git hooks
- `README.md` usage, `MIGRATION.md` 0.12 to 0.13 history, `ANALYSIS.md`
  performance report, `PLAN.md` the owner's plan

## Load order

1. `init.lua`: lazy.nvim starts the `lazy = false` plugins
2. `wal.sync_cache()` rebuilds the base46 cache if wal ran since the last build
3. `options`, `autocmds`; `mappings` one tick later
4. `User FilePost` (NvChad: UI is up and a file is open): lspconfig, gitsigns,
   indent-blankline. NvChad then fires `FileType` a second time
5. `VeryLazy`: noice, ufo, todo-comments, ts-comments, mini.ai, mini.surround
6. `InsertEnter`: nvim-cmp, LuaSnip, autopairs
7. On a command, key or `require()`: neogit, worktrees, neominimap, telescope,
   nvim-tree, conform, tiny-code-action

NvChad's own specs are in `.nvim/data/nvim/lazy/NvChad/lua/nvchad/plugins/`, and
its statusline, tabufline, cmp and colorify code is in the `ui` plugin.

## Commands

- sandbox nvim: `devenv shell -- nvim` (data, state and cache in `.nvim/`)
- headless test: `devenv shell -- nvim --headless -c "luafile <test.lua>"`; set
  `vim.g.ui_entered = true` and fire `User FilePost` first
- update plugins: `:Lazy update` in the sandbox, then commit `lazy-lock.json`
- format everything: `devenv shell -- prek run --all-files`
- deploy: see "Deploying" in `CLAUDE.md`

## Conventions

- Lua: tabs, double quotes, call parentheses (`stylua.toml`)
- LSP through native `vim.lsp.config()` / `vim.lsp.enable()`; every `config()`
  must come before the `enable()`, which starts servers at once
- LSPs, formatters and linters come from the nix wrapper's `PATH`, never Mason
- plugin keys go in lazy `keys` specs; general maps in `lua/mappings.lua`
- never edit plugin checkouts: use an option or `require("patch").module(...)`

## Where to look

- LSP servers, `on_attach` maps, end-of-line codelens: `configs/lspconfig.lua`
- formatters: `configs/conform.lua`; linters: `configs/lint.lua`
- parsers and tree-sitter indent: `configs/treesitter.lua`
- completion sources and keys: `configs/cmp.lua`
- vault, templates, footer, embeds: `configs/obsidian.lua`
- Markdown rendering: `configs/markdown.lua`; folds and spelling: `autocmds.lua`
- clipboard (`wl-copy`), filetype rules, user commands: `autocmds.lua`
- terminals, fold levels, task helpers: `mappings.lua`
