return {
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        sections = {
          { section = "header" },
          {
            icon = " ",
            title = "Keymaps",
            indent = 2,
            padding = 1,
            { icon = " ", key = "a", desc = "New File", action = ":ene | startinsert" },
            { icon = " ", key = "s", desc = "Git Files", action = ":lua Snacks.dashboard.pick('git_status')" },
            { icon = " ", key = "d", desc = "Git Hunks", action = ":lua Snacks.dashboard.pick('git_diff')" },
            { icon = " ", key = "/", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
            {
              icon = " ",
              key = "fd",
              desc = "Config",
              action = ":lua Snacks.dashboard.pick('files', {cwd = '~/.dotfiles', hidden = true})",
            },
            {
              icon = " ",
              key = "g",
              desc = "Git",
              action = ":Neogit",
              enabled = function()
                return require("modules.project").root() ~= nil
              end,
            },
            { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
            { icon = "󰏗 ", key = "m", desc = "Mason", action = ":Mason" },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
          { icon = " ", title = "Projects", section = "projects", limit = 4, indent = 2, padding = 1 },
          { icon = " ", title = "Recent Files", section = "recent_files", indent = 2, padding = 1 },
          {
            icon = " ",
            title = "Git Status",
            section = "terminal",
            enabled = function()
              return require("modules.project").root() ~= nil
            end,
            cmd = "git --no-pager diff --stat -B -M -C",
            indent = 2,
            padding = 1,
          },
          { section = "startup" },
        },
      },
    },
  },
}
