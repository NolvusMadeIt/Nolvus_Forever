

































































































































































































































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav

local type, ipairs, pcall = type, ipairs, pcall
local sqrt, huge, abs = math.sqrt, math.huge, math.abs

local Walk = {}
Nav.walk = Walk

ns.RegisterDefaults("nav", { navRouting = true, routeStyle = "balanced" })

local PACK = "NolvusQuests_Nav"
local STRAY = 25
local JOIN = 50
local ASK_EVERY = 2
local ASK_FAR, ASK_FAR_EVERY = 2000, 10
local GOAL_MOVED = 1
local FAIL_RETRY, FAIL_MOVED, FAIL_AGAIN = 15, 5, 2
Walk.budgetHold = 60
local Z_OFF = 30





local loadTried = false
local styleSeen

local function inCombat()
	local C = ns.Compat
	if C and C.InCombat then return C.InCombat() end
	return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end




local function load()
	if Nav.Path or loadTried then return end
	if inCombat() or Nav.HandedOff() then return end
	loadTried = true
	if ns.Data and ns.Data.Pack then pcall(ns.Data.Pack, PACK) end
	local P = _G.NolvusQuests_NavEngine
	if type(P) == "table" and type(P.Find) == "function" and type(P.Cancel) == "function" then
		Nav.Path = P
	end
end

local function engine()
	if not ns.Get("nav.navRouting") or Nav.HandedOff() then return nil end
	return Nav.Path
end






local function canSearch(P, c)
	if P.Available and not P.Available(c) then return false end
	if not P.Resident or P.Resident(c) then return true end
	local C = ns.Compat
	return C and C.GetPlayerWorldPosition and C.GetPlayerWorldPosition() == c or false
end




function Walk.Searches(c)
	local P = engine()
	return P ~= nil and c ~= nil and canSearch(P, c)
end
















local function opts(water, map, sx, sy, tx, ty, hx, hy)
	local C = ns.Compat
	local profile = C and C.GetPlayerFaction and C.GetPlayerFaction() or nil
	local D = Nav.danger
	local level = D and D.Level()
	local danger = level and D.Table(level, D.ZoneAt(map, sx, sy), D.ZoneAt(map, tx, ty)) or nil
	local P = engine()
	local home
	if profile and P and P.HubAt then
		home = (sx and P.HubAt(map, sx, sy, profile)) or (tx and P.HubAt(map, tx, ty, profile)) or (hx and P.HubAt(map, hx, hy, profile)) or nil
	end
	return { waterWalking = water and true or false, profile = profile, style = ns.Get("nav.routeStyle"), danger = danger, walkLevel = level or 0, homeHub = home and true or nil }
end





local gc, gx, gy
local gzFor
local gz
local token
local job
local sketchJob
local ptsX, ptsY, ptsZ = {}, {}, {}
local hubs



local function hubsOf(a)
	if type(a) ~= "table" then return nil end
	local h, v = a.hubs, a.avoided
	local entered = type(h) == "table" and #h > 0
	local avoided = type(v) == "table" and #v > 0
	if not (entered or avoided) then return nil end
	h = entered and h or {}
	if avoided then h.avoided = v end
	return h
end
local left = {}
local lastLeft
local count = 0
local idx = 1
local fstate = {}


Walk.dropped = {}
local wanted = false
local landX, landY
local askedAt = -huge
local failed = false
local failAt, failX, failY = 0, 0, 0
local failAgain = false
local shape
local geomVersion = 0
local pumpLegs
local pumpShapes
local release
local city


local function line(points)
	local xs, ys, n, yards = {}, {}, 0, 0
	for i = 1, #points do
		local p = points[i]
		if type(p) == "table" and p.x and p.y then
			n = n + 1
			xs[n], ys[n] = p.x, p.y
			if n > 1 then
				local dx, dy = xs[n] - xs[n - 1], ys[n] - ys[n - 1]
				yards = yards + sqrt(dx * dx + dy * dy)
			end
		end
	end
	return xs, ys, n, yards
end

local function changed()
	geomVersion = geomVersion + 1
	ns.Fire("NAV_ROUTE_GEOMETRY")
end

local function dropSketch()
	if sketchJob then
		local P = Nav.Path
		if P then pcall(P.Cancel, sketchJob) end
		sketchJob = nil
	end
end

local function cancel()
	token = nil
	if job then
		local P = Nav.Path
		if P then pcall(P.Cancel, job) end
		job = nil
	end
	dropSketch()
end


local function restore(c, x, y)
	local T = Nav.travel
	if c and T and T.RestoreWalk then T.RestoreWalk(c, x, y) end
end







local walked = { SPACING = 2, SECONDS = 60, MAX = 300, x = {}, y = {}, t = {}, n = 0, gaps = {}, GAPS = 5 }
function walked.Note(pc, px, py)


	if IsIndoors and IsIndoors() then return end
	local n = walked.n
	if walked.c ~= pc then
		walked.c, n = pc, 0
	elseif n > 0 then
		local dx, dy = px - walked.x[n], py - walked.y[n]
		if dx * dx + dy * dy < walked.SPACING * walked.SPACING then return end
	end
	local now = GetTime()
	local x, y, t = walked.x, walked.y, walked.t
	if n >= walked.MAX or (n > 0 and now - t[1] > walked.SECONDS) then
		local drop = 0
		while drop < n and (n - drop >= walked.MAX or now - t[drop + 1] > walked.SECONDS) do drop = drop + 1 end
		for i = 1, n - drop do x[i], y[i], t[i] = x[i + drop], y[i + drop], t[i + drop] end
		n = n - drop
	end
	n = n + 1
	x[n], y[n], t[n] = px, py, now
	walked.n = n
end


