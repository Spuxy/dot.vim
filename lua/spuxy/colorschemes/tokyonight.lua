-- Transparency is built into tokyonight (replaces transparent.nvim).
-- <leader>mTt toggles it at runtime by re-applying the colorscheme.
local function apply(transparent)
  vim.g.spuxy_transparent = transparent
  require("tokyonight").setup({
    transparent = transparent,
    styles = {
      sidebars = transparent and "transparent" or "dark",
      floats = transparent and "transparent" or "dark",
    },
  })
  vim.cmd.colorscheme("tokyonight")
end

local M = {
  "folke/tokyonight.nvim",
  lazy = false,
  priority = 1000,
  keys = {
    { "<leader>mT", "", desc = "Transparency" },
    { "<leader>mTt", function() apply(not vim.g.spuxy_transparent) end, desc = "Toggle" },
    { "<leader>mTe", function() apply(true) end, desc = "Enable" },
    { "<leader>mTd", function() apply(false) end, desc = "Disable" },
  },
  config = function()
    apply(false)
    -- vim.g.spuxy_colorscheme: different colorscheme on this machine (lua/spuxy/local.lua)
    if vim.g.spuxy_colorscheme then
      vim.cmd.colorscheme(vim.g.spuxy_colorscheme)
    end
  end,
}

return M
