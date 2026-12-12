-- Street Tuners menus: start screen, top bar, side menu and every screen (Hub, Garage, Dyno, Race, Cars, ...).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Street = require(Shared:WaitForChild("Street"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent.Ui)
local D = Street.D
local C = Ui.C
local make, label, button, panel = Ui.make, Ui.label, Ui.button, Ui.panel

local App = { profile = nil, screen = "hub", gCat = "engine", preview = nil, racing = false }
local Showroom
local nodes = {}

local STARTER_PRICE = { hatch = 5000, coupe = 6500, pickup = 8000 }
local function carPrice(k)
	local c = D.CARS[k]
	return (c.price ~= 0 and c.price) or STARTER_PRICE[k] or 5000
end

local function level()
	return if App.profile then Street.levelOf(App.profile.rep) else 1
end
local function cur()
	local d = App.profile
	if d and d.sb and d.sb.build then
		d.sb.build.legParts = d.legParts
		return d.sb.build
	end
	return d and d.active and d.cars[d.active]
end
local function owns(b, slot, id)
	return id == "stock" or (b.owned and b.owned[slot] and table.find(b.owned[slot], id) ~= nil)
end
local function copyBuild(b)
	local n = { car = b.car, parts = {}, paint = {}, tp = b.tp, air = b.air, owned = b.owned, fdK = b.fdK, boostK = b.boostK, gearK = b.gearK, paintOwned = b.paintOwned, legParts = b.legParts }
	for k, v in b.parts do n.parts[k] = v end
	for k, v in b.paint do n.paint[k] = v end
	return n
end
local function previewBuild()
	local b = cur()
	if not b then return nil end
	if not App.preview then return b end
	local n = copyBuild(b)
	if App.preview.id == "stock" then n.parts[App.preview.slot] = nil else n.parts[App.preview.slot] = App.preview.id end
	return n
end
App.cur = cur
App.level = level

---------------------------------------------------------------- shell
local function buildShell()
	local root = Ui.root
	-- top bar
	local top = panel({ Size = UDim2.new(1, -184, 0, 56), Position = UDim2.fromOffset(172, 10), Parent = root })
	nodes.top = top
	label({ Text = "<font color='#ff8a2b'>STREET</font> TUNERS", Font = Enum.Font.GothamBlack, TextSize = 26, Size = UDim2.fromOffset(260, 56), Position = UDim2.fromOffset(16, 0), TextWrapped = false, Parent = top })
	nodes.cash = label({ Text = "$0", Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = C.green, Size = UDim2.fromOffset(180, 56), Position = UDim2.fromOffset(250, 0), Parent = top })
	nodes.rep = label({ Text = "", TextSize = 15, Size = UDim2.fromOffset(260, 22), Position = UDim2.fromOffset(420, 8), Parent = top })
	local bar = make("Frame", { Size = UDim2.fromOffset(240, 8), Position = UDim2.fromOffset(420, 34), BackgroundColor3 = C.panel2, BorderSizePixel = 0, Parent = top }, { Ui.corner(4) })
	nodes.repBar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.gold, BorderSizePixel = 0, Parent = bar }, { Ui.corner(4) })
	nodes.carName = label({ Text = "", TextSize = 15, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -700, 0, 56), Position = UDim2.fromOffset(680, 0), Parent = top })

	-- side menu (same tabs as the web game)
	local side = panel({ Size = UDim2.fromOffset(150, 520), Position = UDim2.fromOffset(12, 76), Parent = root })
	nodes.side = side
	Ui.pad(8).Parent = side
	Ui.list(5).Parent = side
	nodes.navBtns = {}
	for i, t in { { "hub", "🏠 Hub" }, { "garage", "🔧 Garage" }, { "dyno", "📈 Dyno" }, { "race", "🏁 Race" }, { "events", "📅 Events" },
		{ "show", "🏆 Car show" }, { "online", "🌐 Online" }, { "dealer", "🚗 Cars" }, { "trophies", "🎖 Trophies" }, { "settings", "⚙ Settings" } } do
		nodes.navBtns[t[1]] = button({ Text = t[2], Size = UDim2.new(1, 0, 0, 44), TextSize = 16, LayoutOrder = i, TextXAlignment = Enum.TextXAlignment.Left, Parent = side }, function()
			App.go(t[1])
		end)
		Ui.pad(10).Parent = nodes.navBtns[t[1]]
	end
	-- page area
	nodes.page = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -186, 1, -90), Position = UDim2.fromOffset(174, 76), Parent = root })
end

local function setNav()
	for k, b in nodes.navBtns do
		b.BackgroundColor3 = if k == App.screen then C.accent else C.panel2
		b.TextColor3 = if k == App.screen then Color3.fromRGB(20, 20, 20) else C.text
	end
end

