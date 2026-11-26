local ADDON, ns = ...
local L = ns.L

local type, tonumber, pcall, error = type, tonumber, pcall, error
local sqrt, atan2, pi, max, abs = math.sqrt, math.atan2, math.pi, math.max, math.abs
local TWO_PI = 2 * pi

local Nav = {}
ns.Nav = Nav

Nav.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\"
Nav.DEFAULT_RADIUS = 8
local FLOOR_GAP = 8

ns.RegisterDefaults("nav", {
	arrow = true,
	arrowScale = 1,
	arrowAlpha = 1,
	arrowEta = true,
	hideArrowWithGuide = false,
	worldPins = true,
	worldMarker = false,
	minimapPins = true,
	trailDots = true,
	openmapDots = true,
	tomtom = true,
	useTomTomArrow = false,
	blizzardWaypoint = true,
	arrivalSound = true,
	distanceUnit = "yards",
	arrowColor = false,
	arrowNearColor = false,
})

local function wrap(a)
	a = a % TWO_PI
	if a > pi then a = a - TWO_PI end
	return a
end
Nav.WrapAngle = wrap

local FALLBACK = {
	accent = { 0.902, 0.729, 0.4 },
	success = { 0.42, 0.85, 0.6 },
	arrow = { 0.902, 0.729, 0.4 },
	arrowNear = { 0.42, 0.85, 0.6 },
	arrowText = { 0.902, 0.729, 0.4 },
	arrowNearText = { 0.42, 0.85, 0.6 },
	text = { 0.969, 0.973, 0.992 },
	textDim = { 0.765, 0.793, 0.868 },
	place = { 0.96, 0.68, 0.52 },
	ink = { 1, 1, 1 },
	shade = { 0, 0, 0 },
}
local FALLBACK_WASH = { mover = 0.06, border = 0.08 }
local palette = {}
for name, c in pairs(FALLBACK) do palette[name] = { c[1], c[2], c[3] } end

local function themeColor(name)
	local T = ns.Theme
	if type(T) ~= "table" then return nil end
	local ok, r, g, b
	if name == "accent" and type(T.Accent) == "function" then
		ok, r, g, b = pcall(T.Accent)
	elseif type(T.Color) == "function" then
		ok, r, g, b = pcall(T.Color, name)
	end
	if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
end

local function refreshPalette()
	for name, fb in pairs(FALLBACK) do
		local r, g, b = themeColor(name)
		local c = palette[name]
		c[1], c[2], c[3] = r or fb[1], g or fb[2], b or fb[3]
	end
end

function Nav.RGB(name)
	local c = palette[name] or palette.text
	return c[1], c[2], c[3]
end

function Nav.Wash(role)
	local T = ns.Theme
	local a = type(T) == "table" and type(T.WASH) == "table" and T.WASH[role] or nil
	if type(a) ~= "number" then a = FALLBACK_WASH[role] or FALLBACK_WASH.border end
	local c = palette.ink
	return c[1], c[2], c[3], a
end

function Nav.SetHudFont(fs, role, size)
	local T = ns.Theme
	if T and T.SetFace then
		T.SetFace(fs, (T.FontSpec(role)), size, "OUTLINE")
	else
		fs:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
	end
	local c = palette.shade
	fs:SetShadowColor(c[1], c[2], c[3], 0.8)
	fs:SetShadowOffset(1, -1)
end

local modules = {}

local function notify(method, ...)
	for i = 1, #modules do
		local m = modules[i]
		if m[method] then ns.SafeCall(m[method], m, ...) end
	end
end

