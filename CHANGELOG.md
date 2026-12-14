# Changelog

All notable changes to this Neovim configuration.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/).
The *why* behind each change lives in [DECISION_PLUGINS.md](DECISION_PLUGINS.md).

## [Unreleased]

Planned work: [ROADMAP.md](ROADMAP.md).

### Added
- `ROADMAP.md`: workflow improvements and planned plugins, by priority.
- CI: `.github/workflows/startup.yml` installs the config on a clean Ubuntu
  runner on every push and fails on any error or warning (ADR-006). Helper
  scripts in `.github/scripts/`.
- ADR-005: one config for every machine, no per-machine or per-distro overrides.
- "New machine" section in `lua/spuxy/README.md`.

### Changed
- Diagnostics are shown as virtual text at the end of the line (with the
  severity icon) instead of signs in the sign column. The sign column keeps
  only git signs and DAP breakpoints.
- Code-action lightbulb: lspsaga's sign replaced by `lsp/lightbulb.lua`, a 💡 at
  the end of the cursor line. lspsaga let the last server's answer win, so
  harper_ls (no actions) often hid the bulb from lua_ls/gopls; the new module
  merges all servers' answers. lspsaga's "implement" sign is off too (its
  virtual text stays).
- Diagnostics are no longer underlined; the virtual text marks the line.
- Markdown: no line numbers and linting off by default. Linting (`<leader>TL`)
  is per buffer and covers nvim-lint plus the lint-only servers harper_ls and
  ltex_plus, which are detached from the buffer while it is off
  (`linters/toggle.lua`). Code buffers keep linting on.
- which-key Toggle menu shows the plain name with an on/off icon; the snacks
  default label was the action ("Disable Line Numbers" while they are on).
- `clangd_extensions.nvim` loads on C/C++ filetypes and LuaSnip loads with
  blink.cmp, instead of both at startup (21 → 18 plugins at startup).
- Requirements in `lua/spuxy/README.md` describe what this config needs; they
  are no longer described as scraped by Ansible.
- Ansible (`dot.ansible/dev_tools.yaml`) only clones the repo, no more `git pull`.

### Fixed
- The statusline showed only the first attached LSP client, usually harper_ls,
  which looked as if no language server had loaded. It now lists all language
  servers of the buffer and leaves out the lint-only ones.
- Zig had no language server (`zls`), and Odin's `ols` worked only where it had
  been installed by hand. Both are now in `defaults/tools.lua`, with the `zig`
  and `odin` treesitter parsers.
- Markdown bold, italic, `inline code` and links never rendered: a custom
  markdown injection query in `treesitter.lua` (a Neovim 0.11 crash
  workaround) dropped the `markdown_inline` injection. The override is gone;
  nvim-treesitter's current query is safe.
- Turning diagnostic virtual text back on (`<leader>Tt`) replaced its settings
  with `true`, losing the icons. It now restores the previous settings.
- `:ToggleLinting` cleared all diagnostics of the buffer, including LSP ones,
  and `<leader>TL` had no on/off state in which-key.
- Six LSP servers configured in `lsp/lspconfig.lua` were never installed by Mason
  (`harper_ls`, `marksman`, `templ`, `terraformls`, `tinymist`, `ts_ls`), so
  every buffer logged `invalid "harper_ls" config` to `lsp.log`. They are now in
  `defaults/tools.lua`.
- CI check missed that: since Neovim 0.12 invalid LSP configs go only to
  `lsp.log`. `.github/scripts/check.lua` now also reads the lines each run adds
  to `lsp.log`.
- `:checkhealth lazy` reported a missing luarocks; no plugin needs it, so
  `rocks.enabled = false`.
- obsidian.nvim broke every markdown file on a machine without the vault
  ("At least one workspace is required"). It now only loads when the vault exists.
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
