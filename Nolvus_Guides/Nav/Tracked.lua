local ADDON, ns = ...
local Nav = ns.Nav
local L = ns.L
if not Nav then return end

local type, tonumber, pcall, abs = type, tonumber, pcall, math.abs

local Tracked = {}
Nav.tracked = Tracked

ns.RegisterDefaults("nav", { followTracked = true })

local RADIUS = 12
local MOVED = 0.0004
local COALESCE = 0.25

local current
local diamondCur
local dismissedDiamond
local dismissedKey
local pending = false

local function secret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end

local function ok(v)
	return v ~= nil and not secret(v)
end

local function try(fn, ...)
	if type(fn) ~= "function" then return nil end
	local good, a, b, c = pcall(fn, ...)
	if not good then return nil end
	return a, b, c
end

local function playerMap()
	local map = C_Map and try(C_Map.GetBestMapForUnit, "player")
	if ok(map) and type(map) == "number" then return map end
end

local function questTitle(q)
	local t = C_TaskQuest and try(C_TaskQuest.GetQuestInfoByQuestID, q)
	if not (ok(t) and type(t) == "string" and t ~= "") then t = C_QuestLog and try(C_QuestLog.GetTitleForQuestID, q) end
	if ok(t) and type(t) == "string" and t ~= "" then return t end
	return L["Tracked quest"]
end

local function valid(map, x, y)
	return ok(map) and ok(x) and ok(y) and type(map) == "number" and map > 0
		and type(x) == "number" and type(y) == "number" and not (x == 0 and y == 0)
end

local function questPlace(q)
	local QL = C_QuestLog
	if not QL then return nil end
	local wm, wx, wy = try(QL.GetNextWaypoint, q)
	if valid(wm, wx, wy) then return wm, wx, wy, true end
	local map = GetQuestUiMapID and try(GetQuestUiMapID, q)
	if valid(map, 0.5, 0.5) then
		local list = try(QL.GetQuestsOnMap, map)
		if type(list) == "table" then
			for _, info in ipairs(list) do
				if type(info) == "table" and ok(info.questID) and info.questID == q and valid(map, info.x, info.y) then
					return map, info.x, info.y
				end
			end
		end
	end
	local TQ = C_TaskQuest
	if TQ then
		local zone = try(TQ.GetQuestZoneID, q)
		if valid(zone, 0.5, 0.5) then
			local x, y = try(TQ.GetQuestLocation, q, zone)
			if valid(zone, x, y) then return zone, x, y end
		end
	end
	local here = playerMap()
	if here then
		local x, y = try(QL.GetNextWaypointForMap, q, here)
		if valid(here, x, y) then return here, x, y end
	end
end

-- The quest the arrow is on stays until it leaves the map or another one is less than 60% as far
local nearCur
local function nearestQuest()
	local QL = C_QuestLog
	local here = playerMap()
	if not (QL and here) then return nil end
	local C = ns.Compat
	local pm, px, py
	if C and C.GetPlayerMapPosition then pm, px, py = C.GetPlayerMapPosition() end
	if pm ~= here or not px then return nil end
	local list = try(QL.GetQuestsOnMap, here)
	if type(list) ~= "table" then return nil end
	local best, bx, by, bestScore
	local cx, cy, curScore
	for _, info in ipairs(list) do
		local q = type(info) == "table" and info.questID
		if ok(q) and type(q) == "number" and q > 0 and not (ok(info.isMapIndicatorQuest) and info.isMapIndicatorQuest)
			and valid(here, info.x, info.y) and try(QL.GetQuestWatchType, q) ~= nil then
			local dx, dy = info.x * 100 - px, info.y * 100 - py
			local score = dx * dx + dy * dy
			if q == nearCur then cx, cy, curScore = info.x, info.y, score end
			if not bestScore or score < bestScore then best, bx, by, bestScore = q, info.x, info.y, score end
		end
	end
	if curScore and best ~= nearCur and not (bestScore < curScore * 0.36) then
		best, bx, by = nearCur, cx, cy
	end
	nearCur = best
	if not best then return nil end
	return "n" .. best, here, bx, by, questTitle(best), RADIUS, best
end

local function ownsPin()
	local B = Nav.bridges
	return B and B.OwnsPin and B.OwnsPin() or false
end

