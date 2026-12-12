-- Test gallery: every body style stock, loaded with race parts, and lifted. Used to check models in Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gallery = {}

function Gallery.build()
	local CarModel = require(Shared.CarModel:Clone())
	local old = workspace:FindFirstChild("Gallery")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Gallery"
	local bodies = { "hatch", "coupe", "sedan", "muscle", "gasser", "gt", "roadster", "wagon", "kei", "pickup", "suv", "van", "promod" }
	local race = { power = "twin", hood = "blower", wing = "gt", tires = "drag", wsize = "p2", flares = "wide", skirts = "skirt", front = "splitter", rear = "diffuser",
		wbar = "wheelie", chute = "chute", glow = "rgb", exhaust = "straight", cage = "cage", seats = "bucket", nos = "n100", lights = "led", halo = "halo", brakes = "bbk", pins = "pins", tint = "dark" }
	local lifted = { susp = "lift8", tires = "mt", wsize = "p4", front = "bullbar", rack = "both", skirts = "steps", flares = "flares", exhaust = "dual", wheels = "beadlock" }
	local colors = { "#e23b3b", "#ff8a2b", "#ffd02b", "#18b46b", "#2bd9ff", "#2f6fd6", "#7b4dff", "#ff3fa4", "#f3f3f3", "#111111", "#9be15d", "#ff8a2b", "#e23b3b" }
	for i, body in bodies do
		local x = -260 + (i - 1) * 20
		for row, parts in { {}, race, lifted } do
			local m = CarModel.build({ car = body, parts = parts, paint = { c = colors[i], finish = if row == 2 then "metal" else "gloss" } }, body, body .. "_" .. row)
			m:PivotTo(CFrame.new(x, 0, -40 + row * 18))
			m.Parent = f
		end
	end
	f.Parent = workspace
	print("[Gallery] built")
end

return Gallery
