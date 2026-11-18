local ADDON, ns = ...
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local floor, max, format = math.floor, math.max, string.format
local ZoneArt = UI.ZoneArt

local GE = {}
UI.GuideEnd = GE

local WIDTH = 460
local PAD = 24
local EMBLEM = 44
local EMBLEM_Y = 26
local HEAD_BOTTOM = 24
local ART_H = 132
local FOOT_H = 60
local RISE = 12

local F
local shown
local waiting

local function Engine() return ns.Engine end

local function inCombat()
	return InCombatLockdown and InCombatLockdown() or false
end

local function label(g)
	local lv = UI.LevelRange(g.minLevel, g.maxLevel)
	local title = g.title or g.id
	return lv and (title .. " (" .. lv .. ")") or title
end

function GE.Model(info)
	local G, E = ns.Guides, Engine()
	local g = info and info.guideId and G and G.Get(info.guideId)
	if not g then return nil end
	local m = { id = g.id, label = label(g), undone = info.undone or 0, live = info.live }
	m.complete = m.live == nil or m.undone == 0
	local choice = info.choose and E and E.GetRouteChoice and E.GetRouteChoice(g.id)
	if choice and #choice.options >= 2 then
		m.choose = true
	else
		local nextGuide = info.next and G.Get(info.next)
		if nextGuide then
			m.next = nextGuide
			m.nextLabel = label(nextGuide)
		end
	end
	return m
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local function paintTitle(fs)
	local m = shown
	if not m then return end
	local name = "|c" .. Theme.Hex("accent") .. m.label .. "|r"
	local pattern = m.complete and L["You've completed %s"] or L["You've reached the end of %s"]
	fs:SetText(format(pattern, name))
	if fs.GetNumLines and fs:GetNumLines() > 1 and pattern:find(" %%s$") then
		fs:SetText(format((pattern:gsub(" %%s$", "\n%%s")), name))
	end
end

