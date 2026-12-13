-- Neovim runs every file in a plugin's `plugin/` folder at startup.
-- Keep this file tiny: it only registers the command. The real code lives in
-- lua/vim-arcade/ and is loaded the first time you run :VimArcade.

if vim.g.loaded_vim_arcade then
  return
end
vim.g.loaded_vim_arcade = true

vim.api.nvim_create_user_command("VimArcade", function()
  require("vim-arcade").start()
end, { desc = "Open the Vim Arcade title screen" })
