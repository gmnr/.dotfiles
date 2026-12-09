return {
  {
    "folke/snacks.nvim",
    opts = {
      explorer = { enabled = true },
      picker = {
        sources = {
          buffers = { current = false },
          files = { hidden = true, ignored = true, exclude = { ".venv", "venv" } },
          grep = { hidden = true, exclude = { ".venv", "venv" } },
          projects = {
            filter = { paths = { ["~/.local/share/nvim/lazy/snacks.nvim"] = false, ["/opt/homebrew"] = false } },
          },
          explorer = {
            layout = { layout = { position = "right" } },
            auto_close = true,
            hidden = true,
          },
        },
        layout = { preset = "ivy" },
        win = {
          input = {
            keys = {
              ["<Esc>"] = { "close", mode = { "n", "i" } },
              ["<c-o>"] = { "qflist", mode = { "i", "n" } },
              ["<c-e>"] = { "preview_scroll_up", mode = { "i", "n" } },
              ["<c-n>"] = { "preview_scroll_down", mode = { "i", "n" } },
              ["<c-d>"] = { "edit_vsplit", mode = { "i", "n" } },
            },
          },
        },
      },
    },
    keys = function()
      local function repo_root()
        return { cwd = require("modules.project").root() }
      end

      local picker_keys = {
        -- find
        {
          "<leader>fd",
          function()
            local root = require("modules.project").root()
            if root then
              Snacks.picker.files({ cwd = root })
            else
              Snacks.picker.projects()
            end
          end,
          desc = "Files in repo (projects outside one)",
        },
        {
          "<leader><space>",
          "files",
          function()
            return { cwd = vim.env.DOTFILES }
          end,
          desc = "Dotfiles",
        },
        { "<leader>,", "buffers", desc = "Buffers" },
        { "<leader>/", "grep", repo_root, desc = "Grep repo" },
        { "<leader>yw", "explorer", repo_root, desc = "Explorer" },
        { "<leader>ya", "smart", desc = "Smart find" },
        { "<leader>yg", "git_files", repo_root, desc = "Git files" },
        { "<leader>yp", "projects", desc = "Projects" },

        -- git
        { "<leader>yb", "git_branches", repo_root, desc = "Git branches" },
        { "<leader>yl", "git_log", repo_root, desc = "Git log" },
        { "<leader>ys", "git_status", repo_root, desc = "Git status" },
        { "<leader>yd", "git_diff", repo_root, desc = "Git diff (hunks)" },

        -- search
        { '<leader>y"', "registers", desc = "Registers" },
        { "<leader>:", "commands", desc = "Commands" },
        { "<leader>yh", "help", desc = "Help" },
        { "<leader>yk", "keymaps", desc = "Keymaps" },
        { "<leader>ym", "man", desc = "Man pages" },
        { "<leader>yn", "notifications", desc = "Notifications" },
        { "<leader>yq", "qflist", desc = "Quickfix list" },
        { "<leader>yL", "loclist", desc = "Location list" },
        { "<leader>yy", "resume", desc = "Resume last picker" },
        { "<leader>yu", "undo", desc = "Undo history" },

        { "<leader>yx", "diagnostics_buffer", desc = "Diagnostics (buffer)" },
        { "<leader>yX", "diagnostics", desc = "Diagnostics (all)" },
        {
          "<leader>yS",
          "lsp_symbols",
          { layout = { preset = "right" }, jump = { close = false } },
          desc = "Symbols sidebar",
        },
        {
          "<leader>yR",
          "lsp_references",
          { layout = { preset = "right" }, jump = { close = false } },
          desc = "References sidebar",
        },

        -- lsp
        { "gd", "lsp_definitions", desc = "Definitions" },
        { "gD", "lsp_declarations", desc = "Declarations" },
        { "gI", "lsp_implementations", desc = "Implementations" },
        { "gy", "lsp_type_definitions", desc = "Type definitions" },
      }

      return vim.tbl_map(function(row)
        local lhs, picker, opts = row[1], row[2], row[3]
        local rhs = picker
        if type(picker) == "string" then
          rhs = function()
            Snacks.picker[picker](type(opts) == "function" and opts() or opts)
          end
        end
        return { lhs, rhs, desc = row.desc }
      end, picker_keys)
    end,
  },
}
