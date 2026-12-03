





local ADDON, ns = (...), NolvusQuests
local Compat = {}
ns.Compat = Compat


ns.MapFrames = ns.MapFrames or { era = {} }

local type, tonumber = type, tonumber



local scratch
local function vec(x, y)
	if not scratch then
		scratch = CreateVector2D and CreateVector2D(0, 0) or {}
	end
	scratch.x, scratch.y = x, y
	return scratch
end

local function xyOf(v)
	if not v then return nil end
	if v.GetXY then return v:GetXY() end
	return v.x, v.y
end









local function isSecret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end
Compat.IsSecret = isSecret

local function readable(v)
	if isSecret(v) then return nil end
	return v
end
Compat.Readable = readable


function Compat.Now()
	if GetServerTime then return GetServerTime() end
	return time and time() or 0
end




function Compat.GetPlayerFaction()
	local faction = readable(UnitFactionGroup and UnitFactionGroup("player"))
	if faction == "Alliance" or faction == "Horde" then return faction end
	return nil
end


function Compat.GetPlayerLevel()
	local level = readable(UnitLevel and UnitLevel("player"))
	if type(level) == "number" and level >= 1 and level < math.huge and level == math.floor(level) then return level end
end








local function realmText(fn)
	local v = fn and readable(fn())
	if type(v) == "string" and v ~= "" then return v end
	return nil
end

function Compat.RealmName() return realmText(GetRealmName) end
function Compat.NormalizedRealmName() return realmText(GetNormalizedRealmName) end

function Compat.GetPlayerInfo()
	local _, race = UnitRace("player")
	local _, class = UnitClass("player")
	local faction = Compat.GetPlayerFaction() or "Neutral"
	return {
		name = readable(UnitName("player")),
		realm = Compat.RealmName(),
		guid = readable(UnitGUID and UnitGUID("player")),
		level = Compat.GetPlayerLevel() or 1,
		xp = readable(UnitXP and UnitXP("player")) or 0,
		xpMax = readable(UnitXPMax and UnitXPMax("player")) or 0,
		race = readable(race),
		class = readable(class),
		faction = faction,
	}
end












local function surnameSeparator()
	local c = Constants and Constants.CharacterNameSeparatorConsts
	local sep = c and c.CHARACTERNAME_SURNAME_SEPARATOR
	return type(sep) == "string" and sep ~= "" and sep or " "
end

local function surnames()
	for _, fn in ipairs({ UnitNameUnmodified or false, UnitName or false }) do
		if fn then
			local name, second = fn("player")
			name, second = readable(name), readable(second)
			if type(second) == "string" and second ~= "" then return true end
			if type(name) == "string" and name:find(surnameSeparator(), 1, true) then return true end
		end
	end
	return false
end






function Compat.UnitFullName(unit)
	if not UnitName then return nil end
	local name, second = UnitName(unit)
	if isSecret(name) or isSecret(second) then return false end
	if type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return nil end
	local sep = surnameSeparator()

	local first = name:find(sep, 1, true) and name:sub(1, name:find(sep, 1, true) - 1)
	if first and first ~= "" then return name, first end
	if type(second) ~= "string" or second == "" then return name, name end
	if surnames() then return name .. sep .. second, name end
	return name .. "-" .. second:gsub("[%s%-]", ""), name
end



function Compat.SenderName(sender)
	if type(sender) ~= "string" or isSecret(sender) or sender == "" then return nil end
	local name = Ambiguate and Ambiguate(sender, "none") or sender
	if type(name) ~= "string" or isSecret(name) then return nil end
	if surnames() then name = name:match("^([^%-]+)") or name end
	return name
end




function Compat.SenderIsUnit(sender, unit)
	if type(sender) ~= "string" or isSecret(sender) or not UnitIsUnit then return false end
	local name = Ambiguate and Ambiguate(sender, "none") or sender
	if type(name) ~= "string" or isSecret(name) then return false end
	local ok, same = pcall(UnitIsUnit, name, unit)
	if not ok or isSecret(same) then return false end
	return same and true or false
end


function Compat.SenderIsMe(sender)
	local name = Compat.SenderName(sender)
	if name ~= nil and name == Compat.UnitFullName("player") then return true end
	return Compat.SenderIsUnit(sender, "player")
end

function Compat.GetPlayerFacing()
	return GetPlayerFacing and GetPlayerFacing() or nil
end

function Compat.GetZoneText()
	local zone = GetZoneText and GetZoneText() or (GetRealZoneText and GetRealZoneText())
	local sub = GetSubZoneText and GetSubZoneText() or nil
	if zone == "" then zone = nil end
	if sub == "" then sub = nil end
	return zone, sub
end

function Compat.GetBindLocation()
	local loc = GetBindLocation and GetBindLocation() or nil
	if loc == "" then return nil end
	return loc
end


function Compat.GetMoney()
	return readable(GetMoney and GetMoney()) or 0
end



function Compat.CanMerchantRepair()
	return readable(CanMerchantRepair and CanMerchantRepair()) and true or false
end

function Compat.IsOnTaxi()
	return readable(UnitOnTaxi and UnitOnTaxi("player")) and true or false
end













local FIXED_STEP, FIXED_COUNT = 5, 40
local heightMode
local hInstance, hX, hY, hZ, hSame = nil, nil, nil, nil, 0


local function onFoot()
	if IsSwimming then
		local ok, swimming = pcall(IsSwimming)
		if not ok or isSecret(swimming) or swimming then return false end
	end
	if GetUnitSpeed then
		local ok, speed = pcall(GetUnitSpeed, "player")
		if not ok or isSecret(speed) or (type(speed) == "number" and speed <= 0) then return false end
	end
	return true
end


