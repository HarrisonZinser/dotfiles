-- Rust language support: rustaceanvim, crates.nvim and shared VS Code settings.
--
-- rust-analyzer comes from rustup (`rustup component add rust-analyzer`), NOT
-- Mason, so its version follows each project's `rust-toolchain.toml`.

local SETTINGS = {
  ["rust-analyzer"] = {
    files = { exclude = { ".direnv", ".git", "target" } },
    -- workspace = false: check only the crate of the saved file
    check = { command = "clippy", extraArgs = { "--no-deps" }, workspace = false },
    cargo = {
      allFeatures = true, -- Analyze with all Cargo features enabled
      -- Give rust-analyzer its own build dir (target/rust-analyzer) so it never
      -- holds the Cargo lock that a terminal `cargo build`/`cargo test` needs.
      -- Costs extra disk.
      extraEnv = { CARGO_PROFILE_RUST_ANALYZER_INHERITS = "dev" },
      extraArgs = { "--profile", "rust-analyzer" },
    },
    procMacro = { enable = true }, -- Expand proc macros (e.g. #[component])
    -- Do not index every workspace at start. rust-analyzer analyses a crate
    -- when a file of it opens. Keeps memory low with many linkedProjects.
    cachePriming = { enable = false },
  },
}

---@type LazySpec
return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    ft = "rust",
    dependencies = { "mason-org/mason.nvim", "mrjones2014/codesettings.nvim", "saghen/blink.cmp" },
    opts = function()
      local cfg = require "rustaceanvim.config"
      local adapter
      local codelldb = vim.fn.exepath "codelldb"
      if codelldb ~= "" then
        -- The liblldb extension is .so for linux and .dylib for macOS
        local ext = vim.uv.os_uname().sysname == "Linux" and ".so" or ".dylib"
        adapter = cfg.get_codelldb_adapter(codelldb, vim.fn.expand "$MASON/share/lldb/lib/liblldb" .. ext)
      else
        adapter = cfg.get_codelldb_adapter()
      end

      -- Memory limit for rust-analyzer and its cargo child processes. Past the
      -- limit the kernel stops only this scope, so the machine does not swap.
      -- Override with RA_MEMORY_MAX, for example RA_MEMORY_MAX=16G.
      local ra_cmd = { "rust-analyzer" }
      if vim.fn.executable "systemd-run" == 1 then
        ra_cmd = {
          "systemd-run", "--user", "--scope", "--quiet", "--collect",
          "-p", "MemoryMax=" .. (vim.env.RA_MEMORY_MAX or "12G"),
          "-p", "MemorySwapMax=0",
          "rust-analyzer",
        }
      end

      local server = {
        cmd = ra_cmd,
        capabilities = require("blink.cmp").get_lsp_capabilities(
          require("rustaceanvim.config.server").create_client_capabilities()
        ),
        -- rust-analyzer resolves relative `linkedProjects` against the
        -- root dir. In a repo with no root Cargo.toml (several detached
        -- workspaces), rustaceanvim's default root is the nearest workspace,
        -- so `.vscode/settings.json` paths resolve wrongly. Use the folder that
        -- holds a `.vscode/settings.json` declaring `linkedProjects` instead.
        root_dir = function(file_name, default_fn)
          local root = vim.fs.root(file_name, ".vscode")
          if root then
            local f = io.open(root .. "/.vscode/settings.json", "r")
            if f then
              local text = f:read "*a"
              f:close()
              if text:find("rust-analyzer.linkedProjects", 1, true) then return root end
            end
          end
          return default_fn(file_name)
        end,
        settings = function(_, default_settings)
          local settings = vim.tbl_deep_extend("force", default_settings or {}, SETTINGS)
          -- Project settings from `.vscode/settings.json` win, so VS Code and nvim share them.
          return require("codesettings").with_local_settings("rust-analyzer", { settings = settings }).settings
        end,
      }
      return {
        server = server,
        dap = { adapter = adapter, load_rust_types = true },
        tools = { enable_clippy = false },
      }
    end,
    config = function(_, opts) vim.g.rustaceanvim = vim.tbl_deep_extend("keep", vim.g.rustaceanvim or {}, opts) end,
  },
  { "mrjones2014/codesettings.nvim", lazy = true, opts = {} },
  {
    "Saecki/crates.nvim",
    event = "BufRead Cargo.toml",
    opts = {
      completion = { crates = { enabled = true } },
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },
}
