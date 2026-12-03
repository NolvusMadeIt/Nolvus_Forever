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

local itemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
local itemCooldown = (C_Item and C_Item.GetItemCooldown) or (C_Container and C_Container.GetItemCooldown) or GetItemCooldown

-- The game's plain icon button look: the icon edge to edge (its baked-in rim cut off), a thin dark
-- edge right at the border, the game's pushed and hover art. No slot frame, backing or rim.
local function hideArt(t)
	if t and t.SetAlpha then t:SetAlpha(0) end
	if t and t.Hide then t:Hide() end
end
local function actionArt(b)
	b.icon:ClearAllPoints()
	b.icon:SetAllPoints(b)
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local mask = b.IconMask
	if mask and b.icon.RemoveMaskTexture then pcall(b.icon.RemoveMaskTexture, b.icon, mask) end
	hideArt(mask)
	-- the template's slot art and frame
	for _, key in ipairs({ "SlotBackground", "SlotArt", "Border", "FlyoutBorderShadow", "NewActionTexture", "SpellHighlightTexture" }) do
		hideArt(b[key])
	end
	if b.SetNormalTexture then b:SetNormalTexture("") end
	hideArt(b.GetNormalTexture and b:GetNormalTexture())
	if b.SetCheckedTexture then b:SetCheckedTexture("") end
	b:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
	local pushed = b:GetPushedTexture()
	if pushed then pushed:ClearAllPoints() pushed:SetAllPoints(b) end
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	local hi = b:GetHighlightTexture()
	if hi then hi:ClearAllPoints() hi:SetAllPoints(b) end
	-- the thin dark edge (1 px each side, over the icon)
	b.edges = b.edges or {}
	for i, pts in ipairs({ { "TOPLEFT", "TOPRIGHT", "h" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "h" }, { "TOPLEFT", "BOTTOMLEFT", "v" }, { "TOPRIGHT", "BOTTOMRIGHT", "v" } }) do
		local e = b.edges[i] or b:CreateTexture(nil, "OVERLAY", nil, 1)
		b.edges[i] = e
		e:SetColorTexture(0.12, 0.12, 0.12, 1)
		e:ClearAllPoints()
		e:SetPoint(pts[1], b, pts[1], 0, 0)
		e:SetPoint(pts[2], b, pts[2], 0, 0)
		if pts[3] == "h" then e:SetHeight(1) else e:SetWidth(1) end
	end
end

-- The step button: the game's own action button (its frame, icon border, highlight, pushed art,
-- cooldown and count) with a solid icon that is never see-through. Item steps use the item; NPC
-- steps show the NPC's portrait and a click targets them; object steps show what to look for.
local STEP_ICON_TALK = "Interface\\GossipFrame\\GossipGossipIcon"
local STEP_ICON_OBJECT = "Interface\\Icons\\INV_Box_01"
local STEP_ICON_UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"

-- The portrait camera, as unit frames use it: head and shoulders, face centred and turned to us.
-- The model resets its camera when it finishes loading or is shown, so this runs again then.
local function portraitCamera(m)
	pcall(m.SetPosition, m, 0, 0, 0)
	pcall(m.SetFacing, m, 0)
	pcall(m.SetCamDistanceScale, m, 1)
	pcall(m.SetPortraitZoom, m, 1)
end

local function makeStepButton(name, posName, defPoint, defX, defY)
	local ok, b = pcall(CreateFrame, "CheckButton", name, UIParent, "SecureActionButtonTemplate, ActionButtonTemplate")
	if not ok or not b then
		if _G[name] and _G[name].Hide then _G[name]:Hide() end
		return nil
	end
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp")
	b.icon = b.icon or _G[name .. "Icon"]
	b.cd = b.cooldown or _G[name .. "Cooldown"]
	b.count = b.Count or _G[name .. "Count"]
	if not (b.icon and b.cd and b.count) then b:Hide() return nil end
	local hot = b.HotKey or _G[name .. "HotKey"]
	if hot then hot:SetText("") hot:Hide() end
	local nm = b.Name or _G[name .. "Name"]
	if nm then nm:SetText("") nm:Hide() end
	b.Border = b.Border or _G[name .. "Border"]
	b.SlotBackground = b.SlotBackground or _G[name .. "SlotBackground"]
	-- the icon fills the whole button at every size, edge to edge (actionArt)
	actionArt(b)
	b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.label:SetPoint("TOP", b, "BOTTOM", 0, -2)
	-- the NPC's portrait (the same creature model the NPC & Tips window uses)
	b.portrait = CreateFrame("PlayerModel", nil, b)
	b.portrait:SetPoint("TOPLEFT", b.icon, "TOPLEFT", 2, -2)
	b.portrait:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", -2, 2)
	b.portrait:EnableMouse(false)
	pcall(b.portrait.SetScript, b.portrait, "OnModelLoaded", portraitCamera)
	b.portrait:SetScript("OnShow", portraitCamera)
	b.portrait:SetScript("OnSizeChanged", portraitCamera)
	b.portrait:Hide()
	-- (a check button: never stay pressed in)
	b:HookScript("PostClick", function(self) self:SetChecked(false) end)
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	makeDrag(b, posName)
	NG:RestorePosition(posName, b, defPoint, defX, defY)
	b:Hide()
	return b
