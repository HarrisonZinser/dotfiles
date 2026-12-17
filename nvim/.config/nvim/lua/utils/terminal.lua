local M = {}

local terminals = {}

--- Toggle a terminal that runs `cmd`. Each count gets its own terminal.
---@param cmd string
---@param opts table? toggleterm terminal options
function M.toggle(cmd, opts)
  local key = cmd .. ":" .. vim.v.count
  if not terminals[key] then
    terminals[key] = require("toggleterm.terminal").Terminal:new(vim.tbl_extend("force", {
      cmd = cmd,
      hidden = true,
      on_exit = function() terminals[key] = nil end,
    }, opts or {}))
  end
  terminals[key]:toggle()
end

return M
