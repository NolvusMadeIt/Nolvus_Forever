local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end
local L = ns.L

-- A yellow arrow in a horseshoe ring, drawn on the screen around where the
-- character stands, pointing at the current guide target. Method: a UIParent
-- frame moved on an ellipse around the centre of the 3D view (Forever has no
-- WorldToScreen, so addons cannot paint on the ground itself). Art is ours.
-- The step and the distance sit under the ring. Independent of the regular
-- arrow: both can be on. Hides when a drop is on the target.
local Ground = {}
Nav.ground = Ground

local MEDIA = Nav.MEDIA or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\")
local TICK, CLOSE, RING, ARROW = 0.05, 12, 72, 36
local REACH = 15
local DEFAULT_SIZE = 7
local DEFAULT_PING = { 1, 1, 0, 0.7 }
local PING_TEX = "Interface\\Minimap\\UI-Minimap-Ping-Expand"

ns.RegisterDefaults("nav", {
	iconArrow = true,
	iconArrowSize = DEFAULT_SIZE,
	iconArrowPingColor = { DEFAULT_PING[1], DEFAULT_PING[2], DEFAULT_PING[3] },
	iconArrowClearOnReach = false,
})

local frame, driver, elapsed
local lastLabel, lastDist
local clearedFor
local migrated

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

function Ground.PingColor()
	local c = ns.Get("nav.iconArrowPingColor")
	if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
		return c[1], c[2], c[3], type(c[4]) == "number" and c[4] or DEFAULT_PING[4]
	end
	return DEFAULT_PING[1], DEFAULT_PING[2], DEFAULT_PING[3], DEFAULT_PING[4]
end

-- Leftover from when the ring was an arrow style: turn the ring on and
-- put the regular arrow back on a real style so both can show.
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
-- control does: diameter is 9 × size percent of the screen.
function Ground.Offset(angle, size)
	size = size or Ground.Size()
	local screenW = (GetScreenWidth and GetScreenWidth()) or 1024
	local screenH = (GetScreenHeight and GetScreenHeight()) or 768
	if type(screenW) ~= "number" or screenW <= 0 then screenW = 1024 end
	if type(screenH) ~= "number" or screenH <= 0 then screenH = 768 end
	local diameterX = 9 * size * 0.01 * screenW
	local diameterY = 9 * size * 0.01 * screenH * 0.6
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
	return string.format("%s:%s:%s:%s:%s", tostring(t.map), tostring(t.x), tostring(t.y), tostring(t.quest or ""), tostring(t.stepIndex or ""))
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
	f.ping = f.spin:CreateTexture(nil, "OVERLAY")
	f.ping:SetTexture(PING_TEX)
	f.ping:SetSize(RING, RING)
	f.ping:SetPoint("CENTER", f.spin, "CENTER", 0, 0)
	f.ping:Hide()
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
	if frame and frame.ping then frame.ping:Hide() end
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
	if type(w) ~= "number" or w <= 0 then w = 1024 end
	if type(h) ~= "number" or h <= 0 then h = 768 end
	return w * 0.5, h * 0.5
end

local function applyPing(on)
	if not frame or not frame.ping then return end
	if not on then
		frame.ping:Hide()
		frame.pingOn = false
		return
	end
	local r, g, b, a = Ground.PingColor()
	if frame.pingR ~= r or frame.pingG ~= g or frame.pingB ~= b or frame.pingA ~= a then
		if frame.ping.SetVertexColor then call(frame.ping.SetVertexColor, frame.ping, r, g, b) end
		frame.ping:SetAlpha(a)
		frame.pingR, frame.pingG, frame.pingB, frame.pingA = r, g, b, a
	end
	-- A slow pulse, only while the ping is on screen, using the existing 0.05s tick.
	local t = GetTime and GetTime() or 0
	local pulse = 0.55 + 0.45 * math.abs(math.sin(t * 3))
	frame.ping:SetAlpha((a or DEFAULT_PING[4]) * pulse)
	if not frame.ping:IsShown() then frame.ping:Show() end
	frame.pingOn = true
end

local function applySize(size)
	local scale = size / DEFAULT_SIZE
	if frame.size ~= size then
		frame.spin:SetSize(RING * scale, RING * scale)
		frame.arrow:SetSize(ARROW * scale, ARROW * scale)
		if frame.ping then frame.ping:SetSize(RING * scale, RING * scale) end
		frame:SetSize(RING * scale + 20, RING * scale + 56)
		frame.size = size
	end
end

local function tryClear(state, dist, target)
	if not Ground.ShouldClearOnReach(state, dist) then return end
	local key = targetKey(target)
	if not key or key == clearedFor then return end
	clearedFor = key
	if Nav.ClearTarget then Nav.ClearTarget() end
	if UIErrorsFrame and UIErrorsFrame.AddMessage then
		pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, L["You have arrived."], 1, 1, 1, 1)
	end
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
	local target = Nav.GetTarget()
	local key = targetKey(target)
	if key and clearedFor and key ~= clearedFor then clearedFor = nil end
	tryClear(state, dist, target)
	if not Ground.Wanted() then
		hide()
		return
	end
	frame = frame or make()
	local size = Ground.Size()
	applySize(size)
	local ox, oy = Ground.Offset(angle, size)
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
	local close = state == "arrived" or (type(dist) == "number" and dist <= CLOSE)
	applyPing(close and not dropShown())
	if not frame:IsShown() then frame:Show() end
end

function Ground.Wake()
	Ground.Migrate()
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
	lastLabel, lastDist = nil, nil
	if frame then frame.size, frame.angle, frame.ox, frame.pingR = nil, nil, nil, nil end
	Ground.Wake()
end
function Ground:OnTheme() Ground:OnSettings() end

Nav.RegisterModule(Ground)
