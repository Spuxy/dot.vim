require("which-key").add({
    { "<leader>bb", "<cmd>BufferLinePick<cr>", desc = "Jump" },
    { "<leader>bf", "<cmd>Telescope buffers previewer=false<cr>", desc = "Find" },
    { "<leader>bj", "<cmd>BufferLineCyclePrev<cr>", desc = "Previous" },
    { "<leader>bk", "<cmd>BufferLineCycleNext<cr>", desc = "Next" },
    { "<leader>bp", "<cmd>BufferLineTogglePin<cr>", desc = "Pin" },
    { "<leader>be", "<cmd>BufferLinePickClose<cr>", desc = "Pick which buffer to close" },
    { "<leader>bW", "<cmd>noautocmd w<cr>", desc = "Save without formatting (noautocmd)" },
    { "<leader>bD", "<cmd>BufferLineSortByDirectory<cr>", desc = "Sort by directory" },
    { "<leader>bL", "<cmd>BufferLineSortByExtension<cr>", desc = "Sort by language" },
})