local function refreshTop()
	local d = App.profile
	if not d then return end
	nodes.cash.Text = Ui.money(d.cash)
	local lvl = level()
	local a, b = D.LEVELS[lvl + 1] or 0, D.LEVELS[lvl + 2]
	nodes.rep.Text = "⭐ Rep level " .. lvl .. (if b then "  <font color='#96a0ac'>(" .. d.rep .. " / " .. b .. ")</font>" else "  MAX")
	nodes.repBar.Size = UDim2.fromScale(if b then math.clamp((d.rep - a) / (b - a), 0, 1) else 1, 1)
	local car = cur()
	nodes.carName.Text = if car then "Driving: <b>" .. D.CARS[car.car].name .. "</b>" else ""
	if d.sb then
		nodes.cash.Text = "⏱ " .. Ui.money(d.sb.left)
		nodes.carName.Text = "<font color='#ffd02b'>SPEED BUILD</font> · budget left"
	end
end

---------------------------------------------------------------- 3D car previews on cards
local CarModel = require(Shared:WaitForChild("CarModel"))
local RunService = game:GetService("RunService")
local spinning = {}
RunService.RenderStepped:Connect(function(dt)
	for vp, info in spinning do
		if not vp.Parent then
			spinning[vp] = nil
		else
			info.a += dt * 0.6
			info.model:PivotTo(CFrame.Angles(0, info.a, 0))
		end
	end
end)

-- a little 3D window that shows a car turning slowly
local function carPreview(parent, build, size, pos, z)
	local vp = make("ViewportFrame", { Size = size, Position = pos, BackgroundColor3 = Color3.fromRGB(34, 38, 48), BorderSizePixel = 0,
		Ambient = Color3.fromRGB(150, 150, 160), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-1, -1.5, -0.6), ZIndex = z or 1, Parent = parent }, { Ui.corner(10) })
	local ok, m = pcall(CarModel.build, build, D.CARS[build.car].body)
	if not ok then return vp end
	for _, d in m:GetDescendants() do
		if d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Light") then d:Destroy() end
	end
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	local len = m:GetAttribute("Length") or 13
	local dist = len * 1.75
	cam.CFrame = CFrame.lookAt(Vector3.new(dist * 0.62, dist * 0.32, dist * 0.78), Vector3.new(0, 2.0, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	spinning[vp] = { model = m, a = math.rad(-30) }
	return vp
end

---------------------------------------------------------------- start screen
local function startScreen()
	local f = make("Frame", { BackgroundColor3 = C.bg, BackgroundTransparency = 0.05, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = Ui.root })
	nodes.start = f
	label({ Text = "<font color='#ff8a2b'>STREET</font> TUNERS", Font = Enum.Font.GothamBlack, TextSize = 54, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 60), ZIndex = 21, Parent = f })
	label({ Text = "Pick your first car. You can buy more at the dealer later.", TextSize = 20, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 128), ZIndex = 21, Parent = f })
	for i, key in D.STARTERS do
		local c = D.CARS[key]
		local s = Street.perfSummary(Street.newBuild(key))
		local card = panel({ Size = UDim2.fromOffset(320, 480), Position = UDim2.new(0.5, -500 + (i - 1) * 340, 0, 180), BackgroundColor3 = C.panel, ZIndex = 21, Parent = f })
		Ui.pad(16).Parent = card
		carPreview(card, Street.newBuild(key), UDim2.new(1, 0, 0, 170), UDim2.fromOffset(0, 0), 22)
		label({ Text = c.name, Font = Enum.Font.GothamBlack, TextSize = 26, Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 180), ZIndex = 22, Parent = card })
		label({ Text = c.desc, TextSize = 15, TextColor3 = C.muted, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 216), ZIndex = 22, Parent = card })
		label({ Text = string.format("%d hp · %d lb · %s\n¼ mile: <b>%.2f s</b> @ %d mph\nClass <b>%s</b>", s.hp, s.wt, c.drive, s.et, s.trap, s.class), TextSize = 17,
			Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 266), ZIndex = 22, Parent = card })
		button({ Text = "PICK THIS CAR", Size = UDim2.new(1, 0, 0, 54), Position = UDim2.new(0, 0, 1, -54), BackgroundColor3 = C.accent, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 20, ZIndex = 22, Parent = card }, function()
			Remotes.Pick:FireServer(key)
		end)
	end
	label({ Text = "Game by Ezra Strickland", TextSize = 14, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -40), ZIndex = 21, Parent = f })
end

