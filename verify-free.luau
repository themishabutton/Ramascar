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
local Sim=loadmod(root.Core.Sim)
local Ev=loadmod(root.Core.Ev)
assert(err==0)
local P=loadmod(server.Purchases)
local p={}
P.configure(function() end)
P.load(p)
local inv=P.inventory(p)
local C=loadmod(root.Data.Cosmetics)
local balls=loadmod(root.Assets.CountryballFlags).balls
local total,flags,skins,missing=0,0,0,0
for _,group in {C.all(),C.exclusives(),C.generals(),C.shop_items()} do
 for _,item in group do
  total+=1
  assert(table.find(inv.owned,item.id) and #item.id<=40,item.id)
  assert(P.equip(p,item.kind,item.id))
  assert(P.equipped(p)[item.kind]==item.id)
  if item.kind=='flag' then
   flags+=1
   if not item.shop and not balls[item.code] then missing+=1 end
  else skins+=1 end
 end
end
assert(total==#inv.owned and not P.equip(p,'flag','bogus') and not P.equip(p,'other',false))
assert(P.equip(p,'skin',false) and P.equipped(p).skin==nil)
print(flags,'flags',skins,'skins',missing,'unmatched ball codes')
local net=loadmod(root.Net.Protocol)
local UI=loadmod(client.UI.UIRules)
local sim=Sim.new(map,{seed=17,tribes=0,nations=false,max_humans=2})
local a=sim:add_human("a","Me")
local b=sim:add_human("b","P2")
local state=loadmod(root.Core.GameState).new(map)
local ui=UI.new({state=state,me=function() return a end})
assert(#UI.ARSENAL==1 and not ui:arsenal_locked("reinforce"))
sim:set_unlocks(a,defs.UNLOCK_ALL)
for key,bit in defs.UNLOCK do assert(sim:has_unlock(a,bit)==(key=="reinforce"),key) end
sim:set_unlocks(a,0)
sim.o_cap[a]=1000
sim.o_troops[a]=1000
sim.o_gold[a]=10000000
assert(not sim:reinforce(a))
for i=1,13 do
 local cost=math.min(i*100000,1000000)
 assert(ui:cost("reinforce")==cost)
 sim.o_troops[a]=if i==3 then 950 else 100
 sim.o_gold[a]=cost-1
 assert(not sim:reinforce(a) and sim.o_reinforce_uses[a]==i-1)
 sim.o_gold[a]=cost+42
 table.clear(sim.d_ev)
 assert(sim:reinforce(a) and sim.o_gold[a]==42)
 assert(sim.o_troops[a]==(if i==3 then 1000 else 300))
 local packet=net.encode_delta({t=sim.tick,ev=sim.d_ev})
 state:apply_delta(net.decode_delta(packet))
 assert(state.reinforce_uses[a]==i and state.reinforce_ready[a]==sim.tick+300)
 sim.o_gold[a]=5000000
 sim.o_troops[a]=0
 sim.tick+=299
 assert(not sim:reinforce(a) and sim.o_gold[a]==5000000)
 if i==4 then
  state:load_snapshot(net.decode_snapshot(net.encode_snapshot(sim:snapshot())))
  assert(ui:cost('reinforce')==500000 and state.reinforce_ready[a]==sim.tick+1)
 end
 sim.tick+=1
end
assert(sim.o_reinforce_uses[b]==0)
print('13 charges, cooldown, cap, insufficient gold, UI, other player, delta & snapshot OK')
local party=loadmod(server.Party).new({send=function()end,now=function()return 10 end})
local captain={UserId=1,Name='P1',Parent=true}
for i=2,4 do
 local guest={UserId=i,Name='guest',Parent=true}
 assert(party:invite(captain,guest))
 assert(party:accept(guest,1))
end
assert(#party:members(captain)==4 and not party:invite(captain,{UserId=5,Name='other'}))
local tray=loadmod(client.UI.TrayFit)
for w=460,1150 do
 local fit=tray.fit(w,11,0)
 local count=if fit.two_rows then 7 else 11
 assert(fit.slot_w*count+fit.sep*(count-1)+tray.CHROME<=w)
end
local match=loadmod(server.MatchServer)
local fake={_participants={[p]={owner=1,uid="1"}},deps={cosmetics_of=function()return {flag="flag_ch"} end}}
assert(match.cosmetics_map(fake)[1].ball=="ch")
assert(session._own_ball({inventory={equipped={flag='flag_ch'}}},{})=='ch')
print('Party invitations & limit, phone widths and solo/multiplayer selected ball OK')
