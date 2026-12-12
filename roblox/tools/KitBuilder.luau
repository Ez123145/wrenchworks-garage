-- Studio-only: turns free Creator Store car models into clean "body kits" the game can paint and bolt parts onto.
-- For each body: load by asset id, delete every script/sound/seat/collision box, find and remove its wheels
-- (the game puts its own wheels on, so rims/tires/sizes still change), turn it to face +X, scale it so the
-- wheels are the game's size, measure the hood / roof / deck heights with raycasts, and tag the paint and glass parts.
-- Saved in ReplicatedStorage.CarKits so both the server (race cars) and clients (garage, previews) can use them.
-- Run in the command bar (Edit mode): require(game.ServerStorage.WWTools.KitBuilder:Clone()).build()
local Scout = require(game:GetService("ServerStorage").WWTools.Scout:Clone())
local KB = {}

-- body = { asset id, flip (front is the other way), extra names to delete }
KB.KITS = {
	muscle = { 3469030735 },
	promod = { 16772668451, minBright = 0.2 },
	gasser = { 5432218872, paintBig = true },
	pickup = { 18431383784 },
	hatch = { 157445433, minBright = 0.12 },
	coupe = { 1803558897, paintBig = true },
	sedan = { 8117116725 },
	gt = { 9982083585 },
	roadster = { 227625102 },
	wagon = { 4738333886 },
	kei = { 99978537649914, paintBig = true },
	suv = { 9428805057 },
	van = { 139481494979863 },
}
-- target length (studs) for each body, a bit longer than the game's own boxy bodies
KB.LEN = { hatch = 12.8, coupe = 13.6, sedan = 14.7, muscle = 15.4, gasser = 14.3, gt = 15, roadster = 12.8, wagon = 15.4, kei = 10.6, pickup = 17.6, suv = 16, van = 16, promod = 16.7 }
local WHEEL_WORDS = { "wheel", "tire", "tyre", "%f[%a]rim", "hub", "rotor", "caliper", "spoke", "lugnut", "%f[%a]disc" }
local JUNK_WORDS = { "seat", "hitbox", "collision", "collider", "%f[%a]bounds", "humanoid", "torso", "%f[%a]head%f[%A]", "left arm", "right arm", "left leg", "right leg", "camera", "spawn" }

local function has(s, words)
	s = string.lower(s)
	for _, w in words do
		if string.find(s, w) then return true end
	end
	return false
end

local function chain(p, stop)
	local s = p.Name
	local a = p.Parent
	while a and a ~= stop and a.Parent ~= stop do
		s ..= " " .. a.Name
		a = a.Parent
	end
	return s
end

local function aabb(parts)
	local mn, mx = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in parts do
		local cf, h = p.CFrame, p.Size / 2
		for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
			local v = cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z))
			mn, mx = mn:Min(v), mx:Max(v)
		end end end
	end
	return mn, mx
end

local function partsOf(m)
	local out = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then table.insert(out, d) end
	end
	return out
end

