-- Nolvus Guides: travel router (from Nolvus 2.x Nav/Travel, rewritten small for the 3.0 engine).
-- Data: Data\Travel\TravelData.lua (flight nodes and the client's flight times, boats, zeppelins,
-- tram, portals, inns), built only when the router first runs. Finds the quickest way to the
-- current guide point by walking, flying (only flight paths this character has learned), boats,
-- zeppelins, the tram, portals and the hearthstone. All positions go through C_Map so the data and
-- the player use the same world coordinates. No walking-path maps: walking is a straight line.
local _, NG = ...

local DETOUR = 1.3       -- straight lines are shorter than real paths
local HOP = 3            -- seconds per extra flight stop
local MIN_SAVE = 60      -- a route has to save at least this many seconds over walking
local HEARTH_ITEM = 6948

local data, nodes, flightAdj, special
local route, realTarget, redirected
local known -- [nodeID] = true for this character

local function charKey()
	return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end

local function knownSet()
	NG.db.taxiKnown = NG.db.taxiKnown or {}
	local k = charKey()
	NG.db.taxiKnown[k] = NG.db.taxiKnown[k] or {}
	return NG.db.taxiKnown[k]
end

local posCache = {}
local function world(map, x, y)
	if not (map and x and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
	local key = map .. ":" .. x .. ":" .. y
	local c = posCache[key]
	if c == nil then
		local px, py = x, y
		if px > 1 or py > 1 then px, py = px / 100, py / 100 end
		local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(px, py))
		c = (ok and cont and pos) and { cont, pos.x, pos.y } or false
		posCache[key] = c
	end
	if not c then return nil end
	return c[1], c[2], c[3]
end

local function myFaction()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

local function factionOK(f)
	return not f or f == 3 or f == myFaction()
end

local function load()
	if data then return true end
	if not (NG.Lazy and NG.Lazy.travel) then return false end
	data = NG.Lazy.travel()
	NG.Lazy.travel = nil
	flightAdj = {}
	for i = 1, #data.flights, 3 do
		local a, b, s = data.flights[i], data.flights[i + 1], data.flights[i + 2]
		flightAdj[a] = flightAdj[a] or {}
		flightAdj[a][b] = s
	end
	return true
end

