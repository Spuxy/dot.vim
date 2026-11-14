local M = {
	"someone-stole-my-name/yaml-companion.nvim",
	dependencies = {
		{ "neovim/nvim-lspconfig" },
		{ "nvim-lua/plenary.nvim" },
		{ "nvim-telescope/telescope.nvim" },
	},
}

function M.config()
	require("spuxy.lsp.yaml.compat")
	require("telescope").load_extension("yaml_schema")
	local cfg = require("yaml-companion").setup({
		schemas = {
			{
				name = "Kubernetes 1.30.0",
				uri = "https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/v1.30.0-standalone-strict/all.json",
			},
		},
	})
	-- yaml-companion (unmaintained) uses deprecated `client.notify`; use the method form
	cfg.on_init = function(client)
		-- removed in Neovim 0.12, still called by yaml-companion when switching schemas
		client.workspace_did_change_configuration = function(settings)
			client:notify("workspace/didChangeConfiguration", { settings = settings })
		end
		client:notify("yaml/supportSchemaSelection", { {} })
		return true
	end
	vim.lsp.config("yamlls", cfg)
	vim.lsp.enable("yamlls")
end

return M
