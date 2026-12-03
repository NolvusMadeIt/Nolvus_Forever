































































local ns = NolvusQuests
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min = math.floor, math.max, math.min
local ZoneArt = UI.ZoneArt

local SH = W.SHELL
local WIN_W = 1120 + SH.rail
local DETAIL_W = 372
local MID_W = WIN_W - SH.rail - SH.sidebar - 2 - DETAIL_W

local SIDE_W = SH.sidebar



local WIN_H = 640




local function readSizes()
	local scale = W.ScaleSetting("ui.pickerScale")
	local maxW = floor(UIParent:GetWidth() / scale - 32)
	local maxH = floor(UIParent:GetHeight() / scale - 32)
	WIN_W = min(maxW, max(W.SHELL_MIN_W, Theme.Metric("pickerW", 1120) + SH.rail))
	WIN_H = min(maxH, max(W.SHELL_MIN_H, Theme.Metric("pickerH", SH.height)))
	DETAIL_W = Theme.Metric("pickerDetail", 372)
	SIDE_W = Theme.Metric("pickerSidebar", SH.sidebar)
	MID_W = WIN_W - SH.rail - SIDE_W - 2 - DETAIL_W
end
local ROW_X = 12
local TEXT_X = SH.pad - ROW_X
local ROW_H, FOLDER_H = 28, 32




local HOME_TOP, LABEL_H, LABEL_GAP, SECTION_GAP, HOME_ROW_H = 16, 16, 8, 24, 36
local HERO_H, HERO_PAD = 114, 16
local OTHER_TABS = 3
local ART_H = SH.top
local DPAD = SH.side
local FACT_W, FACT_GAP = 84, 10
local SM = 4
local RECENT_MAX = 10
local SUGGEST_MAX = 5
local DOT = "  \194\183  "


local ARROW, ELLIPSIS = " \226\128\186 ", "\226\128\166"

local P = {}
UI.Picker = P
P.RECENT_MAX = RECENT_MAX

local win, details
local factCache = {}
local folderPool, rowPool = {}, {}
local query = ""
local questContext
local category = "All"
local view = "home"
local newTabMode = false
local visibleIds = {}
local allCards = false


local homeSel, homeTop, onHome = nil, nil, false

local VIEWS = { "home", "browse", "current", "recent" }
local VIEW_LABEL = { home = L["Home"], browse = L["Browse"], current = L["Current"], recent = L["Recent"] }


local CATEGORIES = { "Leveling", "Class", "Professions", "Reputation", "Exploration", "Legacy", "Collectibles", "Miscellaneous" }
P.CATEGORIES = CATEGORIES
local CATEGORY_RANK = {}
for i, c in ipairs(CATEGORIES) do CATEGORY_RANK[c] = i end
local CATEGORY_ICON = UI.CATEGORY_ICON

local categoryOf = UI.Category




local PACK = "pack:"
P.IMPORT = "import:"




local function packOf(g)
	local id = g and g.pack
	if id == nil or id == "guides" then return nil end
	local G = ns.Guides
	if G and G.OWN_EXTRA and G.OWN_EXTRA[id] then return nil end
	local r = G and G.Pack and G.Pack(id)
	if r and not r.internal then return r end
	return nil
end
P.PackOf = packOf


local function isExperimental(g)
	local G = ns.Guides
	return G and G.IsExperimental and G.IsExperimental(g) or false
end





local function showsGroup(g)
	return g.group == true and g.category ~= nil and g.category ~= "Leveling"
end



local function inForeverZone(g)
	local G = ns.Guides
	return G and G.InForeverZone and G.InForeverZone(g) or false
end


local function bucketOf(g)
	local r = packOf(g)
	return r and (PACK .. r.id) or categoryOf(g)
end


