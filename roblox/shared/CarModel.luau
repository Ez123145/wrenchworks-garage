-- Builds a 3D car from a Street Tuners build: body style per car, paint + finish, and the parts you can see.
-- Used by the server (race cars) and the client (garage / dyno showroom). Car faces +X. Game by Ezra Strickland.
local CarModel = {}

-- L length, W width, H body height, cab {x offset, length, height}, hood: how long the front is
local BODY = {
	hatch = { L = 11, W = 5.4, H = 1.6, cab = { -0.8, 6.2, 1.6 }, ride = 0, tall = 0 },
	coupe = { L = 12, W = 5.6, H = 1.5, cab = { -0.9, 4.8, 1.4 }, ride = 0, tall = 0 },
	sedan = { L = 13, W = 5.7, H = 1.6, cab = { -0.6, 5.8, 1.5 }, ride = 0, tall = 0 },
	muscle = { L = 13.5, W = 6.0, H = 1.7, cab = { -1.4, 5.0, 1.4 }, ride = 0, tall = 0 },
	gasser = { L = 12.5, W = 5.6, H = 1.7, cab = { -1.4, 4.6, 1.5 }, ride = 1.3, tall = 0, noseUp = true },
	gt = { L = 13, W = 6.0, H = 1.2, cab = { -0.4, 4.6, 1.2 }, ride = -0.2, tall = 0 },
	roadster = { L = 11, W = 5.4, H = 1.3, cab = { -1.6, 2.6, 0.9 }, ride = -0.1, tall = 0, open = true },
	wagon = { L = 13.5, W = 5.7, H = 1.6, cab = { -1.6, 8.0, 1.5 }, ride = 0, tall = 0 },
	kei = { L = 9, W = 4.6, H = 1.5, cab = { 1.2, 3.0, 2.2 }, ride = 0.2, tall = 0, bed = true },
	pickup = { L = 15, W = 6.0, H = 2.0, cab = { 1.6, 4.2, 2.0 }, ride = 0.8, tall = 0, bed = true },
	suv = { L = 14, W = 6.0, H = 2.1, cab = { -1.0, 9.0, 2.0 }, ride = 0.8, tall = 0 },
	van = { L = 14, W = 6.0, H = 2.6, cab = { -0.6, 11.0, 2.4 }, ride = 0.4, tall = 0 },
	promod = { L = 14.5, W = 5.8, H = 1.4, cab = { -1.8, 4.2, 1.3 }, ride = -0.1, tall = 0 },
}
CarModel.BODY = BODY

local function part(m, name, size, cf, color, material, shape)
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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = m
	return p
end

local function hex(h, fallback)
	local ok, c = pcall(Color3.fromHex, h or "")
	return if ok then c else (fallback or Color3.fromRGB(220, 60, 60))
end

