-- Nolvus Guides: a Guides block inside Blizzard's Objective Tracker.
-- The quest list stays Blizzard's (titles already show [level], objectives, ticks,
-- type tags and item buttons). We only add the Guides module, a few optional
-- helpers (colour, super-track, watch sync), and clicks on our own block.
local _, NG = ...

local module
local lastSuper, watchQueued

local function guideView()
	return NG.guide
end

local function progress()
	local g = guideView()
	if not (g and g.steps) then return 0, 0, 0 end
	local current = g.current or 1
	local listed, at = 0, 0
	for i, step in ipairs(g.steps) do
		if not step.hidden then
			listed = listed + 1
			if i <= current then at = at + 1 end
		end
	end
	local pct = listed > 0 and math.floor((at / listed) * 100 + 0.5) or 0
	return at, listed, pct
end

local function stepQuestIDs(index)
	if NG.StepQuestIDs then return NG:StepQuestIDs(index) end
	return {}
end

local function firstLogQuest(ids)
	for _, qid in ipairs(ids) do
		if C_QuestLog.GetLogIndexForQuestID(qid) then return qid end
	end
end

local function applyColorCVar()
	if not SetCVar then return end
	SetCVar("showQuestDifficultyColor", NG:Get("colorCodeQuest") and "1" or "0")
end

local function applySuperTrack()
	if not NG:Get("autoSuperTrack") then
		lastSuper = nil
		return
	end
	local g = guideView()
	if not g then return end
	local qid = firstLogQuest(stepQuestIDs(g.current or 1))
	if qid and qid ~= lastSuper and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
		lastSuper = qid
		C_SuperTrack.SetSuperTrackedQuestID(qid)
	end
end

local function applyWatch()
	if not NG:Get("syncWatchList") then return end
	if InCombatLockdown and InCombatLockdown() then
		watchQueued = true
		return
	end
	watchQueued = false
	local g = guideView()
	if not g then return end
	local ids = stepQuestIDs(g.current or 1)
	local keep = {}
	for _, qid in ipairs(ids) do
		local idx = C_QuestLog.GetLogIndexForQuestID(qid)
		if idx then
			local ok = true
			if NG:Get("autoTrackLocal") and C_QuestLog.IsOnMap and not C_QuestLog.IsOnMap(qid) then
				ok = false
			end
			if ok then
				keep[qid] = true
				if not C_QuestLog.GetQuestWatchType(qid) then
					C_QuestLog.AddQuestWatch(qid)
				end
			end
		end
	end
	if NG:Get("autoTrackLocal") then
		for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
			local info = C_QuestLog.GetInfo(i)
			if info and not info.isHeader and info.questID and C_QuestLog.GetQuestWatchType(info.questID) then
				if not keep[info.questID] and not info.isOnMap then
					C_QuestLog.RemoveQuestWatch(info.questID)
				end
			end
		end
	end
end

local function attachCheck(block)
	local check = block.ngCheck
	if not check then
		check = CreateFrame("CheckButton", nil, block)
		check:SetSize(16, 16)
		check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
		check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
		check:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
		check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
		check:SetScript("OnClick", function(self)
			local idx = self:GetParent().guideIndex
			local g = guideView()
			if idx and g and g.onCheck then g.onCheck(idx, self:GetChecked() and true or false) end
		end)
		block.ngCheck = check
	end
	check:ClearAllPoints()
	check:SetPoint("RIGHT", block, "RIGHT", 0, 0)
	check:SetFrameLevel(block:GetFrameLevel() + 2)
	check:Show()
	return check
end

