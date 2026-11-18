local ns = select(2, ...)

local Path = {}
ns.Path = Path

Path.budget = 3
Path.clusters = 64
Path.graphKB = 4096
Path.graphRestKB = 4096
Path.cacheKB = 8192
Path.endsMax = 256
Path.clock = debugprofilestop or function()
	return os.clock() * 1000
end

local TILE = 1600 / 3
local SNAP = 6
local ZTOL = 10
local CHECK = 64
local EDGE1, EDGE2 = 7, 14

local byte, floor, sqrt, huge, max, abs = string.byte, math.floor, math.sqrt, math.huge, math.max, math.abs
local yield = coroutine.yield
local Costs = ns.Costs
local Mult = Costs.Mult

local B64 = {}
do
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		B64[byte(alphabet, i)] = i - 1
	end
end

local function num(s, i, width)
	local a, b, c = byte(s, i, i + width - 1)
	local value = B64[a] * 64 + B64[b]
	return width == 2 and value or value * 64 + B64[c]
end

local function b32(s, i)
	local value, scale = 0, 1
	while true do
		local sym = B64[byte(s, i)]
		i = i + 1
		if sym < 32 then
			return value + sym * scale, i
		end
		value, scale = value + (sym - 32) * scale, scale * 32
	end
end

local function unzig(v)
	return v % 2 == 0 and v / 2 or -(v + 1) / 2
end

local deadline, ops, expansions = huge, 0, 0
local clock = function()
	return Path.clock()
end

local function slice()
	if deadline < huge and clock() > deadline then
		yield()
	end
end

Path.Checkpoint = slice

local function tick()
	expansions = expansions + 1
	ops = ops + 1
	if ops >= CHECK then
		ops = 0
		slice()
	end
end

local function Deadline(limit)
	deadline, ops = limit, 0
end

local function Expansions(count)
	expansions = count or expansions
	return expansions
end

local function Data(map)
	return NolvusPathData and NolvusPathData[map]
end

local function Whole(D)
	if type(D.packed) ~= "table" or type(D.counts) ~= "table" then
		return true
	end
	for field, want in pairs(D.counts) do
		local n = 0
		for _ in pairs(D.packed[field] or {}) do
			n = n + 1
		end
		if n ~= want then
			return false
		end
	end
	return true
end

local function EnsurePart(map, D)
	if not D.part or D.partReady then
		return true
	end
	if not Whole(D) then
		if (InCombatLockdown and InCombatLockdown()) or D.partTried then
			return false
		end
		D.partTried = true
		local load = C_AddOns and C_AddOns.LoadAddOn
		if load then
			pcall(load, D.part)
		end
		if not Whole(D) then
			NolvusPathData[map] = nil
			return false
		end
	end
	D.partReady = true
	return true
end

local states = {}

local function unpackField(data, field, key)
	local loose = data[field]
	if loose == nil then
		if not (data.packed and data.packed[field]) then
			return nil
		end
		loose = {}
		data[field] = loose
	end
	if loose[key] or not data.packed then
		return loose[key]
	end
	local blocks = data.packed[field][key]
	if not blocks then
		return nil
	end
	local chunks = {}
	for i, block in ipairs(blocks) do
		slice()
		local compressed = data.blocks == "zlib" and block or C_EncodingUtil.DecodeBase64(block)
		local raw = compressed and C_EncodingUtil.DecompressString(compressed, Enum.CompressionMethod.Zlib)
		if not raw then
			return nil
		end
		chunks[i] = raw
	end
	local raw = table.concat(chunks)
	loose[key] = raw
	return raw
end

local function Classed(D)
	return D.class ~= nil or (D.packed ~= nil and D.packed.class ~= nil)
end

local function State(map)
	local st = states[map]
	if st == nil then
		local D = Data(map)
		if states[map] then
			return states[map]
		end
		if not D or not EnsurePart(map, D) then
			return nil
		end
		local C = D.cells
		st = {
			D = D,
			map = map,
			C = C,
			ny = D.ny,
			GX = D.nx * C,
			GY = D.ny * C,
			x0 = D.cx0 * TILE,
			y0 = D.cy0 * TILE,
			cs = TILE / C,
			swim = D.swim,
			zstep = D.zstep,
			classed = Classed(D),
			zoned = D.zone ~= nil,
			columns = D.format == 5,
			sizes = {},
			used = {},
			decoded = 0,
			cl = {},
			area = {},
			graphUsed = {},
			graphSize = {},
			nodes = {},
			adj = {},
			ends = {},
			endCount = 0,
		}
		states[map] = st
	end
	return st
end

local DX = { [0] = 1, -1, 0, 0, 1, 1, -1, -1 }
local DY = { [0] = 0, 0, 1, -1, 1, -1, 1, -1 }
local OPPOSITE = { [0] = 1, 0, 3, 2, 7, 6, 5, 4 }
local DIRECTION = {}
for d = 0, 7 do
	DIRECTION[(DX[d] + 1) * 3 + DY[d] + 1] = d
end

local char, concat, unpack, min = string.char, table.concat, unpack, math.min
local KINDS = 48
local VAL, CLS = {}, {}
for b = 0, 255 do
	VAL[b], CLS[b] = floor(b / KINDS), b % KINDS
end
local BIT, MASK = {}, {}
for d = 0, 7 do
	BIT[d] = 2 ^ d
