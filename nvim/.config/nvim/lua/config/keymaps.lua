-- General keymaps. Plugin keymaps live with their plugin spec, LSP keymaps in
-- `config/lsp.lua`, and the `<Leader>u` toggles in `config/toggles.lua`.
local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

-- Basics
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", "Move cursor down", { expr = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", "Move cursor up", { expr = true })
map("n", "<Leader>w", "<Cmd>w<CR>", "Save")
map("n", "<Leader>q", "<Cmd>confirm q<CR>", "Quit window")
map("n", "<Leader>Q", "<Cmd>confirm qall<CR>", "Exit Neovim")
map("n", "<Leader>n", "<Cmd>enew<CR>", "New file")
map("n", "<C-S>", "<Cmd>silent! update! | redraw<CR>", "Force write")
map("n", "<C-Q>", "<Cmd>q!<CR>", "Force quit")
map("n", "|", "<Cmd>vsplit<CR>", "Vertical split")
map("n", "\\", "<Cmd>split<CR>", "Horizontal split")
map("x", "<Tab>", ">gv", "Indent line")
map("x", "<S-Tab>", "<gv", "Unindent line")

-- Incremental selection, on top of Neovim's built-in `an` and `in`
map("n", "gnn", "van", "Start selecting nodes", { remap = true })
map("x", "grn", "an", "Grow selection to the parent node", { remap = true })
map("x", "grm", "in", "Shrink selection to the child node", { remap = true })

-- Comments
map("n", "<Leader>/", "gcc", "Toggle comment line", { remap = true })
map("x", "<Leader>/", "gc", "Toggle comment", { remap = true })
map("n", "gco", "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", "Add comment below")
map("n", "gcO", "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", "Add comment above")

-- Tabs and lists
map("n", "]t", function() vim.cmd.tabnext() end, "Next tab")
map("n", "[t", function() vim.cmd.tabprevious() end, "Previous tab")
map("n", "<Leader>xq", "<Cmd>copen<CR>", "Quickfix list")
map("n", "<Leader>xl", "<Cmd>lopen<CR>", "Location list")

-- Diagnostics
map("n", "gl", function() vim.diagnostic.open_float() end, "Hover diagnostics")
map("n", "<Leader>ld", function() vim.diagnostic.open_float() end, "Hover diagnostics")
for key, severity in pairs { e = "ERROR", w = "WARN" } do
  local name = key == "e" and "error" or "warning"
  local function jump(dir)
    return function() vim.diagnostic.jump { count = dir * vim.v.count1, severity = vim.diagnostic.severity[severity] } end
  end
  map("n", "]" .. key, jump(1), "Next " .. name)
  map("n", "[" .. key, jump(-1), "Previous " .. name)
end

-- Comment folds
map("n", "<Leader>uk", function() require("doc_folds").toggle() end, "Toggle comment block folds")
map("n", "<Leader>uK", function() require("doc_folds").toggle_doc() end, "Toggle doc comment folds")

-- Terminal mode
map("t", "jk", [[<C-\><C-n>]], "Exit terminal mode")
for _, dir in ipairs { "h", "j", "k", "l" } do
  map("t", "<C-" .. dir .. ">", function()
    if vim.api.nvim_win_get_config(0).zindex then -- floating terminals get the key itself
      vim.api.nvim_feedkeys(vim.keycode("<C-" .. dir .. ">"), "n", false)
    else
      vim.cmd.wincmd(dir)
    end
  end, "Terminal window navigation " .. dir)
end

-- Plugin manager
map("n", "<Leader>pi", function() require("lazy").install() end, "Plugins install")
map("n", "<Leader>ps", function() require("lazy").home() end, "Plugins status")
map("n", "<Leader>pS", function() require("lazy").sync() end, "Plugins sync")
map("n", "<Leader>pu", function() require("lazy").check() end, "Plugins check updates")
map("n", "<Leader>pU", function() require("lazy").update() end, "Plugins update")
map("n", "<Leader>pa", function()
  require("lazy").update()
  vim.cmd.MasonToolsUpdate()
end, "Update plugins and Mason tools")
