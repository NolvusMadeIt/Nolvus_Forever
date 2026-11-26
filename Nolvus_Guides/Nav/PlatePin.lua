local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end

local PlatePin = {}
Nav.platePin = PlatePin

ns.RegisterDefaults("nav", { platePinMobs = true, platePinNpc = true, pointer = "arrow", dropScale = 1 })

local LOOK = 0.2
local NEAR = 150
local LIFT = 6

local pin, onUnit, onPlate, mode
local plates, order = {}, {}
local pending = false
local cache = {}
local stamp = 0

local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return a end
	return nil
end
local function secret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end
local function lower(s)
	if type(s) ~= "string" or secret(s) then return nil end
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	return s ~= "" and s:lower() or nil
end

local function hidden(unit)
	local S = C_Secrets
	if S and S.ShouldUnitIdentityBeSecret then
		local v = call(S.ShouldUnitIdentityBeSecret, unit)
		if v == nil or secret(v) or v == true then return true end
	end
	return false
end

local function plateOf(unit)
	local NP = C_NamePlate
	if not (NP and NP.GetNamePlateForUnit) then return nil end
	local plate = call(NP.GetNamePlateForUnit, unit)
	if not plate or secret(plate) then return nil end
	if plate.IsForbidden and call(plate.IsForbidden, plate) then return nil end
	if plate.IsShown and not call(plate.IsShown, plate) then return nil end
	return plate
end

local function stepWants()
	local E = ns.Engine
	if not (E and E.GetGuide and E.GetStepIndex) then return nil, nil end
	local guide, i = E.GetGuide(), E.GetStepIndex()
	local step = guide and i and guide.steps and guide.steps[i]
	if not (step and type(step.goals) == "table") then return nil, nil end
	local talk, work
	local QL = C_QuestLog
	for g, goal in ipairs(step.goals) do
		if not (E.GoalDone and E.GoalDone(i, g)) then
			if (goal.t == "accept" or goal.t == "turnin" or goal.t == "talk") then
				local n = lower(goal.npcName)
				if n then talk = talk or {}; talk[n] = true end
			elseif goal.t == "complete" and type(goal.quest) == "number" and QL then
				local q = goal.quest
				local inLog = QL.GetLogIndexForQuestID and call(QL.GetLogIndexForQuestID, q)
				local done = QL.IsComplete and call(QL.IsComplete, q)
				if inLog and not secret(inLog) and done ~= true then
					local title = QL.GetTitleForQuestID and call(QL.GetTitleForQuestID, q)
					work = work or {}
					work[q] = lower(title) or lower(goal.title) or true
				end
			end
		end
	end
	return talk, work
end

local function inArea(work)
	local M = C_Minimap
	if not (M and M.IsInsideQuestBlob) then return true end
	for q in pairs(work) do
		local v = call(M.IsInsideQuestBlob, q)
		if v == true then return true end
	end
	local N = C_Navigation
	if N and N.GetFrame and call(N.GetFrame) then
		local d = N.GetDistance and call(N.GetDistance)
		if type(d) == "number" and not secret(d) and d > 0 and d <= NEAR then return true end
	end
	return false
end

local TITLE, OBJECTIVE = 17, 8
local function needed(unit, work)
	if cache[unit] ~= nil then return cache[unit] end
	local verdict = false
	repeat
		if call(UnitIsPlayer, unit) == true or call(UnitIsDead, unit) == true then break end
		if hidden(unit) then break end
		local QL = C_QuestLog
		local related = QL and QL.UnitIsRelatedToActiveQuest and call(QL.UnitIsRelatedToActiveQuest, unit)
		if related ~= true then break end
		local TI = C_TooltipInfo
		local data = TI and TI.GetUnit and call(TI.GetUnit, unit)
		local lines = type(data) == "table" and not secret(data) and data.lines
		if type(lines) ~= "table" then
			verdict = true
			break
		end
		local E = Enum and Enum.TooltipDataLineType
		local tTitle = E and E.QuestTitle or TITLE
		local tObj = E and E.QuestObjective or OBJECTIVE
		local titles = {}
		for _, t in pairs(work) do if type(t) == "string" then titles[t] = true end end
		local inOurs, sawTitle, unreadable = false, false, false
		for _, line in ipairs(lines) do
			local kind = type(line) == "table" and line.type
			if secret(kind) then unreadable = true break end
			if kind == tTitle then
				local t = lower(line.leftText)
				if line.leftText ~= nil and not t then unreadable = true break end
				sawTitle = true
				inOurs = t ~= nil and titles[t] == true
			elseif kind == tObj and inOurs then
				local c = line.completed
				if secret(c) then unreadable = true break end
				if not c then verdict = true break end
			end
		end
		if unreadable or (not sawTitle and not verdict) then verdict = true end
	until true
	cache[unit] = verdict
	return verdict
