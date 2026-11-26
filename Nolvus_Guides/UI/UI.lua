local ADDON, ns = ...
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
	theme = "nolvo", -- the tracker's theme: "nolvo" (default) or "savanna" (Theme/Savanna.lua)
	scale = 1,
	opacity = 1,
	bgOpacity = 1, -- solid by default (Transparent stays an opt-in style)
	width = 340,
	height = 0,
	maxHeight = 0.45, -- (a tad shorter by default)
	wholeStep = false,
	upcoming = 0,
	upcomingOpen = false,
	showNotes = true,
	notesOpen = false,
	combat = "show",
	instance = "hide",
	reduceMotion = false,
	classCardSound = true,
	skin = "forever",
	font = "skin",
	textSize = 1,
	scheme = "dusk",
	accent = false,
	bgColor = false,
	brightness = 0,
	matchAccent = true,
	classAccent = false,
	matchFont = false,
	menuScale = 1,
	border = true,
	borderColor = false,
	borderAccent = false,
	borderSize = 1,
	band = true,
	shadow = true,
	pickerFaction = "auto",
	pickerW = 0,
	pickerH = 0,
	whatsNewLogin = true,
	whatsNewSeen = "",
	eventsView = "calendar",
})

UI.MIN_WIDTH, UI.MAX_WIDTH = 260, 560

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

---------------------------------------------------------------------------
-- Goal text
---------------------------------------------------------------------------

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

function UI.GoalText(goal, questHex)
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
	if goal.status == "done" then return text end
	local kind = KIND_COLOR[goal.subjectKind]
	if not kind or type(subject) ~= "string" or subject == "" then return text end
	local a, b = text:find(subject, 1, true)
	if not a then return text end
	local hex = (kind == "quest" and questHex) or Theme.Hex(kind)
	return text:sub(1, a - 1) .. "|c" .. hex .. subject .. "|r" .. text:sub(b + 1)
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
	if goal.optional then d = d and (d .. " \194\183 " .. L["optional"]) or L["Optional"] end
	if d then parts[#parts + 1] = d end
	local chosen = farm or (type(goal.alternatives) == "number" and goal.alternatives > 0)
	if chosen and goal.map then
		local zone = UI.MapName(goal.map)
		if zone and not (d and d:find(zone, 1, true)) then parts[#parts + 1] = zone end
	end
	if goal.keptGreyText then parts[#parts + 1] = goal.keptGreyText end
	if goal.note then parts[#parts + 1] = goal.note end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end

local function thousands(n)
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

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
	local label = e.title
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
		lines[#lines + 1] = { left = L["Chain ends with"], right = format(L["%s (part %d)"], last.title, last.part) }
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
		names[i] = count[t] > 1 and format(L["%s (%d parts)"], t, count[t]) or t
	end
	local text = table.concat(names, ", ")
	if #titles > UNLOCKS_SHOWN then text = format(L["%s and %d more"], text, #titles - UNLOCKS_SHOWN) end
	return format(L["Skipping also skips: %s"], text)
end

function UI.AreaLine(goal)
	if not (goal.spread and type(goal.spots) == "number" and goal.spots > 0) then return nil end
	if goal.status == "done" or goal.status == "skipped" then return nil end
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
	if p.kind == "elite" then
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

function UI.GoalSubline(goal, shownMap, noParty, noMissing, noEscort)
	if goal.unavailable then return UI.GoalDetail(goal) end
	local parts = {}
	if goal.noticeText then parts[#parts + 1] = goal.noticeText end
	local party = not noParty and UI.GroupLine(goal)
	if party then parts[#parts + 1] = party end
	local escort = not noEscort and UI.EscortLine(goal)
	if escort then parts[#parts + 1] = escort end
	local starter = UI.StarterLine(goal)
	if starter then parts[#parts + 1] = starter end
	if goal.hearthText then parts[#parts + 1] = goal.hearthText end
	if goal.xpLeft then parts[#parts + 1] = format(L["%s XP to go"], thousands(goal.xpLeft)) end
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
	local note = goal.note
	if note and source and (note == goal.source.name or note == goal.subject) then note = nil end
	if note then parts[#parts + 1] = note end
	local together = ns.Party and ns.Party.Line(goal, noMissing)
	if together then parts[#parts + 1] = together end
	local rewards = goal.t == "turnin" and goal.status ~= "done" and goal.status ~= "skipped" and UI.GoalRewards(goal) or nil
	if #parts == 0 then return rewards end
	local line = table.concat(parts, "  \194\183  ")
	return rewards and (line .. "  \194\183  " .. rewards) or line
end

function UI.GoalLine(goal, questHex)
	local plain = goal.status == "done" or goal.status == "skipped"
	local text = objectiveText(goal, goal.status ~= "skipped")
	if not text then
		text = plain and UI.PlainGoalText(goal) or UI.GoalText(goal, questHex)
		local count = UI.GoalProgress(goal)
		if count and goal.status ~= "skipped" then
			local p = goal.progress
			local full = goal.status == "done" or (p.cur or 0) >= p.max
			text = text .. "  |c" .. Theme.Hex(full and "success" or "text") .. count .. "|r"
		end
	end
	if goal.dismissed then
		text = text .. "  |c" .. Theme.Hex("textMuted") .. L["skipped"] .. "|r"
	elseif goal.optional and not plain and goal.t ~= "note" then
		text = text .. "  |c" .. Theme.Hex("warning") .. L["optional"] .. "|r"
	end
	return text
end

function UI.StepNo(i)
	local E = ns.Engine
	if E and E.StepNumber and type(i) == "number" then return (E.StepNumber(i)) end
	return i
end
function UI.StepHidden(i)
	local E = ns.Engine
	if not (E and E.StepNumber and type(i) == "number") then return false end
	local _, hidden = E.StepNumber(i)
	return hidden == true
end
function UI.StepTotal()
	local E = ns.Engine
	if E and E.StepTotal then return E.StepTotal() end
	return E and E.GetStepCount and E.GetStepCount() or 0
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

---------------------------------------------------------------------------
-- Routing
---------------------------------------------------------------------------

ns.On("TOGGLE_FRAME", function()
	local GF = UI.GuideFrame
	if GF and GF.ToggleInside and GF.ToggleInside() then return end
	ns.Set("ui.shown", not ns.Get("ui.shown"))
end)
ns.On("SHOW_FRAME", function() ns.Set("ui.shown", true) end)
ns.On("HIDE_FRAME", function() ns.Set("ui.shown", false) end)
ns.On("SHOW_PICKER", function() if UI.ShowPicker then UI.ShowPicker() end end)
ns.On("SHOW_OPTIONS", function(section) if UI.ShowOptions then UI.ShowOptions(section) end end)
ns.On("TOGGLE_PICKER", function()
	local P = UI.Picker
	if P and P.frame and P.frame:IsShown() then P.frame:Hide() elseif UI.ShowPicker then UI.ShowPicker() end
end)
ns.On("TOGGLE_OPTIONS", function()
	local O = UI.Options
	if O and O.frame and O.frame:IsShown() then O.frame:Hide() elseif UI.ShowOptions then UI.ShowOptions() end
end)
