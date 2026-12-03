
























































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav
local L = ns.L

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall
local sqrt, floor, huge = math.sqrt, math.floor, math.huge
local format, lower = string.format, string.lower

local Travel = { version = 0, dataVersion = 0, zoneOfPoint = {}, dockChain = {} }
Nav.travel = Travel

ns.RegisterDefaults("nav", { travel = true, detourCaption = false })

local RUN_SPEED = 7
local MIN_SPEED, MAX_SPEED = 4, 14
local WALK_DETOUR = 1.25
Travel.WALK_DETOUR = WALK_DETOUR
Travel.walkSpeed = RUN_SPEED
Travel.walked = { places = {} }
local HEARTH_ITEM = 6948









local HEARTH_SECONDS = 15
local HEARTH_MARGIN = 120
local HEARTH_MIN_TRIP = 180
Nav.HEARTH_SECONDS, Nav.HEARTH_MARGIN, Nav.HEARTH_MIN_TRIP = HEARTH_SECONDS, HEARTH_MARGIN, HEARTH_MIN_TRIP






local TELEPORT_MARGIN, TELEPORT_SHARE = 60, 0.2
Travel.TELEPORT_MARGIN, Travel.TELEPORT_SHARE = TELEPORT_MARGIN, TELEPORT_SHARE
local GCD = 1.5
local REACH = 12
local SKIP_WALK = 15
local BOARD = 60
local LEAVE = 90
local DOCK_ARRIVE = 120
local LIFT_LEAVE = 30
local DECK_DZ = 3
function Travel.ObservedFloor(c)
	local C = ns.Compat
	if C and C.GetPlayerUnitPosition then
		local _, _, z, map = C.GetPlayerUnitPosition()
		if map == c then return z end
	end
end
local BIND_MATCH = 60
local REPLAN_AFTER, REPLAN_MOVED = 30, 50
local LEARN_FP = 60
Travel.LEARN_FP = LEARN_FP






local nearWalk = { CROSS = 400, SLACK = 1.5, PAD = 100 }
nearWalk.HOLD = nearWalk.CROSS * nearWalk.SLACK + nearWalk.PAD





local taxi, taxiList, flights = {}, {}, {}
local taxiByName
local npcClass = {}


Travel.npcSide = {}
local transports, inns, innByName, innByNpc, portals = {}, {}, {}, {}, {}
local pathC, pathX, pathY, pathAdj, pathMap = {}, {}, {}, {}, {}
local pathCount = 0


local zoneInfo, wildZone, covered = {}, {}, {}
local crossEnds, crossIds = {}, {}
local openPair = {}
local chains = {}
local areasIn = {}
local pathZone, zoneVersion = {}, 0



Travel.places, Travel.seen = {}, {}


local function shortName(name)
	return name:match("^([^,]+),") or name:match("^(.-)\239\188\140") or name
end


local function point(name, c, wx, wy, map, x, y, f, area)
	return { name = name, c = c, wx = wx, wy = wy, map = map, x = x, y = y, f = f, area = area }
end




function Travel.PlaceName(p)
	if type(p) ~= "table" then return nil end
	local N = ns.Names
	return (N and p.area and N.Area(p.area)) or p.name
end

function Travel.TaxiName(node, short)
	if type(node) ~= "table" then return nil end
	local N = ns.Names
	local name = N and node.id and N.Taxi(node.id)
	if name then return short and shortName(name) or name end
	return short and node.short or node.name
end

local function spellName(spell, english)
	local N = ns.Names
	return (N and spell and N.Spell(spell)) or english
end





local function withBoard(e, b)
	if type(b) == "number" then
		e.z = b
	elseif type(b) == "table" and type(b.wx) == "number" and type(b.wy) == "number" then
		local p = point(e.name, e.c, b.wx, b.wy, e.map, nil, nil, nil, e.area)
		p.z = b.z
		e.board = p
	end
	return e
end




function Travel.IsEnd(p, c, wx, wy)
	return p ~= nil and p.c == c and math.abs(p.wx - wx) < .05 and math.abs(p.wy - wy) < .05
end
function Travel.CuratedEnd(c, wx, wy)
	local at = Travel.IsEnd
	for _, n in ipairs(taxiList) do
		if at(n, c, wx, wy) then return true end
	end
	for pass = 1, 2 do
		for _, t in ipairs(pass == 1 and transports or portals) do
			if at(t.a, c, wx, wy) or at(t.b, c, wx, wy) or at(t.a.board, c, wx, wy) or at(t.b.board, c, wx, wy) then return true end
		end
	end
	return false
end

local function clearData()
	taxi, taxiList, flights, npcClass, Travel.npcSide = {}, {}, {}, {}, {}
	taxiByName, Travel.taxiByTown = nil, nil
	transports, inns, innByName, innByNpc, portals = {}, {}, {}, {}, {}
	pathC, pathX, pathY, pathAdj, pathMap = {}, {}, {}, {}, {}
	pathCount = 0
	zoneInfo, wildZone, covered = {}, {}, {}
	crossEnds, crossIds, openPair, chains, areasIn = {}, {}, {}, {}, {}
	Travel.places = {}
	pathZone, zoneVersion = {}, zoneVersion + 1
	Travel.zoneOfPoint, Travel.dockChain = {}, {}
end


