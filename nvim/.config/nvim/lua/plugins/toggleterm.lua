-- Complete ToggleTerm configuration
-- Terminal toggles plus a custom IPython REPL integration

-- Full-screen tools, mapped only if they are installed
local function add_tools(keys)
  for _, tool in ipairs {
    { "lazygit", { "<Leader>gg", "<Leader>tl" } },
    { "btm", { "<Leader>tt" } },
    { vim.fn.executable "gdu" == 1 and "gdu" or "gdu-go", { "<Leader>tu" } },
  } do
    local cmd, maps = tool[1], tool[2]
    if vim.fn.executable(cmd) == 1 then
      for _, lhs in ipairs(maps) do
        table.insert(keys, {
          lhs,
          function() require("utils.terminal").toggle(cmd, { direction = "float" }) end,
          desc = "ToggleTerm " .. cmd,
        })
      end
    end
  end
  return keys
end

---@type LazySpec
return {
  "akinsho/toggleterm.nvim",
  cmd = { "ToggleTerm", "TermExec" },

  opts = {
    highlights = {
      Normal = { link = "Normal" },
      NormalNC = { link = "NormalNC" },
      NormalFloat = { link = "NormalFloat" },
      FloatBorder = { link = "FloatBorder" },
      StatusLine = { link = "StatusLine" },
      StatusLineNC = { link = "StatusLineNC" },
      WinBar = { link = "WinBar" },
      WinBarNC = { link = "WinBarNC" },
    },
    size = 10,
    on_create = function(t)
      vim.opt_local.foldcolumn = "0"
      vim.opt_local.signcolumn = "no"
      if t.hidden then
        local function toggle() t:toggle() end
        vim.keymap.set({ "n", "t", "i" }, "<C-'>", toggle, { desc = "Toggle terminal", buffer = t.bufnr })
        vim.keymap.set({ "n", "t", "i" }, "<F7>", toggle, { desc = "Toggle terminal", buffer = t.bufnr })
      end
    end,
    shading_factor = 2,
    float_opts = { border = "rounded" },
  },

  config = function(_, opts)
    require("toggleterm").setup(opts)
    -- Store the IPython terminal instance globally so it persists
    _G.ipython_repl = nil
  end,

  keys = add_tools {
    -- =============================================================================
    -- General terminals
    -- =============================================================================

    -- Basic terminal toggles
    { "<Leader>tf", "<Cmd>ToggleTerm direction=float<CR>", desc = "ToggleTerm float" },
    { "<Leader>th", "<Cmd>ToggleTerm size=10 direction=horizontal<CR>", desc = "ToggleTerm horizontal split" },
    { "<Leader>tv", "<Cmd>ToggleTerm size=80 direction=vertical<CR>", desc = "ToggleTerm vertical split" },

    -- F7 key for quick toggle (normal, insert, and terminal modes)
    { "<F7>", '<Cmd>execute v:count . "ToggleTerm"<CR>', desc = "Toggle terminal", mode = "n" },
    { "<F7>", "<Cmd>ToggleTerm<CR>", desc = "Toggle terminal", mode = "t" },
    { "<F7>", "<Esc><Cmd>ToggleTerm<CR>", desc = "Toggle terminal", mode = "i" },

    -- Ctrl-' for quick toggle (if terminal supports it)
    { "<C-'>", '<Cmd>execute v:count . "ToggleTerm"<CR>', desc = "Toggle terminal", mode = "n" },
    { "<C-'>", "<Cmd>ToggleTerm<CR>", desc = "Toggle terminal", mode = "t" },
    { "<C-'>", "<Esc><Cmd>ToggleTerm<CR>", desc = "Toggle terminal", mode = "i" },

    -- Language-specific REPLs
    { "<Leader>tp", function() require("utils.terminal").toggle "python3" end, desc = "ToggleTerm python" },
    { "<Leader>tn", function() require("utils.terminal").toggle "node" end, desc = "ToggleTerm node" },

    -- =============================================================================
    -- Custom IPython REPL Integration
    -- =============================================================================

    -- Open dedicated IPython REPL
    {
      "<Leader>ti",
      function()
        local Terminal = require("toggleterm.terminal").Terminal
        -- Create or reuse the IPython terminal
        if not _G.ipython_repl then
          _G.ipython_repl = Terminal:new {
            cmd = "ipython",
            hidden = false,
            direction = "horizontal",
            close_on_exit = true,
            on_open = function(term) vim.cmd "startinsert!" end,
            -- Give it a specific ID so we can target it for sending
            id = 99,
          }
        end
        _G.ipython_repl:toggle()
      end,
      mode = "n",
      desc = "Toggle IPython REPL",
    },

    -- Restart IPython REPL (kill and recreate)
    {
      "<Leader>tr",
      function()
        if _G.ipython_repl then
          _G.ipython_repl:shutdown()
          _G.ipython_repl = nil
          vim.notify("IPython REPL shutdown. Press <Leader>ti to restart.", vim.log.levels.INFO)
        else
          vim.notify("No IPython REPL to restart.", vim.log.levels.WARN)
        end
      end,
      mode = "n",
      desc = "Restart IPython REPL",
    },

    -- Send current line to terminal
    {
      "<Leader>sl",
      function()
        -- If IPython REPL exists and is open, send to it specifically
        if _G.ipython_repl and _G.ipython_repl:is_open() then
          local line = vim.api.nvim_get_current_line()
          _G.ipython_repl:send(line)
        else
          -- Fallback to default toggleterm behavior
          require("toggleterm").send_lines_to_terminal("single_line", true, { args = vim.v.count })
        end
      end,
      mode = "n",
      desc = "Send line to terminal",
    },

    -- Send visual selection to terminal
    {
      "<Leader>ss",
      function()
        -- Get visual selection
        local start_line = vim.fn.line "v"
        local end_line = vim.fn.line "."
        if start_line > end_line then
          start_line, end_line = end_line, start_line
        end
        local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

        -- If IPython REPL exists and is open, send to it specifically
        if _G.ipython_repl and _G.ipython_repl:is_open() then
          _G.ipython_repl:send(lines)
        else
          -- Fallback to default toggleterm behavior
          require("toggleterm").send_lines_to_terminal("visual_selection", true, { args = vim.v.count })
        end
      end,
      mode = "v",
      desc = "Send selection to terminal",
    },

    -- Send paragraph/cell to terminal (detects # %% markers)
    {
      "<Leader>sp",
      function()
        -- Get current position
        local start_line = vim.fn.line "."
        local end_line = start_line

        -- Find end of paragraph (blank line or # %% marker)
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        for i = start_line, #lines do
          if lines[i]:match "^%s*$" or (i > start_line and lines[i]:match "^# %%") then
            end_line = i - 1
            break
          end
          end_line = i
        end

        -- Get the lines to send
        local cell_lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

        -- If IPython REPL exists and is open, send to it specifically
        if _G.ipython_repl and _G.ipython_repl:is_open() then
          _G.ipython_repl:send(cell_lines)
        else
          -- Fallback: send lines directly using toggleterm
          require("toggleterm").send_lines_to_terminal("visual_lines", false, { args = vim.v.count })
        end
      end,
      mode = "n",
      desc = "Send paragraph/cell to terminal",
    },

    -- Send entire file to terminal
    {
      "<Leader>sf",
      function()
        local all_lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

        -- If IPython REPL exists and is open, send to it specifically
        if _G.ipython_repl and _G.ipython_repl:is_open() then
          _G.ipython_repl:send(all_lines)
        else
          -- Fallback: send all lines using visual selection method
          require("toggleterm").send_lines_to_terminal("visual_lines", false, { args = vim.v.count })
        end
      end,
      mode = "n",
      desc = "Send file to terminal",
    },
  },
}
