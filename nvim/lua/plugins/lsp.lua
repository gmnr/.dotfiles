return {

  -- lspconfig
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    init = function()
      -- servers and formatters come from brew and `uv tool`; make sure uv's bin dir is on PATH
      local uv_bin = vim.fn.expand("~/.local/bin")
      if not vim.tbl_contains(vim.split(vim.env.PATH, ":"), uv_bin) then
        vim.env.PATH = uv_bin .. ":" .. vim.env.PATH
      end

      -- diagnostic options
      vim.diagnostic.config({
        virtual_text = false,
        underline = true,
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "✘",
            [vim.diagnostic.severity.WARN] = "",
            [vim.diagnostic.severity.HINT] = "⚑",
            [vim.diagnostic.severity.INFO] = "»",
          },
        },
      })
    end,
    config = function()
      vim.lsp.config("lua_ls", {
        settings = { Lua = { diagnostics = { globals = { "vim", "Snacks" }, disable = { "need-check-nil" } } } },
      })
      vim.lsp.config("basedpyright", {
        settings = {
          basedpyright = {
            disableTaggedHints = false,
            analysis = { typeCheckingMode = "basic" },
          },
        },
      })

      vim.lsp.enable({ "lua_ls", "marksman", "basedpyright" })
    end,
  },
}