---------------------------------------------------------------- stats panel (used by hub, garage, dyno)
local function meter(parent, order, name, value, maxv, newv, fmt, invert)
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order, Parent = parent })
	label({ Text = name, TextSize = 14, TextColor3 = C.muted, Size = UDim2.fromOffset(80, 30), Parent = row })
	local tr = make("Frame", { Size = UDim2.new(1, -170, 0, 8), Position = UDim2.new(0, 84, 0.5, -4), BackgroundColor3 = C.panel2, BorderSizePixel = 0, Parent = row }, { Ui.corner(4) })
	local p = math.clamp(value / maxv, 0, 1)
	local q = math.clamp((newv or value) / maxv, 0, 1)
	make("Frame", { Size = UDim2.fromScale(math.min(p, q), 1), BackgroundColor3 = C.accent, BorderSizePixel = 0, Parent = tr }, { Ui.corner(4) })
	if math.abs(q - p) > 0.003 then
		local better = if invert then q < p else q > p
		make("Frame", { Size = UDim2.fromScale(math.abs(q - p), 1), Position = UDim2.fromScale(math.min(p, q), 0), BackgroundColor3 = if better then C.green else C.red, BorderSizePixel = 0, Parent = tr }, { Ui.corner(4) })
	end
	local txt = fmt(newv or value)
	if newv and math.abs(newv - value) > 0.001 then
		local dlt = newv - value
		local better = if invert then dlt < 0 else dlt > 0
		txt ..= " <font color='" .. (if better then "#2ebe5a" else "#e64646") .. "'>" .. (if dlt > 0 then "+" else "") .. fmt(dlt) .. "</font>"
	end
	label({ Text = txt, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(110, 30), Position = UDim2.new(1, -110, 0, 0), Parent = row })
end

local function statsPanel(parent, b, nb)
	local box = panel({ Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = parent })
	Ui.pad(12).Parent = box
	Ui.list(2).Parent = box
	local a, sa = Street.perfSummary(b)
	local n = a
	if nb then n = Street.perfSummary(nb) end
	local c = D.CARS[b.car]
	label({ Text = c.name .. "  <font color='#ffd02b'>Class " .. n.class .. "</font>", Font = Enum.Font.GothamBlack, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 0, Parent = box })
	local T = Street.carTier(b.car)
	label({ Text = string.format("%s · %s car (parts up to Level %d)%s", c.drive, T.name, T.max, if sa.capped then " · <font color='#ffd02b'>HP capped</font>" else ""), TextSize = 13, TextColor3 = C.muted, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, Parent = box })
	local fi = function(v) return tostring(math.round(v)) end
	local f2 = function(v) return string.format("%.2f", v) end
	meter(box, 2, "Power", a.hp, 2000, if nb then n.hp else nil, function(v) return fi(v) .. " hp" end)
	meter(box, 3, "Torque", a.tq, 1800, if nb then n.tq else nil, function(v) return fi(v) .. " lb-ft" end)
	meter(box, 4, "Weight", a.wt, 6000, if nb then n.wt else nil, function(v) return fi(v) .. " lb" end, true)
	meter(box, 5, "¼ mile", 20 - a.et, 14, if nb then 20 - n.et else nil, function(v) return f2(20 - v) .. " s" end)
	label({ Text = string.format("¼ mile <b>%.2f s</b> @ %d mph · 0-60 %.2f s · PI %d", n.et, n.trap, n.t60, n.pi), TextSize = 14, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 6, Parent = box })
	label({ Text = "Style " .. tostring(sa.style) .. " · " .. tostring(sa.parts) .. " parts installed", TextSize = 13, TextColor3 = C.muted, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 7, Parent = box })
	return box
end

---------------------------------------------------------------- screens
local SCREENS = {}

function SCREENS.hub(page)
	local b = cur()
	local col = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(360, 600), Parent = page }, { Ui.list(10) })
	local hi = panel({ Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 0, Parent = col })
	Ui.pad(14).Parent = hi
	local d = App.profile
	label({ Text = "Welcome back, " .. Players.LocalPlayer.DisplayName .. "!", Font = Enum.Font.GothamBlack, TextSize = 20, Size = UDim2.new(1, 0, 0, 26), Parent = hi })
	label({ Text = string.format("🏆 %d wins · %d losses\n⏱ Best ¼ mile: %s\n⚡ Best reaction: %s", d.wins, d.losses, if d.best > 0 then string.format("%.3f s", d.best) else "--",
		if d.bestRt > 0 then string.format("%.3f s", d.bestRt) else "--"), TextSize = 15, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 32), Parent = hi })
	local s = statsPanel(col, b)
	s.LayoutOrder = 1
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(330, 54), LayoutOrder = 2, Parent = col }, { Ui.list(8, true) })
	button({ Text = "🏁 RACE", Size = UDim2.fromOffset(161, 54), BackgroundColor3 = C.accent, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 20, Parent = row }, function() App.go("race") end)
	button({ Text = "🔧 UPGRADE", Size = UDim2.fromOffset(161, 54), TextSize = 18, Parent = row }, function() App.go("garage") end)
end

local function partGain(b, s, o, hp0)
	if s.cat ~= "engine" and s.cat ~= "power" then
		if o.wt then return string.format("<font color='%s'>%s%d lb</font>", if o.wt < 0 then "#7dff9b" else "#ffb27d", if o.wt < 0 then "" else "+", o.wt) end
		return ""
	end
	local nb = copyBuild(b)
	if o.id == "stock" then nb.parts[s.id] = nil else nb.parts[s.id] = o.id end
	local dhp = math.round(Street.computeStats(nb).hp - hp0)
	if dhp == 0 then return "" end
	return string.format("<font color='%s'>%s%d hp</font>", if dhp > 0 then "#7dff9b" else "#ff8a8a", if dhp > 0 then "+" else "", dhp)
