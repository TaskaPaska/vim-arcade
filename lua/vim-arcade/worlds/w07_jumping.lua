local word_moves = { "h", "l", "w", "b", "e", "W", "B", "E" }

return {
  name = "JUMPING IN A LINE",
  cheats = {
    { "f{char}", "jump forward ONTO the next {char}" },
    { "F{char}", "jump backward onto {char}" },
    { "t{char}", "jump forward 'til: stop just BEFORE {char}" },
    { "T{char}", "jump backward 'til {char}" },
    { ";", "repeat the last f/t/F/T" },
    { ",", "repeat it in the other direction" },
  },
  levels = {
    {
      name = "Finder",
      kind = "hunt",
      goal = "Jump straight to characters: f' lands on the next ', F= on the previous =.",
      keys = { { "f{char}", "find forward" }, { "F{char}", "find backward" } },
      forbid = word_moves,
      forbid_hint = "Use f and F!",
      text = { "config = { name = 'arcade', level = 7, lives = [3, 2, 1] }" },
      targets = { { 1, "'" }, { 1, "7" }, { 1, "[" }, { 1, "}" }, { 1, "=", nth = 4 } },
      solution = { "f'", "f7", "f[", "f}", "F=" },
      tip = "f is the fastest way across a line. Look at where you want to go and pick an uncommon character there.",
    },
    {
      name = "Till Then",
      kind = "edit",
      goal = {
        "Line 1: delete everything after the ; (f; then l then D).",
        "Line 2: replace the text in the brackets with new. ct) changes up to, not including, the ).",
      },
      keys = { { "t{char}", "move until just before {char}" }, { "ct)", "change until )" }, { "dt,", "delete until ," } },
      start = { "keep this part; remove this part", "change(this argument)" },
      target = { "keep this part;", "change(new)" },
      solution = { "f;", "l", "D", "j", "F(", "l", "ct)new<Esc>" },
      tip = "dt and ct are everyday commands: dt) deletes up to the bracket, ct\" rewrites up to the quote.",
    },
    {
      name = "Repeat Hunt",
      kind = "hunt",
      goal = "Find the first comma with f, then repeat with ; (forward) and , (backward).",
      keys = { { ";", "repeat the last f/t" }, { ",", "repeat it backwards" } },
      forbid = word_moves,
      forbid_hint = "Use f then ; and ,!",
      text = { "a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p" },
      targets = { { 1, ",", nth = 1 }, { 1, ",", nth = 2 }, { 1, ",", nth = 4 }, { 1, ",", nth = 7 }, { 1, ",", nth = 5 } },
      solution = { "f,", ";", ";", ";", ";", ";", ";", ",", "," },
      tip = "; works after t too, so you can step through a line one target at a time.",
    },
  },
}