end
for mask = 0, 255 do
	local dirs = {}
	for d = 0, 7 do
		if floor(mask / BIT[d]) % 2 == 1 then
			dirs[#dirs + 1] = d
		end
	end
	MASK[mask] = dirs
end
local NODE, ARC, ARC2 = 2 ^ 35, 2 ^ 33, 2 ^ 34

local function zOf(c, node)
	local a, b = byte(c.z, 2 * node + 1, 2 * node + 2)
	return (a * 256 + b - 32768) / 2
end
local function floorCell(c, node)
	local i = 2 * (node - c.N)
	local a, b = byte(c.fl, i + 1, i + 2)
	return a * 256 + b
end
local function floorsOf(c, lc)
	local a, b, d = byte(c.first, 3 * lc + 1, 3 * lc + 3)
	local v = (a * 256 + b) * 256 + d
	if v == 0 then
		return nil, 0
	end
	return floor(v / 64) - 1, v % 64
end

local function surface(st, k, lc, layer, h, c)
	c = c or st.cl[k]
	local kind = c.kind
	if layer == 0 then
		return byte(kind, lc + 1) >= KINDS and lc or nil
	end
	local first, count = floorsOf(c, lc)
	if layer > 0 then
		return layer <= count and first + layer - 1 or nil
	end
	local best, gap
	if byte(kind, lc + 1) >= KINDS then
		best, gap = lc, abs(zOf(c, lc) - h)
	end
	for node = first or 0, (first or 0) + count - 1 do
		local g = abs(zOf(c, node) - h)
		if not gap or g < gap then
			best, gap = node, g
		end
	end
	return best, gap
end

local spare
local function takeScratch()
	local S = spare
	spare = nil
	return S or { v = {}, z = {}, m = {}, at = {}, first = {}, lm = {}, x = {}, cells = {}, buf = {}, xbuf = {}, parts = {}, nx = 0, xmax = 0, np = 0 }
end

local CHUNK = 4096
local function chunk(S, n)
	S.np = S.np + 1
	S.parts[S.np] = char(unpack(S.buf, 1, n))
	slice()
end
local function finish(S)
	local s = concat(S.parts, "", 1, S.np)
	for i = 1, S.np do
		S.parts[i] = nil
	end
	S.np = 0
	return s
end
local function bytes(S, t, first, last)
	S.np = 0
	for i = first, last, CHUNK do
		S.np = S.np + 1
		S.parts[S.np] = char(unpack(t, i, min(last, i + CHUNK - 1)))
		slice()
	end
	return finish(S)
end
local function wide(S, t, first, last, width, bias)
	local buf, n = S.buf, 0
	S.np = 0
	for i = first, last, CHUNK / 4 do
		local j = min(last, i + CHUNK / 4 - 1)
		if width == 3 then
			for e = i, j do
				local v = t[e] + bias
				local lo = v % 256
				local hi = (v - lo) / 256
				local mid = hi % 256
				buf[n + 1], buf[n + 2], buf[n + 3], n = (hi - mid) / 256, mid, lo, n + 3
			end
		else
			for e = i, j do
				local v = t[e] + bias
				local lo = v % 256
				buf[n + 1], buf[n + 2], n = (v - lo) / 256, lo, n + 2
			end
		end
		chunk(S, n)
		n = 0
	end
	return finish(S)
end

local function wide2(S, t, last)
	local buf, n = S.buf, 0
	S.np = 0
	for i = 1, last, CHUNK / 4 do
		for e = i, min(last, i + CHUNK / 4 - 1) do
			local v = t[e] * 2 + 32768
			local lo = v % 256
			buf[n + 1], buf[n + 2], n = (v - lo) / 256, lo, n + 2
		end
		chunk(S, n)
		n = 0
	end
	return finish(S)
end

local function addMove(S, node, payload)
	local nx = S.nx + 1
	S.x[nx], S.nx = node * NODE + payload, nx
end
local function link(S, node, d, layer)
	if layer == -1 then
		local m = S.lm[node + 1]
		if floor(m / BIT[d]) % 2 == 0 then
			S.lm[node + 1] = m + BIT[d]
		end
	else
		addMove(S, node, d + 8 * (layer + 1))
	end
end

local function surfaceS(S, N, T, lc, layer, h)
	local V, Z, AT = S.v, S.z, S.at
	local first = S.first[lc + 1]
	first = first > 0 and first - 1 or nil
	if layer == 0 then
		return V[lc + 1] ~= 0 and lc or nil
	elseif layer > 0 then
		local node = first and first + layer - 1
		return node and node < T and AT[node - N + 1] == lc and node or nil
	end
	local best, gap
	if V[lc + 1] ~= 0 then
		best, gap = lc, abs(Z[lc + 1] - h)
	end
	local node = first
	while node and node < T and AT[node - N + 1] == lc do
		if not gap or abs(Z[node + 1] - h) < gap then
			best, gap = node, abs(Z[node + 1] - h)
		end
		node = node + 1
	end
	return best, gap
end

local function decodeHeights(st, V, Z, s)
	local C, step = st.C, st.zstep
	local pos, rep, delta, last = 1, 0, 0, 0
	for i = 1, C * C do
		if i % 256 == 0 then
			slice()
		end
		if V[i] ~= 0 then
			local a = i - 1
			local pred = (a % C > 0 and V[i - 1] ~= 0 and Z[i - 1] / step) or (a >= C and V[i - C] ~= 0 and Z[i - C] / step) or last
			local v
			if rep > 0 then
				rep, v = rep - 1, pred + delta
			else
				local sym = B64[byte(s, pos)]
				if sym == 47 then
					v, pos = num(s, pos + 1, 2) - 2048, pos + 3
				else
					delta, pos = sym - 23, pos + 1
					while pos <= #s and B64[byte(s, pos)] >= 48 do
						rep, pos = rep + B64[byte(s, pos)] - 47, pos + 1
					end
					v = pred + delta
				end
			end
			last, Z[i] = v, v * step
		end
	end
end

local function floorRows(S, N, s)
	local V, Z, AT, FIRST, LM = S.v, S.z, S.at, S.first, S.lm
	local node, pos = N, 4
	for _ = 1, num(s, 1, 3) do
		local lc, count = num(s, pos, 3), B64[byte(s, pos + 3)]
		pos = pos + 4
		FIRST[lc + 1] = node + 1
		for _ = 1, count do
			if node % 64 == 0 then
				slice()
			end
			V[node + 1], Z[node + 1], AT[node - N + 1] = B64[byte(s, pos)], num(s, pos + 1, 2) - 2048, lc
			LM[node + 1] = num(s, pos + 3, 2) % 256
			pos, node = pos + 5, node + 1
		end
	end
	for i = 1, num(s, pos, 3) do
		if i % 64 == 0 then
			slice()
		end
		link(S, num(s, pos + 3, 3), B64[byte(s, pos + 6)], B64[byte(s, pos + 7)])
		pos = pos + 5
	end
	return node
end

local function floorColumns(S, N, s)
	local V, Z, AT, FIRST, LM = S.v, S.z, S.at, S.first, S.lm
	local n, pos = b32(s, 1)
	local counts, floors = 0, 0
	local cells = S.cells
	local lc = -1
	for i = 1, n do
		if i % 256 == 0 then
			slice()
		end
		local gap
		gap, pos = b32(s, pos)
		lc = lc + gap + 1
		cells[i] = lc
	end
	counts = pos
	for i = 0, n - 1 do
		if i % 1024 == 0 then
			slice()
		end
		floors = floors + B64[byte(s, counts + i)]
	end
	local values = counts + n
	pos = values + floors
	local node, first = N, 0
	for i = 1, n do
		if i % 64 == 0 then
			slice()
		end
		lc = cells[i]
		FIRST[lc + 1] = node + 1
		local below = first
		for j = 1, B64[byte(s, counts + i - 1)] do
			local d
			d, pos = b32(s, pos)
			below = below + unzig(d)
			if j == 1 then
				first = below
			end
			V[node + 1], Z[node + 1], AT[node - N + 1] = B64[byte(s, values + node - N)], below, lc
			node = node + 1
		end
	end
	for f = 0, floors - 1 do
		if f % 256 == 0 then
			slice()
		end
		LM[N + f + 1] = num(s, pos + 2 * f, 2) % 256
	end
	local m
	m, pos = b32(s, pos + 2 * floors)
	local u = 0
	for i = 1, m do
		if i % 256 == 0 then
			slice()
		end
		local d
		d, pos = b32(s, pos)
		u = u + unzig(d)
		cells[i] = u
	end
	for i = 1, m do
		if i % 64 == 0 then
			slice()
		end
		link(S, cells[i], B64[byte(s, pos + i - 1)], B64[byte(s, pos + m + i - 1)])
	end
	return node
end

local function decodeArcs(S, s)
	local n, pos = b32(s, 1)
	local X, e0 = S.x, S.nx
	local a = 0
	for i = 1, n do
		if i % 256 == 0 then
			slice()
		end
		local gap
		gap, pos = b32(s, pos)
		a = a + gap
		X[e0 + i] = a * NODE
	end
	for i = 1, n do
		if i % 256 == 0 then
			slice()
		end
		local d
		d, pos = b32(s, pos)
		X[e0 + i] = X[e0 + i] + X[e0 + i] / NODE + unzig(d)
	end
	for i = 1, n do
		if i % 256 == 0 then
			slice()
		end
		local y
		y, pos = b32(s, pos)
		local v = X[e0 + i]
		local to = v % NODE
		X[e0 + i] = v - to + ARC + to * 65536 + min(y, 65535)
	end
	S.nx = e0 + n
	for e = e0 + 1, e0 + n do
		if e % 256 == 0 then
			slice()
		end
		local v = X[e]
		local p = v % NODE
		local from, rest = (v - p) / NODE, p - ARC
		local y = rest % 65536
		addMove(S, (rest - y) / 65536, ARC2 + from * 65536 + y)
	end
end

local function decodeGrid(st, k)
	Path.decodes = (Path.decodes or 0) + 1
	local s = unpackField(st.D, "grid", k + 1)
	if not s then
		return false
	end
	local height = unpackField(st.D, "height", k + 1)
	if not height then
		return false
	end
	local floors = unpackField(st.D, "floor", k + 1)
	if st.D.packed and st.D.packed.floor[k + 1] and not floors then
		return false
	end
	local classes = st.classed and unpackField(st.D, "class", k + 1)
	if st.classed and st.D.packed and st.D.packed.class and st.D.packed.class[k + 1] and not classes then
		return false
	end
	local arcs = unpackField(st.D, "arc", k + 1)
	local S = takeScratch()
	local V, M, Z, FIRST, LM = S.v, S.m, S.z, S.first, S.lm
	local C = st.C
	local N = C * C
	local n, valueCode, moveCode = 0, 0, 0
	for i = 1, #s do
		if i % 256 == 0 then
			slice()
		end
		local sym = B64[byte(s, i)]
		if sym < 48 then
			valueCode, moveCode = floor(sym / 16), (sym % 16) * 16
			n = n + 1
			V[n], M[n] = valueCode, moveCode
		else
			for _ = 48, sym do
				n = n + 1
				V[n], M[n] = valueCode, moveCode
			end
		end
	end
	for a = N - 1, 0, -1 do
		if a % 256 == 0 then
			slice()
		end
		local i, ly = a + 1, a % C
		local f = M[i] / 16
		if V[i] ~= 0 then
			if a + C < N and V[i + C] ~= 0 and f % 2 == 0 then
				M[i] = M[i] + 1
			end
			if ly < C - 1 and V[i + 1] ~= 0 and f % 4 < 2 then
				M[i] = M[i] + 2
			end
		end
		if a + C < N and V[i] ~= 0 then
			if
				ly < C - 1
				and V[i + C + 1] ~= 0
				and ((M[i] % 2 == 1 and M[i + C] % 4 >= 2) or (M[i] % 4 >= 2 and M[i + 1] % 2 == 1) or f % 8 >= 4)
			then
				M[i] = M[i] + 4
			end
			if
				ly > 0
				and V[i + C - 1] ~= 0
				and (
					(M[i] % 2 == 1 and M[i + C - 1] % 4 >= 2)
					or (V[i - 1] ~= 0 and M[i - 1] % 64 < 32 and M[i - 1] % 32 < 16)
					or f >= 8
				)
			then
				M[i] = M[i] + 8
			end
		end
	end
	decodeHeights(st, V, Z, height)
	for i = 1, N do
		if i % 1024 == 0 then
			slice()
		end
		FIRST[i], LM[i] = 0, 0
	end
	S.nx = 0
	local T = N
	if floors then
		T = (st.columns and floorColumns or floorRows)(S, N, floors)
		if T >= 131072 then
			error("PathGrid: cluster " .. k .. " has more than 131071 nodes")
		end
		local AT, X, explicit = S.at, S.x, S.nx
		for f = N, T - 1 do
			if f % 64 == 0 then
				slice()
			end
			local dirs = MASK[LM[f + 1]]
			if #dirs > 0 then
				local lc = AT[f - N + 1]
				local layer = f - FIRST[lc + 1] + 2
				for e = 1, #dirs do
					local d = dirs[e]
					local tx, ty = floor(lc / C) + DX[d], lc % C + DY[d]
					if tx >= 0 and ty >= 0 and tx < C and ty < C then
						local t = surfaceS(S, N, T, tx * C + ty, -1, Z[f + 1])
						if t and t < N then
							addMove(S, t, OPPOSITE[d] + 8 * (layer + 1))
						end
					end
				end
			end
		end
		for e = 1, explicit do
			if e % 64 == 0 then
				slice()
			end
			local p = X[e] % NODE
			local f = (X[e] - p) / NODE
			if f >= N and f < T then
				local lc = AT[f - N + 1]
				local d = p % 8
				local tx, ty = floor(lc / C) + DX[d], lc % C + DY[d]
				if tx >= 0 and ty >= 0 and tx < C and ty < C then
					local t = surfaceS(S, N, T, tx * C + ty, floor(p / 8) - 1, Z[f + 1])
					if t and t < N then
						addMove(S, t, OPPOSITE[d] + 8 * (f - FIRST[lc + 1] + 3))
					end
				end
			end
		end
	end
	if arcs then
		decodeArcs(S, arcs)
	end
	n = 0
	if classes then
		local value = 0
		for i = 1, #classes do
			if i % 256 == 0 then
				slice()
			end
			local sym = B64[byte(classes, i)]
			local reps = 1
			if sym < 48 then
				value = sym
			else
				reps = sym - 47
			end
			for _ = 1, reps do
				n = n + 1
				if n <= T then
					V[n] = V[n] * KINDS + value
				end
			end
		end
	end
	for i = n + 1, T do
		if i % 1024 == 0 then
			slice()
		end
		V[i] = V[i] * KINDS
	end
	for i = 1, N do
		if i % 1024 == 0 then
			slice()
		end
		if V[i] < KINDS then
			Z[i] = -16384
		end
	end
	local AT = S.at
	for i = 1, N do
		if i % 1024 == 0 then
			slice()
		end
		local f = FIRST[i]
		if f > 0 then
			local count = 0
			while f - 1 + count < T and AT[f - N + count] == i - 1 do
				count = count + 1
			end
			FIRST[i] = f * 64 + min(count, 63)
		end
	end
	local X, nx = S.x, S.nx
	for i = nx + 1, S.xmax do
		X[i] = nil
	end
	S.xmax = nx
	table.sort(X)
	local buf, w, off = S.buf, 0, 0
	local o1, o2, o3 = 0, 0, 0
	local xb, xw = S.xbuf, 0
	local xparts, xnp = S.xparts or {}, 0
	S.xparts, S.np = xparts, 0
	local j, nextNode = 1, nx > 0 and floor(X[1] / NODE) or T
	for node = 0, T do
		buf[w + 1], buf[w + 2], buf[w + 3], w = o1, o2, o3, w + 3
		if w >= CHUNK then
			chunk(S, w)
			w = 0
		end
		if node == nextNode and node < T then
			local before = xw
			while j <= nx do
				local p = X[j] % NODE
				if (X[j] - p) / NODE ~= node then
					break
				end
				if p < 248 then
					xb[xw + 1], xw = p, xw + 1
				elseif p < ARC then
					xb[xw + 1], xb[xw + 2], xb[xw + 3], xw = 248, p % 8, (p - p % 8) / 8, xw + 3
				else
					local tag, rest = p >= ARC2 and 255 or 254, p % ARC
					local y = rest % 65536
					local other = (rest - y) / 65536
					local lo = other % 256
					local hi = (other - lo) / 256
					xb[xw + 1], xb[xw + 2], xb[xw + 3], xb[xw + 4], xb[xw + 5], xb[xw + 6], xw =
						tag, (hi - hi % 256) / 256, hi % 256, lo, (y - y % 256) / 256, y % 256, xw + 6
				end
				j = j + 1
			end
			nextNode = j <= nx and floor(X[j] / NODE) or T
			off = off + xw - before
			o3 = off % 256
			o1 = (off - o3) / 256
			o2 = o1 % 256
			o1 = (o1 - o2) / 256
			if xw >= CHUNK then
				xnp = xnp + 1
				xparts[xnp] = char(unpack(xb, 1, xw))
				xw = 0
			end
		end
	end
	if w > 0 then
		chunk(S, w)
	end
	if xw > 0 then
		xnp = xnp + 1
		xparts[xnp] = char(unpack(xb, 1, xw))
	end
	local xo = finish(S)
	local xstr = concat(xparts, "", 1, xnp)
	for i = 1, xnp do
		xparts[i] = nil
	end
	local c = {
		N = N,
		T = T,
		xs = xstr,
		xo = xo,
		kind = bytes(S, V, 1, T),
		mv = bytes(S, M, 1, N),
		z = wide2(S, Z, T),
		fl = wide(S, S.at, 1, T - N, 2, 0),
		first = wide(S, FIRST, 1, N, 3, 0),
		lm = bytes(S, LM, 1, T),
	}
	c.bytes = #c.kind + #c.mv + #c.z + #c.fl + #c.first + #c.lm + #c.xo + #c.xs + 10 * 25 + 200
	spare = S
	return c
end

local useClock, decodedKB, decodedCount = 0, 0, 0

local function evict(st, oldest)
	decodedKB, decodedCount = decodedKB - st.sizes[oldest], decodedCount - 1
	st.sizes[oldest], st.used[oldest] = nil, nil
	st.cl[oldest], st.area[oldest] = nil, nil
	st.decoded = st.decoded - 1
end

local function trim(st, size)
	while (decodedKB + size > Path.cacheKB and decodedCount >= 4) or st.decoded >= max(Path.clusters, 4) do
		local owner, oldest, age = nil, nil, huge
		for _, candidate in pairs(states) do
			if st.decoded < max(Path.clusters, 4) or candidate == st then
				for k, used in pairs(candidate.used) do
					if used < age then
						owner, oldest, age = candidate, k, used
					end
				end
			end
		end
		if not owner or not oldest then
			break
		end
		evict(owner, oldest)
	end
end

local function grid(st, k)
	local c = st.cl[k]
	if c == nil then
		c = decodeGrid(st, k)
		if st.cl[k] ~= nil then
			return grid(st, k)
		end
		if not c then
			st.cl[k] = false
			return false
		end
		local area = unpackField(st.D, "area", k + 1)
		local size = (c.bytes + (area and #area or 0)) / 1024
		trim(st, size)
		st.cl[k], st.area[k] = c, area or false
		st.sizes[k], st.decoded, decodedKB = size, st.decoded + 1, decodedKB + size
		decodedCount = decodedCount + 1
		if st.D.packed then
			st.D.grid[k + 1], st.D.height[k + 1], st.D.floor[k + 1] = nil, nil, nil
			if st.D.class then
				st.D.class[k + 1] = nil
			end
			if st.D.area then
				st.D.area[k + 1] = nil
			end
			if st.D.arc then
				st.D.arc[k + 1] = nil
			end
		end
	end
	if c then
		useClock = useClock + 1
		st.used[k] = useClock
	end
	return c
end

local reader = {}
local function drop()
	local st, k = reader.st, reader.k
	if st and states[st.map] == st and st.used[k] ~= nil and st.used[k] == reader.use then
		evict(st, k)
	end
	reader.st, reader.k, reader.use, reader.wantSt, reader.wantK = nil, nil, nil, nil, nil
end
local function wantRead(st, k)
	reader.wantSt, reader.wantK = st, k
end
local function keepRead(st, k)
	if reader.st ~= st or reader.k ~= k then
		drop()
		reader.st, reader.k, reader.use = st, k, st.used[k]
	end
	reader.wantSt, reader.wantK = st, k
end
local function prefetch(st, k)
	if grid(st, k) and reader.wantSt == st and reader.wantK == k then
		keepRead(st, k)
	end
end

local function cellOf(st, k, node)
	if node < st.C * st.C then
		return node
	end
	return floorCell(grid(st, k), node)
end

local graphKB, graphClock = 0, 0
local function trimGraphs(limit)
	while graphKB > (limit or Path.graphKB) do
		local owner, oldest, age = nil, nil, huge
		for _, st in pairs(states) do
			for k, used in pairs(st.graphUsed) do
				if used < age then
					owner, oldest, age = st, k, used
				end
			end
		end
		if not owner or not oldest then
			break
		end
		owner.adj[oldest] = nil
		if owner.D.packed then
			owner.D.graph[oldest + 1] = nil
		end
		graphKB = graphKB - owner.graphSize[oldest]
		owner.nodes[oldest], owner.graphUsed[oldest], owner.graphSize[oldest] = nil, nil, nil
	end
end

local function decodeGraph(st, k)
	slice()
	if st.nodes[k] then
		return st.nodes[k]
	end
	trimGraphs()
	local chunks = unpackField(st.D, "graph", k + 1)
	if st.nodes[k] then
		return st.nodes[k]
	end
	local ids = {}
	st.nodes[k] = ids
	if not chunks then
		return ids
	end
	local s = chunks
	local n, pos = num(s, 1, 2), 3
	st.graphSize[k] = (n * 40 + 128 + (st.D.packed and #s or 0)) / 1024
	graphKB = graphKB + st.graphSize[k]
	local adj = {}
	st.adj[k] = adj
	for i = 0, n - 1 do
		ids[i + 1] = k * 4096 + i
	end
	local width = st.classed and EDGE2 or EDGE1
	pos = pos + n * 7
	for i = 1, n do
		adj[i] = pos
		pos = pos + B64[byte(s, 3 + (i - 1) * 7 + 6)] * width
	end
	return ids
end

local function nodesOf(st, k)
	local nodes = st.nodes[k] or decodeGraph(st, k)
	if st.graphSize[k] then
		graphClock = graphClock + 1
		st.graphUsed[k] = graphClock
	end
	return nodes
end

local function metadata(st, id)
	local i = id % 4096
	local a, b, c, d, e, f = byte(st.D.graph[(id - i) / 4096 + 1], 3 + i * 7, 8 + i * 7)
	return (B64[a] * 64 + B64[b]) * 64 + B64[c], B64[d], B64[e] * 64 + B64[f]
end

local function edges(st, id)
	local s = st.D.graph[floor(id / 4096) + 1]
	return s, st.adj[floor(id / 4096)][id % 4096 + 1], B64[byte(s, 9 + (id % 4096) * 7)], st.classed and EDGE2 or EDGE1
end

local function edgeTarget(st, s, pos, k)
	local offset = B64[byte(s, pos)]
	return (k + (floor(offset / 3) - 1) * st.ny + offset % 3 - 1) * 4096 + num(s, pos + 1, 2)
end

local function edgeValue(st, s, pos, i)
	if st.classed then
		if i == 4 then
			return num(s, pos + 12, 2)
		end
		return num(s, pos + 3 * i, 3)
	end
	return num(s, pos + 1 + 2 * i, 2)
end

local function entrance(st, id)
	local k = floor(id / 4096)
	if not st.nodes[k] then
		nodesOf(st, k)
	end
	local cell, layer = metadata(st, id)
	grid(st, k)
	return surface(st, k, cell, layer)
end

local function locate(st, x, y)
	local gx, gy = floor((x - st.x0) / st.cs), floor((y - st.y0) / st.cs)
	if gx < 0 or gy < 0 or gx >= st.GX or gy >= st.GY then
		return nil
	end
	local C = st.C
	return floor(gx / C) * st.ny + floor(gy / C), (gx % C) * C + gy % C
end

local function standing(st, k, lc, h)
	local c = grid(st, k)
	if not c then
		return nil
	end
	if h == nil then
		return byte(c.kind, lc + 1) >= KINDS and lc or nil, 0
	end
	return surface(st, k, lc, -1, h, c)
end

local function snap(st, k, lc, x, y, h)
	local C, cs = st.C, st.cs
	local lx, ly = floor(lc / C), lc % C
	local cx, cy = st.x0 + (floor(k / st.ny) * C + lx + 0.5) * cs, st.y0 + ((k % st.ny) * C + ly + 0.5) * cs
	local best, bestCost, any, anyD
	for r = 0, SNAP do
		if best and (r - 1) * cs > bestCost then
			break
		end
		for dx = -r, r do
			for dy = -r, r do
				local nx, ny = lx + dx, ly + dy
				if (dx == r or dx == -r or dy == r or dy == -r) and nx >= 0 and ny >= 0 and nx < C and ny < C then
					local n, gap = standing(st, k, nx * C + ny, h)
					if n then
						local d = r == 0 and 0 or sqrt((cx + dx * cs - x) ^ 2 + (cy + dy * cs - y) ^ 2)
						if gap <= ZTOL and (not bestCost or d + 2 * gap < bestCost) then
							best, bestCost = n, d + 2 * gap
						end
						if not anyD or d < anyD then
							any, anyD = n, d
						end
					end
				end
			end
		end
	end
	return best or any
end

local function value(st, gx, gy)
	if gx < 0 or gy < 0 or gx >= st.GX or gy >= st.GY then
		return 0
	end
	local C = st.C
	local c = grid(st, floor(gx / C) * st.ny + floor(gy / C))
	return c and VAL[byte(c.kind, (gx % C) * C + gy % C + 1)] or 0
end

local function stepOpen(st, gx, gy, dx, dy, water)
	local ax, ay = gx, gy
	if dx < 0 or dy < 0 then
		ax, ay = gx + dx, gy + dy
	end
	local a, b = value(st, ax, ay), value(st, ax + (dx ~= 0 and 1 or 0), ay + (dy ~= 0 and 1 or 0))
	if a == 0 or b == 0 or (not water and (a == 2 or b == 2)) then
		return false
	end
	local C = st.C
	local f = floor(byte(grid(st, floor(ax / C) * st.ny + floor(ay / C)).mv, (ax % C) * C + ay % C + 1) / 16)
	if dx ~= 0 then
		return f % 2 == 0
	end
	return f % 4 < 2
end

local function diagonalOpen(st, gx, gy, sx, sy, water)
	local b = value(st, gx + sx, gy + sy)
	if b == 0 or (not water and b == 2) then
		return false
	end
	if
		(stepOpen(st, gx, gy, sx, 0, water) and stepOpen(st, gx + sx, gy, 0, sy, water))
		or (stepOpen(st, gx, gy, 0, sy, water) and stepOpen(st, gx, gy + sy, sx, 0, water))
	then
		return true
	end
	local ax, ay, up = gx, gy, sy > 0
	if sx < 0 then
		ax, ay, up = gx + sx, gy + sy, sy < 0
	end
	local a = value(st, ax, ay)
	if a == 0 or (not water and a == 2) then
		return false
	end
	local C = st.C
	local f = floor(byte(grid(st, floor(ax / C) * st.ny + floor(ay / C)).mv, (ax % C) * C + ay % C + 1) / 16)
	if up then
		return f % 8 >= 4
	end
	return f >= 8
end

local function neighbour(st, k, node, gx, gy, dx, dy, water)
	local tx, ty = gx + dx, gy + dy
	if tx < 0 or ty < 0 or tx >= st.GX or ty >= st.GY then
		return nil
	end
	local C = st.C
	local tk, tlc = floor(tx / C) * st.ny + floor(ty / C), (tx % C) * C + ty % C
	if node < C * C then
		local open
		local c = tk == k and grid(st, k)
		local kind = c and c.kind
		if
			c
			and (
				water
				or (
					VAL[byte(kind, node + 1)] ~= 2
					and VAL[byte(kind, tlc + 1)] ~= 2
					and (dx == 0 or dy == 0 or (VAL[byte(kind, node + dx * C + 1)] ~= 2 and VAL[byte(kind, node + dy + 1)] ~= 2))
				)
			)
		then
			local m = byte(c.mv, (dx > 0 or (dx == 0 and dy > 0)) and node + 1 or tlc + 1)
			if dy == 0 then
				open = m % 2 == 1
			elseif dx == 0 then
				open = m % 4 >= 2
			elseif dx == dy then
				open = m % 8 >= 4
			else
				open = m % 16 >= 8
			end
		elseif dx == 0 or dy == 0 then
			open = stepOpen(st, gx, gy, dx, dy, water)
		else
			open = diagonalOpen(st, gx, gy, dx, dy, water)
		end
		if open then
			return tk, tlc
		end
	end
	local c = grid(st, k)
	local here, h, d = VAL[byte(c.kind, node + 1)], zOf(c, node), DIRECTION[(dx + 1) * 3 + dy + 1]
	if floor(byte(c.lm, node + 1) / BIT[d]) % 2 == 1 then
		local tc = grid(st, tk)
		local v = surface(st, tk, tlc, -1, h, tc)
		if v and (water or (here ~= 2 and VAL[byte(tc.kind, v + 1)] ~= 2)) then
			return tk, v
		end
	end
	local o1, o2, o3, p1, p2, p3 = byte(c.xo, 3 * node + 1, 3 * node + 6)
	local a, b, xs = (o1 * 256 + o2) * 256 + o3, (p1 * 256 + p2) * 256 + p3, c.xs
	while a < b do
		local e = byte(xs, a + 1)
		if e >= 254 then
			a = a + 6
		else
			local ed, layer
			if e < 248 then
				ed, layer, a = e % 8, floor(e / 8) - 1, a + 1
			else
				local x1, x2 = byte(xs, a + 2, a + 3)
				ed, layer, a = x1, x2 - 1, a + 3
			end
			if ed == d then
				local tc = grid(st, tk)
				local v = surface(st, tk, tlc, layer, h, tc)
				if v and (water or (here ~= 2 and VAL[byte(tc.kind, v + 1)] ~= 2)) then
					return tk, v
				end
			end
		end
	end
	return nil
end

local function classOf(st, k, node)
	local c = st.cl[k] or grid(st, k)
	return c and CLS[byte(c.kind, node + 1)] or 0
end

local function chunkOf(C, lc)
	return floor(floor(lc / C) * 16 / C) * 16 + floor(lc % C * 16 / C)
end

local function zoneAt(st, k, lc)
	local s = st.D.zone and st.D.zone[k + 1]
	if not s then
		return nil
	end
	local q, i, n, value = chunkOf(st.C, lc), 1, -1, 0
	while i <= #s do
		local a = B64[byte(s, i)]
		if a < 48 then
			value, n, i = a * 64 + B64[byte(s, i + 1)], n + 1, i + 2
		else
			n, i = n + a - 47, i + 1
		end
		if n >= q then
			return value ~= 0 and value or nil
		end
	end
	return nil
end

local function nodeArea(st, k, node)
	local s = st.area[k]
	if not s then
		return 0
	end
	local i, n, value = 1, -1, 0
	while i <= #s do
		local a = B64[byte(s, i)]
		if a < 48 then
			value, n, i = (a * 64 + B64[byte(s, i + 1)]) * 64 + B64[byte(s, i + 2)], n + 1, i + 3
		else
			n, i = n + a - 47, i + 1
		end
		if n >= node then
			return value
		end
	end
	return 0
end

local function chunkDanger(st, k, danger)
	local s = danger and st.D.zone and st.D.zone[k + 1]
	if not s then
		return nil
	end
	local out, any, n, value, i = {}, false, 0, 1, 1
	while i <= #s do
		local a, reps = B64[byte(s, i)], nil
		if a < 48 then
			local m = danger[a * 64 + B64[byte(s, i + 1)]]
			value, any, reps, i = m or 1, any or m ~= nil, 1, i + 2
		else
			reps, i = a - 47, i + 1
		end
		for _ = 1, reps do
			n = n + 1
			out[n] = value
		end
	end
	for q = n + 1, 256 do
		out[q] = 1
	end
	return any and out or nil
end

local function sight(st, P, a, b, water, limit, profile, hb, hostileOK, style, dangerAt)
	local ax, ay, bx, by = P.x[a], P.y[a], P.x[b], P.y[b]
	local k, node = P.k[a], P.n[a]
	local dx, dy = bx - ax, by - ay
	local sx, sy = dx > 0 and 1 or -1, dy > 0 and 1 or -1
	local nx, ny = dx * sx, dy * sy
	local x, y, ix, iy = ax, ay, 0, 0
	while ix < nx or iy < ny do
		tick()
		local d = (1 + 2 * ix) * ny - (1 + 2 * iy) * nx
		local mx, my = 0, 0
		if d == 0 then
			mx, my = sx, sy
		elseif d < 0 then
			mx = sx
		else
			my = sy
		end
		k, node = neighbour(st, k, node, x, y, mx, my, water)
		if not k then
			return false
		end
		if limit then
			local c = classOf(st, k, node)
			local m = Mult(c, profile, style)
			if dangerAt then
				m = m * dangerAt(k, node)
			end
			if m > limit or (hb and not hostileOK and c % (hb + hb) >= hb) then
				return false
			end
		end
		x, y = x + mx, y + my
		ix, iy = ix + mx * sx, iy + my * sy
	end
	return k == P.k[b] and node == P.n[b]
end

local SIGHT_CLUSTERS = 4
local sightK, sightU, sightN = {}, {}, 0
local function sightCluster(st, k)
	for i = 1, sightN do
		if sightK[i] == k then
			return true
		end
	end
	local c = st.cl[k]
	if c == nil or sightN >= SIGHT_CLUSTERS then
		return nil
	end
	if not c then
		return false
	end
	sightN = sightN + 1
	sightK[sightN], sightU[sightN] = k, st.used[k]
	return true
end

local INDOOR_CLASS, CITY_CLASS = Costs.CLASS.INDOOR, Costs.CLASS.CITY

function Path.Sight(map, x1, y1, z1, x2, y2, z2, profile)
	local st = states[map]
	if not (st and x1 and y1 and z1 and x2 and y2) then
		return nil
	end
	local cs, C, ny, GX, GY = st.cs, st.C, st.ny, st.GX, st.GY
	local gx, gy = floor((x1 - st.x0) / cs), floor((y1 - st.y0) / cs)
	local tx, ty = floor((x2 - st.x0) / cs), floor((y2 - st.y0) / cs)
	if gx < 0 or gy < 0 or gx >= GX or gy >= GY or tx < 0 or ty < 0 or tx >= GX or ty >= GY then
		return nil
	end
	sightN = 0
	local clock0 = useClock
	local k = floor(gx / C) * ny + floor(gy / C)
	local clear = sightCluster(st, k)
	local node
	if clear then
		local gap
		node, gap = surface(st, k, (gx % C) * C + gy % C, -1, z1, st.cl[k])
		clear = node ~= nil and gap <= ZTOL
	end
	local hb = profile == "Horde" and Costs.HUB_ALLIANCE or profile == "Alliance" and Costs.HUB_HORDE or nil
	local classed = st.classed
	local dx, dy = tx - gx, ty - gy
	local sx, sy = dx > 0 and 1 or -1, dy > 0 and 1 or -1
	local nx, nyy = dx * sx, dy * sy
	local x, y, ix, iy = gx, gy, 0, 0
	while clear and (ix < nx or iy < nyy) do
		local d = (1 + 2 * ix) * nyy - (1 + 2 * iy) * nx
		local mx, my = 0, 0
		if d == 0 then
			mx, my = sx, sy
		elseif d < 0 then
			mx = sx
		else
			my = sy
		end
		clear = sightCluster(st, floor((x + mx) / C) * ny + floor((y + my) / C))
		if clear and mx ~= 0 and my ~= 0 then
			clear = sightCluster(st, floor((x + mx) / C) * ny + floor(y / C))
			if clear then
				clear = sightCluster(st, floor(x / C) * ny + floor((y + my) / C))
			end
		end
		if clear then
			k, node = neighbour(st, k, node, x, y, mx, my, false)
			if not k then
				clear = false
			elseif classed then
				local cb = CLS[byte(st.cl[k].kind, node + 1)]
				local base = cb % 8
				if base == INDOOR_CLASS or base == CITY_CLASS or (hb and cb % (hb + hb) >= hb) then
					clear = false
				end
			end
		end
		x, y = x + mx, y + my
		ix, iy = ix + mx * sx, iy + my * sy
	end
	if clear and z2 then
		clear = abs(zOf(st.cl[k], node) - z2) <= ZTOL
	end
	for i = 1, sightN do
		st.used[sightK[i]] = sightU[i]
	end
	useClock = clock0
	return clear
end

local function smooth(st, P, profile, style, danger)
	local PX, PY, PW, PK, PN = P.x, P.y, P.w, P.k, P.n
	local n = #PX
	local keep = { 1 }
	for i = 2, n - 1 do
		if PX[i + 1] - PX[i] ~= PX[i] - PX[i - 1] or PY[i + 1] - PY[i] ~= PY[i] - PY[i - 1] or PW[i + 1] ~= PW[i] then
			keep[#keep + 1] = i
		end
	end
	if n > 1 then
		keep[#keep + 1] = n
	end
	local classed = st.classed
	profile = Costs.Profile(profile)
	local hb = profile == "Horde" and Costs.HUB_ALLIANCE or profile == "Alliance" and Costs.HUB_HORDE or nil
	local dangerAt
	if classed and danger then
		local chunks, C = {}, st.C
		dangerAt = function(k, node)
			local z = chunks[k]
			if z == nil then
				z = chunkDanger(st, k, danger) or false
				chunks[k] = z
			end
			return z and z[chunkOf(C, cellOf(st, k, node)) + 1] or 1
		end
	end
	local out, a = { keep[1] }, 1
	while a < #keep do
		local b = a + 1
		local limit, hostile, last
		if classed then
			limit, hostile, last = 0, false, keep[a]
		end
		for j = a + 2, #keep do
			local p, q = keep[a], keep[j]
			if classed then
				for i = last + 1, q do
					local c = classOf(st, PK[i], PN[i])
					local m = Mult(c, profile, style)
					if dangerAt then
						m = m * dangerAt(PK[i], PN[i])
					end
					if m > limit then
						limit = m
					end
					if hb and c % (hb + hb) >= hb then
						hostile = true
					end
				end
				last = q
			end
			if not sight(st, P, p, q, PW[q] - PW[p] > 0, limit, profile, hb, hostile, style, dangerAt) then
				break
			end
			b = j
		end
		out[#out + 1] = keep[b]
		a = b
	end
	return out
end

local function Rest()
	for _, st in pairs(states) do
		if st.D.packed then
			st.D.grid, st.D.height, st.D.floor = {}, {}, {}
			if st.classed then
				st.D.class = {}
			end
		end
	end
	trimGraphs(math.min(Path.graphRestKB or Path.graphKB, Path.graphKB))
end

local function Idle()
	spare = nil
	for _, st in pairs(states) do
		for _, entry in ipairs(st.endTrees or {}) do
			entry.tree = nil
		end
		st.endTrees, st.endNodes = nil, 0
		for k in pairs(st.used) do
			if reader.st == st and reader.k == k then
				reader.use = st.used[k]
			else
				evict(st, k)
			end
		end
	end
	Rest()
end

local function Reset()
	for _, st in pairs(states) do
		if st.D.packed then
			st.D.graph, st.D.grid, st.D.height, st.D.floor = {}, {}, {}, {}
			if st.classed then
				st.D.class = {}
			end
		end
	end
	states = {}
	reader.st, reader.k, reader.use = nil, nil, nil
	decodedKB, decodedCount, graphKB, spare = 0, 0, 0, nil
end

function Path.HasData(map)
	return Data(map) ~= nil
end

function Path.Resident(map)
	local D = Data(map)
	if not D then
		return false
	end
	return not D.part or D.partReady == true or (type(D.packed) == "table" and type(D.packed.grid) == "table" and next(D.packed.grid) ~= nil)
end

function Path.IsLoaded(map)
	local data = Data(map)
	local state = states[map]
	return (state ~= nil and (state.decoded > 0 or next(state.graphUsed) ~= nil))
		or (data ~= nil and data.packed == nil)
end

ns.PathGrid = {
	clock = clock,
	tick = tick,
	Deadline = Deadline,
	Expansions = Expansions,
	State = State,
	Classed = Classed,
	surface = surface,
	zOf = zOf,
	floorCell = floorCell,
	floorsOf = floorsOf,
	KINDS = KINDS,
	VAL = VAL,
	CLS = CLS,
	MASK = MASK,
	grid = grid,
	keepRead = keepRead,
	wantRead = wantRead,
	prefetch = prefetch,
	dropRead = drop,
	cellOf = cellOf,
	chunkOf = chunkOf,
	zoneAt = zoneAt,
	nodeArea = nodeArea,
	chunkDanger = chunkDanger,
	nodesOf = nodesOf,
	metadata = metadata,
	edges = edges,
	edgeTarget = edgeTarget,
	edgeValue = edgeValue,
	entrance = entrance,
	locate = locate,
	standing = standing,
	snap = snap,
	smooth = smooth,
	Rest = Rest,
	Idle = Idle,
	Reset = Reset,
	TILE = TILE,
	SNAP = SNAP,
	ZTOL = ZTOL,
	DX = DX,
	DY = DY,
}
