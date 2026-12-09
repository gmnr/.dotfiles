return {

  -- mason
  {
    "mason-org/mason-lspconfig.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      ensure_installed = {
        "lua_ls",
        "stylua",
        "marksman",
        "basedpyright",
      },
      automatic_enable = { exclude = { "stylua" } },
    },
    dependencies = {
      {
        "mason-org/mason.nvim",
        opts = {
          ui = {
            border = "rounded",
          },
        },
        config = function(_, opts)
          local uv_bin = vim.fn.expand("~/.local/bin")
          if not vim.tbl_contains(vim.split(vim.env.PATH, ":"), uv_bin) then
            vim.env.PATH = uv_bin .. ":" .. vim.env.PATH
          end
          require("mason").setup(opts)

          local registry = require("mason-registry")
          registry.refresh(function()
            for _, name in ipairs({ "black", "beautysh", "prettier" }) do
              local pkg = registry.get_package(name)
              if not pkg:is_installed() then
                pkg:install()
              end
            end
          end)
        end,
      },
    },
  },

  -- lspconfig
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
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
    end,
  },

  -- formatter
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
            [=[
              function flush(   text, n, segs, s, nw, w, j, line, pre, out) {
                if (!np) return
                if (para !~ /<br[ \t]*\/?>/) { printf "%s", raw; np = 0; raw = ""; return }
                text = para
                gsub(/<br[ \t]*\/?>/, "&\001", text)
                n = split(text, segs, "\001")
                pre = first; out = ""
                for (s = 1; s <= n; s++) {
                  gsub(/^[ \t]+|[ \t]+$/, "", segs[s])
                  if (segs[s] == "") continue
                  nw = split(segs[s], w, /[ \t]+/)
                  line = ""
                  for (j = 1; j <= nw; j++) {
                    if (line != "" && length(pre line " " w[j]) > width) {
                      out = out pre line "\n"; pre = cont; line = w[j]
                    } else line = (line == "" ? w[j] : line " " w[j])
                  }
                  out = out pre line "\n"; pre = cont
                }
                printf "%s", out
                np = 0; raw = ""
              }
              BEGIN { if (!width) width = 80 }
              /^[ \t]*(```|~~~)/ { flush(); fence = !fence; print; next }
              fence { print; next }
              /^[ \t]*$/ || /^[ \t]*[|#>]/ || /^[ \t]*([-*_=][ \t]*)([-*_=][ \t]*)([-*_=][ \t]*)+$/ || /[ \t][ \t]$/ || /\\$/ {
                if (np && $0 !~ /^[ \t]*$/ && $0 !~ /^[ \t]*[|#>]/ && $0 !~ /^[ \t]*([-*_=][ \t]*){3,}$/) { raw = raw $0 "\n"; para = para " " $0; flush(); next }
                flush(); print; next
              }
              match($0, /^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/) {
                flush()
                first = substr($0, 1, RLENGTH); cont = sprintf("%" RLENGTH "s", "")
                para = substr($0, RLENGTH + 1); raw = $0 "\n"; np = 1; next
              }
              {
                if (!np) {
                  match($0, /^[ \t]*/); first = cont = substr($0, 1, RLENGTH)
                  para = substr($0, RLENGTH + 1); raw = $0 "\n"; np = 1
                } else { s = $0; sub(/^[ \t]+/, "", s); para = para " " s; raw = raw $0 "\n" }
              }
              END { flush() }
            ]=],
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
