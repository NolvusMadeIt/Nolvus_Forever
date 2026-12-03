

























local ns = NolvusQuests
local Theme = ns.Theme
local P = Theme.Paint

local pairs, ipairs, type, unpack, max, min = pairs, ipairs, type, unpack, math.max, math.min


local CLASSIC = {
	tile = { "Interface\\Tooltips\\UI-Tooltip-Background", 64, 64, 0, 1, 0, 1 },
	dialogTile = { "Interface\\DialogFrame\\UI-DialogBox-Background", 64, 64, 0, 1, 0, 1 },
	rim = { "Interface\\ChatFrame\\ChatFrameTab", 64, 32, 0, 1, 0, 1 },


	chatTab = { "Interface\\ChatFrame\\ChatFrameTab", 58, 22, 3 / 64, 61 / 64, 10 / 32, 1 },

	header = { "Interface\\DialogFrame\\UI-DialogBox-Header", 256, 64, 0, 1, 0, 1 },
	tab = { "Interface\\OptionsFrame\\UI-OptionsFrame-InActiveTab", 111, 25, 9 / 128, 120 / 128, 7 / 32, 1 },
	tabActive = { "Interface\\OptionsFrame\\UI-OptionsFrame-ActiveTab", 114, 31, 7 / 128, 121 / 128, 0, 31 / 32 },
	check = { "Interface\\Buttons\\UI-CheckBox-Up", 32, 32, 0, 1, 0, 1 },
	checkOn = { "Interface\\Buttons\\UI-CheckBox-Check", 32, 32, 0, 1, 0, 1 },
	checkLit = { "Interface\\Buttons\\UI-CheckBox-Highlight", 32, 32, 0, 1, 0, 1 },
	slThumb = { "Interface\\Buttons\\UI-SliderBar-Button-Horizontal", 32, 32, 0, 1, 0, 1 },
	slTile = { "Interface\\Buttons\\UI-SliderBar-Background", 8, 8, 0, 1, 0, 1 },
	ddArrow = { "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up", 32, 32, 0, 1, 0, 1 },

	ddLeft = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 25, 64, 0, 0.1953125, 0, 1 },
	ddMiddle = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 115, 64, 0.1953125, 0.8046875, 0, 1 },
	ddRight = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 25, 64, 0.8046875, 1, 0, 1 },


	inputLeft = { "Interface\\Common\\Common-Input-Border", 8, 20, 0, 8 / 128, 0, 20 / 32 },
	inputMiddle = { "Interface\\Common\\Common-Input-Border", 112, 20, 8 / 128, 120 / 128, 0, 20 / 32 },
	inputRight = { "Interface\\Common\\Common-Input-Border", 8, 20, 120 / 128, 1, 0, 20 / 32 },
	close = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Up", 32, 32, 0, 1, 0, 1 },
	closeDown = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Down", 32, 32, 0, 1, 0, 1 },
	closeLit = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", 32, 32, 0, 1, 0, 1 },
	prev = { "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up", 32, 32, 0, 1, 0, 1 },
	next = { "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up", 32, 32, 0, 1, 0, 1 },


	rowLit = { "Interface\\QuestFrame\\UI-QuestTitleHighlight", 128, 16, 0, 1, 0, 1 },
	rowHover = { "Interface\\QuestFrame\\UI-QuestLogTitleHighlight", 128, 16, 0, 1, 0, 1 },
	statusFill = { "Interface\\TargetingFrame\\UI-StatusBar", 64, 8, 0, 1, 0, 1 },


	scrollUp = { "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up", 16, 16, 0.2, 0.8, 0.25, 0.75 },
	scrollDown = { "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up", 16, 16, 0.2, 0.8, 0.25, 0.75 },
	knob = { "Interface\\Buttons\\UI-ScrollBar-Knob", 16, 16, 0.25, 0.75, 0.25, 0.75 },


	castbar = { "Interface\\CastingBar\\UI-CastingBar-Border", 224, 32, 16 / 256, 240 / 256, 16 / 64, 48 / 64 },
}



local DIALOG_EDGE = "Interface\\DialogFrame\\UI-DialogBox-Border"
local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
local SLIDER_EDGE = "Interface\\Buttons\\UI-SliderBar-Border"

local METAL = { "UI-Frame-Metal-CornerTopLeft", "_UI-Frame-Metal-EdgeTop", "UI-Frame-Metal-CornerTopRight",
	"!UI-Frame-Metal-EdgeLeft", false, "!UI-Frame-Metal-EdgeRight",
	"UI-Frame-Metal-CornerBottomLeft", "_UI-Frame-Metal-EdgeBottom", "UI-Frame-Metal-CornerBottomRight" }
local INSET = { "UI-Frame-InnerTopLeft", "_UI-Frame-InnerTopTile", "UI-Frame-InnerTopRight",
	"!UI-Frame-InnerLeftTile", false, "!UI-Frame-InnerRightTile",
	"UI-Frame-InnerBotLeftCorner", "_UI-Frame-InnerBotTile", "UI-Frame-InnerBotRight" }
local TOOLTIP_NINE = { "Tooltip-NineSlice-CornerTopLeft", "_Tooltip-NineSlice-EdgeTop", "Tooltip-NineSlice-CornerTopRight",
	"!Tooltip-NineSlice-EdgeLeft", false, "!Tooltip-NineSlice-EdgeRight",
	"Tooltip-NineSlice-CornerBottomLeft", "_Tooltip-NineSlice-EdgeBottom", "Tooltip-NineSlice-CornerBottomRight" }


local function settingsParts(k)
	k.metal, k.inset, k.tooltip = METAL, INSET, TOOLTIP_NINE
	k.tab = { "Options_Tab_Left", "Options_Tab_Middle", "Options_Tab_Right" }
	k.tabActive = { "Options_Tab_Active_Left", "Options_Tab_Active_Middle", "Options_Tab_Active_Right" }
	k.check, k.checkOn = "checkbox-minimal", "checkmark-minimal"
	k.slider = { "Minimal_SliderBar_Left", "_Minimal_SliderBar_Middle", "Minimal_SliderBar_Right" }
	k.slThumb, k.slBack, k.slForward = "Minimal_SliderBar_Button", "Minimal_SliderBar_Button_Left", "Minimal_SliderBar_Button_Right"
	k.dropdown, k.dropdownLit, k.dropdownArrow = "common-dropdown-c-button", "common-dropdown-c-button-hover-1", "common-dropdown-c-button-hover-arrow"
	k.menu = "common-dropdown-bg"
	k.close, k.closeDown, k.closeLit = "RedButton-Exit", "RedButton-exit-pressed", "RedButton-Highlight"

	if not k.bareIcons then k.plate, k.plateHover = "common-button-tertiary-square-normal", "common-button-tertiary-square-hover" end
	k.navLit, k.navHover = "Options_List_Active", "Options_List_Hover"
	k.streaks = "_UI-Frame-TopTileStreaks"


	if k.header == nil then k.header = "UI-QuestTracker-Primary-Objective-Header" end
	k.scroll = { track = { "minimal-scrollbar-track-top", "!minimal-scrollbar-track-middle", "minimal-scrollbar-track-bottom" },
		thumb = { "minimal-scrollbar-small-thumb-top", "minimal-scrollbar-small-thumb-middle", "minimal-scrollbar-small-thumb-bottom" },
		up = "minimal-scrollbar-arrow-top", down = "minimal-scrollbar-arrow-bottom", width = 8, inset = 19 }
	return k
end

