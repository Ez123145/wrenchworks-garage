-- Runs every drag race: the tree, launches, shifts, nitrous, physics, results and prize money.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Physics = require(Shared:WaitForChild("Physics"))
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local CarBuilder = require(script.Parent.CarBuilder)

local RaceManager = {}
local races = {}
local playerRace = {}
local queuePlayer = nil
local nextId = 0
local carFolder

local function now()
	return workspace:GetServerTimeNow()
end

local function totalLevels(levels)
	local n = 0
	for _, v in levels do
		n += v
	end
	return n
end

local function copyLevels(t)
	local c = {}
	for k, v in t do
		c[k] = v
	end
	return c
end

local function place(r)
	local x = Config.START_X - 7.8 + r.s.x * Config.STUDS_PER_M
	r.model:PivotTo(CFrame.new(x, Config.TRACK_Y, Config.LANE_Z[r.lane]))
	local fire = r.model:FindFirstChild("NosFire", true)
	if fire then fire.Enabled = r.s.nosT > 0 end
	local smoke = r.model:FindFirstChild("TireSmoke", true)
	if smoke then smoke.Enabled = r.s.spin end
end

local function makePlayerRacer(player)
	local d = PlayerData.get(player)
	if not d then return nil end
	local levels = copyLevels(d.levels)
	local st = Physics.build(levels)
	return { kind = "player", player = player, name = player.DisplayName, levels = levels, color = d.color, st = st, s = Physics.new(st) }
end

