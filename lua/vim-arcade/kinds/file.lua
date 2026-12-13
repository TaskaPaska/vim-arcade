-- File levels: a real file on disk. Fix it to match the GOAL, save with :w,
-- then quit with :q (or both at once with :wq). Quitting without a correct
-- save fails the level.
local ui = require("vim-arcade.ui")
local game = require("vim-arcade.game")
local edit = require("vim-arcade.kinds.edit")

local M = {}

function M.prepare(s)
  s.path = vim.fn.tempname() .. "-" .. (s.level.filename or "notes.txt")
  vim.fn.writefile(s.level.start, s.path)
  local buf = vim.fn.bufadd(s.path)
  vim.fn.bufload(buf)
  vim.bo[buf].buflisted = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  edit.indent_settings(buf)
  s.saved_ok = false
  local cursor = s.level.cursor and game.resolve(s.level.start, s.level.cursor) or { 1, 0 }
  return { buf = buf, goal = s.level.target, cursor = cursor, numbers = true, title = s.level.filename or "notes.txt" }
end

local function file_matches(s)
  local ok, lines = pcall(vim.fn.readfile, s.path)
  return ok and vim.deep_equal(lines, s.level.target)
end

function M.status(s)
  if not vim.api.nvim_buf_is_valid(s.buf) then
    return ""
  end
  local text = edit.status(s)
  if vim.bo[s.buf].modified then
    return text .. "  [unsaved]"
  end
  return text .. (s.saved_ok and "  [saved, now :q]" or "  [saved]")
end

function M.attach(s)
  if s.level.setup then
    -- leaves unsaved changes in the buffer (the file on disk stays as it was)
    vim.api.nvim_win_call(s.win, function()
      s.level.setup(s.buf)
    end)
  end
  local later = function()
    vim.schedule(function()
      if not s.done and vim.api.nvim_buf_is_valid(s.buf) then
        edit.mark_lines(s, vim.api.nvim_buf_get_lines(s.buf, 0, -1, false))
        game.refresh(s)
      end
    end)
  end
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, { group = s.group, buffer = s.buf, callback = later })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = s.group,
    buffer = s.buf,
    callback = function()
      s.saved_ok = file_matches(s)
      if not s.saved_ok then
        game.flash(s, "Saved, but the file doesn't match the GOAL yet.")
      end
      later()
    end,
  })
  edit.mark_lines(s, vim.api.nvim_buf_get_lines(s.buf, 0, -1, false))
  s.check = function() end
end

function M.on_close(s)
  local ok = file_matches(s)
  pcall(vim.fn.delete, s.path)
  if ok then
    game.finish(s, true)
  elseif s.saved_ok then
    game.finish(s, false, "The saved file was right, but then it changed. Odd!")
  else
    game.finish(s, false, "You quit without saving a correct file. (:q! throws changes away.)")
  end
end

return M
