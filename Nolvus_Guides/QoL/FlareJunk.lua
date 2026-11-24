local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL

---------------------------------------------------------------------------
-- DELETE JUNK WHEN FULL (FlareUI's JunkDelete.lua, MIT)
-- With the bags full, clicking an item in the loot window first deletes the grey item worth the least
-- at a vendor (its whole stack), so the click loots into the freed slot. The game takes an item delete
-- from addon code only inside a click, so this runs in the loot button's PreClick, before Blizzard's
-- own OnClick loots. Never in a fight, never with something on the cursor, never when the loot would
-- stack or fit in a free special bag slot anyway. Shift-click is Blizzard's. Nolvus additions: an item
-- a guide quest needs, or one you marked Keep, is never picked.
---------------------------------------------------------------------------

local Flare = QoL.Flare
local Junk = {}
QoL.FlareJunk = Junk

ns.RegisterDefaults("qol", { flareDeleteJunk = false })

local BAGS = { 0, 1, 2, 3, 4 }   -- the backpack and the four bags (not the bank, not the keyring)

local function on() return Flare.On("flareDeleteJunk", "tweaks", "deleteJunkWhenFull") end

local function hasRoomFor(itemID)
	local family = itemID and C_Item.GetItemFamily and C_Item.GetItemFamily(itemID) or 0
	for _, bag in ipairs(BAGS) do
		local free, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
		if free and free > 0 then
			if not bagFamily or bagFamily == 0 then return true end
			if family and bit.band(family, bagFamily) ~= 0 then return true end
		end
	end
	if not itemID then return false end
	local maxStack = C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID) or 1
	if (maxStack or 1) <= 1 then return false end
	for _, bag in ipairs(BAGS) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID == itemID and (info.stackCount or 1) < maxStack then return true end
		end
	end
	return false
end

local function keep(id)
	local Marks = QoL.Marks
	if Marks and Marks.Protected and Marks.Protected(id) then return true end
	local Q = ns.QuestDB
	return Q and Q.IsItemNeeded and Q.IsItemNeeded(id) and true or false
end

-- the grey stack worth least at a vendor (an item the game hasn't loaded yet is passed over)
local function cheapestJunk()
	local best, bestBag, bestSlot
	for _, bag in ipairs(BAGS) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.quality == Enum.ItemQuality.Poor and not info.isLocked and info.itemID and not keep(info.itemID) then
				local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
				if not (quest and (quest.isQuestItem or quest.questID)) then
					local price
					if info.hasNoValue then
						price = 0
					else
						local sell = select(11, C_Item.GetItemInfo(info.itemID))
						if sell then price = sell * (info.stackCount or 1) end
					end
					if price and (not best or price < best.price) then
						best = { price = price, itemID = info.itemID, link = info.hyperlink }
						bestBag, bestSlot = bag, slot
					end
				end
			end
		end
	end
	return best, bestBag, bestSlot
end
Junk.Cheapest = cheapestJunk

function Junk.BeforeLootSlot(index)
	if not on() or InCombatLockdown() or GetCursorInfo() or IsModifiedClick() then return end
	if not index or GetLootSlotType(index) ~= Enum.LootSlotType.Item then return end
	local link = GetLootSlotLink(index)
	local itemID = link and C_Item.GetItemInfoInstant(link)
	if hasRoomFor(itemID) then return end
	local junk, bag, slot = cheapestJunk()
	if not junk then return end
	C_Container.PickupContainerItem(bag, slot)
	local kind, cursorID = GetCursorInfo()
	if kind == "item" and cursorID == junk.itemID then
		DeleteCursorItem()
		Flare.Note(string.format(L["Deleted %s to make room."], junk.link or ""))
	elseif CursorHasItem() then
		ClearCursor()
	end
end

local function beforeLootClick(button)
	local element = button:GetParent()
	Junk.BeforeLootSlot(element and element.GetSlotIndex and element:GetSlotIndex())
end

-- each loot button once, as the loot window's list makes it
local hooked = setmetatable({}, { __mode = "k" })
local function onAcquired(a, b)
	local frame = (type(b) == "table" and b.Item) and b or a
	local item = type(frame) == "table" and frame.Item
	if not item or hooked[item] then return end
	hooked[item] = true
	item:HookScript("PreClick", beforeLootClick)
end

ns.OnLogin(function()
	local box = _G.LootFrame and _G.LootFrame.ScrollBox
	if not (box and ScrollUtil and ScrollUtil.AddAcquiredFrameCallback) then return end
	ScrollUtil.AddAcquiredFrameCallback(box, onAcquired, Junk, true)
end)
