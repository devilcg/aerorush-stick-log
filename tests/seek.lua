-- extracts seekTo and checks against linear search on a log with a 5 min gap + midnight wrap
local S=loadfile("sdcard-color/SCRIPTS/TOOLS/AERORUSH/stats.lua")()
local src=io.open("sdcard-color/SCRIPTS/TOOLS/AERORUSH/app.lua"):read("a")
local a=src:find("local function rel(t)",1,true); local b=src:find("local function jump(pos)",1,true)
local rows,t={},8640000-3000
for i=0,5999 do rows[i]=t%8640000; t=t+5; if i==2000 then t=t+30000 end end
F={n=6000,k=0,t0=rows[0]}; reads=0
function rowAt(k) reads=reads+1 return rows[k],k,0,0,0,2 end
local seek=load(src:sub(a,b-1).." return seekTo")()
math.randomseed(1); local worst=0
local function chk(p) reads=0 seek(p) worst=math.max(worst,reads)
 local d=function(k) return (rows[k]-F.t0)%8640000 end
 assert(d(F.k)<=p and (F.k==5999 or d(F.k+1)>p),"wrong row at "..p) end
for p=0,60000,5 do chk(p) end
for i=1,20000 do chk(math.random(0,60000)) end
print("seek ok, max reads per frame",worst)
