-- Studio Writer (the logic; the page is UI/Studio.lua). Guides written in the
-- Polestar guide format (polestar.guide/docs/authors/cheatsheet), in the game:
-- by hand, or from what the Nolvus Recorder wrote down.
--
-- The text is compiled here into the guide table the Engine runs (the shape
-- Core/Import.lua's SCHEMA allows), checked by Guides.Validate and registered
-- in the `imported` pack, so it is in the guide menu at once (under Imported)
-- and comes back at every login (Studio.Load, from Guides.lua). What the text
-- leaves out comes from the Codex and the client: a quest's title, who gives
-- and takes it and where they stand, NPC, item and object names, the nearest
-- spawn of an NPC.
--
-- The Recorder is only read, never written: its records in
-- NolvusRecorderDB.chunks (schema 2: one tab-separated line per record, the
-- kind, tenths of a second since the chunk's epoch, then the kind's fields)
-- are grouped into play sessions and turned into guide lines.
--
--   Studio.Compile(text) -> def, nil, warnings | nil, errors
--   Studio.Drafts() -> { { key, title }, ... } newest first
--   Studio.Draft(key) -> text | nil ; Studio.SaveDraft(key, text)
--   Studio.NewDraft(text?) -> key ; Studio.DeleteDraft(key)
--   Studio.Play(text, key) -> ok, errors, id   -- compile, register, keep
--   Studio.Load()                              -- at login: register the kept guides
--   Studio.Sessions() -> { session, ... }      -- newest first
--   Studio.Events(session) -> { { kind, label, icon, item }, ... }
--   Studio.EventLine(item, zoneMap) -> line    -- one event as a goal line
--   Studio.FromSession(session, bodyOnly) -> text
--   Studio.ZoneAt(text, pos) -> uiMapID | nil  -- the zone in force at a place in the text
--   Studio.ShareString(text) -> string | nil, reason
--   Studio.Template() -> text

local ADDON, ns = ...
local L = ns.L

local type, pairs, ipairs, tonumber, tostring, pcall, next, select = type, pairs, ipairs, tonumber, tostring, pcall, next, select
local format, floor, concat, sort, huge = string.format, math.floor, table.concat, table.sort, math.huge

local Studio = {}
ns.Studio = Studio

local FORMAT = 5
local LICENSE = "CC-BY-NC-SA-4.0"
local PACK = "imported"
Studio.FORMAT, Studio.LICENSE = FORMAT, LICENSE

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end

-- NolvusDB.studio = { drafts = { [key] = { text, n, published } }, next, published = { [id] = { format, license, guide } } }
local function store()
	local db = ns.DB()
	local s = db.studio
	if type(s) ~= "table" then
		s = {}
		db.studio = s
	end
	if type(s.drafts) ~= "table" then s.drafts = {} end
	if type(s.published) ~= "table" then s.published = {} end
	s.next = tonumber(s.next) or 1
	return s
end

---------------------------------------------------------------------------
-- Names and places
---------------------------------------------------------------------------

local function codex()
	local C = ns.Codex
	if not C then return nil end
	if C.IsLoaded() then return C end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, loaded = pcall(C.Load)
	return ok and loaded and C or nil
end

local recTitles = {} -- quest -> title, from the Recorder's `text` records

local function questRecord(q)
	local C = codex()
	return C and C.Quest(q) or nil
end

local function questTitle(q)
	local N = ns.Names
	local t = (N and N.Quest(q)) or ns.Compat.GetQuestTitle(q)
	if t then return t end
	local r = questRecord(q)
	return (r and r.title) or recTitles[q] or (L["Quest"] .. " " .. q)
end

local function codexName(kind, id)
	local C = codex()
	return C and C.Name(kind, id) or nil
end

local function npcName(id)
	return codexName("npc", id) or (ns.Names and ns.Names.Npc(id)) or (L["NPC"] .. " " .. id)
end

local function itemName(id)
	return ns.Compat.GetItemName(id) or codexName("item", id) or (L["Item"] .. " " .. id)
end

local function objName(id)
	return codexName("object", id) or (ns.Names and ns.Names.Object(id)) or (L["Object"] .. " " .. id)
end

local function spellName(id)
	local n = ns.Names and ns.Names.Spell(id)
	if not n and C_Spell and C_Spell.GetSpellName then n = C_Spell.GetSpellName(id) end
	if not n and GetSpellInfo then n = GetSpellInfo(id) end
	return n or (L["Spell"] .. " " .. id)
end

local function mapName(map)
	return map and ns.Compat.GetMapName(map) or nil
end

-- A zone's name -> its uiMapID (a zone over a city, dungeon or continent of
-- the same name), from one walk of the client's maps.
local zoneIds
local function zoneByName(name)
	if not zoneIds then
		zoneIds = {}
		if C_Map and C_Map.GetMapInfo then
			for id = 1, 3200 do
				local info = C_Map.GetMapInfo(id)
				if info and type(info.name) == "string" and info.name ~= "" then
					local k = info.name:lower()
					local have = zoneIds[k]
					if not have or (info.mapType == 3 and have.t ~= 3) then zoneIds[k] = { id = id, t = info.mapType } end
				end
			end
		end
	end
	local z = type(name) == "string" and zoneIds[name:lower()]
	return z and z.id or nil
end

-- "zone Elwynn Forest" when that name reads back as this map, else "zone map 1429".
local function zoneLine(map)
	local name = mapName(map)
	if name and zoneByName(name) == map then return "zone " .. name end
	return "zone map " .. map
end

local function eraFrame(map)
	local frames = ns.MapFrames and ns.MapFrames.era
	return frames and frames[map] ~= nil
end

local function playerPoint()
	if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
	local map = C_Map.GetBestMapForUnit("player")
	if type(map) ~= "number" then return nil end
	local v = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
	if not (v and v.x and v.y) then return { map = map } end
	return { map = map, x = v.x * 100, y = v.y * 100 }
end
Studio.PlayerPoint = playerPoint

local function round1(v) return floor(v * 10 + 0.5) / 10 end

local function xy(x, y)
	return (format("%.1f,%.1f", round1(x), round1(y)):gsub("%.0,", ","):gsub("%.0$", ""))
end
Studio.XY = xy

-- The spawn of NPC or object `id` nearest `from`.
local function spawnOf(kind, id, from)
	local C = codex()
	local rec = C and ((kind == "npc" and C.Npc(id)) or (kind == "object" and C.Object(id)))
	if not (rec and type(rec.spawns) == "table" and rec.spawns[1]) then return nil end
	local Lk = ns.Lookup
	if Lk and Lk.Nearest then
		local ok, s = pcall(Lk.Nearest, rec.spawns, from)
		if ok and s then return s end
	end
	return rec.spawns[1]
end

-- Who gives (which "start") or takes ("end") quest q, nearest `from`:
-- { npc|object, name, spawn } | nil.
local function questPoint(q, which, from)
	local r, Lk = questRecord(q), ns.Lookup
	if not (r and Lk and Lk.QuestEnd and type(r[which]) == "table") then return nil end
	local ok, e = pcall(Lk.QuestEnd, r[which], from)
	if ok and e and e.spawn then return e end
	return nil
end

local function objectiveCount(q, oi)
	local r = q and oi and questRecord(q)
	local o = r and type(r.objectives) == "table" and r.objectives[oi]
	return o and tonumber(o.count) or nil
end

---------------------------------------------------------------------------
-- Reading lines
---------------------------------------------------------------------------

local CLASSES = { warrior = "WARRIOR", paladin = "PALADIN", hunter = "HUNTER", rogue = "ROGUE", priest = "PRIEST",
	shaman = "SHAMAN", mage = "MAGE", warlock = "WARLOCK", druid = "DRUID" }
local RACES = { human = "Human", dwarf = "Dwarf", gnome = "Gnome", nightelf = "NightElf", orc = "Orc", troll = "Troll",
	tauren = "Tauren", undead = "Scourge", scourge = "Scourge", skyborne = "Skyborne" }
local FACTIONS = { alliance = "Alliance", horde = "Horde" }
local ALL = {
	classes = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" },
	races = { "Human", "Dwarf", "Gnome", "NightElf", "Orc", "Troll", "Tauren", "Scourge", "Skyborne" },
	factions = { "Alliance", "Horde" },
}
local CATEGORIES = { leveling = "Leveling", class = "Class", professions = "Professions", reputation = "Reputation",
	legacy = "Legacy", exploration = "Exploration", collectibles = "Collectibles", miscellaneous = "Miscellaneous",
	dungeons = "Dungeons" }
