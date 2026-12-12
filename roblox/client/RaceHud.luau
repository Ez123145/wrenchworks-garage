-- Race screen: Christmas tree, tach with launch band + shift zones, GAS / LAUNCH / SHIFT / NOS, camera, results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent.Ui)
local C = Ui.C
local make, label, button, panel = Ui.make, Ui.label, Ui.button, Ui.panel

local RaceHud = {}
local App, Showroom
local player = Players.LocalPlayer
local cur = nil
local n = {}
local QUARTER = 402.34
local OFF = Color3.fromRGB(45, 45, 48)
local C_STAGE, C_AMBER, C_GREEN, C_RED = Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 165, 0), Color3.fromRGB(0, 255, 90), Color3.fromRGB(255, 35, 35)

-- Keybinds (change them in Settings). Each action: list of KeyCodes. A custom key replaces the defaults.
local DEFAULT_KEYS = {
	gas = { Enum.KeyCode.Space, Enum.KeyCode.W },
	launch = { Enum.KeyCode.Return, Enum.KeyCode.Up, Enum.KeyCode.L, Enum.KeyCode.Right },
	burn = { Enum.KeyCode.B },
	deep = { Enum.KeyCode.D },
	nos = { Enum.KeyCode.LeftShift, Enum.KeyCode.N },
}
local PAD = { gas = Enum.KeyCode.ButtonR2, launch = Enum.KeyCode.ButtonA, burn = Enum.KeyCode.ButtonY, deep = Enum.KeyCode.ButtonB, nos = Enum.KeyCode.ButtonX }
RaceHud.DEFAULT_KEYS = DEFAULT_KEYS
local KEY_NAME = { Space = "SPACE", Return = "ENTER", Up = "↑", Down = "↓", Left = "←", Right = "→", LeftShift = "SHIFT", RightShift = "SHIFT", LeftControl = "CTRL", Tab = "TAB" }
function RaceHud.keysFor(a)
	local custom = App and App.profile and App.profile.keys and App.profile.keys[a]
	if custom then
		local ok, kc = pcall(function() return Enum.KeyCode[custom] end)
		if ok and kc then return { kc } end
	end
	return DEFAULT_KEYS[a]
end
function RaceHud.keyName(kc)
	return KEY_NAME[kc.Name] or string.upper(kc.Name)
end
local function kn(a)
	return RaceHud.keyName(RaceHud.keysFor(a)[1])
end

local function treePart(lane, name)
	local strip = workspace:FindFirstChild("DragStrip")
	local tree = strip and strip:FindFirstChild("Tree")
	return tree and tree:FindFirstChild("L" .. lane .. "_" .. name)
end
local function setTree(lane, name, color)
	local p = treePart(lane, name)
	if p then
		p.Color = color or Color3.fromRGB(40, 40, 40)
		p.Material = if color then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

local function say(text, color, hold)
	n.msg.Text = text
	n.msg.TextColor3 = color or Color3.new(1, 1, 1)
	local token = {}
	RaceHud.token = token
	task.delay(hold or 1.2, function()
		if RaceHud.token == token then n.msg.Text = "" end
	end)
end

