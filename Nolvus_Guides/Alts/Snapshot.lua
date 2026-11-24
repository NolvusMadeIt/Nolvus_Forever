local ADDON, ns = ...
local Compat = ns.Compat
local min, max, pairs, ipairs, type = math.min, math.max, pairs, ipairs, type

local L = ns.L
local Alts = {}
ns.Alts = Alts

local REST_PER_8H = 0.05
local AWAY_FACTOR = 0.25
local REST_CAP = 1.5
local DEFAULT_MAX_LEVEL = 60
local DELAY = 10
local LOGIN_DELAY = 5
local MAX_TABS = 6
local RIDING = 762

Alts.REST_PER_8H, Alts.AWAY_FACTOR, Alts.REST_CAP = REST_PER_8H, AWAY_FACTOR, REST_CAP

ns.RegisterDefaults("alts", { enabled = true, sort = "seen" })

local function chars()
	local db = ns.DB()
	if type(db.alts) ~= "table" then db.alts = {} end
	if type(db.alts.chars) ~= "table" then db.alts.chars = {} end
	return db.alts.chars
end

function Alts.Key()
	local info = Compat and Compat.GetPlayerInfo and Compat.GetPlayerInfo()
	local name = Compat and Compat.UnitFullName and Compat.UnitFullName("player")
	if not (info and name) then return nil end
	return info.realm and (name .. "-" .. info.realm) or name
end

local function oldKey(key)
	local info = Compat.GetPlayerInfo()
	local old = info and info.name and (info.realm and (info.name .. "-" .. info.realm) or info.name)
	return old ~= key and old or nil
end

local function maxLevel()
	local cap = Compat.Readable(GetMaxPlayerLevel and GetMaxPlayerLevel())
	return type(cap) == "number" and cap > 0 and cap or DEFAULT_MAX_LEVEL
end
Alts.MaxLevel = maxLevel

function Alts.Enabled() return ns.Get("alts.enabled") and true or false end

local function liveRested()
	local v = Compat.Readable(GetXPExhaustion and GetXPExhaustion())
	return type(v) == "number" and v > 0 and v or nil
end

local function professions()
	local out
	for _, line in pairs(Compat.SKILL_LINES or {}) do
		if line ~= RIDING then
			local rank = Compat.GetSkillRank(line)
			if rank and rank > 0 then
				out = out or {}
				out[line] = rank
			end
		end
	end
	return out
end