local function makeAiRacer(vsLevels)
	local levels = {}
	for _, u in Config.UPGRADES do
		local base = vsLevels[u.id] or 0
		levels[u.id] = math.clamp(base + math.random(-1, 1), 0, u.max)
	end
	local st = Physics.build(levels)
	return {
		kind = "ai", name = Config.AI_NAMES[math.random(#Config.AI_NAMES)], levels = levels,
		color = Config.COLORS[math.random(#Config.COLORS)], st = st, s = Physics.new(st),
		skill = { rt = if math.random() < 0.04 then -0.05 else 0.1 + math.random() * 0.3, shiftAt = 0.88 + math.random() * 0.1 },
	}
end

local function startRace(a, b, mode)
	nextId += 1
	local t0 = now()
	local stage = 1.5 + math.random() * 1.0
	local race = {
		id = nextId, mode = mode, lanes = { a, b }, done = false, lastTick = 0,
		tree = { stage = t0 + stage, a1 = t0 + stage + 1.0, a2 = t0 + stage + 1.5, a3 = t0 + stage + 2.0, green = t0 + stage + 2.5 },
	}
	for i, r in race.lanes do
		r.lane = i
		r.model = CarBuilder.build(r.levels, r.color, r.name)
		place(r)
		r.model.Parent = carFolder
		if r.kind == "ai" then
			r.launchAt = race.tree.green + r.skill.rt
		end
		if r.player then
			playerRace[r.player] = race
			r.player:SetAttribute("Racing", true)
		end
	end
	races[race.id] = race
	for i, r in race.lanes do
		if r.player then
			local o = race.lanes[3 - i]
			Net.fire(r.player, "RaceEvent", {
				type = "start", lane = i, model = r.model, oppModel = o.model, oppName = o.name, tree = race.tree,
				redline = r.st.redline, gears = #r.st.gears, nos = r.st.nosLvl > 0, mode = mode,
			})
		end
	end
end

local function finishRace(race)
	race.done = true
	local a, b = race.lanes[1], race.lanes[2]
	local function total(r)
		if r.foul or r.gone or not r.s.finished then return math.huge end
		return (r.rt or 0) + r.s.et
	end
	local ta = total(a)
	local tb = total(b)
	local winner = nil
	if ta < tb then winner = a elseif tb < ta then winner = b end
	for i, r in race.lanes do
		if r.player and r.player.Parent then
			local o = race.lanes[3 - i]
			local d = PlayerData.get(r.player)
			local win = winner == r
			local cash = 0
			if d then
				if win then
					cash = Config.REWARD_WIN + Config.REWARD_PER_LEVEL * totalLevels(o.levels)
					if race.mode == "pvp" then cash = math.floor(cash * Config.PVP_MULT) end
					d.wins += 1
				else
					cash = Config.REWARD_LOSS
				end
				d.races += 1
				d.cash += cash
				if r.s.et and not r.foul and (d.best == 0 or r.s.et < d.best) then
					d.best = math.floor(r.s.et * 1000) / 1000
				end
				PlayerData.push(r.player)
			end
			Net.fire(r.player, "RaceEvent", {
				type = "results", win = win, tie = winner == nil, cash = cash,
				me = { name = r.name, et = r.s.et, trap = r.s.trap, rt = r.rt, foul = r.foul or false },
				opp = { name = o.name, et = o.s.et, trap = o.s.trap, rt = o.rt, foul = o.foul or false },
			})
		end
	end
	task.delay(5, function()
		for _, r in race.lanes do
			if r.model then r.model:Destroy() end
			if r.player then
				playerRace[r.player] = nil
				if r.player.Parent then
					r.player:SetAttribute("Racing", false)
					Net.fire(r.player, "RaceEvent", { type = "end" })
				end
			end
		end
		races[race.id] = nil
	end)
end

local function racerOf(player)
	local race = playerRace[player]
	if not race or race.done then return nil, nil end
	for _, r in race.lanes do
		if r.player == player then return race, r end
	end
	return nil, nil
end

local function step(dt)
	local t = now()
	for _, race in races do
		if race.done then continue end
		local allDone = true
		for _, r in race.lanes do
			local s = r.s
			if r.kind == "ai" then
				if not s.launched and t >= r.launchAt then
					s.launched = true
					r.rt = r.launchAt - race.tree.green
					if r.rt < 0 then r.foul = true end
				end
				if s.launched and not s.finished and s.shiftT <= 0 and s.gear < #r.st.gears and s.rpm >= r.st.redline * r.skill.shiftAt then
					Physics.shift(r.st, s)
				end
				if r.st.nosLvl > 0 and not s.nosUsed and s.t > 1.0 then
					Physics.nitrous(r.st, s)
				end
			end
			local n = math.max(1, math.ceil(dt * 240))
			for _ = 1, n do
				Physics.step(r.st, s, dt / n)
			end
			place(r)
			if not (s.finished or r.gone) then allDone = false end
		end
		-- live dash info for players (15 times a second)
		if t - race.lastTick > 1 / 15 then
			race.lastTick = t
			for i, r in race.lanes do
				if r.player and r.player.Parent then
					local o = race.lanes[3 - i]
					Net.fire(r.player, "RaceEvent", {
						type = "tick", rpm = r.s.rpm, gear = r.s.gear, mph = r.s.v * 2.23694, spin = r.s.spin,
						limiter = r.s.limiter, nos = r.s.nosT > 0, x = r.s.x, oppX = o.s.x, finished = r.s.finished,
					})
				end
			end
		end
		if allDone or t > race.tree.green + 30 then
			finishRace(race)
		end
	end
end

function RaceManager.init()
	carFolder = workspace:FindFirstChild("RaceCars") or Instance.new("Folder")
	carFolder.Name = "RaceCars"
	carFolder.Parent = workspace

	Net.on("RequestRace", function(player, mode)
		if mode == "cancel" then
			if queuePlayer == player then
				queuePlayer = nil
				Net.fire(player, "QueueStatus", { waiting = false })
			end
			return
		end
		if playerRace[player] or player:GetAttribute("Racing") then return end
		local me = makePlayerRacer(player)
		if not me then return end
		if mode == "ai" then
			if queuePlayer == player then queuePlayer = nil end
			startRace(me, makeAiRacer(me.levels), "ai")
		elseif mode == "pvp" then
			if queuePlayer and queuePlayer ~= player and queuePlayer.Parent and not playerRace[queuePlayer] then
				local other = makePlayerRacer(queuePlayer)
				Net.fire(queuePlayer, "QueueStatus", { waiting = false })
				queuePlayer = nil
				if other then
					startRace(other, me, "pvp")
				end
			else
				queuePlayer = player
				Net.fire(player, "QueueStatus", { waiting = true })
			end
		end
	end, 0.5)

	Net.on("Launch", function(player)
		local race, r = racerOf(player)
		if not r or r.s.launched or now() < race.tree.stage then return end
		-- take the player's ping off so laggy players aren't punished
		local ping = 0
		pcall(function()
			ping = player:GetNetworkPing()
		end)
		local t = now() - math.clamp(ping, 0, 0.25)
		r.s.launched = true
		r.rt = t - race.tree.green
		if r.rt < 0 then
			r.foul = true
			Net.fire(player, "RaceEvent", { type = "redlight" })
		end
	end, 0.05)

	Net.on("Shift", function(player)
		local _, r = racerOf(player)
		if not r then return end
		local rating = Physics.shift(r.st, r.s)
		if rating then
			Net.fire(player, "RaceEvent", { type = "shift", rating = rating, gear = r.s.pendingGear })
		end
	end, 0.12)

	Net.on("Nitrous", function(player)
		local _, r = racerOf(player)
		if r and Physics.nitrous(r.st, r.s) then
			Net.fire(player, "RaceEvent", { type = "nos" })
		end
	end, 0.3)

	Players.PlayerRemoving:Connect(function(player)
		if queuePlayer == player then queuePlayer = nil end
		local race = playerRace[player]
		if race then
			for _, r in race.lanes do
				if r.player == player then
					r.gone = true
					r.player = nil
				end
			end
		end
		playerRace[player] = nil
	end)
end

function RaceManager.start()
	RunService.Heartbeat:Connect(step)
end

return RaceManager
