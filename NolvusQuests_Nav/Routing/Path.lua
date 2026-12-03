






local ns = select(2, ...)






















local Path = ns.Path
local Grid, Costs = ns.PathGrid, ns.Costs
local tick, Deadline, Expansions, State, surface, grid =
	Grid.tick, Grid.Deadline, Grid.Expansions, Grid.State, Grid.surface, Grid.grid
local cellOf, nodesOf, metadata = Grid.cellOf, Grid.nodesOf, Grid.metadata
local edges, edgeTarget, edgeValue = Grid.edges, Grid.edgeTarget, Grid.edgeValue
local entrance, locate, standing, snap = Grid.entrance, Grid.locate, Grid.standing, Grid.snap
local zOf, floorCell, floorsOf = Grid.zOf, Grid.floorCell, Grid.floorsOf
local KINDS, VAL, CLS, MASK = Grid.KINDS, Grid.VAL, Grid.CLS, Grid.MASK
local INDOOR, CITY = Costs.CLASS.INDOOR, Costs.CLASS.CITY
local byte = string.byte
local zoneAt, chunkDanger, nodeArea = Grid.zoneAt, Grid.chunkDanger, Grid.nodeArea

local TILE, SNAP, ZTOL, DX, DY = Grid.TILE, Grid.SNAP, Grid.ZTOL, Grid.DX, Grid.DY
local RETRIES = 8
local DROP = 30
local ARRIVE = 5
local SQRT2 = math.sqrt(2)
local START, GOAL = -1, -2

local floor, sqrt, huge, max, abs = math.floor, math.sqrt, math.huge, math.max, math.abs
local yield = coroutine.yield




