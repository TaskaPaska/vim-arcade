-- Saves which levels you cleared and your best key count, between sessions.
-- Stored as JSON in ~/.local/share/nvim/vim-arcade.json
local M = {}

local path = vim.fn.stdpath("data") .. "/vim-arcade.json"
local data = nil

local function load()
  if data then
    return data
  end
  data = { best = {} }
  local ok, lines = pcall(vim.fn.readfile, path)
  if ok and #lines > 0 then
    local ok2, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
    if ok2 and type(decoded) == "table" and type(decoded.best) == "table" then
      data = decoded
    end
  end
  return data
end

local function save()
  if vim.g.vim_arcade_no_save then
    return -- used by the test runner
  end
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  pcall(vim.fn.writefile, { vim.json.encode(data) }, path)
end

--- Best key count for a level, or nil if never cleared.
function M.best(id)
  return load().best[id]
end

--- Record a clear. Returns true if it's a new best.
function M.record(id, keys)
  local d = load()
  local old = d.best[id]
  if not old or keys < old then
    d.best[id] = keys
    save()
    return true
  end
  return false
end

function M.reset()
  data = { best = {} }
  save()
end

return M