local function usableHeight(x, y, z, instance)
	if type(z) ~= "number" then heightMode = "none"; return nil end
	if z == 0 then heightMode = "zero"; return nil end
	if hInstance ~= instance or hX == nil then
		hInstance, hX, hY, hZ, hSame = instance, x, y, z, 0
	elseif z ~= hZ then
		hX, hY, hZ, hSame = x, y, z, 0
	elseif (x - hX) * (x - hX) + (y - hY) * (y - hY) >= FIXED_STEP * FIXED_STEP then
		hX, hY = x, y
		if onFoot() then hSame = hSame + 1 end
	end
	if hSame >= FIXED_COUNT then heightMode = "fixed"; return nil end
	heightMode = "real"
	return z
end





function Compat.GetPlayerUnitPosition()
	if not UnitPosition then return nil end
	local ok, x, y, z, instance = pcall(UnitPosition, "player")
	if not ok then return nil end
	x, y, z, instance = readable(x), readable(y), readable(z), readable(instance)
	if type(x) ~= "number" or type(y) ~= "number" or instance == nil then return nil end
	return x, y, usableHeight(x, y, z, instance), instance
end



function Compat.PlayerHeight()
	return heightMode
end




function Compat.GetRunSpeed()
	if not GetUnitSpeed then return nil end
	local ok, _, run = pcall(GetUnitSpeed, "player")
	if not ok then return nil end
	run = readable(run)
	return type(run) == "number" and run or nil
end



function Compat.GetSpellCooldown(spellID)
	local start, duration
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
		if ok and type(info) == "table" then start, duration = info.startTime, info.duration end
	elseif GetSpellCooldown then
		local ok, s, d = pcall(GetSpellCooldown, spellID)
		if ok then start, duration = s, d end
	end
	start, duration = readable(start), readable(duration)
	if type(start) ~= "number" or type(duration) ~= "number" then return 0, 0 end
	return start, duration
end



function Compat.GetSpellBaseCooldown(spellID)
	local fn = GetSpellBaseCooldown
	if not fn then return nil end
	local ok, ms = pcall(fn, spellID)
	ms = ok and readable(ms) or nil
	if type(ms) == "number" and ms > 0 then return ms / 1000 end
	return nil
end



function Compat.GetItemBaseCooldown(itemID)
	local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
	if not fn then return nil end
	local ok, _, spellID = pcall(fn, itemID)
	if ok and type(spellID) == "number" then return Compat.GetSpellBaseCooldown(spellID) end
	return nil
end


function Compat.GetItemCooldown(itemID)
	local fn = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not fn then return 0, 0 end
	local ok, start, duration = pcall(fn, itemID)
	if not ok then return 0, 0 end
	start, duration = readable(start), readable(duration)
	if type(start) ~= "number" or type(duration) ~= "number" then return 0, 0 end
	return start, duration
end

function Compat.InCombat()
	if InCombatLockdown and InCombatLockdown() then return true end
	return readable(UnitAffectingCombat and UnitAffectingCombat("player")) and true or false
end


function Compat.IsInInstance()
	if not IsInInstance then return false end
	local inside, kind = IsInInstance()
	if not inside then return false end
	return true, kind
end




function Compat.GetInstanceMapID()
	if not (Compat.IsInInstance() and GetInstanceInfo) then return nil end
	local id = readable((select(8, GetInstanceInfo())))
	return type(id) == "number" and id or nil
end




function Compat.IsIndoors()
	if not IsIndoors then return nil end
	local ok, inside = pcall(IsIndoors)
	if not ok or (inside ~= nil and readable(inside) == nil) then return nil end
	return inside and true or false
end



function Compat.IsSwimming()
	if not IsSwimming then return nil end
	local ok, swimming = pcall(IsSwimming)
	if not ok or (swimming ~= nil and readable(swimming) == nil) then return nil end
	return swimming and true or false
end

function Compat.IsShiftKeyDown()
	return IsShiftKeyDown and IsShiftKeyDown() and true or false
end



function Compat.GetNpcID(unit)
	local guid = UnitGUID and UnitGUID(unit or "npc")
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return nil end
	local kind, _, _, _, _, id = strsplit("-", guid)
	if kind == "Creature" or kind == "Vehicle" or kind == "GameObject" then
		return tonumber(id)
	end
	return nil
end


function Compat.GetCurrentTaxiNode()
	if NumTaxiNodes and TaxiNodeGetType and TaxiNodeName then
		for i = 1, NumTaxiNodes() or 0 do
			if TaxiNodeGetType(i) == "CURRENT" then return TaxiNodeName(i) end
		end
	end
	return nil
end




function Compat.AddOnPresent(name)
	local A = C_AddOns
	if not A then return false end
	if A.IsAddOnLoaded and A.IsAddOnLoaded(name) then return true end
	if not (A.DoesAddOnExist and A.GetAddOnInfo) or not A.DoesAddOnExist(name) then return false end
	return select(4, A.GetAddOnInfo(name)) and true or false
end









function Compat.TalentConfigs()
	local out, group, groupConfig, activeConfig = {}, nil, nil, nil
	local S = C_SpecializationInfo
	if S and S.GetActiveSpecGroup and S.GetCombatConfigIDForSpecGroup then
		local ok, g = pcall(S.GetActiveSpecGroup)
		g = ok and readable(g) or nil
		if type(g) == "number" then
			group = g
			local ok2, c = pcall(S.GetCombatConfigIDForSpecGroup, g)
			c = ok2 and readable(c) or nil
			if type(c) == "number" then groupConfig, out[1] = c, c end
		end
	end
	local CT = C_ClassTalents
	if CT and CT.GetActiveConfigID then
		local ok, c = pcall(CT.GetActiveConfigID)
		c = ok and readable(c) or nil
		if type(c) == "number" then
			activeConfig = c
			if c ~= groupConfig then out[#out + 1] = c end
		end
	end
	return out, group, groupConfig, activeConfig
end





function Compat.IsQuestCompleted(questID)
	if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
		return C_QuestLog.IsQuestFlaggedCompleted(questID) and true or false
	end
	return false
end

function Compat.IsOnQuest(questID)
	if C_QuestLog and C_QuestLog.IsOnQuest then
		return C_QuestLog.IsOnQuest(questID) and true or false
	end
	return false
end









local COUNTED = { item = true, monster = true }
function Compat.IsQuestReadyForTurnIn(questID)
	if not (C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID)) then return false end
	if not ((C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(questID))
		or (C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID))) then return false end
	local objs = Compat.GetQuestObjectives(questID)
	for i = 1, objs and #objs or 0 do
		local o = objs[i]
		if COUNTED[o.type] and not o.finished and o.numFulfilled < o.numRequired then return false end
	end
	return true
