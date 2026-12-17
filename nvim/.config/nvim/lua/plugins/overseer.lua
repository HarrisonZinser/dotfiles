---@type LazySpec
return {
  "stevearc/overseer.nvim",
  cmd = { "OverseerOpen", "OverseerClose", "OverseerToggle", "OverseerShell", "OverseerRun", "OverseerTaskAction" },
  keys = {
    { "<Leader>Mt", "<Cmd>OverseerToggle<CR>", desc = "Toggle Overseer" },
    { "<Leader>Mc", "<Cmd>OverseerShell<CR>", desc = "Run Command" },
    { "<Leader>Mr", "<Cmd>OverseerRun<CR>", desc = "Run Task" },
    { "<Leader>Ma", "<Cmd>OverseerTaskAction<CR>", desc = "Task Action" },
    { "<Leader>Mi", "<Cmd>checkhealth overseer<CR>", desc = "Overseer Info" },
  },
  opts = {
    disable_template_modules = { "overseer.template.vscode" },
    task_list = {
      keymaps = {
        -- keep <C-h/j/k/l> for window navigation
        ["<C-j>"] = false,
        ["<C-k>"] = false,
        ["<C-p>"] = "keymap.scroll_output_up",
        ["<C-n>"] = "keymap.scroll_output_down",
      },
    },
  },
  config = function(_, opts)
    require("overseer").setup(opts)
    -- project .nvim.lua files use this event to register their tasks
    vim.api.nvim_exec_autocmds("User", { pattern = "OverseerSetup", modeline = false })
  end,
}