local STANDINGS = { hated = 1, hostile = 2, unfriendly = 3, neutral = 4, friendly = 5, honored = 6, revered = 7, exalted = 8 }

-- A line -> tokens { v, q (quoted) }, its ` -- note` | nil, why.
local function tokenize(s)
	local out, i, n = {}, 1, #s
	while i <= n do
		local c = s:sub(i, i)
		if c:find("%s") then
			i = i + 1
		elseif c == '"' then
			local buf, j, closed = {}, i + 1, false
			while j <= n do
				local d = s:sub(j, j)
				if d == "\\" and j < n then
					buf[#buf + 1] = s:sub(j + 1, j + 1)
					j = j + 2
				elseif d == '"' then
					closed = true
					j = j + 1
					break
				else
					buf[#buf + 1] = d
					j = j + 1
				end
			end
			if not closed then return nil, L["a quote is not closed."] end
			out[#out + 1] = { v = concat(buf), q = true }
			i = j
		elseif s:sub(i, i + 1) == "--" then
			return out, (s:sub(i + 2):match("^%s*(.-)%s*$"))
		else
			local j = s:find('[%s"]', i) or n + 1
			out[#out + 1] = { v = s:sub(i, j - 1) }
			i = j
		end
	end
	return out, nil
end

local function restOf(line) return line:match("^%s*%S+%s*(.-)%s*$") or "" end
local function unquote(s)
	local inner = s:match('^"(.*)"$')
	return inner or s
end

local function coord(s)
	if type(s) ~= "string" then return nil end
	local x, y = s:match("^@?(%d+%.?%d*),(%d+%.?%d*)$")
	x, y = tonumber(x), tonumber(y)
	if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then return x, y end
	return nil
end

-- "1g50s" | "7s" | "25c" | copper -> copper
local function money(s)
	if type(s) ~= "string" then return nil end
	if s:find("^%d+$") then return tonumber(s) end
	local low, total, any = s:lower(), 0, false
	for n, u in low:gmatch("(%d+)([gsc])") do
		total = total + tonumber(n) * (u == "g" and 10000 or u == "s" and 100 or 1)
		any = true
	end
	if not any or (low:gsub("%d+[gsc]", "")) ~= "" then return nil end
	return total
end

local function condWord(w)
	for part in w:gmatch("[^,]+") do
		local name = (part:gsub("^!", "")):lower()
		if not (CLASSES[name] or RACES[name] or FACTIONS[name]) then return false end
	end
	return w:find("[^,]") ~= nil
end

-- Words like "Warrior,Paladin", "!Horde", "Human" -> an `only` table | nil, the bad word.
local function conditions(words)
	local want = { classes = {}, races = {}, factions = {} }
	local neg = { classes = {}, races = {}, factions = {} }
	for _, w in ipairs(words) do
		for part in w:gmatch("[^,]+") do
			local no = part:sub(1, 1) == "!"
			local name = (no and part:sub(2) or part):lower()
			local key, value
			if CLASSES[name] then key, value = "classes", CLASSES[name]
			elseif RACES[name] then key, value = "races", RACES[name]
			elseif FACTIONS[name] then key, value = "factions", FACTIONS[name]
			else return nil, part end
			local list = no and neg[key] or want[key]
			list[#list + 1] = value
		end
	end
	local out = {}
	for key, all in pairs(ALL) do
		local list = want[key]
		if #neg[key] > 0 then
			local skip = {}
			for _, v in ipairs(neg[key]) do skip[v] = true end
			local kept = {}
			for _, v in ipairs(#list > 0 and list or all) do
				if not skip[v] then kept[#kept + 1] = v end
			end
			list = kept
		end
		if #list > 0 then out[key] = list end
	end
	return out
end

local function words(toks, from)
	local out = {}
	for j = from, #toks do out[#out + 1] = toks[j].v end
	return out
end

local function numbers(s)
	local out = {}
	for part in (s or ""):gmatch("[^,%s]+") do
		local n = tonumber(part)
		if not n then return nil end
		out[#out + 1] = n
	end
	return out
end

---------------------------------------------------------------------------
-- Compiling
---------------------------------------------------------------------------

local MAX_ERRORS = 20

local function addError(cx, msg)
	if #cx.errors < MAX_ERRORS then cx.errors[#cx.errors + 1] = format(L["Line %d: %s"], cx.line, msg) end
	return nil
end

local function addWarning(cx, msg)
	cx.warnings[#cx.warnings + 1] = format(L["Line %d: %s"], cx.line, msg)
end

local function zoneArg(cx, raw)
	local id = raw:match("^map%s+(%d+)$")
	if id then return tonumber(id) end
	local name = unquote(raw)
	if name == "" then return addError(cx, L["zone needs a zone's name, or map and its id."]) end
	local map = zoneByName(name)
	if not map then return addError(cx, format(L["no zone is called %s here: write zone map <id> instead."], name)) end
	return map
end

-- A `when` predicate from toks[i] on -> predicate | nil (error added).
local QUEST_WHEN = { complete = true, turnedin = true, available = true, group = true }
local NAME_WHEN = { zone = true, subzone = true, bound = true, dungeon = true }
local function predicate(cx, toks, i)
	local first = toks[i] and toks[i].v
	if not first then return addError(cx, L["when needs a condition."]) end
	local neg = first:sub(1, 1) == "!"
	if neg then first = first:sub(2) end
	local joined = concat(words(toks, i)):gsub("^!", ""):lower()
	local word = first:lower():match("^(%a+)")
	if word == "level" then
		local op, n, frac = joined:match("^level([<>]=?)(%d+)%.?(%d*)$")
		if not op or neg then return addError(cx, L["write a level test as level<12 (also <=, >, >=)."]) end
		local p = { k = "level", op = op, n = tonumber(n) }
		if frac ~= "" then p.frac = tonumber("0." .. frac) end
		return p
	elseif word == "money" then
		local op, amt = joined:match("^money([<>]=?)(.+)$")
		local c = money(amt)
		if not op or not c or neg then return addError(cx, L["write a money test as money<1g50s."]) end
		return { k = "money", op = op, n = c }
	end
	local k = first:lower()
	local arg = toks[i + 1]
	local p = { k = k, neg = neg or nil }
	if k == "onquest" then
		local ids = {}
		for j = i + 1, #toks do
			for part in toks[j].v:gmatch("[^,]+") do
				local q = tonumber(part)
				if not q then return addError(cx, L["onquest takes quest ids, like onquest 783,7."]) end
				ids[#ids + 1] = q
			end
		end
		if #ids == 0 then return addError(cx, L["onquest takes quest ids, like onquest 783,7."]) end
		p.q = ids
	elseif QUEST_WHEN[k] then
		p.q = tonumber(arg and arg.v)
		if not p.q then return addError(cx, format(L["%s needs a quest id."], k)) end
	elseif k == "has" or k == "upgrade" then
		p.item = tonumber(arg and arg.v)
		if not p.item then return addError(cx, format(L["%s needs an item id."], k)) end
		if k == "has" then
			local n = toks[i + 2] and toks[i + 2].v:match("^x(%d+)$")
			p.n = tonumber(n) or 1
		end
	elseif NAME_WHEN[k] then
		if not arg then return addError(cx, format(L["%s needs a name in quotes."], k)) end
		p.name = arg.q and arg.v or concat(words(toks, i + 1), " ")
	elseif k == "done" then
		p.label = arg and arg.v
		if not p.label then return addError(cx, L["done needs a step label."]) end
	elseif k == "skill" then
		p.name, p.n = arg and arg.v, tonumber(toks[i + 2] and toks[i + 2].v)
		if not (p.name and p.n) then return addError(cx, L["write a skill test as skill Mining 75."]) end
	elseif k == "cooldown" then
		local what, id = arg and arg.v:lower(), tonumber(toks[i + 2] and toks[i + 2].v)
		if not id or (what ~= "item" and what ~= "spell") then return addError(cx, L["write cooldown item <id> or cooldown spell <id>."]) end
		p[what] = id
	elseif k == "knows" then
		p.spell = tonumber(arg and arg.v)
		if not p.spell then return addError(cx, L["knows needs a spell id."]) end
	else
		return addError(cx, format(L["%s is not a condition."], first))
	end
	return p
end

-- Modifiers taking one number, and the goal key each sets.
local NUMBER_MODS = { map = "psMap", npc = "npc", object = "object", item = "item", lvl = "lvl", r = "r", gossip = "gossip", ["until"] = "untilSkill" }

-- Words that start a modifier, never a goal's own word.
local MOD_WORDS = { quest = true, xp = true, money = true, choose = true, reward = true, optional = true, direct = true,
	nearest = true, group = true, only = true }
for k in pairs(NUMBER_MODS) do MOD_WORDS[k] = true end

local function itemList(cx, toks, j, into)
	local s = {}
	while toks[j] do
		s[#s + 1] = toks[j].v
		local more = toks[j].v:find(",$")
		j = j + 1
		if not more then break end
	end
	local list = numbers(concat(s, ","))
	if not list or #list == 0 then return addError(cx, L["write items as their ids, like 2449,2450."]) end
	for _, id in ipairs(list) do into[#into + 1] = { item = id, itemName = itemName(id) } end
	return j
end

-- The modifiers after a goal's own words, from toks[i] -> true | nil.
local function readMods(cx, goal, toks, i, verb)
	while i <= #toks do
		local tk = toks[i]
		local v = tk.v
		local low = v:lower()
		if tk.q then
			if goal.psName then return addError(cx, format(L["one name in quotes per goal (\"%s\")."], v)) end
			goal.psName = v
			i = i + 1
		elseif low:find("^x%d+$") then
			goal.count = tonumber(low:sub(2))
			i = i + 1
		elseif v:sub(1, 1) == "@" then
			local c = v == "@" and toks[i + 1] and toks[i + 1].v or v
			local x, y = coord(c)
			if not x then return addError(cx, format(L["%s is not a place on the map: write @47.6,35.1."], c)) end
			goal.psX, goal.psY = x, y
			i = i + (v == "@" and 2 or 1)
		elseif low == "quest" then
			local q, o = (toks[i + 1] and toks[i + 1].v or ""):match("^(%d+)%.?(%d*)$")
			if not q then return addError(cx, L["quest takes a quest id and an objective, like quest 7.1."]) end
			goal.quest, goal.oi = tonumber(q), tonumber(o)
			i = i + 2
		elseif NUMBER_MODS[low] then
			local n = tonumber(toks[i + 1] and toks[i + 1].v)
			if not n then return addError(cx, format(L["%s needs a number."], low)) end
			local key = NUMBER_MODS[low]
			if low == "lvl" and verb == "accept" then key = "qlvl" end
			goal[key] = n
			i = i + 2
		elseif low == "xp" then
			local n = tonumber(toks[i + 1] and toks[i + 1].v)
			if not n then return addError(cx, L["xp needs a number."]) end
			goal.rewards = goal.rewards or {}
			goal.rewards.xp = n
			i = i + 2
		elseif low == "money" then
			local c = money(toks[i + 1] and toks[i + 1].v)
			if not c then return addError(cx, L["write money as 1g50s, 7s or 25c."]) end
			goal.rewards = goal.rewards or {}
			goal.rewards.money = c
			i = i + 2
		elseif low == "choose" or low == "reward" then
			goal.rewards = goal.rewards or {}
			local key = low == "choose" and "choices" or "items"
			goal.rewards[key] = goal.rewards[key] or {}
			i = itemList(cx, toks, i + 1, goal.rewards[key])
			if not i then return nil end
		elseif low == "optional" then
			goal.optional = true
			i = i + 1
		elseif low == "direct" then
			goal.direct = true
			i = i + 1
		elseif low == "nearest" then
			goal.psNearest = true
			i = i + 1
		elseif low == "group" then
			local n = tonumber(toks[i + 1] and toks[i + 1].v)
			if n and (n < 2 or n > 40) then return addError(cx, L["group takes 2 to 40 players."]) end
			goal.group = { size = n }
			i = i + (n and 2 or 1)
		elseif low == "only" then
			local j, list = i + 1, {}
			while toks[j] and not toks[j].q and condWord(toks[j].v) do
				list[#list + 1] = toks[j].v
				j = j + 1
			end
			local only, bad = conditions(list)
			if not only or #list == 0 then return addError(cx, format(L["%s is not a race, class or faction."], tostring(bad or (toks[i + 1] and toks[i + 1].v) or "?"))) end
			goal.only = only
			i = j
		else
			return addError(cx, format(L["%s is not something %s understands."], v, verb))
		end
	end
	return true
end

-- The goal's typed place (@x,y in the zone in force or its `map`) -> true,
-- nil (none typed) or false (an error was added).
local function placeTyped(cx, goal)
	if not goal.psX then return nil end
	local map = goal.psMap or cx.zone
	if not map then
		addError(cx, L["a place needs a zone first: put a zone line above it, or map <id> on the line."])
		return false
	end
	goal.map, goal.x, goal.y = map, goal.psX, goal.psY
	if cx.era and eraFrame(map) then goal.f = "e" end
	return true
end

local function placeAt(goal, s)
	if not (s and s.map and s.x and s.y) then return end
	goal.map, goal.x, goal.y = s.map, s.x, s.y
	goal.f = s.f == "e" and "e" or nil
	if type(s.z) == "number" then goal.z = s.z end
end

local QUEST_VERBS = { accept = true, turnin = true, complete = true, abandon = true }
local ITEM_VERBS = { collect = true, use = true, destroy = true, buy = true }
local PLACE_VERBS = { sethome = true, hearth = true, die = true, getfp = true, fly = true, enter = true }
local VERBS = { kill = true, interact = true, talk = true, ["goto"] = true, explore = true, train = true, vendor = true,
	money = true, wait = true, task = true, skill = true, learn = true, cast = true, craft = true, rep = true,
	achieve = true, level = true }
for k in pairs(QUEST_VERBS) do VERBS[k] = true end
for k in pairs(ITEM_VERBS) do VERBS[k] = true end
for k in pairs(PLACE_VERBS) do VERBS[k] = true end

local function factionId(name)
	local n = tonumber(name)
	if n then return n end
	local C = codex()
	if not C then return nil end
	local want, found = name:lower(), nil
	pcall(C.Each, "faction", function(id, fname)
		if type(fname) == "string" and fname:lower() == want then
			found = id
			return false
		end
	end)
	return found
end

-- Names and places the line left out, per verb -> goal | nil.
local function finishGoal(cx, goal, verb)
	local name = goal.psName
	local typed = placeTyped(cx, goal)
	if typed == false then return nil end
	local from = cx.from
	if goal.quest then goal.title = (QUEST_VERBS[verb] and name) or questTitle(goal.quest) end
	if verb == "accept" or verb == "turnin" then
		if goal.npc then
			goal.npcName = npcName(goal.npc)
			if not typed then placeAt(goal, spawnOf("npc", goal.npc, from)) end
		elseif goal.object then
			goal.objName = objName(goal.object)
			if not typed then placeAt(goal, spawnOf("object", goal.object, from)) end
		elseif goal.item and verb == "accept" then
			goal.itemName = itemName(goal.item)
		else
			local e = questPoint(goal.quest, verb == "accept" and "start" or "end", from)
			if e then
				if e.npc then goal.npc, goal.npcName = e.npc, e.name else goal.object, goal.objName = e.object, e.name end
				if not typed then placeAt(goal, e.spawn) end
			end
		end
		if verb == "accept" then
			local r = questRecord(goal.quest)
			if r and type(r.minLevel) == "number" then goal.minLevel = r.minLevel end
			if r and type(r.level) == "number" and not goal.qlvl then goal.qlvl = r.level end
		end
	elseif verb == "kill" then
		if goal.npc then
			goal.target = name or npcName(goal.npc)
			if not typed then placeAt(goal, spawnOf("npc", goal.npc, from)) end
		end
		if goal.quest and not goal.count then goal.count = objectiveCount(goal.quest, goal.oi) end
	elseif ITEM_VERBS[verb] then
		goal.itemName = name or itemName(goal.item)
		if verb == "collect" then goal.count = goal.count or objectiveCount(goal.quest, goal.oi) or 1 end
		if verb == "buy" then
			goal.count = goal.count or 1
			if goal.npc then
				goal.npcName = npcName(goal.npc)
				if not typed then placeAt(goal, spawnOf("npc", goal.npc, from)) end
			end
		end
	elseif verb == "interact" then
		goal.objName = name or objName(goal.object)
		if not typed then placeAt(goal, spawnOf("object", goal.object, from)) end
	elseif verb == "talk" then
		goal.npcName = name or npcName(goal.npc)
		if not typed then placeAt(goal, spawnOf("npc", goal.npc, from)) end
	elseif verb == "goto" or verb == "explore" then
		if not typed then return addError(cx, format(L["%s needs a place, like %s 47.6,35.1."], verb, verb)) end
		goal.text = name
	elseif PLACE_VERBS[verb] then
		if not name then
			if verb == "sethome" and goal.psNearest then return addError(cx, L["sethome nearest is not known to the Studio Writer: write the inn's place, like sethome \"Goldshire\"."]) end
			return addError(cx, format(L["%s needs a place name in quotes, like %s \"Goldshire\"."], verb, verb))
		end
		goal.location = name
		if verb == "die" and not typed then return addError(cx, L["die needs where the graveyard is, like @47.6,35.1."]) end
	elseif verb == "train" or verb == "vendor" then
		if goal.psNearest then addWarning(cx, format(L["%s nearest is not known to the Studio Writer: write the NPC's id instead."], verb)) end
		if goal.npc then
			goal.npcName = name or npcName(goal.npc)
			if not typed then placeAt(goal, spawnOf("npc", goal.npc, from)) end
		end
	elseif verb == "wait" then
		goal.text = name
	elseif verb == "learn" or verb == "cast" or verb == "craft" then
		goal.spellName = name or spellName(goal.spell)
	elseif verb == "achieve" then
		local n = name
		if not n and GetAchievementInfo then n = select(2, GetAchievementInfo(goal.achievement)) end
		if not n then return addError(cx, L["achieve needs the achievement's name in quotes."]) end
		goal.achievementName = n
	end
	if goal.map and goal.x then cx.from = { map = goal.map, x = goal.x, y = goal.y, f = goal.f } end
	goal.psName, goal.psX, goal.psY, goal.psMap, goal.psNearest = nil, nil, nil, nil, nil
	return goal
end

-- One goal line -> goal | nil (error added).
local function compileGoal(cx, verb, toks, line)
	if not VERBS[verb] then return addError(cx, format(L["%s is not a step line or a goal."], toks[1].v)) end
	local goal = { t = verb }
	local a = toks[2]
	local a1 = a and not a.q and not MOD_WORDS[a.v:lower()] and a.v or nil
	local n1 = tonumber(a1)
	local i = 3
	if QUEST_VERBS[verb] then
		goal.quest = n1
		if not n1 then return addError(cx, format(L["%s needs a quest id."], verb)) end
	elseif verb == "kill" then
		if a and a.q then goal.target = a.v
		elseif n1 then goal.npc = n1
		else return addError(cx, L["kill needs an NPC id or a \"Name\"."]) end
	elseif ITEM_VERBS[verb] then
		goal.item = n1
		if not n1 then return addError(cx, format(L["%s needs an item id."], verb)) end
	elseif verb == "interact" then
		goal.object = n1
		if not n1 then return addError(cx, L["interact needs an object id."]) end
	elseif verb == "talk" then
		goal.npc = n1
		if not n1 then return addError(cx, L["talk needs an NPC id."]) end
	elseif verb == "goto" or verb == "explore" then
		local x, y = coord(a1)
		if x then goal.psX, goal.psY = x, y else i = 2 end
	elseif verb == "train" then
		if a1 and a1:lower() == "class" then
			goal.class = true
		elseif n1 then
			goal.npc = n1
		elseif a and (a.q or a1) then
			goal.profName = a.v
			local r = toks[3]
			if r and not r.q and not NUMBER_MODS[r.v:lower()] and not r.v:find("^[x@]") and r.v:lower() ~= "optional" then
				goal.rank = r.v
				i = 4
			end
		else
			i = 2
		end
	elseif verb == "vendor" then
		if n1 then goal.npc = n1 else i = 2 end
	elseif verb == "money" then
		goal.money = money(a1)
		if not goal.money then return addError(cx, L["money needs an amount, like money 1g50s."]) end
	elseif verb == "wait" then
		goal.seconds = n1
		if not (n1 and n1 >= 1 and n1 <= 3600) then return addError(cx, L["wait takes 1 to 3600 seconds."]) end
	elseif verb == "task" then
		local text = a and a.q and a.v or restOf(line):gsub("%s*%-%-.*$", "")
		if text == "" then return addError(cx, L["task needs its text, like task \"Equip the new sword\"."]) end
		goal.text = text
		i = a and a.q and 3 or #toks + 1
	elseif verb == "skill" then
		goal.skill, goal.level = a and a.v, tonumber(toks[3] and toks[3].v)
		if not (goal.skill and goal.level) then return addError(cx, L["write skill Mining 75."]) end
		i = 4
	elseif verb == "learn" or verb == "cast" or verb == "craft" then
		goal.spell = n1
		if not n1 then return addError(cx, format(L["%s needs a spell id."], verb)) end
	elseif verb == "rep" then
		local fname = a and a.v
		local standing = toks[3] and (STANDINGS[toks[3].v:lower()] or tonumber(toks[3].v))
		local id = fname and factionId(fname)
		if not (id and standing) then return addError(cx, L["write rep \"Faction name\" Friendly (a faction the Codex knows)."]) end
		goal.faction, goal.factionName, goal.standing = id, (tonumber(fname) and (codexName("faction", id) or fname)) or fname, standing
		i = 4
	elseif verb == "achieve" then
		goal.achievement = n1
		if not n1 then return addError(cx, L["achieve needs an achievement id."]) end
	elseif verb == "level" then
		local lv, frac = (a1 or ""):match("^(%d+)%.?(%d*)$")
		if not lv then return addError(cx, L["level takes a level, like level 12 or level 12.5."]) end
		goal.level = tonumber(lv)
		if frac ~= "" and tonumber("0." .. frac) > 0 then goal.frac = tonumber("0." .. frac) end
	elseif PLACE_VERBS[verb] then
		i = 2
	end
	if not readMods(cx, goal, toks, i, verb) then return nil end
	return finishGoal(cx, goal, verb)
end

local HEADER = { guide = true, title = true, levels = true, zone = true, faction = true, race = true, class = true,
	category = true, folder = true, keywords = true, collects = true, reward = true, why = true, author = true,
	version = true, coords = true, next = true, pitch = true, pro = true, con = true }

local function header(cx, def, kw, toks, raw)
	if kw == "guide" then
		local id = toks[2] and toks[2].v
		if not (id and id:find("^[a-z0-9][a-z0-9%-]*/[a-z0-9][a-z0-9%-]*$")) then
			return addError(cx, L["the guide's id is yourname/guide-name: lower-case letters, digits and hyphens, one slash."])
		end
		local prefix = id:match("^([^/]+)/")
		local reserved = ns.Guides and ns.Guides.RESERVED
		if #prefix < 2 or #prefix > 32 or (reserved and reserved[prefix]) then
			return addError(cx, format(L["%s/ is not yours to use: start the id with your own name."], prefix))
		end
		def.id = id
	elseif kw == "title" then
		def.title = unquote(raw)
	elseif kw == "levels" then
		local a, b = raw:match("^(%d+)%s*%-%s*(%d+)$")
		if not a then
			a = raw:match("^(%d+)$")
			b = a
		end
		a, b = tonumber(a), tonumber(b)
		if not a or a < 1 or a > b then return addError(cx, L["levels is two levels, like levels 1-6."]) end
		def.minLevel, def.maxLevel = a, b
	elseif kw == "zone" then
		local map = zoneArg(cx, raw)
		if map then
			def.zone, def.zoneName = map, mapName(map)
			cx.zone = map
		end
	elseif kw == "faction" then
		local f = FACTIONS[raw:lower()]
		if not f then return addError(cx, L["faction is Alliance or Horde."]) end
		def.faction = f
	elseif kw == "race" or kw == "class" then
		local only, bad = conditions(words(toks, 2))
		if not only then return addError(cx, format(L["%s is not a race or class."], bad)) end
		if only.races then def.races = only.races end
		if only.classes then def.classes = only.classes end
	elseif kw == "category" then
		local c = CATEGORIES[raw:lower()]
		if not c then return addError(cx, L["category is Leveling, Class, Professions, Reputation, Legacy, Exploration, Collectibles, Miscellaneous or Dungeons."]) end
		def.category = c
	elseif kw == "folder" then
		def.folder = unquote(raw)
	elseif kw == "keywords" then
		def.keywords = {}
		for part in raw:gmatch("[^,]+") do
			local w = part:match("^%s*(.-)%s*$")
			if w ~= "" then def.keywords[#def.keywords + 1] = w end
		end
		if #def.keywords == 0 then def.keywords = nil end
	elseif kw == "collects" then
		local list = numbers(raw)
		if not list or #list == 0 then return addError(cx, L["collects takes item ids."]) end
		def.collects = list
	elseif kw == "reward" then
		local what = toks[2] and toks[2].v:lower()
		def.reward = def.reward or {}
		if what == "item" then
			local list = numbers(raw:match("^%S+%s+(.*)$"))
			if not list or #list == 0 then return addError(cx, L["reward item takes item ids."]) end
			for _, id in ipairs(list) do def.reward[#def.reward + 1] = { item = id, itemName = itemName(id) } end
		elseif what == "spell" then
			local id = tonumber(toks[3] and toks[3].v)
			if not id then return addError(cx, L["reward spell takes a spell id."]) end
			def.reward[#def.reward + 1] = { spell = id, spellName = (toks[4] and toks[4].q and toks[4].v) or spellName(id) }
		elseif what == "text" then
			def.reward[#def.reward + 1] = { text = raw:match("^%S+%s+(.+)$") }
		else
			return addError(cx, L["reward is reward item, reward spell or reward text."])
		end
	elseif kw == "why" then
		def.why = unquote(raw)
	elseif kw == "author" then
		def.author = unquote(raw)
	elseif kw == "version" then
		def.version = tonumber(raw)
		if not def.version then return addError(cx, L["version is a number."]) end
	elseif kw == "coords" then
		local c = raw:lower()
		if c ~= "era" and c ~= "live" then return addError(cx, L["coords is era or live."]) end
		cx.era = c == "era"
	elseif kw == "next" then
		local ids, rest = raw:match("^(.-)%s+when%s+(.+)$")
		ids = ids or raw
		cx.next = cx.next or {}
		for part in ids:gmatch("[^,%s]+") do
			if not part:find("^[a-z0-9_%-]+/[a-z0-9_%-/]+$") then return addError(cx, format(L["%s is not a guide id."], part)) end
			cx.next[#cx.next + 1] = part
			if rest then
				local ptoks = tokenize(rest)
				local p = ptoks and predicate(cx, ptoks, 1)
				if not p then return nil end
				cx.nextWhen = cx.nextWhen or {}
				cx.nextWhen[part] = { p }
			end
		end
	elseif kw == "pitch" then
		def.pitch = unquote(raw)
	elseif kw == "pro" or kw == "con" then
		local key = kw .. "s"
		def[key] = def[key] or {}
		def[key][#def[key] + 1] = unquote(raw)
	end
end

local function inStep(cx, step, kw, line)
	local raw = restOf(line)
	if kw == "tip" then
		if raw ~= "" then step.psTips[#step.psTips + 1] = raw end
	elseif kw == "note" then
		if raw == "" then return addError(cx, L["note needs its text."]) end
		step.goals[#step.goals + 1] = { t = "note", text = raw }
	elseif kw == "image" then
		addWarning(cx, L["a picture needs a guide addon's folder: left out."])
	elseif kw == "background" or kw == "loop" then
		addWarning(cx, format(L["%s is not played by the Studio Writer yet: left out."], kw))
	elseif kw == "zone" then
		local map = zoneArg(cx, raw)
		if map then cx.zone = map end
	elseif kw == "label" then
		if not raw:find("^[%w_%-]+$") then return addError(cx, L["a label is one word: letters, digits, - and _."]) end
		step.label = raw
	elseif kw == "along" then
		if raw == "" then
			step.along = true
		else
			local l = raw:match("^until%s+([%w_%-]+)$")
			if not l then return addError(cx, L["write along, or along until <label>."]) end
			step.along = l
		end
	elseif kw == "only" then
		local toks, why = tokenize(line)
		if not toks then return addError(cx, why) end
		local only, bad = conditions(words(toks, 2))
		if not only or #toks < 2 then return addError(cx, format(L["%s is not a race, class or faction."], tostring(bad or "?"))) end
		step.only = only
	elseif kw == "when" then
		local toks, why = tokenize(line)
		if not toks then return addError(cx, why) end
		local p = predicate(cx, toks, 2)
		if p then
			step.when = step.when or {}
			step.when[#step.when + 1] = p
		end
	elseif kw == "skipto" then
		local toks, why = tokenize(line)
		if not toks then return addError(cx, why) end
		local label = toks[2] and toks[2].v
		if not (label and toks[3] and toks[3].v:lower() == "when") then return addError(cx, L["write skipto <label> when <condition>."]) end
		local p = predicate(cx, toks, 4)
		if p then
			step.skipto = step.skipto or {}
			step.skipto[#step.skipto + 1] = { to = label, when = p }
		end
	else
		local toks, note = tokenize(line)
		if not toks then return addError(cx, note) end
		if kw == "gossip" then
			local last = step.goals[#step.goals]
			local id = tonumber(toks[2] and toks[2].v)
			if not (last and id) then return addError(cx, L["gossip <id> goes under the talk it belongs to."]) end
			last.gossip = id
			return
		end
		local goal = compileGoal(cx, kw, toks, line)
		if goal then
			if note and note ~= "" then goal.note = note end
			step.goals[#step.goals + 1] = goal
		end
	end
end

local function finishStep(cx, step)
	if not step then return end
	if #step.goals == 0 then
		local at = cx.line
		cx.line = step.psLine
		addError(cx, L["this step has no goals."])
		cx.line = at
	end
	if #step.psTips > 0 then step.note = concat(step.psTips, " ") end
	step.psTips, step.psLine = nil, nil
end

function Studio.Compile(text)
	local cx = { errors = {}, warnings = {}, era = true, line = 0, from = playerPoint() }
	local def, steps = {}, {}
	local step
	for raw in ((text or "") .. "\n"):gmatch("([^\n]*)\n") do
		cx.line = cx.line + 1
		local line = (raw:gsub("\r$", ""))
		local trimmed = line:match("^%s*(.-)%s*$")
		if trimmed ~= "" and trimmed:sub(1, 1) ~= "#" then
			local kw = trimmed:match("^(%S+)"):lower()
			if kw == "step" then
				finishStep(cx, step)
				step = { goals = {}, psTips = {}, psLine = cx.line }
				local title = restOf(trimmed)
				if title ~= "" then step.title = unquote(title) end
				steps[#steps + 1] = step
			elseif not step then
				if HEADER[kw] then
					local toks, why = tokenize(trimmed)
					if toks then header(cx, def, kw, toks, restOf(trimmed)) else addError(cx, why) end
				else
					addError(cx, format(L["%s is not a header line; steps start with a step line."], trimmed:match("^(%S+)")))
				end
			else
				inStep(cx, step, kw, trimmed)
			end
		end
	end
	finishStep(cx, step)
	cx.line = 1
	if not def.id then addError(cx, L["the guide line is missing (guide yourname/guide-name)."]) end
	if not def.title then addError(cx, L["the title line is missing."]) end
	if not def.minLevel then addError(cx, L["the levels line is missing (levels 1-6)."]) end
	if not def.zone then addError(cx, L["the zone line is missing (zone Elwynn Forest)."]) end
	if #steps == 0 then addError(cx, L["the guide has no steps yet."]) end
	if cx.next then
		def.next = cx.next[1]
		if #cx.next > 1 or cx.nextWhen then def.nextChoices = cx.next end
		def.nextWhen = cx.nextWhen
	end
	if #cx.errors > 0 then return nil, cx.errors end
	def.steps = steps
	local err = ns.Guides.Validate(def)
	if err then return nil, { format(L["The guide was refused: %s."], err) } end
	return def, nil, cx.warnings
end

---------------------------------------------------------------------------
-- Drafts and playing
---------------------------------------------------------------------------

local function titleOf(text)
	local t = ("\n" .. (text or "")):match("\n[ \t]*title[ \t]+([^\r\n]+)")
	return t and unquote(t:match("^(.-)%s*$")) or nil
end
Studio.TitleOf = titleOf

local function idOf(text)
	return ("\n" .. (text or "")):match("\n[ \t]*guide[ \t]+(%S+)")
end

function Studio.Drafts()
	local out = {}
	for key, d in pairs(store().drafts) do
		if type(d) == "table" and type(d.text) == "string" then
			out[#out + 1] = { key = key, title = titleOf(d.text), n = tonumber(d.n) or 0, published = d.published }
		end
	end
	sort(out, function(a, b)
		if a.n ~= b.n then return a.n > b.n end
		return tostring(a.key) < tostring(b.key)
	end)
	return out
end

function Studio.Draft(key)
	local d = key and store().drafts[key]
	return type(d) == "table" and d.text or nil
end

function Studio.SaveDraft(key, text)
	local d = key and store().drafts[key]
	if type(d) == "table" then d.text = text or "" end
end

-- The author part of a guide id: the character's name in a-z and 0-9.
local function authorId()
	local name = (UnitName and UnitName("player")) or ""
	local id = name:lower():gsub("[^a-z0-9]", "")
	if #id < 2 then id = "my" end
	if #id > 24 then id = id:sub(1, 24) end
	local reserved = ns.Guides and ns.Guides.RESERVED
	if reserved and reserved[id] then id = id .. "-guides" end
	return id
end

local function slug(s)
	local out = (s or ""):lower():gsub("[^a-z0-9]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")
	if out == "" then out = "guide" end
	return (out:sub(1, 40):gsub("%-+$", ""))
end

function Studio.Template()
	local p = playerPoint()
	local level = UnitLevel and UnitLevel("player") or 1
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	local zone = p and p.map and zoneLine(p.map)
	local lines = {
		"guide " .. authorId() .. "/my-guide-" .. (store().next),
		"title " .. L["My guide"],
		"author " .. ((UnitName and UnitName("player")) or "me"),
		format("levels %d-%d", level, level + 2),
	}
	if faction == "Alliance" or faction == "Horde" then lines[#lines + 1] = "faction " .. faction end
	lines[#lines + 1] = zone or "zone map 1429"
	lines[#lines + 1] = "coords live"
	lines[#lines + 1] = ""
	lines[#lines + 1] = "step " .. L["Getting started"]
	lines[#lines + 1] = "  tip " .. L["Write what the player should know here."]
	if p and p.x then
		lines[#lines + 1] = "  goto " .. xy(p.x, p.y) .. ' "' .. L["Start here"] .. '"'
	else
		lines[#lines + 1] = "  note " .. L["Add goals: accept, kill, collect, turnin, goto..."]
	end
	return concat(lines, "\n") .. "\n"
end

function Studio.NewDraft(text)
	local s = store()
	local n = s.next
	local key = "d" .. n
	s.drafts[key] = { text = text or Studio.Template(), n = n }
	s.next = n + 1
	return key
end

local function register(def)
	local d = copy(def)
	d.pack, d.license = PACK, LICENSE
	return ns.RegisterGuide(d)
end

local problems = {} -- published id -> why it did not register at login
function Studio.Problem(id) return problems[id] end

-- Takes a published guide out of the game (not out of the Import page's store).
local function unpublish(id)
	local s = store()
	if not s.published[id] then return end
	s.published[id] = nil
	problems[id] = nil
	local imports = ns.DB().imports
	if not (type(imports) == "table" and imports[id]) and ns.Guides.DropImported then ns.Guides.DropImported(id) end
	ns.Fire("PACKS_CHANGED", PACK)
end
Studio.Unpublish = unpublish

function Studio.DeleteDraft(key)
	local s = store()
	local d = key and s.drafts[key]
	if type(d) ~= "table" then return end
	s.drafts[key] = nil
	if d.published then
		local still = false
		for _, o in pairs(s.drafts) do
			if type(o) == "table" and o.published == d.published then still = true end
		end
		if not still then unpublish(d.published) end
	end
end

function Studio.Published(id) return store().published[id] ~= nil end

function Studio.Play(text, key)
	local def, errors = Studio.Compile(text)
	if not def then return false, errors end
	local id = def.id
	local held = ns.Guides.Get(id)
	if held and held.pack ~= PACK then
		return false, { format(L["%s is the id of a guide from %s: give yours another id on its guide line."], id, tostring(held.pack)) }
	end
	local ok, err = register(def)
	if not ok then return false, { format(L["The guide was refused: %s."], tostring(err)) } end
	local s = store()
	s.published[id] = { format = FORMAT, license = LICENSE, guide = copy(def) }
	problems[id] = nil
	local d = key and s.drafts[key]
	if type(d) == "table" then
		local before = d.published
		d.published = id
		if before and before ~= id then unpublish(before) end
	end
	ns.Fire("PACKS_CHANGED", PACK)
	return true, nil, id
end

-- At login (Guides.lua, after Import.Load): every kept guide registers again.
function Studio.Load()
	local s = store()
	for id, e in pairs(s.published) do
		if type(id) == "string" and type(e) == "table" and type(e.guide) == "table" then
			local ok, err = register(e.guide)
			problems[id] = not ok and tostring(err) or nil
			if not ok then ns.Debug(("studio %s: %s"):format(id, tostring(err))) end
		else
			s.published[id] = nil
		end
	end
end

---------------------------------------------------------------------------
-- Sharing: an import string (Core/Import.lua's format) of a compiled guide
---------------------------------------------------------------------------

local function jsonString(s)
	return '"' .. s:gsub('[%c"\\]', function(c)
		if c == '"' then return '\\"' end
		if c == "\\" then return "\\\\" end
		if c == "\n" then return "\\n" end
		if c == "\t" then return "\\t" end
		return format("\\u%04x", c:byte())
	end) .. '"'
end

local function json(v, out)
	local t = type(v)
	if t == "table" then
		if v[1] ~= nil then
			out[#out + 1] = "["
			for i = 1, #v do
				if i > 1 then out[#out + 1] = "," end
				json(v[i], out)
			end
			out[#out + 1] = "]"
		else
			local keys = {}
			for k in pairs(v) do keys[#keys + 1] = tostring(k) end
			sort(keys)
			out[#out + 1] = "{"
			for i, k in ipairs(keys) do
				if i > 1 then out[#out + 1] = "," end
				out[#out + 1] = jsonString(k)
				out[#out + 1] = ":"
				local val = v[k]
				if val == nil then val = v[tonumber(k)] end
				json(val, out)
			end
			out[#out + 1] = "}"
		end
	elseif t == "string" then
		out[#out + 1] = jsonString(v)
	elseif t == "number" then
		out[#out + 1] = (v == floor(v) and v > -1e15 and v < 1e15) and format("%d", v) or format("%.14g", v)
	elseif t == "boolean" then
		out[#out + 1] = v and "true" or "false"
	else
		out[#out + 1] = "null"
	end
end

function Studio.ShareString(text)
	local def, errors = Studio.Compile(text)
	if not def then return nil, errors[1] end
	local I = ns.Import
	local limit = I and I.LIMITS and I.LIMITS.steps or 60
	if #def.steps > limit then
		return nil, format(L["An import string holds %d steps at most; this guide has %d. It still plays here with Save & play."], limit, #def.steps)
	end
	local enc = C_EncodingUtil
	if not (I and type(enc) == "table" and enc.CompressString and enc.EncodeBase64) then
		return nil, L["This game client cannot write import strings."]
	end
	local out = {}
	json({ format = FORMAT, license = LICENSE, guide = def }, out)
	local raw = concat(out)
	local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
	local ok, packed = pcall(enc.CompressString, raw, method)
	if not ok or type(packed) ~= "string" then return nil, L["This game client cannot write import strings."] end
	local ok2, body = pcall(enc.EncodeBase64, packed)
	if not ok2 or type(body) ~= "string" then return nil, L["This game client cannot write import strings."] end
	local s = "!PS1!" .. I.Adler32(raw) .. "!" .. body
	local entry, why = I.Decode(s)
	if not entry then return nil, why end
	return s
end

---------------------------------------------------------------------------
-- The Recorder's records (read only)
---------------------------------------------------------------------------

local function recorderDB()
	local db = _G.NolvusRecorderDB
	return type(db) == "table" and type(db.chunks) == "table" and db or nil
end

function Studio.RecorderLoaded()
	return (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Nolvus_Recorder")) and true or false
end

local function split(line)
	local out, i = {}, 1
	while true do
		local j = line:find("\t", i, true)
		if not j then
			out[#out + 1] = line:sub(i)
			return out
		end
		out[#out + 1] = line:sub(i, j - 1)
		i = j + 1
	end
end

local SESSION_GAP = 20 * 60 -- seconds without a record that end a session

-- The chunks grouped into play sessions (one character, no long gap),
-- newest first: { char, first, last, seqs, race, class, faction, minLevel, maxLevel, accepts, turnins }.
function Studio.Sessions()
	local db = recorderDB()
	if not db then return {} end
	local seqs = {}
	for seq, text in pairs(db.chunks) do
		if type(seq) == "number" and type(text) == "string" then seqs[#seqs + 1] = seq end
	end
	sort(seqs)
	local list, cur = {}, nil
	for _, seq in ipairs(seqs) do
		local text = db.chunks[seq]
		local head = split(text:match("^[^\n]*"))
		local epoch, char = tonumber(head[4]), head[5]
		if head[1] == "chunk" and epoch then
			local tail = split(text:match("([^\n]*)$"))
			local last = epoch + (tonumber(tail[2]) or 0) / 10
			if not cur or cur.char ~= char or epoch - cur.last > SESSION_GAP then
				cur = { char = char, first = epoch, last = last, seqs = {}, accepts = 0, turnins = 0 }
				list[#list + 1] = cur
			end
			cur.seqs[#cur.seqs + 1] = seq
			if last > cur.last then cur.last = last end
			cur.accepts = cur.accepts + select(2, text:gsub("\naccept\t", "\n"))
			cur.turnins = cur.turnins + select(2, text:gsub("\nturnin\t", "\n"))
			local s = text:match("\nsession\t([^\n]*)")
			if s then
				local f = split(s)
				cur.race, cur.class, cur.faction = cur.race or f[3], cur.class or f[4], cur.faction or f[5]
				local lv = tonumber(f[7])
				if lv then
					cur.minLevel = cur.minLevel and math.min(cur.minLevel, lv) or lv
					cur.maxLevel = cur.maxLevel and math.max(cur.maxLevel, lv) or lv
				end
			end
			for lv in text:gmatch("\nlevel\t[^\t]*\t(%d+)") do
				lv = tonumber(lv)
				if lv and cur.maxLevel and lv > cur.maxLevel then cur.maxLevel = lv end
			end
		end
	end
	local out = {}
	for i = #list, 1, -1 do out[#out + 1] = list[i] end
	return out
end

-- A session's records in order: { k, t, f } (f[3] on: the kind's fields).
local function records(session)
	local db = recorderDB()
	local out = {}
	if not (db and session) then return out end
	for _, seq in ipairs(session.seqs) do
		local text = db.chunks[seq]
		if type(text) == "string" then
			local epoch
			for line in text:gmatch("[^\n]+") do
				local f = split(line)
				local dt = tonumber(f[2])
				if f[1] == "chunk" then
					epoch = tonumber(f[4])
				elseif epoch and dt then
					out[#out + 1] = { k = f[1], t = epoch + dt / 10, f = f }
				end
			end
		end
	end
	return out
end

-- The P fields from f[i]: map, x, y in percent | nil.
local function pos(f, i)
	local map, x, y = tonumber(f[i]), tonumber(f[i + 1]), tonumber(f[i + 2])
	if map and x and y then return map, x / 100, y / 100 end
	return nil
end

-- A flight point's name from the client's taxi data -> "Stormwind" | nil.
local function taxiName(node, map)
	local name = ns.Names and ns.Names.Taxi(node)
	if not name and map and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap then
		local ok, nodes = pcall(C_TaxiMap.GetTaxiNodesForMap, map)
		if ok and type(nodes) == "table" then
			for _, n in ipairs(nodes) do
				if n.nodeID == node then name = n.name end
			end
		end
	end
	return name and (name:match("^([^,]+)") or name) or nil
end

local HEARTH_SPELL, HEARTH_ITEM = 8690, 6948

-- The goals a session holds, in the order they happened: { kind, line, map,
-- x, y, label, title, newStep }. `line` is the goal without its place.
local function walk(session)
	local recs = records(session)
	local objTypes, killNpc, objDone, seenObj, completed = {}, {}, {}, {}, {}
	-- First pass: what is only known once the session is read through.
	for _, r in ipairs(recs) do
		local f = r.f
		if r.k == "text" then
			local q = tonumber(f[3])
			if q and f[4] and f[4] ~= "" then recTitles[q] = f[4] end
		elseif r.k == "objectives" then
			local q = tonumber(f[3])
			if q and f[4] then
				local list = {}
				for part in (f[4] .. ";"):gmatch("([^;]*);") do
					local kind, req, text = part:match("^([^:]*):([^:]*):?(.*)$")
					list[#list + 1] = { kind = kind, req = tonumber(req), text = text }
				end
				objTypes[q] = list
			end
		elseif r.k == "kill" and f[12] and f[12] ~= "" then
			local npc = tonumber(f[3])
			for q, oi in f[12]:gmatch("(%d+):(%d+)") do
				local key = q .. ":" .. oi
				if npc and not killNpc[key] then killNpc[key] = npc end
			end
		elseif r.k == "progress" then
			local key = f[3] .. ":" .. f[4]
			local map, x, y = pos(f, 7)
			local d = objDone[key]
			if not d then
				d = { req = tonumber(f[6]), n = 0, sx = 0, sy = 0 }
				objDone[key] = d
			end
			if map and (not d.map or d.map == map) then
				d.map = map
				d.sx, d.sy, d.n = d.sx + x, d.sy + y, d.n + 1
			end
		end
	end
	local items = {}
	local subzone, zoneName, lastMap, lastX, lastY
	local known, bound = {}, nil
	local pendingFly, pendingHearth
	local function add(it)
		items[#items + 1] = it
		return it
	end
	for _, r in ipairs(recs) do
		local k, f = r.k, r.f
		if k == "zone" then
			subzone = f[7] ~= "" and f[7] or nil
			zoneName = f[6] ~= "" and f[6] or nil
			local place = subzone or zoneName
			if pendingFly and place then
				pendingFly.line = format('fly "%s"', pendingFly.psName or place)
				pendingFly.label = L["Fly to"] .. " " .. (pendingFly.psName or place)
				pendingFly.title = pendingFly.label
				pendingFly = nil
			end
			if pendingHearth and place then
				local to = pendingHearth.psName or place
				pendingHearth.line = format('hearth "%s"', to)
				pendingHearth.label = L["Hearth to"] .. " " .. to
				pendingHearth.title = pendingHearth.label
				pendingHearth = nil
			end
		end
		local map, x, y
		if k == "accept" or k == "turnin" then map, x, y = pos(f, 6)
		elseif k == "progress" then map, x, y = pos(f, 7)
		elseif k == "flightmaster" or k == "bind" or k == "trainer" or k == "vendor" then map, x, y = pos(f, 4)
		elseif k == "mark" or k == "zone" then map, x, y = pos(f, 3)
		elseif k == "cast" then map, x, y = pos(f, 5)
		elseif k == "pos" then map, x, y = pos(f, 3)
		end
		if map then lastMap, lastX, lastY = map, x, y end
		if k == "accept" or k == "turnin" then
			local q, ck, cid = tonumber(f[3]), f[4], tonumber(f[5])
			if q then
				local title = questTitle(q)
				local who = ""
				local giver
				if ck == "c" and cid then who, giver = " npc " .. cid, npcName(cid)
				elseif ck == "o" and cid then who, giver = " object " .. cid, objName(cid)
				elseif ck == "i" and cid and k == "accept" then who = " item " .. cid end
				add({ kind = k, line = format('%s %d "%s"%s', k, q, (title:gsub('"', "'")), who), map = map, x = x, y = y,
					label = (k == "accept" and L["Accept"] or L["Turn in"]) .. ": " .. title, title = giver or title })
			end
		elseif k == "progress" then
			local q, oi = tonumber(f[3]), tonumber(f[4])
			local key = f[3] .. ":" .. f[4]
			if q and oi and not seenObj[key] then
				seenObj[key] = true
				local d = objDone[key]
				local req = d and d.req
				local ot = objTypes[q] and objTypes[q][oi]
				local r0 = questRecord(q)
				local co = r0 and type(r0.objectives) == "table" and r0.objectives[oi] or nil
				local line, label, kind
				local title = questTitle(q)
				local count = req and req > 1 and (" x" .. req) or ""
				local npc = killNpc[key] or (co and co.type == "kill" and co.id)
				if (ot and ot.kind == "monster" or co and co.type == "kill") and npc then
					kind, line = "kill", format("kill %d%s quest %d.%d", npc, count, q, oi)
					label = L["Kill"] .. ": " .. npcName(npc) .. (req and req > 1 and (" \195\151" .. req) or "")
				elseif (ot and ot.kind == "item" or co and co.type == "item") and co and co.type == "item" and co.id then
					kind, line = "collect", format("collect %d x%d quest %d.%d", co.id, req or 1, q, oi)
					label = L["Collect"] .. ": " .. itemName(co.id) .. " \195\151" .. (req or 1)
				elseif co and co.type == "object" and co.id then
					kind, line = "interact", format("interact %d quest %d.%d", co.id, q, oi)
					label = L["Use"] .. ": " .. objName(co.id)
				elseif not completed[q] then
					completed[q] = true
					kind, line = "complete", format('complete %d "%s"', q, (title:gsub('"', "'")))
					label = L["Complete"] .. ": " .. title
				end
				if line then
					local ax, ay, am = x, y, map
					if d and d.n > 0 then am, ax, ay = d.map, d.sx / d.n, d.sy / d.n end
					add({ kind = kind, line = line, map = am, x = ax, y = ay, label = label .. "  (" .. title .. ")", title = title })
				end
			end
		elseif k == "complete" then
			local q = tonumber(f[3])
			local any = false
			for key in pairs(seenObj) do
				if key:match("^(%d+):") == f[3] then any = true end
			end
			if q and not any and not completed[q] then
				completed[q] = true
				local title = questTitle(q)
				add({ kind = "complete", line = format('complete %d "%s"', q, (title:gsub('"', "'"))), map = lastMap, x = lastX, y = lastY,
					label = L["Complete"] .. ": " .. title, title = title })
			end
		elseif k == "abandon" then
			local q = tonumber(f[3])
			if q then add({ kind = "abandon", line = format("abandon %d", q), label = L["Abandon"] .. ": " .. questTitle(q) }) end
		elseif k == "flightmaster" then
			local node = tonumber(f[7])
			if node and not known[node] then
				local name = taxiName(node, map) or subzone or zoneName
				if name then
					add({ kind = "getfp", line = format('getfp "%s"', name), map = map, x = x, y = y, label = L["Flight path"] .. ": " .. name })
				end
			end
			for id in (f[8] or ""):gmatch("%d+") do known[tonumber(id)] = true end
			if node then known[node] = true end
		elseif k == "taxi" then
			local to = tonumber(f[4])
			local name = to and taxiName(to, lastMap)
			pendingFly = add({ kind = "fly", newStep = true, psName = name, line = name and format('fly "%s"', name) or nil,
				label = L["Fly to"] .. " " .. (name or "?"), title = name and (L["Fly to"] .. " " .. name) or nil })
		elseif k == "bind" then
			local place = subzone or zoneName
			if place then
				bound = place
				add({ kind = "sethome", line = format('sethome "%s"', place), map = map, x = x, y = y, label = L["Set your hearth"] .. ": " .. place })
			end
		elseif k == "cast" then
			local spell, item = tonumber(f[3]), tonumber(f[4])
			if spell == HEARTH_SPELL or item == HEARTH_ITEM then
				pendingHearth = add({ kind = "hearth", newStep = true, psName = bound, line = bound and format('hearth "%s"', bound) or nil,
					label = L["Hearth to"] .. " " .. (bound or "?"), title = bound and (L["Hearth to"] .. " " .. bound) or nil })
			end
		elseif k == "mark" then
			local text = f[6]
			if text and text ~= "" and not text:find("^trail ") then
				add({ kind = "mark", newStep = true, map = map, x = x, y = y, title = text, label = L["Mark"] .. ": " .. text })
			end
		elseif k == "trainer" then
			local npc = tonumber(f[3])
			if npc then add({ kind = "train", line = format("train %d", npc), map = map, x = x, y = y, label = L["Trainer"] .. ": " .. npcName(npc) }) end
		elseif k == "vendor" then
			local npc = tonumber(f[3])
			if npc then add({ kind = "vendor", line = format("vendor %d", npc), map = map, x = x, y = y, label = L["Vendor"] .. ": " .. npcName(npc) }) end
		elseif k == "level" then
			local lv = tonumber(f[3])
			if lv then add({ kind = "level", line = format("level %d", lv), label = L["Level"] .. " " .. lv, level = lv }) end
		end
	end
	return items
end

local ICONS = {
	accept = "icon-accept", turnin = "icon-turnin", kill = "icon-kill", collect = "icon-collect", interact = "icon-interact",
	complete = "icon-complete", abandon = "cross", getfp = "icon-getfp", fly = "icon-fly", sethome = "icon-sethome",
	hearth = "icon-hearth", mark = "flag", train = "icon-train", vendor = "icon-vendor", level = "icon-level",
}

function Studio.Events(session)
	local out = {}
	for _, it in ipairs(walk(session)) do
		if it.line or it.kind == "mark" then
			out[#out + 1] = { kind = it.kind, label = it.label, icon = ICONS[it.kind] or "icon-note", item = it }
		end
	end
	return out
end

-- One event as a line to put in a guide, its place written for the zone in
-- force there (`zoneMap`).
function Studio.EventLine(it, zoneMap)
	if it.kind == "mark" then return "step " .. (it.title or L["New step"]) end
	local l = "  " .. it.line
	if it.map and it.x then
		l = l .. " @" .. xy(it.x, it.y)
		if it.map ~= zoneMap then l = l .. " map " .. it.map end
	end
	return l
end

-- The zone in force at byte `pos` of text: the last zone line before it.
function Studio.ZoneAt(text, at)
	local before = (text or ""):sub(1, at or #(text or ""))
	local map
	for line in (before .. "\n"):gmatch("([^\n]*)\n") do
		local z = line:match("^%s*zone%s+(.-)%s*$")
		if z then
			local id = z:match("^map%s+(%d+)$")
			map = tonumber(id) or zoneByName(unquote(z)) or map
		end
	end
	return map
end

local SPLIT_YARDS = 120

local function far(a, b)
	if not (a and b and a.map and b.map and a.x and b.x) then return false end
	if a.map ~= b.map then return true end
	local dx, dy = a.x - b.x, a.y - b.y
	local w, h
	if C_Map and C_Map.GetMapWorldSize then w, h = C_Map.GetMapWorldSize(a.map) end
	if w and h and w > 0 and h > 0 then dx, dy = dx * w / 100, dy * h / 100 else dx, dy = dx * 30, dy * 30 end
	return (dx * dx + dy * dy) ^ 0.5 > SPLIT_YARDS
end

-- A whole guide (or, bodyOnly, its steps) from a session.
function Studio.FromSession(session, bodyOnly, zoneMap)
	local items = walk(session)
	local steps, cur = {}, nil
	local firstMap
	local lo, hi = session.minLevel, session.maxLevel
	for _, it in ipairs(items) do
		if it.level then
			hi = math.max(hi or it.level, it.level)
		elseif it.line or it.kind == "mark" then
			local placed = it.kind ~= "mark" and it.map and it.x and it or nil
			if not cur or it.newStep or (placed and cur.anchor and far(cur.anchor, placed)) then
				cur = { goals = {}, title = it.title, mark = it.kind == "mark" and it.map and it.x and it or nil }
				steps[#steps + 1] = cur
			end
			if placed and not cur.anchor then cur.anchor = placed end
			cur.title = cur.title or it.title or it.label
			if it.line then cur.goals[#cur.goals + 1] = it end
			firstMap = firstMap or (placed and it.map)
		end
	end
	local out = {}
	local sticky = zoneMap
	if not bodyOnly then
		local zone = firstMap and mapName(firstMap) or L["My route"]
		lo = lo or (UnitLevel and UnitLevel("player")) or 1
		hi = math.max(hi or lo, lo)
		out[#out + 1] = format("guide %s/%s", authorId(), slug(zone .. "-" .. lo .. "-" .. hi))
		out[#out + 1] = format("title %s (%d-%d)", zone, lo, hi)
		out[#out + 1] = "author " .. ((UnitName and UnitName("player")) or "me")
		out[#out + 1] = format("levels %d-%d", lo, hi)
		if session.faction == "Alliance" or session.faction == "Horde" then out[#out + 1] = "faction " .. session.faction end
		out[#out + 1] = firstMap and zoneLine(firstMap) or "zone map 1429"
		out[#out + 1] = "coords live"
		out[#out + 1] = "# " .. format(L["Made in the Studio Writer from a recording of %s. Read every line, then Save & play."], date("%Y-%m-%d %H:%M", session.first))
		sticky = firstMap
	end
	for _, st in ipairs(steps) do
		st.anchor = st.anchor or st.mark
		if #st.goals > 0 or st.anchor then
			out[#out + 1] = ""
			out[#out + 1] = "step " .. (st.title or L["Next"])
			local map = st.anchor and st.anchor.map
			if map and map ~= sticky then
				out[#out + 1] = "  " .. zoneLine(map)
				sticky = map
			end
			if #st.goals == 0 then
				out[#out + 1] = format('  goto %s "%s"', xy(st.anchor.x, st.anchor.y), ((st.title or ""):gsub('"', "'")))
			end
			for _, it in ipairs(st.goals) do out[#out + 1] = Studio.EventLine(it, sticky) end
		end
	end
	return concat(out, "\n") .. "\n"
end
