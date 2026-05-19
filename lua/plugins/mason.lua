-- Customize Mason

---@type LazySpec
return {
  -- use mason-tool-installer for automatically installing Mason packages
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    -- overrides `require("mason-tool-installer").setup(...)`
    opts = {
      -- Make sure to use the names found in `:Mason`
      ensure_installed = {
        -- install language servers
        "lua-language-server",
        "basedpyright", -- Python language server
        "clangd", -- C++ language server (includes clang-tidy)
        "json-lsp", -- JSON language server for syntax validation
        "robotcode", -- Robotcode Framework language server

        -- install formatters and linters
        "stylua",
        "ruff", -- Python linter and formatter (now has built-in LSP)

        -- install debuggers
        "debugpy",
        "codelldb", -- C++ debugger (LLDB-based)

        -- install any other package
        "tree-sitter-cli",
      },
    },
  },
}
