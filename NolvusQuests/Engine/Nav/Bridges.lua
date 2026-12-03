





























local ADDON, ns = (...), NolvusQuests
local Nav = ns.Nav

local Bridges = {}
Nav.bridges = Bridges

local tomtomUid, tomtomOwner
local tomtomGuides = false
local blizzardSet = false
local blizzardAt
local blizzardTracked
local wuiSet = false
local wuiLast
local questSet

local FLAG = "Nolvus"


local function waypointUI()
	local api = type(WaypointUIAPI) == "table" and WaypointUIAPI.Navigation
	if type(api) == "table" and type(api.NewUserNavigation) == "function" and type(api.ClearUserNavigation) == "function"
		and type(api.IsUserNavigationFlagged) == "function" then
		return api
	end
end

local function inLog(q)
	local C = ns.Compat
	if C and C.IsOnQuest then return C.IsOnQuest(q) end
	return C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q) and true or false
end









local function tomtom()
	local T = TomTom
	if T == Nav.tomtomShim then return nil end
	local C = ns.Compat
	if not (C and C.AddOnPresent and C.AddOnPresent("TomTom")) then return nil end
	if type(T) == "table" and type(T.AddWaypoint) == "function" and type(T.RemoveWaypoint) == "function" then return T end
end

function Nav.UsingTomTomArrow()
	return ns.Get("nav.tomtom") and ns.Get("nav.useTomTomArrow") and tomtom() ~= nil or false
end


function Nav.TomTomArrowGuides()
	return tomtomGuides
end

local function syncTomTom(T, target, wantsArrow, guide, stop, map, x, y)
	local label, r
	if guide and stop then
		label = stop
		if label == "" then label = target.label end
		r = Nav.DEFAULT_RADIUS
	elseif target and (not wantsArrow or guide) then
		label, r = target.label, (target.r or Nav.DEFAULT_RADIUS) + (tonumber(target.area) or 0)
		if not guide then map, x, y = Nav.LiveCoords(target) end
	end
	local J = Nav.journey
	local followed = T and target and J and J.IsTomTomTarget(target)
	if tomtomUid then
		tomtomOwner:RemoveWaypoint(tomtomUid)
		tomtomUid, tomtomOwner = nil, nil
	end


	if followed then return guide and not stop end



	if not (T and target and map and (not wantsArrow or guide)) then return false end
	tomtomUid = T:AddWaypoint(map, x / 100, y / 100, {
		title = label,
		from = "Nolvus",
		persistent = false,
		silent = true,

		minimap = not ns.Get("nav.minimapPins"),
		world = not ns.Get("nav.worldPins"),
		crazy = guide,
		cleardistance = 0,
		arrivaldistance = r,
	})

	if type(tomtomUid) == "table" and tomtomUid.from and tomtomUid.from ~= "Nolvus" then tomtomUid = nil end
	tomtomOwner = tomtomUid and T
	return guide and tomtomUid ~= nil
end

local function makePoint(map, x, y)
	if UiMapPoint and UiMapPoint.CreateFromCoordinates then
		return UiMapPoint.CreateFromCoordinates(map, x, y)
	end
	if CreateVector2D then return { uiMapID = map, position = CreateVector2D(x, y) } end
end


local function clearWaypointUI(W)
	wuiLast = nil
	if wuiSet then
		wuiSet = false
		if W and W.IsUserNavigationFlagged(FLAG) then W.ClearUserNavigation() end
	end
	if questSet then
		local ST = C_SuperTrack
		if ST and ST.GetSuperTrackedQuestID and ST.SetSuperTrackedQuestID and ST.GetSuperTrackedQuestID() == questSet then
			ST.SetSuperTrackedQuestID(0)
		end
		questSet = nil
	end
end




local function questTrackable(target)
	local q = tonumber(target.quest)
	if not q or target.kind == "accept" or not inLog(q) then return nil end
	if target.kind ~= "turnin" and (target.area or target.spots or target.search) then return nil end
	return q
end


local function onMap(map, c, wx, wy)
	local C = ns.Compat
	if not (map and C and C.WorldToMap) then return nil end
	local x, y = C.WorldToMap(c, wx, wy, map)
	if not (x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100) then return nil end
	return x, y
end






