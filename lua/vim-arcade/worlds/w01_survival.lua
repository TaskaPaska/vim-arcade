local steps = require("vim-arcade.keys").steps

-- Make several changes that `u` undoes one at a time.
local function vandalize(cmds)
  return function()
    for _, cmd in ipairs(cmds) do
      vim.cmd("let &undolevels = &undolevels") -- start a new undo step
      vim.cmd("normal! " .. cmd)
    end
  end
end

return {
  name = "SURVIVAL",
  cheats = {
    { "h j k l", "left, down, up, right" },
    { "i", "insert: start typing before the cursor" },
    { "Esc", "stop typing, back to Normal mode" },
    { "u", "undo" },
    { "Ctrl-r", "redo" },
    { ":w", "save (write)" },
    { ":q", "quit" },
    { ":wq", "save and quit" },
    { ":q!", "quit WITHOUT saving (escape hatch)" },
  },
  levels = {
    {
      name = "Walk the HJKL",
      kind = "maze",
      goal = "Walk the cursor (@) to the * using only h j k l.",
      keys = { { "h", "left" }, { "j", "down (j hangs down like an arrow)" }, { "k", "up" }, { "l", "right" } },
      maze = {
        "###############################",
        "#S        #         #        *#",
        "######### # ####### # #########",
        "#         # #     # #         #",
        "# ######### # ### # ######### #",
        "#           #   #             #",
        "###############################",
      },
      solution = steps("8l 2j 8h 2j 10l 4k 8l 4j 10l 2k 8h 2k 8l"),
      tip = "Keep your right hand on h j k l. Reaching for the arrow keys is what makes vim feel slow.",
    },
    {
      name = "Type It",
      kind = "edit",
      goal = {
        "Add the missing words so YOUR TEXT matches the GOAL.",
        "Move with h j k l, press i, type, then press Esc.",
        "Line numbers turn green when a line is right.",
      },
      keys = { { "i", "insert: type before the cursor" }, { "Esc", "stop typing (back to Normal mode)" } },
      start = { "Vim is editor.", "I can type in it." },
      target = { "Vim is a text editor.", "I can type fast in it." },
      cursor = { 1, "editor" },
      solution = { "ia text <Esc>", "j", "hh", "ifast <Esc>" },
      tip = "When in doubt, press Esc. Normal mode is home base: you visit Insert mode to type, then come back.",
    },
    {
      name = "Oops!",
      kind = "edit",
      goal = {
        "A gremlin wrecked the poem with three edits!",
        "Press u to undo them one at a time until it's whole again.",
      },
      keys = { { "u", "undo the last change" }, { "Ctrl-r", "redo (if you undo too far)" } },
      forbid = { "i", "a", "o", "I", "A", "O" },
      forbid_hint = "Don't retype it: undo with u!",
      start = { "Roses are red,", "violets are blue,", "vim is sweet,", "and so are you." },
      target = { "Roses are red,", "violets are blue,", "vim is sweet,", "and so are you." },
      setup = vandalize({ "ggdd", "G$x", "ggdw" }),
      solution = { "u", "u", "u" },
      tip = "Undo is your safety net. Try anything: u takes it back.",
    },
    {
      name = "Save the List",
      kind = "file",
      filename = "shopping.txt",
      goal = {
        "This is a REAL file. Fix the typo, then save and quit.",
        "Save with :w then quit with :q (or both at once: :wq).",
        "Commands starting with : appear at the bottom. Press Enter to run them.",
      },
      keys = { { ":w", "save (write the file)" }, { ":q", "quit (close the window)" }, { ":wq", "save and quit" } },
      start = { "Shopping list", "- eggs", "- milk", "- bred" },
      target = { "Shopping list", "- eggs", "- milk", "- bread" },
      cursor = { 4, "d" },
      solution = { "ia<Esc>", ":wq<CR>" },
      tip = "Try :q with unsaved changes some time: vim refuses (E37) and tells you to add !",
    },
    {
      name = "Escape Hatch",
      kind = "file",
      filename = "important.txt",
      goal = {
        "A cat walked on the keyboard and messed up this file. It's NOT saved yet.",
        "Quit WITHOUT saving so the file on disk stays safe.",
        "(Plain :q will refuse because of the unsaved changes. Try it!)",
      },
      keys = { { ":q!", "quit and throw away unsaved changes" } },
      start = { "Important notes", "Do not lose these." },
      target = { "Important notes", "Do not lose these." },
      setup = function(buf)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "asdfjkl;asdfjkl;", "mrrrrow" })
      end,
      solution = { ":q!<CR>" },
      tip = ":q! is the panic button. Stuck in vim? Esc Esc :q! Enter always gets you out.",
    },
  },
}
