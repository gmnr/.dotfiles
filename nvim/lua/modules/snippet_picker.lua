-- Snacks picker over the LuaSnip snippets that fit the folder you're in: the filetypes
-- found in the current file's repo (or its folder, outside a repo), the current buffer's
-- filetype first. The chosen snippet expands where the cursor was.
local M = {}

-- folders not worth walking outside a repo
local skip_dirs = { [".git"] = true, [".venv"] = true, venv = true, node_modules = true, __pycache__ = true }
local max_files = 2000

-- the folder the picker is about: the repo root, else the current file's folder, else cwd
local function folder()
  local root = require("modules.project").root()
  if root then
    return root, true
  end
  local name = vim.api.nvim_buf_get_name(0)
  local dir = name ~= "" and vim.fn.fnamemodify(name, ":p:h") or ""
  return vim.fn.isdirectory(dir) == 1 and dir or vim.uv.cwd(), false
end

-- relative paths of the folder's files: tracked + untracked-not-ignored in a repo,
-- a shallow walk elsewhere
local function list_files(dir, in_repo)
  if in_repo then
    local res = vim
      .system({ "git", "-C", dir, "ls-files", "--cached", "--others", "--exclude-standard" }, { text = true })
      :wait(2000)
    if res.code == 0 then
      return vim.split(res.stdout, "\n", { trimempty = true })
    end
  end
  local files = {}
  for name, type in
    vim.fs.dir(dir, {
      depth = 3,
      skip = function(d)
        return not skip_dirs[vim.fs.basename(d)]
      end,
    })
  do
    if type == "file" then
      files[#files + 1] = name
      if #files >= max_files then
        break
      end
    end
  end
  return files
end

-- filetypes in the folder, most common first; the current buffer's filetype leads
local function folder_filetypes(dir, in_repo)
  local counts, seen = {}, {}
  for _, path in ipairs(list_files(dir, in_repo)) do
    local base = vim.fs.basename(path)
    local ext = base:match("^.+%.([^.]+)$")
    -- one filetype lookup per extension (or per extensionless name, e.g. Makefile)
    local key = ext and ("." .. ext) or base
    if seen[key] == nil then
      seen[key] = vim.filetype.match({ filename = base }) or false
    end
    local ft = seen[key]
    if ft then
      counts[ft] = (counts[ft] or 0) + 1
    end
  end

  local fts = vim.tbl_keys(counts)
  table.sort(fts, function(a, b)
    if counts[a] ~= counts[b] then
      return counts[a] > counts[b]
    end
    return a < b
  end)

  local current = vim.bo.filetype
  if current ~= "" then
    fts = vim.tbl_filter(function(ft)
      return ft ~= current
    end, fts)
    table.insert(fts, 1, current)
  end
  return fts
end

-- LuaSnip only loads a filetype's snippets once a buffer of it opens; load the rest now
local function load_snippets(fts)
  local session = require("luasnip.session")
  for _, ft in ipairs(fts) do
    if not session.loaded_fts[ft] then
      require("luasnip.loaders.from_lua")._load_lazy_loaded_ft(ft)
      require("luasnip.loaders.from_snipmate")._load_lazy_loaded_ft(ft)
      require("luasnip.loaders.from_vscode")._load_lazy_loaded_ft(ft)
      session.loaded_fts[ft] = true
    end
  end
end

local function description(snip)
  local dscr = table.concat(snip.description or {}, " ")
  return (dscr ~= snip.trigger and dscr ~= snip.name) and dscr or ""
end

-- the snippet's body with placeholders shown, for the preview
local function docstring(snip)
  local ok, doc = pcall(snip.get_docstring, snip)
  if not ok then
    return snip.trigger
  end
  return type(doc) == "table" and table.concat(doc, "\n") or tostring(doc)
end

local function items(fts)
  local ls = require("luasnip")
  load_snippets(fts)

  local ret = {}
  for _, ft in ipairs(fts) do
    local snips = {}
    vim.list_extend(snips, ls.get_snippets(ft, { type = "snippets" }))
    vim.list_extend(snips, ls.get_snippets(ft, { type = "autosnippets" }))
    -- own snippets (priority 1000) before honza/vim-snippets (priority 1)
    table.sort(snips, function(a, b)
      local pa, pb = a.effective_priority or 0, b.effective_priority or 0
      if pa ~= pb then
        return pa > pb
      end
      return a.trigger < b.trigger
    end)
    for _, snip in ipairs(snips) do
      if not snip.hidden then
        local dscr = description(snip)
        ret[#ret + 1] = {
          text = table.concat({ snip.trigger, dscr, ft }, " "),
          snip = snip,
          ft = ft,
          dscr = dscr,
          auto = snip.snippetType == "autosnippet",
          preview = { text = docstring(snip), ft = ft, loc = false },
        }
      end
    end
  end
  return ret
end

local function format(item)
  local a = Snacks.picker.util.align
  local ret = {
    { a(item.ft, 10, { truncate = true }), "SnacksPickerLabel" },
    { " " },
    { a(item.snip.trigger, 18, { truncate = true }), "SnacksPickerSpecial" },
    { " " },
    { item.dscr, "SnacksPickerDesc" },
  }
  if item.auto then
    ret[#ret + 1] = { " (auto)", "SnacksPickerComment" }
  end
  return ret
end

function M.open()
  local dir, in_repo = folder()
  local fts = folder_filetypes(dir, in_repo)
  if #fts == 0 then
    Snacks.notify.warn("No known filetypes in " .. dir, { title = "Snippets" })
    return
  end

  -- where the snippet goes: the insert position, or after the cursor in normal mode
  local win = vim.api.nvim_get_current_win()
  local row, col = unpack(vim.api.nvim_win_get_cursor(win))
  if not vim.api.nvim_get_mode().mode:find("^i") then
    col = math.min(col + 1, #vim.api.nvim_get_current_line())
  end

  Snacks.picker({
    title = "Snippets · " .. vim.fn.fnamemodify(dir, ":~"),
    items = items(fts),
    format = format,
    preview = "preview",
    -- keep the folder's filetype order rather than re-sorting by score alone
    sort = { fields = { "score:desc", "idx" } },
    confirm = function(picker, item)
      picker:close()
      if not item then
        return
      end
      vim.schedule(function()
        if not vim.api.nvim_win_is_valid(win) then
          return
        end
        vim.api.nvim_set_current_win(win)
        require("luasnip").snip_expand(item.snip, { pos = { row - 1, col } })
      end)
    end,
  })
end

return M
