-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy
local Theme = ns.Theme
local floor, type, ipairs, pairs = math.floor, type, ipairs, pairs

---------------------------------------------------------------------------
-- Savanna: the tracker's second theme (Settings: Tracker settings > Appearance > Theme).
-- A look only: it dresses the same frames the default theme (Nolvo) uses - the guide window, its
-- side tabs, NPC & Tips, the Statistics slide-out and the tracker's menus - and never touches what
-- they do. Every value lives in the one style table below.
--   Values read from the reference tracker's UI code (UI/Theme.lua colour table and panel edges,
--   UI/StepPanel.lua header/card colours and spacing, UI/Widgets.lua menu metrics). Their art is not
--   used: everything is drawn with the game's plain white texture, Blizzard's portrait mask and our
--   own logo. Differences: our logo sits on the right, every accent follows the player's class
--   colour, and every background is fully solid (no alpha, no sheen texture).
---------------------------------------------------------------------------

local SV = {
	-- panels (StepPanel.lua NAVY) and the header (NAVY_HEAD): base colour and the lighter top shade
	bg = { 0.047, 0.078, 0.165 }, bgTop = { 0.125, 0.190, 0.360 },
	head = { 0.055, 0.086, 0.180 }, headHi = { 0.150, 0.225, 0.420 },
	-- the travel notice card (StepPanel.lua alertCard tint)
	alert = { 0.110, 0.071, 0.031 }, alertTop = { 0.260, 0.165, 0.060 },
	-- the hairline round every piece (Theme.lua c.edge, alphas top 0.35 / bottom 0.25 / sides 0.28),
	-- blended onto the base here so the line itself is solid
	edge = { 0.55, 0.65, 0.80 }, edgeTop = 0.35, edgeBottom = 0.25, edgeSide = 0.28,
	-- top shade height (Skin sheen: 30 on the header, 40 on a card), the accent line (2 px, 1 px in)
	headShade = 30, cardShade = 40, menuShade = 20, accentH = 2, accentIn = 1,
	-- the reference's amber (Theme.lua c.amber): used only if the class colour can't be read
	amber = { 1.00, 0.54, 0.12 },
	-- text colours (Theme.lua c.text / c.muted / c.good)
	text = { 0.91, 0.93, 0.95 }, muted = { 0.58, 0.64, 0.72 }, good = { 0.36, 0.95, 0.65 },
	-- the menu (Widgets.lua menuFrame/menuRow): row 20, header 22, divider 7, min width 220, pad 5
	menuRow = 20, menuHead = 22, menuSep = 7, menuW = 220, menuPad = 5,
	-- the header (StepPanel.lua HEAD_H 34, HEAD_X 20, TOP 4, EMBLEM 42, PAD 8; collapse/next/prev 12/16/16
	-- at y -5/-5/-5 + the buttons' own centring, title at -5, step text and level 7 up, track 2 px 3 up,
	-- the gear badge 17 with a 13 cog at the emblem's corner (-7, 8)). The round portrait is our logo and
	-- sits on the RIGHT, so the buttons, the track and the level text clear it by emblem / 2 + 6 past HEAD_X.
	headH = 34, headTop = 4, headX = 20, logo = 42, logoGlyph = 30, pad = 8,
	titleTop = 5, titleGap = 6, stepBottom = 7, trackBottom = 3, trackH = 2,
	btn = 16, btnIcon = 11, btnY = 8, btnGap = 3, clusterGap = 6,
	cogBg = 17, cog = 13, cogX = -7, cogY = 8, levelW = 44, footH = 8,
}
SV.rightClear = SV.headX + SV.logo / 2 + 6
Theme.SAVANNA = SV

local WHITE = "Interface\\Buttons\\WHITE8x8"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

function Theme.Savanna()
	return ns.Get and ns.Get("ui.theme") == "savanna" or false
end

-- every yellow / orange accent: the player's class colour (C_ClassColor / RAID_CLASS_COLORS)
function Theme.SavannaAccent()
	-- Lua `and` only keeps the first return, so do not write `fn and fn()`.
	local r, g, b
	if Theme.ClassColor then r, g, b = Theme.ClassColor() end
	if type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
	return SV.amber[1], SV.amber[2], SV.amber[3]
end

-- Always three numbers, never a table or nil: a missing colour falls back to the gold title
function Theme.SavannaTitleColor(fallback)
	local r, g, b
	if Theme.Savanna() then r, g, b = Theme.SavannaAccent() end
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
		if type(fallback) == "table" then
			if type(fallback[1]) == "number" then r, g, b = fallback[1], fallback[2], fallback[3]
			elseif type(fallback.r) == "number" then r, g, b = fallback.r, fallback.g, fallback.b
			end
		end
	end
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then r, g, b = 1, 0.82, 0 end
	return r, g, b
end

-- inside one of the frames Savanna dresses (flagged psSavanna), while Savanna is the theme
local function owned(o)
	local depth = 0
	while o and depth < 30 do
		if type(o) == "table" and rawget(o, "psSavanna") then return true end
		o = o.GetParent and o:GetParent()
		depth = depth + 1
	end
	return false
end
function Theme.SavannaOwns(o)
	return Theme.Savanna() and owned(o) or false
end

-- W.Color's hook: the accent and gold title roles take the class colour inside Savanna's frames
local CLASS_ROLES = { accent = true, title = true }
function Theme.SavannaColor(region, role)
	if not CLASS_ROLES[role] or not Theme.Savanna() then return nil end
	if not owned(region.GetParent and region:GetParent()) then return nil end
	return Theme.SavannaAccent()
end

local function mix(c, base, a)
	return c[1] * a + base[1] * (1 - a), c[2] * a + base[2] * (1 - a), c[3] * a + base[3] * (1 - a)
end

local function kit(f)
	local k = rawget(f, "psSavannaKit")
	if not k then
		k = {}
		f.psSavannaKit = k
	end
	return k
end

local function tex(f, k, key, layer, sub)
	local t = k[key]
	if not t then
		t = f:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(WHITE)
		k[key] = t
	end
	t:Show()
	return t
end

-- Forever 1.60 Texture:SetGradient(orientation, minColor, maxColor) takes ColorMixins
-- (SimpleTextureBaseAPIDocumentation.lua). minColor is the bottom of a VERTICAL gradient.
-- The solid colour is applied first so a failed or missing gradient never leaves a white fill.
local function rgb(c)
	if type(c) == "table" then
		if type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then return c[1], c[2], c[3] end
		if type(c.r) == "number" and type(c.g) == "number" and type(c.b) == "number" then return c.r, c.g, c.b end
	end
end

local function shade(t, top, bottom)
	local br, bg, bb = rgb(bottom)
	local tr, tg, tb = rgb(top)
	if not br then br, bg, bb = tr, tg, tb end
	if not (t and br) then return end
	t:SetVertexColor(br, bg, bb, 1)
	if not (tr and t.SetGradient and CreateColor) then return end
	local minC, maxC = CreateColor(br, bg, bb, 1), CreateColor(tr, tg, tb, 1)
	local ok = pcall(t.SetGradient, t, "VERTICAL", minC, maxC)
	if not ok then t:SetVertexColor(br, bg, bb, 1) end
end

local function logo(f, k)
	local o = k.logo
	if not o then
		o = CreateFrame("Frame", nil, f)
		o:EnableMouse(false)
		o.Disc = o:CreateTexture(nil, "ARTWORK", nil, 0)
		o.Disc:SetTexture(MASK)
		o.Disc:SetAllPoints(o)
		o.Ring = o:CreateTexture(nil, "ARTWORK", nil, 1)
		o.Ring:SetTexture(MASK)
		o.Ring:SetPoint("TOPLEFT", o, "TOPLEFT", -1, 1)
		o.Ring:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", 1, -1)
		o.Glyph = o:CreateTexture(nil, "OVERLAY")
		o.Glyph:SetTexture(Theme.Media("logo"))
		o.Glyph:SetPoint("CENTER", o, "CENTER", 0, 0)
		k.logo = o
	end
	o:SetSize(SV.logo, SV.logo)
	o.Glyph:SetSize(SV.logoGlyph, SV.logoGlyph)
	o.Disc:SetDrawLayer("ARTWORK", 1)
	o.Ring:SetDrawLayer("ARTWORK", 0)
	do
		local hr, hg, hb = rgb(SV.headHi)
		if not hr then hr, hg, hb = rgb(SV.head) end
		o.Disc:SetVertexColor(hr or 0.055, hg or 0.086, hb or 0.180, 1)
	end
	local r, g, b = Theme.SavannaAccent()
	o.Ring:SetVertexColor(r, g, b, 1)
	o:SetFrameLevel(f:GetFrameLevel() + 30)
	o:Show()
	return o
end

-- the default theme's frame art on these frames: hidden while Savanna dresses them (they come back
-- with the next repaint of the default theme)
local NOLVO_ART = {
	guide = { "metal", "citadelFrame", "friendsNine", "friendsStreaks", "citadelBd", "tbNine", "tbFill", "tbShade" },
	panel = { "tbNine", "tbFill", "tbShade", "friendsNine", "friendsStreaks", "metal", "citadelFrame" },
	tabs = { "menuBg" },
	menu = {},
	alert = {},
}

