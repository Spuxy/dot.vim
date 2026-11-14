local M = {
  "jay-babu/mason-nvim-dap.nvim",
  lazy = true,
  -- mason-tool-installer requires mason-nvim-dap's name mappings at startup; keep the
  -- plugin's own load side-effect free so that doesn't pull in nvim-dap.
  -- setup() runs from nvim-dap's config (debug/dap.lua) instead.
  config = function() end
}

return M
