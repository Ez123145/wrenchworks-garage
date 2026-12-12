-- Builds a car out of parts. Upgrades show on the car: hood scoop/blower (turbo), big rear tires, wing, nitrous bottle.
local CarBuilder = {}

local function part(model, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = model
	return p
end

function CarBuilder.build(levels, colorHex, name)
	levels = levels or {}
	local m = Instance.new("Model")
	m.Name = name or "Car"
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	local col = Color3.fromHex(colorHex or "#d81e2c")
	local dark = Color3.fromRGB(25, 25, 28)
	local chrome = Color3.fromRGB(200, 200, 205)
	local turbo = levels.turbo or 0
	local tires = levels.tires or 0

	local body = part(m, "Body", Vector3.new(12, 1.5, 5.6), CFrame.new(0, 1.9, 0), col)
	body.Reflectance = 0.08
	m.PrimaryPart = body
	part(m, "Nose", Vector3.new(2.2, 0.9, 5.4), CFrame.new(6.6, 1.6, 0), col)
	part(m, "Cabin", Vector3.new(4.8, 1.4, 4.9), CFrame.new(-0.9, 3.3, 0), col)
	part(m, "Windshield", Vector3.new(0.2, 1.6, 4.6), CFrame.new(1.75, 3.3, 0) * CFrame.Angles(0, 0, math.rad(-35)), Color3.fromRGB(20, 30, 40), Enum.Material.Glass).Transparency = 0.2
	part(m, "RearGlass", Vector3.new(0.2, 1.5, 4.6), CFrame.new(-3.55, 3.3, 0) * CFrame.Angles(0, 0, math.rad(35)), Color3.fromRGB(20, 30, 40), Enum.Material.Glass).Transparency = 0.2
	for _, z in { 2.47, -2.47 } do
		part(m, "SideGlass", Vector3.new(3.6, 0.9, 0.05), CFrame.new(-0.9, 3.45, z), Color3.fromRGB(20, 30, 40), Enum.Material.Glass)
	end
	-- lights
	for _, z in { 1.9, -1.9 } do
		part(m, "Headlight", Vector3.new(0.2, 0.45, 1.2), CFrame.new(7.7, 1.75, z), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
		part(m, "Taillight", Vector3.new(0.2, 0.4, 1.4), CFrame.new(-6.05, 2.1, z), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	end
	-- wheels (rear ones get bigger with drag radials)
	local frontD, rearD = 2.2, 2.2 + math.min(tires, 5) * 0.12
	local rearW = 1.1 + math.min(tires, 5) * 0.12
	for _, w in { { 4.1, 2.75, frontD, 1.1 }, { 4.1, -2.75, frontD, 1.1 }, { -4.0, 2.75 + (rearW - 1.1) / 2, rearD, rearW }, { -4.0, -2.75 - (rearW - 1.1) / 2, rearD, rearW } } do
		local x, z, d, wd = w[1], w[2], w[3], w[4]
		local cf = CFrame.new(x, d / 2, z) * CFrame.Angles(0, math.rad(90), 0)
		part(m, "Tire", Vector3.new(wd, d, d), cf, dark, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part(m, "Rim", Vector3.new(wd + 0.04, d * 0.62, d * 0.62), cf, chrome, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	-- turbo / blower on the hood
	if turbo >= 3 then
		part(m, "Blower", Vector3.new(2.4, 1.1, 2.0), CFrame.new(3.6, 3.15, 0), chrome, Enum.Material.Metal)
		part(m, "Scoop", Vector3.new(1.4, 0.9, 2.2), CFrame.new(3.9, 4.1, 0), dark)
	elseif turbo >= 1 then
		part(m, "HoodScoop", Vector3.new(2.6, 0.45, 2.0), CFrame.new(3.6, 2.85, 0), col)
		part(m, "ScoopHole", Vector3.new(0.1, 0.3, 1.6), CFrame.new(4.95, 2.85, 0), dark)
	end
	-- rear wing
	if tires >= 3 or (levels.weight or 0) >= 3 then
		for _, z in { 1.8, -1.8 } do
			part(m, "WingPost", Vector3.new(0.3, 1.0, 0.3), CFrame.new(-5.3, 3.1, z), dark)
		end
		part(m, "Wing", Vector3.new(1.4, 0.15, 5.8), CFrame.new(-5.4, 3.65, 0), dark)
	end
	-- exhaust with fire (nitrous) and tire smoke (wheelspin)
	local exhaust = part(m, "Exhaust", Vector3.new(0.6, 0.35, 0.35), CFrame.new(-6.2, 1.25, 1.4), chrome, Enum.Material.Metal)
	local fire = Instance.new("Fire")
	fire.Name = "NosFire"
	fire.Heat = 0
	fire.Size = 3
	fire.Color = Color3.fromRGB(80, 140, 255)
	fire.SecondaryColor = Color3.fromRGB(255, 255, 255)
	fire.Enabled = false
	fire.Parent = exhaust
	local smokePart = part(m, "SmokeEmitter", Vector3.new(0.2, 0.2, 5), CFrame.new(-4.2, 0.3, 0), dark)
	smokePart.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Name = "TireSmoke"
	smoke.Color = Color3.fromRGB(230, 230, 230)
	smoke.Opacity = 0.35
	smoke.RiseVelocity = 2
	smoke.Size = 4
	smoke.Enabled = false
	smoke.Parent = smokePart
	if (levels.nitrous or 0) > 0 then
		part(m, "NosBottle", Vector3.new(0.6, 2.2, 0.6), CFrame.new(-1.5, 3.25, 1.4) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 90, 230), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	-- name tag
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 40)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 250
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = name or ""
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = bb
	bb.Parent = body
	return m
end

return CarBuilder
