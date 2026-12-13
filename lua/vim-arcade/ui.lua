-- Floating-window helpers shared by the title screen and the levels.
local M = {}

M.ns = vim.api.nvim_create_namespace("vim-arcade")

local current_win = nil

function M.close()
  if current_win and vim.api.nvim_win_is_valid(current_win) then
    vim.api.nvim_win_close(current_win, true)
  end
  current_win = nil
end

--- Make a throwaway buffer holding `lines`. It is read-only and is wiped
--- (deleted) as soon as its window closes.
function M.make_buffer(lines)
  local buf = vim.api.nvim_create_buf(false, true) -- unlisted, scratch
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "vimarcade"
  return buf
end

--- Open `buf` in a centred floating window, replacing any arcade window.
--- opts: width, height, title, footer
function M.open(buf, opts)
  M.close()
  local width = opts.width
  local height = opts.height
  local config = {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    style = "minimal",
    border = "double",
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
  local win = vim.api.nvim_open_win(buf, true, config)
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = false
  current_win = win
  return win
end

function M.set_footer(win, text)
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_set_config(win, { footer = " " .. text .. " ", footer_pos = "center" })
  end
end

--- Buffer-local key mapping (only active inside that buffer).
function M.map(buf, lhs, fn)
  vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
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

--- Pad every line to the same width and centre it inside `width` columns.
function M.center_lines(lines, width)
  local out = {}
  for _, line in ipairs(lines) do
    local w = vim.fn.strdisplaywidth(line)
    local pad = math.max(0, math.floor((width - w) / 2))
    out[#out + 1] = string.rep(" ", pad) .. line
  end
  return out
end

return M
