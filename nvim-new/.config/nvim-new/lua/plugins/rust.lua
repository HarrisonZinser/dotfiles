-- Rust language support: rustaceanvim and crates.nvim.
--
-- rust-analyzer comes from rustup (`rustup component add rust-analyzer`), NOT
-- Mason, so its version follows each project's `rust-toolchain.toml`.

local SETTINGS = {
  ["rust-analyzer"] = {
    files = { exclude = { ".direnv", ".git", "target" } },
    -- workspace = false: check only the crate of the saved file
    -- allTargets = false: do not build tests, benches and examples on save
    check = { command = "clippy", extraArgs = { "--no-deps" }, workspace = false, allTargets = false },
    cargo = {
      allFeatures = true, -- Analyze with all Cargo features enabled
      -- Give rust-analyzer its own build dir (target/rust-analyzer) so it never
      -- holds the Cargo lock that a terminal `cargo build`/`cargo test` needs.
      -- Costs extra disk.
      extraEnv = { CARGO_PROFILE_RUST_ANALYZER_INHERITS = "dev" },
      extraArgs = { "--profile", "rust-analyzer" },
    },
    procMacro = { enable = true }, -- Expand proc macros (e.g. #[component])
    -- Do not index the full workspace at start. rust-analyzer analyses a crate
    -- when a file of it opens. Set to true for faster first answers and more
    -- memory.
    cachePriming = { enable = false },
  },
}

-- Root selection: one rust-analyzer for each repository. Its linkedProjects
-- list starts with the Cargo workspace of the first file. A file from a
-- workspace that the server does not know adds that workspace, and the server
-- loads it. Each crate is thus in memory one time, and only the workspaces
-- that were opened are loaded.

local linked = {} -- server root -> list of workspace Cargo.toml paths
local local_pkgs = {} -- workspace root -> { [package dir] = true }, or false on failure
local host

local function parse_local_pkgs(out)
  if out.code ~= 0 or not out.stdout then return false end
  local ok, meta = pcall(vim.json.decode, out.stdout)
  if not ok or type(meta) ~= "table" or not meta.packages then return false end
  local set = {}
  for _, pkg in ipairs(meta.packages) do
    -- Registry and git packages have a source. Local packages do not.
    if pkg.source == nil or pkg.source == vim.NIL then
      set[vim.fs.normalize(vim.fs.dirname(pkg.manifest_path))] = true
    end
  end
  return set
end

-- No --no-deps: path dependencies outside the workspace show only in the full
-- graph. --filter-platform keeps --offline from failing on crates of other
-- targets that were never downloaded.
local function metadata_cmd(ws)
  if not host then
    local out = vim.system({ "rustc", "-vV" }, { text = true }):wait()
    host = (out.stdout or ""):match "host: (%S+)" or "x86_64-unknown-linux-gnu"
  end
  return {
    "cargo", "metadata", "--format-version", "1", "--offline",
    "--filter-platform", host, "--manifest-path", ws .. "/Cargo.toml",
  }
end

-- Fills the cache in the background, so a later file does not wait.
local function warm_local_pkgs(ws)
  if local_pkgs[ws] ~= nil then return end
  vim.system(metadata_cmd(ws), { text = true }, function(out)
    vim.schedule(function()
      if local_pkgs[ws] == nil then local_pkgs[ws] = parse_local_pkgs(out) end
    end)
  end)
end

local function get_local_pkgs(ws)
  if local_pkgs[ws] == nil then
    local_pkgs[ws] = parse_local_pkgs(vim.system(metadata_cmd(ws), { text = true }):wait())
  end
  return local_pkgs[ws]
end

-- True if a linked workspace already holds the crate, as a member or as a
-- path dependency.
local function is_loaded(manifests, crate_dir)
  for _, manifest in ipairs(manifests) do
    local set = get_local_pkgs(vim.fs.dirname(manifest))
    if set and set[crate_dir] then return true end
  end
  return false
end

local function ra_root_dir(file_name, default_fn)
  local ws = default_fn(file_name) -- Cargo workspace root of the file
  local crate_dir = vim.fs.root(file_name, "Cargo.toml")
  if not ws or not crate_dir or not vim.uv.fs_stat(ws .. "/Cargo.toml") then return ws end
  ws = vim.fs.normalize(ws)
  local root = vim.fs.normalize(vim.fs.root(ws, ".git") or ws)
  local manifest = ws .. "/Cargo.toml"

  local manifests = linked[root] or {}
  linked[root] = manifests
  if vim.list_contains(manifests, manifest) or is_loaded(manifests, vim.fs.normalize(crate_dir)) then
    return root
  end
  manifests[#manifests + 1] = manifest
  warm_local_pkgs(ws)

  -- A running server reads the new list when it gets this notification.
  for _, client in ipairs(vim.lsp.get_clients { name = "rust-analyzer" }) do
    if client.config.root_dir == root then
      local ra = client.settings["rust-analyzer"] or {}
      ra.linkedProjects = vim.deepcopy(manifests)
      client.settings["rust-analyzer"] = ra
      client:notify("workspace/didChangeConfiguration", { settings = client.settings })
      vim.notify("rust-analyzer: added workspace " .. ws)
    end
  end
  return root
end

local function ra_settings(root, default_settings)
  local settings = vim.deepcopy(default_settings or {})
  local manifests = root and linked[vim.fs.normalize(root)]
  if manifests and #manifests > 0 then
    settings["rust-analyzer"] = settings["rust-analyzer"] or {}
    settings["rust-analyzer"].linkedProjects = vim.deepcopy(manifests)
  end
  return settings
end

local function ra_setup_commands()
  -- Workspace members or path dependencies can change.
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("user_rust_analyzer_root", { clear = true }),
    pattern = { "Cargo.toml", "Cargo.lock" },
    callback = function() local_pkgs = {} end,
  })
  vim.api.nvim_create_user_command("RustLinked", function()
    vim.notify(vim.inspect(linked))
  end, { desc = "Show the workspaces that rust-analyzer has loaded" })
  -- After this command, `:RustAnalyzer restart` starts again with only the
  -- workspaces of the files that open from then on.
  vim.api.nvim_create_user_command("RustLinkedReset", function()
    linked = {}
  end, { desc = "Forget the loaded rust-analyzer workspaces" })
end

---@type LazySpec
return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    ft = "rust",
    dependencies = { "mason-org/mason.nvim", "saghen/blink.cmp" },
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
        root_dir = ra_root_dir,
        settings = ra_settings,
        default_settings = SETTINGS,
      }
      return {
        server = server,
        dap = { adapter = adapter, load_rust_types = true },
        tools = { enable_clippy = false },
      }
    end,
    config = function(_, opts)
      vim.g.rustaceanvim = vim.tbl_deep_extend("keep", vim.g.rustaceanvim or {}, opts)
      ra_setup_commands()
    end,
  },
  {
    "Saecki/crates.nvim",
    event = "BufRead Cargo.toml",
    opts = {
      completion = { crates = { enabled = true } },
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },
}