local function layoutContents(self)
	if NG:IsSuppressed() or not NG:Get("trackerGuides") then return end
	local g = guideView()
	if not (g and g.steps and g.steps[1]) then return end
	local current = g.current or 1
	local step = g.steps[current]
	if not step then return end

	local at, listed, pct = progress()
	local pblock = self:GetBlock("progress")
	pblock:SetHeader(string.format("%d%%  ·  Step %d of %d", pct, at, listed))
	if not self:LayoutBlock(pblock) then return end

	local block = self:GetBlock("step")
	block.guideIndex = current
	block:AdjustRightEdgeOffset(-18)
	local title = step.title or step.text or "Current step"
	block:SetHeader(title)
	attachCheck(block):SetChecked(step.done and true or false)
	for i, line in ipairs(step.lines or {}) do
		local color = (line.done and OBJECTIVE_TRACKER_COLOR and OBJECTIVE_TRACKER_COLOR["Complete"]) or nil
		local dash = line.done and OBJECTIVE_DASH_STYLE_HIDE or OBJECTIVE_DASH_STYLE_SHOW
		block:AddObjective(i, line.text or "", nil, true, dash, color)
	end
	if not self:LayoutBlock(block) then return end

	local travel = NG.TravelLines and NG:TravelLines() or {}
	if #travel > 0 then
		local tb = self:GetBlock("travel")
		tb:SetHeader("Travel")
		for i, text in ipairs(travel) do
			tb:AddObjective(i, text, nil, true, OBJECTIVE_DASH_STYLE_SHOW)
		end
		if not self:LayoutBlock(tb) then return end
	end

	local party = NG.PartyLines and NG:PartyLines() or {}
	if #party > 0 then
		local pb = self:GetBlock("party")
		pb:SetHeader("Party")
		for i, text in ipairs(party) do
			pb:AddObjective(i, text, nil, true, OBJECTIVE_DASH_STYLE_SHOW)
		end
		if not self:LayoutBlock(pb) then return end
	end
end

local function onHeaderClick(self, block, mouseButton)
	if block.id == "progress" or block.id == "party" then return end
	local g = guideView()
	local idx = block.guideIndex
	if mouseButton == "RightButton" then
		-- the guide window as before, plus editing this step's quests in the Studio Writer
		local showWin = { text = "Show the guide window", onClick = function() if NG.Set then NG:Set("showWindow", true) end end }
		if NG.ShowStepMenu then
			NG:ShowStepMenu(block, idx or (g and g.current) or 1, { showWin })
		elseif NG.Set then
			NG:Set("showWindow", true)
		end
		return
	end
	if mouseButton == "LeftButton" and IsShiftKeyDown and IsShiftKeyDown() then
		if NG.AddStickyStep and idx then NG:AddStickyStep(idx) end
		return
	end
	if mouseButton == "LeftButton" then
		local qid = firstLogQuest(stepQuestIDs(idx or (g and g.current) or 1))
		if qid and QuestMapFrame_OpenToQuestDetails then
			QuestMapFrame_OpenToQuestDetails(qid)
		end
	end
end

local function attach()
	if module and ObjectiveTrackerManager and ObjectiveTrackerManager:GetContainerForModule(module) then
		module:MarkDirty()
		return
	end
	if not (ObjectiveTrackerFrame and ObjectiveTrackerManager and ObjectiveTrackerManager.SetModuleContainer) then return end
	if not ObjectiveTrackerManager.containers or not ObjectiveTrackerManager.containers[ObjectiveTrackerFrame] then return end
	if not module then
		module = CreateFrame("Frame", "NolvusGuidesObjectiveModule", nil, "ObjectiveTrackerModuleTemplate")
		module.headerText = "Guides"
		module:SetHeader("Guides")
		module.events = { "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "SUPER_TRACKING_CHANGED" }
		module.LayoutContents = layoutContents
		module.OnBlockHeaderClick = onHeaderClick
		module.uiOrder = 2
		module:SetScript("OnEvent", function(self)
			self:MarkDirty()
		end)
	end
	if not ObjectiveTrackerManager:GetContainerForModule(module) then
		ObjectiveTrackerManager:SetModuleContainer(module, ObjectiveTrackerFrame)
	end
	module:MarkDirty()
end

function NG:RefreshTracker()
	if not NG.ready then return end
	applySuperTrack()
	applyWatch()
	if module and module.parentContainer then module:MarkDirty() end
end

NG:AddModule("Tracker", function()
	applyColorCVar()
	local function tryAttach()
		attach()
		NG:RefreshTracker()
	end
	tryAttach()
	if ObjectiveTrackerManager and not (ObjectiveTrackerManager.containers and ObjectiveTrackerManager.containers[ObjectiveTrackerFrame]) then
		hooksecurefunc(ObjectiveTrackerManager, "Init", tryAttach)
	end
	NG:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(0, tryAttach) end)
	NG:On("PLAYER_REGEN_ENABLED", function()
		if watchQueued then applyWatch() end
	end)
	NG:Watch({ "colorCodeQuest" }, function() applyColorCVar() end)
	NG:Watch({
		"trackerGuides", "colorCodeQuest", "autoSuperTrack", "syncWatchList", "autoTrackLocal",
		"standby", "hideInRaid", "suppressed",
	}, function() NG:RefreshTracker() end)
end)
