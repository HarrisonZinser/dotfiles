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

-- Root selection: one rust-analyzer for each Cargo workspace. A file whose
-- crate is a local package of a running server (a workspace member or a path
-- dependency) joins that server. Thus a jump from catalog/imu into core does
-- not start a second server for all of core.

local last_root -- root of the server of the last Rust buffer entered
local local_pkgs = {} -- root -> { [package dir] = true }, or false on failure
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
local function metadata_cmd(root)
  if not host then
    local out = vim.system({ "rustc", "-vV" }, { text = true }):wait()
    host = (out.stdout or ""):match "host: (%S+)" or "x86_64-unknown-linux-gnu"
  end
  return {
    "cargo", "metadata", "--format-version", "1", "--offline",
    "--filter-platform", host, "--manifest-path", root .. "/Cargo.toml",
  }
end

-- Fills the cache in the background, so the first jump does not wait.
local function warm_local_pkgs(root)
  if local_pkgs[root] ~= nil then return end
  vim.system(metadata_cmd(root), { text = true }, function(out)
    vim.schedule(function()
      if local_pkgs[root] == nil then local_pkgs[root] = parse_local_pkgs(out) end
    end)
  end)
end

local function get_local_pkgs(root)
  if local_pkgs[root] == nil then
    local_pkgs[root] = parse_local_pkgs(vim.system(metadata_cmd(root), { text = true }):wait())
  end
  return local_pkgs[root]
end

local function ra_root_dir(file_name, default_fn)
  local crate_dir = vim.fs.root(file_name, "Cargo.toml")
  if crate_dir then
    crate_dir = vim.fs.normalize(crate_dir)
    -- Roots of the running servers, last used first.
    local roots, seen = {}, {}
    local function add(root)
      if root and not seen[root] then
        seen[root] = true
        roots[#roots + 1] = root
      end
    end
    add(last_root)
    for _, client in ipairs(vim.lsp.get_clients { name = "rust-analyzer" }) do
      add(client.config.root_dir)
    end
    for _, root in ipairs(roots) do
      local set = get_local_pkgs(root)
      if set and set[crate_dir] then return root end
    end
  end
  return default_fn(file_name)
end

local function track_ra_roots()
  local group = vim.api.nvim_create_augroup("user_rust_analyzer_root", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "LspAttach" }, {
    group = group,
    callback = function(args)
      local client = vim.lsp.get_clients({ bufnr = args.buf, name = "rust-analyzer" })[1]
      local root = client and client.config.root_dir
      if root then
        last_root = root
        warm_local_pkgs(root)
      end
    end,
  })
  -- Workspace members or path dependencies can change.
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    pattern = { "Cargo.toml", "Cargo.lock" },
    callback = function() local_pkgs = {} end,
  })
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

      -- Memory limit for each rust-analyzer and its cargo child processes. Past
      -- the limit the kernel stops only this scope, so the machine does not swap.
      -- Override with RA_MEMORY_MAX, for example RA_MEMORY_MAX=12G.
      local ra_cmd = { "rust-analyzer" }
      if vim.fn.executable "systemd-run" == 1 then
        ra_cmd = {
          "systemd-run", "--user", "--scope", "--quiet", "--collect",
          "-p", "MemoryMax=" .. (vim.env.RA_MEMORY_MAX or "8G"),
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
      track_ra_roots()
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
