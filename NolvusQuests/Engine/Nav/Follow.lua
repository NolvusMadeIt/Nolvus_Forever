





















































































































































































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav

local sqrt, abs, huge, floor = math.sqrt, math.abs, math.huge, math.floor

local Follow = {}
Nav.follow = Follow

local REACH = 5
local WINDOW = 60
local HYST = 4
local ON = 1
local RADIUS = 35
local AHEAD = 45
local PAD = 20
local CORNER_PAD = 10
local TURN = math.cos(math.rad(60))
local BODY = 15
local LEAD = 10
local FLOOR_STEP = 6
local FLOOR_GRADE = 1
local CATCH_DZ = 10
local DBL_ACROSS, DBL_ALONG = 15, 80
local SHORT = 8
local BISECT = 6
local OPEN = 100
local SIGHT_AHEAD = 150
local SIGHT_GAP = 8
local SIGHT_MOVE = 2
local REACH_MOVE = 1
local SHUT_LOOKS = 4
local SIGHT_HOLD = 12
local SIGHT_NEAR = BODY - 5
local LOOK_AHEAD = 40
local SMOOTH_SPAN = 150
local SMOOTH_STEP = 0.6
local SMOOTH_READS = 64
local KEEP_MOVE = { [3] = true, [4] = true, [6] = true, [7] = true }

Follow.RADIUS, Follow.AHEAD, Follow.PAD, Follow.REACH, Follow.OPEN = RADIUS, AHEAD, PAD, REACH, OPEN

function Follow.Reset(S)
	S.idx, S.along, S.left, S.off, S.sighted, S.aimAlong = 2, 0, nil, nil, false, nil
	S.sightAt, S.sightX, S.sightY, S.heldX, S.heldY = nil, nil, nil, nil, nil
	S.marked = false
	S.reached = 0
	S.aimSeg = nil
	S.reachPX, S.reachHeld, S.reachShut = nil, nil, 0
end






function Follow.Mark(xs, ys, zs, left, n, S)
	local dbl = S.dbl
	if not dbl then
		dbl = {}
		S.dbl = dbl
	end
	for i = n + 1, #dbl do dbl[i] = nil end
	local start = left[1] or 0
	local r2 = DBL_ACROSS * DBL_ACROSS
	local a = 1
	for i = 1, n do
		local zi, marked = zs[i], false
		local ai = start - left[i]
		while a < n and ai - (start - left[a + 1]) > DBL_ALONG do a = a + 1 end
		if zi then
			local x, y = xs[i], ys[i]
			for j = a, n - 1 do
				local aj = start - left[j]
				if aj - ai > DBL_ALONG then break end
				if j ~= i and j + 1 ~= i then
					local za, zb = zs[j], zs[j + 1]
					if za and zb then
						local bx, by = xs[j], ys[j]
						local dx, dy = xs[j + 1] - bx, ys[j + 1] - by
						local l2 = dx * dx + dy * dy
						local t = l2 > 0 and ((x - bx) * dx + (y - by) * dy) / l2 or 0
						if t < 0 then t = 0 elseif t > 1 then t = 1 end
						local qx, qy = bx + dx * t - x, by + dy * t - y
						local d2 = qx * qx + qy * qy
						if d2 <= r2 then
							local dz = za + (zb - za) * t - zi
							local along = aj + t * (left[j] - left[j + 1]) - ai
							if along < 0 then along = -along end
							if (dz > FLOOR_STEP or dz < -FLOOR_STEP) and along - sqrt(d2) > DBL_ACROSS then
								marked = true
								break
							end
						end
					end
				end
			end
		end
		dbl[i] = marked
	end
	S.marked = true
end