end

local function isTalkTarget(unit, talk)
	if call(UnitIsPlayer, unit) == true then return false end
	if hidden(unit) then return false end
	local name = call(UnitName, unit)
	local n = lower(name)
	return n ~= nil and talk[n] == true
end

local function setBounce(on)
	if not pin then return end
	if on then
		if not pin.hopAnim:IsPlaying() then pin.hopAnim:Play() end
		if not pin.shadowAnim:IsPlaying() then pin.shadowAnim:Play() end
	else
		pin.hopAnim:Stop()
		pin.shadowAnim:Stop()
	end
end

local function wakeWorld()
	local W = Nav.worldMarker
	if W and W.Wake then pcall(W.Wake) end
	if W and W.Update then pcall(W.Update) end
end

local function hide()
	local was = pin and pin:IsShown()
	if pin then setBounce(false) pin:Hide() end
	onUnit, onPlate, mode = nil, nil, nil
	if was then wakeWorld() end
end

local function show(unit, plate, kind)
	if not pin then
		local W = Nav.worldMarker
		if not (W and W.MakePin) then return end
		pin = W.MakePin()
		pin.dist:SetText("")
	end
	if onPlate ~= plate then
		pin:ClearAllPoints()
		pin:SetPoint("BOTTOM", plate, "TOP", 0, LIFT - 30)
		onPlate = plate
	end
	onUnit, mode = unit, kind
	local scale = tonumber(ns.Get("nav.goalPinScale")) or 1
	if pin.scale ~= scale then pin:SetScale(scale) pin.scale = scale end
	pin:SetAlpha(1)
	local was = pin:IsShown()
	if not was then pin:Show() end
	setBounce(ns.Get("nav.goalPinBounce") ~= false)
	if not was then wakeWorld() end
end

-- Drops: a yellow drop bouncing over every unit the step still needs (the mobs to kill or loot,
-- the NPC to talk to), one per nameplate. The game gives addons a screen spot only for
-- nameplates (and for its own single waypoint), so units without a nameplate on screen and
-- objects or items on the ground get no drop.
local DROP_W, DROP_H, DROP_HOP, DROP_LIFT, DROP_MAX, DROP_RECHECK = 22, 44, 12, 4, 8, 1
local drops, dropsShown, dropClock = {}, 0, nil

local function dropsWanted()
	local p = ns.Get("nav.pointer")
	if p ~= "drops" and p ~= "both" then return false end
	return not (Nav.HiddenWithGuide and Nav.HiddenWithGuide())
end
PlatePin.DropsWanted = dropsWanted

