-- diffview.nvim - Git diff viewer with file history support
-- Documentation: https://github.com/sindrets/diffview.nvim

---@type LazySpec
return {
  "sindrets/diffview.nvim",
  event = "User AstroGitFile", -- Lazy load when working with git files
  cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
  keys = {
    -- <leader>gd - Open diffview for current changes (replaces gitsigns diff preview)
    { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Open Diffview" },
  },
  opts = {
    enhanced_diff_hl = true, -- Enable enhanced diff highlighting for better visual clarity
    view = {
      default = { winbar_info = true }, -- Show file info in window bar
      file_history = { winbar_info = true }, -- Show info in file history view too
    },
    hooks = {
      -- Prevent issues with view state by resetting view_activated flag
      diff_buf_read = function(bufnr) vim.b[bufnr].view_activated = false end,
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
