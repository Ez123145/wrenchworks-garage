-- WrenchWorks Street Tuners · 3D car builder (v2).
-- Every body style has real wheel arches, a sloped windshield, roof and rear glass (or a truck bed).
-- Every visible part is mounted to a named spot on the body (hood, deck, roof, bumper, sills), so nothing clips.
-- Big tires and lift kits raise the body so the tires always fit in the arches.
-- The model's pivot is the ground under the middle of the car: PivotTo(CFrame.new(x, groundY, z)) puts the tires ON the ground.
-- Car faces +X. Game by Ezra Strickland.
local CarModel = {}
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- L length, W width, H body (lower) height, fo/ro = front/rear axle distance from the ends,
-- cowl = x of the windshield base (from center), ws = windshield run, roof = roof length, rr = rear glass run (0 = straight down),
-- rh = cabin height, clear = ground clearance, bed = truck bed behind the cab, open = no roof
local BODY = {
	hatch = { L = 11.6, W = 5.6, H = 1.7, fo = 2.1, ro = 1.9, cowl = 1.5, ws = 2.0, roof = 3.8, rr = 0.7, rh = 1.6, clear = 0.55 },
	coupe = { L = 12.4, W = 5.8, H = 1.5, fo = 2.3, ro = 2.3, cowl = 1.3, ws = 2.4, roof = 2.6, rr = 2.4, rh = 1.45, clear = 0.5 },
	sedan = { L = 13.4, W = 5.9, H = 1.6, fo = 2.5, ro = 2.6, cowl = 1.6, ws = 2.2, roof = 3.6, rr = 1.8, rh = 1.55, clear = 0.55 },
	muscle = { L = 14.0, W = 6.2, H = 1.8, fo = 2.6, ro = 2.8, cowl = 0.7, ws = 2.2, roof = 2.6, rr = 2.8, rh = 1.45, clear = 0.55 },
	gasser = { L = 13.0, W = 5.8, H = 1.8, fo = 2.3, ro = 2.5, cowl = 0.5, ws = 1.4, roof = 3.0, rr = 1.2, rh = 1.6, clear = 1.3 },
	gt = { L = 13.6, W = 6.2, H = 1.25, fo = 2.6, ro = 2.7, cowl = 1.2, ws = 2.7, roof = 2.2, rr = 3.0, rh = 1.25, clear = 0.4 },
	roadster = { L = 11.6, W = 5.6, H = 1.45, fo = 2.2, ro = 2.0, cowl = 0.2, ws = 0.9, roof = 0, rr = 0, rh = 0.9, clear = 0.45, open = true },
	wagon = { L = 14.0, W = 5.9, H = 1.7, fo = 2.5, ro = 2.4, cowl = 1.7, ws = 2.1, roof = 6.4, rr = 0.4, rh = 1.55, clear = 0.55 },
	kei = { L = 9.6, W = 4.8, H = 1.6, fo = 1.3, ro = 1.4, cowl = 3.4, ws = 0.6, roof = 2.4, rr = 0, rh = 2.0, clear = 0.6, bed = true },
	pickup = { L = 16.0, W = 6.3, H = 2.0, fo = 2.8, ro = 3.2, cowl = 2.4, ws = 1.6, roof = 3.2, rr = 0, rh = 2.0, clear = 0.9, bed = true },
	suv = { L = 14.6, W = 6.3, H = 2.1, fo = 2.6, ro = 2.4, cowl = 2.0, ws = 1.8, roof = 7.8, rr = 0.3, rh = 2.1, clear = 0.9 },
	van = { L = 14.6, W = 6.2, H = 2.4, fo = 2.0, ro = 2.0, cowl = 3.6, ws = 1.6, roof = 10.2, rr = 0, rh = 2.6, clear = 0.6 },
	promod = { L = 15.2, W = 6.0, H = 1.4, fo = 3.2, ro = 2.2, cowl = 0.5, ws = 2.6, roof = 2.2, rr = 3.2, rh = 1.25, clear = 0.35 },
}
CarModel.BODY = BODY

