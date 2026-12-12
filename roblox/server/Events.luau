-- Weekly events (3 races with a rule, same for everyone each week), 5-week seasons with season points,
-- a rival who calls you out, and reward tiers. Worked out from the date, like the web game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local Opp = require(script.Parent.Opponents)
local D = Street.D

local Events = {}
local WEEK0 = os.time({ year = 2026, month = 11, day = 16, hour = 0 }) -- Monday, Nov 16 2026
local WEEK = 7 * 86400
local SEASON_LEN = 5
local NAMES = { "Ricky Ramirez", "Tasha \"Two-Step\"", "Old Man Pete", "Jules Vance", "Marco \"Mudflap\"", "Sid Sprocket", "Dee Dee Diesel", "Hollis Hart" }
local SEASON_PAINT = { "#00e0c6", "#ff4fd8", "#ffb000", "#6dff3a", "#7a5cff", "#ff3355" }
local LEGEND_PAINT = "#d4af37"

function Events.week() return math.floor((os.time() - WEEK0) / WEEK) end
function Events.seasonNo() return math.floor(Events.week() / SEASON_LEN) + 1 end
function Events.weekInSeason() return Events.week() % SEASON_LEN + 1 end
function Events.cur() return D.EVENTS[(Events.week() % #D.EVENTS) + 1] end
function Events.rival() return D.RIVALS[((Events.seasonNo() - 1) % #D.RIVALS) + 1] end
function Events.daysLeft() return math.max(1, math.ceil((WEEK0 + (Events.week() + 1) * WEEK - os.time()) / 86400)) end

function Events.state(d)
	local n = Events.seasonNo()
	if d.season.n ~= n then
		d.season = { n = n, pts = 0, claimed = {}, rival = 0, rivalLost = 0, finale = false, wins = 0 }
	end
	local w = Events.week()
	if d.ev.w ~= w then d.ev = { w = w, done = { false, false, false }, best = nil, champ = false } end
	return d.season
end

-- does this car follow this week's rule? true, or the reason it doesn't
function Events.check(build, st)
	local ev = Events.cur()
	local sum = Street.simulate(st, { skill = 1 })
	local pi = Street.perfIndex(sum.et)
	if ev.id == "sleeper" then return st.hp <= 300 or ("Your car makes " .. st.hp .. " hp. Sleeper Week allows 300 hp or less.")
	elseif ev.id == "power" then return st.hp >= 600 or ("Your car makes " .. st.hp .. " hp. Big Power Week needs 600 hp or more.")
	elseif ev.id == "feather" then return st.wt <= 2700 or ("Your car weighs " .. st.wt .. " lb. Featherweight Fest allows 2,700 lb or less.")
	elseif ev.id == "small" then return st.cyl <= 4 or ("Your engine has " .. st.cyl .. " cylinders. This week is 4 cylinders or fewer.")
	elseif ev.id == "na" then return (st.tb == 0 and st.sb == 0 and st.nos == 0) or "Take off the turbo, supercharger and nitrous. All Motor Week is natural power only."
	elseif ev.id == "street" then return pi <= 650 or ("Your car is rated " .. pi .. ". Street Class allows 650 or less.")
	end
	return true
end

function Events.points(p, n, why)
	local d = Profile.get(p)
	local s = Events.state(d)
	local before = s.pts
	s.pts += n
	local hit = false
	for _, t in D.TIERS do
		if before < t.pts and s.pts >= t.pts then hit = true end
	end
	Profile.toast(p, "⭐ +" .. n .. " season points" .. (if why then " (" .. why .. ")" else "") .. (if hit then ". You reached a reward tier! Claim it in Events." else ""))
end

function Events.rivalReady(d)
	local s = Events.state(d)
	if s.rival >= 3 then return false end
	local need = ({ 3, 10, 18 })[s.rival + 1]
	return s.wins >= need and (s.rival < 2 or Events.weekInSeason() >= 4 or s.pts >= 450)
end

function Events.makeOpp(p, req, myst)
	local d = Profile.get(p)
	Events.state(d)
	local lvl = Profile.level(p)
	local myEt = Street.simulate(myst, { skill = 0.97 }).et
	local ev = Events.cur()
	if req.mode == "event" then
		local i = math.clamp(tonumber(req.i) or 0, 0, 2)
		local ok = Events.check(Profile.cur(p), myst)
		if ok ~= true then Profile.toast(p, "🚫 " .. ok) return nil, nil end
		local seed = Events.week() * 977 + i * 131
		local goal = myEt + ({ 0.12, 0, -0.14 })[i + 1] + ((seed % 7) - 3) * 0.01
		local best = Opp.pickBuild(seed, nil, Profile.cur(p).car, math.clamp(lvl + i, 0, 10), goal, 0.95)
		local done = d.ev.done[i + 1]
		return { name = NAMES[((seed + i) % #NAMES) + 1], build = best.b, st = best.st, sum = best.r,
			cash = if done then math.round(D.EV_PAY[i + 1][1] * 0.25) else D.EV_PAY[i + 1][1], rep = if done then 10 else 40 + i * 30,
			skill = 0.95 + i * 0.02, rtMean = 0.11 - i * 0.02, redP = 0.02, eventRace = i },
			{ dist = ev.dist, tree = ev.tree, title = ev.icon .. " " .. ev.name:upper() .. " · RACE " .. (i + 1) .. " of 3" }
	elseif req.mode == "rival" then
		local s = d.season
		local stage = s.rival
		if stage >= 3 then Profile.toast(p, "You already beat this season's rival!") return nil, nil end
		if not Events.rivalReady(d) and s.rivalLost == 0 then
			Profile.toast(p, "Your rival hasn't called you out yet. Win more races!") return nil, nil
		end
		local R = Events.rival()
		local seed = Events.seasonNo() * 7919 + stage * 389
		local best = Opp.pickBuild(seed, nil, nil, math.min(10, lvl + 1 + stage), myEt - ({ 0.06, 0.16, 0.28 })[stage + 1], 0.97)
		return { name = R.name, build = best.b, st = best.st, sum = best.r, cash = ({ 800, 1400, 3000 })[stage + 1], rep = ({ 80, 140, 300 })[stage + 1],
			skill = 0.98, rtMean = 0.08 - stage * 0.015, redP = 0.015, rival = stage, boss = stage == 2, line = R.lines[stage + 1] },
			{ dist = "quarter", tree = "sport", title = "😤 RIVAL · " .. R.name:upper() .. (if stage == 2 then " · SEASON FINALE" else "") }
	end
	return nil, nil
end

-- after every race: event progress, rival, season points
function Events.afterRace(p, req, spec, res, win, red, et)
	local d = Profile.get(p)
	if not d or req.mode == "pvp" then return end
	local s = Events.state(d)
	local function note(t) table.insert(res.notes, t) end
	if spec.eventRace then
		local i, ev = spec.eventRace, Events.cur()
		if not red and et and (d.ev.best == nil or et < d.ev.best) then d.ev.best = math.round(et * 1000) / 1000 end
		if win and not d.ev.done[i + 1] then
			d.ev.done[i + 1] = true
			Events.points(p, D.EV_PAY[i + 1][2], ev.name)
			if d.ev.done[1] and d.ev.done[2] and d.ev.done[3] and not d.ev.champ then
				d.ev.champ = true
				local t = ev.name .. " Champ"
				if not table.find(d.titles, t) then table.insert(d.titles, t) end
				d.title = t
				if not table.find(d.xPaints, ev.paint) then table.insert(d.xPaints, ev.paint) end
				Profile.earn(p, 500)
				res.cash += 500
				Profile.trophy(p, "event1")
				note("🏆 " .. ev.name:upper() .. " CHAMPION! +$500, the title \"" .. t .. "\" and an exclusive paint.")
			end
		elseif win then
			Events.points(p, 5, "event rematch")
		end
		return
	end
	if spec.rival then
		local st, R = spec.rival, Events.rival()
		if win then
			s.rival = math.max(s.rival, st + 1)
			Events.points(p, ({ 60, 100, 200 })[st + 1], "beat " .. R.name)
			note("💬 " .. R.name .. ": \"" .. R.win[st + 1] .. "\"")
			if st == 2 then
				s.finale = true
				local t = "Season " .. s.n .. " Champion"
				if not table.find(d.titles, t) then table.insert(d.titles, t) end
				d.title = t
				Profile.trophy(p, "season1")
				note("👑 You are the Season " .. s.n .. " Champion!")
			end
		else
			s.rivalLost += 1
			note("💬 " .. R.name .. ": \"" .. R.lose[st + 1] .. "\" Upgrade and try again from Events.")
		end
		return
	end
	if win and not spec.solo then
		s.wins += 1
		Events.points(p, if req.mode == "crew" or req.mode == "ladder" then 20 else 10, "race win")
		if Events.rivalReady(d) then
			local R = Events.rival()
			note("📞 " .. R.name .. " from " .. R.crew .. " is calling you out: \"" .. R.lines[s.rival + 1] .. "\" Race them in Events.")
		end
	end
end

-- client asks for this week's info
function Events.info(p)
	local d = Profile.get(p)
	if not d then return end
	local s = Events.state(d)
	local b = Profile.cur(p)
	local ok = if b then Events.check(b, Street.computeStats(b)) else "Pick a car first."
	local R = Events.rival()
	Net.fire(p, "Event", { type = "info", ev = Events.cur(), daysLeft = Events.daysLeft(), done = d.ev.done, best = d.ev.best, champ = d.ev.champ,
		ok = ok, season = s.n, week = Events.weekInSeason(), pts = s.pts, claimed = s.claimed, rival = { name = R.name, crew = R.crew, stage = s.rival,
		ready = Events.rivalReady(d) or (s.rivalLost > 0 and s.rival < 3), line = R.lines[math.min(3, s.rival + 1)], wins = s.wins }, seasonPaint = SEASON_PAINT[((s.n - 1) % 6) + 1] })
end

function Events.claim(p, idx)
	local d = Profile.get(p)
	local s = Events.state(d)
	local t = D.TIERS[tonumber(idx) or 0]
	if not t or s.pts < t.pts or table.find(s.claimed, idx) then return end
	table.insert(s.claimed, idx)
	if t.cash then Profile.earn(p, t.cash) end
	if t.paint then
		local c = if t.paint == "s" then SEASON_PAINT[((s.n - 1) % 6) + 1] else LEGEND_PAINT
		if not table.find(d.xPaints, c) then table.insert(d.xPaints, c) end
	end
	if t.title then
		if not table.find(d.titles, t.title) then table.insert(d.titles, t.title) end
		d.title = t.title
	end
	Profile.toast(p, "🎁 Claimed: " .. t.txt)
	Profile.push(p)
	Events.info(p)
end

function Events.init()
	Net.on("Event", function(p, what, arg)
		if what == "info" then Events.info(p)
		elseif what == "claim" then Events.claim(p, arg) end
	end, 0.3)
end

return Events
