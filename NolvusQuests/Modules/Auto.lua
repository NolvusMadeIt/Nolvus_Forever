-- Nolvus Guides: auto accept, turn-in, loot, gossip, flight, bind, share and train.
-- Shift held down stops every automatic action.
-- Only uses quest, gossip, loot and taxi calls already used by Forever's own UI.
local _, NG = ...

local function shifted()
	return IsShiftKeyDown and IsShiftKeyDown()
end

local function allowed()
	if NG:IsSuppressed() or shifted() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	return true
end

local function guideHasQuest(qid)
	if not qid then return false end
	if NG.GuideHasQuest then return NG:GuideHasQuest(qid) end
	return false
end

local function questAllowed(qid)
	if not NG:Get("autoAcceptGuideOnly") then return true end
	return guideHasQuest(qid)
end

local function currentIs(kind)
	local g = NG.guide
	if not (g and g.steps and g.current) then return false end
	if not NG.StepHasType then return false end
	return NG:StepHasType(g.current, kind)
end

local function flyTarget()
	if NG.CurrentFlyLocation then return NG:CurrentFlyLocation() end
end

-- Accept / turn-in ---------------------------------------------------------------------
local function onDetail()
	if not (allowed() and NG:Get("autoAccept")) then return end
	local qid = GetQuestID and GetQuestID()
	if qid == 0 then qid = nil end
	if not questAllowed(qid) then return end
	if AcceptQuest then AcceptQuest() end
end

local function onProgress()
	if not (allowed() and NG:Get("autoTurnIn")) then return end
	local qid = GetQuestID and GetQuestID()
	if qid == 0 then qid = nil end
	if not questAllowed(qid) then return end
	if IsQuestCompletable and IsQuestCompletable() and CompleteQuest then
		CompleteQuest()
	end
end

local function pickReward()
	local n = GetNumQuestChoices and GetNumQuestChoices() or 0
	if n <= 1 then return 1 end
	if not NG:Get("autoReward") then return end
	-- Gear advisor (stat weights): take its pick when it has weights for your class.
	local G = NG.Legacy and NG.Legacy.Gear
	if G and NG:Get("gear.rewards") and G.IsEnabled() and G.GetWeights and G.GetWeights() and G.RankChoices then
		local links = {}
		for i = 1, n do links[i] = GetQuestItemLink and GetQuestItemLink("choice", i) or false end
		local ok, _, pick = pcall(G.RankChoices, links)
		if ok and pick then return pick end
	end
	local best, bestScore
	for i = 1, n do
		local link = GetQuestItemLink and GetQuestItemLink("choice", i)
		local score = 0
		if link and C_Item and C_Item.GetDetailedItemLevelInfo then
			local ilvl = C_Item.GetDetailedItemLevelInfo(link)
			score = tonumber(ilvl) or 0
		elseif GetQuestItemInfo then
			local name, texture, num, quality = GetQuestItemInfo("choice", i)
			score = (quality or 0) * 100
		end
		if not best or score > bestScore then
			best, bestScore = i, score
		end
	end
	return best
end

local function onComplete()
	if not (allowed() and NG:Get("autoTurnIn")) then return end
	local qid = GetQuestID and GetQuestID()
	if qid == 0 then qid = nil end
	if not questAllowed(qid) then return end
	local n = GetNumQuestChoices and GetNumQuestChoices() or 0
	if n == 0 then
		if GetQuestReward then GetQuestReward(1) end
		return
	end
	if n == 1 then
		if GetQuestReward then GetQuestReward(1) end
		return
	end
	local choice = pickReward()
	if choice and GetQuestReward then GetQuestReward(choice) end
end

local function onGreeting()
	if not allowed() then return end
	local acceptOn = NG:Get("autoAccept")
	local turnOn = NG:Get("autoTurnIn")
	if not (acceptOn or turnOn) then return end
	-- Active (turn-in) first, then available (accept). One selection per event; the
	-- next greeting/gossip fires again.
	if turnOn and GetNumActiveQuests and SelectActiveQuest then
		for i = 1, GetNumActiveQuests() do
			local done = select(2, GetActiveTitle(i))
			if done then
				SelectActiveQuest(i)
				return
			end
		end
	end
	if acceptOn and GetNumAvailableQuests and GetAvailableQuestInfo and SelectAvailableQuest then
		local n = GetNumAvailableQuests()
		for i = 1, n do
			local _, _, _, _, questID = GetAvailableQuestInfo(i)
			if questAllowed(questID) then
				SelectAvailableQuest(i)
				return
			end
		end
	end
end

local function onGossip()
	if not allowed() then return end
	local acceptOn = NG:Get("autoAccept")
	local turnOn = NG:Get("autoTurnIn")
	local gi = C_GossipInfo
	if not gi then return end
	if turnOn and gi.GetActiveQuests and gi.SelectActiveQuest then
		for _, info in ipairs(gi.GetActiveQuests() or {}) do
			if info.isComplete and questAllowed(info.questID) then
				gi.SelectActiveQuest(info.questID)
				return
			end
		end
	end
	if acceptOn and gi.GetAvailableQuests and gi.SelectAvailableQuest then
		for _, info in ipairs(gi.GetAvailableQuests() or {}) do
			if questAllowed(info.questID) then
				gi.SelectAvailableQuest(info.questID)
				return
			end
		end
	end
	if NG:Get("skipGossip") and gi.GetOptions and gi.SelectOption then
		local opts = gi.GetOptions() or {}
		if #opts == 1 and opts[1].gossipOptionID then
			gi.SelectOption(opts[1].gossipOptionID)
		end
	end
