-- Custom lualine components
local icons = require "utils.icons"

local M = {}

local MAX_PROGRESS_WIDTH = 50

--- Latest progress report per LSP client, cleared when its work ends.
---@type table<integer, {title?: string, message?: string, percentage?: integer}>
local progress = {}

vim.api.nvim_create_autocmd("LspProgress", {
  group = vim.api.nvim_create_augroup("user_statusline_lsp_progress", { clear = true }),
  desc = "Track LSP progress for the statusline",
  callback = function(args)
    local id, value = args.data.client_id, args.data.params.value
    if type(value) ~= "table" then return end
    if value.kind == "end" then
      progress[id] = nil
    else
      local prev = progress[id] or {}
      progress[id] = {
        title = value.title or prev.title,
        message = value.message,
        percentage = value.percentage,
      }
    end
    vim.schedule(function() pcall(function() require("lualine").refresh() end) end)
  end,
})

vim.api.nvim_create_autocmd("LspDetach", {
  group = vim.api.nvim_create_augroup("user_statusline_lsp_detach", { clear = true }),
  callback = function(args) progress[args.data.client_id] = nil end,
})

--- What the current buffer's language servers are doing, e.g. "clangd: indexing 3/120 (2%)".
function M.lsp_progress()
  for _, client in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
    local p = progress[client.id]
    if p then
      local parts = {}
      if p.title and p.title ~= "" then table.insert(parts, p.title) end
      if p.message and p.message ~= "" then table.insert(parts, p.message) end
      if p.percentage then table.insert(parts, "(" .. p.percentage .. "%)") end
      local text = client.name .. ": " .. table.concat(parts, " ")
      if vim.api.nvim_strwidth(text) > MAX_PROGRESS_WIDTH then
        text = vim.fn.strcharpart(text, 0, MAX_PROGRESS_WIDTH - 1) .. icons.Ellipsis
      end
      return (text:gsub("%%", "%%%%")) -- escape for statusline syntax
    end
  end
  return ""
end

--- Linters nvim-lint is running on the current buffer (set in plugins/formatting.lua).
function M.linters()
  local linters = vim.b.linters
  return linters and #linters > 0 and table.concat(linters, ", ") or ""
end

--- Whether Treesitter highlighting is active in the current buffer.
function M.treesitter() return vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] and "TS" or "" end

--- Warns when format on save is disabled for the current buffer.
function M.autoformat_off()
  if vim.bo.buftype ~= "" then return "" end
  local enabled = vim.b.autoformat
  if enabled == nil then enabled = vim.g.autoformat ~= false end
  return enabled and "" or "fmt off"
end

--- Status of the active debug session. Never loads nvim-dap itself.
function M.dap()
  local dap = package.loaded["dap"]
  return dap and dap.session() and dap.status() or ""
end

--- File format and encoding, only when they are not unix / utf-8.
function M.unusual_file()
  if vim.bo.buftype ~= "" then return "" end
  local parts = {}
  local encoding = vim.bo.fileencoding
  if encoding ~= "" and encoding ~= "utf-8" then table.insert(parts, encoding) end
  if vim.bo.bomb then table.insert(parts, "BOM") end
  if vim.bo.fileformat ~= "unix" then table.insert(parts, vim.bo.fileformat) end
  return table.concat(parts, " ")
end

return M
