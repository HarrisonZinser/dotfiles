-- diffview.nvim - Git diff viewer with file history support
-- Documentation: https://github.com/sindrets/diffview.nvim

---@type LazySpec
return {
  "sindrets/diffview.nvim",
  event = "User AstroGitFile", -- Lazy load when working with git files
  cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
  keys = (function()
    local prefix = "<leader>gD"
    return {
      -- <leader>gd - Gitsigns diff for current file only (lowercase d)

      -- submenu - Diff operations
      { prefix, group = "Diffview" },

      -- Open diff view
      {
        prefix .. "d",
        function() vim.cmd "DiffviewOpen" end,
        desc = "Diffview",
      },

      -- Open diff view, hide untracked
      {
        prefix .. "D",
        function() vim.cmd "DiffviewOpen -uno" end,
        desc = "Diffview hide untracked",
      },

      -- Compare staged changes of current file
      {
        prefix .. "s",
        function() vim.cmd "DiffviewOpen --staged %" end,
        desc = "Staged changes (current)",
      },

      -- Compare staged changes for entire project
      {
        prefix .. "S",
        function() vim.cmd "DiffviewOpen --staged" end,
        desc = "Staged changes (all)",
      },

      -- Compare with branch
      {
        prefix .. "b",
        function()
          require("snacks").picker.git_branches {
            all = true, -- Show both local and remote branches
            confirm = function(picker, item)
              picker:close()
              if item and item.branch then vim.cmd("DiffviewOpen -uno" .. item.branch) end
            end,
          }
        end,
        desc = "Compare with branch",
      },

      -- Compare with commit
      {
        prefix .. "c",
        function()
          require("snacks").picker.git_log {
            confirm = function(picker, item)
              picker:close()
              if item and item.commit then
                vim.schedule(function() vim.cmd("DiffviewOpen -uno" .. item.commit) end)
              else
                vim.notify("No commit selected or commit hash not found", vim.log.levels.WARN)
              end
            end,
          }
        end,
        desc = "Compare with commit",
      },

      -- Compare file history of current file
      {
        prefix .. "h",
        function() vim.cmd "DiffviewFileHistory %" end,
        desc = "File history (current)",
      },

      -- Compare file history for enitre project
      {
        prefix .. "H",
        function() vim.cmd "DiffviewFileHistory" end,
        desc = "File history (all)",
      },

      -- Resolve merge conflicts
      {
        prefix .. "m",
        function() vim.cmd "DiffviewOpen -uno -m" end,
        desc = "Resolve merge conflicts",
      },
    }
  end)(),
  opts = {
    enhanced_diff_hl = true, -- Enable enhanced diff highlighting for better visual clarity
    view = {
      default = { winbar_info = true }, -- Show file info in window bar
      file_history = { winbar_info = true }, -- Show info in file history view too
      merge_tool = { layout = "diff3_mixed" }, -- Set view for handling merge conflicts
    },
    hooks = {
      -- Prevent issues with view state by resetting view_activated flag
      diff_buf_read = function(bufnr) vim.b[bufnr].view_activated = false end,
    },
    keymaps = {
      -- <leader>c closes diffview from any context (overrides AstroNvim's "close buffer" when in diffview)
      view = {
        { "n", "<leader>c", "<cmd>DiffviewClose<CR>", { desc = "Close Diffview" } },
      },
      file_panel = {
        { "n", "<leader>c", "<cmd>DiffviewClose<CR>", { desc = "Close Diffview" } },
      },
      file_history_panel = {
        { "n", "<leader>c", "<cmd>DiffviewClose<CR>", { desc = "Close Diffview" } },
      },
    },
  },
  specs = {
    -- Optional integration with Neogit (if you install it later)
    {
      "NeogitOrg/neogit",
      optional = true,
      opts = { integrations = { diffview = true } },
    },
  },
}