end

local function paintPanel(list, b)
	local function section(title, order)
		label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 17, Size = UDim2.new(1, -10, 0, 26), LayoutOrder = order, Parent = list })
	end
	section("Paint color (free)", 1)
	local grid = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 96), LayoutOrder = 2, Parent = list })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(40, 40), CellPadding = UDim2.fromOffset(6, 6), Parent = grid })
	for _, hex in D.PAINTS do
		local sw = button({ Text = "", BackgroundColor3 = Color3.fromHex(hex), Parent = grid }, function() Remotes.Paint:FireServer("c", hex) end)
		if b.paint.c == hex then make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Parent = sw }) end
	end
	local xp = App.profile and App.profile.xPaints or {}
	if #xp > 0 then
		section("⭐ Unlocked colors", 2.5)
		local g2 = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 46 * math.ceil(#xp / 9)), LayoutOrder = 3, Parent = list })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(40, 40), CellPadding = UDim2.fromOffset(6, 6), Parent = g2 })
		for _, hx in xp do
			local sw = button({ Text = "", BackgroundColor3 = Color3.fromHex(hx), Parent = g2 }, function() Remotes.Paint:FireServer("c", hx) end)
			if b.paint.c == hx then make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Parent = sw }) end
		end
	end
	for i, grp in { { "finish", "Finish", D.FINISH }, { "wrap", "Graphics", D.WRAPS } } do
		section(grp[2], 2 + i * 2)
		for j, x in grp[3] do
			local own = b.paintOwned and b.paintOwned[grp[1]] and table.find(b.paintOwned[grp[1]], x.id)
			local on = b.paint[grp[1]] == x.id
			button({ Text = x.name .. "   " .. (if on then "<font color='#2ebe5a'>✔ ON</font>" elseif own or (x.price or 0) == 0 then "<font color='#96a0ac'>OWNED</font>" else Ui.money(x.price)) .. (if x.sty then "  <font color='#ffd02b'>+" .. x.sty .. " style</font>" else ""),
				Size = UDim2.new(1, -10, 0, 38), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3 + i * 2 + j / 100, BackgroundColor3 = if on then Color3.fromRGB(40, 70, 50) else C.panel2, Parent = list }, function()
				Remotes.Paint:FireServer(grp[1], x.id)
			end)
		end
	end
end

local function tuningPanel(list, b)
	local order = 0
	local function o() order += 1 return order end
	label({ Text = "Tuning is free. Tap - / + and watch the numbers on the right change.", TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -10, 0, 20), LayoutOrder = o(), Parent = list })
	local function stepper(title, help, key, val, step, minv, maxv, fmtv, disabled)
		label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 16, Size = UDim2.new(1, -10, 0, 22), LayoutOrder = o(), Parent = list })
		if help then label({ Text = help, TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -10, 0, 30), LayoutOrder = o(), Parent = list }) end
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 40), LayoutOrder = o(), Parent = list }, { Ui.list(8, true) })
		local function send(v) if not disabled then Remotes.Tune:FireServer(key, math.clamp(v, minv, maxv)) end end
		button({ Text = "−−", Size = UDim2.fromOffset(54, 40), TextSize = 18, Parent = row }, function() send(val - step * 4) end)
		button({ Text = "−", Size = UDim2.fromOffset(54, 40), TextSize = 18, Parent = row }, function() send(val - step) end)
		label({ Text = if disabled then "--" else fmtv(val), Font = Enum.Font.GothamBlack, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(120, 40), Parent = row })
		button({ Text = "+", Size = UDim2.fromOffset(54, 40), TextSize = 18, Parent = row }, function() send(val + step) end)
		button({ Text = "++", Size = UDim2.fromOffset(54, 40), TextSize = 18, Parent = row }, function() send(val + step * 4) end)
	end
	local c = D.CARS[b.car]
	stepper("Final drive gearing", "Higher launches harder but runs out of gear sooner. Lower = more top speed.", "fdK", b.fdK or 1, 0.01, 0.85, 1.2, function(v) return string.format("%.2f", c.fd * v) end)
	stepper("Rear tire pressure", "Lower = more grip off the line but more drag. Drag racers run 14-18 psi.", "tp", b.tp or 32, 1, 14, 40, function(v) return v .. " psi" end)
	local boosted = (b.parts.power or "stock") ~= "stock" or (b.parts.super or "stock") ~= "stock" or b.parts.swap == "hemi"
	stepper("Boost", if boosted then "More boost = more power." else "Install a turbo or supercharger to adjust boost.", "boostK", b.boostK or 1, 0.05, 0.7, 1.3, function(v) return math.round(v * 100) .. "%" end, not boosted)
	if b.parts.susp == "air" then
		button({ Text = if b.air then "🟢 Air ride: AIRED OUT (tap to raise)" else "⚪ Air ride: UP (tap to air out)", Size = UDim2.new(1, -10, 0, 44), TextSize = 15, LayoutOrder = o(), Parent = list }, function()
			Remotes.Tune:FireServer("air")
		end)
	end
	if not c.ev then
		local st = Street.computeStats(b)
		label({ Text = "Gear ratios", Font = Enum.Font.GothamBlack, TextSize = 16, Size = UDim2.new(1, -10, 0, 22), LayoutOrder = o(), Parent = list })
		label({ Text = "A higher number pulls harder but runs out of revs sooner. Space your gears so each shift lands in the power band.", TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -10, 0, 30), LayoutOrder = o(), Parent = list })
		for i, g in st.gears do
			local k = (b.gearK and b.gearK[i]) or 1
			local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 36), LayoutOrder = o(), Parent = list }, { Ui.list(8, true) })
			label({ Text = "Gear " .. i, TextSize = 15, Size = UDim2.fromOffset(70, 36), Parent = row })
			button({ Text = "−", Size = UDim2.fromOffset(50, 36), TextSize = 18, Parent = row }, function() Remotes.Tune:FireServer("g" .. i, math.clamp(k - 0.02, 0.8, 1.2)) end)
			label({ Text = string.format("%.2f", g), Font = Enum.Font.GothamBlack, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(90, 36), Parent = row })
			button({ Text = "+", Size = UDim2.fromOffset(50, 36), TextSize = 18, Parent = row }, function() Remotes.Tune:FireServer("g" .. i, math.clamp(k + 0.02, 0.8, 1.2)) end)
		end
	end
	button({ Text = "RESET TUNING", Size = UDim2.new(1, -10, 0, 40), TextSize = 15, LayoutOrder = o(), Parent = list }, function() Remotes.Tune:FireServer("reset") end)
