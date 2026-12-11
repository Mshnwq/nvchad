# CLAUDE.md

NvChad v2.5 config for Neovim 0.13. Load the `repo-map` skill
(`.claude/skills/repo-map/SKILL.md`) for layout, commands and where things
live; `README.md` covers usage and `MIGRATION.md` the 0.12 → 0.13 history.

## Hard rules

- **Never trigger a local Nix compile.** It runs this laptop out of memory and
  crashes it. Only use substituted or prebuilt packages. Dry-run first
  (`nix build --dry-run ...` or `devenv eval shell.drvPath` followed by
  `nix build --dry-run "<drv>^*"`). The output may list small text/wrapper
  derivations, never packages such as `neovim-unwrapped` or
  `tree-sitter-bundled`. Cap heavy commands with
  `systemd-run --user --scope -p MemoryMax=5G -p MemorySwapMax=0`.
- **Never read files in the Obsidian vault** (`~/Documents/Obsidian/Home`).
  Test obsidian.nvim against a throwaway vault, by setting
  `require("configs.obsidian").opts.workspaces[1].path` before loading the
  plugin.
- **Never edit files inside plugin checkouts**
  (`~/.local/share/nvim/lazy`, `.nvim/data/nvim/lazy`): lazy.nvim refuses to
  update a dirty plugin. Use a plugin option, or an in-memory patch through
  `require("patch").module(...)` in the plugin's `init` (see `lua/patch.lua`).
- **No Mason.** LSP servers, formatters and linters come from the home-manager
  wrapper (dotfiles `config/home-manager/programs/neovim/default.nix`,
  `programs.nvchad.extraPackages`).
- **Don't write to `~/.cache/wal` or other real user state from tests.** Point
  `PYWAL_CACHE_DIR` at a temp copy.

## Working here

- Run the sandbox Neovim with `devenv shell -- nvim`. Data, state and cache go
  to `.nvim/` (gitignored), never the real `~/.local/share/nvim`.
- Test headless in the sandbox:
  `devenv shell -- nvim --headless -c "luafile /tmp/test.lua"`. In the test,
  set `vim.g.ui_entered = true` and fire `User FilePost`, or LSP and gitsigns
  never load headless. Write results with `vim.fn.writefile`.
- Update plugins with `:Lazy update` in the sandbox, smoke-test, then commit
  `lazy-lock.json`.
- Formatting: git hooks (StyLua, nixfmt 80, rumdl fmt, Prettier for YAML) run
  on commit. Lua style is tabs, double quotes and call parentheses
  (`stylua.toml`).
- Use `${var}` in zsh commands: `$var:l` and similar are parsed as modifiers.

## Deploying

1. Commit and push.
2. Set `nvchad-starter.url = "github:Mshnwq/nvchad/<rev>"` in dotfiles
   `config/home-manager/flake.nix`.
3. Dry-run with
   `nix build --impure --dry-run --override-input nvchad-starter "git+file://$PWD?rev=<rev>" '.#homeConfigurations."mshnwq".activationPackage'`
   (needs `NIXPKGS_ALLOW_UNFREE=1`).
4. The user switches home-manager, then runs `:Lazy restore` if the plugin
   pins changed.

nix4nvchad copies this repo into `~/.config/nvim`, minus `devenv*`, `.claude/`
and `*.md`, and wraps a prebuilt Neovim 0.13.0 tarball (`neovim-bin`).