function Nav.RegisterTravelData(d, replace)
	if type(d) ~= "table" then return end
	Travel.dataVersion = Travel.dataVersion + 1
	if replace then clearData() end
	Travel.build = d.build
	if d.taxi and #d.taxi > 0 then taxiByName, Travel.taxiByTown = nil, nil end
	for _, t in ipairs(d.taxi or {}) do


		local node = point(t[9], t[2], t[3], t[4], t[5], t[6], t[7], t[11] ~= "l" and "e" or nil)
		node.id, node.faction, node.short = t[1], t[8], shortName(t[9])


		node.class = t[10]
		if t[10] and t[12] then npcClass[t[12]] = t[10] end
		if t[12] then Travel.npcSide[t[12]] = t[8] end
		taxi[node.id] = node
		taxiList[#taxiList + 1] = node
	end

	for id, z in pairs(d.taxiZ or {}) do
		local node = taxi[id]
		if node and type(z) == "number" then node.z = z end
	end
	local fl = d.flights or {}
	for i = 1, #fl - 2, 3 do
		local from = fl[i]
		local list = flights[from]
		if not list then
			list = {}
			flights[from] = list
		end
		list[#list + 1] = fl[i + 1]
		list[#list + 1] = fl[i + 2]
	end
	for _, t in ipairs(d.transports or {}) do
		local a, b = t.a, t.b
		transports[#transports + 1] = {
			id = t.id, kind = t.kind, faction = t.faction,
			a = withBoard(point(a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8] or "e", a[9]), a[10]),
			b = withBoard(point(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] or "e", b[9]), b[10]),
			ab = t.ab, ba = t.ba, waitA = t.waitA, waitB = t.waitB,
		}
	end



	for _, t in ipairs(d.portals or {}) do
		local a, b = t.a, t.b
		if type(a) == "table" and type(b) == "table" then
			portals[#portals + 1] = {
				id = t.id, kind = "portal", name = t.name, area = t.area, faction = t.faction or 3, race = t.race, seconds = t.seconds or 5, item = t.item, npc = t.npc,
				a = withBoard(point(a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8] or "e", a[9]), a[10]),
				b = withBoard(point(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] or "e", b[9]), b[10]),
			}
		end
	end
	for _, t in ipairs(d.inns or {}) do
		local inn = point(t.names[1], t.c, t.wx, t.wy, t.map, t.x, t.y, t.f)
		inn.npc, inn.names, inn.area = t.npc, t.names, t.area
		inns[#inns + 1] = inn
		innByNpc[inn.npc] = inn
		for _, name in ipairs(t.names) do innByName[lower(name)] = inn end
	end
end



function Nav.AddTravelPaths(chunk)
	if type(chunk) ~= "table" then return end
	Travel.dataVersion = Travel.dataVersion + 1
	local nodes = chunk.nodes
	if nodes then
		for i = 1, #nodes - 4, 5 do
			pathCount = pathCount + 1
			pathC[pathCount], pathX[pathCount], pathY[pathCount] = nodes[i], nodes[i + 1], nodes[i + 2]
			pathMap[pathCount] = nodes[i + 4]
		end
	end
	local edges = chunk.edges
	if edges then
		for i = 1, #edges - 2, 3 do
			local a, b, yards = edges[i], edges[i + 1], edges[i + 2]
			local la, lb = pathAdj[a] or {}, pathAdj[b] or {}
			pathAdj[a], pathAdj[b] = la, lb
			la[#la + 1], la[#la + 2] = b, yards
			lb[#lb + 1], lb[#lb + 2] = a, yards
		end
	end
end



















function Nav.RegisterCrossings(d)
	if type(d) ~= "table" then return end
	Travel.dataVersion = Travel.dataVersion + 1
	for map, z in pairs(d.zones or {}) do
		if type(z) == "table" then zoneInfo[map] = z end
	end
	for _, map in ipairs(d.wild or {}) do wildZone[map] = true end
	local touched = {}
	local function node(e)
		touched[e.c] = true
		return { map = e.map, c = e.c, wx = e.wx, wy = e.wy, z = type(e.z) == "number" and e.z or nil, r = e.r or REACH }
	end
	for _, e in ipairs(d.crossings or {}) do
		if type(e) == "table" and e.a and e.b and not crossIds[e.id or e] then
			crossIds[e.id or e] = true
			local a, b = node(e.a), node(e.b)
			a.partner, b.partner, a.caption, b.caption = b, a, e.ab, e.ba
			a.id, b.id, a.side, b.side = e.id, e.id, "a", "b"
			b.noCross = e.oneWay and true or nil
			crossEnds[#crossEnds + 1] = a
			crossEnds[#crossEnds + 1] = b
		end
	end
	local open = d.open or {}
	for i = 1, #open - 2, 3 do
		local a, b = open[i], open[i + 1]
		openPair[a] = openPair[a] or {}
		openPair[a][b] = true
		if open[i + 2] ~= 1 then
			openPair[b] = openPair[b] or {}
			openPair[b][a] = true
		end
		local z = zoneInfo[a]
		if z then touched[z.c] = true end
	end
	for _, ch in ipairs(d.chains or {}) do
		if type(ch) == "table" and type(ch.nodes) == "table" and #ch.nodes >= 2 and not crossIds[ch.id or ch] then
			crossIds[ch.id or ch] = true
			local chain = { id = ch.id, name = ch.name, open = ch.open == "both" and "both" or "mouth", nodes = {} }
			for k, e in ipairs(ch.nodes) do
				local n = node(e)
				n.caption, n.back, n.chain, n.idx, n.alone = e.caption, e.back, chain, k, e.alone == true or nil
				chain.nodes[k] = n
			end
			chains[#chains + 1] = chain
		end
	end
	for _, a in ipairs(d.areas or {}) do
		if type(a) == "table" and type(a.id) == "string" and a.map and a.c and a.top and a.bottom and a.left and a.right
			and not crossIds[a.id] then
			crossIds[a.id], touched[a.c] = true, true
			local list = areasIn[a.map] or {}
			areasIn[a.map] = list
			local e = { id = a.id, c = a.c, top = a.top, bottom = a.bottom, left = a.left, right = a.right }
			if type(a.zmin) == "number" and type(a.zmax) == "number" then
				e.zmin, e.zmax, e.subzone = a.zmin, a.zmax, a.subzone
				Travel.places[a.id] = e
			end
			list[#list + 1] = e
		end
	end
	if d.complete then
		for c in pairs(touched) do covered[c] = true end
	end
	pathZone, zoneVersion = {}, zoneVersion + 1
	Travel.zoneOfPoint, Travel.dockChain = {}, {}
	Travel.version = Travel.version + 1
end


function Travel.CrossingCounts()
	local list = {}
	for c in pairs(covered) do list[#list + 1] = c end
	table.sort(list)
	local pairsN = 0
	for a, to in pairs(openPair) do
		for b in pairs(to) do
			if a < b or not (openPair[b] and openPair[b][a]) then pairsN = pairsN + 1 end
		end
	end
	return list, #crossEnds / 2, pairsN, #chains
end

function Travel.Counts()
	return #taxiList, #transports, #inns, pathCount
end











function Nav.GetTravelData()
	return { taxi = taxiList, taxiById = taxi, flights = flights, transports = transports, inns = inns, portals = portals, build = Travel.build }
end



function Nav.GetTaxiNode(id)
	return id and taxi[id] or nil
end



function Nav.TaxiNpcClass(npc)
	return npc and npcClass[npc] or nil
end



function Nav.TaxiNpcSide(npc)
	return npc and Travel.npcSide[npc] or nil
end






























































































local function allowed(mask, faction, class, race)
	if class or race then
		local C = ns.Compat
		local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
		if not info or (class and info.class ~= class) or (race and info.race ~= race) then return false end
	end
	return mask == 3 or (faction ~= 0 and mask == faction)
end

function Travel.FlightLegSeconds(yards)
	return yards / 30 + 2
end



function Travel.FlightTimes(from, faction, known, to)
	local useKnown = type(known) == "table" and next(known) ~= nil
	local dist, done = { [from] = 0 }, {}
	while true do
		local u, best = nil, huge
		for id, seconds in pairs(dist) do
			if not done[id] and seconds < best then u, best = id, seconds end
		end
		if not u or u == to then return dist end
		done[u] = true
		local legs = flights[u]
		if legs then
			for i = 1, #legs - 1, 2 do
				local v = legs[i]
				local node = taxi[v]
				if node and not done[v] and allowed(node.faction, faction)
					and (not useKnown or known[v] or v == to) then
					local seconds = best + Travel.FlightLegSeconds(legs[i + 1])
					if not dist[v] or seconds < dist[v] then dist[v] = seconds end
				end
			end
		end
	end
end

local function yards(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 then return huge end
	local dx, dy = x2 - x1, y2 - y1
	return sqrt(dx * dx + dy * dy)
end





















local INNER_MAX = 1500

local function inner(z, o)
	local zl, zr, zt, zb = z.left, z.right, z.top, z.bottom
	local ol, orr, ot, ob = o.left, o.right, o.top, o.bottom
	if not (zl and zr and zt and zb and ol and orr and ot and ob) then return true end
	if zl > zr then zl, zr = zr, zl end
	if zt > zb then zt, zb = zb, zt end
	if zr - zl <= INNER_MAX and zb - zt <= INNER_MAX then return true end
	if ol > orr then ol, orr = orr, ol end
	if ot > ob then ot, ob = ob, ot end
	return zl >= ol and zr <= orr and zt >= ot and zb <= ob
end
local function mapZoneOf(map, c, wx, wy, target)
	if map then
		local z = zoneInfo[map]
		if z and z.c == c then
			if not target then return map end
			local D = Nav.danger
			local at = D and D.ZoneAt and D.ZoneAt(c, wx, wy)
			local o = at and at ~= map and zoneInfo[at]
			if not o or o.c ~= c or inner(z, o) or not Travel.InBox(o, wx, wy) then return map end
			return at
		end
		if wildZone[map] then return nil end
	end
	local D = Nav.danger
	local at = D and D.ZoneAt and D.ZoneAt(c, wx, wy)
	if at then
		local z = zoneInfo[at]
		if z and z.c == c then return at end
		if wildZone[at] then return nil end
	end
	local best, area
	for m, z in pairs(zoneInfo) do
		if z.c == c then
			local h, w = z.bottom - z.top, z.right - z.left
			if h ~= 0 and w ~= 0 then
				local fy, fx = (wx - z.top) / h, (wy - z.left) / w
				if fx >= 0 and fx <= 1 and fy >= 0 and fy <= 1 then
					local a = h * w
					if a < 0 then a = -a end
					if not area or a < area or (a == area and m < best) then best, area = m, a end
				end
			end
		end
	end
	return best
end



function Travel.InBox(a, wx, wy)
	local t, b, l, r = a.top, a.bottom, a.left, a.right
	if t > b then t, b = b, t end
	if l > r then l, r = r, l end
	return wx >= t and wx <= b and wy >= l and wy <= r
end








Travel.LIFT_FOOTPRINT = 400
Travel.LIFT_CITIES = {
	{ map = 1456, ground = 1412, c = 1, middle = 102, above = true, shafts = { -1032.7, -38.8, -1297.3, 187.5 } },
	{ map = 1458, ground = 1420, c = 0, middle = 7.45, above = false, shafts = { 1595.3, 188.6, 1544.2, 240.8, 1596.2, 291.8 } },
}

function Travel.LiftSide(c, wx, wy, z)
	if type(z) ~= "number" or not (c and wx and wy) then return nil end
	local r2 = Travel.LIFT_FOOTPRINT * Travel.LIFT_FOOTPRINT
	for _, city in ipairs(Travel.LIFT_CITIES) do
		if city.c == c then
			local s = city.shafts
			for i = 1, #s - 1, 2 do
				local dx, dy = wx - s[i], wy - s[i + 1]
				if dx * dx + dy * dy <= r2 then
					if (z > city.middle) == city.above then return city.map end
					return city.ground
				end
			end
		end
	end
	return nil
end

function Travel.ZoneOf(map, c, wx, wy, target, z, area, sideZ)
	local zone = mapZoneOf(map, c, wx, wy, target)
	if sideZ == nil then sideZ = z end
	local side = zone and Travel.LiftSide(c, wx, wy, sideZ or nil)
	if side and zoneInfo[side] then zone = side end
	local list = zone and areasIn[zone]
	if list then
		for _, a in ipairs(list) do
			if a.c == c and Travel.InBox(a, wx, wy) then
				if not a.zmin or (z and z >= a.zmin and z <= a.zmax) then return a.id end
				if not z and a.subzone and (target or area == a.subzone) then return a.id end
			end
		end
	end
	return zone
end




function Nav.ZoneMiddle(map)
	local z = map and zoneInfo[map]
	if not (z and z.c and z.top and z.bottom and z.left and z.right) then return nil end
	return z.c, (z.top + z.bottom) / 2, (z.left + z.right) / 2
end

local function pathZoneOf(i)
	local z = pathZone[i]
	if z == nil then
		z = Travel.ZoneOf(pathMap[i], pathC[i], pathX[i], pathY[i]) or false
		pathZone[i] = z
	end
	return z or nil
end


local function zonesWalk(a, b)
	if a == nil or b == nil or a == b then return true end
	local o = openPair[a]
	return o ~= nil and o[b] == true
end

local function zoneName(map)
	local C = ns.Compat
	local name = C and C.GetMapName and C.GetMapName(map)
	if name then return name end
	local z = zoneInfo[map]
	return z and z.name or tostring(map)
end








local function onEvery(floors, h)
	if not floors or not floors[1] then return false end
	local near = false
	for _, f in ipairs(floors) do
		if h - f > 20 then return false end
		if f - h <= 20 then near = true end
	end
	return near
end
local function insideChain(c, wx, wy, z, loose, floors)
	local CAPTURE, CAPTURE_MIN = 2, 30
	local best, bestD
	for _, ch in ipairs(chains) do
		local nodes = ch.nodes
		local last = ch.open == "both" and #nodes - 1 or #nodes
		for k = 2, last do
			local nd = nodes[k]

			if nd.c == c and (not nd.z or (z and z - nd.z <= 20 and nd.z - z <= 20) or (z == nil and (loose or nd.alone or onEvery(floors, nd.z)))) then
				local d = yards(c, wx, wy, nd.c, nd.wx, nd.wy)
				local cap = nd.r * CAPTURE
				if cap < CAPTURE_MIN then cap = CAPTURE_MIN end
				if d <= cap and (not bestD or d < bestD) then best, bestD = nd, d end
			end
		end
	end
	return best
end





local function crossCaption(e, ride)
	return e.caption or format(ride and L["Ride to %s"] or L["Walk to %s"], zoneName(e.partner.map))
end





local WALK_TO = {
	boat = L["Walk to the boat"],
	zeppelin = L["Walk to the zeppelin tower"],
	airship = L["Walk to the airship dock"],
	tram = L["Walk to the Deeprun Tram"],
	portal = L["Walk to the portal"],
}
Travel.RIDE_TO = {
	boat = L["Ride to the boat"],
	zeppelin = L["Ride to the zeppelin tower"],
	airship = L["Ride to the airship dock"],
	tram = L["Ride to the Deeprun Tram"],
	portal = L["Ride to the portal"],
}
local TAKE = {
	boat = L["Take the boat to %s"],
	zeppelin = L["Take the zeppelin to %s"],
	airship = L["Take the airship to %s"],
	tram = L["Take the tram to %s"],
	portal = L["Take the portal to %s"],
}

Travel.RIDING = {
	boat = L["Riding the boat to %s"],
	zeppelin = L["Riding the zeppelin to %s"],
	airship = L["Riding the airship to %s"],
	tram = L["Riding the tram to %s"],
}







local planScratch = { busy = false, n = 0, paths = 0, vc = {}, vx = {}, vy = {}, vkind = {}, vref = {}, vzone = {}, pathV = {},
	dist = {}, tm = {}, prev = {}, via = {}, done = {}, wflags = {}, stranded = {}, onFoot = {}, hk = {}, hv = {}, tw = {}, ty = {}, nw = {} }

local function planBody(p, S)

	local LINK_YARDS, MAX_LINKS = 150, 3
	local MAX_PATH_VERTICES = 1500
	local MAX_POPS = 20000
	local MAX_MS = 40
	local START, TARGET, TAXI, DOCK, INN, PATH, CROSS, CHAIN, DARK = 1, 2, 3, 4, 5, 6, 7, 8, 9
	local WALK, FLY, RIDE, HEARTH = 1, 2, 3, 4


	local clock = p.work or debugprofilestop
	local t0 = clock and clock()
	local tg = p.target
	local speed = p.speed or RUN_SPEED
	local walkRate = WALK_DETOUR / speed
	local faction = p.faction or 0
	local known = p.known or {}
	local zoned = next(covered) ~= nil
	local walkOnly = p.walkOnly


	local ride = not walkOnly and ns.CanRide and ns.CanRide() or false


	local vc, vx, vy, vkind, vref, vzone
	if S then
		vc, vx, vy, vkind, vref, vzone = S.vc, S.vx, S.vy, S.vkind, S.vref, S.vzone



		local tm, prev, via, done, wflags, stranded, onFoot, tw, ty, nw = S.tm, S.prev, S.via, S.done, S.wflags, S.stranded, S.onFoot, S.tw, S.ty, S.nw
		for i = 1, S.n do
			vref[i], vzone[i], stranded[i], onFoot[i], tw[i], ty[i], nw[i] = nil, nil, nil, nil, nil, nil, nil
		end
		for i = 1, 2 * S.n do
			tm[i], prev[i], via[i], done[i], wflags[i] = nil, nil, nil, nil, nil
		end
	else
		vc, vx, vy, vkind, vref, vzone = {}, {}, {}, {}, {}, {}
	end
	local n = 0




	local zoneMemo = Travel.zoneOfPoint
	local function add(kind, c, wx, wy, ref, map, key, zone)
		if p.work then p.work() end
		n = n + 1
		vc[n], vx[n], vy[n], vkind[n], vref[n] = c, wx, wy, kind, ref
		if covered[c] then
			if zone == nil then
				zone = key and zoneMemo[key]
				if zone == nil then
					zone = Travel.ZoneOf(map, c, wx, wy, nil, key and key.z, key and key.area) or false
					local info = key and map and zoneInfo[map]
					if info and info.c == c then zoneMemo[key] = zone end
				end
			end
			vzone[n] = zone or nil
		end
		return n
	end

	local startZone = covered[p.c] and (p.place or Travel.ZoneOf(p.map, p.c, p.wx, p.wy, nil, p.z, nil, p.clientZ or false) or false)
	add(START, p.c, p.wx, p.wy, nil, p.map, nil, startZone)


	add(TARGET, tg.c, tg.wx, tg.wy, tg, tg.map, nil, covered[tg.c] and (Travel.ZoneOf(tg.map, tg.c, tg.wx, tg.wy, true, tg.z) or false) or nil)







	local taxiV, learnV, maybeV = {}, {}, {}
	local skip, maybe, seen, level = p.skip, p.maybe, p.seen, p.level
	for _, node in ipairs((walkOnly or p.noFlights) and {} or taxiList) do
		if skip and (skip.taxi[node.id] or (skip.behind and skip.behind[node.id]
			and yards(p.c, p.wx, p.wy, node.c, node.wx, node.wy) > Travel.LEARN_FP)) then

		elseif not allowed(node.faction, faction, node.class) then

		elseif known[node.id] or node.class then
			taxiV[node.id] = add(TAXI, node.c, node.wx, node.wy, node, node.map, node)
		elseif node.c ~= p.c and node.c ~= tg.c then

		elseif maybe and seen and maybe(node, seen, level) then
			local v = add(TAXI, node.c, node.wx, node.wy, node, node.map, node)
			taxiV[node.id], maybeV[v] = v, true
		else
			learnV[add(TAXI, node.c, node.wx, node.wy, node, node.map, node)] = true
		end
	end
	local boarding = p.liveTaxi and not walkOnly and not p.noFlights and Travel.BoardingAt(p.c, p.wx, p.wy, p.z, faction)
	if boarding and not taxiV[boarding.node.id] then boarding = nil end
	local rideTo, rideCost, dockEnd, dockOf, dockSide, portalV = {}, {}, {}, {}, {}, {}
	for _, t in ipairs(walkOnly and {} or transports) do
		if allowed(t.faction, faction) and not (skip and skip.transports[t]) then

			local da, db = t.a.board or t.a, t.b.board or t.b
			local va = add(DOCK, da.c, da.wx, da.wy, t, da.map, da)
			local vb = add(DOCK, db.c, db.wx, db.wy, t, db.map, db)
			rideTo[va], rideTo[vb] = vb, va
			rideCost[va], rideCost[vb] = t.waitA + t.ab, t.waitB + t.ba
			dockEnd[va], dockEnd[vb] = da, db
			dockOf[va], dockOf[vb] = t, t
			dockSide[va], dockSide[vb] = "a", "b"
		end
	end

	for _, t in ipairs(walkOnly and {} or portals) do
		if allowed(t.faction, faction, nil, t.race) and not (t.item and not (p.items and p.items[t.item])) and not (skip and skip.transports[t]) then
			local va = add(DOCK, t.a.c, t.a.wx, t.a.wy, t, t.a.map, t.a)
			local vb = add(DOCK, t.b.c, t.b.wx, t.b.wy, t, t.b.map, t.b)
			rideTo[va], rideCost[va] = vb, t.seconds
			dockEnd[va], dockEnd[vb] = t.a, t.b
			dockOf[va], dockOf[vb] = t, t
			dockSide[va], dockSide[vb] = "a", "b"
			portalV[va], portalV[vb] = true, true
		end
	end
	local departure = p.departure
	local innV = not walkOnly and not p.noHearth and not p.noStone and p.hearth and add(INN, p.hearth.c, p.hearth.wx, p.hearth.wy, p.hearth, p.hearth.map, p.hearth)










	local teleV, bindV, tie = {}, {}, {}
	for _, e in ipairs(walkOnly and {} or p.teleports or {}) do
		local to = e.to
		if e.bind then
			to = not p.noHearth and p.hearth
			if to and to.c and to.wx and to.wy and not (skip and skip.spells[e.spell]) then
				local v = add(INN, to.c, to.wx, to.wy, to, to.map, to)
				bindV[v] = e
				if p.hearthLength and e.length then
					tie[innV or 0], tie[v] = p.hearthLength / 3600, e.length / 3600
				else
					tie[v] = 0.5
				end
			end
		elseif to and to.c and to.wx and to.wy and not (skip and skip.spells[e.spell])
			and not (p.map and to.map == p.map) then

			teleV[add(INN, to.c, to.wx, to.wy, to, to.map, to)] = e
		end
	end

	local crossV, chainV = {}, {}
	if zoned then
		for _, e in ipairs(crossEnds) do
			if covered[e.c] then crossV[e] = add(CROSS, e.c, e.wx, e.wy, e, e.map, e) end
		end
		for _, ch in ipairs(chains) do
			local nodes = ch.nodes
			for k, nd in ipairs(nodes) do
				if covered[nd.c] then
					local mouth = k == 1 or (k == #nodes and ch.open == "both")
					chainV[nd] = add(mouth and CHAIN or DARK, nd.c, nd.wx, nd.wy, nd, nd.map, nd)
				end
			end
		end
	end
	local keys = n
	local pathV = S and S.pathV or {}
	for i = 1, pathCount do
		if p.work and i % 32 == 0 then p.work() end
		local c = pathC[i]
		if (c == p.c or c == tg.c) and n - keys < MAX_PATH_VERTICES then
			pathV[i] = add(PATH, c, pathX[i], pathY[i], i)
			if covered[c] then vzone[n] = pathZoneOf(i) end
		else
			pathV[i] = nil
		end
	end
	if S then
		for i = pathCount + 1, S.paths do pathV[i] = nil end
		S.paths = pathCount
	end



	local startIn = zoned and covered[p.c] and not p.place and insideChain(p.c, p.wx, p.wy, p.z, nil, p.floors) or nil
	local targetIn = zoned and covered[tg.c] and not Travel.places[vzone[2]] and insideChain(tg.c, tg.wx, tg.wy, tg.z, true) or nil


	local extra = {}
	local onCross = {}
	local dockIn = {}
	local function link(u, v)
		if not (u and v) then return end
		local l = extra[u]
		if not l then
			l = {}
			extra[u] = l
		end
		l[#l + 1] = v
		l[#l + 1] = yards(vc[u], vx[u], vy[u], vc[v], vx[v], vy[v])
	end
	if zoned then
		for _, e in ipairs(crossEnds) do
			if crossV[e] and not e.noCross then link(crossV[e], crossV[e.partner]) end
		end





		if not startIn then
			local cross = skip and skip.cross





			if cross then
				for _, e in ipairs(crossEnds) do
					local f = e.partner
					if cross[e] == "through" and crossV[f] and vzone[crossV[f]] ~= nil
						and yards(p.c, p.wx, p.wy, f.c, f.wx, f.wy) < yards(e.c, e.wx, e.wy, f.c, f.wx, f.wy) then
						vzone[1] = vzone[crossV[f]]
					end
				end
			end



			local ON_CROSSING = 1.1
			for _, e in ipairs(crossEnds) do
				local f = e.partner
				local passed = cross and cross[e]
				if crossV[e] and crossV[f] and not e.noCross and (passed or (vzone[1] ~= nil and vzone[1] == vzone[crossV[e]])) then
					local span = yards(e.c, e.wx, e.wy, f.c, f.wx, f.wy)
					local toE = yards(p.c, p.wx, p.wy, e.c, e.wx, e.wy)
					local toF = yards(p.c, p.wx, p.wy, f.c, f.wx, f.wy)
					local on = toE > e.r and toF < span and toE + toF <= span * ON_CROSSING
					if on or (passed and toF < span) then
						link(1, crossV[f])
						onCross[crossV[f]] = true
					end
				end
			end
		end
		for _, ch in ipairs(chains) do
			local nodes = ch.nodes
			for k = 1, #nodes - 1 do
				local a, b = chainV[nodes[k]], chainV[nodes[k + 1]]
				link(a, b)
				link(b, a)
			end
		end
		local function near(nd, fn)
			local nodes = nd.chain.nodes
			fn(chainV[nd])
			if nodes[nd.idx - 1] then fn(chainV[nodes[nd.idx - 1]]) end
			if nodes[nd.idx + 1] then fn(chainV[nodes[nd.idx + 1]]) end
		end



		local function twins(nd, fn)
			for _, ch in ipairs(chains) do
				for _, o in ipairs(ch.nodes) do
					if o.c == nd.c and o.wx == nd.wx and o.wy == nd.wy and o.z == nd.z and chainV[o] then near(o, fn) end
				end
			end
		end

		if startIn and type(p.liveLeft) ~= "number" then twins(startIn, function(v) link(1, v) end) end
		if targetIn then twins(targetIn, function(v) link(v, 2) end) end
		if startIn and targetIn and startIn.chain == targetIn.chain then link(1, 2) end




		do
			local memo = Travel.dockChain
			for v in pairs(dockOf) do
				local e = dockEnd[v]
				local nd = memo[e]
				if nd == nil then
					nd = covered[vc[v]] and insideChain(vc[v], vx[v], vy[v], e.z, true) or false
					memo[e] = nd
				end
				if nd then
					dockIn[v] = true
					near(nd, function(u) link(u, v); link(v, u) end)
				end
			end
		end
	end

	local function sealed(v)
		return vkind[v] == DARK or (v == 1 and startIn ~= nil) or (v == 2 and targetIn ~= nil) or dockIn[v] == true
	end














	local tw, ty, nw, discounted
	if S then tw, ty, nw = S.tw, S.ty, S.nw else tw, ty, nw = {}, {}, {} end
	discounted = false
	if p.noDirect then nw[1] = true end
	local walkCost, places = p.walkCost, p.places
	if walkCost or places then
		for v = 1, keys do


			if v ~= 2 and vc[v] == tg.c and (not sealed(v) or v == 1) and not learnV[v] and not Travel.places[vzone[v]] then


				local ref = dockEnd[v] or vref[v]
				local z = ref and ref.z or (v == 1 and p.z or nil)
				if places then places[#places + 1] = { wx = vx[v], wy = vy[v], z = z, start = v == 1 or nil } end
				if walkCost then
					local cost, yd, checked = walkCost(vc[v], vx[v], vy[v], v == 1 and (startIn and "inside" or true), z)
					if type(cost) == "number" then
						local y = type(yd) == "number" and yd or cost
						if cost < y then
							discounted = true
							if p.timeWalks then cost = y end
						end
						tw[v], ty[v] = cost, y
					elseif cost == false and (portalV[v] or checked) then
						nw[v] = true
					end
				end
			end
		end
	end



	if startIn and type(p.liveLeft) == "number" then
		tw[1], ty[1], nw[1] = p.liveLeft, p.liveLeft, nil
	elseif not startIn and tw[1] == nil and not nw[1] and type(p.walkLeft) == "number" then





		local y, d = p.walkLeft, yards(vc[1], vx[1], vy[1], vc[2], vx[2], vy[2])
		if y < d then y = d end
		if y < huge then tw[1], ty[1] = y, y end
	end


	if p.walked then
		for _, w in ipairs(p.walked) do
			for v = 3, keys do
				if tw[v] == nil and not nw[v] and vc[v] == w.c and vx[v] == w.wx and vy[v] == w.wy then tw[v], ty[v] = w.yards, w.yards end
			end
		end
	end



	local links = {}
	if n > keys then
		local bv, bd = {}, {}
		for k = 1, keys do
			if not sealed(k) then
				local m = 0
				for v = keys + 1, n do
					if p.work and v % 32 == 0 then p.work() end
					local d = yards(vc[k], vx[k], vy[k], vc[v], vx[v], vy[v])
					if d <= LINK_YARDS then
						local pos = m + 1
						while pos > 1 and bd[pos - 1] > d do
							bv[pos], bd[pos] = bv[pos - 1], bd[pos - 1]
							pos = pos - 1
						end
						bv[pos], bd[pos] = v, d
						if m < MAX_LINKS then m = m + 1 end
					end
				end
				for i = 1, m do
					local bvi, bdi = bv[i], bd[i]
					local zk, zv = vzone[k], vzone[bvi]
					if zonesWalk(zk, zv) then
						local lk = links[k] or {}
						links[k] = lk
						lk[#lk + 1], lk[#lk + 2] = bvi, bdi
					end
					if zonesWalk(zv, zk) then
						local lv = links[bvi] or {}
						links[bvi] = lv
						lv[#lv + 1], lv[#lv + 2] = k, bdi
					end
				end
			end
		end
	end


	local byZone, free = {}, {}
	if zoned then
		for v = 2, keys do
			local c = vc[v]
			if covered[c] and vkind[v] ~= INN and not sealed(v) then
				local z = vzone[v]
				local list
				if z then
					list = byZone[z] or {}
					byZone[z] = list
				else
					list = free[c] or {}
					free[c] = list
				end
				list[#list + 1] = v
			end
		end
	end




















	local nearCross
	local nearProbe = type(p.nearProbe) == "table" and p.nearProbe or nil
	local nearReach = p.nearWalk or (nearProbe and nearProbe.reach)
	if type(nearReach) == "number" and zoned and not nw[1] and not sealed(1) and not sealed(2) and vc[1] == vc[2] and not zonesWalk(vzone[1], vzone[2])
		and zoneInfo[vzone[1]] and zoneInfo[vzone[2]] then
		local d = yards(vc[1], vx[1], vy[1], vc[2], vx[2], vy[2])
		if d < nearReach then nearCross = d * walkRate end
		for _, ch in ipairs(nearCross and chains or {}) do
			local a, b, low = false, false, nil
			for _, nd in ipairs(ch.nodes) do
				local z = chainV[nd] and vzone[chainV[nd]]
				if z == vzone[1] then a = true elseif z == vzone[2] then b = true end
				if nd.z and (not low or nd.z < low) then low = nd.z end
			end
			local above = low ~= nil and (p.z and p.z - low > 20 or (not p.z and p.floors and p.floors[1] and true or false))
			if above and not p.z then
				for _, f in ipairs(p.floors) do
					if f - low <= 20 then above = false end
				end
			end
			if a and b and not above then nearCross = nil end
		end
		if nearCross and not p.nearWalk then nearProbe.yards, nearCross = d, nil end
	end








	local dist, tm, prev, via, done, hk, hv, wflags
	if S then
		dist, tm, prev, via, done, hk, hv, wflags = S.dist, S.tm, S.prev, S.via, S.done, S.hk, S.hv, S.wflags
		S.n = n
	else
		dist, tm, prev, via, done, hk, hv, wflags = {}, {}, {}, {}, {}, {}, {}, {}
	end
	for i = 1, 2 * n do dist[i] = huge end
	dist[1], tm[1] = 0, 0
	local size = 0
	local function push(k, v)
		size = size + 1
		local i = size
		while i > 1 do
			local parent = floor(i / 2)
			if hk[parent] <= k then break end
			hk[i], hv[i] = hk[parent], hv[parent]
			i = parent
		end
		hk[i], hv[i] = k, v
	end
	local function pop()
		local v = hv[1]
		local k, last = hk[size], hv[size]
		hk[size], hv[size] = nil, nil
		size = size - 1
		if size > 0 then
			local i = 1
			while true do
				local child = i * 2
				if child > size then break end
				if child < size and hk[child + 1] < hk[child] then child = child + 1 end
				if hk[child] >= k then break end
				hk[i], hv[i] = hk[child], hv[child]
				i = child
			end
			hk[i], hv[i] = k, last
		end
		return v
	end


















	local stranded, onFoot = S and S.stranded or {}, S and S.onFoot or {}
	local along, cur, curU, curF = false, 1, 1, 0



	local function passes(v)
		local s = cur
		while s do
			if (s - 1) % n + 1 == v then return true end
			s = prev[s]
		end
		return false
	end
	local function relax(v, d, t, how)
		if d >= dist[v] then return end
		local s = v
		if how == WALK then
			s = v + n
			if d >= dist[s] then return end
			wflags[s] = ((nw[curU] or curF % 2 == 1) and 1 or 0) + (along and 0 or 2)
		elseif dist[v + n] <= d and passes(v) then
			return
		end
		dist[s], tm[s], prev[s], via[s] = d, t, cur, how
		push(d, s)
	end



	local hooks = p.walkHooks
	if hooks and #hooks == 0 then hooks = nil end
	local hookWalk = hooks and { from = {}, to = {} }
	local function walk(u, v, cost, secs, du, tu)
		if p.work then p.work() end
		if not hooks and (du + cost >= dist[v + n] or du + cost >= dist[v]) then return end
		if vc[u] ~= vc[v] then return end
		if hooks then
			local f, t = hookWalk.from, hookWalk.to
			f.c, f.wx, f.wy, t.c, t.wx, t.wy = vc[u], vx[u], vy[u], vc[v], vx[v], vy[v]
			hookWalk.seconds = secs
			for i = 1, #hooks do
				local ok, c = pcall(hooks[i], hookWalk, cost)
				if ok and type(c) == "number" and c >= 0 and c < huge then cost = c end
			end
		end
		relax(v, du + cost, tu + secs, WALK)
	end










	local walkDanger = p.walkDanger
	local function straight(u, v, s, du, tu)
		local cost = s
		if walkDanger and s < huge and (hooks or (du + s < dist[v + n] and du + s < dist[v])) then
			local road = vkind[u] == CROSS and vkind[v] == CROSS and (vzone[u] ~= nil and vzone[u] == vzone[v] or vref[u].partner == vref[v])
			local f = walkDanger(vc[u], vx[u], vy[u], vx[v], vy[v], road)
			if type(f) == "number" and f > 1 and f < huge then cost = s * f end
		end
		walk(u, v, cost, s, du, tu)
	end





	local unmeasured = nw[1] and yards(vc[1], vx[1], vy[1], vc[2], vx[2], vy[2]) or nil
	if unmeasured == huge then unmeasured = nil end


	local mapZone = tg.map and tg.map ~= vzone[2] and zoneInfo[tg.map] and tg.map or nil


	local function walkTo(list, u, du, tu, xu, yu, back)
		if not list then return end
		local mu = tw[u]
		for i = 1, #list do
			if p.work and i % 32 == 0 then p.work() end
			local v = list[i]
			if back and zonesWalk(vzone[back], vzone[v]) then

			elseif v == 2 and mu then
				walk(u, 2, mu / speed, ty[u] / speed, du, tu)
			elseif v == 2 and (stranded[u] or (nw[u] and not (u == 1 and unmeasured))) then

			elseif v ~= u then
				local dx, dy = vx[v] - xu, vy[v] - yu
				local d = sqrt(dx * dx + dy * dy)
				if v == 2 and unmeasured and d < unmeasured then d = unmeasured end
				straight(u, v, d * walkRate, du, tu)
			end
		end
	end







	local bound, kept, goal = huge, nil, nil
	local function fifth()
		local v = goal
		while v and prev[v] ~= 1 do v = prev[v] end
		if not (v and teleV[(v - 1) % n + 1]) then return false end
		local b = (dist[goal] - TELEPORT_MARGIN) / (1 - TELEPORT_SHARE)
		if b <= dist[goal] then return false end
		kept, bound = { dist, tm, prev, via, goal }, b
		dist, tm, prev, via, done, goal = {}, {}, {}, {}, {}, nil
		for i = 1, 2 * n do dist[i] = huge end
		dist[1], tm[1] = 0, 0
		hk, hv, size = {}, {}, 0
		push(0, 1)
		return true
	end

	push(0, 1)
	local pops = 0
	while size > 0 do
		local su = pop()
		if not done[su] then
			done[su] = true
			local u = (su - 1) % n + 1
			if u == 2 or dist[su] >= bound then
				if u == 2 and dist[su] < bound then goal = su end
				if kept or not fifth() then break end
				su, u = pop(), 1
				done[su] = true
			end
			cur, curU, curF = su, u, su > n and wflags[su] or 0
			stranded[u], onFoot[u] = curF % 2 == 1 or nil, curF >= 2 or nil
			pops = pops + 1
			if pops > MAX_POPS or (clock and clock() - t0 > MAX_MS) then
				if not kept then return nil, "budget" end
				break
			end
			local du, tu, cu, xu, yu, kind = dist[su], tm[su], vc[u], vx[u], vy[u], vkind[u]
			if kind == PATH then
				local adj = pathAdj[vref[u]]
				if adj then
					along = true
					for i = 1, #adj - 1, 2 do
						local v = pathV[adj[i]]
						if v then
							local s = adj[i + 1] / speed
							walk(u, v, s, s, du, tu)
						end
					end
					along = false
				end
			elseif learnV[u] then

			elseif sealed(u) then



				if u == 1 and tw[1] then walk(1, 2, tw[1] / speed, ty[1] / speed, du, tu) end
			elseif onFoot[u] and not covered[cu] then

			elseif not covered[cu] then
				local mu = tw[u]
				for v = 2, keys do
					if p.work and v % 32 == 0 then p.work() end
					if v == 2 and mu then
						walk(u, 2, mu / speed, ty[u] / speed, du, tu)
					elseif v == 2 and (stranded[u] or (nw[u] and not (u == 1 and unmeasured))) then

					elseif v ~= u and vc[v] == cu and vkind[v] ~= INN then
						local dx, dy = vx[v] - xu, vy[v] - yu
						local d = sqrt(dx * dx + dy * dy)
						if v == 2 and unmeasured and d < unmeasured then d = unmeasured end
						straight(u, v, d * walkRate, du, tu)
					end
				end
			else
				local zu, back = vzone[u], onFoot[u] and (prev[su] - 1) % n + 1 or nil
				if zu == nil then
					for z, list in pairs(byZone) do
						if zoneInfo[z] and zoneInfo[z].c == cu then walkTo(list, u, du, tu, xu, yu, back) end
					end
				else
					walkTo(byZone[zu], u, du, tu, xu, yu, back)
					local o = openPair[zu]
					if o then
						for z in pairs(o) do walkTo(byZone[z], u, du, tu, xu, yu, back) end
					end
				end
				walkTo(free[cu], u, du, tu, xu, yu, back)
				if u == 1 and nearCross then straight(1, 2, nearCross, du, tu) end





				if tw[u] and not back and mapZone and zu == mapZone then walk(u, 2, tw[u] / speed, ty[u] / speed, du, tu) end
			end
			along = true
			local ex = extra[u]
			if ex then
				for i = 1, #ex - 1, 2 do
					if not (ex[i] == 2 and stranded[u]) then straight(u, ex[i], ex[i + 1] * walkRate, du, tu) end
				end
			end
			local lk = links[u]
			if lk and not learnV[u] then
				for i = 1, #lk - 1, 2 do
					if not (lk[i] == 2 and stranded[u]) then straight(u, lk[i], lk[i + 1] * walkRate, du, tu) end
				end
			end
			along = false
			if kind == TAXI and not (via[su] == FLY and prev[su] == 1) then
				local fl = flights[vref[u].id]
				if fl then

					local learn = learnV[u] and 10 or 0




					local TAKE_OFF = via[su] == FLY and 0 or 4




					local MAYBE = 15
					for i = 1, #fl - 1, 2 do
						local v = taxiV[fl[i]]
						if v then
							local s = Travel.FlightLegSeconds(fl[i + 1]) + learn
							relax(v, du + s + TAKE_OFF + (maybeV[v] and MAYBE or 0), tu + s, FLY)
						end
					end
				end
			elseif kind == DOCK then

				local cost = rideCost[u]
				if cost and departure and dockOf[u].kind ~= "portal" then
					local wait, ride = departure(dockOf[u], dockSide[u], tu)
					if wait and ride then cost = wait + ride end
				end
				if cost then relax(rideTo[u], du + cost, tu + cost, RIDE) end
			elseif kind == START then


				if boarding then
					local from = boarding.node
					local direct, knownTimes, allTimes = {}
					local fl = flights[from.id] or {}
					for i = 1, #fl - 1, 2 do direct[fl[i]] = fl[i + 1] end
					for id in pairs(boarding.reachable) do
						local v = taxiV[id]
						if v then
							local s
							if direct[id] then
								s = Travel.FlightLegSeconds(direct[id])
							else
								knownTimes = knownTimes or Travel.FlightTimes(from.id, faction, known)
								s = knownTimes[id]
								if not s then

									allTimes = allTimes or Travel.FlightTimes(from.id, faction)
									s = allTimes[id] or Travel.FlightLegSeconds(yards(from.c, from.wx, from.wy, vc[v], vx[v], vy[v]))
								end
							end
							relax(v, du + s, tu + s, FLY)
						end
					end
				end


				local margin = p.hearthHeld and 0 or HEARTH_MARGIN
				if innV then
					local s = (p.hearthWait or 0) + HEARTH_SECONDS
					relax(innV, du + s + margin + (tie[innV] or 0), tu + s, HEARTH)
				end
				for v, e in pairs(bindV) do
					local s = (e.ready or 0) + (e.cast or 10) + HEARTH_SECONDS - 10
					relax(v, du + s + margin + tie[v], tu + s, HEARTH)
				end

				if not kept then
					for v, e in pairs(teleV) do
						local s = (e.ready or 0) + (e.cast or HEARTH_SECONDS)
						relax(v, du + s + TELEPORT_MARGIN, tu + s, HEARTH)
					end
				end
			end
		end
	end
	if kept and not goal then dist, tm, prev, via, goal = kept[1], kept[2], kept[3], kept[4], kept[5] end
	if not goal then return nil, "unreachable" end



	local chain, cvia, ctm = {}, {}, {}
	local v = goal
	while v do
		local k = #chain + 1
		chain[k], cvia[k], ctm[k] = (v - 1) % n + 1, via[v], tm[v]
		v = prev[v]
	end
	for i = 1, floor(#chain / 2) do
		local j = #chain - i + 1
		chain[i], chain[j] = chain[j], chain[i]
		cvia[i], cvia[j] = cvia[j], cvia[i]
		ctm[i], ctm[j] = ctm[j], ctm[i]
	end

	local function isWaypoint(w)
		local k = vkind[w]
		return k == CROSS or k == CHAIN or k == DARK
	end

	local function pointOf(w)
		local kind = vkind[w]
		if kind == START or kind == TARGET then
			local pos
			if kind == START then
				pos = point(nil, p.c, p.wx, p.wy, p.map)
				pos.z = p.z
			else
				pos = point(tg.label, tg.c, tg.wx, tg.wy, tg.map, tg.x, tg.y, tg.f)
				pos.z = tg.z
			end
			return pos
		end
		if kind == TAXI or kind == INN then return vref[w] end
		if kind == DOCK then return dockEnd[w] end
		if isWaypoint(w) then
			local p = point(nil, vc[w], vx[w], vy[w], vref[w].map)
			local nd = vref[w]
			p.z = nd.z
			if nd.chain then p.chain, p.idx = nd.chain.id or tostring(nd.chain), nd.idx end
			return p
		end
		return point(nil, vc[w], vx[w], vy[w])
	end


	local function waypointLabel(before, w, after)
		local nd = vref[w]
		if vkind[w] == CROSS then
			if before == 1 and onCross[w] then return crossCaption(nd.partner, ride) end
			if before and vkind[before] == CROSS and vref[before].partner == nd then return crossCaption(vref[before], ride) end
			if after and vkind[after] == CROSS and vref[after] == nd.partner then return crossCaption(nd, ride) end
			return L["Walk"]
		end
		local inward = true
		local nx, pv = after and vref[after], before and vref[before]
		if after and (vkind[after] == CHAIN or vkind[after] == DARK) and nx.chain == nd.chain then
			inward = nx.idx > nd.idx
		elseif before and (vkind[before] == CHAIN or vkind[before] == DARK) and pv.chain == nd.chain then
			inward = pv.idx < nd.idx
		end
		if inward then return nd.caption or L["Follow the path"] end
		return nd.back or L["Follow the path out"]
	end

	local legs = {}
	local i = 1
	while i < #chain do
		local u = chain[i]
		local how = cvia[i + 1]
		local j = i + 1
		if how == WALK then
			while j < #chain and cvia[j + 1] == WALK and not isWaypoint(chain[j]) do j = j + 1 end
		elseif how == FLY then
			while j < #chain and cvia[j + 1] == FLY do j = j + 1 end
		end
		local to = chain[j]
		local leg = { from = how == FLY and u == 1 and boarding.node or pointOf(u), to = pointOf(to), seconds = floor(ctm[j] - ctm[i] + 0.5) }




		if how ~= HEARTH then
			local d = 0
			for k = i, j - 1 do
				local a, b = chain[k], chain[k + 1]

				local m = how == WALK and b == 2 and not sealed(2) and tw[a] and ty[a]
				if m then
					d = d + m
					leg.engine = "cost"
				else
					local h = yards(vc[a], vx[a], vy[a], vc[b], vx[b], vy[b])
					d = d + (how == WALK and h * WALK_DETOUR or h)
				end
			end
			if d < huge then leg.yards = floor(d + 0.5) end
		end
		if how == WALK then









			local cross = vkind[u] == CROSS and vref[u].partner == vref[to]
			local za, zb = cross and vref[u].z, cross and vref[to].z
			local lift = za and zb and (za - zb >= 20 or zb - za >= 20)
			local linked = false
			local ex = isWaypoint(u) and j == i + 1 and extra[u]
			if ex then
				for k = 1, #ex - 1, 2 do
					if ex[k] == to then linked = true break end
				end
			end


			if (linked and not lift) or vkind[to] == DARK or (u == 1 and startIn ~= nil and not (to == 2 and tw[1])) or Travel.places[vzone[u]] then leg.handmade = true end
			if cross and vref[u].id ~= nil then
				leg.crossing, leg.side = vref[u].id, vref[u].side
			end


			if cross then
				leg.passes, leg.passSide = vref[u].id, vref[u].side
			elseif u == 1 and onCross[to] then
				leg.passes, leg.passSide = vref[to].partner.id, vref[to].partner.side
			end
		elseif how == FLY then
			if u == 1 then leg.taxiOffer, leg.boardZ = boarding, p.z end
			local stops = {}
			for k = i, j do
				stops[#stops + 1] = chain[k] == 1 and boarding.node or vref[chain[k]]

				if k > i and maybeV[chain[k]] then leg.maybe = true end
			end
			leg.stops = stops
		end
		if how == WALK then
			leg.kind = "walk"
			local k = vkind[to]
			if isWaypoint(to) then
				leg.label = waypointLabel(chain[j - 1], to, chain[j + 1])
				leg.radius, leg.waypoint = vref[to].r, true
				leg.step = k == CROSS and "crossing" or "chain"
			elseif k == TAXI then
				leg.label = ride and L["Ride to the flight master"] or L["Walk to the flight master"]
			elseif k == DOCK then
				local d = dockOf[to]
				if d.npc then

					leg.label = format(ride and L["Ride to %s"] or L["Walk to %s"], d.npc)
				else
					leg.label = ride and (Travel.RIDE_TO[d.kind] or Travel.RIDE_TO.boat) or (WALK_TO[d.kind] or WALK_TO.boat)
				end
			elseif k == TARGET then


				if tg.place then
					leg.label = format(ride and L["Ride to %s"] or L["Walk to %s"], tg.place)
				else
					leg.label = tg.label
					if tg.kind == "goto" then leg.step = "goto" end
				end
			else

				leg.label = L["Walk"]
				leg.via = true
			end
		elseif how == FLY then
			leg.kind = "fly"


			if learnV[u] or maybeV[u] then
				leg.label = format(L["Learn the flight path at %s, then fly to %s"], Travel.TaxiName(vref[u], true), Travel.TaxiName(vref[to], true))
			else
				leg.label = format(L["Fly to %s"], Travel.TaxiName(vref[to], true))
			end
		elseif how == RIDE then
			local t = dockOf[u]
			leg.kind = t.kind
			if t.npc then
				leg.label = format(L["Ask %s to teleport you to %s"], t.npc, Travel.PlaceName(dockEnd[to]))
			else
				leg.label = format(TAKE[t.kind] or TAKE.boat, Travel.PlaceName(dockEnd[to]))

				local riding = Travel.RIDING[t.kind]
				if riding then leg.rideLabel = format(riding, Travel.PlaceName(dockEnd[to])) end
				leg.ride = dockSide[u] == "a" and t.ab or t.ba
			end
			leg.transport, leg.side = t, dockSide[u]


			local into, from = Travel.places[vzone[to]] and vzone[to], Travel.places[vzone[u]] and vzone[u]
			if into or from then leg.place = into or false end
		elseif teleV[to] or bindV[to] then
			local e = teleV[to] or bindV[to]
			leg.kind = "teleport"
			leg.spell = e.spell
			leg.bind = bindV[to] and true or nil
			leg.spellName = spellName(e.spell, e.name) or ""
			leg.label = format(L["Cast %s"], leg.spellName)
		else
			leg.kind = "hearth"
			leg.item = 6948
			leg.seconds = (p.hearthWait or 0) + HEARTH_SECONDS
			leg.name = p.hearthName or Travel.PlaceName(vref[to])
			leg.label = format(L["Hearth to %s"], leg.name)
		end
		legs[#legs + 1] = leg
		i = j
	end



	while #legs > 1 and legs[1].kind == "walk" do
		local first = legs[1]
		local reach = first.radius or SKIP_WALK
		if reach < SKIP_WALK then reach = SKIP_WALK end
		local to = first.to
		local d = yards(p.c, p.wx, p.wy, to.c, to.wx, to.wy)
		if d >= reach then break end



		local nk = legs[2].kind
		if nk == "lift" and to.z then
			local z = p.z
			if p.liftFloor then z = p.liftFloor(p.c) end
			if not z or math.abs(z - to.z) > DECK_DZ then break end
		end
		local flat = (nk == "boat" or nk == "zeppelin" or nk == "airship" or nk == "tram") and reach or 5
		if to.z and (p.z and (p.z - to.z > 20 or to.z - p.z > 20) or (not p.z and d > flat)) then break end
		table.remove(legs, 1)
	end
	local rest = 0
	for k = #legs, 1, -1 do
		legs[k].rest = rest
		rest = rest + legs[k].seconds
	end
	return legs, nil, discounted
end



local function planRoute(p)
	local S = planScratch
	if p.work or S.busy then return planBody(p, nil) end
	S.busy = true
	local ok, legs, why, discounted = pcall(planBody, p, S)
	S.busy = false
	if not ok then

		S.n = #S.vc
		error(legs, 0)
	end
	return legs, why, discounted
end





local function knownSet()
	local flags = ns.CharState().flags
	if type(flags.taxi) ~= "table" then flags.taxi = {} end
	return flags.taxi
end











local function seenSet()
	local flags = ns.CharState().flags
	if type(flags.taxiSeen) ~= "table" then flags.taxiSeen = {} end
	return flags.taxiSeen
end






local function maybeTaxi(node, seen, level)
	if seen[node.c] then return false end
	local M = ns.Maps
	local min = level and M and M.GetZoneLevels and M.GetZoneLevels(node.map)
	return not min or min <= level + 5
end

local playerFaction = 0
local function refreshFaction()
	local C = ns.Compat
	local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
	local f = info and info.faction
	playerFaction = f == "Alliance" and 1 or f == "Horde" and 2 or 0
end


function Nav.InOutline(pts, wx, wy)
	local inside, n = false, #pts
	local j = n - 1
	for i = 1, n, 2 do
		local ax, ay, qx, qy = pts[i], pts[i + 1], pts[j], pts[j + 1]
		if (ay > wy) ~= (qy > wy) and wx < (qx - ax) * (wy - ay) / (qy - ay) + ax then inside = not inside end
		j = i
	end
	return inside
end




function Nav.AreaLandings(w)
	if playerFaction == 0 then refreshFaction() end
	local out = {}
	for _, node in ipairs(taxiList) do
		if node.c == w.c and allowed(node.faction, playerFaction, node.class) and Nav.InOutline(w.pts, node.wx, node.wy) then out[#out + 1] = { wx = node.wx, wy = node.wy } end
	end
	for _, t in ipairs(transports) do
		if allowed(t.faction, playerFaction) then
			for _, e in ipairs({ t.a, t.b }) do
				if e.c == w.c and Nav.InOutline(w.pts, e.wx, e.wy) then out[#out + 1] = { wx = e.wx, wy = e.wy } end
			end
		end
	end
	return out
end



function Travel.TaxiNames()
	if not taxiByName then
		local byTown = {}
		taxiByName = {}
		for _, node in ipairs(taxiList) do
			local key = lower(node.name)
			local ids = taxiByName[key] or {}
			taxiByName[key] = ids
			ids[#ids + 1] = node.id
			local town = lower(node.short)
			if town ~= key then
				ids = byTown[town] or {}
				byTown[town] = ids
				ids[#ids + 1] = node.id
			end
		end
		Travel.taxiByTown = byTown
	end
	return taxiByName, Travel.taxiByTown
end



local function markByName(known, name, seen)
	if not name then return false end
	local ids = (Travel.TaxiNames())[lower(name)]
	if not ids then return false end
	local added = false
	for _, id in ipairs(ids) do
		local node = taxi[id]
		if allowed(node.faction, playerFaction, node.class) then
			if seen and not seen[node.c] then
				seen[node.c] = true
				added = true
			end
			if not known[id] then
				known[id] = true
				added = true
			end
		end
	end
	return added
end






function Nav.FindTaxiNode(name)
	if type(name) ~= "string" then return nil end
	local key = lower(name)
	local byName, byTown = Travel.TaxiNames()
	local ids = byName[key] or byTown[key]
	if not ids then return nil end
	refreshFaction()
	local own
	for _, id in ipairs(ids) do
		local node = taxi[id]
		if allowed(node.faction, playerFaction, node.class) then
			if not node.class then return id end
			own = own or id
		end
	end
	return own
end


local function knownNodes()
	local known = knownSet()
	local fp = ns.CharState().flags.fp
	if type(fp) == "table" then
		for name in pairs(fp) do markByName(known, name) end
	end
	return known
end


function Nav.GetKnownTaxiNodes()
	refreshFaction()
	return knownNodes()
end



function Nav.NearestKnownFlight(c, wx, wy)
	refreshFaction()
	local known = knownNodes()
	local best, bestD
	for _, node in ipairs(taxiList) do
		if node.c == c and known[node.id] and allowed(node.faction, playerFaction, node.class) then
			local d = (node.wx - wx) ^ 2 + (node.wy - wy) ^ 2
			if not bestD or d < bestD then best, bestD = node, d end
		end
	end
	return best
end


function Nav.GetTaxiSeen()
	return seenSet()
end


function Nav.TaxiMaybe(id)
	local node = id and taxi[id]
	if not node or node.class or knownNodes()[id] then return false end
	if playerFaction == 0 then refreshFaction() end
	if not allowed(node.faction, playerFaction, node.class) then return false end
	local D = Nav.danger
	return maybeTaxi(node, seenSet(), D and D.Level())
end









function Nav.UnknownTaxiOn(c, out)
	if playerFaction == 0 then refreshFaction() end
	local n = 0
	if seenSet()[c] then
		local known = knownNodes()
		for _, node in ipairs(taxiList) do
			if node.c == c and not node.class and not known[node.id] and allowed(node.faction, playerFaction, node.class) then
				n = n + 1
				out[n] = node
			end
		end
	end
	for i = n + 1, #out do out[i] = nil end
	return out
end





local function discoveredState(state)
	local S = Enum and Enum.FlightPathState
	local current = S and S.Current or 0
	local reachable = S and S.Reachable or 1
	return state == current or state == reachable
end
local DISCOVERED_TYPE = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }





function Travel.BoardingAt(pc, px, py, pz, faction)
	local b, C = Travel.taxiOffer, ns.Compat
	if not b or not C or not C.GetPlayerUnitPosition or not GetTaxiMapID or GetTaxiMapID() ~= b.map then return nil end
	local n = b.node
	if not n or n.c ~= pc or not n.z or type(pz) ~= "number" or (faction ~= 1 and faction ~= 2) then return nil end
	if b.faction ~= faction or not C.GetPlayerFaction or C.GetPlayerFaction() ~= (faction == 1 and "Alliance" or "Horde") then return nil end
	local x, y, z, c = C.GetPlayerUnitPosition()
	if not (x and y and z and c == n.c and math.abs(z - n.z) <= 2 and math.abs(z - pz) <= 1) then return nil end
	local dx, dy, dz = x - n.wx, y - n.wy, z - n.z
	if dx*dx + dy*dy + dz*dz > 25 then return nil end
	dx, dy = x - px, y - py
	if dx*dx + dy*dy <= 1 then return b end
end







local function recordTaxiMap()
	refreshFaction()
	local known, seen = knownSet(), seenSet()
	local added = false
	Travel.taxiOffer = nil
	local mapID = GetTaxiMapID and GetTaxiMapID()
	if mapID and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
		local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
		if ok and type(list) == "table" then
			local offer, current = { map = mapID, faction = playerFaction, reachable = {} }, 0
			local states = Enum and Enum.FlightPathState
			local listed, c = {}, nil
			for _, info in ipairs(list) do
				local id = type(info) == "table" and info.nodeID
				local node = id and taxi[id]
				if type(info) == "table" and info.state == (states and states.Current or 0) then
					offer.node, current = node, current + 1
				elseif node and info.state == (states and states.Reachable or 1) and type(info.slotIndex) == "number" and info.slotIndex > 0 then
					offer.reachable[id] = true
				end
				if node and discoveredState(info.state) then
					listed[id], c = true, node.c
					if not seen[node.c] then
						seen[node.c] = true
						added = true
					end
					if not known[id] then
						known[id] = true
						added = true
					end
				end
			end
			for id in pairs(listed) do
				local fl = flights[id] or {}
				for i = 1, #fl - 1, 2 do
					local to, node = fl[i], taxi[fl[i]]
					if known[to] and not listed[to] and node and node.c == c and not node.class
						and allowed(node.faction, playerFaction, node.class) then
						known[to] = nil
						added = true
					end
				end
			end
			if current == 1 and offer.node and next(offer.reachable) then Travel.taxiOffer = offer end
		end
	end
	if NumTaxiNodes and TaxiNodeName and TaxiNodeGetType then
		for i = 1, NumTaxiNodes() or 0 do
			if DISCOVERED_TYPE[TaxiNodeGetType(i)] and markByName(known, TaxiNodeName(i), seen) then added = true end
		end
	end
	return added
end



local function runSpeed()
	local fn = ns.Compat and ns.Compat.GetRunSpeed
	local ok, s = false, nil
	if fn then ok, s = pcall(fn) end
	if not ok or type(s) ~= "number" or s < MIN_SPEED then return RUN_SPEED end
	if s > MAX_SPEED then return MAX_SPEED end
	return s
end






function Travel.GroundSpeed(onFoot)
	if onFoot then return RUN_SPEED end
	local C = ns.Compat
	local rank = C and C.GetSkillRank and C.GetSkillRank(762)
	if type(rank) ~= "number" or rank <= 0 then return RUN_SPEED end
	return RUN_SPEED * (rank >= 150 and 2 or 1.6)
end



local function hearthWait()
	local C = ns.Compat
	if not (C and C.GetItemCount) or (C.GetItemCount(HEARTH_ITEM) or 0) < 1 then return nil end
	local fn = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
	if not fn then return 0 end
	local ok, start, duration = pcall(fn, HEARTH_ITEM)
	if not ok or type(start) ~= "number" or type(duration) ~= "number" then return 0 end
	local left = start > 0 and duration > GCD and start + duration - GetTime() or 0
	return left > 0 and left or 0
end





local function bindInn()
	local C = ns.Compat
	local loc = C and C.GetBindLocation and C.GetBindLocation()
	if not loc then return nil end
	local key = lower(loc)
	local learned = ns.CharState().flags.inn
	local npc = type(learned) == "table" and learned[key]
	local inn = npc and innByNpc[npc]
	if not inn and C.GetAreaName then
		for _, candidate in ipairs(inns) do
			local name = C.GetAreaName(candidate.area)
			if name and lower(name) == key then
				inn = candidate
				break
			end
		end
	end
	return inn or innByName[key], loc
end



function Nav.FindInn(npc, name)
	return (npc and innByNpc[npc]) or (type(name) == "string" and innByName[lower(name)]) or nil
end


function Nav.BoundInn()
	return (bindInn())
end


local function onBound()
	local C = ns.Compat
	local loc = C and C.GetBindLocation and C.GetBindLocation()
	if loc then
		local npc = C.GetNpcID and C.GetNpcID("npc")
		local inn = npc and innByNpc[npc]
		if not inn and C.GetPlayerWorldPosition then
			local pc, px, py = C.GetPlayerWorldPosition()
			local best = BIND_MATCH
			for _, candidate in ipairs(inns) do
				local d = yards(pc, px, py, candidate.c, candidate.wx, candidate.wy)
				if d <= best then
					best, inn = d, candidate
				end
			end
		end
		if inn then
			local flags = ns.CharState().flags
			if type(flags.inn) ~= "table" then flags.inn = {} end
			flags.inn[lower(loc)] = inn.npc
		end
	end
	Travel.Replan()
end





local legs
local ci = 1
local boarded = false
local boardDeadline = 0
local floorless = false
local atLift = false
local dirty = false
local wasTaxi = false
local lastHearth
local legsFor
local planAt, planC, planX, planY = 0, nil, 0, 0
local lastMoveCheck = 0
local skipFor
local skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, behind = {}, cross = {} }
local noWalkFor
local noWalk = {}
local noDirect = false
local progressYards
local legSince = 0
local remeasureOwed = false
local walkHooks = {}






local questTimed = false
local timedCheck = true



local function readTimed()
	local C = ns.Compat
	if C and C.QuestTimerRunning and C.QuestTimerRunning() then return "timer" end
	local E = ns.Engine
	if E and E.EscortRunning and E.EscortRunning() then return "escort" end
	return false
end






function Travel.WalkCostHook(fn)
	if type(fn) == "function" then walkHooks[#walkHooks + 1] = fn end
end


local function sameIds(a, b)
	local na, nb = a and #a or 0, b and #b or 0
	if na ~= nb then return false end
	for i = 1, na do
		if type(a[i]) ~= "table" or type(b[i]) ~= "table" or a[i].id ~= b[i].id then return false end
	end
	return true
end

local function sameHubs(a, b)
	return sameIds(a, b) and sameIds(a and a.avoided, b and b.avoided)
end






function Travel.HubText(leg)
	local hubs = type(leg) == "table" and leg.hubs
	if type(hubs) ~= "table" or #hubs == 0 then return nil end
	local C = ns.Compat
	local names, seen = {}, {}
	for _, h in ipairs(hubs) do
		local name = type(h) == "table" and (C and C.GetAreaName and C.GetAreaName(h.areaId) or h.name)
		if type(name) == "string" and name ~= "" and not seen[name] then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	if #names == 0 then return nil end
	return format(L["Hostile town: %s"], table.concat(names, ", "))
end




function Travel.AvoidText(leg)
	local hubs = type(leg) == "table" and leg.hubs
	local avoided = type(hubs) == "table" and hubs.avoided
	if type(avoided) ~= "table" or #avoided == 0 then return nil end
	local C = ns.Compat
	local names, seen = {}, {}
	for _, h in ipairs(avoided) do
		local name = type(h) == "table" and (C and C.GetAreaName and C.GetAreaName(h.areaId) or h.name)
		if type(name) == "string" and name ~= "" and not seen[name] then
			seen[name] = true
			names[#names + 1] = name
		end
	end
	if #names == 0 then return nil end
	return format(L["Detour around %s"], table.concat(names, ", "))
end




local warned, warnedFor = {}, nil
function Travel.TakeWarning()
	local leg = legs and legs[ci]
	if not (leg and leg.kind == "walk") then return nil end
	local text = Travel.HubText(leg)
	if not text then return nil end
	local target = Nav.GetTarget()
	if target ~= warnedFor then warned, warnedFor = {}, target end

	local to = (leg.parent and leg.parent.leg or leg).to
	local key = to.c .. ":" .. floor(to.wx + 0.5) .. ":" .. floor(to.wy + 0.5) .. ":" .. text
	if warned[key] then return nil end
	warned[key] = true
	return text
end





local function playerMap()
	local C = ns.Compat
	if not (C and C.GetPlayerMapPosition) then return nil end
	local ok, map, x, y = pcall(C.GetPlayerMapPosition)
	if not (ok and map) then return nil end
	if zoneInfo[map] or wildZone[map] then return map end
	local J = Nav.journey
	local zok, zone = false, nil
	if J and J.ZonePoint and x and y then zok, zone = pcall(J.ZonePoint, map, x, y) end
	return zok and zone or map
end

local function onTaxi()
	local C = ns.Compat
	return C and C.IsOnTaxi and C.IsOnTaxi() or false
end


local function isGhost()
	return UnitIsGhost ~= nil and UnitIsGhost("player") == true
end
Travel.IsGhost = isGhost

local function transitNow()
	local X = ns.Transit
	if X and X.Now then return X.Now() end
	return GetServerTime and GetServerTime() or 0
end





local function departureFn()
	local X = ns.Transit
	if not (X and X.NextDeparture) then return nil end
	local now = transitNow()
	local next = X.NextDeparture
	return function(t, side, after)
		local ok, wait, ride = pcall(next, t.kind, t.id, now + after, side)
		if ok and type(wait) == "number" and type(ride) == "number" and wait >= 0 and ride >= 0
			and wait < huge and ride < huge then
			return wait, ride
		end
		return nil
	end
end



function Travel.PortalItems()
	local C = ns.Compat
	if not (C and C.GetItemCount) then return nil end
	local out
	for _, t in ipairs(portals) do
		if t.item and (C.GetItemCount(t.item) or 0) > 0 then
			out = out or {}
			out[t.item] = true
		end
	end
	return out
end


local function teleportList()
	local X = ns.Transit
	if not (X and X.Teleports) then return nil end
	local ok, list = pcall(X.Teleports, transitNow())
	return ok and type(list) == "table" and list or nil
end


local function setRests()
	local rest = 0
	for k = #legs, 1, -1 do
		legs[k].rest = rest
		rest = rest + legs[k].seconds
	end
end




local function retime()
	local dep = departureFn()
	if not dep then return end
	local after = legs[ci] and legs[ci].seconds or 0
	for k = ci + 1, #legs do
		local leg = legs[k]
		if leg.transport and leg.kind ~= "portal" then
			local wait, ride = dep(leg.transport, leg.side, after)
			if wait then leg.seconds = floor(wait + ride + 0.5) end
		end
		after = after + leg.seconds
	end
end






local function pricePaths()
	local W = Nav.walk
	if not (legs and W and W.LegPath) then return false end
	local changed = false
	local gotoLast = W.FollowsGoto and W.FollowsGoto(Nav.GetTarget(), legs[#legs] and legs[#legs].from)
	for k = ci + 1, #legs do
		local leg = legs[k]
		if leg.kind == "walk" and leg.engine ~= "path" and not leg.handmade and not leg.parent and not (gotoLast and k == #legs) then
			local yd, hubs = W.LegPath(leg.from, leg.to)
			if yd then
				if k == #legs then Travel.WalkPriced(leg, yd) end
				leg.yards, leg.seconds, leg.engine, leg.hubs = floor(yd + 0.5), floor(yd / Travel.walkSpeed + 0.5), "path", hubs
				changed = true
			end
		end
	end
	if changed then
		retime()
		setRests()
	end
	return changed
end







local function walkDanger(pc, px, py, tc, tx, ty)
	if not ns.Get("nav.navRouting") or Nav.HandedOff() then return nil end
	local D = Nav.danger
	local level = D and D.Level()
	local danger = level and D.Table(level, D.ZoneAt(pc, px, py), D.ZoneAt(tc, tx, ty))
	if not danger then return nil end
	return function(c, x1, y1, x2, y2, road) return D.Along(danger, c, x1, y1, x2, y2, road) end
end






function Travel.AtField(target, pc, px, py)
	local spots = target and target.spots
	local C = ns.Compat
	if type(spots) ~= "table" or not (target.map and C and C.MapToWorld) then return false end
	for _, s in ipairs(spots) do
		if type(s) == "table" and s.x and s.y then
			local sc, sx, sy = C.MapToWorld(target.map, s.x, s.y, target.f)
			if sc and yards(pc, px, py, sc, sx, sy) <= (tonumber(s.r) or 0) + 100 then return true end
		end
	end
	return false
end





function Travel.CorpseGround(route, target, c, x, y, z, tx, ty, tz, W)
	if not (W and W.Probe and z and route and (#route == 2 or #route == 3)) then return end
	local via, last = route[#route - 1], route[#route]
	if not (via.kind == "walk" and via.crossing and via.handmade and via.step == "crossing" and not via.transport
		and last.kind == "walk" and not last.handmade and not last.waypoint and not last.transport
		and last.to.c == c and last.to.wx == tx and last.to.wy == ty) then return end
	if #route == 3 and not (route[1].kind == "walk" and route[1].step == "crossing"
		and not route[1].crossing and not route[1].passes and not route[1].transport) then return end
	local advice = ns.QoL and ns.QoL.GetDeathAdvice and ns.QoL.GetDeathAdvice()
	if not (advice and advice.choice == "corpse" and not advice.via and advice.corpseMap == target.map
		and advice.corpseX == target.x and advice.corpseY == target.y) then return end
	local profile, level, style = ns.Compat.GetPlayerFaction(), Nav.danger.Level(), ns.Get("nav.routeStyle")
	if not ((profile == "Alliance" or profile == "Horde") and type(level) == "number" and level >= 1 and level <= 60 and level == floor(level)) then return end
	local r = Travel.corpseProbe
	if not (r and r.target == target and r.c == c and r.tx == tx and r.ty == ty and r.tz == tz
		and r.profile == profile and r.level == level and r.style == style and r.cross == via.crossing and r.side == via.side) then
		if r and r.job then W.CancelProbe(r.job) end
		Travel.corpseProbe = nil
		for _, e in ipairs(crossEnds) do
			if e.id == via.crossing and e.side == via.side and not e.noCross and not e.partner.noCross and e.partner.map == target.map then
				r = { target = target, c = c, tx = tx, ty = ty, tz = tz, profile = profile, level = level, style = style, cross = e.id, side = e.side }
				Travel.corpseProbe = r
				break
			end
		end
		if not Travel.corpseProbe then return end
	end
	local points = r.points
	if points then
		local left = 0
		for i = #points, 2, -1 do
			local a, b = points[i - 1], points[i]
			local dx, dy = b.x - a.x, b.y - a.y
			local d2 = dx * dx + dy * dy
			local t = d2 > 0 and math.max(0, math.min(1, ((x-a.x)*dx + (y-a.y)*dy) / d2)) or 0
			local ex, ey, d = a.x + t*dx, a.y + t*dy, sqrt(d2)


			if a.z and b.z and math.abs(a.z + t*(b.z-a.z) - z) <= 1 and (ex-x)^2 + (ey-y)^2 <= 1 then
				left = left + (1-t)*d
				if left < (route[1].rest + route[1].seconds) * RUN_SPEED then
					last.from, last.yards, last.seconds, last.rest = route[1].from, left, math.ceil(left / RUN_SPEED), 0
					last.engine, last.corpseGround = "cost", true
					route[1], route[2], route[3] = last, nil, nil
				end
				return
			end
			left = left + d
		end
	end
	if r.job or (r.x and (x-r.x)^2 + (y-r.y)^2 < 25^2 and math.abs(z-r.z) <= 1) then return end
	r.x, r.y, r.z, r.points = x, y, z, nil
	local finished = false
	local job = W.Probe(c, x, y, tx, ty, tz, function(_, _, _, checked)
		finished, r.job = true, nil
		if checked and Travel.corpseProbe == r and Nav.GetTarget() == target and isGhost() and Nav.IsHeld() then
			r.points = checked
			Travel.Replan()
		end
	end, true, z)
	if not finished then r.job = job end
	if not finished and not job then r.x = nil end
end


local function plan(target, held)
	Travel.held = nil

	if not (target and ns.Get("nav.travel") and not Nav.HandedOff() and #taxiList + #transports + #portals + #inns + pathCount + #crossEnds + #chains > 0) then return nil end
	local tc, twx, twy, tz = Nav.GetTargetWorld()
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if not (tc and pc) then return nil end
	refreshFaction()
	local wait = hearthWait()
	lastHearth = wait == 0
	questTimed, timedCheck = readTimed(), false
	local ghost = isGhost()

	Travel.walkSpeed = Travel.GroundSpeed(ghost or questTimed == "escort")
	local field = Travel.AtField(target, pc, px, py)
	local teleports = not ghost and not questTimed and not field and teleportList() or nil
	Travel.teleportsBarred = (ghost or questTimed or field) and true or false

	local recall = false
	if teleports then
		for _, e in ipairs(teleports) do
			if e.bind then recall = true end
		end
	end
	local inn, bindName
	if (wait or recall) and not ghost and not questTimed and not field then inn, bindName = bindInn() end

	local W = Nav.walk
	local places = W and W.Measure and {} or nil
	local pz, pfloors = W and W.Floor and W.Floor(pc, px, py) or nil, W and W.Floors and W.Floors(pc, px, py) or nil
	floorless = pz == nil and pfloors == nil
	local walkCost = W and W.Measured and W.Measured(tc, twx, twy, ghost, tz) or nil





	local skip = skipped
	if noWalkFor == target and next(noWalk) and walkCost and type(walkCost(pc, px, py, true, pz)) == "number" then
		skip = { hearth = skipped.hearth, spells = skipped.spells, transports = {}, taxi = skipped.taxi, behind = skipped.behind, cross = skipped.cross }
		for t in pairs(skipped.transports) do skip.transports[t] = true end
		for t in pairs(noWalk) do skip.transports[t] = true end
	end




	local direct = noWalkFor == target and noDirect and walkCost and walkCost(pc, px, py, true, pz) == false








	if nearWalk.target ~= target then
		if nearWalk.job and W and W.CancelProbe then W.CancelProbe(nearWalk.job) end
		nearWalk.target, nearWalk.ok, nearWalk.job = target, nil, nil
	end
	local reach, probe
	if W and W.Searches and W.Searches(pc) and not (W.FollowsGoto and W.FollowsGoto(target)) then
		if nearWalk.ok then
			reach = nearWalk.HOLD
		elseif nearWalk.ok == nil and not nearWalk.job then
			probe = { reach = nearWalk.CROSS }
		end
	end
	local live = W and W.LiveLeft and W.LiveLeft(tc, twx, twy) or nil
	local plan = {
		c = pc, wx = px, wy = py, map = playerMap(), z = pz, clientZ = Travel.ObservedFloor(pc), floors = pfloors, place = Travel.Inside(pc, px, py),
		target = { c = tc, wx = twx, wy = twy, z = tz, label = target.label, place = target.place, map = target.map, x = target.x, y = target.y, f = target.f, kind = target.kind },
		liveLeft = live,

		walkLeft = live or Travel.WalkedLeft(target, pc, px, py),
		walked = Travel.Walked(target),
		liveTaxi = true,
		liftFloor = Travel.ObservedFloor,
		faction = playerFaction,
		known = knownNodes(),

		seen = seenSet(), level = Nav.danger and Nav.danger.Level(), maybe = maybeTaxi,



		speed = Travel.walkSpeed,
		hearth = inn,
		hearthName = bindName,
		hearthWait = inn and wait and wait > 0 and wait or nil,
		hearthHeld = held or nil,
		hearthLength = inn and ns.Compat and ns.Compat.GetItemBaseCooldown and ns.Compat.GetItemBaseCooldown(HEARTH_ITEM) or nil,
		noStone = wait == nil or nil,

		noHearth = skipped.hearth or target.keepHearth or nil,
		skip = skip,
		noDirect = direct or nil,
		nearWalk = reach,
		nearProbe = probe,
		teleports = teleports,
		items = Travel.PortalItems(),
		noFlights = field or nil,
		departure = departureFn(),
		walkOnly = ghost or questTimed == "escort",
		walkCost = walkCost,
		walkHooks = walkHooks,
		walkDanger = walkDanger(pc, px, py, tc, twx, twy),
		places = places,
	}
	local route = Nav.PlanRoute(plan)
	Travel.FlightHint(plan, route)




	local landing, waitForWalk
	if places and route and #route > 1 then
		local last = route[#route]
		local from = last.kind == "walk" and last.engine ~= "cost" and last.from
		if from and pc == tc and not last.handmade and ns.Get("nav.navRouting") and (from.wx ~= twx or from.wy ~= twy or (tz and from.z ~= tz)) then
			for _, leg in ipairs(route) do
				if leg.kind == "fly" then
					waitForWalk = true
					break
				end
			end
		end
		if from and (walkCost or waitForWalk) then
			for _, q in ipairs(places) do
				if not q.start and q.wx == from.wx and q.wy == from.wy and q.z == from.z then
					q.chosen, landing = true, q
					break
				end
			end
		end
	end
	if ghost and pc == tc and Nav.IsHeld() and #walkHooks == 0 and not direct and not (noWalkFor == target and noDirect)
		and not (W and W.blockedReason) and not Travel.place then
		Travel.CorpseGround(route, target, pc, px, py, pz, twx, twy, tz, W)
	elseif Travel.corpseProbe then
		if Travel.corpseProbe.job and W then W.CancelProbe(Travel.corpseProbe.job) end
		Travel.corpseProbe = nil
	end
	local pending = places and W.Measure(tc, twx, twy, ghost, places, tz) or false






	if waitForWalk and landing and W.UnpricedTransfer(tc, twx, twy, ghost, tz, landing) then
		route = nil
		Travel.held = pending and not W.GiveUp(true) and target or nil
	end

	if probe and probe.yards and W.Probe then
		nearWalk.job = W.Probe(pc, px, py, twx, twy, tz, function(along, sx, sy)
			if nearWalk.target == target then Travel.NearWalk(along, sx, sy) end
		end)
	end
	return route, pc, px, py, landing and pending
end

local keepLive
function Travel.Replan()
	if onTaxi() then
		dirty = true
		return
	end


	local soft = dirty == "zone"
	local old, was, oldCi, oldBoarded, oldProgress, oldSince, oldOwed = legs, legs and legs[ci], ci, boarded, progressYards, legSince, remeasureOwed
	local oldFloorless = floorless
	legs, ci, boarded, dirty, progressYards, legSince, remeasureOwed = nil, 1, false, false, nil, GetTime(), false
	local target = Nav.GetTarget()
	if skipFor ~= target then
		skipFor = nil
		skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, behind = {}, cross = {} }
	end

	local held = was and (was.kind == "hearth" or was.bind) and legsFor == target
	local pc, px, py
	legs, pc, px, py = plan(target, held)
	if soft and keepLive(old, oldCi, oldProgress, legs, target, pc, px, py) then


		legs, ci, boarded, progressYards, legSince, remeasureOwed, floorless = old, oldCi, oldBoarded, oldProgress, oldSince, oldOwed, oldFloorless
		if pc then planAt, planC, planX, planY = GetTime(), pc, px, py end
		return
	end



	if soft and Travel.KeepSame(old, oldCi, legs, target) then
		local fresh = legs
		legs, ci, boarded, progressYards, legSince, remeasureOwed, floorless = old, oldCi, oldBoarded, oldProgress, oldSince, oldOwed, oldFloorless
		if pc then planAt, planC, planX, planY = GetTime(), pc, px, py end
		if Travel.TakePrices(fresh) then
			Travel.version = Travel.version + 1
			ns.Fire("ROUTE_CHANGED", legs)
		end
		return
	end
	legsFor = target
	if pc then planAt, planC, planX, planY = GetTime(), pc, px, py end
	pricePaths()
	Travel.version = Travel.version + 1
	if old or legs then ns.Fire("ROUTE_CHANGED", legs) end
end


function Nav.GetRoute()
	return legs, legs and ci or nil
end










function Travel.Waiting()
	local t = Travel.held
	if not t or legs or t ~= Nav.GetTarget() then return false end
	local W = Nav.walk
	if not (W and W.MeasureBusy and W.MeasureBusy()) then return false end
	if not (W.HeldFor and W.HeldFor() >= 2) then return true end
	Travel.held = nil
	W.GiveUp()
	Travel.Remeasured()
	return legs ~= nil
end

















local CACHE_SECONDS, CACHE_MAX = 5, 64
local ESTIMATE_MS = 25
local estimates, estimateOrder = {}, {}
local budgetFrame, budgetSpent = nil, 0

local function pointWorld(p)
	if type(p) ~= "table" then return nil end
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	local C = ns.Compat
	if not (C and C.MapToWorld and p.map and p.x and p.y) then return nil end
	return C.MapToWorld(p.map, p.x, p.y, p.f)
end





function Travel.EstimateKey(from, to, noHearth)
	local tc, twx, twy = pointWorld(to)
	if not tc then return nil end
	local fc, fwx, fwy
	if from == nil then
		local C = ns.Compat
		if C and C.GetPlayerWorldPosition then fc, fwx, fwy = C.GetPlayerWorldPosition() end
	else
		fc, fwx, fwy = pointWorld(from)
	end
	if not fc then return nil end
	local timed = false
	if from == nil then
		if timedCheck then timed = readTimed() else timed = questTimed end
	end

	local D = Nav.danger
	refreshFaction()
	local ghost = from == nil and isGhost()
	local fz = from and from.z or nil
	if from == nil and Nav.walk and Nav.walk.Floor then fz = Nav.walk.Floor(fc, fwx, fwy) end
	local offer = from == nil and Travel.taxiOffer
	local key = not offer and format("%d:%.17g:%.17g:%s>%d:%.17g:%.17g:%s:%d:%d:%d:%g", fc, fwx, fwy, fz and format("%.17g", fz) or "?",
		tc, twx, twy, to.z and format("%.17g", to.z) or "?", from ~= nil and 0 or ghost and 5 or timed == "escort" and 4 or timed and 3 or noHearth and 2 or 1,
		D and D.Level() or 0, playerFaction, Travel.GroundSpeed(ghost or timed == "escort"))
	return key, fc, fwx, fwy, tc, twx, twy, timed, ghost, fz, offer
end





function Nav.EstimateKnown(from, to, noHearth)
	local key, fc = Travel.EstimateKey(from, to, noHearth)
	if not fc then return true end
	if not key then return false end
	local hit = estimates[key]
	return hit ~= nil and GetTime() - hit.at < CACHE_SECONDS
end








function Nav.EstimateTravel(from, to, budgeted, noHearth, work, later)
	local key, fc, fwx, fwy, tc, twx, twy, timed, ghost, fz, offer = Travel.EstimateKey(from, to, noHearth)
	if not fc then return nil end
	local now = GetTime()



	local hit = not work and not later and estimates[key]
	if hit and now - hit.at < CACHE_SECONDS then return hit.seconds end
	if not work and budgetFrame ~= now then budgetFrame, budgetSpent = now, 0 end
	if not work and budgeted and budgetSpent >= ESTIMATE_MS then return nil, "busy" end
	local clock = not work and debugprofilestop
	local t0 = clock and clock()
	local inn, bindName
	local mine = from == nil or later
	local wait = mine and not ghost and not timed and not noHearth and hearthWait() or nil
	local teleports = mine and not ghost and not timed and teleportList() or nil
	local recall = false
	if teleports and not noHearth then
		for _, e in ipairs(teleports) do
			if e.bind then recall = true end
		end
	end
	if wait or recall then inn, bindName = bindInn() end
	local plan = Nav.PlanRoute({
		work = work,
		c = fc, wx = fwx, wy = fwy, z = fz, map = from == nil and playerMap() or from and from.map,
		target = { c = tc, wx = twx, wy = twy, z = to.z, map = to.map },
		liveTaxi = from == nil,
		faction = playerFaction,
		known = knownNodes(),
		seen = seenSet(), level = Nav.danger and Nav.danger.Level(), maybe = maybeTaxi,
		speed = Travel.GroundSpeed(ghost or timed == "escort"),
		hearth = inn,
		hearthName = bindName,
		hearthWait = inn and wait and wait > 0 and wait or nil,
		hearthLength = inn and ns.Compat and ns.Compat.GetItemBaseCooldown and ns.Compat.GetItemBaseCooldown(HEARTH_ITEM) or nil,
		noStone = wait == nil or nil,
		noHearth = noHearth or nil,
		teleports = teleports,
		items = Travel.PortalItems(),
		departure = departureFn(),
		walkOnly = ghost or timed == "escort",

		walkDanger = walkDanger(fc, fwx, fwy, tc, twx, twy),
	})
	if t0 then budgetSpent = budgetSpent + (clock() - t0) end
	local seconds
	if plan then seconds = plan[1] and (plan[1].seconds + plan[1].rest) or 0 end
	if work or offer or later then return seconds end
	if not hit then
		if #estimateOrder >= CACHE_MAX then estimates[table.remove(estimateOrder, 1)] = nil end
		estimateOrder[#estimateOrder + 1] = key
	end
	estimates[key] = { at = now, seconds = seconds }
	return seconds
end




function Nav.EstimateTravelCooperative(from, to, work)
	return Nav.EstimateTravel(from, to, false, false, work)
end










Travel.coarse = { CELL = 50, SECONDS = 60, cache = {}, order = {} }
function Nav.EstimateTravelCoarse(to)
	local key, fc, fwx, fwy, _, _, _, _, _, fz = Travel.EstimateKey(nil, to)
	if not key then return Nav.EstimateTravel(nil, to) end
	local K = Travel.coarse
	local known, seen = 0, 0
	for _ in pairs(knownNodes()) do known = known + 1 end
	for _ in pairs(seenSet()) do seen = seen + 1 end
	local C = ns.Compat
	local wait = hearthWait()
	local cell = format("%d:%d:%d:%s%s|%d:%d:%s:%d:%s", fc, floor(fwx / K.CELL), floor(fwy / K.CELL), fz and floor(fz / 10) or "?",
		key:match(">.*$") or key, known, seen, tostring(C and C.GetBindLocation and C.GetBindLocation()), #(teleportList() or {}),
		wait == nil and "-" or wait > 0 and "w" or "r")
	local now = GetTime()
	local hit = K.cache[cell]
	if hit and now - hit.at < K.SECONDS then return hit.seconds end
	local seconds = Nav.EstimateTravel(nil, to)
	if not hit then
		if #K.order >= CACHE_MAX then K.cache[table.remove(K.order, 1)] = nil end
		K.order[#K.order + 1] = cell
	end
	K.cache[cell] = { at = now, seconds = seconds }
	return seconds
end



function Nav.WouldCastTeleport(from, to, t)
	local tc, twx, twy = pointWorld(to)
	local fc, fwx, fwy = pointWorld(from)
	if not (tc and fc) then return false end
	refreshFaction()
	local wait = hearthWait()
	local inn, bindName
	if wait then inn, bindName = bindInn() end
	local plan = Nav.PlanRoute({
		c = fc, wx = fwx, wy = fwy, z = from.z, map = from.map,
		target = { c = tc, wx = twx, wy = twy, z = to.z, map = to.map },
		faction = playerFaction,
		known = knownNodes(),
		seen = seenSet(), level = Nav.danger and Nav.danger.Level(), maybe = maybeTaxi,
		speed = RUN_SPEED,
		hearth = inn,
		hearthName = bindName,
		hearthWait = inn and wait and wait > 0 and wait or nil,
		hearthLength = inn and ns.Compat and ns.Compat.GetItemBaseCooldown and ns.Compat.GetItemBaseCooldown(HEARTH_ITEM) or nil,
		noStone = wait == nil or nil,
		teleports = { { spell = t.spell, name = t.name, cast = t.cast, to = t.to, ready = 0 } },
		items = Travel.PortalItems(),
		departure = departureFn(),
		walkDanger = walkDanger(fc, fwx, fwy, tc, twx, twy),
	})
	for _, leg in ipairs(plan or {}) do
		if leg.kind == "teleport" and leg.spell == t.spell then return true end
	end
	return false
end













Travel.VIA_REACH, Travel.VIA_DETOUR, Travel.VIA_SLACK, Travel.VIA_MOVE, Travel.VIA_FLOOR = 40, 1.5, 30, 100, 8
function Nav.ViaJudge(v, to, pc, px, py)
	local tc, twx, twy = pointWorld(to)
	if not (tc and pc and v and v.c) or onTaxi() then return nil end
	local dP, dPV = yards(pc, px, py, tc, twx, twy), yards(pc, px, py, v.c, v.wx, v.wy)
	if dP == huge or dPV == huge then return nil end
	local W = Nav.walk
	local pz = W and W.Floor and W.Floor(pc, px, py)
	if type(pz) ~= "number" then pz = nil end
	local function floorOf(z) return not (pz and type(z) == "number" and math.abs(pz - z) > Travel.VIA_FLOOR) end
	if dPV <= Travel.VIA_REACH and floorOf(v.z) then return "reached" end
	if v.detour then
		if dP <= Travel.VIA_REACH and floorOf(to.z) then return "passed" end
		return "keep"
	end

	if dPV <= Travel.VIA_REACH then return "keep" end
	local dV = yards(v.c, v.wx, v.wy, tc, twx, twy)
	if dV < dP and dPV + dV <= dP * Travel.VIA_DETOUR then return "keep" end
	return "passed"
end







Travel.viaVerdicts = {}
function Travel.ViaFaster(v, to, pc, px, py)
	if not (ns.Get("nav.travel") and not Nav.HandedOff()) then return false, false end
	local tc, twx, twy = pointWorld(to)
	local key = format("%d:%.1f:%.1f>%d:%.1f:%.1f", v.c, v.wx, v.wy, tc, twx, twy)
	local m = Travel.viaVerdicts[key]
	if not m or yards(pc, px, py, m.pc, m.px, m.py) > Travel.VIA_MOVE then
		m = { pc = pc, px = px, py = py, b = m and m.b }
		Travel.viaVerdicts[key] = m
	end
	if m.direct == nil then
		m.direct = Nav.EstimateTravel(nil, to) or false
	elseif not v.detour and m.a == nil then
		m.a = Nav.EstimateTravel(nil, v) or false
	elseif not v.detour and m.b == nil then
		m.b = Nav.EstimateTravel(v, to) or false
	end
	local direct = m.direct
	if v.detour then
		return direct and direct * Travel.VIA_DETOUR + Travel.VIA_SLACK < yards(pc, px, py, tc, twx, twy) / Travel.GroundSpeed() or false, false
	end
	if m.a == nil or m.b == nil then return false, true end
	return direct and m.a and m.b and direct * Travel.VIA_DETOUR + Travel.VIA_SLACK < m.a + m.b or false, false
end





function Nav.ViaPick(vias, to, pc, px, py)
	local tc, twx, twy = pointWorld(to)
	if not (tc and pc and vias) then return nil, 0 end
	for i = 2, #vias do
		local a, v = vias[i - 1], vias[i]
		v.detour = yards(a.c, a.wx, a.wy, v.c, v.wx, v.wy) + yards(v.c, v.wx, v.wy, tc, twx, twy)
			> yards(a.c, a.wx, a.wy, tc, twx, twy) * Travel.VIA_DETOUR or nil
	end
	local done = 0
	for i, v in ipairs(vias) do
		if not v.gone then
			local verdict = Nav.ViaJudge(v, to, pc, px, py)
			if verdict == nil then return nil, done end
			if verdict == "keep" then
				local faster, pending = Travel.ViaFaster(v, to, pc, px, py)
				if faster then return nil, #vias end
				return v, done, pending
			end
		end
		done = i
	end
	return nil, done
end


function Travel.Active()
	return legs ~= nil and #legs > 1 and ci <= #legs
end

function Travel.CurrentLeg()
	return legs and legs[ci]
end




function Travel.LegWait(leg)
	if type(leg) ~= "table" then return nil end
	if leg.kind == "hearth" then return hearthWait() or 0 end
	if leg.kind ~= "teleport" or not leg.spell then return nil end
	local C = ns.Compat
	local start, duration = 0, 0
	if C and C.GetSpellCooldown then start, duration = C.GetSpellCooldown(leg.spell) end
	if type(start) ~= "number" or type(duration) ~= "number" or start <= 0 or duration <= GCD then return 0 end
	local left = start + duration - GetTime()
	return left > 0 and left or 0
end


function Travel.Clock(secs)
	local s = math.ceil((secs or 0) - 1e-6)
	if s < 0 then s = 0 end
	return format("%d:%02d", floor(s / 60), s % 60)
end




function Travel.LegLabel(leg)
	local wait = Travel.LegWait(leg)
	if not wait or wait <= 0 then return leg and leg.label end
	if leg.kind == "hearth" then return format(L["Wait %s for your Hearthstone, then hearth to %s"], Travel.Clock(wait), leg.name or "") end
	return format(L["Wait %s, then cast %s"], Travel.Clock(wait), leg.spellName or "")
end



function Travel.WaitText(leg)
	local wait = Travel.LegWait(leg)
	if not wait or wait <= 0 then return nil end
	if leg.kind == "hearth" then return format(L["Hearthstone ready in %s"], Travel.Clock(wait)) end
	return format(L["%s ready in %s"], leg.spellName or "", Travel.Clock(wait))
end



function Travel.LegIcon(leg)
	if type(leg) ~= "table" then return nil end
	local C = ns.Compat
	if not C then return nil end
	if leg.kind == "teleport" and leg.spell then return C.SpellIcon and C.SpellIcon(leg.spell) or nil end
	if leg.kind == "hearth" then return C.ItemIcon and C.ItemIcon(leg.item or HEARTH_ITEM) or nil end
	return nil
end


function Travel.CastWaits()
	if not (legs and ci) then return false end
	for k = ci, #legs do
		local wait = Travel.LegWait(legs[k])
		if wait and wait > 0 then return true end
	end
	return false
end





function Travel.WatchWait()
	if Travel.CastWaits() then
		if Travel.waitTicker then return end
		Travel.waitTicker = ns.NewTicker(1, function()
			local still = Travel.CastWaits()
			if not still and Travel.waitTicker then
				Travel.waitTicker:Cancel()
				Travel.waitTicker = nil
			end
			ns.Fire("ROUTE_WAIT", still)
		end)
	elseif Travel.waitTicker then
		Travel.waitTicker:Cancel()
		Travel.waitTicker = nil
	end
end
ns.On("ROUTE_CHANGED", Travel.WatchWait)
ns.On("ROUTE_ADVANCED", Travel.WatchWait)








function Travel.Stop()
	if not Travel.Active() then return nil end
	local k = ci
	while k < #legs and legs[k].via do k = k + 1 end
	local leg = legs[k]
	local kind = leg.kind
	if leg.taxiOffer then return nil end
	if kind == "walk" then
		if k == #legs then return nil end
		return leg.to, leg.label
	end
	if kind == "hearth" or kind == "teleport" then return leg.to, leg.label end
	return leg.from, leg.label
end











local FLOOR_DZ, FLAT_ARRIVE = 20, 5
local function offFloor(to, pc, px, py, d, dock, reach)

	if not to.z or Travel.place then return false end
	local W = Nav.walk
	local fz = W and W.Floor and W.Floor(pc, px, py)
	if to.chain and Travel.ObservedFloor(pc) == nil then fz = nil end
	if fz then return fz - to.z > FLOOR_DZ or to.z - fz > FLOOR_DZ end
	return d > (dock and reach or FLAT_ARRIVE)
end





local function boardingRide(leg, pc, px, py)
	local ride = legs and legs[ci + 1]
	local f, t = ride and ride.from, leg and leg.to
	if not (leg and leg.kind == "walk" and ride and ride.kind == "lift" and f and t and f.c == t.c and f.wx == t.wx and f.wy == t.wy) then return nil end
	if not pc then
		local C = ns.Compat
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	end
	if not pc then return nil end
	local d = yards(pc, px, py, t.c, t.wx, t.wy)
	if d > LIFT_LEAVE then return nil end
	if f.z then
		local z = Travel.ObservedFloor(pc)
		if z and math.abs(z - f.z) > DECK_DZ then return nil end
	end
	return ride
end



local function departureCaption(leg)
	local X = ns.Transit
	if not (X and X.Caption) then return nil end
	if leg.transport and leg.kind ~= "portal" then


		if boarded then
			local C = ns.Compat
			local pc, px, py
			if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
			local from = leg.from
			if not pc or yards(pc, px, py, from.c, from.wx, from.wy) > BOARD then return nil end
		end
		return X.Caption(leg.kind, leg.transport.id, transitNow(), leg.side)
	end
	if leg.crossing and X.LiftNear then
		local from = leg.from
		local lift = X.LiftNear(from.c, from.wx, from.wy)
		if lift then return X.Caption("lift", lift, transitNow(), nil) end
	end
	if leg.kind == "lift" and leg.lift then return X.Caption("lift", leg.lift, transitNow(), leg.side) end
	return nil
end



function Travel.CurrentLabel()
	local leg = legs and legs[ci]
	if not leg then return nil end
	if leg.underway and leg.rideLabel then return leg.rideLabel end
	leg = boardingRide(leg) or leg
	local caption = departureCaption(leg)
	if caption and leg.label then return leg.label .. "\n" .. caption end
	return caption or Travel.LegLabel(leg)
end





function Travel.Remaining(dist, measured)
	local leg = legs and legs[ci]
	if not leg then return nil end
	local here = leg.seconds
	if leg.kind == "walk" then
		if dist then here = dist * (measured and 1 or WALK_DETOUR) / runSpeed() end
	else
		here = here - (GetTime() - legSince)
		if here < 0 then here = 0 end
	end
	return here + leg.rest
end





function Travel.Progress()
	local leg = legs and legs[ci]
	if not leg then return nil end
	if leg.kind == "walk" then
		local y = progressYards
		if ci == #legs or not y then
			local to = leg.to
			local W = Nav.walk
			y = W and W.Left(to.c, to.wx, to.wy)
			if not y then
				local C = ns.Compat
				local pc, px, py
				if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
				local d = pc and yards(pc, px, py, to.c, to.wx, to.wy)
				y = d and d < huge and d * WALK_DETOUR or nil
			end
		end
		if y then return y / runSpeed(), y end
	end
	local s = leg.seconds - (GetTime() - legSince)
	return s > 0 and s or 0, leg.yards
end

local function advance()
	ci = ci + 1
	boarded, atLift = false, false
	progressYards, legSince = nil, GetTime()
	Travel.version = Travel.version + 1
	ns.Fire("ROUTE_ADVANCED", legs, ci)
end








local HANDMADE_NEAR = 30
local LIFT_SECONDS = 30


local RIDE = { bottom = L["Ride the elevator up"], top = L["Ride the elevator down"] }




local function chainLifts(route)
	if not route then return route end
	local X = ns.Transit
	local changed = false
	for k, leg in ipairs(route) do
		local a, b = leg.from, leg.to
		if leg.kind == "walk" and a and b and a.chain and a.chain == b.chain and (a.idx - b.idx == 1 or b.idx - a.idx == 1)
			and a.z and b.z and (a.z - b.z >= 20 or b.z - a.z >= 20) and yards(a.c, a.wx, a.wy, b.c, b.wx, b.wy) <= 15 then
			local side = a.z < b.z and "bottom" or "top"
			leg.kind, leg.label, leg.side = "lift", RIDE[side], side
			leg.lift = X and X.LiftNear and X.LiftNear(a.c, a.wx, a.wy) or nil
			leg.handmade, leg.waypoint, leg.radius, leg.step, leg.crossing = nil, nil, nil, nil, nil
			local wait, ride
			if leg.lift and X.NextDeparture then wait, ride = X.NextDeparture("lift", leg.lift, nil, side) end
			leg.seconds = (wait and ride) and floor(wait + ride + 0.5) or LIFT_SECONDS
			changed = true
			local before = route[k - 1]
			local bt = before and before.to
			if bt and before.kind == "walk" and bt.c == a.c and bt.wx == a.wx and bt.wy == a.wy then before.label = L["Walk to the lift"] end
		end
	end
	if changed then
		local rest = 0
		for k = #route, 1, -1 do
			route[k].rest = rest
			rest = rest + route[k].seconds
		end
	end
	return route
end
















local function walksOnly(legs)
	for _, l in ipairs(legs) do
		if l.kind ~= "walk" then return false end
	end
	return true
end
local function total(legs)
	return legs[1].seconds + legs[1].rest
end
function Nav.PlanRoute(p)
	local legs, _, discounted = planRoute(p)
	if discounted and legs and legs[1] and not p.walkOnly and walksOnly(legs) then
		local q = {}
		for k, v in pairs(p) do q[k] = v end
		q.timeWalks, q.places = true, nil
		local timed = planRoute(q)
		if timed and timed[1] and not walksOnly(timed) and total(timed) < total(legs) then legs, p = timed, q end
	end
	local first = legs and legs[1]
	if first and (first.kind == "hearth" or first.bind) then
		local q = {}
		for k, v in pairs(p) do q[k] = v end
		q.noHearth = true
		local other = planRoute(q)
		local trip = other and (other[1] and other[1].seconds + other[1].rest or 0)
		local saved = trip and trip - (first.seconds + first.rest)
		if trip and (trip < HEARTH_MIN_TRIP or saved < (p.hearthHeld and 0 or HEARTH_MARGIN)) then
			legs = other
		elseif saved then
			first.label = format(L["%s: saves %d min"], first.label, floor(saved / 60))
		end
	end
	return chainLifts(legs)
end

local CHOKE_TO = {
	gate = L["Through the gate into %s"],
	bridge = L["Cross the bridge to %s"],
	tunnel = L["Through the tunnel to %s"],
	pass = L["Through the pass to %s"],
	cave = L["Walk to the %s cave mouth"],
	building = L["Walk to the %s entrance"],
	lift = L["Walk to %s"],
}
local CHOKE_IN = {
	gate = L["Through the gate in %s"],
	bridge = L["Cross the bridge in %s"],
	tunnel = L["Through the tunnel in %s"],
	pass = L["Through the pass in %s"],
	cave = L["Walk to the cave mouth in %s"],
	building = L["Walk to the entrance in %s"],
	lift = L["Walk to the lift in %s"],
}
local CHOKE_BARE = {
	gate = L["Through the gate"],
	bridge = L["Cross the bridge"],
	tunnel = L["Through the tunnel"],
	pass = L["Through the pass"],
	cave = L["Walk to the cave mouth"],
	building = L["Walk to the entrance"],
	lift = L["Walk to the lift"],
}




Travel.CHOKE_RIDE = {
	to = { cave = L["Ride to the %s cave mouth"], building = L["Ride to the %s entrance"] },
	zone = { cave = L["Ride to the cave mouth in %s"], building = L["Ride to the entrance in %s"] },
	bare = { cave = L["Ride to the cave mouth"], building = L["Ride to the entrance"] },
}

local function present(s)
	return type(s) == "string" and s ~= "" and s ~= "Unknown" and s or nil
end


local function stopZone(s, c)
	local z = present(s.zone)
	if z then return z end
	local map = mapZoneOf(nil, c, s.wx, s.wy)
	if map then return present(zoneName(map)) end
	local here = playerMap()
	local C = ns.Compat
	return here and C and C.GetMapName and present(C.GetMapName(here)) or nil
end




local INN_DOOR = 30

local function innDoor(c, wx, wy)
	if not (c and wx and wy) then return false end
	for _, inn in ipairs(inns) do
		if inn.c == c and inn.wx and inn.wy and yards(c, wx, wy, inn.c, inn.wx, inn.wy) <= INN_DOOR then return true end
	end
	return false
end


local function stopLabel(s, c)
	local kind = CHOKE_BARE[s.kind] and s.kind or "pass"

	local ride = not (isGhost() or questTimed == "escort") and ns.CanRide and ns.CanRide() and Travel.CHOKE_RIDE or nil
	local place = s.kind == "lift" and present(s.name) or present(s.to) or present(s.name)
	if place then
		if s.kind == "lift" and (s.side == "top" or s.side == "bottom") then
			place = format(s.side == "top" and L["%s, Top"] or L["%s, Bottom"], place)
		elseif s.kind == "building" and innDoor(c, s.wx, s.wy) then
			place = format(L["%s Inn"], place)
		elseif s.kind == "building" or s.kind == "cave" then



			local C, sub = ns.Compat, nil
			if C and C.GetZoneText then sub = select(2, C.GetZoneText()) end
			if sub == place then return ride and ride.bare[kind] or CHOKE_BARE[kind] end
		end
		local caption = ride and ride.to[kind] or CHOKE_TO[kind]

		if caption:find("the %s", 1, true) then place = place:gsub("^The ", "") end
		return format(caption, place)
	end
	local zone = stopZone(s, c)
	if zone then return format(ride and ride.zone[kind] or CHOKE_IN[kind], zone) end
	return ride and ride.bare[kind] or CHOKE_BARE[kind]
end


local function handmadeNear(c, wx, wy, whole)
	local to = whole.to
	if (whole.waypoint or whole.step == "goto") and yards(c, wx, wy, to.c, to.wx, to.wy) <= HANDMADE_NEAR then return true end
	for _, e in ipairs(crossEnds) do
		if yards(c, wx, wy, e.c, e.wx, e.wy) <= HANDMADE_NEAR then return true end
	end
	for _, ch in ipairs(chains) do
		for _, nd in ipairs(ch.nodes) do
			if yards(c, wx, wy, nd.c, nd.wx, nd.wy) <= HANDMADE_NEAR then return true end
		end
	end
	return false
end


local function relink()
	setRests()
	progressYards = nil
	Travel.version = Travel.version + 1
	ns.Fire("ROUTE_CHANGED", legs)
end



function Travel.PricePaths()
	if not pricePaths() then return false end
	Travel.version = Travel.version + 1
	ns.Fire("ROUTE_CHANGED", legs)
	return true
end










function Travel.NoteWalk(c, x, y, total, start)
	if not (type(total) == "number" and total == total and total >= 0 and total < huge) then return false end
	local target, w = Nav.GetTarget(), Travel.walked
	if w.target ~= target then w.target, w.yards, w.places = target, nil, {} end
	if start then
		w.c, w.x, w.y, w.yards, w.moved = c, x, y, total, 0
		return true
	end
	local list = w.places
	for _, e in ipairs(list) do
		if e.c == c and e.wx == x and e.wy == y then
			e.yards = total
			return true
		end
	end
	if #list < 32 then list[#list + 1] = { c = c, wx = x, wy = y, yards = total } end
	return true
end


function Travel.WalkMeasured(whole, c, x, y, total)
	local tc, tx, ty = Nav.GetTargetWorld()
	if not (tc == c and (tx - x) * (tx - x) + (ty - y) * (ty - y) <= 1) then return end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if pc ~= c or not Travel.NoteWalk(pc, px, py, total, true) then return end
	if not whole.walkTried and total / Travel.walkSpeed > (whole.straightSeconds or whole.seconds or 0) + 20 then
		whole.walkTried = true
		if not dirty then dirty = "zone" end
	end
end


function Travel.WalkPriced(leg, yd)
	local from = leg.from
	if Travel.NoteWalk(from.c, from.wx, from.wy, yd) and yd / Travel.walkSpeed > (leg.seconds or 0) + 20 and not dirty then dirty = "zone" end
end



function Travel.WalkedLeft(target, pc, px, py)
	local w = Travel.walked
	if not (target and w.target == target and w.yards and w.c == pc) then return nil end
	local left = w.yards - w.moved - yards(pc, px, py, w.c, w.x, w.y)
	return left > 0 and left or nil
end


function Travel.Walked(target)
	local w = Travel.walked
	return target and w.target == target and w.places[1] and w.places or nil
end










local function spreadAvoided(pieces, hubs)
	local avoided = type(hubs) == "table" and hubs.avoided
	if type(avoided) ~= "table" or #avoided == 0 then return end
	local walks, mine = {}, {}
	for _, piece in ipairs(pieces) do
		if piece.kind == "walk" then
			walks[#walks + 1] = piece
			mine[piece] = {}
		end
	end
	if #walks == 0 then return end
	for _, town in ipairs(avoided) do
		local best, near = walks[1], huge
		if type(town.x) == "number" and type(town.y) == "number" then
			for _, piece in ipairs(walks) do
				local a, b = piece.from, piece.to
				local dx, dy = b.wx - a.wx, b.wy - a.wy
				local len = dx * dx + dy * dy
				local t = len > 0 and ((town.x - a.wx) * dx + (town.y - a.wy) * dy) / len or 0
				t = t < 0 and 0 or (t > 1 and 1 or t)
				local ex, ey = a.wx + dx * t - town.x, a.wy + dy * t - town.y
				local d = ex * ex + ey * ey
				if d < near then best, near = piece, d end
			end
		end
		mine[best][#mine[best] + 1] = town
	end
	for _, piece in ipairs(walks) do
		local own = {}
		for i = 1, #hubs do own[i] = hubs[i] end
		if #mine[piece] > 0 then own.avoided = mine[piece] end
		piece.hubs = (#own > 0 or own.avoided) and own or nil
	end
end




function Travel.SplitWalk(c, x, y, stops, total, hubs)
	local leg = legs and legs[ci]
	if not leg or leg.kind ~= "walk" or leg.handmade or type(stops) ~= "table" then return false end
	local parent = leg.parent
	local whole = parent and parent.leg or leg
	local to = whole.to
	if to.c ~= c or (to.wx - x) * (to.wx - x) + (to.wy - y) * (to.wy - y) > 1 then return false end
	Travel.WalkMeasured(whole, c, x, y, total)
	if type(hubs) ~= "table" or (#hubs == 0 and not (type(hubs.avoided) == "table" and #hubs.avoided > 0)) then hubs = nil end




	local onward = whole.passes ~= nil and whole.crossing == nil
	local kept = {}
	for _, s in ipairs(stops) do
		if s.kind == "lift" or not (onward or handmadeNear(c, s.wx, s.wy, whole)) then kept[#kept + 1] = s end
	end
	if #kept == 0 and not parent then
		if type(total) ~= "number" or total ~= total or total < 0 or total == huge then return false end
		local py, ps = floor(total + 0.5), floor(total / Travel.walkSpeed + 0.5)
		if leg.yards == py and leg.seconds == ps and sameHubs(leg.hubs, hubs) then return false end
		if not leg.straightSeconds then leg.straightYards, leg.straightSeconds = leg.yards, leg.seconds end
		leg.yards, leg.seconds, leg.hubs = py, ps, hubs
		relink()
		return true
	end
	local P = { c = c, wx = x, wy = y, leg = whole }
	local pieces, from, doneYards, doneSecs = {}, leg.from, 0, 0
	local X = ns.Transit
	local now = transitNow()
	for _, s in ipairs(kept) do
		local at = point(nil, c, s.wx, s.wy)
		local secs = floor(s.along / Travel.walkSpeed + 0.5)
		pieces[#pieces + 1] = {
			kind = "walk", from = from, to = at, label = stopLabel(s, c), step = s.kind,
			choke = { kind = s.kind, name = present(s.to) or present(s.name) or stopZone(s, c) },
			radius = s.r, seg = s.seg, stop = s.stop, tail = total - s.along, parent = P, entry = s.entry,
			yards = floor(s.along - doneYards + 0.5), seconds = secs - doneSecs,
			hubs = hubs,
		}
		doneYards, doneSecs, from = s.along, secs, at
		if s.kind == "lift" then
			local other = point(nil, c, s.endX or s.wx, s.endY or s.wy)
			at.z, other.z = s.z, s.endZ
			local wait, ride
			if X and X.NextDeparture and s.lift then wait, ride = X.NextDeparture("lift", s.lift, now + secs, s.side) end
			pieces[#pieces + 1] = {
				kind = "lift", from = at, to = other, parent = P, lift = s.lift, side = s.side,
				label = RIDE[s.side] or L["Ride the elevator"],
				seconds = (wait and ride) and floor(wait + ride + 0.5) or LIFT_SECONDS,
				yards = floor(yards(c, at.wx, at.wy, c, other.wx, other.wy) + 0.5),
			}
			from = other
		end
	end
	local totalSecs = floor(total / Travel.walkSpeed + 0.5)
	pieces[#pieces + 1] = {
		kind = "walk", from = from, to = whole.to, label = whole.label, step = whole.step,
		radius = whole.radius, waypoint = whole.waypoint, via = whole.via, tail = 0, parent = P,
		yards = floor(total - doneYards + 0.5), seconds = totalSecs - doneSecs,
		hubs = hubs,
	}

	spreadAvoided(pieces, hubs)
	local m = ci
	if parent then
		while legs[m + 1] and legs[m + 1].parent == parent do m = m + 1 end
	end
	local out = {}
	for k = 1, ci - 1 do out[k] = legs[k] end
	for _, piece in ipairs(pieces) do out[#out + 1] = piece end
	for k = m + 1, #legs do out[#out + 1] = legs[k] end
	legs = out
	relink()
	return true
end




function Travel.RestoreWalk(c, x, y)
	local leg = legs and legs[ci]
	if not (leg and leg.kind == "walk" and leg.straightSeconds) then return false end
	local to = leg.to
	if to.c ~= c or (to.wx - x) * (to.wx - x) + (to.wy - y) * (to.wy - y) > 1 then return false end
	leg.yards, leg.seconds, leg.hubs = leg.straightYards, leg.straightSeconds, nil
	leg.straightYards, leg.straightSeconds = nil, nil
	relink()
	return true
end











function Travel.WalkUnreachable(c, x, y)
	local target = Nav.GetTarget()
	local tc, tx, ty = Nav.GetTargetWorld()
	if target and tc == c and (tx - x) * (tx - x) + (ty - y) * (ty - y) <= 1 then
		if noWalkFor ~= target then noWalkFor, noWalk, noDirect = target, {}, false end
		if noDirect then return false end
		noDirect = true
		return Travel.Remeasured()
	end
	local leg = legs and legs[ci]
	if not (leg and leg.kind == "walk") then return false end
	local parent = leg.parent
	local to = (parent and parent.leg or leg).to
	if to.c ~= c or (to.wx - x) * (to.wx - x) + (to.wy - y) * (to.wy - y) > 1 then return false end
	local m = ci
	if parent then
		while legs[m + 1] and legs[m + 1].parent == parent do m = m + 1 end
	end
	local nextLeg = legs[m + 1]
	local portal = nextLeg and nextLeg.kind == "portal" and nextLeg.transport
	if not portal then return false end
	if noWalkFor ~= target then noWalkFor, noWalk, noDirect = target, {}, false end
	if noWalk[portal] then return false end
	noWalk[portal] = true
	return Travel.Remeasured()
end



















function Travel.NearWalk(along, sx, sy)
	if nearWalk.ok ~= nil then return false end
	nearWalk.job = nil
	local tc, tx, ty, tz = Nav.GetTargetWorld()
	local straight = tc and type(sx) == "number" and type(sy) == "number" and yards(tc, sx, sy, tc, tx, ty)
	if not (type(along) == "number" and straight) then
		nearWalk.ok = false
		return false
	end
	if along <= straight * nearWalk.SLACK + nearWalk.PAD then
		nearWalk.ok = true
		return Travel.Remeasured()
	end
	local W, last = Nav.walk, legs and legs[#legs]
	local from = last and #legs > ci and last.kind == "walk" and last.from
	if along > 2 * nearWalk.HOLD - straight or not (from and from.c == tc and W and W.Probe) then
		nearWalk.ok = false
		return false
	end
	local before, target = 0, nearWalk.target
	for k = ci, #legs - 1 do before = before + (legs[k].seconds or 0) end
	nearWalk.job = W.Probe(from.c, from.wx, from.wy, tx, ty, tz, function(rest)
		if nearWalk.target ~= target or nearWalk.ok ~= nil then return end
		nearWalk.job = nil
		nearWalk.ok = type(rest) == "number" and along / Travel.walkSpeed < before + rest / Travel.walkSpeed
		if nearWalk.ok then Travel.Remeasured() end
	end, true, from.z)
	if not nearWalk.job then nearWalk.ok = false end
	return false
end




function Travel.SkipReplans(leg)
	local kind = leg.kind
	return kind == "hearth" or (kind == "teleport" and leg.spell ~= nil)
		or (kind == "fly" and leg.from ~= nil and leg.from.id ~= nil)
		or (leg.transport ~= nil and kind ~= "lift")
end










local function passCrossing(id, side, through)
	local target = Nav.GetTarget()
	if skipFor ~= target then
		skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, behind = {}, cross = {} }
	end
	local cross = skipped.cross
	for _, e in ipairs(crossEnds) do
		if e.id == id and e.side == side then cross[e] = through and "through" or cross[e] or true end
	end
	skipFor = target
end





function Travel.SkipLeg()
	local leg = legs and legs[ci]
	if not leg then return false end
	if not Travel.SkipReplans(leg) then



		local nextLeg = legs[ci + 1]
		local id, side = nextLeg and nextLeg.crossing, nextLeg and nextLeg.side
		if leg.waypoint and id then
			passCrossing(id, side)
		elseif leg.waypoint then
			dirty = true
		end
		advance()
		return true
	end
	local kind = leg.kind
	if kind == "hearth" then
		skipped.hearth = true
	elseif kind == "teleport" then
		skipped.spells[leg.spell] = true
	elseif kind == "fly" then
		skipped.taxi[leg.from.id] = true
	else
		skipped.transports[leg.transport] = true
	end
	skipFor = Nav.GetTarget()
	Travel.Replan()
	return true
end













function Travel.Behind(node, transport)
	local target = Nav.GetTarget()
	if not (target and (node or transport)) then return end
	if skipFor ~= target then
		skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, behind = {}, cross = {} }
	end
	if node then skipped.behind[node.id] = true end
	if transport then skipped.transports[transport] = true end
	skipFor = target
end
function Travel.TakeOff()
	local leg = legs and legs[ci]
	local node = leg and leg.kind == "fly" and leg.from and taxi[leg.from.id]
	if not node then
		local C = ns.Compat
		local pc, px, py
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
		local best = LEARN_FP
		for _, t in ipairs(pc and taxiList or {}) do
			local d = yards(pc, px, py, t.c, t.wx, t.wy)
			if d <= best then best, node = d, t end
		end
	end
	Travel.leaving, Travel.leavingFor = node, Nav.GetTarget()
end
function Travel.Landed()
	local node, target = Travel.leaving, Travel.leavingFor
	Travel.leaving, Travel.leavingFor = nil, nil
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end

	Travel.LearnAt(pc, px, py)





	if pc and skipFor == Nav.GetTarget() then
		for id in pairs(skipped.behind) do
			local t = taxi[id]
			if t and yards(pc, px, py, t.c, t.wx, t.wy) <= LEARN_FP then
				skipped.behind = {}
				return
			end
		end
	end
	if not (node and target == Nav.GetTarget()) then return end
	if pc and yards(pc, px, py, node.c, node.wx, node.wy) <= LEARN_FP then return end
	Travel.Behind(node)
end






local RIDES = { boat = true, zeppelin = true, airship = true, tram = true }


function Travel.Inside(pc, px, py)
	local a = Travel.place and Travel.places[Travel.place]
	if a and not a.subzone and a.c == pc and Travel.InBox(a, px, py) then return Travel.place end
	for id, area in pairs(Travel.places) do
		if area.subzone and area.c == pc and Travel.InBox(area, px, py) then
			local C = ns.Compat
			local subzone = C and C.GetZoneText and select(2, C.GetZoneText())
			local name = C and C.GetAreaName and C.GetAreaName(area.subzone)
			if (subzone and subzone == name) or (not subzone and a == area) then
				Travel.place = id
				return id
			end
		end
	end
	Travel.place = nil
	return nil
end








function Travel.Placed(pc, px, py)
	local JUMP, FAST, LAND, GAP = 3, 40, 2, 1
	local s, now, was = Travel.seen, GetTime(), Travel.place
	if s.c == pc and now - s.t <= GAP then
		local d = yards(pc, px, py, s.c, s.x, s.y)

		if d >= JUMP and (now <= s.t or d / (now - s.t) >= FAST) then
			for _, t in ipairs(portals) do
				local a, b = t.a, t.b
				if b.c == pc and yards(pc, px, py, b.c, b.wx, b.wy) <= LAND then
					local into = Travel.ZoneOf(b.map, b.c, b.wx, b.wy, nil, b.z, b.area)
					if Travel.places[into] then
						Travel.place = into
					elseif Travel.places[Travel.ZoneOf(a.map, a.c, a.wx, a.wy, nil, a.z, a.area)] then
						Travel.place = nil
					end
				end
			end
		end
	end
	s.c, s.x, s.y, s.t = pc, px, py, now
	Travel.Inside(pc, px, py)
	return Travel.place ~= was
end

function Travel.Aim(pc, px, py)
	if not Travel.Active() then return nil end

	if Travel.Placed(pc, px, py) and not (legs[ci] and legs[ci].place ~= nil) then dirty = true end
	while legs[ci] do
		local leg = legs[ci]
		local kind = leg.kind
		if kind == "walk" then
			if ci == #legs then return nil end
			local to = leg.to
			local W = Nav.walk
			local P = leg.parent
			local passed = P ~= nil and W ~= nil and W.Passed(P.c, P.wx, P.wy, leg.seg)




			if P ~= nil and not passed then
				local de = yards(pc, px, py, P.c, P.wx, P.wy)
				if de <= FLAT_ARRIVE and not offFloor(P.leg.to, pc, px, py, de, false, FLAT_ARRIVE) then passed = true end
			end

			local ride = legs[ci + 1]
			local boarding = boardingRide(leg, pc, px, py)
			local near = boarding ~= nil
			if near ~= atLift then
				atLift = near
				Travel.version = Travel.version + 1
			end


			local from = leg.from
			if leg.crossing and from.z and W and W.Floor and yards(pc, px, py, from.c, from.wx, from.wy) <= (leg.radius or REACH) then
				local fz = W.Floor(pc, px, py)
				if fz and (fz - from.z > FLOOR_DZ or from.z - fz > FLOOR_DZ) then dirty = true end
			end
			local d, reach = yards(pc, px, py, to.c, to.wx, to.wy), leg.radius or REACH
			local dock = ride ~= nil and RIDES[ride.kind] == true
			local wrongDeck = ride and ride.kind == "lift" and to.z and not near
			if wrongDeck or (not passed and (d > reach or offFloor(to, pc, px, py, d, dock, reach))) then

				local whole = P and P.leg or leg
				local checked = whole.corpseGround
				if W then
					local gc, gx, gy, gz = to.c, to.wx, to.wy, to.z
					if P then gc, gx, gy, gz = P.c, P.wx, P.wy, P.leg.to.z end

					local wc, wx, wy, left, unmapped = W.Aim(pc, px, py, gc, gx, gy, leg.handmade, gz, P and leg.stop, checked)


					if unmapped == "routing" then
						if checked then return "routing" end
						return "routing", gc, gx, gy
					end

					if unmapped then Nav.noWalk = "unmapped" end
					if wc then
						left = left - (leg.tail or 0)
						if left < 0 then left = 0 end
						progressYards = left
						return "walk", wc, wx, wy, left
					end
				end
				if checked then Nav.noWalk = Nav.noWalk or "unmapped" end
				progressYards = yards(pc, px, py, to.c, to.wx, to.wy) * WALK_DETOUR
				return "walk", to.c, to.wx, to.wy
			end



			if leg.waypoint then dirty = true end

			if to.chain and to.z and W and W.AtNode and Travel.ObservedFloor(pc) == nil then W.AtNode(pc, to.wx, to.wy, to.z) end
			local nx = legs[ci + 1]
			if leg.passes then
				passCrossing(leg.passes, leg.passSide, true)
			elseif leg.waypoint and nx and nx.crossing then
				passCrossing(nx.crossing, nx.side)
			end
			advance()
		elseif kind == "lift" then





			local from, to, C = leg.from, leg.to, ns.Compat
			local x, y, z, map
			if C and C.GetPlayerUnitPosition then x, y, z, map = C.GetPlayerUnitPosition() end
			local departed
			if not (z and from.z and to.z) then
				departed = yards(pc, px, py, from.c, from.wx, from.wy) > LIFT_LEAVE
			else
				local falling
				if IsFalling then
					local ok, value = pcall(IsFalling)
					falling = not ok or C.Readable(value) ~= false
				end
				if map == pc and map == to.c and not falling
					and not (C.IsOnTaxi and C.IsOnTaxi()) and not (C.IsSwimming and C.IsSwimming())
					and math.abs(z - to.z) < math.abs(z - from.z) then
					local d = yards(map, x, y, to.c, to.wx, to.wy)
					if d <= 8 and math.abs(z - to.z) <= DECK_DZ then leg.landingSeen = true end
					departed = leg.landingSeen and d > LIFT_LEAVE and math.abs(z - to.z) <= FLOOR_DZ
				else
					leg.landingSeen = nil
				end
			end
			if not departed then return "instruction", from.c, from.wx, from.wy end
			advance()
		elseif kind == "fly" then
			local from = leg.from
			if leg.taxiOffer then
				if leg.taxiOffer ~= Travel.BoardingAt(pc, px, py, leg.boardZ, playerFaction) then
					dirty = true
					return "routing"
				end
				return "instruction", pc, px, py
			end
			if yards(pc, px, py, from.c, from.wx, from.wy) > LEAVE then dirty = true end

			return "instruction", from.c, from.wx, from.wy
		else
			local to = leg.to
			local placed = leg.place
			if (placed ~= nil and Travel.place == (placed or nil)) or (placed == nil and yards(pc, px, py, to.c, to.wx, to.wy) <= DOCK_ARRIVE) then
				Travel.Behind(nil, leg.transport)
				advance()
			elseif kind == "hearth" or kind == "teleport" then
				return "instruction", to.c, to.wx, to.wy
			else
				local from = leg.from
				local d = yards(pc, px, py, from.c, from.wx, from.wy)
				if not boarded and d <= BOARD then
					boarded = true
					boardDeadline = GetTime() + 2 * (leg.seconds + 60)
				elseif boarded and GetTime() > boardDeadline then
					dirty = true
				elseif not boarded and d > LEAVE then
					dirty = true
				end



				if boarded and not leg.underway and leg.rideLabel and d > BOARD then
					local X = ns.Transit
					if d > LEAVE or (X and X.Carried and X.Carried()) then
						leg.underway = true
						legSince = GetTime() - math.max(0, leg.seconds - (leg.ride or leg.seconds))
						Travel.version = Travel.version + 1
					end
				end
				if leg.underway then return "instruction", to.c, to.wx, to.wy end
				return "instruction", from.c, from.wx, from.wy
			end
		end
	end
	return nil
end



local function riding()
	local leg = legs and legs[ci]
	return boarded and leg ~= nil and (leg.kind == "boat" or leg.kind == "zeppelin" or leg.kind == "airship" or leg.kind == "tram")
end

local function samePoint(a, b)
	return a == b or (a ~= nil and b ~= nil and a.c == b.c and a.wx == b.wx and a.wy == b.wy)
end



local function between(leg)
	return (leg.kind == "walk" and not leg.waypoint) or leg.kind == "lift"
end




local function sameWay(a, i, b, j)
	local first, other = a[i], b[j]
	local aEnd, bEnd = a[#a], b[#b]
	if aEnd and bEnd and (aEnd.parent and aEnd.parent.leg or aEnd).corpseGround ~= (bEnd.parent and bEnd.parent.leg or bEnd).corpseGround then return false end
	while true do
		while a[i] and between(a[i]) do i = i + 1 end
		while b[j] and between(b[j]) do j = j + 1 end
		local x, y = a[i], b[j]
		if not (x and y) then return x == y end
		if x.kind ~= y.kind or not samePoint(x.to, y.to) or x.crossing ~= y.crossing then return false end

		if x.kind ~= "hearth" and x.kind ~= "teleport" and x.kind ~= "walk" and not samePoint(x.from, y.from) then return false end
		i, j = i + 1, j + 1
	end
end



function Travel.RefusedTail(route, index, pc, px, py)
	local tail = route and route[#route]
	local current = route and route[index]
	local W = Nav.walk
	if not (tail and current and tail.kind == "walk" and W and W.Measured) then return false end
	local whole = tail.parent and tail.parent.leg or tail
	local to, from = whole.to, whole.from
	local tc, tx, ty, tz = Nav.GetTargetWorld()
	if not (to.c == tc and to.wx == tx and to.wy == ty and to.z == tz) then return false end
	local cost = W.Measured(tc, tx, ty, isGhost(), tz)
	if not cost then return false end
	if (current.parent and current.parent.leg or current) == whole then
		return pc and cost(pc, px, py, true, W.Floor and W.Floor(pc, px, py)) == false
	end
	return cost(from.c, from.wx, from.wy, false, from.z) == false
end






















local keep = { SAVES = 20, OFF = 25, AHEAD = 50, NEAR = 100, MAX = 4, HOLD = 10, ways = {} }
keepLive = function(old, i, progress, fresh, target, pc, px, py)
	local cur = old and old[i]
	if not (cur and cur.kind == "walk" and not cur.crossing and legsFor == target) then return false end
	if not (fresh and fresh[1]) then return not Travel.RefusedTail(old, i, pc, px, py) end
	if sameWay(fresh, 1, old, i) then return false end
	if fresh[1].corpseGround or Travel.RefusedTail(old, i, pc, px, py) then return false end
	if keep.target ~= target then keep.target, keep.ways, keep.switched = target, {}, nil end
	local W, P = Nav.walk, cur.parent
	local g = P or cur.to
	local gc, gx, gy = P and P.c or g.c, P and P.wx or g.wx, P and P.wy or g.wy
	local _, off
	if W and W.Progress then _, off = W.Progress(gc, gx, gy) end
	local along
	if off == nil and W and W.Searches and W.Searches(pc) and gc == pc then
		if not (keep.switched and GetTime() - keep.switched < keep.HOLD) then
			keep.switched = GetTime()
			return false
		end
		along = yards(pc, px, py, gc, gx, gy) * WALK_DETOUR - (cur.tail or 0)
	else
		if not (off and off <= keep.OFF) then return false end
		along = W and W.Left and W.Left(gc, gx, gy)
		if along then along = along - (cur.tail or 0) else along = progress end
	end
	if not (along and along >= keep.AHEAD) then return false end
	local left = along / Travel.walkSpeed + (cur.rest or 0)
	local cost = fresh[1].seconds + (fresh[1].rest or 0)
	local ways = keep.ways
	for _, w in ipairs(ways) do
		if w.seconds > cost and w.c == pc and yards(pc, px, py, w.c, w.x, w.y) <= keep.NEAR and sameWay(fresh, 1, w.legs, w.i) then cost = w.seconds end
	end
	if cost > left - keep.SAVES then return true end
	if #ways >= keep.MAX then table.remove(ways, 1) end
	ways[#ways + 1] = { legs = old, i = i, seconds = left, c = pc, x = px, y = py }
	keep.switched = GetTime()
	return false
end




local function takePrices(fresh)
	local changed = false
	for k = ci + 1, #legs do
		local leg = legs[k]
		if leg.kind == "walk" and not leg.parent and leg.engine ~= "path" then
			for _, f in ipairs(fresh) do
				if f.kind == "walk" and samePoint(f.from, leg.from) and samePoint(f.to, leg.to) then
					if f.yards ~= leg.yards or f.seconds ~= leg.seconds then
						leg.yards, leg.seconds, leg.engine = f.yards, f.seconds, f.engine
						changed = true
					end
					break
				end
			end
		end
	end
	if changed then
		retime()
		setRests()
	end
	return changed
end




function Travel.KeepSame(old, i, fresh, target)
	local cur = old and old[i]
	return cur ~= nil and cur.kind == "walk" and not cur.crossing and fresh ~= nil and fresh[1] ~= nil
		and legsFor == target and sameWay(fresh, 1, old, i)
end

Travel.TakePrices = takePrices







function Travel.Remeasured()
	if onTaxi() or riding() then
		remeasureOwed = true
		return false
	end
	remeasureOwed = false
	if not legs then
		Travel.Replan()
		return legs ~= nil
	end
	local target = Nav.GetTarget()
	local now = legs[ci]
	local fresh, pc, px, py, owed = plan(target, now and (now.kind == "hearth" or now.bind) and legsFor == target)
	if not fresh then
		if not Travel.RefusedTail(legs, ci, pc, px, py) then return false end
		legs, ci, boarded, progressYards = nil, 1, false, nil
	elseif sameWay(fresh, 1, legs, ci) then
		if not takePrices(fresh) then return false end
	elseif owed and not Travel.RefusedTail(legs, ci, pc, px, py) then




		return false
	else
		legs, ci, boarded, progressYards, legSince = fresh, 1, false, nil, GetTime()
		planAt, planC, planX, planY = GetTime(), pc, px, py
		legsFor = target
		pricePaths()
	end
	Travel.version = Travel.version + 1
	ns.Fire("ROUTE_CHANGED", legs)
	return true
end

function Travel:OnSettings()
	local on = ns.Get("nav.travel") and true or false
	if on ~= self.enabled then
		self.enabled = on
		Travel.Replan()
	end
end



local function movedAway()
	if next(covered) == nil or not legs then return false end
	local now = GetTime()
	if now - planAt < REPLAN_AFTER or now - lastMoveCheck < 1 then return false end
	lastMoveCheck = now
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	return pc ~= nil and yards(pc, px, py, planC, planX, planY) > REPLAN_MOVED
end





function Travel.WalkedMoved()
	local w = Travel.walked
	if not w.yards then return end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	local step = pc == w.c and yards(pc, px, py, w.c, w.x, w.y) or huge
	if step > 50 or onTaxi() or riding() then
		w.yards = nil
		return
	end
	w.moved, w.x, w.y = w.moved + step, px, py
end


local lastGhost = false
function Travel:Refresh()
	Travel.WalkedMoved()
	local taxiNow = onTaxi()
	if wasTaxi and not taxiNow then
		dirty = true
		Travel.Landed()
	end


	if taxiNow and not wasTaxi then
		if legs and legs[ci] and legs[ci].kind == "fly" then legSince = GetTime() end
		Travel.TakeOff()
	end
	wasTaxi = taxiNow
	if taxiNow or not Nav.GetTarget() or not ns.Get("nav.travel") then return end


	if timedCheck then
		timedCheck = false
		local timed = readTimed()
		if timed ~= questTimed then
			questTimed = timed
			if not riding() then dirty = true end
		end
	end

	if not riding() and (hearthWait() == 0) ~= lastHearth then dirty = true end
	local ghost = isGhost()
	if ghost ~= lastGhost then
		lastGhost = ghost
		dirty = true
	end
	if not dirty and not riding() and movedAway() then dirty = "zone" end

	if not dirty and not riding() and Travel.TransitOwed and Travel.TransitOwed() then dirty = true end


	if not dirty and floorless and not riding() then
		local W, C = Nav.walk, ns.Compat
		local pc, px, py
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
		if pc and W and ((W.Floor and W.Floor(pc, px, py)) or (W.Floors and W.Floors(pc, px, py))) then dirty = true end
	end
	if not dirty and remeasureOwed and not riding() then
		Travel.Remeasured()
	elseif dirty then
		Travel.Replan()
	elseif legs and legs[ci] and departureCaption(boardingRide(legs[ci]) or legs[ci]) then
		Travel.version = Travel.version + 1
	end
end




function Travel.LearnAt(pc, px, py)
	if not pc then return false end
	refreshFaction()
	local known, best, node = knownSet(), LEARN_FP, nil
	for _, t in ipairs(taxiList) do
		local d = yards(pc, px, py, t.c, t.wx, t.wy)
		if d <= best and allowed(t.faction, playerFaction, t.class) then best, node = d, t end
	end
	if node and not known[node.id] then
		known[node.id] = true
		dirty = true
		Travel:Refresh()
		return true
	end
	return false
end
local function onInfoMessage(_, _, message)
	if message == nil or message ~= ERR_NEWTAXIPATH then return end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	Travel.LearnAt(pc, px, py)
end

local function onZone()
	if riding() then return end




	local leg, C = legs and legs[ci], ns.Compat
	if leg and leg.kind == "lift" and leg.from and C and C.GetPlayerWorldPosition then
		local pc, px, py = C.GetPlayerWorldPosition()
		if pc == leg.from.c and px and yards(pc, px, py, leg.from.c, leg.from.wx, leg.from.wy) <= LIFT_LEAVE then
			Travel:Refresh()
			return
		end
	end
	if not dirty then dirty = "zone" end
	Travel:Refresh()
end

for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do
	ns.RegisterEvent(event, onZone)
end
ns.RegisterEvent("HEARTHSTONE_BOUND", onBound)
ns.RegisterEvent("QUEST_LOG_UPDATE", function() timedCheck = true end)





local TRANSIT_EVERY = 20
local transitAt, transitOwed = -huge, false
local function usesChanged(changed)
	if not legs then return false end
	for k = ci, #legs do
		local leg = legs[k]
		if (leg.transport and leg.transport.id ~= nil and changed[leg.transport.id])
			or (leg.lift ~= nil and changed[leg.lift]) then
			return true
		end
	end
	return false
end
ns.On("NAV_TRANSIT", function(changed, own)
	if riding() then return end
	if not own and type(changed) == "table" then
		if not usesChanged(changed) then return end
		if GetTime() - transitAt < TRANSIT_EVERY then
			transitOwed = true
			return
		end
	end
	transitAt, transitOwed = GetTime(), false
	dirty = true
	Travel:Refresh()
end)
function Travel.TransitOwed()
	if transitOwed and GetTime() - transitAt >= TRANSIT_EVERY then
		transitAt, transitOwed = GetTime(), false
		return true
	end
	return false
end
ns.RegisterEvent("TAXIMAP_OPENED", function()
	local before = Travel.taxiOffer
	local added = recordTaxiMap()
	if added or before or Travel.taxiOffer then
		Travel.Replan()
	end
end)
ns.RegisterEvent("TAXIMAP_CLOSED", function()
	if Travel.taxiOffer then
		Travel.taxiOffer = nil
		Travel.Replan()
	end
end)
ns.RegisterEvent("PLAYER_LEAVING_WORLD", function() Travel.taxiOffer = nil end)
ns.RegisterEvent("UI_INFO_MESSAGE", onInfoMessage)











function Travel.PlayerGuid()
	local guid = UnitGUID and UnitGUID("player")
	local C = ns.Compat
	if C and C.Readable then guid = C.Readable(guid) end
	if type(guid) == "string" and guid ~= "" then return guid end
end
function Travel.Mirror()
	local guid = Travel.PlayerGuid()
	if not guid then return end
	if type(NolvusQuestsFlightsDB) ~= "table" then NolvusQuestsFlightsDB = {} end
	local flags = ns.CharState().flags
	if flags.taxiGuid ~= nil and flags.taxiGuid ~= guid then
		flags.taxi, flags.taxiSeen, flags.fp, flags.taxiMapAsked = {}, {}, {}, nil
	end
	flags.taxiGuid = guid
	local m = NolvusQuestsFlightsDB[guid]
	local name, realm = UnitName and UnitName("player"), GetRealmName and GetRealmName()
	local byName = name and realm and (name .. "-" .. realm)
	if byName and NolvusQuestsFlightsDB[byName] ~= nil then
		if m == nil then m = NolvusQuestsFlightsDB[byName] end
		NolvusQuestsFlightsDB[byName] = nil
	end
	local known, seen = knownSet(), seenSet()
	if type(m) == "table" then
		for id, v in pairs(type(m.known) == "table" and m.known or {}) do
			if v and not known[id] then known[id] = true end
		end
		for c, v in pairs(type(m.seen) == "table" and m.seen or {}) do
			if v and not seen[c] then seen[c] = true end
		end
	end
	NolvusQuestsFlightsDB[guid] = { known = known, seen = seen }
end






Travel.HINT_WALK, Travel.HINT_GAIN = 120, 30
function Travel.FlightHint(p, route)
	Travel.flightHint = nil
	if not route or p.walkOnly or p.noFlights then return end
	local total = 0
	for _, leg in ipairs(route) do
		if leg.kind == "fly" then return end
		total = total + (leg.seconds or 0)
	end
	if total <= Travel.HINT_WALK then return end
	local q = {}
	for k, v in pairs(p) do q[k] = v end
	q.seen, q.maybe, q.places, q.nearProbe, q.walkHooks = {}, function() return true end, nil, nil, {}
	local ok, alt = pcall(Nav.PlanRoute, q)
	if not ok or type(alt) ~= "table" then return end
	local altTotal, need = 0, nil
	for _, leg in ipairs(alt) do
		altTotal = altTotal + (leg.seconds or 0)
		if leg.kind == "fly" and not need and type(leg.stops) == "table" then
			local known = knownNodes()
			for k = 2, #leg.stops do
				local stop = leg.stops[k]
				if not need and stop and stop.id and taxi[stop.id] and not known[stop.id] then need = taxi[stop.id] end
			end
		end
	end
	if need and altTotal < total - Travel.HINT_GAIN then Travel.flightHint = need end
end


function Nav.FlightHint()
	return Travel.flightHint
end



function Nav.KnownTaxiList()
	refreshFaction()
	local out = {}
	for id in pairs(knownNodes()) do
		local node = taxi[id]
		if node then out[#out + 1] = { id = id, name = node.name, c = node.c } end
	end
	table.sort(out, function(a, b)
		if a.c ~= b.c then return a.c < b.c end
		return a.name < b.name
	end)
	return out
end



function Nav.ResetKnownTaxi()
	local flags = ns.CharState().flags
	flags.taxi, flags.taxiSeen = {}, {}
	local guid = Travel.PlayerGuid()
	if type(NolvusQuestsFlightsDB) == "table" and guid then NolvusQuestsFlightsDB[guid] = nil end
	Travel.Mirror()
	Travel.Replan()
end

ns.OnLogin(function()
	refreshFaction()
	Travel.enabled = ns.Get("nav.travel") and true or false
	Travel.Mirror()
end)

ns.RegisterCommand("flights", function(rest)
	if (rest or ""):lower():match("^%s*reset%s*$") then
		Nav.ResetKnownTaxi()
		ns.Print(L["Known flight paths forgotten: open a flight map on each continent to settle them again."])
		return
	end
	local list = Nav.KnownTaxiList()
	if #list == 0 then
		ns.Print(L["No flight paths known yet: open a flight map to record them."])
		return
	end
	local names = {}
	for i, n in ipairs(list) do names[i] = n.name end
	ns.Print(format(L["Known flight paths (%d): %s"], #list, table.concat(names, ", ")))
end, L["List the flight paths Nolvus knows you have (reset: forget them)"], true)

Nav.RegisterModule(Travel)

ns.RegisterCommand("route", function()
	if Nav.SayHandedOff() then return end
	local list = legs
	if not list then
		ns.Print(L["No route can be planned to that spot."])
		return
	end
	for i = ci, #list do
		local leg = list[i]
		ns.Print(format("%d. %s (%d:%02d)", i, leg.label or leg.kind, floor(leg.seconds / 60), leg.seconds % 60))
	end
	local hint = Nav.FlightHint()
	if hint then ns.Print(format(L["Faster if you have the flight path at %s"], hint.name)) end
end, L["Show the travel route to the current target"], true)
