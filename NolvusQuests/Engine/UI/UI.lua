








local ADDON, ns = (...), NolvusQuests
local UI = {}
ns.UI = UI

local Theme = ns.Theme
local L = ns.L
local format, type = string.format, type

ns.RegisterDefaults("ui", {
	shown = true,
	locked = false,
	lockHud = false,
	growUp = false,
	barsBottom = false,
	compact = false,
	style = "standard",
	backing = "soft",
	barShown = false,
	scale = 1,
	opacity = 1,
	bgOpacity = 0.94,
	width = 340,
	stepListHeight = 0,
	maxHeight = 0.5,
	footAt = "goals",
	heightMode = "fit",
	wholeStep = false,
	upcoming = 0,
	upcomingOpen = false,
	showNotes = true,
	notesOpen = false,
	combat = "show",
	instance = "hide",
	reduceMotion = false,
	classCardSound = true,

	skin = "nolvusquests",
	font = "skin",
	textSize = 1,
	guideTextSize = 1,
	scheme = "dusk",
	accent = false,
	bgColor = false,
	brightness = 0,
	matchAccent = true,
	classAccent = false,
	matchFont = false,
	menuScale = 1,
	pickerScale = 1,

	border = true,
	borderColor = false,
	borderAccent = false,
	borderSize = 1,
	band = true,
	shadow = true,


})

UI.MIN_WIDTH, UI.MAX_WIDTH = 260, 560




UI.MIN_SCALE, UI.MAX_SCALE = 0.5, 2
UI.MIN_HEIGHT = 200


function UI.PlayerFaction()
	local C = ns.Compat
	if C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" and (info.faction == "Alliance" or info.faction == "Horde") then return info.faction end
	end
	return nil
end


local mapName = ns.Compat.MapName
function UI.MapName(map)
	return mapName(map) or (map and format(L["Map %d"], map)) or nil
end







local OUTSIDE_YARDS = 800
function UI.PlaceName(place)
	local map = type(place) == "table" and place.map
	if not map then return nil end
	local C = ns.Compat
	if not (C.IsWideMap and C.IsWideMap(map)) then return UI.MapName(map), true end
	local E, KD, D = ns.Engine, ns.KindDungeon, ns.Dungeons
	local key = KD and KD.KeyOf and E and E.GetGuide and KD.KeyOf(E.GetGuide())
	local d = key and D and D.Get and D.Get(key)
	local e = d and d.entrance
	if e and e.map and C.MapToWorld and place.x and place.y then
		local i1, a1, b1 = C.MapToWorld(map, place.x, place.y, place.f)
		local i2, a2, b2 = C.MapToWorld(e.map, e.x, e.y, e.f)
		if i1 and i1 == i2 and a1 and a2 and ((a1 - a2) ^ 2 + (b1 - b2) ^ 2) ^ 0.5 <= OUTSIDE_YARDS then
			return format(L["%s, outside the instance"], d.name), false
		end
	end
	local info = C_Map and C_Map.GetMapInfoAtPosition and place.x and place.y
		and C_Map.GetMapInfoAtPosition(map, place.x / 100, place.y / 100)
	if info and info.name and info.name ~= "" and info.mapID ~= map then return info.name, false end
	return UI.MapName(map), true
end



function UI.PlaceLocation(place)
	local name, xy = UI.PlaceName(place)
	if not name then return nil end
	if xy and place.x and place.y then return format("%s  %.1f, %.1f", name, place.x, place.y) end
	return name
end

function UI.QuestTitle(quest)
	local C = ns.Compat
	if quest and C and C.GetQuestTitle then
		local ok, title = pcall(C.GetQuestTitle, quest)
		if ok and title and title ~= "" then return title end
	end
	return nil
end







