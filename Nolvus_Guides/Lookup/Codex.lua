local ADDON, ns = ...

local Codex = {}
ns.Codex = Codex

local PACK = "Nolvus_Codex"

local type, tonumber, pairs = type, tonumber, pairs
local char, byte, sub, find, gsub, gmatch = string.char, string.byte, string.sub, string.find, string.gsub, string.gmatch

local chunks = {}
local indexes = {}
local cache = {}
local roleCache = {}
local followUps = {}
local meta
local announced = false
local WEAK = { __mode = "v" }

local NAME_LINE = "\n([^\t\n]*)\t([^\t\n]*)\t([^\n]*)"

local function key(s)
	return tonumber(s) or s
end

local function covers(c, id)
	local lo = c.lo
	if lo == nil then return true end
	return type(id) == "number" and id >= lo and id <= c.hi
end

local function fieldAt(blob, id)
	local _, e = find(blob, "\n" .. id .. "\t", 1, true)
	return e and e + 1
end

local function lineFrom(blob, at)
	local stop = find(blob, "\n", at, true)
	return sub(blob, at, (stop or #blob + 1) - 1)
end

local function nameIn(c, id)
	local at = fieldAt(c.names, id)
	if not at then return nil end
	local tab = find(c.names, "\t", at, true)
	return lineFrom(c.names, tab + 1)
end

local function recordIn(c, id)
	local recs = c.recs
	local at = recs and fieldAt(recs, id)
	return at and lineFrom(recs, at)
end

local function entryOf(group, id)
	local list = chunks[group]
	if not list or id == nil then return nil end
	for i = 1, #list do
		local c = list[i]
		if covers(c, id) then
			local name = nameIn(c, id)
			if name then return name, c end
		end
	end
	return nil
end

local function nameOf(group, id)
	return (entryOf(group, id))
end

local ITEM_GROUPS = { "item", "mount", "pet", "recipe", "tabard" }
local IS_ITEM = { item = true, mount = true, pet = true, recipe = true, tabard = true }
local NPC_GROUPS = { "npc", "rare" }
local OBJECT_GROUPS = { "object", "treasure" }
local SPAN = { item = ITEM_GROUPS, npc = NPC_GROUPS, object = OBJECT_GROUPS }

local NAMES_KIND = {
	item = "item", mount = "item", pet = "item", recipe = "item", tabard = "item",
	npc = "npc", rare = "npc", object = "object", treasure = "object", quest = "quest",
}

local function shown(kind, id, english)
	local N = kind and ns.Names
	if not (N and N.Localised()) then return english end
	return (kind == "item" and ns.Compat.GetItemName(id)) or N.Cached(kind, id) or english
end

local FROM = {
	a = "loot", c = "client", d = "dungeons", g = "guides", j = "journal", l = "recordings",
	p = "questfacts", q = "questdata", r = "rares", u = "curated", w = "web", e = "forever",
}

local SOURCE = {
	v = { "vendor", { "npc", "cost", "limited" } },
	d = { "drop", { "npc", "chance", "instance" } },
	o = { "object", { "object", "chance" } },
	q = { "quest", { "quest", "choice" } },
	g = { "gift", { "npc", "spell" } },
	c = { "craft", { "spell", "skillLine", "skill" } },
	r = { "rep", { "faction", "standing", "npc" } },
	p = { "pvp", { "rank", "npc" } },
	n = { "container", { "item", "chance" } },
	w = { "world", { "minLevel", "maxLevel" } },
}
local BOOL_FIELD = { limited = true, choice = true }
local STRING_FIELD = { instance = true }

local OBJECTIVE = { k = "kill", i = "item", o = "object", e = "event", s = "talk" }

---------------------------------------------------------------------------
-- Decoding helpers
---------------------------------------------------------------------------

local PATTERN = { [";"] = "([^;]*);", [","] = "([^,]*)," }

local function split(s, sep)
	local t, n = {}, 0
	for f in gmatch(s .. sep, PATTERN[sep]) do
		n = n + 1
		t[n] = f
	end
	return t, n
end

local function hex(h) return char(tonumber(h, 16)) end

local function unesc(s)
	if s == nil or s == "" then return nil end
	if find(s, "%", 1, true) then s = gsub(s, "%%(%x%x)", hex) end
	return s
end

local function numbers(s)
	local out = {}
	if s == nil or s == "" then return out end
	local t, n = split(s, ",")
	for i = 1, n do out[i] = tonumber(t[i]) end
	return out
end

local function provenance(s)
	local out = {}
	for i = 1, #s do
		local name = FROM[sub(s, i, i)]
		if name then out[#out + 1] = name end
	end
	return out
end

local function decodeSource(field)
	local def = SOURCE[sub(field, 1, 1)]
	if not def then return nil end
	local parts = split(sub(field, 2), ",")
	local fields = def[2]
	local src = { type = def[1] }
	for i = 1, #fields do
		local key, v = fields[i], parts[i]
		if v and v ~= "" then
			if BOOL_FIELD[key] then src[key] = v == "1"
			elseif STRING_FIELD[key] then src[key] = unesc(v)
			else src[key] = tonumber(v) end
		end
	end
	src.from = provenance(parts[#fields + 1] or "")
	if src.type == "craft" and src.skillLine then
		src.profession = nameOf("skill", src.skillLine)
	end
	return src
end

local function decodeSpawns(t, first, n, heights)
	local out = {}
	local zs = heights and split(heights, ",")
	for i = first, n do
		local g, m = split(t[i], ",")
		local map, f = tonumber(g[1]), g[2] ~= "" and g[2] or nil
		for k = 3, m - 1, 2 do
			local p = #out + 1
			out[p] = { map = map, x = tonumber(g[k]) / 10, y = tonumber(g[k + 1]) / 10, f = f, z = zs and tonumber(zs[p]) or nil }
		end
	end
	return out
end

local function heightsField(t, n)
	if n >= 1 and sub(t[n], 1, 1) == "z" then return sub(t[n], 2), n - 1 end
	return nil, n
end

---------------------------------------------------------------------------
-- Record decoders: (group, id, string) -> record
---------------------------------------------------------------------------

local STATUS = { r = "retired", n = "nosource" }

local function decodeItem(group, id, s)
	local t, n = split(s, ";")
	local q, st = (t[1] or ""):match("^(%d*)(%a?)$")
	local rec = {
		id = id, name = nameOf(group, id), kind = group,
		quality = tonumber(q), reqLevel = tonumber(t[2]), spell = tonumber(t[3]),
		repFaction = tonumber(t[4]), repStanding = tonumber(t[5]),
		reqSkill = tonumber(t[6]), reqSkillRank = tonumber(t[7]),
		status = STATUS[st],
		sources = {},
	}
	for i = 8, n do
		local src = decodeSource(t[i])
		if src then rec.sources[#rec.sources + 1] = src end
	end
	return rec
end

local function decodeNpc(group, id, s)
	local t, n = split(s, ";")
	local title
	if n >= 8 and sub(t[n], 1, 1) == "t" then title, n = unesc(sub(t[n], 2)), n - 1 end
	local heights
	heights, n = heightsField(t, n)
	local flags = t[4] or ""
	local roles = {}
	if t[6] and t[6] ~= "" then
		local r, m = split(t[6], ",")
		for i = 1, m do roles[i] = unesc(r[i]) end
	end
	return {
		id = id, name = nameOf(group, id),
		level = tonumber(t[1]), levelMax = tonumber(t[2]),
		faction = t[3] ~= "" and t[3] or nil,
		rare = find(flags, "r", 1, true) ~= nil,
		elite = find(flags, "e", 1, true) ~= nil,
		boss = find(flags, "b", 1, true) ~= nil,
		instance = unesc(t[5]),
		roles = roles,
		subName = title,
		loot = numbers(t[7]),
		spawns = decodeSpawns(t, 8, n, heights),
	}
end

local function decodeObject(group, id, s)
	local t, n = split(s, ";")
	local mailbox, faction
	if n >= 3 and (t[n] == "m" or t[n] == "mA" or t[n] == "mH" or t[n] == "mAH") then
		mailbox, faction = true, sub(t[n], 2)
		if faction == "" then faction = nil end
		n = n - 1
	end
	local heights
	heights, n = heightsField(t, n)
	return { id = id, name = nameOf(group, id), treasure = t[1] == "1", mailbox = mailbox,
		faction = faction, loot = numbers(t[2]), spawns = decodeSpawns(t, 3, n, heights) }
end

local function decodeQuest(group, id, s)
	local t, n = split(s, ";")
	local rec = {
		id = id, title = nameOf(group, id),
		level = tonumber(t[1]), minLevel = tonumber(t[2]),
		faction = t[3] ~= "" and t[3] or nil,
		races = tonumber(t[4]), classes = tonumber(t[5]), zone = tonumber(t[6]),
		start = { npc = numbers(t[7]), object = numbers(t[8]), item = numbers(t[9]) },
		["end"] = { npc = numbers(t[10]), object = numbers(t[11]) },
		pre = numbers(t[12]), rewards = numbers(t[13]), choices = numbers(t[14]), preAny = numbers(t[15]),
		objectives = {},
	}
	for i = 16, n do
		local f = t[i]
		local lead = sub(f, 1, 1)
		local kind = OBJECTIVE[lead]
		if kind then
			local _, _, oid, count, text = find(f, "^.([^,]*),([^,]*),(.*)$")
			rec.objectives[#rec.objectives + 1] = { type = kind, id = tonumber(oid), count = tonumber(count), text = unesc(text) }
		elseif lead == "r" then
			local _, _, fid, standing = find(f, "^r(%d+),(%d+)$")
			rec.repFaction, rec.repStanding = tonumber(fid), tonumber(standing)
		elseif lead == "x" then
			rec.xp = tonumber(sub(f, 2))
		elseif f == "t" then
			local o = rec.objectives[#rec.objectives]
			if o then o.tame = true end
		elseif lead == "p" then
			local o = rec.objectives[#rec.objectives]
			local _, _, map, x, y, fac = find(f, "^p(%d+),(%-?%d+),(%-?%d+),(%a*)$")
			if o and map then
				o.map, o.x, o.y, o.f = tonumber(map), tonumber(x) / 10, tonumber(y) / 10, fac ~= "" and fac or nil
			end
		end
	end
	return rec
end

local BOSS_ROLE = { r = "rare", e = "event", x = "optional" }

local function decodeInstance(group, id, s)
	local t, n = split(s, ";")
	local map = tonumber(t[4])
	local N = ns.Names
	local rec = {
		key = id, name = (N and map and N.Instance(map)) or nameOf(group, id),
		kind = unesc(t[1]), forever = t[2] == "1",
		areaId = tonumber(t[3]), map = map,
		bosses = {},
	}
	if t[5] and t[5] ~= "" then
		local e = split(t[5], ",")
		rec.entrance = { map = tonumber(e[1]), x = tonumber(e[2]) / 10, y = tonumber(e[3]) / 10, f = e[4] ~= "" and e[4] or nil, approx = e[5] == "a" or nil }
		if e[8] and ns.Compat.GetPlayerFaction() == "Alliance" then
			rec.entrance = { map = tonumber(e[6]), x = tonumber(e[7]) / 10, y = tonumber(e[8]) / 10 }
		end
	end
	if t[6] and t[6] ~= "" then rec.levels = numbers(t[6]) end
	for i = 7, n do
		local b, m = split(t[i], ",")
		local items = {}
		for k = 3, m do items[#items + 1] = tonumber(b[k]) end
		local boss = { name = unesc(b[1]), items = items }
		local _, _, o, ref, role = find(b[2] or "", "^(o?)(%d*)(%a?)$")
		if o == "o" then
			boss.object = tonumber(ref)
			boss.name = shown("object", boss.object, boss.name)
		else
			boss.npc = tonumber(ref)
			boss.name = shown("npc", boss.npc, boss.name)
		end
		boss.role = BOSS_ROLE[role or ""]
		rec.bosses[#rec.bosses + 1] = boss
	end
	return rec
end

local function decodeFaction(group, id, s)
	local N = ns.Names
	return { id = id, name = (N and N.Faction(id)) or nameOf(group, id), side = unesc(s) }
end

local function decodeSpell(group, id, s)
	local t = split(s, ";")
	local N = ns.Names
	return { id = id, name = (N and N.Spell(id)) or nameOf(group, id), kind = unesc(t[1]), item = tonumber(t[2]), class = unesc(t[3]) }
end

local DECODE = {
	item = decodeItem, mount = decodeItem, pet = decodeItem, recipe = decodeItem, tabard = decodeItem,
	npc = decodeNpc, rare = decodeNpc,
	object = decodeObject, treasure = decodeObject,
	quest = decodeQuest, instance = decodeInstance, faction = decodeFaction, spell = decodeSpell,
}

---------------------------------------------------------------------------
-- Registration and loading
---------------------------------------------------------------------------

function Codex.Register(group, names, recs, lo, hi)
	if group == "meta" then
		if type(names) == "table" then meta = names end
		return
	end
	if type(group) ~= "string" or type(names) ~= "string" then return end
	local list = chunks[group]
	if not list then
		list = {}
		chunks[group] = list
	end
	list[#list + 1] = {
		names = names,
		recs = type(recs) == "string" and recs or nil,
		lo = type(lo) == "number" and type(hi) == "number" and lo or nil,
		hi = type(lo) == "number" and type(hi) == "number" and hi or nil,
	}
	cache[group] = nil
	if group == "role" then roleCache = {} end
	if group == "quest" then followUps = {} end
end

function Codex.RegisterIndex(kind, blob)
	if type(kind) == "string" and type(blob) == "string" then indexes[kind] = blob end
end

function Codex.Index(kind)
	return indexes[kind]
end

function Codex.IsLoaded()
	return meta ~= nil
end

function Codex.Meta()
	return meta
end

function Codex.Load()
	if not meta then
		local Data = ns.Data
		if not (Data and Data.Pack) then return false, "unavailable" end
		local loaded, reason = Data.Pack(PACK)
		if not meta then
			if loaded then return false, "empty" end
			return false, reason
		end
	end
	if not announced then
		announced = true
		if ns.Fire then ns.Fire("CODEX_LOADED", meta) end
	end
	return true
end

local function ready()
	if meta then return true end
	return (Codex.Load())
end

local function get(group, id)
	local c = cache[group]
	if c then
		local rec = c[id]
		if rec ~= nil then return rec or nil end
	end
	local name, chunk = entryOf(group, id)
	if name == nil then return nil end
	local s = recordIn(chunk, id)
	local rec
	if s and DECODE[group] then rec = DECODE[group](group, id, s) end
	if not rec then rec = { id = id, name = name } end
	local nk = NAMES_KIND[group]
	if nk == "quest" then
		rec.title = shown(nk, id, rec.title or name)
	elseif nk then
		rec.name = shown(nk, id, rec.name)
	end
	if not c then
		c = setmetatable({}, WEAK)
		cache[group] = c
	end
	c[id] = rec
	return rec
end

local function first(groups, id)
	for i = 1, #groups do
		local rec = get(groups[i], id)
		if rec then return rec end
	end
	return nil
end

function Codex.Item(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return first(ITEM_GROUPS, id)
end

function Codex.Npc(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return first(NPC_GROUPS, id)
end

function Codex.Object(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return first(OBJECT_GROUPS, id)
end

function Codex.Quest(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return get("quest", id)
end

function Codex.FollowUps(id)
	id = tonumber(id)
	if not (id and ready()) then return {} end
	local ids = followUps[id]
	if not ids then
		ids = {}
		local needle = tostring(id)
		for _, c in ipairs(chunks.quest or {}) do
			if c.recs then
				for qid, s in gmatch(c.recs, "\n([^\t\n]*)\t([^\n]*)") do
					if find(s, needle, 1, true) then
						local t = split(s, ";")
						local hit = false
						for _, f in ipairs({ t[12], t[15] }) do
							for _, p in ipairs(numbers(f)) do hit = hit or p == id end
						end
						if hit then ids[#ids + 1] = key(qid) end
					end
				end
			end
		end
		followUps[id] = ids
	end
	local out = {}
	for _, qid in ipairs(ids) do
		local q = get("quest", qid)
		if q then out[#out + 1] = q end
	end
	return out
end

function Codex.Instance(key)
	if key == nil or not ready() then return nil end
	return get("instance", key)
end

function Codex.Zone(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return get("zone", id)
end

function Codex.Faction(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return get("faction", id)
end

function Codex.Spell(id)
	id = tonumber(id)
	if not (id and ready()) then return nil end
	return get("spell", id)
end

function Codex.Name(kind, id)
	if id == nil or not ready() then return nil end
	if kind ~= "instance" then id = tonumber(id) or id end
	local groups = SPAN[kind]
	if groups then
		for i = 1, #groups do
			local name = nameOf(groups[i], id)
			if name then return shown(NAMES_KIND[kind], id, name) end
		end
		return nil
	end
	local name = nameOf(kind, id)
	return name and shown(NAMES_KIND[kind], id, name)
end

if ns.On then
	ns.On("NAMES_LOADED", function()
		for g in pairs(cache) do cache[g] = nil end
	end)
	ns.On("NAME_LEARNED", function(kind, id)
		for _, g in ipairs(SPAN[kind] or {}) do
			local c = cache[g]
			if c then c[id] = nil end
		end
		cache.instance = nil
	end)
end

local EMPTY = {}
local LOOT_GROUPS = { rare = { "rare" }, npc = NPC_GROUPS, treasure = { "treasure" }, object = OBJECT_GROUPS }

function Codex.Loot(kind, id)
	local groups = LOOT_GROUPS[kind]
	id = tonumber(id)
	if not (groups and id and ready()) then return EMPTY end
	local rec = first(groups, id)
	return rec and rec.loot or EMPTY
end

function Codex.WithRole(role)
	if role == nil or not ready() then return {} end
	local hit = roleCache[role]
	if hit then return hit end
	hit = numbers(nameOf("role", role))
	roleCache[role] = hit
	return hit
end

local function itemFlags(flags)
	local b, c = byte(flags, 1, 2)
	local quality
	if b and b >= 48 and b <= 57 then quality = b - 48 else c = b end
	if c == 114 then return quality, "retired" end
	if c == 110 then return quality, "nosource" end
	return quality
end

function Codex.Each(kind, fn)
	if not ready() then return end
	local list = chunks[kind]
	if not list then return end
	local isItem = IS_ITEM[kind]
	for i = 1, #list do
		for k, flags, name in gmatch(list[i].names, NAME_LINE) do
			local quality, status
			if isItem then quality, status = itemFlags(flags) end
			if fn(key(k), name, quality, status) == false then return end
		end
	end
end
