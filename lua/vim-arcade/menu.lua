-- Title screen, world/level select, results screen and cheat sheet.
local ui = require("vim-arcade.ui")
local keys = require("vim-arcade.keys")
local worlds = require("vim-arcade.worlds")
local progress = require("vim-arcade.progress")

local M = {}

local WIDTH = 66

local LOGO = {
  [[__     _____ __  __      _    ____   ____    _    ____  _____ ]],
  [[\ \   / /_ _|  \/  |    / \  |  _ \ / ___|  / \  |  _ \| ____|]],
  [[ \ \ / / | || |\/| |   / _ \ | |_) | |     / _ \ | | | |  _|  ]],
  [[  \ V /  | || |  | |  / ___ \|  _ <| |___ / ___ \| |_| | |___ ]],
  [[   \_/  |___|_|  |_| /_/   \_\_| \_\\____/_/   \_\____/|_____|]],
}

local function play(id)
  return function()
    require("vim-arcade.game").start(id)
  end
end

local function star(level)
  local best = progress.best(level.id)
  if not best then
    return "  "
  end
  return best <= keys.solution_count(level.solution) and "★ " or "✓ "
end

local function world_stats(world)
  local cleared, stars = 0, 0
  for _, level in ipairs(world.levels) do
    local best = progress.best(level.id)
    if best then
      cleared = cleared + 1
      if best <= keys.solution_count(level.solution) then
        stars = stars + 1
      end
    end
  end
  return cleared, stars
end

