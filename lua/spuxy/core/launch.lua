-- Collects plugin spec modules imported from init.lua (no globals).
local M = { specs = {} }

function M.spec(item)
  table.insert(M.specs, { import = item })
end

return M
