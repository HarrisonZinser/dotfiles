---@type LazySpec
return {
  { "nvim-lua/plenary.nvim", lazy = true },
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
      ts_config = { java = false },
      enabled = function(bufnr) return require("utils.buffers").is_valid(bufnr) end,
      fast_wrap = {
        map = "<M-e>",
        chars = { "{", "[", "(", '"', "'" },
        pattern = [=[[%'%"%)%>%]%)%}%,]]=],
        offset = 0,
        end_key = "$",
        keys = "qwertyuiopzxcvbnmasdfghjkl",
        check_comma = true,
        highlight = "PmenuSel",
        highlight_grey = "LineNr",
      },
    },
  },
  {
    "max397574/better-escape.nvim",
    event = "VeryLazy",
    opts = {
      timeout = 300,
      default_mappings = false,
      mappings = { i = { j = { k = "<Esc>", j = "<Esc>" } } },
    },
  },
  { "NMAC427/guess-indent.nvim", event = { "BufReadPre", "BufNewFile" }, cmd = "GuessIndent", opts = {} },
  {
    "RRethy/vim-illuminate",
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      { "]r", function() require("illuminate").goto_next_reference(false) end, desc = "Next reference" },
      { "[r", function() require("illuminate").goto_prev_reference(false) end, desc = "Previous reference" },
      {
        "<Leader>ur",
        function() require("illuminate").toggle_buf() end,
        desc = "Toggle reference highlighting (buffer)",
      },
      { "<Leader>uR", function() require("illuminate").toggle() end, desc = "Toggle reference highlighting (global)" },
    },
    opts = {
      delay = 200,
      min_count_to_highlight = 2,
      providers = { "lsp", "regex" }, -- its treesitter provider needs the old nvim-treesitter
      should_enable = function(bufnr)
        local buffers = require "utils.buffers"
        return buffers.is_valid(bufnr) and not buffers.is_large(bufnr)
      end,
    },
    config = function(_, opts) require("illuminate").configure(opts) end,
  },
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    cmd = { "TodoLocList", "TodoQuickFix" },
    keys = {
      { "]T", function() require("todo-comments").jump_next() end, desc = "Next TODO comment" },
      { "[T", function() require("todo-comments").jump_prev() end, desc = "Previous TODO comment" },
    },
    opts = {
      highlight = {
        -- the second pattern also matches ticket references: TODO (ABC-1234):
        pattern = { [[.*<(KEYWORDS)\s*:]], [[.*<((KEYWORDS)\s*\([^)]+\)):]] },
      },
    },
  },
  {
    "stevearc/aerial.nvim",
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      { "<Leader>lS", function() require("aerial").toggle() end, desc = "Symbols outline" },
      { "<Leader>ls", function() require("aerial").snacks_picker() end, desc = "Search symbols" },
    },
    opts = {
      attach_mode = "global",
      backends = { "lsp", "treesitter", "markdown", "man" },
      disable_max_lines = 10000,
      disable_max_size = 256 * 1024,
      layout = { min_width = 28 },
      show_guides = true,
      filter_kind = false,
      guides = { mid_item = "├ ", last_item = "└ ", nested_top = "│ ", whitespace = "  " },
      keymaps = {
        ["[y"] = "actions.prev",
        ["]y"] = "actions.next",
        ["[Y"] = "actions.prev_up",
        ["]Y"] = "actions.next_up",
        ["{"] = false,
        ["}"] = false,
        ["[["] = false,
        ["]]"] = false,
      },
      on_attach = function(bufnr)
        for lhs, action in pairs {
          ["]y"] = { "next", "Next symbol" },
          ["[y"] = { "prev", "Previous symbol" },
          ["]Y"] = { "next_up", "Next symbol upwards" },
          ["[Y"] = { "prev_up", "Previous symbol upwards" },
        } do
          vim.keymap.set(
            "n",
            lhs,
            function() require("aerial")[action[1]](vim.v.count1) end,
            { buffer = bufnr, desc = action[2] }
          )
        end
      end,
    },
  },
  {
    "stevearc/resession.nvim",
    lazy = true,
    init = function()
      vim.api.nvim_create_autocmd("VimLeavePre", {
        group = vim.api.nvim_create_augroup("user_session_save", { clear = true }),
        desc = "Save session on close",
        callback = function()
          if not vim.iter(vim.api.nvim_list_bufs()):any(require("utils.buffers").is_restorable) then return end
          local resession = require "resession"
          resession.save("Last Session", { notify = false })
          resession.save(vim.fn.getcwd(), { dir = "dirsession", notify = false })
        end,
      })
    end,
    keys = {
      { "<Leader>Sl", function() require("resession").load "Last Session" end, desc = "Load last session" },
      { "<Leader>Ss", function() require("resession").save() end, desc = "Save this session" },
      {
        "<Leader>SS",
        function() require("resession").save(vim.fn.getcwd(), { dir = "dirsession" }) end,
        desc = "Save this dirsession",
      },
      { "<Leader>St", function() require("resession").save_tab() end, desc = "Save this tab's session" },
      { "<Leader>Sd", function() require("resession").delete() end, desc = "Delete a session" },
      {
        "<Leader>SD",
        function() require("resession").delete(nil, { dir = "dirsession" }) end,
        desc = "Delete a dirsession",
      },
      { "<Leader>Sf", function() require("resession").load() end, desc = "Load a session" },
      {
        "<Leader>SF",
        function() require("resession").load(nil, { dir = "dirsession" }) end,
        desc = "Load a dirsession",
      },
      {
        "<Leader>S.",
        function() require("resession").load(vim.fn.getcwd(), { dir = "dirsession" }) end,
        desc = "Load current dirsession",
      },
    },
    opts = { buf_filter = function(bufnr) return require("utils.buffers").is_restorable(bufnr) end },
  },
  {
    "mrjones2014/smart-splits.nvim",
    -- v3 dropped the built-in kitty and tmux support. Without it kitty.conf never sees IS_NVIM
    -- and keeps <C-h/j/k/l> for itself.
    version = "^2",
    event = "VeryLazy",
    -- Copies the kittens that kitty.conf uses for pane navigation into ~/.config/kitty.
    -- Skipped when this config runs under another NVIM_APPNAME (trial run).
    build = (vim.env.NVIM_APPNAME or "nvim") == "nvim" and "./kitty/install-kittens.bash" or nil,
    opts = { ignored_filetypes = { "nofile", "quickfix", "qf", "prompt" }, ignored_buftypes = { "nofile" } },
    keys = function()
      local keys = {}
      for key, dir in pairs { h = "left", j = "down", k = "up", l = "right" } do
        local function move() require("smart-splits")["move_cursor_" .. dir]() end
        local function resize() require("smart-splits")["resize_" .. dir]() end
        local arrow = dir:sub(1, 1):upper() .. dir:sub(2)
        table.insert(keys, { "<C-" .. key .. ">", move, desc = "Move to split " .. dir })
        table.insert(keys, { "<C-" .. arrow .. ">", resize, desc = "Resize split " .. dir })
        -- matches the tmux and kitty bindings
        table.insert(keys, { "<A-" .. key .. ">", resize, desc = "Resize split " .. dir })
      end
      return keys
    end,
  },
}
