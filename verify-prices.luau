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
local core=place.ReplicatedStorage.Airfront.Core
local Sim=loadmod(core.Sim)
local D=loadmod(core.Defs)
local R=loadmod(core.Rules)
local UI=loadmod(place.StarterPlayer.StarterPlayerScripts.AirfrontClient.UI.UIRules)
local p,f,c = D.S_PORT,D.S_FACTORY,D.S_CITY
local state={tick=0,structures={},units={},o_slevel=table.create(48,0),o_built=table.create(48,0)}
function state:struct_level_sum(id,k) return self.o_slevel[id*16+k] end
function state:built_count(id,k) return self.o_built[id*16+k] end
local ui=UI.new({state=state,me=function()return 1 end})
local cases=0
local function test(ports,factories,builtP,builtF)
 state.tick+=1 state.structures={}
 local function set(kind,level,built)
  state.o_slevel[16+kind]=level
  state.o_built[16+kind]=built
  if level>0 then table.insert(state.structures,{kind=kind,level=level,owner=1,active_tick=0}) end
 end
 set(p,ports,builtP) set(f,factories,builtF) set(c,0,0)
 ui:recount()
 local function check(label,kind,count)
  local price=({125000,250000,500000,1000000})[math.min(count,3)+1]
  assert(R.build_cost_kind(kind,Sim.cost_count(state,1,kind))==price,label.." server")
  assert(R.cost_of(state,1,label)==price,label.." preview")
  assert(ui:cost(label)==price,label.." UI")
 end
 check("port",p,math.min(ports,builtP))
 check("factory",f,math.min(factories,builtF))
 check("city",c,0)
 cases+=1
end
for a=0,5 do for b=0,5 do test(a,b,a,b) end end
test(3,1,0,1) test(1,4,1,0) test(1,2,4,3) test(2,0,1,4)
print("PASS",cases,"economy cases with server, preview, build menu agreement")
