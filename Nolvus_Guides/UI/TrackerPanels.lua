local ADDON, ns = ...
local UI, Theme, W, L = ns.UI, ns.Theme, ns.Widgets, ns.L
local readable = (ns.Compat and ns.Compat.Readable) or function(v) return v end

local type, ipairs, pcall, floor, max, min, format = type, ipairs, pcall, math.floor, math.max, math.min, string.format

ns.RegisterDefaults("ui", {
	npcPanel = true,
	statsPanel = true,
	xpBar = true,
	repBar = false,
	honorBar = false,
	artifactBar = false,
	npcPanelOpen = true,
	npcDetached = true,
	statsPanelOpen = true,
	statsTab = true,
	-- NPC & Tips window's own settings (the tracker settings window's NPC & Tips section)
	npcLocked = false,
	npcScale = 1,
	npcW = 260,
	npcH = 340,
	npcBg = 1,
	npcModel = true,
	npcCombat = "show",
	npcInstance = "show",
})

local TP = {}
UI.TrackerPanels = TP

local PAD, HEAD_H, GAP, LINE_GAP, PORTRAIT = 10, 24, 3, 3, 56
local PAIR_GAP, COL_GAP = 8, 14
local BAR_H, BAR_GAP, BAR_PAD = 4, 3, 4
local NPC_MIN_W, NPC_MIN_H, NPC_MAX_W, NPC_MAX_H = 180, 160, 800, 900

local function textWidth(fs)
	local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
	return math.ceil((w or 0) + 1)
end
local TICK = 30
local TAB_W, TAB_H, TAB_GAP, TAB_TOP = 22, 58, 0, 8
-- the tab tucks this far under the frame's border beside it (it reads as part of the tracker)
local TAB_TUCK = 3
-- under the metal border (drawn over the tab): reaches 2 px past the border's 8 px outside reach, so
-- the tab meets the border with no gap, tracker's when closed, panel's when open
local TAB_TUCK_METAL = 10
local NO_EDGE = { l = 0, r = 0, t = 0, b = 0 }
local SIDE_CHECK = 1
local TAB_MIN_W = 220
local SLIDE = 0.2
-- (both the tab and the panel left this long before it slides back)
local LINGER = 0.75

local panels = {}
local detached
local statsP
local hostFrame
local queued = false
local ticker

local function GF() return UI and UI.GuideFrame end
-- NPC & Tips: locked by its own lock or the tracker's
local function npcLocked() return (ns.Get("ui.locked") or ns.Get("ui.npcLocked")) and true or false end
-- NPC & Tips in combat and in dungeons and battlegrounds (its own settings)
local npcState = { combat = false, inside = false }
local NPC_FADE = 0.35
local NPC_INSIDE = { party = true, raid = true, pvp = true, arena = true }
local function kitLook() return Theme.Kit and Theme.Kit() ~= nil end
local function fontObj(...)
	for i = 1, select("#", ...) do
		local f = _G[(select(i, ...))]
		if type(f) == "table" and f.GetFont then return f end
	end
end

local session = { start = nil, money = nil }

local function money()
	local m = GetMoney and readable(GetMoney())
	return type(m) == "number" and m or nil
end

local function moneyText(copper)
	local neg = copper < 0
	copper = neg and -copper or copper
	local s = GetMoneyString and GetMoneyString(copper, true) or format("%dg", floor(copper / 10000))
	return (neg and "-" or "+") .. s
end

local function duration(sec)
	local QoL = ns.QoL
	if QoL and QoL.Duration then return QoL.Duration(sec) end
	sec = floor((sec or 0) + 0.5)
	if sec >= 3600 then return format("%dh %02dm", floor(sec / 3600), floor(sec / 60) % 60) end
	return format("%dm", floor(sec / 60))
end

local function short(n)
	n = n or 0
	if n >= 10000 then return format("%.1fk", n / 1000) end
	return format("%d", floor(n + 0.5))
end

---------------------------------------------------------------------------
-- The windows
---------------------------------------------------------------------------

local function isOpen(p) return p.inTab or ns.Get(p.openKey) ~= false end

-- The panel's padding: in the tracker's frame (the Statistics slide-out, NPC & Tips) the header is
-- the metal's own title row and the content keeps the tracker's padding off every edge, all from the
-- tracker's shared style (Theme.TRACKER_STYLE); otherwise the plain panel's
local function style() return Theme.TRACKER_STYLE end
local function pads(p)
	local S = p.psFramed and style()
	if S then
		return Theme.TrackerPadX(), S.titleY + S.titleH, S.headGap, S.padB
	end
	return PAD, HEAD_H, 2, PAD
end

-- The tracker's own frame on a panel (its border, solid stone and title row), when the tracker wears
-- it; false otherwise (the skin's own look)
local function frameAs(p, want)
	want = want and kitLook() and Theme.TrackerBackdrop and style() and true or nil
	p.psFramed = want
	local paint = p.psPaintHead
	if paint then paint(p) end
	local framed = want and Theme.TrackerBackdrop(p, true) or false
	if not framed and Theme.TrackerBackdrop then Theme.TrackerBackdrop(p, false) end
	if (framed and true or nil) ~= want then
		p.psFramed = framed and true or nil
		if paint then paint(p) end
	end
	return framed
end

local function paintHead(p)
	local head, kit = p.head, kitLook()
	if (p.psBare and true or false) ~= kit then
		p.psBare = kit or nil
		Theme.Repaint(p)
	end
	local framed = p.psFramed
	local S = framed and style()
	local padX, headH, gap = pads(p)
	head:ClearAllPoints()
	if S then
		-- the tracker's title row
		head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -S.titleY)
		head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -S.titleY)
		head:SetHeight(S.titleH)
		-- over the border art (its top corners), as the game's own title row and close button
		head:SetFrameLevel(p:GetFrameLevel() + 21)
	else
		head:SetFrameLevel(p:GetFrameLevel() + 1)
		head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
		head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
		head:SetHeight(headH)
	end
	p.body:ClearAllPoints()
	p.body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", padX, -gap)
	p.body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -padX, -gap)
	head.Bg:SetShown(kit and not framed)
	if framed then
		-- the tracker's own header: its gold name centred in the metal's title row, its icon buttons
		local tf = fontObj(S.titleFont, "GameFontNormal")
		if tf then head.Title:SetFontObject(tf) end
		local r, g, b
		if Theme.SavannaTitleColor then
			r, g, b = Theme.SavannaTitleColor(S.titleColor)
		elseif type(S.titleColor) == "table" then
			r, g, b = S.titleColor[1], S.titleColor[2], S.titleColor[3]
		end
		if Theme.ApplyTextColor then
			Theme.ApplyTextColor(head.Title, r, g, b)
		elseif type(r) == "number" and type(g) == "number" and type(b) == "number" then
			head.Title:SetTextColor(r, g, b)
		end
		head.Title:SetJustifyH("CENTER")
		head.Toggle:SetSize(S.btnSize, S.btnSize)
		head.Toggle:ClearAllPoints()
		head.Toggle:SetPoint("RIGHT", head, "RIGHT", -S.btnInset, 0)
		W.SetIcon(head.Toggle, isOpen(p) and "chevron-up" or "chevron-down")
	elseif kit then
		head.Bg:SetAtlas("ui-questtracker-primary-objective-header", false)
		local hf = fontObj("ObjectiveTrackerHeaderFont", "GameFontNormalMed2", "GameFontNormal")
		if hf then head.Title:SetFontObject(hf) end
		head.Title:SetTextColor(1, 0.82, 0)
		head.Title:SetJustifyH("LEFT")
		local a = isOpen(p) and "ui-questtrackerbutton-collapse-all" or "ui-questtrackerbutton-expand-all"
		head.Min:SetNormalAtlas(a)
		head.Min:SetPushedAtlas(a .. "-pressed")
	else
		Theme.Font(head.Title, "heading")
		W.Color(head.Title, "title")
		W.SetIcon(head.Toggle, isOpen(p) and "chevron-up" or "chevron-down")
	end
	if not framed then
		head.Toggle:SetSize(20, 20)
		head.Toggle:ClearAllPoints()
		head.Toggle:SetPoint("RIGHT", head, "RIGHT", -4, 0)
	end
	head.Min:SetShown(kit and not framed and not p.inTab)
	head.Toggle:SetShown((framed or not kit) and not p.inTab)
	head:EnableMouse(not p.inTab)
	local grab = head.Grab
	if not grab then
		head.Title:ClearAllPoints()
		if framed then
			head.Title:SetPoint("LEFT", head, "LEFT", padX, 0)
			head.Title:SetPoint("RIGHT", head, "RIGHT", -padX, 0)
		else
			head.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
			head.Title:SetPoint("RIGHT", head, "RIGHT", -30, 0)
		end
	end
	if grab and framed then
		-- centred over the whole row, clear of the buttons on its right (the same inset both sides)
		local free = detached(p)
		grab:SetShown(free)
		grab:ClearAllPoints()
		grab:SetPoint("RIGHT", head.Toggle, "LEFT", -2, 0)
		local reserve = S.btnInset + S.btnSize + (free and (2 + grab:GetWidth()) or 0) + 4
		local inset = max(padX, reserve)
		head.Title:ClearAllPoints()
		head.Title:SetPoint("LEFT", head, "LEFT", inset, 0)
		head.Title:SetPoint("RIGHT", head, "RIGHT", -inset, 0)
	elseif grab then
		local free = detached(p)
		grab:SetShown(free)
		grab:ClearAllPoints()
		if kit then
			grab:SetPoint("RIGHT", head.Min, "LEFT", -2, 0)
		else
			grab:SetPoint("RIGHT", head.Toggle, "LEFT", -2, 0)
		end
		head.Title:ClearAllPoints()
		head.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
		if free then
			head.Title:SetPoint("RIGHT", grab, "LEFT", -6, 0)
		else
			head.Title:SetPoint("RIGHT", head, "RIGHT", -30, 0)
		end
	end
