-- Buying upgrades and changing car color. The server checks everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)

local Shop = {}

function Shop.init()
	Net.on("BuyUpgrade", function(player, id)
		if typeof(id) ~= "string" or player:GetAttribute("Racing") then return end
		local d = PlayerData.get(player)
		local u = Config.UPGRADE_BY_ID[id]
		if not (d and u) then return end
		local lv = d.levels[id] or 0
		if lv >= u.max then return end
		local price = u.price[lv + 1]
		if d.cash < price then return end
		d.cash -= price
		d.levels[id] = lv + 1
		PlayerData.push(player)
	end, 0.2)

	Net.on("SetColor", function(player, hex)
		if typeof(hex) ~= "string" or not table.find(Config.COLORS, hex) then return end
		local d = PlayerData.get(player)
		if not d then return end
		d.color = hex
		PlayerData.push(player)
	end, 0.3)
end

return Shop
