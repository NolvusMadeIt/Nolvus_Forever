


































local ADDON, ns = (...), NolvusQuests
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local T = {}
UI.WhileHereToast = T

local WIDTH, HEIGHT, PAD = 320, 46, 12



local HOUSE_W, HOUSE_H, HOUSE_PAD, RING = 360, 56, 16, 32
local HOUSE_X = HOUSE_PAD + RING + 12

function T.Size()
	if Theme.House("toastBand") then return HOUSE_W, HOUSE_H end
	return WIDTH, HEIGHT
end

local TOP_Y = -150
local SECONDS = 8
local DIST = { round = 5 }

local SOUND = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\Sounds\\while-here.ogg"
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
		if shownKey and v.appeared == shownKey then return i end
	end
	return 1
end


local function windowShows()
	local GF = UI.GuideFrame
	local F = GF and GF.frame
	return F ~= nil and F:IsVisible()
end


local function looks() return UI.Toasts end





local function houseBand(c)
	local b = CreateFrame("Frame", nil, c)
	b:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	b:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
	b.Night, b.Haze, b.Band = W.Night(b, { height = HOUSE_H, sub = -6 }, true)
	b.Ring = W.Tex(b, "ARTWORK", "qol-ring", "accent")
	b.Ring:SetSize(RING, RING)
	b.Ring:SetPoint("LEFT", c, "LEFT", HOUSE_PAD, 0)
	b.Icon = W.Tex(b, "OVERLAY", nil, "accent")
	b.Icon:SetSize(16, 16)
	b.Icon:SetPoint("CENTER", b.Ring, "CENTER", 0, 0)
	b.Head = W.Text(b, "small", "accent")
	b.Text = W.Text(b, "body", "text")
	b.Text:SetWordWrap(true)
	b.Text:SetMaxLines(2)
	b.Text:SetWidth(HOUSE_W - HOUSE_X - HOUSE_PAD)
	b.Text:SetPoint("TOPLEFT", b.Head, "BOTTOMLEFT", 0, -4)

	local lit = CreateFrame("Frame", nil, b)
	lit:SetAllPoints(c)
	W.Rim(lit, { height = HOUSE_H })
	c.psHouse = b
	return b
end





local function layout(c)
	local house = Theme.House("toastBand")
	local b = c.psHouse or (house and houseBand(c))
	if b then b:SetShown(house) end
	for _, r in ipairs({ c.Edge, c.Icon, c.Head, c.Text }) do r:SetShown(not house) end
	local v = c.psLine
	if not v then return end
	local icon, s, dist = Theme.VerbIcon(v.here == "turnin" and "turnin" or v.t), UI.HereText(v), v.yards and ns.FormatDistance(v.yards, DIST)
	if house then
		b.Icon:SetTexture(icon)
		b.Head:SetText(dist and (L["While you're here"] .. "  \194\183  |c" .. Theme.Hex("textDim") .. dist .. "|r") or L["While you're here"])
		b.Text:SetText(s)
		local block = b.Head:GetStringHeight() + 4 + b.Text:GetStringHeight()
		local h = math.max(HOUSE_H, math.ceil(block + 24))
		c:SetSize(HOUSE_W, h)
		b.Head:ClearAllPoints()
		b.Head:SetPoint("TOPLEFT", c, "TOPLEFT", HOUSE_X, -math.floor((h - block) / 2 + 0.5))
		b.Band:SetTexCoord(Theme.BandCoords(HOUSE_W - 2, h - 2))
	else
		c.Icon:SetTexture(icon)
		c.Text:SetText(dist and (s .. "  \194\183  " .. dist) or s)
		c:SetSize(WIDTH, math.max(HEIGHT, math.ceil(c.Head:GetStringHeight() + c.Text:GetStringHeight() + 22)))
	end
end


