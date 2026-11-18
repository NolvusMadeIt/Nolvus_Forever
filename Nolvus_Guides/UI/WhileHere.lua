local ADDON, ns = ...
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local T = {}
UI.WhileHereToast = T

local WIDTH, HEIGHT, PAD = 320, 46, 12
local TOP_Y = -150
local SECONDS = 8
local DIST = { round = 5 }

local SOUND = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Sounds\\while-here.ogg"
local SOUND_EVERY = 5
local soundAt = -math.huge

local f
local shownKey
local seen = 0
local token = 0

local function shownIndex()
	local E = ns.Engine
	local list = E and E.GetWhileHereList and E.GetWhileHereList() or {}
	for i, v in ipairs(list) do
		if v.step .. ":" .. v.index == shownKey then return i end
	end
	return 1
end

local function windowShows()
	local GF = UI.GuideFrame
	local F = GF and GF.frame
	return F ~= nil and F:IsVisible()
end

local function text(v)
	local s = v.hereText or ""
	if v.yards then s = s .. "  \194\183  " .. ns.FormatDistance(v.yards, DIST) end
	return s
end

local function build()
	f = CreateFrame("Button", "NolvusWhileHereToast", UIParent)
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f.psLight = true
	Theme.Skin(f, "window")
	Anim.Anchor(f, "TOP", UIParent, "TOP", 0, TOP_Y)
	f.Edge = W.Tex(f, "ARTWORK", nil, "accent")
	f.Edge:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	f.Edge:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Edge:SetWidth(2)
	f.Icon = f:CreateTexture(nil, "ARTWORK")
	f.Icon:SetSize(16, 16)
	W.Color(f.Icon, "accent")
	f.Icon:SetPoint("LEFT", f, "LEFT", PAD + 2, 0)
	f.Head = W.Text(f, "small", "accent")
	f.Head:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 2 + 16 + 10, -8)
	f.Head:SetText(L["While you're here"])
	f.Text = W.Text(f, "label", "text")
	f.Text:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD + 2 + 16 + 10, 8)
	f.Text:SetWidth(WIDTH - (PAD + 2 + 16 + 10) - PAD)
	f:SetScript("OnClick", function(_, button)
		local E = ns.Engine
		if not E then return end
		if button == "RightButton" then
			if E.DismissWhileHere then E.DismissWhileHere(shownIndex()) end
		elseif E.AimWhileHere then
			E.AimWhileHere(shownIndex())
			T.Hide()
		end
	end)
	f:SetScript("OnEnter", function(self)
		W.Tooltip(self, "ANCHOR_BOTTOM", L["While you're here"], {
			{ L["Click to point the arrow here"], Theme.Accent() },
			{ L["Right-click: not now, around here (twice: for the rest of this zone)."], Theme.Color("textDim") },
		})
	end)
	f:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	f:Hide()
	T.frame = f
end

local function expire(mine)
	if mine ~= token or not (f and f:IsShown()) then return end
	if f:IsMouseOver() then
		ns.After(2, function() expire(mine) end)
		return
	end
	T.Hide()
end

function T.Show(v)
	if not f then build() end
	token = token + 1
	local mine = token
	f.Icon:SetTexture(Theme.VerbIcon(v.here == "turnin" and "turnin" or v.t))
	f.Text:SetText(text(v))
	local was = f:IsShown()
	f:Show()
	Anim.To(f, "alpha", was and f:GetAlpha() or 0, 1, Anim.BASE, "out")
	Anim.To(f, "offset", 8, 0, Anim.BASE, "out")
	ns.After(SECONDS, function() expire(mine) end)
end

function T.Hide()
	if not (f and f:IsShown()) then return end
	token = token + 1
	local mine = token
	Anim.To(f, "offset", 0, 6, Anim.FAST, "out")
	Anim.To(f, "alpha", f:GetAlpha(), 0, Anim.FAST, "out", function()
		if mine == token then f:Hide() end
	end)
end

function T.Chime()
	if not (ns.Get("behavior.whileHereSound") and PlaySoundFile) then return false end
	local now = GetTime()
	if now - soundAt < SOUND_EVERY then return false end
	soundAt = now
	PlaySoundFile(SOUND, "SFX")
	return true
end

ns.On("WHILE_HERE_CHANGED", function()
	local E = ns.Engine
	local list = E and E.GetWhileHereList and E.GetWhileHereList() or {}
	local new, cur = nil, nil
	for _, v in ipairs(list) do
		if (v.appeared or 0) > seen and (not new or v.appeared > new.appeared) then new = v end
		if v.step .. ":" .. v.index == shownKey then cur = v end
	end
	if not new then
		if cur then
			if f and f:IsShown() then f.Text:SetText(text(cur)) end
		else
			shownKey = nil
			T.Hide()
		end
		return
	end
	seen = new.appeared
	if not ns.IsLoggedIn() then return end
	T.Chime()
	if windowShows() then return end
	shownKey = new.step .. ":" .. new.index
	T.Show(new)
end)
