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
local Career = require(script.Parent.Career)
local D = Street.D

local Race = {}
local DIST = { eighth = 201.17, quarter = 402.34, half = 804.67 }
local STUDS = 3.57
local LANE_Z = { -8, 8 }
local TRACK_Y = 0.2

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

-- Tire temperature zones, like the web game: green = full grip, yellow = a little slippery, red = no grip
local TZ_G, TZ_Y = 20, 60
local function tireZone(tt, opt)
	local d = math.abs(tt - opt)
	return if d <= TZ_G then "green" elseif d <= TZ_Y then "yellow" else "red"
end
local function tireGrip(tt, opt)
	local d = math.abs(tt - opt)
	if d <= TZ_G then return 1 end
	if d <= TZ_Y then return 0.9 - (d - TZ_G) / (TZ_Y - TZ_G) * 0.06 end
	return math.max(0.66, 0.8 - (d - TZ_Y) / 220)
end
-- where the front tires sit (meters from the start line): burnout box, pre-stage beam, stage beam, deep stage
-- timeslip splits: key, meters, show mph
local SPLITS = { { "60", 18.29 }, { "330", 100.58 }, { "8th", 201.17, true }, { "1000", 304.8 }, { "4th", 402.34, true }, { "half", 804.67, true } }
local pending = {} -- player -> { race, actions = { id = { req = ... } } } while the results screen is up
local BOX_X, ROLL_PRE, ROLL_STAGE, ROLL_DEEP = -7, -0.38, -0.2, -0.08

local function makeRacer(kind, build, name, st)
	st = st or Street.computeStats(build)
	Street.calibrate(st)
	local c = Street.makeRunner(st)
	c.rpm = 900
	local band = Street.launchBand(st)
	local sp = {}
	for i = 1, #st.gears do sp[i] = Street.shiftRpm(st, i) end
	return { kind = kind, build = build, name = name, st = st, c = c, band = { band[1] * st.red, band[2] * st.red }, sp = sp,
		gas = false, stg = 0, tt = 85, shifts = { perfect = 0, good = 0, early = 0, late = 0 } }
end

local function place(r)
	local x = -9 + r.c.x * STUDS
	r.model:PivotTo(CFrame.new(x, TRACK_Y, LANE_Z[r.lane]))
	local fire = r.model:FindFirstChild("NosFire", true)
	if fire then fire.Enabled = r.c.nosOn and r.c.nosLeft > 0 end
	local smoke = r.model:FindFirstChild("TireSmoke", true)
	if smoke then smoke.Enabled = r.c.slip > 0.1 or r.burning == true end
end

-- opts: dist (eighth/quarter/half), tree (sport/pro/flash), mu (track grip), night, req (what the player asked for), opp (AI spec)
local function startRace(a, b, mode, opts)
	opts = opts or {}
	nextId += 1
	-- No timers: each driver does their own burnout, rolls in, stages, and the tree starts a random moment
	-- after both lanes are staged (see step()). Tree times get filled in then.
	local tree = { kind = opts.tree or "sport" }
	local amb = opts.amb or (if opts.night then 62 else 85)
	local race = { id = nextId, mode = mode, lanes = { a, b }, done = false, lastTick = 0, tree = tree, opts = opts, t0 = now(), amb = amb,
		dist = DIST[opts.dist or "quarter"] or DIST.quarter, distKey = opts.dist or "quarter" }
	for i, r in race.lanes do
		r.lane = i
		if opts.mu then r.c.gripK = opts.mu end
		r.tt = amb
		r.c.x = BOX_X
		if r.solo then
			r.stg, r.target, r.c.x = 2, ROLL_STAGE, ROLL_STAGE
		end
		if not r.solo then
			r.model = CarModel.build(r.build, D.CARS[r.build.car].body, r.name)
			place(r)
			r.model.Parent = carFolder
		end
		if r.kind == "ai" and not r.solo then
			r.ai = { burnAt = race.t0 + 0.4 + rng:NextNumber() * 1.2, burnLen = 1.4 + rng:NextNumber() * 1.2, stageDelay = 0.4 + rng:NextNumber() * 1.1 }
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
				prize = race.prize, tOpt = r.st.tOpt, amb = amb, solo = o.solo or false, title = opts.title, night = opts.night,
				distName = race.distKey, dist = race.dist })
		end
	end
	return race
