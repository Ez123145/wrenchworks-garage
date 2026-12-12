-- 3D showroom: your car in the garage bay (or on the dyno rollers) with a slow orbit camera.
-- Only you see this car; it updates the moment you preview a part or change paint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarModel = require(Shared:WaitForChild("CarModel"))
local Street = require(Shared:WaitForChild("Street"))

local Showroom = { active = true, angle = 0.6, shake = 0 }
local SPOT = Vector3.new(-110, 0.35, -76)
local model = nil
local lastKey = nil

local function sig(build)
	local parts = {}
	for k, v in build.parts or {} do table.insert(parts, k .. "=" .. v) end
	table.sort(parts)
	local p = build.paint or {}
	return build.car .. "|" .. table.concat(parts, ",") .. "|" .. tostring(p.c) .. tostring(p.finish) .. tostring(build.air)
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
	model:PivotTo(CFrame.new(SPOT) * CFrame.Angles(0, math.rad(-20), 0))
	model.Parent = workspace
end

function Showroom.setActive(on)
	Showroom.active = on
	local cam = workspace.CurrentCamera
	if on then
		cam.CameraType = Enum.CameraType.Scriptable
		if model then model.Parent = workspace end
	else
		cam.CameraType = Enum.CameraType.Custom
	end
end

function Showroom.rev()
	Showroom.shake = 1.2
end

function Showroom.init()
	RunService.RenderStepped:Connect(function(dt)
		if not Showroom.active then return end
		Showroom.angle += dt * 0.15
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local r = 22
		local center = SPOT + Vector3.new(0, 2.6, 0)
		-- swing back and forth across the open front of the garage (never behind the back wall)
		local a = math.pi / 2 + math.sin(Showroom.angle) * 1.15
		local pos = center + Vector3.new(math.cos(a) * r, 5.5, math.sin(a) * r)
		local want = CFrame.lookAt(pos, center)
		if Showroom.shake > 0 then
			Showroom.shake -= dt
			want *= CFrame.new(math.random() * 0.12 - 0.06, math.random() * 0.12 - 0.06, 0)
		end
		cam.CFrame = cam.CFrame:Lerp(want, math.clamp(dt * 4, 0, 1))
	end)
end

return Showroom
