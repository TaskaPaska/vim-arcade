# Vim from zero → retro vim game

You don't need to know vim to **build** this game. Claude Code writes the Lua.
You only need enough vim to **open and play** it. Then the game teaches you the rest.

---

## 1. Install Neovim (Ubuntu)

```bash
sudo snap install nvim --classic   # apt's version is often too old
nvim --version                     # want 0.10 or newer
```

---

## 2. Survival kit (first 10 minutes)

Vim has **modes**. That's the whole trick.

| Mode | How you get there | What keys do |
|---|---|---|
| Normal | `Esc` | keys are **commands** (move, delete…) |
| Insert | `i` | keys **type text**, like a normal editor |
| Command | `:` (from Normal) | type a command at the bottom, press `Enter` |

**If you're lost, press `Esc` twice.** You're back in Normal mode.

The only commands you need on day 1:

| Key | Does |
|---|---|
| `i` | start typing |
| `Esc` | stop typing |
| `:w` | save |
| `:q` | quit |
| `:wq` | save + quit |
| `:q!` | quit **without** saving (escape hatch) |
| `h j k l` | ← ↓ ↑ → (arrow keys also work, that's fine at first) |
| `u` | undo |
| `Ctrl-r` | redo |

Try it now:

```bash
nvim test.txt
```
`i` → type "hello" → `Esc` → `:wq` → `Enter`. Done, you've used vim.

---

## 3. Built-in tutorial (do this before anything else)

```bash
nvim +Tutor
```

- About 30 min, interactive, you edit the lesson itself
- Do it **3 days in a row**, it's meant to be repeated
- Don't try to memorize, just follow along

---

## 4. What to learn, in order

This list is also the **level plan for the game**. Each stage = one world.

1. **Survival**: `i`, `Esc`, `:w`, `:q`, `h j k l`, `u`
2. **Words & lines**: `w`, `b`, `e`, `0`, `$`, `gg`, `G`
3. **Deleting**: `x`, `dd`, `dw`, `D`, `p` (paste)
4. **Inserting smarter**: `a`, `A`, `I`, `o`, `O`
5. **Counts**: `5j`, `3dd`, `2w`
6. **Changing**: `cw`, `cc`, `C`, `r`, `.` (repeat last change)
7. **Jumping in a line**: `f`, `t`, `;`
8. **Text objects** (the magic part): `ciw`, `ci"`, `da(`, `yi{`
9. **Search**: `/word`, `n`, `N`, `*`
10. **Visual mode**: `v`, `V`, `Ctrl-v`

Rule: only move to the next stage when the current one feels boring.

---

## 5. Daily habit (5 min a day)

- Make Neovim your git editor so you use it daily without trying:
  ```bash
  git config --global core.editor nvim
  ```
- Write small notes / TODOs in `nvim`
- Optional: map Caps Lock → Esc (`gnome-tweaks` → Keyboard → Additional Layout Options)

---

## 6. Start the project

Once you're through stage 1 + the Tutor once:

```bash
mkdir vim-arcade && cd vim-arcade
git init
claude
```

First prompt to Claude Code:

> I'm building a retro-style Neovim plugin in Lua that teaches vim through levels.
> I'm a vim beginner. Set up the plugin skeleton, a `:VimArcade` command that opens
> a floating window with an ASCII title screen, and one level from "stage 1: survival"
> in section 4 of README.md. Explain how to load the plugin locally.

Then build it stage by stage. **Play each level you add**, that's how you learn.

Later (once the basics work): add the level-designer agent, the headless
verifier, and the adaptive "find my weak spots" loop.

---

## 7. Playing Vim Arcade

Start Neovim with the plugin loaded (from this folder):

```bash
nvim --cmd "set rtp+=."
```

Or load it every time: put this line in `~/.config/nvim/init.lua`:

```lua
vim.opt.rtp:prepend(vim.fn.expand("~/PycharmProjects/vim-arcade"))
```

Then:

| Command | Does |
|---|---|
| `:VimArcade` | title screen (Continue picks up where you left off) |
| `:VimArcade 3-2` | jump straight to a level |
| `:VimArcade cheatsheet` | every key the game teaches, plus what to learn next |
| `:VimArcade reset` | forget all progress |

Inside a level: `:q` leaves, `F5` restarts. Every key you press is counted.
Clear a level for ✓, match **par** (the fewest keys) for ★. After each level
you see the par solution, so you learn the efficient way.

**11 worlds, 44 levels**: the 10 stages from section 4, plus a final
**Power Tools** world (`:%s`, `J`, `gU`, `%`, macros) and a graduation exam
on a real file.

### Checking every level still works

```bash
nvim --headless --clean --cmd "set rtp+=." -l tests/verify.lua
```

This plays every level's par solution, checks that it wins in exactly par
keys, and opens every menu. Add level ids (`... verify.lua 3-2 4-1`) to test only those.
