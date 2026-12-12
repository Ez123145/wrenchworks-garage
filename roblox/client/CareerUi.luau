-- The Street Tuners career screens: Race menu (crews, The List, street races, tournaments, test runs, daily),
-- Street Legends card, weekly Events and seasons, Car shows, Trophies, Online and the Settings extras (codes, titles).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Street = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Street"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent.Ui)
local UserInputService = game:GetService("UserInputService")
local D = Street.D
local C = Ui.C
local make, panel, label, button = Ui.make, Ui.panel, Ui.label, Ui.button
local DARK = Color3.fromRGB(20, 20, 20)

local CareerUi = { peeks = {}, asked = {}, dist = "quarter", tree = "sport", evInfo = nil, shows = nil }
local App
local DIST_NAME = { eighth = "⅛ mile", quarter = "¼ mile", half = "½ mile" }

local function hex(h) return Color3.fromHex(h) end

local function rerender(screen)
	if App.screen == screen and not App.racing then App.render() end
end

local function race(req)
	Remotes.RequestRace:FireServer(req)
end

local function peek(kind, a, b)
	local key = kind .. ":" .. tostring(a) .. ":" .. tostring(b)
	local p = CareerUi.peeks[key]
	if p == nil and not CareerUi.asked[key] then
		CareerUi.asked[key] = true
		Remotes.Peek:FireServer({ key = key, kind = kind, c = a, r = b, p = a })
	end
	return p
end

local function peekText(i)
	if not i then return "<font color='#96a0ac'>Looking at their car...</font>" end
	return string.format("%s · Class %s · about %.2fs · <font color='#7dff9b'>Win %s</font>", i.car, i.cls or "", i.et or 0, Ui.money(i.cash or 0))
end

-- a popup on top of everything
function CareerUi.popup(title, bodyText, buttons)
	local root = Ui.root
	local shade = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = root })
	local box = panel({ Size = UDim2.fromOffset(560, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 41, BackgroundColor3 = C.panel2, Parent = shade })
	Ui.pad(18).Parent = box
	Ui.list(10).Parent = box
	label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 42, Parent = box })
	label({ Text = bodyText, TextSize = 15, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 42, Parent = box })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 2, ZIndex = 42, Parent = box }, { Ui.list(8, true) })
	local function close() shade:Destroy() end
	for _, b in buttons or { { "OK" } } do
		button({ Text = b[1], Size = UDim2.fromOffset(160, 46), BackgroundColor3 = b[3] or C.accent, TextColor3 = if b[3] then C.text else DARK, ZIndex = 43, Parent = row }, function()
			close()
			if b[2] then b[2]() end
		end)
	end
	return box
end

local function section(list, order, text, size)
	return label({ Text = text, Font = Enum.Font.GothamBlack, TextSize = size or 20, Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = list })
end

local function card(list, order, h, stroke)
	local c = panel({ Size = UDim2.new(1, -12, 0, h or 0), AutomaticSize = if h then Enum.AutomaticSize.None else Enum.AutomaticSize.Y, LayoutOrder = order, Parent = list })
	if stroke then make("UIStroke", { Color = stroke, Thickness = 2, Parent = c }) end
	return c
end

local function chip(parent, text, on, onClick, w)
	return button({ Text = text, Size = UDim2.fromOffset(w or 96, 32), TextSize = 13, BackgroundColor3 = if on then C.accent else C.panel2, TextColor3 = if on then DARK else C.text, Parent = parent }, onClick)
end

local function crewVisible(d, ci)
	return ci < 5 or d.surprise or (d.crews[5] or 0) >= #D.CREWS[5].racers
end
local function crewUnlocked(d, ci)
	return ci == 0 or (d.crews[ci] or 0) >= #D.CREWS[ci].racers
end

