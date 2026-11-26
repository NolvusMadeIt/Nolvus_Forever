local ADDON, ns = ...
local Nav = ns.Nav

local type, ipairs, pcall = type, ipairs, pcall
local sqrt, huge, abs = math.sqrt, math.huge, math.abs

local Walk = {}
Nav.walk = Walk

ns.RegisterDefaults("nav", { navRouting = false, routeStyle = "balanced" })

local PACK = "Nolvus_Nav"
local STRAY = 25
local JOIN = 50
-- Off the line: a new path is asked for only after you have been more than OFF_LINE yards from it
-- for OFF_HOLD seconds, moved OFF_MOVED yards since the last ask and ASK_EVERY seconds have gone by.
-- Until then the arrow keeps steering you back onto the line ahead (Follow.lua).
-- The aim along the line is worked out again only after AIM_MOVED yards or AIM_EVERY seconds.
local K = { OFF_LINE = 40, OFF_HOLD = 3, OFF_MOVED = 15, AIM_MOVED = 0.5, AIM_EVERY = 0.2, gen = 0 }
local ASK_EVERY = 8
local ASK_FAR, ASK_FAR_EVERY = 2000, 10
local GOAL_MOVED = 1
local FAIL_RETRY, FAIL_MOVED = 15, 25
local Z_OFF = 30
local PULL = 6
local DIRECT_MOVE, DIRECT_EVERY = 6, 1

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
	local P = _G.Nolvus_NavEngine
	if type(P) == "table" and type(P.Find) == "function" and type(P.Cancel) == "function" then
		Nav.Path = P
	end
end

local function engine()
	if not ns.Get("nav.navRouting") or Nav.HandedOff() or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return nil end
	return Nav.Path
end

local function canSearch(P, c)
	if P.Available and not P.Available(c) then return false end
	if not P.Resident or P.Resident(c) then return true end
	local C = ns.Compat
	return C and C.GetPlayerWorldPosition and C.GetPlayerWorldPosition() == c or false
end

local function opts(water, map, sx, sy, tx, ty, hx, hy)
	local C = ns.Compat
	local profile = C and C.GetPlayerFaction and C.GetPlayerFaction() or nil
	local D = Nav.danger
	local level = D and D.Level()
	local danger = level and D.Table(level, D.ZoneAt(map, sx, sy), D.ZoneAt(map, tx, ty)) or nil
	local P, home = Nav.Path, nil
	if profile and P and P.HubAt then
		home = (sx and P.HubAt(map, sx, sy, profile)) or (tx and P.HubAt(map, tx, ty, profile)) or (hx and P.HubAt(map, hx, hy, profile)) or nil
	end
	return { waterWalking = water and true or false, profile = profile, style = ns.Get("nav.routeStyle"), danger = danger, homeHub = home and true or nil }
end

---------------------------------------------------------------------------
-- The current walk
---------------------------------------------------------------------------

local gc, gx, gy
local gzFor
local gz
local token
local job
local sketchJob
local ptsX, ptsY, ptsZ = {}, {}, {}
local hubs
local left = {}
local lastLeft
local count = 0
local idx = 1
local fstate = {}
local wanted = false
local askedAt = -huge
local failed = false
local failAt, failX, failY = 0, 0, 0
local shape
local geomVersion = 0
local pumpLegs
local pumpShapes
local release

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

function Walk.Clear()
	local had, c, x, y = gc ~= nil, gc, gx, gy
	cancel()
	gc, gx, gy, gzFor, gz, count, idx, wanted, failed, hubs, shape = nil, nil, nil, nil, nil, 0, 1, false, false, nil, nil
	Nav.follow.Reset(fstate)
	if had then
		restore(c, x, y)
		changed()
	end
end

local function profileOf()
	local C = ns.Compat
	return C and C.GetPlayerFaction and C.GetPlayerFaction() or nil
end

local pullX, pullY, pullZ = {}, {}, {}
local function straighten(n)
	local P = Nav.Path
	if n < 3 or not (P and P.Sight and gc) or ns.Get("nav.routeStyle") == "roads" then return n end
	local profile = profileOf()
	local function clear(a, j)
		local ok, yes = pcall(P.Sight, gc, ptsX[a], ptsY[a], ptsZ[a], ptsX[j], ptsY[j], ptsZ[j] or nil, profile)
		return ok and yes == true
	end
	pullX[1], pullY[1], pullZ[1] = ptsX[1], ptsY[1], ptsZ[1]
	local m, a = 1, 1
	while a < n do
		local b = a + 1
		if ptsZ[a] and b < n then
			if clear(a, n) then
				b = n
			else
				local lim = a + PULL
				if lim >= n then lim = n - 1 end
				for j = lim, a + 2, -1 do
					if clear(a, j) then b = j break end
				end
			end
		end
		m = m + 1
		pullX[m], pullY[m], pullZ[m] = ptsX[b], ptsY[b], ptsZ[b]
		a = b
	end
	if m == n then return n end
	for i = 1, m do ptsX[i], ptsY[i], ptsZ[i] = pullX[i], pullY[i], pullZ[i] end
	for i = m + 1, n do ptsX[i], ptsY[i], ptsZ[i] = nil, nil, nil end
	return m
