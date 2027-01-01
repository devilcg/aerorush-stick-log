-- AERORUSH Stick Log widget: record state, timer and sticks during the flight.
-- Tools pause the recorder, widgets do not, so this is the in-flight screen.
local name = "AERORUSH"
local S, U

local function create(zone, options)
  if not S then
    S = loadScript("/SCRIPTS/TOOLS/AERORUSH/stats.lua", "tx")()
    U = loadScript("/SCRIPTS/TOOLS/AERORUSH/ui.lua", "tx")()
  end
  return { zone=zone, options=options, trail={} }
end

local function update(w, options) w.options = options end

local function refresh(w, event, touch)
  local C = U.C
  local zw, zh = w.zone.w, w.zone.h
  if event then zw, zh = LCD_W, LCD_H end        -- full screen
  local t0 = getShmVar(S.SHM) or 0
  local rec, bad = t0 > 0, t0 < 0
  lcd.drawFilledRectangle(0, 0, zw, zh, C.bg)
  local time = rec and U.time(getTime() - t0) or "0:00"
  local tag = rec and "REC" or bad and "SD ERR" or "READY"
  local tc = (rec or bad) and C.red or C.dim
  if zh < 100 or zw < 200 then                   -- small zone: state and timer
    if rec and (getTime() // 50) % 2 == 0 then lcd.drawFilledCircle(12, zh//2, 5, C.red) end
    lcd.drawText(24, zh//2, tag, VCENTER + SMLSIZE + tc)
    if zw >= 110 then lcd.drawText(zw - 6, zh//2, time, RIGHT + VCENTER + C.txt) end
    return
  end
  local mode = getStickMode and getStickMode() or 2
  local t = getValue("thr")
  U.push(w.trail, U.map(mode, getValue("rud"), getValue("ele"), t, getValue("ail")))
  local z = LCD_W / 480
  local function d(v) return math.floor(v * z) end
  local g = math.min((zw - d(136)) // 2, zh - 16)
  local y = (zh - g) // 2
  U.gimbal(8, y, g, w.trail, 1, C.left)
  U.gimbal(zw - 8 - g, y, g, w.trail, 3, C.right)
  local cx, cy = zw // 2, zh // 2
  lcd.drawText(cx, cy - d(58), tag, CENTER + tc)
  lcd.drawText(cx, cy - d(38), time, CENTER + (zw > 300 and DBLSIZE or MIDSIZE) + C.txt)
  local th = (t + 1024) / 2048
  U.bar(cx - d(48), cy + d(12), d(96), d(8), th, C.org)
  lcd.drawText(cx, cy + d(24), string.format("THR %d%%", math.floor(th*100 + 0.5)), CENTER + SMLSIZE + C.org)
  local f = getFieldInfo("RQly")
  if f then
    local lq, current = getSourceValue(f.id)
    lcd.drawText(cx, cy + d(42), current and "LQ " .. lq or "NO LINK", CENTER + SMLSIZE + C.dim)
  end
end

return { name=name, options={}, create=create, update=update, refresh=refresh }
