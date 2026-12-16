local PARSERS = {
  "bash",
  "c",
  "cpp",
  "json",
  "lua",
  "luap",
  "markdown",
  "markdown_inline",
  "python",
  "query",
  "rust",
  "toml",
  "vim",
  "vimdoc",
  "yaml",
}

local function select_map(lhs, query, desc)
  vim.keymap.set(
    { "x", "o" },
    lhs,
    function() require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects") end,
    { desc = desc }
  )
end

---@type LazySpec
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    dependencies = { "mason-org/mason.nvim" },
    config = function()
      local ts = require "nvim-treesitter"
      -- Building parsers needs the tree-sitter CLI, which Mason installs on first start.
      local function install()
        if vim.fn.executable "tree-sitter" == 0 then return end
        local installed = ts.get_installed()
        local missing = vim.tbl_filter(function(lang) return not vim.list_contains(installed, lang) end, PARSERS)
        if #missing > 0 then ts.install(missing) end
      end
      install()
      local group = vim.api.nvim_create_augroup("user_treesitter", { clear = true })
      vim.api.nvim_create_autocmd("User", { group = group, pattern = "MasonToolsUpdateCompleted", callback = install })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        callback = function(args)
          if require("utils.buffers").is_large(args.buf) then return end
          local lang = vim.treesitter.language.get_lang(args.match)
          if not lang or not pcall(vim.treesitter.start, args.buf, lang) then return end
          if vim.treesitter.query.get(lang, "indents") then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      require("nvim-treesitter-textobjects").setup { select = { lookahead = true }, move = { set_jumps = true } }

      for key, name in pairs {
        k = "block",
        c = "class",
        ["?"] = "conditional",
        f = "function",
        o = "loop",
        a = "parameter",
      } do
        local label = name == "parameter" and "argument" or name
        select_map("a" .. key, "@" .. name .. ".outer", "around " .. label)
        select_map("i" .. key, "@" .. name .. ".inner", "inside " .. label)
      end

      for key, query in pairs { k = "@block.outer", f = "@function.outer", a = "@parameter.inner" } do
        local label = ({ k = "block", f = "function", a = "argument" })[key]
        local upper = key:upper()
        local function move(lhs, fn, desc)
          vim.keymap.set(
            { "n", "x", "o" },
            lhs,
            function() require("nvim-treesitter-textobjects.move")[fn](query, "textobjects") end,
            { desc = desc .. " " .. label }
          )
        end
        move("]" .. key, "goto_next_start", "Next start of")
        move("]" .. upper, "goto_next_end", "Next end of")
        move("[" .. key, "goto_previous_start", "Previous start of")
        move("[" .. upper, "goto_previous_end", "Previous end of")
        vim.keymap.set(
          "n",
          ">" .. upper,
          function() require("nvim-treesitter-textobjects.swap").swap_next(query) end,
          { desc = "Swap next " .. label }
        )
        vim.keymap.set(
          "n",
          "<" .. upper,
          function() require("nvim-treesitter-textobjects.swap").swap_previous(query) end,
          { desc = "Swap previous " .. label }
        )
      end
    end,
  },
  { "windwp/nvim-ts-autotag", event = { "BufReadPost", "BufNewFile" }, opts = {} },
}
