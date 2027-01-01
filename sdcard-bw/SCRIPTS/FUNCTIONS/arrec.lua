-- AERORUSH Stick Log recorder for black and white radios (128x64, 212x64).
-- Special Function: Lua Script > arrec, Repeat ON. Records while the switch is on.
-- One self-contained file, because these radios have about 128 KB of RAM in total.
-- Their Lua has no table library.
-- Same log format as the color version, so the video tool opens both.
-- While any tool is open EdgeTX unloads this script; it starts a new file afterwards.
local HEADER = "Date,Time,Rud,Ele,Thr,Ail,Mode,RQly,RxBt,Alt,GSpd\n"
local ROW = "%s,%02d:%02d:%02d.%02d0,%5d,%5d,%5d,%5d,%d,%s,%s,%s,%s\n"
local FLUSH = 24                   -- rows per write; lost if the radio is switched off
local on, failed = false, false
local buf, rows, path, date, cs0, t0, last, mode, ids
local hl, held, marked             -- highlight switch, its last state, press not yet written

local function append(list)
  local f = io.open(path, "a")
  if not f then return false end
  local ok = true
  for i = 1, #list do ok = ok and io.write(f, list[i]) end
  io.close(f)
  return ok and true or false
end

local function fail()              -- storage full or missing: warn once, wait for switch off
  on, failed = false, true
  playTone(300, 400, 100)
  playTone(300, 400, 0)
end

-- Value, or blanks when the sensor is missing or its signal is lost
local function read(key, label, fmt, blank)
  local id = ids[key]
  if not id then
    if rows % FLUSH == 0 then      -- sensors can appear after the start
      local i = getFieldInfo(label)
      ids[key] = i and i.id
    end
    return blank
  end
  local v, current = getSourceValue(id)
  if type(v) ~= "number" or not current then return blank end
  return string.format(fmt, v)
end

local function start()
  local d = getDateTime()
  local m = string.gsub(model.getInfo().name or "", "[^%w%-]", "_")
  if m == "" then m = "MODEL" end
  date = string.format("%04d-%02d-%02d", d.year, d.mon, d.day)
  local sec = (d.hour*60 + d.min)*60 + d.sec
  for i = 0, 99 do                 -- never write into an existing log
    local x = (sec + i) % 86400
    path = string.format("/LOGS/AR_%s_%04d%02d%02d-%02d%02d%02d.csv", m, d.year, d.mon, d.day,
      math.floor(x / 3600), math.floor(x / 60) % 60, x % 60)
    if not fstat(path) then break end
  end
  t0 = getTime()
  cs0, last, mode = sec * 100, t0 - 5, getStickMode and getStickMode() or 2
  if mode < 1 or mode > 4 then mode = 2 end
  buf, rows, ids = {}, 0, {}
  hl, held, marked = nil, true, false
  local f = io.open("/SCRIPTS/TOOLS/armark.txt", "r")
  if f then
    local n = io.read(f, 16)
    io.close(f)
    hl = n and #n > 0 and getSwitchIndex(n) or nil
  end
  on = true
  if not append({ HEADER }) then return fail() end
  playTone(1400, 80, 40)
  playTone(1900, 80, 0)
end

local function stop()
  on = false
  if #buf > 0 and not append(buf) then buf = {} return fail() end
  buf = {}
  if last - t0 < 200 then del(path) playTone(700, 120, 0) return end   -- under 2 s: not kept
  playTone(1900, 80, 40)
  playTone(1200, 80, 0)
end

local function run()
  if failed then return end
  if not on then start() if not on then return end end
  local t = getTime()
  if hl then
    local v = getSwitchValue(hl)
    if v and not held then marked = true playTone(2400, 70, 0) end
    held = v
  end
  if t - last < 3 then return end
  local cs = (cs0 + t - t0) % 8640000
  local s = math.floor(cs / 100)
  buf[#buf+1] = string.format(ROW, date, math.floor(s / 3600), math.floor(s / 60) % 60, s % 60, cs % 100,
    getValue("rud"), getValue("ele"), getValue("thr"), getValue("ail"), marked and mode + 4 or mode,
    read("lq", "RQly", "%4.0f", "    "), read("bat", "RxBt", "%6.2f", "      "),
    read("alt", "Alt", "%7.1f", "       "), read("spd", "GSpd", "%6.1f", "      "))
  last, marked, rows = t, false, rows + 1
  if #buf >= FLUSH then
    local full = buf
    buf = {}
    if not append(full) then fail() end
  end
end

local function background()
  if on then stop() else failed = false end
end

return { run = run, background = background }
