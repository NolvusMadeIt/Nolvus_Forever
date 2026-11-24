local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min, ipairs, type, pcall = math.floor, math.max, math.min, ipairs, type, pcall

-- The guide window's (the tracker's) themes and its own settings window.
-- "nolvus": the skin's frame (the game's Friends window frame on the game-kit skin).
-- "journey": laid out the way the Journey addon lays out its guide tracker (its method only: none of
-- its code, text or art). Every piece is the game's own art:
--   boxes   Interface\Glues\Common\Glue-Tooltip-Background / -Border, 16 px edge, insets 10/5/4/9,
--           on the game's glue colours (Blizzard_GlueXMLBase/Mainline/Constants.lua: GLUE_BACKDROP_COLOR
--           0.09, GLUE_BACKDROP_BORDER_COLOR 0.8); the header's edge in gold
--   badge   the minimap button ring (Interface\Minimap\MiniMap-TrackingBorder on UI-Minimap-Background)
--           holding our own N; the gear (Interface\Worldmap\Gear_64Grey) on a small ring at its foot
--   menu    UI-DropDownRadioChecks, UI-QuestTitleHighlight, ChatFrameExpandArrow
local TT = {}
UI.TrackerTheme = TT

local GLUE = {
	bgFile = "Interface\\Glues\\Common\\Glue-Tooltip-Background",
	edgeFile = "Interface\\Glues\\Common\\Glue-Tooltip-Border",
	tile = true, tileEdge = true, tileSize = 16, edgeSize = 16,
	insets = { left = 10, right = 5, top = 4, bottom = 9 },
}
local GLUE_BG, SILVER, GOLD = 0.09, 0.8, { 0.78, 0.73, 0.56 }
local BLUE = { 0.04, 0.4, 0.68 }
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local RING_BG = "Interface\\Minimap\\UI-Minimap-Background"
local RING_LIT = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"
local GEAR = "Interface\\Worldmap\\Gear_64Grey"
local CHECKS = "Interface\\Common\\UI-DropDownRadioChecks"
local ROW_LIT = "Interface\\QuestFrame\\UI-QuestTitleHighlight"
local SUB_ARROW = "Interface\\ChatFrame\\ChatFrameExpandArrow"

-- the theme's layout (px): the title row inside the header, the badge's reach into the header (the
-- tabs and the step counter start clear of it), the gap between the header and the step box (the
-- progress bar sits in it), the step box's room under its last line
TT.HEAD_H, TT.LEFT, TT.TABS_X, TT.GAP, TT.BADGE = 24, 18, 24, 10, 1.5
TT.PAD_PLUS, TT.FOOT_H, TT.NAV_PLUS = 6, 12, 6

function TT.Theme()
	local t = ns.Get("ui.trackerTheme")
	return t == "journey" and "journey" or "nolvus"
end

function TT.Active()
	return TT.Theme() == "journey" and ns.Get("ui.style") ~= "transparent"
end

local function alpha(f)
	return min(1, (f.psBgAlpha or Theme.GroundAlpha()) / 0.94)
end

local function glue(f, edge)
	if not f.SetBackdrop then return end
	f:SetBackdrop(GLUE)
	f:SetBackdropColor(GLUE_BG, GLUE_BG, GLUE_BG, 1)
	if type(edge) == "table" then
		f:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1)
	else
		f:SetBackdropBorderColor(SILVER, SILVER, SILVER, 1)
	end
end
TT.Glue = glue

local function version()
	return "Nolvus Guides " .. tostring(ns.version or "")
end