end

local function took(points)
	local n = 0
	for i = 1, #points do
		local p = points[i]
		if type(p) == "table" and p.x and p.y then
			n = n + 1
			ptsX[n], ptsY[n], ptsZ[n] = p.x, p.y, type(p.z) == "number" and p.z or false
		end
	end
	for i = n + 1, count do ptsX[i], ptsY[i], ptsZ[i] = nil, nil, nil end
	n = straighten(n)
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
	K.gen = K.gen + 1
	Nav.follow.Reset(fstate)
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
local aimAt
local flatAt
local floorAsk = false
local REASK = 5

local function carried(pc, px, py)
	local C, X = ns.Compat, ns.Transit
	if C and C.IsOnTaxi and C.IsOnTaxi() then return true end
	if X and X.Riding and X.Riding() then return true end
	return X and X.LiftNear and X.LiftNear(pc, px, py, LIFT) ~= nil or false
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

local function follow(n)
	local best, gap = nil, huge
	for i = 1, n do
		local z = surf[i]
		if z <= floorZ + RISE and abs(z - floorZ) < gap then best, gap = z, abs(z - floorZ) end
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
				name = P.AreaName and P.AreaName(pc, id) or false
				areaNames[id] = name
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

local function track(P, pc, px, py)
	local now = GetTime()
	aimAt = now
	if pc == fC and now - fAt < EVERY then return end
	local dx, dy = px - fX, py - fY
	local d2 = dx * dx + dy * dy
	local T = Nav.travel
	local ghost = T and T.IsGhost and T.IsGhost() or false
	local held = carried(pc, px, py)
	if held or pc ~= fC or ghost ~= fGhost or d2 > JUMP * JUMP or (d2 >= MOVE * MOVE and now - fAt > FRESH) then
		floorZ = nil
		dropCandidates()
	elseif d2 < MOVE * MOVE then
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
	if not ok then
		floorZ = nil
		dropCandidates()
	elseif floorZ == nil then
		local z, several = named(P, pc, n)
		if several then restrict(n) end
		if z ~= nil then
			floorZ = z
			dropCandidates()
		elseif candN > 0 then
			floorZ = candidates(n)
		else
			floorZ = seed(n)
			if floorZ == nil then candidates(n) end
		end
		if floorZ ~= nil and flatAt and now - flatAt <= REASK then flatAt, floorAsk = nil, true end
		if floorZ == nil and flatAt and candIndoor and count > 1 and type(ptsZ[2]) == "number" then
			local on = false
			for j = 1, candN do
				if abs(cand[j] - ptsZ[2]) <= ZTOL then on = true end
			end
			if not on then flatAt, floorAsk = nil, true end
		end
	else
		local z = named(P, pc, n)
		if z ~= nil and abs(z - floorZ) > ZTOL then floorZ = z else floorZ = follow(n) end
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
	if z ~= nil then return z, false end
	z = trackedZ(pc, px, py)
	return z, z ~= nil
end

local sightC, sightZ
local sightAimC, sightAimX, sightAimY
local function sight(x1, y1, x2, y2, z2)
	local P = Nav.Path
	local ok, clear = pcall(P.Sight, sightC, x1, y1, sightZ, x2, y2, z2 or nil, profileOf())
	return ok and clear == true
end

local dC, dX, dY, dAt, dGx, dGy, dOk = nil, 0, 0, -huge, nil, nil, false
local function direct(P, pc, px, py)
	if not (P.Sight and sightZ ~= nil and sightC == pc) or ns.Get("nav.routeStyle") == "roads" then
		dC = nil
		return false
	end
	local now = GetTime()
	local mx, my = px - dX, py - dY
	if dC == pc and dGx == gx and dGy == gy and now - dAt < DIRECT_EVERY and mx * mx + my * my < DIRECT_MOVE * DIRECT_MOVE then return dOk end
	dC, dX, dY, dAt, dGx, dGy = pc, px, py, now, gx, gy
	dOk = sight(px, py, gx, gy, gz)
	return dOk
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

