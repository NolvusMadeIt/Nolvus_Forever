




































local _, ns = nil, NolvusQuests
local L, Names = ns.L, ns.Names
local Readable = ns.Compat.Readable

local Language = {}
ns.Language = Language



local LANGUAGE = {
	deDE = "German", esES = "Spanish (Spain)", esMX = "Spanish (Latin America)", frFR = "French", koKR = "Korean",
	ptBR = "Portuguese (Brazil)", ruRU = "Russian", zhCN = "Simplified Chinese", zhTW = "Traditional Chinese",
}
local FOLLOW, ENGLISH = "game", "enUS"
Language.CHOICES = { FOLLOW, ENGLISH, "deDE", "esES", "esMX", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }

local function loadFolder(pack)
	local load = C_AddOns and C_AddOns.LoadAddOn
	if not (pack and load) then return end
	local ok, loaded, reason = pcall(load, pack)
	if not (ok and Readable(loaded)) then
		ns.Log("Locale: " .. pack .. " not loaded: " .. tostring(ok and Readable(reason) or loaded))
	end
end

loadFolder(Names.PackName())

function Language.Get()
	local v = NolvusQuestsLanguage
	if v == ENGLISH or LANGUAGE[v] then return v end
	return FOLLOW
end

function Language.Set(name)
	if name ~= FOLLOW and name ~= ENGLISH and not LANGUAGE[name] then return false end
	NolvusQuestsLanguage = name ~= FOLLOW and name or nil
	return true
end

local function english(loc) return loc == "enUS" or loc == "enGB" end

ns.OnInit(function()
	local want = Language.Get()
	if want == FOLLOW then return end
	local shown = Names.Language()
	if want == shown or (english(want) and english(shown)) then return end
	for k in pairs(L) do L[k] = nil end
	Names.SetLanguage(want)
	ns.GuideTexts.SetLanguage(want)
	loadFolder(Names.PackName())
	ns.Fire("NAMES_LOADED")
end)

ns.OnLogin(function()
	if Language.Get() ~= FOLLOW then return end
	local pack = Names.PackName()
	local language = pack and LANGUAGE[Names.Language()]
	if not language then return end
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
	if not isLoaded then return end
	local ok, loaded = pcall(isLoaded, pack)
	if ok and Readable(loaded) then return end
	if ns.Data.Installed(pack) then return end
	ns.Print(("the %s language files (%s) are missing, so Nolvus shows in English."):format(language, pack))
end)


local TYPED = { english = ENGLISH, follow = FOLLOW }
for _, c in ipairs(Language.CHOICES) do TYPED[c:lower()] = c end

ns.RegisterCommand("language", function(rest)
	local typed = rest and rest:match("^%s*(.-)%s*$") or ""
	local choices = table.concat(Language.CHOICES, ", ")
	if typed == "" then
		ns.Print((L["Language: %s. Change it with /nolvusquests language <name>, one of: %s."]):format(Language.Get(), choices))
		return
	end
	local name = TYPED[typed:lower()]
	if not (name and Language.Set(name)) then
		ns.Print((L["No language '%s'. Choose one of: %s."]):format(typed, choices))
		return
	end
	ns.Print((L["Language: %s, from the next /reload."]):format(name))
end, L["Choose Nolvus's language (game, enUS, deDE...), from the next /reload"], true)