end




function Compat.IsQuestFailed(questID)
	local QL = C_QuestLog
	if not (QL and QL.IsFailed and QL.IsOnQuest and QL.IsOnQuest(questID)) then return false end
	return QL.IsFailed(questID) and true or false
end






local PLACEHOLDER_TAGS = { "[DNT]", "(DNT)", "[PH]", "(DND)", "<UNUSED>", "<TEST>", "Credit Marker", "Kill Credit" }
function Compat.Placeholder(name)
	if type(name) ~= "string" then return false end
	local s = name:match("^%s*(.-)%s*$")
	if s == "Credit" or s:sub(1, 8) == "Trigger " or s:sub(1, 8) == "DND FLAG" then return true end
	for i = 1, #PLACEHOLDER_TAGS do
		if s:find(PLACEHOLDER_TAGS[i], 1, true) then return true end
	end
	return false
end






local objMemo, objAt, objMoment = {}, nil, nil



local placeholderOf, placeholderN, PLACEHOLDER_KEEP = {}, 0, 512
local function placeholderText(text)
	local hit = placeholderOf[text]
	if hit == nil then
		hit = Compat.Placeholder(Compat.ObjectiveLabel(text))
		if placeholderN >= PLACEHOLDER_KEEP then placeholderOf, placeholderN = {}, 0 end
		placeholderOf[text], placeholderN = hit, placeholderN + 1
	end
	return hit
end
function Compat.GetQuestObjectives(questID)
	if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return nil end
	local now, moment = GetTime and GetTime(), ns.Moment and ns.Moment()
	local memo = now ~= nil and moment ~= nil and questID ~= nil
	if memo then
		if now ~= objAt or moment ~= objMoment then
			for q in pairs(objMemo) do objMemo[q] = nil end
			objAt, objMoment = now, moment
		end
		local hit = objMemo[questID]
		if hit ~= nil then return hit or nil end
		objMemo[questID] = false
	end
	local raw = C_QuestLog.GetQuestObjectives(questID)
	if type(raw) ~= "table" or #raw == 0 then return nil end
	local out = {}
	for i = 1, #raw do
		local o = raw[i]
		local finished = o.finished and true or false
		local req = tonumber(o.numRequired) or 0
		local cur = tonumber(o.numFulfilled) or 0
		if req <= 0 then

			req, cur = 1, finished and 1 or 0
		elseif cur >= req and not finished then


			cur = req - 1
		end
		local text = o.text or ""
		if placeholderText(text) then text = "" end
		out[i] = { text = text, type = o.type or "", finished = finished, numFulfilled = cur, numRequired = req }
	end
	if memo then objMemo[questID] = out end
	return out
end









function Compat.ObjectiveLabel(text)
	if type(text) ~= "string" then return "" end
	local s = text:gsub("|4[^|;]*;", ""):gsub("\194\160", " ")
	s = s:gsub("^%s*%d+%s*/%s*%d+%s+", ""):gsub("%s*:%s*%d+%s*/%s*%d+%s*$", "")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "slain" then return "" end
	return (s:gsub("%s+slain$", ""))
end

function Compat.GetQuestTitle(questID)
	if C_QuestLog and C_QuestLog.GetTitleForQuestID then
		local t = C_QuestLog.GetTitleForQuestID(questID)
		if t and t ~= "" then return t end
	end
	return nil
end




function Compat.GetLogQuests(only)
	local out, QL = {}, C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return out end
	if only then
		local quest = next(only)
		if not quest then return out end
		if QL.GetLogIndexForQuestID and not next(only, quest) then
			local i = readable(QL.GetLogIndexForQuestID(quest))
			if type(i) == "number" and i > 0 then
				local info = QL.GetInfo(i)
				if info and readable(info.questID) == quest then
					if not info.isHeader and not info.isHidden then out[1] = quest end
					return out
				end
			elseif QL.IsOnQuest and not Compat.IsOnQuest(quest) then
				return out
			end
		end
	end
	for i = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(i)
		local q = info and not info.isHeader and not info.isHidden and Compat.Readable(info.questID)
		if type(q) == "number" and q > 0 and (not only or only[q]) then out[#out + 1] = q end
	end
	return out
end










local logTimer
function Compat.QuestTimerRunning()
	if GetQuestTimers and GetQuestTimers() then return true end
	if logTimer ~= nil then return logTimer end
	local QL = C_QuestLog
	if not (QL and QL.GetTimeAllowed and QL.GetNumQuestLogEntries and QL.GetInfo) then return false end
	logTimer = false
	for i = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(i)
		local q = info and not info.isHeader and info.questID
		if type(q) == "number" and q > 0 then
			local ok, total = pcall(QL.GetTimeAllowed, q)
			if ok and type(total) == "number" and total > 0 and not Compat.IsQuestReadyForTurnIn(q)
				and not (QL.IsFailed and QL.IsFailed(q)) then
				logTimer = true
				break
			end
		end
	end
	return logTimer
end
if ns.RegisterEvent then
	local function logChanged() logTimer = nil end
	for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "UNIT_QUEST_LOG_CHANGED", "PLAYER_ENTERING_WORLD" }) do
		ns.RegisterEvent(event, logChanged)
	end