local function build()
	F = CreateFrame("Frame", "NolvusGuideEnd", UIParent)
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:SetWidth(WIDTH)
	Anim.Anchor(F, "CENTER", UIParent, "CENTER", 0, 60)
	F:Hide()
	Theme.Skin(F, "window")

	local head = CreateFrame("Frame", nil, F)
	head:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() F:StartMoving() end)
	head:SetScript("OnDragStop", function()
		F:StopMovingOrSizing()
		local point, _, relPoint, x, y = F:GetPoint(1)
		if point then Anim.Anchor(F, point, UIParent, relPoint, x, y) end
	end)
	F.Header = head
	F.Night = head:CreateTexture(nil, "BACKGROUND", nil, -8)
	F.Night:SetTexture(Theme.Media("white"))
	F.Night:SetAllPoints(head)
	W.Painter(F.Night, function(t)
		t:SetShown(Theme.SkinKey() == "nolvus")
		local tr, tg, tb = Theme.Color("scrim")
		local br, bg, bb = Theme.Color("bg")
		if t.SetGradient and CreateColor then
			t:SetVertexColor(1, 1, 1, 1)
			t:SetGradient("VERTICAL", CreateColor(br, bg, bb, 1), CreateColor(tr, tg, tb, 1))
		else
			t:SetVertexColor(br, bg, bb, 1)
		end
	end)
	if W.Haze then F.Haze = W.Haze(head, { width = WIDTH * 0.8, height = 120, sub = -6 }) end
	F.Band = Theme.Band(head, "BACKGROUND", -5)
	F.Band:SetAllPoints(head)
	F.HeadRule = W.Divider(head)
	F.HeadRule:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
	F.HeadRule:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
	F.Emblem = W.Tex(head, "ARTWORK", "emblem", "accent")
	F.Emblem:SetSize(EMBLEM, EMBLEM)
	F.Emblem:SetPoint("TOP", head, "TOP", 0, -EMBLEM_Y)
	F.Hot = W.Tex(head, "OVERLAY", "emblem-hot")
	F.Hot:SetAllPoints(F.Emblem)
	F.Hot:SetVertexColor(1, 0.93, 0.76)
	F.Glow = W.Tex(head, "BORDER", "glow")
	F.Glow:SetSize(EMBLEM * 3, EMBLEM * 3)
	F.Glow:SetPoint("CENTER", F.Emblem, "CENTER", 0, 0)
	W.Painter(F.Glow, function(t)
		local r, g, b = Theme.Accent()
		t:SetVertexColor(r, g, b, 0.3)
		t:SetShown(Theme.SkinKey() == "nolvus")
	end)
	F.Title = W.Text(head, "hero", "text")
	F.Title:SetWidth(WIDTH - PAD * 2)
	F.Title:SetJustifyH("CENTER")
	F.Title:SetWordWrap(true)
	F.Title:SetSpacing(2)
	F.Title:SetPoint("TOP", F.Emblem, "BOTTOM", 0, -16)
	W.Painter(F.Title, paintTitle)
	F.Undone = W.Text(head, "note", "textDim")
	F.Undone:SetWidth(WIDTH - PAD * 2)
	F.Undone:SetJustifyH("CENTER")
	F.Undone:SetPoint("TOP", F.Title, "BOTTOM", 0, -8)
	F.Close = W.IconButton(head, "close", 28, L["Close"], function() GE.Later() end, 14)
	F.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -12)

	F.Art = ZoneArt.Create(F, WIDTH - PAD * 2, ART_H, "panel")
	F.Art.psZoom = 1.5
	F.Art.Rule:Hide()
	F.Edge = {}
	for k = 1, 4 do F.Edge[k] = F.Art.Over:CreateTexture(nil, "OVERLAY") end
	F.Edge[1]:SetPoint("TOPLEFT", F.Art, "TOPLEFT", 0, 0)
	F.Edge[1]:SetPoint("TOPRIGHT", F.Art, "TOPRIGHT", 0, 0)
	F.Edge[2]:SetPoint("BOTTOMLEFT", F.Art, "BOTTOMLEFT", 0, 0)
	F.Edge[2]:SetPoint("BOTTOMRIGHT", F.Art, "BOTTOMRIGHT", 0, 0)
	F.Edge[3]:SetPoint("TOPLEFT", F.Art, "TOPLEFT", 0, 0)
	F.Edge[3]:SetPoint("BOTTOMLEFT", F.Art, "BOTTOMLEFT", 0, 0)
	F.Edge[4]:SetPoint("TOPRIGHT", F.Art, "TOPRIGHT", 0, 0)
	F.Edge[4]:SetPoint("BOTTOMRIGHT", F.Art, "BOTTOMRIGHT", 0, 0)
	W.Painter(F.Art, function(a)
		local r, g, b = Theme.Color("shade")
		local px = Theme.Pixel(a)
		for k = 1, 4 do
			local t = F.Edge[k]
			t:SetTexture(Theme.Media("white"))
			t:SetVertexColor(r, g, b, 0.6)
			if k <= 2 then t:SetHeight(px) else t:SetWidth(px) end
		end
	end)
	F.Next = W.Text(F.Art.Over, "display", "text")
	F.Next:SetPoint("BOTTOMLEFT", F.Art, "BOTTOMLEFT", 16, 12)
	F.Next:SetWidth(WIDTH - PAD * 2 - 32)
	F.Next:SetJustifyH("LEFT")
	W.Painter(F.Next, function(fs)
		local r, g, b = Theme.Color("shade")
		fs:SetShadowOffset(0, -1)
		fs:SetShadowColor(r, g, b, 0.85)
	end)
	F.Text = W.Text(F, "body", "textDim")
	F.Text:SetWidth(WIDTH - PAD * 2)
	F.Text:SetJustifyH("CENTER")
	F.Text:SetWordWrap(true)

	local foot = CreateFrame("Frame", nil, F)
	foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
	foot:SetHeight(FOOT_H)
	W.Fill(foot, "footer")
	F.FootRule = W.Divider(foot)
	F.FootRule:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	F.FootRule:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	F.Footer = foot
	F.Go = W.Button(foot, "", function() GE.Start() end, { primary = true })
	F.Go:SetPoint("RIGHT", foot, "RIGHT", -PAD + 1, 0)
	F.Later = W.Button(foot, "", function() GE.Later() end, { ghost = true })
	F.Later:SetPoint("RIGHT", F.Go, "LEFT", -8, 0)

	F:SetScript("OnShow", function(self)
		Anim.To(self, "alpha", 0, 1, Anim.SLOW, "out")
		Anim.To(self, "offset", -RISE, 0, Anim.SLOW, "out")
	end)
	ns.CloseOnEscape("NolvusGuideEnd")
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(F, {
			initial = function(rows)
				for i, w in ipairs(rows) do if w == F.Go then return i end end
			end,
			back = function() GE.Later() end,
			unasked = function() return true end,
		})
	end
	if W.Rim then W.Rim(F) end
	GE.frame = F
