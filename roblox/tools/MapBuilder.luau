-- Builds the WrenchWorks Dragway. Run once from the installer (it rebuilds the strip if you run it again).
local MapBuilder = {}

local function part(parent, name, size, pos, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function sign(p, face, text, bg, fg)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = bg or Color3.fromRGB(15, 15, 18)
	t.TextColor3 = fg or Color3.fromRGB(255, 138, 43)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = text
	t.Parent = sg
	sg.Parent = p
end

function MapBuilder.build()
	local old = workspace:FindFirstChild("DragStrip")
	if old then old:Destroy() end
	local m = Instance.new("Folder")
	m.Name = "DragStrip"

	local QUARTER = 1436 -- 402 m in studs
	local X0, X1 = -140, 2300
	local L = X1 - X0
	local CX = (X0 + X1) / 2

	-- ground
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base.Size = Vector3.new(3200, 16, 900)
		base.Position = Vector3.new(1050, -8, 0)
		base.Color = Color3.fromRGB(76, 120, 60)
		base.Material = Enum.Material.Grass
		local tex = base:FindFirstChildOfClass("Texture")
		if tex then tex:Destroy() end
	end

	-- strip
	part(m, "Asphalt", Vector3.new(L, 0.4, 36), Vector3.new(CX, 0, 0), Color3.fromRGB(42, 42, 46), Enum.Material.Asphalt)
	part(m, "LaunchPad", Vector3.new(260, 0.42, 34), Vector3.new(-10, 0.01, 0), Color3.fromRGB(70, 70, 74), Enum.Material.Concrete)
	part(m, "CenterLine", Vector3.new(L, 0.05, 0.4), Vector3.new(CX, 0.23, 0), Color3.fromRGB(255, 210, 0), Enum.Material.SmoothPlastic, { CanCollide = false })
	for _, z in { -16.5, 16.5 } do
		part(m, "EdgeLine", Vector3.new(L, 0.05, 0.4), Vector3.new(CX, 0.23, z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { CanCollide = false })
		part(m, "Wall", Vector3.new(L, 3, 1.2), Vector3.new(CX, 1.5, z > 0 and 18.6 or -18.6), Color3.fromRGB(200, 200, 200), Enum.Material.Concrete)
	end
	part(m, "StartLine", Vector3.new(0.8, 0.05, 33), Vector3.new(0, 0.24, 0), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { CanCollide = false })
	-- checkered finish line
	for i = 0, 16 do
		for j = 0, 1 do
			local white = (i + j) % 2 == 0
			part(m, "Finish", Vector3.new(2, 0.05, 2), Vector3.new(QUARTER - 1 + j * 2, 0.24, -16 + i * 2), white and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end

	-- gantries
	local function gantry(x, text)
		for _, z in { -21, 21 } do
			part(m, "Post", Vector3.new(1.5, 22, 1.5), Vector3.new(x, 11, z), Color3.fromRGB(30, 30, 34), Enum.Material.Metal)
		end
		local beam = part(m, "Banner", Vector3.new(1, 6, 43.5), Vector3.new(x, 20, 0), Color3.fromRGB(15, 15, 18), Enum.Material.SmoothPlastic)
		sign(beam, Enum.NormalId.Left, text)
		sign(beam, Enum.NormalId.Right, text)
	end
	gantry(-30, "WRENCHWORKS DRAGWAY")
	gantry(QUARTER, "FINISH")
	-- 1/8 mile marker
	for _, z in { -21, 21 } do
		local s = part(m, "EighthMark", Vector3.new(0.5, 4, 4), Vector3.new(718, 5, z), Color3.fromRGB(15, 15, 18))
		sign(s, Enum.NormalId.Left, "1/8")
		part(m, "EighthPost", Vector3.new(0.5, 3, 0.5), Vector3.new(718, 1.5, z), Color3.fromRGB(30, 30, 34), Enum.Material.Metal)
	end

	-- Christmas tree (the client lights it up)
	local tree = Instance.new("Folder")
	tree.Name = "Tree"
	tree.Parent = m
	part(tree, "Pole", Vector3.new(0.8, 11, 0.8), Vector3.new(14, 5.5, 0), Color3.fromRGB(30, 30, 34), Enum.Material.Metal)
	part(tree, "Head", Vector3.new(1, 7.5, 3.6), Vector3.new(14, 7.4, 0), Color3.fromRGB(20, 20, 22), Enum.Material.Metal)
	local ys = { Stage = 10.6, A1 = 9.4, A2 = 8.3, A3 = 7.2, G = 6.0, R = 4.8 }
	for lane, z in { -1.0, 1.0 } do
		for n, y in ys do
			local p = part(tree, "L" .. lane .. "_" .. n, Vector3.new(0.9, 0.9, 0.9), Vector3.new(13.4, y, z), Color3.fromRGB(40, 40, 40), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
			p.Parent = tree
		end
	end

	-- light poles
	for x = 100, 2200, 300 do
		for _, z in { -24, 24 } do
			part(m, "LightPole", Vector3.new(0.8, 26, 0.8), Vector3.new(x, 13, z), Color3.fromRGB(60, 60, 64), Enum.Material.Metal)
			local lamp = part(m, "Lamp", Vector3.new(3, 0.6, 2), Vector3.new(x, 26, z * 0.9), Color3.fromRGB(255, 245, 220), Enum.Material.Neon, { CanCollide = false })
			local l = Instance.new("SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Range = 45
			l.Brightness = 3
			l.Angle = 100
			l.Parent = lamp
		end
	end

	-- grandstand
	for i = 0, 5 do
		part(m, "Bleacher", Vector3.new(320, 1.2, 4), Vector3.new(160, 0.6 + i * 1.4, 30 + i * 4), Color3.fromRGB(170, 175, 185), Enum.Material.DiamondPlate)
	end

	-- garage + spawn
	local gx, gz = -110, -70
	part(m, "GarageFloor", Vector3.new(70, 0.5, 46), Vector3.new(gx, 0.05, gz), Color3.fromRGB(110, 110, 116), Enum.Material.Concrete)
	part(m, "GarageBack", Vector3.new(70, 18, 1.5), Vector3.new(gx, 9, gz - 23), Color3.fromRGB(35, 38, 45), Enum.Material.Brick)
	part(m, "GarageLeft", Vector3.new(1.5, 18, 46), Vector3.new(gx - 35, 9, gz), Color3.fromRGB(35, 38, 45), Enum.Material.Brick)
	part(m, "GarageRight", Vector3.new(1.5, 18, 46), Vector3.new(gx + 35, 9, gz), Color3.fromRGB(35, 38, 45), Enum.Material.Brick)
	part(m, "GarageRoof", Vector3.new(73, 1, 49), Vector3.new(gx, 18.5, gz), Color3.fromRGB(25, 27, 32), Enum.Material.Metal)
	local gs = part(m, "GarageSign", Vector3.new(44, 6, 1), Vector3.new(gx, 22, gz + 23), Color3.fromRGB(15, 15, 18))
	sign(gs, Enum.NormalId.Front, "WRENCHWORKS GARAGE")
	sign(gs, Enum.NormalId.Back, "WRENCHWORKS GARAGE")
	local glight = Instance.new("PointLight")
	glight.Range = 40
	glight.Brightness = 2
	glight.Parent = gs
	part(m, "Path", Vector3.new(16, 0.45, 70), Vector3.new(gx + 60, 0.02, -45), Color3.fromRGB(90, 90, 96), Enum.Material.Concrete)

	local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(gx + 60, 0.8, -40)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(255, 138, 43)
	spawn.Parent = workspace
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end

	-- sky / light
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 17.6
	Lighting.Brightness = 2.2
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local a = Instance.new("Atmosphere")
		a.Density = 0.28
		a.Haze = 1.2
		a.Color = Color3.fromRGB(255, 200, 160)
		a.Parent = Lighting
	end

	-- whole map visible from anywhere (the strip is long)
	pcall(function()
		workspace.StreamingEnabled = false
	end)

	m.Parent = workspace
	local cars = workspace:FindFirstChild("RaceCars") or Instance.new("Folder")
	cars.Name = "RaceCars"
	cars.Parent = workspace
	print("[WrenchWorks Racing] dragway built")
end

return MapBuilder
