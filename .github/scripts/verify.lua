-- Run by .github/scripts/bootstrap.sh as the last step:
--   nvim --headless +"luafile .github/scripts/verify.lua"
-- Exits 1 and lists what is missing if any Mason package or treesitter parser
-- from lua/spuxy/defaults/tools.lua is not installed.
local tools = require("spuxy.defaults.tools")
local registry = require("mason-registry")
local to_package = require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
local not_in_mason = { rustfmt = true } -- same list as lsp/mason-lspconfig.lua

local missing = {}
local function check_pkg(name)
  local pkg = to_package[name] or name
  if not not_in_mason[name] and not registry.is_installed(pkg) then
    table.insert(missing, "mason: " .. pkg)
  end
end

for _, s in ipairs(tools.lsp_servers) do check_pkg(s) end
for _, group in ipairs({ tools.formatters, tools.linters }) do
  for _, list in pairs(group) do
    for _, t in ipairs(list) do check_pkg(t) end
  end
end
for _, d in ipairs(tools.debuggers) do check_pkg(d) end

local parsers = require("nvim-treesitter").get_installed()
for _, p in ipairs(tools.treesitter) do
  if not vim.list_contains(parsers, p) then
    table.insert(missing, "parser: " .. p)
  end
end

if #missing > 0 then
  io.stdout:write("missing:\n  " .. table.concat(missing, "\n  ") .. "\n")
  -- Show why: Mason's log lines about the missing packages
  local log = vim.fn.stdpath("log") .. "/mason.log"
  if vim.uv.fs_stat(log) then
    for _, line in ipairs(vim.fn.readfile(log)) do
      for _, m in ipairs(missing) do
        local name = m:match("^mason: (.+)$")
        if name and line:find(name, 1, true) then
          io.stdout:write("  log: " .. line:sub(1, 400) .. "\n")
          break
        end
      end
    end
  end
  vim.cmd("cquit 1")
end
io.stdout:write("all tools and parsers installed\n")
vim.cmd("qall!")