local function offFloor(points, z)
	for i = #points - 1, 2, -1 do
		local pz = type(points[i]) == "table" and points[i].z
		if type(pz) == "number" then return abs(pz - z) > Z_OFF end
	end
	return false
end

local function ask(P, pc, px, py, flat)
	wanted = true
	if inCombat() then return end
	wanted = false
	askedAt, failed = GetTime(), false
	K.askX, K.askY, K.offSince = px, py, nil
	K.gen = K.gen + 1
	cancel()
	if P.Available and not P.Available(pc) then
		failed, failAt, failX, failY = true, askedAt, px, py
		return
	end
	local mine = {}
	token = mine
	local ghost = Nav.travel and Nav.travel.IsGhost and Nav.travel.IsGhost() or false
	local z = gz
	local sz, tracked = startZ(pc, px, py)
	if flat and tracked then sz, tracked = nil, false end
	local floors = sz == nil and not flat and startFloors(pc, px, py) or nil
	if floors then tracked = true end
	floorAsk = false
	if sz == nil and not flat then flatAt = GetTime() else flatAt = nil end
	local o = opts(ghost, pc, px, py, gx, gy)
	local ok, handle = pcall(P.Find, pc, { x = px, y = py, z = sz, floors = floors }, { x = gx, y = gy, z = z }, function(points, reason, answer)
		if token ~= mine then return end
		token, job = nil, nil
		dropSketch()
		local got = type(points) == "table" and #points > 0
		if tracked and not got then
			ask(P, pc, px, py, true)
			return
		end
		if z and (not got or offFloor(points, z)) then
			gz = nil
			ask(P, pc, px, py, flat)
			return
		end
		if got then
			failed = false
			took(points)
			local h = type(answer) == "table" and answer.hubs
			hubs = type(h) == "table" and #h > 0 and h or nil
			if Walk.Split then Walk.Split() end
		else
			failed, failAt, failX, failY = true, GetTime(), px, py
			count, hubs, shape = 0, nil, nil
			restore(gc, gx, gy)
			local T = Nav.travel
			if reason == "unreachable" and T and T.WalkUnreachable then T.WalkUnreachable(gc, gx, gy) end
		end
		changed()
		pumpLegs()
	end, o)
	if not ok then
		token = nil
		if tracked then return ask(P, pc, px, py, true) end
		if z then
			gz = nil
			return ask(P, pc, px, py, flat)
		end
		failed, failAt, failX, failY = true, askedAt, px, py
		return
	end
	if token == mine then job = handle end
	if count == 0 and not shape and P.FindCoarse then
		local okShape, h = pcall(P.FindCoarse, pc, { x = px, y = py, z = sz }, { x = gx, y = gy, z = z }, function(points)
			if token ~= mine then return end
			sketchJob = nil
			if type(points) ~= "table" or count > 0 then return end
			local xs, ys, n = line(points)
			if n < 2 then return end
			shape = { xs = xs, ys = ys, n = n }
			changed()
		end, o)
		if okShape and token == mine then sketchJob = h end
	end
end

local BAKED_END = 3
local function takeBaked(pc, px, py)
	local E = ns.Engine
	local step = E and E.GetStepIndex and E.GetStepIndex()
	local leg = step and Nav.BakedLeg and Nav.BakedLeg(step)
	if not (leg and leg.c == pc and leg.n >= 2) then return false end
	local n, xs, ys, zs = leg.n, leg.xs, leg.ys, leg.zs
	local ex, ey, reach = xs[n] - gx, ys[n] - gy, leg.left[n] + BAKED_END
	if ex * ex + ey * ey > reach * reach then return false end
	local best, bk, bt = huge, 1, 0
	for k = 1, n - 1 do
		local ax, ay = xs[k], ys[k]
		local dx, dy = xs[k + 1] - ax, ys[k + 1] - ay
		local len2 = dx * dx + dy * dy
		local t = len2 > 0 and ((px - ax) * dx + (py - ay) * dy) / len2 or 0
		if t < 0 then t = 0 elseif t > 1 then t = 1 end
		local qx, qy = ax + dx * t - px, ay + dy * t - py
		local d = qx * qx + qy * qy
		if d < best then best, bk, bt = d, k, t end
	end
	if best > STRAY * STRAY then return false end
	local za, zb = zs[bk], zs[bk + 1]
	ptsX[1], ptsY[1], ptsZ[1] = xs[bk] + (xs[bk + 1] - xs[bk]) * bt, ys[bk] + (ys[bk + 1] - ys[bk]) * bt, za + (zb - za) * bt
	local m = 1
	for k = bk + 1, n do
		m = m + 1
		ptsX[m], ptsY[m], ptsZ[m] = xs[k], ys[k], zs[k]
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
	K.gen = K.gen + 1
	Nav.follow.Reset(fstate)
	if Walk.Split then Walk.Split() end
	changed()
	pumpLegs()
	return true
