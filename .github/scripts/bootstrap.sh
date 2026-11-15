#!/bin/sh
# CI helper (.github/workflows/startup.yml), not part of the normal setup: on a
# real machine nvim installs all of this by itself on first start.
# Installs everything nvim needs, headless, without opening the UI:
# plugins at the versions in lazy-lock.json, Mason tools, debug adapters,
# treesitter parsers. Ends with a check that nothing is missing (exit 1 if so).
# System prerequisites (git, gcc, tree-sitter CLI, node, ...) must already be
# installed, see lua/spuxy/README.md "Requirements".
set -eu
DIR=$(cd "$(dirname "$0")" && pwd)

echo "==> plugins (lazy-lock.json)"
nvim --headless "+Lazy! restore" +qa

echo "==> Mason tools (LSP servers, formatters, linters)"
nvim --headless "+MasonToolsInstallSync" +qa

# :MasonInstall blocks in headless mode. nvim-dap is not loaded here on purpose:
# its config starts mason-nvim-dap's own async install, which would race this one.
echo "==> Mason debug adapters"
nvim --headless "+lua local r = require('mason-registry') local todo = vim.tbl_filter(function(p) return not r.is_installed(p) end, require('spuxy.defaults.tools').debuggers) if #todo > 0 then vim.cmd('MasonInstall ' .. table.concat(todo, ' ')) end" +qa

echo "==> treesitter parsers"
nvim --headless \
  "+lua local ok = require('nvim-treesitter').install(require('spuxy.defaults.tools').treesitter):wait(600000) if not ok then vim.cmd.cquit(1) end" \
  +qa

echo "==> verify"
nvim --headless "+luafile $DIR/verify.lua"

echo "==> done. Startup check: .github/scripts/check.sh"
