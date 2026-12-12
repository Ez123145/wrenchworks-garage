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
	local tree = panel({ Size = UDim2.fromOffset(360, 70), Position = UDim2.new(0.5, -180, 0, 12), Parent = h })
	n.lights = {}
	for i, nm in { "Stage", "A1", "A2", "A3", "G", "R" } do
		n.lights[nm] = make("Frame", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(12 + (i - 1) * 57, 12), BackgroundColor3 = OFF, Parent = tree }, { Ui.corner(23) })
	end
	local prog = make("Frame", { Size = UDim2.fromOffset(520, 10), Position = UDim2.new(0.5, -260, 0, 92), BackgroundColor3 = C.panel2, BorderSizePixel = 0, Parent = h }, { Ui.corner(5) })
	n.prog = prog
	n.meDot = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(-8, -3), BackgroundColor3 = C.accent, Parent = prog }, { Ui.corner(8) })
	n.oppDot = make("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(-6, -1), BackgroundColor3 = C.purple, Parent = prog }, { Ui.corner(6) })
	n.vs = label({ Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(700, 22), Position = UDim2.new(0.5, -350, 0, 106), Parent = h })
	n.msg = label({ Text = "", TextSize = 50, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromScale(0, 0.22), Parent = h })
	-- dash
	local dash = panel({ Size = UDim2.fromOffset(560, 116), Position = UDim2.new(0.5, -280, 1, -132), Parent = h })
	local tach = make("Frame", { Size = UDim2.fromOffset(380, 28), Position = UDim2.fromOffset(16, 16), BackgroundColor3 = C.panel2, BorderSizePixel = 0, ClipsDescendants = true, Parent = dash }, { Ui.corner(6) })
	n.tach = tach
	n.band = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(30, 120, 60), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.zone = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(30, 150, 70), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 1, Parent = tach })
	n.needle = make("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3, Parent = tach })
	n.fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2, Parent = tach })
	n.rpm = label({ Text = "", TextSize = 14, TextColor3 = C.muted, Size = UDim2.fromOffset(380, 20), Position = UDim2.fromOffset(16, 50), Parent = dash })
	n.keys = label({ Text = "W = gas · SPACE = launch / shift · N = nitrous", TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.fromOffset(380, 20), Position = UDim2.fromOffset(16, 84), Parent = dash })
	n.gear = label({ Text = "N", TextSize = 54, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(140, 60), Position = UDim2.fromOffset(410, 6), Parent = dash })
	n.mph = label({ Text = "0 mph", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(140, 30), Position = UDim2.fromOffset(410, 72), Parent = dash })
	-- buttons (big for phones)
	n.gas = button({ Text = "GAS\n(hold)", Size = UDim2.fromOffset(150, 120), Position = UDim2.new(0, 20, 1, -150), BackgroundColor3 = Color3.fromRGB(60, 65, 75), TextSize = 24, Parent = h })
	n.launch = button({ Text = "LAUNCH", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = C.green, TextSize = 28, Parent = h })
	n.shift = button({ Text = "SHIFT ▲", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = C.accent, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 28, Visible = false, Parent = h })
	n.nos = button({ Text = "💨 NOS", Size = UDim2.fromOffset(170, 70), Position = UDim2.new(1, -190, 1, -130), BackgroundColor3 = Color3.fromRGB(40, 90, 230), TextSize = 24, Visible = false, Parent = h })
	-- results
	local res = panel({ Size = UDim2.fromOffset(600, 430), Position = UDim2.new(0.5, -300, 0.5, -215), BackgroundTransparency = 0, Visible = false, Parent = h })
	n.res = res
	n.resTitle = label({ Text = "", TextSize = 44, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 12), Parent = res })
	n.resBody = label({ Text = "", TextSize = 16, Font = Enum.Font.RobotoMono, Size = UDim2.new(1, -40, 0, 170), Position = UDim2.fromOffset(20, 74), TextYAlignment = Enum.TextYAlignment.Top, Parent = res })
	n.resNotes = label({ Text = "", TextSize = 15, Size = UDim2.new(1, -40, 0, 120), Position = UDim2.fromOffset(20, 248), TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.gold, Parent = res })
	n.title = label({ Text = "", TextSize = 18, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.gold, Size = UDim2.fromOffset(700, 24), Position = UDim2.new(0.5, -350, 0, 132), TextStrokeTransparency = 0.5, Parent = h })
	n.resCash = label({ Text = "", TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = C.green, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 1, -50), Parent = res })
	n.finding = label({ Text = "🔎 Finding a racer…", TextSize = 30, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.45), TextStrokeTransparency = 0.4, Parent = Ui.root })
end

