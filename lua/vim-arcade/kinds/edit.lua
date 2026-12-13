-- Edit levels: change YOUR TEXT until it matches the GOAL, then be in Normal
-- mode (press Esc) to clear the level.
-- level.start:  starting lines
-- level.target: goal lines
-- level.cursor: optional start position spec
-- level.setup:  optional function(buf) run in the play window before you start
--               (used by the undo level to make changes you then undo)
local ui = require("vim-arcade.ui")
local game = require("vim-arcade.game")

local M = {}

local mark_ns = vim.api.nvim_create_namespace("vim-arcade-diff")

function M.prepare(s)
  local buf = ui.make_buffer(s.level.start, true)
  vim.bo[buf].buftype = "nofile"
  M.indent_settings(buf)
  local cursor = s.level.cursor and game.resolve(s.level.start, s.level.cursor) or { 1, 0 }
  return { buf = buf, goal = s.level.target, cursor = cursor, numbers = true, title = "YOUR TEXT" }
end

--- Fixed indent settings so > and >> give the same result for everyone.
function M.indent_settings(buf)
  vim.bo[buf].expandtab = true
  vim.bo[buf].shiftwidth = 4
  vim.bo[buf].tabstop = 4
end

local function same(a, b)
  if #a ~= #b then
    return false
  end
  for i = 1, #a do
    if a[i] ~= b[i] then
      return false
    end
  end
  return true
end

--- Colour line numbers: green when the line matches the goal, red when not.
function M.mark_lines(s, lines)
  vim.api.nvim_buf_clear_namespace(s.buf, mark_ns, 0, -1)
  for i = 1, #lines do
    vim.api.nvim_buf_set_extmark(s.buf, mark_ns, i - 1, 0, {
      number_hl_group = lines[i] == s.level.target[i] and "VimArcadeOk" or "VimArcadeBad",
    })
  end
end

function M.status(s)
  local lines = vim.api.nvim_buf_get_lines(s.buf, 0, -1, false)
  local ok = 0
  for i = 1, #s.level.target do
    if lines[i] == s.level.target[i] then
      ok = ok + 1
    end
  end
  return ("LINES OK %d/%d"):format(ok, #s.level.target)
end

function M.attach(s)
  if s.level.setup then
    vim.api.nvim_win_call(s.win, function()
      s.level.setup(s.buf)
    end)
    vim.bo[s.buf].modified = false
  end

  s.check = function()
    if s.done or not vim.api.nvim_buf_is_valid(s.buf) then
      return
    end
    local lines = vim.api.nvim_buf_get_lines(s.buf, 0, -1, false)
    M.mark_lines(s, lines)
    game.refresh(s)
    if same(lines, s.level.target) and vim.fn.mode() == "n" then
      game.finish(s, true)
    end
  end

  local later = function()
    vim.schedule(s.check)
  end
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, { group = s.group, buffer = s.buf, callback = later })
  vim.api.nvim_create_autocmd("ModeChanged", { group = s.group, pattern = "*:n", callback = later })
  M.mark_lines(s, vim.api.nvim_buf_get_lines(s.buf, 0, -1, false))
end

return M
