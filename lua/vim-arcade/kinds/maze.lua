-- Maze levels: the real cursor is the player. Walk it to the `*`.
-- level.maze: rows of text, # = wall, S = start, * = goal (ASCII only).
-- level.dash: if true, long straight moves (like 5j) are allowed as long as
--             they don't pass through a wall. Otherwise only single steps.
local ui = require("vim-arcade.ui")
local game = require("vim-arcade.game")

local M = {}

local function find(maze, ch)
  for r, line in ipairs(maze) do
    local c = line:find(ch, 1, true)
    if c then
      return r, c - 1
    end
  end
end

function M.prepare(s)
  local maze = s.level.maze
  local lines = {}
  for i, row in ipairs(maze) do
    lines[i] = (row:gsub("S", " "))
  end
  local buf = ui.make_buffer(lines)
  for r, row in ipairs(maze) do
    for c = 1, #row do
      local ch = row:sub(c, c)
      if ch == "#" then
        ui.hl_char(buf, r - 1, c - 1, "VimArcadeWall")
      elseif ch == "*" then
        ui.hl_char(buf, r - 1, c - 1, "VimArcadeGoal")
      end
    end
  end
  local sr, sc = find(maze, "S")
  return { buf = buf, cursor = { sr, sc }, title = "MAZE", numbers = s.level.dash }
end

function M.attach(s)
  local maze = s.level.maze
  local function wall(r, c) -- r 1-based, c 0-based
    local line = maze[r]
    return not line or c < 0 or c >= #line or line:sub(c + 1, c + 1) == "#"
  end

  local last = vim.api.nvim_win_get_cursor(s.win)
  local mark
  local function draw(pos)
    mark = vim.api.nvim_buf_set_extmark(s.buf, ui.ns, pos[1] - 1, pos[2], {
      id = mark,
      virt_text = { { "@", "VimArcadePlayer" } },
      virt_text_pos = "overlay",
      priority = 300,
    })
  end
  draw(last)

  local function path_clear(from, to)
    local dr = to[1] > from[1] and 1 or (to[1] < from[1] and -1 or 0)
    local dc = to[2] > from[2] and 1 or (to[2] < from[2] and -1 or 0)
    local r, c = from[1], from[2]
    while r ~= to[1] or c ~= to[2] do
      r, c = r + dr, c + dc
      if wall(r, c) then
        return false
      end
    end
    return true
  end

  s.check = function()
    if s.done or not vim.api.nvim_win_is_valid(s.win) then
      return
    end
    local pos = vim.api.nvim_win_get_cursor(s.win)
    if pos[1] == last[1] and pos[2] == last[2] then
      return
    end
    local straight = pos[1] == last[1] or pos[2] == last[2]
    local dist = math.abs(pos[1] - last[1]) + math.abs(pos[2] - last[2])
    if not straight or (dist > 1 and not s.level.dash) then
      vim.api.nvim_win_set_cursor(s.win, last)
      game.flash(s, s.level.dash and "Straight lines only: h j k l with counts!" or "Only single steps with h j k l here!")
    elseif not path_clear(last, pos) then
      vim.api.nvim_win_set_cursor(s.win, last)
      game.flash(s, "BONK! That's a wall.")
    else
      last = pos
      draw(pos)
      if maze[pos[1]]:sub(pos[2] + 1, pos[2] + 1) == "*" then
        game.finish(s, true)
      end
    end
  end

  vim.api.nvim_create_autocmd("CursorMoved", { group = s.group, buffer = s.buf, callback = s.check })
  for _, k in ipairs({ "i", "a", "o", "I", "A", "O" }) do
    vim.keymap.set("n", k, function()
      game.flash(s, "No typing in a maze. Just move!")
    end, { buffer = s.buf, nowait = true })
  end
end

return M
