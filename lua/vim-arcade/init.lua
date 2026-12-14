-- Entry point: require("vim-arcade")
local M = {}

local highlights_ready = false

-- Colours. `default = true` means a user's colourscheme can override them.
local function setup_highlights()
  if highlights_ready then
    return
  end
  highlights_ready = true
  local hl = function(name, opts)
    opts.default = true
    vim.api.nvim_set_hl(0, name, opts)
  end
  hl("VimArcadeTitle", { fg = "#ff4fd8", bold = true })
  hl("VimArcadeAccent", { fg = "#38e8ff", bold = true })
  hl("VimArcadeDim", { fg = "#8a8aaa" })
  hl("VimArcadeWall", { fg = "#5a5aff" })
  hl("VimArcadeGoal", { fg = "#ffd23f", bold = true })
  hl("VimArcadeOk", { fg = "#39ff14", bold = true })
  hl("VimArcadeBad", { fg = "#ff5050", bold = true })
  hl("VimArcadePlayer", { fg = "#000000", bg = "#39ff14", bold = true })
  hl("VimArcadeTarget", { fg = "#000000", bg = "#ffd23f", bold = true })
  hl("VimArcadeSelect", { fg = "#000000", bg = "#38e8ff", bold = true })
  hl("VimArcadeFrame", { fg = "#ff4fd8" })
  hl("VimArcadeStar", { fg = "#4a90b8" })
  hl("VimArcadeDust", { fg = "#5a5a80" })
  hl("VimArcadeBackdrop", { link = "Normal" })
end

--- :VimArcade            -> title screen
--- :VimArcade 3-2        -> jump straight to a level
--- :VimArcade cheatsheet -> the cheat sheet
--- :VimArcade reset      -> forget all progress
function M.start(arg)
  setup_highlights()
  arg = vim.trim(arg or "")
  if arg == "" then
    require("vim-arcade.menu").title()
  elseif arg == "cheatsheet" then
    require("vim-arcade.menu").cheatsheet()
  elseif arg == "reset" then
    require("vim-arcade.progress").reset()
    vim.notify("Vim Arcade: progress reset")
  elseif require("vim-arcade.worlds").find(arg, true) then
    require("vim-arcade.game").start(arg)
  else
    vim.notify("Vim Arcade: no level called " .. arg, vim.log.levels.ERROR)
  end
end

return M