local function steeringPoint(target, taxi)
	local T = Nav.travel
	local leg = T and T.CurrentLeg and T.CurrentLeg()
	if not taxi and leg and (leg.taxiOffer or leg.kind == "hearth" or leg.kind == "teleport") then return end
	local p, label
	if T and T.Stop and not taxi then p, label = T.Stop() end
	if not p then
		if not taxi and leg and leg.kind ~= "walk" then return end
		return nil, Nav.LiveCoords(target)
	end
	if not (p.c and p.wx and p.wy) then return end
	local x, y = onMap(p.map, p.c, p.wx, p.wy)
	if x then return label or "", p.map, x, y end
	local zone = T.ZoneOf and T.ZoneOf(p.map, p.c, p.wx, p.wy)
	x, y = onMap(zone, p.c, p.wx, p.wy)
	if x then return label or "", zone, x, y end
	x, y = onMap(target.map, p.c, p.wx, p.wy)
	if x then return label or "", target.map, x, y end
	return nil
end



local function clearBearing(pc, px, py, map, x, y, taxi)
	local C = ns.Compat
	if not (pc and px and py and C and C.MapToWorld) then return false end
	local c, wx, wy = C.MapToWorld(map, x, y)
	return c ~= nil and c == pc and wx ~= nil and wy ~= nil and (taxi or Nav.CanDrawGroundApproach(c, px, py, wx, wy))
end



local function trackedQuest(target, pc, px, py, map, x, y, taxi)
	local q = questTrackable(target)
	if not (q and C_QuestLog and C_QuestLog.GetNextWaypoint) then return end
	local ok, m, a, b = pcall(C_QuestLog.GetNextWaypoint, q)
	if not ok or (issecretvalue and (issecretvalue(m) or issecretvalue(a) or issecretvalue(b)))
		or m ~= map or type(a) ~= "number" or type(b) ~= "number" then return end
	a, b = a * 100, b * 100
	if math.abs(a - x) <= 0.05 and math.abs(b - y) <= 0.05
		and ((a == x and b == y) or clearBearing(pc, px, py, m, a, b, taxi)) then return q end
end





local function syncWaypointUI(W, label, map, x, y, q)
	local ST = C_SuperTrack
	if q and ST and ST.SetSuperTrackedQuestID then
		if wuiSet then
			wuiSet, wuiLast = false, nil
			if W.IsUserNavigationFlagged(FLAG) then W.ClearUserNavigation() end
		end

		if not (questSet == q and ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID() == q) then
			ST.SetSuperTrackedQuestID(q)
		end
		questSet = q
		return "quest"
	end
	if not map or (C_Map and C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(map)) then return false end
	if questSet then clearWaypointUI(nil) end



	local L = wuiLast
	if wuiSet and L and L.label == label and L.map == map and L.x == x and L.y == y
		and W.IsUserNavigationFlagged(FLAG) then
		return "pin"
	end
	W.NewUserNavigation({ name = label, mapID = map, x = x, y = y, flags = FLAG, suppressAudio = true })
	wuiSet, wuiLast = true, { label = label, map = map, x = x, y = y }
	return "pin"
end



local function ourPin()
	local get = C_Map and C_Map.GetUserWaypoint
	if not get then return true end
	local p, at = get(), blizzardAt
	if not (p and at and p.uiMapID == at[1] and p.position) then return false end
	local x, y = p.position.x, p.position.y
	if p.position.GetXY then x, y = p.position:GetXY() end
	return x ~= nil and y ~= nil and math.abs(x - at[2]) < 1e-4 and math.abs(y - at[3]) < 1e-4
end

local function trackOurPin(track)
	local ST = C_SuperTrack
	if ST and ST.SetSuperTrackedUserWaypoint then
		if track or not ST.IsSuperTrackingUserWaypoint or ST.IsSuperTrackingUserWaypoint() then
			ST.SetSuperTrackedUserWaypoint(track)
		end
		blizzardTracked = track
	end
end

