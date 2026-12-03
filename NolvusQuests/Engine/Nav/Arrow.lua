


















































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav
local L = ns.L

local exp, sin, abs, floor, min, max, pi, sqrt = math.exp, math.sin, math.abs, math.floor, math.min, math.max, math.pi, math.sqrt
local wrap = Nav.WrapAngle
local MEDIA = Nav.MEDIA

local SAMPLE_INTERVAL = 0.05
local MAX_TURN = 3.5











local TURN = { snappy = 48, smooth = 24, gentle = 12 }
local CLOSE_RANGE = 250
local DIAL = 64


local FRAMES, COLS, CELL, SHEET = 100, 10, 102, 1024
local TWO_PI = 2 * pi
local STEP = TWO_PI / FRAMES
local MIX_STEP = 1 / 512
local SPRITE = DIAL * 1.5

ns.RegisterDefaults("nav", {
	arrowStyle = "skin",



	arrowRingColor = false,
	arrowDistColor = false,
	arrowLabelColor = false,
	arrowGlow = true,
	arrowGlowStrength = 1,
	arrowPulse = true,
	arrowNearRange = CLOSE_RANGE,
	arrowTurn = "smooth",
	arrowDistance = true,
	arrowDistSize = 1, arrowLabelSize = 1, arrowEtaSize = 1,
	arrowFont = "theme",
	arrowOutline = "OUTLINE",
	arrowTextPos = "below",
	arrowLabelLines = 2,
	arrowCombatAlpha = 1,
	arrowNoTarget = "hide",
	arrowEtaColor = false,
	arrowLabelWidth = 300,
	arrowBacking = false,
	arrowBackingAlpha = 0.5,
})


local SKIN_ARROW = { nolvusquests = "3d", halo = "halo", hearth = "hearth", forever = "hearth", blizzard = "hearth", classic = "hearth" }
local DART = 54
local DART_NEAR = 43.7
local SKIN_RING = 48

local EDGE = { halo = { 0.09, 0.075, 0.055 }, haloNear = { 0.043, 0.102, 0.047 }, hearth = { 0.165, 0.102, 0 } }



function Nav.ArrowFrame(angle)
	return floor((angle % TWO_PI) / STEP + 0.5) % FRAMES
end





function Nav.ArrowBlend(angle)
	local u = (angle % TWO_PI) / STEP
	local f = floor(u + 0.5)
	local s = u - f
	return f % FRAMES, (s < 0 and f - 1 or f + 1) % FRAMES, abs(s)
end


function Nav.ArrowFrameCoords(index)
	local col = index % COLS
	local row = (index - col) / COLS
	return col * CELL / SHEET, (col + 1) * CELL / SHEET, row * CELL / SHEET, (row + 1) * CELL / SHEET
end

local WIDTH, TEXT_H = 200, 66



local LABEL_WIDTH = 300

local function clamp(v, lo, hi, default)
	v = tonumber(v) or default
	return min(hi, max(lo, v))
end






local OUTLINES = { NONE = "", OUTLINE = "OUTLINE", THICKOUTLINE = "THICKOUTLINE" }

local function pickedColor(v)
	if type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" and type(v[3]) == "number" then return v end
	return nil
end

local function readLook(t)
	t.glow = ns.Get("nav.arrowGlow") ~= false
	t.glowStrength = clamp(ns.Get("nav.arrowGlowStrength"), 0, 2, 1)
	t.pulse = ns.Get("nav.arrowPulse") ~= false
	t.nearRange = clamp(ns.Get("nav.arrowNearRange"), 0, 1000, CLOSE_RANGE)
	t.turnRate = TURN[ns.Get("nav.arrowTurn")] or TURN.smooth
	t.distance = ns.Get("nav.arrowDistance") ~= false
	t.distSize = clamp(ns.Get("nav.arrowDistSize"), 0.5, 2.5, 1)
	t.labelSize = clamp(ns.Get("nav.arrowLabelSize"), 0.5, 2.5, 1)
	t.etaSize = clamp(ns.Get("nav.arrowEtaSize"), 0.5, 2.5, 1)
	local font = ns.Get("nav.arrowFont")
	t.font = type(font) == "string" and font ~= "" and font or "theme"
	t.outline = OUTLINES[ns.Get("nav.arrowOutline")] or "OUTLINE"
	t.above = ns.Get("nav.arrowTextPos") == "above"
	t.lines = floor(clamp(ns.Get("nav.arrowLabelLines"), 0, 2, 2) + 0.5)
	t.ringColor = pickedColor(ns.Get("nav.arrowRingColor"))
	t.distColor = pickedColor(ns.Get("nav.arrowDistColor"))
	t.labelColor = pickedColor(ns.Get("nav.arrowLabelColor"))
	t.etaColor = pickedColor(ns.Get("nav.arrowEtaColor"))
	t.labelWidth = clamp(ns.Get("nav.arrowLabelWidth"), 120, 400, LABEL_WIDTH)
	t.backing = ns.Get("nav.arrowBacking") and true or false
	t.backingAlpha = clamp(ns.Get("nav.arrowBackingAlpha"), 0, 1, 0.5)
	return t
end












local PLATE_PAD = 6
local function fitPlate(d)
	local plate = d.backing
	if not plate:IsShown() then return end
	local half = 0
	for _, fs in ipairs(d.plateTexts) do
		if fs:IsShown() then
			local w = fs:GetStringWidth() or 0
			local cap = fs:GetWidth() or 0
			if cap > 0 and w > cap then w = cap end
			half = max(half, w / 2 + PLATE_PAD)
		end
	end
	local out = max(0, half - (d.frame:GetWidth() or 0) / 2)

	if out == d.plateOut and d.plateAbove == d.plateAboveSet then return end
	d.plateOut, d.plateAboveSet = out, d.plateAbove
	plate:ClearAllPoints()
	if d.plateAbove then
		plate:SetPoint("TOPLEFT", d.frame, "TOPLEFT", -out, 0)
		plate:SetPoint("BOTTOMRIGHT", d.frame, "BOTTOMRIGHT", out, DIAL + 4)
	else
		plate:SetPoint("TOPLEFT", d.frame, "TOPLEFT", -out, -DIAL - 4)
		plate:SetPoint("BOTTOMRIGHT", d.frame, "BOTTOMRIGHT", out, 0)
	end
end

local UI_DIR = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\UI\\"

