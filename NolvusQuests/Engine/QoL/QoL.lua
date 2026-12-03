







local ADDON, ns = (...), NolvusQuests
local L = ns.L

local QoL = {}
ns.QoL = QoL

local type, pairs, select, tonumber = type, pairs, select, tonumber
local floor, format = math.floor, string.format





local COVERED = {
	sellJunk = "EllesmereUIQoL",
	autoRepair = "EllesmereUIQoL",
	repairGuild = "EllesmereUIQoL",
	fastLoot = "EllesmereUIQoL",
	skipGossip = "EllesmereUIQoL",
	hideErrors = "EllesmereUIQoL",
	acceptPartyFriends = "EllesmereUIFriends",
}


function QoL.CoveredBy(key)
	local name = COVERED[key]
	return name and ns.Compat.AddOnPresent(name) and name or nil
end

local defaults = {
	itemButton = true,
	questLoot = true,
	bagGlow = true,
	targetButton = true,
	targetPlate = true,
	targetAnnounce = false,
	targetRows = 5,
	targetSimple = false,
	targetListStyle = "full",
	targetCloseName = true,
	targetPortraits = "model",
	guideNameTarget = false,
	rareButton = true,
	hearthButton = true,
	markTarget = true,
	pingTarget = false,
	markMob = "8",
	markNpc = "1",
	stepInteract = false,
	buttonScale = 1,
	buttonTextSide = "right",
	xpTracker = true,
	xpTargetMark = true,
	questXPOverlay = true,
	boostedRest = true,
	sellJunk = true,
	autoRepair = true,
	repairGuild = false,
	buyGoals = false,
	restock = true,
	itemMarks = true,
	itemMarksClick = true,
	bagSpace = true,
	bagsLow = 2,
	spareBag = false,
	rewardHighlight = true,
	rewardAutoPick = false,
	rewardEquip = false,
	wearOffer = true,
	flightAutoOpen = true,
	flightHighlight = true,
	flightAutoTake = false,
	stepGossip = true,
	autoBind = false,
	deathHelper = true,
	breathWarning = false,
	instantQuestText = true,
	skipGossip = true,
	fastLoot = true,
	hideErrors = false,
	autoReleasePvP = false,
	hideQuestTracker = false,
	instanceTrack = true,
	declineDuels = false,
	declineGuildInvites = false,
	declinePartyStrangers = false,
	acceptPartyFriends = false,
	acceptSummon = false,
	acceptResurrect = false,
}
for key in pairs(COVERED) do
	if defaults[key] and QoL.CoveredBy(key) then defaults[key] = false end
end
ns.RegisterDefaults("qol", defaults)

local paths = {}

function QoL.On(key)
	local p = paths[key]
	if not p then
		p = "qol." .. key
		paths[key] = p
	end
	return ns.Get(p) and true or false
end


function QoL.State()
	local s = ns.CharState()
	local q = s.qol
	if type(q) ~= "table" then
		q = {}
		s.qol = q
	end
	return q
end

function QoL.Shift()
	return ns.Compat and ns.Compat.IsShiftKeyDown and ns.Compat.IsShiftKeyDown() or false
end





local watches = {}

local function sync(w)
	local on = false
	for i = 1, #w.keys do
		if QoL.On(w.keys[i]) then
			on = true
			break
		end
	end
	if on == w.live then return end
	w.live = on
	if on then ns.RegisterEvent(w.event, w.fn, w.unit) else ns.UnregisterEvent(w.event, w.fn, w.unit) end
end

