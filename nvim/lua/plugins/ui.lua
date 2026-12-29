-- no indent guides in these filetypes
local no_indent = { help = true, ledger = true, lazy = true, man = true, sql = true }

return {

  -- colorscheme
  {
    "folke/tokyonight.nvim",
    priority = 1000,
    config = function()
      require("tokyonight").setup({
        -- applied on every load of the colorscheme, so they survive a reload
        on_highlights = function(hl, c)
          -- custom colors for gitsigns
          hl.GitSignsAdd = { fg = "#92BE65" }
          hl.GitSignsAddNr = { fg = "#92BE65" }
          hl.GitSignsChange = { fg = "#7AA2F7" }
          hl.GitSignsChangeNr = { fg = "#7AA2F7" }
          hl.GitSignsDelete = { fg = "#D74B4B" }
          hl.GitSignsDeleteNr = { fg = "#D74B4B" }

          -- float border color
          hl.FloatBorder = { fg = "#7aa2f7" }

          -- journal: assets, payee and the description after it
          hl["@ledger.asset"] = { fg = c.red }
          hl["@ledger.payee"] = { fg = c.blue }
          hl["@ledger.description"] = { fg = c.green }

          -- hledger completion menu: expenses icon and balances
          hl.BlinkCmpKindExpenses = { fg = c.red }
          -- assets, revenues
          hl.BlinkCmpBalanceGreen = { fg = c.green }
          -- liabilities, expenses
          hl.BlinkCmpBalanceRed = { fg = c.red }
        end,
      })
      vim.cmd.colorscheme("tokyonight-storm")
    end,
  },

  -- icons
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- colorizer
  {
    "catgoose/nvim-colorizer.lua",
    lazy = true,
    event = "BufReadPre",
    opts = { filetypes = { "css", "tmux", "javascript", "html" } },
  },

  -- snacks
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      bigfile = { enabled = true },
      indent = {
        filter = function(buf)
          local bo = vim.bo[buf]
          return vim.g.snacks_indent ~= false
            and vim.b[buf].snacks_indent ~= false
            and bo.buftype == ""
            and not no_indent[bo.filetype]
        end,
      },
      input = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      scroll = {
        enabled = true,
        animate = {
          duration = { step = 10, total = 100 },
          easing = "linear",
        },
        animate_repeat = {
          -- delay in ms before using the repeat animation
          delay = 50,
          duration = { step = 3, total = 20 },
          easing = "linear",
        },
      },
    },
  },
}
