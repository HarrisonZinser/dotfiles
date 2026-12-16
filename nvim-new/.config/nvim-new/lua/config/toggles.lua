-- `<Leader>u` toggles, called when snacks.nvim loads.
local M = {}

function M.setup()
  local Snacks = require "snacks"
  local function map(lhs, rhs, desc) vim.keymap.set("n", "<Leader>u" .. lhs, rhs, { desc = desc, silent = true }) end
  local function toggle(lhs, name, get, set)
    Snacks.toggle({ name = name, get = get, set = set }):map("<Leader>u" .. lhs)
  end
  local function global(lhs, name, var)
    toggle(lhs, name, function() return vim.g[var] ~= false end, function(on) vim.g[var] = on end)
  end
  local function buffer(lhs, name, var, fallback)
    toggle(lhs, name .. " (buffer)", function()
      local value = vim.b[var]
      if value == nil then return fallback == nil or vim.g[fallback] ~= false end
      return value
    end, function(on) vim.b[var] = on end)
  end

  -- Options
  Snacks.toggle.option("background", { off = "light", on = "dark", name = "dark background" }):map "<Leader>ub"
  Snacks.toggle.option("spell", { name = "spellcheck" }):map "<Leader>us"
  Snacks.toggle.option("wrap", { name = "wrap" }):map "<Leader>uw"
  Snacks.toggle.option("paste", { name = "paste mode" }):map "<Leader>up"
  Snacks.toggle.option("autochdir", { name = "autochdir" }):map "<Leader>uA"
  Snacks.toggle.option("conceallevel", { off = 0, on = 2, name = "conceal" }):map "<Leader>uS"
  Snacks.toggle.option("showtabline", { off = 0, on = 2, name = "tabline" }):map "<Leader>ut"
  Snacks.toggle.option("laststatus", { off = 0, on = 3, name = "statusline" }):map "<Leader>ul"
  Snacks.toggle.option("signcolumn", { off = "no", on = "yes", name = "sign column" }):map "<Leader>ug"
  Snacks.toggle.option("foldcolumn", { off = "0", on = "1", name = "fold column" }):map "<Leader>u>"

  map("n", function()
    local number, relative = vim.wo.number, vim.wo.relativenumber
    -- relative + absolute, absolute, off, relative only
    if number and relative then
      vim.wo.relativenumber = false
    elseif number then
      vim.wo.number = false
    elseif not relative then
      vim.wo.relativenumber = true
    else
      vim.wo.number = true
    end
  end, "Change line numbering")
  map("i", function()
    vim.ui.input({ prompt = "Indent (>0 spaces, <=0 tabs): " }, function(input)
      local indent = tonumber(input)
      if not indent or indent == 0 then return end
      vim.bo.expandtab = indent > 0
      indent = math.abs(indent)
      vim.bo.tabstop, vim.bo.softtabstop, vim.bo.shiftwidth = indent, indent, indent
    end)
  end, "Change indent setting")

  -- Diagnostics
  Snacks.toggle.diagnostics():map "<Leader>ud"
  for lhs, key in pairs { v = "virtual_text", V = "virtual_lines" } do
    toggle(
      lhs,
      key:gsub("_", " "),
      function() return vim.diagnostic.config()[key] and true or false end,
      function(on) vim.diagnostic.config { [key] = on } end
    )
  end

  -- LSP and formatting
  global("F", "format on save (global)", "autoformat")
  buffer("f", "format on save", "autoformat", "autoformat")
  Snacks.toggle.inlay_hints({ name = "inlay hints (buffer)" }):map "<Leader>uh"
  toggle(
    "H",
    "inlay hints (global)",
    function() return vim.lsp.inlay_hint.is_enabled() end,
    function(on) vim.lsp.inlay_hint.enable(on) end
  )
  toggle(
    "L",
    "codelens",
    function() return vim.lsp.codelens.is_enabled() end,
    function(on) vim.lsp.codelens.enable(on) end
  )
  toggle(
    "Y",
    "semantic tokens (buffer)",
    function() return vim.lsp.semantic_tokens.is_enabled { bufnr = 0 } end,
    function(on) vim.lsp.semantic_tokens.enable(on, { bufnr = 0 }) end
  )
  toggle(
    "?",
    "automatic signature help",
    function() return require("blink.cmp.config").signature.enabled end,
    function(on) require("blink.cmp.config").signature.enabled = on end
  )

  -- Editing
  global("C", "completion (global)", "completion")
  buffer("c", "completion", "completion", "completion")
  toggle(
    "a",
    "autopairs",
    function() return not require("nvim-autopairs").state.disabled end,
    function(on) require("nvim-autopairs")[on and "enable" or "disable"]() end
  )
  Snacks.toggle.treesitter({ name = "treesitter highlight (buffer)" }):map "<Leader>uy"
  Snacks.toggle.indent():map "<Leader>u|"
  Snacks.toggle.zen():map "<Leader>uZ"
  toggle("u", "URL highlight", function() return vim.g.highlight_urls end, function(on)
    vim.g.highlight_urls = on
    vim.api.nvim_exec_autocmds("User", { pattern = "HighlightURLToggle", modeline = false })
  end)

  -- Notifications
  local notify
  toggle("N", "notifications", function() return notify == nil end, function(on)
    if on then
      vim.notify, notify = notify, nil
    else
      -- keep the message that says notifications are now off
      vim.schedule(function()
        notify, vim.notify = vim.notify, function() end
      end)
    end
  end)
  map("D", function() Snacks.notifier.hide() end, "Dismiss notifications")
end

return M
