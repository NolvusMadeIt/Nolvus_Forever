























































local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav
local L = ns.L

local type, pairs, ipairs, tonumber, next = type, pairs, ipairs, tonumber, next
local sqrt, floor, abs, huge = math.sqrt, math.floor, math.abs, math.huge
local format, lower = string.format, string.lower

local Journey = {}
Nav.journey = Journey

ns.RegisterDefaults("nav", {
	mapPlan = true,
	answerTomTom = false,
	followTomTom = false,
})

local RUN_SPEED = 7
local CONTINENT = 2
local AGAIN = 0.015
local AGAIN_MINIMAP = 0.08





local function number(v)
	return type(v) == "number" and v == v and v > -huge and v < huge
end

local function world(map, x, y, f)
	local C = ns.Compat
	if not (C and C.MapToWorld) then return nil end
	return C.MapToWorld(map, x, y, f)
end

local function zoneName(map)
	local C = ns.Compat
	return C and C.GetMapName and C.GetMapName(map) or nil
end


local function spotLabel(map, x, y)
	local name = zoneName(map)
	if not name then return nil end
	return format(L["%s %d, %d"], name, floor(x + 0.5), floor(y + 0.5))
end




function Journey.ZonePoint(map, x, y)
	local c, wx, wy = world(map, x, y)
	if not c then return nil end
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	if not (info and info.mapType and info.mapType <= CONTINENT) then return map, x, y end
	local child = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(map, x / 100, y / 100)
	if not (child and child.mapID and child.mapID ~= map and (child.mapType or CONTINENT + 1) > CONTINENT) then return nil end
	local zx, zy = ns.Compat.WorldToMap(c, wx, wy, child.mapID)
	if not (zx and zx >= 0 and zx <= 100 and zy >= 0 and zy <= 100) then return nil end
	return child.mapID, zx, zy
end







function Journey.Estimate(from, to, budgeted)
	if Nav.EstimateTravel then
		local s, why = Nav.EstimateTravel(from, to, budgeted)
		if s then return s end
		if why == "busy" then return nil, "busy" end
	end
	local C = ns.Compat
	local fc, fx, fy
	if from then
		fc, fx, fy = world(from.map, from.x, from.y, from.f)
	elseif C and C.GetPlayerWorldPosition then
		fc, fx, fy = C.GetPlayerWorldPosition()
	end
	local tc, tx, ty = world(to.map, to.x, to.y, to.f)
	if not (fc and tc and fc == tc) then return nil end
	return sqrt((tx - fx) ^ 2 + (ty - fy) ^ 2) / RUN_SPEED
end





function Journey.PlanTo(map, x, y, label, f)
	local zm, zx, zy = map, x, y
	if not f then zm, zx, zy = Journey.ZonePoint(map, x, y) end
	if not zm then
		ns.Print(L["No route can be planned to that spot."])
		return false
	end
	local t = Nav.SetTarget(zm, zx, zy, label or spotLabel(zm, zx, zy), f)
	if t then t.mine = true end
	return t
end



local function releaseNear(c, wx, wy, yards)
	if not (Nav.IsOverride() and c) then return false end
	local tc, tx, ty = Nav.GetTargetWorld()
	if tc ~= c or (tx - wx) ^ 2 + (ty - wy) ^ 2 > yards * yards then return false end
	Nav.ReleaseTarget()
	return true
end


function Journey.OnMapClick(map, x, y, label)
	local c, wx, wy = world(map, x, y)
	local c1, top, left = world(map, 0, 0)
	local c2, bottom, right = world(map, 100, 100)
	if c and c1 and c1 == c2 then
		local span = abs(right - left)
		if abs(bottom - top) > span then span = abs(bottom - top) end
		if releaseNear(c, wx, wy, span * AGAIN) then return true end
	end
	return Journey.PlanTo(map, x, y, label)
end


function Journey.OnMinimapClick(dNorth, dWest, radius)
	local C = ns.Compat
	local pc, px, py = C.GetPlayerWorldPosition()
	local map = C.GetPlayerMapPosition()
	if not (pc and map and dNorth) then
		ns.Print(L["No route can be planned to that spot."])
		return false
	end
	local wx, wy = px + dNorth, py + dWest
	if releaseNear(pc, wx, wy, (radius or 0) * AGAIN_MINIMAP) then return true end
	local x, y = C.WorldToMap(pc, wx, wy, map)
	if not x then
		ns.Print(L["No route can be planned to that spot."])
		return false
	end
	return Journey.PlanTo(map, x, y)