local function build()
	local h = make("Frame", { Name = "RaceHud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = Ui.root })
	n.hud = h
	local tree = panel({ Size = UDim2.fromOffset(417, 70), Position = UDim2.new(0.5, -208, 0, 12), Parent = h })
	n.lights = {}
	for i, nm in { "Pre", "Stage", "A1", "A2", "A3", "G", "R" } do
		n.lights[nm] = make("Frame", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(12 + (i - 1) * 57, 12), BackgroundColor3 = OFF, Parent = tree }, { Ui.corner(23) })
	end
	local prog = make("Frame", { Size = UDim2.fromOffset(520, 10), Position = UDim2.new(0.5, -260, 0, 92), BackgroundColor3 = C.panel2, BorderSizePixel = 0, Parent = h }, { Ui.corner(5) })
	n.prog = prog
	n.meDot = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(-8, -3), BackgroundColor3 = C.accent, Parent = prog }, { Ui.corner(8) })
	n.oppDot = make("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(-6, -1), BackgroundColor3 = C.purple, Parent = prog }, { Ui.corner(6) })
	n.vs = label({ Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(700, 22), Position = UDim2.new(0.5, -350, 0, 106), Parent = h })
	n.msg = label({ Text = "", TextSize = 50, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromScale(0, 0.22), Parent = h })
	-- dash
	-- coach hint: tells you what to press next, like the web game
	n.hint = label({ Text = "", TextSize = 18, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4,
		Size = UDim2.fromOffset(700, 24), Position = UDim2.new(0.5, -350, 1, -228), Parent = h })
	n.hintSub = label({ Text = "", TextSize = 14, Font = Enum.Font.Gotham, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6,
		Size = UDim2.fromOffset(700, 20), Position = UDim2.new(0.5, -350, 1, -204), Parent = h })
	local dash = panel({ Size = UDim2.fromOffset(560, 116), Position = UDim2.new(0.5, -280, 1, -132), Parent = h })
	local tach = make("Frame", { Size = UDim2.fromOffset(380, 28), Position = UDim2.fromOffset(16, 16), BackgroundColor3 = C.panel2, BorderSizePixel = 0, ClipsDescendants = true, Parent = dash }, { Ui.corner(6) })
	n.tach = tach
	n.band = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(30, 150, 70), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.zoneY = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(200, 170, 30), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.zone = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(30, 170, 70), BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.redline = make("Frame", { Size = UDim2.fromScale(0.06, 1), Position = UDim2.fromScale(0.94, 0), BackgroundColor3 = Color3.fromRGB(200, 40, 40), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.needle = make("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3, Parent = tach })
	n.fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2, Parent = tach })
	n.rpm = label({ Text = "", TextSize = 14, TextColor3 = C.muted, Size = UDim2.fromOffset(380, 20), Position = UDim2.fromOffset(16, 50), Parent = dash })
	-- tire temperature gauge: red / yellow / GREEN / yellow / red
	n.tireLbl = label({ Text = "TIRES", TextSize = 12, Font = Enum.Font.GothamBlack, TextColor3 = C.muted, Size = UDim2.fromOffset(60, 16), Position = UDim2.fromOffset(16, 72), Parent = dash })
	local tg = make("Frame", { Size = UDim2.fromOffset(250, 18), Position = UDim2.fromOffset(70, 72), BackgroundColor3 = Color3.fromRGB(170, 40, 40), BorderSizePixel = 0, ClipsDescendants = true, Parent = dash }, { Ui.corner(5) })
	n.tg = tg
	n.tgY = make("Frame", { BackgroundColor3 = Color3.fromRGB(210, 175, 30), BorderSizePixel = 0, Parent = tg })
	n.tgG = make("Frame", { BackgroundColor3 = Color3.fromRGB(30, 180, 80), BorderSizePixel = 0, Parent = tg })
	n.tgNeedle = make("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3, Parent = tg })
	n.tireTxt = label({ Text = "", TextSize = 13, Font = Enum.Font.GothamBold, Size = UDim2.fromOffset(80, 18), Position = UDim2.fromOffset(326, 72), Parent = dash })
	n.keys = label({ Text = "", TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.fromOffset(390, 16), Position = UDim2.fromOffset(16, 96), Parent = dash })
	n.gear = label({ Text = "N", TextSize = 54, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(140, 60), Position = UDim2.fromOffset(410, 6), Parent = dash })
	n.mph = label({ Text = "0 mph", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(140, 30), Position = UDim2.fromOffset(410, 72), Parent = dash })
	-- buttons (big for phones)
	n.gas = button({ Text = "GAS", Size = UDim2.fromOffset(150, 120), Position = UDim2.new(0, 20, 1, -150), BackgroundColor3 = Color3.fromRGB(60, 65, 75), TextSize = 22, Parent = h })
	n.burn = button({ Text = "🔥 BURNOUT", Size = UDim2.fromOffset(150, 90), Position = UDim2.new(0, 20, 1, -250), BackgroundColor3 = Color3.fromRGB(230, 100, 30), TextSize = 20, Parent = h })
	n.deep = button({ Text = "DEEP STAGE", Size = UDim2.fromOffset(150, 60), Position = UDim2.new(0, 20, 1, -220), BackgroundColor3 = Color3.fromRGB(40, 90, 160), TextSize = 16, Visible = false, Parent = h })
	n.launch = button({ Text = "LAUNCH", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = C.green, TextSize = 28, Parent = h })
	n.shift = button({ Text = "SHIFT ▲", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = C.accent, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 28, Visible = false, Parent = h })
	n.nos = button({ Text = "💨 NOS", Size = UDim2.fromOffset(170, 70), Position = UDim2.new(1, -190, 1, -130), BackgroundColor3 = Color3.fromRGB(40, 90, 230), TextSize = 24, Visible = false, Parent = h })
	-- results: Street Tuners style card with a paper timeslip, stats, tips and buttons
	local res = panel({ Size = UDim2.fromOffset(820, 500), Position = UDim2.new(0.5, -410, 0.5, -250), BackgroundTransparency = 0.02, Visible = false, ZIndex = 5, Parent = h })
	n.res = res
	n.resTitle = label({ Text = "", TextSize = 38, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 12), ZIndex = 6, Parent = res })
	n.resWhy = label({ Text = "", TextSize = 16, TextColor3 = Color3.fromRGB(203, 213, 223), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 58), ZIndex = 6, Parent = res })
	-- the paper timeslip
	local slip = make("Frame", { Size = UDim2.fromOffset(330, 330), Position = UDim2.fromOffset(24, 92), BackgroundColor3 = Color3.fromRGB(251, 250, 243), Rotation = -1, BorderSizePixel = 0, ZIndex = 6, Parent = res }, { Ui.corner(4) })
	n.slipHead = label({ Text = "<b>WRENCHWORKS RACEWAY</b>", TextSize = 16, Font = Enum.Font.RobotoMono, TextColor3 = Color3.fromRGB(17, 17, 17), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 8), ZIndex = 7, Parent = slip })
	n.slipSub = label({ Text = "", TextSize = 11, Font = Enum.Font.RobotoMono, TextColor3 = Color3.fromRGB(60, 60, 60), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 30), ZIndex = 7, Parent = slip })
	n.slipBody = label({ Text = "", TextSize = 13, Font = Enum.Font.RobotoMono, TextColor3 = Color3.fromRGB(17, 17, 17), TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -24, 1, -84), Position = UDim2.fromOffset(12, 52), ZIndex = 7, Parent = slip })
	n.slipWin = label({ Text = "", TextSize = 14, Font = Enum.Font.RobotoMono, TextColor3 = Color3.fromRGB(17, 17, 17), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -30), ZIndex = 7, Parent = slip })
	-- right side: launch / shifts / staging, money, notes, tips
	n.resBody = label({ Text = "", TextSize = 16, Size = UDim2.fromOffset(410, 80), Position = UDim2.fromOffset(386, 96), TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6, Parent = res })
	n.resCash = label({ Text = "", TextSize = 24, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(125, 255, 155), Size = UDim2.fromOffset(410, 32), Position = UDim2.fromOffset(386, 180), ZIndex = 6, Parent = res })
	n.resNotes = label({ Text = "", TextSize = 15, Size = UDim2.fromOffset(410, 90), Position = UDim2.fromOffset(386, 216), TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.gold, ZIndex = 6, Parent = res })
	n.resTips = label({ Text = "", TextSize = 14, Size = UDim2.fromOffset(410, 110), Position = UDim2.fromOffset(386, 310), TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(203, 213, 223), ZIndex = 6, Parent = res })
	n.resBtns = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -40, 0, 50), Position = UDim2.new(0, 20, 1, -64), ZIndex = 6, Parent = res }, {
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	n.title = label({ Text = "", TextSize = 18, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.gold, Size = UDim2.fromOffset(700, 24), Position = UDim2.new(0.5, -350, 0, 132), TextStrokeTransparency = 0.5, Parent = h })
	n.resCash = label({ Text = "", TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 1, -50), Parent = res })
	n.finding = label({ Text = "🔎 Finding a racer…", TextSize = 30, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.45), TextStrokeTransparency = 0.4, Parent = Ui.root })
