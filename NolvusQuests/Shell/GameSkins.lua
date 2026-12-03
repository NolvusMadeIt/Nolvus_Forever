-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local _, NG = ...
local ns = NG.Legacy
local Theme = ns.Theme
local P = Theme.Paint

local pairs, ipairs, type, max, min, floor = pairs, ipairs, type, math.max, math.min, math.floor

local CLASSIC = {
	tile = { "Interface\\Tooltips\\UI-Tooltip-Background", 64, 64, 0, 1, 0, 1 },
	rim = { "Interface\\ChatFrame\\ChatFrameTab", 64, 32, 0, 1, 0, 1 },
	header = { "Interface\\DialogFrame\\UI-DialogBox-Header", 256, 64, 0, 1, 0, 1 },
	tab = { "Interface\\OptionsFrame\\UI-OptionsFrame-InActiveTab", 111, 25, 9 / 128, 120 / 128, 7 / 32, 1 },
	tabActive = { "Interface\\OptionsFrame\\UI-OptionsFrame-ActiveTab", 114, 31, 7 / 128, 121 / 128, 0, 31 / 32 },
	check = { "Interface\\Buttons\\UI-CheckBox-Up", 32, 32, 0, 1, 0, 1 },
	checkOn = { "Interface\\Buttons\\UI-CheckBox-Check", 32, 32, 0, 1, 0, 1 },
	slThumb = { "Interface\\Buttons\\UI-SliderBar-Button-Horizontal", 32, 32, 0, 1, 0, 1 },
	ddArrow = { "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up", 32, 32, 0, 1, 0, 1 },
	ddLeft = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 25, 64, 0, 0.1953125, 0, 1 },
	ddMiddle = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 115, 64, 0.1953125, 0.8046875, 0, 1 },
	ddRight = { "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame", 25, 64, 0.8046875, 1, 0, 1 },
	close = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Up", 32, 32, 0, 1, 0, 1 },
	closeDown = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Down", 32, 32, 0, 1, 0, 1 },
	closeLit = { "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", 32, 32, 0, 1, 0, 1 },
	prev = { "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up", 32, 32, 0, 1, 0, 1 },
	next = { "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up", 32, 32, 0, 1, 0, 1 },
	rowLit = { "Interface\\QuestFrame\\UI-QuestTitleHighlight", 128, 16, 0, 1, 0, 1 },
	selected = { "Interface\\Buttons\\UI-Listbox-Highlight2", 128, 16, 0, 1, 0, 1 },
	statusFill = { "Interface\\TargetingFrame\\UI-StatusBar", 64, 8, 0, 1, 0, 1 },
	scrollUp = { "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up", 16, 16, 0.2, 0.8, 0.25, 0.75 },
	scrollDown = { "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up", 16, 16, 0.2, 0.8, 0.25, 0.75 },
	knob = { "Interface\\Buttons\\UI-ScrollBar-Knob", 16, 16, 0.25, 0.75, 0.25, 0.75 },
	castbar = { "Interface\\CastingBar\\UI-CastingBar-Border", 224, 32, 16 / 256, 240 / 256, 16 / 64, 48 / 64 },
}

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
	k.plate, k.plateHover = "common-button-tertiary-square-normal", "common-button-tertiary-square-hover"
	k.navLit, k.navHover = "Options_List_Active", "Options_List_Hover"
	k.streaks = "_UI-Frame-TopTileStreaks"
	k.header = "UI-QuestTracker-Primary-Objective-Header"
	k.scroll = { track = { "minimal-scrollbar-track-top", "!minimal-scrollbar-track-middle", "minimal-scrollbar-track-bottom" },
		thumb = { "minimal-scrollbar-small-thumb-top", "minimal-scrollbar-small-thumb-middle", "minimal-scrollbar-small-thumb-bottom" },
		up = "minimal-scrollbar-arrow-top", down = "minimal-scrollbar-arrow-bottom", width = 8, inset = 19 }
	return k
end

local KITS = {
	forever = settingsParts({
		source = "atlas",
		metalOut = { 8, 16, 2, 8 },
		metalSize = { { 95, 95 }, { 128, 95 }, { 95, 95 }, { 95, 128 }, false, { 95, 128 }, { 95, 100 }, { 128, 100 }, { 95, 100 } },
		closeSize = 28, closeAt = { 0, 3 },
		slim = "UI-HUD-ActionBar-Frame",
		card = "common-button-list-small", cardHover = "common-button-list-small-hover", cardSelected = "common-button-list-small-selected",
		rowLit = "common-button-list-small-selected",
		status = { bg = "Legacy-Progressbar-BG", fill = "Legacy-Progressbar-Fill", frame = "Legacy-Progressbar-Frame" },
	}),
	foreverclassic = settingsParts({
		source = "atlas", look = "bag",
		metalOut = { 8, 16, 2, 8 },
		metalSize = { { 95, 95 }, { 128, 95 }, { 95, 95 }, { 95, 128 }, false, { 95, 128 }, { 95, 100 }, { 128, 100 }, { 95, 100 } },
		closeSize = 28, closeAt = { 0, 3 },
		slim = "UI-HUD-ActionBar-Frame",
		card = "common-button-list-small", cardHover = "common-button-list-small-hover", cardSelected = "common-button-list-small-selected",
		rowLit = "common-button-list-small-selected",
		searchIcon = "common-search-magnifyingglass",
		status = { bg = "Legacy-Progressbar-BG", fill = "Legacy-Progressbar-Fill", frame = "Legacy-Progressbar-Frame" },
	}),
	citadel = settingsParts({
		source = "atlas", look = "citadel",
		metalOut = { 8, 16, 2, 8 },
		metalSize = { { 95, 95 }, { 128, 95 }, { 95, 95 }, { 95, 128 }, false, { 95, 128 }, { 95, 100 }, { 128, 100 }, { 95, 100 } },
		closeSize = 28, closeAt = { 0, 3 },
		slim = "UI-HUD-ActionBar-Frame",
		card = "common-button-list-small", cardHover = "common-button-list-small-hover", cardSelected = "common-button-list-small-selected",
		rowLit = "common-button-list-small-selected",
		searchIcon = "common-search-magnifyingglass",
		navPlate = true, tabPlate = true, plainHeadings = true,
		status = { bg = "Legacy-Progressbar-BG", fill = "Legacy-Progressbar-Fill", frame = "Legacy-Progressbar-Frame" },
	}),
}
Theme.KITS = KITS

function Theme.Kit()
	return KITS[Theme.SkinKey()]
end

---------------------------------------------------------------------------
-- Art: one named piece of a kit -> file, coordinates and size
---------------------------------------------------------------------------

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
	t:SetVertexColor(1, 1, 1, 1)
	t:SetBlendMode("BLEND")
	t:Show()
	return w, h
end
Theme.KitDraw = draw

local function file(t, path, tile)
	t:SetTexture(path, tile and "REPEAT" or nil, tile and "REPEAT" or nil)
	t:SetTexCoord(0, 1, 0, 1)
	if t.SetHorizTile then t:SetHorizTile(tile and true or false); t:SetVertTile(tile and true or false) end
	t:SetVertexColor(1, 1, 1, 1)
	t:Show()
	return t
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

-- The game's own button face (the dropdown box's grey with its bronze rim, common-dropdown-c-button),
-- in Blizzard's states: hover, pressed, pressed under the pointer, disabled; selected takes the open box's.
-- The art reaches 7 px past the button, as on the game's dropdowns.
local FACE = "common-dropdown-c-button"
local function paintFace(b)
	local k = store(b)
	local face = k.face
	if not face then return end
	local atlas
	if b.IsEnabled and not b:IsEnabled() then atlas = FACE .. "-disabled"
	elseif k.faceDown and k.faceOver then atlas = FACE .. "-pressedhover-1"
	elseif k.faceDown then atlas = FACE .. "-pressed-1"
	elseif k.faceOver then atlas = FACE .. "-hover-1"
	elseif k.faceSelected then atlas = FACE .. "-open"
	else atlas = FACE end
	face:SetAtlas(atlas)
	local label = rawget(b, "Label")
	if label and k.faceGold and label.SetTextColor then
		if b.IsEnabled and not b:IsEnabled() then label:SetTextColor(0.5, 0.5, 0.5, 1)
		elseif k.faceOver or k.faceSelected then label:SetTextColor(1, 1, 1, 1)
		else label:SetTextColor(1, 0.82, 0, 1) end
	end
