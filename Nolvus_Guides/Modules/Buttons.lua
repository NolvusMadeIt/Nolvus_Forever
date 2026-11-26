-- Nolvus Guides: floating use-item and target buttons.
-- Both are SecureActionButtonTemplate (Forever's own secure template) so a click
-- uses the item or targets the NPC. Attributes are only set out of combat.
-- Art is the game's item icon, cooldown swipe, and checkbox/button textures.
local _, NG = ...

local SIZE = 36
local itemBtn, targetBtn
local pending

local function combat()
	return InCombatLockdown and InCombatLockdown()
end

local function tip(self)
	if not self.tipTitle then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if self.itemID or self.itemName then
		if self.itemID and GameTooltip.SetItemByID then
			GameTooltip:SetItemByID(self.itemID)
		elseif self.itemName and GameTooltip.SetHyperlink then
			-- Prefer the item tooltip when we have an ID; otherwise just the name.
			GameTooltip:AddLine(self.itemName)
			GameTooltip:Show()
			return
		else
			GameTooltip:AddLine(self.tipTitle)
		end
	else
		GameTooltip:AddLine(self.tipTitle)
	end
	GameTooltip:Show()
end

local function makeDrag(frame, posName)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") and not combat() then self:StartMoving() end
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition(posName, self)
	end)
	frame:SetClampedToScreen(true)
end

local function makeSecure(name, posName, defPoint, defX, defY)
	local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints()
	b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.count:SetPoint("BOTTOMRIGHT", -1, 1)
	b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.label:SetPoint("TOP", b, "BOTTOM", 0, -2)
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	makeDrag(b, posName)
	NG:RestorePosition(posName, b, defPoint, defX, defY)
	b:Hide()
	return b
end

local function setItem(item, name, charges)
	if combat() then pending = true; return end
	if not (item and NG:Get("itemButton") and not NG:IsSuppressed()) then
		itemBtn:SetAttribute("type", nil)
		itemBtn:Hide()
		return
	end
	local icon
	if type(item) == "number" and C_Item and C_Item.GetItemIconByID then
		icon = C_Item.GetItemIconByID(item)
	elseif C_Item and C_Item.GetItemIconByID then
		icon = C_Item.GetItemIconByID(item)
	end
	itemBtn.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	itemBtn:SetAttribute("type", "item")
	itemBtn:SetAttribute("item", item)
	itemBtn.itemID = type(item) == "number" and item or nil
	itemBtn.itemName = name or tostring(item)
	itemBtn.tipTitle = itemBtn.itemName
	local count = charges
	if (not count or count == 0) and C_Item and C_Item.GetItemCount then
		count = C_Item.GetItemCount(item)
	end
	if count and count > 1 then
		itemBtn.count:SetText(count)
	else
		itemBtn.count:SetText("")
	end
	itemBtn.label:SetText("")
	itemBtn:Show()
end

local function setTarget(name)
	if combat() then pending = true; return end
	if not (name and name ~= "" and NG:Get("targetButton") and not NG:IsSuppressed()) then
		targetBtn:SetAttribute("type", nil)
		targetBtn:Hide()
		return
	end
	local macro = NG:Get("targetMacro")
	if type(macro) == "string" and macro:gsub("%s", "") ~= "" then
		macro = macro:gsub("%%n", name)
	else
		macro = "/targetexact " .. name
	end
	targetBtn:SetAttribute("type", "macro")
	targetBtn:SetAttribute("macrotext", macro)
	targetBtn.icon:SetTexture("Interface\\Minimap\\Tracking\\Target")
	targetBtn.tipTitle = name
	targetBtn.label:SetText(name)
	targetBtn.itemID, targetBtn.itemName = nil, nil
	targetBtn.count:SetText("")
	if NG:Get("targetInRange") then
		-- Shown when the named unit is already your target or a friendly/nearby nameplate
		-- exists; otherwise stay hidden. Distance to a named NPC is not a Forever API.
		local show = UnitExists("target") and UnitName("target") == name
		targetBtn:SetShown(show)
	else
		targetBtn:Show()
	end
end

local function refresh()
	if not (itemBtn and targetBtn) then return end
	if combat() then pending = true; return end
	local item, name, charges
	if NG.CurrentUseItem then item, name, charges = NG:CurrentUseItem() end
	setItem(item, name, charges)
	local npc
	if NG.CurrentNpcName then npc = NG:CurrentNpcName() end
	setTarget(npc)
end

local acc = 0
local function onUpdate(_, dt)
	acc = acc + dt
	if acc < 0.2 then return end
	acc = 0
	if itemBtn:IsShown() and itemBtn.itemID or (itemBtn:IsShown() and itemBtn.itemName) then
		local key = itemBtn.itemID or itemBtn.itemName
		if key and C_Item and C_Item.GetItemCooldown and CooldownFrame_Set then
			local start, duration, enable = C_Item.GetItemCooldown(key)
			CooldownFrame_Set(itemBtn.cd, start or 0, duration or 0, (enable and 1) or 0)
		end
	end
	if NG:Get("targetInRange") and not combat() then
		local npc = NG.CurrentNpcName and NG:CurrentNpcName()
		if npc then
			targetBtn:SetShown(UnitExists("target") and UnitName("target") == npc)
		end
	end
end

function NG:RefreshButtons()
	refresh()
end

NG:AddModule("Buttons", function()
	itemBtn = makeSecure("NolvusGuidesItemButton", "itemButton", "CENTER", -80, -40)
	targetBtn = makeSecure("NolvusGuidesTargetButton", "targetButton", "CENTER", 80, -40)
	itemBtn:SetScript("OnUpdate", onUpdate)
	refresh()
	NG:On("PLAYER_REGEN_ENABLED", function()
		if pending then pending = nil; refresh() end
	end)
	NG:On("PLAYER_ENTERING_WORLD", refresh)
	NG:Watch({
		"itemButton", "targetButton", "targetMacro", "targetInRange",
		"lockFrames", "standby", "hideInRaid", "suppressed",
		"position:itemButton", "position:targetButton",
	}, function(key)
		if key == "position:itemButton" then NG:RestorePosition("itemButton", itemBtn, "CENTER", -80, -40) end
		if key == "position:targetButton" then NG:RestorePosition("targetButton", targetBtn, "CENTER", 80, -40) end
		refresh()
	end)
end)
