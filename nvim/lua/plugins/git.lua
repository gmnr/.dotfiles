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

return {

  -- gitsigns
  {
    "lewis6991/gitsigns.nvim",
    event = "VeryLazy",
    -- string: a :Gitsigns subcommand
    keys = vim.tbl_map(function(row)
      local rhs = type(row[2]) == "string" and ("<cmd>Gitsigns " .. row[2] .. "<CR>") or row[2]
      return { row[1], rhs, mode = row.mode, desc = row.desc }
    end, {
      { "<leader>gh", "preview_hunk", desc = "Preview hunk" },
      { "<leader>gb", "blame_line", desc = "Blame line" },
      { "<leader>gR", "reset_buffer", desc = "Reset buffer" },
      { "<leader>gd", "diffthis", desc = "Diff this file" },
      { "<leader>gu", "stage_hunk", desc = "Stage / unstage hunk" },
      { "<leader>gr", "reset_hunk", mode = { "n", "v" }, desc = "Reset hunk" },
      { "]c", hunk("next"), desc = "Next hunk" },
      { "[c", hunk("prev"), desc = "Previous hunk" },
    }),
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
