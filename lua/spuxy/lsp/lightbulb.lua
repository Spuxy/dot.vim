-- Code-action lightbulb as virtual text at the end of the cursor line.
-- Replaces lspsaga's lightbulb: lspsaga asks every client with buf_request and
-- the last answer wins, so a server with no actions (e.g. harper_ls) hid the
-- bulb that lua_ls/gopls had just shown. Here all answers are merged.
local M = {}

local ns = vim.api.nvim_create_namespace("spuxy.lightbulb")
local icon = "💡"
local timer = assert(vim.uv.new_timer())
local seq = 0 -- drops answers to requests that are no longer current

local function clear(buf)
  if vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

local function lsp_diagnostics(buf, row)
  local out = {}
  for _, d in ipairs(vim.diagnostic.get(buf, { lnum = row })) do
    local lsp = d.user_data and d.user_data.lsp
    if lsp then
      out[#out + 1] = lsp
    end
  end
  return out
end

-- no bulb in prose (marksman offers a table-of-contents action on every heading)
local skip_ft = { markdown = true }

local function refresh(buf)
  if buf ~= vim.api.nvim_get_current_buf() or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  if skip_ft[vim.bo[buf].filetype] then
    return
  end
  if #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/codeAction" }) == 0 then
    return
  end
  seq = seq + 1
  local my_seq = seq
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local client = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/codeAction" })[1]
  local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
  params.context = { diagnostics = lsp_diagnostics(buf, row), triggerKind = 2 }

  vim.lsp.buf_request_all(buf, "textDocument/codeAction", params, function(results)
    if my_seq ~= seq or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    clear(buf)
    for _, res in pairs(results) do
      if res.result and #res.result > 0 then
        vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
          virt_text = { { icon, "DiagnosticSignHint" } },
          virt_text_pos = "eol",
          priority = 1, -- before the diagnostic virtual text
          hl_mode = "combine",
        })
        return
      end
    end
  end)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("spuxy.lightbulb", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI", "LspAttach" }, {
    group = group,
    callback = function(args)
      timer:stop()
      timer:start(50, 0, vim.schedule_wrap(function()
        refresh(args.buf)
      end))
    end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
    group = group,
    callback = function(args)
      seq = seq + 1
      clear(args.buf)
    end,
  })
end

return M