local function buildDial(parent)
	local d = { frame = parent, style = "3d", shownFrame = -1, nextFrame = -1, mix = -1, tintR = 1, tintG = 1, tintB = 1, near = false }

	local dial = CreateFrame("Frame", nil, parent)
	dial:SetSize(DIAL, DIAL)
	dial:SetPoint("TOP", parent, "TOP", 0, 0)
	d.dial = dial

	local glow = dial:CreateTexture(nil, "BACKGROUND")
	glow:SetTexture(MEDIA .. "arrow-glow")
	glow:SetSize(DIAL * 1.25, DIAL * 1.25)
	glow:SetPoint("CENTER")
	glow:SetBlendMode("ADD")
	d.glow = glow

	local body = dial:CreateTexture(nil, "ARTWORK")
	body:SetTexture(MEDIA .. "arrow")
	body:SetAllPoints()
	d.body = body

	local facet = dial:CreateTexture(nil, "ARTWORK", nil, 1)
	facet:SetTexture(MEDIA .. "arrow-facet")
	facet:SetAllPoints()
	d.facet = facet

	local sheet = dial:CreateTexture(nil, "ARTWORK")
	sheet:SetTexture(MEDIA .. "arrow3d")
	sheet:SetSize(SPRITE, SPRITE)
	sheet:SetPoint("CENTER")
	d.sheet = sheet


	local sheet2 = dial:CreateTexture(nil, "ARTWORK", nil, 1)
	sheet2:SetTexture(MEDIA .. "arrow3d")
	sheet2:SetSize(SPRITE, SPRITE)
	sheet2:SetPoint("CENTER")
	sheet2:SetVertexColor(1, 1, 1, 0)
	d.sheet2 = sheet2

	local sheetSpec = dial:CreateTexture(nil, "ARTWORK", nil, 2)
	sheetSpec:SetTexture(MEDIA .. "arrow3d-spec")
	sheetSpec:SetSize(SPRITE, SPRITE)
	sheetSpec:SetPoint("CENTER")
	sheetSpec:SetBlendMode("ADD")
	d.sheetSpec = sheetSpec
	local sheetSpec2 = dial:CreateTexture(nil, "ARTWORK", nil, 2)
	sheetSpec2:SetTexture(MEDIA .. "arrow3d-spec")
	sheetSpec2:SetSize(SPRITE, SPRITE)
	sheetSpec2:SetPoint("CENTER")
	sheetSpec2:SetBlendMode("ADD")
	sheetSpec2:SetVertexColor(1, 1, 1, 0)
	d.sheetSpec2 = sheetSpec2

	local halo = dial:CreateTexture(nil, "BACKGROUND")
	halo:SetTexture(MEDIA .. "glow")
	halo:SetSize(DIAL * 1.4, DIAL * 1.4)
	halo:SetPoint("CENTER")
	halo:SetBlendMode("ADD")
	d.halo = halo

	local ring = dial:CreateTexture(nil, "ARTWORK")
	ring:SetTexture(MEDIA .. "arrived")
	ring:SetSize(DIAL, DIAL)
	ring:SetPoint("CENTER")
	d.ring = ring



	local dart = dial:CreateTexture(nil, "ARTWORK")
	dart:SetTexture(UI_DIR .. "dart")
	dart:SetSize(DART, DART)
	dart:SetPoint("CENTER")
	local dartEdge = dial:CreateTexture(nil, "ARTWORK", nil, 1)
	dartEdge:SetTexture(UI_DIR .. "dart-edge")
	dartEdge:SetAllPoints(dart)
	local skinDisc = dial:CreateTexture(nil, "BACKGROUND")
	skinDisc:SetTexture(UI_DIR .. "circle")
	skinDisc:SetSize(SKIN_RING - 2, SKIN_RING - 2)
	skinDisc:SetPoint("CENTER")
	local skinRing = dial:CreateTexture(nil, "ARTWORK")
	skinRing:SetTexture(UI_DIR .. "skin-ring")
	skinRing:SetSize(SKIN_RING * 60 / 48, SKIN_RING * 60 / 48)
	skinRing:SetPoint("CENTER")
	local skinCheck = dial:CreateTexture(nil, "ARTWORK", nil, 1)
	skinCheck:SetTexture(UI_DIR .. "skin-check")
	skinCheck:SetAllPoints(skinRing)
	for _, t in ipairs({ dart, dartEdge, skinDisc, skinRing, skinCheck }) do t:Hide() end
	d.dart, d.dartEdge, d.skinDisc, d.skinRing, d.skinCheck = dart, dartEdge, skinDisc, skinRing, skinCheck



	local legIcon = dial:CreateTexture(nil, "ARTWORK")
	legIcon:SetSize(DIAL * 0.6, DIAL * 0.6)
	legIcon:SetPoint("CENTER")
	legIcon:Hide()
	d.legIcon = legIcon

	local distText = parent:CreateFontString(nil, "OVERLAY")
	distText:SetPoint("TOP", dial, "BOTTOM", 0, -12)
	distText:SetJustifyH("CENTER")
	d.distText = distText




	local timerText = parent:CreateFontString(nil, "OVERLAY")
	timerText:SetJustifyH("CENTER")
	timerText:Hide()
	d.timerText = timerText

	local labelText = parent:CreateFontString(nil, "OVERLAY")
	labelText:SetPoint("TOP", distText, "BOTTOM", 0, -5)
	labelText:SetWidth(LABEL_WIDTH)
	labelText:SetJustifyH("CENTER")
	labelText:SetWordWrap(true)
	labelText:SetMaxLines(2)
	d.labelText = labelText

	local etaText = parent:CreateFontString(nil, "OVERLAY")
	etaText:SetPoint("TOP", labelText, "BOTTOM", 0, -4)
	etaText:SetJustifyH("CENTER")
	d.etaText = etaText


	local backing = parent:CreateTexture(nil, "BACKGROUND", nil, -7)
	backing:SetColorTexture(1, 1, 1, 1)
	backing:Hide()
	d.backing = backing
	d.plateTexts = { distText, timerText, labelText, etaText }
	for _, fs in ipairs(d.plateTexts) do
		hooksecurefunc(fs, "SetText", function() fitPlate(d) end)
	end
	return d
end





local function isSkin(s) return s == "halo" or s == "hearth" end

local function dialRotate(d, a)
	local s = d.style
	if isSkin(s) then
		d.dart:SetRotation(a)
		d.dartEdge:SetRotation(a)
	elseif s == "3d" then





		local f, g, w = Nav.ArrowBlend(a)
		if f ~= d.shownFrame then
			d.shownFrame = f
			local l, r, t, b = Nav.ArrowFrameCoords(f)
			d.sheet:SetTexCoord(l, r, t, b)
			d.sheetSpec:SetTexCoord(l, r, t, b)
		end
		if g ~= d.nextFrame then
			d.nextFrame = g
			local l, r, t, b = Nav.ArrowFrameCoords(g)
			d.sheet2:SetTexCoord(l, r, t, b)
			d.sheetSpec2:SetTexCoord(l, r, t, b)
		end
		if abs(w - d.mix) >= MIX_STEP then
			d.mix = w
			d.sheet2:SetVertexColor(d.tintR, d.tintG, d.tintB, w)
			d.sheetSpec:SetVertexColor(1, 1, 1, 1 - w)
			d.sheetSpec2:SetVertexColor(1, 1, 1, w)
		end
	else
		d.body:SetRotation(a)
		d.facet:SetRotation(a)
		d.glow:SetRotation(a)
	end
end








local skinDart, skinDartEdge, skinDartArt, skinDartScale, skinDartEdgeTint
local skinGlow = {}
local function readSkinDart()
	local Theme = ns.Theme
	local media = Theme and Theme.SkinMedia
	skinDart = media and media("dart") or nil
	skinDartEdge = media and media("dartEdge") or nil
	skinDartArt = media and media("dartArt") or nil
	skinDartScale = media and tonumber(media("dartScale")) or nil
	skinDartEdgeTint = media and media("dartEdgeTint") or nil
	local r, g, b
	if Theme and Theme.SkinToken then r, g, b = Theme.SkinToken("glow") end
	skinGlow[1], skinGlow[2], skinGlow[3] = r, g, b
end


