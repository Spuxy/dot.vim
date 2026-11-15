# Plugin Decisions Log

Architectural decision record for plugin choices — why something was added, removed, or replaced.

---

## 2026-11 Decisions: Neovim 0.12 stabilisation

Context for the whole round: after the `refactor` branch was written (2026-04),
`master` stopped starting cleanly on Neovim 0.12. Plugins had moved on (blink.cmp
v2, gopls v0.17, nvim-treesitter `main`), and this machine ran different plugin
branches than the machine the refactor was written on. See [CHANGELOG.md](CHANGELOG.md)
for the full list of changes.

### ADR-001: Track `lazy-lock.json` in git

- **Status**: Accepted (2026-11-14)
- **Context**: `lazy-lock.json` was gitignored. The refactor was developed against
  nvim-treesitter `main`, harpoon `harpoon2` and telescope `master`, while this
  machine still had `master`, v1 and `0.1.x` checked out. The result was a broken
  config with errors such as `attempt to call field 'get_installed'`. The lockfile
  is the only place lazy.nvim records which branch and commit each plugin is on.
- **Options**:
  - *Keep it ignored and pin everything in specs*: brittle, because every spec
    would need `commit`/`branch`, and drift still happens for transitive dependencies.
  - *Track the lockfile* (chosen): one file, `:Lazy restore` reproduces the exact state.
- **Decision**: Commit `lazy-lock.json`. Also set `install.missing = true`
  so a fresh clone bootstraps itself. Plugins whose required branch is not their
  default (nvim-treesitter, textobjects) additionally declare `branch = "main"`.
- **Consequences**:
  - (+) Every machine gets identical versions after `git pull` + `:Lazy restore`.
  - (−) Updates show up as lockfile diffs; commit them deliberately after `:Lazy update`.

### ADR-002: Lazy-loading policy, nothing heavy at startup

- **Status**: Accepted (2026-11-14)
- **Context**: 44 of ~89 plugins loaded at startup (~95 ms of config time).
  The DAP stack, neotest, telescope, copilot and lspsaga were loaded even with no
  file open. Some of this was hidden in dependency chains:
  - mason-tool-installer required `mason-nvim-dap.mappings.source`, whose plugin
    config called `require("dap")`
  - the lualine copilot component pulled in copilot.lua via `blink-cmp-copilot`
  - auto-session registered a telescope extension
  - a top-level `require("telescope.actions")` in a spec file loaded telescope
    while the spec was being parsed
- **Decision**:
  - Every plugin that is not needed for the first screen loads on `keys`, `cmd`,
    `ft`, `event` or `require`.
  - Keymaps that must exist before the plugin loads go in `keys` or `init`,
    never in `config`.
  - Plugin config must not trigger other lazy plugins as a side effect: no
    top-level `require` of plugin modules in spec files, and no `setup()` calls
    that reach into another plugin from a module that some third party requires
    for data.
  - Diagnose with `require('lazy.core.config').plugins[name]._.loaded`, which shows
    who loaded a plugin.
- **Consequences**:
  - (+) 21 plugins at startup, config time ~45 ms.
  - (−) The first use of DAP, telescope or neotest is a few ms slower.
  - (−) New plugins must be checked for eager-load chains when they are added.

### ADR-003: nvim-treesitter on `main` (requires the `tree-sitter` CLI)

- **Status**: Accepted (2026-11-14)
- **Context**: nvim-treesitter `master` is frozen. The refactor code uses the
  `main` API (`require("nvim-treesitter").install()`, `get_installed()`), and
  textobjects `main` uses new module paths.
- **Decision**: Pin both plugins to `branch = "main"`. Parsers are built by the
  `tree-sitter` CLI, which is now a hard requirement (listed in the README
  requirements).
- **Consequences**:
  - (+) Supported upstream branch, works on Neovim 0.12.
  - (−) Without the CLI, parsers are downloaded on every start and never compile.
  - (−) A corrupted parser download has to be cleared from `~/.cache/nvim/tree-sitter-<lang>`.

### ADR-004: Merge `refactor` into `master`; do not merge `ubuntu`

- **Status**: Accepted (2026-11-14)
- **Context**: `refactor` (9 commits, 121 files) was a complete rewrite targeting
  Neovim 0.12 and already solved most startup issues on its own. `ubuntu` is a single
  2025-06 commit, 10 commits behind, with machine-specific edits: gopls disabled
  ("results shown twice on Linux") and the miasma colorscheme.
