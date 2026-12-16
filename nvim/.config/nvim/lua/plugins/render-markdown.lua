-- Improve viewing Markdown in Neovim
-- https://github.com/MeanderingProgrammer/render-markdown.nvim

---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter", "echasnovski/mini.icons" },
  ft = { "markdown" },
  ---@module "render-markdown"
  ---@type render.md.UserConfig
  opts = {
    latex = {
      -- Absolute paths so they work regardless of shell/venv activation.
      -- Tried in order until the first success:
      --   utftex     — from libtexprintf, best Unicode math (renders matrices)
      --   latex2text — from the Python `pylatexenc` package, fallback
      converter = {
        vim.fn.expand "~/.local/bin/utftex",
        vim.fn.expand "~/.venvs/python3.12-venv/bin/latex2text",
      },
    },
  },
}
