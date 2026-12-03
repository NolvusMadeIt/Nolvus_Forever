


























































































local ADDON, ns = (...), NolvusQuests
local type, pairs, ipairs, tonumber, pcall = type, pairs, ipairs, tonumber, pcall
local sqrt, atan2, sin, cos, abs, max, pi, ceil = math.sqrt, math.atan2, math.sin, math.cos, math.abs, math.max, math.pi, math.ceil
local floor, min = math.floor, math.min

local Pins = {}
ns.Pins = Pins
local L = ns.L

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\Nav\\"
local MAP_MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\Map\\"




local MEDAL_SCALE, GLYPH_FRAME, GLOW_SCALE = 1.4, 27 / 24, 2.3
local RING_PAD, RING2_PAD = 5, 11
local EDGE_W, EDGE_H = 0.42, 0.3
local FOCUS_SCALE, DIM_ALPHA = 1.3, 0.6
local BADGE_H = 14
local CORNER_PX = 16
local AREA_ALPHA = 0.32


local HULL_FILL, HULL_RIM, HULL_RIM_WIDTH = 0.2, 0.7, 1.5
local WHITE = "Interface\\Buttons\\WHITE8X8"
local WORLD_SIZE, MINIMAP_SIZE = 16, 14








local PIN_ZOOM = {
	world = { wide = 0.7, close = 0.9, max = 28, hit = 20 },
	minimap = { wide = 0.7, close = 1, max = 24, hit = 14 },
}





local ARROW_R, ARROW_FADE = 9, 0.3
local WATCH_INTERVAL = 0.1
local IDLE_AFTER = 0.3
local MINIMAP_REACH = 1.0
local CELL = 500



local OUTDOOR = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 }
local INDOOR = { [0] = 300, 240, 180, 120, 80, 50 }


local TRAIL = {
	PERIOD = 1.5,
	INTERVAL = 1 / 20,
	STILL = 0.5,
	ALPHA = 0.85,
	MM_SPACING = 40, MM_DOT = 5, MM_CAP = 40,
	WORLD_DIVS = 60, WORLD_MIN_SPACING = 15,
	WORLD_DOT = 6, WORLD_CAP = 300,
}

















local look = { worldSize = 1, worldAlpha = 1, mmAlpha = 1, arrowFade = true, areaAlpha = AREA_ALPHA, areaK = 1, dotSize = 1, dotAlpha = TRAIL.ALPHA,
	badge = 1, pulse = 0.9, fillTex = MEDIA .. "pin-fill", rimTex = MEDIA .. "pin" }
Pins.look = look
ns.RegisterDefaults("nav", { worldIconSize = 1, worldPinAlpha = 1, minimapPinAlpha = 1, minimapArrowFade = true,
	areaAlpha = AREA_ALPHA, areaColor = false, medalColor = false, pinBacking = false, trailDotSize = 1, trailDotAlpha = TRAIL.ALPHA,
	badgeSize = 1, pulseSeconds = 0.9 })
Pins.LOOK_KEYS = {
	["nav.worldIconSize"] = true, ["nav.worldPinAlpha"] = true, ["nav.minimapPinAlpha"] = true, ["nav.minimapArrowFade"] = true,
	["nav.areaAlpha"] = true, ["nav.areaColor"] = true, ["nav.medalColor"] = true, ["nav.pinBacking"] = true,
	["nav.trailDotSize"] = true, ["nav.trailDotAlpha"] = true, ["nav.badgeSize"] = true, ["nav.pulseSeconds"] = true,
}
function Pins.ReadLook()
	local get = ns.Get
	look.worldSize = tonumber(get("nav.worldIconSize")) or 1
	look.worldAlpha = tonumber(get("nav.worldPinAlpha")) or 1
	look.mmAlpha = tonumber(get("nav.minimapPinAlpha")) or 1
	look.arrowFade = get("nav.minimapArrowFade") ~= false
	look.areaAlpha = tonumber(get("nav.areaAlpha")) or AREA_ALPHA
	look.areaK = look.areaAlpha / AREA_ALPHA
	local c = get("nav.areaColor")
	look.areaColor = type(c) == "table" and c or nil
	c = get("nav.medalColor")
	look.medal = type(c) == "table" and c or nil
	c = get("nav.pinBacking")
	look.backing = type(c) == "table" and c or nil
	look.dotSize = tonumber(get("nav.trailDotSize")) or 1
	look.dotAlpha = tonumber(get("nav.trailDotAlpha")) or TRAIL.ALPHA
	look.badge = tonumber(get("nav.badgeSize")) or 1
	look.pulse = tonumber(get("nav.pulseSeconds")) or 0.9
end




function Pins.AreaColor(p, hull)
	local r, g, b, a = Pins.PinColor(p)
	local own = look.areaColor
	if own then r, g, b = own[1] or 1, own[2] or 1, own[3] or 1 end
	if hull then return r, g, b, a * look.areaK end
	return r, g, b, a * look.areaAlpha
end





local layers = {}
local order = {}
local hidden = {}

local refreshWorld, refreshMinimap
local drawTrailWorld, updateTrailDriver

