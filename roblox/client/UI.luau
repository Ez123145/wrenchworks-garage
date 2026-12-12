-- Menus: top bar, garage (upgrades + paint), race buttons, race HUD and results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Physics = require(Shared:WaitForChild("Physics"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local UI = { profile = nil, racing = false }

local ACCENT = Color3.fromRGB(255, 138, 43)
local PANEL = Color3.fromRGB(18, 21, 27)
local TEXT = Color3.fromRGB(240, 240, 240)
local MUTED = Color3.fromRGB(150, 160, 172)

local function make(class, props, children)
	local o = Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then o[k] = v end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end
UI.make = make

local function corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 10) })
end
local function label(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or TEXT
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return make("TextLabel", props)
end
local function button(props)
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.AutoButtonColor = true
	local b = make("TextButton", props, { corner(10) })
	return b
end
UI.button = button
UI.label = label
UI.corner = corner

local function money(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return "$" .. out
end
UI.money = money

function UI.init()
	local gui = make("ScreenGui", { Name = "WWRacing", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	UI.gui = gui
	local scale = make("UIScale", { Parent = gui })
	local function fit()
		local cam = workspace.CurrentCamera
		if cam then scale.Scale = math.clamp(cam.ViewportSize.Y / 900, 0.55, 1.1) end
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	-- top bar
	local top = make("Frame", { Name = "TopBar", Size = UDim2.fromOffset(520, 64), Position = UDim2.fromOffset(16, 64), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, Parent = gui }, { corner(12) })
	UI.topBar = top
	label({ Text = "WRENCHWORKS RACING", Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(14, 6), TextSize = 22, Font = Enum.Font.GothamBlack, TextColor3 = ACCENT, Parent = top })
	UI.stats = label({ Text = "Loading…", Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(14, 34), TextSize = 17, Parent = top })

	-- garage panel
	local g = make("Frame", { Name = "Garage", Size = UDim2.fromOffset(400, 560), Position = UDim2.fromOffset(16, 140), BackgroundColor3 = PANEL, BackgroundTransparency = 0.1, Parent = gui }, { corner(14) })
	UI.garage = g
	label({ Text = "🔧 GARAGE", Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(14, 10), TextSize = 22, Font = Enum.Font.GothamBlack, Parent = g })
	UI.carLine = label({ Text = "", Size = UDim2.new(1, -28, 0, 40), Position = UDim2.fromOffset(14, 40), TextSize = 15, TextColor3 = MUTED, TextWrapped = true, Parent = g })
	UI.rows = {}
	for i, u in Config.UPGRADES do
		local row = make("Frame", { Size = UDim2.new(1, -24, 0, 62), Position = UDim2.fromOffset(12, 84 + (i - 1) * 68), BackgroundColor3 = Color3.fromRGB(30, 35, 44), Parent = g }, { corner(10) })
		label({ Text = u.icon .. " " .. u.name, Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(10, 6), TextSize = 17, Parent = row })
		local pips = label({ Text = "", Size = UDim2.new(1, -130, 0, 16), Position = UDim2.fromOffset(10, 28), TextSize = 14, TextColor3 = ACCENT, Parent = row })
		label({ Text = u.desc, Size = UDim2.new(1, -130, 0, 14), Position = UDim2.fromOffset(10, 44), TextSize = 12, TextColor3 = MUTED, Font = Enum.Font.Gotham, Parent = row })
		local buy = button({ Text = "", Size = UDim2.fromOffset(108, 40), Position = UDim2.new(1, -116, 0, 11), TextSize = 16, BackgroundColor3 = Color3.fromRGB(46, 160, 67), Parent = row })
		buy.Activated:Connect(function()
			Remotes.BuyUpgrade:FireServer(u.id)
		end)
		UI.rows[u.id] = { pips = pips, buy = buy, u = u }
	end
	label({ Text = "🎨 Paint", Size = UDim2.fromOffset(100, 20), Position = UDim2.fromOffset(14, 496), TextSize = 15, Parent = g })
	for i, hex in Config.COLORS do
		local sw = button({ Text = "", Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(14 + (i - 1) * 37, 520), BackgroundColor3 = Color3.fromHex(hex), Parent = g })
		make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 0, Name = "Sel", Parent = sw })
		sw.Activated:Connect(function()
			Remotes.SetColor:FireServer(hex)
		end)
		UI.rows["c" .. i] = { swatch = sw, hex = hex }
	end

	-- race buttons
	local menu = make("Frame", { Name = "RaceMenu", Size = UDim2.fromOffset(560, 80), Position = UDim2.new(0.5, -280, 1, -110), BackgroundTransparency = 1, Parent = gui })
	UI.menu = menu
	local ai = button({ Text = "⚡ RACE AI", Size = UDim2.fromOffset(270, 76), BackgroundColor3 = ACCENT, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 26, Parent = menu })
	local pvp = button({ Text = "👥 RACE A PLAYER", Size = UDim2.fromOffset(270, 76), Position = UDim2.fromOffset(290, 0), BackgroundColor3 = Color3.fromRGB(123, 77, 255), TextSize = 24, Parent = menu })
	UI.pvpBtn = pvp
	ai.Activated:Connect(function()
		Remotes.RequestRace:FireServer("ai")
	end)
	pvp.Activated:Connect(function()
		Remotes.RequestRace:FireServer(UI.waiting and "cancel" or "pvp")
	end)
	Remotes.QueueStatus.OnClientEvent:Connect(function(q)
		UI.waiting = q.waiting
		pvp.Text = if q.waiting then "⏳ WAITING… (tap to cancel)" else "👥 RACE A PLAYER"
		pvp.TextSize = if q.waiting then 18 else 24
	end)

	UI.buildRaceHud(gui)

	Remotes.Profile.OnClientEvent:Connect(function(d)
		UI.profile = d
		UI.refresh()
	end)
end

function UI.refresh()
	local d = UI.profile
	if not d then return end
	UI.stats.Text = string.format("💰 %s     🏆 %d wins     ⏱ best %s", money(d.cash), d.wins, if d.best and d.best > 0 then string.format("%.3f", d.best) else "--")
	local et, trap, st = Physics.estimate(d.levels)
	UI.carLine.Text = string.format("%d HP · %d kg · grip %.2f\nPerfect run: about %.2f sec @ %d mph", math.floor(st.hp), math.floor(st.mass), st.grip, et, math.floor(trap))
	for id, row in UI.rows do
		if row.u then
			local lv = d.levels[id] or 0
			row.pips.Text = string.rep("■", lv) .. string.rep("□", row.u.max - lv)
			if lv >= row.u.max then
				row.buy.Text = "MAX"
				row.buy.BackgroundColor3 = Color3.fromRGB(70, 75, 85)
			else
				local price = row.u.price[lv + 1]
				row.buy.Text = money(price)
				row.buy.BackgroundColor3 = if d.cash >= price then Color3.fromRGB(46, 160, 67) else Color3.fromRGB(120, 50, 50)
			end
		elseif row.swatch then
			row.swatch.Sel.Thickness = if row.hex == d.color then 3 else 0
		end
	end
end

local LIGHT_OFF = Color3.fromRGB(45, 45, 48)
function UI.buildRaceHud(gui)
	local h = make("Frame", { Name = "RaceHud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = gui })
	UI.hud = h
	-- tree
	local tree = make("Frame", { Size = UDim2.fromOffset(360, 70), Position = UDim2.new(0.5, -180, 0, 14), BackgroundColor3 = PANEL, BackgroundTransparency = 0.2, Parent = h }, { corner(14) })
	UI.lights = {}
	for i, n in { "Stage", "A1", "A2", "A3", "G", "R" } do
		local l = make("Frame", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(12 + (i - 1) * 57, 12), BackgroundColor3 = LIGHT_OFF, Parent = tree }, { corner(23) })
		UI.lights[n] = l
	end
	-- progress
	local prog = make("Frame", { Size = UDim2.fromOffset(520, 10), Position = UDim2.new(0.5, -260, 0, 94), BackgroundColor3 = Color3.fromRGB(40, 44, 52), Parent = h }, { corner(5) })
	UI.meDot = make("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(-8, -3), BackgroundColor3 = ACCENT, Parent = prog }, { corner(8) })
	UI.oppDot = make("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(-6, -1), BackgroundColor3 = Color3.fromRGB(123, 77, 255), Parent = prog }, { corner(6) })
	UI.vsLabel = label({ Text = "", Size = UDim2.fromOffset(520, 22), Position = UDim2.new(0.5, -260, 0, 108), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Parent = h })
	-- big message
	UI.msg = label({ Text = "", Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromScale(0, 0.22), TextSize = 58, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Parent = h })
	-- dash
	local dash = make("Frame", { Size = UDim2.fromOffset(480, 110), Position = UDim2.new(0.5, -240, 1, -130), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, Parent = h }, { corner(14) })
	local tachBg = make("Frame", { Size = UDim2.fromOffset(300, 26), Position = UDim2.fromOffset(16, 18), BackgroundColor3 = Color3.fromRGB(40, 44, 52), Parent = dash }, { corner(6) })
	UI.tach = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(46, 200, 90), Parent = tachBg }, { corner(6) })
	UI.shiftLight = make("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(326, 18), BackgroundColor3 = LIGHT_OFF, Parent = dash }, { corner(13) })
	UI.rpm = label({ Text = "0 rpm", Size = UDim2.fromOffset(300, 20), Position = UDim2.fromOffset(16, 50), TextSize = 16, TextColor3 = MUTED, Parent = dash })
	UI.gear = label({ Text = "N", Size = UDim2.fromOffset(100, 60), Position = UDim2.fromOffset(366, 4), TextSize = 54, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Parent = dash })
	UI.mph = label({ Text = "0 mph", Size = UDim2.fromOffset(140, 30), Position = UDim2.fromOffset(340, 66), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Parent = dash })
	UI.keys = label({ Text = "SPACE = launch / shift   ·   N = nitrous", Size = UDim2.fromOffset(330, 20), Position = UDim2.fromOffset(16, 78), TextSize = 13, TextColor3 = MUTED, Font = Enum.Font.Gotham, Parent = dash })
	-- buttons (big for phones)
	UI.launchBtn = button({ Text = "LAUNCH", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = Color3.fromRGB(46, 160, 67), TextSize = 28, Parent = h })
	UI.shiftBtn = button({ Text = "SHIFT ▲", Size = UDim2.fromOffset(170, 110), Position = UDim2.new(1, -190, 1, -250), BackgroundColor3 = ACCENT, TextColor3 = Color3.fromRGB(20, 20, 20), TextSize = 28, Visible = false, Parent = h })
	UI.nosBtn = button({ Text = "💨 NOS", Size = UDim2.fromOffset(170, 70), Position = UDim2.new(1, -190, 1, -130), BackgroundColor3 = Color3.fromRGB(40, 90, 230), TextSize = 24, Visible = false, Parent = h })
	-- results
	local res = make("Frame", { Size = UDim2.fromOffset(460, 300), Position = UDim2.new(0.5, -230, 0.5, -150), BackgroundColor3 = PANEL, Visible = false, Parent = h }, { corner(16) })
	UI.results = res
	UI.resTitle = label({ Text = "", Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 14), TextSize = 44, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Parent = res })
	UI.resBody = label({ Text = "", Size = UDim2.new(1, -40, 0, 150), Position = UDim2.fromOffset(20, 76), TextSize = 18, Font = Enum.Font.RobotoMono, TextYAlignment = Enum.TextYAlignment.Top, Parent = res })
	UI.resCash = label({ Text = "", Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 1, -56), TextSize = 30, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(80, 220, 120), TextXAlignment = Enum.TextXAlignment.Center, Parent = res })
end

function UI.setLight(name, color)
	local l = UI.lights[name]
	if l then l.BackgroundColor3 = color or LIGHT_OFF end
end
UI.LIGHT_OFF = LIGHT_OFF

function UI.setRacing(on)
	UI.racing = on
	UI.garage.Visible = not on
	UI.menu.Visible = not on
	UI.topBar.Visible = not on
	UI.hud.Visible = on
	UI.results.Visible = false
end

return UI