end

function SCREENS.garage(page)
	local b = cur()
	-- categories
	local cats = panel({ Size = UDim2.fromOffset(170, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page })
	Ui.pad(6).Parent = cats
	Ui.list(4).Parent = cats
	for i, c in D.CATS do
		button({ Text = c.icon .. " " .. c.name, Size = UDim2.new(1, 0, 0, 36), TextSize = 13, LayoutOrder = i, TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = if App.gCat == c.id then C.accent else C.panel2, TextColor3 = if App.gCat == c.id then Color3.fromRGB(20, 20, 20) else C.text, Parent = cats }, function()
			App.gCat = c.id
			App.preview = nil
			App.render()
		end)
	end
	-- part list
	local box = panel({ Size = UDim2.new(0, 400, 1, -10), Position = UDim2.fromOffset(180, 0), Parent = page })
	local list = Ui.scroll({ Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(8, 6), Parent = box })
	Ui.list(6).Parent = list
	if App.gCat == "paint" then
		paintPanel(list, b)
	elseif App.gCat == "tuning" then
		tuningPanel(list, b)
	else
		local hp0 = Street.computeStats(b).hp
		local lvl = level()
		local order = 0
		for _, s in D.SLOTS do
			if s.cat ~= App.gCat then continue end
			local any = false
			for _, o in s.opts do
				if o.id ~= "stock" and Street.partOk(b, s.id, o, false) ~= "Electric cars do not use this" and Street.partOk(b, s.id, o, false) ~= "Electric cars only" and not (o.truck and Street.partOk(b, s.id, o, false) == "Trucks, SUVs and vans only") and not (o.leg and not (b.legParts and b.legParts[o.id])) then any = true end
			end
			if not any then continue end
			order += 1
			local curId = b.parts[s.id] or "stock"
			local hdr = label({ Text = s.name .. (if curId ~= "stock" then "   <font color='#2ebe5a'>✔</font>" else ""), Font = Enum.Font.GothamBlack, TextSize = 16, Size = UDim2.new(1, -10, 0, 24), LayoutOrder = order * 100, Parent = list })
			local _ = hdr
			for j, o in s.opts do
				if o.leg and not (b.legParts and b.legParts[o.id]) then continue end
				local why = if o.id == "stock" then "" else Street.partOk(b, s.id, o, false)
				if why == "Electric cars do not use this" or why == "Electric cars only" or why == "Trucks, SUVs and vans only" then continue end
				local inst = curId == o.id
				local own = owns(b, s.id, o.id)
				local lock = o.lvl and o.lvl > lvl and not own and not App.profile.sb
				local sel = App.preview and App.preview.slot == s.id and App.preview.id == o.id
				local right = if inst then "<font color='#2ebe5a'>✔ INSTALLED</font>" elseif lock then "<font color='#e64646'>🔒 Level " .. o.lvl .. "</font>" elseif own then "<font color='#96a0ac'>OWNED</font>" else (if (o.price or 0) > 0 then Ui.money(o.price) else "FREE")
				local gain = partGain(b, s, o, hp0)
				local btn = button({ Text = "", Size = UDim2.new(1, -10, 0, if why ~= "" and not inst then 54 else 40), LayoutOrder = order * 100 + j,
					BackgroundColor3 = if sel then Color3.fromRGB(70, 55, 25) elseif inst then Color3.fromRGB(32, 60, 42) else C.panel2, Parent = list }, function()
					if inst then return end
					App.preview = { slot = s.id, id = o.id }
					App.render()
				end)
				label({ Text = o.name .. "  " .. gain, TextSize = 15, Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(10, 9), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = btn })
				label({ Text = right, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(120, 22), Position = UDim2.new(1, -128, 0, 9), Parent = btn })
				if why ~= "" and not inst then
					label({ Text = why, TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(255, 150, 120), Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 32), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = btn })
				end
			end
		end
	end
	-- stats + buy
	local right = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(330, 600), Position = UDim2.new(1, -330, 0, 0), Parent = page }, { Ui.list(8) })
	local nb = if App.preview then previewBuild() else nil
	statsPanel(right, b, nb).LayoutOrder = 1
	if App.preview then
		local s = Street.SLOT[App.preview.slot]
		local o
		for _, x in s.opts do if x.id == App.preview.id then o = x end end
		local why = if o.id == "stock" then "" else Street.partOk(b, s.id, o, false)
		local own = owns(b, s.id, o.id)
		local lock = o.lvl and o.lvl > level() and not own and not App.profile.sb
		local info = panel({ Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = right })
		Ui.pad(12).Parent = info
		Ui.list(6).Parent = info
		label({ Text = o.name, Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Parent = info })
		if o.info then label({ Text = o.info, TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = info }) end
		local txt = if why ~= "" then "CAN'T INSTALL" elseif lock then "🔒 REP LEVEL " .. o.lvl elseif own then "INSTALL" else "BUY " .. Ui.money(o.price or 0)
		local ok = why == "" and not lock
		button({ Text = txt, Size = UDim2.new(1, 0, 0, 50), TextSize = 20, BackgroundColor3 = if ok then C.green else C.panel2, Parent = info }, function()
			if not ok then return end
			Remotes.BuyPart:FireServer(s.id, o.id)
			App.preview = nil
		end)
		button({ Text = "Cancel", Size = UDim2.new(1, 0, 0, 34), TextSize = 14, Parent = info }, function()
			App.preview = nil
			App.render()
		end)
	end
