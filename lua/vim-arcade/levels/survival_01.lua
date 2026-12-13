-- STAGE 1-1 : WALK THE HJKL
-- Teaches: h (left), j (down), k (up), l (right).
--
-- The real Neovim cursor is the player. Walk it through the maze to the `*`.
-- Every time the cursor moves we check the move: one step onto open floor is
-- allowed, while walls, arrow keys and big jumps are undone with a hint.
local ui = require("vim-arcade.ui")

local M = {}

M.name = "STAGE 1-1 : WALK THE HJKL"

-- # = wall, S = start, * = goal. Keep every row the same length and ASCII-only.
M.maze = {
  "###############################",
  "#S        #         #        *#",
  "######### # ####### # #########",
  "#         # #     # #         #",
  "# ######### # ### # ######### #",
  "#           #   #             #",
  "###############################",
}

local HEADER = {
  "  h = left    j = down    k = up    l = right",
  "  Reach the * to clear the stage.   q = quit",
  "",
}

local ROW0 = #HEADER -- buffer rows above the maze
local COL0 = 2 -- columns of padding left of the maze

-- ---------------------------------------------------------------------------
-- Maze helpers (r, c are 1-based maze coordinates)

local function cell(r, c)
  local line = M.maze[r]
  if not line or c < 1 or c > #line then
    return "#" -- anything outside the maze counts as wall
  end
  return line:sub(c, c)
end

local function find(ch)
  for r, line in ipairs(M.maze) do
    local c = line:find(ch, 1, true)
    if c then
      return r, c
    end
  end
end

-- Shortest path length from S to *, used as the "par" score.
local function par()
  local sr, sc = find("S")
  local gr, gc = find("*")
  local seen = { [sr .. ":" .. sc] = true }
  local queue, head = { { sr, sc, 0 } }, 1
  while queue[head] do
    local r, c, d = unpack(queue[head])
    head = head + 1
    if r == gr and c == gc then
      return d
    end
    for _, step in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nr, nc = r + step[1], c + step[2]
      local key = nr .. ":" .. nc
      if cell(nr, nc) ~= "#" and not seen[key] then
        seen[key] = true
        queue[#queue + 1] = { nr, nc, d + 1 }
      end
    end
  end
end

-- Buffer cursor ({row 1-based, col 0-based}) <-> maze coordinates.
local function to_maze(pos)
  return pos[1] - ROW0, pos[2] - COL0 + 1
end
local function to_cursor(r, c)
  return { r + ROW0, c - 1 + COL0 }
end

-- ---------------------------------------------------------------------------

function M.start()
  local pad = string.rep(" ", COL0)
  local lines = vim.deepcopy(HEADER)
  for _, row in ipairs(M.maze) do
    lines[#lines + 1] = pad .. (row:gsub("S", " "))
  end
  local width = math.max(#M.maze[1] + COL0 * 2, 50)

  local buf = ui.make_buffer(lines)
  local win = ui.open(buf, { width = width, height = #lines, title = M.name })

  local state = {
    moves = 0,
    par = par(),
    won = false,
    msg = nil,
    msg_id = 0,
  }

  -- Colour walls and the goal.
  for r, row in ipairs(M.maze) do
    for c = 1, #row do
      local ch = row:sub(c, c)
      local group = (ch == "#" and "VimArcadeWall") or (ch == "*" and "VimArcadeGoal") or nil
      if group then
        local pos = to_cursor(r, c)
        vim.api.nvim_buf_set_extmark(buf, ui.ns, pos[1] - 1, pos[2], {
          end_col = pos[2] + 1,
          hl_group = group,
        })
      end
    end
  end
  for i = 1, #HEADER do
    ui.hl_line(buf, i - 1, "VimArcadeAccent")
  end

  local function refresh_footer()
    local text = state.msg
      or (state.won and string.format("CLEAR! %d moves (par %d)  [r] retry  [Enter] menu", state.moves, state.par))
      or string.format("MOVES %d   PAR %d", state.moves, state.par)
    ui.set_footer(win, text)
  end

  -- Show a hint in the footer for a moment, then go back to the score.
  local function flash(msg)
    state.msg = msg
    state.msg_id = state.msg_id + 1
    local id = state.msg_id
    refresh_footer()
    vim.defer_fn(function()
      if state.msg_id == id and vim.api.nvim_win_is_valid(win) then
        state.msg = nil
        refresh_footer()
      end
    end, 1500)
  end

  -- Draw an "@" on top of the cursor so the player is easy to see.
  local player_mark = nil
  local function draw_player(pos)
    player_mark = vim.api.nvim_buf_set_extmark(buf, ui.ns, pos[1] - 1, pos[2], {
      id = player_mark,
      virt_text = { { "@", "VimArcadePlayer" } },
      virt_text_pos = "overlay",
    })
  end

  local function win_stage()
    state.won = true
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, 2, false, {
      "  *** STAGE CLEAR! ***",
      state.moves <= state.par and "  PERFECT RUN! You found the shortest path." or "  Try again to beat par?",
    })
    vim.bo[buf].modifiable = false
    ui.hl_line(buf, 0, "VimArcadeGoal", 200)
    refresh_footer()
  end

  local sr, sc = find("S")
  local last = to_cursor(sr, sc)
  vim.api.nvim_win_set_cursor(win, last)
  draw_player(last)
  refresh_footer()

  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      local pos = vim.api.nvim_win_get_cursor(win)
      if pos[1] == last[1] and pos[2] == last[2] then
        return
      end
      if state.won then
        vim.api.nvim_win_set_cursor(win, last)
        return
      end

      local r, c = to_maze(pos)
      local lr, lc = to_maze(last)
      local distance = math.abs(r - lr) + math.abs(c - lc)

      if distance ~= 1 then
        vim.api.nvim_win_set_cursor(win, last)
        flash("Only single steps with h j k l in this stage!")
      elseif cell(r, c) == "#" then
        vim.api.nvim_win_set_cursor(win, last)
        flash("BONK! That's a wall.")
      else
        last = pos
        state.moves = state.moves + 1
        draw_player(pos)
        if cell(r, c) == "*" then
          win_stage()
        else
          refresh_footer()
        end
      end
    end,
  })

  -- Arrow keys work in vim, but this stage is about learning hjkl.
  local arrows = { ["<Left>"] = "h", ["<Down>"] = "j", ["<Up>"] = "k", ["<Right>"] = "l" }
  for arrow, key in pairs(arrows) do
    ui.map(buf, arrow, function()
      flash("No arrows! Try  " .. key .. "  instead.")
    end)
  end
  for _, key in ipairs({ "i", "a", "o", "I", "A", "O" }) do
    ui.map(buf, key, function()
      flash("No typing here. Just move with h j k l!")
    end)
  end

  ui.map(buf, "q", ui.close)
  ui.map(buf, "r", M.start)
  ui.map(buf, "<CR>", function()
    if state.won then
      require("vim-arcade.title").show()
    end
  end)
end

return M
