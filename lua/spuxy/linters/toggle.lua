-- Per-buffer linting switch (<leader>TL), shared by nvim-lint and the toggle.
-- "Linting" = nvim-lint linters + LSP servers that are linters (harper_ls, ltex_plus).
-- On by default in code, off by default in prose filetypes (markdown).
local M = {}

-- LSP servers that only lint (grammar, style); detached when linting is off
M.lint_clients = { harper_ls = true, ltex_plus = true }

-- filetypes where linting starts off
M.off_by_default = { markdown = true }

---@param buf? integer
function M.enabled(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local v = vim.b[buf].lint_enabled
  if v == nil then
    return not M.off_by_default[vim.bo[buf].filetype]
  end
  return v
end

-- Run nvim-lint on the current buffer if linting is on there.
function M.try_lint()
  if M.enabled(0) then
    require("lint").try_lint()
  end
end

local function attach_lint_clients(buf)
  for name in pairs(M.lint_clients) do
    local client = vim.lsp.get_clients({ name = name })[1]
    if client then
      vim.lsp.buf_attach_client(buf, client.id)
    else
      -- not running yet: re-enable so vim.lsp starts it for open buffers
      vim.lsp.enable(name, false)
      vim.lsp.enable(name, true)
    end
  end
end

-- Diagnostic namespace of a lint-only server? (nvim.lsp.<name>.<id>[.<pull>])
local function is_lint_ns(ns_id)
  local ns = vim.diagnostic.get_namespace(ns_id)
  local name = ns and ns.name or ""
  for client in pairs(M.lint_clients) do
    local prefix = "nvim.lsp." .. client .. "."
    if name:sub(1, #prefix) == prefix then
      return true
    end
  end
  return false
end

-- Detaching does not remove what a server already published, and a server
-- can still publish for the file afterwards, so clear its diagnostics here.
local function clear_lint_client_diagnostics(buf)
  for ns_id in pairs(vim.diagnostic.get_namespaces()) do
    if is_lint_ns(ns_id) then
      vim.diagnostic.reset(ns_id, buf)
    end
  end
end

local function detach_lint_clients(buf)
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
    if M.lint_clients[client.name] then
      vim.lsp.buf_detach_client(buf, client.id)
    end
  end
end

---@param buf? integer
---@param state boolean
function M.set(buf, state)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  vim.b[buf].lint_enabled = state
  if state then
    attach_lint_clients(buf)
    vim.api.nvim_buf_call(buf, M.try_lint)
  else
    detach_lint_clients(buf)
    clear_lint_client_diagnostics(buf)
    local lint = require("lint")
    for _, name in ipairs(lint.linters_by_ft[vim.bo[buf].filetype] or {}) do
      vim.diagnostic.reset(lint.get_namespace(name), buf)
    end
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("spuxy.linting", { clear = true })
  vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
    group = group,
    callback = M.try_lint,
  })
  -- a lint-only server attaching to a buffer where linting is off: detach it
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if client and M.lint_clients[client.name] and not M.enabled(args.buf) then
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(args.buf) then
            vim.lsp.buf_detach_client(args.buf, client.id)
          end
        end)
      end
    end,
  })
  -- linting off: drop anything a lint-only server publishes for the buffer
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = group,
    callback = function(args)
      if M.enabled(args.buf) then
        return
      end
      for _, d in ipairs(args.data.diagnostics or {}) do
        if is_lint_ns(d.namespace) then
          vim.schedule(function()
            if vim.api.nvim_buf_is_valid(args.buf) and not M.enabled(args.buf) then
              clear_lint_client_diagnostics(args.buf)
            end
          end)
          return
        end
      end
    end,
  })
end

return M