end

local function setGas(on)
	if not cur then return end
	if cur.gasOn == on then return end
	cur.gasOn = on
	n.gas.BackgroundColor3 = if on then C.green else Color3.fromRGB(60, 65, 75)
	Remotes.Gas:FireServer(on)
end
local function setBurn(on)
	if not cur then return end
	if on and (cur.stg or 0) ~= 0 then return end
	if cur.burnOn == on then return end
	cur.burnOn = on
	n.burn.BackgroundColor3 = if on then Color3.fromRGB(255, 150, 60) else Color3.fromRGB(230, 100, 30)
	Remotes.Burn:FireServer(on)
end

local function launch()
	if not cur then return end
	if cur.launched then
		Remotes.Shift:FireServer()
		return
	end
	if (cur.stg or 0) < 2 then return end
	cur.launched = true
	Remotes.Launch:FireServer()
	setGas(false)
end
local function shift()
	if cur and cur.launched then Remotes.Shift:FireServer() end
end
local function nitrous()
	if cur and cur.launched then Remotes.Nitrous:FireServer() end
end
local function deep()
	if cur and not cur.launched then Remotes.Deep:FireServer() end
end

local function setWalk(on)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if on then 16 else 0
		hum.JumpHeight = if on then 7.2 else 0
	end
end