---------------------------------------------------------------- race menu
function CareerUi.race(page)
	local d = App.profile
	local lvl = App.level()
	local list = Ui.scroll({ Size = UDim2.fromOffset(650, 640), Parent = page })
	Ui.list(10).Parent = list
	local o = 0
	local function n() o += 1 return o end

	-- next crew race
	local nci
	for ci = 0, 9 do
		if crewUnlocked(d, ci) and (d.crews[ci + 1] or 0) < #D.CREWS[ci + 1].racers and crewVisible(d, ci) then nci = ci break end
	end
	if nci then
		local Cr = D.CREWS[nci + 1]
		local ri = d.crews[nci + 1]
		local c = card(list, n(), 92, hex(Cr.col))
		label({ Text = "<font color='" .. Cr.col .. "'>NEXT RACE · " .. Cr.name:upper() .. " · " .. (ri + 1) .. " of " .. #Cr.racers .. "</font>", TextSize = 14, Size = UDim2.new(1, -200, 0, 20), Position = UDim2.fromOffset(14, 10), Parent = c })
		label({ Text = "👊 " .. Cr.racers[ri + 1], Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, -200, 0, 28), Position = UDim2.fromOffset(14, 32), Parent = c })
		label({ Text = peekText(peek("crew", nci, ri)), TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -200, 0, 20), Position = UDim2.fromOffset(14, 62), Parent = c })
		button({ Text = "RACE ▶", Size = UDim2.fromOffset(160, 56), Position = UDim2.new(1, -176, 0.5, -28), BackgroundColor3 = C.accent, TextColor3 = DARK, TextSize = 20, Parent = c }, function()
			race({ mode = "crew", c = nci, r = ri })
		end)
	end

	-- distance / tree for quick, tournament and test runs
	local opt = card(list, n(), 50)
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 9), Parent = opt }, { Ui.list(6, true) })
	row.UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	label({ Text = "Quick races:", TextSize = 14, Size = UDim2.fromOffset(92, 32), Parent = row })
	for _, k in { "eighth", "quarter", "half" } do
		chip(row, DIST_NAME[k], CareerUi.dist == k, function() CareerUi.dist = k App.render() end, 78)
	end
	label({ Text = "  Tree:", TextSize = 14, Size = UDim2.fromOffset(50, 32), Parent = row })
	chip(row, "Sportsman", CareerUi.tree == "sport", function() CareerUi.tree = "sport" App.render() end, 96)
	chip(row, "Pro", CareerUi.tree == "pro", function() CareerUi.tree = "pro" App.render() end, 60)

	local function big(title, sub, btnText, color, onClick, locked)
		local c = card(list, n(), 86)
		label({ Text = title, Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(14, 10), Parent = c })
		label({ Text = sub, TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -200, 0, 40), Position = UDim2.fromOffset(14, 38), Parent = c })
		return button({ Text = btnText, Size = UDim2.fromOffset(160, 50), Position = UDim2.new(1, -176, 0.5, -25), BackgroundColor3 = if locked then C.panel2 else color,
			TextColor3 = if locked or color == C.purple or color == C.blue then C.text else DARK, TextSize = 17, Parent = c }, function()
			if not locked then onClick() end
		end)
	end
	big("⚡ HEADS-UP RACE", "A random racer with a car close to yours. Win " .. Ui.money(150 + lvl * 50) .. ". At Rep 2+, there's a 50% chance a ⚡ Street Legend is waiting at the line.", "RACE", C.accent, function()
		race({ mode = "quick", dist = CareerUi.dist, tree = CareerUi.tree })
	end)
	App.pvpBtn = big("👥 RACE A PLAYER", "Race someone in this server. Pays 1.5× cash. Both of you tap FIND to match up.", if App.waiting then "⏳ CANCEL" else "FIND", C.purple, function()
		race(if App.waiting then "cancel" else "pvp")
	end)
	-- street races
	local st = card(list, n(), 120)
	label({ Text = "🌃 STREET RACES <font color='#96a0ac' size='13'>· ⅛ mile · pays 1.3×</font>", Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(14, 10), Parent = st })
	local sr = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -28, 0, 72), Position = UDim2.fromOffset(14, 40), Parent = st }, { Ui.list(10, true) })
	for _, m in { { "noprep", "🧴 NO-PREP", "Dirty, slick asphalt. Too much power at the hit just spins." }, { "night", "🔦 MIDNIGHT", "No tree. Go the instant the flashlight flashes." } } do
		local b = button({ Text = "", Size = UDim2.fromOffset(300, 72), BackgroundColor3 = C.panel2, Parent = sr }, function() race({ mode = "street", m = m[1] }) end)
		label({ Text = "<b>" .. m[2] .. "</b>\n<font color='#96a0ac' size='12'>" .. m[3] .. "</font>", TextSize = 16, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), Parent = b })
	end
	big("🏆 TOURNAMENT", "3 rounds in a row against tougher racers. Win the final for " .. Ui.money(1200 + lvl * 250) .. " + 250 rep." .. (if lvl < 2 then " 🔒 Rep level 2." else ""), "ENTER", C.gold, function()
		race({ mode = "tour", round = 0, dist = CareerUi.dist, tree = CareerUi.tree })
	end, lvl < 2)
	local dt = peek("daily", 0, 0)
	big("📅 DAILY CHALLENGE", if dt then (if dt.done then "✅ Done for today. New one tomorrow!" else string.format("Run the ¼ mile under %.2fs in a test run. Reward: $600 + 100 rep.", dt.target)) else "Loading...", "GO", C.green, function()
		race({ mode = "daily" })
	end, dt and dt.done)
	big("⏱ TEST RUN", "Just you and the clock. Practice launches and shifts. +10 rep.", "RUN", C.blue, function()
		race({ mode = "test", dist = CareerUi.dist, tree = CareerUi.tree })
	end)

	-- The List
	if lvl >= 2 then
		local pos = d.ladder
		local nextPos = math.min(10, pos - 1)
		local c = card(list, n(), nil, C.gold)
		Ui.pad(12).Parent = c
		Ui.list(8).Parent = c
		label({ Text = "<font color='#ffd02b'>📋 THE LIST · Top 10 street racers</font>   <font size='14'>" .. (if pos > 10 then "You are unranked" else "You are #" .. pos) .. "</font>", Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, 0, 0, 26), Parent = c })
		label({ Text = "Heads-up, ⅛ mile, Pro tree. Call out the racer one spot above you. Beat them and you take their spot.", TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, Parent = c })
		local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c })
		make("UIGridLayout", { CellSize = UDim2.fromOffset(118, 74), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
		for p = 10, 1, -1 do
			local L = D.LADDER[10 - p + 1]
			local mine, can, beaten = p == pos, p == nextPos and pos > 1, p > pos
			local b = button({ Text = "", LayoutOrder = 11 - p, BackgroundColor3 = if mine then Color3.fromRGB(58, 47, 16) elseif can then Color3.fromRGB(60, 52, 20) else C.panel2, Parent = g }, function()
				if can or beaten then race({ mode = "ladder", p = p }) end
			end)
			if can then make("UIStroke", { Color = C.gold, Thickness = 2, Parent = b }) end
			label({ Text = (if beaten then "✅ " else "") .. "<b>#" .. p .. " " .. (if mine then "YOU" else L.n) .. "</b>\n<font size='11' color='#96a0ac'>" .. (if mine then "" else D.CARS[L.car].name .. "\n") .. "</font>"
				.. (if mine then "" elseif can then "<font size='12' color='#ffd02b'>CALL OUT ▶</font>" elseif beaten then "<font size='11' color='#96a0ac'>rematch</font>" else "<font size='11' color='#7dff9b'>" .. Ui.money(L.cash) .. "</font>"),
				TextSize = 13, Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Parent = b })
		end
		if pos > 1 then
			label({ Text = "Next callout: " .. peekText(peek("ladder", nextPos, 0)), TextSize = 13, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, Parent = c })
		end
	else
		local c = card(list, n(), 56)
		label({ Text = "🔒 <b>The List</b> and <b>tournaments</b> unlock at <b>Rep level 2</b>. Win a few crew races first!", TextSize = 14, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = c })
	end

	-- crews
	section(list, n(), "🛡 CREW BATTLES")
	for ci = 0, 9 do
		if not crewVisible(d, ci) then
			if ci == 5 then
				local c = card(list, n(), 50)
				label({ Text = "❓ Beat the Neon Syndicate boss to find out what's next...", TextSize = 14, TextColor3 = C.muted, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = c })
			end
			break
		end
		local Cr = D.CREWS[ci + 1]
		local unlocked = crewUnlocked(d, ci)
		local beaten = d.crews[ci + 1] or 0
		local c = card(list, n(), nil, if unlocked then hex(Cr.col) else nil)
		c.BackgroundTransparency = if unlocked then 0.06 else 0.4
		Ui.pad(10).Parent = c
		Ui.list(6).Parent = c
		label({ Text = "<font color='" .. Cr.col .. "'>" .. (if beaten >= #Cr.racers then "👑 " elseif unlocked then "" else "🔒 ") .. Cr.name .. "</font>  <font size='13' color='#96a0ac'>" .. beaten .. " / " .. #Cr.racers .. " beaten · " .. DIST_NAME[Cr.dist] .. " · " .. (if Cr.tree == "pro" then "Pro" else "Sportsman") .. " tree</font>",
			Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Parent = c })
		if unlocked then
			local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c })
			make("UIGridLayout", { CellSize = UDim2.fromOffset(120, 40), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
			for ri, name in Cr.racers do
				local stt = if ri - 1 < beaten then "done" elseif ri - 1 == beaten then "next" else "lock"
				local b = button({ Text = (if stt == "done" then "✅ " elseif stt == "lock" then "🔒 " else "▶ ") .. name, TextSize = 11, TextWrapped = true, LayoutOrder = ri,
					BackgroundColor3 = if stt == "next" then hex(Cr.col) else C.panel2, TextColor3 = if stt == "lock" then C.muted elseif stt == "next" then DARK else C.text, Parent = g }, function()
					if stt ~= "lock" then race({ mode = "crew", c = ci, r = ri - 1 }) end
				end)
				Ui.pad(4).Parent = b
			end
			if beaten < #Cr.racers then
				label({ Text = "Next: " .. peekText(peek("crew", ci, beaten)) .. "   <font color='#96a0ac'>(tap a ✅ racer for a rematch, less pay)</font>", TextSize = 12, Font = Enum.Font.Gotham, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c })
			end
		end
	end

	-- Street Legends card
	CareerUi.legendsCard(list, n())

	-- timeslips
	if #d.slips > 0 then
		local c = card(list, n())
		Ui.pad(12).Parent = c
		Ui.list(4).Parent = c
		label({ Text = "🧾 Your last timeslips", Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Parent = c })
		for i = #d.slips, math.max(1, #d.slips - 5), -1 do
			local s = d.slips[i]
			label({ Text = string.format("<font face='RobotoMono'>%-14s %-7s RT %s  60ft %s  ET <b>%s</b>  %s mph  %s</font>", (D.CARS[s.car] and D.CARS[s.car].name or s.car):sub(1, 14), DIST_NAME[s.d] or "",
				if s.red then "RED " elseif s.rt then string.format("%.3f", s.rt) else "--", if s.t60 then string.format("%.3f", s.t60) else "--", if s.et then string.format("%.3f", s.et) else "--", tostring(s.mph or "--"), s.res or ""),
				TextSize = 13, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = #d.slips - i + 1, Parent = c })
		end
	end
	local tip = card(list, n(), 60)
	label({ Text = "<b>How to race:</b> hold <b>GAS</b> (W) to rev into the green zone, <b>LAUNCH</b> (Space) on green, <b>SHIFT</b> (Space) in the green shift zone. <b>N</b> = nitrous.", TextSize = 13, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), Parent = tip })
end

---------------------------------------------------------------- Street Legends
function CareerUi.legendsCard(list, order)
	local d = App.profile
	local c = card(list, order, nil, C.gold)
	Ui.pad(12).Parent = c
	Ui.list(8).Parent = c
	local beaten = 0
	for _, L in D.LEGENDS do if d.legends[L.id] then beaten += 1 end end
	label({ Text = "📼 STREET LEGENDS  <font size='14' color='#96a0ac'>" .. beaten .. " / " .. #D.LEGENDS .. " beaten" .. (if d.legParts.og then " · ☠️ OG Instincts active" else "") .. "</font>", Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, 0, 0, 26), Parent = c })
	label({ Text = "Real street racing legends (parody names) show up in Heads-up races at Rep 2+. Beat one to win their ⭐ part, title and paint. Tap one you've met to read their 📼 Legend File or race again.", TextSize = 12, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, Parent = c })
	local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(150, 62), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
	for i, k in D.RAR_ORDER do
		for _, L in D.LEGENDS do
			if L.rar ~= k then continue end
			local R = D.RAR[L.rar]
			local f = d.legFound[L.id]
			local known = f ~= nil
			local b = button({ Text = "", LayoutOrder = i * 100, BackgroundColor3 = if d.legends[L.id] then Color3.fromRGB(40, 60, 40) else C.panel2, Parent = g }, function()
				if not known then
					CareerUi.popup(R.i .. " ??? · " .. R.n, "You haven't met this Street Legend yet. Keep running Heads-up races...")
					return
				end
				CareerUi.popup(R.i .. " " .. L.name .. "  ·  " .. R.n, "<b>" .. (L.nick or "") .. "</b>\n" .. (L.ride or "") .. "\n\n" .. (L.story or L.line or "") .. "\n\n<font color='#ffd02b'>⭐ Part: " .. (if L.part then L.part.name else "-") .. "</font>  ·  ¼ mile " .. string.format("%.2f", L.et) .. "s"
					.. "\n" .. (if d.legends[L.id] then "✅ Beaten" elseif f == "lost" then "❌ They beat you. Rematch anytime." else "👀 Met"),
					{ { "RACE ▶", function() race({ mode = "legend", id = L.id }) end }, { "Close", nil, C.panel } })
			end)
			make("UIStroke", { Color = hex(R.c), Thickness = 1.5, Parent = b })
			label({ Text = "<font color='" .. R.c .. "'>" .. R.i .. " " .. R.n .. "</font>\n<b>" .. (if known then L.name else "???") .. "</b>\n<font size='11' color='#96a0ac'>" .. (if d.legends[L.id] then "✅ beaten" elseif f == "lost" then "❌ lost" elseif known then "👀 met" else "not met") .. "</font>",
				TextSize = 12, Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), Parent = b })
		end
	end
end

---------------------------------------------------------------- events & seasons
function CareerUi.events(page)
	local e = CareerUi.evInfo
	if not e then
		Remotes.Event:FireServer("info")
		label({ Text = "Loading this week's event...", Size = UDim2.fromOffset(400, 40), Parent = page })
		return
	end
	local list = Ui.scroll({ Size = UDim2.fromOffset(650, 640), Parent = page })
	Ui.list(10).Parent = list
	local ev = e.ev
	local c = card(list, 1, nil, hex(ev.paint))
	Ui.pad(14).Parent = c
	Ui.list(8).Parent = c
	label({ Text = ev.icon .. " " .. ev.name:upper() .. "  <font size='14' color='#96a0ac'>this week · " .. e.daysLeft .. " day" .. (if e.daysLeft == 1 then "" else "s") .. " left</font>", Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, 0, 0, 30), Parent = c })
	label({ Text = "<b>Rule:</b> " .. ev.rule .. "  ·  " .. DIST_NAME[ev.dist] .. " · " .. (if ev.tree == "pro" then "Pro" else "Sportsman") .. " tree", TextSize = 15, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c })
	label({ Text = if e.ok == true then "<font color='#7dff9b'>✅ Your car is legal for this event.</font>" else "<font color='#ff8a8a'>🚫 " .. tostring(e.ok) .. "</font>", TextSize = 14, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 70), LayoutOrder = 3, Parent = c }, { Ui.list(8, true) })
	for i = 0, 2 do
		local done = e.done[i + 1]
		button({ Text = (if done then "✅ " else "") .. "RACE " .. (i + 1) .. "\n<font size='12'>" .. Ui.money(D.EV_PAY[i + 1][1]) .. " · " .. D.EV_PAY[i + 1][2] .. " pts</font>", Size = UDim2.fromOffset(190, 66),
			BackgroundColor3 = if done then C.panel2 elseif e.ok == true then C.accent else C.panel2, TextColor3 = if done or e.ok ~= true then C.text else DARK, TextSize = 17, Parent = row }, function()
			race({ mode = "event", i = i })
		end)
	end
	label({ Text = "Win all 3 for <b>$500</b>, the title <b>\"" .. ev.name .. " Champ\"</b> and an exclusive paint." .. (if e.champ then "  <font color='#7dff9b'>🏆 You did it this week!</font>" else "") .. (if e.best then string.format("\nYour best event time: %.3fs", e.best) else ""),
		TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = c })

	-- rival
	local r = e.rival
	local rc = card(list, 2, nil, C.red)
	Ui.pad(14).Parent = rc
	Ui.list(8).Parent = rc
	label({ Text = "😤 SEASON RIVAL: " .. r.name:upper() .. "  <font size='13' color='#96a0ac'>" .. r.crew .. "</font>", Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, 0, 0, 26), Parent = rc })
	local stageTxt = if r.stage >= 3 then "👑 You beat your rival this season!" elseif r.ready then "📞 \"" .. r.line .. "\"" else "Win more races and they'll call you out. (" .. r.wins .. " season wins)"
	label({ Text = "Showdown " .. math.min(3, r.stage + 1) .. " of 3 · " .. stageTxt, TextSize = 14, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = rc })
	if r.ready and r.stage < 3 then
		button({ Text = "RACE " .. r.name:upper() .. " ▶", Size = UDim2.fromOffset(260, 48), BackgroundColor3 = C.red, TextSize = 17, LayoutOrder = 2, Parent = rc }, function() race({ mode = "rival" }) end)
	end

	-- season points and tiers
	local sc = card(list, 3, nil, hex(e.seasonPaint))
	Ui.pad(14).Parent = sc
	Ui.list(8).Parent = sc
	label({ Text = "⭐ SEASON " .. e.season .. " · week " .. e.week .. " of 5  <font size='15' color='#ffd02b'>" .. e.pts .. " points</font>", Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, 0, 0, 26), Parent = sc })
	label({ Text = "Earn points from race wins (+10, crews and The List +20), events, your rival and car shows.", TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, Parent = sc })
	for i, t in D.TIERS do
		local got = table.find(e.claimed, i) ~= nil
		local can = e.pts >= t.pts and not got
		local tr = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1 + i, Parent = sc })
		label({ Text = t.pts .. " pts · <b>" .. t.txt .. "</b>", TextSize = 15, Size = UDim2.new(1, -170, 1, 0), Parent = tr })
		button({ Text = if got then "✅ CLAIMED" elseif can then "CLAIM" else "🔒", Size = UDim2.fromOffset(150, 36), Position = UDim2.new(1, -150, 0, 2), BackgroundColor3 = if can then C.green else C.panel2, TextSize = 14, Parent = tr }, function()
			if can then Remotes.Event:FireServer("claim", i) end
		end)
	end
