local ADDON, ns = ...
local Nav = ns.Nav
local L = ns.L

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall
local sqrt, floor, huge = math.sqrt, math.floor, math.huge
local format, lower = string.format, string.lower

local Travel = { version = 0 }
Nav.travel = Travel

ns.RegisterDefaults("nav", { travel = true })

local RUN_SPEED = 7
local MIN_SPEED, MAX_SPEED = 4, 14
local FLIGHT_SPEED = 30
local FLIGHT_STOP = 2
local WALK_DETOUR = 1.25
Travel.WALK_DETOUR = WALK_DETOUR
local HEARTH_ITEM = 6948
local HEARTH_SECONDS = 15
local HEARTH_MARGIN = 120
local HEARTH_MIN_TRIP = 180
Nav.HEARTH_SECONDS, Nav.HEARTH_MARGIN, Nav.HEARTH_MIN_TRIP = HEARTH_SECONDS, HEARTH_MARGIN, HEARTH_MIN_TRIP
local GCD = 1.5
local REACH = 12
local SKIP_WALK = 15
local BOARD = 60
local LEAVE = 90
local DOCK_ARRIVE = 120
local LIFT_LEAVE = 30
local LINK_YARDS, MAX_LINKS = 150, 3
local MAX_PATH_VERTICES = 1500
local MAX_POPS = 20000
local MAX_MS = 40
local BIND_MATCH = 60
local CAPTURE, CAPTURE_MIN = 2, 30
local REPLAN_AFTER, REPLAN_MOVED = 30, 50
local LEARN_FP = 60

local START, TARGET, TAXI, DOCK, INN, PATH, CROSS, CHAIN, DARK = 1, 2, 3, 4, 5, 6, 7, 8, 9
local WALK, FLY, RIDE, HEARTH = 1, 2, 3, 4

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------

local taxi, taxiList, taxiByName, flights = {}, {}, {}, {}
local transports, inns, innByName, innByNpc, portals = {}, {}, {}, {}, {}
local pathC, pathX, pathY, pathAdj, pathMap = {}, {}, {}, {}, {}
local pathCount = 0

local zoneInfo, wildZone, covered = {}, {}, {}
local crossEnds, crossIds = {}, {}
local openPair = {}
local chains = {}
local pathZone, zoneVersion = {}, 0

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

local function clearData()
	taxi, taxiList, taxiByName, flights = {}, {}, {}, {}
	transports, inns, innByName, innByNpc, portals = {}, {}, {}, {}, {}
	pathC, pathX, pathY, pathAdj, pathMap = {}, {}, {}, {}, {}
	pathCount = 0
	zoneInfo, wildZone, covered = {}, {}, {}
	crossEnds, crossIds, openPair, chains = {}, {}, {}, {}
	pathZone, zoneVersion = {}, zoneVersion + 1
end