local function syncBlizzard(target, W, on, stop, map, x, y, q, refresh)

	local shown = on and W and map and syncWaypointUI(W, stop or target.label, map, x, y, q)
	if shown then



		if blizzardSet and shown == "quest" and ourPin() and C_Map and C_Map.ClearUserWaypoint then C_Map.ClearUserWaypoint() end
		blizzardSet = false
		return
	end
	if wuiSet or questSet then clearWaypointUI(W) end

	if on and not W and C_Map and C_Map.SetUserWaypoint then
		local track = map ~= nil and not stop
		local map, x, y = Nav.LiveCoords(target)
		if map and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(map)) then
			local at = blizzardSet and blizzardAt
			if at and at[1] == map and at[2] == x / 100 and at[3] == y / 100 then

				if ourPin() then
					if track ~= blizzardTracked then trackOurPin(track) end
					return
				elseif refresh then return end
			end
			local point = makePoint(map, x / 100, y / 100)
			if point then
				C_Map.SetUserWaypoint(point)
				blizzardSet, blizzardAt = true, { map, x / 100, y / 100 }
				trackOurPin(track)
				return
			end
		end
	end
	if blizzardSet then
		blizzardSet = false





		if not Nav.HandedOff() and ourPin() and C_Map and C_Map.ClearUserWaypoint then C_Map.ClearUserWaypoint() end
	end
end

local lastTarget, lastW, lastStop, lastMap, lastX, lastY, lastQuest, lastGuide
local function sync(target, refresh)
	local enabled = target and not Nav.HandedOff() and not ns.ArrowHidden()
	local T = enabled and ns.Get("nav.tomtom") and tomtom()
	local wantsArrow = T and ns.Get("nav.useTomTomArrow")
	local pin = enabled and ns.Get("nav.blizzardWaypoint") and not (Nav.FollowerPins and Nav.FollowerPins())
	local W = waypointUI()
	local stop, map, x, y, q
	local guide = false
	if wantsArrow or (pin and (W or (C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint))) then
		local C = ns.Compat
		local taxi = C and C.IsOnTaxi and C.IsOnTaxi()
		local pc, px, py
		if C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
		stop, map, x, y = steeringPoint(target, taxi)
		if map and clearBearing(pc, px, py, map, x, y, taxi) then
			guide = wantsArrow and pc == Nav.GetTargetWorld() or false
			if pin and W and not stop then q = trackedQuest(target, pc, px, py, map, x, y, taxi) end
		else
			stop, map, x, y = nil, nil, nil, nil
		end
	end



	if refresh and target == lastTarget and W == lastW and stop == lastStop and map == lastMap
		and x == lastX and y == lastY and q == lastQuest and guide == lastGuide then return end
	local changed = target ~= lastTarget or guide ~= lastGuide or (guide and (stop ~= lastStop or map ~= lastMap or x ~= lastX or y ~= lastY))
	lastTarget, lastW, lastStop, lastMap, lastX, lastY, lastQuest, lastGuide = target, W, stop, map, x, y, q, guide
	local before = tomtomGuides
	if not refresh or (changed and (wantsArrow or tomtomGuides)) then
		tomtomGuides = syncTomTom(T, target, wantsArrow, guide, stop, map, x, y) or false
	end
	syncBlizzard(target, W, pin, stop, map, x, y, q, refresh)
	if before ~= tomtomGuides then Nav.arrow:Refresh() end
end

function Bridges:OnTarget(target)
	sync(target, false)
end

function Bridges:Refresh()
	sync(Nav.GetTarget(), true)
end



local tracked = { tomtom = true, useTomTomArrow = true, worldPins = true, minimapPins = true, blizzardWaypoint = true, arrowToFollower = true }
local seen = {}

function Bridges:OnSettings()
	local changed = false
	for key in pairs(tracked) do
		local v = ns.Get("nav." .. key) and true or false
		if seen[key] ~= v then
			seen[key] = v
			changed = true
		end
	end
	if changed then self:OnTarget(Nav.GetTarget()) end
end

Nav.RegisterModule(Bridges)
ns.On("NOLVUSQUESTS_HIDDEN", function() Bridges:OnTarget(Nav.GetTarget()) end)




local function onRoute() Bridges:Refresh() end
ns.On("ROUTE_CHANGED", onRoute)
ns.On("ROUTE_ADVANCED", onRoute)



ns.On("NAV_ROUTE_GEOMETRY", function()
	if (tomtomGuides or wuiSet or questSet or (blizzardSet and blizzardTracked))
		and not Nav.CanDrawGroundApproach() then Bridges:Refresh() end
end)