end
function Theme.KitFace(b, selected, host, gold)
	local k = store(b)
	local face = k.face
	if not face then
		face = b:CreateTexture(nil, "BACKGROUND", nil, 2)
		k.face = face
		b:HookScript("OnEnter", function(self) k.faceOver = true; paintFace(self) end)
		b:HookScript("OnLeave", function(self) k.faceOver = nil; paintFace(self) end)
		b:HookScript("OnMouseDown", function(self) if not self.IsEnabled or self:IsEnabled() then k.faceDown = true; paintFace(self) end end)
		b:HookScript("OnMouseUp", function(self) k.faceDown = nil; paintFace(self) end)
		if b.HasScript and b:HasScript("OnEnable") then
			b:HookScript("OnEnable", paintFace)
			b:HookScript("OnDisable", function(self) k.faceDown, k.faceOver = nil, nil; paintFace(self) end)
		end
		b:HookScript("OnShow", paintFace)
	end
	host = host or b
	face:ClearAllPoints()
	face:SetPoint("TOPLEFT", host, "TOPLEFT", -7, 7)
	face:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 7, -7)
	k.faceSelected = selected and true or nil
	k.faceGold = gold and true or nil
	face:Show()
	paintFace(b)
	return face
end
Theme.KitPaintFace = paintFace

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

local function backdrop(f, key, spec, r, g, b, a, out, levelUp, host)
	local k = store(f)
	local o = k[key]
	if not o then
		o = CreateFrame("Frame", nil, host or f, BackdropTemplateMixin and "BackdropTemplate" or nil)
		o:EnableMouse(false)
		k[key] = o
	end
	out = out or 0
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", f, "TOPLEFT", -out, out)
	o:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", out, -out)
	o:SetFrameLevel(max(0, f:GetFrameLevel() + (levelUp or 0)))
	if o.SetBackdrop then
		o:SetBackdrop(spec)
		o:SetBackdropColor(r or 0, g or 0, b or 0, a or 1)
		if o.SetBackdropBorderColor then o:SetBackdropBorderColor(1, 1, 1, 1) end
	end
	o:Show()
	return o
end

local TOOLTIP = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }
local SLIDER = { bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
	tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } }
Theme.CLASSIC_SLIDER = SLIDER
Theme.CLASSIC_TOOLTIP = TOOLTIP

-- Border thickness (Appearance > Windows) for the game-art skins: their window edges are art, so
-- the setting scales that art instead of drawing a pixel line. 1 px keeps the art at its own size.
local function edgeScale()
	if not Theme.WindowBorder then return 1 end
	local shown, n = Theme.WindowBorder()
	if not shown or type(n) ~= "number" or n <= 1 then return 1 end
	return 1 + (n - 1) * 0.4
end
Theme.KitEdgeScale = edgeScale

-- Window border and Border colour (Appearance > Windows) for the game-art skins: off hides the
-- art edge, a colour of your own (or the accent) tints it; the default leaves the art untouched.
-- Only the tracker's border (forTracker) follows them; every other window keeps its art as it is.
-- Accent border is a light tint of the accent.
local function borderArt(forTracker)
	if not forTracker then return true end
	local shown = true
	if Theme.WindowBorder then shown = Theme.WindowBorder() end
	local get = ns.Get
	local c = get and get("ui.borderColor")
	if type(c) == "table" and type(c[1]) == "number" then
		local r, g, b = Theme.Color("windowBorder")
		return shown, r, g, b
	end
	if get and get("ui.borderAccent") then
		local r, g, b = Theme.Color("windowBorder")
		if type(r) == "number" and type(g) == "number" and type(b) == "number" then
			return shown, r * 0.5 + 0.5, g * 0.5 + 0.5, b * 0.5 + 0.5
		end
	end
	return shown
end
Theme.KitBorderArt = borderArt

-- One border piece: a colour (Border colour / Accent border) greys the metal first so the
-- colour really shows (gold or bronze art times a gold accent looked unchanged); none gives
-- the art back untouched.
local function tintPiece(t, r, g, b)
	if not (t and t.SetVertexColor) then return end
	if t.SetDesaturated then t:SetDesaturated(r ~= nil) end
	if r then
		t:SetVertexColor(min(1, r * 1.25), min(1, g * 1.25), min(1, b * 1.25), 1)
	else
		t:SetVertexColor(1, 1, 1, 1)
	end
end
Theme.KitTintPiece = tintPiece
local NINE_PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
-- a NineSlicePanel: tint each piece (the panel's own SetVertexColor can't desaturate)
local function tintNine(ns9, r, g, b)
	if not ns9 then return end
	for _, key in ipairs(NINE_PIECES) do tintPiece(ns9[key], r, g, b) end
end

-- after the art is drawn: hide it, or tint it
local function edgeArt(list, keys, shown, r, g, b)
	if not list then return end
	for _, key in ipairs(keys) do
		local t = list[key]
		if t and t.SetVertexColor then
			if not shown then
				t:Hide()
			else
				tintPiece(t, r, g, b)
			end
		end
	end
end
local EDGE_OF_NINE = { 1, 2, 3, 4, 6, 7, 8, 9 }

local scaledTips = {}
local function tooltipSpec()
	local k = edgeScale()
	if k == 1 then return TOOLTIP end
	local s = scaledTips[k]
	if not s then
		local e, i = math.floor(16 * k + 0.5), math.floor(4 * k + 0.5)
		s = { bgFile = TOOLTIP.bgFile, edgeFile = TOOLTIP.edgeFile, tile = true, tileSize = 16, edgeSize = e,
			insets = { left = i, right = i, top = i, bottom = i } }
		scaledTips[k] = s
	end
	return s
end

local NINE_PARTS = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
local function scaleNine(nine9)
	if not nine9 then return end
	local shown, r, g, b = borderArt()
	for _, key in ipairs(NINE_PARTS) do
		local t = nine9[key]
		if t and t.SetShown then
			t:SetShown(shown)
			tintPiece(t, r, g, b)
		end
	end
	local k = edgeScale()
	for _, key in ipairs(NINE_PARTS) do
		local t = nine9[key]
		if t and t.GetSize then
			if not t.psBaseW then
				local w, h = t:GetSize()
				if w and h and w > 0 and h > 0 then t.psBaseW, t.psBaseH = w, h end
			end
			local w, h = t.psBaseW, t.psBaseH
			if w then
				if key == "TopEdge" or key == "BottomEdge" then t:SetHeight(h * k)
				elseif key == "LeftEdge" or key == "RightEdge" then t:SetWidth(w * k)
				else t:SetSize(w * k, h * k) end
			end
		end
	end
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

---------------------------------------------------------------------------
-- Windows
---------------------------------------------------------------------------

local function opacity(f)
	return min(1, (f.psBgAlpha or Theme.GroundAlpha()) / 0.94)
end

local function body(f, r, g, b, a, inset)
	local t = P.fill(f)
	f.psSkin.kitFill = true
	t:ClearAllPoints()
	inset = inset or 0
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
	fs:SetText(f.psTitle or "Nolvus Guides")
	fs:SetTextColor(Theme.Color("title"))
	fs:Show()
	return fs
end

-- a skin's title bar drags the window through the window's own handlers (f.psDragStart/Stop:
-- the guide window's honour Lock window and save where it lands); plain movable frames as before
function Theme.SkinDragStart(f)
	if rawget(f, "psDragStart") then return f.psDragStart() end
	if f:IsMovable() then f:StartMoving() end
end
function Theme.SkinDragStop(f)
	if rawget(f, "psDragStop") then return f.psDragStop() end
	f:StopMovingOrSizing()
end

local function dragBar(f, host)
	local bar = child(f, "drag", 7, "Button")
	bar:SetParent(host)
	bar:SetFrameLevel(host:GetFrameLevel() + 1)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	if not bar.psWired then
		bar:SetScript("OnDragStart", function() Theme.SkinDragStart(f) end)
		bar:SetScript("OnDragStop", function() Theme.SkinDragStop(f) end)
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

local function framed(f, spec, r, g, b, a, er, eg, eb)
	if spec == TOOLTIP then spec = tooltipSpec() end
	P.fill(f):Hide()
	for _, key in ipairs({ "edge", "band", "slim" }) do hideKey(f, key) end
	local o = backdrop(f, "guideBd", spec, r, g, b, a * opacity(f), 0, 0)
	local shown, tr, tg, tb = borderArt()
	if o.SetBackdropBorderColor then o:SetBackdropBorderColor(tr or er or 1, tg or eg or 1, tb or eb or 1, shown and 1 or 0) end
	return o
end

local GUIDE = {
	forever = function(f)
		framed(f, TOOLTIP, 0.06, 0.06, 0.06, 0.94, 0.8, 0.8, 0.8)
		local k = store(f)
		local bar = k.titleBar
		if not bar then
			bar = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
			bar:RegisterForDrag("LeftButton")
			bar:SetScript("OnDragStart", function() Theme.SkinDragStart(f) end)
			bar:SetScript("OnDragStop", function() Theme.SkinDragStop(f) end)
			local fs = bar:CreateFontString(nil, "OVERLAY")
			Theme.Font(fs, "label")
			fs:SetWordWrap(false)
			fs:SetPoint("CENTER", bar, "CENTER", 0, 0)
			bar.text = fs
			k.titleBar = bar
		end
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, -3)
		bar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -3)
		bar:SetHeight(24)
		bar:SetFrameLevel(f:GetFrameLevel() + 2)
		if bar.SetBackdrop then
			bar:SetBackdrop(TOOLTIP)
			bar:SetBackdropColor(0.06, 0.06, 0.06, 0.94 * opacity(f))
			local shown, tr, tg, tb = borderArt()
			bar:SetBackdropBorderColor(tr or 0.8, tg or 0.8, tb or 0.8, shown and 1 or 0)
		end
		bar.text:SetText("Nolvus Guides")
		bar.text:SetTextColor(1, 0.82, 0, 1)
		bar:Show()
	end,
}

