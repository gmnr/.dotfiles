local function toggle(opts)
  return function()
    require("quicker").toggle(vim.tbl_extend("force", { focus = true }, opts))
  end
end

local function jump(dir)
  return function()
    require("trouble")[dir]({ skip_groups = true, jump = true })
  end
end

return {

  -- quicker
  {
    "stevearc/quicker.nvim",
    ft = "qf",
    keys = {
      { "<leader>qk", toggle({}), desc = "Toggle quickfix list" },
      { "<leader>ql", toggle({ loclist = true }), desc = "Toggle location list" },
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
    keys = vim.tbl_map(function(row)
      local rhs = type(row[2]) == "string" and ("<cmd>Trouble " .. row[2] .. "<CR>") or row[2]
      return { row[1], rhs, desc = row.desc }
    end, {
      { "<leader>xx", "diagnostics toggle filter.buf=0", desc = "Diagnostics (buffer)" },
      { "<leader>xX", "diagnostics toggle", desc = "Diagnostics (all)" },
      { "<leader>xs", "symbols toggle", desc = "Symbols" },
      { "<leader>xr", "lsp toggle win.position=right", desc = "LSP refs/defs" },
      { "<leader>xq", "qflist toggle", desc = "Quickfix list" },
      { "<leader>xl", "loclist toggle", desc = "Location list" },
      { "]x", jump("next"), desc = "Next trouble item" },
      { "[x", jump("prev"), desc = "Previous trouble item" },
    }),
    opts = {
      focus = true,
      auto_close = true,
    },
  },
}
