local functions = require("spuxy.core.functions")
local default = require("spuxy.defaults.plugins")

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
  -- Pin lazy.nvim itself to lazy-lock.json too (ADR-001); `Lazy restore` skips it
  local ok, lock = pcall(function()
    local file = vim.fn.stdpath("config") .. "/lazy-lock.json"
    return vim.json.decode(table.concat(vim.fn.readfile(file), "\n"))["lazy.nvim"]
  end)
  if ok and lock and lock.commit then
    vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", lock.commit })
  end
end
vim.opt.rtp:prepend(lazypath)

-- Remap space as leader key
-- Must be before lazy
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })
vim.g.mapleader = " "
vim.keymap.set("n", "<leader>ml", "<cmd>Lazy<cr>")

require("lazy").setup({
  spec = require("spuxy.core.launch").specs,
  install = {
     colorscheme = { "default", "darkplus", "tokyonight", "habamax" },
     missing = true -- fresh clone / new machine installs plugins automatically
    },
  ui = {
    border = "rounded",
  },
  -- no plugin needs luarocks; avoids the hererocks errors in :checkhealth lazy
  rocks = { enabled = false },
  checker = { enabled = not functions.is_editing_git_commit(), frequency = 86400 }, -- automatically check for plugin updates every 24h
  change_detection = {
    enabled = true,
    notify = true,
  },
  debug = false,
  performance = {
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = default.plugins.lazy.disable_neovim_plugins },
  },
})
