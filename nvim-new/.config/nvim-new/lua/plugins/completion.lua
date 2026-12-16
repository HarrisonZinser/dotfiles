local function has_words_before()
  local line, col = unpack(vim.api.nvim_win_get_cursor(0))
  return col ~= 0 and vim.api.nvim_buf_get_lines(0, line - 1, line, true)[1]:sub(col, col):match "%s" == nil
end
local function cmdline() return vim.api.nvim_get_mode().mode == "c" end

local DAP_FILETYPES = { "dap-repl", "dapui_watches", "dapui_hover" }

local function kind_icon(ctx)
  local source = ctx.item.source_name
  local color = ctx.kind == "Color"
    and require("nvim-highlight-colors").format(
      type(ctx.item.documentation) == "table" and ctx.item.documentation.value or ctx.item.documentation or "",
      { kind = "Color" }
    )
  if color and color.abbr_hl_group then return color.abbr ~= "" and color.abbr or ctx.kind_icon, color.abbr_hl_group end
  if source == "Path" then
    return require("mini.icons").get(ctx.kind == "Folder" and "directory" or "file", ctx.label)
  elseif source == "LSP" or source == "Snippets" then
    return require("mini.icons").get("lsp", source == "LSP" and ctx.kind or "snippet")
  end
  return ctx.kind_icon, ctx.kind_hl
end

local WINHIGHLIGHT = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None"

---@type LazySpec
return {
  {
    "saghen/blink.cmp",
    version = "^1",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "L3MON4D3/LuaSnip", { "saghen/blink.compat", version = "*", opts = {} } },
    ---@module "blink.cmp"
    ---@type blink.cmp.Config
    opts = {
      enabled = function()
        if vim.bo.buftype == "prompt" and not vim.list_contains(DAP_FILETYPES, vim.bo.filetype) then return false end
        if vim.b.completion ~= nil then return vim.b.completion end
        return vim.g.completion ~= false
      end,
      snippets = { preset = "luasnip" },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
        per_filetype = {
          lua = { inherit_defaults = true, "lazydev" },
          ["dap-repl"] = { "dap" },
          dapui_watches = { "dap" },
          dapui_hover = { "dap" },
        },
        providers = {
          lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
          dap = { name = "dap", module = "blink.compat.source", score_offset = 100 },
        },
      },
      keymap = {
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<Up>"] = { "select_prev", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<C-N>"] = { "select_next", "show" },
        ["<C-P>"] = { "select_prev", "show" },
        ["<C-J>"] = { "select_next", "fallback" },
        ["<C-K>"] = { "select_prev", "fallback" },
        ["<C-U>"] = { "scroll_documentation_up", "fallback" },
        ["<C-D>"] = { "scroll_documentation_down", "fallback" },
        ["<C-e>"] = { "hide", "fallback" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = {
          "select_next",
          "snippet_forward",
          function(cmp)
            if has_words_before() or cmdline() then return cmp.show() end
          end,
          "fallback",
        },
        ["<S-Tab>"] = {
          "select_prev",
          "snippet_backward",
          function(cmp)
            if cmdline() then return cmp.show() end
          end,
          "fallback",
        },
      },
      fuzzy = { implementation = "prefer_rust" },
      completion = {
        list = { selection = { preselect = false, auto_insert = true } },
        menu = {
          auto_show = function(ctx) return ctx.mode ~= "cmdline" end,
          border = "rounded",
          winhighlight = WINHIGHLIGHT,
          draw = {
            treesitter = { "lsp" },
            components = {
              kind_icon = {
                text = function(ctx)
                  local icon = kind_icon(ctx)
                  return icon .. ctx.icon_gap
                end,
                highlight = function(ctx)
                  local _, hl = kind_icon(ctx)
                  return hl
                end,
              },
            },
          },
        },
        accept = { auto_brackets = { enabled = true } },
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 0,
          window = { border = "rounded", winhighlight = WINHIGHLIGHT },
        },
      },
      cmdline = {
        keymap = { ["<End>"] = { "hide", "fallback" } },
        completion = { ghost_text = { enabled = false } },
      },
      signature = { window = { border = "rounded", winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder" } },
    },
  },
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    lazy = true,
    build = vim.fn.has "win32" == 0 and "make install_jsregexp" or nil,
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      history = true,
      delete_check_events = "TextChanged",
      region_check_events = "CursorMoved",
    },
    config = function(_, opts)
      local luasnip = require "luasnip"
      luasnip.config.setup(opts)
      for _, loader in ipairs { "vscode", "snipmate", "lua" } do
        require("luasnip.loaders.from_" .. loader).lazy_load()
      end
    end,
  },
}
