local defaults = require("spuxy.defaults.tools")

local M = {
	"mason-org/mason-lspconfig.nvim",
	dependencies = {
		"mason-org/mason.nvim",
		"WhoIsSethDaniel/mason-tool-installer.nvim"
	},
  config = function ()
    -- Flatten linters and formatters into single arrays
    local function flatten(t)
      local result = {}
      for _, v in pairs(t) do
        if type(v) == "table" then
          for _, item in ipairs(v) do
            table.insert(result, item)
          end
        else
          table.insert(result, v)
        end
      end
      return result
    end

    local all_formatters = flatten(defaults.formatters)
    local all_linters = flatten(defaults.linters)

    -- Combine all tools
    local all_tools = vim.list_extend(
      vim.list_extend(vim.deepcopy(defaults.lsp_servers), all_formatters),
      all_linters
    )

    -- Tools not provided by the Mason registry (installed via rustup etc.), and dedupe
    local not_in_mason = { rustfmt = true }
    local seen, tools = {}, {}
    for _, tool in ipairs(all_tools) do
      if not seen[tool] and not not_in_mason[tool] then
        seen[tool] = true
        table.insert(tools, tool)
      end
    end

    require("mason-tool-installer").setup({
      ensure_installed = tools,
      auto_update = false,
      run_on_start = true,
    })

    require("mason-lspconfig").setup({
      ensure_installed = defaults.lsp_servers,
      -- snyk is installed as a CLI tool; don't auto-start its LSP (needs auth)
      -- plus servers turned off on this machine (vim.g.spuxy_lsp_disabled, lua/spuxy/local.lua)
      automatic_enable = {
        exclude = vim.list_extend({ "snyk_ls" }, vim.g.spuxy_lsp_disabled or {}),
      },
    })
  end
}

return M