- **Decision**: Merge `refactor`, resolving all 12 conflicts in its favour. Leave
  `ubuntu` unmerged. Merging it would disable gopls for every machine, and it does
  not apply to the refactored file layout.
- **Consequences**: If the duplicate gopls results on Linux come back, fix the root
  cause (most likely two gopls clients attached: go.nvim plus lspconfig) instead of
  disabling the LSP.
- **Follow-up (2026-11-15)**: `master` pushed; both remote branches deleted.
  The `ubuntu` commit (`ef1fa4e`) is kept as the tag `archive/ubuntu`
  (`git show archive/ubuntu`). Machine-specific settings should not live on a
  branch again, see ADR-005.

### ADR-005: Machine-specific settings in an untracked local file, not on branches

- **Status**: Accepted (2026-11-15)
- **Context**: The `ubuntu` branch existed only to change two settings on one
  machine. It drifted 10 commits behind `master` and could never be merged.
  The same thing will happen to any per-machine branch.
- **Options**: (A) per-machine branches, as before: drift, merge conflicts.
  (B) `vim.uv.os_gethostname()` / `vim.fn.has("mac")` checks inside the config:
  tracked, but every machine's quirks live in shared files.
  (C) an untracked `lua/spuxy/local.lua`, listed in `.gitignore`.
- **Decision**: (C) for personal tweaks, (B) only for OS-level differences that
  every machine of that OS needs (clipboard provider, paths).
  - `init.lua` runs `local.lua` (if it exists) right **before** lazy.nvim. Running
    it at the end was tried first and did not work: lspconfig loads later, on
    `BufReadPre`, and enabled gopls again.
  - Plugin configs read switches set there: `vim.g.spuxy_lsp_disabled = { "gopls" }`
    (lspconfig + mason-lspconfig skip these servers) and
    `vim.g.spuxy_colorscheme = "..."`. New switches get added the same way.
  - No plugins in `local.lua`: lazy.nvim writes every plugin into the tracked
    `lazy-lock.json`, so the repo would show changes on that one machine. A
    plugin needed on one machine goes into the repo with a `cond`.
  - Template: `lua/spuxy/local.example.lua`.
- **Consequences**: One branch (`master`) on every machine. A machine without
  `local.lua` gets the default config. Tweaks are not backed up by this repo, so
  keep them in chezmoi.

### ADR-006: Bootstrap script + CI startup check; Ansible only clones

- **Status**: Accepted (2026-11-15)
- **Context**: `master` stopped starting on new plugin versions and nobody
  noticed until it was used months later. Ansible (`dot.ansible/dev_tools.yaml`)
  cloned the repo and ran `git pull` on every run, and skipped the pull whenever
  the working tree was dirty, which `:Lazy update` causes now that
  `lazy-lock.json` is tracked.
- **Decision**:
  - `scripts/bootstrap.sh` installs plugins (locked), Mason tools, debug
    adapters and parsers headless, then `scripts/verify.lua` fails if anything
    from `defaults/tools.lua` is missing.
  - `scripts/check.sh` + `check.lua` start nvim headless on `scripts/samples/*`
    and fail on any error or warning (`:messages` + snacks notifier).
  - `.github/workflows/startup.yml` runs both on a clean Ubuntu runner on every
    push and PR.
  - Ansible only does the first clone. Updates are a manual `git pull`.
- **Found by the first clean-machine run** (all fixed):
  - mason-nvim-dap started its own async install while the script installed
    the same adapters, and the install was aborted. The script now uses
    `:MasonInstall` (blocking in headless) and does not load nvim-dap.
  - Current rust-analyzer rejects `checkOnSave = { command = ... }`. It is now
    `checkOnSave = true` + `check.command = "clippy"`.
  - lazy.nvim installed itself from the `stable` branch and ignored its own
    lockfile entry. `lazy.lua` now checks out the locked commit after cloning.
- **Consequences**: A new machine needs the requirements, a clone and one
  script. Breakage from plugin updates shows up in CI. The headless check does
  not cover insert mode or copilot; the pty test in `~/Working/nvim-config/test`
  still does.

