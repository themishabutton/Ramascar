-- Ramascar, 2026-12-19. Server-owned lifelong win points. No client result remote.
local R = {}
local Defs = require(game:GetService("ReplicatedStorage").Airfront.Core.Defs)
local players = game:GetService("Players")
local live, records, ladder, active, pending = false, nil, nil, false, 0
local function retry(fn)
	for i=1,3 do
		local ok,v=pcall(fn)
		if ok then return v end
		if i==3 then warn("[Ranks]",v) else task.wait(2^i) end
	end
	return nil
end
function R.collect(roster, sim, participants)
	for _,p in participants do
		local id,uid=p.owner,tonumber(p.uid)
		if uid and uid>0 and id>0 and not p.spectator and sim.o_spawned[id]==1 and sim.o_bot[id]~=1 then
			roster[uid]=id
		end
	end
end
function R.winners(roster,sim)
	local result={}
	if sim.over_reason~=Defs.OVER_DOMINATION and sim.over_reason~=Defs.OVER_TIME then return result end
	local team=sim.winner_team or 0
	local opponent=false
	for uid,id in roster do
		local won=if team>0 then sim.o_team[id]==team else id==sim.winner
		if not won then opponent=true
		elseif sim.o_left[id]==0 then table.insert(result,uid) end
	end
	return if opponent then result else {}
end
function R.credit(old,key)
	local row=old or {points=0, recent={}}
	if not table.find(row.recent,key) then
		table.insert(row.recent,key)
		if #row.recent>64 then table.remove(row.recent,1) end
		row.points+=30
	end
	return row
end
local function project(uid,points)
	local pl=players:GetPlayerByUserId(uid)
	if pl then pl:SetAttribute("VictoryPoints",math.max(points,pl:GetAttribute("VictoryPoints") or 0)) end
	if points>0 then
		retry(function() return ladder:UpdateAsync(tostring(uid),function(old)
			if old and old>=points then return nil end
			return points
		end) end)
	end
end
function R.finish(roster,sim)
	if not live then return end
	local key=game:GetService("HttpService"):GenerateGUID(false)
	for _,uid in R.winners(roster,sim) do
		pending+=1
		task.spawn(function()
			local ok,err=pcall(function()
				local row=retry(function()
					return records:UpdateAsync(tostring(uid),function(old) return R.credit(old,key) end)
				end)
				if row then project(uid,row.points) end
			end)
			if not ok then warn("[Ranks]",err) end
			pending-=1
		end)
	end
end
function R.start()
	if active or game:GetService("RunService"):IsStudio() or game.PrivateServerOwnerId~=0 then return end
	active=true
	local ds=game:GetService("DataStoreService")
	records=ds:GetDataStore("RamascarWins_v1")
	ladder=ds:GetOrderedDataStore("RamascarTop_v1")
	live=true
	local function join(p)
		task.spawn(function()
			local uid=p.UserId
			local row=retry(function() return records:GetAsync(tostring(uid)) or {points=0} end)
			if row then project(uid,row.points) end
		end)
	end
	players.PlayerAdded:Connect(join)
	for _,p in players:GetPlayers() do join(p) end
	game:BindToClose(function()
		local start=os.clock()
		while pending>0 and os.clock()-start<23 do task.wait(.1) end
	end)
	if game.PrivateServerId~="" then return end
	task.spawn(function()
		local names={}
		while true do
			local rows=retry(function() return ladder:GetSortedAsync(false,10):GetCurrentPage() end)
			if rows then
				local lines={}
				for i,r in rows do
					local uid=tonumber(r.key)
					if not names[uid] then
						local ok,n=pcall(function() return players:GetNameFromUserIdAsync(uid) end)
						if ok then names[uid]=n end
					end
					table.insert(lines,string.format("%d.  %s    %d",i,names[uid] or r.key,r.value))
				end
				workspace:SetAttribute("TopVictories",if #lines==0 then "No wins yet" else table.concat(lines,"\n"))
			end
			task.wait(90)
		end
	end)
end
return R
