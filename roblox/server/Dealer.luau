-- The dealer: buy new cars (rep level locks by car tier) and switch between the cars you own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local Garage = require(script.Parent.Garage)
local D = Street.D

local Dealer = {}
local STARTER_PRICE = { hatch = 5000, coupe = 6500, pickup = 8000 }

function Dealer.price(key)
	local c = D.CARS[key]
	return (c and c.price ~= 0 and c.price) or STARTER_PRICE[key] or 5000
end

-- what you get back for a car and the parts you bought for it
function Dealer.sellValue(d, key)
	local b = d.cars[key]
	if not b then return 0 end
	local v = if b.free then 1000 else Dealer.price(key) * 0.6
	local pre = D.CARS[key].preset or {}
	for sl, ids in b.owned or {} do
		for _, id in ids do
			if pre[sl] ~= id and Street.SLOT[sl] then
				for _, o in Street.SLOT[sl].opts do
					if o.id == id then v += (o.price or 0) * 0.6 end
				end
			end
		end
	end
	return math.round(v / 50) * 50
end

-- race progress (crews, The List, rematch counts) belongs to the car you race with
local function progSnap(d)
	return { crews = table.clone(d.crews), ladder = d.ladder, rm = table.clone(d.rm) }
end
local function progLoad(d, key)
	local pr = d.cars[key] and d.cars[key].prog
	d.crews = if pr then table.clone(pr.crews) else { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	d.ladder = if pr then pr.ladder else 11
	d.rm = if pr then table.clone(pr.rm) else {}
end

local function carTrophies(p, d, key)
	local n = 0
	for _ in d.cars do n += 1 end
	if n >= 3 then Profile.trophy(p, "garage3") end
	if n >= 5 then Profile.trophy(p, "collector5") end
	if key == "ev" then Profile.trophy(p, "ev") end
	if key == "gt" then Profile.trophy(p, "gt") end
	if key == "promod" then Profile.trophy(p, "promod") end
	if key == "kei" or key == "roadster" or key == "rally" or key == "gasser" then Profile.trophy(p, "new32") end
end

function Dealer.init()
	Net.on("BuyCar", function(p, key, trade)
		local d = Profile.get(p)
		if not d or typeof(key) ~= "string" or not D.CARS[key] or not table.find(D.CAR_ORDER, key) or p:GetAttribute("Racing") then return end
		if d.sb then return Profile.toast(p, "Finish your speed build first.") end
		if d.cars[key] then return Profile.toast(p, "You already own this car.") end
		local T = Street.carTier(key)
		if Profile.level(p) < T.rep then
			return Profile.toast(p, "🔒 You need Rep level " .. T.rep .. " to buy a " .. T.name .. " car. Keep racing!")
		end
		local old = d.active
		local price = Dealer.price(key)
		local snap = if old and d.cars[old] then progSnap(d) else nil
		if trade == true and old and d.cars[old] then
			local v = Dealer.sellValue(d, old)
			if d.cash + v < price then
				return Profile.toast(p, "Not enough: you have " .. d.cash .. " + " .. v .. " trade-in, the " .. D.CARS[key].name .. " costs " .. price .. ".")
			end
			d.cash += v
			d.cars[old] = nil
			Profile.toast(p, "🤝 Traded in your " .. D.CARS[old].name .. " for $" .. v .. ". Your race progress came with you.")
		end
		if not Profile.spend(p, price) then return end
		if old and d.cars[old] then d.cars[old].prog = snap end
		d.cars[key] = Garage.newCar(key)
		d.cars[key].prog = snap
		d.active = key
		progLoad(d, key)
		carTrophies(p, d, key)
		Profile.toast(p, "🔑 You bought the " .. D.CARS[key].name .. "!")
		Profile.push(p)
	end, 0.5)

	Net.on("SwitchCar", function(p, key)
		local d = Profile.get(p)
		if not d or typeof(key) ~= "string" or not d.cars[key] or p:GetAttribute("Racing") or d.sb then return end
		if d.active and d.cars[d.active] then d.cars[d.active].prog = progSnap(d) end
		d.active = key
		progLoad(d, key)
		Profile.push(p)
	end, 0.3)
end

return Dealer
