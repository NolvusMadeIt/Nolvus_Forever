-- Nolvus Guides: waypoint arrow.
-- Points at the active target: the guide's next point (Engine.lua), or else the map pin the
-- player placed (the game's own user waypoint). It only redraws while it is on screen
-- and has a target; with nothing to point at, its OnUpdate is removed entirely.
local _, NG = ...

local arrow, tex, label, sub
local target          -- { mapID, x, y, title }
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
-- (no position here, or the point is on another continent).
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
		local clear = NG:Get("arrowClearDist")
		if clear > 0 and dist <= clear then C_Map.ClearUserWaypoint(); return end
	else
		-- A guide point: within its own arrival distance, say so and tell the guide once.
		local radius = target.radius or NG:Get("arrowClearDist")
		if radius > 0 and dist <= radius then
			tex:SetAlpha(0.35)
			NG:SetLabel(sub, "You are here")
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
	tex:SetRotation(bearing - facing)
	tex:SetAlpha(1)
	NG:SetLabel(sub, string.format("%d yd", dist + 0.5))
end

function NG:RefreshArrow()
	if not arrow then return end
	target = currentTarget()
	local show = self:Get("showArrow") and not self:IsSuppressed() and target ~= nil
	arrow:SetScale(self:Get("arrowScale"))
	arrow:SetMovable(not self:Get("lockFrames"))
	local ts = self:Get("arrowTextSize")
	self:StyleText(label, ts, "OUTLINE")
	self:StyleText(sub, math.max(8, ts - 1), "OUTLINE")
	local ac = self:Color("accent")
	tex:SetVertexColor(ac[1], ac[2], ac[3], 1)
	self:SetLabel(label, target and target.title or "")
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
	arrow:SetClampedToScreen(true)
	arrow:EnableMouse(true)
	arrow:RegisterForDrag("LeftButton")
	arrow:RegisterForClicks("RightButtonUp")
	arrow:SetScript("OnDragStart", function(self) if not NG:Get("lockFrames") then self:StartMoving() end end)
	arrow:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); NG:SavePosition("arrow", self) end)
	arrow:SetScript("OnClick", function()
		-- Right-click clears a map pin target.
		if target and target.isUserPin then C_Map.ClearUserWaypoint() end
	end)
	tex = arrow:CreateTexture(nil, "ARTWORK")
	tex:SetAtlas("Navigation-Tracked-Arrow", true) -- native size, never stretched
	tex:SetPoint("CENTER")
	label = NG:CreateText(arrow, "OVERLAY", NG:Get("arrowTextSize"), "OUTLINE")
	label:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	sub = NG:CreateText(arrow, "OVERLAY", math.max(8, NG:Get("arrowTextSize") - 1), "OUTLINE")
	sub:SetPoint("TOP", label, "BOTTOM", 0, -1)
	sub:SetTextColor(1, 0.82, 0)
	NG:RestorePosition("arrow", arrow, "TOP", 0, -120)
	arrow:Hide()

	NG:On("USER_WAYPOINT_UPDATED", function() NG:RefreshArrow() end)
	NG:On("PLAYER_ENTERING_WORLD", function() NG:RefreshArrow() end)
	NG:Watch({ "showArrow", "arrowScale", "arrowTextSize", "lockFrames", "suppressed", "theme",
		"customColors", "font" }, function() NG:RefreshArrow() end)
	NG:Watch({ "position:arrow" }, function() NG:RestorePosition("arrow", arrow, "TOP", 0, -120) end)
	NG.arrow = arrow
	NG:RefreshArrow()
end)