end








function Compat.QuestTimers(out)
	out = out or {}
	for q in pairs(out) do out[q] = nil end
	local QL = C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return out end
	if GetQuestTimers and GetQuestIndexForTimer then
		for i = 1, select("#", GetQuestTimers()) do
			local left = select(i, GetQuestTimers())
			local index = GetQuestIndexForTimer(i)
			local info = index and QL.GetInfo(index)
			local q = info and info.questID
			if type(q) == "number" and q > 0 and type(left) == "number" then out[q] = left > 0 and left or 0 end
		end
	end
	if QL.GetTimeAllowed then
		for i = 1, QL.GetNumQuestLogEntries() or 0 do
			local info = QL.GetInfo(i)
			local q = info and not info.isHeader and info.questID
			if type(q) == "number" and q > 0 and out[q] == nil then
				local ok, total, elapsed = pcall(QL.GetTimeAllowed, q)
				if ok and type(total) == "number" and total > 0 then
					local left = total - (type(elapsed) == "number" and elapsed or 0)
					out[q] = left > 0 and left or 0
				end
			end
		end
	end
	if QL.IsFailed then
		for q in pairs(out) do
			if QL.IsFailed(q) then out[q] = nil end
		end
	end
	return out
end



function Compat.GetLogCap()
	local QL = C_QuestLog
	local n = QL and QL.GetMaxNumQuestsCanAccept and tonumber(QL.GetMaxNumQuestsCanAccept())
	return n and n > 0 and n or 40
end






function Compat.AskAbandonQuest(questID)
	local QL, show = C_QuestLog, StaticPopup_Show
	if ns.GamepadUI() or not (QL and QL.SetSelectedQuest and QL.SetAbandonQuest and show) then return false end
	QL.SetSelectedQuest(questID)
	QL.SetAbandonQuest()
	show("ABANDON_QUEST", Compat.GetQuestTitle(questID) or "")
	return true
end



function Compat.ShareQuest(questID)
	local QL = C_QuestLog
	if not (QL and QL.SetSelectedQuest and QuestLogPushQuest) then return false end
	if QL.IsPushableQuest and not QL.IsPushableQuest(questID) then return false end
	QL.SetSelectedQuest(questID)
	QuestLogPushQuest()
	return true
end