local KITS = {







	forever = settingsParts({
		source = "atlas",
		flat = true,
		metalOut = { 8, 16, 2, 8 },
		metalSize = { { 95, 95 }, { 128, 95 }, { 95, 95 }, { 95, 128 }, false, { 95, 128 }, { 95, 100 }, { 128, 100 }, { 95, 100 } },
		closeSize = 28, closeAt = { 0, 3 },
		slim = "UI-HUD-ActionBar-Frame",
		strip = "Options_HorizontalDivider",






		tabClear = 6, tabGap = 5,
		card = "common-button-list-small", cardHover = "common-button-list-small-hover", cardSelected = "common-button-list-small-selected",
		rowLit = "common-button-list-small-selected",
		status = { bg = "Legacy-Progressbar-BG", fill = "Legacy-Progressbar-Fill", frame = "Legacy-Progressbar-Frame" },
	}),










	blizzard = settingsParts({
		source = "retail",
		metalOut = { 8, 16, 4, 3 },
		closeSize = 24, closeAt = { 1, 0 },
		meter = "damagemeters-background",
		toast = { "Toast-NineSlice-CornerTopLeft", "_Toast-NineSlice-EdgeTop", "Toast-NineSlice-CornerTopRight",
			"!Toast-NineSlice-EdgeLeft", false, "!Toast-NineSlice-EdgeRight",
			"Toast-NineSlice-CornerBottomLeft", "_Toast-NineSlice-EdgeBottom", "Toast-NineSlice-CornerBottomRight" },
		headerFill = { 0.122, 0.122, 0.122 }, header = false, bareIcons = true,
		rowFlat = { 0.165, 0.165, 0.165 }, flushBare = true,
		redButton = { "128-RedButton-Left", "_128-RedButton-Center", "128-RedButton-Right",
			pressed = { "128-RedButton-Left-Pressed", "_128-RedButton-Center-Pressed", "128-RedButton-Right-Pressed" },
			disabled = { "128-RedButton-Left-Disabled", "_128-RedButton-Center-Disabled", "128-RedButton-Right-Disabled" },
			lit = "128-RedButton-Highlight" },
	}),



	classic = {
		source = "file",
		tab = { "tab" }, tabActive = { "tabActive" }, chatTab = "chatTab",
		check = "check", checkOn = "checkOn", checkLit = "checkLit",

		closeInk = 19 / 32,
		slThumb = "slThumb",
		ddArrow = "ddArrow",
		close = "close", closeDown = "closeDown", closeLit = "closeLit",
		prev = "prev", next = "next",
		rowLit = "rowLit", navLit = "rowLit", rowHover = "rowHover",
		scroll = { up = "scrollUp", down = "scrollDown", knob = "knob", width = 16, inset = 16 },

		status = { color = { 0.58, 0, 0.55 } },
	},
}
Theme.KITS = KITS




function Theme.Kit()
	return KITS[Theme.SkinKey()]
end





local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
local MARBLE = "Interface\\FrameGeneral\\UI-Background-Marble"

local function region(kit, name)
	if not name then return nil end
	if kit.source == "file" then
		local a = CLASSIC[name]
		if a then return a[1], a[4], a[5], a[6], a[7], a[2], a[3] end
	elseif kit.source == "retail" then
		local a = ns.GameArt and ns.GameArt[name]
		if a then return a[1], a[4], a[5], a[6], a[7], a[2], a[3] end
	else
		local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
		if info then
			return info.file or info.filename, info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord, info.width, info.height
		end
	end
end
Theme.KitRegion = region



local function draw(t, kit, name, u0, u1, v0, v1)
	local file, l, r, tp, b, w, h = region(kit, name)
	if not file then
		t:Hide()
		return nil
	end
	t:SetTexture(file)
	u0, u1, v0, v1 = u0 or 0, u1 or 1, v0 or 0, v1 or 1
	local du, dv = r - l, b - tp
	t:SetTexCoord(l + du * u0, l + du * u1, tp + dv * v0, tp + dv * v1)


	Theme.TintArt(t)
	t:SetBlendMode("BLEND")
	t:Show()
	return w, h
end
Theme.KitDraw = draw


local function file(t, path, tile)
	t:SetTexture(path, tile and "REPEAT" or nil, tile and "REPEAT" or nil)
	t:SetTexCoord(0, 1, 0, 1)
	if t.SetHorizTile then t:SetHorizTile(tile and true or false); t:SetVertTile(tile and true or false) end
	Theme.TintArt(t)
	t:Show()
	return t
end


local function litPiece(t, kit, what)
	if type(what) ~= "table" then return draw(t, kit, what) end
	file(t, Theme.Media("white"))
	Theme.TintArt(t, what[1], what[2], what[3], 1)
	t:SetBlendMode("BLEND")
end



local function store(f)
	f.psSkin = f.psSkin or {}
	local k = f.psSkin.kit
	if not k then
		k = {}
		f.psSkin.kit = k
	end
	return k
end

local function tex(f, key, layer, sub, host)
	local k = store(f)
	local t = k[key]
	if not t then
		t = (host or f):CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
		k[key] = t
	end
	return t
end


local function child(f, key, levelUp, kind)
	local k = store(f)
	local o = k[key]
	if not o then
		o = CreateFrame(kind or "Frame", nil, f)
		k[key] = o
	end
	o:SetFrameLevel(max(0, f:GetFrameLevel() + (levelUp or 6)))
	o:Show()
	return o
end

local function hideKey(f, key)
	local k = f.psSkin and f.psSkin.kit
	local v = k and k[key]
	if not v then return end
	if v.Hide then v:Hide() else for _, t in pairs(v) do if t and t.Hide then t:Hide() end end end
end
Theme.KitHide = hideKey






local function nine(f, key, kit, names, host, out, layer, sub, sizes)
	out = out or { 0, 0, 0, 0 }
	local k = store(f)
	local p = k[key]
	if not p then
		p = {}
		for i = 1, 9 do p[i] = host:CreateTexture(nil, layer or "BORDER", nil, sub or 0) end
		k[key] = p
	end
	local sz = {}
	for i = 1, 9 do
		local w, h
		if names[i] then w, h = draw(p[i], kit, names[i]) else p[i]:Hide() end
		if sizes and sizes[i] then w, h = sizes[i][1], sizes[i][2] end
		sz[i] = { w or 0, h or 0 }
		p[i]:ClearAllPoints()
	end
	p[1]:SetPoint("TOPLEFT", host, "TOPLEFT", -out[1], out[2]); p[1]:SetSize(sz[1][1], sz[1][2])
	p[3]:SetPoint("TOPRIGHT", host, "TOPRIGHT", out[3], out[2]); p[3]:SetSize(sz[3][1], sz[3][2])
	p[7]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", -out[1], -out[4]); p[7]:SetSize(sz[7][1], sz[7][2])
	p[9]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", out[3], -out[4]); p[9]:SetSize(sz[9][1], sz[9][2])
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("TOPRIGHT", p[3], "TOPLEFT"); p[2]:SetHeight(sz[2][2])
	p[8]:SetPoint("BOTTOMLEFT", p[7], "BOTTOMRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT"); p[8]:SetHeight(sz[8][2])
	p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMLEFT", p[7], "TOPLEFT"); p[4]:SetWidth(sz[4][1])
	p[6]:SetPoint("TOPRIGHT", p[3], "BOTTOMRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT"); p[6]:SetWidth(sz[6][1])
	p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
	return p
end



local function nineOf(f, key, kit, name, cu, cv, cw, ch, host, out, layer, sub, noCentre)
	out = out or { 0, 0, 0, 0 }
	local k = store(f)
	local p = k[key]
	if not p then
		p = {}
		for i = 1, 9 do p[i] = host:CreateTexture(nil, layer or "BORDER", nil, sub or 0) end
		k[key] = p
	end
	local us = { { 0, cu }, { cu, 1 - cu }, { 1 - cu, 1 } }
	local vs = { { 0, cv }, { cv, 1 - cv }, { 1 - cv, 1 } }
	for row = 1, 3 do
		for col = 1, 3 do
			local i = (row - 1) * 3 + col
			draw(p[i], kit, name, us[col][1], us[col][2], vs[row][1], vs[row][2])
			p[i]:ClearAllPoints()
		end
	end
	if noCentre then p[5]:Hide() end
	p[1]:SetPoint("TOPLEFT", host, "TOPLEFT", -out[1], out[2]); p[1]:SetSize(cw, ch)
	p[3]:SetPoint("TOPRIGHT", host, "TOPRIGHT", out[3], out[2]); p[3]:SetSize(cw, ch)
	p[7]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", -out[1], -out[4]); p[7]:SetSize(cw, ch)
	p[9]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", out[3], -out[4]); p[9]:SetSize(cw, ch)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
	p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
	p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
	p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
	return p
end
Theme.KitNineOf = nineOf







