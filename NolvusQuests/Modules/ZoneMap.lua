-- Nolvus Guides: zone map. A small window of the current zone using the game's own
-- map art (C_Map.GetMapArtLayerTextures), so it is unfogged and never uses custom
-- drawings. Auto-zoom keeps you and the current waypoint in view; auto-hide puts
-- the window away when there is no point to follow, unless a map preview is up.
local _, NG = ...

local VIEW = 220
local CHROME_TOP, CHROME = 24, 8
local PLAYER_SIZE, PIN_SIZE = 24, 16.5
local PLAYER_TEX = "Interface\\Minimap\\MinimapArrow"
local PIN_TEX = "Interface\\Minimap\\Minimap-Waypoint-MapPin-Tracked"
local PREVIEW_TEX = "Interface\\Minimap\\Minimap-Waypoint-MapPin-Untracked"

local frame, title, view, canvas, playerPin
local tiles, pins = {}, {}
local loadedMap, builtW, builtH
local acc, previewUntil = 0, 0
local manualZoom = 2

local function now()
	return (GetTime and GetTime()) or 0
end

local function previewActive()
	return previewUntil > now()
end

function NG:StartMapPreview()
	if not NG:Get("mapPreview") then return end
	local dur = tonumber(NG:Get("mapPreviewDuration")) or 5
	if dur <= 0 then return end
	previewUntil = now() + dur
	if NG.RefreshZoneMap then NG:RefreshZoneMap() end
end

local function pointOnMap(mapID, p)
	if not (p and p.mapID and mapID) then return end
	if p.mapID == mapID then return p.x, p.y end
	if not (NG.WorldPos and C_Map.GetMapPosFromWorldPos) then return end
	local cont, wx, wy = NG.WorldPos(p.mapID, p.x, p.y)
	if not cont then return end
	local m, pos = C_Map.GetMapPosFromWorldPos(cont, CreateVector2D(wx, wy), mapID)
	if not (m and pos) then return end
	if pos.x < 0 or pos.x > 1 or pos.y < 0 or pos.y > 1 then return end
	return pos.x, pos.y
end

local function playerPos(mapID)
	if not (mapID and C_Map.GetPlayerMapPosition) then return end
	local pos = C_Map.GetPlayerMapPosition(mapID, "player")
	if not pos then return end
	return pos.x, pos.y
end

local function currentPoint()
	if NG.ActivePoints then
		local pts = NG:ActivePoints()
		return pts and pts[1]
	end
	return NG.guideWaypoint
end

local function wantWindow()
	if NG:IsSuppressed() then return false end
	if previewActive() then return true end
	if not NG:Get("zoneMap") then return false end
	if IsInInstance and IsInInstance() then return false end
	if NG:Get("zoneMapAutoHide") then
		local p = currentPoint()
		if not p then return false end
	end
	return true
end

local function hideTilesFrom(n)
	for i = n, #tiles do tiles[i]:Hide() end
end

local function tileAt(i)
	local t = tiles[i]
	if not t then
		t = canvas:CreateTexture(nil, "BACKGROUND")
		tiles[i] = t
	end
	return t
end

local function pinAt(i)
	local b = pins[i]
	if not b then
		b = CreateFrame("Frame", nil, view)
		b:SetSize(PIN_SIZE, PIN_SIZE)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		b.icon:SetTexture(PIN_TEX)
		pins[i] = b
	end
	return b
end

local function hidePinsFrom(n)
	for i = n, #pins do pins[i]:Hide() end
end

