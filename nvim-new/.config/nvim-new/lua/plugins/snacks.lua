local icons = require "utils.icons"

local function pick(source, opts)
  return function() require("snacks").picker[source](opts) end
end

local function normal_buffer(bufnr)
  local buffers = require "utils.buffers"
  return buffers.is_valid(bufnr) and not buffers.is_large(bufnr)
end

---@type LazySpec
return {
  "folke/snacks.nvim",
  lazy = false,
  priority = 900,
  ---@module "snacks"
  ---@type snacks.Config
  opts = {
    dashboard = {
      preset = {
        keys = {
          { key = "n", action = "<Leader>n", icon = icons.FileNew, desc = "New File" },
          { key = "f", action = "<Leader>ff", icon = icons.Search, desc = "Find File" },
          { key = "o", action = "<Leader>fo", icon = icons.DefaultFile, desc = "Recents" },
          { key = "w", action = "<Leader>fw", icon = icons.WordFile, desc = "Find Word" },
          { key = "'", action = "<Leader>f'", icon = icons.Bookmarks, desc = "Bookmarks" },
          { key = "s", action = "<Leader>Sl", icon = icons.Refresh, desc = "Last Session" },
        },
      },
      sections = {
        { section = "header", padding = 5 },
        { section = "keys", gap = 1, padding = 3 },
        { section = "startup" },
      },
    },
    image = { doc = { enabled = false } },
    indent = {
      indent = { char = "▏" },
      scope = { char = "▏" },
      animate = { enabled = false },
      filter = function(bufnr)
        return normal_buffer(bufnr) and vim.g.snacks_indent ~= false and vim.b[bufnr].snacks_indent ~= false
      end,
    },
    input = {},
    notifier = {
      icons = {
        debug = icons.Debugger,
        error = icons.DiagnosticError,
        info = icons.DiagnosticInfo,
        trace = icons.DiagnosticHint,
        warn = icons.DiagnosticWarn,
      },
    },
    picker = {
      ui_select = true,
      actions = {
        preview_to_scratch = function(picker, item) require("utils.scratch").preview_to_scratch(picker, item) end,
      },
      win = {
        input = { keys = { ["<A-o>"] = { "preview_to_scratch", mode = { "n", "i" } } } },
        list = { keys = { ["<A-o>"] = "preview_to_scratch" } },
      },
    },
    scope = { filter = normal_buffer },
    statuscolumn = { folds = { open = true, git_hl = false } },
    zen = {
      toggles = { dim = false, diagnostics = false, inlay_hints = false },
      on_open = function(win)
        vim.b[win.buf].snacks_indent_old = vim.b[win.buf].snacks_indent
        vim.b[win.buf].snacks_indent = false
      end,
      on_close = function(win) vim.b[win.buf].snacks_indent = vim.b[win.buf].snacks_indent_old end,
      win = {
        width = function() return math.min(120, math.floor(vim.o.columns * 0.75)) end,
        height = 0.9,
        backdrop = { transparent = false, win = { wo = { winhighlight = "Normal:Normal" } } },
        wo = {
          number = false,
          relativenumber = false,
          signcolumn = "no",
          foldcolumn = "0",
          winbar = "",
          list = false,
          showbreak = "NONE",
        },
      },
    },
  },
  config = function(_, opts)
    require("snacks").setup(opts)
    require("config.toggles").setup()
  end,
  keys = {
    {
      "<Leader>h",
      function()
        if vim.bo.filetype == "snacks_dashboard" then
          vim.cmd.bdelete()
        else
          require("snacks").dashboard()
        end
      end,
      desc = "Home screen",
    },

    -- Buffers
    { "<Leader>c", function() require("snacks").bufdelete() end, desc = "Close buffer" },
    { "<Leader>C", function() require("snacks").bufdelete { force = true } end, desc = "Force close buffer" },
    { "<Leader>bc", function() require("snacks").bufdelete.other() end, desc = "Close all buffers except current" },
    { "<Leader>bC", function() require("snacks").bufdelete.all() end, desc = "Close all buffers" },
    { "<Leader>bp", "<Cmd>buffer #<CR>", desc = "Previous buffer" },
    { "<Leader>R", function() require("snacks").rename.rename_file() end, desc = "Rename file" },

    -- Find
    { "<Leader>f<CR>", pick "resume", desc = "Resume previous search" },
    { "<Leader>f'", pick "marks", desc = "Find marks" },
    {
      "<Leader>fa",
      function() require("snacks").picker.files { cwd = vim.fn.stdpath "config" } end,
      desc = "Find config files",
    },
    { "<Leader>fb", pick "buffers", desc = "Find buffers" },
    { "<Leader>fc", pick "grep_word", desc = "Find word under cursor" },
    { "<Leader>fC", pick "commands", desc = "Find commands" },
    {
      "<Leader>ff",
      function() require("snacks").picker.files { hidden = vim.fn.isdirectory ".git" == 1 } end,
      desc = "Find files",
    },
    { "<Leader>fF", pick("files", { hidden = true, ignored = true }), desc = "Find all files" },
    { "<Leader>fg", pick "git_files", desc = "Find git files" },
    { "<Leader>fh", pick "help", desc = "Find help" },
    { "<Leader>fk", pick "keymaps", desc = "Find keymaps" },
    { "<Leader>fl", pick "lines", desc = "Find lines" },
    { "<Leader>fm", pick "man", desc = "Find man" },
    {
      "<Leader>fn",
      pick("notifications", {
        confirm = function(picker, item)
          local notif = item and item.item
          local title = notif and ("notification %s %s"):format(os.date("%H:%M:%S", notif.added), notif.title or "")
          require("utils.scratch").preview_to_scratch(picker, item, { title = title })
        end,
      }),
      desc = "Find notifications",
    },
    { "<Leader>fo", pick "recent", desc = "Find old files" },
    { "<Leader>fO", pick("recent", { filter = { cwd = true } }), desc = "Find old files (cwd)" },
    { "<Leader>fp", pick "projects", desc = "Find projects" },
    { "<Leader>fr", pick "registers", desc = "Find registers" },
    { "<Leader>fs", pick "smart", desc = "Find buffers/recent/files" },
    { "<Leader>ft", function() require("utils.theme_picker").open() end, desc = "Find themes" },
    { "<Leader>fT", function() require("snacks").picker.todo_comments() end, desc = "Find TODOs" },
    { "<Leader>fu", pick "undo", desc = "Find undo history" },
    { "<Leader>fw", pick "grep", desc = "Find words" },
    { "<Leader>fW", pick("grep", { hidden = true, ignored = true }), desc = "Find words in all files" },
    { "<Leader>lD", pick "diagnostics", desc = "Search diagnostics" },

    -- Git
    { "<Leader>gb", pick "git_branches", desc = "Git branches" },
    { "<Leader>gc", pick "git_log", desc = "Git commits (repository)" },
    { "<Leader>gC", pick("git_log", { current_file = true, follow = true }), desc = "Git commits (current file)" },
    { "<Leader>gt", pick "git_status", desc = "Git status" },
    { "<Leader>gT", pick "git_stash", desc = "Git stash" },
    { "<Leader>go", function() require("snacks").gitbrowse() end, mode = { "n", "x" }, desc = "Git browse (open)" },
  },
}
