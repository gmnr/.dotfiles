-- inside an active LuaSnip snippet, jump between its placeholders first
local function snippet_jump(dir)
  return function()
    local ls = package.loaded.luasnip
    if ls and ls.jumpable(dir) then
      vim.schedule(function()
        ls.jump(dir)
      end)
      return true
    end
  end
end

return {

  -- blink
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    opts = {
      keymap = {
        preset = "none",
        ["<C-k>"] = { "select_next", "show" },
        ["<C-y>"] = { "select_prev", "show" },
        ["<C-e>"] = { snippet_jump(-1), "scroll_documentation_up", "fallback" },
        ["<C-n>"] = { snippet_jump(1), "scroll_documentation_down", "fallback" },
        ["<Esc>"] = { "cancel", "fallback" },
        ["<CR>"] = { "accept", "fallback" },
      },

      completion = {
        menu = {
          auto_show = false,
          border = "rounded",
          max_height = 25,
          draw = {
            components = {
              label_description = {
                width = { max = 45 },
                highlight = function(ctx)
                  if ctx.item.balance_none then
                    return "BlinkCmpBalanceNone" -- grey "-": nothing outstanding
                  end
                  return ctx.item.balance_hl or "BlinkCmpLabelDescription"
                end,
              },
            },
          },
        },
        documentation = { auto_show = true, window = { border = "rounded" } },
        list = { selection = { preselect = true, auto_insert = false } },
        accept = { auto_brackets = { blocked_filetypes = { "ledger" } } },
      },

      fuzzy = {
        sorts = {
          "score",
          -- hledger: among equally good matches, larger balances first
          function(a, b)
            local x, y = a.balance_size, b.balance_size
            if x == y then
              return nil -- fall through to the next sort
            end
            if x and y then
              return x > y
            end
            return x ~= nil -- accounts with a balance before those without
          end,
          "sort_text",
        },
      },

      sources = {
        default = { "lsp" },
        per_filetype = {
          ledger = { "hledger" },
          markdown = { "buffer" },
          text = { "buffer" },
        },
        providers = {
          lsp = {
            -- don't suggest Text items when an LSP is active
            transform_items = function(_, items)
              local text = vim.lsp.protocol.CompletionItemKind.Text
              return vim.tbl_filter(function(item)
                return item.kind ~= text
              end, items)
            end,
          },
          hledger = { name = "hledger", module = "modules.blink_hledger" },
        },
      },

      cmdline = {
        keymap = {
          preset = "none",
          ["<C-k>"] = { "select_next", "show" },
          ["<C-y>"] = { "select_prev", "show" },
          ["<CR>"] = { "accept", "fallback" },
        },
        -- search completes from the buffer, `:` from commands and paths
        sources = function()
          local type = vim.fn.getcmdtype()
          if type == "/" or type == "?" then
            return { "buffer" }
          end
          return type == ":" and { "cmdline" } or {}
        end,
      },
    },
  },

  -- snippets: <Tab> expands, <C-n>/<C-e> jump (insert-mode jumps are in blink's keymap above)
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    dependencies = { "honza/vim-snippets" },
    ft = { "markdown", "ledger", "python", "javascript", "html", "css", "text" },
    config = function()
      local ls = require("luasnip")
      ls.setup({
        enable_autosnippets = true,
        update_events = "TextChanged,TextChangedI", -- mirrors ($1 ... $1) follow as you type
        cut_selection_keys = "<Tab>", -- visual <Tab> saves the selection for ${VISUAL}
      })

      -- own snippets (nvim/lua/snippets/<filetype>.lua, priority 1000) win over honza/vim-snippets
      require("luasnip.loaders.from_lua").lazy_load({ paths = { vim.fn.stdpath("config") .. "/lua/snippets" } })
      require("luasnip.loaders.from_snipmate").lazy_load({ default_priority = 1 })

      local function feed(key)
        vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
      end

      -- <Tab> expands a snippet, or is a plain <Tab>
      vim.keymap.set("i", "<Tab>", function()
        if ls.expandable() then
          ls.expand()
        else
          feed("<Tab>")
        end
      end, { silent = true, desc = "Expand snippet" })

      -- <Tab> on a selected placeholder leaves select mode, as it did with UltiSnips
      vim.keymap.set("s", "<Tab>", "<Esc>", { silent = true, desc = "Leave select mode" })

      -- jumps from a selected placeholder
      for key, dir in pairs({ ["<C-n>"] = 1, ["<C-e>"] = -1 }) do
        vim.keymap.set("s", key, function()
          if ls.jumpable(dir) then
            ls.jump(dir)
          else
            feed(key)
          end
        end, {
          silent = true,
          desc = dir == 1 and "Snippet: next placeholder" or "Snippet: previous placeholder",
        })
      end
    end,
  },
}
