local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end
local L = ns.L

-- A yellow arrow in a horseshoe ring, drawn on the screen around where the
-- character stands, pointing at the current guide target. Method: a UIParent
-- frame moved on an ellipse around the centre of the 3D view (Forever has no
-- WorldToScreen, so addons cannot paint on the ground itself). Art is ours.
-- The heading is the same smoothed bearing as the regular arrow (Nav.Heading).
-- Size 2–10 only changes the ellipse, the same mapping as the Icon Arrow size
-- control; the graphic stays a small chevron-and-ring, about 25×25 plus a
-- tight horseshoe, not a large ring scaled with the slider.
local Ground = {}
Nav.ground = Ground

local MEDIA = Nav.MEDIA or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\")
local LIGHT, HEAVY, CLOSE = 0.01, 0.05, 12
-- Footprint at any slider value: Dugi's chevron is 25×25, ping 40–50.
local RING, ARROW, PING = 40, 24, 40
local REACH = 15
local DEFAULT_SIZE = 7
local DEFAULT_PING = { 1, 1, 0, 0.7 }
local PING_TEX = "Interface\\Minimap\\UI-Minimap-Ping-Expand"
local MOVE_EPS, ROT_EPS = 0.15, 0.001

ns.RegisterDefaults("nav", {
	iconArrow = true,
	iconArrowSize = DEFAULT_SIZE,
	iconArrowPingColor = { DEFAULT_PING[1], DEFAULT_PING[2], DEFAULT_PING[3] },
	iconArrowClearOnReach = false,
})

local frame, driver
local lightAcc, heavyAcc = 0, 0
local lastLabel, lastYards
local lastText
local clearedFor
local migrated
local cachedSize, screenW, screenH
local shownAngle
local hasRotate

local function hidden()
	return Nav.HiddenWithGuide and Nav.HiddenWithGuide()
		or Nav.UsingTomTomArrow and Nav.UsingTomTomArrow()
		or Nav.HandedOff and Nav.HandedOff()
end

local function dropShown()
	local P = Nav.platePin
	return P and P.DropCount and P.DropCount() > 0
end

function Ground.Size()
	local v = tonumber(ns.Get("nav.iconArrowSize")) or DEFAULT_SIZE
	if v < 2 then return 2 end
	if v > 10 then return 10 end
	return v
end

function Ground.GraphicSize()
	return RING, ARROW
end

function Ground.PingColor()
	local c = ns.Get("nav.iconArrowPingColor")
	if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
		return c[1], c[2], c[3], type(c[4]) == "number" and c[4] or DEFAULT_PING[4]
	end
	return DEFAULT_PING[1], DEFAULT_PING[2], DEFAULT_PING[3], DEFAULT_PING[4]
end

function Ground.Migrate()
	if migrated then return false end
	if ns.Get("nav.arrowStyle") ~= "ground" then
		migrated = true
		return false
	end
	migrated = true
	ns.Set("nav.iconArrow", true)
	ns.Set("nav.arrowStyle", "skin")
	return true
end

function Ground.Wanted()
	if not ns.Get("nav.iconArrow") then return false end
	if dropShown() then return false end
	if hidden() then return false end
	return Nav.GetTarget and Nav.GetTarget() ~= nil
end

-- Size 2–10 (default 7) sets the ellipse the same way the Icon Arrow size
-- control does: diameter is 9 × size percent of the screen. The graphic
-- itself stays the same size.
function Ground.Offset(angle, size)
	size = size or cachedSize or Ground.Size()
	local w, h = screenW, screenH
	if not w then
		w = (GetScreenWidth and GetScreenWidth()) or 1024
		h = (GetScreenHeight and GetScreenHeight()) or 768
		if type(w) ~= "number" or w <= 0 then w = 1024 end
		if type(h) ~= "number" or h <= 0 then h = 768 end
	end
	local diameterX = 9 * size * 0.01 * w
	local diameterY = 9 * size * 0.01 * h * 0.6
	if type(angle) ~= "number" then return 0, diameterY * 0.6 end
	return diameterX * 0.5 * math.sin(angle), diameterY * 0.6 * math.cos(angle)
end

local function atFinalStop()
	local T = Nav.travel
	return not (T and T.CurrentLeg and T.CurrentLeg())
end

