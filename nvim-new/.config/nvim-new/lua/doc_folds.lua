-- Toggle folds on comment blocks (for example Rust `///` doc comments).
--
-- The folds come from the LSP "comment" fold ranges (rust-analyzer sends one for
-- each run of 2 or more comment lines of the same kind). Neovim has no "open by
-- kind", so open scans for comment runs and opens only the closed folds that
-- start on them. Folds that you close by hand on other code stay closed.

local M = {}

local ANY_COMMENT = "^%s*//"
local DOC_COMMENT = "^%s*//[/!]"

--- Find each run of consecutive lines that match a pattern.
---@param bufnr integer
---@param pattern string Lua pattern for one line of the run
---@return {[1]: integer, [2]: integer}[] runs start and end line numbers (1-based)
local function find_runs(bufnr, pattern)
  local runs = {}
  local start = nil
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  for idx, line in ipairs(lines) do
    if line:match(pattern) then
      start = start or idx
    elseif start then
      table.insert(runs, { start, idx - 1 })
      start = nil
    end
  end
  if start then table.insert(runs, { start, #lines }) end
  return runs
end

--- Open each closed fold that starts on the first line of a matching run.
---@param bufnr integer
---@param pattern string
local function open_runs(bufnr, pattern)
  for _, run in ipairs(find_runs(bufnr, pattern)) do
    if vim.fn.foldclosed(run[1]) == run[1] then vim.cmd(run[1] .. "foldopen") end
  end
end

--- Close the fold of each matching run. A fold that does not cover exactly the
--- run (so it is not the comment fold) is opened again.
---@param bufnr integer
---@param pattern string
local function close_runs(bufnr, pattern)
  for _, run in ipairs(find_runs(bufnr, pattern)) do
    local first, last = run[1], run[2]
    if last > first and vim.fn.foldlevel(first) > 0 and vim.fn.foldclosed(first) == -1 then
      vim.cmd(first .. "foldclose")
      if vim.fn.foldclosed(first) ~= first or vim.fn.foldclosedend(first) ~= last then
        vim.cmd(first .. "foldopen")
      end
    end
  end
end

--- Check that an LSP folding provider is attached to the buffer.
---@param bufnr integer
---@return boolean
local function has_fold_provider(bufnr)
  if #vim.lsp.get_clients { bufnr = bufnr, method = "textDocument/foldingRange" } > 0 then return true end
  vim.notify("No LSP folding provider for this buffer (is rust-analyzer ready?)", vim.log.levels.WARN)
  return false
end

--- Toggle the folds of all comment blocks (`//`, `///`, `//!`) in the current window.
function M.toggle()
  local bufnr = vim.api.nvim_get_current_buf()
  if not has_fold_provider(bufnr) then return end

  if vim.b[bufnr].comment_folds_closed then
    open_runs(bufnr, ANY_COMMENT)
    vim.b[bufnr].comment_folds_closed = false
  else
    vim.lsp.foldclose "comment"
    vim.b[bufnr].comment_folds_closed = true
  end
end

--- Toggle the folds of doc comment blocks (`///`, `//!`) only in the current window.
function M.toggle_doc()
  local bufnr = vim.api.nvim_get_current_buf()
  if not has_fold_provider(bufnr) then return end

  if vim.b[bufnr].doc_folds_closed then
    open_runs(bufnr, DOC_COMMENT)
    vim.b[bufnr].doc_folds_closed = false
  else
    close_runs(bufnr, DOC_COMMENT)
    vim.b[bufnr].doc_folds_closed = true
  end
end

return M
