return {

  {
    "nvim-lualine/lualine.nvim",
    config = function()
      local project = require("modules.project")

      local function get_root()
        return project.name()
      end

      local function get_location()
        return project.root() and "" or os.getenv("PWD")
      end
      require("lualine").setup({
        options = {
          icons_enabled = true,
          component_separators = { left = " ", right = "" },
          section_separators = { left = "", right = "" },
          always_divide_middle = true,
          disabled_filetypes = {
            statusline = { "NeogitStatus", "NeogitCommitView", "NeogitPopup" },
            winbar = { "NeogitStatus", "NeogitCommitView", "NeogitPopup" },
          },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = {
            { get_root, separator = "" },
            { "branch", icon = "" },
            { "diff", icon = "" },
            {
              "diagnostics",
              sources = { "nvim_diagnostic" },
              symbols = { error = "✘ ", warn = " ", info = "» ", hint = "⚑ " },
            },
          },
          lualine_c = { get_location, "filename" },
          lualine_x = { "filetype" },
          lualine_y = { "encoding" },
          lualine_z = { "location" },
        },
        inactive_sections = {
          lualine_a = { "filename" },
          lualine_b = {},
          lualine_c = {},
          lualine_x = { "location" },
          lualine_y = {},
          lualine_z = {},
        },
        tabline = {},
        extensions = { "lazy", "quickfix", "trouble" },
      })
    end,
  },
}