local function dialShowArrow(d, on, lk)
	local s = d.style
	local flat = on and s == "flat"
	local solid = on and s == "3d"
	local own = on and isSkin(s)
	d.body:SetShown(flat)
	d.facet:SetShown(flat)
	d.glow:SetShown(flat and lk.glow)
	d.sheet:SetShown(solid)
	d.sheet2:SetShown(solid)
	d.sheetSpec:SetShown(solid)
	d.sheetSpec2:SetShown(solid)
	d.dart:SetShown(own)
	d.dartEdge:SetShown(own and not skinDartArt)
end


local function glowRGB(r, g, b)
	if skinGlow[1] then return skinGlow[1], skinGlow[2], skinGlow[3] end
	return r, g, b
end

local function dialTint(d, r, g, b, lk)
	d.body:SetVertexColor(r, g, b, 1)
	local gr, gg, gb = glowRGB(r, g, b)
	d.glow:SetVertexColor(gr, gg, gb, min(1, 0.45 * lk.glowStrength))
	d.sheet:SetVertexColor(r, g, b, 1)
	d.tintR, d.tintG, d.tintB = r, g, b
	d.sheet2:SetVertexColor(r, g, b, d.mix > 0 and d.mix or 0)
	local s = d.style
	if isSkin(s) then




		local own = type(ns.Get("nav.arrowColor")) == "table"
		local baked = not d.near and not own and (skinDartArt or (s == "hearth" and not skinDart and ns.Theme.SkinKey() ~= "hearth"))
		local tex = skinDart or (UI_DIR .. (baked and "dart-gold" or "dart"))
		local k = tex == skinDart and skinDartScale or 1
		if d.dartTex ~= tex or d.dartScale ~= k then
			d.dartTex, d.dartScale = tex, k
			ns.Theme.SetArt(d.dart, tex)
			d.dart:SetSize(DART * k, DART * k)
		end
		if baked then d.dart:SetVertexColor(1, 1, 1, 1) else d.dart:SetVertexColor(r, g, b, 1) end
		local edge = skinDartEdge or (UI_DIR .. "dart-edge")
		if d.dartEdgeTex ~= edge then
			d.dartEdgeTex = edge
			d.dartEdge:SetTexture(edge)
		end
		local e = skinDartEdgeTint or EDGE[s == "halo" and (d.near and "haloNear" or "halo") or "hearth"]
		d.dartEdge:SetVertexColor(e[1], e[2], e[3], 1)
	end
end





local function blend(style, dist, radius, lk)
	local range = lk.nearRange
	if isSkin(style) then
		local near = dist <= (range == CLOSE_RANGE and DART_NEAR or DART_NEAR * range / CLOSE_RANGE)
		local r, g, b = Nav.RGB(near and "arrowNear" or "arrow")
		return r, g, b, near
	end
	local t
	if range > 0 then t = 1 - (dist - radius) / range else t = dist <= radius and 1 or 0 end
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	t = t * t * (3 - 2 * t)
	local ar, ag, ab = Nav.RGB("arrow")
	local sr, sg, sb = Nav.RGB("arrowNear")
	return ar + (sr - ar) * t, ag + (sg - ag) * t, ab + (sb - ab) * t, false
end





local SKIN_CHECK_AFTER = 0.6
local function dialArrival(d, done, lk)
	local s = d.style
	local own = done and isSkin(s)
	d.skinRing:SetShown(own)
	d.skinDisc:SetShown(own and s == "halo")
	d.skinCheck:SetShown(own and not lk.pulse)
	d.ring:SetShown(done and not own)
	d.halo:SetShown(done and not own and lk.glow)
	if done then
		local r, g, b
		local c = lk.ringColor
		if c then r, g, b = c[1], c[2], c[3] else r, g, b = Nav.RGB("arrowNear") end
		d.ring:SetVertexColor(r, g, b, 1)
		d.ring:SetSize(DIAL, DIAL)

		local hr, hg, hb = r, g, b
		if not c then hr, hg, hb = glowRGB(r, g, b) end
		d.halo:SetVertexColor(hr, hg, hb, min(1, 0.5 * lk.glowStrength))
		d.halo:SetAlpha(0.475)
		d.skinRing:SetVertexColor(r, g, b, 1)
		d.skinCheck:SetVertexColor(r, g, b, 1)
		d.skinDisc:SetVertexColor(0.031, 0.024, 0.016, 0.45)
	end
	return own
end



local function dialPulse(d, t)
	if isSkin(d.style) then
		if t >= SKIN_CHECK_AFTER and not d.noCheck and not d.skinCheck:IsShown() then d.skinCheck:Show() end
		return
	end
	local s = 1 + 0.06 * sin(t * 4)
	d.ring:SetSize(DIAL * s, DIAL * s)
	d.halo:SetAlpha(0.35 + 0.25 * (0.5 + 0.5 * sin(t * 4)))
end




local function hudFont(fs, role, weight, size, lk)
	local T = ns.Theme
	local path
	if lk.font ~= "theme" and T and T.FacePath then
		local ok, p = pcall(T.FacePath, lk.font, weight)
		if ok and type(p) == "string" then path = p end
	end
	if T and T.SetFace and T.FontSpec then
		T.SetFace(fs, path or (T.FontSpec(role)), size, lk.outline)
	else
		fs:SetFont(path or STANDARD_TEXT_FONT, size, lk.outline)
	end
	local r, g, b = Nav.RGB("shade")
	fs:SetShadowColor(r, g, b, 0.8)
	fs:SetShadowOffset(1, -1)
end

local function textSize(base, k) return floor(base * k * 2 + 0.5) / 2 end



local function dialText(d, lk)
	local skin = isSkin(d.style)
	hudFont(d.distText, "number", "semibold", textSize(skin and 20 or 16, lk.distSize), lk)
	hudFont(d.labelText, "body", "medium", textSize(12, lk.labelSize), lk)
	hudFont(d.etaText, "small", "medium", textSize(skin and 11 or 12, lk.etaSize), lk)
	local c = lk.labelColor
	if c then d.labelText:SetTextColor(c[1], c[2], c[3]) else d.labelText:SetTextColor(Nav.RGB(skin and "npc" or "text")) end
	d.labelText:SetMaxLines(max(1, lk.lines))
	d.labelText:SetWidth(lk.labelWidth)
	local e = lk.etaColor
	if e then
		d.etaText:SetTextColor(e[1], e[2], e[3], 1)
	else

		local r, g, b = Nav.RGB("text")
		d.etaText:SetTextColor(r, g, b, 0.8)
	end
end




local function dialLayout(d, lk, showDist, noLabel)
	local dial, dist, label, eta = d.dial, d.distText, d.labelText, d.etaText
	local showLabel = lk.lines > 0 and not noLabel
	dist:SetShown(showDist)
	label:SetShown(showLabel)
	local edge, away, sign = "TOP", "BOTTOM", -1
	if lk.above then edge, away, sign = "BOTTOM", "TOP", 1 end
	dial:ClearAllPoints()
	dial:SetPoint(edge, d.frame, edge, 0, 0)
	dist:ClearAllPoints()
	label:ClearAllPoints()
	eta:ClearAllPoints()
	local prev, gap = dial, 12
	if showDist then
		dist:SetPoint(edge, prev, away, 0, sign * gap)
		prev, gap = dist, 5
	end
	local timer = d.timerText
	timer:ClearAllPoints()
	if d.timerOn then
		timer:SetPoint(edge, prev, away, 0, sign * (prev == dist and 4 or gap))
		prev, gap = timer, 5
	end
	if showLabel then
		label:SetPoint(edge, prev, away, 0, sign * gap)
		prev, gap = label, 4
	end
	eta:SetPoint(edge, prev, away, 0, sign * gap)

	local plate = d.backing
	plate:SetShown(lk.backing)
	if lk.backing then
		local r, g, b = Nav.RGB("shade")
		plate:SetVertexColor(r, g, b, lk.backingAlpha)
		d.plateAbove = lk.above
		fitPlate(d)
	end