end

local function toggle(p)
	ns.Set(p.openKey, not isOpen(p))
end

local function newPanel(name, title, openKey)
	local p = CreateFrame("Frame", name, UIParent)
	p:SetClampedToScreen(true)
	p:EnableMouse(true)
	p:SetSize(300, HEAD_H)
	p.openKey = openKey
	p.psLight = true
	p.psGuide = true
	p.psSavanna = true  -- part of the tracker: the second theme (Savanna) dresses it when chosen
	Theme.Skin(p, "window")
	local head = CreateFrame("Button", nil, p)
	head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
	head:SetHeight(HEAD_H)
	head:RegisterForClicks("LeftButtonUp")
	head:SetScript("OnClick", function() toggle(p) end)
	head.Bg = head:CreateTexture(nil, "BACKGROUND")
	head.Bg:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
	head.Bg:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
	head.Bg:Hide()
	head.Title = W.Text(head, "heading", "title")
	head.Title:SetText(title)
	head.Toggle = W.IconButton(head, "chevron-up", 20, L["Collapse or expand"], function() toggle(p) end, 10)
	head.Toggle:SetPoint("RIGHT", head, "RIGHT", -4, 0)
	head.Min = CreateFrame("Button", nil, head)
	head.Min:SetSize(18, 19)
	head.Min:SetPoint("RIGHT", head, "RIGHT", -6, 0)
	head.Min:SetNormalAtlas("ui-questtrackerbutton-collapse-all")
	head.Min:SetPushedAtlas("ui-questtrackerbutton-collapse-all-pressed")
	head.Min:SetHighlightAtlas("ui-questtrackerbutton-red-highlight", "ADD")
	head.Min:SetScript("OnClick", function() toggle(p) end)
	head.Min:Hide()
	head.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
	head.Title:SetPoint("RIGHT", head, "RIGHT", -30, 0)
	p.head = head
	p.psPaintHead = function(self) paintHead(self) end
	p.body = CreateFrame("Frame", nil, p)
	p.body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", PAD, -2)
	p.body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -PAD, -2)
	p.body:SetHeight(1)
	p.lines = {}
	p:SetScript("OnSizeChanged", function(self, w)
		if self.psW and math.abs((w or 0) - self.psW) > 0.5 then TP.Mark() end
	end)
	p:Hide()
	return p
end

local function line(p, i, role, color)
	local fs = p.lines[i]
	if not fs then
		fs = W.Text(p.body, role, color)
		fs:SetWordWrap(true)
		fs:SetJustifyV("TOP")
		p.lines[i] = fs
	end
	Theme.Font(fs, role)
	W.Color(fs, color)
	fs:Show()
	return fs
end

local function pair(p, i)
	p.pairs = p.pairs or {}
	local r = p.pairs[i]
	if not r then
		r = {}
		r.L = W.Text(p.body, "small", "textDim")
		r.V = W.Text(p.body, "number", "text")
		r.V:SetJustifyH("RIGHT")
		p.pairs[i] = r
	end
	r.L:Show(); r.V:Show()
	return r
end

---------------------------------------------------------------------------
-- NPC & Tips
---------------------------------------------------------------------------

local LT = (Enum and Enum.TooltipDataLineType) or {}
local LINE_NAME, LINE_BINDING = LT.UnitName or 2, LT.ItemBinding or 20
local LINE_FLAVOR, LINE_USE, LINE_LEVEL = LT.FlavorText or 37, LT.ItemSpellTriggerOnUse or 44, LT.UnitLevel or 47
local FACTS_MAX = 150

local isSecret = (ns.Compat and ns.Compat.IsSecret) or function() return false end
local function plain(v)
	if type(v) ~= "string" or isSecret(v) or v == "" then return nil end
	return v
end

local npcFacts, npcCount = {}, 0
local itemFacts, itemCount = {}, 0
local wantNpc
local wantItems = {}

local function npcIdOf(unit)
	local guid = readable(UnitGUID(unit))
	if type(guid) ~= "string" or isSecret(guid) then return nil end
	local kind, _, _, _, _, id = strsplit("-", guid)
	if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
	return nil
end

local unitInfo

local function learnNpc(unit, id)
	if npcFacts[id] then return false end
	local get = C_TooltipInfo and C_TooltipInfo.GetUnit
	local sub
	if get then
		local ok, data = pcall(get, unit)
		local lines = ok and type(data) == "table" and data.lines
		if type(lines) == "table" then
			local nameAt, levelAt
			for i, l in ipairs(lines) do
				if type(l) == "table" then
					if l.type == LINE_NAME and not nameAt then nameAt = i end
					if l.type == LINE_LEVEL and not levelAt then levelAt = i end
				end
			end
			if nameAt and levelAt and levelAt > nameAt + 1 then
				local l = lines[nameAt + 1]
				if (l.type == nil or l.type == 0) then sub = plain(l.leftText) end
			end
		end
	end
	local u = unitInfo(unit)
	local kind = u and u.kindText or nil
	if not sub and not kind then return false end
	if npcCount >= FACTS_MAX then npcFacts, npcCount = {}, 0 end
	npcFacts[id] = { sub = sub, kind = kind }
	npcCount = npcCount + 1
	return true
end

local function meet(unit)
	if not wantNpc or npcFacts[wantNpc] then return end
	if not (UnitExists and readable(UnitExists(unit))) or readable(UnitIsPlayer(unit)) ~= false then return end
	if npcIdOf(unit) == wantNpc and learnNpc(unit, wantNpc) then TP.Mark() end
end

