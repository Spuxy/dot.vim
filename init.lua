require("spuxy.core.keymaps")
local spec = require("spuxy.core.launch").spec
require("spuxy.core.options")
require("spuxy.core.autocmds")

spec("spuxy.whichkey")

-- AI
spec("spuxy.ai.copilot")
spec("spuxy.ai.copilotchat")

-- UI
spec("spuxy.mini.icon") -- mocks nvim-web-devicons API via package.preload
-- noice removed: only used for cmdline popup cosmetics, all LSP/notify/signature
-- features were already disabled in favour of snacks + blink.cmp

-- Collections of Libs
spec("spuxy.snacks")

-- MISC
spec("spuxy.trouble")
spec("spuxy.mini.splitjoin")
spec("spuxy.auto-session")

-- Markdown
spec("spuxy.markdown")

-- COLORSCHEMES
spec("spuxy.colorschemes.tokyonight")

-- MOVEMENTS
spec("spuxy.mini.pairs")
spec("spuxy.telescope")
spec("spuxy.mini.surround")   -- ys/ds/cs keymaps
spec("spuxy.window-picker")
spec("spuxy.flash")
spec("spuxy.grug-far")
spec("spuxy.mini.align")
spec("spuxy.mini.move")
spec("spuxy.mini.bracketed")
spec("spuxy.mini.trailspace")
spec("spuxy.mini.hipatterns")
-- ufo removed: Neovim 0.12 has native vim.lsp.foldexpr() + vim.treesitter.foldexpr()
spec("spuxy.smart-splits")

-- FILESYSTEM
spec("spuxy.neotree")
spec("spuxy.oil")
spec("spuxy.lualine")

-- Projects manipulation
spec("spuxy.harpoon")

-- COMPLETIONS
spec("spuxy.completions.blink")
spec("spuxy.completions.lazydev")

-- TREESITTER
spec("spuxy.treesitter")
spec("spuxy.treesitter-textobjects")
spec("spuxy.treesitter-context")
spec("spuxy.rainbow")

-- LSP
spec("spuxy.bufferline")
spec("spuxy.lsp.lspconfig")
spec("spuxy.lsp.mason")
spec("spuxy.lsp.mason-lspconfig")
spec("spuxy.symbol-usage")
spec("spuxy.luasnip")
spec("spuxy.conform")

-- GIT
spec("spuxy.git.gitsigns")
spec("spuxy.git.neogit")
spec("spuxy.git.fugitive")

-- UI
spec("spuxy.bqf")
spec("spuxy.menu")
spec("spuxy.lspsaga")
spec("spuxy.todo-comments")
spec("spuxy.schemastore")

-- Debugging
spec("spuxy.neotest")
spec("spuxy.debug.dap")
spec("spuxy.debug.ui")
spec("spuxy.debug.telescope")
spec("spuxy.debug.virtual-text")
spec("spuxy.debug.mason")
spec("spuxy.debug.go.settings")
spec("spuxy.debug.python.settings")

-- Languages
spec("spuxy.lsp.go.go-nvim")
spec("spuxy.lsp.go.godoc")
spec("spuxy.lsp.c.clangd-nvim")

-- Kubernetes / Infrastructure
spec("spuxy.kustomize")

-- LINTERS
spec("spuxy.linters.nvim-lint")

-- Notes
spec("spuxy.obsidian")

-- Machine-specific tweaks (ADR-005): lua/spuxy/local.lua is gitignored.
-- Runs before lazy.nvim so plugin configs see the vim.g.spuxy_* values.
if vim.uv.fs_stat(vim.fn.stdpath("config") .. "/lua/spuxy/local.lua") then
  require("spuxy.local")
end

require("spuxy.lazy")

require("spuxy.core.functions")

local commands = require("spuxy.core.commands")
commands.load(commands.defaults)

require("spuxy.core.health")