local function sliced(f, key, kit, name, host, out, layer, sub, noCentre, scale)
	out = out or { 0, 0, 0, 0 }
	local k = store(f)
	local p = k[key]
	if not p then
		p = {}
		for i = 1, 9 do p[i] = host:CreateTexture(nil, layer or "BORDER", nil, sub or 0) end
		k[key] = p
	end
	local _, _, _, _, _, w, h = region(kit, name)
	local m = ns.GameArtSlice and ns.GameArtSlice[name]
	for i = 1, 9 do p[i]:ClearAllPoints(); p[i]:Hide() end
	if not w then return p end
	if not m then
		draw(p[5], kit, name)
		p[5]:SetPoint("TOPLEFT", host, "TOPLEFT", -out[1], out[2])
		p[5]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", out[3], -out[4])
		return p
	end
	local l, t, r, b = m[1], m[2], m[3], m[4]
	local us = { { 0, l / w }, { l / w, 1 - r / w }, { 1 - r / w, 1 } }
	local vs = { { 0, t / h }, { t / h, 1 - b / h }, { 1 - b / h, 1 } }


	scale = scale or 1
	l, t, r, b = l * scale, t * scale, r * scale, b * scale

	local rows = { t > 0, true, b > 0 }
	local cols = { l > 0, true, r > 0 }
	local x0, y0, x1, y1 = -out[1], out[2], out[3], -out[4]

	local L = { { "LEFT", x0 }, { "LEFT", x0 + l }, { "RIGHT", x1 - r } }
	local Rt = { { "LEFT", x0 + l }, { "RIGHT", x1 - r }, { "RIGHT", x1 } }
	local T = { { "TOP", y0 }, { "TOP", y0 - t }, { "BOTTOM", y1 + b } }
	local B = { { "TOP", y0 - t }, { "BOTTOM", y1 + b }, { "BOTTOM", y1 } }
	for row = 1, 3 do
		for col = 1, 3 do
			local i = (row - 1) * 3 + col
			if rows[row] and cols[col] and not (noCentre and i == 5) then
				local tx = p[i]
				draw(tx, kit, name, us[col][1], us[col][2], vs[row][1], vs[row][2])
				tx:SetPoint("TOPLEFT", host, T[row][1] .. L[col][1], L[col][2], T[row][2])
				tx:SetPoint("BOTTOMRIGHT", host, B[row][1] .. Rt[col][1], Rt[col][2], B[row][2])
			end
		end
	end
	return p
end
Theme.KitSliced = sliced




local function three(f, key, kit, names, host, capW, cut, layer, sub)
	local k = store(f)
	local p = k[key]
	if not p then
		p = {}
		for i = 1, 3 do p[i] = host:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -5) end
		k[key] = p
	end
	local h = host:GetHeight()
	local wl, hl
	if type(names) == "string" or #names == 1 then
		local name = type(names) == "string" and names or names[1]
		cut = cut or 0.15
		wl, hl = draw(p[1], kit, name, 0, cut, 0, 1)
		draw(p[2], kit, name, cut, 1 - cut, 0, 1)
		draw(p[3], kit, name, 1 - cut, 1, 0, 1)
		if wl then wl = wl * cut end
	else
		wl, hl = draw(p[1], kit, names[1])
		draw(p[2], kit, names[2])
		draw(p[3], kit, names[3])
	end
	local cw = capW or ((wl and hl and hl > 0 and h > 0) and wl * h / hl) or 8
	for i = 1, 3 do p[i]:ClearAllPoints() end
	p[1]:SetPoint("TOPLEFT", host, "TOPLEFT"); p[1]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT"); p[1]:SetWidth(cw)
	p[3]:SetPoint("TOPRIGHT", host, "TOPRIGHT"); p[3]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT"); p[3]:SetWidth(cw)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	return p
end
Theme.KitThree = three








local S, E = 0.0625, 0.9375
local EDGE_UV = {

	tl = { 0.5078125, S, 0.5078125, E, 0.6171875, S, 0.6171875, E },
	tr = { 0.6328125, S, 0.6328125, E, 0.7421875, S, 0.7421875, E },
	bl = { 0.7578125, S, 0.7578125, E, 0.8671875, S, 0.8671875, E },
	br = { 0.8828125, S, 0.8828125, E, 0.9921875, S, 0.9921875, E },
	t = { 0.2578125, E, 0.3671875, E, 0.2578125, S, 0.3671875, S },
	b = { 0.3828125, E, 0.4921875, E, 0.3828125, S, 0.4921875, S },
	l = { 0.0078125, S, 0.0078125, E, 0.1171875, S, 0.1171875, E },
	r = { 0.1328125, S, 0.1328125, E, 0.2421875, S, 0.2421875, E },
}
local EDGE_ORDER = { "tl", "tr", "bl", "br", "t", "b", "l", "r" }
local function edge(f, key, path, e, host, out, layer, sub, cr, cg, cb, ca)
	out = out or 0
	local k = store(f)
	local p = k[key]
	if not p then
		p = {}
		for i = 1, 8 do
			local t = host:CreateTexture(nil, layer or "BORDER", nil, sub or 0)
			t:SetTexture(path)
			t:SetTexCoord(unpack(EDGE_UV[EDGE_ORDER[i]]))
			p[i] = t
		end
		k[key] = p
	end
	for i = 1, 8 do
		p[i]:ClearAllPoints()
		Theme.TintArt(p[i], cr, cg, cb, ca)
		p[i]:Show()
	end
	p[1]:SetPoint("TOPLEFT", host, "TOPLEFT", -out, out); p[1]:SetSize(e, e)
	p[2]:SetPoint("TOPRIGHT", host, "TOPRIGHT", out, out); p[2]:SetSize(e, e)
	p[3]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", -out, -out); p[3]:SetSize(e, e)
	p[4]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", out, -out); p[4]:SetSize(e, e)
	p[5]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[2], "BOTTOMLEFT")
	p[6]:SetPoint("TOPLEFT", p[3], "TOPRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMLEFT")
	p[7]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[7]:SetPoint("BOTTOMRIGHT", p[3], "TOPRIGHT")
	p[8]:SetPoint("TOPLEFT", p[2], "BOTTOMLEFT"); p[8]:SetPoint("BOTTOMRIGHT", p[4], "TOPRIGHT")
	return p
end
Theme.KitEdge = edge



local function tiled(f, key, name, host, inset, cr, cg, cb, ca, layer, sub)
	local t = tex(f, key, layer or "BACKGROUND", sub or -6, host)
	file(t, CLASSIC[name][1], true)
	t:ClearAllPoints()
	inset = inset or 0
	t:SetPoint("TOPLEFT", host, "TOPLEFT", inset, -inset)
	t:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -inset, inset)
	Theme.TintArt(t, cr, cg, cb, ca)
	return t
end




local function tipTint(r, g, b)
	return min(1, r / 0.57), min(1, g / 0.57), min(1, b / 0.57)
end





local function tooltip(f, key, host, r, g, b, a, br, bg, bb, pad)
	local tr, tg, tb = tipTint(r, g, b)
	pad = pad or 0


	tiled(f, key .. "Bg", "tile", host, pad + 3, tr, tg, tb, min(1, (a or 1) / 0.91), "BACKGROUND", -6)
	edge(f, key .. "Edge", TOOLTIP_EDGE, 16, host, -pad, "BACKGROUND", -5, br or 1, bg or 1, bb or 1, 1)
end




local function embedded(f)
	if f.psMenu then return false end
	local p = f:GetParent()
	return p ~= nil and p ~= UIParent
end



