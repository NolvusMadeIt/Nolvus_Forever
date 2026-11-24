local ADDON, ns = ...

local Data = {}
ns.Data = Data

local type, pcall, tostring = type, pcall, tostring
local lower = string.lower

local state = {}

local readable = ns.Compat.Readable

local function alreadyLoaded(name)
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
	if not isLoaded then return false end
	local ok, loading, loaded = pcall(isLoaded, name)
	if not ok then return false end
	if loaded == nil then loaded = loading end
	return readable(loaded) == true
end

function Data.Pack(name)
	if type(name) ~= "string" or name == "" then return false, "missing" end
	local s = state[name]
	if s then
		if s.loaded then return true end
		if s.reason ~= "combat" then return false, s.reason end
	end
	if alreadyLoaded(name) then
		state[name] = { loaded = true }
		return true
	end
	if InCombatLockdown and InCombatLockdown() then
		state[name] = { loaded = false, reason = "combat" }
		return false, "combat"
	end
	local load = C_AddOns and C_AddOns.LoadAddOn
	if not load then
		state[name] = { loaded = false, reason = "unavailable" }
		return false, "unavailable"
	end
	local ok, loaded, reason = pcall(load, name)
	if not ok then
		ns.Debug("Data.Pack:", name, tostring(loaded))
		state[name] = { loaded = false, reason = "error" }
		return false, "error"
	end
	loaded = readable(loaded)
	if loaded then
		state[name] = { loaded = true }
		return true
	end
	reason = readable(reason)
	reason = type(reason) == "string" and reason ~= "" and lower(reason) or "unknown"
	state[name] = { loaded = false, reason = reason }
	return false, reason
end

function Data.Info(name)
	local s = state[name]
	local info = { loaded = (s and s.loaded) or alreadyLoaded(name), reason = s and s.reason or nil }
	if info.loaded and UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
		local ok = pcall(UpdateAddOnMemoryUsage)
		if ok then
			local got, kb = pcall(GetAddOnMemoryUsage, name)
			kb = got and readable(kb) or nil
			if type(kb) == "number" then info.memoryKB = kb end
		end
	end
	return info
end

local COMPANIONS = { "Nolvus_Pack", "Nolvus_Codex", "Nolvus_Nav", "Nolvus_QuestDB", "Nolvus_ItemDB", "Nolvus_WorldData" }
local REQUIRED = { Nolvus_Pack = true, Nolvus_Codex = true }
local FACTION_PARTS = { "Nolvus_Pack", "Nolvus_Professions" }

local function installed(name)
	local A = C_AddOns
	if not A then return true end
	if alreadyLoaded(name) then return true end
	if A.DoesAddOnExist then
		local ok, exists = pcall(A.DoesAddOnExist, name)
		if ok then return readable(exists) == true end
	end
	if not A.GetAddOnInfo then return true end
	local ok, _, _, _, _, reason = pcall(A.GetAddOnInfo, name)
	return ok and readable(reason) ~= "MISSING"
end

local function versionOf(name)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not get then return nil end
	local ok, v = pcall(get, name, "Version")
	v = ok and readable(v) or nil
	return type(v) == "string" and v ~= "" and v or nil
end

local function moduleOf(name)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not get then return nil end
	local ok, m = pcall(get, name, "X-Nolvus-Module")
	m = ok and readable(m) or nil
	return type(m) == "string" and m ~= "" and m or nil
end

local function known(v)
	return type(v) == "string" and v ~= "" and v ~= "dev"
end

