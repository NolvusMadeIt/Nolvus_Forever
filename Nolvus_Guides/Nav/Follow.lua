local ADDON, ns = ...
local Nav = ns.Nav

local sqrt, abs, huge = math.sqrt, math.abs, math.huge

local Follow = {}
Nav.follow = Follow

local REACH = 5
local WINDOW = 60
local HYST = 4
local RADIUS = 35
local AHEAD = 45
local PAD = 20
local CORNER_PAD = 10
local TURN = math.cos(math.rad(60))
local BODY = 15
local LEAD = 10
local FLOOR_STEP = 6
local SHORT = 8
local BISECT = 6
local OPEN = 100
local SIGHT_AHEAD = 300
local SIGHT_GAP = 8
local SIGHT_MOVE = 3
local SIGHT_HOLD = 12
-- Off the line (more than BODY yards): steer for a point AHEAD yards further along the line,
-- moved BODY yards toward you, and look further ahead the further off you are (up to PURSUE_MAX).
-- The arrow then turns smoothly back toward the line ahead, never sideways or back.
local PURSUE_GROW = 0.5
local PURSUE_MAX = 120

Follow.RADIUS, Follow.AHEAD, Follow.PAD, Follow.REACH, Follow.OPEN = RADIUS, AHEAD, PAD, REACH, OPEN

function Follow.Reset(S)
	S.idx, S.along, S.left, S.off, S.sighted = 2, 0, nil, nil, false
	S.sightAt, S.sightX, S.sightY, S.heldX, S.heldY = nil, nil, nil, nil, nil
end

local function floorChange(zs, i)
	if i <= 1 then return false end
	local za, zb = zs[i - 1], zs[i]
	return za and zb and abs(zb - za) > FLOOR_STEP or false
end

local function blocked(xs, ys, zs, i, stop, px, py)
	if not ((stop and i > stop) or floorChange(zs, i)) then return false end
	local dx, dy = xs[i] - px, ys[i] - py
	return dx * dx + dy * dy > REACH * REACH
end

local function inCorridor(xs, ys, a, b, sx, sy, qx, qy, pad)
	local lx, ly = qx - sx, qy - sy
	local len = sqrt(lx * lx + ly * ly)
	if len == 0 then return true end
	for m = a, b do
		local mx, my = xs[m] - sx, ys[m] - sy
		local along, across = (mx * lx + my * ly) / len, (mx * ly - my * lx) / len
		if along < -pad or along > len + pad or abs(across) > pad then return false end
	end
	return true
end

local function pointAlong(xs, ys, left, a, n, at)
	local start = left[1]
	for j = a, n - 1 do
		local a1 = start - left[j + 1]
		if a1 >= at then
			local a0 = start - left[j]
			local t = a1 > a0 and (at - a0) / (a1 - a0) or 1
			return xs[j] + (xs[j + 1] - xs[j]) * t, ys[j] + (ys[j + 1] - ys[j]) * t
		end
	end
	return xs[n], ys[n]
end

local function inSight(xs, ys, zs, left, idx, along, limit, zRef, px, py, sight)
	local start = left[1]
	local cap = along + SIGHT_AHEAD
	local last, capped = idx - 1, false
	for j = idx, limit do
		local zj = zs[j]
		if zRef and zj and abs(zj - zRef) > FLOOR_STEP then break end
		if start - left[j] > cap then capped = true break end
		last = j
	end
	local tried
	if capped then
		local a, b = last, last + 1
		local a0, len = start - left[a], left[a] - left[b]
		local t = len > 0 and (cap - a0) / len or 0
		local za, zb = zs[a], zs[b]
		if sight(px, py, xs[a] + (xs[b] - xs[a]) * t, ys[a] + (ys[b] - ys[a]) * t, za and zb and za + (zb - za) * t or false) then
			return cap
		end
		tried = cap
	end
	for j = last, idx, -1 do
		local aj = start - left[j]
		local gap = tried and (tried - along) / 3 or 0
		if gap < SIGHT_GAP then gap = SIGHT_GAP end
		if aj > along and (not tried or j == idx or tried - aj >= gap) then
			if sight(px, py, xs[j], ys[j], zs[j]) then return aj end
			tried = aj
		end
	end
	return false
