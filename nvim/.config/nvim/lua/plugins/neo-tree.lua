local icons = require "utils.icons"

local function node_dir(state)
  local node = state.tree:get_node()
  return node.type == "file" and node:get_parent_id() or node:get_id()
end
local function pick(source, opts)
  return function(state)
    require("snacks").picker[source](vim.tbl_extend("force", { cwd = node_dir(state) }, opts or {}))
  end
end
local function terminal(direction)
  return function(state)
    require("toggleterm.terminal").Terminal:new({ dir = node_dir(state), direction = direction }):toggle()
  end
end

---@type LazySpec
return {
  "nvim-neo-tree/neo-tree.nvim",
  branch = "v3.x",
  cmd = "Neotree",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "MunifTanjim/nui.nvim",
    "nvim-mini/mini.icons",
    {
      "s1n7ax/nvim-window-picker",
      main = "window-picker",
      opts = { picker_config = { statusline_winbar_picker = { use_winbar = "smart" } } },
    },
  },
  keys = {
    { "<Leader>e", "<Cmd>Neotree toggle<CR>", desc = "Toggle explorer" },
    {
      "<Leader>o",
      function()
        if vim.bo.filetype == "neo-tree" then
          vim.cmd.wincmd "p"
        else
          vim.cmd.Neotree "focus"
        end
      end,
      desc = "Toggle explorer focus",
    },
  },
  init = function()
    vim.api.nvim_create_autocmd("BufEnter", {
      group = vim.api.nvim_create_augroup("user_neotree_start", { clear = true }),
      desc = "Open neo-tree when starting with a directory",
      callback = function(args)
        if package.loaded["neo-tree"] then return true end
        if vim.fn.isdirectory(vim.api.nvim_buf_get_name(args.buf)) == 1 then
          require("lazy").load { plugins = { "neo-tree.nvim" } }
          pcall(vim.api.nvim_exec_autocmds, "BufEnter", { group = "NeoTree_NetrwDeferred", buffer = args.buf })
          return true
        end
      end,
    })
  end,
  opts = function()
    local events = require "neo-tree.events"
    local function renamed(data) require("snacks").rename.on_rename_file(data.source, data.destination) end
    return {
      enable_git_status = true,
      auto_clean_after_session_restore = true,
      close_if_last_window = true,
      sources = { "filesystem", "buffers", "git_status" },
      source_selector = {
        winbar = true,
        content_layout = "center",
        sources = {
          { source = "filesystem", display_name = icons.FolderClosed .. " File" },
          { source = "buffers", display_name = icons.DefaultFile .. " Bufs" },
          { source = "git_status", display_name = icons.Git .. " Git" },
        },
      },
      default_component_configs = {
        indent = { padding = 0, expander_collapsed = icons.FoldClosed, expander_expanded = icons.FoldOpened },
        icon = {
          folder_closed = icons.FolderClosed,
          folder_open = icons.FolderOpen,
          folder_empty = icons.FolderEmpty,
          folder_empty_open = icons.FolderEmpty,
          default = icons.DefaultFile,
        },
        modified = { symbol = icons.FileModified },
        git_status = {
          symbols = {
            added = icons.GitAdd,
            deleted = icons.GitDelete,
            modified = icons.GitChange,
            renamed = icons.GitRenamed,
            untracked = icons.GitUntracked,
            ignored = icons.GitIgnored,
            unstaged = icons.GitUnstaged,
            staged = icons.GitStaged,
            conflict = icons.GitConflict,
          },
        },
      },
      commands = {
        system_open = function(state) vim.ui.open(state.tree:get_node():get_id()) end,
        parent_or_close = function(state)
          local node = state.tree:get_node()
          if node:has_children() and node:is_expanded() then
            state.commands.toggle_node(state)
          else
            require("neo-tree.ui.renderer").focus_node(state, node:get_parent_id())
          end
        end,
        child_or_open = function(state)
          local node = state.tree:get_node()
          if not node:has_children() then
            state.commands.open(state)
          elseif not node:is_expanded() then
            state.commands.toggle_node(state)
          elseif node.type == "file" then
            state.commands.open(state)
          else
            require("neo-tree.ui.renderer").focus_node(state, node:get_child_ids()[1])
          end
        end,
        copy_selector = function(state)
          local node = state.tree:get_node()
          local path, name, modify = node:get_id(), node.name, vim.fn.fnamemodify
          local values = {
            ["BASENAME"] = modify(name, ":r"),
            ["EXTENSION"] = modify(name, ":e"),
            ["FILENAME"] = name,
            ["PATH (CWD)"] = modify(path, ":."),
            ["PATH (HOME)"] = modify(path, ":~"),
            ["PATH"] = path,
            ["URI"] = vim.uri_from_fname(path),
          }
          local options = vim.tbl_filter(function(key) return values[key] ~= "" end, vim.tbl_keys(values))
          table.sort(options)
          vim.ui.select(options, {
            prompt = "Choose to copy to clipboard:",
            format_item = function(item) return ("%s: %s"):format(item, values[item]) end,
          }, function(choice)
            if not choice then return end
            vim.fn.setreg("+", values[choice])
            vim.notify(("Copied: `%s`"):format(values[choice]))
          end)
        end,
        find_files_in_dir = pick "files",
        find_all_files_in_dir = pick("files", { hidden = true, ignored = true }),
        find_words_in_dir = pick "grep",
        find_all_words_in_dir = pick("grep", { hidden = true, ignored = true }),
        terminal_float = terminal "float",
        terminal_horizontal = terminal "horizontal",
        terminal_vertical = terminal "vertical",
      },
      window = {
        width = 30,
        mappings = {
          ["<S-CR>"] = "system_open",
          ["<Space>"] = false,
          ["[b"] = "prev_source",
          ["]b"] = "next_source",
          O = "system_open",
          Y = "copy_selector",
          h = "parent_or_close",
          l = "child_or_open",
          T = { "show_help", nowait = false, config = { title = "New Terminal", prefix_key = "T" } },
          Tf = "terminal_float",
          Th = "terminal_horizontal",
          Tv = "terminal_vertical",
        },
        fuzzy_finder_mappings = { ["<C-J>"] = "move_cursor_down", ["<C-K>"] = "move_cursor_up" },
      },
      filesystem = {
        follow_current_file = { enabled = true },
        filtered_items = { hide_gitignored = true },
        hijack_netrw_behavior = "open_current",
        use_libuv_file_watcher = true,
        window = {
          mappings = {
            f = { "show_help", nowait = false, config = { title = "Find Files", prefix_key = "f" } },
            ["f/"] = "filter_on_submit",
            ff = "find_files_in_dir",
            fF = "find_all_files_in_dir",
            fw = "find_words_in_dir",
            fW = "find_all_words_in_dir",
          },
        },
      },
      event_handlers = {
        {
          event = "neo_tree_buffer_enter",
          handler = function()
            vim.opt_local.signcolumn = "auto"
            vim.opt_local.foldcolumn = "0"
          end,
        },
        -- tell language servers about moved files, so they can update imports
        { event = events.FILE_MOVED, handler = renamed },
        { event = events.FILE_RENAMED, handler = renamed },
      },
    }
  end,
}
