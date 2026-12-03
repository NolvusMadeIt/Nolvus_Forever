

























































local ADDON, ns = (...), NolvusQuests
local Names = {}
ns.Names = Names

local type, pairs, ipairs, tonumber, floor = type, pairs, ipairs, tonumber, math.floor

local ENGLISH = { enUS = true, enGB = true }
local client = (GetLocale and GetLocale()) or "enUS"


local shown = client
local localised = not ENGLISH[shown]
local native = true
local PACK = localised and ("NolvusQuests_" .. shown) or nil

local LuaChunks = ns.LuaChunks
local chunks = LuaChunks.New()




local svReady = false
local LEARN_CAP = 2000
local ready = not localised

local asked = { quest = {}, item = {} }
local redrawing = false
local deferred = false

function Names.Localised() return localised end
function Names.Native() return native end
function Names.Language() return shown end
function Names.ClientLanguage() return client end
function Names.Ready() return ready end
function Names.PackName() return PACK end

function Names.AddChunk(loc, kind, lo, hi, text)
	if loc ~= shown or type(kind) ~= "string" or type(text) ~= "string" then return end
	chunks:Add(kind, lo, hi, text)
end





Names.revision = 0
local function redraw()
	redrawing = false
	Names.revision = Names.revision + 1
	local E = ns.Engine
	local step = E and E.GetStepIndex and E.GetStepIndex()
	if step then ns.Fire("STEP_UPDATED", step) end
end

local function scheduleRedraw()
	if redrawing then return end
	redrawing = true
	ns.After(0.2, redraw)
end






local function load()
	local Data = ns.Data
	if not (Data and Data.Pack) then
		ready = true
		return
	end
	local ok, reason = Data.Pack(PACK)
	if not ok and reason == "combat" then
		deferred = true
		return
	end
	ready = true
	if ok and deferred then
		deferred = false
		ns.Fire("NAMES_LOADED")
		scheduleRedraw()
	end
end

local function fromPack(kind, id, cursor)
	if not ready then load() end
	return LuaChunks.Unesc(chunks:Raw(kind, id, cursor))
end


