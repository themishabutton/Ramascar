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
-- Mock the single drawing call. Compare its raw RGBA buffers with hashes of the PNGs.
local count = 0
local deny = false
method("AssetService","CreateEditableImage",function(_,opts)
 if deny then return nil end
 count += 1
 return {size=opts.Size,WritePixelsBuffer=function(self,origin,size,pixels)
    assert(origin==r.Vector2.zero and size==self.size)
    assert(buffer.len(pixels)==size.X*size.Y*4)
    self.hash=serde.hash("sha256",buffer.tostring(pixels))
 end}
end)
env.Content={fromObject=function(v) return v end,none="nothing"}
local client=place.StarterPlayer.StarterPlayerScripts.AirfrontClient
local root=place.ReplicatedStorage.Airfront
local pack=loadmod(client.LocalImages)
local checks=serde.decode("json",f.readFile("design/checks.json"))
local dims={}
local label={}
for _,v in checks do
 local key="local:"..v.name
 assert(pack.set(label,key),key)
 assert(label.ImageContent.hash==v.sha256,key)
 dims[key]=label.ImageContent.size
 local other={}
 assert(pack.set(other,key) and other.ImageContent==label.ImageContent)
end
assert(count==61)
assert(pack.set(label,"rbxasset://textures/test") and label.Image=="rbxasset://textures/test")
assert(pack.set(label,"local:star") and count==61)
print("61/61 RGBA payloads and cache reuse verified")
assert(loadmod(client.UI.ChestView).IMAGE=="local:shop")
local theme=loadmod(client.UI.UITheme)
local icons=loadmod(root.Assets.RoEmpireIcons)
local n=0
for k,id in icons do
 if k=="rects" then continue end
 assert(theme.icon(k)==id and dims[id],k)
 local l={}
 theme.crop_icon(l,k)
 assert(l.ImageRectSize==r.Vector2.zero)
 n+=1
end
print(n,"UI icon bindings including aliases")
local cb=loadmod(client.Map.Countryball)
local flags=loadmod(root.Assets.CountryballFlags)
local img={}
local body={FindFirstChild=function()return img end}
local b={flag="",mood="",eyes={},drawn={},body=body,outline={}}
local total=0
for code,f in flags.balls do
 cb.set_flag(b,code)
 assert(img.Visible and b.body.BackgroundTransparency==1 and not b.outline.Enabled)
 local size=dims[flags.atlases[f.atlas]]
 assert(f.x+flags.size<=size.X and f.y+flags.size<=size.Y)
 total+=1
end
assert(total==258)
for mood,id in loadmod(root.Assets.Countryball).eyes do
 cb.set_mood(b,mood)
 assert(b.eyes.Visible and not b.drawn.Visible and b.eyes.ImageContent==pack.get(id).content)
end
local shop=loadmod(root.Assets.ShopFlags)
for _,it in shop.flags do
 local v=it.big_rect
 local sz=dims[shop.big[v[1]]]
 assert(v[2]+v[4]<=sz.X and v[3]+v[5]<=sz.Y,it.key)
end
local fx=loadmod(root.Assets.MapFx)
for _,row in fx do
 if type(row)=="table" then
 assert(row.x+row.w*row.frames<=dims[fx.id].X and row.y+row.h<=dims[fx.id].Y)
 end
end
local structures=loadmod(root.Assets.MapSprites).icons
assert(structures.cell*9==dims[structures.id].X and structures.cell==dims[structures.id].Y)
local previews=loadmod(root.Assets.ArsenalMaps)
for _,scene in previews.scenes do
 for _,pt in scene.frames do
 local edge=pt+previews.cell
 assert(edge.X<=dims[previews.id].X and edge.Y<=dims[previews.id].Y)
 end
end
print("258 flags, 7 faces, 9 structures, 30 shop cards, effect and preview bounds OK")
-- Force low-memory paths with a fresh module cache.
deny=true
loaded={}
local warnings=0
env.warn=function(...) warnings+=1 end
cb=loadmod(client.Map.Countryball)
b.flag="" b.mood=""
cb.set_flag(b,"ch")
cb.set_mood(b,"happy")
assert(warnings==2 and not img.Visible and b.outline.Enabled and b.body.BackgroundTransparency==0 and not b.eyes.Visible and b.drawn.Visible)
print("Allocation failure uses the native body, outline and eyes")

local old=loadmod(client.LocalImages)
local icon={}
assert(not old.set(icon,"local:factory"))
assert(not old.set(icon,"local:play"))
print("Low-memory failure avoids external assets")
-- Exercise the actual map draw functions with stand-ins for Roblox GUI objects.
deny=false
loaded={}
env.Instance={new=function(cls) return {ClassName=cls} end}
local ships=loadmod(client.Map.UnitLayer)
local sprite={frame={},fill={},col=-1,owner=-1,px=-1}
local layer={_sprites={[1]=sprite},_state={owner_color=function() return r.Color3.new(.7,.1,.8) end}}
for _,col in {0,1,2,3,7,1} do
 ships._sprite(layer,1,col,1,100,100,32,{})
 if col==7 then assert(not sprite.ownerBar.Visible)
 else
 assert(sprite.ownerBar.Visible and sprite.ownerBar.Position.Y.Scale>=1 and sprite.ownerBar.AnchorPoint.Y==0)
 assert(sprite.fill.ImageContent and sprite.ownerBar.Name=="OwnerBar")
 end
end
print("Ownership strips below ships, including recycled sprites")
local names=loadmod(client.Map.NameLayer)
local timer=loadmod(client.Map.FrameClock)
local o={tiles=0,alive=false}
local st={get_owner=function()return o end,map={}}
local p={line={Visible=true},troops={Visible=true},badge={Visible=true},shown=true,frame={Position=r.UDim2.fromOffset(10,10),Destroy=function(f)f.done=true end},scaler={Scale=1},ball={body={},drawn={},eyes={},phase=0}}
local n={_state=st,visible=true,_crown_t=10,_crown={},_placement_step=function()end,view={rig={_vp={X=1024}}},_targets={[2]={}},_plates={[2]=p}}
local mood=names._mood(n,{mood_peak=100},{alive=true,tiles=1},2,0)
assert(mood=="scared")
timer.film={t=1}
names.tick(n,.1)
assert(not p.line.Visible and not p.troops.Visible and p.ball.mood=="dead")
timer.film.t=2.7
names.tick(n,.1)
assert(p.frame.done and n._plates[2]==nil and n._targets[2]==nil)
print("Zero-tile label clears, then ball removed")
local cosmetics=loadmod(root.Data.Cosmetics)
local flags=0
for _,list in {cosmetics.all(),cosmetics.shop_items()} do
 for _,it in list do
  if it.kind=="flag" then
   local label={}
   pack.flag(label,it)
   assert(label.ImageContent and label.ImageContent.hash,it.id)
   local corner=label.ImageRectOffset+label.ImageRectSize
   assert(corner.X<=label.ImageContent.size.X and corner.Y<=label.ImageContent.size.Y,it.id)
   flags+=1
  end
 end
end
print(flags,"embedded wardrobe flag previews checked")
local extra=0
for _,module in client.LocalImages:GetChildren() do
 if module.Name:match("^map_") or module.Name:match("^rail_") or module.Name:match("^wedge_") then
  assert(pack.set({},"local:"..module.Name))
  extra+=1
 end
end
assert(extra==26)
print("26 additional embedded masks and thumbnails decode")
