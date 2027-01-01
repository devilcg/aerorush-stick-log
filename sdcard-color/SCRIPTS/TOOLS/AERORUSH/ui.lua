-- AERORUSH Stick Log: drawing helpers for the tool and the widget.
local U = {}
local raw = lcd
local rgb = raw.RGB
local lcd = raw          -- replaced by U.scale() on screens wider than 480

-- The tool is laid out on a 480 wide page. Larger screens (800x480) get the same
-- page enlarged; the returned table has the lcd calls the tool uses.
function U.scale(z)
  if z ~= 1 then
    local function f(v) return math.floor(v * z + 0.5) end
    lcd = {
      clear = raw.clear,
      drawText = function(x, y, s, a) raw.drawText(f(x), f(y), s, a) end,
      drawFilledRectangle = function(x, y, w, h, a) raw.drawFilledRectangle(f(x), f(y), f(x+w) - f(x), f(y+h) - f(y), a) end,
      drawRectangle = function(x, y, w, h, a, t) raw.drawRectangle(f(x), f(y), f(x+w) - f(x), f(y+h) - f(y), a, t) end,
      drawLine = function(a, b, c, d, p, k) raw.drawLine(f(a), f(b), f(c), f(d), p, k) end,
      drawFilledCircle = function(x, y, r, a) raw.drawFilledCircle(f(x), f(y), f(r), a) end,
    }
  end
  return lcd
end

local C = { bg=rgb(16,18,24), panel=rgb(28,32,42), line=rgb(62,70,88), txt=rgb(240,242,246),
            dim=rgb(142,152,172), org=rgb(255,122,26), left=rgb(255,176,64), right=rgb(84,200,255),
            red=rgb(240,64,64), ok=rgb(80,210,130) }
U.C = C

-- Which raw stick sits on which axis, per stick mode: left x, left y, right x, right y
local AX = { {"r","e","a","t"}, {"r","t","a","e"}, {"a","e","r","t"}, {"a","t","r","e"} }
local NM = { r="RUD", e="ELE", t="THR", a="AIL" }

function U.map(mode, r, e, t, a)
  local m, v = AX[mode] or AX[2], { r=r, e=e, t=t, a=a }
  return v[m[1]], v[m[2]], v[m[3]], v[m[4]]
end

function U.names(mode)
  local m = AX[mode] or AX[2]
  return NM[m[1]].." / "..NM[m[2]], NM[m[3]].." / "..NM[m[4]]
end

