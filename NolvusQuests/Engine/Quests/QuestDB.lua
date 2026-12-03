








local ADDON, ns = (...), NolvusQuests
local L = ns.L

local Q = {}
ns.QuestDB = Q

local type, pairs, tonumber = type, pairs, tonumber

ns.RegisterDefaults("qol", {
	questDB = true,
	mapObjectives = false,
	minimapObjectives = false,
	objectiveSpots = "groups",
	objectiveAreaAlpha = 0.6,
	questMarkerSize = 1,
	turnInMarkers = false,
	availableQuests = false,
	lowLevelQuests = false,
	questLevelWindow = 5,
	questTooltips = true,
	questDropChance = false,
	questTooltipsReplace = false,
	questTooltipsNpc = false,
	questSellWarning = true,
	questBagMarks = true,
	nameplateIcons = false,
	nameplateIconSide = "left",
	questLevels = true,
	questGuides = true,
	guideHighlight = true,
	guideDim = false,
})


Q.LEVEL_WINDOW_ANY = 10

Q.ADDON = "NolvusQuests_QuestDB"




local LuaChunks = ns.LuaChunks
local store = LuaChunks.New()
local byte, sub, find, gmatch, gsub, char = string.byte, string.sub, string.find, string.gmatch, string.gsub, string.char
local unpack, floor = unpack, math.floor

local function hex(h) return char(tonumber(h, 16)) end




local function csize(n)
	if n < 16 then return n end
	local e = 0
	while n >= 16 do
		n = floor((n + 1) / 2)
		e = e + 1
	end
	return n * 2 ^ e
end



local vals, list = {}, {}
local function decode(s)
	local n = 0
	for f in gmatch(s .. ";", "([^;]*);") do
		n = n + 1
		local c = byte(f, 1)
		if c == 39 then
			local text = sub(f, 2)
			if find(text, "%", 1, true) then text = gsub(text, "%%(%x%x)", hex) end
			vals[n] = text
		elseif c == 123 then
			local m = 0
			for e in gmatch(sub(f, 2) .. ",", "([^,]*),") do
				m = m + 1
				list[m] = tonumber(e)
			end
			local size = csize(m)
			for i = m + 1, size do list[i] = nil end
			vals[n] = { unpack(list, 1, size) }
		else
			vals[n] = tonumber(f)
		end
	end
	local size = csize(n)
	for i = n + 1, size do vals[i] = nil end
	return { unpack(vals, 1, size) }
end

local function view(kind)
	return setmetatable({}, {
		__index = function(_, id)
			if id == nil then return nil end
			return store:Get(kind, id, decode)
		end,
		__newindex = function() error("QuestDB: records are read-only") end,
	})
end

local data = { quests = view("quests"), npcs = view("npcs"), objects = view("objects"), items = view("items"), meta = nil }
Q._data = data
local questIds


function Q.SetMeta(meta)
	if type(meta) == "table" then data.meta = meta end
end

function Q.AddExtra(kind, text)
	if rawget(data, kind) == nil or kind == "meta" or type(text) ~= "string" then return end
	store:AddExtra(kind, text)
	if kind == "quests" then questIds = nil end
end

function Q.AddChunk(kind, lo, hi, text)
	if rawget(data, kind) == nil or kind == "meta" or type(text) ~= "string" then return end
	store:Add(kind, lo, hi, text)
	if kind == "quests" then questIds = nil end
end


function Q.QuestIds()
	if not questIds then questIds = store:Ids("quests") end
	return questIds
end

function Q.IsLoaded()
	return data.meta ~= nil
end


function Q.IsEnabled()
	return data.meta ~= nil and ns.Get("qol.questDB") and true or false
end





local QUEST_TITLE, QUEST_LEVEL, QUEST_MIN, QUEST_RACES, QUEST_CLASSES, QUEST_FACTION = 1, 2, 3, 4, 5, 6
local QUEST_START, QUEST_FINISH, QUEST_START_ITEM, QUEST_PRE, QUEST_EXCL, QUEST_OBJ = 7, 8, 9, 10, 11, 12
local QUEST_ZONE, QUEST_EVENTS, QUEST_SKILL, QUEST_HOLIDAY, QUEST_PRE_ALL, QUEST_RACE_HIGH = 13, 14, 15, 16, 17, 18


