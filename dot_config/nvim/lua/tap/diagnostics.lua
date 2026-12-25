-- Diagnostics display config, previously provided by luozhiya/lsp-virtual-improved.nvim.
-- Requires nvim >= 0.13 for virtual_text.current_line
local lsp_symbol = require('tap.utils.lsp').symbol
local nnoremap = require('tap.utils').nnoremap

-- toggle between:
--  1. virtual text on all lines except the cursor line + virtual lines for the cursor line
--  2. no inline diagnostic output
local diagnostic_toggle_map = {
  virtual_text = {
    {
      current_line = false,
      prefix = '●',
    },
    false,
  },
  virtual_lines = {
    { current_line = true },
    false,
  },
}

local diagnostic_toggle_index = 1

vim.diagnostic.config {
  underline = true,
  update_in_insert = false,
  virtual_text = diagnostic_toggle_map.virtual_text[diagnostic_toggle_index],
  virtual_lines = diagnostic_toggle_map.virtual_lines[diagnostic_toggle_index],
  signs = {
    priority = 100,
    text = {
      [vim.diagnostic.severity.ERROR] = lsp_symbol 'error',
      [vim.diagnostic.severity.WARN] = lsp_symbol 'warning',
      [vim.diagnostic.severity.HINT] = lsp_symbol 'hint',
      [vim.diagnostic.severity.INFO] = lsp_symbol 'info',
    },
  },
  severity_sort = true,
  float = {
    show_header = false,
    source = true,
  },
}

-------------
-- Keymaps --
-------------
nnoremap('<leader>cc', function()
  vim.diagnostic.open_float { scope = 'cursor' }
end, { desc = 'Show cursor diagnostics' })
nnoremap('<space>e', function()
  vim.diagnostic.open_float { scope = 'line' }
end, { desc = 'Show line diagnostics' })
nnoremap('<space>q', '<cmd>lua vim.diagnostic.setloclist()<CR>', { desc = 'Open buffer diagnostics in local list' })
nnoremap('<leader>dd', function()
  diagnostic_toggle_index = diagnostic_toggle_index == 1 and 2 or 1

  vim.diagnostic.config {
    virtual_text = diagnostic_toggle_map.virtual_text[diagnostic_toggle_index],
    virtual_lines = diagnostic_toggle_map.virtual_lines[diagnostic_toggle_index],
  }

  local msg = diagnostic_toggle_index == 2 and 'Hide diagnostic output' or 'Show diagnostic output'
  vim.notify(msg, vim.log.levels.INFO, { title = 'Diagnostic' })
end, { desc = 'Toggle diagnostic display' })
