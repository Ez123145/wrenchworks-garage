-- Heads-up drag races with the real Street Tuners physics: hold GAS to rev into the launch band,
-- launch on green, shift in the green zone, hit nitrous. AI opponents are built like the web game's.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Street = require(Shared:WaitForChild("Street"))
local CarModel = require(Shared:WaitForChild("CarModel"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local D = Street.D

local Race = {}
local QUARTER = 402.34
local STUDS = 3.57
local LANE_Z = { -8, 8 }
local TRACK_Y = 0.2
local OPP_NAMES = { "Jax", "Rosa", "Tre", "Mia", "Cole", "Zane", "Luz", "Dex", "Ivy", "Kip", "Remy", "Nash", "Bree", "Ozzy", "Fern", "Gus" }

local races, playerRace = {}, {}
local queuePlayer = nil
local nextId = 0
local carFolder
local rng = Random.new()

local function now()
	return workspace:GetServerTimeNow()
end

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = deepCopy(v) end
	return c
end

local function shiftZones(sp, red)
	local g0, g1 = sp - red * 0.03, math.min(red - 20, sp + red * 0.015)
	return { y0 = sp - red * 0.1, g0 = g0, g1 = g1, y1 = math.max(g1, math.min(red - 15, sp + red * 0.06)) }
end

-- a random build like the web game's randomBuild (only parts that fit, up to a parts level)
local function randomBuild(lvl)
	local car = D.CAR_ORDER[rng:NextInteger(1, 7)]
	local b = Street.newBuild(car)
	b.paint.c = D.PAINTS[rng:NextInteger(1, #D.PAINTS)]
	b.paint.finish = ({ "gloss", "metal", "pearl", "matte", "candy" })[rng:NextInteger(1, 5)]
	for _, s in D.SLOTS do
		local ok = {}
		for _, o in s.opts do
			if not o.leg and (not o.lvl or o.lvl <= lvl) and Street.partOk(b, s.id, o, false) == "" then
				table.insert(ok, o)
			end
		end
		if #ok > 0 and rng:NextNumber() >= 0.35 then
			local o = ok[rng:NextInteger(1, #ok)]
			if o.id ~= "stock" then b.parts[s.id] = o.id end
		end
	end
	return b
end

local function pickBuild(lvl, target)
	local best
	for i = 0, 35 do
		local b = randomBuild(math.min(10, lvl + math.floor(i / 6)))
		local st = Street.computeStats(b)
		local r = Street.simulate(st, { skill = 0.95 })
		local d = math.abs(r.et - target)
		if not best or d < best.d then best = { b = b, d = d, st = st, r = r } end
		if d < 0.12 then break end
		if i % 6 == 5 then task.wait() end
	end
	return best
end

local function makeRacer(kind, build, name)
	local st = Street.computeStats(build)
	Street.calibrate(st)
	local c = Street.makeRunner(st)
	c.rpm = 900
	local band = Street.launchBand(st)
	local sp = {}
	for i = 1, #st.gears do sp[i] = Street.shiftRpm(st, i) end
	return { kind = kind, build = build, name = name, st = st, c = c, band = { band[1] * st.red, band[2] * st.red }, sp = sp,
		gas = false, shifts = { perfect = 0, good = 0, early = 0, late = 0 } }
end

local function place(r)
	local x = -9 + r.c.x * STUDS
	r.model:PivotTo(CFrame.new(x, TRACK_Y, LANE_Z[r.lane]))
	local fire = r.model:FindFirstChild("NosFire", true)
	if fire then fire.Enabled = r.c.nosOn and r.c.nosLeft > 0 end
	local smoke = r.model:FindFirstChild("TireSmoke", true)
	if smoke then smoke.Enabled = r.c.slip > 0.1 end
end

local function startRace(a, b, mode)
	nextId += 1
	local t0 = now()
	local stage = 2.5 + rng:NextNumber() * 1.2
	local race = { id = nextId, mode = mode, lanes = { a, b }, done = false, lastTick = 0,
		tree = { stage = t0 + 1.2, a1 = t0 + stage, a2 = t0 + stage + 0.5, a3 = t0 + stage + 1.0, green = t0 + stage + 1.5 } }
	for i, r in race.lanes do
		r.lane = i
		r.model = CarModel.build(r.build, D.CARS[r.build.car].body, r.name)
		place(r)
		r.model.Parent = carFolder
		if r.kind == "ai" then
			r.launchAt = race.tree.green + (if rng:NextNumber() < 0.025 then -0.04 else 0.12 + rng:NextNumber() * 0.12)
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
			Net.fire(r.player, "RaceEvent", { type = "start", lane = i, model = r.model, oppName = o.name, oppCar = D.CARS[o.build.car].name,
				tree = race.tree, red = r.st.red, band = r.band, sp = r.sp, gears = #r.st.gears, nos = r.st.nos > 0, mode = mode,
				prize = race.prize })
		end
	end
	return race
end

local function finishRace(race)
	race.done = true
	local function total(r)
		if r.red or r.gone or not r.c.done then return math.huge end
		return (r.rt or 0) + r.et
	end
	local ta, tb = total(race.lanes[1]), total(race.lanes[2])
	local winner = if ta < tb then race.lanes[1] elseif tb < ta then race.lanes[2] else nil
	for i, r in race.lanes do
		local p = r.player
		if p and p.Parent then
			local o = race.lanes[3 - i]
			local d = Profile.get(p)
			local win = winner == r
			local cash, rep = 0, 8
			if d then
				local lvl = Profile.level(p)
				d.races += 1
				if win then
					d.wins += 1
					cash = 150 + lvl * 50
					rep = 15 + lvl * 4
					if race.mode == "pvp" then cash = math.floor(cash * 1.5) end
					Profile.earn(p, cash)
				else
					d.losses += 1
				end
				Profile.addRep(p, rep)
				d.stats.perfect += r.shifts.perfect
				if r.et and not r.red and (d.best == 0 or r.et < d.best) then d.best = math.round(r.et * 1000) / 1000 end
				if r.rt and r.rt >= 0 and not r.red and (d.bestRt == 0 or r.rt < d.bestRt) then d.bestRt = math.round(r.rt * 1000) / 1000 end
				Profile.push(p)
			end
			local function info(x)
				return { name = x.name, car = D.CARS[x.build.car].name, et = x.et, trap = x.trap, rt = x.rt, red = x.red or false, launch = x.launchQ }
			end
			Net.fire(p, "RaceEvent", { type = "results", win = win, tie = winner == nil, cash = cash, rep = rep, me = info(r), opp = info(o), shifts = r.shifts })
		end
	end
	task.delay(6, function()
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

local function doLaunch(race, r, t)
	local c = r.c
	if c.launched then return end
	r.rt = t - race.tree.green
	if r.rt < 0 then r.red = true end
	local rp, a, b = c.rpm, r.band[1], r.band[2]
	local q, bonus
	if r.st.ev then q, bonus = "perfect", 0.1
	elseif rp >= a and rp <= b then q, bonus = "perfect", 0.14
	elseif rp < a - r.st.red * 0.12 then q, bonus = "bog", -0.05
	elseif rp > b + r.st.red * 0.08 then q, bonus = "spin", -0.3
	else q, bonus = "good", 0 end
	c.launched = true
	c.launchRpm = math.max(1500, rp)
	c.launchBonus = bonus
	c.t = 0
	r.launchQ = q
	return q
end

local function doShift(r)
	local c = r.c
	if not c.launched or c.done or c.gear >= #r.st.gears or c.shiftT > 0 then return nil end
	local rp, sp, red = c.rpm, r.sp[c.gear], r.st.red
	if c.t < 0.35 or rp < red * 0.45 then return "toosoon" end
	local Z = shiftZones(sp, red)
	local q = if c.limiter > 0.12 or rp >= red - 5 then "late" elseif rp >= Z.g0 and rp <= Z.g1 then "perfect" elseif rp >= Z.y0 and rp <= Z.y1 then "good" elseif rp < Z.y0 then "early" else "late"
	Street.shift(c)
	c.limiter = 0
	if q == "perfect" then c.shiftT *= 0.35
	elseif q == "good" then c.shiftT *= 0.85
	elseif q == "early" then c.spool *= 0.4; c.shiftT += 0.18
	else c.shiftT += 0.06 end
	r.shifts[q] += 1
	return q
end

local function step(dt)
	local t = now()
	for _, race in races do
		if race.done then continue end
		local allDone = true
		for _, r in race.lanes do
			local c = r.c
			if not c.launched then
				-- revving at the line
				local held = r.gas or (r.kind == "ai" and t >= race.tree.a1)
				if r.kind == "ai" then
					c.rpm = (r.band[1] + r.band[2]) / 2 + math.sin(t * 9) * 120
				else
					c.rpm = math.clamp(c.rpm + (if held then r.st.red * 0.55 else -r.st.red * 0.75) * dt, 900, r.st.red)
				end
				if r.kind == "ai" and t >= r.launchAt then doLaunch(race, r, r.launchAt) end
			elseif not c.done then
				if r.kind == "ai" then
					if c.shiftT <= 0 and c.gear < #r.st.gears and c.rpm >= r.sp[c.gear] * (1 - 0.05 * 0.12) then doShift(r) end
					if r.st.nos > 0 and c.gear >= 2 and c.t > 1.2 then c.nosOn = true end
				end
				local n = math.max(1, math.ceil(dt * 240))
				for _ = 1, n do
					Street.step(c, dt / n)
					if c.x >= QUARTER then
						c.done = true
						r.et = c.t
						r.trap = c.v * 2.237
						break
					end
				end
			end
			place(r)
			if not (c.done or r.gone) then allDone = false end
		end
		if t - race.lastTick > 1 / 15 then
			race.lastTick = t
			for i, r in race.lanes do
				if r.player and r.player.Parent then
					local o = race.lanes[3 - i]
					Net.fire(r.player, "RaceEvent", { type = "tick", rpm = r.c.rpm, gear = r.c.gear, mph = r.c.v * 2.237, slip = r.c.slip,
						limiter = r.c.limiter > 0.05, nos = r.c.nosOn and r.c.nosLeft > 0, x = r.c.x, oppX = o.c.x, done = r.c.done, launched = r.c.launched })
				end
			end
		end
		if allDone or t > race.tree.green + 35 then finishRace(race) end
	end
end

local function racerOf(p)
	local race = playerRace[p]
	if not race or race.done then return nil, nil end
	for _, r in race.lanes do
		if r.player == p then return race, r end
	end
	return nil, nil
end

local function playerRacer(p)
	local b = Profile.cur(p)
	if not b then return nil end
	local r = makeRacer("player", deepCopy(b), p.DisplayName)
	r.player = p
	return r
end

function Race.init()
	carFolder = workspace:FindFirstChild("RaceCars") or Instance.new("Folder")
	carFolder.Name = "RaceCars"
	carFolder.Parent = workspace

	Net.on("RequestRace", function(p, mode)
		if mode == "cancel" then
			if queuePlayer == p then
				queuePlayer = nil
				Net.fire(p, "QueueStatus", { waiting = false })
			end
			return
		end
		if playerRace[p] or p:GetAttribute("Racing") or not Profile.cur(p) then return end
		if mode == "quick" then
			p:SetAttribute("Racing", true)
			Net.fire(p, "RaceEvent", { type = "finding" })
			local ok, err = pcall(function()
				local me = playerRacer(p)
				local my = Street.simulate(me.st, { skill = 1 })
				local lvl = math.clamp(Profile.level(p) + rng:NextInteger(-1, 2), 0, 10)
				local best = pickBuild(lvl, my.et - 0.12 + (rng:NextNumber() * 0.5 - 0.25))
				if not p.Parent then return end
				local opp = makeRacer("ai", best.b, OPP_NAMES[rng:NextInteger(1, #OPP_NAMES)])
				startRace(me, opp, "quick")
			end)
			if not ok then
				warn("[Race] could not start:", err)
				p:SetAttribute("Racing", false)
				Net.fire(p, "RaceEvent", { type = "end" })
			end
		elseif mode == "pvp" then
			if queuePlayer and queuePlayer ~= p and queuePlayer.Parent and not playerRace[queuePlayer] then
				local other = playerRacer(queuePlayer)
				Net.fire(queuePlayer, "QueueStatus", { waiting = false })
				queuePlayer = nil
				if other then startRace(other, playerRacer(p), "pvp") end
			else
				queuePlayer = p
				Net.fire(p, "QueueStatus", { waiting = true })
			end
		end
	end, 0.5)

	Net.on("Gas", function(p, held)
		local _, r = racerOf(p)
		if r then r.gas = held == true end
	end, 0)

	Net.on("Launch", function(p)
		local race, r = racerOf(p)
		if not r or r.c.launched or now() < race.tree.stage then return end
		local ping = 0
		pcall(function() ping = p:GetNetworkPing() end)
		local q = doLaunch(race, r, now() - math.clamp(ping, 0, 0.25))
		Net.fire(p, "RaceEvent", { type = "launch", q = q, red = r.red or false })
	end, 0.05)

	Net.on("Shift", function(p)
		local _, r = racerOf(p)
		if not r then return end
		local q = doShift(r)
		if q then Net.fire(p, "RaceEvent", { type = "shift", q = q }) end
	end, 0.1)

	Net.on("Nitrous", function(p)
		local _, r = racerOf(p)
		if r and r.c.launched and r.st.nos > 0 and not r.c.nosOn then
			r.c.nosOn = true
			Net.fire(p, "RaceEvent", { type = "nos" })
		end
	end, 0.3)

	Players.PlayerRemoving:Connect(function(p)
		if queuePlayer == p then queuePlayer = nil end
		local race = playerRace[p]
		if race then
			for _, r in race.lanes do
				if r.player == p then
					r.gone = true
					r.player = nil
				end
			end
		end
		playerRace[p] = nil
	end)
end

function Race.start()
	RunService.Heartbeat:Connect(step)
end

return Race