local QUEST_ITEMS, QUEST_LIMIT, QUEST_DONE_BY = 19, 20, 21
Q.F = {
	TITLE = QUEST_TITLE, LEVEL = QUEST_LEVEL, MIN = QUEST_MIN, RACES = QUEST_RACES, CLASSES = QUEST_CLASSES,
	FACTION = QUEST_FACTION, START = QUEST_START, FINISH = QUEST_FINISH, START_ITEM = QUEST_START_ITEM,
	PRE = QUEST_PRE, EXCL = QUEST_EXCL, OBJ = QUEST_OBJ, ZONE = QUEST_ZONE, EVENTS = QUEST_EVENTS,
	SKILL = QUEST_SKILL, HOLIDAY = QUEST_HOLIDAY, PRE_ALL = QUEST_PRE_ALL, RACE_HIGH = QUEST_RACE_HIGH,
	ITEMS = QUEST_ITEMS, LIMIT = QUEST_LIMIT, DONE_BY = QUEST_DONE_BY,
}

Q.KIND = { "kill", "item", "object", "event", "talk" }

function Q.QuestRecord(id) return data.quests[id] end
function Q.NpcRecord(id) return data.npcs[id] end
function Q.ObjectRecord(id) return data.objects[id] end
function Q.ItemRecord(id) return data.items[id] end





function Q.TimeLimit(id)
	local r = id and data.meta and data.quests[id]
	local limit = r and r[QUEST_LIMIT]
	return type(limit) == "number" and limit > 0 and limit or nil
end




function Q.HandsOver(questID, itemID)
	local r = data.quests[questID]
	local v = r and r[QUEST_ITEMS]
	if v == itemID then return true end
	if type(v) == "table" then
		for i = 1, #v do
			if v[i] == itemID then return true end
		end
	end
	return false
end




function Q.Asks(questID, itemID)
	local r = data.quests[questID]
	local obj = r and r[QUEST_OBJ]
	if obj then
		for i = 1, #obj, 3 do
			if obj[i] == 2 and obj[i + 1] == itemID then return true end
		end
	end
	return false
end






function Q.UsesOnly(questID, itemID)
	return Q.HandsOver(questID, itemID) and not Q.Asks(questID, itemID)
end


local function entityRecord(ref)
	if ref > 0 then return data.npcs[ref] end
	return data.objects[-ref]
end
Q.EntityRecord = entityRecord



local function named(kind, id, english)
	local N = ns.Names
	return (N and N[kind](id)) or english
end

local function refName(ref, english)
	if ref > 0 then return named("Npc", ref, english) end
	return named("Object", -ref, english)
end

function Q.EntityName(ref)
	local rec = entityRecord(ref)
	return rec and refName(ref, rec[1]) or nil
end




function Q.EachSpawn(ref, fn, a, b)
	local rec = entityRecord(ref)
	if not rec then return 0 end
	local i, n, total = 2, #rec, 0
	while i + 2 <= n do
		local map, frame, count = rec[i], rec[i + 1], rec[i + 2]
		local f = frame == 0 and "e" or nil
		local j = i + 3
		for c = 1, count do
			total = total + 1
			fn(a, b, map, f, rec[j], rec[j + 1], rec[j + 2], c)
			j = j + 3
		end
		i = j
	end
	return total
end

function Q.HasSpawns(ref)
	local rec = entityRecord(ref)
	return rec ~= nil and #rec >= 7
end


local function eachNext(t, i)
	i = i + 1
	local v = t[i]
	if v ~= nil then return i, v end
end
local single = {}
local function eachSingle(v, i)
	if i == 0 then return 1, v end
end
function Q.Each(v)
	if type(v) == "table" then return eachNext, v, 0 end
	if v == nil then return eachNext, single, 0 end
	return eachSingle, v, 0
end
local Each = Q.Each