### Go tooling: go.nvim only, gopher.nvim removed

- **Date**: 2026-11-14
- **Old**: ray-x/go.nvim + olexsmir/gopher.nvim + fredrikaverpil/godoc.nvim
- **New**: go.nvim + godoc.nvim
- **Why**: go.nvim is the richest option. It covers everything gopher did (tags,
  iferr, impl, gotests) plus coverage, mockgen, fillswitch, enums, vulncheck,
  mod tools and DAP. Two plugins with overlapping commands meant two sets of
  binaries to keep working. godoc.nvim stays as a fuzzy doc browser, but go.nvim
  also defines `:GoDoc`, so godoc's command is renamed to `:GoDocSearch`
  (`<leader>lgd`). Also fixed: `<leader>lgfe` called the non-existent `:GoFillErr`
  and now calls `:GoIfErr`.
- **Files**: `lsp/go/go-nvim.lua`, `lsp/go/godoc.lua`, `lsp/keymaps.lua`

### File management: neo-tree and oil both kept

- **Date**: 2026-11-14
- **Why**: They serve different jobs. neo-tree (`<C-n>`) gives an overview of the
  project tree, with prompt-based create/rename. oil (`-`, float `<leader>fo`)
  edits the filesystem as a buffer: type new names on new lines, delete lines,
  `:w` to apply. snacks.explorer was considered and rejected, since it would only
  replace neo-tree with an equivalent.

### lspsaga kept, lazy-loaded on LspAttach

- **Date**: 2026-11-14
- **Why**: Removing it was proposed because native 0.12 LSP UI, snacks and trouble
  cover hover, rename, code action and outline. But the winbar breadcrumbs
  (`symbols_in_winbar`) have no other provider in this config. Loading it on
  `LspAttach` removes its startup cost (~6 ms) and keeps the feature.
- **Files**: `lspsaga.lua`

### Copilot completion source: blink-cmp-copilot replaced by blink-copilot

- **Date**: 2026-11-14
- **Old**: giuxtaposition/blink-cmp-copilot (unmaintained since 2025-02)
- **New**: fang2hou/blink-copilot
- **Why**: Maintained successor. Also, copilot-lualine `pcall(require)`-s
  `blink-cmp-copilot` at load, which pulled copilot.lua in at startup.
  `suggestion.auto_trigger = true` only keeps copilot-lualine from showing the
  "sleep" icon, because suggestions themselves are disabled in favour of blink.
- **Files**: `completions/blink.lua`, `ai/copilot.lua`, `lualine.lua`

### Transparency: transparent.nvim replaced by tokyonight's option

- **Date**: 2026-11-14
- **Why**: tokyonight has `transparent = true` and `styles.sidebars/floats`
  built in. The toggle keymaps re-apply the colorscheme with the flag flipped.
  One plugin less, no cache file.
- **Files**: `colorschemes/tokyonight.lua`

### mini.indentscope removed

- **Date**: 2026-11-14
- **Why**: snacks.indent has scope highlighting built in (snacks.scope is enabled).
  Two plugins were drawing the current scope.

### markdown-preview.nvim removed

- **Date**: 2026-11-14
- **Why**: Unmaintained since 2023, and it needs a Node/yarn build. render-markdown
  renders in the buffer, which covers day-to-day use.

### vim-test + neotest-vim-test removed

- **Date**: 2026-11-14
- **Why**: Native neotest adapters exist for every language with tests here (Go,
  Python, Rust, Bash). The bridge only covered other filetypes.
- **Revisit**: If Ruby tests are needed, add `olimorris/neotest-rspec`.

### Options tuned

- **Date**: 2026-11-14
- `timeoutlen` 1000 → 400 ms: the which-key popup appeared after a full second.
- `clipboard = "unnamedplus"` is set in `vim.schedule`, because provider detection
  spawns processes at startup.
- `iskeyword+=-` is no longer global. In code, `a-b` became one word and broke
  `w`, `*` and completion. It now applies only to yaml/css/html/sh/markdown/dockerfile/make/helm.

---

## Active Decisions (refactor branch)

### Completion: nvim-cmp replaced by blink.cmp

