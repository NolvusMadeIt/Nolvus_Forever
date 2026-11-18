local ADDON, ns = ...

local L = ns.L

local Automation = {}
ns.Automation = Automation

local function suppressed()
	return ns.Compat.IsShiftKeyDown()
end

local SPOKEN_DELAY = 0.2

function Automation.Delay()
	if not ns.Get("behavior.spokenDelay") or not ns.Compat.AddOnPresent("Spoken_Quests") then return nil end
	return SPOKEN_DELAY
end

local function canAccept()
	return ns.Get("behavior.autoAccept") and not suppressed()
end

local function canTurnIn()
	return ns.Get("behavior.autoTurnin") and not suppressed()
end

local function wantsAccept(q)
	return q and q ~= 0 and ns.Engine.WantsQuest("accept", q)
end

local function wantsDirect(q)
	return q and q ~= 0 and ns.Engine.WantsQuest("direct", q)
end

local function wantsTurnIn(q)
	if not (q and q ~= 0) then return false end
	if ns.Compat.IsOnQuest(q) then return ns.Engine.WantsQuest("turnin", q) end
	return wantsDirect(q)
end

local function questID()
	return GetQuestID and GetQuestID() or nil
end

local FOLLOW = 2
local acted

local function noteActed()
	local npc = ns.Compat.GetNpcID("npc")
	acted = npc and { npc = npc, at = GetTime() } or nil
end

local function gameFollowUp()
	local a = acted
	acted = nil
	if not a then return false end
	return a.npc == ns.Compat.GetNpcID("npc") and GetTime() - a.at <= FOLLOW
end

local function guideTakes(q)
	if not (q and q ~= 0) then return false end
	local C, E = ns.Compat, ns.Engine
	if C.IsOnQuest(q) then return E.WantsQuest("turnin", q) end
	if E.WantsQuest("direct", q) then return true end
	return E.WantsQuest("accept", q) and not C.IsQuestCompleted(q)
end

local function anyTaken(list, key)
	for i = 1, #list do
		if guideTakes(list[i][key or "questID"]) then return true end
	end
	return false
end

local function mayClose()
	return ns.Get("behavior.closeSkipped") and not suppressed() and not ns.Compat.InCombat()
end