function Nav.RegisterTravelData(d, replace)
	if type(d) ~= "table" then return end
	if replace then clearData() end
	Travel.build = d.build
	for _, t in ipairs(d.taxi or {}) do
		local node = point(t[9], t[2], t[3], t[4], t[5], t[6], t[7], "e")
		node.id, node.faction, node.short = t[1], t[8], shortName(t[9])
		node.class = t[10]
		taxi[node.id] = node
		taxiList[#taxiList + 1] = node
		local key = lower(node.name)
		taxiByName[key] = taxiByName[key] or {}
		local list = taxiByName[key]
		list[#list + 1] = node.id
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
			id = t.id, kind = t.kind, faction = t.faction, race = t.race,
			a = withBoard(point(a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8] or "e", a[9]), a[10]),
			b = withBoard(point(b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] or "e", b[9]), b[10]),
			ab = t.ab, ba = t.ba, waitA = t.waitA, waitB = t.waitB,
		}
	end
	for _, t in ipairs(d.portals or {}) do
		local a, b = t.a, t.b
		if type(a) == "table" and type(b) == "table" then
			portals[#portals + 1] = {
				id = t.id, kind = "portal", name = t.name, area = t.area, faction = t.faction or 3, seconds = t.seconds or 5, race = t.race,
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
				n.caption, n.back, n.chain, n.idx = e.caption, e.back, chain, k
				chain.nodes[k] = n
			end
			chains[#chains + 1] = chain
		end
	end
	if d.complete then
		for c in pairs(touched) do covered[c] = true end
	end
	pathZone, zoneVersion = {}, zoneVersion + 1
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

local function allowed(mask, faction, class, race)
	if class or race then
		local C = ns.Compat
		local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
		if class and not (info and info.class == class) then return false end
		if race and not (info and type(info.race) == "string" and info.race:upper() == race) then return false end
	end
	return mask == 3 or (faction ~= 0 and mask == faction)
end

local function yards(c1, x1, y1, c2, x2, y2)
	if c1 ~= c2 then return huge end
	local dx, dy = x2 - x1, y2 - y1
	return sqrt(dx * dx + dy * dy)
end

local function zoneOf(map, c, wx, wy)
	if map then
		local z = zoneInfo[map]
		if z and z.c == c then return map end
		if wildZone[map] then return nil end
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
Travel.ZoneOf = zoneOf

local function pathZoneOf(i)
	local z = pathZone[i]
	if z == nil then
		z = zoneOf(pathMap[i], pathC[i], pathX[i], pathY[i]) or false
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
	local best, bestD
	for _, ch in ipairs(chains) do
		local nodes = ch.nodes
		local last = ch.open == "both" and #nodes - 1 or #nodes
		for k = 2, last do
			local nd = nodes[k]
			local floorOK = not nd.z or (z and z - nd.z <= 20 and nd.z - z <= 20) or (z == nil and (loose or onEvery(floors, nd.z)))
			if nd.c == c and floorOK then
				local d = yards(c, wx, wy, nd.c, nd.wx, nd.wy)
				local cap = nd.r * CAPTURE
				if cap < CAPTURE_MIN then cap = CAPTURE_MIN end
				if d <= cap and (not bestD or d < bestD) then best, bestD = nd, d end
			end
		end
	end
	return best
end

local function crossCaption(e)
	return e.caption or format(L["Go to %s"], zoneName(e.partner.map))
end

local WALK_TO = {
	boat = L["Walk to the boat"],
	zeppelin = L["Walk to the zeppelin tower"],
	tram = L["Walk to the Deeprun Tram"],
	portal = L["Walk to the portal"],
}
local TAKE = {
	boat = L["Take the boat to %s"],
	zeppelin = L["Take the zeppelin to %s"],
	tram = L["Take the tram to %s"],
	portal = L["Take the portal to %s"],
}

local function planRoute(p)
	local clock = debugprofilestop
	local t0 = clock and clock()
	local tg = p.target
	local speed = p.speed or RUN_SPEED
	local walkRate = WALK_DETOUR / speed
	local faction = p.faction or 0
	local known = p.known or {}
	local zoned = next(covered) ~= nil
	local walkOnly = p.walkOnly

	local vc, vx, vy, vkind, vref, vzone = {}, {}, {}, {}, {}, {}
	local n = 0
	local function add(kind, c, wx, wy, ref, map)
		n = n + 1
		vc[n], vx[n], vy[n], vkind[n], vref[n] = c, wx, wy, kind, ref
		if covered[c] then vzone[n] = zoneOf(map, c, wx, wy) end
		return n
	end
	add(START, p.c, p.wx, p.wy, nil, p.map)
	add(TARGET, tg.c, tg.wx, tg.wy, tg, tg.map)
	local taxiV, learnV = {}, {}
	local skip = p.skip
	for _, node in ipairs(walkOnly and {} or taxiList) do
		if skip and skip.taxi[node.id] then
		elseif not allowed(node.faction, faction, node.class) then
		elseif known[node.id] or node.class then
			taxiV[node.id] = add(TAXI, node.c, node.wx, node.wy, node, node.map)
		elseif node.c == p.c or node.c == tg.c then
			learnV[add(TAXI, node.c, node.wx, node.wy, node, node.map)] = true
		end
	end
	local rideTo, rideCost, dockEnd, dockOf, dockSide, portalV = {}, {}, {}, {}, {}, {}
	for _, t in ipairs(walkOnly and {} or transports) do
		if allowed(t.faction, faction, nil, t.race) and not (skip and skip.transports[t]) then
			local da, db = t.a.board or t.a, t.b.board or t.b
			local va = add(DOCK, da.c, da.wx, da.wy, t, da.map)
			local vb = add(DOCK, db.c, db.wx, db.wy, t, db.map)
			rideTo[va], rideTo[vb] = vb, va
			rideCost[va], rideCost[vb] = t.waitA + t.ab, t.waitB + t.ba
			dockEnd[va], dockEnd[vb] = da, db
			dockOf[va], dockOf[vb] = t, t
			dockSide[va], dockSide[vb] = "a", "b"
		end
	end
	for _, t in ipairs(walkOnly and {} or portals) do
		if allowed(t.faction, faction, nil, t.race) and not (skip and skip.transports[t]) then
			local va = add(DOCK, t.a.c, t.a.wx, t.a.wy, t, t.a.map)
			local vb = add(DOCK, t.b.c, t.b.wx, t.b.wy, t, t.b.map)
			rideTo[va], rideCost[va] = vb, t.seconds
			dockEnd[va], dockEnd[vb] = t.a, t.b
			dockOf[va], dockOf[vb] = t, t
			dockSide[va], dockSide[vb] = "a", "b"
			portalV[va], portalV[vb] = true, true
		end
	end
	local departure = p.departure
	local innV = not walkOnly and not p.noHearth and p.hearth and add(INN, p.hearth.c, p.hearth.wx, p.hearth.wy, p.hearth, p.hearth.map)
	local teleV = {}
	for _, e in ipairs(walkOnly and {} or p.teleports or {}) do
		local to = e.to
		if to and to.c and to.wx and to.wy and not (skip and skip.spells[e.spell or -(e.item or 0)]) then
			teleV[add(INN, to.c, to.wx, to.wy, to, to.map)] = e
		end
	end
	local crossV, chainV = {}, {}
	if zoned then
		for _, e in ipairs(crossEnds) do
			if covered[e.c] then crossV[e] = add(CROSS, e.c, e.wx, e.wy, e, e.map) end
		end
		for _, ch in ipairs(chains) do
			local nodes = ch.nodes
			for k, nd in ipairs(nodes) do
				if covered[nd.c] then
					local mouth = k == 1 or (k == #nodes and ch.open == "both")
					chainV[nd] = add(mouth and CHAIN or DARK, nd.c, nd.wx, nd.wy, nd, nd.map)
				end
			end
		end
	end
	local keys = n
	local pathV = {}
	for i = 1, pathCount do
		local c = pathC[i]
		if (c == p.c or c == tg.c) and n - keys < MAX_PATH_VERTICES then
			pathV[i] = add(PATH, c, pathX[i], pathY[i], i)
			if covered[c] then vzone[n] = pathZoneOf(i) end
		end
	end

	local startIn = zoned and covered[p.c] and insideChain(p.c, p.wx, p.wy, p.z, nil, p.floors) or nil
	local targetIn = zoned and covered[tg.c] and insideChain(tg.c, tg.wx, tg.wy, tg.z, true) or nil

	local extra = {}
	local onCross = {}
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
			local ON_CROSSING = 1.1
			for _, e in ipairs(crossEnds) do
				local f = e.partner
				if crossV[e] and crossV[f] and not e.noCross and vzone[1] ~= nil and vzone[1] == vzone[crossV[e]] then
					local span = yards(e.c, e.wx, e.wy, f.c, f.wx, f.wy)
					local toE = yards(p.c, p.wx, p.wy, e.c, e.wx, e.wy)
					local toF = yards(p.c, p.wx, p.wy, f.c, f.wx, f.wy)
					local on = toE > e.r and toF < span and toE + toF <= span * ON_CROSSING
					if on or (cross and cross[e] and toF < span) then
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
		if startIn then near(startIn, function(v) link(1, v) end) end
		if targetIn then near(targetIn, function(v) link(v, 2) end) end
		if startIn and targetIn and startIn.chain == targetIn.chain then link(1, 2) end
	end
	local function sealed(v)
		return vkind[v] == DARK or (v == 1 and startIn ~= nil) or (v == 2 and targetIn ~= nil)
	end

	local tw, ty, nw = {}, {}, {}
	if p.noDirect then nw[1] = true end
	local walkCost, places = p.walkCost, p.places
	if walkCost or places then
		for v = 1, keys do
			if v ~= 2 and vc[v] == tg.c and not sealed(v) and not learnV[v] then
				if places then places[#places + 1] = { wx = vx[v], wy = vy[v], z = vkind[v] == DOCK and dockEnd[v].z or nil, start = v == 1 or nil } end
				if walkCost then
					local cost, yd = walkCost(vc[v], vx[v], vy[v], v == 1)
					if type(cost) == "number" then
						tw[v], ty[v] = cost, type(yd) == "number" and yd or cost
					elseif cost == false and portalV[v] then
						nw[v] = true
					end
				end
			end
		end
	end

	local links = {}
	if n > keys then
		for k = 1, keys do
			if not sealed(k) then
				local best = {}
				for v = keys + 1, n do
					local d = yards(vc[k], vx[k], vy[k], vc[v], vx[v], vy[v])
					if d <= LINK_YARDS then
						local pos = #best + 1
						while pos > 1 and best[pos - 1].d > d do
							best[pos] = best[pos - 1]
							pos = pos - 1
						end
						best[pos] = { v = v, d = d }
						if #best > MAX_LINKS then best[#best] = nil end
					end
				end
				for _, b in ipairs(best) do
					local zk, zv = vzone[k], vzone[b.v]
					if zonesWalk(zk, zv) then
						local lk = links[k] or {}
						links[k] = lk
						lk[#lk + 1], lk[#lk + 2] = b.v, b.d
					end
					if zonesWalk(zv, zk) then
						local lv = links[b.v] or {}
						links[b.v] = lv
						lv[#lv + 1], lv[#lv + 2] = k, b.d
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

	local dist, tm, prev, via, done = {}, {}, {}, {}, {}
	for i = 1, n do dist[i] = huge end
	dist[1], tm[1] = 0, 0
	local hk, hv, size = {}, {}, 0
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
	local function relax(v, d, t, how, from)
		if d < dist[v] then
			dist[v], tm[v], prev[v], via[v] = d, t, from, how
			push(d, v)
		end
	end
	local hooks = p.walkHooks
	if hooks and #hooks == 0 then hooks = nil end
	local hookWalk = hooks and { from = {}, to = {} }
	local function walk(u, v, cost, secs, du, tu)
		if hooks then
			local f, t = hookWalk.from, hookWalk.to
			f.c, f.wx, f.wy, t.c, t.wx, t.wy = vc[u], vx[u], vy[u], vc[v], vx[v], vy[v]
			hookWalk.seconds = secs
			for i = 1, #hooks do
				local ok, c = pcall(hooks[i], hookWalk, cost)
				if ok and type(c) == "number" and c >= 0 and c < huge then cost = c end
			end
		end
		relax(v, du + cost, tu + secs, WALK, u)
	end
	local walkDanger = p.walkDanger
	local function straight(u, v, s, du, tu)
		local cost = s
		if walkDanger and s < huge and (hooks or du + s < dist[v]) then
			local f = walkDanger(vc[u], vx[u], vy[u], vx[v], vy[v])
			if type(f) == "number" and f > 1 and f < huge then cost = s * f end
		end
		walk(u, v, cost, s, du, tu)
	end
	local function walkTo(list, u, du, tu, xu, yu)
		if not list then return end
		local mu = tw[u]
		for i = 1, #list do
			local v = list[i]
			if v == 2 and mu then
				walk(u, 2, mu / speed, ty[u] / speed, du, tu)
			elseif v == 2 and nw[u] then
			elseif v ~= u then
				local dx, dy = vx[v] - xu, vy[v] - yu
				straight(u, v, sqrt(dx * dx + dy * dy) * walkRate, du, tu)
			end
		end
	end

	push(0, 1)
	local pops = 0
	while size > 0 do
		local u = pop()
		if not done[u] then
			done[u] = true
			if u == 2 then break end
			pops = pops + 1
			if pops > MAX_POPS or (clock and clock() - t0 > MAX_MS) then return nil, "budget" end
			local du, tu, cu, xu, yu, kind = dist[u], tm[u], vc[u], vx[u], vy[u], vkind[u]
			if kind == PATH then
				local adj = pathAdj[vref[u]]
				if adj then
					for i = 1, #adj - 1, 2 do
						local v = pathV[adj[i]]
						if v then
							local s = adj[i + 1] / speed
							walk(u, v, s, s, du, tu)
						end
					end
				end
			elseif learnV[u] then
			elseif sealed(u) then
			elseif not covered[cu] then
				local mu = tw[u]
				for v = 2, keys do
					if v == 2 and mu then
						walk(u, 2, mu / speed, ty[u] / speed, du, tu)
					elseif v == 2 and nw[u] then
					elseif v ~= u and vc[v] == cu and vkind[v] ~= INN then
						local dx, dy = vx[v] - xu, vy[v] - yu
						straight(u, v, sqrt(dx * dx + dy * dy) * walkRate, du, tu)
					end
				end
			else
				local zu = vzone[u]
				if zu == nil then
					for z, list in pairs(byZone) do
						if zoneInfo[z] and zoneInfo[z].c == cu then walkTo(list, u, du, tu, xu, yu) end
					end
				else
					walkTo(byZone[zu], u, du, tu, xu, yu)
					local o = openPair[zu]
					if o then
						for z in pairs(o) do walkTo(byZone[z], u, du, tu, xu, yu) end
					end
				end
				walkTo(free[cu], u, du, tu, xu, yu)
			end
			local ex = extra[u]
			if ex then
				for i = 1, #ex - 1, 2 do
					straight(u, ex[i], ex[i + 1] * walkRate, du, tu)
				end
			end
			local lk = links[u]
			if lk and not learnV[u] then
				for i = 1, #lk - 1, 2 do
					straight(u, lk[i], lk[i + 1] * walkRate, du, tu)
				end
			end
			if kind == TAXI then
				local fl = flights[vref[u].id]
				if fl then
					local learn = learnV[u] and 5 or 0
					for i = 1, #fl - 1, 2 do
						local v = taxiV[fl[i]]
						if v then
							local s = fl[i + 1] / FLIGHT_SPEED + FLIGHT_STOP + learn
							relax(v, du + s, tu + s, FLY, u)
						end
					end
				end
			elseif kind == DOCK then
				local cost = rideCost[u]
				if cost and departure and dockOf[u].kind ~= "portal" then
					local wait, ride = departure(dockOf[u], dockSide[u], tu)
					if wait and ride then cost = wait + ride end
				end
				if cost then relax(rideTo[u], du + cost, tu + cost, RIDE, u) end
			elseif kind == START then
				if innV then relax(innV, du + HEARTH_SECONDS + HEARTH_MARGIN, tu + HEARTH_SECONDS, HEARTH, u) end
				for v, e in pairs(teleV) do
					local s = (e.ready or 0) + (e.cast or HEARTH_SECONDS)
					relax(v, du + s + 10, tu + s, HEARTH, u)
				end
			end
		end
	end
	if dist[2] == huge then return nil, "unreachable" end

	local chain = {}
	local v = 2
	while v do
		chain[#chain + 1] = v
		v = prev[v]
	end
	for i = 1, floor(#chain / 2) do
		local j = #chain - i + 1
		chain[i], chain[j] = chain[j], chain[i]
	end

	local function isWaypoint(w)
		local k = vkind[w]
		return k == CROSS or k == CHAIN or k == DARK
	end

	local function pointOf(w)
		local kind = vkind[w]
		if kind == TARGET then return point(tg.label, tg.c, tg.wx, tg.wy, tg.map, tg.x, tg.y, tg.f) end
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
			if before == 1 and onCross[w] then return crossCaption(nd.partner) end
			if before and vkind[before] == CROSS and vref[before].partner == nd then return crossCaption(vref[before]) end
			if after and vkind[after] == CROSS and vref[after] == nd.partner then return crossCaption(nd) end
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
		local how = via[chain[i + 1]]
		local j = i + 1
		if how == WALK then
			while j < #chain and via[chain[j + 1]] == WALK and not isWaypoint(chain[j]) do j = j + 1 end
		elseif how == FLY then
			while j < #chain and via[chain[j + 1]] == FLY do j = j + 1 end
		end
		local to = chain[j]
		local leg = { from = pointOf(u), to = pointOf(to), seconds = floor(tm[to] - tm[u] + 0.5) }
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
			if (linked and not lift) or vkind[to] == DARK or (u == 1 and startIn ~= nil) then leg.handmade = true end
			if cross and vref[u].id ~= nil then
				leg.crossing, leg.side = vref[u].id, vref[u].side
			end
		elseif how == FLY then
			local stops = {}
			for k = i, j do stops[#stops + 1] = vref[chain[k]] end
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
				leg.label = L["Walk to the flight master"]
			elseif k == DOCK then
				leg.label = WALK_TO[dockOf[to].kind] or WALK_TO.boat
			elseif k == TARGET then
				leg.label = tg.label
				if tg.kind == "goto" then leg.step = "goto" end
			else
				leg.label = L["Walk"]
			end
		elseif how == FLY then
			leg.kind = "fly"
			leg.label = format(L["Fly to %s"], Travel.TaxiName(vref[to], true))
		elseif how == RIDE then
			local t = dockOf[u]
			leg.kind = t.kind
			leg.label = format(TAKE[t.kind] or TAKE.boat, Travel.PlaceName(dockEnd[to]))
			leg.transport, leg.side = t, dockSide[u]
		elseif teleV[to] then
			local e = teleV[to]
			leg.kind = "teleport"
			if e.item then
				leg.item = e.item
				leg.label = format(L["Use %s"], e.name or "")
			else
				leg.spell = e.spell
				leg.label = format(L["Cast %s"], spellName(e.spell, e.name) or "")
			end
		else
			leg.kind = "hearth"
			leg.item = 6948
			leg.seconds = HEARTH_SECONDS
			leg.label = format(L["Hearth to %s"], p.hearthName or Travel.PlaceName(vref[to]))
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
		local flat = (nk == "boat" or nk == "zeppelin" or nk == "tram") and reach or 5
		if to.z and (p.z and (p.z - to.z > 20 or to.z - p.z > 20) or (not p.z and d > flat)) then break end
		table.remove(legs, 1)
	end
	local rest = 0
	for k = #legs, 1, -1 do
		legs[k].rest = rest
		rest = rest + legs[k].seconds
	end
	return legs
end

---------------------------------------------------------------------------
-- Character state: known flight masters, bind location, speed, faction
---------------------------------------------------------------------------

local function knownSet()
	local flags = ns.CharState().flags
	if type(flags.taxi) ~= "table" then flags.taxi = {} end
	return flags.taxi
end

local playerFaction = 0
local function refreshFaction()
	local C = ns.Compat
	local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
	local f = info and info.faction
	playerFaction = f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

local function markByName(known, name)
	local ids = name and taxiByName[lower(name)]
	if not ids then return false end
	local added = false
	for _, id in ipairs(ids) do
		if allowed(taxi[id].faction, playerFaction, taxi[id].class) and not known[id] then
			known[id] = true
			added = true
		end
	end
	return added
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

local function discoveredState(state)
	local S = Enum and Enum.FlightPathState
	local current = S and S.Current or 0
	local reachable = S and S.Reachable or 1
	return state == current or state == reachable
end
local DISCOVERED_TYPE = { CURRENT = true, REACHABLE = true, UNREACHABLE = true }

local function recordTaxiMap()
	refreshFaction()
	local known = knownSet()
	local added = false
	local mapID = GetTaxiMapID and GetTaxiMapID()
	if mapID and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
		local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
		if ok and type(list) == "table" then
			for _, info in ipairs(list) do
				local id = type(info) == "table" and info.nodeID
				if id and taxi[id] and not known[id] and discoveredState(info.state) then
					known[id] = true
					added = true
				end
			end
		end
	end
	if NumTaxiNodes and TaxiNodeName and TaxiNodeGetType then
		for i = 1, NumTaxiNodes() or 0 do
			if DISCOVERED_TYPE[TaxiNodeGetType(i)] and markByName(known, TaxiNodeName(i)) then added = true end
		end
	end
	return added
end

local function runSpeed()
	local fn = ns.Compat and ns.Compat.GetRunSpeed
	local ok, s
	if fn then
		ok, s = pcall(fn)
	elseif GetUnitSpeed then
		ok, s = pcall(function()
			local _, run = GetUnitSpeed("player")
			if type(run) ~= "number" then return nil end
			return run + 0
		end)
	end
	if not ok or type(s) ~= "number" or s < MIN_SPEED then return RUN_SPEED end
	if s > MAX_SPEED then return MAX_SPEED end
	return s
end

local function hearthReady()
	local C = ns.Compat
	if not (C and C.GetItemCount) or (C.GetItemCount(HEARTH_ITEM) or 0) < 1 then return false end
	local fn = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
	if not fn then return true end
	local ok, start, duration = pcall(fn, HEARTH_ITEM)
	if not ok or type(start) ~= "number" or type(duration) ~= "number" then return true end
	if start > 0 and duration > GCD and start + duration > GetTime() then return false end
	return true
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

---------------------------------------------------------------------------
-- The live route
---------------------------------------------------------------------------

local legs
local ci = 1
local boarded = false
local boardDeadline = 0
local floorless = false
local atLift = false
local dirty = false
local wasTaxi = false
local lastHearth
local planSpeed = RUN_SPEED
local planAt, planC, planX, planY = 0, nil, 0, 0
local lastMoveCheck = 0
local skipFor
local skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, cross = {} }
local noWalkFor
local noWalk = {}
local noDirect = false
local progressYards
local legSince = 0
local remeasureOwed = false
local walkHooks = {}

function Travel.WalkCostHook(fn)
	if type(fn) == "function" then walkHooks[#walkHooks + 1] = fn end
end

local function sameHubs(a, b)
	local na, nb = a and #a or 0, b and #b or 0
	if na ~= nb then return false end
	for i = 1, na do
		if type(a[i]) ~= "table" or type(b[i]) ~= "table" or a[i].id ~= b[i].id then return false end
	end
	return true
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
	local ok, map = pcall(C.GetPlayerMapPosition)
	return ok and map or nil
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
	local gotoLast = W.FollowsGoto and W.FollowsGoto(Nav.GetTarget())
	for k = ci + 1, #legs do
		local leg = legs[k]
		if leg.kind == "walk" and leg.engine ~= "path" and not leg.handmade and not leg.parent and not (gotoLast and k == #legs) then
			local yd, hubs = W.LegPath(leg.from, leg.to)
			if yd then
				leg.yards, leg.seconds, leg.engine, leg.hubs = floor(yd + 0.5), floor(yd / RUN_SPEED + 0.5), "path", hubs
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
	if not ns.Get("nav.navRouting") or Nav.HandedOff() or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return nil end
	local D = Nav.danger
	local level = D and D.Level()
	local danger = level and D.Table(level, D.ZoneAt(pc, px, py), D.ZoneAt(tc, tx, ty))
	if not danger then return nil end
	return function(c, x1, y1, x2, y2) return D.Along(danger, c, x1, y1, x2, y2) end
end

local function plan(target)
	if not (target and not target.notravel and ns.Get("nav.travel") and not Nav.HandedOff() and #taxiList + #transports + #portals + #inns + pathCount + #crossEnds + #chains > 0) then return nil end
	local tc, twx, twy, tz = Nav.GetTargetWorld()
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if not (tc and pc) then return nil end
	refreshFaction()
	planSpeed = runSpeed()
	lastHearth = hearthReady()
	local ghost = isGhost()
	local inn, bindName
	if lastHearth and not ghost then inn, bindName = bindInn() end
	local W = Nav.walk
	local places = W and W.Measure and {} or nil
	local pz, pfloors = W and W.Floor and W.Floor(pc, px, py) or nil, W and W.Floors and W.Floors(pc, px, py) or nil
	floorless = pz == nil and pfloors == nil
	local walkCost = W and W.Measured and W.Measured(tc, twx, twy, ghost) or nil
	local skip = skipped
	if noWalkFor == target and next(noWalk) and walkCost and type(walkCost(pc, px, py, true)) == "number" then
		skip = { hearth = skipped.hearth, spells = skipped.spells, transports = {}, taxi = skipped.taxi, cross = skipped.cross }
		for t in pairs(skipped.transports) do skip.transports[t] = true end
		for t in pairs(noWalk) do skip.transports[t] = true end
	end
	local direct = noWalkFor == target and noDirect and walkCost and walkCost(pc, px, py, true) == false
	local route = Nav.PlanRoute({
		c = pc, wx = px, wy = py, map = playerMap(), z = pz, floors = pfloors,
		target = { c = tc, wx = twx, wy = twy, z = tz, label = target.label, map = target.map, x = target.x, y = target.y, f = target.f, kind = target.kind },
		faction = playerFaction,
		known = knownNodes(),
		speed = RUN_SPEED,
		hearth = inn,
		hearthName = bindName,
		noHearth = skipped.hearth,
		skip = skip,
		noDirect = direct or nil,
		teleports = not ghost and teleportList() or nil,
		departure = departureFn(),
		walkOnly = ghost,
		walkCost = walkCost,
		walkHooks = walkHooks,
		walkDanger = walkDanger(pc, px, py, tc, twx, twy),
		places = places,
	})
	if places then W.Measure(tc, twx, twy, ghost, places) end
	return route, pc, px, py
end

function Travel.Replan()
	if onTaxi() then
		dirty = true
		return
	end
	local old = legs
	legs, ci, boarded, dirty, progressYards, legSince, remeasureOwed = nil, 1, false, false, nil, GetTime(), false
	local target = Nav.GetTarget()
	if skipFor ~= target then
		skipFor = nil
		skipped = { hearth = false, spells = {}, transports = {}, taxi = {}, cross = {} }
	end
	local pc, px, py
	legs, pc, px, py = plan(target)
	if pc then planAt, planC, planX, planY = GetTime(), pc, px, py end
	pricePaths()
	Travel.version = Travel.version + 1
	if old or legs then ns.Fire("ROUTE_CHANGED", legs) end
end

function Nav.GetRoute()
	return legs, legs and ci or nil
end

local CACHE_SECONDS, CACHE_CELL, CACHE_MAX = 5, 25, 64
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

function Nav.EstimateTravel(from, to, budgeted, noHearth)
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
	local D = Nav.danger
	local key = format("%d:%d:%d>%d:%.1f:%.1f:%d:%d", fc, floor(fwx / CACHE_CELL), floor(fwy / CACHE_CELL),
		tc, twx, twy, from ~= nil and 0 or noHearth and 2 or 1, D and D.Level() or 0)
	local now = GetTime()
	local hit = estimates[key]
	if hit and now - hit.at < CACHE_SECONDS then return hit.seconds end
	if budgetFrame ~= now then budgetFrame, budgetSpent = now, 0 end
	if budgeted and budgetSpent >= ESTIMATE_MS then return nil, "busy" end
	local clock = debugprofilestop
	local t0 = clock and clock()
	refreshFaction()
	local ghost = from == nil and isGhost()
	local inn, bindName
	if from == nil and not ghost and not noHearth and hearthReady() then inn, bindName = bindInn() end
	local plan = Nav.PlanRoute({
		c = fc, wx = fwx, wy = fwy, map = from == nil and playerMap() or from and from.map,
		target = { c = tc, wx = twx, wy = twy, map = to.map },
		faction = playerFaction,
		known = knownNodes(),
		speed = RUN_SPEED,
		hearth = inn,
		hearthName = bindName,
		teleports = from == nil and not ghost and teleportList() or nil,
		departure = departureFn(),
		walkOnly = ghost,
		walkDanger = walkDanger(fc, fwx, fwy, tc, twx, twy),
	})
	if t0 then budgetSpent = budgetSpent + (clock() - t0) end
	local seconds
	if plan then seconds = plan[1] and (plan[1].seconds + plan[1].rest) or 0 end
	if not hit then
		if #estimateOrder >= CACHE_MAX then estimates[table.remove(estimateOrder, 1)] = nil end
		estimateOrder[#estimateOrder + 1] = key
	end
	estimates[key] = { at = now, seconds = seconds }
	return seconds
end

function Travel.Active()
	return legs ~= nil and #legs > 1 and ci <= #legs
end

function Travel.CurrentLeg()
	return legs and legs[ci]
end

local function boardingRide(leg)
	local ride = legs and legs[ci + 1]
	local f, t = ride and ride.from, leg and leg.to
	if not (leg and leg.kind == "walk" and ride and ride.kind == "lift" and f and t and f.c == t.c and f.wx == t.wx and f.wy == t.wy) then return nil end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	local to = leg.to
	if not pc or yards(pc, px, py, to.c, to.wx, to.wy) > LIFT_LEAVE then return nil end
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
	leg = boardingRide(leg) or leg
	local caption = departureCaption(leg)
	if caption and leg.label then return leg.label .. "\n" .. caption end
	return caption or leg.label
end

function Travel.Remaining(dist, measured)
	local leg = legs and legs[ci]
	if not leg then return nil end
	local here = leg.seconds
	if leg.kind == "walk" then
		if dist then here = dist * (measured and 1 or WALK_DETOUR) / planSpeed end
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
		if y then return y / planSpeed, y end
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

function Nav.PlanRoute(p)
	local legs = planRoute(p)
	local first = legs and legs[1]
	if first and first.kind == "hearth" then
		local q = {}
		for k, v in pairs(p) do q[k] = v end
		q.noHearth = true
		local other = planRoute(q)
		local trip = other and (other[1] and other[1].seconds + other[1].rest or 0)
		local saved = trip and trip - (first.seconds + first.rest)
		if trip and (trip < HEARTH_MIN_TRIP or saved < HEARTH_MARGIN) then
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

local function present(s)
	return type(s) == "string" and s ~= "" and s ~= "Unknown" and s or nil
end

local function stopZone(s, c)
	local z = present(s.zone)
	if z then return z end
	local map = zoneOf(nil, c, s.wx, s.wy)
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
	local place = s.kind == "lift" and present(s.name) or present(s.to) or present(s.name)
	if place then
		if s.kind == "lift" and (s.side == "top" or s.side == "bottom") then
			place = format(s.side == "top" and L["%s, Top"] or L["%s, Bottom"], place)
		elseif s.kind == "building" and innDoor(c, s.wx, s.wy) then
			place = format(L["%s Inn"], place)
		end
		return format(CHOKE_TO[kind], place)
	end
	local zone = stopZone(s, c)
	if zone then return format(CHOKE_IN[kind], zone) end
	return CHOKE_BARE[kind]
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

function Travel.SplitWalk(c, x, y, stops, total, hubs)
	local leg = legs and legs[ci]
	if not leg or leg.kind ~= "walk" or leg.handmade or type(stops) ~= "table" then return false end
	local parent = leg.parent
	local whole = parent and parent.leg or leg
	local to = whole.to
	if to.c ~= c or (to.wx - x) * (to.wx - x) + (to.wy - y) * (to.wy - y) > 1 then return false end
	if type(hubs) ~= "table" or #hubs == 0 then hubs = nil end
	local kept = {}
	for _, s in ipairs(stops) do
		if s.kind == "lift" or not handmadeNear(c, s.wx, s.wy, whole) then kept[#kept + 1] = s end
	end
	if #kept == 0 and not parent then
		if type(total) ~= "number" or total ~= total or total < 0 or total == huge then return false end
		local py, ps = floor(total + 0.5), floor(total / RUN_SPEED + 0.5)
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
		local secs = floor(s.along / RUN_SPEED + 0.5)
		pieces[#pieces + 1] = {
			kind = "walk", from = from, to = at, label = stopLabel(s, c), step = s.kind,
			choke = { kind = s.kind, name = present(s.to) or present(s.name) or stopZone(s, c) },
			radius = s.r, seg = s.seg, tail = total - s.along, parent = P,
			yards = floor(s.along - doneYards + 0.5), seconds = secs - doneSecs,
			hubs = hubs,
		}
		doneYards, doneSecs, from = s.along, secs, at
		if s.kind == "lift" then
			local other = point(nil, c, s.endX or s.wx, s.endY or s.wy)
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
	local totalSecs = floor(total / RUN_SPEED + 0.5)
	pieces[#pieces + 1] = {
		kind = "walk", from = from, to = whole.to, label = whole.label, step = whole.step,
		radius = whole.radius, waypoint = whole.waypoint, tail = 0, parent = P,
		yards = floor(total - doneYards + 0.5), seconds = totalSecs - doneSecs,
		hubs = hubs,
	}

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

function Travel.SkipReplans(leg)
	local kind = leg.kind
	return kind == "hearth" or (kind == "teleport" and (leg.spell ~= nil or leg.item ~= nil))
		or (kind == "fly" and leg.from ~= nil and leg.from.id ~= nil)
		or (leg.transport ~= nil and kind ~= "lift")
end

function Travel.SkipLeg()
	local leg = legs and legs[ci]
	if not leg then return false end
	if not Travel.SkipReplans(leg) then
		local nextLeg = legs[ci + 1]
		local id, side = nextLeg and nextLeg.crossing, nextLeg and nextLeg.side
		if leg.waypoint and id then
			for _, e in ipairs(crossEnds) do
				if e.id == id and e.side == side then skipped.cross[e] = true end
			end
			skipFor = Nav.GetTarget()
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
		skipped.spells[leg.spell or -(leg.item or 0)] = true
	elseif kind == "fly" then
		skipped.taxi[leg.from.id] = true
	else
		skipped.transports[leg.transport] = true
	end
	skipFor = Nav.GetTarget()
	Travel.Replan()
	return true
end

local FLOOR_DZ, FLAT_ARRIVE = 20, 5
local RIDES = { boat = true, zeppelin = true, tram = true }
local function offFloor(to, pc, px, py, d, dock, reach)
	if not to.z then return false end
	local W = Nav.walk
	local fz = W and W.Floor and W.Floor(pc, px, py)
	if fz then return fz - to.z > FLOOR_DZ or to.z - fz > FLOOR_DZ end
	return d > (dock and reach or FLAT_ARRIVE)
end

function Travel.Aim(pc, px, py)
	if not Travel.Active() then return nil end
	while legs[ci] do
		local leg = legs[ci]
		local kind = leg.kind
		if kind == "walk" then
			if ci == #legs then return nil end
			local to = leg.to
			local W = Nav.walk
			local P = leg.parent
			local passed = P ~= nil and W ~= nil and W.Passed(P.c, P.wx, P.wy, leg.seg)
			local ride = legs[ci + 1]
			local rf = ride and ride.kind == "lift" and ride.from
			local near = rf and rf.c == to.c and rf.wx == to.wx and rf.wy == to.wy and yards(pc, px, py, to.c, to.wx, to.wy) <= LIFT_LEAVE or false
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
			if not passed and (d > reach or offFloor(to, pc, px, py, d, dock, reach)) then
				if W then
					local gc, gx, gy, gz = to.c, to.wx, to.wy, to.z
					if P then gc, gx, gy, gz = P.c, P.wx, P.wy, P.leg.to.z end
					local wc, wx, wy, left = W.Aim(pc, px, py, gc, gx, gy, leg.handmade, gz, P and leg.seg)
					if wc then
						left = left - (leg.tail or 0)
						if left < 0 then left = 0 end
						progressYards = left
						return "walk", wc, wx, wy, left
					end
				end
				progressYards = yards(pc, px, py, to.c, to.wx, to.wy) * WALK_DETOUR
				return "walk", to.c, to.wx, to.wy
			end
			if leg.waypoint then dirty = true end
			advance()
		elseif kind == "lift" then
			local from = leg.from
			if yards(pc, px, py, from.c, from.wx, from.wy) <= LIFT_LEAVE then return "instruction", from.c, from.wx, from.wy end
			advance()
		elseif kind == "fly" then
			local from = leg.from
			if yards(pc, px, py, from.c, from.wx, from.wy) > LEAVE then dirty = true end
			return "instruction", from.c, from.wx, from.wy
		else
			local to = leg.to
			if yards(pc, px, py, to.c, to.wx, to.wy) <= DOCK_ARRIVE then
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
				return "instruction", from.c, from.wx, from.wy
			end
		end
	end
	return nil
end

local function riding()
	local leg = legs and legs[ci]
	return boarded and leg ~= nil and (leg.kind == "boat" or leg.kind == "zeppelin" or leg.kind == "tram")
end

local function samePoint(a, b)
	return a == b or (a ~= nil and b ~= nil and a.c == b.c and a.wx == b.wx and a.wy == b.wy)
end

local function between(leg)
	return (leg.kind == "walk" and not leg.waypoint) or leg.kind == "lift"
end

local function sameWay(a, i, b, j)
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
	local fresh, pc, px, py = plan(Nav.GetTarget())
	if not fresh then return false end
	if sameWay(fresh, 1, legs, ci) then
		if not takePrices(fresh) then return false end
	else
		legs, ci, boarded, progressYards, legSince = fresh, 1, false, nil, GetTime()
		planAt, planC, planX, planY = GetTime(), pc, px, py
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

local lastGhost = false
function Travel:Refresh()
	local taxiNow = onTaxi()
	if wasTaxi and not taxiNow then dirty = true end
	if taxiNow and not wasTaxi and legs and legs[ci] and legs[ci].kind == "fly" then legSince = GetTime() end
	wasTaxi = taxiNow
	if taxiNow or not Nav.GetTarget() or not ns.Get("nav.travel") then return end
	if not riding() and hearthReady() ~= lastHearth then dirty = true end
	local ghost = isGhost()
	if ghost ~= lastGhost then
		lastGhost = ghost
		dirty = true
	end
	if not dirty and not riding() and movedAway() then dirty = true end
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

local function onInfoMessage(_, _, message)
	if message == nil or message ~= ERR_NEWTAXIPATH then return end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if not pc then return end
	refreshFaction()
	local known, best, node = knownSet(), LEARN_FP, nil
	for _, t in ipairs(taxiList) do
		local d = yards(pc, px, py, t.c, t.wx, t.wy)
		if d <= best and allowed(t.faction, playerFaction) then best, node = d, t end
	end
	if node and not known[node.id] then
		known[node.id] = true
		dirty = true
		Travel:Refresh()
	end
end

local function onZone()
	if riding() then return end
	dirty = true
	Travel:Refresh()
end

for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do
	ns.RegisterEvent(event, onZone)
end
ns.RegisterEvent("HEARTHSTONE_BOUND", onBound)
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
	if recordTaxiMap() then Travel.Replan() end
end)
ns.RegisterEvent("UI_INFO_MESSAGE", onInfoMessage)

ns.OnLogin(function()
	refreshFaction()
	Travel.enabled = ns.Get("nav.travel") and true or false
end)

Nav.RegisterModule(Travel)

ns.RegisterCommand("route", function()
	if Nav.SayHandedOff() then return end
	local list = legs
	if not list then
		ns.Print(L["No route: walk straight to the target."])
		return
	end
	for i = ci, #list do
		local leg = list[i]
		ns.Print(format("%d. %s (%d:%02d)", i, leg.label or leg.kind, floor(leg.seconds / 60), leg.seconds % 60))
	end
end, L["Show the travel route to the current target"])
