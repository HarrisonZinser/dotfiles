local M = {}

local MAX_SIZE, MAX_LINES, MAX_AVG_LINE = 256 * 1024, 10000, 1000

--- A real, listed buffer (not a sidebar, float or prompt).
function M.is_valid(bufnr)
  bufnr = bufnr or 0
  return vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].buflisted
end

--- Large files get no treesitter, completion, indent guides or format on save.
--- The answer is decided once per buffer, when it is first loaded.
function M.is_large(bufnr)
  if not bufnr or bufnr == 0 then bufnr = vim.api.nvim_get_current_buf() end
  if not vim.api.nvim_buf_is_loaded(bufnr) then return false end
  local cached = vim.b[bufnr].large_buf
  if cached ~= nil then return cached end
  local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(bufnr))
  local size, lines = stat and stat.size or 0, vim.api.nvim_buf_line_count(bufnr)
  local large = size > MAX_SIZE or lines > MAX_LINES or size / lines > MAX_AVG_LINE
  vim.b[bufnr].large_buf = large
  return large
end

--- Should this buffer be saved in a session?
function M.is_restorable(bufnr)
  if not M.is_valid(bufnr) or vim.bo[bufnr].bufhidden ~= "" then return false end
  if vim.bo[bufnr].buftype == "" and vim.api.nvim_buf_get_name(bufnr) == "" then return false end
  return not vim.tbl_contains({ "gitcommit", "gitrebase" }, vim.bo[bufnr].filetype)
end

return M
