-- Shims for yaml-companion.nvim (unmaintained) which still calls LSP APIs
-- deprecated in Neovim 0.11+. Must be loaded before require("yaml-companion").setup().
local util = require("yaml-companion.lsp.util")
local log = require("yaml-companion.log")

util.get_client = function(bufnr)
  return vim.lsp.get_clients({ name = "yamlls", bufnr = bufnr })[1]
end

util.request_sync = function(bufnr, method)
  local client = util.get_client(bufnr)
  if not client then
    return
  end
  local response, err = client:request_sync(method, { vim.uri_from_bufnr(bufnr) }, 5000, bufnr)
  if err then
    log.fmt_error("bufnr=%d error=%s", bufnr, err)
  end
  if response and response.err then
    log.fmt_error("bufnr=%d error=%s", bufnr, response.err)
  end
  return response
end

require("yaml-companion.lsp.handler").store_initialized = function(_, _, req, _)
  local client_id = req.client_id
  local yc = require("yaml-companion")
  yc.ctx.initialized_client_ids[client_id] = true
  local client = vim.lsp.get_client_by_id(client_id)
  if not client then
    return
  end
  for bufnr in pairs(client.attached_buffers) do
    yc.ctx.autodiscover(bufnr, client)
  end
end
