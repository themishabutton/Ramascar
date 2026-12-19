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
local s=Sim.new(map,{seed=23,tribes=0,nations=false,max_humans=3})
local us=s:add_human("p1","Us")
local v=s:add_human("p2","Texas")
local other=s:add_human("p3","Other")
local left, pocket
local visited=buffer.create(map.N)
for k=0,map.land_count-1 do
 local t=buffer.readi32(map.land_list,k*4)
 if not left and t%map.W<map.W-2 and map:is_land(t+1) and map:is_land(t+2) then left=t end
 if buffer.readu8(visited,t)==0 then
  local todo={t}
  buffer.writeu8(visited,t,1)
  local j=1
  while j<=#todo do
   local f=todo[j] j+=1
   for _,u in {f-1,f+1,f-map.W,f+map.W} do
    if u>=0 and u<map.N and math.abs(u%map.W-f%map.W)<=1 and map:is_land(u) and buffer.readu8(visited,u)==0 then
     buffer.writeu8(visited,u,1) table.insert(todo,u)
    end
   end
  end
  if #todo<60 and not table.find(todo,left) then pocket=todo end
 end
 if pocket and left then break end
end
assert(pocket and left)
print("island",pocket[1],#pocket,"mainland",left,map.k_lin)
for _,i in {us,v,other} do s.o_spawned[i]=1 end
s:conquer(left,us,nil) s:conquer(left+1,v,nil) for _,u in pocket do s:conquer(u,v,nil) end
s.o_troops[v]=7150 s.o_gold[v]=5000
s:_annex(v,us)
s:_process_eliminations()
local function counts()
 local con,dead,msg=0,0,0
 for _,e in s.d_ev do
  if e[1]==Ev.CONQUEST then con+=1 end
  if e[1]==Ev.OWNER_OUT then dead+=1 end
  if e[1]==Ev.MSG and e[2]==us and e[4]=="You eliminated Texas" then msg+=1 end
 end
 print("tiles",s.o_tiles[v],"alive",s.o_alive[v],"troops",s.o_troops[v],"conquests",con,"eliminations",dead,"notices",msg)
 return con,dead,msg
end
counts()
local a,b,c=counts()
assert(a==1 and b==1 and c==1 and s.o_tiles[v]==0 and s.o_alive[v]==0 and s.o_troops[v]==0)
for _,u in pocket do assert(buffer.readi32(s.owner,u*4)==us) end
s:_process_eliminations()
a,b,c=counts()
assert(a==1 and b==1 and c==1)
-- Adjacent to an unrelated owner, plus one neutral-only enclave.
local function findFree()
 for i=0,map.land_count-1 do
  local t=buffer.readi32(map.land_list,i*4)
  if t>map.W*5 and t%map.W>5 and t%map.W<map.W-6 and map:is_land(t+1) and buffer.readi32(s.owner,t*4)==0 and buffer.readi32(s.owner,(t+1)*4)==0 then return t end
 end
 error("no test land")
end
local t=findFree()
s:conquer(t,other,nil)
s:conquer(t+1,v,nil)
s.o_alive[v]=1 s.d_ev={} s._conquest_sent[v]=nil
s:_annex(v,us)
s:_process_eliminations()
a,b,c=counts()
assert(buffer.readi32(s.owner,(t+1)*4)==other and s.o_killer[v]==us and c==1)
local u=buffer.readi32(map.land_list,(map.land_count-10)*4)
s:conquer(u,v,nil)
s.o_alive[v]=1 s.d_ev={} s._conquest_sent[v]=nil
s:_annex(v,us)
s:_process_eliminations()
a,b,c=counts()
assert(s.o_tiles[v]==0 and b==1 and c==1)
print("Island, adjacent third-party, isolated pocket OK")
-- Full attack on a victim with exactly one land tile and no detached territory.
local g=Sim.new(map,{seed=17,tribes=0,nations=false,max_humans=2})
local me=g:add_human("a","Me")
local target=g:add_human("b","Quebec")
g.o_spawned[me]=1 g.o_spawned[target]=1
g:conquer(left,me,nil) g:conquer(left+1,target,nil)
g:_start_playing()
g.o_troops[target]=10 g.o_troops[me]=80000
local mirror=loadmod(root.Core.GameState).new(map)
mirror:load_snapshot(g:snapshot())
mirror.local_owner=me
local seen,out,notice=0,0,0
mirror.owner_eliminated:Connect(function(id,killer)
 assert(id==target and killer==me)
 out+=1
end)
mirror.conquest:Connect(function(k,v) assert(k==me and v==target) seen+=1 end)
mirror.message:Connect(function(_,_,txt) if txt=="You eliminated Quebec" then notice+=1 end end)
g.d_tiles={} g.d_ev={}
local sess=session.new({now=os.clock,display_name=function()return "Me" end,warn=print,require_core=function(n)return loadmod(root.Core[n]) end})
sess.state=mirror sess.mode=session.MODE_SOLO sess._sim=g sess._step_spent=0
g:start_attack(me,target,60000)
for tick=1,50 do
 local d=g:step()
 sess:_step_done({ok=true,result=d},g)
 if g.o_alive[target]==0 then break end
end
local o=mirror:get_owner(target)
print("One-tile attack: sim tiles, client tiles, client alive, awarded, eliminated, notified",g.o_tiles[target],o.tiles,o.alive,seen,out,notice)
assert(g.o_tiles[target]==0 and o.tiles==0 and o.alive==false and out==1 and notice==1 and seen==1)
local line=env.workspace:GetAttribute("MapCheck")
assert(line and string.find(line,"out=1 mine=1 notices=1 awards=1 mismatch=0 aliveEmpty=0 stillAliveAfterConquest=0",1,true),tostring(line))
