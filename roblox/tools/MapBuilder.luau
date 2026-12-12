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
	local X0, X1 = -140, 3300
	local L = X1 - X0
	local CX = (X0 + X1) / 2

	-- ground
	local base = workspace:FindFirstChild("Baseplate")
	if not base then
		base = Instance.new("Part")
		base.Name = "Baseplate"
		base.Anchored = true
		base.Locked = true
		base.Parent = workspace
	end
	if base then
		-- parts can only be 2048 studs long, so the ground is 3 tiles: garage end, middle, far end
		base.Size = Vector3.new(2040, 16, 900)
		base.Position = Vector3.new(1340, -8, 0)
		for i, cx in { -700, 3380 } do
			local g = workspace:FindFirstChild("Ground" .. i) or Instance.new("Part")
			g.Name = "Ground" .. i
			g.Anchored = true
			g.Locked = true
			g.Size = Vector3.new(2040, 16, 900)
			g.Position = Vector3.new(cx, -8, 0)
			g.Color = Color3.fromRGB(76, 120, 60)
			g.Material = Enum.Material.Grass
			g.TopSurface = Enum.SurfaceType.Smooth
			g.Parent = workspace
		end
		base.Color = Color3.fromRGB(76, 120, 60)
		base.Material = Enum.Material.Grass
		local tex = base:FindFirstChildOfClass("Texture")
		if tex then tex:Destroy() end
	end

	-- strip
	-- the strip is longer than 2048 studs (the biggest a part can be), so build it in two halves
	for _, seg in { { X0, CX }, { CX, X1 } } do
		local sl, sc = seg[2] - seg[1], (seg[1] + seg[2]) / 2
		part(m, "Asphalt", Vector3.new(sl, 0.4, 36), Vector3.new(sc, 0, 0), Color3.fromRGB(42, 42, 46), Enum.Material.Asphalt)
		part(m, "CenterLine", Vector3.new(sl, 0.05, 0.4), Vector3.new(sc, 0.23, 0), Color3.fromRGB(255, 210, 0), Enum.Material.SmoothPlastic, { CanCollide = false })
		for _, z in { -16.5, 16.5 } do
			part(m, "EdgeLine", Vector3.new(sl, 0.05, 0.4), Vector3.new(sc, 0.23, z), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, { CanCollide = false })
			part(m, "Wall", Vector3.new(sl, 3, 1.2), Vector3.new(sc, 1.5, z > 0 and 18.6 or -18.6), Color3.fromRGB(200, 200, 200), Enum.Material.Concrete)
		end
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
	gantry(QUARTER, "1/4 MILE FINISH")
	gantry(2872, "1/2 MILE FINISH")
	gantry(718, "1/8 MILE FINISH")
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

	-- garage: turntable + dyno bay (the client's Showroom uses these exact spots)
	local G = Instance.new("Folder")
	G.Name = "Garage"
	G.Parent = m
	local gx, gz = -107, -80
	local GW, GD, GH = 100, 60, 22
	local wallC = Color3.fromRGB(38, 41, 48)
	part(G, "Floor", Vector3.new(GW, 0.5, GD), Vector3.new(gx, 0.05, gz), Color3.fromRGB(88, 92, 100), Enum.Material.Concrete)
	part(G, "BackWall", Vector3.new(GW, GH, 1.5), Vector3.new(gx, GH / 2, gz - GD / 2), wallC, Enum.Material.Brick)
	part(G, "LeftWall", Vector3.new(1.5, GH, GD), Vector3.new(gx - GW / 2, GH / 2, gz), wallC, Enum.Material.Brick)
	part(G, "RightWall", Vector3.new(1.5, GH, GD), Vector3.new(gx + GW / 2, GH / 2, gz), wallC, Enum.Material.Brick)
	part(G, "Roof", Vector3.new(GW + 3, 1, GD + 3), Vector3.new(gx, GH + 0.5, gz), Color3.fromRGB(25, 27, 32), Enum.Material.Metal)
	part(G, "FrontHeader", Vector3.new(GW, 4, 1.5), Vector3.new(gx, GH - 2, gz + GD / 2), wallC, Enum.Material.Brick)
	local sgn = part(G, "Sign", Vector3.new(50, 5, 0.6), Vector3.new(gx, GH + 3.5, gz + GD / 2 + 0.6), Color3.fromRGB(15, 15, 18))
	sign(sgn, Enum.NormalId.Front, "WRENCHWORKS GARAGE")
	sign(sgn, Enum.NormalId.Back, "WRENCHWORKS GARAGE")
	-- floor stripes + ceiling lights
	for _, x in { gx - 38, gx - 1, gx + 38 } do
		part(G, "FloorLine", Vector3.new(0.4, 0.04, GD - 6), Vector3.new(x, 0.31, gz), Color3.fromRGB(255, 200, 0), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	for _, x in { gx - 30, gx, gx + 30 } do
		local lamp = part(G, "CeilingLight", Vector3.new(18, 0.4, 1.2), Vector3.new(x, GH - 0.3, gz), Color3.fromRGB(255, 250, 235), Enum.Material.Neon, { CanCollide = false })
		local l = Instance.new("SurfaceLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 30
		l.Brightness = 2.5
		l.Angle = 120
		l.Parent = lamp
	end
	-- turntable (left bay)
	local tt = part(G, "Turntable", Vector3.new(0.15, 24, 24), Vector3.new(-128, 0.375, -80), Color3.fromRGB(50, 52, 58), Enum.Material.DiamondPlate, { Shape = Enum.PartType.Cylinder })
	tt.CFrame = CFrame.new(-128, 0.375, -80) * CFrame.Angles(0, 0, math.rad(90))
	local ring = part(G, "TurntableRing", Vector3.new(0.12, 24.6, 24.6), Vector3.new(-128, 0.33, -80), Color3.fromRGB(255, 138, 43), Enum.Material.Neon, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	ring.CFrame = CFrame.new(-128, 0.33, -80) * CFrame.Angles(0, 0, math.rad(90))
	-- dyno bay (right bay): rollers sunk into the floor, a frame, a big cooling fan and the computer
	local bay = Instance.new("Folder")
	bay.Name = "DynoBay"
	bay.Parent = m
	part(bay, "DynoPit", Vector3.new(6, 0.1, 10), Vector3.new(-86, 0.27, -80), Color3.fromRGB(25, 25, 28), Enum.Material.Metal, { CanCollide = false })
	for _, dx in { -0.75, 0.75 } do
		local r = part(bay, "Roller", Vector3.new(9, 1.3, 1.3), Vector3.new(-86 + dx, -0.32, -80), Color3.fromRGB(175, 175, 182), Enum.Material.DiamondPlate, { Shape = Enum.PartType.Cylinder, CanCollide = false })
		r.CFrame = CFrame.new(-86 + dx, -0.32, -80) * CFrame.Angles(0, math.rad(90), 0)
	end
	for _, z in { -85.5, -74.5 } do
		part(bay, "DynoRail", Vector3.new(14, 0.25, 0.6), Vector3.new(-82, 0.42, z), Color3.fromRGB(255, 200, 0), Enum.Material.Metal, { CanCollide = false })
	end
	part(bay, "FanBox", Vector3.new(1.5, 6, 6), Vector3.new(-66, 3.3, -80), Color3.fromRGB(30, 32, 36), Enum.Material.Metal)
	local fan = part(bay, "FanGrill", Vector3.new(0.2, 5, 5), Vector3.new(-66.8, 3.3, -80), Color3.fromRGB(90, 92, 98), Enum.Material.DiamondPlate, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	fan.CFrame = CFrame.new(-66.8, 3.3, -80)
	local cart = part(bay, "DynoComputer", Vector3.new(2.5, 3.5, 2), Vector3.new(-72, 2.05, -104), Color3.fromRGB(45, 48, 55), Enum.Material.Metal)
	local scr = part(bay, "DynoScreen", Vector3.new(0.2, 2, 3), Vector3.new(-72, 4.6, -104), Color3.fromRGB(10, 10, 12), Enum.Material.SmoothPlastic)
	scr.CFrame = CFrame.new(-72, 4.6, -103.5) * CFrame.Angles(0, math.rad(90), 0)
	sign(scr, Enum.NormalId.Front, "DYNO", Color3.fromRGB(5, 20, 10), Color3.fromRGB(60, 255, 120))
	local _ = cart
	-- shop decor along the back wall: tool chests, tire rack, workbench, posters
	for i = 0, 3 do
		part(G, "ToolChest", Vector3.new(5, 4.5, 2.5), Vector3.new(gx - 44 + i * 6, 2.55, gz - GD / 2 + 2.2), Color3.fromRGB(200, 30, 30), Enum.Material.Metal)
		part(G, "ToolChestTop", Vector3.new(5, 2.2, 2.3), Vector3.new(gx - 44 + i * 6, 5.9, gz - GD / 2 + 2.1), Color3.fromRGB(170, 25, 25), Enum.Material.Metal)
	end
	for i = 0, 5 do
		local t = part(G, "Tire", Vector3.new(1.3, 3.2, 3.2), Vector3.new(gx + 18 + i * 1.5, 1.9, gz - GD / 2 + 2.5), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
		t.CFrame = CFrame.new(gx + 18 + i * 1.5, 1.9, gz - GD / 2 + 2.5)
	end
	part(G, "Workbench", Vector3.new(14, 0.4, 3), Vector3.new(gx + 38, 3.6, gz - GD / 2 + 2.5), Color3.fromRGB(120, 85, 50), Enum.Material.Wood)
	for _, dx in { -6.5, 6.5 } do
		part(G, "BenchLeg", Vector3.new(0.4, 3.3, 2.6), Vector3.new(gx + 38 + dx, 1.95, gz - GD / 2 + 2.5), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	end
	part(G, "Pegboard", Vector3.new(14, 6, 0.3), Vector3.new(gx + 38, 8, gz - GD / 2 + 0.9), Color3.fromRGB(180, 150, 110), Enum.Material.Wood)
	for i, txt in { "BOOST IS LIFE", "STREET TUNERS", "NO PREP NO PROBLEM" } do
		local poster = part(G, "Poster", Vector3.new(7, 4.5, 0.2), Vector3.new(gx - 20 + (i - 1) * 12, 11, gz - GD / 2 + 0.85), Color3.fromRGB(15, 15, 18))
		sign(poster, Enum.NormalId.Front, txt, Color3.fromRGB(20, 20, 24), if i == 2 then Color3.fromRGB(255, 138, 43) else Color3.fromRGB(240, 240, 240))
	end
	part(G, "Path", Vector3.new(20, 0.45, 70), Vector3.new(gx + 70, 0.02, -45), Color3.fromRGB(90, 90, 96), Enum.Material.Concrete)

	local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(gx, 0.8, gz + GD / 2 + 14)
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