- **Date**: 2025 (refactor branch)
- **Old**: nvim-cmp + cmp-nvim-lsp + cmp-buffer + cmp-path + cmp-luasnip + copilot-cmp
- **New**: blink.cmp (v1) + blink.compat (for luasnip + copilot sources)
- **Why**: blink.cmp is Rust-based, faster, fewer dependencies, built-in sources for LSP/path/snippets/buffer. Single plugin replaces 6. Actively maintained by saghen.
- **Files**: `completions/blink.lua`, `completions/lazydev.lua`

### Formatting: none-ls replaced by conform.nvim

- **Date**: 2025 (refactor branch)
- **Old**: none-ls.nvim (null-ls fork) — bundled formatters + linters in one LSP shim
- **New**: conform.nvim (formatters) + nvim-lint (linters)
- **Why**: none-ls injects formatters/linters as fake LSP clients — adds complexity, slower, harder to debug. conform.nvim calls formatters directly (no LSP overhead). nvim-lint runs linters on events. Cleaner separation of concerns.
- **Files**: `conform.lua`, `linters/nvim-lint.lua`, `defaults/tools.lua`

### Icons: nvim-web-devicons replaced by mini.icons

- **Date**: 2025 (refactor branch)
- **Old**: nvim-web-devicons
- **New**: nvim-mini/mini.icons with `package.preload` mock
- **Why**: mini.icons is lighter, part of the mini.nvim ecosystem. The `package.preload` trick makes all plugins that `require("nvim-web-devicons")` transparently use mini.icons instead. Zero config needed in downstream plugins.
- **Files**: `mini-icon.lua`

### Dashboard: alpha.nvim replaced by snacks.dashboard

- **Date**: 2025 (refactor branch)
- **Old**: alpha.nvim
- **New**: snacks.dashboard (part of snacks.nvim)
- **Why**: snacks.dashboard integrates with the rest of snacks (projects, recent files, git). One less standalone plugin. Supports terminal sections (kubectl, git status).
- **Files**: `snacks.lua`

### Notifications: nvim-notify replaced by snacks.notifier

- **Date**: 2025 (refactor branch)
- **Old**: rcarriga/nvim-notify
- **New**: snacks.notifier
- **Why**: snacks.notifier handles `vim.notify` out of the box. Removes a standalone dependency. Supports fancy style, positioning, animations.
- **Files**: `snacks.lua`

### Terminal: toggleterm replaced by snacks.terminal

- **Date**: 2025 (refactor branch)
- **Old**: akinsho/toggleterm.nvim
- **New**: snacks.terminal
- **Why**: snacks.terminal supports count-based instances (bottom vs float), integrates with snacks toggle system. One less plugin.
- **Files**: `snacks.lua` (keymaps: `<C-t>` bottom, `<C-y>`/`<C-\>` float)

### Word highlighting: illuminate replaced by snacks.words

- **Date**: 2025 (refactor branch)
- **Old**: RRethy/vim-illuminate
- **New**: snacks.words
- **Why**: snacks.words highlights LSP references under cursor. Same feature, fewer plugins.
- **Files**: `snacks.lua`

### Indent guides: indent-blankline replaced by snacks.indent + mini.indentscope

> **Superseded 2026-11-14:** mini.indentscope was removed. snacks.indent with
> snacks.scope already highlights the current scope (see "mini.indentscope removed" below).

- **Date**: 2025 (refactor branch)
- **Old**: lukas-reineke/indent-blankline.nvim
- **New**: snacks.indent (static guides) + mini.indentscope (current scope animation)
- **Why**: Two focused tools instead of one monolith. snacks.indent draws ambient guide lines. mini.indentscope highlights only the scope under cursor. Complementary, not competing.
- **Files**: `snacks.lua`, `mini-indentscope.lua`

### Auto-pairs: nvim-autopairs replaced by mini.pairs

- **Date**: 2025 (refactor branch)
- **Old**: windwp/nvim-autopairs
- **New**: nvim-mini/mini.pairs
- **Why**: mini.pairs is simpler, lighter, part of mini.nvim ecosystem. Only active in insert mode (command/terminal disabled).
- **Files**: `mini-pairs.lua`

### Surround: nvim-surround replaced by mini.surround

- **Date**: 2025 (refactor branch)
- **Old**: kylechui/nvim-surround
- **New**: nvim-mini/mini.surround
- **Why**: Same ys/ds/cs keymaps, part of mini.nvim ecosystem. Muscle memory preserved.
- **Files**: `mini-surround.lua`

