local ns = select(2, ...)

local Path = ns.Path
local Grid, Costs = ns.PathGrid, ns.Costs
local tick, Deadline, Expansions, State, surface, grid =
	Grid.tick, Grid.Deadline, Grid.Expansions, Grid.State, Grid.surface, Grid.grid
local cellOf, nodesOf, metadata = Grid.cellOf, Grid.nodesOf, Grid.metadata
local edges, edgeTarget, edgeValue = Grid.edges, Grid.edgeTarget, Grid.edgeValue
local entrance, locate, standing, snap, smooth = Grid.entrance, Grid.locate, Grid.standing, Grid.snap, Grid.smooth
local zOf, floorCell, floorsOf = Grid.zOf, Grid.floorCell, Grid.floorsOf
local KINDS, VAL, CLS, MASK = Grid.KINDS, Grid.VAL, Grid.CLS, Grid.MASK
local byte = string.byte
local zoneAt, chunkDanger, nodeArea = Grid.zoneAt, Grid.chunkDanger, Grid.nodeArea

local TILE, SNAP, ZTOL, DX, DY = Grid.TILE, Grid.SNAP, Grid.ZTOL, Grid.DX, Grid.DY
local RETRIES = 8
local DROP = 30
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
			return opts.waterWalking, nil, opts.style, opts.danger, opts.profile
		end
		return opts.waterWalking, opts.profile, opts.style, opts.danger, opts.profile
	end
	return opts, nil, nil, nil, nil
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

local pool = {}
local function Tree()
	return table.remove(pool) or { g = {}, par = {}, mark = {}, gen = 0, y = {} }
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

local function search(st, k, swim, mult, source, tree, goal, targets, left, back)
	local c = grid(st, k)
	local kind, mv, lm, xo, xs, zs, fl, first = c.kind, c.mv, c.lm, c.xo, c.xs, c.z, c.fl, c.first
	local WM, WS = kindMults(mult), kindSwims(swim)
	local arcTag = back and 255 or 254
	local C, cs = st.C, st.cs
	local unit = 4 * cs
	local hs = cs * (mult and mult.min or 1)
	local N = C * C
	local dz = mult and mult.danger and chunkDanger(st, k, mult.danger)
	local g, par, mark, ys = tree.g, tree.par, tree.mark, mult and tree.y
	tree.gen = tree.gen + 1
	local open = 2 * tree.gen
	local settled = open + 1
	tree.k = k
	local gx, gy = 0, 0
	if goal then
		local cell = goal < N and goal or floorCell(c, goal)
		gx, gy = floor(cell / C), cell % C
	end
	hn = 0
	g[source + 1], par[source + 1], mark[source + 1] = 0, -1, open
	if ys then
		ys[source + 1] = 0
	end
	push(0, source)

	local u, ux, uy, gu, yu
	local function nearest(lc, h)
		local best, gap
		if byte(kind, lc + 1) >= KINDS then
			local a, b = byte(zs, 2 * lc + 1, 2 * lc + 2)
			best, gap = lc, abs((a * 256 + b - 32768) / 2 - h)
		end
		local f1, f2, f3 = byte(first, 3 * lc + 1, 3 * lc + 3)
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
		if v >= N and (dz or goal) then
			local a, b = byte(fl, 2 * (v - N) + 1, 2 * (v - N) + 2)
			cell = a * 256 + b
		end
		if dz then
			gv = gu + length * cs * WM[kb] * WS[kb] * dz[floor(floor(cell / C) * 16 / C) * 16 + floor(cell % C * 16 / C) + 1]
		else
			gv = gu + length * cs * WM[kb] * WS[kb]
		end
		local mk = mark[i]
		if not mk or mk < open or gv < g[i] then
			g[i], par[i] = gv, u
			if not mk or mk < open then
				mark[i] = open
			end
			if ys then
				ys[i] = yu + length * cs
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
		if mark[i] ~= settled then
			mark[i] = settled
			tick()
			if u == goal then
				return true
			end
			if targets and targets[u] then
				left = left - 1
				if left <= 0 then
					return true
				end
			end
			local cell = u < N and u or floorCell(c, u)
			gu, ux, uy = g[i], floor(cell / C), cell % C
			if ys then
				yu = ys[i]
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
			local o1, o2, o3, p1, p2, p3 = byte(xo, 3 * u + 1, 3 * u + 6)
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
		end
	end
	tree.whole = tree.gen
	return goal == nil
