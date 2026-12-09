return {

  -- html/css development
  {
    "mattn/emmet-vim",
    init = function()
      -- default leader (<C-y>)
      vim.g.user_emmet_mode = "nv"
    end,
    ft = { "html", "css" },
  },
}