local DARK = Color3.fromRGB(20, 20, 23)
local TRIM = Color3.fromRGB(32, 32, 36)
local CHROME = Color3.fromRGB(176, 180, 186)
local GLASS = Color3.fromRGB(28, 40, 52)

local function hex(h, fallback)
	local ok, c = pcall(Color3.fromHex, h or "")
	return if ok then c else (fallback or Color3.fromRGB(220, 60, 60))
end

local function mk(m, class, name, size, cf, color, material)
	local p = Instance.new(class)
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
	if material == Enum.Material.Metal and color == CHROME then
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = 0.3
	end
	p.Parent = m
	return p
end
local function box(m, name, x0, x1, y0, y1, z0, z1, color, material)
	if x1 - x0 < 0.02 or y1 - y0 < 0.02 or z1 - z0 < 0.02 then return nil end
	return mk(m, "Part", name, Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material)
end
-- a ramp along X. rising = true: low at x1 (front), high at x0 (back)  · used for windshields, rear glass, noses
local function ramp(m, name, x0, x1, y0, y1, zw, risingToBack, color, material)
	if x1 - x0 < 0.02 or y1 - y0 < 0.02 then return nil end
	-- WedgePart: thin edge at its -Z, tall at +Z. Turn it so the thin edge points along +X (front) or -X (back).
	local rot = if risingToBack then CFrame.Angles(0, -math.pi / 2, 0) else CFrame.Angles(0, math.pi / 2, 0)
	return mk(m, "WedgePart", name, Vector3.new(zw, y1 - y0, x1 - x0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0) * rot, color, material)
