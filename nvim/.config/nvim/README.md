# Neovim config

Plain [lazy.nvim](https://github.com/folke/lazy.nvim) config, no distribution. Needs Neovim 0.12+, `git`, `rg`,
`node`, a C compiler and a Nerd Font. Mason installs the language servers and tools on first start.
Rust also needs `rustup component add rust-analyzer`.

- `lua/config/`: options, keymaps, autocmds, `<Leader>u` toggles, LSP servers
- `lua/plugins/`: one file per area, each with its own keymaps
- `lua/utils/`: small helpers
- `after/`: filetype settings and queries
- `~/.config/nvim-local/`: optional plugin directory for machine-specific config, not in this repo

Project settings: `.nvim.lua` (trusted with `:trust`) and `.nvim/settings.json` for LSP servers.
Format Lua with `stylua .`.