function M.title()
  local header = { "" }
  vim.list_extend(header, ui.center_lines(LOGO, WIDTH))
  vim.list_extend(header, ui.center_lines({ "", "~ INSERT COIN ~", "" }, WIDTH))
  local hl = {}
  for i = 2, #LOGO + 1 do
    hl[i] = "VimArcadeTitle"
  end
  hl[#header - 1] = "VimArcadeGoal"

  local next_level = worlds.first_uncleared()
  local items = {}
  if next_level then
    items[#items + 1] = { label = ("CONTINUE      %s  %s"):format(next_level.id, next_level.name), action = play(next_level.id), hl = "VimArcadeAccent" }
  else
    items[#items + 1] = { label = "ALL CLEAR! You know enough vim to use it every day.", hl = "VimArcadeGoal" }
  end
  items[#items + 1] = { label = "LEVEL SELECT", action = M.worlds }
  items[#items + 1] = { label = "CHEAT SHEET", action = M.cheatsheet }
  items[#items + 1] = { label = "QUIT", action = ui.close_all }

  ui.menu({
    title = "VIM ARCADE",
    width = WIDTH,
    header = header,
    header_hl = hl,
    items = items,
    footer = "j/k move   Enter select   q quit",
  })
end

function M.worlds(cursor)
  local items = {}
  for i, world in ipairs(worlds.list) do
    local cleared, stars = world_stats(world)
    items[i] = {
      label = ("%-2d %-24s %d/%d cleared  ★ %d"):format(i, world.name, cleared, #world.levels, stars),
      action = function()
        M.levels(world)
      end,
      hl = cleared == #world.levels and "VimArcadeOk" or nil,
    }
  end
  ui.menu({
    title = "SELECT WORLD",
    width = WIDTH,
    header = { "", "  Clear a level to get ✓. Match par (fewest keys) for ★.", "" },
    header_hl = { [2] = "VimArcadeDim" },
    items = items,
    cursor = cursor,
    on_back = M.title,
  })
end

function M.levels(world, cursor)
  local items = {}
  local first_open = nil
  for i, level in ipairs(world.levels) do
    local best = progress.best(level.id)
    if not best and not first_open then
      first_open = i
    end
    items[i] = {
      label = ("%s%-5s %-30s %s"):format(
        star(level),
        level.id,
        level.name,
        best and ("best %d / par %d"):format(best, keys.solution_count(level.solution)) or ""
      ),
      action = play(level.id),
    }
  end
  local keys_line = {}
  for _, k in ipairs(world.cheats) do
    keys_line[#keys_line + 1] = k[1]
  end
  ui.menu({
    title = ("WORLD %d: %s"):format(world.n, world.name),
    width = WIDTH,
    header = { "", "  Keys: " .. table.concat(keys_line, "  "), "" },
    header_hl = { [2] = "VimArcadeAccent" },
    items = items,
    cursor = cursor or first_open or 1,
    on_back = function()
      M.worlds(world.n)
    end,
  })
end

-- Wrap words (or steps) into lines of at most `width` columns.
local function wrap(words, width, indent, sep)
  sep = sep or " "
  local out, line = {}, indent
  for _, word in ipairs(words) do
    if vim.fn.strdisplaywidth(line .. sep .. word) > width and line ~= indent then
      out[#out + 1] = line
      line = indent
    end
    line = line .. (line == indent and "" or sep) .. word
  end
  out[#out + 1] = line
  return out
end

local function words(text)
  local out = {}
  for word in text:gmatch("%S+") do
    out[#out + 1] = word
  end
  return out
end

function M.results(s, new_best)
  local level, r = s.level, s.result
  local par = keys.solution_count(level.solution)
  local header, hl = { "" }, {}
  if r.success then
    header[#header + 1] = "  *** STAGE CLEAR! ***"
    hl[#header] = "VimArcadeGoal"
    header[#header + 1] = ""
    header[#header + 1] = ("  Your keys: %d     Par: %d     Best: %d"):format(r.keys, par, progress.best(level.id))
    header[#header + 1] = r.keys <= par and "  ★ PAR! That's the efficient way." or "  Cleared! Match par to earn a ★."
    hl[#header] = r.keys <= par and "VimArcadeOk" or "VimArcadeDim"
    if new_best and r.keys > par then
      header[#header + 1] = "  (new personal best)"
    end
  else
    header[#header + 1] = "  XXX  GAME OVER  XXX"
    hl[#header] = "VimArcadeBad"
    header[#header + 1] = ""
    vim.list_extend(header, wrap(words(r.reason or "Try again!"), WIDTH - 4, "  "))
  end
  header[#header + 1] = ""
  header[#header + 1] = "  Par solution (␣ = a typed space):"
  hl[#header] = "VimArcadeDim"
  for _, line in ipairs(wrap(keys.show(level.solution), WIDTH - 6, "    ", "   ")) do
    header[#header + 1] = line
    hl[#header] = "VimArcadeAccent"
  end
  if level.tip then
    header[#header + 1] = ""
    for _, line in ipairs(wrap(words("Tip: " .. level.tip), WIDTH - 4, "  ")) do
      header[#header + 1] = line
      hl[#header] = "VimArcadeDim"
    end
  end
  header[#header + 1] = ""

  local items = {}
  local next_level = worlds.next(level.id)
  if r.success and next_level then
    items[#items + 1] = { label = ("NEXT LEVEL    %s  %s"):format(next_level.id, next_level.name), action = play(next_level.id), hl = "VimArcadeAccent" }
  elseif r.success then
    items[#items + 1] = { label = "YOU BEAT THE ARCADE! Back to title", action = M.title, hl = "VimArcadeGoal" }
  end
  items[#items + 1] = { label = "RETRY", action = play(level.id) }
  items[#items + 1] = { label = "LEVEL SELECT", action = function()
    M.levels(s.world)
  end }

  ui.menu({
    title = ("%s  %s"):format(level.id, level.name),
    width = WIDTH,
    header = header,
    header_hl = hl,
    items = items,
    on_back = function()
      M.levels(s.world)
    end,
  })
end

function M.cheatsheet()
  ui.close_all()
  local lines, hl = { "" }, {}
  for _, world in ipairs(worlds.list) do
    lines[#lines + 1] = ("  WORLD %d: %s"):format(world.n, world.name)
    hl[#lines] = "VimArcadeTitle"
    for _, k in ipairs(world.cheats) do
      lines[#lines + 1] = ("    %-14s %s"):format(k[1], k[2])
    end
    lines[#lines + 1] = ""
  end
  lines[#lines + 1] = "  BEYOND THE ARCADE"
  hl[#lines] = "VimArcadeTitle"
  for _, k in ipairs(worlds.beyond) do
    lines[#lines + 1] = ("    %-14s %s"):format(k[1], k[2])
  end
  lines[#lines + 1] = ""

  local buf = ui.make_buffer(lines)
  for row, group in pairs(hl) do
    ui.hl_line(buf, row - 1, group)
  end
  local win = ui.open_centered(buf, {
    width = WIDTH,
    height = #lines,
    title = "CHEAT SHEET",
    footer = "j/k scroll   Ctrl-d/Ctrl-u page   q back",
  })
  vim.wo[win].cursorline = true
  vim.wo[win].winhighlight = "CursorLine:VimArcadeSelect"
  ui.decorate()
  ui.map(buf, "q", function()
    vim.schedule(M.title)
  end)
end

return M