local initialized = false
function QoL.WhileOn(keys, event, fn, unit)
	local w = { keys = type(keys) == "table" and keys or { keys }, event = event, fn = fn, unit = unit, live = false }
	watches[#watches + 1] = w
	if initialized then sync(w) end
	return w
end


function QoL.Watching(event)
	for i = 1, #watches do
		if watches[i].event == event and watches[i].live then return true end
	end
	return false
end

ns.OnInit(function()
	initialized = true
	for i = 1, #watches do sync(watches[i]) end
end)

ns.On("SETTING_CHANGED", function(path)
	if not initialized or not (path == "" or path == "qol" or path:sub(1, 4) == "qol.") then return end
	for i = 1, #watches do sync(watches[i]) end
end)


QoL.data = { spiritHealers = {}, flightMasters = {}, reagentVendors = {} }
function QoL.SetData(d)
	if type(d) ~= "table" then return end
	local fm, reagents = {}, {}
	for _, id in ipairs(d.flightMasters or {}) do fm[id] = true end
	for _, id in ipairs(d.reagentVendors or {}) do reagents[id] = true end
	QoL.data = { spiritHealers = d.spiritHealers or {}, flightMasters = fm, reagentVendors = reagents }
end







local queued = {}

local function inLockdown()
	return InCombatLockdown and InCombatLockdown() and true or false
end
QoL.InLockdown = inLockdown

function QoL.Secure(key, fn)
	if inLockdown() then
		queued[key] = fn
		return false
	end
	queued[key] = nil
	fn()
	return true
end

function QoL.HasQueued(key)
	return queued[key] ~= nil
end

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	for key, fn in pairs(queued) do
		queued[key] = nil
		ns.SafeCall(fn)
	end
end)






function QoL.CurrentStep()
	local E = ns.Engine
	if not (E and E.GetStepIndex and E.GetStepView) then return nil end
	local i = E.GetStepIndex()
	if not i then return nil end
	local view = E.GetStepView(i, true)
	if not view then return nil end
	local guide = E.GetGuide and E.GetGuide()
	local step = guide and guide.steps and guide.steps[i]
	return view, step and step.goals or nil
end


function QoL.Open(goalView)
	local s = goalView and goalView.status
	return s == "active" or s == "pending"
end



local function readQuest(C, into, n, q)
	into[n + 1] = q
	into[n + 2] = (C.IsOnQuest(q) and 1 or 0) + (C.IsQuestReadyForTurnIn(q) and 2 or 0) + (C.IsQuestFailed(q) and 4 or 0)
	n = n + 2
	local objs = C.GetQuestObjectives(q)
	if objs then
		for k = 1, #objs do
			local o = objs[k]
			into[n + 1], into[n + 2], into[n + 3] = o.numFulfilled, o.numRequired, o.finished and 1 or 0
			n = n + 3
		end
	end
	into[n + 1] = -1
	return n + 1
end






local function readStepLog(into)
	local E, C, QL = ns.Engine, ns.Compat, C_QuestLog
	if not (E and E.GetGuide and E.GetStepIndex and QL and QL.GetNumQuestLogEntries) then return nil end
	local n = 1
	into[1] = QL.GetNumQuestLogEntries() or 0
	local guide, i = E.GetGuide(), E.GetStepIndex()
	local step = guide and i and guide.steps and guide.steps[i]
	local goals = step and step.goals
	for g = 1, goals and #goals or 0 do
		local q = goals[g].quest
		if type(q) == "number" then n = readQuest(C, into, n, q) end
	end
	local here = E.GetWhileHere and E.GetWhileHere()
	if here and type(here.quest) == "number" then n = readQuest(C, into, n, here.quest) end
	for k = #into, n + 1, -1 do into[k] = nil end
	return n
end



local logNow, logWas, logVersion, logMoment = {}, {}, 0, nil
local function logVersionNow()
	local moment = ns.Moment()
	if moment == logMoment then return logVersion end
	logMoment = moment
	logNow, logWas = logWas, logNow
	local n = readStepLog(logNow)
	local same = n ~= nil and n == #logWas
	for k = 1, same and n or 0 do
		if logNow[k] ~= logWas[k] then
			same = false
			break
		end
	end
	if not same then logVersion = logVersion + 1 end
	return logVersion
end


















function QoL.Coalesce(fn)
	local scheduled, other, logged, seen = false, false, false, nil
	local function run()
		scheduled = false
		if logged then
			local v = logVersionNow()
			if not other and v == seen then return end
			seen = v
		end
		other = false
		fn()
	end

	ns.NoteMadeAt(run, ADDON .. "/Engine/QoL/QoL.lua")
	local function due() ns.SafeCall(run) end
	local function schedule()
		if scheduled then return end
		scheduled = true
		if C_Timer and C_Timer.After then C_Timer.After(0, due) else run() end
	end
	return function()
		other = true
		schedule()
	end, function()
		logged = true
		schedule()
	end
