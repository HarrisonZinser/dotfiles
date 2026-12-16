---@type LazySpec
return {
  "folke/todo-comments.nvim",
  opts = {
    highlight = {
      -- Add additional pattern to match TODO with ticket references
      -- The default pattern .*<(KEYWORDS)\s*: will still match TODO:
      -- This pattern will match TODO (ABC-1234): format
      -- The outer parentheses capture the full match for highlighting
      -- The inner (KEYWORDS) captures the keyword name
      pattern = {
        [[.*<(KEYWORDS)\s*:]], -- Default pattern for TODO:, FIXME:, etc.
        [[.*<((KEYWORDS)\s*\([^)]+\)):]], -- Pattern for TODO (TICKET-123): - highlights everything including parens and colon
      },
    },
  },
}
