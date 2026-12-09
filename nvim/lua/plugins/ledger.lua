return {

  -- ledger
  {
    "ledger/vim-ledger",
    init = function()
      vim.g.ledger_bin = "hledger"
      vim.g.ledger_decimal_sep = ","
    end,
    ft = { "ledger" },
    keys = {
      {
        "<leader>ea",
        function()
          require("modules.hledger").open_journal()
        end,
        desc = "Open this year's journal",
      },
    },
  },
}
