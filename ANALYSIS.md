# Performance analysis

State of the config at `6327be0`, measured 2026-12-23. Nothing in the config was
changed. The startup changes (items 1-7) and the large-file guard were tried on
scratch copies. All other fixes are proposals and have not been run.

## Status

The fixes are on branch `perf/startup-and-cleanup`. This report describes the
config before them, and its line numbers refer to `6327be0`.

| Case, median ms | First screen | Settled |
|---|---|---|
| no file | 58 -> 29 | 126 -> 78 |
| Lua, 319 lines | 78 -> 53 | 230 -> 196 |
| Markdown, 90 lines | 115 -> 72 | 414 -> 366 |

In the 20,000-line Lua file, the longest freeze on open went from 362 to 41 ms,
the first `o` from 449 to 59 ms, and typing from 32 to 10 ms per key.
The limits are now 3,000 lines for folds, indent and buffer words, and 5,000
for highlighting (`lua/bigfile.lua`).

Found while fixing, and not in the report below:

- The first LSP server started before its overrides were set. Lua buffers had
  no `gi`, `gt`, `gh`, `gr`, `gn`, `<leader>da` or `<C-k>`, and `yamlls` ignored
  its settings when a YAML file was opened directly.
- mini.nvim was never used: render-markdown already took its icons from
  nvim-web-devicons.

Not changed: vimtex (its README advises against lazy loading), mini.surround (no
measurable gain), loading nvim-cmp on idle, and the launcher in the dotfiles.

## Summary

- With no file, the first screen appears in 53 ms and the editor settles at
  112 ms. A small Lua file settles at 209 ms and a small Markdown file at 395 ms.
- Loading a few plugins later cuts the first screen by 34-59% and the settle
  time by 20-53%. Most of that comes from two spec changes: noice and neogit.
- The installed `nvim` launcher adds about 31 ms before Neovim starts. That is
  outside this repo, and as large as any single fix in it.
- Large files have real freezes: about 0.4 s on opening a 20,000-line Lua file
  and again on the first `o`. A size guard nearly removes both.
- Three things are broken or wasted whatever the speed: Lua linting does
  nothing, every yank runs `wl-copy` twice, and `harper-ls` can outlive nvim.

## Startup benchmarks

Medians in ms. "First screen" is `UIEnter`; "settled" is when the `VeryLazy`
work has finished, so typing no longer competes with loading.

| Case | First screen | Settled | First screen, fixed | Settled, fixed |
|---|---|---|---|---|
| `nvim --clean` | 6 | - | - | - |
| no file | 53 | 112 | 22 | 53 |
| Lua, 319 lines | 72 | 209 | 44 | 160 |
| Markdown, 90 lines | 99 | 395 | 66 | 316 |

"Fixed" is items 1-7 below together, including vimtex (about 5 ms), which I
advise against. Modules loaded for the Lua file drop from
409 to 310, and plugins from 26 to 18.

The CPU governor matters as much as the config. On `powersave` with an idle
clock, the same no-file start took about 115 ms instead of 53 ms. Compare
numbers only within one run.

### Effect of each change alone

Lua file, 14 runs each. The unchanged config: first screen 71 ms, settled 215 ms.

| # | Change | First screen | Settled |
|---|---|---|---|
| 1 | noice on `VeryLazy` | **-22** | -18 |
| 2 | neogit and worktrees on `cmd` | +4 (noise) | **-28** |
| 3 | statusline stops loading nvim-lint | -2 | -11 |
| 4 | only call the parser installer when one is missing | +2 (noise) | -7 |
| 5 | vimtex on `ft` | +1 (noise) | -5 |
| 6 | neominimap on `cmd` | +2 (noise) | -1 (noise) |
| 7 | mini.surround on `keys`, tiny-code-action on demand | not separable | about 0 |

Items 3-7 are close to the run-to-run spread of about 10 ms.

## Startup: what to change

1. **noice** (`plugins/init.lua:154`). `lazy = false, -- NO NEED to Lazy load` is
   the largest cost before the first screen. Its README recommends
   `event = "VeryLazy"`. Trade-off: an error raised before noice loads shows
   Neovim's plain "Press ENTER" prompt. I hit this when a linter was missing.
