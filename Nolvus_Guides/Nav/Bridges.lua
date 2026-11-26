local ADDON, ns = ...
local Nav = ns.Nav

local format = string.format

local Bridges = {}
Nav.bridges = Bridges

local tomtomUid
local blizzardSet = false
local blizzardPoint
local wuiSet = false
local wuiLast
local questSet

local FLAG = "Nolvus Guides"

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
	local H, C = Nav.handoff, ns.Compat
	if H and H.Available() and not (C and C.AddOnPresent and C.AddOnPresent("TomTom")) then return nil end
	if type(T) == "table" and type(T.AddWaypoint) == "function" and type(T.RemoveWaypoint) == "function" then return T end
end

function Nav.UsingTomTomArrow()
	return ns.Get("nav.tomtom") and ns.Get("nav.useTomTomArrow") and tomtom() ~= nil or false
end

local function syncTomTom(target)
	local T = tomtom()
	if tomtomUid then
		if T then T:RemoveWaypoint(tomtomUid) end
		tomtomUid = nil
	end
	if not (T and target and ns.Get("nav.tomtom")) or Nav.HandedOff() then return end
	local J = Nav.journey
	if J and J.IsTomTomTarget(target) then return end
	local map, x, y = Nav.LiveCoords(target)
	if not map then return end
	tomtomUid = T:AddWaypoint(map, x / 100, y / 100, {
		title = target.label,
		from = "Nolvus Guides",
		persistent = false,
		silent = true,
		minimap = not ns.Get("nav.minimapPins"),
		world = not ns.Get("nav.worldPins"),
		crazy = ns.Get("nav.useTomTomArrow") and true or false,
		cleardistance = 0,
		arrivaldistance = (target.r or Nav.DEFAULT_RADIUS) + (tonumber(target.area) or 0),
	})
end

local function makePoint(map, x, y)
	if UiMapPoint and UiMapPoint.CreateFromCoordinates then
		return UiMapPoint.CreateFromCoordinates(map, x, y)
	end
	if CreateVector2D then return { uiMapID = map, position = CreateVector2D(x, y) } end
end

local function stillOurs()
	local P = blizzardPoint
	if not P then return true end
	if not (C_Map and C_Map.GetUserWaypoint) then return true end
	if C_Map.HasUserWaypoint and not C_Map.HasUserWaypoint() then return false end
	local w = C_Map.GetUserWaypoint()
	if type(w) ~= "table" or w.uiMapID ~= P.map then return false end
	local pos = w.position
	local x, y = pos and pos.x, pos and pos.y
	if type(x) ~= "number" or type(y) ~= "number" then return false end
	return math.abs(x - P.x) < 0.0005 and math.abs(y - P.y) < 0.0005
end

local function clearWaypointUI(W)
	wuiLast = nil
	wuiSet = false
	questSet = nil
end

-- The game's minimap-edge arrow and the highlighted quest area on the world map
-- come from super-tracking the quest itself (C_SuperTrack.SetSuperTrackedQuestID),
-- which is what a left-click on the tracker's Focus / "..." control does
-- (Blizzard POIButton and the objective tracker). A user map pin
-- (SetUserWaypoint + SetSuperTrackedUserWaypoint) does not paint that area.
-- Accept steps are not yet in the log, so they still use the map pin on the NPC.
local function questTrackable(target)
	if type(target) ~= "table" then return nil end
	local q = tonumber(target.quest)
	if not q or q <= 0 or target.kind == "accept" or not inLog(q) then return nil end
	return q
end

function Bridges.TrackedQuest()
	return questSet
end

local inCombatWait = false
local stealKey

local function savedPin()
	local st = ns.CharState and ns.CharState()
	return st and type(st.navPin) == "table" and st.navPin or nil
end
local function remember(P)
	local st = ns.CharState and ns.CharState()
	if st then st.navPin = P end
end

local function clearOurs()
	if blizzardSet or savedPin() then
		if not blizzardPoint then blizzardPoint = savedPin() end
		if blizzardPoint and stillOurs() and C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
	end
	blizzardSet, blizzardPoint = false, nil
	stealKey = nil
	remember(nil)
end

local function isCorpse()
	local ST = C_SuperTrack
	return ST and ST.IsSuperTrackingCorpse and ST.IsSuperTrackingCorpse() and true or false
