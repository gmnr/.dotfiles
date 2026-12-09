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
        cmd = "Mason",
        keys = { { "<leader>fy", "<cmd>Mason<CR>", desc = "Mason (LSP / tools)" } },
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
    init = function()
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
    end,
  },
}
