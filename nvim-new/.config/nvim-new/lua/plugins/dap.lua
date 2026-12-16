local icons = require "utils.icons"

local function dap(fn, ...)
  local args = { ... }
  return function() require("dap")[fn](unpack(args)) end
end
local function conditional_breakpoint()
  vim.ui.input({ prompt = "Condition: " }, function(condition)
    if condition then require("dap").set_breakpoint(condition) end
  end)
end

---@type LazySpec
return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      {
        "jay-babu/mason-nvim-dap.nvim",
        dependencies = { "mason-org/mason.nvim" },
        cmd = { "DapInstall", "DapUninstall" },
        opts = { ensure_installed = {}, handlers = {} },
      },
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
        opts = { floating = { border = "rounded" } },
        config = function(_, opts)
          local listeners, dapui = require("dap").listeners, require "dapui"
          listeners.after.event_initialized.dapui_config = function() dapui.open() end
          listeners.before.event_terminated.dapui_config = function() dapui.close() end
          listeners.before.event_exited.dapui_config = function() dapui.close() end
          dapui.setup(opts)
        end,
      },
      { "rcarriga/cmp-dap", dependencies = { "saghen/blink.cmp" } },
    },
    keys = {
      -- <F17> = Shift+F5, <F21> = Shift+F9, <F23> = Shift+F11, <F29> = Control+F5
      { "<F5>", dap "continue", desc = "Debugger: Start" },
      { "<F17>", dap "terminate", desc = "Debugger: Stop" },
      { "<F29>", dap "restart_frame", desc = "Debugger: Restart" },
      { "<F6>", dap "pause", desc = "Debugger: Pause" },
      { "<F9>", dap "toggle_breakpoint", desc = "Debugger: Toggle Breakpoint" },
      { "<F21>", conditional_breakpoint, desc = "Debugger: Conditional Breakpoint" },
      { "<F10>", dap "step_over", desc = "Debugger: Step Over" },
      { "<F11>", dap "step_into", desc = "Debugger: Step Into" },
      { "<F23>", dap "step_out", desc = "Debugger: Step Out" },
      { "<Leader>db", dap "toggle_breakpoint", desc = "Toggle Breakpoint (F9)" },
      { "<Leader>dB", dap "clear_breakpoints", desc = "Clear Breakpoints" },
      { "<Leader>dc", dap "continue", desc = "Start/Continue (F5)" },
      { "<Leader>dC", conditional_breakpoint, desc = "Conditional Breakpoint (S-F9)" },
      { "<Leader>di", dap "step_into", desc = "Step Into (F11)" },
      { "<Leader>do", dap "step_over", desc = "Step Over (F10)" },
      { "<Leader>dO", dap "step_out", desc = "Step Out (S-F11)" },
      { "<Leader>dq", dap "close", desc = "Close Session" },
      { "<Leader>dQ", dap "terminate", desc = "Terminate Session (S-F5)" },
      { "<Leader>dp", dap "pause", desc = "Pause (F6)" },
      { "<Leader>dr", dap "restart_frame", desc = "Restart (C-F5)" },
      { "<Leader>dR", function() require("dap").repl.toggle() end, desc = "Toggle REPL" },
      { "<Leader>ds", dap "run_to_cursor", desc = "Run To Cursor" },
      { "<Leader>dl", function() vim.cmd.edit(vim.fn.stdpath "log" .. "/dap.log") end, desc = "Open DAP log file" },
      { "<Leader>du", function() require("dapui").toggle() end, desc = "Toggle Debugger UI" },
      { "<Leader>dh", function() require("dap.ui.widgets").hover() end, desc = "Debugger Hover" },
      {
        "<Leader>dE",
        function()
          vim.ui.input({ prompt = "Expression: " }, function(expr)
            if expr then require("dapui").eval(expr, { enter = true }) end
          end)
        end,
        desc = "Evaluate Input",
      },
      { "<Leader>dE", function() require("dapui").eval() end, mode = "x", desc = "Evaluate Selection" },
    },
    config = function()
      for name, hl in pairs {
        DapBreakpoint = "DiagnosticInfo",
        DapBreakpointCondition = "DiagnosticInfo",
        DapBreakpointRejected = "DiagnosticError",
        DapLogPoint = "DiagnosticInfo",
        DapStopped = "DiagnosticWarn",
      } do
        vim.fn.sign_define(name, { text = icons[name], texthl = hl })
      end
      -- allow comments in .vscode/launch.json
      require("dap.ext.vscode").json_decode = function(str)
        return vim.json.decode(require("plenary.json").json_strip_comments(str, {}))
      end
    end,
  },
}
