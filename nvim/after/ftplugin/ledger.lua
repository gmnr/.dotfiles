-- mappings
vim.keymap.set(
  "i",
  "<CR>",
  "<cmd>lua require('modules.hledger').align_amount()<CR><Right><CR>",
  { buffer = 0, silent = true, desc = "Align amount and new line" }
)
vim.keymap.set(
  "n",
  "<leader>ee",
  "<cmd>lua require('modules.hledger').align_amount()<CR>",
  { buffer = 0, silent = true, desc = "Align amount" }
)
vim.keymap.set(
  "n",
  "<leader>eu",
  "<cmd>lua require('modules.hledger').update()<CR>",
  { buffer = 0, silent = true, desc = "Refresh payees and accounts" }
)
vim.keymap.set("n", "J", "kJ", { buffer = 0, silent = true, desc = "Join with line above" })
vim.keymap.set(
  "n",
  "<leader>es",
  "{2j0daWkJ$",
  { buffer = 0, silent = true, desc = "Move first amount onto header line" }
)

-- options
vim.opt_local.number = false
vim.opt_local.tabstop = 2
vim.opt_local.shiftwidth = 2
vim.opt_local.softtabstop = 2

-- remove trailing spaces on save
vim.api.nvim_create_autocmd("BufWritePre", {
  desc = "Remove whitespace",
  buffer = 0,
  group = vim.api.nvim_create_augroup("LedgerTrim" .. vim.api.nvim_get_current_buf(), { clear = true }),
  callback = function()
    -- keep the cursor and the last search where they were
    local view = vim.fn.winsaveview()
    vim.cmd([[keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
  end,
})