end

local function endFor(race, p)
	-- this player leaves the results screen; clean up the race once nobody is looking at it
	pending[p] = nil
	if playerRace[p] == race then playerRace[p] = nil end
	if p.Parent then
		p:SetAttribute("Racing", false)
		Net.fire(p, "RaceEvent", { type = "end" })
	end
	for _, r in race.lanes do
		if r.player and pending[r.player] and pending[r.player].race == race then return end
	end
	if race.cleaned then return end
	race.cleaned = true
	for _, r in race.lanes do
		if r.model then r.model:Destroy() end
	end
	races[race.id] = nil
end

local function tipsFor(r, o, win)
	local t = {}
	if win and not r.red then return t end
	if r.red then
		table.insert(t, "You left before the green. Leave as the last amber lights up.")
	elseif r.rt and r.rt > 0.2 then
		table.insert(t, string.format("Slow reaction (%.3f). Try launching just as the last amber comes on.", r.rt))
	end
	if r.tireZone and r.tireZone ~= "green" and r.tireAtLaunch then
		local opt = r.st.tOpt
		table.insert(t, if r.tireAtLaunch < opt then string.format("Your tires were cold (%d°F, best is about %d°F). Do a longer burnout.", r.tireAtLaunch, opt)
			else string.format("Your tires were too hot (%d°F, best is about %d°F). Do a shorter burnout.", r.tireAtLaunch, opt))
	end
	if r.launchQ and r.launchQ ~= "perfect" then table.insert(t, "Keep the needle in the green zone before you launch.") end
	if r.shifts.good + r.shifts.early + r.shifts.late > 0 then table.insert(t, "Shift when the bar turns green for a PERFECT shift every gear.") end
	if not win and o.trap and r.trap and o.trap > r.trap + 1 then
		table.insert(t, 1, string.format("Their car is faster (%d vs %d mph). You need more power. Visit the garage.", math.floor(o.trap), math.floor(r.trap)))
	end
	if #t == 0 then table.insert(t, "More power, stickier tires or less weight will help. Visit the garage.") end
	return t
end