local function setGas(on)
	if not cur or cur.launched and on then return end
	if cur.gasOn == on then return end
	cur.gasOn = on
	n.gas.BackgroundColor3 = if on then C.green else Color3.fromRGB(60, 65, 75)
	Remotes.Gas:FireServer(on)
end

local function launch()
	if not cur or cur.launched then return end
	cur.launched = true
	Remotes.Launch:FireServer()
	setGas(false)
	n.launch.Visible = false
	n.shift.Visible = true
	n.nos.Visible = cur.nosOk
	n.gas.Visible = false
end
local function shift()
	if not cur then return end
	if not cur.launched then return launch() end
	Remotes.Shift:FireServer()
end
local function nitrous()
	if cur and cur.burnPhase then return end
	if cur and cur.launched then Remotes.Nitrous:FireServer() end
end

local function setWalk(on)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if on then 16 else 0
		hum.JumpHeight = if on then 7.2 else 0
	end
end

local function bind()
	ContextActionService:BindActionAtPriority("STGas", function(_, state)
		if state == Enum.UserInputState.Begin then setGas(true) elseif state == Enum.UserInputState.End then setGas(false) end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.ButtonR2)
	ContextActionService:BindActionAtPriority("STLaunchShift", function(_, state)
		if state == Enum.UserInputState.Begin then shift() end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.E, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonR1)
	ContextActionService:BindActionAtPriority("STNos", function(_, state)
		if state == Enum.UserInputState.Begin then nitrous() end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.N, Enum.KeyCode.ButtonX)
end
local function unbind()
	for _, a in { "STGas", "STLaunchShift", "STNos" } do ContextActionService:UnbindAction(a) end
end

local function onStart(d)
	n.finding.Visible = false
	cur = { lane = d.lane, model = d.model, tree = d.tree, red = d.red, band = d.band, sp = d.sp, launched = false, nosOk = d.nos, gear = 1, dist = d.dist or QUARTER, solo = d.solo, flash = d.tree.kind == "flash" }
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
	n.launch.Visible, n.shift.Visible, n.nos.Visible, n.gas.Visible = true, false, true, true
	-- the NOS button starts as the BURNOUT button (hold it), then turns into NOS after the burnout box
	cur.burnPhase = true
	n.nos.Text = "🔥 BURNOUT\n<font size='14'>(hold)</font>"
	n.nos.BackgroundColor3 = Color3.fromRGB(230, 100, 30)
	n.vs.Text = if d.solo then "YOU  vs  <b>THE CLOCK</b>" else "YOU  vs  <b>" .. d.oppName .. "</b>  <font color='#96a0ac'>(" .. d.oppCar .. ")</font>" .. (if d.mode == "pvp" then "  · PLAYER" else "")
	n.band.Position = UDim2.fromScale(d.band[1] / d.red, 0)
	n.band.Size = UDim2.fromScale((d.band[2] - d.band[1]) / d.red, 1)
	n.zone.Size = UDim2.fromScale(0, 1)
	for _, nm in { "Stage", "A1", "A2", "A3", "G", "R" } do
		n.lights[nm].BackgroundColor3 = OFF
		setTree(1, nm, nil)
		setTree(2, nm, nil)
	end
	say("🔥 BURNOUT BOX! Hold GAS to heat your tires", Color3.fromRGB(255, 170, 60), 4)
	task.delay(4.6, function()
		if cur then say(if cur.flash then "No tree! Hold GAS, then GO when the flashlight flashes" else "Staged. Hold GAS to rev into the green zone", Color3.new(1, 1, 1), 2.5) end
	end)
	setWalk(false)
	bind()
end

local function onTick(d)
	if not cur then return end
	cur.gear = d.gear
	local f = math.clamp(d.rpm / cur.red, 0, 1)
	n.needle.Position = UDim2.new(f, -2, 0, 0)
	n.fill.Size = UDim2.fromScale(f, 1)
	if d.launched then
		n.band.Size = UDim2.fromScale(0, 1)
		local sp = cur.sp[d.gear]
		if sp and d.gear < #cur.sp then
			local g0, g1 = sp - cur.red * 0.03, math.min(cur.red - 20, sp + cur.red * 0.015)
			n.zone.Position = UDim2.fromScale(g0 / cur.red, 0)
			n.zone.Size = UDim2.fromScale((g1 - g0) / cur.red, 1)
		else
			n.zone.Size = UDim2.fromScale(0, 1)
		end
	end
	n.rpm.Text = string.format("%d rpm%s%s%s%s", math.floor(d.rpm), if d.burn then "  · <font color='#ff8a2b'>🔥 BURNOUT · tires " .. math.floor((d.heat or 0) * 100) .. "% hot</font>" else "", if d.slip > 0.1 then "  · <font color='#ffd02b'>WHEELSPIN</font>" else "", if d.limiter then "  · <font color='#e64646'>LIMITER!</font>" else "", if d.nos then "  · 💨 NOS" else "")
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

