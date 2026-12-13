-- The ASCII title screen.
local ui = require("vim-arcade.ui")

local M = {}

local WIDTH = 64

local LOGO = {
  [[__     _____ __  __      _    ____   ____    _    ____  _____ ]],
  [[\ \   / /_ _|  \/  |    / \  |  _ \ / ___|  / \  |  _ \| ____|]],
  [[ \ \ / / | || |\/| |   / _ \ | |_) | |     / _ \ | | | |  _|  ]],
  [[  \ V /  | || |  | |  / ___ \|  _ <| |___ / ___ \| |_| | |___ ]],
  [[   \_/  |___|_|  |_| /_/   \_\_| \_\\____/_/   \_\____/|_____|]],
}

local MENU = {
  "",
  "~ INSERT COIN ~",
  "",
  "[1]  STAGE 1-1 : WALK THE HJKL   ",
  "",
  "[q]  QUIT                        ",
  "",
  "",
  "Press 1 or Enter to play",
}

function M.show()
  local lines = { "" }
  vim.list_extend(lines, ui.center_lines(LOGO, WIDTH))
  vim.list_extend(lines, ui.center_lines(MENU, WIDTH))

  local buf = ui.make_buffer(lines)
  local win = ui.open(buf, {
    width = WIDTH,
    height = #lines + 1,
    title = "VIM ARCADE",
    footer = "(c) 2026  -  1 PLAYER",
  })

  -- Colour the logo and the menu.
  for i = 1, #LOGO do
    ui.hl_line(buf, i, "VimArcadeTitle")
  end
  local menu_start = 1 + #LOGO
  for i, text in ipairs(MENU) do
    local group = text:find("INSERT COIN") and "VimArcadeGoal"
      or text:find("^%[") and "VimArcadeAccent"
      or "VimArcadeDim"
    ui.hl_line(buf, menu_start + i - 1, group)
  end

  -- Park the cursor on the last line so it doesn't sit in the logo.
  vim.api.nvim_win_set_cursor(win, { #lines, 0 })

  local play = function()
    require("vim-arcade.levels.survival_01").start()
  end
  ui.map(buf, "1", play)
  ui.map(buf, "<CR>", play)
  ui.map(buf, "q", ui.close)
end

return M