end


function QoL.OnStep(fn)
	ns.On("STEP_CHANGED", fn)
	ns.On("STEP_UPDATED", fn)
	ns.On("GUIDE_CHANGED", fn)
	ns.On("TABS_CHANGED", fn)
end















function QoL.HasQuestBusiness(anyOffer)
	local G = C_GossipInfo
	if not G then return false end
	local n = G.GetNumAvailableQuests and G.GetNumAvailableQuests() or 0
	if n > 0 then
		if anyOffer then return true end
		local list = G.GetAvailableQuests and G.GetAvailableQuests() or {}
		if #list < n then return true end
		local E = ns.Engine
		for i = 1, #list do
			local id = list[i].questID
			if not (id and id ~= 0 and E and E.WantsQuest) or E.WantsQuest("accept", id) or E.WantsQuest("direct", id) then return true end
		end
	end
	if G.GetActiveQuests then
		local active = G.GetActiveQuests() or {}
		for i = 1, #active do
			if active[i].isComplete then return true end
		end
	end
	return false
end



function QoL.SelectGossip(opt)
	local G = C_GossipInfo
	if opt.gossipOptionID and G and G.SelectOption then
		G.SelectOption(opt.gossipOptionID)
	elseif G and G.SelectOptionByIndex then
		G.SelectOptionByIndex(opt.orderIndex)
	else
		return false
	end
	return true
end






function QoL.ClosePopup(which, mark)
	local function close()
		if ns.GamepadUI() or not StaticPopup_Hide then return end
		if mark and StaticPopup_FindVisible then
			local dialog = StaticPopup_FindVisible(which)
			if dialog then dialog[mark] = 1 end
		end
		StaticPopup_Hide(which)
	end
	if C_Timer and C_Timer.After then ns.After(0, close) else close() end
end





local Client = {}
QoL.Client = Client

local readable = ns.Compat.Readable

Client.HEARTHSTONE = 6948
Client.QUALITY_POOR = 0
Client.QUALITY_COMMON = 1
Client.CLASS_QUEST = 12
Client.CLASS_PROJECTILE = 6
Client.RANGED_SLOT = 18




function Client.NumBags()
	return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end



function Client.IsReagentBag(bag)
	return bag > (NUM_BAG_SLOTS or 4)
end

function Client.NumSlots(bag)
	local C = C_Container
	if C and C.GetContainerNumSlots then return C.GetContainerNumSlots(bag) or 0 end
	return 0
end


function Client.SlotInfo(bag, slot)
	local C = C_Container
	if C and C.GetContainerItemInfo then return C.GetContainerItemInfo(bag, slot) end
	return nil
end




function Client.SlotQuest(bag, slot)
	local C = C_Container
	local info = C and C.GetContainerItemQuestInfo and C.GetContainerItemQuestInfo(bag, slot)
	return info ~= nil and (info.isQuestItem == true or (info.questID or 0) > 0)
end




function Client.SlotStartsQuest(bag, slot)
	local C = C_Container
	local info = C and C.GetContainerItemQuestInfo and C.GetContainerItemQuestInfo(bag, slot)
	local q = info and readable(info.questID)
	if type(q) ~= "number" or q <= 0 or info.isActive == true then return nil end
	return q
end

function Client.UseSlot(bag, slot)
	local C = C_Container
	if C and C.UseContainerItem then C.UseContainerItem(bag, slot) end
end







local SELL_PRICE_LINE = (Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice) or 11
function Client.SlotSellPrice(bag, slot, itemID, count)
	local T = C_TooltipInfo
	if (count or 1) == 1 and T and T.GetBagItem then
		local ok, data = pcall(T.GetBagItem, bag, slot)
		local lines = ok and type(data) == "table" and data.lines
		if type(lines) == "table" then
			for _, l in ipairs(lines) do
				if type(l) == "table" and readable(l.type) == SELL_PRICE_LINE then
					local price = readable(l.price)
					if type(price) == "number" then return price end
				end
			end
		end
	end
	return Client.SellPrice(itemID)
end



function Client.FreeSlots(bag)
	local C = C_Container
	if not (C and C.GetContainerNumFreeSlots) then return 0, nil end
	local free, family = C.GetContainerNumFreeSlots(bag)
	return readable(free) or 0, readable(family)
