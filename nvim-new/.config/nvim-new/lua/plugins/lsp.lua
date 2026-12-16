---@type LazySpec
return {
  {
    "neovim/nvim-lspconfig", -- only used for its default server configs
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim", "saghen/blink.cmp", "nvim-lua/plenary.nvim" },
    config = function() require("config.lsp").setup() end,
  },
  {
    "mason-org/mason.nvim",
    lazy = false, -- puts Mason's tools on PATH
    build = ":MasonUpdate",
    keys = { { "<Leader>pm", "<Cmd>Mason<CR>", desc = "Mason installer" } },
    opts = { ui = { icons = { package_installed = "✓", package_uninstalled = "✗", package_pending = "⟳" } } },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    event = "VeryLazy",
    cmd = {
      "MasonToolsInstall",
      "MasonToolsInstallSync",
      "MasonToolsUpdate",
      "MasonToolsUpdateSync",
      "MasonToolsClean",
    },
    keys = { { "<Leader>pM", "<Cmd>MasonToolsUpdate<CR>", desc = "Mason update" } },
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = {
        -- language servers
        "basedpyright",
        "clangd",
        "html-lsp",
        "json-lsp",
        "lua-language-server",
        "robotcode",
        "ruff",
        "taplo",
        -- formatters and linters
        "stylua",
        "selene",
        -- debuggers
        "codelldb",
        "debugpy",
        -- needed by nvim-treesitter to build parsers
        "tree-sitter-cli",
      },
      integrations = { ["mason-lspconfig"] = false, ["mason-null-ls"] = false, ["mason-nvim-dap"] = false },
    },
    config = function(_, opts)
      local installer = require "mason-tool-installer"
      installer.setup(opts)
      installer.run_on_start()
    end,
  },
  {
    "folke/lazydev.nvim",
    ft = "lua",
    cmd = "LazyDev",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "lazy.nvim", words = { "Lazy" } },
        { path = "snacks.nvim", words = { "Snacks" } },
      },
    },
  },
}
