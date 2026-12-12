-- Remotes: created here on the server, from one list. Every handler is rate limited and wrapped in pcall.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = {}
local NAMES = { "Profile", "Toast", "Pick", "BuyPart", "Paint", "Tune", "BuyCar", "SwitchCar", "RequestRace", "RaceEvent", "Gas", "Burn", "Deep", "SetKeys", "ResultAction", "Launch", "Shift", "Nitrous", "QueueStatus", "Peek", "PeekResult", "Code", "SetTitle", "Event", "Show", "SpeedBuild" }
local remotes = {}
local last = {}

function Net.init()
	local folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in NAMES do
		local r = folder:FindFirstChild(n) or Instance.new("RemoteEvent")
		r.Name = n
		r.Parent = folder
		remotes[n] = r
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

function Net.fire(player, name, ...)
	remotes[name]:FireClient(player, ...)
end

function Net.fireAll(name, ...)
	remotes[name]:FireAllClients(...)
end

function Net.on(name, handler, minGap)
	minGap = minGap or 0.08
	remotes[name].OnServerEvent:Connect(function(player, ...)
		local t = os.clock()
		last[player] = last[player] or {}
		if last[player][name] and t - last[player][name] < minGap then
			return
		end
		last[player][name] = t
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn("[Net]", name, err)
		end
	end)
end

return Net
