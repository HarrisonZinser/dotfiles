-- Machine-specific config, kept out of this repo
local dir = vim.fn.expand "~/.config/nvim-local"
if not vim.uv.fs_stat(dir) then return {} end

---@type LazySpec
return { { dir = dir, name = "nvim-local", lazy = false } }
