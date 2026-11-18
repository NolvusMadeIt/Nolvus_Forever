local ADDON, ns = ...
local Nav = ns.Nav
local Pins = ns.Pins
local L = ns.L

local format = string.format

local Layers = {}
Nav.layers = Layers

local TARGET, ROUTE, GOALS, SPOTS = "nav.target", "nav.route", "nav.goals", "nav.spots"
local AREAS, GOAL_AREAS = "nav.areas", "nav.goalAreas"
local HERE, HERE_AREAS = "nav.here", "nav.hereAreas"
local MARKS = "nav.marks"

local function color(name)
	local r, g, b = Nav.RGB(name)
	return { r, g, b, 1 }
end

local function targetTooltip(tip)
	local target = Nav.GetTarget()
	if not target then return end
	tip:SetText(target.label or "")
	local dist = Nav.GetDistance()
	if dist then tip:AddLine(ns.FormatDistance(dist), 1, 1, 1) end
end

local function goalOf(target)
	local Engine = ns.Engine
	local guide = target and target.stepIndex and Engine and Engine.GetGuide and Engine.GetGuide()
	local step = guide and guide.steps and guide.steps[target.stepIndex]
	return step and step.goals and step.goals[target.goalIndex] or nil
end

local function updateTarget(world, minimap)
	local target = Nav.GetTarget()
	if not target then
		Pins.ClearLayer(TARGET)
		return
	end
	local goal = target.area and goalOf(target)
	local area = not (goal and goal.spots) and target.area or nil
	Pins.SetLayer(TARGET, {
		{ map = target.map, x = target.x, y = target.y, f = target.f, color = color("arrow"), glow = true, icon = "map:target",
			area = area, tooltip = targetTooltip, priority = 100 },
	}, { world = world, minimap = minimap, edge = true, scale = 1.4, minimapAreas = true })
end

local function updateSpots(world)
	local target = Nav.GetTarget()
	local spots = world and target and target.spots
	if not spots then
		Pins.ClearLayer(SPOTS)
		return
	end
	local pins, n, label = {}, #spots, target.label
	local r, g, b = Nav.RGB("arrow")
	for i, s in ipairs(spots) do
		if i ~= target.spot then
			local alt = s.alt
			pins[#pins + 1] = {
				map = target.map, x = s.x, y = s.y, f = target.f, color = { r, g, b, alt and 0.5 or 0.8 },
				icon = "map:pin-small", medal = false, size = alt and 7 or 9, priority = alt and 15 or 20,
				tooltip = function(tip)
					tip:SetText(label or "")
					tip:AddLine(format(L["Spot %d of %d"], i, n), 0.7, 0.7, 0.7)
					if alt then tip:AddLine(L["It also spawns here"], 0.7, 0.7, 0.7) end
					tip:AddLine(L["Click to search here next"], 0.7, 0.7, 0.7)
				end,
				onClick = function(button)
					if button == "LeftButton" then Nav.NextSpot(i) end
				end,
			}
		end
	end
	Pins.SetLayer(SPOTS, pins, { world = true, minimap = false })
end

local CHOKE_ICON = {
	lift = "map:elevator", gate = "map:portal", building = "map:portal", bridge = "map:bridge",
	cave = "map:cave", tunnel = "map:cave", pass = "map:pass",
}