2. **neogit, worktrees** (`plugins/init.lua:167,179`). Loading neogit at
   `VeryLazy` also pulls in telescope and diffview on every start. Both plugins
   are only reached through commands, so `cmd = {...}` is enough.
3. **nvim-lint in the statusline** (`chadrc.lua:105`). `require("lint")` on the
   first redraw defeats its `BufReadPre` trigger. Use `package.loaded["lint"]`.
4. **Parser installer** (`configs/treesitter.lua:45`). `install()` reloads the
   parser list on every start, even with everything installed. Check for missing
   `.so` files first.
5. **vimtex** (`plugins/init.lua:204`). It spends about 5 ms looking for
   `snacks.picker`, which is not installed. Its README says not to lazy-load it,
   because inverse search needs it. **I would leave this one alone.**
6. **neominimap** (`configs/neominimap.lua:5`). `auto_enable = false`, so `cmd`
   and the existing key are enough. This is tidiness, not speed.
7. **tiny-code-action** (`plugins/init.lua:121`). `LspAttach` loads telescope
   for a feature that `<leader>da` already requires on demand.

### The launcher (dotfiles, not this repo)

`nvim --version` takes 36 ms through the home-manager wrapper and 5 ms with the
bare binary. The wrapper is a bash script that rewrites `PATH` 190 times, five
lines per tool package, and with a short `PATH` it takes only 12 ms. Joining
`programs.nvchad.extraPackages` into one directory (`buildEnv` or `symlinkJoin`)
would leave one entry to add. This time comes on top of every figure above.

## After startup

Freezes are the longest single block of the main thread.

| Action | Lua, 319 lines | Markdown, 90 lines | Lua, 20,000 lines | Markdown, 6,300 lines |
|---|---|---|---|---|
| open | 25-35 ms | 120-131 ms | 338-420 ms | 82-92 ms |
| first insert (`o`) | 90-96 ms | 60-88 ms | 400-463 ms | 84-167 ms |
| 33 typed keys, total blocked | 0-19 ms | 135-246 ms | 535-1005 ms | 614-909 ms |
| leave insert | 3 ms | 17-35 ms | 20-26 ms | 216-401 ms |

- **Opening large files:** nvim-ufo computes tree-sitter folds for the whole
  buffer (378 of 803 profile samples).
- **First `o` in large files:** the tree-sitter `indentexpr`
  (`configs/treesitter.lua:53`) accounts for 398 of 471 samples.
- **Guard at 5,000 lines** for ufo, `indentexpr` and cmp-buffer: opening drops to
  28-47 ms and the first `o` to about 55 ms in the Lua file. Typing did **not**
  clearly improve, and neither did the large Markdown file.
- **Typing in large files:** mostly incremental tree-sitter parsing, then
  cmp-buffer (Lua), matchparen's tree-sitter checks, todo-comments and the
  statusline (Markdown). Fixing it means turning highlighting off above a size.
- **First insert, any file:** loading nvim-cmp, LuaSnip and the snippets takes
  about 117 ms once per session. Loading them on idle
  should hide it.
- **Highlight queries** compile once per language per session: TypeScript about
  300 ms, bash 110-155 ms, Python 65-90 ms, YAML 25-35 ms. A Markdown note with
  an `sh` block pays the bash cost. This is upstream; the config can't fix it.

## Broken or wasted work

1. **Lua linting does nothing** (`configs/lint.lua:34`). Replacing `args` drops
   the default `--formatter plain --codes --ranges -`. Luacheck then prints its
   usage text and exits 4, about 60 ms per run. Prepend the globals instead of
   replacing the list.
2. **Each yank runs `wl-copy` twice** (`autocmds.lua:18-25`). NvChad sets
   `clipboard=unnamedplus`, so Neovim already copies. 40 test yanks produced 80
   calls. Remove the `vim.system` call and keep the highlight.
3. **`harper-ls` survives quick exits.** 11 of 13 Markdown sessions closed
   about 0.3 s after opening left a process behind, each showing 171 MB. Check
   for strays with `pgrep -P 1 harper-ls`.