---------------------------------------------------------------------------
-- The round badge and the gear (the game's minimap button ring)
---------------------------------------------------------------------------

local function ring(parent, scale)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(30, 30)
	b:SetScale(scale)
	b.Bg = b:CreateTexture(nil, "BACKGROUND")
	b.Bg:SetTexture(RING_BG)
	b.Bg:SetSize(24, 24)
	b.Bg:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
	b.Ring = b:CreateTexture(nil, "OVERLAY")
	b.Ring:SetTexture(RING)
	b.Ring:SetSize(52, 52)
	b.Ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetPoint("CENTER", b, "TOPLEFT", 15, -15)
	return b
end

---------------------------------------------------------------------------
-- The gear menu (laid out as Journey's: headings, radio checks, a submenu per folder)
---------------------------------------------------------------------------

local MENU_ROW = 16
local menus = {}

local function setChecked(row, on)
	if on then row.Check:SetTexCoord(0, 0.5, 0, 0.5) else row.Check:SetTexCoord(0.5, 1, 0, 0.5) end
end

local function hideMenus()
	for _, m in ipairs(menus) do m:Hide() end
end
TT.HideMenu = hideMenus

local showList

local function rowEnter(self)
	local it = self.psItem
	if it and not it.title then self.Lit:Show() end
	local m = self:GetParent()
	local sub = menus[m.psLevel + 1]
	if it and it.sub then
		showList(m.psLevel + 1, it.sub, self)
	elseif sub then
		sub:Hide()
	end
	if it and it.tip then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(it.text or "", 1, 0.82, 0)
		GameTooltip:AddLine(it.tip, 1, 1, 1, true)
		GameTooltip:Show()
	end
end

local function rowLeave(self)
	self.Lit:Hide()
	if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function rowClick(self)
	local it = self.psItem
	if not it or it.title or it.sub or not it.func then return end
	if it.keep then
		it.func()
		if it.checked ~= nil then
			it.checked = not it.checked
			setChecked(self, it.checked)
		end
		return
	end
	hideMenus()
	it.func()
end

local function menuRow(m, i)
	local r = m.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, m)
	r:SetHeight(MENU_ROW)
	r:SetFrameLevel(m:GetFrameLevel() + 4)
	r.Check = r:CreateTexture(nil, "ARTWORK")
	r.Check:SetTexture(CHECKS)
	r.Check:SetSize(16, 16)
	r.Check:SetPoint("LEFT", r, "LEFT", 8, 1)
	r.Text = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmallLeft")
	r.Text2 = r:CreateFontString(nil, "ARTWORK", "GameFontDisableTiny2")
	r.Text2:SetPoint("LEFT", r.Text, "RIGHT", 4, 0)
	r.Arrow = r:CreateTexture(nil, "ARTWORK")
	r.Arrow:SetTexture(SUB_ARROW)
	r.Arrow:SetSize(16, 16)
	r.Arrow:SetPoint("RIGHT", r, "RIGHT", -4, 0)
	r.Lit = r:CreateTexture(nil, "BACKGROUND")
	r.Lit:SetTexture(ROW_LIT)
	r.Lit:SetBlendMode("ADD")
	r.Lit:SetAllPoints()
	r.Lit:Hide()
	r:SetScript("OnEnter", rowEnter)
	r:SetScript("OnLeave", rowLeave)
	r:SetScript("OnClick", rowClick)
	m.rows[i] = r
	return r
end

local function menuFrame(level)
	local m = menus[level]
	if m then return m end
	m = CreateFrame("Frame", "NolvusTrackerMenu" .. level, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	m:SetFrameStrata("FULLSCREEN_DIALOG")
	m:SetToplevel(true)
	m:SetClampedToScreen(true)
	m:EnableMouse(true)
	m.psLevel = level
	m.rows = {}
	glue(m)
	m:Hide()
	m:SetScript("OnHide", function(self)
		local sub = menus[self.psLevel + 1]
		if sub then sub:Hide() end
	end)
	if level == 1 then
		-- a click anywhere else closes it (the game's GLOBAL_MOUSE_UP, only while it is open)
		m:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_UP") end)
		m:HookScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_UP") end)
		m:SetScript("OnEvent", function(self)
			if self.psOpening then self.psOpening = nil return end
			for _, mm in ipairs(menus) do if mm:IsShown() and mm:IsMouseOver() then return end end
			if self.psOwner and self.psOwner:IsMouseOver() then return end
			hideMenus()
		end)
		ns.CloseOnEscape("NolvusTrackerMenu1")
	end
	menus[level] = m
	return m
end

function showList(level, items, anchor)
	local m = menuFrame(level)
	for i = level + 1, #menus do menus[i]:Hide() end
	m:SetScale(1)
	local width = 0
	for i, it in ipairs(items) do
		local r = menuRow(m, i)
		r.psItem = it
		r.Text:SetText(it.text or "")
		r.Text:ClearAllPoints()
		local checkable = it.checked ~= nil
		r.Check:SetShown(checkable)
		if checkable then setChecked(r, it.checked) end
		r.Text:SetPoint("LEFT", r, "LEFT", checkable and 28 or 8, 0)
		r.Text:SetFontObject(it.title and "GameFontNormalSmallLeft" or (it.disabled and "GameFontDisableSmallLeft" or "GameFontHighlightSmallLeft"))
		r.Text2:SetText(it.text2 or "")
		r.Text2:SetShown(it.text2 ~= nil)
		r.Arrow:SetShown(it.sub ~= nil)
		r:SetEnabled(not it.disabled)
		r.Lit:Hide()
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", m, "TOPLEFT", 10, -16 - (i - 1) * MENU_ROW)
		r:SetPoint("RIGHT", m, "RIGHT", -6, 0)
		r:Show()
		local w = r.Text:GetStringWidth() + (checkable and 20 or 0) + (it.text2 and r.Text2:GetStringWidth() + 4 or 0) + (it.sub and 32 or 0)
		width = max(width, w)
	end
	for i = #items + 1, #m.rows do m.rows[i]:Hide() end
	m:SetSize(max(level == 1 and 240 or 160, floor(width + 40)), #items * MENU_ROW + 36)
	m:ClearAllPoints()
	if level == 1 then
		m.psOwner = anchor
		m.psOpening = true
		-- under the gear (over it in inverted mode), opening toward the middle of the screen
		local flip = ns.Get("ui.growUp") and ns.Get("ui.barsBottom")
		local cx = anchor:GetCenter()
		local side = (cx and cx * anchor:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2) and "RIGHT" or "LEFT"
		local v = flip and "BOTTOM" or "TOP"
		m:SetPoint(v .. side, anchor, (flip and "TOP" or "BOTTOM") .. side, side == "LEFT" and -4 or 4, flip and 2 or -2)
	else
		local parent = menus[level - 1]
		local right = parent:GetRight() or 0
		if right > UIParent:GetWidth() * 0.6 then
			m:SetPoint("RIGHT", anchor, "LEFT", -6, 0)
		else
			m:SetPoint("LEFT", anchor, "RIGHT", 3, 0)
		end
	end
	-- taller than the screen: scaled to fit (as Journey's menu)
	local room = UIParent:GetHeight() - 25
	if m:GetHeight() > room then m:SetScale(room / m:GetHeight()) end
	m:Show()
	return m
end

local function currentId()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	return g and g.id
end

local function headerOf(id)
	local G = ns.Guides
	for _, g in ipairs(G and G.List and G.List() or {}) do
		if g.id == id then return g end
	end
end

local function load(id)
	local P = UI.Picker
	if P and P.Load then P.Load(id) end
end

local function menuItems(gear)
	local items = { { text = version(), title = true }, { text = " ", title = true } }
	local cur = currentId()
	local G = ns.Guides
	local ok, rid = pcall(function() return G and G.Suggest and G.Suggest() end)
	local rec = ok and rid and headerOf(rid)
	if rec then
		items[#items + 1] = { text = L["Recommended guide"], title = true }
		items[#items + 1] = { text = rec.title or rec.id, text2 = UI.LevelRange(rec.minLevel, rec.maxLevel), checked = cur == rec.id,
			func = function() load(rec.id) end }
		items[#items + 1] = { text = " ", title = true }
	end
	local P = UI.Picker
	local okE, entries = pcall(function() return P and P.Entries and P.Entries(UI.PlayerFaction(), "", "All") end)
	if okE and type(entries) == "table" and #entries > 0 then
		items[#items + 1] = { text = L["Guides"], title = true }
		local folder
		for _, e in ipairs(entries) do
			if e.kind == "folder" then
				folder = { text = e.text, sub = {} }
				items[#items + 1] = folder
			elseif e.kind == "guide" and folder then
				local g = e.guide
				folder.sub[#folder.sub + 1] = { text = g.title or g.id, text2 = UI.LevelRange(g.minLevel, g.maxLevel), checked = cur == g.id,
					func = function() load(g.id) end }
			end
		end
		items[#items + 1] = { text = " ", title = true }
	end
	items[#items + 1] = { text = L["Options"], title = true }
	items[#items + 1] = { text = L["Hide window"], checked = false, func = function() ns.Set("ui.shown", false) end }
	items[#items + 1] = { text = L["Lock window"], checked = ns.Get("ui.locked") and true or false, keep = true,
		func = function() ns.Set("ui.locked", not ns.Get("ui.locked")) end }
	local inverted = (ns.Get("ui.growUp") and ns.Get("ui.barsBottom")) and true or false
	items[#items + 1] = { text = L["Inverted mode"], checked = inverted, tip = L["The header at the bottom and the step above it: the window grows upward from its bottom edge."],
		func = function()
			local on = not (ns.Get("ui.growUp") and ns.Get("ui.barsBottom"))
			ns.Set("ui.growUp", on)
			ns.Set("ui.barsBottom", on)
		end }
	items[#items + 1] = { text = L["Tracker settings"], func = function() TT.ShowSettings() end }
	items[#items + 1] = { text = L["More actions"], func = function()
		local GF = UI.GuideFrame
		if GF and GF.OpenMenu then GF.OpenMenu(gear) end
	end }
	return items
end

function TT.ToggleMenu(gear)
	local m = menus[1]
	if m and m:IsShown() then return hideMenus() end
	showList(1, menuItems(gear), gear)
end

---------------------------------------------------------------------------
-- The Journey-style frame of the guide window
---------------------------------------------------------------------------

local function artOf(f)
	local J = f.psJourneyArt
	if J then return J end
	J = {}
	f.psJourneyArt = J
	local tpl = BackdropTemplateMixin and "BackdropTemplate" or nil
	J.head = CreateFrame("Frame", nil, f, tpl)
	J.body = CreateFrame("Frame", nil, f, tpl)
	J.title = J.head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	J.title:SetWordWrap(false)
	J.title:SetJustifyH("CENTER")
	J.drag = CreateFrame("Button", nil, f)
	J.drag:RegisterForDrag("LeftButton")
	J.drag:SetScript("OnDragStart", function()
		local GF = UI.GuideFrame
		if GF and GF.DragStart then GF.DragStart() end
	end)
	J.drag:SetScript("OnDragStop", function()
		local GF = UI.GuideFrame
		if GF and GF.DragStop then GF.DragStop() end
	end)
	J.track = f:CreateTexture(nil, "BACKGROUND", nil, -1)
	J.fill = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	for _, t in ipairs({ J.track, J.fill }) do
		t:SetColorTexture(BLUE[1], BLUE[2], BLUE[3], 1)
		t:SetAlpha(0.5)
		t:SetHeight(4)
	end
	J.badge = ring(f, TT.BADGE)
	J.badge.Icon:SetTexture(Theme.Media("emblem"))
	J.badge.Icon:SetSize(18, 18)
	J.badge.Icon:SetVertexColor(1, 0.82, 0, 1)
	J.badge:EnableMouse(false)
	J.gear = ring(f, 0.7)
	J.gear.Icon:SetTexture(GEAR)
	J.gear.Icon:SetSize(18, 18)
	J.gear:SetHighlightTexture(RING_LIT, "ADD")
	J.gear:SetScript("OnMouseDown", function(self) self.Icon:SetPoint("CENTER", self, "TOPLEFT", 16, -16) end)
	J.gear:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("CENTER", self, "TOPLEFT", 15, -15) end)
	J.gear:RegisterForClicks("AnyUp")
	J.gear:SetScript("OnClick", function(self) TT.ToggleMenu(self) end)
	J.gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Menu"], 1, 0.82, 0)
		GameTooltip:Show()
	end)
	J.gear:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
	return J
end

local function showArt(J, on)
	for _, k in ipairs({ "head", "body", "drag", "track", "fill", "badge", "gear" }) do J[k]:SetShown(on) end
end

-- Theme.lua's paint asks: which own look the window takes (nil: the skin's)
-- (only the guide window asks: it alone carries psOwnLookable)
function Theme.OwnLook(f)
	if TT.Active() then return "journey" end
	return nil
end

function Theme.OwnLookPaint(f, own)
	local J = f.psJourneyArt
	if own ~= "journey" then
		if J and J.head:IsShown() then
			showArt(J, false)
			hideMenus()
			-- (the skin's painter sets its own title row and inset again)
			f.psGuideHeadH, f.psFrameInset = nil, nil
		end
		f.psJourneyLeft, f.psJourneyGap = nil, nil
		if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 0, 0) end
		return
	end
	J = artOf(f)
	local lvl = f:GetFrameLevel()
	J.head:SetFrameLevel(lvl)
	J.body:SetFrameLevel(lvl)
	J.drag:SetFrameLevel(lvl + 2)
	J.badge:SetFrameLevel(lvl + 30)
	J.gear:SetFrameLevel(lvl + 32)
	glue(J.head, GOLD)
	glue(J.body)
	local a = alpha(f)
	J.head:SetBackdropColor(GLUE_BG, GLUE_BG, GLUE_BG, a)
	J.body:SetBackdropColor(GLUE_BG, GLUE_BG, GLUE_BG, a)
	f.psGuideHeadH, f.psFrameInset = TT.HEAD_H, TT.TABS_X
	f.psJourneyLeft, f.psJourneyGap = TT.LEFT, TT.GAP
	-- the badge reaches past the window's left edge: kept on screen with it
	if f.SetClampRectInsets then f:SetClampRectInsets(-floor(15 * TT.BADGE + 0.5), 0, 0, 0) end
	showArt(J, true)
	TT.Place(f)
	TT.Title(f)
end

-- placed with the window's bars (GuideFrame's placeBars); flip: the header at the bottom
function TT.Place(f, flip)
	local J = f.psJourneyArt
	if not (J and J.head:IsShown()) then return end
	local GF = UI.GuideFrame
	local parts = GF and GF.parts
	local nav = parts and parts.nav
	if not nav then return end
	if flip == nil then flip = ns.Get("ui.growUp") and ns.Get("ui.barsBottom") and true or false end
	local gap = TT.GAP - 4
	J.head:ClearAllPoints()
	J.body:ClearAllPoints()
	J.track:ClearAllPoints()
	if flip then
		J.head:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0)
		J.head:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		J.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		J.body:SetPoint("BOTTOMRIGHT", J.head, "TOPRIGHT", 0, gap)
		J.track:SetPoint("BOTTOMLEFT", J.head, "TOPLEFT", TT.TABS_X, 1)
		J.track:SetPoint("BOTTOMRIGHT", J.head, "TOPRIGHT", -5, 1)
	else
		J.head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		J.head:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
		J.body:SetPoint("TOPLEFT", J.head, "BOTTOMLEFT", 0, -gap)
		J.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		J.track:SetPoint("TOPLEFT", J.head, "BOTTOMLEFT", TT.TABS_X, -1)
		J.track:SetPoint("TOPRIGHT", J.head, "BOTTOMRIGHT", -5, -1)
	end
	J.fill:ClearAllPoints()
	J.fill:SetPoint("TOPLEFT", J.track, "TOPLEFT", 0, 0)
	J.fill:SetPoint("BOTTOMLEFT", J.track, "BOTTOMLEFT", 0, 0)
	-- the title row: the window's top inside the header (in inverted mode it heads the step box)
	J.title:ClearAllPoints()
	J.title:SetPoint("TOPLEFT", f, "TOPLEFT", TT.TABS_X + 2, -4)
	J.title:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -10, -TT.HEAD_H)
	J.drag:ClearAllPoints()
	J.drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	J.drag:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -TT.HEAD_H)
	-- the badge: its middle on the header's left edge, the gear on its lower right
	local k = TT.BADGE
	J.badge:ClearAllPoints()
	J.badge:SetPoint("CENTER", J.head, "LEFT", 0, 0)
	J.gear:ClearAllPoints()
	J.gear:SetPoint("CENTER", J.badge, "BOTTOMRIGHT", -2 * k, 4 * k)
	TT.Progress(f)
end

function TT.Progress(f, frac)
	local J = f and f.psJourneyArt
	if not (J and J.track:IsShown()) then return end
	if frac then J.psFrac = frac end
	local w = J.track:GetWidth() or 0
	local p = J.psFrac or 0
	J.fill:SetWidth(max(0.01, w * p))
	J.fill:SetShown(p > 0)
	J.track:SetAlpha(p >= 1 and 0 or 0.5)
end

function TT.Title(f, guide)
	local J = f and f.psJourneyArt
	if not (J and J.title:IsShown()) then return end
	if guide == nil then
		local E = ns.Engine
		guide = E and E.GetGuide and E.GetGuide() or false
	end
	local text
	if guide then
		text = guide.title or guide.id
	else
		text = string.format(L["Click %s to load a guide"], "|T" .. GEAR .. ":14:14|t")
	end
	if J.psText ~= text then
		J.psText = text
		J.title:SetText(text)
	end
end

---------------------------------------------------------------------------
-- The tracker's own settings window
---------------------------------------------------------------------------

local SET_W, SET_TOP, SET_BOTTOM, SET_PAD, CHILD_X = 440, 104, 52, 16, 24
local sw

local function shown(c)
	if c.needs and not c.needs() then return false end
	if c.kind == "button" then return true end
	if (c.kind == "toggle" or c.kind == "slider") and not c.key and c.get and c.set then return true end
	return c.key ~= nil and ns.GetDefault and ns.GetDefault(c.key) ~= nil
end

local function paintSettings()
	if not sw then return end
	if TT.Theme() == "journey" then
		glue(sw)
	elseif sw.SetBackdrop then
		-- FlareUI's popups (its Dialog frame): the tooltip edge on near-black, the bronze border
		local FS = Theme.FLARE or {}
		local bg = FS.DIALOG_BG or { 0.05, 0.05, 0.05, 0.95 }
		sw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		sw:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.95)
		sw:SetBackdropBorderColor(0.60, 0.45, 0.25, 1)
	end
end

local function layoutSettings()
	local O = UI.Options
	local content = sw.Content
	local width = SET_W - SET_PAD * 2 - 26
	content:SetWidth(width)
	local y = 4
	for _, h in ipairs(sw.heads) do h:Hide() end
	for _, w in ipairs(sw.rows) do w:Hide() end
	local nh = 0
	for si, sec in ipairs(O and O.TRACKER or {}) do
		local list = {}
		for _, c in ipairs(sec.controls) do if shown(c) then list[#list + 1] = c end end
		if #list > 0 then
			nh = nh + 1
			local h = sw.heads[nh]
			if not h then
				h = CreateFrame("Frame", nil, content)
				h:SetHeight(26)
				h.Text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
				h.Text:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 4, 6)
				h.Rule = h:CreateTexture(nil, "ARTWORK")
				h.Rule:SetColorTexture(1, 0.82, 0, 0.35)
				h.Rule:SetHeight(1)
				h.Rule:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 2)
				h.Rule:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 2)
				sw.heads[nh] = h
			end
			h.Text:SetText(sec.name)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
			h:SetPoint("RIGHT", content, "RIGHT", 0, 0)
			h:Show()
			y = y + 30
			for _, c in ipairs(list) do
				local w = sw.byControl[c]
				if not w then
					w = O.Control(content, c)
					sw.byControl[c] = w
					sw.rows[#sw.rows + 1] = w
				end
				local x = c.child and CHILD_X or 0
				w:ClearAllPoints()
				w:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
				w:Show()
				if w.Refresh then w:Refresh() end
				y = y + W.LayoutRow(w, width - x) + 2
			end
			y = y + 8
		end
	end
	content:SetHeight(max(1, y))
	local room = floor(UIParent:GetHeight() * 0.8)
	sw:SetHeight(min(room, SET_TOP + y + SET_BOTTOM))
end

local function buildSettings()
	sw = CreateFrame("Frame", "NolvusTrackerSettings", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	sw:SetSize(SET_W, 500)
	sw:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	sw:SetFrameStrata("DIALOG")
	sw:SetToplevel(true)
	sw:SetClampedToScreen(true)
	sw:SetMovable(true)
	sw:EnableMouse(true)
	sw:RegisterForDrag("LeftButton")
	sw:SetScript("OnDragStart", function(self) self:StartMoving() end)
	sw:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	sw.psDarkTips = true
	sw.Logo = sw:CreateTexture(nil, "ARTWORK")
	sw.Logo:SetTexture(Theme.Media("emblem"))
	sw.Logo:SetSize(40, 40)
	sw.Logo:SetPoint("TOP", sw, "TOP", 0, -12)
	sw.Logo:SetVertexColor(1, 0.82, 0, 1)
	sw.Version = sw:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	sw.Version:SetPoint("TOP", sw.Logo, "BOTTOM", 0, -2)
	sw.Title = sw:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	sw.Title:SetPoint("TOP", sw.Version, "BOTTOM", 0, -6)
	sw.Title:SetText(L["Tracker settings"])
	sw.Scroll = CreateFrame("ScrollFrame", "NolvusTrackerSettingsScroll", sw, "UIPanelScrollFrameTemplate")
	sw.Scroll:SetPoint("TOPLEFT", sw, "TOPLEFT", SET_PAD, -SET_TOP)
	sw.Scroll:SetPoint("BOTTOMRIGHT", sw, "BOTTOMRIGHT", -SET_PAD - 26, SET_BOTTOM)
	sw.Content = CreateFrame("Frame", nil, sw.Scroll)
	sw.Content:SetSize(SET_W - SET_PAD * 2 - 26, 10)
	sw.Scroll:SetScrollChild(sw.Content)
	sw.Close = CreateFrame("Button", nil, sw, "UIPanelButtonTemplate")
	sw.Close:SetSize(100, 22)
	sw.Close:SetText(CLOSE or L["Close"])
	sw.Close:SetPoint("BOTTOM", sw, "BOTTOM", 0, 16)
	sw.Close:SetScript("OnClick", function() sw:Hide() end)
	sw.heads, sw.rows, sw.byControl = {}, {}, {}
	sw:Hide()
	ns.CloseOnEscape("NolvusTrackerSettings")
end

function TT.ShowSettings()
	if not sw then buildSettings() end
	hideMenus()
	paintSettings()
	sw.Version:SetText(version())
	layoutSettings()
	sw:Show()
	sw:Raise()
end
UI.ShowTrackerSettings = TT.ShowSettings

function TT.SettingsShown() return sw ~= nil and sw:IsShown() end

-- the settings window follows the theme (the guide window repaints itself: GuideFrame's APPLY)
ns.On("SETTING_CHANGED", function(path)
	if path == "ui.trackerTheme" and sw and sw:IsShown() then paintSettings() end
end)