local function updateRoute(world)
	local legs, ci
	if Nav.GetRoute then legs, ci = Nav.GetRoute() end
	if not (world and legs and #legs > 1) then
		Pins.ClearLayer(ROUTE)
		return
	end
	local pins = {}
	for i = ci, #legs - 1 do
		local to, nextLeg, choke = legs[i].to, legs[i + 1], legs[i].choke
		local icon = type(choke) == "table" and CHOKE_ICON[choke.kind] or nil
		local place = icon and choke.name
		local step = format(L["Travel route, step %s"], i .. "/" .. #legs)
		pins[#pins + 1] = {
			c = to.c, wx = to.wx, wy = to.wy, color = color("arrow"), priority = 50,
			icon = icon or "map:stop", size = not icon and 15 or nil,
			label = nextLeg.label, step = i,
			tooltip = function(tip)
				tip:SetText(nextLeg.label or "")
				if place then tip:AddLine(place, 1, 1, 1) end
				tip:AddLine(step, 0.7, 0.7, 0.7)
			end,
		}
	end
	Pins.SetLayer(ROUTE, pins, { world = true, minimap = false, scale = 0.9 })
end

local function updateGoals(world, index, view)
	local Engine = ns.Engine
	if not world then view = nil end
	if not (view and view.goals) then
		Pins.ClearLayer(GOALS)
		return
	end
	local target = Nav.GetTarget()
	local pins = {}
	local list = view.goals
	if Engine.GetAlong then
		list = {}
		for _, goal in ipairs(view.goals) do list[#list + 1] = goal end
		for _, s in ipairs(Engine.GetAlong()) do
			for _, goal in ipairs(s.goals) do list[#list + 1] = goal end
		end
	end
	for _, goal in ipairs(list) do
		if goal.map and goal.x and goal.y and (goal.status == "active" or goal.status == "pending")
			and not (target and target.map == goal.map and target.x == goal.x and target.y == goal.y) then
			local text = goal.text
			pins[#pins + 1] = {
				map = goal.map, x = goal.x, y = goal.y, f = goal.f, color = color("place"), priority = 10, icon = "map:pin",
				label = text,
				tooltip = function(tip)
					tip:SetText(text or "")
					tip:AddLine(L["Click to point the arrow here"], 0.7, 0.7, 0.7)
				end,
				onClick = function(button)
					if button == "LeftButton" then Nav.SetTarget(goal.map, goal.x, goal.y, text, goal.f, nil, goal.z) end
				end,
			}
		end
	end
	if #pins == 0 then
		Pins.ClearLayer(GOALS)
	else
		Pins.SetLayer(GOALS, pins, { world = true, minimap = false })
	end
end

local regionCache = setmetatable({}, { __mode = "k" })

local function regionsOf(goal)
	local cached = regionCache[goal]
	if cached ~= nil then return cached or nil end
	local C = ns.Compat
	local spots = goal.spots
	if not (C and C.MapToWorld and ns.Regions and type(spots) == "table" and goal.map) then return nil end
	local cs, xs, ys, rs = {}, {}, {}, {}
	for i, s in ipairs(spots) do
		local c, wx, wy = C.MapToWorld(goal.map, s.x, s.y, goal.f)
		if not c then return nil end
		cs[i], xs[i], ys[i], rs[i] = c, wx, wy, tonumber(s.r) or 0
	end
	local regions = ns.Regions.Of(cs, xs, ys, rs)
	if not regions then
		regionCache[goal] = false
		ns.Debug("spawn regions: a goal's", #spots, "spots are too many to group; no regions drawn")
		return nil
	end
	for _, rg in ipairs(regions) do
		local n, alt = 0, true
		for _, i in ipairs(rg.members) do
			n = n + (tonumber(spots[i].n) or 0)
			if not spots[i].alt then alt = false end
		end
		rg.n, rg.alt = n, alt
	end
	regionCache[goal] = regions
	return regions
end
Layers.Regions = regionsOf

local shownSig = {}

local function sameSig(sig)
	if #sig ~= #shownSig then return false end
	for i = 1, #sig do
		if sig[i] ~= shownSig[i] then return false end
	end
	return true
end

local function updateAreas(world, minimap, index, view)
	local Engine = ns.Engine
	if not (world or minimap) then view = nil end
	local guide = view and view.goals and Engine.GetGuide and Engine.GetGuide()
	local step = guide and guide.steps and guide.steps[index]
	local ar, ag, ab = Nav.RGB("arrow")
	local pr, pg, pb = Nav.RGB("place")
	local sig = { world, minimap, ar, ag, ab, pr, pg, pb }
	local shown = {}
	if step then
		local target = Nav.GetTarget()
		local tg = target and target.stepIndex == index and target.goalIndex or nil
		for _, v in ipairs(view.goals) do
			local goal = (v.status == "active" or v.status == "pending") and step.goals and step.goals[v.index]
			local regions = goal and goal.map and goal.spots and regionsOf(goal)
			if regions then
				shown[#shown + 1], shown[#shown + 2] = regions, v.index == tg
				sig[#sig + 1], sig[#sig + 2] = regions, v.index == tg
			end
		end
		if Engine.GetAlong and Engine.AlongGoal then
			for _, s in ipairs(Engine.GetAlong()) do
				for _, v in ipairs(s.goals) do
					local goal = Engine.AlongGoal(v.step, v.index)
					local regions = goal and goal.map and goal.spots and regionsOf(goal)
					local mine = target and target.stepIndex == v.step and target.goalIndex == v.index or false
					if regions then
						shown[#shown + 1], shown[#shown + 2] = regions, mine
						sig[#sig + 1], sig[#sig + 2] = regions, mine
					end
				end
			end
			local nearby = Engine.GetWhileHere and Engine.GetWhileHere()
			local goal = nearby and Engine.AlongGoal(nearby.step, nearby.index)
			local regions = goal and goal.map and goal.spots and regionsOf(goal)
			local mine = regions and target and target.stepIndex == nearby.step and target.goalIndex == nearby.index
			if mine then
				shown[#shown + 1], shown[#shown + 2] = regions, mine
				sig[#sig + 1], sig[#sig + 2] = regions, mine
			end
		end
	end
	if sameSig(sig) then return end
	shownSig = sig
	local own, others = {}, {}
	for i = 1, #shown, 2 do
		local mine = shown[i + 1]
		local list = mine and own or others
		for _, rg in ipairs(shown[i]) do
			list[#list + 1] = {
				c = rg.c, wx = rg.wx, wy = rg.wy, hull = rg.hull, areaOnly = true,
				color = mine and { ar, ag, ab, rg.alt and 0.6 or 1 } or { pr, pg, pb, rg.alt and 0.35 or 0.6 },
			}
		end
	end
	if #own > 0 then
		Pins.SetLayer(AREAS, own, { world = world, minimap = minimap, minimapAreas = true })
	else
		Pins.ClearLayer(AREAS)
	end
	if world and #others > 0 then
		Pins.SetLayer(GOAL_AREAS, others, { world = true, minimap = false })
	else
		Pins.ClearLayer(GOAL_AREAS)
	end
end

local hereSig = {}
local function updateHere(world, minimap)
	local Engine = ns.Engine
	local all = Engine and Engine.GetWhileHereList and Engine.GetWhileHereList() or {}
	local target = Nav.GetTarget()
	local lines = {}
	for i, v in ipairs(all) do
		if v.map and v.x and v.y and not (target and target.stepIndex == v.step and target.goalIndex == v.index) then
			lines[#lines + 1] = { v = v, i = i }
		end
	end
	local r, g, b = Nav.RGB("accent")
	local s = hereSig
	local same = s.n == #lines and s.r == r and s.g == g and s.b == b and s.world == world and s.minimap == minimap
	for k, e in ipairs(lines) do
		if same and (s[k] ~= e.v.appeared or s["i" .. k] ~= e.i) then same = false end
	end
	if same then return end
	s.n, s.r, s.g, s.b, s.world, s.minimap = #lines, r, g, b, world, minimap
	for k, e in ipairs(lines) do s[k], s["i" .. k] = e.v.appeared, e.i end
	if #lines == 0 or not (world or minimap) then
		Pins.ClearLayer(HERE)
		Pins.ClearLayer(HERE_AREAS)
		return
	end
	local pins, areas = {}, {}
	for _, e in ipairs(lines) do
		local v, i = e.v, e.i
		local text = v.hereText
		pins[#pins + 1] = {
			map = v.map, x = v.x, y = v.y, f = v.f, icon = "map:pin", color = { r, g, b, 1 }, glow = true, priority = 40,
			ping = v.appeared, label = text,
			tooltip = function(tip)
				tip:SetText(L["While you're here:"] .. " " .. (text or ""))
				tip:AddLine(L["Click to point the arrow here"], 0.7, 0.7, 0.7)
			end,
			onClick = function(button)
				if button == "LeftButton" and Engine.AimWhileHere then Engine.AimWhileHere(i) end
			end,
		}
		local goal = Engine.AlongGoal and Engine.AlongGoal(v.step, v.index)
		local regions = goal and goal.map and goal.spots and regionsOf(goal)
		for _, rg in ipairs(regions or {}) do
			areas[#areas + 1] = { c = rg.c, wx = rg.wx, wy = rg.wy, hull = rg.hull, areaOnly = true, color = { r, g, b, rg.alt and 0.4 or 0.75 } }
		end
	end
	Pins.SetLayer(HERE, pins, { world = world, minimap = minimap, edge = true })
	if #areas > 0 then
		Pins.SetLayer(HERE_AREAS, areas, { world = world, minimap = minimap, minimapAreas = true })
	else
		Pins.ClearLayer(HERE_AREAS)
	end
end

local function updateTrail(world, minimap)
	local target = Nav.GetTarget()
	local lines = ns.RouteLines and ns.RouteLines.Active()
	if lines or Nav.HandedOff() or not (target and ns.Get("nav.trailDots") and (world or minimap)) then
		Pins.ClearTrail()
		return
	end
	local run = { live = true }
	local runs = { run }
	local legs, ci
	if Nav.GetRoute then legs, ci = Nav.GetRoute() end
	if legs and ci and legs[ci] then
		for i = ci, #legs do
			local leg = legs[i]
			if leg.kind == "hearth" then
				run = { leg.to }
				runs[#runs + 1] = run
			else
				if leg.kind ~= "walk" then run[#run + 1] = leg.from end
				run[#run + 1] = leg.to
			end
		end
	else
		local c, wx, wy = Nav.GetTargetWorld()
		if not c then
			Pins.ClearTrail()
			return
		end
		run[1] = { c = c, wx = wx, wy = wy }
	end
	Pins.SetTrail(runs, { world = world, minimap = minimap, color = color("arrow") })
end

local marksKey
local function updateMarks(world, minimap, index)
	local Engine = ns.Engine
	local guide = index and Engine and Engine.GetGuide and Engine.GetGuide()
	local step = guide and guide.steps and guide.steps[index]
	local marks = (world or minimap) and step and step.marks
	if type(marks) ~= "table" or #marks < 3 then
		if marksKey then
			marksKey = nil
			Pins.ClearLayer(MARKS)
		end
		return
	end
	local key = tostring(guide.id) .. "#" .. index .. (world and "w" or "") .. (minimap and "m" or "")
	if key == marksKey then return end
	marksKey = key
	local first = step.goals and step.goals[1]
	local label = step.title or (first and first.text) or L["Marked spot"]
	local r, g, b = Nav.RGB("place")
	local pins = {}
	for i = 1, #marks - 2, 3 do
		local map, x, y = marks[i], marks[i + 1], marks[i + 2]
		pins[#pins + 1] = {
			map = map, x = x, y = y, color = { r, g, b, 0.85 }, icon = "map:pin-small", medal = false, size = 8, priority = 12,
			tooltip = function(tip)
				tip:SetText(label or "")
				tip:AddLine(L["Click to point the arrow here"], 0.7, 0.7, 0.7)
			end,
			onClick = function(button)
				if button == "LeftButton" then Nav.SetTarget(map, x, y, label) end
			end,
		}
	end
	Pins.SetLayer(MARKS, pins, { world = world, minimap = minimap, edge = false })
end

local function surfaces()
	return ns.Get("nav.worldPins") and true or false, ns.Get("nav.minimapPins") and true or false
end

function Layers.Update()
	local world, minimap = surfaces()
	local Engine = ns.Engine
	local index = (world or minimap) and Engine and Engine.GetStepIndex and Engine.GetStepIndex()
	local view = index and Engine.GetStepView and Engine.GetStepView(index)
	updateTarget(world, minimap)
	updateRoute(world)
	updateGoals(world, index, view)
	updateSpots(world)
	updateAreas(world, minimap, index, view)
	updateHere(world, minimap)
	updateMarks(world, minimap, index)
	updateTrail(world, minimap)
end

local function onAdvanced()
	local world, minimap = surfaces()
	updateRoute(world)
	updateTrail(world, minimap)
end

Layers.OnTarget = Layers.Update
Layers.OnSettings = Layers.Update
Layers.OnTheme = Layers.Update

ns.On("STEP_UPDATED", Layers.Update)
ns.On("ROUTE_CHANGED", Layers.Update)
ns.On("WHILE_HERE_CHANGED", Layers.Update)
ns.On("ROUTE_ADVANCED", onAdvanced)
ns.On("NAV_ROUTE_GEOMETRY", function()
	local world, minimap = surfaces()
	updateTrail(world, minimap)
end)

Nav.RegisterModule(Layers)
