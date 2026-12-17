-- Per-project LSP settings from `.nvim/settings.json`, in the neoconf format:
--   { "lspconfig": { "basedpyright": { "basedpyright.analysis.typeCheckingMode": "strict" } } }
local M = {}

local function expand(tbl)
  if type(tbl) ~= "table" or vim.islist(tbl) then return tbl end
  local out = {}
  for key, value in pairs(tbl) do
    local nested = expand(value)
    local parts = vim.split(key, ".", { plain = true })
    for i = #parts, 1, -1 do
      nested = { [parts[i]] = nested }
    end
    out = vim.tbl_deep_extend("force", out, nested)
  end
  return out
end

---@param server string LSP server name
---@param root string?
---@return table
function M.get(server, root)
  local file = root and vim.fs.find(".nvim/settings.json", { path = root, upward = true, type = "file" })[1]
  if not file then return {} end
  local text = table.concat(vim.fn.readfile(file), "\n")
  local ok, json = pcall(vim.json.decode, require("plenary.json").json_strip_comments(text, {}))
  if not ok then
    vim.notify(("Cannot parse %s"):format(file), vim.log.levels.WARN)
    return {}
  end
  local settings = vim.tbl_get(expand(json), "lspconfig", server)
  return type(settings) == "table" and settings or {}
end

--- `before_init` hook. The client already holds a reference to
--- `config.settings`, so change that table in place.
function M.before_init(_, config)
  local merged = vim.tbl_deep_extend("force", config.settings or {}, M.get(config.name, config.root_dir))
  config.settings = config.settings or {}
  for key, value in pairs(merged) do
    config.settings[key] = value
  end
end

return M