local function closeSkipped(kind)
	if not mayClose() then return end
	if kind == "detail" then
		local q = questID()
		if not (q and q ~= 0) or guideTakes(q) then return end
	elseif kind == "greeting" then
		local list = {}
		for i = 1, GetNumActiveQuests and GetNumActiveQuests() or 0 do list[#list + 1] = { questID = GetActiveQuestID(i) } end
		for i = 1, GetNumAvailableQuests and GetNumAvailableQuests() or 0 do
			list[#list + 1] = { questID = select(5, GetAvailableQuestInfo(i)) }
		end
		if anyTaken(list) then return end
	else
		local G = C_GossipInfo
		if not (G and G.CloseGossip and G.GetOptions) then return end
		if #(G.GetOptions() or {}) > 0 then return end
		if anyTaken(G.GetActiveQuests and G.GetActiveQuests() or {}) then return end
		if anyTaken(G.GetAvailableQuests and G.GetAvailableQuests() or {}) then return end
		G.CloseGossip()
		return
	end
	if CloseQuest then CloseQuest() end
end

---------------------------------------------------------------------------
-- Quest frame
---------------------------------------------------------------------------

local function onDetail()
	if not canAccept() then return false end
	local q = questID()
	if not wantsAccept(q) then return false end
	if ns.Closes.HoldsOffer() then return false end
	if QuestFlagsPVP and QuestFlagsPVP() then return false end
	noteActed()
	if QuestGetAutoAccept and QuestGetAutoAccept() then
		if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
	elseif AcceptQuest then
		AcceptQuest()
	end
	return true
end

local function onProgress()
	if not canTurnIn() then return end
	local q = questID()
	if not wantsTurnIn(q) then return end
	if IsQuestCompletable and IsQuestCompletable() and CompleteQuest then CompleteQuest() end
end

local function onComplete()
	if not canTurnIn() then return end
	local q = questID()
	if not wantsTurnIn(q) then return end
	local choices = GetNumQuestChoices and GetNumQuestChoices() or 0
	if choices > 1 then
		ns.Print(L["Choose a reward to finish the turn-in."])
		return
	end
	local money = GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
	if money and money > 0 then return end
	noteActed()
	if GetQuestReward then GetQuestReward(choices == 1 and 1 or 0) end
end

local function onGreeting()
	local turnin, accept = canTurnIn(), canAccept()
	if not (turnin or accept) then return false end
	local numActive = GetNumActiveQuests and GetNumActiveQuests() or 0
	if turnin and GetActiveTitle and GetActiveQuestID and SelectActiveQuest then
		for i = 1, numActive do
			local _, isComplete = GetActiveTitle(i)
			if isComplete and wantsTurnIn(GetActiveQuestID(i)) then
				SelectActiveQuest(i)
				return true
			end
		end
	end
	local numAvailable = GetNumAvailableQuests and GetNumAvailableQuests() or 0
	if (accept or turnin) and GetAvailableQuestInfo and SelectAvailableQuest then
		for i = 1, numAvailable do
			local q = select(5, GetAvailableQuestInfo(i))
			if (accept and wantsAccept(q)) or (turnin and wantsDirect(q)) then
				SelectAvailableQuest(i)
				return true
			end
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Gossip
---------------------------------------------------------------------------

local function onGossip()
	local G = C_GossipInfo
	if not G then return false end
	local turnin, accept = canTurnIn(), canAccept()
	if turnin and G.GetActiveQuests and G.SelectActiveQuest then
		local active = G.GetActiveQuests() or {}
		for i = 1, #active do
			local info = active[i]
			if info.isComplete and wantsTurnIn(info.questID) then
				G.SelectActiveQuest(info.questID)
				return true
			end
		end
	end
	if (accept or turnin) and G.GetAvailableQuests and G.SelectAvailableQuest then
		local available = G.GetAvailableQuests() or {}
		for i = 1, #available do
			local info = available[i]
			if (accept and wantsAccept(info.questID)) or (turnin and wantsDirect(info.questID)) then
				G.SelectAvailableQuest(info.questID)
				return true
			end
		end
	end
	return false
end

Automation.OnQuestDetail = onDetail
Automation.OnQuestProgress = onProgress
Automation.OnQuestComplete = onComplete
Automation.OnQuestGreeting = onGreeting
Automation.OnGossipShow = onGossip

local windows = 0

local waits = 0
local waitIsGossip = false

local function follow(handler, kind)
	return function()
		windows = windows + 1
		waits = waits + 1
		local after = gameFollowUp()
		local function act()
			if handler() or not (after and kind) then return end
			local mine = windows
			local function close() if windows == mine then closeSkipped(kind) end end
			if C_Timer and C_Timer.After then ns.After(0, close) else close() end
		end
		local delay = Automation.Delay()
		if not delay then return act() end
		local mine = waits
		waitIsGossip = kind == "gossip"
		ns.After(delay, function() if waits == mine then act() end end)
	end
end

local function questClosed()
	windows = windows + 1
	if not waitIsGossip then waits = waits + 1 end
end

local function gossipClosed()
	windows = windows + 1
	if waitIsGossip then waits = waits + 1 end
end

ns.RegisterEvent("QUEST_DETAIL", follow(onDetail, "detail"))
ns.RegisterEvent("QUEST_PROGRESS", follow(onProgress))
ns.RegisterEvent("QUEST_COMPLETE", follow(onComplete))
ns.RegisterEvent("QUEST_GREETING", follow(onGreeting, "greeting"))
ns.RegisterEvent("GOSSIP_SHOW", follow(onGossip, "gossip"))
ns.RegisterEvent("QUEST_FINISHED", questClosed)
ns.RegisterEvent("GOSSIP_CLOSED", gossipClosed)
