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
      { "<leader>gu", "<cmd>Gitsigns stage_hunk<CR>", desc = "Stage / unstage hunk" },
      { "<leader>gr", "<cmd>Gitsigns reset_hunk<CR>", mode = { "n", "v" }, desc = "Reset hunk" },
      {
        "]c",
        function()
          if vim.wo.diff then
            vim.cmd.normal({ "]c", bang = true })
          else
            require("gitsigns").nav_hunk("next")
          end
        end,
        desc = "Next hunk",
      },
      {
        "[c",
        function()
          if vim.wo.diff then
            vim.cmd.normal({ "[c", bang = true })
          else
            require("gitsigns").nav_hunk("prev")
          end
        end,
        desc = "Previous hunk",
      },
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
    lazy = true,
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
      mappings = {
        status = {
          [">"] = "Toggle",
          ["<"] = "Toggle",
        },
      },
    },
  },
}