local function bigMetal(f, kit)
	local a = opacity(f)
	local t = body(f, 1, 1, 1, a)
	file(t, ROCK, true)
	t:SetVertexColor(1, 1, 1, a)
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
	local art = nine(f, "metalArt", kit, kit.metal, o, kit.metalOut, "OVERLAY", 0, kit.metalSize)
	edgeArt(art, EDGE_OF_NINE, borderArt())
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

local function bigClean(spec, r, g, b, a, er, eg, eb)
	return function(f, kit)
		for _, key in ipairs({ "streaks", "frame", "dialog", "plate", "metalArt" }) do hideKey(f, key) end
		framed(f, spec, r, g, b, a, er, eg, eb)
		local o = child(f, "metal", 500)
		o:EnableMouse(false)
		o:ClearAllPoints()
		o:SetAllPoints(f)
		local fs = title(f, o, "TOP", o, 0, -10)
		fs:SetPoint("LEFT", o, "LEFT", 60, 0)
		fs:SetPoint("RIGHT", o, "RIGHT", -60, 0)
		local bar = dragBar(f, o)
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
		bar:SetPoint("TOPRIGHT", o, "TOPRIGHT", -32, 0)
		bar:SetHeight(28)
		closeButton(f, o, kit, 28, "TOPRIGHT", -4, -4)
	end
end

local BIG = {
	forever = bigClean(TOOLTIP, 0.06, 0.06, 0.06, 0.94, 0.8, 0.8, 0.8),
}

local function panel(f, kit)
	if f.psBare then return P.bare(f) end
	if kit.source == "file" then
		P.fill(f):Hide()
		backdrop(f, "tipBd", TOOLTIP, 0, 0, 0, 0.92, 0, 0)
		return
	end
	P.fill(f):Hide()
	local p = sliced(f, "menuBg", kit, kit.menu, f, { 10, 8, 10, 15 }, "BACKGROUND", -7)
	for i = 1, 9 do p[i]:SetAlpha(0.925) end
end

local function textButton(f)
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
		local o = backdrop(f, "tipBd", TOOLTIP, 0.1, 0.1, 0.1, 0.6, 0, 0)
		if o.SetBackdropBorderColor then o:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
		P.hoverWash(f)
		return
	end
	body(f, 0, 0, 0, 0.45)
	Theme.Border(f, 1, 1, 1, 0.12)
	P.hoverWash(f)
end

local function inset(f, kit)
	if kit.look == "citadel" and Theme.KitThinBox then
		P.fill(f):Hide()
		Theme.KitThinBox(f, "citadelInset", nil, 0.045, 0.038, 0.03, 0.72, -1)
		return
	end
	if kit.source == "file" then
		P.fill(f):Hide()
		local o = backdrop(f, "tipBd", TOOLTIP, 0.1, 0.1, 0.1, 0.5, 0, 0)
		if o.SetBackdropBorderColor then o:SetBackdropBorderColor(0.4, 0.4, 0.4, 1) end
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
		d.check:SetVertexColor(1, 1, 1, 1)
	end
	size()
	local k = store(f)
	if not k.checkSized then
		k.checkSized = true
		f:HookScript("OnSizeChanged", function() if k.check and k.check:IsShown() then size() end end)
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
	local sf = bar.psScroll
	local function arrow(key, name, point, dir)
		local b = child(bar, key, 1, "Button")
		b:SetSize(s.width == 8 and 17 or 16, s.width == 8 and 11 or 16)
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

---------------------------------------------------------------------------
-- Forever Classic: the game's own backpack window and quest watch
---------------------------------------------------------------------------

local PORTRAIT_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local BRONZE = { 0.65, 0.49, 0.27 }
local THIN = { bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
Theme.KIT_THIN, Theme.KIT_BRONZE = THIN, BRONZE

local function template(f, key, kind, tpl)
	local k = store(f)
	local o = k[key]
	if o == nil then
		local ok, made = pcall(CreateFrame, kind, nil, f, tpl)
		o = ok and made or false
		k[key] = o
	end
	return o or nil
end

local function bagFrame(f)
	local o = template(f, "bagFrame", "Frame", "PortraitFrameFlatTemplate")
	if not o or o.psReady then return o end
	o.psReady = true
	o:EnableMouse(false)
	if o.NineSlice and NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
		pcall(NineSliceUtil.ApplyLayoutByName, o.NineSlice, "HeldBagLayout")
	end
	if o.SetPortraitTextureSizeAndOffset then pcall(o.SetPortraitTextureSizeAndOffset, o, 36, -4, 1) end
	if o.SetTitleOffsets then pcall(o.SetTitleOffsets, o, 35) end
	local pc = o.PortraitContainer
	local portrait = pc and pc.portrait
	if portrait then
		portrait:SetTexture(Theme.Media("logo"))
		portrait:SetTexCoord(0, 1, 0, 1)
		local back = pc:CreateTexture(nil, "OVERLAY", nil, -1)
		back:SetTexture(PORTRAIT_MASK)
		back:SetVertexColor(0.09, 0.07, 0.05, 1)
		back:SetAllPoints(portrait)
		o.psPortraitBack = back
	end
	local close = o.CloseButton
	if close then
		close:SetScript("OnClick", function() local c = rawget(f, "Close"); if c and c.Click then c:Click() else f:Hide() end end)
	end
	return o
end

local PARCHMENT = "QuestBG-Parchment"

local function parchment(host, key)
	local t = host[key]
	if t == nil then
		t = host:CreateTexture(nil, "BACKGROUND", nil, 7)
		if not pcall(t.SetAtlas, t, PARCHMENT, false) or not t:GetAtlas() then
			t:Hide()
			t = false
		end
		host[key] = t
	end
	return t or nil
end
Theme.KitParchment = parchment

local function bagWindow(f, kit)
	local o = bagFrame(f)
	if not o then return bigMetal(f, kit) end
	P.fill(f):Hide()
	o:ClearAllPoints()
	o:SetAllPoints(f)
	o:Show()
	local base = f:GetFrameLevel()
	o:SetFrameLevel(base)
	if o.SetFrameLevelsFromBaseLevel then pcall(o.SetFrameLevelsFromBaseLevel, o, base) end
	scaleNine(o.NineSlice)
	if o.Bg then
		o.Bg:SetFrameLevel(base)
		o.Bg:SetAlpha(opacity(f))
		local paper = parchment(o.Bg, "psParchment")
		if paper then
			paper:ClearAllPoints()
			paper:SetPoint("TOPLEFT", o.Bg, "TOPLEFT", 0, 0)
			paper:SetPoint("BOTTOMRIGHT", o.Bg, "BOTTOMRIGHT", 0, 0)
			paper:Show()
		end
	end
	local text = o.TitleContainer and o.TitleContainer.TitleText
	if text then text:SetText(f.psTitle or "Nolvus Guides") end
	if o.CloseButton then o.CloseButton:SetShown(rawget(f, "Close") ~= nil or f.psClosable == true) end
	local bar = dragBar(f, o)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", 36, 0)
	bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -28, 0)
	bar:SetHeight(22)
	bar:SetFrameLevel(base + 505)
end

