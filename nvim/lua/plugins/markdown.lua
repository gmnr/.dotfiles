return {

  -- markview
  {
    "OXY2DEV/markview.nvim",
    ft = "markdown",
    config = function()
      local presets = require("markview.presets")

      require("markview").setup({
        splitview_winopts = {
          split = "right",
        },
        preview = {
          enable = false,
          icon_provider = "devicons",
        },
        markdown = {
          headings = presets.headings.marker,
          horizontal_rules = presets.thin,
          tables = presets.single,
        },
      })
      require("modules.markview_split").setup()
    end,
  },
}