local KEYS = { "bg", "head", "eTop", "eBottom", "eLeft", "eRight", "accent", "logo" }
local function undress(f)
	local k = rawget(f, "psSavannaKit")
	if not k then return false end
	for _, key in ipairs(KEYS) do if k[key] then k[key]:Hide() end end
	return false
end

-- Dress a frame in Savanna. kind: "guide" (the guide window), "panel" (NPC & Tips, Statistics),
-- "tabs" (the side tabs), "menu" (a menu's overlay), "alert" (the notice card), or false to take Savanna off. opts.headTo: the
-- frame whose bottom ends the header shade (the guide window's step row, a panel's title row).
-- Returns true while dressed.
function Theme.SavannaDress(f, kind, opts)
	if type(f) ~= "table" or not f.CreateTexture then return false end
	if not kind or not Theme.Savanna() then return undress(f) end
	opts = opts or {}
	local hide = Theme.KitHide
	if hide then for _, key in ipairs(NOLVO_ART[kind] or {}) do hide(f, key) end end
	local k = kit(f)
	local ground, groundTop = SV.bg, SV.bgTop
	if kind == "alert" then ground, groundTop = SV.alert, SV.alertTop end
	local base = kind == "guide" and SV.head or ground
	-- the solid ground: over the frame's own background art (sublevel 6), under its children
	local bg = tex(f, k, "bg", "BACKGROUND", 6)
	bg:ClearAllPoints()
	bg:SetAllPoints(f)
	bg:SetVertexColor(ground[1], ground[2], ground[3], 1)
	-- the header (or top) shade: from the lighter top colour down to the base, solid
	local hd = tex(f, k, "head", "BACKGROUND", 7)
	hd:ClearAllPoints()
	hd:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	hd:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
	local headTo = opts.headTo
	if headTo and headTo.GetBottom and headTo:IsShown() then
		hd:SetPoint("BOTTOM", headTo, "BOTTOM", 0, 0)
		shade(hd, SV.headHi, SV.head)
	else
		hd:SetHeight(kind == "menu" and SV.menuShade or SV.cardShade)
		shade(hd, groundTop, ground)
	end
	-- the hairline edges, blended solid onto the base
	local er, eg, eb = mix(SV.edge, base, SV.edgeTop)
	local t = tex(f, k, "eTop", "BORDER", 6)
	t:ClearAllPoints(); t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0); t:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0); t:SetHeight(1)
	t:SetVertexColor(er, eg, eb, 1)
	er, eg, eb = mix(SV.edge, ground, SV.edgeBottom)
	t = tex(f, k, "eBottom", "BORDER", 6)
	t:ClearAllPoints(); t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0); t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0); t:SetHeight(1)
	t:SetVertexColor(er, eg, eb, 1)
	er, eg, eb = mix(SV.edge, ground, SV.edgeSide)
	for _, side in ipairs({ "Left", "Right" }) do
		t = tex(f, k, "e" .. side, "BORDER", 6)
		t:ClearAllPoints()
		t:SetPoint("TOP" .. side:upper(), f, "TOP" .. side:upper(), 0, 0)
		t:SetPoint("BOTTOM" .. side:upper(), f, "BOTTOM" .. side:upper(), 0, 0)
		t:SetWidth(1)
		t:SetVertexColor(er, eg, eb, 1)
	end
	-- the thin accent line along the top, in the class colour (not on the side tabs)
	if kind ~= "tabs" and kind ~= "alert" then
		local a = tex(f, k, "accent", "ARTWORK", 7)
		a:ClearAllPoints()
		a:SetPoint("TOPLEFT", f, "TOPLEFT", SV.accentIn, -SV.accentIn)
		a:SetPoint("TOPRIGHT", f, "TOPRIGHT", -SV.accentIn, -SV.accentIn)
		a:SetHeight(SV.accentH)
		local r, g, b = Theme.SavannaAccent()
		a:SetVertexColor(r, g, b, 1)
	elseif k.accent then
		k.accent:Hide()
	end
	-- our logo, the round portrait, on the right of the guide window's header; the window's own name
	-- row gives way (the header carries the title) and only the header's top margin is left above it
	if kind == "guide" and headTo then
		local o = logo(f, k)
		o:ClearAllPoints()
		o:SetPoint("CENTER", headTo, "RIGHT", -(SV.headX + 2), 0)
		if Theme.KitHide then Theme.KitHide(f, "citadelBar") end
		f.psGuideHeadH = SV.headTop
	elseif k.logo then
		k.logo:Hide()
	end
	return true
end

-- the gold title colour of the tracker's title rows, in Savanna the class colour
function Theme.SavannaTitle(default)
	local r, g, b = Theme.SavannaTitleColor(default)
	return { r, g, b }
end