local RIM = {
	{ "TOPLEFT", 0.03125, 0.109375, 0.28125, 0.4375 }, { "TOPRIGHT", 0.890625, 0.96875, 0.28125, 0.4375 },
	{ "BOTTOMLEFT", 0.03125, 0.109375, 0.4375, 0.28125 }, { "BOTTOMRIGHT", 0.890625, 0.96875, 0.4375, 0.28125 },
	{ "TOP", 0.375, 0.5, 0.28125, 0.4375 }, { "BOTTOM", 0.375, 0.5, 0.4375, 0.28125 },
	{ "LEFT", 0.03125, 0.109375, 0.625, 0.75 }, { "RIGHT", 0.890625, 0.96875, 0.625, 0.75 },
}
local function rim(f, host)
	local k = store(f)
	local p = k.rim
	if not p then
		p = {}
		for i = 1, 8 do
			local t = host:CreateTexture(nil, "BORDER", nil, 1)
			t:SetTexture(CLASSIC.rim[1])
			t:SetTexCoord(RIM[i][2], RIM[i][3], RIM[i][4], RIM[i][5])
			p[i] = t
		end
		for i = 1, 4 do p[i]:SetSize(5, 5); p[i]:SetPoint(RIM[i][1], host, RIM[i][1]) end
		p[5]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[2], "BOTTOMLEFT")
		p[6]:SetPoint("TOPLEFT", p[3], "TOPRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMLEFT")
		p[7]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[7]:SetPoint("BOTTOMRIGHT", p[3], "TOPRIGHT")
		p[8]:SetPoint("TOPLEFT", p[2], "BOTTOMLEFT"); p[8]:SetPoint("BOTTOMRIGHT", p[4], "TOPRIGHT")
		k.rim = p
	end
	for i = 1, 8 do p[i]:Show() end
end









local OPEN_GRID = {
	RIGHT = { hide = { 3, 6, 9 }, grow = { { 2, 3 }, { 5, 6 }, { 8, 9 } }, point = "BOTTOMRIGHT" },
	LEFT = { hide = { 1, 4, 7 }, grow = { { 2, 1 }, { 5, 4 }, { 8, 7 } }, point = "TOPLEFT" },
	TOP = { hide = { 1, 2, 3 }, grow = { { 4, 1 }, { 5, 2 }, { 6, 3 } }, point = "TOPLEFT" },
	BOTTOM = { hide = { 7, 8, 9 }, grow = { { 4, 7 }, { 5, 8 }, { 6, 9 } }, point = "BOTTOMRIGHT" },
}
local OPEN_RIM = { RIGHT = { 2, 4, 8 }, LEFT = { 1, 3, 7 }, TOP = { 1, 2, 5 }, BOTTOM = { 3, 4, 6 } }
local function pointOf(t, name)
	for i = 1, t:GetNumPoints() do
		local p, rel, rp, x, y = t:GetPoint(i)
		if p == name then return rel, rp, x, y end
	end
end
function Theme.KitOpen(f, side)
	local k = rawget(f, "psSkin") and f.psSkin.kit
	if not k then return end
	local p = k.rim
	if p then


		p[5]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[2], "BOTTOMLEFT")
		p[6]:SetPoint("TOPLEFT", p[3], "TOPRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMLEFT")
		p[7]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[7]:SetPoint("BOTTOMRIGHT", p[3], "TOPRIGHT")
		p[8]:SetPoint("TOPLEFT", p[2], "BOTTOMLEFT"); p[8]:SetPoint("BOTTOMRIGHT", p[4], "TOPRIGHT")
		if p[1]:IsShown() or p[5]:IsShown() then
			for i = 1, 8 do p[i]:SetAlpha(1) end
			if side == "RIGHT" then
				p[5]:SetPoint("BOTTOMRIGHT", p[2], "BOTTOMRIGHT"); p[6]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMRIGHT")
			elseif side == "LEFT" then
				p[5]:SetPoint("TOPLEFT", p[1], "TOPLEFT"); p[6]:SetPoint("TOPLEFT", p[3], "TOPLEFT")
			elseif side == "TOP" then
				p[7]:SetPoint("TOPLEFT", p[1], "TOPLEFT"); p[8]:SetPoint("TOPLEFT", p[2], "TOPLEFT")
			elseif side == "BOTTOM" then
				p[7]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[4], "BOTTOMRIGHT")
			end
			for _, i in ipairs(OPEN_RIM[side] or {}) do p[i]:SetAlpha(0) end



			local n = not f.psBare and f.psSkin.kitFill and f.psSkin.kitInset
			if n and n > 0 then
				local t = P.fill(f)
				local l, top, r, bot = n, n, -n, n
				if side == "LEFT" then l = 0 elseif side == "RIGHT" then r = 0
				elseif side == "TOP" then top = 0 elseif side == "BOTTOM" then bot = 0 end
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", f, "TOPLEFT", l, -top)
				t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", r, bot)
			end
		end
	end
	local g = OPEN_GRID[side]
	for _, key in ipairs({ "meterArt", "slim" }) do
		local q = k[key]
		if q and g then
			for _, pair in ipairs(g.grow) do
				local into, from = q[pair[1]], q[pair[2]]
				if into:GetNumPoints() > 0 and from:GetNumPoints() > 0 then
					local rel, rp, x, y = pointOf(from, g.point)
					if rel then into:SetPoint(g.point, rel, rp, x, y) end
				end
			end
			for _, i in ipairs(g.hide) do q[i]:Hide() end
		end
	end
end





function Theme.KitSeam(f)
	local s = rawget(f, "psSkin")
	local p = s and s.kit and s.kit.rim
	if not (p and p[1]:IsShown() and s.kitFill) then return 0 end
	return s.kitInset or 0
end



local function closeArt(b, kit, size)
	local k = store(b)
	local n, d, l = k.closeN, k.closeD, k.closeL
	if not n then
		n = b:CreateTexture(nil, "ARTWORK", nil, 1)
		d = b:CreateTexture(nil, "ARTWORK", nil, 2)
		l = b:CreateTexture(nil, "HIGHLIGHT")
		k.closeN, k.closeD, k.closeL = n, d, l
		b:HookScript("OnMouseDown", function() if Theme.Kit() then k.closeN:SetAlpha(0); k.closeD:SetAlpha(1) end end)
		b:HookScript("OnMouseUp", function() k.closeN:SetAlpha(1); k.closeD:SetAlpha(0) end)
	end
	for _, t in ipairs({ n, d, l }) do
		t:ClearAllPoints()
		t:SetPoint("CENTER", b, "CENTER", 0, 0)
		t:SetSize(size, size)
	end
	draw(n, kit, kit.close)
	draw(d, kit, kit.closeDown)
	d:SetAlpha(0)
	n:SetAlpha(1)
	draw(l, kit, kit.closeLit)
	l:SetBlendMode("ADD")
end



local TAB_CLOSE = 14





local function opacity(f)
	return min(1, (f.psBgAlpha or Theme.GroundAlpha()) / 0.94)
end


local function body(f, r, g, b, a, inset)
	local t = P.fill(f)
	f.psSkin.kitFill = true
	t:ClearAllPoints()
	inset = inset or 0
	f.psSkin.kitInset = inset
	t:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
	t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
	t:SetTexture(Theme.Media("white"))
	t:SetTexCoord(0, 1, 0, 1)
	if t.SetHorizTile then t:SetHorizTile(false); t:SetVertTile(false) end
	t:SetVertexColor(r, g, b, a)
	return t
end


local function title(f, host, point, rel, x, y)
	local k = store(f)
	local fs = k.title
	if not fs then
		fs = host:CreateFontString(nil, "OVERLAY")
		Theme.Font(fs, "label")
		fs:SetWordWrap(false)
		k.title = fs
	end
	fs:SetParent(host)
	fs:SetDrawLayer("OVERLAY", 7)
	fs:ClearAllPoints()
	fs:SetPoint(point, rel, point, x, y)
	fs:SetText(f.psTitle or "Nolvus")
	fs:SetTextColor(Theme.Color("title"))
	fs:Show()
	return fs
end


local function dragBar(f, host)
	local bar = child(f, "drag", 7, "Button")
	bar:SetParent(host)
	bar:SetFrameLevel(host:GetFrameLevel() + 1)
	if not bar.psWired then
		ns.DragWindow(bar, f)
		bar.psWired = true
	end
	return bar
end


local function closeWindow(f)
	local c = rawget(f, "Close")
	if c and c.Click then c:Click() else f:Hide() end
end