local function onResults(d)
	n.res.Visible = true
	n.shift.Visible, n.nos.Visible, n.launch.Visible, n.gas.Visible = false, false, false, false
	n.resTitle.Text = if d.solo then (if d.me.red then "RED LIGHT" else string.format("%.3f s", d.me.et or 0)) elseif d.tie then "TIE!" elseif d.win then "YOU WIN!" else "YOU LOSE"
	n.resTitle.TextColor3 = if d.solo then C_AMBER elseif d.win then C_GREEN elseif d.tie then C_AMBER else C_RED
	local function line(r)
		if r.red then return string.format("%-12s RED LIGHT", r.name:sub(1, 12)) end
		return string.format("%-12s RT %s  ET %s  %s mph", r.name:sub(1, 12), fmt(r.rt), fmt(r.et), if r.trap then tostring(math.floor(r.trap)) else "--")
	end
	local sh = d.shifts
	n.resNotes.Text = table.concat(d.notes or {}, "\n")
	n.resBody.Text = line(d.me) .. (if d.solo then string.format("\n60 ft: %s", fmt(d.me.t60)) else "\n" .. line(d.opp)) .. "\n\nLaunch: " .. string.upper(d.me.launch or "--") .. string.format("\nShifts: %d perfect · %d good · %d early · %d late", sh.perfect, sh.good, sh.early, sh.late)
		.. "\n\n<font color='#96a0ac'>RT = reaction time · ET = time down the track</font>"
	n.resCash.Text = (if d.cash > 0 then "+" .. Ui.money(d.cash) .. "   " else "") .. "+" .. d.rep .. " rep"
end

local function onEnd()
	if cur and cur.oldClock then game:GetService("Lighting").ClockTime = cur.oldClock end
	cur = nil
	unbind()
	setWalk(true)
	n.hud.Visible = false
	for _, nm in { "Stage", "A1", "A2", "A3", "G", "R" } do
		setTree(1, nm, nil)
		setTree(2, nm, nil)
	end
	App.setRacing(false)
end

local function render(dt)
	if not cur then return end
	local t = workspace:GetServerTimeNow()
	local tr = cur.tree
	local lit = {
		Stage = if t >= tr.stage then C_STAGE else nil,
		A1 = if t >= tr.a1 and t < tr.green then C_AMBER else nil,
		A2 = if t >= tr.a2 and t < tr.green then C_AMBER else nil,
		A3 = if t >= tr.a3 and t < tr.green then C_AMBER else nil,
		G = if t >= tr.green and not cur.redLight then (if cur.flash then Color3.new(1, 1, 1) else C_GREEN) else nil,
		R = if cur.redLight then C_RED else nil,
	}
	if cur.burnPhase and tr.burnEnd and t >= tr.burnEnd then
		-- burnout's over: the button becomes NOS (shows after you launch, if you have nitrous)
		cur.burnPhase = false
		setGas(false)
		n.nos.Text = "💨 NOS"
		n.nos.BackgroundColor3 = Color3.fromRGB(40, 90, 230)
		n.nos.Visible = false
	end
	if cur.flash and not cur.flashed and t >= tr.green then
		cur.flashed = true
		say("🔦 GO!", Color3.new(1, 1, 1), 0.7)
	end
	if not cur.treeDone then
		for _, nm in { "Stage", "A1", "A2", "A3", "G", "R" } do
			n.lights[nm].BackgroundColor3 = lit[nm] or OFF
			setTree(cur.lane, nm, lit[nm])
			if nm ~= "R" then setTree(3 - cur.lane, nm, lit[nm]) end
		end
		if t > tr.green + 3 then cur.treeDone = true end
	end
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
	n.gas.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then setGas(true) end
	end)
	n.gas.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then setGas(false) end
	end)
	n.launch.Activated:Connect(launch)
	n.shift.Activated:Connect(shift)
	n.nos.Activated:Connect(nitrous)
	n.nos.InputBegan:Connect(function(i)
		if cur and cur.burnPhase and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then setGas(true) end
	end)
	n.nos.InputEnded:Connect(function(i)
		if cur and cur.burnPhase and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then setGas(false) end
	end)
	Remotes.RaceEvent.OnClientEvent:Connect(function(d)
		if d.type == "finding" then
			n.finding.Visible = true
		elseif d.type == "start" then
			onStart(d)
		elseif d.type == "tick" then
			onTick(d)
		elseif d.type == "launch" then
			if d.red then
				cur.redLight = true
				say("RED LIGHT! Too early", C_RED, 2)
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
			n.nos.Visible = false
		elseif d.type == "results" then
			onResults(d)
		elseif d.type == "end" then
			onEnd()
		end
	end)
	RunService.RenderStepped:Connect(render)
end

return RaceHud
