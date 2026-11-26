-- Nolvus Guides: waypoint arrow.
-- Points at the active target: the guide's next point (Engine.lua), or else the map pin
-- the player placed (the game's own user waypoint).
--
-- Two styles:
--   "orbit" (default): a chevron that circles the middle of the screen, where your
--     character stands, on the side the target lies, and turns to point at it. Same
--     method as the circling "icon arrow" of other guide addons: an ellipse around the
--     screen centre, because the game gives addons no way to draw on the ground.
--   "fixed": the chevron stays where you drag it and turns in place.
-- Art is Blizzard's own tracked-objective chevron at its atlas size (only scaled evenly).
-- It redraws on a timer only while shown; with nothing to point at, OnUpdate is removed.
local _, NG = ...

local arrow, spin, tex, dot, label, sub
local target          -- { mapID, x, y, title, radius, key, icon, isUserPin }
local elapsed = 0
local axes = {}       -- per-map world axis cache: east/south unit vectors

local function worldPos(mapID, x, y)
	local cont, pos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
	if not cont or not pos then return end
	return cont, pos.x, pos.y
end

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

-- Distance in yards from the player to a map point, or nil when it cannot be told
-- (no position here, or the point is on another continent). World positions come
-- from C_Map.GetWorldPosFromMapPos for both ends, so different zone maps compare fine.
function NG:MapDistance(mapID, x, y)
	local m, px, py = playerPosition()
	if not m then return end
	local cp, wx, wy = worldPos(m, px, py)
	local ct, tx, ty = worldPos(mapID, x, y)
	if not (cp and ct) or cp ~= ct then return end
	local dx, dy = tx - wx, ty - wy
	return math.sqrt(dx * dx + dy * dy)
end

local function currentTarget()
	if NG.guideWaypoint then return NG.guideWaypoint end
	if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
		local p = C_Map.GetUserWaypoint()
		if p and p.position then
			return { mapID = p.uiMapID, x = p.position.x, y = p.position.y, title = "Map pin", isUserPin = true }
		end
	end
end

local function orbiting() return NG:Get("arrowStyle") ~= "fixed" end

-- Place the arrow on the ellipse around the screen centre. angle 0 = straight ahead
-- (above the centre), growing counter-clockwise like GetPlayerFacing.
local function placeOrbit(angle)
	local size = NG:Get("arrowOrbit")
	local w, h = UIParent:GetWidth() or 1024, UIParent:GetHeight() or 768
	local rx = w * size * 0.09 * 0.5
	local ry = h * size * 0.09 * 0.6 * 0.6
	local s = arrow:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if s <= 0 then s = 1 end
	arrow:ClearAllPoints()
	arrow:SetPoint("CENTER", UIParent, "CENTER", -rx * math.sin(angle) / s, ry * math.cos(angle) / s)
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
	local mapID, px, py = playerPosition()
	local facing = GetPlayerFacing()
	if not (mapID and facing and target) then
		tex:SetAlpha(0.25); NG:SetLabel(sub, "No position here")
		return
	end
	local cp, wx, wy = worldPos(mapID, px, py)
	local ct, tx, ty = worldPos(target.mapID, target.x, target.y)
	local a = mapAxes(mapID)
	if not (cp and ct and a) or cp ~= ct then
		tex:SetAlpha(0.25); NG:SetLabel(sub, "Different continent")
		return
	end
	local dx, dy = tx - wx, ty - wy
	local dist = math.sqrt(dx * dx + dy * dy)
	if target.isUserPin then
		-- Your own map pin is never removed; within the arrival distance we just say so.
		local near = NG:Get("arrowClearDist")
		if near > 0 and dist <= near then arrived("You are here"); return end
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
	local east = dx * a[1] + dy * a[2]
	local north = -(dx * a[3] + dy * a[4])
	-- Bearing counter-clockwise from north (same convention as GetPlayerFacing).
	local bearing = math.atan2(-east, north)
	local angle = bearing - facing
	tex:SetRotation(angle)
	tex:SetAlpha(1)
	if dot:IsShown() then
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", spin, "CENTER", -22 * math.sin(angle), 22 * math.cos(angle))
	end
	if orbiting() then placeOrbit(angle) end
	NG:SetLabel(sub, string.format("%d yd", dist + 0.5))
end

function NG:RefreshArrow()
	if not arrow then return end
	target = currentTarget()
	local show = self:Get("showArrow") and not self:IsSuppressed() and target ~= nil
	arrow:SetScale(self:Get("arrowScale"))
	arrow:SetMovable(not self:Get("lockFrames") and not orbiting())
	local ts = self:Get("arrowTextSize")
	self:StyleText(label, ts, "OUTLINE")
	self:StyleText(sub, math.max(8, ts - 1), "OUTLINE")
	local ac = self:Color("accent")
	tex:SetVertexColor(ac[1], ac[2], ac[3], 1)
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

-- Place a map pin on the player's current map from /ng way X Y (0-100 values).
function NG:SetMapWaypoint(x, y)
	local mapID = C_Map.GetBestMapForUnit("player")
	if not (mapID and x and y) then return end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapID) then return end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100))
end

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
	arrow:SetScript("OnClick", function()
		-- Right-click clears a map pin target (your choice; nothing clears it on its own).
		if target and target.isUserPin then C_Map.ClearUserWaypoint() end
	end)
	-- The chevron sits in its own frame scaled up evenly, so the atlas keeps its shape.
	spin = CreateFrame("Frame", nil, arrow)
	spin:SetSize(32, 32)
	spin:SetPoint("CENTER")
	spin:SetScale(1.6)
	tex = spin:CreateTexture(nil, "ARTWORK")
	tex:SetAtlas("Navigation-Tracked-Arrow", true) -- native size, never stretched
	tex:SetPoint("CENTER")
	dot = arrow:CreateTexture(nil, "OVERLAY")
	dot:SetSize(18, 18)
	dot:SetPoint("CENTER", spin, "CENTER", 0, 22)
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

	NG:On("USER_WAYPOINT_UPDATED", function() NG:RefreshArrow() end)
	NG:On("PLAYER_ENTERING_WORLD", function() NG:RefreshArrow() end)
	NG:Watch({ "showArrow", "arrowScale", "arrowTextSize", "arrowStyle", "arrowOrbit", "lockFrames",
		"suppressed", "theme", "customColors", "font" }, function() NG:RefreshArrow() end)
	NG:Watch({ "position:arrow" }, function() NG:RefreshArrow() end)
	NG.arrow = arrow
	NG:RefreshArrow()
end)
