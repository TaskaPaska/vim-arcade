-- All worlds, in order. Each world file returns:
--   { name = "...", cheats = { {key, meaning}, ... }, levels = { level, ... } }
-- Levels get their id ("3-2") from their position.
--
-- A level has: name, kind ("maze" | "hunt" | "edit" | "file"), goal (text),
-- keys (new keys to show), forbid (blocked keys), solution (par, as a list of
-- key chunks), tip (shown after), plus kind-specific fields (see kinds/*.lua).
local M = {}

local files = {
  "w01_survival",
  "w02_words",
  "w03_deleting",
  "w04_inserting",
  "w05_counts",
  "w06_changing",
  "w07_jumping",
  "w08_objects",
  "w09_search",
  "w10_visual",
  "w11_power",
}

M.list = {}
for n, file in ipairs(files) do
  local world = require("vim-arcade.worlds." .. file)
  world.n = n
  for i, level in ipairs(world.levels) do
    level.id = n .. "-" .. i
  end
  M.list[n] = world
end

-- Shown at the end of the cheat sheet: things to learn next, in a real editor.
M.beyond = {
  { "Ctrl-d Ctrl-u", "scroll half a page down / up" },
  { "zz", "put the cursor line in the middle of the screen" },
  { "42G  or  :42", "jump to line 42" },
  { "Ctrl-o Ctrl-i", "jump back / forward to where you were" },
  { ":e file.txt", "open a file" },
  { ":sp  :vs", "split the window across / side by side" },
  { "Ctrl-w w", "move to the next window" },
  { ":ls  :b 2", "list open files (buffers), switch to one" },
  { ":noh", "turn off search highlighting" },
  { "ma  'a", "set mark a, jump back to it" },
  { ":help w", "the manual for any key or command" },
  { "vimtutor", "nvim +Tutor  (do it again, it sticks better now)" },
}

--- Find a level by id. Returns level, world.
function M.find(id, quiet)
  for _, world in ipairs(M.list) do
    for _, level in ipairs(world.levels) do
      if level.id == id then
        return level, world
      end
    end
  end
  if not quiet then
    error("vim-arcade: no level " .. tostring(id))
  end
end

--- Every level in play order.
function M.all()
  local out = {}
  for _, world in ipairs(M.list) do
    vim.list_extend(out, world.levels)
  end
  return out
end

--- The level after `id`, or nil at the very end.
function M.next(id)
  local all = M.all()
  for i, level in ipairs(all) do
    if level.id == id then
      return all[i + 1]
    end
  end
end

--- The first level you haven't cleared yet.
function M.first_uncleared()
  local progress = require("vim-arcade.progress")
  for _, level in ipairs(M.all()) do
    if not progress.best(level.id) then
      return level
    end
  end
end

return M