end

-- Is this unit (target or mouseover) the step's NPC? By the creature id in its GUID, else by name.
local function unitIsStepNpc(unit, npcId, npcName)
	if not (UnitExists and UnitExists(unit)) or (UnitIsPlayer and UnitIsPlayer(unit)) then return false end
	local guid = UnitGUID and UnitGUID(unit)
	local id = type(guid) == "string" and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
	if npcId and id then return id == npcId end
	return npcName ~= nil and UnitName(unit) == npcName
end

-- NPC picture: the game's own flat portrait once the NPC is targeted or under the mouse (kept for
-- the rest of the step); until then a 3D head-and-shoulders model; the talk icon behind both.
local function stepPortrait(npcId, npcName)
	local m = itemBtn.portrait
	if not (npcId or npcName) then
		if m and m:IsShown() then pcall(m.ClearModel, m) m:Hide() end
		itemBtn.portraitKey, itemBtn.flatKey, itemBtn.npcId, itemBtn.npcName = nil, nil, nil, nil
		return
	end
	local key = tostring(npcId or npcName)
	itemBtn.npcId, itemBtn.npcName = npcId, npcName
	if itemBtn.flatKey ~= key and SetPortraitTexture then
		for _, unit in ipairs({ "target", "mouseover" }) do
			if unitIsStepNpc(unit, npcId, npcName) then
				SetPortraitTexture(itemBtn.icon, unit)
				itemBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				itemBtn.flatKey = key
				break
			end
		end
	end
	if itemBtn.flatKey == key then
		if m and m:IsShown() then pcall(m.ClearModel, m) m:Hide() end
		itemBtn.portraitKey = nil
		return
	end
	itemBtn.flatKey = nil
	itemBtn.icon:SetTexture(STEP_ICON_TALK)
	itemBtn.icon:SetTexCoord(0, 1, 0, 1)
	if not m then return end
	if not npcId then m:Hide() itemBtn.portraitKey = nil return end
	if itemBtn.portraitKey == key and m:IsShown() then return end
	itemBtn.portraitKey = key
	m:Show()
	pcall(m.ClearModel, m)
	if pcall(m.SetCreature, m, npcId) then
		portraitCamera(m)
	else
		m:Hide()
	end
end

-- No saved spot yet: beside the guide window, on its inward side under the Statistics tab
local function placeByTracker()
	if combat() or NG.db.positions.itemButton then return end
	local host = NG.window
	if not (host and host:IsShown() and host:GetLeft() and host:GetTop()) then return end
	local hs, bs = host:GetEffectiveScale(), itemBtn:GetEffectiveScale()
	local cx, sw = host:GetCenter(), UIParent:GetWidth() * UIParent:GetEffectiveScale() / hs
	itemBtn:ClearAllPoints()
	local top = (host:GetTop() - 64) * hs / bs
	if cx and sw and cx < sw / 2 then
		itemBtn:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (host:GetRight() + 14) * hs / bs, top)
	else
		itemBtn:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", (host:GetLeft() - 14) * hs / bs, top)
	end
end

local function hideStep()
	itemBtn:SetAttribute("type", nil)
	itemBtn:SetAttribute("item", nil)
	itemBtn:SetAttribute("macrotext", nil)
	stepPortrait(nil)
	itemBtn:Hide()
end

-- NPC steps (talk, accept, turn in): the NPC's portrait; a click targets them. Object steps:
-- what to look for (the arrow already points there).
local function setStepNpc()
	local info = NG.CurrentStepInfo and NG:CurrentStepInfo()
	local npc = info and not info.kill and info.npcName
	if npc and npc ~= "" then
		itemBtn:SetAttribute("type", "macro")
		itemBtn:SetAttribute("item", nil)
		itemBtn:SetAttribute("macrotext", "/cleartarget\n/targetexact " .. npc)
		itemBtn.itemID, itemBtn.itemName = nil, nil
		itemBtn.tipTitle = npc .. "\n|cffffffffClick to target.|r"
		itemBtn.count:SetText("")
		itemBtn.label:SetText("")
		placeByTracker()
		itemBtn:Show()
		-- (after showing: a model set up while hidden comes out badly framed)
		stepPortrait(info.npcId, npc)
		return true
	end
	local obj = NG.CurrentStepObject and NG:CurrentStepObject()
	if obj and obj ~= "" then
		itemBtn:SetAttribute("type", nil)
		itemBtn:SetAttribute("item", nil)
		itemBtn:SetAttribute("macrotext", nil)
		itemBtn.icon:SetTexture(STEP_ICON_OBJECT)
		itemBtn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		stepPortrait(nil)
		itemBtn.itemID, itemBtn.itemName = nil, nil
		itemBtn.tipTitle = (obj:gsub("%+$", "")) .. "\n|cffffffffThe arrow points at it.|r"
		itemBtn.count:SetText("")
		itemBtn.label:SetText("")
		placeByTracker()
		itemBtn:Show()
		return true
	end
	return false
