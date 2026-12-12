-- WrenchWorks Racing · client entry point. Game by Ezra Strickland.
local Controllers = script:WaitForChild("Controllers")
local UI = require(Controllers:WaitForChild("UI"))
local Race = require(Controllers:WaitForChild("Race"))
UI.init()
Race.init(UI)
