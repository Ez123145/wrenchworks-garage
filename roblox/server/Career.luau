-- Street Tuners career: crews, The List, no-prep and midnight street races, tournaments, test runs, the daily
-- challenge, Street Legends, trophies, titles and secret codes. Works out the opponent and the payout for every race.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local Opp = require(script.Parent.Opponents)
local Events = require(script.Parent.Events)
local D = Street.D

local Career = {}
local rng = Random.new()
local LEG_BY = {}
for _, L in D.LEGENDS do LEG_BY[L.id] = L end
local TROPHY_BY = {}
for _, t in D.TROPHIES do TROPHY_BY[t[1]] = t end
local CODES = {
	["405"] = { msg = "🌃 Welcome to the 405. You unlocked \"Midnight 405\" paint.", paint = "#0d1626" },
	SLEEPER = { msg = "😴 Shh... You unlocked \"Primer Gray\" paint. Nobody will see you coming.", paint = "#6b6f73" },
	MADEINAMERICA = { msg = "🇺🇸 MADE IN AMERICA! You unlocked \"Freedom Red\" paint and the title \"Certified Freedom\".", paint = "#b22234", title = "Certified Freedom" },
	CASHDAYS = { msg = "💵 Cash Days! Here's $405 for gas money.", cash = 405 },
	FLASHTHELIGHT = { msg = "🔦 You flashed the light... a Street Legend will show up in your next Heads-up race.", legend = true },
	SENDIT = { msg = "🚀 You got the title \"Full Sender\".", title = "Full Sender" },
	NOPREP = { msg = "🧴 No prep, no problem. You unlocked \"Bleach Box White\" paint.", paint = "#eef3f6" },
	BURNDOWN = { msg = "🔥 Nobody wants to stage first... You got the title \"Burndown King\".", title = "Burndown King" },
	RAVEN = { msg = "🐦‍⬛ The Raven flies. You unlocked \"Raven Black\" paint.", paint = "#07080a" },
	HAYBALE = { msg = "🌾 Lucky hay bale! You unlocked \"Hay Gold\" paint.", paint = "#d9b44a" },
	PINKSLIPS = { msg = "📄 Old school! You got the title \"Pink Slip Pro\".", title = "Pink Slip Pro" },
	FIREBALL = { msg = "🔥 You unlocked \"Fireball Orange\" paint.", paint = "#ff5a1f" },
}
Career.NOPREP = { mu = 0.74, name = "No-prep street" }
Career.NIGHT = { mu = 0.86, name = "Midnight street" }

local function today()
	return os.date("!%Y-%m-%d")
end

function Career.trophy(p, id)
	local d = Profile.get(p)
	if not d or d.trophies[id] then return end
	d.trophies[id] = os.time()
	local t = TROPHY_BY[id]
	if t then Profile.toast(p, "🏆 Trophy: " .. t[2]) end
end

function Career.addTitle(p, t)
	local d = Profile.get(p)
	if not d then return end
	if not table.find(d.titles, t) then table.insert(d.titles, t) end
	d.title = t
	p:SetAttribute("Title", t)
end

function Career.crewUnlocked(d, ci)
	return ci == 0 or (d.crews[ci] or 0) >= #D.CREWS[ci].racers
end

function Career.rematchMult(d, key, bump)
	local n = d.rm[key] or 0
	if bump then d.rm[key] = n + 1 end
	return math.max(0.05, 0.5 * 0.6 ^ n)
end

-- the player's car stats, with legend parts they own and OG Instincts
function Career.playerStats(p, b)
	local d = Profile.get(p)
	b.legParts = d and d.legParts or {}
	local st = Street.computeStats(b)
	if d and d.legParts.og then
		st.hp, st.tq, st.mu = math.round(st.hp * 1.06), math.round(st.tq * 1.06), (st.mu or 1) * 1.05
		st.ogInst = true
	end
	return st
end

