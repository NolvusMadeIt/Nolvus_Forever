-- Nolvus Guides: waypoint pins on the world map and the minimap.
-- Shows the same points the arrow works from (NG:ActivePoints: your waypoints, or the
-- guide's current point). Layout rules, in the style of other guide addons:
--   * one small pin per waypoint (world map 18.5 px, minimap 16.5 px), same art for all;
--   * hover shows "name (x, y)"; right-click a pin of yours for Remove / Remove all;
--   * a dotted line joins the pins (minimap: from you to the first pin), switchable;
--   * on the minimap a pin that is out of range slides to the rim as a small arrow, and
--     the pins after it are hidden so the rim never fills up;
--   * Ctrl + right-click on the world map starts a new waypoint (replacing the others),
--     Shift + right-click adds one behind them.
-- Art is Blizzard's own Interface\Minimap\Minimap-Waypoint-MapPin-Tracked (32x32, drawn
-- smaller, never larger) and Interface\Vehicles\Arrow (128x64, drawn smaller).
-- Work only happens while there is a point to show: the minimap OnUpdate is removed otherwise.
local _, NG = ...

local PIN_TEX = "Interface\\Minimap\\Minimap-Waypoint-MapPin-Tracked"
local PREVIEW_TEX = "Interface\\Minimap\\Minimap-Waypoint-MapPin-Untracked"
local EDGE_TEX = "Interface\\Minimap\\Minimap-QuestArrow"
local WORLD_SIZE, MINI_SIZE = 18.5, 16.5
local WORLD_GAP, MINI_GAP = 14, 9      -- pixels between path dots
local MAX_WORLD_DOTS, MAX_MINI_DOTS = 90, 40
local EDGE = 0.9                        -- fraction of the minimap radius where pins stop

local worldLayer, miniLayer
local worldPins, miniPins, worldDots, miniDots = {}, {}, {}, {}
local acc = 0
local lastM, lastX, lastY, lastF, lastZ   -- what the minimap was last drawn for

local function wantPoints()
	if not NG:Get("pinsShow") or NG:IsSuppressed() then return {} end
	return NG:ActivePoints()
end

-- Pin frames -----------------------------------------------------------------
local function pinTip(self)
	local p = self.point
	if not p then return end
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	GameTooltip:AddLine(string.format("%s (%.2f, %.2f)", p.title or "", (p.x or 0) * 100, (p.y or 0) * 100))
	GameTooltip:Show()
end