end

---------------------------------------------------------------- car shows
function CareerUi.show(page)
	local s = CareerUi.shows
	if not s then
		Remotes.Show:FireServer("list")
		label({ Text = "Loading today's car shows...", Size = UDim2.fromOffset(400, 40), Parent = page })
		return
	end
	local list = Ui.scroll({ Size = UDim2.fromOffset(650, 640), Parent = page })
	Ui.list(10).Parent = list
	local head = card(list, 1)
	Ui.pad(14).Parent = head
	Ui.list(8).Parent = head
	label({ Text = "Car shows 🏆", Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, 0, 0, 28), Parent = head })
	label({ Text = "Five judges fill in a 100-point score sheet: 🎨 Exterior · 📏 Wheels & stance · 🔧 Engine bay · 🔊 Interior & lights · 🔥 Overall. Then the crowd votes. Each show has a theme, so build for it. The same build twice in a row scores less.",
		TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = head })
	local dirt = s.dirt or 0
	label({ Text = "🧽 Your car is <b>" .. (if dirt < 0.08 then "spotless ✨" elseif dirt < 0.3 then "a little dusty" elseif dirt < 0.6 then "dirty" else "filthy") .. "</b>. Racing gets it dirty.", TextSize = 14, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 2, Parent = head })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3, Parent = head }, { Ui.list(6, true) })
	CareerUi.detail = CareerUi.detail or "none"
	for _, x in { { "none", "As is (free)" }, { "wash", "Wash & wax $150" }, { "full", "Full detail $450" } } do
		chip(row, x[2], CareerUi.detail == x[1], function() CareerUi.detail = x[1] App.render() end, 170)
	end
	for i, sh in s.shows do
		local c = card(list, 1 + i, 150)
		label({ Text = sh.name, Font = Enum.Font.GothamBlack, TextSize = 19, Size = UDim2.new(1, -200, 0, 26), Position = UDim2.fromOffset(14, 10), Parent = c })
		local best = ""
		if sh.cars then
			local names = {}
			for _, k in sh.cars do table.insert(names, D.CARS[k].name) end
			best = " <b>Best for: " .. table.concat(names, ", ") .. ".</b>"
		end
		label({ Text = sh.desc .. best, TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, -200, 0, 70), Position = UDim2.fromOffset(14, 38), Parent = c })
		label({ Text = "🥇 " .. Ui.money(sh.prize[1]) .. "  🥈 " .. Ui.money(sh.prize[2]) .. "  🥉 " .. Ui.money(sh.prize[3]), TextSize = 14, Size = UDim2.new(1, -200, 0, 20), Position = UDim2.fromOffset(14, 116), Parent = c })
		button({ Text = "ENTER", Size = UDim2.fromOffset(160, 56), Position = UDim2.new(1, -176, 0.5, -28), BackgroundColor3 = C.accent, TextColor3 = DARK, TextSize = 19, Parent = c }, function()
			Remotes.Show:FireServer("enter", sh.id, CareerUi.detail)
			CareerUi.detail = "none"
		end)
	end
