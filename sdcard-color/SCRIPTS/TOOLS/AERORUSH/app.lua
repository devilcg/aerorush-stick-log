-- AERORUSH Stick Log tool, started by /SCRIPTS/TOOLS/AeroRushLog.lua
-- Flight list, stick replay, flight report, mascot and one-tap recorder setup.
local BASE = "/SCRIPTS/TOOLS/AERORUSH/"
local VER = "v0.8.1"
-- "tx": always read the source. EdgeTX prefers an old compiled .luac whenever its
-- date is later than the new file's, which would mix two versions after an update.
local S = loadScript(BASE .. "stats.lua", "tx")()
local U = loadScript(BASE .. "ui.lua", "tx")()
local R = loadScript(BASE .. "rec.lua", "tx")()   -- records while this tool is open
local C = U.C
local Z = LCD_W / 480               -- layout is drawn on a 480 wide page
local lcd = U.scale(Z)
local W, H = 480, LCD_H * 480 // LCD_W
local TOP, TAB = 38, 44
local BOT = H - TAB

local TABS = { "FLIGHTS", "LIVE", "BIRD", "SETUP" }
local tab, view = 1, "list"        -- view: list | replay | report | recover
local flights, sel, top = {}, 1, 1
local total, longest = 0, 0
local F = nil                      -- open flight
local job = nil                    -- background work, one slice per frame
local trail = {}
local btn = {}                     -- touch targets of the current frame
local setup = { state="?", snap=nil, pick=nil }
local note, noteT = nil, 0
local ask = nil                    -- flight that waits for "delete?"
local recSwitch = nil              -- switch of the recorder's special function
local bg = nil                     -- file of the background summary
local recName = nil                -- file being recorded by this tool
local updated = false              -- old recorder still in memory: ask for a restart

local function say(s) note, noteT = s, getTime() end