local function questWatch(f, kit)
	for _, key in ipairs({ "guideBd", "titleBar", "edge", "band", "slim", "citadelBd", "citadelBar", "friendsNine", "friendsStreaks" }) do hideKey(f, key) end
	P.fill(f):Hide()
	local bg = template(f, "watchBg", "Frame", "NineSlicePanelTemplate")
	if bg and not bg.psReady then
		bg.psReady = true
		bg:EnableMouse(false)
		if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then
			pcall(NineSliceUtil.ApplyLayoutByName, bg, "UniqueCornersLayout", "common-opacity-background")
		end
	end
	if not bg then return framed(f, TOOLTIP, 0.06, 0.06, 0.06, 0.94, 0.8, 0.8, 0.8) end
	bg:ClearAllPoints()
	bg:SetPoint("TOPLEFT", f, "TOPLEFT", -12, 0)
	bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, 0)
	bg:SetFrameLevel(f:GetFrameLevel())
	bg:SetAlpha(opacity(f))
	scaleNine(bg)
	bg:Show()
	local paper = parchment(bg, "psParchment")
	if paper then
		paper:ClearAllPoints()
		paper:SetPoint("TOPLEFT", bg, "TOPLEFT", 6, -2)
		paper:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -2, 2)
		paper:Show()
	end
	local k = store(f)
	local head = k.watchHead
	if not head then
		head = CreateFrame("Button", nil, f)
		head:RegisterForDrag("LeftButton")
		head:SetScript("OnDragStart", function() Theme.SkinDragStart(f) end)
		head:SetScript("OnDragStop", function() Theme.SkinDragStop(f) end)
		head.Art = head:CreateTexture(nil, "BACKGROUND")
		head.Art:SetAllPoints(head)
		head.Text = head:CreateFontString(nil, "OVERLAY", ObjectiveTrackerHeaderFont and "ObjectiveTrackerHeaderFont" or "GameFontNormalMed2")
		head.Text:SetPoint("LEFT", head, "LEFT", 7, 1)
		head.Text:SetJustifyH("LEFT")
		head.Text:SetWordWrap(false)
		k.watchHead = head
	end
	head:ClearAllPoints()
	head:SetPoint("BOTTOMLEFT", f, "TOPLEFT", -4, -1)
	head:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 4, -1)
	head:SetHeight(32)
	head:SetFrameLevel(f:GetFrameLevel() + 2)
	draw(head.Art, kit, "UI-QuestTracker-Primary-Objective-Header")
	head.Text:SetText(f.psTitle or "Nolvus Guides")
	head.Text:SetTextColor(1, 0.82, 0, 1)
	head.Text:Show()
	head:Show()
end

---------------------------------------------------------------------------
-- Nolvus Citadel: rock, heavy bronze and thin bronze edges
---------------------------------------------------------------------------

local function thinBox(f, key, host, r, g, b, a, levelUp)
	local o = backdrop(f, key, THIN, r or 0.05, g or 0.04, b or 0.03, a or 0.82, 0, levelUp or 0, host)
	if host and host ~= f then
		o:ClearAllPoints()
		o:SetAllPoints(host)
		o:SetFrameLevel(max(0, host:GetFrameLevel() + (levelUp or 0)))
	end
	if o.SetBackdropBorderColor then o:SetBackdropBorderColor(BRONZE[1], BRONZE[2], BRONZE[3], 1) end
	return o
end
Theme.KitThinBox = thinBox

local function citadelWindow(f, kit, small)
	-- every other look's backing too (their dark plates and insets reach past the window: the
	-- tooltip/inset backdrops and the old metal inset sit up to 21 px outside it)
	for _, key in ipairs({ "streaks", "frame", "dialog", "plate", "metalArt", "guideBd", "titleBar", "watchBg", "watchHead",
		"insetArt", "edge", "band", "slim", "tipBd", "insetFrame", "ddHost", "ddArt" }) do hideKey(f, key) end
	if f.psShadow then f.psShadow:Hide() end
	local a = opacity(f)
	-- the stone sits inside the bronze frame's inner edge, as a NineSlice frame's own background
	-- does: the heavy bronze corners are bevelled, so a fill to the window's full rectangle shows
	-- as square blocks past the cut corners. Half the frame's edge in (the edge art, drawn 4 px past
	-- the window, still covers the stone's border); flush when the frame art is turned off.
	local k0 = edgeScale()
	local edge0 = floor((small and 16 or 24) * k0 + 0.5)
	local inset = borderArt(small) and floor(edge0 / 2) or 0
	-- the trackers (guide window, quest tracker, side panels): their thinner 16 px frame bevels its
	-- corners as deep as the big one's, so half its edge still left the stone's square corners
	-- showing past the cut; there the stone goes in to just short of the frame's inner edge (the
	-- edge art starts 4 px outside the window), still under the bronze on every side
	if small and inset > 0 then inset = max(inset, edge0 - 6) end
	f.psFrameInset = inset
	local t = body(f, 1, 1, 1, a, inset)
	file(t, ROCK, true)
	local shade = tex(f, "citadelShade", "BACKGROUND", -5)
	file(shade, Theme.Media("white"))
	shade:ClearAllPoints()
	if small then
		-- the guide window keeps its own darker stone
		local sr, sg, sb = Theme.StoneTint()
		t:SetVertexColor(sr, sg, sb, a)
		shade:SetVertexColor(0, 0, 0, 0.35 * a)
		shade:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
		shade:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
	else
		-- the game's rock in its own colours, darkening toward the bottom
		t:SetVertexColor(1, 1, 1, a)
		shade:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", inset, inset)
		shade:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
		shade:SetHeight(300)
		shade:SetVertexColor(1, 1, 1, 1)
		if shade.SetGradient and CreateColor then
			shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.5 * a), CreateColor(0, 0, 0, 0))
		else
			shade:SetVertexColor(0, 0, 0, 0.25 * a)
		end
	end
	local o = child(f, "metal", 500)
	o:EnableMouse(false)
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 4)
	o:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -4)
	local k = edgeScale()
	local edge = floor((small and 16 or 24) * k + 0.5)
	local frame = nineOf(f, "citadelFrame", kit, "heavybronze-frame-basic", 0.3, 0.3, edge, edge, o, nil, "BORDER", 0, true)
	local shown, r, g, b = borderArt(small)
	edgeArt(frame, EDGE_OF_NINE, shown, r, g, b)
	return o
end

local function citadelBig(f, kit)
	local o = citadelWindow(f, kit)
	local bar = dragBar(f, o)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, 0)
	local shell = rawget(f, "Sidebar") ~= nil
	bar:SetHeight(shell and 10 or 28)
	if not shell then
		local fs = title(f, o, "TOP", o, 0, -14)
		fs:SetPoint("LEFT", o, "LEFT", 60, 0)
		fs:SetPoint("RIGHT", o, "RIGHT", -60, 0)
		fs:SetTextColor(1, 0.82, 0, 1)
	else
		hideKey(f, "title")
	end
	closeButton(f, o, kit, 26, "TOPRIGHT", -8, -8)
end

-- The guide window's frame as WoW Forever's own Friends window (FriendsFrame inherits
-- ButtonFrameTemplate, Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml, 1.60.1.71037):
-- the game's NineSlice layout drawn by the game's own NineSliceUtil, without the portrait
-- (ButtonFrameTemplate_HidePortrait: layout "ButtonFrameTemplateNoPortrait", Bg left 7), its
-- UI-Background-Rock inside at TOPLEFT (7, -21) / BOTTOMRIGHT (-2, 2) and _UI-Frame-TopTileStreaks
-- at TOPLEFT (6, -21) / TOPRIGHT (-2, -21). False when the game's NineSlice code isn't there.
local FRIENDS_BG_L, FRIENDS_BG_T, FRIENDS_BG_R, FRIENDS_BG_B = 7, 21, 2, 2
-- (t3921u) the stone reaches the border on every side, its title strip too: 2 px in, all under the
-- frame's edge art (drawn over it, its corners reaching past the window), so none shows outside
local FRIENDS_FILL = 2
local function friendsFrame(f)
	if not (NineSliceUtil and NineSliceUtil.ApplyLayoutByName and NineSliceLayouts
		and NineSliceLayouts.ButtonFrameTemplateNoPortrait) then return false end
	local k = store(f)
	local ns9 = k.friendsNine
	if not ns9 then
		ns9 = CreateFrame("Frame", nil, f, "NineSlicePanelTemplate")
		ns9:EnableMouse(false)
		NineSliceUtil.ApplyLayoutByName(ns9, "ButtonFrameTemplateNoPortrait")
		k.friendsNine = ns9
	end
	ns9:ClearAllPoints()
	ns9:SetAllPoints(f)
	ns9:SetFrameLevel(f:GetFrameLevel() + 500)
	hideKey(f, "citadelFrame")
	-- (the tracker's own frame: only the guide window takes this look)
	local shown, r, g, b = borderArt(true)
	if shown then
		ns9:Show()
		tintNine(ns9, r, g, b)
	else
		ns9:Hide()
	end
	local a = opacity(f)
	local fill = P.fill(f)
	fill:ClearAllPoints()
	-- (left: the game's own Bg left for this border, 7 (ButtonFrameTemplate_UpdateAnchors, no
	-- portrait): its left metal sits 5 px further in than the portrait layout's, so a 2 px fill showed
	-- past it along the whole left side)
	fill:SetPoint("TOPLEFT", f, "TOPLEFT", FRIENDS_BG_L, -FRIENDS_FILL)
	fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -FRIENDS_FILL, FRIENDS_FILL)
	local shade = tex(f, "citadelShade", "BACKGROUND", -5)
	shade:ClearAllPoints()
	shade:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	shade:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	local st = tex(f, "friendsStreaks", "BORDER", 0)
	if st.SetAtlas and st:SetAtlas("_UI-Frame-TopTileStreaks", true) ~= false then
		if st.SetHorizTile then st:SetHorizTile(true) end
		st:ClearAllPoints()
		st:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -FRIENDS_BG_T)
		st:SetPoint("TOPRIGHT", f, "TOPRIGHT", -FRIENDS_BG_R, -FRIENDS_BG_T)
		st:SetVertexColor(1, 1, 1, a)
		st:Show()
	else
		st:Hide()
	end
	f.psFrameInset = FRIENDS_BG_L
	return true