end

local function dynoGraph(parent, st)
	local g = panel({ Size = UDim2.fromOffset(560, 330), BackgroundColor3 = Color3.fromRGB(10, 12, 16), Parent = parent })
	local plot = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -70, 1, -60), Position = UDim2.fromOffset(50, 16), ClipsDescendants = false, Parent = g })
	for i = 0, 4 do
		make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, i / 4), BackgroundColor3 = Color3.fromRGB(40, 44, 52), BorderSizePixel = 0, Parent = plot })
	end
	local dc = Street.dynoCurve(st)
	local maxV = math.max(dc.pkHp, dc.pkTq) * 1.1
	local W, H = 490, 270
	local function line(x1, y1, x2, y2, col)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		make("Frame", { Size = UDim2.fromOffset(len, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2),
			Rotation = math.deg(math.atan2(dy, dx)), BackgroundColor3 = col, BorderSizePixel = 0, Parent = plot })
	end
	label({ Text = "RPM", TextSize = 12, TextColor3 = C.muted, Size = UDim2.fromOffset(60, 16), Position = UDim2.new(0.5, -30, 1, -22), TextXAlignment = Enum.TextXAlignment.Center, Parent = g })
	label({ Text = string.format("<font color='#ff8a2b'>■ %d hp</font> @ %d rpm   <font color='#2ba0ff'>■ %d lb-ft</font>", dc.pkHp, dc.pkR, dc.pkTq), TextSize = 15, Size = UDim2.new(1, -60, 0, 20), Position = UDim2.new(0, 50, 1, -42), Parent = g })
	local pts = dc.pts
	local n = #pts
	task.spawn(function()
		for i = 2, n do
			local a, b = pts[i - 1], pts[i]
			local x1, x2 = (i - 2) / (n - 1) * W, (i - 1) / (n - 1) * W
			line(x1, H - a[2] / maxV * H, x2, H - b[2] / maxV * H, C.accent)
			line(x1, H - a[3] / maxV * H, x2, H - b[3] / maxV * H, C.blue)
			if i % 3 == 0 then task.wait() end
			if not plot.Parent then return end
		end
	end)
	return g
end

