local M = {
  "zbirenbaum/copilot.lua",
  cmd = "Copilot",
  event = "InsertEnter",
  opts = {
    -- completions go through blink-copilot; auto_trigger only tells copilot-lualine
    -- the suggestion engine is "awake" (otherwise it shows the sleep icon)
    suggestion = { enabled = false, auto_trigger = true },
    panel = { enabled = false },
    filetypes = {
      markdown = true,
      yaml = true,
    },
  },
}

return M