end

-- The guide window's own look on another frame (its slide-out panels): the same NineSlice metal
-- border (ButtonFrameTemplateNoPortrait) and the same solid darkened stone inside it, at the same
-- insets; drawn on its own keys, so it holds whatever the skin paints (or clears) under it.
-- Reach outside the frame: the border's art, left 8, right 4, top 16, bottom 3 (its corners' offsets).
Theme.TRACKER_BORDER_OUT = { l = 8, r = 4, t = 16, b = 3 }

-- The tracker's one style sheet (t3956u): the guide window (the tracker) and every window that is
-- part of it (NPC & Tips, the Statistics slide-out) read their frame, title row, header buttons and
-- padding from here, so a change here changes all of them. Title row: the Friends window's
-- TitleContainer, (0, -titleY) across, titleH high; the content starts headGap under it (30 down).
Theme.TRACKER_STYLE = {
	border = Theme.TRACKER_BORDER_OUT,
	inset = FRIENDS_BG_L, fill = FRIENDS_FILL,
	titleY = 1, titleH = 20, headGap = 9,
	titleFont = "GameFontNormal", titleColor = { 1, 0.82, 0 },
	-- content padding: the guidePad metric plus this under the skin's frame (sides), and the bottom's
	kitPad = 4, padB = 14,
	-- header buttons: the tracker's icon buttons, this size, this far in from the frame's right edge
	btnSize = 20, btnInset = 4,
	-- a framed window never drawn shorter than this (the border's corners)
	minH = 34,
}
function Theme.TrackerPadX()
	return (Theme.Metric and Theme.Metric("guidePad", 14) or 14) + Theme.TRACKER_STYLE.kitPad
end
function Theme.TrackerBackdrop(f, on)
	local k = store(f)
	-- the second theme (Savanna): its own solid frame in place of the metal and stone; look only
	if on and Theme.SavannaDress and Theme.SavannaDress(f, "panel", { headTo = rawget(f, "head") }) then
		return true
	end
	if Theme.SavannaDress then Theme.SavannaDress(f, false) end
	if not on then
		for _, key in ipairs({ "tbNine", "tbFill", "tbShade" }) do hideKey(f, key) end
		if Theme.QuestLogDress then Theme.QuestLogDress(f, false) end
		return false
	end
	local ns9 = k.tbNine
	if not ns9 and NineSliceUtil and NineSliceUtil.ApplyLayoutByName and NineSliceLayouts
		and NineSliceLayouts.ButtonFrameTemplateNoPortrait then
		ns9 = CreateFrame("Frame", nil, f, "NineSlicePanelTemplate")
		ns9:EnableMouse(false)
		NineSliceUtil.ApplyLayoutByName(ns9, "ButtonFrameTemplateNoPortrait")
		k.tbNine = ns9
	end
	if ns9 then
		ns9:ClearAllPoints()
		ns9:SetAllPoints(f)
		ns9:SetFrameLevel(f:GetFrameLevel() + 20)
		local shown, r, g, b = borderArt()
		ns9:SetShown(shown)
		if shown then tintNine(ns9, r, g, b) end
	end
	local a = opacity(f)
	local t = tex(f, "tbFill", "BACKGROUND", -7)
	file(t, ROCK, true)
	local sr, sg, sb = Theme.StoneTint()
	t:SetVertexColor(sr, sg, sb, a)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", f, "TOPLEFT", FRIENDS_BG_L, -FRIENDS_FILL)
	t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -FRIENDS_FILL, FRIENDS_FILL)
	local sh = tex(f, "tbShade", "BACKGROUND", -5)
	file(sh, Theme.Media("white"))
	sh:SetVertexColor(0, 0, 0, 0.35 * a)
	sh:ClearAllPoints()
	sh:SetAllPoints(t)
	if Theme.QuestLogDress then Theme.QuestLogDress(f, true) end
	return true
end

local QL_DIR = "Interface\\AddOns\\" .. (...) .. "\\Media\\"
local QL_LINE = { 0.243, 0.22, 0.16 }
local QL_OUT = 8

function Theme.Nolvus2026()
	return NG.db and NG:Get("theme") == "nolvus2026" or false
end

local function qlAtlas(name)
	local get = C_Texture and C_Texture.GetAtlasInfo
	return get and get(name) and true or false
end

local function qlHide(f)
	local k = rawget(f, "psQuestKit")
	if not k then return end
	if k.back then k.back:Hide() end
	if k.holder then k.holder:Hide() end
end

local function qlSpan(f, k)
	local m = rawget(f, "psQuestPartner")
	local up, lo = f, f
	if m and m:IsShown() and m:GetTop() and f:GetTop() then
		if m:GetTop() > f:GetTop() then up = m else lo = m end
	end
	local top, bot = up:GetTop(), lo:GetBottom()
	local gap = (up ~= lo and up:GetBottom() and lo:GetTop()) and (up:GetBottom() - lo:GetTop()) or 0
	local w = max(up:GetWidth() or 0, lo:GetWidth() or 0)
	local h = (top and bot) and (top - bot) or 0
	if w < 60 or h < 40 or w > 700 or h > 1100 or gap < 0 or gap > 80 then
		k.holder:SetAlpha(0)
		k.back:SetAlpha(0)
		return false
	end
	if k.up ~= up or k.lo ~= lo then
		k.up, k.lo, k.gap = up, lo, nil
		k.holder:ClearAllPoints()
		k.holder:SetPoint("TOPLEFT", up, "TOPLEFT", -QL_OUT, QL_OUT)
		k.holder:SetPoint("BOTTOMRIGHT", lo, "BOTTOMRIGHT", QL_OUT, -QL_OUT)
		k.back:ClearAllPoints()
		k.back:SetPoint("TOPLEFT", up, "TOPLEFT", 3 - QL_OUT, QL_OUT - 3)
		k.back:SetPoint("BOTTOMRIGHT", lo, "BOTTOMRIGHT", QL_OUT - 3, 3 - QL_OUT)
	end
	if k.div then
		if up ~= lo then
			if k.gap ~= gap then
				k.gap = gap
				k.div:ClearAllPoints()
				k.div:SetPoint("TOPLEFT", up, "BOTTOMLEFT", 3 - QL_OUT, 7 - gap / 2)
				k.div:SetPoint("TOPRIGHT", up, "BOTTOMRIGHT", QL_OUT - 3, 7 - gap / 2)
			end
			k.div:Show()
		else
			k.div:Hide()
		end
	end
	k.holder:SetAlpha(1)
	k.back:SetAlpha(1)
	return true
end