end

-- Loot ---------------------------------------------------------------------------------
local function onLoot()
	if not (allowed() and NG:Get("autoLootQuest")) then return end
	if not (GetNumLootItems and GetLootSlotInfo and LootSlot) then return end
	for slot = 1, GetNumLootItems() do
		local _, _, _, _, _, locked, isQuestItem, questID = GetLootSlotInfo(slot)
		if not locked and (isQuestItem or questID) then
			LootSlot(slot)
		end
	end
end

-- Flight -------------------------------------------------------------------------------
local function namesMatch(node, want)
	if not (node and want) then return false end
	node = node:lower():gsub("^%s+", ""):gsub("%s+$", "")
	want = want:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if node == want then return true end
	if node:find(want, 1, true) or want:find(node, 1, true) then return true end
	return false
end

local function onTaxi()
	if not (allowed() and NG:Get("autoFlight")) then return end
	local want = flyTarget()
	if not want or not (NumTaxiNodes and TaxiNodeName and TakeTaxiNode) then return end
	local hits = {}
	for i = 1, NumTaxiNodes() do
		local name = TaxiNodeName(i)
		if namesMatch(name, want) then hits[#hits + 1] = i end
	end
	if #hits == 1 then TakeTaxiNode(hits[1]) end
end

-- Innkeeper ----------------------------------------------------------------------------
local function bindNotice(name)
	name = (type(name) == "string" and name ~= "" and name)
		or (GetBindLocation and GetBindLocation())
		or nil
	if not (UIErrorsFrame and UIErrorsFrame.AddMessage) then return end
	if name and name ~= "" then
		UIErrorsFrame:AddMessage("Hearthstone set: " .. name, 1, 0.82, 0)
	else
		UIErrorsFrame:AddMessage("Hearthstone set", 1, 0.82, 0)
	end
end

local function onBinder(_, name)
	if not (allowed() and NG:Get("autoBind")) then return end
	-- Only when the current step is a hearth set, so we never change your bind by accident.
	if not currentIs("sethome") then return end
	if ConfirmBinder then ConfirmBinder() end
	if StaticPopup_Hide then StaticPopup_Hide("CONFIRM_BINDER") end
	bindNotice(name)
	if NG.Engine and NG.Engine.Schedule then
		NG.Engine.Schedule(true)
		C_Timer.After(0.6, function()
			if NG.Engine and NG.Engine.Schedule then NG.Engine.Schedule(true) end
		end)
	end
end

-- Share --------------------------------------------------------------------------------
local shareAt = 0
local function shareQuest(qid)
	if not (qid and QuestUtil and QuestUtil.ShareQuest) then return end
	if not (UnitInParty and UnitInParty("player")) then return end
	QuestUtil.ShareQuest(qid)
end

local function onAccepted(_, qid)
	if not (allowed() and NG:Get("autoShare")) then return end
	if not qid then return end
	-- Brief delay so the log has the new quest.
	C_Timer.After(0.4, function()
		if allowed() and NG:Get("autoShare") then shareQuest(qid) end
	end)
end

-- Auto-train (off by default) -----------------------------------------------------------
-- At a class trainer, buy every skill you can learn and afford, one per TRAINER_UPDATE,
-- with the same calls Forever's trainer window uses. Profession trainers are left alone.
local trainBuys = 0
local function onTrainer(ev)
	if ev == "TRAINER_SHOW" then trainBuys = 0 end
	if not (allowed() and NG:Get("autoTrain")) then return end
	if not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceCost and BuyTrainerService) then return end
	if IsTradeskillTrainer and IsTradeskillTrainer() then return end
	if trainBuys >= 60 then return end
	local money = GetMoney and GetMoney() or 0
	local keep = (NG:Get("autoTrainKeep") or 0) * 10000
	for i = 1, (GetNumTrainerServices() or 0) do
		local _, serviceType = GetTrainerServiceInfo(i)
		if serviceType == "available" then
			local cost, isProfession = GetTrainerServiceCost(i)
			cost = cost or 0
			if not isProfession and money - cost >= keep then
				trainBuys = trainBuys + 1
				BuyTrainerService(i)
				return -- the list changes; TRAINER_UPDATE brings us back for the next one
			end
		end
	end
end

NG:AddModule("Auto", function()
	NG:On("TRAINER_SHOW", onTrainer)
	NG:On("TRAINER_UPDATE", onTrainer)
	NG:On("QUEST_DETAIL", function() onDetail() end)
	NG:On("QUEST_PROGRESS", function() onProgress() end)
	NG:On("QUEST_COMPLETE", function() onComplete() end)
	NG:On("QUEST_GREETING", function() onGreeting() end)
	NG:On("GOSSIP_SHOW", function() onGossip() end)
	NG:On("LOOT_OPENED", function() onLoot() end)
	NG:On("TAXIMAP_OPENED", function() onTaxi() end)
	NG:On("CONFIRM_BINDER", onBinder)
	-- the game's own auto quest tracking, switched with this setting (only when you change it)
	NG:Watch({ "autoQuestWatch" }, function(_, on)
		if SetCVar then SetCVar("autoQuestWatch", on and "1" or "0") end
	end)
	NG:On("QUEST_ACCEPTED", function(ev, a, b)
		-- Some clients pass (questLogIndex, questID), others (questID).
		local qid = b or a
		if type(qid) == "number" then onAccepted(ev, qid) end
	end)
end)
