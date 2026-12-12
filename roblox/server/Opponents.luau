-- Builds every AI racer like the web game: random builds that fit, picked to hit a target time,
-- then tuned to the exact speed. Crew racers, The List, quick races and Street Legends. Results are cached.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Street = require(Shared:WaitForChild("Street"))
local D = Street.D

local Opp = {}
local cache = {}
Opp.DIST = { eighth = 201.17, quarter = 402.34, half = 804.67 }
local OPP_NAMES = { "Jax", "Rosa", "Tre", "Mia", "Cole", "Zane", "Luz", "Dex", "Ivy", "Kip", "Remy", "Nash", "Bree", "Ozzy", "Fern", "Gus" }
Opp.NAMES = OPP_NAMES

local function copy(t)
	local c = {}
	for k, v in t do c[k] = v end
	return c
end

-- same idea as the web game's randomBuild(seed, theme, car, power)
function Opp.randomBuild(seed, theme, carPick, lvl)
	local R = Random.new(seed)
	local function pick(a) return a[R:NextInteger(1, #a)] end
	local car = carPick or pick(if theme == "lifted" then { "pickup", "suv" } elseif theme == "muscle" then { "muscle" } elseif theme == "jdm" then { "coupe", "hatch", "sedan", "roadster", "rally" }
		elseif theme == "classic" then { "gasser", "muscle" } elseif theme == "tiny" then { "kei", "hatch", "roadster" } else { "hatch", "coupe", "pickup", "van", "sedan", "suv", "muscle" })
	local b = Street.newBuild(car)
	b.paint = { c = pick(D.PAINTS), finish = pick({ "gloss", "metal", "pearl", "matte", "candy", "gloss", "metal" }), wrap = "none" }
	lvl = lvl or (1 + R:NextInteger(0, 7))
	for _, s in D.SLOTS do
		local ok = {}
		for _, o in s.opts do
			if not o.leg and (not o.lvl or o.lvl <= lvl) and Street.partOk(b, s.id, o, true) == "" then table.insert(ok, o) end
		end
		local o = if #ok > 0 then pick(ok) else s.opts[1]
		if R:NextNumber() < 0.35 then o = s.opts[1] end
		if theme == "lifted" and s.id == "susp" then
			for _, x in s.opts do if x.id == "lift8" or x.id == "lift4" then o = x end end
		end
		if theme == "lifted" and s.id == "tires" then
			for _, x in s.opts do if x.id == "mt" then o = x end end
		end
		if o.id ~= "stock" and Street.partOk(b, s.id, o, true) == "" then b.parts[s.id] = o.id end
	end
	return b
end

function Opp.pickBuild(seed, theme, car, lvl, target, skill)
	local best
	for s = 0, 35 do
		local b = Opp.randomBuild(seed + s, theme, car, math.min(10, lvl + math.floor(s / 6)))
		local st = Street.computeStats(b)
		local r = Street.simulate(st, { skill = skill })
		local d = math.abs(r.et - target)
		if not best or d < best.d then best = { b = b, d = d, st = st, r = r } end
		if d < 0.12 then break end
		if s % 4 == 3 then task.wait() end
	end
	return best
end

-- scale power/grip so the car runs exactly the target time (web tuneOpp)
function Opp.tune(o, target, dist)
	local base = o.st
	local function mk(k)
		local s = copy(base)
		s._k = nil
		if k < 1 then
			s.hp, s.tq, s.mu = math.round(base.hp * k), math.round(base.tq * k), (base.mu or 1) * (0.55 + 0.45 * k)
		else
			local t = k - 1
			s.hp, s.tq, s.mu = math.round(base.hp * (1 + 0.5 * t)), math.round(base.tq * (1 + 0.5 * t)), (base.mu or 1) * (1 + 0.7 * t)
			s.lag = (base.lag or 0) * math.max(0.2, 1 - 0.4 * t)
		end
		return s
	end
	local function et(k)
		return Street.simulate(mk(k), { skill = 0.97, dist = dist }).et
	end
	local e1 = et(1)
	if math.abs(e1 - target) <= 0.03 then return end
	local lo, hi
	if e1 > target then
		lo, hi = 1, 3
		if et(hi) > target then o.st = mk(hi) return end
	else
		lo, hi = 0.35, 1
		if et(lo) < target then o.st = mk(lo) return end
	end
	for _ = 1, 14 do
		local m = (lo + hi) / 2
		if et(m) > target then lo = m else hi = m end
	end
	o.st = mk(hi)
end

local STEPI = { 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 5 }
-- ci / ri are 0-based like the web game
function Opp.crew(ci, ri)
	local key = "c" .. ci .. "-" .. ri
	if cache[key] then return cache[key] end
	local C = D.CREWS[ci + 1]
	local si = STEPI[ri + 1] or 0
	local target = if si == 0 then (if ci == 0 then 15.75 else D.CREWS[ci].steps[5]) else C.steps[si]
	local mini = ri == 3 or ri == 6 or ri == 9 or ri == 12
	local skill = if ci == 0 then math.min(0.96, 0.86 + ri * 0.007) else math.min(0.995, 0.93 + ri * 0.005 + ci * 0.012)
	local cars = D.CREW_CARS[ci + 1]
	local best = Opp.pickBuild(5000 + ci * 400 + ri * 37, if C.theme == "any" then nil else C.theme, cars[(ri % #cars) + 1], C.lvl, target, 0.97)
	local boss = ri == #C.racers - 1
	local o = { name = C.racers[ri + 1], crew = ci, idx = ri, boss = boss, mini = mini, build = best.b,
		cash = math.round(C.cash * (1 + ri * 0.06) * (if mini then 1.6 else 1) * (if boss then 2.5 else 1) / 5) * 5,
		rep = math.round(C.rep * (1 + ri * 0.05) * (if mini then 1.5 else 1) * (if boss then 3 else 1)),
		dist = C.dist, tree = C.tree, skill = skill,
		rtMean = 0.05 + (1 - skill) * 2.5 + math.max(0, 4 - ci) * 0.03 + (if ci == 0 then 0.12 else 0),
		redP = if ci == 0 then 0.02 else 0.01 + (1 - skill) * 0.15 }
	o.st = Street.computeStats(o.build)
	Opp.tune(o, target)
	o.sum = Street.simulate(o.st, { skill = o.skill, dist = Opp.DIST[o.dist] })
	cache[key] = o
	return o
end

-- pos 10 (bottom) .. 1 (top)
function Opp.ladder(pos)
	local key = "L" .. pos
	if cache[key] then return cache[key] end
	local i = 10 - pos
	local L = D.LADDER[i + 1]
	local skill = math.min(0.997, 0.95 + i * 0.005)
	local best = Opp.pickBuild(9100 + i * 53, nil, L.car, math.min(10, 2 + i), L.et, 0.98)
	local o = { name = "#" .. pos .. " " .. L.n, ladder = pos, boss = pos == 1, build = best.b, cash = L.cash, rep = math.round(40 + L.cash * 0.03),
		dist = "eighth", tree = "pro", skill = skill, rtMean = 0.15 - i * 0.012, redP = 0.008 }
	o.st = Street.computeStats(o.build, true)
	Opp.tune(o, tonumber(string.format("%.2f", L.et * 0.65)), Opp.DIST.eighth)
	o.sum = Street.simulate(o.st, { skill = skill, dist = Opp.DIST.eighth })
	cache[key] = o
	return o
end

-- a fresh heads-up opponent near a target time (not cached)
function Opp.quick(level, target, name)
	local lvl = math.clamp(level + math.random(-1, 2), 0, 10)
	local best = Opp.pickBuild(math.random(1, 1e6), nil, nil, lvl, target, 0.95)
	return { name = name or OPP_NAMES[math.random(#OPP_NAMES)], build = best.b, st = best.st, sum = best.r,
		cash = math.round(150 + level * 50), rep = 15 + level * 4, quick = true, skill = 0.95, rtMean = 0.12 + math.random() * 0.1, redP = 0.025, dist = "quarter", tree = "sport" }
end

-- Street Legends: their real car look + their signature part, tuned to their real quarter-mile time
function Opp.legend(L)
	local look = D.LEG_LOOK[L.id] or {}
	local b = Street.newBuild(L.car)
	b.paint = { c = L.col, finish = look.fin or "gloss", wrap = look.wrap or "none" }
	for slot, id in look.parts or {} do
		if Street.SLOT[slot] then b.parts[slot] = id end
	end
	if L.part then b.parts[L.part.slot] = L.part.id end
	b.legendCar = true
	local o = { name = "⚡ " .. L.name, legend = L.id, build = b, skill = 0.985, rtMean = 0.08, redP = 0.015, dist = "quarter", tree = "sport" }
	o.st = Street.computeStats(b, true)
	Opp.tune(o, L.et)
	o.sum = Street.simulate(o.st, { skill = 0.97 })
	return o
end

-- what the client sees about an opponent (no build details it doesn't need)
function Opp.peek(o)
	return { name = o.name, car = D.CARS[o.build.car].name, et = o.sum and o.sum.et, cash = o.cash, rep = o.rep, dist = o.dist, cls = Street.classOf(Street.perfIndex(Street.simulate(o.st, { skill = o.skill }).et)) }
end

function Opp.warm()
	-- build The List in the background so it's ready when someone opens the race menu
	task.spawn(function()
		for p = 10, 1, -1 do
			pcall(Opp.ladder, p)
			task.wait()
		end
	end)
end

return Opp
