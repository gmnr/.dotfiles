return {

  -- ledger
  {
    "ledger/vim-ledger",
    init = function()
      vim.g.ledger_bin = "hledger"
      vim.g.ledger_decimal_sep = ","

      -- narrow a capture to the text "before" or "after" the first pipe (after/queries/ledger/highlights.scm)
      vim.treesitter.query.add_directive("pipe-side!", function(match, _, source, pred, metadata)
        local id = pred[2]
        local node = match[id]
        node = type(node) == "table" and node[#node] or node
        if not node then
          return
        end
        local start, stop = vim.treesitter.get_node_text(node, source):find("%s*|%s*")
        if start then
          local srow, scol, erow, ecol = node:range()
          local range = pred[3] == "before" and { srow, scol, srow, scol + start - 1 }
            or { srow, scol + stop, erow, ecol }
          metadata[id] = vim.tbl_extend("force", metadata[id] or {}, { range = range })
        end
      end, { force = true })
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
