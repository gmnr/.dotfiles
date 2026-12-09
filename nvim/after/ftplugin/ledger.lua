-- mappings
local align = "<cmd>lua require('modules.hledger').align_amount()<CR>"
for _, m in ipairs({
  { "i", "<CR>", align .. "<Right><CR>", "Align amount and new line" },
  { "n", "<leader>ee", align, "Align amount" },
  { "n", "<leader>eu", "<cmd>lua require('modules.hledger').update()<CR>", "Refresh payees and accounts" },
  { "n", "<leader>es", "{2j0daWkJ$", "Move first amount onto header line" },
  { "n", "J", "kJ", "Join with line above" },
}) do
  vim.keymap.set(m[1], m[2], m[3], { buffer = 0, silent = true, desc = m[4] })
end

-- options
vim.opt_local.number = false
vim.opt_local.tabstop = 2
vim.opt_local.shiftwidth = 2
vim.opt_local.softtabstop = 2

-- account balances for the completion menu: load now, refresh on every save
local hledger = require("modules.hledger")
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
