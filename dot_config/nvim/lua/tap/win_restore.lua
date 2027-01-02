-- Undo a split's effect on the layout when it closes.
--
-- Vim hands a closed window's space to a neighbour rather than to the windows
-- it was taken from. Remember every window's size from before each split, and
-- put those sizes back once that split closes. If other windows have opened or
-- closed in the meantime the sizes no longer apply, so Vim's layout is kept.
-- Splits closed out of order hand their remembered sizes on to later splits, so
-- the original layout still comes back once the last of them closes.
--
-- If the terminal was resized while the split was open the sizes are scaled to
-- fit, except for 'winfixheight'/'winfixwidth' windows which keep theirs.

local augroup = require('tap.utils').augroup

---@alias WinSizes table<integer, { width: integer, height: integer }>

---@type table<integer, WinSizes> tabpage -> last known sizes
local latest = {}
---@class WinLayout
---@field sizes WinSizes
---@field columns integer
---@field lines integer
---@field stale boolean? a window has since gone, so the sizes no longer add up

---@type table<integer, WinLayout> window -> layout before it opened
local before = {}

local function is_float(win)
  return vim.api.nvim_win_get_config(win).relative ~= ''
end

---@return WinSizes
local function get_sizes(tab)
  local sizes = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    if not is_float(win) then
      sizes[win] = { width = vim.api.nvim_win_get_width(win), height = vim.api.nvim_win_get_height(win) }
    end
  end
  return sizes
end

local function record()
  local tab = vim.api.nvim_get_current_tabpage()
  latest[tab] = get_sizes(tab)
end

local function same_windows(a, b)
  for win in pairs(a) do
    if not b[win] then
      return false
    end
  end
  return vim.tbl_count(a) == vim.tbl_count(b)
end

--- Update layouts that include a window which is closing
---@param closed integer
---@param closed_layout WinLayout? layout from before the closing window opened
local function forget(closed, closed_layout)
  for win, layout in pairs(before) do
    if layout.sizes[closed] then
      local sizes = vim.tbl_extend('force', {}, layout.sizes)
      sizes[closed] = nil

      if closed_layout and same_windows(sizes, closed_layout.sizes) then
        before[win] = closed_layout
      else
        before[win] = { sizes = sizes, columns = layout.columns, lines = layout.lines, stale = true }
      end
    end
  end
end

--- Resize windows along one axis
---@param sizes WinSizes
---@param axis 'width'|'height'
---@param ratio number how much the terminal has grown since sizes were recorded
local function apply(sizes, axis, ratio)
  local set_size = axis == 'width' and vim.api.nvim_win_set_width or vim.api.nvim_win_set_height
  local targets = {}
  for win, size in pairs(sizes) do
    local fixed = vim.wo[win]['winfix' .. axis]
    local target = fixed and size[axis] or math.max(1, math.floor(size[axis] * ratio + 0.5))
    table.insert(targets, { win = win, fixed = fixed, size = target })
  end

  -- Scaled sizes may not add up exactly and the last window set wins, so finish
  -- with the ones where it matters most: fixed windows, then small ones
  table.sort(targets, function(a, b)
    if a.fixed ~= b.fixed then
      return b.fixed
    end
    if a.size ~= b.size then
      return a.size > b.size
    end
    return a.win < b.win
  end)

  for _, target in ipairs(targets) do
    set_size(target.win, target.size)
  end
end

---@param tab integer
---@param layout WinLayout
local function restore(tab, layout)
  if layout.stale or not vim.api.nvim_tabpage_is_valid(tab) then
    return
  end
  if not same_windows(layout.sizes, get_sizes(tab)) then
    return
  end

  -- Resizing one window shifts its neighbours, so a second pass is needed to
  -- settle (winrestcmd() does the same)
  for _ = 1, 2 do
    apply(layout.sizes, 'height', vim.o.lines / layout.lines)
    apply(layout.sizes, 'width', vim.o.columns / layout.columns)
  end
  latest[tab] = get_sizes(tab)
end

augroup('TapWinRestore', {
  { events = { 'VimEnter', 'WinResized', 'TabEnter' }, callback = record },
  {
    events = { 'WinNew' },
    callback = function()
      local win = vim.api.nvim_get_current_win()
      if is_float(win) then
        return
      end
      local sizes = latest[vim.api.nvim_get_current_tabpage()]
      if sizes and not sizes[win] then
        before[win] = { sizes = sizes, columns = vim.o.columns, lines = vim.o.lines }
      end
      record()
    end,
  },
  {
    events = { 'WinClosed' },
    callback = function(args)
      local win = tonumber(args.match) --[[@as integer]]
      local layout = before[win]
      before[win] = nil
      forget(win, layout)
      if not layout or not vim.api.nvim_win_is_valid(win) then
        return
      end
      local tab = vim.api.nvim_win_get_tabpage(win)
      -- the window is still in the layout until the autocommand returns
      vim.schedule(function()
        restore(tab, layout)
      end)
    end,
  },
  {
    events = { 'TabClosed' },
    callback = function()
      for tab in pairs(latest) do
        if not vim.api.nvim_tabpage_is_valid(tab) then
          latest[tab] = nil
        end
      end
    end,
  },
})
