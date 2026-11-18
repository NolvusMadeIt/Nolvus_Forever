local ADDON, ns = ...
local L, LC = ns.L, ns.LC

local ipairs, pairs, type, tonumber = ipairs, pairs, type, tonumber
local concat = table.concat

local PartyChat = {}
ns.PartyChat = PartyChat

local READ_DELAY = 0.5
local SETTLE = 5
local BATCH = 3
local GAP = 1.5
local LOCK_RETRY = 2
local MAX_AGE = 120
local MAX_QUEUE = 5
local MAX_BYTES = 255
local ELLIPSIS = "\226\128\166"
PartyChat.MAX_BYTES = MAX_BYTES

local live = false
local logLive, lootLive = false, false
local state = {}
local batches = {}
local queue = {}
local lootSaid = {}
local settleUntil = 0
local readPending, pumpPending = false, false
local lastSentAt

local function grouped()
	return IsInGroup and IsInGroup() and not (IsInRaid and IsInRaid()) or false
end

local function chatType()
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	return "PARTY"
end

local function locked()
	local C = C_ChatInfo
	return C and C.InChatMessagingLockdown and C.InChatMessagingLockdown() and true or false
end

local function plain(s)
	return (s:gsub("[%[%]]", ""))
end

local function questLink(q)
	local C = ns.Compat
	local link = GetQuestLink and GetQuestLink(q)
	if type(link) == "string" and not C.IsSecret(link) and link ~= "" then return link end
	local title = C.GetQuestTitle(q) or (ns.Names and ns.Names.Quest and ns.Names.Quest(q))
		or (ns.QuestDB and ns.QuestDB.GetQuestTitle and ns.QuestDB.GetQuestTitle(q))
	if type(title) == "string" and not C.IsSecret(title) and title ~= "" then return plain(title) end
	return nil
end

local function cut(s, n)
	if #s <= n then return s end
	local i = n
	while i > 0 do
		local b = s:byte(i + 1)
		if b < 0x80 or b >= 0xC0 then break end
		i = i - 1
	end
	return s:sub(1, i)
end

local function marker() return L["{rt1} Nolvus Guides: "] end

