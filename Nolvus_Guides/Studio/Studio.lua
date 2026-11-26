-- From Nolvus 2.x (Core\Studio.lua, GPL-3.0): the Studio Writer's guide language, drafts, copies and
-- Recorder sessions. Runs on the 2.x adapter (Legacy\Shim.lua, Screens\Data.lua, Studio\Bridge.lua).
local _, NG = ...
local ADDON, ns = "Nolvus_Guides", NG.Legacy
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

local recTitles = {}

local function questRecord(q)
	local C = codex()
	return C and C.Quest(q) or nil
end

local function dataName(kind, id)
	local D = ns.StudioData
	local blob = D and D[kind]
	if type(blob) ~= "string" or not id then return nil end
	local key = tostring(id) .. "\t"
	local at
	if blob:sub(1, #key) == key then at = 1 else
		local s = blob:find("\n" .. key, 1, true)
		at = s and s + 1
	end
	if not at then return nil end
	local name = blob:match("^[^\t]*\t([^\t\n]*)", at)
	return name ~= "" and name or nil
end
Studio.DataName = dataName

local function questTitle(q)
	local N = ns.Names
	local t = (N and N.Quest(q)) or ns.Compat.GetQuestTitle(q)
	if t then return t end
	local r = questRecord(q)
	return (r and r.title) or recTitles[q] or dataName("quests", q) or (L["Quest"] .. " " .. q)
end

local function codexName(kind, id)
	local C = codex()
	return C and C.Name(kind, id) or nil
end

local function npcName(id)
	return codexName("npc", id) or (ns.Names and ns.Names.Npc(id)) or dataName("npcs", id) or (L["NPC"] .. " " .. id)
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

local zoneIds, zoneList
local function zoneByName(name)
	if not zoneIds then
		zoneIds, zoneList = {}, {}
		if C_Map and C_Map.GetMapInfo then
			for id = 1, 3200 do
				local info = C_Map.GetMapInfo(id)
				if info and type(info.name) == "string" and info.name ~= "" then
					local k = info.name:lower()
					local have = zoneIds[k]
					if not have or (info.mapType == 3 and have.t ~= 3) then zoneIds[k] = { id = id, t = info.mapType } end
					zoneList[#zoneList + 1] = { id = id, name = info.name, t = info.mapType }
				end
			end
		end
	end
	local z = type(name) == "string" and zoneIds[name:lower()]
	return z and z.id or nil
end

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

local NUMBER_MODS = { map = "psMap", npc = "npc", object = "object", item = "item", lvl = "lvl", r = "r", gossip = "gossip", ["until"] = "untilSkill" }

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
	local ok, err = ns.RegisterGuide(d)
	if ok and Studio.Markup then pcall(Studio.Markup, d) end
	return ok, err
end

local problems = {}
function Studio.Problem(id) return problems[id] end

local function unpublish(id)
	local s = store()
	if not s.published[id] then return end
	local held = ns.Guides and ns.Guides.Get and ns.Guides.Get(id)
	if held and held.pack ~= PACK then s.published[id] = nil return end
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
	if d.published and type(s.copies) == "table" then s.copies[d.published] = nil end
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
		return false, { format(L["%s is the id of a guide from %s: give yours another id on its guide line."], id, tostring(held.pack)) .. " " .. L["Built-in guide: copy it to edit."] }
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
	return NG.Recorder ~= nil and NG.Recorder.IsEnabled ~= nil -- the Recorder is part of Nolvus Guides now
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

local SESSION_GAP = 20 * 60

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

local function pos(f, i)
	local map, x, y = tonumber(f[i]), tonumber(f[i + 1]), tonumber(f[i + 2])
	if map and x and y then return map, x / 100, y / 100 end
	return nil
end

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

local function walk(session)
	local recs = records(session)
	local objTypes, killNpc, objDone, seenObj, completed = {}, {}, {}, {}, {}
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

function Studio.EventLine(it, zoneMap)
	if it.kind == "mark" then return "step " .. (it.title or L["New step"]) end
	local l = "  " .. it.line
	if it.map and it.x then
		l = l .. " @" .. xy(it.x, it.y)
		if it.map ~= zoneMap then l = l .. " map " .. it.map end
	end
	return l
end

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

Studio.QuestTitle, Studio.NpcName, Studio.ItemName, Studio.ObjName = questTitle, npcName, itemName, objName
Studio.MapName, Studio.ZoneLine, Studio.Unquote = mapName, zoneLine, unquote
Studio.AuthorId, Studio.Slug, Studio.IdOf = authorId, slug, idOf

function Studio.LogQuests()
	local C, out = ns.Compat, {}
	if not (C and C.GetLogQuests) then return out end
	for _, q in ipairs(C.GetLogQuests()) do
		out[#out + 1] = { id = q, title = C.GetQuestTitle(q) or questTitle(q), objectives = C.GetQuestObjectives(q) or {} }
	end
	return out
end

function Studio.ObjectiveLine(q, oi, o)
	local r = questRecord(q)
	local co = r and type(r.objectives) == "table" and r.objectives[oi] or nil
	local need = (o and tonumber(o.numRequired)) or (co and tonumber(co.count)) or 1
	local count = need > 1 and (" x" .. need) or ""
	if co and co.type == "kill" and co.id then return format("kill %d%s quest %d.%d", co.id, count, q, oi) end
	if co and co.type == "item" and co.id then return format("collect %d x%d quest %d.%d", co.id, need, q, oi) end
	if co and co.type == "object" and co.id then return format("interact %d quest %d.%d", co.id, q, oi) end
	local kind = o and o.type
	local label = o and ns.Compat.ObjectiveLabel and ns.Compat.ObjectiveLabel(o.text) or ""
	if kind == "monster" then
		local npc = ns.Compat.GetNpcID and ns.Compat.GetNpcID("target")
		if npc and UnitCanAttack and UnitCanAttack("player", "target") then return format("kill %d%s quest %d.%d", npc, count, q, oi) end
		if label ~= "" then return format('kill "%s"%s quest %d.%d', (label:gsub('"', "'")), count, q, oi) end
	end
	return format('complete %d "%s"', q, (questTitle(q):gsub('"', "'")))
end

Studio.EXAMPLE_KEY = "example:quest"
Studio.EXAMPLE = table.concat({
	"# EXAMPLE QUEST - read-only. It shows the Studio format, nothing more:",
	"# the quest, NPC and item ids (90001...) are placeholders, not real game data.",
	"guide example/example-quest",
	"title Example Quest 1-2",
	"author Nolvus Studio",
	"version 1",
	"levels 1-2",
	"faction Alliance",
	"category Leveling",
	"zone map 1429",
	"coords live",
	"pitch A short [good]level 1-2[/good] run that shows how a whole guide reads.",
	"why Every kind of line a starter guide uses, in the order you would write them.",
	"pro One person per step, so the window always knows who is next",
	"pro Travel tips that say where to walk, not only coordinates",
	"con Example ids: it does not play as a real route",
	"",
	"step Wake up and meet the camp",
	"  tip You start beside the campfire. Turn around: the [npc]Quartermaster[/npc] stands under the green awning behind you.",
	"  accept 90001 \"Example: Supplies for the Camp\" npc 90101 -- He hands you a crate list; you bring it back at the end.",
	"  accept 90002 \"Example: Wolves at the Fence\" npc 90101",
	"",
	"step Clear the fence line",
	"  tip Walk out past the hay bales, follow the fence to the [place]broken gate[/place] and stay on the road side: the wolves come to you.",
	"  goto 48.2,40.5 \"The broken gate\"",
	"  kill 90201 x6 quest 90002.1 \"Example Wolf\" -- Pull one at a time; two at once hurts at level 1.",
	"  collect 90301 x4 quest 90001.1 \"Example Supply Crate\" -- The crates lean on the fence posts, [b]not[/b] out in the field.",
	"",
	"step Take the shortcut back",
	"  tip Skip the road. Cut across the field toward the windmill, hop the low stone wall, and the camp is straight ahead.",
	"  goto 47.6,42.1 \"Over the low wall\"",
	"  turnin 90002 npc 90101",
	"  turnin 90001 npc 90101",
	"",
	"step Off to town",
	"  tip Take the north path. At the [place]burned wagon[/place] turn right and keep the river on your left until you see the inn sign.",
	"  accept 90003 \"Example: A Letter for the Innkeeper\" npc 90101",
	"  goto 42.1,65.9 \"The inn\"",
	"  turnin 90003 npc 90102",
	"  sethome \"Example Town\" -- Talk to the innkeeper and make this inn your home.",
	"  level 2",
	"",
}, "\n")

local BB_TONES = { quest = "quest", npc = "npc", item = "item", place = "place", spell = "spell", skill = "skill",
	warn = "danger", good = "success", accent = "accent" }
local BB_NAMED = { white = "ffffff", gold = "ffd100", yellow = "ffff40", orange = "ff8020", red = "ff4040",
	green = "40e060", blue = "4aa8ff", purple = "b060ff", pink = "ff70c0", grey = "a0a0a0", gray = "a0a0a0" }
Studio.BB_NAMED, Studio.BB_TONES = BB_NAMED, BB_TONES

local function toneHex(name)
	local T = ns.Theme
	if T and T.Hex then
		local ok, h = pcall(T.Hex, name)
		if ok and type(h) == "string" then return h end
	end
	return "ffffffff"
end

local function colorArg(arg)
	arg = (arg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if BB_NAMED[arg] then return "ff" .. BB_NAMED[arg] end
	if BB_TONES[arg] then return toneHex(BB_TONES[arg]) end
	local h = arg:match("^#?(%x%x%x%x%x%x)$")
	return h and ("ff" .. h) or nil
end

Studio.IconTips = Studio.IconTips or {}

local BB_CLOSES = { b = true, color = true }
function Studio.BB(s)
	if type(s) ~= "string" or not s:find("[", 1, true) then return s end
	local open = 0
	s = s:gsub("%[(/?)(%a+)=?([^%]]*)%]", function(close, tag, arg)
		tag = tag:lower()
		if close == "/" then
			if BB_CLOSES[tag] or BB_TONES[tag] or BB_NAMED[tag] then
				if open > 0 then
					open = open - 1
					return "|r"
				end
				return ""
			end
			return nil
		end
		if tag == "b" then
			open = open + 1
			return "|cffffffff"
		elseif tag == "color" then
			local h = colorArg(arg)
			if not h then return nil end
			open = open + 1
			return "|c" .. h
		elseif BB_TONES[tag] then
			open = open + 1
			return "|c" .. toneHex(BB_TONES[tag])
		elseif BB_NAMED[tag] then
			open = open + 1
			return "|cff" .. BB_NAMED[tag]
		elseif tag == "icon" then
			local spec, tip = (arg or ""):match("^([^:]*):?(.*)$")
			local name = (spec or ""):gsub("[^%w_%-]", "")
			if name == "" then return nil end
			local tex = name:match("^%d+$") and name or ("Interface\\Icons\\" .. name)
			local out = "|T" .. tex .. ":0|t"
			tip = tip and tip:gsub("^%s+", ""):gsub("%s+$", "") or ""
			if tip ~= "" then Studio.IconTips[out] = tip end
			return out
		end
		return nil
	end)
	if open > 0 then s = s .. ("|r"):rep(open) end
	return s
end

function Studio.BBStrip(s)
	if type(s) ~= "string" then return s end
	return (s:gsub("%[/?%a+=?[^%]]*%]", function(m)
		local tag = m:match("^%[/?(%a+)"):lower()
		if tag == "b" or tag == "color" or tag == "icon" or BB_TONES[tag] or BB_NAMED[tag] then return "" end
		return nil
	end))
end

local MARK_SKIP = { id = true, pack = true, next = true, nextChoices = true, license = true }
local function markTree(t, seen)
	seen[t] = true
	for k, v in pairs(t) do
		if not MARK_SKIP[k] then
			if type(v) == "string" then
				if v:find("[", 1, true) then t[k] = Studio.BB(v) end
			elseif type(v) == "table" and not seen[v] then
				markTree(v, seen)
			end
		end
	end
end

function Studio.Markup(def)
	if type(def) ~= "table" then return end
	markTree(def, {})
	local G = ns.Guides
	if G and G.List and def.id then
		for _, h in ipairs(G.List()) do
			if h.id == def.id then
				markTree(h, {})
				break
			end
		end
	end
end

local plugins = {}
local loadedOnce = false

local function registerPlugin(e)
	if type(e.guide) ~= "table" or type(e.guide.id) ~= "string" then return end
	local held = ns.Guides and ns.Guides.Get(e.guide.id)
	if held and held.pack ~= PACK then return end
	local ok, err = register(e.guide)
	if not ok then ns.Debug(("studio plugin %s: %s"):format(e.guide.id, tostring(err))) end
end

function Studio.Plugin(entry)
	if type(entry) ~= "table" or type(entry.source) ~= "string" then return false end
	entry.title = titleOf(entry.source) or (type(entry.guide) == "table" and entry.guide.title) or L["Plugin guide"]
	plugins[#plugins + 1] = entry
	if loadedOnce then registerPlugin(entry) end
	return true
end

function Studio.Plugins() return plugins end

local baseLoad = Studio.Load
function Studio.Load()
	baseLoad()
	loadedOnce = true
	for _, e in ipairs(plugins) do registerPlugin(e) end
end

local function luaValue(v, out, indent)
	local t = type(v)
	if t == "string" then
		out[#out + 1] = format("%q", v)
	elseif t == "number" then
		out[#out + 1] = (v == floor(v) and v > -1e15 and v < 1e15) and format("%d", v) or format("%.14g", v)
	elseif t == "boolean" then
		out[#out + 1] = v and "true" or "false"
	elseif t == "table" then
		local pad = indent .. "\t"
		out[#out + 1] = "{\n"
		local n = #v
		for i = 1, n do
			out[#out + 1] = pad
			luaValue(v[i], out, pad)
			out[#out + 1] = ",\n"
		end
		local keys = {}
		for k in pairs(v) do
			if not (type(k) == "number" and k >= 1 and k <= n and k == floor(k)) then keys[#keys + 1] = k end
		end
		sort(keys, function(a, b) return tostring(a) < tostring(b) end)
		for _, k in ipairs(keys) do
			out[#out + 1] = pad
			if type(k) == "string" and k:find("^[%a_][%w_]*$") then
				out[#out + 1] = k
			else
				out[#out + 1] = "["
				luaValue(k, out, pad)
				out[#out + 1] = "]"
			end
			out[#out + 1] = " = "
			luaValue(v[k], out, pad)
			out[#out + 1] = ",\n"
		end
		out[#out + 1] = indent .. "}"
	else
		out[#out + 1] = "nil"
	end
end

function Studio.PluginFile(text)
	local def, errors = Studio.Compile(text)
	if not def then return nil, errors end
	local level = 2
	while (text or ""):find("]" .. ("="):rep(level) .. "]", 1, true) do level = level + 1 end
	local eq = ("="):rep(level)
	local file = slug(def.id:gsub("/", "-")) .. ".lua"
	local out = {
		"-- Nolvus Studio Writer plugin: " .. (Studio.BBStrip(def.title) or def.id):gsub("[\r\n]", " "),
		"-- Save as Interface\\AddOns\\Nolvus_Guides\\StudioPlugins\\" .. file,
		"-- then add  <Script file=\"" .. file .. "\"/>  to StudioPlugins\\Plugins.xml and /reload.",
		"Nolvus.Studio.Plugin({",
		"\tsource = [" .. eq .. "[\n" .. (text or "") .. "]" .. eq .. "],",
		"\tguide = ",
	}
	local body = {}
	luaValue(def, body, "\t")
	out[#out] = out[#out] .. concat(body) .. ","
	out[#out + 1] = "})"
	return concat(out, "\n") .. "\n", file
end

function Studio.DraftInfo(key)
	local d = key and store().drafts[key]
	return type(d) == "table" and d or nil
end

local FORMAT_ORDER = { "guide", "title", "author", "version", "levels", "faction", "race", "class", "category",
	"zone", "folder", "keywords", "collects", "coords", "next", "pitch", "why", "pro", "con", "reward" }
local FORMAT_RANK = {}
for i, k in ipairs(FORMAT_ORDER) do FORMAT_RANK[k] = i end
local STEP_TEXT = { tip = true, note = true, label = true, along = true, zone = true, image = true, background = true, loop = true }
local STEP_TOKENS = { only = true, when = true, skipto = true, gossip = true }

local function rawWords(s)
	local out, i, n = {}, 1, #s
	while i <= n do
		local c = s:sub(i, i)
		if c:find("%s") then
			i = i + 1
		elseif c == '"' then
			local j, closed = i + 1, false
			while j <= n do
				local d = s:sub(j, j)
				if d == "\\" and j < n then
					j = j + 2
				elseif d == '"' then
					closed = true
					j = j + 1
					break
				else
					j = j + 1
				end
			end
			if not closed then return nil end
			out[#out + 1] = s:sub(i, j - 1)
			i = j
		elseif s:sub(i, i + 1) == "--" then
			return out, (s:sub(i + 2):match("^%s*(.-)%s*$"))
		else
			local j = s:find('[%s"]', i) or n + 1
			out[#out + 1] = s:sub(i, j - 1)
			i = j
		end
	end
	return out, nil
end

local function formatWords(line)
	local words, note = rawWords(line)
	if not words or #words == 0 then return nil end
	words[1] = words[1]:lower()
	local s = concat(words, " ")
	if note and note ~= "" then s = s .. " -- " .. note end
	return s
end

local function keyed(trimmed)
	local kw = trimmed:match("^(%S+)")
	local rest = restOf(trimmed)
	return kw:lower() .. (rest ~= "" and (" " .. rest) or "")
end

Studio.Grammar = {
	VERBS = VERBS, QUEST_VERBS = QUEST_VERBS, ITEM_VERBS = ITEM_VERBS, PLACE_VERBS = PLACE_VERBS,
	HEADER = HEADER, FORMAT_ORDER = FORMAT_ORDER, STEP_TEXT = STEP_TEXT, STEP_TOKENS = STEP_TOKENS,
	MOD_WORDS = MOD_WORDS, NUMBER_MODS = NUMBER_MODS, CATEGORIES = CATEGORIES, FACTIONS = FACTIONS,
	CLASSES = CLASSES, RACES = RACES, STANDINGS = STANDINGS,
	condWord = condWord, coord = coord, money = money, rawWords = rawWords, unquote = unquote,
}
function Studio.MapList()
	zoneByName(nil)
	return zoneList or {}
end
Studio.ZoneByName = zoneByName

function Studio.NameOf(kind, id)
	id = tonumber(id)
	if not id then return nil end
	local t
	if kind == "quest" then t = questTitle(id)
	elseif kind == "npc" then t = npcName(id)
	elseif kind == "item" then t = itemName(id)
	elseif kind == "object" then t = objName(id)
	elseif kind == "spell" then t = spellName(id) end
	return t
end

function Studio.Format(text)
	local lines = {}
	for raw in ((text or "") .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = (raw:gsub("\r$", ""):gsub("%s+$", "")) end
	while #lines > 0 and lines[#lines] == "" do lines[#lines] = nil end
	local head, steps = {}, {}
	local pending = {}
	local cur
	for _, line in ipairs(lines) do
		local trimmed = line:match("^%s*(.-)$")
		local kw = trimmed:match("^(%S+)")
		local low = kw and kw:lower()
		if low == "step" then
			cur = { head = keyed(trimmed), body = {}, pre = pending }
			pending = {}
			steps[#steps + 1] = cur
		elseif not cur then
			if trimmed == "" then
			elseif trimmed:sub(1, 1) == "#" then
				pending[#pending + 1] = trimmed
			else
				local item = { lines = pending, rank = HEADER[low] and (FORMAT_RANK[low] or 900) or 1000 }
				pending = {}
				item.lines[#item.lines + 1] = HEADER[low] and keyed(trimmed) or line
				item.order = #head + 1
				head[#head + 1] = item
			end
		elseif trimmed ~= "" then
			local out
			if trimmed:sub(1, 1) == "#" then
				out = "  " .. trimmed
			elseif STEP_TEXT[low] then
				out = "  " .. keyed(trimmed)
			elseif STEP_TOKENS[low] or VERBS[low] then
				local f = formatWords(trimmed)
				out = f and ("  " .. f) or line
			else
				out = line
			end
			cur.body[#cur.body + 1] = out
		end
	end
	for i, item in ipairs(head) do item.order = item.order or i end
	sort(head, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.order < b.order
	end)
	local out = {}
	for _, item in ipairs(head) do
		for _, l in ipairs(item.lines) do out[#out + 1] = l end
	end
	for _, c in ipairs(pending) do out[#out + 1] = c end
	for _, st in ipairs(steps) do
		if #out > 0 then out[#out + 1] = "" end
		for _, c in ipairs(st.pre) do out[#out + 1] = c end
		out[#out + 1] = st.head
		for _, l in ipairs(st.body) do out[#out + 1] = l end
	end
	if #out == 0 then return "" end
	return concat(out, "\n") .. "\n"
end

do
	local function guideRaw(id)
		local G = ns.Guides
		return G and G.Get and G.Get(id) or nil
	end

	function Studio.IsBuiltIn(id)
		if type(id) ~= "string" then return false end
		local prefix = id:match("^([^/]+)/")
		local reserved = ns.Guides and ns.Guides.RESERVED
		if prefix and reserved and reserved[prefix] then return true end
		local g = guideRaw(id)
		if g == nil or g.pack == PACK then return false end
		if g.pack == "guides" or g.pack == nil then return true end
		local r = ns.Guides.Pack and ns.Guides.Pack(g.pack)
		return r ~= nil and r.internal and true or false
	end

	function Studio.IsMine(id)
		return type(id) == "string" and store().published[id] ~= nil or false
	end

	function Studio.IsCommunity(id)
		if type(id) ~= "string" or Studio.IsMine(id) or Studio.IsBuiltIn(id) then return false end
		local g = guideRaw(id)
		if not g or g.pack == nil or g.pack == "guides" then return false end
		local r = ns.Guides.Pack and ns.Guides.Pack(g.pack)
		return not (r and r.internal)
	end

	function Studio.CanCopy(id)
		return Studio.IsBuiltIn(id) or Studio.IsCommunity(id)
	end

	function Studio.CopyOf(id)
		local c = type(id) == "string" and store().copies and store().copies[id]
		return type(c) == "table" and c or nil
	end

	local function taken(id)
		if guideRaw(id) then return true end
		local s = store()
		if s.published[id] then return true end
		for _, d in pairs(s.drafts) do
			if type(d) == "table" and idOf(d.text) == id then return true end
		end
		return false
	end

	function Studio.CopyId(orig)
		local base = authorId() .. "/" .. slug((tostring(orig or "guide")):gsub("/", "-")) .. "-copy"
		if not taken(base) then return base end
		for n = 2, 999 do
			local id = base .. "-" .. n
			if not taken(id) then return id end
		end
		return base .. "-" .. tostring(time and time() or 0)
	end

	local function plain(s)
		if type(s) ~= "string" then return nil end
		s = s:gsub("||", "|"):gsub("\r", ""):gsub("\n+", " "):gsub("%s+$", ""):gsub("^%s+", "")
		return s
	end
	local function q(s)
		return '"' .. (plain(s) or ""):gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
	end
	local function num(v)
		local s = format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
		if tonumber(s) ~= v then s = tostring(v) end
		return s
	end
	local function cap(w) return w:sub(1, 1):upper() .. w:sub(2):lower() end
	local function onlyWords(only)
		local out = {}
		for _, key in ipairs({ "factions", "races", "classes" }) do
			for _, v in ipairs(type(only) == "table" and only[key] or {}) do
				local neg = v:sub(1, 1) == "!"
				local w = neg and v:sub(2) or v
				w = key == "classes" and cap(w) or w
				out[#out + 1] = (neg and "!" or "") .. w
			end
		end
		return concat(out, " ")
	end

	local QWORDS = { complete = true, turnedin = true, available = true, group = true }
	local NWORDS = { zone = true, subzone = true, bound = true, dungeon = true }
	local function predWords(p)
		if type(p) ~= "table" then return nil end
		local k, neg = p.k, p.neg and "!" or ""
		if k == "level" and p.op and p.n then
			return "level" .. p.op .. p.n .. (p.frac and tostring(p.frac):gsub("^0", "") or "")
		elseif k == "money" and p.op and p.n then return "money" .. p.op .. p.n
		elseif k == "onquest" and p.q then
			local ids = type(p.q) == "table" and p.q or { p.q }
			local s = {}
			for _, x in ipairs(ids) do s[#s + 1] = tostring(x) end
			return neg .. "onquest " .. concat(s, ",")
		elseif QWORDS[k] and type(p.q) == "number" then return neg .. k .. " " .. p.q
		elseif k == "has" and p.item then return neg .. "has " .. p.item .. ((p.n and p.n ~= 1) and (" x" .. p.n) or "")
		elseif k == "upgrade" and p.item then return neg .. "upgrade " .. p.item
		elseif NWORDS[k] and p.name then return neg .. k .. " " .. q(p.name)
		elseif k == "done" and p.label then return neg .. "done " .. p.label
		elseif k == "skill" and p.name and p.n then return neg .. "skill " .. q(p.name) .. " " .. p.n
		elseif k == "cooldown" and (p.item or p.spell) then return neg .. "cooldown " .. (p.item and ("item " .. p.item) or ("spell " .. p.spell))
		elseif k == "knows" and p.spell then return neg .. "knows " .. p.spell end
		return nil
	end

	local DERIVED = { t = true, minLevel = true, z = true, f = true, npcName = true, objName = true }
	local function keptOf(goal, used)
		local out, keys = {}, {}
		for k in pairs(goal) do
			if not used[k] and not DERIVED[k] then keys[#keys + 1] = k end
		end
		sort(keys)
		for _, k in ipairs(keys) do
			local v = goal[k]
			local s
			if type(v) == "table" then
				local n = 0
				for _ in pairs(v) do n = n + 1 end
				if k == "closedBy" or k == "pre" or k == "preAll" then
					local ids = {}
					for _, x in ipairs(v) do ids[#ids + 1] = tostring(x) end
					s = k .. " " .. concat(ids, ",")
				else
					s = format("%s (%d)", k, n)
				end
			else
				s = k .. " " .. tostring(plain(tostring(v)))
			end
			out[#out + 1] = s
		end
		return out, keys
	end

	local function goalLine(goal, zone, era, report)
		local t, w, used = goal.t, {}, { t = true }
		local function use(...) for i = 1, select("#", ...) do used[select(i, ...)] = true end end
		local function add(s) w[#w + 1] = s end
		if t == "note" then
			use("text", "note")
			return "note " .. (plain(goal.text) or ""), used
		end
		add(t)
		if QUEST_VERBS[t] then
			add(goal.quest); add(q(goal.title)); use("quest", "title")
			if goal.npc then add("npc " .. goal.npc); use("npc")
			elseif goal.object then add("object " .. goal.object); use("object")
			elseif goal.item and t == "accept" then add("item " .. goal.item); use("item", "itemName") end
			if t == "accept" and type(goal.qlvl) == "number" then add("lvl " .. goal.qlvl); use("qlvl") end
		elseif t == "kill" then
			if goal.npc then add(goal.npc); use("npc") end
			if goal.target then add(q(goal.target)); use("target") end
		elseif ITEM_VERBS[t] then
			add(goal.item); add(q(goal.itemName)); use("item", "itemName")
			if t == "buy" and goal.npc then add("npc " .. goal.npc); use("npc") end
		elseif t == "interact" then
			add(goal.object); add(q(goal.objName)); use("object", "objName")
		elseif t == "talk" then
			add(goal.npc); add(q(goal.npcName)); use("npc", "npcName")
		elseif t == "goto" or t == "explore" then
			if goal.text then add(q(goal.text)); use("text") end
		elseif PLACE_VERBS[t] then
			if goal.location then add(q(goal.location)); use("location") end
		elseif t == "train" then
			if goal.class then add("class"); use("class")
			elseif goal.npc then add(goal.npc); use("npc"); if goal.npcName then add(q(goal.npcName)) end
			elseif goal.profName then add(q(goal.profName)); use("profName"); if goal.rank then add(tostring(goal.rank)); use("rank") end end
		elseif t == "vendor" then
			if goal.npc then add(goal.npc); use("npc"); if goal.npcName then add(q(goal.npcName)) end end
		elseif t == "money" then add(goal.money); use("money")
		elseif t == "wait" then
			add(goal.seconds); use("seconds")
			if goal.text then add(q(goal.text)); use("text") end
		elseif t == "task" then add(q(goal.text)); use("text")
		elseif t == "skill" then
			add((tostring(goal.skill)):find("%s") and q(goal.skill) or goal.skill); add(goal.level); use("skill", "level")
		elseif t == "learn" or t == "cast" or t == "craft" then
			add(goal.spell); add(q(goal.spellName)); use("spell", "spellName")
		elseif t == "rep" then
			add(goal.faction); add(goal.standing); use("faction", "factionName", "standing")
		elseif t == "achieve" then
			add(goal.achievement); add(q(goal.achievementName)); use("achievement", "achievementName")
		elseif t == "level" then
			add(goal.level .. (goal.frac and tostring(goal.frac):gsub("^0", "") or "")); use("level", "frac")
		end
		for _, k in ipairs({ "npc", "object", "item" }) do
			if goal[k] and not used[k] then add(k .. " " .. goal[k]); use(k) end
		end
		if goal.count then add("x" .. goal.count); use("count") end
		if goal.quest and not QUEST_VERBS[t] then
			add("quest " .. goal.quest .. (goal.oi and ("." .. goal.oi) or "")); use("quest", "oi", "title")
		end
		if goal.x and goal.y and goal.map then
			add("@" .. num(goal.x) .. "," .. num(goal.y)); use("x", "y", "map")
			if goal.map ~= zone then add("map " .. goal.map) end
			if (goal.f == "e") ~= (era and eraFrame(goal.map) or false) then report.frames = (report.frames or 0) + 1 end
		end
		if goal.lvl then add("lvl " .. goal.lvl); use("lvl") end
		if goal.r then add("r " .. num(goal.r)); use("r") end
		if goal.gossip then add("gossip " .. goal.gossip); use("gossip") end
		if goal.untilSkill then add("until " .. goal.untilSkill); use("untilSkill") end
		local rw = goal.rewards
		if type(rw) == "table" then
			local fine = true
			if rw.xp then add("xp " .. rw.xp) end
			if rw.money then add("money " .. rw.money) end
			for _, key in ipairs({ "choices", "items" }) do
				local ids = {}
				for _, it in ipairs(rw[key] or {}) do
					ids[#ids + 1] = tostring(it.item)
					if it.quality then fine = false end
				end
				if #ids > 0 then add((key == "choices" and "choose " or "reward ") .. concat(ids, ",")) end
			end
			if fine then use("rewards") end
		end
		if goal.optional then add("optional"); use("optional") end
		if goal.direct then add("direct"); use("direct") end
		if type(goal.group) == "table" then
			local g = goal.group
			add(g.size and ("group " .. g.size) or "group")
			if not (g.kind or g.rank or g.name or g.map) then use("group") end
		end
		if type(goal.only) == "table" then
			local words = onlyWords(goal.only)
			if words ~= "" then add("only " .. words); use("only") end
		end
		local line = concat(w, " ")
		if goal.note then line = line .. " -- " .. plain(goal.note); use("note") end
		return line, used
	end

	function Studio.FromGuide(def, opts)
		opts = opts or {}
		local report = { goals = 0, kept = {}, keptGoals = 0, notes = {}, steps = 0 }
		local function note(s) report.notes[#report.notes + 1] = s end
		local out = {}
		local function line(s) out[#out + 1] = s end
		local steps = (ns.Guides and ns.Guides.Steps and ns.Guides.Steps(def)) or def.steps or {}
		local era, live = 0, 0
		for _, st in ipairs(steps) do
			for _, g in ipairs(st.goals or {}) do
				if g.map and g.x then if g.f == "e" then era = era + 1 else live = live + 1 end end
			end
		end
		local isEra = era >= live
		local zone = def.zone
		if not zone then
			for _, st in ipairs(steps) do
				for _, g in ipairs(st.goals or {}) do if g.map then zone = g.map break end end
				if zone then break end
			end
		end
		line("guide " .. opts.id)
		line("title " .. (plain(opts.title) or plain(def.title) or def.id))
		line("author " .. (opts.author or "me"))
		if def.version then line("version " .. def.version) end
		if def.minLevel then
			line("levels " .. def.minLevel .. "-" .. (def.maxLevel or def.minLevel))
		else
			line("# The original has no level range: 1-60 is put in so it compiles.")
			line("levels 1-60")
			note(L["no level range in the original: levels 1-60 put in"])
		end
		if def.faction then line("faction " .. def.faction) end
		if type(def.races) == "table" and #def.races > 0 then line("race " .. concat(def.races, " ")) end
		if type(def.classes) == "table" and #def.classes > 0 then
			local c = {}
			for _, v in ipairs(def.classes) do c[#c + 1] = cap(v) end
			line("class " .. concat(c, " "))
		end
		if def.category and CATEGORIES[def.category:lower()] then line("category " .. def.category)
		elseif def.category then note(format(L["category %s is not one the Studio writes: left out"], def.category)) end
		if zone then line("zone map " .. zone)
		else line("zone map 1429"); note(L["no zone in the original: map 1429 put in"]) end
		line("folder " .. (opts.folder or L["Copies"]))
		if type(def.keywords) == "table" and #def.keywords > 0 then
			local k = {}
			for _, v in ipairs(def.keywords) do k[#k + 1] = (plain(v):gsub(",", " ")) end
			line("keywords " .. concat(k, ", "))
		end
		if type(def.collects) == "table" and #def.collects > 0 then
			local c = {}
			for _, v in ipairs(def.collects) do c[#c + 1] = tostring(v) end
			line("collects " .. concat(c, ","))
		end
		line("coords " .. (isEra and "era" or "live"))
		if def.next then
			local list = type(def.nextChoices) == "table" and def.nextChoices or { def.next }
			local plainIds = {}
			for _, id in ipairs(list) do
				local w = type(def.nextWhen) == "table" and def.nextWhen[id]
				local p = type(w) == "table" and predWords(w[1])
				if p then line("next " .. id .. " when " .. p) else plainIds[#plainIds + 1] = id end
				if type(w) == "table" and (#w > 1 or not p) then note(format(L["next %s: a condition with no words in the format left out"], id)) end
			end
			if #plainIds > 0 then line("next " .. concat(plainIds, ", ")) end
		end
		if def.pitch then line("pitch " .. plain(def.pitch)) end
		if def.why then line("why " .. plain(def.why)) end
		for _, v in ipairs(type(def.pros) == "table" and def.pros or {}) do line("pro " .. plain(v)) end
		for _, v in ipairs(type(def.cons) == "table" and def.cons or {}) do line("con " .. plain(v)) end
		local items = {}
		for _, r in ipairs(type(def.reward) == "table" and def.reward or {}) do
			if r.item then items[#items + 1] = tostring(r.item)
			elseif r.spell then line("reward spell " .. r.spell .. (r.spellName and (" " .. q(r.spellName)) or ""))
			elseif r.text then line("reward text " .. plain(r.text)) end
		end
		if #items > 0 then line("reward item " .. concat(items, ",")) end
		line("# " .. format(L["A copy of %s (%s), made in the Studio Writer. The original is never changed."], plain(def.title) or def.id, def.id))
		if def.group then note(L["the guide's group-content mark is worked out again from the copy"]) end
		for si, st in ipairs(steps) do
			report.steps = report.steps + 1
			line("")
			line("step" .. (st.title and (" " .. plain(st.title)) or ""))
			if st.label then line("  label " .. st.label) end
			if st.along == true then line("  along") elseif type(st.along) == "string" then line("  along until " .. st.along) end
			if type(st.only) == "table" then
				local w = onlyWords(st.only)
				if w ~= "" then line("  only " .. w) end
			end
			for _, p in ipairs(type(st.when) == "table" and st.when or {}) do
				local pw = predWords(p)
				if pw then line("  when " .. pw) else line("  # kept: when " .. tostring(p.k)); report.kept["step when " .. tostring(p.k)] = (report.kept["step when " .. tostring(p.k)] or 0) + 1 end
			end
			for _, sk in ipairs(type(st.skipto) == "table" and st.skipto or {}) do
				local pw = predWords(sk.when)
				if pw and sk.to then line("  skipto " .. sk.to .. " when " .. pw) else line("  # kept: skipto " .. tostring(sk.to)); report.kept["skipto"] = (report.kept["skipto"] or 0) + 1 end
			end
			if type(st.image) == "table" then
				line("  # kept: image " .. tostring(st.image.file))
				report.kept["step image"] = (report.kept["step image"] or 0) + 1
			end
			if type(st.note) == "string" and st.note ~= "" then
				if st.note:find("\n") then report.breaks = (report.breaks or 0) + 1 end
				line("  tip " .. plain(st.note))
			end
			report.gi = 0
			for gi, g in ipairs(st.goals or {}) do
				report.goals = report.goals + 1
				report.gi = gi - 1
				local text, used = goalLine(g, zone, isEra, report)
				local kept, keys = keptOf(g, used)
				if #kept > 0 then
					report.keptAt = report.keptAt or {}
					report.keptAt[si] = report.keptAt[si] or {}
					report.keptAt[si][#st.goals > 0 and (report.gi or 0) + 1 or 1] = keys
					report.keptGoals = report.keptGoals + 1
					for _, k in ipairs(keys) do report.kept[k] = (report.kept[k] or 0) + 1 end
					line("  # kept: " .. concat(kept, "; "))
				end
				if type(g.note) == "string" and g.note:find("\n") then report.breaks = (report.breaks or 0) + 1 end
				line("  " .. text)
			end
		end
		report.gi = nil
		if report.breaks then note(format(L["%d texts had line breaks: they read as one line now"], report.breaks)) end
		if report.frames then note(format(L["%d places use the other map frame than their map's: they follow the coords line now"], report.frames)) end
		return concat(out, "\n") .. "\n", report
	end

	function Studio.CopyGuide(id)
		local g = guideRaw(id)
		if not g then return nil, L["That guide is not loaded."] end
		if not Studio.CanCopy(id) then return nil, L["Your own guide: edit it in the Studio."] end
		local newId = Studio.CopyId(id)
		local title = format(L["%s (copy)"], plain(g.title) or id)
		local author = (UnitName and UnitName("player")) or "me"
		local ok, text, report = pcall(Studio.FromGuide, g, { id = newId, title = title, author = author, folder = L["Copies"] })
		if not ok then return nil, tostring(text) end
		local key = Studio.NewDraft(text)
		local d = store().drafts[key]
		d.copyOf = id
		local s = store()
		s.copies = type(s.copies) == "table" and s.copies or {}
		s.copies[newId] = { from = id, title = plain(g.title) or id }
		local played, errors = Studio.Play(text, key)
		report.compiled = played and true or false
		report.errors = errors
		report.id = newId
		if played then
			local c = guideRaw(newId)
			local steps = c and ((ns.Guides.Steps and ns.Guides.Steps(c)) or c.steps)
			report.copySteps = steps and #steps or nil
		end
		return key, report
	end
end
