local plugin = require("nix-plugin")
local theme = require("core.theme")

local pdf_bootstrap = "SnacksPdfBootstrap"

local function apply_highlights()
  vim.api.nvim_set_hl(0, "SnacksIndentScope", { fg = theme.indent_scope, bold = true })
  vim.api.nvim_set_hl(0, "SnacksDim", { fg = theme.fg_dark })
end

return {
  plugin.spec("snacks-nvim", {
    event = { "BufReadPre", "BufNewFile" },
    init = function()
      -- snacks takes over PDF reads with BufReadCmd, which runs instead of
      -- BufReadPre. Until snacks is configured, stand in for it: load snacks
      -- through its usual event, then hand this read to the image viewer.
      vim.api.nvim_create_autocmd("BufReadCmd", {
        group = vim.api.nvim_create_augroup(pdf_bootstrap, { clear = true }),
        pattern = "*.pdf",
        callback = function(event)
          vim.api.nvim_exec_autocmds("BufReadPre", { buffer = event.buf, modeline = false })
          require("snacks.image").setup(event)
        end,
      })
    end,
    config = function()
      apply_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("IndentScopeHighlights", { clear = true }),
        callback = apply_highlights,
      })
      local snacks = require("snacks")
      snacks.setup({
        image = {
          enabled = true,
          -- image.nvim already opens raster images and renders notebook output.
          formats = { "pdf" },
          doc = { enabled = false },
          math = { enabled = false },
        },
        dim = {
          enabled = true,
          scope = {
            min_size = 2,
            cursor = false,
            treesitter = { enabled = false },
          },
          animate = {
            easing = "outQuad",
            duration = { step = 12, total = 180 },
          },
          filter = function(buf)
            return vim.g.snacks_dim ~= false
              and vim.b[buf].snacks_dim ~= false
              and vim.bo[buf].buftype == ""
              and vim.bo[buf].filetype ~= "dashboard"
          end,
        },
        indent = {
          enabled = true,
          filter = function(buf)
            return vim.g.snacks_indent ~= false
              and vim.b[buf].snacks_indent ~= false
              and vim.bo[buf].buftype == ""
              and vim.bo[buf].filetype ~= "dashboard"
          end,
          indent = { enabled = false },
          scope = {
            only_current = true,
            char = "┃",
            cursor = false,
            treesitter = { enabled = false },
          },
          animate = {
            style = "down",
            easing = "linear",
            duration = { step = 20, total = 300 },
          },
        },
      })
      snacks.indent.enable()
      snacks.dim.enable()
      require("core.pdf-pages").setup()
      pcall(vim.api.nvim_del_augroup_by_name, pdf_bootstrap)
    end,
  }),
}
