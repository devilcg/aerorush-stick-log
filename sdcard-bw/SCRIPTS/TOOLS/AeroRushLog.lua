-- TNS|AERORUSH Sticks|TNE
-- AERORUSH Stick Log tool for black and white radios (128x64, 212x64).
-- PAGE: next screen. Wheel: choose. ENTER: open. Long ENTER: delete. RTN: back.
local VER = "v0.8.1"
local HLEN, RLEN, KEEP = 50, 77, 40
local MARK = "/SCRIPTS/TOOLS/armark.txt"
local X = math.floor((LCD_W - 128) / 2)       -- 212 wide screens: same page, centered
local tab, sel, top = 1, 1, 1                 -- 1 logs, 2 live, 3 setup
local logs, more, ask, F
local trail = {}
local su
local skip = false                            -- a long ENTER is waiting for its release

local function clock(cs)
  local s = math.floor(cs / 100)
  return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function rowAt(f, k)
  io.seek(f, HLEN + k * RLEN)
  local s = io.read(f, RLEN)
  if not s or #s < 50 then return nil end
  local h, m, c, d = tonumber(string.sub(s, 12, 13)), tonumber(string.sub(s, 15, 16)), tonumber(string.sub(s, 18, 19)), tonumber(string.sub(s, 21, 22))
  local r, e, t, a = tonumber(string.sub(s, 25, 29)), tonumber(string.sub(s, 31, 35)), tonumber(string.sub(s, 37, 41)), tonumber(string.sub(s, 43, 47))
  if not (h and m and c and d and r and e and t and a) then return nil end
  return ((h*60 + m)*60 + c)*100 + d, r, e, t, a, tonumber(string.sub(s, 49, 49)) or 2
end

local function loadLogs()
  logs, more = {}, false
  for n in dir("/LOGS") do
    local k = string.match(n, "^AR_.+_(%d%d%d%d%d%d%d%d%-%d%d%d%d%d%d)%.csv$")
    if k then                                 -- keep only the newest, memory is small
      local i = #logs
      if i == KEEP then
        more = true
        if logs[i].k >= k then i = -1 else i = i - 1 end
      end
      if i >= 0 then
        while i > 0 and logs[i].k < k do logs[i+1] = logs[i] i = i - 1 end
        logs[i+1] = { f = n, k = k }
      end
    end
  end
  if sel > #logs then sel = math.max(1, #logs) end
end

-- Length from the first and the last row; done once per visible line
local function length(l)
  if l.d then return end
  l.d, l.n = -1, 0
  local i = fstat("/LOGS/" .. l.f)
  l.n = i and math.floor((i.size - HLEN) / RLEN) or 0
  if l.n < 2 then return end
  local f = io.open("/LOGS/" .. l.f, "r")
  if not f then return end
  local a, b = rowAt(f, 0), rowAt(f, l.n - 1)
  io.close(f)
  if a and b then l.d = (b - a) % 8640000 end
end

local function title(s, r)
  lcd.drawFilledRectangle(0, 0, LCD_W, 9)
  lcd.drawText(2, 1, s, SMLSIZE + INVERS)
  if r then lcd.drawText(LCD_W - 2, 1, r, SMLSIZE + INVERS + RIGHT) end
end

local function stickBox(x, y, h, v, w)
  lcd.drawRectangle(x - h, y - h, 2*h + 1, 2*h + 1)
  lcd.drawLine(x - 2, y, x + 2, y, SOLID, FORCE)
  lcd.drawLine(x, y - 2, x, y + 2, SOLID, FORCE)
  local k = (h - 3) / 1024
  local lx, ly
  for i = 1, #trail do                        -- the last half second as a line
    local p = trail[i]
    local px, py = math.floor(x + p[v]*k + 0.5), math.floor(y - p[w]*k + 0.5)
    if lx then lcd.drawLine(lx, ly, px, py, SOLID, FORCE) end
    lx, ly = px, py
  end
  if lx then lcd.drawFilledRectangle(lx - 2, ly - 2, 5, 5, FORCE) end
end