### Search/Replace: nvim-spectre replaced by grug-far.nvim

- **Date**: 2025 (refactor branch)
- **Old**: nvim-pack/nvim-spectre (required gsed on macOS)
- **New**: MagicDuck/grug-far.nvim
- **Why**: Spectre required `gsed` on macOS (GNU sed). grug-far uses ripgrep natively, no extra dependencies. Better UI, supports current word/file scoping.
- **Files**: `grug-far.lua`

### Breadcrumbs: navic removed, lspsaga symbols_in_winbar used instead

> **Reaffirmed 2026-11-14:** this winbar is why lspsaga was kept in the cleanup.
> It now lazy-loads on `LspAttach`.

- **Date**: 2025 (refactor branch)
- **Old**: SmiteshP/nvim-navic
- **New**: lspsaga `symbols_in_winbar`
- **Why**: Lspsaga already provides winbar symbols with more features (click-to-jump, breadcrumb trail). Navic was redundant.
- **Files**: `lspsaga.lua`

### Commenting: comment.nvim removed

- **Date**: 2025 (refactor branch)
- **Old**: numToStr/Comment.nvim
- **New**: Neovim 0.10+ built-in gc/gb commenting
- **Why**: Native Neovim 0.10+ has `gc` (line comment) and `gb` (block comment) built-in. No plugin needed.

### Split/Join: treesj replaced by mini.splitjoin

- **Date**: 2025 (refactor branch)
- **Old**: Wansmer/treesj
- **New**: nvim-mini/mini.splitjoin
- **Why**: Part of mini.nvim ecosystem. Same toggle/split/join functionality.
- **Files**: `mini/splitjoin.lua`

### nvim-ufo removed — native treesitter folds

- **Date**: 2026-04-12
- **Old**: kevinhwang91/nvim-ufo + promise-async (2 plugins)
- **New**: Native `vim.treesitter.foldexpr()` in `core/options.lua`
- **Why**: Neovim 0.12 has `vim.treesitter.foldexpr()` and `vim.lsp.foldexpr()` built-in. ufo's treesitter+indent provider chain is now redundant. Native `foldtext = ""` (0.12+) shows first-line content in folds. `zR`/`zM` are native vim keymaps that work without ufo. snacks.statuscolumn already draws fold indicators. Lost features: fold preview popup (`zK` to peek inside a fold) — acceptable tradeoff for 2 fewer plugins.
- **Revert**: `git show c70f1c1^:lua/spuxy/archive/ufo.lua > lua/spuxy/ufo.lua`, re-add `spec("spuxy.ufo")` to init.lua and remove foldmethod/foldexpr/foldtext from `core/options.lua`
- **Files**: `core/options.lua`

### noice.nvim removed — native cmdline

- **Date**: 2026-04-12
- **Old**: folke/noice.nvim + MunifTanjim/nui.nvim (2 plugins)
- **New**: Native Neovim cmdline + snacks.notifier for notifications
- **Why**: Almost all noice features were already disabled: `notify: false` (snacks.notifier), `signature: false` (blink.cmp), `hover: false`, `progress: false`. The only active feature was the cmdline popup preset (cosmetic `:` and `/` popups). The config also referenced `cmp.entry.get_documentation` (stale nvim-cmp reference). Not worth 2 plugin dependencies for cmdline cosmetics. Notification history keymaps (`<leader>mna`, `<leader>mnd`) moved to snacks.notifier in `snacks.lua`.
- **Revert**: `git show c70f1c1^:lua/spuxy/archive/noice.lua > lua/spuxy/noice.lua`, re-add `spec("spuxy.noice")` to init.lua
- **Files**: `snacks.lua`, `whichkey.lua`

### Treesitter-context added — sticky scroll

- **Date**: 2026-04-12
- **Plugin**: nvim-treesitter/nvim-treesitter-context
- **Why**: VSCode has "sticky scroll" — pins the current function/class header at the top of the window. This is the treesitter equivalent. Helps orientation in deeply nested code without scrolling up. Purely additive, no conflicts.
- **Files**: `treesitter-context.lua`

### Treesitter textobjects expanded — move + swap + repeatable motions

