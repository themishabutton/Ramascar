local fs=require("@lune/fs")
local luau=require("@lune/luau")
local src=fs.readFile("src/client/Main.luau")
local chunk=src:match("local function hide_core_guis%(%)%s+.-\nend\n")
for _,fail in {0,3,200} do
 local gui={open=true,attempts=0}
 function gui:SetCore(k,v)
  if k=="ChatActive" then
   self.attempts+=1
   if self.attempts<=fail then error("Not yet registered") end
   self.open=v
  end
 end
 function gui:SetCoreGuiEnabled(k,v) assert(k~="CHAT") end
 local waitCount=0
 luau.load(chunk.."\nhide_core_guis()",{environment={StarterGui=gui,task={spawn=function(fn) fn() end,wait=function() waitCount+=1 end},Enum={CoreGuiType={Chat="CHAT"}}},injectGlobals=true})()
 assert(gui.attempts==math.min(fail+1,20))
 assert(gui.open==(fail>=20))
 print("OK",fail,gui.attempts)
end