function Career.dailyTarget(p)
	local d = Profile.get(p)
	if d.daily.d ~= today() then
		local st = Career.playerStats(p, table.clone(Profile.cur(p)))
		local et = Street.simulate(st, { skill = 0.97 }).et
		d.daily = { d = today(), done = false, target = math.round((et - 0.3) * 100) / 100 }
	end
	return d.daily.target
end

local function pickLegend(d, force)
	local function ok(L)
		return L.et and (L.id ~= "nova" or not force)
	end
	for _ = 1, 12 do
		local r, rar = rng:NextNumber() * 100, "common"
		for _, k in D.RAR_ORDER do
			r -= D.RAR[k].w
			if r <= 0 then rar = k break end
		end
		local pool = {}
		for _, L in D.LEGENDS do if L.rar == rar and ok(L) then table.insert(pool, L) end end
		if #pool > 0 then return pool[rng:NextInteger(1, #pool)] end
	end
	return D.LEGENDS[rng:NextInteger(1, #D.LEGENDS)]
end

local function legendSpec(d, L)
	if not d.legends[L.id] and d.legFound[L.id] ~= "lost" then d.legFound[L.id] = "met" end
	local o = Opp.legend(L)
	o.cash = 0
	o.rep = 0
	return o, { dist = "quarter", tree = "sport", title = "⚡ STREET LEGEND · " .. D.RAR[L.rar].n:upper() }
end

-- returns opponent spec + race options, or nil (with a toast) if the race isn't allowed
function Career.makeOpp(p, req, myst)
	local d = Profile.get(p)
	local lvl = Profile.level(p)
	local mode = req.mode
	local myEt = Street.simulate(myst, { skill = 0.97 }).et
	local function deny(msg)
		Profile.toast(p, msg)
		return nil, nil
	end
	local dist = if req.dist == "eighth" or req.dist == "half" then req.dist else "quarter"
	local tree = if req.tree == "pro" then "pro" else "sport"
	if mode == "quick" then
		if d.legendNext or (lvl >= 2 and rng:NextNumber() < 0.5) then
			local force = d.legendNext
			d.legendNext = false
			return legendSpec(d, pickLegend(d, force))
		end
		local o = Opp.quick(lvl, myEt - 0.12 + (rng:NextNumber() * 0.5 - 0.25))
		return o, { dist = dist, tree = tree }
	elseif mode == "crew" then
		local ci, ri = tonumber(req.c), tonumber(req.r)
		if not ci or not ri or not D.CREWS[ci + 1] then return nil, nil end
		if not Career.crewUnlocked(d, ci) then return deny("🔒 Beat the crew before this one first.") end
		if ri > (d.crews[ci + 1] or 0) or ri >= #D.CREWS[ci + 1].racers then return deny("Beat the racers before this one first.") end
		local o = table.clone(Opp.crew(ci, ri))
		local C = D.CREWS[ci + 1]
		return o, { dist = C.dist, tree = C.tree, title = C.name:upper() .. " · " .. (ri + 1) .. " of " .. #C.racers .. (if o.boss then " · BOSS" elseif o.mini then " · ⭐ MINI-BOSS" else "") }
	elseif mode == "ladder" then
		if lvl < 2 then return deny("🔒 The List unlocks at Rep level 2.") end
		local pos = tonumber(req.p)
		if not pos or pos < 1 or pos > 10 then return nil, nil end
		local nextPos = math.min(10, d.ladder - 1)
		if pos ~= nextPos and pos <= d.ladder then return deny("Call out the racer one spot above you.") end
		local o = table.clone(Opp.ladder(pos))
		return o, { dist = "eighth", tree = "pro", title = "📋 THE LIST · CALLOUT #" .. pos }
	elseif mode == "street" then
		if req.m == "night" then
			if rng:NextNumber() < 0.02 then
				local o, opts = legendSpec(d, LEG_BY.nova)
				opts.tree, opts.night, opts.mu, opts.dist = "flash", true, Career.NIGHT.mu, "eighth"
				return o, opts
			end
			local names = { "Phantom", "Blackout", "Midnight Max", "Lights-Out Larry", "Night Owl" }
			local o = Opp.quick(lvl, myEt - 0.1, names[rng:NextInteger(1, #names)])
			o.cash, o.rep = math.round(o.cash * 1.3), math.round(o.rep * 1.3)
			o.street = "night"
			return o, { dist = "eighth", tree = "flash", mu = Career.NIGHT.mu, night = true, title = "🔦 MIDNIGHT · FLASHLIGHT START" }
		else
			local o = Opp.quick(lvl, myEt - 0.05)
			o.cash, o.rep = math.round(o.cash * 1.3), math.round(o.rep * 1.3)
			o.street = "noprep"
			return o, { dist = "eighth", tree = "sport", mu = Career.NOPREP.mu, title = "🧴 NO-PREP STREET · LOW GRIP" }
		end
	elseif mode == "tour" then
		if lvl < 2 then return deny("🔒 Tournaments unlock at Rep level 2.") end
		local round = math.clamp(tonumber(req.round) or 0, 0, 2)
		if round > 0 and not (d.tour and d.tour.round == round) then return nil, nil end
		if round == 0 then d.tour = { round = 0, prize = 1200 + lvl * 250, dist = dist, tree = tree } end
		local o = Opp.quick(lvl, myEt + ({ -0.05, -0.25, -0.45 })[round + 1])
		o.skill = ({ 0.96, 0.98, 0.995 })[round + 1]
		o.rtMean = ({ 0.14, 0.1, 0.06 })[round + 1]
		o.redP = 0.012
		o.cash = math.round(o.cash * 0.4)
		o.name = ({ "Round 1: ", "Semifinal: ", "Final: " })[round + 1] .. o.name
		o.tour = round
		return o, { dist = d.tour.dist, tree = d.tour.tree, title = "🏆 TOURNAMENT · " .. ({ "ROUND 1", "SEMIFINAL", "FINAL" })[round + 1] .. " · WIN $" .. d.tour.prize }
	elseif mode == "test" then
		return { solo = true, name = "Clock" }, { dist = dist, tree = tree, title = "⏱ TEST RUN" }
	elseif mode == "daily" then
		local target = Career.dailyTarget(p)
		if d.daily.done then return deny("Daily challenge already done. New one tomorrow!") end
		return { solo = true, name = "Clock", daily = target }, { dist = "quarter", tree = "sport", title = "📅 DAILY · BEAT " .. string.format("%.2f", target) .. "s" }
	elseif mode == "event" or mode == "rival" then
		return Events.makeOpp(p, req, myst)
	elseif mode == "sb" then
		local sb = d.sb
		if not sb then return deny("Start a speed build first.") end
		-- the AI builds the same car with the same budget, as well as it can
		local best
		for i = 1, 24 do
			local b = Opp.randomBuild(rng:NextInteger(1, 1e6), nil, sb.car, 10)
			local cost = 0
			for slot, id in b.parts do
				local o = Street.optOf(b, slot)
				local pre = (D.CARS[sb.car].preset or {})[slot]
				if pre ~= id then cost += o.price or 0 end
			end
			if cost <= sb.budget then
				local st = Street.computeStats(b)
				local et = Street.simulate(st, { skill = 0.97 }).et
				if not best or et < best.et then best = { b = b, st = st, et = et } end
			end
			if i % 6 == 0 then task.wait() end
		end
		if not best then
			local b = Street.newBuild(sb.car)
			best = { b = b, st = Street.computeStats(b) }
		end
		return { name = "Speed Builder " .. Opp.NAMES[rng:NextInteger(1, #Opp.NAMES)], build = best.b, st = best.st, skill = 0.96, rtMean = 0.12, redP = 0.02, cash = 0, rep = 0, sbRace = true },
			{ dist = "quarter", tree = "sport", title = "⏱ SPEED BUILD · " .. D.CARS[sb.car].name:upper() .. " · $" .. sb.budget .. " BUDGET" }
	elseif mode == "legend" then
		local L = LEG_BY[req.id]
		if not L or not d.legFound[L.id] then return deny("You haven't met that Street Legend yet.") end
		return legendSpec(d, L)
	end
	return nil, nil
end

-- pays out a finished race; returns { cash, rep, notes, again }
function Career.reward(p, race, r, o, win)
	local d = Profile.get(p)
	local res = { cash = 0, rep = 0, notes = {} }
	if not d then return res end
	local spec = o.spec or {}
	local req = race.opts.req or {}
	local function note(t) table.insert(res.notes, t) end
	local red = r.red or false
	d.races += 1
	-- records and skill trophies
	if not red and r.et then
		local key = race.distKey
		d.bests[key] = d.bests[key] or {}
		local b = d.bests[key]
		if not b.et or r.et < b.et then
			if b.et then note(string.format("🔥 New best %s time: %.3f", key == "eighth" and "⅛ mile" or key == "half" and "½ mile" or "¼ mile", r.et)) end
			d.bests[key] = { et = math.round(r.et * 1000) / 1000, car = r.build.car }
		end
		if key == "quarter" then
			if d.best == 0 or r.et < d.best then d.best = math.round(r.et * 1000) / 1000 end
			if r.et < 12 then Career.trophy(p, "sub12") end
			if r.et < 10 then Career.trophy(p, "sub10") end
			if r.et < 8 then Career.trophy(p, "sub8") end
		end
		if r.rt and r.rt >= 0 then
			if d.bestRt == 0 or r.rt < d.bestRt then d.bestRt = math.round(r.rt * 1000) / 1000 end
			if r.rt < 0.01 then Career.trophy(p, "rt000") end
			if r.rt < 0.05 then Career.trophy(p, "rt050") end
		end
	end
	if red then Career.trophy(p, "redlight") end
	if r.launchQ == "perfect" then Career.trophy(p, "launch") end
	d.stats.perfect += r.shifts.perfect
	if r.shifts.perfect > 0 then Career.trophy(p, "perfect") end
	if d.stats.perfect >= 25 then Career.trophy(p, "perfect25") end
	if r.c.nosOn then d.stats.nos += 1 Career.trophy(p, "nos") end
	table.insert(d.slips, { car = r.build.car, d = race.distKey, rt = r.rt, t60 = r.c.ft60, et = r.et, mph = r.trap and math.floor(r.trap), red = red,
		res = if o.solo then "test" elseif win then "W" else "L" })
	while #d.slips > 20 do table.remove(d.slips, 1) end

	if o.solo then
		res.rep = 10
		if spec.daily and not red and r.et and r.et < spec.daily and not d.daily.done then
			d.daily.done = true
			res.cash += 600
			res.rep += 100
			note("📅 Daily challenge done! +$600")
		elseif spec.daily then
			note(string.format("📅 Not quite. You need under %.2fs.", spec.daily))
		end
	elseif win then
		d.wins += 1
		Career.trophy(p, "win1")
		if d.wins >= 10 then Career.trophy(p, "win10") end
		if r.build.car == "kei" then Career.trophy(p, "keiwin") end
		if race.distKey == "half" then Career.trophy(p, "halfmile") end
		if race.mode == "pvp" then
			local lvl = Profile.level(p)
			res.cash, res.rep = math.floor((150 + lvl * 50) * 1.5), 15 + lvl * 4
		else
			res.cash, res.rep = spec.cash or 0, spec.rep or 0
		end
		if req.mode == "crew" and spec.crew then
			local ci, ri = spec.crew, spec.idx
			if d.crews[ci + 1] == ri then
				d.crews[ci + 1] += 1
				if spec.boss then
					note("👑 You beat the " .. D.CREWS[ci + 1].name .. "!")
					if ci == 0 then Career.trophy(p, "crew1") end
					if ci == 3 then Career.trophy(p, "crew3") end
					if ci == 4 then Career.trophy(p, "crew5") end
					if ci == 9 then Career.trophy(p, "crew10") end
					if ci == 4 and not d.surprise then
						d.surprise = true
						note("👀 Something is coming... 5 new crews just showed up in the Race menu.")
					elseif D.CREWS[ci + 2] then
						note("🔓 Next crew unlocked: " .. D.CREWS[ci + 2].name)
					end
				end
			else
				local m = Career.rematchMult(d, "c" .. ci .. "-" .. ri, true)
				res.cash, res.rep = math.round(res.cash * m), math.round(res.rep * m)
				note("Rematch pay: " .. math.round(m * 100) .. "%")
			end
		elseif req.mode == "ladder" and spec.ladder then
			local pos = spec.ladder
			if pos < d.ladder then
				d.ladder = pos
				note("📋 You took spot #" .. pos .. " on The List!")
				if pos <= 5 then Career.trophy(p, "list5") end
				if pos == 1 then Career.trophy(p, "list1") end
			else
				local m = Career.rematchMult(d, "L" .. pos, true)
				res.cash, res.rep = math.round(res.cash * m), math.round(res.rep * m)
				note("Rematch pay: " .. math.round(m * 100) .. "%")
			end
		elseif req.mode == "tour" and spec.tour then
			if spec.tour == 2 then
				res.cash += d.tour.prize
				res.rep += 250
				note("🏆 TOURNAMENT CHAMPION! +$" .. d.tour.prize)
				Career.trophy(p, "tour")
				d.tour = nil
			else
				d.tour.round = spec.tour + 1
				note("➡️ On to the " .. (if spec.tour == 0 then "semifinal" else "final") .. "...")
				res.again = { mode = "tour", round = spec.tour + 1 }
			end
		end
		if spec.legend then
			local L = LEG_BY[spec.legend]
			if not d.legends[L.id] then
				d.legends[L.id] = os.time()
				d.legFound[L.id] = "beaten"
				local t = L.name .. " Slayer"
				Career.addTitle(p, t)
				if not table.find(d.xPaints, L.col) then table.insert(d.xPaints, L.col) end
				if L.part then d.legParts[L.part.id] = true end
				if L.id == "nova" then
					d.legParts.og = true
					Career.trophy(p, "oghunter")
				end
				note("📼 " .. D.RAR[L.rar].i .. " " .. L.name .. " beaten! You won ⭐ " .. (if L.part then L.part.name else "") .. (if L.id == "nova" then " + ☠️ OG Instincts" else "") .. ", the title \"" .. t .. "\" and their paint.")
				local all = true
				for _, x in D.LEGENDS do if not d.legends[x.id] then all = false end end
				if all then Career.trophy(p, "legends") end
				res.rep += 200
			else
				note("😎 Beat " .. L.name .. " again. Bragging rights!")
			end
		end
		Profile.earn(p, res.cash)
	else
		d.losses += 1
		res.rep = 8
		if req.mode == "tour" then
			d.tour = nil
			note("Knocked out of the tournament.")
		end
		if spec.legend then
			local L = LEG_BY[spec.legend]
			if not d.legends[L.id] then
				d.legFound[L.id] = "lost"
				note("⚡ " .. L.name .. ": \"" .. (L.rematch or "Come back when that thing's got more go.") .. "\" Saved to your 📼 Legends card. Rematch anytime.")
			end
		end
		if red then note("🔴 Red light: you left before the green.") end
	end
	if spec.sbRace then
		if win then
			res.cash += 500
			res.rep += 50
			Profile.earn(p, 500)
			note("⏱ You won the speed build! +$500")
		else
			note("⏱ Their build was faster this time. Try a different plan!")
		end
		d.sb = nil
	end
	pcall(Events.afterRace, p, req, spec, res, win, red, r.et)
	local car = d.active and d.cars[d.active]
	if car then
		car.dirt = math.min(1, (car.dirt or 0) + 0.08)
		car.shine = false
	end
	Profile.addRep(p, res.rep)
	if d.cash >= 50000 then Career.trophy(p, "rich") end
	Profile.push(p)
	return res
end

-- what the race menu shows about upcoming racers
function Career.peek(p, q)
	local d = Profile.get(p)
	if not d or type(q) ~= "table" then return end
	local out = { key = q.key }
	if q.kind == "crew" then
		local ci, ri = tonumber(q.c), tonumber(q.r)
		if not ci or not ri or not D.CREWS[ci + 1] or ri >= #D.CREWS[ci + 1].racers then return end
		if ri > (d.crews[ci + 1] or 0) or not Career.crewUnlocked(d, ci) then return end
		out.info = Opp.peek(Opp.crew(ci, ri))
	elseif q.kind == "ladder" then
		local pos = tonumber(q.p)
		if not pos or pos < 1 or pos > 10 then return end
		out.info = Opp.peek(Opp.ladder(pos))
	elseif q.kind == "daily" then
		out.info = { target = Career.dailyTarget(p), done = d.daily.done }
	else
		return
	end
	Net.fire(p, "PeekResult", out)
end

function Career.code(p, raw)
	local d = Profile.get(p)
	if not d or type(raw) ~= "string" then return end
	raw = string.upper(raw):gsub("[^A-Z0-9]", "")
	if raw == "" then return end
	local c = CODES[raw]
	if not c then Profile.toast(p, "🤔 That code does nothing... yet.") return end
	if d.codes[raw] and not c.legend then Profile.toast(p, "You already used that code.") return end
	d.codes[raw] = os.time()
	if c.paint and not table.find(d.xPaints, c.paint) then table.insert(d.xPaints, c.paint) end
	if c.title then Career.addTitle(p, c.title) end
	if c.cash then Profile.earn(p, c.cash) end
	if c.legend then d.legendNext = true end
	Career.trophy(p, "code1")
	Profile.toast(p, c.msg)
	Profile.push(p)
end

function Career.init()
	Net.on("Peek", Career.peek, 0.05)
	Net.on("Code", Career.code, 1)
	Net.on("SpeedBuild", function(p, what, a, b)
		local d = Profile.get(p)
		if not d or p:GetAttribute("Racing") then return end
		if what == "start" then
			local bud = D.SB_BUD[tonumber(a) or 0]
			local tm = D.SB_TIME[tonumber(b) or 0]
			local car = d.active and d.cars[d.active]
			if not bud or not tm or not car then return end
			local nb = require(script.Parent.Garage).newCar(car.car)
			nb.paint = table.clone(car.paint)
			d.sb = { car = car.car, budget = bud[1], left = bud[1], endT = if tm[1] > 0 then os.time() + tm[1] else 0, build = nb }
			Profile.toast(p, "⏱ Speed build started! Build the fastest " .. D.CARS[car.car].name .. " you can with " .. bud[2] .. ".")
		elseif what == "cancel" then
			d.sb = nil
		end
		Profile.push(p)
	end, 0.5)
	Net.on("SetTitle", function(p, t)
		local d = Profile.get(p)
		if not d then return end
		if t == "" or table.find(d.titles, t) then
			d.title = t
			p:SetAttribute("Title", t)
			Profile.push(p)
		end
	end, 0.3)
	-- custom race keybinds: { gas = "Space", launch = "Return", ... } (KeyCode names)
	local KB = { gas = true, launch = true, burn = true, deep = true, nos = true }
	Net.on("SetKeys", function(p, k)
		local d = Profile.get(p)
		if not d or type(k) ~= "table" then return end
		local out = {}
		for a, name in k do
			if KB[a] and type(name) == "string" and #name < 30 then
				local ok = pcall(function() return Enum.KeyCode[name] end)
				if ok then out[a] = name end
			end
		end
		d.keys = out
		Profile.push(p)
	end, 0.3)
	Opp.warm()
end

return Career
