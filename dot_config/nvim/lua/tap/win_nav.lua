-- Window lookup shared by the rex and tmux navigation
local M = {}

-- DiffBandit surrounds its diffs with helper windows (line numbers, connectors,
-- headers and overview strips) which push focus back to the diff on entry
---@param win integer
local function is_diffbandit_helper(win)
  if not vim.w[win].diffbandit_window then
    return false
  end
  local buf = vim.api.nvim_win_get_buf(win)
  return vim.bo[buf].filetype == '' and not require('diffbandit').owns_buffer(buf)
end

--- Find the window in a direction, looking past any helper windows. Steps through
--- them with events off as winnr('2l') miscounts when windows aren't focusable.
---@param key 'h'|'j'|'k'|'l'
---@return integer? win nil when there's nothing further in that direction
function M.find_win(key)
  local start = vim.api.nvim_get_current_win()
  local last_accessed = vim.fn.win_getid(vim.fn.winnr '#')
  local win = start
  local found

  while not found do
    vim.cmd('noautocmd wincmd ' .. key)
    local next_win = vim.api.nvim_get_current_win()
    if next_win == win then
      break
    end
    win = next_win
    if not is_diffbandit_helper(win) then
      found = win
    end
  end

  -- Go back, keeping <C-w>p pointing at the same window
  for _, previous in ipairs { last_accessed, start } do
    if vim.api.nvim_win_is_valid(previous) then
      vim.cmd(string.format('noautocmd call win_gotoid(%d)', previous))
    end
  end
  return found
end

return M
