-- gitsigns.nvim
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

local SIGN = { text = require("utils.icons").GitSign }
local SIGNS = {
  add = SIGN,
  change = SIGN,
  delete = SIGN,
  topdelete = SIGN,
  changedelete = SIGN,
  untracked = SIGN,
}

local function on_attach(bufnr)
  local gs = require "gitsigns"
  local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc }) end
  local function selection() return { vim.fn.line ".", vim.fn.line "v" } end

  map("n", "<Leader>gl", function() gs.blame_line() end, "View Git blame")
  map("n", "<Leader>gL", function() gs.blame_line { full = true } end, "View full Git blame")
  map("n", "<Leader>gp", function() gs.preview_hunk_inline() end, "Preview Git hunk")
  map("n", "<Leader>gr", function() gs.reset_hunk() end, "Reset Git hunk")
  map("x", "<Leader>gr", function() gs.reset_hunk(selection()) end, "Reset Git hunk")
  map("n", "<Leader>gR", function() gs.reset_buffer() end, "Reset Git buffer")
  map("n", "<Leader>gs", function() gs.stage_hunk() end, "Stage/Unstage Git hunk")
  map("x", "<Leader>gs", function() gs.stage_hunk(selection()) end, "Stage Git hunk")
  map("n", "<Leader>gS", function() gs.stage_buffer() end, "Stage Git buffer")
  map("n", "<Leader>gd", function() gs.diffthis() end, "View Git diff")
  map("n", "[G", function() gs.nav_hunk "first" end, "First Git hunk")
  map("n", "]G", function() gs.nav_hunk "last" end, "Last Git hunk")
  map("n", "]g", function() gs.nav_hunk "next" end, "Next Git hunk")
  map("n", "[g", function() gs.nav_hunk "prev" end, "Previous Git hunk")
  map({ "o", "x" }, "ig", ":<C-U>Gitsigns select_hunk<CR>", "inside Git hunk")
end

---@type LazySpec
return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPost", "BufNewFile" },
  opts = { signs = SIGNS, signs_staged = SIGNS, on_attach = on_attach },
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
