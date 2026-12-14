local M = {
  "nvimdev/lspsaga.nvim",
  event = "LspAttach", -- only needed once a language server is attached
  opts = {
    symbols_in_winbar = { enable = true },
    -- replaced by lsp/lightbulb.lua (virtual text, merges all clients' answers)
    lightbulb = { enable = false },
    finder = {
      keys = {
        shuttle = "o",
        toggle_or_open = "<CR>",
      },
      right_width = 0.7,
    },
    implement = {
      enable = true,
      sign = false,
      virtual_text = true,
      priority = 100,
    },
    hover = {
      open_link = "<CR>",
    },
  },
  dependencies = {
    "nvim-treesitter/nvim-treesitter", -- optional
    "nvim-mini/mini.icons", -- optional
  },
}

-- function M.config()
--   require('lspsaga').setup({
--     symbols_in_winbar = { enable = true },
--     finder = {
--       keys = {
--         shuttle = "o",
--         toggle_or_open = "<CR>",
--       },
--       right_width = 0.7
--     },
--     implement = {
--       enable = true,
--       sign = true,
--       virtual_text = true,
--       priority = 100,
--     },
--     hover = {
--       open_link = "<CR>"
--     }
--   })
-- end

return M
