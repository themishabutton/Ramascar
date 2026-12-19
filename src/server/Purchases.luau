-- Free wardrobe. Only the two selected IDs are saved. No product entitlements.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Airfront")
local Cosmetics = require(shared.Data.Cosmetics)
local Defs = require(shared.Core.Defs)
local P = {}
local owned, slots = {}, {}
for _, items in {Cosmetics.all(), Cosmetics.generals(), Cosmetics.exclusives(), Cosmetics.shop_items()} do
	for _, it in items do
		if not slots[it.id] then table.insert(owned, it.id) end
		slots[it.id] = it.kind
	end
end
local outfits, pending, notify, store = {}, {}, nil, nil
function P.configure(fn)
	notify = fn
	if not game:GetService("RunService"):IsStudio() then
		local ok, result = pcall(function()
			return game:GetService("DataStoreService"):GetDataStore("Wardrobe_v1")
		end)
		if ok then store = result else warn("Wardrobe session only",result) end
	end
end
function P.inventory(p)
	return {owned=owned, equipped=table.clone(outfits[p] or {}), unlocks={"reinforce"}}
end
function P.unlock_mask(p) return Defs.UNLOCK.reinforce end
function P.equipped(p) return table.clone(outfits[p] or {}) end
function P.load(p)
	local current = outfits[p] or {}
	outfits[p] = current
	if store then
		local ok, data = pcall(function() return store:GetAsync(tostring(p.UserId)) end)
		if outfits[p] ~= current then return end
		if ok and type(data) == "table" then
			for _, slot in {"skin","flag"} do
				if slots[data[slot]] == slot then current[slot] = data[slot] end
			end
		elseif not ok then warn("Wardrobe load failed",data) end
	end
	if notify then notify(p,P.inventory(p)) end
end
function P.equip(p,slot,id)
	if slot ~= "flag" and slot ~= "skin" then return false end
	if id ~= false and slots[id] ~= slot then return false end
	local current = P.equipped(p)
	current[slot] = id or nil
	outfits[p] = current
	if notify then notify(p,P.inventory(p)) end
	if store then
		local q = pending[p]
		if not q then
			q = {}
			pending[p] = q
			task.delay(1,function()
				while next(q) do
					local batch = table.clone(q)
					table.clear(q)
					local ok, err = pcall(function()
						store:UpdateAsync(tostring(p.UserId),function(old)
							local data = if type(old)=="table" then old else {}
							for k,v in batch do data[k] = v or nil end
							return data
						end)
					end)
					if not ok then warn("Wardrobe save failed",err) end
				end
				pending[p] = nil
			end)
		end
		q[slot] = id
	end
	return true
end
function P.release(p) outfits[p] = nil end
return P