end
local function cyl(m, name, x, y, z, dia, width, color, material)
	-- a wheel-shaped cylinder whose round face looks sideways (axis along Z)
	local p = mk(m, "Part", name, Vector3.new(width, dia, dia), CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(90), 0), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function CarModel.build(build, bodyName, label)
	local P = function(slot) return (build.parts and build.parts[slot]) or "stock" end
	local B = BODY[bodyName] or BODY.coupe
	local m = Instance.new("Model")
	m.Name = label or "Car"
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)

	local paint = build.paint or {}
	local col = hex(paint.c)
	local fin = paint.finish or "gloss"
	local mat = if fin == "metal" or fin == "candy" or fin == "chrome" or fin == "pearl" or fin == "shift" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	local refl = if fin == "matte" then 0 elseif fin == "chrome" then 0.55 elseif fin == "gloss" then 0.06 else 0.12
	local tintId = P("tint")
	local glassT = if tintId == "limo" or tintId == "mirror" then 0.02 elseif tintId == "dark" then 0.12 elseif tintId == "light" then 0.25 else 0.35
	local glassCol = if tintId == "mirror" then Color3.fromRGB(150, 160, 175) else GLASS

	-- wheels and tires
	local ws = P("wsize")
	local tires = P("tires")
	local chunky = tires == "at" or tires == "mt"
	local dia = 2.3 + (if ws == "p1" then 0.15 elseif ws == "p2" then 0.3 elseif ws == "p4" then 0.55 elseif ws == "p6" then 0.8 else 0) + (if chunky then 0.45 else 0)
	local fD, rD, fW, rW = dia, dia, 1.0, 1.05
	if tires == "drag" or tires == "slick" or tires == "pro" or tires == "mayhem275" then
		rD += 0.45
		rW = 1.55
	end
	if bodyName == "promod" then
		fD, fW = dia - 0.2, 0.6
		rD, rW = dia + 0.9, 1.9
	end
	-- a real 3D body kit (from ReplicatedStorage.CarKits, made by tools/KitBuilder) replaces the boxy body
	local kitsFolder = ReplicatedStorage:FindFirstChild("CarKits")
	local kit = if CarModel.useKits ~= false and kitsFolder then kitsFolder:FindFirstChild(bodyName) else nil
	local kitA = kit and kit:GetAttributes()
	if kit then
		local k = (kitA.WheelD or 2.35) / 2.35
		fD, rD, fW, rW = fD * k, rD * k, fW * k, rW * k
	end
	local maxD = math.max(fD, rD)

	-- ride height: suspension parts and big tires
	local susp = P("susp")
	local clear = B.clear + (if susp == "lift4" then 1.1 elseif susp == "lift8" then 2.2 elseif susp == "springs" then -0.15 elseif susp == "coil" then -0.2
		elseif susp == "air" then (if build.air then -0.35 else 0) elseif susp == "drag" then 0.2 elseif susp == "level" then 0.4 else 0)
	clear = math.max(0.25, clear)
	local y0 = clear
	local yB = y0 + B.H
	-- tires must fit under the arches: arch top = tire top + gap. If the body is too low for the tires, raise it.
	local gap = 0.18
	local need = maxD + gap + 0.35 -- leave at least 0.35 of body above the arch
	if yB < need then
		y0 += need - yB
		yB = need
	end
	local yAf, yAr = fD + gap, rD + gap

	local L, W = B.L, B.W
	if kit then L, W = kitA.Len, math.min(kitA.Wid, kitA.Track * 2 + 1.4) end
	local halfL, hw = L / 2, W / 2
	local xf = halfL - B.fo -- front axle
	local xr = -halfL + B.ro -- rear axle
	if kit then xf, xr = kitA.XF, kitA.XR end
	local aF, aR = fD / 2 + 0.25, rD / 2 + 0.25 -- arch half-lengths
	local flare = P("flares")
	local flareOut = if flare == "wide" then 0.55 elseif flare == "flares" then 0.3 else 0
	local trackF = hw - fW / 2 + 0.05 + flareOut
	local trackR = hw - rW / 2 + 0.05 + flareOut + (if rW > 1.3 then 0.15 else 0)
	if kit then
		trackF = kitA.Track + flareOut
		trackR = kitA.Track + flareOut + math.max(0, rW - (kitA.WheelW or 1)) * 0.5
	end

	-- cabin positions
	local cowl = B.cowl
	local wsEnd = cowl - B.ws -- top of windshield
	local roofEnd = wsEnd - B.roof
	local rearEnd = roofEnd - B.rr -- where the rear glass meets the deck
	local cabBack = if B.rr > 0 then rearEnd else roofEnd
	local yTop = yB + B.rh
	local bedFloor = y0 + 0.55
	local deckY = yB
	if kit then
		-- lift kits / big tires raise the body; the wheels stay on the ground
		local dy = (clear - B.clear) + math.max(0, maxD - kitA.WheelD) * 0.85
		dy = math.max(dy, -0.3)
		y0, yB, yTop = kitA.Bottom + dy, kitA.Hood + dy, kitA.Roof + dy
		cowl, wsEnd, roofEnd = kitA.Cowl, kitA.RoofF, kitA.RoofB
		rearEnd, cabBack = roofEnd, roofEnd
		deckY = kitA.Deck + dy
		bedFloor = deckY
		yAf, yAr = fD + gap, rD + gap
		local c = kit:Clone()
		c:PivotTo(c:GetPivot() + Vector3.new(0, dy, 0))
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("Paint") then
					d.Color = col
					d.Material = mat
					d.Reflectance = refl
					if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
					if d:IsA("UnionOperation") then d.UsePartColor = true end
					for _, ch in d:GetChildren() do
						if ch:IsA("SurfaceAppearance") or ch:IsA("Decal") or ch:IsA("Texture") then ch:Destroy() end
					end
				elseif d:GetAttribute("Glass") then
					d.Transparency = math.max(0.02, glassT)
					if tintId == "mirror" then d.Color = glassCol end
				end
			end
		end
		c.Name = "Kit"
		c.Parent = m
	end

	local cw = W - 0.7
	local roofCol = if P("roof") == "carbon" then Color3.fromRGB(28, 28, 32) else col
	-- lower body, split into pieces around the wheel arches (only for the built-in boxy bodies)
	if not kit then
	local cuts = { -halfL, xr - aR, xr + aR, xf - aF, xf + aF, halfL }
	for i = 1, #cuts - 1 do
		local x0, x1 = cuts[i], cuts[i + 1]
		local bottom = if i == 2 then yAr elseif i == 4 then yAf else y0
		-- truck beds: behind the cab the body is a hollow box (floor + side walls)
		local pieces = { { x0, x1 } }
		if B.bed and x0 < cabBack and x1 > cabBack then pieces = { { x0, cabBack, true }, { cabBack, x1 } }
		elseif B.bed and x1 <= cabBack then pieces = { { x0, x1, true } } end
		for _, pc in pieces do
			local a, b, inBed = pc[1], pc[2], pc[3]
			if inBed then
				box(m, "Body", a, b, bottom, math.max(bottom, bedFloor), -hw, hw, col, mat)
				for _, s in { -1, 1 } do
					box(m, "BedSide", a, b, math.max(bottom, bedFloor), yB, if s < 0 then -hw else hw - 0.3, if s < 0 then -hw + 0.3 else hw, col, mat)
				end
			else
				local p = box(m, "Body", a, b, bottom, yB, -hw, hw, col, mat)
				if p then p.Reflectance = refl end
			end
		end
	end
	-- dark wheel wells so you can't see through the arches
	for _, a in { { xf, aF, yAf }, { xr, aR, yAr } } do
		box(m, "WheelWell", a[1] - a[2] + 0.05, a[1] + a[2] - 0.05, y0 + 0.1, a[3], -hw + 0.9, hw - 0.9, DARK)
	end
	if B.bed then
		box(m, "BedFloor", -halfL + 0.3, cabBack, bedFloor - 0.05, bedFloor, -hw + 0.3, hw - 0.3, TRIM)
		box(m, "Tailgate", -halfL, -halfL + 0.3, bedFloor, yB, -hw + 0.3, hw - 0.3, col, mat)
	end
	-- bumpers
	box(m, "FrontBumper", halfL - 0.05, halfL + 0.25, y0, y0 + 0.55, -hw + 0.2, hw - 0.2, TRIM)
	box(m, "RearBumper", -halfL - 0.25, -halfL + 0.05, y0, y0 + 0.55, -hw + 0.2, hw - 0.2, TRIM)
	box(m, "Grille", halfL, halfL + 0.06, y0 + 0.65, yB - 0.45, -hw + 1.4, hw - 1.4, DARK)

	-- cabin: windshield, roof, rear glass, side glass
	if B.open then
		local w = ramp(m, "Windshield", wsEnd, cowl, yB, yB + B.rh, cw, true, glassCol, Enum.Material.Glass)
		if w then w.Transparency = 0.3 end
		box(m, "Seats", cowl - 3.4, cowl - 1.2, yB - 0.2, yB + 0.7, -hw + 0.8, hw - 0.8, DARK)
		box(m, "Rollbar", cowl - 3.6, cowl - 3.3, yB, yB + 1.3, -hw + 0.9, hw - 0.9, if P("cage") ~= "stock" then CHROME else TRIM, Enum.Material.Metal)
	else
		local w = ramp(m, "Windshield", wsEnd, cowl, yB, yTop, cw, true, glassCol, Enum.Material.Glass)
		if w then w.Transparency = glassT end
		box(m, "Roof", roofEnd, wsEnd, yTop - 0.22, yTop, -cw / 2, cw / 2, roofCol, mat).Reflectance = refl
		local core = box(m, "SideGlass", roofEnd, wsEnd, yB, yTop - 0.22, -cw / 2, cw / 2, glassCol, Enum.Material.Glass)
		if core then core.Transparency = glassT end
		-- pillars in paint color so the cabin has shape
		box(m, "BPillar", roofEnd + (wsEnd - roofEnd) * 0.45, roofEnd + (wsEnd - roofEnd) * 0.45 + 0.25, yB, yTop - 0.2, -cw / 2 - 0.02, cw / 2 + 0.02, roofCol, mat)
		if B.rr > 0 then
			local r = ramp(m, "RearGlass", rearEnd, roofEnd, yB, yTop, cw, false, glassCol, Enum.Material.Glass)
			if r then r.Transparency = glassT end
		else
			box(m, "BackWall", roofEnd - 0.2, roofEnd, yB, yTop, -cw / 2, cw / 2, roofCol, mat)
		end
	end
	end -- not kit
	local deckX0, deckX1 = -halfL, (if B.open then cowl - 3.6 else cabBack) -- trunk / deck area
	local deckLen = deckX1 - deckX0

	-- lights
	local led = P("lights") == "led"
	local lensSmoke = P("lens") == "smoked"
	for _, s in (if kit then {} else { -1, 1 }) do
		box(m, "Headlight", halfL - 0.02, halfL + 0.12, yB - 0.55, yB - 0.15, s * (hw - 1.45), s * (hw - 0.35), if led then Color3.fromRGB(220, 240, 255) else Color3.fromRGB(255, 244, 205), Enum.Material.Neon)
		if P("halo") == "halo" then
			box(m, "Halo", halfL + 0.12, halfL + 0.16, yB - 0.6, yB - 0.1, s * (hw - 1.5), s * (hw - 0.3), Color3.fromRGB(200, 230, 255), Enum.Material.Neon)
		end
		local tl = box(m, "Taillight", -halfL - 0.12, -halfL + 0.02, yB - 0.5, yB - 0.15, s * (hw - 1.45), s * (hw - 0.35), Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
		if tl and lensSmoke then tl.Color = Color3.fromRGB(120, 15, 15) end
	end

	-- wheels
	local rimId = P("wheels")
	local rimCol = if rimId == "chrome" or rimId == "spinner" then CHROME elseif rimId == "forged" or rimId == "drag" or rimId == "beadlock" then Color3.fromRGB(55, 55, 60)
		elseif rimId == "deep" then Color3.fromRGB(200, 170, 90) elseif rimId == "mesh" then Color3.fromRGB(190, 190, 196) else CHROME
	local rimK = if chunky then 0.52 elseif rimId == "deep" or rimId == "forged" then 0.68 else 0.62
	for _, w in { { xf, fD, fW, trackF }, { xr, rD, rW, trackR } } do
		for _, s in { -1, 1 } do
			local x, d, wd, tz = w[1], w[2], w[3], w[4]
			cyl(m, "Tire", x, d / 2, s * tz, d, wd, DARK)
			cyl(m, "Rim", x, d / 2, s * (tz + 0.02), d * rimK, wd, rimCol, Enum.Material.Metal)
			cyl(m, "Hub", x, d / 2, s * (tz + wd / 2 + 0.02), d * 0.2, 0.08, TRIM)
			-- spokes so you can see the wheels turn
			local sz = s * (tz + wd / 2 + 0.01)
			for k = 0, 2 do
				local sp = mk(m, "Part", "Spoke", Vector3.new(d * rimK * 0.95, 0.12, 0.06), CFrame.new(x, d / 2, sz) * CFrame.Angles(0, 0, math.rad(k * 60)), if chunky then TRIM else rimCol, Enum.Material.Metal)
				sp:SetAttribute("Axle", if x == xr then "rear" else "front")
			end
			if P("brakes") == "bbk" then
				cyl(m, "Caliper", x + d * 0.18, d / 2 + d * 0.12, s * (tz - wd / 2 + 0.05), d * 0.22, 0.12, Color3.fromRGB(220, 30, 30))
			end
		end
	end
	-- lifted: show the frame, axles and shocks under the body so it doesn't float
	local axleY = math.max(fD, rD) / 2
	if y0 - axleY > 0.7 then
		for _, s in { -1, 1 } do
			box(m, "FrameRail", xr - aR, xf + aF, axleY + 0.2, y0, s * (hw - 1.7) - 0.25, s * (hw - 1.7) + 0.25, DARK, Enum.Material.Metal)
		end
		for _, a in { { xf, fD }, { xr, rD } } do
			box(m, "Axle", a[1] - 0.25, a[1] + 0.25, a[2] / 2 - 0.25, a[2] / 2 + 0.25, -hw + 0.6, hw - 0.6, TRIM, Enum.Material.Metal)
			for _, s in { -1, 1 } do
				box(m, "Shock", a[1] - 0.6, a[1] - 0.25, a[2] / 2, y0 + 0.1, s * (hw - 1.2) - 0.18, s * (hw - 1.2) + 0.18, Color3.fromRGB(255, 200, 0), Enum.Material.Metal)
			end
		end
	end
	-- fender flares over the arches
	if flareOut > 0 then
		for _, a in { { xf, aF, yAf }, { xr, aR, yAr } } do
			for _, s in { -1, 1 } do
				box(m, "Flare", a[1] - a[2] - 0.15, a[1] + a[2] + 0.15, a[3] - 0.05, a[3] + 0.3, if s < 0 then -hw - flareOut else hw, if s < 0 then -hw else hw + flareOut, if flare == "wide" then col else TRIM, mat)
			end
		end
	end

	-- hood: scoops, vents, blowers (sit ON the hood)
	local hoodX = (halfL + cowl) / 2
	local hoodLen = halfL - cowl
	local hood = P("hood")
	local sup = P("super")
	local bigBlower = hood == "blower" or sup == "roots" or sup == "twinroots" or sup == "goliath" or sup == "bigscrew"
	if bigBlower then
		box(m, "BlowerCase", hoodX - 1.1, hoodX + 1.1, yB, yB + 1.0, -0.9, 0.9, CHROME, Enum.Material.Metal)
		box(m, "BlowerScoop", hoodX - 0.7, hoodX + 0.9, yB + 1.0, yB + 1.75, -1.0, 1.0, DARK)
		box(m, "ScoopMouth", hoodX + 0.9, hoodX + 0.95, yB + 1.1, yB + 1.65, -0.8, 0.8, Color3.fromRGB(10, 10, 10))
	elseif hood == "scoop" then
		ramp(m, "HoodScoop", hoodX - 1.4, hoodX + 1.0, yB, yB + 0.5, 1.8, false, col, mat)
	elseif hood == "vent" then
		for i = -1, 1 do
			box(m, "HoodVent", hoodX - 0.8, hoodX + 0.8, yB, yB + 0.06, i * 0.7 - 0.25, i * 0.7 + 0.25, DARK)
		end
	end
	if P("hoodmat") == "carbon" and not bigBlower then
		box(m, "CarbonHood", cowl + 0.1, halfL - 0.1, yB, yB + 0.03, -hw + 0.3, hw - 0.3, Color3.fromRGB(26, 26, 30))
	end
	if P("pins") == "pins" then
		for _, s in { -1, 1 } do
			box(m, "HoodPin", halfL - 0.7, halfL - 0.5, yB, yB + 0.08, s * 1.6 - 0.1, s * 1.6 + 0.1, CHROME, Enum.Material.Metal)
		end
	end
	if sup == "roofblower" and not B.open then
		box(m, "RoofBlower", (roofEnd + wsEnd) / 2 - 1.0, (roofEnd + wsEnd) / 2 + 1.0, yTop, yTop + 1.1, -0.85, 0.85, CHROME, Enum.Material.Metal)
	end
	local pw = P("power")
	if pw ~= "stock" and not bigBlower and hood ~= "scoop" then
		-- turbos show as a shiny snail poking out of the hood on the side
		cyl(m, "Turbo", hoodX + 0.3, yB + 0.25, hw - 1.3, 0.8, 0.5, CHROME, Enum.Material.Metal)
		if pw == "twin" or pw == "quad" or pw == "raven" or pw == "fireball" or pw == "eviltwin" then
			cyl(m, "Turbo2", hoodX + 0.3, yB + 0.25, -hw + 1.3, 0.8, 0.5, CHROME, Enum.Material.Metal)
		end
	end

	-- front / sides / rear aero
	local front = P("front")
	if front == "lip" or front == "splitter" then
		box(m, "Splitter", halfL - 0.3, halfL + (if front == "splitter" then 0.9 else 0.45), y0 - 0.12, y0, -hw + 0.2, hw - 0.2, DARK)
	elseif front == "bullbar" then
		box(m, "BullBar", halfL + 0.25, halfL + 0.55, y0 + 0.2, yB - 0.1, -hw + 1.1, hw - 1.1, DARK, Enum.Material.Metal)
	end
	local sk = P("skirts")
	if sk ~= "stock" then
		for _, s in { -1, 1 } do
			box(m, "SideSkirt", xr + aR, xf - aF, y0 - 0.08, y0 + 0.3, if s < 0 then -hw - 0.15 else hw, if s < 0 then -hw else hw + 0.15, if sk == "steps" then CHROME else col, if sk == "steps" then Enum.Material.DiamondPlate else mat)
		end
	end
	if P("rear") == "diffuser" then
		for i = -2, 2 do
			box(m, "DiffuserFin", -halfL - 0.5, -halfL, y0 - 0.1, y0 + 0.35, i * 0.7 - 0.05, i * 0.7 + 0.05, DARK)
		end
		box(m, "Diffuser", -halfL - 0.5, -halfL, y0 - 0.12, y0, -hw + 0.9, hw - 0.9, DARK)
	end
	-- wing: on the trunk lid, or on the roof edge for hatches / wagons / vans with no trunk
	local wing = P("wing")
	if wing ~= "stock" then
		local onRoof = deckLen < 1.6 and not B.open and not B.bed
		local baseY = if onRoof then yTop else deckY
		local wx = if onRoof then roofEnd + 0.4 else deckX0 + math.min(0.9, deckLen * 0.4)
		if wing == "duck" or wing == "lip" then
			ramp(m, "Spoiler", wx - 0.35, wx + 0.45, baseY, baseY + (if wing == "duck" then 0.35 else 0.22), W - 0.8, true, col, mat)
		else
			local h = if wing == "gt" then 1.0 elseif wing == "swan" then 1.3 else 1.7
			if onRoof then h *= 0.45 end
			local chord = if wing == "drag" then 1.7 else 1.2
			for _, s in { -1, 1 } do
				box(m, "WingPost", wx - 0.15, wx + 0.15, baseY, baseY + h, s * 1.4 - 0.1, s * 1.4 + 0.1, DARK)
			end
			box(m, "Wing", wx - chord / 2, wx + chord / 2, baseY + h, baseY + h + 0.16, -hw - 0.1, hw + 0.1, if P("roof") == "carbon" then Color3.fromRGB(28, 28, 32) else DARK)
			for _, s in { -1, 1 } do
				box(m, "Endplate", wx - chord / 2, wx + chord / 2, baseY + h - 0.3, baseY + h + 0.35, if s < 0 then -hw - 0.18 else hw + 0.1, if s < 0 then -hw - 0.1 else hw + 0.18, DARK)
			end
		end
	end
	if P("wbar") == "wheelie" then
		for _, s in { -1, 1 } do
			box(m, "WheelieBar", -halfL - 3.6, -halfL, 0.45, 0.6, s * 1.2 - 0.08, s * 1.2 + 0.08, CHROME, Enum.Material.Metal)
			cyl(m, "WheelieWheel", -halfL - 3.6, 0.3, s * 1.2, 0.6, 0.25, DARK)
		end
	end
	if P("chute") ~= "stock" then
		box(m, "ChutePack", -halfL - 0.7, -halfL - 0.25, y0 + 0.6, y0 + 1.4, -0.5, 0.5, Color3.fromRGB(220, 35, 35))
	end
	local rack = P("rack")
	if not B.open then
		if rack == "rack" or rack == "both" then
			box(m, "RoofRack", roofEnd + 0.3, wsEnd - 0.3, yTop + 0.05, yTop + 0.22, -cw / 2 + 0.2, cw / 2 - 0.2, TRIM, Enum.Material.Metal)
		end
		if rack == "lightbar" or rack == "both" then
			box(m, "LightBar", wsEnd - 0.6, wsEnd - 0.2, yTop + 0.22, yTop + 0.55, -cw / 2 + 0.3, cw / 2 - 0.3, Color3.fromRGB(255, 250, 230), Enum.Material.Neon)
		end
		if rack == "scoop" then
			box(m, "RoofScoop", wsEnd - 1.6, wsEnd - 0.3, yTop, yTop + 0.4, -0.6, 0.6, col, mat)
		end
	end
	-- inside the cabin (seen through the glass)
	if not B.open then
		local cage = P("cage")
		if cage ~= "stock" then
			box(m, "CageHoop", roofEnd + 0.3, roofEnd + 0.45, yB, yTop - 0.25, -cw / 2 + 0.2, cw / 2 - 0.2, CHROME, Enum.Material.Metal)
			if cage == "cage" then
				box(m, "CageBar", roofEnd + 0.3, wsEnd - 0.4, yTop - 0.4, yTop - 0.25, -0.08, 0.08, CHROME, Enum.Material.Metal)
			end
		end
		if P("seats") ~= "stock" then
			for _, s in { -1, 1 } do
				box(m, "BucketSeat", roofEnd + 0.8, roofEnd + 1.6, yB - 0.2, yB + 1.0, s * 1.2 - 0.5, s * 1.2 + 0.5, if P("seats") == "carbon" then TRIM else Color3.fromRGB(180, 30, 30))
			end
		end
	end
	-- nitrous bottle: in the bed for trucks, otherwise in the back of the cabin
	if P("nos") ~= "stock" then
		local nx = if B.bed then (-halfL + cabBack) / 2 else roofEnd + 0.6
		local ny = if B.bed then bedFloor + 0.3 else yB + 0.3
		local b = mk(m, "Part", "NosBottle", Vector3.new(1.8, 0.55, 0.55), CFrame.new(nx, ny, 0), Color3.fromRGB(40, 90, 230), Enum.Material.Metal)
		b.Shape = Enum.PartType.Cylinder
	end

	-- exhaust tips under the rear bumper (+ nitrous fire and tire smoke)
	local exh = P("exhaust")
	local tipsZ = if exh == "dual" or exh == "straight" then { hw - 1.2, -(hw - 1.2) } else { hw - 1.2 }
	local tipD = if exh == "straight" then 0.5 elseif exh == "stock" then 0.32 else 0.42
	local fire
	for _, z in tipsZ do
		local tip = mk(m, "Part", "Exhaust", Vector3.new(0.7, tipD, tipD), CFrame.new(-halfL - 0.15, y0 + 0.15, z) * CFrame.Angles(0, 0, 0), CHROME, Enum.Material.Metal)
		tip.Shape = Enum.PartType.Cylinder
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
	local sp = box(m, "SmokeEmitter", xr - 0.1, xr + 0.1, 0.1, 0.3, -hw, hw, DARK)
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
		local gl = box(m, "Underglow", -halfL + 1.5, halfL - 1.5, math.max(0.08, y0 - 0.25), math.max(0.12, y0 - 0.2), -hw + 0.8, hw - 0.8, if P("glow") == "rgb" then Color3.fromRGB(190, 60, 255) else Color3.fromRGB(0, 200, 255), Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color = gl.Color
		l.Range = 12
		l.Brightness = 2
		l.Parent = gl
	end

	-- PrimaryPart + pivot on the ground under the middle of the car
	local body = m:FindFirstChild("Body")
	if not body then
		body = mk(m, "Part", "Body", Vector3.new(1, 1, 1), CFrame.new(0, y0 + 0.5, 0), col)
		body.Transparency = 1
	end
	m.PrimaryPart = body
	body.PivotOffset = body.CFrame:Inverse() * CFrame.new(0, 0, 0)

	if label then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 40)
		bb.StudsOffset = Vector3.new(0, yTop + 2 - body.Position.Y, 0)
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
	m:SetAttribute("RearAxleX", xr)
	m:SetAttribute("RearTireD", rD)
	m:SetAttribute("Length", L)
	return m
end

return CarModel
