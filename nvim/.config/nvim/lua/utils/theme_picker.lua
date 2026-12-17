-- Colorscheme picker grouped by background: dark themes first, then light ones, each tagged.
-- Neovim's built-in schemes ($VIMRUNTIME/colors) are left out.
--
-- Each theme is classified by actually loading it and measuring the brightness of its `Normal`
-- background (~60 ms for ~50 themes). That runs on the first open and is cached for the session.
local M = {}

local LIGHT_THRESHOLD = 0.5 -- relative luminance, 0 (black) to 1 (white)

local cache ---@type table<string, boolean>? theme name -> is light; nil until first probe

local function luminance(rgb)
  local r, g, b = bit.rshift(rgb, 16), bit.band(bit.rshift(rgb, 8), 0xff), bit.band(rgb, 0xff)
  return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255
end

--- Load each theme without firing autocmds and read its background. Themes that fail to load
--- are left out. Restores the original theme afterwards.
local function probe(names)
  local original, background = vim.g.colors_name or "default", vim.o.background
  local result = {}
  for _, name in ipairs(names) do
    if pcall(vim.cmd, "noautocmd colorscheme " .. name) then
      local bg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
      -- Transparent themes have no Normal background: trust the 'background' they set
      if bg then
        result[name] = luminance(bg) > LIGHT_THRESHOLD
      else
        result[name] = vim.o.background == "light"
      end
    end
  end
  -- Restore with autocmds on: every scheme ran `:hi clear`, which also wiped the highlights plugins
  -- define in their ColorScheme autocmds (statusline, picker, ...). They need to run again.
  vim.cmd("noautocmd set background=" .. background)
  if not pcall(vim.cmd.colorscheme, original) then vim.cmd.colorscheme "default" end
  vim.o.background = background
  return result
end

local function finder()
  local runtime = vim.fs.normalize(vim.env.VIMRUNTIME) .. "/"
  local items, seen = {}, {}
  for _, item in ipairs(require("snacks.picker.source.vim").colorschemes()) do
    if not seen[item.text] and not vim.startswith(vim.fs.normalize(item.file), runtime) then
      seen[item.text] = true
      items[#items + 1] = item
    end
  end

  cache = cache or probe(vim.tbl_map(function(item) return item.text end, items))
  items = vim.tbl_filter(function(item) return cache[item.text] ~= nil end, items)
  for _, item in ipairs(items) do
    item.light = cache[item.text]
    item.group = item.light and 2 or 1
  end

  table.sort(items, function(a, b)
    if a.group ~= b.group then return a.group < b.group end
    return a.text < b.text
  end)
  return items
end

local function format(item)
  local tag = item.light and { "󰖨 light ", "DiagnosticWarn" } or { "󰖔 dark  ", "DiagnosticInfo" }
  return { tag, { item.text } }
end

function M.open()
  require("snacks").picker.colorschemes {
    finder = finder,
    format = format,
    -- Keep dark above light while searching too. With an empty query the finder's order is used.
    sort = { fields = { "group", "score:desc", "idx" } },
  }
end

return M
