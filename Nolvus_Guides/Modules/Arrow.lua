-- Nolvus Guides: waypoint arrow and waypoint list.
-- The arrow points at the active target: your own waypoints first (the game's Ctrl+click
-- map pin, Ctrl or Shift + right-click on the world map, or /ng way), else the guide's
-- next point (Engine.lua). Your waypoints work as a short list: reaching one that has
-- another behind it removes it and the arrow turns to the next; the last one is cleared
-- on arrival when "Clear final waypoint on reach" is on (otherwise it stays and the arrow
-- says "You are here").
--
-- Two styles:
--   "orbit" (default): the arrow circles the middle of the screen, where your character
--     stands, on the side the target lies, and turns to point at it. Method: an ellipse
--     around the screen centre, because the game gives addons no way to draw on the ground.
--   "fixed": the arrow stays where you drag it and turns in place.
-- Art is our own 128x128 high-res copies of four Forever in-game arrows (nav chevron,
-- super-tracker, quest, vignette). The default is the quest arrow. Each is a TGA with a
-- true alpha channel, drawn at or below its native 128 px so it stays sharp. The art
-- points up, the same way GetPlayerFacing of 0 does.
-- It redraws on a timer only while shown; with nothing to point at, OnUpdate is removed.
local _, NG = ...

local MEDIA = "Interface\\AddOns\\Nolvus_Guides\\Media\\"
local ICONS = {
	nav      = MEDIA .. "ArrowNav",
	super    = MEDIA .. "ArrowSuper",
	quest    = MEDIA .. "ArrowQuest",
	vignette = MEDIA .. "ArrowVignette",
}
local NATIVE = 128
local BASE   = 64                -- size at arrowScale 1; scale 2.0 = native 128 px

local arrow, tex, dot, label, sub
local target          -- the point the arrow is on: { mapID, x, y, title, radius, key, icon, manual }
local manual = {}     -- your own waypoints, first = the one the arrow points at
NG.manual = manual
local elapsed = 0
local axes = {}       -- per-map world axis cache: east/south unit vectors

local function worldPos(mapID, x, y)
	local cont, pos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
	if not cont or not pos then return end
	return cont, pos.x, pos.y
end
NG.WorldPos = worldPos

-- Work out how map directions line up with world coordinates for this map, once.
local function mapAxes(mapID)
	local a = axes[mapID]
	if a ~= nil then return a end
	local c0, x0, y0 = worldPos(mapID, 0, 0)
	local _, x1, y1 = worldPos(mapID, 1, 0)
	local _, x2, y2 = worldPos(mapID, 0, 1)
	if not (c0 and x1 and x2) then axes[mapID] = false; return false end
	local ex, ey = x1 - x0, y1 - y0
	local sx, sy = x2 - x0, y2 - y0
	local el, sl = math.sqrt(ex * ex + ey * ey), math.sqrt(sx * sx + sy * sy)
	if el == 0 or sl == 0 then axes[mapID] = false; return false end
	a = { ex / el, ey / el, sx / sl, sy / sl }
	axes[mapID] = a
	return a
end

local function playerPosition()
	local mapID = C_Map.GetBestMapForUnit("player")
	if not mapID then return end
	local pos = C_Map.GetPlayerMapPosition(mapID, "player")
	if not pos then return end
	local px, py = pos:GetXY()
	return mapID, px, py
end

-- Where a map point lies from the player: yards east, yards north, straight-line yards.
-- nil when it cannot be told (no position here, or another continent). World positions
-- come from C_Map.GetWorldPosFromMapPos for both ends, so different zone maps compare fine.
function NG:Offset(mapID, x, y)
	local m, px, py = playerPosition()
	if not m then return end
	local cp, wx, wy = worldPos(m, px, py)
	local ct, tx, ty = worldPos(mapID, x, y)
	local a = mapAxes(m)
	if not (cp and ct and a) or cp ~= ct then return end
	local dx, dy = tx - wx, ty - wy
	return dx * a[1] + dy * a[2], -(dx * a[3] + dy * a[4]), math.sqrt(dx * dx + dy * dy)
end

function NG:MapDistance(mapID, x, y)
	local _, _, d = self:Offset(mapID, x, y)
	return d
end

-- The points the map and minimap draw: your waypoints, or the guide's point when you
-- have none.
function NG:ActivePoints()
	if #manual > 0 then return manual end
	if self.guideWaypoint then return { self.guideWaypoint } end
	return manual
end

local function currentTarget()
	return manual[1] or NG.guideWaypoint
end

local function orbiting() return NG:Get("arrowStyle") ~= "fixed" end

-- Waypoint list ----------------------------------------------------------------
local function changed()
	NG:RefreshArrow()
	if NG.RefreshPins then NG:RefreshPins() end
