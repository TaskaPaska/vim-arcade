local function rep(key, n)
  local out = {}
  for i = 1, n do
    out[i] = key
  end
  return out
end

local function concat(...)
  local out = {}
  for _, list in ipairs({ ... }) do
    vim.list_extend(out, type(list) == "table" and list or { list })
  end
  return out
end

-- 40 lines for the gg / G level.
local long_text = {}
for i = 1, 40 do
  long_text[i] = ("line %02d %s"):format(i, (i == 1 and "top of the file") or (i == 40 and "the very bottom") or ("." .. ("-"):rep(i % 7 + 3)))
end

return {
  name = "WORDS & LINES",
  cheats = {
    { "w", "next word (start)" },
    { "b", "back a word (start)" },
    { "e", "end of word" },
    { "0", "start of line" },
    { "$", "end of line" },
    { "^", "first non-blank character of the line" },
    { "gg", "first line of the file" },
    { "G", "last line of the file" },
  },
  levels = {
    {
      name = "Word Hopper",
      kind = "hunt",
      goal = "Land on each glowing target. h and l are blocked: hop word by word with w.",
      keys = { { "w", "jump to the start of the next word" } },
      forbid = { "h", "l" },
      forbid_hint = "Hop with w!",
      text = {
        "the quick brown fox jumps over the lazy dog",
        "vim moves fast when you hop word by word",
        "practice makes perfect",
      },
      targets = { { 1, "brown" }, { 1, "jumps" }, { 1, "lazy" }, { 2, "vim" }, { 2, "fast" }, { 2, "word" }, { 3, "perfect" } },
      solution = rep("w", 20),
      tip = "w also wraps to the next line. W (capital) hops over punctuation too, treating foo.bar(x) as one word.",
    },
    {
      name = "Back and Ends",
      kind = "hunt",
      goal = "Some targets sit at word ENDS (use e), some are behind you (use b).",
      keys = { { "e", "jump to the end of the word" }, { "b", "jump back to the start of a word" } },
      forbid = { "h", "l", "w" },
      forbid_hint = "Use e and b!",
      text = {
        "every word has a start and an end",
        "e jumps to the end of a word",
        "b jumps back to the start",
      },
      targets = {
        { 1, "word", e = true },
        { 1, "has", e = true },
        { 1, "word" },
        { 1, "end", e = true },
        { 2, "jumps", e = true },
        { 1, "an" , nth = 2 },
      },
      solution = concat(rep("e", 3), rep("b", 2), rep("e", 7), rep("e", 2), rep("b", 4)),
      tip = "w b e are the bread and butter of moving in vim. Use them all the time.",
    },
    {
      name = "Edge Runner",
      kind = "hunt",
      goal = "Targets sit at the very start or very end of lines. Use 0 and $ (j/k to change line).",
      keys = { { "0", "jump to the start of the line (zero)" }, { "$", "jump to the end of the line" } },
      forbid = { "h", "l", "w", "b", "e" },
      forbid_hint = "Use 0 and $!",
      text = {
        "start here and run to the end",
        "now back to the start of the line",
        "zero takes you home",
        "dollar takes you to the end",
        "almost done",
      },
      targets = {
        { 1, "end", e = true },
        { 2, col = 1 },
        { 3, "home", e = true },
        { 4, col = 1 },
        { 5, "done", e = true },
      },
      solution = { "$", "j", "0", "j", "$", "j", "0", "j", "$" },
      tip = "^ goes to the first non-blank character, which beats 0 on indented code.",
    },
    {
      name = "Top and Bottom",
      kind = "hunt",
      goal = "A 40-line file. j and k are blocked: fly with gg (top) and G (bottom).",
      keys = { { "gg", "go to the first line" }, { "G", "go to the last line" } },
      forbid = { "j", "k", "h", "l" },
      forbid_hint = "Use gg, G, 0 and $!",
      text = long_text,
      targets = {
        { 40, col = 1 },
        { 1, col = 1 },
        { 40, "bottom", e = true },
        { 1, "file", e = true },
      },
      solution = { "G", "gg", "G", "$", "gg" },
      tip = "Did you notice? After $, gg kept you at the END of the line: vim remembers your column. Type a number before G to jump to a line: 25G.",
    },
  },
}
