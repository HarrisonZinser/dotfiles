local M = {}

-- Buffer names must be unique, so add " (2)", " (3)", ... when one is taken.
local function unique_name(name)
  local candidate, n = name, 1
  while vim.fn.bufexists(candidate) == 1 do
    n = n + 1
    candidate = ("%s (%d)"):format(name, n)
  end
  return candidate
end

---Open text in a new scratch buffer in the current window.
---The buffer has no file, no swap file, and is wiped when hidden.
---@param text string|string[]
---@param opts? { ft?: string, title?: string }
---@return integer bufnr
function M.open(text, opts)
  opts = opts or {}
  local lines = type(text) == "table" and text or vim.split(text, "\n")

  vim.cmd.enew()
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = opts.ft or "text"
  vim.api.nvim_buf_set_name(buf, unique_name("scratch://" .. vim.trim(opts.title or "scratch")))
  return buf
end

---Picker action: close the picker and open the selected item's text preview
---(item.preview.text / item.preview.ft) in a scratch buffer.
---Works for pickers whose items carry their own preview text, such as
---notifications, commands, keymaps, autocmds and highlights.
---@param picker snacks.Picker
---@param item? snacks.picker.Item
---@param opts? { title?: string, ft?: string }
function M.preview_to_scratch(picker, item, opts)
  opts = opts or {}
  local preview = item and item.preview
  if not (preview and preview.text) then
    vim.notify("This item has no text preview to open", vim.log.levels.WARN)
    return
  end
  picker:close()
  M.open(preview.text, {
    ft = opts.ft or preview.ft,
    title = opts.title or picker.opts.source or "picker",
  })
end

return M
