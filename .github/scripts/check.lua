-- Headless smoke test, loaded by .github/scripts/check.sh:
--   nvim --headless <file> +"luafile .github/scripts/check.lua"
-- Waits until plugins, LSP and linters have settled, then writes every error
-- and warning (from :messages and the snacks notifier) to $NVIM_CHECK_OUT and
-- exits with 1 if there were any.
local wait_ms = tonumber(vim.env.NVIM_CHECK_WAIT or "") or 6000

-- Known noise, not a config problem.
local ignore = {
  "E1568", -- headless/pty does not answer the background colour query
  "Copilot", -- copilot server download / not signed in
}

local function ignored(line)
  for _, pat in ipairs(ignore) do
    if line:find(pat, 1, true) then
      return true
    end
  end
  return false
end

local function is_problem(line)
  return line:find("E%d+:") or line:find("[Ee]rror") or line:find("stack traceback")
    or line:find("[Ff]ailed") or line:find("[Ww]arn")
end

vim.defer_fn(function()
  local problems = {}
  local msgs = vim.api.nvim_exec2("messages", { output = true }).output
  for line in msgs:gmatch("[^\n]+") do
    if is_problem(line) and not ignored(line) then
      table.insert(problems, line)
    end
  end

  local ok, hist = pcall(function()
    return Snacks.notifier.get_history()
  end)
  if ok and hist then
    for _, n in ipairs(hist) do
      local level = type(n.level) == "number" and n.level or vim.log.levels[tostring(n.level):upper()] or 0
      local msg = tostring(n.msg)
      if level >= vim.log.levels.WARN and not ignored(msg) then
        table.insert(problems, "[notify " .. tostring(n.level) .. "] " .. msg)
      end
    end
  end

  -- Since 0.12 an invalid server config (e.g. binary not installed) only goes to
  -- lsp.log, never to :messages. Read what this run appended to it.
  local offset = tonumber(vim.env.NVIM_CHECK_LSPLOG_OFFSET or "")
  local log = offset and io.open(vim.lsp.log.get_filename(), "r")
  if log then
    log:seek("set", offset)
    local seen = {}
    for line in log:lines() do
      if line:find('invalid "[%w_]+" config') or line:find("[Ss]pawning language server") then
        local msg = line:gsub("^[^\t]*\t", "") -- drop "[ERROR][time] file:line"
        if not seen[msg] then
          seen[msg] = true
          table.insert(problems, "[lsp.log] " .. msg)
        end
      end
    end
    log:close()
  end

  local f = assert(io.open(assert(vim.env.NVIM_CHECK_OUT, "NVIM_CHECK_OUT not set"), "w"))
  f:write(table.concat(problems, "\n"))
  f:close()
  vim.cmd(#problems > 0 and "cquit 1" or "qall!")
end, wait_ms)