function Nav.RegisterModule(m)
	modules[#modules + 1] = m
end

function Nav.Refresh()
	notify("Refresh")
end

---------------------------------------------------------------------------
-- Target model
---------------------------------------------------------------------------

local engineWp
local override
local dismissed
local fallback
local diamond
local target
local tC, tX, tY
local tZ
local arrived = false
local aimC, aimX, aimY, aimFor, aimInside
local floorHint
local firing = false
local ticker
-- Smoothed on-screen heading shared by the HUD arrow and the around-you ring.
local HEAD_DAMPING, HEAD_MAX_TURN = 12, 3.5
local headRel, headWorld, headGoal, headHas, headByFacing, headTime = 0, 0, nil, false, false, nil

local function resetHeading()
	headRel, headWorld, headGoal, headHas, headByFacing, headTime = 0, 0, nil, false, false, nil
end

local function resolve()
	tC, tX, tY, tZ = nil, nil, nil, nil
	local C = ns.Compat
	if target and C and C.MapToWorld then
		tC, tX, tY = C.MapToWorld(target.map, target.x, target.y, target.f)
		if tC and type(target.z) == "number" then tZ = target.z end
	end
end

local function samePoint(a, b)
	return a ~= nil and b ~= nil and a.map == b.map and a.x == b.x and a.y == b.y
		and a.stepIndex == b.stepIndex and a.goalIndex == b.goalIndex
end

local function updateTicker()
	if target and not ticker and C_Timer and C_Timer.NewTicker then
		ticker = ns.NewTicker(1, Nav.Refresh)
	elseif not target and ticker then
		ticker:Cancel()
		ticker = nil
	end
end

local function announce()
	firing = true
	local ok, err = pcall(ns.Fire, "WAYPOINT_CHANGED", target)
	firing = false
	if not ok then error(err, 0) end
end

local function apply(shouldAnnounce)
	local new = override or diamond or (not dismissed and engineWp) or fallback or nil
	if new ~= target then aimC, aimX, aimY, aimFor, aimInside = nil, nil, nil, nil, nil end
	target = new
	arrived = false
	resetHeading()
	resolve()
	updateTicker()
	local T = Nav.travel
	if T and T.Replan then T.Replan() end
	notify("OnTarget", target)
	if shouldAnnounce then announce() end
end

function Nav.SetTarget(map, x, y, label, f, stop, z, warning)
	map, x, y = tonumber(map), tonumber(x), tonumber(y)
	if not (map and x and y) then return false end
	local Engine = ns.Engine
	override = {
		map = map, x = x, y = y, f = f,
		z = type(z) == "number" and z or nil,
		label = (label and label ~= "") and label or L["Waypoint"],
		warning = type(warning) == "string" and warning ~= "" and warning or nil,
		kind = "manual",
		stop = type(stop) == "string" and stop or nil,
		r = Nav.DEFAULT_RADIUS,
		stepIndex = Engine and Engine.GetStepIndex and Engine.GetStepIndex() or nil,
	}
	apply(true)
	return true
end

function Nav.ClearTarget()
	if not override and diamond and target == diamond then
		diamond = nil
		local Tr = Nav.tracked
		if Tr and Tr.DismissDiamond then Tr.DismissDiamond() end
		apply(true)
		return
	end
	if not override and fallback and target == fallback and (dismissed or not engineWp) then
		fallback = nil
		local Tr = Nav.tracked
		if Tr and Tr.Dismiss then Tr.Dismiss() end
		apply(true)
		return
	end
	override = nil
	dismissed = engineWp ~= nil
	apply(true)
end

function Nav.ReleaseTarget()
	if not override then return end
	override = nil
	apply(true)
end

function Nav.GetTarget()
	return target
end

function Nav.SetAim(c, wx, wy, inside)
	if c and target then
		aimC, aimX, aimY, aimFor, aimInside = c, wx, wy, target, inside and true or false
	else
		aimC, aimX, aimY, aimFor, aimInside = nil, nil, nil, nil, nil
	end
end

function Nav.Aimed()
	if aimFor ~= nil and aimFor == target and aimC ~= nil and aimC == tC then return true, aimInside end
	return false, false
end

function Nav.SetFallback(wp)
	local was = fallback
	fallback = type(wp) == "table" and wp or nil
	if override or (not dismissed and engineWp) then return end
	if was == nil and fallback == nil then return end
	apply(false)
end

function Nav.SetDiamond(wp)
	local was = diamond
	diamond = type(wp) == "table" and wp or nil
	if was == diamond then return end
	if override then return end
	apply(false)
end

function Nav.IsDiamond()
	return diamond ~= nil and target == diamond
end

function Nav.GuideTarget()
	return override or (not dismissed and engineWp) or nil
end

function Nav.IsFallback()
	return fallback ~= nil and target == fallback
end

function Nav.IsOverride()
	return override ~= nil and target == override
end

function Nav.GetTargetWorld()
	if target and not tC then resolve() end
	return tC, tX, tY, tZ
end

function Nav.Reapply()
	local T = Nav.travel
	if T and T.Replan then T.Replan() end
	notify("OnTarget", target)
end

function Nav.LiveCoords(point)
	if not point then return nil end
	if not point.f then return point.map, point.x, point.y end
	local C = ns.Compat
	if not (C and C.MapToWorld and C.WorldToMap) then return nil end
	local c, wx, wy = C.MapToWorld(point.map, point.x, point.y, point.f)
	if not c then return nil end
	local x, y = C.WorldToMap(c, wx, wy, point.map)
	if not x then return nil end
	return point.map, x, y
end

local function readable(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end
local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return readable(a) end
end
function Nav.GameDistance()
	local t = target
	local N, ST = C_Navigation, C_SuperTrack
	if not (t and N and ST and N.GetDistance) or t.area or t.search or t.spots then return nil end
	local match = false
	if t.kind == "tracked" then
		local key = t.key
		if t.trackedQuest and key == "q" .. t.trackedQuest then
			match = call(ST.GetSuperTrackedQuestID) == t.trackedQuest
		elseif key == "pin" then
			match = call(ST.IsSuperTrackingUserWaypoint) and true or false
		elseif key == "other" then
			match = call(ST.IsSuperTrackingAnything) and not call(ST.IsSuperTrackingUserWaypoint) or false
		end
	else
		local B = Nav.bridges
		match = B and B.OwnsPin and B.OwnsPin() and call(ST.IsSuperTrackingUserWaypoint) and true or false
	end
	if not match then return nil end
	local state = call(N.GetTargetState)
	local E = Enum and Enum.NavigationState
	if state == nil or (E and (state == E.Invalid or state == E.Disabled)) then return nil end
	local d = call(N.GetDistance)
	if type(d) ~= "number" or d <= 0 or d ~= d then return nil end
	return d
end

local function playArrival()
	if not ns.Get("nav.arrivalSound") or (Nav.HandedOff and Nav.HandedOff()) then return end
	local id = (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175
	if PlaySound then PlaySound(id, "SFX") end
end

local function toward(C, px, py, ax, ay)
	local dn, dw = ax - px, ay - py
	local angle
	local facing = C.GetPlayerFacing and C.GetPlayerFacing()
	if facing then angle = wrap(atan2(dw, dn) - facing) end
	return sqrt(dn * dn + dw * dw), angle, dn, dw
end

function Nav.Sample()
	floorHint = nil
	if not target then return "none" end
	local C = ns.Compat
	if not C then return "unknown" end
	if C.IsInInstance and C.IsInInstance() then return "instance" end
	if C.IsOnTaxi and C.IsOnTaxi() then return "taxi" end
	if not tC then
		resolve()
		if not tC then return "unknown" end
	end
	local pc, px, py
	if C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	if not pc then
		local T = Nav.travel
		local leg = T and T.Active and T.Active() and T.CurrentLeg()
		if leg and leg.kind ~= "walk" then return "instruction" end
		return "nopos"
	end

	local T = Nav.travel
	if T and T.Active and T.Active() then
		local mode, ac, ax, ay, left = T.Aim(pc, px, py)
		if mode == "instruction" then
			if ac == pc then return "instruction", toward(C, px, py, ax, ay) end
			return "instruction"
		elseif mode == "walk" then
			if ac ~= pc then return "far" end
			local dist, angle, dn, dw = toward(C, px, py, ax, ay)
			return "travel", left or dist, angle, dn, dw, left ~= nil
		end
	end

	if pc ~= tC then return "far" end
	local aimed, inside = Nav.Aimed()
	local ax, ay = tX, tY
	if aimed then
		if inside then
			local _, angle, dn, dw = toward(C, px, py, tX, tY)
			return "search", 0, angle, dn, dw
		end
		ax, ay = aimX, aimY
	end
	local dist, angle, dn, dw = toward(C, px, py, ax, ay)
	local area = not aimed and tonumber(target.area)
	if area and area > 0 then dist = dist > area and dist - area or 0 end
	local game = not aimed and Nav.GameDistance()
	if game then dist = game end
	local r = target.r or Nav.DEFAULT_RADIUS
	if tZ and dist <= max(r * 2, 20) then
		local W = Nav.walk
		local z = W and W.Floor and W.Floor(pc, px, py)
		if z and abs(z - tZ) > FLOOR_GAP then floorHint = z < tZ and "up" or "down" end
	end
	local reach = dist
	if arrived then
		if reach > r + max(5, r * 0.5) or floorHint then arrived = false end
	elseif reach <= r and not floorHint then
		arrived = true
		playArrival()
		pcall(ns.Fire, "NAV_ARRIVED", target)
	end
	if arrived and target.search then return "search", dist, angle, dn, dw end
	if arrived then return "arrived", dist, angle, dn, dw end
	local W = Nav.walk
	if W then
		local leg = T and T.CurrentLeg and T.CurrentLeg()
		local wc, wx, wy, left = W.Aim(pc, px, py, tC, ax, ay, (leg and leg.handmade) or W.FollowsGoto(target))
		if wc then
			local _, a2, dn2, dw2 = toward(C, px, py, wx, wy)
			if area and area > 0 then return "travel", dist, a2, dn2, dw2 end
			if game then return "travel", dist, a2, dn2, dw2 end
			return "travel", left, a2, dn2, dw2, true
		end
	end
	return "travel", dist, angle, dn, dw
end

function Nav.FloorHint() return floorHint end

local function playerFacing()
	local C = ns.Compat
	return C and C.GetPlayerFacing and C.GetPlayerFacing() or nil
end

-- relative is Nav.Sample's angle (already minus facing). Both arrows use
-- Nav.Heading() after AdvanceHeading so they always show the same bearing.
function Nav.SetHeading(relative)
	if type(relative) ~= "number" then return end
	headGoal = relative
	local f = playerFacing()
	local bearing = f and wrap(relative + f) or relative
	if not headHas or headByFacing ~= (f ~= nil) then
		headByFacing, headHas = f ~= nil, true
		headWorld, headRel = bearing, relative
	end
end

function Nav.AdvanceHeading(elapsed)
	if headGoal == nil and not headHas then return nil end
	local now = GetTime and GetTime() or 0
	if type(elapsed) ~= "number" then
		elapsed = headTime and (now - headTime) or 0
		if elapsed < 0 then elapsed = 0 end
	end
	-- One step per frame even if the HUD arrow and the ring both call this.
	if headTime == now then
		return headRel
	end
	headTime = now
	local f = playerFacing()
	local goal = headGoal
	if goal == nil then return headRel end
	local bearing = f and wrap(goal + f) or goal
	if not headHas or headByFacing ~= (f ~= nil) then
		headByFacing, headHas = f ~= nil, true
		headWorld, headRel = bearing, goal
		return headRel
	end
	if elapsed > 0 then
		local diff = wrap(bearing - headWorld)
		if diff > 1e-4 or diff < -1e-4 then
			local step = diff * (1 - math.exp(-elapsed * HEAD_DAMPING))
			local cap = HEAD_MAX_TURN * elapsed
			if step > cap then step = cap elseif step < -cap then step = -cap end
			headWorld = wrap(headWorld + step)
		end
	end
	headRel = f and wrap(headWorld - f) or headWorld
	return headRel
end

function Nav.Heading()
	return headHas and headRel or nil
end

function Nav.ResetHeading()
	resetHeading()
end

function Nav.IsHiddenState(state)
	return state == "none" or state == "instance" or state == "taxi" or state == "unknown"
end

function Nav.TargetOffset()
	if not target then return nil end
	local C = ns.Compat
	if not (C and C.GetPlayerWorldPosition) then return nil end
	if not tC then
		resolve()
		if not tC then return nil end
	end
	local pc, px, py = C.GetPlayerWorldPosition()
	if pc ~= tC then return nil end
	return tX - px, tY - py
end

function Nav.GetDistance()
	local state = Nav.Sample()
	if Nav.IsHiddenState(state) then return nil end
	local dn, dw = Nav.TargetOffset()
	if not dn then return nil end
	local d, area = sqrt(dn * dn + dw * dw), tonumber(target.area)
	if area and area > 0 then d = d > area and d - area or 0 end
	return d
end

function Nav.NextSpot(index)
	local t, E = target, ns.Engine
	if not (t and t.spots and t == engineWp and E and E.CycleSpot) then return false end
	return E.CycleSpot(t.stepIndex, t.goalIndex, index) ~= nil
end

function Nav.GetTargetZoneName()
	if not target then return nil end
	local C = ns.Compat
	local name = C and C.GetMapName and C.GetMapName(target.map)
	return name or target.zoneName
end

---------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------

local pendingStep = false

local function settleStep()
	if not pendingStep then return end
	pendingStep = false
	local Engine = ns.Engine
	if Engine and Engine.GetWaypoint then engineWp = Engine.GetWaypoint() end
	apply(true)
end

ns.On("WAYPOINT_CHANGED", function(wp)
	if firing then return end
	if dismissed and not samePoint(wp, engineWp) then dismissed = false end
	engineWp = wp
	if override then return end
	pendingStep = false
	apply(false)
end)

local function stepMoved()
	if override == nil and not dismissed then return end
	override, dismissed = nil, false
	if pendingStep then return end
	pendingStep = true
	if C_Timer and C_Timer.After then
		ns.After(0, settleStep)
	else
		settleStep()
	end
end
ns.On("STEP_CHANGED", stepMoved)
ns.On("GUIDE_CHANGED", stepMoved)

ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "nav" or (type(path) == "string" and path:sub(1, 4) == "nav.") then
		notify("OnSettings")
	elseif path == "ui.shown" or path == "ui" then
		Nav.Refresh()
	end
end)
ns.On("GUIDE_SHOWN", function() Nav.Refresh() end)

local function situationChanged()
	if target and not tC then resolve() end
	Nav.Refresh()
end
for _, event in ipairs({
	"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
	"PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
}) do
	ns.RegisterEvent(event, situationChanged)
end

ns.OnInit(function()
	refreshPalette()
	local T = ns.Theme
	if type(T) == "table" and type(T.OnChanged) == "function" then
		T.OnChanged(function()
			refreshPalette()
			notify("OnTheme")
		end)
	end
	notify("OnTheme")
	notify("OnSettings")
end)

ns.OnLogin(function()
	local Engine = ns.Engine
	if Engine and Engine.GetWaypoint then engineWp = Engine.GetWaypoint() end
	apply(false)
end)

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------

function Nav.SayHandedOff()
	if not (Nav.HandedOff and Nav.HandedOff()) then return false end
	local H = Nav.handoff
	if H and H.Yielding and H.Yielding() then
		ns.Print(L["Shortest Path Forever is guiding a journey of its own. Nolvus Guides' arrow comes back when it ends."])
	else
		ns.Print(L["Shortest Path Forever is guiding. Turn off \"Hand guiding to Shortest Path Forever\" (Options, Integrations) to use Nolvus Guides' arrow."])
	end
	return true
end

function Nav.HandoffOption(c)
	local was = c.disabled
	c.disabled = function()
		if Nav.HandedOff and Nav.HandedOff() then return true end
		return was ~= nil and was() or false
	end
	local why = L["Greyed out while Shortest Path Forever guides: it does this itself."]
	c.help = c.help and (c.help .. " " .. why) or why
	return c
end

-- "Drops over targets" hides the regular arrow only while a drop is actually on a unit.
-- Otherwise the arrow still points at the step's location (exploration, objects, or
-- a target too far for a nameplate). The around-you ring is its own toggle and hides
-- whenever a drop is on the target, in every Show the way with mode.
function Nav.ArrowSuppressedByDrop()
	if ns.Get("nav.pointer") ~= "drops" then return false end
	local P = Nav.platePin
	return P and P.DropCount and P.DropCount() > 0
end

function Nav.HiddenWithGuide()
	if ns.GuideShown() or not ns.Get("nav.hideArrowWithGuide") then return false end
	local D = ns.QoL and ns.QoL.Death
	return not (D and D.Guides and D.Guides(target))
end

function Nav.SayGuideHidden()
	if Nav.HiddenWithGuide() then
		ns.Print(L["The guide is hidden and \"Hide the arrow with the guide\" is on, so the arrow is hidden too: /nolvus show brings them back."])
	end
end

ns.RegisterCommand("arrow", function(rest)
	local arg = (rest or ""):lower()
	if arg == "reset" then
		ns.Set("nav.arrowPos", nil)
	elseif arg == "show" or arg == "hide" then
		if arg == "show" and Nav.SayHandedOff() then return end
		ns.Set("nav.arrow", arg == "show")
		if arg == "show" then Nav.SayGuideHidden() end
	else
		if not ns.Get("nav.arrow") and Nav.SayHandedOff() then return end
		ns.Set("nav.arrow", not ns.Get("nav.arrow"))
		if ns.Get("nav.arrow") then Nav.SayGuideHidden() end
	end
end, L["Waypoint arrow: show, hide, reset"])

local function parseWay(s)
	local x, y, label = s:match("^%s*(%d+[,%.]?%d*)%s+(%d+[,%.]?%d*)(.*)$")
	if x and (label == "" or label:match("^%s")) then
		if (x:find("%d,%d") ~= nil) ~= (y:find("%d,%d") ~= nil) then return end
		x, y = x:gsub(",", "."), y:gsub(",", ".")
	else
		x, y, label = s:match("^%s*([%d%.]+)[%s,]+([%d%.]+)(.*)$")
	end
	return tonumber(x), tonumber(y), label and label:match("^%s*(.-)%s*$")
end

ns.RegisterCommand("way", function(rest)
	local x, y, label = parseWay(rest or "")
	if x and y and (x > 100 or y > 100) then x = nil end
	if not (x and y) then
		if (rest or ""):match("^%s*$") then
			Nav.ClearTarget()
		else
			ns.Print(L["Usage: /nolvus way <x> <y> [label]"])
		end
		return
	end
	local C = ns.Compat
	local map = C and C.GetPlayerMapPosition and C.GetPlayerMapPosition()
	if not map then
		ns.Print(L["No position here: the game gives none in instances and on some maps."])
		return
	end
	if Nav.SetTarget(map, x, y, label ~= "" and label or nil) then Nav.SayGuideHidden() end
end, L["Point the arrow at x y on your current map (no argument clears it)"])