function SCREENS.dyno(page)
	local b = cur()
	local col = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(570, 600), Parent = page }, { Ui.list(10) })
	local head = panel({ Size = UDim2.fromOffset(560, 70), LayoutOrder = 0, Parent = col })
	label({ Text = "📈 DYNO", Font = Enum.Font.GothamBlack, TextSize = 24, Size = UDim2.fromOffset(200, 70), Position = UDim2.fromOffset(16, 0), Parent = head })
	button({ Text = "▶ RUN DYNO PULL", Size = UDim2.fromOffset(220, 48), Position = UDim2.new(1, -232, 0, 11), BackgroundColor3 = C.accent, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 18, Parent = head }, function()
		App.dynoRun = true
		Showroom.dynoPull(Street.computeStats(cur()).red)
		App.render()
	end)
	if App.dynoRun then
		App.dynoRun = false
		dynoGraph(col, Street.computeStats(b)).LayoutOrder = 1
	else
		label({ Text = "Strap the car to the rollers and pull it to redline. You'll see the horsepower (orange) and torque (blue) curves.", TextSize = 15, TextColor3 = C.muted, Size = UDim2.fromOffset(560, 40), LayoutOrder = 1, Parent = col })
	end
end

function SCREENS.race(page)
	local lvl = level()
	local col = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(620, 600), Parent = page }, { Ui.list(10) })
	local function card(order, title, sub, btnText, color, onClick, locked)
		local c = panel({ Size = UDim2.fromOffset(600, 96), LayoutOrder = order, BackgroundTransparency = if locked then 0.35 else 0.06, Parent = col })
		label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 21, Size = UDim2.fromOffset(380, 30), Position = UDim2.fromOffset(16, 12), Parent = c })
		label({ Text = sub, TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.fromOffset(390, 44), Position = UDim2.fromOffset(16, 44), Parent = c })
		local b = button({ Text = btnText, Size = UDim2.fromOffset(170, 56), Position = UDim2.new(1, -186, 0.5, -28), BackgroundColor3 = if locked then C.panel2 else color,
			TextColor3 = if locked or color == C.purple then C.text else Color3.fromRGB(20, 20, 20), TextSize = 18, Parent = c }, function()
			if not locked then onClick() end
		end)
		return b
	end
	card(1, "⚡ HEADS-UP RACE", "A random street racer with a car close to yours. Win " .. Ui.money(150 + lvl * 50) .. " and " .. (15 + lvl * 4) .. " rep.", "RACE", C.accent, function()
		Remotes.RequestRace:FireServer("quick")
	end)
	App.pvpBtn = card(2, "👥 RACE A PLAYER", "Race someone in this server. Pays 1.5× cash. Both of you tap it to match up.", if App.waiting then "⏳ CANCEL" else "FIND", C.purple, function()
		Remotes.RequestRace:FireServer(if App.waiting then "cancel" else "pvp")
	end)
	card(3, "🛡 CREW BATTLES", "10 crews, 15 racers each. Beat a crew's boss to unlock the next one.  <i>Coming in Phase 3</i>", "SOON", C.accent, nil, true)
	card(4, "📋 THE LIST", "The top 10 street racers in town. Work your way to #1.  <i>Coming in Phase 3</i>", "SOON", C.accent, nil, true)
	card(5, "🌙 MIDNIGHT RACES", "Big money races on the street at night.  <i>Coming in Phase 3</i>", "SOON", C.accent, nil, true)
	local tip = panel({ Size = UDim2.fromOffset(600, 70), LayoutOrder = 6, Parent = col })
	label({ Text = "<b>How to race:</b> hold <b>GAS</b> (W) to rev into the green launch zone, hit <b>LAUNCH</b> (Space) on green, then <b>SHIFT</b> (Space) when the needle hits the green shift zone. <b>N</b> = nitrous.",
		TextSize = 14, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = tip })
end

function SCREENS.dealer(page)
	local d = App.profile
	local lvl = level()
	local box = panel({ Size = UDim2.new(1, 0, 1, -10), Parent = page })
	local list = Ui.scroll({ Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8), Parent = box })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(250, 316), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for i, key in D.CAR_ORDER do
		local c = D.CARS[key]
		local T = Street.carTier(key)
		local s = Street.perfSummary(Street.newBuild(key))
		local owned = d.cars[key] ~= nil
		local active = d.active == key
		local locked = lvl < T.rep and not owned
		local card = panel({ BackgroundColor3 = if active then Color3.fromRGB(45, 38, 22) else C.panel2, LayoutOrder = i, Parent = list })
		Ui.pad(10).Parent = card
		-- show your own build (with your parts and paint) if you own it
		carPreview(card, if owned then d.cars[key] else Street.newBuild(key), UDim2.new(1, 0, 0, 120), UDim2.fromOffset(0, 0))
		label({ Text = c.name, Font = Enum.Font.GothamBlack, TextSize = 17, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 126), Parent = card })
		label({ Text = "<font color='" .. T.col .. "'>" .. T.name .. "</font> · " .. c.drive .. (if c.ev then " · ⚡ EV" else ""), TextSize = 13, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 150), Parent = card })
		label({ Text = string.format("%d hp · %d lb\n¼ mile %.2f s", s.hp, s.wt, s.et), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 172), Parent = card })
		local txt = if active then "✔ DRIVING" elseif owned then "DRIVE" elseif locked then "🔒 Rep " .. T.rep else "BUY " .. Ui.money(carPrice(key))
		if not owned and not locked and d.active and d.cars[d.active] then
			button({ Text = "🤝 TRADE IN YOUR " .. D.CARS[d.active].name:upper(), Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -72), TextSize = 11, BackgroundColor3 = C.panel, Parent = card }, function()
				Remotes.BuyCar:FireServer(key, true)
			end)
		end
		button({ Text = txt, Size = UDim2.new(1, 0, 0, 42), Position = UDim2.new(0, 0, 1, -42), TextSize = 15,
			BackgroundColor3 = if active then C.panel elseif owned then C.blue elseif locked then C.panel elseif d.cash >= carPrice(key) then C.green else Color3.fromRGB(110, 50, 50), Parent = card }, function()
			if active or locked then return end
			if owned then Remotes.SwitchCar:FireServer(key) else Remotes.BuyCar:FireServer(key) end
		end)
	end