function Ground.ShouldClearOnReach(state, dist)
	if not ns.Get("nav.iconArrow") or not ns.Get("nav.iconArrowClearOnReach") then return false end
	if not atFinalStop() then return false end
	if state == "search" or state == "far" then return false end
	if state == "arrived" then return true end
	return type(dist) == "number" and dist <= REACH
end

local function targetKey(t)
	if type(t) ~= "table" then return nil end
	return (t.map or 0) .. ":" .. (t.x or 0) .. ":" .. (t.y or 0) .. ":" .. (t.quest or "") .. ":" .. (t.stepIndex or "")
end

local function cacheScreen()
	cachedSize = Ground.Size()
	local w = GetScreenWidth and GetScreenWidth()
	local h = GetScreenHeight and GetScreenHeight()
	screenW = (type(w) == "number" and w > 0) and w or 1024
	screenH = (type(h) == "number" and h > 0) and h or 768
end

local function make()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(RING + 16, RING + 40)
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
	f.arrow:SetPoint("CENTER", f.spin, "CENTER", 0, 1)
	hasRotate = f.ring.SetRotation ~= nil
	f.ping = f.spin:CreateTexture(nil, "OVERLAY")
	f.ping:SetTexture(PING_TEX)
	f.ping:SetSize(PING, PING)
	f.ping:SetPoint("CENTER", f.spin, "CENTER", 0, 0)
	f.ping:Hide()
	f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.label:SetPoint("TOP", f.spin, "BOTTOM", 0, -1)
	f.label:SetTextColor(1, 0.91, 0.55)
	f.label:SetShadowColor(0, 0, 0, 1)
	f.label:SetShadowOffset(1, -1)
	f.dist = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.dist:SetPoint("TOP", f.label, "BOTTOM", 0, 0)
	f.dist:SetTextColor(1, 0.82, 0)
	f.dist:SetShadowColor(0, 0, 0, 1)
	f.dist:SetShadowOffset(1, -1)
	f:Hide()
	return f
end

local function hide()
	if frame and frame:IsShown() then frame:Hide() end
	if frame and frame.ping and frame.ping:IsShown() then frame.ping:Hide(); frame.pingOn = false end
	if driver then driver:Hide() end
	lightAcc, heavyAcc = 0, 0
end

-- GetCenter is already in UIParent units (do not divide by scale again);
-- a second divide shifted the ring off the character.
local function centre()
	local world = _G.WorldFrame
	if world and world.GetCenter then
		local x, y = world:GetCenter()
		if type(x) == "number" and type(y) == "number" then
			return x, y
		end
	end
	if not screenW then cacheScreen() end
	return screenW * 0.5, screenH * 0.5
end

local function applyPing(on, now)
	if not frame or not frame.ping then return end
	if not on then
		if frame.pingOn then frame.ping:Hide(); frame.pingOn = false end
		return
	end
	if not frame.pingR then
		local r, g, b, a = Ground.PingColor()
		if frame.ping.SetVertexColor then frame.ping:SetVertexColor(r, g, b) end
		frame.pingR, frame.pingA = r, a
	end
	local pulse = 0.55 + 0.45 * math.abs(math.sin((now or 0) * 3))
	frame.ping:SetAlpha((frame.pingA or DEFAULT_PING[4]) * pulse)
	if not frame.pingOn then frame.ping:Show(); frame.pingOn = true end
end

local function targetKeyOf(t)
	return targetKey(t)
end

local function tryClear(state, dist, target)
	if not Ground.ShouldClearOnReach(state, dist) then return end
	local key = targetKeyOf(target)
	if not key or key == clearedFor then return end
	clearedFor = key
	if Nav.ClearTarget then Nav.ClearTarget() end
	if UIErrorsFrame and UIErrorsFrame.AddMessage then
		UIErrorsFrame:AddMessage(L["You have arrived."], 1, 1, 1, 1)
	end
end

