-- Keymap for toggling comment block folds. Logic is in `lua/doc_folds.lua`.

---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    mappings = {
      n = {
        ["<Leader>uk"] = {
          function() require("doc_folds").toggle() end,
          desc = "Toggle comment block folds",
        },
        ["<Leader>uK"] = {
          function() require("doc_folds").toggle_doc() end,
          desc = "Toggle doc comment folds",
        },
      },
    },
  },
}
