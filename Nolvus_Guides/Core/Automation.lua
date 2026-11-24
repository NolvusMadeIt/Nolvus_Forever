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

-- Auto Accept / Auto Turn-In (FlareUI's Tweaks.lua §13b, MIT): every quest, not only the guide's.
-- Shift holds both back. Repeatable, daily and grey quests are never touched; a choice of rewards, a
-- gold cost, battleground marks and a PvP quest's confirmation wait for you. Off in the Gamepad UI.
local function canAccept()
	return ns.Get("behavior.autoAccept") and not suppressed() and not (ns.GamepadUI and ns.GamepadUI())
end

local function canTurnIn()
	return ns.Get("behavior.autoTurnin") and not suppressed() and not (ns.GamepadUI and ns.GamepadUI())
end

local function repeatable(q, rep, frequency)
	return rep or (frequency and frequency > 0) or (C_QuestLog.IsRepeatableQuest and C_QuestLog.IsRepeatableQuest(q))
end

local function wantsAccept(q, rep, frequency, trivial)
	return q and q ~= 0 and not trivial and not repeatable(q, rep, frequency)
		and not (C_QuestLog.IsQuestTrivial and C_QuestLog.IsQuestTrivial(q)) and true or false
end
Automation.WantsAccept = wantsAccept

local MARKS = { [20558] = true, [20559] = true, [20560] = true }
local function takesMarks()
	for i = 1, GetNumQuestItems() do
		local link = GetQuestItemLink("required", i)
		local itemID = link and C_Item.GetItemInfoInstant(link)
		if itemID and MARKS[itemID] then return true end
	end
	return false
end

local function canHandIn()
	local cost = GetQuestMoneyToGet()
	return not C_QuestLog.IsRepeatableQuest(GetQuestID()) and not (cost and cost > 0)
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

local function onDetail(questStartItemID)
	if not canAccept() then return false end
	if (questStartItemID and questStartItemID ~= 0) or (QuestIsFromAdventureMap and QuestIsFromAdventureMap()) then return false end
	local q = questID()
	if (QuestFlagsPVP and QuestFlagsPVP()) or not wantsAccept(q) then return false end
	if ns.Closes.HoldsOffer() then return false end
	noteActed()
	if QuestGetAutoAccept and QuestGetAutoAccept() then
		if not (QuestIsFromAreaTrigger and QuestIsFromAreaTrigger()) then AcknowledgeAutoAcceptQuest() end
	else
		AcceptQuest()
	end
	return true
end

local function onProgress()
	if canTurnIn() and IsQuestCompletable() and canHandIn() and not takesMarks() then CompleteQuest() end
end

local function onComplete()
	if not (canTurnIn() and canHandIn()) then return end
	local choices = GetNumQuestChoices()
	if choices <= 1 then
		noteActed()
		GetQuestReward(choices)
	end
end

local function onGreeting()
	if canTurnIn() then
		for i = 1, GetNumActiveQuests() do
			local _, isComplete = GetActiveTitle(i)
			if isComplete and not C_QuestLog.IsRepeatableQuest(GetActiveQuestID(i)) then
				SelectActiveQuest(i)
				return true
			end
		end
	end
	if canAccept() then
		for i = 1, GetNumAvailableQuests() do
			local trivial, frequency, rep, _, q = GetAvailableQuestInfo(i)
			if wantsAccept(q, rep, frequency, trivial) then
				SelectAvailableQuest(i)
				return true
			end
		end
	end
	return false
end

local function onGossip()
	local G = C_GossipInfo
	if not G then return false end
	if canTurnIn() then
		for _, quest in ipairs(G.GetActiveQuests() or {}) do
			if quest.isComplete and not repeatable(quest.questID, quest.repeatable, quest.frequency) then
				G.SelectActiveQuest(quest.questID)
				return true
			end
		end
	end
	if canAccept() then
		for _, quest in ipairs(G.GetAvailableQuests() or {}) do
			if not quest.isIgnored and wantsAccept(quest.questID, quest.repeatable, quest.frequency, quest.isTrivial) then
				G.SelectAvailableQuest(quest.questID)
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
	return function(_, arg)
		windows = windows + 1
		waits = waits + 1
		local function act() handler(arg) end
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