local function closeButton(f, host, kit, size, point, x, y)
	local b = child(f, "closeButton", 9, "Button")
	b:SetParent(host)
	b:SetFrameLevel(host:GetFrameLevel() + 4)
	b:SetSize(size, size)
	b:ClearAllPoints()
	b:SetPoint(point, host, point, x, y)
	if not b.psWired then
		b:SetScript("OnClick", function() closeWindow(f) end)
		b.psWired = true
	end
	closeArt(b, kit, size)
	b:SetShown(rawget(f, "Close") ~= nil or f.psClosable == true)
	return b
end


local GUIDE = {
	forever = function(f, kit)
		body(f, 0, 0, 0, 0.96 * opacity(f))








		local o = child(f, "edge", 0)
		o:EnableMouse(false)
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		o:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		sliced(f, "slim", kit, kit.slim, o, { 3, 3, 3, 3 }, "BORDER", 0, true)
	end,









	blizzard = function(f, kit)
		local a = opacity(f)
		hideKey(f, "band")
		local o = child(f, "edge", 0)
		o:EnableMouse(false)
		o:ClearAllPoints()
		o:SetAllPoints(f)
		if f.psGuide then
			P.fill(f):Hide()
			hideKey(f, "toastArt")
			local p = sliced(f, "meterArt", kit, kit.meter, f, nil, "BACKGROUND", -8, false, 0.75)
			for i = 1, 9 do p[i]:SetAlpha(0.96 * a) end
		else
			body(f, 0, 0, 0, 0.96 * a)
			hideKey(f, "meterArt")
			nine(f, "toastArt", kit, kit.toast, o, { 4, 4, 4, 4 }, "BORDER", 0)
		end
	end,




	classic = function(f)
		local a = opacity(f)
		local r, g, b = Theme.Color("bg")
		local tr, tg, tb = tipTint(r, g, b)
		local t = body(f, tr, tg, tb, a, 3)
		file(t, CLASSIC.tile[1], true)
		Theme.TintArt(t, tr, tg, tb, a)
		local o = child(f, "edge", 6)
		o:EnableMouse(false)
		o:SetAllPoints(f)
		if f.psLight then
			hideKey(f, "rim")
			edge(f, "tipEdge", TOOLTIP_EDGE, 16, o, 0, "BORDER", 1)
		else
			hideKey(f, "tipEdge")
			rim(f, o)
		end
	end,
}






local function bigMetal(f, kit)
	local a = opacity(f)
	local t = body(f, 1, 1, 1, a)
	file(t, ROCK, true)
	Theme.TintArt(t, 1, 1, 1, a)
	local streaks = tex(f, "streaks", "BACKGROUND", -5)
	local w, h = draw(streaks, kit, kit.streaks)
	streaks:ClearAllPoints()
	streaks:SetPoint("TOPLEFT", f, "TOPLEFT", -1, 0)
	streaks:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	streaks:SetHeight(h or 43)

	local frame = child(f, "frame", 0)
	frame:EnableMouse(false)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", f, "TOPLEFT", -7, 21)
	frame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -2)
	local o = child(f, "metal", 500)
	o:EnableMouse(false)
	o:SetAllPoints(frame)
	nine(f, "metalArt", kit, kit.metal, o, kit.metalOut, "OVERLAY", 0, kit.metalSize)


	local fs = title(f, o, "TOP", o, 0, -5)
	fs:SetPoint("LEFT", o, "LEFT", 60, 0)
	fs:SetPoint("RIGHT", o, "RIGHT", -60, 0)
	local bar = dragBar(f, o)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", o, "TOPRIGHT", -30, 0)
	bar:SetHeight(21)
	closeButton(f, o, kit, kit.closeSize, "TOPRIGHT", kit.closeAt[1], kit.closeAt[2])
end






local function bigFlat(f, kit)
	local a = opacity(f)
	body(f, 0, 0, 0, a)
	hideKey(f, "streaks")
	local frame = child(f, "frame", 0)
	frame:EnableMouse(false)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", f, "TOPLEFT", -7, 21)
	frame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 2, -2)
	local o = child(f, "metal", 500)
	o:EnableMouse(false)
	o:SetAllPoints(frame)
	nine(f, "metalArt", kit, kit.metal, o, kit.metalOut, "OVERLAY", 0, kit.metalSize)
	local fs = title(f, o, "TOP", o, 0, -5)
	fs:SetPoint("LEFT", o, "LEFT", 60, 0)
	fs:SetPoint("RIGHT", o, "RIGHT", -60, 0)
	local bar = dragBar(f, o)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", o, "TOPRIGHT", -30, 0)
	bar:SetHeight(21)
	closeButton(f, o, kit, kit.closeSize, "TOPRIGHT", kit.closeAt[1], kit.closeAt[2])
end

local BIG = {
	forever = bigFlat,
	blizzard = bigMetal,





	classic = function(f, kit)
		local a = opacity(f)
		local r, g, b = Theme.Color("bg")
		body(f, r, g, b, a)
		tiled(f, "dialogTile", "dialogTile", f, 0, 1, 1, 1, a, "BACKGROUND", -6)
		local d = child(f, "dialog", 0)
		d:EnableMouse(false)
		d:ClearAllPoints()
		d:SetPoint("TOPLEFT", f, "TOPLEFT", -11, 11)
		d:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 11, -11)
		edge(f, "dialogArt", DIALOG_EDGE, 32, d, 0, "BORDER", 0)
		local o = child(f, "crown", 500)
		o:EnableMouse(false)
		o:SetAllPoints(d)
		local plate = tex(f, "plate", "ARTWORK", 0, o)
		file(plate, CLASSIC.header[1])
		plate:ClearAllPoints()
		plate:SetPoint("TOP", o, "TOP", 0, 12)
		plate:SetSize(256, 64)
		title(f, o, "TOP", plate, 0, -14)
		local bar = dragBar(f, o)
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", plate, "TOPLEFT", 56, -6)
		bar:SetPoint("BOTTOMRIGHT", plate, "BOTTOMRIGHT", -56, 26)
		closeButton(f, o, kit, 32, "TOPRIGHT", -4, -4)
	end,
}







local function panel(f, kit)
	if f.psBare then return P.bare(f) end
	local menu = f.psMenu
	if kit.source == "file" then
		if embedded(f) and not menu then

			P.fill(f):Hide()
			tooltip(f, "tip", f, 0.1, 0.1, 0.1, 0.6, 0.4, 0.4, 0.4)
		else
			local r, g, b, a = Theme.Color(menu and "menuBg" or "panel")

			if menu then body(f, r, g, b, a, 4):Show() else P.fill(f):Hide() end
			tooltip(f, "tip", f, r, g, b, a or 0.92)
		end
		return
	end
	if menu then body(f, Theme.Color("menuBg")):Show() else P.fill(f):Hide() end


	local p = sliced(f, "menuBg", kit, kit.menu, f, { 10, 8, 10, 15 }, "BACKGROUND", -7)
	for i = 1, 9 do p[i]:SetAlpha(0.925) end
end





local RED_CAP = 48
local function kitButton(f, kit)
	local set = kit.redButton
	local k = store(f)
	local p = k.red
	if not p then
		p = {}
		for i = 1, 3 do p[i] = f:CreateTexture(nil, "BACKGROUND", nil, -6) end
		p.lit = f:CreateTexture(nil, "HIGHLIGHT")
		p.lit:SetBlendMode("ADD")
		p.lit:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 4)
		p.lit:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 6, -4)
		k.red = p
		f:HookScript("OnMouseDown", function(b) if b:IsEnabled() and Theme.Kit() == kit then k.redDown = true; kitButton(b, kit) end end)
		f:HookScript("OnMouseUp", function(b) if k.redDown then k.redDown = nil; if Theme.Kit() == kit then kitButton(b, kit) end end end)
		f:HookScript("OnEnable", function(b) if Theme.Kit() == kit then kitButton(b, kit) end end)
		f:HookScript("OnDisable", function(b) if Theme.Kit() == kit then kitButton(b, kit) end end)
	end
	local names = set
	if f.IsEnabled and not f:IsEnabled() then names = set.disabled elseif k.redDown then names = set.pressed end
	local _, _, _, _, _, wl, hl = region(kit, names[1])
	local _, _, _, _, _, wr = region(kit, names[3])
	local h = f:GetHeight()
	if not (h and h > 0) then h = Theme.Metric("buttonH", 22) end

	local cap = (wl and hl and hl > 0) and RED_CAP * h / hl or 8
	draw(p[1], kit, names[1], 0, wl and RED_CAP / wl or 1, 0, 1)
	draw(p[2], kit, names[2])
	draw(p[3], kit, names[3], wr and 1 - RED_CAP / wr or 0, 1, 0, 1)
	draw(p.lit, kit, set.lit)
	for i = 1, 3 do p[i]:ClearAllPoints() end
	p[1]:SetPoint("TOPLEFT", f, "TOPLEFT"); p[1]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT"); p[1]:SetWidth(cap)
	p[3]:SetPoint("TOPRIGHT", f, "TOPRIGHT"); p[3]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT"); p[3]:SetWidth(cap)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	return p
