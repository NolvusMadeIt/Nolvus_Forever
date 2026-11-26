local ADDON, ns = ...
local Nav = ns.Nav
local L = ns.L

local exp, sin, abs, floor, min, max, pi = math.exp, math.sin, math.abs, math.floor, math.min, math.max, math.pi
local wrap = Nav.WrapAngle
local MEDIA = Nav.MEDIA

local SAMPLE_INTERVAL = 0.05
local DAMPING = 12
local MAX_TURN = 3.5
local CLOSE_RANGE = 250
local DIAL = 64

local FRAMES, COLS, CELL, SHEET = 100, 10, 102, 1024
local TWO_PI = 2 * pi
local STEP = TWO_PI / FRAMES
local SPRITE = DIAL * 1.5

ns.RegisterDefaults("nav", { arrowStyle = "skin" })

local SKIN_ARROW = { nolvus = "3d", halo = "halo", forever = "hearth" }
local DART = 54
local DART_NEAR = 43.7
local SKIN_RING = 48
local EDGE = { halo = { 0.09, 0.075, 0.055 }, haloNear = { 0.043, 0.102, 0.047 }, hearth = { 0.165, 0.102, 0 } }

function Nav.ArrowFrame(angle)
	return floor((angle % TWO_PI) / STEP + 0.5) % FRAMES
end

function Nav.ArrowFrameCoords(index)
	local col = index % COLS
	local row = (index - col) / COLS
	return col * CELL / SHEET, (col + 1) * CELL / SHEET, row * CELL / SHEET, (row + 1) * CELL / SHEET
end

local WIDTH, TEXT_H = 200, 66

local frame = CreateFrame("Frame", "NolvusNavArrow", UIParent)
frame:SetSize(WIDTH, DIAL + TEXT_H)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()

local dial = CreateFrame("Frame", nil, frame)
dial:SetSize(DIAL, DIAL)
dial:SetPoint("TOP", frame, "TOP", 0, 0)

local mover = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
mover:SetColorTexture(Nav.Wash("mover"))
mover:Hide()

local function grabArea(onDial)
	local side = onDial and (WIDTH - DIAL) / 2 or 0
	frame:SetHitRectInsets(side, side, onDial and 0 or DIAL, onDial and TEXT_H or 0)
	mover:ClearAllPoints()
	if onDial then
		mover:SetAllPoints(dial)
	else
		mover:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -DIAL)
		mover:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	end
end
grabArea(true)

local glow = dial:CreateTexture(nil, "BACKGROUND")
glow:SetTexture(MEDIA .. "arrow-glow")
glow:SetSize(DIAL * 1.25, DIAL * 1.25)
glow:SetPoint("CENTER")
glow:SetBlendMode("ADD")

local body = dial:CreateTexture(nil, "ARTWORK")
body:SetTexture(MEDIA .. "arrow")
body:SetAllPoints()

local facet = dial:CreateTexture(nil, "ARTWORK", nil, 1)
facet:SetTexture(MEDIA .. "arrow-facet")
facet:SetAllPoints()

local sheet = dial:CreateTexture(nil, "ARTWORK")
sheet:SetTexture(MEDIA .. "arrow3d")
sheet:SetSize(SPRITE, SPRITE)
sheet:SetPoint("CENTER")

local sheetSpec = dial:CreateTexture(nil, "ARTWORK", nil, 2)
sheetSpec:SetTexture(MEDIA .. "arrow3d-spec")
sheetSpec:SetSize(SPRITE, SPRITE)
sheetSpec:SetPoint("CENTER")
sheetSpec:SetBlendMode("ADD")

local halo = dial:CreateTexture(nil, "BACKGROUND")
halo:SetTexture(MEDIA .. "glow")
halo:SetSize(DIAL * 1.4, DIAL * 1.4)
halo:SetPoint("CENTER")
halo:SetBlendMode("ADD")

local ring = dial:CreateTexture(nil, "ARTWORK")
ring:SetTexture(MEDIA .. "arrived")
ring:SetSize(DIAL, DIAL)
ring:SetPoint("CENTER")

local UI_DIR = "Interface\\AddOns\\" .. ADDON .. "\\Media\\UI\\"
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