local function stepQuest()
	local E = ns.Engine
	if not (E and E.GetGuide and E.GetStepIndex and C_QuestLog and C_QuestLog.GetLogIndexForQuestID) then return nil end
	local guide, i = E.GetGuide(), E.GetStepIndex()
	local step = guide and i and guide.steps and guide.steps[i]
	if not (step and type(step.goals) == "table") then return nil end
	for g, goal in ipairs(step.goals) do
		local q = goal.quest
		if type(q) == "number" and q > 0 and goal.t ~= "accept"
			and not (E.GoalDone and E.GoalDone(i, g)) and ok(try(C_QuestLog.GetLogIndexForQuestID, q)) then
			local map, x, y, via = questPlace(q)
			if map then
				local label = questTitle(q)
				if via then
					local text = try(C_QuestLog.GetNextWaypointText, q)
					if ok(text) and type(text) == "string" and text ~= "" then label = label .. ": " .. text end
				end
				return "s" .. q, map, x, y, label, RADIUS, q
			end
		end
	end
	return nil
end

local function read()
	local ST = C_SuperTrack
	if not ST then return nil end
	local q = try(ST.GetSuperTrackedQuestID)
	if ok(q) and type(q) == "number" and q > 0 then
		local map, x, y, via = questPlace(q)
		if map then
			local label = questTitle(q)
			if via then
				local text = try(C_QuestLog.GetNextWaypointText, q)
				if ok(text) and type(text) == "string" and text ~= "" then label = label .. ": " .. text end
			end
			return "q" .. q, map, x, y, label, RADIUS, q
		end
	end
	if try(ST.IsSuperTrackingUserWaypoint) and not ownsPin() then
		local w = C_Map and try(C_Map.GetUserWaypoint)
		local pos = type(w) == "table" and w.position
		if pos and valid(w.uiMapID, pos.x, pos.y) then
			return "pin", w.uiMapID, pos.x, pos.y, L["Map pin"], Nav.DEFAULT_RADIUS
		end
	end
	if try(ST.IsSuperTrackingAnything) and not try(ST.IsSuperTrackingUserWaypoint) and not try(ST.IsSuperTrackingCorpse) then
		local here = playerMap()
		local N = C_Navigation
		if here and N then
			local x, y, text = try(N.GetNextWaypointForMap, here)
			if valid(here, x, y) then
				local name = try(ST.GetSuperTrackedItemName)
				if not (ok(name) and type(name) == "string" and name ~= "") then
					name = (ok(text) and type(text) == "string" and text ~= "") and text or L["Tracked"]
				end
				return "other", here, x, y, name, RADIUS
			end
		end
	end
	return nearestQuest()
end

local function diamondRead()
	local ST = C_SuperTrack
	if not (ST and try(ST.IsSuperTrackingAnything)) then return nil end
	if try(ST.IsSuperTrackingCorpse) then return nil end
	if try(ST.IsSuperTrackingUserWaypoint) then
		if ownsPin() then return nil end
		local w = C_Map and try(C_Map.GetUserWaypoint)
		local pos = type(w) == "table" and w.position
		if pos and valid(w.uiMapID, pos.x, pos.y) then
			return "pin", w.uiMapID, pos.x, pos.y, L["Map pin"], Nav.DEFAULT_RADIUS
		end
		return nil
	end
	local q = try(ST.GetSuperTrackedQuestID)
	if ok(q) and type(q) == "number" and q > 0 then
		local map, x, y, via = questPlace(q)
		if map then
			local label = questTitle(q)
			if via then
				local text = try(C_QuestLog.GetNextWaypointText, q)
				if ok(text) and type(text) == "string" and text ~= "" then label = label .. ": " .. text end
			end
			return "q" .. q, map, x, y, label, RADIUS, q
		end
		return nil
	end
	local here = playerMap()
	local N = C_Navigation
	if here and N then
		local x, y, text = try(N.GetNextWaypointForMap, here)
		if valid(here, x, y) then
			local name = try(ST.GetSuperTrackedItemName)
			if not (ok(name) and type(name) == "string" and name ~= "") then
				name = (ok(text) and type(text) == "string" and text ~= "") and text or L["Tracked"]
			end
			return "other", here, x, y, name, RADIUS
		end
	end
	return nil
end
Tracked.DiamondRead = diamondRead

local function guideRunning()
	local E = ns.Engine
	return E and E.GetGuide and E.GetStepIndex and E.GetGuide() ~= nil and E.GetStepIndex() ~= nil or false
end

local function source()
	local key, map, x, y, label, r, quest = stepQuest()
	if not key and ns.Get("nav.followTracked") and not guideRunning() then return read() end
	return key, map, x, y, label, r, quest
end

