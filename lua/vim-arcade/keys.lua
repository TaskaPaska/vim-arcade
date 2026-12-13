-- Helpers for key sequences written in Vim notation, like "dw" or "ihi<Esc>".
local M = {}

--- Split a key string into single keys: "ihi<Esc>" -> { "i", "h", "i", "<Esc>" }
function M.split(s)
  local out, i = {}, 1
  while i <= #s do
    local special = s:match("^<[%w%-]+>", i)
    if special then
      out[#out + 1] = special
      i = i + #special
    else
      out[#out + 1] = s:sub(i, i)
      i = i + 1
    end
  end
  return out
end

function M.count(s)
  return #M.split(s)
end

--- Total keys in a solution (a list of command chunks).
function M.solution_count(solution)
  local n = 0
  for _, chunk in ipairs(solution) do
    n = n + M.count(chunk)
  end
  return n
end

--- Expand "8l 2j" into single-key chunks { "l", "l", ..., "j", "j" }.
--- (Maze solutions without counts are written like this.)
function M.steps(spec)
  local out = {}
  for n, key in spec:gmatch("(%d*)(%a)") do
    for _ = 1, tonumber(n) or 1 do
      out[#out + 1] = key
    end
  end
  return out
end

--- Readable form of a solution for the results screen: a list of steps.
--- Typed spaces show as ␣, and runs of the same step are shortened:
--- l l l l -> "l (x4)".
function M.show(solution)
  local parts, i = {}, 1
  while i <= #solution do
    local j = i
    while solution[j + 1] == solution[i] do
      j = j + 1
    end
    local step = solution[i]:gsub(" ", "␣")
    parts[#parts + 1] = j > i and ("%s (x%d)"):format(step, j - i + 1) or step
    i = j + 1
  end
  return parts
end

return M