local function itemLines(id)
	local f = itemFacts[id]
	if f then return f end
	local I = C_Item
	if I and I.IsItemDataCachedByID and not I.IsItemDataCachedByID(id) then
		if I.RequestLoadItemDataByID then pcall(I.RequestLoadItemDataByID, id) end
		wantItems[id] = true
		return nil
	end
	local get = C_TooltipInfo and C_TooltipInfo.GetItemByID
	if not get then return nil end
	local ok, data = pcall(get, id)
	local lines = ok and type(data) == "table" and data.lines
	if type(lines) ~= "table" then return nil end
	local first = lines[1]
	if type(first) ~= "table" or plain(first.leftText) == nil or first.leftText == RETRIEVING_ITEM_INFO then
		wantItems[id] = true
		return nil
	end
	local out = {}
	for _, l in ipairs(lines) do
		local text = type(l) == "table" and plain(l.leftText)
		if text then
			if l.type == LINE_BINDING and type(ITEM_BIND_QUEST) == "string" and text == ITEM_BIND_QUEST then
				out[#out + 1] = { text, "dim" }
			elseif type(ITEM_STARTS_QUEST) == "string" and text == ITEM_STARTS_QUEST then
				out[#out + 1] = { text, "dim" }
			elseif l.type == LINE_USE then
				out[#out + 1] = { text, "use" }
			elseif l.type == LINE_FLAVOR then
				out[#out + 1] = { text, "flavor" }
			end
		end
	end
	if itemCount >= FACTS_MAX then itemFacts, itemCount = {}, 0 end
	f = { lines = out }
	itemFacts[id] = f
	itemCount = itemCount + 1
	wantItems[id] = nil
	return f
end

local function whereWords(map, x, y)
	local zone = UI.MapName and UI.MapName(map) or nil
	local inner
	local at = C_Map and C_Map.GetMapInfoAtPosition
	if at and type(x) == "number" and type(y) == "number" then
		local ok, info = pcall(at, map, x / 100, y / 100)
		local name = ok and type(info) == "table" and info.mapID ~= map and plain(info.name)
		if name and name ~= zone then inner = name end
	end
	if inner and zone then return format(L["In %s, %s"], inner, zone) end
	if zone then return format(L["In %s"], zone) end
	return nil
end

local ROLE_OF = { sethome = L["Innkeeper"], getfp = L["Flight master"], vendor = L["Vendor"], buy = L["Vendor"], train = L["Trainer"] }
local function roleWords(accepts, turnins, roles)
	local parts = {}
	for _, r in ipairs(roles) do parts[#parts + 1] = r end
	if accepts > 0 then parts[#parts + 1] = accepts == 1 and L["1 quest to accept"] or format(L["%d quests to accept"], accepts) end
	if turnins > 0 then parts[#parts + 1] = turnins == 1 and L["1 quest to turn in"] or format(L["%d quests to turn in"], turnins) end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end

local function stepInfo()
	local E = ns.Engine
	if not (E and E.GetGuide and E.GetGuide()) then return nil end
	local G = GF()
	local index = (G and G.ShownStep and G.ShownStep()) or (E.GetStepIndex and E.GetStepIndex())
	local v = index and E.GetStepView and E.GetStepView(index)
	if not v then return nil end
	local groups, focus = v.groups or {}, v.focus
	local g = focus and groups[focus] or groups[1]
	local out = { tips = {}, items = {} }
	if g and (g.kind == "npc" or g.kind == "object") then
		out.npc = g.npc
		out.name = (g.npc and ns.Names and ns.Names.Npc and ns.Names.Npc(g.npc)) or g.name
		out.kindText = g.kind == "object" and L["Object"] or nil
		out.map, out.x, out.y = g.map, g.x, g.y
	end
	if not out.name then out.name = v.title end
	local cur = v.current and v.goals and v.goals[v.current]
	if not out.map and cur then out.map, out.x, out.y = cur.map, cur.x, cur.y end
	if not out.npc and cur and cur.npc then
		out.npc = cur.npc
		out.name = cur.npcName or out.name
	end
	local seen = {}
	local function add(t)
		if type(t) == "string" and t ~= "" and not seen[t] and #out.tips < 6 then
			seen[t] = true
			out.tips[#out.tips + 1] = t
		end
	end
	local list = (g and g.goals) or {}
	local accepts, turnins, roles, roleSeen = 0, 0, {}, {}
	local itemSeen = {}
	local function addItem(id, src)
		if type(id) ~= "number" or itemSeen[id] or #out.items >= 3 then return end
		itemSeen[id] = true
		out.items[#out.items + 1] = { id = id, src = src }
	end
	local groupLines = {}
	for _, gi in ipairs(list) do
		local gv = v.goals and v.goals[gi]
		if gv and gv.status ~= "na" and gv.status ~= "done" and gv.status ~= "skipped" then
			if gv.t == "accept" then accepts = accepts + 1 elseif gv.t == "turnin" then turnins = turnins + 1 end
			local role = ROLE_OF[gv.t]
			if role and not roleSeen[role] then roleSeen[role] = true; roles[#roles + 1] = role end
			if gv.item and (gv.t == "collect" or gv.t == "use" or gv.t == "buy" or gv.t == "destroy" or gv.t == "accept") then
				addItem(gv.item, gv.source)
			end
			local gl = UI.GroupLine and UI.GroupLine(gv)
			if gl then groupLines[#groupLines + 1] = gl end
			local el = UI.EscortLine and UI.EscortLine(gv)
			if el then groupLines[#groupLines + 1] = el end
		end
	end
	if cur and cur.item and #out.items == 0 and cur.status ~= "na" then addItem(cur.item, cur.source) end
	if out.npc or (g and g.kind == "object") then out.role = roleWords(accepts, turnins, roles) end
	for _, gl in ipairs(groupLines) do add(gl) end
	add(v.note)
	for _, gi in ipairs(list) do
		local gv = v.goals and v.goals[gi]
		if gv and gv.status ~= "na" and gv.status ~= "done" and gv.status ~= "skipped" then
			if gv.t == "note" then add(gv.text) end
			add(gv.note)
			add(gv.hearthText)
		end
	end
	if not out.npc and #out.tips == 0 and #out.items == 0 and (type(out.name) ~= "string" or out.name == "") then return nil end
	if type(out.name) ~= "string" then out.name = "" end
	return out
end

local CLASSIFICATION = { elite = L["Elite"], rareelite = L["Rare elite"], rare = L["Rare"], worldboss = L["Boss"] }

unitInfo = function(unit)
	if not (UnitExists and readable(UnitExists(unit))) then return nil end
	if readable(UnitIsPlayer(unit)) ~= false then return nil end
	local name = readable(UnitName(unit))
	if type(name) ~= "string" or name == "" then return nil end
	local out = { name = name, unit = unit, tips = {} }
	local guid = readable(UnitGUID(unit))
	if type(guid) == "string" then
		local kind, _, _, _, _, id = strsplit("-", guid)
		if kind == "Creature" or kind == "Vehicle" then out.npc = tonumber(id) end
	end
	local parts = {}
	local lv = readable(UnitLevel(unit))
	if type(lv) == "number" then parts[#parts + 1] = lv > 0 and format(L["Level %d"], lv) or (L["Level"] .. " ??") end
	local cl = readable(UnitClassification(unit))
	local word = type(cl) == "string" and CLASSIFICATION[cl]
	if word then parts[#parts + 1] = word end
	local ct = readable(UnitCreatureType(unit))
	if type(ct) == "string" and ct ~= "" then parts[#parts + 1] = ct end
	out.kindText = #parts > 0 and table.concat(parts, "  ") or nil
	out.where = unit == "target" and L["Your target"] or L["Your focus"]
	return out
end

local function placeText(info)
	if info.where then return info.where end
	if not info.map then return nil end
	return whereWords(info.map, info.x, info.y)
end

local function sourceWords(src)
	if type(src) ~= "table" or src.inText or type(src.name) ~= "string" or src.name == "" then return nil end
	local who = src.name
	if src.also then who = format(L["%s or %s"], who, src.also) end
	if src.kind == "npc" and src.enemy then return format(L["Dropped by %s"], who) end
	return format(L["From %s"], who)
end

local function itemIcon(p, i)
	p.icons = p.icons or {}
	local t = p.icons[i]
	if not t then
		t = p.body:CreateTexture(nil, "ARTWORK")
		t:SetSize(16, 16)
		t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		p.icons[i] = t
	end
	return t
end

local function setModel(p, info)
	local m = p.Model
	local shown = false
	if info.npc or info.unit then
		m:Show()
		local ok
		if info.npc then
			ok = pcall(m.SetCreature, m, info.npc)
		else
			ok = pcall(m.SetUnit, m, info.unit)
		end
		if ok then
			m.psFacing, m.psZoom = 0, 1
			pcall(m.SetPortraitZoom, m, 0)
			pcall(m.SetCamDistanceScale, m, 1)
			pcall(m.SetFacing, m, 0)
			shown = true
		end
	end
	if not shown then
		pcall(m.ClearModel, m)
		m:Hide()
	end
	return shown
end

function detached(p) return p == panels[1] and ns.Get("ui.npcDetached") == true end

local function npcClamp(w, h)
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local maxW, maxH = NPC_MAX_W, NPC_MAX_H
	if sw and sw > 0 then maxW = min(maxW, floor(sw - 20)) end
	if sh and sh > 0 then maxH = min(maxH, floor(sh - 20)) end
	w = min(maxW, max(NPC_MIN_W, floor((w or 260) + 0.5)))
	h = min(maxH, max(NPC_MIN_H, floor((h or 340) + 0.5)))
	return w, h
end

local function npcSave(np)
	if not np or not detached(np) then return end
	local l, t = np:GetLeft(), np:GetTop()
	if not (l and t) then return end
	ns.Set("ui.npcX", floor(l + 0.5))
	ns.Set("ui.npcY", floor(t + 0.5))
	if isOpen(np) then
		ns.Set("ui.npcW", floor(np:GetWidth() + 0.5))
		ns.Set("ui.npcH", floor(np:GetHeight() + 0.5))
	end
end

local function npcPlace(np, host)
	np:ClearAllPoints()
	local x, y = ns.Get("ui.npcX"), ns.Get("ui.npcY")
	if type(x) == "number" and type(y) == "number" then
		np:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	elseif host then
		np:SetPoint("TOPRIGHT", host, "TOPLEFT", -GAP, 0)
	else
		np:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
	local w, h = ns.Get("ui.npcW"), ns.Get("ui.npcH")
	w, h = npcClamp(type(w) == "number" and w or 260, type(h) == "number" and h or 340)
	np:SetSize(w, h)
end

local function layoutNpc(p, width)
	local info = stepInfo() or unitInfo("target") or unitInfo("focus")
		or { name = "", tips = {}, empty = true }
	p.head.Title:SetText(L["NPC & Tips"])
	for _, fs in ipairs(p.lines) do fs:Hide() end
	if p.icons then for _, t in ipairs(p.icons) do t:Hide() end end
	if p.BigIcon then p.BigIcon:Hide() end
	wantNpc = not info.unit and info.npc or nil
	if wantNpc then meet("target") end
	local open = isOpen(p)
	p.body:SetShown(open)
	local padX, headH, gap, padB = pads(p)
	if p.Grip then
		p.Grip:SetShown(open and detached(p) and not npcLocked())
		p:SetMovable(detached(p) and not npcLocked())
		-- inside the tracker's frame (over its metal) when it wears it
		local S = p.psFramed and style()
		local inX, inY = S and (S.fill + 2) or 1, S and (S.fill + 2) or 1
		p.Grip:ClearAllPoints()
		p.Grip:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -inX, inY)
		p.Grip:SetFrameLevel(p:GetFrameLevel() + (S and 25 or 10))
	end
	if not open then
		pcall(p.Model.ClearModel, p.Model)
		p.psModelKey = nil
		return headH
	end
	local inner = max(60, width - padX * 2)
	local y, n, used = 0, 0, {}
	local function put(role, color, text, w, center)
		n = n + 1
		local fs = line(p, n, role, color)
		fs:SetWidth(w)
		fs:SetJustifyH(center and "CENTER" or "LEFT")
		fs:SetText(text)
		used[#used + 1] = { fs, y }
		y = y + max(12, floor(fs:GetStringHeight() + 0.5)) + LINE_GAP
	end
	if info.empty then
		put("small", "textDim", L["No NPC or tips for this step. Target an NPC to see it here."], inner)
	else
		local name = info.name
		local first = info.items and info.items[1]
		if (not name or name == "") and first then
			name = (ns.Names and ns.Names.Item and ns.Names.Item(first.id)) or (C_Item and C_Item.GetItemNameByID and plain(C_Item.GetItemNameByID(first.id))) or ""
		end
		put("name", "npc", name or "", inner, true)
		if #info.tips > 0 then
			y = y + 2
			local dash = "\226\128\162 "
			for _, t in ipairs(info.tips) do put("note", "text", dash .. t, inner) end
		end
	end
	local textH = y
	local imgH = 0
	local showImg = ns.Get("ui.npcModel") ~= false
	local modelKey = showImg and (info.npc and ("n" .. info.npc) or (info.unit and ("u" .. info.name))) or nil
	local icon
	if showImg and not modelKey and not info.empty and info.items and info.items[1] then
		local C = ns.Compat
		icon = C and C.ItemIcon and C.ItemIcon(info.items[1].id)
	end
	if modelKey or icon then
		if detached(p) then
			imgH = max(60, floor(p:GetHeight() - headH - gap - padB - textH - 6))
		else
			imgH = min(240, floor(inner * 0.8))
		end
	end
	local m = p.Model
	local hasModel = false
	if modelKey then
		if modelKey ~= p.psModelKey or not m:IsShown() then
			hasModel = setModel(p, info)
			p.psModelKey = hasModel and modelKey or nil
		else
			hasModel = true
		end
	else
		pcall(m.ClearModel, m)
		m:Hide()
		p.psModelKey = nil
	end
	if hasModel then
		m:ClearAllPoints()
		m:SetPoint("TOP", p.body, "TOP", 0, 0)
		m:SetSize(inner, imgH)
	elseif icon then
		if not p.BigIcon then
			p.BigIcon = p.body:CreateTexture(nil, "ARTWORK")
			p.BigIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		end
		local sz = min(inner, imgH, 128)
		p.BigIcon:SetTexture(icon)
		p.BigIcon:SetSize(sz, sz)
		p.BigIcon:ClearAllPoints()
		p.BigIcon:SetPoint("TOP", p.body, "TOP", 0, -floor((imgH - sz) / 2))
		p.BigIcon:Show()
	else
		imgH = 0
	end
	local off = imgH > 0 and (imgH + 6) or 0
	for _, u in ipairs(used) do
		u[1]:ClearAllPoints()
		u[1]:SetPoint("TOPLEFT", p.body, "TOPLEFT", 0, -(u[2] + off))
	end
	y = textH + off
	p.body:SetHeight(max(1, y))
	return floor(headH + gap + y + padB - LINE_GAP + 0.5)
end


---------------------------------------------------------------------------
-- Statistics
---------------------------------------------------------------------------

local function statRows()
	local rows = {}
	local function add(label, value) rows[#rows + 1] = { label, value } end
	local Q = ns.QoL
	local st = Q and Q.GetXPStats and Q.GetXPStats()
	if st then
		if st.maxed then
			add(L["Level"], format("%d", st.level or 0))
		else
			add(L["Level"], format("%d  (%.1f%%)", st.level or 0, st.percent or 0))
			add(L["XP to level"], short(st.remaining))
			add(L["XP per hour"], st.rate and st.rate > 0 and short(st.rate) or "-")
			add(L["Time to level"], st.timeToLevel and duration(st.timeToLevel) or "-")
			if st.killsToLevel then add(L["Kills to level"], format("%d", st.killsToLevel)) end
			if st.questsToLevel then add(L["Quests to level"], format("%d", st.questsToLevel)) end
			if (st.rested or 0) > 0 then add(L["Rested XP"], format("%s  (%.0f%%)", short(st.rested), st.restedPercent or 0)) end
			add(L["Time on this level"], duration(st.levelSeconds))
		end
		add(L["Session time"], duration(st.sessionSeconds))
		add(L["XP this session"], short(st.sessionXP))
		add(L["Quests turned in"], format("%d", st.sessionQuests or 0))
		add(L["Kills"], format("%d", st.sessionKills or 0))
	end
	local now = money()
	if now and session.money then
		local d = now - session.money
		add(L["Gold this session"], moneyText(d))
		local secs = session.start and (GetTime() - session.start) or 0
		if secs >= 300 and d ~= 0 then add(L["Gold per hour"], moneyText(floor(d / secs * 3600))) end
	end
	local E = ns.Engine
	if E and E.GetGuide and E.GetGuide() and E.GetProgress then
		local ok, done, total = pcall(E.GetProgress)
		if ok and type(done) == "number" and type(total) == "number" and total > 0 then
			add(L["Guide progress"], format("%d / %d  (%d%%)", done, total, floor(done / total * 100 + 0.5)))
		end
	end
	return rows
end

local layoutStatsXp
local function layoutStats(p, width)
	p.head.Title:SetText(L["Statistics"])
	if p.pairs then for _, r in ipairs(p.pairs) do r.L:Hide(); r.V:Hide() end end
	local open = isOpen(p)
	p.body:SetShown(open)
	local padX, headH, gap, padB = pads(p)
	if not open then return headH end
	local inner = max(60, width - padX * 2)
	local rows = statRows()
	local need, lineH = 0, 13
	for i, row in ipairs(rows) do
		local r = pair(p, i)
		r.L:SetWordWrap(false); r.V:SetWordWrap(false)
		r.L:SetWidth(0); r.V:SetWidth(0)
		r.L:SetText(row[1]); r.V:SetText(row[2])
		r.lw, r.vw = textWidth(r.L), textWidth(r.V)
		need = max(need, r.lw + PAIR_GAP + r.vw)
		lineH = max(lineH, floor(r.V:GetStringHeight() + 0.5), floor(r.L:GetStringHeight() + 0.5))
	end
	local cols = 1
	if p.inTab then
		cols = #rows > 1 and 2 or 1
		inner = max(TAB_MIN_W - padX * 2, cols * need + (cols - 1) * COL_GAP)
		p.tabW = inner + padX * 2
	else
		for n = 4, 2, -1 do
			if n * need + (n - 1) * COL_GAP <= inner then cols = n; break end
		end
	end
	local colW = floor((inner - (cols - 1) * COL_GAP) / cols)
	local y = 0
	for i in ipairs(rows) do
		local r = p.pairs[i]
		local c = (i - 1) % cols
		local x = c * (colW + COL_GAP)
		r.L:ClearAllPoints(); r.V:ClearAllPoints()
		r.L:SetPoint("TOPLEFT", p.body, "TOPLEFT", x, -y)
		r.V:SetPoint("TOPLEFT", p.body, "TOPLEFT", x + colW - r.vw, -y)
		r.V:SetWidth(r.vw)
		r.L:SetWidth(max(20, min(r.lw, colW - r.vw - PAIR_GAP)))
		if c == cols - 1 or i == #rows then y = y + lineH + LINE_GAP end
	end
	p.statCols = cols
	local barH = layoutStatsXp(p, inner, y)
	if barH > 0 then
		y = y + barH + (p.psFramed and 0 or BAR_PAD)
		p.body:SetHeight(max(1, y))
		return floor(headH + gap + y + padB + 0.5)
	end
	p.body:SetHeight(max(1, y))
	return floor(headH + gap + y + padB - LINE_GAP + 0.5)
end

local function num(n) return (BreakUpLargeNumbers and BreakUpLargeNumbers(n)) or tostring(n) end
local function pct(a, b) return (b and b > 0) and format("%.1f%%", a / b * 100) or "" end

local function call(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end

local BARS = {}

BARS[1] = { key = "ui.xpBar", inStats = true, color = { 0.58, 0.0, 0.55 }, rest = { 0.0, 0.39, 0.88, 0.6 },
	read = function()
		local G = GameRulesUtil
		if G and G.CanShowExperienceBar then
			if not call(G.CanShowExperienceBar) then return nil end
		elseif call(IsXPUserDisabled) then return nil end
		local cur, mx = readable(call(UnitXP, "player")), readable(call(UnitXPMax, "player"))
		if type(cur) ~= "number" or type(mx) ~= "number" or mx <= 0 then return nil end
		local rested = readable(call(GetXPExhaustion))
		rested = type(rested) == "number" and rested or 0
		local lv = readable(call(UnitLevel, "player"))
		local lines = { format(L["%s / %s XP (%s)"], num(cur), num(mx), pct(cur, mx)), format(L["%s XP to level"], num(mx - cur)) }
		if rested > 0 then lines[#lines + 1] = format(L["Rested: %s XP (%s)"], num(rested), pct(rested, mx)) end
		return cur, mx, rested, format(L["Level %d"], type(lv) == "number" and lv or 0), lines
	end }

BARS[2] = { key = "ui.repBar", color = { 0.0, 0.6, 0.1 },
	read = function()
		local R = C_Reputation
		local d = R and call(R.GetWatchedFactionData)
		if type(d) ~= "table" or not d.factionID or d.factionID == 0 or d.name == "" then return nil end
		local id = d.factionID
		local lo, hi, v = d.currentReactionThreshold or 0, d.nextReactionThreshold or 1, d.currentStanding or 0
		local color = FACTION_BAR_COLORS and FACTION_BAR_COLORS[d.reaction]
		local rank = _G["FACTION_STANDING_LABEL" .. tostring(d.reaction)]
		if call(R.IsFactionParagonForCurrentPlayer, id) then
			local cv, th = call(R.GetFactionParagonInfo, id)
			if cv and th and th > 0 then lo, hi, v = 0, th, cv % th end
		elseif call(R.IsMajorFaction, id) and C_MajorFactions then
			local m = call(C_MajorFactions.GetMajorFactionData, id)
			if type(m) == "table" then
				lo, hi, v = 0, m.renownLevelThreshold or 1, m.renownReputationEarned or 0
				rank = format(L["Renown %d"], m.renownLevel or 0)
				color = { r = 0.0, g = 0.75, b = 0.95 }
			end
		elseif C_GossipInfo and C_GossipInfo.GetFriendshipReputation then
			local f = call(C_GossipInfo.GetFriendshipReputation, id)
			if type(f) == "table" and (f.friendshipFactionID or 0) > 0 then
				if f.nextThreshold then lo, hi, v = f.reactionThreshold or 0, f.nextThreshold, f.standing or 0 else lo, hi, v = 0, 1, 1 end
				rank = f.reaction
			end
		end
		local mx, cur = max(1, hi - lo), max(0, v - lo)
		local c = color and { color.r, color.g, color.b } or nil
		return cur, mx, 0, d.name, { (rank and (rank .. "  ") or "") .. format("%s / %s (%s)", num(cur), num(mx), pct(cur, mx)) }, c
	end }

BARS[3] = { key = "ui.honorBar", color = { 1.0, 0.71, 0.0 },
	read = function()
		local show = call(IsWatchingHonorAsXP) or (C_PvP and call(C_PvP.IsActiveBattlefield)) or call(IsInActiveWorldPVP)
		if not show then return nil end
		local cur, mx = readable(call(UnitHonor, "player")), readable(call(UnitHonorMax, "player"))
		if type(cur) ~= "number" or type(mx) ~= "number" or mx <= 0 then return nil end
		local lv = readable(call(UnitHonorLevel, "player"))
		return cur, mx, 0, format(L["Honor level %d"], type(lv) == "number" and lv or 0), { format("%s / %s (%s)", num(cur), num(mx), pct(cur, mx)) }
	end }

BARS[4] = { key = "ui.artifactBar", color = { 0.9, 0.8, 0.5 },
	read = function()
		local A = C_ArtifactUI
		if A and call(HasArtifactEquipped) and not call(A.IsEquippedArtifactMaxed) and not call(A.IsEquippedArtifactDisabled)
			and type(ArtifactBarGetNumArtifactTraitsPurchasableFromXP) == "function" then
			local _, _, name, _, total, spent, _, _, _, _, _, _, tier = call(function() return A.GetEquippedArtifactInfo() end)
			if type(total) == "number" then
				local _, xp, nextXP = call(ArtifactBarGetNumArtifactTraitsPurchasableFromXP, spent, total, tier)
				if type(xp) == "number" and type(nextXP) == "number" and nextXP > 0 then
					return xp, nextXP, 0, type(name) == "string" and name or L["Artifact power"], { format("%s / %s (%s)", num(xp), num(nextXP), pct(xp, nextXP)) }
				end
			end
		end
		local Z = C_AzeriteItem
		local loc = Z and call(Z.FindActiveAzeriteItem)
		if loc and not call(Z.IsAzeriteItemAtMaxLevel) and loc.IsEquipmentSlot and call(loc.IsEquipmentSlot, loc) and call(Z.IsAzeriteItemEnabled, loc) then
			local xp, tot = call(Z.GetAzeriteItemXPInfo, loc)
			if type(xp) == "number" and type(tot) == "number" and tot > 0 then
				return xp, tot, 0, L["Azerite power"], { format("%s / %s (%s)", num(xp), num(tot), pct(xp, tot)) }
			end
		end
		return nil
	end }

local function barTooltip(self)
	local d = self.psData
	if not d then return end
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(d.title or "", 1, 0.82, 0)
	for _, l in ipairs(d.lines or {}) do GameTooltip:AddLine(l, 1, 1, 1) end
	GameTooltip:Show()
end

local function newBar(p, i)
	local b = CreateFrame("StatusBar", nil, p)
	b:SetStatusBarTexture(Theme.Media("white"))
	b:SetMinMaxValues(0, 1)
	b:EnableMouse(true)
	b:SetHitRectInsets(0, 0, -BAR_PAD, -BAR_PAD)
	b.Bg = b:CreateTexture(nil, "BACKGROUND")
	b.Bg:SetAllPoints()
	b.Bg:SetColorTexture(0, 0, 0, 0.55)
	b.Rest = b:CreateTexture(nil, "BORDER")
	b.Rest:SetTexture(Theme.Media("white"))
	b.Rest:Hide()
	b:SetScript("OnEnter", barTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	p.bars[i] = b
	return b
end

local function layoutBars(p, width)
	local inner = max(60, width - BAR_PAD * 2)
	local y, n = BAR_PAD, 0
	for i, def in ipairs(BARS) do
		if def.inStats then
			if p.bars[i] then p.bars[i]:Hide() end
		else
		local b = p.bars[i] or newBar(p, i)
		local cur, mx, rested, title, lines, color
		if ns.Get(def.key) then
			local ok
			ok, cur, mx, rested, title, lines, color = pcall(def.read)
			if not ok then cur = nil end
		end
		if cur and mx then
			n = n + 1
			local c = color or def.color
			b:SetStatusBarColor(c[1], c[2], c[3], 1)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", p, "TOPLEFT", BAR_PAD, -y)
			b:SetSize(inner, BAR_H)
			b:SetMinMaxValues(0, mx)
			b:SetValue(min(cur, mx))
			if def.rest and (rested or 0) > 0 then
				local x0 = inner * min(cur, mx) / mx
				local x1 = inner * min(mx, cur + rested) / mx
				b.Rest:ClearAllPoints()
				b.Rest:SetPoint("TOPLEFT", b, "TOPLEFT", x0, 0)
				b.Rest:SetSize(max(1, x1 - x0), BAR_H)
				b.Rest:SetVertexColor(def.rest[1], def.rest[2], def.rest[3], def.rest[4])
				b.Rest:SetShown(x1 - x0 >= 1)
			else
				b.Rest:Hide()
			end
			b.psData = { title = title, lines = lines }
			b:Show()
			y = y + BAR_H + BAR_GAP
		else
			b.psData = nil
			b:Hide()
		end
		end
	end
	if n == 0 then return nil end
	return floor(y - BAR_GAP + BAR_PAD + 0.5)
end

local STATS_XP_H = 8
layoutStatsXp = function(p, inner, y)
	local b = p.XpBar
	if not b then
		b = CreateFrame("StatusBar", nil, p.body)
		b:SetStatusBarTexture(Theme.Media("white"))
		b:SetMinMaxValues(0, 1)
		b:EnableMouse(true)
		b:SetHitRectInsets(0, 0, -BAR_PAD, -BAR_PAD)
		b.Bg = b:CreateTexture(nil, "BACKGROUND")
		b.Bg:SetAllPoints()
		b.Bg:SetColorTexture(0, 0, 0, 0.55)
		b.Rest = b:CreateTexture(nil, "BORDER")
		b.Rest:SetTexture(Theme.Media("white"))
		b.Rest:Hide()
		b:SetScript("OnEnter", barTooltip)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		p.XpBar = b
	end
	local def = BARS[1]
	local cur, mx, rested, title, lines
	if ns.Get("ui.xpBar") and def and def.read then
		local ok
		ok, cur, mx, rested, title, lines = pcall(def.read)
		if not ok then cur = nil end
	end
	if not (cur and mx) then
		b:Hide()
		return 0
	end
	local c = def.color
	b:SetStatusBarColor(c[1], c[2], c[3], 1)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", p.body, "TOPLEFT", 0, -y)
	b:SetSize(inner, STATS_XP_H)
	b:SetMinMaxValues(0, mx)
	b:SetValue(min(cur, mx))
	if def.rest and (rested or 0) > 0 then
		local x0 = inner * min(cur, mx) / mx
		local x1 = inner * min(mx, cur + rested) / mx
		b.Rest:ClearAllPoints()
		b.Rest:SetPoint("TOPLEFT", b, "TOPLEFT", x0, 0)
		b.Rest:SetSize(max(1, x1 - x0), STATS_XP_H)
		b.Rest:SetVertexColor(def.rest[1], def.rest[2], def.rest[3], def.rest[4])
		b.Rest:SetShown(x1 - x0 >= 1)
	else
		b.Rest:Hide()
	end
	b.psData = { title = title, lines = lines }
	b:Show()
	return STATS_XP_H
end

---------------------------------------------------------------------------
-- The Statistics pull-out tab (ui.statsTab)
---------------------------------------------------------------------------

local setTickerFor
local sideWatch
local drawer = { t = 0, goal = 0 }
local tab, clip

local function reduceMotion() return ns.Get("ui.reduceMotion") and true or false end

local function openSide(host)
	local cx = host and host:GetCenter()
	local sx = UIParent:GetCenter()
	local scale = host and host:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
	if cx and sx and cx * scale < sx then return "RIGHT" end
	return "LEFT"
end

-- (the panel's border art reaches past it: the clip holds that reach too; closed, the whole of it
-- sits past the clip's host-side edge)
local function place(t)
	local p = statsP
	local w = p.tabW or TAB_MIN_W
	local m = drawer.edge or NO_EDGE
	local left = drawer.side == "LEFT"
	local full = w + m.l + m.r
	local off = floor(full * (1 - t) + 0.5)
	p:ClearAllPoints()
	if left then
		p:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off - m.r, -m.t)
	else
		p:SetPoint("TOPLEFT", clip, "TOPLEFT", -off + m.l, -m.t)
	end
	-- the tab against the panel's outer border edge (closed: against the tracker's), tucked under it
	local tuck = floor((drawer.tuckC or TAB_TUCK) * (1 - t) + (drawer.tuckO or TAB_TUCK) * t + 0.5)
	tab:ClearAllPoints()
	if left then
		tab:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off - full + tuck, -m.t - TAB_TOP)
	else
		tab:SetPoint("TOPLEFT", clip, "TOPLEFT", full - off - tuck, -m.t - TAB_TOP)
	end
	p:SetShown(t > 0)
end

local function slideUpdate(_, elapsed)
	local d = elapsed / SLIDE
	local lin = drawer.lin + (drawer.goal > drawer.lin and d or -d)
	if (drawer.goal == 1 and lin >= 1) or (drawer.goal == 0 and lin <= 0) then lin = drawer.goal end
	drawer.lin = lin
	drawer.t = lin * lin * (3 - 2 * lin)
	place(drawer.t)
	if lin == drawer.goal then
		clip:SetScript("OnUpdate", nil)
		if lin == 0 then setTickerFor() end
	end
end

local function slide(out)
	local goal = out and 1 or 0
	drawer.goal = goal
	drawer.lin = drawer.lin or drawer.t
	if out then
		TP.LayoutTab()
	end
	if reduceMotion() then
		drawer.lin, drawer.t = goal, goal
		place(goal)
		clip:SetScript("OnUpdate", nil)
	elseif drawer.lin ~= goal then
		clip:SetScript("OnUpdate", slideUpdate)
	end
	setTickerFor()
end

-- open while the mouse is over the tab or the panel; slides back once both are left for LINGER
local LINGER_TICK = 0.1
local function lingerStop()
	if drawer.linger then drawer.linger:Cancel() end
	drawer.linger, drawer.away = nil, nil
end
local function lingerCheck()
	if drawer.goal ~= 1 then lingerStop(); return end
	if (tab and tab:IsMouseOver()) or (statsP and statsP:IsShown() and statsP:IsMouseOver()) then
		drawer.away = 0
		return
	end
	drawer.away = (drawer.away or 0) + LINGER_TICK
	if drawer.away >= LINGER then
		lingerStop()
		slide(false)
	end
end
local function onLeave()
	GameTooltip:Hide()
	if drawer.linger or drawer.goal ~= 1 or not (C_Timer and C_Timer.NewTicker) then return end
	drawer.away = 0
	drawer.linger = C_Timer.NewTicker(LINGER_TICK, lingerCheck)
end

local function buildTab()
	if tab then return end
	clip = CreateFrame("Frame", nil, UIParent)
	clip:SetClipsChildren(true)
	clip:SetSize(TAB_MIN_W, 1)
	clip:Hide()
	tab = CreateFrame("Button", "NolvusStatsTab", UIParent)
	tab:SetSize(TAB_W, TAB_H)
	tab:RegisterForClicks("LeftButtonUp")
	local BARS_ICON = { { 0.35, 0.85, 0.45, 7 }, { 1, 0.78, 0.2, 12 }, { 0.35, 0.65, 1, 17 } }
	tab.Bars = {}
	for i, b in ipairs(BARS_ICON) do
		local t = tab:CreateTexture(nil, "ARTWORK")
		t:SetTexture(Theme.Media("white"))
		t:SetVertexColor(b[1], b[2], b[3], 1)
		t:SetSize(4, b[4])
		t:SetPoint("BOTTOMLEFT", tab, "BOTTOM", -7 + (i - 1) * 5, (TAB_H - 17) / 2)
		tab.Bars[i] = t
	end
	-- the tracker's own stone and a bronze edge: a tab of the tracker, not a loose icon
	tab.Bg = tab:CreateTexture(nil, "BACKGROUND", nil, -7)
	tab.Bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
	if tab.Bg.SetHorizTile then tab.Bg:SetHorizTile(true); tab.Bg:SetVertTile(true) end
	tab.Bg:SetVertexColor(0.55, 0.5, 0.45, 1)
	tab.Bg:SetPoint("TOPLEFT", tab, "TOPLEFT", 2, -2)
	tab.Bg:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -2, 2)
	tab.Shade = tab:CreateTexture(nil, "BACKGROUND", nil, -5)
	tab.Shade:SetColorTexture(0, 0, 0, 0.35)
	tab.Shade:SetAllPoints(tab.Bg)
	tab.Edge = CreateFrame("Frame", nil, tab, BackdropTemplateMixin and "BackdropTemplate" or nil)
	tab.Edge:SetAllPoints(tab)
	tab.Edge:EnableMouse(false)
	if tab.Edge.SetBackdrop then
		tab.Edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
		tab.Edge:SetBackdropBorderColor(0.6, 0.45, 0.25, 1)
	end
	tab.Hi = tab:CreateTexture(nil, "HIGHLIGHT")
	tab.Hi:SetAllPoints()
	tab.Hi:SetTexture(Theme.Media("white"))
	tab.Hi:SetVertexColor(1, 1, 1, 0.08)
	tab:SetScript("OnClick", function() slide(drawer.goal ~= 1) end)
	tab:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, drawer.side == "LEFT" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Statistics"])
		GameTooltip:AddLine(drawer.goal == 1 and L["Click to slide it back."] or L["Click to slide it out. It stays while the mouse is over it."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	tab:SetScript("OnLeave", onLeave)
	tab:Hide()
	statsP:HookScript("OnLeave", function() if statsP.inTab then onLeave() end end)
end

function TP.LayoutTab()
	local host, p = hostFrame, statsP
	if not (host and p and tab) then return end
	drawer.side = openSide(host)
	if p:GetParent() ~= clip then p:SetParent(clip) end
	p:SetClampedToScreen(false)
	p.inTab = true
	-- the tracker's own background and border (kit looks; the skin leaves the panel bare there)
	local framed = frameAs(p, not host.psBare)
	drawer.edge = framed and Theme.TRACKER_BORDER_OUT or NO_EDGE
	-- the tab tucks under the metal it meets (the guide window's, the panel's), else just under the edge
	drawer.tuckC = (not host.psBare and host.psHeadInside) and TAB_TUCK_METAL or TAB_TUCK
	drawer.tuckO = framed and TAB_TUCK_METAL or TAB_TUCK
	local ok, h = pcall(layoutStats, p, p.tabW or TAB_MIN_W)
	if not ok then
		if geterrorhandler then geterrorhandler()(h) end
		h = HEAD_H
	end
	local w = p.tabW or TAB_MIN_W
	p:SetSize(w, h)
	p.psW = w
	clip:SetParent(host)
	clip:SetFrameLevel(host:GetFrameLevel() + 5)
	clip:ClearAllPoints()
	-- flush against the tracker's border (its art reaches 8 past the guide window's left, 4 past its
	-- right; the other trackers' bronze 4 each side)
	local m = drawer.edge
	local hostL = host.psBare and 0 or (host.psHeadInside and 8 or 4)
	local hostR = host.psBare and 0 or 4
	if drawer.side == "LEFT" then
		clip:SetPoint("TOPRIGHT", host, "TOPLEFT", -TAB_GAP - hostL, m.t)
	else
		clip:SetPoint("TOPLEFT", host, "TOPRIGHT", TAB_GAP + hostR, m.t)
	end
	clip:SetSize(w + m.l + m.r, h + m.t + m.b)
	clip:Show()
	tab:SetParent(host)
	tab:SetFrameLevel(host:GetFrameLevel() + 6)
	place(drawer.t)
	tab:Show()
	sideWatch(true)
end

local sideTicker
local function checkSide()
	if not (tab and tab:IsShown() and hostFrame) then return end
	if openSide(hostFrame) ~= drawer.side then TP.LayoutTab() end
end
TP.CheckSide = checkSide
sideWatch = function(on)
	if on and not sideTicker and C_Timer and C_Timer.NewTicker then
		sideTicker = C_Timer.NewTicker(SIDE_CHECK, checkSide)
	elseif not on and sideTicker then
		sideTicker:Cancel()
		sideTicker = nil
	end
end

local function hideTab()
	sideWatch(false)
	if not tab then return end
	clip:SetScript("OnUpdate", nil)
	drawer.t, drawer.lin, drawer.goal = 0, 0, 0
	lingerStop()
	tab:Hide()
	clip:Hide()
	if statsP and statsP.inTab then
		if Theme.TrackerBackdrop then Theme.TrackerBackdrop(statsP, false) end
		statsP.inTab, statsP.psFramed = nil, nil
		statsP:Hide()
		statsP:SetClampedToScreen(true)
	end
end

---------------------------------------------------------------------------
-- Docking
---------------------------------------------------------------------------

local function findHost()
	local G = GF()
	local gf = G and G.frame
	if gf and gf:IsShown() then return gf end
	local qt = _G.NolvusQuestTracker
	if type(qt) == "table" and qt.IsShown and qt:IsShown() then return qt end
	return nil
end

local function build()
	if panels[1] then return end
	panels[1] = newPanel("NolvusNpcTipsPanel", L["NPC & Tips"], "ui.npcPanelOpen")
	panels[1].onKey, panels[1].layout = "ui.npcPanel", layoutNpc
	local m = CreateFrame("PlayerModel", nil, panels[1].body)
	m:SetSize(PORTRAIT, PORTRAIT)
	m:SetPoint("TOP", panels[1].body, "TOP", 0, 0)
	m:EnableMouse(true)
	m:EnableMouseWheel(true)
	m:SetScript("OnMouseDown", function(self) self.psDragX = GetCursorPosition() end)
	m:SetScript("OnMouseUp", function(self) self.psDragX = nil end)
	m:SetScript("OnHide", function(self) self.psDragX = nil end)
	m:SetScript("OnUpdate", function(self)
		if not self.psDragX then return end
		local x = GetCursorPosition()
		self.psFacing = ((self.psFacing or 0) + (x - self.psDragX) * 0.02) % (math.pi * 2)
		self.psDragX = x
		pcall(self.SetFacing, self, self.psFacing)
	end)
	m:SetScript("OnMouseWheel", function(self, d)
		self.psZoom = math.max(0.4, math.min(2, (self.psZoom or 1) - d * 0.1))
		pcall(self.SetCamDistanceScale, self, self.psZoom)
	end)
	m:Hide()
	panels[1].Model = m
	local np = panels[1]
	np:SetMovable(true)
	local function dragStart()
		if not detached(np) or npcLocked() then return end
		np:SetMovable(true)
		np:StartMoving()
	end
	local function dragStop()
		np:StopMovingOrSizing()
		if detached(np) then npcSave(np) end
	end
	np.psDragStart, np.psDragStop = dragStart, dragStop   -- a skin's title bar too
	np.head:RegisterForDrag("LeftButton")
	np.head:SetScript("OnDragStart", dragStart)
	np.head:SetScript("OnDragStop", dragStop)
	local grab = CreateFrame("Button", nil, np.head)
	grab:SetSize(22, 22)
	grab:EnableMouse(true)
	grab:RegisterForDrag("LeftButton")
	grab:SetScript("OnDragStart", dragStart)
	grab:SetScript("OnDragStop", dragStop)
	grab.Bars = {}
	for i = 1, 3 do
		local bar = grab:CreateTexture(nil, "ARTWORK")
		bar:SetTexture(Theme.Media("white"))
		bar:SetSize(12, 2)
		bar:SetPoint("CENTER", grab, "CENTER", 0, 5 - (i - 1) * 5)
		W.Color(bar, "textDim")
		grab.Bars[i] = bar
	end
	grab:SetScript("OnEnter", function(self)
		for _, bar in ipairs(self.Bars) do W.Color(bar, "iconHover") end
		W.Tooltip(self, "ANCHOR_LEFT", L["Drag to move."])
	end)
	grab:SetScript("OnLeave", function(self)
		for _, bar in ipairs(self.Bars) do W.Color(bar, "textDim") end
		if W.HideTooltip then W.HideTooltip(self) end
	end)
	grab:Hide()
	np.head.Grab = grab
	local function resizeUpdate(self)
		local cx, cy = GetCursorPosition()
		local s = np:GetEffectiveScale()
		local x, y = cx / s, cy / s
		local w, h = npcClamp(self.psStartW + (x - self.psStartX), self.psStartH + (self.psStartY - y))
		local curW, curH = floor(np:GetWidth() + 0.5), floor(np:GetHeight() + 0.5)
		if w ~= curW or h ~= curH then
			np.psSizing = true
			np:SetSize(w, h)
			local ok, res = pcall(layoutNpc, np, w)
			if not ok and geterrorhandler then geterrorhandler()(res) end
			np.psW, np.psH = w, h
			np.psSizing = nil
		end
	end
	local function resizeStart(self)
		if npcLocked() or not detached(np) or not isOpen(np) then return end
		local l, t = np:GetLeft(), np:GetTop()
		if l and t then
			np:ClearAllPoints()
			np:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
		end
		local cx, cy = GetCursorPosition()
		local s = np:GetEffectiveScale()
		self.psStartX, self.psStartY = cx / s, cy / s
		self.psStartW, self.psStartH = np:GetWidth(), np:GetHeight()
		self:SetScript("OnUpdate", ns.Safe(resizeUpdate))
	end
	local function resizeStop(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		npcSave(np)
	end
	local grip = CreateFrame("Button", nil, np)
	grip:SetSize(22, 22)
	grip:SetPoint("BOTTOMRIGHT", np, "BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel(np:GetFrameLevel() + 10)
	grip.Icon = grip:CreateTexture(nil, "OVERLAY")
	grip.Icon:SetTexture(Theme.Media("resize"))
	grip.Icon:SetSize(15, 15)
	grip.Icon:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2)
	W.Color(grip.Icon, "textDim", 0.95)
	grip:SetScript("OnEnter", function(self)
		W.Color(self.Icon, "accent")
		W.Tooltip(self, "ANCHOR_RIGHT", L["Resize"], { L["Drag to make the window wider or taller."] })
	end)
	grip:SetScript("OnLeave", function(self)
		W.Color(self.Icon, "textDim", 0.95)
		if W.HideTooltip then W.HideTooltip(self) end
	end)
	grip:SetScript("OnMouseDown", resizeStart)
	grip:SetScript("OnMouseUp", resizeStop)
	grip:SetScript("OnHide", resizeStop)
	grip:Hide()
	np.Grip = grip
	np:SetScript("OnSizeChanged", function(self, w, h)
		if self.psSizing or not self.psW then return end
		if math.abs((w or 0) - self.psW) > 0.5 or (detached(self) and math.abs((h or 0) - (self.psH or 0)) > 0.5) then
			TP.Mark()
		end
	end)
	local bp = CreateFrame("Frame", "NolvusBarsPanel", UIParent)
	bp:SetClampedToScreen(true)
	bp:EnableMouse(false)
	bp:SetSize(300, 12)
	bp.psLight = true
	bp.psGuide = true
	bp.psSavanna = true  -- part of the tracker (its bars): the second theme (Savanna) dresses it when chosen
	Theme.Skin(bp, "window")
	bp.bars = {}
	bp.onKey, bp.layout, bp.noHead = "ui.xpBar", layoutBars, true
	bp:SetScript("OnSizeChanged", function(self, w)
		if self.psW and math.abs((w or 0) - self.psW) > 0.5 then TP.Mark() end
	end)
	bp:Hide()
	panels[2] = bp
	panels[3] = newPanel("NolvusStatsPanel", L["Statistics"], "ui.statsPanelOpen")
	panels[3].onKey, panels[3].layout = "ui.statsPanel", layoutStats
	statsP = panels[3]
end

local function barsOn()
	for _, def in ipairs(BARS) do
		if not def.inStats and ns.Get(def.key) then return true end
	end
	return false
end

local function setTicker(on)
	if on and not ticker and C_Timer and C_Timer.NewTicker then
		ticker = C_Timer.NewTicker(TICK, function() TP.Mark() end)
	elseif not on and ticker then
		ticker:Cancel()
		ticker = nil
	end
end

setTickerFor = function()
	if not statsP then return setTicker(false) end
	if statsP.inTab then return setTicker(drawer.goal == 1) end
	setTicker(statsP:IsShown() and isOpen(statsP))
end

function TP.Refresh()
	queued = false
	if not ns.IsLoggedIn() then return end
	build()
	local host = findHost()
	hostFrame = host
	local above = host
	local width = host and host:GetWidth() or 300
	local inTab = host and ns.Get("ui.statsPanel") ~= false and ns.Get("ui.statsTab") ~= false
	if inTab then buildTab() end
	for _, p in ipairs(panels) do
		local h
		local on = p.noHead and barsOn() or (not p.noHead and ns.Get(p.onKey) ~= false)
		if p == statsP and inTab then
			on = false
		elseif p == statsP and p.inTab then
			hideTab()
		end
		if p == panels[1] and on then
			-- its own In combat and In dungeons and battlegrounds settings
			if npcState.combat and ns.Get("ui.npcCombat") == "hide" then on = false end
			if npcState.inside and ns.Get("ui.npcInstance") == "hide" then on = false end
			p:SetAlpha((npcState.combat and ns.Get("ui.npcCombat") == "fade") and NPC_FADE or 1)
			-- its background opacity (1: the tracker's own)
			local bg = tonumber(ns.Get("ui.npcBg")) or 1
			p.psBgAlpha = bg < 1 and bg * 0.94 or nil
		end
		local free = detached(p) and on and host
		if p == panels[1] then p:SetScale(free and (tonumber(ns.Get("ui.npcScale")) or 1) or 1) end
		if free then
			if p:GetParent() ~= UIParent then p:SetParent(UIParent) end
			p:SetFrameStrata("MEDIUM")
			if not p.psFree then
				p.psFree = true
				npcPlace(p, host)
			end
			-- NPC & Tips is part of the tracker: its frame, header and padding as the tracker's
			frameAs(p, not host.psBare)
			local ok, res = pcall(p.layout, p, p:GetWidth())
			if not ok and geterrorhandler then geterrorhandler()(res) end
			local _, headH = pads(p)
			local minH = p.psFramed and style().minH or headH
			if ok and not isOpen(p) then
				p:SetHeight(max(headH, minH))
			elseif ok and p:GetHeight() <= max(headH, minH) + 1 then
				local _, h = npcClamp(p:GetWidth(), type(ns.Get("ui.npcH")) == "number" and ns.Get("ui.npcH") or 340)
				p:SetHeight(h)
				pcall(p.layout, p, p:GetWidth())
			end
			p.psW, p.psH = p:GetWidth(), p:GetHeight()
			p:Show()
		elseif host and on then
			if p.psFree then p.psFree = nil end
			if p:GetParent() ~= host then p:SetParent(host) end
			if p == panels[1] then frameAs(p, not host.psBare)
			elseif not p.noHead then paintHead(p) end
			local ok, res = pcall(p.layout, p, width)
			if ok then h = res elseif geterrorhandler then geterrorhandler()(res) end
			if h and p.psFramed then h = max(h, style().minH) end
		end
		if free then
		elseif h then
			-- (clear of the frame art above and of its own: the tracker's border reaches past the frame)
			local S, y = style(), -GAP
			if S then
				local aboveFramed = above.psFramed or (above == host and kitLook() and host.psHeadInside and not host.psBare)
				if aboveFramed then y = y - S.border.b end
				if p.psFramed then y = y - S.border.t end
			end
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, y)
			p:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, y)
			p:SetHeight(h)
			p.psW = width
			p:Show()
			above = p
		elseif not (p == statsP and inTab) then
			if p.Model then pcall(p.Model.ClearModel, p.Model); p.psModelKey = nil end
			p:Hide()
		end
	end
	if inTab then TP.LayoutTab() else hideTab() end
	setTickerFor()
end

function TP.Mark()
	if queued then return end
	queued = true
	C_Timer.After(0.2, TP.Refresh)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local function mark() TP.Mark() end

for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
	"QUEST_TURNED_IN", "PLAYER_MONEY", "UPDATE_EXHAUSTION", "CHAT_MSG_COMBAT_XP_GAIN", "ZONE_CHANGED_NEW_AREA",
	"UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "HONOR_XP_UPDATE", "ARTIFACT_XP_UPDATE",
	"AZERITE_ITEM_EXPERIENCE_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "ENABLE_XP_GAIN", "DISABLE_XP_GAIN" }) do
	ns.RegisterEvent(e, mark)
end
for _, msg in ipairs({ "STEP_CHANGED", "STEP_UPDATED", "GUIDE_CHANGED", "GUIDE_SHOWN", "WAYPOINT_CHANGED" }) do
	ns.On(msg, mark)
end
ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function() meet("mouseover") end)
ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit) if type(unit) == "string" then meet(unit) end end)
ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", function(_, id)
	if wantItems[id] then
		wantItems[id] = nil
		itemFacts[id] = nil
		TP.Mark()
	end
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "ui.npcPanel" or path == "ui.npcDetached" or path == "ui.statsPanel" or path == "ui.npcPanelOpen" or path == "ui.statsPanelOpen"
		or path == "ui.xpBar" or path == "ui.repBar" or path == "ui.honorBar" or path == "ui.artifactBar"
		or path == "ui" or path == "" or path == "ui.width" or path == "qol.hideQuestTracker" or path == "qol" or path == "qol.xpTracker"
		or path == "ui.statsTab" or path == "ui.pos" or path == "ui.reduceMotion" or path == "ui.locked"
		or path == "ui.npcLocked" or path == "ui.npcBg" or path == "ui.npcModel" or path == "ui.npcCombat" or path == "ui.npcInstance"
		or path == "ui.bgOpacity" or path == "ui.style" or path == "ui.theme" then
		mark()
	elseif path == "ui.npcW" or path == "ui.npcH" then
		-- the width and height sliders: the detached window takes the size now (its corner drag saves the same keys)
		local np = panels[1]
		if np and np.psFree and not np.psSizing then
			local w, h = npcClamp(ns.Get("ui.npcW"), ns.Get("ui.npcH"))
			if math.abs(np:GetWidth() - w) > 0.5 or (isOpen(np) and math.abs(np:GetHeight() - h) > 0.5) then
				np.psSizing = true
				np:SetWidth(w)
				if isOpen(np) then np:SetHeight(h) end
				np.psSizing = nil
			end
		end
		mark()
	elseif path == "ui.npcScale" then
		-- keep its top-left corner where it is on screen at the new scale
		local np = panels[1]
		if np and np.psFree then
			local old, new = np:GetScale(), tonumber(ns.Get("ui.npcScale")) or 1
			local l, t = np:GetLeft(), np:GetTop()
			if l and t and old > 0 and new > 0 and old ~= new then
				np:SetScale(new)
				np:ClearAllPoints()
				np:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l * old / new, t * old / new)
				ns.Set("ui.npcX", floor(l * old / new + 0.5))
				ns.Set("ui.npcY", floor(t * old / new + 0.5))
			end
		end
		mark()
	end
end)

-- NPC & Tips back beside the tracker at its default size
function TP.ResetNpc()
	for _, k in ipairs({ "ui.npcX", "ui.npcY", "ui.npcW", "ui.npcH" }) do ns.Set(k, nil) end
	local np = panels[1]
	if np then np.psFree = nil end
	mark()
end

local function npcCombat(on)
	npcState.combat = on
	if panels[1] then TP.Refresh() end
end
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() npcCombat(true) end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() npcCombat(false) end)
local function npcInside()
	local C = ns.Compat
	local ok, inside, kind = false, false, nil
	if C and C.IsInInstance then ok, inside, kind = pcall(C.IsInInstance) end
	local now = (ok and inside and NPC_INSIDE[kind]) and true or false
	if now ~= npcState.inside then
		npcState.inside = now
		mark()
	end
end
ns.RegisterEvent("PLAYER_ENTERING_WORLD", npcInside)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", npcInside)
Theme.OnChanged(function() if panels[1] then mark() end end)

local hooked = {}
local function hook(f)
	if not f or hooked[f] then return end
	hooked[f] = true
	f:HookScript("OnShow", mark)
	f:HookScript("OnHide", mark)
	f:HookScript("OnDragStop", mark)
	f:HookScript("OnSizeChanged", function() checkSide() end)
	hooksecurefunc(f, "StopMovingOrSizing", function() checkSide() end)
	hooksecurefunc(f, "SetPoint", function() if C_Timer then C_Timer.After(0, checkSide) end end)
	f:HookScript("OnSizeChanged", function(self, w)
		if hostFrame == self and panels[1] and not detached(panels[1]) and math.abs((panels[1].psW or 0) - (w or 0)) > 0.5 then mark() end
	end)
end

local function hookHosts()
	local G = GF()
	hook(G and G.frame)
	hook(_G.NolvusQuestTracker)
end

if EventRegistry and EventRegistry.RegisterCallback then
	EventRegistry:RegisterCallback("EditMode.Exit", function() checkSide(); mark() end, TP)
end

ns.OnLogin(function()
	session.start = GetTime()
	session.money = money()
	local QT = ns.QuestTracker
	if QT and QT.Refresh then hooksecurefunc(QT, "Refresh", function() hookHosts(); mark() end) end
	C_Timer.After(0.5, function() hookHosts(); mark() end)
end)
