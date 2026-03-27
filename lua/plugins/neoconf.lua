-- Configure neoconf.nvim to use .nvim instead of .vscode
return {
  "folke/neoconf.nvim",
  opts = {
    -- Import settings from these files (in order)
    import = {
      vscode = false, -- Completely ignore .vscode directory
      coc = false,    -- Disable coc-settings.json
      nlsp = false,   -- Disable nlsp-settings.json
    },
    -- Look for settings in .nvim directory instead
    local_settings = ".nvim/settings.json",  -- Use .nvim/settings.json
    global_settings = "neoconf.json",
  },
}