local function finishRace(race)
	race.done = true
	local function total(r)
		if r.red or r.gone or not r.c.done then return math.huge end
		return (r.rt or 0) + r.et
	end
	local ta, tb = total(race.lanes[1]), total(race.lanes[2])
	if race.lanes[2].solo then tb = math.huge - 1 end
	local winner = if ta < tb then race.lanes[1] elseif tb < ta then race.lanes[2] else nil
	local req = race.opts.req or { mode = race.mode }
	local mode = if type(req) == "table" then req.mode else req
	for i, r in race.lanes do
		local p = r.player
		if p and p.Parent then
			local o = race.lanes[3 - i]
			local win = winner == r
			local beforeCrew, beforeLadder
			local d = Profile.get(p)
			if d then beforeCrew, beforeLadder = table.clone(d.crews), d.ladder end
			local res = Career.reward(p, race, r, o, win)
			local function info(x)
				return { name = x.name, car = D.CARS[x.build.car].name, et = x.et, trap = x.trap, rt = x.rt, red = x.red or false, launch = x.launchQ, t60 = x.c.ft60,
					tz = x.tireZone, tl = x.tireAtLaunch, tOpt = x.st.tOpt, sp = x.splits or {}, deep = x.stg == 3 }
			end
			-- why you won or lost
			local why
			if r.red and o.red then why = "You both red-lit."
			elseif r.red then why = "You red-lit (left before the green)."
			elseif o.red and not o.solo then why = o.name .. " red-lit. You win!"
			elseif o.solo then why = nil
			elseif r.et and o.et and r.rt and o.rt then
				local gap = math.abs(((r.rt or 0) + r.et) - ((o.rt or 0) + o.et))
				why = string.format("%s by %.3f s", if win then "You won" else "You lost", gap)
			end
			-- buttons for the results screen
			local acts, list = {}, {}
			local function add(id, label, kind, data)
				acts[id] = { kind = kind, data = data }
				table.insert(list, { id = id, label = label, kind = kind })
			end
			if res.again then
				add("next", if res.again.mode == "tour" then "NEXT ROUND ▶" else "NEXT RACE ▶", "go", { req = res.again })
			elseif mode ~= "pvp" and mode ~= "sb" then
				if type(req) == "table" and req.mode == "crew" and win and d and (d.crews[(tonumber(req.c) or 0) + 1] or 0) > (beforeCrew[(tonumber(req.c) or 0) + 1] or 0) then
					local ci, ri = tonumber(req.c), tonumber(req.r)
					if D.CREWS[ci + 1] and ri + 1 < #D.CREWS[ci + 1].racers then
						add("next", "NEXT RACE ▶", "go", { req = { mode = "crew", c = ci, r = ri + 1 } })
					end
				elseif type(req) == "table" and req.mode == "ladder" and win and d and d.ladder < beforeLadder and d.ladder > 1 then
					add("next", "NEXT CALLOUT ▶", "go", { req = { mode = "ladder", p = d.ladder - 1 } })
				end
				local again = if mode == "quick" then "NEW OPPONENT" elseif mode == "tour" then "NEW TOURNAMENT" else "RACE AGAIN"
				add("again", again, "go", { req = req })
				if not o.solo and o.spec and (mode == "quick" or mode == "street") then
					add("rematch", "🔁 REMATCH", "rematch", { spec = o.spec, opts = race.opts })
				end
			end
			add("menu", "RACE MENU", "nav", { screen = "race" })
			add("garage", "GARAGE", "nav", { screen = "garage" })
			pending[p] = { race = race, acts = acts }
			Net.fire(p, "RaceEvent", { type = "results", win = win, tie = winner == nil, solo = o.solo or false, cash = res.cash, rep = res.rep, notes = res.notes,
				me = info(r), opp = info(o), shifts = r.shifts, dist = race.distKey, why = why, tips = tipsFor(r, o, win), buttons = list,
				tree = race.tree.kind, amb = math.floor(race.amb), title = race.opts.title, mode = mode })
		end
	end
	-- nobody looking (AI only / players left)? clean up after a while
	task.delay(120, function()
		for _, r in race.lanes do
			if r.player and pending[r.player] and pending[r.player].race == race then endFor(race, r.player) end
		end
		if not race.cleaned then
			race.cleaned = true
			for _, r in race.lanes do if r.model then r.model:Destroy() end end
			races[race.id] = nil
		end
	end)
end

