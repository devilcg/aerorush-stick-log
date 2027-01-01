-- AERORUSH Stick Log: file format and flight statistics.
-- Shared by the recorder, the tool and the widget. No lcd calls in here.
local M = {}

M.DIR   = "/LOGS"
M.INDEX = "/SCRIPTS/TOOLS/AERORUSH/flights.txt"
M.MARK  = "/SCRIPTS/TOOLS/AERORUSH/mark.txt"   -- name of the highlight switch
M.SHM   = 16   -- shared variable: 0 = idle, -1 = storage error, else getTime() of record start

-- Column names follow EdgeTX's own log (Date,Time,Rud,Ele,Thr,Ail) so other
-- log tools can open the file. Every row has the same length: replay can seek.
-- Mode is the stick mode 1-4; 5-8 is the same plus a highlight pressed at that moment.
M.HEADER = "Date,Time,Rud,Ele,Thr,Ail,Mode,RQly,RxBt,Alt,GSpd\n"
M.HLEN   = #M.HEADER
M.RLEN   = 10+1 + 12+1 + 4*6 + 2 + 5 + 7 + 8 + 7
local ROW = "%s,%02d:%02d:%02d.%02d0,%5d,%5d,%5d,%5d,%d,%s,%s,%s,%s\n"

function M.row(date, cs, r, e, t, a, mode, lq, bat, alt, spd)
  local s = cs // 100
  return string.format(ROW, date, (s // 3600) % 24, (s // 60) % 60, s % 60, cs % 100,
    r, e, t, a, mode,
    lq  and string.format("%4d", math.min(math.floor(lq), 9999)) or "    ",
    bat and string.format("%6.2f", bat) or "      ",
    alt and string.format("%7.1f", alt) or "       ",
    spd and string.format("%6.1f", spd) or "      ")
end

function M.parse(s)
  if not s or #s < M.RLEN then return nil end
  local h, m, c, d = tonumber(string.sub(s,12,13)), tonumber(string.sub(s,15,16)),
                     tonumber(string.sub(s,18,19)), tonumber(string.sub(s,21,22))
  local r, e = tonumber(string.sub(s,25,29)), tonumber(string.sub(s,31,35))
  local t, a = tonumber(string.sub(s,37,41)), tonumber(string.sub(s,43,47))
  if not (h and m and c and d and r and e and t and a) then return nil end
  local md = tonumber(string.sub(s,49,49)) or 2
  return ((h*60 + m)*60 + c)*100 + d, r, e, t, a,
         (md - 1) % 4 + 1, tonumber(string.sub(s,51,54)), tonumber(string.sub(s,56,61)), md > 4
end

function M.new()
  return { n=0, dur=0, sum={0,0,0,0}, pk={0,0,0,0}, full=0, trav=0, marks={} }
end

-- cs: centiseconds since the previous sample. Order of v: thr, rud, ele, ail.
function M.add(S, cs, r, e, t, a, lq, bat, mark)
  local th = (t + 1024) / 20.48
  local v = { th, math.abs(r)/10.24, math.abs(e)/10.24, math.abs(a)/10.24 }
  S.n = S.n + 1
  S.dur = S.dur + cs
  if mark and #S.marks < 30 then S.marks[#S.marks+1] = math.floor(S.dur) end
  for i = 1, 4 do
    S.sum[i] = S.sum[i] + v[i]
    if v[i] > S.pk[i] then S.pk[i] = v[i] end
  end
  if th >= 95 and cs <= 50 then S.full = S.full + cs end
  if S.lr and cs <= 50 then
    S.trav = S.trav + (math.abs(r-S.lr) + math.abs(e-S.le) + math.abs(a-S.la)) / 20.48
  end
  S.lr, S.le, S.la = r, e, a
  if lq  and lq  > 0 and (not S.lq  or lq  < S.lq)  then S.lq  = lq  end
  if bat and bat > 1 and (not S.bat or bat < S.bat) then S.bat = bat end
end

local function f0(x) return string.format("%d", math.floor(x + 0.5)) end

function M.line(name, S)
  local n = math.max(S.n, 1)
  return table.concat({ name, f0(S.dur), f0(S.n),
    f0(S.sum[1]/n), f0(S.sum[2]/n), f0(S.sum[3]/n), f0(S.sum[4]/n),
    f0(S.pk[1]), f0(S.pk[2]), f0(S.pk[3]), f0(S.pk[4]),
    f0(S.full), f0(S.trav), f0(S.lq or -1), string.format("%.2f", S.bat or -1),
    #S.marks > 0 and table.concat(S.marks, ",") or nil }, "|") .. "\n"
end

function M.unline(s)
  local p = {}
  for w in string.gmatch(s, "[^|]+") do p[#p+1] = w end
  if #p < 15 then return nil end
  local q = {}
  for i = 2, 15 do q[i] = tonumber(p[i]) if not q[i] then return nil end end
  local mk = {}
  for w in string.gmatch(p[16] or "", "%d+") do mk[#mk+1] = tonumber(w) end
  return p[1], { marks=mk, dur=q[2], n=q[3], avg={q[4],q[5],q[6],q[7]}, pk={q[8],q[9],q[10],q[11]},
                 full=q[12], trav=q[13], lq=q[14] >= 0 and q[14] or nil, bat=q[15] >= 0 and q[15] or nil }
end

-- The highlight switch: its position name, or nil
function M.mark()
  local f = io.open(M.MARK, "r")
  if not f then return nil end
  local n = io.read(f, 16)
  io.close(f)
  return n and #n > 0 and n or nil
end

function M.append(path, text)
  local f = io.open(path, "a")
  if not f then return false end
  local ok = io.write(f, text)
  io.close(f)
  return ok and true or false
end

-- Total flight time (centiseconds) -> level, progress 0..1, minutes to next level
function M.level(cs)
  local min, lv = cs / 6000, 1
  while min >= 5 * (lv + 1) * lv do lv = lv + 1 end
  local a, b = 5 * lv * (lv - 1), 5 * (lv + 1) * lv
  return lv, (min - a) / (b - a), b - min
end

return M
