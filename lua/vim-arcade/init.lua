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
  hl("VimArcadeDim", { fg = "#7a7a9a" })
  hl("VimArcadeWall", { fg = "#5a5aff" })
  hl("VimArcadeGoal", { fg = "#ffd23f", bold = true })
  hl("VimArcadePlayer", { fg = "#000000", bg = "#39ff14", bold = true })
end

function M.start()
  setup_highlights()
  require("vim-arcade.title").show()
end

return M
