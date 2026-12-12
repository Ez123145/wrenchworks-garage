-- Picking a starter, buying/installing parts, paint and tuning. The server checks every rule.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local D = Street.D

local Garage = {}

function Garage.newCar(key)
	local c = D.CARS[key]
	local b = Street.newBuild(key)
	b.owned = {}
	b.paintOwned = { finish = { "gloss" }, wrap = { "none" } }
	b.tp = 32
	for slot, id in c.preset or {} do
		b.parts[slot] = id
		b.owned[slot] = { id }
	end
	return b
end

local function owns(b, slot, id)
	return id == "stock" or (b.owned[slot] and table.find(b.owned[slot], id) ~= nil)
end

function Garage.init()
	Net.on("Pick", function(p, key)
		local d = Profile.get(p)
		if not d or next(d.cars) ~= nil or typeof(key) ~= "string" or not table.find(D.STARTERS, key) then return end
		d.cars[key] = Garage.newCar(key)
		d.active = key
		Profile.toast(p, "🔑 Your " .. D.CARS[key].name .. " is in the garage!")
		Profile.push(p)
	end, 0.5)

	Net.on("BuyPart", function(p, slot, id)
		if typeof(slot) ~= "string" or typeof(id) ~= "string" or p:GetAttribute("Racing") then return end
		local b = Profile.cur(p)
		local s = Street.SLOT[slot]
		if not (b and s) then return end
		local opt
		for _, o in s.opts do
			if o.id == id then opt = o end
		end
		if not opt then return end
		if id ~= "stock" then
			local why = Street.partOk(b, slot, opt, false)
			if why ~= "" then return Profile.toast(p, why) end
			if opt.lvl and opt.lvl > Profile.level(p) and not owns(b, slot, id) then
				return Profile.toast(p, "🔒 Reach Rep level " .. opt.lvl .. " to unlock this part.")
			end
			if not owns(b, slot, id) then
				if not Profile.spend(p, opt.price or 0) then return end
				b.owned[slot] = b.owned[slot] or {}
				table.insert(b.owned[slot], id)
			end
			b.parts[slot] = id
		else
			b.parts[slot] = nil
		end
		Profile.push(p)
	end, 0.15)

	Net.on("Paint", function(p, field, value)
		local b = Profile.cur(p)
		if not b or typeof(field) ~= "string" or typeof(value) ~= "string" then return end
		if field == "c" or field == "wrapC" then
			if not table.find(D.PAINTS, value) then return end
			b.paint[field] = value
		elseif field == "finish" or field == "wrap" then
			local list = if field == "finish" then D.FINISH else D.WRAPS
			local item
			for _, x in list do
				if x.id == value then item = x end
			end
			if not item then return end
			b.paintOwned[field] = b.paintOwned[field] or {}
			if not table.find(b.paintOwned[field], value) then
				if not Profile.spend(p, item.price or 0) then return end
				table.insert(b.paintOwned[field], value)
			end
			b.paint[field] = value
		end
		Profile.push(p)
	end, 0.15)

	Net.on("Tune", function(p, what, value)
		local b = Profile.cur(p)
		if not b then return end
		if what == "tp" and typeof(value) == "number" then
			b.tp = math.clamp(math.round(value), 14, 40)
		elseif what == "air" then
			b.air = not b.air
		end
		Profile.push(p)
	end, 0.1)
end

return Garage
