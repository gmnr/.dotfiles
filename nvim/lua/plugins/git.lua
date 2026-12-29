-- ]c / [c: gitsigns hunks, or Vim's own diff navigation in diff mode
local function hunk(dir)
  return function()
    if vim.wo.diff then
      vim.cmd.normal({ dir == "next" and "]c" or "[c", bang = true })
    else
      require("gitsigns").nav_hunk(dir)
    end
  end
end

-- stage/reset: the hunk under the cursor, or just the selected lines in visual mode
local function on_hunk(action)
  return function()
    local gs = require("gitsigns")
    if vim.fn.mode():find("^[vV\22]") then
      gs[action]({ vim.fn.line("."), vim.fn.line("v") })
    else
      gs[action]()
    end
  end
end

return {

  -- gitsigns
  {
    "lewis6991/gitsigns.nvim",
    event = "VeryLazy",
    keys = {
      { "<leader>gh", "<cmd>Gitsigns preview_hunk<CR>", desc = "Preview hunk" },
      { "<leader>gb", "<cmd>Gitsigns blame_line<CR>", desc = "Blame line" },
      { "<leader>gR", "<cmd>Gitsigns reset_buffer<CR>", desc = "Reset buffer" },
      { "<leader>gd", "<cmd>Gitsigns diffthis<CR>", desc = "Diff this file" },
      { "<leader>gu", on_hunk("stage_hunk"), mode = { "n", "x" }, desc = "Stage / unstage hunk" },
      { "<leader>gr", on_hunk("reset_hunk"), mode = { "n", "x" }, desc = "Reset hunk" },
      { "]c", hunk("next"), desc = "Next hunk" },
      { "[c", hunk("prev"), desc = "Previous hunk" },
    },
    opts = {
      attach_to_untracked = true,
      current_line_blame_opts = { virt_text_pos = "right_align" },
      preview_config = { border = "rounded" },
    },
  },

  -- neogit
  {
    "NeogitOrg/neogit",
    dependencies = {
      "sindrets/diffview.nvim",
    },
    cmd = "Neogit",
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        desc = "Start git messages in insert mode",
        group = vim.api.nvim_create_augroup("GitCommitInsert", { clear = true }),
        pattern = { "gitcommit", "gitrebase" },
        command = "startinsert | 1",
      })
    end,
    keys = {
      {
        "<leader>gg",
        function()
          -- the current file's repo (nil outside a repo: Neogit falls back to the cwd)
          require("neogit").open({ cwd = require("modules.project").root() })
        end,
        desc = "Neogit (current file's repo)",
      },
    },
    opts = {
      signs = {
        section = { "◈", " " },
      },
      graph_style = "kitty",
      auto_close_console = false,
      console_timeout = 0,
      mappings = {
        status = {
          [">"] = "Toggle",
          ["<"] = "Toggle",
        },
      },
    },
  },
}
