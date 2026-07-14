-- gitsigns.nvim
-- Extends the AstroNvim core gitsigns spec
-- Documentation: https://github.com/lewis6991/gitsigns.nvim

---@type LazySpec
return {
  "lewis6991/gitsigns.nvim",
  keys = {
    -- submenu - Git hunk base operations
    { "<Leader>gh", desc = "Git Hunk base" },

    -- Set gutter base to a branch (session-wide)
    {
      "<Leader>ghb",
      function()
        require("snacks").picker.git_branches {
          all = true, -- Show both local and remote branches
          confirm = function(picker, item)
            picker:close()
            if item and item.branch then require("gitsigns").change_base(item.branch, true) end
          end,
        }
      end,
      desc = "Set gutter base to branch (session)",
    },

    -- Set gutter base to a commit (session-wide)
    {
      "<Leader>ghc",
      function()
        require("snacks").picker.git_log {
          confirm = function(picker, item)
            picker:close()
            if item and item.commit then
              vim.schedule(function() require("gitsigns").change_base(item.commit, true) end)
            else
              vim.notify("No commit selected or commit hash not found", vim.log.levels.WARN)
            end
          end,
        }
      end,
      desc = "Set gutter base to commit (session)",
    },

    -- Reset gutter base back to HEAD/index (session-wide)
    {
      "<Leader>ghr",
      function() require("gitsigns").change_base(nil, true) end,
      desc = "Reset gutter base to HEAD (session)",
    },
  },
}
