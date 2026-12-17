-- Improve viewing Markdown in Neovim
-- https://github.com/MeanderingProgrammer/render-markdown.nvim

---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
  ft = { "markdown" },
  config = function(_, opts)
    require("render-markdown").setup(opts)
    -- Per-level heading colors for themes without a render-markdown integration
    require("utils.markdown_highlights").setup()
  end,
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
