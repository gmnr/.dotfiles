local M = {}

local function journal()
  return vim.env.LEDGER_FILE or vim.fn.expand("~/.finance/all.journal")
end

local function source_dir()
  return vim.env.DOTFILES .. "/hledger"
end

function M.open_journal()
  vim.cmd("edit +$ ~/.finance/periods/" .. os.date("%Y") .. ".journal")
end

function M.align_amount()
  local line = vim.fn.getline(".")
  if not line:sub(-1):find("%d") then
    return
  end

  local amt = line:match("(%S+)%s*$")
  local pos = amt:find(",")
  if not pos then
    vim.cmd("normal A,00")
  elseif pos == #amt - 1 then
    vim.cmd("normal A0")
  end
  vim.cmd("LedgerAlign")
end

-- completion
local cache

-- balances shown beside each account in the completion menu, and their size for sorting
local balances, sizes = {}, {}
local balance_queries = {
  { "-e", "tomorrow", "^assets", "^liabilities" }, -- balance as of today
  { "-p", "thismonth", "^expenses", "^revenues" }, -- this month's total
}
local balance_gap = 4 -- extra spaces between account name and balance
local default_commodity = "EUR" -- shown on amounts that hledger prints without a commodity (or as €)
local no_balance -- "- EUR" aligned with the amounts, for accounts with nothing outstanding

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

-- async, so the menu never waits on hledger; amounts are right-aligned
function M.refresh_balances()
  local found, found_sizes, pending = {}, {}, #balance_queries

  -- once every query has answered, align the amounts and swap them in
  local function done()
    pending = pending - 1
    if pending > 0 then
      return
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

  for _, query in ipairs(balance_queries) do
    local cmd = { "hledger", "-f", journal(), "balance", "--flat", "--no-total", "-O", "csv" }
    vim.list_extend(cmd, query)
    local ok = pcall(
      vim.system,
      cmd,
      { text = true },
      vim.schedule_wrap(function(res)
        if res.code == 0 then
          for account, amount in res.stdout:gmatch('"([^"\n]*)","([^"\n]*)"') do
            if account ~= "account" then
              found[account] = group_digits(with_commodity(amount))
              found_sizes[account] = amount_size(amount)
            end
          end
        end
        done()
      end)
    )
    if not ok then
      done()
    end
  end
end

local function load()
  local kind = vim.lsp.protocol.CompletionItemKind
  local dir = source_dir() .. "/completion-source/"
  cache = { payees = {}, accounts = {} }
  for payee in io.lines(dir .. "payees") do
    table.insert(cache.payees, { label = payee, insertText = payee .. " | ", filterText = payee, kind = kind.Class })
  end
  for account in io.lines(dir .. "accounts") do
    table.insert(
      cache.accounts,
      { label = account, insertText = account .. "   ", filterText = account, kind = kind.Method }
    )
  end
end

-- postings are indented: offer accounts there, payees on transaction lines
function M.items(line)
  if not cache then
    load()
  end
  line = line or vim.api.nvim_get_current_line()
  if line:sub(1, 2) ~= "  " then
    return cache.payees
  end
  for _, item in ipairs(cache.accounts) do
    local balance = balances[item.label]
    item.balance_none = balance == nil and no_balance ~= nil -- grey "-" once balances are loaded
    balance = balance or no_balance
    item.labelDetails = balance and { description = balance } or nil
    item.balance_size = sizes[item.label]
  end
  return cache.accounts
end

function M.update()
  local hl = source_dir()
  vim.fn.system(("hledger -f %s payees > %s/completion-source/payees"):format(journal(), hl))
  vim.fn.system(
    ("hledger -f %s accounts | python3 %s/scripts/filter-account.py > %s/completion-source/accounts"):format(
      journal(),
      hl,
      hl
    )
  )
  cache = nil
  M.refresh_balances()
  print("Payees and Accounts Updated")
end

return M
