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
assert(err==0)
local ranks=loadmod(server.Rankings)
local defs=loadmod(root.Core.Defs)
local sim={o_spawned={1,1,1,1,0},o_bot={0,0,0,1,0},o_team={1,1,2,2,2},o_left={0,0,0,0,0},winner=1,winner_team=0,over_reason=defs.OVER_DOMINATION}
local roster={}
ranks.collect(roster,sim,{{owner=1,uid='91'},{owner=2,uid='92',spectator=true},{owner=4,uid='94'},{owner=5,uid='95'}})
assert(#ranks.winners(roster,sim)==0 and roster[92]==nil and roster[94]==nil and roster[95]==nil)
ranks.collect(roster,sim,{{owner=2,uid='92'}})
assert(#ranks.winners(roster,sim)==1 and ranks.winners(roster,sim)[1]==91)
sim.winner_team=1
assert(#ranks.winners(roster,sim)==0)
ranks.collect(roster,sim,{{owner=3,uid='93'}})
assert(#ranks.winners(roster,sim)==2)
sim.o_left[1]=1
assert(#ranks.winners(roster,sim)==1 and ranks.winners(roster,sim)[1]==92)
sim.over_reason=defs.OVER_ABANDONED
assert(#ranks.winners(roster,sim)==0)
local row=ranks.credit(nil,'a')
assert(ranks.credit(row,'a').points==30)
assert(ranks.credit(row,'b').points==60)
for i=1,80 do ranks.credit(row,tostring(i)) end
assert(#row.recent==64 and row.points==2460)
print("Roster, opposing humans, teams, abandonment, repeat writes OK")
local names=loadmod(client.Map.NameLayer)
local st={phase=defs.PHASE_PLAYING,owner=buffer.create(400),map={W=10},label_tile=function()return 88 end}
buffer.writei32(st.owner,88*4,2)
local t={1,1,72,30000,0}
assert(names.shrink(st,2,{tiles=3},t,1))
assert(t[1]==8.5 and t[3]<1 and t[5]==88)
local ctx=loadmod(client.UI.UICtx)
local order={ratio=.75,troop_floor=.20,my=function()return {troops=310000,max_troops=1500000}end,sent_log={}}
assert(ctx.order_ratio(order)==.75)
for _,kind in {'attack','boat'} do
 ctx.send(order,{type=kind,ratio=.75})
 assert(order.sent_log[#order.sent_log].intent.ratio==.75)
end
print("Stale label shrinks and relocates, land and sea orders retain selected percentage")