function KB.make(name, cfg)
	local m = Scout.load(cfg[1])
	if not m then warn("[Kit] could not load", name) return nil end
	-- junk: invisible parts, characters, seats, collision boxes
	for _, d in m:GetDescendants() do
		if d:IsA("Humanoid") and d.Parent ~= m then d.Parent:Destroy() end
	end
	for _, p in partsOf(m) do
		if p.Parent and (p.Transparency >= 0.98 or has(chain(p, m), JUNK_WORDS) or (cfg.del and has(chain(p, m), cfg.del))) then p:Destroy() end
	end
	m.Parent = workspace
	m:PivotTo(CFrame.new(0, 600, 4000) * m:GetPivot().Rotation)
	-- wheels by name
	local wheels, body = {}, {}
	for _, p in partsOf(m) do
		if has(chain(p, m), WHEEL_WORDS) and not (cfg.keep and has(chain(p, m), cfg.keep)) then table.insert(wheels, p) else table.insert(body, p) end
	end
	local mn, mx = aabb(body)
	local size = mx - mn
	-- fallback: no named wheels -> low, round-ish parts near the four corners
	if #wheels < 4 then
		wheels, body = {}, {}
		for _, p in partsOf(m) do
			local c = p.Position
			local low = c.Y < mn.Y + size.Y * 0.35
			local sz = p.Size
			local roundish = (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) or (p:IsA("MeshPart") and math.abs(math.max(sz.X, sz.Z) - sz.Y) < sz.Y * 0.45 and sz.Y > size.Y * 0.18)
			if low and roundish then table.insert(wheels, p) else table.insert(body, p) end
		end
		mn, mx = aabb(body)
		size = mx - mn
	end
	if #wheels < 4 then warn("[Kit]", name, "no wheels found") end
	-- turn so the long side is X; front = +X (tail lights are red, at the back)
	local yaw = if size.Z > size.X then math.rad(90) else 0
	local center = (mn + mx) / 2
	m:PivotTo(CFrame.new(center) * CFrame.Angles(0, yaw, 0) * CFrame.new(-center) * m:GetPivot())
	mn, mx = aabb(body)
	center = (mn + mx) / 2
	local red, nr = 0, 0
	for _, p in body do
		local c = p.Color
		if c.R > 0.6 and c.G < 0.3 and c.B < 0.3 and p.Size.Magnitude < size.Magnitude * 0.25 then
			red += p.Position.X - center.X
			nr += 1
		end
	end
	local flip = not (nr > 0 and red > 0) -- (checked in a race: this way the cars face +X, the way they drive)
	if cfg.flip ~= nil then flip = cfg.flip end
	if flip then
		m:PivotTo(CFrame.new(center) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-center) * m:GetPivot())
	end
	-- scale to the body's length; check the wheels we found make sense for a car this long
	local wmn, wmx = aabb(wheels)
	mn, mx = aabb(body)
	local len0 = mx.X - mn.X
	local s = (KB.LEN[name] or 14) / len0
	m:ScaleTo(m:GetScale() * s)
	mn, mx = aabb(body)
	local L0 = mx.X - mn.X
	local wd
	if #wheels >= 4 then
		wmn, wmx = aabb(wheels)
		wd = wmx.Y - wmn.Y
	end
	local okWheels = wd ~= nil and wd > L0 * 0.11 and wd < L0 * 0.24
	if not okWheels then wd = L0 * 0.15 end
	local ground = if okWheels then wmn.Y else mn.Y
	if mn.Y - ground > wd * 0.5 then ground = mn.Y - wd * 0.2 end
	center = (mn + mx) / 2
	local base = Vector3.new(0, 600, 4000)
	m:PivotTo(CFrame.new(base - Vector3.new(center.X, ground, center.Z)) * m:GetPivot())
	if not okWheels then wheels = {} end
	-- wheel centers: split the wheel parts into front/rear by X
	local xs = {}
	local zAbs, dia, n = 0, 0, 0
	local fx, rx, nf, nrr = 0, 0, 0, 0
	for _, p in wheels do
		local lp = p.Position - base
		if lp.X > 0 then fx += lp.X nf += 1 else rx += lp.X nrr += 1 end
		zAbs = math.max(zAbs, math.abs(lp.Z))
	end
	-- each side's wheel group size -> real center
	local function groupCenter(pred)
		local g = {}
		for _, p in wheels do if pred(p.Position - base) then table.insert(g, p) end end
		if #g == 0 then return nil end
		local a, b = aabb(g)
		return (a + b) / 2 - base, b - a
	end
	local cFL, sFL = groupCenter(function(v) return v.X > 0 and v.Z > 0 end)
	local cRL, sRL = groupCenter(function(v) return v.X < 0 and v.Z > 0 end)
	-- put the ground exactly one wheel radius under the wheel centers (stray low parts can't fool it)
	if cFL and cRL then
		local cy = (cFL.Y + cRL.Y) / 2
		local shift = cy - wd / 2
		if math.abs(shift) > 0.02 then
			m:PivotTo(m:GetPivot() - Vector3.new(0, shift, 0))
			cFL -= Vector3.new(0, shift, 0)
			cRL -= Vector3.new(0, shift, 0)
		end
	end
	mn, mx = aabb(body)
	local L, Wd = mx.X - mn.X, mx.Z - mn.Z
	local xf = if cFL then cFL.X else L * 0.32
	local xr = if cRL then cRL.X else -L * 0.32
	local track = if cFL then cFL.Z else Wd / 2 - 0.6
	local wheelW = if sFL then math.min(sFL.Z, 1.4) else 1
	for _, p in wheels do p:Destroy() end
	-- anything left inside the wheel spots (unnamed old tires/rims) goes too
	for _, p in partsOf(m) do
		local lp = p.Position - base
		local big = math.max(p.Size.X, p.Size.Y, p.Size.Z)
		for _, ax in { xf, xr } do
			if math.abs(lp.X - ax) < wd * 0.55 and lp.Y < wd * 0.85 and math.abs(lp.Z) > track - 1.0 and big < wd * 1.3 then
				p:Destroy()
				break
			end
		end
	end
	-- measure the shape along the middle with raycasts
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { m }
	-- a body floating way above its wheels: drop it to a normal ride height
	local under = workspace:Raycast(base + Vector3.new((xf + xr) / 2, -5, 0), Vector3.new(0, 40, 0), rp)
	if under and under.Position.Y - base.Y > wd * 0.45 then
		local drop = under.Position.Y - base.Y - wd * 0.3
		m:PivotTo(m:GetPivot() - Vector3.new(0, drop, 0))
		mn, mx = aabb(body)
	end
	local prof = {}
	local x = mn.X - base.X + 0.1
	while x < mx.X - base.X do
		local best = -1
		for _, z in { -0.6, 0, 0.6 } do
			local r = workspace:Raycast(base + Vector3.new(x, 40, z), Vector3.new(0, -80, 0), rp)
			if r then best = math.max(best, r.Position.Y - base.Y) end
		end
		table.insert(prof, { x, best })
		x += 0.25
	end
	local halfL = L / 2
	local function median(a, b)
		local v = {}
		for _, q in prof do if q[1] >= a and q[1] <= b and q[2] > 0 then table.insert(v, q[2]) end end
		table.sort(v)
		return v[math.max(1, math.ceil(#v / 2))] or 1
	end
	local roof = 0
	for _, q in prof do roof = math.max(roof, q[2]) end
	local hood = median(halfL * 0.45, halfL * 0.8)
	local deck = median(-halfL * 0.85, -halfL * 0.6)
	local cowl, roofF, roofB = halfL * 0.2, 0, -halfL * 0.3
	for i = #prof, 1, -1 do
		if prof[i][2] > hood + (roof - hood) * 0.3 then cowl = prof[i][1] break end
	end
	for i = #prof, 1, -1 do
		if prof[i][2] > roof - 0.3 then roofF = prof[i][1] break end
	end
	for i = 1, #prof do
		if prof[i][2] > roof - 0.3 then roofB = prof[i][1] break end
	end
	local bottom = mn.Y - base.Y
	local rb = workspace:Raycast(base + Vector3.new(0, -5, 0), Vector3.new(0, 40, 0), rp)
	if rb then bottom = rb.Position.Y - base.Y end
	-- paint = the biggest color (by area) that isn't glass, black, grey trim or chrome-ish
	local area = {}
	for _, p in partsOf(m) do
		local glass = p.Transparency > 0.05 or p.Material == Enum.Material.Glass
		if glass then p:SetAttribute("Glass", true) continue end
		local c = p.Color
		local key = string.format("%d,%d,%d", c.R * 255 // 8, c.G * 255 // 8, c.B * 255 // 8)
		local sat = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B)
		local bright = (c.R + c.G + c.B) / 3
		local textured = p:IsA("MeshPart") and p.TextureID ~= ""
		if bright < (cfg.minBright or 0.28) and not textured then continue end
		local sz = p.Size
		local a = sz.X * sz.Y + sz.Y * sz.Z + sz.X * sz.Z
		area[key] = (area[key] or 0) + a * (if sat > 0.08 then 1.6 else 1) * (if textured then 3 else 1)
	end
	local bestKey, bestA = nil, 0
	for k, a in area do if a > bestA then bestKey, bestA = k, a end end
	local bestCol
	if cfg.paintNames then
		for _, p in partsOf(m) do
			if table.find(cfg.paintNames, p.Name) then bestCol = p.Color p:SetAttribute("Paint", true) end
		end
		bestKey = nil
	end
	for _, p in partsOf(m) do
		local c = p.Color
		if string.format("%d,%d,%d", c.R * 255 // 8, c.G * 255 // 8, c.B * 255 // 8) == bestKey then bestCol = c break end
	end
	for _, p in partsOf(m) do
		local c = p.Color
		local near = bestCol and math.abs(c.R - bestCol.R) + math.abs(c.G - bestCol.G) + math.abs(c.B - bestCol.B) < 0.1
		if near and not p:GetAttribute("Glass") then p:SetAttribute("Paint", true) end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
	end
	m:PivotTo(m:GetPivot() - base)
	m.Name = name
	m:SetAttribute("Len", L)
	m:SetAttribute("Wid", Wd)
	m:SetAttribute("XF", xf)
	m:SetAttribute("XR", xr)
	m:SetAttribute("Track", track)
	m:SetAttribute("WheelW", wheelW)
	m:SetAttribute("WheelD", wd)
	m:SetAttribute("Hood", hood)
	m:SetAttribute("Deck", deck)
	m:SetAttribute("Roof", roof)
	m:SetAttribute("Cowl", cowl)
	m:SetAttribute("RoofF", roofF)
	m:SetAttribute("RoofB", roofB)
	m:SetAttribute("Bottom", math.max(0.15, bottom))
	m:SetAttribute("Asset", cfg[1])
	m:SetAttribute("Parts", #partsOf(m))
	print(string.format("[Kit] %s: %d parts, L %.1f W %.1f axles %.1f/%.1f hood %.2f roof %.2f deck %.2f bottom %.2f flip %s", name, #partsOf(m), L, Wd, xf, xr, hood, roof, deck, bottom, tostring(flip)))
	return m
end

function KB.build(only)
	local RS = game:GetService("ReplicatedStorage")
	local f = RS:FindFirstChild("CarKits") or Instance.new("Folder")
	f.Name = "CarKits"
	f.Parent = RS
	for name, cfg in KB.KITS do
		if only and not table.find(only, name) then continue end
		local old = f:FindFirstChild(name)
		local ok, kit = pcall(KB.make, name, cfg)
		if ok and kit then
			if old then old.Parent = nil end
			kit.Parent = f
		else
			warn("[Kit] failed", name, kit)
		end
		task.wait()
	end
	print("Car kits built!")
end

return KB