-- The companions are one release with the addon when their data is new enough for it: a UI-only
-- release (2.1.0) runs on the 2.0.9 / 2.0.10 data folders, so only a folder older than DATA_MIN or
-- from another major release counts as mixed. Folders on their own numbering (0.x: the Nav_EK and
-- Nav_Kalimdor routes) are never compared.
local DATA_MIN = "2.0.9"
local function parts(v)
	local out = {}
	for n in tostring(v):gmatch("%d+") do out[#out + 1] = tonumber(n) end
	return out
end
local function older(a, b)
	local x, y = parts(a), parts(b)
	for i = 1, math.max(#x, #y) do
		local p, q = x[i] or 0, y[i] or 0
		if p ~= q then return p < q end
	end
	return false
end
local function mixed(v, mine)
	local x, y = parts(v), parts(mine)
	if not (x[1] and y[1]) or x[1] == 0 then return false end
	if x[1] ~= y[1] then return true end
	return older(v, DATA_MIN)
end

local function check(name, s)
	if s.seen[name] then return end
	s.seen[name] = true
	if not installed(name) then
		if REQUIRED[name] then s.missing[#s.missing + 1] = name end
	else
		local v = versionOf(name)
		if known(v) and known(s.mine) and not moduleOf(name) and mixed(v, s.mine) then s.stale[#s.stale + 1] = name .. " " .. v end
	end
end

local LOCALES = { "deDE", "esES", "esMX", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }

local function retiredLocales()
	local out = {}
	if not (C_AddOns and (C_AddOns.DoesAddOnExist or C_AddOns.GetAddOnInfo)) then return out end
	for _, l in ipairs(LOCALES) do
		if installed("Nolvus_Pack_" .. l) or installed("Nolvus_Names_" .. l) then out[#out + 1] = l end
	end
	return out
end

local SEPARATE = { [ADDON] = true, Nolvus_Recorder = true }

local function listed()
	local out = {}
	local A = C_AddOns or {}
	local count, info = A.GetNumAddOns or GetNumAddOns, A.GetAddOnInfo or GetAddOnInfo
	if not (count and info) then return out end
	local ok, n = pcall(count)
	n = ok and readable(n) or nil
	if type(n) ~= "number" then return out end
	local retired = {}
	for _, l in ipairs(LOCALES) do
		retired["Nolvus_Pack_" .. l], retired["Nolvus_Names_" .. l] = true, true
	end
	for i = 1, n do
		local got, name = pcall(info, i)
		name = got and readable(name) or nil
		if type(name) == "string" and name:find("^Nolvus_") and not SEPARATE[name] and not retired[name] then out[#out + 1] = name end
	end
	return out
end

function Data.CheckInstall()
	local s = { missing = {}, stale = {}, seen = {}, mine = ns.version }
	for _, name in ipairs(COMPANIONS) do check(name, s) end
	local language = ns.Names and ns.Names.PackName()
	if language then check(language, s) end
	local race = UnitRace and readable((select(2, UnitRace("player")))) or nil
	if type(race) == "string" and race ~= "" then check("Nolvus_Pack_" .. race, s) end
	local faction = ns.Compat.GetPlayerFaction and ns.Compat.GetPlayerFaction()
	for _, base in ipairs(FACTION_PARTS) do
		if faction and installed(base) then
			local part = base .. "_" .. faction
			if installed(part) then
				check(part, s)
			else
				s.seen[part] = true
				s.missing[#s.missing + 1] = part
			end
		end
	end
	for _, name in ipairs(listed()) do check(name, s) end
	return s.missing, s.stale, retiredLocales()
end

function Data.InstallLine()
	local _, stale = Data.CheckInstall()
	if #stale == 0 then return nil end
	return "mixed: Nolvus Guides " .. tostring(ns.version) .. ", " .. table.concat(stale, ", ")
end

ns.OnLogin(function()
	local missing, stale, retired = Data.CheckInstall()
	-- never in chat: an install problem goes to Nolvus Guides' own Lua errors window
	local function note(text) if ns.NoteError then ns.NoteError(text) end end
	if #retired > 0 then
		note(string.format(ns.L["Nolvus Guides no longer uses the old folders Nolvus_Pack_<language> and Nolvus_Names_<language> (%s): Nolvus_<language> holds both now. Close the game and delete them from Interface/AddOns."],
			table.concat(retired, ", ")))
	end
	if #missing == 0 and #stale == 0 then return end
	local list = { "Nolvus Guides " .. tostring(ns.version) }
	for _, v in ipairs(stale) do list[#list + 1] = v end
	if #missing > 0 then list[#list + 1] = string.format(ns.L["%s not installed"], table.concat(missing, ", ")) end
	note(string.format(ns.L["Your install is mixed or incomplete (%s). Close the game, delete every Nolvus Guides folder in Interface/AddOns and install Nolvus Guides again: with the Nolvus Guides Client, the CurseForge app, or the latest zip from GitHub Releases (not \"Source code\")."],
		table.concat(list, ", ")))
end)
