-- The decorated backdrop behind every arcade screen:
--   * a pixel-art frame (cross-stitch style corners, drawn with ▀ ▄ █ so each
--     character cell holds two square pixels)
--   * stars made of 0s and 1s in the empty space beside the game
--   * faint braille "dust" sprinkled around the outside
-- Turn it off with:  vim.g.vim_arcade_decor = false
local M = {}

-- Top-left corner, as {row, col} pixels. A small flower...
local FLOWER = {
  { 0, 0 }, { 0, 4 },
  { 1, 1 }, { 1, 2 }, { 1, 3 },
  { 2, 1 }, { 2, 3 },
  { 3, 1 }, { 3, 2 }, { 3, 3 },
  { 4, 0 }, { 4, 4 },
}
-- ...and an arm running right: a C-scroll, two waves, and a hook at the end.
-- The arm running down is the same shape, mirrored along the diagonal.
local ARM = {
  { 2, 6 }, { 3, 6 }, { 1, 7 }, { 4, 7 }, { 1, 8 }, { 4, 8 },
  { 1, 9 }, { 1, 10 }, { 2, 11 }, { 3, 12 }, { 3, 13 }, { 2, 14 },
  { 1, 15 }, { 1, 16 }, { 2, 17 }, { 3, 18 }, { 3, 19 }, { 2, 20 },
  { 1, 21 }, { 1, 22 }, { 1, 23 }, { 1, 24 }, { 2, 25 }, { 3, 25 },
  { 4, 24 }, { 4, 23 },
}
local ARM_LEN = 27 -- where the plain edge line takes over
local BEAD_GAP = 8 -- a little bead on the edge line every N pixels