local ACTIONS = { "gas", "launch", "burn", "deep", "nos" }
local function bind()
	local function keys(a)
		local list = table.clone(RaceHud.keysFor(a))
		table.insert(list, PAD[a])
		return table.unpack(list)
	end
	local function hold(fn)
		return function(_, state)
			if state == Enum.UserInputState.Begin then fn(true) elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then fn(false) end
			return Enum.ContextActionResult.Sink
		end
	end
	local function tap(fn)
		return function(_, state)
			if state == Enum.UserInputState.Begin then fn() end
			return Enum.ContextActionResult.Sink
		end
	end
	ContextActionService:BindActionAtPriority("STgas", hold(setGas), false, 3000, keys("gas"))
	ContextActionService:BindActionAtPriority("STburn", hold(setBurn), false, 3001, keys("burn"))
	ContextActionService:BindActionAtPriority("STlaunch", tap(launch), false, 3000, keys("launch"))
	ContextActionService:BindActionAtPriority("STdeep", tap(deep), false, 3000, keys("deep"))
	ContextActionService:BindActionAtPriority("STnos", tap(nitrous), false, 3000, keys("nos"))
	n.keys.Text = string.format("%s gas/stage · %s burnout · %s launch · %s deep · %s nitrous  (change in Settings)", kn("gas"), kn("burn"), kn("launch"), kn("deep"), kn("nos"))
end
local function unbind()
	for _, a in ACTIONS do ContextActionService:UnbindAction("ST" .. a) end
end

local function onStart(d)
	n.finding.Visible = false
	cur = { lane = d.lane, model = d.model, tree = d.tree, red = d.red, band = d.band, sp = d.sp, launched = false, nosOk = d.nos, gear = 1, dist = d.dist or QUARTER,
		solo = d.solo, flash = d.tree.kind == "flash", stg = 0, tt = d.amb or 85, tOpt = d.tOpt or 140, amb = d.amb or 85 }
	n.title.Text = (d.title or "") .. "  ·  " .. (({ eighth = "⅛ MILE", quarter = "¼ MILE", half = "½ MILE" })[d.distName] or "")
	n.oppDot.Visible = not d.solo
	local Lighting = game:GetService("Lighting")
	if d.night then
		cur.oldClock = Lighting.ClockTime
		Lighting.ClockTime = 0.5
	end
	App.setRacing(true)
	n.hud.Visible = true
	n.res.Visible = false
	n.launch.Visible, n.shift.Visible, n.nos.Visible, n.gas.Visible, n.burn.Visible, n.deep.Visible = true, false, false, true, true, false
	n.launch.Text, n.nos.Text = "LAUNCH", "💨 NOS"
	-- tire gauge: green = best temp ±20°F, yellow ±60°F, red past that
	local lo, hi = math.min(cur.amb - 10, cur.tOpt - 90), cur.tOpt + 110
	cur.tLo, cur.tHi = lo, hi
	local function zx(a, b) return UDim2.fromScale((a - lo) / (hi - lo), 0), UDim2.fromScale((b - a) / (hi - lo), 1) end
	n.tgY.Position, n.tgY.Size = zx(cur.tOpt - 60, cur.tOpt + 60)
	n.tgG.Position, n.tgG.Size = zx(cur.tOpt - 20, cur.tOpt + 20)
	n.vs.Text = if d.solo then "YOU  vs  <b>THE CLOCK</b>" else "YOU  vs  <b>" .. d.oppName .. "</b>  <font color='#96a0ac'>(" .. d.oppCar .. ")</font>" .. (if d.mode == "pvp" then "  · PLAYER" else "")
	n.band.Position = UDim2.fromScale(d.band[1] / d.red, 0)
	n.band.Size = UDim2.fromScale((d.band[2] - d.band[1]) / d.red, 1)
	n.zone.Size = UDim2.fromScale(0, 1)
	for _, nm in { "Pre", "Stage", "A1", "A2", "A3", "G", "R" } do
		n.lights[nm].BackgroundColor3 = OFF
		setTree(1, nm, nil)
		setTree(2, nm, nil)
	end
	if cur.flash then say("No tree tonight. Stage, hold your revs, and GO when the flashlight flashes!", C_AMBER, 3) end
	setWalk(false)
	bind()