local function makeDrop()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(DROP_W, DROP_H + DROP_HOP)
	f:SetFrameStrata("LOW")
	f:EnableMouse(false)
	f.hop = CreateFrame("Frame", nil, f)
	f.hop:SetSize(DROP_W, DROP_H)
	f.hop:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
	f.tex = f.hop:CreateTexture(nil, "ARTWORK")
	f.tex:SetTexture((Nav.MEDIA or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\")) .. "drop")
	f.tex:SetAllPoints()
	local g = f.hop:CreateAnimationGroup()
	g:SetLooping("REPEAT")
	local up = g:CreateAnimation("Translation")
	up:SetOffset(0, DROP_HOP) up:SetDuration(0.35) up:SetSmoothing("OUT") up:SetOrder(1)
	local down = g:CreateAnimation("Translation")
	down:SetOffset(0, -DROP_HOP) down:SetDuration(0.35) down:SetSmoothing("IN") down:SetOrder(2)
	f.anim = g
	f:Hide()
	return f
end

local function putDrop(i, plate)
	local f = drops[i]
	if not f then f = makeDrop() drops[i] = f end
	if f.plate ~= plate then
		f:ClearAllPoints()
		f:SetPoint("BOTTOM", plate, "TOP", 0, DROP_LIFT)
		f.plate = plate
	end
	local scale = tonumber(ns.Get("nav.dropScale")) or 1
	if f.scale ~= scale then f:SetScale(scale) f.scale = scale end
	if not f:IsShown() then f:Show() end
	if not f.anim:IsPlaying() then f.anim:Play() end
end

local function hideDrops(from)
	for i = from or 1, #drops do
		local f = drops[i]
		if f:IsShown() then f.anim:Stop() f:Hide() end
		f.plate = nil
	end
end

local function setDropsShown(n)
	local was = dropsShown
	dropsShown = n
	if n > 0 and not dropClock then
		dropClock = CreateFrame("Frame")
		dropClock.wait = 0
		dropClock:SetScript("OnUpdate", function(self, dt)
			self.wait = self.wait + dt
			if self.wait < DROP_RECHECK then return end
			self.wait = 0
			PlatePin.Look()
		end)
	end
	if dropClock then
		if n > 0 then dropClock:Show() else dropClock:Hide() end
	end
	if (was > 0) ~= (n > 0) then
		wakeWorld()
		if Nav.Refresh then Nav.Refresh() end
	end
end

-- The drop marks the same target the arrow is pointing at (the current guide
-- waypoint's NPC or quest mob), not every matching unit on screen. Among
-- nameplates that still fit, the closest to that waypoint wins. Drops only
-- appear when you are CLOSE yards from the waypoint (or have arrived).
local function currentWant()
	local t = Nav.GetTarget and Nav.GetTarget()
	if not (t and type(t) == "table") then return nil, nil end
	local talk, work
	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	local step = guide and t.stepIndex and guide.steps and guide.steps[t.stepIndex]
	local goal = step and type(step.goals) == "table" and t.goalIndex and step.goals[t.goalIndex]
	if type(goal) == "table" then
		if goal.t == "accept" or goal.t == "turnin" or goal.t == "talk" then
			local n = lower(goal.npcName)
			if n then talk = {}; talk[n] = true end
		end
		if type(goal.quest) == "number" and goal.t ~= "accept" and goal.t ~= "turnin" then
			local QL = C_QuestLog
			local title = QL and QL.GetTitleForQuestID and call(QL.GetTitleForQuestID, goal.quest)
			work = {}
			work[goal.quest] = lower(title) or lower(goal.title) or true
		end
	elseif type(t.quest) == "number" and t.kind ~= "accept" and t.kind ~= "turnin" and t.kind ~= "talk" then
		work = {}
		work[t.quest] = true
	end
	return talk, work
end

local function unitWorld(unit)
	local C = ns.Compat
	if C and C.GetUnitMapPosition and C.MapToWorld then
		local map, x, y = C.GetUnitMapPosition(unit)
		if type(map) == "number" and type(x) == "number" and type(y) == "number" then
			return C.MapToWorld(map, x, y)
		end
	end
	if UnitPosition then
		local ok, x, y, z, inst = pcall(UnitPosition, unit)
		if ok and type(x) == "number" and type(y) == "number" then return inst, x, y end
	end
end

local function closeEnough()
	if not (Nav and Nav.Sample) then return false end
	local state, dist = Nav.Sample()
	if state == "arrived" or state == "search" then return true end
	local close = (Nav.ground and Nav.ground.CloseYards and Nav.ground.CloseYards()) or 12
	return type(dist) == "number" and dist <= close
end

local function lookDrops()
	if not closeEnough() then
		hideDrops()
		setDropsShown(0)
		return
	end
	local talk, work = currentWant()
	local n, best, bestPlate, bestD = 0
	if talk or work then
		local tc, tx, ty = Nav.GetTargetWorld and Nav.GetTargetWorld()
		for _, unit in ipairs(order) do
			if plates[unit] then
				local plate = plateOf(unit)
				if plate and ((talk and isTalkTarget(unit, talk)) or (work and needed(unit, work))) then
					local d, uc, ux, uy = 0, unitWorld(unit)
					if type(tx) == "number" and type(ux) == "number" and (tc == nil or uc == nil or tc == uc) then
						local dx, dy = ux - tx, uy - ty
						d = dx * dx + dy * dy
					end
					if not best or d < bestD then
						best, bestPlate, bestD = unit, plate, d
					end
				end
			end
		end
	end
	if best then
		n = 1
		putDrop(1, bestPlate)
	end
	hideDrops(n + 1)
	setDropsShown(n)
end

local function look()
	pending = false
	cache = {}
	stamp = stamp + 1
	if dropsWanted() then
		hide()
		return lookDrops()
	end
	if dropsShown > 0 or #drops > 0 then
		hideDrops()
		setDropsShown(0)
	end
	local wantNpc = ns.Get("nav.platePinNpc") ~= false
	local wantMobs = ns.Get("nav.platePinMobs") ~= false
	if not (wantNpc or wantMobs) or not ns.Get("nav.goalPin") then return hide() end
	local talk, work = stepWants()
	if not wantNpc then talk = nil end
	if not wantMobs or (work and not inArea(work)) then work = nil end
	if not talk and not work then return hide() end
	local function fits(unit)
		if talk and isTalkTarget(unit, talk) then return "npc" end
		if work and needed(unit, work) then return "mob" end
		return nil
	end
	if onUnit and plates[onUnit] then
		local plate = plateOf(onUnit)
		local kind = plate and fits(onUnit)
		if kind == "npc" or (kind == "mob" and not talk) then return show(onUnit, plate, kind) end
	end
	local best, bestPlate, bestKind
	for _, unit in ipairs(order) do
		if plates[unit] then
			local plate = plateOf(unit)
			if plate then
				local kind = fits(unit)
				if kind == "npc" then best, bestPlate, bestKind = unit, plate, kind break end
				if kind == "mob" and not best then best, bestPlate, bestKind = unit, plate, kind end
			end
		end
	end
	if best then return show(best, bestPlate, bestKind) end
	hide()
end

function PlatePin.Look()
	if pending then return end
	pending = true
	if C_Timer and C_Timer.After and ns.After then ns.After(LOOK, look) else look() end
end
PlatePin.IsShown = function() return (pin ~= nil and pin:IsShown()) or dropsShown > 0 end
PlatePin.DropCount = function() return dropsShown end
PlatePin.Current = function() return onUnit, mode end

local function compact()
	local n = {}
	for _, u in ipairs(order) do if plates[u] then n[#n + 1] = u end end
	order = n
end

local function added(_, unit)
	if type(unit) ~= "string" or secret(unit) then return end
	if not plates[unit] then
		plates[unit] = true
		order[#order + 1] = unit
	end
	PlatePin.Look()
end
local function removed(_, unit)
	if type(unit) ~= "string" or secret(unit) then return end
	plates[unit] = nil
	compact()
	if unit == onUnit then
		hide()
	end
	for _, f in ipairs(drops) do
		if f:IsShown() and f.plate and f.plate.namePlateUnitToken == unit then f.anim:Stop() f:Hide() f.plate = nil end
	end
	PlatePin.Look()
end
local function rebuild()
	plates, order = {}, {}
	local NP = C_NamePlate
	for _, plate in ipairs((NP and NP.GetNamePlates and call(NP.GetNamePlates)) or {}) do
		local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if type(unit) == "string" and not secret(unit) and not plates[unit] then
			plates[unit] = true
			order[#order + 1] = unit
		end
	end
	PlatePin.Look()
end
PlatePin.Rebuild = rebuild


-- Forever 1.60 nameplate CVars (from Blizzard_SettingsDefinitions_Frame/NamePlates
-- and NamePlateConstants): nameplateShowEnemies, nameplateShowFriendlyNpcs
-- (not nameplateShowFriends / FriendlyNPCs), and nameplateShowAll ("Always Show
-- Nameplates", otherwise plates often only appear in combat). Global SetCVar is
-- C_CVar.SetCVar. Its documented preconditions are public, non-read-only,
-- non-secure; combat lockdown is not listed. We still wait until you leave
-- combat, as we do for other option changes, and we skip a CVar that GetCVarInfo
-- says is secure, read-only or locked.
local PLATE_CVARS = { "nameplateShowEnemies", "nameplateShowFriendlyNpcs", "nameplateShowAll" }
local plateCVarPending = false

local function cvarGet(name)
	if C_CVar and C_CVar.GetCVar then
		local ok, v = pcall(C_CVar.GetCVar, name)
		if ok then return v end
	end
	if GetCVar then
		local ok, v = pcall(GetCVar, name)
		if ok then return v end
	end
end

local function cvarSet(name, value)
	value = value == nil and "0" or tostring(value)
	if C_CVar and C_CVar.SetCVar then
		local ok, r = pcall(C_CVar.SetCVar, name, value)
		if ok then return r ~= false end
	end
	if SetCVar then
		local ok, r = pcall(SetCVar, name, value)
		if ok then return r ~= false end
	end
	return false
end

local function cvarWritable(name)
	local info = C_CVar and C_CVar.GetCVarInfo
	if not info then return cvarGet(name) ~= nil end
	local ok, value, _, _, _, locked, secure, readOnly = pcall(info, name)
	if not ok or value == nil then return false end
	if locked or secure or readOnly then return false end
	return true
end

local function inLockdown()
	return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

local function restoreBox()
	local db = ns.DB and ns.DB()
	if not db then return nil end
	return db
end

function PlatePin.SyncNameplates()
	local want = ns.Get("nav.pointer")
	want = want == "drops" or want == "both"
	local db = restoreBox()
	if not db then return end
	if inLockdown() then
		plateCVarPending = true
		return
	end
	plateCVarPending = false
	if want then
		if type(db.plateCVarRestore) ~= "table" then
			local saved = {}
			for _, name in ipairs(PLATE_CVARS) do
				if cvarWritable(name) then
					saved[name] = cvarGet(name)
				end
			end
			db.plateCVarRestore = saved
		end
		for _, name in ipairs(PLATE_CVARS) do
			if db.plateCVarRestore[name] ~= nil and cvarWritable(name) then
				local cur = cvarGet(name)
				if cur ~= "1" and cur ~= 1 and cur ~= true then
					cvarSet(name, "1")
				end
			end
		end
	elseif type(db.plateCVarRestore) == "table" then
		for name, value in pairs(db.plateCVarRestore) do
			if cvarWritable(name) then cvarSet(name, value) end
		end
		db.plateCVarRestore = nil
	end
end

ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", added)
ns.RegisterEvent("NAME_PLATE_UNIT_REMOVED", removed)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", rebuild)
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
	"ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "QUEST_POI_UPDATE", "SUPER_TRACKING_CHANGED" }) do
	ns.RegisterEvent(e, PlatePin.Look)
end
if ns.On then
	ns.On("STEP_CHANGED", PlatePin.Look)
	ns.On("STEP_UPDATED", PlatePin.Look)
	ns.On("GUIDE_CHANGED", PlatePin.Look)
	ns.On("SETTING_CHANGED", function(path)
		if type(path) == "string" and (path == "" or path == "nav" or path:find("^nav%.platePin") or path:find("^nav%.goalPin")
			or path == "nav.pointer" or path == "nav.dropScale" or path == "nav.hideArrowWithGuide" or path == "ui.shown" or path == "ui") then
			if path == "" or path == "nav" or path == "nav.pointer" then PlatePin.SyncNameplates() end
			PlatePin.Look()
		end
	end)
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if plateCVarPending then PlatePin.SyncNameplates() end
end)
if ns.OnLogin then ns.OnLogin(PlatePin.SyncNameplates) end
