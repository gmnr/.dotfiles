-- MAPPINGS
-- every mapping has a desc: which-key and the snacks keymaps picker show it
-- map(mode, lhs, rhs, desc, opts?): silent unless opts.silent == false
local function map(mode, lhs, rhs, desc, opts)
  opts = opts or {}
  opts.desc = desc
  if opts.silent == nil then
    opts.silent = true
  end
  vim.keymap.set(mode, lhs, rhs, opts)
end

-- set leader
map("n", "<Space>", "<Nop>")
vim.g.mapleader = " "

-- keep cursor in place when joining lines
map("n", "J", "mzJ`z<cmd>delmarks z<CR>", "Join lines (keep cursor)")

-- enable scrolling with one hand
map("n", "<C-f>", "<C-u>", "Scroll half page up")

-- open and load Lazy
map("n", "<leader>fu", "<cmd>Lazy<CR>", "Lazy (plugins)")

-- quick save and exit
map("n", "<leader>ww", "<cmd>w<CR>", "Save")
map("n", "<leader>wq", "<cmd>wq!<CR>", "Save and quit")
map("n", "<leader>qq", "<cmd>bd!<CR>", "Close buffer (force)")
map("n", "<leader>QQ", "<cmd>q!<CR>", "Quit window (discard)")
map("n", "<leader>QA", "<cmd>qa!<CR>", "Quit all (discard)")

-- navigate virtually wrapped lines; with a count (5j) move by real lines
map("n", "j", "v:count == 0 ? 'gj' : 'j'", "Down (display line)", { expr = true })
map("n", "k", "v:count == 0 ? 'gk' : 'k'", "Up (display line)", { expr = true })

-- quick search (not silent: the command line must show what you type)
map("n", "<leader>tt", ":%s/", "Substitute in buffer", { silent = false })

-- disable highlight
map({ "n", "i" }, "<esc>", "<cmd>noh<CR><esc>", "Escape and clear highlight")

-- remap backspace to last used buffer
map("n", "<BS>", function()
  require("modules.mru_buffers").goto_last()
end, "Last used buffer")

-- add autocorrect
map("n", "<leader><Tab>", "[s1z=", "Fix previous misspelling")

-- clipboard management
map({ "n", "x" }, "<leader>aa", function()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    vim.cmd('silent noau normal! "+y')
    print("Selection copied!")
  else
    -- straight into the register: the cursor and the jumplist stay put
    vim.fn.setreg("+", vim.api.nvim_buf_get_lines(0, 0, -1, false), "l")
    print("Buffer copied!")
  end
end, "Copy buffer / selection to clipboard")
