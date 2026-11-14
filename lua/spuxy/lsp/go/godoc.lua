--  Fuzzy search Go packages/symbols and view docs from within Neovim
--    github.com/fredrikaverpil/godoc.nvim
local M = {
  {
    "fredrikaverpil/godoc.nvim",
    version = "*",
    dependencies = {
      { "nvim-telescope/telescope.nvim" },
    },
    build = "go install github.com/lotusirous/gostdsym/stdsym@latest", -- optional
    -- go.nvim already owns :GoDoc (quick `go doc` popup), so the fuzzy
    -- package/symbol browser gets its own name
    cmd = { "GoDocSearch" },
    keys = { { "<leader>lgd", "<cmd>GoDocSearch<cr>", desc = "Search Go docs" } },
    ft = "godoc",
    opts = {
      adapters = { { name = "go", opts = { command = "GoDocSearch" } } },
      picker = { type = "telescope" },
    },
  }
}

return M
