local vault = "~/Documents/Muj Vault"

local M = {
  "obsidian-nvim/obsidian.nvim",
  version = "*", -- use latest release, remove to use latest commit
  ft = "markdown",
  -- Without the vault obsidian.nvim errors on every markdown file
  -- ("At least one workspace is required"), e.g. on a fresh machine.
  cond = function()
    return vim.uv.fs_stat(vim.fs.normalize(vault)) ~= nil
  end,
  ---@module 'obsidian'
  ---@type obsidian.config
  opts = {
    legacy_commands = false, -- this will be removed in the next major release
    workspaces = {
      {
        name = "personal",
        path = vault,
      },
    },
  },
  config = function(_, opts)
    require("obsidian").setup(opts)
  end,
}

return M
