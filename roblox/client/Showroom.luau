-- 3D garage: your car on the turntable, or strapped to the dyno with its rear wheels on the rollers.
-- Only you see this car. It updates the moment you preview a part or change paint or tuning.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarModel = require(Shared:WaitForChild("CarModel"))
local Street = require(Shared:WaitForChild("Street"))

local Showroom = { active = true, mode = "garage", turn = 0, pull = 0, red = 7000 }
-- these match the garage built by MapBuilder
local TURNTABLE = Vector3.new(-128, 0.45, -80)
local DYNO = Vector3.new(-86, 0.3, -80) -- roller line (rear axle goes here)
local model, lastKey = nil, nil
local wheelParts = {}

local function sig(build)
	local parts = {}
	for k, v in build.parts or {} do table.insert(parts, k .. "=" .. v) end
	table.sort(parts)
	local p = build.paint or {}
	return build.car .. "|" .. table.concat(parts, ",") .. "|" .. tostring(p.c) .. tostring(p.finish) .. tostring(build.air)
end

local function place()
	if not model then return end
	if Showroom.mode == "dyno" then
		local rx = model:GetAttribute("RearAxleX") or -4
		model:PivotTo(CFrame.new(DYNO.X - rx, DYNO.Y, DYNO.Z))
	else
		model:PivotTo(CFrame.new(TURNTABLE) * CFrame.Angles(0, Showroom.turn, 0))
	end
end

function Showroom.show(build)
	if not build then
		if model then model:Destroy() model = nil end
		lastKey = nil
		return
	end
	local key = sig(build)
	if key == lastKey and model and model.Parent then return end
	lastKey = key
	if model then model:Destroy() end
	model = CarModel.build(build, Street.D.CARS[build.car].body)
	model.Name = "MyShowroomCar"
	wheelParts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Axle") == "rear" then
			table.insert(wheelParts, { part = p, base = p.CFrame })
		end
	end
	place()
	model.Parent = workspace
end

function Showroom.setMode(mode)
	if Showroom.mode ~= mode then
		Showroom.mode = mode
		place()
	end
end

function Showroom.setActive(on)
	Showroom.active = on
	workspace.CurrentCamera.CameraType = if on then Enum.CameraType.Scriptable else Enum.CameraType.Custom
end

function Showroom.dynoPull(red)
	Showroom.pull = 3.2
	Showroom.red = red or 7000
end

local function spinRollers(angle)
	local strip = workspace:FindFirstChild("DragStrip")
	local bay = strip and strip:FindFirstChild("DynoBay")
	if not bay then return end
	for _, r in bay:GetChildren() do
		if r.Name == "Roller" then
			local base = r:GetAttribute("BaseCF")
			if not base then
				r:SetAttribute("BaseCF", r.CFrame)
				base = r.CFrame
			end
			r.CFrame = base * CFrame.Angles(-angle, 0, 0)
		end
	end
end

function Showroom.init()
	local spin = 0
	RunService.RenderStepped:Connect(function(dt)
		if not Showroom.active then return end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local want
		if Showroom.mode == "dyno" then
			-- frame the car on the right side of the screen (the dyno graph sits on the left)
			local focus = DYNO + Vector3.new(-7, 2.5, 0)
			want = CFrame.lookAt(focus + Vector3.new(1, 5, 21), focus)
			if Showroom.pull > 0 then
				Showroom.pull -= dt
				local k = math.clamp(1 - Showroom.pull / 3.2, 0, 1)
				spin += dt * (8 + 70 * k)
				want *= CFrame.new(math.random() * 0.1 - 0.05, math.random() * 0.1 - 0.05, 0)
				local rx = model and model:GetAttribute("RearAxleX")
				if model and rx then
					local origin = model:GetPivot()
					for _, w in wheelParts do
						-- spin each rear wheel part around its own axle (world Z through the axle center)
						local axleWorld = origin * CFrame.new(rx, w.base.Position.Y, w.base.Position.Z)
						local rel = (origin * w.base)
						w.part.CFrame = CFrame.new(axleWorld.Position) * CFrame.Angles(0, 0, -spin) * (CFrame.new(axleWorld.Position):Inverse() * rel)
					end
				end
				spinRollers(spin * 1.8)
				local smoke = model and model:FindFirstChild("TireSmoke", true)
				if smoke then smoke.Enabled = k > 0.5 end
				if Showroom.pull <= 0 then
					if smoke then smoke.Enabled = false end
					local origin = model and model:GetPivot()
					for _, w in wheelParts do w.part.CFrame = origin * w.base end
				end
			end
		else
			Showroom.turn += dt * 0.25
			if model then model:PivotTo(CFrame.new(TURNTABLE) * CFrame.Angles(0, Showroom.turn, 0)) end
			-- frame the car in the gap between the parts list (left) and the stats (right)
			local focus = TURNTABLE + Vector3.new(-6.5, 2.2, 0)
			want = CFrame.lookAt(focus + Vector3.new(0, 6, 24), focus)
		end
		cam.CFrame = cam.CFrame:Lerp(want, math.clamp(dt * 4, 0, 1))
	end)
end

return Showroom