local UI_MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\UI\\"
local LEG_ICON = { hearth = "icon-hearth", teleport = "icon-use", fly = "icon-fly", boat = "icon-boat", zeppelin = "icon-boat",
	tram = "icon-boat", portal = "icon-gate", lift = "icon-lift" }
local legIcon = dial:CreateTexture(nil, "ARTWORK")
legIcon:SetSize(DIAL * 0.6, DIAL * 0.6)
legIcon:SetPoint("CENTER")
legIcon:Hide()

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

local distText = frame:CreateFontString(nil, "OVERLAY")
distText:SetPoint("TOP", dial, "BOTTOM", 0, -12)
distText:SetJustifyH("CENTER")

local labelText = frame:CreateFontString(nil, "OVERLAY")
labelText:SetPoint("TOP", distText, "BOTTOM", 0, -5)
labelText:SetWidth(200)
labelText:SetJustifyH("CENTER")
labelText:SetWordWrap(true)
labelText:SetMaxLines(3)

local etaText = frame:CreateFontString(nil, "OVERLAY")
etaText:SetPoint("TOP", labelText, "BOTTOM", 0, -4)
etaText:SetJustifyH("CENTER")

local floorIcon = frame:CreateTexture(nil, "OVERLAY")
floorIcon:SetSize(12, 12)
floorIcon:SetPoint("RIGHT", distText, "LEFT", -3, 0)
floorIcon:Hide()
local UI_MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\UI\\"

local Arrow = {
	frame = frame, dial = dial, mover = mover, body = body, facet = facet, glow = glow, sheet = sheet, sheetSpec = sheetSpec,
	ring = ring, halo = halo, legIcon = legIcon, distText = distText, labelText = labelText, etaText = etaText, floorIcon = floorIcon,
	dart = dart, dartEdge = dartEdge, skinRing = skinRing, skinCheck = skinCheck, skinDisc = skinDisc,
	glass = glass, glassBody = glassBody, glassSand = glassSand,
}
Nav.arrow = Arrow

---------------------------------------------------------------------------
-- State (all scalars: nothing is allocated per frame)
---------------------------------------------------------------------------

local mode
local accum = 0
local curAngle = 0
local goalAngle = 0
local curBearing = 0
local hasAngle = false
local byBearing = false

local function facing()
	local C = ns.Compat
	return C and C.GetPlayerFacing and C.GetPlayerFacing() or nil
end
local lastYards, lastEta
local floorShown
local lastDist, closeSpeed = nil, 0
local pulse = 0
local showEta = true
local routeSeen = -1
local loneSeen = -1
local WARN_SECONDS = 8
local warning, warnUntil
local style = "3d"
local shownFrame = -1

local MAP_DIR = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Map\\"
local KIND_TAG = {
	turnin = { "quest-turnin", "255:214:115", "Quest Turn-In" },
	accept = { "quest-available", "255:214:115", "Quest Pickup" },
	kill = { "kill", "245:115:115", "Kill" },
	collect = { "loot", "199:173:255", "Collect" },
	loot = { "loot", "199:173:255", "Loot" },
	use = { "use", "199:173:255", "Use Item" },
	interact = { "use", "245:173:133", "Interact" },
	vendor = { "vendor", "199:173:255", "Vendor" },
}

local function tagged(t)
	if not t then return "" end
	local label = t.label or ""
	local k = KIND_TAG[t.kind]
	if not k or label == "" then return label end
	return "|T" .. MAP_DIR .. "icon-" .. k[1] .. ":16:16:0:0:64:64:0:64:0:64:" .. k[2] .. "|t " .. label .. "\n(" .. L[k[3]] .. ")"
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

local tintR, tintG, tintB = Nav.RGB("arrow")

local function etaColor()
	local r, g, b = Nav.RGB("text")
	etaText:SetTextColor(r, g, b, 0.8)
end

local function skinStyle() return style == "halo" or style == "hearth" end

local function setRotation(a)
	if skinStyle() then
		dart:SetRotation(a)
		dartEdge:SetRotation(a)
	elseif style == "3d" then
		local f = Nav.ArrowFrame(a)
		if f ~= shownFrame then
			shownFrame = f
			local l, r, t, b = Nav.ArrowFrameCoords(f)
			sheet:SetTexCoord(l, r, t, b)
			sheetSpec:SetTexCoord(l, r, t, b)
		end
	else
		body:SetRotation(a)
		facet:SetRotation(a)
		glow:SetRotation(a)
	end
