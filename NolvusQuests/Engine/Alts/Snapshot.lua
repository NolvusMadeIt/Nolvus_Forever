






































local ADDON, ns = (...), NolvusQuests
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






local function playerKey()
	local name = Compat.UnitFullName("player")
	if not name then return nil end
	local realm = Compat.RealmName()
	return realm and (name .. "-" .. realm) or name, name
end




local function filedWithRealm(store, name, key)
	local prefix = name .. "-"
	local blank, realmed = nil, {}
	for k, e in pairs(store) do
		if k ~= key and type(k) == "string" and type(e) == "table" and k:sub(1, #prefix) == prefix and (e.name == nil or e.name == name) then
			if k == prefix then blank = k else realmed[#realmed + 1] = k end
		end
	end
	table.sort(realmed)
	return blank, realmed
end








local function claim(store, key, name)
	local blank, realmed = filedWithRealm(store, name, key)
	local e
	if #realmed == 1 then
		e = store[realmed[1]]
		store[realmed[1]] = nil
	end
	if blank then
		local b = store[blank]
		store[blank] = nil
		if e then
			for k, v in pairs(b) do
				if k ~= "realm" then e[k] = v end
			end
		else
			e = b
		end
	end
	if not e then return nil end
	if e.realm == "" then e.realm = nil end
	e.key = key
	store[key] = e
	return e
end

function Alts.Key()
	return (playerKey())
end

function Alts.Unclaimed()
	if Compat.RealmName() then return {} end
	local key, name = playerKey()
	if not key then return {} end
	local store, out = chars(), {}
	local _, realmed = filedWithRealm(store, name, key)
	for i, k in ipairs(realmed) do out[i] = store[k] end
	return out
end



local function oldKey(key, info)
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








function Alts.Write(silent, touch)
	if not Alts.Enabled() then return false end
	local key, name = playerKey()
	if not key then return false end
	local store = chars()
	local e = store[key]
	if touch then
		if type(e) ~= "table" then return false end
		e.seen = Compat.Now()
		return true
	end
	local info = Compat.GetPlayerInfo()
	if type(e) ~= "table" then
		e = not Compat.RealmName() and claim(store, key, name) or nil
	end
	if type(e) ~= "table" then

		local old = oldKey(key, info)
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
		e.name, e.realm = name, info.realm or e.realm
		e.class, e.race = info.class or e.class, info.race or e.race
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

		local M = ns.Materials
		if M and M.OwnCounts then e.mats = M.OwnCounts() end
		local tabs, active = tabList()
		if tabs then e.tabs, e.active = tabs, active end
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
		ns.After(delay, function()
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

function Alts.Rested(entry, at, current)
	if current == nil then current = isCurrent(entry) end
	if current then
		if (entry.level or 0) >= maxLevel() then return nil end
		return liveRested() or 0
	end
	return Alts.ProjectRested(entry, at)
end


local function fraction(entry, at)
	local r = Alts.ProjectRested(entry, at)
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
	local function byRecent(a, b)
		local sa, sb = a.seen or 0, b.seen or 0
		if sa ~= sb then return sa > sb end
		return a.key < b.key
	end
	local me = Alts.Key()
	local rank
	if sortBy == "rested" then
		local cache = {}
		for _, e in ipairs(list) do
			if e.key ~= me then cache[e] = fraction(e, at) end
		end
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





local EVENTS = { "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_MONEY", "SKILL_LINES_CHANGED" }
local REQUESTS = { "PLAYER_CAMPING", "PLAYER_QUITING" }
local started, tabsHandle, matsHandle = false, nil, nil


local function start()
	if started then return end
	started = true
	for _, ev in ipairs(EVENTS) do ns.RegisterEvent(ev, later) end
	tabsHandle = ns.On("TABS_CHANGED", later)
	matsHandle = ns.On("MATERIALS_COUNTS", later)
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
	ns.Off(matsHandle)
	ns.UnregisterEvent("PLAYER_UPDATE_RESTING", now)
	for _, ev in ipairs(REQUESTS) do ns.UnregisterEvent(ev, now) end
	ns.UnregisterEvent("PLAYER_LEAVING_WORLD", leaving)
	ns.UnregisterEvent("PLAYER_LOGOUT", leaving)
end

local loggedIn = false
ns.OnLogin(function()
	loggedIn = true
	if not Alts.Enabled() then return end


	local key, name = playerKey()
	if key and not Compat.RealmName() and type(chars()[key]) ~= "table" then claim(chars(), key, name) end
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
