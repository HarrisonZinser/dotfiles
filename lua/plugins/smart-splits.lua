-- AstroNvim ships smart-splits and maps <C-h/j/k/l> / <C-arrows>; this only adds the
-- multiplexer side. The build step copies the kittens kitty.conf uses for pane navigation.
---@type LazySpec
return {
  "mrjones2014/smart-splits.nvim",
  build = "./kitty/install-kittens.bash",
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        -- Alt+h/j/k/l resizes, matching the tmux and kitty bindings
        maps.n["<A-h>"] = { function() require("smart-splits").resize_left() end, desc = "Resize split left" }
        maps.n["<A-j>"] = { function() require("smart-splits").resize_down() end, desc = "Resize split down" }
        maps.n["<A-k>"] = { function() require("smart-splits").resize_up() end, desc = "Resize split up" }
        maps.n["<A-l>"] = { function() require("smart-splits").resize_right() end, desc = "Resize split right" }
      end,
    },
  },
}