local function qlBuild(f, k)
	local back = f:CreateTexture(nil, "BACKGROUND", nil, -3)
	if qlAtlas("QuestLog-main-background") then
		back:SetAtlas("QuestLog-main-background", false)
	else
		back:SetTexture(QL_DIR .. "QuestLogBack.tga")
	end
	k.back = back
	local h = CreateFrame("Frame", nil, f)
	h:EnableMouse(false)
	k.holder = h
	if qlAtlas("questlog-frame") then
		local border = h:CreateTexture(nil, "BORDER")
		border:SetAtlas("questlog-frame", false)
		border:SetAllPoints(h)
		if qlAtlas("questlog-frame-filigree") then
			local fil = h:CreateTexture(nil, "ARTWORK")
			fil:SetAtlas("questlog-frame-filigree", true)
			fil:SetPoint("TOP", h, "TOP", 0, 1)
		end
		if qlAtlas("questlog-frame-gradient-bottom") then
			local sh = h:CreateTexture(nil, "BACKGROUND")
			sh:SetAtlas("questlog-frame-gradient-bottom", false)
			sh:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 8, 8)
			sh:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", -8, 8)
			sh:SetHeight(24)
		end
		if qlAtlas("QuestLog-frame-devider") then
			local d = h:CreateTexture(nil, "OVERLAY")
			d:SetAtlas("QuestLog-frame-devider", false)
			d:SetHeight(15)
			d:Hide()
			k.div = d
		end
	else
		local lines = {}
		for i = 1, 4 do
			lines[i] = h:CreateTexture(nil, "BORDER")
			lines[i]:SetColorTexture(QL_LINE[1], QL_LINE[2], QL_LINE[3], 1)
		end
		lines[1]:SetPoint("TOPLEFT", h, "TOPLEFT", 3, -3)
		lines[1]:SetPoint("TOPRIGHT", h, "TOPRIGHT", -3, -3)
		lines[1]:SetHeight(1)
		lines[2]:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 3, 3)
		lines[2]:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", -3, 3)
		lines[2]:SetHeight(1)
		lines[3]:SetPoint("TOPLEFT", h, "TOPLEFT", 3, -3)
		lines[3]:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 3, 3)
		lines[3]:SetWidth(1)
		lines[4]:SetPoint("TOPRIGHT", h, "TOPRIGHT", -3, -3)
		lines[4]:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", -3, 3)
		lines[4]:SetWidth(1)
		local file = QL_DIR .. "QuestLogOrn.tga"
		local tl = h:CreateTexture(nil, "ARTWORK")
		tl:SetTexture(file)
		tl:SetTexCoord(0, 0.5, 0, 0.5)
		tl:SetSize(24, 24)
		tl:SetPoint("TOPLEFT", h, "TOPLEFT", 2, -2)
		local tr = h:CreateTexture(nil, "ARTWORK")
		tr:SetTexture(file)
		tr:SetTexCoord(0.5, 0, 0, 0.5)
		tr:SetSize(24, 24)
		tr:SetPoint("TOPRIGHT", h, "TOPRIGHT", -2, -2)
		local tc = h:CreateTexture(nil, "ARTWORK")
		tc:SetTexture(file)
		tc:SetTexCoord(0, 0.8125, 0.5, 0.6875)
		tc:SetSize(39, 9)
		tc:SetPoint("TOP", h, "TOP", 0, -3)
	end
	h.elapsed = 0
	h:SetScript("OnUpdate", function(self, dt)
		self.elapsed = self.elapsed + dt
		if self.elapsed < 0.25 then return end
		self.elapsed = 0
		if Theme.Nolvus2026() then qlSpan(f, k) end
	end)
end

local function qlFlat(f)
	local s = rawget(f, "psSkin")
	local k = s and s.kit
	if k and k.citadelShade then k.citadelShade:Hide() end
	if s and s.kitFill then
		local t = P.fill(f)
		t:SetAlpha(0)
		t:Hide()
	end
	local st = k and k.friendsStreaks
	if st then st:Hide() end
	if k and k.friendsFill then k.friendsFill:Hide() end
 end

function Theme.QuestLogDress(f, on)
	if type(f) ~= "table" or not f.CreateTexture then return false end
	if not on or not Theme.Nolvus2026() then qlHide(f) return false end
	if rawget(f, "psQuestMember") then
		hideKey(f, "friendsNine")
		hideKey(f, "friendsStreaks")
		hideKey(f, "tbNine")
		qlFlat(f)
		qlHide(f)
		return true
	end
	local w, ht = f:GetWidth(), f:GetHeight()
	if not w or not ht or w < 60 or ht < 40 or w > 700 or ht > 900 then qlHide(f) return false end
	local k = rawget(f, "psQuestKit")
	if not k then
		k = {}
		f.psQuestKit = k
		qlBuild(f, k)
	end
	k.holder:SetFrameLevel(f:GetFrameLevel() + 499)
	k.back:Show()
	k.holder:Show()
	if not qlSpan(f, k) then return false end
	hideKey(f, "friendsNine")
	hideKey(f, "friendsStreaks")
	hideKey(f, "tbNine")
		qlFlat(f)
	return true
end
local function citadelGuide(f, kit)	citadelWindow(f, kit, true)
	local k = store(f)
	local friends = f.psHeadInside and friendsFrame(f)
	if not friends then hideKey(f, "friendsNine"); hideKey(f, "friendsStreaks") end
	-- the window's name is drawn once, by the bar below (the first, un-flagged paint of a window that is
	-- later flagged a guide window draws a second one; hide it)
	hideKey(f, "title")
	local bar = k.citadelBar
	if not bar then
		bar = CreateFrame("Button", nil, f)
		bar:RegisterForDrag("LeftButton")
		bar:SetScript("OnDragStart", function() Theme.SkinDragStart(f) end)
		bar:SetScript("OnDragStop", function() Theme.SkinDragStop(f) end)
		bar.Text = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		bar.Text:SetPoint("CENTER", bar, "CENTER", 0, 0)
		bar.Text:SetWordWrap(false)
		k.citadelBar = bar
	end
	bar:ClearAllPoints()
	if f.psHeadInside then
		-- the guide window: its name is the frame's own top row, inside the bronze (no floating bar);
		-- the window tells its tabs and steps to start under it (psGuideHeadH)
		local ins = max(f.psFrameInset or 0, 8)
		local S = Theme.TRACKER_STYLE
		if friends then
			-- the Friends window's title row (the shared style's): TitleContainer at (0, -1) across,
			-- 20 high (no portrait); the tabs and steps start where they did (30 down)
			bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -S.titleY)
			bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -S.titleY)
			ins = S.titleY + S.headGap
		else
			bar:SetPoint("TOPLEFT", f, "TOPLEFT", ins, -ins)
			bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -ins, -ins)
		end
		bar:SetHeight(S.titleH)
		f.psGuideHeadH = ins + S.titleH
		hideKey(f, "citadelBd")
	else
		bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 10, 2)
		bar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -10, 2)
		bar:SetHeight(22)
		f.psGuideHeadH = nil
		thinBox(f, "citadelBd", bar, 0.07, 0.06, 0.05, 0.92 * opacity(f), -1)
	end
	-- The Friends nine-slice sits at the window's level + 500, including its
	-- opaque top title cap. Keep the gold name above that cap.
	local titleLevel = f:GetFrameLevel() + 2
	if friends then
		local ns9 = k.friendsNine
		if ns9 and ns9.GetFrameLevel then
			titleLevel = ns9:GetFrameLevel() + 2
		else
			titleLevel = f:GetFrameLevel() + 510
		end
	end
	bar:SetFrameLevel(titleLevel)
	bar.Text:SetText(f.psTitle or "Nolvus Guides")
	bar.Text:Show()
	bar:Show()
	do
		local S = Theme.TRACKER_STYLE
		local tf = _G[S.titleFont]
		if type(tf) == "table" and tf.GetFont then bar.Text:SetFontObject(tf) end
		local r, g, b
		if Theme.SavannaTitleColor then
			r, g, b = Theme.SavannaTitleColor(S.titleColor)
		elseif type(S.titleColor) == "table" then
			r, g, b = S.titleColor[1], S.titleColor[2], S.titleColor[3]
		end
		if Theme.ApplyTextColor then
			Theme.ApplyTextColor(bar.Text, r, g, b, 1)
		elseif type(r) == "number" and type(g) == "number" and type(b) == "number" then
			bar.Text:SetTextColor(r, g, b, 1)
		end
	end
	bar:Show()
	-- the second theme (Savanna) dresses the guide window over this frame; look only
	if f.psHeadInside and Theme.SavannaDress then
		Theme.SavannaDress(f, "guide", { headTo = rawget(f, "psSavannaHeadTo") })
	end
	Theme.QuestLogDress(f, f.psHeadInside and true or false)
end

GUIDE.foreverclassic = questWatch
GUIDE.citadel = citadelGuide
BIG.foreverclassic = bagWindow
BIG.citadel = citadelBig