end

local function showArrow(on)
	local flat = on and style == "flat"
	local solid = on and style == "3d"
	local own = on and skinStyle()
	body:SetShown(flat)
	facet:SetShown(flat)
	glow:SetShown(flat)
	sheet:SetShown(solid)
	sheetSpec:SetShown(solid)
	dart:SetShown(own)
	dartEdge:SetShown(own)
end

local SKIN_CHECK_AFTER = 0.6
local function showSkinArrival(on)
	local own = on and skinStyle()
	skinRing:SetShown(own)
	skinDisc:SetShown(own and style == "halo")
	skinCheck:SetShown(false)
	return own
end

local function setMode(m)
	if m == mode then return end
	mode = m
	local travel, done, act = m == "travel", m == "arrived" or m == "search", m == "instruction"
	dial:SetShown(travel or done or act)
	grabArea(travel or done or act)
	showArrow(travel)
	local skinDone = showSkinArrival(done)
	ring:SetShown(done and not skinDone)
	halo:SetShown((done and not skinDone) or act)
	legIcon:SetShown(act)
	lastYards, lastEta = nil, nil
	lastDist, closeSpeed = nil, 0
	etaText:Hide()
	if done then
		pulse = 0
		local r, g, b = Nav.RGB("arrowNear")
		ring:SetVertexColor(r, g, b, 1)
		halo:SetVertexColor(r, g, b, 0.5)
		skinRing:SetVertexColor(r, g, b, 1)
		skinCheck:SetVertexColor(r, g, b, 1)
		skinDisc:SetVertexColor(0.031, 0.024, 0.016, 0.45)
		distText:SetTextColor(Nav.RGB("arrowNearText"))
		local _, inArea = Nav.Aimed()
		distText:SetText(m == "search" and (inArea and L["In the objective area"] or L["Search here"]) or L["Arrived"])
		if m == "search" and not inArea then
			etaColor()
			etaText:SetText(L["Click the arrow for the next spot"])
			etaText:Show()
		end
	elseif m == "far" then
		local r, g, b = Nav.RGB("place")
		distText:SetTextColor(r, g, b, 1)
		distText:SetText(Nav.GetTargetZoneName() or L["Unknown zone"])
		etaColor()
		etaText:SetText(L["On another continent"])
		etaText:Show()
	elseif m == "nopos" then
		distText:SetTextColor(Nav.RGB("textDim"))
		distText:SetText(L["No position here"])
	elseif act then
		local T = Nav.travel
		local leg = T and T.CurrentLeg and T.CurrentLeg()
		legIcon:SetTexture(UI_MEDIA .. (leg and LEG_ICON[leg.kind] or "icon-goto"))
		local r, g, b = Nav.RGB("arrow")
		legIcon:SetVertexColor(r, g, b, 1)
		halo:SetVertexColor(r, g, b, 0.45)
		distText:SetTextColor(Nav.RGB("arrowText"))
		distText:SetText(T and T.CurrentLabel() or "")
		local target = Nav.GetTarget()
		labelText:SetText(tagged(target))
		etaColor()
	else
		distText:SetTextColor(Nav.RGB("text"))
		etaColor()
		local T = Nav.travel
		if T and T.Active() then labelText:SetText(routeLabel(T)) end
	end
end

local nearShown

local function tint(r, g, b)
	tintR, tintG, tintB = r, g, b
	body:SetVertexColor(r, g, b, 1)
	glow:SetVertexColor(r, g, b, 0.45)
	sheet:SetVertexColor(r, g, b, 1)
	if skinStyle() then
		local own = type(ns.Get("nav.arrowColor")) == "table"
		local gold = style == "hearth" and not nearShown and not own
		dart:SetTexture(UI_DIR .. (gold and "dart-gold" or "dart"))
		if gold then dart:SetVertexColor(1, 1, 1, 1) else dart:SetVertexColor(r, g, b, 1) end
		local e = EDGE[style == "halo" and (nearShown and "haloNear" or "halo") or "hearth"]
		dartEdge:SetVertexColor(e[1], e[2], e[3], 1)
	end