local function button(x, y, w, h, label, col, fn, fg)
  lcd.drawFilledRectangle(x, y, w, h, col)
  lcd.drawText(x + w//2, y + h//2, label, CENTER + VCENTER + (fg or C.txt))
  btn[#btn+1] = { x, y, w, h, fn }
end

----------------------------------------------------------------- flight list
local function loadList()
  local sum, buf = {}, ""
  local f = io.open(S.INDEX, "r")
  if f then
    while true do
      local s = io.read(f, 512)
      if not s or #s == 0 then break end
      buf = buf .. s
      while true do
        local p = string.find(buf, "\n", 1, true)
        if not p then break end
        local n, st = S.unline(string.sub(buf, 1, p-1))
        if n then sum[n] = st end
        buf = string.sub(buf, p+1)
      end
    end
    io.close(f)
  end
  flights, total, longest = {}, 0, 0
  local seen = {}
  for n in dir(S.DIR) do
    local m, d, t = string.match(n, "^AR_(.+)_(%d%d%d%d%d%d%d%d)%-(%d%d%d%d%d%d)%.csv$")
    if m then
      seen[n] = true
      flights[#flights+1] = { file=n, model=m, key=d..t, st=sum[n],
        when=string.sub(d,5,6).."/"..string.sub(d,7,8).."  "..string.sub(t,1,2)..":"..string.sub(t,3,4) }
    end
  end
  -- flight time still counts after its CSV was moved to a PC
  for _, st in pairs(sum) do
    total = total + st.dur
    if st.dur > longest then longest = st.dur end
  end
  table.sort(flights, function(a, b) return a.key > b.key end)
  sel = math.max(1, math.min(sel, #flights))
end

----------------------------------------------------------------- replay
local function rowAt(k)
  io.seek(F.f, S.HLEN + k * S.RLEN)
  return S.parse(io.read(F.f, S.RLEN))
end

local function closeFlight()
  if bg then io.close(bg) bg = nil end
  if F and F.f then io.close(F.f) end
  F, job, trail = nil, nil, {}
end

local function openFlight(fl)
  if fl.file == recName then say("STOP RECORDING FIRST") return end
  closeFlight()
  local info = fstat(S.DIR .. "/" .. fl.file)
  local n = info and (info.size - S.HLEN) // S.RLEN or 0
  local f = n > 1 and io.open(S.DIR .. "/" .. fl.file, "r")
  if not f then say("CANNOT OPEN THIS LOG") return end
  F = { f=f, n=n, fl=fl, k=0, play=true, speed=1, spark={}, mode=2 }
  local t, _, _, _, _, m = rowAt(0)
  local t2 = rowAt(n - 1)
  if not t or not t2 then closeFlight() say("LOG FORMAT NOT SUPPORTED") return end
  F.t0, F.mode = t, m or 2
  F.len = t2 - t
  if F.len < 0 then F.len = F.len + 8640000 end
  F.pos, F.last = 0, getTime()
  view = "replay"
  -- throttle outline for the timeline, a few points per frame
  local i, N = 0, 116
  job = function()
    for _ = 1, 6 do
      if i >= N then return true end
      local _, _, _, th = rowAt((F.n - 1) * i // (N - 1))
      F.spark[#F.spark+1] = ((th or -1024) + 1024) / 2048
      i = i + 1
    end
  end
end

local function rel(t) local d = t - F.t0 if d < 0 then d = d + 8640000 end return d end

-- Row for time pos (cs). Playback moves a few rows at a time; after a jump, or
-- across the gap left by an opened tool, fall back to a binary search.
local function timeAt(k) local t = rowAt(k) return t and rel(t) end

local function seekTo(pos)
  local k, ok = F.k, false
  local d = timeAt(k)
  if d and d <= pos then
    for _ = 1, 8 do
      local nx = k < F.n - 1 and timeAt(k + 1)
      if not nx or nx > pos then ok = true break end
      k = k + 1
    end
  end
  if not ok then
    local lo, hi = 0, F.n - 1
    while lo < hi do
      local mid = (lo + hi + 1) // 2
      local m = timeAt(mid)
      if m and m <= pos then lo = mid else hi = mid - 1 end
    end
    k = lo
  end
  local t, r, e, th, a, _, lq, bat = rowAt(k)
  if t then F.k, F.cur = k, { r=r, e=e, t=th, a=a, lq=lq, bat=bat } end
end

local function jump(pos)
  F.pos = math.max(0, math.min(F.len, pos))
  trail = {}
end

-- PAGE keys: next or previous highlight, starting 3 s before it
local function toMark(d)
  local to
  for _, m in ipairs(F.fl.st and F.fl.st.marks or {}) do
    local p = math.max(0, m - 300)
    if d > 0 and p > F.pos + 20 then to = p break end
    if d < 0 and p < F.pos - 100 then to = p end
  end
  if to then jump(to) F.play = true end
end

local function drawReplay()
  local g = math.min(150, BOT - TOP - 72)
  local now = getTime()
  if F.play then
    F.pos = F.pos + (now - F.last) * F.speed
    if F.pos >= F.len then F.pos, F.play = F.len, false end
  end
  F.last = now
  seekTo(F.pos)
  local v = F.cur or { r=0, e=0, t=-1024, a=0 }
  U.push(trail, U.map(F.mode, v.r, v.e, v.t, v.a))
  local y, ln, rn = TOP + 8, U.names(F.mode)
  U.gimbal(12, y, g, trail, 1, C.left)
  U.gimbal(W - 12 - g, y, g, trail, 3, C.right)
  local cx = W // 2
  local th, low = (v.t + 1024) / 2048, g < 134      -- low screen (480x272): no bar
  lcd.drawText(cx, y - 2, U.time(F.pos), CENTER + DBLSIZE + C.txt)
  lcd.drawText(cx, y + (low and 36 or 42), "OF " .. U.time(F.len), CENTER + SMLSIZE + C.dim)
  lcd.drawText(cx, y + (low and 54 or 64), string.format("THR %d%%", math.floor(th * 100 + 0.5)), CENTER + C.org)
  if not low then U.bar(cx - 56, y + 88, 112, 8, th, C.org) end
  lcd.drawText(cx, y + (low and 78 or 102), ln, CENTER + SMLSIZE + C.left)
  lcd.drawText(cx, y + (low and 95 or 120), rn, CENTER + SMLSIZE + C.right)
  -- timeline
  local ty, tw = y + g + 8, W - 24
  F.tl = { 12, ty, tw, 26 }
  lcd.drawFilledRectangle(12, ty, tw, 26, C.panel)
  for i = 1, #F.spark do
    local h = math.floor(F.spark[i] * 22) + 1
    lcd.drawFilledRectangle(12 + (i-1) * tw // 116, ty + 26 - h, 3, h, C.line)
  end
  for _, m in ipairs(F.fl.st and F.fl.st.marks or {}) do
    local mx = 12 + math.floor(tw * math.min(m, F.len) / math.max(1, F.len))
    lcd.drawFilledRectangle(mx - 1, ty, 2, 26, C.ok)
    lcd.drawFilledRectangle(mx - 4, ty - 5, 9, 6, C.ok)
  end
  local px = 12 + math.floor(tw * F.pos / math.max(1, F.len))
  lcd.drawFilledRectangle(math.min(px, W - 16), ty - 3, 4, 32, C.org)
  -- buttons
  local by, bw = BOT, W // 4
  button(0, by, bw-2, TAB, "BACK", C.panel, function() closeFlight() view = "list" end)
  button(bw, by, bw-2, TAB, F.play and "PAUSE" or "PLAY", C.org, function()
    if not F.play and F.pos >= F.len then jump(0) end
    F.play = not F.play
  end, C.bg)
  button(bw*2, by, bw-2, TAB, "SPEED x" .. F.speed, C.panel, function() F.speed = F.speed >= 4 and 1 or F.speed * 2 end)
  button(bw*3, by, W - bw*3, TAB, "REPORT", C.panel, function() view = "report" end)
end

----------------------------------------------------------------- report
-- Flights cut short by power off have no summary: rebuild it from the CSV.
local function recover()
  local fl, st, k, prev = F.fl, S.new(), 0, nil
  return function()
    for _ = 1, 24 do
      if k >= F.n then
        S.append(S.INDEX, "\n" .. S.line(fl.file, st))
        local _, q = S.unline(S.line(fl.file, st))
        fl.st = q
        total = total + q.dur
        if q.dur > longest then longest = q.dur end
        return true
      end
      local t, r, e, th, a, _, lq, bat, mk = rowAt(k)
      if t then
        local d = prev and t - prev or 0
        if d < 0 then d = d + 8640000 end
        S.add(st, d, r, e, th, a, lq, bat, mk)
        prev = t
      end
      k = k + 1
    end
    F.prog = k / F.n
  end
end

-- Flights without a summary (radio switched off while recording): finish them while
-- the list is shown, so that nobody has to open each one.
local function finish()
  for _, fl in ipairs(flights) do
    if not fl.st and not fl.bad and fl.file ~= recName then
      local info = fstat(S.DIR .. "/" .. fl.file)
      local n = info and (info.size - S.HLEN) // S.RLEN or 0
      local f = n > 1 and io.open(S.DIR .. "/" .. fl.file, "r")
      if not f then fl.bad = n > 1 and "UNREADABLE" or "EMPTY" return nil end
      local st, k, prev, good = S.new(), 0, nil, 0
      bg = f
      return function()
        for _ = 1, 16 do
          if k >= n or view ~= "list" or tab ~= 1 then
            io.close(f)
            bg = nil
            if k < n then return true end             -- left the list: start over next time
            if good < 2 then fl.bad = "UNREADABLE" return true end
            S.append(S.INDEX, "\n" .. S.line(fl.file, st))
            local _, q = S.unline(S.line(fl.file, st))
            fl.st = q
            total = total + q.dur
            if q.dur > longest then longest = q.dur end
            return true
          end
          io.seek(f, S.HLEN + k * S.RLEN)
          local t, r, e, th, a, _, lq, bat, mk = S.parse(io.read(f, S.RLEN))
          if t then
            local d = prev and (t - prev) % 8640000 or 0
            S.add(st, d, r, e, th, a, lq, bat, mk)
            prev, good = t, good + 1
          end
          k = k + 1
        end
      end
    end
  end
end

local function drawReport()
  local st = F.fl.st
  if not st then
    if not F.rec then F.rec, job = true, recover() end
    lcd.drawText(W//2, H//2 - 40, "REBUILDING REPORT", CENTER + C.txt)
    U.bar(W//2 - 120, H//2, 240, 14, F.prog or 0, C.org)
  else
    local names, y = { "THR", "RUD", "ELE", "AIL" }, TOP + 24
    lcd.drawText(226, TOP + 4, "AVG", RIGHT + SMLSIZE + C.dim)
    lcd.drawText(276, TOP + 4, "MAX", RIGHT + SMLSIZE + C.dim)
    for i = 1, 4 do
      local col = i == 1 and C.org or C.right
      lcd.drawText(12, y + 2, names[i], C.txt)
      U.bar(56, y + 5, 124, 14, st.avg[i] / 100, col)
      lcd.drawFilledRectangle(56 + math.floor(122 * math.min(100, st.pk[i]) / 100), y + 2, 3, 20, C.txt)
      lcd.drawText(226, y + 2, st.avg[i] .. "%", RIGHT + C.txt)
      lcd.drawText(276, y + 2, st.pk[i] .. "%", RIGHT + C.dim)
      y = y + 36
    end
    local x = 296
    local function item(i, label, val)
      local yy = TOP + 4 + (i-1) * math.min(40, (BOT - TOP - 8) // 5)
      lcd.drawText(x, yy, label, SMLSIZE + C.dim)
      lcd.drawText(x, yy + 15, val, C.txt)
    end
    item(1, "FLIGHT TIME", U.time(st.dur) .. "   " .. st.n .. " samples")
    item(2, "FULL THROTTLE", string.format("%.1f s", st.full / 100))
    item(3, "STICK MOVEMENT", string.format("%d %% / s", math.floor(st.trav / math.max(1, st.dur) * 100 + 0.5)))
    item(4, "LOWEST LINK QUALITY", st.lq and (st.lq .. " %") or "no telemetry")
    item(5, "LOWEST RX BATTERY", st.bat and string.format("%.2f V", st.bat) or "no telemetry")
  end
  button(0, BOT, W//2 - 1, TAB, "BACK", C.panel, function() closeFlight() view = "list" end)
  button(W//2 + 1, BOT, W//2, TAB, "REPLAY", C.org, function()
    if F.rec and not F.fl.st then return end
    view, F.last = "replay", getTime()
  end, C.bg)
end

----------------------------------------------------------------- list
-- Removes the recording only. Its flight time stays in the index and in the bird's level.
local function askDelete(fl)
  if not fl then return end
  if fl.file == recName then say("STOP RECORDING FIRST") return end
  ask = fl
end

local function deleteFlight()
  local p = S.DIR .. "/" .. ask.file
  ask = nil
  closeFlight()                    -- a running summary may hold this file
  del(p)
  if fstat(p) then say("COULD NOT DELETE") end
  loadList()
end

local function drawAsk()
  btn = {}                         -- nothing behind the question can be touched
  local x, y, w, h = 60, H//2 - 78, W - 120, 150
  lcd.drawFilledRectangle(x - 3, y - 3, w + 6, h + 6, C.red)
  lcd.drawFilledRectangle(x, y, w, h, C.bg)
  lcd.drawText(W//2, y + 14, "DELETE THIS FLIGHT?", CENTER + BOLD + C.txt)
  lcd.drawText(W//2, y + 42, ask.when .. "   " .. string.sub(ask.model, 1, 14) .. (ask.st and "   " .. U.time(ask.st.dur) or ""), CENTER + C.org)
  lcd.drawText(W//2, y + 68, "It cannot be restored.", CENTER + SMLSIZE + C.dim)
  button(x + 10, y + h - 54, w//2 - 15, 44, "CANCEL", C.panel, function() ask = nil end)
  button(x + w//2 + 5, y + h - 54, w//2 - 15, 44, "DELETE", C.red, deleteFlight)
end

local function trash(x, y, col)
  lcd.drawFilledRectangle(x - 3, y - 10, 6, 2, col)
  lcd.drawFilledRectangle(x - 8, y - 7, 16, 2, col)
  lcd.drawRectangle(x - 6, y - 3, 12, 13, col, 2)
  lcd.drawLine(x, y, x, y + 7, SOLID, col)
end

local ROWH = 46
local function rows() return (BOT - TOP - 4) // ROWH end

local function drawList()
  if #flights == 0 then
    U.bird(W//2 - 48, TOP + 14, 8, 1)
    lcd.drawText(W//2, TOP + 124, "NO FLIGHTS YET", CENTER + C.txt)
    lcd.drawText(W//2, TOP + 150, recSwitch and "Flip the record switch to start" or "Open SETUP to choose a record switch", CENTER + SMLSIZE + C.dim)
    return
  end
  local n = rows()
  if sel < top then top = sel elseif sel > top + n - 1 then top = sel - n + 1 end
  for i = 0, n - 1 do
    local fl = flights[top + i]
    if fl then
      local y, on = TOP + 4 + i * ROWH, top + i == sel
      lcd.drawFilledRectangle(8, y, W - 24, ROWH - 4, C.panel)
      if on then lcd.drawFilledRectangle(8, y, 5, ROWH - 4, C.org) end
      lcd.drawText(24, y + 10, fl.when, C.txt)
      lcd.drawText(146, y + 10, string.sub(fl.model, 1, 11), on and C.org or C.dim)
      if fl.st then
        if #fl.st.marks > 0 then
          lcd.drawFilledRectangle(W - 222, y + 13, 2, 16, C.ok)
          lcd.drawFilledRectangle(W - 220, y + 13, 9, 7, C.ok)
          lcd.drawText(W - 207, y + 13, tostring(#fl.st.marks), SMLSIZE + C.ok)
        end
        lcd.drawText(W - 150, y + 10, U.time(fl.st.dur), RIGHT + C.txt)
        lcd.drawText(W - 72, y + 13, "THR " .. fl.st.avg[1] .. "%", RIGHT + SMLSIZE + C.dim)
      elseif fl.file == recName then
        lcd.drawText(W - 72, y + 13, "RECORDING", RIGHT + SMLSIZE + C.red)
      else
        lcd.drawText(W - 72, y + 13, fl.bad or "CHECKING", RIGHT + SMLSIZE + C.left)
      end
      local k = top + i
      if fl.file ~= recName then
        trash(W - 38, y + 21, on and C.txt or C.dim)
        btn[#btn+1] = { W - 62, y, 46, ROWH - 4, function() sel = k askDelete(flights[k]) end }
      end
      btn[#btn+1] = { 8, y, W - 24, ROWH - 4, function() sel = k openFlight(flights[k]) end }
    end
  end
  if #flights > n then
    local h = BOT - TOP - 8
    local bh = math.max(16, h * n // #flights)
    lcd.drawFilledRectangle(W - 10, TOP + 4, 4, h, C.panel)
    lcd.drawFilledRectangle(W - 10, TOP + 4 + (h - bh) * (top - 1) // (#flights - n), 4, bh, C.dim)
  end
end

----------------------------------------------------------------- live
local function drawLive()
  local mode = getStickMode and getStickMode() or 2
  local r, e, t, a = getValue("rud"), getValue("ele"), getValue("thr"), getValue("ail")
  U.push(trail, U.map(mode, r, e, t, a))
  local g = BOT - TOP - 56
  local ln, rn = U.names(mode)
  U.gimbal(16, TOP + 10, g, trail, 1, C.left)
  U.gimbal(W - 16 - g, TOP + 10, g, trail, 3, C.right)
  lcd.drawText(16 + g//2, TOP + g + 16, ln, CENTER + SMLSIZE + C.left)
  lcd.drawText(W - 16 - g//2, TOP + g + 16, rn, CENTER + SMLSIZE + C.right)
  local cx, th = W // 2, (t + 1024) / 2048
  lcd.drawText(cx, TOP + 12, "THR", CENTER + SMLSIZE + C.dim)
  lcd.drawText(cx, TOP + 28, string.format("%d", math.floor(th*100 + 0.5)), CENTER + DBLSIZE + C.org)
  local h = g - 74
  lcd.drawFilledRectangle(cx - 12, TOP + 76, 24, h, C.panel)
  local f = math.floor(h * th)
  if f > 0 then lcd.drawFilledRectangle(cx - 12, TOP + 76 + h - f, 24, f, C.org) end
  lcd.drawText(cx, BOT - 22, "MODE " .. mode, CENTER + SMLSIZE + C.dim)
end

----------------------------------------------------------------- mascot
local function drawBird()
  local lv, p, left = S.level(total)
  local _, name = U.stage(lv)
  local bob = (getTime() // 40) % 2 * 4
  local px = (BOT - TOP - 40) // 12
  U.bird(28, TOP + 16 + bob, px, lv)
  local x = 236
  lcd.drawText(x, TOP + 12, name, C.org)
  lcd.drawText(x, TOP + 30, "LEVEL " .. lv, DBLSIZE + C.txt)
  U.bar(x, TOP + 78, W - x - 20, 12, p, C.org)
  lcd.drawText(x, TOP + 94, string.format("%d min to level %d", math.ceil(left), lv + 1), SMLSIZE + C.dim)
  lcd.drawText(x, TOP + 124, "TOTAL", SMLSIZE + C.dim)
  lcd.drawText(x, TOP + 140, string.format("%d:%02d h", total // 360000, total // 6000 % 60), C.txt)
  lcd.drawText(x + 110, TOP + 124, "LONGEST", SMLSIZE + C.dim)
  lcd.drawText(x + 110, TOP + 140, U.time(longest), C.txt)
  lcd.drawText(x, TOP + 172, "Fly more to make it grow", SMLSIZE + C.dim)
end

----------------------------------------------------------------- setup
local function findSF()
  local free = nil
  for i = 0, 63 do
    local f = model.getCustomFunction(i)
    if not f then break end
    if f.switch ~= 0 and f.func == FUNC_PLAY_SCRIPT and string.match(f.name or "", "^arrec") then
      return i, f
    end
    if not free and f.switch == 0 then free = i end
  end
  return nil, nil, free
end

-- EdgeTX before 2.10 (and its early 2.10 builds) has one field for "enabled" and "repeat":
-- active = 1 there means "run once", so nothing would be recorded.
local function setSF(slot, switch)
  local both = (model.getCustomFunction(slot) or {}).repetition ~= nil
  model.setCustomFunction(slot, { switch=switch, func=FUNC_PLAY_SCRIPT, name="arrec", active=both and 1 or 0, repetition=0 })
end

local function readSwitches()
  local s = {}
  for i, n in switches(1) do
    -- physical switches only: "SA" plus an arrow, or the front buttons "SW1"
    if string.match(n, "^S[A-Z]") then s[i] = { getSwitchValue(i), n } end
  end
  return s
end

local function enterSetup()
  local i, f, free = findSF()
  -- home: where the switches rest now. Only another position can be chosen, so that
  -- flipping the switch there and back does not pick the position it always rests in.
  setup = { slot=i, f=f, free=free, home=readSwitches(), snap=readSwitches(), pick=nil, done=setup.done, mark=S.mark() }
end

local function register()
  if setup.change == "mark" then
    if not setup.pick then return end
    if setup.pick == setup.f.switch then say("THIS ONE RECORDS ALREADY") return end
    local f = io.open(S.MARK, "w")
    if f then io.write(f, getSwitchName(setup.pick)) io.close(f) end
    R.newMark()
    enterSetup()
    playTone(2400, 70, 0)
    return
  end
  local slot = setup.slot or setup.free
  if not setup.pick or not slot then return end
  setSF(slot, setup.pick)
  setup.done = setup.done or not setup.slot    -- a changed switch works without a restart
  recSwitch = setup.pick
  enterSetup()
  playTone(1600, 100, 0)
end

local function drawSetup()
  local y = TOP + 14
  if setup.slot and not setup.change then
    lcd.drawText(20, y, "RECORDER READY", MIDSIZE + C.ok)
    lcd.drawText(20, y + 40, "Special function SF" .. (setup.slot + 1) .. "   switch " .. (getSwitchName(setup.f.switch) or "?"), C.txt)
    if setup.done then
      lcd.drawFilledRectangle(20, y + 72, W - 40, 34, C.org)
      lcd.drawText(W//2, y + 89, "Turn the radio off and on once", CENTER + VCENTER + C.bg)
    else
      if getSwitchValue(setup.f.switch) then
        lcd.drawText(20, y + 64, "The switch is ON now: recording.", SMLSIZE + C.left)
      else
        lcd.drawText(20, y + 64, "Flip the switch to record.", SMLSIZE + C.dim)
      end
      button(20, y + 84, 214, 34, "CHANGE SWITCH", C.panel, function() enterSetup() setup.change = "rec" end)
      button(246, y + 84, 214, 34, "HIGHLIGHT: " .. (setup.mark or "OFF"), C.panel, function() enterSetup() setup.change = "mark" end)
    end
    lcd.drawText(20, y + 124, "Two rising beeps: recording.  Two falling beeps: saved.", SMLSIZE + C.dim)
    lcd.drawText(20, y + 144, "Other tools pause the recording, this one does not.", SMLSIZE + C.dim)
    return
  end
  for i, v in pairs(readSwitches()) do
    if v[1] and not (setup.snap[i] and setup.snap[i][1]) and not (setup.home[i] and setup.home[i][1]) then setup.pick = i end
  end
  setup.snap = readSwitches()
  local mark = setup.change == "mark"
  lcd.drawText(20, y, mark and "CHOOSE A HIGHLIGHT BUTTON" or "CHOOSE A RECORD SWITCH", MIDSIZE + C.txt)
  lcd.drawText(20, y + 38, mark and "Press the button that marks a great moment." or "Flip a switch to the position that should record.", C.dim)
  if not setup.free and not setup.slot then
    lcd.drawText(20, y + 80, "All special functions are in use. Free one first.", C.red)
  elseif setup.pick then
    lcd.drawText(20, y + 88, getSwitchName(setup.pick), C.org + BOLD)
    button(110, y + 76, W - 130, 44, "USE THIS SWITCH", C.org, register, C.bg)
  else
    lcd.drawText(20, y + 82, "Waiting for a switch...", C.dim)
  end
  lcd.drawText(20, y + 144, mark and "Hold it until it beeps. It works while recording." or "Adds one special function to this model only.", SMLSIZE + C.dim)
  if mark and setup.mark then
    button(W - 160, y + 134, 140, 34, "TURN OFF", C.panel, function() del(S.MARK) R.newMark() enterSetup() end)
  end
end

----------------------------------------------------------------- main
local function goTab(i)
  closeFlight()                    -- also cancels a running summary
  tab, view = i, "list"
  if i == 1 or i == 3 then loadList() end
  if i == 4 then enterSetup() end
end

local function header(title, right)
  lcd.clear(C.bg)
  lcd.drawFilledRectangle(0, 0, W, TOP - 4, C.panel)
  lcd.drawFilledRectangle(0, TOP - 4, W, 3, C.org)
  lcd.drawText(12, 6, "AERORUSH", C.org + BOLD)
  lcd.drawText(118, 6, title, C.txt)
  if right then lcd.drawText(W - 12, 6, right, RIGHT + C.dim) end
end

-- First start after an update: remove what the version before left behind.
local function cleanUp()
  local f, v = io.open(BASE .. "version.txt", "r"), ""
  if f then v = io.read(f, 8) or "" io.close(f) end
  if v == VER then return end
  local old = false
  for _, p in ipairs({ "/SCRIPTS/FUNCTIONS/arrec", BASE .. "stats", BASE .. "ui", "/WIDGETS/AERORUSH/main" }) do
    if fstat(p .. ".luac") then old = true del(p .. ".luac") end
  end
  for _, e in ipairs({ ".lua", ".luac" }) do          -- the tool's file name up to v0.2
    if fstat("/SCRIPTS/TOOLS/AeroRush" .. e) then old = true del("/SCRIPTS/TOOLS/AeroRush" .. e) end
  end
  f = io.open(BASE .. "version.txt", "w")
  if f then io.write(f, VER) io.close(f) end
  updated = old and findSF() ~= nil
end

local function init()
  cleanUp()
  local i, f = findSF()
  if f and (f.repetition or f.active) ~= 0 then setSF(i, f.switch) end   -- "1x" records nothing
  recSwitch = f and f.switch
  if (getShmVar(S.SHM) or 0) > 0 and recSwitch and getSwitchValue(recSwitch) then R.take() end
  recName = R.file()
  loadList()
  if #flights == 0 and not f then goTab(4) end
end

local function step(d)
  if view == "list" then
    if tab == 1 and #flights > 0 then sel = math.max(1, math.min(#flights, sel + d))
    elseif tab ~= 1 then goTab((tab - 1 + d) % 4 + 1) end
  elseif view == "replay" then jump(F.pos + d * 200) end
end

local function run(event, touch)
  if recSwitch then
    if getSwitchValue(recSwitch) then R.run() else R.background() end
    if R.file() ~= recName then                       -- started or stopped: refresh the list
      recName = R.file()
      if view == "list" and not job then loadList() end
    end
  end
  if not job and view == "list" and tab == 1 then job = finish() end
  if job and job() then job = nil end
  btn = {}
  if view == "replay" then
    header(F.fl.when, string.sub(F.fl.model, 1, 14))
    drawReplay()
  elseif view == "report" then
    header("REPORT  " .. F.fl.when, string.sub(F.fl.model, 1, 14))
    drawReport()
  else
    header(TABS[tab], tab == 1 and #flights > 0 and ("TOTAL " .. #flights) or tab == 4 and VER or nil)
    if tab == 1 then drawList() elseif tab == 2 then drawLive()
    elseif tab == 3 then drawBird() else drawSetup() end
    local w = W // 4
    for i = 1, 4 do
      button((i-1)*w, BOT, i < 4 and w - 2 or W - 3*w, TAB, TABS[i], i == tab and C.org or C.panel,
             function() goTab(i) end, i == tab and C.bg or C.txt)
    end
  end
  local rec = getShmVar(S.SHM) or 0
  if rec ~= 0 then
    lcd.drawFilledRectangle(W - 104, 0, 104, TOP - 4, C.red)
    lcd.drawText(W - 52, (TOP-4)//2, rec > 0 and "REC " .. U.time(getTime() - rec) or "SD ERROR", CENTER + VCENTER + C.txt)
  end
  if ask then drawAsk() end
  if updated then
    lcd.drawFilledRectangle(40, H//2 - 40, W - 80, 80, C.org)
    lcd.drawText(W//2, H//2 - 14, "UPDATED TO " .. VER, CENTER + VCENTER + C.bg)
    lcd.drawText(W//2, H//2 + 14, "Turn the radio off and on once  (tap to close)", CENTER + VCENTER + C.bg)
  end
  if note then
    lcd.drawFilledRectangle(60, H//2 - 22, W - 120, 44, C.red)
    lcd.drawText(W//2, H//2, note, CENTER + VCENTER + C.txt)
    if getTime() - noteT > 200 then note = nil end
  end

  if touch and Z ~= 1 then
    touch = { x = touch.x / Z, y = touch.y / Z, startY = touch.startY and touch.startY / Z, slideY = touch.slideY and touch.slideY / Z }
  end
  if ask then
    if event == EVT_TOUCH_TAP and touch then
      for _, b in ipairs(btn) do
        if touch.x >= b[1] and touch.x < b[1]+b[3] and touch.y >= b[2] and touch.y < b[2]+b[4] then b[5]() break end
      end
    elseif event == EVT_VIRTUAL_ENTER then deleteFlight()
    elseif event == EVT_VIRTUAL_EXIT then ask = nil end
    return 0
  end
  if updated and (event == EVT_TOUCH_TAP or event == EVT_VIRTUAL_ENTER or event == EVT_VIRTUAL_EXIT) then
    updated = false            -- read: give the screen back
    return 0
  end
  if event == EVT_TOUCH_TAP and touch then
    for _, b in ipairs(btn) do
      if touch.x >= b[1] and touch.x < b[1]+b[3] and touch.y >= b[2] and touch.y < b[2]+b[4] then b[5]() return 0 end
    end
  end
  if touch and view == "replay" and F and F.tl and (event == EVT_TOUCH_SLIDE or event == EVT_TOUCH_FIRST or event == EVT_TOUCH_TAP) then
    local t = F.tl
    local y0 = touch.startY or touch.y
    if y0 >= t[2] - 8 and y0 <= t[2] + t[4] + 6 then jump(math.floor(F.len * (touch.x - t[1]) / t[3])) end
  elseif touch and event == EVT_TOUCH_SLIDE and view == "list" and tab == 1 then
    setup.acc = (setup.acc or 0) - (touch.slideY or 0)
    while math.abs(setup.acc) >= ROWH do
      local d = setup.acc > 0 and 1 or -1
      setup.acc = setup.acc - d * ROWH
      step(d)
    end
  end

  if EVT_VIRTUAL_ENTER_LONG and event == EVT_VIRTUAL_ENTER_LONG and view == "list" and tab == 1 then
    killEvents(event)              -- its release must not answer the question
    askDelete(flights[sel])
  elseif event == EVT_VIRTUAL_NEXT then step(1)
  elseif event == EVT_VIRTUAL_PREV then step(-1)
  elseif view == "replay" and event == EVT_VIRTUAL_NEXT_PAGE then toMark(1)
  elseif view == "replay" and event == EVT_VIRTUAL_PREV_PAGE then toMark(-1)
  elseif event == EVT_VIRTUAL_NEXT_PAGE and view == "list" then goTab(tab % 4 + 1)
  elseif event == EVT_VIRTUAL_PREV_PAGE and view == "list" then goTab((tab - 2) % 4 + 1)
  elseif event == EVT_VIRTUAL_ENTER then
    if view == "replay" then
      if not F.play and F.pos >= F.len then jump(0) end
      F.play = not F.play
    elseif view == "list" and tab == 1 and flights[sel] then openFlight(flights[sel])
    elseif view == "list" and tab == 4 then register() end
  elseif event == EVT_VIRTUAL_EXIT then
    if view ~= "list" then closeFlight() view = "list" else R.close() return 1 end
  end
  return 0
end

return { init = init, run = run }