local function paints(name)
	local kit = KITS[name]
	return {
		window = function(f)
			if f.psBare then
				P.bare(f)
				for _, key in ipairs({ "edge", "band", "dialog", "frame", "metal", "streaks", "titleBar", "guideBd" }) do hideKey(f, key) end
				-- (the name row goes with its frame: the guide window's inside one, and the floating strip
				-- a panel got before it went bare, e.g. the stats slide-out's "Nolvus Guides" bar)
				hideKey(f, "citadelBar"); hideKey(f, "citadelBd")
				if f.psHeadInside then
					hideKey(f, "friendsNine"); hideKey(f, "friendsStreaks")
					f.psGuideHeadH, f.psFrameInset = nil, nil
					if Theme.SavannaDress then Theme.SavannaDress(f, false) end
					Theme.QuestLogDress(f, false)
				end
				return
			end
			P.hideBorder(f)
			if f.psShadow then f.psShadow:Hide() end
			if f.psGuide or f.psLight then GUIDE[name](f, kit) else BIG[name](f, kit) end
		end,
		panel = function(f) panel(f, kit) end,
		sidebar = function(f) inset(f, kit) end,
		inset = function(f) inset(f, kit) end,
		button = function(f)
			if kit.look == "citadel" then
				for _, key in ipairs({ "card", "cardLit" }) do hideKey(f, key) end
				local d = f.psSkin
				if d and d.bg then d.bg:Hide() end
				P.fill(f):Hide()
				if f.psBorder then for i = 1, 4 do f.psBorder[i]:Hide() end end
				Theme.KitFace(f, f.psSelected, nil, f.psTextButton and not f.psDanger)
				return
			end
			if f.psTextButton then return textButton(f) end
			card(f, kit)
		end,
		tile = function(f) card(f, kit) end,
		dropdown = function(f) field(f, kit) end,
		editbox = function(f)
			if kit.source == "file" then
				P.fill(f):Hide()
				backdrop(f, "tipBd", TOOLTIP, 0, 0, 0, 0.8, 0, 0)
			else
				P.fill(f):Hide()
				three(f, "field", kit, { "common-search-border-left", "common-search-border-middle", "common-search-border-right" }, f, 8, nil, "BACKGROUND", -6)
			end
		end,
		checkbox = function(f) checkbox(f, kit) end,
		tab = function(f) tab(f) end,
		scrollbar = function(f) scrollbar(f, kit) end,
	}
end

for name in pairs(KITS) do Theme.SKIN_PAINT[name] = paints(name) end

-- the game's own scrollbar (Blizzard_SharedXML MinimalScrollBar: minimal-scrollbar-track-*, -small-thumb-*,
-- -arrow-*) for every skin's scrollbars, the house look's too: a visible track and thumb
function Theme.GameScrollbar(bar)
	scrollbar(bar, KITS.forever)
end

---------------------------------------------------------------------------
-- Parts the widgets and the guide window ask for
---------------------------------------------------------------------------

function Theme.KitIconButton(b)
	local kit = Theme.Kit()
	local framed = rawget(b, "psFramed")
	local isClose = rawget(b, "psIconName") == "close"
	for _, key in ipairs({ "plate", "plateLit", "closeN", "closeD", "closeL" }) do hideKey(b, key) end
	if not kit or not (framed or isClose) then
		if b.Icon then b.Icon:SetAlpha(1) end
		return false
	end
	if isClose then
		closeArt(b, kit, min(32, b:GetWidth() + 2))
		b.Icon:SetAlpha(0)
		return true
	end
	if kit.source == "file" then
		if framed == "red" then
			local t = tex(b, "plate", "ARTWORK", 1)
			draw(t, kit, b.psIconName == "chevron-left" and kit.prev or kit.next)
			t:ClearAllPoints()
			t:SetPoint("CENTER", b, "CENTER", 0, 0)
			t:SetSize(b:GetWidth() + 4, b:GetHeight() + 4)
			b.Icon:SetAlpha(0)
		else
			b.Icon:SetAlpha(1)
		end
		return true
	end
	local t = tex(b, "plate", "BACKGROUND", -6)
	draw(t, kit, kit.plate)
	t:SetAllPoints(b)
	local hl = tex(b, "plateLit", "HIGHLIGHT")
	draw(hl, kit, kit.plateHover)
	hl:SetAllPoints(b)
	hl:SetBlendMode("ADD")
	b.Icon:SetAlpha(1)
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
	-- Switch: Blizzard's minimal checkbox at 30 x 29, the gold tick at its own size, centred
	box:SetSize(30, 29)
	box:ClearAllPoints()
	box:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	local cw, ch = draw(box.Check, kit, kit.checkOn)
	box.Check:ClearAllPoints()
	box.Check:SetPoint("CENTER", box, "CENTER", 0, 0)
	if cw and ch and cw > 0 then box.Check:SetSize(cw, ch) else box.Check:SetAllPoints(box) end
	box.Check:SetShown(on and true or false)
	return box
end

function Theme.KitSlider(owner, s, thumb, forced)
	local kit = Theme.Kit() or forced
	for _, key in ipairs({ "trackBd", "trackHost", "back", "forward" }) do hideKey(owner, key) end
	if not kit then return false end
	if kit.source == "file" then
		local o = backdrop(owner, "trackBd", SLIDER, 1, 1, 1, 1, 0, 0, s)
		o:ClearAllPoints()
		o:SetPoint("LEFT", s, "LEFT", 0, 0)
		o:SetPoint("RIGHT", s, "RIGHT", 0, 0)
		o:SetHeight(17)
		o:SetFrameLevel(s:GetFrameLevel())
		draw(thumb, kit, kit.slThumb)
		thumb:SetSize(32, 32)
		return true
	end
	local host = child(owner, "trackHost", 0)
	host:SetParent(s)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("LEFT", s, "LEFT", 0, 0)
	host:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	host:SetHeight(17)
	host:SetFrameLevel(s:GetFrameLevel())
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
	stepper("back", kit.slBack, 11, 19, "RIGHT", "LEFT", -4, -1)
	stepper("forward", kit.slForward, 9, 18, "LEFT", "RIGHT", 4, 1)
	return true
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