local function doLaunch(race, r, t)
	local c = r.c
	if c.launched then return end
	if race.tree.green then
		r.rt = t - race.tree.green
	else
		r.rt = -0.5 -- went before the tree even started
	end
	if r.rt < 0 then r.red = true end
	-- tire temperature decides grip off the line
	c.tireK = tireGrip(r.tt, r.st.tOpt)
	r.tireZone = tireZone(r.tt, r.st.tOpt)
	r.tireAtLaunch = math.floor(r.tt + 0.5)
	r.burning = false
	c.x = 0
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
			if r.solo or r.gone then
				-- the clock lane just waits
			elseif not c.launched then
				local st = r.st
				local o = race.lanes[3 - r.lane]
				if r.kind == "ai" then
					local A = r.ai
					if t > A.burnAt and t < A.burnAt + A.burnLen and r.stg == 0 then
						r.burning = true
						r.tt = math.min(st.tOpt + 16, r.tt + dt * 120)
						c.rpm = st.red * 0.8
					else
						r.burning = false
						r.tt += (race.amb - r.tt) * 0.035 * dt
						c.rpm = if r.stg >= 2 then (r.band[1] + r.band[2]) / 2 + math.sin(t * 9) * 150 else st.red * 0.25 + math.sin(t * 7) * 200
					end
					local after = A.burnAt + A.burnLen
					if r.stg == 0 and t > after + 0.4 and ((o.stg or 0) > 0 or t > after + 6) then r.stg, r.target = 0.5, ROLL_PRE end
					if r.stg == 1 and ((o.stg or 0) >= 2 or t - r.preAt > 5) and t - r.preAt > A.stageDelay then
						r.stg, r.target = 2, if rng:NextNumber() < 0.3 then ROLL_DEEP else ROLL_STAGE
					end
					if race.tree.green and not r.launchAt then
						r.launchAt = race.tree.green + (if rng:NextNumber() < 0.025 then -0.04 else 0.12 + rng:NextNumber() * 0.12)
					end
					if r.launchAt and t >= r.launchAt then doLaunch(race, r, r.launchAt) end
				else
					if r.burnHeld and r.stg == 0 then
						-- hold BURNOUT: spin the tires to heat them up (line lock heats faster)
						r.burning = true
						r.tt = math.min(430, r.tt + dt * math.max((35 + 25 * math.min(1.5, (st.hpRaw or st.hp) / 400)) * (st.tOpt / 180), (st.tOpt - 70) / 1.9) * (st.heat or 1))
						c.rpm = if st.ev then st.red * 0.3 else st.red * 0.8 + math.sin(t * 40) * st.red * 0.04
					else
						r.burning = false
						r.tt += (race.amb - r.tt) * 0.035 * dt
						local held = r.gas and r.stg >= 2
						c.rpm = math.clamp(c.rpm + (if held then st.red * 0.55 else -st.red * 0.75) * dt, 900, st.red)
					end
					if race.tree.green and t > race.tree.green + 4 then
						doLaunch(race, r, t)
						if r.player then Net.fire(r.player, "RaceEvent", { type = "launch", q = r.launchQ, red = r.red or false, asleep = true, tz = r.tireZone }) end
					end
				end
				-- roll toward the beams
				if r.target and c.x < r.target then
					c.x = math.min(r.target, c.x + dt * (if r.target - c.x > 1 then 3.2 else 0.35))
				end
				if r.stg == 0.5 and r.target and c.x >= r.target - 0.001 then
					r.stg = 1
					r.preAt = t
				end
			elseif not c.done then
				if r.kind == "ai" then
					if c.shiftT <= 0 and c.gear < #r.st.gears and c.rpm >= r.sp[c.gear] * (1 - (1 - (r.spec and r.spec.skill or 0.95)) * 0.6) then doShift(r) end
					if r.st.nos > 0 and c.gear >= 2 and c.t > 1.2 then c.nosOn = true end
				end
				local n = math.max(1, math.ceil(dt * 240))
				for _ = 1, n do
					Street.step(c, dt / n)
					if c.ft60 == nil and c.x >= 18.29 then c.ft60 = c.t end
					r.splits = r.splits or {}
					for _, sk in SPLITS do
						if r.splits[sk[1]] == nil and c.x >= sk[2] then
							r.splits[sk[1]] = c.t
							if sk[3] then r.splits[sk[1] .. "mph"] = c.v * 2.237 end
						end
					end
					if c.x >= race.dist then
						c.done = true
						r.et = c.t
						r.trap = c.v * 2.237
						break
					end
				end
			end
			if not r.solo then place(r) end
			if not (c.done or r.gone or r.solo) then allDone = false end
		end
		if t - race.lastTick > 1 / 15 then
			race.lastTick = t
			for i, r in race.lanes do
				if r.player and r.player.Parent then
					local o = race.lanes[3 - i]
					Net.fire(r.player, "RaceEvent", { type = "tick", rpm = r.c.rpm, gear = r.c.gear, mph = r.c.v * 2.237, slip = r.c.slip,
						limiter = r.c.limiter > 0.05, burn = r.burning == true, tt = r.tt, stg = r.stg, oppStg = o.stg, oppBurn = o.burning == true, nos = r.c.nosOn and r.c.nosLeft > 0, x = r.c.x, oppX = if o.solo then -1 else o.c.x, done = r.c.done, launched = r.c.launched })
				end
			end
		end
		-- the tree starts a random moment after both lanes are staged (and you're revving in the green)
		local tr = race.tree
		if not tr.green then
			local ready = true
			for _, r in race.lanes do
				if not r.gone and (r.stg < 2 or r.c.x < r.target - 0.01) then ready = false end
			end
			if ready and not race.stagedAt then race.stagedAt = t end
			if ready and not race.armAt then
				local revOk = true
				for _, r in race.lanes do
					if r.player and not r.st.ev and not (r.c.rpm >= r.band[1] and r.c.rpm <= r.band[2]) then revOk = false end
				end
				if revOk or t - race.stagedAt > 7 then
					race.armAt = t + 0.9 + rng:NextNumber() * (if tr.kind == "pro" then 2 else 1.1)
				end
			end
			if race.armAt and t >= race.armAt then
				local T = race.armAt
				if tr.kind == "pro" then
					tr.a1, tr.a2, tr.a3, tr.green = T, T, T, T + 0.4
				elseif tr.kind == "flash" then
					tr.green = T + 0.9 + rng:NextNumber() * 1.8
					tr.a1, tr.a2, tr.a3 = tr.green + 999, tr.green + 999, tr.green + 999
				else
					tr.a1, tr.a2, tr.a3, tr.green = T, T + 0.5, T + 1, T + 1.5
				end
				for _, r in race.lanes do
					if r.player and r.player.Parent then Net.fire(r.player, "RaceEvent", { type = "tree", tree = tr }) end
				end
			end
		end
		if allDone or t > (tr.green or race.t0 + 90) + 35 then finishRace(race) end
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
	b = deepCopy(b)
	local r = makeRacer("player", b, p.DisplayName, Career.playerStats(p, b))
	r.player = p
	return r
end

-- req: "quick" / "pvp" / "cancel", or a table { mode = "crew", c, r } / { mode = "ladder", p } / { mode = "street", m } /
-- { mode = "test" } / { mode = "tour" } / { mode = "daily" } / { mode = "legend", id }. Career builds the opponent.
function Race.request(p, req)
	local mode = if type(req) == "table" then req.mode else req
	if mode == "cancel" then
		if queuePlayer == p then
			queuePlayer = nil
			Net.fire(p, "QueueStatus", { waiting = false })
		end
		return
	end
	if playerRace[p] or p:GetAttribute("Racing") or not Profile.cur(p) then return end
	if mode == "pvp" then
		if queuePlayer and queuePlayer ~= p and queuePlayer.Parent and not playerRace[queuePlayer] then
			local other = playerRacer(queuePlayer)
			Net.fire(queuePlayer, "QueueStatus", { waiting = false })
			queuePlayer = nil
			if other then startRace(other, playerRacer(p), "pvp", { dist = "quarter", tree = "sport", req = { mode = "pvp" } }) end
		else
			queuePlayer = p
			Net.fire(p, "QueueStatus", { waiting = true })
		end
		return
	end
	if type(req) ~= "table" then req = { mode = mode } end
	p:SetAttribute("Racing", true)
	Net.fire(p, "RaceEvent", { type = "finding" })
	local ok, err = pcall(function()
		local me = playerRacer(p)
		local spec, opts = Career.makeOpp(p, req, me.st)
		if not p.Parent then return end
		if not spec then
			p:SetAttribute("Racing", false)
			Net.fire(p, "RaceEvent", { type = "end" })
			return
		end
		opts.req = req
		local opp
		if spec.solo then
			opp = makeRacer("ai", me.build, "Clock", me.st)
			opp.solo = true
			opp.c.done = true
			opp.launchAt = math.huge
		else
			opp = makeRacer("ai", spec.build, spec.name, spec.st)
		end
		opp.spec = spec
		startRace(me, opp, req.mode, opts)
	end)
	if not ok then
		warn("[Race] could not start:", err)
		p:SetAttribute("Racing", false)
		Net.fire(p, "RaceEvent", { type = "end" })
	end
end

-- race the exact same opponent again (same car, same build)
function Race.rematch(p, spec, opts)
	if playerRace[p] or p:GetAttribute("Racing") or not Profile.cur(p) then return end
	local me = playerRacer(p)
	if not me then return end
	local opp = makeRacer("ai", spec.build, spec.name, spec.st)
	opp.spec = spec
	local o2 = table.clone(opts)
	startRace(me, opp, (opts.req and opts.req.mode) or "quick", o2)
end

function Race.init()
	carFolder = workspace:FindFirstChild("RaceCars") or Instance.new("Folder")
	carFolder.Name = "RaceCars"
	carFolder.Parent = workspace

	Net.on("RequestRace", function(p, req)
		Race.request(p, req)
	end, 0.5)

	-- GAS (Space): tap to roll in and stage, hold to rev, tap again after launch to shift
	Net.on("Gas", function(p, held)
		local race, r = racerOf(p)
		if not r then return end
		local c = r.c
		if held ~= true then
			r.gas = false
			return
		end
		if c.launched then
			local q = doShift(r)
			if q then Net.fire(p, "RaceEvent", { type = "shift", q = q }) end
			return
		end
		if r.red then return end
		if r.stg == 0 then
			r.stg, r.target, r.burnHeld = 0.5, ROLL_PRE, false
		elseif r.stg == 0.5 then
			c.x = r.target - 0.0005 -- impatient: snap up to the beams
		elseif r.stg == 1 then
			r.stg, r.target = 2, ROLL_STAGE
			Net.fire(p, "RaceEvent", { type = "staged" })
		else
			r.gas = true
		end
	end, 0)

	-- BURNOUT (B): hold in the burnout box
	Net.on("Burn", function(p, held)
		local _, r = racerOf(p)
		if r and r.stg == 0 and not r.c.launched then r.burnHeld = held == true end
	end, 0)

	-- DEEP STAGE (D): roll a little deeper; do it twice and you roll through the beams (red light)
	Net.on("Deep", function(p)
		local race, r = racerOf(p)
		if not r or r.c.launched then return end
		if r.stg == 2 then
			r.stg, r.target = 3, ROLL_DEEP
			Net.fire(p, "RaceEvent", { type = "deep" })
		elseif r.stg == 3 then
			r.red = true
			doLaunch(race, r, now())
			r.red = true
			Net.fire(p, "RaceEvent", { type = "launch", q = r.launchQ, red = true, why = "Rolled through the beams!" })
		end
	end, 0.2)

	Net.on("Launch", function(p)
		local race, r = racerOf(p)
		if not r then return end
		if r.c.launched then
			local q = doShift(r)
			if q then Net.fire(p, "RaceEvent", { type = "shift", q = q }) end
			return
		end
		if r.stg < 2 then return end
		local ping = 0
		pcall(function() ping = p:GetNetworkPing() end)
		local q = doLaunch(race, r, now() - math.clamp(ping, 0, 0.25))
		Net.fire(p, "RaceEvent", { type = "launch", q = q, red = r.red or false, tz = r.tireZone })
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

	-- results screen buttons: NEXT RACE / RACE AGAIN / REMATCH / RACE MENU / GARAGE
	Net.on("ResultAction", function(p, id)
		local pd = pending[p]
		if not pd or type(id) ~= "string" then return end
		local a = pd.acts[id]
		if not a then return end
		endFor(pd.race, p)
		if a.kind == "go" then
			Race.request(p, a.data.req)
		elseif a.kind == "rematch" then
			Race.rematch(p, a.data.spec, a.data.opts)
		end
	end, 0.3)

	Players.PlayerRemoving:Connect(function(p)
		if pending[p] then
			local race = pending[p].race
			pending[p] = nil
			task.defer(function() if race and not race.cleaned then endFor(race, p) end end)
		end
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
