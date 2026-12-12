-- WrenchWorks Racing · Config (prices and tunable numbers). Game by Ezra Strickland.
local Config = {}

Config.QUARTER_M = 402.336          -- quarter mile in meters
Config.STUDS_PER_M = 3.57           -- 1 stud = 0.28 m
Config.START_X = 0                  -- start line (studs)
Config.LANE_Z = { -8, 8 }           -- lane 1, lane 2
Config.TRACK_Y = 0.2                -- top of the drag strip
Config.START_CASH = 500

Config.BASE_CAR = {
	hp = 200, mass = 1300, grip = 1.0, redline = 7000, peakTqRpm = 4500,
	gears = { 3.4, 2.25, 1.65, 1.3, 1.05 }, final = 3.55, tire = 0.32,
	cdA = 0.7, shiftTime = 0.35, launchRpm = 3600,
}

Config.UPGRADES = {
	{ id = "engine", name = "Engine Tune", icon = "🔧", max = 5, price = { 400, 900, 1800, 3200, 5500 }, hp = 0.10, desc = "+10% power each level" },
	{ id = "turbo", name = "Turbo", icon = "🌀", max = 5, price = { 1200, 2500, 4500, 7500, 12000 }, hp = 0.22, desc = "+22% power each level" },
	{ id = "tires", name = "Drag Radials", icon = "🛞", max = 5, price = { 300, 700, 1400, 2600, 4500 }, grip = 0.16, desc = "More grip, less wheelspin" },
	{ id = "weight", name = "Weight Cut", icon = "🪶", max = 5, price = { 250, 600, 1200, 2200, 3800 }, mass = -40, desc = "-40 kg each level" },
	{ id = "nitrous", name = "Nitrous", icon = "💨", max = 3, price = { 1500, 3200, 6500 }, nos = 1, desc = "Press N for a big boost" },
	{ id = "shifter", name = "Quick Shifter", icon = "⚙️", max = 4, price = { 800, 1800, 3500, 6000 }, shift = -0.06, redline = 250, desc = "Faster shifts, higher redline" },
}
Config.UPGRADE_BY_ID = {}
for _, u in Config.UPGRADES do
	Config.UPGRADE_BY_ID[u.id] = u
end

Config.COLORS = { "#d81e2c", "#111111", "#f2f2f2", "#1f6feb", "#f5a623", "#2ecc71", "#9b59b6", "#ff6fb5", "#00c2c7", "#ffd400" }

Config.AI_NAMES = { "Jax", "Rosa", "Tre", "Mia", "Cole", "Zane", "Luz", "Dex", "Ivy", "Kip", "Remy", "Nash", "Bree", "Ozzy", "Fern", "Gus" }

Config.REWARD_WIN = 200
Config.REWARD_PER_LEVEL = 25      -- per upgrade level the other car has
Config.REWARD_LOSS = 40
Config.PVP_MULT = 1.5

return Config
