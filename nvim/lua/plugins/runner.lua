return {

  -- quickrun
  {
    "thinca/vim-quickrun",
    cmd = "QuickRun",
    keys = {
      { "<leader>ff", "<cmd>w<CR><cmd>QuickRun<CR>", desc = "Save and run (QuickRun)" },
    },
    ft = {
      "python",
      "javascript",
      "typescript",
      "sh",
    },
    init = function()
      vim.g.quickrun_config = {
        ["*"] = {
          -- run from the script's own directory (restored afterwards), so relative paths work
          ["hook/cd/directory"] = "%S:p:h",
          ["outputter/buffer/opener"] = '%{winwidth(0) * 2 < winheight(0) * 5 ? "16new" : "vnew"}',
          ["hook/time/enable"] = 1,
          ["hook/time/format"] = "[Finished in %gs]",
        },
        python = { command = "uv", cmdopt = "run", ["hook/shebang/enable"] = 0 },
      }
    end,
    config = function()
      local group = vim.api.nvim_create_augroup("OperateQuickrun", { clear = true })
      vim.api.nvim_create_autocmd("BufNew", {
        desc = "while a quickrun output is open, q closes it (also from the src buffer)",
        group = group,
        pattern = "quickrun://output",
        callback = function()
          vim.keymap.set("n", "q", "<cmd>bw! quickrun://output<CR>", { silent = true, desc = "Close QuickRun output" })
        end,
      })
      vim.api.nvim_create_autocmd("BufUnload", {
        desc = "restore macro functionality when output is closed",
        group = group,
        pattern = "quickrun://output",
        callback = function()
          pcall(vim.keymap.del, "n", "q")
        end,
      })
    end,
  },
}
