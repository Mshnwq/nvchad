# CLAUDE.md

NvChad v2.5 config for Neovim 0.13. Load the `code-map` skill
(`.claude/skills/code-map/SKILL.md`) for layout, commands and where things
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

<!-- agenttrail -->
## agenttrail plan convention

Maintain PLAN.md as the living plan. It is read by the project OWNER, not by you — write it for them.

- nodes are COMPONENTS of the system being built (`## Plain-language name {#id}`), not phases or sprints; keep the map at 5-9 components regardless of repo size — grow tasks, not cards, and split a component only when one agent could no longer own it for a session
- naming rule: titles are verb-led, plain-language, and CONCRETE — the owner can tell when it is done ("Read alerts out loud", "Watch the repo"). Never engineer-speak ("fs watcher + activity signal") and never vague vibes ("Decide what matters"); put the engineer phrasing on a `tech:` line under the heading
- tasks inside a component: `- [ ] Plain outcome {#id}`, optional indented `tech:` line beneath; mark a task `[~]` BEFORE you start it and save PLAN.md immediately — this drives the live in-progress view; flip it to `[x]` the moment it completes, `[!]` if stuck (clear once unblocked). Never batch plan updates for the end of the session
- when you mark a task `[~]`, add an indented `by: <your name>` line under it (claude, codex, cursor, …) and leave it there when done — it is the record of who did what
- edges under a component heading: `needs: [id, id]` = must come after those components; `links: [id, id]` = interconnected with / talks to
- `files: [src/audio/**, config.py]` under a component declares which paths it owns — keep it current; it is how the live view knows which component you are really working in, including when you revisit finished work
- `{#id}`s are stable — never rename, only add or remove nodes
- if a component's job is storing or distilling KNOWLEDGE (a vault, research notes, learnings) rather than producing the product itself, add an indented `kind: knowledge` line under its heading — the map renders it as a knowledge organ. If a component is a HUMAN step (a person must act — review, approve, post by hand), mark it `kind: human` instead — it renders dashed in its own color so the owner can spot where they enter the loop. A component whose output is an operable artifact (a local console, dashboard, generated page) may add an indented `url:` line — the card becomes clickable and opens it; omit kind:/url: for everything else
- open tasks carry an indented `from:` line naming their provenance — `from: agent` when YOU are declaring it as your own imminent build intent (the owner corrects these on sight if wrong), `from: roadmap` when it comes from planning documents (durable intent, backloggable); omit when neither
- new work NEVER creates a component by default: it lands as your session todos plus tasks under the component whose files it touches. Add a NEW component only when the system grows a durable new part. Durable is not a prediction — test it NOW: something else already depends on it (load-bearing), deleting it would change what the product does, you can name a plausible second task for it, and it owns files no component claims. Record the addition under `## decisions`. Time corrects mistakes cheaply: merge a card back into its neighbor if no second change ever comes; promote a task to a card when work keeps clustering in files its siblings never touch. Remove a component only when that part is deleted from the product
- before ending a session, graduate your plan-worthy completed todos into PLAN.md as `[x]` tasks (with `by:`) — housekeeping todos stay out of the plan
- record any plan-affecting decision under `## decisions` BEFORE implementing it