function Compat.GetOfferedQuests(source)
	local out = {}
	if source == "gossip" then
		local G = C_GossipInfo
		if not (G and G.GetAvailableQuests) then return nil end
		local list = G.GetAvailableQuests() or {}
		for i = 1, #list do
			local q = list[i].questID
			if q then out[#out + 1] = q end
		end
	elseif source == "greeting" then
		if not (GetNumAvailableQuests and GetAvailableQuestInfo) then return nil end
		for i = 1, GetNumAvailableQuests() or 0 do
			local q = select(5, GetAvailableQuestInfo(i))
			if q then out[#out + 1] = q end
		end
	elseif source == "detail" then
		local q = GetQuestID and GetQuestID()
		if not q or q == 0 then return nil end
		out[1] = q
	else
		return nil
	end
	return out
end






function Compat.GetActiveQuests(source)
	local out = {}
	if source == "gossip" then
		local G = C_GossipInfo
		if not (G and G.GetActiveQuests) then return nil end
		local list = G.GetActiveQuests() or {}
		for i = 1, #list do
			local q = list[i].questID
			if q then out[#out + 1] = q end
		end
	elseif source == "greeting" then
		if not (GetNumActiveQuests and GetActiveQuestID) then return nil end
		for i = 1, GetNumActiveQuests() or 0 do
			local q = GetActiveQuestID(i)
			if q then out[#out + 1] = q end
		end
	else
		return nil
	end
	return out
end








local SERVICE_ICONS = { [132060] = true, [132058] = true, [132052] = true, [132057] = true }
function Compat.GossipHasChat()
	local G = C_GossipInfo
	if not (G and G.GetOptions) then return false end
	for _, o in ipairs(G.GetOptions() or {}) do
		if not SERVICE_ICONS[o.overrideIconID or o.icon] then return true end
	end
	return false
end



local function greyLevel(level)
	if level <= 5 then return 0 end
	if level <= 39 then return level - 5 - math.floor(level / 10) end
	if level <= 59 then return level - 1 - math.floor(level / 5) end
	return level - 9
end




function Compat.IsQuestTrivial(qlvl, level)
	if not (qlvl and level) then return false end
	if C_QuestLog and C_QuestLog.GetTrivialRange then
		local range = C_QuestLog.GetTrivialRange()
		if type(range) == "number" then return level - qlvl > range end
	end
	return qlvl <= greyLevel(level)
end



function Compat.GetQuestLevel(questID)
	local QL = C_QuestLog
	local level = QL and QL.GetQuestDifficultyLevel and Compat.Readable(QL.GetQuestDifficultyLevel(questID))
	return type(level) == "number" and level > 0 and level or nil
end



local function containerCounts(bag, into)
	local C = C_Container
	if not (C and C.GetContainerNumSlots and (C.GetContainerItemID or C.GetContainerItemInfo)) then return into end
	local ok, slots = pcall(C.GetContainerNumSlots, bag)
	if not ok or type(slots) ~= "number" then return into end
	for slot = 1, slots do
		local info = C.GetContainerItemInfo and C.GetContainerItemInfo(bag, slot)
		local id = type(info) == "table" and info.itemID or (C.GetContainerItemID and C.GetContainerItemID(bag, slot))
		if type(id) == "number" then
			local n = type(info) == "table" and tonumber(info.stackCount) or 1
			into[id] = (into[id] or 0) + n
		end
	end
	return into
end




local KEYRING = KEYRING_CONTAINER or -2
local keyring, keyringAt, keyringMoment, bagScratch = {}, nil, nil, {}
local function keyringCounts()
	local now, moment = GetTime and GetTime(), ns.Moment and ns.Moment()
	if now == nil or moment == nil or now ~= keyringAt or moment ~= keyringMoment then
		for id in pairs(keyring) do keyring[id] = nil end
		containerCounts(KEYRING, keyring)
		keyringAt, keyringMoment = now, moment
	end
	return keyring
end






function Compat.GetItemCount(itemID, includeBank)
	local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not fn then return 0 end
	local n = fn(itemID, includeBank and true or nil) or 0
	local keys = keyringCounts()[itemID]
	if not keys then return n end
	local bags = bagScratch
	for id in pairs(bags) do bags[id] = nil end
	for bag = 0, NUM_BAG_SLOTS or 4 do containerCounts(bag, bags) end
	local inBags = includeBank and (fn(itemID) or 0) or n
	if inBags >= (bags[itemID] or 0) + keys then return n end
	return n + keys
end



function Compat.ItemUsable(itemID)
	local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
	if not fn then return true end
	return fn(itemID) ~= nil
end



function Compat.GetItemSpellID(itemID)
	local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
	if not fn then return nil end
	local _, spell = fn(itemID)
	return readable(spell)
end



function Compat.GetItemQuality(itemID)
	if type(itemID) ~= "number" then return nil end
	local byId = C_Item and C_Item.GetItemQualityByID
	if byId then
		local ok, q = pcall(byId, itemID)
		if ok and type(q) == "number" then return q end
	end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if info then
		local ok, _, _, q = pcall(info, itemID)
		if ok and type(q) == "number" then return q end
	end
	return nil
end




local itemTipColors = {}
function Compat.ItemTipColor(itemID)
	if type(itemID) ~= "number" then return nil end
	local known = itemTipColors[itemID]
	if known then return known[1], known[2], known[3] end
	local get = C_TooltipInfo and C_TooltipInfo.GetItemByID
	if not get then return nil end
	local ok, data = pcall(get, itemID)
	local line = ok and type(data) == "table" and type(data.lines) == "table" and data.lines[1]
	if type(line) ~= "table" then return nil end
	local text, c = line.leftText, line.leftColor
	if type(text) ~= "string" or isSecret(text) or text == "" or text == RETRIEVING_ITEM_INFO then return nil end
	if type(c) ~= "table" or type(c.r) ~= "number" or isSecret(c.r) then return nil end
	itemTipColors[itemID] = { c.r, c.g, c.b }
	return c.r, c.g, c.b
end


function Compat.ItemQualityHex(quality)
	local colors = type(quality) == "number" and ITEM_QUALITY_COLORS
	local c = type(colors) == "table" and colors[quality]
	if type(c) ~= "table" or type(c.r) ~= "number" then return nil end
	return string.format("ff%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end



function Compat.ItemIcon(itemID)
	local fn = type(itemID) == "number" and ((C_Item and C_Item.GetItemIconByID) or GetItemIcon)
	if not fn then return nil end
	local ok, icon = pcall(fn, itemID)
	if ok and icon and not isSecret(icon) then return icon end
	return nil
end


function Compat.SpellIcon(spellID)
	local fn = (type(spellID) == "number" or (type(spellID) == "string" and spellID ~= "")) and ((C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture)
	if not fn then return nil end
	local ok, icon = pcall(fn, spellID)
	if ok and icon and not isSecret(icon) then return icon end
	return nil
end


function Compat.SpellName(spellID)
	if type(spellID) ~= "number" then return nil end
	local fn = (C_Spell and C_Spell.GetSpellName) or (GetSpellInfo and function(id) return (GetSpellInfo(id)) end)
	if not fn then return nil end
	local ok, name = pcall(fn, spellID)
	if ok and type(name) == "string" and name ~= "" and not isSecret(name) then return name end
	return nil
end



function Compat.ItemLink(itemID)
	local fn = type(itemID) == "number" and ((C_Item and C_Item.GetItemInfo) or GetItemInfo)
	if not fn then return nil end
	local ok, _, link = pcall(fn, itemID)
	if ok and type(link) == "string" and not isSecret(link) then return link end
	return nil
end



function Compat.ItemKind(itemID)
	local fn = type(itemID) == "number" and C_Item and C_Item.GetItemInfoInstant
	if not fn then return nil end
	local ok, id, _, _, _, _, classID, subclassID = pcall(fn, itemID)
	if not (ok and id) then return nil end
	return classID, subclassID
end



function Compat.ItemLevel(item)
	local fn = (type(item) == "number" or type(item) == "string") and ((C_Item and C_Item.GetItemInfo) or GetItemInfo)
	if not fn then return nil end
	local ok, name, _, _, level = pcall(fn, item)
	if not (ok and name and type(level) == "number" and not isSecret(level)) then return nil end
	return level
end




function Compat.ItemBinding(itemID)
	local fn = type(itemID) == "number" and ((C_Item and C_Item.GetItemInfo) or GetItemInfo)
	if not fn then return nil end
	local ok, name, _, _, _, _, _, _, _, _, _, _, _, _, bind = pcall(fn, itemID)
	if not (ok and name) then return nil end
	return tonumber(bind) or 0
end




function Compat.RequestItem(itemID)
	if type(itemID) ~= "number" or not C_Item then return false end
	local cached = C_Item.IsItemDataCachedByID
	if cached then
		local ok, yes = pcall(cached, itemID)
		if ok and yes == true then return true end
	end
	if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
	return false
end



function Compat.GetItemName(itemID)
	local fn = type(itemID) == "number" and C_Item and C_Item.GetItemNameByID
	if not fn then return nil end
	local ok, name = pcall(fn, itemID)
	if ok and type(name) == "string" and not isSecret(name) and name ~= "" then return name end
	return nil
end



function Compat.RequestQuest(questID)
	local fn = type(questID) == "number" and C_QuestLog and C_QuestLog.RequestLoadQuestByID
	if fn then pcall(fn, questID) end
end


function Compat.SpellLink(spellID)
	local fn = type(spellID) == "number" and ((C_Spell and C_Spell.GetSpellLink) or GetSpellLink)
	if not fn then return nil end
	local ok, link = pcall(fn, spellID)
	if ok and type(link) == "string" and not isSecret(link) then return link end
	return nil
end



function Compat.RequestSpell(spellID)
	if type(spellID) ~= "number" or not C_Spell then return false end
	local cached = C_Spell.IsSpellDataCached
	if cached then
		local ok, yes = pcall(cached, spellID)
		if ok and yes == true then return true end
	end
	if C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, spellID) end
	return false
end







local creaturesCached = {}
function Compat.CreatureCached(npcID)
	if type(npcID) ~= "number" then return false end
	if creaturesCached[npcID] then return true end
	local get = C_TooltipInfo and C_TooltipInfo.GetHyperlink
	if not get then return nil end
	local ok, data = pcall(get, ("unit:Creature-0-0-0-0-%d-0000000000"):format(npcID))
	local line = ok and type(data) == "table" and type(data.lines) == "table" and data.lines[1]
	local text = type(line) == "table" and line.leftText
	if type(text) ~= "string" or isSecret(text) or text == "" or text == UNKNOWNOBJECT or text == RETRIEVING_DATA then return false end
	creaturesCached[npcID] = true
	return true
end





function Compat.GetMapName(uiMapID)
	if not (uiMapID and C_Map and C_Map.GetMapInfo) then return nil end
	local info = C_Map.GetMapInfo(uiMapID)
	return info and info.name or nil
end




function Compat.GetAreaName(areaID)
	if type(areaID) ~= "number" or not (C_Map and C_Map.GetAreaInfo) then return nil end
	local ok, name = pcall(C_Map.GetAreaInfo, areaID)
	if not ok or isSecret(name) or type(name) ~= "string" or name == "" then return nil end
	return name
end



function Compat.MapName(uiMapID)
	if not uiMapID then return nil end
	local C = ns.Compat
	local ok, name = pcall(C.GetMapName, uiMapID)
	if ok and type(name) == "string" and not isSecret(name) and name ~= "" then return name end
	local X = ns.Codex
	local z = X and X.IsLoaded and X.IsLoaded() and X.Zone and X.Zone(uiMapID)
	return z and z.name or nil
end











local function worldMapOpener()
	if ns.GamepadUI() then return nil end
	if C_Map and C_Map.OpenWorldMap then return C_Map.OpenWorldMap end
	return OpenWorldMap
end

function Compat.CanOpenWorldMap()
	return worldMapOpener() ~= nil
end

function Compat.OpenWorldMap(uiMapID)
	local open = worldMapOpener()
	if not open or Compat.InCombat() then return false end
	return pcall(open, uiMapID) and true or false
end














local function questLogOpener()
	if ns.GamepadUI() then return nil end
	local QL = C_QuestLog
	if not (C_Map and C_Map.OpenWorldMap and QL and QL.SetSelectedQuest) then return nil end
	return C_Map.OpenWorldMap
end

function Compat.CanOpenQuestLog()
	return questLogOpener() ~= nil
end

function Compat.OpenQuestLog(questID)
	local open = questLogOpener()
	if not open or type(questID) ~= "number" or Compat.InCombat() then return false end
	local map = type(GetQuestUiMapID) == "function" and Compat.Readable(GetQuestUiMapID(questID)) or nil
	if type(map) ~= "number" or map <= 0 then map = nil end
	pcall(C_QuestLog.SetSelectedQuest, questID)
	return pcall(open, map) and true or false
end




local CONTINENT_TYPE = 2
local continentCache = {}
function Compat.GetContinentMap(uiMapID)
	if not (uiMapID and C_Map and C_Map.GetMapInfo) then return nil end
	local cached = continentCache[uiMapID]
	if cached ~= nil then return cached or nil end
	local result = false
	local map = uiMapID
	for _ = 1, 12 do
		local info = C_Map.GetMapInfo(map)
		if not info then break end
		if info.mapType == CONTINENT_TYPE then
			result = info.mapID or map
			break
		end
		if not info.parentMapID or info.parentMapID == 0 or info.parentMapID == map then break end
		map = info.parentMapID
	end
	continentCache[uiMapID] = result
	return result or nil
end




local ZONE_MAP_TYPE = 3
function Compat.IsWideMap(uiMapID)
	local info = uiMapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(uiMapID)
	local mapType = info and info.mapType
	return type(mapType) == "number" and mapType < ZONE_MAP_TYPE
end





local function mapPosition(unit)
	if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
	local map = readable(C_Map.GetBestMapForUnit(unit))
	if not map then return nil end
	local pos = C_Map.GetPlayerMapPosition(map, unit)
	if isSecret(pos) then return nil end
	local x, y = xyOf(pos)
	x, y = readable(x), readable(y)
	if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return nil end
	return map, x * 100, y * 100
end

function Compat.GetPlayerMapPosition()
	return mapPosition("player")
end




function Compat.GetUnitMapPosition(unit)
	return mapPosition(unit)
end




local ZONE_TYPE = 3
function Compat.GetUnitZone(unit)
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit(unit)
	if not map then return nil end
	for _ = 1, 12 do
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		if not info or (info.mapType or ZONE_TYPE) <= ZONE_TYPE or not info.parentMapID or info.parentMapID == 0 then break end
		map = info.parentMapID
	end
	return map
end










function ns.WhereLines()
	local C = ns.Compat
	local map, x, y
	if C and C.GetPlayerMapPosition then map, x, y = C.GetPlayerMapPosition() end
	if not (map and x and y) then return nil end
	local xy = ("%.2f,%.2f live"):format(x, y)
	return { ("zone map %d"):format(map), "goto " .. xy }, xy
end

local function liveToWorld(map, x, y)
	if not (C_Map and C_Map.GetWorldPosFromMapPos) then return nil end
	local c, pos = C_Map.GetWorldPosFromMapPos(map, vec(x / 100, y / 100))
	local wx, wy = xyOf(pos)
	if not c or not wx then return nil end
	return c, wx, wy
end

function Compat.MapToWorld(uiMapID, x, y, frame)
	if not (uiMapID and x and y) then return nil end
	if frame == "e" then
		local b = ns.MapFrames.era[uiMapID]
		if not b then return nil end
		return b.c, b.top + (b.bottom - b.top) * y / 100, b.left + (b.right - b.left) * x / 100
	end
	return liveToWorld(uiMapID, x, y)
end

function Compat.GetPlayerWorldPosition()
	local map, x, y = Compat.GetPlayerMapPosition()
	if not map then return nil end
	return Compat.MapToWorld(map, x, y)
end


local liveBounds = {}
local function boundsOf(map)
	local b = liveBounds[map]
	if b == nil then
		b = false
		local c1, top, left = liveToWorld(map, 0, 0)
		local c2, bottom, right = liveToWorld(map, 100, 100)
		if c1 and c1 == c2 and top ~= bottom and left ~= right then
			b = { c = c1, top = top, bottom = bottom, left = left, right = right }
		end
		liveBounds[map] = b
	end
	return b or nil
end

function Compat.WorldToMap(continentID, wx, wy, uiMapID)
	if not (continentID and wx and wy and uiMapID) then return nil end
	if C_Map and C_Map.GetMapPosFromWorldPos then
		local map, pos = C_Map.GetMapPosFromWorldPos(continentID, vec(wx, wy), uiMapID)
		local x, y = xyOf(pos)
		if map == uiMapID and x then return x * 100, y * 100 end
	end
	local b = boundsOf(uiMapID)
	if not b or b.c ~= continentID then return nil end
	return (wy - b.left) / (b.right - b.left) * 100, (wx - b.top) / (b.bottom - b.top) * 100
end












local SKILL_LINES = {
	alchemy = 171, blacksmithing = 164, enchanting = 333, engineering = 202,
	herbalism = 182, leatherworking = 165, mining = 186, skinning = 393,
	tailoring = 197, cooking = 185, fishing = 356, ["first aid"] = 129,
	riding = 762, lockpicking = 633,
}
Compat.SKILL_LINES = SKILL_LINES

local AURA_FILTERS = { "HELPFUL", "HARMFUL" }

function Compat.Supports(feature)
	if feature == "skill" then
		return (C_SkillInfo and (C_SkillInfo.GetSkillLineInfoByID or C_SkillInfo.GetSkillLineInfo)
			or (GetProfessions and GetProfessionInfo)) and true or false
	elseif feature == "spell" then
		return ((C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
			or (C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo)) and true or false
	elseif feature == "faction" then
		return ((C_Reputation and C_Reputation.GetFactionDataByID) or GetFactionInfoByID) and true or false
	elseif feature == "explore" then
		return (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition) and true or false
	elseif feature == "achievement" then
		return GetAchievementInfo and true or false
	elseif feature == "aura" then
		return ((C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) or UnitAura) and true or false
	elseif feature == "equipment" then
		return ((C_Item and C_Item.IsEquippedItem) or IsEquippedItem) and true or false
	end
	return false
end



function Compat.PlayerHasAura(spellID)
	if not spellID then return false end
	if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
		local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
		if not ok then return nil end
		return type(aura) == "table"
	end
	if UnitAura then
		for _, filter in ipairs(AURA_FILTERS) do
			for i = 1, 255 do
				local name, _, _, _, _, _, _, _, _, id = UnitAura("player", i, filter)
				if not name then break end
				if id == spellID then return true end
			end
		end
	end
	return false
end


function Compat.IsItemEquipped(itemID)
	local fn = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
	if not (fn and itemID) then return nil end
	local ok, worn = pcall(fn, itemID)
	if not ok then return nil end
	return worn and true or false
end



function Compat.MainHandEnchanted()
	if not GetWeaponEnchantInfo then return nil end
	local ok, has = pcall(GetWeaponEnchantInfo)
	if not ok then return nil end
	return has and true or false
end

local function learnedRank(info)
	if not info or info.isHeader then return nil end
	local rank, maxRank = tonumber(info.rank) or 0, tonumber(info.maxRank) or 0
	if rank == 0 and maxRank == 0 then return nil end
	return rank, maxRank
end


function Compat.GetSkillRank(skillLineOrName)
	local id, name = nil, nil
	if type(skillLineOrName) == "number" then
		id = skillLineOrName
	elseif type(skillLineOrName) == "string" then
		name = skillLineOrName:lower()
		id = SKILL_LINES[name]
	else
		return nil
	end
	local S = C_SkillInfo
	if id and S and S.GetSkillLineInfoByID then
		local rank, maxRank = learnedRank(S.GetSkillLineInfoByID(id))
		if rank then return rank, maxRank end
	end
	if GetProfessions and GetProfessionInfo then
		local profs = { GetProfessions() }
		for i = 1, 5 do
			local index = profs[i]
			if index then
				local pname, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
				if (id and skillLine == id) or (name and pname and pname:lower() == name) then
					return rank or 0, maxRank or 0
				end
			end
		end
	end
	if S and S.GetNumSkillLines and S.GetSkillLineInfo then
		for i = 1, S.GetNumSkillLines() or 0 do
			local info = S.GetSkillLineInfo(i)
			if info and ((id and info.skillID == id) or (name and info.name and info.name:lower() == name)) then
				local rank, maxRank = learnedRank(info)
				if rank then return rank, maxRank end
			end
		end
	end
	return nil
end




function Compat.IsPlayerSpell(spellID)
	if not (spellID and IsPlayerSpell) then return nil end
	local ok, known = pcall(IsPlayerSpell, spellID)
	if not ok then return nil end
	return known and true or false
end





function Compat.IsSpellUsable(spellID)
	local fn = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
	if not (spellID and fn) then return nil end
	local ok, usable, noMana = pcall(fn, spellID)
	if not ok or (issecretvalue and (issecretvalue(usable) or issecretvalue(noMana))) then return nil end
	return usable and true or false, noMana and true or false
end


function Compat.IsSpellKnown(spellID)
	if not spellID then return false end
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		if C_SpellBook.IsSpellKnown(spellID) then return true end
	elseif IsPlayerSpell then
		if IsPlayerSpell(spellID) then return true end
	elseif IsSpellKnown and IsSpellKnown(spellID) then
		return true
	end
	if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
		local recipe = C_TradeSkillUI.GetRecipeInfo(spellID)
		if recipe and recipe.learned then return true end
	end
	return false
end






local bookNames
function Compat.KnowsSpellNamed(name)
	if type(name) ~= "string" or name == "" then return false end
	if not bookNames then
		bookNames = {}
		local SB = C_SpellBook
		local spellName = (C_Spell and C_Spell.GetSpellName) or (GetSpellInfo and function(id) return (GetSpellInfo(id)) end)
		local function add(id)
			local n = id and spellName and readable(spellName(id))
			if type(n) == "string" then bookNames[n] = true end
		end
		if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo then
			local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
			for i = 1, SB.GetNumSpellBookSkillLines() or 0 do
				local line = SB.GetSpellBookSkillLineInfo(i)
				local off = line and line.itemIndexOffset or 0
				for k = off + 1, off + (line and line.numSpellBookItems or 0) do
					local info = SB.GetSpellBookItemInfo(k, bank)
					if info then add(info.spellID) end
				end
			end
		elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
			for i = 1, GetNumSpellTabs() or 0 do
				local _, _, off, n = GetSpellTabInfo(i)
				for k = (off or 0) + 1, (off or 0) + (n or 0) do
					local kind, id = GetSpellBookItemInfo(k, "spell")
					if kind == "SPELL" then add(id) end
				end
			end
		end
	end
	return bookNames[name] == true
end
if ns.RegisterEvent then
	for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_ENTERING_WORLD" }) do
		ns.RegisterEvent(event, function() bookNames = nil end)
	end
end





function Compat.KnowsSpell(id, english)
	if Compat.IsSpellKnown(id) then return true end
	local name = C_Spell and C_Spell.GetSpellName and readable(C_Spell.GetSpellName(id))
	if type(name) ~= "string" or name == "" then name = english end
	return Compat.KnowsSpellNamed(name)
end



function Compat.GetSkillLineName(skillLine)
	if type(skillLine) ~= "number" then return nil end
	local S = C_SkillInfo
	if S and S.GetSkillLineInfoByID then
		local ok, info = pcall(S.GetSkillLineInfoByID, skillLine)
		local name = ok and type(info) == "table" and readable(info.name)
		if type(name) == "string" and name ~= "" then return name end
	end
	if GetProfessions and GetProfessionInfo then
		local profs = { GetProfessions() }
		for i = 1, 5 do
			if profs[i] then
				local pname, _, _, _, _, _, line = GetProfessionInfo(profs[i])
				if line == skillLine and type(pname) == "string" and pname ~= "" then return pname end
			end
		end
	end
	return nil
end



function Compat.GetFactionStanding(factionID)
	if not factionID then return nil end
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local d = C_Reputation.GetFactionDataByID(factionID)
		if not (d and d.reaction) then return nil end
		return d.reaction, d.currentStanding or 0, d.currentReactionThreshold or 0, d.nextReactionThreshold or 0, d.name
	end
	if GetFactionInfoByID then
		local name, _, standingID, barMin, barMax, barValue = GetFactionInfoByID(factionID)
		if not standingID then return nil end
		return standingID, barValue or 0, barMin or 0, barMax or 0, name
	end
	return nil
end


function Compat.IsAreaExploredAt(uiMapID, x, y)
	local M = C_MapExplorationInfo
	if not (M and M.GetExploredAreaIDsAtPosition and uiMapID and x and y) then return nil end
	local ids = M.GetExploredAreaIDsAtPosition(uiMapID, vec(x / 100, y / 100))
	return type(ids) == "table" and #ids > 0
end



function Compat.GetAchievement(id)
	if not (id and GetAchievementInfo) then return nil end


	local aid, name, _, completed, _, _, _, _, _, _, _, _, earnedByMe = GetAchievementInfo(id)
	if earnedByMe ~= nil then completed = completed and earnedByMe end
	if not aid then return nil end
	local criteria = {}
	local n = GetAchievementNumCriteria and GetAchievementNumCriteria(id) or 0
	if GetAchievementCriteriaInfo then
		for i = 1, n do
			local text, _, done, cur, max = GetAchievementCriteriaInfo(id, i)
			done = done and true or false
			cur, max = tonumber(cur) or 0, tonumber(max) or 0
			if max <= 0 then cur, max = done and 1 or 0, 1 end
			criteria[i] = { text = text or "", completed = done, cur = cur, max = max }
		end
	end
	return { completed = completed and true or false, name = name, criteria = criteria }
end