end

local function showResults(r)
	local lines = {}
	for i, e in r.list do
		table.insert(lines, string.format("%s<b>%d. %s</b> <font color='#96a0ac'>(%s)</font>  sheet %s/100 · crowd %d · <b>%s</b>%s", if e.me then "<font color='#ffd02b'>" else "", i, e.name, e.car,
			tostring(e.sheet), e.crowd, tostring(e.score), if e.me then "</font>" else ""))
	end
	local me
	for _, e in r.list do if e.me then me = e end end
	local judges = ""
	if me then
		local J = { "🎨 Paint Pete", "📏 Stance Stacy", "🔧 Wrench Wanda", "🔊 DJ Dre", "🔥 Horsepower Hank" }
		local parts = {}
		for i, v in me.judges do table.insert(parts, J[i] .. " " .. tostring(v) .. "/20") end
		judges = "\n\n<b>Your score sheet:</b> " .. table.concat(parts, " · ")
	end
	CareerUi.popup((({ "🥇 1ST PLACE!", "🥈 2ND PLACE!", "🥉 3RD PLACE!" })[r.place] or ("You placed #" .. r.place)) .. "  ·  " .. r.show,
		table.concat(lines, "\n") .. judges .. (if #r.awards > 0 then "\n\n<b>Awards:</b> " .. table.concat(r.awards, ", ") else "")
		.. (if r.repeatBuild then "\n<font color='#ff8a8a'>Same build as last time, so the judges took points off. Change something!</font>" else "")
		.. "\n\n<font color='#7dff9b'><b>+" .. Ui.money(r.cash) .. "  +" .. r.rep .. " rep</b></font>")
end

---------------------------------------------------------------- trophies
function CareerUi.trophies(page)
	local d = App.profile
	local box = panel({ Size = UDim2.fromOffset(660, 630), Parent = page })
	local got = 0
	for _ in d.trophies do got += 1 end
	label({ Text = "🎖 Trophies  <font size='15' color='#96a0ac'>" .. got .. " / " .. #D.TROPHIES .. "</font>", Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 8), Parent = box })
	local list = Ui.scroll({ Size = UDim2.new(1, -16, 1, -54), Position = UDim2.fromOffset(8, 46), Parent = box })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(204, 74), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for i, t in D.TROPHIES do
		local has = d.trophies[t[1]] ~= nil
		local c = panel({ BackgroundColor3 = if has then Color3.fromRGB(58, 47, 16) else C.panel2, LayoutOrder = if has then i else 100 + i, Parent = list })
		label({ Text = (if has then "🏆 " else "🔒 ") .. "<b>" .. t[2] .. "</b>\n<font size='11' color='#96a0ac'>" .. t[3] .. "</font>", TextSize = 14, Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Parent = c })
	end
end

---------------------------------------------------------------- online
-- Speed Build: build the fastest car you can on a budget and a timer, then race a builder who had the same rules
local function speedBuildCard(parent, order)
	local d = App.profile
	local c = panel({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, BackgroundColor3 = C.panel2, Parent = parent })
	Ui.pad(12).Parent = c
	Ui.list(8).Parent = c
	label({ Text = "⏱ SPEED BUILD", Font = Enum.Font.GothamBlack, TextSize = 20, Size = UDim2.new(1, 0, 0, 26), Parent = c })
	if d.sb then
		local left = if d.sb.endT > 0 then math.max(0, d.sb.endT - os.time()) else nil
		label({ Text = "Building a stock <b>" .. D.CARS[d.sb.car].name .. "</b> · <font color='#7dff9b'>" .. Ui.money(d.sb.left) .. " left</font> of " .. Ui.money(d.sb.budget)
			.. (if left then string.format(" · <font color='#ffd02b'>%d:%02d left</font>", left // 60, left % 60) else " · no time limit")
			.. "\nGo to 🔧 Garage and buy parts with your budget, then come back and tap DONE.", TextSize = 14, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, Parent = c })
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 2, Parent = c }, { Ui.list(8, true) })
		button({ Text = "🔧 GARAGE", Size = UDim2.fromOffset(150, 44), Parent = row }, function() App.go("garage") end)
		button({ Text = "✅ DONE · RACE", Size = UDim2.fromOffset(200, 44), BackgroundColor3 = C.green, Parent = row }, function() race({ mode = "sb" }) end)
		button({ Text = "Quit", Size = UDim2.fromOffset(90, 44), BackgroundColor3 = C.panel, Parent = row }, function() Remotes.SpeedBuild:FireServer("cancel") end)
		return
	end
	label({ Text = "Your car starts stock. Spend the budget on parts before the timer runs out, then race a builder who had the same car and the same money. Win $500. Your real car and cash aren't touched.",
		TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = c })
	CareerUi.sbBud = CareerUi.sbBud or 3
	CareerUi.sbTime = CareerUi.sbTime or 3
	local g1 = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = c })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(96, 32), CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g1 })
	for i, bd in D.SB_BUD do
		chip(g1, bd[2], CareerUi.sbBud == i, function() CareerUi.sbBud = i App.render() end).LayoutOrder = i
	end
	local g2 = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 3, Parent = c }, { Ui.list(5, true) })
	for i, t in D.SB_TIME do
		chip(g2, t[2], CareerUi.sbTime == i, function() CareerUi.sbTime = i App.render() end, 88)
	end
	button({ Text = "START SPEED BUILD ▶", Size = UDim2.fromOffset(260, 46), BackgroundColor3 = C.accent, TextColor3 = DARK, LayoutOrder = 4, Parent = c }, function()
		Remotes.SpeedBuild:FireServer("start", CareerUi.sbBud, CareerUi.sbTime)
	end)
