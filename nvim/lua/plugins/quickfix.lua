return {

  -- quicker
  {
    "stevearc/quicker.nvim",
    ft = "qf",
    keys = {
      {
        "<leader>qk",
        function()
          require("quicker").toggle({ focus = true })
        end,
        desc = "Toggle quickfix list",
      },
      {
        "<leader>ql",
        function()
          require("quicker").toggle({ loclist = true, focus = true })
        end,
        desc = "Toggle location list",
      },
    },
    init = function()
      local group = vim.api.nvim_create_augroup("OpenQuickfix", { clear = true })
      vim.api.nvim_create_autocmd("QuickFixCmdPost", {
        desc = "Open quickfix list when running a quickfix command",
        group = group,
        pattern = "[^l]*",
        command = "cwindow",
      })
      vim.api.nvim_create_autocmd("QuickFixCmdPost", {
        desc = "Open location list when running a location command",
        group = group,
        pattern = "l*",
        command = "lwindow",
      })
    end,
    opts = {},
  },

  -- trouble
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", desc = "Diagnostics (buffer)" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle<CR>", desc = "Diagnostics (all)" },
      { "<leader>xs", "<cmd>Trouble symbols toggle<CR>", desc = "Symbols" },
      { "<leader>xr", "<cmd>Trouble lsp toggle win.position=right<CR>", desc = "LSP refs/defs" },
      { "<leader>xq", "<cmd>Trouble qflist toggle<CR>", desc = "Quickfix list" },
      { "<leader>xl", "<cmd>Trouble loclist toggle<CR>", desc = "Location list" },
      {
        "]x",
        function()
          require("trouble").next({ skip_groups = true, jump = true })
        end,
        desc = "Next trouble item",
      },
      {
        "[x",
        function()
          require("trouble").prev({ skip_groups = true, jump = true })
        end,
        desc = "Previous trouble item",
      },
    },
    opts = {
      focus = true,
      auto_close = true,
    },
  },
}
