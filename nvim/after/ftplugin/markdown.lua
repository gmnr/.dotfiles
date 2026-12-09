-- mappings
vim.keymap.set("n", "<leader>ff", function()
  vim.cmd("silent update")
  require("modules.markview_split").toggle()
end, { buffer = 0, silent = true, desc = "Toggle markview split" })

-- set options
vim.opt_local.spell = true
vim.opt_local.number = false
vim.opt_local.tabstop = 2
vim.opt_local.shiftwidth = 2
vim.opt_local.softtabstop = 2