local function packOfKey(key)
	if type(key) ~= "string" or key:sub(1, #PACK) ~= PACK then return nil end
	local G = ns.Guides
	return G and G.Pack and G.Pack(key:sub(#PACK + 1)) or nil
end



local function bucketLabel(key)
	if key == "Favorites" then return L["Favourites"] end
	local r = packOfKey(key)
	return r and (r.title or r.id) or L[key]
end

local function categoryLess(a, b)
	local ra, rb = CATEGORY_RANK[a] or 100, CATEGORY_RANK[b] or 100
	if ra ~= rb then return ra < rb end
	return a < b
end





local renderPlayer
local function playerInfo()
	if renderPlayer ~= nil then return renderPlayer or nil end
	local C = ns.Compat
	if not (C and C.GetPlayerInfo) then return nil end
	local ok, info = pcall(C.GetPlayerInfo)
	return ok and type(info) == "table" and info or nil
end



local function ownSide(g, player)
	local G = ns.Guides
	return not (g and G and G.OtherFaction and G.OtherFaction(g, player or playerInfo()))
end





local function uiState()
	local s = ns.CharState()
	local u = s.ui
	if type(u) ~= "table" then
		u = {}
		s.ui = u
	end
	if type(u.recentGuides) ~= "table" then u.recentGuides = {} end
	if type(u.favoriteGuides) ~= "table" then u.favoriteGuides = {} end
	return u
end

function P.Recent() return uiState().recentGuides end

local function remember(id)
	if type(id) ~= "string" then return end
	local list = uiState().recentGuides
	for i = #list, 1, -1 do
		if list[i] == id then table.remove(list, i) end
	end
	table.insert(list, 1, id)
	for i = #list, RECENT_MAX + 1, -1 do list[i] = nil end
end

function P.IsFavorite(id) return id ~= nil and uiState().favoriteGuides[id] == true end

function P.ToggleFavorite(id)
	if not id then return end
	local favs = uiState().favoriteGuides
	favs[id] = (not favs[id]) and true or nil
	P.Render()
end





local function haystack(g)
	local c = categoryOf(g)
	local parts = { g.title or "", g.zoneName or "", c, L[c], g.id or "", g.folder or "", isExperimental(g) and L["Experimental"] or "" }
	if type(g.keywords) == "table" then
		for _, k in ipairs(g.keywords) do parts[#parts + 1] = k end
	end
	if type(g.races) == "table" then
		for _, r in ipairs(g.races) do parts[#parts + 1] = r; parts[#parts + 1] = UI.RaceName(r) end
	end
	if type(g.classes) == "table" then
		for _, cl in ipairs(g.classes) do parts[#parts + 1] = cl; parts[#parts + 1] = UI.ClassName(cl) end
	end
	return table.concat(parts, " "):lower()
end




local function questSteps(g)
	local cached = questContext.steps[g.id]
	if cached then return cached end
	local G, C = ns.Guides, ns.Compat
	local full = G.Get(g.id)
	local player = C.GetPlayerInfo()
	local found = {}
	questContext.steps[g.id] = found
	if not full or (G.GuideMatches and not G.GuideMatches(g, player) and not (G.OtherStart and G.OtherStart(g, player))) then return found end
	local function applies(only) return not G.Matches or G.Matches(only, player) end
	local steps, fresh = G.Peek(g.id)
	for i, step in ipairs(steps or {}) do
		if applies(step.only) then
			for _, goal in ipairs(step.goals or {}) do
				if goal.quest == questContext.id and applies(goal.only) then
					found[#found + 1] = { index = i, step = { title = step.title, note = step.note } }
					break
				end
			end
		end
	end
	G.Unpeek(g.id, fresh)
	return found
end

local function matches(g, q)
	if questContext and q == questContext.query:lower() then return #questSteps(g) > 0 end
	if q == "" then return true end
	local hay = haystack(g)
	for word in q:gmatch("%S+") do
		if not hay:find(word, 1, true) then return false end
	end
	return true
end



local function band(g)
	for lo, hi in (g.id or ""):gmatch("/(%d+)%-(%d+)/") do return tonumber(lo), tonumber(hi) end
	local lv = ns.Guides.Levels(g) or 1
	if lv < 30 then return 1, 30 end
	local lo = floor(lv / 10) * 10
	return lo, lo + 10
end
P.Band = band

local FACTION_ORDER = { Alliance = 1, Horde = 2 }




function P.OptionalClass(g)
	local list = ns.ClassQuestList
	return categoryOf(g) == "Class" and list ~= nil and list.OptionalGuide ~= nil and list.OptionalGuide(g.id)
end




function P.OptionalReward(g)
	local first = P.OptionalClass(g) and type(g.reward) == "table" and g.reward[1]
	if type(first) ~= "table" then return nil end
	if first.text then return first.text end
	local CC = UI.ClassCard
	if not (CC and CC.RewardName) then return first.itemName or first.spellName end
	if first.spell then return (CC.RewardName({ spell = first.spell, spellName = first.spellName, show = "spell" })) end
	local items, names = {}, {}
	for _, e in ipairs(g.reward) do
		if type(e) ~= "table" or not e.item or (#items > 0 and not (first.choice and e.choice and e.group == first.group)) then break end
		items[#items + 1], names[#names + 1] = e.item, e.itemName or ("#" .. e.item)
	end
	return (CC.RewardName({ items = items, itemNames = names, choice = first.choice }))
end





function P.RewardParts(reward)
	local get, choose, rows, at, grouped = {}, {}, {}, {}, 0
	for _, e in ipairs(reward) do
		if type(e) == "table" then
			if e.choice then
				choose[#choose + 1] = e
				if e.group then
					if not at[e.group] then
						rows[#rows + 1] = {}
						at[e.group] = #rows
					end
					local row = rows[at[e.group]]
					row[#row + 1] = e
					grouped = grouped + 1
				end
			else
				get[#get + 1] = e
			end
		end
	end
	return get, choose, (#rows > 1 and grouped == #choose) and rows or nil
end




function P.ChoiceName(list, names)
	local CC = UI.ClassCard
	if not (CC and CC.RewardName) then return table.concat(names, ", ") end
	local items = {}
	for j, e in ipairs(list) do items[j] = e.item end
	return (CC.RewardName({ items = items, itemNames = names, choice = true }))
end











local function folderOf(g, mine, side)
	local c = categoryOf(g)
	local pr, pl = UI.ProfessionGroup(g)
	if pr then
		return L[pl], string.format("%02d", CATEGORY_RANK[c] or 99) .. c .. "/" .. pr, c .. "/" .. pl
	end
	if type(g.folder) == "string" and g.folder ~= "" then
		local key, id = string.format("%02d", CATEGORY_RANK[c] or 99) .. c .. "/" .. g.folder, c .. "/" .. g.folder
		if P.OptionalClass(g) then
			return string.format(L["%s: optional class quests"], g.folder), key .. "/optional", id .. "/optional"
		end
		return g.folder, key, id
	end
	if c == "Leveling" then
		local lo, hi = band(g)
		local f = g.faction or side
		local rank = f == nil and 3 or (f == mine and 0 or (FACTION_ORDER[f] or 4))
		local label = (f and ns.FactionName(f) or L["Leveling"]) .. " " .. UI.LevelRange(lo, hi)
		return label, string.format("%02d%d%03d", CATEGORY_RANK.Leveling, rank, lo), "Leveling/" .. (f or "") .. "/" .. lo
	end
	return L[c], string.format("%02d", CATEGORY_RANK[c] or 99) .. c, c
end








local function racesOf(g)
	if type(g.races) ~= "table" or #g.races == 0 then return nil end
	local names = {}
	for i, r in ipairs(g.races) do names[i] = UI.RaceName(r) end
	local text = names[1]
	for i = 2, #names do text = string.format(L["%s, %s"], text, names[i]) end
	return text
end


local function baseTitle(g)
	local t = g.title or g.id or ""
	if type(g.faction) ~= "string" then return t end
	for _, f in ipairs({ g.faction, ns.FactionName(g.faction) or g.faction }) do
		local suffix = " (" .. f .. ")"
		if #t > #suffix and t:sub(-#suffix) == suffix then return t:sub(1, -#suffix - 1) end
	end
	return t
end

function P.Titles(list)
	local same, base, sides = {}, {}, {}
	for _, g in ipairs(list) do
		base[g] = baseTitle(g)
		local b = sides[base[g]] or {}
		sides[base[g]] = b
		b[g.faction or ""] = true
		local lo, hi = ns.Guides.Levels(g)
		local k = base[g] .. "\0" .. (lo or "") .. "-" .. (hi or "")
		local s = same[k]
		if not s then
			s = {}
			same[k] = s
		end
		s[#s + 1] = g
	end

	for _, g in ipairs(list) do
		local n = 0
		for _ in pairs(sides[base[g]]) do n = n + 1 end
		if n > 1 and base[g] ~= (g.title or g.id or "") then base[g] = g.title or g.id end
	end
	local out = {}
	for _, s in pairs(same) do
		local races, factions = {}, {}
		for _, g in ipairs(s) do
			races[racesOf(g) or ""] = true
			factions[g.faction or ""] = true
		end
		local function count(t)
			local n = 0
			for _ in pairs(t) do n = n + 1 end
			return n
		end
		local byRace, byFaction = count(races) == #s, count(factions) == #s
		for _, g in ipairs(s) do
			local q = #s > 1 and ((byRace and racesOf(g)) or (byFaction and g.faction and ns.FactionName(g.faction))) or nil
			if q and base[g] == (g.title or g.id) and base[g] ~= baseTitle(g) then q = nil end
			out[g] = q and string.format(L["%s (%s)"], base[g], q) or base[g]
		end
	end
	return out
end


function P.IsCollapsed(id)
	local t = ns.Get("ui.pickerCollapsed")
	return id ~= nil and type(t) == "table" and t[id] == true
end

function P.SetCollapsed(id, collapsed)
	if id == nil or P.IsCollapsed(id) == (collapsed and true or false) then return end
	local t, copy = ns.Get("ui.pickerCollapsed"), {}
	if type(t) == "table" then for k, v in pairs(t) do copy[k] = v end end
	copy[id] = collapsed and true or nil
	ns.Set("ui.pickerCollapsed", next(copy) and copy or nil)
end

function P.ToggleFolder(id) P.SetCollapsed(id, not P.IsCollapsed(id)) end

local function rankOfFaction(f, mine)
	if f == nil then return 3 end
	if f == mine then return 0 end
	return FACTION_ORDER[f] or 4
end



local function handsTo(a, b)
	if a.next == b.id then return true end
	for _, id in ipairs(type(a.nextChoices) == "table" and a.nextChoices or {}) do
		if id == b.id then return true end
	end
	return false
end










function P.Entries(q, cat)
	local G = ns.Guides
	local list = G and G.List and G.List() or {}
	q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	cat = cat or "All"
	local mine = UI.PlayerFaction()
	local player = playerInfo()
	local favs = uiState().favoriteGuides
	local counts, picked, other = { Favorites = 0 }, {}, {}
	for _, g in ipairs(list) do
		local hit = matches(g, q)
		local side = ownSide(g, player)
		if hit and side and favs[g.id] then
			counts.Favorites = counts.Favorites + 1
			if cat == "Favorites" then picked[#picked + 1] = g end
		end
		local fits = side
		if fits and player and G.GuideMatches and not G.GuideMatches(g, player) then
			if G.OtherStart and G.OtherStart(g, player) then other[g] = true else fits = false end
		end
		if fits and hit then
			local c = bucketOf(g)
			counts[c] = (counts[c] or 0) + 1
			if cat == "All" or c == cat then picked[#picked + 1] = g end
		end
	end


	local key, label, fid, fac = {}, {}, {}, {}
	for _, g in ipairs(picked) do

		local ours = categoryOf(g) == "Leveling" and packOf(g) == nil
		fac[g] = g.faction or ((ours or isExperimental(g)) and mine or nil)
		if other[g] then
			label[g], key[g], fid[g] = L["Other starting zones"], string.format("%02d!", CATEGORY_RANK.Leveling), "Leveling/other-starts"
		else
			label[g], key[g], fid[g] = folderOf(g, mine, fac[g])
		end
	end







	local level, groups, rank = {}, {}, {}
	for _, g in ipairs(picked) do

		level[g] = UI.ProfessionGroup(g) and 0 or G.Levels(g, mine) or 0
		local k = key[g] .. "\0" .. rankOfFaction(fac[g], mine) .. "\0" .. level[g]
		groups[k] = groups[k] or {}
		table.insert(groups[k], g)
	end
	local function byName(a, b)
		if categoryOf(a) == "Leveling" then return (a.id or "") < (b.id or "") end
		if (a.title or "") ~= (b.title or "") then return (a.title or "") < (b.title or "") end
		return (a.id or "") < (b.id or "")
	end
	for _, members in pairs(groups) do
		table.sort(members, byName)


		local into = {}
		for _, g in ipairs(members) do
			into[g] = 0
			for _, h in ipairs(members) do
				if h ~= g and handsTo(h, g) then into[g] = into[g] + 1 end
			end
		end
		for n = 1, #members do
			local pick
			for _, g in ipairs(members) do
				if not rank[g] then
					if into[g] == 0 then pick = g break end
					pick = pick or g
				end
			end
			rank[pick] = n
			for _, g in ipairs(members) do
				if g ~= pick and not rank[g] and handsTo(pick, g) then into[g] = into[g] - 1 end
			end
		end
	end
	table.sort(picked, function(a, b)
		if key[a] ~= key[b] then return key[a] < key[b] end
		local fa, fb = rankOfFaction(fac[a], mine), rankOfFaction(fac[b], mine)
		if fa ~= fb then return fa < fb end
		if level[a] ~= level[b] then return level[a] < level[b] end
		return rank[a] < rank[b]
	end)
	local titles = P.Titles(picked)
	local out, folder = {}, nil
	for _, g in ipairs(picked) do
		if label[g] ~= (folder and folder.text) then
			folder = { kind = "folder", text = label[g], count = 0, id = fid[g] }
			out[#out + 1] = folder
		end
		folder.count = folder.count + 1
		out[#out + 1] = { kind = "guide", guide = g, title = titles[g], folder = folder }
	end
	return out, #picked, counts
end



function P.FolderOf(id)
	for _, e in ipairs((P.Entries("", "All"))) do
		if e.kind == "guide" and e.guide.id == id then return e.folder.id end
	end
	return nil
end





local function tabsInfo()
	local E = ns.Engine
	if not (E and E.GetTabs) then return nil, nil end
	local ok, tabs, active = pcall(E.GetTabs, true)
	if not ok or type(tabs) ~= "table" then return nil, nil end
	return tabs, active
end

local function guideState(id)
	local E = ns.Engine
	if not (E and E.GetGuideState) then return nil end
	return E.GetGuideState(id)
end

local function headersById()
	local G = ns.Guides
	local byId = {}
	for _, g in ipairs(G and G.List and G.List() or {}) do byId[g.id] = g end
	return byId
end


local function loadHint()
	return newTabMode and L["Double-click a guide or press Enter to open it in a new tab."]
		or L["Double-click a guide or press Enter to load it."]
end

local mapName = ns.Compat.MapName


local function mentions(text, name)
	local at = 1
	while true do
		local a, b = text:find(name, at, true)
		if not a then return false end
		if not text:sub(a - 1, a - 1):find("[%w\128-\255]") and not text:sub(b + 1, b + 1):find("[%w\128-\255]") then return true end
		at = a + 1
	end
end




local function titleNames(title, zone)
	if mentions(title, zone) then return true end
	local first, rest = zone:match("^(%S+) (.+)$")
	return first ~= nil and mentions(title, first .. " &") and mentions(title, rest)
end







local QUEST_STEPS = 6


local PROFESSION_TOOLS = { [2901] = true, [5956] = true, [7005] = true, [6256] = true, [6219] = true, [6218] = true }
local function guideFacts(g)
	local f = factCache[g.id]
	if f then return f end
	f = { quests = 0, questsIn = {}, passes = {}, tools = {} }
	local toolSeen = {}
	local G, C = ns.Guides, ns.Compat
	local full, fresh = nil, false
	if G and G.Peek then full, fresh = G.Peek(g.id) end
	local player
	if C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" then player = info end
	end
	local fits = G and G.Matches
	local function applies(only)
		if type(only) ~= "table" or not fits then return true end
		return player ~= nil and fits(only, player)
	end
	local zones, questSteps = {}, {}
	for _, step in ipairs(type(full) == "table" and full or {}) do
		if applies(step.only) and type(step.goals) == "table" then
			local counted = {}
			for _, goal in ipairs(step.goals) do
				if applies(goal.only) then
					if goal.t == "accept" then f.quests = f.quests + 1 end

					local tool = goal.item or goal.makes
					if tool and PROFESSION_TOOLS[tool] and not toolSeen[tool] then
						toolSeen[tool] = true
						f.tools[#f.tools + 1] = { item = tool, itemName = goal.itemName }
					end
					local name = mapName(goal.map)
					if name then
						if not questSteps[name] then
							questSteps[name] = 0
							zones[#zones + 1] = name
						end
						if goal.quest and not counted[name] then
							counted[name] = true
							questSteps[name] = questSteps[name] + 1
						end
					end
				end
			end
		end
	end
	if G and G.Peek then G.Unpeek(g.id, fresh) end
	local title = type(g.title) == "string" and g.title or ""
	for _, name in ipairs(zones) do
		local list = (questSteps[name] >= QUEST_STEPS or titleNames(title, name)) and f.questsIn or f.passes
		list[#list + 1] = name
	end
	if #zones == 0 then f.passes[1] = UI.GuidePlace(g) end
	if player then factCache[g.id] = f end
	return f
end



local xpCache = {}
local function guideXP(id)
	local Lv = ns.Levels
	if not (Lv and Lv.ForGuide) then return nil end
	local p = Lv.Player()
	local key = (p.level or 0) .. ":" .. (p.xp or 0)
	local hit = xpCache[id]
	if hit and hit.key == key then return hit.s end
	local s = Lv.ForGuide(id, p)

	if s then xpCache[id] = { key = key, s = s } end
	return s
end



local function offered(fromId, id)
	local E = ns.Engine
	return not (E and E.RouteOffered) or E.RouteOffered(fromId, id)
end



local function nextFact(g, byId)
	local function named(id)
		local h = byId[id]
		if not h then return nil end
		local lv = UI.GuideLevels(h)
		return (h.title or id) .. (lv and (" (" .. lv .. ")") or "")
	end
	if type(g.nextChoices) == "table" then
		local ids = {}
		for _, id in ipairs(g.nextChoices) do if byId[id] and offered(g.id, id) then ids[#ids + 1] = id end end
		if #ids > 1 then
			local titles = {}
			for i, id in ipairs(ids) do titles[i] = byId[id].title or id end
			local last = table.remove(titles)
			return string.format(L["Your choice: %s or %s"], table.concat(titles, ", "), last)
		elseif #ids == 1 then
			return named(ids[1])
		end
		if g.nextWhen then return nil end
	end
	return g.next and named(g.next) or nil
end

local LEAVE_POPUP = "NOLVUSQUESTS_LEAVE_HANDINS"






local function askLeave(id)
	local E, Plan = ns.Engine, ns.RoutePlan
	local cur = E.GetGuide and E.GetGuide()
	if not (cur and cur.id ~= id and (cur.category == nil or cur.category == "Leveling") and Plan and Plan.LeftBehind) then return false end
	local left = Plan.LeftBehind(id)
	if not (left and left.n > 0) then return false end
	local target = ns.Guides.Get(id)
	local what = left.n == 1 and L["1 finished quest in your log is handed in on the route before %s"]:format(target and target.title or id)
		or L["%d finished quests in your log are handed in on the route before %s"]:format(left.n, target and target.title or id)
	if left.xp > 0 then what = string.format(L["%s (%s XP)"], what, ns.Thousands(left.xp)) end
	if ns.GamepadUI() then
		ns.Print(what .. ". " .. L["They stay in your log, and the guide lists who takes each in."])
		return false
	end
	if not (StaticPopupDialogs and StaticPopup_Show) then return false end
	StaticPopupDialogs[LEAVE_POPUP] = StaticPopupDialogs[LEAVE_POPUP] or {
		text = "%s",
		button1 = L["Load guide"],
		button2 = CANCEL,
		OnAccept = function(_, data) P.Load(data, false, true) end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
	StaticPopup_Show(LEAVE_POPUP, what .. ". " .. L["Load it anyway? They stay in your log, and the guide lists who takes each in."], nil, id)
	return true
end






local loading = false
local function openGuide(E, id, inNewTab, asked)
	if inNewTab and E.OpenTab then
		if not E.OpenTab(id) then
			ns.Print(L["Six tabs is the limit. Close one to open another."])
			return
		end
	elseif E.SetGuide then
		if not asked and askLeave(id) then return end
		E.SetGuide(id)
	end
	ns.Set("ui.shown", true)
	if win then win:Hide() end
end
local function load(id, inNewTab, asked)
	local E = ns.Engine
	if not (E and id) then return end
	loading = true
	ns.SafeCall(openGuide, E, id, inNewTab, asked)
	local owed = loading == "owed"
	loading = false
	if owed then P.Redraw() end
end
P.Load = load

function P.Selected()
	if onHome then return homeSel or homeTop end
	return uiState().pickerSelected
end


local function setSelected(id)
	if onHome then homeSel = id end
	uiState().pickerSelected = id
end

function P.Select(id)
	setSelected(id)
	P.Redraw()
end



function P.LoadSelected()
	local id = P.Selected()
	if not id then return end
	local tabs = tabsInfo()
	local open = false
	for _, t in ipairs(tabs or {}) do if t.guideId == id then open = true end end
	load(id, newTabMode and not open)
end











local function suggestions(byId, tabs, openIndex)
	local G = ns.Guides
	local player = playerInfo()
	local level = player and player.level
	local faction = player and player.faction
	local out, why, seen = {}, {}, {}
	local function add(id, after)
		if #out >= SUGGEST_MAX or not id or seen[id] or not byId[id] or not ownSide(byId[id], player) then return end

		if after and (openIndex[id] or (level and level + 1 < (G.Levels(byId[id], faction) or 1))) then return end
		seen[id] = true
		if guideState(id) == "done" then return end
		local g = byId[id]
		out[#out + 1] = g
		if after then
			why[g] = string.format(L["After %s"], after)
		elseif level and G and G.Levels then
			local lo, hi = G.Levels(g, faction)
			if (lo or 1) <= level and level <= (hi or lo or level) then why[g] = string.format(L["Fits level %d"], level) end
		end
	end
	for _, id in ipairs(G and G.Suggestions and G.Suggestions() or {}) do add(id) end
	for _, t in ipairs(tabs or {}) do
		local h = byId[t.guideId]
		if h then

			for _, c in ipairs(type(h.nextChoices) == "table" and h.nextChoices or { h.next }) do
				if offered(h.id, c) and not (G and G.ExperimentalOffer and G.ExperimentalOffer(h, c)) then add(c, baseTitle(h)) end
			end
		end
	end
	return out, why
end




local playNext




local shownSugg

local function playNextOf(sugg, why, openIndex)
	local g = sugg[1]
	if g and why[g] and not openIndex[g.id] then return { guide = g, why = why[g] } end
end


function P.PlayNext() return playNext end


local function playNextStart()
	local pn = playNext
	if not pn then return end
	local tabs = tabsInfo()
	load(pn.guide.id, newTabMode or (tabs ~= nil and #tabs > 0))
end






local function resume(i)
	local E = ns.Engine
	if not (E and i) then return end
	if E.SelectTab then E.SelectTab(i) end
	ns.Set("ui.shown", true)
	if win then win:Hide() end
end



local function closeCard(c)
	local E = ns.Engine
	if E and E.CloseTab and c.psIndex then E.CloseTab(c.psIndex) end
end



local function cardMenu(c, anchor)
	local E = ns.Engine
	local i = c.psIndex
	if not (E and E.CloseTab and i) then return end
	local tabs = tabsInfo() or {}
	W.ShowMenu(anchor or c, {
		{ text = L["Close tab"], icon = "close", onClick = function() E.CloseTab(i) end },
		{ text = L["Move left"], icon = "chevron-left", disabled = i <= 1 or not E.MoveTab, onClick = function() E.MoveTab(i, i - 1) end },
		{ text = L["Move right"], icon = "chevron-right", disabled = i >= #tabs or not E.MoveTab, onClick = function() E.MoveTab(i, i + 1) end },
	}, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 })
end





local function folderPaint(f, hover)
	local tone = hover and "textDim" or "textMuted"
	W.Color(f.Text, tone)
	W.Color(f.Chevron, tone)
end

local function folderClick(self)
	if self.psFolder then P.ToggleFolder(self.psFolder) end
end

local function folderEnter(self)
	if not self.psFolder then return end
	folderPaint(self, true)
	W.SimpleTip(self)
end

local function folderLeave(self)
	folderPaint(self, false)
	W.HideTip(self)
end

local function folderRow(i)
	local f = folderPool[i]
	if f then return f end
	f = CreateFrame("Button", nil, win.Body)
	f:SetHeight(FOLDER_H)
	W.Hover(f)
	f.Text = W.Text(f, "label", "textMuted")
	f.Chevron = W.Tex(f, "ARTWORK", "chevron-down", "textMuted")
	f.Chevron:SetSize(12, 12)
	f.Chevron:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TEXT_X, 7)
	f.Count = W.Text(f, "number", "textMuted")
	f.Count:SetJustifyH("RIGHT")

	f.Mark = W.Chip(f)
	f.Mark:SetPoint("BOTTOMLEFT", f.Text, "BOTTOMRIGHT", 8, -4)
	f.Mark:Hide()
	f.Rule = W.Divider(f, false, 0.7)
	f.Rule:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", TEXT_X, 0)
	f.Rule:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TEXT_X, 0)
	f:SetScript("OnClick", folderClick)
	f:SetScript("OnEnter", folderEnter)
	f:SetScript("OnLeave", folderLeave)
	folderPool[i] = f
	return f
end



local function paintFolder(f, text, count, id, inline, mark)
	f.psFolder = id
	if mark then W.SetChip(f.Mark, L["Suggested"], "accent") end
	f.Mark:SetShown(mark and true or false)
	local collapsed = id ~= nil and P.IsCollapsed(id)
	f.psCollapsed = collapsed
	f:SetHeight(inline and LABEL_H or FOLDER_H)
	f.Rule:SetShown(not inline)
	f.Text:SetText(text)
	f.Text:ClearAllPoints()
	f.Count:SetText(count or "")
	f.Count:ClearAllPoints()
	if inline then
		f.Text:SetPoint("LEFT", f, "LEFT", TEXT_X, 0)
		f.Count:SetPoint("LEFT", f.Text, "RIGHT", 8, 0)
	else
		f.Text:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", TEXT_X, 7)
	end
	if id then
		f.Chevron:SetTexture(Theme.Media(collapsed and "chevron-right" or "chevron-down"))
		f.Count:SetPoint("BOTTOMRIGHT", f.Chevron, "BOTTOMLEFT", -6, 0)
		f.psPadLabel = collapsed and L["Expand"] or L["Collapse"]
		f.psTip = f.psPadLabel
	elseif not inline then
		f.Count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -TEXT_X, 7)
		f.psTip, f.psPadLabel = nil, nil
	else
		f.psTip, f.psPadLabel = nil, nil
	end
	f.Chevron:SetShown(id ~= nil)
	f:EnableMouse(id ~= nil)
	f:SetEnabled(id ~= nil)
	f.psPadSkip = id == nil or nil
	folderPaint(f, false)
end

local function rowClick(self, button)
	if button == "RightButton" then
		if self.psIndex then cardMenu(self) end
		return
	end
	if self.psGuide then P.Select(self.psGuide.id) end
end

local function rowDoubleClick(self)
	if not self.psGuide then return end
	if self.psIndex then return resume(self.psIndex) end
	setSelected(self.psGuide.id)
	P.LoadSelected()
end




local function foreverEnter(self)
	self:GetParent():LockHighlight()
	local g = self:GetParent().psGuide
	local text = isExperimental(g) and L["This zone is new in Forever. Its guide is experimental and still a work in progress: thanks for trying it."]
		or L["This zone is new in Forever."]
	W.Tooltip(self, "ANCHOR_RIGHT", L["New in Forever"], { text })
end
local function foreverLeave(self)
	self:GetParent():UnlockHighlight()
	W.HideTooltip(self)
end
local function foreverClick(self) rowClick(self:GetParent()) end
local function foreverDoubleClick(self) rowDoubleClick(self:GetParent()) end


local FOREVER_W, FOREVER_H, FOREVER_BOX = 16, 8, 18

local function guideRow(i)
	local r = rowPool[i]
	if r then return r end
	r = CreateFrame("Button", nil, win.Body)
	r:SetHeight(ROW_H)
	W.Hover(r)
	r.Selected = r:CreateTexture(nil, "BACKGROUND")
	r.Selected:SetTexture(Theme.Media("white"))
	r.Selected:SetAllPoints(r)
	W.Painter(r.Selected, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Bar = r:CreateTexture(nil, "ARTWORK")
	r.Bar:SetTexture(Theme.Media("white"))
	r.Bar:SetWidth(2)
	r.Bar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
	W.Color(r.Bar, "accent")

	r.Check = W.Tex(r, "ARTWORK", "check", "success")
	r.Check:SetSize(12, 12)
	r.Check:SetPoint("CENTER", r, "LEFT", TEXT_X / 2, 0)


	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(14, 14)
	r.Icon:SetPoint("LEFT", r, "LEFT", TEXT_X, 0)
	r.Icon:Hide()
	r.Rule = W.Divider(r, false, 0.5)
	r.Rule:SetPoint("TOPLEFT", r, "TOPLEFT", TEXT_X, 0)
	r.Rule:SetPoint("TOPRIGHT", r, "TOPRIGHT", -TEXT_X, 0)
	r.Rule:Hide()
	r.Title = W.Text(r, "body", "text")
	r.Range = W.Text(r, "body", "textMuted")
	r.Range:SetPoint("LEFT", r.Title, "RIGHT", 5, 0)


	r.Forever = CreateFrame("Button", nil, r)
	r.Forever:SetSize(FOREVER_W + 4, FOREVER_BOX)
	r.Forever:SetPoint("LEFT", r.Range, "RIGHT", 4, 0)
	r.Forever.Mark = W.Tex(r.Forever, "ARTWORK", "icon-forever")
	r.Forever.Mark:SetSize(FOREVER_W, FOREVER_H)
	r.Forever.Mark:SetPoint("CENTER", r.Forever, "CENTER", 0, 0)
	r.Forever:SetScript("OnEnter", foreverEnter)
	r.Forever:SetScript("OnLeave", foreverLeave)
	r.Forever:SetScript("OnClick", foreverClick)
	r.Forever:SetScript("OnDoubleClick", foreverDoubleClick)
	r.Forever:Hide()


	r.Group = W.Chip(r)
	r.Group:SetPoint("LEFT", r.Range, "RIGHT", 6, 0)
	r.Group:Hide()

	r.Note = W.Text(r, "small", "textMuted")
	r.Note:SetJustifyH("RIGHT")
	r.Note:SetPoint("RIGHT", r, "RIGHT", -TEXT_X, 0)

	r.Suggest = W.Chip(r)
	r.Suggest:Hide()

	r.Pct = W.Text(r, "number", "textMuted")
	r.Pct:SetJustifyH("RIGHT")
	r.Pct:SetWidth(32)
	r.Pct:SetPoint("RIGHT", r, "RIGHT", -TEXT_X, 0)
	r.Pct:Hide()
	r.Mini = W.ProgressLine(r, 2)
	r.Mini:SetWidth(56)
	r.Mini:SetPoint("RIGHT", r.Pct, "LEFT", -8, 0)
	r.Mini:Hide()
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", rowClick)
	r:SetScript("OnDoubleClick", rowDoubleClick)
	r:SetScript("OnEnter", W.SimpleTip)
	r:SetScript("OnLeave", W.HideTip)
	rowPool[i] = r
	return r
end

local TITLE_MIN = 120
local NOTE_MIN = 24




local function paintRow(r, g, note, width, title, home, suggested)
	r.psGuide = g
	r.psIndex = home and home.index or nil
	r.psCard = r.psIndex and true or nil
	r:SetHeight(home and HOME_ROW_H or ROW_H)
	r.Rule:SetShown(home and home.rule and true or false)



	local art, art2 = UI.GuideArt(g)
	r.Icon:SetShown(home ~= nil or art ~= nil)
	r.Icon:ClearAllPoints()
	r.Icon:SetPoint("LEFT", r, "LEFT", TEXT_X + ((art and not art2 and not home) and (14 + 3) or 0), 0)
	if art then
		UI.SetArtOrGlyph(r.Icon, art)
	elseif home then
		UI.SetArtOrGlyph(r.Icon, nil, CATEGORY_ICON[categoryOf(g)] or "icon-level", "textMuted")
	end

	local icon2 = rawget(r, "Icon2")
	if art2 and not icon2 then
		icon2 = r:CreateTexture(nil, "ARTWORK")
		icon2:SetSize(14, 14)
		icon2:SetPoint("LEFT", r.Icon, "RIGHT", 3, 0)
		r.Icon2 = icon2
	end
	if icon2 then
		icon2:SetShown(art2 ~= nil)
		if art2 then UI.SetArtOrGlyph(icon2, art2) end
	end

	local iconW = art and (14 + 3 + 14 + 10) or home and (14 + 10) or 0
	r.Title:ClearAllPoints()
	r.Title:SetPoint("LEFT", r, "LEFT", TEXT_X + iconW, 0)
	local frac = home and home.frac
	r.Mini:SetShown(frac ~= nil)
	r.Pct:SetShown(frac ~= nil)
	local barW = 0
	if frac then
		W.SetProgress(r.Mini, frac, 56)
		r.Pct:SetText(floor(frac * 100 + 0.5) .. "%")
		barW = 32 + 8 + 56 + 12
	end
	r.Note:ClearAllPoints()
	r.Note:SetPoint("RIGHT", r, "RIGHT", -(TEXT_X + barW), 0)
	local sel = P.Selected() == g.id
	r.Selected:SetShown(sel)
	r.Bar:SetShown(sel or suggested == true)
	local done = guideState(g.id) == "done"
	r.Check:SetShown(done)

	local E = ns.Engine
	local gate = not done and E and E.StartGate and E.StartGate(g.id)
	if gate then
		local when = gate.level and string.format(L["From level %d"], gate.level) or L["Not available yet"]
		note = note and (note .. DOT .. when) or when
	end


	local reward = P.OptionalReward(g)
	if reward and reward ~= (title or g.title) then note = note and (reward .. DOT .. note) or reward end
	r.Title:SetWidth(0)
	r.Title:SetText(title or g.title or g.id)
	W.Color(r.Title, sel and "text" or ((done or gate) and "textDim" or "text"))
	if home and not art then W.Color(r.Icon, sel and "accent" or "textMuted") end


	W.Color(r.Range, sel and "textDim" or "textMuted")
	W.Color(r.Note, sel and "textDim" or "textMuted")
	local lv = UI.GuideRange(g)
	r.Range:SetText(lv and ("(" .. lv .. ")") or "")
	local expW = inForeverZone(g) and (FOREVER_W + 4 + 4) or 0
	r.Forever:SetShown(expW > 0)
	local groupW = showsGroup(g) and (W.SetChip(r.Group, L["Group"], "dungeon") + 6) or 0
	r.Group:SetShown(groupW > 0)
	r.Group:ClearAllPoints()
	r.Group:SetPoint("LEFT", expW > 0 and r.Forever or r.Range, "RIGHT", expW > 0 and 2 or 6, 0)

	local pack = packOf(g)
	if pack and not (view == "browse" and category == PACK .. pack.id) then
		note = note and (note .. DOT .. (pack.title or pack.id)) or (pack.title or pack.id)
	end


	r.Note:SetWidth(0)
	r.Note:SetText(note or "")




	local full = floor(r.Title:GetStringWidth() + 1)

	local sugW = 0
	if suggested then
		sugW = W.SetChip(r.Suggest, L["Suggested"], "accent") + 8
	end
	r.Suggest:SetShown(suggested == true)
	local left = width - TEXT_X * 2 - iconW - barW - sugW - (lv and (r.Range:GetStringWidth() + 5) or 0) - groupW - expW
	local natural = note and floor(r.Note:GetStringWidth() + 1) or 0
	local noteW = note and min(natural, floor(width * 0.45), left - min(full, TITLE_MIN) - 12) or 0

	if noteW < min(NOTE_MIN, natural) then
		noteW = 0
		r.Note:SetText("")
	end
	r.Note:SetWidth(noteW)
	if suggested then
		r.Suggest:ClearAllPoints()
		if noteW > 0 then r.Suggest:SetPoint("RIGHT", r.Note, "LEFT", -8, 0) else r.Suggest:SetPoint("RIGHT", r, "RIGHT", -TEXT_X, 0) end
	end
	local room = left - (noteW > 0 and (noteW + 12) or 0)
	r.Title:SetWidth(max(40, min(room, full)))

	if full > max(40, room) then
		r.psTip = (title or g.title or g.id) .. (lv and (" (" .. lv .. ")") or "")
		r.psTipLines = { loadHint() }
	else
		r.psTip, r.psTipLines = loadHint(), nil
	end

	if r.psIndex then
		r.psTipLines = r.psTipLines or {}
		r.psTipLines[#r.psTipLines + 1] = { L["Right-click for tab options"], Theme.Accent() }
	end
	r:SetWidth(width)
end


local function skyIndex(id)
	local n = 0
	for i = 1, #id do n = (n * 31 + id:byte(i)) % 997 end
	return n + 1
end






local hero

local function heroGo(c)
	if c.psIndex then return resume(c.psIndex) end
	if c.psGuide then load(c.psGuide.id, newTabMode) end
end

local function heroClick(self, button)
	if button == "RightButton" then
		if self.psIndex then cardMenu(self) end
		return
	end
	if self.psGuide then P.Select(self.psGuide.id) end
end

local function heroDoubleClick(self, button)
	if button == nil or button == "LeftButton" then heroGo(self) end
end

local function heroCard()
	if hero then return hero end
	local w = MID_W - SH.pad * 2
	local c = CreateFrame("Button", nil, win.Body)
	hero = c
	P.hero = c
	c.psCard = true
	c:SetSize(w, HERO_H)
	Theme.Skin(c, "panel")
	W.Hover(c)
	c.Art = ZoneArt.Create(c, w - 2, HERO_H - 2, "panel", 0.3)
	c.Art:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	c.Art.psZoom = 1.6
	c.Art:SetAlpha(0.6)


	c.Front = CreateFrame("Frame", nil, c)
	c.Front:SetAllPoints(c)
	c.Front:SetFrameLevel(c.Art.Over:GetFrameLevel() + 1)
	c.Scrim = c.Front:CreateTexture(nil, "BACKGROUND")
	c.Scrim:SetTexture(Theme.Media("white"))
	c.Scrim:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	c.Scrim:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
	W.Painter(c.Scrim, function(t)
		local r, g, b = Theme.Color("panel")
		if t.SetGradient and CreateColor then
			t:SetVertexColor(1, 1, 1, 1)
			t:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.95), CreateColor(r, g, b, 0.5))
		else
			t:SetVertexColor(r, g, b, 0.8)
		end
	end)
	c.Eyebrow = W.Text(c.Front, "caption", "accent")
	c.Eyebrow:SetPoint("TOPLEFT", c, "TOPLEFT", HERO_PAD, -14)
	c.Title = W.Text(c.Front, "title", "text")
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", HERO_PAD, -30)
	c.Range = W.Text(c.Front, "body", "textMuted")
	c.Range:SetPoint("LEFT", c.Title, "RIGHT", 6, 0)
	c.Group = W.Chip(c.Front)
	c.Group:SetPoint("LEFT", c.Range, "RIGHT", 8, 0)
	c.Group:Hide()
	c.Step = W.Text(c.Front, "small", "textDim")
	c.Step:SetPoint("TOPLEFT", c, "TOPLEFT", HERO_PAD, -58)
	c.Step:SetWidth(w - HERO_PAD * 2)
	c.More = W.IconButton(c.Front, "menu", 24, L["Tab options"], function(self) cardMenu(hero, self) end, 14)
	c.More:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -HERO_PAD, 14)
	c.Go = W.Button(c.Front, L["Continue"], function() heroGo(hero) end, { primary = true, height = 24 })
	c.Pct = W.Text(c.Front, "number", "textDim")
	c.Pct:SetJustifyH("RIGHT")
	c.Pct:SetPoint("RIGHT", c.Go, "LEFT", -12, 0)
	c.Line = W.ProgressLine(c.Front, 2)
	c.Line:SetPoint("LEFT", c, "BOTTOMLEFT", HERO_PAD, 14 + 12)
	c.Meta = W.Text(c.Front, "small", "textMuted")
	c.Meta:SetPoint("LEFT", c, "BOTTOMLEFT", HERO_PAD, 14 + 12)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c:SetScript("OnClick", heroClick)
	c:SetScript("OnDoubleClick", heroDoubleClick)
	c:SetScript("OnEnter", W.SimpleTip)
	c:SetScript("OnLeave", W.HideTip)
	return c
end



local function heroTitle(c, g, title)
	local inner = c:GetWidth() - HERO_PAD * 2
	local lv = UI.GuideRange(g)
	c.Range:SetText(lv and ("(" .. lv .. ")") or "")
	local groupW = showsGroup(g) and (W.SetChip(c.Group, L["Group"], "dungeon") + 8) or 0
	c.Group:SetShown(groupW > 0)
	c.Title:SetWidth(0)
	c.Title:SetText(title)
	local full = math.ceil(W.TextWidth(c.Title)) + 1
	local room = inner - (lv and (math.ceil(W.TextWidth(c.Range)) + 6) or 0) - groupW
	c.Title:SetWidth(max(40, min(full, room)))
	if full > room then return title .. (lv and (" (" .. lv .. ")") or "") end
	return nil
end

local function paintArt(c, g)
	local E = ns.Engine
	local fx, fy
	if E and E.GuideFocus then fx, fy = E.GuideFocus(g.id) end
	c.psArt = ZoneArt.Paint(c.Art, g.zone, fx, fy, skyIndex(g.id))
end


local function layoutHero(t, i, byId, y)
	local c = heroCard()
	local g = byId[t.guideId] or { id = t.guideId, title = t.title }
	c.psGuide, c.psIndex = g, i
	paintArt(c, g)
	c.Eyebrow:SetText(ns.Upper(string.format(L["Tab %d  \194\183  active"], i)))
	local cut = heroTitle(c, g, t.title or baseTitle(g))
	c.psTip = cut or loadHint()
	c.psTipLines = { { L["Right-click for tab options"], Theme.Accent() } }
	if cut then table.insert(c.psTipLines, 1, loadHint()) end

	local E = ns.Engine
	local full = E and E.GetGuide and E.GetGuide()
	local step = t.stepIndex and full and full.id == t.guideId and type(full.steps) == "table" and full.steps[t.stepIndex]
	if t.complete then
		c.Step:SetText(ns.LC("guide status", "Completed"))
	elseif t.stepIndex then
		local no, of = t.stepNumber or t.stepIndex, t.stepTotal or t.stepCount or 0
		local title = type(step) == "table" and type(step.title) == "string" and step.title ~= "" and step.title
		c.Step:SetText(title and string.format(L["Step %d of %d: %s"], no, of, title) or string.format(L["Step %d of %d"], no, of))
	else
		c.Step:SetText("")
	end
	W.SetButtonText(c.Go, L["Continue"])
	c.Go:ClearAllPoints()
	c.Go:SetPoint("RIGHT", c.More, "LEFT", -8, 0)
	c.More:Show()
	local total = t.total or t.stepCount or 0
	local frac = total > 0 and (t.done or 0) / total or 0
	c.Pct:SetText(floor(frac * 100 + 0.5) .. "%")
	c.Pct:Show()
	local lineW = c:GetWidth() - HERO_PAD * 2 - 24 - 8 - c.Go:GetWidth() - 12 - math.ceil(W.TextWidth(c.Pct)) - 12
	c.Line:SetWidth(max(20, lineW))
	W.SetProgress(c.Line, frac, max(20, lineW))
	c.Line:Show()
	c.Meta:Hide()
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", win.Body, "TOPLEFT", SH.pad, -y)
	c:Show()
	return y + HERO_H
end


local function layoutStart(g, why, y)
	local c = heroCard()
	c.psGuide, c.psIndex = g, nil
	paintArt(c, g)
	c.Eyebrow:SetText(ns.Upper(L["Start here"]))
	local cut = heroTitle(c, g, baseTitle(g))
	c.psTip = cut or loadHint()
	c.psTipLines = cut and { loadHint() } or nil

	local player = playerInfo()
	local race = player and player.race
	local own = false
	for _, r in ipairs(type(g.races) == "table" and g.races or {}) do if r == race then own = true end end
	c.Step:SetText(own and (g.minLevel or 1) <= 1 and L["The leveling guide for your race's starting zone."] or why or "")
	local parts = {}
	if g.stepCount then parts[1] = g.stepCount == 1 and L["1 step"] or string.format(L["%d steps"], g.stepCount) end
	local q = guideFacts(g).quests
	if q > 0 then parts[#parts + 1] = q == 1 and L["1 quest"] or string.format(L["%d quests"], q) end
	c.Meta:SetText(table.concat(parts, DOT))
	c.Meta:Show()
	W.SetButtonText(c.Go, L["Load guide"])
	c.Go:ClearAllPoints()
	c.Go:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -HERO_PAD, 14)
	c.More:Hide()
	c.Pct:Hide()
	c.Line:Hide()
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", win.Body, "TOPLEFT", SH.pad, -y)
	c:Show()
	return y + HERO_H
end





local PLAY_H, PLAY_ART = 108, 72

local playCard
local playDrawn

local function playNextCard()
	local c = playCard
	if c then return c end
	c = CreateFrame("Button", nil, win.Body)
	c:SetHeight(PLAY_H)
	Theme.Skin(c, "button")
	c.Sel = c:CreateTexture(nil, "BACKGROUND")
	c.Sel:SetTexture(Theme.Media("white"))
	c.Sel:SetAllPoints(c)
	W.Painter(c.Sel, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	c.Art = ZoneArt.Create(c, PLAY_ART, PLAY_H, "panel", 0.1)
	c.Art:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Ring = W.Tex(c, "OVERLAY", "white", "accent")
	c.Ring:SetHeight(1)
	c.Ring:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Ring:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
	c.Eyebrow = W.Text(c, "label", "accent")
	c.Eyebrow:SetPoint("TOPLEFT", c, "TOPLEFT", PLAY_ART + 14, -10)
	c.Eyebrow:SetText(L["Play next"])
	c.Title = W.Text(c, "body", "text")
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", PLAY_ART + 14, -28)
	c.Range = W.Text(c, "body", "textMuted")
	c.Range:SetPoint("LEFT", c.Title, "RIGHT", 5, 0)
	c.Why = W.Text(c, "note", "textDim")
	c.Why:SetWordWrap(true)
	c.Why:SetJustifyV("TOP")
	c.Why:SetPoint("TOPLEFT", c, "TOPLEFT", PLAY_ART + 14, -48)
	c.Start = W.Button(c, L["Start"], playNextStart, { primary = true, height = 22 })
	c.Start:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -12, 10)
	c.psPlayNext = true
	c:SetScript("OnClick", rowClick)
	c:SetScript("OnDoubleClick", playNextStart)
	c:SetScript("OnEnter", W.SimpleTip)
	c:SetScript("OnLeave", W.HideTip)
	playCard = c
	return c
end


local function layoutPlayNext(x, y, width)
	playDrawn = true
	local pn = playNext
	local g = pn.guide
	local c = playNextCard()
	c.psGuide = g
	c.psTip = loadHint()
	c.Sel:SetShown(P.Selected() == g.id)
	local E = ns.Engine
	local fx, fy
	if E and E.GuideFocus then fx, fy = E.GuideFocus(g.id) end
	ZoneArt.Paint(c.Art, g.zone, fx, fy, skyIndex(g.id))
	local textW = width - PLAY_ART - 14 - 12
	c.Range:SetText("")
	c.Title:SetWidth(0)
	c.Title:SetText(baseTitle(g))
	local lv = UI.GuideRange(g)
	c.Range:SetText(lv and ("(" .. lv .. ")") or "")
	c.Title:SetWidth(max(40, min(textW - (lv and (c.Range:GetStringWidth() + 5) or 0), floor(c.Title:GetStringWidth() + 1))))
	c.Why:SetWidth(textW)
	c.Why:SetText(pn.why or "")
	c:SetWidth(width)
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", win.Body, "TOPLEFT", x, -y)
	c:Show()
	return y + PLAY_H
end



local actPool = {}
local function act(i)
	local b = actPool[i]
	if b then return b end
	b = W.Button(win.Body, "", function(self) self.psGo() end, { height = 32, icon = "compact" })

	b.Count = W.Text(b, "number", "textOff")
	b.Count:SetPoint("LEFT", b.Label, "RIGHT", 8, 0)
	actPool[i] = b
	return b
end


local function layoutActs(counts, y)
	local items = {}
	for _, c in ipairs({ "Leveling", "Class", "Professions" }) do
		local n = counts[c] or 0
		if n > 0 then items[#items + 1] = { label = L[c], count = n, icon = CATEGORY_ICON[c], go = function() P.SetCategory(c) end } end
	end
	items[#items + 1] = { label = L["Import a guide"], icon = "plus", go = function() UI.Import.Show() end }
	local x, line = SH.pad, 0
	local right = MID_W - SH.pad
	for i, it in ipairs(items) do
		local b = act(i)
		b.psGo = it.go
		b.Icon:SetTexture(Theme.Media(it.icon or "compact"))
		W.SetButtonText(b, it.label)
		b.Count:SetText(it.count or "")
		b.Count:SetShown(it.count ~= nil)
		if it.count then

			local cw = math.ceil(W.TextWidth(b.Count)) + 8
			b.psLabelX = (b.psLabelX or 0) - cw / 2
			b.Label:SetPoint("CENTER", b, "CENTER", b.psLabelX, 0)
			b:SetWidth(b:GetWidth() + cw)
		end
		local bw = b:GetWidth()
		if x > SH.pad and x + bw > right then
			x, line = SH.pad, line + 1
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", win.Body, "TOPLEFT", x, -(y + line * (32 + 8)))
		b:Show()
		x = x + bw + 8
	end
	for i = #items + 1, #actPool do actPool[i]:Hide() end
	if #items == 0 then return y end
	return y + (line + 1) * 32 + line * 8
end



local function cardOrder(tabs, active)
	local order, taken, at = {}, {}, {}
	local function take(i)
		if i and tabs[i] and not taken[i] then
			taken[i] = true
			order[#order + 1] = i
		end
	end
	for i, t in ipairs(tabs) do at[t.guideId] = at[t.guideId] or i end
	take(active)
	for _, id in ipairs(P.Recent()) do take(at[id]) end
	for i = 1, #tabs do take(i) end
	return order
end





local function detailChip(i)
	local c = details.Chips[i]
	if c then return c end
	c = W.Chip(details)
	details.Chips[i] = c
	return c
end

local function bullet(list, i, glyph, color, textColor, size)
	local b = list[i]
	if not b then
		local parent = details.Scroll.Child
		b = {}
		b.Glyph = W.Tex(parent, "ARTWORK", glyph, color)
		b.Glyph:SetSize(size, size)
		b.Text = W.Text(parent, "note", textColor)
		b.Text:SetWordWrap(true)
		b.Text:SetJustifyV("TOP")
		list[i] = b
	end
	return b
end


local function factRow(i)
	local f = details.Facts[i]
	if f then return f end
	f = {}
	f.Label = W.Text(details.Scroll.Child, "small", "textMuted")
	f.Label:SetWidth(FACT_W - 8)
	f.Label:SetWordWrap(true)
	f.Label:SetJustifyH("LEFT")
	f.Label:SetJustifyV("TOP")
	f.Value = W.Text(details.Scroll.Child, "note", "text")
	f.Value:SetWidth(DETAIL_W - DPAD * 2 - FACT_W)
	f.Value:SetJustifyH("LEFT")
	f.Value:SetJustifyV("TOP")
	f.Value:SetWordWrap(true)

	f.Hit = CreateFrame("Frame", nil, details.Scroll.Child)
	f.Hit:SetAllPoints(f.Value)
	f.Hit:SetScript("OnEnter", W.SimpleTip)
	f.Hit:SetScript("OnLeave", W.HideTip)
	f.Hit:Hide()
	details.Facts[i] = f
	return f
end







local REWARD_H, REWARD_GAP = 22, 4

local function rewardEnter(self)
	local e = self.psReward
	if not e then return end
	if e.item then
		W.ItemTip(self, e.item)
	elseif e.spell then
		W.SpellTip(self, e.spell)
	end
end

local function rewardClick(self)
	local e = self.psReward
	if not e then return end
	if e.item then
		W.ItemClick(e.item)
	elseif e.spell then
		W.SpellClick(e.spell)
	end
end

local function rewardTile(i)
	local t = details.Rewards[i]
	if t then return t end
	t = CreateFrame("Button", nil, details.Scroll.Child)
	t:SetSize(DETAIL_W - DPAD * 2 - FACT_W, REWARD_H)
	W.Hover(t)
	t.Well = CreateFrame("Frame", nil, t)
	t.Well:SetSize(REWARD_H, REWARD_H)
	t.Well:SetPoint("LEFT", t, "LEFT", 0, 0)
	t.Well.Ground = W.Fill(t.Well, "scrim", "BACKGROUND", 0)
	t.Icon = t.Well:CreateTexture(nil, "ARTWORK")
	t.Icon:SetPoint("TOPLEFT", t.Well, "TOPLEFT", 1, -1)
	t.Icon:SetPoint("BOTTOMRIGHT", t.Well, "BOTTOMRIGHT", -1, 1)
	t.Name = W.Text(t, "note", "text")
	t.Name:SetPoint("LEFT", t.Well, "RIGHT", 8, 0)
	t.Name:SetWidth(DETAIL_W - DPAD * 2 - FACT_W - REWARD_H - 8)
	t:SetScript("OnEnter", rewardEnter)
	t:SetScript("OnLeave", W.HideTip)
	t:SetScript("OnClick", rewardClick)
	details.Rewards[i] = t
	return t
end


local function hexRGB(hex)
	local r, g, b = hex:match("^%x%x(%x%x)(%x%x)(%x%x)$")
	if not r then return nil end
	return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end


local function rewardName(e)
	return ns.Names.Item(e.item) or e.itemName or (L["Item"] .. " " .. e.item)
end



local function qualityRGB(e)
	local C = ns.Compat
	local q = e.item and ((C.GetItemQuality and C.GetItemQuality(e.item)) or e.quality)
	return hexRGB(q and C.ItemQualityHex and C.ItemQualityHex(q) or "")
end


local function choiceText(i)
	local fs = details.ChoiceTexts[i]
	if fs then return fs end
	fs = W.Text(details.Scroll.Child, "note", "item")
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(true)
	if fs.SetMaxLines then fs:SetMaxLines(2) end
	details.ChoiceTexts[i] = fs
	return fs
end


local function paintReward(t, e)
	local C = ns.Compat
	t.psReward = e
	local icon, name, r, g, b
	if e.item then
		W.PrefetchItem(e.item)
		icon = C.ItemIcon and C.ItemIcon(e.item)
		name = rewardName(e)
		r, g, b = qualityRGB(e)
	elseif e.spell then
		W.PrefetchSpell(e.spell)
		icon = C.SpellIcon and C.SpellIcon(e.spell)
		name = ns.Names.Spell(e.spell) or e.spellName or (L["Spell"] .. " " .. e.spell)
	else
		name = e.text or ""
	end
	if icon then
		t.Icon:SetTexture(icon)
		t.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		W.Uncolor(t.Icon)
		t.Icon:SetVertexColor(1, 1, 1, 1)
	else
		t.Icon:SetTexture(Theme.Media(e.item and "icon-collect" or "icon-train"))
		t.Icon:SetTexCoord(0, 1, 0, 1)
		W.Color(t.Icon, "textMuted")
	end
	if r then
		Theme.Border(t.Well, r, g, b, 0.9)
		W.Uncolor(t.Name)
		t.Name:SetTextColor(Theme.Legible(r, g, b))
	else
		local br, bg, bb = Theme.Wash("border")
		Theme.Border(t.Well, br, bg, bb, 0.6)
		W.Color(t.Name, e.item and "item" or "text")
	end
	t.Name:SetText(name)
	return name
end



local function fitZones(fs, zones)
	for k = #zones, 1, -1 do
		local text = table.concat(zones, ARROW, 1, k)
		if k < #zones then text = text .. ARROW .. ELLIPSIS end
		fs:SetText(text)
		if fs:GetNumLines() <= 2 then return k < #zones end
	end
	return #zones > 1
end

local function buildDetails()
	local d = CreateFrame("Frame", nil, win.Main)
	details = d
	P.details = d
	d:SetPoint("TOPRIGHT", win.Main, "TOPRIGHT", 0, 0)
	d:SetPoint("BOTTOMRIGHT", win.Main, "BOTTOMRIGHT", 0, 0)
	d:SetWidth(DETAIL_W)
	d:SetFrameLevel(win.Content:GetFrameLevel() + 6)
	d:EnableMouse(true)
	W.Fill(d, "panel")
	local rule = W.Divider(d, true)
	rule:SetPoint("TOPLEFT", d, "TOPLEFT", 0, 0)
	rule:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", 0, 0)
	local inner = DETAIL_W - DPAD * 2

	d.Art = ZoneArt.Create(d, DETAIL_W, ART_H, "panel")
	d.Art.psZoom = 1.5
	d.Art:SetPoint("TOPLEFT", d, "TOPLEFT", 0, 0)
	ns.DragWindow(d.Art, win)


	win.Close:SetParent(d.Art.Over)
	win.Close:ClearAllPoints()
	win.Close:SetPoint("TOPRIGHT", d.Art, "TOPRIGHT", -12, -12)
	d.Star = W.IconButton(d.Art.Over, "star", 28, L["Add to favourites"], function()
		P.ToggleFavorite(P.Selected())
	end, 14)
	d.Star:SetPoint("RIGHT", win.Close, "LEFT", -4, 0)





	d.Scrim = W.Pill(d.Art.Over, 68, 32)
	function d.FitScrim()
		local p = d.Scrim
		local alone = Theme.Kit() ~= nil
		p:SetWidth((alone and 36 or 68) + (rawget(d, "psScaleHere") and 32 or 0))
		p:ClearAllPoints()
		p:SetPoint("TOPRIGHT", alone and d.Star or win.Close, "TOPRIGHT", 4, 2)
	end
	W.Painter(d.Scrim, function(p)
		local r, g, b = Theme.Color("scrim")
		p:SetColor(r, g, b, 0.6)
		d.FitScrim()
	end)
	d.Scrim:SetFrameLevel(d.Art.Over:GetFrameLevel())
	win.Close:SetFrameLevel(d.Scrim:GetFrameLevel() + 2)
	d.Star:SetFrameLevel(d.Scrim:GetFrameLevel() + 2)
	d.Title = W.Text(d.Art.Over, "display", "text")
	d.Title:SetPoint("BOTTOMLEFT", d.Art, "BOTTOMLEFT", DPAD, 14)
	d.Title:SetWidth(inner)
	W.Painter(d.Title, function(fs)
		local r, g, b = Theme.Color("shade")
		fs:SetShadowOffset(0, -1)
		fs:SetShadowColor(r, g, b, 0.85)
	end)

	d.Chips = {}

	d.LeadHead = W.Text(d, "label", "accent")
	d.LeadHead:SetText(L["Suggested for you"])
	d.LeadHead:Hide()
	d.LeadWhy = W.Text(d, "note", "textDim")
	d.LeadWhy:SetWordWrap(true)
	d.LeadWhy:SetJustifyV("TOP")
	d.LeadWhy:SetWidth(DETAIL_W - DPAD * 2)
	d.LeadWhy:Hide()


	d.XP = UI.LevelTip.Chip(d, win)
	d.ProgLabel = W.Text(d, "small", "textDim")
	d.ProgPct = W.Text(d, "number", "textDim")
	d.ProgPct:SetJustifyH("RIGHT")
	d.Prog = W.ProgressLine(d, 2)
	d.Prog:SetWidth(inner)

	d.FactRule = W.Divider(d)
	d.Scroll = W.Scroll(d)
	d.Facts = {}
	d.Rewards = {}
	d.ChoiceTexts = {}


	d.Credits = W.Text(d.Scroll.Child, "small", "textMuted")
	d.Credits:SetWordWrap(true)
	d.Credits:SetJustifyH("LEFT")
	d.Credits:SetWidth(inner)
	d.Source = W.Text(d.Scroll.Child, "note", "textDim")
	d.Source:SetWordWrap(true)
	d.Source:SetJustifyH("LEFT")
	d.Source:SetWidth(inner)


	d.Pitch = W.Text(d.Scroll.Child, "note", "textDim")
	d.Pitch:SetWordWrap(true)
	d.Pitch:SetJustifyV("TOP")
	d.Pitch:SetWidth(inner)
	d.Pros, d.Cons = {}, {}


	d.Load = W.Button(d, L["Load guide"], function() load(P.Selected(), false) end, { primary = true, height = 32 })
	d.NewTab = W.Button(d, L["Open in new tab"], function() load(P.Selected(), true) end, { height = 32, icon = "plus" })
	d.NewTab:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD, DPAD)
	d.Load:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", DPAD, DPAD)


	d.EmptyTitle = W.Text(d, "display", "text")
	d.EmptyTitle:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(ART_H + 24))
	d.EmptyTitle:SetText(L["Choose a guide"])
	d.EmptyNote = W.Text(d, "note", "textDim")
	d.EmptyNote:SetWordWrap(true)
	d.EmptyNote:SetJustifyV("TOP")
	d.EmptyNote:SetWidth(inner)
	d.EmptyNote:SetPoint("TOPLEFT", d.EmptyTitle, "BOTTOMLEFT", 0, -10)
	d.EmptyNote:SetText(L["Select a guide to see where it goes, then load it."])
end

local function setButtonWidth(b, w)
	b.psFixedWidth = w
	W.SetButtonText(b, b.Label:GetText())
end

local function setPrimary(b, on)
	b.psPrimary = on
	W.RepaintButton(b)
end






function P.Credits(g)
	if not g then return nil end
	local G = ns.Guides
	local own = g.pack and G and G.Pack and G.Pack(g.pack) or nil
	local author = type(g.author) == "string" and g.author ~= "" and g.author or (own and own.author)
	local pack = packOf(g)
	local parts = {}
	if author then parts[1] = string.format(L["By %s"], author) end
	if pack then
		parts[#parts + 1] = (pack.title or pack.id) .. (pack.version and (" " .. pack.version) or "")
		local license = pack.license or (pack.imported and type(g.license) == "string" and g.license or nil)
		if license then parts[#parts + 1] = license end
	end
	if isExperimental(g) then parts[#parts + 1] = L["Experimental"] end
	if #parts == 0 then return nil end
	return table.concat(parts, DOT), pack and pack.source or nil
end

local function renderDetails(byId, tabs, active)
	local d = details
	local inner = DETAIL_W - DPAD * 2
	local id = P.Selected()
	local g = id and byId[id]
	local E = ns.Engine
	local parts = { d.Star, d.Title, d.ProgLabel, d.ProgPct, d.Prog, d.FactRule, d.Scroll, d.Load, d.NewTab, d.Credits, d.Source }
	if not g then
		d.psArt = ZoneArt.Paint(d.Art, nil, nil, nil, 1)
		for _, p in ipairs(parts) do p:Hide() end
		d.LeadHead:Hide()
		d.LeadWhy:Hide()
		for _, c in ipairs(d.Chips) do c:Hide() end
		UI.LevelTip.Set(d.XP, nil)
		for _, f in ipairs(d.Facts) do
			f.Label:Hide()
			f.Value:Hide()
			f.Hit:Hide()
		end
		for _, t in ipairs(d.Rewards) do t:Hide() end
		d.EmptyTitle:Show()
		d.EmptyNote:Show()
		P.detail = nil
		d.psReadFor = nil
		return
	end
	d.EmptyTitle:Hide()
	d.EmptyNote:Hide()
	for _, p in ipairs(parts) do p:Show() end
	local fx, fy
	if E and E.GuideFocus then fx, fy = E.GuideFocus(g.id) end
	d.psArt = ZoneArt.Paint(d.Art, g.zone, fx, fy, skyIndex(g.id))
	local fav = P.IsFavorite(g.id)
	W.SetIconState(d.Star, fav)
	d.Star.psTip = fav and L["Remove from favourites"] or L["Add to favourites"]

	d.Title:SetText(baseTitle(g))




	local y = ART_H + 16

	local lead = playNext and playNext.guide.id == g.id
	d.LeadHead:SetShown(lead and true or false)
	d.LeadWhy:SetShown(lead and playNext.why ~= nil)
	if lead then
		d.LeadHead:ClearAllPoints()
		d.LeadHead:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
		y = y + 16
		if playNext.why then
			d.LeadWhy:SetText(playNext.why)
			d.LeadWhy:ClearAllPoints()
			d.LeadWhy:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
			y = y + d.LeadWhy:GetStringHeight() + 4
		end
		y = y + 8
	end
	local n, x, line, full = 0, DPAD, 0, false
	local function place(c, w)
		if full then
			c:Hide()
			return false
		end
		if x > DPAD and x + w > DPAD + inner then
			if line == 1 then
				c:Hide()
				full = true
				return false
			end
			line, x = 1, DPAD
		end
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", d, "TOPLEFT", x, -(y + line * (W.CHIP_H + 6)))
		x = x + w + 6
		return true
	end
	local function addChip(text, kind)
		if full then return end
		local c = detailChip(n + 1)
		if place(c, W.SetChip(c, text, kind)) then n = n + 1 end
	end
	local lv = UI.GuideLevels(g)
	if lv then addChip(L["Levels"] .. " " .. lv, "accent") end
	local xw = UI.LevelTip.Set(d.XP, g.category == "Leveling" and guideXP(g.id) or nil,
		{ head = L["If you finish this guide"], need = L["You are level %d. Level %d is recommended for this guide; from there:"] })
	if xw and place(d.XP, xw) then


		local _, _, _, cx = d.XP:GetPoint(1)
		d.XP.psTipX = DPAD - (cx or DPAD)
	end
	if inForeverZone(g) then addChip(L["Forever"]) end
	if isExperimental(g) then addChip(L["Experimental"], "experimental") end
	if showsGroup(g) then addChip(L["Group"], "dungeon") end
	addChip(ns.FactionName(g.faction) or L["Both factions"])
	if type(g.races) == "table" then for _, race in ipairs(g.races) do addChip(UI.RaceName(race)) end end
	if type(g.classes) == "table" then for _, cl in ipairs(g.classes) do addChip(UI.ClassName(cl)) end end
	for i = n + 1, #d.Chips do d.Chips[i]:Hide() end
	y = y + (line + 1) * W.CHIP_H + line * 6 + 16


	local state, done, total = guideState(g.id)
	local tabIndex, tab
	for i, t in ipairs(tabs or {}) do if t.guideId == g.id then tabIndex, tab = i, t end end
	local label
	if state == "done" then
		label = L["Finished"]
	elseif tab then
		label = tab.stepIndex and string.format(L["Open in tab %d  \194\183  step %d of %d"], tabIndex, tab.stepNumber or tab.stepIndex, tab.stepTotal or tab.stepCount or 0)
			or string.format(L["Open in tab %d"], tabIndex)
	elseif state == "started" then
		label = L["Started"]
	else
		label = L["Not started"]
	end
	local frac
	if total and total > 0 then frac = (done or 0) / total elseif state == "done" then frac = 1 end
	d.ProgLabel:SetText(label)
	d.ProgLabel:ClearAllPoints()
	d.ProgLabel:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)


	local started = frac and frac > 0
	d.ProgPct:SetText(started and (floor(frac * 100 + 0.5) .. "%") or "")
	d.ProgPct:ClearAllPoints()
	d.ProgPct:SetPoint("TOPRIGHT", d, "TOPRIGHT", -DPAD, -y)
	d.Prog:ClearAllPoints()
	d.Prog:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(y + 20))
	W.SetProgress(d.Prog, frac or 0, inner)
	d.Prog:SetShown(started and true or false)
	y = y + (started and (20 + 2) or 14) + 16







	local facts, info = {}, guideFacts(g)
	if type(g.reward) == "table" then
		local get, choose, rows = P.RewardParts(g.reward)
		if #get > 0 then facts[#facts + 1] = { L["Reward"], rewards = get } end
		if rows then
			facts[#facts + 1] = { L["Choose one per row"], rows = rows }
		elseif #choose > 0 then
			facts[#facts + 1] = { L["Choose one"], rewards = choose }
		end
	end
	if type(g.why) == "string" and g.why ~= "" then facts[#facts + 1] = { L["Why"], g.why } end

	local CQ, G = ns.QoL and ns.QoL.ClassQuests, ns.Guides
	local full = g.category == "Class" and CQ and CQ.Heads and G and G.Get and G.Get(g.id)
	if type(full) == "table" then
		local steps, fresh = G.Peek(g.id)
		if type(steps) == "table" then
			local okP, player = pcall(ns.Compat.GetPlayerInfo)
			local heads = CQ.HeadsLine(CQ.Heads(full, okP and type(player) == "table" and player or {}), full)
			if heads then facts[#facts + 1] = { L["Heads-up"], heads } end
		end
		G.Unpeek(g.id, fresh)
	end
	if g.category == "Professions" then


		local lo, hi = (type(g.title) == "string" and g.title or ""):match("(%d+)%-(%d+)%s*$")
		if lo then facts[#facts + 1] = { L["Skill"], lo .. "-" .. hi } end
		if #info.tools > 0 then facts[#facts + 1] = { L["Tools"], rewards = info.tools } end
	else
		if g.stepCount then facts[#facts + 1] = { L["Steps"], tostring(g.stepCount) } end
		if info.quests > 0 then facts[#facts + 1] = { L["Quests"], tostring(info.quests) } end
		if #info.questsIn > 0 then facts[#facts + 1] = { L["Quests in"], info.questsIn, "textDim" } end
		if #info.passes > 0 then facts[#facts + 1] = { L["Passes through"], info.passes, "textDim" } end
	end
	local nextText = nextFact(g, byId)
	if nextText then facts[#facts + 1] = { L["Next"], nextText, "textDim" } end
	d.FactRule:ClearAllPoints()
	d.FactRule:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
	d.FactRule:SetPoint("TOPRIGHT", d, "TOPRIGHT", -DPAD, -y)
	d.FactRule:SetShown(#facts > 0)
	local shownFacts, shownRewards, nTiles, nTexts = {}, {}, 0, 0
	if #facts > 0 then y = y + 1 + 16 end



	local bottom = DPAD + 32 + 16


	local y0, child = y - SM, d.Scroll.Child
	local function at(region, x, ry)
		region:SetPoint("TOPLEFT", child, "TOPLEFT", x - DPAD + SM, -(ry - y0))
	end


	local factW = FACT_W
	for i, f in ipairs(facts) do
		for word in f[1]:gmatch("%S+") do factW = max(factW, math.ceil(W.TextWidth(factRow(i).Label, word)) + 8) end
	end
	local valueW = DETAIL_W - DPAD * 2 - factW
	for i, f in ipairs(facts) do
		local row = factRow(i)
		row.Label:SetWidth(factW - 8)
		row.Label:SetText(f[1])
		row.Label:ClearAllPoints()
		row.Label:Show()
		row.Value:SetWidth(valueW)
		if f.rewards then

			at(row.Label, DPAD, y + (REWARD_H - row.Label:GetStringHeight()) / 2)
			row.Value:Hide()
			row.Hit:Hide()
			local names = {}
			for k, e in ipairs(f.rewards) do
				nTiles = nTiles + 1
				local t = rewardTile(nTiles)
				t:SetWidth(valueW)
				t.Name:SetWidth(valueW - REWARD_H - 8)
				t.Name:Show()
				t:ClearAllPoints()
				at(t, DPAD + factW, y)
				names[k] = paintReward(t, e)
				shownRewards[#shownRewards + 1] = { kind = e.item and "item" or e.spell and "spell" or "text", id = e.item or e.spell, name = names[k], choice = e.choice and true or nil }
				t:Show()
				y = y + REWARD_H + (k < #f.rewards and REWARD_GAP or 0)
			end
			y = y + FACT_GAP
			shownFacts[i] = { f[1], table.concat(names, ", ") }
		elseif f.rows then


			at(row.Label, DPAD, y + (REWARD_H - row.Label:GetStringHeight()) / 2)
			row.Value:Hide()
			row.Hit:Hide()
			local lines = {}
			for k, list in ipairs(f.rows) do
				nTexts = nTexts + 1
				local fs = choiceText(nTexts)
				local x = #list * (REWARD_H + REWARD_GAP) + 4
				fs:SetWidth(valueW - x)
				local names = {}
				for j, e in ipairs(list) do
					names[j] = rewardName(e)
				end
				local text = P.ChoiceName(list, names)
				fs:SetText(text)
				local r, gg, b = qualityRGB(list[1])
				if r then
					W.Uncolor(fs)
					fs:SetTextColor(Theme.Legible(r, gg, b))
				else
					W.Color(fs, "item")
				end
				local h = max(REWARD_H, fs:GetStringHeight())
				for j, e in ipairs(list) do
					nTiles = nTiles + 1
					local t = rewardTile(nTiles)
					t:SetWidth(REWARD_H)
					t:ClearAllPoints()
					at(t, DPAD + factW + (j - 1) * (REWARD_H + REWARD_GAP), y + (h - REWARD_H) / 2)
					paintReward(t, e)
					t.Name:Hide()
					shownRewards[#shownRewards + 1] = { kind = "item", id = e.item, name = names[j], choice = true, row = k }
					t:Show()
				end
				fs:ClearAllPoints()
				at(fs, DPAD + factW + x, y + (h - fs:GetStringHeight()) / 2)
				fs:Show()
				lines[k] = text
				y = y + h + (k < #f.rows and REWARD_GAP or 0)
			end
			y = y + FACT_GAP
			shownFacts[i] = { f[1], table.concat(lines, "; ") }
		else
			W.Color(row.Value, f[3] or "text")
			local cut = false
			if type(f[2]) == "table" then cut = fitZones(row.Value, f[2]) else row.Value:SetText(f[2]) end
			row.Hit.psTip = cut and f[1] or nil
			row.Hit.psTipLines = cut and { table.concat(f[2], ARROW) } or nil
			row.Hit:SetShown(cut)
			row.Hit:EnableMouse(cut)
			at(row.Label, DPAD, y + 1)
			row.Value:ClearAllPoints()
			at(row.Value, DPAD + factW, y)
			row.Value:Show()
			y = y + max(row.Value:GetStringHeight(), row.Label:GetStringHeight()) + FACT_GAP
			shownFacts[i] = { f[1], row.Value:GetText() }
		end
	end
	for i = #facts + 1, #d.Facts do
		d.Facts[i].Label:Hide()
		d.Facts[i].Value:Hide()
		d.Facts[i].Hit:Hide()
	end
	for i = nTiles + 1, #d.Rewards do d.Rewards[i]:Hide() end
	for i = nTexts + 1, #d.ChoiceTexts do d.ChoiceTexts[i]:Hide() end
	if #facts > 0 then y = y - FACT_GAP + 20 end


	local credits, source = P.Credits(g)
	d.Credits:SetShown(credits ~= nil)
	d.Source:SetShown(source ~= nil)
	if credits then
		d.Credits:SetText(credits)
		d.Credits:ClearAllPoints()
		at(d.Credits, DPAD, y)
		y = y + d.Credits:GetStringHeight() + 6
	end
	if source then
		d.Source:SetText("\226\128\156" .. source .. "\226\128\157")
		d.Source:ClearAllPoints()
		at(d.Source, DPAD, y)
		y = y + d.Source:GetStringHeight() + 6
	end
	if credits or source then y = y + 10 end


	d.Scroll:ClearAllPoints()
	d.Scroll:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD - SM, -y0)
	d.Scroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD + 10, bottom)
	child:SetWidth(inner + SM)
	local cy = y - y0

	local pitch = g.pitch
	if questContext then
		local text = {}
		local E, G = ns.Engine, ns.Guides
		local full = G.Get(g.id)
		local numbered = E and E.StepNumberOf and full
		local _, fresh = G.Peek(g.id)
		for _, hit in ipairs(questSteps(g)) do

			local no = numbered and (E.StepNumberOf(full, hit.index)) or hit.index
			local total = numbered and E.StepTotalOf(full) or g.stepCount or 0
			text[#text + 1] = string.format(L["Step %d of %d: %s"], no, total, hit.step.title or questContext.query)
			if type(hit.step.note) == "string" and hit.step.note ~= "" then text[#text + 1] = hit.step.note end
		end
		G.Unpeek(g.id, fresh)
		if #text > 0 then
			if type(pitch) == "string" and pitch ~= "" then text[#text + 1] = pitch end
			pitch = table.concat(text, "\n\n")
		end
	end
	if type(pitch) == "string" and pitch ~= "" then
		d.Pitch:SetText(pitch)
		d.Pitch:ClearAllPoints()
		d.Pitch:SetPoint("TOPLEFT", child, "TOPLEFT", SM, -cy)
		d.Pitch:Show()
		cy = cy + d.Pitch:GetStringHeight() + 14
	else
		d.Pitch:Hide()
	end
	local function lines(list, items, glyph, color, textColor, size)
		local k = 0
		for i, text in ipairs(type(items) == "table" and items or {}) do
			local b = bullet(list, i, glyph, color, textColor, size)
			b.Glyph:ClearAllPoints()
			b.Glyph:SetPoint("TOPLEFT", child, "TOPLEFT", SM + (12 - size) / 2, -(cy + 2 + (12 - size) / 2))
			b.Text:SetText(text)
			b.Text:SetWidth(inner - 20)
			b.Text:ClearAllPoints()
			b.Text:SetPoint("TOPLEFT", child, "TOPLEFT", SM + 20, -cy)
			b.Glyph:Show()
			b.Text:Show()
			cy = cy + b.Text:GetStringHeight() + 7
			k = i
		end
		for i = k + 1, #list do
			list[i].Glyph:Hide()
			list[i].Text:Hide()
		end
		return k
	end
	local pros = lines(d.Pros, g.pros, "check", "success", "text", 12)
	if pros > 0 and type(g.cons) == "table" and #g.cons > 0 then cy = cy + 4 end
	lines(d.Cons, g.cons, "cross", "textMuted", "textDim", 9)
	W.SetScrollContent(d.Scroll, cy + 8, win:GetHeight() - y0 - bottom)



	local readFor = g.id .. "\0" .. (questContext and questContext.query or "")
	if d.psReadFor ~= readFor then
		d.psReadFor = readFor
		W.ScrollTo(d.Scroll, 0)
	end



	local hasTabs = E and E.OpenTab and true or false
	W.SetButtonText(d.Load, tab and L["Continue"] or L["Load guide"])
	d.Load.psTip = tab and string.format(L["Switch to tab %d."], tabIndex) or L["Load into the current tab."]
	if hasTabs and not tab then
		d.NewTab:Show()
		setButtonWidth(d.NewTab, nil)
		setButtonWidth(d.Load, inner - d.NewTab:GetWidth() - 8)
		setPrimary(d.Load, not newTabMode)
		setPrimary(d.NewTab, newTabMode)
	else
		d.NewTab:Hide()
		setButtonWidth(d.Load, inner)
		setPrimary(d.Load, true)
	end
	P.detail = { id = g.id, art = d.psArt, state = state, tab = tabIndex, label = label, frac = frac, facts = shownFacts,
		reward = #shownRewards > 0 and shownRewards or nil, credits = credits, source = source }
end







local function navItems(counts, total)
	local exists, packs, seen = {}, {}, {}
	local player = playerInfo()

	for _, g in ipairs(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) do
		if ownSide(g, player) then
			local r = packOf(g)
			if not r then
				exists[categoryOf(g)] = true
			elseif not seen[r.id] then
				seen[r.id] = true
				packs[#packs + 1] = r
			end
		end
	end
	local items = { { key = "All", label = L["All guides"], icon = "compact", count = total } }
	for _, c in ipairs(CATEGORIES) do
		if exists[c] then items[#items + 1] = { key = c, label = L[c], icon = CATEGORY_ICON[c], count = counts[c] or 0 } end
	end

	local extra = {}
	for c in pairs(exists) do
		if not CATEGORY_RANK[c] then extra[#extra + 1] = c end
	end
	table.sort(extra)
	for _, c in ipairs(extra) do
		items[#items + 1] = { key = c, label = L[c], icon = CATEGORY_ICON[c] or "compact", count = counts[c] or 0 }
	end
	items[#items + 1] = { key = "Favorites", label = L["Favourites"], icon = CATEGORY_ICON.Favorites, count = counts.Favorites or 0 }



	table.sort(packs, function(a, b) return (a.title or a.id):lower() < (b.title or b.id):lower() end)
	items[#items + 1] = { key = "", heading = true, label = L["Community guides"] }
	for _, r in ipairs(packs) do
		local label = r.title or r.id
		if r.author then label = label .. DOT .. r.author end
		items[#items + 1] = { key = PACK .. r.id, label = label, icon = "layers", count = counts[PACK .. r.id] or 0, oneLine = true }
	end
	items[#items + 1] = { key = P.IMPORT, label = L["Import a guide"], icon = "plus", action = true }
	P.categories = {}
	for _, it in ipairs(items) do
		if not (it.heading or it.action) then P.categories[#P.categories + 1] = it.key end
	end
	return items
end




















local GUIDES = { key = "Guides", label = L["Guides"], icon = "guides", order = 10, builtin = true }
local sections, section = { GUIDES }, nil
P.GUIDES = GUIDES.key



local railItems, footItems
function UI.RegisterSection(spec)
	if type(spec) ~= "table" or type(spec.key) ~= "string" or type(spec.build) ~= "function" or type(spec.render) ~= "function" then return false end
	if spec.key == GUIDES.key then return false end
	for i = #sections, 1, -1 do if sections[i].key == spec.key then table.remove(sections, i) end end
	sections[#sections + 1] = spec
	railItems, footItems = nil, nil
	table.sort(sections, function(a, b) return (a.order or 100) < (b.order or 100) end)
	if win and win:IsShown() then P.Render() end
	return true
end

function P.Sections() return sections end
function P.Section() return section or GUIDES.key end

local function activeSection()
	if not section then return nil end
	for _, s in ipairs(sections) do if s.key == section and not s.builtin then return s end end
	return nil
end
P.ActiveSection = activeSection

function P.Query() return query end



function P.ShowSection(key)
	if key == GUIDES.key then key = nil end
	if key ~= section and win then
		query = ""
		win.Search:SetText("")
	end
	section = key
	if win and win:IsShown() then P.Render() end
end


function P.StepSection(delta)
	local cur = P.Section()
	for i, s in ipairs(sections) do
		if s.key == cur then
			local to = sections[i + delta]
			if to then P.ShowSection(to.key) end
			return
		end
	end
end


local HUB_SEARCH = { L["Search guides, items, NPCs"], L["Search guides, items"], L["Search"] }

local function sectionLayout(s)
	local on = s ~= nil
	details:SetShown(not on)
	win.Content:SetShown(not on)
	win.Header:ClearAllPoints()
	win.Header:SetPoint("TOPLEFT", win.Main, "TOPLEFT", 0, 0)
	win.Header:SetPoint("TOPRIGHT", win.Main, "TOPRIGHT", on and 0 or -DETAIL_W, 0)
	win.Band:SetTexCoord(Theme.BandCoords(on and (MID_W + DETAIL_W) or MID_W, SH.header))
	win.Close:SetParent(on and win.Header or details.Art.Over)
	win.Close:ClearAllPoints()
	win.Close:SetPoint("TOPRIGHT", on and win.Header or details.Art, "TOPRIGHT", -12, -12)
	if not on then win.Close:SetFrameLevel(details.Scrim:GetFrameLevel() + 2) end
	if win.PlaceThanks then win.PlaceThanks() end
	W.SetSearchPlaceholder(win.Search, (s and s.searchPlaceholder) or (s and s.search and L["Search"]) or HUB_SEARCH)
	win.Search:SetShown(not s or s.search ~= nil)
end

local function renderSection(s)
	if not s.psFrame then
		local f = CreateFrame("Frame", nil, win.Main)
		s.psFrame = f
		s.build(f, win)
	end
	for _, o in ipairs(sections) do
		if o.psFrame then o.psFrame:SetShown(o == s) end
	end

	W.ShellTabs(win, nil)
	s.render()

	local f = s.psFrame
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", win.TabRow:IsShown() and win.TabRow or win.Header, "BOTTOMLEFT", 0, 0)
	f:SetPoint("BOTTOMRIGHT", win.Main, "BOTTOMRIGHT", 0, 0)
end




function P.RailItems()
	local items = {}
	for _, s in ipairs(sections) do
		if not s.foot then items[#items + 1] = { key = s.key, label = s.label or s.key, icon = s.icon } end
	end
	return items
end



function P.FootItems(onOptions)
	local items = { { key = "Options", label = L["Settings"], icon = "sliders", tip = L["Settings"], onClick = onOptions } }
	for _, s in ipairs(sections) do
		if s.foot then items[#items + 1] = { key = s.key, label = s.label or s.key, icon = s.icon } end
	end
	return items
end


local function openOptions() if UI.ShowOptions then UI.ShowOptions() end end
local function showSection(key) P.ShowSection(key) end
local function renderRail()
	railItems = railItems or P.RailItems()
	footItems = footItems or P.FootItems(openOptions)
	P.railShown = W.ShellRail(win, railItems, footItems, section or GUIDES.key, showSection)
end



local function sectionNav(s)
	if not s.nav then
		W.ShellNav(win, { { key = s.key, label = s.label or s.key, icon = s.icon } }, s.key, nil)
		return
	end
	local ok, items, activeKey = pcall(s.nav)
	if not ok or type(items) ~= "table" then items, activeKey = {}, nil end

	W.ShellNav(win, items, activeKey, function(key) if s.onNav then s.onNav(key) end end)
end



local function renderHome(tabs, active, byId, openIndex, counts, width, sugg, why)
	local y, nf, ng, nc = 0, 0, 0, 0


	local function label(text, count)
		nf = nf + 1
		local f = folderRow(nf)
		paintFolder(f, text, count, nil, true)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X, -y)
		f:SetWidth(width)
		f:Show()
		y = y + LABEL_H + LABEL_GAP
		return f
	end
	local function homeRow(g, note, shownTitle, opts)
		ng = ng + 1
		local r = guideRow(ng)
		paintRow(r, g, note, width, shownTitle, opts)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X, -y)
		r:Show()
		y = y + HOME_ROW_H
		visibleIds[#visibleIds + 1] = g.id
	end
	local function tabNote(id)
		return openIndex[id] and string.format(L["Tab %d"], openIndex[id]) or nil
	end
	y = HOME_TOP
	local player = playerInfo()
	local level = player and player.level
	local shown = P.Titles(sugg)



	local listed = {}
	for _, g in ipairs(sugg) do listed[g.id] = true end
	for _, t in ipairs(tabs or {}) do listed[t.guideId] = true end
	if homeSel and not listed[homeSel] then homeSel = nil end
	homeTop = nil
	for _, g in ipairs(sugg) do
		if not openIndex[g.id] then
			homeTop = g.id
			break
		end
	end
	homeTop = homeTop or (sugg[1] and sugg[1].id) or (tabs and active and tabs[active] and tabs[active].guideId) or nil
	local more = win.CardsMore
	more:Hide()
	if tabs and #tabs > 0 then
		for _, b in ipairs(actPool) do b:Hide() end
		local order = cardOrder(tabs, active)
		y = layoutHero(tabs[order[1]], order[1], byId, y)
		nc = 1
		visibleIds[#visibleIds + 1] = tabs[order[1]].guideId

		local alsoFor = sugg
		if playNext then
			y = layoutPlayNext(SH.pad, y + SECTION_GAP, MID_W - SH.pad * 2)
			visibleIds[#visibleIds + 1] = playNext.guide.id
			alsoFor = {}
			for _, g in ipairs(sugg) do if g ~= playNext.guide then alsoFor[#alsoFor + 1] = g end end
		end

		local rest = #order - 1
		if rest > 0 then
			y = y + SECTION_GAP
			local f = label(L["Other tabs"], rest)
			if rest > OTHER_TABS then
				W.SetButtonText(more, allCards and L["Show fewer"] or string.format(L["Show all %d"], rest))
				more:ClearAllPoints()
				more:SetPoint("RIGHT", f, "RIGHT", -(TEXT_X - 8), 0)
				more:Show()
			end
			local n = allCards and rest or min(rest, OTHER_TABS)
			local open = {}
			for k = 1, n do
				local t = tabs[order[k + 1]]
				open[k] = byId[t.guideId] or { id = t.guideId, title = t.title }
			end
			local titles = P.Titles(open)
			for k, g in ipairs(open) do
				local i = order[k + 1]
				local t = tabs[i]
				local tot = t.total or t.stepCount or 0
				homeRow(g, string.format(L["Tab %d"], i), titles[g], { rule = k > 1, frac = tot > 0 and (t.done or 0) / tot or 0, index = i })
			end
		end
		if #alsoFor > 0 then
			y = y + SECTION_GAP
			label(playNext and level and string.format(L["Also for level %d"], level) or L["Suggested for you"], #alsoFor)
			for k, g in ipairs(alsoFor) do homeRow(g, tabNote(g.id) or why[g], shown[g], { rule = k > 1 }) end
		end
	else


		if #sugg > 0 then
			y = layoutStart(sugg[1], why[sugg[1]], y)
			nc = 1
			visibleIds[#visibleIds + 1] = sugg[1].id
			if #sugg > 1 then
				y = y + SECTION_GAP
				label(level and string.format(L["Also for level %d"], level) or L["Suggested for you"], #sugg - 1)
				for k = 2, #sugg do
					local g = sugg[k]
					homeRow(g, why[g], shown[g], { rule = k > 2 })
				end
			end
			y = y + SECTION_GAP
			label(L["Find more"])
		else
			label(L["Find a guide"])
		end
		y = layoutActs(counts, y)
	end
	if nc == 0 and hero then hero:Hide() end
	return y, nf, ng, nc
end

local function render()
	local active = activeSection()
	if not active then section = nil end
	onHome = not active and view == "home"
	renderRail()
	sectionLayout(active)
	if active then


		renderSection(active)
		sectionNav(active)
		return
	end
	for _, s in ipairs(sections) do if s.psFrame then s.psFrame:Hide() end end


	if category:sub(1, #PACK) == PACK then
		local r = packOfKey(category)
		local own = r and ns.Guides.OWN_EXTRA and ns.Guides.OWN_EXTRA[r.id]
		if own or not (r and r.status == "on" and (r.guideCount or 0) > 0) then category = "All" end
	elseif category ~= "All" and category ~= "Favorites" then
		local shown = false
		for _, g in ipairs(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) do
			if not packOf(g) and categoryOf(g) == category then
				shown = true
				break
			end
		end
		if not shown then category = "All" end
	end
	local entries, n, counts = P.Entries(query, view == "browse" and category or "All")
	local total = 0
	for c, k in pairs(counts) do if c ~= "Favorites" then total = total + k end end
	W.ShellNav(win, navItems(counts, total), view == "browse" and category or nil, function(key)
		if key == P.IMPORT then UI.Import.Show() else P.SetCategory(key) end
	end)
	local tabsList = {}
	for i, v in ipairs(VIEWS) do tabsList[i] = { key = v, label = VIEW_LABEL[v] } end
	W.ShellTabs(win, tabsList, view, function(key) P.SetView(key) end)

	local byId = headersById()
	local tabs, active = tabsInfo()
	local openIndex = {}
	for i, t in ipairs(tabs or {}) do openIndex[t.guideId] = i end


	local title, subtitle
	if view == "browse" then
		title = query ~= "" and L["Search"] or (category == "All" and L["All guides"] or bucketLabel(category))
		if query ~= "" then
			subtitle = n == 1 and string.format(L["1 result for \226\128\156%s\226\128\157"], query)
				or string.format(L["%d results for \226\128\156%s\226\128\157"], n, query)
		else
			local parts = { n == 1 and L["1 guide"] or string.format(L["%d guides"], n) }
			local mine = UI.PlayerFaction()
			if mine then table.insert(parts, 1, ns.FactionName(mine)) end
			local open = tabs and #tabs or 0
			if open > 0 then parts[#parts + 1] = string.format(L["%d open"], open) end
			subtitle = table.concat(parts, DOT)
		end
	elseif view == "home" then


		title = L["Guides"]
		local player, parts = playerInfo(), {}
		local mine = UI.PlayerFaction()
		if player and player.level then
			parts[1] = mine and string.format(L["Level %d %s"], player.level, ns.FactionName(mine)) or string.format(L["Level %d"], player.level)
		end
		local open = tabs and #tabs or 0
		if open > 0 then
			parts[#parts + 1] = string.format(L["%d open"], open)
		elseif #P.Recent() == 0 then
			parts[#parts + 1] = L["pick your first guide"]
		end
		subtitle = table.concat(parts, DOT)
	else
		title = VIEW_LABEL[view]
		if view == "current" then
			subtitle = L["The guides open in your tabs."]
		else
			subtitle = L["The tabs you closed and the last guides you loaded."]
		end
	end
	if newTabMode then subtitle = L["Pick a guide to open in a new tab."] end
	W.ShellTitle(win, title, subtitle)

	local width = MID_W - ROW_X * 2
	if not shownSugg then
		local sugg, why = suggestions(byId, tabs, openIndex)
		shownSugg = { sugg = sugg, why = why }
	end
	local sugg, why = shownSugg.sugg, shownSugg.why
	playNext = playNextOf(sugg, why, openIndex)
	playDrawn = false
	local y, nf, ng, nc = 8, 0, 0, 0
	visibleIds = {}

	local function folder(text, count, id, mark)
		nf = nf + 1
		local f = folderRow(nf)
		paintFolder(f, text, count, id, nil, mark)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X, -y)
		f:SetWidth(width)
		f:Show()
		y = y + FOLDER_H + 4
	end

	local function tabNote(id, withPct)
		local i = openIndex[id]
		if not i then return nil end
		if not withPct then return string.format(L["Tab %d"], i) end
		local t = tabs[i]
		local tot = t.total or t.stepCount or 0
		local pct = tot > 0 and floor((t.done or 0) / tot * 100 + 0.5) or 0
		return string.format(L["Tab %d  \194\183  %d%%"], i, pct)
	end
	local function row(g, note, shownTitle)
		ng = ng + 1
		local r = guideRow(ng)
		paintRow(r, g, note, width, shownTitle, nil, playNext ~= nil and playNext.guide.id == g.id)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X, -y)
		r:Show()
		y = y + ROW_H
		visibleIds[#visibleIds + 1] = g.id
	end
	local empty, turnOn


	if UI.HideLookupRows then UI.HideLookupRows(win.Body) end
	if view == "browse" then

		local folds = query == ""
		local lastFolder = false

		local sugFolder
		if playNext then
			for _, e in ipairs(entries) do
				if e.kind == "guide" and e.guide.id == playNext.guide.id then sugFolder = e.folder end
			end
			if sugFolder and folds then y = layoutPlayNext(ROW_X, y, width) + 10 end
		end
		for _, e in ipairs(entries) do
			if e.kind == "folder" then
				if lastFolder then y = y + 10 end
				folder(e.text, e.count, folds and e.id or nil, e == sugFolder and folds and P.IsCollapsed(e.id))
				lastFolder = true
			elseif not (folds and P.IsCollapsed(e.folder.id)) then
				row(e.guide, tabNote(e.guide.id), e.title)
			end
		end

		if query ~= "" and UI.LookupRows then
			y = UI.LookupRows(win.Body, y, query, width, ROW_X)

			local codex = UI.LookupTotal and UI.LookupTotal() or 0
			if codex > 0 and not newTabMode then
				W.ShellTitle(win, title, string.format(L["%s  \194\183  %d in the Codex for \226\128\156%s\226\128\157"],
					n == 1 and L["1 guide"] or string.format(L["%d guides"], n), codex, query))
			end
		end
		if n == 0 and not (query ~= "" and UI.LookupCount and UI.LookupCount() > 0) then
			if #(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) == 0 then
				local Pk = UI.Packs
				if Pk and Pk.OwnGuidesOff() then
					empty = L["No guides: Nolvus Guides is installed but unticked in the game's AddOns list."]
					turnOn = true
				elseif Pk and Pk.OursSwitchedOff() then
					empty = L["No guides shown: Nolvus's own guides are switched off. Turn them on under Settings, Community guides (/nolvusquests packs)."]
				elseif Pk and Pk.AnySwitchedOff() then
					empty = L["No guides shown: the community addons are switched off. Turn one on under Settings, Community guides (/nolvusquests packs)."]
				else
					empty = L["No guides installed. Enable Nolvus Guides or a community addon in the AddOns list on the character screen, then reload."]
				end
			elseif query ~= "" then
				empty = string.format(L["No guides match \226\128\156%s\226\128\157."], query)
			elseif category == "Favorites" then
				empty = L["No favourites yet. Select a guide and click its star."]
			elseif category ~= "All" then
				empty = string.format(L["No %s guides for this faction."], bucketLabel(category))
			else
				empty = L["No guides for this faction."]
			end
		end
	elseif view == "home" then
		y, nf, ng, nc = renderHome(tabs, active, byId, openIndex, counts, width, sugg, why)
	elseif view == "current" then
		if tabs and #tabs > 0 then
			folder(L["Open tabs"], #tabs)
			local open = {}
			for _, t in ipairs(tabs) do open[#open + 1] = byId[t.guideId] end
			local shown = P.Titles(open)
			for _, g in ipairs(open) do row(g, tabNote(g.id, true), shown[g]) end
		else
			empty = L["No guide is open. Load one and it shows up here."]
		end
	else



		local E, shut, listed, player = ns.Engine, {}, {}, playerInfo()
		for _, c in ipairs(E and E.ClosedTabs and E.ClosedTabs() or {}) do
			local g = byId[c.guideId]
			if g and ownSide(g, player) then
				shut[#shut + 1] = g
				listed[g.id] = true
			end
		end
		if #shut > 0 then
			folder(L["Recently closed"], #shut)
			local shown = P.Titles(shut)
			for _, g in ipairs(shut) do row(g, nil, shown[g]) end
		end
		local recent = {}
		for _, id in ipairs(P.Recent()) do
			local g = byId[id]
			if g and not listed[id] and ownSide(g, player) then recent[#recent + 1] = g end
		end
		if #recent > 0 then
			if #shut > 0 then y = y + 10 end
			folder(L["Recently loaded"], #recent)
			local shown = P.Titles(recent)
			for _, g in ipairs(recent) do row(g, tabNote(g.id), shown[g]) end
		elseif #shut == 0 then
			empty = L["Guides you load show up here."]
		end
	end
	if view ~= "home" then
		if hero then hero:Hide() end
		for _, b in ipairs(actPool) do b:Hide() end
		win.CardsMore:Hide()
	end
	if playCard and not playDrawn then playCard:Hide() end
	for i = ng + 1, #rowPool do rowPool[i]:Hide() end
	for i = nf + 1, #folderPool do folderPool[i]:Hide() end
	if empty then

		if #(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) > 0 then empty = empty .. "\n\n" .. loadHint() end
		win.Empty:SetText(empty)
		win.Empty:ClearAllPoints()
		win.Empty:SetPoint("TOPLEFT", win.Body, "TOPLEFT", SH.pad, -(y + 16))
		win.Empty:Show()
		y = y + 16 + win.Empty:GetStringHeight()
	else
		win.Empty:Hide()
	end

	if turnOn then
		W.SetButtonText(win.TurnOn, L["Turn on Nolvus Guides and reload"])
		win.TurnOn:ClearAllPoints()
		win.TurnOn:SetPoint("TOPLEFT", win.Body, "TOPLEFT", SH.pad, -(y + 12))
		win.TurnOn:Show()
		y = y + 12 + win.TurnOn:GetHeight()
	else
		win.TurnOn:Hide()
	end
	W.ShellWatermark(win, empty ~= nil)
	W.ShellBody(win, y + (view == "home" and SECTION_GAP or 16))
	renderDetails(byId, tabs, active)
	P.shown = { view = view, guides = ng, folders = nf, cards = nc }
end


function P.Redraw()
	if not (win and win:IsShown()) then return end
	if loading then
		loading = "owed"
		return
	end
	renderPlayer = nil
	renderPlayer = playerInfo() or false
	render()
	renderPlayer = nil
end

function P.Render()

	if win then win.psDrawQueued = nil end
	shownSugg = nil
	P.Redraw()
end



local function selectFirstResult()
	local sel = P.Selected()
	for _, id in ipairs(visibleIds) do if id == sel then return end end
	if visibleIds[1] then P.Select(visibleIds[1]) end
end

function P.SetView(v)
	view = v or "home"
	section = nil

	if view == "home" then homeSel = nil end
	if view ~= "browse" and query ~= "" then
		query = ""
		if win then win.Search:SetText("") end
	end
	if win and win:IsShown() then
		W.ScrollTo(win.Scroll, 0)
		P.Redraw()
	end
end

function P.View() return view end

function P.SetCategory(c)
	category = c or "All"
	P.SetView("browse")
end

function P.Category() return category end
function P.IsNewTabMode() return newTabMode end


local function step(delta)
	if #visibleIds == 0 then return end
	local sel, at = P.Selected(), nil
	for i, id in ipairs(visibleIds) do if id == sel then at = i end end
	at = at and min(#visibleIds, max(1, at + delta)) or 1
	P.Select(visibleIds[at])
end
P.Step = step





local function onSearch(text)
	text = text or ""
	if questContext and text ~= questContext.query then questContext = nil end
	if text == query then return end


	local s = activeSection()
	if s and s.search then
		query = text
		s.search(text)
		return
	end
	if s and text ~= "" then section = nil end


	if query == "" and text ~= "" then category = "All" end
	query = text
	if not (win and win:IsShown()) then return end
	if query ~= "" then view = "browse" end
	W.ScrollTo(win.Scroll, 0)
	P.Redraw()
	if query ~= "" then selectFirstResult() end
end

local function build()
	readSizes()
	win = W.Shell("NolvusQuestsPicker", {
		width = WIN_W, height = WIN_H, sidebar = SIDE_W,
		rail = true, title = L["Guides"], scalePath = "ui.pickerScale", scaleButton = true, scaleLabel = L["Guides scale"],
		scaleTip = L["The guides window only. Click to pick a size; right-click to reset."], searchPlaceholder = HUB_SEARCH,
		onSearch = onSearch,
	})
	P.frame = win
	UI.Report.SidebarLink(win)


	UI.Thanks.HeaderLink(win)




	win.psPlaceScale = function(t, away)
		if not details then return end
		details.psScaleHere = away
		if away then
			local over = details.Art.Over
			if t:GetParent() ~= over then t:SetParent(over) end
			t:ClearAllPoints()
			t:SetPoint("RIGHT", details.Star, "LEFT", -4, 0)
			t:SetFrameLevel(details.Scrim:GetFrameLevel() + 2)
		end
		details.FitScrim()
	end
	P.search = win.Search
	P.scroll = win.Scroll
	local main = win.Main



	win.Search:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		local s = activeSection()
		if s and s.enter then s.enter() elseif not s then P.LoadSelected() end
	end)
	win.Search:SetScript("OnArrowPressed", function(_, key)
		local d = key == "UP" and -1 or (key == "DOWN" and 1 or nil)
		if not d then return end
		local s = activeSection()
		if s and s.step then s.step(d) elseif not s then step(d) end
	end)



	win.Header:ClearAllPoints()
	win.Header:SetPoint("TOPLEFT", main, "TOPLEFT", 0, 0)
	win.Header:SetPoint("TOPRIGHT", main, "TOPRIGHT", -DETAIL_W, 0)
	win.Band:SetTexCoord(Theme.BandCoords(MID_W, SH.header))
	win.BodyWidth = MID_W - SH.pad * 2
	win.Empty = W.Text(win.Body, "note", "textMuted")
	win.Empty:SetWordWrap(true)
	win.Empty:SetJustifyV("TOP")
	win.Empty:SetWidth(win.BodyWidth)
	win.Empty:Hide()
	win.TurnOn = W.Button(win.Body, "", function()
		if UI.Packs then UI.Packs.TurnOnOwnGuides() end
	end, { primary = true })
	win.TurnOn:Hide()

	win.CardsMore = W.Button(win.Body, "", function()
		allCards = not allCards
		P.Render()
	end, { ghost = true, height = 24 })
	win.CardsMore.psTight = true
	win.CardsMore:Hide()



	win.Footer:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", -DETAIL_W, 0)
	W.ShellFooter(win, nil, nil)

	buildDetails()
	win:HookScript("OnShow", function() P.Render() end)



	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(win, {
			initial = function(rows)



				local first, header, card, play
				for i, w in ipairs(rows) do
					if ns.Gamepad.Within(w, win.Main) and w.psKey == nil and w ~= win.ThanksLink then
						if w == hero and not card then card = i end
						if w.psPlayNext then play = i end
					end
				end
				if view == "home" and (card or play) then return card or play end
				for i, w in ipairs(rows) do
					if ns.Gamepad.Within(w, win.Main) and w.psKey == nil and w ~= win.ThanksLink then
						if w.psGuide and w.psGuide.id == P.Selected() then return i end
						if w.psFolder then header = header or i else first = first or i end
					end
				end
				return first or header
			end,
			prevTab = function() P.StepSection(-1) end,
			nextTab = function() P.StepSection(1) end,
			tabsLabel = L["Sections"],

			close = false,


			x = function(w)
				if w and w.psPadX then return w.psPadX(w) end
				if w and w.psPlayNext then return playNextStart() end
				if w and w.psGuide and w.psGuide.id then
					P.Select(w.psGuide.id)
					P.LoadSelected()
				end
			end,
			xLabel = function(w)
				if w and w.psPadXLabel then return w.psPadXLabel(w) end
				return w.psPlayNext and L["Start"] or (w.psGuide and L["Load guide"] or nil)
			end,
			reset = function(w)
				if not (w and w.psCard) then return false end
				closeCard(w)
				return true
			end,
			resetLabel = function(w) return w and w.psCard and L["Close tab"] or nil end,
		})
	end
end


function UI.ShowPicker(opts)
	if not win then build() end
	newTabMode = type(opts) == "table" and opts.newTab and true or false


	local byId = headersById()
	local sel = uiState().pickerSelected

	if not win:IsShown() then homeSel = nil end
	if not (sel and byId[sel] and ownSide(byId[sel])) then
		sel = nil
		local tabs, active = tabsInfo()
		if tabs and active and tabs[active] then sel = tabs[active].guideId end
		local G = ns.Guides
		if not sel and G and G.Suggest then sel = G.Suggest() end
		uiState().pickerSelected = sel and byId[sel] and sel or nil
	end

	if not win:IsShown() then
		local tabs, active = tabsInfo()
		local open = tabs and active and tabs[active] and tabs[active].guideId
		if open then P.SetCollapsed(P.FolderOf(open), false) end
	end

	if win:IsShown() then
		P.Render()
	else
		win:Show()
	end
end



W.OnFontChanged(function()
	if win and win:IsShown() then P.Render() end
end)


function P.SetQuery(text)
	if not win then build() end
	win.Search:SetText(text or "")
	onSearch(text or "")
end


function P.ShowQuest(id)
	id = ns.Compat.Readable(id)
	if type(id) ~= "number" or id <= 0 or id >= math.huge or id % 1 ~= 0 then return false end
	UI.ShowPicker()
	P.ShowSection("Guides")
	P.SetCategory("All")
	local name = UI.QuestTitle(id) or (ns.Names and ns.Names.Quest(id))
	questContext = { id = id, query = name or tostring(id), steps = {} }
	P.SetQuery(questContext.query)
	P.Render()
	if #visibleIds == 0 then P.Select(nil) else selectFirstResult() end
	win.Search:SetFocus()
	return true
end







ns.On("GUIDE_CHANGED", function(id)
	remember(id)
	if not (win and win:IsShown()) then return P.Render() end
	if win.psDrawQueued then return end
	win.psDrawQueued = true
	ns.After(0, function()
		if win.psDrawQueued then P.Render() end
	end)
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "ui.pickerCollapsed" or path == "" or path == "ui" then P.Render() end
end)
local function guidesChanged()
	factCache = {}
	if questContext then questContext.steps = {} end
	P.Render()
end
ns.On("GUIDES_REGISTERED", guidesChanged)
ns.On("PACKS_CHANGED", guidesChanged)
ns.On("TABS_CHANGED", function() P.Render() end)
