# New to vim? Start here

Just enough vim to open the game. The game teaches you the rest.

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

This is also the order of the worlds in the game. World 11 mixes in some power tools
and a final exam.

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

Ready? [Install Vim Arcade](../README.md#install) and run `:VimArcade`.
