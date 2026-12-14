local M = {}

local function journal()
  return vim.env.LEDGER_FILE or vim.fn.expand("~/.finance/all.journal")
end

function M.open_journal()
  vim.cmd("edit +$ ~/.finance/periods/" .. os.date("%Y") .. ".journal")
end

function M.align_amount()
  local line = vim.fn.getline(".")
  if not line:sub(-1):find("%d") then
    return
  end

  -- last word is the amount: "-1400,5" -> sign "-", int "1400", frac "5" (old "." grouping is dropped)
  local head, amt = line:match("^(.-)(%S+)$")
  local sign, int, frac = amt:match("^(.-)(%d[%d.]*),?(%d*)$")
  if not int then
    return
  end

  -- two decimals at least, then regroup thousands: 1400 -> 1.400,00
  frac = #frac == 0 and "00" or #frac == 1 and frac .. "0" or frac
  int = int:gsub("%.", ""):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
  line = head .. sign .. int .. "," .. frac
  vim.fn.setline(".", line)

  -- cursor on the last character, as "normal A" left it: insert <CR> relies on it
  vim.api.nvim_win_set_cursor(0, { vim.fn.line("."), #line - 1 })
  vim.cmd("LedgerAlign")
end

-- completion: payees, accounts and balances, all kept in memory and refreshed by M.refresh()
local kind = vim.lsp.protocol.CompletionItemKind
local payees, accounts = {}, {}

-- balances shown beside each account in the completion menu, and their size for sorting
local balances, sizes = {}, {}
-- extra spaces between account name and balance
local balance_gap = 4
-- shown on amounts that hledger prints without a commodity (or as €)
local default_commodity = "EUR"
-- "- EUR" aligned with the amounts, for accounts with nothing outstanding
local no_balance

-- accounts typed through a snippet, left out of the menu (keep in sync with snippets/ledger.lua)
local snippet_accounts = {
  ["assets:current:cash"] = true,
  ["assets:current:fineco"] = true,
  ["assets:current:paypal"] = true,
  ["assets:current:revolut"] = true,
}

-- what M.refresh() asks hledger, all in parallel
local function balance_query(...)
  return { "balance", "--flat", "--no-total", "-O", "csv", ... }
end
local queries = {
  -- balance as of today
  today = balance_query("-e", "tomorrow", "^assets", "^liabilities"),
  -- this month's total
  month = balance_query("-p", "thismonth", "^expenses", "^revenues"),
  payees = { "payees" },
  -- declared or used, in declaration order
  accounts = { "accounts" },
  -- only those with postings
  used = { "accounts", "--used" },
}

-- "1400,00" -> "1400,00 EUR" (a "€" becomes EUR too); other commodities are left alone
local function with_commodity(amount)
  local parts = vim.split(amount, ", ", { plain = true })
  for i, part in ipairs(parts) do
    part = part:gsub("%s*€%s*", "")
    if part:match("^%-?[%d.,]+$") then
      part = part .. " " .. default_commodity
    end
    parts[i] = part
  end
  return table.concat(parts, ", ")
end

-- hledger's CSV drops digit grouping: put it back (1400,00 € -> 1.400,00 €)
local function group_digits(amount)
  local dec = vim.g.ledger_decimal_sep or "."
  local sep = dec == "," and "." or ","
  return (
    amount:gsub("(%d+)(%" .. dec .. "?%d*)", function(int, frac)
      local out = int:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
      if out:sub(1, 1) == sep then
        out = out:sub(2)
      end
      return out .. frac
    end)
  )
end

-- largest absolute figure in an amount ("5 USD, 1400,00 €" -> 1400), used to sort the menu
local function amount_size(amount)
  local dec = vim.g.ledger_decimal_sep or "."
  local size = 0
  for num in amount:gmatch("%d+%" .. dec .. "?%d*") do
    size = math.max(size, tonumber((num:gsub("%" .. dec, "."))) or 0)
  end
  return size
end

-- swap in the balances from hledger's CSV, amounts right-aligned
local function set_balances(...)
  local found, found_sizes = {}, {}
  for _, csv in ipairs({ ... }) do
    for account, amount in csv:gmatch('"([^"\n]*)","([^"\n]*)"') do
      if account ~= "account" then
        found[account] = group_digits(with_commodity(amount))
        found_sizes[account] = amount_size(amount)
      end
    end
  end

  local dash = "- " .. default_commodity
  local width = #dash
  for _, amount in pairs(found) do
    width = math.max(width, vim.fn.strdisplaywidth(amount))
  end
  for account, amount in pairs(found) do
    found[account] = (" "):rep(balance_gap + width - vim.fn.strdisplaywidth(amount)) .. amount
  end
  balances, sizes = found, found_sizes
  no_balance = (" "):rep(balance_gap + width - #dash) .. dash
end

local function lines(text)
  return vim.split(text, "\n", { trimempty = true })
end

local function set_payees(text)
  payees = vim.tbl_map(function(payee)
    return { label = payee, insertText = payee .. " | ", filterText = payee, kind = kind.Class }
  end, lines(text))
end

local function set_accounts(all_text, used_text)
  local all, used, groups = lines(all_text), {}, {}
  for _, name in ipairs(lines(used_text)) do
    used[name] = true
  end
  for _, name in ipairs(all) do
    local parent = name:match("^(.*):")
    while parent do
      groups[parent] = true
      parent = parent:match("^(.*):")
    end
  end
  accounts = {}
  for _, name in ipairs(all) do
    if not snippet_accounts[name] and (used[name] or not groups[name]) then
      table.insert(accounts, { label = name, insertText = name .. "   ", filterText = name, kind = kind.Method })
    end
  end
end

-- run every query without blocking; on_done gets each one's stdout, nil where hledger failed
local function run(on_done)
  local out, pending = {}, vim.tbl_count(queries)
  local function finish()
    pending = pending - 1
    if pending == 0 then
      on_done(out)
    end
  end
  for name, args in pairs(queries) do
    local cmd = vim.list_extend({ "hledger", "-f", journal() }, args)
    local ok = pcall(
      vim.system,
      cmd,
      { text = true },
      vim.schedule_wrap(function(res)
        out[name] = res.code == 0 and res.stdout or nil
        finish()
      end)
    )
    if not ok then
      finish()
    end
  end
end

-- a refresh that finishes after a newer one has started is dropped
local generation = 0

function M.refresh(report)
  generation = generation + 1
  local this = generation
  run(function(out)
    if this ~= generation then
      return
    end
    if out.today and out.month then
      set_balances(out.today, out.month)
    end
    if out.payees then
      set_payees(out.payees)
    end
    if out.accounts and out.used then
      set_accounts(out.accounts, out.used)
    end
    if report then
      local failed = vim.tbl_count(out) < vim.tbl_count(queries)
      vim.notify(
        failed and "hledger failed: completion data partly not refreshed" or "Payees, accounts and balances refreshed",
        failed and vim.log.levels.WARN or vim.log.levels.INFO
      )
    end
  end)
end

-- postings are indented: offer accounts there, payees on transaction lines
function M.items(line)
  line = line or vim.api.nvim_get_current_line()
  if line:sub(1, 2) ~= "  " then
    return payees
  end
  for _, item in ipairs(accounts) do
    local balance = balances[item.label]
    -- grey "-" once balances are loaded
    item.balance_none = balance == nil and no_balance ~= nil
    balance = balance or no_balance
    item.labelDetails = balance and { description = balance } or nil
    item.balance_size = sizes[item.label]
  end
  return accounts
end

return M
