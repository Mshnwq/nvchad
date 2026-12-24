# NvChad

## Set up the project {#setup}

tech: scaffolding

- [ ] First task {#setup-first}
- [x] Write a map of the repo so agents find things fast {#setup-code-map}
  tech: .claude/skills/code-map/SKILL.md
  by: claude
- [x] Measure how fast the editor starts and report what slows it down {#setup-speed-report}
  tech: ANALYSIS.md, report only, no config changes
  by: claude
- [x] Make the editor start faster and fix what the speed report found {#setup-speed-fixes}
  tech: branch perf/startup-and-cleanup, from ANALYSIS.md
  by: claude

## decisions

- Large files: folds, indent and buffer words stop above 3,000 lines, highlighting above 5,000 (lua/bigfile.lua). Owner's numbers.
- The grammar checker runs only in the vault (owner confirmed).
- Markdown folds stay with ufo for now; the owner will decide later.
- Speed fixes go on their own branch, one commit per topic, for the owner to review; dotfiles stay untouched.
