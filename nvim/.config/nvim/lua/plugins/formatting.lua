-- Formatting (conform.nvim) and linting (nvim-lint)
local CLANG_FORMAT = "/usr/local/bin/clang-format-10"

---@type LazySpec
return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo", "Format" },
    keys = {
      { "<Leader>lI", "<Cmd>ConformInfo<CR>", desc = "Formatter information" },
      { "<Leader>lf", function() require("conform").format() end, mode = { "n", "x" }, desc = "Format buffer" },
    },
    opts = {
      default_format_opts = { timeout_ms = 1000, lsp_format = "fallback" },
      formatters_by_ft = {
        lua = { "stylua", lsp_format = "never" },
        -- Never use clangd's formatter: its version differs from clang-format-10.
        -- On machines without clang-format-10, C and C++ are not formatted.
        c = { "clang_format_10", lsp_format = "never" },
        cpp = { "clang_format_10", lsp_format = "never" },
        objc = { "clang_format_10", lsp_format = "never" },
        objcpp = { "clang_format_10", lsp_format = "never" },
        cuda = { "clang_format_10", lsp_format = "never" },
        proto = { "clang_format_10", lsp_format = "never" },
      },
      formatters = {
        clang_format_10 = { inherit = "clang-format", command = CLANG_FORMAT },
      },
      format_on_save = function(bufnr)
        local enabled = vim.b[bufnr].autoformat
        if enabled == nil then enabled = vim.g.autoformat ~= false end
        if enabled then return {} end
      end,
      notify_no_formatters = false,
    },
    config = function(_, opts)
      require("conform").setup(opts)
      vim.api.nvim_create_user_command("Format", function() require("conform").format() end, { desc = "Format buffer" })
    end,
  },
  {
    "mfussenegger/nvim-lint",
    ft = "lua",
    config = function()
      local lint = require "lint"
      local function run(bufnr)
        local file = vim.api.nvim_buf_get_name(bufnr)
        if vim.bo[bufnr].filetype ~= "lua" or vim.bo[bufnr].buftype ~= "" or vim.fn.executable "selene" == 0 then
          return
        end
        -- only in projects that are set up for selene
        local config = vim.fs.find("selene.toml", { path = vim.fs.dirname(file), upward = true, type = "file" })[1]
        if config then
          vim.api.nvim_buf_call(bufnr, function() lint.try_lint("selene", { cwd = vim.fs.dirname(config) }) end)
          vim.b[bufnr].linters = { "selene" } -- shown in the statusline
        end
      end
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("user_lint", { clear = true }),
        callback = function(args) run(args.buf) end,
      })
      run(vim.api.nvim_get_current_buf())
    end,
  },
}