4. **`harper-ls` runs on all Markdown** (`configs/lspconfig.lua:276`). It attached
   to a file with no `.obsidian` root. If vault-only is the intent, add
   `workspace_required = true`.
5. **The Helm linter can't work** (`configs/lint.lua:41-73`, from reading).
   nvim-lint has no `args_fn` option, `finddir` looks for a directory but
   `Chart.yaml` is a file, and `helm` is not in the wrapper's `PATH`.
6. **Linters run on every `BufEnter`** (`configs/lint.lua:4`). For any YAML file
   that starts `kube-linter` with all checks: 0.6-1.0 s of background work.
   It reads the file from disk, so the `InsertLeave` run checks old text. Lint
   on read and write, and limit kube-linter to Kubernetes files.

## Redundancy

- **Markdown folds are set twice.** `autocmds.lua:200` sets a `foldexpr`, then ufo
  switches the window to `manual`. The expression runs and is thrown away.
  Exclude Markdown from ufo, or delete the expression.
- **LSP maps are set twice.** NvChad's `defaults()` and `custom_on_attach`
  (`configs/lspconfig.lua:2,7`) both map `gD` and `gd` on attach.
- **conform loads on first save for nothing** (`configs/conform.lua:4`).
  `format_on_save` is commented out and `<leader>mp` requires it on demand.
- **20 of 27 `disabled_plugins` names match no file** in 0.13's `plugin/` folder
  (`configs/lazy.lua:19`). Only `gzip`, `matchit`, `netrwPlugin`, `rplugin`,
  `tarPlugin`, `tutor` and `zip` do anything.
- **mini.nvim is installed only for render-markdown's icons**
  (`plugins/init.lua:271`), next to separate mini.ai and mini.surround
  checkouts. nvim-web-devicons, already installed, also works; icons may differ.
- **Small:** `wal.hl()` reads and parses its file twice (`chadrc.lua:13-14`),
  `trace.server = "verbose"` is left on for yamlls (`configs/lspconfig.lua:110`),
  and `lsp_fallback` is conform's old option name (`mappings.lua:56`).

## Checked and fine

- **Vault size doesn't affect startup.** The globs in `configs/obsidian.lua` took
  0.1-0.2 ms with 5,000 synthetic notes.
- **Theme rebuild after wal runs** costs 43-140 ms, once.
- **`FileType` fires twice** on the first file (NvChad). The repeat costs under
  1 ms in `treesitter.start`.

## Proposed order

1. Fix luacheck and the double `wl-copy`. Small and safe.
2. noice on `VeryLazy`; neogit and worktrees on `cmd`. Most of the speed gain.
3. Statusline lint check, parser check, neominimap, tiny-code-action, conform.
4. Large-file guard for ufo, `indentexpr` and cmp-buffer.
5. Lint triggers and kube-linter scope.
6. In the dotfiles: join the tool packages so the launcher adds one `PATH` entry.
7. Clean-up: dead `disabled_plugins`, mini.nvim, duplicate maps, Helm linter.

Decisions for you: should Markdown folds come from ufo or from your `foldexpr`?
Should `harper-ls` run only in the vault? Above what size may highlighting be
switched off?

## Method and limits

- The sandbox's prebuilt Neovim 0.13.0 and the pinned plugins, in a 160x50
  pseudo-terminal, on an i7-10510U.
- `PATH` came from the installed wrapper, so real linters and LSP servers ran.
- `$HOME`, state, cache and wal files were scratch copies. The vault was
  synthetic; the real one was not opened.
- Startup: 12 or 14 runs per case after one discarded run, random order, CPU
  warmed before each. Times start when Neovim runs its first `--cmd`, so they
  leave out process launch and the wrapper script, which was timed separately
  over 15 runs.
- Interactive figures come from 2-5 runs per file and are ranges, not medians.
  The nvim-cmp figure is a single run.
- In the "fixed" copy, the commands still existed, and neominimap, mini.surround
  and tiny-code-action loaded. The Neogit window was not confirmed to open.
- Not measured: LSP response times, Telescope, nvim-tree, obsidian.nvim, copilot.
