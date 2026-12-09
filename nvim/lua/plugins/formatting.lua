return {
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = "ConformInfo",
    lazy = true,
    keys = {
      {
        "<leader>cf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = "",
        desc = "Format buffer / range",
      },
    },
    opts = {
      formatters = {
        stylua = {
          prepend_args = function(_, ctx)
            if vim.fs.root(ctx.dirname, { "stylua.toml", ".stylua.toml" }) then
              return {}
            end
            return { "--indent-type", "Spaces", "--indent-width", "2", "--sort-requires" }
          end,
        },
        sqlriver_formatter = {
          command = "python3",
          args = { "/Users/gmnr/.dotfiles/sql/sql-formatter.py" },
          stdin = true,
        },
        prettier = {
          prepend_args = function()
            return {
              "--print-width",
              "80",
              "--prose-wrap",
              "always",
            }
          end,
        },
        br_newline = {
          command = "awk",
          args = {
            "-v",
            "width=80",
            "-f",
            vim.fn.stdpath("config") .. "/formatters/br_newline.awk",
          },
          stdin = true,
        },
      },
      formatters_by_ft = {
        lua = { "stylua" },
        python = { "black" },
        json = { "jq" },
        javascript = { "prettier" },
        typescript = { "prettier" },
        html = { "prettier" },
        markdown = { "prettier", "br_newline" },
        sql = { "sqlriver_formatter" },
        sh = { "beautysh" },
        zsh = { "beautysh" },
      },
      format_on_save = { timeout_ms = 500, lsp_format = "fallback" },
    },
    init = function()
      vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
    end,
  },
}