end

local function applyColor(dist, radius)
	if skinStyle() then
		nearShown = dist <= DART_NEAR
		tint(Nav.RGB(nearShown and "arrowNear" or "arrow"))
		return
	end
	local t = 1 - (dist - radius) / CLOSE_RANGE
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	t = t * t * (3 - 2 * t)
	local ar, ag, ab = Nav.RGB("arrow")
	local sr, sg, sb = Nav.RGB("arrowNear")
	tint(ar + (sr - ar) * t, ag + (sg - ag) * t, ab + (sb - ab) * t)
end

local function applyStyle(new)
	if new == style then return end
	style = new
	shownFrame = -1
	showArrow(mode == "travel")
	setRotation(curAngle)
	tint(tintR, tintG, tintB)
end

local function shouldShow()
	return ns.Get("nav.arrow") and not Nav.ArrowSuppressedByDrop() and not Nav.HiddenWithGuide() and Nav.GetTarget() ~= nil and not Nav.UsingTomTomArrow() and not Nav.HandedOff()
end

local function showSeconds(secs)
	secs = floor(secs + 0.5)
	if secs ~= lastEta then
		lastEta = secs
		etaText:SetFormattedText(L["%d:%02d total"], floor(secs / 60), secs % 60)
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
		local text = withTargetWarning(tagged(target))
		if warning then text = text ~= "" and (text .. "\n" .. warning) or warning end
		labelText:SetText(text)
	end
end

local function sample(elapsed)
	if not shouldShow() then
		frame:Hide()
		return false
	end
	local state, dist, angle, _, _, measured = Nav.Sample()
	if Nav.IsHiddenState(state) then
		frame:Hide()
		return false
	end
	local hint = state == "travel" and Nav.FloorHint and Nav.FloorHint() or nil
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
	syncLabel(T, routed)
	if state == "far" or state == "arrived" or state == "search" or state == "nopos" then
		setMode(state)
		return true
	end
	if state == "instruction" then
		setMode("instruction")
		local secs = showEta and T.Remaining(nil)
		if secs then showSeconds(secs) else etaText:Hide() end
		return true
	end

	setMode("travel")
	if angle then
		local f = facing()
		local bearing = f and wrap(angle + f) or angle
		if not hasAngle or byBearing ~= (f ~= nil) then
			byBearing = f ~= nil
			curBearing, hasAngle = bearing, true
			curAngle = angle
			setRotation(curAngle)
		end
		goalAngle = bearing
	end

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
			if secs then showSeconds(secs) else etaText:Hide() end
			return true
		end
		if elapsed > 0 then
			if lastDist then
				local v = (lastDist - dist) / elapsed
				closeSpeed = closeSpeed + (v - closeSpeed) * min(1, elapsed * 2)
			end
			lastDist = dist
		end
		if closeSpeed > 1.5 then
			local secs = floor(dist / closeSpeed + 0.5)
			if secs ~= lastEta then
				lastEta = secs
				etaText:SetFormattedText("%d:%02d", floor(secs / 60), secs % 60)
			end
			etaText:Show()
		else
			lastEta = nil
			etaText:Hide()
		end
	end
	return true
end

frame:SetScript("OnUpdate", ns.Safe(function(_, elapsed)
	accum = accum + elapsed
	if accum >= SAMPLE_INTERVAL then
		local step = accum
		accum = 0
		if not sample(step) then return end
	end
	if mode == "travel" and hasAngle then
		local diff = wrap(goalAngle - curBearing)
		if abs(diff) > 1e-4 then
			local step = diff * (1 - exp(-elapsed * DAMPING))
			local cap = MAX_TURN * elapsed
			if step > cap then step = cap elseif step < -cap then step = -cap end
			curBearing = wrap(curBearing + step)
		end
		local f = byBearing and facing()
		local shown = f and wrap(curBearing - f) or curBearing
		if abs(wrap(shown - curAngle)) > 1e-4 then
			curAngle = shown
			setRotation(curAngle)
		end
	elseif (mode == "arrived" or mode == "search") and skinStyle() then
		pulse = pulse + elapsed
		if pulse >= SKIN_CHECK_AFTER and not skinCheck:IsShown() then skinCheck:Show() end
	elseif mode == "arrived" or mode == "search" then
		pulse = pulse + elapsed
		local s = 1 + 0.06 * sin(pulse * 4)
		ring:SetSize(DIAL * s, DIAL * s)
		halo:SetAlpha(0.35 + 0.25 * (0.5 + 0.5 * sin(pulse * 4)))
	end
end))