function Follow.Catch(xs, ys, zs, left, n, S, px, py, upto, within, stop, z)
	if n < 2 or not upto or upto <= REACH then return false end
	local start, limitAlong = left[1], upto + WINDOW
	local last = n - 1
	if stop and stop - 1 < last then last = stop - 1 end
	local best, bestD, bestT = nil, within * within, 0
	for a = 1, last do
		if start - left[a] > limitAlong then break end
		local ax, ay = xs[a], ys[a]
		local dx, dy = xs[a + 1] - ax, ys[a + 1] - ay
		local len2 = dx * dx + dy * dy
		local t = 0
		if len2 > 0 then
			t = ((px - ax) * dx + (py - ay) * dy) / len2
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
		end
		local ex, ey = ax + dx * t - px, ay + dy * t - py
		local d = ex * ex + ey * ey
		if d <= bestD then
			local za, zb = zs[a], zs[a + 1]
			if not (z and za and zb and abs(za + (zb - za) * t - z) > CATCH_DZ) then best, bestD, bestT = a, d, t end
		end
	end
	if not best or (best == 1 and bestT == 0) then return false end
	S.idx = best + 1
	S.along = (start - left[best]) + bestT * (left[best] - left[best + 1])
	return true
end




local grade, marks = 0, nil



local function apart(dz, dx, dy, strict)
	if dz < 0 then dz = -dz end
	local g = strict and 0 or grade
	return dz > FLOOR_STEP and dz * dz > g * g * (dx * dx + dy * dy)
end

local function floorChange(xs, ys, zs, i)
	if i <= 1 then return false end
	local za, zb = zs[i - 1], zs[i]
	return za and zb and apart(zb - za, xs[i] - xs[i - 1], ys[i] - ys[i - 1], marks and (marks[i] or marks[i - 1])) or false
end


local function mustStay(xs, ys, zs, n, j, moves, at)
	if j >= n or floorChange(xs, ys, zs, j) or floorChange(xs, ys, zs, j + 1) then return true end
	return moves ~= nil and (KEEP_MOVE[moves[at + j - 2]] or KEEP_MOVE[moves[at + j - 1]]) or false
end


local function followsHeight(xs, ys, zs, i, j)
	local a, b = zs[i], zs[j]
	if not (a and b) then return true end
	local x, y = xs[i], ys[i]
	local dx, dy = xs[j] - x, ys[j] - y
	local d2 = dx * dx + dy * dy
	if d2 == 0 then return false end
	for k = i + 1, j - 1 do
		if zs[k] then
			local t = ((xs[k] - x) * dx + (ys[k] - y) * dy) / d2
			if t < 0 or t > 1 or abs(a + (b - a) * t - zs[k]) > 3 then return false end
		end
	end
	return true
end

function Follow.Smooth(xs, ys, zs, n, sight, hill, moves, at)
	if n < 3 or not sight then return n end


	grade, marks = hill and FLOOR_GRADE or 0, nil
	local span2 = SMOOTH_SPAN * SMOOTH_SPAN
	local out, i, reads = 1, 1, 0
	while i < n do


		local x1, y1, z1 = xs[i], ys[i], zs[i]
		local last = i + 1
		if z1 and reads < SMOOTH_READS then
			for j = i + 1, n do
				local dx, dy = xs[j] - x1, ys[j] - y1
				if dx * dx + dy * dy > span2 then break end
				last = j
				if (xs.boarding and (xs.boarding[j] or xs.boarding[j+1])) or (xs.detail and xs.detail[j]) or mustStay(xs, ys, zs, n, j, moves, at) then break end
			end
		end
		local best, j = i + 1, last
		while j > i + 1 and reads < SMOOTH_READS do
			reads = reads + 1
			if followsHeight(xs, ys, zs, i, j) and sight(x1, y1, xs[j], ys[j], zs[j], z1) then best = j break end
			local nj = i + floor((j - i) * SMOOTH_STEP)
			if nj >= j then nj = j - 1 end
			j = nj
		end
		out = out + 1
		xs[out], ys[out], zs[out] = xs[best], ys[best], zs[best]
		if xs.detail then xs.detail[out] = xs.detail[best] end
		if xs.boarding then xs.boarding[out] = xs.boarding[best] end
		i = best
	end
	for k = out + 1, n do xs[k], ys[k], zs[k] = nil, nil, nil end
	return out
end



local function blocked(xs, ys, zs, i, stop, px, py, S, sticky)
	local byStop = stop and i > stop
	if not (byStop or floorChange(xs, ys, zs, i)) then return false end
	if sticky and not byStop and (S.reached or 0) >= i then return false end
	local dx, dy = xs[i] - px, ys[i] - py
	if dx * dx + dy * dy > REACH * REACH then return true end
	if sticky and not byStop and i > (S.reached or 0) then S.reached = i end
	return false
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







