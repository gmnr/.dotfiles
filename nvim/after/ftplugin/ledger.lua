local hledger = require("modules.hledger")

-- mappings
local function map(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { buffer = 0, silent = true, desc = desc })
end

-- insert <CR> has to keep typing after the alignment, so it stays a key sequence
map("i", "<CR>", "<cmd>lua require('modules.hledger').align_amount()<CR><Right><CR>", "Align amount and new line")
map("n", "<leader>ee", hledger.align_amount, "Align amount")
map("n", "<leader>eu", hledger.update, "Refresh payees and accounts")
map("n", "<leader>es", "{2j0daWkJ$", "Move first amount onto header line")
map("n", "J", "kJ", "Join with line above")

-- options
vim.opt_local.number = false
vim.opt_local.tabstop = 2
vim.opt_local.shiftwidth = 2
vim.opt_local.softtabstop = 2

-- account balances for the completion menu: load now, refresh on every save
hledger.refresh_balances()
vim.api.nvim_create_autocmd("BufWritePost", {
  desc = "Refresh account balances",
  buffer = 0,
  group = vim.api.nvim_create_augroup("LedgerBalances" .. vim.api.nvim_get_current_buf(), { clear = true }),
  callback = function()
    hledger.refresh_balances()
  end,
})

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