function Theme.KitTab(b, active, label, flush)
	local kit = Theme.Kit()
	if not kit then
		hideKey(b, "tab")
		return false
	end
	if kit.tabPlate and not flush then
		hideKey(b, "tabArt")
		hideKey(b, "tabLit")
		hideKey(b, "tabPlate")
		local host = child(b, "tab", -1)
		host:EnableMouse(false)
		host:ClearAllPoints()
		host:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -1)
		host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
		Theme.KitFace(b, active, host)
		if type(label) == "table" then
			b.psKitLabel = true
			label:ClearAllPoints()
			label:SetPoint("CENTER", host, "CENTER", 0, 0)
		end
		return true
	end
	hideKey(b, "tabPlate")
	local isFile = kit.source == "file"
	local lit = flush and active and kit.source == "atlas" and kit.navLit
	local host = child(b, "tab", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	if lit then
		host:SetPoint("TOP", b, "TOP", 0, 0)
		hideKey(b, "tabArt")
		local t = tex(b, "tabLit", "BACKGROUND", 0, host)
		draw(t, kit, lit)
		t:SetAllPoints(host)
	else
		hideKey(b, "tabLit")
		host:SetHeight(active and (isFile and 28 or 26) or (isFile and 24 or 23))
		three(b, "tabArt", kit, active and kit.tabActive or kit.tab, host, isFile and 14 or 7, isFile and 16 / 112 or nil, "BACKGROUND", 0)
	end
	if type(label) == "table" then
		b.psKitLabel = true
		label:ClearAllPoints()
		label:SetPoint("BOTTOM", b, "BOTTOM", 0, active and 6 or 4)
	end
	return true
end

-- The kit's tab art turned to another edge: "down" hangs under a bar, "left" / "right" stand along
-- a side with the rounded end pointing away from the window (the flat base faces it).
local function turnCoords(t, l, r, tp, bt, orient)
	if orient == "down" then
		t:SetTexCoord(l, r, bt, tp)
	elseif orient == "left" then
		t:SetTexCoord(r, tp, l, tp, r, bt, l, bt)
	elseif orient == "right" then
		t:SetTexCoord(l, bt, r, bt, l, tp, r, tp)
	else
		t:SetTexCoord(l, r, tp, bt)
	end
end

function Theme.KitTabTurned(b, active, orient)
	local kit = Theme.Kit()
	if not kit then
		hideKey(b, "tab")
		return false
	end
	hideKey(b, "tabPlate")
	hideKey(b, "tabLit")
	hideKey(b, "tabArt")
	local isFile = kit.source == "file"
	local side = orient == "left" or orient == "right"
	-- a side tab's lit (selected) art is the top tabs' own lit plate, turned on end, across the tab
	local lit = side and active and kit.source == "atlas" and kit.navLit
	local names = lit or (active and kit.tabActive or kit.tab)
	if not names then return false end
	local depth = lit and (b:GetWidth() or 26) or (active and (isFile and 28 or 26) or (isFile and 24 or 23))
	local cap = isFile and 14 or 7
	local host = child(b, "tab", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	if orient == "left" then
		host:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
		host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
		host:SetWidth(depth)
	elseif orient == "right" then
		host:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		host:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		host:SetWidth(depth)
	else
		host:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		host:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
		host:SetHeight(depth)
	end
	local spec
	if lit then
		spec = { { names, 0, 1 }, { names, 0, 1 }, { names, 0, 1 } }
	elseif type(names) == "string" or #names == 1 then
		local name = type(names) == "string" and names or names[1]
		local cut = isFile and 16 / 112 or 0.15
		spec = { { name, 0, cut }, { name, cut, 1 - cut }, { name, 1 - cut, 1 } }
	else
		spec = { { names[1], 0, 1 }, { names[2], 0, 1 }, { names[3], 0, 1 } }
	end
	local k = store(b)
	local p = k.tabTurn
	if not p then
		p = {}
		for i = 1, 3 do p[i] = host:CreateTexture(nil, "BACKGROUND", nil, 0) end
		k.tabTurn = p
	end
	for i = 1, 3 do
		local t = p[i]
		local file, l, r, tp, bt = region(kit, spec[i][1])
		t:ClearAllPoints()
		if file then
			t:SetTexture(file)
			local du = r - l
			turnCoords(t, l + du * spec[i][2], l + du * spec[i][3], tp, bt, orient)
			t:SetVertexColor(1, 1, 1, 1)
			t:SetBlendMode("BLEND")
			t:Show()
		else
			t:Hide()
		end
	end
	if side then
		-- the art's left end sits at the top when it points right, its right end when it points left
		local a, z = p[1], p[3]
		if orient == "left" then a, z = p[3], p[1] end
		a:SetPoint("TOPLEFT", host, "TOPLEFT"); a:SetPoint("TOPRIGHT", host, "TOPRIGHT"); a:SetHeight(cap)
		z:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT"); z:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT"); z:SetHeight(cap)
		p[2]:SetPoint("TOPLEFT", a, "BOTTOMLEFT"); p[2]:SetPoint("BOTTOMRIGHT", z, "TOPRIGHT")
		if lit then
			-- (one plate, whole: no end caps)
			p[1]:ClearAllPoints()
			p[1]:SetAllPoints(host)
			p[2]:Hide()
			p[3]:Hide()
		end
	else
		p[1]:SetPoint("TOPLEFT", host, "TOPLEFT"); p[1]:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT"); p[1]:SetWidth(cap)
		p[3]:SetPoint("TOPRIGHT", host, "TOPRIGHT"); p[3]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT"); p[3]:SetWidth(cap)
		p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	end
	return true
end

-- A gold-edged plate tab (the settings window's sub-tabs, every skin): dark, lit and gold-rimmed when active
function Theme.KitPlateTab(b, active, label)
	hideKey(b, "tabArt")
	hideKey(b, "tabLit")
	local host = child(b, "tab", -1)
	host:EnableMouse(false)
	host:ClearAllPoints()
	host:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -1)
	host:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
	hideKey(b, "tabPlate")
	Theme.KitFace(b, active, host)
	if label then
		b.psKitLabel = true
		label:ClearAllPoints()
		label:SetPoint("CENTER", host, "CENTER", 0, 0)
	end
	return true
end

-- The open page in the list (the game's own pieces): one soft, light, warm plate
-- across the whole row, rounded (the game's settings-list highlight, desaturated and tinted
-- warm gold 1, 0.84, 0.50), no rim and no bar. Hover is the same plate, fainter.
local NAV_WARM = { 1, 0.84, 0.50 }
local NAV_LIT_A, NAV_HOVER_A = 0.34, 0.22
local function warmPlate(t, kit, atlas, alpha)
	if not draw(t, kit, atlas) then
		file(t, Theme.Media("white"))
		alpha = alpha * 0.6
	end
	if t.SetDesaturated then t:SetDesaturated(true) end
	t:SetBlendMode("BLEND")
	t:SetVertexColor(NAV_WARM[1], NAV_WARM[2], NAV_WARM[3], alpha)
end
local function navLit(r, key, inset)
	local kit = Theme.Kit() or Theme.KITS.citadel
	for _, k in ipairs({ "Box", "Bar", "Host" }) do hideKey(r, key .. k) end
	local fillT = tex(r, key .. "Fill", "BACKGROUND", -3)
	fillT:ClearAllPoints()
	fillT:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
	fillT:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
	warmPlate(fillT, kit, kit.navLit or "Options_List_Active", NAV_LIT_A)
	fillT:Show()
	return true
end
local function navUnlit(r, key)
	for _, k in ipairs({ "Host", "Box", "Fill", "Bar" }) do hideKey(r, key .. k) end
end

function Theme.KitNavPlate(r, shown, inset)
	hideKey(r, "navLit")
	hideKey(r, "navLitEdge")
	hideKey(r, "navLitHover")
	if not shown then
		navUnlit(r, "navLit")
		return false
	end
	return navLit(r, "navLit", inset)
end

function Theme.KitRowLit(r, shown, key, inset)
	key = key or "rowLit"
	local kit = Theme.Kit()
	hideKey(r, key .. "Edge")
	hideKey(r, key .. "Hover")
	hideKey(r, key .. "Host")
	if not kit then
		hideKey(r, key)
		return false
	end
	if key == "navLit" and kit.navHover then
		local hv = tex(r, key .. "Hover", "HIGHLIGHT", 0)
		hv:ClearAllPoints()
		if kit.navPlate then
			-- Hover: the warm plate across the whole row, fainter than the open page's
			warmPlate(hv, kit, kit.navHover, NAV_HOVER_A)
			hv:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
			hv:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
		else
			draw(hv, kit, kit.navHover)
			hv:SetBlendMode("ADD")
			hv:SetPoint("LEFT", r, "LEFT", inset or 4, 0)
			hv:SetPoint("RIGHT", r, "RIGHT", -(inset or 4), 0)
			hv:SetHeight(24)
		end
	end
	if not shown then
		hideKey(r, key)
		if key == "navLit" then navUnlit(r, key) end
		return false
	end
	if key == "navLit" and kit.navPlate then
		hideKey(r, key)
		return navLit(r, key, inset)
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
	if key == "rowLit" then
		-- inside the row's inset (the content's padding): never past the window's edges
		t:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
		t:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
		file(t, Theme.Media("white"))
		t:SetBlendMode("BLEND")
		t:SetVertexColor(1, 0.82, 0, 0.07)
		return true
	end
	t:SetPoint("TOPLEFT", r, "TOPLEFT", inset or 4, 0)
	t:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(inset or 4), 0)
	if kit.source == "retail" then
		file(t, Theme.Media("white"))
		if t.SetGradient and CreateColor then
			t:SetGradient("HORIZONTAL", CreateColor(1, 0.82, 0, 0.2), CreateColor(1, 0.82, 0, 0))
		else
			t:SetVertexColor(1, 0.82, 0, 0.12)
		end
		local e = tex(r, key .. "Edge", "BORDER", 0)
		file(e, Theme.Media("white"))
		e:SetVertexColor(1, 0.82, 0, 1)
		e:ClearAllPoints()
		e:SetPoint("TOPLEFT", t, "TOPLEFT")
		e:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT")
		e:SetWidth(2)
		return true
	end
	draw(t, kit, (key == "navLit" and kit.navLit) or kit.rowLit)
	if kit.source == "file" then t:SetBlendMode("ADD") end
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
	if not (kit and kit.headerBar and shown) then
		hideKey(f, "strip")
		return false
	end
	local t = tex(f, "strip", "BACKGROUND", -6)
	draw(t, kit, kit.headerBar)
	t:SetAllPoints(f)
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
	for _, key in ipairs({ "statusFrame", "statusEdge", "statusArt", "statusNine", "statusFill" }) do hideKey(b, key) end
	local own = b:GetStatusBarTexture()
	if own then own:SetAlpha(1) end
	local k = store(b)
	k.fillKit = nil
	if not kit then return false end
	local fill = own
	if kit.source == "atlas" then
		if own then own:SetAlpha(0) end
		draw(b.Bg, kit, kit.status.bg)
		-- the track in grey under the blue fill (the game's two blues read as one)
		if b.Bg.SetDesaturated then b.Bg:SetDesaturated(true) end
		b.Bg:SetVertexColor(0.4, 0.4, 0.4, 1)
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
		fill:SetVertexColor(1, 0.67, 0, 1)
		draw(b.Bg, kit, kit.status.bg)
		local e = tex(b, "statusEdge", "OVERLAY", 6)
		draw(e, kit, kit.status.edge)
		e:ClearAllPoints()
		e:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
		e:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
	else
		b:SetStatusBarTexture(CLASSIC.statusFill[1])
		fill = b:GetStatusBarTexture()
		fill:SetTexCoord(0, 1, 0, 1)
		fill:SetVertexColor(0, 0.8, 0, 1)
		file(b.Bg, Theme.Media("white"))
		b.Bg:SetVertexColor(0, 0, 0, 0.5)
		local o = child(b, "statusFrame", 2)
		o:EnableMouse(false)
		o:SetAllPoints(b)
		local parts = nineOf(b, "statusNine", kit, "castbar", 32 / 224, 12 / 32, 19, 7, o, { 10, 7, 10, 7 }, "ARTWORK", 0, true)
		parts[5]:Hide()
	end
	if b.psBorder then for i = 1, 4 do b.psBorder[i]:Hide() end end
	return true
end