end

function CareerUi.online(page)
	local p = panel({ Size = UDim2.fromOffset(640, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page })
	Ui.pad(16).Parent = p
	Ui.list(8).Parent = p
	label({ Text = "🌐 Online · players in this server", Font = Enum.Font.GothamBlack, TextSize = 22, Size = UDim2.new(1, 0, 0, 30), Parent = p })
	for i, pl in Players:GetPlayers() do
		local ls = pl:FindFirstChild("leaderstats")
		local t = pl:GetAttribute("Title")
		label({ Text = "<b>" .. pl.DisplayName .. "</b>" .. (if t and t ~= "" then "  <font color='#ffd02b'>“" .. t .. "”</font>" else "")
			.. (if ls then string.format("  <font color='#96a0ac'>· Rep %d · %d wins%s</font>", ls.Rep.Value, ls.Wins.Value, if pl:GetAttribute("Racing") then " · 🏁 racing" else "") else ""),
			TextSize = 15, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = i, Parent = p })
	end
	button({ Text = if App.waiting then "⏳ WAITING FOR A PLAYER... (tap to cancel)" else "👥 RACE A PLAYER", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = C.purple, TextSize = 18, LayoutOrder = 50, Parent = p }, function()
		race(if App.waiting then "cancel" else "pvp")
	end)
	label({ Text = "Both players tap RACE A PLAYER to match up. Pays 1.5× cash.", TextSize = 13, Font = Enum.Font.Gotham, TextColor3 = C.muted, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 51, Parent = p })
	speedBuildCard(p, 60)
end

---------------------------------------------------------------- settings extras: secret codes and titles
-- Race controls: click a key, then press the new key. Saved to your Roblox account.
local KB_ROWS = { { "gas", "Gas · stage · shift" }, { "launch", "Launch · shift" }, { "burn", "Burnout" }, { "deep", "Deep stage" }, { "nos", "Nitrous (NOS)" } }
local listening
local function keybinds(p, order)
	local RaceHud = require(script.Parent.RaceHud)
	local d = App.profile
	d.keys = d.keys or {}
	label({ Text = "🎮 Race controls  <font size='13' color='#96a0ac'>(click a key, then press the new one)</font>", Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order, Parent = p })
	local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order + 1, Parent = p }, { Ui.list(6) })
	for _, row in KB_ROWS do
		local a, name = row[1], row[2]
		local r = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), Parent = g }, { Ui.list(8, true) })
		label({ Text = name, TextSize = 15, Size = UDim2.fromOffset(190, 36), Parent = r })
		local names = {}
		for _, kc in RaceHud.keysFor(a) do table.insert(names, RaceHud.keyName(kc)) end
		local btn
		btn = button({ Text = table.concat(names, " · "), Size = UDim2.fromOffset(220, 34), BackgroundColor3 = C.panel2, TextSize = 15, Parent = r }, function()
			if listening then listening:Disconnect() end
			btn.Text = "Press a key…"
			listening = UserInputService.InputBegan:Connect(function(i)
				if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
				listening:Disconnect()
				listening = nil
				if i.KeyCode == Enum.KeyCode.Escape then
					btn.Text = table.concat(names, " · ")
					return
				end
				d.keys[a] = i.KeyCode.Name
				btn.Text = RaceHud.keyName(i.KeyCode)
				Remotes.SetKeys:FireServer(d.keys)
			end)
		end)
	end
	button({ Text = "Reset to default keys", Size = UDim2.fromOffset(220, 34), BackgroundColor3 = C.panel2, TextSize = 14, LayoutOrder = order + 2, Parent = p }, function()
		d.keys = {}
		Remotes.SetKeys:FireServer({})
		App.render()
	end)
