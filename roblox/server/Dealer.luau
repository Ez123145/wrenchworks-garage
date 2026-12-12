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

function Dealer.init()
	Net.on("BuyCar", function(p, key)
		local d = Profile.get(p)
		if not d or typeof(key) ~= "string" or not D.CARS[key] or not table.find(D.CAR_ORDER, key) or p:GetAttribute("Racing") then return end
		if d.cars[key] then return Profile.toast(p, "You already own this car.") end
		local T = Street.carTier(key)
		if Profile.level(p) < T.rep then
			return Profile.toast(p, "🔒 You need Rep level " .. T.rep .. " to buy a " .. T.name .. " car. Keep racing!")
		end
		if not Profile.spend(p, Dealer.price(key)) then return end
		d.cars[key] = Garage.newCar(key)
		d.active = key
		Profile.toast(p, "🔑 You bought the " .. D.CARS[key].name .. "!")
		Profile.push(p)
	end, 0.5)

	Net.on("SwitchCar", function(p, key)
		local d = Profile.get(p)
		if not d or typeof(key) ~= "string" or not d.cars[key] or p:GetAttribute("Racing") then return end
		d.active = key
		Profile.push(p)
	end, 0.3)
end

return Dealer
