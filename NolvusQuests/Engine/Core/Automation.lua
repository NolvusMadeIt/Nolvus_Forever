






































local ADDON, ns = (...), NolvusQuests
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



local function automationPaused()
	return ns.PauseHides("automation")
end

local function canAccept()
	return ns.Get("behavior.autoAccept") and not suppressed() and not automationPaused()
end

local function canTurnIn()
	return ns.Get("behavior.autoTurnin") and not suppressed() and not automationPaused()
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






local function noteLeft(kind, list)
	if #list == 0 then return end
	local npc = tostring(ns.Compat.GetNpcID("npc"))
	for _, q in ipairs(list) do
		local why
		if not ns.Get("behavior.autoAccept") then
			why = "auto-accept off"
		elseif suppressed() then
			why = "Shift held"
		elseif automationPaused() then
			why = "paused"
		else
			why = ns.Engine.AcceptRefusal(q) or "wanted"
		end
		ns.Debug(("auto-accept left %s (%s %s): %s"):format(tostring(q), kind, npc, why))
	end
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
	return ns.Get("behavior.closeSkipped") and not suppressed() and not automationPaused() and not ns.Compat.InCombat()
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











local escortTold = {}
local function groupEscort(q)
	if not (IsInGroup and IsInGroup() and ns.Engine.EscortQuest and ns.Engine.EscortQuest(q)) then return false end
	ns.Debug(("auto-accept left %s (detail): an escort, in a group"):format(tostring(q)))
	if not escortTold[q] then
		escortTold[q] = true
		local title = GetTitleText and GetTitleText()
		ns.Print(L["%s is an escort: it starts as soon as it is taken. Accept it yourself when your group is ready."]:format(ns.Quoted(title ~= "" and title or tostring(q))))
	end
	return true
end

local function onDetail()
	local q = questID()
	if not (canAccept() and wantsAccept(q)) then
		noteLeft("detail", { q or 0 })
		return false
	end
	if ns.Closes.HoldsOffer() then
		ns.Debug(("auto-accept left %s (detail): closes another quest for good"):format(tostring(q)))
		return false
	end
	if QuestFlagsPVP and QuestFlagsPVP() then
		ns.Debug(("auto-accept left %s (detail): needs the PvP confirmation"):format(tostring(q)))
		return false
	end
	if groupEscort(q) then return false end
	noteActed()


	local later, named
	if ns.Engine.LaterAcceptGuide then later, named = ns.Engine.LaterAcceptGuide(q) end
	if QuestGetAutoAccept and QuestGetAutoAccept() then
		if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
	elseif AcceptQuest then
		AcceptQuest()
	end
	if later then
		local title = GetTitleText and GetTitleText()
		if not title or title == "" then title = named or tostring(q) end
		ns.Print(L["Took %s now for %s, later on your route: this saves a trip back."]:format(ns.Quoted(title), later.title or later.id))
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
		ns.Notice(L["Choose a reward to finish the turn-in."])
		return
	end
	local money = GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
	if money and money > 0 then return end
	noteActed()
	if GetQuestReward then GetQuestReward(choices == 1 and 1 or 0) end
end


local function greetingOffers()
	local list = {}
	if not GetAvailableQuestInfo then return list end
	for i = 1, GetNumAvailableQuests and GetNumAvailableQuests() or 0 do list[i] = select(5, GetAvailableQuestInfo(i)) or 0 end
	return list
end






local function availablePick(n, idAt, accept, turnin)
	if accept then
		for i = 1, n do
			if wantsAccept(idAt(i)) then return i end
		end
	end
	if turnin then
		for i = 1, n do
			if wantsDirect(idAt(i)) then return i end
		end
	end
	return nil
end



local function onGreeting()
	local turnin, accept = canTurnIn(), canAccept()
	if not (turnin or accept) then
		noteLeft("greeting", greetingOffers())
		return false
	end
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
		local i = availablePick(numAvailable, function(k) return (select(5, GetAvailableQuestInfo(k))) end, accept, turnin)
		if i then
			SelectAvailableQuest(i)
			return true
		end
	end
	noteLeft("greeting", greetingOffers())
	return false
end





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
	local available = G.GetAvailableQuests and G.GetAvailableQuests() or {}
	if (accept or turnin) and G.SelectAvailableQuest then
		local i = availablePick(#available, function(k) return available[k].questID end, accept, turnin)
		if i then
			G.SelectAvailableQuest(available[i].questID)
			return true
		end
	end
	local ids = {}
	for i, info in ipairs(available) do ids[i] = info.questID or 0 end
	noteLeft("gossip", ids)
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
