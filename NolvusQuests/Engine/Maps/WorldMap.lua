
















local ADDON, ns = (...), NolvusQuests
local Maps = ns.Maps
local L = ns.L

local type, pairs, floor, max = type, pairs, math.floor, math.max

local CONTINENT, ZONE = 2, 3
local TICK = 0.1





local levels = {}

function Maps.RegisterZoneLevels(tbl)
	if type(tbl) ~= "table" then return end
	for id, v in pairs(tbl) do
		if type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" then levels[id] = v end
	end
end




function Maps.GetZoneLevels(uiMapID)
	local v = uiMapID and levels[uiMapID]
	if not v then return nil end
	return v[1], v[2], type(v[5]) == "number" and v[5] or v[1]
end


function Maps.EachZoneLevels()
	local id
	return function()
		local v
		id, v = next(levels, id)
		if id ~= nil then return id, v[1], v[2] end
	end
end



function Maps.LevelColor(min, max, level)
	if not (min and max and level) then return "textDim" end
	if level < min - 2 then return "danger" end
	if level < min then return "warning" end
	if level <= max then return "quest" end
	if level <= max + 5 then return "success" end
	return "textMuted"
end


function Maps.FormatLevels(min, max)
	if min == max then return tostring(min) end
	return min .. "–" .. max
end

local function playerLevel()
	local C = ns.Compat
	local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
	return info and info.level
end

local function mapInfo(id)
	return id and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(id) or nil
end








local recs = {}

local function label(rec, i)
	local labels = rec.labels
	local f = labels[i]
	if f then return f end
	local W = ns.Widgets
	local T = ns.Theme
	f = ns.CreateFrameUnder("Frame", nil, rec.view.frame)
	f:SetSize(120, 30)
	f.Name = W.Text(f, "small", "textDim")
	f.Name:SetPoint("BOTTOM", f, "CENTER", 0, 0)
	f.Name:SetJustifyH("CENTER")
	f.Range = W.Text(f, "number", "quest")
	f.Range:SetPoint("TOP", f, "CENTER", 0, -1)
	f.Range:SetJustifyH("CENTER")
	if T and T.SetOutline then
		T.SetOutline(f.Name, true)
		T.SetOutline(f.Range, true)
	end
	labels[i] = f
	return f
end

local function hideLabels(rec, from)
	local labels = rec.labels
	for i = from, #labels do labels[i]:Hide() end
end

local function placeLabels(rec)
	local view = rec.view
	local canvas = view.canvas
	local inv = 1 / view.scale
	local w, h = view.width, view.height
	for i = 1, rec.used do
		local f = rec.labels[i]
		f:SetScale(inv)
		f:ClearAllPoints()
		f:SetPoint("CENTER", canvas, "TOPLEFT", f.nx * w / inv, -f.ny * h / inv)
	end
end

local function layoutLabels(rec)
	rec.used = 0
	local mapID = rec.view.mapID
	local info = mapInfo(mapID)
	if not (info and info.mapType == CONTINENT and ns.Get("maps.zoneLevels") and C_Map.GetMapRectOnMap) then
		hideLabels(rec, 1)
		return
	end
	local W = ns.Widgets
	if not W then return end
	local level = playerLevel()
	local used = 0
	for zone, v in pairs(levels) do
		local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(zone, mapID)
		local child = minX and mapInfo(zone)
		if child and child.parentMapID == mapID and maxX > minX then
			used = used + 1
			local f = label(rec, used)
			f.nx = minX + (maxX - minX) * (v[3] or 50) / 100
			f.ny = minY + (maxY - minY) * (v[4] or 50) / 100
			f.Name:SetText(child.name)
			f.Range:SetText(Maps.FormatLevels(v[1], v[2]))
			W.Color(f.Range, Maps.LevelColor(v[1], v[2], level))
			f:Show()
		end
	end
	rec.used = used
	hideLabels(rec, used + 1)
	placeLabels(rec)
end















local PAD, GAP = 10, 6
local BUTTON_W, BUTTON_H = 240, 96

local function listCorner(rec)
	local owner, bar, corner = rec.owner, rec.bar, rec.corner
	local n = 0
	local host = owner.ScrollContainer
	for _, f in ipairs({ owner:GetChildren() }) do
		if f ~= bar and f ~= host and f:GetWidth() <= BUTTON_W and f:GetHeight() <= BUTTON_H then
			n = n + 1
			corner[n] = f
		end
	end
	for i = #corner, n + 1, -1 do corner[i] = nil end
end

