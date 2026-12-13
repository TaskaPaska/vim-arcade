-- Neovim runs every file in a plugin's `plugin/` folder at startup.
-- Keep this file tiny: it only registers the command. The real code lives in
-- lua/vim-arcade/ and is loaded the first time you run :VimArcade.

if vim.g.loaded_vim_arcade then
  return
end
vim.g.loaded_vim_arcade = true

vim.api.nvim_create_user_command("VimArcade", function(opts)
  require("vim-arcade").start(opts.args)
end, {
  nargs = "?",
  desc = "Open Vim Arcade (optionally: a level like 2-1, cheatsheet, reset)",
  complete = function()
    local out = { "cheatsheet", "reset" }
    for _, world in ipairs(require("vim-arcade.worlds").list) do
      for _, level in ipairs(world.levels) do
        out[#out + 1] = level.id
      end
    end
    return out
  end,
})
