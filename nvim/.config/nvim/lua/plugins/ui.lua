local icons = require "utils.icons"

--- Run `action` on a buffer picked from the bufferline.
local function pick_buffer(action)
  return function()
    require("bufferline.pick").choose_then(function(id) action(id) end)
  end
end

--- Sort the bufferline by a key function.
local function sort_by(key)
  return function()
    require("bufferline").sort_by(function(a, b) return key(a) < key(b) end)
  end
end

local function macro()
  local register = vim.fn.reg_recording()
  return register ~= "" and icons.MacroRecording .. " @" .. register or ""
end

---@type LazySpec
return {
  {
    "nvim-mini/mini.icons",
    lazy = true,
    opts = {},
    init = function()
      -- plugins that ask for nvim-web-devicons get mini.icons
      package.preload["nvim-web-devicons"] = function()
        require("mini.icons").mock_nvim_web_devicons()
        return package.loaded["nvim-web-devicons"]
      end
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-mini/mini.icons" },
    opts = function()
      local statusline = require "utils.statusline"
      local diagnostics = {
        error = icons.DiagnosticError .. " ",
        warn = icons.DiagnosticWarn .. " ",
        info = icons.DiagnosticInfo .. " ",
        hint = icons.DiagnosticHint .. " ",
      }
      local hidden = { "neo-tree", "aerial", "snacks_dashboard", "toggleterm", "qf", "dap-repl", "OverseerList" }
      return {
        options = {
          theme = "auto",
          globalstatus = true,
          section_separators = "",
          component_separators = "",
          disabled_filetypes = { winbar = hidden, statusline = {} },
          ignore_focus = {},
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { { "branch", icon = icons.GitBranch } },
          lualine_c = {
            { "filetype" },
            {
              "diff",
              symbols = {
                added = icons.GitAdd .. " ",
                modified = icons.GitChange .. " ",
                removed = icons.GitDelete .. " ",
              },
              source = function()
                local status = vim.b.gitsigns_status_dict
                return status and { added = status.added, modified = status.changed, removed = status.removed }
              end,
            },
            { "diagnostics", symbols = diagnostics },
          },
          lualine_x = {
            { macro, color = "WarningMsg" },
            { "%S" },
            { "searchcount" },
            { statusline.dap, icon = icons.Debugger },
            { "overseer" },
            { statusline.lsp_progress, color = "Comment" },
            { "lsp_status", icon = icons.ActiveLSP },
            { statusline.linters, icon = icons.Diagnostic },
            { statusline.treesitter, icon = icons.ActiveTS },
            { statusline.autoformat_off, icon = icons.DiagnosticWarn, color = "WarningMsg" },
            { statusline.unusual_file, color = "WarningMsg" },
          },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
        winbar = {
          lualine_c = {
            { "filename", path = 1, symbols = { modified = icons.FileModified, readonly = icons.FileReadOnly } },
            { "aerial", sep = "  " },
          },
        },
        inactive_winbar = { lualine_c = { { "filename", path = 1 } } },
      }
    end,
    config = function(_, opts)
      vim.o.showcmdloc = "statusline"
      require("lualine").setup(opts)
    end,
  },
  {
    "akinsho/bufferline.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-mini/mini.icons" },
    -- Tab-scoped buffers: each tabpage tracks the buffers opened in it in
    -- vim.t.bufs and the bufferline only shows those. Buffers opened in a throwaway tab (e.g.
    -- diffview) vanish from the bufferline when that tab closes. Set up in init so tracking
    -- starts before bufferline lazy loads.
    init = function()
      local function valid(b) return vim.api.nvim_buf_is_valid(b) and vim.bo[b].buflisted end
      local group = vim.api.nvim_create_augroup("tab_scoped_buffers", { clear = true })
      vim.t.bufs = vim.tbl_filter(valid, vim.api.nvim_list_bufs())
      vim.api.nvim_create_autocmd({ "BufAdd", "BufEnter", "TabNewEntered" }, {
        group = group,
        desc = "Add buffer to the current tab's buffer list",
        callback = function(args)
          local bufs = vim.t.bufs or {}
          if valid(args.buf) and not vim.tbl_contains(bufs, args.buf) then table.insert(bufs, args.buf) end
          vim.t.bufs = vim.tbl_filter(valid, bufs)
        end,
      })
      vim.api.nvim_create_autocmd("BufDelete", {
        group = group,
        desc = "Remove deleted buffer from every tab's buffer list",
        callback = function(args)
          for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
            local bufs = vim.t[tab].bufs
            if bufs then vim.t[tab].bufs = vim.tbl_filter(function(b) return b ~= args.buf end, bufs) end
          end
        end,
      })
    end,
    keys = {
      { "]b", function() require("bufferline").cycle(vim.v.count1) end, desc = "Next buffer" },
      { "[b", function() require("bufferline").cycle(-vim.v.count1) end, desc = "Previous buffer" },
      { ">b", function() require("bufferline").move(1) end, desc = "Move buffer tab right" },
      { "<b", function() require("bufferline").move(-1) end, desc = "Move buffer tab left" },
      {
        "<Leader>bb",
        pick_buffer(function(id) vim.api.nvim_win_set_buf(0, id) end),
        desc = "Select buffer from tabline",
      },
      {
        "<Leader>bd",
        pick_buffer(function(id) require("snacks").bufdelete(id) end),
        desc = "Close buffer from tabline",
      },
      {
        "<Leader>b\\",
        pick_buffer(function(id)
          vim.cmd.split()
          vim.api.nvim_win_set_buf(0, id)
        end),
        desc = "Horizontal split buffer from tabline",
      },
      {
        "<Leader>b|",
        pick_buffer(function(id)
          vim.cmd.vsplit()
          vim.api.nvim_win_set_buf(0, id)
        end),
        desc = "Vertical split buffer from tabline",
      },
      { "<Leader>bl", "<Cmd>BufferLineCloseLeft<CR>", desc = "Close all buffers to the left" },
      { "<Leader>br", "<Cmd>BufferLineCloseRight<CR>", desc = "Close all buffers to the right" },
      { "<Leader>bse", "<Cmd>BufferLineSortByExtension<CR>", desc = "By extension" },
      { "<Leader>bsr", "<Cmd>BufferLineSortByRelativeDirectory<CR>", desc = "By relative path" },
      { "<Leader>bsp", sort_by(function(buf) return buf.path end), desc = "By full path" },
      { "<Leader>bsi", sort_by(function(buf) return buf.id end), desc = "By buffer number" },
      {
        "<Leader>bsm",
        sort_by(function(buf) return -(vim.fn.getbufinfo(buf.id)[1] or { lastused = 0 }).lastused end),
        desc = "By last used",
      },
    },
    opts = {
      options = {
        always_show_bufferline = true,
        -- Only show buffers belonging to the current tab (see init above)
        custom_filter = function(bufnr)
          local bufs = vim.t.bufs
          return not bufs or vim.tbl_contains(bufs, bufnr)
        end,
        close_command = function(id) require("snacks").bufdelete(id) end,
        right_mouse_command = function(id) require("snacks").bufdelete(id) end,
        diagnostics = "nvim_lsp",
        diagnostics_indicator = function(_, _, count)
          return (count.error and icons.DiagnosticError .. " " .. count.error .. " " or "")
            .. (count.warning and icons.DiagnosticWarn .. " " .. count.warning or "")
        end,
        offsets = {
          { filetype = "neo-tree", text = "", highlight = "NeoTreeNormal", separator = true },
          { filetype = "aerial", text = "", separator = true },
        },
      },
    },
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      icons = { group = "", rules = false, separator = "-" },
      spec = {
        { "<Leader>b", group = icons.Tab .. " Buffers" },
        { "<Leader>bs", group = icons.Sort .. " Sort buffers" },
        { "<Leader>d", group = icons.Debugger .. " Debugger", mode = { "n", "x" } },
        { "<Leader>f", group = icons.Search .. " Find" },
        { "<Leader>g", group = icons.Git .. " Git", mode = { "n", "x" } },
        { "<Leader>gD", group = "Diffview" },
        { "<Leader>gv", group = "Git signs base" },
        { "<Leader>l", group = icons.ActiveLSP .. " Language tools", mode = { "n", "x" } },
        { "<Leader>M", group = icons.Overseer .. " Overseer" },
        { "<Leader>p", group = icons.Package .. " Packages" },
        { "<Leader>s", group = icons.Terminal .. " Send to terminal", mode = { "n", "x" } },
        { "<Leader>S", group = icons.Session .. " Session" },
        { "<Leader>t", group = icons.Terminal .. " Terminal" },
        { "<Leader>u", group = icons.Window .. " UI/UX" },
        { "<Leader>x", group = icons.List .. " Quickfix/Lists" },
      },
    },
  },
  {
    "brenoprata10/nvim-highlight-colors",
    event = { "BufReadPost", "BufNewFile", "InsertEnter" },
    cmd = "HighlightColors",
    keys = { { "<Leader>uz", "<Cmd>HighlightColors Toggle<CR>", desc = "Toggle color highlight" } },
    opts = {
      enable_named_colors = false,
      virtual_symbol = "󱓻",
      exclude_buffer = function(bufnr)
        local buffers = require "utils.buffers"
        return buffers.is_large(bufnr) or not buffers.is_valid(bufnr)
      end,
    },
  },
}
