-- Nolvus Guides: map extras that sit on the world map. Coordinates (player and
-- cursor) at the bottom of the map, using the game's own fonts. Map preview lives
-- with the zone map: it briefly shows that window when a guide waypoint changes.
local _, NG = ...

local FORMAT = "%.2f, %.2f"
local acc = 0
local box

local function cursorOnMap()
	local child = WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
	if not (child and child.GetLeft and child:GetLeft()) then return end
	local x, y = GetCursorPosition()
	local scale = child:GetEffectiveScale()
	if not scale or scale == 0 then return end
	local left, top = child:GetLeft(), child:GetTop()
	local width, height = child:GetWidth(), child:GetHeight()
	if not (left and top and width and height and width > 0 and height > 0) then return end
	local cx = (x / scale - left) / width
	local cy = (top - y / scale) / height
	if cx < 0 or cx > 1 or cy < 0 or cy > 1 then return end
	return cx, cy
end

local function playerOnShown()
	local mapID = WorldMapFrame:GetMapID()
	if not mapID then return end
	local pos = C_Map.GetPlayerMapPosition(mapID, "player")
	if not pos then return end
	return pos.x, pos.y
end

local function place()
	if not box then return end
	box.player:ClearAllPoints()
	box.cursor:ClearAllPoints()
	if WorldMapFrame.IsMaximized and WorldMapFrame:IsMaximized() then
		box.player:SetPoint("TOPLEFT", WorldMapFrame, "BOTTOM", -140, 22)
		box.cursor:SetPoint("TOPLEFT", WorldMapFrame, "BOTTOM", 20, 22)
	else
		box.player:SetPoint("TOPLEFT", WorldMapFrame, "BOTTOMLEFT", 8, -6)
		box.cursor:SetPoint("TOPLEFT", WorldMapFrame, "BOTTOMLEFT", 150, -6)
	end
end

local function update()
	if not box then return end
	if not (NG:Get("mapCoords") and WorldMapFrame and WorldMapFrame:IsShown()) then
		box:Hide()
		box:SetScript("OnUpdate", nil)
		return
	end
	place()
	local px, py = playerOnShown()
	if px then
		box.player:SetFormattedText("|cffffd200Player:|r " .. FORMAT, px * 100, py * 100)
	else
		box.player:SetText("|cffffd200Player:|r ---")
	end
	local cx, cy = cursorOnMap()
	if cx then
		box.cursor:SetFormattedText("|cffffd200Cursor:|r " .. FORMAT, cx * 100, cy * 100)
	else
		box.cursor:SetText("|cffffd200Cursor:|r ---")
	end
	box:Show()
	if not box:GetScript("OnUpdate") then
		acc = 0
		box:SetScript("OnUpdate", function(_, dt)
			acc = acc + dt
			if acc < 0.08 then return end
			acc = 0
			update()
		end)
	end
end

local ready
local function setup()
	if ready or not WorldMapFrame then return end
	ready = true
	box = CreateFrame("Frame", "NolvusGuidesMapCoords", WorldMapFrame)
	box:SetFrameStrata("DIALOG")
	box:SetSize(300, 20)
	box.player = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	box.cursor = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	box.player:SetJustifyH("LEFT")
	box.cursor:SetJustifyH("LEFT")
	WorldMapFrame:HookScript("OnShow", update)
	WorldMapFrame:HookScript("OnHide", update)
	if WorldMapFrame.OnFrameSizeChanged then
		hooksecurefunc(WorldMapFrame, "OnFrameSizeChanged", place)
	end
	update()
end

NG:AddModule("MapExtras", function()
	setup()
	NG:On("ADDON_LOADED", function() setup() end)
	NG:Watch({ "mapCoords" }, function() update() end)
end)
