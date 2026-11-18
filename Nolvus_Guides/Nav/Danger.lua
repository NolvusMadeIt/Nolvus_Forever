local ADDON, ns = ...
local Nav = ns.Nav

local type, ipairs, sort, concat, pcall = type, ipairs, table.sort, table.concat, pcall
local sqrt, ceil, floor = math.sqrt, math.ceil, math.floor

local DANGEROUS = 4
local FAR_ABOVE = 10
local DANGEROUS_MULT = 3
local FAR_MULT = 20
local STEP = 100

local Danger = {}
Nav.danger = Danger

local levelSeen = 0

function Danger.Level()
	local C = ns.Compat
	local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
	local level = info and type(info.level) == "number" and info.level or nil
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

function Danger.Mult(level, uiMapID)
	local M = ns.Maps
	if type(level) ~= "number" or not uiMapID or not (M and M.GetZoneLevels) then return 1 end
	local lo = M.GetZoneLevels(uiMapID)
	if type(lo) ~= "number" then return 1 end
	if lo > level + FAR_ABOVE then return FAR_MULT end
	if lo >= level + DANGEROUS then return DANGEROUS_MULT end
	return 1
end

local cache, cacheLevel = {}, nil

function Danger.Table(level, startZone, goalZone)
	local M = ns.Maps
	if type(level) ~= "number" or not (M and M.EachZoneLevels) then return nil, "" end
	if cacheLevel ~= level then cache, cacheLevel = {}, level end
	local key = (startZone or 0) .. ":" .. (goalZone or 0)
	local e = cache[key]
	if not e then
		local t, ids = {}, {}
		for id in M.EachZoneLevels() do
			if id ~= startZone and id ~= goalZone then
				local m = Danger.Mult(level, id)
				if m > 1 then t[id], ids[#ids + 1] = m, id end
			end
		end
		sort(ids)
		for i, id in ipairs(ids) do ids[i] = id .. "=" .. t[id] end
		e = { #ids > 0 and t or false, concat(ids, ",") }
		cache[key] = e
	end
	return e[1] or nil, e[2]
end

local CHUNKS = 16 / (1600 / 3)
local MEMO_MAX = 32768
local memo, memoFn, memoSize = {}, nil, 0

local function zoneOf(zoneAt, map, x, y)
	local m = memo[map]
	if not m then
		m = {}
		memo[map] = m
	end
	local key = (floor(x * CHUNKS) + 4096) * 8192 + floor(y * CHUNKS) + 4096
	local z = m[key]
	if z == nil then
		z = zoneAt(map, x, y) or false
		m[key] = z
		memoSize = memoSize + 1
	end
	return z or nil
end

local function along(zoneAt, danger, map, x1, y1, x2, y2)
	local dx, dy = x2 - x1, y2 - y1
	local n = ceil(sqrt(dx * dx + dy * dy) / STEP)
	if n < 1 then return 1 end
	local sum = 0
	for i = 1, n do
		local f = (i - 0.5) / n
		local z = zoneOf(zoneAt, map, x1 + dx * f, y1 + dy * f)
		sum = sum + (z and danger[z] or 1)
	end
	return sum / n
end

function Danger.Along(danger, map, x1, y1, x2, y2)
	local P = Nav.Path
	local zoneAt = P and P.ZoneAt
	if not (danger and zoneAt and map and x1 and y1 and x2 and y2) then return 1 end
	if not known(P, map) then return 1 end
	if zoneAt ~= memoFn or memoSize > MEMO_MAX then memo, memoFn, memoSize = {}, zoneAt, 0 end
	local ok, f = pcall(along, zoneAt, danger, map, x1, y1, x2, y2)
	return ok and type(f) == "number" and f >= 1 and f or 1
end