function PartyChat.ObjectivesLine(link, texts)
	local frame = LC("party chat", "%s %s")
	local room = MAX_BYTES - #marker() - #frame:format(link, "")
	if room <= #ELLIPSIS or #texts == 0 then return nil end
	local sep = LC("party chat", ", ")
	for n = #texts, 1, -1 do
		local list = concat(texts, sep, 1, n)
		if n < #texts then list = list .. sep .. ELLIPSIS end
		if #list <= room then return frame:format(link, list) end
	end
	return frame:format(link, cut(texts[1], room - #ELLIPSIS) .. ELLIPSIS)
end

local function tellOnce()
	local db = ns.DB()
	if db.partyChatTold then return end
	db.partyChatTold = true
	ns.Print(L["Nolvus Guides told your party about your quest progress in chat (Options > Questing > Quests > Group to change this)."])
end

local function allHaveNolvus()
	local P = ns.Party
	return ns.Get("party.chatOnlyNeeded") and P and P.AllRunNolvus and P.AllRunNolvus() or false
end

local function pump()
	pumpPending = false
	local now = GetTime()
	while queue[1] and now - queue[1].at > MAX_AGE do table.remove(queue, 1) end
	if not queue[1] then return end
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not (live and send) or allHaveNolvus() then
		queue = {}
		return
	end
	local wait
	if locked() then
		wait = LOCK_RETRY
	elseif lastSentAt and now - lastSentAt < GAP then
		wait = GAP - (now - lastSentAt)
	end
	if not wait then
		local line = table.remove(queue, 1)
		send(line.text, chatType())
		lastSentAt = now
		tellOnce()
		if not queue[1] then return end
		wait = GAP
	end
	pumpPending = true
	ns.After(wait, pump)
end

local function say(text)
	if not text or #queue >= MAX_QUEUE then return end
	text = marker() .. text
	if #text > MAX_BYTES then return end
	queue[#queue + 1] = { text = text, at = GetTime() }
	if not pumpPending then pump() end
end

local function objectiveText(o)
	if ns.Compat.IsSecret(o.text) then return nil end
	local label = plain(ns.Compat.ObjectiveLabel(o.text))
	local counts = o.numFulfilled .. "/" .. o.numRequired
	if label == "" then return counts end
	return label .. " " .. counts
end

local function flushBatch(q, b)
	if batches[q] ~= b then return end
	batches[q] = nil
	if not logLive or #b == 0 then return end
	local link = questLink(q)
	if link then say(PartyChat.ObjectivesLine(link, b)) end
end

local function check(q, objs, quiet)
	local C = ns.Compat
	local ready = C.IsQuestReadyForTurnIn(q)
	local s = state[q]
	if not s then
		s = { done = {}, ready = ready }
		for i, o in ipairs(objs) do
			if o.finished then s.done[i] = true end
		end
		state[q] = s
		return
	end
	local newly = {}
	for i, o in ipairs(objs) do
		if o.finished and not s.done[i] then
			s.done[i] = true
			newly[#newly + 1] = o
		end
	end
	local nowReady = ready and not s.ready
	if nowReady then s.ready = true end
	if quiet or (not nowReady and #newly == 0) then return end
	if nowReady then
		batches[q] = nil
		local link = questLink(q)
		if link then say(L["%s is ready to turn in"]:format(link)) end
		return
	end
	local b = batches[q]
	if not b then
		b = {}
		batches[q] = b
		ns.After(BATCH, function() flushBatch(q, b) end)
	end
	for _, o in ipairs(newly) do
		local text = objectiveText(o)
		if text then b[#b + 1] = text end
	end
end

local function read()
	readPending = false
	if not logLive then return end
	local Q, C = C_QuestLog, ns.Compat
	if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then return end
	local quiet = GetTime() < settleUntil
	local seen = {}
	for i = 1, Q.GetNumQuestLogEntries() or 0 do
		local info = Q.GetInfo(i)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and q > 0 and not seen[q] then
			seen[q] = true
			local objs = C.GetQuestObjectives(q)
			if objs then check(q, objs, quiet) end
		end
	end
	for q in pairs(state) do
		if not seen[q] and not C.IsOnQuest(q) then
			state[q] = nil
			batches[q] = nil
		end
	end
end

local function onLog()
	if readPending then return end
	readPending = true
	ns.After(READ_DELAY, read)
end

local function settle()
	settleUntil = GetTime() + SETTLE
	onLog()
end

---------------------------------------------------------------------------
-- Loot that starts a quest
---------------------------------------------------------------------------

local lootPatterns
local function patterns()
	if lootPatterns then return lootPatterns end
	lootPatterns = {}
	for _, fmt in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF }) do
		if type(fmt) == "string" then
			local p = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
			p = p:gsub("%%%%s", "(.+)", 1):gsub("%%%%d", "%%d+")
			lootPatterns[#lootPatterns + 1] = "^" .. p .. "$"
		end
	end
	return lootPatterns
end

local function startedBy(id)
	local Q, C = ns.QuestDB, ns.Compat
	local list = Q and Q.StartedBy and Q.StartedBy(id)
	for _, q in ipairs(list or {}) do
		if not lootSaid[q] and not C.IsQuestCompleted(q) and not C.IsOnQuest(q) then return q end
	end
	return nil
end

local function onLoot(_, msg)
	local C = ns.Compat
	if not lootLive or type(msg) ~= "string" or C.IsSecret(msg) then return end
	local link
	for _, p in ipairs(patterns()) do
		link = msg:match(p)
		if link then break end
	end
	local id = link and tonumber(link:match("|Hitem:(%d+)"))
	local q = id and startedBy(id)
	if not q then return end
	lootSaid[q] = true
	C.RequestQuest(q)
	ns.After(READ_DELAY, function()
		if not lootLive then return end
		local ql = questLink(q)
		if ql then say(L["looted %s, which starts %s"]:format(link, ql)) end
	end)
end

---------------------------------------------------------------------------
-- Listening
---------------------------------------------------------------------------

local function apply()
	local chat, loot = ns.Get("party.chat") and true or false, ns.Get("party.chatLoot") and true or false
	local enabled = chat or loot
	if enabled then
		ns.RegisterEvent("GROUP_ROSTER_UPDATE", apply)
		ns.RegisterEvent("GROUP_LEFT", apply)
	else
		ns.UnregisterEvent("GROUP_ROSTER_UPDATE", apply)
		ns.UnregisterEvent("GROUP_LEFT", apply)
	end
	local on = enabled and grouped()
	live = on
	if not on then queue = {} end
	local wantLog, wantLoot = on and chat, on and loot
	if wantLog ~= logLive then
		logLive = wantLog
		if wantLog then
			ns.RegisterEvent("QUEST_LOG_UPDATE", onLog)
			ns.RegisterEvent("PLAYER_ENTERING_WORLD", settle)
			settle()
		else
			ns.UnregisterEvent("QUEST_LOG_UPDATE", onLog)
			ns.UnregisterEvent("PLAYER_ENTERING_WORLD", settle)
			state, batches = {}, {}
		end
	end
	if wantLoot ~= lootLive then
		lootLive = wantLoot
		if wantLoot then
			ns.RegisterEvent("CHAT_MSG_LOOT", onLoot)
		else
			ns.UnregisterEvent("CHAT_MSG_LOOT", onLoot)
		end
	end
end

local TOKENS = { "{rt1}", "{звезда}" }
PartyChat.ICON = "|TInterface\\AddOns\\" .. ADDON .. "\\Media\\UI\\logo:0|t"

function PartyChat.MarkerToken(msg)
	if type(msg) ~= "string" or ns.Compat.IsSecret(msg) then return nil end
	for _, t in ipairs(TOKENS) do
		if msg:sub(1, #t) == t and msg:find("^ Nolvus Guides ?: ", #t + 1) then return #t end
	end
	return nil
end

local function filter(_, _, msg, author, ...)
	local n = PartyChat.MarkerToken(msg)
	if not n then return false end
	if ns.Compat.SenderIsMe(author) then
		if not ns.Get("party.chatEcho") then return true end
	elseif ns.Get("party.chatHideOthers") then
		return true
	end
	return false, PartyChat.ICON .. msg:sub(n + 1), author, ...
end

local FILTERED = { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" }
local filtering = false
local function addFilter()
	local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if filtering or not add then return end
	filtering = true
	for _, ev in ipairs(FILTERED) do add(ev, filter) end
end

ns.OnLogin(function()
	addFilter()
	apply()
end)
ns.On("SETTING_CHANGED", function(path)
	if type(path) == "string" and (path == "" or path == "party" or path:find("^party%.chat")) and ns.IsLoggedIn() then
		apply()
	end
end)
