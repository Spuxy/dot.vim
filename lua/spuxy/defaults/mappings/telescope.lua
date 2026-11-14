local actions = require("telescope.actions")

local M = {
    default = {
        i = {
            ["<C-n>"] = actions.cycle_history_next,
            ["<C-p>"] = actions.cycle_history_prev,

            ["<C-u>"] = actions.preview_scrolling_up,
            ["<C-d>"] = actions.preview_scrolling_down,

            ["<C-j>"] = actions.move_selection_next,
            ["<C-k>"] = actions.move_selection_previous,

            ["<Tab>"]   = actions.toggle_selection + actions.move_selection_worse,
            ["<S-Tab>"] = actions.toggle_selection + actions.move_selection_better,

            ["<CR>"]  = actions.select_default,
            ["<C-v>"] = actions.select_vertical,
            ["<C-h>"] = actions.select_horizontal,
            ["<C-t>"] = actions.select_tab,
            ["<C-?>"] = actions.which_key,
            ["<C-c>"] = actions.close,

            ["<C-q>"] = function(...)
              actions.smart_send_to_qflist(...)
              actions.open_qflist(...)
            end,
        },
        n = {
            ["<esc>"] = actions.close,
            ["<C-c>"] = actions.close,
            ["j"]     = actions.move_selection_next,
            ["k"]     = actions.move_selection_previous,
            ["q"]     = actions.close,

            ["<C-q>"] = function(...)
              actions.smart_send_to_qflist(...)
              actions.open_qflist(...)
            end,
        },
    },

    buffer = {
        i = { ["<C-d>"] = actions.delete_buffer },
        n = { ["dd"]    = actions.delete_buffer },
    },
}
return M