local function newToast(parent, name)
	local c = CreateFrame("Button", name, parent)
	c:SetSize(WIDTH, HEIGHT)

	c.psLight = true
	Theme.Skin(c, "window")
	c.Edge = W.Tex(c, "ARTWORK", nil, "accent")
	c.Edge:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	c.Edge:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 1, 1)
	c.Edge:SetWidth(2)
	c.Icon = c:CreateTexture(nil, "ARTWORK")
	c.Icon:SetSize(16, 16)
	W.Color(c.Icon, "accent")
	c.Icon:SetPoint("LEFT", c, "LEFT", PAD + 2, 0)
	c.Head = W.Text(c, "small", "accent")
	c.Head:SetPoint("TOPLEFT", c, "TOPLEFT", PAD + 2 + 16 + 10, -8)
	c.Head:SetText(L["While you're here"])
	c.Text = W.Text(c, "label", "text")
	c.Text:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", PAD + 2 + 16 + 10, 8)
	c.Text:SetWidth(WIDTH - (PAD + 2 + 16 + 10) - PAD)
	local TS = looks()
	if TS then

		TS.Attach("whilehere", c, { shared = true, hide = function() T.Hide() end, relayout = layout })
	end
	return c
end



local function ownPlace()
	local p = ns.Get("toasts.whilehere.point")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = { "TOP", 0, TOP_Y } end
	Anim.Anchor(f, p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0)
end

local function place()
	local TS = looks()
	if TS and TS.Place("whilehere", f, ownPlace) then return end
	ownPlace()
end

local function build()
	f = newToast(ns.UIParent, "NolvusQuestsWhileHereToast")
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	place()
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


local function seconds()
	local TS = looks()
	local v = TS and tonumber(TS.Get("whilehere", "seconds"))
	return v and v > 0 and v or SECONDS
end

function T.Show(v)
	if not f then build() end
	token = token + 1
	local mine = token
	f.psLine = v
	layout(f)
	local was = f:IsShown()
	place()
	f:Show()
	local TS = looks()
	if TS then
		TS.Enter("whilehere", f, 8, Anim.BASE, was and f:GetAlpha() or 0)
	else
		Anim.To(f, "alpha", was and f:GetAlpha() or 0, 1, Anim.BASE, "out")
		Anim.To(f, "offset", 8, 0, Anim.BASE, "out")
	end
	ns.After(seconds(), function() expire(mine) end)
end

function T.Hide()
	if not (f and f:IsShown()) then return end
	token = token + 1
	local mine = token
	local function gone()
		if mine == token then f:Hide() end
	end
	local TS = looks()
	if TS then
		TS.Leave("whilehere", f, 6, Anim.FAST, gone)
		return
	end
	Anim.To(f, "offset", 0, 6, Anim.FAST, "out")
	Anim.To(f, "alpha", f:GetAlpha(), 0, Anim.FAST, "out", gone)
end



function T.Chime()
	if not (ns.Get("behavior.whileHereSound") and PlaySoundFile) or ns.Hidden() or ns.PauseHides("nagging") then return false end
	local now = GetTime()
	if now - soundAt < SOUND_EVERY then return false end
	soundAt = now
	ns.PlaySoundFile(SOUND, "SFX")
	return true
end





ns.On("WHILE_HERE_CHANGED", function()
	local E = ns.Engine
	local list = E and E.GetWhileHereList and E.GetWhileHereList() or {}
	local new, cur = nil, nil
	for _, v in ipairs(list) do
		if (v.appeared or 0) > seen and (not new or v.appeared > new.appeared) then new = v end
		if shownKey and v.appeared == shownKey then cur = v end
	end
	if not new then
		if cur then
			if f and f:IsShown() then
				f.psLine = cur
				layout(f)
			end
		else
			shownKey = nil
			T.Hide()
		end
		return
	end
	seen = new.appeared
	if not ns.IsLoggedIn() then return end
	T.Chime()

	if windowShows() or ns.Hidden() or ns.PauseHides("nagging") then return end
	shownKey = new.appeared
	T.Show(new)
end)


ns.On("NOLVUSQUESTS_HIDDEN", function(hidden)
	if not (hidden and f and f:IsShown()) then return end
	token = token + 1
	shownKey = nil
	f:Hide()
end)


ns.On("NOLVUSQUESTS_PAUSED", function()
	if not (ns.PauseHides("nagging") and f and f:IsShown()) then return end
	token = token + 1
	shownKey = nil
	f:Hide()
end)


ns.On("SETTING_CHANGED", function(path)
	if (path == "toasts.whilehere.point" or path == "toasts" or path == "") and f and f:IsShown() then place() end
end)


Theme.OnChanged(function()
	if f and f:IsShown() then layout(f) end
end)
