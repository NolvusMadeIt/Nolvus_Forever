local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end
local L = ns.L

-- A yellow arrow in a horseshoe ring, drawn on the screen around where the
-- character stands, pointing at the current guide target. This is the same
-- method Dugi's "Icon Arrow" uses (a UIParent frame moved on an ellipse around
-- the centre of the 3D view): Forever has no WorldToScreen, so addons cannot
-- paint on the ground itself. Art is ours. The step and the distance sit under
-- the ring. When Drops or Arrow and drops is on and you are CLOSE yards from a
-- unit the step still needs, the yellow drop takes over if that unit has a nameplate.
local Ground = {}
Nav.ground = Ground

local MEDIA = Nav.MEDIA or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\")
local TICK, CLOSE, RX, RY, RING, ARROW = 0.05, 12, 110, 66, 72, 36

local frame, driver, elapsed
local lastLabel, lastDist

local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d = pcall(fn, ...)
	if ok then return a, b, c, d end
end

local function hidden()
	return Nav.HiddenWithGuide and Nav.HiddenWithGuide()
		or Nav.UsingTomTomArrow and Nav.UsingTomTomArrow()
		or Nav.HandedOff and Nav.HandedOff()
end

function Ground.Style()
	local Arrow = Nav.arrow
	local style = Arrow and Arrow.StyleFor and Arrow.StyleFor(ns.Get("nav.arrowStyle")) or ns.Get("nav.arrowStyle")
	return style == "ground"
end

function Ground.Wanted()
	if not ns.Get("nav.arrow") or (Nav.ArrowSuppressedByDrop and Nav.ArrowSuppressedByDrop()) then return false end
	if not Ground.Style() then return false end
	if hidden() then return false end
	return Nav.GetTarget and Nav.GetTarget() ~= nil
end

local function make()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(RING + 20, RING + 56)
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(3)
	f:EnableMouse(false)
	f.spin = CreateFrame("Frame", nil, f)
	f.spin:SetSize(RING, RING)
	f.spin:SetPoint("TOP", f, "TOP", 0, 0)
	f.ring = f.spin:CreateTexture(nil, "BACKGROUND")
	f.ring:SetTexture(MEDIA .. "ground-ring")
	f.ring:SetAllPoints()
	f.arrow = f.spin:CreateTexture(nil, "ARTWORK")
	f.arrow:SetTexture(MEDIA .. "ground-arrow")
	f.arrow:SetSize(ARROW, ARROW)
	f.arrow:SetPoint("CENTER", f.spin, "CENTER", 0, 2)
	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.label:SetPoint("TOP", f.spin, "BOTTOM", 0, -2)
	f.label:SetTextColor(1, 0.91, 0.55)
	f.label:SetShadowColor(0, 0, 0, 1)
	f.label:SetShadowOffset(1, -1)
	f.dist = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.dist:SetPoint("TOP", f.label, "BOTTOM", 0, -1)
	f.dist:SetTextColor(1, 0.82, 0)
	f.dist:SetShadowColor(0, 0, 0, 1)
	f.dist:SetShadowOffset(1, -1)
	f:Hide()
	return f
end

local function hide()
	if frame and frame:IsShown() then frame:Hide() end
	if driver then driver:Hide() end
end

local function centre()
	local world = _G.WorldFrame
	if world and world.GetCenter then
		local x, y = call(world.GetCenter, world)
		local scale = (UIParent and UIParent.GetEffectiveScale and call(UIParent.GetEffectiveScale, UIParent)) or 1
		if type(x) == "number" and type(y) == "number" and type(scale) == "number" and scale > 0 then
			return x / scale, y / scale
		end
	end
	local w = (GetScreenWidth and GetScreenWidth()) or 1024
	local h = (GetScreenHeight and GetScreenHeight()) or 768
	return w * 0.5, h * 0.5
end

-- Place the ring on an ellipse around the 3D view's centre (where the character
-- usually stands). angle 0 is straight ahead, so the ring sits above centre.
function Ground.Offset(angle, scale)
	scale = scale or 1
	local rx, ry = RX * scale, RY * scale
	if type(angle) ~= "number" then return 0, ry end
	return rx * math.sin(angle), ry * math.cos(angle)
end

local function dropHasTarget()
	local P = Nav.platePin
	return P and P.DropCount and P.DropCount() > 0
end

local function update()
	if not Ground.Wanted() then
		hide()
		return
	end
	local state, dist, angle = Nav.Sample()
	if Nav.IsHiddenState and Nav.IsHiddenState(state) then
		hide()
		return
	end
	if type(dist) == "number" and dist <= CLOSE and dropHasTarget() then
		hide()
		return
	end
	frame = frame or make()
	local scale = tonumber(ns.Get("nav.arrowScale")) or 1
	if frame.scale ~= scale then
		frame:SetScale(scale)
		frame.scale = scale
	end
	local ox, oy = Ground.Offset(angle, 1)
	local cx, cy = centre()
	if frame.ox ~= ox or frame.oy ~= oy or frame.cx ~= cx or frame.cy ~= cy then
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx + ox, cy + oy)
		frame.ox, frame.oy, frame.cx, frame.cy = ox, oy, cx, cy
	end
	if type(angle) == "number" and frame.angle ~= angle then
		-- Texture:SetRotation exists on Forever (the game's SuperTrackedFrame uses it).
		if frame.ring.SetRotation then call(frame.ring.SetRotation, frame.ring, -angle) end
		if frame.arrow.SetRotation then call(frame.arrow.SetRotation, frame.arrow, -angle) end
		frame.angle = angle
	end
	local target = Nav.GetTarget()
	local label = target and target.label or ""
	if label ~= lastLabel then
		frame.label:SetText(label)
		lastLabel = label
	end
	local text = ""
	if state == "far" then
		text = (Nav.GetTargetZoneName and Nav.GetTargetZoneName()) or L["Unknown zone"]
	elseif type(dist) == "number" then
		text = ns.FormatDistance(dist)
	end
	if text ~= lastDist then
		frame.dist:SetText(text)
		lastDist = text
	end
	if not frame:IsShown() then frame:Show() end
end

function Ground.Wake()
	if not Ground.Wanted() then
		hide()
		return
	end
	if not driver then
		driver = CreateFrame("Frame")
		driver:SetScript("OnUpdate", function(_, dt)
			elapsed = (elapsed or 0) + dt
			if elapsed < TICK then return end
			elapsed = 0
			pcall(update)
		end)
	end
	elapsed = TICK
	driver:Show()
	pcall(update)
end

function Ground.IsShown()
	return frame ~= nil and frame:IsShown()
end
function Ground.CloseYards() return CLOSE end
function Ground.GetFrame() return frame end

function Ground:OnTarget() Ground.Wake() end
function Ground:Refresh() Ground.Wake() end
function Ground:OnSettings()
	lastLabel, lastDist = nil, nil
	if frame then frame.scale, frame.angle, frame.ox = nil, nil, nil end
	Ground.Wake()
end
function Ground:OnTheme() Ground:OnSettings() end

Nav.RegisterModule(Ground)
