local function autocmd(event, name, opts)
  opts.group = vim.api.nvim_create_augroup("user_" .. name, { clear = true })
  vim.api.nvim_create_autocmd(event, opts)
end

autocmd("TextYankPost", "highlight_yank", { callback = function() vim.hl.on_yank() end })

autocmd({ "FocusGained", "TermClose", "TermLeave" }, "checktime", {
  desc = "Reload files changed outside of Neovim",
  callback = function()
    if vim.bo.buftype ~= "nofile" then vim.cmd.checktime() end
  end,
})

autocmd("BufWritePre", "create_dir", {
  desc = "Create missing parent directories on save",
  callback = function(args)
    if not vim.bo[args.buf].buflisted or args.match:match "^%w+:[\\/][\\/]" then return end
    vim.fn.mkdir(vim.fn.fnamemodify(vim.uv.fs_realpath(args.match) or args.match, ":p:h"), "p")
  end,
})

autocmd("BufReadPost", "restore_cursor", {
  desc = "Go to the last cursor position",
  callback = function(args)
    if vim.b[args.buf].last_loc_restored or vim.bo[args.buf].filetype == "gitcommit" then return end
    vim.b[args.buf].last_loc_restored = true
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(args.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

autocmd("BufReadPost", "large_buf", {
  desc = "Turn off expensive features in large files",
  callback = function(args)
    if not require("utils.buffers").is_large(args.buf) then return end
    vim.opt_local.list = false
    vim.b[args.buf].autoformat = false
    vim.b[args.buf].completion = false
    vim.notify "Large file: some features are off"
  end,
})

autocmd("FileType", "foldexpr", {
  desc = "Keep our fold expression where a runtime ftplugin sets the treesitter one",
  callback = vim.schedule_wrap(function(args)
    for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
      if vim.wo[win][0].foldexpr == "v:lua.vim.treesitter.foldexpr()" then vim.wo[win][0].foldexpr = vim.go.foldexpr end
    end
  end),
})

autocmd("FileType", "unlist_quickfix", { pattern = "qf", callback = function() vim.opt_local.buflisted = false end })

autocmd("BufWinEnter", "q_close", {
  desc = "Close help, quickfix and scratch windows with q",
  callback = function(args)
    if not vim.tbl_contains({ "help", "nofile", "quickfix" }, vim.bo[args.buf].buftype) then return end
    if vim.api.nvim_buf_call(args.buf, function() return vim.fn.maparg("q", "n", false, true).buffer == 1 end) then
      return
    end
    vim.keymap.set(
      "n",
      "q",
      "<Cmd>close<CR>",
      { desc = "Close window", buffer = args.buf, silent = true, nowait = true }
    )
  end,
})

autocmd("BufEnter", "auto_quit", {
  desc = "Quit if only sidebars are left",
  callback = function()
    local wins = vim.tbl_filter(
      function(win) return vim.api.nvim_win_get_config(win).relative == "" end,
      vim.api.nvim_tabpage_list_wins(0)
    )
    local seen = {}
    for _, win in ipairs(wins) do
      local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
      if (ft ~= "aerial" and ft ~= "neo-tree") or seen[ft] then return end
      seen[ft] = true
    end
    -- neo-tree closes itself if it is the only window
    if #wins == 0 or (#wins == 1 and not seen.aerial) then return end
    if #vim.api.nvim_list_tabpages() > 1 then
      vim.cmd.tabclose()
    else
      vim.cmd.qall()
    end
  end,
})

-- Show search highlights only while searching
local busy = false
vim.on_key(function(char)
  if busy then return end
  local mode, key, hl = vim.fn.mode(), vim.fn.keytrans(char), nil
  if mode == "n" then
    hl = vim.tbl_contains({ "<CR>", "n", "N", "*", "#", "?", "/" }, key)
  elseif mode == "r" then
    hl = true
  elseif mode == "c" and key == "<CR>" then
    local cmd = vim.fn.getcmdline()
    if cmd:match "^s" or cmd:match "^%%s" or cmd:match "^'<,'>s" then hl = true end
  end
  if hl == nil then return end
  if vim.o.hlsearch ~= hl then vim.o.hlsearch = hl end
  busy = true
  vim.schedule(function() busy = false end)
end, vim.api.nvim_create_namespace "auto_hlsearch")

-- Underline URLs
local URL = [[\v\c%(https?|ftp|file|ssh|git)://[[:alnum:]%$&+,:;=?@#_~./!*()-]+]]
vim.g.highlight_urls = true
local function set_url_match()
  for _, match in ipairs(vim.fn.getmatches()) do
    if match.group == "HighlightURL" then vim.fn.matchdelete(match.id) end
  end
  if vim.g.highlight_urls then vim.fn.matchadd("HighlightURL", URL, 15) end
end
autocmd({ "VimEnter", "WinEnter", "FileType" }, "highlight_url", { callback = set_url_match })
autocmd({ "VimEnter", "ColorScheme" }, "highlight_url_color", {
  callback = function() vim.api.nvim_set_hl(0, "HighlightURL", { default = true, underline = true }) end,
})
autocmd("User", "highlight_url_toggle", {
  pattern = "HighlightURLToggle",
  callback = function()
    vim.iter(vim.api.nvim_list_wins()):each(function(win) vim.api.nvim_win_call(win, set_url_match) end)
  end,
})

-- smart-splits sets kitty's IS_NVIM user var by writing to stdout, which goes nowhere when
-- Neovim runs as a headless server (nvs). Send it to the attached UI instead, otherwise
-- kitty keeps <C-h/j/k/l> and <A-h/j/k/l> for itself. nvs clears the var on detach.
autocmd({ "UIEnter", "VimResume" }, "kitty_is_nvim", {
  desc = "Tell kitty that Neovim has the focus of this window",
  callback = function()
    if vim.env.KITTY_LISTEN_ON then vim.api.nvim_ui_send "\027]1337;SetUserVar=IS_NVIM=MQo\007" end
  end,
})
