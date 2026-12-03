-- Helpers the 2.1.2 main window (GuidePicker) needs, taken from that backup's UI/UI.lua
-- and wired to the 3.0 core. No settings window chrome is built here.
local _, NG = ...
local ns = NG.Legacy
local UI = ns.UI
local L = ns.L
local format = string.format

-- the picker's project state (recent guides, favourites, last selection) for this character
function ns.CharState()
	local db = NG.db or {}
	if type(db.studioChars) ~= "table" then db.studioChars = {} end
	local key = tostring(UnitName and UnitName("player") or "?") .. "-" .. tostring(GetRealmName and GetRealmName() or "?")
	if type(db.studioChars[key]) ~= "table" then db.studioChars[key] = {} end
	return db.studioChars[key]
end

function ns.IsLoggedIn()
	return IsLoggedIn and IsLoggedIn() or false
end

function ns.LC(_, text) return text end

function ns.FactionName(f)
	if f == "Alliance" or f == "Horde" then return f end
	return f
end

-- load a guide into the 3.0 tracker (the 2.x picker calls this; no tab bar here)
ns.Engine = ns.Engine or {}
if not ns.Engine.SetGuide then
	function ns.Engine.SetGuide(id)
		if id and NG.LoadGuideById then NG:LoadGuideById(id) end
	end
end

function UI.PlayerFaction()
	local C = ns.Compat
	if C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" and (info.faction == "Alliance" or info.faction == "Horde") then return info.faction end
	end
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f == "Alliance" or f == "Horde" then return f end
	return nil
end

local function mapName(map)
	local C = ns.Compat
	if C and C.GetMapName then
		local ok, name = pcall(C.GetMapName, map)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	if C_Map and C_Map.GetMapInfo and map then
		local ok, info = pcall(C_Map.GetMapInfo, map)
		if ok and type(info) == "table" and type(info.name) == "string" then return info.name end
	end
	return nil
end
function UI.MapName(map)
	return mapName(map) or (map and format(L["Map %d"], map)) or nil
end

function UI.QuestTitle(quest)
	local C = ns.Compat
	if quest and C and C.GetQuestTitle then
		local ok, title = pcall(C.GetQuestTitle, quest)
		if ok and title and title ~= "" then return title end
	end
	return nil
end

function UI.LevelRange(lo, hi)
	if not lo and not hi then return nil end
	lo, hi = lo or hi, hi or lo
	if lo == hi then return tostring(lo) end
	return lo .. "\226\128\147" .. hi
end

local RACE_ID = { Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5, Tauren = 6, Gnome = 7, Troll = 8 }
local RACE_NAMES = {
	Scourge = "Undead", NightElf = "Night Elf", BloodElf = "Blood Elf", HighmountainTauren = "Highmountain Tauren",
	LightforgedDraenei = "Lightforged Draenei", VoidElf = "Void Elf", DarkIronDwarf = "Dark Iron Dwarf",
	MagharOrc = "Mag'har Orc", KulTiran = "Kul Tiran", ZandalariTroll = "Zandalari Troll",
}
function UI.RaceName(file)
	if type(file) ~= "string" then return "" end
	local id = RACE_ID[file]
	local get = id and C_CreatureInfo and C_CreatureInfo.GetRaceInfo
	local info = get and get(id)
	if type(info) == "table" and type(info.raceName) == "string" and info.raceName ~= "" then return info.raceName end
	local name = RACE_NAMES[file] or file:gsub("(%l)(%u)", "%1 %2")
	return L[name]
end

function UI.ClassName(file)
	if type(file) ~= "string" then return "" end
	local names = LOCALIZED_CLASS_NAMES_MALE
	if type(names) == "table" and type(names[file]) == "string" then return names[file] end
	return L[file:sub(1, 1) .. file:sub(2):lower()]
end

function UI.RaceList(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	local out = {}
	for i, r in ipairs(list) do out[i] = UI.RaceName(r) end
	if #out == 2 then return format(L["%s and %s"], out[1], out[2]) end
	return table.concat(out, ", ")
end

function UI.ClassList(list)
	if type(list) ~= "table" then return nil end
	local out = {}
	for i, c in ipairs(list) do out[i] = UI.ClassName(c) end
	return #out > 0 and table.concat(out, ", ") or nil
end

function UI.PlayerClass()
	local C = ns.Compat
	if C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" and type(info.class) == "string" then return UI.ClassName(info.class) end
	end
	local loc, file = UnitClass and UnitClass("player")
	if type(loc) == "string" then return loc end
	if type(file) == "string" then return UI.ClassName(file) end
	return nil
end

function UI.Category(guide)
	local c = guide and guide.category
	if type(c) ~= "string" or c == "" then return "Leveling" end
	return c
end

function UI.GuidePlace(guide)
	if not guide then return nil end
	local z = type(guide.zone) == "number" and mapName(guide.zone) or guide.zoneName
	if type(z) ~= "string" or z == "" then return nil end
	if UI.Category(guide) == "Leveling" or guide.faction then return z end
	return nil
end

function UI.GuideMeta(guide)
	local parts = {}
	local cat = UI.Category(guide)
	if cat ~= "Leveling" then parts[#parts + 1] = L[cat] end
	local place = UI.GuidePlace(guide)
	if place then parts[#parts + 1] = place end
	local lv = UI.LevelRange(guide.minLevel, guide.maxLevel)
	if lv then parts[#parts + 1] = L["Levels"] .. " " .. lv end
	return table.concat(parts, "  \194\183  ")
end

-- optional 2.x hooks the picker calls when they exist; empty here so the window still opens
-- XP chip on a guide's detail pane (full tip needs the 2.x Levels module; the window still opens)
UI.LevelTip = {
	Chip = function(parent)
		local f = CreateFrame("Frame", nil, parent)
		f:SetSize(1, 1)
		f:Hide()
		return f
	end,
	Set = function(chip)
		if chip then chip:Hide() end
		return nil
	end,
}

-- For now the main window lists only the guide list and the guide window (tracker) settings.
-- The other pages and tools keep their code and still open by name; they are just not listed.
-- the main window's settings: Tracker, Guide helpers, then our own pages (Settings\MainPages.lua)
NG.MainWindowPages = NG.MainWindowPages or {
	mwtracker = true, mwquesting = true, mwarrow = true, mwmaps = true, mwtravel = true, mwother = true,
	general = true, lookandfeel = true, guidewindow = true, waypointarrow = true, auto = true, extras = true,
	travel = true, gearadvisor = true, mapicons = true, advanced = true,
}
NG.MainWindowSections = NG.MainWindowSections or {}

ns.On("TOGGLE_PICKER", function()
	local P = UI.Picker
	if P and P.frame and P.frame:IsShown() then
		P.frame:Hide()
	elseif UI.ShowPicker then
		UI.ShowPicker()
	end
end)

-- the Studio Writer is part of 3.0 (its own window, loaded when first opened)
ns.Optional = ns.Optional or {}
function ns.Optional.HasStudio()
	return ns.Studio ~= nil
end
function ns.Optional.Studio(load)
	if ns.UI and ns.UI.Studio and ns.UI.Studio.CopyGuide then return ns.UI.Studio end
	if load and NG.OpenStudioWriter then NG:OpenStudioWriter() end
	if ns.UI and ns.UI.Studio then return ns.UI.Studio end
	return ns.Studio
end