end

local function textButton(f, kit)
	if kit.redButton then return kitButton(f, kit) end
	return P.redButton(f)
end

local function card(f, kit, selected)
	if kit.card then
		sliced(f, "card", kit, selected and kit.cardSelected or kit.card, f, nil, "BACKGROUND", -6)
		local lp = sliced(f, "cardLit", kit, kit.cardHover, f, nil, "HIGHLIGHT", 0)
		for i = 1, 9 do if lp[i] then lp[i]:SetBlendMode("ADD") end end
		return
	end
	if kit.source == "file" then

		P.fill(f):Hide()
		tooltip(f, "tip", f, 0.1, 0.1, 0.1, 0.6, 0.4, 0.4, 0.4)
		P.hoverWash(f)
		return
	end
	body(f, 0, 0, 0, 0.45)
	Theme.Border(f, 1, 1, 1, 0.12)
	P.hoverWash(f)
end





local function inset(f, kit, pad)
	if kit.source == "file" then
		P.fill(f):Hide()
		tooltip(f, "tip", f, 0.1, 0.1, 0.1, 0.5, 0.4, 0.4, 0.4, pad)
		return
	end
	local t = body(f, 1, 1, 1, 1)
	file(t, MARBLE, true)
	local o = child(f, "insetFrame", 1)
	o:EnableMouse(false)
	o:SetAllPoints(f)
	nine(f, "insetArt", kit, kit.inset, o, { 0, 0, 0, 1 }, "BORDER", -5)
end




local function field(f, kit)
	if kit.source == "file" then
		local host = child(f, "ddHost", -1)
		host:EnableMouse(false)
		host:ClearAllPoints()
		host:SetPoint("TOPLEFT", f, "TOPLEFT", -16, 19)
		host:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 16, -21)
		three(f, "ddArt", kit, { "ddLeft", "ddMiddle", "ddRight" }, host, 25, nil, "ARTWORK", 0)
		P.hoverWash(f):SetVertexColor(1, 1, 1, 0)
		return
	end
	sliced(f, "dd", kit, kit.dropdown, f, { 7, 7, 7, 7 }, "BACKGROUND", -6)
	local dp = sliced(f, "ddLit", kit, kit.dropdownLit, f, { 7, 7, 7, 7 }, "HIGHLIGHT", 0)
	for i = 1, 9 do if dp[i] then dp[i]:SetBlendMode("ADD") end end
	local arrow = tex(f, "ddArrow", "HIGHLIGHT", 1)
	draw(arrow, kit, kit.dropdownArrow)
	arrow:ClearAllPoints()
	arrow:SetPoint("BOTTOM", f, "BOTTOM", 0, -5)
	arrow:SetSize(12, 5)
	P.hoverWash(f):SetVertexColor(1, 1, 1, 0)
end

local function checkbox(f, kit)
	P.house.checkbox(f)
	local d = f.psSkin
	d.box:Hide()
	local box = tex(f, "check", "ARTWORK", 0)



	local function size()
		local side = max(f:GetWidth(), f:GetHeight())
		if side <= 0 then side = 18 end
		local w, h = side * 26 / 18, side * 25 / 18
		box:SetSize(w, h)
		if d.check then d.check:SetSize(w, h) end
	end
	draw(box, kit, kit.check)
	box:ClearAllPoints()
	box:SetPoint("CENTER", f, "CENTER", 0, 0)
	if d.check then
		draw(d.check, kit, kit.checkOn)
		Theme.TintArt(d.check)
	end
	size()
	local k = store(f)
	if not k.checkSized then
		k.checkSized = true
		f:HookScript("OnSizeChanged", function() if k.check and k.check:IsShown() then size() end end)
	end


	if kit.checkLit then
		local lit = tex(f, "checkLit", "HIGHLIGHT", 0)
		draw(lit, kit, kit.checkLit)
		lit:SetBlendMode("ADD")
		lit:ClearAllPoints()
		lit:SetAllPoints(box)
	else
		hideKey(f, "checkLit")
	end
	P.hoverWash(f):SetVertexColor(1, 1, 1, 0)
end

local function tab(f)
	Theme.KitTab(f, f.psSelected and true or false, rawget(f, "Label"))
	local d = f.psSkin
	if d.bar then d.bar:Hide() end
	P.hoverWash(f):SetVertexColor(1, 1, 1, 0)
end




local function scrollbar(bar, kit)
	local s = kit.scroll
	local thumb = bar.thumb or bar.psThumb
	bar:SetWidth(s.width)
	bar.psInset = s.inset


	local aw, ah = s.width == 8 and 17 or 16, s.width == 8 and 11 or 16
	bar.psReach = max(0, (aw - s.width) / 2)
	local sf = bar.psScroll
	local function arrow(key, name, point, dir)
		local b = child(bar, key, 1, "Button")
		b:SetSize(aw, ah)
		b:ClearAllPoints()
		b:SetPoint(point, bar, point, 0, 0)
		local t = tex(b, key .. "Art", "ARTWORK", 0)
		draw(t, kit, name)
		t:SetAllPoints(b)
		if not b.psWired then
			b:SetScript("OnClick", function()
				if sf then
					sf:SetVerticalScroll(max(0, sf:GetVerticalScroll() + dir * 40))
					local fn = sf:GetScript("OnMouseWheel")
					if fn then fn(sf, 0) end
				end
			end)
			b.psWired = true
		end
	end
	arrow("up", s.up, "TOP", -1)
	arrow("down", s.down, "BOTTOM", 1)
	if not thumb then return end
	thumb:SetWidth(s.width)
	if s.track then
		local host = child(bar, "trackHost", -1)
		host:EnableMouse(false)
		host:ClearAllPoints()
		host:SetPoint("TOP", bar, "TOP", 0, -s.inset)
		host:SetPoint("BOTTOM", bar, "BOTTOM", 0, s.inset)
		host:SetWidth(s.width)
		local p = store(bar).track
		if not p then
			p = { host:CreateTexture(nil, "ARTWORK"), host:CreateTexture(nil, "ARTWORK"), host:CreateTexture(nil, "ARTWORK") }
			store(bar).track = p
		end
		for i = 1, 3 do draw(p[i], kit, s.track[i]); p[i]:ClearAllPoints() end
		p[1]:SetPoint("TOP", host, "TOP"); p[1]:SetSize(8, 8)
		p[3]:SetPoint("BOTTOM", host, "BOTTOM"); p[3]:SetSize(8, 8)
		p[2]:SetPoint("TOP", p[1], "BOTTOM"); p[2]:SetPoint("BOTTOM", p[3], "TOP"); p[2]:SetWidth(8)
		draw(thumb, kit, s.thumb[2])
		local top = tex(bar, "thumbTop", "OVERLAY", 1)
		local bottom = tex(bar, "thumbBottom", "OVERLAY", 1)
		draw(top, kit, s.thumb[1])
		draw(bottom, kit, s.thumb[3])
		top:ClearAllPoints(); top:SetPoint("BOTTOM", thumb, "TOP"); top:SetSize(8, 8)
		bottom:ClearAllPoints(); bottom:SetPoint("TOP", thumb, "BOTTOM"); bottom:SetSize(8, 8)
	else
		draw(thumb, kit, s.knob)
	end
end






local BIG_KEYS = { "dialog", "dialogArt", "dialogTile", "frame", "metal", "crown", "streaks" }

