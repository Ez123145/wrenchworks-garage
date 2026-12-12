-- Saves cash, wins, upgrades and car color. Works in Studio even without DataStore access (just won't save).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)

local PlayerData = {}
local profiles = {}
local dirty = {}
local store = nil

local function default()
	return { cash = Config.START_CASH, wins = 0, races = 0, best = 0, levels = {}, color = Config.COLORS[math.random(#Config.COLORS)] }
end

function PlayerData.get(player)
	return profiles[player]
end

function PlayerData.push(player)
	local d = profiles[player]
	if not d then return end
	dirty[player] = true
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = d.cash
		ls.Wins.Value = d.wins
	end
	Net.fire(player, "Profile", d)
end

function PlayerData.save(player)
	local d = profiles[player]
	if not (store and d) then return end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, d)
	end)
	if ok then
		dirty[player] = nil
	else
		warn("[PlayerData] save failed:", err)
	end
end

local function load(player)
	local d = nil
	if store then
		local ok, res = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
		if ok and type(res) == "table" then
			d = res
		end
	end
	d = d or default()
	for k, v in default() do
		if d[k] == nil then d[k] = v end
	end
	if not table.find(Config.COLORS, d.color) then d.color = Config.COLORS[1] end
	profiles[player] = d

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = ls
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = ls
	ls.Parent = player
	PlayerData.push(player)
	dirty[player] = nil
end

function PlayerData.init()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("WWRacing_v1")
	end)
	if ok then store = s end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		if not profiles[p] then task.spawn(load, p) end
	end
	Players.PlayerRemoving:Connect(function(p)
		PlayerData.save(p)
		profiles[p] = nil
		dirty[p] = nil
	end)
	game:BindToClose(function()
		for p in profiles do
			PlayerData.save(p)
		end
	end)
	while true do
		task.wait(60)
		for p in dirty do
			PlayerData.save(p)
		end
	end
end

return PlayerData