local function same(a, map, x, y, label)
	return a ~= nil and a.map == map and abs(a.x - x * 100) < MOVED * 100 and abs(a.y - y * 100) < MOVED * 100 and a.label == label
end

-- The game super-tracks a quest by itself the moment you accept it when nothing else is tracked
-- (Blizzard_QuestSuperTracking: QUEST_ACCEPTED -> QuestUtil.CheckAutoSuperTrackQuest). That is not
-- your pick, so while a guide runs it does not take the arrow from the guide's step. Clicking a
-- quest's map button yourself later still does.
local autoQuest, acceptedQuest, acceptedAt
local function noteAccepted(questID)
	if type(questID) ~= "number" then return end
	local ST = C_SuperTrack
	if ST and try(ST.GetSuperTrackedQuestID) == questID then
		autoQuest = questID
	else
		acceptedQuest, acceptedAt = questID, GetTime()
	end
end
local function noteSuperTrack()
	local ST = C_SuperTrack
	local q = ST and try(ST.GetSuperTrackedQuestID)
	if not ok(q) then q = nil end
	if acceptedQuest and q == acceptedQuest and GetTime() - (acceptedAt or 0) < 1 then
		autoQuest = q
	elseif q ~= autoQuest then
		autoQuest = nil
	end
	acceptedQuest = nil
end
Tracked.AutoQuest = function() return autoQuest end

local function lookDiamond()
	local key, map, x, y, label, r, quest = diamondRead()
	if key and key == dismissedDiamond then key = nil end
	if key and autoQuest and key == "q" .. autoQuest and guideRunning() then key = nil end
	if key and guideRunning() then
		local B = Nav.bridges
		local ours = B and B.TrackedQuest and B.TrackedQuest()
		if ours and key == "q" .. ours then key = nil end
	end
	if not key then
		if dismissedDiamond and not diamondRead() then dismissedDiamond = nil end
		if diamondCur then
			diamondCur = nil
			Nav.SetDiamond(nil)
		end
		return
	end
	if dismissedDiamond and key ~= dismissedDiamond then dismissedDiamond = nil end
	if diamondCur and diamondCur.key == key and same(diamondCur, map, x, y, label) then return end
	diamondCur = {
		key = key, map = map, x = x * 100, y = y * 100, label = label,
		kind = "tracked", diamond = true, trackedQuest = quest, r = r or Nav.DEFAULT_RADIUS,
	}
	Nav.SetDiamond(diamondCur)
end

local function look()
	pending = false
	if Nav.SetDiamond then lookDiamond() end
	local key, map, x, y, label, r, quest
	key, map, x, y, label, r, quest = source()
	if key and key == dismissedKey then key = nil end
	if not key then
		if key == nil and dismissedKey and not source() then dismissedKey = nil end
		if current then
			current = nil
			Nav.SetFallback(nil)
		end
		return
	end
	if dismissedKey and key ~= dismissedKey then dismissedKey = nil end
	if current and current.key == key and same(current, map, x, y, label) then return end
	current = {
		key = key, map = map, x = x * 100, y = y * 100, label = label,
		kind = "tracked", trackedQuest = quest, r = r or Nav.DEFAULT_RADIUS,
	}
	Nav.SetFallback(current)
end

function Tracked.Look()
	if pending then return end
	pending = true
	if C_Timer and C_Timer.After then ns.After(COALESCE, look) else look() end
end

function Tracked.Dismiss()
	dismissedKey = current and current.key or nil
	current = nil
end

function Tracked.DismissDiamond()
	dismissedDiamond = diamondCur and diamondCur.key or nil
	diamondCur = nil
end

function Tracked.Get()
	return current
end

ns.RegisterEvent("QUEST_ACCEPTED", function(_, questID) noteAccepted(questID) end)
ns.RegisterEvent("SUPER_TRACKING_CHANGED", function() noteSuperTrack() end)

for _, event in ipairs({
	"SUPER_TRACKING_CHANGED", "SUPER_TRACKING_PATH_UPDATED", "USER_WAYPOINT_UPDATED", "QUEST_POI_UPDATE",
	"QUEST_LOG_UPDATE", "WAYPOINT_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "QUEST_REMOVED",
	"ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED",
}) do
	ns.RegisterEvent(event, Tracked.Look)
end

ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "nav" or path == "nav.followTracked" then Tracked.Look() end
end)

ns.On("STEP_CHANGED", Tracked.Look)
ns.On("STEP_UPDATED", Tracked.Look)
ns.On("GUIDE_CHANGED", Tracked.Look)

ns.OnLogin(Tracked.Look)