local AX = { { 1, 2, 4, 3 }, { 1, 3, 4, 2 }, { 4, 2, 1, 3 }, { 4, 3, 1, 2 } }   -- r e t a per stick mode
local function sticks(r, e, t, a, mode)
  local now = getTime()
  local keep, n = {}, 0
  for i = math.max(1, #trail - 10), #trail do
    if now - trail[i][5] <= 50 then n = n + 1 keep[n] = trail[i] end
  end
  keep[n+1] = { r, e, t, a, now }
  trail = keep
  local m = AX[mode] or AX[2]
  stickBox(X + 24, 32, 21, m[1], m[2])
  stickBox(X + 103, 32, 21, m[3], m[4])
end

----------------------------------------------------------------- logs
local function drawLogs()
  title("AERORUSH", #logs > 0 and sel .. "/" .. #logs .. (more and "+" or "") or nil)
  if #logs == 0 then
    lcd.drawText(X + 6, 22, "No flights yet.", 0)
    lcd.drawText(X + 6, 34, "PAGE: live, setup", SMLSIZE)
    return
  end
  if sel < top then top = sel elseif sel > top + 4 then top = sel - 4 end
  for i = 0, 4 do
    local l = logs[top + i]
    if not l then break end
    length(l)
    local y, at = 11 + i*9, top + i == sel and INVERS or 0
    if at ~= 0 then lcd.drawFilledRectangle(0, y - 1, LCD_W, 9) end
    local k = l.k
    lcd.drawText(2, y, string.sub(k,5,6).."/"..string.sub(k,7,8).." "..string.sub(k,10,11)..":"..string.sub(k,12,13), SMLSIZE + at)
    lcd.drawText(54, y, string.sub(string.match(l.f, "^AR_(.+)_%d+%-%d+%.csv$"), 1, LCD_W > 128 and 15 or 9), SMLSIZE + at)
    lcd.drawText(LCD_W - 2, y, l.d >= 0 and clock(l.d) or "empty", SMLSIZE + at + RIGHT)
  end
  lcd.drawText(2, 57, "ENT play  hold ENT delete", SMLSIZE)
end

local function drawAsk()
  title("DELETE?")
  local k = ask.k
  lcd.drawText(X + 4, 16, string.sub(k,5,6).."/"..string.sub(k,7,8).." "..string.sub(k,10,11)..":"..string.sub(k,12,13).."  "..(ask.d >= 0 and clock(ask.d) or "empty"), 0)
  lcd.drawText(X + 4, 29, "It cannot be restored.", SMLSIZE)
  lcd.drawText(X + 4, 46, "RTN: keep", 0)
  lcd.drawText(X + 124, 46, "ENT: delete", RIGHT)
end

----------------------------------------------------------------- replay
local function closeLog()
  if F then io.close(F.f) F = nil end
  trail = {}
end

local function openLog(l)
  if l.d < 0 then return end
  local f = io.open("/LOGS/" .. l.f, "r")
  if not f then return end
  trail = {}
  F = { f = f, n = l.n, len = l.d, k = 0, pos = 0, play = true, at = getTime(), x = 1, t0 = rowAt(f, 0), l = l }
end

local function timeAt(k)
  local t = rowAt(F.f, k)
  return t and (t - F.t0) % 8640000
end

local function seekTo(pos)                    -- a few rows ahead, else binary search
  local k, ok = F.k, false
  local d = timeAt(k)
  if d and d <= pos then
    for _ = 1, 6 do
      local nx = k < F.n - 1 and timeAt(k + 1)
      if not nx or nx > pos then ok = true break end
      k = k + 1
    end
  end
  if not ok then
    local lo, hi = 0, F.n - 1
    while lo < hi do
      local mid = math.floor((lo + hi + 1) / 2)
      local m = timeAt(mid)
      if m and m <= pos then lo = mid else hi = mid - 1 end
    end
    k = lo
  end
  F.k = k
end

local function drawReplay()
  local now = getTime()
  if F.play then F.pos = F.pos + (now - F.at) * F.x end
  F.at = now
  if F.pos >= F.len then F.pos, F.play = F.len, false end
  local old = F.k
  seekTo(F.pos)
  local _, r, e, t, a, m = rowAt(F.f, F.k)
  for k = math.max(old, F.k - 6) + 1, F.k do  -- highlights between two frames
    local _, _, _, _, _, q = rowAt(F.f, k)
    if q and q > 4 then F.mark = now end
  end
  local k = F.l.k
  title(string.sub(k,5,6).."/"..string.sub(k,7,8).." "..string.sub(k,10,11)..":"..string.sub(k,12,13), (F.play and "x" .. F.x or "PAUSE"))
  if r then
    sticks(r, e, t, a, (m - 1) % 4 + 1)
    lcd.drawText(X + 64, 13, clock(F.pos), CENTER)
    lcd.drawText(X + 64, 24, clock(F.len), SMLSIZE + CENTER)
    lcd.drawText(X + 64, 36, math.floor((t + 1024) / 20.48 + 0.5) .. "%", SMLSIZE + CENTER)
    if F.mark and now - F.mark < 150 then lcd.drawText(X + 64, 46, "MARK", SMLSIZE + CENTER + INVERS) end
  end
  lcd.drawRectangle(2, 57, LCD_W - 4, 6)
  lcd.drawFilledRectangle(3, 58, math.floor((LCD_W - 6) * F.pos / math.max(1, F.len)), 4, FORCE)
end

----------------------------------------------------------------- live and setup
local function drawLive()
  title("LIVE", "tools pause recording")
  local t = getValue("thr")
  sticks(getValue("rud"), getValue("ele"), t, getValue("ail"), getStickMode and getStickMode() or 2)
  lcd.drawText(X + 64, 20, "THR", SMLSIZE + CENTER)
  lcd.drawText(X + 64, 29, math.floor((t + 1024) / 20.48 + 0.5) .. "%", CENTER)
end

local function findSF()
  local free
  for i = 0, 63 do
    local f = model.getCustomFunction(i)
    if not f then break end
    if f.switch ~= 0 and f.func == FUNC_PLAY_SCRIPT and string.match(f.name or "", "^arrec") then return i, f end
    if not free and f.switch == 0 then free = i end
  end
  return nil, nil, free
end

-- EdgeTX before 2.10 (and its early 2.10 builds) has one field for "enabled" and "repeat":
-- active = 1 there means "run once", so nothing would be recorded.
local function setSF(slot, switch)
  local both = (model.getCustomFunction(slot) or {}).repetition ~= nil
  model.setCustomFunction(slot, { switch = switch, func = FUNC_PLAY_SCRIPT, name = "arrec", active = both and 1 or 0, repetition = 0 })
end

local function readSwitches()
  local s = {}
  for i, n in switches(1) do
    if string.match(n, "^S[A-Z]") and getSwitchValue(i) then s[i] = true end
  end
  return s
end

local function enterSetup(item)
  su = { item = item or 1 }
  su.slot, su.f, su.free = findSF()
  local f = io.open(MARK, "r")
  if f then su.mark = io.read(f, 16) io.close(f) end
  if su.mark == "" then su.mark = nil end
end

local function saveSwitch()
  if not su.new then return end
  if su.pick == 1 then
    setSF(su.slot or su.free, su.new)
  else
    if su.f and su.new == su.f.switch then su.err = "Records already!" return end
    local f = io.open(MARK, "w")
    if f then io.write(f, getSwitchName(su.new)) io.close(f) end
  end
  playTone(1600, 100, 0)
  enterSetup(su.pick)
end

local function drawSetup()
  title(su.pick and (su.pick == 1 and "RECORD SWITCH" or "HIGHLIGHT BUTTON") or "SETUP", VER)
  if su.pick then
    for i in pairs(readSwitches()) do          -- the resting position cannot be chosen
      if not su.home[i] and i ~= su.new then su.new, su.err = i, nil end
    end
    lcd.drawText(X + 4, 14, su.pick == 1 and "Move it to record" or "Press the button", 0)
    if su.new then lcd.drawText(X + 64, 27, getSwitchName(su.new), CENTER + INVERS) else lcd.drawText(X + 64, 29, "waiting...", CENTER) end
    lcd.drawText(X + 4, 46, su.err or "", SMLSIZE)
    lcd.drawText(X + 4, 56, "RTN: back", SMLSIZE)
    if su.new then lcd.drawText(X + 124, 56, "ENT: use it", SMLSIZE + RIGHT) end
    return
  end
  local full = not su.slot and not su.free
  for i = 1, 2 do
    local y, at = 14 + (i-1)*13, su.item == i and INVERS or 0
    if at ~= 0 then lcd.drawFilledRectangle(0, y - 2, LCD_W, 12) end
    lcd.drawText(X + 4, y, i == 1 and "Record" or "Highlight", at)
    local v = i == 1 and (su.f and getSwitchName(su.f.switch) or "not set") or (su.mark or "off")
    lcd.drawText(X + 124, y, v, at + RIGHT)
  end
  lcd.drawText(X + 4, 42, full and "No free special function!" or su.f and "Ready. Leave and flip it." or "ENTER to choose a switch", SMLSIZE)
  lcd.drawText(X + 4, 50, "Propellers off!", SMLSIZE)
  lcd.drawText(X + 4, 57, su.item == 2 and su.mark and "hold ENT: turn off" or "", SMLSIZE)
end

----------------------------------------------------------------- main
local function init()
  loadLogs()
  local i, f = findSF()
  if f and (f.repetition or f.active) ~= 0 then setSF(i, f.switch) end   -- "1x" records nothing
  if #logs == 0 and not f then tab = 3 enterSetup() end
end

local function run(event)
  lcd.clear()
  local step = event == EVT_VIRTUAL_NEXT and 1 or event == EVT_VIRTUAL_PREV and -1 or 0
  local enter, exit = event == EVT_VIRTUAL_ENTER, event == EVT_VIRTUAL_EXIT
  local hold = event == EVT_VIRTUAL_ENTER_LONG
  -- EdgeTX does not let scripts swallow the release after a long ENTER, and that release
  -- looks like a normal ENTER. Drop exactly one, or it would answer "delete?" with yes.
  if hold then skip = true elseif enter and skip then skip, enter = false, false end
  if F then
    if exit then closeLog()
    elseif enter then
      if F.pos >= F.len then F.pos, F.k = 0, 0 end
      F.play = not F.play
    elseif step ~= 0 then F.pos = math.max(0, math.min(F.len, F.pos + step * math.max(300, F.len / 40))) trail = {}
    elseif event == EVT_VIRTUAL_NEXT_PAGE or event == EVT_VIRTUAL_PREV_PAGE then F.x = F.x == 4 and 1 or F.x * 2 end
    if F then drawReplay() return 0 end
  elseif ask then
    if enter then del("/LOGS/" .. ask.f) ask = nil loadLogs()
    elseif exit then ask = nil end
  elseif su and su.pick and tab == 3 then
    if enter then saveSwitch() elseif exit then enterSetup(su.pick) end
  elseif exit then return 1
  elseif event == EVT_VIRTUAL_NEXT_PAGE or event == EVT_VIRTUAL_PREV_PAGE then
    tab = (tab - 1 + (event == EVT_VIRTUAL_NEXT_PAGE and 1 or 2)) % 3 + 1
    trail = {}
    if tab == 1 then loadLogs() elseif tab == 3 then enterSetup() end
  elseif tab == 1 and #logs > 0 then
    sel = math.max(1, math.min(#logs, sel + step))
    if enter then length(logs[sel]) openLog(logs[sel])
    elseif hold then ask = logs[sel] length(ask) end
  elseif tab == 3 then
    if step ~= 0 then su.item = math.max(1, math.min(2, su.item + step))
    elseif enter and (su.slot or su.free) then su.pick, su.home = su.item, readSwitches()
    elseif hold and su.item == 2 and su.mark then del(MARK) enterSetup(2) end
  end
  if F then drawReplay()
  elseif ask then drawAsk()
  elseif tab == 1 then drawLogs()
  elseif tab == 2 then drawLive()
  else drawSetup() end
  return 0
end

return { init = init, run = run }
