-- WrenchWorks Racing · drag race physics (runs on the server; the client uses it for the garage ET estimate)
local Config = require(script.Parent.Config)

local Physics = {}
local TAU = math.pi * 2

local function shape(st, rpm)
	local pk = st.peakTqRpm
	if rpm < pk then
		return 0.62 + 0.38 * math.clamp((rpm - 1000) / (pk - 1000), 0, 1)
	end
	local u = math.clamp((rpm - pk) / (st.redline - pk), 0, 1)
	return 1 - 0.32 * u ^ 1.6
end

function Physics.build(levels)
	local b = Config.BASE_CAR
	local st = {
		mass = b.mass, grip = b.grip, redline = b.redline, peakTqRpm = b.peakTqRpm, idle = 900,
		gears = b.gears, final = b.final, tire = b.tire, cdA = b.cdA, shiftTime = b.shiftTime,
		launchRpm = b.launchRpm, nosLvl = 0,
	}
	local hpMul = 1
	for _, u in Config.UPGRADES do
		local lv = math.clamp(math.floor(tonumber(levels and levels[u.id]) or 0), 0, u.max)
		if u.hp then hpMul += u.hp * lv end
		if u.grip then st.grip += u.grip * lv end
		if u.mass then st.mass += u.mass * lv end
		if u.shift then st.shiftTime += u.shift * lv end
		if u.redline then st.redline += u.redline * lv end
		if u.nos then st.nosLvl = lv end
	end
	st.hp = b.hp * hpMul
	local best = 0
	for r = 1000, st.redline, 50 do
		best = math.max(best, shape(st, r) * r)
	end
	st.k = st.hp * 745.7 / (best * TAU / 60) -- torque scale so peak power = hp
	return st
end

function Physics.torque(st, rpm)
	return st.k * shape(st, rpm)
end

function Physics.new(st)
	return { t = 0, x = 0, v = 0, gear = 1, rpm = st.idle, shiftT = 0, nosT = 0, nosUsed = false,
		launched = false, finished = false, et = nil, trap = nil, limiter = false, spin = false }
end

-- returns "PERFECT" / "GOOD" / "EARLY" or nil if it can't shift
function Physics.shift(st, s)
	if not s.launched or s.finished or s.shiftT > 0 or s.gear >= #st.gears then
		return nil
	end
	local f = s.rpm / st.redline
	s.shiftT = st.shiftTime
	s.pendingGear = s.gear + 1
	if f >= 0.9 then
		return "PERFECT"
	elseif f >= 0.78 then
		return "GOOD"
	end
	return "EARLY"
end

function Physics.nitrous(st, s)
	if st.nosLvl <= 0 or s.nosUsed or not s.launched or s.finished then
		return false
	end
	s.nosUsed = true
	s.nosT = 2.5 + 0.5 * st.nosLvl
	return true
end

function Physics.step(st, s, dt)
	if not s.launched or s.finished then
		return
	end
	s.t += dt
	local wheelRpm = s.v / st.tire * st.gears[s.gear] * st.final * 60 / TAU
	local force = 0
	if s.shiftT > 0 then
		s.shiftT -= dt
		s.rpm = math.max(st.idle, wheelRpm)
		s.spin = false
		if s.shiftT <= 0 then
			s.gear = s.pendingGear or s.gear
			s.pendingGear = nil
		end
	else
		local rpm = wheelRpm
		if s.gear == 1 and rpm < st.launchRpm then
			rpm = st.launchRpm -- clutch slipping off the line
		end
		s.limiter = rpm >= st.redline
		rpm = math.min(rpm, st.redline)
		local tq = if s.limiter then 0 else Physics.torque(st, rpm)
		if s.nosT > 0 then
			tq *= 1 + 0.2 * st.nosLvl
			s.nosT -= dt
		end
		force = tq * st.gears[s.gear] * st.final * 0.88 / st.tire
		local gripMax = st.mass * 9.81 * st.grip * 0.62
		s.spin = force > gripMax
		if s.spin then
			force = gripMax * 0.92
		end
		s.rpm = rpm
	end
	local drag = 0.6 * st.cdA * s.v * s.v + 0.015 * st.mass * 9.81
	s.v = math.max(0, s.v + (force - drag) / st.mass * dt)
	s.x += s.v * dt
	if s.x >= Config.QUARTER_M then
		s.finished = true
		s.et = s.t
		s.trap = s.v * 2.23694
	end
end

-- a perfect run (auto-shift at 95%), used for the garage estimate
function Physics.estimate(levels)
	local st = Physics.build(levels)
	local s = Physics.new(st)
	s.launched = true
	local dt = 1 / 120
	while not s.finished and s.t < 40 do
		if st.nosLvl > 0 and not s.nosUsed and s.t > 1 then
			Physics.nitrous(st, s)
		end
		if s.shiftT <= 0 and s.rpm >= st.redline * 0.95 then
			Physics.shift(st, s)
		end
		Physics.step(st, s, dt)
	end
	return s.et or 40, s.trap or 0, st
end

return Physics