end

function Walk.Aim(pc, px, py, goalC, goalX, goalY, handmade, goalZ, stop)
	local P = engine()
	if P and P.SurfacesAt and pc then track(P, pc, px, py) end
	if handmade or not P or pc ~= goalC then
		if gc then Walk.Clear() end
		return nil
	end
	local tz = (type(goalZ) == "number" and goalZ) or targetZ(goalC, goalX, goalY) or false
	if gc ~= goalC or gx == nil or tz ~= gzFor or (goalX - gx) * (goalX - gx) + (goalY - gy) * (goalY - gy) > GOAL_MOVED * GOAL_MOVED then
		local had = count > 0 or shape ~= nil
		cancel()
		gc, gx, gy, count, idx, failed, hubs, shape = goalC, goalX, goalY, 0, 1, false, nil, nil
		K.gen, K.offSince = K.gen + 1, nil
		Nav.follow.Reset(fstate)
		gzFor, gz = tz, tz or nil
		askedAt = -huge
		if had then changed() end
		if not takeBaked(pc, px, py) then ask(P, pc, px, py) end
	elseif floorAsk then
		floorAsk = false
		ask(P, pc, px, py)
	elseif failed then
		local dx, dy = px - failX, py - failY
		if GetTime() - failAt >= FAIL_RETRY and dx * dx + dy * dy > FAIL_MOVED * FAIL_MOVED then ask(P, pc, px, py) end
	elseif wanted then
		ask(P, pc, px, py)
	end
	if count == 0 then return nil end

	local now = GetTime()
	local A = K.cache
	if A and A.gen == K.gen and A.c == pc and A.stop == stop and now - A.at < K.AIM_EVERY then
		local mx, my = px - A.x, py - A.y
		if mx * mx + my * my < K.AIM_MOVED * K.AIM_MOVED then return A.r1, A.r2, A.r3, A.r4 end
	end
	local r1, r2, r3, r4 = K.aimNow(P, pc, px, py, stop)
	A = A or {}
	A.gen, A.c, A.stop, A.at, A.x, A.y = K.gen, pc, stop, now, px, py
	A.r1, A.r2, A.r3, A.r4 = r1, r2, r3, r4
	K.cache = A
	return r1, r2, r3, r4
end

function K.aimNow(P, pc, px, py, stop)
	local outdoors = not (IsIndoors and IsIndoors())
	local join = outdoors and JOIN or nil
	local look
	if outdoors and P.Sight then
		sightZ = startZ(pc, px, py)
		if sightZ ~= nil then sightC, look = pc, sight end
	end
	local ax, ay = Nav.follow.Step(ptsX, ptsY, ptsZ, left, count, fstate, px, py, stop, join, look)
	idx = fstate.idx
	if not ax then
		lastLeft = nil
		return nil
	end
	if not stop and look and direct(P, pc, px, py) then
		local gx2, gy2 = gx - px, gy - py
		lastLeft = sqrt(gx2 * gx2 + gy2 * gy2)
		fstate.sighted = true
		sightAimC, sightAimX, sightAimY = pc, gx, gy
		return pc, gx, gy, lastLeft
	end
	local ix, iy = ptsX[idx] or ptsX[count], ptsY[idx] or ptsY[count]
	local dx, dy = ix - px, iy - py
	lastLeft = sqrt(dx * dx + dy * dy) + left[idx <= count and idx or count]
	local every = lastLeft > ASK_FAR and ASK_FAR_EVERY or ASK_EVERY
	if fstate.sighted then sightAimC, sightAimX, sightAimY = pc, ax, ay end
	local now = GetTime()
	if fstate.off > K.OFF_LINE and not fstate.sighted then
		K.offSince = K.offSince or now
		local mx, my = px - (K.askX or huge), py - (K.askY or huge)
		if now - K.offSince >= K.OFF_HOLD and token == nil and not wanted and now - askedAt >= every
			and mx * mx + my * my >= K.OFF_MOVED * K.OFF_MOVED then
			ask(P, pc, px, py)
		end
	else
		K.offSince = nil
	end
	return pc, ax, ay, lastLeft
