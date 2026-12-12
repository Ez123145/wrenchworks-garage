-- WrenchWorks Street Tuners · physics + rules, ported line-for-line from the web game (02_physics.js).
-- Same parts, same HP, same ETs. Game by Ezra Strickland.
local D = require(script.Parent.GameData)

local Street = {}
Street.D = D

local SLOT = {}
for _, s in D.SLOTS do
	SLOT[s.id] = s
end
Street.SLOT = SLOT
local EV_NO = {}
for _, id in D.EV_NO do
	EV_NO[id] = true
end
local STAT_KEYS = { "hp", "tq", "wt", "grip", "launch", "cd", "df", "red", "boost", "lag", "nos", "sty", "snd", "lift", "low", "grow", "hpBoost", "bass", "size" }

local function PV(build, slot)
	return (build.parts and build.parts[slot]) or "stock"
end
Street.PV = PV

function Street.optOf(build, slot)
	local s = SLOT[slot]
	local id = PV(build, slot)
	for _, o in s.opts do
		if o.id == id then return o end
	end
	return s.opts[1]
end
local optOf = Street.optOf

function Street.carTier(car)
	local i = D.CAR_TIER[car]
	if i == nil then i = 2 end
	return D.CAR_TIERS[i + 1]
end

function Street.levelOf(rep)
	local l = 1
	for i = 2, #D.LEVELS do
		if rep >= D.LEVELS[i] then l = i - 1 end
	end
	return math.min(l, #D.LEVELS - 1)
end

local function isTruck(build)
	local b = D.CARS[build.car].body
	return b == "pickup" or b == "suv" or b == "van"
end

local function hasBoost(build)
	return PV(build, "power") ~= "stock" or PV(build, "super") ~= "stock" or PV(build, "swap") == "hemi"
end

local NEEDNAME = { power = "a turbo", super = "a supercharger", fuel = "a fuel system upgrade", intake = "an intake upgrade", exhaust = "an exhaust upgrade" }

-- "" if the part can go on this build, otherwise the reason it can't
function Street.partOk(build, slot, opt, creative)
	local ev = D.CARS[build.car].ev
	if opt.id ~= "stock" then
		if ev and EV_NO[slot] then return "Electric cars do not use this" end
		if not ev and SLOT[slot].ev then return "Electric cars only" end
	end
	if opt.truck and not isTruck(build) then return "Trucks, SUVs and vans only" end
	if opt.leg and not creative then
		if not (build.legParts and build.legParts[opt.id]) then return "Beat " .. tostring(opt.legName) .. " to win this part." end
	end
	if opt.id ~= "stock" and opt.lvl and not creative then
		local T = Street.carTier(build.car)
		local lv = opt.tlv or opt.lvl
		if lv > T.max then return "Too big for a " .. T.name .. " car (Level " .. T.max .. " parts max). Get a faster car!" end
	end
	if opt.id ~= "stock" then
		local sl = SLOT[slot]
		for _, pair in { { sl.notIf, sl.notWhy }, { opt.notIf, opt.notWhy } } do
			if pair[1] then
				for _, n in pair[1] do
					local s, v = string.match(n, "^([^:]+):(.+)$")
					if s and PV(build, s) == v then return pair[2] or "Does not fit with your other parts" end
				end
			end
		end
	end
	if opt.need then
		for _, n in opt.need do
			if n == "boost" then
				if not hasBoost(build) then return "Needs a turbo or supercharger" end
			else
				local s, v = string.match(n, "^([^:]+):?(.*)$")
				local cur = PV(build, s)
				if v ~= "" then
					local ok = string.split(v, "|")
					if not table.find(ok, cur) then
						local names = {}
						for _, x in ok do
							for _, o in SLOT[s].opts do
								if o.id == x then table.insert(names, o.name) end
							end
						end
						return "Needs a " .. table.concat(names, " or a ")
					end
				elseif cur == "stock" then
					return "Needs " .. (NEEDNAME[s] or ("a " .. string.lower(SLOT[s].name) .. " upgrade"))
				end
			end
		end
	end
	return ""
end

local SWAP_SUPPORT = {
	{ "tires", function(b) local id = optOf(b, "tires").id return id ~= "stock" and id ~= "at" and id ~= "mt" end },
	{ "clutch", function(b) return optOf(b, "clutch").id ~= "stock" end },
	{ "trans", function(b) return optOf(b, "trans").id ~= "stock" or optOf(b, "diff").id ~= "stock" end },
	{ "fuel", function(b) return optOf(b, "fuel").id ~= "stock" end },
	{ "tune", function(b) return optOf(b, "tune").id ~= "stock" end },
}
function Street.swapSupport(b)
	local out = {}
	for _, s in SWAP_SUPPORT do
		if s[2](b) then table.insert(out, s[1]) end
	end
	return out
end

local function copy(t)
	local c = {}
	for k, v in t do c[k] = v end
	return c
end

function Street.computeStats(build, noCap)
	local c0 = D.CARS[build.car]
	local sw = optOf(build, "swap")
	local c = c0
	if sw.base and not c0.ev then
		c = copy(c0)
		for k, v in sw.base do c[k] = v end
	end
	local swapK, swapN = 1, 0
	if c ~= c0 then
		swapN = #Street.swapSupport(build)
		swapK = math.min(1, 0.05 + 0.19 * swapN)
		if c.hp > c0.hp then
			c.hp = math.round(c0.hp + (c.hp - c0.hp) * swapK)
			c.tq = math.round(c0.tq + (c.tq - c0.tq) * swapK)
		end
	end
	local S = { lbw = 0, antilag = false, shift = 0.32, mu = 1, close = false }
	for _, k in STAT_KEYS do S[k] = 0 end
	for _, s in D.SLOTS do
		local o = optOf(build, s.id)
		for _, k in STAT_KEYS do
			if o[k] then S[k] += o[k] end
		end
		if s.id == "trans" then S.shift = o.shift or S.shift end
		if (s.id == "shifter" or s.id == "clutch" or s.id == "flywheel") and o.shift then S.shift = math.max(0.04, S.shift + o.shift) end
		if o.heat then S.heat = o.heat end
		if o.pops then S.pops = true end
		if o.close then S.close = true end
		if o.mu then S.mu = o.mu end
		if o.lbw then S.lbw += o.lbw end
		if o.antilag then S.antilag = true end
	end
	local p = build.paint or {}
	for _, f in D.FINISH do if f.id == p.finish then S.sty += f.sty or 0 end end
	for _, w in D.WRAPS do if w.id == p.wrap then S.sty += w.sty or 0 end end
	local tb, sb = optOf(build, "power").boost or 0, optOf(build, "super").boost or 0
	if tb > 0 and sb > 0 then
		S.boost = tb + sb * 0.85
		S.lag *= 0.5
	end
	S.tb = tb
	S.sb = if tb > 0 and sb > 0 then sb * 0.85 else sb
	if S.boost > 0 then
		local k = (1 + S.hpBoost) * (build.boostK or 1)
		S.boost *= k
		S.tb *= k
		S.sb *= k
	end
	local st = {}
	st.hp = math.round(c.hp * (1 + S.hp) * (1 + S.boost))
	st.swapK, st.swapN = swapK, swapN
	st.hpRaw = st.hp
	st.capped = false
	local capHp = not noCap and D.CAR_HPCAP[build.car]
	if capHp and st.hp > capHp then
		st.capK = capHp / st.hp
		st.hp = capHp
		st.capped = true
	end
	st.tq = math.round(c.tq * (1 + S.hp * 0.8 + S.tq) * (1 + S.boost * 0.95) * (st.capK or 1))
	st.wt = math.round(c.wt + S.wt)
	st.red = c.red + S.red
	st.rpk = c.rpk + S.red * 0.6
	st.boost, st.tb, st.sb = S.boost, S.tb, S.sb
	st.heat = S.heat or 1
	st.pops = S.pops or false
	st.lag, st.nos, st.shift = S.lag, S.nos, S.shift
	st.drive = c.drive
	local tp = build.tp or 32
	st.tp = tp
	st.mu = S.mu * (1 + S.grip) * (1 + (32 - tp) * 0.009)
	st.rollK = 1 + (32 - tp) * 0.025
	st.ev = c.ev and true or false
	st.launch = S.launch
	st.cd = c.cd + S.cd
	st.area = c.area * (1 + (if S.lift > 0 then S.lift * 0.02 else 0))
	st.df = S.df
	st.gears = {}
	for i, g in c.gears do
		local gg = g
		if S.close then gg = if i == 1 then g * 0.92 else g * (1 - 0.05 * math.min(1, (i - 1) / 3)) end
		st.gears[i] = gg * ((build.gearK and build.gearK[i]) or 1)
	end
	st.lbw, st.antilag, st.cyl = S.lbw, S.antilag, c.cyl
	st.fd = c.fd * (build.fdK or 1)
	st.wheel = c.wheel + S.size
	st.tire = S.grow
	st.radius = (st.wheel * 0.0254 / 2) + 0.11 + st.tire * 0.0127
	st.style = math.max(0, math.round(S.sty))
	st.sound = math.min(1, S.snd)
	st.lift, st.low = S.lift, S.low
	st.bass = S.bass or 0
	st.wbar = optOf(build, "wbar").id == "wheelie"
	st.chute = optOf(build, "chute").id ~= "stock"
	st.tireId = optOf(build, "tires").id
	st.tOpt = D.TIRE_OPT[st.tireId] or 140
	local n = 0
	for _, v in build.parts or {} do
		if v and v ~= "stock" then n += 1 end
	end
	st.parts = n
	return st
end

function Street.torqueAt(st, rpm, spool)
	if st.ev then
		local base = st.red * 0.3
		return st.tq * (if rpm < base then 1 else base / math.max(rpm, 1))
	end
	local r = math.max(800, math.min(rpm, st.red))
	local pk, span = st.rpk, math.max(2200, st.red * 0.55)
	local shape = 1 - ((r - pk * 0.72) / span) ^ 2 * 0.9
	shape = math.max(0.42, math.min(1, shape))
	local tq = st.tq / (1 + st.boost * 0.95) * shape
	if st.boost > 0 then
		local tb, sb = st.tb or 0, st.sb or 0
		local b = tb * math.min(1, math.max(0, (r / st.red - 0.25 - st.lag * 0.25) / 0.35)) * spool + sb * (0.55 + 0.45 * r / st.red)
		tq *= 1 + b * 0.95
	end
	if r > pk then tq *= 1 - ((r - pk) / (st.red - pk + 1)) * 0.22 end
	return tq
end
local torqueAt = Street.torqueAt

function Street.calibrate(st)
	if st._k then return st end
	local m = 0
	for r = 1000, st.red, 100 do
		m = math.max(m, torqueAt(st, r, 1) * r / 5252)
	end
	st._k = st.hp / m
	return st
end
local calibrate = Street.calibrate

local function wheelTq(st, rpm, spool, nosOn)
	calibrate(st)
	local t = torqueAt(st, rpm, spool) * st._k
	if nosOn and st.nos > 0 then t += st.nos * 5252 / math.max(2500, rpm) end
	return t
end
Street.wheelTq = wheelTq

function Street.dynoCurve(st)
	calibrate(st)
	local pts, pkHp, pkTq, pkR = {}, 0, 0, 0
	for r = 1000, st.red, 100 do
		local t = torqueAt(st, r, 1) * st._k
		local h = t * r / 5252
		table.insert(pts, { r, h, t })
		if h > pkHp then pkHp, pkR = h, r end
		pkTq = math.max(pkTq, t)
	end
	return { pts = pts, pkHp = math.round(pkHp), pkTq = math.round(pkTq), pkR = pkR }
end

local G, LB, FT = 9.81, 0.4536, 1.3558

function Street.makeRunner(st)
	return { st = calibrate(st), x = 0, v = 0, gear = 1, rpm = 1000, spool = if st.antilag then 1 else 0, shiftT = 0, nosOn = false,
		nosLeft = if st.nos > 0 then 3.2 else 0, t = 0, launched = false, slip = 0, limiter = 0, done = false, t60 = 0, maxV = 0, lastA = 0, wheelie = 0 }
end

function Street.step(c, dt)
	local st = c.st
	local m = st.wt * LB + 80
	local ratio = st.gears[c.gear] * st.fd
	local wheelRpm = c.v / st.radius * 60 / (2 * math.pi) * ratio
	local rpm = math.max(wheelRpm, if c.launched and c.t < 0.9 and c.gear == 1 then math.max(c.launchRpm or 2500, wheelRpm) else 900)
	if c.shiftT > 0 then c.shiftT -= dt end
	c.spool = if st.lag > 0 then math.min(1, c.spool + dt / (0.25 + st.lag * 1.4) * (if rpm / st.red > 0.35 then 1 else 0.25)) else 1
	if c.shiftT > 0 then c.spool = math.max(0, c.spool - dt * 0.6) end
	local nosOn = c.nosOn and c.nosLeft > 0
	if nosOn then c.nosLeft -= dt end
	local thr = c.thr or 1
	local drive = 0
	if c.shiftT <= 0 and rpm < st.red + 50 then
		drive = wheelTq(st, rpm, c.spool, nosOn) * FT * ratio * 0.86 / st.radius * thr
		if nosOn and c.nosK then drive *= c.nosK end
	end
	if rpm >= st.red then
		c.limiter += dt
		drive *= 0.15
	end
	local df = 0.5 * 1.2 * st.df * 6 * c.v * c.v
	local awd = st.drive == "AWD" or st.drive == "4WD"
	local accelG = c.lastA or 0
	local share = if st.drive == "FWD" then 0.6 - accelG * 0.08 elseif st.drive == "RWD" then 0.45 + accelG * 0.1 else 1
	share = math.clamp(share, 0.3, 1)
	local launchBonus = if c.t < 2 then 1 + st.launch + (c.launchBonus or 0) else 1
	local maxF = st.mu * (c.gripK or 1) * launchBonus * (m * G * share + df * (if awd then 1 else 0.5)) * 1.5
	c.slip = 0
	if drive > maxF then
		c.slip = math.min(1, (drive - maxF) / maxF)
		drive = maxF * (1 - c.slip * 0.18)
	end
	local aero = 0.5 * 1.2 * st.cd * st.area * c.v * c.v
	local roll = 0.013 * (st.rollK or 1) * m * G
	if st.drive == "RWD" and not st.wbar and c.t < 4 then
		local want = math.max(0, (c.lastA or 0) - 0.78) * 2.4
		c.wheelie += (math.min(1, want) - c.wheelie) * math.min(1, dt * 6)
		if c.wheelie > 0.25 then drive *= 1 - (c.wheelie - 0.25) * 0.45 end
	elseif c.wheelie > 0 then
		c.wheelie = math.max(0, c.wheelie - dt * 2)
	end
	if c.tireK and c.tireK < 1 and c.t < 2.5 then
		local k = (1 - c.tireK) * (1 - c.t / 2.5) * 1.3
		drive *= 1 - k
		c.slip = math.max(c.slip, k * 1.4)
	end
	local a = (drive - aero - roll) / m
	c.lastA = a / G
	c.v = math.max(0, c.v + a * dt)
	c.x += c.v * dt
	c.t += dt
	c.rpm = math.min(st.red + 120, if c.shiftT > 0 then math.max(1000, rpm * 0.7) else rpm)
	c.maxV = math.max(c.maxV, c.v)
	if c.t60 == 0 and c.v >= 26.82 then c.t60 = c.t end
	return a
end

function Street.shift(c)
	if c.gear < #c.st.gears and c.shiftT <= 0 then
		c.gear += 1
		c.shiftT = c.st.shift
		return true
	end
	return false
end

function Street.shiftRpm(st, gear)
	calibrate(st)
	local g = st.gears
	if gear >= #g then return st.red end
	for r = st.red, 2001, -50 do
		local now = wheelTq(st, r, 1) * g[gear]
		local nxt = wheelTq(st, r * g[gear + 1] / g[gear], 1) * g[gear + 1]
		if now >= nxt then return math.min(st.red - 50, r) end
	end
	return st.red - 100
end

function Street.launchBand(st)
	if st.ev then return { 0.08, 0.6 } end
	local lo = if st.drive == "AWD" or st.drive == "4WD" then 0.5 else 0.36
	if st.lbw > 0 then
		local w0 = 0.14 + st.launch * 0.3 + st.lbw
		local a = lo + st.mu * 0.05 - st.lbw * 0.4
		return { a, a + w0 }
	end
	local w = 0.14 + st.launch * 0.3
	return { lo + st.mu * 0.05, lo + st.mu * 0.05 + w }
end

function Street.simulate(st0, o)
	o = o or {}
	local st = copy(st0)
	st._k = nil
	calibrate(st)
	local c = Street.makeRunner(st)
	local dt = 1 / 120
	local band = Street.launchBand(st)
	c.launchRpm = st.red * ((band[1] + band[2]) / 2) * (if o.launchMiss then 1 + o.launchMiss else 1)
	c.launched = true
	local skill = if o.skill == nil then 1 else o.skill
	local useNos = o.nos ~= false and st.nos > 0
	local dist = o.dist or 402.34
	local sp = {}
	for i = 1, #st.gears do sp[i] = Street.shiftRpm(st, i) end
	local i = 0
	while i < 120 * 60 and c.x < dist do
		i += 1
		Street.step(c, dt)
		if c.rpm >= sp[c.gear] * (1 - (1 - skill) * 0.12) and c.shiftT <= 0 then Street.shift(c) end
		if useNos and c.gear >= 2 and c.t > 1.2 then c.nosOn = true end
	end
	return { et = math.round(c.t * 100) / 100, trap = math.round(c.v * 2.237), t60 = math.round((if c.t60 > 0 then c.t60 else c.t) * 100) / 100, top = math.round(c.maxV * 2.237) }
end

function Street.perfIndex(et)
	return math.max(100, math.round(1000 - (et - 8) * 70))
end
function Street.classOf(pi)
	return if pi >= 900 then "S" elseif pi >= 780 then "A" elseif pi >= 660 then "B" elseif pi >= 540 then "C" else "D"
end

function Street.perfSummary(build)
	local st = Street.computeStats(build)
	local s = Street.simulate(st)
	local dc = Street.dynoCurve(copy(st))
	s.hp, s.tq, s.wt, s.style = st.hp, dc.pkTq, st.wt, st.style
	s.pi = Street.perfIndex(s.et)
	s.class = Street.classOf(s.pi)
	return s, st
end

function Street.newBuild(car)
	local c = D.CARS[car]
	return { car = car, parts = {}, paint = { c = c.color, finish = "gloss", wrap = "none", wrapC = "#ffffff" } }
end

return Street
