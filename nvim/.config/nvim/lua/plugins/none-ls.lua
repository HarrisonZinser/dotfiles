-- Customize None-ls sources

---@type LazySpec
return {
  "nvimtools/none-ls.nvim",
  opts = function(_, opts)
    -- opts variable is the default configuration table for the setup function call
    local null_ls = require "null-ls"

    -- Check supported formatters and linters
    -- https://github.com/nvimtools/none-ls.nvim/tree/main/lua/null-ls/builtins/formatting
    -- https://github.com/nvimtools/none-ls.nvim/tree/main/lua/null-ls/builtins/diagnostics

    -- Only insert new sources, do not replace the existing ones
    -- (If you wish to replace, use `opts.sources = {}` instead of the `list_insert_unique` function)
    opts.sources = require("astrocore").list_insert_unique(opts.sources, {
      -- Note: ruff (Python linter/formatter) is now handled via LSP (ruff_lsp) instead of none-ls
      -- Configure ruff_lsp in astrolsp.lua and mason.lua instead

      -- Set C++ formatting with custom clang-format-10
      null_ls.builtins.formatting.clang_format.with {
        command = "/usr/local/bin/clang-format-10",
      },
    })
  end,
}
