-- Runs one level: lays out the windows, counts your keys, blocks keys the
-- level forbids, and hands the actual rules to a "kind" module
-- (kinds/maze.lua, kinds/hunt.lua, kinds/edit.lua, kinds/file.lua).
local ui = require("vim-arcade.ui")
local keys = require("vim-arcade.keys")
local worlds = require("vim-arcade.worlds")
local progress = require("vim-arcade.progress")

local M = {}

local key_ns = vim.api.nvim_create_namespace("vim-arcade-keys")

--- The running session (the test runner peeks at this).
M.current = nil

--- Turn a position spec into a {row, col} cursor (row 1-based, col 0-based).
--- spec: { line, "needle", nth = 1, off = 0, e = false }  or  { line, col = 1 }
function M.resolve(lines, spec)
  local row = spec[1]
  if spec.col then
    return { row, spec.col - 1 }
  end
  local text = lines[row] or ""
  local start, finish = 0, 0
  for _ = 1, spec.nth or 1 do
    start, finish = text:find(spec[2], finish + 1, true)
    if not start then
      error(("vim-arcade: %q not found on line %d"):format(spec[2], row))
    end
  end
  local col = (spec.e and finish or start) - 1 + (spec.off or 0)
  return { row, col }
end

-- The text in the top panel, plus a highlight group for each line.
local function info_lines(level)
  local out, groups = {}, {}
  local function add(line, group)
    out[#out + 1] = line
    groups[#out] = group
  end
  for _, line in ipairs(type(level.goal) == "table" and level.goal or { level.goal }) do
    add(" " .. line, "Normal")
  end
  if level.keys and #level.keys > 0 then
    add("")
    for _, k in ipairs(level.keys) do
      add((" %-10s %s"):format(k[1], k[2]), "VimArcadeAccent")
    end
  end
  if level.forbid and #level.forbid > 0 then
    add("")
    add(" Blocked here: " .. table.concat(level.forbid, " "), "VimArcadeBad")
  end
  return out, groups
end

local function wrapped_height(lines, width)
  local h = 0
  for _, line in ipairs(lines) do
    h = h + math.max(1, math.ceil(vim.fn.strdisplaywidth(line) / width))
  end
  return h
end

function M.start(id)
  local level, world = worlds.find(id)
  if M.current then
    M.current.done = true
  end
  ui.close_all()
  vim.on_key(nil, key_ns)

  local kind = require("vim-arcade.kinds." .. level.kind)
  local s = {
    level = level,
    world = world,
    kind = kind,
    keys = 0,
    par = keys.solution_count(level.solution),
    done = false,
    msg = nil,
    msg_id = 0,
  }
  M.current = s
  s.group = vim.api.nvim_create_augroup("vim-arcade-level", { clear = true })

  -- 1. The kind builds the play buffer (and maybe a goal).
  local spec = kind.prepare(s)
  s.buf = spec.buf
  local play_lines = vim.api.nvim_buf_get_lines(s.buf, 0, -1, false)
  local info, info_hl = info_lines(level)
  local goal = spec.goal

  -- 2. Layout: info on top, play in the middle, goal at the bottom.
  local gutter = spec.numbers and 5 or 0
  local width = math.max(
    62,
    ui.max_width(play_lines) + gutter + 2,
    goal and ui.max_width(goal) + gutter + 2 or 0
  )
  width = math.min(width, vim.o.columns - 4)
  local hi = wrapped_height(info, width)
  local hp = math.max(#play_lines, 3)
  local hg = goal and #goal or 0
  local function total()
    return hi + 2 + hp + 2 + (goal and hg + 2 or 0)
  end
  -- Small screen? Shrink the play area first, then the goal, then the info
  -- (the windows scroll, so nothing is lost).
  local room = vim.o.lines - 2 -- keep the command line visible
  hp = math.max(3, hp - math.max(0, total() - room))
  hg = goal and math.max(2, hg - math.max(0, total() - room)) or 0
  hi = math.max(2, hi - math.max(0, total() - room))
  total = total()
  local row = math.max(0, math.floor((vim.o.lines - total) / 2) - 1)
  local col = math.max(0, math.floor((vim.o.columns - width - 2) / 2))

  local info_buf = ui.make_buffer(info)
  local info_win = ui.open(info_buf, {
    row = row, col = col, width = width, height = hi,
    title = ("%s  %s"):format(level.id, level.name),
    border = "rounded", focus = false,
  })
  vim.wo[info_win].wrap = true
  vim.wo[info_win].linebreak = true
  for i, group in pairs(info_hl) do
    ui.hl_line(info_buf, i - 1, group)
  end
  row = row + hi + 2

  s.win = ui.open(s.buf, {
    row = row, col = col, width = width, height = hp,
    title = spec.title or "PLAY",
  })
  vim.wo[s.win].number = spec.numbers or false
  vim.wo[s.win].relativenumber = spec.numbers or false
  vim.wo[s.win].scrolloff = 2
  row = row + hp + 2

  if goal then
    s.goal_buf = ui.make_buffer(goal)
    s.goal_win = ui.open(s.goal_buf, {
      row = row, col = col, width = width, height = hg,
      title = "GOAL", border = "rounded", focus = false,
    })
    vim.wo[s.goal_win].number = spec.numbers or false
    for i = 1, #goal do
      ui.hl_line(s.goal_buf, i - 1, "VimArcadeGoal")
    end
  end

  ui.decorate()
  vim.api.nvim_set_current_win(s.win)
  vim.api.nvim_win_set_cursor(s.win, spec.cursor or { 1, 0 })

  -- 3. Count every key you type while the level is running.
  vim.on_key(function(_, typed)
    if s.done or not typed or typed == "" then
      return
    end
    if vim.api.nvim_get_current_buf() ~= s.buf then
      return
    end
    s.keys = s.keys + 1
    vim.schedule(function()
      M.refresh(s)
    end)
  end, key_ns)

  -- 4. Blocked keys show a hint instead of doing anything.
  for _, k in ipairs(level.forbid or {}) do
    ui.map(s.buf, k, function()
      M.flash(s, ("%s is blocked here. %s"):format(k, level.forbid_hint or "Use the new keys!"))
    end)
  end
  local arrows = { ["<Left>"] = "h", ["<Down>"] = "j", ["<Up>"] = "k", ["<Right>"] = "l" }
  for arrow, key in pairs(arrows) do
    ui.map(s.buf, arrow, function()
      M.flash(s, ("No arrow keys! In Normal mode use %s (Esc first if typing)."):format(key))
    end, { "n", "i", "x" })
  end
  ui.map(s.buf, "<F5>", function()
    vim.schedule(function()
      vim.cmd.stopinsert()
      M.start(level.id)
    end)
  end, { "n", "i" })

  -- 5. Leaving with :q goes back to the level list (the file kind decides itself).
  vim.api.nvim_create_autocmd("WinClosed", {
    group = s.group,
    pattern = tostring(s.win),
    once = true,
    callback = function()
      if s.done then
        -- :q while looking at a cleared level = go on to the results
        if s.show_results and not ui.closing then
          s.show_results()
        end
        return
      end
      if ui.closing then -- another arcade screen replaced this level
        s.done = true
        vim.on_key(nil, key_ns)
        if s.path then
          pcall(vim.fn.delete, s.path)
        end
        return
      end
      if kind.on_close then
        kind.on_close(s)
      else
        s.done = true
        vim.on_key(nil, key_ns)
        vim.schedule(function()
          require("vim-arcade.menu").levels(world)
        end)
      end
    end,
  })

  kind.attach(s)
  M.refresh(s)
  return s
end

function M.refresh(s)
  if s.done then
    return
  end
  local status = s.msg
  if not status then
    status = ("KEYS %d  PAR %d"):format(s.keys, s.par)
    if s.kind.status then
      status = status .. "  " .. s.kind.status(s)
    end
    status = status .. "   :q quit  F5 restart"
  end
  ui.set_footer(s.win, status)
end

--- Show a hint in the footer for a moment.
function M.flash(s, msg)
  s.msg = msg
  s.msg_id = s.msg_id + 1
  local id = s.msg_id
  M.refresh(s)
  vim.defer_fn(function()
    if s.msg_id == id then
      s.msg = nil
      M.refresh(s)
    end
  end, 2500)
end

--- End the level. success = cleared; reason = why it failed.
--- A cleared level stays on screen (read-only) until you press Enter, so you
--- can look at what you did. Then the results screen opens.
function M.finish(s, success, reason)
  if s.done then
    return
  end
  s.done = true
  vim.on_key(nil, key_ns)
  local new_best = success and progress.record(s.level.id, s.keys)
  s.result = { success = success, keys = s.keys, reason = reason }

  s.show_results = function()
    if s.shown then
      return
    end
    s.shown = true
    vim.schedule(function()
      if vim.fn.mode() ~= "n" then
        vim.cmd.stopinsert()
      end
      require("vim-arcade.menu").results(s, new_best)
    end)
  end

  if not success or not vim.api.nvim_win_is_valid(s.win) then
    s.show_results() -- failed, or the window is gone (file levels end with :wq)
    return
  end

  vim.schedule(function()
    if not vim.api.nvim_win_is_valid(s.win) then
      return s.show_results()
    end
    if vim.fn.mode() ~= "n" then
      vim.cmd.stopinsert()
    end
    vim.bo[s.buf].modifiable = false -- look, don't touch
    local star = s.keys <= s.par and "  ★" or ""
    vim.api.nvim_win_set_config(s.win, {
      title = { { " STAGE CLEAR!" .. star .. " ", "VimArcadeGoal" } },
      title_pos = "center",
      footer = { { (" %d keys (par %d)   Enter: continue   F5: retry "):format(s.keys, s.par), "VimArcadeOk" } },
      footer_pos = "center",
    })
    ui.map(s.buf, "<CR>", s.show_results)
  end)
end

return M