end





local frame = CreateFrame("Frame", "NolvusQuestsNavArrow", UIParent)
frame:SetSize(WIDTH, DIAL + TEXT_H)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()

local D = buildDial(frame)
local dial, glow, body, facet, sheet, sheetSpec, halo, ring = D.dial, D.glow, D.body, D.facet, D.sheet, D.sheetSpec, D.halo, D.ring
local dart, dartEdge, skinDisc, skinRing, skinCheck, legIcon = D.dart, D.dartEdge, D.skinDisc, D.skinRing, D.skinCheck, D.legIcon
local distText, timerText, labelText, etaText = D.distText, D.timerText, D.labelText, D.etaText
local look = readLook({})



local mover = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
mover:SetColorTexture(Nav.Wash("mover"))
mover:Hide()




local grabOnDial = true
local function grabArea(onDial)
	grabOnDial = onDial
	local side = onDial and (WIDTH - DIAL) / 2 or 0
	local top, bottom = onDial and 0 or DIAL, onDial and TEXT_H or 0
	if look.above then top, bottom = bottom, top end
	frame:SetHitRectInsets(side, side, top, bottom)
	mover:ClearAllPoints()
	if onDial then
		mover:SetAllPoints(dial)
	elseif look.above then
		mover:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
		mover:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, DIAL)
	else
		mover:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -DIAL)
		mover:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	end
end
grabArea(true)

local UI_MEDIA = UI_DIR
local LEG_ICON = { hearth = "icon-hearth", teleport = "icon-use", fly = "icon-fly", boat = "icon-boat", zeppelin = "icon-boat", airship = "icon-boat",
	tram = "icon-boat", portal = "icon-gate", lift = "icon-lift" }






local HOURGLASS_HOLD, HOURGLASS_TURN = 0.45, 0.4
local glass = CreateFrame("Frame", nil, frame)
glass:SetSize(DIAL, DIAL)
glass:SetPoint("CENTER", dial, "CENTER")
glass:Hide()
local glassBody = glass:CreateTexture(nil, "ARTWORK", nil, 1)
glassBody:SetTexture(UI_MEDIA .. "hourglass")
glassBody:SetSize(DIAL * 0.8, DIAL * 0.8)
glassBody:SetPoint("CENTER")
local glassSand = glass:CreateTexture(nil, "ARTWORK")
glassSand:SetTexture(UI_MEDIA .. "hourglass-sand")
glassSand:SetAllPoints(glassBody)
local glassTime = 0
glass:SetScript("OnUpdate", ns.Safe(function(_, elapsed)
	glassTime = glassTime + elapsed
	local c = glassTime % (HOURGLASS_HOLD + HOURGLASS_TURN)
	local a = 0
	if c > HOURGLASS_HOLD then
		local p = (c - HOURGLASS_HOLD) / HOURGLASS_TURN
		p = p < 0.5 and 4 * p * p * p or 1 - (2 - 2 * p) ^ 3 / 2
		a = pi * p
	end
	glassBody:SetRotation(a)
	glassSand:SetRotation(a)
end))



local floorIcon = frame:CreateTexture(nil, "OVERLAY")
floorIcon:SetSize(12, 12)
floorIcon:SetPoint("RIGHT", distText, "LEFT", -3, 0)
floorIcon:Hide()

local Arrow = {
	frame = frame, dial = dial, mover = mover, body = body, facet = facet, glow = glow, sheet = sheet, sheetSpec = sheetSpec,
	sheet2 = D.sheet2, sheetSpec2 = D.sheetSpec2,
	ring = ring, halo = halo, legIcon = legIcon, distText = distText, timerText = timerText, labelText = labelText, etaText = etaText, floorIcon = floorIcon,
	dart = dart, dartEdge = dartEdge, skinRing = skinRing, skinCheck = skinCheck, skinDisc = skinDisc,
	glass = glass, glassBody = glassBody, glassSand = glassSand, backing = D.backing,
}


Arrow.skinParts = {
	dial = dial, body = body, glow = glow, dart = dart, dartEdge = dartEdge, ring = ring, halo = halo,
	distance = distText, label = labelText, eta = etaText, timer = timerText, travel = legIcon,
}
Nav.arrow = Arrow





local mode
local accum = 0
local curAngle = 0
local goalAngle = 0
local curBearing = 0
local turnVel = 0
local hasAngle = false
local byBearing = false






local function turnStep(cur, vel, goal, dt, rate)
	local diff = wrap(goal - cur)
	if abs(diff) <= 1e-4 and abs(vel) <= 1e-3 then return cur, 0 end
	local decay = exp(-rate * dt)
	local c = (vel - rate * diff) * dt
	local step = (c - diff) * decay + diff
	vel = (vel - rate * c) * decay
	if vel > MAX_TURN then vel = MAX_TURN elseif vel < -MAX_TURN then vel = -MAX_TURN end
	local cap = MAX_TURN * dt
	if step > cap then step = cap elseif step < -cap then step = -cap end
	return wrap(cur + step), vel
end

local function facing()
	local C = ns.Compat
	return C and C.GetPlayerFacing and C.GetPlayerFacing() or nil
end

local lastYards
local floorShown
local pulse = 0
local showEta = true
local routeSeen = -1
local loneSeen = -1
local WARN_SECONDS = 8
local warning, warnUntil
local style = "3d"












local ETA_EASE = 3
local ETA_HOLD = 0.75
local RUN_SPEED = 7
local CLOSE_EASE = 8
local CLOSE_FLOOR = 0.5
local CLOSE_SHOW = 0.2
local CLOSE_AWAY = -0.1


local CLOSE_PRIOR = 1 - exp(-1 / CLOSE_EASE)


local lastDist, closeMoving, closeNow, closeSum, closeWeight = nil, false, 0, CLOSE_PRIOR, CLOSE_PRIOR
local etaArrive, etaAt
local etaShown
local etaTarget, etaLeg, etaRun, etaTotal = nil, nil, 0, nil

local function etaStep(secs)
	if secs < 60 then return 1 elseif secs < 300 then return 5 elseif secs < 900 then return 15 end
	return 30
end


local function runSpeed()
	local C = ns.Compat
	local s = C and C.GetRunSpeed and C.GetRunSpeed()
	return s and s > 1 and s or RUN_SPEED
end

local function hideEta()
	etaShown, etaArrive = nil, nil
	etaText:Hide()
end




local function withTargetWarning(text)
	local t = Nav.GetTarget()
	local tw = t and t.warning
	if not tw then return text end
	return text ~= "" and (text .. "\n" .. tw) or tw
end



local function routeLabel(T)
	local text = withTargetWarning(T.CurrentLabel() or "")
	if not warning then return text end
	return text ~= "" and (text .. "\n" .. warning) or warning
end









