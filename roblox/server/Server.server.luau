-- WrenchWorks Street Tuners (Roblox) · server entry point. Game by Ezra Strickland.
local Systems = script:WaitForChild("Systems")
local ORDER = { "Net", "Profile", "Opponents", "Career", "Garage", "Dealer", "Race", "Events", "Show" }

local loaded = {}
for _, name in ORDER do
	loaded[name] = require(Systems:WaitForChild(name))
end
for _, name in ORDER do
	if typeof(loaded[name].init) == "function" then loaded[name].init() end
end
for _, name in ORDER do
	if typeof(loaded[name].start) == "function" then task.spawn(loaded[name].start) end
end
print("[Street Tuners] server ready")