local function pinClick(self)
	local p = self.point
	if not (p and p.manual and MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(self, function(_, root)
		root:CreateTitle(p.title or "Waypoint")
		root:CreateButton("Remove waypoint", function() NG:RemoveWaypoint(p) end)
		root:CreateButton("Remove all waypoints", function() NG:ClearWaypoints() end)
	end)
end

local function newPin(parent, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	b:EnableMouse(true)
	b:RegisterForClicks("RightButtonUp")
	b:SetScript("OnEnter", pinTip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", pinClick)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetTexture(PIN_TEX)
	b.icon:SetAllPoints()
	return b
end

local function pinAt(list, parent, i, size)
	local b = list[i]
	if not b then b = newPin(parent, size); list[i] = b end
	return b
end

local function hideFrom(list, from)
	for i = from, #list do
		list[i]:Hide()
		list[i].point = nil
	end
end

local function dotAt(list, layer, i)
	local d = list[i]
	if not d then
		d = layer:CreateTexture(nil, "ARTWORK")
		d:SetColorTexture(1, 1, 1, 0.85)
		list[i] = d
	end
	return d
end

local function hideDots(list, from)
	for i = from, #list do list[i]:Hide() end
end

-- Dots along a segment; `keep(x, y)` may reject a dot (outside the minimap circle).
local function lineDots(list, layer, n, max, ax, ay, bx, by, gap, size, anchor, rel, keep)
	local dx, dy = bx - ax, by - ay
	local len = math.sqrt(dx * dx + dy * dy)
	local steps = math.floor(len / gap)
	for s = 1, steps do
		if n >= max then return n end
		local x, y = ax + dx * s / (steps + 1), ay + dy * s / (steps + 1)
		if not keep or keep(x, y) then
			n = n + 1
			local d = dotAt(list, layer, n)
			d:SetSize(size, size)
			d:ClearAllPoints()
			d:SetPoint("CENTER", rel, anchor, x, y)
			d:Show()
		end
	end
	return n
end

-- World map ------------------------------------------------------------------
-- Where a point lies on the map being shown (its own map, or a parent map of it).
local function onMap(shown, p)
	if p.mapID == shown then return p.x, p.y end
	local cont, wx, wy = NG.WorldPos(p.mapID, p.x, p.y)
	if not cont then return end
	local m, pos = C_Map.GetMapPosFromWorldPos(cont, CreateVector2D(wx, wy), shown)
	if not (m and pos) then return end
	if pos.x < 0 or pos.x > 1 or pos.y < 0 or pos.y > 1 then return end
	return pos.x, pos.y
end

local function refreshWorld()
	if not worldLayer then return end
	if not WorldMapFrame:IsShown() then
		hideFrom(worldPins, 1); hideDots(worldDots, 1)
		return
	end
	local shown = WorldMapFrame:GetMapID()
	local canvas = WorldMapFrame:GetCanvas()
	local w, h = canvas:GetWidth(), canvas:GetHeight()
	local k = 1 / ((canvas:GetScale() or 1) > 0 and canvas:GetScale() or 1)  -- constant on-screen size
	local points = shown and wantPoints() or {}
	local pos, shownCount = {}, 0
	for i, p in ipairs(points) do
		local nx, ny = onMap(shown, p)
		if nx then
			pos[i] = { nx * w, -ny * h }
			shownCount = shownCount + 1
			local pin = pinAt(worldPins, worldLayer, shownCount, WORLD_SIZE)
			pin.point = p
			pin.icon:SetTexture(PIN_TEX)
			pin:SetSize(WORLD_SIZE, WORLD_SIZE)
			pin:SetScale(k)
			pin:ClearAllPoints()
			pin:SetPoint("CENTER", canvas, "TOPLEFT", pos[i][1], pos[i][2])
			pin:Show()
		end
	end
	-- Upcoming guide-step pins (world map only). They do not join the path dots
	-- and are not drawn on the minimap, so the rim arrow and trailing dots stay as they are.
	if NG:Get("previewPins") and NG.UpcomingPoints then
		local first = points[1]
		if first and first == NG.guideWaypoint then
			for _, p in ipairs(NG:UpcomingPoints(NG:Get("previewPinCount") or 5)) do
				local nx, ny = onMap(shown, p)
				if nx then
					shownCount = shownCount + 1
					local pin = pinAt(worldPins, worldLayer, shownCount, WORLD_SIZE)
					pin.point = p
					pin.icon:SetTexture(PREVIEW_TEX)
					pin:SetSize(WORLD_SIZE, WORLD_SIZE)
					pin:SetScale(k)
					pin:ClearAllPoints()
					pin:SetPoint("CENTER", canvas, "TOPLEFT", nx * w, -ny * h)
					pin:Show()
				end
			end
		end
	end
	hideFrom(worldPins, shownCount + 1)
	local n = 0
	if NG:Get("pinsLines") then
		for i = 1, #points - 1 do
			local a, b = pos[i], pos[i + 1]
			if a and b then
				n = lineDots(worldDots, worldLayer, n, MAX_WORLD_DOTS, a[1], a[2], b[1], b[2], WORLD_GAP * k, 3 * k, "TOPLEFT", canvas)
			end
		end
	end
	hideDots(worldDots, n + 1)
end

-- Minimap --------------------------------------------------------------------
local function refreshMini()
	if not miniLayer then return end
	local points = wantPoints()
	if #points == 0 then
		hideFrom(miniPins, 1); hideDots(miniDots, 1)
		miniLayer:SetScript("OnUpdate", nil)
		return
	end
	local radius = C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
	local half = Minimap:GetWidth() / 2
	local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or nil
	local sinF, cosF
	if facing then sinF, cosF = math.sin(facing), math.cos(facing) end
	local lineOn = NG:Get("pinsLines")
	local shownCount, n, hidden = 0, 0, false
	local px, py = 0, 0               -- previous pin, in minimap pixels (starts at you)
	local inside = function(x, y) return x * x + y * y <= (EDGE * half) ^ 2 end
	for i, p in ipairs(points) do
		local east, north = NG:Offset(p.mapID, p.x, p.y)
		if east and radius and radius > 0 and not hidden then
			local nx, ny = east / radius, north / radius
			if facing then nx, ny = nx * cosF + ny * sinF, -nx * sinF + ny * cosF end
			local d2 = (nx * nx + ny * ny) / (EDGE * EDGE)
			local edge = d2 > 1
			if edge then
				local d = math.sqrt(d2)
				nx, ny = nx / d, ny / d
			end
			shownCount = shownCount + 1
			local pin = pinAt(miniPins, miniLayer, shownCount, MINI_SIZE)
			pin.point = p
			pin:ClearAllPoints()
			pin:SetPoint("CENTER", Minimap, "CENTER", nx * half, ny * half)
			if not pin.edge then
				pin.edge = pin:CreateTexture(nil, "ARTWORK")
				pin.edge:SetTexture(EDGE_TEX)
				pin.edge:SetSize(32, 32)
				pin.edge:SetPoint("CENTER")
			end
			if edge then
				pin.icon:Hide(); pin.edge:Show()
				pin.edge:SetRotation(math.atan2(-nx, ny))
				hidden = true            -- the rest wait behind this one
			else
				pin.icon:Show(); pin.edge:Hide()
			end
			pin:Show()
			if lineOn then
				n = lineDots(miniDots, miniLayer, n, MAX_MINI_DOTS, px, py, nx * half, ny * half, MINI_GAP, 2.5, "CENTER", Minimap, inside)
			end
			px, py = nx * half, ny * half
		end
	end
	hideFrom(miniPins, shownCount + 1)
	hideDots(miniDots, n + 1)
	if not miniLayer:GetScript("OnUpdate") then
		acc = 0
		miniLayer:SetScript("OnUpdate", function(_, dt)
			-- Every frame you move, turn (rotating minimap) or zoom, so the pins and the rim
			-- arrow glide; standing still it redraws twice a second.
			acc = acc + dt
			local m, x, y
			if NG.PlayerMapPosition then m, x, y = NG.PlayerMapPosition() end
			local f = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
			local z = Minimap.GetZoom and Minimap:GetZoom() or 0
			if acc < 0.5 and m == lastM and x == lastX and y == lastY and f == lastF and z == lastZ then return end
			acc = 0
			lastM, lastX, lastY, lastF, lastZ = m, x, y, f, z
			refreshMini()
		end)
	end
end

-- For the offline tests: how many pins and dots are showing.
function NG:PinStats()
	local function shown(list) local c = 0 for _, f in ipairs(list) do if f:IsShown() then c = c + 1 end end return c end
	return { world = shown(worldPins), mini = shown(miniPins), worldDots = shown(worldDots), miniDots = shown(miniDots),
		worldPins = worldPins, miniPins = miniPins }
end

function NG:RefreshPins()
	refreshWorld()
	refreshMini()
end

-- Setup ------------------------------------------------------------------------
local worldReady
local function setupWorld()
	if worldReady or not (WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame.AddCanvasClickHandler) then return end
	worldReady = true
	local canvas = WorldMapFrame:GetCanvas()
	worldLayer = CreateFrame("Frame", nil, canvas)
	worldLayer:SetAllPoints(canvas)
	worldLayer:SetFrameLevel(canvas:GetFrameLevel() + 60)
	WorldMapFrame:HookScript("OnShow", refreshWorld)
	WorldMapFrame:HookScript("OnHide", refreshWorld)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", refreshWorld)
	hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", refreshWorld)
	-- Ctrl + right-click: a new waypoint replaces the others. Shift + right-click: add one.
	-- Returning true stops the map from also zooming out.
	WorldMapFrame:AddCanvasClickHandler(function(map, button, cx, cy)
		if button ~= "RightButton" or not NG:Get("manualWaypoints") then return false end
		local ctrl, shift = IsControlKeyDown(), IsShiftKeyDown()
		if not (ctrl or shift) then return false end
		local mapID = map:GetMapID()
		if not mapID or (C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(mapID)) then return false end
		NG:AddWaypoint(mapID, cx, cy, nil, not ctrl)
		return true
	end, 100)
	refreshWorld()
end

NG:AddModule("Pins", function()
	miniLayer = CreateFrame("Frame", nil, Minimap)
	miniLayer:SetAllPoints(Minimap)
	miniLayer:SetFrameLevel(Minimap:GetFrameLevel() + 12)
	setupWorld()
	NG:On("ADDON_LOADED", function() setupWorld() end)
	NG:On("PLAYER_ENTERING_WORLD", function() setupWorld(); NG:RefreshPins() end)
	NG:Watch({ "pinsShow", "pinsLines", "previewPins", "previewPinCount", "suppressed", "standby", "hideInRaid" }, function() NG:RefreshPins() end)
	NG:RefreshPins()
end)
