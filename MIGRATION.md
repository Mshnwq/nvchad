# Migration: Neovim 0.12 → 0.13

Done in December 2026. Commits `e277b12`, `234671c`, `5e17396`, `2a1d0c0`,
plus changes to the home-manager config in the dotfiles.

## Neovim binary

- **The official prebuilt 0.13.0 release** (`nvim-linux-x86_64.tar.gz`) is used
  both in `devenv.nix` and in home-manager (`neovim-bin` in
  `programs/neovim/default.nix`). It is downloaded and unpacked, never compiled.
- **Why not neovim-nightly-overlay:** its `packages.default` is never in the
  nix-community cache. The overlay's CI builds and caches `checks.<system>.neovim`,
  which is pinned to a separate, stale nixpkgs (`flake/dev/flake.lock`, April
  2026), so every user of the package compiles Neovim locally, including the
  Rust tree-sitter CLI. On this laptop that ran out of memory and crashed it.
  A `nixpkgs.follows` or an `overrideAttrs` patch also changes the hash, so it
  is never cached either.
- **The codelens source patch** (`M._Provider = Provider` added to
  `codelens.lua` in the nix build) is gone, see Codelens below.
- **The tarball links against the host glibc.** That's fine on Fedora; NixOS
  would need `autoPatchelfHook`.

## Development sandbox (new)

- `devenv shell -- nvim` runs 0.13.0 with this repo as its config.
- XDG data, state and cache go to `.nvim/` (gitignored). Git uses the real
  global config, so Neogit keeps your identity.
- `.gitignore` covers devenv state, `.nvim/` and `.rumdl_cache/`.

## Plugins

- **`lazy-lock.json`:** 32 plugins updated. Added: mini.ai, mini.surround,
  nvim-ufo, promise-async, obsidian.nvim, outline.nvim, render-markdown,
  vimtex. Removed: hover.nvim.

- **nvim-treesitter is on the `main` branch** (`master` is frozen):
  - `setup()` now only takes `install_dir`.
  - Parsers install with `require("nvim-treesitter").install(list, { max_jobs = 2 })`.
    The default of 100 parallel compiles is too heavy for this laptop.
  - Indent is set per buffer in a FileType autocmd
    (`indentexpr = v:lua.require'nvim-treesitter'.indentexpr()`).
  - `build` runs `update():wait()`, again capped at 2 jobs.

- **mason.nvim is disabled.** Tools come from the nix wrapper's `PATH`, and
  `options.lua` removes the `mason/bin` entry NvChad adds to `PATH`.

- **lazy.nvim's luarocks support is off** (`rocks.enabled = false`). No plugin
  needs it, and it could trigger a local build.

- **obsidian.nvim is back on upstream** `obsidian-nvim/obsidian.nvim` (v3.16.10).
  The `mshnwq` fork's changes, redone:

  | Fork change | Now |
  |---|---|
  | no `<CR>` smart action | `vim.g.obsidian_default_keymap = false`; `]o`/`[o` are re-mapped in `callbacks.enter_note` |
  | no obsidian-ls | runtime patch of `obsidian.autocmds` |
  | `{{outlinks}}` in the footer | runtime patch of `obsidian.footer` plus `M.outlinks` (unique non-embed `[[links]]` in the buffer) |
  | templates excluded from searches (ripgrep patch) | upstream default (`include_templates = false`) |

## Plugin patches without dirty checkouts

Before, `build` hooks edited files inside the render-markdown, obsidian.nvim and
nvim-web-devicons checkouts. lazy.nvim refuses to update a plugin with local
changes, so those three were stuck.

- **`lua/patch.lua` (new):** registers a `package.preload` hook that rewrites a
  module's source in memory and warns when a pattern no longer matches.
- **render-markdown:** the quote-callout patch moved to `patch.lua`.
- **devicons:** the `dataviewjs` and `base` icons use the plugin's
  `override_by_extension` option and `set_icon_by_filetype` instead.

## Neovim 0.13 API changes

- **Yank highlight:** `vim.hl.on_yank` is replaced by `vim.hl.hl_op()` in the
  TextYankPost autocmd.
