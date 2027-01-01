package.path="";local now=1000;local sh=0;local cur=true;local calls
function getTime() return now end function getShmVar() return sh end function getStickMode() return 2 end
function getValue(n) return 0 end function getFieldInfo(n) return {id=5} end function getSourceValue() if cur==nil then return nil end return 97,cur end
function loadScript(p,m) assert(m=="tx") return assert(loadfile("sdcard-color"..p)) end
for _,k in ipairs{"CENTER","VCENTER","RIGHT","SMLSIZE","MIDSIZE","DBLSIZE","SOLID"} do _G[k]=0 end
lcd=setmetatable({RGB=function() return 0 end},{__index=function(_,k) return function(...) for i=1,select("#",...) do local v=select(i,...) assert(v~=nil,k.." nil arg") if type(v)=="number" then assert(v==v) end end if k=="drawText" then calls[#calls+1]=select(3,...) end end end})
for _,d in ipairs{{480,272},{480,320},{800,480}} do LCD_W,LCD_H=d[1],d[2]
 local W=dofile("sdcard-color/SCRIPTS/TOOLS/AERORUSH/widget.lua")
 for _,z in ipairs{{70,40},{180,60},{d[1]//2,d[2]//2},{d[1],d[2]}} do for _,s in ipairs{0,-1,500} do for _,c in ipairs{1,2,3} do
  if c==1 then cur=true elseif c==2 then cur=false else cur=nil end sh=s calls={} local w=W.create({w=z[1],h=z[2]},{}) for i=1,20 do now=now+5 W.refresh(w) end
  if d[1]==480 and d[2]==320 and z[1]==480 then print(s,c,calls[1],calls[2],calls[#calls]) end W.refresh(w,1,nil) end end end end print("widget ok")