end

local function reached(tree, node)
	return tree.mark[node + 1] == 2 * tree.gen + 1
end

local function yardsAt(st, tree, node)
	return st.classed and tree.y[node + 1] or tree.g[node + 1]
end

local function trace(tree, node, out)
	local par = tree.par
	while node >= 0 do
		out[#out + 1] = node
		node = par[node + 1]
	end
	return out
end

local trees = { S = Tree(), G = Tree(), R = Tree() }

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
local function settle(st, swim, mult, tree, k, node, back)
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
	local tries = 0
	local h = zOf(grid(st, k), node)
	local cell = cellOf(st, k, node)
	local lx, ly = floor(cell / C), cell % C
	for r = 1, SNAP do
		for dx = -r, r do
			for dy = -r, r do
				if tries >= RETRIES then
					return node
				end
				local x, y = lx + dx, ly + dy
				local ring = dx == r or dx == -r or dy == r or dy == -r
				if ring and x >= 0 and y >= 0 and x < C and y < C then
					local near = standing(st, k, x * C + y, h)
					local rise = near and zOf(grid(st, k), near) - h
					if near and rise <= ZTOL and rise >= -DROP and not reached(tree, near) then
						tries, node = tries + 1, near
						endpoint(st, swim, mult, tree, k, node, back)
						if connected() then
							return node
						end
					end
				end
			end
		end
	end
	return node
end

local function connections(st, tree, k)
	local edges, yards = {}, {}
	for _, id in ipairs(nodesOf(st, k)) do
		local e = entrance(st, id)
		if e and reached(tree, e) then
			edges[id], yards[id] = tree.g[e + 1], yardsAt(st, tree, e)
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

local ENDTREES, TREE_NODES = 4, 65536
local runStamp, pin = 0, nil
local function connect(st, swim, mult, k, node, back)
	nodesOf(st, k)
	local key = k .. ":" .. node .. ":" .. swim .. ":" .. (mult and mult.tag or "") .. (back and ":b" or "")
	local entry = st.ends[key]
	if not entry then
		local tree = Tree()
		node = settle(st, swim, mult, tree, k, node, back)
		local edges, yards = connections(st, tree, k)
		entry = { node = node, edges = edges, yards = yards, tree = tree }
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
				pool[#pool + 1], gone.tree = gone.tree, nil
			end
		end
		if st.endCount >= (Path.endsMax or 256) then
			st.ends, st.endCount = {}, 0
		end
		st.ends[key], st.endCount = entry, st.endCount + 1
	end
	entry.stamp = pin
	return entry.node, entry.edges, entry.tree, entry.yards, entry
end

local function connectPoint(st, swim, mult, k, node, h, floors, back)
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
			for _, m in ipairs(nodes) do
				if abs(zOf(cl, n) - zOf(cl, m)) <= ZTOL then
					return
				end
			end
			nodes[#nodes + 1] = n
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
	local ends, merged, via, yards = {}, {}, {}, {}
	for _, start in ipairs(nodes) do
		local _, edges, _, edgeYards, entry = connect(st, swim, mult, k, start, back)
		ends[#ends + 1] = entry
		for id, cost in pairs(edges) do
			if not merged[id] or cost < merged[id] then
				merged[id], via[id], yards[id] = cost, ends[#ends], edgeYards[id]
			end
		end
	end
	return ends, merged, via, yards
end

local LIFT_COST = 175
local LIFT_ID = 1073741824
local LIFT_ENDS = 64
local DETOUR, DETOUR_YD = 8, 2000

local function liftsOf(st, map)
	local L = st.lifts
	if L then
		return L
	end
	L = { byCluster = {} }
	local list = type(NolvusNavChokepoints) == "table" and NolvusNavChokepoints[map]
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
			L[i], index[e] = { x = e.wx, y = e.wy, z = e.z, k = k, partners = {} }, i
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
					local pa, pb = L[a].partners, L[b].partners
					pa[#pa + 1], pb[#pb + 1] = b, a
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

local function within(st, swim, mult, k, from, to)
	local tree = from.tree
	if tree and tree.k == k and reached(tree, to) then
		return tree.g[to + 1], yardsAt(st, tree, to)
	end
	if from.node == to then
		return 0, 0
	end
	local keys, values, size = hk, hv, hn
	hk, hv, hn = {}, {}, 0
	local cost, yards
	if search(st, k, swim, mult, from.node, trees.R, to) then
		cost, yards = trees.R.g[to + 1], yardsAt(st, trees.R, to)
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
				local t = enters(points[i - 1], points[i], hub.disks or {})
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
local function run(map, from, to, waterWalking, costOnly, profile, job, style, danger)
	runStamp = runStamp + 1
	pin = runStamp
	local st = State(map)
	if not st then
		return nil, "nodata"
	end
	local swim = waterWalking and 1 or st.swim
	local ci, yi = edgeFields(st, waterWalking, profile)
	local mult, hmin = weights(st, profile, style, danger)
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
	local starts, source, sourceVia, sourceYards = connectPoint(st, swim, mult, sk, sc, from.z, from.floors)
	local goals, target, targetVia, targetYards = connectPoint(st, swim, mult, gk, gc, to.z, to.floors, true)
	local key = table.concat({ sk, sc, gk, gc, swim, from.z and 1 or 0, to.z and 1 or 0, mult and mult.tag or "",
		type(from.floors) == "table" and table.concat(from.floors, ",") or "", type(to.floors) == "table" and table.concat(to.floors, ",") or "" }, ":")
	st.paths = st.paths or {}
	local cached = st.paths[key]
	local hops, cost, yards, directFrom, directTo
	local x0, y0, cs = st.x0, st.y0, st.cs
	local lifts = liftsOf(st, map)
	local liftStart, liftGoal
	if cached then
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
						and (not direct or S.g[b.node + 1] < direct) then
						direct, directYards, directFrom, directTo = S.g[b.node + 1], yardsAt(st, S, b.node), a.node, b.node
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
		if not direct and not shared and #lifts == 0 then
			return nil, "unreachable"
		end

		local function world(id)
			local k, lc = floor(id / 4096), metadata(st, id)
			return x0 + (floor(k / st.ny) * C + floor(lc / C) + 0.5) * cs, y0 + ((k % st.ny) * C + lc % C + 0.5) * cs
		end
		local goalCell = cellOf(st, gk, gc)
		local goalX = x0 + (floor(gk / st.ny) * C + floor(goalCell / C) + 0.5) * cs
		local goalY = y0 + (gk % st.ny * C + goalCell % C + 0.5) * cs
		local lower = max(0, 1 - 0.5 / cs) * hmin
		local function h(id)
			local x, y
			if id > LIFT_ID then
				local l = lifts[id - LIFT_ID]
				x, y = l.x, l.y
			else
				x, y = world(id)
			end
			local dx, dy = abs(x - goalX), abs(y - goalY)
			return (dx > dy and dx + (SQRT2 - 1) * dy or dy + (SQRT2 - 1) * dx) * lower
		end
		agen = agen + 1
		local gen = agen
		hn = 0
		local detour = DETOUR * sqrt((to.x - from.x) ^ 2 + (to.y - from.y) ^ 2) + DETOUR_YD
		local function relax(v, gv, yv, parent)
			if yv and yv > detour then
				return
			end
			if astamp[v] ~= gen or gv < ag[v] then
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
						relax(LIFT_ID + j, gu + LIFT_COST, yu + sqrt((p.x - l.x) ^ 2 + (p.y - l.y) ^ 2), u)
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
						if aclosed[v] ~= gen then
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
			return nil, "unreachable"
		end
		cost, yards = ag[GOAL], ay[GOAL]
		hops = { GOAL }
		while hops[#hops] ~= START do
			hops[#hops + 1] = apar[hops[#hops]]
		end

		if (st.pathCount or 0) >= 16 then
			st.paths, st.pathCount = {}, 0
		end
		st.paths[key] = { hops = hops, cost = cost, yards = yards, directFrom = directFrom, directTo = directTo,
			liftStart = liftStart, liftGoal = liftGoal }
		st.pathCount = (st.pathCount or 0) + 1
	end
	if costOnly then
		job.yards = yards
		return cost
	end

	local P = { x = {}, y = {}, w = {}, k = {}, n = {} }
	local seen = {}
	local function add(k, node)
		local id = k * 1048576 + node
		local at = seen[id]
		if at then
			for j = #P.x, at + 1, -1 do
				seen[P.k[j] * 1048576 + P.n[j]] = nil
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
			if a > LIFT_ID and b > LIFT_ID then
				add(ka, na)
				add(kb, nb)
			elseif search(st, ka, swim, mult, na, R, nb) then
				local nodes = trace(R, nb, {})
				addAll(ka, nodes, #nodes, 1, -1)
			else
				add(ka, na)
				add(kb, nb)
			end
		elseif a == START and b == GOAL then
			search(st, sk, swim, mult, directFrom, S, directTo)
			local nodes = trace(S, directTo, {})
			addAll(sk, nodes, #nodes, 1, -1)
		elseif a == START then
			local start = sourceVia[b]
			local tree = start.tree
			if not tree or not reached(tree, entrance(st, b)) then
				search(st, sk, swim, mult, start.node, S, entrance(st, b))
				tree = S
			end
			local nodes = trace(tree, entrance(st, b), {})
			addAll(sk, nodes, #nodes, 1, -1)
		elseif b == GOAL then
			local goal = targetVia[a]
			local tree = goal.tree
			if not tree or not reached(tree, entrance(st, a)) then
				search(st, gk, swim, mult, goal.node, G, entrance(st, a), nil, nil, true)
				tree = G
			end
			local nodes = trace(tree, entrance(st, a), {})
			addAll(gk, nodes, 1, #nodes, 1)
		else
			local ka, kb = floor(a / 4096), floor(b / 4096)
			local ea, eb = entrance(st, a), entrance(st, b)
			if ka == kb and search(st, ka, swim, mult, ea, R, eb) then
				local nodes = trace(R, eb, {})
				addAll(ka, nodes, #nodes, 1, -1)
			else
				add(ka, ea)
				add(kb, eb)
			end
		end
	end

	local keep = smooth(st, P, profile, style, mult and mult.danger)
	if #keep == 1 then
		keep[2] = keep[1]
	end
	local points = { { map = map, x = from.x, y = from.y, z = from.z } }
	for i = 2, #keep - 1 do
		local j = keep[i]
		points[#points + 1] = {
			map = map,
			x = x0 + (P.x[j] + 0.5) * cs,
			y = y0 + (P.y[j] + 0.5) * cs,
			z = zOf(grid(st, P.k[j]), P.n[j]),
		}
	end
	points[#points + 1] = { map = map, x = to.x, y = to.y, z = to.z }
	local wetYards, drawnYards = 0, 0
	for i = 2, #points do
		local p, q = keep[i - 1], keep[i]
		local wet = q > p and (P.w[q] - P.w[p]) / (q - p) or 0
		local length = sqrt((points[i].x - points[i - 1].x) ^ 2 + (points[i].y - points[i - 1].y) ^ 2)
		wetYards, drawnYards = wetYards + length * wet, drawnYards + length
	end
	points.wet = wetYards
	job.yards, job.hubs = drawnYards, hubsOn(st.D.hubs, points, job.report or profile)
	return points, cost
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
					relax(LIFT_ID + j, gu + LIFT_COST, u)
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
				for _, a in ipairs(k == sk and starts or {}) do
					for _, b in ipairs(goals) do
						local first, last, tree = a.node, b.node, a.tree
						if reverse then
							first, last, tree = b.node, a.node, b.tree
						end
						local cost, yd
						if first == last then
							cost, yd = 0, 0
						elseif tree and reached(tree, last) then
							cost, yd = tree.g[last + 1], yardsAt(st, tree, last)
						elseif search(st, k, swim, mult, first, trees.R, last) then
							cost, yd = trees.R.g[last + 1], yardsAt(st, trees.R, last)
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
					relax(LIFT_ID + j, dist[u] + LIFT_COST, dyards[u] + sqrt((p.x - l.x) ^ 2 + (p.y - l.y) ^ 2))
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
	end
	for i = 1, #targets do
		if costs[i] == nil then
			costs[i], yards[i] = false, false
		end
	end
	return costs, nil, yards
end

function Path.LowerBound(map, from, to, style)
	local D = NolvusPathData and NolvusPathData[map]
	if not D then
		return 0
	end
	local cs = TILE / D.cells
	local dx, dy = abs(from.x - to.x), abs(from.y - to.y)
	local gap = dx > dy and dx + (SQRT2 - 1) * dy or dy + (SQRT2 - 1) * dx
	local cheapest = Grid.Classed(D) and math.min(Costs.MIN, Costs.Min(style)) or 1
	return max(0, gap - (4 * SNAP + 1) * SQRT2 * cs) * max(0, 1 - 0.5 / cs) * cheapest
end

function Path.ReuseMany(job, point, profile, style, danger)
	if not job or job.map ~= point.map or not job.sourceNode or Costs.Profile(job.profile) ~= Costs.Profile(profile)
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

function Path.HubAt(map, x, y, profile)
	local D = NolvusPathData and NolvusPathData[map]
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
local INDOOR, CITY = Costs.CLASS.INDOOR, Costs.CLASS.CITY
local function marks(c, node)
	local kb = byte(c.kind, node + 1)
	local cls = CLS[kb] % 8
	return (VAL[kb] == 2 and 1 or 0) + ((cls == INDOOR or cls == CITY) and 2 or 0)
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
		return 0
	end
	local c = st.cl[k]
	if c == nil then
		Grid.wantRead(st, k)
		Path.Prefetch(map, x, y)
		return nil
	end
	if not c then
		Grid.dropRead()
		return 0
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
	return n
end

function Path.AreaFormat(map)
	local D = NolvusPathData and NolvusPathData[map]
	return D and (D.area ~= nil or (D.packed ~= nil and D.packed.area ~= nil)) and 3 or nil
end

function Path.AreaName(map, id)
	local D = NolvusPathData and NolvusPathData[map]
	local name = D and D.areaNames and D.areaNames[id]
	return name ~= "" and name or nil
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

local RETRY_SURFACES = 6
local function runAny(job)
	local map, from, to = job.map, job.from, job.to
	local points, cost = run(map, from, to, job.waterWalking, job.costOnly, job.profile, job, job.style, job.danger)
	if points or cost ~= "unreachable" or (from.z and to.z) then
		return points, cost
	end
	local st = State(map)
	local tries = 0
	for side = 1, 2 do
		local p = side == 1 and from or to
		if p.z == nil then
			for _, h in ipairs(heightsAt(st, p.x, p.y)) do
				if tries >= RETRY_SURFACES then
					return points, cost
				end
				tries = tries + 1
				local q = { x = p.x, y = p.y, z = h, map = p.map }
				local a, b = run(map, side == 1 and q or from, side == 2 and q or to, job.waterWalking, job.costOnly,
					job.profile, job, job.style, job.danger)
				if a then
					return a, b
				end
			end
		end
	end
	return points, cost
end

local function start(job)
	if job.prefetch then
		Grid.prefetch(job.st, job.k)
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
	if job.targets then
		return runMany(job.map, job.from, job.targets, job.waterWalking, job.reverse, job, job.profile, job.style, job.danger)
	end
	if job.coarseOnly then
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
		trees = { S = Tree(), G = Tree(), R = Tree() }
		ag, apar, astamp, aclosed, agen, ay = {}, {}, {}, {}, 0, {}
	end
	return previous
end

function Path.FindSync(map, from, to, opts)
	Deadline(huge)
	local waterWalking, profile, style, danger, report = options(opts)
	local job = { map = map, from = from, to = to, waterWalking = waterWalking, profile = profile, style = style, danger = danger,
		report = report }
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
	local waterWalking, profile, style, danger = options(opts)
	local costs, reason, yards = runMany(map, from, targets, waterWalking, reverse, nil, profile, style, danger)
	scratch(saved)
	return costs, reason, Expansions(), yards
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
}