end

local function ensureWatched(q)
	local QL = C_QuestLog
	if not (QL and QL.AddQuestWatch) then return end
	if QL.GetQuestWatchType then
		local ok, watch = pcall(QL.GetQuestWatchType, q)
		if ok and watch ~= nil then return end
	end
	pcall(QL.AddQuestWatch, q)
end

local function syncQuest(target)
	local ST = C_SuperTrack
	if not (ST and ST.SetSuperTrackedQuestID) then return false end
	if isCorpse() then return true end
	local q = questTrackable(target)
	if not q then
		if questSet and ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID() == questSet then
			-- Leave the game focused until a user pin or a new quest replaces it.
		end
		questSet = nil
		return false
	end
	ensureWatched(q)
	local cur = ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID()
	if cur ~= q then
		pcall(ST.SetSuperTrackedQuestID, q)
	end
	questSet = q
	-- A user pin would replace the quest super-track and hide the area.
	clearOurs()
	return true
end

local function syncBlizzard(target)
	if wuiSet then clearWaypointUI(nil) end
	if InCombatLockdown and InCombatLockdown() then inCombatWait = true return end
	inCombatWait = false
	local on = ns.Get("nav.blizzardWaypoint") and type(target) == "table" and not Nav.HandedOff()
	if on and syncQuest(target) then return end
	if not on then
		questSet = nil
		clearOurs()
		return
	end
	local map, x, y
	if on then map, x, y = Nav.LiveCoords(target) end
	if not (map and C_Map and C_Map.SetUserWaypoint)
		or (C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(map)) then
		clearOurs()
		return
	end
	if not blizzardPoint then blizzardPoint = savedPin() end
	local has = C_Map.HasUserWaypoint and C_Map.HasUserWaypoint()
	if has and not (blizzardPoint and stillOurs()) then
		blizzardSet, blizzardPoint = false, nil
		remember(nil)
		return
	end
	local want = { map = map, x = x / 100, y = y / 100 }
	local P = blizzardPoint
	local same = has and P and P.wantMap == want.map and math.abs((P.wantX or -1) - want.x) < 0.0005 and math.abs((P.wantY or -1) - want.y) < 0.0005
	if not same then
		local point = makePoint(map, want.x, want.y)
		if not point or not pcall(C_Map.SetUserWaypoint, point) then return end
		P = { map = map, x = want.x, y = want.y, wantMap = map, wantX = want.x, wantY = want.y }
		local w = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
		local wp = type(w) == "table" and w.position
		if wp and type(wp.x) == "number" and type(wp.y) == "number" and w.uiMapID then
			P.map, P.x, P.y = w.uiMapID, wp.x, wp.y
		end
		blizzardSet, blizzardPoint = true, P
		remember(P)
	end
	local key = format("%d:%.4f:%.4f", want.map, want.x, want.y)
	if key == stealKey then return end
	local ST = C_SuperTrack
	if ST and ST.SetSuperTrackedUserWaypoint and not (ST.IsSuperTrackingUserWaypoint and ST.IsSuperTrackingUserWaypoint()) then
		pcall(ST.SetSuperTrackedUserWaypoint, true)
	end
	stealKey = key
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if inCombatWait then syncBlizzard(Nav.GuideTarget()) end
end)

local resyncQueued = false
local function resync()
	resyncQueued = false
	if isCorpse() then return end
	stealKey = nil
	syncBlizzard(Nav.GuideTarget())
end
for _, event in ipairs({ "SUPER_TRACKING_CHANGED", "USER_WAYPOINT_UPDATED" }) do
	ns.RegisterEvent(event, function()
		if resyncQueued then return end
		resyncQueued = true
		ns.After(0.2, resync)
	end)
end

function Bridges:OnTarget(target)
	if type(target) == "table" and target.kind == "tracked" then target = nil end
	syncTomTom(target)
	syncBlizzard(Nav.GuideTarget and Nav.GuideTarget() or target)
end

local tracked = { tomtom = true, useTomTomArrow = true, worldPins = true, minimapPins = true, blizzardWaypoint = true }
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

function Bridges.OwnsPin()
	return blizzardSet and blizzardPoint ~= nil and stillOurs() or false
end

Nav.RegisterModule(Bridges)
