# AGENTS.md - AstroNvim Configuration Guide

This is an AstroNvim v5 configuration for Neovim. This file provides guidance for coding agents working in this repository.

## Project Structure

```
.
├── init.lua                 # Bootstrap file (DO NOT EDIT unless necessary)
├── lua/
│   ├── lazy_setup.lua      # Lazy.nvim plugin manager configuration
│   ├── community.lua       # AstroCommunity plugin imports (currently disabled)
│   ├── polish.lua          # Final setup customizations (currently disabled)
│   └── plugins/            # Plugin configurations
│       ├── astrocore.lua   # Core features, options, mappings (currently disabled)
│       ├── astrolsp.lua    # LSP configuration (active)
│       ├── astroui.lua     # UI customization (currently disabled)
│       ├── mason.lua       # Tool installer configuration (active)
│       ├── none-ls.lua     # Formatter/linter configuration (active)
│       ├── treesitter.lua  # Syntax highlighting (currently disabled)
│       └── user.lua        # User plugins (currently disabled)
└── .stylua.toml            # Lua formatting rules

```

## Build/Test/Lint Commands

### Neovim Testing
```bash
# Launch Neovim to test configuration
nvim

# Check for errors on startup
nvim --headless "+Lazy! sync" +qa

# Update plugins
nvim --headless "+Lazy! update" +qa
```

### Lua Formatting
```bash
# Format all Lua files (uses .stylua.toml config)
stylua .

# Format a single file
stylua lua/plugins/astrolsp.lua

# Check formatting without modifying files
stylua --check .
```

### Lua Linting
```bash
# Lint all Lua files (uses selene.toml config)
selene lua/

# Lint a single file
selene lua/plugins/astrolsp.lua
```

### No Test Suite
This is a Neovim configuration repository with no automated test suite. Verify changes by:
1. Running `nvim` to ensure no startup errors
2. Testing specific functionality manually within Neovim
3. Checking `:checkhealth` for configuration issues

## Code Style Guidelines

### File Structure
- **Plugin files**: All plugin configurations go in `lua/plugins/` directory
- **Disabled files**: Many template files start with `if true then return {} end` - remove this line to activate
- **Entry point**: `init.lua` bootstraps Lazy.nvim, which loads `lazy_setup.lua`, then `polish.lua`

### Lua Formatting (StyLua Configuration)
```toml
column_width = 120              # Maximum line length
indent_type = "Spaces"          # Use spaces, not tabs
indent_width = 2                # 2 spaces per indent level
quote_style = "AutoPreferDouble" # Prefer double quotes
call_parentheses = "None"       # Remove parentheses from function calls when possible
collapse_simple_statement = "Always" # Collapse simple statements
```

### Naming Conventions
- **Files**: Use lowercase with underscores (e.g., `lazy_setup.lua`, `none-ls.lua`)
- **Variables**: Use snake_case for local variables
- **Functions**: Use snake_case
- **Constants**: Use UPPER_SNAKE_CASE
- **Tables**: Use snake_case

### Imports and Requires
```lua
-- Prefer local requires at the top of functions, not file-level
return {
  "nvimtools/none-ls.nvim",
  opts = function(_, opts)
    local null_ls = require "null-ls"  -- Local require inside function
    -- ...
  end,
}

-- Use dot notation without parentheses
local astrocore = require "astrocore"
-- NOT: local astrocore = require("astrocore")
```

### Type Annotations
```lua
-- Use Lua Language Server annotations
---@type LazySpec
return { ... }

---@type AstroLSPOpts
opts = { ... }

---@diagnostic disable: missing-fields  -- Suppress specific diagnostics when needed
```

### Comments
```lua
-- Single-line comments use double dashes
-- Configuration documentation can be found with `:h astrolsp`

-- Group related settings with blank lines
-- Block comments for sections:
-- == Examples of Adding Plugins ==
```