end






local function planning()
	return ns.Get("nav.mapPlan") and not Nav.HandedOff() and true or false
end










local CLICK_WATCH, CLICK_EVERY = 20, 0.5
local function leftToShortestPath(fn)
	local H = Nav.handoff
	if not (H and H.Available and H.Available()) then return false end
	ns.After(0, function()
		if not H.ClickTaken() then return fn() end
		local waited = 0
		local function watch()
			if H.ClickUnguided() then return fn() end
			waited = waited + CLICK_EVERY
			if waited < CLICK_WATCH then ns.After(CLICK_EVERY, watch) end
		end
		ns.After(CLICK_EVERY, watch)
	end)
	return true
end


local function chatOpen()
	local active = (ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or ChatEdit_GetActiveWindow
	return active ~= nil and active() ~= nil
end

local function foci()
	if GetMouseFoci then return GetMouseFoci() end
	return { GetMouseFocus and GetMouseFocus() }
end




local function hoveredPin(map)
	local P = ns.Pins
	for _, f in ipairs(foci()) do
		local own = type(f) == "table" and P and P.WorldPinOf and P.WorldPinOf(f)
		if own then
			if own.pin.onClick then return "own" end
			return type(own.pin.tooltip) == "string" and own.pin.tooltip or nil, own.x / 100, own.y / 100
		end
		if type(f) == "table" and f.pinTemplate and f.GetMap and f:GetMap() == map then
			local info = f.poiInfo or f.taxiNodeData
			local name = info and type(info.name) == "string" and info.name or (type(f.name) == "string" and f.name) or nil
			local x, y
			if f.GetPosition then x, y = f:GetPosition() end
			return name, x, y
		end
	end
end



local function onCanvasClick(canvas, button)
	if button ~= "LeftButton" or not planning() or not IsShiftKeyDown() or IsAltKeyDown()
		or IsControlKeyDown() or chatOpen() then
		return false
	end
	local mapID = canvas:GetMapID()
	local x, y = canvas:GetNormalizedCursorPosition()
	if not (mapID and x and y) then return false end

	if leftToShortestPath(function() Journey.OnMapClick(mapID, x * 100, y * 100) end) then return false end
	Journey.OnMapClick(mapID, x * 100, y * 100)
	return true
end



local function onOwnPinClick(_, layer, button)
	if button ~= "LeftButton" or not (layer and layer.name == "nav.target") or not planning()
		or not IsShiftKeyDown() or IsAltKeyDown() or chatOpen() or not Nav.IsOverride() then
		return false
	end
	Nav.ReleaseTarget()
	return true
end



local added = {}
local function onGlobalMouseDown(_, button)
	if button ~= "LeftButton" or not planning() or not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() then return end
	local map
	for i = 0, #added do
		local m = i == 0 and WorldMapFrame or added[i]
		if m and m:IsShown() and m.ScrollContainer and m.ScrollContainer:IsMouseOver() then map = m; break end
	end
	if not map then return end
	local mapID = map:GetMapID()
	local name, x, y = hoveredPin(map)
	if name == "own" then return end
	if not x then x, y = map:GetNormalizedCursorPosition() end
	if not (mapID and x and y) then return end
	if leftToShortestPath(function() Journey.OnMapClick(mapID, x * 100, y * 100, name) end) then return end
	Journey.OnMapClick(mapID, x * 100, y * 100, name)
end


local function onMinimapUp(_, button)
	if button ~= "LeftButton" or not planning() or not IsShiftKeyDown() then return end
	local P = ns.Pins
	if not (P and P.MinimapCursor) then return end
	local dNorth, dWest = P.MinimapCursor()
	local radius = P.MinimapView()
	if leftToShortestPath(function() Journey.OnMinimapClick(dNorth, dWest, radius) end) then return end
	Journey.OnMinimapClick(dNorth, dWest, radius)
end

local worldHooked, minimapHooked = false, false




local function hookWorldMap()
	local map = WorldMapFrame
	if worldHooked or ns.GamepadUI() or not (map and map.AddCanvasClickHandler and map.GetNormalizedCursorPosition) then return worldHooked end
	map:AddCanvasClickHandler(onCanvasClick)
	worldHooked = true
	return true
end

local function hookMinimap()
	if minimapHooked or not (Minimap and Minimap.HookScript) then return end
	Minimap:HookScript("OnMouseUp", onMinimapUp)
	minimapHooked = true
end

ns.OnLogin(function()
	hookMinimap()
	ns.RegisterEvent("GLOBAL_MOUSE_DOWN", onGlobalMouseDown)
	if ns.Pins and ns.Pins.OnWorldClick then ns.Pins.OnWorldClick(onOwnPinClick) end
	ns.MapCanvas.OnAdd(function(map)
		added[#added + 1] = map


		if not ns.GamepadUI() and map.AddCanvasClickHandler and map.GetNormalizedCursorPosition then
			map:AddCanvasClickHandler(onCanvasClick)
		end
	end)
	if hookWorldMap() then return end
	local function onLoaded(_, name)
		if name == "Blizzard_WorldMap" and hookWorldMap() then ns.UnregisterEvent("ADDON_LOADED", onLoaded) end
	end
	ns.RegisterEvent("ADDON_LOADED", onLoaded)
end)





local API = { version = 1 }
Nav.API = API


local owned

local function fraction(v) return number(v) and v >= 0 and v <= 1 end
local function mapID(v) return number(v) and v > 0 and v % 1 == 0 end
local function ownerName(v) return type(v) == "string" and v:find("%S") ~= nil end

local function apiPoint(map, x, y)
	if not (mapID(map) and fraction(x) and fraction(y)) then return nil end
	local p = { map = map, x = x * 100, y = y * 100 }
	if not world(p.map, p.x, p.y) then return nil end
	return p
end

function API.Estimate(fromMap, fromX, fromY, toMap, toX, toY)
	local to = apiPoint(toMap, toX, toY)
	if not to then return nil, "invalid" end
	local from
	if fromMap ~= nil then
		from = apiPoint(fromMap, fromX, fromY)
		if not from then return nil, "invalid" end
	end
	local seconds, why = Journey.Estimate(from, to, true)
	if not seconds then return nil, why == "busy" and "busy" or "unknown" end
	return seconds
end

function API.Navigate(owner, map, x, y, title)
	if not ownerName(owner) or (title ~= nil and type(title) ~= "string") then return false end
	local p = apiPoint(map, x, y)
	local t = p and Nav.SetTarget(p.map, p.x, p.y, title)
	if not t then return false end
	owned = { owner = owner, target = t }
	return true
end

function API.Cancel(owner)
	if not (owned and owned.owner == owner and Nav.GetTarget() == owned.target) then return false end
	owned = nil
	Nav.ReleaseTarget()
	return true
end

function API.Active()
	local t = Nav.GetTarget()
	if not t then return false end
	return true, owned and owned.target == t and owned.owner or nil
end



API.minor = 1



local function onMap(map, c, wx, wy)
	local C = ns.Compat
	if not (mapID(map) and C and C.WorldToMap) then return nil end
	local x, y = C.WorldToMap(c, wx, wy, map)
	if not (x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100) then return nil end
	return x / 100, y / 100
end






local function stopAhead(t)
	local legs, ci = Nav.GetRoute()
	if not (legs and ci) then return nil end
	while ci < #legs and legs[ci].via do ci = ci + 1 end
	local leg = ci < #legs and legs[ci]
	local to = leg and leg.to
	if not (to and to.c and to.wx and to.wy) then return nil end
	local T = Nav.travel
	local zone = T and T.ZoneOf and T.ZoneOf(to.map, to.c, to.wx, to.wy)
	for _, map in ipairs({ to.map or false, zone or false, t.map }) do
		local x, y = onMap(map, to.c, to.wx, to.wy)
		if x then return { map = map, x = x, y = y, kind = leg.kind, title = leg.label } end
	end
	return nil
end


function API.Target()
	local t = Nav.GetTarget()
	local map, x, y = Nav.LiveCoords(t)
	if not (map and number(x) and number(y)) then return nil end
	local quest = tonumber(t.quest)
	return {
		map = map, x = x / 100, y = y / 100, title = t.label, kind = t.kind,
		quest = quest and quest > 0 and quest or nil,
		area = number(t.area) and t.area or nil,
		search = t.search and true or nil,
		handedOff = Nav.HandedOff and Nav.HandedOff() or nil,
		next = stopAhead(t),
	}
end




local followers = {}
local told = false

local function tell()
	told = false
	for _, f in pairs(followers) do ns.SafeCall(f.fn) end
end


local function queue()
	if told or not next(followers) then return end
	told = true
	if C_Timer and C_Timer.After then C_Timer.After(0, tell) else tell() end
end

local function any(field)
	for _, f in pairs(followers) do
		if f[field] then return true end
	end
	return false
end

function Nav.FollowerPins() return any("pin") end
function Nav.FollowerShows() return any("shows") end










local SAMPLE_EVERY = 0.25
local sampler

local function linesDraw()
	local R = ns.RouteLines
	return R ~= nil and R.Shown ~= nil and R.Shown() and not Nav.HandedOff()
end

local function sampleNow()
	local A = Nav.arrow
	if not Nav.GetTarget() or (A and A.frame and A.frame:IsShown()) then return end
	if not next(followers) and not linesDraw() then return end
	Nav.Sample()
end

local function updateSampler()
	local want = next(followers) ~= nil or (Nav.GetTarget() ~= nil and linesDraw())
	if want and not sampler then
		sampler = ns.NewTicker(SAMPLE_EVERY, sampleNow)
	elseif not want and sampler then
		sampler:Cancel()
		sampler = nil
	end
end

function API.Follow(owner, fn, opts)
	if not ownerName(owner) or type(fn) ~= "function" or (opts ~= nil and type(opts) ~= "table") then return false end
	followers[owner] = { fn = fn, pin = opts and opts.pin and true or false, shows = opts and opts.shows and true or false }
	updateSampler()

	if Nav.GetTarget() then Nav.Reapply() end
	return true
end

function API.Unfollow(owner)
	if not followers[owner] then return false end
	followers[owner] = nil
	updateSampler()
	if Nav.GetTarget() then Nav.Reapply() end
	return true
end



function API.Dismiss(owner)
	if not (followers[owner] and Nav.GetTarget()) then return false end
	Nav.ClearTarget()
	return true
end

Nav.RegisterModule({ OnTarget = function()
	updateSampler()
	queue()
end })

ns.On("SETTING_CHANGED", updateSampler)
ns.On("NOLVUSQUESTS_HIDDEN", updateSampler)
ns.On("ROUTE_CHANGED", queue)
ns.On("ROUTE_ADVANCED", queue)





local OWNER = "TomTom"
local shim = {}
shim.waypoints = {}
Nav.tomtomShim = shim
local current
local shimActive = false

local function forget()
	current = nil
	wipe(shim.waypoints)
end

local function knownMap(id)
	return mapID(id) and world(id, 50, 50) ~= nil
end



local function start(map, x, y, title, opts)
	if not shimActive or type(opts) == "table" and (opts.from == "Nolvus" or opts.corpse) then return nil end
	if type(title) ~= "string" then title = nil end
	if not API.Navigate(OWNER, map, x, y, title) then return nil end
	local uid = { map, x, y, title = title }
	if type(opts) == "table" then
		for k, v in pairs(opts) do
			if uid[k] == nil then uid[k] = v end
		end
	end
	forget()
	current = uid
	shim.waypoints[map] = { [format("%d:%.6f:%.6f:%s", map, x, y, title or "")] = uid }
	return uid
end

function shim:AddWaypoint(map, x, y, opts)
	if opts ~= nil and type(opts) ~= "table" then return nil end
	return start(map, x, y, opts and opts.title, opts)
end


function shim:AddMFWaypoint(map, _, x, y, opts)
	return self:AddWaypoint(map, x, y, opts)
end


function shim:AddZWaypoint(continent, zone, x, y, desc)
	if not (number(x) and number(y)) then return nil end
	local map = knownMap(zone) and zone or knownMap(continent) and continent or nil
	if not map then return nil end
	return start(map, x / 100, y / 100, desc)
end

function shim:RemoveWaypoint(uid)
	if uid == nil or uid ~= current then return false end
	API.Cancel(OWNER)
	forget()
	return true
end
shim.ClearWaypoint = shim.RemoveWaypoint

function shim:IsValidWaypoint(uid)
	return uid ~= nil and uid == current
end

function shim:WaypointExists(map, x, y, desc)
	local w = current
	return w ~= nil and w[1] == map and w[2] == x and w[3] == y and (desc == nil or w.title == desc)
end

function shim:SetCrazyArrow(uid)
	if uid ~= current and type(uid) == "table" then start(uid[1], uid[2], uid[3], uid.title) end
end

function shim:GetDistanceToWaypoint(uid)
	if uid ~= nil and uid == current then return Nav.GetDistance() end
	return nil
end


function shim:AddWaypointToCurrentZone(x, y, desc)
	local map = ns.Compat.GetPlayerMapPosition()
	if not (map and number(x) and number(y)) then return nil end
	return start(map, x / 100, y / 100, desc)
end

function shim:ClearAllWaypoints()
	if current then self:RemoveWaypoint(current) end
end

function shim:GetKey(uid)
	if type(uid) ~= "table" then return nil end
	return format("%s:%s:%s:%s", tostring(uid[1]), tostring(uid[2]), tostring(uid[3]), tostring(uid.title))
end


function shim:SetClosestWaypoint() end






local function ignored() return nil end
setmetatable(shim, {
	__index = function(_, key)
		if type(key) == "string" and key:find("^%u") then return ignored end
	end,
})



local function tomtomInstalled()
	if TomTom ~= nil and TomTom ~= shim then return true end
	local A = C_AddOns
	if not A then return false end
	if A.IsAddOnLoaded and A.IsAddOnLoaded("TomTom") then return true end
	if A.GetAddOnInfo then
		local name, _, _, loadable, reason = A.GetAddOnInfo("TomTom")
		if name and (loadable or reason == "DEMAND_LOADED") then return true end
	end
	return false
end





function Journey.RefreshTomTom()
	if ns.IsLoggedIn() and ns.Get("nav.answerTomTom") and not Nav.HandedOff() and not tomtomInstalled() then
		if not shimActive then
			shimActive = true
			TomTom = shim
		end
	elseif shimActive then
		shimActive = false
		if current then API.Cancel(OWNER) end
		forget()
		if TomTom == shim then TomTom = nil end
	end
end

function Journey.AnsweringTomTom()
	return shimActive
end














local hooked
local following
local restored
local live = false
local fromTomTom = false

local function follow(uid)
	if type(uid) ~= "table" or uid.corpse or uid.from == "Nolvus" then return end
	if not live then
		restored = uid
		return
	end
	if not ns.Get("nav.followTomTom") then return end
	local _, owner = API.Active()
	if uid == following and owner == OWNER then return end
	fromTomTom = true
	local ok = API.Navigate(OWNER, uid[1], uid[2], uid[3], type(uid.title) == "string" and uid.title or nil)
	fromTomTom = false
	if ok then following = uid end
end

local function unfollow(uid)
	if uid == restored then restored = nil end
	if uid ~= nil and uid == following then
		following = nil
		API.Cancel(OWNER)
	end
end



function Journey.IsTomTomTarget(target)
	if fromTomTom then return true end
	return following ~= nil and owned ~= nil and owned.owner == OWNER and owned.target == target
end

function Journey.RefreshTomTomFollow()
	local T = TomTom
	if not hooked and type(T) == "table" and T ~= shim and type(T.SetCrazyArrow) == "function"
		and type(T.RemoveWaypoint) == "function" then
		hooked = T
		hooksecurefunc(T, "SetCrazyArrow", function(_, uid) follow(uid) end)
		hooksecurefunc(T, "RemoveWaypoint", function(_, uid) unfollow(uid) end)
		if type(T.ClearWaypoint) == "function" then
			hooksecurefunc(T, "ClearWaypoint", function(_, uid) unfollow(uid) end)
		end
	end
	if not ns.Get("nav.followTomTom") then unfollow(following) end
end


local function worldUp()
	ns.UnregisterEvent("PLAYER_ENTERING_WORLD", worldUp)
	ns.After(0, function()
		live = true
		local uid = restored
		restored = nil
		local T = hooked
		if uid and T and not Nav.IsOverride() then
			local valid = T.IsValidWaypoint
			if type(valid) ~= "function" or valid(T, uid) then follow(uid) end
		end
	end)
end
ns.RegisterEvent("PLAYER_ENTERING_WORLD", worldUp)






local function fold(name)
	return (lower(name):gsub("[%s%p]", ""))
end


local zones

local function zoneList()
	if zones then return zones end
	local found = {}
	if C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo and C_Map.GetMapChildrenInfo then
		local root = C_Map.GetBestMapForUnit("player")
		local info = root and C_Map.GetMapInfo(root)
		while info and info.parentMapID and info.parentMapID ~= 0 do
			local parent = C_Map.GetMapInfo(info.parentMapID)
			if not parent then break end
			root, info = info.parentMapID, parent
		end
		for _, child in ipairs(root and C_Map.GetMapChildrenInfo(root, nil, true) or {}) do
			local key = fold(child.name or "")
			local held = found[key]

			if key ~= "" and (not held or held.mapType ~= 3 and child.mapType == 3) then found[key] = child end
		end
	end
	if next(found) then zones = found end
	return found
end



local function zoneMap(name)
	local key, list = fold(name), zoneList()
	if list[key] then return list[key].mapID end
	local matches = {}
	for _, inside in ipairs({ false, true }) do
		for folded, info in pairs(list) do
			local at = key ~= "" and folded:find(key, 1, true)
			if at and (inside or at == 1) then matches[#matches + 1] = info.name end
		end
		if matches[1] then break end
	end
	if #matches == 1 then return list[fold(matches[1])].mapID end
	if #matches > 1 then
		table.sort(matches)
		return nil, format(L["%s could be %s."], name, table.concat(matches, ", "))
	end
	return nil, format(L["No zone called %s."], name)
end

local function percent(token)
	local v = token and (token:match("^%d+%.?%d*$") or token:match("^%.%d+$")) and tonumber(token)
	if v and v >= 0 and v <= 100 then return v end
end

local WAY_USAGE = L["/way [zone] x y [title], with x and y from 0 to 100; /way reset clears it."]


function Journey.ParseWay(message)

	message = (message or ""):gsub("(%d)[%.,]%s+(%d)", "%1 %2")
	local tokens = {}
	for token in message:gmatch("%S+") do tokens[#tokens + 1] = (token:gsub("(%d),(%d)", "%1.%2")) end
	local map, at
	local id = tokens[1] and tokens[1]:match("^#(%d+)$")
	if id then
		map, at = tonumber(id), 2
		if not world(map, 50, 50) then return nil, format(L["No map %s."], tokens[1]) end
	else
		for i = 1, #tokens - 1 do
			if percent(tokens[i]) and percent(tokens[i + 1]) then
				at = i
				break
			end
		end
		if not at then return nil, WAY_USAGE end
		if at > 1 then
			local err
			map, err = zoneMap(table.concat(tokens, " ", 1, at - 1))
			if not map then return nil, err end
		else
			map = ns.Compat.GetPlayerMapPosition()
			if not map then return nil, L["No position here: the game gives none in instances and on some maps."] end
		end
	end
	local x, y = percent(tokens[at]), percent(tokens[at + 1])
	if not (x and y) then return nil, WAY_USAGE end
	local title = table.concat(tokens, " ", at + 2)
	return map, x, y, title ~= "" and title or nil
end

function Journey.Way(message)
	if not ns.Get("nav.answerTomTom") then
		ns.Print(L["/way is off: turn on Let other addons set waypoints in Nolvus's settings."])
		return
	end
	local word = lower((message or ""):match("^%s*(%S*)") or "")
	if word == "reset" or word == "clear" then
		Nav.ClearTarget()
		return
	end
	local map, x, y, title = Journey.ParseWay(message)
	if not map then
		ns.Print(x)
		return
	end
	if Journey.PlanTo(map, x, y, title) then Nav.SayGuideHidden() end
end


local function wayTaken()
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("TomTom") then return true end
	for key, value in pairs(_G) do
		if type(value) == "string" and type(key) == "string" and key:find("^SLASH_") and lower(value) == "/way"
			and key ~= "SLASH_NOLVUSQUESTSWAY1" then
			return true
		end
	end
	return false
end



local function claimWay()
	if SLASH_NOLVUSQUESTSWAY1 or ns.GamepadUI() or not ns.Get("nav.answerTomTom") or Nav.HandedOff() or wayTaken() then return end
	SLASH_NOLVUSQUESTSWAY1 = "/way"
	SlashCmdList.NOLVUSQUESTSWAY = Journey.Way
end





ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "nav" or path == "nav.answerTomTom" or path == "nav.spfHandoff" then
		Journey.RefreshTomTom()
		if ns.IsLoggedIn() then claimWay() end
	end
	if path == "" or path == "nav" or path == "nav.followTomTom" then Journey.RefreshTomTomFollow() end
end)

ns.RegisterEvent("ADDON_LOADED", function(_, name)
	if name == "TomTom" then
		Journey.RefreshTomTom()
		Journey.RefreshTomTomFollow()
	end
end)

ns.OnInit(Journey.RefreshTomTomFollow)
ns.OnLogin(function()
	Journey.RefreshTomTom()
	claimWay()
end)
