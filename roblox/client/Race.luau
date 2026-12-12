-- Race controls, the Christmas tree lights, dash, camera and results screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local Race = {}
local UI
local cur = nil -- the race we're in

local C_STAGE = Color3.fromRGB(255, 240, 190)
local C_AMBER = Color3.fromRGB(255, 165, 0)
local C_GREEN = Color3.fromRGB(0, 255, 90)
local C_RED = Color3.fromRGB(255, 35, 35)

local function treePart(lane, n)
	local strip = workspace:FindFirstChild("DragStrip")
	local tree = strip and strip:FindFirstChild("Tree")
	return tree and tree:FindFirstChild("L" .. lane .. "_" .. n)
end

local function setTree(lane, n, color)
	local p = treePart(lane, n)
	if p then
		p.Color = color or Color3.fromRGB(40, 40, 40)
		p.Material = if color then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

local function say(text, color, hold)
	UI.msg.Text = text
	UI.msg.TextColor3 = color or Color3.new(1, 1, 1)
	local token = {}
	Race.msgToken = token
	task.delay(hold or 1.2, function()
		if Race.msgToken == token then UI.msg.Text = "" end
	end)
end

local function setWalk(on)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = if on then 16 else 0
		h.JumpPower = if on then 50 else 0
		h.JumpHeight = if on then 7.2 else 0
	end
end

local function launch()
	if not cur or cur.launched then return end
	cur.launched = true
	Remotes.Launch:FireServer()
	UI.launchBtn.Visible = false
	UI.shiftBtn.Visible = true
	UI.nosBtn.Visible = cur.nos
	if workspace:GetServerTimeNow() >= cur.tree.green then
		say("GO!", C_GREEN, 0.6)
	end
end

local function shift()
	if not cur then return end
	if not cur.launched then return launch() end
	Remotes.Shift:FireServer()
end

local function nitrous()
	if cur and cur.launched then Remotes.Nitrous:FireServer() end
end

local function bind()
	ContextActionService:BindActionAtPriority("WWLaunchShift", function(_, state)
		if state == Enum.UserInputState.Begin then shift() end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.E, Enum.KeyCode.Up, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonR1)
	ContextActionService:BindActionAtPriority("WWNos", function(_, state)
		if state == Enum.UserInputState.Begin then nitrous() end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.N, Enum.KeyCode.ButtonX)
end

local function unbind()
	ContextActionService:UnbindAction("WWLaunchShift")
	ContextActionService:UnbindAction("WWNos")
end

local function onStart(d)
	cur = { lane = d.lane, model = d.model, oppModel = d.oppModel, tree = d.tree, launched = false, nos = d.nos, redline = d.redline }
	UI.setRacing(true)
	UI.launchBtn.Visible = true
	UI.shiftBtn.Visible = false
	UI.nosBtn.Visible = false
	UI.gear.Text = "1"
	UI.vsLabel.Text = "YOU  vs  " .. d.oppName .. (if d.mode == "pvp" then "  (player)" else "")
	for _, n in { "Stage", "A1", "A2", "A3", "G", "R" } do
		UI.setLight(n, nil)
		setTree(1, n, nil)
		setTree(2, n, nil)
	end
	say("GET READY…", Color3.new(1, 1, 1), 1.5)
	setWalk(false)
	bind()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
end

local function onTick(d)
	if not cur then return end
	local f = math.clamp(d.rpm / cur.redline, 0, 1)
	UI.tach.Size = UDim2.fromScale(f, 1)
	UI.tach.BackgroundColor3 = if f > 0.9 then C_RED elseif f > 0.75 then C_AMBER else Color3.fromRGB(46, 200, 90)
	UI.shiftLight.BackgroundColor3 = if f >= 0.9 and not d.finished then C_RED else UI.LIGHT_OFF
	UI.rpm.Text = string.format("%d rpm%s%s%s", math.floor(d.rpm), if d.spin then "  · WHEELSPIN" else "", if d.limiter then "  · LIMITER!" else "", if d.nos then "  · 💨 NOS" else "")
	UI.gear.Text = tostring(d.gear)
	UI.mph.Text = string.format("%d mph", math.floor(d.mph))
	local prog = UI.meDot.Parent.AbsoluteSize.X
	UI.meDot.Position = UDim2.fromOffset(math.clamp(d.x / Config.QUARTER_M, 0, 1) * prog - 8, -3)
	UI.oppDot.Position = UDim2.fromOffset(math.clamp(d.oppX / Config.QUARTER_M, 0, 1) * prog - 6, -1)
	if d.finished and not cur.saidFinish then
		cur.saidFinish = true
		say("🏁", Color3.new(1, 1, 1), 1)
		UI.shiftBtn.Visible = false
		UI.nosBtn.Visible = false
	end
