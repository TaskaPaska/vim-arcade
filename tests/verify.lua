-- Headless verifier: plays every level's par solution and checks that it
-- clears the level in exactly par keys. Also opens every menu screen.
--
-- Run from the project folder:
--   nvim --headless --clean --cmd "set rtp+=." -l tests/verify.lua
-- Optional: only some levels, e.g.  ... -l tests/verify.lua 3-2 4-1

vim.g.vim_arcade_no_save = true -- don't touch your real progress file
vim.o.columns, vim.o.lines = 100, 40
vim.o.report, vim.o.showmode = 9999, false -- keep the output quiet
vim.opt.shortmess:append("sS")

local worlds = require("vim-arcade.worlds")
local game = require("vim-arcade.game")
local menu = require("vim-arcade.menu")
require("vim-arcade").start("cheatsheet") -- also sets up highlights

local only = {}
for _, id in ipairs(arg or {}) do
  only[id] = true
end

local passed, failed = 0, 0
local function report(ok, id, msg)
  if ok then
    passed = passed + 1
    print(("  ok    %-5s %s"):format(id, msg))
  else
    failed = failed + 1
    print(("  FAIL  %-5s %s"):format(id, msg))
  end
end

print("Levels:")
for _, level in ipairs(worlds.all()) do
  if next(only) == nil or only[level.id] then
    local ok, err = pcall(function()
      local s = game.start(level.id)
      for i, chunk in ipairs(level.solution) do
        if s.done then
          error(("finished early, before step %d (%s)"):format(i, chunk))
        end
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(chunk, true, false, true), "xt", false)
        if not s.done and s.check then
          s.check()
        end
      end
      vim.wait(200, function()
        return s.done and s.result ~= nil
      end)
      if not s.result then
        local lines = vim.api.nvim_buf_is_valid(s.buf) and vim.api.nvim_buf_get_lines(s.buf, 0, -1, false) or {}
        error("not cleared. Buffer now:\n      " .. table.concat(lines, "\n      "))
      end
      if not s.result.success then
        error("failed: " .. tostring(s.result.reason))
      end
      if s.result.keys ~= s.par then
        error(("cleared in %d keys but par is %d"):format(s.result.keys, s.par))
      end
      vim.wait(50) -- let the results screen open
    end)
    report(ok, level.id, ok and ("%s (par %d)"):format(level.name, require("vim-arcade.keys").solution_count(level.solution)) or tostring(err))
  end
end

print("Screens:")
local screens = {
  title = menu.title,
  worlds = function()
    menu.worlds()
  end,
}
for _, world in ipairs(worlds.list) do
  screens["world " .. world.n] = function()
    menu.levels(world)
  end
end
screens.cheatsheet = menu.cheatsheet
for name, fn in pairs(screens) do
  local ok, err = pcall(fn)
  report(ok, "", ok and name or (name .. ": " .. tostring(err)))
end
require("vim-arcade.ui").close_all()

print(("\n%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
