local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min, ipairs, type, pcall = math.floor, math.max, math.min, ipairs, type, pcall

-- The guide window's (the tracker's) themes and its own settings window.
-- "nolvus": the skin's frame (the game's Friends window frame on the game-kit skin).
-- "compass": a dark boxed tracker with a gold-edged header and a round badge (its sizes, anchors and
-- colours read from that kind of tracker's frame code and gathered in COMPASS below; none of its code,
-- text or art). Every piece is the game's own art:
--   boxes   Interface\Glues\Common\Glue-Tooltip-Background / -Border, 16 px edge, insets 10/5/4/9,
--           on the game's glue colours (GLUE_BACKDROP_COLOR 0.09, GLUE_BACKDROP_BORDER_COLOR 0.8), the
--           header's edge gold; a solid underlay keeps every box opaque
--   badge   the game's atlas auctionhouse-itemicon-border-artifact around our own N; the gear
--           (Interface\Worldmap\Gear_64Grey) on the minimap button ring at the badge's foot
--   menu    UI-DropDownRadioChecks, UI-QuestTitleHighlight, ChatFrameExpandArrow
-- "restedxp": laid out the way the RestedXP Guides addon lays out its guide window (its method only:
-- none of its code, text or art): a dark navy panel, a header bar (35 px, overlapping the panel's top)
-- with a centred two-line title and a round badge at its left corner, the step in a card with a small
-- "Step N" tab on its top edge, a 20 px footer with the gear menu, the version and the resize grip;
-- right-click on the header or the footer opens the guide menu. Its art is the game's too:
--   edges   Interface\Tooltips\UI-Tooltip-Border (light blue) on flat navy; the header a steel-blue
--           gradient; the class mark Interface\TargetingFrame\UI-Classes-Circles (CLASS_ICON_TCOORDS)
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
-- The compass look's style sheet (px). Values as that tracker's frame code sets them:
--   header  220 x 44 at x 22 of a 242-wide container (the boxes 240 wide at x 2: the header 20 in from
--           the boxes' left, both ending on the right); glue backdrop, alpha 1, border 0.78/0.73/0.56
--   badge   ring art 56 x 56 at the header's LEFT (-32, +3); the emblem 36 x 36 in its middle
--   gear    a 30 x 30 button at scale 0.7, BOTTOMRIGHT on the badge's (+2, +4): ring 52 x 52 TOPLEFT,
--           disc 24 x 24 at (2, -2), gear 18 x 18 at (6.5, -5.5), pushed (7.5, -6.5)
--   title   GameFontNormalLarge at 0.85, from the header's left +27 (to -44 with the step arrows)
--   arrows  20 x 20 at the header's RIGHT (-6, +4) and (-22, +4)
--   bar     inside the header: BOTTOMLEFT (24, 8.75) to RIGHT -4.75, 4.25 high, rgb 10/101/174, alpha 0.5
--   boxes   under the header at its BOTTOMLEFT (-20, +2) (2 px over it); text 14 in, 10 down, 10 from the
--           right; a box is its text + 26 high
local COMPASS = {
	headX = 20, headOver = 2, titleH = 28, titleX = 27,
	badge = 56, badgeX = -32, badgeY = 3, emblem = 36, badgeAtlas = "auctionhouse-itemicon-border-artifact",
	gear = 30, gearScale = 0.7, gearX = 2, gearY = 4,
	titleFont = "GameFontNormalLarge", titleScale = 0.85,
	barX = 24, barY = 8.75, barR = 4.75, barH = 4.25, barA = 0.5,
	textX = 14, textTop = 10, textBottom = 16,
	border = { 0.78, 0.73, 0.56 },
}
COMPASS.reachL = -(COMPASS.headX + COMPASS.badgeX) - 0          -- how far the badge reaches past the boxes (12)
COMPASS.reachT = COMPASS.badge / 2 - (44 / 2 - COMPASS.badgeY)  -- and above the header (9)
-- (the tabs and the step counter start clear of the badge: its right edge, + 2)
COMPASS.contentX = COMPASS.headX + COMPASS.badgeX + COMPASS.badge / 2 + COMPASS.badge / 2 + 2
TT.COMPASS = COMPASS
-- the RestedXP-style layout (px): header, its overlap onto the panel, the footer, the gap that holds
-- the step card's tab, the badge's scale
TT.R_HEAD, TT.R_OVER, TT.R_FOOT, TT.R_GAP, TT.R_BADGE = 36, 9, 22, 16, 1.4
-- per look: added padding, added step bar height, the foot's height (GuideFrame's readMetrics)
local METRICS = {
	compass = { pad = 0, nav = 6, foot = COMPASS.textBottom },
	restedxp = { pad = 4, nav = 2, foot = TT.R_FOOT },
}

function TT.Theme()
	local t = ns.Get("ui.trackerTheme")
	if t == "journey" then t = "compass" end -- (the old value of the same look)
	if t == "compass" or t == "restedxp" then return t end
	return "nolvus"
end

-- the look in use (false: the skin's frame); Transparent comes first
function TT.Active()
	local t = TT.Theme()
	if t == "nolvus" or ns.Get("ui.style") == "transparent" then return false end
	return t
end

function TT.Metrics()
	local t = TT.Active()
	return t and METRICS[t] or nil
end

-- the look the guide window shows now (nil: none of ours)
function TT.Shown(f) return f and f.psOwnShown or nil end

local function glue(f, edge)
	if not f.SetBackdrop then return end
	f:SetBackdrop(GLUE)
	f:SetBackdropColor(GLUE_BG, GLUE_BG, GLUE_BG, 1)
	-- a solid underlay inside the edge: the box stays opaque whatever the glue art's own alpha is
	local u = rawget(f, "psSolid")
	if not u then
		u = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		u:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -3)
		u:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 4)
		f.psSolid = u
	end
	u:SetColorTexture(GLUE_BG, GLUE_BG, GLUE_BG, 1)
	u:Show()
	if type(edge) == "table" then
		f:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1)
	else
		f:SetBackdropBorderColor(SILVER, SILVER, SILVER, 1)
	end
