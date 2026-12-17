-- Fold expression that uses LSP ranges if a server provides them, then
-- treesitter, then indentation.
local M = {}

local has_parser = {}

vim.api.nvim_create_autocmd({ "FileType", "BufDelete" }, {
  group = vim.api.nvim_create_augroup("folds_parser_cache", { clear = true }),
  callback = function(args) has_parser[args.buf] = nil end,
})

function M.foldexpr()
  local bufnr, lnum = vim.api.nvim_get_current_buf(), vim.v.lnum
  if not vim.bo[bufnr].buflisted then return "0" end
  if vim.b[bufnr].lsp_folds then return vim.lsp.foldexpr(lnum) end
  if has_parser[bufnr] == nil then
    local ok, parser = pcall(vim.treesitter.get_parser, bufnr, nil, { error = false })
    has_parser[bufnr] = ok and parser ~= nil and not require("utils.buffers").is_large(bufnr)
  end
  if has_parser[bufnr] then return vim.treesitter.foldexpr(lnum) end
  if vim.fn.getline(lnum):match "^%s*$" then return "=" end
  return math.floor(vim.fn.indent(lnum) / vim.fn.shiftwidth())
end

return M