local function paints(name)
	local kit = KITS[name]
	return {
		window = function(f)
			if f.psBare then
				P.bare(f)
				for _, key in ipairs({ "edge", "band", "dialog", "dialogArt", "dialogTile", "frame", "metal", "crown", "streaks", "meterArt" }) do hideKey(f, key) end
				return
			end
			P.hideBorder(f)
			if f.psShadow then f.psShadow:Hide() end
			if f.psGuide or f.psLight then
				for _, key in ipairs(BIG_KEYS) do hideKey(f, key) end
				GUIDE[name](f, kit)
			else
				BIG[name](f, kit)
			end
		end,
		panel = function(f) panel(f, kit) end,
		sidebar = function(f) inset(f, kit, kit.source == "file" and 6 or nil) end,
		inset = function(f) inset(f, kit) end,
		button = function(f)
			if f.psTextButton then return textButton(f, kit) end
			card(f, kit)
		end,
		tile = function(f) card(f, kit) end,
		dropdown = function(f) field(f, kit) end,
		editbox = function(f)
			P.fill(f):Hide()
			if kit.source == "file" then


				local host = child(f, "inputHost", -1)
				host:EnableMouse(false)
				host:ClearAllPoints()
				host:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 0)
				host:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, 0)
				three(f, "field", kit, { "inputLeft", "inputMiddle", "inputRight" }, host, nil, nil, "BACKGROUND", -6)
			else
				three(f, "field", kit, { "common-search-border-left", "common-search-border-middle", "common-search-border-right" }, f, 8, nil, "BACKGROUND", -6)
			end
		end,
		checkbox = function(f) checkbox(f, kit) end,
		tab = function(f) tab(f) end,
		scrollbar = function(f) scrollbar(f, kit) end,
	}
end



for name in pairs(KITS) do Theme.SKIN_PAINT[name] = paints(name) end









local function veil(icon, hidden)
	icon.psVeiled = hidden or nil
	icon:SetAlpha(hidden and 0 or 1)
	if not hidden and ns.Widgets then ns.Widgets.Recolor(icon) end
end




function Theme.KitIconButton(b)
	local kit = Theme.Kit()
	local framed = rawget(b, "psFramed")

	local isClose = rawget(b, "psIconName") == "close" and not rawget(b, "psBarIcon")
	for _, key in ipairs({ "plate", "plateLit", "closeN", "closeD", "closeL" }) do hideKey(b, key) end
	if not kit or not (framed or isClose) then
		if b.Icon then veil(b.Icon, false) end
		return false
	end
	if isClose and kit.bareIcons then

		veil(b.Icon, false)
		return true
	end
	if isClose then



		local want = rawget(b, "psTabClose") and TAB_CLOSE or b:GetWidth() + 2
		closeArt(b, kit, min(32, want / (kit.closeInk or 1)))
		veil(b.Icon, true)
		return true
	end
	if kit.source == "file" then
		if framed == "red" then
			local t = tex(b, "plate", "ARTWORK", 1)
			draw(t, kit, b.psIconName == "chevron-left" and kit.prev or kit.next)
			t:ClearAllPoints()
			t:SetPoint("CENTER", b, "CENTER", 0, 0)
			t:SetSize(b:GetWidth() + 4, b:GetHeight() + 4)
			veil(b.Icon, true)
		else
			veil(b.Icon, false)
		end
		return true
	end
	if kit.bareIcons then
		veil(b.Icon, false)
		return true
	end
	local t = tex(b, "plate", "BACKGROUND", -6)
	draw(t, kit, kit.plate)
	t:SetAllPoints(b)
	local hl = tex(b, "plateLit", "HIGHLIGHT")
	draw(hl, kit, kit.plateHover)
	hl:SetAllPoints(b)
	hl:SetBlendMode("ADD")
	veil(b.Icon, false)
	return true
end



function Theme.KitCheck(owner, host, anchor, on)
	local kit = Theme.Kit()
	local k = store(owner)
	local box = k.toggle
	if not box then
		box = host:CreateTexture(nil, "ARTWORK")
		box.Check = host:CreateTexture(nil, "OVERLAY")
		k.toggle, k.toggleCheck = box, box.Check
	end
	box:Show()
	draw(box, kit, kit.check)
	box:SetSize(26, 25)
	box:ClearAllPoints()
	box:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	draw(box.Check, kit, kit.checkOn)
	box.Check:SetAllPoints(box)
	box.Check:SetShown(on and true or false)
	return box
end


local STEP_GAP, BACK_W, FORWARD_W = 4, 11, 9





function Theme.KitSlider(owner, s, thumb)
	local kit = Theme.Kit()
	for _, key in ipairs({ "trackHost", "trackTile", "trackEdge", "trackArt", "back", "forward" }) do hideKey(owner, key) end
	if not kit then return false end
	local host = child(owner, "trackHost", 0)
	host:SetParent(s)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("LEFT", s, "LEFT", 0, 0)
	host:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	host:SetHeight(17)
	host:SetFrameLevel(s:GetFrameLevel())
	if kit.source == "file" then



		local t = tiled(owner, "trackTile", "slTile", host, 0, 1, 1, 1, 1, "BACKGROUND", -1)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", host, "TOPLEFT", 3, -6)
		t:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -3, 6)
		edge(owner, "trackEdge", SLIDER_EDGE, 8, host, 0, "BORDER", 0)
		draw(thumb, kit, kit.slThumb)
		thumb:SetSize(32, 32)
		return true
	end
	three(owner, "trackArt", kit, kit.slider, host, 11, nil, "BACKGROUND", 0)
	draw(thumb, kit, kit.slThumb)
	thumb:SetSize(20, 19)
	local function stepper(key, name, w, h, point, rel, x, dir)
		local b = child(owner, key, 2, "Button")
		b:SetParent(s:GetParent())
		b:SetFrameLevel(s:GetFrameLevel() + 2)
		b:SetSize(w, h)
		b:ClearAllPoints()
		b:SetPoint(point, s, rel, x, 0)
		local t = tex(b, key .. "Art", "ARTWORK", 0)
		draw(t, kit, name)
		t:SetAllPoints(b)
		if not b.psWired then
			b:SetScript("OnClick", function()
				local lo, hi = s:GetMinMaxValues()
				local step = s:GetValueStep() or 1
				local v = min(hi, max(lo, s:GetValue() + dir * (step > 0 and step or 1)))

				local fn = s:GetScript("OnValueChanged")
				s:SetValue(v)
				if fn then fn(s, v, true) end
			end)
			b.psWired = true
		end
	end
	stepper("back", kit.slBack, BACK_W, 19, "RIGHT", "LEFT", -STEP_GAP, -1)
	stepper("forward", kit.slForward, FORWARD_W, 18, "LEFT", "RIGHT", STEP_GAP, 1)
	return true, STEP_GAP + BACK_W, STEP_GAP + FORWARD_W
end



function Theme.KitDropArrow(arrow)
	local kit = Theme.Kit()
	if not kit then return false end
	if kit.source == "file" then
		draw(arrow, kit, kit.ddArrow)
		arrow:SetSize(26, 26)
		arrow:SetAlpha(1)
	else
		arrow:SetAlpha(0)
	end
	return true
end



















