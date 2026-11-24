local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min, type, ipairs, pairs = math.floor, math.max, math.min, type, ipairs, pairs
local ZoneArt = UI.ZoneArt
local readable = ns.Compat.Readable

local SH = W.SHELL
local WIN_W = 1120
local DETAIL_W = 372
local MAIN_W = WIN_W - SH.sidebar - 2
local MID_W = MAIN_W - DETAIL_W

local SIDE_W = SH.sidebar

local SIDE_MIN = 264
local function readSizes()
	local side = Theme.Metric("pickerSidebar", SH.sidebar)
	-- FlareUI's list is 200 wide: no minimum under the game-kit window
	local extra = Theme.SkinKey() == "citadel" and 0 or max(0, SIDE_MIN - side)
	WIN_W = Theme.Metric("pickerW", 1120) + extra
	DETAIL_W = Theme.Metric("pickerDetail", 372)
	SIDE_W = side + extra
	MAIN_W = WIN_W - SIDE_W - 2
	MID_W = MAIN_W - DETAIL_W
end

local FS = ns.Theme.FLARE   -- FlareUI's style sheet (Theme.lua)
-- the list 10 px in from the page box (INNER), each row's controls 6 px in from its right (P.1269)
local ROW_X = FS.INNER
local TEXT_X = FS.ROW_BOX_R
local ROW_H, FOLDER_H, CARD_H, CARD_GAP = 28, FS.SECTION_H, 78, FS.SEC_GAP
local CARD_MIN_W = 220
-- FlareUI rows with a line under the name (its crumb rows: ROW_H + 12) and its 4 px ROW_GAP
local LIST_H, LIST_GAP = FS.ROW_H + 12, FS.ROW_GAP
-- one column of action buttons: one width for Continue and Load guide, one right edge for the
-- list and the Continue cards (the cards' close cross sits in the 16 px beside it), centred on the row
local ACT_R = TEXT_X + 16 + TEXT_X
local ACT_W
local function actionWidth(b)
	if not ACT_W then
		local w = 0
		for _, t in ipairs({ L["Continue"], L["Load guide"] }) do
			b.psFixedWidth = nil
			W.SetButtonText(b, t)
			w = max(w, b:GetWidth() or 0)
		end
		ACT_W = math.ceil(w)
	end
	return ACT_W
end
-- the line under a guide's name: its tab as a small pill right after the name, then the percent
local function placeTitleLine(r, room, tabI, pct)
	local x = 0
	if tabI then
		x = x + W.SetChip(r.TabPill, string.format(L["Tab %d"], tabI)) + 8
	else
		r.TabPill:Hide()
	end
	if pct then
		r.Pct:SetText(pct .. "%")
		r.Pct:Show()
		x = x + floor((r.Pct:GetStringWidth() or 0) + 1) + 8
	else
		r.Pct:SetText("")
		r.Pct:Hide()
	end
	r.Title:SetWidth(0)
	r.Title:SetWidth(max(40, min(room - x, floor(r.Title:GetStringWidth() + 1))))
	r.TabPill:ClearAllPoints()
	r.TabPill:SetPoint("LEFT", r.Title, "RIGHT", 8, 0)
	r.Pct:ClearAllPoints()
	if tabI then r.Pct:SetPoint("LEFT", r.TabPill, "RIGHT", 8, 0) else r.Pct:SetPoint("LEFT", r.Title, "RIGHT", 8, 0) end
end
local ART_H = SH.top
local DETAIL_HEAD = 52
local DPAD = SH.side
local FACT_W, FACT_GAP = 84, 10
local RECENT_MAX = 10
local SUGGEST_MAX = 5
local DOT = "  \194\183  "
local ARROW, ELLIPSIS = " \226\128\186 ", "\226\128\166"

local P = {}
UI.Picker = P
P.SIDE_MIN = SIDE_MIN
P.ReadSizes = function() readSizes(); return SIDE_W, WIN_W, MID_W end
P.RECENT_MAX = RECENT_MAX

local win, details
local factCache = {}
local folderPool, rowPool, cardPool, segButtons = {}, {}, {}, {}
local query = ""
local questContext
local category = "All"
local view = "home"
local newTabMode = false
local visibleIds = {}
local allCards = false

local FACTIONS = { "Alliance", "Horde", "All" }
local VIEWS = { "home", "browse", "current", "recent" }
local VIEW_LABEL = { home = L["Home"], browse = L["Browse"], current = L["Current"], recent = L["Recent"] }

local CATEGORIES = { "Leveling", "Class", "Professions", "Reputation", "Dungeons", "Events", "Gold", "Exploration", "Legacy", "Collectibles", "Miscellaneous" }
P.CATEGORIES = CATEGORIES
local CATEGORY_RANK = {}
for i, c in ipairs(CATEGORIES) do CATEGORY_RANK[c] = i end
local CATEGORY_ICON = {
	Leveling = "icon-level", Class = "icon-train", Professions = "icon-craft", Reputation = "icon-rep", Exploration = "icon-explore",
	Legacy = "icon-achieve", Collectibles = "icon-collect", Miscellaneous = "icon-treasure", Favorites = "star",
	Dungeons = "icon-dungeon", Events = "flag", Gold = "qol-coin",
}
P.CATEGORY_ICON = CATEGORY_ICON

-- the game's own icons (Interface\Icons) for the list, as the game's windows show them
local GI = "Interface\\Icons\\"
local SECTION_GAME_ICON = {
	Guides = "INV_Misc_Book_08", Lookup = "INV_Misc_Spyglass_02", PetsMounts = "Ability_Mount_RidingHorse",
	ArmourSets = "INV_Chest_Plate06", Dungeons = "INV_Misc_Key_10", Talents = "INV_Misc_Book_06",
	Rares = "INV_Misc_Head_Dragon_01", Events = "INV_Misc_Ticket_Darkmoon_01", Characters = "INV_Misc_Head_Human_01",
	Plugins = "INV_Gizmo_01", Studio = "INV_Feather_07", Import = "INV_Letter_03",
}
local CATEGORY_GAME_ICON = {
	All = "INV_Misc_Book_09", Leveling = "Spell_Holy_SurgeOfLight", Class = "INV_Misc_Book_11", Professions = "Trade_BlackSmithing",
	Reputation = "INV_Misc_Token_ArgentDawn3", Exploration = "INV_Misc_Map02", Legacy = "INV_Misc_StoneTablet_05",
	Collectibles = "INV_Box_01", Miscellaneous = "INV_Misc_Bag_10", Favorites = "INV_Misc_Gem_Pearl_05",
	Dungeons = "INV_Misc_Key_10", Events = "INV_Misc_Ticket_Darkmoon_01", Gold = "INV_Misc_Coin_02",
	Community = "INV_Banner_02",
}
function P.SectionGameIcon(key)
	local n = SECTION_GAME_ICON[key]
	return GI .. (n or "INV_Misc_Gear_01")
end
local function categoryGameIcon(key)
	local n = CATEGORY_GAME_ICON[key]
	return n and (GI .. n) or nil
end

local categoryOf = UI.Category

local PACK = "pack:"

local function packOf(g)
	local id = g and g.pack
	if id == nil or id == "guides" then return nil end
	local G = ns.Guides
	local r = G and G.Pack and G.Pack(id)
	if r and not r.internal then return r end
	return nil
end
P.PackOf = packOf

local COMM = "c:"
local COMM_ALL = COMM .. "All"
local PLUGINS = "plugins:"
P.COMM, P.COMM_ALL, P.PLUGINS = COMM, COMM_ALL, PLUGINS
local NOLVUS_CATS = { "Leveling", "Class", "Reputation", "Dungeons", "Events", "Gold", "Exploration", "Legacy", "Collectibles", "Miscellaneous", "Professions" }
local COMMUNITY_CATS = { "Leveling", "Class", "Reputation", "Exploration", "Legacy", "Collectibles", "Miscellaneous" }
P.NOLVUS_CATS, P.COMMUNITY_CATS = NOLVUS_CATS, COMMUNITY_CATS
local COMMUNITY_CAT = {}
for _, c in ipairs(COMMUNITY_CATS) do COMMUNITY_CAT[c] = true end

local function isCommunity(g)
	if not packOf(g) then return false end
	local S = ns.Studio
	if S and S.IsMine and S.IsMine(g.id) then return false end
	return true
end
P.IsCommunity = isCommunity

local function bucketOf(g)
	local c = categoryOf(g)
	if isCommunity(g) then return COMM .. (COMMUNITY_CAT[c] and c or "Miscellaneous") end
	return c
end
P.BucketOf = bucketOf

local function packOfKey(key)
	if type(key) ~= "string" or key:sub(1, #PACK) ~= PACK then return nil end
	local G = ns.Guides
	return G and G.Pack and G.Pack(key:sub(#PACK + 1)) or nil
end

local function us(oldKey, en)
	local t = rawget(L, oldKey)
	if type(t) == "string" and t ~= oldKey then return t end
	return L[en]
end
local FAVORITES = us("Favourites", "Favorites")
P.FAVORITES = FAVORITES

local function bucketLabel(key)
	if key == "Favorites" then return FAVORITES end
	if key == "All" then return L["Nolvus Guides"] end
	if key == COMM_ALL then return L["Community Guides"] end
	if type(key) == "string" and key:sub(1, #COMM) == COMM then return L[key:sub(#COMM + 1)] end
	local r = packOfKey(key)
	return r and (r.title or r.id) or L[key]
end

local function categoryLess(a, b)
	local ra, rb = CATEGORY_RANK[a] or 100, CATEGORY_RANK[b] or 100
	if ra ~= rb then return ra < rb end
	return a < b
end

local function factionFilter()
	local f = ns.Get("ui.pickerFaction")
	if f == "auto" or f == nil then f = UI.PlayerFaction() or "All" end
	return f
end

---------------------------------------------------------------------------
-- Character state: recent guides, favourites, the last selection
---------------------------------------------------------------------------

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

---------------------------------------------------------------------------
-- Model: the browse list, grouped into folders
---------------------------------------------------------------------------

local function haystack(g)
	local c = categoryOf(g)
	local parts = { g.title or "", g.zoneName or "", c, L[c], g.id or "", g.folder or "" }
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
	for i, step in ipairs(full.steps or {}) do
		if applies(step.only) then
			for _, goal in ipairs(step.goals or {}) do
				if goal.quest == questContext.id and applies(goal.only) then
					found[#found + 1] = { index = i, step = step }
					break
				end
			end
		end
	end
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
	local lv = g.minLevel or 1
	if lv < 30 then return 1, 30 end
	local lo = floor(lv / 10) * 10
	return lo, lo + 10
end
P.Band = band

local FACTION_ORDER = { Alliance = 1, Horde = 2 }

local function folderOf(g, mine)
	local c = categoryOf(g)
	if type(g.folder) == "string" and g.folder ~= "" then
		return g.folder, string.format("%02d", CATEGORY_RANK[c] or 99) .. c .. "/" .. g.folder
	end
	if c == "Leveling" then
		local lo, hi = band(g)
		local f = g.faction
		local rank = f == nil and 3 or (f == mine and 0 or (FACTION_ORDER[f] or 4))
		local label = (f and ns.FactionName(f) or L["Leveling"]) .. " " .. UI.LevelRange(lo, hi)
		return label, string.format("%02d%d%03d", CATEGORY_RANK.Leveling, rank, lo)
	end
	return L[c], string.format("%02d", CATEGORY_RANK[c] or 99) .. c
end

local function rankOfFaction(f, mine)
	if f == nil then return 3 end
	if f == mine then return 0 end
	return FACTION_ORDER[f] or 4
end

function P.Entries(filter, q, cat)
	local G, C = ns.Guides, ns.Compat
	local list = G and G.List and G.List() or {}
	q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	cat = cat or "All"
	local mine = UI.PlayerFaction()
	local player
	if filter == mine and G and G.GuideMatches and C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" then player = info end
	end
	local favs = uiState().favoriteGuides
	local counts, picked, other = { Favorites = 0 }, {}, {}
	for _, g in ipairs(list) do
		local hit = matches(g, q)
		if hit and favs[g.id] then
			counts.Favorites = counts.Favorites + 1
			if cat == "Favorites" then picked[#picked + 1] = g end
		end
		local okFaction = filter == "All" or g.faction == nil or g.faction == filter
		if okFaction and player and not G.GuideMatches(g, player) then
			if G.OtherStart and G.OtherStart(g, player) then other[g] = true else okFaction = false end
		end
		if okFaction and hit then
			local c = bucketOf(g)
			counts[c] = (counts[c] or 0) + 1
			local comm = c:sub(1, #COMM) == COMM
			if (cat == "All" and (not comm or q ~= "")) or (cat == COMM_ALL and comm) or c == cat then picked[#picked + 1] = g end
		end
	end
	local key, label = {}, {}
	for _, g in ipairs(picked) do
		if other[g] then
			label[g], key[g] = L["Other starting zones"], string.format("%02d0001~", CATEGORY_RANK.Leveling)
		else
			label[g], key[g] = folderOf(g, mine)
		end
	end
	table.sort(picked, function(a, b)
		if key[a] ~= key[b] then return key[a] < key[b] end
		local fa, fb = rankOfFaction(a.faction, mine), rankOfFaction(b.faction, mine)
		if fa ~= fb then return fa < fb end
		local la, lb = a.minLevel or 0, b.minLevel or 0
		if la ~= lb then return la < lb end
		if a.next == b.id then return true end
		if b.next == a.id then return false end
		if categoryOf(a) == "Leveling" then return (a.id or "") < (b.id or "") end
		return (a.title or "") < (b.title or "")
	end)
	local out, folder = {}, nil
	for _, g in ipairs(picked) do
		if label[g] ~= (folder and folder.text) then
			folder = { kind = "folder", text = label[g], count = 0 }
			out[#out + 1] = folder
		end
		folder.count = folder.count + 1
		out[#out + 1] = { kind = "guide", guide = g }
	end
	return out, #picked, counts
end

---------------------------------------------------------------------------
-- Engine glue
---------------------------------------------------------------------------

local function tabsInfo()
	local E = ns.Engine
	if not (E and E.GetTabs) then return nil, nil end
	local ok, tabs, active = pcall(E.GetTabs)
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

local function guideFacts(g)
	local f = factCache[g.id]
	if f then return f end
	f = { quests = 0, zones = {} }
	local G, C = ns.Guides, ns.Compat
	local full = G and G.Get and G.Get(g.id)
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
	local seen = {}
	for _, step in ipairs(full and type(full.steps) == "table" and full.steps or {}) do
		if applies(step.only) and type(step.goals) == "table" then
			for _, goal in ipairs(step.goals) do
				if applies(goal.only) then
					if goal.t == "accept" then f.quests = f.quests + 1 end
					local name = mapName(goal.map)
					if name and not seen[name] then
						seen[name] = true
						f.zones[#f.zones + 1] = name
					end
				end
			end
		end
	end
	if #f.zones == 0 then f.zones[1] = UI.GuidePlace(g) end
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
		local title = h.title or id
		local lv = UI.LevelRange(h.minLevel, h.maxLevel)
		if lv then
			local suffix = " (" .. lv .. ")"
			if title:sub(-#suffix) ~= suffix then title = title .. suffix end
		end
		return title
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

local function load(id, inNewTab)
	local E = ns.Engine
	if not (E and id) then return end
	if E.OpenTab then
		if not E.OpenTab(id) then
			if ns.IsLoggedIn and ns.IsLoggedIn() then ns.Print(L["Six tabs is the limit. Close one to open another."]) end
			return
		end
	elseif E.SetGuide then
		E.SetGuide(id)
	end
	ns.Set("ui.shown", true)
	if win then win:Hide() end
end
P.Load = load

function P.Selected() return uiState().pickerSelected end

function P.Select(id)
	uiState().pickerSelected = id
	P.Render()
end

function P.LoadSelected()
	local id = P.Selected()
	if not id then return end
	local tabs = tabsInfo()
	local open = false
	for _, t in ipairs(tabs or {}) do if t.guideId == id then open = true end end
	load(id, newTabMode and not open)
end

local FOLLOW_REACH = 2

local function suggestions(byId, tabs, openIndex)
	local G, C = ns.Guides, ns.Compat
	local level
	if C and C.GetPlayerInfo then
		local ok, info = pcall(C.GetPlayerInfo)
		if ok and type(info) == "table" then level = info.level end
	end
	local out, seen = {}, {}
	local function add(id, followUp)
		if #out >= SUGGEST_MAX or not id or seen[id] or not byId[id] then return end
		if followUp and (openIndex[id] or (level and level + FOLLOW_REACH < (byId[id].minLevel or 1))) then return end
		seen[id] = true
		if guideState(id) == "done" then return end
		out[#out + 1] = byId[id]
	end
	for _, id in ipairs(G and G.Suggestions and G.Suggestions() or {}) do add(id) end
	for _, t in ipairs(tabs or {}) do
		local h = byId[t.guideId]
		if h then
			for _, c in ipairs(type(h.nextChoices) == "table" and h.nextChoices or { h.next }) do
				if offered(h.id, c) then add(c, true) end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Middle pane: folders, guide lines, Continue cards
---------------------------------------------------------------------------

-- FlareUI's section box (Settings/Panel.lua SectionHeader 1851-1910, SectionBox 1951-1962, Box 386): the
-- thin bronze-edged box at the section alpha from the heading to the last row; in it the heading, a
-- chevron (down open, right folded) 5 px left of the gold title 24 px in and 8 up, the count at the
-- right where FlareUI keeps Reset, the bronze rule 2 px up. A click on the heading folds the section,
-- remembered per character.
local function foldedSections()
	local u = uiState()
	if type(u.pickerFolded) ~= "table" then u.pickerFolded = {} end
	return u.pickerFolded
end

local function folderRow(i)
	local f = folderPool[i]
	if f then return f end
	f = CreateFrame("Frame", nil, win.Body)
	f:SetFrameLevel(win.Body:GetFrameLevel())
	W.Flare.Box(f, FS.SECTION_BOX_ALPHA)
	local head = CreateFrame("Button", nil, f)
	head:SetHeight(FOLDER_H)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", FS.SEC_X, -FS.SEC_TOP)
	head:SetPoint("TOPRIGHT", f, "TOPRIGHT", -FS.SEC_X, -FS.SEC_TOP)
	f.Head = head
	f.Count = W.Flare.Text(head, "GameFontDisableSmall", "RIGHT")
	f.Count:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", -FS.SECTION_RESET_R, FS.SECTION_RESET_Y + 2)
	f.Text = W.Flare.Text(head, "GameFontNormalLarge")
	f.Text:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", FS.SECTION_TITLE_X, FS.SECTION_TITLE_Y)
	f.Text:SetPoint("RIGHT", f.Count, "LEFT", -FS.SECTION_RESET_R, 0)
	f.Text:SetJustifyH("LEFT")
	f.Text:SetWordWrap(false)
	f.Text:SetTextColor(FS.TITLE_YELLOW[1], FS.TITLE_YELLOW[2], FS.TITLE_YELLOW[3])
	f.Chevron = head:CreateTexture(nil, "OVERLAY")
	f.Chevron:SetSize(FS.SECTION_CHEVRON, FS.SECTION_CHEVRON)
	f.Chevron:SetPoint("RIGHT", f.Text, "LEFT", -FS.SECTION_CHEVRON_GAP, 0)
	f.Rule = W.Flare.Line(head)
	f.Rule:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, FS.SECTION_LINE_Y)
	f.Rule:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, FS.SECTION_LINE_Y)
	-- (no hover light on the heading, as FlareUI's; the click still folds it)
	head:SetScript("OnClick", function(self)
		local key = f.psKey
		if not key then return end
		local folded = foldedSections()
		folded[key] = not folded[key] or nil
		if PlaySound and SOUNDKIT and SOUNDKIT.U_CHAT_SCROLL_BUTTON then PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON) end
		P.Render()
	end)
	f.Folded = foldedSections
	folderPool[i] = f
	return f
end

local function paintFolder(f, folded)
	if not (Theme.KitDraw and Theme.KITS and Theme.KitDraw(f.Chevron, Theme.KITS.citadel,
		folded and "uitools-icon-chevron-right" or "uitools-icon-chevron-down")) then
		f.Chevron:SetTexture(Theme.Media(folded and "chevron-right" or "chevron-down"))
		f.Chevron:SetTexCoord(0, 1, 0, 1)
	end
	f.Chevron:SetSize(FS.SECTION_CHEVRON, FS.SECTION_CHEVRON)
	f.Chevron:SetVertexColor(FS.TITLE_YELLOW[1], FS.TITLE_YELLOW[2], FS.TITLE_YELLOW[3], 1)
	f.Text:SetTextColor(FS.TITLE_YELLOW[1], FS.TITLE_YELLOW[2], FS.TITLE_YELLOW[3])
end
W.FlareFolder = paintFolder

local function rowClick(self, button)
	if self.psGuide then P.Select(self.psGuide.id) end
	if button == "RightButton" and self.psGuide and not self.psIndex then P.RowMenu(self, self.psGuide) end
end

local function rowDoubleClick(self)
	if not self.psGuide then return end
	uiState().pickerSelected = self.psGuide.id
	P.LoadSelected()
end

local function setButtonWidth(b, w)
	b.psFixedWidth = w
	W.SetButtonText(b, b.Label:GetText())
end

local function setPrimary(b, on)
	b.psPrimary = on
	Theme.Repaint(b)
	W.RepaintButton(b)
end


-- FlareUI's rows for the guide list (Settings/Panel.lua NewRowFrame, MIT): no plate at rest, the warm
-- rounded light under the pointer (goldHighlight at 0.26), a steadier one on the selected guide;
-- the guide's round game icon in its bronze ring; white names (gold when selected), grey lines.
local FK = W.Flare
local function flareRowParts(r)
	r.FHover = r:CreateTexture(nil, "BACKGROUND")
	r.FHover:SetAllPoints()
	FK.Rounded(r.FHover, 1, 0.84, 0.50, 0.26)
	r.FHover:Hide()
	r.FSel = r:CreateTexture(nil, "BACKGROUND", nil, -1)
	r.FSel:SetAllPoints()
	FK.Rounded(r.FSel, 1, 0.84, 0.50, 0.34, "Options_List_Active")
	r.FSel:Hide()
	r:HookScript("OnEnter", function(self) self.FHover:Show() end)
	r:HookScript("OnLeave", function(self) if not self:IsMouseOver() then self.FHover:Hide() end end)
	if r.Icon and r.CreateMaskTexture then
		r.FMask = r:CreateMaskTexture()
		r.FMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		r.FMask:SetAllPoints(r.Icon)
		r.Icon:AddMaskTexture(r.FMask)
		r.FRing = r:CreateTexture(nil, "OVERLAY", nil, 1)
		if Theme.KitDraw(r.FRing, Theme.KITS.citadel, "talents-node-circle-gray") then
			r.FRing:SetVertexColor(0.80, 0.60, 0.34, 1)
		end
		r.FRing:SetPoint("CENTER", r.Icon, "CENTER", 0, 0)
	end
end
local function flareRowLook(r, sel, dim, cat)
	r.FSel:SetShown(sel and true or false)
	if r.Ring then r.Ring:Hide() end
	local icon = categoryGameIcon(cat or "All") or categoryGameIcon("All")
	if r.Icon and icon then
		W.Uncolor(r.Icon)
		r.Icon:SetTexture(icon)
		r.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		r.Icon:SetVertexColor(1, 1, 1, 1)
		r.Icon:SetDesaturated(dim and not sel)
		r.Icon:SetSize(24, 24)
		r.Icon:Show()
		if r.FRing then r.FRing:SetSize(26, 26); r.FRing:Show() end
	end
	W.Uncolor(r.Title)
	if sel then r.Title:SetTextColor(1, 0.84, 0.50)
	elseif dim then r.Title:SetTextColor(0.5, 0.5, 0.5)
	else r.Title:SetTextColor(1, 1, 1) end
	if r.Step then W.Uncolor(r.Step); r.Step:SetTextColor(0.72, 0.70, 0.66) end
	if r.Note then W.Uncolor(r.Note); r.Note:SetTextColor(0.5, 0.5, 0.5) end
	if r.Pct then W.Uncolor(r.Pct); r.Pct:SetTextColor(1, 0.82, 0) end
end

local function guideRow(i)
	local r = rowPool[i]
	if r then return r end
	r = CreateFrame("Button", nil, win.Body)
	r:SetHeight(LIST_H)
	r.Ring = W.Tex(r, "OVERLAY", "white", "accent")
	r.Ring:SetWidth(2)
	r.Ring:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Ring:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(24, 24)
	r.Icon:SetPoint("LEFT", r, "LEFT", 10, 0)
	r.Check = W.Tex(r, "ARTWORK", "check", "success")
	r.Check:SetSize(12, 12)
	r.Check:SetPoint("CENTER", r.Icon, "CENTER", 0, 0)
	r.Title = W.Text(r, "body", "text")
	r.Title:SetPoint("TOPLEFT", r, "TOPLEFT", 46, -9)
	r.Note = W.Text(r, "small", "textMuted")
	r.Note:Hide()
	r.TabPill = W.Chip(r)
	r.TabPill:Hide()
	r.Pct = W.Text(r, "small", "textDim")
	r.Group = W.Chip(r)
	r.Group:Hide()
	r.Step = W.Text(r, "small", "textDim")
	r.Step:SetPoint("TOPLEFT", r, "TOPLEFT", 46, -28)
	r.Action = W.Button(r, L["Load guide"], function(self)
		local row = self:GetParent()
		if not row.psGuide then return end
		uiState().pickerSelected = row.psGuide.id
		P.LoadSelected()
	end, { compact = true, primary = true })
	r.Action.psFixedWidth = actionWidth(r.Action)
	r.Action:SetPoint("RIGHT", r, "RIGHT", -ACT_R, 0)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", rowClick)
	r:SetScript("OnDoubleClick", rowDoubleClick)
	r:SetScript("OnEnter", W.SimpleTip)
	r:SetScript("OnLeave", W.HideTip)
	flareRowParts(r)
	rowPool[i] = r
	return r
end

local CHIP_GAP = 6

local function placeStepChips(row, x0, x1, chips)
	local fs = row.Step
	local reserve = 0
	for i = 1, #chips do
		reserve = reserve + chips[i]:GetWidth() + CHIP_GAP
	end
	fs:SetWidth(0)
	local textW = floor(fs:GetStringWidth() + 1)
	local room = max(0, x1 - x0 - reserve)
	local used = min(textW, room)
	fs:SetWidth(max(1, used))
	local prev, gap = fs, used > 0 and CHIP_GAP or 0
	for i = 1, #chips do
		local c = chips[i]
		c:ClearAllPoints()
		c:SetPoint("LEFT", prev, "RIGHT", gap, 0)
		prev, gap = c, CHIP_GAP
	end
end

local function paintRow(r, g, tabI, pct, width)
	r.psGuide = g
	r.psTip = loadHint()
	local sel = P.Selected() == g.id
	r.Ring:SetShown(sel)
	local done = guideState(g.id) == "done"
	r.Check:SetShown(done)
	r.Icon:SetShown(not done)
	r.Icon:SetTexture(Theme.Media(CATEGORY_ICON[g.category or categoryOf(g)] or "icon-level"))
	W.Color(r.Icon, sel and "accent" or "textDim")
	local E = ns.Engine
	local gate = not done and E and E.StartGate and E.StartGate(g.id)
	r.Title:SetWidth(0)
	r.Title:SetText(g.title or g.id)
	W.Color(r.Title, sel and "text" or ((done or gate) and "textDim" or "text"))
	local group = g.group == true
	if group then W.SetChip(r.Group, L["Group"], "accent") end
	r.Group:SetShown(group)
	local pack = packOf(g)
	local packNote
	if pack and not pack.imported and not (view == "browse" and category == PACK .. pack.id) then
		packNote = pack.title or pack.id
	end
	local tabs, active = tabsInfo()
	local open
	for _, t in ipairs(tabs or {}) do if t.guideId == g.id then open = t end end
	local act = done and L["Load guide"] or (open and L["Continue"] or L["Load guide"])
	W.SetButtonText(r.Action, act)
	setPrimary(r.Action, not done)
	r.Action:SetShown(not newTabMode)
	r.Action.psFixedWidth = actionWidth(r.Action)
	W.SetButtonText(r.Action, act)
	local actW = r.Action:IsShown() and (ACT_W + ACT_R + 10) or TEXT_X
	placeTitleLine(r, width - 46 - actW, tabI, pct)
	local parts = {}
	local lv = UI.LevelRange(g.minLevel, g.maxLevel)
	if lv then parts[#parts + 1] = lv end
	if gate then
		parts[#parts + 1] = gate.level and string.format(L["From level %d"], gate.level) or L["Not available yet"]
	elseif type(g.stepCount) == "number" and g.stepCount > 0 then
		parts[#parts + 1] = g.stepCount == 1 and L["1 Step"] or string.format(L["%d Steps"], g.stepCount)
	end
	if packNote then parts[#parts + 1] = packNote end
	r.Step:SetText(table.concat(parts, DOT))
	local x1 = width - TEXT_X
	if r.Action:IsShown() then x1 = width - ACT_R - ACT_W - 8 end
	placeStepChips(r, 46, x1, group and { r.Group } or {})
	r:SetWidth(width)
	flareRowLook(r, sel, done or gate, g.category or categoryOf(g))
	r.Check:Hide()
end

local function closeCard(c)
	local E = ns.Engine
	if E and E.CloseTab and c.psIndex then E.CloseTab(c.psIndex) end
end

local function cardMenu(c)
	local E = ns.Engine
	local i = c.psIndex
	if not (E and E.CloseTab and i) then return end
	local tabs = tabsInfo() or {}
	W.ShowMenu(c, {
		{ text = L["Close tab"], icon = "close", onClick = function() E.CloseTab(i) end },
		{ text = L["Move left"], icon = "chevron-left", disabled = i <= 1 or not E.MoveTab, onClick = function() E.MoveTab(i, i - 1) end },
		{ text = L["Move right"], icon = "chevron-right", disabled = i >= #tabs or not E.MoveTab, onClick = function() E.MoveTab(i, i + 1) end },
	}, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 })
end

local function cardClick(self, button)
	if button == "RightButton" then return cardMenu(self) end
	rowClick(self)
end

local function cardDoubleClick(self, button)
	if button == nil or button == "LeftButton" then rowDoubleClick(self) end
end

local function cardEnter(self)
	self.Close:SetAlpha(1)
	W.SimpleTip(self)
end

local function cardLeave(self)
	if not self.Close:IsMouseOver() then self.Close:SetAlpha(0) end
	W.HideTip(self)
end

local function card(i)
	local c = cardPool[i]
	if c then return c end
	c = CreateFrame("Button", nil, win.Body)
	c.psCard = true
	c:SetHeight(LIST_H + 10)
	c.Ring = W.Tex(c, "OVERLAY", "white", "accent")
	c.Ring:SetHeight(1)
	c.Ring:SetPoint("LEFT", c, "LEFT", 0, 0)
	c.Ring:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Ring:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	c.Ring:SetWidth(2)
	c.Icon = c:CreateTexture(nil, "ARTWORK")
	c.Icon:SetSize(24, 24)
	c.Icon:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -9)
	c.Title = W.Text(c, "body", "text")
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", 46, -10)
	c.Note = W.Text(c, "small", "textMuted")
	c.Note:SetJustifyH("RIGHT")
	c.Close = W.IconButton(c, "close", 16, L["Close tab"], function(self) closeCard(self:GetParent()) end, 9)
	c.Close:SetPoint("RIGHT", c, "RIGHT", -TEXT_X, 0)
	c.Close:SetAlpha(0)
	c.Close.psOnEnter = function(b) b:SetAlpha(1) end
	c.Close.psOnLeave = function(b) if not b:GetParent():IsMouseOver() then b:SetAlpha(0) end end
	c.Action = W.Button(c, L["Continue"], function(self)
		local row = self:GetParent()
		if not row.psGuide then return end
		uiState().pickerSelected = row.psGuide.id
		P.LoadSelected()
	end, { compact = true, primary = true })
	c.Action.psFixedWidth = actionWidth(c.Action)
	c.Action:SetPoint("RIGHT", c, "RIGHT", -ACT_R, 0)
	c.Note:Hide()
	c.TabPill = W.Chip(c)
	c.TabPill:Hide()
	c.Group = W.Chip(c)
	c.Group:Hide()
	c.Step = W.Text(c, "small", "textDim")
	c.Step:SetPoint("TOPLEFT", c, "TOPLEFT", 46, -30)
	c.Pct = W.Text(c, "small", "textDim")
	c.Line = W.ProgressLine(c, 2)
	c.Line:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 46, 8)
	c.Line:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -TEXT_X, 8)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c:SetScript("OnClick", cardClick)
	c:SetScript("OnDoubleClick", cardDoubleClick)
	c:SetScript("OnEnter", cardEnter)
	c:SetScript("OnLeave", cardLeave)
	flareRowParts(c)
	cardPool[i] = c
	return c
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

local function layoutCards(tabs, active, byId, y)
	local x0 = ROW_X + FS.SEC_X
	local preview = 4
	local rowH = LIST_H + 10
	local cw = MID_W - ROW_X * 2 - FS.SEC_X * 2
	local order = cardOrder(tabs, active)
	local shown = allCards and #order or min(#order, preview)
	for n = 1, shown do
		local i = order[n]
		local t = tabs[i]
		local c = card(n)
		c.psIndex = i
		c.psGuide = byId[t.guideId] or { id = t.guideId, title = t.title }
		c.psTip = loadHint()
		c.psTipLines = { { L["Right-click for tab options"], Theme.Accent() } }
		local sel = P.Selected() == t.guideId
		c.Ring:SetShown(sel)
		c.Icon:SetTexture(Theme.Media(CATEGORY_ICON[t.category] or "icon-level"))
		W.Color(c.Icon, i == active and "accent" or "textDim")
		c.Title:SetText(t.title or t.guideId)
		local total = t.total or t.stepCount or 0
		if t.complete then
			c.Step:SetText(ns.LC("guide status", "Completed"))
		elseif t.stepIndex then
			c.Step:SetText(string.format(L["Step %d of %d"], t.stepNumber or t.stepIndex, t.stepTotal or t.stepCount or 0))
		else
			c.Step:SetText("")
		end
		local frac = total > 0 and (t.done or 0) / total or 0
		c.Action.psFixedWidth = actionWidth(c.Action)
		W.SetButtonText(c.Action, L["Continue"])
		setPrimary(c.Action, true)
		c:SetWidth(cw)
		W.SetProgress(c.Line, frac, cw - TEXT_X * 2)
		local group = c.psGuide.group == true
		if group then W.SetChip(c.Group, L["Group"], "accent") end
		c.Group:SetShown(group)
		placeTitleLine(c, cw - 46 - (ACT_W + ACT_R + 10), i, floor(frac * 100 + 0.5))
		local x1 = cw - ACT_R - ACT_W - 8
		placeStepChips(c, 46, x1, group and { c.Group } or {})
		flareRowLook(c, sel, false, t.category)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", win.Body, "TOPLEFT", x0, -(y + (n - 1) * (rowH + LIST_GAP)))
		c:Show()
	end
	for n = shown + 1, #cardPool do cardPool[n]:Hide() end
	y = y + shown * (rowH + LIST_GAP)
	local more = win.CardsMore
	if #order > preview then
		W.SetButtonText(more, allCards and L["Show fewer"] or string.format(L["Show all (%d)"], #order))
		more:ClearAllPoints()
		more:SetPoint("TOPLEFT", win.Body, "TOPLEFT", x0, -(y - 4))
		more:Show()
		y = y + more:GetHeight()
	else
		more:Hide()
	end
	return y, shown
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
	f.Label = W.Text(details, "small", "textMuted")
	f.Label:SetWidth(FACT_W - 8)
	f.Label:SetWordWrap(true)
	f.Label:SetJustifyH("LEFT")
	f.Label:SetJustifyV("TOP")
	f.Value = W.Text(details, "note", "text")
	f.Value:SetWidth(DETAIL_W - DPAD * 2 - FACT_W)
	f.Value:SetJustifyH("LEFT")
	f.Value:SetJustifyV("TOP")
	f.Value:SetWordWrap(true)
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
	t = CreateFrame("Button", nil, details)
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

local function paintReward(t, e)
	local C = ns.Compat
	t.psReward = e
	local icon, name, hex
	if e.item then
		W.PrefetchItem(e.item)
		icon = C.ItemIcon and C.ItemIcon(e.item)
		name = ns.Names.Item(e.item) or e.itemName or (L["Item"] .. " " .. e.item)
		local q = (C.GetItemQuality and C.GetItemQuality(e.item)) or e.quality
		hex = q and C.ItemQualityHex and C.ItemQualityHex(q)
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
	local r, g, b = hexRGB(hex or "")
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
		if fs:GetNumLines() <= 2 then return end
	end
end

local COPY_H = 26
local function buildDetails()
	local d = CreateFrame("Frame", nil, win.Main)
	details = d
	P.details = d
	d:SetPoint("TOPRIGHT", win.Content, "TOPRIGHT", 0, 0)
	d:SetPoint("BOTTOMRIGHT", win.Content, "BOTTOMRIGHT", 0, 0)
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
	d.Art:EnableMouse(true)
	d.Art:RegisterForDrag("LeftButton")
	d.Art:SetScript("OnDragStart", function() win:StartMoving() end)
	d.Art:SetScript("OnDragStop", function() win:StopMovingOrSizing() end)
	d.Title = W.Text(d, "display", "text")
	d.Title:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(ART_H + 16))
	d.Title:SetWidth(inner - 32)
	d.Star = W.IconButton(d, "star", 22, us("Add to favourites", "Add to favorites"), function()
		P.ToggleFavorite(P.Selected())
	end, 12)
	d.Star:SetPoint("TOPRIGHT", d, "TOPRIGHT", -DPAD + 2, -(ART_H + 14))
	d.Scrim = W.Pill(d, 1, 1)
	d.Scrim:Hide()

	d.Chips = {}
	d.XP = UI.LevelTip.Chip(d, win)
	d.ProgLabel = W.Text(d, "small", "textDim")
	d.ProgPct = W.Text(d, "number", "textDim")
	d.ProgPct:SetJustifyH("RIGHT")
	d.Prog = W.ProgressLine(d, 2)
	d.Prog:SetWidth(inner)
	d.FactRule = W.Divider(d)
	d.Facts = {}
	d.Rewards = {}
	d.Credits = W.Text(d, "small", "textMuted")
	d.Credits:SetWordWrap(true)
	d.Credits:SetJustifyH("LEFT")
	d.Credits:SetWidth(inner)
	d.Source = W.Text(d, "note", "textDim")
	d.Source:SetWordWrap(true)
	d.Source:SetJustifyH("LEFT")
	d.Source:SetWidth(inner)

	d.Scroll = W.Scroll(d)
	d.Pitch = W.Text(d.Scroll.Child, "note", "textDim")
	d.Pitch:SetWordWrap(true)
	d.Pitch:SetJustifyV("TOP")
	d.Pitch:SetWidth(inner)
	d.Pros, d.Cons = {}, {}

	d.Load = W.Button(d, L["Load guide"], function() load(P.Selected(), false) end, { primary = true, compact = true, height = COPY_H })
	d.NewTab = W.Button(d, L["Open in new tab"], function() load(P.Selected(), true) end, { compact = true, height = COPY_H, icon = "plus" })
	d.NewTab:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD, DPAD)
	d.Load:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD, DPAD)
	d.Copy = W.Button(d, L["Copy to Studio"], function() P.CopyOrEdit(P.Selected()) end, { compact = true, height = COPY_H })
	d.Copy:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", DPAD, DPAD)

	d.EmptyTitle = W.Text(d, "display", "text")
	d.EmptyTitle:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(ART_H + 16))
	d.EmptyTitle:SetText(L["Choose a guide"])
	d.EmptyNote = W.Text(d, "note", "textDim")
	d.EmptyNote:SetWordWrap(true)
	d.EmptyNote:SetJustifyV("TOP")
	d.EmptyNote:SetWidth(inner)
	d.EmptyNote:SetPoint("TOPLEFT", d.EmptyTitle, "BOTTOMLEFT", 0, -10)
	d.EmptyNote:SetText(L["Select a guide to see where it goes, then load it."])
	-- FlareUI's right-hand preview (Settings/Panel.lua): the name in Blizzard's yellow GameFontNormalLarge,
	-- the description in white GameFontHighlight, the small print in grey GameFontDisableSmall
	local FKd = W.Flare
	for _, fs in ipairs({ d.Title, d.EmptyTitle }) do
		W.Uncolor(fs); FKd.SetFont(fs, "GameFontNormalLarge"); fs:SetTextColor(1, 0.82, 0)
	end
	for _, fs in ipairs({ d.Pitch, d.EmptyNote }) do
		W.Uncolor(fs); FKd.SetFont(fs, "GameFontHighlight"); fs:SetTextColor(1, 1, 1)
	end
	for _, fs in ipairs({ d.Credits, d.Source, d.ProgLabel }) do
		W.Uncolor(fs); FKd.SetFont(fs, "GameFontDisableSmall"); fs:SetTextColor(0.5, 0.5, 0.5)
	end
	W.Uncolor(d.ProgPct); FKd.SetFont(d.ProgPct, "GameFontNormalSmall"); d.ProgPct:SetTextColor(1, 0.82, 0)
end

local function skyIndex(id)
	local n = 0
	for i = 1, #id do n = (n * 31 + id:byte(i)) % 997 end
	return n + 1
end

function P.IsBuiltIn(id)
	local S = ns.Studio
	return S and S.IsBuiltIn and S.IsBuiltIn(id) or false
end
function P.CanCopy(id)
	local S = ns.Studio
	if S and S.CanCopy then return S.CanCopy(id) and true or false end
	return P.IsBuiltIn(id)
end
function P.CopyOf(id)
	local S = ns.Studio
	return S and S.CopyOf and S.CopyOf(id) or nil
end
local function draftOf(id)
	local S = ns.Studio
	if not (S and S.Drafts and S.DraftInfo) then return nil end
	for _, d in ipairs(S.Drafts()) do
		local info = S.DraftInfo(d.key)
		if info and info.published == id then return d.key end
	end
	return nil
end
P.DraftOf = draftOf
local function studioUI(load)
	local O = ns.Optional
	if O and O.Studio then return O.Studio(load) end
	return ns.UI and ns.UI.Studio
end
local function hasStudio()
	local O = ns.Optional
	if O and O.HasStudio then return O.HasStudio() end
	return studioUI() ~= nil
end
P.HasStudio = hasStudio
function P.CopyOrEdit(id)
	if not id then return end
	local SV = studioUI(true)
	if not SV then return end
	if P.CanCopy(id) then
		if SV.CopyGuide then SV.CopyGuide(id) end
		return
	end
	local key = draftOf(id)
	if key and SV.OpenDraft then SV.OpenDraft(key) end
end
function P.DeleteCopy(id)
	if P.IsBuiltIn(id) or P.CanCopy(id) then return false end
	local key = draftOf(id)
	local S = ns.Studio
	if not (key and S and S.DeleteDraft) then return false end
	S.DeleteDraft(key)
	return true
end
local BUILTIN_WHY = L["Built-in guide: copy it to edit."]
local COMMUNITY_WHY = L["Community guide: copy it to edit."]
function P.RowMenu(r, g)
	if not g then return end
	local builtin = P.IsBuiltIn(g.id)
	local copyable = P.CanCopy(g.id)
	local key = not copyable and draftOf(g.id) or nil
	local why = builtin and BUILTIN_WHY or copyable and COMMUNITY_WHY or nil
	local items = {
		{ text = L["Open in new tab"], icon = "plus", onClick = function() load(g.id, true) end },
		{ separator = true },
	}
	if hasStudio() then
		items[#items + 1] = { text = L["Copy to Studio"], disabled = not copyable, tip = copyable and L["Makes a copy of your own to edit; the original stays as it is."] or L["Your own guide: edit it in the Studio."],
			onClick = function() P.CopyOrEdit(g.id) end }
		items[#items + 1] = { text = L["Edit in Studio"], disabled = copyable or not key, tip = why, onClick = function() P.CopyOrEdit(g.id) end }
	end
	items[#items + 1] = { text = L["Delete copy..."], disabled = copyable or not key, tip = why, confirm = true, onClick = function()
		if P.DeleteCopy(g.id) and P.Render then P.Render() end
	end }
	W.ShowMenu(r, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 })
end


function P.Credits(g)
	if not g then return nil end
	local G = ns.Guides
	local own = g.pack and G and G.Pack and G.Pack(g.pack) or nil
	local author = type(g.author) == "string" and g.author ~= "" and g.author or (own and own.author)
	local pack = packOf(g)
	local parts = {}

	if pack then
		if not pack.imported then parts[#parts + 1] = (pack.title or pack.id) .. (pack.version and (" " .. pack.version) or "") end
		local license = pack.license or (pack.imported and type(g.license) == "string" and g.license or nil)
		if license then parts[#parts + 1] = license end
	end
	if #parts == 0 then return nil end
	return table.concat(parts, DOT), pack and pack.source or nil
end

local function renderDetails(byId, tabs, active)
	local d = details
	local inner = DETAIL_W - DPAD * 2
	local id = P.Selected()
	local g = id and byId[id]
	local E = ns.Engine
	local parts = { d.Star, d.Title, d.ProgLabel, d.ProgPct, d.Prog, d.FactRule, d.Scroll, d.Load, d.NewTab, d.Credits, d.Source, d.Copy }
	if not g then
		d.psArt = ZoneArt.Paint(d.Art, nil, nil, nil, 1)
		d.Art:Show()
		for _, p in ipairs(parts) do p:Hide() end
		for _, c in ipairs(d.Chips) do c:Hide() end
		UI.LevelTip.Set(d.XP, nil)
		for _, f in ipairs(d.Facts) do
			f.Label:Hide()
			f.Value:Hide()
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
	d.Art:Show()
	local fav = P.IsFavorite(g.id)
	W.SetIconState(d.Star, fav)
	d.Star.psTip = fav and us("Remove from favourites", "Remove from favorites") or us("Add to favourites", "Add to favorites")
	d.Title:SetText(g.title or g.id)
	d.Title:ClearAllPoints()
	d.Title:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(ART_H + 16))
	d.Star:ClearAllPoints()
	d.Star:SetPoint("TOPRIGHT", d, "TOPRIGHT", -DPAD + 2, -(ART_H + 14))

	local y = max(ART_H + DETAIL_HEAD, ART_H + 16 + (d.Title:GetStringHeight() or 22) + 12)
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
	local lv = UI.LevelRange(g.minLevel, g.maxLevel)
	if lv then addChip(L["Levels"] .. " " .. lv, "accent") end
	local xw = UI.LevelTip.Set(d.XP, g.category == "Leveling" and guideXP(g.id) or nil,
		{ head = L["If you finish this guide"], need = L["You are level %d. Level %d is recommended for this guide; from there:"] })
	if xw and place(d.XP, xw) then
		local _, _, _, cx = d.XP:GetPoint(1)
		d.XP.psTipX = DPAD - (cx or DPAD)
	end
	if g.group == true then addChip(L["Group"], "accent") end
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
		local get, choose = {}, {}
		for _, e in ipairs(g.reward) do
			if type(e) == "table" then
				local list = e.choice and choose or get
				list[#list + 1] = e
			end
		end
		if #get > 0 then facts[#facts + 1] = { L["Reward"], rewards = get } end
		if #choose > 0 then facts[#facts + 1] = { L["Choose one"], rewards = choose } end
	end
	if type(g.why) == "string" and g.why ~= "" then facts[#facts + 1] = { L["Why"], g.why } end
	if g.stepCount then facts[#facts + 1] = { L["Steps"], tostring(g.stepCount) } end
	if info.quests > 0 then facts[#facts + 1] = { L["Quests"], tostring(info.quests) } end
	if #info.zones > 0 then facts[#facts + 1] = { L["Zones"], info.zones, "textDim" } end
	local nextText = nextFact(g, byId)
	if nextText then facts[#facts + 1] = { L["Next"], nextText, "textDim" } end
	d.FactRule:ClearAllPoints()
	d.FactRule:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
	d.FactRule:SetPoint("TOPRIGHT", d, "TOPRIGHT", -DPAD, -y)
	d.FactRule:SetShown(#facts > 0)
	local shownFacts, shownRewards, nTiles = {}, {}, 0
	if #facts > 0 then y = y + 1 + 16 end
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
			row.Label:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(y + (REWARD_H - row.Label:GetStringHeight()) / 2))
			row.Value:Hide()
			local names = {}
			for k, e in ipairs(f.rewards) do
				nTiles = nTiles + 1
				local t = rewardTile(nTiles)
				t:SetWidth(valueW)
				t.Name:SetWidth(valueW - REWARD_H - 8)
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD + factW, -y)
				names[k] = paintReward(t, e)
				shownRewards[#shownRewards + 1] = { kind = e.item and "item" or e.spell and "spell" or "text", id = e.item or e.spell, name = names[k], choice = e.choice and true or nil }
				t:Show()
				y = y + REWARD_H + (k < #f.rewards and REWARD_GAP or 0)
			end
			y = y + FACT_GAP
			shownFacts[i] = { f[1], table.concat(names, ", ") }
		else
			W.Color(row.Value, f[3] or "text")
			if type(f[2]) == "table" then fitZones(row.Value, f[2]) else row.Value:SetText(f[2]) end
			row.Label:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -(y + 1))
			row.Value:ClearAllPoints()
			row.Value:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD + factW, -y)
			row.Value:Show()
			y = y + max(row.Value:GetStringHeight(), row.Label:GetStringHeight()) + FACT_GAP
			shownFacts[i] = { f[1], row.Value:GetText() }
		end
	end
	for i = #facts + 1, #d.Facts do
		d.Facts[i].Label:Hide()
		d.Facts[i].Value:Hide()
	end
	for i = nTiles + 1, #d.Rewards do d.Rewards[i]:Hide() end
	if #facts > 0 then y = y - FACT_GAP + 20 end

	local credits, source = P.Credits(g)
	local copyOf = P.CopyOf(g.id)
	if copyOf then credits = (credits and (credits .. DOT) or "") .. string.format(L["Copy of %s"], tostring(copyOf.title or copyOf.from)) end
	d.Credits:SetShown(credits ~= nil)
	d.Source:SetShown(source ~= nil)
	if credits then
		d.Credits:SetText(credits)
		d.Credits:ClearAllPoints()
		d.Credits:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
		y = y + d.Credits:GetStringHeight() + 6
	end
	if source then
		d.Source:SetText("\226\128\156" .. source .. "\226\128\157")
		d.Source:ClearAllPoints()
		d.Source:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
		y = y + d.Source:GetStringHeight() + 6
	end
	if credits or source then y = y + 10 end

	local builtin = P.IsBuiltIn(g.id)
	local copyable = P.CanCopy(g.id)
	local copyKey = not copyable and draftOf(g.id) or nil
	local studio = hasStudio()
	local copyOn = studio and (copyable or copyKey ~= nil)
	d.Copy:SetShown(copyOn)
	d.Copy:ClearAllPoints()
	d.Load:ClearAllPoints()
	if copyOn then
		W.SetButtonText(d.Copy, copyable and L["Copy to Studio"] or L["Edit in Studio"])
		local gap = 8
		local bw = floor((inner - gap) / 2)
		setButtonWidth(d.Copy, bw)
		d.Copy:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", DPAD, DPAD)
		d.Load:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD, DPAD)
		d.Copy.psTip = builtin and L["Built-in guide: copy it to edit. The copy is yours; the original stays as it is."]
			or copyable and L["Community guide: copy it to make a version of your own; the original stays as it is."]
			or L["Opens your copy in the Studio Writer."]
	else
		d.Load:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", DPAD, DPAD)
	end

	local bottom = DPAD + COPY_H + 16
	d.Scroll:ClearAllPoints()
	d.Scroll:SetPoint("TOPLEFT", d, "TOPLEFT", DPAD, -y)
	d.Scroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -DPAD + 10, bottom)
	local child = d.Scroll.Child
	child:SetWidth(inner)
	local cy = 0
	local pitch = g.pitch
	if questContext then
		local text = {}
		local E, full = ns.Engine, ns.Guides.Get(g.id)
		local numbered = E and E.StepNumberOf and full
		for _, hit in ipairs(questSteps(g)) do
			local no = numbered and (E.StepNumberOf(full, hit.index)) or hit.index
			local total = numbered and E.StepTotalOf(full) or g.stepCount or 0
			text[#text + 1] = string.format(L["Step %d of %d: %s"], no, total, hit.step.title or questContext.query)
			if type(hit.step.note) == "string" and hit.step.note ~= "" then text[#text + 1] = hit.step.note end
		end
		if #text > 0 then
			if type(pitch) == "string" and pitch ~= "" then text[#text + 1] = pitch end
			pitch = table.concat(text, "\n\n")
		end
	end
	if type(pitch) == "string" and pitch ~= "" then
		d.Pitch:SetText(pitch)
		d.Pitch:ClearAllPoints()
		d.Pitch:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -cy)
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
			b.Glyph:SetPoint("TOPLEFT", child, "TOPLEFT", (12 - size) / 2, -(cy + 2 + (12 - size) / 2))
			b.Text:SetText(text)
			b.Text:SetWidth(inner - 20)
			b.Text:ClearAllPoints()
			b.Text:SetPoint("TOPLEFT", child, "TOPLEFT", 20, -cy)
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
	W.SetScrollContent(d.Scroll, cy + 8, win:GetHeight() - y - bottom)
	local readFor = g.id .. "\0" .. (questContext and questContext.query or "")
	if d.psReadFor ~= readFor then
		d.psReadFor = readFor
		W.ScrollTo(d.Scroll, 0)
	end

	local hasTabs = E and E.OpenTab and true or false
	W.SetButtonText(d.Load, tab and L["Continue"] or (hasTabs and L["Open in new tab"] or L["Load guide"]))
	d.Load.psTip = tab and string.format(L["Switch to tab %d."], tabIndex)
		or (hasTabs and L["Opens in a tab of its own; the guide you are on keeps its tab and step."] or L["Load into the current tab."])
	do
		d.NewTab:Hide()
		if d.Copy:IsShown() then
			local gap = 8
			local bw = floor((inner - gap) / 2)
			setButtonWidth(d.Load, inner - gap - bw)
		else
			setButtonWidth(d.Load, inner)
		end
		setPrimary(d.Load, true)
	end
	P.detail = { id = g.id, art = d.psArt, state = state, tab = tabIndex, label = label, frac = frac, facts = shownFacts,
		reward = #shownRewards > 0 and shownRewards or nil, credits = credits, source = source }
end

---------------------------------------------------------------------------
-- Render
---------------------------------------------------------------------------

local NAV_OPEN_DEFAULT = { nolvus = true, community = true }
local function navOpen()
	local u = uiState()
	if type(u.navOpen) ~= "table" then u.navOpen = {} end
	return u.navOpen
end
function P.IsNavOpen(which)
	local v = navOpen()[which]
	if v == nil then return NAV_OPEN_DEFAULT[which] or false end
	return v and true or false
end
function P.SetNavOpen(which, on)
	navOpen()[which] = on and true or false
	if win and win:IsShown() then P.Render() end
end
function P.ToggleNav(which) P.SetNavOpen(which, not P.IsNavOpen(which)) end
local HEADER_OF = { All = "nolvus", [COMM_ALL] = "community" }
P.HEADER_OF = HEADER_OF

P.plugins = P.plugins or {}

local function navItems(counts, total, commTotal)
	local exists = {}
	for _, g in ipairs(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) do
		if not isCommunity(g) then exists[categoryOf(g)] = true end
	end
	local items = {}
	local openN, openC = P.IsNavOpen("nolvus"), P.IsNavOpen("community")
	items[#items + 1] = { key = "All", label = L["Nolvus Guides"], icon = "compact", gameIcon = categoryGameIcon("All"), count = total, header = "nolvus", open = openN }
	if openN then
		for _, c in ipairs(NOLVUS_CATS) do
			if exists[c] then items[#items + 1] = { key = c, label = L[c], icon = CATEGORY_ICON[c], gameIcon = categoryGameIcon(c), count = counts[c] or 0, indent = true } end
		end
	end
	items[#items + 1] = { key = COMM_ALL, label = L["Community Guides"], icon = "layers", gameIcon = categoryGameIcon("Community"), count = commTotal, header = "community", open = openC, zero = true }
	if openC then
		for _, c in ipairs(COMMUNITY_CATS) do
			items[#items + 1] = { key = COMM .. c, label = L[c], icon = CATEGORY_ICON[c], gameIcon = categoryGameIcon(c), count = counts[COMM .. c] or 0, indent = true, zero = true }
		end
	end
	items[#items + 1] = { key = "Favorites", label = FAVORITES, icon = CATEGORY_ICON.Favorites, gameIcon = categoryGameIcon("Favorites"), count = counts.Favorites or 0, indent = true }
	P.categories = {}
	for _, it in ipairs(items) do
		if not it.heading and not it.separator then P.categories[#P.categories + 1] = it.key end
	end
	P.navShown = items
	return items
end
P.NavItems = navItems

local INDENT = 18
local TOGGLE = 20
local function decorateNav(items)
	local i = 0
	for _, item in ipairs(items) do
		if not item.separator then
			i = i + 1
			local b = win.navButtons[i]
			if not b then break end
			b.psNavItem = item
			if item.heading then
				if b.psToggle then b.psToggle:Hide() end
				local g = b.psGroupGlyph
				if item.group then
					if not g then
						g = b:CreateTexture(nil, "OVERLAY")
						b.psGroupGlyph = g
					end
					g:ClearAllPoints()
					g:SetPoint("RIGHT", b, "RIGHT", -(SH.side - 2), 0)
					W.Uncolor(g)
					g:SetAtlas(item.open and "Options_ListExpand_Right_Expanded" or "Options_ListExpand_Right")
					g:SetTexCoord(0, 1, 0, 1)
					g:SetSize(14, 14)
					g:SetVertexColor(1, 1, 1, 1)
					g:ClearAllPoints()
					g:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -19)
					g:Show()
				elseif g then
					g:Hide()
				end
			else
				if b.psGroupGlyph then b.psGroupGlyph:Hide() end
			b.Label:SetWordWrap(false)
			b.Label:SetMaxLines(1)
			b.Icon:ClearAllPoints()
			b.Icon:SetPoint("LEFT", b, "LEFT", SH.side + (item.indent and INDENT or 0), 0)
			if item.zero and item.count == 0 then
				b.Count:SetText("0")
				b.Count:Show()
			end
			local t = b.psToggle
			if item.header then
				if not t then
					t = CreateFrame("Button", nil, b)
					t:SetSize(TOGGLE, TOGGLE)
					t.Glyph = t:CreateTexture(nil, "OVERLAY")
					t.Glyph:SetPoint("CENTER", t, "CENTER", 0, 0)
					t.Glyph:SetTexture("Interface\\Buttons\\UI-PlusButton-Up")
					t:SetScript("OnClick", function(self) if self.psWhich then P.ToggleNav(self.psWhich) end end)
					t:SetScript("OnEnter", function(self)
						if W.SimpleTip then self.psTip = self.psOpen and L["Collapse"] or L["Expand"]; W.SimpleTip(self) end
					end)
					t:SetScript("OnLeave", function(self)
						if W.HideTip then W.HideTip(self) end
					end)
					b.psToggle = t
				end
				t.psWhich, t.psOpen = item.header, item.open
				t:ClearAllPoints()
				t:SetPoint("RIGHT", b, "RIGHT", -(SH.side - 6), 0)
				t.Glyph:SetTexture(item.open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
				t.Glyph:SetTexCoord(0, 1, 0, 1)
				t.Glyph:SetSize(16, 16)
				W.Uncolor(t.Glyph)
				t.Glyph:SetVertexColor(1, 1, 1, 1)
				t:Show()
				b:SetAlpha(1)
			elseif t then
				t:Hide()
			end
			b.Count:ClearAllPoints()
			b.Count:SetPoint("RIGHT", b, "RIGHT", -(SH.side + (item.header and (TOGGLE + 4) or 0)), 0)
			local reserve = (b.Count:IsShown() and math.ceil(b.Count:GetStringWidth() or 0) + 8 or 0) + (item.header and (TOGGLE + 4) or 0)
			b.Label:ClearAllPoints()
			b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 12, 0)
			b.Label:SetPoint("RIGHT", b, "RIGHT", -(SH.side + reserve), 0)
			if W.FlareNavRow and Theme.Kit() and Theme.Kit().look == "citadel" then
				W.FlareNavRow(b, item, b.psOn, b.psGameIconOn, b.psEmpty)
				if t and item.header then t:SetPoint("RIGHT", b, "RIGHT", -10, 0) end
			end
			end
		end
	end
	for j = i + 1, #win.navButtons do
		local b = win.navButtons[j]
		if b.psToggle then b.psToggle:Hide() end
		if b.psGroupGlyph then b.psGroupGlyph:Hide() end
		b.psNavItem = nil
	end
end
P.DecorateNav = decorateNav

local function onNavKey(key)
	local which = HEADER_OF[key]
	if which and not P.IsNavOpen(which) then navOpen()[which] = true end
	P.SetCategory(key)
end
P.OnNavKey = onNavKey

local function navTips(filter)
	for _, b in ipairs(win.navButtons) do
		local tip
		local k = b.psKey
		if b:IsShown() and b.psEmpty and query == "" and filter ~= "All" and k ~= "Favorites" and type(k) == "string"
			and k:sub(1, #COMM) ~= COMM then
			tip = string.format(L["None for %s; switch the filter to All."], ns.FactionName(filter))
		end
		b.psTip = tip
		if tip and not b.psPickerTip then
			b.psPickerTip = true
			b:HookScript("OnEnter", W.SimpleTip)
			b:HookScript("OnLeave", W.HideTip)
		end
	end
end

local function paintSegments(filter)
	local b = win and win.FactionDrop
	if not b then return end
	local label = filter == "All" and L["All"] or ns.FactionName(filter)
	b.Label:SetText(label or filter)
	b:SetWidth(max(72, floor((b.Label:GetStringWidth() or 0) + 28 + 0.5)))
end

local GUIDES = { key = "Guides", label = L["Guides"], icon = "guides", order = 10, builtin = true }
local PLUGIN_SECTION
local pluginRoot, pluginHub
PLUGIN_SECTION = { key = "Plugins", label = L["Plugins"], icon = "plug", order = 63,
	build = function(parent, hub)
		pluginHub = hub
		pluginRoot = CreateFrame("Frame", nil, parent)
		pluginRoot:SetAllPoints(parent)
		pluginRoot.Note = W.Text(pluginRoot, "note", "textMuted")
		pluginRoot.Note:SetWordWrap(true)
		pluginRoot.Note:SetJustifyH("LEFT")
		pluginRoot.Note:SetPoint("TOPLEFT", pluginRoot, "TOPLEFT", SH.pad, -16)
		pluginRoot.Note:SetPoint("RIGHT", pluginRoot, "RIGHT", -SH.pad, 0)
	end,
	render = function()
		if pluginHub then W.ShellTitle(pluginHub, L["Plugins"], L["Add-ons that plug into Nolvus Guides."]) end
		if pluginRoot then pluginRoot.Note:SetText(#P.plugins == 0 and L["No plugins installed yet."] or "") end
	end,
}
P.PLUGIN_SECTION = PLUGIN_SECTION
local sections, section = { GUIDES, PLUGIN_SECTION }, nil
P.GUIDES = GUIDES.key

function UI.RegisterSection(spec)
	if type(spec) ~= "table" or type(spec.key) ~= "string" then return false end
	local opens = type(spec.open) == "function"
	if not opens and (type(spec.build) ~= "function" or type(spec.render) ~= "function") then return false end
	if spec.key == GUIDES.key then return false end
	for i = #sections, 1, -1 do if sections[i].key == spec.key then table.remove(sections, i) end end
	sections[#sections + 1] = spec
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

do
local HISTORY_MAX = 20
local backStack, fwdStack = {}, {}
local live, liveKey
local restoring = false

local function sectionSpec(key)
	for _, s in ipairs(sections) do if s.key == key and not s.builtin then return s end end
	return nil
end

local function pageKey()
	local s = activeSection()
	if s then
		local h = s.history
		local k = h and h.key and select(2, pcall(h.key))
		return "s:" .. s.key .. ":" .. tostring(k or "")
	end
	return "g:" .. tostring(view) .. ":" .. (view == "browse" and tostring(category) or "")
end

local function snapshot()
	local s = activeSection()
	local page = {
		key = pageKey(), section = s and s.key or nil, view = view, category = category, query = query,
		sel = P.Selected(), title = win and win.Title and win.Title:GetText() or nil,
	}
	if s then
		local h = s.history
		if h and h.save then
			local ok, st = pcall(h.save)
			if ok then page.state = st end
		end
	elseif win and win.Scroll then
		page.scroll = win.Scroll:GetVerticalScroll() or 0
	end
	return page
end

local function touch()
	if restoring or not (win and win:IsShown()) then return end
	if live and liveKey == pageKey() then live = snapshot() end
end
P._HistoryTouch = touch

local function push(list, page)
	list[#list + 1] = page
	while #list > HISTORY_MAX do table.remove(list, 1) end
end

local function paintHistory()
	if not (win and win.Back) then return end
	local b, f = backStack[#backStack], fwdStack[#fwdStack]
	for _, x in ipairs({ { win.Back, b, L["Back"] }, { win.Forward, f, L["Forward"] } }) do
		local btn, page, word = x[1], x[2], x[3]
		btn:SetEnabled(page ~= nil)
		W.Color(btn.Icon, "icon", page and 1 or 0.35)
		btn.psTip = page and page.title and page.title ~= "" and string.format("%s: %s", word, page.title) or word
	end
	-- Previous-page title used to sit beside the arrows and looked like the current
	-- page (e.g. "Darkmoon Faire" while viewing Rares). Tooltips on the arrows are enough.
	win.BackLabel:SetText("")
	win.BackLabel:Hide()
	win.BackHit:Hide()
end

local function noteDrawn()
	local key = pageKey()
	if live and liveKey and key ~= liveKey and not restoring then
		push(backStack, live)
		for i = #fwdStack, 1, -1 do fwdStack[i] = nil end
	end
	live, liveKey = snapshot(), key
	paintHistory()
end

local function restore(page)
	restoring = true
	local s = page.section and sectionSpec(page.section) or nil
	if page.section and not s then page.section = nil end
	section = s and page.section or nil
	view = page.view or "home"
	category = page.category or "All"
	query = page.query or ""
	if win and win.Search then win.Search:SetText(query) end
	uiState().pickerSelected = page.sel
	local h = s and s.history
	if h and h.restore and page.state ~= nil then pcall(h.restore, page.state) end
	P.Render()
	if s then
		if h and h.scroll and page.state ~= nil then pcall(h.scroll, page.state) end
	elseif win and win.Scroll and page.scroll then
		W.ScrollTo(win.Scroll, page.scroll)
	end
	restoring = false
	live, liveKey = snapshot(), pageKey()
	paintHistory()
end

function P.Back()
	local page = table.remove(backStack)
	if not page then return false end
	touch()
	if live then push(fwdStack, live) end
	restore(page)
	return true
end

function P.Forward()
	local page = table.remove(fwdStack)
	if not page then return false end
	touch()
	if live then push(backStack, live) end
	restore(page)
	return true
end

function P.History() return backStack, fwdStack end
P._NoteDrawn = noteDrawn

local function buildHistory()
	local head = win.Header
	win.Back = W.IconButton(head, "chevron-left", 22, L["Back"], function() P.Back() end)
	win.Back:SetPoint("TOPLEFT", head, "TOPLEFT", SH.pad - 6, -6)
	win.Forward = W.IconButton(head, "chevron-right", 22, L["Forward"], function() P.Forward() end)
	win.Forward:SetPoint("LEFT", win.Back, "RIGHT", 2, 0)
	win.BackHit = CreateFrame("Button", nil, head)
	win.BackHit:SetHeight(20)
	win.BackHit:SetPoint("LEFT", win.Forward, "RIGHT", 6, 0)
	win.BackLabel = W.Text(win.BackHit, "small", "textMuted")
	win.BackLabel:SetPoint("LEFT", win.BackHit, "LEFT", 0, 0)
	win.BackHit:SetScript("OnClick", function() P.Back() end)
	win.BackHit:SetScript("OnEnter", function() W.Color(win.BackLabel, "text") end)
	win.BackHit:SetScript("OnLeave", function() W.Color(win.BackLabel, "textMuted") end)
	paintHistory()
end
P._BuildHistory = buildHistory
end

function P.Query() return query end

function P.ShowSection(key)
	if key == GUIDES.key then key = nil end
	P._HistoryTouch()
	for _, s in ipairs(sections) do
		if s.key == key and type(s.open) == "function" then
			s.open()
			return
		end
	end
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
			local j = i + delta
			while sections[j] and sections[j].open do j = j + delta end
			local to = sections[j]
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
	for _, b in ipairs(segButtons) do b:SetShown(not on) end
	win.Header:ClearAllPoints()
	win.Header:SetPoint("TOPLEFT", win.Main, "TOPLEFT", 0, 0)
	win.Header:SetPoint("TOPRIGHT", win.Main, "TOPRIGHT", 0, 0)
	win.Footer:ClearAllPoints()
	win.Footer:SetPoint("BOTTOMLEFT", win.Main, "BOTTOMLEFT", 0, 0)
	win.Footer:SetPoint("BOTTOMRIGHT", win.Main, "BOTTOMRIGHT", 0, 0)
	win.Close:SetParent(win.Header)
	win.Close:ClearAllPoints()
	win.Close:SetPoint("TOPRIGHT", win.Header, "TOPRIGHT", -10, -10)
	win.Scroll:ClearAllPoints()
	win.Scroll:SetPoint("TOPLEFT", win.Content, "TOPLEFT", 0, -4)
	win.Scroll:SetPoint("BOTTOMRIGHT", win.Content, "BOTTOMRIGHT", on and -4 or -(DETAIL_W + 4), 4)
	if win.PlaceThanks then win.PlaceThanks() end
	W.SetSearchPlaceholder(win.Search, (s and s.searchPlaceholder) or (s and s.search and L["Search"]) or HUB_SEARCH)
	win.Search:SetShown(true)
end

local function renderSection(s)
	if W.MarkSeen then W.MarkSeen("section:" .. s.key) end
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
		if not s.foot then items[#items + 1] = { key = s.key, label = s.label or s.key, icon = s.icon, onClick = s.open and function() s.open() end } end
	end
	return items
end

function P.FootItems(onOptions)
	local items = { { key = "Options", label = L["Options"], icon = "sliders", tip = L["Options"], onClick = onOptions } }
	for _, s in ipairs(sections) do
		if s.foot then items[#items + 1] = { key = s.key, label = s.label or s.key, icon = s.icon, onClick = s.open and function() s.open() end } end
	end
	return items
end

local GROUP_KEYS = { "guides", "tools", "create" }

local function groupOf(s)
	if s.foot then return "create" end
	if s.builtin or s.key == GUIDES.key then return "guides" end
	return "tools"
end

local function groupLabel(key)
	if key == "guides" then return L["Guides"] end
	if key == "create" then return L["Create"] end
	return L["Tools"]
end

local function groupOpen()
	local u = uiState()
	if type(u.groupOpen) ~= "table" then u.groupOpen = {} end
	return u.groupOpen
end
function P.IsGroupOpen(which)
	return groupOpen()[which] and true or false
end
function P.SetGroupOpen(which, on)
	groupOpen()[which] = on and true or false
	if win and win:IsShown() then P.Render() end
	if UI.Options and UI.Options.RefreshNav then UI.Options.RefreshNav() end
end
function P.ToggleGroup(which) P.SetGroupOpen(which, not P.IsGroupOpen(which)) end

function P.HubItems(opts)
	opts = opts or {}
	local onSection = opts.onSection
	local subOf, subItems = opts.subOf, opts.subItems or {}
	local groups = { guides = {}, tools = {}, create = {} }
	for _, s in ipairs(sections) do
		local g = groupOf(s)
		groups[g][#groups[g] + 1] = s
	end
	local items = {}
	for _, gk in ipairs(GROUP_KEYS) do
		local list = groups[gk]
		if #list > 0 then
			local open = P.IsGroupOpen(gk)
			items[#items + 1] = {
				heading = true, key = "h:" .. gk, label = groupLabel(gk),
				group = gk, open = open,
				onClick = function() P.ToggleGroup(gk) end,
			}
			if open then
				for _, s in ipairs(list) do
					items[#items + 1] = {
						key = s.key, label = s.label or s.key, icon = s.icon, gameIcon = P.SectionGameIcon(s.key), newKey = "section:" .. s.key,
						onClick = function()
							if onSection then onSection(s.key, s)
							elseif s.open then s.open()
							else P.ShowSection(s.key) end
						end,
					}
					if subOf == s.key then
						for _, it in ipairs(subItems) do items[#items + 1] = it end
					end
				end
			end
		end
	end
	if opts.extraHeading then
		items[#items + 1] = { heading = true, key = opts.extraHeading.key or "h:extra", label = opts.extraHeading.label }
	end
	for _, it in ipairs(opts.extra or {}) do items[#items + 1] = it end
	-- the settings pages in the same list: one window for guides, tools and settings
	if not opts.noSettings and UI.Options and UI.Options.NavItems then
		for _, it in ipairs(UI.Options.NavItems()) do items[#items + 1] = it end
	end
	return items
end

function P.DockItems(onOptions)
	return {
		{ key = "Options", label = L["Options"], icon = "sliders", tip = L["Options"], onClick = onOptions or function() if UI.ShowOptions then UI.ShowOptions() end end },
		{ key = "Credits", label = L["Credits"], link = true, tip = L["Contributors"], onClick = function() if UI.ShowOptions then UI.ShowOptions("thanks") end end },
	}
end

function P.TakePlace(to, from)
	local left, top = from:GetLeft(), from:GetTop()
	if not (left and top) then return end
	local k = from:GetEffectiveScale() / to:GetEffectiveScale()
	to:ClearAllPoints()
	to:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * k, top * k)
end

local function paintHub(subItems, subActive, onSub, sectionKey, dockActive)
	for _, it in ipairs(subItems or {}) do
		if not it.separator then
			it.indent = true
			if not it.heading then
				local key = it.key
				it.onClick = it.onClick or function() if onSub then onSub(key) end end
			end
		end
	end
	local list = P.HubItems({ subOf = sectionKey, subItems = subItems })
	if W.ShellDock then W.ShellDock(win, {}, dockActive) end
	W.ShellNav(win, list, subActive or sectionKey, nil)
	decorateNav(list)
	P.railShown = #P.RailItems()
	return list
end

local function crumbPlain(s)
	s = type(s) == "string" and s or ""
	return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("  9483  .*", ""))
end

local function crumbText(root, sub)
	if not sub or sub == "" then return root end
	if crumbPlain(sub) == crumbPlain(root) then return root end
	return root .. "  /  " .. sub
end

local renderHub
function P.Render()
	if not (win and win:IsShown()) then return end
	renderHub()
	if P._NoteDrawn then P._NoteDrawn() end
end

renderHub = function()
	local active = activeSection()
	if not active then section = nil end
	sectionLayout(active)
	if active then
		local sub, subActive = {}, active.key
		if active.nav then
			local ok, items, key = pcall(active.nav)
			if ok and type(items) == "table" then sub, subActive = items, key or active.key end
		end
		paintHub(sub, subActive, function(key)
			if P._HistoryTouch then P._HistoryTouch() end
			if active.onNav then active.onNav(key) end
		end, active.key)
		navTips("All")
		renderSection(active)
		local subLabel
		if subActive and subActive ~= active.key then
			for _, it in ipairs(sub) do
				if it.key == subActive then subLabel = it.label; break end
			end
		end
		if W.ShellCrumb then W.ShellCrumb(win, crumbText(active.label or active.key, subLabel)) end
		return
	end
	for _, s in ipairs(sections) do if s.psFrame then s.psFrame:Hide() end end
	if W.MarkSeen then W.MarkSeen("section:" .. GUIDES.key) end
	local filter = factionFilter()
	if filter ~= UI.PlayerFaction() and ns.Guides and ns.Guides.LoadFaction and ns.Guides.LoadFaction(filter) then return end
	if category:sub(1, #PACK) == PACK then
		local r = packOfKey(category)
		if not (r and r.status == "on" and (r.guideCount or 0) > 0) then category = "All" end
	elseif category:sub(1, #COMM) == COMM then
		if category ~= COMM_ALL and not COMMUNITY_CAT[category:sub(#COMM + 1)] then category = COMM_ALL end
	elseif category ~= "All" and category ~= "Favorites" then
		local shown = false
		for _, g in ipairs(ns.Guides and ns.Guides.List and ns.Guides.List() or {}) do
			if not isCommunity(g) and categoryOf(g) == category then
				shown = true
				break
			end
		end
		if not shown then category = "All" end
	end
	local entries, n, counts = P.Entries(filter, query, view == "browse" and category or "All")
	local total, commTotal = 0, 0
	for c, k in pairs(counts) do
		if c:sub(1, #COMM) == COMM then commTotal = commTotal + k elseif c ~= "Favorites" then total = total + k end
	end
	P.navTotals = { nolvus = total, community = commTotal }
	local navList = navItems(counts, total, commTotal)
	paintHub(navList, view == "browse" and category or GUIDES.key, onNavKey, GUIDES.key)
	navTips(filter)
	local tabsList = {}
	for i, v in ipairs(VIEWS) do tabsList[i] = { key = v, label = VIEW_LABEL[v] } end
	W.ShellTabs(win, tabsList, view, function(key) P.SetView(key) end)
	paintSegments(filter)

	local byId = headersById()
	local tabs, active = tabsInfo()
	local openIndex = {}
	for i, t in ipairs(tabs or {}) do openIndex[t.guideId] = i end

	local title, subtitle
	if view == "browse" then
		title = query ~= "" and L["Search"] or bucketLabel(category)
		if query ~= "" then
			subtitle = n == 1 and string.format(L["1 result for \226\128\156%s\226\128\157"], query)
				or string.format(L["%d results for \226\128\156%s\226\128\157"], n, query)
		else
			local parts = { filter == "All" and L["All factions"] or ns.FactionName(filter), n == 1 and L["1 guide"] or string.format(L["%d guides"], n) }
			local open = tabs and #tabs or 0
			if open > 0 then parts[#parts + 1] = string.format(L["%d open"], open) end
			subtitle = table.concat(parts, DOT)
		end
	else
		title = VIEW_LABEL[view]
		if view == "home" then
			subtitle = L["Pick up where you left off, or start something new."]
		elseif view == "current" then
			subtitle = L["The guides open in your tabs."]
		else
			subtitle = L["The last guides you loaded."]
		end
	end
	if newTabMode then subtitle = L["Pick a guide to open in a new tab."] end
	local crumb = L["Guides"]
	if view == "browse" and category and category ~= "All" then
		crumb = crumbText(crumb, bucketLabel(category))
	elseif view ~= "browse" then
		crumb = crumbText(crumb, VIEW_LABEL[view] or view)
	end
	W.ShellTitle(win, title, subtitle, crumb)

	local width = MID_W - ROW_X * 2
	-- the page starts 10 px under the tab row (FlareUI: the scroll 10 px under the header)
	local y, nf, ng, nc = FS.PAGE_TOP, 0, 0, 0
	visibleIds = {}
	-- FlareUI's section loop (Panel.lua 2431-2446): SEC_TOP into the box, the heading and 4 more, the rows
	-- SEC_X in, SEC_BOTTOM under the last one (less its ROW_GAP), SEC_GAP to the next box
	local openBox, folded
	local endRow
	local function closeSection()
		if not openBox then return end
		endRow()
		if not folded then y = y + FS.SEC_BOTTOM - LIST_GAP end
		openBox:SetHeight(math.max(1, y - openBox.psTop))
		y = y + FS.SEC_GAP
		openBox, folded = nil, nil
	end
	local function folder(text, count, key)
		closeSection()
		nf = nf + 1
		local f = folderRow(nf)
		key = view .. "/" .. (key or text)
		f.psKey = key
		folded = f.Folded()[key] and true or false
		f.Text:SetText(text)
		f.Count:SetText(count or "")
		W.FlareFolder(f, folded)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X, -y)
		f:SetWidth(width)
		f.psTop = y
		f:Show()
		openBox = f
		y = y + FS.SEC_TOP + FOLDER_H + (folded and 0 or 4)
		return folded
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
	-- one guide per row, full width (a list, as FlareUI's pages)
	local per = 1
	local cw = floor((width - 2 * FS.SEC_X - LIST_GAP * (per - 1)) / per)
	local col = 0
	function endRow()
		if col > 0 then
			col = 0
			y = y + LIST_H + LIST_GAP
		end
	end
	local function pctOf(id)
		local i = openIndex[id]
		local t = i and tabs[i]
		if not t then return nil end
		local tot = t.total or t.stepCount or 0
		return tot > 0 and floor((t.done or 0) / tot * 100 + 0.5) or 0
	end
	local function row(g, tabI, pct)
		if folded then return end
		ng = ng + 1
		local r = guideRow(ng)
		paintRow(r, g, tabI, pct, cw)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", win.Body, "TOPLEFT", ROW_X + FS.SEC_X + col * (cw + LIST_GAP), -y)
		r:Show()
		col = col + 1
		if col >= per then endRow() end
		visibleIds[#visibleIds + 1] = g.id
	end
	local empty
	if UI.HideLookupRows then UI.HideLookupRows(win.Body) end
	if view == "browse" then
		for _, e in ipairs(entries) do
			if e.kind == "folder" then
				endRow()
				folder(e.text, e.count)
			else
				row(e.guide, openIndex[e.guide.id])
			end
		end
		closeSection()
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
				if Pk and Pk.OursSwitchedOff() then
					empty = L["No guides shown: Nolvus Guides' own guides are switched off. Turn them on under Options, Community guides (/nolvus packs)."]
				elseif Pk and Pk.AnySwitchedOff() then
					empty = L["No guides shown: the community addons are switched off. Turn one on under Options, Community guides (/nolvus packs)."]
				else
					empty = L["No guides installed. Enable Nolvus Guides Guides or a community addon in the AddOns list on the character screen, then reload."]
				end
			elseif query ~= "" then
				empty = string.format(L["No guides match \226\128\156%s\226\128\157."], query)
			elseif category == "Favorites" then
				empty = us("No favourites yet. Select a guide and click its star.", "No favorites yet. Select a guide and click its star.")
			elseif category:sub(1, #COMM) == COMM then
				empty = L["No community guides here yet. Guides other players share, imported on the Import page, are listed here by category."]
			elseif category ~= "All" then
				empty = string.format(L["No %s guides for this faction."], bucketLabel(category))
			else
				empty = L["No guides for this faction."]
			end
		end
	elseif view == "home" then
		if tabs and #tabs > 0 then
			if not folder(L["Continue"], #tabs, "continue") then
				y, nc = layoutCards(tabs, active, byId, y)
				y = y + LIST_GAP
			end
		end
		local sugg = suggestions(byId, tabs, openIndex)
		if #sugg > 0 then
			folder(L["Suggested for you"], #sugg, "suggested")
			for _, g in ipairs(sugg) do row(g, openIndex[g.id]) end
		end
		closeSection()
		if not tabs or #tabs == 0 then nc = 0 end
		if nc == 0 and #sugg == 0 and not (tabs and #tabs > 0) then empty = L["Nothing open yet. Pick a category on the left to find a guide."] end
	elseif view == "current" then
		if tabs and #tabs > 0 then
			folder(L["Open tabs"], #tabs, "open")
			for i, t in ipairs(tabs) do
				local g = byId[t.guideId]
				if g then row(g, openIndex[g.id], pctOf(g.id)) end
			end
		else
			empty = L["No guide is open. Load one and it shows up here."]
		end
	else
		local recent = {}
		for _, id in ipairs(P.Recent()) do if byId[id] then recent[#recent + 1] = byId[id] end end
		if #recent > 0 then
			folder(L["Recently loaded"], #recent, "recent")
			for _, g in ipairs(recent) do row(g, openIndex[g.id]) end
		else
			empty = L["Guides you load show up here."]
		end
	end
	closeSection()
	endRow()
	if view ~= "home" or nc == 0 then
		for _, c in ipairs(cardPool) do c:Hide() end
		win.CardsMore:Hide()
	end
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
	W.ShellWatermark(win, empty ~= nil)
	W.ShellBody(win, y + 16)
	renderDetails(byId, tabs, active)
	P.shown = { view = view, guides = ng, folders = nf, cards = nc }
end

local function selectFirstResult()
	local sel = P.Selected()
	for _, id in ipairs(visibleIds) do if id == sel then return end end
	if visibleIds[1] then P.Select(visibleIds[1]) end
end

function P.SetView(v)
	P._HistoryTouch()
	view = v or "home"
	section = nil
	if view ~= "browse" and query ~= "" then
		query = ""
		if win then win.Search:SetText("") end
	end
	if win and win:IsShown() then
		W.ScrollTo(win.Scroll, 0)
		P.Render()
	end
end

function P.View() return view end

function P.SetCategory(c)
	P._HistoryTouch()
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

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------

local function onSearch(text)
	text = text or ""
	if questContext and text ~= questContext.query then questContext = nil end
	if text == query then return end
	P._HistoryTouch()
	local s = activeSection()
	if s then
		query = text
		if s.search then s.search(text) end
		if win and win:IsShown() then P.Render() end
		return
	end
	if query == "" and text ~= "" then category = "All" end
	query = text
	if not (win and win:IsShown()) then return end
	if query ~= "" then view = "browse" end
	W.ScrollTo(win.Scroll, 0)
	P.Render()
	if query ~= "" then selectFirstResult() end
end

local function build()
	readSizes()
	win = W.Shell("NolvusPicker", {
		width = WIN_W, height = Theme.Metric("pickerH", SH.height), sidebar = SIDE_W,
		rail = true, title = L["Guides"], scalePath = "ui.menuScale", searchPlaceholder = HUB_SEARCH,
		onSearch = onSearch,
	})
	P.frame = win
	win.psOnLayout = function()
		if not win or win.psLaying then return end
		WIN_W = win:GetWidth()
		MAIN_W = WIN_W - SIDE_W - 2 - (win.psRail or 0)
		MID_W = MAIN_W - DETAIL_W
		win.BodyWidth = MID_W - SH.pad * 2
		if win.Empty then win.Empty:SetWidth(win.BodyWidth) end
		if details then
			details:SetWidth(DETAIL_W)
			if details.Art and details.Art.SetWidth then details.Art:SetWidth(DETAIL_W) end
		end
		if not win:IsShown() then return end
		local grip = rawget(win, "ResizeGrip")
		local dragging = grip and grip:GetScript("OnUpdate")
		sectionLayout(activeSection())
		if not dragging then
			win.psLaying = true
			P.Render()
			win.psLaying = nil
		end
	end
	if W.ShellResize then
		W.ShellResize(win, { widthKey = "ui.pickerW", heightKey = "ui.pickerH", minW = SIDE_W + DETAIL_W + 280 + 2, minH = 540 })
	end
	UI.Report.SidebarLink(win)
	UI.Thanks.HeaderLink(win)
	if UI.BandTabs and W.ShellBandTabs then W.ShellBandTabs(win, UI.BandTabs(), "Guides") end
	P._BuildHistory()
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
	win.Header:SetPoint("TOPRIGHT", main, "TOPRIGHT", 0, 0)
	win.BodyWidth = MID_W - SH.pad * 2
	win.Empty = W.Text(win.Body, "note", "textMuted")
	win.Empty:SetWordWrap(true)
	win.Empty:SetJustifyV("TOP")
	win.Empty:SetWidth(win.BodyWidth)
	win.Empty:Hide()
	win.CardsMore = W.Button(win.Body, "", function()
		allCards = not allCards
		P.Render()
	end, { ghost = true, height = 24 })
	win.CardsMore.psTight = true
	win.CardsMore:Hide()
	win.Footer:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", 0, 0)
	W.ShellFooter(win, nil, nil)

	-- on the tab row's bottom edge, as tall as FlareUI's 26 px tabs, 10 px in from the page's right
	local b = CreateFrame("Button", nil, win.TabRow)
	b:SetHeight(FS.TAB_H)
	W.Hover(b)
	Theme.Skin(b, "button")
	b.Label = W.Text(b, "small", "text")
	b.Label:SetPoint("LEFT", b, "LEFT", 8, 0)
	b.Arrow = b:CreateTexture(nil, "ARTWORK")
	b.Arrow:SetSize(10, 10)
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", -6, 0)
	b.Arrow:SetTexture(Theme.Media("chevron-down"))
	W.Color(b.Arrow, "textDim")
	b:SetPoint("BOTTOMRIGHT", win.TabRow, "BOTTOMRIGHT", -FS.INNER, FS.TAB_LINE_GAP)   -- above the line, as the tabs
	b.psTip = L["Faction filter"]
	b:SetScript("OnEnter", W.SimpleTip)
	b:SetScript("OnLeave", W.HideTip)
	b:SetScript("OnClick", function(self)
		if W.MenuShown and W.MenuShown(self) then return W.HideMenu() end
		local cur = factionFilter()
		local items = {}
		for _, f in ipairs(FACTIONS) do
			items[#items + 1] = {
				text = f == "All" and L["All"] or ns.FactionName(f),
				checked = f == cur,
				onClick = function() ns.Set("ui.pickerFaction", f) end,
			}
		end
		W.ShowMenu(self, items, { point = "TOPRIGHT", relPoint = "BOTTOMRIGHT", x = 0, y = -4 })
	end)
	segButtons[1] = b
	win.factionButtons = segButtons
	win.FactionDrop = b
	paintSegments(factionFilter())

	buildDetails()
	win:HookScript("OnShow", function() P.Render() end)
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(win, {
			initial = function(rows)
				local first
				for i, w in ipairs(rows) do
					if ns.Gamepad.Within(w, win.Main) and w.psKey == nil and w ~= win.ThanksLink then
						if w.psGuide and w.psGuide.id == P.Selected() then return i end
						first = first or i
					end
				end
				return first
			end,
			prevTab = function() P.StepSection(-1) end,
			nextTab = function() P.StepSection(1) end,
			tabsLabel = L["Sections"],
			close = false,
			x = function(w)
				if w and w.psGuide and w.psGuide.id then
					P.Select(w.psGuide.id)
					P.LoadSelected()
				end
			end,
			xLabel = function(w) return w.psGuide and L["Open in new tab"] or nil end,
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
	local sel = P.Selected()
	if not (sel and byId[sel]) then
		sel = nil
		local tabs, active = tabsInfo()
		if tabs and active and tabs[active] then sel = tabs[active].guideId end
		local G = ns.Guides
		if not sel and G and G.Suggest then sel = G.Suggest() end
		uiState().pickerSelected = sel and byId[sel] and sel or nil
	end
	local settings = UI.Options and UI.Options.frame
	if win:IsShown() then
		P.Render()
	else
		local swap = settings and settings:IsShown()
		if swap then P.TakePlace(win, settings); W.psQuiet = true end
		win:Show()
		if settings then settings:Hide() end
		W.psQuiet = nil
	end
	if settings then settings:Hide() end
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
	id = readable(id)
	if type(id) ~= "number" or id <= 0 or id >= math.huge or id % 1 ~= 0 then return false end
	UI.ShowPicker()
	P.ShowSection("Guides")
	P.SetCategory("All")
	local filter = factionFilter()
	if filter ~= "All" and filter ~= UI.PlayerFaction() then ns.Set("ui.pickerFaction", "auto") end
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
	P.Render()
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "ui.pickerFaction" or path == "" or path == "ui" then P.Render() end
end)
ns.OnLogin(function()
	local f = ns.Get("ui.pickerFaction")
	local mine = UI.PlayerFaction()
	if mine and (f == "Alliance" or f == "Horde") and f ~= mine then ns.Set("ui.pickerFaction", "auto") end
end)
local function guidesChanged()
	factCache = {}
	if questContext then questContext.steps = {} end
	P.Render()
end
ns.On("GUIDES_REGISTERED", guidesChanged)
ns.On("PACKS_CHANGED", guidesChanged)
ns.On("TABS_CHANGED", function() P.Render() end)