local function tabList()
	local E = ns.Engine
	if not (E and E.GetTabs) then return nil end
	local ok, list, active = pcall(E.GetTabs)
	if not (ok and type(list) == "table") then return nil end
	local out = {}
	for i = 1, min(#list, MAX_TABS) do
		local t = list[i]
		out[i] = { id = t.guideId, title = t.title, step = t.stepNumber or t.stepIndex, count = t.stepTotal or t.stepCount, complete = t.complete or nil }
	end
	if #out == 0 then return nil end
	return out, active
end

local ZONE_TYPE = 3

local function zoneName()
	local M = C_Map
	if M and M.GetBestMapForUnit and M.GetMapInfo then
		local ok, map = pcall(M.GetBestMapForUnit, "player")
		for _ = 1, 12 do
			if not (ok and map) then break end
			local info = M.GetMapInfo(map)
			if not info then break end
			if info.mapType == ZONE_TYPE then
				local name = Compat.Readable(info.name)
				if type(name) == "string" and name ~= "" then return name end
				break
			end
			if not info.parentMapID or info.parentMapID == 0 or info.parentMapID == map then break end
			map = info.parentMapID
		end
	end
	for _, get in ipairs({ GetRealZoneText or false, GetZoneText or false }) do
		if get then
			local name = Compat.Readable(get())
			if type(name) == "string" and name ~= "" then return name end
		end
	end
	return nil
end

local function number(v)
	v = Compat.Readable(v)
	return type(v) == "number" and v or nil
end

-- The same character under two keys ("Name-Realm Name" and "Name-RealmName", or saved once before
-- the realm was known) is one character: compare the name and the realm without spaces or dashes.
local function canonRealm(r)
	if type(r) ~= "string" then return nil end
	r = r:gsub("[%s%-']", ""):lower()
	return r ~= "" and r or nil
end
local function bareName(e, key)
	local n = type(e.name) == "string" and e.name or key
	if type(n) ~= "string" then return nil end
	return (n:match("^([^%-]+)") or n):lower()
end
local function realmOf(e, key)
	return canonRealm(e.realm) or canonRealm(type(key) == "string" and key:match("%-(.+)$") or nil)
end
function Alts.SameCharacter(a, ak, b, bk)
	local na, nb = bareName(a, ak), bareName(b, bk)
	if not (na and nb) or na ~= nb then return false end
	local ra, rb = realmOf(a, ak), realmOf(b, bk)
	if ra and rb and ra ~= rb then return false end
	if a.class and b.class and a.class ~= b.class then return false end
	if a.race and b.race and a.race ~= b.race then return false end
	return true
end

-- what the character wore and its main stats at its last save, for a sheet that can be shown while
-- playing another character (the game's own character window only ever shows the one logged in)
local GEAR_SLOTS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }
Alts.GEAR_SLOTS = GEAR_SLOTS
local function gear()
	if not GetInventoryItemLink then return nil end
	local out, any = {}, false
	for _, slot in ipairs(GEAR_SLOTS) do
		local link = Compat.Readable(GetInventoryItemLink("player", slot))
		if type(link) == "string" and link ~= "" then out[slot] = link any = true end
	end
	return any and out or nil
end
local function stats()
	local out = {}
	if UnitStat then
		for i = 1, 5 do
			local ok, base, eff = pcall(UnitStat, "player", i)
			eff = ok and number(eff or base)
			if eff then out[i] = eff end
		end
	end
	if UnitArmor then
		local ok, base, eff = pcall(UnitArmor, "player")
		local v = ok and number(eff or base)
		if v then out.armor = v end
	end
	if UnitHealthMax then out.health = number(UnitHealthMax("player")) end
	if UnitPowerMax then out.power = number(UnitPowerMax("player")) end
	if GetAverageItemLevel then
		local ok, avg, equipped = pcall(GetAverageItemLevel)
		local v = ok and number(equipped or avg)
		if v and v > 0 then out.ilvl = math.floor(v * 10 + 0.5) / 10 end
	end
	return next(out) and out or nil
end

function Alts.Write(silent, touch)
	if not Alts.Enabled() then return false end
	local key = Alts.Key()
	if not key then return false end
	local store = chars()
	local e = store[key]
	if touch then
		if type(e) ~= "table" then return false end
		e.seen = Compat.Now()
		return true
	end
	if type(e) ~= "table" then
		local old = oldKey(key)
		e = old and type(store[old]) == "table" and store[old] or {}
		if old then store[old] = nil end
		store[key] = e
	end
	e.key = key
	e.seen = Compat.Now()
	do
		local resting = Compat.Readable(IsResting and IsResting())
		if resting ~= nil then e.resting = resting and true or nil end
		e.rested = liveRested()
		local info = Compat.GetPlayerInfo()
		e.name, e.realm = Compat.UnitFullName("player") or info.name or e.name, info.realm or e.realm
		e.class, e.race = info.class or e.class, info.race or e.race
		if UnitRace then
			local _, _, raceID = UnitRace("player")
			raceID = number(raceID)
			if raceID then e.raceID = raceID end
		end
		local sex = number(UnitSex and UnitSex("player"))
		if sex == 2 or sex == 3 then e.gender = sex end
		e.faction = Compat.GetPlayerFaction() or e.faction
		local level = number(UnitLevel and UnitLevel("player"))
		if level and level >= 1 then e.level = level end
		local xpMax = number(UnitXPMax and UnitXPMax("player"))
		local xp = number(UnitXP and UnitXP("player"))
		if xp and xpMax and (xpMax > 0 or (e.level or 0) >= maxLevel()) then e.xp, e.xpMax = xp, xpMax end
		e.zone = zoneName() or e.zone
		e.bind = Compat.GetBindLocation() or e.bind
		local money = number(GetMoney and GetMoney())
		if money then e.money = money end
		if Compat.Supports and Compat.Supports("skill") then
			local profs = professions()
			if profs then e.profs = profs end
		end
		local tabs, active = tabList()
		if tabs then e.tabs, e.active = tabs, active end
		e.gear = gear() or e.gear
		e.stats = stats() or e.stats
		e.sheetAt = e.gear and Compat.Now() or e.sheetAt
	end
	-- fold any older twin of this character into this one
	for k, o in pairs(store) do
		if k ~= key and type(o) == "table" and Alts.SameCharacter(o, k, e, key) then store[k] = nil end
	end
	if not silent then ns.Fire("ALTS_UPDATED") end
	return true
end

local pending, gen = false, 0

local function schedule(delay)
	if pending then return end
	if C_Timer and C_Timer.After then
		pending = true
		local mine = gen
		C_Timer.After(delay, function()
			if mine ~= gen or not pending then return end
			pending = false
			Alts.Write()
		end)
	else
		Alts.Write()
	end
end

local function now()
	gen = gen + 1
	pending = false
	Alts.Write()
end

local function later()
	if Compat.Readable(IsResting and IsResting()) then now() else schedule(DELAY) end
end

local function leaving()
	Alts.Write(true, true)
end

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------

function Alts.ProjectRested(entry, at)
	if type(entry) ~= "table" or not entry.xpMax or entry.xpMax <= 0 then return nil end
	if (entry.level or 0) >= maxLevel() then return nil end
	local rested = entry.rested or 0
	local hours = max(0, (at or Compat.Now()) - (entry.seen or at or 0)) / 3600
	local rate = REST_PER_8H * (entry.resting and 1 or AWAY_FACTOR)
	return min(REST_CAP * entry.xpMax, rested + entry.xpMax * rate * hours / 8)
end

local function isCurrent(entry)
	return entry.key ~= nil and entry.key == Alts.Key()
end
Alts.IsCurrent = isCurrent

function Alts.Rested(entry, at)
	if isCurrent(entry) then
		if (entry.level or 0) >= maxLevel() then return nil end
		return liveRested() or 0
	end
	return Alts.ProjectRested(entry, at)
end

local function fraction(entry, at)
	local r = Alts.Rested(entry, at)
	if not r or not entry.xpMax or entry.xpMax <= 0 then return 0 end
	return r / entry.xpMax
end

function Alts.List(sortBy)
	local at = Compat.Now()
	local list = {}
	for key, e in pairs(chars()) do
		if type(e) == "table" then
			e.key = e.key or key
			list[#list + 1] = e
		end
	end
	-- one card per character: a twin saved under another key shows once, the newest copy
	local me = Alts.Key()
	local kept = {}
	for _, e in ipairs(list) do
		local twin
		for i, k in ipairs(kept) do
			if Alts.SameCharacter(e, e.key, k, k.key) then twin = i break end
		end
		if not twin then
			kept[#kept + 1] = e
		else
			local o = kept[twin]
			local eNow, oNow = e.key == me, o.key == me
			if eNow or (not oNow and (e.seen or 0) > (o.seen or 0)) then kept[twin] = e end
		end
	end
	list = kept
	local function byRecent(a, b)
		local sa, sb = a.seen or 0, b.seen or 0
		if sa ~= sb then return sa > sb end
		return a.key < b.key
	end
	local rank
	if sortBy == "rested" then
		local cache = {}
		for _, e in ipairs(list) do cache[e] = fraction(e, at) end
		rank = function(a, b)
			if cache[a] ~= cache[b] then return cache[a] > cache[b] end
			return byRecent(a, b)
		end
	elseif sortBy == "level" then
		rank = function(a, b)
			if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
			return byRecent(a, b)
		end
	else
		rank = byRecent
	end
	local me = Alts.Key()
	table.sort(list, function(a, b)
		local am, bm = a.key == me, b.key == me
		if am ~= bm then return am end
		return rank(a, b)
	end)
	return list
end

function Alts.Forget(key)
	if key == nil or key == Alts.Key() then return false end
	local c = chars()
	if c[key] == nil then return false end
	c[key] = nil
	return true
end

---------------------------------------------------------------------------
-- Writing as the character plays
---------------------------------------------------------------------------

local EVENTS = { "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_MONEY", "SKILL_LINES_CHANGED" }
local REQUESTS = { "PLAYER_CAMPING", "PLAYER_QUITING" }
local started, tabsHandle = false, nil

local function start()
	if started then return end
	started = true
	for _, ev in ipairs(EVENTS) do ns.RegisterEvent(ev, later) end
	tabsHandle = ns.On("TABS_CHANGED", later)
	ns.RegisterEvent("PLAYER_UPDATE_RESTING", now)
	for _, ev in ipairs(REQUESTS) do ns.RegisterEvent(ev, now) end
	ns.RegisterEvent("PLAYER_LEAVING_WORLD", leaving)
	ns.RegisterEvent("PLAYER_LOGOUT", leaving)
end

local function stop()
	if not started then return end
	started = false
	gen, pending = gen + 1, false
	for _, ev in ipairs(EVENTS) do ns.UnregisterEvent(ev, later) end
	ns.Off(tabsHandle)
	ns.UnregisterEvent("PLAYER_UPDATE_RESTING", now)
	for _, ev in ipairs(REQUESTS) do ns.UnregisterEvent(ev, now) end
	ns.UnregisterEvent("PLAYER_LEAVING_WORLD", leaving)
	ns.UnregisterEvent("PLAYER_LOGOUT", leaving)
end

local loggedIn = false
ns.OnLogin(function()
	loggedIn = true
	if not Alts.Enabled() then return end
	if C_Timer and C_Timer.After then schedule(LOGIN_DELAY) else now() end
	start()
end)

ns.On("SETTING_CHANGED", function(path)
	if not loggedIn or type(path) ~= "string" or not (path == "alts.enabled" or path == "alts" or path == "") then return end
	if Alts.Enabled() then
		start()
		now()
	else
		stop()
	end
end)

ns.RegisterCommand("alts", function() ns.Fire("SHOW_ALTS") end, L["Show your characters"])