function walked.Use(P, pc)
	if not (P and P.SetTrail) or walked.c ~= pc then return end
	local s, x, y = {}, walked.x, walked.y
	for i = 1, walked.n do
		s[#s + 1], s[#s + 2], s[#s + 3] = x[i], y[i], false
	end
	if #s < 6 then return end
	local ok, n, gx, gy = pcall(P.SetTrail, pc, s)
	walked.set = pc
	if ok and type(n) == "number" and n > 0 then
		local g = walked.gaps
		local last = g[#g]
		if last and last.c == pc and (last.x - gx) ^ 2 + (last.y - gy) ^ 2 < 400 then
			last.n = math.max(last.n, n)
		else
			if #g >= walked.GAPS then table.remove(g, 1) end
			g[#g + 1] = { c = pc, x = gx, y = gy, n = n }
		end
	end
end
function walked.Drop(P)
	if walked.set and P and P.SetTrail then pcall(P.SetTrail, walked.set, nil) end
	walked.set = nil
end

function Walk.WalkedGaps() return walked.gaps end

function Walk.Clear()
	local had, c, x, y = gc ~= nil, gc, gx, gy
	cancel()
	walked.Drop(engine())
	gc, gx, gy, gzFor, gz, count, idx, wanted, failed, hubs, shape = nil, nil, nil, nil, nil, 0, 1, false, false, nil, nil
	Walk.blockedReason = nil
	Walk.checkedOnly, ptsX.checkedPolicy = nil, nil
	city.goal, city.dropped, city.flat = nil, nil, nil
	city.Note(false)
	landX, landY = nil, nil
	for k in pairs(Walk.dropped) do Walk.dropped[k] = nil end
	Nav.follow.Reset(fstate)
	if had then
		restore(c, x, y)
		changed()
	end
end


local function took(points, see)
	local n = 0
	local detail, boarding
	for i = 1, #points do
		local p = points[i]
		if type(p) == "table" and p.x and p.y then
			n = n + 1
			ptsX[n], ptsY[n], ptsZ[n] = p.x, p.y, type(p.z) == "number" and p.z or false
			if p.boarding and p.rideFrom == points[i-1] then
				boarding = boarding or {}
				boarding[n] = p.boarding
			end
			if p.detail then
				if not detail then detail = {} end
				detail[n] = true
			end
		end
	end
	ptsX.detail, ptsX.absoluteDry, ptsX.boarding = detail, points.absoluteDry, boarding
	if see and not points.absoluteDry then n = Nav.follow.Smooth(ptsX, ptsY, ptsZ, n, see, not (IsIndoors and IsIndoors())) end
	for i = n + 1, count do ptsX[i], ptsY[i], ptsZ[i] = nil, nil, nil end
	count = n
	left[n + 1] = nil
	if n > 0 then
		local dx, dy = gx - ptsX[n], gy - ptsY[n]
		left[n] = sqrt(dx * dx + dy * dy)
		for i = n - 1, 1, -1 do
			dx, dy = ptsX[i + 1] - ptsX[i], ptsY[i + 1] - ptsY[i]
			left[i] = left[i + 1] + sqrt(dx * dx + dy * dy)
		end
	end
	idx, shape = 1, nil
	Nav.follow.Reset(fstate)
	Nav.follow.Mark(ptsX, ptsY, ptsZ, left, n, fstate)
	landX, landY = nil, nil
end



local function playerZ(pc)
	local C = ns.Compat
	if not (C and C.GetPlayerUnitPosition) then return nil end
	local ok, _, _, z, instance = pcall(C.GetPlayerUnitPosition)
	if ok and instance == pc and type(z) == "number" then return z end
	return nil
end








local RISE = 4
local MOVE = 1
local EVERY = 0.25
local JUMP = 30
local FRESH = 2
local NEAR = 5
local KEEP = 25
local ZTOL = 10
local LIFT = 8
local INDOOR = 2

local surf = {}
local surfArea = {}
local areaNames = {}
local isNamed = {}
local floorZ
local cand, candMiss, candN = {}, {}, 0
local candIndoor = false
local fC, fX, fY, fAt, fGhost = nil, 0, 0, -huge, false
local onX, onY = 0, 0
local aimAt
local flatAt
local floorAsk = false
local REASK = 5

























city = { CAPITAL = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true },
	TRAIL = 4, GOAL = 10, MOVE = 20, MOVE_HINT = 1, FLAT = 2, SLACK = 40, noteVersion = 0 }




function city.At(c, x, y)
	if not (c and x and y) then return false end
	local T = Nav.travel
	local zone = T and T.ZoneOf and T.ZoneOf(nil, c, x, y)
	if zone ~= nil and city.CAPITAL[zone] == true then return true end
	local C = ns.Compat
	if zone ~= 1420 or not (C and C.WorldToMap) then return false end
	local mx, my = C.WorldToMap(c, x, y, 1458)
	return mx ~= nil and my ~= nil and mx >= 0 and mx <= 100 and my >= 0 and my <= 100
end

function city.Here(c, x, y)
	local dx, dy = x - (city.hx or huge), y - (city.hy or huge)
	if c ~= city.hc or not (dx * dx + dy * dy <= city.MOVE * city.MOVE) then
		city.hc, city.hx, city.hy, city.hin = c, x, y, city.At(c, x, y)
	end
	return city.hin
end






city.LAND, city.LAND_SECONDS = 20, 30
function city.Landed(c, x, y)
	local C = ns.Compat
	local on = C and C.IsOnTaxi and C.IsOnTaxi() and true or false

	local took = city.tookAt ~= nil and GetTime() - city.tookAt > city.TOOK
	if (city.onTaxi or took) and not on and c and x and y then
		city.tookAt = nil
		city.landC, city.landX, city.landY, city.landAt, city.landZ = c, x, y, GetTime(), nil
		city.sAt = nil
		local data = Nav.GetTravelData and Nav.GetTravelData()
		local best = city.LAND * city.LAND
		for _, n in ipairs(data and data.taxi or {}) do
			if n.c == c and type(n.z) == "number" then
				local dx, dy = n.wx - x, n.wy - y
				local d = dx * dx + dy * dy
				if d <= best then best, city.landZ = d, n.z end
			end
		end
	end
	if on then city.tookAt = nil end
	city.onTaxi = on
end
city.TOOK, city.FLOWN = 5, 100

ns.RegisterEvent("PLAYER_CONTROL_LOST", function()
	local C = ns.Compat
	if C and C.IsOnTaxi and C.IsOnTaxi() then city.onTaxi = true end
	if C and C.GetPlayerWorldPosition then city.lostC, city.lostX, city.lostY = C.GetPlayerWorldPosition() end
end)
ns.RegisterEvent("PLAYER_CONTROL_GAINED", function()
	local C = ns.Compat
	if not (C and C.GetPlayerWorldPosition) then return end
	local c, x, y = C.GetPlayerWorldPosition()
	if city.lostX and c and x and y then
		local dx, dy = x - city.lostX, y - city.lostY
		if c ~= city.lostC or dx * dx + dy * dy > city.FLOWN * city.FLOWN then city.onTaxi = true end
	end
	city.lostC, city.lostX, city.lostY = nil, nil, nil
	if city.onTaxi or city.tookAt then city.Landed(c, x, y) end
end)
if hooksecurefunc and TakeTaxiNode then hooksecurefunc("TakeTaxiNode", function() city.tookAt = GetTime() end) end

function city.LandZ(c, x, y)
	if city.landZ == nil or c ~= city.landC or GetTime() - city.landAt > city.LAND_SECONDS then return nil end
	local dx, dy = x - city.landX, y - city.landY
	if dx * dx + dy * dy > city.LAND * city.LAND then return nil end
	return city.landZ
end



function city.Hint(P, c, x, y)
	local F = Nav.npcFloor
	if not city.Here(c, x, y) then return city.LandZ(c, x, y) or (F and F.Talked and F.Talked(c, x, y)) or nil end
	local nz = city.LandZ(c, x, y) or (F and F.Near and F.Near(c, x, y)) or nil
	if P and P.TrailFloor then
		local ok, tz = pcall(P.TrailFloor, c, x, y, city.TRAIL, nz)
		if ok and type(tz) == "number" and not (nz and abs(tz - nz) > RISE) then return tz end
	end
	return nz
end


function city.Start(c, x, y)
	local now = GetTime()
	local dx, dy = x - (city.sx or huge), y - (city.sy or huge)
	if c ~= city.sc or now - (city.sAt or -huge) > EVERY or not (dx * dx + dy * dy <= city.MOVE_HINT * city.MOVE_HINT) then
		city.sc, city.sx, city.sy, city.sAt = c, x, y, now
		city.sz = city.Hint(Nav.Path, c, x, y)
	end
	return city.sz
end





city.SETTLE = 5
function city.Settle(c, x, y, z)
	local now = GetTime()
	local dx, dy = x - (city.tx or huge), y - (city.ty or huge)
	if c ~= city.tc or z ~= city.tz or now - (city.tAt or -huge) > EVERY or not (dx * dx + dy * dy <= city.MOVE_HINT * city.MOVE_HINT) then
		city.tc, city.tx, city.ty, city.tz, city.tAt, city.tOut = c, x, y, z, now, z
		local P = Nav.Path
		if P and P.TrailFloor and city.Here(c, x, y) then
			local ok, tz = pcall(P.TrailFloor, c, x, y, city.TRAIL, z)
			if ok and type(tz) == "number" and abs(tz - z) <= city.SETTLE then city.tOut = tz end
		end
	end
	return city.tOut
end

function city.GoalZ(P, c, x, y)
	if not (P and P.TrailFloor) then return nil end
	local ok, tz = pcall(P.TrailFloor, c, x, y, city.TRAIL)
	return ok and type(tz) == "number" and tz or nil
end


function city.Note(on, approachZ)
	city.approachZ = approachZ
	if not on then city.partialAskX, city.partialAskY = nil, nil end
	on = on and true or nil
	if city.note ~= on then
		city.note = on
		city.noteVersion = city.noteVersion + 1

		if on then ns.Debug("Walk: the last steps here aren't mapped (the walk ends short of its goal's floor, or none was found)") end
	end
end


function city.Lift(pc, px, py)
	local now = GetTime()
	if pc ~= city.liftC or px ~= city.liftX or py ~= city.liftY or now - (city.liftAt or -huge) >= EVERY then
		local X = ns.Transit
		city.liftC, city.liftX, city.liftY, city.liftAt = pc, px, py, now
		city.lift = city.Here(pc, px, py) and X and X.LiftNear and X.LiftNear(pc, px, py, LIFT) ~= nil or false
	end
	return city.lift
end



local function carried(pc, px, py)
	local C, X = ns.Compat, ns.Transit
	if C and C.IsOnTaxi and C.IsOnTaxi() then return true end
	if X and ((X.Riding and X.Riding()) or (X.Carried and X.Carried())) then return true end
	return X and X.LiftNear and X.LiftNear(pc, px, py, LIFT) ~= nil or false
end






local function wet(n, ghost)
	if ghost or n < 2 then return n end
	local C = ns.Compat
	local swim = C and C.IsSwimming and C.IsSwimming() and 1 or 0
	local k = 0
	for i = 1, n do
		if surf[-i] % 2 == swim then k = k + 1 end
	end
	if k == 0 or k == n then return n end
	k = 0
	for i = 1, n do
		if surf[-i] % 2 == swim then
			k = k + 1
			surf[k], surf[-k], surfArea[k] = surf[i], surf[-i], surfArea[i]
		end
	end
	return k
end








local function seed(n)
	if n == 0 then return nil end
	local lo, hi = huge, -huge
	for i = 1, n do
		local z = surf[i]
		if z < lo then lo = z end
		if z > hi then hi = z end
	end
	if hi - lo <= ZTOL then return lo end
	local C = ns.Compat
	if not (C and C.IsIndoors and C.IsIndoors()) then return nil end
	local mlo, mhi, other = huge, -huge, false
	for i = 1, n do
		local z = surf[i]
		if surf[-i] % (2 * INDOOR) >= INDOOR then
			if z < mlo then mlo = z end
			if z > mhi then mhi = z end
		else
			other = true
		end
	end
	if other and mhi >= mlo and mhi - mlo <= ZTOL then return mlo end
	return nil
end




local function bridgeDeck(c, x, y)
	local list = type(_G.NolvusQuestsNavChokepoints) == "table" and _G.NolvusQuestsNavChokepoints[c]
	if type(list) ~= "table" then return nil end
	for i = 1, #list do
		local e = list[i]
		if type(e) == "table" and e.kind == "bridge" and e.wx and e.wy and e.z then
			local r = e.r or 5
			local s = e.sides
			local ax, ay, bx, by = e.wx, e.wy, e.wx, e.wy
			if type(s) == "table" and s[1] and s[2] and s[1].wx and s[2].wx then
				ax, ay, bx, by = s[1].wx, s[1].wy, s[2].wx, s[2].wy
			end
			local dx, dy = bx - ax, by - ay
			local len2 = dx * dx + dy * dy
			local t = len2 > 0 and ((x - ax) * dx + (y - ay) * dy) / len2 or 0
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
			local ex, ey = ax + dx * t - x, ay + dy * t - y
			if ex * ex + ey * ey <= r * r then

				if len2 > 0 and s[1].z and s[2].z then
					if t < 0.5 then return s[1].z + 2 * t * (e.z - s[1].z) end
					return e.z + (2 * t - 1) * (s[2].z - e.z)
				end
				return e.z
			end
		end
	end
	return nil
end



























local function follow(n, deck)
	local ref, low = floorZ, floorZ - 60
	local C = ns.Compat
	local inside = C and C.IsIndoors and C.IsIndoors()
	if deck then
		for i = 1, n do
			local z = surf[i]
			if z <= floorZ + RISE and z >= low and abs(z - deck) <= RISE then
				ref = deck
				break
			end
		end
	end
	local best, gap = nil, huge
	for i = 1, n do
		local z = surf[i]
		local buried = inside and z < floorZ - ZTOL and surf[-i] % (2 * INDOOR) < INDOOR
		if not buried and z <= floorZ + RISE and z >= low and abs(z - ref) < gap then best, gap = z, abs(z - ref) end
	end
	return best
end



local function fits(i, indoors)
	return not indoors or surf[-i] % (2 * INDOOR) >= INDOOR
end







local MISSES = 2
local function candidates(n)
	local C = ns.Compat
	local indoors = C and C.IsIndoors and C.IsIndoors()
	if candN == 0 then
		local any = false
		for i = 1, n do
			if fits(i, indoors) then any = true end
		end
		for i = 1, n do
			local z, near = surf[i], false
			for j = 1, candN do
				if abs(cand[j] - z) <= ZTOL then near = true end
			end
			if not near and (not any or fits(i, indoors)) then
				candN = candN + 1
				cand[candN], candMiss[candN] = z, 0
			end
		end
		candIndoor = any and indoors and true or false
		return nil
	end
	local kept = 0
	for j = 1, candN do
		local c, miss, best, gap = cand[j], candMiss[j], nil, huge
		for i = 1, n do
			local z = surf[i]
			if abs(z - c) <= ZTOL and abs(z - c) < gap and fits(i, indoors) then best, gap = z, abs(z - c) end
		end
		if best then
			miss = 0
		else
			best, miss = c, miss + 1
		end
		local merged = false
		for k = 1, kept do
			if abs(cand[k] - best) <= ZTOL then
				merged = true
				if miss < candMiss[k] then cand[k], candMiss[k] = best, miss end
			end
		end
		if not merged and miss < MISSES then
			kept = kept + 1
			cand[kept], candMiss[kept] = best, miss
		end
	end
	for j = kept + 1, candN do cand[j], candMiss[j] = nil, nil end
	candN = kept

	if candN == 1 and candMiss[1] == 0 then
		local z = cand[1]
		candN, cand[1], candMiss[1] = 0, nil, nil
		return z
	end
	return nil
end


local function dropCandidates()
	for j = 1, candN do cand[j], candMiss[j] = nil, nil end
	candN, candIndoor = 0, false
end








local function named(P, pc, n)
	if not (P.AreaFormat and P.AreaFormat(pc)) then return nil end
	local C = ns.Compat
	local sub = C and C.GetZoneText and select(2, C.GetZoneText())
	if not sub then return nil end
	local lo, hi = huge, -huge
	for i = 1, n do
		local id = surfArea[i]
		isNamed[i] = false
		if id and id ~= 0 then
			local name = areaNames[id]
			if name == nil then
				local N = ns.Names
				name = N and N.Get("subzone", id) or P.AreaName and P.AreaName(pc, id) or false
				if not (N and N.Localised() and not N.Ready()) then areaNames[id] = name end
			end
			if name == sub then
				isNamed[i] = true
				local z = surf[i]
				if z < lo then lo = z end
				if z > hi then hi = z end
			end
		end
	end
	if lo == huge then return nil end
	if hi - lo > ZTOL then return nil, true end
	return lo
end




local function restrict(n)
	local kept = 0
	for j = 1, candN do
		local c, ok = cand[j], false
		for i = 1, n do
			if isNamed[i] and abs(surf[i] - c) <= ZTOL then ok = true end
		end
		if ok then
			kept = kept + 1
			cand[kept], candMiss[kept] = c, candMiss[j]
		end
	end
	for j = kept + 1, candN do cand[j], candMiss[j] = nil, nil end
	candN = kept
	if candN == 0 then
		for i = 1, n do
			if isNamed[i] then
				local z, near = surf[i], false
				for j = 1, candN do
					if abs(cand[j] - z) <= ZTOL then near = true end
				end
				if not near then
					candN = candN + 1
					cand[candN], candMiss[candN] = z, 0
				end
			end
		end
	end
	candIndoor = true
end








city.TALK_OFF = 6
function city.TalkNew(pc, px, py)
	local F = Nav.npcFloor
	if not (F and F.Talked) then return false end
	local tz, at = F.Talked(pc, px, py)
	return tz ~= nil and at ~= city.talkSeen and GetTime() - at <= FRESH
end
function city.Talk(pc, px, py, n)
	if not city.TalkNew(pc, px, py) then return nil end
	local tz, at = Nav.npcFloor.Talked(pc, px, py)
	city.talkSeen = at
	if abs(floorZ - tz) <= city.TALK_OFF then return nil end
	local best, gap = nil, RISE
	for i = 1, n do
		local d = abs(surf[i] - tz)
		if d <= gap then best, gap = surf[i], d end
	end
	return best
end



function city.Pick(P, pc, px, py, n)
	if n == 0 then return nil end
	local h = city.Hint(P, pc, px, py)
	if h == nil then return nil end
	local best, gap = nil, ZTOL
	for i = 1, n do
		local z = surf[i]
		local d = abs(z - h)
		if d <= gap then
			local on = candN == 0
			for j = 1, candN do
				if abs(cand[j] - z) <= ZTOL then on = true end
			end
			if on then best, gap = z, d end
		end
	end
	return best
end






city.NODE = 8
function city.Node(pc, px, py, n)
	local z = city.nodeZ
	if z == nil then return nil end
	local dx, dy = px - city.nodeX, py - city.nodeY
	if pc ~= city.nodeC or dx * dx + dy * dy > city.NODE * city.NODE then
		city.nodeZ = nil
		return nil
	end
	local best, gap = nil, RISE
	for i = 1, n do
		local d = abs(surf[i] - z)
		if d <= gap then best, gap = surf[i], d end
	end
	if best ~= nil then city.nodeZ = nil end
	return best
end

local function track(P, pc, px, py)
	local now = GetTime()
	aimAt = now
	if pc == fC and now - fAt < EVERY then return end
	local dx, dy = px - fX, py - fY
	local d2 = dx * dx + dy * dy
	local T = Nav.travel
	local ghost = T and T.IsGhost and T.IsGhost() or false
	city.Landed(pc, px, py)
	local held = carried(pc, px, py)
	if held or pc ~= fC or ghost ~= fGhost or d2 > JUMP * JUMP or (d2 >= NEAR * NEAR and now - fAt > FRESH) then
		floorZ = nil
		dropCandidates()
	elseif d2 < MOVE * MOVE and city.nodeZ == nil and not (floorZ ~= nil and city.TalkNew(pc, px, py)) then
		fAt = now
		return
	end
	if held then
		fC, fX, fY, fAt, fGhost = pc, px, py, now, ghost
		return
	end




	local ok, n = pcall(P.SurfacesAt, pc, px, py, surf, surfArea)
	if ok and n == nil then
		fC, fAt, fGhost = pc, now, ghost
		return
	end
	fC, fX, fY, fAt, fGhost = pc, px, py, now, ghost
	if ok then n = wet(n, ghost) end
	if not ok then
		floorZ = nil
		dropCandidates()
	elseif floorZ == nil then



		local z, several = named(P, pc, n)
		if several then restrict(n) end
		if z ~= nil then
			floorZ = z
			dropCandidates()
		else


			floorZ = city.Node(pc, px, py, n) or city.Pick(P, pc, px, py, n)
			if floorZ ~= nil then
				dropCandidates()
			elseif candN > 0 then
				floorZ = candidates(n)
			else
				floorZ = seed(n)
				if floorZ == nil then candidates(n) end
			end
		end

		if floorZ ~= nil then
			onX, onY = px, py
			if flatAt and now - flatAt <= REASK and not (city.asked and abs(floorZ - city.asked) <= ZTOL) then flatAt, floorAsk = nil, true end
		end


		if floorZ == nil and flatAt and candIndoor and count > 1 and type(ptsZ[2]) == "number" then
			local on = false
			for j = 1, candN do
				if abs(cand[j] - ptsZ[2]) <= ZTOL then on = true end
			end
			if not on then flatAt, floorAsk = nil, true end
		end
	else



		local z = named(P, pc, n)
		if z ~= nil and abs(z - floorZ) > ZTOL then
			floorZ, onX, onY = z, px, py
		else
			local f = city.Node(pc, px, py, n) or city.Talk(pc, px, py, n) or follow(n, bridgeDeck(pc, px, py))
			if f ~= nil then
				floorZ, onX, onY = f, px, py
			else
				local ox, oy = px - onX, py - onY
				if ox * ox + oy * oy > KEEP * KEEP then floorZ = nil end
			end
		end
	end
end


function Walk.AtNode(c, x, y, z)
	city.nodeC, city.nodeX, city.nodeY, city.nodeZ = c, x, y, z
	local P, C = engine(), ns.Compat
	if P and P.SurfacesAt and C and C.GetPlayerWorldPosition then
		local pc, px, py = C.GetPlayerWorldPosition()
		if pc == c then
			fAt = -huge
			track(P, pc, px, py)
		end
	end
end



release = function()
	aimAt = nil
	local P = Nav.Path
	if P and P.ReleaseSurfaces then pcall(P.ReleaseSurfaces) end
end



local function trackedZ(pc, px, py)
	if floorZ == nil or fC ~= pc or GetTime() - fAt > FRESH then return nil end
	local dx, dy = px - fX, py - fY
	if dx * dx + dy * dy > NEAR * NEAR then return nil end
	return floorZ
end







local function startZ(pc, px, py)
	local z = playerZ(pc)
	if z ~= nil then return z, false, false end

	if city.Lift(pc, px, py) then return nil, false, false end
	z = trackedZ(pc, px, py)
	if z ~= nil then return city.Settle(pc, px, py, z), true, false end
	if candN == 0 or not candIndoor then z = city.Start(pc, px, py) end
	return z, z ~= nil, z ~= nil
end









local sightC, sightZ
local aimC, aimX, aimY
local function sight(x1, y1, x2, y2, z2, z1)
	local P = Nav.Path
	local C = ns.Compat
	local profile = C and C.GetPlayerFaction and C.GetPlayerFaction() or nil
	local ok, clear = pcall(P.Sight, sightC, x1, y1, z1 or sightZ, x2, y2, z2 or nil, profile)
	return ok and clear == true
end





function city.Walls(x1, y1, x2, y2, z1)
	local P = Nav.Path
	local C = ns.Compat
	local profile = C and C.GetPlayerFaction and C.GetPlayerFaction() or nil
	local ok, clear = pcall(P.Sight, sightC, x1, y1, sightZ or z1, x2, y2, nil, profile, true)
	if ok and clear == false then return false end
	return not Nav.danger.Blocked(sightC,x1,y1,x2,y2,profile)
end




local function startFloors(pc, px, py)
	if floorZ ~= nil or candN == 0 or not candIndoor or fC ~= pc or GetTime() - fAt > FRESH then return nil end
	local dx, dy = px - fX, py - fY
	if dx * dx + dy * dy > NEAR * NEAR then return nil end
	local out = {}
	for j = 1, candN do out[j] = cand[j] end
	return out
end



function Walk.Floors(pc, px, py)
	return startFloors(pc, px, py)
end



function Walk.Floor(pc, px, py)
	return (startZ(pc, px, py))
end


local function targetZ(c, x, y)
	local tc, tx, ty, tz = Nav.GetTargetWorld()
	if tz == nil or tc ~= c then return nil end
	local dx, dy = x - tx, y - ty
	if dx * dx + dy * dy > GOAL_MOVED * GOAL_MOVED then return nil end
	return tz
end


function city.MeasureZ(P, c, x, y, z)
	if z == nil and city.At(c, x, y) then z = city.GoalZ(P, c, x, y) end
	return z
end



function Walk.Unmapped()
	return gc ~= nil and city.note == true, city.noteVersion
end





function Walk.GroundStatus(c, x, y, z)
	if not ns.Get("nav.navRouting") or Nav.HandedOff() then return nil end
	if not Nav.Path then return loadTried and "unmapped" or "routing" end
	if gc == c and gx and gzFor == (z or false) and (x-gx)^2 + (y-gy)^2 <= GOAL_MOVED^2 then
		if count > 0 then return nil end
		if Walk.blockedReason then return "unmapped" end
		if failed then return "unmapped" end
	end
	if Nav.Path.Available and not Nav.Path.Available(c) then return "unmapped" end
	return "routing"
end



local function offFloor(points, z, answer)
	if type(answer) == "table" and answer.reached then return false end
	for i = #points - 1, 2, -1 do
		local pz = type(points[i]) == "table" and points[i].z
		if type(pz) == "number" then return abs(pz - z) > Z_OFF end
	end
	return false
end















local function ask(P, pc, px, py, flat, terminal)
	wanted, Walk.failHold = true, nil
	if inCombat() then return end


	local X = ns.Transit
	if X and X.Carried and X.Carried() then return end
	wanted = false
	askedAt, failed = GetTime(), false
	Walk.askX, Walk.askY = px, py
	cancel()
	walked.Use(P, pc)
	if P.Available and not P.Available(pc) then


		Walk.blockedReason = "unmapped"
		failed, failAt, failX, failY = true, askedAt, px, py
		return
	end
	local mine = {}
	token = mine
	local ghost = Nav.travel and Nav.travel.IsGhost and Nav.travel.IsGhost() or false
	local z = gz
	local sz, tracked, hinted = startZ(pc, px, py)
	local floors
	if flat == "floors" and tracked and sz ~= nil then
		floors, sz, hinted = { sz }, nil, false
	elseif flat and tracked then
		sz, tracked, hinted = nil, false, false
	end

	if not floors then
		floors = sz == nil and not flat and startFloors(pc, px, py) or nil
		if floors then tracked = true end
	end

	local retry = (not flat and sz ~= nil and city.Here(pc, px, py)) and "floors" or true


	floorAsk = false
	if (sz == nil or hinted) and not flat then flatAt = GetTime() else flatAt = nil end
	city.asked = hinted and sz or nil
	local inCity = z ~= nil and city.goal


	local o = type(Walk.checkedOnly) == "table" and Walk.checkedOnly or opts(ghost, pc, px, py, gx, gy)
	local to = { x = gx, y = gy, z = z, reach = z ~= nil and city.GOAL or nil }
	local ok, handle = pcall(P.Find, pc, { x = px, y = py, z = sz, floors = floors }, to, function(points, reason, answer)
		if token ~= mine then return end
		token, job = nil, nil
		dropSketch()
		local got = type(points) == "table" and #points > 0
		if Walk.checkedOnly and not (got and sz ~= nil and not flat and not city.dropped and type(answer) == "table"
			and answer.walkChecked == true and not answer.reached and reason ~= "no safe walking route") then


			got, reason = false, "no safe walking route"
		end



		if not got and reason == "budget" and not terminal then
			failed, failAt, failX, failY, Walk.failHold = true, GetTime(), px, py, Walk.budgetHold
			count, hubs, shape = 0, nil, nil
			restore(gc, gx, gy)
			changed()
			pumpLegs()
			return
		end





		local tgt = Nav.GetTarget()
		if not got and reason == "no safe walking route" and z and not inCity and not city.CAPITAL[tgt and tgt.map or 0]
			and not terminal and not Walk.checkedOnly and not (type(answer) == "table" and answer.blockedReason) then
			gz, city.dropped = nil, true
			ask(P, pc, px, py, flat)
			return
		end









		local tc, tx, ty = Nav.GetTargetWorld()
		if not got and z and inCity and not city.flat and not terminal and not Walk.checkedOnly
			and tc == gc and tx and (tx - gx) ^ 2 + (ty - gy) ^ 2 <= GOAL_MOVED * GOAL_MOVED
			and (reason == "no safe walking route" or not tracked) and not (type(answer) == "table" and answer.blockedReason) then
			city.flat = sqrt((gx - px) * (gx - px) + (gy - py) * (gy - py))
			gz, city.dropped = nil, true
			ask(P, pc, px, py, flat)
			return
		end
		if got and city.flat and z == nil and type(answer) == "table" and type(answer.yards) == "number"
			and answer.yards > city.FLAT * city.flat + city.SLACK then
			got, reason = false, "no safe walking route"
			city.Note(true)
		end
		if not got and reason == "no safe walking route" then
			if terminal and count > 0 then return end
			Walk.blockedReason = type(answer) == "table" and answer.blockedReason or "unmapped"

			if failAgain == false and not Walk.checkedOnly and not (type(answer) == "table" and answer.blockedReason) then failAgain = true end
			count, hubs, shape, failed, failAt, failX, failY = 0, nil, nil, true, GetTime(), px, py
			restore(gc,gx,gy)
			changed()
			pumpLegs()
			return
		end


		if terminal and not (got and points.absoluteDry and type(answer)=="table" and not answer.reached) then return end
		if tracked and not got then
			ask(P, pc, px, py, retry)
			return
		end
		if z and not got and not inCity then
			gz, city.dropped = nil, true
			ask(P, pc, px, py, flat)
			return
		end
		local approach = got and type(answer) == "table" and answer.reached
		city.Note(city.dropped or (z ~= nil and (not got or approach or offFloor(points, z))), type(approach) == "table" and approach.z or nil)
		if got then
			failed = false
			if P.Rush then P.Rush(false) end
			Walk.blockedReason = nil
			sightC = gc
			ptsX.checkedPolicy = Walk.checkedOnly and o or nil
			took(points, P.Sight and sight or nil)
			landX, landY = px, py
			hubs = hubsOf(answer)
			if Walk.Split then Walk.Split() end
		else
			failed, failAt, failX, failY = true, GetTime(), px, py
			count, hubs, shape = 0, nil, nil
			restore(gc, gx, gy)


			local T = Nav.travel
			if reason == "unreachable" and not inCity and T and T.WalkUnreachable then T.WalkUnreachable(gc, gx, gy) end
		end
		changed()
		pumpLegs()
	end, o)
	if not ok then
		token = nil
		if terminal then return end
		if tracked then return ask(P, pc, px, py, retry) end
		if z and not inCity then
			gz, city.dropped = nil, true
			return ask(P, pc, px, py, flat)
		end
		city.Note(z ~= nil or city.dropped)
		failed, failAt, failX, failY = true, askedAt, px, py
		return
	end
	if token == mine then
		job = handle


		if type(handle) == "table" then handle.urgent = true end
	end


	if count == 0 and not shape and P.FindCoarse then
		local okShape, h = pcall(P.FindCoarse, pc, { x = px, y = py, z = sz }, to, function(points)
			if token ~= mine then return end
			sketchJob = nil
			if type(points) ~= "table" or count > 0 then return end
			local xs, ys, n = line(points)
			if n < 2 then return end
			shape = { xs = xs, ys = ys, n = n }
			changed()
		end, o)
		if okShape and token == mine then
			sketchJob = h
			if type(h) == "table" then h.urgent = true end
		end
	end
end















function Walk.Probe(pc, px, py, gx, gy, gz, callback, place, originZ)
	local P = engine()
	if not (P and pc and canSearch(P, pc)) or inCombat() then return nil end
	local ghost = Nav.travel and Nav.travel.IsGhost and Nav.travel.IsGhost() or false
	local o = opts(ghost, pc, px, py, gx, gy)
	local sz, tracked = originZ, false
	if not place then sz, tracked = startZ(pc, px, py) end
	if not place and sz == nil and city.Lift(pc, px, py) then return callback(false) end
	local floors = not place and sz == nil and startFloors(pc, px, py) or nil
	local job = {}
	local to = { x = gx, y = gy, z = gz, reach = gz ~= nil and city.GOAL or nil }
	local function find(from, again)
		local ok, handle = pcall(P.Find, pc, from, to, function(points, reason, answer)
			if job.cancelled then return end
			job.handle = nil
			if reason == "no safe walking route" or (type(answer) == "table" and answer.reached) then




				if to.z ~= nil and reason == "no safe walking route" and not (type(answer) == "table" and answer.blockedReason)
					and not city.At(pc, gx, gy) then
					to = { x = gx, y = gy }
					return find(from, again)
				end
				return callback(false)
			end
			local water = Nav.travel and Nav.travel.IsGhost and Nav.travel.IsGhost() or false
			if water ~= ghost or o.style ~= ns.Get("nav.routeStyle") or o.profile ~= ns.Compat.GetPlayerFaction()
				or o.walkLevel ~= (Nav.danger.Level() or 0) then return callback(false) end
			local n = type(points) == "table" and #points or 0
			if again and n == 0 then return find({ x = px, y = py }) end
			local first, last = n > 0 and points[1], n > 0 and points[n]


			if type(first) ~= "table" or type(last) ~= "table"
				or (sz and (type(first.z) ~= "number" or not (abs(first.z - sz) <= 1)))
				or (to.z and (type(last.z) ~= "number" or not (abs(last.z - to.z) <= 1))) then return callback(false) end
			if floors then
				local matches = false
				for i = 1, #floors do
					if first.z and abs(first.z - floors[i]) <= 1 then matches = true break end
				end
				if not matches then return callback(false) end
			end
			local along, x, y = 0, px, py
			local checked = type(answer) == "table" and answer.walkChecked == true
			for i = 1, n do
				local q = points[i]
				if type(q) ~= "table" or type(q.x) ~= "number" or type(q.y) ~= "number" then return callback(false) end
				if i > 1 then
					local dx, dy = q.x - x, q.y - y
					along = along + sqrt(dx * dx + dy * dy)
				end
				x, y = q.x, q.y
			end


			if (px - first.x)^2 + (py - first.y)^2 > .02^2 or (gx - x)^2 + (gy - y)^2 > .02^2 then return callback(false) end


			local complete = checked and sz ~= nil and from.z == sz and first.x == px and first.y == py and x == gx and y == gy
			callback(along, first.x, first.y, complete and points or nil)
		end, o)
		if not ok then
			if again then return find({ x = px, y = py }) end
			return callback(false)
		end
		job.handle = handle
	end
	find({ x = px, y = py, z = sz, floors = floors }, tracked or floors ~= nil)
	return job
end

function Walk.CancelProbe(job)
	if type(job) ~= "table" or job.cancelled then return end
	job.cancelled = true
	local P = Nav.Path
	if P and job.handle then pcall(P.Cancel, job.handle) end
	job.handle = nil
end















local BAKED_END = 3
local function takeBaked(pc, px, py)
	local E = ns.Engine
	local step = E and E.GetStepIndex and E.GetStepIndex()
	local leg = step and Nav.BakedLeg and Nav.BakedLeg(step)
	if not (leg and leg.c == pc and leg.n >= 2) then return false end
	local n, xs, ys, zs = leg.n, leg.xs, leg.ys, leg.zs
	local ex, ey, reach = xs[n] - gx, ys[n] - gy, leg.left[n] + BAKED_END
	local sz = playerZ(pc)
	if ex * ex + ey * ey > reach * reach or (sz and gz and abs(zs[n] - gz) > ZTOL) then return false end
	if gz and zs[n] < gz - RISE and select(5, Nav.GetTargetWorld()) then return false end
	local best, bk, bt = huge, 1, 0
	for k = 1, n - 1 do
		local ax, ay = xs[k], ys[k]
		local dx, dy = xs[k + 1] - ax, ys[k + 1] - ay
		local len2 = dx * dx + dy * dy
		local t = len2 > 0 and ((px - ax) * dx + (py - ay) * dy) / len2 or 0
		if t < 0 then t = 0 elseif t > 1 then t = 1 end
		local qx, qy = ax + dx * t - px, ay + dy * t - py
		local d = qx * qx + qy * qy
		if d < best and (not sz or abs(zs[k] + (zs[k + 1] - zs[k]) * t - sz) <= ZTOL) then best, bk, bt = d, k, t end
	end
	if best > STRAY * STRAY then return false end
	local za, zb = zs[bk], zs[bk + 1]
	ptsX.detail, ptsX.absoluteDry, ptsX.boarding = nil, nil, nil
	ptsX[1], ptsY[1], ptsZ[1] = xs[bk] + (xs[bk + 1] - xs[bk]) * bt, ys[bk] + (ys[bk + 1] - ys[bk]) * bt, za + (zb - za) * bt
	local m = 1
	for k = bk + 1, n do
		m = m + 1
		ptsX[m], ptsY[m], ptsZ[m] = xs[k], ys[k], zs[k]
	end


	local P = Nav.Path
	if P and P.Sight then
		sightC = pc
		m = Nav.follow.Smooth(ptsX, ptsY, ptsZ, m, sight, not (IsIndoors and IsIndoors()), leg.cls, bk)
	end
	for i = m + 1, count do ptsX[i], ptsY[i], ptsZ[i] = nil, nil, nil end
	count = m
	left[m + 1] = nil
	left[m] = leg.left[n]
	for i = m - 1, 1, -1 do
		local dx, dy = ptsX[i + 1] - ptsX[i], ptsY[i + 1] - ptsY[i]
		left[i] = left[i + 1] + sqrt(dx * dx + dy * dy)
	end
	idx, failed, wanted, hubs = 1, false, false, nil
	Nav.follow.Reset(fstate)
	Nav.follow.Mark(ptsX, ptsY, ptsZ, left, m, fstate)
	if Walk.Split then Walk.Split() end
	changed()
	pumpLegs()
	return true
end

function Walk.Aim(pc, px, py, goalC, goalX, goalY, handmade, goalZ, stop, checkedOnly)
	local P = engine()
	if P and P.SurfacesAt and pc then track(P, pc, px, py) end
	if pc then walked.Note(pc, px, py) end


	if P and pc and pc == goalC and city.Lift(pc, px, py) and playerZ(pc) == nil then
		if gc then Walk.Clear() end
		return nil, nil, nil, nil, "unmapped"
	end
	if handmade or not P or pc ~= goalC then
		if gc then Walk.Clear() end
		if not handmade and pc == goalC and not P then
			return nil, nil, nil, nil, Walk.GroundStatus(goalC, goalX, goalY, goalZ)
		end
		return nil
	end
	local tz = (type(goalZ) == "number" and goalZ) or targetZ(goalC, goalX, goalY) or false
	if gc ~= goalC or gx == nil or tz ~= gzFor or Walk.checkedOnly ~= checkedOnly
		or (checkedOnly and (gx ~= goalX or gy ~= goalY))
		or (goalX - gx) * (goalX - gx) + (goalY - gy) * (goalY - gy) > GOAL_MOVED * GOAL_MOVED then
		local had = count > 0 or shape ~= nil
		cancel()
		gc, gx, gy, count, idx, failed, hubs, shape = goalC, goalX, goalY, 0, 1, false, nil, nil
		failAgain = false
		Walk.blockedReason = nil
		Walk.checkedOnly, ptsX.checkedPolicy = checkedOnly, nil
		landX, landY = nil, nil
		city.refineX,city.refineY=nil,nil
		for k in pairs(Walk.dropped) do Walk.dropped[k] = nil end
		Nav.follow.Reset(fstate)


		city.goal, city.dropped, city.flat = city.At(goalC, goalX, goalY), nil, nil
		gzFor, gz = tz, tz or (city.goal and city.GoalZ(P, goalC, goalX, goalY)) or nil
		city.Note(false)
		askedAt = -huge
		if had then changed() end
		if checkedOnly or not takeBaked(pc, px, py) then
			if P.Rush then P.Rush(true) end
			ask(P, pc, px, py)
		end
	elseif floorAsk then


		floorAsk = false
		ask(P, pc, px, py)
	elseif failed then
		local dx, dy = px - failX, py - failY
		local wait = GetTime() - failAt
		if failAgain and wait >= FAIL_AGAIN then
			failAgain = nil
			ask(P, pc, px, py)
		elseif wait >= (Walk.failHold or FAIL_RETRY) and dx * dx + dy * dy > FAIL_MOVED * FAIL_MOVED then ask(P, pc, px, py) end
	elseif wanted then
		ask(P, pc, px, py)
	elseif token ~= nil and ns.Transit and ns.Transit.Carried and ns.Transit.Carried() then


		cancel()
		wanted = true
	end
	if count == 0 then
		return nil, nil, nil, nil, Walk.GroundStatus(gc, gx, gy, tz)
	end
	if checkedOnly and not Walk.CheckedAt(goalC, goalX, goalY, tz) then return nil,nil,nil,nil,true end


	if city.approachZ and gzFor and not stop then
		local xy = (px - gx)^2 + (py - gy)^2
		if xy <= Nav.DEFAULT_RADIUS^2 then
			local z = startZ(pc, px, py)
			local last = (ptsX[count] - gx)^2 + (ptsY[count] - gy)^2 + (city.approachZ - gzFor)^2
			local reach = Nav.follow.REACH
			if z and last > reach^2 and (last >= xy + (z - gzFor)^2 or
				(xy <= reach^2 and abs(z - gzFor) > reach and abs(city.approachZ - gzFor) > reach and abs(city.approachZ - z) <= 1)) then
				aimC, aimX, aimY, lastLeft = nil, nil, nil, nil
				return nil, nil, nil, nil, true
			end
		end
	end










	local outdoors = not (IsIndoors and IsIndoors())
	local join = outdoors and JOIN or nil
	local look, reach
	if P.Sight then
		sightC, sightZ, reach = pc, startZ(pc, px, py), city.Walls
		if outdoors and sightZ ~= nil then look = sight end
	end



	if landX then
		local mx, my = px - landX, py - landY
		Nav.follow.Catch(ptsX, ptsY, ptsZ, left, count, fstate, px, py, sqrt(mx * mx + my * my), STRAY, stop, (startZ(pc, px, py)))
		landX, landY = nil, nil
	end
	local ax, ay = Nav.follow.Step(ptsX, ptsY, ptsZ, left, count, fstate, px, py, stop, join, look, outdoors, reach)
	idx = fstate.idx
	aimC, aimX, aimY = ax and pc, ax, ay
	if not ax then
		lastLeft = nil
		if city.approachZ ~= nil then


			local dx, dy = px - ptsX[count], py - ptsY[count]
			if dx * dx + dy * dy > Nav.follow.REACH^2 and not token and not wanted
				and GetTime() - askedAt >= ASK_EVERY and (not city.partialAskX
					or (px - city.partialAskX)^2 + (py - city.partialAskY)^2 > Nav.follow.REACH^2) then
				city.partialAskX, city.partialAskY = px, py
				ask(P, pc, px, py)
			end
			return nil, nil, nil, nil, true
		end
		return nil
	end




	local aimAlong = fstate.aimAlong
	local dx, dy
	if aimAlong then
		dx, dy = ax - px, ay - py
		lastLeft = sqrt(dx * dx + dy * dy) + (left[1] - aimAlong)
	else
		local ix, iy = ptsX[idx] or ptsX[count], ptsY[idx] or ptsY[count]
		dx, dy = ix - px, iy - py
		lastLeft = sqrt(dx * dx + dy * dy) + left[idx <= count and idx or count]
	end
















	local every = lastLeft > ASK_FAR and ASK_FAR_EVERY or ASK_EVERY
	local ax0, ay0 = Walk.askX, Walk.askY
	local moved = not ax0 or (px - ax0) * (px - ax0) + (py - ay0) * (py - ay0) > FAIL_MOVED * FAIL_MOVED
	if moved and fstate.off > STRAY and not fstate.sighted and token == nil and not wanted and GetTime() - askedAt >= every then ask(P, pc, px, py) end
	return pc, ax, ay, lastLeft
end



function Walk.CheckedAt(c, x, y, z)
	local o = ptsX.checkedPolicy
	return count > 0 and o and gc == c and gx == x and gy == y and gzFor == (z or false)
		and (type(Walk.checkedOnly) ~= "table" or Walk.checkedOnly == o)
		and o.waterWalking == (not not Nav.travel.IsGhost()) and o.profile == ns.Compat.GetPlayerFaction()
		and o.walkLevel == (Nav.danger.Level() or 0) and o.style == ns.Get("nav.routeStyle")
end

local function isGoal(c, x, y)
	return count > 0 and gc == c and (x - gx) * (x - gx) + (y - gy) * (y - gy) <= GOAL_MOVED * GOAL_MOVED
end



function Walk.ExhaustedAt(c, x, y, z)
	return count >= 2 and fstate.idx == count + 1 and gc == c and gx == x and gy == y
		and gzFor == z and gz == z and not (token or wanted or failed or Walk.blockedReason
			or city.note or city.dropped or city.approachZ)
		and ptsZ[count] and abs(ptsZ[count] - z) < .02
		and (ptsX[count] - x)^2 + (ptsY[count] - y)^2 < .02^2
end



function Walk.RefineTerminal(c,px,py,x,y,z)
	if not isGoal(c,x,y) or gz~=z or token or wanted or failed or city.note or city.dropped
		or ptsX.absoluteDry or inCombat() or (px-x)^2+(py-y)^2>20^2 then return end
	if city.refineX and (px-city.refineX)^2+(py-city.refineY)^2<=4^2 then return end
	local P=engine()
	if not P or not P.FinalDrySight or not canSearch(P,c) or (ns.Transit and ns.Transit.Carried and ns.Transit.Carried()) then return end
	city.refineX,city.refineY=px,py
	ask(P,c,px,py,nil,true)
end



function Walk.OnApproachFloor(c, x, y, goalZ, playerZ)
	local deck = city.approachZ
	return deck ~= nil and gzFor == goalZ and isGoal(c, x, y) and abs(deck - goalZ) > 5 and abs(playerZ - deck) < abs(playerZ - goalZ)
end


function Walk.Left(c, x, y)
	if not isGoal(c, x, y) then return nil end
	return lastLeft
end



function Walk.Progress(c, x, y)
	if not isGoal(c, x, y) or fstate.off == nil then return nil end
	return fstate.along, fstate.off
end



function Walk.DetailAimZ(x,y,px,py,pz)
	local detail=ptsX.detail
	if not detail then return end
	local h,onPiece
	for i=math.max(2,idx-1),math.min(count,idx+3) do
		if detail[i-1] and detail[i] and ptsZ[i-1] and ptsZ[i] then
			local ax,ay=ptsX[i-1],ptsY[i-1];local dx,dy=ptsX[i]-ax,ptsY[i]-ay
			local d=dx*dx+dy*dy
			if d>.000001 then
				local t=((x-ax)*dx+(y-ay)*dy)/d
				if t>=-1e-7 and t<=1+1e-7 and (ax+t*dx-x)^2+(ay+t*dy-y)^2<.000001 then
					local z=ptsZ[i-1]+t*(ptsZ[i]-ptsZ[i-1])
					if h and abs(z-h)>.1 then return end
					h=z


					if ptsX.absoluteDry and pz then
						local s=((px-ax)*dx+(py-ay)*dy)/d
						if s>=-1e-7 and s<=t and (ax+s*dx-px)^2+(ay+s*dy-py)^2<.000001
							and abs(ptsZ[i-1]+s*(ptsZ[i]-ptsZ[i-1])-pz)<=.19 then onPiece=true end
					end
				end
			end
		end
	end
	return h,onPiece
end




function Walk.SightAim()
	if count == 0 or not fstate.sighted then return nil end
	return aimC, aimX, aimY
end






function Walk.LastAim()
	if count == 0 or not aimC then return nil end
	return aimC, aimX, aimY
end



function Walk.LiveLeft(c, x, y)
	if count == 0 or not aimC or gc ~= c or gx == nil or (x - gx) * (x - gx) + (y - gy) * (y - gy) > GOAL_MOVED * GOAL_MOVED then return nil end
	return lastLeft
end


function Walk.Passed(c, x, y, seg)
	return seg ~= nil and isGoal(c, x, y) and idx > seg + 1
end












































Walk.measureRange = 3000
local MEASURE_MAX = 16
local MEASURE_CHOSEN = 6000
local MEASURE_KEEP = 4
local START_NEAR = 50
local MEASURE_NEAR = 400

local measures = {}
local measuring
local measureOwed

local function sameTarget(e, c, x, y, water, goalZ)
	return e.c == c and e.water == water and e.x == x and e.y == y and e.goalZ == goalZ and e.o
		and e.o.profile == ns.Compat.GetPlayerFaction() and e.o.walkLevel == (Nav.danger.Level() or 0) and e.o.style == ns.Get("nav.routeStyle")
end

local function findMeasure(c, x, y, water, goalZ)
	for i = #measures, 1, -1 do
		if sameTarget(measures[i], c, x, y, water, goalZ) then return measures[i] end
	end
	return nil
end

local function cancelMeasure()
	local e = measuring
	measuring, measureOwed = nil, nil
	if e and e.job then
		local P = Nav.Path
		if P then pcall(P.Cancel, e.job) end
	end
end

local function storeMeasure(e)
	for i = #measures, 1, -1 do
		if sameTarget(measures[i], e.c, e.x, e.y, e.water, e.goalZ) then table.remove(measures, i) end
	end
	measures[#measures + 1] = e
	if #measures > MEASURE_KEEP then table.remove(measures, 1) end
end


local function placeIndex(e, x, y, z)
	local pts = e.pts
	for i = 1, #pts do
		if i ~= e.si and pts[i].x == x and pts[i].y == y and pts[i].z == z then return i end
	end
	return nil
end












function Walk.UnpricedTransfer(c, x, y, water, goalZ, from)
	water = water or false
	local e = measuring
	if not (e and sameTarget(e, c, x, y, water, goalZ)) then e = findMeasure(c, x, y, water, goalZ) end
	local i = e and placeIndex(e, from.wx, from.wy, from.z)
	if i == nil then return false end
	local costs = e.costs or e.partial
	if (e.unjoined or e.capped or e.pruned or (e.gaveUp and not e.costs)) and e.z == goalZ and (not costs or costs[i] == nil) then return false end
	return not (e.checked or (not e.costs and e.partial)) or (goalZ and e.z ~= goalZ) or not costs or type(costs[i]) ~= "number"
end


function Walk.MeasureBusy()
	return measuring ~= nil
end



function Walk.HeldFor()
	if not measuring then return 0 end
	measuring.heldAt = measuring.heldAt or GetTime()
	return GetTime() - measuring.heldAt
end




function Walk.GiveUp(ask)
	if not measuring then return false end
	if not ask then measuring.gaveUp = true end
	return measuring.gaveUp == true
end








local function measuredCost(e, c, wx, wy, start, z)
	if c ~= e.c or (e.goalZ and e.z ~= e.goalZ) then return nil end
	local costs, yards = e.costs, e.yards
	local i
	if start then
		i = e.si
		if not i then return nil end


		if start ~= "inside" and (wx ~= e.sx or wy ~= e.sy or e.pts[i].z ~= z) then return nil end
	else
		i = placeIndex(e, wx, wy, z)
	end
	local m = i and costs[i]
	if m == false then return false, nil, true end
	if m == nil and i and e.floors and e.floors[i] and e.checked then return e.floors[i], e.floors[i], e.o end
	if type(m) ~= "number" then return nil end
	local y = yards and yards[i]
	if type(y) ~= "number" then y = m end
	if e.checked then return m, y, e.o end
end


function Walk.Measured(c, x, y, water, goalZ)
	if not engine() then return nil end
	local e = findMeasure(c, x, y, water or false, goalZ)
	return e and e.lookup
end



local function measured(mine, decided)
	measuring = nil
	mine.lookup = function(wc, wx, wy, start, z) return measuredCost(mine, wc, wx, wy, start, z) end
	storeMeasure(mine)
	local T = Nav.travel
	local tc, tx, ty, tz = Nav.GetTargetWorld()
	if decided and tc and T and T.Remeasured and sameTarget(mine, tc, tx, ty, T.IsGhost and T.IsGhost() or false, tz)
		and (not tz or mine.z == tz) then T.Remeasured() end
	pumpLegs()
end









local function batch(P, mine, z)
	local pts, water = mine.pts, mine.water
	mine.z, mine.o = z, mine.o or opts(water, mine.c, nil, nil, mine.x, mine.y, mine.sx, mine.sy)
	mine.partial, mine.firstPriced, mine.unjoined, mine.capped, mine.pruned, mine.floors = nil, false, nil, nil, nil, nil
	local inCity = z ~= nil and mine.city
	local first
	for i = 1, #pts do
		if pts[i].first then first = i break end
	end


	local function progress(costs, _, job)
		if measuring ~= mine or type(costs) ~= "table" then return end
		mine.partial = costs
		mine.unjoined, mine.capped = type(job) == "table" and job.unjoined or nil, type(job) == "table" and job.capped or nil
		if first and not mine.firstPriced and (costs[first] ~= nil or mine.unjoined or mine.capped) then
			mine.firstPriced = true
			local T = Nav.travel
			if T and T.Waiting and T.Waiting() then T.Remeasured() end
		end
	end
	local ok, handle = pcall(P.FindMany, mine.c, { x = mine.x, y = mine.y, z = z, reach = z ~= nil and city.GOAL or nil }, pts, function(costs, reason, answer)
		if measuring ~= mine then return end
		mine.job = nil
		costs = type(costs) == "table" and costs or {}
		mine.yards = type(answer) == "table" and type(answer.yards) == "table" and answer.yards or nil
		mine.checked = type(answer) == "table" and answer.walkChecked == true
		mine.unjoined, mine.capped = type(answer) == "table" and answer.unjoined or nil, type(answer) == "table" and answer.capped or nil


		mine.pruned = type(answer) == "table" and answer.pruned or nil
		mine.floors = mine.pruned and answer.floors or nil
		mine.bound = mine.pruned and mine.si and type(costs[mine.si]) == "number" and costs[mine.si] or nil
		local found, refused = false, false
		for i = 1, #pts do
			if type(costs[i]) == "number" then found = true
			elseif costs[i] == false then refused = true end
		end
		if not found and z and not inCity and not (mine.goalZ and refused) and not mine.unjoined and not mine.capped and reason ~= "no safe walking route" then return batch(P, mine, nil) end
		mine.costs = costs


		measured(mine, refused or (found and mine.checked) or mine.unjoined or mine.capped)
	end, mine.o, true, progress)
	if not ok then
		if z and not inCity then return batch(P, mine, nil) end
		measuring = nil
		return
	end
	if measuring == mine then mine.job = handle end
end


local function sameOpts(a, b)
	if not (a and b) or a.waterWalking ~= b.waterWalking or a.profile ~= b.profile or a.style ~= b.style or a.walkLevel ~= b.walkLevel or a.homeHub ~= b.homeHub then return false end
	local da, db = a.danger, b.danger
	if da == db then return true end
	if type(da) ~= "table" or type(db) ~= "table" then return false end
	for k, v in pairs(da) do
		if db[k] ~= v then return false end
	end
	for k, v in pairs(db) do
		if da[k] ~= v then return false end
	end
	return true
end













local function remeasureStart(P, e, c, x, y, water, p)
	if not (e.lookup and e.costs and e.pts) or e.z ~= city.MeasureZ(P, c, x, y, e.goalZ) then return false end
	local other = false
	for i = 1, #e.pts do
		if i ~= e.si and type(e.costs[i]) == "number" then other = true end
	end
	if not other then return false end
	local o = opts(water, c, nil, nil, x, y, p.wx, p.wy)
	if not sameOpts(o, e.o) then return false end
	local pt = { x = p.wx, y = p.wy, z = p.z, floors = p.z == nil and startFloors(c, p.wx, p.wy) or nil }
	local pts, costs, yards = {}, {}, e.yards and {} or nil
	for i, q in ipairs(e.pts) do
		pts[i], costs[i] = q, e.costs[i]
		if yards then yards[i] = e.yards[i] end
	end
	local si = e.si or #pts + 1
	pts[si], costs[si] = pt, nil
	if yards then yards[si] = nil end
	local mine = { c = c, x = x, y = y, water = water, pts = pts, si = si, sx = pt.x, sy = pt.y, z = e.z, goalZ = e.goalZ, o = o, costs = costs, yards = yards, city = e.city,
		pruned = e.pruned, bound = e.bound, floors = e.floors }
	measuring = mine
	local ok, handle = pcall(P.FindMany, c, { x = x, y = y, z = e.z, reach = e.z and city.GOAL or nil }, { pt }, function(got, _, answer)
		if measuring ~= mine then return end
		mine.job = nil
		local m
		if type(got) == "table" then m = got[1] end


		local priced = type(m) == "number" and type(answer) == "table" and answer.walkChecked == true and e.checked
		mine.checked = e.checked
		if priced or m == false then costs[si] = m end
		if yards and priced and type(answer.yards) == "table" then yards[si] = answer.yards[1] end
		if e.pruned and not (priced and e.bound and m <= e.bound) then mine.stale = true end
		measured(mine, priced or m == false)
	end, o, true)
	if not ok then
		measuring = nil
		return false
	end
	if measuring == mine then mine.job = handle end
	return true
end











function Walk.Measure(c, x, y, water, places, goalZ)
	water = water or false
	if measuring and not sameTarget(measuring, c, x, y, water, goalZ) then cancelMeasure() end
	local P = engine()
	if not (P and P.FindMany) or type(places) ~= "table" or not canSearch(P, c) then return false end

	for _, p in ipairs(places) do
		if p.start then
			local dx, dy = p.wx - x, p.wy - y
			if dx * dx + dy * dy < MEASURE_NEAR * MEASURE_NEAR then
				measureOwed = nil
				return false
			end
			break
		end
	end
	if inCombat() then
		measureOwed = { c = c, x = x, y = y, goalZ = goalZ, places = places }
		return false
	end
	measureOwed = nil


	local X = ns.Transit
	if X and X.Carried and X.Carried() then return false end
	if measuring then return true end

	local pick, far = {}, {}
	local reach = Walk.measureRange * Walk.measureRange
	local others = false
	for _, p in ipairs(places) do
		local dx, dy = p.wx - x, p.wy - y
		local d = dx * dx + dy * dy
		if d <= reach then
			local at = #pick + 1
			while at > 1 and far[at - 1] > d do
				pick[at], far[at] = pick[at - 1], far[at - 1]
				at = at - 1
			end
			pick[at], far[at] = p, d
			if #pick > MEASURE_MAX then pick[#pick], far[#far] = nil, nil end
		end
	end
	local chosen = MEASURE_CHOSEN * MEASURE_CHOSEN
	for _, p in ipairs(places) do
		if p.chosen and not p.start then
			local dx, dy = p.wx - x, p.wy - y
			if dx * dx + dy * dy <= chosen then
				local included = false
				for _, q in ipairs(pick) do
					if not q.start and q.wx == p.wx and q.wy == p.wy and q.z == p.z then included = true; break end
				end
				if not included then pick[#pick + 1] = p end
			end
		end
	end
	for _, p in ipairs(pick) do
		if not p.start then others = true end
	end
	if not others then return false end
	local e = findMeasure(c, x, y, water, goalZ)
	if e then
		local start, other = nil, false
		for _, p in ipairs(pick) do
			if p.start then

				local dx, dy = p.wx - (e.sx or p.wx), p.wy - (e.sy or p.wy)
				if not e.si or (dx == 0 and dy == 0 and e.pts[e.si].z ~= p.z) or dx * dx + dy * dy > START_NEAR * START_NEAR then start = p end
			elseif not placeIndex(e, p.wx, p.wy, p.z) then
				other = true
				break
			end
		end
		if not (start or other or e.stale) then return false end
		if start and not other and not e.stale and remeasureStart(P, e, c, x, y, water, start) then return true end
	end

	local pts, si = {}, nil
	for _, p in ipairs(pick) do

		pts[#pts + 1] = { x = p.wx, y = p.wy, z = p.z, floors = p.start and p.z == nil and startFloors(c, p.wx, p.wy) or nil,
			first = p.chosen and not p.start or nil, bound = p.start or nil }
		if p.start then si = #pts end
	end
	if e then
		for i, p in ipairs(e.pts) do
			if i ~= e.si then
				local seen = false
				for k = 1, #pts do
					if k ~= si and pts[k].x == p.x and pts[k].y == p.y and pts[k].z == p.z then seen = true end
				end
				if not seen then pts[#pts + 1] = p end
			end
		end
	end
	local mine = { c = c, x = x, y = y, goalZ = goalZ, water = water, pts = pts, si = si, sx = si and pts[si].x, sy = si and pts[si].y, city = city.At(c, x, y) }
	measuring = mine
	batch(P, mine, city.MeasureZ(P, c, x, y, goalZ))
	return measuring == mine
end

























local LEG = { KEEP = 32, CROSS_DETOUR = 2 }

local legPaths, legOrder = {}, {}
local legToken, legJob, legKey
local legsWanted = false
local shapeToken, shapeJob, shapeKey
local shapesOwed = false

local function ghostNow()
	local T = Nav.travel
	return T and T.IsGhost and T.IsGhost() or false
end

local function legKeyOf(from, to, ghost)
	return from.c .. ":" .. from.wx .. ":" .. from.wy .. ":" .. (from.z or "") .. ":" .. to.wx .. ":" .. to.wy .. ":" .. (to.z or "") .. (ghost and ":w" or "")
end

local function cancelLeg()
	local handle = legJob
	legToken, legJob, legKey = nil, nil, nil
	if handle then
		local P = Nav.Path
		if P then pcall(P.Cancel, handle) end
	end
end

local function cancelShape()
	local handle = shapeJob
	shapeToken, shapeJob, shapeKey = nil, nil, nil
	if handle then
		local P = Nav.Path
		if P then pcall(P.Cancel, handle) end
	end
end

local function keepLeg(key, e)
	if legPaths[key] == nil then legOrder[#legOrder + 1] = key end
	legPaths[key] = e
	if #legOrder > LEG.KEEP then legPaths[table.remove(legOrder, 1)] = nil end
end


local function legPath(from, to)
	if not (from and to and from.c == to.c and from.wx and to.wx) then return nil end
	local e = legPaths[legKeyOf(from, to, ghostNow())]
	return e and e.n > 1 and e or nil
end




function Walk.LegPath(from, to)
	local e = legPath(from, to)
	if not e or e.coarse then return nil end
	return e.yards, e.hubs
end


local function afterGoto(legs, i)
	return i == #legs and Walk.FollowsGoto(Nav.GetTarget(), legs[i].from)
end





local function searchable(legs, i, P)
	local leg = legs[i]
	return leg.kind == "walk" and (not leg.handmade or leg.crossing ~= nil) and not leg.parent and leg.from.c == leg.to.c
		and canSearch(P, leg.from.c) and not afterGoto(legs, i)
end



local function firstOwn(legs, ci)
	return legs[ci] and legs[ci].handmade and ci or ci + 1
end




local function arrowPending(legs, ci)
	local leg = legs[ci]
	if not (leg and leg.kind == "walk") or leg.handmade or afterGoto(legs, ci) then return false end
	local goal = leg.parent or leg.to
	if gc ~= goal.c or not gx then return true end
	local dx, dy = goal.wx - gx, goal.wy - gy
	if dx * dx + dy * dy > GOAL_MOVED * GOAL_MOVED then return true end
	return count == 0 and not failed
end


function LEG.complete(points, answer, from, to, z)
	if type(points) ~= "table" or #points < 2 or (type(answer) == "table" and answer.reached) then return false end
	if from.z == nil and z == nil then return true end
	if not (type(answer) == "table" and answer.walkChecked == true) then return false end
	local a, b = points[1], points[#points]
	return type(a) == "table" and type(b) == "table" and a.x == from.wx and a.y == from.wy and b.x == to.wx and b.y == to.wy
		and (not from.z or (type(a.z) == "number" and abs(a.z - from.z) <= 1))
		and (not z or (type(b.z) == "number" and abs(b.z - z) <= 1))
end

local function searchLeg(P, mine, key, from, to, z, ghost)
	local T = Nav.travel
	local ok, handle = pcall(P.Find, from.c, { x = from.wx, y = from.wy, z = from.z }, { x = to.wx, y = to.wy, z = z, reach = z ~= nil and city.GOAL or nil }, function(points, _, answer)
		if legToken ~= mine then return end
		legJob = nil
		legToken, legKey = nil, nil
		local e = false
		if LEG.complete(points, answer, from, to, z) then
			local xs, ys, n, yards = line(points)
			if n > 1 then
				local a = type(answer) == "table" and answer or nil
				if a and type(a.yards) == "number" then yards = a.yards end
				e = { xs = xs, ys = ys, n = n, yards = yards, hubs = hubsOf(a) }
			end
		end
		keepLeg(key, e)

		if not (e and T and T.PricePaths and T.PricePaths()) then changed() end
		pumpLegs()
	end, opts(ghost, from.c, from.wx, from.wy, to.wx, to.wy))
	if not ok then
		legToken, legKey = nil, nil
		keepLeg(key, false)
		return
	end
	if legToken == mine then legJob = handle end
end

pumpLegs = function()
	local P = engine()
	local T = Nav.travel
	local legs, ci = Nav.GetRoute()
	if not (P and legs and ci and T and T.Active and T.Active()) then
		cancelLeg()
		legsWanted = false
		return
	end
	local ghost = ghostNow()
	local nextLeg, nextKey, nextAt, kept = nil, nil, nil, false
	for i = firstOwn(legs, ci), #legs do
		local leg = legs[i]
		if searchable(legs, i, P) then
			local key = legKeyOf(leg.from, leg.to, ghost)
			local e = legPaths[key]
			if key == legKey then
				kept = true
			elseif (e == nil or (e and e.coarse)) and not nextLeg then
				nextLeg, nextKey, nextAt = leg, key, i
			end
		end
	end
	if legJob and not kept then cancelLeg() end
	if legToken then return end
	if not nextLeg then
		legsWanted = false
		return
	end

	if measuring or token or wanted or inCombat() or arrowPending(legs, ci) then
		legsWanted = true
		return
	end
	legsWanted = false
	local mine, to = {}, nextLeg.to
	legToken, legKey = mine, nextKey
	local z = nextAt == #legs and city.MeasureZ(P, to.c, to.wx, to.wy, targetZ(to.c, to.wx, to.wy))
	searchLeg(P, mine, nextKey, nextLeg.from, to, z or to.z, ghost)
end






pumpShapes = function()
	local P = engine()
	local T = Nav.travel
	local legs, ci = Nav.GetRoute()
	shapesOwed = not P and ns.Get("nav.navRouting") and true or false
	if not (P and P.FindCoarse and legs and ci and T and T.Active and T.Active()) then
		cancelShape()
		return
	end
	local ghost = ghostNow()

	local nextLeg, nextKey, nextAt, kept, whole = nil, nil, nil, false, false
	local oneLeg, oneKey, oneAt
	for i = firstOwn(legs, ci), #legs do
		local leg = legs[i]
		if searchable(legs, i, P) then
			local key = legKeyOf(leg.from, leg.to, ghost)
			local e = legPaths[key]
			if key == shapeKey then
				kept = true
			elseif e == nil and not nextLeg then
				nextLeg, nextKey, nextAt = leg, key, i
			elseif e and e.cluster and not oneLeg then
				oneLeg, oneKey, oneAt = leg, key, i
			end
		end
	end
	if shapeJob and not kept then cancelShape() end
	if shapeToken then return end
	if not nextLeg then

		if oneLeg and (token or wanted or arrowPending(legs, ci)) then
			shapesOwed = true
			return
		end
		nextLeg, nextKey, nextAt, whole = oneLeg, oneKey, oneAt, true
	end
	if not nextLeg then return end
	local mine, from, to = {}, nextLeg.from, nextLeg.to
	local z = (nextAt == #legs and targetZ(to.c, to.wx, to.wy)) or to.z
	shapeToken, shapeKey = mine, nextKey
	local ok, handle = pcall(P.FindCoarse, from.c, { x = from.wx, y = from.wy, z = from.z }, { x = to.wx, y = to.wy, z = z }, function(points, reason, answer)
		if shapeToken ~= mine then return end
		shapeToken, shapeJob, shapeKey = nil, nil, nil



		local was = legPaths[nextKey]
		if was == nil or (was and was.cluster) then
			local e = { coarse = true, n = 0, cluster = not whole and reason == "cluster" or nil }
			if LEG.complete(points, answer, from, to, z) then
				e.xs, e.ys, e.n, e.yards = line(points)
				local a = type(answer) == "table" and answer or nil
				if not points.coarse and e.n > 1 and not (z and offFloor(points, z, answer)) then
					e.coarse, e.hubs = nil, hubsOf(a)
					if a and type(a.yards) == "number" then e.yards = a.yards end
				end
			end
			keepLeg(nextKey, e)

			if e.n > 1 and not (not e.coarse and T.PricePaths and T.PricePaths()) then changed() end
		end
		pumpShapes()
	end, opts(ghost, from.c, from.wx, from.wy, to.wx, to.wy), whole)
	if not ok then
		shapeToken, shapeKey = nil, nil
		keepLeg(nextKey, { coarse = true, n = 0 })
		return
	end
	if shapeToken == mine then shapeJob = handle end
end





















local DZ = { STOP = 30, RIDE = 20 }


local function project(x, y)
	local bestD, bestA, bestT = huge, 1, 0
	for a = 1, count - 1 do
		local ax, ay = ptsX[a], ptsY[a]
		local dx, dy = ptsX[a + 1] - ax, ptsY[a + 1] - ay
		local len2 = dx * dx + dy * dy
		local t = 0
		if len2 > 0 then
			t = ((x - ax) * dx + (y - ay) * dy) / len2
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
		end
		local ex, ey = ax + dx * t - x, ay + dy * t - y
		local d = ex * ex + ey * ey
		if d < bestD then bestD, bestA, bestT = d, a, t end
	end
	local a = bestA
	local dx, dy = ptsX[a + 1] - ptsX[a], ptsY[a + 1] - ptsY[a]
	return sqrt(bestD), a, ptsX[a] + dx * bestT, ptsY[a] + dy * bestT, left[1] - left[a] + sqrt(dx * dx + dy * dy) * bestT, bestT
end


local function pointAt(along)
	local total = left[1] - left[count]
	if along >= total then return ptsX[count], ptsY[count] end
	for a = 1, count - 1 do
		local s, e = left[1] - left[a], left[1] - left[a + 1]
		if along <= e then
			local t = e > s and (along - s) / (e - s) or 0
			return ptsX[a] + (ptsX[a + 1] - ptsX[a]) * t, ptsY[a] + (ptsY[a + 1] - ptsY[a]) * t
		end
	end
	return ptsX[count], ptsY[count]
end


local function climbs(a)
	local before, after = ptsZ[a > 1 and a - 1 or 1], ptsZ[a + 2 <= count and a + 2 or count]
	if not (before and after) or before == after then return nil end
	return after > before
end





local function rides(a, z1, z2)
	local before, after = ptsZ[a > 1 and a - 1 or 1], ptsZ[a + 2 <= count and a + 2 or count]
	if not (type(before) == "number" and type(after) == "number" and abs(after - before) >= DZ.RIDE) then return false end
	if not (type(z1) == "number" and type(z2) == "number") then return true end
	local tol = DZ.RIDE / 2
	local lo, hi = before < after and before or after, before < after and after or before
	return lo <= (z1 < z2 and z1 or z2) + tol and hi >= (z1 < z2 and z2 or z1) - tol
end

local function liftId(c, wx, wy)
	local X = ns.Transit
	if not (X and X.LiftNear) then return nil end
	local ok, id, name = pcall(X.LiftNear, c, wx, wy)
	if ok then return id, name end
	return nil
end


local function areaName(id, english)
	local N = ns.Names
	return (N and id and N.Area(id)) or english
end



function Walk.Stops(pc, px, py)
	if count < 2 or not gc then return nil end
	local SNAP = 15
	local MIN_STEP = 20
	local LOOK = 25


	local dropped, AGAIN = Walk.dropped, 100
	local _, _, _, _, here = project(px, py)
	local total = left[1] - here
	local minX, maxX, minY, maxY = huge, -huge, huge, -huge
	for i = 1, count do
		local x, y = ptsX[i], ptsY[i]
		if x < minX then minX = x end
		if x > maxX then maxX = x end
		if y < minY then minY = y end
		if y > maxY then maxY = y end
	end
	local found = {}
	local function consider(e, kind)
		local r = tonumber(e.r) or SNAP
		if e.wx + r < minX or e.wx - r > maxX or e.wy + r < minY or e.wy - r > maxY then return end
		local d, a, sx, sy, along, t = project(e.wx, e.wy)
		along = along - here



		local ridden = false
		if kind == "lift" then
			local P = _G.NolvusQuestsNavChokepoints
			local o = e.pair and type(P) == "table" and type(P[gc]) == "table" and P[gc][e.pair]
			if type(o) == "table" then ridden = rides(a, tonumber(e.z), tonumber(o.z)) else ridden = rides(a, tonumber(e.top), tonumber(e.bottom)) end
		end
		if d > r then return end
		if ridden then
			if along < -r then return end
		else



			if along < MIN_STEP then
				dropped[e] = true
				return
			end
			if dropped[e] then
				if along < AGAIN then return end
				dropped[e] = nil
			end
			if along > total - MIN_STEP then return end
		end



		local ez, za, zb = tonumber(e.z), ptsZ[a], ptsZ[a + 1]
		if not ridden and ez and za and zb and abs(za - ez) > DZ.STOP and abs(zb - ez) > DZ.STOP then return end




		found[#found + 1] = { kind = kind, entry = e, wx = sx, wy = sy, r = r < 5 and 5 or r > 20 and 20 or r, along = along, seg = a,
			stop = kind == "lift" and a or a + (t < 1 and t or 1 - 1e-6), ridden = ridden }
	end
	local packed = type(_G.NolvusQuestsNavChokepoints) == "table" and _G.NolvusQuestsNavChokepoints[gc]
	if type(packed) == "table" then


		local selected
		if ptsX.boarding then
			selected = {}
			for i = 2, count do
				local e = ptsX.boarding[i]
				if e and packed[e.pair] then
					selected[e], selected[packed[e.pair]] = true, true
					local a, r = i-1, tonumber(e.r) or SNAP
					local along = left[1] - left[a] - here
					if along >= -r then
						found[#found+1] = { kind = "lift", entry = e, wx = e.wx, wy = e.wy, r = math.max(5, math.min(20, r)),
							along = math.max(0, along), seg = a, stop = a, ridden = true, boarding = true }
					end
				end
			end
		end
		for _, e in ipairs(packed) do
			if type(e) == "table" and e.wx and e.wy and e.kind and not (selected and selected[e]) then consider(e, e.kind) end
		end
	else
		local X = ns.Transit
		local ok, lifts = false, nil
		if X and X.Lifts then ok, lifts = pcall(X.Lifts) end
		if ok and type(lifts) == "table" then
			for _, e in ipairs(lifts) do
				if e.c == gc and e.wx and e.wy then consider(e, "lift") end
			end
		end
	end
	table.sort(found, function(a, b) return a.along < b.along end)

	local stops, lastAlong, used = {}, -huge, {}
	for _, f in ipairs(found) do
		local e = f.entry
		if (f.boarding or not used[e]) and (f.along - lastAlong >= MIN_STEP or f.ridden) then
			local s = { kind = f.kind, name = areaName(e.area, e.name), zone = areaName(e.zoneArea, e.zone), wx = f.wx, wy = f.wy, r = f.r, along = f.along, seg = f.seg,
				stop = f.stop, entry = e }
			if f.kind == "lift" then


				local other = packed and e.pair and packed[e.pair]
				local side = e.liftEnd
				if not f.boarding then
					local up = climbs(f.seg)
					if up ~= nil then side = up and "bottom" or "top" end
				end
				if other and side and e.liftEnd and other.liftEnd == side and e.liftEnd ~= side then
					e, other = other, e
					s.name, s.zone = areaName(e.area, e.name), areaName(e.zoneArea, e.zone)
				end
				if other then
					used[other] = true
					s.endX, s.endY = other.wx, other.wy
					s.z, s.endZ = e.z, other.z
				end
				s.side = side
				local id, name = liftId(gc, e.wx, e.wy)
				if packed then


					local N = ns.Names
					local own = N and e.liftObject and N.Object(e.liftObject)
					s.lift, s.name = id or e.id, own or (N and N.Localised() and name) or e.lift or name or s.name
				else
					s.lift, s.name = e.id or id, e.name or name
				end
			elseif type(e.sides) == "table" then

				local ax, ay = pointAt(f.along + here + LOOK)
				local best, bestD = nil, huge
				for _, side in ipairs(e.sides) do
					if type(side) == "table" and side.wx and side.wy then
						local dx, dy = side.wx - ax, side.wy - ay
						local d = dx * dx + dy * dy
						if d < bestD then best, bestD = side, d end
					end
				end
				s.to = best and areaName(best.zoneArea, best.area) or nil
			end
			stops[#stops + 1] = s
			lastAlong = f.along
		end
	end
	return stops, total
end



function Walk.Split()
	local T = Nav.travel
	if not (T and T.SplitWalk and gc) or count < 2 then return end
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if pc ~= gc then return end

	local legs, ci = Nav.GetRoute()
	local cur = legs and ci and legs[ci]
	if cur and cur.parent then
		for k = ci - 1, 1, -1 do
			local l = legs[k]
			if l.parent ~= cur.parent then break end
			if l.entry then Walk.dropped[l.entry] = true end
		end
	end
	local stops, total = Walk.Stops(pc, px, py)
	if stops then T.SplitWalk(gc, gx, gy, stops, total, hubs) end
end










local wayIn = { REACH = 100 }



local WAY_IN_YD = 500



local SAME_SPOT_YD = 3

city.NPC_KIND = { accept = true, turnin = true, talk = true, interact = true }


local function worldOf(t)
	local C = ns.Compat
	if not (C and C.MapToWorld and t.map and t.x and t.y) then return nil end
	return C.MapToWorld(t.map, t.x, t.y, t.f)
end




















function Walk.FollowsGoto(target, from)
	local w = wayIn
	if target ~= w.target then
		w.target, w.step, w.goal, w.yd = target, nil, nil, nil
		if type(target) ~= "table" or not (target.stepIndex and target.goalIndex) then return false end
		local E = ns.Engine
		local guide = E and E.GetGuide and E.GetGuide()
		local steps = type(guide) == "table" and guide.steps
		if type(steps) ~= "table" then return false end
		local bc, bx, by = worldOf(target)
		w.c, w.x, w.y = bc, bx, by
		local s, g = target.stepIndex, target.goalIndex - 1
		while s >= 1 and not w.step do
			local goals = steps[s] and steps[s].goals
			if type(goals) == "table" then
				if g == nil then g = #goals end
				for k = g, 1, -1 do
					local goal = goals[k]
					if type(goal) == "table" and goal.map ~= nil and goal.x ~= nil then
						local ac, ax, ay = worldOf(goal)
						local d2 = ac and ac == bc and (ax - bx) ^ 2 + (ay - by) ^ 2 or nil
						if goal.t == "goto" or not (d2 and d2 <= SAME_SPOT_YD * SAME_SPOT_YD) then
							if goal.t == "goto" and d2 and d2 <= WAY_IN_YD * WAY_IN_YD then w.step, w.goal, w.yd = s, k, math.sqrt(d2) end
							s = 0
							break
						end
					end
				end
			end
			s, g = s - 1, nil
		end
	end
	if not w.step then return false end
	local E = ns.Engine
	if not (E and E.GoalDone and E.GoalDone(w.step, w.goal) == true) then return false end

	local pc, px, py
	if from then
		pc, px, py = from.c, from.wx, from.wy
	else
		local C = ns.Compat
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	end
	if pc and px and w.x and pc == w.c and (px - w.x) ^ 2 + (py - w.y) ^ 2 > (w.yd + w.REACH) ^ 2 then return false end
	if not city.NPC_KIND[target.kind] or target.spots or target.spot or target.area or target.search then return true end
	return city.GotoClear(target)
end






function city.GotoClear(target)
	local C, P = ns.Compat, Nav.Path
	if not (C and C.GetPlayerWorldPosition and P and P.Sight) then return true end
	local pc, px, py = C.GetPlayerWorldPosition()
	local tc, tx, ty = worldOf(target)
	if not (pc and px and tc == pc and tx) then return true end
	local now, k = GetTime(), city.gotoSight
	if k and k.target == target and (k.clear == false or (now - k.at < EVERY and (px - k.x) ^ 2 + (py - k.y) ^ 2 < MOVE * MOVE)) then return k.clear end
	local z, clear = startZ(pc, px, py), true
	if z ~= nil then
		local profile = C.GetPlayerFaction and C.GetPlayerFaction() or nil
		local ok, s = pcall(P.Sight, pc, px, py, z, tx, ty, tonumber(target.z), profile, true)
		clear = not (ok and s == false)
	end
	if not k then k = {}; city.gotoSight = k end
	k.target, k.at, k.x, k.y, k.clear = target, now, px, py, clear
	return clear
end





local KIND = { fly = "flight" }
local geom, geomBuilt, geomRoute, geomGround = nil, -1, -1, nil

local function pt(list, c, wx, wy)
	if c and wx and wy then list[#list + 1] = { c, wx, wy } end
end


local function walkPoints(pts, c, wx, wy, a, b)
	if not isGoal(c, wx, wy) then return false end
	for i = a or 1, b or count do pt(pts, c, ptsX[i], ptsY[i]) end
	return true
end



local function shapePoints(pts, c, wx, wy)
	local s = shape
	if not s or count > 0 or gc ~= c or (wx - gx) * (wx - gx) + (wy - gy) * (wy - gy) > GOAL_MOVED * GOAL_MOVED then return false end
	for i = 1, s.n do pt(pts, c, s.xs[i], s.ys[i]) end
	return true
end




local function ownLine(legs, i, ci, P)
	local leg = legs[i]
	if i == ci and not leg.handmade then return nil end
	if not (P and searchable(legs, i, P)) then return nil end
	local lp = legPath(leg.from, leg.to)
	if lp and leg.handmade then
		local dx, dy = leg.to.wx - leg.from.wx, leg.to.wy - leg.from.wy
		if lp.yards > LEG.CROSS_DETOUR * sqrt(dx * dx + dy * dy) then return nil end
	end
	return lp
end

local function build(ground)
	local out = {}
	local E = engine()
	local T = Nav.travel
	local legs, ci = Nav.GetRoute()
	local C = ns.Compat
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if legs and ci and T and T.Active() then
		local lastParent, prevSeg = nil, 0
		for i = ci, #legs do
			local leg = legs[i]
			local from, to = leg.from, leg.to
			local pts, straight = {}, nil
			local P = leg.parent
			if P ~= lastParent then
				lastParent, prevSeg = P, 0
				for k = i - 1, 1, -1 do
					local before = legs[k]
					if not P or before.parent ~= P then break end
					if before.seg then
						prevSeg = before.seg
						break
					end
				end
			end
			if leg.kind == "walk" and P then

				pt(pts, from.c, from.wx, from.wy)
				walkPoints(pts, P.c, P.wx, P.wy, prevSeg + 1, leg.seg)
				if leg.seg then
					pt(pts, to.c, to.wx, to.wy)
					prevSeg = leg.seg
				end
			elseif leg.kind == "walk" then






				local lp = ownLine(legs, i, ci, E)
				if lp then
					for k = 1, lp.n do pt(pts, from.c, lp.xs[k], lp.ys[k]) end
				elseif not walkPoints(pts, to.c, to.wx, to.wy) and not (i == ci and shapePoints(pts, to.c, to.wx, to.wy)) and (i ~= ci or ground) then
					local c, x, y = from.c, from.wx, from.wy
					if i == ci and pc == c then x, y = px, py end

					if c == to.c then
						pt(pts, c, x, y)
						pt(pts, to.c, to.wx, to.wy)
						straight = true
					end
				end
			elseif leg.kind == "fly" and leg.stops then
				for _, node in ipairs(leg.stops) do pt(pts, node.c, node.wx, node.wy) end
			elseif leg.kind == "hearth" or leg.kind == "teleport" then
				if i == ci and pc then pt(pts, pc, px, py) else pt(pts, from.c, from.wx, from.wy) end
				pt(pts, to.c, to.wx, to.wy)
			else
				pt(pts, from.c, from.wx, from.wy)
				pt(pts, to.c, to.wx, to.wy)
			end

			out[#out + 1] = { kind = KIND[leg.kind] or leg.kind, pts = pts, current = i == ci, choke = leg.choke, straight = straight }
		end
	else
		local tc, tx, ty = Nav.GetTargetWorld()
		if tc then
			local pts = {}
			if not walkPoints(pts, tc, tx, ty) and not shapePoints(pts, tc, tx, ty) and ground and pc == tc and Nav.CanDrawGroundApproach(pc, px, py, tx, ty) then
				pt(pts, pc, px, py)
				pt(pts, tc, tx, ty)
				out[1] = { kind = "walk", pts = pts, current = true, straight = true }
			elseif #pts > 0 then
				out[1] = { kind = "walk", pts = pts, current = true }
			end
		end
	end
	return { legs = out }
end

function Nav.GetRouteGeometry()
	if not Nav.GetTarget() or Nav.HandedOff() then return nil end
	local T = Nav.travel
	local route = T and T.version or 0
	local ground = Nav.CanDrawGroundApproach()
	if not geom or geomBuilt ~= geomVersion or geomRoute ~= route or geomGround ~= ground then
		geom, geomBuilt, geomRoute, geomGround = build(ground), geomVersion, route, ground
	end
	return geom
end




ns.On("ROUTE_CHANGED", function(legs)
	local _, ci = Nav.GetRoute()
	local leg = legs and ci and legs[ci]
	if leg and leg.kind == "walk" and not leg.parent and not leg.handmade and count > 1 then Walk.Split() end
	changed()
	pumpShapes()
	pumpLegs()
end)
ns.On("ROUTE_ADVANCED", function(legs, ci)


	local done = legs and ci and legs[ci - 1]
	if done and done.parent and done.entry then Walk.dropped[done.entry] = true end
	changed()
	pumpShapes()
	pumpLegs()
end)





function Walk:OnTarget(target)
	if not target then
		Walk.Clear()
		release()
		cancelMeasure()
		cancelLeg()
		cancelShape()
	elseif Nav.Path and Nav.Path.Rush then

		Nav.Path.Rush(true)
	end
	changed()
end






local function searchAgain()
	Walk.Clear()
	cancelMeasure()
	for i = #measures, 1, -1 do measures[i] = nil end
	cancelLeg()
	cancelShape()
	for i = #legOrder, 1, -1 do legPaths[legOrder[i]], legOrder[i] = nil, nil end
	local T = Nav.travel
	if T and T.Replan then T.Replan() end
end

function Walk:OnSettings()
	if ns.Get("nav.navRouting") then
		load()
	else
		if gc then Walk.Clear() end
		cancelMeasure()
		cancelLeg()
		cancelShape()
	end

	local style = ns.Get("nav.routeStyle")
	if styleSeen ~= nil and style ~= styleSeen then searchAgain() end
	styleSeen = style
end




ns.RegisterEvent("PLAYER_LEVEL_UP", function()
	searchAgain()
end)

function Walk:Refresh()
	if ns.Get("nav.navRouting") and not Nav.Path and not loadTried then load() end

	if aimAt and GetTime() - aimAt > FRESH then release() end
	if not engine() then

		if measuring or measureOwed then cancelMeasure() end
		if legToken then cancelLeg() end
		if shapeToken then cancelShape() end
		return
	end

	local X = ns.Transit
	if measuring and X and X.Carried and X.Carried() then cancelMeasure() end
	local o = measureOwed
	if o and not inCombat() then
		measureOwed = nil
		local tc, tx, ty, tz = Nav.GetTargetWorld()


		if tc == o.c and tx == o.x and ty == o.y and tz == o.goalZ then
			local T = Nav.travel
			Walk.Measure(tc, tx, ty, T and T.IsGhost and T.IsGhost() or false, o.places, tz)
		end
	end
	if shapesOwed and not shapeToken then pumpShapes() end
	if legsWanted then pumpLegs() end
end

ns.OnLogin(function()
	if ns.Get("nav.navRouting") then load() end
end)

Nav.RegisterModule(Walk)
