













































local ADDON, ns = (...), NolvusQuests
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











local COMPANIONS = { "NolvusQuests_Guides", "NolvusQuests_Data", "NolvusQuests_RoamMode", "NolvusQuests_Options", "NolvusQuests_Skins", "NolvusQuests_Nav", "NolvusQuests_Arcade", "NolvusQuests_QuestDB" }
local REQUIRED = { NolvusQuests_Guides = true, NolvusQuests_Data = true, NolvusQuests_RoamMode = true, NolvusQuests_Options = true }






local FOLDED = {}
for _, name in ipairs({ "NolvusQuests_Looks", "NolvusQuests_SkinAPI", "NolvusQuests_TabStyles", "NolvusQuests_Experimental", "NolvusQuests_Layout_Atlas" }) do FOLDED[name] = true end
for _, skin in ipairs({ "Vellum", "Lumen", "Beacon", "Aurora", "Hairline", "Umbra", "Waymark", "Lanterns", "Sheen", "Atlas" }) do FOLDED["NolvusQuests_Skin_" .. skin] = true end
for _, race in ipairs({ "Human", "Orc", "Dwarf", "NightElf", "Scourge", "Tauren", "Gnome", "Troll", "Skyborne" }) do FOLDED["NolvusQuests_Guides_" .. race] = true end


function Data.Folded(name)
	return FOLDED[name] == true
end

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
Data.Installed = installed

local function versionOf(name)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not get then return nil end
	local ok, v = pcall(get, name, "Version")
	v = ok and readable(v) or nil
	return type(v) == "string" and v ~= "" and v or nil
end



local function known(v)
	return type(v) == "string" and v ~= "" and v ~= "dev"
end



local function check(name, s)
	if s.seen[name] then return end
	s.seen[name] = true
	if not installed(name) then
		if REQUIRED[name] then s.missing[#s.missing + 1] = name end
	else
		local v = versionOf(name)
		if known(v) and known(s.mine) and v ~= s.mine then s.stale[#s.stale + 1] = name .. " " .. v end
	end
end



local LOCALES = { "deDE", "esES", "esMX", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }

local function retiredLocales()
	local out = {}
	if not (C_AddOns and (C_AddOns.DoesAddOnExist or C_AddOns.GetAddOnInfo)) then return out end
	for _, l in ipairs(LOCALES) do
		if installed("NolvusQuests_Guides_" .. l) or installed("NolvusQuests_Names_" .. l) then out[#out + 1] = l end
	end
	return out
end





local SEPARATE = { NolvusQuests_Recorder = true }








local function listed()
	local out, regions, folded = {}, 0, {}
	local A = C_AddOns or {}
	local count, info = A.GetNumAddOns or GetNumAddOns, A.GetAddOnInfo or GetAddOnInfo
	if not (count and info) then return out, regions, folded end
	local ok, n = pcall(count)
	n = ok and readable(n) or nil
	if type(n) ~= "number" then return out, regions, folded end
	local retired = {}
	for _, l in ipairs(LOCALES) do
		retired["NolvusQuests_Guides_" .. l], retired["NolvusQuests_Names_" .. l] = true, true
	end
	for i = 1, n do
		local got, name = pcall(info, i)
		name = got and readable(name) or nil
		if type(name) ~= "string" then
		elseif name:find("^NolvusQuests_Nav_R%d+_%d+_%d+$") then
			regions = regions + 1
		elseif FOLDED[name] then
			folded[#folded + 1] = name
		elseif name:find("^NolvusQuests_") and not name:find("^NolvusQuests_Skin_") and not name:find("^NolvusQuests_Layout_") and not SEPARATE[name] and not retired[name] then
			out[#out + 1] = name
		end
	end
	table.sort(folded)
	return out, regions, folded
end

function Data.CheckInstall()
	local s = { missing = {}, stale = {}, seen = {}, mine = ns.version }
	for _, name in ipairs(COMPANIONS) do check(name, s) end



	local language = ns.Names and ns.Names.PackName()
	if language then check(language, s) end



	local faction = ns.Compat.GetPlayerFaction and ns.Compat.GetPlayerFaction()
	if faction and installed("NolvusQuests_Guides") then
		local part = "NolvusQuests_Guides_" .. faction
		if installed(part) then
			check(part, s)
		else
			s.seen[part] = true
			s.missing[#s.missing + 1] = part
		end
	end
	local others, regions, folded = listed()
	for _, name in ipairs(others) do check(name, s) end
	return s.missing, s.stale, retiredLocales(), regions, folded
end




function Data.InstallLine()
	local _, stale = Data.CheckInstall()
	if #stale == 0 then return nil end
	return "mixed: Nolvus " .. tostring(ns.version) .. ", " .. table.concat(stale, ", ")
end

ns.OnLogin(function()
	local missing, stale, retired, regions, folded = Data.CheckInstall()
	if #retired > 0 then
		ns.Print(string.format(ns.L["Nolvus no longer uses the old folders NolvusQuests_Guides_<language> and NolvusQuests_Names_<language> (%s): NolvusQuests_<language> holds both now. Close the game and delete them from Interface/AddOns."],
			table.concat(retired, ", ")))
	end
	if regions > 0 then
		ns.Print(string.format(ns.L["Nolvus no longer uses its %d walking map folders named NolvusQuests_Nav_R (NolvusQuests_Nav_R0_6_6 and the like): NolvusQuests_Nav_EK and NolvusQuests_Nav_Kalimdor hold those maps now. Close the game and delete the NolvusQuests_Nav_R folders from Interface/AddOns."], regions))
	end
	if #folded > 0 then
		ns.Print(string.format(ns.L["Nolvus no longer uses these folders (%s): since 0.4.3 they are inside Nolvus, NolvusQuests_Guides_Alliance, NolvusQuests_Guides_Horde and NolvusQuests_Skins. Close the game and delete them from Interface/AddOns."],
			table.concat(folded, ", ")))
	end
	if #missing == 0 and #stale == 0 then return end
	local list = { "Nolvus " .. tostring(ns.version) }
	for _, v in ipairs(stale) do list[#list + 1] = v end
	if #missing > 0 then list[#list + 1] = string.format(ns.L["%s not installed"], table.concat(missing, ", ")) end
	ns.Print(string.format(ns.L["Your install is mixed or incomplete (%s). Close the game, delete every Nolvus folder in Interface/AddOns and install Nolvus again: with the Nolvus Client, the CurseForge app, or the latest zip from GitHub Releases (not \"Source code\")."],
		table.concat(list, ", ")))
end)