local function inSight(xs, ys, zs, left, idx, along, limit, zRef, px, py, sight, ahead)
	local start = left[1]
	local cap = along + (ahead or SIGHT_AHEAD)
	local last, capped = idx - 1, false
	for j = idx, limit do
		local zj = zs[j]

		if zRef and zj and (apart(zj - zRef, xs[j] - xs[idx], ys[j] - ys[idx], marks and (marks[j] or marks[idx])) or (j > idx and floorChange(xs, ys, zs, j))) then break end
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







local function reachBack(S, reach, xs, ys, left, a, n, px, py, z, along, lo, hi, qx, qy)
	local m2 = REACH_MOVE * REACH_MOVE
	if S.reachPX and (px - S.reachPX) ^ 2 + (py - S.reachPY) ^ 2 < m2 and (qx - S.reachQX) ^ 2 + (qy - S.reachQY) ^ 2 < m2
		and abs(along - S.reachAlong) < REACH_MOVE then
		return S.reachAt
	end
	S.reachPX, S.reachPY, S.reachQX, S.reachQY, S.reachAlong = px, py, qx, qy, along
	local at
	if not reach(px, py, qx, qy, z) then
		local held, far = S.reachHeld, along + hi
		at = lo
		for _ = 1, BISECT do
			local mid = (lo + hi) * 0.5
			local x, y = pointAlong(xs, ys, left, a, n, along + mid)
			if reach(px, py, x, y, z) then at, lo = mid, mid else hi = mid end
		end
		at = along + at




		if held and held > far then held = far end
		if held and held > at then
			local x, y = pointAlong(xs, ys, left, a, n, held)
			if reach(px, py, x, y, z) then
				at, S.reachShut = held, 0
			elseif S.reachShut < SHUT_LOOKS then
				at, S.reachShut = held, S.reachShut + 1
			else
				S.reachShut = 0
			end
		end
	end
	S.reachAt = at
	return at
end

