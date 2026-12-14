-- Floating-window helpers shared by menus and levels.
local M = {}

M.ns = vim.api.nvim_create_namespace("vim-arcade")

local open_wins = {}

--- True while close_all is running, so a level can tell "the arcade closed
--- my window" apart from "the player typed :q".
M.closing = false

--- Close every window the arcade has opened.
function M.close_all()
  M.closing = true
  for _, win in ipairs(open_wins) do
    if vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end
  open_wins = {}
  M.closing = false
end

--- A throwaway buffer holding `lines`, wiped as soon as its window closes.
--- With undo history cleared, so `u` can't undo the level's setup.
function M.make_buffer(lines, modifiable)
  local buf = vim.api.nvim_create_buf(false, true) -- unlisted, scratch
  vim.bo[buf].undolevels = -1
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].undolevels = -123456 -- back to the global setting
  vim.bo[buf].modifiable = modifiable or false
  vim.bo[buf].modified = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "vimarcade"
  return buf
end

--- Open `buf` in a floating window.
--- opts: row, col, width, height, title, footer, focus, border
function M.open(buf, opts)
  local config = {
    relative = "editor",
    width = opts.width,
    height = opts.height,
    row = opts.row,
    col = opts.col,
    style = "minimal",
    border = opts.border or "double",
    focusable = opts.focus ~= false,
    zindex = opts.zindex,
  }
  -- Neovim rejects title_pos/footer_pos unless the title/footer text is set too.
  if opts.title then
    config.title = " " .. opts.title .. " "
    config.title_pos = "center"
  end
  if opts.footer then
    config.footer = " " .. opts.footer .. " "
    config.footer_pos = "center"
  end
  local win = vim.api.nvim_open_win(buf, opts.focus ~= false, config)
  vim.wo[win].wrap = false
  open_wins[#open_wins + 1] = win
  return win
end

--- Draw the decorated backdrop (frame, binary stars, dust) behind every
--- arcade window that is open right now. See decor.lua.
function M.decorate()
  if vim.g.vim_arcade_decor == false then
    return
  end
  local box = nil
  for _, win in ipairs(open_wins) do
    if vim.api.nvim_win_is_valid(win) then
      local c = vim.api.nvim_win_get_config(win)
      local r0, c0 = c.row, c.col
      local r1, c1 = c.row + c.height + 1, c.col + c.width + 1 -- + border
      box = box and { math.min(box[1], r0), math.min(box[2], c0), math.max(box[3], r1), math.max(box[4], c1) }
        or { r0, c0, r1, c1 }
    end
  end
  if not box then
    return
  end
  local width, height = vim.o.columns, vim.o.lines - vim.o.cmdheight
  local lines, hls = require("vim-arcade.decor").render(width, height, box)
  local buf = M.make_buffer(lines)
  for _, h in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(buf, M.ns, h[1], h[2], { end_col = h[3], hl_group = h[4] })
  end
  local win = M.open(buf, {
    row = 0, col = 0, width = width, height = height,
    border = "none", focus = false, zindex = 1,
  })
  vim.wo[win].winhighlight = "Normal:VimArcadeBackdrop,NormalFloat:VimArcadeBackdrop"
end

--- Open one window centred on the screen.
function M.open_centered(buf, opts)
  opts.width = math.min(opts.width, vim.o.columns - 4)
  opts.height = math.min(opts.height, vim.o.lines - 4)
  opts.row = math.max(0, math.floor((vim.o.lines - opts.height) / 2) - 1)
  opts.col = math.max(0, math.floor((vim.o.columns - opts.width) / 2))
  return M.open(buf, opts)
end

function M.set_footer(win, text)
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_set_config(win, { footer = " " .. text .. " ", footer_pos = "center" })
  end
end

--- Buffer-local key mapping (only active inside that buffer).
function M.map(buf, lhs, fn, modes)
  vim.keymap.set(modes or "n", lhs, fn, { buffer = buf, nowait = true, silent = true })
end

--- Highlight a whole line (0-based row) with a highlight group.
function M.hl_line(buf, row, group, priority)
  local text = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
  if text == "" then
    return
  end
  vim.api.nvim_buf_set_extmark(buf, M.ns, row, 0, {
    end_col = #text,
    hl_group = group,
    priority = priority,
  })
end

--- Highlight one character (0-based row/col).
function M.hl_char(buf, row, col, group, priority)
  return vim.api.nvim_buf_set_extmark(buf, M.ns, row, col, {
    end_col = col + 1,
    hl_group = group,
    priority = priority,
  })
end

--- Centre every line inside `width` columns.
function M.center_lines(lines, width)
  local out = {}
  for _, line in ipairs(lines) do
    local w = vim.fn.strdisplaywidth(line)
    out[#out + 1] = string.rep(" ", math.max(0, math.floor((width - w) / 2))) .. line
  end
  return out
end

--- Longest display width in a list of lines.
function M.max_width(lines)
  local w = 0
  for _, line in ipairs(lines) do
    w = math.max(w, vim.fn.strdisplaywidth(line))
  end
  return w
end

--- A list menu: header lines, then items you pick with j/k + Enter (or a digit).
--- spec: title, footer, width, header (lines), header_hl, items = { {label, action, hl} },
---       on_back (q), cursor (item index to start on)
function M.menu(spec)
  M.close_all()
  local width = spec.width or 64
  local lines, item_rows = {}, {}
  for _, line in ipairs(spec.header or {}) do
    lines[#lines + 1] = line
  end
  for i, item in ipairs(spec.items) do
    if item.gap then
      lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "   " .. item.label
    item_rows[i] = #lines
  end
  lines[#lines + 1] = ""

  local buf = M.make_buffer(lines)
  local win = M.open_centered(buf, {
    width = width,
    height = #lines,
    title = spec.title,
    footer = spec.footer or "j/k move   Enter select   q back",
  })
  vim.wo[win].cursorline = true
  vim.wo[win].winhighlight = "CursorLine:VimArcadeSelect"
  M.decorate()

  for row, group in pairs(spec.header_hl or {}) do
    M.hl_line(buf, row - 1, group)
  end
  for i, item in ipairs(spec.items) do
    if item.hl then
      M.hl_line(buf, item_rows[i] - 1, item.hl)
    end
  end

  -- Keep the cursor on menu items only.
  local current = math.min(spec.cursor or 1, #spec.items)
  vim.api.nvim_win_set_cursor(win, { item_rows[current], 1 })
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      local row = vim.api.nvim_win_get_cursor(win)[1]
      local n = #spec.items
      if row >= item_rows[n] then
        current = n
      elseif row <= item_rows[1] then
        current = 1
      elseif row > item_rows[current] then
        current = current + 1 -- j: step to the next item, skipping blank lines
      elseif row < item_rows[current] then
        current = current - 1 -- k: step to the previous item
      end
      if row ~= item_rows[current] then
        vim.api.nvim_win_set_cursor(win, { item_rows[current], 1 })
      end
    end,
  })

  local function pick(i)
    local item = spec.items[i]
    if item and item.action then
      vim.schedule(item.action)
    end
  end
  M.map(buf, "<CR>", function()
    pick(current)
  end)
  for i = 1, math.min(9, #spec.items) do
    M.map(buf, tostring(i), function()
      pick(i)
    end)
  end
  M.map(buf, "q", function()
    vim.schedule(spec.on_back or M.close_all)
  end)
  return buf, win
end

return M
