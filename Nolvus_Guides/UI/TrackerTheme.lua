local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min, ipairs, type = math.floor, math.max, math.min, ipairs, type

---------------------------------------------------------------------------
-- The guide window's (the tracker's) own settings window. The tracker has one look: the skin's
-- frame ("Nolvus Personal"); the old extra looks are gone.
---------------------------------------------------------------------------
local TT = {}
UI.TrackerTheme = TT

local function version()
	return "Nolvus Guides " .. tostring(ns.version or "")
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
	if sw.SetBackdrop then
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
	paintSettings()
	sw.Version:SetText(version())
	layoutSettings()
	sw:Show()
	sw:Raise()
end
UI.ShowTrackerSettings = TT.ShowSettings

function TT.SettingsShown() return sw ~= nil and sw:IsShown() end

-- the theme choice shows or hides the rows only one theme has (Savanna has no Transparent style)
ns.On("SETTING_CHANGED", function(path)
	if path == "ui.theme" and sw and sw:IsShown() then layoutSettings() end
end)

-- a saved extra tracker look (gone) goes back to the one look
-- once: solid backgrounds (a saved background or window opacity under 100% goes back to the solid
-- default; Transparent stays an opt-in style)
local OPAQUE_MIGRATION = 1
ns.OnInit(function()
	local db = ns.DB and ns.DB()
	if type(db) ~= "table" then return end
	local ui = type(db.settings) == "table" and db.settings.ui
	if type(ui) == "table" then ui.trackerTheme = nil end
	if type(db.migrations) ~= "table" then db.migrations = {} end
	if (tonumber(db.migrations.opaqueTracker) or 0) >= OPAQUE_MIGRATION then return end
	db.migrations.opaqueTracker = OPAQUE_MIGRATION
	if type(ui) ~= "table" then return end
	if type(ui.bgOpacity) == "number" and ui.bgOpacity < 1 then ui.bgOpacity = nil end
	if type(ui.opacity) == "number" and ui.opacity < 1 then ui.opacity = nil end
end)
