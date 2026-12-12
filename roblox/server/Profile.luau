-- Player saves: cash, rep, every car you own with its parts and paint, wins and records.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)

local Profile = {}
local profiles = {}
local dirty = {}
local store = nil

local function fresh()
	return { v = 1, cash = 0, rep = 0, active = nil, cars = {}, wins = 0, losses = 0, races = 0, best = 0, bestRt = 0,
		stats = { perfect = 0, nos = 0, earned = 0 }, trophies = {},
		crews = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, ladder = 11, rm = {}, surprise = false, bests = {}, slips = {},
		legends = {}, legFound = {}, legParts = {}, legendNext = false, titles = {}, title = "", keys = {}, codes = {}, xPaints = {},
		daily = { d = "", done = false, target = 0 }, tour = nil, streak = { day = "", n = 0 },
		ev = {}, season = { n = 0, pts = 0, claimed = {} }, shows = 0, showWins = 0 }
end

function Profile.get(p)
	return profiles[p]
end

function Profile.level(p)
	local d = profiles[p]
	return if d then Street.levelOf(d.rep) else 1
end

function Profile.cur(p)
	local d = profiles[p]
	if d and d.sb and d.sb.build then return d.sb.build end
	return d and d.active and d.cars[d.active]
end

function Profile.trophy(p, id)
	local d = profiles[p]
	if not d or d.trophies[id] then return end
	d.trophies[id] = os.time()
	for _, t in Street.D.TROPHIES do
		if t[1] == id then Profile.toast(p, "🏆 Trophy: " .. t[2]) end
	end
end

function Profile.toast(p, text)
	Net.fire(p, "Toast", text)
end

function Profile.push(p)
	local d = profiles[p]
	if not d then return end
	dirty[p] = true
	local ls = p:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = d.cash
		ls.Rep.Value = Street.levelOf(d.rep)
		ls.Wins.Value = d.wins
	end
	for _, car in d.cars do car.legParts = d.legParts end
	Net.fire(p, "Profile", d)
end

function Profile.earn(p, amount)
	local d = profiles[p]
	if not d then return end
	d.cash += amount
	d.stats.earned += amount
end

function Profile.spend(p, amount)
	local d = profiles[p]
	if not d or d.cash < amount then
		Profile.toast(p, "Not enough cash. Race to earn more!")
		return false
	end
	d.cash -= amount
	return true
end

function Profile.addRep(p, n)
	local d = profiles[p]
	if not d then return end
	local before = Street.levelOf(d.rep)
	d.rep += n
	local after = Street.levelOf(d.rep)
	if after > before then
		Profile.toast(p, "⭐ REP LEVEL " .. after .. "! New parts unlocked.")
	end
end

function Profile.save(p)
	local d = profiles[p]
	if not (store and d) then return end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. p.UserId, d)
	end)
	if ok then dirty[p] = nil else warn("[Profile] save failed:", err) end
end

local function load(p)
	local d
	if store then
		local ok, res = pcall(function()
			return store:GetAsync("u_" .. p.UserId)
		end)
		if ok and type(res) == "table" then d = res end
	end
	d = d or fresh()
	for k, v in fresh() do
		if d[k] == nil then d[k] = v end
	end
	profiles[p] = d
	if d.title ~= "" then p:SetAttribute("Title", d.title) end
	-- daily login streak (pays more each day in a row)
	local day = os.date("!%Y-%m-%d")
	if d.streak.day ~= day then
		local y = os.date("!%Y-%m-%d", os.time() - 86400)
		d.streak.n = if d.streak.day == y then d.streak.n + 1 else 1
		d.streak.day = day
		local pay = Street.D.STREAK_PAY[math.min(d.streak.n, 7) + 1] or 0
		if pay > 0 and d.active then
			d.cash += pay
			task.delay(4, function() Profile.toast(p, "🔥 " .. d.streak.n .. " day streak! +$" .. pay) end)
		end
		if d.streak.n >= 7 then d.trophies.streak7 = d.trophies.streak7 or os.time() end
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Cash", "Rep", "Wins" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = p
	Profile.push(p)
	dirty[p] = nil
end

function Profile.init()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("WWStreetTuners_v1")
	end)
	if ok then store = s end
end

function Profile.start()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		if not profiles[p] then task.spawn(load, p) end
	end
	Players.PlayerRemoving:Connect(function(p)
		Profile.save(p)
		profiles[p] = nil
		dirty[p] = nil
	end)
	game:BindToClose(function()
		for p in profiles do Profile.save(p) end
	end)
	while true do
		task.wait(60)
		for p in dirty do Profile.save(p) end
	end
end

return Profile
