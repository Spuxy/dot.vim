local M = {
  "nvim-neotest/neotest",
  keys = {
    { "<leader>tt", function() require("neotest").run.run() end, desc = "Test Nearest" },
    { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Test File" },
    { "<leader>td", function() require("neotest").run.run({ strategy = "dap" }) end, desc = "Debug Test" },
    { "<leader>ts", function() require("neotest").run.stop() end, desc = "Test Stop" },
    { "<leader>ta", function() require("neotest").run.attach() end, desc = "Attach Test" },
  },
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    -- language specific tests
    "nvim-neotest/neotest-python",
    "rouge8/neotest-rust",
    "rcasia/neotest-bash",
    "fredrikaverpil/neotest-golang",
    "nvim-neotest/nvim-nio",
    "nvim-lua/plenary.nvim",
  },
}

function M.config()
  ---@diagnostic disable: missing-fields
  ---require "neotest-zig",
  require("neotest").setup {
    output = {
      enabled = true,
      open_on_run = "short"
    },
    output_panel = {
      enabled = true,
      open = "botright split | resize 15"
    },
    adapters = {
      require "neotest-python" {
        dap = { justMyCode = false },
      },
      require("neotest-bash"),
      require("neotest-rust"),
      require("neotest-golang"),
    },
  }
end

return M