function Follow.Step(xs, ys, zs, left, n, S, px, py, stop, join, sight, hill, reach)
	S.sighted, S.aimAlong = false, nil
	marks = not hill and S.marked and S.dbl or nil
	grade = (hill or marks) and FLOOR_GRADE or 0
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


	local passTo = 0
	if S.aimSeg and (S.aimQX - px) ^ 2 + (S.aimQY - py) ^ 2 <= REACH * REACH then passTo = S.aimSeg end
	S.aimSeg = nil

	local start = left[1]
	local limitAlong = (S.along or 0) + WINDOW
	local best, bestD, bestT = idx - 1, nil, 0
	for a = idx - 1, n - 1 do
		if a > idx - 1 then
			if start - left[a] > limitAlong then break end
			if blocked(xs, ys, zs, a, stop, px, py, S, hill) then break end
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




		local need = (a == best + 1 or a <= passTo) and 0 or HYST


		local atBend = xs.absoluteDry and a == best + 1 and abs(px - ax) < 1e-7 and abs(py - ay) < 1e-7
		if bestD == nil or d + need < bestD or atBend or (need == 0 and d == bestD and bestT == 1) then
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



	if xs.detail then
		for j = idx, limit do
			local at = start - left[j]
			if at - S.along > SIGHT_AHEAD then break end
			if xs.detail[j] then
				limit = j
				if S.sightAt and S.sightAt > at then S.sightAt = nil end
				break
			end
		end
	end






	if idx < limit and blocked(xs, ys, zs, idx, nil, px, py, S, hill) then limit = idx end
	local zRef = zs[idx]








	local sat
	local holding = S.sightAt and S.sightAt > S.along or false





	local beside = bestD > BODY or (holding and bestD > SIGHT_NEAR) or (join and S.along <= join)
	local onPath = not beside and S.left > LOOK_AHEAD
	if sight and bestD <= OPEN and (beside or onPath) then
		local at = S.sightAt
		local mx, my = px - (S.sightX or huge), py - (S.sightY or huge)
		if mx * mx + my * my >= SIGHT_MOVE * SIGHT_MOVE or (at and at <= S.along) then
			local found = inSight(xs, ys, zs, left, idx, S.along, limit, zRef, px, py, sight, onPath and LOOK_AHEAD or nil)
			S.sightX, S.sightY = px, py
			local hx, hy = px - (S.heldX or huge), py - (S.heldY or huge)
			local held = at and at > S.along and (onPath or hx * hx + hy * hy < SIGHT_HOLD * SIGHT_HOLD)
			if found and not (held and found < at) then
				at, S.heldX, S.heldY = found, px, py
			elseif not held then
				at = found
				if found then S.heldX, S.heldY = px, py end
			end
			S.sightAt = at
		end
		if at and at > S.along then sat = at end
	elseif sight and holding and bestD <= SIGHT_NEAR then
		sat = S.sightAt
	else
		S.sightAt = nil
	end
	S.sighted = sat ~= nil





	local r2 = RADIUS * RADIUS
	local sx, sy, done = p0x, p0y, 0
	local qx, qy, qAlong, qSeg
	local open = false
	local from = idx
	local joined = false











	local last, frac = limit, limit % 1
	if frac > 0 then
		last = math.floor(limit)
		local ox, oy = xs[last] - px, ys[last] - py
		if (a == last and bestT < frac) or (a == last - 1 and ox * ox + oy * oy <= ON * ON) then last = last + 1 end
	end
	local whole = limit - frac
	for j = idx, last do

		local ex, ey, zj = xs[j], ys[j], zs[j]
		if j > limit then
			local za = zs[j - 1]
			ex, ey = xs[j - 1] + (ex - xs[j - 1]) * frac, ys[j - 1] + (ey - ys[j - 1]) * frac
			zj = za and zj and za + (zj - za) * frac
		end
		if zRef and zj and (apart(zj - zRef, ex - xs[idx], ey - ys[idx], marks and (marks[j] or marks[idx])) or (j > idx and floorChange(xs, ys, zs, j))) then break end





		if j > 1 and j < whole and left[j - 1] - left[j] <= SHORT and left[j] - left[j + 1] <= SHORT then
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
				if lo > 0 then qx, qy, qAlong, qSeg = sx + dx * lo, sy + dy * lo, done + L * lo, j - 1 end
				break
			end
			qx, qy, qAlong, qSeg = cx, cy, done + L * u, j - 1
			if u < 1 then open = true break end
			done = done + L
		end
		sx, sy = ex, ey
	end








	local takeX, takeY
	if reach and qSeg and qSeg > a and not (sat and bestD > BODY) then
		local nx, ny = xs[idx] - p0x, ys[idx] - p0y
		local next = S.along + sqrt(nx * nx + ny * ny)
		local za, zb = zs[a], zs[a + 1]
		local z = za and zb and za + (zb - za) * bestT or za or zb or nil
		local at = reachBack(S, reach, xs, ys, left, a, n, px, py, z, S.along, next - S.along, qAlong, qx, qy)
		local far = S.along + qAlong
		local want = at and (at < next and next or at > far and far or at)
		local wx, wy
		if want then wx, wy = pointAlong(xs, ys, left, a, n, want) end





		if want and (wx - px) ^ 2 + (wy - py) ^ 2 > REACH * REACH then
			S.reachHeld = want
			qx, qy = wx, wy
			qAlong, open, joined = want - S.along, false, false


			qSeg = a + 1
			for j = a + 1, n - 1 do
				if left[1] - left[j + 1] >= want then qSeg = j break end
			end
		else
			S.reachHeld = far
			if want then takeX, takeY = xs[idx], ys[idx] end
		end
	else
		S.reachHeld = nil
	end


	if sat and (bestD > BODY or not qx or sat > S.along + qAlong) then
		S.aimAlong = sat
		return pointAlong(xs, ys, left, a, n, sat)
	end
	if qx then
		if takeX then S.aimSeg, S.aimQX, S.aimQY = a + 1, takeX, takeY
		elseif qSeg and qSeg > a then S.aimSeg, S.aimQX, S.aimQY = qSeg, qx, qy end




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
