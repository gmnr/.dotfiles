-- which-key: popup of the keys that can follow a prefix
local function mini_ai_spec()
  local objects = {
    { "(", desc = "() block" },
    { ")", desc = "() block with ws" },
    { "[", desc = "[] block" },
    { "]", desc = "[] block with ws" },
    { "{", desc = "{} block" },
    { "}", desc = "{} block with ws" },
    { "<", desc = "<> block" },
    { ">", desc = "<> block with ws" },
    { "b", desc = ")]} block" },
    { '"', desc = '" string' },
    { "'", desc = "' string" },
    { "`", desc = "` string" },
    { "q", desc = "quote `\"'" },
    { "t", desc = "tag" },
    { "f", desc = "function call" },
    { "a", desc = "argument" },
    { "?", desc = "user prompt" },
    { "_", desc = "between _ (any punctuation)" },
  }
  local prefixes = {
    a = "around",
    i = "inside",
    an = "around next",
    ["in"] = "inside next",
    al = "around last",
    il = "inside last",
  }

  local spec = { mode = { "o", "x" } }
  for prefix, name in pairs(prefixes) do
    spec[#spec + 1] = { prefix, group = name }
    for _, obj in ipairs(objects) do
      local desc = obj.desc
      if prefix:sub(1, 1) == "i" then
        desc = desc:gsub(" with ws", "")
      end
      spec[#spec + 1] = { prefix .. obj[1], desc = desc }
    end
  end
  return spec
end

return {
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Buffer keymaps (which-key)",
      },
      {
        "<C-w><Space>",
        function()
          -- stays open so window commands can be chained (<Esc> to leave)
          require("which-key").show({ keys = "<C-w>", loop = true })
        end,
        desc = "Window mode (which-key)",
      },
    },
    opts = {
      preset = "modern",
      win = { border = "rounded" },
      plugins = {
        -- z= opens a which-key list of suggestions (<leader><Tab> stays on 1z=)
        spelling = { enabled = true, suggestions = 20 },
      },
      spec = {
        -- leader groups (normal + visual, since some of them have visual maps)
        {
          mode = { "n", "x" },
          { "<leader>a", group = "clipboard", icon = { icon = "󰆏 ", color = "yellow" } },
          { "<leader>c", group = "code", icon = { icon = " ", color = "orange" } },
          { "<leader>d", group = "debug", icon = { icon = "󰃤 ", color = "red" } },
          { "<leader>e", group = "hledger", icon = { icon = "󰄔 ", color = "green" } },
          { "<leader>f", group = "file / run / tools", icon = { icon = "󰈔 ", color = "cyan" } },
          { "<leader>g", group = "git", icon = { cat = "filetype", name = "git" } },
          { "<leader>q", group = "close / quickfix", icon = { icon = "󰈆 ", color = "red" } },
          { "<leader>Q", group = "quit nvim", icon = { icon = "󰈆 ", color = "red" } },
          { "<leader>s", group = "surround", icon = { icon = "󰅨 ", color = "purple" } },
          { "<leader>t", group = "text", icon = { icon = "󰊄 ", color = "blue" } },
          { "<leader>w", group = "write", icon = { icon = "󰆓 ", color = "green" } },
          { "<leader>x", group = "trouble", icon = { icon = "󱖫 ", color = "red" } },
          { "<leader>y", group = "pickers", icon = { icon = " ", color = "green" } },
        },

        -- leaf icons the default rules don't already guess from the desc
        { "<leader>fu", icon = { cat = "filetype", name = "lazy" } },
        { "<leader>fy", icon = { icon = "󰏗 ", color = "orange" } },
        { "<leader>ff", icon = { icon = " ", color = "green" } },
        { "<leader>qk", icon = { icon = "󰁨 ", color = "yellow" } },
        { "<leader>ql", icon = { icon = "󰁨 ", color = "yellow" } },
        { "<leader>tt", icon = { icon = "󰛔 ", color = "blue" } },
        { "<leader><Tab>", icon = { icon = "󰓆 ", color = "azure" } },

        -- other prefixes
        { "[", group = "prev" },
        { "]", group = "next" },
        { "g", group = "goto" },
        { "gr", group = "lsp (builtin)", icon = { icon = " ", color = "orange" } },
        { "grn", desc = "Rename symbol" },
        { "gra", desc = "Code action", mode = { "n", "x" } },
        { "grr", desc = "References" },
        { "gri", desc = "Implementation" },
        { "grt", desc = "Type definition" },
        { "grx", desc = "Run codelens" },
        { "gO", desc = "Document symbols" },
        { "z", group = "fold / spell / scroll" },
        { "<C-y>", group = "emmet", mode = { "n", "v" }, icon = { cat = "filetype", name = "html" } },

        -- mini.ai textobjects
        mini_ai_spec(),
      },
    },
  },
}
