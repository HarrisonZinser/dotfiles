-- Fill in markdown heading colors for colorschemes that don't provide them.
--
-- Themes with a render-markdown integration (catppuccin, tokyonight, ...) are left alone. For the
-- rest, headings get one color per level taken from the theme's own palette (its terminal colors,
-- falling back to syntax groups), and render-markdown's heading bars get a tint of that color
-- blended into the background. Runs on every colorscheme change.

local M = {}

-- Heading colors H1..H6, as a fixed order of hues so the hierarchy reads the same in every theme.
-- `term` is the ANSI terminal color index; `group` is the fallback when the theme sets none.
local HUES = {
  { term = 5, group = "Keyword" }, -- magenta
  { term = 4, group = "Function" }, -- blue
  { term = 6, group = "Special" }, -- cyan
  { term = 2, group = "String" }, -- green
  { term = 3, group = "Type" }, -- yellow
  { term = 1, group = "DiagnosticError" }, -- red
}
local TINT = 0.2 -- how much heading color goes into the heading bar background

local function get(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end
local function heading(level) return ("@markup.heading.%d.markdown"):format(level) end

local function hue_color(hue)
  local term = vim.g["terminal_color_" .. hue.term]
  if type(term) == "string" and term:match "^#%x%x%x%x%x%x$" then return tonumber(term:sub(2), 16) end
  return get(hue.group).fg
end

local function blend(fg, bg, alpha)
  local out = 0
  for _, shift in ipairs { 65536, 256, 1 } do
    local f, b = math.floor(fg / shift) % 256, math.floor(bg / shift) % 256
    out = out + math.floor(f * alpha + b * (1 - alpha) + 0.5) * shift
  end
  return out
end

-- True when the theme colors heading levels differently (not all the same, not all unset).
local function theme_has_level_colors()
  local first = get(heading(1)).fg
  for level = 2, 6 do
    if get(heading(level)).fg ~= first then return true end
  end
  return false
end

-- True when the theme itself defines the heading bars, rather than render-markdown's default link.
-- (`:hi clear` restores that default link but drops its `default` flag, so compare the link too.)
local function theme_has_heading_bars(default_link)
  local hl = vim.api.nvim_get_hl(0, { name = "RenderMarkdownH1Bg" })
  return next(hl) ~= nil and not hl.default and hl.link ~= default_link
end

function M.apply()
  local ok, rm_colors = pcall(require, "render-markdown.core.colors")
  local has_bars = theme_has_heading_bars(ok and rm_colors.colors.H1Bg or nil)

  -- render-markdown sets its default links only once, and a colorscheme switch clears them, so
  -- restore them. `default = true` keeps anything the theme defined itself.
  if ok then
    for name, link in pairs(rm_colors.colors) do
      vim.api.nvim_set_hl(0, "RenderMarkdown" .. name, { link = link, default = true })
    end
  end

  if not theme_has_level_colors() then
    for level, hue in ipairs(HUES) do
      vim.api.nvim_set_hl(0, heading(level), { fg = hue_color(hue), bold = true })
    end
  end

  if not has_bars then
    local bg = get("Normal").bg or (vim.o.background == "light" and 0xffffff or 0x000000)
    for level = 1, 6 do
      local fg = get(heading(level)).fg
      if fg then
        vim.api.nvim_set_hl(0, "RenderMarkdownH" .. level .. "Bg", { fg = fg, bg = blend(fg, bg, TINT), bold = true })
      end
    end
  end

  -- Some themes (e.g. nightfox) leave underlined markup without an underline.
  if next(get "@markup.underline") == nil then vim.api.nvim_set_hl(0, "@markup.underline", { underline = true }) end

  -- render-markdown caches colors derived from these groups (sign column, borders); rebuild them.
  if ok and rm_colors.reload then pcall(rm_colors.reload) end
end

function M.setup()
  M.apply()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("markdown_highlights", { clear = true }),
    callback = M.apply,
  })
end

return M