local function refList(v)
	local npcs, objects = {}, {}
	for _, r in Each(v) do
		if r > 0 then npcs[#npcs + 1] = r else objects[#objects + 1] = -r end
	end
	return npcs, objects
end

local function idList(v)
	local out = {}
	for _, id in Each(v) do out[#out + 1] = id end
	return out
end

local FACTIONS = { "Alliance", "Horde" }







function Q.GetQuest(id)
	local r = data.quests[id]
	if not r then return nil end
	local sn, so = refList(r[QUEST_START])
	local fn, fo = refList(r[QUEST_FINISH])
	local q = {
		id = id, title = named("Quest", id, r[QUEST_TITLE]), level = r[QUEST_LEVEL], minLevel = r[QUEST_MIN],
		races = r[QUEST_RACES], classes = r[QUEST_CLASSES], faction = FACTIONS[r[QUEST_FACTION] or 0],
		start = { npc = sn, object = so, item = idList(r[QUEST_START_ITEM]) },
		finish = { npc = fn, object = fo },
		pre = idList(r[QUEST_PRE]), preAll = idList(r[QUEST_PRE_ALL]), excl = idList(r[QUEST_EXCL]),
		zone = r[QUEST_ZONE], skill = r[QUEST_SKILL], holiday = r[QUEST_HOLIDAY], limit = r[QUEST_LIMIT],
		objectives = {},
	}
	local obj, ev = r[QUEST_OBJ], r[QUEST_EVENTS]
	if obj then
		for i = 1, #obj, 3 do
			local kind, oid, count = obj[i], obj[i + 1], obj[i + 2]
			local o = { kind = Q.KIND[kind], id = oid, count = count }
			if kind == 4 then
				o.id = nil
				if ev and oid and oid > 0 then
					local k = (oid - 1) * 4
					o.map, o.f, o.x, o.y = ev[k + 1], ev[k + 2] == 0 and "e" or nil, ev[k + 3], ev[k + 4]
				end
			end
			q.objectives[#q.objectives + 1] = o
		end
	end
	return q
end

function Q.GetQuestTitle(id)
	local r = data.quests[id]
	return r and named("Quest", id, r[QUEST_TITLE]) or nil
end

local function spawnRow(list, _, map, f, x, y, r)
	list[#list + 1] = { map = map, f = f, x = x, y = y, r = r }
end

local function entityView(ref, id)
	local rec = entityRecord(ref)
	if not rec then return nil end
	local spawns = {}
	Q.EachSpawn(ref, spawnRow, spawns)
	return { id = id, name = refName(ref, rec[1]), spawns = spawns }
end


function Q.GetNpc(id) return id and entityView(id, id) or nil end
function Q.GetObject(id) return id and entityView(-id, id) or nil end


function Q.GetItemDroppers(itemID)
	local rec = itemID and data.items[itemID]
	if not rec then return nil end
	local n = rec[2] or 0
	if n == 0 then return nil end
	local out = {}
	for k = 1, n do
		local npc, chance = rec[1 + 2 * k], rec[2 + 2 * k]
		local nrec = data.npcs[npc]
		out[k] = { id = npc, name = nrec and named("Npc", npc, nrec[1]) or nil, chance = chance }
	end
	return out
end



function Q.GetDropChance(itemID, npcID)
	local rec = itemID and data.items[itemID]
	for k = 1, rec and rec[2] or 0 do
		if rec[1 + 2 * k] == npcID then return rec[2 + 2 * k] end
	end
	return nil
end


function Q.GetObjectDropChance(itemID, objectID)
	local rec = itemID and data.items[itemID]
	if not rec then return nil end
	local i = 3 + 2 * (rec[2] or 0)
	for k = 1, rec[i] or 0 do
		if rec[i + 2 * k - 1] == objectID then return rec[i + 2 * k] end
	end
	return nil
end


function Q.GetItem(itemID)
	local rec = itemID and data.items[itemID]
	if not rec then return nil end
	local item = { id = itemID, name = named("Item", itemID, rec[1]), droppers = Q.GetItemDroppers(itemID) or {}, objects = {}, vendors = {} }
	local i = 3 + 2 * (rec[2] or 0)
	local no = rec[i] or 0
	for k = 1, no do
		local obj, chance = rec[i + 2 * k - 1], rec[i + 2 * k]
		local orec = data.objects[obj]
		item.objects[k] = { id = obj, name = orec and named("Object", obj, orec[1]) or nil, chance = chance }
	end
	for j = i + 2 * no + 1, #rec do
		local v = rec[j]
		local vrec = data.npcs[v]
		item.vendors[#item.vendors + 1] = { id = v, name = vrec and named("Npc", v, vrec[1]) or nil }
	end
	return item
end






function Q.GetObjectiveMobs(questID, oi)
	local r = questID and data.quests[questID]
	local obj = r and r[QUEST_OBJ]
	if not (obj and oi) then return nil end
	local i = (oi - 1) * 3 + 1
	local kind, id = obj[i], obj[i + 1]
	if kind == 1 then
		local nrec = data.npcs[id]
		if not nrec then return nil end
		return { named("Npc", id, nrec[1]) }, { { id = id } }
	elseif kind == 2 then
		local d = Q.GetItemDroppers(id)
		if not d then return nil end
		local out, meta = {}, {}
		for k = 1, #d do
			if d[k].name then
				out[#out + 1] = d[k].name
				meta[#out] = { id = d[k].id, chance = d[k].chance }
			end
		end
		if #out == 0 then return nil end
		return out, meta
	end
	return nil
end










local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128 }
local SKYBORNE_HIGH = { Alliance = 1, Horde = 2 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local FACTION_CODE = { Alliance = 1, Horde = 2 }
local band = bit and bit.band


function Q.PlayerContext(info, ctx)
	ctx = ctx or {}
	info = info or ns.Compat.GetPlayerInfo()
	ctx.level = info and info.level or 1
	ctx.raceBit = info and RACE_BIT[info.race] or nil
	ctx.raceHigh = info and info.race == "Skyborne" and SKYBORNE_HIGH[info.faction] or nil
	ctx.classBit = info and CLASS_BIT[info.class] or nil
	ctx.faction = info and FACTION_CODE[info.faction] or nil
	return ctx
end


function Q.GreyLevel(level)
	if level <= 5 then return 0 end
	if level <= 39 then return level - 5 - math.floor(level / 10) end
	if level <= 59 then return level - 1 - math.floor(level / 5) end
	return level - 9
end


function Q.IsEligible(r, ctx)
	if r[QUEST_HOLIDAY] then return false end
	local f = r[QUEST_FACTION]
	if f and ctx.faction and f ~= ctx.faction then return false end
	local races = r[QUEST_RACES]
	if races and ctx.raceBit and band and band(races, ctx.raceBit) == 0 then return false end


	local high = r[QUEST_RACE_HIGH]
	if ctx.raceHigh and high and math.floor(high / ctx.raceHigh) % 2 == 0 then return false end
	local classes = r[QUEST_CLASSES]
	if classes and ctx.classBit and band and band(classes, ctx.classBit) == 0 then return false end
	return true
end






function Q.CheckAvailable(id, ctx, isDone, isOn, opts)
	local r = data.quests[id]
	if not r then return false, "unknown" end
	if not Q.IsEligible(r, ctx) then return false, "eligibility" end
	if isDone(id) then return false, "done" end
	if isOn(id) then return false, "active" end
	local minLevel = r[QUEST_MIN]
	if minLevel and ctx.level < minLevel then return false, "level" end
	local level = r[QUEST_LEVEL]
	if not (opts and opts.lowLevel) and level and level > 0 and level <= Q.GreyLevel(ctx.level) then
		return false, "grey"
	end
	local above = opts and opts.levelAbove
	if above and level and level > ctx.level + above then return false, "high" end
	local preAll = r[QUEST_PRE_ALL]
	if preAll then
		for _, p in Each(preAll) do
			if not isDone(p) then return false, "prerequisite" end
		end
	end
	local pre = r[QUEST_PRE]
	if pre then
		local any = false
		for _, p in Each(pre) do
			if isDone(p) then
				any = true
				break
			end
		end
		if not any then return false, "prerequisite" end
	end
	local excl = r[QUEST_EXCL]
	if excl then
		for _, x in Each(excl) do
			if isDone(x) or isOn(x) then return false, "exclusive" end
		end
	end
	local skill = r[QUEST_SKILL]
	if skill and opts and opts.skillRank then
		local rank = opts.skillRank(skill)
		if rank ~= nil and rank <= 0 then return false, "skill" end
	end
	return true
end




local REF_KEYS = { QUEST_PRE_ALL, QUEST_PRE, QUEST_EXCL }
function Q.EachAvailabilityRef(id, fn)
	local r = data.quests[id]
	fn(id)
	if not r then return false end
	for k = 1, #REF_KEYS do
		local list = r[REF_KEYS[k]]
		if list then
			for _, q in Each(list) do fn(q) end
		end
	end
	return r[QUEST_SKILL] ~= nil
end







local function fieldOfAll(field)
	local pattern = "^" .. string.rep("[^;]*;", field - 1) .. "([^;]*)"
	local out = {}
	store:EachRaw("quests", function(q, payload)
		if out[q] ~= nil then return end
		local f = payload:match(pattern)
		if not f or f == "" then return end
		if byte(f, 1) == 123 then
			local t, m = {}, 0
			for e in gmatch(sub(f, 2) .. ",", "([^,]*),") do
				local v = tonumber(e)
				if v == nil then break end
				m = m + 1
				t[m] = v
			end
			out[q] = t
		else
			out[q] = tonumber(f)
		end
	end)
	return out
end




local closedBy
function Q.ClosedBy(id)
	if not closedBy then
		closedBy = {}
		local excls = fieldOfAll(QUEST_EXCL)
		for _, q in ipairs(Q.QuestIds()) do
			local excl = excls[q]
			if excl then
				for _, x in Each(excl) do
					local list = closedBy[x]
					if not list then
						list = {}
						closedBy[x] = list
					end
					list[#list + 1] = q
				end
			end
		end
		for _, list in pairs(closedBy) do table.sort(list) end
	end
	return closedBy[id]
end





local followUps, followUpsOf
function Q.FollowUps(id)
	local ids = Q.QuestIds()
	if followUpsOf ~= ids then
		followUps, followUpsOf = {}, ids
		local pres, preAlls = fieldOfAll(QUEST_PRE), fieldOfAll(QUEST_PRE_ALL)
		for _, q in ipairs(ids) do
			for k = 1, 2 do
				local refs = (k == 1 and pres or preAlls)[q]
				if refs then
					for _, p in Each(refs) do
						local list = followUps[p]
						if not list then
							list = {}
							followUps[p] = list
						end
						if list[#list] ~= q then list[#list + 1] = q end
					end
				end
			end
		end
	end
	return followUps[id]
end




local startedByNpc, startedByNpcOf
function Q.StartedByNpc(npcID)
	local ids = Q.QuestIds()
	if startedByNpcOf ~= ids then
		startedByNpc, startedByNpcOf = {}, ids
		local starts = fieldOfAll(QUEST_START)
		for _, q in ipairs(ids) do
			for _, ref in Each(starts[q]) do
				if ref > 0 then
					local list = startedByNpc[ref]
					if not list then
						list = {}
						startedByNpc[ref] = list
					end
					list[#list + 1] = q
				end
			end
		end
	end
	return startedByNpc[npcID]
end




local startedBy, startedByOf
function Q.StartedBy(itemID)
	local ids = Q.QuestIds()
	if startedByOf ~= ids then
		startedBy, startedByOf = {}, ids
		local items = fieldOfAll(QUEST_START_ITEM)
		for _, q in ipairs(ids) do
			for _, it in Each(items[q]) do
				local list = startedBy[it]
				if not list then
					list = {}
					startedBy[it] = list
				end
				list[#list + 1] = q
			end
		end
	end
	return startedBy[itemID]
end






Q.ITEM_SLICE = 100
local itemQuests, itemQuestsOf, itemNext
local function itemSlice()
	local ids, from = itemQuestsOf, itemNext
	if not from then return end
	local function add(item, quest)
		if not item then return end
		local list = itemQuests[item]
		if not list then list = {}; itemQuests[item] = list end
		if list[#list] ~= quest then list[#list + 1] = quest end
	end
	local last = math.min(#ids, from + Q.ITEM_SLICE - 1)
	for k = from, last do
		local q = ids[k]
		local rec = data.quests[q]
		for _, item in Each(rec and rec[QUEST_START_ITEM]) do add(item, q) end
		for _, item in Each(rec and rec[QUEST_ITEMS]) do add(item, q) end
		local obj = rec and rec[QUEST_OBJ]
		if type(obj) == "table" then
			for i, kind in pairs(obj) do if i % 3 == 1 and kind == 2 then add(obj[i + 1], q) end end
		end
	end
	if last < #ids then
		itemNext = last + 1
		ns.After(0, itemSlice)
		return
	end
	itemNext = nil
	ns.Fire("QUESTDB_ITEM_QUESTS")
end
function Q.ItemQuests(itemID)
	local ids = Q.QuestIds()
	if itemQuestsOf ~= ids then
		local building = itemNext ~= nil
		itemQuests, itemQuestsOf, itemNext = {}, ids, 1
		if not building then ns.After(0, itemSlice) end
	end
	if itemNext then return nil end
	return itemQuests[itemID]
end





local client = {}
Q._client = client


function client.LogQuestIDs(out)
	for i = #out, 1, -1 do out[i] = nil end
	local QL = C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return out end
	local n = QL.GetNumQuestLogEntries() or 0
	for i = 1, n do
		local info = QL.GetInfo(i)
		if info and not info.isHeader then
			local id = ns.Compat.Readable(info.questID)
			if type(id) == "number" and id > 0 then out[#out + 1] = id end
		end
	end
	return out
end



function client.CompletedSet(set)
	local QL = C_QuestLog
	if not (QL and QL.GetAllCompletedQuestIDs) then return false end
	for k in pairs(set) do set[k] = nil end
	local list = QL.GetAllCompletedQuestIDs()
	if type(list) ~= "table" then return false end
	for i = 1, #list do set[list[i]] = true end
	return true
end






local NEEDS = { "mapObjectives", "minimapObjectives", "availableQuests", "turnInMarkers", "questTooltips", "questBagMarks", "questSellWarning", "nameplateIcons",
	"questLoot",
	"auctionBuys" }

function Q.IsWanted()
	if not ns.Get("qol.questDB") then return false end
	for i = 1, #NEEDS do
		if ns.Get("qol." .. NEEDS[i]) then return true end
	end
	return false
end



function Q.Load()
	if data.meta then return true end
	if not Q.IsWanted() then return false, "off" end
	local _, reason = ns.Data.Pack(Q.ADDON)
	if not data.meta then
		ns.Debug("QuestDB: could not load", Q.ADDON, tostring(reason))
		return false, reason or "missing"
	end
	ns.Fire("QUESTDB_LOADED")
	return true
end



ns.RegisterCommand("questdb", function()
	if not Q.IsLoaded() then
		local msg = L["Quest database is off."]
		if Q.IsWanted() then msg = L["Quest database not installed (NolvusQuests_QuestDB)."] end
		ns.Print(msg)
		return
	end
	local m = Q._data.meta
	local tracked = 0
	for _ in pairs(Q._index.npc) do tracked = tracked + 1 end
	local info = ns.Data.Info(Q.ADDON)
	local mem = info.memoryKB and (" (%.1f MB)"):format(info.memoryKB / 1024) or ""
	ns.Print(("%s%s: %d %s, %d %s; %d %s, %d %s"):format(L["Quest database"], mem, m.quests or 0, L["quests"], m.npcs or 0, L["NPCs"],
		#Q.GetAvailableQuests(), L["available now"], tracked, L["mobs tracked"]))
end, L["Quest database status"], true)