local function itemNames(items)
	local C, out = ns.Compat, {}
	for _, id in ipairs(type(items) == "table" and items or {}) do
		local n = C and C.GetItemName and C.GetItemName(id)
		if n and n ~= "" then out[#out + 1] = n end
		if #out == 3 then break end
	end
	if #out == 0 then return nil end
	if #out == 1 then return out[1] end
	local s = out[1]
	for i = 2, #out - 1 do s = string.format(L["%s, %s"], s, out[i]) end
	return string.format(L["%s and %s"], s, out[#out])
end
function Arrow.RoamLines(roam)
	if type(roam) ~= "table" or type(roam.name) ~= "string" then return nil end
	local format = string.format
	local near = roam.near and roam.place and roam.zone

	local function say(named, nearKey, ...)
		if near then return format(nearKey, roam.place, roam.zone, ...) end
		return format(named, roam.name, ...)
	end
	if roam.verb == "fish" then
		local first = roam.level and format(L["Fish here until %d"], roam.level) or L["Fish here"]
		return first, near and format(L["%s, %s"], roam.place, roam.zone) or roam.name
	end
	if roam.verb == "skin" then
		if type(roam.what) == "string" then return say(L["Roam %s for %s"], L["Roam near %s, %s, for %s"], roam.what), L["Loot, then skin them"] end
		local lv = type(roam.levels) == "table" and roam.levels or nil
		local first

		local N, names = ns.Nodes, {}
		for _, npc in ipairs(type(roam.beasts) == "table" and roam.beasts or {}) do
			local n = N and N.KindName and N.KindName(-npc)
			if n and n ~= "" then names[#names + 1] = n end
		end
		if names[1] then

			local s = names[1]
			if #names == 2 then s = format(L["%s and %s"], s, names[2]) end
			if #names > 2 then s = format(L["%s and %d more"], s, #names - 1) end
			return say(L["Roam %s for %s"], L["Roam near %s, %s, for %s"], s), L["Loot, then skin them"]
		end
		if lv and lv.min and lv.max and lv.max > lv.min then
			first = say(L["Roam %s for beasts (level %d-%d)"], L["Roam near %s, %s, for beasts (level %d-%d)"], lv.min, lv.max)
		elseif lv and lv.min then
			first = say(L["Roam %s for beasts (level %d)"], L["Roam near %s, %s, for beasts (level %d)"], lv.min)
		else
			first = say(L["Roam %s for beasts"], L["Roam near %s, %s, for beasts"])
		end
		return first, L["Loot, then skin them"]
	end
	local what = type(roam.what) == "string" and roam.what or itemNames(roam.items)
	local first
	if what then
		first = say(L["Roam %s for %s"], L["Roam near %s, %s, for %s"], what)
	elseif roam.verb == "herb" then
		first = say(L["Roam %s for herbs"], L["Roam near %s, %s, for herbs"])
	else
		first = say(L["Roam %s for ore"], L["Roam near %s, %s, for ore"])
	end


	if roam.pair then return first, L["Herbs and veins show on your minimap"] end
	return first, roam.verb == "herb" and L["Herbs show on your minimap"] or L["Veins show on your minimap"]
end


Arrow.ROAM_LINE = { mine = 186, herb = 182, skin = 393, fish = 356 }
Arrow.ROAM_BREATH = math.pi
Arrow.ROAM_GLYPH = 0.44
function Arrow.RoamGlyph(verb)
	local UI = ns.UI
	local name = verb and UI and UI.PROFESSION_GLYPH and UI.PROFESSION_GLYPH[Arrow.ROAM_LINE[verb] or 0]
	return name and ("prof-" .. name) or nil
end


local function roamLines()
	local E = ns.Engine
	local roam = E and E.AreaRoam and E.AreaRoam()
	if type(roam) ~= "table" then return nil end
	local t, KC = Nav.GetTarget(), ns.KindCraft
	local guide = t and t.stepIndex and E.GetGuide and E.GetGuide()
	local step = guide and guide.steps and guide.steps[t.stepIndex]
	local goal = step and step.goals and step.goals[t.goalIndex]
	local what = goal and goal.t == "skill" and KC and KC.GatherObject and KC.GatherObject({ index = t.stepIndex, title = step.title }, goal, nil, 2) or nil
	local c = roam.i and goal and goal.candidates and goal.candidates[roam.i]
	if c and c.near and KC and KC.AreaParts then


		local place, zone, near = KC.AreaParts(c)
		if near then
			roam = { name = roam.name, place = place, zone = zone, near = true, verb = roam.verb, pair = roam.pair, items = roam.items, levels = roam.levels, level = roam.level,
				beasts = roam.beasts }
		end
	end
	roam.what = what
	return Arrow.RoamLines(roam)
end



local roamWide = false
local function roamWidth(on)
	if not on and not roamWide then return end
	roamWide = on
	local w = on and frame:GetWidth() or 0
	distText:SetWidth(w)
	etaText:SetWidth(w)
	distText:SetWordWrap(on)
	etaText:SetWordWrap(on)
	if on then
		hudFont(distText, "body", "semibold", textSize(14, look.labelSize), look)
	else
		dialText(D, look)
	end
end

local tintR, tintG, tintB = Nav.RGB("arrow")


local function etaColor()
	local e = look.etaColor
	if e then
		etaText:SetTextColor(e[1], e[2], e[3], 1)
	else
		local r, g, b = Nav.RGB("text")
		etaText:SetTextColor(r, g, b, 0.8)
	end
end

local function skinStyle() return isSkin(style) end

local function setRotation(a) dialRotate(D, a) end

local function showArrow(on) dialShowArrow(D, on, look) end


local function travelDistColor()
	local c = look.distColor
	if c then distText:SetTextColor(c[1], c[2], c[3]) else distText:SetTextColor(Nav.RGB("text")) end
end




local waitShown = -1
local function syncWait(T)
	local leg = T and T.CurrentLeg and T.CurrentLeg()
	local wait = leg and T.LegWait and T.LegWait(leg)
	local secs = wait and wait > 0 and math.ceil(wait - 1e-6) or 0
	if secs == waitShown then return end
	waitShown = secs
	distText:SetText(secs > 0 and T.WaitText(leg) or (T and T.CurrentLabel() or ""))
	legIcon:SetDesaturated(secs > 0)
end

local routingPointed = false

local function setMode(m)
	if m == mode then return end
	mode = m
	if m == "travel" then D.near = nil end
	turnVel = 0
	if roamWide and m ~= "roam" then roamWidth(false) end
	local travel, done, act, idle = m == "travel", m == "arrived" or m == "arrived-underwater" or m == "search" or m == "roam", m == "instruction", m == "idle"

	local routing = m == "routing"
	dial:SetShown(travel or done or act or idle or routing)
	grabArea(travel or done or act or idle or routing)
	showArrow(travel)
	routingPointed = false
	dialArrival(D, done, look)
	if act then halo:SetShown(look.glow) end
	legIcon:SetAlpha(1)
	legIcon:SetShown(act)
	dialLayout(D, look, not travel or look.distance)
	lastYards = nil
	lastDist, closeMoving, closeNow, closeSum, closeWeight = nil, false, 0, CLOSE_PRIOR, CLOSE_PRIOR
	hideEta()
	if m == "submerged" or m == "arrived-underwater" or m == "water-depth" then
		local t = Nav.GetTarget()
		labelText:SetText(t and t.label or "")
		routeSeen = -2
	end
	if done then
		pulse = 0


		ring:SetTexture(MEDIA .. "arrived")
		D.noCheck = nil
		distText:SetTextColor(Nav.RGB("arrowNearText"))


		distText:SetText(m == "search" and L["Search here"] or m == "arrived-underwater" and L["Arrived underwater"] or L["Arrived"])
		if m == "search" then
			etaColor()
			etaText:SetText(L["Click the arrow for the next spot"])
			etaText:Show()
		elseif m == "roam" then


			local first, second = roamLines()
			roamWidth(true)

			dialLayout(D, look, not travel or look.distance, true)
			distText:SetText(first or L["Arrived"])
			etaColor()
			etaText:SetText(second or "")
			etaText:SetShown(second ~= nil)
			local E = ns.Engine
			local roam = E and E.AreaRoam and E.AreaRoam()
			local glyph = Arrow.RoamGlyph(roam and roam.verb)
			if glyph then
				ring:SetTexture(MEDIA .. "arrived-ring")
				legIcon:SetTexture(UI_MEDIA .. glyph)
				legIcon:SetSize(DIAL * Arrow.ROAM_GLYPH, DIAL * Arrow.ROAM_GLYPH)
				legIcon:SetTexCoord(0, 1, 0, 1)
				legIcon:SetVertexColor(Nav.RGB("arrowNear"))
				legIcon:SetAlpha(1)
				legIcon:Show()

				skinCheck:Hide()
				D.noCheck = true
				Arrow.roamT = 0
			end
		end
	elseif m == "far" then
		local r, g, b = Nav.RGB("place")
		distText:SetTextColor(r, g, b, 1)
		distText:SetText(Nav.GetTargetZoneName() or L["Unknown zone"])
		etaColor()
		etaText:SetText(L["On another continent"])
		etaText:Show()
	elseif m == "water-depth" then
		distText:SetTextColor(Nav.RGB("text"))
	elseif m == "submerged" then
		distText:SetTextColor(Nav.RGB("text"))
		distText:SetText(L["Under water nearby: swim down to it"])
	elseif m == "routing" then
		distText:SetTextColor(Nav.RGB("textDim"))
		distText:SetText(L["Finding a walking route"])
	elseif m == "unmapped" then
		distText:SetTextColor(Nav.RGB("textDim"))
		distText:SetText("")
		lastYards = nil
	elseif m == "nopos" then

		distText:SetTextColor(Nav.RGB("textDim"))
		distText:SetText(L["No position here"])
	elseif act then

		local T = Nav.travel
		local leg = T and T.CurrentLeg and T.CurrentLeg()
		legIcon:SetSize(DIAL * 0.6, DIAL * 0.6)
		local r, g, b = Nav.RGB("arrow")

		local icon = leg and T.LegIcon and T.LegIcon(leg)
		if icon then
			legIcon:SetTexture(icon)
			legIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			legIcon:SetVertexColor(1, 1, 1, 1)
		else
			legIcon:SetTexture(UI_MEDIA .. (leg and LEG_ICON[leg.kind] or "icon-goto"))
			legIcon:SetTexCoord(0, 1, 0, 1)
			legIcon:SetVertexColor(r, g, b, 1)
		end
		local hr, hg, hb = glowRGB(r, g, b)
		halo:SetVertexColor(hr, hg, hb, min(1, 0.45 * look.glowStrength))
		distText:SetTextColor(Nav.RGB("arrowText"))
		waitShown = -1
		syncWait(T)
		local target = Nav.GetTarget()
		labelText:SetText(target and target.label or "")
		etaColor()
	elseif idle then


		local r, g, b = Nav.RGB("textDim")
		local own = skinStyle()
		local t = own and skinRing or ring
		t:SetVertexColor(r, g, b, 0.35)
		ring:SetSize(DIAL, DIAL)
		t:Show()
		distText:SetTextColor(r, g, b)
		distText:SetText(L["No waypoint"])
	else
		travelDistColor()
		etaColor()
		local T = Nav.travel
		if T and T.Active() then labelText:SetText(routeLabel(T)) end
	end
end

local function tint(r, g, b)
	tintR, tintG, tintB = r, g, b
	dialTint(D, r, g, b, look)
end


local function applyColor(dist, radius)
	local r, g, b, near = blend(style, dist, radius, look)
	if near == D.near and r == tintR and g == tintG and b == tintB then return end
	D.near = near
	tint(r, g, b)
end


local function applyStyle(new)
	if new == style then return end
	style = new
	D.style = new
	D.shownFrame, D.nextFrame, D.mix = -1, -1, -1
	showArrow(mode == "travel")
	setRotation(curAngle)
	tint(tintR, tintG, tintB)
end



local function applyLook()
	readLook(look)
	dialText(D, look)
	dialLayout(D, look, mode ~= "travel" or look.distance, mode == "roam")
	grabArea(grabOnDial)
	etaColor()
	if mode == "travel" then
		showArrow(true)
		tint(tintR, tintG, tintB)
		travelDistColor()
	elseif mode == "arrived" or mode == "arrived-underwater" or mode == "submerged" or mode == "water-depth" or mode == "search" or mode == "instruction" or mode == "idle" or mode == "roam" then
		local m = mode
		mode = nil
		setMode(m)
	end
end





local function shouldShow()
	return ns.Get("nav.arrow") and not ns.ArrowHidden() and not Nav.HiddenWithGuide() and Nav.GetTarget() ~= nil
		and not Nav.TomTomArrowGuides() and not Nav.HandedOff()
		and not (ns.Get("nav.arrowToFollower") and Nav.FollowerShows and Nav.FollowerShows())
end



local function idleShown()
	if ns.Get("nav.arrowNoTarget") ~= "dim" or not ns.Get("nav.arrow") or Nav.GetTarget() ~= nil or Nav.HiddenWithGuide() then return false end
	local C = ns.Compat
	if C and ((C.IsInInstance and C.IsInInstance()) or (C.IsOnTaxi and C.IsOnTaxi())) then return false end
	return true
end


local function showSeconds(secs, total)
	local now = GetTime()
	local T = Nav.travel
	local leg = T and T.CurrentLeg and T.CurrentLeg() or false
	local target, run = Nav.GetTarget(), runSpeed()
	if not etaArrive or target ~= etaTarget or leg ~= etaLeg or total ~= etaTotal or abs(run - etaRun) > 0.05 then
		etaTarget, etaLeg, etaTotal, etaRun = target, leg, total, run
		etaArrive, etaShown = now + secs, nil
	else
		etaArrive = etaArrive + (now + secs - etaArrive) * min(1, (now - etaAt) / ETA_EASE)
	end
	etaAt = now
	local left = etaArrive - now
	if left < 0 then left = 0 end
	local step = etaStep(left)
	if not etaShown or abs(left - etaShown) >= ETA_HOLD * step then
		local q = floor(left / step + 0.5) * step
		if q ~= etaShown then
			etaShown = q
			etaText:SetFormattedText(total and L["%d:%02d total"] or "%d:%02d", floor(q / 60), q % 60)
		end
	end
	etaText:Show()
end






local function syncLabel(T, routed)
	local leg = not routed and T ~= nil and T.CurrentLeg and T.CurrentLeg()
	local lone = leg and leg.kind == "walk" or false
	if warning and (not (routed or lone) or GetTime() >= warnUntil) then
		warning = nil
		routeSeen = -2
	end
	if routed then
		if T.version ~= routeSeen then
			routeSeen = T.version
			local w = T.TakeWarning and T.TakeWarning()
			if w then warning, warnUntil = w, GetTime() + WARN_SECONDS end
			labelText:SetText(routeLabel(T))
			if mode == "instruction" then mode = nil end
		end
		return
	end
	if lone and T.version ~= loneSeen then
		loneSeen = T.version
		local w = T.TakeWarning and T.TakeWarning()
		if w then warning, warnUntil, routeSeen = w, GetTime() + WARN_SECONDS, -2 end
	end
	if routeSeen ~= -1 then
		routeSeen = -1
		local target = Nav.GetTarget()
		local text = withTargetWarning(target and target.label or "")
		if warning then text = text ~= "" and (text .. "\n" .. warning) or warning end
		labelText:SetText(text)
	end
end


local function sample(elapsed)
	if not shouldShow() then
		if idleShown() then
			setMode("idle")
			return true
		end
		frame:Hide()
		return false
	end
	local state, dist, angle, _, _, measured = Nav.Sample()
	if Nav.IsHiddenState(state) then
		frame:Hide()
		return false
	end
	local hint = (state == "travel" or state == "unmapped") and Nav.FloorHint and Nav.FloorHint() or nil
	if hint ~= floorShown then
		floorShown = hint
		if hint then
			floorIcon:SetTexture(UI_MEDIA .. (hint == "up" and "chevron-up" or "chevron-down"))
			floorIcon:SetVertexColor(Nav.RGB("text"))
		end
		floorIcon:SetShown(hint ~= nil)
	end
	local T = Nav.travel
	local routed = T ~= nil and T.Active() or false
	if state == "water-depth" then
		setMode(state)
		local yards = floor(dist + .5)
		if lastYards ~= yards then
			lastYards = yards
			distText:SetFormattedText(L["%d yd below you: swim down"], yards)
		end
		return true
	end
	if state == "submerged" or state == "arrived-underwater" then
		setMode(state)
		return true
	end
	syncLabel(T, routed)

	if state == "arrived" then
		local t = Nav.GetTarget()
		if t and t.roam and roamLines() then
			setMode("roam")
			return true
		end
	end
	if state == "far" or state == "arrived" or state == "search" or state == "nopos" or state == "unmapped" then
		setMode(state)
		if state == "unmapped" then

			local dn, dw = Nav.TargetOffset()
			local yards = dn and floor(sqrt(dn * dn + dw * dw) + 0.5)
			if yards ~= lastYards then
				lastYards = yards
				distText:SetText(yards and ns.FormatDistance(yards) or "")
			end
		end
		return true
	end
	if state == "instruction" then
		setMode("instruction")
		syncWait(T)
		local secs = showEta and T.Remaining(nil)
		if secs then showSeconds(secs, true) else hideEta() end
		return true
	end

	local routing = state == "routing"
	setMode(routing and "routing" or "travel")

	if routing and angle and not routingPointed then
		routingPointed = true
		showArrow(true)
	end
	if angle then
		local f = facing()
		local bearing = f and wrap(angle + f) or angle
		if not hasAngle or byBearing ~= (f ~= nil) then
			byBearing = f ~= nil
			curBearing, hasAngle, turnVel = bearing, true, 0
			curAngle = angle
			setRotation(curAngle)
		end
		goalAngle = bearing
	end

	if routing then return true end

	local yards = floor(dist + 0.5)
	if yards ~= lastYards then
		lastYards = yards
		distText:SetText(ns.FormatDistance(yards))
	end
	local target = Nav.GetTarget()
	applyColor(dist, target and target.r or Nav.DEFAULT_RADIUS)

	if showEta then
		if routed then

			local secs = T.Remaining(dist, measured)
			if secs then showSeconds(secs, true) else hideEta() end
			return true
		end










		local run = runSpeed()
		if elapsed > 0 then
			local moved = lastDist ~= nil and dist ~= lastDist
			if moved and closeMoving then
				local f = (lastDist - dist) / elapsed / run
				if f > 1 then f = 1 elseif f < -1 then f = -1 end
				closeNow = closeNow + (f - closeNow) * min(1, elapsed * 2)
				if f > CLOSE_SHOW then
					local a = min(1, elapsed / CLOSE_EASE)
					closeSum = closeSum + (f - closeSum) * a
					closeWeight = closeWeight + (1 - closeWeight) * a
				end
			end
			lastDist, closeMoving = dist, moved
		end
		if closeNow > CLOSE_SHOW or etaShown and closeNow > CLOSE_AWAY then
			showSeconds(dist / (run * max(min(closeSum / closeWeight, 1), CLOSE_FLOOR)), false)
		else
			hideEta()
		end
	end
	return true
end





local STILL_INTERVAL = 0.1
local still = { at = nil }
local function stillSince()
	if mode == "routing" then return false end

	local x, y, _, c
	if UnitPosition then x, y, _, c = UnitPosition("player") end
	local T = Nav.travel
	local f, t, v = facing(), Nav.GetTarget(), T and T.version
	local same = still.at ~= nil and c == still.c and x == still.x and y == still.y and f == still.f and t == still.t and v == still.v
	still.at, still.c, still.x, still.y, still.f, still.t, still.v = true, c, x, y, f, t, v
	return same
end

frame:SetScript("OnUpdate", ns.Safe(function(_, elapsed)


	if mode == "idle" then return end
	accum = accum + elapsed
	if accum >= SAMPLE_INTERVAL and (accum >= STILL_INTERVAL or not stillSince()) then
		local step = accum
		accum = 0
		if not sample(step) then return end
	end
	if (mode == "travel" or mode == "routing") and hasAngle then
		if not byBearing and abs(turnVel) < 1e-4 and abs(wrap(goalAngle - curBearing)) < 1e-4 then return end
		curBearing, turnVel = turnStep(curBearing, turnVel, goalAngle, elapsed, look.turnRate)
		local f = byBearing and facing()
		local shown = f and wrap(curBearing - f) or curBearing
		if abs(wrap(shown - curAngle)) > 1e-4 then
			curAngle = shown
			setRotation(curAngle)
		end
	elseif mode == "arrived" or mode == "arrived-underwater" or mode == "search" or mode == "roam" then
		if look.pulse then
			pulse = pulse + elapsed
			dialPulse(D, pulse)
		end

		if mode == "roam" and Arrow.roamT and legIcon:IsShown() then
			local A = ns.Anim
			if A and A.Reduced and A.Reduced() then
				legIcon:SetAlpha(1)
			else
				Arrow.roamT = Arrow.roamT + elapsed
				legIcon:SetAlpha(0.7 + 0.3 * (0.5 + 0.5 * math.cos(Arrow.roamT * Arrow.ROAM_BREATH)))
			end
		end
	end
end))

frame:SetScript("OnShow", function()
	accum, hasAngle, etaArrive = 0, false, nil
end)


ns.WatchSight(frame, "arrow")





local function applyPosition()
	frame:ClearAllPoints()
	local pos = ns.Get("nav.arrowPos")
	if type(pos) == "table" and type(pos.point) == "string" then
		frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, tonumber(pos.x) or 0, tonumber(pos.y) or 0)
	else
		frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
	end
end

function Nav.ResetArrowPosition()
	ns.Set("nav.arrowPos", nil)
end


ns.DragWindow(frame, frame, { locked = function() return ns.DragLocked() end, onStop = function(self)
	local point, _, relPoint, x, y = self:GetPoint(1)
	if point then ns.Set("nav.arrowPos", { point = point, relPoint = relPoint, x = x, y = y }) end
end })

frame:SetScript("OnEnter", function(self)
	mover:SetShown(not ns.DragLocked())
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:SetText(L["Nolvus arrow"])
	GameTooltip:AddLine(ns.Get("ui.lockHud") and L["Shift-drag to move."] or L["Drag to move."], Nav.RGB("text"))
	local target = Nav.GetTarget()
	if target and target.spots then GameTooltip:AddLine(L["Click for the next spot."], Nav.RGB("text")) end
	if ns.Theme then ns.Theme.TipDots(GameTooltip) end
	GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
	mover:Hide()
	GameTooltip:Hide()
end)



local dragged = false
frame:HookScript("OnMouseDown", function() dragged = false end)
frame:SetScript("OnDragStart", function() dragged = true end)
frame:HookScript("OnMouseUp", function(_, button)
	if button == "LeftButton" and not dragged and not ns.DragMoved(frame) then Nav.NextSpot() end
end)


local inCombat = InCombatLockdown and InCombatLockdown() and true or false
local function applyAlpha()
	local a = clamp(ns.Get("nav.arrowAlpha"), 0.1, 1, 1)
	if inCombat then a = a * clamp(ns.Get("nav.arrowCombatAlpha"), 0, 1, 1) end
	frame:SetAlpha(a)
end
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function() inCombat = true; applyAlpha() end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() inCombat = false; applyAlpha() end)

function Arrow:OnSettings()
	frame:SetScale(clamp(ns.Get("nav.arrowScale"), 0.5, 2, 1))
	applyAlpha()
	lastYards = nil
	showEta = ns.Get("nav.arrowEta") and true or false
	if not showEta and mode == "travel" then hideEta() end
	applyStyle(Arrow.StyleFor(ns.Get("nav.arrowStyle")))
	applyLook()
	applyPosition()
	self:Refresh()
end


function Arrow.StyleFor(v)
	if v == "skin" or v == nil then
		local Theme = ns.Theme

		local own = Theme and Theme.SkinArrowStyle and Theme.SkinArrowStyle()
		if own then return own end
		return SKIN_ARROW[Theme and Theme.SkinKey and Theme.SkinKey() or "nolvusquests"] or "3d"
	end
	if v == "flat" or v == "halo" or v == "hearth" then return v end
	return "3d"
end







local timerShown
local function syncTimer()
	local T = ns.Timed
	local text
	if T then
		local target = Nav.GetTarget()
		local q = target and target.quest
		text = q and T.Countdown(q)
		if not text then
			q = T.Soonest()
			text = q and T.Countdown(q)
		end
	end
	if text == timerShown then return end
	local was = timerShown ~= nil
	timerShown = text
	if text then timerText:SetText(text) end
	if was ~= (text ~= nil) then
		timerText:SetShown(text ~= nil)
		D.timerOn = text ~= nil
		dialLayout(D, look, mode ~= "travel" or look.distance, mode == "roam")
	end
end
Arrow.SyncTimer = syncTimer
ns.On("QUEST_TIMER", syncTimer)

function Arrow:OnTheme()
	readSkinDart()
	applyStyle(Arrow.StyleFor(ns.Get("nav.arrowStyle")))
	readLook(look)
	dialText(D, look)
	etaColor()
	Nav.SetHudFont(timerText, "small", skinStyle() and 11 or 12)

	timerShown = nil
	timerText:Hide()
	D.timerOn = false
	dialLayout(D, look, mode ~= "travel" or look.distance)
	syncTimer()
	mover:SetColorTexture(Nav.Wash("mover"))
	local m = mode
	mode = nil
	if m then setMode(m) end
	local Theme = ns.Theme
	if Theme and Theme.SkinHook then Theme.SkinHook("arrow", frame, style, Arrow.skinParts) end
end

function Arrow:OnTarget(target)
	labelText:SetText(target and target.label or "")
	mode, hasAngle, routeSeen, loneSeen, warning = nil, false, -1, -1, nil
	syncTimer()
	self:Refresh()
end


function Arrow:Refresh()
	if frame:IsShown() then
		sample(0)
	elseif shouldShow() then
		local state = Nav.Sample()
		if not Nav.IsHiddenState(state) then
			frame:Show()
			sample(0)
		end
	elseif idleShown() then
		frame:Show()
		sample(0)
	end
end


ns.On("AREA_CHANGED", function()
	if mode == "roam" then mode = nil end
	Arrow:Refresh()
end)



function Arrow.SetBusy(on)
	on = on and true or false
	if on == glass:IsShown() then return end
	if on then
		glassTime = 0
		glassBody:SetVertexColor(Nav.RGB("text"))
		glassSand:SetVertexColor(Nav.RGB("arrow"))
	end
	glass:SetShown(on)
	local a = on and 0 or 1
	dial:SetAlpha(a)
	distText:SetAlpha(a)
	labelText:SetAlpha(a)
	etaText:SetAlpha(a)
	timerText:SetAlpha(a)
end

function Arrow.IsBusy()
	return glass:IsShown()
end

ns.On("CATCH_UP", function(on) Arrow.SetBusy(on) end)

function Arrow.GetMode()
	return frame:IsShown() and mode or nil
end

function Arrow.GetAngle()
	return curAngle
end



function Arrow.GetTurn()
	return curBearing, goalAngle, turnVel
end
Arrow.TurnStep = turnStep
Arrow.Turns = TURN

function Arrow.GetStyle()
	return style
end


function Arrow.GetFrame()
	if style ~= "3d" or D.shownFrame < 0 then return nil end
	return D.shownFrame
end







Arrow.DIAL, Arrow.WIDTH, Arrow.HEIGHT = DIAL, WIDTH, DIAL + TEXT_H
Arrow.BuildDial = buildDial
Arrow.ReadLook = readLook
Arrow.PulseDial = dialPulse
Arrow.ReadSkin = readSkinDart




function Arrow.PaintDial(d, lk, s, state, angle, dist, label, eta)
	if s ~= d.style then d.style, d.shownFrame, d.nextFrame, d.mix = s, -1, -1, -1 end
	local travel = state == "travel"
	d.dial:Show()
	dialText(d, lk)
	dialLayout(d, lk, not travel or lk.distance)
	dialShowArrow(d, travel, lk)
	dialArrival(d, not travel, lk)
	d.legIcon:Hide()
	if travel then
		local r, g, b, near = blend(s, dist, Nav.DEFAULT_RADIUS or 8, lk)
		d.near = near
		dialRotate(d, angle or 0)
		dialTint(d, r, g, b, lk)
		d.distText:SetText(ns.FormatDistance(floor(dist + 0.5)))
		local c = lk.distColor
		if c then d.distText:SetTextColor(c[1], c[2], c[3]) else d.distText:SetTextColor(Nav.RGB("text")) end
	else
		d.distText:SetTextColor(Nav.RGB("arrowNearText"))
		d.distText:SetText(L["Arrived"])
	end
	d.labelText:SetText(label or "")
	if travel and eta and ns.Get("nav.arrowEta") then
		d.etaText:SetFormattedText("%d:%02d", floor(eta / 60), eta % 60)
		d.etaText:Show()
	else
		d.etaText:Hide()
	end
end

Nav.RegisterModule(Arrow)