function UI.QuestTip(owner, quest, anchor, extra, title)
	local C, Q, lines = ns.Compat, ns.QuestDB, {}
	local ok, r = pcall(function() return Q and Q.IsLoaded() and Q.GetQuest(quest) end)
	r = ok and r or {}
	local level = C.GetQuestLevel(quest) or r.level
	if level then
		lines[#lines + 1] = { left = L["Level"], right = (r.minLevel and r.minLevel ~= level) and format(L["%d (from %d)"], level, r.minLevel) or tostring(level) }
	end
	local zone = type(r.zone) == "number" and r.zone > 0 and C.GetAreaName(r.zone)
	if zone then lines[#lines + 1] = { left = L["Zone"], right = zone } end
	if r.id then lines[#lines + 1] = { left = L["Faction"], right = ns.FactionName(r.faction) or L["Both factions"] } end
	local new = ns.NewQuests and ns.NewQuests.TooltipText(quest)
	if new then lines[#lines + 1] = { new, Theme.Accent() } end
	for _, o in ipairs(C.GetQuestObjectives(quest) or {}) do
		if o.text ~= "" then lines[#lines + 1] = { o.text, Theme.TipColor(o.finished and "success" or "text") } end
	end
	for _, l in ipairs(extra or {}) do lines[#lines + 1] = l end
	ns.Widgets.Tooltip(owner, anchor, title or UI.QuestTitle(quest) or r.title or (L["Quest"] .. " " .. quest), lines)
end


function UI.LevelRange(lo, hi)
	if not lo and not hi then return nil end
	lo, hi = lo or hi, hi or lo
	if lo == hi then return tostring(lo) end
	return lo .. "\226\128\147" .. hi
end



function UI.GuideLevels(g)
	return UI.LevelRange(ns.Guides.Levels(g))
end




function UI.GuideRange(g)
	if UI.Category(g) == "Professions" then return nil end
	return UI.GuideLevels(g)
end



UI.PROFESSION_SPELL = {
	[171] = 2259, [164] = 2018, [333] = 7411, [202] = 4036, [165] = 2108, [197] = 3908, [185] = 2550, [129] = 3273,
	[186] = 2575, [182] = 2366, [393] = 8613, [356] = 7620, [633] = 1804,
}
function UI.ProfessionIcon(line)
	local spell = UI.PROFESSION_SPELL[line]
	local C = ns.Compat
	return spell and C.SpellIcon and C.SpellIcon(spell) or nil
end



local function guideLines(g)
	if type(g) ~= "table" or UI.Category(g) ~= "Professions" then return nil end
	local two = type(g.skillLines) == "table" and #g.skillLines == 2 and g.skillLines or nil
	if two then return two[1], two[2] end
	local sec = type(g.sections) == "table" and g.sections[1]
	return type(sec) == "table" and sec.skillLine or nil
end




function UI.GuideArt(g)
	local a, b = guideLines(g)
	local icon = a and UI.ProfessionIcon(a)
	if icon then return icon, b and UI.ProfessionIcon(b) or nil end
	if type(g) ~= "table" or UI.Category(g) ~= "Professions" then return nil end
	local item = type(g.collects) == "table" and g.collects[1]
	local C = ns.Compat
	return type(item) == "number" and C.ItemIcon and C.ItemIcon(item) or nil
end





UI.PROFESSION_GLYPH = {
	[186] = "mining", [182] = "herbalism", [393] = "skinning", [197] = "tailoring", [164] = "blacksmithing", [171] = "alchemy",
	[202] = "engineering", [129] = "first-aid", [185] = "cooking", [356] = "fishing", [333] = "enchanting", [165] = "leatherworking",
	[633] = "lockpicking",
}
local GUIDE_ITEM_GLYPH = { [279981] = "prof-camping" }
function UI.ProfessionGlyph(g)
	local a, b = guideLines(g)
	local K = ns.GuideKinds
	local craft = b and b ~= 333 and not (K and K.GATHERING and K.GATHERING[b]) and b or nil
	local name = UI.PROFESSION_GLYPH[(craft or a) or 0]
	if name then return "prof-" .. name end
	local item = type(g) == "table" and UI.Category(g) == "Professions" and type(g.collects) == "table" and g.collects[1]
	return item and GUIDE_ITEM_GLYPH[item] or nil
end





local PROFESSION_GROUP = {
	[186] = 1, [182] = 1, [393] = 1, [356] = 1,
	[171] = 2, [164] = 2, [333] = 2, [202] = 2, [165] = 2, [197] = 2,
}
local PROFESSION_GROUPS = { "Gathering", "Crafting", "Secondary", "Paired guides" }
function UI.ProfessionGroup(g)
	if type(g) ~= "table" or UI.Category(g) ~= "Professions" then return nil end
	local a, b = guideLines(g)


	if not a and type(g.collects) ~= "table" then return nil end
	local rank = b and 4 or PROFESSION_GROUP[a or 0] or 3
	return rank, PROFESSION_GROUPS[rank]
end



function UI.SetArtOrGlyph(t, art, glyph, token)
	local W = ns.Widgets
	if art then
		W.Uncolor(t)
		t:SetTexture(art)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetVertexColor(1, 1, 1, 1)
	else
		t:SetTexture(Theme.Media(glyph))
		t:SetTexCoord(0, 1, 0, 1)
		W.Color(t, token)
	end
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
	return nil
end

function UI.Category(guide)
	local c = guide and guide.category
	if type(c) ~= "string" or c == "" then return "Leveling" end
	return c
end






function UI.QuestDifficulty(level, plevel)
	local r, g, b
	if type(level) == "number" then
		if GetQuestDifficultyColor then
			local ok, c = pcall(GetQuestDifficultyColor, level)
			if ok and type(c) == "table" and type(c.r) == "number" and not ns.Compat.IsSecret(c.r) then r, g, b = c.r, c.g, c.b end
		end
		local t = not r and QuestDifficultyColors
		if type(t) == "table" and type(plevel) == "number" then
			local d = level - plevel
			local key
			if d >= 5 then key = "impossible"
			elseif d >= 3 then key = "verydifficult"
			elseif d >= -4 then key = "difficult"
			else
				local C = ns.Compat
				key = (C and C.IsQuestTrivial and C.IsQuestTrivial(level, plevel)) and "trivial" or "standard"
			end
			local c = t[key]
			if type(c) == "table" and type(c.r) == "number" then r, g, b = c.r, c.g, c.b end
		end
	end
	if not r then r, g, b = Theme.Color("quest") end
	return Theme.Legible(r, g, b)
end




UI.CATEGORY_ICON = {
	Leveling = "icon-level", Class = "icon-train", Professions = "icon-craft", Reputation = "icon-rep", Exploration = "icon-explore",
	Legacy = "icon-achieve", Collectibles = "icon-collect", Miscellaneous = "icon-treasure", Dungeons = "icon-dungeon",
	Favorites = "star", Lookup = "search",
}



local PICKER_ONLY = { Favorites = true, Lookup = true }




local PLANNER_ICON = { free = "icon-freemode", carried = "icon-turnin" }



function UI.GuideGlyph(guide)
	if guide == nil then
		local E = ns.Engine
		guide = E and E.GetGuide and E.GetGuide()
	end
	local id = type(guide) == "table" and guide.id or guide
	local Lk = ns.Lookup
	local kind = Lk and Lk.ParseGuideId and Lk.ParseGuideId(id)
	return kind and PLANNER_ICON[kind] or nil
end





function UI.CategoryIcon(c, onTab)
	if type(c) == "table" then
		local own = UI.GuideGlyph(c)
		if own then return own end
		c = c.dungeon and "Dungeons" or UI.Category(c)
	end
	if onTab and PICKER_ONLY[c] then c = nil end
	return UI.CATEGORY_ICON[c] or UI.CATEGORY_ICON.Leveling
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
	local lv = UI.GuideLevels(guide)
	if lv then parts[#parts + 1] = L["Levels"] .. " " .. lv end
	return table.concat(parts, "  \194\183  ")
end





local KIND_COLOR = {
	quest = "quest", npc = "npc", item = "item", place = "place", object = "object", level = "level",
	skill = "skill", spell = "spell", faction = "faction", area = "area", achievement = "achievement",
}








local function objectiveText(goal, counters)
	local lines = goal.t == "complete" and goal.objectiveLines
	if type(lines) ~= "table" or #lines == 0 then return nil end
	local out = {}
	for i, o in ipairs(lines) do
		local s = o.text
		if counters and type(o.max) == "number" and o.max > 0 then
			local cur = o.cur or 0
			local full = goal.status == "done" or cur >= o.max
			s = s .. "  |c" .. Theme.Hex(full and "success" or "text") .. format("%d/%d", cur, o.max) .. "|r"
		end
		out[i] = s
	end
	local text = table.concat(out, counters and "\n" or ", ")
	if goal.useItem then text = format(L["Use %s:"], goal.useItem) .. " " .. text end
	return text
end



local CLOSE_QUOTES = { '"', "\226\128\157", "\226\128\156", "\194\187", "\194\171", "\227\128\141", "\227\128\143" }
local QUOTE_GAPS = { "", " ", "\194\160", "\226\128\175" }
local function pastQuote(text, b)
	for _, gap in ipairs(QUOTE_GAPS) do
		for _, q in ipairs(CLOSE_QUOTES) do
			local s = gap .. q
			if text:sub(b + 1, b + #s) == s then return b + #s end
		end
	end
	return b
end





local function questMarks(q, dungeon)
	local NQ, Dg = ns.NewQuests, ns.Dungeons
	local mark = NQ and NQ.Mark(q) or ""
	if dungeon and Dg and Dg.MarkAfter then mark = mark .. Dg.MarkAfter(q) end
	return mark
end




local function paintSubject(goal, text, hex, dungeon)
	local subject = goal.subject
	if type(subject) ~= "string" or subject == "" then return text end
	local mark = goal.subjectKind == "quest" and goal.quest and questMarks(goal.quest, dungeon) or ""
	if not hex and mark == "" then return text end
	local a, b = text:find(subject, 1, true)
	if not a then return text end
	local name = hex and ("|c" .. hex .. subject .. "|r") or subject
	if mark == "" then return text:sub(1, a - 1) .. name .. text:sub(b + 1) end
	local e = pastQuote(text, b)
	return text:sub(1, a - 1) .. name .. text:sub(b + 1, e) .. mark .. text:sub(e + 1)
end



function UI.MarkQuestName(goal, text, dungeon)
	return paintSubject(goal, text, nil, dungeon)
end




function UI.HereText(v)
	local text = v.hereText or ""
	local title = v.hereTitle
	if (v.here == "turnin" or v.here == "take") and type(title) == "string" and title ~= "" then
		local mark = questMarks(v.quest, true)
		local _, b
		if mark ~= "" then _, b = text:find(title, 1, true) end
		if b then text = text:sub(1, b) .. mark .. text:sub(b + 1) end
	end

	local timer = ns.Timed and ns.Timed.Badge(v)
	return timer and (text .. "  " .. timer) or text
end







function UI.HereStep(v, tip)
	if tip then
		return v.hereTip or format(L["Step %d does this later; done now, that step is shorter or skipped when you get there."], UI.StepNo(v.firstStep or v.step))
	end
	local sub = v.hereSub or format(v.later and L["Step %d, later in this guide"] or L["Step %d"], UI.StepNo(v.firstStep or v.step))
	if v.keptFor then sub = format(L["%s · kept for %s"], sub, v.keptFor) end
	return sub
end








function UI.GoalText(goal, questHex, dungeon)
	local objectives = objectiveText(goal, false)
	if objectives then return objectives end
	local text = goal.text
	local verb, subject = goal.verb, goal.subject
	if type(text) ~= "string" or text == "" then
		if verb and verb ~= "" and subject and subject ~= "" then
			text = verb .. " " .. subject
		else
			text = (subject ~= "" and subject) or verb or ""
		end
	end
	local kind = goal.status ~= "done" and KIND_COLOR[goal.subjectKind]
	if not kind then return paintSubject(goal, text, nil, dungeon) end
	return paintSubject(goal, text, (kind == "quest" and questHex) or Theme.Hex(kind), dungeon)
end


function UI.PlainGoalText(goal)
	local objectives = objectiveText(goal, false)
	if objectives then return objectives end
	local text = goal.text
	if type(text) ~= "string" or text == "" then
		local verb, subject = goal.verb, goal.subject
		if verb and verb ~= "" and subject and subject ~= "" then
			text = verb .. " " .. subject
		else
			text = (subject ~= "" and subject) or verb or ""
		end
	end
	return text
end



local function farmSpot(goal)
	if goal.t ~= "collect" or type(goal.lvl) ~= "table" or type(goal.npcName) ~= "string" then return nil end
	local lo, hi = goal.lvl[1] or goal.lvl.min, goal.lvl[2] or goal.lvl.max
	local lv = UI.LevelRange(lo, hi)
	if lv then return string.format(L["from %s (lvl %s)"], goal.npcName, lv) end
	return string.format(L["from %s"], goal.npcName)
end











UI.FARM_LONG = 60
function UI.FarmLine(goal)
	local f = type(goal.farm) == "table" and goal.farm
	if not f or f.area then return nil end
	local parts = {}
	local above = tonumber(f.above)
	if above and above >= 2 then
		parts[#parts + 1] = string.format(L["No farm at your level: %d levels above you"], above)
	elseif above and above > 0 then
		parts[#parts + 1] = L["1 level above you: careful"]
	end
	if f.minutes and f.minutes > UI.FARM_LONG then
		local lv = type(f.levels) == "table" and UI.LevelRange(f.levels[1], f.levels[2])
		parts[#parts + 1] = lv and string.format(L["Most of it drops as you level %s"], lv) or L["A long farm: most of it drops as you level"]
		if f.market then parts[#parts + 1] = L["or the Auction House"] end
		return table.concat(parts, "  \194\183  ")
	end
	if f.kills and f.minutes then
		parts[#parts + 1] = string.format(L["about %d kills, %d min"], f.kills, f.minutes)
	elseif f.kills then
		parts[#parts + 1] = string.format(L["about %d kills"], f.kills)
	end
	local s = f.second
	if type(s) == "table" and type(s.npcName) == "string" then
		local zone = s.map and UI.MapName(s.map)
		parts[#parts + 1] = zone and string.format(L["or %s (%s)"], s.npcName, zone) or string.format(L["or %s"], s.npcName)
	end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end





function UI.GoalDetail(goal)
	if goal.unavailable then
		local why = goal.unavailableText
		if type(why) ~= "string" or why == "" then why = L["Not offered"] end
		return why
	end
	local parts = {}
	local farm = farmSpot(goal)
	if farm then parts[#parts + 1] = farm end
	local d = goal.detail
	if goal.optional and not goal.lure then d = d and (d .. " \194\183 " .. L["optional"]) or L["Optional"] end
	if d then parts[#parts + 1] = d end
	local chosen = farm or (type(goal.alternatives) == "number" and goal.alternatives > 0 and not (type(goal.farm) == "table" and goal.farm.area))
	if chosen and goal.map then
		local zone = UI.MapName(goal.map)
		if zone and not (d and d:find(zone, 1, true)) then parts[#parts + 1] = zone end
	end
	local farmLine = UI.FarmLine(goal)
	if farmLine then parts[#parts + 1] = farmLine end
	if goal.keptGreyText then parts[#parts + 1] = goal.keptGreyText end
	if goal.note then parts[#parts + 1] = goal.note end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end


local thousands = ns.Thousands


local function money(copper)
	return ns.MoneyText(copper)
end



local function rewardItem(it)
	local C = ns.Compat
	local q = (C and C.GetItemQuality and C.GetItemQuality(it.item)) or it.quality
	local hex = q and C and C.ItemQualityHex and C.ItemQualityHex(q) or Theme.Hex("item")
	return "|c" .. hex .. (ns.Names.Item(it.item) or it.itemName or ("#" .. it.item)) .. "|r"
end

local function itemList(list, joiner)
	local names = {}
	for i = 1, #list do names[i] = rewardItem(list[i]) end
	if #names < 2 then return names[1] end
	return table.concat(names, ", ", 1, #names - 1) .. " " .. joiner .. " " .. names[#names]
end



function UI.GoalRewards(goal)
	local r = goal.rewards
	if type(r) ~= "table" then return nil end
	local parts = {}
	if type(r.choices) == "table" and #r.choices > 0 then
		parts[#parts + 1] = format(L["Choose: %s"], itemList(r.choices, L["or"]))
	end
	if type(r.items) == "table" and #r.items > 0 then
		parts[#parts + 1] = format(L["Get: %s"], itemList(r.items, L["and"]))
	end
	if type(r.xp) == "number" and r.xp > 0 then parts[#parts + 1] = format(L["%s XP"], thousands(r.xp)) end
	if type(r.money) == "number" and r.money > 0 then parts[#parts + 1] = money(r.money) end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end






local UNLOCKS_SHOWN = 4
local function unlockLabel(e)
	local label = ns.Quoted(e.title)
	if e.part then label = format(L["%s (part %d of %d)"], label, e.part, e.of) end
	if e.giver then label = format(L["%s, from %s"], label, e.giver) end
	return label
end
function UI.UnlockLines(quest, lines)
	local U = ns.Unlocks
	local u = U and U.For(quest)
	if not u then return lines end
	for i, e in ipairs(u.next) do
		if i > UNLOCKS_SHOWN then
			lines[#lines + 1] = { left = "", right = format(L["+%d more"], #u.next - UNLOCKS_SHOWN) }
			break
		end
		lines[#lines + 1] = { left = i == 1 and L["Leads to"] or "", right = unlockLabel(e) }
	end
	local last = u.last
	if last then
		lines[#lines + 1] = { left = L["Chain ends with"], right = format(L["%s (part %d)"], ns.Quoted(last.title), last.part) }
		local rewards = last.rewards and UI.GoalRewards({ rewards = last.rewards })
		if rewards then lines[#lines + 1] = { left = L["Final reward"], right = rewards } end
	end
	return lines
end




function UI.SkipLosesText(list)
	if type(list) ~= "table" or #list == 0 then return nil end
	local titles, count = {}, {}
	for _, e in ipairs(list) do
		if not count[e.title] then titles[#titles + 1] = e.title end
		count[e.title] = (count[e.title] or 0) + 1
	end
	local names = {}
	for i = 1, math.min(#titles, UNLOCKS_SHOWN) do
		local t = titles[i]
		names[i] = count[t] > 1 and format(L["%s (%d parts)"], ns.Quoted(t), count[t]) or ns.Quoted(t)
	end
	local text = table.concat(names, ", ")
	if #titles > UNLOCKS_SHOWN then text = format(L["%s and %d more"], text, #titles - UNLOCKS_SHOWN) end
	return format(L["Skipping also skips: %s"], text)
end






function UI.AreaLine(goal)
	if not (type(goal.spots) == "number" and goal.spots > 0 and (goal.spread or goal.exact)) then return nil end
	if goal.status == "done" or goal.status == "skipped" then return nil end
	if goal.exact then
		return goal.spots > 1 and format(L["%d known places: the arrow leads to each in turn"], goal.spots) or nil
	end
	if goal.t == "kill" and type(goal.subject) == "string" and goal.subject ~= "" then
		return format(L["%s all over this area: %d spots"], goal.subject, goal.spots)
	end
	return format(L["Found all over this area: %d spots"], goal.spots)
end


local RANK = { [1] = L["elite"], [2] = L["rare elite"], [3] = L["boss"], [4] = L["rare"] }


local function sourceName(src)
	local rank = RANK[src.rank]
	return rank and (src.name .. " (" .. rank .. ")") or src.name
end






function UI.SourceLine(goal)
	local src = goal.source
	if goal.t ~= "collect" or type(src) ~= "table" or type(src.name) ~= "string" or src.inText then return nil end
	if goal.status == "done" or goal.status == "skipped" then return nil end
	if src.kind == "object" and src.name == goal.subject then return nil end
	local who = sourceName(src)
	if type(src.also) == "string" then who = format(L["%s or %s"], who, src.also) end
	return format(src.enemy and L["Kill %s"] or L["From %s"], who)
end







local ELITE_LINE = { [1] = L["Elite: group advised"], [2] = L["Rare elite: group advised"], [3] = L["Boss: group advised"] }
function UI.GroupLine(goal)
	local p = goal.party
	if type(p) ~= "table" or goal.status == "done" or goal.status == "skipped" then return nil end
	local text
	if p.kind == "elite" and p.near then
		text = L["Elites nearby"]
	elseif p.kind == "elite" then
		text = ELITE_LINE[p.rank] or ELITE_LINE[1]
	elseif (p.kind == "dungeon" or p.kind == "raid") and type(p.name) == "string" then
		text = format(p.kind == "raid" and L["Raid: %s"] or L["Dungeon: %s"], (type(p.map) == "number" and ns.Names.Instance(p.map)) or p.name)
	elseif p.kind == "group" then
		text = type(p.size) == "number" and format(L["Group of %d advised"], p.size) or L["Group advised"]
	end
	return text and ("|c" .. Theme.Hex("dungeon") .. text .. "|r") or nil
end





function UI.EscortLine(goal)
	if goal.escort ~= true or goal.status == "done" or goal.status == "skipped" then return nil end
	return "|c" .. Theme.Hex("dungeon") .. L["Escort: if the NPC is not there, wait for it to respawn"] .. "|r"
end













local MARK_GROUP = {
	choice = L["Group, or careful: a group quest, yours to do or skip"],
	escort = L["Group, or careful: an escort that can go wrong"],
	elite = L["Group, or careful: elites at your level or above"],
	group = L["Group, or careful: a group is advised"],
}
local MARK_CAREFUL = { near = L["Careful: elites nearby"], below = L["Careful: elites, below your level"] }
function UI.StepMark(view, raw)
	if type(view) ~= "table" or view.status == "done" or view.status == "skipped" or view.status == "na" or view.skipped == true then return nil end
	for _, p in ipairs(type(raw) == "table" and raw.when or {}) do
		if p.k == "group" and not p.neg then return "group", MARK_GROUP.choice end
	end
	local level
	local careful
	for _, goal in ipairs(view.goals or {}) do
		local s = goal.status
		if s ~= "done" and s ~= "skipped" and s ~= "na" and not goal.dismissed then
			if goal.escort == true then return "group", MARK_GROUP.escort end
			local p = goal.party
			if type(p) == "table" and p.kind == "group" then return "group", MARK_GROUP.group end
			if type(p) == "table" and p.kind == "elite" then
				if p.near then
					careful = careful or MARK_CAREFUL.near
				else
					if level == nil then
						local C = ns.Compat
						local ok, info = pcall(C.GetPlayerInfo)
						level = ok and type(info) == "table" and info.level or 0
					end
					if type(p.lvl) ~= "number" or p.lvl >= level then return "group", MARK_GROUP.elite end
					careful = MARK_CAREFUL.below
				end
			end
		end
	end
	if careful then return "careful", careful end
	return nil
end



local markGlyph = {}
function UI.StepMarkGlyph(state)
	local r, g, b = Theme.Color(state == "group" and "warning" or "textMuted")
	local key = r .. "," .. g .. "," .. b
	local c = markGlyph[state]
	if not c or c.key ~= key then
		c = { key = key, text = format("|T%s:0:0:0:0:32:32:0:32:0:32:%d:%d:%d|t", Theme.Media("icon-group"),
			math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)) }
		markGlyph[state] = c
	end
	return c.text
end






function UI.FinderLine(goal)
	if goal.entrance ~= true or goal.status == "done" or goal.status == "skipped" then return nil end
	if IsInInstance and IsInInstance() then return nil end
	if (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) >= 4 then return nil end
	local key = GetBindingKey and GetBindingKey("TOGGLEGROUPFINDER")
	if key == "" then key = nil end
	local named = key and GetBindingText and GetBindingText(key)
	if type(named) == "string" and named ~= "" then key = named end
	local text = key and format(L["Need a group? Press %s for the group finder."], key) or L["Need a group? Open the group finder."]
	return "|c" .. Theme.Hex("dungeon") .. text .. "|r"
end




function UI.InstanceCapLine(goal)
	if goal.entrance ~= true or goal.status == "done" or goal.status == "skipped" then return nil end
	local M = ns.Maps
	local st = M and M.GetInstanceStatus and M.GetInstanceStatus()
	if not (st and (st.perHour or 0) > 0 and st.inHour >= st.perHour - 1) then return nil end
	local text = format(L["Instances this hour: %d/%d"], st.inHour, st.perHour)
	return "|c" .. Theme.Hex(st.inHour >= st.perHour and "warning" or "textMuted") .. text .. "|r"
end




local function titleHasLevels(title, lo, hi)
	if not lo then return false end
	hi = hi or lo
	if lo == hi then return title:find("%f[%d]" .. lo .. "%f[%D]") ~= nil end
	for _, dash in ipairs({ "%-", "\226\128\147" }) do
		if title:find("%f[%d]" .. lo .. "%s*" .. dash .. "%s*" .. hi .. "%f[%D]") then return true end
	end
	return false
end

function UI.GuideLabel(g)
	local title = g.title or g.id
	local lv = UI.GuideLevels(g)
	if lv and titleHasLevels(tostring(title), ns.Guides.Levels(g)) then lv = nil end
	return lv and (title .. " (" .. lv .. ")") or title
end







function UI.CarriedLine(goal)
	local to = goal.carriedTo
	if type(to) ~= "string" or goal.status == "skipped" then return nil end
	local G = ns.Guides
	local later = G and G.Get and G.Get(to)
	if later then return format(L["Keep this: you hand it in later in %s"], UI.GuideLabel(later)) end
	return L["Keep this: a later guide hands it in"]
end






function UI.StarterLine(goal)
	local s = goal.starter
	if type(s) ~= "table" or goal.status == "done" or goal.status == "skipped" then return nil end
	local item = type(s.item) == "string" and s.item or ""
	if s.held then return format(L["%s: in your bags, right-click it"], item) end
	local src = s.source
	if type(src) == "table" and type(src.name) == "string" then
		if src.kind == "object" and src.name == item then return format(L["%s: pick it up"], item) end
		return format(src.enemy and L["%s: kill %s"] or L["%s: from %s"], item, sourceName(src))
	end
	local note = s.note
	if type(note) == "string" and note ~= "" and note ~= item then
		if note:sub(1, #item) == item then return note end
		return item .. ": " .. note
	end
	return format(L["Starts from %s"], item)
end





function UI.ReadingGoal(view, goal)
	local a = goal.starterOf and view.goals[goal.starterOf]
	if not a then return goal end
	return setmetatable({
		t = a.t, text = a.text, verb = a.verb, subject = a.subject, subjectKind = a.subjectKind,
		quest = a.quest, note = a.note or false, optional = a.optional, progress = false, source = false, party = a.party,
		escort = a.escort or false,
		keptGreyText = a.keptGreyText,
	}, { __index = goal })
end






function UI.MaterialsLine(goal)
	local m = goal.materials
	if type(m) ~= "table" then return nil end
	local parts = {}
	if m.bank > 0 then parts[#parts + 1] = format(L["%s in your bank"], thousands(m.bank)) end
	if m.mail > 0 then parts[#parts + 1] = format(L["%s in your mail"], thousands(m.mail)) end
	for i = 1, math.min(2, #m.alts) do
		parts[#parts + 1] = format(L["%s has %s"], m.alts[i].name, thousands(m.alts[i].count))
	end
	if goal.t == "auction" and m.toGet > 0 then
		parts[#parts + 1] = format(L["%s to buy"], thousands(m.toGet))
		if m.price then
			local price = Theme.Approx() .. " " .. money(m.price)
			if m.listed then price = price .. " " .. format(L["(only %s listed)"], thousands(m.listed)) end
			if m.age and m.age > 3 * 86400 then price = price .. " " .. L["(old price)"] end
			parts[#parts + 1] = price
		end
	end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end


















function UI.GoalSubline(goal, shownMap, noParty, noMissing, noEscort, noFinder)
	if goal.unavailable then return UI.GoalDetail(goal) end
	local parts = {}


	if goal.noticeText then parts[#parts + 1] = goal.noticeText end



	local T = ns.Timed
	local timed = T and (T.LimitText(goal) or T.Hint(goal))
	if timed then parts[#parts + 1] = timed end
	local party = not noParty and UI.GroupLine(goal)
	if party then parts[#parts + 1] = party end
	local escort = not noEscort and UI.EscortLine(goal)
	if escort then parts[#parts + 1] = escort end
	local finder = not noFinder and UI.FinderLine(goal)
	if finder then parts[#parts + 1] = finder end

	local cap = UI.InstanceCapLine(goal)
	local starter = UI.StarterLine(goal)
	if starter then parts[#parts + 1] = starter end

	if goal.directText then parts[#parts + 1] = goal.directText end


	if goal.hearthText then parts[#parts + 1] = goal.hearthText end

	if goal.purposeText then parts[#parts + 1] = goal.purposeText end

	if goal.xpLeft then parts[#parts + 1] = format(L["%s XP to go"], thousands(goal.xpLeft)) end


	if goal.xpLeft and (goal.readyXp or 0) > 0 then
		parts[#parts + 1] = format(L["your finished quests give %s: hand them in first"], thousands(goal.readyXp))
	elseif goal.handInFirst then
		parts[#parts + 1] = L["Hand in first: your finished quests cover it"]
	end

	local mats = UI.MaterialsLine(goal)
	if mats then parts[#parts + 1] = mats end

	if goal.keptGreyText and goal.status ~= "skipped" then parts[#parts + 1] = goal.keptGreyText end
	local source = UI.SourceLine(goal)
	if source then parts[#parts + 1] = source end
	local area = UI.AreaLine(goal)
	if area then parts[#parts + 1] = area end
	local farm = farmSpot(goal)
	if farm then parts[#parts + 1] = farm end
	local chosen = farm or (type(goal.alternatives) == "number" and goal.alternatives > 0)
	if chosen and goal.map and goal.map ~= shownMap then
		local zone = UI.MapName(goal.map)
		if zone then parts[#parts + 1] = zone end
	end
	local farmLine = UI.FarmLine(goal)
	if farmLine then parts[#parts + 1] = farmLine end

	local note = goal.note
	if note and source and (note == goal.source.name or note == goal.subject) then note = nil end
	if note then parts[#parts + 1] = note end
	local AU = UI.AuctionBuys
	if AU and AU.CanBuyGoal(goal) then parts[#parts + 1] = L["Optional: buy at the auction house (/nolvusquests ah)"] end

	local together = ns.Party and ns.Party.Line(goal, noMissing)
	if together then parts[#parts + 1] = together end
	local rewards = goal.t == "turnin" and goal.status ~= "done" and goal.status ~= "skipped" and UI.GoalRewards(goal) or nil
	local line
	if #parts > 0 then
		line = table.concat(parts, "  \194\183  ")
		if rewards then line = line .. "  \194\183  " .. rewards end
	else
		line = rewards
	end

	local carried = UI.CarriedLine(goal)
	if carried then line = line and (line .. "\n" .. carried) or carried end
	if cap then line = line and (line .. "\n" .. cap) or cap end
	return line
end
















function UI.GoalLine(goal, questHex, dungeon, noCount)
	local plain = goal.status == "done" or goal.status == "skipped"
	local text = objectiveText(goal, goal.status ~= "skipped")
	if not text then
		text = plain and UI.MarkQuestName(goal, UI.PlainGoalText(goal), dungeon) or UI.GoalText(goal, questHex, dungeon)
		local count = not noCount and UI.GoalProgress(goal)
		if count and goal.status ~= "skipped" then
			local p = goal.progress
			local full = goal.status == "done" or (p.cur or 0) >= p.max
			text = text .. "  |c" .. Theme.Hex(full and "success" or "text") .. count .. "|r"
		end
	end

	local timer = not plain and ns.Timed and ns.Timed.Badge(goal)
	if timer then text = text .. "  " .. timer end
	if goal.dismissed then
		text = text .. "  |c" .. Theme.Hex("textMuted") .. L["skipped"] .. "|r"
	elseif goal.optional and not goal.lure and not plain and goal.t ~= "note" then
		text = text .. "  |c" .. Theme.Hex("warning") .. L["optional"] .. "|r"
	end
	return text
end










function UI.SetCounted(fs, text)
	fs.psCounted, fs.psFitted = text, text
	fs:SetText(text)
end

function UI.FitCounts(fs)
	local text = fs.psCounted
	if type(text) ~= "string" or fs:GetText() ~= fs.psFitted then return end
	if not text:find("%d/%d") then return end
	fs:SetText(text)
	local lh = fs:GetLineHeight()
	local out = text
	if lh and lh > 0 and fs:GetStringHeight() > lh * 1.5 then
		local from = 1
		while true do
			local s, e = out:find("%d+/%d+", from)
			if not s then break end
			fs:SetText(out:sub(1, s))
			local before = fs:GetStringHeight()
			fs:SetText(out:sub(1, e))
			if fs:GetStringHeight() > before + 0.5 then
				local b = s
				if b > 10 and out:sub(b - 10, b - 1):find("^|c%x%x%x%x%x%x%x%x$") then b = b - 10 end
				local a = b
				while a > 1 and out:sub(a - 1, a - 1) == " " do a = a - 1 end
				if a > 1 and a < b and out:sub(a - 1, a - 1) ~= "\n" then
					out = out:sub(1, a - 1) .. "\n" .. out:sub(b)
					e = e - (b - a) + 1
				end
			end
			from = e + 1
		end
		fs:SetText(out)
	end
	fs.psFitted = out
end






function UI.StepNo(i, E)
	E = E or ns.Engine
	if E and E.StepNumber and type(i) == "number" then return (E.StepNumber(i)) end
	return i
end
function UI.StepHidden(i, E)
	E = E or ns.Engine
	if not (E and E.StepNumber and type(i) == "number") then return false end
	local _, hidden = E.StepNumber(i)
	return hidden == true
end
function UI.StepTotal(E)
	E = E or ns.Engine
	if E and E.StepTotal then return E.StepTotal() end
	return E and E.GetStepCount and E.GetStepCount() or 0
end





function UI.LeftOutGuide(q)
	local Lk = ns.Lookup
	if not (Lk and Lk.Guide and type(q) == "number") then return end
	if not Lk.Guide("quest", q) and Lk.Show then Lk.Show(nil, "quest", q) end
end




function UI.StepGroups(view)
	if #view.groups > 0 then return view.groups, view.focus end
	return { { kind = "here", goals = {} } }, 1
end







local function objectName(view, group)
	local name, titled, quests = group.name, nil, {}
	for _, gi in ipairs(group.goals or {}) do
		local g = view.goals[gi]
		if g and g.status ~= "na" and g.quest then
			quests[g.quest] = true
			if g.subjectKind == "quest" and g.subject == name then titled = g.quest end
		end
	end
	quests[titled or false] = nil
	if not titled or next(quests) == nil then return name end
	local words = {}
	for w in name:lower():gmatch("%w+") do
		if #w >= 4 then words[w] = true end
	end
	for _, gi in ipairs(group.goals) do
		local g = view.goals[gi]
		if g and g.status ~= "na" and type(g.note) == "string" then
			for w in g.note:lower():gmatch("%w+") do
				if words[w] then return g.note end
			end
		end
	end
	return L["The object here"]
end



function UI.GroupName(view, group)
	if group.kind ~= "here" and type(group.name) == "string" and group.name ~= "" then
		return group.kind == "object" and objectName(view, group) or group.name
	end
	if view.title and view.title ~= "" then return view.title end
	for _, gi in ipairs(group.goals or {}) do
		local g = view.goals[gi]
		if g and g.status ~= "na" then return UI.PlainGoalText(g) end
	end
	return ""
end

local function barKind(goal)
	local p = goal.progress
	if type(p) ~= "table" or type(p.max) ~= "number" or p.max <= 0 then return nil end
	if p.kind == "skill" or p.kind == "rep" or p.kind == "wait" then return p.kind end
	if goal.subjectKind == "achievement" then return "count" end
	return nil
end



function UI.GoalProgress(goal)
	local p = goal.progress
	if type(p) == "table" and type(p.max) == "number" and p.max > 1 then
		local kind = barKind(goal)
		if kind == "skill" or kind == "rep" or kind == "wait" then return nil end
		return format("%d/%d", p.cur or 0, p.max)
	end
	return nil
end





function UI.GoalBar(goal)
	local kind = barKind(goal)
	if not kind then return nil end
	local p = goal.progress
	local frac = (p.cur or 0) / p.max
	if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
	if kind == "count" then return frac, nil end

	if kind == "wait" then
		local left = math.max(0, p.cur or 0)
		return frac, format(L["%d:%02d left"], math.floor(left / 60), left % 60)
	end
	local name = p.label
	if name and kind == "skill" and goal.text and goal.text:find(name, 1, true) then name = nil end
	local numbers = format("%d/%d", p.cur or 0, p.max)
	return frac, name and (name .. "  " .. numbers) or numbers
end


function UI.StepSummary(view)
	if view.title and view.title ~= "" then return view.title end
	for i = 1, #view.goals do
		local g = view.goals[i]
		if g.status ~= "na" then return g.text or "" end
	end
	return ""
end

function UI.FirstVerb(view)
	for i = 1, #view.goals do
		local g = view.goals[i]
		if g.status ~= "na" and g.t ~= "goto" then return g.t end
	end
	local g = view.goals[1]
	return g and g.t or "note"
end














local function windowOutOfSight()
	local GF = UI.GuideFrame
	return GF ~= nil and ns.OutOfSight(GF.frame)
end
local function resumeForWindow()
	if not ns.PauseHides("window") then return false end
	ns.SetHidden(false)
	ns.SetPaused(false, "window")
	ns.Set("ui.shown", true)
	return true
end
ns.On("TOGGLE_FRAME", function()
	if resumeForWindow() then return end
	if ns.Hidden() then
		ns.SetHidden(false)
		if not ns.Get("ui.shown") then ns.Set("ui.shown", true) end
	else
		local GF = UI.GuideFrame
		if GF and GF.ToggleInside and GF.ToggleInside() then return end
		if not (ns.Get("ui.shown") and windowOutOfSight()) then
			ns.Set("ui.shown", not ns.Get("ui.shown"))
			if not ns.Get("ui.shown") then return end
		end
	end
	if windowOutOfSight() then ns.SayOutOfSight() end
end)
ns.On("SHOW_FRAME", function()
	if resumeForWindow() then return end
	ns.SetHidden(false)
	ns.Set("ui.shown", true)
	if windowOutOfSight() then ns.SayOutOfSight() end
end)
ns.On("SHOW_PICKER", function() if UI.ShowPicker then UI.ShowPicker() end end)
ns.On("SHOW_OPTIONS", function(section, ask) if UI.ShowOptions then UI.ShowOptions(section, ask) end end)

ns.On("TOGGLE_PICKER", function()
	local P = UI.Picker
	if P and P.frame and P.frame:IsShown() then P.frame:Hide() elseif UI.ShowPicker then UI.ShowPicker() end
end)
ns.On("TOGGLE_OPTIONS", function()
	local O = UI.Options
	if O and O.frame and O.frame:IsShown() then O.frame:Hide() elseif UI.ShowOptions then UI.ShowOptions() end
end)