end

-- The furthest point the aim may lead to: the stop, the end, or where the line changes floor.
local function reachable(xs, ys, zs, left, idx, limit, zRef)
	local start = left[1]
	for j = idx, limit do
		local zj = zs[j]
		if zRef and zj and abs(zj - zRef) > FLOOR_STEP then return start - left[j - 1] end
	end
	return start - left[limit]
end

local function pursue(xs, ys, zs, left, a, n, S, px, py, p0x, p0y, limit, zRef, cap)
	local off = S.off
	local ahead = AHEAD + (off - BODY) * PURSUE_GROW
	if ahead > PURSUE_MAX then ahead = PURSUE_MAX end
	local at = S.along + ahead
	local most = reachable(xs, ys, zs, left, a + 1, limit, zRef)
	if cap and cap < most then most = cap end
	if at > most then at = most end
	if at < S.along then at = S.along end
	local tx, ty = pointAlong(xs, ys, left, a, n, at)
	local k = off > 0 and BODY / off or 0
	local rem = at - S.along
	if rem < AHEAD then k = k * rem / AHEAD end
	return tx + (px - p0x) * k, ty + (py - p0y) * k
end

function Follow.Step(xs, ys, zs, left, n, S, px, py, stop, join, sight)
	S.sighted = false
	if n == 0 then return nil end
	if n == 1 then
		local dx, dy = xs[1] - px, ys[1] - py
		local d = sqrt(dx * dx + dy * dy)
		S.along, S.left, S.off = 0, left[1], d
		if d <= REACH then S.idx = 2 return nil end
		S.idx = 1
		return xs[1], ys[1]
	end
	local idx = S.idx
	if idx < 2 then idx = 2 end
	if idx > n then return nil end

	local start = left[1]
	local limitAlong = (S.along or 0) + WINDOW
	local best, bestD, bestT = idx - 1, nil, 0
	for a = idx - 1, n - 1 do
		if a > idx - 1 then
			if start - left[a] > limitAlong then break end
			if blocked(xs, ys, zs, a, stop, px, py) then break end
		end
		local ax, ay = xs[a], ys[a]
		local dx, dy = xs[a + 1] - ax, ys[a + 1] - ay
		local len2 = dx * dx + dy * dy
		local t = 0
		if len2 > 0 then
			t = ((px - ax) * dx + (py - ay) * dy) / len2
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
		end
		local ex, ey = ax + dx * t - px, ay + dy * t - py
		local d = sqrt(ex * ex + ey * ey)
		local need = a == best + 1 and 0 or HYST
		if bestD == nil or d + need < bestD then
			best, bestD, bestT = a, d, t
		end
	end
	local a = best
	idx = a + 1
	local ax, ay = xs[a], ys[a]
	local segLen = left[a] - left[a + 1]
	local p0x, p0y = ax + (xs[a + 1] - ax) * bestT, ay + (ys[a + 1] - ay) * bestT
	S.idx = idx
	S.along = (start - left[a]) + bestT * segLen
	S.left = left[a] - bestT * segLen
	S.off = bestD

	if idx == n then
		local dx, dy = xs[n] - px, ys[n] - py
		if dx * dx + dy * dy <= REACH * REACH then
			S.idx = n + 1
			return nil
		end
	end

	local limit = n
	if stop and stop < limit then limit = stop end
	local zRef = zs[idx]
	local sat
	if sight and bestD <= OPEN then
		local at = S.sightAt
		local mx, my = px - (S.sightX or huge), py - (S.sightY or huge)
		if mx * mx + my * my >= SIGHT_MOVE * SIGHT_MOVE or (at and at <= S.along) then
			local found = inSight(xs, ys, zs, left, idx, S.along, limit, zRef, px, py, sight)
			S.sightX, S.sightY = px, py
			local hx, hy = px - (S.heldX or huge), py - (S.heldY or huge)
			local held = at and at > S.along and hx * hx + hy * hy < SIGHT_HOLD * SIGHT_HOLD
			if found and not (held and found < at) then
				at, S.heldX, S.heldY = found, px, py
			elseif not held then
				at = found
				if found then S.heldX, S.heldY = px, py end
			end
			S.sightAt = at
		end
		if at and at > S.along then sat = at end
	end
	S.sighted = sat ~= nil
	local r2 = RADIUS * RADIUS
	local sx, sy, done = p0x, p0y, 0
	local qx, qy, qAlong
	local open = false
	local from = idx
	local joined = false
	for j = idx, limit do
		local zj = zs[j]
		if zRef and zj and abs(zj - zRef) > FLOOR_STEP then break end
		local ex, ey = xs[j], ys[j]
		if j > 1 and j < limit and left[j - 1] - left[j] <= SHORT and left[j] - left[j + 1] <= SHORT then
			ex = (xs[j - 1] + 2 * ex + xs[j + 1]) * 0.25
			ey = (ys[j - 1] + 2 * ey + ys[j + 1]) * 0.25
		end
		local dx, dy = ex - sx, ey - sy
		local L = sqrt(dx * dx + dy * dy)
		if L > 0 then
			local fx, fy = sx - px, sy - py
			local A = L * L
			local B = 2 * (fx * dx + fy * dy)
			local C = fx * fx + fy * fy - r2
			local disc = B * B - 4 * A * C
			if C > 0 or disc < 0 then break end
			local u = (-B + sqrt(disc)) / (2 * A)
			if u > 1 then u = 1 end
			local budget = (AHEAD - done) / L
			if budget < u then u = budget end
			if u <= 0 then break end
			local cx, cy = sx + dx * u, sy + dy * u
			local corner = j > idx and not inCorridor(xs, ys, from, j - 1, p0x, p0y, cx, cy, PAD)
			if not corner and j > idx and L >= SHORT then
				local ax2, ay2 = cx - p0x, cy - p0y
				local la = sqrt(ax2 * ax2 + ay2 * ay2)
				corner = la > 0 and (ax2 * dx + ay2 * dy) / (la * L) < TURN
			end
			if corner and join and not joined and j - 1 >= idx and start - left[j - 1] <= join then
				corner, joined, from = false, true, j
			end
			if corner then
				local lo, hi = 0, u
				for _ = 1, BISECT do
					local mid = (lo + hi) * 0.5
					if inCorridor(xs, ys, from, j - 1, p0x, p0y, sx + dx * mid, sy + dy * mid, CORNER_PAD) then lo = mid else hi = mid end
				end
				if lo > 0 then qx, qy, qAlong = sx + dx * lo, sy + dy * lo, done + L * lo end
				break
			end
			qx, qy, qAlong = cx, cy, done + L * u
			if u < 1 then open = true break end
			done = done + L
		end
		sx, sy = ex, ey
	end
	if sat and (bestD > BODY or not qx or sat > S.along + qAlong) then return pointAlong(xs, ys, left, a, n, sat) end
	if bestD > BODY then
		return pursue(xs, ys, zs, left, a, n, S, px, py, p0x, p0y, limit, zRef, qx and not open and S.along + qAlong or nil)
	end
	if qx then
		local off = S.off
		if open and not joined and off > 0 and off <= BODY then return qx + (px - p0x), qy + (py - p0y) end
		return qx, qy
	end

	local bx, by = xs[idx], ys[idx]
	local dx, dy = bx - p0x, by - p0y
	local L = sqrt(dx * dx + dy * dy)
	if L > LEAD then return p0x + dx * LEAD / L, p0y + dy * LEAD / L end
	return bx, by
end
