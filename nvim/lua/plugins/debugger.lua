return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "mfussenegger/nvim-dap-python",
      { "igorlfs/nvim-dap-view", version = "1.*", opts = {} },
    },
    keys = {
      {
        "<leader>da",
        function()
          require("dap").toggle_breakpoint()
        end,
        desc = "Toggle breakpoint",
      },
      {
        "<leader>dA",
        function()
          require("dap").set_breakpoint(vim.fn.input("Condition: "))
        end,
        desc = "Conditional breakpoint",
      },
      {
        "<leader>dd",
        function()
          require("dap").continue()
        end,
        desc = "Start / continue",
      },
      {
        "<leader>dn",
        function()
          require("dap").step_over()
        end,
        desc = "Step over",
      },
      {
        "<leader>di",
        function()
          require("dap").step_into()
        end,
        desc = "Step into",
      },
      {
        "<leader>do",
        function()
          require("dap").step_out()
        end,
        desc = "Step out",
      },
      {
        "<leader>dc",
        function()
          require("dap").run_to_cursor()
        end,
        desc = "Run to cursor",
      },
      {
        "<leader>dl",
        function()
          require("dap").run_last()
        end,
        desc = "Rerun last",
      },
      {
        "<leader>dq",
        function()
          require("dap").terminate()
        end,
        desc = "Stop",
      },
      { "<leader>dv", "<cmd>DapViewToggle<CR>", desc = "Toggle debug view" },
      { "<leader>dw", "<cmd>DapViewWatch<CR>", mode = { "n", "v" }, desc = "Watch expression" },
      {
        "<leader>dt",
        function()
          require("dap-python").test_method()
        end,
        desc = "Debug test under cursor",
      },
      {
        "<leader>dT",
        function()
          require("dap-python").test_class()
        end,
        desc = "Debug test class",
      },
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