- **Date**: 2026-04-12
- **What changed**: textobjects.move and textobjects.swap enabled alongside the existing textobjects.select. Repeatable motions added (`;`/`,` repeat last treesitter jump, also work with native `f`/`t`).
- **Why**: textobjects.select was the only active feature — move and swap were unused. `]f`/`[f` for jumping between functions and `<leader>xp`/`<leader>xP` for swapping arguments are standard treesitter features every config should have. Repeatable motions via `;`/`,` are native vim behavior extended to treesitter jumps.
- **Conflict resolution**: `[f`/`]f` conflicted with mini.bracketed's "files in directory" jump. Disabled `file` suffix in mini.bracketed — function navigation is more useful.
- **Files**: `treesitter-textobjects.lua`, `mini/bracketed.lua`

### File reorganization — mini plugins moved to `mini/` directory

- **Date**: 2026-04-12
- **Old**: `mini-pairs.lua`, `mini-surround.lua`, etc. at `lua/spuxy/` root
- **New**: `mini/pairs.lua`, `mini/surround.lua`, etc. in `lua/spuxy/mini/`
- **Why**: 10 mini-*.lua files cluttering the root directory. Grouping into `mini/` matches the existing pattern for other plugin groups (`lsp/`, `git/`, `debug/`, `completions/`). Each mini module stays in its own file for readability.
- **Spec paths**: Changed from `spec("spuxy.mini-pairs")` to `spec("spuxy.mini.pairs")` in init.lua.

---

## Kept / Not Migrated

### Telescope kept over snacks.picker

- **Date**: 2026-04
- **Status**: Keeping Telescope, snacks.picker disabled
- **Why**: Telescope ecosystem is mature (telescope-fzf-native, telescope-dap, project.nvim integrations). Migration to snacks.picker is possible future work but not worth the churn now. `picker = { enabled = false }` in snacks.lua.
- **Reaffirmed 2026-11-14**: snacks.picker was proposed again during the cleanup and rejected. Telescope stays, but it is now lazy-loaded (`cmd` + `keys`) instead of loading at startup.

### Telescope upgraded from 0.1.7 to master

- **Date**: 2026-04-12
- **Old**: `tag = "0.1.7"` — mid-2024 release, used deprecated treesitter APIs
- **New**: `branch = "master"` — latest with Neovim 0.12 compatibility
- **Why**: Pinned 0.1.7 broke on Neovim 0.12: preview errors from deprecated `vim.treesitter.get_query`, no syntax highlighting in previewer, deprecated `nvim_buf_set_option`. Master branch has all fixes. Also fixed: `opts` table was never applied (missing `telescope.setup(opts)` call in config function), duplicate `dependencies` key, stale packer-style `requires` syntax, global `opts` variable leak in `<leader>]` keymap.
- **Files**: `telescope.lua`

### Harpoon: upgraded from v1 to v2

- **Date**: 2026-04-12
- **Old**: ThePrimeagen/harpoon master (v1) — `require("harpoon.mark").add_file()` API
- **New**: ThePrimeagen/harpoon branch `harpoon2` — `harpoon:list():add()` API
- **Why**: v1 is unmaintained. v2 has cleaner API, per-project lists, ordered marks, prev/next cycling. `defaults/plugins.lua` had stale v2-style keymaps that would crash with v1 — resolved by actually upgrading.
- **Files**: `harpoon.lua`

### Oil.nvim added — filesystem editing as a buffer

- **Date**: 2026-04-12
- **Plugin**: stevearc/oil.nvim
- **Why**: Complements neo-tree (sidebar tree browser) with a different paradigm. Oil lets you edit the filesystem using normal vim motions — rename by editing text, delete by removing lines, save with `:w`. VSCode has inline rename in the explorer; oil goes further. `-` to go up is pure vim-vinegar muscle memory.
- **Coexistence**: No conflict with neo-tree. `<C-n>` opens neo-tree sidebar, `-` opens oil buffer.
- **Files**: `oil.lua`

### Kustomize.nvim added — Kubernetes Kustomize integration

- **Date**: 2026-04-12
- **Plugin**: Allaman/kustomize.nvim
- **Why**: Direct integration with the Kustomize workflow already used in this stack (K8s, Flux CD, ArgoCD). Build previews, resource listing, validation (kubeconform), deprecation checks (kubent) — all without leaving Neovim. Complements the existing YAML schema detection in `lsp/yaml/detect.lua`.
- **Files**: `kustomize.lua`

