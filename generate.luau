local r=require("@lune/roblox")
local f=require("@lune/fs")
local l=require("@lune/luau")
local serde=require("@lune/serde")
local place=r.deserializePlace(f.readFile("Ramascar-02.rbxlx"))
local function method(t,k,fn) r.implementMethod(t,k,fn) end
method("Instance","WaitForChild",function(self,n)
 local x=self:FindFirstChild(n)
 if not x then error("MISSING "..self:GetFullName().."."..n) end
 return x
end)
method("EncodingService","CompressBuffer",function(self,b) return buffer.fromstring(serde.compress("zstd",buffer.tostring(b))) end)
method("EncodingService","DecompressBuffer",function(self,b) return buffer.fromstring(serde.decompress("zstd",buffer.tostring(b))) end)
method("RunService","IsStudio",function() return true end)
method("RunService","IsServer",function() return false end)
method("RunService","IsClient",function() return true end)
place.GameId=0
r.implementProperty("Players","PlayerAdded",function() return {Connect=function()end} end)
method("Players","GetPlayers",function() return {} end)
local env=table.clone(r)
env.game=place env.workspace=place:GetService("Workspace")
env.task={spawn=function() end, defer=function() end, delay=function() end}
env.TweenInfo={new=function(...) return {...} end}
local loaded,stack={},{}
local function loadmod(inst)
 assert(typeof(inst)=="Instance" and inst:IsA("ModuleScript"),tostring(inst))
 local key=inst:GetFullName()
 if loaded[key] then return loaded[key] end
 if stack[key] then error("CYCLE "..key) end
 stack[key]=true
 local e=table.clone(env)
 e.script=inst
 local func=l.load(inst.Source,{debugName=key,environment=e,injectGlobals=true})
 local ok,ret=pcall(func)
 stack[key]=nil
 if not ok then error(key.." => "..tostring(ret),0) end
 loaded[key]=ret
 return ret
end
env.require=loadmod
local n=0
local err=0
for _,m in place:GetDescendants() do
 if m:IsA('ModuleScript') then
  local ok,v=pcall(loadmod,m)
  if ok then n+=1 else err+=1 print("ERROR",string.sub(tostring(v),1,390)) end
 end
end
print(n,"modules loaded",err,"errors")
local root=place.ReplicatedStorage.Airfront
local client=place.StarterPlayer.StarterPlayerScripts.AirfrontClient
local server=place.ServerScriptService.AirfrontServer
local World=loadmod(root.Core.WorldMap)
local session=loadmod(client.Session)
local function paint(name,w,h,pixel)
 local b=buffer.create(4*w*h)
 for y=0,h-1 do for x=0,w-1 do
  buffer.writeu32(b,(y*w+x)*4,pixel(x,y) or 0)
 end end
 f.writeFile(".art/"..name.."."..w.."."..h,serde.compress("zstd",buffer.tostring(b)))
end
local function thumb(m)
 local w,h=256,math.min(280,math.round(256*m.H/m.W))
 paint("map_"..m.id,w,h,function(x,y)
  local i=math.floor(x*m.W/w)+math.floor(y*m.H/h)*m.W
  if m:is_land(i) then
   return if i>=m.W and m:is_land(i-m.W) then 0xff9cd8bd else 0xffd4f6ee
  end
  return 0xff5e3922
 end)
end
thumb(World.get("world"))
for _,name in {"Africa","Asia","Europe","NorthAmerica","SouthAmerica"} do
 local t=loadmod(server.MapData[name])
 World.put_data(t.id,t)
 thumb(World.get(t.id))
 World.release(t.id)
end
for _,k in {"h","v","tl","tr","bl","br"} do
 paint("rail_"..k,16,16,function(x,y)
  if k=="v" then x,y=y,x end
  if #k==2 then
   if k:sub(1,1)=="b" then y=15-y end
   if k:sub(2)=="r" then x=15-x end
   y=math.floor(math.sqrt(x*x+y*y))
  end
  if y==4 or y==11 then return 0xffffffff end
  if x%8<3 and y>=2 and y<=13 then return 0xbbffffff end
 end)
end
for count=2,8 do
 -- One scalable ring segment. Transparent pixels outside its arc.
 for _,kind in {"fill","line"} do
  paint("wedge_"..count.."_"..kind,160,84,function(x,y)
   local dx,dy=x-79.5,79.5-y
   local d=math.sqrt(dx*dx+dy*dy)
   local edge=math.min(79-d,d-30,(math.pi/count-math.abs(math.atan2(dx,dy))-.018)*d)
   if edge>=0 and (kind=="fill" or edge<=1.3) then return 0xffffffff end
  end)
 end
end
