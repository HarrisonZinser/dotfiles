local opt = vim.opt

opt.backspace:append "nostop" -- don't stop backspace at insert
opt.breakindent = true
opt.clipboard = "unnamedplus"
opt.cmdheight = 0 -- hide command line unless needed
opt.completeopt = { "menu", "menuone", "noselect" }
opt.confirm = true -- ask to save instead of failing
opt.copyindent = true
opt.cursorline = true
opt.diffopt:append { "algorithm:histogram", "linematch:60" }
opt.expandtab = true
opt.exrc = true -- per-project .nvim.lua (with Neovim trust prompt)
opt.fillchars = {
  diff = "╱",
  fold = "·",
  foldopen = "▾",
  foldclose = "▸",
  eob = " ",
}
opt.ignorecase = true
opt.infercase = true
opt.jumpoptions = {}
opt.laststatus = 3 -- global statusline
opt.linebreak = true
opt.mouse = "a"
opt.number = true
opt.preserveindent = true
opt.pumheight = 10
opt.relativenumber = true
opt.shiftround = true
opt.shiftwidth = 0 -- follow 'tabstop'
opt.shortmess:append { s = true, I = true, c = true, C = true }
opt.showmode = false
opt.showtabline = 2
opt.signcolumn = "yes"
opt.smartcase = true
opt.splitbelow = true
opt.splitright = true
opt.tabclose = "uselast"
opt.tabstop = 2
opt.termguicolors = true
opt.timeoutlen = 500
opt.title = true
opt.undofile = true
opt.updatetime = 300
opt.virtualedit = "block"
opt.wrap = false
opt.writebackup = false

-- Folds: LSP, then treesitter, then indent (see lua/utils/folds.lua)
opt.foldcolumn = "1"
opt.foldexpr = "v:lua.require'utils.folds'.foldexpr()"
opt.foldlevel = 99
opt.foldmethod = "expr"
opt.foldtext = ""

vim.g.markdown_recommended_style = 0

local icons = require "utils.icons"
local severity = vim.diagnostic.severity
vim.diagnostic.config {
  virtual_text = true,
  underline = true,
  severity_sort = true,
  update_in_insert = false,
  float = { focused = false, style = "minimal", border = "rounded", source = true, header = "", prefix = "" },
  jump = {
    on_jump = function(_, bufnr) vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor", focus = false } end,
  },
  signs = {
    text = {
      [severity.ERROR] = icons.DiagnosticError,
      [severity.WARN] = icons.DiagnosticWarn,
      [severity.INFO] = icons.DiagnosticInfo,
      [severity.HINT] = icons.DiagnosticHint,
    },
  },
}