end

function CareerUi.settingsExtras(p, order)
	local d = App.profile
	keybinds(p, order - 3)
	label({ Text = "🔑 Secret codes", Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order, Parent = p })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = order + 1, Parent = p }, { Ui.list(8, true) })
	local box = make("TextBox", { PlaceholderText = "Type a code... real racers know the lingo", Text = "", ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = C.text,
		PlaceholderColor3 = C.muted, BackgroundColor3 = C.panel2, BorderSizePixel = 0, Size = UDim2.fromOffset(360, 40), Parent = row }, { Ui.corner(8) })
	button({ Text = "ENTER", Size = UDim2.fromOffset(110, 40), BackgroundColor3 = C.accent, TextColor3 = DARK, Parent = row }, function()
		Remotes.Code:FireServer(box.Text)
		box.Text = ""
	end)
	label({ Text = "🏷 Your title  <font size='13' color='#96a0ac'>(shows next to your name)</font>", Font = Enum.Font.GothamBlack, TextSize = 18, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = order + 2, Parent = p })
	local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order + 3, Parent = p })
	make("UIGridLayout", { CellSize = UDim2.fromOffset(170, 34), CellPadding = UDim2.fromOffset(6, 6), Parent = g })
	if #d.titles == 0 then
		label({ Text = "No titles yet. Win events, beat Street Legends or find secret codes.", TextSize = 13, TextColor3 = C.muted, Parent = g })
	end
	chip(g, "No title", d.title == "", function() Remotes.SetTitle:FireServer("") end, 170)
	for _, t in d.titles do
		chip(g, t, d.title == t, function() Remotes.SetTitle:FireServer(t) end, 170)
	end
end

function CareerUi.init(app)
	App = app
	App.SCREENS.race = CareerUi.race
	App.SCREENS.events = CareerUi.events
	App.SCREENS.show = CareerUi.show
	App.SCREENS.trophies = CareerUi.trophies
	App.SCREENS.online = CareerUi.online
	App.settingsExtras = CareerUi.settingsExtras
	Remotes.PeekResult.OnClientEvent:Connect(function(r)
		CareerUi.peeks[r.key] = r.info or false
		rerender("race")
	end)
	Remotes.Event.OnClientEvent:Connect(function(r)
		if r.type == "info" then
			CareerUi.evInfo = r
			rerender("events")
		end
	end)
	Remotes.Show.OnClientEvent:Connect(function(r)
		if r.type == "list" then
			CareerUi.shows = r
			rerender("show")
		elseif r.type == "results" then
			showResults(r)
			CareerUi.shows = nil
		end
	end)
	-- progress changes after races, so ask again for fresh info next time
	app.onProfile = function()
		CareerUi.peeks, CareerUi.asked = {}, {}
		CareerUi.evInfo = nil
		if CareerUi.shows then CareerUi.shows.dirt = nil end
	end
end

return CareerUi