end

local function comingSoon(title, lines)
	return function(page)
		local p = panel({ Size = UDim2.fromOffset(560, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page })
		Ui.pad(18).Parent = p
		Ui.list(8).Parent = p
		label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 24, Size = UDim2.new(1, 0, 0, 30), Parent = p })
		for i, l in lines do
			label({ Text = "• " .. l, TextSize = 16, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = p })
		end
	end
end
SCREENS.events = comingSoon("📅 Events · coming in Phase 5", { "Weekly events with special rules and prizes", "Seasons with a rival and season rewards", "Daily challenge" })
SCREENS.show = comingSoon("🏆 Car Show · coming in Phase 5", { "Show off your build's style score", "Players vote for the best car", "Win prizes and trophies" })
SCREENS.online = comingSoon("🌐 Online · coming in Phase 5", { "Race friends in your server (try 👥 RACE A PLAYER now!)", "Speed builds: build the fastest car in 3 minutes", "Leaderboards for best ¼ mile time" })
SCREENS.trophies = comingSoon("🎖 Trophies · coming in Phase 4", { "Perfect launches, perfect shifts, big wins", "Street Legends and secret codes", "Collector trophies for owning cars" })

function SCREENS.settings(page)
	local p = panel({ Size = UDim2.fromOffset(560, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page })
	Ui.pad(18).Parent = p
	Ui.list(10).Parent = p
	label({ Text = "⚙ Settings", Font = Enum.Font.GothamBlack, TextSize = 24, Size = UDim2.new(1, 0, 0, 30), Parent = p })
	button({ Text = if Showroom.active then "🚶 Walk around (leave the menu camera)" else "🎥 Back to menu camera", Size = UDim2.new(1, 0, 0, 46), TextSize = 16, LayoutOrder = 1, Parent = p }, function()
		App.walk = not App.walk
		Showroom.setActive(not App.walk)
		App.render()
	end)
	if App.settingsExtras then App.settingsExtras(p, 10) end
	label({ Text = "Street Tuners for Roblox\nGame by Ezra Strickland", TextSize = 15, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 99, Parent = p })
end

App.SCREENS = SCREENS

---------------------------------------------------------------- navigation
function App.go(name)
	if App.racing then return end
	if name ~= "garage" then App.preview = nil end
	App.screen = name
	App.render()
end

function App.render()
	if not nodes.page then return end
	local d = App.profile
	if not d then return end
	if nodes.start then
		if next(d.cars) ~= nil then
			nodes.start:Destroy()
			nodes.start = nil
		else
			return
		end
	end
	refreshTop()
	setNav()
	Ui.clear(nodes.page)
	local f = SCREENS[App.screen]
	if f and cur() then
		local ok, err = pcall(f, nodes.page)
		if not ok then warn("[Street Tuners] screen error:", err) end
	end
	if not App.walk then
		Showroom.setMode(if App.screen == "dyno" then "dyno" else "garage")
		Showroom.show(previewBuild())
	end
end

function App.setRacing(on)
	App.racing = on
	nodes.top.Visible = not on
	nodes.side.Visible = not on
	nodes.page.Visible = not on
	Showroom.setActive(not on and not App.walk)
	if not on then App.render() end
end

function App.init(showroom)
	Showroom = showroom
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
	buildShell()
	Remotes.Profile.OnClientEvent:Connect(function(d)
		local first = App.profile == nil
		App.profile = d
		if App.onProfile then App.onProfile(d) end
		if first and next(d.cars) == nil then startScreen() end
		if not App.racing then App.render() end
	end)
	Remotes.Toast.OnClientEvent:Connect(function(t) Ui.toast(t) end)
	Remotes.QueueStatus.OnClientEvent:Connect(function(q)
		App.waiting = q.waiting
		if App.screen == "race" and not App.racing then App.render() end
	end)
end

return App
