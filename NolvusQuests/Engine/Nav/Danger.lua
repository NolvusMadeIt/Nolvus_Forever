


































































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav

local type, ipairs, sort, concat, pcall = type, ipairs, table.sort, table.concat, pcall
local sqrt, ceil, floor, byte = math.sqrt, math.ceil, math.floor, string.byte

local DANGEROUS = 4
local FAR_ABOVE = 10
local DANGEROUS_MULT = 3
local FAR_MULT = 20
local STEP = 100
local ROAD_GAP = 20

local Danger = {}
Nav.danger = Danger

local levelSeen = 0

function Danger.Level()
	local C = ns.Compat
	local level = C and C.GetPlayerLevel and C.GetPlayerLevel()
	if levelSeen > (level or 0) then level = levelSeen end
	return level
end




ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	if type(level) == "number" and level > levelSeen then levelSeen = level end
end)




local function known(P, map)
	if not P.Resident or P.Resident(map) then return true end
	local C = ns.Compat
	return C and C.GetPlayerWorldPosition and C.GetPlayerWorldPosition() == map or false
end

function Danger.ZoneAt(map, x, y)
	local P = Nav.Path
	if not (P and P.ZoneAt and map and x and y) or not known(P, map) then return nil end
	local ok, zone = pcall(P.ZoneAt, map, x, y)
	return ok and zone or nil
end


local function lowest(uiMapID)
	local M = ns.Maps
	if not uiMapID or not (M and M.GetZoneLevels) then return nil end
	local min, _, danger = M.GetZoneLevels(uiMapID)
	local lo = type(danger) == "number" and danger or min
	return type(lo) == "number" and lo or nil
end

function Danger.Mult(level, uiMapID)
	local lo = type(level) == "number" and lowest(uiMapID)
	if not lo then return 1 end
	if lo > level + FAR_ABOVE then return FAR_MULT end
	if lo >= level + DANGEROUS then return DANGEROUS_MULT end
	return 1
end

local cache, cacheLevel = {}, nil


local roadOf = setmetatable({}, { __mode = "k" })

function Danger.Table(level, startZone, goalZone)
	local M = ns.Maps
	if type(level) ~= "number" or not (M and M.EachZoneLevels) then return nil, "" end
	if cacheLevel ~= level then cache, cacheLevel = {}, level end
	local key = (startZone or 0) .. ":" .. (goalZone or 0)
	local e = cache[key]
	if not e then
		local t, ids, roads = {}, {}, {}
		for id in M.EachZoneLevels() do
			if id ~= startZone and id ~= goalZone then
				local m = Danger.Mult(level, id)
				if m > 1 then
					t[id], ids[#ids + 1] = m, id
					if m > DANGEROUS_MULT and lowest(id) - level <= ROAD_GAP then roads[id] = DANGEROUS_MULT end
				end
			end
		end
		sort(ids)
		for i, id in ipairs(ids) do ids[i] = id .. "=" .. t[id] end
		e = { #ids > 0 and t or false, concat(ids, ",") }
		if e[1] then roadOf[t] = roads end
		cache[key] = e
	end
	return e[1] or nil, e[2]
end










local CHUNKS = 16 / (1600 / 3)
local MEMO_MAX, TILES_MAX = 32768, 1024
local memo, memoFn, memoSize = {}, nil, 0
local tiles, tilesN = {}, 0

local function zoneOf(zoneAt, map, x, y)
	local m = memo[map]
	if not m then
		m = {}
		memo[map] = m
	end
	local cx, cy = floor(x * CHUNKS), floor(y * CHUNKS)
	local key = (cx + 4096) * 8192 + cy + 4096
	local z = m[key]
	if z == nil then
		local t = tiles[map]
		if not t then
			t = {}
			tiles[map] = t
		end
		local tk = (floor(cx / 16) + 256) * 512 + floor(cy / 16) + 256
		local e = t[tk]
		if e == nil then
			local P = Nav.Path
			local s, cx0, cy0
			if P and P.ZoneTile then s, cx0, cy0 = P.ZoneTile(map, x, y) end
			e = s and { s, cx0, cy0 } or false
			t[tk], tilesN = e, tilesN + 1
		end
		local qx, qy = e and cx - e[2], e and cy - e[3]
		if e and qx >= 0 and qx < 16 and qy >= 0 and qy < 16 then
			local hi, lo = byte(e[1], 2 * (qx * 16 + qy) + 1, 2 * (qx * 16 + qy) + 2)
			z = hi * 256 + lo
			if z == 0 then z = false end
		else
			z = zoneAt(map, x, y) or false
		end
		m[key] = z
		memoSize = memoSize + 1
	end
	return z or nil
end


local function along(zoneAt, danger, map, x1, y1, x2, y2, roads)
	local dx, dy = x2 - x1, y2 - y1
	local n = ceil(sqrt(dx * dx + dy * dy) / STEP)
	if n < 1 then return 1 end
	local sum = 0
	for i = 1, n do
		local f = (i - 0.5) / n
		local z = zoneOf(zoneAt, map, x1 + dx * f, y1 + dy * f)
		local m = z and (roads and roads[z] or danger[z]) or 1
		sum = sum + m
	end
	return sum / n
end

function Danger.Along(danger, map, x1, y1, x2, y2, road)
	local P = Nav.Path
	local zoneAt = P and P.ZoneAt
	if not (danger and zoneAt and map and x1 and y1 and x2 and y2) then return 1 end


	if not known(P, map) then return 1 end
	if zoneAt ~= memoFn or memoSize > MEMO_MAX or tilesN > TILES_MAX then memo, memoFn, memoSize, tiles, tilesN = {}, zoneAt, 0, {}, 0 end
	local ok, f = pcall(along, zoneAt, danger, map, x1, y1, x2, y2, road and roadOf[danger] or nil)
	return ok and type(f) == "number" and f >= 1 and f or 1
end
