-- open a snacks picker source with fixed options
local function pick(source, opts)
  return function()
    Snacks.picker[source](opts)
  end
end

-- same, rooted at the current file's repo (looked up when the key is pressed)
local function pick_in_repo(source)
  return function()
    Snacks.picker[source]({ cwd = require("modules.project").root() })
  end
end

-- right-hand sidebar that stays open while you jump
local sidebar = { layout = { preset = "right" }, jump = { close = false } }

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
          list = {
            keys = {
              ["<c-e>"] = "preview_scroll_up",
              ["<c-n>"] = "preview_scroll_down",
            },
          },
        },
      },
    },
    keys = {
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
        function()
          Snacks.picker.files({ cwd = vim.env.DOTFILES })
        end,
        desc = ".dotfiles",
      },
      { "<leader>,", pick("buffers"), desc = "Buffers" },
      { "<leader>/", pick_in_repo("grep"), desc = "Grep repo" },
      { "<leader>yw", pick_in_repo("explorer"), desc = "Explorer" },
      { "<leader>ya", pick("smart"), desc = "Smart find" },
      { "<leader>yg", pick_in_repo("git_files"), desc = "Git files" },
      { "<leader>yp", pick("projects"), desc = "Projects" },

      -- git
      { "<leader>yb", pick_in_repo("git_branches"), desc = "Git branches" },
      { "<leader>yl", pick_in_repo("git_log"), desc = "Git log" },
      { "<leader>ys", pick_in_repo("git_status"), desc = "Git status" },
      { "<leader>yd", pick_in_repo("git_diff"), desc = "Git diff (hunks)" },

      -- search
      { '<leader>y"', pick("registers"), desc = "Registers" },
      { "<leader>:", pick("commands"), desc = "Commands" },
      { "<leader>yi", pick("help"), desc = "Help" },
      { "<leader>yk", pick("keymaps"), desc = "Keymaps" },
      { "<leader>ym", pick("man"), desc = "Man pages" },
      { "<leader>yn", pick("notifications"), desc = "Notifications" },
      { "<leader>yq", pick("qflist"), desc = "Quickfix list" },
      { "<leader>yL", pick("loclist"), desc = "Location list" },
      { "<leader>yy", pick("resume"), desc = "Resume last picker" },
      { "<leader>yu", pick("undo"), desc = "Undo history" },
      {
        "<leader>yh",
        function()
          require("modules.snippet_picker").open()
        end,
        desc = "Snippets for this folder",
      },
      {
        "<C-s>",
        function()
          require("modules.snippet_picker").open()
        end,
        mode = "i",
        desc = "Snippets for this folder",
      },

      { "<leader>yx", pick("diagnostics_buffer"), desc = "Diagnostics (buffer)" },
      { "<leader>yX", pick("diagnostics"), desc = "Diagnostics (all)" },
      { "<leader>yS", pick("lsp_symbols", sidebar), desc = "Symbols sidebar" },
      { "<leader>yR", pick("lsp_references", sidebar), desc = "References sidebar" },

      -- lsp
      { "gd", pick("lsp_definitions"), desc = "Definitions" },
      { "gD", pick("lsp_declarations"), desc = "Declarations" },
      { "gI", pick("lsp_implementations"), desc = "Implementations" },
      { "gy", pick("lsp_type_definitions"), desc = "Type definitions" },
    },
  },
}