end

local function setItem(item, name, charges, iconHint)
	if combat() then pending = true; return end
	if not (NG:Get("itemButton") and not NG:IsSuppressed()) then return hideStep() end
	-- only while the item is in the bags (a quest hands it over first)
	local have = item and itemCount and itemCount(item) or 0
	if not (item and have > 0) then
		if setStepNpc() then return end
		return hideStep()
	end
	stepPortrait(nil)
	itemBtn:SetAttribute("macrotext", nil)
	itemBtn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local icon
	if type(item) == "number" and C_Item and C_Item.GetItemIconByID then
		icon = C_Item.GetItemIconByID(item)
	elseif C_Item and C_Item.GetItemIconByID then
		icon = C_Item.GetItemIconByID(item)
	end
	if not icon and GetItemIcon then icon = GetItemIcon(item) end
	itemBtn.icon:SetTexture(icon or iconHint or STEP_ICON_UNKNOWN)
	itemBtn:SetAttribute("type", "item")
	itemBtn:SetAttribute("item", item)
	itemBtn.itemID = type(item) == "number" and item or nil
	itemBtn.itemName = name or tostring(item)
	itemBtn.tipTitle = itemBtn.itemName
	local count = charges
	if not count or count == 0 then count = have end
	if count and count > 1 then
		itemBtn.count:SetText(count)
	else
		itemBtn.count:SetText("")
	end
	itemBtn.label:SetText("")
	placeByTracker()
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

-- size 1-10: each step is a tenth more or less, 5 is the normal size (out of combat only)
local function sizeScale(key)
	local s = tonumber(NG:Get(key)) or 5
	return ((s - 1) / 10 + 1) / 1.4
end
local function applySizes()
	if not (itemBtn and targetBtn) or combat() then return end
	itemBtn:SetScale(sizeScale("itemButtonSize"))
	targetBtn:SetScale(sizeScale("targetButtonSize"))
end

local function refresh()
	if not (itemBtn and targetBtn) then return end
	if combat() then pending = true; return end
	applySizes()
	local item, name, charges, iconHint
	if NG.CurrentUseItem then item, name, charges, iconHint = NG:CurrentUseItem() end
	setItem(item, name, charges, iconHint)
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
		if key and itemCooldown and CooldownFrame_Set then
			local start, duration, enable = itemCooldown(key)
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
	itemBtn = makeStepButton("NolvusGuidesItemButton", "itemButton", "CENTER", -80, -40)
	if not itemBtn then
		-- (no action button template in this client: the plain button with the action art)
		itemBtn = makeSecure("NolvusGuidesItemButton", "itemButton", "CENTER", -80, -40)
		actionArt(itemBtn)
	end
	targetBtn = makeSecure("NolvusGuidesTargetButton", "targetButton", "CENTER", 80, -40)
	itemBtn:SetScript("OnUpdate", onUpdate)
	refresh()
	-- the item arrives (or is used up) after the step is shown: look again when the bags change
	NG:On("BAG_UPDATE_DELAYED", refresh)
	NG:On("PLAYER_REGEN_ENABLED", function()
		if pending then pending = nil; refresh() end
	end)
	NG:On("PLAYER_ENTERING_WORLD", refresh)
	-- the step's NPC targeted or under the mouse: switch to the game's own portrait of them
	local function npcSeen()
		if itemBtn:IsShown() and itemBtn.npcName then stepPortrait(itemBtn.npcId, itemBtn.npcName) end
	end
	NG:On("PLAYER_TARGET_CHANGED", npcSeen)
	NG:On("UPDATE_MOUSEOVER_UNIT", npcSeen)
	NG:Watch({
		"itemButton", "targetButton", "targetMacro", "targetInRange", "itemButtonSize", "targetButtonSize",
		"lockFrames", "standby", "hideInRaid", "suppressed",
		"position:itemButton", "position:targetButton",
	}, function(key)
		if key == "itemButtonSize" or key == "targetButtonSize" then applySizes() end
		if key == "position:itemButton" then NG:RestorePosition("itemButton", itemBtn, "CENTER", -80, -40) end
		if key == "position:targetButton" then NG:RestorePosition("targetButton", targetBtn, "CENTER", 80, -40) end
		refresh()
	end)
end)
