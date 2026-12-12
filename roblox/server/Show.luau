-- Car shows: five judges fill in a 100-point score sheet (20 each), the crowd votes, plus special awards.
-- Same scoring as the web game: graded on a curve against the other cars, weighted toward the show's theme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Net = require(script.Parent.Net)
local Profile = require(script.Parent.Profile)
local Opp = require(script.Parent.Opponents)
local Events = require(script.Parent.Events)
local D = Street.D

local Show = {}
local rng = Random.new()
local FIN = { gloss = 4, metal = 6, pearl = 7, matte = 7, candy = 9, chrome = 10, shift = 10 }
local SHOW_BY = {}
for _, s in D.SHOWS do SHOW_BY[s.id] = s end

local function engineParts(b)
	local n = 0
	for _, s in D.SLOTS do
		if (s.cat == "engine" or s.cat == "power") and Street.optOf(b, s.id).id ~= "stock" then n += 1 end
	end
	return n
end

function Show.score(b, show)
	local st = Street.computeStats(b)
	local p = b.paint or {}
	local function has(s, ids)
		return table.find(ids, Street.optOf(b, s).id) ~= nil
	end
	local function sty(s) return Street.optOf(b, s).sty or 0 end
	local fin = FIN[p.finish or "gloss"] or 4
	local wrap = 0
	for _, w in D.WRAPS do if w.id == (p.wrap or "none") then wrap = w.sty or 0 end end
	local c = {}
	c.paint = fin * 2 + wrap * 1.5 + (if p.c and p.c ~= D.CARS[b.car].color then 3 else 0)
	c.wheels = sty("wheels") * 1.4 + (Street.optOf(b, "wsize").size or 0) * 1.2 + (if has("brakes", { "bbk" }) then 4 else 0)
	c.stance = st.low * 2.2 + (if b.air and has("susp", { "air" }) then 10 else 0) + (if has("flares", { "wide" }) then 10 else 0) + (if has("susp", { "coil" }) then 3 else 0)
	c.lift = st.lift * 2.2 + (if has("tires", { "mt" }) then 8 elseif has("tires", { "at" }) then 4 else 0) + (if has("rack", { "lightbar", "both" }) then 4 else 0) + (if has("front", { "bullbar" }) then 3 else 0)
	c.power = math.min(40, st.hp / 22) + (if has("hood", { "blower", "scoop" }) then 6 else 0) + (if has("super", { "roots", "screw", "cent", "bigscrew", "twinroots" }) then 4 else 0)
		+ (if has("power", { "twin", "turbo2", "quad" }) then 4 else 0) + (if has("super", { "twinroots" }) then 3 else 0) + (if has("swap", { "v10", "v12", "v16" }) then 4 else 0)
	c.aero = 0
	for _, s in { "front", "skirts", "flares", "rear", "wing", "pins" } do
		if Street.SLOT[s] then c.aero += sty(s) end
	end
	c.lights = (if has("glow", { "rgb" }) then 14 elseif has("glow", { "single" }) then 9 else 0) + (if has("halo", { "halo" }) then 5 else 0) + (if has("lights", { "led" }) then 3 else 0)
		+ (if has("rack", { "lightbar", "both" }) then 6 else 0) + (if has("tint", { "mirror", "limo" }) then 3 else 0)
	c.bass = (st.bass or 0) * 8
	c.sound = st.sound * 12
	local bias = show.bias or {}
	local function w(k) return bias[k] or 1 end
	local total = 0
	for k, v in c do total += v * w(k) end
	local clean = 1 - math.min(1, b.dirt or 0) * 0.4 + (if b.shine then 0.06 else 0)
	total = (total * 0.55 + st.style * 0.6) * (0.8 + 0.2 * clean)
	local sec = {
		ext = (c.paint * w("paint") + c.aero * 0.8 * w("aero")) * clean,
		whl = c.wheels * w("wheels") + c.stance * 0.7 * w("stance") + c.lift * 0.7 * w("lift"),
		eng = (c.power * w("power") + engineParts(b) * 2.2 + c.sound * 0.4 * w("sound")) * clean,
		int = c.bass * w("bass") + c.lights * 0.8 * w("lights") + st.style * 0.08,
		imp = total,
	}
	return { total = total, c = c, sec = sec }
end

