-- Nolvus Guides: gear advice on item tooltips.
-- Compares the item level of an item you could wear with what you have on in that slot
-- (C_Item.GetDetailedItemLevelInfo). No stat weights: Nolvus has no stat-weight data.
-- Items the tooltip marks in red (wrong armour type, level too high, ...) are skipped.
local _, NG = ...

local SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
	INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
	INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
	INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
	INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
	INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18, 16 },
	INVTYPE_RANGEDRIGHT = { 18, 16 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

local function ilvl(link)
	if not (link and C_Item and C_Item.GetDetailedItemLevelInfo) then return nil end
	local ok, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
	return ok and tonumber(lvl) or nil
end

local function isRed(fs)
	if not (fs and fs:IsShown() and fs:GetText()) then return false end
	local r, g, b = fs:GetTextColor()
	return r and r > 0.95 and g < 0.2 and b < 0.2
end

local function hasRed(tooltip)
	local name = tooltip:GetName()
	if not name then return false end
	for i = 2, tooltip:NumLines() or 0 do
		if isRed(_G[name .. "TextLeft" .. i]) or isRed(_G[name .. "TextRight" .. i]) then return true end
	end
	return false
end

local function onItem(tooltip)
	if not NG:Get("gearUpgrade") then return end
	-- When the stat-weight advisor already writes its line for this class, skip the item-level line.
	local G = NG.Legacy and NG.Legacy.Gear
	if G and G.IsEnabled() and NG:Get("gear.tooltip") and G.GetWeights and G.GetWeights() then return end
	if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
	if not tooltip.GetItem then return end
	local _, link = tooltip:GetItem()
	if not link or not (C_Item and C_Item.GetItemInfoInstant) then return end
	local _, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
	local slots = equipLoc and SLOTS[equipLoc]
	if not slots or hasRed(tooltip) then return end
	local mine = ilvl(link)
	if not mine then return end
	-- Compare against the weakest item in the slots it can go in.
	local worst, empty
	for _, slot in ipairs(slots) do
		local have = GetInventoryItemLink and GetInventoryItemLink("player", slot)
		if not have then
			empty = true
		else
			if have == link then return end
			local l = ilvl(have)
			if l and (not worst or l < worst) then worst = l end
		end
	end
	if empty then
		tooltip:AddLine("Nolvus: upgrade (empty slot)", 0.1, 1, 0.1)
	elseif worst and mine > worst then
		tooltip:AddLine(string.format("Nolvus: item level upgrade (+%d)", mine - worst), 0.1, 1, 0.1)
	else
		return
	end
	tooltip:Show()
end

NG:AddModule("Gear", function()
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItem)
	end
end)
