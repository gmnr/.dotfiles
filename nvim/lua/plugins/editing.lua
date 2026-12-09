-- dial.nvim mapping that keeps dot-repeat and counts
local function dial(direction, mode)
  return function()
    require("dial.map").manipulate(direction, mode)
  end
end

return {

  -- dial: <C-a>/<C-x> also cycle booleans and dates; g<C-a> in visual makes a sequence
  {
    "monaqa/dial.nvim",
    keys = {
      { "<C-a>", dial("increment", "normal"), desc = "Increment (dial)" },
      { "<C-x>", dial("decrement", "normal"), desc = "Decrement (dial)" },
      { "<C-a>", dial("increment", "visual"), mode = "x", desc = "Increment (dial)" },
      { "<C-x>", dial("decrement", "visual"), mode = "x", desc = "Decrement (dial)" },
      { "g<C-a>", dial("increment", "gvisual"), mode = "x", desc = "Increment progressively (dial)" },
      { "g<C-x>", dial("decrement", "gvisual"), mode = "x", desc = "Decrement progressively (dial)" },
    },
    config = function()
      local augend = require("dial.augend")
      require("dial.config").augends:register_group({
        default = {
          augend.constant.alias.bool,
          augend.integer.alias.decimal_int,
          augend.date.alias["%d/%m/%Y"],
          augend.date.alias["%Y-%m-%d"],
        },
      })
    end,
  },

  -- mini
  {
    "nvim-mini/mini.ai",
    version = false,
    event = "VeryLazy",
    opts = {},
  },

  {
    "nvim-mini/mini.align",
    version = false,
    event = "VeryLazy",
    opts = {},
  },

  {
    "nvim-mini/mini.surround",
    version = false,
    event = "VeryLazy",
    opts = {
      mappings = {
        add = "<leader>sa",
        delete = "<leader>sd",
        find = "<leader>sf",
        find_left = "<leader>sF",
        highlight = "<leader>sh",
        replace = "<leader>sc",
        update_n_lines = "<leader>sn",
      },
    },
  },

  -- autopairs
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      local npairs = require("nvim-autopairs")
      local Rule = require("nvim-autopairs.rule")

      npairs.setup({
        disable_filetype = {
          "ledger",
          "markdown",
          "text",
        },
      })
      npairs.add_rules({
        Rule(" ", " "):with_pair(function(opts)
          local pair = opts.line:sub(opts.col - 1, opts.col)
          return vim.tbl_contains({ "()", "[]", "{}" }, pair)
        end),
        Rule("( ", " )")
          :with_pair(function()
            return false
          end)
          :with_move(function(opts)
            return opts.prev_char:match(".%)") ~= nil
          end)
          :use_key(")"),
        Rule("{ ", " }")
          :with_pair(function()
            return false
          end)
          :with_move(function(opts)
            return opts.prev_char:match(".%}") ~= nil
          end)
          :use_key("}"),
        Rule("[ ", " ]")
          :with_pair(function()
            return false
          end)
          :with_move(function(opts)
            return opts.prev_char:match(".%]") ~= nil
          end)
          :use_key("]"),
      })
    end,
  },
}