end

local function nextTitle()
	local highest = 0
	for _, p in ipairs(manual) do
		local n = p.title and tonumber(p.title:match("^Waypoint (%d+)$"))
		if n and n > highest then highest = n end
	end
	return "Waypoint " .. (highest + 1)
end

-- Same place as the last one: the older is replaced by the new one.
function NG:AddWaypoint(mapID, x, y, title, chain, fromGame)
	if not (mapID and x and y) then return end
	if not chain then self:ClearWaypoints(true) end
	local last = manual[#manual]
	if last and last.mapID == mapID and math.abs(last.x - x) < 0.0005 and math.abs(last.y - y) < 0.0005 then
		table.remove(manual)
	end
	manual[#manual + 1] = { mapID = mapID, x = x, y = y, title = title or nextTitle(), manual = true, game = fromGame or nil }
	changed()
end

function NG:RemoveWaypoint(p)
	for i, q in ipairs(manual) do
		if q == p then
			table.remove(manual, i)
			if p.game and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then C_Map.ClearUserWaypoint() end
			break
		end
	end
	changed()
end

function NG:ClearWaypoints(quiet)
	local hadGame
	for i = #manual, 1, -1 do
		if manual[i].game then hadGame = true end
		manual[i] = nil
	end
	if hadGame and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then C_Map.ClearUserWaypoint() end
	if not quiet then changed() end
end

-- The game's own pin (Ctrl+click on the map, /way style links) is mirrored into the list.
local function syncGamePin()
	if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		local p = C_Map.GetUserWaypoint()
		if p and p.position then
			local first = manual[1]
			if first and first.game and first.mapID == p.uiMapID
				and math.abs(first.x - p.position.x) < 0.0005 and math.abs(first.y - p.position.y) < 0.0005 then
				return
			end
			-- A new pin replaces the list (the game already holds the new pin itself).
			for i = #manual, 1, -1 do manual[i] = nil end
			NG:AddWaypoint(p.uiMapID, p.position.x, p.position.y, "Map pin", true, true)
			return
		end
	end
	for i = #manual, 1, -1 do
		if manual[i].game then table.remove(manual, i) end
	end
	changed()
end

-- Arrow ------------------------------------------------------------------------
-- Place the arrow on the ellipse around the screen centre. angle 0 = straight ahead
-- (above the centre), growing counter-clockwise like GetPlayerFacing.
local function placeOrbit(angle)
	local size = NG:Get("arrowOrbit")
	local w, h = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
	local rx = w * size * 0.09 * 0.5
	local ry = h * size * 0.09 * 0.6 * 0.6
	arrow:ClearAllPoints()
	arrow:SetPoint("CENTER", UIParent, "CENTER", -rx * math.sin(angle), ry * math.cos(angle))
end

local function iconPath()
	return ICONS[NG:Get("arrowIcon")] or ICONS.quest
end

local function arrowSize()
	local s = math.min(NATIVE, BASE * NG:Get("arrowScale"))
	return s, s
end

local function arrived(text)
	tex:SetAlpha(0.35)
	NG:SetLabel(sub, text)
	if orbiting() then placeOrbit(0) end
end

local function update(_, dt)
	elapsed = elapsed + dt
	if elapsed < NG:Get("updateInterval") / 1000 then return end
	elapsed = 0
	local facing = GetPlayerFacing()
	if not (facing and target) then
		tex:SetAlpha(0.25); NG:SetLabel(sub, "No position here")
		return
	end
	local east, north, dist = NG:Offset(target.mapID, target.x, target.y)
	if not east then
		tex:SetAlpha(0.25); NG:SetLabel(sub, "Different continent")
		return
	end
	if target.manual then
		-- Your own waypoint: at the arrival distance it is done. One with another behind it
		-- is removed and the arrow turns to the next; the last is cleared if that is on.
		local near = NG:Get("arrowClearDist")
		if near > 0 and dist <= near then
			if #manual > 1 or NG:Get("clearFinalOnReach") then
				NG:RemoveWaypoint(target)
				return
			end
			arrived("You are here")
			return
		end
	else
		-- A guide point: within its own arrival distance, say so and tell the guide once.
		local radius = target.radius or NG:Get("arrowClearDist")
		if radius > 0 and dist <= radius then
			arrived("You are here")
			if not target.arrived then
				target.arrived = true
				if NG.guide and NG.guide.onArrive then NG.guide.onArrive(target) end
			end
			return
		end
		if target.arrived and dist > radius * 2 then target.arrived = nil end
	end
	-- Bearing counter-clockwise from north (same convention as GetPlayerFacing).
	local angle = math.atan2(-east, north) - facing
	tex:SetRotation(angle)
	tex:SetAlpha(1)
	if dot:IsShown() then
		local d = tex:GetWidth() * 0.5 + 10
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", arrow, "CENTER", d * math.sin(angle), -d * math.cos(angle))
	end
	if orbiting() then placeOrbit(angle) end
	NG:SetLabel(sub, string.format("%d yd", dist + 0.5))
end

function NG:RefreshArrow()
	if not arrow then return end
	target = currentTarget()
	local show = self:Get("showArrow") and not self:IsSuppressed() and target ~= nil
	local w, h = arrowSize()
	tex:SetTexture(iconPath())
	tex:SetSize(w, h)
	arrow:SetMovable(not self:Get("lockFrames") and not orbiting())
	local ts = self:Get("arrowTextSize")
	self:StyleText(label, ts, "OUTLINE")
	self:StyleText(sub, math.max(8, ts - 1), "OUTLINE")
	self:SetLabel(label, target and target.title or "")
	local icon, crop
	if target and target.icon and self.StepIconPath then icon, crop = self.StepIconPath(target.icon) end
	if icon then
		dot:SetTexture(icon)
		if crop then dot:SetTexCoord(0.08, 0.92, 0.08, 0.92) else dot:SetTexCoord(0, 1, 0, 1) end
		dot:Show()
	else
		dot:Hide()
	end
	if not orbiting() then NG:RestorePosition("arrow", arrow, "TOP", 0, -120) end
	if show then
		arrow:Show()
		elapsed = 1
		arrow:SetScript("OnUpdate", update)
	else
		arrow:SetScript("OnUpdate", nil)
		arrow:Hide()
	end
end

-- /ng way X Y puts a waypoint on the map you are in (0-100 values); chain adds it behind
-- the ones you already have.
function NG:SetMapWaypoint(x, y, chain)
	local mapID = C_Map.GetBestMapForUnit("player")
	if not (mapID and x and y) then return end
	self:AddWaypoint(mapID, x / 100, y / 100, nil, chain)
end

local function showMenu()
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(arrow, function(_, root)
		root:CreateTitle(target and target.title or "Waypoint arrow")
		if #manual > 0 then
			root:CreateButton("Remove waypoint", function() if manual[1] then NG:RemoveWaypoint(manual[1]) end end)
			root:CreateButton("Remove all waypoints", function() NG:ClearWaypoints() end)
		end
		local locked = NG:Get("lockFrames")
		root:CreateButton(locked and "Unlock frames" or "Lock frames", function() NG:Set("lockFrames", not locked) end)
	end)
end
NG.ShowArrowMenu = showMenu

NG:AddModule("Arrow", function()
	arrow = CreateFrame("Button", "NolvusGuidesArrow", UIParent)
	arrow:SetSize(64, 64)
	arrow:SetFrameStrata("MEDIUM")
	arrow:SetClampedToScreen(true)
	arrow:EnableMouse(true)
	arrow:RegisterForDrag("LeftButton")
	arrow:RegisterForClicks("RightButtonUp")
	arrow:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") and not orbiting() then self:StartMoving() end
	end)
	arrow:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if not orbiting() then NG:SavePosition("arrow", self) end
	end)
	arrow:SetScript("OnClick", showMenu)
	tex = arrow:CreateTexture(nil, "ARTWORK")
	tex:SetTexture(iconPath())
	tex:SetPoint("CENTER")
	tex:SetSize(arrowSize())
	dot = arrow:CreateTexture(nil, "OVERLAY")
	dot:SetSize(20, 20)
	dot:SetPoint("CENTER", arrow, "CENTER", 0, -arrowSize() * 0.5 - 4)
	dot:Hide()
	label = NG:CreateText(arrow, "OVERLAY", NG:Get("arrowTextSize"), "OUTLINE")
	label:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	label:SetWidth(260)
	label:SetWordWrap(true)
	sub = NG:CreateText(arrow, "OVERLAY", math.max(8, NG:Get("arrowTextSize") - 1), "OUTLINE")
	sub:SetPoint("TOP", label, "BOTTOM", 0, -1)
	sub:SetTextColor(1, 0.82, 0)
	NG:RestorePosition("arrow", arrow, "TOP", 0, -120)
	arrow:Hide()

	NG:On("USER_WAYPOINT_UPDATED", syncGamePin)
	NG:On("PLAYER_ENTERING_WORLD", function() syncGamePin() end)
	NG:Watch({ "showArrow", "arrowScale", "arrowTextSize", "arrowStyle", "arrowIcon", "arrowOrbit", "lockFrames",
		"suppressed", "theme", "customColors", "font" }, function() NG:RefreshArrow() end)
	NG:Watch({ "position:arrow" }, function() NG:RefreshArrow() end)
	NG.arrow = arrow
	NG:RefreshArrow()
end)
