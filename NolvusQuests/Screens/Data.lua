-- Nolvus Guides: what the 3.0 screens (Lookup, Dungeons, Collections, Studio Writer) read about
-- quests, NPCs, objects and items. Backed only by our own NGForeverDB data in Data\QuestDB and
-- Data\WorldData (no Questie codex). Records stay packed text; nothing is decoded until a page asks.
-- It answers the 2.x ns.Codex and ns.Lookup calls the ported 2.x screens make.
local _, NG = ...
local ns = NG.Legacy

local type, pairs, ipairs, tonumber, format, floor = type, pairs, ipairs, tonumber, string.format, math.floor

local function rec(kind, id) return NG.QuestDBRecord and NG.QuestDBRecord(kind, tonumber(id)) or nil end
local function list(v)
	if type(v) == "table" then return v end
	if v ~= nil then return { v } end
	return {}
end

local function zoneName(map)
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or (map and ("Map " .. map)) or ""
end
NG.ZoneName = zoneName

-- Spawns of an npc (ref > 0) or object (ref < 0): { map, x, y } with x, y 0-100.
local function spawnsOf(ref, limit)
	local r = ref > 0 and rec("npcs", ref) or rec("objects", -ref)
	local out = {}
	if not r then return out, nil end
	local i, n = 2, #r
	while i + 2 <= n do
		local m, count = r[i], r[i + 2] or 0
		local j = i + 3
		for _ = 1, count do
			if r[j] and r[j + 1] and (not limit or #out < limit) then out[#out + 1] = { map = m, x = r[j], y = r[j + 1] } end
			j = j + 3
		end
		i = j
	end
	return out, r[1]
end
NG.SpawnsOf = spawnsOf

-- The spawn nearest the player when it is on the player's map, else the first one.
local function bestSpawn(ref)
	local sp, name = spawnsOf(ref, 60)
	local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if here then
		for _, s in ipairs(sp) do if s.map == here then return s, name end end
	end
	return sp[1], name
end
NG.BestSpawn = bestSpawn

---------------------------------------------------------------------------
-- Name search over the packed text (used by Lookup; capped, on demand)
---------------------------------------------------------------------------
local KINDS = { quests = "quest", npcs = "npc", objects = "object", items = "item" }
function NG.DBSearch(kind, query, cap, fn)
	local chunks = NG.QuestDBChunks and NG.QuestDBChunks[kind]
	if not chunks or not query or query == "" then return 0 end
	local q, n = query:lower(), 0
	local id = tonumber(query)
	for _, ch in ipairs(chunks) do
		for sid, name in ch.text:gmatch("\n(%d+)\t'([^;\n]*)") do
			local num = tonumber(sid)
			if num == id or name:lower():find(q, 1, true) then
				n = n + 1
				fn(num, name)
				if n >= cap then return n end
			end
		end
	end
	return n
end

local function eachId(kind, fn)
	local chunks = NG.QuestDBChunks and NG.QuestDBChunks[kind]
	for _, ch in ipairs(chunks or {}) do
		for sid, name in ch.text:gmatch("\n(%d+)\t'([^;\n]*)") do
			if fn(tonumber(sid), name) == false then return end
		end
	end
end

---------------------------------------------------------------------------
-- ns.Codex: the 2.x record shapes, from NGForeverDB
---------------------------------------------------------------------------
local C = {}
ns.Codex = C
local OBJ_KIND = { "kill", "item", "object", "event" }
local FACTION = { "A", "H" }

function C.IsLoaded() return NG.QuestDBChunks ~= nil end
function C.IsLoading() return false end
function C.Load() return NG.QuestDBChunks ~= nil end
function C.Meta() return { source = "NGForeverDB" } end
function C.Index() return nil end
function C.Instance() return nil end
function C.Zone(id) return id and { id = id, name = zoneName(id) } or nil end
function C.Faction(id)
	local name = id and GetFactionInfoByID and select(1, GetFactionInfoByID(id))
	if type(name) == "string" and not (issecretvalue and issecretvalue(name)) then return { id = id, name = name } end
	return nil
end
function C.Spell(id)
	local info = id and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
	return info and { id = id, name = info.name } or nil
end

function C.Quest(id)
	local r = rec("quests", id)
	if not r then return nil end
	local q = { id = id, title = r[1], level = r[2], minLevel = r[3], races = r[4], classes = r[5],
		faction = FACTION[r[6] or 0], start = { npc = {}, object = {}, item = list(r[9]) },
		["end"] = { npc = {}, object = {} }, pre = list(r[10]), preAll = list(r[17]), zone = r[13], objectives = {} }
	for _, ref in ipairs(list(r[7])) do
		if ref > 0 then q.start.npc[#q.start.npc + 1] = ref else q.start.object[#q.start.object + 1] = -ref end
	end
	for _, ref in ipairs(list(r[8])) do
		if ref > 0 then q["end"].npc[#q["end"].npc + 1] = ref else q["end"].object[#q["end"].object + 1] = -ref end
	end
	local obj = type(r[12]) == "table" and r[12] or {}
	for i = 1, #obj, 3 do
		local kind, oid = OBJ_KIND[obj[i]], obj[i + 1]
		local text
		if kind == "kill" then text = C.Name("npc", oid)
		elseif kind == "item" then text = C.Name("item", oid)
		elseif kind == "object" then text = C.Name("object", oid) end
		q.objectives[#q.objectives + 1] = { type = kind, id = kind ~= "event" and oid or nil, count = obj[i + 2], text = text }
	end
	return q
end

local function entity(ref, id)
	local sp, name = spawnsOf(ref)
	if not name then return nil end
	return { id = id, name = name, spawns = sp, roles = {}, loot = {} }
end
function C.Npc(id) return id and entity(id, id) or nil end
function C.Object(id) return id and entity(-id, id) or nil end

-- Item: who drops it, which object holds it, who sells it, which recipe makes it.
function C.Item(id)
	local r = rec("items", id)
	local name = r and r[1] or (ns.Names.Item(id))
	if not name then return nil end
	local out = { id = id, name = name, kind = "item", sources = {} }
	if r then
		local n = r[2] or 0
		for k = 1, n do out.sources[#out.sources + 1] = { type = "drop", npc = r[1 + 2 * k], chance = r[2 + 2 * k] } end
		local i = 3 + 2 * n
		local no = r[i] or 0
		for k = 1, no do out.sources[#out.sources + 1] = { type = "object", object = r[i + 2 * k - 1], chance = r[i + 2 * k] } end
		for j = i + 2 * no + 1, #r do
			if type(r[j]) == "number" and r[j] > 0 then out.sources[#out.sources + 1] = { type = "vendor", npc = r[j] } end
		end
	end
	local S = NG.ServicesData and NG:ServicesData()
	if S and S.recipes then
		for spell, rc in pairs(S.recipes) do
			if rc.item == id then out.sources[#out.sources + 1] = { type = "craft", spell = spell, skillLine = rc.skillLine, skill = rc.orange, profession = rc.skill } end
		end
	end
	return out
end

function C.Name(kind, id)
	if not id then return nil end
	if kind == "quest" then local r = rec("quests", id) return r and r[1] end
	if kind == "npc" then local r = rec("npcs", id) return r and r[1] end
	if kind == "object" then local r = rec("objects", id) return r and r[1] end
	if kind == "item" then local r = rec("items", id) return (r and r[1]) or ns.Names.Item(id) end
	if kind == "zone" then return zoneName(id) end
	if kind == "spell" then local s = C.Spell(id) return s and s.name end
	return nil
end

function C.FollowUps(id)
	local out = {}
	eachId("quests", function(qid)
		local r = rec("quests", qid)
		for _, p in ipairs(list(r and r[10])) do if p == id then out[#out + 1] = qid end end
	end)
	return out
end

-- Each(kind, fn(id, name)): quests, npcs, objects and items we have. Mounts and pets have
-- no list in NGForeverDB, so the Collections page reads those from the game's journals.
local EACH = { quest = "quests", npc = "npcs", object = "objects", item = "items" }
function C.Each(kind, fn)
	local k = EACH[kind]
	if k then eachId(k, fn) end
end
function C.Loot() return {} end
function C.WithRole() return {} end

---------------------------------------------------------------------------
-- ns.Lookup: where to get an item (Collections and the Lookup page)
---------------------------------------------------------------------------
local Lk = ns.Lookup or {}
ns.Lookup = Lk

local function sourceRow(src)
	local ref, label
	if src.type == "drop" then
		ref = src.npc
		label = format("Drops from %s%s", C.Name("npc", src.npc) or ("NPC " .. src.npc), src.chance and format(" (%s%%)", src.chance) or "")
	elseif src.type == "object" then
		ref = -src.object
		label = format("Found in %s%s", C.Name("object", src.object) or ("object " .. src.object), src.chance and format(" (%s%%)", src.chance) or "")
	elseif src.type == "vendor" then
		ref = src.npc
		label = format("Sold by %s", C.Name("npc", src.npc) or ("NPC " .. src.npc))
	elseif src.type == "craft" then
		label = format("Made with %s%s", src.profession or "a profession", src.skill and format(" (%d)", src.skill) or "")
	end
	local row = { label = label, type = src.type, available = true, src = src }
	if ref then
		local s = bestSpawn(ref)
		if s then
			row.map, row.x, row.y, row.detail, row.guideable = s.map, s.x, s.y, zoneName(s.map), true
			row.title = ref > 0 and C.Name("npc", ref) or C.Name("object", -ref)
		end
	end
	return row
end

function Lk.Sources(kind, id)
	local item = C.Item(id)
	local out = {}
	if not item then return out end
	for _, s in ipairs(item.sources) do
		local row = sourceRow(s)
		if row.label then out[#out + 1] = row end
	end
	-- vendors first, then the most likely drops
	table.sort(out, function(a, b)
		local pa = a.type == "vendor" and 0 or a.type == "craft" and 1 or 2
		local pb = b.type == "vendor" and 0 or b.type == "craft" and 1 or 2
		if pa ~= pb then return pa < pb end
		return (a.src.chance or 0) > (b.src.chance or 0)
	end)
	return out
end

function Lk.BestSource(rows)
	for _, r in ipairs(rows or {}) do if r.guideable then return r end end
	return nil
end

-- "Guide me": our arrow to that place (the 3.0 waypoint), and the guide window shows it.
function Lk.Guide(kind, id, index)
	local r = Lk.Sources(kind, id)[index or 1]
	if not (r and r.map and r.x and r.y and NG.AddWaypoint) then return nil end
	NG:AddWaypoint(r.map, r.x / 100, r.y / 100, r.title or C.Name(kind, id))
	return "waypoint"
end

function Lk.Subtitle() return nil end
function Lk.RegisterPlanner() end

-- ns.Nav.SetTarget(map, x, y, title): x, y in 0-100, as the 2.x screens pass them.
-- Never write onto NolvusQuests.Nav / NolvusQuests.Guides: those are a different ns,
-- and overwriting List there recurses through NG:GuideList (Adapter.lua:121).
local EC = _G.NolvusQuests
if ns.Nav and EC and EC.Nav and ns.Nav == EC.Nav then ns.Nav = {} end
ns.Nav = ns.Nav or {}
function ns.Nav.SetTarget(map, x, y, title)
	if map and x and y and NG.AddWaypoint then NG:AddWaypoint(map, x / 100, y / 100, title) return true end
	return false
end

-- ns.Guides: the 3.0 guide list, for the screens that look a guide up by name.
if ns.Guides and EC and EC.Guides and ns.Guides == EC.Guides then ns.Guides = {} end
ns.Guides = ns.Guides or {}
function ns.Guides.List() return NG.GuideList and NG:GuideList() or {} end