### Function Definitions
```lua
-- Prefer function keyword for named functions
function(plugin, opts)
  -- function body
end

-- Anonymous functions in configs
callback = function(args)
  if require("astrolsp").config.features.codelens then
    vim.lsp.codelens.refresh { bufnr = args.buf }
  end
end
```

### Table Formatting
```lua
-- Use trailing commas
opts = {
  ensure_installed = {
    "lua-language-server",
    "basedpyright",
    "stylua",
  },
}

-- Align values for readability when appropriate
features = {
  codelens = true,        -- enable/disable codelens
  inlay_hints = false,    -- enable/disable inlay hints
  semantic_tokens = true, -- enable/disable semantic tokens
}
```

### String Formatting
```lua
-- Use string.format for complex interpolation
vim.api.nvim_echo({
  { ("Error cloning lazy.nvim:\n%s\n"):format(result), "ErrorMsg" },
}, true, {})

-- Use concatenation for simple cases
local path = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
```

### Error Handling
```lua
-- Use pcall for operations that might fail
if not pcall(require, "lazy") then
  vim.api.nvim_echo({ { "Unable to load lazy", "ErrorMsg" } }, true, {})
  vim.fn.getchar()
  vim.cmd.quit()
end

-- Check conditions before proceeding
if not (vim.env.LAZY or (vim.uv or vim.loop).fs_stat(lazypath)) then
  -- handle missing dependency
end
```

### Plugin Configuration Patterns
```lua
-- Standard plugin spec structure
return {
  "author/plugin-name",
  dependencies = { "other/plugin" },
  event = "BufRead",  -- Lazy-load on event
  opts = {
    -- options passed to plugin.setup()
  },
  config = function(plugin, opts)
    -- Custom configuration
    require "astronvim.plugins.configs.plugin"(plugin, opts)
  end,
}
```

### LSP Configuration
```lua
-- Configure language servers in astrolsp.lua
servers = {
  "basedpyright",  -- Enable servers not installed via Mason
}

config = {
  basedpyright = {
    settings = {
      basedpyright = {
        analysis = {
          typeCheckingMode = "basic",
        },
      },
    },
  },
}
```

## Language-Specific Configuration

### Python
- **LSP**: basedpyright (enabled in `astrolsp.lua`)
- **Linter**: ruff (configured in `none-ls.lua` and `mason.lua`)
- **Formatter**: ruff_format (configured in `none-ls.lua`)
- **Type checking**: basic mode

### Lua
- **LSP**: lua-language-server (lua_ls, installed via Mason)
- **Formatter**: stylua (enforced via `.stylua.toml`)
- **Linter**: selene (configured via `selene.toml`)
- **Standard**: neovim (lua51 base with vim global)

## Common Tasks

### Adding a New Plugin
1. Create or edit a file in `lua/plugins/`
2. Return a LazySpec table with plugin configuration
3. Remove `if true then return {} end` if editing a template file

### Configuring LSP
1. Edit `lua/plugins/astrolsp.lua`
2. Add server name to `servers` table
3. Add configuration to `config` table if needed
4. Add to Mason installer in `lua/plugins/mason.lua`

### Adding Formatters/Linters
1. Edit `lua/plugins/none-ls.lua`
2. Add null-ls builtin source
3. Add to Mason installer in `lua/plugins/mason.lua`

### Modifying Key Mappings
1. Edit `lua/plugins/astrocore.lua` (remove disable line first)
2. Add mappings to `opts.mappings` table
3. Use mode as first key (e.g., `n`, `v`, `i`)

## Important Notes

- **DO NOT EDIT** `init.lua` unless absolutely necessary - it bootstraps the system
- **Respect disabled files**: Many template files start disabled with `if true then return {} end`
- **Format on save**: Enabled globally with 1000ms timeout (configured in `astrolsp.lua`)
- **Leader keys**: Space (` `) is leader, comma (`,`) is localleader
- **Plugin manager**: Uses Lazy.nvim with automatic installation
- **No tests**: Verify changes by launching Neovim and testing manually
