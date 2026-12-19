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
local defs=loadmod(root.Core.Defs)
local map=World.get("world")
print('Map',map.W,map.H,map.land_count)
local ses=session.new({now=os.clock,display_name=function() return "QA" end,warn=print,require_core=function(n) return loadmod(root.Core[n]) end})
ses.threaded=false
ses:start_solo(1,"world")
local s=assert(ses:local_sim())
local id=ses.state.local_owner
print('Solo',s.nation_count,s.tribe_count,id)
assert(id>0)
for i=0,map.N-1,79 do
 if map:is_land(i) and s:_intent_spawn(id,i) then break end
end
for i=1,100 do ses:process(0.1) end
print(s.tick,s.phase,s.o_spawned[id],s.o_tiles[id],ses.state.tick)
assert(s.o_spawned[id]==1 and s.phase==defs.PHASE_PLAYING)
assert(err==0)
for _,name in {"Africa","Asia","Europe","NorthAmerica","SouthAmerica"} do
 local t=loadmod(server.MapData[name])
 World.put_data(t.id,t)
 local w=World.get(t.id)
 print(t.id,w.W,w.H,w.land_count)
 assert(w.land_count>0)
 World.release(t.id)
end
local server=loadmod(server.MatchServer)
local simmod=loadmod(root.Core.Sim)
local clock=0
local clients,receive={},{}
local m=server.new({
 make_sim=function(config) return simmod.new(map,config) end,
 peers=function() return {1,2} end,
 now_ms=function() return math.floor(1000*clock) end,
 seed=function() return 42 end,log=print,
 send=function(peer,op,...) receive[peer](op,...) end
})
for i=1,2 do
 local name="QA"..i
 local env={now=function() return clock end,display_name=function() return name end,warn=print,require_core=function(n) return loadmod(root.Core[n]) end}
 env.net={connected=true,listen=function(cb) receive[i]=cb end,send=function(op,...) m:on_client(i,{name=name,uid=tostring(i)},op,...) end}
 local c=session.new(env)
 clients[i]=c
 c.threaded=false
end
for tick=1,1200 do
 clock+=0.1
 m:process(0.1)
 for i,c in clients do
  c:process(0.1)
  if tick==20 then assert(c:multiplayer_available());c:join_multiplayer() end
 end
 local s=m:sim()
 if s and s.tick==10 then
  for i,c in clients do
   local start=math.floor(i*map.N/3)
   for k=start,map.N do
    if s:claimable(k) and buffer.readi32(s.owner,k*4)==0 then c:send_intent({type="spawn",tile=k}) break end
   end
  end
 end
 if s and s.tick>=300 then break end
end
local s=assert(m:sim())
print(m:stage(),s.tick,m._step_failures,m:participant_count())
for i,c in clients do
 local id=c.state.local_owner
 local diff=0
 for k=0,map.N-1 do if buffer.readi32(s.owner,k*4)~=c.state:tile_owner(k) then diff+=1 end end
 print(i,id,c.state.tick,s.o_spawned[id],s.o_tiles[id],diff)
 assert(diff==0 and s.tick>=300 and s.tick==c.state.tick and s.o_spawned[id]==1)
end