local function place(angle)
	if type(angle) ~= "number" then return end
	local ox, oy = Ground.Offset(angle, cachedSize or Ground.Size())
	local cx, cy = centre()
	if frame.ox ~= ox or frame.oy ~= oy or frame.cx ~= cx or frame.cy ~= cy then
		local dx = (frame.ox or ox) - ox
		local dy = (frame.oy or oy) - oy
		if (not frame.ox) or dx * dx + dy * dy >= MOVE_EPS * MOVE_EPS or frame.cx ~= cx or frame.cy ~= cy then
			frame:ClearAllPoints()
			frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx + ox, cy + oy)
			frame.ox, frame.oy, frame.cx, frame.cy = ox, oy, cx, cy
		end
	end
	if hasRotate and (not shownAngle or math.abs(Nav.WrapAngle(angle - shownAngle)) > ROT_EPS) then
		-- Same sign as the HUD arrow: Sample/Heading already subtracted facing.
		-- The previous SetRotation(-angle) pointed about a right-angle off.
		frame.ring:SetRotation(angle)
		frame.arrow:SetRotation(angle)
		shownAngle = angle
	end
end

local function heavy(now)
	if not Ground.Wanted() then
		hide()
		return false
	end
	local state, dist, angle = Nav.Sample()
	if Nav.IsHiddenState and Nav.IsHiddenState(state) then
		hide()
		return false
	end
	if type(angle) == "number" then Nav.SetHeading(angle) end
	local target = Nav.GetTarget()
	local key = targetKeyOf(target)
	if key and clearedFor and key ~= clearedFor then clearedFor = nil end
	tryClear(state, dist, target)
	if not Ground.Wanted() then
		hide()
		return false
	end
	frame = frame or make()
	if not cachedSize then cacheScreen() end
	local heading = Nav.AdvanceHeading() or angle or shownAngle
	place(heading)
	local label = target and target.label or ""
	if label ~= lastLabel then
		frame.label:SetText(label)
		lastLabel = label
	end
	if state == "far" then
		local zone = (Nav.GetTargetZoneName and Nav.GetTargetZoneName()) or L["Unknown zone"]
		if zone ~= lastText then
			frame.dist:SetText(zone)
			lastText, lastYards = zone, nil
		end
	elseif type(dist) == "number" then
		local yards = math.floor(dist + 0.5)
		if yards ~= lastYards then
			lastYards = yards
			lastText = ns.FormatDistance(yards)
			frame.dist:SetText(lastText)
		end
	end
	local close = state == "arrived" or (type(dist) == "number" and dist <= CLOSE)
	applyPing(close and not dropShown(), now)
	if not frame:IsShown() then frame:Show() end
	return true
end

local function light(dt, now)
	if not frame or not frame:IsShown() then return end
	local heading = Nav.AdvanceHeading(dt)
	if heading then place(heading) end
	if frame.pingOn then applyPing(true, now) end
end

local function onUpdate(_, dt)
	lightAcc = lightAcc + dt
	heavyAcc = heavyAcc + dt
	local now = GetTime and GetTime() or 0
	if heavyAcc >= HEAVY then
		heavyAcc = 0
		if not heavy(now) then return end
	end
	if lightAcc >= LIGHT then
		local step = lightAcc
		lightAcc = 0
		light(step, now)
	end
end

function Ground._heavy() heavy(GetTime and GetTime() or 0) end
function Ground._update()
	heavy(GetTime and GetTime() or 0)
	light(LIGHT, GetTime and GetTime() or 0)
end

function Ground.Wake()
	Ground.Migrate()
	if not Ground.Wanted() then
		hide()
		return
	end
	cacheScreen()
	if not driver then
		driver = CreateFrame("Frame")
		driver:SetScript("OnUpdate", onUpdate)
	end
	lightAcc, heavyAcc = LIGHT, HEAVY
	driver:Show()
	onUpdate(driver, 0)
end

function Ground.IsShown()
	return frame ~= nil and frame:IsShown()
end
function Ground.CloseYards() return CLOSE end
function Ground.GetFrame() return frame end
function Ground.Rotation() return shownAngle end
function Ground.ResetPingColor()
	ns.Set("nav.iconArrowPingColor", nil)
	if frame then frame.pingR = nil end
	Ground.Wake()
end

function Ground:OnTarget()
	clearedFor = nil
	Ground.Wake()
end
function Ground:Refresh() Ground.Wake() end
function Ground:OnSettings()
	lastLabel, lastYards, lastText, shownAngle = nil, nil, nil, nil
	if frame then frame.ox, frame.pingR = nil, nil end
	cacheScreen()
	Ground.Wake()
end
function Ground:OnTheme() Ground:OnSettings() end

Nav.RegisterModule(Ground)