local CORNER = {}
for _, p in ipairs(FLOWER) do
  CORNER[#CORNER + 1] = p
end
for _, p in ipairs(ARM) do
  CORNER[#CORNER + 1] = p
  CORNER[#CORNER + 1] = { p[2], p[1] } -- mirrored: the arm going down
end

-- Stable pseudo-random number in [0, 1) for a cell, so the dust doesn't jump
-- around when you move between screens.
local function noise(x, y, salt)
  local h = (x * 92821 + y * 68917 + (salt or 0) * 31337) % 1000003
  h = (h * h + 7919) % 1000003
  h = (h * 48271) % 1000003
  return h / 1000003
end

-- Is (x, y) inside a 5-point star of outer radius r? y is in "pixel" units
-- (a character is about twice as tall as wide, so callers double it).
local function in_star(x, y, r)
  local verts = {}
  for k = 0, 9 do
    local a = -math.pi / 2 + k * math.pi / 5
    local rad = (k % 2 == 0) and r or r * 0.42
    verts[#verts + 1] = { rad * math.cos(a), rad * math.sin(a) }
  end
  local inside, j = false, #verts
  for i = 1, #verts do
    local xi, yi, xj, yj = verts[i][1], verts[i][2], verts[j][1], verts[j][2]
    if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then
      inside = not inside
    end
    j = i
  end
  return inside
end

local BINARY = { "0", "1", "0", "1", "0", "1", "!", "1", "0", "0", ")" }

--- Draw the backdrop for a screen of `width` x `height` characters, with the
--- arcade's windows inside `box` = { top, left, bottom, right } (inclusive).
--- Returns lines, and highlight runs { row, byte_start, byte_end, group }.
function M.render(width, height, box)
  local cells = {} -- cells[row][col] = { ch, group }   (0-based)
  for r = 0, height - 1 do
    cells[r] = {}
  end
  local function put(r, c, ch, group)
    if r >= 0 and r < height and c >= 0 and c < width then
      cells[r][c] = { ch, group }
    end
  end

  -- The frame sits a few cells outside the windows.
  local top, left = box[1] - 3, box[2] - 6
  local bottom, right = box[3] + 3, box[4] + 6

  -- 1. Frame pixels. Pixel rows are twice the character rows.
  local px = {}
  local function pixel(x, y)
    px[y] = px[y] or {}
    px[y][x] = true
  end
  local py0, py1 = top * 2, bottom * 2 + 1
  local midx, midy = (left + right) / 2, (py0 + py1) / 2
  for _, p in ipairs(CORNER) do
    local r, c = p[1], p[2]
    -- each corner only draws in its own quarter, so small frames don't tangle
    if left + c <= midx and py0 + r <= midy then pixel(left + c, py0 + r) end
    if right - c > midx and py0 + r <= midy then pixel(right - c, py0 + r) end
    if left + c <= midx and py1 - r > midy then pixel(left + c, py1 - r) end
    if right - c > midx and py1 - r > midy then pixel(right - c, py1 - r) end
  end
  -- Edge lines with beads between the corners.
  for x = left + ARM_LEN, right - ARM_LEN do
    pixel(x, py0 + 1)
    pixel(x, py1 - 1)
    if (x - left - ARM_LEN) % BEAD_GAP == BEAD_GAP / 2 then
      pixel(x, py0); pixel(x, py0 + 2)
      pixel(x, py1); pixel(x, py1 - 2)
    end
  end
  for y = py0 + ARM_LEN, py1 - ARM_LEN do
    pixel(left + 1, y)
    pixel(right - 1, y)
    if (y - py0 - ARM_LEN) % BEAD_GAP == BEAD_GAP / 2 then
      pixel(left, y); pixel(left + 2, y)
      pixel(right, y); pixel(right - 2, y)
    end
  end
  for r = top, bottom do
    for c = left, right do
      local up = px[r * 2] and px[r * 2][c]
      local down = px[r * 2 + 1] and px[r * 2 + 1][c]
      if up or down then
        put(r, c, (up and down) and "█" or (up and "▀" or "▄"), "VimArcadeFrame")
      end
    end
  end

  local function outside_frame(r, c)
    return r < top or r > bottom or c < left or c > right
  end

  -- 2. Binary stars in the side bands, if they're wide enough.
  local function star(cx, cy, radius, salt)
    for r = cy - radius, cy + radius do
      for c = cx - radius * 2, cx + radius * 2 do
        local x, y = (c - cx) / 2, (r - cy) -- characters are tall: squash x
        if in_star(x, y, radius) and outside_frame(r, c) and noise(c, r, salt) > 0.12 then
          local ch = BINARY[math.floor(noise(r, c, salt + 1) * #BINARY) + 1]
          put(r, c, ch, "VimArcadeStar")
        end
      end
    end
  end
  for side, band in ipairs({ { 0, left - 2 }, { right + 2, width - 1 } }) do
    local band_w = band[2] - band[1] + 1
    local radius = math.min(10, math.floor((band_w - 2) / 4), math.floor((height - 2) / 4))
    if radius >= 3 then
      local cx = math.floor((band[1] + band[2]) / 2)
      -- a big star, and a smaller one tucked below it
      star(cx, math.floor(height * 0.32), radius, side * 10)
      local small = math.max(2, math.floor(radius * 0.55))
      star(cx + (side == 1 and small or -small), math.floor(height * 0.32) + radius + small, small, side * 10 + 5)
    end
  end

  -- 3. Braille dust.
  for r = 0, height - 1 do
    for c = 0, width - 1 do
      if not cells[r][c] and outside_frame(r, c) and noise(c, r, 3) < 0.035 then
        local dots = 2 ^ math.floor(noise(c, r, 4) * 8)
        if noise(c, r, 5) < 0.3 then
          dots = dots + 2 ^ math.floor(noise(c, r, 6) * 8)
        end
        put(r, c, vim.fn.nr2char(0x2800 + math.min(255, dots)), "VimArcadeDust")
      end
    end
  end

  -- 4. Cells -> text lines + highlight runs (byte offsets).
  local lines, hls = {}, {}
  for r = 0, height - 1 do
    local parts, byte, run_start, run_group = {}, 0, 0, nil
    for c = 0, width - 1 do
      local cell = cells[r][c]
      local ch, group = cell and cell[1] or " ", cell and cell[2] or nil
      if group ~= run_group then
        if run_group then
          hls[#hls + 1] = { r, run_start, byte, run_group }
        end
        run_start, run_group = byte, group
      end
      parts[#parts + 1] = ch
      byte = byte + #ch
    end
    if run_group then
      hls[#hls + 1] = { r, run_start, byte, run_group }
    end
    lines[r + 1] = table.concat(parts)
  end
  return lines, hls
end

return M