---

## Archived Plugins (removed from the repo 2026-11-14)

`lua/spuxy/archive/` was deleted in `c70f1c1` because nothing loaded it. The files
are still in git history. To restore one:

```sh
git show c70f1c1^:lua/spuxy/archive/<file> > lua/spuxy/<file>
```

| Plugin | File | Reason |
|--------|------|--------|
| alpha.nvim | alpha.lua | Replaced by snacks.dashboard |
| barbecue.nvim | barbecue.lua | Replaced by lspsaga symbols_in_winbar |
| nvim-cmp (old config) | blinkcmp.lua | Old blink config variant |
| breadcrumbs | breadcrumbs.lua | Replaced by lspsaga |
| ChatGPT.nvim | chatgpt.lua | Requires OpenAI token, not used |
| copilot.lua (old config) | copilot-lua.lua | Backup config, conflicts with active copilot.lua |
| dressing.nvim | dressing.lua | snacks.input handles vim.ui.input |
| go.nvim (old config) | go.lua | Restructured to lsp/go/ |
| guihua.lua | guihua.lua | go.nvim dependency, kept for reference |
| language settings | languages.lua | Restructured to lsp/<lang>/ |
| lsp_signature | lsp_signature.lua | Replaced by blink.cmp signature.enabled |
| old keymaps | mapping.lua, mappings.lua | Restructured to defaults/mappings/ |
| noice.nvim | noice.lua | Cmdline popup only feature left; not worth nui.nvim dep |
| none-ls | none-ls.lua | Replaced by conform + nvim-lint |
| nvim-ufo | ufo.lua | Replaced by native vim.treesitter.foldexpr() in 0.12 |
| nvim-notify | notify.lua | Replaced by snacks.notifier |
| overseer.nvim | overseer.lua | No keymaps configured, no way to invoke |
| nvim-dap-python (old) | python.lua | Restructured to debug/python/ |
| smart-splits (old) | smart-splits.lua | Active version at top level |
| substitute.nvim | substitute.lua | Empty config, no keymaps, does nothing |
| toggleterm | toggleterm.lua | Replaced by snacks.terminal |
| treesitter-autotag (old) | treesitter-autotag.lua | Now a dependency in treesitter.lua |
| old UI config | ui-old.lua, ui.lua.backup | Replaced by snacks + lualine |

---

## Proposed Decisions

Not implemented yet, to be discussed. Add them one at a time and check startup
impact against ADR-002.

| Plugin | Purpose | Why it fits this workflow |
|--------|---------|---------------------------|
| [coder/claudecode.nvim](https://github.com/coder/claudecode.nvim) | Claude Code integration | Send selections/buffers as context; Claude's edits arrive as native diffs to accept or reject |
| [Ramilito/kubectl.nvim](https://github.com/Ramilito/kubectl.nvim) | Kubernetes UI | Pods, logs, describe, port-forward, edit. The dashboard already shows kubectl contexts, and kustomize.nvim is in use |
| [mistweaverco/kulala.nvim](https://github.com/mistweaverco/kulala.nvim) | HTTP/gRPC/GraphQL client | Versionable `.http` files instead of Postman or curl scripts |
| [pwntester/octo.nvim](https://github.com/pwntester/octo.nvim) | GitHub PRs and issues | Review PRs next to neogit; uses `gh` |
| [igorlfs/nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) | DAP UI | Lighter, more modern replacement for nvim-dap-ui |
| [rachartier/tiny-inline-diagnostic.nvim](https://github.com/rachartier/tiny-inline-diagnostic.nvim) | Diagnostics display | More readable inline diagnostics. Plugin-free alternative: native `virtual_lines` for the current line |
| Native `vim.lsp.inline_completion` + copilot-language-server | Copilot without plugins | Neovim 0.12 built-in. Could replace copilot.lua, copilot-lualine and blink-copilot |

Other candidates noted in the 2026-11 review:
- `nvzone/menu` and `nvim-window-picker` are close to unmaintained; replace them
  when they break.
- `project.nvim` has had no commits since 2023. It is kept because telescope `<leader>y`
  uses it, and it should be revisited if telescope is ever replaced.
- `cmdheight = 0` is worth trying now that noice is gone.