local function buildTiles(mapID)
	local layers = C_Map.GetMapArtLayers(mapID)
	local info = layers and layers[1]
	local textures = info and C_Map.GetMapArtLayerTextures(mapID, 1)
	if not (info and textures and textures[1]) then return end
	local lw, lh = info.layerWidth, info.layerHeight
	local tw, th = info.tileWidth, info.tileHeight
	local cols = math.ceil(lw / tw)
	local rows = math.ceil(lh / th)
	local n = 0
	for col = 1, cols do
		for row = 1, rows do
			n = n + 1
			local tex = textures[(row - 1) * cols + col]
			local tile = tileAt(n)
			if tex then
				tile:SetTexture(tex, nil, nil, "TRILINEAR")
			end
			tile:SetSize(tw, th)
			tile:ClearAllPoints()
			tile:SetPoint("TOPLEFT", canvas, "TOPLEFT", (col - 1) * tw, -(row - 1) * th)
			tile:Show()
		end
	end
	hideTilesFrom(n + 1)
	canvas:SetSize(lw, lh)
	loadedMap, builtW, builtH = mapID, lw, lh
	return true
end

local function placeOnView(mx, my, s)
	-- Map point (0..1) in view pixels from the view's TOPLEFT.
	local vx = view:GetWidth() / 2 + (mx - (frame._cx or 0.5)) * builtW * s
	local vy = view:GetHeight() / 2 + ((frame._cy or 0.5) - my) * builtH * s
	return vx, vy
end

local function layout()
	if not frame then return end
	if not wantWindow() then
		frame:Hide()
		if frame then frame:SetScript("OnUpdate", nil) end
		return
	end
	local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if not mapID then
		frame:Hide()
		return
	end
	local scale = tonumber(NG:Get("zoneMapScale")) or 1
	if scale < 0.7 then scale = 0.7 elseif scale > 1.5 then scale = 1.5 end
	local viewSize = VIEW * scale
	frame:SetSize(viewSize + CHROME * 2, viewSize + CHROME_TOP + CHROME)
	view:SetSize(viewSize, viewSize)

	local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
	title:SetText((info and info.name) or "Zone map")

	local px, py = playerPos(mapID)
	local target = currentPoint()
	local tx, ty = pointOnMap(mapID, target)

	local layers = C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if not layer then
		frame:Hide()
		return
	end
	local lw, lh = layer.layerWidth, layer.layerHeight
	minS = math.min(viewSize / lw, viewSize / lh)
	local maxS = minS * 10
	local s
	local cx, cy
	if NG:Get("zoneMapAutoZoom") and px and tx then
		local dx = math.abs(tx - px)
		local dy = math.abs(ty - py)
		local needW = math.max((dx + 0.14) * 2, 0.18) * lw
		local needH = math.max((dy + 0.14) * 2, 0.18) * lh
		s = math.min(viewSize / needW, viewSize / needH)
		cx, cy = (px + tx) / 2, (py + ty) / 2
	elseif px then
		s = minS * (NG:Get("zoneMapAutoZoom") and 3 or manualZoom)
		cx, cy = px, py
	else
		s = minS
		cx, cy = 0.5, 0.5
	end
	if s < minS then s = minS end
	if s > maxS then s = maxS end
	frame._cx, frame._cy = cx, cy

	if loadedMap ~= mapID then
		if not buildTiles(mapID) then
			frame:Hide()
			return
		end
	end

	-- Anchor the canvas so (cx, cy) sits in the middle of the view.
	-- Tiles stay at native size; SetScale zooms without rebuilding them each frame.
	canvas:SetScale(s)
	canvas:ClearAllPoints()
	canvas:SetPoint("TOPLEFT", view, "TOPLEFT", viewSize / 2 - cx * builtW * s, -viewSize / 2 + cy * builtH * s)

	-- Pins: current point first, then upcoming preview pins (on this map only).
	local n = 0
	local function addPin(p, preview)
		local mx, my = pointOnMap(mapID, p)
		if not mx then return end
		local vx, vy = placeOnView(mx, my, s)
		if vx < -PIN_SIZE or vy < -PIN_SIZE or vx > viewSize + PIN_SIZE or vy > viewSize + PIN_SIZE then return end
		n = n + 1
		local pin = pinAt(n)
		pin.icon:SetTexture(preview and PREVIEW_TEX or PIN_TEX)
		pin:ClearAllPoints()
		pin:SetPoint("CENTER", view, "TOPLEFT", vx, -vy)
		pin:Show()
	end
	if target then addPin(target, false) end
	if NG:Get("previewPins") and NG.UpcomingPoints and (not target or target == NG.guideWaypoint) then
		local upcoming = NG:UpcomingPoints(NG:Get("previewPinCount") or 5)
		for _, p in ipairs(upcoming) do addPin(p, true) end
	end
	hidePinsFrom(n + 1)

	if px then
		local vx, vy = placeOnView(px, py, s)
		playerPin:ClearAllPoints()
		playerPin:SetPoint("CENTER", view, "TOPLEFT", vx, -vy)
		playerPin:SetRotation(GetPlayerFacing() or 0)
		if vx > -PLAYER_SIZE and vy > -PLAYER_SIZE and vx < viewSize + PLAYER_SIZE and vy < viewSize + PLAYER_SIZE then
			playerPin:Show()
		else
			playerPin:Hide()
		end
	else
		playerPin:Hide()
	end

	frame:Show()
	if not frame:GetScript("OnUpdate") then
		acc = 0
		frame:SetScript("OnUpdate", function(_, dt)
			acc = acc + dt
			-- the player arrow turns every frame; the rest waits for the interval
			if playerPin and playerPin:IsShown() then playerPin:SetRotation(GetPlayerFacing() or 0) end
			local interval = (NG:Get("updateInterval") or 50) / 1000
			if interval < 0.05 then interval = 0.05 end
			if acc < interval then return end
			acc = 0
			layout()
		end)
	end
