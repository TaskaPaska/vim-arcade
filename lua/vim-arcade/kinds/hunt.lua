-- Hunt levels: read-only text with a glowing target. Land the cursor on it,
-- and the next one lights up. Clear every target to win.
-- level.text:    lines of text
-- level.targets: position specs (see game.resolve), in order
-- level.start:   optional start position spec
local ui = require("vim-arcade.ui")
local game = require("vim-arcade.game")

local M = {}

function M.prepare(s)
  local lines = s.level.text
  local buf = ui.make_buffer(lines)
  s.targets = {}
  for i, spec in ipairs(s.level.targets) do
    s.targets[i] = game.resolve(lines, spec)
  end
  s.target_i = 1
  local cursor = s.level.start and game.resolve(lines, s.level.start) or { 1, 0 }
  return { buf = buf, cursor = cursor, numbers = true, title = "HUNT" }
end

function M.status(s)
  return ("TARGET %d/%d"):format(math.min(s.target_i, #s.targets), #s.targets)
end

function M.attach(s)
  local mark
  local function draw()
    local t = s.targets[s.target_i]
    if mark then
      pcall(vim.api.nvim_buf_del_extmark, s.buf, ui.ns, mark)
      mark = nil
    end
    if t then
      local len = #(vim.api.nvim_buf_get_lines(s.buf, t[1] - 1, t[1], false)[1] or "")
      mark = vim.api.nvim_buf_set_extmark(s.buf, ui.ns, t[1] - 1, t[2], {
        end_col = math.min(t[2] + 1, len),
        hl_group = "VimArcadeTarget",
        priority = 200,
        -- an empty line has no character to colour, so show a marker instead
        virt_text = len == 0 and { { " ", "VimArcadeTarget" } } or nil,
        virt_text_pos = len == 0 and "overlay" or nil,
      })
    end
  end
  draw()

  s.check = function()
    if s.done or not vim.api.nvim_win_is_valid(s.win) then
      return
    end
    local pos = vim.api.nvim_win_get_cursor(s.win)
    local t = s.targets[s.target_i]
    if t and pos[1] == t[1] and pos[2] == t[2] then
      s.target_i = s.target_i + 1
      if s.target_i > #s.targets then
        game.finish(s, true)
      else
        draw()
        game.refresh(s)
      end
    end
  end
  vim.api.nvim_create_autocmd("CursorMoved", { group = s.group, buffer = s.buf, callback = s.check })
end

return M