end
TT.Glue = glue

local NAVY, CARD, EDGE = { 0.05, 0.05, 0.11 }, { 0.075, 0.075, 0.16 }, { 0.55, 0.72, 0.95 }
local STEEL_TOP, STEEL_BOT = { 0.27, 0.38, 0.56 }, { 0.15, 0.22, 0.36 }
local R_BOX = {
	bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local function navy(f, bg, a)
	if not f.SetBackdrop then return end
	bg = bg or NAVY
	f:SetBackdrop(R_BOX)
	f:SetBackdropColor(bg[1], bg[2], bg[3], a or 1)
	f:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
end

-- the menus and the settings window take the picked look's box
local function box(f)
	if TT.Theme() == "restedxp" then navy(f, NAVY, 0.97) else glue(f) end
end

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
	b.Bg:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	b.Ring = b:CreateTexture(nil, "OVERLAY")
	b.Ring:SetTexture(RING)
	b.Ring:SetSize(52, 52)
	b.Ring:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetPoint("CENTER", b, "TOPLEFT", 15.5, -14.5)
	return b
end

---------------------------------------------------------------------------
-- The gear menu (headings, radio checks, a submenu per folder)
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
	box(m)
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
	if level == 1 then box(m) end
	-- taller than the screen: scaled to fit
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

-- the guide folders, a submenu each (both looks' gear menus)
local function guideFolders(items, cur)
	local P = UI.Picker
	local okE, entries = pcall(function() return P and P.Entries and P.Entries(UI.PlayerFaction(), "", "All") end)
	if not (okE and type(entries) == "table") then return end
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
	local n = #items
	items[n + 1] = { text = L["Guides"], title = true }
	guideFolders(items, cur)
	if #items > n + 1 then
		items[#items + 1] = { text = " ", title = true }
	else
		items[n + 1] = nil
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

-- RestedXP style, the gear: the guides, then Options..., Import guide, Close
local function restedGear()
	local items = { { text = L["Available guides"], title = true } }
	guideFolders(items, currentId())
	items[#items + 1] = { text = " ", title = true }
	items[#items + 1] = { text = L["Options..."], func = function() TT.ShowSettings() end }
	if UI.Import and UI.Import.Show then
		items[#items + 1] = { text = L["Import guide"], func = function() UI.Import.Show() end }
	end
	items[#items + 1] = { text = CLOSE or L["Close"], func = function() end }
	return items
end

-- RestedXP style, right-click: back to the live step, another guide, reload, options, feedback, close
local function restedContext()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local items = {}
	if g then
		local live = E.GetLiveStep and E.GetLiveStep()
		local at = E.GetStepIndex and E.GetStepIndex()
		if type(live) == "number" and live ~= at and E.Goto then
			items[#items + 1] = { text = string.format(L["Go to step %d"], UI.StepNo(live) or live), func = function() E.Goto(live) end }
		end
	end
	items[#items + 1] = { text = L["Select another guide"], func = function() if UI.ShowPicker then UI.ShowPicker() end end }
	if g and E.SetGuide then
		local id = g.id
		items[#items + 1] = { text = L["Reload guide"], func = function() E.SetGuide(id) end }
	end
	items[#items + 1] = { text = L["Options..."], func = function() TT.ShowSettings() end }
	if g and UI.ShowReport then
		items[#items + 1] = { text = L["Give feedback for this step"], func = function() UI.ShowReport() end }
	end
	items[#items + 1] = { text = CLOSE or L["Close"], func = function() end }
	return items
end

function TT.ToggleMenu(gear, context)
	local m = menus[1]
	if m and m:IsShown() then return hideMenus() end
	local items
	if TT.Theme() == "restedxp" then
		items = context and restedContext() or restedGear()
	else
		items = menuItems(gear)
	end
	showList(1, items, gear)
end

---------------------------------------------------------------------------
-- The compass-style frame of the guide window
---------------------------------------------------------------------------

local function artOf(f)
	local J = f.psCompassArt
	if J then return J end
	J = {}
	f.psCompassArt = J
	local tpl = BackdropTemplateMixin and "BackdropTemplate" or nil
	J.head = CreateFrame("Frame", nil, f, tpl)
	J.body = CreateFrame("Frame", nil, f, tpl)
	J.title = J.head:CreateFontString(nil, "OVERLAY", COMPASS.titleFont)
	if J.title.SetTextScale then J.title:SetTextScale(COMPASS.titleScale) end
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
	J.track:SetParent(J.head)
	J.fill:SetParent(J.head)
	J.track:SetDrawLayer("ARTWORK", -1)
	J.fill:SetDrawLayer("ARTWORK", 1)
	for _, t in ipairs({ J.track, J.fill }) do
		t:SetColorTexture(BLUE[1], BLUE[2], BLUE[3], 1)
		t:SetAlpha(COMPASS.barA)
		t:SetHeight(COMPASS.barH)
	end
	-- the badge: the game's ring art around our N on a dark disc (sizes: COMPASS)
	local C = COMPASS
	J.badge = CreateFrame("Frame", nil, f)
	J.badge:SetSize(C.badge, C.badge)
	J.badge.Disc = J.badge:CreateTexture(nil, "BACKGROUND")
	J.badge.Disc:SetTexture(RING_BG)
	J.badge.Disc:SetSize(C.emblem + 4, C.emblem + 4)
	J.badge.Disc:SetPoint("CENTER", J.badge, "CENTER", 0, 0)
	J.badge.Icon = J.badge:CreateTexture(nil, "ARTWORK")
	J.badge.Icon:SetTexture(Theme.Media("emblem"))
	J.badge.Icon:SetSize(C.emblem * 0.62, C.emblem * 0.62)
	J.badge.Icon:SetPoint("CENTER", J.badge, "CENTER", 0, 0)
	J.badge.Icon:SetVertexColor(1, 0.82, 0, 1)
	J.badge.Ring = J.badge:CreateTexture(nil, "OVERLAY")
	J.badge.Ring:SetAllPoints(J.badge)
	if not (J.badge.Ring.SetAtlas and pcall(J.badge.Ring.SetAtlas, J.badge.Ring, C.badgeAtlas)) then
		J.badge.Ring:SetTexture(RING)
		J.badge.Ring:SetSize(C.badge * 52 / 30, C.badge * 52 / 30)
		J.badge.Ring:ClearAllPoints()
		J.badge.Ring:SetPoint("TOPLEFT", J.badge, "TOPLEFT", 0, 0)
	end
	J.badge:EnableMouse(false)
	J.gear = ring(f, C.gearScale)
	J.gear.Icon:SetTexture(GEAR)
	J.gear.Icon:SetSize(18, 18)
	J.gear:SetHighlightTexture(RING_LIT, "ADD")
	J.gear:SetScript("OnMouseDown", function(self) self.Icon:SetPoint("CENTER", self, "TOPLEFT", 16.5, -15.5) end)
	J.gear:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("CENTER", self, "TOPLEFT", 15.5, -14.5) end)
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


-- the RestedXP-style pieces of the guide window
local function restedArt(f)
	local R = f.psRestedArt
	if R then return R end
	R = {}
	f.psRestedArt = R
	local tpl = BackdropTemplateMixin and "BackdropTemplate" or nil
	R.panel = CreateFrame("Frame", nil, f, tpl)
	R.panel:SetAllPoints(f)
	R.card = CreateFrame("Frame", nil, f, tpl)
	R.head = CreateFrame("Frame", nil, f, tpl)
	R.head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	R.head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	R.head:SetHeight(TT.R_HEAD)
	R.steel = R.head:CreateTexture(nil, "BORDER")
	R.steel:SetPoint("TOPLEFT", R.head, "TOPLEFT", 3, -3)
	R.steel:SetPoint("BOTTOMRIGHT", R.head, "BOTTOMRIGHT", -3, 3)
	R.steel:SetColorTexture(1, 1, 1, 1)
	if R.steel.SetGradient and CreateColor then
		R.steel:SetGradient("VERTICAL", CreateColor(STEEL_BOT[1], STEEL_BOT[2], STEEL_BOT[3], 1), CreateColor(STEEL_TOP[1], STEEL_TOP[2], STEEL_TOP[3], 1))
	else
		R.steel:SetVertexColor(STEEL_TOP[1], STEEL_TOP[2], STEEL_TOP[3], 1)
	end
	R.title = R.head:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	R.sub = R.head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	for _, t in ipairs({ R.title, R.sub }) do
		t:SetWordWrap(false)
		t:SetJustifyH("CENTER")
	end
	R.sub:SetTextColor(0.78, 0.84, 0.95)
	-- the header and the footer: left drag moves the window, right-click opens the guide menu
	local function grab(fr)
		fr:EnableMouse(true)
		fr:SetScript("OnMouseDown", function(self, button)
			if button == "RightButton" then return TT.ToggleMenu(self, true) end
			local GF = UI.GuideFrame
			if GF and GF.DragStart then GF.DragStart() end
		end)
		fr:SetScript("OnMouseUp", function(self, button)
			if button == "RightButton" then return end
			local GF = UI.GuideFrame
			if GF and GF.DragStop then GF.DragStop() end
		end)
	end
	R.drag = CreateFrame("Frame", nil, f)
	R.drag:SetAllPoints(R.head)
	grab(R.drag)
	R.foot = CreateFrame("Frame", nil, f, tpl)
	R.footHit = CreateFrame("Frame", nil, f)
	R.footHit:SetAllPoints(R.foot)
	grab(R.footHit)
	R.version = R.footHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	R.version:SetPoint("LEFT", R.foot, "LEFT", 26, 0)
	R.version:SetPoint("RIGHT", R.foot, "RIGHT", -26, 0)
	R.version:SetJustifyH("LEFT")
	R.version:SetWordWrap(false)
	R.version:SetTextColor(0.78, 0.84, 0.95)
	R.gear = CreateFrame("Button", nil, f)
	R.gear:SetSize(18, 18)
	R.gear:SetPoint("LEFT", R.foot, "LEFT", 5, 0)
	R.gear.Icon = R.gear:CreateTexture(nil, "ARTWORK")
	R.gear.Icon:SetTexture(GEAR)
	R.gear.Icon:SetAllPoints()
	R.gear:SetHighlightTexture(RING_LIT, "ADD")
	R.gear:RegisterForClicks("AnyUp")
	R.gear:SetScript("OnClick", function(self) TT.ToggleMenu(self) end)
	R.gear:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Menu"], 1, 0.82, 0)
		GameTooltip:Show()
	end)
	R.gear:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
	R.tab = CreateFrame("Frame", nil, f, tpl)
	R.tab:SetHeight(16)
	R.tabText = R.tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	R.tabText:SetPoint("CENTER", R.tab, "CENTER", 0, 0)
	R.badge = ring(f, TT.R_BADGE)
	R.badge.Icon:SetTexture(Theme.Media("emblem"))
	R.badge.Icon:SetSize(18, 18)
	R.badge.Icon:SetVertexColor(1, 0.82, 0, 1)
	R.badge:EnableMouse(false)
	R.class = R.badge:CreateTexture(nil, "OVERLAY", nil, 7)
	R.class:SetSize(13, 13)
	R.class:SetPoint("CENTER", R.badge, "BOTTOMRIGHT", -3, 5)
	local _, cls = UnitClass("player")
	local tc = CLASS_ICON_TCOORDS and cls and CLASS_ICON_TCOORDS[cls]
	if tc then
		R.class:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
		R.class:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
	else
		R.class:SetAlpha(0)
	end
	return R
end

local ART_KEYS = {
	compass = { "head", "body", "drag", "track", "fill", "badge", "gear" },
	restedxp = { "panel", "card", "head", "drag", "foot", "footHit", "gear", "tab", "badge" },
}

local function artTable(f, look)
	if look == "compass" then return f.psCompassArt end
	if look == "restedxp" then return f.psRestedArt end
end

local function setArt(f, look, on)
	local A = artTable(f, look)
	if not A then return end
	for _, k in ipairs(ART_KEYS[look]) do A[k]:SetShown(on) end
end

local function paintCompass(f)
	local J = artOf(f)
	local C = COMPASS
	local lvl = f:GetFrameLevel()
	J.head:SetFrameLevel(lvl)
	J.body:SetFrameLevel(lvl)
	J.drag:SetFrameLevel(lvl + 2)
	J.badge:SetFrameLevel(lvl + 30)
	J.gear:SetFrameLevel(lvl + 32)
	-- opaque, as that tracker's boxes (alpha 1)
	glue(J.head, C.border)
	glue(J.body)
	f.psGuideHeadH, f.psFrameInset = C.titleH, C.contentX
	f.psOwnLeft = C.contentX - 8
	-- the step box's text 10 under its top edge (the box starts 2 px over the header)
	f.psOwnGap = C.textTop - C.headOver
	-- the badge reaches past the boxes' left and the header's top: kept on screen with it
	if f.SetClampRectInsets then f:SetClampRectInsets(-C.reachL, 0, C.reachT, 0) end
end

local function paintRested(f)
	local R = restedArt(f)
	local lvl = f:GetFrameLevel()
	-- the panel under the header, the card and the footer (all under the window's own parts)
	R.panel:SetFrameLevel(max(0, lvl - 1))
	R.card:SetFrameLevel(lvl)
	R.head:SetFrameLevel(lvl)
	R.foot:SetFrameLevel(lvl)
	R.tab:SetFrameLevel(lvl + 3)
	R.drag:SetFrameLevel(lvl + 2)
	R.footHit:SetFrameLevel(lvl + 2)
	R.badge:SetFrameLevel(lvl + 30)
	R.gear:SetFrameLevel(lvl + 32)
	local a = 1 -- solid, always
	navy(R.panel, NAVY, a)
	navy(R.card, CARD, a)
	navy(R.head, NAVY, a)
	navy(R.foot, CARD, a)
	navy(R.tab, CARD, 1)
	R.steel:SetAlpha(a)
	R.version:SetText(version())
	f.psGuideHeadH, f.psFrameInset = TT.R_HEAD, 6
	f.psOwnLeft, f.psOwnGap = 0, TT.R_GAP
	if f.SetClampRectInsets then f:SetClampRectInsets(-floor(7 * TT.R_BADGE + 0.5), 0, 0, 0) end
end

-- Theme.lua's paint asks: which own look the window takes (nil: the skin's)
-- (only the guide window asks: it alone carries psOwnLookable)
function Theme.OwnLook(f)
	return TT.Active() or nil
end

function Theme.OwnLookPaint(f, own)
	local was = f.psOwnShown
	if was and was ~= own then
		setArt(f, was, false)
		hideMenus()
		f.psOwnShown = nil
		-- (the skin's painter sets its own title row and inset again)
		f.psGuideHeadH, f.psFrameInset = nil, nil
	end
	if not own then
		f.psOwnLeft, f.psOwnGap = nil, nil
		if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 0, 0) end
		return
	end
	if own == "compass" then paintCompass(f) else paintRested(f) end
	f.psOwnShown = own
	setArt(f, own, true)
	TT.Place(f)
	TT.Title(f)
end

local placeRested

function TT.Place(f, flip)
	local look = f and f.psOwnShown
	if not look then return end
	if look == "restedxp" then return placeRested(f, flip) end
	local J = f.psCompassArt
	local GF = UI.GuideFrame
	local parts = GF and GF.parts
	local nav = parts and parts.nav
	if not nav then return end
	if flip == nil then flip = ns.Get("ui.growUp") and ns.Get("ui.barsBottom") and true or false end
	local C = COMPASS
	J.head:ClearAllPoints()
	J.body:ClearAllPoints()
	if flip then
		J.head:SetPoint("TOPLEFT", nav, "TOPLEFT", C.headX, 0)
		J.head:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		J.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		J.body:SetPoint("BOTTOMRIGHT", J.head, "TOPRIGHT", 0, -C.headOver)
	else
		J.head:SetPoint("TOPLEFT", f, "TOPLEFT", C.headX, 0)
		J.head:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
		J.body:SetPoint("TOPLEFT", J.head, "BOTTOMLEFT", -C.headX, C.headOver)
		J.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	end
	-- the progress bar inside the header, along its bottom edge
	J.track:ClearAllPoints()
	J.track:SetPoint("BOTTOMLEFT", J.head, "BOTTOMLEFT", C.barX, C.barY)
	J.track:SetPoint("RIGHT", J.head, "RIGHT", -C.barR, 0)
	J.fill:ClearAllPoints()
	J.fill:SetPoint("TOPLEFT", J.track, "TOPLEFT", 0, 0)
	J.fill:SetPoint("BOTTOMLEFT", J.track, "BOTTOMLEFT", 0, 0)
	-- the title row: the window's top inside the header (in inverted mode it heads the step box)
	J.title:ClearAllPoints()
	J.title:SetPoint("TOPLEFT", f, "TOPLEFT", C.headX + C.titleX, -2)
	J.title:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -10, -C.titleH)
	J.drag:ClearAllPoints()
	J.drag:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	J.drag:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -C.titleH)
	-- the badge: at the header's LEFT (-32, +3) as a 44 px header places it, i.e. 19 under its top
	J.badge:ClearAllPoints()
	J.badge:SetPoint("CENTER", J.head, "TOPLEFT", C.badgeX + C.badge / 2, -(44 / 2 - C.badgeY))
	J.gear:ClearAllPoints()
	J.gear:SetPoint("BOTTOMRIGHT", J.badge, "BOTTOMRIGHT", C.gearX, C.gearY)
	TT.Progress(f)
end

function TT.Progress(f, frac)
	if not (f and f.psOwnShown == "compass") then return end
	local J = f.psCompassArt
	if frac then J.psFrac = frac end
	local w = J.track:GetWidth() or 0
	local p = J.psFrac or 0
	J.fill:SetWidth(max(0.01, w * p))
	J.fill:SetShown(p > 0)
	J.track:SetAlpha(p >= 1 and 0 or COMPASS.barA)
end

local titleRested

function TT.Title(f, guide)
	local look = f and f.psOwnShown
	if not look then return end
	if guide == nil then
		local E = ns.Engine
		guide = E and E.GetGuide and E.GetGuide() or false
	end
	if look == "restedxp" then return titleRested(f, guide) end
	local J = f.psCompassArt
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

-- the RestedXP-style pieces follow the window's parts: the card around the step (its tab on top),
-- the footer on the foot; the header always heads the window
function placeRested(f, flip)
	local R = f.psRestedArt
	local GF = UI.GuideFrame
	local parts = GF and GF.parts
	if not (R and parts and parts.body and parts.foot) then return end
	if flip == nil then flip = ns.Get("ui.growUp") and ns.Get("ui.barsBottom") and true or false end
	R.card:ClearAllPoints()
	R.card:SetPoint("TOPLEFT", parts.body, "TOPLEFT", 4, 6)
	R.card:SetPoint("BOTTOMRIGHT", parts.body, "BOTTOMRIGHT", -4, -2)
	R.foot:ClearAllPoints()
	R.foot:SetPoint("TOPLEFT", parts.foot, "TOPLEFT", 0, 0)
	R.foot:SetPoint("BOTTOMRIGHT", parts.foot, "BOTTOMRIGHT", 0, 0)
	R.tab:ClearAllPoints()
	R.tab:SetPoint("BOTTOMLEFT", R.card, "TOPLEFT", 8, -4)
	R.psFlip = flip
	R.badge:ClearAllPoints()
	R.badge:SetPoint("CENTER", R.head, "LEFT", 14, 0)
	titleRested(f)
end

function titleRested(f, guide)
	local R = f.psRestedArt
	if not R then return end
	if guide == nil then
		local E = ns.Engine
		guide = E and E.GetGuide and E.GetGuide() or false
	end
	local t1, t2
	if guide then
		t1 = guide.title or guide.id
		t2 = UI.GuideMeta and UI.GuideMeta(guide) or ""
	else
		t1, t2 = L["Welcome to Nolvus Guides"], L["Right-click to pick a guide"]
	end
	if R.psT1 ~= t1 or R.psT2 ~= t2 then
		R.psT1, R.psT2 = t1, t2
		R.title:SetText(t1)
		R.sub:SetText(t2)
		R.title:ClearAllPoints()
		R.sub:ClearAllPoints()
		local two = t2 ~= nil and t2 ~= ""
		R.title:SetPoint("LEFT", R.head, "LEFT", 32, two and 7 or 0)
		R.title:SetPoint("RIGHT", R.head, "RIGHT", -8, two and 7 or 0)
		R.sub:SetPoint("LEFT", R.head, "LEFT", 32, -7)
		R.sub:SetPoint("RIGHT", R.head, "RIGHT", -8, -7)
		R.sub:SetShown(two)
	end
	-- the step card's tab: the step in view (none without a guide, nor in inverted mode)
	local E = ns.Engine
	local i = guide and E and E.GetStepIndex and E.GetStepIndex()
	if type(i) == "number" and not R.psFlip then
		local text = string.format(L["Step %d"], UI.StepNo(i) or i)
		if R.psTab ~= text then
			R.psTab = text
			R.tabText:SetText(text)
			R.tab:SetWidth(floor(R.tabText:GetStringWidth() + 14))
		end
		R.tab:Show()
	else
		R.tab:Hide()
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
	if TT.Theme() ~= "nolvus" then
		box(sw)
	elseif sw.SetBackdrop then
		-- FlareUI's popups (its Dialog frame): the tooltip edge on near-black, the bronze border
		local FS = Theme.FLARE or {}
		local bg = FS.DIALOG_BG or { 0.05, 0.05, 0.05, 0.95 }
		sw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		sw:SetBackdropColor(bg[1], bg[2], bg[3], 1)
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

-- once: solid backgrounds (a saved background or window opacity under 100% goes back to the solid
-- default; Transparent stays an opt-in style) and the compass look's old saved name
local OPAQUE_MIGRATION = 1
ns.OnInit(function()
	local db = ns.DB and ns.DB()
	if type(db) ~= "table" then return end
	if type(db.migrations) ~= "table" then db.migrations = {} end
	if (tonumber(db.migrations.opaqueTracker) or 0) >= OPAQUE_MIGRATION then return end
	db.migrations.opaqueTracker = OPAQUE_MIGRATION
	local ui = type(db.settings) == "table" and db.settings.ui
	if type(ui) ~= "table" then return end
	if type(ui.bgOpacity) == "number" and ui.bgOpacity < 1 then ui.bgOpacity = nil end
	if type(ui.opacity) == "number" and ui.opacity < 1 then ui.opacity = nil end
	if ui.trackerTheme == "journey" then ui.trackerTheme = "compass" end
end)
