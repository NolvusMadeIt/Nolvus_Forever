-- From Nolvus 2.x (Gear). Runs on the small 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy

local DB = {}
ns.ItemDB = DB

local DATA_ADDON = "Nolvus_ItemDB"

local type, tonumber, pcall, pairs = type, tonumber, pcall, pairs
local floor = math.floor

local raw, meta
local parsed = {}
local tried = false

local UNTOKEN = { mpr = "mp5", hpr = "hp5" }

function DB.Register(m, items)
	if type(items) ~= "table" then return end
	if raw then
		for id, s in pairs(items) do raw[id] = s end
	else
		raw = items
	end
	meta = type(m) == "table" and m or meta
	for id in pairs(parsed) do parsed[id] = nil end
	if ns.Fire then ns.Fire("ITEMDB_LOADED", meta) end
end

function DB.IsLoaded()
	return raw ~= nil
end

function DB.Meta()
	return meta
end

function DB.Load()
	if raw then return true end
	if tried then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	tried = true
	-- Data\ItemDB inside this addon (was the separate Nolvus_ItemDB addon in 2.x).
	for _, key in ipairs({ "itemdb_items", "itemdb_forever" }) do
		local fn = NG.Lazy and NG.Lazy[key]
		if fn then
			NG.Lazy[key] = nil
			pcall(fn, DB)
		end
	end
	return raw ~= nil
end

local function parse(id, s)
	local inv, ilvl, req, quality, class, sub = s:match("^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+)")
	if not inv then return false end
	local rec = {
		id = id,
		inv = tonumber(inv), ilvl = tonumber(ilvl), req = tonumber(req), quality = tonumber(quality),
		class = tonumber(class), subclass = tonumber(sub),
		allow = 0, unique = false,
		stats = {},
	}
	local dmin, dmax, speed
	for key, n in s:gmatch("(%a+)(%-?%d+)") do
		n = tonumber(n)
		if key == "dmin" then dmin = n
		elseif key == "dmax" then dmax = n
		elseif key == "speed" then speed = n
		elseif key == "cls" then rec.allow = n
		elseif key == "uniq" then rec.unique = n == 1
		else rec.stats[UNTOKEN[key] or key] = n end
	end
	if dmin and dmax and speed and speed > 0 then
		rec.speed = speed
		rec.stats.dps = floor((dmin + dmax) / 2 / (speed / 1000) * 10 + 0.5) / 10
	end
	return rec
end

function DB.Get(id)
	id = tonumber(id)
	if not id then return nil end
	if not raw then
		DB.Load()
		if not raw then return nil end
	end
	local rec = parsed[id]
	if rec == nil then
		local s = raw[id]
		rec = type(s) == "string" and parse(id, s) or false
		parsed[id] = rec
	end
	return rec or nil
end

---------------------------------------------------------------------------
-- Leveling sources (Forever.lua)
---------------------------------------------------------------------------

local lev, levMeta
local srcCache, questCache = {}, {}

function DB.RegisterLeveling(m, data)
	if type(data) ~= "table" then return end
	lev, levMeta = data, type(m) == "table" and m or nil
	srcCache, questCache = {}, {}
	if ns.Fire then ns.Fire("ITEMDB_LOADED", meta) end
end

ns.On("NAMES_LOADED", function() srcCache, questCache = {}, {} end)
ns.On("NAME_LEARNED", function(kind) if kind == "npc" then srcCache = {} end end)

local function leveling()
	if not lev then DB.Load() end
	return lev
end

function DB.LevelingMeta()
	leveling()
	return levMeta
end

function DB.ItemName(id)
	id = tonumber(id)
	local d = leveling()
	return ns.Names.Item(id) or (d and d.names and d.names[id]) or nil
end

local function zoneName(d, zone)
	if not zone or zone == 0 then return nil end
	return ns.Names.Area(zone) or (d.zones and d.zones[zone]) or nil
end

local function parseQuest(d, id, s)
	local head, choices, items, name = s:match("^([^|]*)|([^|]*)|([^|]*)|(.*)$")
	if not head then return false end
	local level, req, side, zone, race, class, dungeon = head:match("^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+) (%d+)$")
	if not level then return false end
	local q = {
		id = id, name = ns.Names.Quest(id) or (name ~= "" and name or nil),
		level = tonumber(level), req = tonumber(req), side = tonumber(side), zone = tonumber(zone),
		reqRace = tonumber(race), reqClass = tonumber(class), dungeon = dungeon == "1",
		choices = {}, items = {},
	}
	q.zoneName = zoneName(d, q.zone)
	for n in choices:gmatch("%d+") do q.choices[#q.choices + 1] = tonumber(n) end
	for n in items:gmatch("%d+") do q.items[#q.items + 1] = tonumber(n) end
	return q
end

function DB.Quest(id)
	id = tonumber(id)
	local d = leveling()
	if not (id and d and d.quests) then return nil end
	local q = questCache[id]
	if q == nil then
		local s = d.quests[id]
		q = type(s) == "string" and parseQuest(d, id, s) or false
		questCache[id] = q
	end
	return q or nil
end

function DB.Sources(id)
	id = tonumber(id)
	local d = leveling()
	if not (id and d and d.src) then return nil end
	local list = srcCache[id]
	if list == nil then
		local s = d.src[id]
		list = false
		if type(s) == "string" then
			list = {}
			for tok in s:gmatch("%S+") do
				local q = tok:match("^q(%d+)$")
				if q then
					q = tonumber(q)
					local info = DB.Quest(q)
					list[#list + 1] = {
						kind = "quest", quest = q, name = info and info.name, level = info and info.level, req = info and info.req,
						side = info and info.side, zone = info and info.zone, zoneName = info and info.zoneName, dungeon = info and info.dungeon,
					}
				else
					local npc, pct, zone = tok:match("^d(%d+)x(%d+)z(%d+)$")
					if npc then
						npc, zone = tonumber(npc), tonumber(zone)
						list[#list + 1] = { kind = "drop", npc = npc, npcName = ns.Names.Npc(npc) or (d.npcs and d.npcs[npc]), pct = tonumber(pct) / 10, zone = zone, zoneName = zoneName(d, zone) }
					else
						local spell, prof, skill = tok:match("^c(%d+)p(%d+)s(%d+)$")
						if spell then
							list[#list + 1] = { kind = "craft", spell = tonumber(spell), profession = d.professions and d.professions[tonumber(prof)], skill = tonumber(skill) }
						end
					end
				end
			end
		end
		srcCache[id] = list
	end
	return list or nil
end