function Theme.KitTab(b, active, label, flush, close)
	local kit = Theme.Kit()
	if not kit then
		hideKey(b, "tab")
		return false
	end
	local isFile = kit.source == "file"
	local clear = flush and kit.tabClear
	local lit = flush and active and (kit.source == "atlas" or kit.flushBare) and not clear and (kit.rowFlat or kit.navLit)
	local gap = clear and kit.tabGap or 0
	local host = child(b, "tab", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", gap, 0)
	host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -gap, 0)
	host:SetAlpha(1)


	local mid = 0
	if lit then
		host:SetPoint("TOP", b, "TOP", 0, 0)
		hideKey(b, "tabArt")
		local t = tex(b, "tabLit", "BACKGROUND", 0, host)
		litPiece(t, kit, lit)
		t:SetAllPoints(host)
	elseif flush and kit.chatTab then





		hideKey(b, "tabLit")
		local h = min(active and 24 or 21, b:GetHeight() - (active and 0 or 3))
		host:SetHeight(h)
		host:SetAlpha(active and 1 or 0.55)
		mid = (h - b:GetHeight()) / 2
		three(b, "tabArt", kit, kit.chatTab, host, 10, 10 / 58, "BACKGROUND", 0)
	elseif flush and kit.flushBare then
		hideKey(b, "tabLit")
		hideKey(b, "tabArt")
	else
		hideKey(b, "tabLit")
		local h = active and (isFile and 28 or 26) or (isFile and 24 or 23)
		if clear then

			h = min(h, max(12, b:GetHeight() - clear - (active and 0 or 3)))
		end
		host:SetHeight(h)
		mid = (h - b:GetHeight()) / 2
		three(b, "tabArt", kit, active and kit.tabActive or kit.tab, host, isFile and 14 or 7, isFile and 16 / 112 or nil, "BACKGROUND", 0)
	end
	if label then
		b.psKitLabel = true
		label:ClearAllPoints()
		label:SetPoint("BOTTOM", b, "BOTTOM", 0, active and 6 or 4)
	end
	if close and not (flush and kit.flushBare and not lit) then
		close:ClearAllPoints()
		close:SetPoint("RIGHT", host, "RIGHT", -3, 0)
	end
	return true, mid
end




function Theme.KitRowLit(r, shown, key, inset)
	key = key or "rowLit"
	local kit = Theme.Kit()
	hideKey(r, key .. "Edge")
	hideKey(r, key .. "Hover")
	if not kit then
		hideKey(r, key)
		return false
	end


	local hover = key == "navLit" and (kit.navHover or kit.rowHover)
	if hover then
		local hv = tex(r, key .. "Hover", "HIGHLIGHT", 0)
		draw(hv, kit, hover)
		hv:SetBlendMode("ADD")
		hv:ClearAllPoints()
		if kit.navHover then
			hv:SetPoint("LEFT", r, "LEFT", inset or 4, 0)
			hv:SetPoint("RIGHT", r, "RIGHT", -(inset or 4), 0)
			hv:SetHeight(24)
		else
			hv:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
			hv:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
		end
	end
	if not shown then
		hideKey(r, key)
		return false
	end
	local t = tex(r, key, "BACKGROUND", -4)
	t:ClearAllPoints()
	if key == "navLit" and kit.navHover then
		t:SetPoint("LEFT", r, "LEFT", inset or 4, 0)
		t:SetPoint("RIGHT", r, "RIGHT", -(inset or 4), 0)
		t:SetHeight(24)
		draw(t, kit, kit.navLit)
		return true
	end
	t:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
	t:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
	litPiece(t, kit, (key == "navLit" and kit.navLit) or kit.rowFlat or kit.rowLit)



	if kit.source == "file" then
		t:SetBlendMode("ADD")
		if key ~= "navLit" then Theme.TintArt(t, 1, 1, 1, 0.5) end
	end
	return true
end



function Theme.KitHeader(f, shown)
	local kit = Theme.Kit()
	if not (kit and kit.header and shown) then
		hideKey(f, "header")
		return false
	end



	local parts = three(f, "header", kit, kit.header, f, 12, 25 / 300, "BACKGROUND", -3)
	local _, l, r, tp, b = region(kit, kit.header)
	if l then
		local du, dv = r - l, b - tp
		local us = { { 0, 25 / 300 }, { 25 / 300, 1 - 25 / 300 }, { 1 - 25 / 300, 1 } }
		for i = 1, 3 do parts[i]:SetTexCoord(l + du * us[i][1], l + du * us[i][2], tp + dv * 4 / 40, tp + dv * 39 / 40) end
	end
	return true
end











function Theme.KitStrip(f, shown)
	local kit = Theme.Kit()
	if not (kit and (kit.headerFill or kit.strip) and shown) then
		hideKey(f, "stripHost")
		hideKey(f, "stripLine")
		return false
	end
	if kit.strip then
		hideKey(f, "stripHost")
		local t = tex(f, "stripLine", "BACKGROUND", -6)
		draw(t, kit, kit.strip)
		local flip = ns.Get and ns.Get("ui.growUp") and ns.Get("ui.barsBottom")
		local edge = flip and "TOP" or "BOTTOM"
		t:ClearAllPoints()
		t:SetPoint(edge .. "LEFT", f, edge .. "LEFT", 4, 0)
		t:SetPoint(edge .. "RIGHT", f, edge .. "RIGHT", -4, 0)
		t:SetHeight(1)
		return true
	end
	hideKey(f, "stripLine")



	local window = f:GetParent() or f
	local host = child(f, "stripHost", -1)
	host:SetParent(window)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	host:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	host:SetPoint("BOTTOM", f, "BOTTOM", 0, -Theme.Metric("guideNav", 32))
	local t = tex(f, "stripFill", "BACKGROUND", -6, host)
	file(t, Theme.Media("white"))
	local c = kit.headerFill
	Theme.TintArt(t, c[1], c[2], c[3], opacity(window))
	t:SetAllPoints(host)
	return true
end












local function paintFill(b)
	local k = store(b)
	local kit, t = k.fillKit, k.statusFill
	if not (kit and t) then return end
	local lo, hi = b:GetMinMaxValues()
	local share = hi > lo and (b:GetValue() - lo) / (hi - lo) or 0
	share = max(0, min(1, share))
	local w = b:GetWidth() * share
	if w < 0.5 then
		t:Hide()
		return
	end
	draw(t, kit, kit.status.fill, 0, share, 0, 1)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	t:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	t:SetWidth(w)
end
Theme.KitPaintFill = paintFill
function Theme.KitStatus(b)
	local kit = Theme.Kit()
	for _, key in ipairs({ "statusFrame", "statusArt", "statusNine", "statusFill" }) do hideKey(b, key) end


	b.Bg:ClearAllPoints()
	b.Bg:SetAllPoints(b)
	b.Bg:Show()
	local own = b:GetStatusBarTexture()
	if own then own:SetAlpha(1) end


	local pct = rawget(b, "Pct")
	if pct then pct:SetTextColor(1, 1, 1, kit and kit.source == "retail" and 0.9 or 1) end
	local k = store(b)
	k.fillKit = nil
	if not kit then return false end
	local fill = own
	if kit.source == "atlas" then

		if own then own:SetAlpha(0) end
		draw(b.Bg, kit, kit.status.bg)
		local t = tex(b, "statusFill", "ARTWORK", 0)
		k.fillKit = kit
		if not k.fillHooked then
			k.fillHooked = true
			b:HookScript("OnValueChanged", paintFill)
			b:HookScript("OnSizeChanged", paintFill)
		end
		paintFill(b)
		local o = child(b, "statusFrame", 2)
		o:EnableMouse(false)
		o:ClearAllPoints()
		o:SetPoint("TOPLEFT", b, "TOPLEFT", -7, 6)
		o:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 7, -7)
		sliced(b, "statusArt", kit, kit.status.frame, o, nil, "ARTWORK", 0, true, 0.5)
	elseif kit.source == "retail" then




		b:SetStatusBarTexture(CLASSIC.statusFill[1])
		fill = b:GetStatusBarTexture()
		fill:SetTexCoord(0, 1, 0, 1)
		Theme.TintArt(fill, 1, 0.82, 0, 1)
		file(b.Bg, Theme.Media("white"))
		Theme.TintArt(b.Bg, 1, 1, 1, 0.1)
	else



		b:SetStatusBarTexture(CLASSIC.statusFill[1])
		fill = b:GetStatusBarTexture()
		fill:SetTexCoord(0, 1, 0, 1)
		local c = kit.status.color
		Theme.TintArt(fill, c[1], c[2], c[3], 1)
		file(b.Bg, Theme.Media("white"))
		Theme.TintArt(b.Bg, 0, 0, 0, 0.5)
		local o = child(b, "statusFrame", 2)
		o:EnableMouse(false)
		o:SetAllPoints(b)
		local parts = nineOf(b, "statusNine", kit, "castbar", 32 / 224, 12 / 32, 19, 7, o, { 10, 7, 10, 7 }, "ARTWORK", 0, true)
		parts[5]:Hide()
	end
	if b.psBorder then for i = 1, 4 do b.psBorder[i]:Hide() end end
	return true
end