local function store()
	if not svReady then return nil end
	local db = ns.DB()
	if type(db.names) ~= "table" then db.names = {} end
	local mine = db.names[client]
	if type(mine) ~= "table" then
		mine = {}
		db.names[client] = mine
	end
	if type(mine.npc) ~= "table" then mine.npc = {} end
	if type(mine.object) ~= "table" then mine.object = {} end
	if type(mine.order) ~= "table" then
		local order = {}
		for id in pairs(mine.npc) do order[#order + 1] = "n" .. id end
		for id in pairs(mine.object) do order[#order + 1] = "o" .. id end
		mine.order = order
	end
	return mine
end


local function fromPlay(kind, id)
	if not native then return nil end
	local mine = store()
	local t = mine and mine[kind]
	return t and t[id]
end

local function ask(kind, id)
	if asked[kind][id] then return end
	asked[kind][id] = 1
	local C = ns.Compat
	if kind == "quest" then C.RequestQuest(id) else C.RequestItem(id) end
end

local function valid(id)
	return localised and type(id) == "number"
end

function Names.Quest(id)
	if not valid(id) then return nil end
	if native then
		local t = ns.Compat.GetQuestTitle(id)
		if t then return t end
		ask("quest", id)
	end
	return fromPack("quest", id)
end

function Names.Item(id)
	if not valid(id) then return nil end
	if native then
		local n = ns.Compat.GetItemName(id)
		if n then return n end
		ask("item", id)
	end
	return fromPack("item", id)
end

function Names.Npc(id)
	if not valid(id) then return nil end
	return fromPlay("npc", id) or fromPack("npc", id)
end

function Names.Object(id)
	if not valid(id) then return nil end
	return fromPlay("object", id) or fromPack("object", id)
end


local function clientName(fn, ...)
	if not fn then return nil end
	local ok, name = pcall(fn, ...)
	if not ok then return nil end
	if type(name) == "table" then name = name.name end
	name = ns.Compat.Readable(name)
	if type(name) ~= "string" or name == "" then return nil end
	return name
end

function Names.Spell(id)
	if not (native and valid(id)) then return nil end
	return clientName(C_Spell and C_Spell.GetSpellName, id) or clientName(GetSpellInfo, id)
end


function Names.Faction(id)
	if not valid(id) then return nil end
	return native and (clientName(C_Reputation and C_Reputation.GetFactionDataByID, id) or clientName(GetFactionInfoByID, id))
		or fromPack("faction", id)
end





function Names.Instance(id)
	if not valid(id) then return nil end
	local n = fromPack("map", id)
	if n or not (native and GetRealZoneText) then return n end
	n = clientName(GetRealZoneText, id)
	if not n then return nil end
	local here = GetInstanceInfo and select(8, GetInstanceInfo())
	if here == id or n ~= clientName(GetRealZoneText) then return n end
	return nil
end

function Names.Area(id)
	if not (native and valid(id)) then return nil end
	return ns.Compat.GetAreaName(id)
end

function Names.Taxi(id)
	if not valid(id) then return nil end
	return fromPack("taxi", id)
end

function Names.Encounter(id)
	if not valid(id) then return nil end
	return fromPack("encounter", id)
end

local BY_KIND = {
	quest = Names.Quest, item = Names.Item, npc = Names.Npc, object = Names.Object,
	spell = Names.Spell, faction = Names.Faction, map = Names.Instance, area = Names.Area,
	taxi = Names.Taxi, encounter = Names.Encounter,
}

function Names.Get(kind, id)
	local fn = BY_KIND[kind]
	if fn then return fn(id) end
	if not valid(id) then return nil end
	return fromPack(kind, id)
end




function Names.Or(kind, id, english)
	return Names.Get(kind, id) or ns.L[english]
end

function Names.Cached(kind, id, cursor)
	if not valid(id) then return nil end
	if kind == "quest" and native then
		local t = ns.Compat.GetQuestTitle(id)
		if t then return t end
	end
	return fromPlay(kind, id) or fromPack(kind, id, cursor)
end



local LEARN_KIND = { Creature = "npc", Vehicle = "npc", GameObject = "object" }



local function prune(mine)
	local order = mine.order
	local drop = #order - LEARN_CAP + floor(LEARN_CAP / 10)
	local last = {}
	for i, key in ipairs(order) do last[key] = i end
	local keep = {}
	for i, key in ipairs(order) do
		local kind, id = key:sub(1, 1) == "n" and "npc" or "object", tonumber(key:sub(2))
		if last[key] == i then
			if i <= drop then
				if id then mine[kind][id] = nil end
			elseif id and mine[kind][id] ~= nil then
				keep[#keep + 1] = key
			end
		end
	end
	mine.order = keep
end


local function onStep(kind, id)
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local cur = E and E.GetStepIndex and E.GetStepIndex()
	if not (g and g.steps and cur) then return false end
	for s = cur, cur + 1 do
		local step = g.steps[s]
		for _, goal in ipairs(step and step.goals or {}) do
			if goal[kind] == id then return true end
		end
	end
	return false
end




function Names.Learn(unit)
	if not (localised and native and UnitGUID and UnitName) then return nil end
	local mine = store()
	if not mine then return nil end
	local C = ns.Compat
	local guid = C.Readable(UnitGUID(unit))
	if type(guid) ~= "string" then return nil end
	local gk, _, _, _, _, sid = strsplit("-", guid)
	local kind, id = LEARN_KIND[gk], tonumber(sid)
	if not (kind and id) then return nil end
	if kind == "npc" and UnitPlayerControlled and C.Readable(UnitPlayerControlled(unit)) then return nil end
	local name = C.Readable(UnitName(unit))
	if type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return nil end
	local t = mine[kind]
	local old = t[id]
	if old == name then return name end
	if name == fromPack(kind, id) then
		if old == nil then return name end
		t[id] = nil
	else
		if old == nil then
			local order = mine.order
			order[#order + 1] = (kind == "npc" and "n" or "o") .. id
			if #order > LEARN_CAP then prune(mine) end
		end
		t[id] = name
	end
	ns.Fire("NAME_LEARNED", kind, id)
	if onStep(kind, id) then scheduleRedraw() end
	return name
end

local function arrived(kind, id, success)
	if asked[kind][id] ~= 1 then return end
	asked[kind][id] = 2
	if success == false then return end
	scheduleRedraw()
end



local listening = false
local function listen()
	if listening then return end
	listening = true
	ns.RegisterEvent("QUEST_DATA_LOAD_RESULT", function(_, id, success) arrived("quest", id, success) end)
	ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", function(_, id, success) arrived("item", id, success) end)
	ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() if deferred and not ready then load() end end)
	ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() Names.Learn("target") end)
	ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function() Names.Learn("mouseover") end)
	ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit) Names.Learn(unit) end)
	local function talking() if not Names.Learn("npc") then Names.Learn("questnpc") end end
	for _, e in pairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "MERCHANT_SHOW", "TRAINER_SHOW" }) do
		ns.RegisterEvent(e, talking)
	end
end

ns.OnInit(function() svReady = true end)
if localised then listen() end

function Names.SetLanguage(loc)
	if type(loc) ~= "string" or loc == shown then return end
	shown = loc
	localised = not ENGLISH[loc]
	native = loc == client
	PACK = localised and ("NolvusQuests_" .. loc) or nil
	chunks = LuaChunks.New()
	ready = not localised
	deferred = false
	if localised then listen() end
end
