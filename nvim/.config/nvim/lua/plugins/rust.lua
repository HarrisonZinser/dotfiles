-- Rust language support.
--
-- Vendored from AstroCommunity `pack.rust` + `pack.toml`:
--   https://github.com/AstroNvim/astrocommunity/tree/main/lua/astrocommunity/pack/rust
--   upstream commit c55e6c1 (2026-04-17)
--
-- Local changes from upstream are marked with `-- LOCAL:` comments.
--
-- rust-analyzer comes from rustup (`rustup component add rust-analyzer`), NOT
-- Mason, so its version follows each project's `rust-toolchain.toml`.

---@type LazySpec
return {
  -- == pack.toml ==
  {
    "AstroNvim/astrocore",
    optional = true,
    ---@type AstroCoreOpts
    opts = {
      treesitter = { ensure_installed = { "toml" } },
    },
  },
  {
    "mason-org/mason-lspconfig.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "taplo" })
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "taplo" })
    end,
  },

  -- == pack.rust ==
  {
    "AstroNvim/astrocore",
    optional = true,
    ---@type AstroCoreOpts
    opts = {
      treesitter = { ensure_installed = { "rust" } },
    },
  },
  {
    "AstroNvim/astrolsp",
    optional = true,
    ---@param opts AstroLSPOpts
    opts = {
      handlers = { rust_analyzer = false }, -- disable setup of `rust_analyzer`
      ---@diagnostic disable: missing-fields
      config = {
        rust_analyzer = {
          settings = {
            ["rust-analyzer"] = {
              files = {
                exclude = {
                  ".direnv",
                  ".git",
                  "target",
                },
              },
              check = {
                command = "clippy",
                workspace = false, -- LOCAL: check only the crate of the saved file
                extraArgs = {
                  "--no-deps",
                },
              },
              -- LOCAL: user settings (previously in astrolsp.lua)
              cargo = {
                allFeatures = true, -- Analyze with all Cargo features enabled
                -- LOCAL: README suggestion - give rust-analyzer its own build dir
                -- (target/rust-analyzer) so it never holds the Cargo lock that a
                -- terminal `cargo build`/`cargo test` needs. Costs extra disk.
                extraEnv = { CARGO_PROFILE_RUST_ANALYZER_INHERITS = "dev" },
                extraArgs = { "--profile", "rust-analyzer" },
              },
              procMacro = { enable = true }, -- Expand proc macros (e.g. #[component])
            },
          },
        },
      },
    },
  },
  {
    "jay-babu/mason-nvim-dap.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "codelldb" })
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "codelldb" })
    end,
  },
  {
    "Saecki/crates.nvim",
    event = { "BufRead Cargo.toml" },
    opts = {
      completion = {
        crates = { enabled = true },
      },
      lsp = {
        enabled = true,
        on_attach = function(...) require("astrolsp").on_attach(...) end,
        actions = true,
        completion = true,
        hover = true,
      },
    },
  },
  {
    "nvim-neotest/neotest",
    optional = true,
    opts = function(_, opts)
      if not opts.adapters then opts.adapters = {} end
      local rustaceanvim_avail, rustaceanvim = pcall(require, "rustaceanvim.neotest")
      if rustaceanvim_avail then table.insert(opts.adapters, rustaceanvim) end
    end,
  },
  {
    "mrcjkb/rustaceanvim",
    version = vim.fn.has "nvim-0.12" == 1 and "^9" or "^8",
    ft = "rust",
    -- LOCAL: load codesettings so `.vscode/settings.json` (e.g. linkedProjects)
    -- is merged into rust-analyzer settings by the hook below.
    dependencies = { "mrjones2014/codesettings.nvim" },
    specs = {
      {
        "AstroNvim/astrolsp",
        optional = true,
        ---@type AstroLSPOpts
        opts = {
          handlers = { rust_analyzer = false }, -- disable setup of `rust_analyzer`
        },
      },
    },
    opts = function()
      local adapter
      local codelldb_installed = pcall(function() return require("mason-registry").get_package "codelldb" end)
      local cfg = require "rustaceanvim.config"
      if codelldb_installed then
        local codelldb_path = vim.fn.exepath "codelldb"
        local this_os = vim.uv.os_uname().sysname

        local liblldb_path = vim.fn.expand "$MASON/share/lldb"
        -- The path in windows is different
        if this_os:find "Windows" then
          liblldb_path = liblldb_path .. "\\bin\\lldb.dll"
        else
          -- The liblldb extension is .so for linux and .dylib for macOS
          liblldb_path = liblldb_path .. "/lib/liblldb" .. (this_os == "Linux" and ".so" or ".dylib")
        end
        adapter = cfg.get_codelldb_adapter(codelldb_path, liblldb_path)
      else
        adapter = cfg.get_codelldb_adapter()
      end

      -- LOCAL: upstream reads `vim.lsp.config["rust_analyzer"]`, but AstroLSP
      -- only registers a server there when its handler runs, and the handler
      -- is disabled above. That silently dropped all settings plus AstroLSP's
      -- on_attach (keymaps, codelens). `lsp_opts` registers and returns it.
      local astrolsp_opts = require("astrolsp").lsp_opts "rust_analyzer"
      -- Starting from AstroNvim v6, lsp_opts returns nvim-lspconfig's
      -- root_dir(bufnr, on_dir) which is incompatible with rustaceanvim's
      -- root_dir(file_name, default_fn) signature. Drop it so rustaceanvim
      -- uses its own cargo-aware root detection.
      astrolsp_opts.root_dir = nil
      local server = {
        -- LOCAL: rust-analyzer resolves relative `linkedProjects` against the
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
        ---@type table | (fun(project_root:string|nil, default_settings: table|nil):table) -- The rust-analyzer settings or a function that creates them.
        settings = function(project_root, default_settings)
          local astrolsp_settings = astrolsp_opts.settings or {}

          local merge_table = require("astrocore").extend_tbl(default_settings or {}, astrolsp_settings)

          -- Merge the settings from `rustaceanvim` first.
          local ra = require "rustaceanvim.config.server"
          local settings = ra.load_rust_analyzer_settings(project_root, {
            settings_file_pattern = "rust-analyzer.json",
            default_settings = merge_table,
          })

          -- Merge the settings again from `codesettings` if available. This is
          -- the recommended way of sharing project-local settings with VSCode
          -- in newer versions of `rustaceanvim`.
          local codesettings_avail, codesettings = pcall(require, "codesettings")
          if codesettings_avail then
            settings = codesettings.with_local_settings("rust-analyzer", { settings = settings }).settings
          end
          return settings
        end,
      }
      local final_server = require("astrocore").extend_tbl(astrolsp_opts, server)
      return {
        server = final_server,
        dap = { adapter = adapter, load_rust_types = true },
        tools = { enable_clippy = false },
      }
    end,
    config = function(_, opts) vim.g.rustaceanvim = require("astrocore").extend_tbl(opts, vim.g.rustaceanvim) end,
  },

  -- LOCAL: reads project `.vscode/settings.json` so VS Code and nvim share
  -- rust-analyzer settings. Only wired into rust-analyzer (via the hook above),
  -- other servers are unaffected.
  {
    "mrjones2014/codesettings.nvim",
    lazy = true,
    opts = {},
  },
}