frame:SetScript("OnShow", function()
	accum, hasAngle = 0, false
end)

---------------------------------------------------------------------------
-- Moving, settings
---------------------------------------------------------------------------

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

local moving = false
frame:SetScript("OnDragStart", function(self)
	if ns.DragLocked() then return end
	moving = true
	self:StartMoving()
end)

frame:SetScript("OnDragStop", function(self)
	if not moving then return end
	moving = false
	self:StopMovingOrSizing()
	local point, _, relPoint, x, y = self:GetPoint(1)
	if point then ns.Set("nav.arrowPos", { point = point, relPoint = relPoint, x = x, y = y }) end
end)

frame:SetScript("OnEnter", function(self)
	mover:SetShown(not ns.DragLocked())
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
	GameTooltip:SetText(L["Nolvus Guides arrow"])
	GameTooltip:AddLine(ns.Get("ui.lockHud") and L["Shift-drag to move."] or L["Drag to move."], Nav.RGB("text"))
	local target = Nav.GetTarget()
	if target and target.spots then GameTooltip:AddLine(L["Click for the next spot."], Nav.RGB("text")) end
	GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
	mover:Hide()
	GameTooltip:Hide()
end)

local dragged = false
frame:SetScript("OnMouseDown", function() dragged = false end)
frame:HookScript("OnDragStart", function() dragged = true end)
frame:SetScript("OnMouseUp", function(_, button)
	if button == "LeftButton" and not dragged then Nav.NextSpot() end
end)

local function clamp(v, lo, hi, default)
	v = tonumber(v) or default
	return min(hi, max(lo, v))
end

function Arrow.Wanted()
	return shouldShow()
end

function Arrow:OnSettings()
	frame:SetScale(clamp(ns.Get("nav.arrowScale"), 0.5, 2, 1))
	frame:SetAlpha(clamp(ns.Get("nav.arrowAlpha"), 0.1, 1, 1))
	lastYards = nil
	showEta = ns.Get("nav.arrowEta") and true or false
	if not showEta and mode == "travel" then etaText:Hide() end
	applyStyle(Arrow.StyleFor(ns.Get("nav.arrowStyle")))
	applyPosition()
	self:Refresh()
end

function Arrow.StyleFor(v)
	if v == "skin" or v == nil then
		local Theme = ns.Theme
		return SKIN_ARROW[Theme and Theme.SkinKey and Theme.SkinKey() or "nolvus"] or "3d"
	end
	-- "ground" was the old Around you style; that ring is now its own toggle.
	if v == "ground" then v = "skin" end
	if v == "flat" or v == "halo" or v == "hearth" then return v end
	return "3d"
end

function Arrow:OnTheme()
	applyStyle(Arrow.StyleFor(ns.Get("nav.arrowStyle")))
	if skinStyle() then
		Nav.SetHudFont(distText, "number", 20)
		Nav.SetHudFont(labelText, "body", 12)
		Nav.SetHudFont(etaText, "small", 11)
		labelText:SetTextColor(Nav.RGB("npc"))
	else
		Nav.SetHudFont(distText, "number", 16)
		Nav.SetHudFont(labelText, "body", 12)
		Nav.SetHudFont(etaText, "small", 12)
		labelText:SetTextColor(Nav.RGB("text"))
	end
	etaColor()
	mover:SetColorTexture(Nav.Wash("mover"))
	local m = mode
	mode = nil
	if m then setMode(m) end
end

function Arrow:OnTarget(target)
	labelText:SetText(tagged(target))
	mode, hasAngle, routeSeen, loneSeen, warning = nil, false, -1, -1, nil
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
	end
end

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

function Arrow.GetStyle()
	return style
end

function Arrow.GetFrame()
	if style ~= "3d" or shownFrame < 0 then return nil end
	return shownFrame
end

Nav.RegisterModule(Arrow)
