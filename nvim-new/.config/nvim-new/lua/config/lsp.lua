local M = {}

-- Server settings. These are merged over the defaults from nvim-lspconfig.
-- Project overrides can go in `.nvim/settings.json`.
M.servers = {
  basedpyright = {
    settings = {
      basedpyright = {
        analysis = {
          typeCheckingMode = "basic",
          autoSearchPaths = true,
          useLibraryCodeForTypes = true,
          diagnosticMode = "openFilesOnly",
        },
      },
    },
  },
  clangd = {
    capabilities = { offsetEncoding = { "utf-16" } },
    cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      "--header-insertion=iwyu",
      "--completion-style=detailed",
      "--enable-config", -- read .clangd files
    },
    root_markers = { ".clangd", "compile_commands.json", "compile_flags.txt", ".git" },
  },
  html = {},
  jsonls = {
    settings = {
      json = {
        validate = { enable = true },
        format = { enable = true, indentSize = 4 },
        schemas = {},
      },
    },
  },
  lua_ls = { settings = { Lua = { hint = { enable = true, arrayIndex = "Disable" } } } },
  robotcode = {
    settings = { robotcode = { robocop = { enabled = true, exclude = { "ORD01" } } } },
  },
  ruff = {},
  taplo = { on_init = function() end }, -- replaces an on_init that only shows a deprecation notice
  -- rust-analyzer is started by rustaceanvim, see `plugins/rust.lua`
}

local function on_attach(client, bufnr)
  local function map(mode, lhs, rhs, desc, method)
    if method and not client:supports_method(method, bufnr) then return end
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc, silent = true })
  end

  map("n", "K", function() vim.lsp.buf.hover { border = "rounded", silent = true } end, "Hover", "textDocument/hover")
  map("n", "gd", vim.lsp.buf.definition, "Go to definition", "textDocument/definition")
  map("n", "gD", vim.lsp.buf.declaration, "Go to declaration", "textDocument/declaration")
  map("n", "gy", vim.lsp.buf.type_definition, "Go to type definition", "textDocument/typeDefinition")
  map({ "n", "x" }, "<Leader>la", vim.lsp.buf.code_action, "LSP code action", "textDocument/codeAction")
  map(
    "n",
    "<Leader>lA",
    function() vim.lsp.buf.code_action { context = { only = { "source" }, diagnostics = {} } } end,
    "LSP source action",
    "textDocument/codeAction"
  )
  map("n", "<Leader>lL", vim.lsp.codelens.run, "LSP CodeLens run", "textDocument/codeLens")
  map("n", "<Leader>lR", vim.lsp.buf.references, "Search references", "textDocument/references")
  map("n", "<Leader>lr", vim.lsp.buf.rename, "Rename current symbol", "textDocument/rename")
  map("n", "<Leader>lG", vim.lsp.buf.workspace_symbol, "Search workspace symbols", "workspace/symbol")
  map("n", "<Leader>li", "<Cmd>checkhealth vim.lsp<CR>", "LSP information")
  local function signature() vim.lsp.buf.signature_help { border = "rounded", silent = true, focusable = false } end
  map("n", "<Leader>lh", signature, "Signature help", "textDocument/signatureHelp")
  map("n", "gK", signature, "Signature help", "textDocument/signatureHelp")

  if client:supports_method("textDocument/foldingRange", bufnr) then vim.b[bufnr].lsp_folds = true end
end

function M.setup()
  vim.lsp.config("*", {
    capabilities = require("blink.cmp").get_lsp_capabilities(),
    settings = {}, -- must exist so that project settings can be merged into it
    before_init = require("utils.project_settings").before_init,
  })

  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if client then on_attach(client, args.buf) end
    end,
  })
  vim.api.nvim_create_autocmd("LspDetach", {
    group = vim.api.nvim_create_augroup("user_lsp_detach", { clear = true }),
    callback = function(args)
      local others = vim.tbl_filter(
        function(client) return client.id ~= args.data.client_id end,
        vim.lsp.get_clients { bufnr = args.buf, method = "textDocument/foldingRange" }
      )
      if #others == 0 and vim.api.nvim_buf_is_valid(args.buf) then vim.b[args.buf].lsp_folds = nil end
    end,
  })

  vim.lsp.codelens.enable(true)

  for name, config in pairs(M.servers) do
    vim.lsp.config(name, config)
  end
  -- Only enable servers that are installed on this machine
  local function enable()
    for name in pairs(M.servers) do
      local cmd = vim.lsp.config[name].cmd
      if not vim.lsp.is_enabled(name) and (type(cmd) ~= "table" or vim.fn.executable(cmd[1]) == 1) then
        vim.lsp.enable(name)
      end
    end
  end
  enable()
  vim.api.nvim_create_autocmd("User", { pattern = "MasonToolsUpdateCompleted", callback = enable })
end

return M