-- three shows a day (a rookie meet while you're new)
function Show.today(lvl)
	local t = os.date("!*t")
	local k = t.year * 372 + (t.month - 1) * 31 + t.day
	local out = {}
	if lvl <= 2 then
		table.insert(out, SHOW_BY.rookie)
		local rest = {}
		for _, s in D.SHOWS do if not s.rookie then table.insert(rest, s) end end
		for i = 0, 1 do
			local s = rest[((k + i * 3) % #rest) + 1]
			if not table.find(out, s) then table.insert(out, s) end
		end
	else
		for i = 0, 2 do
			local s = D.SHOWS[((k + i * 3) % #D.SHOWS) + 1]
			if not table.find(out, s) then table.insert(out, s) end
		end
	end
	return out
end

function Show.prize(s, lvl)
	local k = (if s.big then 1.5 else 1) * (1 + lvl * 0.1)
	return { math.round(700 * k), math.round(350 * k), math.round(150 * k) }
end

local JUDGE_KEYS = { "ext", "whl", "eng", "int", "imp" }
local OTHER = { "Marco", "Jess", "DJ Turbo", "Grandpa Gus", "Kayla", "Rico", "Lena", "Bo", "Tasha", "Wes" }

function Show.enter(p, showId, detail)
	local d = Profile.get(p)
	local me = Profile.cur(p)
	local show = SHOW_BY[showId]
	if not (d and me and show) or p:GetAttribute("Racing") then return end
	local lvl = Profile.level(p)
	local ok = false
	for _, s in Show.today(lvl) do if s == show then ok = true end end
	if not ok then return end
	if detail == "wash" then
		if not Profile.spend(p, 150) then return end
		me.dirt = math.min(me.dirt or 0, 0.12)
		me.shine = false
	elseif detail == "full" then
		if not Profile.spend(p, 450) then return end
		me.dirt = 0
		me.shine = true
	end
	local seed = rng:NextInteger(1, 1e6)
	local entries = { { name = p.DisplayName, me = true, build = me } }
	for i = 0, 4 do
		local b = Opp.randomBuild(seed + i * 17, show.theme, nil, if show.rookie then 0 else math.clamp(lvl + rng:NextInteger(-1, 2), 1, 10))
		table.insert(entries, { name = OTHER[((seed + i * 3) % 10) + 1], build = b })
	end
	local sig = table.concat({ me.car, game:GetService("HttpService"):JSONEncode(me.parts), tostring(me.paint.c), tostring(me.paint.finish), tostring(me.paint.wrap), tostring(me.air) }, "|")
	local repeatBuild = d.lastShowSig == sig
	for _, e in entries do
		e.s = Show.score(e.build, show)
		e.base = e.s.total * (if e.me and repeatBuild then 0.7 else 1)
	end
	local function mx(k)
		local m = 1
		for _, e in entries do m = math.max(m, if k == "base" then e.base else (e.s.c[k] or 0)) end
		return m
	end
	local themeKeys = {}
	for k in show.bias or {} do table.insert(themeKeys, k) end
	local function carFit(e)
		if not show.cars then return 0 end
		return if table.find(show.cars, e.build.car) then 0.3 else -0.15
	end
	local function themeOf(e)
		local v
		if #themeKeys > 0 then
			v = 0
			for _, k in themeKeys do v += (e.s.c[k] or 0) / mx(k) end
			v /= #themeKeys
		else
			v = e.base / mx("base")
		end
		return math.max(0, v + carFit(e))
	end
	local function smx(k)
		local m = 1
		for _, e in entries do m = math.max(m, e.s.sec[k]) end
		return m
	end
	for _, e in entries do
		local rel, th = e.base / mx("base"), themeOf(e)
		e.judges = {}
		e.sheet = 0
		for _, k in JUDGE_KEYS do
			local cat = e.s.sec[k] / smx(k)
			local v = math.clamp(math.round((3 + 17 * (0.55 * cat + 0.25 * rel + 0.2 * th) + (rng:NextNumber() * 1.6 - 0.8)) * 2) / 2, 2, 20)
			table.insert(e.judges, v)
			e.sheet += v
		end
		e.crowd = math.round(40 * rel + 30 * th + e.s.c.bass * 3 + e.s.c.lights * 1.2 + e.s.c.sound + rng:NextNumber() * 12)
		e.score = e.sheet + e.crowd * 0.12
	end
	local ranked = table.clone(entries)
	table.sort(ranked, function(a, b) return a.score > b.score end)
	local place = table.find(ranked, entries[1]) - 1
	local mine = entries[1]
	local prize = Show.prize(show, lvl)
	local cash = if place < 3 then prize[place + 1] else math.round(40 + lvl * 10)
	local rep = ({ 160, 90, 50 })[place + 1] or 20
	local awards = {}
	for _, a in { { "🎨 Best Paint", "ext" }, { "🔧 Best Engine", "eng" }, { "📏 Best Wheels", "whl" } } do
		local best = entries[1]
		for _, e in entries do if e.s.sec[a[2]] > best.s.sec[a[2]] then best = e end end
		if best == mine then table.insert(awards, a[1]) end
	end
	local crowdBest = entries[1]
	for _, e in entries do if e.crowd > crowdBest.crowd then crowdBest = e end end
	if crowdBest == mine then table.insert(awards, "📣 People's Choice") end
	cash += #awards * math.round(prize[3] * 0.8)
	rep += #awards * 25
	pcall(Events.points, p, ({ 15, 10, 5 })[place + 1] or 2, "car show")
	d.shows += 1
	d.lastShowSig = sig
	if place == 0 then d.showWins += 1 Profile.trophy(p, "show1") end
	if d.shows >= 5 then Profile.trophy(p, "show5") end
	if #awards >= 2 then Profile.trophy(p, "awards2") end
	if mine.sheet >= 85 then Profile.trophy(p, "sheet85") end
	if p:GetAttribute("Title") == nil and d.title ~= "" then p:SetAttribute("Title", d.title) end
	Profile.earn(p, cash)
	Profile.addRep(p, rep)
	me.dirt = math.min(1, (me.dirt or 0) + 0.05)
	me.shine = false
	local list = {}
	for _, e in ranked do
		table.insert(list, { name = e.name, me = e.me or false, car = D.CARS[e.build.car].name, judges = e.judges, sheet = e.sheet, crowd = e.crowd, score = math.round(e.score * 10) / 10 })
	end
	Profile.push(p)
	Net.fire(p, "Show", { type = "results", show = show.name, place = place + 1, cash = cash, rep = rep, awards = awards, list = list, repeatBuild = repeatBuild })
end

function Show.init()
	Net.on("Show", function(p, what, a, b)
		if what == "list" then
			local lvl = Profile.level(p)
			local out = {}
			for _, s in Show.today(lvl) do table.insert(out, { id = s.id, name = s.name, desc = s.desc, prize = Show.prize(s, lvl), cars = s.cars }) end
			local car = Profile.cur(p)
			Net.fire(p, "Show", { type = "list", shows = out, dirt = car and car.dirt or 0 })
		elseif what == "enter" then
			Show.enter(p, a, b)
		end
	end, 0.5)
end

return Show