local function cornerChanged(rec)
	local corner, cornerShown = rec.corner, rec.cornerShown
	for i = 1, #corner do
		if corner[i]:IsVisible() ~= cornerShown[i] then return true end
	end
	return false
end



local function fitBar(rec)
	rec.refit = false
	local owner, bar, corner, cornerShown = rec.owner, rec.bar, rec.corner, rec.cornerShown
	local host = owner.ScrollContainer or owner
	local left, right, bottom = host:GetLeft(), host:GetRight(), host:GetBottom()
	local l, r = PAD, PAD
	for i = 1, #corner do cornerShown[i] = corner[i]:IsVisible() end
	if left and right and bottom then
		local scale = host:GetEffectiveScale()
		local mid = (left + right) / 2
		local half = max(bar.Coords:GetStringHeight() or 0, bar.Zone:GetStringHeight() or 0, 10) / 2
		local line = bottom + bar:GetHeight() / 2
		for i = 1, #corner do
			local f = corner[i]
			local fl, fb, fw, fh
			if cornerShown[i] then fl, fb, fw, fh = f:GetRect() end
			if fl then
				local k = f:GetEffectiveScale() / scale
				fl, fb, fw, fh = fl * k, fb * k, fw * k, fh * k
				if fw > 0 and fw <= BUTTON_W and fh <= BUTTON_H and fl < right and fl + fw > left
					and fb < line + half and fb + fh > line - half then
					if fl + fw / 2 > mid then
						r = max(r, right - fl + GAP)
					else
						l = max(l, fl + fw - left + GAP)
					end
				end
			end
		end
	end
	l, r = floor(l + 0.5), floor(r + 0.5)
	if l ~= rec.insetL then rec.insetL = l; bar.Zone:SetPoint("LEFT", bar, "LEFT", l, 0) end
	if r ~= rec.insetR then rec.insetR = r; bar.Coords:SetPoint("RIGHT", bar, "RIGHT", -r, 0) end
end
local function tenth(v)
	return v and floor(v * 10 + 0.5) or nil
end


local function playerOn(mapID)
	local C = ns.Compat
	if not (C and C.GetPlayerMapPosition) then return nil end
	local m, x, y = C.GetPlayerMapPosition()
	if not m then return nil end
	if m == mapID then return x, y end
	local c, wx, wy = C.MapToWorld(m, x, y)
	if not c then return nil end
	x, y = C.WorldToMap(c, wx, wy, mapID)
	if x and x >= 0 and x <= 100 and y >= 0 and y <= 100 then return x, y end
	return nil
end



local function zoneFor(mapID, info, cx, cy)
	if not info then return nil end
	if info.mapType == ZONE then return mapID end
	if info.mapType == CONTINENT and cx and C_Map.GetMapInfoAtPosition then
		local at = C_Map.GetMapInfoAtPosition(mapID, cx / 100, cy / 100)
		return at and at.mapID ~= mapID and at.mapID or nil
	end
	return nil
end

local function update(rec, force)
	local owner, bar = rec.owner, rec.bar
	local mapID = rec.view.mapID
	local coords, zones = ns.Get("maps.coords"), ns.Get("maps.zoneLevels")
	local cx, cy
	if owner.GetNormalizedCursorPosition and (not owner.IsCanvasMouseFocus or owner:IsCanvasMouseFocus()) then
		local nx, ny = owner:GetNormalizedCursorPosition()
		if nx and nx >= 0 and nx <= 1 and ny >= 0 and ny <= 1 then cx, cy = nx * 100, ny * 100 end
	end
	local px, py
	if coords then px, py = playerOn(mapID) end
	local tcx, tcy, tpx, tpy = tenth(cx), tenth(cy), tenth(px), tenth(py)
	local zone
	if zones then
		if tcx ~= rec.shownCX or tcy ~= rec.shownCY or force then
			zone = zoneFor(mapID, mapInfo(mapID), cx, cy)
		else
			zone = rec.shownZone
		end
	end
	if not force and zone == rec.shownZone and tpx == rec.shownPX and tpy == rec.shownPY
		and ((tcx == rec.shownCX and tcy == rec.shownCY) or not coords) then
		return
	end
	rec.shownZone, rec.shownPX, rec.shownPY, rec.shownCX, rec.shownCY = zone, tpx, tpy, tcx, tcy

	local lo, hi = Maps.GetZoneLevels(zone)
	if lo then
		local info = mapInfo(zone)
		bar.Zone:SetText((info and info.name or "") .. "  " .. Maps.FormatLevels(lo, hi))
		local W = ns.Widgets
		if W then W.Color(bar.Zone, Maps.LevelColor(lo, hi, playerLevel())) end
	else
		bar.Zone:SetText("")
	end
	if coords then
		local p = L["Player"] .. " " .. Maps.FormatCoords(tpx and tpx / 10, tpy and tpy / 10)
		if tcx then p = p .. "     " .. L["Cursor"] .. " " .. Maps.FormatCoords(tcx / 10, tcy / 10) end
		bar.Coords:SetText(p)
	else
		bar.Coords:SetText("")
	end