end

function NG:RefreshZoneMap()
	layout()
end

local function applyLock()
	if not frame then return end
	frame:SetMovable(not NG:Get("lockFrames"))
	frame:EnableMouse(true)
end

NG:AddModule("ZoneMap", function()
	frame = CreateFrame("Frame", "NolvusGuidesZoneMap", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetToplevel(true)
	if frame.SetBackdrop then
		frame:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 },
		})
	end
	title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	title:SetPoint("TOPLEFT", CHROME, -6)
	title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -22, -6)
	title:SetJustifyH("LEFT")
	title:SetText("Zone map")

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)
	close:SetScript("OnClick", function()
		previewUntil = 0
		NG:Set("zoneMap", false)
	end)

	view = CreateFrame("Frame", nil, frame)
	view:SetPoint("TOPLEFT", CHROME, -CHROME_TOP)
	view:SetClipsChildren(true)
	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	view:SetScript("OnMouseWheel", function(_, delta)
		if NG:Get("zoneMapAutoZoom") then return end
		manualZoom = manualZoom + (delta > 0 and 0.4 or -0.4)
		if manualZoom < 1 then manualZoom = 1 end
		if manualZoom > 10 then manualZoom = 10 end
		layout()
	end)

	canvas = CreateFrame("Frame", nil, view)
	canvas:SetPoint("TOPLEFT")

	playerPin = view:CreateTexture(nil, "OVERLAY")
	playerPin:SetTexture(PLAYER_TEX)
	playerPin:SetSize(PLAYER_SIZE, PLAYER_SIZE)

	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") then self:StartMoving() end
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("zoneMap", self)
	end)

	NG:RestorePosition("zoneMap", frame, "RIGHT", -48, -40)
	applyLock()
	layout()

	NG:On("PLAYER_ENTERING_WORLD", function() layout() end)
	NG:On("ZONE_CHANGED_NEW_AREA", function() loadedMap = nil; layout() end)
	NG:On("ZONE_CHANGED", function() loadedMap = nil end)
	NG:Watch({
		"zoneMap", "zoneMapAutoZoom", "zoneMapAutoHide", "zoneMapScale",
		"mapPreview", "mapPreviewDuration", "previewPins", "previewPinCount",
		"lockFrames", "standby", "hideInRaid", "suppressed", "position:zoneMap",
	}, function(key)
		if key == "position:zoneMap" then
			NG:RestorePosition("zoneMap", frame, "RIGHT", -48, -40)
		end
		if key == "lockFrames" then applyLock() end
		if key == "zoneMap" and NG:Get("zoneMap") then previewUntil = 0 end
		layout()
	end)
end)
