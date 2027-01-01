-- Log rows have a fixed length, survive a round trip and carry highlights.
local S = loadfile("sdcard-color/SCRIPTS/TOOLS/AERORUSH/stats.lua")()
assert(#S.HEADER == S.HLEN)
local st = S.new()
for i = 0, 99 do
  local r = S.row("2027-01-01", 360000 + i * 5, i, -i, 1024, -1024, i == 50 and 6 or 2, 99, 16.5, nil, nil)
  assert(#r == S.RLEN, "row length " .. #r)
  local t, rud, ele, thr, ail, mode, lq, bat, mark = S.parse(r)
  assert(t == 360000 + i * 5 and rud == i and ele == -i and thr == 1024 and ail == -1024)
  assert(mode == 2 and lq == 99 and bat == 16.5 and mark == (i == 50))
  S.add(st, i > 0 and 5 or 0, rud, ele, thr, ail, lq, bat, mark)
end
local file, q = S.unline(S.line("AR_x_20270101-100000.csv", st))
assert(file == "AR_x_20270101-100000.csv" and q.dur == 495 and #q.marks == 1 and q.marks[1] == 250)
assert(S.parse("garbage") == nil and S.unline("broken|line") == nil)
print("stats ok")