end



local function barWanted()
	return (ns.Get("maps.coords") or ns.Get("maps.zoneLevels")) and not ns.Hidden()
end

local function buildBar(rec)
	local W = ns.Widgets
	if rec.bar or not W then return end
	local owner = rec.owner
	local host = owner.ScrollContainer or owner

	local name = owner == WorldMapFrame and "NolvusQuestsMapInfo" or nil
	local bar = ns.CreateFrameUnder("Frame", name, owner)
	rec.bar, rec.acc = bar, 0
	bar:SetHeight(22)
	bar:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
	bar:SetFrameLevel((host:GetFrameLevel() or 1) + 20)


	W.Color(W.Fill(bar, "bg"), "bg", 0.82)
	local rule = W.Divider(bar)
	rule:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	rule:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
	bar.Zone = W.Text(bar, "small", "quest")
	bar.Zone:SetPoint("LEFT", bar, "LEFT", rec.insetL, 0)
	bar.Coords = W.Text(bar, "small", "textDim")
	bar.Coords:SetPoint("RIGHT", bar, "RIGHT", -rec.insetR, 0)
	bar.Coords:SetJustifyH("RIGHT")
	bar:SetScript("OnUpdate", ns.Safe(function(_, dt)
		rec.acc = rec.acc + dt
		if rec.acc < TICK then return end
		rec.acc = 0
		update(rec, false)
		if rec.refit or cornerChanged(rec) then fitBar(rec) end
	end))
end



local function refitBar(rec)
	rec.hostW, rec.hostH = (rec.owner.ScrollContainer or rec.owner):GetSize()
	listCorner(rec)
	fitBar(rec)
	rec.refit = true
end

local function refreshBar(rec)
	local bar = rec.bar
	if not bar then return end
	if barWanted() then
		bar:Show()
		update(rec, true)
		refitBar(rec)
	else
		bar:Hide()
	end
end





local function onView(view, what)
	local rec = recs[view.map]
	if not rec then return end
	if what == "show" or what == "map" then
		layoutLabels(rec)
		refreshBar(rec)
	elseif what == "size" or what == "scale" then
		placeLabels(rec)


		local bar, owner = rec.bar, rec.owner
		if bar and bar:IsShown() then
			local w, h = (owner.ScrollContainer or owner):GetSize()
			if w ~= rec.hostW or h ~= rec.hostH then refitBar(rec) end
		end
	end
end

local function install(map)
	if map and recs[map] then return true end
	local M = ns.MapCanvas
	local view = map and M and M.Watch(map, onView) or nil
	if not view then return false end
	local rec = { view = view, owner = map, labels = {}, used = 0, corner = {}, cornerShown = {}, insetL = PAD, insetR = PAD, refit = false }
	recs[map] = rec
	buildBar(rec)
	return true
end

function Maps.RefreshWorldMap()
	for _, rec in pairs(recs) do
		if rec.view.shown then
			layoutLabels(rec)
			refreshBar(rec)
		end
	end
end

ns.On("SETTING_CHANGED", function(path)
	if path == "maps.zoneLevels" or path == "maps.coords" or path == "maps" or path == "" then Maps.RefreshWorldMap() end
end)


ns.On("NOLVUSQUESTS_HIDDEN", function(hidden)
	if not hidden then return end
	for _, rec in pairs(recs) do
		if rec.bar then rec.bar:Hide() end
	end
end)

ns.RegisterEvent("PLAYER_LEVEL_UP", function() Maps.RefreshWorldMap() end)

ns.OnLogin(function()
	if ns.MapCanvas then ns.MapCanvas.OnAdd(install) end
	if install(WorldMapFrame) then return end
	local function onLoaded(_, name)
		if name == "Blizzard_WorldMap" and install(WorldMapFrame) then ns.UnregisterEvent("ADDON_LOADED", onLoaded) end
	end
	ns.RegisterEvent("ADDON_LOADED", onLoaded)
end)
