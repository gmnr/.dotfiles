-- the placeholder jump available from the cursor, if any: LuaSnip's (own snippets) or
-- the snippet, so <Tab> stays a plain <Tab> once you've moved on.
local function placeholder_jump(dir)
  local ls = package.loaded.luasnip
  if ls and ls.locally_jumpable(dir) then
    return function()
      ls.jump(dir)
    end
  end
  if vim.snippet.active({ direction = dir }) then
    return function()
      vim.snippet.jump(dir)
    end
  end
end

-- blink keymap command: jump between placeholders (blink runs it inside an expr mapping)
local function snippet_jump(dir)
  return function()
    local jump = placeholder_jump(dir)
    if jump then
      vim.schedule(jump)
      return true
    end
  end
end

-- blink keymap command: expand the LuaSnip snippet before the cursor
local function snippet_expand()
  local ls = package.loaded.luasnip
  if ls and ls.expandable() then
    vim.schedule(ls.expand)
    return true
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
        ["<C-e>"] = { "scroll_documentation_up", "fallback" },
        ["<C-n>"] = { "scroll_documentation_down", "fallback" },
        ["<Tab>"] = { snippet_expand, snippet_jump(1), "fallback" },
        ["<S-Tab>"] = { snippet_jump(-1), "fallback" },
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

  -- snippets: <Tab> expands, <Tab>/<S-Tab>
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    lazy = true,
    dependencies = { "honza/vim-snippets" },
    ft = { "markdown", "ledger", "python", "javascript", "html", "css", "text" },
    config = function()
      local ls = require("luasnip")
      ls.setup({
        enable_autosnippets = true,
        update_events = "TextChanged,TextChangedI",
        cut_selection_keys = "<Tab>",
      })

      -- no autosnippets in Replace mode (R, gR): LuaSnip fires them on InsertCharPre, which Replace
      local expand_auto = ls.expand_auto
      ls.expand_auto = function(...)
        if vim.api.nvim_get_mode().mode:sub(1, 1) ~= "R" then
          return expand_auto(...)
        end
      end

      -- a snippet stays active after it expands, and on every TextChangedI (Replace mode too)
      vim.api.nvim_create_autocmd("ModeChanged", {
        desc = "LuaSnip: leave active snippets before Replace mode",
        pattern = "*:R*",
        group = vim.api.nvim_create_augroup("LuasnipReplaceMode", { clear = true }),
        callback = function()
          for _ = 1, 10 do
            if not ls.get_active_snip() then
              return
            end
            ls.unlink_current()
          end
        end,
      })

      -- own snippets (nvim/lua/snippets/<filetype>.lua, priority 1000) win over honza/vim-snippets
      require("luasnip.loaders.from_lua").lazy_load({ paths = { vim.fn.stdpath("config") .. "/lua/snippets" } })
      require("luasnip.loaders.from_snipmate").lazy_load({ default_priority = 1 })

      local function feed(key)
        vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
      end

      -- select mode (a placeholder's default text is selected): jump, else `key`
      local function jump_or(key, dir)
        return function()
          local jump = placeholder_jump(dir)
          if jump then
            jump()
          else
            feed(key)
          end
        end
      end
      vim.keymap.set("s", "<Tab>", jump_or("<Esc>", 1), { silent = true, desc = "Snippet: next placeholder" })
      vim.keymap.set("s", "<S-Tab>", jump_or("<Esc>", -1), { silent = true, desc = "Snippet: previous placeholder" })
    end,
  },
}
