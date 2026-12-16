-- Open kitty's scrollback in Neovim (kitty_mod+h / kitty_mod+g, mapped in kitty.conf).
---@type LazySpec
return {
  "mikesmithgh/kitty-scrollback.nvim",
  lazy = true,
  cmd = { "KittyScrollbackGenerateKittens", "KittyScrollbackCheckHealth", "KittyScrollbackGenerateCommandLineEditing" },
  event = { "User KittyScrollbackLaunch" },
  config = function() require("kitty-scrollback").setup() end,
}