end

local function onTick(d)
	if not cur then return end
	cur.gear = d.gear
	cur.stg, cur.tt, cur.burning, cur.oppStg, cur.rpm = d.stg or cur.stg, d.tt or cur.tt, d.burn, d.oppStg, d.rpm
	-- tire gauge
	local tf = math.clamp((cur.tt - cur.tLo) / (cur.tHi - cur.tLo), 0, 1)
	n.tgNeedle.Position = UDim2.new(tf, -2, 0, 0)
	local dz = math.abs(cur.tt - cur.tOpt)
	local zc = if dz <= 20 then C_GREEN elseif dz <= 60 then C_AMBER else C_RED
	n.tireTxt.Text = string.format("%d°F", math.floor(cur.tt))
	n.tireTxt.TextColor3 = zc
	if not d.launched then
		-- before launch the tach shows the launch zone: green in the band, yellow just around it
		n.band.Position = UDim2.fromScale(d.rpm and cur.band[1] / cur.red or 0, 0)
		n.band.Size = UDim2.fromScale((cur.band[2] - cur.band[1]) / cur.red, 1)
		local y0, y1 = cur.band[1] - cur.red * 0.12, cur.band[2] + cur.red * 0.08
		n.zoneY.Position = UDim2.fromScale(math.max(0, y0) / cur.red, 0)
		n.zoneY.Size = UDim2.fromScale((y1 - math.max(0, y0)) / cur.red, 1)
	end
	local f = math.clamp(d.rpm / cur.red, 0, 1)
	n.needle.Position = UDim2.new(f, -2, 0, 0)
	n.fill.Size = UDim2.fromScale(f, 1)
	if d.launched then
		n.band.Size = UDim2.fromScale(0, 1)
		local sp = cur.sp[d.gear]
		if sp and d.gear < #cur.sp then
			-- shift zones: yellow = good, green = perfect (same math as the server)
			local red = cur.red
			local g0, g1 = sp - red * 0.03, math.min(red - 20, sp + red * 0.015)
			local y0, y1 = sp - red * 0.1, math.max(g1, math.min(red - 15, sp + red * 0.06))
			n.zone.Position = UDim2.fromScale(g0 / red, 0)
			n.zone.Size = UDim2.fromScale((g1 - g0) / red, 1)
			n.zoneY.Position = UDim2.fromScale(y0 / red, 0)
			n.zoneY.Size = UDim2.fromScale((y1 - y0) / red, 1)
		else
			n.zone.Size = UDim2.fromScale(0, 1)
			n.zoneY.Size = UDim2.fromScale(0, 1)
		end
	end
	n.rpm.Text = string.format("%d rpm%s%s%s%s", math.floor(d.rpm), if d.burn then "  · <font color='#ff8a2b'>🔥 BURNOUT</font>" else "", if d.slip > 0.1 then "  · <font color='#ffd02b'>WHEELSPIN</font>" else "", if d.limiter then "  · <font color='#e64646'>LIMITER!</font>" else "", if d.nos then "  · 💨 NOS" else "")
	n.gear.Text = if d.launched then tostring(d.gear) else "N"
	n.mph.Text = string.format("%d mph", math.floor(d.mph))
	local w = n.prog.AbsoluteSize.X / Ui.root.UIScale.Scale
	n.meDot.Position = UDim2.fromOffset(math.clamp(d.x / cur.dist, 0, 1) * w - 8, -3)
	n.oppDot.Position = UDim2.fromOffset(math.clamp(d.oppX / cur.dist, 0, 1) * w - 6, -1)
	if d.done and not cur.saidDone then
		cur.saidDone = true
		n.shift.Visible, n.nos.Visible = false, false
	end
end

local function fmt(v)
	return if v == nil then "--" else string.format("%.3f", v)
end

local SPLIT_ROWS = { { "60", "60 FT" }, { "330", "330 FT" }, { "8th", "1/8 ET", "eighth" }, { "8thmph", "1/8 MPH" }, { "1000", "1000 FT" }, { "4th", "1/4 ET", "quarter" }, { "4thmph", "1/4 MPH" }, { "half", "1/2 ET", "half" }, { "halfmph", "1/2 MPH" } }
local DIST_M = { eighth = 201.17, quarter = 402.34, half = 804.67 }
local SPLIT_M = { ["60"] = 18.29, ["330"] = 100.58, ["8th"] = 201.17, ["8thmph"] = 201.17, ["1000"] = 304.8, ["4th"] = 402.34, ["4thmph"] = 402.34, half = 804.67, halfmph = 804.67 }

