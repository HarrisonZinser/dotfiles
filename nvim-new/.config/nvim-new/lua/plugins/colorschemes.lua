-- Colorschemes. Switch with <Leader>ft (lua/utils/theme_picker.lua: dark/light grouped, previews as you move).
-- The last chosen scheme is saved and restored on the next start.
--
-- Themes are loaded eagerly (`lazy = false`) so they all show up in the picker; they only
-- add a `colors/` dir to the runtimepath, so the startup cost is negligible.

local default = "nightfox"
local state_file = vim.fn.stdpath "state" .. "/colorscheme"

local function saved_colorscheme()
  local ok, lines = pcall(vim.fn.readfile, state_file)
  return ok and lines[1] and lines[1] ~= "" and lines[1] or nil
end

local function apply_saved_colorscheme()
  local name = saved_colorscheme() or default
  if not pcall(vim.cmd.colorscheme, name) then vim.cmd.colorscheme(default) end

  -- Persist whatever is active after any switch. The picker restores the original scheme on
  -- cancel, which fires ColorScheme again, so previews never stick.
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("persist_colorscheme", { clear = true }),
    callback = function()
      local current = vim.g.colors_name
      if current and current ~= "" then pcall(vim.fn.writefile, { current }, state_file) end
    end,
  })
end

local function theme(spec)
  return vim.tbl_extend("keep", spec, { lazy = false, priority = 1000 })
end

---@type LazySpec
return {
  -- nightfox, dayfox, dawnfox, duskfox, nordfox, terafox, carbonfox
  -- Lower priority than the other themes so it loads last and applies the saved scheme
  -- once every theme's setup() has run.
  theme {
    "EdenEast/nightfox.nvim",
    priority = 999,
    config = function(_, opts)
      require("nightfox").setup(opts)
      apply_saved_colorscheme()
    end,
  },

  -- catppuccin, catppuccin-mocha, catppuccin-macchiato, catppuccin-frappe, catppuccin-latte
  theme {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "auto", -- `catppuccin` follows 'background': mocha when dark, latte when light
      auto_integrations = true,
    },
  },

  -- onedark, onedark_vivid, onedark_dark, onelight
  theme { "olimorris/onedarkpro.nvim", opts = {} },

  -- tokyonight-night, tokyonight-storm, tokyonight-moon, tokyonight-day
  theme { "folke/tokyonight.nvim", opts = {} },

  -- kanagawa-wave, kanagawa-dragon, kanagawa-lotus
  theme { "rebelot/kanagawa.nvim", opts = { compile = false } },

  -- rose-pine-main, rose-pine-moon, rose-pine-dawn
  theme { "rose-pine/neovim", name = "rose-pine", opts = {} },

  -- cyberdream, cyberdream-light: high-contrast, vivid colors on a near-black background
  theme { "scottmckendry/cyberdream.nvim", opts = {} },

  -- github_dark, github_dark_default, github_dark_dimmed, github_dark_high_contrast, ...
  theme {
    "projekt0n/github-nvim-theme",
    name = "github-theme",
    config = function() require("github-theme").setup {} end,
  },

  -- moonfly: very dark background with crisp, saturated syntax colors
  theme { "bluz71/vim-moonfly-colors", name = "moonfly" },

  -- dracula, dracula-soft
  theme { "Mofiqul/dracula.nvim", opts = {} },
}