function U.time(cs)
  local s = math.floor(cs / 100)
  return string.format("%d:%02d", s // 60, s % 60)
end

-- Trail: a thick tail that gets thinner and fades out behind the stick.
-- It is made of overlapping dots. The radio cannot draw a translucent circle, so each
-- dot gets a color already mixed with the panel. Age counts in time, not in frames:
-- the tail is equally long on a slow and on a fast screen, and a resting stick has none.
local LIFE, STEPS = 45, 12          -- centiseconds, shades
local shade = {}
for _, c in ipairs({ { C.left, 255, 176, 64 }, { C.right, 84, 200, 255 } }) do
  local t = {}
  for i = 0, STEPS do
    local k = (i / STEPS) ^ 1.3 * 0.85
    local function mix(from, to) return math.floor(from + (to - from) * k + 0.5) end
    t[i] = rgb(mix(28, c[2]), mix(32, c[3]), mix(42, c[4]))
  end
  shade[c[1]] = t
end

-- tr: list of { lx, ly, rx, ry, time }, oldest first
function U.push(tr, a, b, c, d)
  local now = getTime()
  tr[#tr+1] = { a, b, c, d, now }
  while #tr > 2 and (now - tr[2][5] > LIFE or #tr > 24) do table.remove(tr, 1) end
end

-- Curve through the samples (Catmull-Rom), so that few samples still give a round path
local function curve(a, b, c, d, u)
  return b + 0.5 * u * (c - a + u * (2*a - 5*b + 4*c - d + u * (3*(b - c) + d - a)))
end

-- i: 1 = left stick, 3 = right stick
function U.gimbal(x, y, s, tr, i, col)
  local h, k = s // 2, (s - 18) / 2048
  local R = math.max(4, math.min(8, s // 14))
  lcd.drawFilledRectangle(x, y, s, s, C.panel)
  lcd.drawLine(x + h, y + 4, x + h, y + s - 5, SOLID, C.line)
  lcd.drawLine(x + 4, y + h, x + s - 5, y + h, SOLID, C.line)
  lcd.drawRectangle(x, y, s, s, C.line, 2)
  local n = #tr
  if n == 0 then return end
  local j, now, col2 = i + 1, tr[n][5], shade[col]
  local lo, hi = -1024, 1024
  for m = 1, n - 1 do
    local p, q = tr[m], tr[m+1]
    local len = math.max(math.abs(q[i] - p[i]), math.abs(q[j] - p[j])) * k
    if len >= 1 then
      local o, r = tr[m-1] or p, tr[m+2] or q
      local dots = math.min(16, math.ceil(len / 4))
      for e = 0, dots - 1 do
        local u = e / dots
        local f = 1 - (now - p[5] - (q[5] - p[5]) * u) / LIFE       -- 1 = new, 0 = gone
        if f > 0 then
          local vx = math.max(lo, math.min(hi, curve(o[i], p[i], q[i], r[i], u)))
          local vy = math.max(lo, math.min(hi, curve(o[j], p[j], q[j], r[j], u)))
          lcd.drawFilledCircle(math.floor(x + h + vx * k), math.floor(y + h - vy * k),
            math.floor(2 + (R - 2) * f + 0.5), col2[math.floor(f * STEPS)])
        end
      end
    end
  end
  local px, py = math.floor(x + h + tr[n][i] * k), math.floor(y + h - tr[n][j] * k)
  lcd.drawFilledCircle(px, py, R, col)
  lcd.drawFilledCircle(px, py, R // 2 - 1, C.bg)
end

function U.bar(x, y, w, h, p, col)
  lcd.drawFilledRectangle(x, y, w, h, C.panel)
  local f = math.floor(w * math.max(0, math.min(1, p)))
  if f > 0 then lcd.drawFilledRectangle(x, y, f, h, col) end
end

-- Pixel mascot: grows from an egg to a phoenix with total flight time
local PAL = { k=rgb(26,28,36), o=C.org, w=C.txt, y=rgb(255,206,72), r=C.red, c=rgb(255,238,206), b=C.right }
local ART = {
  { "    kkkk    ","   kcccck   ","  kcccccck  ","  kccoccck  "," kcccooccck "," kcoccccock "," kooccccook "," kccccoccck "," kcccooccck ","  kcccccck  ","   kcccck   ","    kkkk    " },
  { "    kkkk    ","   kyyyyk   ","  kyyyyyyk  ","  kykyykyk  ","  kyyooyyk  ","  kyyooyyk  "," kyyyyyyyyk "," kykyyyykyk "," kyykyykyyk ","  kyyyyyyk  ","   kkkkkk   ","   oo  oo   " },
  { "   r        ","   rkkkk    ","   koooook  ","  kooookwk  ","  koooooyyy ","  krrrrrrk  ","rrkooooook  "," rkokoooowk "," kookooowwk ","kookooowwk  "," kkkooookk  ","    y  y    " },
  { " y r  r y   ","  yrkkry    ","  kooooook  "," kooookwkk  "," kooooooyyy ","kkryyyyrk kk","kokroookk ok","kookooookook"," kokoyyokok ","  kkoyyokk  "," r ykooky r ","y r  yy  r y" },
}
local STAGE = { "EGG", "CHICK", "RACER", "PHOENIX" }

function U.stage(lv)
  local s = lv >= 10 and 4 or lv >= 5 and 3 or lv >= 2 and 2 or 1
  return s, STAGE[s]
end

function U.bird(x, y, px, lv)
  local art = ART[U.stage(lv)]
  for j = 1, #art do
    local row, i = art[j], 1
    while i <= #row do
      local c, n = string.sub(row, i, i), i
      while string.sub(row, n + 1, n + 1) == c and n < #row do n = n + 1 end
      if PAL[c] then lcd.drawFilledRectangle(x + (i-1)*px, y + (j-1)*px, (n-i+1)*px, px, PAL[c]) end
      i = n + 1
    end
  end
end

return U
