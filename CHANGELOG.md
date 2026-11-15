# Changelog

All notable changes to this Neovim configuration.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/).
The *why* behind each change lives in [DECISION_PLUGINS.md](DECISION_PLUGINS.md).

## [Unreleased]

Planned work: [ROADMAP.md](ROADMAP.md).

### Added
- `ROADMAP.md`: workflow improvements and planned plugins, by priority.
- `scripts/bootstrap.sh`: sets up a new machine headless (plugins at locked
  versions, Mason tools, debug adapters, parsers) and verifies nothing is missing.
- `scripts/check.sh`: headless startup check on sample files, fails on any
  error or warning.
- CI: `.github/workflows/startup.yml` runs bootstrap + check on every push (ADR-006).
- `lua/spuxy/local.lua` (gitignored) for machine-specific tweaks, template
  `lua/spuxy/local.example.lua`. Switches `vim.g.spuxy_lsp_disabled` and
  `vim.g.spuxy_colorscheme` (ADR-005).
- "New machine" section in `lua/spuxy/README.md`.

### Changed
- Requirements in `lua/spuxy/README.md` describe what this config needs; they
  are no longer described as scraped by Ansible.
- Ansible (`dot.ansible/dev_tools.yaml`) only clones the repo, no more `git pull`.

### Fixed
- rust-analyzer: `checkOnSave` must be a boolean in current versions
  (`check.command = "clippy"`).
- A fresh install pinned lazy.nvim to the `stable` branch instead of the commit
  in `lazy-lock.json`.
- Requirements in `lua/spuxy/README.md`:
  - the `tree-sitter` row had an extra column, which broke the table for the
    Ansible scraper. The `required` table now has an `install_cmd` column like
    the other tables.
  - added a clipboard provider (`wl-clipboard` / `xclip`).
  - `rust-analyzer` is installed by Mason, not by rustup.
  - snyk, sphinx-lint and puppet-languageserver can be installed with `:MasonInstall`.
  - the treesitter parser list now matches `defaults/tools.lua` (31 parsers).

### Repository
- `master` pushed. Remote branches `refactor` (fully merged) and `ubuntu` deleted.
  The `ubuntu` commit is kept as the tag `archive/ubuntu`.

## 2026-11-15: Stabilisation on Neovim 0.12

Goal: Neovim 0.12 starts without errors, the `refactor` branch is merged into
`master`, and startup is faster. Every step was verified by launching nvim in a
real terminal with Go, Python, Lua, Kubernetes YAML, Markdown and Rust files.

### Merged
- `refactor` branch (2026-04-08 → 2026-04-13) merged into `master` (`ccb4757`).
  Conflicts were resolved in favour of `refactor`. The refactor itself is
  documented in DECISION_PLUGINS.md (blink.cmp, conform + nvim-lint, snacks,
  mini.*, native folds, harpoon v2, telescope master, oil, kustomize, …).
- The `ubuntu` branch was **not** merged (see DECISION_PLUGINS.md).

### Added
- `lazy-lock.json` is tracked in git, so every machine runs the same plugin
  versions and branches (`4a957e9`).
- `CHANGELOG.md` (this file).
- `:GoDocSearch` / `<leader>lgd`: godoc.nvim fuzzy package/symbol browser
  in a telescope picker (`c3f82be`).
- Transparency toggle via tokyonight's built-in option. The `<leader>mTt` /
  `<leader>mTe` / `<leader>mTd` keymaps are unchanged (`c70f1c1`).

### Changed
- **Startup:** plugins loaded at startup went from 44 to 21. Config time went
  from ~95 ms to ~45 ms, and the whole startup from ~222 ms to ~168 ms
  (measured in a pseudo-terminal) (`4a957e9`).
  - nvim-dap and its companions (dap-ui, virtual-text, dap-go,
    telescope-dap, mason-nvim-dap) load on the first `<leader>d…`.
  - neotest loads on `<leader>t…`.
  - telescope loads on `:Telescope` / `<leader>s…` / `<leader>y`. project.nvim
    got its own spec (`VeryLazy`).
  - copilot.lua loads on `InsertEnter`. The lualine copilot component only
    shows once copilot is loaded.
  - lspsaga loads on `LspAttach`; go.nvim only for `go` / `gomod` files.
  - auto-session no longer registers its telescope extension at startup.
- `install.missing = true`: a fresh clone installs its plugins automatically.
- nvim-treesitter and nvim-treesitter-textobjects are pinned to `branch = "main"`
  (`ccb4757`).
- blink.cmp: `snippets.preset = "luasnip"` moved to the top level, where blink
  expects it (`ccb4757`).
- `blink-cmp-copilot` (unmaintained) replaced by `fang2hou/blink-copilot`.
- Options:
  - `timeoutlen` 1000 → 400 ms (which-key popup appears sooner).
  - `clipboard` is set after startup.
  - `iskeyword+=-` now applies only to yaml/css/html/sh/markdown/dockerfile/make/helm.
- Mason repositories `williamboman/*` → `mason-org/*` (`088abc0`).
- `core/launch.lua` is a module and no longer defines the globals
  `LAZY_PLUGIN_SPEC` / `spec()` (`088abc0`).

### Fixed
- Startup errors on Neovim 0.12 (`da561c9`, later largely superseded by the merge):
  - blink.cmp v2 required `blink.lib`
  - Mason was installing into `~/.local/share/nvimmason` because of a broken `join_paths`
  - `rustfmt` is not in the Mason registry
  - nvim-lint linter `write-good` → `write_good`
  - legacy which-key specs and invalid gitsigns/which-key options
  - deprecated LSP API calls
- gopls: removed the `fieldalignment` analyzer, which was removed in gopls v0.17
  and produced an error on every Go file (`1017d2a`).
- `<leader>lgfe` called the non-existent `:GoFillErr`; it now calls `:GoIfErr` (`c3f82be`).
- go.nvim and godoc.nvim both registered `:GoDoc` and overwrote each other (`c3f82be`).

### Removed
- transparent.nvim: tokyonight has a transparency option built in.
- mini.indentscope: snacks.indent + snacks.scope already highlight the current scope.
- markdown-preview.nvim: unmaintained since 2023; render-markdown renders in the buffer.
- vim-test + neotest-vim-test: native neotest adapters cover Go, Python, Rust and Bash.
- gopher.nvim: go.nvim covers the same features and more.
- `lua/spuxy/archive/` (24 files), `markview.lua`, `yamlcompanion.lua`: none of
  them were loaded. They can be restored from git, see DECISION_PLUGINS.md.

### Environment notes
- nvim-treesitter `main` needs the `tree-sitter` CLI (Arch: `pacman -S tree-sitter-cli`).
- Old Mason directory `~/.local/share/nvimmason` is unused and can be deleted.
