-- Browser-based live preview for complex Markdown (Mermaid, KaTeX, etc.)
-- https://github.com/iamcco/markdown-preview.nvim

---@type LazySpec
return {
  "iamcco/markdown-preview.nvim",
  ft = { "markdown" },
  cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
  -- Install the node app's dependencies instead of using the prebuilt
  -- `app/bin/markdown-preview-linux` binary (mkdp#util#install), which
  -- segfaults on this machine. With no binary present, the plugin falls back
  -- to `node app/index.js`. Requires `node` on PATH (nvm) when nvim starts.
  build = "cd app && npx --yes yarn install",
  init = function()
    vim.g.mkdp_filetypes = { "markdown" }
    -- Defaults are fine (auto_close = 1, refresh_slow = 0); override here if needed.
  end,
}