local function onResults(d)
	if cur then cur.saidDone = true end
	n.hint.Text, n.hintSub.Text = "", ""
	n.res.Visible = true
	n.shift.Visible, n.nos.Visible, n.launch.Visible, n.gas.Visible, n.burn.Visible, n.deep.Visible = false, false, false, false, false, false
	local me, op = d.me, d.opp
	local title
	if d.solo then
		title = if me.red then "🔴 RED LIGHT" else "⏱ TEST & TUNE"
	elseif d.tie then
		title = "🤝 TIE!"
	elseif d.win then
		title = "🏆 YOU WIN!"
	else
		title = "😤 YOU LOST"
	end
	n.resTitle.Text = title
	n.resTitle.TextColor3 = if d.win and not me.red then C_GREEN else Color3.fromRGB(255, 138, 43)
	n.resWhy.Text = d.why or ""
	-- timeslip
	local treeName = ({ sport = "Sportsman", pro = "Pro tree", flash = "Flashlight" })[d.tree] or ""
	n.slipSub.Text = string.format("%s · %s · %d°F", ({ eighth = "1/8 MILE", quarter = "1/4 MILE", half = "1/2 MILE" })[d.dist] or "", treeName, d.amb or 85)
	local maxM = DIST_M[d.dist] or 402.34
	local function cell(x, key)
		if x.red and key == "rt" then return "RED" end
		local v = if key == "rt" then x.rt else (x.sp or {})[key]
		if v == nil then return "—" end
		return if string.find(key, "mph") then string.format("%.2f", v) else string.format("%.3f", v)
	end
	local function pad(t, w) t = tostring(t) return string.rep(" ", math.max(0, w - utf8.len(t))) .. t end
	local oname = if d.solo then "" else string.sub(op.name, 1, 9)
	local lines = { string.format("%-8s%9s%s", "", "YOU", if d.solo then "" else pad(oname, 11)) }
	table.insert(lines, string.format("%-8s%s%s", "R/T", pad(cell(me, "rt"), 9), if d.solo then "" else pad(cell(op, "rt"), 11)))
	for _, row in SPLIT_ROWS do
		if SPLIT_M[row[1]] <= maxM + 0.01 then
			table.insert(lines, string.format("%-8s%s%s", row[2], pad(cell(me, row[1]), 9), if d.solo then "" else pad(cell(op, row[1]), 11)))
		end
	end
	local tzIcon = ({ green = "GREEN", yellow = "YELLOW", red = "RED" })[me.tz or ""] or ""
	table.insert(lines, string.format("%-8s%s", "TIRES", pad((me.tl and (me.tl .. "°F ") or "—") .. tzIcon, 13)))
	n.slipBody.Text = table.concat(lines, "\n")
	n.slipWin.Text = if d.solo then "" else "<b>WINNER: " .. (if d.tie then "TIE" elseif d.win then "YOU" else string.upper(op.name)) .. "</b>"
	-- stats
	local sh = d.shifts
	local L = ({ perfect = "Perfect", good = "Good", bog = "Bogged", spin = "Wheelspin" })[me.launch or ""] or "—"
	n.resBody.Text = string.format("<font color='#8fa0b1'>Launch</font>   <b>%s</b>\n<font color='#8fa0b1'>Shifts</font>   <b>%d perfect · %d good · %d missed</b>\n<font color='#8fa0b1'>Staging</font>  <b>%s</b>",
		L, sh.perfect, sh.good, sh.early + sh.late, if me.deep then "Deep" else "Shallow")
	n.resCash.Text = (if d.cash > 0 then "+" .. Ui.money(d.cash) .. " · " else "") .. "+" .. d.rep .. " rep"
	n.resNotes.Text = table.concat(d.notes or {}, "\n")
	local tips = {}
	for i, t in d.tips or {} do
		if i > 3 then break end
		table.insert(tips, "💡 " .. t)
	end
	n.resTips.Text = table.concat(tips, "\n")
	-- buttons
	for _, c in n.resBtns:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	for i, b in d.buttons or {} do
		local go = b.kind ~= "nav"
		button({ Text = b.label, Size = UDim2.fromOffset(if #b.label > 12 then 170 else 140, 46), LayoutOrder = i, TextSize = 16, ZIndex = 7,
			BackgroundColor3 = if go then C.green else (if b.id == "garage" then Color3.fromRGB(60, 65, 75) else C.panel2), Parent = n.resBtns }, function()
			Remotes.ResultAction:FireServer(b.id)
			if b.kind == "nav" then
				RaceHud.afterEnd = b.id
			end
		end)
	end
end

local function onEnd()
	if cur and cur.oldClock then game:GetService("Lighting").ClockTime = cur.oldClock end
	cur = nil
	unbind()
	setWalk(true)
	n.hud.Visible = false
	for _, nm in { "Pre", "Stage", "A1", "A2", "A3", "G", "R" } do
		setTree(1, nm, nil)
		setTree(2, nm, nil)
	end
	App.setRacing(false)
	local where = RaceHud.afterEnd
	RaceHud.afterEnd = nil
	if where == "garage" then App.go("garage") elseif where == "menu" then App.go("race") end
end

local function render(dt)
	if not cur then return end
	local t = workspace:GetServerTimeNow()
	local tr = cur.tree
	local g = tr.green
	local function laneLit(stg)
		return {
			Pre = if stg and stg >= 1 and not cur.launchedAt then C_STAGE else nil,
			Stage = if stg and stg >= 2 and not cur.launchedAt then C_STAGE else nil,
			A1 = if g and t >= tr.a1 and t < g then C_AMBER else nil,
			A2 = if g and t >= tr.a2 and t < g then C_AMBER else nil,
			A3 = if g and t >= tr.a3 and t < g then C_AMBER else nil,
			G = if g and t >= g and not cur.redLight then (if cur.flash then Color3.new(1, 1, 1) else C_GREEN) else nil,
			R = if cur.redLight then C_RED else nil,
		}
	end
	local lit = laneLit(cur.stg)
	local olit = laneLit(if cur.solo then 2 else cur.oppStg)
	if cur.flash and g and not cur.flashed and t >= g then
		cur.flashed = true
		say("🔦 GO!", Color3.new(1, 1, 1), 0.7)
	end
	if not cur.treeDone then
		for _, nm in { "Pre", "Stage", "A1", "A2", "A3", "G", "R" } do
			n.lights[nm].BackgroundColor3 = lit[nm] or OFF
			setTree(cur.lane, nm, lit[nm])
			if nm ~= "R" then setTree(3 - cur.lane, nm, olit[nm]) end
		end
		if g and t > g + 3 then cur.treeDone = true end
	end
	if n.res.Visible then return end
	-- which buttons show, and the coach hint (what to press next)
	local stg, pre = cur.stg or 0, not cur.launched
	n.burn.Visible = pre and stg == 0
	n.gas.Visible = pre
	n.gas.Text = if stg < 2 then "STAGE ▶\n<font size='14'>(tap)</font>" else "GAS\n<font size='14'>(hold)</font>"
	n.deep.Visible = pre and stg >= 2 and stg < 3 and not g
	n.launch.Visible = pre
	n.shift.Visible = not pre and not cur.saidDone
	n.nos.Visible = not pre and cur.nosOk and not cur.nosUsed and not cur.saidDone
	local dz = math.abs((cur.tt or 0) - (cur.tOpt or 140))
	local zone = if dz <= 20 then "green" elseif dz <= 60 then "yellow" else "red"
	local msg, sub, col = "", "", Color3.new(1, 1, 1)
	if not pre then
		msg, sub, col = "Shift when the bar turns GREEN (" .. kn("gas") .. " or " .. kn("launch") .. ")", if cur.nosOk and not cur.nosUsed then "Hit " .. kn("nos") .. " for nitrous!" else "", C_GREEN
	elseif stg == 0 then
		if cur.burning then
			msg, sub, col = "Keep holding… let go of BURNOUT in the GREEN", "The TIRE gauge shows how hot your tires are.", if zone == "green" then C_GREEN else C_AMBER
		elseif zone == "green" or (cur.tt or 0) > (cur.tOpt or 140) then
			msg, sub, col = "Tap STAGE (" .. kn("gas") .. ") to roll up to the line", "Your car creeps up until the PRE-STAGE bulbs light.", C_GREEN
		else
			msg, sub, col = "Press and HOLD 🔥 BURNOUT (" .. kn("burn") .. ")", "This heats your tires for grip. Watch the TIRE gauge and let go in the GREEN.", Color3.fromRGB(255, 170, 60)
		end
	elseif stg == 0.5 then
		msg, sub, col = "Rolling into the beams…", "", Color3.fromRGB(90, 170, 255)
	elseif stg == 1 then
		msg, sub, col = "PRE-STAGED. Tap STAGE (" .. kn("gas") .. ") again", "Roll the last few inches into the STAGE beam.", Color3.fromRGB(90, 170, 255)
	elseif not g then
		local inBand = (cur.rpm or 0) >= cur.band[1] and (cur.rpm or 0) <= cur.band[2]
		msg = if inBand then "Hold it there… watch the tree!" else "STAGED. HOLD GAS (" .. kn("gas") .. ") in the GREEN zone"
		sub, col = "Launch (" .. kn("launch") .. ") when the light turns green. " .. (if stg < 3 then "Deep stage (" .. kn("deep") .. ") = shorter roll, riskier." else "DEEP STAGED."), if inBand then C_GREEN else C_AMBER
	else
		msg, sub, col = if cur.flash then "GO on the flash! (" .. kn("launch") .. ")" else "LAUNCH on GREEN! (" .. kn("launch") .. ")", "Go early and you red-light.", C_GREEN
	end
	n.hint.Text, n.hintSub.Text, n.hint.TextColor3 = msg, sub, col
	local m = cur.model
	if m and m.Parent then
		local p = m:GetPivot().Position
		local side = if cur.lane == 1 then -5 else 5
		local want = CFrame.lookAt(p + Vector3.new(-25, 7, side), p + Vector3.new(18, 2, 0))
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = cam.CFrame:Lerp(want, math.clamp(dt * 6, 0, 1))
	end
end

function RaceHud.init(app, showroom)
	App, Showroom = app, showroom
	build()
	local function holdBtn(btn, fn)
		btn.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then fn(true) end
		end)
		btn.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then fn(false) end
		end)
	end
	holdBtn(n.gas, setGas)
	holdBtn(n.burn, setBurn)
	n.launch.Activated:Connect(launch)
	n.shift.Activated:Connect(shift)
	n.nos.Activated:Connect(nitrous)
	n.deep.Activated:Connect(deep)
	Remotes.RaceEvent.OnClientEvent:Connect(function(d)
		if d.type == "finding" then
			n.finding.Visible = true
		elseif d.type == "start" then
			onStart(d)
		elseif d.type == "tick" then
			onTick(d)
		elseif d.type == "tree" then
			if cur then cur.tree = d.tree end
		elseif d.type == "staged" then
			say("STAGED. Hold GAS, launch on green!", Color3.fromRGB(90, 170, 255), 1.2)
		elseif d.type == "deep" then
			say("DEEP STAGED", Color3.fromRGB(90, 170, 255), 1)
		elseif d.type == "launch" then
			if not cur then return end
			cur.launched, cur.launchedAt = true, true
			setGas(false)
			setBurn(false)
			if d.tz then
				task.delay(0.35, function()
					say(if d.tz == "green" then "TIRES: GREEN · full grip!" elseif d.tz == "yellow" then "TIRES: YELLOW · a little slippery" else "TIRES: RED · no grip! Do a better burnout",
						if d.tz == "green" then C_GREEN elseif d.tz == "yellow" then C_AMBER else C_RED, 1.2)
				end)
			end
			if d.red then
				cur.redLight = true
				say("RED LIGHT! " .. (d.why or "Too early"), C_RED, 2)
			elseif d.asleep then
				say("Asleep at the tree!", C_RED, 1.2)
			else
				local q = d.q
				say(if q == "perfect" then "PERFECT LAUNCH!" elseif q == "good" then "Good launch" elseif q == "bog" then "BOGGED! Rev higher next time." else "WHEELSPIN! Too many revs.",
					if q == "perfect" then C_GREEN elseif q == "good" then C_AMBER else C_RED, 1.2)
			end
		elseif d.type == "shift" then
			local q = d.q
			say(if q == "perfect" then "PERFECT SHIFT!" elseif q == "good" then "Good shift" elseif q == "early" then "Early shift! Bogged." elseif q == "late" then "Late shift! Hit the limiter." else "Too soon to shift!",
				if q == "perfect" then C_GREEN elseif q == "good" then C_AMBER else C_RED, 0.8)
		elseif d.type == "nos" then
			say("💨 NITROUS!", Color3.fromRGB(90, 160, 255), 0.9)
			if cur then cur.nosUsed = true end
		elseif d.type == "results" then
			onResults(d)
		elseif d.type == "end" then
			onEnd()
		end
	end)
	RunService.RenderStepped:Connect(render)
end

return RaceHud
