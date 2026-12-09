local function dap(fn)
  return function()
    require("dap")[fn]()
  end
end

local function py(fn)
  return function()
    require("dap-python")[fn]()
  end
end

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "mfussenegger/nvim-dap-python",
      { "igorlfs/nvim-dap-view", version = "1.*", opts = {} },
    },
    keys = {
      { "<leader>da", dap("toggle_breakpoint"), desc = "Toggle breakpoint" },
      {
        "<leader>dA",
        function()
          require("dap").set_breakpoint(vim.fn.input("Condition: "))
        end,
        desc = "Conditional breakpoint",
      },
      { "<leader>dd", dap("continue"), desc = "Start / continue" },
      { "<leader>dn", dap("step_over"), desc = "Step over" },
      { "<leader>di", dap("step_into"), desc = "Step into" },
      { "<leader>do", dap("step_out"), desc = "Step out" },
      { "<leader>dc", dap("run_to_cursor"), desc = "Run to cursor" },
      { "<leader>dl", dap("run_last"), desc = "Rerun last" },
      { "<leader>dq", dap("terminate"), desc = "Stop" },
      { "<leader>dv", "<cmd>DapViewToggle<CR>", desc = "Toggle debug view" },
      { "<leader>dw", "<cmd>DapViewWatch<CR>", mode = { "n", "v" }, desc = "Watch expression" },
      { "<leader>dt", py("test_method"), desc = "Debug test under cursor" },
      { "<leader>dT", py("test_class"), desc = "Debug test class" },
    },
    config = function()
      local dap, dv = require("dap"), require("dap-view")

      require("dap-python").setup("uv")

      -- open the view when a session starts, close it when it ends
      dap.listeners.before.attach.dapview = dv.open
      dap.listeners.before.launch.dapview = dv.open
      dap.listeners.before.event_terminated.dapview = dv.close
      dap.listeners.before.event_exited.dapview = dv.close

      -- add signs
      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })
    end,
  },
}