local function resolveLayer(layer)
	local C = ns.Compat
	local pins = layer.pins
	local wc, wxs, wys, reach = layer.c, layer.wx, layer.wy, layer.reach
	local unresolved = 0


	local byC, grid = {}, {}
	local floor = math.floor
	for i = 1, #pins do
		local p = pins[i]
		local c, wx, wy = p.c, p.wx, p.wy
		if not (c and wx and wy) then
			c, wx, wy = nil, nil, nil
			if C and C.MapToWorld and p.map and p.x and p.y then c, wx, wy = C.MapToWorld(p.map, p.x, p.y, p.f) end
		end
		wc[i], wxs[i], wys[i] = c or false, wx or 0, wy or 0

		local r = tonumber(p.area) or 0
		local hull = p.hull
		if c and type(hull) == "table" then
			for k = 1, #hull - 1, 2 do
				local dx, dy = hull[k] - wx, hull[k + 1] - wy
				local d = sqrt(dx * dx + dy * dy)
				if d > r then r = d end
			end
		end
		reach[i] = r
		if c then
			local list = byC[c]
			if not list then
				list = {}
				byC[c] = list
			end
			list[#list + 1] = i
			local gc = grid[c]
			if not gc then
				gc = {}
				grid[c] = gc
			end
			local gx, gy = floor(wx / CELL), floor(wy / CELL)
			local col = gc[gx]
			if not col then
				col = {}
				gc[gx] = col
			end
			local cell = col[gy]
			if not cell then
				cell = {}
				col[gy] = cell
			end
			cell[#cell + 1] = i
		else
			unresolved = unresolved + 1
		end
	end
	layer.byC, layer.grid = byC, grid
	layer.resolved = C ~= nil and C.MapToWorld ~= nil
	layer.unresolved = unresolved


	local maxArea = 0
	if layer.minimapAreas then
		for i = 1, #pins do
			if reach[i] > maxArea then maxArea = reach[i] end
		end
	end
	layer.maxArea = maxArea
end

function Pins.SetLayer(name, pins, opts)
	if type(name) ~= "string" then return end
	opts = type(opts) == "table" and opts or {}
	local layer = layers[name]
	if not layer then
		layer = { name = name }
		layers[name] = layer
		order[#order + 1] = name
	end
	layer.pins = type(pins) == "table" and pins or {}
	layer.world = opts.world ~= false
	layer.dense = opts.dense == true
	layer.minMapType = tonumber(opts.minMapType)

	if layer.dense and not (layer.minMapType and layer.minMapType >= 3) then layer.minMapType = 3 end
	layer.worldLayout = type(opts.worldLayout) == "function" and opts.worldLayout or nil
	layer.summary = type(opts.summary) == "string" and opts.summary ~= "" and opts.summary or nil
	layer.minimap = opts.minimap ~= false
	layer.edge = opts.edge == true
	layer.scale = tonumber(opts.scale) or 1
	layer.minimapAreas = opts.minimapAreas == true
	layer.c, layer.wx, layer.wy, layer.reach = {}, {}, {}, {}
	resolveLayer(layer)
	layer.version = (layer.version or 0) + 1
	refreshWorld()
	refreshMinimap(true)
end

function Pins.ClearLayer(name)
	local layer = layers[name]
	if not layer then return end
	layers[name] = nil
	for i = #order, 1, -1 do
		if order[i] == name then table.remove(order, i) end
	end
	refreshWorld()
	refreshMinimap(true)
end

function Pins.SetLayerVisible(name, visible)
	local now = not visible or nil
	if hidden[name] == now then return end
	hidden[name] = now
	refreshWorld()
	refreshMinimap(true)
end

function Pins.IsLayerVisible(name)
	return layers[name] ~= nil and not hidden[name]
end

function Pins.GetLayer(name)
	local layer = layers[name]
	return layer and layer.pins
end





local function iconPath(icon)
	if type(icon) ~= "string" or icon == "" then return nil end
	local mark = icon:match("^map:(.+)$")
	if mark then return MAP_MEDIA .. "icon-" .. mark, true end
	if icon:find("[\\/]") then return icon end
	local T = ns.Theme
	if type(T) == "table" and type(T.Media) == "function" then
		local ok, path = pcall(T.Media, icon)
		if ok and type(path) == "string" then return path end
	end
	return MEDIA .. icon
end





function Pins.ReadSkin()
	local T = ns.Theme
	local token = type(T) == "table" and T.SkinToken
	local media = type(T) == "table" and T.SkinMedia
	local r, g, b
	if token then r, g, b = token("pinRing") end
	look.skinRim = r and { r, g, b } or nil
	r, g, b = nil, nil, nil
	if token then r, g, b = token("pinFill") end
	look.skinFill = r and { r, g, b } or nil
	look.fillTex = media and media("pinFill") or (MEDIA .. "pin-fill")
	look.rimTex = media and media("pinRim") or (MEDIA .. "pin")
end

local function pinColor(p)
	local c = p.color
	if type(c) == "table" then return c[1] or c.r or 1, c[2] or c.g or 1, c[3] or c.b or 1, c[4] or c.a or 1 end
	local f = look.skinFill
	if f then return f[1], f[2], f[3], 1 end
	local T = ns.Theme
	if type(T) == "table" and type(T.Accent) == "function" then
		local ok, r, g, b = pcall(T.Accent)
		if ok and type(r) == "number" then return r, g, b, 1 end
	end
	return 0.902, 0.729, 0.4, 1
end
Pins.PinColor = pinColor





function Pins.SkinHook(f, kind)
	local T = ns.Theme
	if not (T and T.SkinHooks and T.SkinHooks("pin")) then return end
	local p = f.psSkinParts
	if not p then
		p = { icon = f.icon, fill = f.fill, rim = f.ring, backdrop = f.back, ring = f.mark, glow = f.glow, edge = f.edge,
			text = f.text, medallion = f.medal, dashed = f.ring2 }
		f.psSkinParts = p
	end
	T.SkinHook("pin", f, p, kind)
end





local BACKDROP_ALPHA, BACKDROP_SCALE = 0.55, 1.2

local function backdropColor()
	local own = look.backing
	if own then return own[1] or 0, own[2] or 0, own[3] or 0 end
	local T = ns.Theme
	if type(T) == "table" and type(T.Color) == "function" then
		local ok, r, g, b = pcall(T.Color, "scrim")
		if ok and type(r) == "number" then return r, g, b end
	end
	return 0.04, 0.05, 0.08
end

local BADGE_COORDS = { { 0, 0.25 }, { 0.25, 0.75 }, { 0.75, 1 } }
local function badgeSlices(f, sublevel)
	local slices = {}
	for i, c in ipairs(BADGE_COORDS) do
		local t = f:CreateTexture(nil, "OVERLAY", nil, sublevel)
		t:SetTexture(MAP_MEDIA .. "badge")
		t:SetTexCoord(c[1], c[2], 0, 1)
		slices[i] = t
	end
	return slices
end



local function placeSlices(f, slices, x, y, w, h)
	local l, m, r = slices[1], slices[2], slices[3]
	l:ClearAllPoints()
	l:SetPoint("TOPLEFT", f, "CENTER", x, y)
	l:SetSize(h / 2, h)
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", l, "TOPRIGHT")
	m:SetSize(max(w - h, 0.01), h)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", m, "TOPRIGHT")
	r:SetSize(h / 2, h)
end

local function showBadge(f, on)
	local b = f.badge
	for i = 1, 3 do
		b.rim[i]:SetShown(on)
		b.fill[i]:SetShown(on)
	end
	b.text:SetShown(on)
end

local function buildLook(f)
	f.glow = f:CreateTexture(nil, "BACKGROUND")
	f.glow:SetTexture(MEDIA .. "glow")
	f.glow:SetPoint("CENTER")
	f.glow:SetBlendMode("ADD")
	f.back = f:CreateTexture(nil, "BORDER")
	f.back:SetTexture(MEDIA .. "pin-fill")
	f.back:SetPoint("CENTER")
	f.fill = f:CreateTexture(nil, "ARTWORK")
	f.fill:SetTexture(MEDIA .. "pin-fill")
	f.fill:SetAllPoints()
	f.ring = f:CreateTexture(nil, "OVERLAY")
	f.ring:SetTexture(MEDIA .. "pin")
	f.ring:SetAllPoints()
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetAllPoints()
	f.mark = f:CreateTexture(nil, "OVERLAY")
	f.mark:SetTexture(MEDIA .. "ring")
	f.mark:SetPoint("CENTER")
	f.edge = f:CreateTexture(nil, "OVERLAY", nil, 1)
	f.edge:SetTexture(MEDIA .. "edge")
	f.edge:SetPoint("CENTER")
	f.edge:Hide()
	f.text = f:CreateFontString(nil, "OVERLAY")
	f.text:SetPoint("CENTER", 0, 0)
	f.text:Hide()

	f.corner = f:CreateTexture(nil, "OVERLAY", nil, 2)
	f.corner:SetPoint("CENTER", f, "TOPRIGHT", -2, -2)
	f.corner:Hide()

	f.medal = f:CreateTexture(nil, "BORDER")
	f.medal:SetPoint("CENTER")
	f.ring2 = f:CreateTexture(nil, "OVERLAY")
	f.ring2:SetTexture(MAP_MEDIA .. "ring-dashed")
	f.ring2:SetPoint("CENTER")



	f.badge = { rim = badgeSlices(f, 2), fill = badgeSlices(f, 3), text = f:CreateFontString(nil, "OVERLAY") }
	if f.badge.text.SetDrawLayer then f.badge.text:SetDrawLayer("OVERLAY", 4) end
	showBadge(f, false)
end
Pins.BuildLook = buildLook
Pins.IconPath = iconPath




Pins.PULSE = { from = 1, to = 0.25 }
function Pins.Pulse(f, on)
	local ag = f.pulse
	local A = ns.Anim
	if on and not (A and A.Reduced and A.Reduced()) then
		if not ag then
			if not f.glow.CreateAnimationGroup then return end
			ag = f.glow:CreateAnimationGroup()
			ag:SetLooping("BOUNCE")
			local a = ag:CreateAnimation("Alpha")
			a:SetFromAlpha(Pins.PULSE.from)
			a:SetToAlpha(Pins.PULSE.to)
			f.pulse, f.pulseAnim = ag, a
		end

		if f.pulseSeconds ~= look.pulse then
			f.pulseSeconds = look.pulse
			f.pulseAnim:SetDuration(look.pulse)
			if ag:IsPlaying() then ag:Stop() end
		end
		if not ag:IsPlaying() then ag:Play() end
		f.pulsing = true
	elseif ag then
		if ag:IsPlaying() then ag:Stop() end
		f.pulsing = nil
	end
end





ns.RegisterDefaults("nav", { mapIcons = "skin", minimapIconSize = 1 })
local MEDALS = {
	nolvusquests = MAP_MEDIA .. "medallion-nolvusquests", halo = MAP_MEDIA .. "medallion-halo", hearth = MAP_MEDIA .. "medallion-hearth",
}
function Pins.IconPack(v)
	if v == nil then v = ns.Get and ns.Get("nav.mapIcons") end
	if MEDALS[v] or v == "bare" then return v end
	local T = ns.Theme

	local own = type(T) == "table" and T.SkinMapIcons and T.SkinMapIcons()
	if own and MEDALS[own] then return own end
	local key = type(T) == "table" and type(T.SkinKey) == "function" and T.SkinKey() or "nolvusquests"
	return MEDALS[key] and key or "hearth"
end




function Pins.MedalPath(pack)
	local resolved = Pins.IconPack(pack)
	if resolved == "bare" then return nil end
	local T = ns.Theme
	local art = not MEDALS[pack] and T and T.SkinMedia and T.SkinMedia("medallion") or nil
	if type(art) == "string" then return art, tonumber(T.SkinMedia("medallionScale")) or 1 end
	return MEDALS[resolved], 1
end

local function themeColor(name, r, g, b)
	local T = ns.Theme
	if type(T) == "table" and type(T.Color) == "function" then
		local ok, cr, cg, cb = pcall(T.Color, name)
		if ok and type(cr) == "number" then return cr, cg, cb end
	end
	return r, g, b
end

local function rgba(c)
	return c[1] or c.r or 1, c[2] or c.g or 1, c[3] or c.b or 1, c[4] or c.a or 1
end




local function applyBadge(f, text, medal, a)
	local b = f.badge
	if text == nil then
		showBadge(f, false)
		return
	end
	local r, g, bl = themeColor("accent", 0.902, 0.729, 0.4)
	for i = 1, 3 do
		b.fill[i]:SetVertexColor(r, g, bl, a)
		b.rim[i]:SetVertexColor(0, 0, 0, a)
	end
	local T, k = ns.Theme, look.badge
	local h = BADGE_H * k
	if T and T.SetFace then
		T.SetFace(b.text, (T.FontSpec("body")), 9 * k, "")
	elseif not b.text:GetFont() then
		b.text:SetFontObject("GameFontNormalSmall")
	end
	b.text:SetText(tostring(text))
	b.text:SetTextColor(themeColor("onAccent", 0.04, 0.05, 0.08))
	b.text:SetAlpha(a)
	local w = max(h, ceil((b.text:GetStringWidth() or 0) + 7 * k))
	local x, y = medal * 0.22 - h / 2, medal / 2 + 2
	placeSlices(f, b.fill, x, y, w, h)
	placeSlices(f, b.rim, x - 1.5, y + 1.5, w + 3, h + 3)
	b.text:ClearAllPoints()
	b.text:SetPoint("CENTER", f, "CENTER", x + w / 2, y - h / 2 + 0.5)
	showBadge(f, true)
end



local function skinDisc()
	local T = ns.Theme
	return type(T) == "table" and type(T.SkinKey) == "function" and T.SkinKey() ~= "nolvusquests"
end



local function showParts(f, p, clamped)
	if f.mapMark then

		f.fill:Hide()
		f.ring:Hide()
		f.back:Hide()
		f.icon:Show()
		f.medal:SetShown(not f.bare)
		f.mark:SetShown(not clamped and f.ringOn and true or false)
		f.ring2:SetShown(not clamped and type(p.ring2) == "table")
		f.glow:SetShown(not clamped and p.glow and true or false)
		showBadge(f, not clamped and p.badge ~= nil)
		if f.corner then f.corner:Hide() end
		f.edge:SetShown(clamped and true or false)
		f.text:Hide()
		if p.pulse or f.pulsing then Pins.Pulse(f, not clamped and p.glow and p.pulse) end
		return
	end
	local icon = f.hasIcon
	f.fill:SetShown(not clamped and not icon)
	f.ring:SetShown(not clamped and not icon)
	f.icon:SetShown(not clamped and icon)
	f.back:SetShown(not clamped and icon and (p.backdrop or skinDisc()) and true or false)
	f.mark:SetShown(not clamped and type(p.ring) == "table")
	f.glow:SetShown(not clamped and p.glow and true or false)
	f.edge:SetShown(clamped and true or false)
	f.text:SetShown(not clamped and p.text ~= nil)
	if f.corner then f.corner:SetShown(not clamped and type(p.corner) == "table" and p.corner.tex ~= nil) end
	if p.pulse or f.pulsing then Pins.Pulse(f, not clamped and p.glow and p.pulse) end
end



local function applyMark(f, p, size, path)
	if p.state == "focus" then size = size * FOCUS_SCALE end
	f:SetSize(size, size)
	local r, g, b, a = pinColor(p)
	if p.state == "dim" then a = a * DIM_ALPHA end
	f.mapMark, f.hasIcon = true, true
	f.icon:ClearAllPoints()
	f.icon:SetPoint("CENTER")
	f.icon:SetSize(size * GLYPH_FRAME, size * GLYPH_FRAME)
	f.icon:SetTexture(path)
	f.icon:SetVertexColor(r, g, b, a)
	local medal = tonumber(p.medalSize) or (2 * floor(size * MEDAL_SCALE / 2 + 0.5))
	local pack = Pins.IconPack()
	f.bare = p.medal == false or pack == "bare"
	if p.medal == false then medal = size end
	f.medalPx, f.sizePx, f.footPx = medal, size, medal



	local T = ns.Theme
	local skinArt = not MEDALS[ns.Get("nav.mapIcons")] and T and T.SkinMedia and T.SkinMedia("medallion") or nil
	local art = type(skinArt) == "string" and skinArt or MEDALS[pack] or MEDALS.nolvusquests
	if T and T.SetArt then T.SetArt(f.medal, art) else f.medal:SetTexture(art) end
	local k = art == skinArt and tonumber(T.SkinMedia("medallionScale")) or 1
	f.medal:SetSize(medal * k, medal * k)
	local tint = look.medal or look.skinRim
	if tint then f.medal:SetVertexColor(tint[1] or 1, tint[2] or 1, tint[3] or 1, a) else f.medal:SetVertexColor(1, 1, 1, a) end
	local ring = type(p.ring) == "table" and p.ring or nil
	if p.state == "focus" and not ring then ring = { themeColor("accent", 0.902, 0.729, 0.4) } end
	f.ringOn = ring ~= nil
	f.mark:SetTexture(MAP_MEDIA .. "ring")
	if ring then
		local rr, rg, rb, ra = rgba(ring)
		f.mark:SetSize(medal + RING_PAD, medal + RING_PAD)
		f.mark:SetVertexColor(rr, rg, rb, ra * a)
	end
	if type(p.ring2) == "table" then
		local rr, rg, rb, ra = rgba(p.ring2)
		f.ring2:SetSize(medal + RING2_PAD, medal + RING2_PAD)
		f.ring2:SetVertexColor(rr, rg, rb, ra * a)
	end
	f.glow:SetTexture(MAP_MEDIA .. "glow")
	f.glow:SetBlendMode("BLEND")
	if p.glow then
		f.glow:SetSize(medal * GLOW_SCALE, medal * GLOW_SCALE)
		f.glow:SetVertexColor(r, g, b, a)
	end
	applyBadge(f, p.badge, medal, a)
	f.edge:SetTexture(MAP_MEDIA .. "edge")

	f.edge:SetSize(medal * EDGE_W, medal * EDGE_W)
	f.edge:SetVertexColor(r, g, b, a)
	f.edgeReach = medal / 2 + medal * EDGE_H / 2 - 0.5
	f.clamped = nil
	showParts(f, p, false)
	Pins.SkinHook(f, "mark")
end




local function applyLook(f, p, size)
	f.grow = tonumber(p.grow) or 1
	local path, mark = iconPath(p.icon)
	if mark then return applyMark(f, p, size, path) end
	if f.mapMark then

		f.mapMark, f.ringOn, f.edgeReach = nil, nil, nil
		f.icon:ClearAllPoints()
		f.icon:SetAllPoints()
		f.medal:Hide()
		f.ring2:Hide()
		showBadge(f, false)
		if f.corner then f.corner:Hide() end
		f.mark:SetTexture(MEDIA .. "ring")
		f.glow:SetTexture(MEDIA .. "glow")
		f.glow:SetBlendMode("ADD")
		f.edge:SetTexture(MEDIA .. "edge")
		f.edge:ClearAllPoints()
		f.edge:SetPoint("CENTER")
	end
	f:SetSize(size, size)
	f.sizePx, f.footPx = size, size
	local r, g, b, a = pinColor(p)

	local fillTex, rimTex = look.fillTex, look.rimTex
	if f.psFillTex ~= fillTex then
		f.psFillTex = fillTex
		f.fill:SetTexture(fillTex)
		f.back:SetTexture(fillTex)
	end
	if f.psRimTex ~= rimTex then
		f.psRimTex = rimTex
		f.ring:SetTexture(rimTex)
	end
	if path then
		f.icon:SetTexture(path)
		f.icon:SetVertexColor(r, g, b, a)
		f.hasIcon = true
	else
		f.fill:SetVertexColor(r, g, b, a)
		local rim = type(p.rimColor) == "table" and p.rimColor or look.medal or look.skinRim
		if rim then f.ring:SetVertexColor(rim[1] or 1, rim[2] or 1, rim[3] or 1, a) else f.ring:SetVertexColor(1, 1, 1, a) end
		f.hasIcon = false
	end
	local disc = size * BACKDROP_SCALE
	if p.backdrop or (path and skinDisc()) then
		local br, bg, bb = backdropColor()
		f.back:SetSize(disc, disc)
		f.footPx = disc
		f.back:SetVertexColor(br, bg, bb, BACKDROP_ALPHA * a)
	end
	local ring = p.ring
	if type(ring) == "table" then
		f.mark:SetSize(disc, disc)
		f.mark:SetVertexColor(ring[1] or ring.r or 1, ring[2] or ring.g or 1, ring[3] or ring.b or 1, ring[4] or ring.a or 1)
	end
	if p.glow then
		f.glow:SetSize(size * 1.8, size * 1.8)
		f.glow:SetVertexColor(r, g, b, 0.5)
	end
	f.edge:SetSize(size, size)
	f.edge:SetVertexColor(r, g, b, a)
	f.clamped = nil
	if p.text then
		local T, height = ns.Theme, math.max(8, size * 0.6) * (tonumber(p.textScale) or 1)
		local outline = p.textOutline or "OUTLINE"
		if T and T.SetFace then
			T.SetFace(f.text, (T.FontSpec("number")), height, outline)
		else
			f.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", height, outline)
		end
		f.text:SetText(p.text)
		local tc = p.textColor
		if type(tc) == "table" then f.text:SetTextColor(tc[1] or 1, tc[2] or 1, tc[3] or 1, a) else f.text:SetTextColor(1, 1, 1, a) end
	end
	local corner = p.corner
	if f.corner and type(corner) == "table" and corner.tex then
		local c = corner.color or {}
		f.corner:SetTexture(corner.tex)
		f.corner:SetSize(CORNER_PX, CORNER_PX)
		f.corner:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, a)
	end
	showParts(f, p, false)
	Pins.SkinHook(f, "pin")
end
Pins.ApplyLook = applyLook



local function setHit(f, hit)
	local inset = (f.sizePx - max(hit, f.footPx)) / 2
	if inset > 0 then inset = 0 end
	if inset ~= f.hitInset then
		f.hitInset = inset
		f:SetHitRectInsets(inset, inset, inset, inset)
	end
end




function Pins.WorldPinSize(p, layerScale)
	return (tonumber(p.size) or WORLD_SIZE) * (layerScale or 1) * look.worldSize
end




function Pins.WorldScale(f, zoom)
	local z = PIN_ZOOM.world
	local k = z.wide + (z.close - z.wide) * (zoom or 0)
	local most = z.max * look.worldSize * (f.grow or 1)
	if f.footPx * k > most then k = most / f.footPx end
	return k
end




function Pins.MinimapPinSize(p, layerScale, zoomK, sizeK)
	local scale = (layerScale or 1) * zoomK * sizeK
	local size = (tonumber(p.minimapSize) or tonumber(p.size) or MINIMAP_SIZE) * scale
	local cap = PIN_ZOOM.minimap.max / MEDAL_SCALE * sizeK * (tonumber(p.minimapGrow) or tonumber(p.grow) or 1)
	if p.state == "focus" then cap = cap / FOCUS_SCALE end
	if size > cap then size = cap end
	return size
end

local function showTooltip(owner, p)
	local tip = p and p.tooltip
	if not tip then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if type(tip) == "function" then
		ns.SafeCall(tip, GameTooltip)
	else
		GameTooltip:SetText(tostring(tip))
	end
	if ns.Theme then ns.Theme.TipDots(GameTooltip) end
	GameTooltip:Show()
end

local function click(p, button, owner)
	if p and type(p.onClick) == "function" then ns.SafeCall(p.onClick, button, owner) end
end











local hx, hy, inX, inY = {}, {}, {}, {}
local HULL_EPSILON = 0.01

local function hullTexture(parent)
	local t = parent:CreateTexture(nil, "BACKGROUND")
	t:SetTexture(WHITE)


	if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
	if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
	return t
end



local function bend(t, hw, hh, ax, ay, bx, by, cx, cy, dx, dy)
	t:SetVertexOffset(1, ax + hw, ay - hh)
	t:SetVertexOffset(3, bx - hw, by - hh)
	t:SetVertexOffset(4, cx - hw, cy + hh)
	t:SetVertexOffset(2, dx + hw, dy + hh)
end






local function layHull(n, rim, get, r, g, b, a)
	local m = 0
	for i = 1, n do
		local x, y = hx[i], hy[i]
		if m == 0 or abs(x - hx[m]) > HULL_EPSILON or abs(y - hy[m]) > HULL_EPSILON then
			m = m + 1
			hx[m], hy[m] = x, y
		end
	end
	if m > 1 and abs(hx[m] - hx[1]) <= HULL_EPSILON and abs(hy[m] - hy[1]) <= HULL_EPSILON then m = m - 1 end
	n = m
	if n < 3 then return 0, 0, 0, n end
	local area2, hw, hh, mx, my = 0, 0, 0, 0, 0
	for i = 1, n do
		local j = i % n + 1
		area2 = area2 + hx[i] * hy[j] - hx[j] * hy[i]
		hw, hh = max(hw, abs(hx[i])), max(hh, abs(hy[i]))
		mx, my = mx + hx[i] / n, my + hy[i] / n
	end
	if area2 > 0 then
		for i = 1, floor(n / 2) do
			local j = n + 1 - i
			hx[i], hx[j] = hx[j], hx[i]
			hy[i], hy[j] = hy[j], hy[i]
		end
	end


	local inner = math.huge
	for i = 1, n do
		local j = i % n + 1
		local dx, dy = hx[j] - hx[i], hy[j] - hy[i]
		local len = sqrt(dx * dx + dy * dy)
		local nx, ny = -dy / len, dx / len
		inX[i], inY[i] = nx, ny
		local d = (hx[i] - mx) * nx + (hy[i] - my) * ny
		if d < inner then inner = d end
	end
	local w = rim
	if w > inner * 0.4 then w = inner * 0.4 end
	if w < 0 then w = 0 end


	local px, py = inX[n], inY[n]
	for i = 1, n do
		local nx, ny = inX[i], inY[i]
		local k = w / (1 + px * nx + py * ny)
		inX[i], inY[i] = hx[i] - (px + nx) * k, hy[i] - (py + ny) * k
		px, py = nx, ny
	end
	local used = 0
	for k = 2, n - 1, 2 do
		local k2 = k + 2 > n and n or k + 2
		used = used + 1
		local t = get(used)
		bend(t, hw, hh, inX[1], inY[1], inX[k], inY[k], inX[k + 1], inY[k + 1], inX[k2], inY[k2])
		t:SetVertexColor(r, g, b, a * HULL_FILL)
	end
	for i = 1, n do
		local j = i % n + 1
		used = used + 1
		local t = get(used)
		bend(t, hw, hh, hx[i], hy[i], hx[j], hy[j], inX[j], inY[j], inX[i], inY[i])
		t:SetVertexColor(r, g, b, a * HULL_RIM)
	end
	return used, hw, hh, n
end


local function outline(out, n)
	for i = 1, n do out[2 * i - 1], out[2 * i] = hx[i], hy[i] end
	for i = #out, 2 * n + 1, -1 do out[i] = nil end
	return out
end








local trail
local trailVersion = 0


local ua, ub, uc, va, vb, vc = 1, 0, 0, 0, 1, 0

local cx0, cy0, cx1, cy1, cr2 = 0, 0, 100, 100, 0
local tx, ty, tr = {}, {}, {}
local dotX, dotY = {}, {}


local function clipEdge(p, q, t0, t1)
	if p == 0 then
		if q < 0 then return nil end
		return t0, t1
	end
	local r = q / p
	if p < 0 then
		if r > t1 then return nil end
		if r > t0 then t0 = r end
	else
		if r < t0 then return nil end
		if r < t1 then t1 = r end
	end
	return t0, t1
end


local function clipRect(ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local t0, t1 = clipEdge(-dx, ax - cx0, 0, 1)
	if t0 then t0, t1 = clipEdge(dx, cx1 - ax, t0, t1) end
	if t0 then t0, t1 = clipEdge(-dy, ay - cy0, t0, t1) end
	if t0 then t0, t1 = clipEdge(dy, cy1 - ay, t0, t1) end
	return t0, t1
end


local function clipCircle(ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	local a = dx * dx + dy * dy
	if a == 0 then return nil end
	local b = ax * dx + ay * dy
	local disc = b * b - a * (ax * ax + ay * ay - cr2)
	if disc <= 0 then return nil end
	local s = sqrt(disc)
	local t0, t1 = (-b - s) / a, (-b + s) / a
	if t0 < 0 then t0 = 0 end
	if t1 > 1 then t1 = 1 end
	if t0 >= t1 then return nil end
	return t0, t1
end






local function runDots(n, spacing, frac, clip, cap, count)
	for i = 1, n - 1 do
		if count >= cap then break end
		local dA = tr[i]
		local len = dA - tr[i + 1]
		if len > 0 then
			local ax, ay, bx, by = tx[i], ty[i], tx[i + 1], ty[i + 1]
			local t0, t1 = 0, 1
			if clip then t0, t1 = clip(ax, ay, bx, by) end
			if t0 then
				local lo, hi = dA - t1 * len, dA - t0 * len
				local k = ceil(hi / spacing - frac) - 1
				local d = (k + frac) * spacing
				while d >= lo and count < cap do
					local t = (dA - d) / len
					count = count + 1
					dotX[count], dotY[count] = ax + (bx - ax) * t, ay + (by - ay) * t
					k = k - 1
					d = (k + frac) * spacing
				end
			end
		end
	end
	return count
end



local function loadRun(run, pc, px, py)
	local wxs, wys, rem = run.wx, run.wy, run.rem
	local n = 0
	if run.live and pc == run.c and px then
		local dx, dy = wxs[1] - px, wys[1] - py
		n = 1
		tx[1], ty[1], tr[1] = ua * px + ub * py + uc, va * px + vb * py + vc, rem[1] + sqrt(dx * dx + dy * dy)
	end
	for i = 1, run.n do
		local wx, wy = wxs[i], wys[i]
		n = n + 1
		tx[n], ty[n], tr[n] = ua * wx + ub * wy + uc, va * wx + vb * wy + vc, rem[i]
	end
	return n
end

local function stillTrail()
	return ns.Get("ui.reduceMotion") and true or false
end



local function trailFrac()
	if stillTrail() then return TRAIL.STILL end
	return (-GetTime() / TRAIL.PERIOD) % 1
end





function Pins.TrailDots(pts, spacing, phase, rect, cap)
	local n = #pts
	if n < 2 then return 0, {} end
	for i = 1, n do tx[i], ty[i] = pts[i][1], pts[i][2] end
	tr[n] = 0
	for i = n - 1, 1, -1 do
		local dx, dy = tx[i + 1] - tx[i], ty[i + 1] - ty[i]
		tr[i] = tr[i + 1] + sqrt(dx * dx + dy * dy)
	end
	if rect then cx0, cy0, cx1, cy1 = rect[1], rect[2], rect[3], rect[4] end
	local count = runDots(n, spacing, phase or 0, rect and clipRect or nil, cap or math.huge, 0)
	local out = {}
	for i = 1, count do out[i] = { dotX[i], dotY[i] } end
	return count, out
end





function Pins.SetTrail(runs, opts)
	opts = type(opts) == "table" and opts or {}
	local list = {}
	local function close(run)
		if not run or run.n < (run.live and 1 or 2) then return end
		local wx, wy, rem = run.wx, run.wy, run.rem
		rem[run.n] = 0
		for i = run.n - 1, 1, -1 do
			local dx, dy = wx[i + 1] - wx[i], wy[i + 1] - wy[i]
			rem[i] = rem[i + 1] + sqrt(dx * dx + dy * dy)
		end
		list[#list + 1] = run
	end
	for _, src in ipairs(type(runs) == "table" and runs or {}) do
		local live, run = src.live and true or false, nil
		for _, p in ipairs(src) do
			local c, wx, wy = p.c, tonumber(p.wx), tonumber(p.wy)
			if c and wx and wy then
				if run and run.c ~= c then
					close(run)
					run, live = nil, false
				end
				if not run then run = { c = c, live = live, n = 0, wx = {}, wy = {}, rem = {} } end
				local n = run.n
				if n == 0 or run.wx[n] ~= wx or run.wy[n] ~= wy then
					n = n + 1
					run.n, run.wx[n], run.wy[n] = n, wx, wy
				end
			end
		end
		close(run)
	end
	local world, minimap = opts.world ~= false, opts.minimap ~= false
	if #list == 0 or not (world or minimap) then
		Pins.ClearTrail()
		return
	end
	trailVersion = trailVersion + 1
	local r, g, b = pinColor(opts)
	trail = { runs = list, world = world, minimap = minimap, r = r, g = g, b = b, version = trailVersion }
	refreshWorld()
	refreshMinimap(true)
end

function Pins.ClearTrail()
	if not trail then return end
	trail = nil
	refreshWorld()
	refreshMinimap(true)
end


function Pins.GetTrail()
	return trail
end





























local world, worlds

do
	local PIN_LEVEL, BLOB_LEVEL = "PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST", "PIN_FRAME_LEVEL_QUEST_BLOB"
	local PIN_ZOOMED = 1.25
	local clickFilters = {}
	function Pins.OnWorldClick(fn) clickFilters[#clickFilters + 1] = fn end


	local omHooked = false
	local function hookOpenMap(OM)
		if omHooked then return end
		omHooked = true
		if type(OM.RegisterCallback) == "function" then
			pcall(OM.RegisterCallback, Pins, "OpenMap_StitchedChanged", function() refreshWorld() end)
		end
		if type(OM.RegisterMenuToggle) == "function" then
			pcall(OM.RegisterMenuToggle, ADDON, {
				id = "trailDots",
				label = L["Nolvus trail dots"],
				section = "Nolvus",
				icon = MEDIA .. "pin-fill",
				get = function() return ns.Get("nav.openmapDots") and true or false end,
				set = function(on) ns.Set("nav.openmapDots", on and true or false) end,
			})
		end
	end
	ns.On("SETTING_CHANGED", function(path)
		if path == "nav.openmapDots" or path == "" or path == "nav" then refreshWorld() end
	end)

	local function newWorld()
	local world = { pins = { n = 0 }, areas = { n = 0 }, hulls = { n = 0 } }

	local wView
	local wDirty = false
	local wPins, wAreas, wHulls = world.pins, world.areas, world.hulls
	local wTrail
	local passPending = false


	local wC, wLeft, wTop, wKx, wKy, wSpacing
	local viewMap, drawTrail





	local function viewRect()
		local v = wView
		local canvas = v.canvas
		local frame = v.clip or canvas.GetParent and canvas:GetParent()
		local w, h = v.width or 0, v.height or 0
		if not frame or w <= 0 or h <= 0 then return 0, 0, 100, 100 end
		local cl, ct, cs = canvas:GetLeft(), canvas:GetTop(), canvas:GetEffectiveScale()
		local fl, ft, fr, fb, fs = frame:GetLeft(), frame:GetTop(), frame:GetRight(), frame:GetBottom(), frame:GetEffectiveScale()
		if not (cl and ct and fl and ft and fr and fb and cs and fs and cs > 0) or fr <= fl or ft <= fb then return 0, 0, 100, 100 end
		local kx, ky = 100 / (w * cs), 100 / (h * cs)
		return (fl * fs - cl * cs) * kx, (ct * cs - ft * fs) * ky, (fr * fs - cl * cs) * kx, (ct * cs - fb * fs) * ky
	end










	world.hullWin = { 0, 0, 100, 100 }


	local function placeAt(f, x, y, s)
		local v = wView
		f:SetScale(s)
		f:ClearAllPoints()
		f:SetPoint("CENTER", v.canvas, "TOPLEFT", v.width * x / 100 / s, -v.height * y / 100 / s)
	end



	local function placePin(f, v)
		local k = Pins.WorldScale(f, v.zoom)
		setHit(f, PIN_ZOOM.world.hit / k)
		local d = f.data
		placeAt(f, d.x, d.y, v:PinScale(k, k))
	end




	local function passRightButton(f)
		if InCombatLockdown and InCombatLockdown() then
			passPending = true
			return
		end
		f:SetPassThroughButtons("RightButton")
		f.passThroughSet = true
	end
	ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
		if not passPending then return end
		passPending = false
		for i = 1, #wPins do
			if not wPins[i].passThroughSet then passRightButton(wPins[i]) end
		end
	end)





















	function world.cursor()
		local v = wView
		local canvas = v and v.canvas
		local w, h = v and v.width or 0, v and v.height or 0
		if not (canvas and w > 0 and h > 0 and GetCursorPosition) then return nil end
		local cl, ct, cs = canvas:GetLeft(), canvas:GetTop(), canvas:GetEffectiveScale()
		if not (cl and ct and cs and cs > 0) then return nil end
		local mx, my = GetCursorPosition()
		return (mx - cl * cs) / (w * cs) * 100, (ct * cs - my) / (h * cs) * 100, mx, my
	end


	function world.areaAt(x, y)
		local w, h = wView.width, wView.height
		for i = 1, wAreas.n or 0 do
			local f = wAreas[i]
			local d = f:IsShown() and f.data
			if d and d.pin and d.pin.onClick then
				local dx, dy, r = (x - d.x) / 100 * w, (y - d.y) / 100 * h, d.dx / 100 * w
				if dx * dx + dy * dy <= r * r then return d.pin end
			end
		end
		for i = 1, wHulls.n or 0 do
			local f = wHulls[i]
			local d = f:IsShown() and f.data
			if d and d.pin and d.pin.onClick and d.n and d.n >= 3 then

				local side, inside = 0, true
				for k = 1, d.n do
					local a, b = k, k % d.n + 1
					local cross = (d.xs[b] - d.xs[a]) * (y - d.ys[a]) - (d.ys[b] - d.ys[a]) * (x - d.xs[a])
					local s = cross > 0 and 1 or cross < 0 and -1 or 0
					if s ~= 0 then
						if side == 0 then side = s elseif s ~= side then inside = false break end
					end
				end
				if inside then return d.pin end
			end
		end
		return nil
	end

	local mousePin, pressedPin, pressedButton
	ns.RegisterEvent("GLOBAL_MOUSE_DOWN", function(_, button)
		if button == "RightButton" then return end
		pressedPin, pressedButton = mousePin, button
		if not mousePin and GetCursorPosition then
			world.downX, world.downY = GetCursorPosition()
		else
			world.downX = nil
		end
	end)
	ns.RegisterEvent("GLOBAL_MOUSE_UP", function(_, button)
		local f = pressedPin
		pressedPin = nil
		if not f then

			local downX, downY = world.downX, world.downY
			world.downX = nil
			if not (downX and button == pressedButton and button == "LeftButton" and wView.frame:IsVisible()) then return end
			local x, y, mx, my = world.cursor()
			if not (x and math.abs(mx - downX) <= 4 and math.abs(my - downY) <= 4) then return end
			local map = wView.map
			local scroll = map and map.ScrollContainer
			if scroll and scroll.IsMouseOver and not scroll:IsMouseOver() then return end
			local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
			for i = 1, #foci do
				local kind = foci[i].GetObjectType and foci[i]:GetObjectType()
				if kind == "Button" or kind == "CheckButton" then return end
			end
			local p = world.areaAt(x, y)
			if p then click(p, button, nil) end
			return
		end
		if not (f == mousePin and button == pressedButton and f:IsVisible()) then return end
		local d = f.data
		for i = 1, #clickFilters do
			if clickFilters[i](d.pin, d.layer, button) then return end
		end
		click(d.pin, button, f)
	end)

	local function worldPin(i)
		local f = wPins[i]
		if f then return f end
		f = ns.CreateFrameUnder("Frame", nil, wView.frame)
		buildLook(f)
		f.data = {}
		f:EnableMouse(true)
		f:SetScript("OnEnter", function(self)
			mousePin = self
			showTooltip(self, self.data.pin)
		end)
		f:SetScript("OnLeave", function(self)
			if mousePin == self then mousePin = nil end
			GameTooltip:Hide()
		end)
		passRightButton(f)
		wPins[i] = f
		return f
	end



	local function worldArea(i)
		local f = wAreas[i]
		if f then return f end
		f = ns.CreateFrameUnder("Frame", nil, wView.frame)
		f.tex = f:CreateTexture(nil, "BACKGROUND")
		f.tex:SetTexture(MEDIA .. "area")
		f.tex:SetAllPoints()
		f.data = {}
		wAreas[i] = f
		return f
	end

	local function layoutArea(f)
		local d = f.data
		local size = d.dx / 50 * wView.width
		f:SetSize(size, size)
		placeAt(f, d.x, d.y, 1)
	end



	local function worldHull(i)
		local f = wHulls[i]
		if f then return f end
		f = ns.CreateFrameUnder("Frame", nil, wView.frame)
		f.texs, f.used, f.outline = {}, 0, {}
		f.get = function(k)
			local t = f.texs[k]
			if not t then
				t = hullTexture(f)
				t:SetAllPoints(f)
				f.texs[k] = t
			end
			t:Show()
			return t
		end
		f.data = { xs = {}, ys = {} }
		wHulls[i] = f
		return f
	end

	local function rimWidth()
		return HULL_RIM_WIDTH / (wView.scale or 1)
	end

	local function layoutHull(f)
		local d, v = f.data, wView
		local w, h = v.width, v.height
		local xs, ys, x, y = d.xs, d.ys, d.x, d.y
		for i = 1, d.n do hx[i], hy[i] = (xs[i] - x) / 100 * w, (y - ys[i]) / 100 * h end
		f.rim = rimWidth()
		local r, g, b, a = Pins.AreaColor(d.pin, true)
		local used, hw, hh, n = layHull(d.n, f.rim, f.get, r, g, b, a)
		for k = used + 1, f.used do f.texs[k]:Hide() end
		f.used = used
		f:SetSize(max(2 * hw, 1), max(2 * hh, 1))
		outline(f.outline, used > 0 and n or 0)
		placeAt(f, x, y, 1)
	end


	local function hideFrom(list, from)
		for i = from, list.n do
			local f = list[i]
			f:Hide()
			if f.pulsing then Pins.Pulse(f, false) end
			f.data.pin, f.data.layer = nil, nil
		end
	end



	local function areaRadius(p, layer, i, x, mapID, C)
		local r = tonumber(p.area)
		local c = layer.c[i]
		if not (r and r > 0 and c and C and C.WorldToMap) then return nil end
		local wx, wy = layer.wx[i], layer.wy[i]
		local x2 = C.WorldToMap(c, wx, wy + r, mapID) or C.WorldToMap(c, wx, wy - r, mapID)
		if not x2 then return nil end
		local dx = abs(x2 - x)
		return dx > 0 and dx or nil
	end




	local sx, sy = {}, {}
	local function hullOn(p, layer, i, count, level)
		local hull, c = p.hull, layer.c[i]
		if not (c and c == wC) then return count end
		local n = 0
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for k = 1, #hull - 1, 2 do
			local x, y = (hull[k + 1] - wLeft) * wKx, (hull[k] - wTop) * wKy
			n = n + 1
			sx[n], sy[n] = x, y
			if x < x0 then x0 = x end
			if x > x1 then x1 = x end
			if y < y0 then y0 = y end
			if y > y1 then y1 = y end
		end
		if n < 3 or x1 < 0 or x0 > 100 or y1 < 0 or y0 > 100 then return count end
		local w = world.hullWin
		w.any = true
		if x1 < w[1] or x0 > w[3] or y1 < w[2] or y0 > w[4] then return count end
		local f = worldHull(count + 1)
		local d = f.data
		local xs, ys = d.xs, d.ys
		for k = 1, n do xs[k], ys[k] = sx[k], sy[k] end
		d.pin, d.layer, d.n = p, layer, n
		d.x, d.y = (layer.wy[i] - wLeft) * wKx, (layer.wx[i] - wTop) * wKy
		f:SetFrameLevel(level)
		layoutHull(f)
		f:Show()
		return count + 1
	end



	local ZONE_TYPE = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
	local function summarized(layer, mapType)
		return layer.summary ~= nil and mapType ~= nil and mapType < ZONE_TYPE
	end



	local function reaches(layer, mapType)
		local min = layer.minMapType
		if not min then return true end
		if mapType then return mapType >= min end
		return layer.dense == true
	end



	function world.drawHulls(mapType)
		local x0, y0, x1, y1 = viewRect()
		local mx, my = (x1 - x0) * 0.5, (y1 - y0) * 0.5
		local w = world.hullWin
		w[1], w[2], w[3], w[4], w.mapType, w.any = x0 - mx, y0 - my, x1 + mx, y1 + my, mapType, false
		local count = 0
		if wC then
			local level = wView:Level(BLOB_LEVEL)
			for _, name in ipairs(order) do
				local layer = layers[name]
				if layer and layer.world and not hidden[name] and not summarized(layer, mapType)
					and reaches(layer, mapType) then
					if not layer.resolved then resolveLayer(layer) end
					local pins = layer.pins
					for i = 1, #pins do
						local p = pins[i]
						if type(p.hull) == "table" then count = hullOn(p, layer, i, count, level) end
					end
				end
			end
		end
		hideFrom(wHulls, count + 1)
		wHulls.n = count
	end



	function world.hullsStale()
		local w = world.hullWin
		if not (w.any and wC) then return false end
		local x0, y0, x1, y1 = viewRect()
		return x0 < w[1] or y0 < w[2] or x1 > w[3] or y1 > w[4] or (x1 - x0) * 4 < w[3] - w[1]
	end


	local queue, qPin, qLayer, qX, qY, qPri = {}, {}, {}, {}, {}, {}
	local function byPriority(a, b)
		if qPri[a] ~= qPri[b] then return qPri[a] < qPri[b] end
		return a < b
	end




	local STACK_AT = {
		[1] = { { 0, 0 } },
		[2] = { { -0.21, 0 }, { 0.21, 0 } },
		[3] = { { 0, 0.2 }, { -0.21, -0.15 }, { 0.21, -0.15 } },
	}
	local function stackLook(f, p)
		if not p.stack then
			for _, t in ipairs(f.stackIcons or {}) do t:Hide() end
			return
		end
		if not f.stackIcons then f.stackIcons = {} end
		f.icon:Hide()
		local n = min(#p.stack, 3)
		local medal = f.medalPx or 30
		local r, g, b, a = pinColor(p)
		for i = 1, 3 do
			local t = f.stackIcons[i]
			if i <= n then
				if not t then t = f:CreateTexture(nil, "ARTWORK", nil, i); f.stackIcons[i] = t end
				local at = STACK_AT[n][i]
				t:SetTexture((iconPath(p.stack[i])))
				t:SetSize(medal * 0.4 * GLYPH_FRAME, medal * 0.4 * GLYPH_FRAME)
				t:SetVertexColor(r, g, b, a)
				t:ClearAllPoints()
				t:SetPoint("CENTER", f, "CENTER", at[1] * medal, at[2] * medal)
				t:Show()
			elseif t then t:Hide() end
		end
	end



	local zoneOfMap = {}
	local function zoneOf(p, x, y, mapID)
		local m = p.map
		if m and C_Map and C_Map.GetMapInfo then
			local z = zoneOfMap[m]
			if z == nil then
				z = false
				local id = m
				for _ = 1, 12 do
					local info = C_Map.GetMapInfo(id)
					if not (info and info.mapType and info.mapType >= ZONE_TYPE) then break end
					z = id
					local parent = info.parentMapID and C_Map.GetMapInfo(info.parentMapID)
					if not (parent and parent.mapType and parent.mapType >= ZONE_TYPE) then break end
					id = info.parentMapID
				end
				zoneOfMap[m] = z
			end
			if z then return z end
		end
		local at = C_Map and C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(mapID, x / 100, y / 100)
		if at and at.mapID and at.mapID ~= mapID and at.mapType and at.mapType >= ZONE_TYPE then return at.mapID end
		return nil
	end



	local SUMMARY_MEDAL = 30
	local SUMMARY_LAYER = { name = "summary", scale = 1 }
	local function summaryPin(g)
		local info = C_Map.GetMapInfo(g.zone)
		local name, zone, lines = info and info.name or "", g.zone, {}
		for i, label in ipairs(g.labels) do lines[i] = label .. ": " .. g.counts[label] end
		return { icon = g.icons[1], stack = #g.icons > 1 and g.icons or nil, badge = g.n, count = g.n, zone = zone,
			size = SUMMARY_MEDAL / 1.4, medalSize = SUMMARY_MEDAL, color = g.color, priority = 1,
			tooltip = function(tip)
				tip:SetText(name)
				for _, l in ipairs(lines) do tip:AddLine(l, 1, 1, 1) end
				tip:AddLine(L["Click to open the zone's map"], 1, 0.82, 0.25)
			end,
			onClick = function(button)
				local map = wView and wView.map
				if button == "LeftButton" and map and map.SetMapID then map:SetMapID(zone) end
			end }
	end


	local function drawWorld()
		wDirty = false
		local v = wView
		local mapID = v.mapID
		local C = ns.Compat
		local n, areas, mapType = 0, 0, nil
		if mapID then
			viewMap(mapID)
			local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
			mapType = info and info.mapType
			local pinLevel, blobLevel = v:Level(PIN_LEVEL), v:Level(BLOB_LEVEL)
			local groups, gOrder = nil, nil
			for _, name in ipairs(order) do
				local layer = layers[name]
				if layer and layer.world and not hidden[name]
					and reaches(layer, mapType) then
					if not layer.resolved then resolveLayer(layer) end
					local pins = layer.pins
					local first = n + 1
					local sum = summarized(layer, mapType)
					for i = 1, #pins do
						local p = pins[i]
						if not (p.areaOnly and (sum or not p.area)) then
							local x, y
							if p.map == mapID and p.x and p.y and not p.f then
								x, y = p.x, p.y
							elseif layer.c[i] and C and C.WorldToMap then
								x, y = C.WorldToMap(layer.c[i], layer.wx[i], layer.wy[i], mapID)
							end
							local zone = sum and x and x >= 0 and x <= 100 and y >= 0 and y <= 100 and zoneOf(p, x, y, mapID)
							if zone then
								groups, gOrder = groups or {}, gOrder or {}
								local g = groups[zone]
								if not g then
									g = { zone = zone, n = 0, x = 0, y = 0, counts = {}, labels = {}, icons = {}, color = p.color }
									groups[zone] = g
									gOrder[#gOrder + 1] = zone
								end
								local label = layer.summary
								g.n, g.x, g.y = g.n + 1, g.x + x, g.y + y
								if not g.counts[label] then
									g.counts[label] = 0
									g.labels[#g.labels + 1] = label
									if #g.icons < 3 and p.icon then g.icons[#g.icons + 1] = p.icon end
								end
								g.counts[label] = g.counts[label] + 1
							elseif x and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
								if not p.areaOnly then
									n = n + 1
									queue[n], qPin[n], qLayer[n], qX[n], qY[n], qPri[n] = n, p, layer, x, y, tonumber(p.priority) or 0
								end
								if p.area and not sum then
									local dx = areaRadius(p, layer, i, x, mapID, C)
									if dx then
										areas = areas + 1
										local f = worldArea(areas)
										local d = f.data
										d.pin, d.layer, d.x, d.y, d.dx = p, layer, x, y, dx
										f.tex:SetVertexColor(Pins.AreaColor(p))
										f:SetFrameLevel(blobLevel)
										layoutArea(f)
										f:Show()
									end
								end
							end
						end
					end
					if layer.worldLayout and not sum then
						local projected = {}
						for i = first, n do projected[#projected + 1] = { pin = qPin[i], x = qX[i], y = qY[i] } end
						local arranged = layer.worldLayout(projected, v)
						for i = first, n do qPin[i], qLayer[i] = nil, nil end
						n = first - 1
						for _, d in ipairs(arranged) do
							n = n + 1
							queue[n], qPin[n], qLayer[n], qX[n], qY[n], qPri[n] = n, d.pin, layer, d.x, d.y, tonumber(d.pin.priority) or 0
						end
					end
				end
			end
			for _, zone in ipairs(gOrder or {}) do
				local g = groups[zone]
				n = n + 1
				queue[n], qPin[n], qLayer[n], qX[n], qY[n], qPri[n] = n, summaryPin(g), SUMMARY_LAYER, g.x / g.n, g.y / g.n, 1
			end
			for i = #queue, n + 1, -1 do queue[i] = nil end
			table.sort(queue, byPriority)
			for k = 1, n do
				local i = queue[k]
				local f = worldPin(k)
				local d = f.data
				d.pin, d.layer, d.x, d.y = qPin[i], qLayer[i], qX[i], qY[i]
				applyLook(f, d.pin, Pins.WorldPinSize(d.pin, d.layer.scale))
				stackLook(f, d.pin)
				f:SetFrameLevel(pinLevel)
				placePin(f, v)
				if f.alphaK ~= look.worldAlpha then
					f.alphaK = look.worldAlpha
					f:SetAlpha(look.worldAlpha)
				end
				f:Show()
			end
			for i = 1, n do qPin[i], qLayer[i] = nil, nil end
		else
			wC = nil
		end
		hideFrom(wPins, n + 1)
		hideFrom(wAreas, areas + 1)
		wPins.n, wAreas.n = n, areas
		world.drawHulls(mapType)
		drawTrail(trailFrac())
		updateTrailDriver()
	end






	local function rescaleWorld()
		for i = 1, wPins.n do placePin(wPins[i], wView) end
		local scale = wView:PinScale(1, PIN_ZOOMED)
		local rim = rimWidth()
		local redraw = world.hullsStale()
		for i = 1, redraw and 0 or wHulls.n do
			local f = wHulls[i]
			if not f.rim or rim > f.rim * 1.25 or rim < f.rim * 0.8 then
				redraw = true
				break
			end
		end
		if redraw then world.drawHulls(world.hullWin.mapType) end
		local t = wTrail
		local size = TRAIL.WORLD_DOT * look.dotSize * scale
		if t and t.size ~= size then
			t.size = size
			local dots = t.dots
			for i = 1, t.n do dots[i]:SetSize(size, size) end
			for i = t.n + 1, #dots do dots[i].styled = nil end
		end
	end

	function world.dotsShown()
		return wTrail ~= nil and wTrail.n > 0 and wView ~= nil and wView.shown
	end










	local CURSOR_REACH, CURSOR_INTERVAL = 12, 0.05
	local hovered, hoveredPin, cursorAcc, padDown = nil, nil, 0, false

	local function unhover()
		if hovered and GameTooltip:GetOwner() == hovered then GameTooltip:Hide() end
		hovered, hoveredPin = nil, nil
	end




	local function pinAt(cx, cy)
		local v = wView
		local canvas = v.canvas
		local left, top = canvas:GetLeft(), canvas:GetTop()
		if not (left and top) then return nil end
		local cs = canvas:GetEffectiveScale()
		local reach = CURSOR_REACH * UIParent:GetEffectiveScale()
		local best, bestD = nil, reach * reach
		for i = 1, wPins.n do
			local f = wPins[i]
			local d = f.data
			if d.pin.tooltip or d.pin.onClick then
				local dx = (left + v.width * d.x / 100) * cs - cx
				local dy = (top - v.height * d.y / 100) * cs - cy
				local dd = dx * dx + dy * dy
				if dd <= bestD then best, bestD = f, dd end
			end
		end
		return best
	end

	local function followGamepadCursor(elapsed)
		if ns.Widgets and ns.Widgets.MenuShown() then
			if hovered then unhover() end

			padDown = true
			return
		end
		local cursor = SoftCursor

		if not (cursor and cursor:IsShown()) or wView.covered then
			if hovered then unhover() end
			padDown = false
			return
		end
		cursorAcc = cursorAcc + elapsed
		if cursorAcc >= CURSOR_INTERVAL or (hovered and not hovered:IsShown()) then
			cursorAcc = 0
			local x, y = cursor:GetCenter()
			local s = cursor:GetEffectiveScale()
			local f = x and pinAt(x * s, y * s)
			local p = f and f.data.pin
			if p ~= hoveredPin or f ~= hovered then
				unhover()
				if f then
					hovered, hoveredPin = f, p
					showTooltip(f, p)
				end
			end
		end
		local down = IsKeyDown and IsKeyDown(GAMEPAD_FACE_BOTTOM or "PAD1") and true or false
		if down and not padDown and hovered then click(hoveredPin, "LeftButton", hovered) end
		padDown = down
	end

	local function onWorldView(_, what, elapsed)
		if what == "tick" then
			if wDirty then drawWorld() else world.followView() end
			followGamepadCursor(elapsed)
		elseif what == "show" or what == "map" or what == "size" then
			drawWorld()
		elseif what == "scale" then
			rescaleWorld()
		elseif what == "hide" then
			unhover()
			padDown = false
			updateTrailDriver()
		end
	end

	function world.install(map)
		if wView then return true end
		local M = ns.MapCanvas
		wView = map and M and M.Watch(map, onWorldView) or nil
		world.view = wView
		world.openMap()
		return wView ~= nil
	end



	function world.refresh()
		if wView and wView.shown then wDirty = true end
	end


	function world.flush()
		if wDirty and wView and wView.shown then drawWorld() end
	end













	local OM_MARGIN = 0.04
	local omOn = false
	local omX0, omY0, omX1, omY1 = 0, 0, 0, 0
	local omRefs = {}
	local omFit = {}


	local function frameOf(C, mapID)
		local c1, top, left = C.MapToWorld(mapID, 0, 0)
		local c2, bottom, right = C.MapToWorld(mapID, 100, 100)
		if not (c1 and c1 == c2 and top ~= bottom and left ~= right) then return nil end
		return { map = mapID, c = c1, left = left, top = top, kx = 100 / (right - left), ky = 100 / (bottom - top) }
	end



	local function refsFor(C, host)
		local refs = omRefs[host]
		if refs then return refs end
		refs = {}
		local own = frameOf(C, host)
		if own then
			refs[own.c] = own
		elseif C_Map and C_Map.GetMapChildrenInfo then
			local ok, kids = pcall(C_Map.GetMapChildrenInfo, host)
			if ok and type(kids) == "table" then
				for _, kid in ipairs(kids) do
					local f = kid and kid.mapID and frameOf(C, kid.mapID)
					if f and not refs[f.c] then refs[f.c] = f end
				end
			end
		end
		omRefs[host] = refs
		return refs
	end



	local function fitFor(OM, C, host, c)
		local byC = omFit[host]
		if not byC then
			byC = {}
			omFit[host] = byC
		end
		local fit = byC[c]
		if fit ~= nil then return fit or nil end
		local ref = refsFor(C, host)[c]
		if not ref then
			byC[c] = false
			return nil
		end
		local ok, u0, v0 = pcall(OM.WorldFromMap, ref.map, 0, 0)
		local ok1, u1, v1 = pcall(OM.WorldFromMap, ref.map, 1, 1)
		if not (ok and ok1 and u0 and u1) then return nil end
		local okA, hx0, hy0 = pcall(OM.MapFromWorld, host, u0, v0)
		local okB, hx1, hy1 = pcall(OM.MapFromWorld, host, u1, v1)
		if not (okA and okB and hx0 and hx1) or hx0 == hx1 or hy0 == hy1 then return nil end

		local ub, va = ref.kx * (hx1 - hx0), ref.ky * (hy1 - hy0)
		fit = { ub = ub, uc = 100 * hx0 - ref.left * ub, va = va, vc = 100 * hy0 - ref.top * va }
		byC[c] = fit
		return fit
	end





	local LOG2 = math.log(2)
	local function stitchedSpacing(pct, perYard)
		local raw = pct / abs(perYard) / TRAIL.WORLD_DIVS
		if raw <= TRAIL.WORLD_MIN_SPACING then return TRAIL.WORLD_MIN_SPACING end
		return TRAIL.WORLD_MIN_SPACING * 2 ^ ceil(math.log(raw / TRAIL.WORLD_MIN_SPACING) / LOG2 - 1e-9)
	end


	local function openMap()
		local OM = OpenMapAPI
		if wView and wView.map ~= WorldMapFrame then return nil end
		if type(OM) ~= "table" or OM.major ~= 1 or type(OM.IsStitched) ~= "function"
			or type(OM.WorldFromMap) ~= "function" or type(OM.MapFromWorld) ~= "function" then
			return nil
		end
		hookOpenMap(OM)
		local ok, on = pcall(OM.IsStitched)
		return ok and on and OM or nil
	end
	world.openMap = openMap



	local function stitchedTrail(OM, frac, pc, px, py)
		if not ns.Get("nav.openmapDots") then return 0 end
		local C = ns.Compat
		local host = wView.mapID
		if not (C and C.MapToWorld and host) then return 0 end
		local x0, y0, x1, y1 = viewRect()
		omX0, omY0, omX1, omY1 = x0, y0, x1, y1
		local mx, my = (x1 - x0) * OM_MARGIN, (y1 - y0) * OM_MARGIN
		cx0, cy0, cx1, cy1 = x0 - mx, y0 - my, x1 + mx, y1 + my
		local count, runs = 0, trail.runs
		for k = 1, #runs do
			local run = runs[k]
			local fit = fitFor(OM, C, host, run.c)
			if fit then
				ua, ub, uc, va, vb, vc = 0, fit.ub, fit.uc, fit.va, 0, fit.vc
				count = runDots(loadRun(run, pc, px, py), stitchedSpacing(x1 - x0, fit.ub), frac, clipRect, TRAIL.WORLD_CAP, count)
			end
		end
		return count
	end




	function world.followView()
		if world.hullsStale() then world.drawHulls(world.hullWin.mapType) end
		if not (omOn and trail and trail.world) then return end
		local x0, y0, x1, y1 = viewRect()
		local eps = (omX1 - omX0) * 0.002
		if abs(x0 - omX0) > eps or abs(y0 - omY0) > eps or abs(x1 - omX1) > eps or abs(y1 - omY1) > eps then
			drawTrail(trailFrac())
			updateTrailDriver()
		end
	end

	function viewMap(mapID)
		wC = nil
		local C = ns.Compat
		if not (mapID and C and C.MapToWorld) then return end
		local c1, top, left = C.MapToWorld(mapID, 0, 0)
		local c2, bottom, right = C.MapToWorld(mapID, 100, 100)
		if not (c1 and c1 == c2 and top ~= bottom and left ~= right) then return end
		wC, wLeft, wTop = c1, left, top
		wKx, wKy = 100 / (right - left), 100 / (bottom - top)
		wSpacing = max(TRAIL.WORLD_MIN_SPACING, abs(right - left) / TRAIL.WORLD_DIVS)
	end



	local function trailHost()
		if wTrail then return wTrail end
		local host = ns.CreateFrameUnder("Frame", nil, wView.frame)
		host:SetPoint("TOPLEFT", wView.canvas, "TOPLEFT", 0, 0)
		host:SetSize(1, 1)
		wTrail = { host = host, dots = {}, n = 0 }
		world.trail = wTrail
		return wTrail
	end



	function drawTrail(frac)
		local count = 0
		local v = wView
		omOn = false
		if trail and trail.world and v and v.shown then
			local C = ns.Compat
			local pc, px, py
			if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
			local OM = openMap()
			if OM then
				omOn = true
				count = stitchedTrail(OM, frac, pc, px, py)
			elseif wC then
				ua, ub, uc, va, vb, vc = 0, wKx, -wLeft * wKx, wKy, 0, -wTop * wKy
				cx0, cy0, cx1, cy1 = 0, 0, 100, 100
				local runs = trail.runs
				for k = 1, #runs do
					local run = runs[k]
					if run.c == wC then count = runDots(loadRun(run, pc, px, py), wSpacing, frac, clipRect, TRAIL.WORLD_CAP, count) end
				end
			end
		end
		local t = wTrail
		if count > 0 then
			t = trailHost()
			t.host:SetFrameLevel(v:Level(BLOB_LEVEL))
			local size = TRAIL.WORLD_DOT * look.dotSize * v:PinScale(1, PIN_ZOOMED)
			local restyle = t.size ~= size or t.version ~= trail.version
			t.size, t.version = size, trail.version
			local w, h, dots = v.width, v.height, t.dots
			for i = 1, count do
				local dot = dots[i]
				if not dot then
					dot = t.host:CreateTexture(nil, "ARTWORK")
					dot:SetTexture(MEDIA .. "pin-fill")
					dots[i] = dot
				end
				if restyle or not dot.styled then
					dot:SetSize(size, size)
					dot:SetVertexColor(trail.r, trail.g, trail.b, look.dotAlpha)
					dot.styled = true
				end
				if i > t.n then dot:Show() end
				dot:ClearAllPoints()
				dot:SetPoint("CENTER", t.host, "TOPLEFT", dotX[i] / 100 * w, -dotY[i] / 100 * h)
			end

			for i = count + 1, #dots do dots[i].styled = nil end
		end
		if t then
			for i = count + 1, t.n do t.dots[i]:Hide() end
			t.n = count
		end
	end
	world.drawTrail = drawTrail
	return world
	end

	world = newWorld()
	worlds = { world }

	function refreshWorld()
		for i = 1, #worlds do worlds[i].refresh() end
	end


	function drawTrailWorld(frac, every)
		for i = 1, #worlds do
			local w = worlds[i]
			if w.dotsShown() or (every and w.view and w.view.shown) then w.drawTrail(frac) end
		end
	end

	function worlds.dotsShown()
		for i = 1, #worlds do
			if worlds[i].dotsShown() then return true end
		end
		return false
	end

	ns.OnLogin(function()
		ns.MapCanvas.OnAdd(function(map)
			local w = newWorld()
			if w.install(map) then worlds[#worlds + 1] = w end
		end, true)
	end)
end





local mmActive = {}
local mmFree = {}
local assigned = {}
local gen = 0
local driver, watcher
local sPc, sPx, sPy, sFacing, sRadius, sRotate, sHalf, sHeight, sSquare, sZoomK, sSizeK
local viewWatch, viewWatchers = {}, 0
local dirty = true

local function viewRadius()
	if C_Minimap and C_Minimap.GetViewRadius then
		local r = C_Minimap.GetViewRadius()
		if type(r) == "number" and r > 0 then return r end
	end
	local zoom = Minimap.GetZoom and Minimap:GetZoom() or 0
	local indoors = IsIndoors and IsIndoors()
	local d = (indoors and INDOOR or OUTDOOR)[zoom] or OUTDOOR[0]
	return d / 2
end

local function isRotating()
	if not GetCVar or GetCVar("rotateMinimap") ~= "1" then return false end
	if C_Minimap and C_Minimap.IsRotateMinimapIgnored and C_Minimap.IsRotateMinimapIgnored() then return false end
	return true
end

local function isSquare()
	return GetMinimapShape ~= nil and GetMinimapShape() == "SQUARE"
end


local function hasMinimapPins()
	if ns.Hidden() then return false end
	if trail and trail.minimap then return true end
	for _, name in ipairs(order) do
		local layer = layers[name]
		if layer and layer.minimap and not hidden[name] and #layer.pins > 0 then return true end
	end
	return false
end



function Pins.Project(dNorth, dWest, facing, radius, half, rotate, square, limit)
	local scale = half / radius
	local x, y = -dWest * scale, dNorth * scale
	if rotate and facing then
		local c, s = cos(facing), sin(facing)
		x, y = x * c + y * s, -x * s + y * c
	end
	if limit then
		local reach
		if square then reach = max(abs(x), abs(y)) else reach = sqrt(x * x + y * y) end
		if reach > limit then
			local k = limit / reach
			return x * k, y * k, true
		end
	end
	return x, y, false
end



function Pins.MinimapView()
	local C = ns.Compat
	local facing = isRotating() and C and C.GetPlayerFacing and C.GetPlayerFacing() or nil
	return viewRadius(), facing, isSquare()
end



function Pins.MinimapCursor()
	if not (Minimap and GetCursorPosition and Minimap.GetCenter) then return nil end
	local cx, cy = Minimap:GetCenter()
	if not cx then return nil end
	local scale = Minimap:GetEffectiveScale()
	local mx, my = GetCursorPosition()
	local x, y = mx / scale - cx, my / scale - cy
	local half = Minimap:GetWidth() / 2
	if half <= 0 then return nil end
	if isSquare() then
		if max(abs(x), abs(y)) > half then return nil end
	elseif x * x + y * y > half * half then
		return nil
	end
	local _, facing = Pins.MinimapView()
	if facing then
		local c, s = cos(facing), sin(facing)
		x, y = x * c - y * s, x * s + y * c
	end
	local k = (Pins.MinimapView()) / half
	return y * k, -x * k
end

local function acquireMinimap()
	local f = table.remove(mmFree)
	if not f then
		f = ns.CreateFrameUnder("Frame", nil, Minimap)
		buildLook(f)
		f:SetScript("OnEnter", function(self) showTooltip(self, self.pin) end)
		f:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f:SetScript("OnMouseUp", function(self, button) click(self.pin, button, self) end)
	end
	mmActive[#mmActive + 1] = f
	return f
end



function Pins.StopPing(f)
	if not f.pinging then return end
	local A = ns.Anim
	if A then
		A.Stop(f, "value")
		A.Stop(f.pings[1], "alpha")
	end
end

local function releaseAt(i)
	local f = mmActive[i]
	local n = #mmActive
	mmActive[i] = mmActive[n]
	mmActive[n] = nil
	Pins.StopPing(f)
	if f.pulsing then Pins.Pulse(f, false) end
	if f.pin then assigned[f.pin] = nil end
	f.pin, f.layer = nil, nil
	f:Hide()
	f:ClearAllPoints()
	mmFree[#mmFree + 1] = f
end

local function releaseAllMinimap()
	for i = #mmActive, 1, -1 do releaseAt(i) end
end













Pins.PING = { rings = 3, stagger = 0.22, ring = 0.7, grow = 2.4, alpha = 0.9, played = {} }
Pins.PING_SECONDS = (Pins.PING.rings - 1) * Pins.PING.stagger + Pins.PING.ring

function Pins.PING.step(f, v)
	local P = Pins.PING
	local PING_RINGS, PING_STAGGER, PING_RING, PING_GROW, PING_ALPHA = P.rings, P.stagger, P.ring, P.grow, P.alpha
	local base, ease = f.pingSize, ns.Anim.EASE.out
	for i = 1, PING_RINGS do
		local t = f.pings[i]
		local u = (v - (i - 1) * PING_STAGGER) / PING_RING
		if u <= 0 or u >= 1 then
			t:Hide()
		else
			local s = base * (1 + PING_GROW * ease(u))
			t:SetSize(s, s)
			t:SetAlpha(PING_ALPHA * (1 - u))
			t:Show()
		end
	end
end

function Pins.PING.done(f)
	for i = 1, Pins.PING.rings do f.pings[i]:Hide() end
	f.pinging = false
end

function Pins.PING.flashDone(t) Pins.PING.done(t.psFrame) end


function Pins.StartPing(f, p, size)
	local P = Pins.PING
	P.played[p.ping] = true
	local A = ns.Anim
	if not A then return end
	if not f.pings then
		f.pings = {}
		for i = 1, P.rings do
			local t = f:CreateTexture(nil, "BACKGROUND", nil, -7)
			t:SetTexture(MAP_MEDIA .. "ring")
			t:SetPoint("CENTER")
			t:Hide()
			t.psFrame = f
			f.pings[i] = t
		end
		f.psOnValue = P.step
	end
	local r, g, b = pinColor(p)
	for i = 1, P.rings do f.pings[i]:SetVertexColor(r, g, b, 1) end
	f.pingSize, f.pinging = size, true
	if A.Reduced() then
		local t = f.pings[1]
		t:SetSize(size * 1.8, size * 1.8)
		t:Show()
		A.To(t, "alpha", P.alpha, 0, 0.5, "out", P.flashDone)
	else
		A.To(f, "value", 0, Pins.PING_SECONDS, Pins.PING_SECONDS, "linear", P.done)
	end
end




local near = {}
local function nearPins(layer, reach)
	local n = 0
	if layer.edge then
		local list = layer.byC and layer.byC[sPc]
		if list then
			for k = 1, #list do near[k] = list[k] end
			n = #list
		end
	else
		local gc = layer.grid and layer.grid[sPc]
		if gc then
			local floor = math.floor
			for gx = floor((sPx - reach) / CELL), floor((sPx + reach) / CELL) do
				local col = gc[gx]
				if col then
					for gy = floor((sPy - reach) / CELL), floor((sPy + reach) / CELL) do
						local cell = col[gy]
						if cell then
							for k = 1, #cell do
								n = n + 1
								near[n] = cell[k]
							end
						end
					end
				end
			end
		end
	end
	for k = #near, n + 1, -1 do near[k] = nil end
	if n > 1 then table.sort(near) end
	return near, n
end


local stats = { draws = 0, visited = 0 }
Pins.stats = stats


local mmTrail
local mmDots, mmDotCount, mmTrailAt = {}, 0, -1

local function minimapDot(i)
	if not mmTrail then
		mmTrail = ns.CreateFrameUnder("Frame", nil, Minimap)
		mmTrail:SetAllPoints(Minimap)
		mmTrail:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 4)
	end
	local t = mmTrail:CreateTexture(nil, "ARTWORK")
	t:SetTexture(MEDIA .. "pin-fill")
	t:SetSize(TRAIL.MM_DOT, TRAIL.MM_DOT)
	mmDots[i] = t
	return t
end



local function drawTrailMinimap(frac)
	local shown = 0
	if trail and trail.minimap and sPc then
		local half, radius, square = sHalf, sRadius, sSquare
		local lim = half - TRAIL.MM_DOT * look.dotSize / 2
		ua, ub, uc, va, vb, vc = 1, 0, -sPx, 0, 1, -sPy
		cr2 = radius * radius * (square and 2 or 1)
		local count = 0
		local runs = trail.runs
		for k = 1, #runs do
			local run = runs[k]
			if run.c == sPc then count = runDots(loadRun(run, sPc, sPx, sPy), TRAIL.MM_SPACING, frac, clipCircle, TRAIL.MM_CAP, count) end
		end
		local project, version = Pins.Project, trail.version
		for i = 1, count do
			local x, y = project(dotX[i], dotY[i], sFacing, radius, half, sRotate, square, nil)
			local inside
			if square then inside = abs(x) <= lim and abs(y) <= lim else inside = x * x + y * y <= lim * lim end
			if inside then
				shown = shown + 1
				local t = mmDots[shown] or minimapDot(shown)
				if t.trailVersion ~= version then
					t:SetVertexColor(trail.r, trail.g, trail.b, look.dotAlpha)
					t:SetSize(TRAIL.MM_DOT * look.dotSize, TRAIL.MM_DOT * look.dotSize)
					t.trailVersion = version
				end


				t:SetPoint("CENTER", Minimap, "CENTER", x, y)
				if shown > mmDotCount then t:Show() end
			end
		end
	end
	for i = shown + 1, mmDotCount do mmDots[i]:Hide() end
	mmDotCount = shown
	mmTrailAt = GetTime()
end






local SQUARE_MASK = "Interface\\Buttons\\WHITE8X8"
local mmArea, mmMask, mmMaskSquare, mmMaskHalf
local mmAreas, mmAreaCount = {}, 0

local mmHulls, mmHullCount = {}, 0


local function shapeMask(square, half)
	if not mmMask or (square == mmMaskSquare and half == mmMaskHalf) then return end
	mmMaskSquare, mmMaskHalf = square, half
	local d = square and half * 2 or half * 2 * 64 / 42
	mmMask:SetTexture(square and SQUARE_MASK or MEDIA .. "pin-fill", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mmMask:SetSize(d, d)
end

local function areaFrame()
	if mmArea then return end
	mmArea = ns.CreateFrameUnder("Frame", nil, Minimap)
	mmArea:SetAllPoints(Minimap)
	mmArea:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 3)



	if mmArea.SetClipsChildren then mmArea:SetClipsChildren(true) end
	if mmArea.CreateMaskTexture then
		mmMask = mmArea:CreateMaskTexture()
		mmMask:SetPoint("CENTER", mmArea, "CENTER", 0, 0)
		shapeMask(sSquare, sHalf)
	end
end

local function minimapArea(i)
	local t = mmArea:CreateTexture(nil, "BACKGROUND")
	t:SetTexture(MEDIA .. "area")
	if mmMask and t.AddMaskTexture then t:AddMaskTexture(mmMask) end
	mmAreas[i] = t
	return t
end



local function placeArea(count, p, layer, dn, dw, area)
	local half, radius = sHalf, sRadius
	areaFrame()
	if not mmMask and sqrt(dn * dn + dw * dw) + area > radius then return count end
	count = count + 1
	local t = mmAreas[count] or minimapArea(count)
	if t.pin ~= p or t.version ~= layer.version then
		t:SetVertexColor(Pins.AreaColor(p))
		t.pin, t.layer, t.version = p, layer, layer.version
	end
	local d = 2 * area * half / radius
	local x, y = Pins.Project(dn, dw, sFacing, radius, half, sRotate, sSquare, nil)


	if t.d ~= d then
		t.d = d
		t:SetSize(d, d)
	end
	t:SetPoint("CENTER", Minimap, "CENTER", x, y)
	if count > mmAreaCount then t:Show() end
	return count
end

local function hideAreasFrom(count)
	for i = count + 1, mmAreaCount do
		local t = mmAreas[i]
		t:Hide()
		t.pin, t.layer = nil, nil
	end
	mmAreaCount = count
end

local function hullRecord(i)
	local rec = { texs = {}, used = 0, outline = {} }

	rec.get = function(k)
		local t = rec.texs[k]
		if not t then
			t = hullTexture(mmArea)
			if mmMask and t.AddMaskTexture then t:AddMaskTexture(mmMask) end
			if k > 1 then t:SetAllPoints(rec.texs[1]) end
			rec.texs[k] = t
		end
		t:Show()
		return t
	end
	mmHulls[i] = rec
	return rec
end





local function placeHull(count, p, layer, i, dn, dw)
	areaFrame()




	count = count + 1
	local rec = mmHulls[count] or hullRecord(count)
	local facing = sRotate and sFacing or false
	if rec.pin ~= p or rec.version ~= layer.version or rec.radius ~= sRadius or rec.half ~= sHalf or rec.facing ~= facing then
		local hull, cx, cy, n = p.hull, layer.wx[i], layer.wy[i], 0
		local project = Pins.Project
		for k = 1, #hull - 1, 2 do
			n = n + 1
			hx[n], hy[n] = project(hull[k] - cx, hull[k + 1] - cy, sFacing, sRadius, sHalf, sRotate, sSquare, nil)
		end
		local r, g, b, a = Pins.AreaColor(p, true)
		local used, hw, hh
		used, hw, hh, n = layHull(n, HULL_RIM_WIDTH, rec.get, r, g, b, a)
		for k = used + 1, rec.used do rec.texs[k]:Hide() end
		rec.used = used
		if used > 0 then rec.texs[1]:SetSize(2 * hw, 2 * hh) end
		outline(rec.outline, used > 0 and n or 0)
		rec.pin, rec.layer, rec.version, rec.radius, rec.half, rec.facing = p, layer, layer.version, sRadius, sHalf, facing
	end
	if rec.used > 0 then
		local x, y = Pins.Project(dn, dw, sFacing, sRadius, sHalf, sRotate, sSquare, nil)
		local t = rec.texs[1]
		t:SetPoint("CENTER", Minimap, "CENTER", x, y)
		rec.x, rec.y = x, y
	end
	return count
end

local function hideHullsFrom(count)
	for i = count + 1, mmHullCount do
		local rec = mmHulls[i]
		for k = 1, rec.used do rec.texs[k]:Hide() end
		rec.used, rec.pin, rec.layer = 0, nil, nil
	end
	mmHullCount = count
end



local function arrowFade(x, y, foot)
	local r = (foot or 0) / 2
	local depth = ARROW_R + r - sqrt(x * x + y * y)
	if depth <= 0 then return 1 end
	local covered = depth / (2 * min(r, ARROW_R))
	if covered >= 1 then return ARROW_FADE end
	return 1 - (1 - ARROW_FADE) * covered
end
Pins.ArrowFade = arrowFade


local function drawMinimap()
	gen = gen + 1
	stats.draws = stats.draws + 1
	local half = sHalf
	local base = (Minimap:GetFrameLevel() or 1) + 5
	local areas, hulls = 0, 0
	if sPc then
		local reach = sRadius * MINIMAP_REACH
		local reach2 = reach * reach


		local view = sSquare and sRadius * 1.415 or sRadius
		shapeMask(sSquare, half)
		for _, name in ipairs(order) do
			local layer = layers[name]
			if layer and layer.minimap and not hidden[name] then
				if not layer.resolved then resolveLayer(layer) end
				local pins, lx, ly = layer.pins, layer.wx, layer.wy
				local edge = layer.edge

				local layerScale = layer.scale
				local maxArea = layer.maxArea or 0
				local list, n = nearPins(layer, maxArea > 0 and max(reach, view + maxArea) or reach)
				stats.visited = stats.visited + n
				for k = 1, n do
					local i = list[k]
					local dn, dw = lx[i] - sPx, ly[i] - sPy
					local d2 = dn * dn + dw * dw
					local p = pins[i]
					if maxArea > 0 then
						local r = layer.reach[i]
						if r > 0 and d2 <= (view + r) * (view + r) then
							if type(p.hull) == "table" then
								hulls = placeHull(hulls, p, layer, i, dn, dw)
							elseif p.area then
								areas = placeArea(areas, p, layer, dn, dw, r)
							end
						end
					end
					if not p.areaOnly and (edge or d2 <= reach2) then
						local f = assigned[p]
						local size = Pins.MinimapPinSize(p, layerScale, sZoomK, sSizeK)
						if not f or f.layer ~= layer or f.version ~= layer.version or f.zoomK ~= sZoomK or f.sizeK ~= sSizeK then
							if not f then
								f = acquireMinimap()
								assigned[p] = f
							end
							f.pin, f.layer, f.version, f.zoomK, f.sizeK = p, layer, layer.version, sZoomK, sSizeK
							applyLook(f, p, size)
							setHit(f, PIN_ZOOM.minimap.hit)
							f:SetFrameLevel(base + max(0, tonumber(p.priority) or 0))
							f:EnableMouse(p.tooltip ~= nil or p.onClick ~= nil)
							f:Show()
						end
						f.gen = gen

						local inset = size * (f.mapMark and MEDAL_SCALE * 0.5 or 0.35)
						local x, y, clamped = Pins.Project(dn, dw, sFacing, sRadius, half, sRotate, sSquare,
							edge and (half - inset) or nil)

						f:SetPoint("CENTER", Minimap, "CENTER", x, y)

						local fade = (clamped or not look.arrowFade) and 1 or arrowFade(x, y, f.footPx)
						fade = fade * look.mmAlpha
						if fade ~= f.fade then
							f.fade = fade
							f:SetAlpha(fade)
						end
						if clamped ~= f.clamped then
							f.clamped = clamped
							showParts(f, p, clamped)
						end
						if clamped then
							local ang = atan2(y, x)
							f.edge:SetRotation(ang - pi / 2)
							if f.edgeReach then
								f.edge:SetPoint("CENTER", f, "CENTER", cos(ang) * f.edgeReach, sin(ang) * f.edgeReach)
							end
						end
						if p.ping and not Pins.PING.played[p.ping] then Pins.StartPing(f, p, size) end
					end
				end
			end
		end
	end
	for i = #mmActive, 1, -1 do
		if mmActive[i].gen ~= gen then releaseAt(i) end
	end
	hideAreasFrom(areas)
	hideHullsFrom(hulls)
	drawTrailMinimap(trailFrac())

	if stillTrail() then drawTrailWorld(TRAIL.STILL) end
	updateTrailDriver()
end


local drawnAt, DRAW_PX = {}, 0.5



local function sample(force)
	if not Minimap or ns.Hidden() then return false end



	if not force and not Minimap:IsVisible() and not (dirty and hasMinimapPins()) then return false end
	local C = ns.Compat
	local rotate = isRotating()
	local facing = rotate and C and C.GetPlayerFacing and C.GetPlayerFacing() or nil
	local radius, half, height, square = viewRadius(), Minimap:GetWidth() / 2, Minimap:GetHeight(), isSquare()

	local zoom, levels = Minimap.GetZoom and Minimap:GetZoom() or 0, Minimap.GetZoomLevels and Minimap:GetZoomLevels() or 6
	local t = levels > 1 and zoom / (levels - 1) or 0
	if t > 1 then t = 1 elseif t < 0 then t = 0 end
	local z = PIN_ZOOM.minimap
	local zoomK = z.wide + (z.close - z.wide) * t
	local sizeK = tonumber(ns.Get and ns.Get("nav.minimapIconSize")) or 1




	local d = drawnAt
	local ux, uy, uc, _
	if UnitPosition then ux, uy, _, uc = UnitPosition("player") end
	if not force and not dirty and ux and d.ux and uc == d.uc and facing == sFacing and radius == sRadius and rotate == sRotate
		and half == sHalf and height == sHeight and square == sSquare and zoomK == sZoomK and sizeK == sSizeK
		and math.abs(ux - d.ux) * half / radius < DRAW_PX and math.abs(uy - d.uy) * half / radius < DRAW_PX then
		local stirred = ux ~= d.lx or uy ~= d.ly
		d.lx, d.ly = ux, uy
		return stirred
	end
	local pc, px, py
	if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	local moved = not (pc == sPc and px == sPx and py == sPy and facing == sFacing and radius == sRadius
		and rotate == sRotate and half == sHalf and height == sHeight and square == sSquare and zoomK == sZoomK
		and sizeK == sSizeK)
	local pins = hasMinimapPins()
	if not force and not moved and not (dirty and pins) then return false end
	sPc, sPx, sPy, sFacing, sRadius, sRotate, sHalf, sHeight, sSquare, sZoomK, sSizeK = pc, px, py, facing, radius, rotate, half, height, square, zoomK, sizeK
	d.ux, d.uy, d.uc, d.lx, d.ly = ux, uy, uc, ux, uy
	if pins then
		dirty = false
		drawMinimap()
	end
	if moved and viewWatchers > 0 then
		for _, fn in pairs(viewWatch) do fn(pc, px, py, radius, facing, square) end
	end
	return true
end

local idle = 0

local function wake()
	if driver and not driver:IsShown() then
		idle = 0
		driver:Show()
	end
end


local function ensureMinimap()
	if driver or not Minimap then return end
	driver = CreateFrame("Frame", nil, ns.UIParent)
	driver:Hide()
	driver:SetScript("OnUpdate", ns.Safe(function(self, elapsed)
		if sample(false) then
			idle = 0
		else
			idle = idle + elapsed
			if idle >= IDLE_AFTER then self:Hide() end
		end
	end))
	Pins.driver = driver

	Minimap:HookScript("OnShow", ns.Safe(function()
		if (viewWatchers > 0 or hasMinimapPins()) and sample(false) then wake() end
	end))
end

local function updateWatcher()
	local want = viewWatchers > 0 or hasMinimapPins()
	if want and not watcher and C_Timer and C_Timer.NewTicker then
		watcher = ns.NewTicker(WATCH_INTERVAL, function()

			if not driver:IsVisible() and sample(false) then
				wake()
			elseif mmDotCount > 0 then
				updateTrailDriver()
			end
		end)
	elseif not want and watcher then
		watcher:Cancel()
		watcher = nil
	end
end

local function redraw(force)
	updateWatcher()
	if not hasMinimapPins() then
		releaseAllMinimap()
		hideAreasFrom(0)
		hideHullsFrom(0)
		drawTrailMinimap(0)
		dirty = true
		return
	end
	sample(force)
end



local queued = false
local function flushQueued()
	if not queued then return end
	queued = false
	redraw(dirty)
end


function refreshMinimap(layersChanged)
	if not Minimap then return end
	ensureMinimap()
	if layersChanged then
		dirty = true
		if C_Timer and C_Timer.After then
			if not queued then
				queued = true
				ns.After(0, flushQueued)
			end
			return
		end
	end
	redraw(layersChanged)
end






function Pins.WatchMinimapView(key, fn)
	if not Minimap then return end
	local added = fn ~= nil and viewWatch[key] == nil
	if (viewWatch[key] ~= nil) ~= (fn ~= nil) then viewWatchers = viewWatchers + (fn and 1 or -1) end
	viewWatch[key] = fn
	ensureMinimap()
	updateWatcher()
	if added then wake() end
end




function Pins.WorldPinOf(frame)
	for k = 1, #worlds do
		local list = worlds[k].pins
		for i = 1, list.n do
			if list[i] == frame then return frame.data end
		end
	end
	return nil
end







function Pins.GetWorldFrames(kind)
	world.flush()
	local list = kind == "areas" and world.areas or kind == "hulls" and world.hulls or world.pins
	local out = {}
	if world.view and world.view.shown then
		for i = 1, list.n do out[i] = list[i] end
	end
	return out
end



function Pins.GetMinimapFrames(name)
	flushQueued()
	local out = {}
	for _, f in ipairs(mmActive) do
		if f.layer and f.layer.name == name then out[#out + 1] = f end
	end
	return out
end



function Pins.GetMinimapAreas(name)
	flushQueued()
	local out = {}
	for i = 1, mmAreaCount do
		local t = mmAreas[i]
		if t.layer and t.layer.name == name then out[#out + 1] = t end
	end
	return out
end





function Pins.GetMinimapHulls(name)
	flushQueued()
	local out = {}
	for i = 1, mmHullCount do
		local rec = mmHulls[i]
		if rec.layer and rec.layer.name == name and rec.used > 0 then out[#out + 1] = rec end
	end
	return out
end



function Pins.AreaStats()
	flushQueued()
	local out = { world = { hulls = 0, pieces = 0, discs = 0 }, minimap = { hulls = 0, pieces = 0, discs = mmAreaCount } }
	world.flush()
	if world.view and world.view.shown then
		local hulls = world.hulls
		for i = 1, hulls.n do
			out.world.hulls = out.world.hulls + 1
			out.world.pieces = out.world.pieces + hulls[i].used
		end
		out.world.discs = world.areas.n
	end
	for i = 1, mmHullCount do
		local used = mmHulls[i].used
		if used > 0 then
			out.minimap.hulls = out.minimap.hulls + 1
			out.minimap.pieces = out.minimap.pieces + used
		end
	end
	return out
end







local trailDriver
local trailAccum = 0

local function minimapTrailShown()
	return mmDotCount > 0 and Minimap ~= nil and Minimap:IsVisible() and true or false
end


local function trailTick(self, elapsed)
	trailAccum = trailAccum + elapsed
	if trailAccum < TRAIL.INTERVAL then return end
	trailAccum = 0
	local frac = trailFrac()

	if minimapTrailShown() and GetTime() - mmTrailAt >= TRAIL.INTERVAL / 2 then drawTrailMinimap(frac) end
	drawTrailWorld(frac)
	updateTrailDriver()
end

function updateTrailDriver()
	if not stillTrail() and (minimapTrailShown() or worlds.dotsShown()) then
		if not trailDriver then
			trailDriver = CreateFrame("Frame", nil, ns.UIParent)
			trailDriver:Hide()
			trailDriver:SetScript("OnUpdate", ns.Safe(trailTick))
			Pins.trailDriver = trailDriver
		end
		if not trailDriver:IsShown() then
			trailAccum = 0
			trailDriver:Show()
		end
	elseif trailDriver and trailDriver:IsShown() then
		trailDriver:Hide()
	end
end



function Pins.GetTrailFrames(surface)
	local out = {}
	if surface == "world" then
		world.flush()
		local t = world.trail
		for i = 1, t and t.n or 0 do out[i] = t.dots[i] end
	else
		flushQueued()
		for i = 1, mmDotCount do out[i] = mmDots[i] end
	end
	return out
end


ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "nav" or path == "nav.minimapIconSize" then refreshMinimap(true) end
end)





ns.On("NOLVUSQUESTS_HIDDEN", function(gone)
	if not gone then
		local played = Pins.PING.played
		for _, name in ipairs(order) do
			local layer = layers[name]
			for _, p in ipairs(layer and layer.pins or {}) do
				if p.ping then played[p.ping] = true end
			end
		end
	end
	refreshMinimap(false)
end)


ns.On("SETTING_CHANGED", function(path)
	if path ~= "" and path ~= "ui" and path ~= "ui.reduceMotion" then return end
	if not trail then return end
	local frac = trailFrac()
	if Minimap then drawTrailMinimap(frac) end
	drawTrailWorld(frac, true)
	updateTrailDriver()
end)




function Pins.Restyle()
	Pins.ReadSkin()
	for _, name in ipairs(order) do
		local layer = layers[name]
		if layer then layer.version = layer.version + 1 end
	end
	if trail then
		trailVersion = trailVersion + 1
		trail.version = trailVersion
	end
	refreshWorld()
	refreshMinimap(true)
end



ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "nav" or Pins.LOOK_KEYS[path] then
		Pins.ReadLook()
		Pins.Restyle()
	elseif path == "ui" or path == "ui.reduceMotion" then
		Pins.Restyle()
	end
end)

local function moved()
	if viewWatchers > 0 or hasMinimapPins() then wake() end
end
for _, event in ipairs({
	"PLAYER_STARTED_MOVING", "PLAYER_STARTED_TURNING", "MINIMAP_UPDATE_ZOOM", "CVAR_UPDATE",
	"ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD",
}) do
	ns.RegisterEvent(event, moved)
end


local function reresolve()
	for _, name in ipairs(order) do
		local layer = layers[name]
		if layer and (not layer.resolved or layer.unresolved > 0) then resolveLayer(layer) end
	end
	refreshWorld()
	refreshMinimap(true)
end
ns.OnInit(function()
	Pins.ReadLook()
	reresolve()
end)

ns.OnLogin(function()
	reresolve()
	if world.install(WorldMapFrame) then return end
	local function onLoaded(_, name)
		if name == "Blizzard_WorldMap" and world.install(WorldMapFrame) then ns.UnregisterEvent("ADDON_LOADED", onLoaded) end
	end
	ns.RegisterEvent("ADDON_LOADED", onLoaded)
end)

if type(ns.Theme) == "table" and type(ns.Theme.OnChanged) == "function" then
	ns.Theme.OnChanged(Pins.Restyle)
end
