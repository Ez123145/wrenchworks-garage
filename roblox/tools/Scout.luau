-- Studio-only helper: loads free Creator Store models by id into a labeled grid so they can be compared.
-- Every script inside is deleted. Usage (command bar, Edit mode): require(game.ServerStorage.WWTools.Scout:Clone()).run({ {"muscle", {id, id, ...}}, ... })
local Scout = {}

local KEEP = { BasePart = true, Decal = true, Texture = true, SurfaceAppearance = true, SpecialMesh = true, Model = true, Folder = true, WeldConstraint = true, Weld = true, Attachment = true }

function Scout.clean(root)
	for _, d in root:GetDescendants() do
		local keep = false
		for cls in KEEP do
			if d:IsA(cls) then keep = true break end
		end
		if not keep then pcall(function() d:Destroy() end) end
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored = true end
	end
end

function Scout.load(id)
	local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
	if not ok or not objs or not objs[1] then return nil end
	local m = Instance.new("Model")
	m.Name = tostring(id)
	for _, o in objs do o.Parent = m end
	Scout.clean(m)
	local n = 0
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	if n == 0 then m:Destroy() return nil end
	return m, n
end

function Scout.run(groups, x0, z0)
	local f = workspace:FindFirstChild("Scout") or Instance.new("Folder")
	f.Name = "Scout"
	f.Parent = workspace
	f:ClearAllChildren()
	x0, z0 = x0 or -400, z0 or 200
	for gi, g in groups do
		for i, id in g[2] do
			local m, n = Scout.load(id)
			if m then
				local cf, size = m:GetBoundingBox()
				local big = math.max(size.X, size.Y, size.Z)
				if big > 0 then pcall(function() m:ScaleTo(m:GetScale() * 14 / big) end) end
				cf, size = m:GetBoundingBox()
				local pos = Vector3.new(x0 + (i - 1) * 22, size.Y / 2 + 0.2, z0 + (gi - 1) * 26)
				m:PivotTo(m:GetPivot() + (pos - cf.Position))
				m.Parent = f
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(160, 40)
				bb.StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 3, 0)
				bb.AlwaysOnTop = true
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundTransparency = 0.3
				t.TextScaled = true
				t.Font = Enum.Font.GothamBold
				t.Text = g[1] .. " " .. i .. "\n" .. id .. " (" .. n .. ")"
				t.Parent = bb
				bb.Adornee = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
				bb.Parent = m
			end
			task.wait()
		end
	end
	print("Scout done")
end

return Scout
