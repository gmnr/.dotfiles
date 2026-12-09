-- AUTOCOMMANDS
local api = vim.api

-- define groups
local GenericGroup = api.nvim_create_augroup("GenericGroup", { clear = true })
local YankHighlight = api.nvim_create_augroup("YankHighlight", { clear = true })

api.nvim_create_autocmd("BufNewFile", {
  desc = "Import template for python files",
  group = GenericGroup,
  pattern = { "*.py" },
  command = "0r " .. vim.fn.fnameescape(vim.fn.stdpath("config") .. "/templates/python.template"),
})

api.nvim_create_autocmd("FileType", {
  desc = "automatically close temporary buffers with q",
  group = GenericGroup,
  pattern = {
    "qf",
    "man",
    "NeogitStatus",
    "git",
    "help",
    "lspinfo",
    "checkhealth",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = event.buf, silent = true, desc = "Close window" })
  end,
})

api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight yanked text",
  group = YankHighlight,
  callback = function()
    vim.hl.on_yank({ higroup = "IncSearch", timeout = 300 })
  end,
})

require("modules.mru_buffers").setup()