-- build: { car, parts = {slot=id}, paint = {c, finish, wrap, wrapC}, air }
-- bodyOf: the CARS table's body field
function CarModel.build(build, bodyName, label)
	local P = function(slot) return (build.parts and build.parts[slot]) or "stock" end
	local B = BODY[bodyName] or BODY.coupe
	local m = Instance.new("Model")
	m.Name = label or "Car"
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	local paint = build.paint or {}
	local col = hex(paint.c)
	local dark = Color3.fromRGB(22, 22, 25)
	local chrome = Color3.fromRGB(205, 205, 212)
	local glassCol = Color3.fromRGB(25, 35, 45)
	local fin = paint.finish or "gloss"
	local mat = if fin == "matte" then Enum.Material.SmoothPlastic elseif fin == "metal" or fin == "candy" or fin == "chrome" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	local refl = if fin == "matte" then 0 elseif fin == "chrome" then 0.6 elseif fin == "gloss" then 0.08 else 0.15

	-- ride height: lift kits up, springs/coilovers/air down
	local susp = P("susp")
	local ride = B.ride + (if susp == "lift4" then 1.2 elseif susp == "lift8" then 2.4 elseif susp == "springs" then -0.25 elseif susp == "coil" then -0.35 elseif susp == "air" then (if build.air then -0.8 else -0.2) elseif susp == "drag" then 0.2 else 0)
	-- wheels
	local ws = P("wsize")
	local wheelD = 2.3 + (if ws == "p1" then 0.15 elseif ws == "p2" then 0.3 elseif ws == "p4" then 0.55 elseif ws == "p6" then 0.8 else 0)
	local tires = P("tires")
	local chunky = tires == "at" or tires == "mt"
	if chunky then wheelD += 0.45 end
	local rearD, rearW, frontW = wheelD, 1.1, 1.0
	if tires == "drag" or tires == "slick" or tires == "pro" or tires == "mayhem275" then
		rearD += 0.5
		rearW = 1.7
	end
	if bodyName == "promod" then
		frontW = 0.6
		rearD += 0.6
		rearW = 1.9
	end
	local flare = P("flares")
	local extraW = if flare == "wide" then 0.7 elseif flare == "flares" then 0.35 else 0
	local W = B.W + extraW
	local axleY = wheelD / 2
	local bodyY = axleY + 0.6 + B.H / 2 + ride
	local halfL = B.L / 2

	local body = part(m, "Body", Vector3.new(B.L, B.H, W), CFrame.new(0, bodyY, 0) * (if B.noseUp then CFrame.Angles(0, 0, math.rad(2.5)) else CFrame.new()), col, mat)
	body.Reflectance = refl
	m.PrimaryPart = body
	-- cabin + glass
	local tint = P("tint")
	local glassT = if tint == "limo" or tint == "mirror" then 0 elseif tint == "dark" then 0.05 else 0.25
	local cab = B.cab
	if not B.open then
		local cabY = bodyY + B.H / 2 + cab[3] / 2
		local roofCol = if P("roof") == "carbon" then Color3.fromRGB(30, 30, 34) else col
		part(m, "Cabin", Vector3.new(cab[2], cab[3], W - 0.5), CFrame.new(cab[1], cabY, 0), roofCol, mat).Reflectance = refl
		local gw = part(m, "Windshield", Vector3.new(0.25, cab[3] * 0.85, W - 0.8), CFrame.new(cab[1] + cab[2] / 2 + 0.05, cabY, 0), glassCol, Enum.Material.Glass)
		gw.Transparency = glassT
		for _, z in { (W - 0.5) / 2 + 0.03, -(W - 0.5) / 2 - 0.03 } do
			local sg = part(m, "SideGlass", Vector3.new(cab[2] * 0.8, cab[3] * 0.6, 0.06), CFrame.new(cab[1], cabY + 0.1, z), glassCol, Enum.Material.Glass)
			sg.Transparency = glassT
		end
	else
		part(m, "Windshield", Vector3.new(0.2, 1.0, W - 1.0), CFrame.new(cab[1] + cab[2] / 2, bodyY + B.H / 2 + 0.5, 0) * CFrame.Angles(0, 0, math.rad(-25)), glassCol, Enum.Material.Glass).Transparency = 0.3
		part(m, "Seats", Vector3.new(1.4, 1.0, W - 1.6), CFrame.new(cab[1] - 0.6, bodyY + B.H / 2 + 0.3, 0), dark)
	end
	if B.bed then
		local bedL = halfL - (cab[1] + cab[2] / 2) - 0.3
		local bedX = -halfL + (halfL + (cab[1] - cab[2] / 2)) / 2
		local bl = (cab[1] - cab[2] / 2) + halfL
		for _, z in { W / 2 - 0.15, -W / 2 + 0.15 } do
			part(m, "BedSide", Vector3.new(bl, 0.8, 0.3), CFrame.new(bedX, bodyY + B.H / 2 + 0.4, z), col, mat)
		end
		part(m, "Tailgate", Vector3.new(0.3, 0.8, W), CFrame.new(-halfL + 0.15, bodyY + B.H / 2 + 0.4, 0), col, mat)
		local _ = bedL
	end
	-- lights
	local led = P("lights") == "led"
	for _, z in { W / 2 - 1.0, -(W / 2 - 1.0) } do
		part(m, "Headlight", Vector3.new(0.2, 0.45, 1.1), CFrame.new(halfL + 0.05, bodyY + 0.15, z), if led then Color3.fromRGB(220, 240, 255) else Color3.fromRGB(255, 245, 210), Enum.Material.Neon)
		part(m, "Taillight", Vector3.new(0.2, 0.4, 1.3), CFrame.new(-halfL - 0.05, bodyY + 0.2, z), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
	end
	-- wheels
	local rimId = P("wheels")
	local rimCol = if rimId == "chrome" or rimId == "spinner" then Color3.fromRGB(235, 235, 240) elseif rimId == "forged" or rimId == "drag" then Color3.fromRGB(60, 60, 66) elseif rimId == "beadlock" then Color3.fromRGB(30, 30, 30) else chrome
	local fx, rx = halfL - 2.4, -halfL + 2.6
	for _, w in { { fx, wheelD, frontW, 1 }, { rx, rearD, rearW, -1 } } do
		for _, side in { 1, -1 } do
			local d, wd = w[2], w[3]
			local z = side * (W / 2 - 0.2 + (wd - 1.0) / 2)
			local cf = CFrame.new(w[1], d / 2, z) * CFrame.Angles(0, math.rad(90), 0)
			part(m, "Tire", Vector3.new(wd, d, d), cf, dark, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			part(m, "Rim", Vector3.new(wd + 0.05, d * (if chunky then 0.5 else 0.6), d * (if chunky then 0.5 else 0.6)), cf, rimCol, Enum.Material.Metal, Enum.PartType.Cylinder)
		end
	end
	-- hood
	local hood = P("hood")
	local hoodX = halfL - 2.6
	local topY = bodyY + B.H / 2
	if hood == "scoop" then
		part(m, "HoodScoop", Vector3.new(2.6, 0.45, 2.0), CFrame.new(hoodX, topY + 0.22, 0), col, mat)
	elseif hood == "vent" then
		part(m, "HoodVent", Vector3.new(1.6, 0.08, 2.6), CFrame.new(hoodX, topY + 0.04, 0), dark)
	elseif hood == "blower" or P("super") == "roots" or P("super") == "twinroots" or P("super") == "goliath" then
		part(m, "Blower", Vector3.new(2.4, 1.1, 2.0), CFrame.new(hoodX, topY + 0.55, 0), chrome, Enum.Material.Metal)
		part(m, "BlowerScoop", Vector3.new(1.4, 0.9, 2.2), CFrame.new(hoodX + 0.3, topY + 1.5, 0), dark)
	end
	if P("hoodmat") == "carbon" then
		part(m, "CarbonHood", Vector3.new(3.4, 0.06, W - 0.6), CFrame.new(hoodX - 0.2, topY + 0.03, 0), Color3.fromRGB(30, 30, 34))
	end
	if P("super") == "roofblower" then
		part(m, "RoofBlower", Vector3.new(2.0, 1.2, 1.8), CFrame.new(cab[1], topY + cab[3] + 0.6, 0), chrome, Enum.Material.Metal)
	end
	-- front / sides / rear aero
	local front = P("front")
	if front == "lip" or front == "splitter" then
		part(m, "Splitter", Vector3.new(if front == "splitter" then 1.2 else 0.6, 0.12, W), CFrame.new(halfL + 0.2, bodyY - B.H / 2 - 0.05, 0), dark)
	elseif front == "bullbar" then
		part(m, "BullBar", Vector3.new(0.4, 1.4, W - 1.2), CFrame.new(halfL + 0.5, bodyY, 0), dark, Enum.Material.Metal)
	end
	if P("skirts") ~= "stock" then
		for _, z in { W / 2 + 0.1, -W / 2 - 0.1 } do
			part(m, "Skirt", Vector3.new(B.L - 6, 0.35, 0.25), CFrame.new(0, bodyY - B.H / 2 - 0.05, z), if P("skirts") == "steps" then chrome else col, mat)
		end
	end
	if P("rear") == "diffuser" then
		part(m, "Diffuser", Vector3.new(0.8, 0.4, W - 1.4), CFrame.new(-halfL - 0.2, bodyY - B.H / 2, 0), dark)
	end
	local wing = P("wing")
	if wing ~= "stock" then
		local h = if wing == "duck" or wing == "lip" then 0.2 elseif wing == "gt" then 1.1 elseif wing == "swan" then 1.4 else 1.8
		local wl = if wing == "drag" then 1.8 else 1.3
		if wing == "duck" or wing == "lip" then
			part(m, "Spoiler", Vector3.new(0.6, 0.25, W - 0.6), CFrame.new(-halfL + 0.3, topY + 0.15, 0), col, mat)
		else
			for _, z in { W / 2 - 1.2, -(W / 2 - 1.2) } do
				part(m, "WingPost", Vector3.new(0.25, h, 0.25), CFrame.new(-halfL + 0.9, topY + h / 2, z), dark)
			end
			part(m, "Wing", Vector3.new(wl, 0.15, W + 0.3), CFrame.new(-halfL + 0.8, topY + h, 0), dark)
		end
	end
	if P("wbar") == "wheelie" then
		for _, z in { 1.2, -1.2 } do
			part(m, "WheelieBar", Vector3.new(4.5, 0.2, 0.2), CFrame.new(-halfL - 2.0, 0.7, z) * CFrame.Angles(0, 0, math.rad(6)), chrome, Enum.Material.Metal)
			part(m, "WheelieWheel", Vector3.new(0.3, 0.6, 0.6), CFrame.new(-halfL - 4.2, 0.3, z) * CFrame.Angles(0, math.rad(90), 0), dark, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end
	if P("chute") ~= "stock" then
		part(m, "Chute", Vector3.new(0.9, 0.9, 1.2), CFrame.new(-halfL - 0.4, topY - 0.1, 0), Color3.fromRGB(230, 40, 40))
	end
	local rack = P("rack")
	if rack == "rack" or rack == "both" then
		part(m, "RoofRack", Vector3.new(cab[2] * 0.7, 0.2, W - 1.0), CFrame.new(cab[1], topY + cab[3] + 0.15, 0), dark, Enum.Material.Metal)
	end
	if rack == "lightbar" or rack == "both" then
		part(m, "LightBar", Vector3.new(0.4, 0.35, W - 1.2), CFrame.new(cab[1] + cab[2] / 2 - 0.4, topY + cab[3] + 0.35, 0), Color3.fromRGB(255, 250, 230), Enum.Material.Neon)
	end
	if P("cage") == "cage" and not B.open then
		part(m, "Cage", Vector3.new(0.15, cab[3] * 0.8, W - 1.0), CFrame.new(cab[1] - 0.5, topY + cab[3] / 2, 0), Color3.fromRGB(240, 240, 240), Enum.Material.Metal)
	end
	-- exhaust: count of tips by exhaust part, with nitrous fire + tire smoke
	local exh = P("exhaust")
	local tips = if exh == "dual" or exh == "straight" then { 1.3, -1.3 } else { 1.3 }
	local fire
	for _, z in tips do
		local tip = part(m, "Exhaust", Vector3.new(0.6, if exh == "straight" then 0.45 else 0.35, if exh == "straight" then 0.45 else 0.35), CFrame.new(-halfL - 0.25, bodyY - B.H / 2 + 0.1, z), chrome, Enum.Material.Metal)
		if not fire then
			fire = Instance.new("Fire")
			fire.Name = "NosFire"
			fire.Heat = 0
			fire.Size = 3
			fire.Color = Color3.fromRGB(80, 140, 255)
			fire.SecondaryColor = Color3.new(1, 1, 1)
			fire.Enabled = false
			fire.Parent = tip
		end
	end
	if P("nos") ~= "stock" then
		part(m, "NosBottle", Vector3.new(2.0, 0.6, 0.6), CFrame.new(cab[1] - 0.4, topY + 0.35, W / 2 - 1.2), Color3.fromRGB(40, 90, 230), Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	local sp = part(m, "SmokeEmitter", Vector3.new(0.2, 0.2, W), CFrame.new(rx, 0.3, 0), dark)
	sp.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Name = "TireSmoke"
	smoke.Color = Color3.fromRGB(235, 235, 235)
	smoke.Opacity = 0.35
	smoke.RiseVelocity = 2
	smoke.Size = 5
	smoke.Enabled = false
	smoke.Parent = sp
	-- underglow
	if P("glow") ~= "stock" then
		local gl = part(m, "Underglow", Vector3.new(B.L - 2, 0.1, W - 1), CFrame.new(0, bodyY - B.H / 2 - 0.1, 0), Color3.fromRGB(0, 200, 255), Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color = gl.Color
		l.Range = 10
		l.Brightness = 2
		l.Parent = gl
	end
	-- the pivot sits on the ground at the middle of the car
	m.WorldPivot = CFrame.new(0, 0, 0)
	if label then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 40)
		bb.StudsOffset = Vector3.new(0, 4.5, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 250
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = label
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.3
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Parent = bb
		bb.Parent = body
	end
	return m
end

return CarModel