end

local function fmt(v, digits)
	if v == nil then return "--" end
	return string.format("%." .. (digits or 3) .. "f", v)
end

local function onResults(d)
	UI.results.Visible = true
	UI.launchBtn.Visible = false
	UI.shiftBtn.Visible = false
	UI.nosBtn.Visible = false
	UI.resTitle.Text = if d.tie then "TIE!" elseif d.win then "YOU WIN!" else "YOU LOSE"
	UI.resTitle.TextColor3 = if d.win then C_GREEN elseif d.tie then C_AMBER else C_RED
	local function line(r)
		if r.foul then return string.format("%-10s  RED LIGHT", r.name:sub(1, 10)) end
		return string.format("%-10s  RT %s  ET %s  %s mph", r.name:sub(1, 10), fmt(r.rt), fmt(r.et), r.trap and tostring(math.floor(r.trap)) or "--")
	end
	UI.resBody.Text = line(d.me) .. "\n\n" .. line(d.opp) .. "\n\nRT = reaction time, ET = time down the track"
	UI.resCash.Text = "+" .. UI.money(d.cash)
end

local function onEnd()
	cur = nil
	unbind()
	setWalk(true)
	UI.setRacing(false)
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	for _, n in { "Stage", "A1", "A2", "A3", "G", "R" } do
		setTree(1, n, nil)
		setTree(2, n, nil)
	end
end

-- tree lights + camera every frame
local function render(dt)
	if not cur then return end
	local t = workspace:GetServerTimeNow()
	local tr = cur.tree
	local lit = {
		Stage = if t >= tr.stage then C_STAGE else nil,
		A1 = if t >= tr.a1 and t < tr.green then C_AMBER else nil,
		A2 = if t >= tr.a2 and t < tr.green then C_AMBER else nil,
		A3 = if t >= tr.a3 and t < tr.green then C_AMBER else nil,
		G = if t >= tr.green and not cur.red then C_GREEN else nil,
		R = if cur.red then C_RED else nil,
	}
	if not cur.treeDone then
		for _, n in { "Stage", "A1", "A2", "A3", "G", "R" } do
			local c = lit[n]
			UI.setLight(n, c)
			setTree(cur.lane, n, c)
			if n ~= "R" then setTree(3 - cur.lane, n, c) end
		end
		if t > tr.green + 3 then cur.treeDone = true end
	end
	local m = cur.model
	if m and m.Parent then
		local p = m:GetPivot().Position
		local side = if cur.lane == 1 then -13 else 13
		local want = CFrame.lookAt(p + Vector3.new(-21, 7.5, side), p + Vector3.new(16, 1.5, 0))
		local cam = workspace.CurrentCamera
		cam.CFrame = cam.CFrame:Lerp(want, math.clamp(dt * 7, 0, 1))
	end
end

function Race.init(ui)
	UI = ui
	UI.launchBtn.Activated:Connect(launch)
	UI.shiftBtn.Activated:Connect(shift)
	UI.nosBtn.Activated:Connect(nitrous)
	Remotes.RaceEvent.OnClientEvent:Connect(function(d)
		if d.type == "start" then
			onStart(d)
		elseif d.type == "tick" then
			onTick(d)
		elseif d.type == "redlight" then
			if cur then cur.red = true end
			say("RED LIGHT! Too early", C_RED, 2)
		elseif d.type == "shift" then
			local c = if d.rating == "PERFECT" then C_GREEN elseif d.rating == "GOOD" then C_AMBER else C_RED
			say(d.rating .. " SHIFT", c, 0.7)
		elseif d.type == "nos" then
			say("💨 NITROUS!", Color3.fromRGB(90, 160, 255), 0.9)
			UI.nosBtn.Visible = false
		elseif d.type == "results" then
			onResults(d)
		elseif d.type == "end" then
			onEnd()
		end
	end)
	RunService.RenderStepped:Connect(render)
end

return Race