end





function Client.DeleteSlot(bag, slot)
	local C = C_Container
	if not (C and C.PickupContainerItem and DeleteCursorItem and CursorHasItem) then return false end
	if CursorHasItem() then return false end
	C.PickupContainerItem(bag, slot)
	if not CursorHasItem() then return false end
	DeleteCursorItem()
	return true
end



function Client.BagSlotEmpty(bag)
	if bag < 1 or bag > (NUM_BAG_SLOTS or 4) then return false end
	if Client.NumSlots(bag) > 0 then return false end
	local C = C_Container
	local inv = C and C.ContainerIDToInventoryID and C.ContainerIDToInventoryID(bag)
	return not (inv and Client.WornID(inv))
end





function Client.EquipBag(bag, slot, into)
	local C = C_Container
	if not (C and C.PickupContainerItem and C.ContainerIDToInventoryID and PutItemInBag and CursorHasItem) then return false end
	if CursorHasItem() then return false end
	C.PickupContainerItem(bag, slot)
	if not CursorHasItem() then return false end
	PutItemInBag(C.ContainerIDToInventoryID(into))
	if CursorHasItem() then
		if ClearCursor then ClearCursor() end
		return false
	end
	return true
end

function Client.ItemCount(itemID)
	local C = ns.Compat
	if C and C.GetItemCount then return C.GetItemCount(itemID) or 0 end
	return 0
end


function Client.ItemCooldown(itemID)
	local fn = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown)
	if not fn then return 0, 0 end
	local start, duration = fn(itemID)
	return readable(start) or 0, readable(duration) or 0
end

function Client.ItemIcon(itemID)
	if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(itemID) end
	return nil
end


function Client.ItemInRange(itemID)
	if not (C_Item and C_Item.IsItemInRange and UnitExists and UnitExists("target")) then return nil end

	if inLockdown() then return nil end
	return readable(C_Item.IsItemInRange(itemID, "target"))
end

function Client.ItemUsable(itemID)
	if C_Item and C_Item.IsUsableItem then return C_Item.IsUsableItem(itemID) and true or false end
	return true
end

function Client.ItemSpell(itemID)
	if C_Item and C_Item.GetItemSpell then return C_Item.GetItemSpell(itemID) end
	return nil
end

function Client.ItemClass(itemID)
	if C_Item and C_Item.GetItemInfoInstant then return (select(6, C_Item.GetItemInfoInstant(itemID))) end
	return nil
end


function Client.ItemKind(itemID)
	if not (C_Item and C_Item.GetItemInfoInstant) then return nil end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
	return classID, subclassID
end


function Client.ItemMinLevel(itemID)
	if not (itemID and C_Item and C_Item.GetItemInfo) then return nil end
	return (select(5, C_Item.GetItemInfo(itemID)))
end


function Client.SpellName(spellID)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
	if GetSpellInfo then return (GetSpellInfo(spellID)) end
	return nil
end


function Client.WornID(slot)
	return GetInventoryItemID and GetInventoryItemID("player", slot) or nil
end


function Client.SellPrice(item)
	if not (item and C_Item and C_Item.GetItemInfo) then return nil end
	return (select(11, C_Item.GetItemInfo(item)))
end

function Client.ItemIDFromLink(link)
	return link and tonumber(link:match("item:(%d+)")) or nil
end

function Client.Money()
	return GetMoney and GetMoney() or 0
end



function QoL.Money(copper)
	copper = floor(copper or 0)
	local g, s, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local G, S, C = ns.CoinSymbols()
	if g > 0 then return format("%s%s %d%s %d%s", ns.Thousands(g), G, s, S, c, C) end
	if s > 0 then return format("%d%s %d%s", s, S, c, C) end
	return format("%d%s", c, C)
end


function QoL.Duration(seconds)
	if not seconds then return "-" end
	seconds = floor(seconds + 0.5)
	if seconds >= 3600 then return format(L["%dh %02dm"], floor(seconds / 3600), floor(seconds / 60) % 60) end
	if seconds >= 60 then return format(L["%dm"], floor(seconds / 60)) end
	return format(L["%ds"], seconds)
end