end

local function layout(m)
	paintTitle(F.Title)
	if m.complete then
		F.Undone:Hide()
	else
		F.Undone:SetText(m.undone == 1 and L["1 step was left undone."] or format(L["%d steps were left undone."], m.undone))
		F.Undone:Show()
	end
	local headH = EMBLEM_Y + EMBLEM + 16 + F.Title:GetStringHeight()
	if F.Undone:IsShown() then headH = headH + 8 + F.Undone:GetStringHeight() end
	headH = floor(headH + HEAD_BOTTOM + 0.5)
	F.Header:SetHeight(headH)
	F.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, headH))

	local y = headH + PAD
	if m.next then
		local fx, fy
		local E = Engine()
		if E and E.GuideFocus then fx, fy = E.GuideFocus(m.next.id) end
		F.psArt = ZoneArt.Paint(F.Art, m.next.zone, fx, fy, 1)
		F.Next:SetText(format(L["Next: %s"], m.nextLabel))
		F.Art:ClearAllPoints()
		F.Art:SetPoint("TOPLEFT", F, "TOPLEFT", PAD, -y)
		F.Art:Show()
		F.Text:Hide()
		y = y + ART_H
	else
		F.Art:Hide()
		F.Text:SetText(m.choose and L["Pick where you want to level next."] or L["Nice work. Pick your next guide to keep going."])
		F.Text:ClearAllPoints()
		F.Text:SetPoint("TOP", F, "TOP", 0, -y)
		F.Text:Show()
		y = y + F.Text:GetStringHeight()
	end

	if m.choose then
		W.SetButtonText(F.Go, L["Choose where to go next"])
	elseif m.next then
		W.SetButtonText(F.Go, format(L["Start %s"], m.next.title or m.next.id))
	else
		W.SetButtonText(F.Go, L["Pick a guide"])
	end
	if not (m.next or m.choose) then
		W.SetButtonText(F.Later, L["Close"])
	elseif m.complete then
		W.SetButtonText(F.Later, L["Not now"])
	else
		local E, g = ns.Engine, ns.Guides.Get(m.id)
		local no = E and E.StepNumberOf and g and (E.StepNumberOf(g, m.live)) or m.live
		W.SetButtonText(F.Later, format(L["Back to step %d"], no))
	end
	F:SetHeight(floor(y + PAD + FOOT_H + 0.5))
	if W.LayoutRim then W.LayoutRim(F) end
end

function GE.Show(info)
	local m = GE.Model(info)
	if not m then return false end
	if inCombat() or not ns.IsLoggedIn() then
		waiting = info
		return true
	end
	waiting = nil
	if not F then build() end
	shown = m
	layout(m)
	if not F:IsShown() then
		local C = UI.ClassCard
		if C and C.GameSoundOn and C.GameSoundOn() and PlaySound then
			pcall(PlaySound, (SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE) or 878, "SFX")
		end
	end
	F:Show()
	F:Raise()
	return true
end

function GE.Hide()
	waiting = nil
	shown = nil
	if F then F:Hide() end
end

function GE.IsShown()
	return F ~= nil and F:IsShown()
end

function GE.Start()
	local m, E = shown, Engine()
	if not m then return end
	GE.Hide()
	if m.choose then
		UI.ShowRouteChoice(m.id)
	elseif m.next then
		if E and E.StartNext then E.StartNext(m.id) end
	else
		UI.ShowPicker()
	end
	ns.Set("ui.shown", true)
end

function GE.Later()
	local m, E = shown, Engine()
	GE.Hide()
	if not (m and m.live and E) then return end
	local g = E.GetGuide and E.GetGuide()
	if g and g.id == m.id and E.GetStepIndex and E.GetStepIndex() ~= m.live and E.Goto then E.Goto(m.live) end
end

ns.On("GUIDE_END", function(_, info) GE.Show(info) end)

ns.On("GUIDE_CHANGED", function()
	local E = Engine()
	if shown and F and F:IsShown() and E and E.GetTabs then
		for _, t in ipairs(E.GetTabs() or {}) do
			if t.guideId == shown.id then return end
		end
		GE.Hide()
	end
end)

ns.OnLogin(function()
	if waiting then GE.Show(waiting) end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if waiting then GE.Show(waiting) end
end)
