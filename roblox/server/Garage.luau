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
		d.cars[key].free = true
		d.active = key
		Profile.trophy(p, "first")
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
			local d = Profile.get(p)
			b.legParts = d and d.legParts or {}
			local why = Street.partOk(b, slot, opt, false)
			if why ~= "" then return Profile.toast(p, why) end
			local inSb = (Profile.get(p) or {}).sb ~= nil
			if opt.lvl and opt.lvl > Profile.level(p) and not owns(b, slot, id) and not inSb then
				return Profile.toast(p, "🔒 Reach Rep level " .. opt.lvl .. " to unlock this part.")
			end
			if not owns(b, slot, id) then
				local dd = Profile.get(p)
				if dd and dd.sb then
					if dd.sb.endT > 0 and os.time() > dd.sb.endT then return Profile.toast(p, "⏱ Time's up! Tap DONE to race.") end
					if dd.sb.left < (opt.price or 0) then return Profile.toast(p, "Over budget! You have $" .. dd.sb.left .. " left.") end
					dd.sb.left -= opt.price or 0
				elseif not Profile.spend(p, opt.price or 0) then return end
				Profile.trophy(p, "firstmod")
				b.owned[slot] = b.owned[slot] or {}
				table.insert(b.owned[slot], id)
			end
			b.parts[slot] = id
			local st = Street.computeStats(b)
			if st.hp >= 500 then Profile.trophy(p, "hp500") end
			if st.hp >= 1000 then Profile.trophy(p, "hp1000") end
			if id == "lift8" then Profile.trophy(p, "lifted") end
		else
			b.parts[slot] = nil
		end
		Profile.push(p)
	end, 0.15)

	Net.on("Paint", function(p, field, value)
		local b = Profile.cur(p)
		if not b or typeof(field) ~= "string" or typeof(value) ~= "string" then return end
		if field == "c" or field == "wrapC" then
			local d = Profile.get(p)
			if not table.find(D.PAINTS, value) and not (d and table.find(d.xPaints, value)) then return end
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

	-- tuning is free, like the web game: final drive, tire pressure, boost, each gear ratio, air ride
	Net.on("Tune", function(p, what, value)
		local b = Profile.cur(p)
		if not b or typeof(what) ~= "string" or p:GetAttribute("Racing") then return end
		local num = typeof(value) == "number" and value == value
		if what == "tp" and num then
			b.tp = math.clamp(math.round(value), 14, 40)
		elseif what == "fdK" and num then
			b.fdK = math.clamp(math.round(value * 100) / 100, 0.85, 1.2)
		elseif what == "boostK" and num then
			b.boostK = math.clamp(math.round(value * 100) / 100, 0.7, 1.3)
		elseif string.match(what, "^g%d+$") and num then
			local i = tonumber(string.sub(what, 2))
			local n = #(D.CARS[b.car].gears or {})
			if i >= 1 and i <= n then
				b.gearK = b.gearK or {}
				for j = 1, n do b.gearK[j] = b.gearK[j] or 1 end
				b.gearK[i] = math.clamp(math.round(value * 100) / 100, 0.8, 1.2)
			end
		elseif what == "air" then
			b.air = not b.air
		elseif what == "reset" then
			b.fdK, b.tp, b.boostK, b.gearK = nil, 32, nil, nil
		else
			return
		end
		Profile.push(p)
	end, 0.06)
end

return Garage
