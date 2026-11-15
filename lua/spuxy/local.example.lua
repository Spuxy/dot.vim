-- Machine-specific tweaks (ADR-005).
--
-- Copy to lua/spuxy/local.lua (gitignored) and edit. It runs from init.lua
-- right before lazy.nvim starts. A machine without the file gets the default
-- config, so there is no need for per-machine branches.
--
-- Do not add or disable plugins here: lazy.nvim would write them into the
-- tracked lazy-lock.json and the repo would show changes on this machine only.
-- A plugin needed on one machine goes into the repo with
-- `cond = function() return vim.uv.os_gethostname() == "..." end`.

-- What the old `ubuntu` branch did (git show archive/ubuntu):
-- vim.g.spuxy_lsp_disabled = { "gopls" } -- LSP servers not started here
-- vim.g.spuxy_colorscheme = "habamax"    -- any installed colorscheme

-- Options
-- vim.opt.relativenumber = false

-- Anything that must run after plugins are loaded
-- vim.api.nvim_create_autocmd("User", {
--   pattern = "VeryLazy",
--   callback = function() end,
-- })