local function dangerOf(danger)
	if type(danger) ~= "table" then
		return nil, ""
	end
	local ids, kept = {}, {}
	for id, m in pairs(danger) do
		if type(id) == "number" and type(m) == "number" and m > 1 then
			ids[#ids + 1], kept[id] = id, m
		end
	end
	if #ids == 0 then
		return nil, ""
	end
	table.sort(ids)
	for i, id in ipairs(ids) do
		ids[i] = id .. "=" .. string.format("%.17g", kept[id])
	end
	return kept, table.concat(ids, ",")
end




local mults, multCount = {}, 0







local function weights(st, profile, style, danger)
	if not st.classed then
		return nil, 1
	end
	style = Costs.Style(style)
	local kept, signature
	if st.zoned then
		kept, signature = dangerOf(danger)
	end

	local tag = (Costs.Profile(profile) or "") .. ":" .. style .. (kept and ":" .. signature or "")
		.. (st.trail and ":trail" .. st.trail.version or "")
	local mult = mults[tag]
	if not mult then
		if multCount >= 32 then
			mults, multCount = {}, 0
		end
		mult = { tag = tag, min = Costs.Min(style), danger = kept }
		for c = 0, 47 do
			mult[c] = Costs.Mult(c, Costs.Profile(profile), style)
		end
		mults[tag], multCount = mult, multCount + 1
	end
	return mult, math.min(Costs.MIN, mult.min)
end












local function options(opts)
	if type(opts) == "table" then
		if opts.homeHub then
			return opts.waterWalking, nil, opts.style, opts.danger, opts.profile, opts.walkLevel
		end
		return opts.waterWalking, opts.profile, opts.style, opts.danger, opts.profile, opts.walkLevel
	end
	return opts, nil, nil, nil, nil
end



local Safe = { refusal = "no safe walking route" }
function Safe.setup(job)
	local d = NolvusQuests and NolvusQuests.Nav and NolvusQuests.Nav.danger
	local profile = job.report or job.profile
	if not Costs.Profile(profile) then return "unknown faction" end
	if not d or type(d.Blocked) ~= "function" then return "missing danger policy" end
	if not State(job.map) then return "missing walking data" end
	local blocked, map = d.Blocked, job.map
	job.policy = blocked
	job.check = function(x, y, X, Y) return blocked(map, x, y, X, Y, profile) end
end
function Safe.segment(job, x, y, X, Y)
	local why = job.check(x, y, X, Y)
	if why then job.blockedReason = why end
	return why
end
function Safe.line(job, points, from, to)
	if not points or not points[1] then return false end
	local st = State(job.map)
	local solid = st and st.D.solidSamples and Grid.solidChord
	local a = from
	for i = 1, #points do
		local b = points[i]
		if b.rideFrom == a then
			if Safe.segment(job, a.x, a.y, a.x, a.y) or Safe.segment(job, b.x, b.y, b.x, b.y) then return false end
			if solid and (solid(st,a.x,a.y,a.z,a.x,a.y,a.z) or solid(st,b.x,b.y,b.z,b.x,b.y,b.z)) then return false end
		elseif solid and solid(st,a.x,a.y,a.z,b.x,b.y,b.z) then return false
		elseif Safe.segment(job, a.x, a.y, b.x, b.y) then return false end
		a = b
		tick()
	end
	return not Safe.segment(job, a.x, a.y, to.x, to.y) and not (solid and solid(st,a.x,a.y,a.z,to.x,to.y,to.z))
end
function Safe.xy(st, k, cell)
	return st.x0 + (floor(k / st.ny) * st.C + floor(cell / st.C) + .5) * st.cs,
		st.y0 + (k % st.ny * st.C + cell % st.C + .5) * st.cs
end



function Safe.joinEnd(st, P, keep, points, first)
	local n = #points
	if n < 2 then return end
	local i, j = first and 1 or n, first and 2 or n-1
	local cell, nextCell = keep[i], keep[j]
	if abs(cell-nextCell) > 1 then return end
	local a, b = points[i], points[j]
	local x = st.x0 + (P.x[cell]+.5)*st.cs
	local y = st.y0 + (P.y[cell]+.5)*st.cs
	if a.x == x and a.y == y then return end
	if not P.rides[max(cell,nextCell)] and not P.check(a.x,a.y,b.x,b.y) then return end
	local z = zOf(grid(st, P.k[cell]), P.n[cell])
	if not Path.FinalDrySight(st.map,a.x,a.y,a.z,x,y,z) then return end
	local at = first and 2 or n
	table.insert(points, at, { map=st.map, x=x, y=y, z=z })
	table.insert(keep, at, cell)
end












Safe.STEP, Safe.SLOPE = 2, 1.2
function Safe.departure(st, P, from, b)
	local c, n = grid(st, P.k[1]), P.n[1]
	local nx, ny, nz = st.x0 + (P.x[1] + .5) * st.cs, st.y0 + (P.y[1] + .5) * st.cs, zOf(c, n)
	local dx, dy = nx - from.x, ny - from.y
	local dz = from.z and nz - from.z or 0
	if dx*dx + dy*dy + dz*dz <= ARRIVE*ARRIVE then return true end
	if b and from.z and b.z
		and (Path.FinalDrySight(st.map, from.x, from.y, from.z, b.x, b.y, b.z)
			or Path.FootprintDrySight(st.map, from.x, from.y, from.z, b.x, b.y, b.z)) then return true end
	local T = NolvusQuests and NolvusQuests.Nav and NolvusQuests.Nav.travel
	if T and T.CuratedEnd and T.CuratedEnd(st.map, from.x, from.y) then return true end
	local kb = c.kind and byte(c.kind, n + 1)
	local cls = kb and CLS[kb] % 8
	if not cls or cls == INDOOR or cls == CITY then return false end
	local flat = math.sqrt(dx*dx + dy*dy)
	if flat > 1.5 * SQRT2 * st.cs or math.abs(dz) > Safe.STEP + Safe.SLOPE * flat then return false end
	local z = from.z or nz
	return not (Grid.solidChord(st, from.x, from.y, z, nx, ny, nz)
		or (b and Grid.solidChord(st, from.x, from.y, z, b.x, b.y, b.z or nz)))
end


function Safe.gridGate(st, k, c, mult)
	local cache = c.safeSteps
	if not cache or cache.tag ~= mult.tag or cache.fn ~= mult.policy then
		cache = { tag = mult.tag, fn = mult.policy, n = 0, edges = {} }
		c.safeSteps = cache
	end
	local span = st.C * st.C
	return function(u, v)
		local key = u < v and u * span + v or v * span + u
		local value = cache.edges[key]
		if value == nil then
			local x, y = Safe.xy(st, k, u)
			local X, Y = Safe.xy(st, k, v)
			value = mult.check(x, y, X, Y) or false
			if cache.n >= 16384 then cache.n, cache.edges = 0, {} end
			if not value or not value:find("unknown", 1, true) then
				cache.edges[key], cache.n = value, cache.n + 1
			end
		end
		return value
	end
end



local function edgeDanger(st, mult)
	local danger = mult and mult.danger
	if not danger then
		return nil
	end
	local memo = {}
	local function at(id)
		local m = memo[id]
		if not m then
			local z = zoneAt(st, floor(id / 4096), (metadata(st, id)))
			m = z and danger[z] or 1
			memo[id] = m
		end
		return m
	end
	return function(a, b)
		local ma, mb = at(a), at(b)
		return ma > mb and ma or mb
	end
end




local function edgeFields(st, waterWalking, profile)
	if st.classed then
		local p = Costs.Profile(profile)
		return p == "Alliance" and 1 or p == "Horde" and 2 or 3, 4
	end
	local c = waterWalking and 2 or 1
	return c, c
end


local hk, hv, hn = {}, {}, 0

local function push(k, v)
	hn = hn + 1
	local i = hn
	while i > 1 do
		local p = floor(i / 2)
		if hk[p] <= k then
			break
		end
		hk[i], hv[i] = hk[p], hv[p]
		i = p
	end
	hk[i], hv[i] = k, v
end

local function pop()
	local top = hv[1]
	local k, v = hk[hn], hv[hn]
	hn = hn - 1
	local i = 1
	while true do
		local c = i * 2
		if c > hn then
			break
		end
		if c < hn and hk[c + 1] < hk[c] then
			c = c + 1
		end
		if hk[c] >= k then
			break
		end
		hk[i], hv[i] = hk[c], hv[c]
		i = c
	end
	hk[i], hv[i] = k, v
	return top
end















local SPAN = 1048576
local PAGE = 16
local blank = {}
for i = 1, 3 * PAGE do blank[i] = 0 end
local function addPage(tree, k)
	local page = { unpack(blank) }
	tree[k] = page
	return page
end
local function label(tree, node, column)
	local j = node % PAGE
	local page = tree[(node - j) / PAGE + 1]
	return page and page[j + column]
end
function Grid.costAt(tree, node)
	return label(tree, node, PAGE + 1)
end
local pool, POOL = {}, 1
Path.treesMade = 0
local function Tree()
	local tree = table.remove(pool)
	if not tree then
		tree = { gen = 0 }
		Path.treesMade = Path.treesMade + 1
	end
	return tree
end

local function Release(tree)
	if tree and #pool < POOL then
		pool[#pool + 1] = tree
	end
end


local ONES, swims = {}, {}
for b = 0, 255 do
	ONES[b] = 1
end
local function kindMults(mult)
	if not mult then
		return ONES
	end
	local t = mult.kinds
	if not t then
		t = {}
		for b = 0, 255 do
			t[b] = mult[CLS[b]] or 1
		end
		mult.kinds = t
	end
	return t
end
function Safe.weights(st, profile, style, danger, job, from, to)
	local base, hmin = weights(st, profile, style, danger)
	if not job.check then return base, hmin end
	local policy = tostring(job.report or profile)
	return { min = base and base.min or 1, kinds = kindMults(base), danger = base and base.danger,
		tag = (base and base.tag or tostring(profile)) .. ":strict:" .. policy .. ":" .. tostring(job.policy)
			.. (job.filtered and ":checked" or ":candidate"),
		check = job.filtered and job.check, policy = job.policy, from = from, to = to }, hmin
end
local function kindSwims(swim)
	local t = swims[swim]
	if not t then
		t = {}
		for b = 0, 255 do
			t[b] = VAL[b] == 2 and swim or 1
		end
		swims[swim] = t
	end
	return t
end




local function search(st, k, swim, mult, source, tree, goal, targets, left, back, limit)


	local c = grid(st, k)
	local kind, mv, lm, xo, xs, zs, fl, first = c.kind, c.mv, c.lm, c.xo, c.xs, c.z, c.fl, c.first
	local WM, WS = kindMults(mult), kindSwims(swim)
	local gate = mult and mult.check and Safe.gridGate(st, k, c, mult)
	local arcTag = back and 255 or 254
	local C, cs = st.C, st.cs
	local unit = 4 * cs
	local hs = cs * (mult and mult.min or 1)
	local N = C * C


	local dz = mult and mult.danger and chunkDanger(st, k, mult.danger)
	local weighted = mult ~= nil
	local trail = st.trail and st.trail.arcs[k]
	tree.gen = tree.gen + 1
	local open = 2 * tree.gen * SPAN
	local settled = open + SPAN
	tree.k = k
	local gx, gy = 0, 0
	if goal then
		local cell = goal < N and goal or floorCell(c, goal)
		gx, gy = floor(cell / C), cell % C
	end
	hn = 0
	local j = source % PAGE
	local k0 = (source - j) / PAGE + 1
	local sourcePage = tree[k0] or addPage(tree, k0)
	sourcePage[j + 1], sourcePage[j + PAGE + 1], sourcePage[j + 2 * PAGE + 1] = open, 0, 0
	push(0, source)


	local u, ux, uy, gu, yu

	local function nearest(lc, h)
		local best, gap
		if byte(kind, lc + 1) >= KINDS then
			local a, b = byte(zs, 2 * lc + 1, 2 * lc + 2)
			best, gap = lc, abs((a * 256 + b - 32768) / 2 - h)
		end
		local f1, f2, f3 = Grid.indexBytes(first, lc, 3)
		local v = (f1 * 256 + f2) * 256 + f3
		if v > 0 then
			local node = floor(v / 64) - 1
			for n = node, node + v % 64 - 1 do
				local z1, z2 = byte(zs, 2 * n + 1, 2 * n + 2)
				local d = abs((z1 * 256 + z2 - 32768) / 2 - h)
				if not gap or d < gap then
					best, gap = n, d
				end
			end
		end
		return best
	end
	local function relax(v, length)
		local i = v + 1
		local kb = byte(kind, i)
		local gv
		local cell = v
		if v >= N and (dz or goal or gate) then
			local a, b = byte(fl, 2 * (v - N) + 1, 2 * (v - N) + 2)
			cell = a * 256 + b
		end
		if dz then
			gv = gu + length * cs * WM[kb] * WS[kb] * dz[floor(floor(cell / C) * 16 / C) * 16 + floor(cell % C * 16 / C) + 1]
		else
			gv = gu + length * cs * WM[kb] * WS[kb]
		end
		local j = v % PAGE
		local key = (v - j) / PAGE + 1
		local page = tree[key]
		local mk = page and page[j + 1] or 0
		if mk < open or gv < page[j + PAGE + 1] then
			if gate and gate(ux * C + uy, cell) then return end
			if not page then page = addPage(tree, key) end
			page[j + PAGE + 1] = gv
			if mk < open then
				page[j + 1] = open + u + 1
			else
				page[j + 1] = mk - mk % SPAN + u + 1
			end
			if weighted then
				page[j + 2 * PAGE + 1] = yu + length * cs
			end
			local h = 0
			if goal then
				local ax, ay = floor(cell / C) - gx, cell % C - gy
				if ax < 0 then
					ax = -ax
				end
				if ay < 0 then
					ay = -ay
				end
				h = (ax > ay and ax + (SQRT2 - 1) * ay or ay + (SQRT2 - 1) * ax) * hs
			end
			push(gv + h, v)
		end
	end

	while hn > 0 do
		u = pop()
		local i = u + 1
		local j = u % PAGE
		local page = tree[(u - j) / PAGE + 1]
		local mk = page[j + 1]
		if mk < settled then
			page[j + 1] = mk + SPAN
			tick()
			if u == goal then
				return true
			end
			if limit and not goal then

				if page[j + PAGE + 1] > limit then
					return false
				end
			elseif limit then

				local lc = u < N and u or floorCell(c, u)
				local ax, ay = floor(lc / C) - gx, lc % C - gy
				if ax < 0 then
					ax = -ax
				end
				if ay < 0 then
					ay = -ay
				end
				if page[j + PAGE + 1] + (ax > ay and ax + (SQRT2 - 1) * ay or ay + (SQRT2 - 1) * ax) * hs > limit then
					return false
				end
			end
			if targets and targets[u] then
				left = left - 1
				if left <= 0 then
					return true
				end
			end
			local cell = u < N and u or floorCell(c, u)
			gu, ux, uy = page[j + PAGE + 1], floor(cell / C), cell % C
			if weighted then
				yu = page[j + 2 * PAGE + 1]
			end
			if u < N then

				local ml, mi = byte(mv, i - 1, i)
				if uy == 0 then
					mi = byte(mv, i)
				end
				mi = mi % 16
				local mxm, mx0, mxp
				if ux > 0 and uy > 0 then
					mxm, mx0, mxp = byte(mv, i - C - 1, i - C + 1)
				elseif ux > 0 then
					mx0, mxp = byte(mv, i - C, i - C + 1)
				end
				local px, mx = mi % 2 == 1, ux > 0 and mx0 % 2 == 1
				local py, my = mi % 4 >= 2, uy > 0 and ml % 4 >= 2
				if px then
					relax(u + C, 1)
				end
				if mx then
					relax(u - C, 1)
				end
				if py then
					relax(u + 1, 1)
				end
				if my then
					relax(u - 1, 1)
				end
				if mi % 8 >= 4 then
					relax(u + C + 1, SQRT2)
				end
				if mi >= 8 then
					relax(u + C - 1, SQRT2)
				end
				if ux > 0 and uy > 0 and mxm % 8 >= 4 then
					relax(u - C - 1, SQRT2)
				end
				if ux > 0 and uy < C - 1 and mxp % 16 >= 8 then
					relax(u - C + 1, SQRT2)
				end
			end


			local zu
			local dirs = MASK[byte(lm, i)]
			if #dirs > 0 then
				zu = zOf(c, u)
				for e = 1, #dirs do
					local d = dirs[e]
					local tx, ty = ux + DX[d], uy + DY[d]
					if tx >= 0 and ty >= 0 and tx < C and ty < C then
						local v = nearest(tx * C + ty, zu)
						if v then
							relax(v, d >= 4 and SQRT2 or 1)
						end
					end
				end
			end
			local o1, o2, o3, p1, p2, p3 = Grid.indexBytes(xo, u, 6)
			local a, b = (o1 * 256 + o2) * 256 + o3, (p1 * 256 + p2) * 256 + p3
			while a < b do
				local e = byte(xs, a + 1)
				if e < 254 then
					local d, layer
					if e < 248 then
						d, layer, a = e % 8, floor(e / 8) - 1, a + 1
					else
						local x1, x2 = byte(xs, a + 2, a + 3)
						d, layer, a = x1, x2 - 1, a + 3
					end
					local tx, ty = ux + DX[d], uy + DY[d]
					if tx >= 0 and ty >= 0 and tx < C and ty < C then
						zu = zu or zOf(c, u)
						local v = layer == -1 and nearest(tx * C + ty, zu) or surface(st, k, tx * C + ty, layer, zu, c)
						if v then
							relax(v, d >= 4 and SQRT2 or 1)
						end
					end
				else
					if e == arcTag then
						local t1, t2, t3, y1, y2 = byte(xs, a + 2, a + 6)
						relax((t1 * 256 + t2) * 256 + t3, (y1 * 256 + y2) / unit)
					end
					a = a + 6
				end
			end

			local t = trail and trail[u]
			if t then
				for e = 1, #t, 2 do
					relax(t[e], t[e + 1])
				end
			end
		end
	end

	tree.whole = tree.gen
	return goal == nil
end


local function reached(tree, node)
	local v = label(tree, node, 1)
	return v ~= nil and v >= (2 * tree.gen + 1) * SPAN
end


local function yardsAt(st, tree, node)
	return label(tree, node, st.classed and 2 * PAGE + 1 or PAGE + 1)
end


local function trace(tree, node, out)
	while node >= 0 do
		out[#out + 1] = node
		node = label(tree, node, 1) % SPAN - 1
	end
	return out
end

local trees = { S = Tree(), G = Tree(), R = Tree(), B = {} }


local ag, ay, apar, astamp, aclosed, agen = {}, {}, {}, {}, {}, 0


local function endpoint(st, swim, mult, tree, k, node, back)
	local targets, left = {}, 0
	for _, id in ipairs(nodesOf(st, k)) do
		local e = entrance(st, id)
		if e and not targets[e] then
			targets[e], left = true, left + 1
		end
	end
	search(st, k, swim, mult, node, tree, nil, targets, left, back)
end



















local function settle(st, swim, mult, tree, k, node, back, want, pockets)
	local C = st.C
	endpoint(st, swim, mult, tree, k, node, back)
	local function connected()
		for _, id in ipairs(nodesOf(st, k)) do
			local e = entrance(st, id)
			if e and reached(tree, e) then
				return true
			end
		end
		return false
	end
	if connected() then
		return node
	end
	local start = node
	local h = zOf(grid(st, k), node)
	local cell = cellOf(st, k, node)
	local lx, ly = floor(cell / C), cell % C


	local around, dead
	local function failed()
		for _, n in ipairs(around) do
			if not dead[n] and reached(tree, n) then
				dead[n] = true
			end
		end
	end
	if pockets then
		local c = grid(st, k)
		around, dead = {}, {}
		for x = max(0, lx - SNAP), math.min(C - 1, lx + SNAP) do
			for y = max(0, ly - SNAP), math.min(C - 1, ly + SNAP) do
				local lc = x * C + y
				if byte(c.kind, lc + 1) >= KINDS then
					around[#around + 1] = lc
				end
				local first, count = floorsOf(c, lc)
				for f = first or 0, (first or 0) + count - 1 do
					around[#around + 1] = f
				end
			end
		end
		failed()
	end

	local function skip(n)
		return reached(tree, n) or (pockets and dead[n]) or false
	end

	local function rings()
		local tries, at = 0, start
		for r = 1, SNAP do
			for dx = -r, r do
				for dy = -r, r do
					if tries >= RETRIES then
						return at, false
					end
					local x, y = lx + dx, ly + dy
					local ring = dx == r or dx == -r or dy == r or dy == -r
					if ring and x >= 0 and y >= 0 and x < C and y < C then
						local near = standing(st, k, x * C + y, h)
						local rise = near and zOf(grid(st, k), near) - h
						if near and rise <= ZTOL and rise >= -DROP and not skip(near) then
							tries, at = tries + 1, near
							endpoint(st, swim, mult, tree, k, at, back)
							if connected() then
								return at, true
							end
							if pockets then
								failed()
							end
						end
					end
				end
			end
		end
		return at, false
	end

	local function nearest()
		local cands = {}
		local c = grid(st, k)
		local function consider(near, dx, dy)
			local z = zOf(c, near)
			if z - h <= ZTOL and z - h >= -DROP then
				cands[#cands + 1] = { near, sqrt(dx * dx + dy * dy) * st.cs + 2 * abs(z - want), #cands }
			end
		end
		for r = 0, SNAP do
			for dx = -r, r do
				for dy = -r, r do
					local x, y = lx + dx, ly + dy
					if (dx == r or dx == -r or dy == r or dy == -r) and x >= 0 and y >= 0 and x < C and y < C then
						local lc = x * C + y
						if byte(c.kind, lc + 1) >= KINDS then
							consider(lc, dx, dy)
						end
						local first, count = floorsOf(c, lc)
						for f = first or 0, (first or 0) + count - 1 do
							consider(f, dx, dy)
						end
					end
				end
			end
		end
		table.sort(cands, function(a, b)
			if a[2] ~= b[2] then
				return a[2] < b[2]
			end
			return a[3] < b[3]
		end)
		local tries = 0
		for _, c in ipairs(cands) do
			if tries >= RETRIES then
				return nil
			end
			if not skip(c[1]) then
				tries = tries + 1
				endpoint(st, swim, mult, tree, k, c[1], back)
				if connected() then
					return c[1]
				end
				if pockets then
					failed()
				end
			end
		end
	end
	if want and back then
		local found = nearest()
		if found then
			return found
		end
		endpoint(st, swim, mult, tree, k, start, back)
	end
	local at, ok = rings()
	if ok or not want or back then
		return at
	end

	endpoint(st, swim, mult, tree, k, start, back)
	local found = nearest()
	if found then
		return found
	end

	endpoint(st, swim, mult, tree, k, at, back)
	return at
end




local function connections(st, tree, k)
	local edges, yards = {}, {}
	for _, id in ipairs(nodesOf(st, k)) do
		local e = entrance(st, id)
		if e and reached(tree, e) then
			edges[id], yards[id] = Grid.costAt(tree, e), yardsAt(st, tree, e)
		end
	end
	return edges, yards
end

local function pointNode(st, point)
	local k, node = locate(st, point.x, point.y)
	if not k then
		return nil, nil, "outside"
	end
	node = snap(st, k, node, point.x, point.y, point.z)
	return k, node, not node and "offmesh" or nil
end



function Grid.verticalGap(a, b)
	if not a.z or not b.z then return false end
	local dz = abs(a.z - b.z) - .8
	return dz > 0 and dz * dz > 1.44 * ((a.x - b.x)^2 + (a.y - b.y)^2)
end


function Grid.missedDeck(st, k, a, b, from, to, yards)
	if not yards or yards > st.cs * 1.5 or not (a and b) then return false end
	local g = grid(st, k)
	if VAL[byte(g.kind, a + 1)] == 2 or VAL[byte(g.kind, b + 1)] == 2 then return false end
	if a == b then return true end
	local az, bz = zOf(g, a), zOf(g, b)
	return abs(az - bz) <= 1 and (abs(az - from.z) > 2 or abs(bz - to.z) > 2)
end
function Grid.settledAtStart(st, k, node, goals, from, to)
	local goal = goals and goals[1]
	if not goal or goal.node ~= node or goal.asked == node then return false end
	local z = zOf(grid(st, k), node)
	return abs(z - from.z) < .6 and abs(z - to.z) > ARRIVE
end








local ENDTREES, TREE_NODES = 4, 65536




local runStamp, pin = 0, nil





Path.rescues = 0
local function connect(st, swim, mult, k, node, back, want, rescue)
	nodesOf(st, k)
	local key = k .. ":" .. node .. ":" .. swim .. ":" .. (mult and mult.tag or "") .. (back and ":b" or "")
	local function build(pockets)
		local tree = Tree()
		local asked = node
		local kept
		if mult and mult.check then


			kept = node
			endpoint(st, swim, mult, tree, k, node, back)
		else
			kept = settle(st, swim, mult, tree, k, node, back, want, pockets)
		end
		local edges, yards = connections(st, tree, k)
		local entry = { node = kept, edges = edges, yards = yards, tree = tree, back = back, asked = asked,
			rescued = pockets or nil }

		st.endTrees = st.endTrees or {}
		st.endTrees[#st.endTrees + 1] = entry
		entry.stamp, entry.size = pin, grid(st, k).T
		st.endNodes = (st.endNodes or 0) + entry.size
		while #st.endTrees > ENDTREES or st.endNodes > TREE_NODES do
			local gone
			for i, old in ipairs(st.endTrees) do
				if old.stamp ~= runStamp then
					gone = table.remove(st.endTrees, i)
					break
				end
			end
			if not gone then
				break
			end
			st.endNodes = st.endNodes - gone.size
			if gone.tree then
				Release(gone.tree)
				gone.tree = nil
			end
		end
		if st.endCount >= (Path.endsMax or 256) then
			st.ends, st.endCount = {}, 0
		end
		return entry
	end
	local entry = st.ends[key]
	if not entry then
		entry = build(false)
		st.ends[key], st.endCount = entry, st.endCount + 1
	end
	entry.stamp = pin
	if rescue and want and next(entry.edges) == nil then
		key = key .. ":r"
		entry = st.ends[key]
		if not entry then
			entry = build(true)
			st.ends[key], st.endCount = entry, st.endCount + 1
			if next(entry.edges) ~= nil then
				Path.rescues = Path.rescues + 1
			end
		end
		entry.stamp = pin
	end
	return entry.node, entry.edges, entry.tree, entry.yards, entry
end




local function keptDry(st, swim, mult, k, node)
	local entry = st.ends and st.ends[k .. ":" .. node .. ":" .. swim .. ":" .. (mult and mult.tag or "")]
	local tree = entry and entry.node == node and entry.tree
	if tree and tree.k == k and tree.whole == tree.gen then
		return tree
	end
end














local function surfaces(st, k, node, h, floors)
	local nodes = { node }
	if not h then
		local cl = grid(st, k)
		assert(cl)
		local C, kind = st.C, cl.kind
		local function onFloor(n)
			for _, f in ipairs(floors) do
				if abs(zOf(cl, n) - f) <= ZTOL then
					return true
				end
			end
			return false
		end
		if type(floors) == "table" and #floors > 0 then
			if not onFloor(node) then
				nodes = {}
			end
		else
			floors = nil
		end
		local cell = cellOf(st, k, node)
		local lx, ly = floor(cell / C), cell % C
		local function consider(n, r)

			if r > 0 and VAL[byte(kind, n + 1)] == 2 then
				return
			end
			if floors and not onFloor(n) then
				return
			end
			local z, b, under = zOf(cl, n), CLS[byte(kind, n + 1)] % 8, nil
			for i, m in ipairs(nodes) do
				local dz = z - zOf(cl, m)
				if abs(dz) <= ZTOL then
					local bm = CLS[byte(kind, m + 1)] % 8
					if r > 0 or dz < 0 or (b ~= INDOOR and b ~= CITY) or bm == INDOOR or bm == CITY then
						return
					end
					under = under or i
				end
			end
			nodes[under or #nodes + 1] = n
		end
		for r = 0, 1 do
			for dx = -r, r do
				for dy = -r, r do
					local x, y = lx + dx, ly + dy
					if (dx == r or dx == -r or dy == r or dy == -r) and x >= 0 and y >= 0 and x < C and y < C then
						local c = x * C + y
						if byte(kind, c + 1) >= KINDS then
							consider(c, r)
						end
						local n, count = floorsOf(cl, c)
						for f = n or 0, (n or 0) + count - 1 do
							consider(f, r)
						end
					end
				end
			end
		end
		if #nodes == 0 then
			nodes[1] = node
		end
	end
	return nodes
end

local function connectPoint(st, swim, mult, k, node, h, floors, back, rescue)
	local ends, merged, via, yards = {}, {}, {}, {}
	for _, start in ipairs(surfaces(st, k, node, h, floors)) do
		local allowed = true
		if mult and mult.check then
			local p = back and mult.to or mult.from
			local x, y = Safe.xy(st, k, cellOf(st, k, start))
			allowed = not mult.check(p.x, p.y, x, y)
		end
		if allowed then

			local _, edges, _, edgeYards, entry = connect(st, swim, mult, k, start, back, h, rescue)
			ends[#ends + 1] = entry
			for id, cost in pairs(edges) do
				if not merged[id] or cost < merged[id] then
					merged[id], via[id], yards[id] = cost, entry, edgeYards[id]
				end
			end
		end
	end
	return ends, merged, via, yards
end










local function connectWithin(st, swim, mult, k, nodes, R, h, rescue)
	local targets, left = {}, 0
	for _, id in ipairs(nodesOf(st, k)) do
		local e = entrance(st, id)
		if e and not targets[e] then
			targets[e], left = true, left + 1
		end
	end
	local ends, merged, via, yards = {}, {}, {}, {}
	local complete, met = true, false
	for i, n in ipairs(nodes) do
		local tree = trees.B[i] or Tree()
		trees.B[i] = tree
		local whole = search(st, k, swim, mult, n, tree, nil, targets, left, nil, R)
		local edges, edgeYards = connections(st, tree, k)
		local entry
		if whole and next(edges) == nil then
			local _, _, _, _, settled = connect(st, swim, mult, k, n, nil, h, rescue)
			entry, edges, edgeYards = settled, settled.edges, settled.yards
		else
			entry = { node = n, edges = edges, yards = edgeYards, tree = tree }
			if not whole then
				complete = false
			end
		end
		ends[#ends + 1] = entry
		for id, c in pairs(edges) do
			met = true
			if not merged[id] or c < merged[id] then
				merged[id], via[id], yards[id] = c, entry, edgeYards[id]
			end
		end
	end
	return ends, merged, via, yards, complete, met
end












local LIFT_SPEED = 7
local LIFT_COST = 25 * LIFT_SPEED
local LIFT_ID = 1073741824
local LIFT_ENDS = 64

local DETOUR, DETOUR_YD = 8, 2000


local BOUNDED_YARDS = 400

local liftJoined




local function liftsOf(st, map)
	local L = st.lifts
	if L then
		return L
	end
	L = { byCluster = {}, joined = liftJoined }
	local list = type(NolvusQuestsNavChokepoints) == "table" and NolvusQuestsNavChokepoints[map]
	if type(list) == "table" then
		local index = {}
		local function landing(e)
			if index[e] then
				return index[e]
			end
			if type(e.wx) ~= "number" or type(e.wy) ~= "number" or type(e.z) ~= "number" then
				return nil
			end
			local k = locate(st, e.wx, e.wy)
			if not k then
				return nil
			end
			local i = #L + 1
			L[i], index[e] = { x = e.wx, y = e.wy, z = e.z, k = k, entry = e, partners = {}, ride = {} }, i
			local here = L.byCluster[k] or {}
			L.byCluster[k], here[#here + 1] = here, i
			return i
		end
		for _, e in ipairs(list) do
			local top = type(e) == "table" and e.kind == "lift" and e.liftEnd == "bottom" and type(e.pair) == "number"
				and list[e.pair]
			if type(top) == "table" and top.kind == "lift" and top.liftEnd == "top" then
				local a, b = landing(e), landing(top)
				if a and b then
					local seconds = type(e.ride) == "number" and e.ride > 0 and e.ride or type(top.ride) == "number" and top.ride > 0 and top.ride
					local cost = seconds and seconds * LIFT_SPEED or LIFT_COST
					local pa, pb = L[a].partners, L[b].partners
					pa[#pa + 1], pb[#pb + 1] = b, a
					L[a].ride[b], L[b].ride[a] = cost, cost
				end
			end
		end
	end
	st.lifts = L
	return L
end



local function landingEnds(st, swim, mult, lifts, i)
	local key = i .. ":" .. swim .. ":" .. (mult and mult.tag or "")
	st.liftEnds = st.liftEnds or { n = 0 }
	local entry = st.liftEnds[key]
	if entry == nil then
		local l = lifts[i]
		local k, lc = locate(st, l.x, l.y)
		local node = k and snap(st, k, lc, l.x, l.y, l.z)
		entry = false
		if node and mult and mult.check then
			local x, y = Safe.xy(st, k, cellOf(st, k, node))
			if mult.check(l.x, l.y, x, y) then node = nil end
		end
		if node then
			nodesOf(st, k)


			local keys, values, size = hk, hv, hn
			hk, hv, hn = {}, {}, 0
			endpoint(st, swim, mult, trees.R, k, node)
			local edges, yards = connections(st, trees.R, k)
			hk, hv, hn = keys, values, size
			entry = { node = node, edges = edges, yards = yards }
		end
		if st.liftEnds.n >= LIFT_ENDS then
			st.liftEnds = { n = 0 }
		end
		st.liftEnds[key], st.liftEnds.n = entry, st.liftEnds.n + 1
	end
	return entry
end









function liftJoined(st, swim, mult, lifts, comps, target, sk, gk)
	if lifts.byCluster[sk] or lifts.byCluster[gk] then return true end
	local of, reached = {}, {}
	for c in pairs(comps) do reached[c] = true end
	for i = 1, #lifts do
		local set = {}
		local land = landingEnds(st, swim, mult, lifts, i)
		for id in pairs(land and land.edges or {}) do
			nodesOf(st, floor(id / 4096))
			local _, _, component = metadata(st, id)
			set[component] = true
		end
		of[i] = set
	end
	local grew = true
	while grew do
		grew = false
		for i = 1, #lifts do
			local on = false
			for c in pairs(of[i]) do
				if reached[c] then on = true break end
			end
			if on then
				for _, j in ipairs(lifts[i].partners) do
					for c in pairs(of[j]) do
						if not reached[c] then reached[c], grew = true, true end
					end
				end
			end
		end
	end
	for id in pairs(target) do
		nodesOf(st, floor(id / 4096))
		local _, _, component = metadata(st, id)
		if reached[component] then return true end
	end
	return false
end




local function within(st, swim, mult, k, from, to)
	local tree = from.tree
	if tree and tree.k == k and reached(tree, to) then
		return Grid.costAt(tree, to), yardsAt(st, tree, to)
	end
	if from.node == to then
		return 0, 0
	end
	local keys, values, size = hk, hv, hn
	hk, hv, hn = {}, {}, 0
	local cost, yards
	if search(st, k, swim, mult, from.node, trees.R, to) then
		cost, yards = Grid.costAt(trees.R, to), yardsAt(st, trees.R, to)
	end
	hk, hv, hn = keys, values, size
	return cost, yards
end



local function enters(a, b, disks)
	local dx, dy = b.x - a.x, b.y - a.y
	local A = dx * dx + dy * dy
	local first
	for _, d in ipairs(disks) do
		local fx, fy = a.x - d[1], a.y - d[2]
		local c = fx * fx + fy * fy - d[3] * d[3]
		local t
		if c <= 0 then
			t = 0
		elseif A > 0 then
			local B = 2 * (fx * dx + fy * dy)
			local disc = B * B - 4 * A * c
			if disc >= 0 then
				t = (-B - sqrt(disc)) / (2 * A)
				if t < 0 or t > 1 then
					t = nil
				end
			end
		end
		if t and (not first or t < first) then
			first = t
		end
	end
	return first
end



local function hubsOn(hubs, points, profile)
	local out = {}
	profile = Costs.Profile(profile)
	if not hubs or not profile then
		return out
	end
	local listed = {}
	for i = 2, #points do
		local hits
		for order, hub in ipairs(hubs) do
			if not listed[hub] and hub.side ~= profile and Costs.Profile(hub.side) then
				local t = points[i].rideFrom ~= points[i - 1] and enters(points[i - 1], points[i], hub.disks or {})
				if t then
					hits = hits or {}
					hits[#hits + 1] = { t = t, order = order, hub = hub }
				end
			end
		end
		if hits then
			table.sort(hits, function(p, q)
				return p.t < q.t or (p.t == q.t and p.order < q.order)
			end)
			for _, hit in ipairs(hits) do
				listed[hit.hub] = true
				out[#out + 1] = { id = hit.hub.id, name = hit.hub.name, areaId = hit.hub.areaId }
			end
		end
	end
	return out
end





local AVOID_NEAR = 100

local function distanceToSegment(a, b, cx, cy)
	local dx, dy = b.x - a.x, b.y - a.y
	local A = dx * dx + dy * dy
	local t = A > 0 and ((cx - a.x) * dx + (cy - a.y) * dy) / A or 0
	t = t < 0 and 0 or (t > 1 and 1 or t)
	local px, py = a.x + dx * t - cx, a.y + dy * t - cy
	return sqrt(px * px + py * py)
end

local function passesNear(points, disks)
	for _, d in ipairs(disks) do
		for i = 2, #points do
			if points[i].rideFrom ~= points[i - 1] and distanceToSegment(points[i - 1], points[i], d[1], d[2]) <= d[3] + AVOID_NEAR then
				return true
			end
		end
	end
	return false
end

local function hubsAvoided(hubs, points, profile, entered)
	local out = {}
	profile = Costs.Profile(profile)
	if not hubs or not profile or #points < 2 then
		return out
	end
	local inside = {}
	for _, h in ipairs(entered) do
		inside[h.id] = true
	end
	local hits = {}
	for order, hub in ipairs(hubs) do
		if hub.side ~= profile and Costs.Profile(hub.side) and not inside[hub.id] then
			local disks = hub.disks or {}
			local t = enters(points[1], points[#points], disks)
			if t and passesNear(points, disks) then
				hits[#hits + 1] = { t = t, order = order, hub = hub }
			end
		end
	end
	table.sort(hits, function(p, q)
		return p.t < q.t or (p.t == q.t and p.order < q.order)
	end)
	for _, hit in ipairs(hits) do
		local sx, sy, n = 0, 0, 0
		for _, d in ipairs(hit.hub.disks or {}) do
			sx, sy, n = sx + d[1], sy + d[2], n + 1
		end

		out[#out + 1] = { id = hit.hub.id, name = hit.hub.name, areaId = hit.hub.areaId, x = n > 0 and sx / n or nil, y = n > 0 and sy / n or nil }
	end
	return out
end

local function recordHubs(job, hubs, points, profile)
	if job.skipReport then return end
	job.hubs = hubsOn(hubs, points, profile)
	job.avoided = hubsAvoided(hubs, points, profile, job.hubs)
end



local function nearNode(st, k, p, node)
	local lc = cellOf(st, k, node)
	local x = st.x0 + (floor(k / st.ny) * st.C + floor(lc / st.C) + 0.5) * st.cs
	local y = st.y0 + (k % st.ny * st.C + lc % st.C + 0.5) * st.cs
	return (x - p.x)^2 + (y - p.y)^2 + (zOf(grid(st, k), node) - p.z)^2 <= ARRIVE^2
end
local function pocketWalk(st, k, swim, mult, from, to, a, b, reverse)
	if not from.z or not to.z or not ((a.node ~= a.asked and not next(a.edges)) or (b.node ~= b.asked and not next(b.edges))) then
		return nil
	end
	if not nearNode(st, k, from, a.asked) or not nearNode(st, k, to, b.asked) then return nil end
	local first, last = a.asked, b.asked
	if reverse then first, last = last, first end
	local tree = trees.R
	if search(st, k, swim, mult, first, tree, last) then
		return Grid.costAt(tree, last), yardsAt(st, tree, last)
	end
end


local function drawnEnd(map, st, P, goals, to, job, x0, y0, cs, previous)
	local endpoint = { map = map, x = to.x, y = to.y, z = to.z }
	job.reached, job.endFloor = nil, nil
	job.endMiss = nil
	if to.z then
		local j = #P.x
		local node = P.n[j]
		local z = zOf(grid(st, P.k[j]), node)
		job.endFloor = z
		local dx = x0 + (P.x[j] + .5) * cs - to.x
		local dy = y0 + (P.y[j] + .5) * cs - to.y
		job.endMiss = dx * dx + dy * dy + (z - to.z)^2 > 25
		local moved = goals[1] and goals[1].node == node and goals[1].asked ~= node
		if moved or abs(z - to.z) > (to.reach and ARRIVE or ZTOL) then
			local x, y = x0 + (P.x[j] + 0.5) * cs, y0 + (P.y[j] + 0.5) * cs
			if (x - to.x)^2 + (y - to.y)^2 + (z - to.z)^2 > ARRIVE * ARRIVE then



				local sameColumn = floor((to.x - x0) / cs) == P.x[j] and floor((to.y - y0) / cs) == P.y[j]
				if not sameColumn and abs(z - to.z) <= (to.reach and ARRIVE or ZTOL) and not (moved and goals[1].rescued) then return nil end
				endpoint.x, endpoint.y, endpoint.z = x, y, z
				if not ns.noNewTailVolume(map, previous, to, endpoint) then return nil end
				job.reached = endpoint
			end
		end
	end
	return endpoint
end




local function detailLine(index, points)
	local out
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local bucket = index[floor(a.x)]
		if bucket and not b.rideFrom and a.z and b.z then
			for _, lane in ipairs(bucket) do
				if abs(a.x - lane[1]) <= 0.001 and abs(a.y - lane[2]) <= 0.001 and abs(a.z - lane[3]) <= 0.001
					and abs(b.x - lane[4]) <= 0.001 and abs(b.y - lane[5]) <= 0.001 and abs(b.z - lane[6]) <= 0.001 then
					if not out then
						out = { wet = points.wet }
						for j = 1, i - 1 do out[j] = points[j] end
					end
					a.detail, b.detail = true, true
					for j = 7, #lane, 3 do
						out[#out + 1] = { map = a.map, x = lane[j], y = lane[j + 1], z = lane[j + 2], detail = true }
					end
					break
				end
			end
		end
		if out then out[#out + 1] = b end
	end
	return out
end

local function finishDraw(st, P, keep, points, drawnYards, job, profile)
	local line = Grid.groundLine(st, P, keep, points)
	if st.D.detailLanes and points.wet == 0 then
		local detailed = detailLine(st.D.detailLanes, line)
		if detailed then
			line, points, drawnYards = detailed, detailed, 0
			for i = 2, #line do
				local a, b = line[i - 1], line[i]
				drawnYards = drawnYards + sqrt((b.x - a.x)^2 + (b.y - a.y)^2)
			end
		end
	end


	if st.D.localWalk and points.wet == 0 then
		local refined
		for i = 2, #line do
			local a, b = line[i - 1], line[i]
			if a.z and b.z and not b.rideFrom and not a.detail and not b.detail then
				local v = ns.groundProfile(st.D.localWalk, a, b)
				if v then
					if not refined then
						refined = { wet = line.wet }
						for j = 1, i - 1 do refined[j] = line[j] end
					end
					for j = 2, #v - 1 do refined[#refined + 1] = v[j] end
				end
			end
			if refined then refined[#refined + 1] = b end
			tick()
		end
		if refined then line = refined end
	end
	job.yards = drawnYards
	recordHubs(job, st.D.hubs, job.check and line or points, job.report or profile)
	return line
end


local function run(map, from, to, waterWalking, costOnly, profile, job, style, danger)
	runStamp = runStamp + 1
	pin = runStamp
	local st = State(map)
	if not st then
		return nil, "nodata"
	end


	local swim = waterWalking and 1 or st.swim
	local ci, yi = edgeFields(st, waterWalking, profile)
	local mult, hmin = Safe.weights(st, profile, style, danger, job, from, to)
	local edged = edgeDanger(st, mult)
	local sk, sc = locate(st, from.x, from.y)
	local gk, gc = locate(st, to.x, to.y)
	if not sk or not gk then
		return nil, "outside"
	end
	sc, gc = snap(st, sk, sc, from.x, from.y, from.z), snap(st, gk, gc, to.x, to.y, to.z)
	if not sc or not gc then
		return nil, "offmesh"
	end
	local C = st.C

	local S, G = trees.S, trees.G
	local hops, cost, yards, directFrom, directTo
	local x0, y0, cs = st.x0, st.y0, st.cs
	local lifts = liftsOf(st, map)

	local liftStart, liftGoal
	local starts, source, sourceVia, sourceYards, goals, target, targetVia, targetYards, key, cached









	if not job.filtered and Path.direct ~= false and sk == gk and #(lifts.byCluster[sk] or {}) == 0 then
		local lower = max(0, 1 - 0.5 / cs) * hmin
		goals, target, targetVia, targetYards = connectPoint(st, swim, mult, gk, gc, to.z, to.floors, true, to.rescue)

		local starts0 = surfaces(st, sk, sc, from.z, from.floors)
		local centres = {}
		for i, a in ipairs(starts0) do
			local cell = cellOf(st, sk, a)
			centres[i] = { x0 + (floor(sk / st.ny) * C + floor(cell / C) + 0.5) * cs, y0 + ((sk % st.ny) * C + cell % C + 0.5) * cs }
		end
		local bound = huge
		for id, c in pairs(target) do
			local k = floor(id / 4096)
			nodesOf(st, k)
			local lc = metadata(st, id)
			local ex = x0 + (floor(k / st.ny) * C + floor(lc / C) + 0.5) * cs
			local ey = y0 + ((k % st.ny) * C + lc % C + 0.5) * cs
			for _, p in ipairs(centres) do
				local d = sqrt((ex - p[1]) ^ 2 + (ey - p[2]) ^ 2)
				if d * lower + c < bound then
					bound = d * lower + c
				end
			end
		end
		if bound < huge and not (from.z and to.z and goals[1].node ~= gc) then


			local all = true
			for _, a in ipairs(starts0) do
				local reaches = false


				local dry = keptDry(st, swim, mult, sk, a)
				for _, b in ipairs(goals) do
					if not (dry and not reached(dry, b.node))
						and search(st, sk, swim, mult, a, S, b.node, nil, nil, nil, bound) and Grid.costAt(S, b.node) <= bound then
						reaches = true
						if not cost or Grid.costAt(S, b.node) < cost then
							cost, yards, directFrom, directTo = Grid.costAt(S, b.node), yardsAt(st, S, b.node), a, b.node
						end
					end
				end
				if not reaches then
					all = false
					break
				end
			end
			if not all then
				cost, yards, directFrom, directTo = nil, nil, nil, nil
			end
			if cost then
				hops = { GOAL, START }
				liftStart, liftGoal = {}, {}
			end
		end
	end
	local R, complete, full
	local tries = 0
	if not hops then
		goals, target, targetVia, targetYards = connectPoint(st, swim, mult, gk, gc, to.z, to.floors, true, to.rescue)
		key = table.concat({ sk, sc, gk, gc, swim, from.z and 1 or 0, to.z and 1 or 0, mult and mult.tag or "",
			type(from.floors) == "table" and table.concat(from.floors, ",") or "", type(to.floors) == "table" and table.concat(to.floors, ",") or "" }, ":")
		if from.rescue or to.rescue then

			key = key .. ":r" .. (from.rescue and "s" or "") .. (to.rescue and "g" or "")
		end
		st.paths = st.paths or {}
		cached = not job.check and st.paths[key]
		local straight = sqrt((to.x - from.x) ^ 2 + (to.y - from.y) ^ 2)
		if not job.filtered and not cached and Path.direct ~= false and sk ~= gk and straight <= BOUNDED_YARDS
			and #(lifts.byCluster[sk] or {}) == 0 then
			R = 1.25 * straight + 25
		else
			starts, source, sourceVia, sourceYards = connectPoint(st, swim, mult, sk, sc, from.z, from.floors, nil, from.rescue)
			if not starts[1] or not goals[1] then return nil, "unreachable" end
			if sk == gk and not lifts.byCluster[sk] then
				cost, yards = pocketWalk(st, sk, swim, mult, from, to, starts[1], goals[1])
				if cost then
					hops, directFrom, directTo = { GOAL, START }, sc, gc
				end
			end
		end
	end








	while true do
		local retry = false
		if full then
			full = false
			starts, source, sourceVia, sourceYards = connectPoint(st, swim, mult, sk, sc, from.z, from.floors, nil, from.rescue)
		elseif R then
			tries = tries + 1
			local met
			starts, source, sourceVia, sourceYards, complete, met =
				connectWithin(st, swim, mult, sk, surfaces(st, sk, sc, from.z, from.floors), R, from.z, from.rescue)
			if complete and not met then

				R = nil
				starts, source, sourceVia, sourceYards = connectPoint(st, swim, mult, sk, sc, from.z, from.floors, nil, from.rescue)
			end
		end
		if hops then

		elseif cached then
			hops, cost, yards, directFrom, directTo = cached.hops, cached.cost, cached.yards, cached.directFrom, cached.directTo
			liftStart, liftGoal = cached.liftStart, cached.liftGoal
		else
			local direct, directYards
			if sk == gk then




				for _, a in ipairs(starts) do
					local tree = a.tree
					local dry = tree and tree.k == sk and tree.whole == tree.gen
					for _, b in ipairs(goals) do
						if not (dry and not reached(tree, b.node)) and search(st, sk, swim, mult, a.node, S, b.node)
							and (not direct or Grid.costAt(S, b.node) < direct) then
							direct, directYards, directFrom, directTo = Grid.costAt(S, b.node), yardsAt(st, S, b.node), a.node, b.node
						end
					end
				end
			end

			local comps, shared = {}, false
			for id in pairs(source) do
				nodesOf(st, floor(id / 4096))
				local _, _, component = metadata(st, id)
				comps[component] = true
			end
			for id in pairs(target) do
				nodesOf(st, floor(id / 4096))
				local _, _, component = metadata(st, id)
				shared = shared or comps[component]
			end




			if not direct and not shared and (#lifts == 0
				or (not next(source) and not lifts.byCluster[sk]) or (not next(target) and not lifts.byCluster[gk])
				or (next(source) and next(target) and not lifts.joined(st, swim, mult, lifts, comps, target, sk, gk))) then
				if R and not complete then
					retry, R, full = true, nil, true
				else
					return nil, "unreachable"
				end
			end
			if not retry then


			local function world(id)
				local k, lc = floor(id / 4096), metadata(st, id)
				return x0 + (floor(k / st.ny) * C + floor(lc / C) + 0.5) * cs, y0 + ((k % st.ny) * C + lc % C + 0.5) * cs
			end








			local goalCell = cellOf(st, gk, gc)
			local goalX = x0 + (floor(gk / st.ny) * C + floor(goalCell / C) + 0.5) * cs
			local goalY = y0 + (gk % st.ny * C + goalCell % C + 0.5) * cs
			local lower = max(0, 1 - 0.5 / cs) * hmin
			local reach = (SNAP + 1) * SQRT2 * cs
			local function h(id)
				local x, y
				if id > LIFT_ID then
					local l = lifts[id - LIFT_ID]
					x, y = l.x, l.y
				else
					x, y = world(id)
				end
				local dx, dy = abs(x - goalX), abs(y - goalY)
				local gap = dx > dy and dx + (SQRT2 - 1) * dy or dy + (SQRT2 - 1) * dx
				return gap > reach and (gap - reach) * lower or 0
			end
			agen = agen + 1
			local gen = agen
			hn = 0




			local detour = DETOUR * sqrt((to.x - from.x) ^ 2 + (to.y - from.y) ^ 2) + DETOUR_YD






			local ceiling = job.ceiling and (not R or complete or job.ceiling <= R) and job.ceiling
			local function relax(v, gv, yv, parent)
				if not job.filtered and yv and yv > detour then
					return
				end
				if astamp[v] ~= gen or gv < ag[v] then
					if job.filtered and v ~= GOAL then
						local veto = job.vertices[v]
						if veto == nil then
							local x, y
							if v > LIFT_ID then
								local l = lifts[v - LIFT_ID]
								x, y = l.x, l.y
							else x, y = world(v) end
							veto = job.check(x, y, x, y) or false
							job.vertices[v] = veto
						end
						if veto then return end
					end
					ag[v], ay[v], apar[v], astamp[v] = gv, yv, parent, gen
					push(gv + (v == GOAL and 0 or h(v)), v)
				end
			end
			for id, distance in pairs(source) do
				relax(id, distance, sourceYards[id], START)
			end
			if direct then
				relax(GOAL, direct, directYards, START)
			end
			liftStart, liftGoal = {}, {}

			for _, i in ipairs(lifts.byCluster[sk] or {}) do
				local land = landingEnds(st, swim, mult, lifts, i)
				if land then
					for _, a in ipairs(starts) do
						local c, yd = within(st, swim, mult, sk, a, land.node)
						local v = LIFT_ID + i
						if c and (astamp[v] ~= gen or c < ag[v]) then
							relax(v, c, yd, START)
							liftStart[v] = a.node
						end
					end
				end
			end
			local found = false
			while hn > 0 do
				local u = pop()
				if aclosed[u] ~= gen then
					aclosed[u] = gen
					tick()


					Path.Checkpoint()
					if ceiling then
						local f = ag[u] + (u == GOAL and 0 or h(u))
						if f > ceiling then
							job.ceilingHit = true
							if not job.filtered and ceiling > detour * lower then job.ceilingDetour = true end
							if not job.ceilingFloor or f < job.ceilingFloor then job.ceilingFloor = f end
							return nil, "unreachable"
						end
					end
					if u == GOAL then
						found = true
						break
					end
					local gu, yu = ag[u], ay[u]
					if u > LIFT_ID then

						local i = u - LIFT_ID
						local l = lifts[i]
						for _, j in ipairs(l.partners) do
							local p = lifts[j]
							relax(LIFT_ID + j, gu + (l.ride[j] or LIFT_COST), yu + sqrt((p.x - l.x) ^ 2 + (p.y - l.y) ^ 2), u)
						end
						local land = landingEnds(st, swim, mult, lifts, i)
						if land then
							for id, c in pairs(land.edges) do
								if aclosed[id] ~= gen then
									nodesOf(st, floor(id / 4096))
									relax(id, gu + c, yu + land.yards[id], u)
								end
							end
							if l.k == gk then
								for _, b in ipairs(goals) do
									local c, yd = within(st, swim, mult, gk, b, land.node)
									if c and (astamp[GOAL] ~= gen or gu + c < ag[GOAL]) then
										relax(GOAL, gu + c, yu + yd, u)
										liftGoal[u] = b.node
									end
								end
							end
						end
					else
						if target[u] then
							relax(GOAL, gu + target[u], yu + targetYards[u], u)
						end
						local ku = floor(u / 4096)

						for _, i in ipairs(lifts.byCluster[ku] or {}) do
							local land = landingEnds(st, swim, mult, lifts, i)
							local c = land and land.edges[u]
							if c and aclosed[LIFT_ID + i] ~= gen then
								relax(LIFT_ID + i, gu + c, yu + land.yards[u], u)
							end
						end
						nodesOf(st, ku)
						local s, pos, n, width = edges(st, u)
						for _ = 1, n do
							local v = edgeTarget(st, s, pos, ku)
							if aclosed[v] ~= gen and not (job.denied and job.denied[u] and job.denied[u][v]) then
								nodesOf(st, floor(v / 4096))
								local c = edgeValue(st, s, pos, ci)
								relax(v, gu + (edged and c * edged(u, v) or c), yu + edgeValue(st, s, pos, yi), u)
							end
							pos = pos + width
						end
					end
				end
			end
			if not found then
				if R and not complete then
					retry, R, full = true, nil, true
				else
					return nil, "unreachable"
				end
			elseif R and not complete and ag[GOAL] > R then


				retry = true
				if tries < 2 then
					R = ag[GOAL]
				else
					R, full = nil, true
				end
			else
				cost, yards = ag[GOAL], ay[GOAL]
				hops = { GOAL }
				while hops[#hops] ~= START do
					hops[#hops + 1] = apar[hops[#hops]]
				end

				if not job.check then
					if (st.pathCount or 0) >= 16 then
						st.paths, st.pathCount = {}, 0
					end
					st.paths[key] = { hops = hops, cost = cost, yards = yards, directFrom = directFrom, directTo = directTo,
						liftStart = liftStart, liftGoal = liftGoal }
					st.pathCount = (st.pathCount or 0) + 1
				end
			end
			end
		end
		if not retry then
			break
		end
	end
	if #hops == 2 and directFrom ~= nil and sk == gk and Grid.verticalGap(from, to)
		and Grid.missedDeck(st, sk, directFrom, directTo, from, to, yards) then
		job.collapsed, job.endMiss, job.endFloor, job.yards = true, true, from.z, 0
		if costOnly then return nil, "unreachable" end


		if directFrom ~= directTo or not Grid.settledAtStart(st, sk, directTo, goals, from, to) then
			local start = { map = map, x = from.x, y = from.y, z = from.z }
			job.reached = start
			return { start, wet = 0 }, 0
		end
	end
	if costOnly then
		job.yards = yards
		return cost
	end




	local P = { x = {}, y = {}, w = {}, k = {}, n = {} }
	if job.check then P.rides = {} end
	local seen = {}
	local function add(k, node)
		local id = k * 1048576 + node
		local at = seen[id]
		if at then
			for j = #P.x, at + 1, -1 do
				seen[P.k[j] * 1048576 + P.n[j]] = nil
				if P.rides then P.rides[j] = nil end
				P.x[j], P.y[j], P.w[j], P.k[j], P.n[j] = nil, nil, nil, nil, nil
			end
			return
		end
		local n = #P.x
		local cell = node < C * C and node or cellOf(st, k, node)
		P.x[n + 1], P.y[n + 1] = floor(k / st.ny) * C + floor(cell / C), (k % st.ny) * C + cell % C
		P.k[n + 1], P.n[n + 1] = k, node
		P.w[n + 1] = (P.w[n] or 0) + (VAL[byte((st.cl[k] or grid(st, k)).kind, node + 1)] == 2 and 1 or 0)
		seen[id] = n + 1
	end
	local function addAll(k, nodes, first, last, step)
		for i = first, last, step do
			add(k, nodes[i])
		end
	end
	local R = trees.R

	local function hopEnd(x, landing)
		if x == START then
			return sk, liftStart[landing]
		elseif x == GOAL then
			return gk, liftGoal[landing]
		elseif x > LIFT_ID then
			return lifts[x - LIFT_ID].k, landingEnds(st, swim, mult, lifts, x - LIFT_ID).node
		end
		return floor(x / 4096), entrance(st, x)
	end
	for i = #hops, 2, -1 do
		local a, b = hops[i], hops[i - 1]
		if a > LIFT_ID or b > LIFT_ID then

			local ka, na = hopEnd(a, b)
			local kb, nb = hopEnd(b, a)
			if not na or not nb then return nil, "unreachable" end
			if a > LIFT_ID and b > LIFT_ID then
				if job.check then


					local p, q = lifts[a-LIFT_ID], lifts[b-LIFT_ID]
					local x, y = Safe.xy(st, ka, cellOf(st, ka, na))
					local X, Y = Safe.xy(st, kb, cellOf(st, kb, nb))
					if Safe.segment(job, x, y, p.x, p.y) or Safe.segment(job, q.x, q.y, X, Y) then return nil, "unreachable" end
				end
				add(ka, na)
				local before = #P.x
				add(kb, nb)
				if P.rides and #P.x == before + 1 then P.rides[#P.x] = lifts[a - LIFT_ID].entry end
			elseif search(st, ka, swim, mult, na, R, nb) then
				local nodes = trace(R, nb, {})
				addAll(ka, nodes, #nodes, 1, -1)
			else
				if job.check then return nil, "unreachable" end
				add(ka, na)
				add(kb, nb)
			end
		elseif a == START and b == GOAL then
			if not search(st, sk, swim, mult, directFrom, S, directTo) then return nil, "unreachable" end
			local nodes = trace(S, directTo, {})
			addAll(sk, nodes, #nodes, 1, -1)
		elseif a == START then
			local start = sourceVia[b]
			local endNode = entrance(st, b)
			if not endNode then return nil, "unreachable" end
			local tree = start.tree
			if not tree or not reached(tree, endNode) then
				if not search(st, sk, swim, mult, start.node, S, endNode) then return nil, "unreachable" end
				tree = S
			end
			local nodes = trace(tree, endNode, {})
			addAll(sk, nodes, #nodes, 1, -1)
		elseif b == GOAL then
			local goal = targetVia[a]
			local endNode = entrance(st, a)
			if not endNode then return nil, "unreachable" end
			local tree = goal.tree
			if not tree or not reached(tree, endNode) then
				if not search(st, gk, swim, mult, goal.node, G, endNode, nil, nil, true) then return nil, "unreachable" end
				tree = G
			end
			local nodes = trace(tree, endNode, {})
			addAll(gk, nodes, 1, #nodes, 1)
		else
			local ka, kb = floor(a / 4096), floor(b / 4096)
			local ea, eb = entrance(st, a), entrance(st, b)
			if not ea or not eb then return nil, "unreachable" end
			if ka == kb and search(st, ka, swim, mult, ea, R, eb) then
				local nodes = trace(R, eb, {})
				addAll(ka, nodes, #nodes, 1, -1)
				if job.check then


					local s, pos, n, width = edges(st, a)
					for _ = 1, n do
						if edgeTarget(st, s, pos, ka) == b then
							local old = edgeValue(st, s, pos, ci)
							cost = cost + Grid.costAt(R, eb) - (edged and old * edged(a, b) or old)
							break
						end
						pos = pos + width
					end
				end
			else
				if job.check then
					local x, y = Safe.xy(st, ka, cellOf(st, ka, ea))
					local X, Y = Safe.xy(st, kb, cellOf(st, kb, eb))
					if ka == kb or Safe.segment(job, x, y, X, Y) then


						job.denied = job.denied or {}
						local out = job.denied[a] or {}
						out[b], job.denied[a], job.replan = true, out, true
						return nil, "unreachable"
					end
				end
				add(ka, ea)
				add(kb, eb)
			end
		end
	end






	if job.check then
		local x, y = from.x, from.y
		local j = 1
		while j <= #P.x do


			if j > 1 and not P.rides[j] then
				local dx, dy = P.x[j]-P.x[j-1], P.y[j]-P.y[j-1]
				while j < #P.x and not P.rides[j+1] and P.x[j+1]-P.x[j] == dx and P.y[j+1]-P.y[j] == dy do
					j = j + 1
				end
			end
			local X, Y = x0 + (P.x[j] + .5) * cs, y0 + (P.y[j] + .5) * cs
			if P.rides[j] then
				if Safe.segment(job, x, y, x, y) or Safe.segment(job, X, Y, X, Y) then return nil, "unreachable" end
			elseif Safe.segment(job, x, y, X, Y) then return nil, "unreachable" end
			x, y = X, Y
			j = j + 1
			tick()
		end
		if Safe.segment(job, x, y, to.x, to.y) then return nil, "unreachable" end
		P.check, P.from, P.to = job.check, from, to
	end
	local keep = Grid.smooth(st, P, profile, style, mult and mult.danger)
	if #keep == 1 then
		keep[2] = keep[1]
	end
	local points = { { map = map, x = from.x, y = from.y, z = from.z or zOf(grid(st, P.k[keep[1]]), P.n[keep[1]]) } }
	for i = 2, #keep - 1 do
		local j = keep[i]
		points[#points + 1] = {
			map = map,
			x = x0 + (P.x[j] + 0.5) * cs,
			y = y0 + (P.y[j] + 0.5) * cs,
			z = zOf(grid(st, P.k[j]), P.n[j]),
		}
	end
	local endpoint = drawnEnd(map, st, P, goals, to, job, x0, y0, cs, points[#points])
	if endpoint then
		points[#points + 1] = endpoint
	else
		keep[#keep] = nil
		job.reached = points[#points]
	end
	if job.check and not job.reached then
		Safe.joinEnd(st, P, keep, points, true)
		Safe.joinEnd(st, P, keep, points, false)
	end
	if job.check and not Safe.departure(st, P, from, points[2]) then return nil, "unreachable" end
	local wetYards, drawnYards = 0, 0
	for i = 2, #points do
		local p, q = keep[i - 1], keep[i]
		if P.rides and P.rides[q] and q == p + 1 then
			local a, b = points[i-1], points[i]
			if a.x == x0 + (P.x[p]+.5)*cs and a.y == y0 + (P.y[p]+.5)*cs
				and b.x == x0 + (P.x[q]+.5)*cs and b.y == y0 + (P.y[q]+.5)*cs then
				b.rideFrom, b.boarding = a, P.rides[q]
			end
		end
		local wet = q > p and (P.w[q] - P.w[p]) / (q - p) or 0
		local length = sqrt((points[i].x - points[i - 1].x) ^ 2 + (points[i].y - points[i - 1].y) ^ 2)
		wetYards, drawnYards = wetYards + length * wet, drawnYards + length
	end
	points.wet = wetYards

	return finishDraw(st, P, keep, points, drawnYards, job, profile), cost
end










local SKETCH_GAP = 8
local function sketch(map, from, to, waterWalking, profile, job, style, danger)
	local st = State(map)
	if not st then
		return nil, "nodata"
	end
	local sk, gk = locate(st, from.x, from.y), locate(st, to.x, to.y)
	if not sk or not gk then
		return nil, "outside"
	end
	if sk == gk then
		if not job.whole then
			return nil, "cluster"
		end
		return run(map, from, to, waterWalking, false, profile, job, style, danger)
	end
	local ci = edgeFields(st, waterWalking, profile)
	local mult, hmin = weights(st, profile, style, danger)
	local edged = edgeDanger(st, mult)
	local lifts = liftsOf(st, map)
	local C, x0, y0, cs, ny = st.C, st.x0, st.y0, st.cs, st.ny
	local lower = max(0, 1 - 0.5 / cs) * hmin
	local function at(id)
		if id > LIFT_ID then
			local l = lifts[id - LIFT_ID]
			return l.x, l.y
		end
		local k, lc = floor(id / 4096), metadata(st, id)
		return x0 + (floor(k / ny) * C + floor(lc / C) + 0.5) * cs, y0 + ((k % ny) * C + lc % C + 0.5) * cs
	end
	local function octile(ax, ay, bx, by)
		local dx, dy = abs(ax - bx), abs(ay - by)
		return dx > dy and dx + (SQRT2 - 1) * dy or dy + (SQRT2 - 1) * dx
	end
	agen = agen + 1
	local gen = agen
	hn = 0
	local function relax(v, gv, parent)
		if astamp[v] ~= gen or gv < ag[v] then
			ag[v], apar[v], astamp[v] = gv, parent, gen
			local h = 0
			if v ~= GOAL then
				local x, y = at(v)
				h = octile(x, y, to.x, to.y) * lower
			end
			push(gv + h, v)
		end
	end

	local function join(k, x, y, g, parent)
		for _, id in ipairs(nodesOf(st, k)) do
			if aclosed[id] ~= gen then
				local ex, ey = at(id)
				relax(id, g + octile(x, y, ex, ey), parent)
			end
		end
		for _, i in ipairs(lifts.byCluster[k] or {}) do
			local l = lifts[i]
			if aclosed[LIFT_ID + i] ~= gen then
				relax(LIFT_ID + i, g + octile(x, y, l.x, l.y), parent)
			end
		end
	end
	join(sk, from.x, from.y, 0, START)
	local found = false
	while hn > 0 do
		local u = pop()
		if aclosed[u] ~= gen then
			aclosed[u] = gen
			tick()
			if u == GOAL then
				found = true
				break
			end
			local gu = ag[u]
			local ux, uy = at(u)
			local k
			if u > LIFT_ID then
				local l = lifts[u - LIFT_ID]
				k = l.k
				for _, j in ipairs(l.partners) do
					relax(LIFT_ID + j, gu + (l.ride[j] or LIFT_COST), u)
				end
				join(k, ux, uy, gu, u)
			else
				k = floor(u / 4096)
				for _, i in ipairs(lifts.byCluster[k] or {}) do
					local l = lifts[i]
					if aclosed[LIFT_ID + i] ~= gen then
						relax(LIFT_ID + i, gu + octile(ux, uy, l.x, l.y), u)
					end
				end
				nodesOf(st, k)
				local s, pos, n, width = edges(st, u)
				for _ = 1, n do
					local v = edgeTarget(st, s, pos, k)
					if aclosed[v] ~= gen then
						nodesOf(st, floor(v / 4096))
						local c = edgeValue(st, s, pos, ci)
						relax(v, gu + (edged and c * edged(u, v) or c), u)
					end
					pos = pos + width
				end
			end
			if k == gk then
				relax(GOAL, gu + octile(ux, uy, to.x, to.y), u)
			end
		end
	end
	if not found then
		return nil, "unreachable"
	end
	local hops = { GOAL }
	while hops[#hops] ~= START do
		hops[#hops + 1] = apar[hops[#hops]]
	end
	local points = { { map = map, x = from.x, y = from.y, z = from.z } }
	for i = #hops - 1, 2, -1 do
		local id = hops[i]
		local x, y = at(id)
		local last = points[#points]
		if id > LIFT_ID then
			points[#points + 1] = { map = map, x = x, y = y, z = lifts[id - LIFT_ID].z }
		elseif (x - last.x) ^ 2 + (y - last.y) ^ 2 >= SKETCH_GAP * SKETCH_GAP then
			points[#points + 1] = { map = map, x = x, y = y }
		end
	end
	local last = points[#points]
	if #points > 1 and last.z == nil and (to.x - last.x) ^ 2 + (to.y - last.y) ^ 2 < SKETCH_GAP * SKETCH_GAP then
		points[#points] = nil
	end
	points[#points + 1] = { map = map, x = to.x, y = to.y, z = to.z }
	points.coarse = true
	local yards = 0
	for i = 2, #points do
		yards = yards + sqrt((points[i].x - points[i - 1].x) ^ 2 + (points[i].y - points[i - 1].y) ^ 2)
	end
	job.yards = yards
	return points, ag[GOAL]
end



local function runMany(map, from, targets, waterWalking, reverse, job, profile, style, danger)
	runStamp = runStamp + 1
	pin = runStamp
	local costs, yards = job and job.costs or {}, job and job.yards or {}
	local function failed(reason)
		for i = 1, #targets do
			costs[i], yards[i] = false, false
		end
		return costs, reason, yards
	end
	local st = State(map)
	if not st then
		return failed("nodata")
	end
	local sk, sc, reason = pointNode(st, from)
	if not sc then
		return failed(reason)
	end
	if job then
		job.valid, job.sourceCluster, job.sourceNode = true, sk, sc
		for i, point in ipairs(targets) do
			if point.x == from.x and point.y == from.y then
				local k, node = pointNode(st, point)
				if k == sk and node == sc then
					costs[i], yards[i] = 0, 0
					job.revision = job.revision + 1
				end
			end
		end


		if job.progress then
			yield()
		end
	end
	local swim = waterWalking and 1 or st.swim
	local ci, yi = edgeFields(st, waterWalking, profile)
	local mult = weights(st, profile, style, danger)
	local edged = edgeDanger(st, mult)
	local starts, source, _, sourceYards = connectPoint(st, swim, mult, sk, sc, from.z, from.floors, reverse)
	pin = nil
	local clusters, links, dist, dyards, closed, left = {}, {}, {}, {}, {}, #targets
	local lifts = liftsOf(st, map)

	local landed, standsOn = {}, {}
	for i, point in ipairs(targets) do
		local k = locate(st, point.x, point.y)
		if costs[i] ~= nil then
			left = left - 1
		elseif k then
			clusters[k] = clusters[k] or {}
			clusters[k][#clusters[k] + 1] = i
		else
			costs[i], yards[i], left = false, false, left - 1
		end
	end
	hn = 0
	local function relax(id, cost, yd)
		if not dist[id] or cost < dist[id] then
			dist[id], dyards[id] = cost, yd
			push(cost, id)
		end
	end
	local function prepare(k)
		local list = clusters[k]
		if not list then
			return
		end
		clusters[k] = nil
		if lifts.byCluster[k] then
			landed[k] = list
		end

		local keys, values, size = hk, hv, hn
		hk, hv, hn = {}, {}, 0
		local direct, directYards, ends, endYards = {}, {}, {}, {}
		for _, i in ipairs(list) do
			local _, node = pointNode(st, targets[i])
			if node then
				local goals, _
				goals, ends[i], _, endYards[i] = connectPoint(st, swim, mult, k, node, targets[i].z, targets[i].floors, not reverse)
				if landed[k] then
					local nodes = {}
					for g, b in ipairs(goals) do
						nodes[g] = b.node
					end
					standsOn[i] = nodes
				end
				local exact, yd
				if k == sk and not landed[k] then
					exact, yd = pocketWalk(st, k, swim, mult, from, targets[i], starts[1], goals[1], reverse)
				end
				if exact then direct[i], directYards[i], ends[i] = exact, yd, nil end
				for j = 1, (k == sk and not exact and #starts or 0) do
					local a = starts[j]
					for _, b in ipairs(goals) do

						local first, last, tree = a.node, b.node, a.tree
						if reverse then
							first, last, tree = b.node, a.node, b.tree
						end
						local cost, yd
						if first == last then
							cost, yd = 0, 0
						elseif tree and reached(tree, last) then
							cost, yd = Grid.costAt(tree, last), yardsAt(st, tree, last)
						elseif search(st, k, swim, mult, first, trees.R, last) then
							cost, yd = Grid.costAt(trees.R, last), yardsAt(st, trees.R, last)
						end
						if cost and (not direct[i] or cost < direct[i]) then
							direct[i], directYards[i] = cost, yd
						end
					end
				end
			else
				costs[i], yards[i], left = false, false, left - 1
				if job then
					job.revision = job.revision + 1
				end
			end
		end
		hk, hv, hn = keys, values, size
		for i, cost in pairs(direct) do
			relax(-i, cost, directYards[i])
		end
		for i, edges in pairs(ends) do
			local edgeYards = endYards[i]
			for id, cost in pairs(edges) do
				links[id] = links[id] or {}
				local joined = links[id]
				joined[#joined + 1], joined[#joined + 2], joined[#joined + 3] = -i, cost, edgeYards[id]
			end
		end
	end
	prepare(sk)
	for id, cost in pairs(source) do
		relax(id, cost, sourceYards[id])
	end

	for _, i in ipairs(lifts.byCluster[sk] or {}) do
		local land = landingEnds(st, swim, mult, lifts, i)
		for _, a in ipairs(land and starts or {}) do
			local c, yd = within(st, swim, mult, sk, a, land.node)
			if c then
				relax(LIFT_ID + i, c, yd)
			end
		end
	end
	while hn > 0 and left > 0 do

		if job then
			job.radius = hk[1]
		end
		local u = pop()
		if not closed[u] then
			closed[u] = true
			if u < 0 then
				costs[-u], yards[-u], left = dist[u], dyards[u], left - 1
				if job then
					job.revision = job.revision + 1
				end
			elseif u > LIFT_ID then

				local l = lifts[u - LIFT_ID]
				for _, j in ipairs(l.partners) do
					local p = lifts[j]
					relax(LIFT_ID + j, dist[u] + (l.ride[j] or LIFT_COST), dyards[u] + sqrt((p.x - l.x) ^ 2 + (p.y - l.y) ^ 2))
				end
				local land = landingEnds(st, swim, mult, lifts, u - LIFT_ID)
				if land then
					for id, c in pairs(land.edges) do
						if not closed[id] then
							nodesOf(st, floor(id / 4096))
							relax(id, dist[u] + c, dyards[u] + land.yards[id])
						end
					end
					prepare(l.k)
					local from = { node = land.node }
					for _, i in ipairs(landed[l.k] or {}) do
						for _, node in ipairs(not closed[-i] and standsOn[i] or {}) do
							local c, yd = within(st, swim, mult, l.k, from, node)
							if c then
								relax(-i, dist[u] + c, dyards[u] + yd)
							end
						end
					end
				end
			else
				local k = floor(u / 4096)
				prepare(k)
				local ends = links[u]
				for i = 1, ends and #ends or 0, 3 do
					relax(ends[i], dist[u] + ends[i + 1], dyards[u] + ends[i + 2])
				end

				for _, i in ipairs(lifts.byCluster[k] or {}) do
					local land = landingEnds(st, swim, mult, lifts, i)
					local c = land and land.edges[u]
					if c and not closed[LIFT_ID + i] then
						relax(LIFT_ID + i, dist[u] + c, dyards[u] + land.yards[u])
					end
				end
				nodesOf(st, k)
				local s, pos, n, width = edges(st, u)
				for _ = 1, n do
					local v = edgeTarget(st, s, pos, k)
					if not closed[v] then
						if edged then
							nodesOf(st, floor(v / 4096))
						end
						local c = edgeValue(st, s, pos, ci)
						relax(v, dist[u] + (edged and c * edged(u, v) or c), dyards[u] + edgeValue(st, s, pos, yi))
					end
					pos = pos + width
				end
			end
		end
		if job then
			job.radius = hn > 0 and hk[1] or huge
		end
		tick()
		Path.Checkpoint()
	end
	for i = 1, #targets do
		if costs[i] == nil then
			costs[i], yards[i] = false, false
		end
	end
	return costs, nil, yards
end












function Path.LowerBound(map, from, to, style)

	local D = NolvusQuestsPathData and NolvusQuestsPathData[map]

	if not D then
		return 0
	end
	local cs = TILE / D.cells
	local dx, dy = abs(from.x - to.x), abs(from.y - to.y)
	local gap = dx > dy and dx + (SQRT2 - 1) * dy or dy + (SQRT2 - 1) * dx
	local cheapest = Grid.Classed(D) and math.min(Costs.MIN, Costs.Min(style)) or 1
	return max(0, gap - (4 * SNAP + 1) * SQRT2 * cs) * max(0, 1 - 0.5 / cs) * cheapest
end











function Path.ReuseMany(job, point, profile, style, danger, walkLevel)
	if not job or job.walkLevel ~= walkLevel or job.walkLevel ~= nil or job.map ~= point.map or not job.sourceNode or Costs.Profile(job.profile) ~= Costs.Profile(profile)
		or Costs.Style(job.style) ~= Costs.Style(style) then
		return false
	end
	local st = State(job.map)
	if st.classed and st.zoned and select(2, dangerOf(job.danger)) ~= select(2, dangerOf(danger)) then
		return false
	end
	local from = job.from
	if (from.x - point.x) ^ 2 + (from.y - point.y) ^ 2 > 9 or (from.z and point.z and abs(from.z - point.z) > ZTOL) then
		return false
	end
	local k, node = pointNode(st, point)
	return k == job.sourceCluster and node == job.sourceNode
end








function Path.ZoneAt(map, x, y)
	local st = State(map)
	if not st or not st.zoned then
		return nil
	end
	local k, lc = locate(st, x, y)
	return k and zoneAt(st, k, lc) or nil
end










function Path.ZoneTile(map, x, y)
	local st = State(map)
	if not st or not st.zoned then
		return nil
	end
	local k = locate(st, x, y)
	local s = k and Grid.zoneString(st, k)
	if not s then
		return nil
	end
	local side = st.C * st.cs
	return s, 16 * (floor(st.x0 / side + 0.5) + floor(k / st.ny)), 16 * (floor(st.y0 / side + 0.5) + k % st.ny)
end






















local TRAIL_STEP, TRAIL_DETOUR, TRAIL_SLACK = 6, 3, 2
Path.trailRise, Path.trailPad = 1.2, 3
local trailVersion = 0
function Path.SetTrail(map, samples)
	local st = State(map)
	if not st then
		return 0
	end
	if not samples then
		st.trail = nil
		return 0
	end
	local arcs, keys, gaps, gx, gy = {}, {}, 0, nil, nil

	local before = st.trail
	st.trail = nil
	local tree = Tree()
	local C, cs = st.C, st.cs
	local N = C * C
	local memo = st.trailMemo
	if not memo then
		local weak = { __mode = "v" }
		memo = { x = {}, y = {}, h = {}, node = {}, c = setmetatable({}, weak), n = 0, open = {}, on = setmetatable({}, weak), weak = weak }
		st.trailMemo = memo
	end
	local mx, my, mh, mnode, mc, mn = memo.x, memo.y, memo.h, memo.node, memo.c, memo.n
	local openBefore, onBefore = memo.open, memo.on
	local open, on = {}, setmetatable({}, memo.weak)

	local shift = 0
	for j = 1, mn do
		if mx[j] == samples[1] and my[j] == samples[2] then
			shift = j - 1
			break
		end
	end
	local s = 0
	local pk, pn, px, py, pz, pc
	for i = 1, #samples - 2, 3 do
		local x, y, z = samples[i], samples[i + 1], samples[i + 2]
		if z == false then
			z = nil
		end
		local h = z or pz
		local k, lc = locate(st, x, y)
		local c = k and st.cl[k] or nil
		local node
		s = s + 1
		local j = s + shift
		if c and j <= mn and mc[j] == c and mx[j] == x and my[j] == y and mh[j] == (h or false) then
			node = mnode[j] or nil
		elseif c then
			node = snap(st, k, lc, x, y, h)
		end

		mx[s], my[s], mh[s], mnode[s], mc[s] = x, y, h or false, node or false, c
		if node then
			local cell = node < N and node or floorCell(c, node)
			local nz = zOf(c, node)
			if pn and pk == k and pn ~= node and (x - px) ^ 2 + (y - py) ^ 2 <= TRAIL_STEP * TRAIL_STEP
				and abs(nz - pz) <= Path.trailRise * (abs(x - px) + abs(y - py)) + Path.trailPad then
				local dx, dy = floor(cell / C) - floor(pc / C), cell % C - pc % C
				local d = sqrt(dx * dx + dy * dy)
				local key = k .. ":" .. (pn < node and pn .. ":" .. node or node .. ":" .. pn)
				if not keys[key] then
					keys[key] = true
					local gap
					if onBefore[key] == c then
						gap = openBefore[key]
					else
						hn = 0
						gap = not search(st, k, 1, nil, pn, tree, node, nil, nil, false, (TRAIL_DETOUR * d + TRAIL_SLACK) * cs)
					end
					open[key], on[key] = gap, c
					if gap then
						local A = arcs[k] or {}
						arcs[k] = A
						local a, b = A[pn] or {}, A[node] or {}
						A[pn], A[node] = a, b
						a[#a + 1], a[#a + 2] = node, d
						b[#b + 1], b[#b + 2] = pn, d
						gaps = gaps + 1
						keys[#keys + 1] = key
						if not gx then
							gx, gy = (x + px) / 2, (y + py) / 2
						end
					end
				end
			end
			pk, pn, px, py, pz, pc = k, node, x, y, nz, cell
		else
			pn = nil
		end
	end
	memo.n, memo.open, memo.on = s, open, on
	Release(tree)
	if gaps == 0 then
		st.trail = nil
		return 0
	end
	table.sort(keys)
	local sig = table.concat(keys, ",")
	if before and before.sig == sig then
		st.trail = before
	else
		trailVersion = trailVersion + 1
		st.trail = { version = trailVersion, sig = sig, arcs = arcs }
	end
	return gaps, gx, gy
end









function Path.HubAt(map, x, y, profile)
	local D = NolvusQuestsPathData and NolvusQuestsPathData[map]
	profile = Costs.Profile(profile)
	if not (D and D.hubs and profile and x and y) then
		return nil
	end
	for _, hub in ipairs(D.hubs) do
		if hub.side ~= profile and Costs.Profile(hub.side) then
			for _, d in ipairs(hub.disks or {}) do
				local dx, dy = x - d[1], y - d[2]
				if dx * dx + dy * dy <= d[3] * d[3] then
					return hub.id, hub.name
				end
			end
		end
	end
	return nil
end


Path.SURFACE_WATER, Path.SURFACE_INDOOR = 1, 2
local function marks(c, node)
	local kb = byte(c.kind, node + 1)
	local cls = CLS[kb] % 8
	return (VAL[kb] == 2 and 1 or 0) + ((cls == INDOOR or cls == CITY) and 2 or 0)
end
















local function groundOnly(map, x, y, out, areas)
	local h = ns.provenGround(map, x, y, true)
	if h == nil then return 0 end
	out[1], out[-1] = h, 0
	if areas then areas[1] = nil end
	return 1
end
function Path.SurfacesAt(map, x, y, out, areas)
	local st = State(map)
	if not st then
		Grid.dropRead()
		return 0
	end
	local k, lc = locate(st, x, y)
	if not k then
		Grid.dropRead()
		return groundOnly(map, x, y, out, areas)
	end
	local c = st.cl[k]
	if c == nil then
		Grid.wantRead(st, k)
		Path.Prefetch(map, x, y)
		return nil
	end
	if not c then
		Grid.dropRead()
		return groundOnly(map, x, y, out, areas)
	end
	Grid.keepRead(st, k)
	local kind, n = c.kind, 0
	if byte(kind, lc + 1) >= KINDS then
		n = 1
		out[1], out[-1] = zOf(c, lc), marks(c, lc)
		if areas then
			areas[1] = nodeArea(st, k, lc)
		end
	end
	local first, count = floorsOf(c, lc)
	for node = first or 0, (first or 0) + count - 1 do
		if byte(kind, node + 1) >= KINDS then
			n = n + 1
			out[n], out[-n] = zOf(c, node), marks(c, node)
			if areas then
				areas[n] = nodeArea(st, k, node)
			end
		end
	end
	if n == 0 then return groundOnly(map, x, y, out, areas) end
	return n
end




function Path.AreaFormat(map)
	local D = NolvusQuestsPathData and NolvusQuestsPathData[map]
	return D and (D.area ~= nil or (D.packed ~= nil and D.packed.area ~= nil)) and 3 or nil
end





function Path.AreaName(map, id)
	local D = NolvusQuestsPathData and NolvusQuestsPathData[map]
	local name = D and D.areaNames and D.areaNames[id]
	return name ~= "" and name or nil
end





local TRAIL_TILE = 1600 / 3
local TRAIL_CELL = TRAIL_TILE / 128
local TRAIL_ZTOL = 10
local trailTiles = {}

local function trailVarint(s, pos)
	local v, mul = 0, 1
	while true do
		local b = byte(s, pos)
		pos = pos + 1
		if b < 128 then
			return v + b * mul, pos
		end
		v, mul = v + (b - 128) * mul, mul * 128
	end
end

local function trailTile(map, col, row)
	local tiles = trailTiles[map]
	if not tiles then
		tiles = {}
		trailTiles[map] = tiles
	end
	local key = col * 64 + row
	local t = tiles[key]
	if t ~= nil then
		return t
	end
	local src = ns.PathTrails and ns.PathTrails[map]
	local s = src and src[col .. "_" .. row]
	if not s then
		tiles[key] = false
		return false
	end
	t = { first = {}, count = {}, z = {}, w = {} }
	local pos, cell, n, zq = 1, 0, 0, 0
	while pos <= #s do
		local a, q
		a, pos = trailVarint(s, pos)
		q, pos = trailVarint(s, pos)
		local w = a % 4
		cell = cell + (a - w) / 4
		n = n + 1
		zq = zq + (q % 2 == 0 and q / 2 or -(q + 1) / 2)
		t.z[n] = zq / 4
		t.w[n] = w
		if not t.first[cell] then
			t.first[cell], t.count[cell] = n, 0
		end
		t.count[cell] = t.count[cell] + 1
	end
	tiles[key] = t
	return t
end




function Path.HasTrails(map)
	return ns.PathTrails ~= nil and ns.PathTrails[map] ~= nil
end











function Path.TrailFloor(map, x, y, reach, near)
	if not (ns.PathTrails and ns.PathTrails[map]) then
		return nil
	end
	reach = reach or 4
	local ti0 = (32 * TRAIL_TILE - y) / TRAIL_CELL
	local tj0 = (32 * TRAIL_TILE - x) / TRAIL_CELL
	local r = floor(reach / TRAIL_CELL + 0.5)
	local bz, bw, bd, bdz
	for tj = floor(tj0) - r, floor(tj0) + r do
		for ti = floor(ti0) - r, floor(ti0) + r do
			local d = sqrt((ti + 0.5 - ti0) ^ 2 + (tj + 0.5 - tj0) ^ 2) * TRAIL_CELL
			if d <= reach + TRAIL_CELL * 0.5 then
				local col, row = floor(ti / 128), floor(tj / 128)
				local t = trailTile(map, col, row)
				local cell = (tj - row * 128) * 128 + (ti - col * 128)
				local first = t and t.first[cell]
				if first then
					for e = first, first + t.count[cell] - 1 do
						local z, w = t.z[e], t.w[e]
						local dz = near and abs(z - near) or 0
						if dz <= TRAIL_ZTOL and (not bw or w > bw or (w == bw and (d < bd or (d == bd and dz < bdz)))) then
							bz, bw, bd, bdz = z, w, d, dz
						end
					end
				end
			end
		end
	end
	return bz, bw
end


local function heightsAt(st, x, y)
	local k, lc = locate(st, x, y)
	local c = k and grid(st, k)
	if not c then
		return {}
	end
	local kind, out = c.kind, {}
	if byte(kind, lc + 1) >= KINDS then
		out[1] = zOf(c, lc)
	end
	local first, count = floorsOf(c, lc)
	for node = first or 0, (first or 0) + count - 1 do
		if byte(kind, node + 1) >= KINDS then
			out[#out + 1] = zOf(c, node)
		end
	end
	table.sort(out)
	return out
end





local SPAWN_REACH = 8
local function spawnHeight(st, x, y)
	local D = st and st.D
	if not (D and (D.spawn or (D.packed and D.packed.spawn))) then
		return nil
	end
	st.spawns = st.spawns or {}
	local best, bestD
	local C, cs = st.C, st.cs

	local done = {}
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			local gx, gy = floor((x + sx * SPAWN_REACH - st.x0) / cs), floor((y + sy * SPAWN_REACH - st.y0) / cs)
			local k = floor(gx / C) * st.ny + floor(gy / C)
			if gx >= 0 and gy >= 0 and gx < st.GX and gy < st.GY and not done[k] then
				done[k] = true
				local list = st.spawns[k]
				if list == nil then
					local raw = Grid.unpackField(D, "spawn", k + 1)
					list = false
					if raw then
						list = {}
						for v in raw:gmatch("%S+") do
							list[#list + 1] = tonumber(v)
						end
					end
					st.spawns[k] = list
				end
				if list then
					for i = 1, #list - 2, 3 do
						local d = (list[i] - x) ^ 2 + (list[i + 1] - y) ^ 2
						if d <= SPAWN_REACH * SPAWN_REACH and (not bestD or d < bestD) then
							best, bestD = list[i + 2], d
						end
					end
				end
			end
		end
	end
	return best
end








local REACH_TRIES = 6
local function nearby(map, p, try)
	local st = State(map)
	if not st then
		return nil
	end
	local cs, reach, z = st.cs, p.reach, p.z
	local r, cands = math.ceil(reach / cs), {}
	for dx = -r, r do
		for dy = -r, r do
			local d = sqrt(dx * dx + dy * dy) * cs
			if d > 0 and d <= reach then
				local x, y = p.x + dx * cs, p.y + dy * cs
				for _, h in ipairs(heightsAt(st, x, y)) do
					local gap = abs(h - z)
					if gap <= ZTOL then
						cands[#cands + 1] = { x, y, h, d + 2 * gap, #cands }
					end
				end
			end
		end
	end
	table.sort(cands, function(a, b)
		if a[4] ~= b[4] then
			return a[4] < b[4]
		end
		return a[5] < b[5]
	end)
	local tried = {}
	for _, c in ipairs(cands) do
		if #tried >= REACH_TRIES then
			return nil
		end
		local near = false
		for _, t in ipairs(tried) do
			if abs(t[1] - c[1]) <= cs and abs(t[2] - c[2]) <= cs and abs(t[3] - c[3]) <= ZTOL then
				near = true
				break
			end
		end
		if not near then
			tried[#tried + 1] = c
			local q = { x = c[1], y = c[2], z = c[3], map = p.map }
			local a, b, y = try(q)
			if a then
				return q, a, b, y
			end
		end
	end
	return nil
end





local function offLevel(job, z)
	return job.endFloor and abs(job.endFloor - z) > ZTOL
end



local function coarseManyReach(map, from, targets, waterWalking, reverse, job, profile, style, danger)
	local costs, reason, yards = runMany(map, from, targets, waterWalking, reverse, job, profile, style, danger)
	if not (from.reach and from.z) then
		return costs, reason, yards
	end
	local function any(c)
		for i = 1, #targets do
			if type(c[i]) == "number" then
				return true
			end
		end
		return false
	end
	if any(costs) then
		return costs, reason, yards
	end
	local q, c, rr, y = nearby(map, from, function(p)

		if job then
			for i = 1, #targets do
				job.costs[i], job.yards[i] = nil, nil
			end
		end
		local c2, r2, y2 = runMany(map, p, targets, waterWalking, reverse, job, profile, style, danger)
		if any(c2) then
			return c2, r2, y2
		end
	end)
	if not q then
		return costs, reason, yards
	end
	if job then
		job.reached = { x = q.x, y = q.y, z = q.z }
	end
	return c, rr, y
end












local RETRY_SURFACES = 6
local function coarseAny(job)
	local map, from, to = job.map, job.from, job.to
	job.rescued, job.collapsed = nil, nil


	if to.reach and to.z then
		local points, cost = run(map, from, to, job.waterWalking, job.costOnly, job.profile, job, job.style, job.danger)
		if job.collapsed or (points and (job.costOnly or not offLevel(job, to.z))) then
			return points, cost
		end
		local yards, hubs, avoided, reached, endFloor, endMiss = job.yards, job.hubs, job.avoided, job.reached, job.endFloor, job.endMiss
		local q, a, b = nearby(map, to, function(p)
			local a2, b2 = run(map, from, p, job.waterWalking, job.costOnly, job.profile, job, job.style, job.danger)
			if a2 and (job.costOnly or not offLevel(job, to.z)) then
				return a2, b2
			end
		end)
		if q then
			job.reached = job.reached or { x = q.x, y = q.y, z = q.z }
			return a, b
		end
		job.yards, job.hubs, job.avoided, job.reached, job.endFloor, job.endMiss = yards, hubs, avoided, reached, endFloor, endMiss
		return points, cost
	end
	if to.z == nil then
		local sz = spawnHeight(State(map), to.x, to.y)
		if sz then
			local p, c = run(map, from, { x = to.x, y = to.y, z = sz, map = to.map }, job.waterWalking, job.costOnly, job.profile, job, job.style, job.danger)
			if p then
				return p, c
			end
		end
	end
	local points, cost = run(map, from, to, job.waterWalking, job.costOnly, job.profile, job, job.style, job.danger)
	if points or cost ~= "unreachable" or (from.z and to.z) then
		return points, cost
	end
	local st = State(map)
	local function retry(rescue)
		local tries = 0
		for side = 1, 2 do
			local p = side == 1 and from or to
			if p.z == nil then
				local last
				for _, h in ipairs(heightsAt(st, p.x, p.y)) do
					if tries >= RETRY_SURFACES then
						return nil
					end
					if not (rescue and h == last) then
						tries, last = tries + 1, h
						local q = { x = p.x, y = p.y, z = h, map = p.map, rescue = rescue or nil }
						local a, b = run(map, side == 1 and q or from, side == 2 and q or to, job.waterWalking, job.costOnly,
							job.profile, job, job.style, job.danger)
						if a then
							if rescue then
								job.rescued = side == 1 and "start" or "goal"
							end
							return a, b
						end
					end
				end
			end
		end
	end
	local a, b = retry(false)
	if a then
		return a, b
	end
	a, b = retry(true)
	if a then
		return a, b
	end
	return points, cost
end




local function localAnswer(map, from, to, profile, style, danger, solve)
	local points, kind = (solve or ns.provenWalk)(map, from, to)
	if not points then return end
	local st = State(map)
	if not st or #hubsOn(st.D.hubs, points, profile) > 0 then return end
	if not to.z then
		local known = spawnHeight(st, to.x, to.y)
		if known and abs(points[#points].z - known) > 1 then return end
	end
	if not from.z and from.floors and #from.floors > 0 then
		local matched
		for _, z in ipairs(from.floors) do if abs(points[1].z - z) <= 1 then matched = true; break end end
		if not matched then return end
	end
	local active = st.zoned and type(danger) == "table" and next(danger) and danger
	local yards, weighted = 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local multiplier = 1
		if active then

			local side = 100 / 3
			for r = floor(math.min(a.x, b.x) / side), floor(math.max(a.x, b.x) / side) do
				for c = floor(math.min(a.y, b.y) / side), floor(math.max(a.y, b.y) / side) do
					local zone = Path.ZoneAt(map, (r + .5) * side, (c + .5) * side)
					local factor = zone and active[zone]
					if type(factor) == "number" and factor > multiplier then multiplier = factor end
				end
			end
		end
		local distance = sqrt((a.x - b.x)^2 + (a.y - b.y)^2)
		yards, weighted = yards + distance, weighted + distance * multiplier
	end
	local ground = kind == "ground" or kind == "ground-native"
	return points, weighted * Costs.Mult(ground and Costs.CLASS.GENTLE or Costs.CLASS.INDOOR, profile, style), yards, kind
end

local function preferSupported(job, points, cost)
	if job.reached then job.endFloor = job.reached.z end
	local chord = points and not job.reached and not job.endMiss and (job.costOnly or not job.to.z or not offLevel(job, job.to.z))


	local a, b = job.from, job.to
	if chord and not job.costOnly and type(points) == "table" and #points >= 2 and points.wet == 0
		and a.z and b.z and job.yards and (a.x-b.x)^2+(a.y-b.y)^2 <= 20^2 then
		local ordinary = true
		for i=1,#points do if points[i].detail then ordinary=false;break end end
		if ordinary then
			local line, price, length = localAnswer(job.map,a,b,job.profile,job.style,job.danger,ns.astraSurfaceWalk)
			if line and length <= 1.6*job.yards+3 and (not job.check or Safe.line(job, line, a, b)) then
				local clear = true
				for i=2,#line do if not ns.noNewTailVolume(job.map,line[i-1],nil,line[i]) then clear=false;break end end
				if clear then
					line.absoluteDry=true
					job.localWalk,job.yards,job.endFloor="surface-terminal",length,line[#line].z
					recordHubs(job,State(job.map).D.hubs,line,job.report or job.profile)
					return line,price
				end
			end
		end
	end
	if chord and (job.costOnly or type(points) ~= "table" or #points ~= 2 or points.wet ~= 0
		or not job.from.z or not job.to.z or not job.yards or job.yards > 128 or job.yards < 2
		or points[1].detail or points[2].detail) then return points, cost end
	local line, price, yards, kind = localAnswer(job.map, job.from, job.to, job.profile, job.style, job.danger)
	if line and job.check and not Safe.line(job, line, job.from, job.to) then line = nil end
	if chord then



		if not line or #line < 3 or yards > 1.6 * job.yards + 3 then return points, cost end
		local a, b = points[1], points[2]
		local dx, dy = b.x - a.x, b.y - a.y
		local norm, differs = dx * dx + dy * dy, false
		if norm < 1 then return points, cost end
		for i = 2, #line - 1 do
			local p = line[i]
			local t = math.max(0, math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / norm))
			if (a.x + t * dx - p.x)^2 + (a.y + t * dy - p.y)^2 > .55^2
				or abs(a.z + t * (b.z - a.z) - p.z) > .85 then differs = true; break end
		end
		if not differs then return points, cost end
	end


	if not line and type(points) == "table" and #points > 1 and job.reached then
		local last, at = points[#points], job.reached
		if last.z and at.z and abs(last.z - at.z) <= 1
			and (last.x - at.x)^2 + (last.y - at.y)^2 < .01 then
			local tail, extra, distance, evidence = localAnswer(job.map, last, job.to, job.profile, job.style, job.danger)
			if tail and (not job.check or Safe.line(job, tail, last, job.to)) then
				for i = 2, #tail do points[#points + 1] = tail[i] end
				line, price, yards, kind = points, cost + extra, job.yards + distance, "graph+" .. evidence
			end
		end
	end
	if not line then return points, cost end
	job.localWalk, job.yards, job.endFloor, job.reached, job.rescued = kind, yards, line[#line].z, nil, nil
	recordHubs(job, State(job.map).D.hubs, line, job.report or job.profile)
	if job.costOnly then return price end
	return line, price
end

local function runAny(job)
	local line, cost = preferSupported(job, coarseAny(job))


	if not job.check and job.from.z and type(line) == "table" and line[2] then
		local a, b = line[1], line[2]
		if not b.rideFrom and Grid.solidChord(State(job.map), a.x, a.y, a.z, b.x, b.y, b.z) then
			job.yards = nil
			return nil, "unreachable"
		end
	end
	return line, cost
end





local function done(job, solve, ...)
	job.ceilingHit, job.ceilingFloor = solve.ceilingHit, solve.ceilingFloor
	return ...
end

function Safe.find(job)
	local from, to = job.from, job.to
	local why
	if not job.check then why = Safe.setup(job) end
	if not why then why = Safe.segment(job, from.x, from.y, from.x, from.y) or Safe.segment(job, to.x, to.y, to.x, to.y) end
	if why then job.blockedReason = why; return nil, Safe.refusal end


	local solve = { map = job.map, from = from, to = to, waterWalking = job.waterWalking,
		profile = job.profile, report = job.report or job.profile, style = job.style, danger = job.danger,
		walkLevel = job.walkLevel, check = job.check, policy = job.policy, skipReport = job.costOnly, ceiling = job.ceiling }
	repeat
		solve.replan = nil
		solve.endMiss, solve.endFloor, solve.yards, solve.reached, solve.localWalk = nil, nil, nil, nil, nil
		local points, cost = runAny(solve)


		local stop=solve.reached
		if not job.costOnly and not job.coarseOnly and type(stop)=="table" and points and #points>1 then
			local first,last=points[1],points[#points]



			local retreats = from.z and to.z and last.z and abs(from.z - to.z) <= 1 and abs(last.z - to.z) <= 1
				and (last.x - to.x)^2 + (last.y - to.y)^2 >= (from.x - to.x)^2 + (from.y - to.y)^2
			if first.x==from.x and first.y==from.y and (not from.z or (first.z and abs(first.z-from.z)<=1))
				and last.x==stop.x and last.y==stop.y and last.z and stop.z and abs(last.z-stop.z)<=1
				and not retreats and Safe.line(solve,points,from,last) then
				job.reached,job.yards,job.endFloor=stop,solve.yards,solve.endFloor
				job.hubs,job.avoided,job.rescued=solve.hubs,solve.avoided,solve.rescued
				return done(job, solve, points,cost)
			end
		end
		if points and Safe.line(solve, points, from, to) then
			local first, last = points[1], points[#points]


			if first.x == from.x and first.y == from.y and last.x == to.x and last.y == to.y
				and (not from.z or (first.z and abs(first.z-from.z) <= 1))
				and (not to.z or (last.z and abs(last.z-to.z) <= 1)) and not solve.reached
				and (not solve.endMiss or solve.localWalk) then
				job.blockedReason = nil
				job.walkChecked = true
				job.yards, job.localWalk, job.endFloor = solve.yards, solve.localWalk, solve.endFloor
				job.hubs, job.avoided, job.rescued = solve.hubs, solve.avoided, solve.rescued
				if job.costOnly then return done(job, solve, cost) end
				return done(job, solve, points, cost)
			end
		end
		job.blockedReason = solve.blockedReason or job.blockedReason
		if not solve.replan and (solve.filtered or not (solve.blockedReason or solve.ceilingDetour)) then break end
		solve.filtered = true
		solve.vertices = solve.vertices or {}
		tick()
	until false
	return done(job, solve, nil, Safe.refusal)
end





























Path.manyCap = 1000000
Path.manyCeiling = true
function Safe.many(job)
	local why = Safe.setup(job)
	local from = job.from
	why = why or Safe.segment(job, from.x, from.y, from.x, from.y)
	if why then
		job.blockedReason, job.radius = why, huge
		for i = 1, #job.targets do job.costs[i], job.yards[i] = false, false end
		job.revision = job.revision + 1
		return job.costs, Safe.refusal, job.yards
	end




	local order, dist, lead, any = {}, {}, {}, false
	local bound, boundYards
	for i, p in ipairs(job.targets) do
		order[i], dist[i], lead[i] = i, (p.x-from.x)^2 + (p.y-from.y)^2, p.first and 0 or p.bound and 1 or 2
		if p.bound and type(job.costs[i]) == "number" then bound, boundYards = job.costs[i], job.yards[i] or job.costs[i] end
	end
	for i = 1, #job.targets do
		if job.costs[i] then any = true end
	end
	table.sort(order, function(a,b)
		if lead[a] ~= lead[b] then return lead[a] < lead[b] end
		return dist[a] < dist[b] or (dist[a] == dist[b] and a < b)
	end)
	local function search(target, source, ceiling)
		local child = { map = job.map, from = job.reverse and target or source, to = job.reverse and source or target,
			profile = job.profile, report = job.report, walkLevel = job.walkLevel, style = job.style, danger = job.danger,
			waterWalking = job.waterWalking, costOnly = true, check = job.check, policy = job.policy, ceiling = ceiling }
		local cost = Safe.find(child)
		if cost and child.ceilingHit then return search(target, source, nil) end
		return cost, child
	end
	local floors = job.floors

	local function open(i)
		return job.costs[i] == nil and not (floors and floors[i]) and not job.unjoined and not job.capped
	end
	local D = NolvusQuestsPathData and NolvusQuestsPathData[job.map]
	local cheapest = D and Grid.Classed(D) and math.min(Costs.MIN, Costs.Min(job.style)) or 1
	local function beyond(target)
		if not bound or target.first then return false end
		local least = Path.LowerBound(job.map, from, target, job.style)
		return least > bound and least / cheapest > boundYards
	end

	local function twin(n, target)
		if target.floors or target.reach then return nil end
		for k = 1, n - 1 do
			local j = order[k]
			local q = job.targets[j]
			if (job.costs[j] ~= nil or (floors and floors[j])) and q.x == target.x and q.y == target.y and q.z == target.z and not q.floors and not q.reach then return j end
		end
		return nil
	end
	for n, i in ipairs(order) do
		local target = job.targets[i]
		if open(i) and Expansions() >= Path.manyCap then job.capped = true end
		local same = open(i) and twin(n, target)
		if same then
			job.costs[i], job.yards[i] = job.costs[same], job.yards[same]
			if floors and floors[same] then floors[i] = floors[same] end
			job.revision = job.revision + 1
		elseif open(i) and beyond(target) then
			job.pruned = true
		elseif open(i) then
			local ceiling = Path.manyCeiling and bound and not target.first and not target.bound and bound or nil
			local cost, child = search(target, from, ceiling)
			if not cost and child.ceilingHit then

				floors = floors or {}
				job.floors, floors[i], job.pruned = floors, child.ceilingFloor, true
			elseif not cost and from.z and not any and not child.blockedReason and search(target, { x = from.x, y = from.y }) then
				job.unjoined = true
			else
				if child.walkChecked then job.walkChecked = true end
				job.costs[i], job.yards[i] = cost or false, cost and child.yards or false
				if not cost then job.blockedReason = child.blockedReason or job.blockedReason end
				if target.bound and cost then bound, boundYards = cost, child.yards or cost end
			end
			job.revision = job.revision + 1
		end
		if job.costs[i] then any, job.valid = true, true end
		tick()
	end
	job.radius = huge
	if not any and not job.unjoined and not job.capped then return job.costs, Safe.refusal, job.yards end
	return job.costs, nil, job.yards
end

local function runManyReach(map, from, targets, waterWalking, reverse, job, profile, style, danger)
	local costs, reason, yards = coarseManyReach(map, from, targets, waterWalking, reverse, job, profile, style, danger)
	if job and job.reached then return costs, reason, yards end
	for i, target in ipairs(targets) do
		if costs[i] and Grid.verticalGap(from, target) then
			local st = State(map)
			local ka, a = pointNode(st, from)
			local kb, b = pointNode(st, target)
			if a and ka == kb and Grid.missedDeck(st, ka, a, b, from, target, yards[i]) then
				costs[i], yards[i] = false, false

				if job then job.sourceNode = nil end
			end
		end
		if not costs[i] then
			local _, price, distance = localAnswer(map, from, target, profile, style, danger)
			if price then
				costs[i], yards[i], reason = price, distance, nil
				if job then
					job.valid, job.sourceNode, job.revision = true, nil, job.revision + 1
				end
			end
		end
	end
	return costs, reason, yards
end

local function start(job)
	if job.prefetch then
		Grid.prefetch(job.st, job.k)
		local st, k = job.st, job.k
		if st.D.localWalk then
			local side = st.C * st.cs
			ns.provenGround(st.map, st.x0 + (floor(k / st.ny) + .5) * side, st.y0 + (k % st.ny + .5) * side)
		end
		return
	end
	if job.notify then
		local owner = job.owner
		if not owner.cancelled then
			job.notify(job.points, job.cost, owner)
		end
		return
	end
	Expansions(0)
	if job.walkLevel ~= nil then
		if job.targets then return Safe.many(job) end




		if job.coarseOnly then
			local st = State(job.map)
			local sk = st and locate(st, job.from.x, job.from.y)
			if not (sk and job.whole and sk == locate(st, job.to.x, job.to.y)) then
				return sketch(job.map, job.from, job.to, job.waterWalking, job.profile, job, job.style, job.danger)
			end
		end
		return Safe.find(job)
	end
	if job.targets then
		return runManyReach(job.map, job.from, job.targets, job.waterWalking, job.reverse, job, job.profile, job.style, job.danger)
	end
	if job.coarseOnly then
		if job.whole then
			local st = State(job.map)
			if st then
				local k = locate(st, job.from.x, job.from.y)
				if k and k == locate(st, job.to.x, job.to.y) then
					return preferSupported(job, sketch(job.map, job.from, job.to, job.waterWalking, job.profile, job, job.style, job.danger))
				end
			end
		end
		return sketch(job.map, job.from, job.to, job.waterWalking, job.profile, job, job.style, job.danger)
	end
	return runAny(job)
end

local spare
local function scratch(saved)
	local previous = { hk, hv, hn, trees, ag, apar, astamp, aclosed, agen, ay }
	if not saved and spare then
		saved, spare = spare, nil
		saved[3] = 0
	end
	if saved then
		hk, hv, hn, trees = saved[1], saved[2], saved[3], saved[4]
		ag, apar, astamp, aclosed, agen, ay = saved[5], saved[6], saved[7], saved[8], saved[9], saved[10]
	else
		hk, hv, hn = {}, {}, 0
		trees = { S = Tree(), G = Tree(), R = Tree(), B = {} }
		ag, apar, astamp, aclosed, agen, ay = {}, {}, {}, {}, 0, {}
	end
	return previous
end







function Path.FindSync(map, from, to, opts)
	Deadline(huge)
	local waterWalking, profile, style, danger, report, walkLevel = options(opts)
	local job = { map = map, from = from, to = to, waterWalking = waterWalking, profile = profile, style = style, danger = danger,
		report = report, walkLevel = walkLevel }
	local co = coroutine.create(start)
	local saved = scratch()
	local ok, points, cost = coroutine.resume(co, job)
	scratch(saved)
	if not ok then
		error(points)
	end
	return points, cost, Expansions(), job
end












function Path.FindManySync(map, from, targets, opts, reverse)
	Deadline(huge)
	Expansions(0)
	local saved = scratch()
	local waterWalking, profile, style, danger, _, walkLevel = options(opts)
	local costs, reason, yards, floors
	if walkLevel ~= nil then
		local job = { map = map, from = from, targets = targets, waterWalking = waterWalking,
			profile = profile, style = style, danger = danger, reverse = reverse, walkLevel = walkLevel, costs = {}, yards = {}, revision = 0 }
		costs, reason, yards = Safe.many(job)
		floors = job.floors
	else
		costs, reason, yards = runManyReach(map, from, targets, waterWalking, reverse, nil, profile, style, danger)
	end
	scratch(saved)
	return costs, reason, Expansions(), yards, floors
end



ns.PathSearch = {
	start = start,
	options = options,
	scratch = scratch,

	Spare = function(saved)
		spare = saved
		if not saved then
			pool = {}
		end
	end,



	Rest = function()
		pool = {}
	end,
	Release = Release,
}
