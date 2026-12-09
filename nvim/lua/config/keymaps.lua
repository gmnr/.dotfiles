-- MAPPINGS
-- every mapping has a desc: which-key and the snacks keymaps picker show it
local function opts(desc)
  return { silent = true, desc = desc }
end

-- set leader
vim.keymap.set("n", "<Space>", "<Nop>", { silent = true, remap = false })
vim.g.mapleader = " "

-- keep cursor in place when joining lines
vim.keymap.set("n", "J", "mzJ`z:delmarks z<cr>", { desc = "Join lines (keep cursor)" })

-- enable scrolling with one hand
vim.keymap.set("n", "<C-f>", "<C-u>", { desc = "Scroll half page up" })

-- open and load Lazy
vim.keymap.set("n", "<leader>fu", "<cmd>Lazy<CR>", opts("Lazy (plugins)"))

-- quick save and exit
vim.keymap.set("n", "<leader>ww", "<cmd>w<CR>", opts("Save"))
vim.keymap.set("n", "<leader>wq", "<cmd>wq!<CR>", opts("Save and quit"))
vim.keymap.set("n", "<leader>qq", "<cmd>bd!<CR>", opts("Close buffer (force)"))
vim.keymap.set("n", "<leader>QQ", "<cmd>q!<CR>", opts("Quit window (discard)"))
vim.keymap.set("n", "<leader>QA", "<cmd>qa!<CR>", opts("Quit all (discard)"))

-- navigate virtually wrapped lines
vim.keymap.set("n", "j", "gj", opts("Down (display line)"))
vim.keymap.set("n", "k", "gk", opts("Up (display line)"))

--  quick search
vim.keymap.set("n", "<leader>tt", ":%s/", { desc = "Substitute in buffer" })

-- disable highlight
vim.keymap.set({ "n", "i" }, "<esc>", "<cmd>noh<CR><esc>", opts("Escape and clear highlight"))

-- remap backspace to last used buffer
vim.keymap.set("n", "<BS>", function()
  require("modules.mru_buffers").goto_last()
end, opts("Last used buffer"))

-- add autocorrect
vim.keymap.set("n", "<leader><Tab>", "[s1z=", { desc = "Fix previous misspelling" })

-- clipboard management
vim.keymap.set({ "n", "v", "x" }, "<leader>aa", function()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    vim.cmd('silent noau normal! "+y')
    print("Selection copied!")
  else
    vim.cmd('silent noau normal! gg"+yG')
    print("Buffer copied!")
  end
end, { desc = "Copy buffer / selection to clipboard" })
