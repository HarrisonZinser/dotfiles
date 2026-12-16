-- gitsigns.nvim
-- Extends the AstroNvim core gitsigns spec
-- Documentation: https://github.com/lewis6991/gitsigns.nvim

-- Set the signs base for every attached buffer.
-- `change_base(rev, true)` stops at the first buffer that fails (for example a file
-- that does not exist in `rev`), so the other buffers keep the old base. This sets
-- the global base for new buffers, then updates each buffer on its own.
---@param rev string|nil
local function set_base(rev)
  local gs = require "gitsigns"
  gs.change_base(rev, true, function() end)

  -- Start at 1 so a callback that runs before the loop ends cannot report early.
  local failed, pending = {}, 1
  local function done()
    pending = pending - 1
    if pending == 0 and #failed > 0 then
      vim.schedule(
        function()
          vim.notify(
            ("Signs base %s not set for: %s"):format(rev or "index", table.concat(failed, ", ")),
            vim.log.levels.WARN
          )
        end
      )
    end
  end

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.b[buf].gitsigns_status_dict then
      pending = pending + 1
      -- The callback can run in a fast event, where vim.fn is not allowed.
      local name = vim.fs.basename(vim.api.nvim_buf_get_name(buf))
      vim.api.nvim_buf_call(buf, function()
        gs.change_base(rev, false, function(err)
          if err then table.insert(failed, name) end
          done()
        end)
      end)
    end
  end
  done()
end

---@type LazySpec
return {
  "lewis6991/gitsigns.nvim",
  keys = {
    -- Set signs base to a branch (session-wide)
    {
      "<Leader>gvb",
      function()
        require("snacks").picker.git_branches {
          all = true, -- Show both local and remote branches
          confirm = function(picker, item)
            picker:close()
            if item and item.branch then set_base(item.branch) end
          end,
        }
      end,
      desc = "Set signs base to branch (session)",
    },

    -- Set signs base to a commit (session-wide)
    {
      "<Leader>gvc",
      function()
        require("snacks").picker.git_log {
          confirm = function(picker, item)
            picker:close()
            if item and item.commit then
              vim.schedule(function() set_base(item.commit) end)
            else
              vim.notify("No commit selected or commit hash not found", vim.log.levels.WARN)
            end
          end,
        }
      end,
      desc = "Set signs base to commit (session)",
    },

    -- Reset signs base back to HEAD/index (session-wide)
    {
      "<Leader>gvr",
      function() set_base(nil) end,
      desc = "Reset signs base to HEAD (session)",
    },
  },
}
