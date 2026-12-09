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

-- open Mason
vim.keymap.set("n", "<leader>fy", "<cmd>Mason<CR>", { desc = "Mason (LSP / tools)" })

-- quick save and exit
vim.keymap.set("n", "<leader>ww", "<cmd>w<CR>", opts("Save"))
vim.keymap.set("n", "<leader>wq", "<cmd>wq!<CR>", opts("Save and quit"))
vim.keymap.set("n", "<leader>qq", "<cmd>bd!<CR>", opts("Close buffer (force)"))
vim.keymap.set("n", "<leader>QQ", "<cmd>q!<CR>", opts("Quit window (discard)"))
vim.keymap.set("n", "<leader>QA", "<cmd>qa!<CR>", opts("Quit all (discard)"))

-- quicker mappings
vim.keymap.set("n", "<leader>qk", function()
  require("quicker").toggle({ focus = true })
end, { desc = "Toggle quickfix list" })
vim.keymap.set("n", "<leader>ql", function()
  require("quicker").toggle({ loclist = true, focus = true })
end, { desc = "Toggle location list" })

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

-- quickrun
vim.keymap.set("n", "<leader>ff", "<cmd>w<CR><cmd>QuickRun<CR>", opts("Save and run (QuickRun)"))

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

-- hledger plugs
vim.keymap.set("n", "<leader>ea", function()
  require("modules.hledger").open_journal()
end, opts("Open this year's journal"))

-- gitsigns mappings
vim.keymap.set("n", "<leader>gh", "<cmd>Gitsigns preview_hunk<CR>", opts("Preview hunk"))
vim.keymap.set("n", "<leader>gb", "<cmd>Gitsigns blame_line<CR>", opts("Blame line"))
vim.keymap.set("n", "<leader>gR", "<cmd>Gitsigns reset_buffer<CR>", opts("Reset buffer"))
vim.keymap.set("n", "<leader>gd", "<cmd>Gitsigns diffthis<CR>", opts("Diff this file"))
vim.keymap.set("n", "<leader>gu", "<cmd>Gitsigns stage_hunk<CR>", opts("Stage / unstage hunk"))
vim.keymap.set({ "n", "v" }, "<leader>gr", "<cmd>Gitsigns reset_hunk<CR>", opts("Reset hunk"))
vim.keymap.set("n", "]c", function()
  if vim.wo.diff then
    vim.cmd.normal({ "]c", bang = true })
  else
    require("gitsigns").nav_hunk("next")
  end
end, { silent = true, desc = "Next hunk" })
vim.keymap.set("n", "[c", function()
  if vim.wo.diff then
    vim.cmd.normal({ "[c", bang = true })
  else
    require("gitsigns").nav_hunk("prev")
  end
end, { silent = true, desc = "Previous hunk" })
