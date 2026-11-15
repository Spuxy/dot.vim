# Roadmap

What to do next with this config, by priority. Done items move to
[CHANGELOG.md](CHANGELOG.md), and the reasoning goes to
[DECISION_PLUGINS.md](DECISION_PLUGINS.md).

Rule for every item: check startup impact afterwards (ADR-002, target ≤ 25 plugins
loaded at startup):

```sh
nvim --headless "+lua vim.defer_fn(function() local s=require('lazy').stats() print(s.loaded..'/'..s.count) vim.cmd('qa!') end, 1500)"
```

## 1. Workflow: keep `master` always working

The 2026-11 cleanup was needed because `master` silently stopped starting on new
plugin versions, and nobody noticed until it was used. These items prevent that.

| # | Item | Effort | Why |
|---|------|--------|-----|
| 1.1 | **Plugin update routine**: `:Lazy update` → open a Go/Python/YAML file → commit `lazy-lock.json` alone as `chore: update plugins`. If something breaks: `git checkout lazy-lock.json` + `:Lazy restore` | none, just a habit | Rollback becomes a one-liner. Updates and config changes never share a commit, so `git bisect` works |
| 1.2 | **CI startup check**: a GitHub Action that installs Neovim 0.12, runs `nvim --headless "+Lazy! restore" +qa`, then starts nvim on sample files and fails on any message in `:messages` | ~1 h | Catches "master does not start" on push instead of months later on another machine |
| 1.3 | **Machine-specific settings in `lua/spuxy/local.lua`** (ADR-005): untracked, loaded with `pcall` | ~15 min | Replaces per-machine branches like `ubuntu` |
| 1.4 | **One-command bootstrap** for a new machine: `nvim --headless "+Lazy! restore" "+MasonToolsInstallSync" "+TSUpdateSync" +qa`, called from Ansible after the requirements are installed | ~30 min | A new machine becomes usable without opening nvim and waiting |
| 1.5 | Keep the test harness (`~/Working/nvim-config/test/run.sh`) in sync with CI (1.2), or move it into the repo as `scripts/check.sh` once CI uses it | small | One way to test instead of two |

## 2. Simplify

| # | Item | Why |
|---|------|-----|
| 2.1 | Copilot via native `vim.lsp.inline_completion` (Neovim 0.12) + `copilot-language-server` from Mason | Could replace copilot.lua, copilot-lualine and blink-copilot (3 plugins → 0). Check first that blink still shows copilot suggestions or that ghost text is enough |
| 2.2 | Pick one picker for quick file access: harpoon or telescope buffers | Several ways to jump between files (harpoon, telescope, neo-tree, oil). Keep the ones you actually use |
| 2.3 | `cmdheight = 0` | One more line of screen; noice is gone, so it's safe to try |
| 2.4 | Replace `nvzone/menu`, `nvim-window-picker`, `project.nvim` when they break | Close to unmaintained. Not urgent |
| 2.5 | Indentation style: `lua/` mixes tabs and 2 spaces. Add `.stylua.toml` and run stylua once | Smaller diffs, conform already formats Lua with stylua |

## 3. New plugins (proposed)

Details and reasons: [DECISION_PLUGINS.md → Proposed Decisions](DECISION_PLUGINS.md#proposed-decisions).
Suggested order, by how much daily work they touch:

1. `coder/claudecode.nvim`: Claude Code edits as native diffs
2. `Ramilito/kubectl.nvim`: Kubernetes without leaving nvim
3. `rachartier/tiny-inline-diagnostic.nvim` or native `virtual_lines`
4. `mistweaverco/kulala.nvim`: `.http` files
5. `pwntester/octo.nvim`: GitHub PR review
6. `igorlfs/nvim-dap-view`: lighter DAP UI

## Known gaps

- Ruby tests: vim-test is gone. If needed, add `olimorris/neotest-rspec`.
- Duplicate gopls results on Linux (the reason for the old `ubuntu` branch):
  if they come back, check `:checkhealth vim.lsp` for two gopls clients.
