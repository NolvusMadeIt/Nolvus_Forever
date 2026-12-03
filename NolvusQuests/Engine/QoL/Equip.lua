
















local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local format, tremove = string.format, table.remove

local Equip = {}
QoL.Equip = Equip

local WAIT = 10
local MAIN, OFF = 16, 17
local TWO_HANDER = 17
local HAND = { [13] = MAIN, [21] = MAIN, [14] = OFF, [22] = OFF, [23] = OFF }

local expected = {}
local landed = {}
local waiting

local function itemID(link) return link and tonumber(link:match("item:(%d+)")) end

local function gear()
	local G = ns.Gear
	if not (G and G.IsUpgrade) then return nil end
	if G.IsEnabled and not G.IsEnabled() then return nil end
	return G
end





local function onReward(choice)
	if not QoL.On("rewardEquip") or QoL.Shift() then return end
	local now = GetTime()
	local function add(kind, i)
		local link = GetQuestItemLink(kind, i)
		local id = itemID(link)
		if not id then return end
		for _, e in ipairs(expected) do
			if e.id == id then return end
		end
		expected[#expected + 1] = { link = link, id = id, before = Client.ItemCount(id), at = now }
	end
	if choice and choice > 0 then add("choice", choice) end
	for i = 1, (GetNumQuestRewards and GetNumQuestRewards() or 0) do add("reward", i) end
end







local function placement(G, link)
	local up, _, pct = G.IsUpgrade(link)
	if not up then return nil end
	local r = G.CompareToEquipped(link)
	local mainLink = G.Client.InventoryLink(MAIN)
	local main, info = mainLink and G.GetItemInfo(mainLink), G.GetItemInfo(link)
	if not (main and main.inv == TWO_HANDER and info and HAND[info.inv]) then return r and r.slot, pct end
	if HAND[info.inv] == OFF then return nil end


	local gain = r.flbis and r.delta or (r.score - r.old)
	if r.flbis then pct = r.pct else pct = r.old > 0 and gain / r.old * 100 or nil end
	if gain <= 0 or (pct and pct < (tonumber(ns.Get("gear.minUpgrade")) or 0)) then return nil end
	return HAND[info.inv], pct
end


Equip.Placement = placement



function Equip.Pending(id)
	if waiting and waiting.id == id then return true end
	for _, e in ipairs(expected) do
		if e.id == id then return true end
	end
	for _, link in ipairs(landed) do
		if itemID(link) == id then return true end
	end
	return false
end






local function wear()
	local G = QoL.On("rewardEquip") and gear()
	while G and C_Item and C_Item.EquipItemByName and #landed > 0 do
		local link = tremove(landed, 1)
		local slot, pct = placement(G, link)
		if slot then
			local this = { id = itemID(link), slot = slot, link = link, pct = pct }
			waiting = this
			C_Item.EquipItemByName(link, slot)
			ns.After(WAIT, function()
				if waiting == this then waiting = nil; QoL.Secure("rewardEquip", wear) end
			end)
			return
		end
	end
	wipe(landed)
end

local function onBags()
	if #expected == 0 then return end
	local now, keep = GetTime(), {}
	for _, e in ipairs(expected) do
		if now - e.at <= WAIT then
			if Client.ItemCount(e.id) > e.before then
				landed[#landed + 1] = e.link
			else
				keep[#keep + 1] = e
			end
		end
	end
	expected = keep
	if #landed > 0 and not waiting then QoL.Secure("rewardEquip", wear) end
end



local function onEquipment()
	local G = ns.Gear
	if not (waiting and G and itemID(G.Client.InventoryLink(waiting.slot)) == waiting.id) then return end
	local done = waiting
	waiting = nil
	local gain = done.pct and G.GainText and (G.GainText(done.pct))
	ns.Notice(gain and format(L["Wearing %s (%s)."], done.link, gain) or format(L["Wearing %s."], done.link))
	if #landed > 0 then QoL.Secure("rewardEquip", wear) end
end

if hooksecurefunc and GetQuestReward then hooksecurefunc("GetQuestReward", onReward) end
ns.RegisterEvent("BAG_UPDATE_DELAYED", onBags)
ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", onEquipment)
