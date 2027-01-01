-- AERORUSH Stick Log recorder.
-- Special Function: Lua Script > arrec, Repeat ON. Records while the switch is on.
-- EdgeTX halts function scripts while a tool is open. The AERORUSH tool therefore runs
-- its own copy of this recorder meanwhile; each side closes its file at the handover.
-- EdgeTX runs function scripts every 50 ms at best. Measured on a real T22 it is
-- 60-80 ms, because drawing the screen shares the same task. Rows carry true times.
local S = loadScript("/SCRIPTS/TOOLS/AERORUSH/stats.lua", "tx")()
local FLUSH = 48            -- rows per write, 3-4 s. On a real T22 a write now and then blocks
                            -- the radio's screen task for 0.7-0.9 s, so write seldom.
local on, failed = false, false
local buf, st, path, name, date, cs0, t0, last, mode
local ids
local hl, held, marked         -- highlight switch, its last state, press not yet written

local function sensor(n)
  local i = getFieldInfo(n)
  return i and i.id or nil
end

-- Telemetry value, or nil when the sensor is missing or its signal is lost.
-- getValue() returns 0 in that case, which would look like a real reading.
local function read(id)
  if not id then return nil end
  local v, current = getSourceValue(id)
  if type(v) ~= "number" or not current then return nil end
  return v
end

-- Sensors are discovered when the receiver powers up, often after record start.
local function findSensors()
  ids.lq  = ids.lq  or sensor("RQly")
  ids.bat = ids.bat or sensor("RxBt")
  ids.alt = ids.alt or sensor("Alt")
  ids.spd = ids.spd or sensor("GSpd")
end

local function flush()
  if #buf == 0 then return true end
  local text = table.concat(buf)
  if not fstat(path) then text = S.HEADER .. text end     -- deleted in the tool meanwhile
  local ok = S.append(path, text)
  buf = {}
  return ok
end

-- Storage full or not writable: stop, warn, and stay quiet until the switch is off.
-- What was written so far stays readable; the tool rebuilds its report.
local function fail()
  on, failed = false, true
  setShmVar(S.SHM, -1)
  playTone(300, 400, 100)
  playTone(300, 400, 0)
end

local function newMark()
  local n = S.mark()
  hl = n and getSwitchIndex(n)
  held, marked = true, false         -- a switch that is already on is not a press
end

local function start(quiet)
  local d = getDateTime()
  local m = string.gsub(model.getInfo().name or "", "[^%w%-]", "_")
  if m == "" then m = "MODEL" end
  date = string.format("%04d-%02d-%02d", d.year, d.mon, d.day)
  -- Never write into an existing log: the switch can be flipped twice within a
  -- second, and a radio with an empty clock battery starts at the same time.
  local sec = ((d.hour*60 + d.min)*60 + d.sec)
  for i = 0, 200 do
    local x = (sec + i) % 86400
    name = string.format("AR_%s_%04d%02d%02d-%02d%02d%02d.csv", m, d.year, d.mon, d.day, x // 3600, x // 60 % 60, x % 60)
    path = S.DIR .. "/" .. name
    if not fstat(path) then break end
  end
  t0 = getTime()
  last = t0
  cs0 = ((d.hour*60 + d.min)*60 + d.sec) * 100
  mode = getStickMode and getStickMode() or 2
  ids = {}
  findSensors()
  buf, st = {}, S.new()
  newMark()
  on = true
  if not S.append(path, S.HEADER) then return fail() end
  setShmVar(S.SHM, t0)
  if quiet then return end
  playTone(1400, 80, 40)
  playTone(1900, 80, 0)
end

local function sample()
  local t = getTime()
  if hl then
    local v = getSwitchValue(hl)
    if v and not held then marked = true playTone(2400, 70, 0) end
    held = v
  end
  if t - last < 3 and st.n > 0 then return end
  local r, e, th, a = getValue("rud"), getValue("ele"), getValue("thr"), getValue("ail")
  local lq, bat = read(ids.lq), read(ids.bat)
  buf[#buf+1] = S.row(date, cs0 + t - t0, r, e, th, a, marked and mode + 4 or mode, lq, bat, read(ids.alt), read(ids.spd))
  S.add(st, t - last, r, e, th, a, lq, bat, marked)
  marked = false
  last = t
  if #buf >= FLUSH then
    findSensors()
    if not flush() then fail() end
  end
end

local function stop(quiet)
  if not fstat(path) then                    -- deleted in the tool: let it go
    on = false
    setShmVar(S.SHM, 0)
    return
  end
  if not flush() then return fail() end      -- background() clears the flag
  on = false
  setShmVar(S.SHM, 0)
  if st.dur < 200 then      -- shorter than 2 s: a mis-flick, not a flight
    del(path)
    if not quiet then playTone(700, 120, 0) end
    return
  else
    S.append(S.INDEX, "\n" .. S.line(name, st))   -- own line even after a cut-off write
  end
  if quiet then return end
  playTone(1900, 80, 40)
  playTone(1200, 80, 0)
end

local function init()
  setShmVar(S.SHM, 0)
end

local function run()
  if failed then return end
  if on and getTime() - last > 200 then      -- back from a tool: a new file, not a hole
    stop(true)
    if not failed then start(true) end
  end
  if not on and not failed then start() end
  if on then
    if getShmVar(S.SHM) == 0 then setShmVar(S.SHM, t0) end    -- cleared by a short tool visit
    sample()
  end
end

local function background()
  if on then
    stop(getTime() - last > 200)   -- quiet if the tool already told.
                                   -- A failure stays visible until the switch is used again
  end
  failed = false
end

return { init = init, run = run, background = background,
  -- for the tool
  newMark = newMark,
  take = function() if not on and not failed then start(true) end end,
  close = function() if on then stop(true) end end,
  file = function() return on and name or nil end }
