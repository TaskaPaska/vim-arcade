# Vim Arcade

A retro arcade game that teaches you vim, inside Neovim.
11 worlds, 44 levels, from `h j k l` to macros.

![Vim Arcade: the title screen, a maze level and a word-changing level](assets/demo.gif)

- **Every key counts.** Clear a level for ✓, match **par** (the fewest keys) for ★
- **You see the par solution after each level**, so you learn the efficient way
- **Some keys are blocked**, so you can't cheat with old habits
- **Real files too:** you practice `:w`, `:q` and `:q!` on an actual file
- Progress is saved, and there are no dependencies

## Install

You need Neovim 0.10 or newer.

**[lazy.nvim](https://github.com/folke/lazy.nvim)**

```lua
{ "TaskaPaska/vim-arcade", cmd = "VimArcade" }
```

**Built-in `vim.pack`** (Neovim 0.12+)

```lua
vim.pack.add({ "https://github.com/TaskaPaska/vim-arcade" })
```

**Just try it, no config**

```bash
git clone https://github.com/TaskaPaska/vim-arcade
cd vim-arcade
nvim --cmd "set rtp+=." +VimArcade
```

Never used vim before? Read [New to vim? Start here](docs/learn-vim.md) first, it takes 10 minutes.

## Play

| Command | Does |
|---|---|
| `:VimArcade` | title screen (Continue picks up where you left off) |
| `:VimArcade 3-2` | jump straight to a level |
| `:VimArcade cheatsheet` | every key the game teaches, plus what to learn next |
| `:VimArcade reset` | forget all progress |

Inside a level: `:q` leaves, `F5` restarts.

## Worlds

| # | World | You learn |
|---|---|---|
| 1 | Survival | `h j k l` `i` `Esc` `u` `:w` `:q` |
| 2 | Words & lines | `w` `b` `e` `0` `$` `gg` `G` |
| 3 | Deleting | `x` `dd` `dw` `D` `p` |
| 4 | Inserting smarter | `a` `A` `I` `o` `O` |
| 5 | Counts | `5j` `3dd` `2w` |
| 6 | Changing | `cw` `cc` `C` `r` `.` |
| 7 | Jumping in a line | `f` `t` `;` |
| 8 | Text objects | `ciw` `ci"` `da(` `yi{` |
| 9 | Search | `/word` `n` `N` `*` |
| 10 | Visual mode | `v` `V` `Ctrl-v` |
| 11 | Power tools | `:%s` `J` `gU` `%` macros, and a final exam |

## Options

The decorated background can be turned off:

```lua
vim.g.vim_arcade_decor = false
```

Colors are `VimArcade*` highlight groups, so your colorscheme can override them.

## Development

```bash
nvim --headless --clean --cmd "set rtp+=." -l tests/verify.lua
```

This plays every level's par solution, checks that it wins in exactly par
keys, and opens every menu. Add level ids (`... verify.lua 3-2 4-1`) to test only those.

Levels live in `lua/vim-arcade/worlds/`, one file per world. Ideas and bug reports are welcome!

## License

[MIT](LICENSE)
