-- https://github.com/p00f/clangd_extensions.nvim
local M = {
	"p00f/clangd_extensions.nvim",
	ft = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
}

M.config = function()
	require("clangd_extensions").setup()
end

return M