-- Graph nodes: flight masters, transport and portal ends, the hearth inn.
local function point(name, kind, map, x, y, extra)
	local c, wx, wy = world(map, x, y)
	if not c then return nil end
	local n = { name = name, kind = kind, map = map, x = x, y = y, c = c, wx = wx, wy = wy, out = {} }
	if extra then for k, v in pairs(extra) do n[k] = v end end
	nodes[#nodes + 1] = n
	return n
end

local function bindInn()
	local bind = GetBindLocation and GetBindLocation()
	if type(bind) ~= "string" or bind == "" then return nil end
	for _, inn in ipairs(data.inns or {}) do
		for _, nm in ipairs(inn.names or {}) do
			if nm == bind then return inn end
		end
	end
	return nil
end

local function hearthReady()
	if not NG:Get("travelHearth") then return false end
	if C_Item and C_Item.GetItemCount and C_Item.GetItemCount(HEARTH_ITEM) == 0 then return false end
	local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not f then return false end
	local ok, start, dur = pcall(f, HEARTH_ITEM)
	if not ok then return false end
	return not start or start == 0 or (start + (dur or 0) - GetTime()) < 15
end

local function build()
	nodes, special = {}, {}
	known = knownSet()
	local byTaxi = {}
	if NG:Get("travelFlights") then
		for _, t in ipairs(data.taxi) do
			local id, map, x, y, fac, name = t[1], t[5], t[6], t[7], t[8], t[9]
			if factionOK(fac) and known[id] then
				byTaxi[id] = point(name, "taxi", map, x, y, { taxi = id })
			end
		end
		for a, list in pairs(flightAdj) do
			local na = byTaxi[a]
			if na then
				for b, s in pairs(list) do
					local nb = byTaxi[b]
					if nb then na.out[#na.out + 1] = { to = nb, cost = s + HOP, kind = "fly" } end
				end
			end
		end
	end
	if NG:Get("travelShips") then
		for _, t in ipairs(data.transports or {}) do
			if factionOK(t.faction) then
				local A, B = t.a, t.b
				local na = point(A[1], t.kind, A[5], A[6], A[7])
				local nb = point(B[1], t.kind, B[5], B[6], B[7])
				if na and nb then
					na.out[#na.out + 1] = { to = nb, cost = (t.waitA or 120) + (t.ab or 120), kind = t.kind }
					nb.out[#nb.out + 1] = { to = na, cost = (t.waitB or 120) + (t.ba or 120), kind = t.kind }
				end
			end
		end
		local _, race = UnitRace and UnitRace("player")
		for _, p in ipairs(data.portals or {}) do
			if factionOK(p.faction) and (not p.race or (race and race:upper() == p.race)) then
				local A, B = p.a, p.b
				local na = point(A[1], "portal", A[5], A[6], A[7])
				local nb = point(B[1], "portal", B[5], B[6], B[7])
				if na and nb then na.out[#na.out + 1] = { to = nb, cost = (p.seconds or 5) + 5, kind = "portal" } end
			end
		end
	end
	local inn = bindInn()
	if inn then special.inn = point(inn.names[1], "inn", inn.map, inn.x, inn.y) end
end

local function speed()
	local lvl = UnitLevel and UnitLevel("player") or 1
	return lvl >= 40 and 7 * 1.6 or 7
end

local function walk(a, b)
	if a.c ~= b.c then return nil end
	local dx, dy = a.wx - b.wx, a.wy - b.wy
	return math.sqrt(dx * dx + dy * dy) * DETOUR / speed()
end

local function playerNode()
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return nil end
	local c, wx, wy = world(map, pos.x, pos.y)
	if not c then return nil end
	return { name = "You", kind = "start", c = c, wx = wx, wy = wy, out = {} }
end

-- Dijkstra over ~100 nodes; walking edges are made on the fly.
local function solve(from, to)
	local all = { from, to }
	for _, n in ipairs(nodes) do all[#all + 1] = n end
	local dist, prev, via, done = {}, {}, {}, {}
	for _, n in ipairs(all) do dist[n] = math.huge end
	dist[from] = 0
	if special.inn and hearthReady() then
		dist[special.inn] = 12
		prev[special.inn], via[special.inn] = from, "hearth"
	end
	for _ = 1, #all do
		local u, best = nil, math.huge
		for _, n in ipairs(all) do
			if not done[n] and dist[n] < best then u, best = n, dist[n] end
		end
		if not u or u == to then break end
		done[u] = true
		for _, e in ipairs(u.out) do
			local d = best + e.cost
			if d < dist[e.to] then dist[e.to], prev[e.to], via[e.to] = d, u, e.kind end
		end
		for _, n in ipairs(all) do
			if not done[n] and n ~= u then
				local w = walk(u, n)
				if w and best + w < dist[n] then dist[n], prev[n], via[n] = best + w, u, "walk" end
			end
		end
	end
	if dist[to] == math.huge then return nil end
	local legs, n = {}, to
	while prev[n] do
		table.insert(legs, 1, { kind = via[n], from = prev[n], to = n, seconds = 0 })
		n = prev[n]
	end
	-- Merge chained flights (the taxi flies them in one go).
	local merged = {}
	for _, l in ipairs(legs) do
		local last = merged[#merged]
		if last and last.kind == "fly" and l.kind == "fly" then last.to = l.to
		else merged[#merged + 1] = l end
	end
	return merged, dist[to], walk(from, to)
end

local function fmt(sec)
	sec = math.floor((sec or 0) + 0.5)
	if sec >= 3600 then return string.format("%dh %02dm", sec / 3600, (sec % 3600) / 60) end
	return string.format("%d:%02d", sec / 60, sec % 60)
end
NG.FormatDuration = fmt

local VERB = { fly = "Fly to", boat = "Take the boat to", zeppelin = "Take the zeppelin to", tram = "Take the tram to",
	portal = "Take the portal to", hearth = "Hearth to", walk = "Go to" }

local function legText(l)
	local t = l.to
	if l.kind == "walk" then
		if t.kind == "taxi" then return "Go to the flight master at " .. t.name end
		if t.kind == "boat" or t.kind == "zeppelin" or t.kind == "tram" then return "Go to the " .. t.kind .. " at " .. t.name end
		if t.kind == "portal" then return "Go to the portal in " .. t.name end
		return "Walk to the guide point"
	end
	return (VERB[l.kind] or "Go to") .. " " .. t.name
end

local function apply()
	-- Point the arrow at the first stop of the route (flight master, dock, portal) when that is on.
	local hop
	if route and NG:Get("travelArrow") and realTarget then
		local l = route.legs[1]
		if l and l.kind == "walk" and l.to.kind ~= "target" and l.to.map then
			hop = { mapID = l.to.map, x = l.to.x / 100, y = l.to.y / 100, title = legText(l), travel = true }
		end
	end
	if hop then
		NG.guideWaypoint = hop
		redirected = true
	elseif redirected then
		NG.guideWaypoint = realTarget
		redirected = false
	end
	if NG.RefreshArrow then NG:RefreshArrow() end
	if NG.RefreshPins then NG:RefreshPins() end
	if NG.RefreshTracker then NG:RefreshTracker() end
	if NG.RefreshTravelPage then NG:RefreshTravelPage() end
end

function NG:ComputeTravel()
	route = nil
	if not NG.guide then realTarget, redirected = nil, false end
	if not (NG:Get("travelRouter") and realTarget and realTarget.mapID and not (UnitOnTaxi and UnitOnTaxi("player"))) then
		apply(); return
	end
	if not load() then apply(); return end
	build()
	local from = playerNode()
	local c, wx, wy = world(realTarget.mapID, realTarget.x, realTarget.y)
	if from and c then
		local to = { name = realTarget.title or "guide point", kind = "target", c = c, wx = wx, wy = wy, out = {} }
		local legs, total, direct = solve(from, to)
		if legs and #legs > 1 and (not direct or direct - total >= MIN_SAVE) then
			for _, l in ipairs(legs) do l.text = legText(l) end
			route = { legs = legs, total = total, direct = direct }
		end
	end
	apply()
end

function NG:TravelRoute() return route end
function NG:TravelLines()
	local out = {}
	if not (route and NG:Get("travelTracker")) then return out end
	for _, l in ipairs(route.legs) do out[#out + 1] = l.text end
	out[#out + 1] = string.format("About %s%s", fmt(route.total), route.direct and (" (walking: " .. fmt(route.direct) .. ")") or "")
	return out
end
function NG:KnownFlightCount()
	local n = 0
	for _ in pairs(knownSet()) do n = n + 1 end
	return n
end
function NG:ForgetFlightPaths()
	NG.db.taxiKnown[charKey()] = {}
	NG:ComputeTravel()
end

-- Travel options for an arbitrary point (0-1 map coords). Same-continent only.
-- Hearth is offered only when the bind inn is in our data, the stone is in
-- the bags and off cooldown, and that inn is closer to the destination than you are.
local function stoneReady()
	local n = 0
	if C_Item and C_Item.GetItemCount then
		n = C_Item.GetItemCount(HEARTH_ITEM) or 0
	elseif GetItemCount then
		n = GetItemCount(HEARTH_ITEM) or 0
	end
	if n < 1 then return false end
	local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not f then return false end
	local ok, start, dur = pcall(f, HEARTH_ITEM)
	if not ok then return false end
	return not start or start == 0 or (start + (dur or 0) - GetTime()) < 15
end

local function asPct(v)
	if not v then return nil end
	return (v > 1) and v or (v * 100)
end

local function destNode(map, x, y, name)
	local c, wx, wy = world(map, x, y)
	if not c then return nil end
	return { name = name or "destination", kind = "target", c = c, wx = wx, wy = wy, map = map, x = x, y = y, out = {} }
end

local function gotoStep(map, x, y, text)
	return { goals = { { t = "goto", map = map, x = asPct(x), y = asPct(y), text = text } } }
end

local function taxiList()
	local list = {}
	for _, t in ipairs(data.taxi or {}) do
		local id, map, x, y, fac, name = t[1], t[5], t[6], t[7], t[8], t[9]
		if factionOK(fac) and known[id] then
			local n = destNode(map, x, y, name)
			if n then n.taxi, n.kind = id, "taxi"; list[#list + 1] = n end
		end
	end
	return list
end

local function placeFaction(map, x, y)
	local best, bd
	for _, t in ipairs(data.taxi or {}) do
		if t[5] == map then
			local a = destNode(map, x, y, "a")
			local b = destNode(t[5], t[6], t[7], "b")
			local d
			if a and b and a.c == b.c then
				local dx, dy = a.wx - b.wx, a.wy - b.wy
				d = math.sqrt(dx * dx + dy * dy)
			end
			if d and (not bd or d < bd) then bd, best = d, t[8] end
		end
	end
	return best
end

function NG:TravelChoicesTo(map, x, y, title)
	local out = {}
	if not (map and x and y and load()) then return out end
	known = knownSet()
	local from = playerNode()
	local dest = destNode(map, x, y, title)
	if not (from and dest) then return out end
	local name = title or "the destination"
	local direct = walk(from, dest)
	local finish = gotoStep(map, x, y, name)

	out[#out + 1] = {
		key = "walk", title = "Go directly",
		detail = direct and fmt(direct) or nil,
		steps = { finish },
	}

	if stoneReady() then
		local inn = bindInn()
		if inn then
			local innNode = destNode(inn.map, inn.x, inn.y, inn.names and inn.names[1])
			local via = innNode and walk(innNode, dest)
			if via and direct and via < direct then
				local innName = (inn.names and inn.names[1]) or "your inn"
				out[#out + 1] = {
					key = "hearth", title = "Hearth to " .. innName,
					detail = fmt(via + 12),
					steps = { gotoStep(inn.map, inn.x, inn.y, "Hearth to " .. innName), finish },
				}
			end
		end
	end

	local taxis = taxiList()
	local best
	for _, na in ipairs(taxis) do
		local w1 = walk(from, na)
		if w1 then
			local hops = flightAdj[na.taxi]
			if hops then
				for _, nb in ipairs(taxis) do
					if nb.taxi ~= na.taxi and hops[nb.taxi] then
						local w2 = walk(nb, dest)
						if w2 then
							local cost = w1 + hops[nb.taxi] + HOP + w2
							if not best or cost < best.cost then
								best = { cost = cost, na = na, nb = nb, w1 = w1, w2 = w2 }
							end
						end
					end
				end
			end
		end
	end
	if best and (not direct or direct - best.cost >= 30) then
		out[#out + 1] = {
			key = "fly", title = "Fly: " .. best.na.name .. " to " .. best.nb.name,
			detail = fmt(best.cost),
			steps = {
				gotoStep(best.na.map, best.na.x, best.na.y, "Go to the flight master at " .. best.na.name),
				gotoStep(best.nb.map, best.nb.x, best.nb.y, "Fly to " .. best.nb.name),
				finish,
			},
		}
	end

	local nearest, nd
	for _, inn in ipairs(data.inns or {}) do
		local fac = placeFaction(inn.map, inn.x, inn.y)
		if factionOK(fac) then
			local n = destNode(inn.map, inn.x, inn.y, inn.names and inn.names[1])
			local d = n and walk(from, n)
			local toDest = n and walk(n, dest)
			-- Skip inns we cannot reach, inns at the destination, and the one you are already at.
			if d and toDest and d >= 15 and toDest >= 15 and (not nd or d < nd) then
				nearest, nd = inn, d
			end
		end
	end
	if nearest then
		local innName = (nearest.names and nearest.names[1]) or "the inn"
		-- Do not repeat the bind inn when hearth is already a choice.
		local bind = bindInn()
		local sameBind = bind and bind.map == nearest.map and math.abs((bind.x or 0) - (nearest.x or 0)) < 0.2
		local hasHearth = false
		for _, c in ipairs(out) do if c.key == "hearth" then hasHearth = true end end
		if not (hasHearth and sameBind) then
			out[#out + 1] = {
				key = "inn", title = "Nearest inn: " .. innName,
				detail = fmt(nd),
				steps = { gotoStep(nearest.map, nearest.x, nearest.y, "Go to the inn at " .. innName), finish },
			}
		end
	end
	return out
end


-- Flight paths: learned from the flight map when you open it.
local slotNode, currentNode = {}, nil
local function onTaxi()
	if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes) then return end
	local set = knownSet()
	local mapID = GetTaxiMapID and GetTaxiMapID()
	slotNode, currentNode = {}, nil
	local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID or 947)
	if not (ok and type(list) == "table") then return end
	for _, n in ipairs(list) do
		if n.nodeID and n.slotIndex then slotNode[n.slotIndex] = n.nodeID end
		if n.state == 0 or n.state == 1 then set[n.nodeID] = true end
		if n.state == 0 then currentNode = n.nodeID end
	end
end

-- Flight time for the flight you just took: the client's own per-hop times, shortest chain.
local flightETA
local function flightTime(a, b)
	if not (load() and a and b) then return nil end
	local dist, done = { [a] = 0 }, {}
	while true do
		local u, best
		for n, d in pairs(dist) do if not done[n] and (not best or d < best) then u, best = n, d end end
		if not u then return nil end
		if u == b then return best end
		done[u] = true
		for v, s in pairs(flightAdj[u] or {}) do
			local d = best + s + HOP
			if not dist[v] or d < dist[v] then dist[v] = d end
		end
	end
end

function NG:FlightETA() return flightETA end
function NG:FlightTime(a, b)
	local t = flightTime(a, b)
	return t and (t - HOP) or nil
end
function NG:TravelData() return load() and data or nil end
function NG:KnownFlightSet() return knownSet() end

NG:AddModule("Travel", function()
	NG:On("TAXIMAP_OPENED", onTaxi)
	if hooksecurefunc and TakeTaxiNode then
		hooksecurefunc("TakeTaxiNode", function(slot)
			flightETA = nil
			local dest = slotNode[slot]
			local t = flightTime(currentNode, dest)
			if t then flightETA = { start = GetTime(), seconds = t - HOP } end
		end)
	end
	-- Keep the guide's own point; the router decides where the arrow goes.
	local set, clear = NG.SetStepWaypoint, NG.ClearStepWaypoint
	NG.SetStepWaypoint = function(self, ...)
		set(self, ...)
		realTarget, redirected = self.guideWaypoint, false
		self:ComputeTravel()
	end
	NG.ClearStepWaypoint = function(self, ...)
		clear(self, ...)
		realTarget, redirected, route = nil, false, nil
		apply()
	end
	local function later() C_Timer.After(1, function() NG:ComputeTravel() end) end
	NG:On("ZONE_CHANGED_NEW_AREA", later)
	NG:On("PLAYER_CONTROL_GAINED", function()
		flightETA = nil
		later()
	end)
	NG:On("HEARTHSTONE_BOUND", later)
	C_Timer.NewTicker(8, function()
		if realTarget and NG:Get("travelRouter") and not NG:IsSuppressed() then NG:ComputeTravel() end
	end)
	NG:Watch({ "travelRouter", "travelArrow", "travelFlights", "travelShips", "travelHearth", "travelTracker" }, function()
		NG:ComputeTravel()
	end)
end)