end

local function isGoal(c, x, y)
	return count > 0 and gc == c and (x - gx) * (x - gx) + (y - gy) * (y - gy) <= GOAL_MOVED * GOAL_MOVED
end

function Walk.Left(c, x, y)
	if not isGoal(c, x, y) then return nil end
	return lastLeft
end

function Walk.Progress(c, x, y)
	if not isGoal(c, x, y) or fstate.off == nil then return nil end
	return fstate.along, fstate.off
end

function Walk.SightAim()
	if count == 0 or not fstate.sighted then return nil end
	return sightAimC, sightAimX, sightAimY
end

function Walk.Passed(c, x, y, seg)
	return seg ~= nil and isGoal(c, x, y) and idx > seg + 1
end

local MEASURE_YARDS = 3000
local MEASURE_MAX = 16
local MEASURE_KEEP = 4
local START_NEAR = 50
local MEASURE_NEAR = 400

local measures = {}
local measuring
local measureOwed

local function sameTarget(e, c, x, y, water)
	local dx, dy = x - e.x, y - e.y
	return e.c == c and e.water == water and dx * dx + dy * dy <= GOAL_MOVED * GOAL_MOVED
end

local function findMeasure(c, x, y, water)
	for i = #measures, 1, -1 do
		if sameTarget(measures[i], c, x, y, water) then return measures[i] end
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
		if sameTarget(measures[i], e.c, e.x, e.y, e.water) then table.remove(measures, i) end
	end
	measures[#measures + 1] = e
	if #measures > MEASURE_KEEP then table.remove(measures, 1) end
end

local function placeIndex(e, x, y)
	local pts = e.pts
	for i = 1, #pts do
		if i ~= e.si and pts[i].x == x and pts[i].y == y then return i end
	end
	return nil
end

local function measuredCost(e, c, wx, wy, start)
	if c ~= e.c then return nil end
	local costs, yards = e.costs, e.yards
	local i
	if start then i = e.si else i = placeIndex(e, wx, wy) end
	local m = i and costs[i]
	if m == false then
		if not start then return false end
		local dx, dy = wx - e.sx, wy - e.sy
		if dx * dx + dy * dy <= START_NEAR * START_NEAR then return false end
		return nil
	end
	if type(m) ~= "number" then return nil end
	local y = yards and yards[i]
	if type(y) ~= "number" then y = m end
	if not start then return m, y end
	local dx, dy = wx - e.sx, wy - e.sy
	local moved = sqrt(dx * dx + dy * dy)
	if moved <= START_NEAR then return m, y end
	dx, dy = e.x - wx, e.y - wy
	local least = sqrt(dx * dx + dy * dy)
	if least < MEASURE_NEAR then return nil end
	local rate = y > 0 and m / y or 1
	y = y - moved
	if y < least then y = least end
	return y * rate, y
end

function Walk.Measured(c, x, y, water)
	if not engine() then return nil end
	local e = findMeasure(c, x, y, water or false)
	return e and e.lookup
end

local function measured(mine, found)
	measuring = nil
	if found then
		mine.lookup = function(wc, wx, wy, start) return measuredCost(mine, wc, wx, wy, start) end
	end
	storeMeasure(mine)
	local T = Nav.travel
	local tc, tx, ty = Nav.GetTargetWorld()
	if found and tc and T and T.Remeasured and sameTarget(mine, tc, tx, ty, mine.water) then T.Remeasured() end
	pumpLegs()
end

local function batch(P, mine, z)
	local pts, water = mine.pts, mine.water
	mine.z, mine.o = z, mine.o or opts(water, mine.c, nil, nil, mine.x, mine.y, mine.sx, mine.sy)
	local ok, handle = pcall(P.FindMany, mine.c, { x = mine.x, y = mine.y, z = z }, pts, function(costs, _, answer)
		if measuring ~= mine then return end
		mine.job = nil
		costs = type(costs) == "table" and costs or {}
		mine.yards = type(answer) == "table" and type(answer.yards) == "table" and answer.yards or nil
		local found = false
		for i = 1, #pts do
			if type(costs[i]) == "number" then found = true end
		end
		if not found and z then return batch(P, mine, nil) end
		mine.costs = costs
		measured(mine, found)
	end, mine.o, true)
	if not ok then
		if z then return batch(P, mine, nil) end
		measuring = nil
		return
	end
	if measuring == mine then mine.job = handle end
end

local function sameOpts(a, b)
	if not (a and b) or a.waterWalking ~= b.waterWalking or a.profile ~= b.profile or a.style ~= b.style or a.homeHub ~= b.homeHub then return false end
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
	if not (e.lookup and e.costs and e.pts) or e.z ~= targetZ(c, x, y) then return false end
	local other = false
	for i = 1, #e.pts do
		if i ~= e.si and type(e.costs[i]) == "number" then other = true end
	end
	if not other then return false end
	local o = opts(water, c, nil, nil, x, y, p.wx, p.wy)
	if not sameOpts(o, e.o) then return false end
	local z = p.z or (startZ(c, p.wx, p.wy)) or nil
	local pt = { x = p.wx, y = p.wy, z = z, floors = z == nil and startFloors(c, p.wx, p.wy) or nil }
	local pts, costs, yards = {}, {}, e.yards and {} or nil
	for i, q in ipairs(e.pts) do
		pts[i], costs[i] = q, e.costs[i]
		if yards then yards[i] = e.yards[i] end
	end
	local si = e.si or #pts + 1
	pts[si], costs[si] = pt, nil
	if yards then yards[si] = nil end
	local mine = { c = c, x = x, y = y, water = water, pts = pts, si = si, sx = pt.x, sy = pt.y, z = e.z, o = o, costs = costs, yards = yards }
	measuring = mine
	local ok, handle = pcall(P.FindMany, c, { x = x, y = y, z = e.z }, { pt }, function(got, _, answer)
		if measuring ~= mine then return end
		mine.job = nil
		local m = type(got) == "table" and got[1]
		costs[si] = (type(m) == "number" or m == false) and m or false
		local yd = type(answer) == "table" and type(answer.yards) == "table" and answer.yards[1] or nil
		if yards then yards[si] = yd == nil and false or yd end
		local found = false
		for i = 1, #pts do
			if type(costs[i]) == "number" then found = true end
		end
		measured(mine, found)
	end, o, true)
	if not ok then
		measuring = nil
		return false
	end
	if measuring == mine then mine.job = handle end
	return true
end

function Walk.Measure(c, x, y, water, places)
	water = water or false
	if measuring and not sameTarget(measuring, c, x, y, water) then cancelMeasure() end
	local P = engine()
	if not (P and P.FindMany) or type(places) ~= "table" or not canSearch(P, c) then return end
	for _, p in ipairs(places) do
		if p.start then
			local dx, dy = p.wx - x, p.wy - y
			if dx * dx + dy * dy < MEASURE_NEAR * MEASURE_NEAR then
				measureOwed = nil
				return
			end
			break
		end
	end
	if inCombat() then
		measureOwed = { c = c, x = x, y = y, water = water, places = places }
		return
	end
	measureOwed = nil
	if measuring then return end
	local pick, far = {}, {}
	local reach = MEASURE_YARDS * MEASURE_YARDS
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
	for _, p in ipairs(pick) do
		if not p.start then others = true end
	end
	if not others then return end
	local e = findMeasure(c, x, y, water)
	if e then
		local start, other = nil, false
		for _, p in ipairs(pick) do
			if p.start then
				local dx, dy = p.wx - (e.sx or p.wx), p.wy - (e.sy or p.wy)
				if not e.si or dx * dx + dy * dy > START_NEAR * START_NEAR then start = p end
			elseif not placeIndex(e, p.wx, p.wy) then
				other = true
				break
			end
		end
		if not (start or other) then return end
		if start and not other and remeasureStart(P, e, c, x, y, water, start) then return end
	end
	local pts, si = {}, nil
	for _, p in ipairs(pick) do
		local z = p.z or (p.start and (startZ(c, p.wx, p.wy))) or nil
		pts[#pts + 1] = { x = p.wx, y = p.wy, z = z, floors = p.start and z == nil and startFloors(c, p.wx, p.wy) or nil }
		if p.start then si = #pts end
	end
	if e then
		for i, p in ipairs(e.pts) do
			if i ~= e.si then
				local seen = false
				for k = 1, #pts do
					if k ~= si and pts[k].x == p.x and pts[k].y == p.y then seen = true end
				end
				if not seen then pts[#pts + 1] = p end
			end
		end
	end
	local mine = { c = c, x = x, y = y, water = water, pts = pts, si = si, sx = si and pts[si].x, sy = si and pts[si].y }
	measuring = mine
	batch(P, mine, targetZ(c, x, y))
end

local LEG_KEEP = 32
local CROSS_DETOUR = 2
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
	return from.c .. ":" .. from.wx .. ":" .. from.wy .. ":" .. to.wx .. ":" .. to.wy .. (ghost and ":w" or "")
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
	if #legOrder > LEG_KEEP then legPaths[table.remove(legOrder, 1)] = nil end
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
	return i == #legs and Walk.FollowsGoto(Nav.GetTarget())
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

local function searchLeg(P, mine, key, from, to, z, ghost, flat)
	local T = Nav.travel
	local fz = not flat and from.z or nil
	if flat then z = nil end
	local ok, handle = pcall(P.Find, from.c, { x = from.wx, y = from.wy, z = fz }, { x = to.wx, y = to.wy, z = z }, function(points, _, answer)
		if legToken ~= mine then return end
		legJob = nil
		local got = type(points) == "table" and #points > 0
		if (z or fz) and (not got or (z and offFloor(points, z))) then return searchLeg(P, mine, key, from, to, nil, ghost, true) end
		legToken, legKey = nil, nil
		local e = false
		if got then
			local xs, ys, n, yards = line(points)
			if n > 1 then
				local a = type(answer) == "table" and answer or nil
				local h = a and a.hubs
				if a and type(a.yards) == "number" then yards = a.yards end
				e = { xs = xs, ys = ys, n = n, yards = yards, hubs = type(h) == "table" and #h > 0 and h or nil }
			end
		end
		keepLeg(key, e)
		if not (e and T and T.PricePaths and T.PricePaths()) then changed() end
		pumpLegs()
	end, opts(ghost, from.c, from.wx, from.wy, to.wx, to.wy))
	if not ok then
		if z or fz then return searchLeg(P, mine, key, from, to, nil, ghost, true) end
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
	searchLeg(P, mine, nextKey, nextLeg.from, to, (nextAt == #legs and targetZ(to.c, to.wx, to.wy)) or to.z, ghost)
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
		if was == nil or was.cluster then
			local e = { coarse = true, n = 0, cluster = not whole and reason == "cluster" or nil }
			if type(points) == "table" then
				e.xs, e.ys, e.n, e.yards = line(points)
				local a = type(answer) == "table" and answer or nil
				if not points.coarse and e.n > 1 and not (z and offFloor(points, z)) then
					local h = a and a.hubs
					e.coarse, e.hubs = nil, type(h) == "table" and #h > 0 and h or nil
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

local SNAP = 15
local MIN_STEP = 20
local LOOK = 25
local STOP_DZ = 30
local RIDE_DZ = 20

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
	return sqrt(bestD), a, ptsX[a] + dx * bestT, ptsY[a] + dy * bestT, left[1] - left[a] + sqrt(dx * dx + dy * dy) * bestT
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

local function rides(a)
	local before, after = ptsZ[a > 1 and a - 1 or 1], ptsZ[a + 2 <= count and a + 2 or count]
	return type(before) == "number" and type(after) == "number" and abs(after - before) >= RIDE_DZ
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
		local d, a, sx, sy, along = project(e.wx, e.wy)
		along = along - here
		local ridden = kind == "lift" and rides(a)
		if d > r or along < (ridden and -r or MIN_STEP) or (not ridden and along > total - MIN_STEP) then return end
		local ez, za, zb = tonumber(e.z), ptsZ[a], ptsZ[a + 1]
		if not ridden and ez and za and zb and abs(za - ez) > STOP_DZ and abs(zb - ez) > STOP_DZ then return end
		found[#found + 1] = { kind = kind, entry = e, wx = sx, wy = sy, r = r < 5 and 5 or r > 20 and 20 or r, along = along, seg = a, ridden = ridden }
	end
	local packed = type(_G.NolvusNavChokepoints) == "table" and _G.NolvusNavChokepoints[gc]
	if type(packed) == "table" then
		for _, e in ipairs(packed) do
			if type(e) == "table" and e.wx and e.wy and e.kind then consider(e, e.kind) end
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
		if not used[e] and (f.along - lastAlong >= MIN_STEP or f.ridden) then
			local s = { kind = f.kind, name = areaName(e.area, e.name), zone = areaName(e.zoneArea, e.zone), wx = f.wx, wy = f.wy, r = f.r, along = f.along, seg = f.seg }
			if f.kind == "lift" then
				local other = packed and e.pair and packed[e.pair]
				local up = climbs(f.seg)
				local side = up ~= nil and (up and "bottom" or "top") or e.liftEnd
				if other and side and e.liftEnd and other.liftEnd == side and e.liftEnd ~= side then
					e, other = other, e
					s.name, s.zone = areaName(e.area, e.name), areaName(e.zoneArea, e.zone)
				end
				if other then
					used[other] = true
					s.endX, s.endY = other.wx, other.wy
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
	local stops, total = Walk.Stops(pc, px, py)
	if stops then T.SplitWalk(gc, gx, gy, stops, total, hubs) end
end

---------------------------------------------------------------------------
-- Hand-made guide waypoints
---------------------------------------------------------------------------

local gotoTarget, gotoStep, gotoGoal
local WAY_IN_YD = 500

local function worldOf(t)
	local C = ns.Compat
	if not (C and C.MapToWorld and t.map and t.x and t.y) then return nil end
	return C.MapToWorld(t.map, t.x, t.y, t.f)
end

function Walk.FollowsGoto(target)
	if target ~= gotoTarget then
		gotoTarget, gotoStep, gotoGoal = target, nil, nil
		if type(target) ~= "table" or not (target.stepIndex and target.goalIndex) then return false end
		local E = ns.Engine
		local guide = E and E.GetGuide and E.GetGuide()
		local steps = type(guide) == "table" and guide.steps
		if type(steps) ~= "table" then return false end
		local s, g = target.stepIndex, target.goalIndex - 1
		while s >= 1 and not gotoStep do
			local goals = steps[s] and steps[s].goals
			if type(goals) == "table" then
				if g == nil then g = #goals end
				for k = g, 1, -1 do
					local goal = goals[k]
					if type(goal) == "table" and goal.map ~= nil and goal.x ~= nil then
						if goal.t == "goto" then
							local ac, ax, ay = worldOf(goal)
							local bc, bx, by = worldOf(target)
							if ac and ac == bc and (ax - bx) ^ 2 + (ay - by) ^ 2 <= WAY_IN_YD * WAY_IN_YD then gotoStep, gotoGoal = s, k end
						end
						s = 0
						break
					end
				end
			end
			s, g = s - 1, nil
		end
	end
	if not gotoStep then return false end
	local E = ns.Engine
	return E and E.GoalDone and E.GoalDone(gotoStep, gotoGoal) == true or false
end

---------------------------------------------------------------------------
-- Route geometry for the map lines
---------------------------------------------------------------------------

local KIND = { fly = "flight" }
local geom, geomBuilt, geomRoute = nil, -1, -1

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
		if lp.yards > CROSS_DETOUR * sqrt(dx * dx + dy * dy) then return nil end
	end
	return lp
end

local function build()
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
			local pts = {}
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
				elseif not walkPoints(pts, to.c, to.wx, to.wy) and not (i == ci and shapePoints(pts, to.c, to.wx, to.wy)) then
					if i == ci and pc == from.c then pt(pts, pc, px, py) else pt(pts, from.c, from.wx, from.wy) end
					pt(pts, to.c, to.wx, to.wy)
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
			out[#out + 1] = { kind = KIND[leg.kind] or leg.kind, pts = pts, current = i == ci, choke = leg.choke }
		end
	else
		local tc, tx, ty = Nav.GetTargetWorld()
		if tc then
			local pts = {}
			if not walkPoints(pts, tc, tx, ty) and not shapePoints(pts, tc, tx, ty) and pc == tc then
				pt(pts, pc, px, py)
				pt(pts, tc, tx, ty)
			end
			if #pts > 0 then out[1] = { kind = "walk", pts = pts, current = true } end
		end
	end
	return { legs = out }
end

function Nav.GetRouteGeometry()
	if not Nav.GetTarget() or Nav.HandedOff() then return nil end
	local T = Nav.travel
	local route = T and T.version or 0
	if not geom or geomBuilt ~= geomVersion or geomRoute ~= route then
		geom, geomBuilt, geomRoute = build(), geomVersion, route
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
ns.On("ROUTE_ADVANCED", function()
	changed()
	pumpShapes()
	pumpLegs()
end)

---------------------------------------------------------------------------
-- Module
---------------------------------------------------------------------------

function Walk:OnTarget(target)
	if not target then
		Walk.Clear()
		release()
		cancelMeasure()
		cancelLeg()
		cancelShape()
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
	local o = measureOwed
	if o and not inCombat() then
		measureOwed = nil
		local tc, tx, ty = Nav.GetTargetWorld()
		if tc and sameTarget(o, tc, tx, ty, o.water) then Walk.Measure(o.c, o.x, o.y, o.water, o.places) end
	end
	if shapesOwed and not shapeToken then pumpShapes() end
	if legsWanted then pumpLegs() end
end

ns.OnLogin(function()
	if ns.Get("nav.navRouting") then load() end
end)

Nav.RegisterModule(Walk)