- **Log location:** `stdpath("log")` is now `~/.local/state/nvim/logs/`. The
  old `~/.local/state/nvim/*.log` files are no longer written.
- **`Q`** now adds cursors (multicursor) instead of replaying the last macro.
- **Codelens:**
  - 0.13 rewrote codelens around a `Provider` class with `state.version`,
    `row_lenses.version` and `util.buf_versions`. The old override read
    `self.row_version`, which no longer exists.
  - There is no option to place lenses at the end of the line; stock 0.13
    draws a virtual line above.
  - `configs/lspconfig.lua` re-implements `Provider:on_win` against the 0.13
    internals, rendering `virt_text_pos = "eol"`.
  - It reaches the class through `vim.lsp._capability.all.codelens`, so no
    source patch is needed (`_Provider` is kept as a fallback).
  - It's a private API: check it after each Neovim upgrade.

## Theme (pywal)

- **`lua/wal.lua` (new)** reads `~/.cache/wal/base46-dark.lua` and
  `custom-nvchad.sh` in place, instead of copying the theme into base46's
  plugin directory and rewriting `lua/pywal.lua` (deleted).
- **It watches `~/.cache/wal`**, so open sessions reload when wal runs. Startup
  rebuilds the base46 cache if wal ran while nvim was closed.
- **The "chadwal not found" warning is fixed.** base46 requires both
  `base46.themes.<name>` and `themes.<name>`, so the fallback module always ran
  and warned. It now only falls back (to onedark) when wal output is missing.
- **`wal.sh` no longer has an `nvchad` step**, and `<leader>tw` reloads
  in-process.
- **The base46 cache is compiled on a fresh data dir** (`init.lua`), so first
  start no longer fails.

## Home-manager (dotfiles)

- `programs.nvchad.neovim = neovim-bin` (the prebuilt release, see above).
- **`lazy-lock` is passed through**
  (`builtins.readFile "${inputs.nvchad-starter}/lazy-lock.json"`). nix4nvchad
  always writes this option and it defaults to `""`, so the repo's plugin pins
  had never been applied.
- **nix4nvchad's module is imported directly** with a filtered `starterRepo`, so
  the devenv files, `.claude/` and Markdown files don't land in `~/.config/nvim`.
- **`.stylua.toml` is renamed to `stylua.toml`.** nix4nvchad copies `$src/*`,
  which skips dotfiles, so the extra `copyNvchadStyleToml` activation step can
  be deleted.
- **hadolint comes from unstable again** (it's cached); `pkgs-stable` was dropped.
- **The `neovim` overlay input in `flake.nix` is unused** and can be removed.
- After switching, run `:Lazy restore` once. It moves the installed plugins to
  the pinned commits and points obsidian.nvim's checkout at upstream.

## Fixes and cleanup in the Lua config

- **Spell:** markdown spell settings use `opt_local` (they leaked to every window).
- **Lazy keys:** nvim-notify and render-markdown keys are real lazy `keys`
  specs, and the vimtex key description is fixed.
- **nvim-lint:** `sh` and `bash` map to shellcheck (there is no `shell` filetype).
- **copilot:** the undefined `logger` in `configs/copilot.lua` is defined.
- **`GB`:** opens the URL with an argv list instead of a shell string.
- **Markdown folding** now applies to files opened from the command line.
- **Clipboard:** `wl-copy` runs async on yank and is skipped for the `_`
  register. Black-hole deletes no longer re-copy the clipboard.
- **Lazy loading:** Telescope and worktrees no longer load at startup.
- **LSP:** codelens is enabled once on attach, and signature-help settings are
  no longer re-registered on every attach.
- **`<leader>tl`** uses the built-in `g<Tab>`.
- **conform** logs at WARN instead of TRACE.
- **Deduplication:** window navigation, toggles, filetype rules, priority
  emojis and fold helpers are collapsed into loops and helpers, about 200
  fewer lines.

## Known leftovers

- No treesitter parsers for Dockerfile or Typst; add `dockerfile` and `typst`
  to `ensure_installed` if wanted.
- `luasnip.log` warns about NvChad's empty snippet paths. It's harmless and
  predates the migration.
