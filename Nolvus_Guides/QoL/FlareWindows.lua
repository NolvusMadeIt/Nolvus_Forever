local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL

---------------------------------------------------------------------------
-- MORE QUALITY OF LIFE (FlareUI's Modules/Tweaks.lua §3, §12, §15, §16b, §17, §17b, ZoneText.lua and
-- GamepadMode.lua, MIT): Move Any Window, the Mail Address Book, Grey Out Known Items, Enhanced Vendor
-- Purchases, the Wider Vendor Window, the pet food paw, zone levels on the world map, UI scale, the
-- zone text font, the Edit Mode layout per input mode, the Gamepad mode prompt and controller rumble.
-- Messages go to the top of the screen, never the chat.
---------------------------------------------------------------------------

local Flare = QoL.Flare
local W = {}
QoL.FlareWindows = W

ns.RegisterDefaults("qol", {
	moveWindows = true, mailBook = false, merchantKnown = false, bulkBuy = false, merchantWide = false,
	petFood = false, zoneLevels = false, uiScale = "off", uiScaleCustom = 1, zoneTextFont = "default",
	layoutPerMode = true, gamepadPrompt = false, rumbleAlerts = false, rumbleProcs = false,
})

local function on(key) return QoL.On(key) end
local function gamepad() return ns.GamepadUI and ns.GamepadUI() or false end
local canAccess = rawget(_G, "canaccessvalue") or function() return true end
local function store(name)
	local db = ns.DB()
	if type(db[name]) ~= "table" then db[name] = {} end
	return db[name]
end

local changed = {}
local function onChange(keys, fn)
	for _, k in ipairs(keys) do
		local list = changed["qol." .. k] or {}
		list[#list + 1] = fn
		changed["qol." .. k] = list
	end
end
ns.On("SETTING_CHANGED", function(path)
	if path == "qol" or path == "" then
		local done = {}
		for _, list in pairs(changed) do
			for _, fn in ipairs(list) do
				if not done[fn] then done[fn] = true fn() end
			end
		end
	elseif changed[path] then
		for _, fn in ipairs(changed[path]) do fn() end
	end
end)

---------------------------------------------------------------------------
-- A small window of our own with a secure button: the game lets a macro press do what addon code
-- may not (switching the Gamepad UI, an Edit Mode layout with a reload).
---------------------------------------------------------------------------

local ask
local Ask
function Ask(text, yes, no, macro, onYes, onNo, onPad)
	if InCombatLockdown() then return false end
	if not ask then
		ask = CreateFrame("Frame", "NolvusAskFrame", UIParent, "BackdropTemplate")
		ask:SetSize(380, 130)
		ask:SetPoint("TOP", UIParent, "TOP", 0, -160)
		ask:SetFrameStrata("DIALOG")
		ask:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		ask.text = ask:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		ask.text:SetPoint("TOPLEFT", 16, -16)
		ask.text:SetPoint("TOPRIGHT", -16, -16)
		ask.text:SetJustifyH("CENTER")
		ask.yes = CreateFrame("Button", "NolvusAskYes", ask, "SecureActionButtonTemplate,UIPanelButtonTemplate")
		ask.yes:SetSize(140, 24)
		ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -6, 14)
		ask.yes:RegisterForClicks("AnyUp", "AnyDown")
		ask.yes:SetAttribute("type", "macro")
		ask.yes:HookScript("OnClick", function()
			local fn = ask.onYes
			ask.onNo = nil
			ask:Hide()
			if fn then fn() end
		end)
		ask.no = CreateFrame("Button", nil, ask, "UIPanelButtonTemplate")
		ask.no:SetSize(140, 24)
		ask.no:SetPoint("BOTTOMLEFT", ask, "BOTTOM", 6, 14)
		ask.no:SetScript("OnClick", function() ask:Hide() end)
		ask:SetScript("OnHide", function()
			local fn = ask.onNo
			ask.onNo, ask.onYes, ask.onPad = nil, nil, nil
			if fn then fn() end
		end)
		ask:RegisterEvent("PLAYER_REGEN_DISABLED")
		ask:SetScript("OnEvent", function() ask:Hide() end)
		if ask.EnableGamePadButton then
			ask:SetScript("OnGamePadButtonDown", function(_, button)
				if button == "PAD1" and ask.onPad then
					local fn = ask.onPad
					ask.onNo = nil
					ask:Hide()
					fn()
				elseif button == "PAD2" then
					ask:Hide()
				end
			end)
		end
		tinsert(UISpecialFrames, "NolvusAskFrame")
	end
	ask:Hide()
	ask.text:SetText(text)
	ask:SetHeight(ask.text:GetStringHeight() + 70)
	ask.yes:SetText(yes)
	-- (no second label: a one-button notice)
	ask.no:SetText(no or "")
	ask.no:SetShown(no ~= nil)
	ask.yes:ClearAllPoints()
	if no ~= nil then
		ask.yes:SetPoint("BOTTOMRIGHT", ask, "BOTTOM", -6, 14)
	else
		ask.yes:SetPoint("BOTTOM", ask, "BOTTOM", 0, 14)
	end
	ask.yes:SetAttribute("macrotext", macro)
	ask.onYes, ask.onNo, ask.onPad = onYes, onNo, onPad
	if ask.EnableGamePadButton then ask:EnableGamePadButton(onPad ~= nil) end
	ask:Show()
	return true
end
W.Ask = Ask

---------------------------------------------------------------------------
-- (W.Ask is used by QoL/FlareSync.lua)
-- MOVE ANY WINDOW (Flare §3): every UIPanelWindows panel (plus bags and a few other windows) drags by
-- its header; Ctrl+wheel scales, Shift+right-click resets the position, Ctrl+right-click the size.
-- Saved per window name, account-wide, and put back after Blizzard's panel manager places it. Hooks
-- can't be undone: switched off (or in the Gamepad UI) it stands still and windows go back to
-- Blizzard's places as they next open.
---------------------------------------------------------------------------

local MIN_SCALE, MAX_SCALE, SCALE_STEP = 0.5, 2.0, 0.1
local MOVE_EXCLUDED = {
	EditModeManagerFrame = true, GameMenuFrame = true, SettingsPanel = true, HelpFrame = true,
	ChatConfigFrame = true, StaticPopup1 = true, LootFrame = true,
}
local moveFrames, movePending, setupPending = {}, {}, {}
local moveApplyQueued, moveDragWatch, moveStarted = false, nil, false

local function moveOff() return not on("moveWindows") or gamepad() end
local function frameStore(name, create)
	local frames = store("movedFrames")
	if create and not frames[name] then frames[name] = {} end
	return frames[name]
end
local function canTouch(frame) return not (InCombatLockdown() and frame:IsProtected()) end
local function isMaximized(frame) return frame.IsMaximized and frame:IsMaximized() and true or false end

local function applySaved(frame)
	if moveOff() or isMaximized(frame) then return end
	local s = frameStore(frame.moveName)
	if not s then return end
	if not canTouch(frame) then movePending[frame] = true return end
	if s.scale and frame:GetScale() ~= s.scale then frame:SetScale(s.scale) end
	if s.point then
		frame:ClearAllPoints()
		frame:SetPoint(s.point, UIParent, s.relativePoint or "BOTTOMLEFT", s.x or 0, s.y or 0)
	end
end

local function applyAll()
	if moveOff() then return end
	for _, frame in pairs(moveFrames) do
		if frame:IsShown() then applySaved(frame) end
	end
end

local function queueApplyAll()
	if moveApplyQueued or moveOff() then return end
	moveApplyQueued = true
	C_Timer.After(0, function()
		moveApplyQueued = false
		applyAll()
	end)
end
local function applyNowAndNext() applyAll() queueApplyAll() end

local function savePosition(frame)
	local s = frameStore(frame.moveName, true)
	local left, top = frame:GetLeft(), frame:GetTop()
	if not (left and top) then return end
	s.point, s.relativePoint = "TOPLEFT", "BOTTOMLEFT"
	s.x, s.y = math.floor(left + 0.5), math.floor(top + 0.5)
end

local function resetPosition(frame)
	local s = frameStore(frame.moveName)
	if s then s.point, s.relativePoint, s.x, s.y = nil, nil, nil, nil end
	if canTouch(frame) and UpdateUIPanelPositions then pcall(UpdateUIPanelPositions, frame) end
end

local function setFrameScale(frame, scale)
	scale = math.max(MIN_SCALE, math.min(MAX_SCALE, math.floor(scale * 100 + 0.5) / 100))
	if not canTouch(frame) then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	local old = frame:GetScale()
	frame:SetScale(scale)
	if left and top then
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / scale, top * old / scale)
	end
	local s = frameStore(frame.moveName, true)
	s.scale = scale ~= 1 and scale or nil
	savePosition(frame)
end

local function onDragStart(handle)
	local frame = handle.moveTarget or handle
	moveDragWatch:Hide()
	if moveOff() or frame.moveDragging or not canTouch(frame) or isMaximized(frame) then return end
	frame:SetMovable(true)
	frame:StartMoving()
	frame.moveDragging = true
	handle.bagDragged = true
end

moveDragWatch = CreateFrame("Frame")
moveDragWatch:Hide()
moveDragWatch:SetScript("OnUpdate", function(self)
	if not IsMouseButtonDown("LeftButton") then self:Hide() return end
	local x, y = GetCursorPosition()
	if x ~= self.x or y ~= self.y then onDragStart(self.handle) end
end)

local function onMouseDown(handle, button)
	if button ~= "LeftButton" or moveOff() then return end
	moveDragWatch.handle = handle
	moveDragWatch.x, moveDragWatch.y = GetCursorPosition()
	moveDragWatch:Show()
end

local function onDragStop(handle)
	local frame = handle.moveTarget or handle
	moveDragWatch:Hide()
	if not frame.moveDragging then return end
	frame.moveDragging = false
	frame:StopMovingOrSizing()
	savePosition(frame)
end

local function onMouseWheel(handle, delta)
	if moveOff() or not IsControlKeyDown() then return end
	local frame = handle.moveTarget or handle
	if isMaximized(frame) then return end
	setFrameScale(frame, frame:GetScale() + SCALE_STEP * delta)
end

local function toggleBagMenu(frame)
	local dropdown = frame.PortraitButton
	if not (dropdown and dropdown.OpenMenu) then return end
	if dropdown.IsMenuOpen and dropdown:IsMenuOpen() then pcall(dropdown.CloseMenu, dropdown) else pcall(dropdown.OpenMenu, dropdown) end
end

local function onMouseUp(handle, button)
	if button == "LeftButton" then onDragStop(handle) end
	if button ~= "RightButton" or moveOff() then return end
	local frame = handle.moveTarget or handle
	if IsShiftKeyDown() then resetPosition(frame) end
	if IsControlKeyDown() and canTouch(frame) then
		local s = frameStore(frame.moveName)
		if s then s.scale = nil end
		frame:SetScale(1)
		if s and s.point then savePosition(frame) end
	end
	if not IsShiftKeyDown() and not IsControlKeyDown() then toggleBagMenu(frame) end
end

local HEADER_HEIGHT, CLOSE_BUTTON_ROOM, TITLE_BUTTONS_ROOM = 26, 40, 60

local function setupHandle(frame, handle)
	if not handle or handle.moveHooked then return end
	handle.moveHooked = true
	handle.moveTarget = frame
	if handle.EnableMouse then handle:EnableMouse(true) end
	if handle.RegisterForDrag then handle:RegisterForDrag("LeftButton") end
	if handle ~= frame.moveStrip and handle.SetHitRectInsets then handle:SetHitRectInsets(0, TITLE_BUTTONS_ROOM, 0, 0) end
	handle:HookScript("OnMouseDown", onMouseDown)
	handle:HookScript("OnDragStart", onDragStart)
	handle:HookScript("OnDragStop", onDragStop)
	handle:HookScript("OnMouseUp", onMouseUp)
end

local wheelOnCtrl, wheelWatcher = {}, nil
local function updateWheels()
	local ctrl = IsControlKeyDown() and not moveOff()
	for frame in pairs(wheelOnCtrl) do
		if canTouch(frame) then frame:EnableMouseWheel(ctrl) end
	end
end

local function setupWheel(frame, target)
	if frame.moveWheelHooked or not frame.EnableMouseWheel then return end
	frame.moveWheelHooked = true
	frame.moveTarget = target or frame
	frame:HookScript("OnMouseWheel", onMouseWheel)
	if frame:IsMouseWheelEnabled() then return end
	wheelOnCtrl[frame] = true
	if not wheelWatcher then
		wheelWatcher = CreateFrame("Frame")
		wheelWatcher:RegisterEvent("MODIFIER_STATE_CHANGED")
		wheelWatcher:SetScript("OnEvent", function(_, _, key)
			if key == "LCTRL" or key == "RCTRL" then updateWheels() end
		end)
	end
end

local function headerHandle(frame)
	if frame.TitleContainer then return frame.TitleContainer end
	local border = frame.BorderFrame
	if type(border) == "table" and border.TitleContainer then return border.TitleContainer end
	if frame.moveStrip then return frame.moveStrip end
	local strip = CreateFrame("Frame", nil, frame)
	strip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -CLOSE_BUTTON_ROOM, 0)
	strip:SetHeight(HEADER_HEIGHT)
	strip:SetFrameLevel(frame:GetFrameLevel() + 2)
	frame.moveStrip = strip
	return strip
end

local function setupMovable(name)
	if moveOff() or moveFrames[name] or MOVE_EXCLUDED[name] then return end
	if name == "WorldMapFrame" and (C_AddOns.IsAddOnLoaded("OpenMap") or C_AddOns.IsAddOnLoaded("Leatrix_Maps")) then return end
	local frame = _G[name]
	if type(frame) ~= "table" or not frame.GetObjectType or not frame.StartMoving then return end
	if frame.IsForbidden and frame:IsForbidden() then return end
	if InCombatLockdown() and frame:IsProtected() then setupPending[name] = true return end
	setupPending[name] = nil
	frame.moveName = name
	moveFrames[name] = frame
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	setupHandle(frame, headerHandle(frame))
	setupWheel(frame)
	frame:HookScript("OnShow", function(f)
		applySaved(f)
		C_Timer.After(0, function() applySaved(f) end)
	end)
	if frame:IsShown() then applySaved(frame) end
	frame:HookScript("OnHide", function(f)
		if not f.moveDragging then return end
		if InCombatLockdown() and f:IsProtected() then f.moveDragging = false return end
		onDragStop(f)
	end)
end

local EXTRA_WINDOWS = {
	"TimeManagerFrame", "OpenMailFrame", "StableFrame", "PetStableFrame", "GroupLootHistoryFrame",
	"LFGParentFrame", "ModelPreviewFrame", "CinematicsMenu", "CooldownViewerSettings",
}
local LFG_PAGES = { "LFGBrowseFrame", "LFGListingFrame", "LFGWhoListFrame" }

local function setupLFGPages()
	local parent = moveFrames.LFGParentFrame
	if not parent then return end
	for _, name in ipairs(LFG_PAGES) do
		local page = _G[name]
		if type(page) == "table" and page.TitleContainer then
			setupHandle(parent, page.TitleContainer)
			setupWheel(page, parent)
		end
	end
end

local function reattachLFGPage(page)
	local parent = _G.LFGParentFrame
	if not parent or not canTouch(page) then return end
	local _, relativeTo = page:GetPoint(1)
	if relativeTo == parent and not page:IsUserPlaced() then return end
	local movable = page:IsMovable()
	page:SetMovable(true)
	page:SetUserPlaced(false)
	page:SetMovable(movable)
	page:ClearAllPoints()
	page:SetAllPoints(parent)
end

local function scanPanels()
	if type(UIPanelWindows) == "table" then
		for name in pairs(UIPanelWindows) do setupMovable(name) end
	end
	for _, name in ipairs(EXTRA_WINDOWS) do setupMovable(name) end
	setupLFGPages()
end

local function bagRouterDown(router) router.bagDragged = nil end
local function bagRouterDrag(router)
	router.bagDragged = true
	local dropdown = router.moveTarget and router.moveTarget.PortraitButton
	if dropdown and dropdown.IsMenuOpen and dropdown:IsMenuOpen() then pcall(dropdown.CloseMenu, dropdown) end
end
local function bagRouterUp(router, button)
	if button ~= "LeftButton" or router.bagDragged then return end
	if router:IsMouseOver() then toggleBagMenu(router.moveTarget) end
end
local function bagPortraitUp(portrait, button)
	if button == "RightButton" and portrait:IsMouseOver() then toggleBagMenu(portrait:GetParent()) end
end

local function setupBagTitle(frame)
	if frame.bagRouterFixed or frame.bagRouterChecked then return end
	frame.bagRouterChecked = true
	for _, child in ipairs({ frame:GetChildren() }) do
		if child.routeToSibling == "PortraitButton" and child.SetScript then
			child:SetScript("OnMouseDown", bagRouterDown)
			setupHandle(frame, child)
			child:HookScript("OnDragStart", bagRouterDrag)
			child:HookScript("OnMouseUp", bagRouterUp)
			frame.bagRouterFixed = true
		end
	end
	if not frame.bagRouterFixed then return end
	local title = frame.TitleContainer
	if title and title.EnableMouse then title:EnableMouse(false) end
	local portrait = frame.PortraitButton
	if portrait and portrait.HookScript and not portrait.nolvusRightHooked then
		portrait.nolvusRightHooked = true
		portrait:HookScript("OnMouseUp", bagPortraitUp)
	end
end

local function scanBags()
	for i = 0, 13 do
		local name = i == 0 and "ContainerFrameCombinedBags" or "ContainerFrame" .. i
		setupMovable(name)
		local frame = moveFrames[name]
		if frame then setupBagTitle(frame) end
	end
end

local moveEvents = CreateFrame("Frame")
moveEvents:SetScript("OnEvent", function(_, event)
	if event == "ADDON_LOADED" then
		if W.panelScanQueued then return end
		W.panelScanQueued = true
		C_Timer.After(0, function() W.panelScanQueued = nil scanPanels() end)
	elseif event == "BAG_UPDATE_DELAYED" then
		scanBags()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if next(setupPending) then
			for name in pairs(setupPending) do setupMovable(name) end
			scanBags()
		end
		for frame in pairs(movePending) do
			movePending[frame] = nil
			if frame:IsShown() then applySaved(frame) end
		end
	end
end)

local function startMove()
	if moveOff() then
		moveEvents:UnregisterAllEvents()
		updateWheels()
		return
	end
	moveEvents:RegisterEvent("ADDON_LOADED")
	moveEvents:RegisterEvent("BAG_UPDATE_DELAYED")
	moveEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
	if not moveStarted then
		moveStarted = true
		local frames = store("movedFrames")
		for _, name in ipairs(LFG_PAGES) do frames[name] = nil end
		frames.LootFrame = nil
		hooksecurefunc("UpdateUIPanelPositions", applyNowAndNext)
		if UpdateContainerFrameAnchors then
			hooksecurefunc("UpdateContainerFrameAnchors", function() if not moveOff() then scanBags() applyNowAndNext() end end)
		end
	end
	scanPanels()
	scanBags()
	queueApplyAll()
end

-- The group finder's pages stay inside their window, whether Move Any Window is on or not
EventUtil.ContinueOnAddOnLoaded("Blizzard_GroupFinder_VanillaStyle", function()
	for _, name in ipairs(LFG_PAGES) do
		local page = _G[name]
		if type(page) == "table" and page.HookScript then
			page:HookScript("OnShow", reattachLFGPage)
			reattachLFGPage(page)
		end
	end
end)

ns.OnLogin(startMove)
onChange({ "moveWindows" }, startMove)
ns.RegisterEvent("INPUT_DEVICE_INTERFACE_TRANSITION", startMove)

---------------------------------------------------------------------------
-- PARTY FRAME UNCLAMP (Flare §12, always on): Edit Mode's clamp stops the party frames short of the
-- left edge. Switched off once, after combat if need be.
---------------------------------------------------------------------------

local function unclampParty()
	local party = _G.PartyFrame
	if not party then return end
	if InCombatLockdown() then
		local waiter = CreateFrame("Frame")
		waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
		waiter:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			party:SetClampedToScreen(false)
		end)
		return
	end
	party:SetClampedToScreen(false)
end
ns.OnLogin(unclampParty)

---------------------------------------------------------------------------
-- MAIL ADDRESS BOOK (Flare §17): every character is noted (name, realm, faction, class) whether the
-- option is on or not, so the list is full the day it is switched on. A button beside Send Mail's
-- "To:" lists this character's last recipient and the account's other characters on this realm and
-- faction.
---------------------------------------------------------------------------

local function charKey() return (GetRealmName() or "") .. "-" .. (UnitName("player") or "") end

local function noteCharacter()
	local chars = store("characters")
	local me = chars[charKey()] or {}
	chars[charKey()] = me
	local name, surname = UnitName("player")
	me.mailName = (type(surname) == "string" and surname ~= "") and (name .. " " .. surname) or name
	me.realm = GetRealmName()
	me.faction = UnitFactionGroup("player")
	me.class = select(2, UnitClass("player"))
end
ns.OnLogin(noteCharacter)

local function mailMenu(owner)
	local box = _G.SendMailNameEditBox
	if not box then return end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		local chars = store("characters")
		local me = chars[charKey()] or {}
		local function pick(name) return function() box:SetText(name) box:SetCursorPosition(#name) end end
		local last = QoL.State().lastMailTo
		if last then
			root:CreateTitle(L["Last Sent To"])
			root:CreateButton(last, pick(last))
		end
		local list = {}
		for _, char in pairs(chars) do
			if char ~= me and char.mailName and char.realm == me.realm and char.faction == me.faction then list[#list + 1] = char end
		end
		table.sort(list, function(a, b) return a.mailName < b.mailName end)
		root:CreateTitle(L["Your Characters"])
		if #list == 0 then root:CreateTitle(L["Log in on your other characters to list them."]) end
		for _, char in ipairs(list) do
			local color = char.class and C_ClassColor.GetClassColor(char.class)
			root:CreateButton(color and color:WrapTextInColorCode(char.mailName) or char.mailName, pick(char.mailName))
		end
	end)
end

local mailPending
EventUtil.ContinueOnAddOnLoaded("Blizzard_MailFrame", function()
	local box = _G.SendMailNameEditBox
	if not box or W.mailButton then return end
	local button = CreateFrame("Button", nil, box)
	button:SetSize(22, 22)
	button:SetPoint("LEFT", box, "RIGHT", 2, 0)
	button:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
	button:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
	button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	button:SetScript("OnClick", mailMenu)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Mail Address Book"])
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	W.mailButton = button
	button:SetShown(on("mailBook") and not gamepad())
	if SendMailFrame_SendMail then hooksecurefunc("SendMailFrame_SendMail", function() mailPending = box:GetText() end) end
end)
QoL.WhileOn("mailBook", "MAIL_SEND_SUCCESS", function()
	if mailPending and mailPending ~= "" then QoL.State().lastMailTo = mailPending end
	mailPending = nil
end)
onChange({ "mailBook" }, function()
	if W.mailButton then W.mailButton:SetShown(on("mailBook") and not gamepad()) end
end)

---------------------------------------------------------------------------
-- GREY OUT KNOWN ITEMS (Flare §17): known recipes and items greyed out at merchants
---------------------------------------------------------------------------

local knownMarked = {}
local function markKnown()
	for button in pairs(knownMarked) do
		SetItemButtonDesaturated(button, false)
		SetItemButtonTextureVertexColor(button, 1, 1, 1)
		knownMarked[button] = nil
	end
	if not on("merchantKnown") or not (MerchantFrame and MerchantFrame.selectedTab == 1) then return end
	local perPage = MERCHANT_ITEMS_PER_PAGE or 10
	for i = 1, perPage do
		local index = (MerchantFrame.page - 1) * perPage + i
		local button = _G["MerchantItem" .. i .. "ItemButton"]
		local data = button and button:IsShown() and C_TooltipInfo.GetMerchantItem(index)
		for _, line in ipairs(data and data.lines or {}) do
			if line.leftText == ITEM_SPELL_KNOWN then
				SetItemButtonDesaturated(button, true)
				SetItemButtonTextureVertexColor(button, 0.6, 0.6, 0.6)
				SetItemButtonNameFrameVertexColor(_G["MerchantItem" .. i], 0.5, 0.5, 0.5)
				knownMarked[button] = true
				break
			end
		end
	end
end
if MerchantFrame_UpdateMerchantInfo then hooksecurefunc("MerchantFrame_UpdateMerchantInfo", markKnown) end
if MerchantFrame_UpdateBuybackInfo then hooksecurefunc("MerchantFrame_UpdateBuybackInfo", markKnown) end
onChange({ "merchantKnown" }, function()
	if MerchantFrame and MerchantFrame:IsShown() and MerchantFrame_Update then MerchantFrame_Update() end
end)

---------------------------------------------------------------------------
-- ENHANCED VENDOR PURCHASES (Flare §17): Shift+click on a merchant item opens Blizzard's amount box
-- with room for many stacks (or many of an item that doesn't stack), capped by gold, stock and bag
-- room. Stack and MAX fill in one stack or the most you can buy. One stack is bought at a time, each
-- waiting for the bags; an error, the merchant closing, the item moving on the list or no delivery
-- within five seconds stops it. Items paid in other items or currencies keep Blizzard's own box.
---------------------------------------------------------------------------

local Bulk = {}
W.Bulk = Bulk

function Bulk.BagRoom(itemID, stackSize)
	local family = C_Item.GetItemFamily(itemID) or 0
	local room = 0
	for bag = BACKPACK_CONTAINER, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS do
		local free, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
		if free and free > 0 and (not bagFamily or bagFamily == 0 or bit.band(bagFamily, family) ~= 0) then
			room = room + free * stackSize
		end
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID == itemID and info.stackCount then room = room + math.max(0, stackSize - info.stackCount) end
		end
	end
	return room
end

function Bulk.Say(text, r, g, b, hideAfter)
	local line = Bulk.progress
	if not line then
		line = MerchantFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		line:SetPoint("BOTTOM", MerchantFrame, "TOP", 0, 4)
		Bulk.progress = line
	end
	if Bulk.sayTimer then Bulk.sayTimer:Cancel() Bulk.sayTimer = nil end
	line:SetText(text)
	line:SetTextColor(r or 1, g or 0.82, b or 0)
	line:Show()
	if hideAfter then Bulk.sayTimer = C_Timer.NewTimer(hideAfter, function() line:Hide() end) end
end

function Bulk.Stop(early)
	if Bulk.timer then Bulk.timer:Cancel() Bulk.timer = nil end
	local q = Bulk.queue
	Bulk.queue = nil
	Bulk.events:UnregisterAllEvents()
	if q and early and Bulk.progress then
		Bulk.Say(L["Purchase stopped: %d of %d bought."]:format(q.total - q.left - (q.pending or 0), q.total), 1, 0.3, 0.3, 5)
	end
end

function Bulk.Next()
	local q = Bulk.queue
	if Bulk.timer then Bulk.timer:Cancel() Bulk.timer = nil end
	if not q then return end
	q.pending = 0
	if q.left <= 0 then
		Bulk.Say(L["Bought %d of %d."]:format(q.total, q.total), 0.4, 1, 0.4, 3)
		Bulk.Stop()
		return
	end
	if not (MerchantFrame and MerchantFrame:IsShown()) or GetMerchantItemID(q.index) ~= q.itemID then Bulk.Stop(true) return end
	local amount = math.min(q.left, q.perBuy)
	Bulk.Say(L["Buying %d of %d..."]:format(q.total - q.left, q.total))
	q.left, q.pending = q.left - amount, amount
	BuyMerchantItem(q.index, amount)
	Bulk.timer = C_Timer.NewTimer(5, function() Bulk.Stop(true) end)
end

function Bulk.Start(index, total, perBuy)
	Bulk.Stop()
	Bulk.queue = { index = index, itemID = GetMerchantItemID(index), total = total, left = total, perBuy = perBuy }
	Bulk.events:RegisterEvent("BAG_UPDATE_DELAYED")
	Bulk.events:RegisterEvent("UI_ERROR_MESSAGE")
	Bulk.events:RegisterEvent("MERCHANT_CLOSED")
	Bulk.Next()
end

function Bulk.SetAmount(amount)
	local split = _G.StackSplitFrame
	if not (split and split:IsShown() and split.owner == Bulk.owner) then return end
	amount = math.max(split.minSplit or 1, math.min(split.maxStack or amount, amount))
	split.split, split.typing = amount, 0
	if split.UpdateStackText then split:UpdateStackText() else split.StackSplitText:SetText(amount) end
	if split.LeftButton then split.LeftButton:SetEnabled(amount > (split.minSplit or 1)) end
	if split.RightButton then split.RightButton:SetEnabled(amount < (split.maxStack or amount)) end
end

function Bulk.Buttons(split)
	if Bulk.stackButton then return end
	local function make(text, onClick)
		local b = CreateFrame("Button", nil, split, "UIPanelButtonTemplate")
		b:SetSize(60, 22)
		b:SetText(text)
		b:SetScript("OnClick", onClick)
		b:Hide()
		return b
	end
	Bulk.stackButton = make(L["Stack"], function() Bulk.SetAmount(Bulk.owner.stack or 1) end)
	Bulk.maxButton = make(L["MAX"], function() Bulk.SetAmount(Bulk.owner.cap or 1) end)
	Bulk.stackButton:SetPoint("TOPRIGHT", split, "BOTTOM", -2, 2)
	Bulk.maxButton:SetPoint("TOPLEFT", split, "BOTTOM", 2, 2)
	split:HookScript("OnHide", function()
		Bulk.stackButton:Hide()
		Bulk.maxButton:Hide()
	end)
end

Bulk.events = CreateFrame("Frame")
Bulk.events:SetScript("OnEvent", function(_, event)
	if event == "BAG_UPDATE_DELAYED" then Bulk.Next() else Bulk.Stop(true) end
end)
Bulk.owner = CreateFrame("Frame", nil, UIParent)
Bulk.owner.SplitStack = function(owner, split)
	if split and split > 0 and owner.index then Bulk.Start(owner.index, split, owner.perBuy) end
end
if MerchantItemButton_OnModifiedClick then
	hooksecurefunc("MerchantItemButton_OnModifiedClick", function(button)
		if not on("bulkBuy") or gamepad() then return end
		if MerchantFrame.selectedTab ~= 1 or not IsModifiedClick("SPLITSTACK") then return end
		local split = _G.StackSplitFrame
		if not split then return end
		local index = button:GetID()
		local perBuy = GetMerchantItemMaxStack(index)
		local opened = split:IsShown() and split.owner == button
		if not opened and not (perBuy == 1 and not split:IsShown()) then return end
		if button.extendedCost then return end
		if not opened and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end
		local info = C_MerchantFrame.GetItemInfo(index)
		local itemID = GetMerchantItemID(index)
		if not (info and itemID and perBuy and perBuy > 0) or info.hasExtendedCost then return end
		local unit = math.max(1, info.stackCount or 1)
		local cap = math.huge
		if info.price and info.price > 0 then cap = math.floor(GetMoney() / (info.price / unit)) end
		if info.numAvailable and info.numAvailable >= 0 then cap = math.min(cap, info.numAvailable * unit) end
		local stackSize = C_Item.GetItemMaxStackSizeByID(itemID) or perBuy
		cap = math.min(cap, Bulk.BagRoom(itemID, stackSize))
		cap = math.floor(cap / unit) * unit
		if cap < unit then return end
		local owner = Bulk.owner
		owner.index, owner.perBuy, owner.cap = index, math.max(unit, math.floor(perBuy / unit) * unit), cap
		owner.stack = math.min(cap, math.max(unit, math.floor(stackSize / unit) * unit))
		owner:ClearAllPoints()
		owner:SetAllPoints(button)
		split:OpenStackSplitFrame(cap, owner, "BOTTOMLEFT", "TOPLEFT", unit)
		Bulk.Buttons(split)
		Bulk.stackButton:SetShown(cap > 1)
		Bulk.maxButton:SetShown(cap > 1)
	end)
end

---------------------------------------------------------------------------
-- WIDER VENDOR WINDOW (Flare §17, after a reload): 20 items a page in four columns. Blizzard's page
-- size is set before its merchant code first runs; items 13 to 20 come from Blizzard's own template;
-- the Buyback tab gets the narrow window back. Not in the Gamepad UI.
---------------------------------------------------------------------------

do
	local NARROW, COLUMN, PER_PAGE = 336, 165, 20
	local rightBorder
	local function layout(merchantTab)
		local frame = MerchantFrame
		if merchantTab then
			frame:SetWidth(NARROW + 2 * COLUMN)
			local item11 = _G.MerchantItem11
			item11:ClearAllPoints()
			item11:SetPoint("TOPLEFT", _G.MerchantItem2, "TOPRIGHT", 12, 0)
			for i = 11, PER_PAGE do
				local item = _G["MerchantItem" .. i]
				if i > 12 then
					item:ClearAllPoints()
					if i % 2 == 1 then
						item:SetPoint("TOPLEFT", _G["MerchantItem" .. (i - 2)], "BOTTOMLEFT", 0, -8)
					else
						item:SetPoint("TOPLEFT", _G["MerchantItem" .. (i - 1)], "TOPRIGHT", 12, 0)
					end
				end
				item:Show()
			end
			_G.MerchantNextPageButton:ClearAllPoints()
			_G.MerchantNextPageButton:SetPoint("CENTER", frame, "BOTTOMRIGHT", -26, 96)
			if not rightBorder then
				rightBorder = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
				rightBorder:SetAtlas("UI-Merchant-BotFrame")
				rightBorder:SetSize(334, 61)
				rightBorder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 26)
			end
			rightBorder:Show()
		else
			frame:SetWidth(NARROW)
			local item11 = _G.MerchantItem11
			item11:ClearAllPoints()
			item11:SetPoint("TOPLEFT", _G.MerchantItem9, "BOTTOMLEFT", 0, -15)
			for i = 13, PER_PAGE do _G["MerchantItem" .. i]:Hide() end
			_G.MerchantNextPageButton:ClearAllPoints()
			_G.MerchantNextPageButton:SetPoint("CENTER", frame, "BOTTOMLEFT", 310, 96)
			if rightBorder then rightBorder:Hide() end
		end
	end
	ns.OnInit(function()
		if not on("merchantWide") or gamepad() then return end
		if not (MerchantFrame and MerchantFrame_UpdateMerchantInfo and _G.MerchantItem12) then return end
		MERCHANT_ITEMS_PER_PAGE = PER_PAGE
		for i = 13, PER_PAGE do
			if not _G["MerchantItem" .. i] then CreateFrame("Frame", "MerchantItem" .. i, MerchantFrame, "MerchantItemTemplate") end
		end
		hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() layout(true) end)
		if MerchantFrame_UpdateBuybackInfo then hooksecurefunc("MerchantFrame_UpdateBuybackInfo", function() layout(false) end) end
	end)
end

---------------------------------------------------------------------------
-- PET FOOD MARKER (Flare §17): a paw on the food your hunter pet eats (C_PetInfo.CanPetEatItem)
---------------------------------------------------------------------------

local PAW = "Interface\\Icons\\Ability_Hunter_BeastTraining"
local petFoodBags, petFoodMarked = {}, false
local function markPetFood(container)
	local hasPet = on("petFood") and UnitExists("pet") and select(2, UnitClass("player")) == "HUNTER"
		and C_PetInfo and C_PetInfo.CanPetEatItem
	if not hasPet and not petFoodMarked then return end
	for _, button in container:EnumerateValidItems() do
		local mark = button.nolvusPetFood
		local itemID = hasPet and C_Container.GetContainerItemID(button:GetBagID(), button:GetID())
		local food = itemID and C_PetInfo.CanPetEatItem(itemID)
		if food and not mark then
			mark = button:CreateTexture(nil, "OVERLAY", nil, 2)
			mark:SetSize(14, 14)
			mark:SetPoint("TOPLEFT", 2, -2)
			mark:SetTexture(PAW)
			mark:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button.nolvusPetFood = mark
			petFoodMarked = true
		end
		if mark then mark:SetShown(food and true or false) end
	end
end
local function updatePetFood()
	for _, container in ipairs(petFoodBags) do
		if container:IsShown() then markPetFood(container) end
	end
end
ns.OnLogin(function()
	local names = { "ContainerFrameCombinedBags" }
	for i = 1, NUM_CONTAINER_FRAMES or 13 do names[#names + 1] = "ContainerFrame" .. i end
	for _, name in ipairs(names) do
		local container = _G[name]
		if type(container) == "table" and container.UpdateItems and container.EnumerateValidItems then
			hooksecurefunc(container, "UpdateItems", markPetFood)
			petFoodBags[#petFoodBags + 1] = container
		end
	end
end)
QoL.WhileOn("petFood", "UNIT_PET", function(_, unit) if unit == "player" then updatePetFood() end end)
onChange({ "petFood" }, updatePetFood)

---------------------------------------------------------------------------
-- ZONE LEVELS ON THE WORLD MAP (Flare §16): on a continent map, the zone under the cursor gets its
-- level range under its name, coloured by difficulty. On Forever C_Map.GetMapLevels gives none, so the
-- ranges are the original game's and those known for Forever's own zones; cities and battlegrounds
-- have none.
---------------------------------------------------------------------------

W.ZONE_LEVELS = {
	[1411] = { 1, 10 }, [1412] = { 1, 10 }, [1438] = { 1, 10 },
	[1439] = { 10, 20 }, [1413] = { 10, 25 }, [1442] = { 15, 27 },
	[1440] = { 18, 30 }, [1441] = { 25, 35 }, [1443] = { 30, 40 },
	[1445] = { 35, 45 }, [1444] = { 40, 50 }, [1446] = { 40, 50 },
	[1447] = { 45, 55 }, [1448] = { 48, 55 }, [1449] = { 48, 55 },
	[1451] = { 55, 60 }, [1452] = { 55, 60 },
	[1429] = { 1, 10 }, [1426] = { 1, 10 }, [1420] = { 1, 10 },
	[1436] = { 10, 20 }, [1432] = { 10, 20 }, [1421] = { 10, 20 },
	[1433] = { 15, 25 }, [1431] = { 18, 30 }, [1437] = { 20, 30 },
	[1424] = { 20, 30 }, [1416] = { 30, 40 }, [1417] = { 30, 40 },
	[1434] = { 30, 45 }, [1418] = { 35, 45 }, [1435] = { 35, 45 },
	[1425] = { 40, 50 }, [1427] = { 43, 50 }, [1419] = { 45, 55 },
	[1428] = { 50, 58 }, [1422] = { 51, 58 }, [1423] = { 53, 60 },
	[1430] = { 55, 60 },
	[2521] = { 1, 12 }, [2665] = { 1, 12 }, [2548] = { 35, 45 }, [2482] = { 60, 60 },
}

function W.ZoneLevelText(mapID)
	local ok, low, high = pcall(C_Map.GetMapLevels, mapID)
	if not (ok and low and high and low > 0 and high > 0) then
		local known = W.ZONE_LEVELS[mapID]
		if not known then return nil end
		low, high = known[1], known[2]
	end
	local level = UnitLevel("player") or 1
	local color
	if level < low then
		color = GetQuestDifficultyColor(low)
	elseif level > high then
		color = GetQuestDifficultyColor(high - 2)
	else
		color = QuestDifficultyColors and QuestDifficultyColors.difficult
	end
	local text = low == high and ("(" .. high .. ")") or ("(" .. low .. "-" .. high .. ")")
	return color and (RGBTableToColorCode(color) .. text .. FONT_COLOR_CODE_CLOSE) or text
end

local function initZoneLevels()
	local map = _G.WorldMapFrame
	if W.zoneLevelLine or not (map and map.dataProviders) then return end
	local label
	for provider in pairs(map.dataProviders) do
		if type(provider) == "table" and provider.Label and provider.Label.Name then label = provider.Label break end
	end
	if not label then return end
	local line = label:CreateFontString(nil, "OVERLAY", "SubZoneTextFont")
	line:SetPoint("TOP", label.Name, "BOTTOM", 0, -2)
	W.zoneLevelLine = line
	hooksecurefunc(label.Name, "SetText", function(_, name)
		line:SetText("")
		if not on("zoneLevels") or not name or name == "" then return end
		local ok, info = pcall(function()
			local mapID = map:GetMapID()
			local x, y = map:GetNormalizedCursorPosition()
			local at = mapID and x and C_Map.GetMapInfoAtPosition(mapID, x, y)
			return at and at.mapID ~= mapID and at.name == name and at or nil
		end)
		local text = ok and info and W.ZoneLevelText(info.mapID)
		if text and not name:find("%(%d") then line:SetText(text) end
	end)
end
ns.OnLogin(function()
	if _G.WorldMapFrame then initZoneLevels() else EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", initZoneLevels) end
end)

---------------------------------------------------------------------------
-- UI SCALE (Flare §17b), account-wide: a preset sets useUiScale and uiscale, then UIParent's scale
-- itself (Blizzard's slider stops at 65%). Off touches nothing; going back to Off puts the two
-- settings back as they were. Applied as you log in and at once when changed; after a change you have
-- 15 seconds to keep it, or the old scale comes back.
---------------------------------------------------------------------------

local UIScale = {}
W.UIScale = UIScale
UIScale.PRESETS = { ["4k"] = 768 / 2160, ["1440p"] = 768 / 1440, ["1440p125"] = 768 / 1440 * 1.25,
	["1080p"] = 768 / 1080, ["1080p125"] = 768 / 1080 * 1.25 }
UIScale.CUSTOM_MIN, UIScale.CUSTOM_MAX = 0.3, 2

function UIScale.Value()
	local preset = ns.Get("qol.uiScale")
	if preset == "auto" then
		local _, height = GetPhysicalScreenSize()
		if not (height and height > 0) then return nil end
		return 768 / height
	elseif preset == "custom" then
		local value = tonumber(ns.Get("qol.uiScaleCustom")) or 1
		return math.max(UIScale.CUSTOM_MIN, math.min(UIScale.CUSTOM_MAX, value))
	end
	return UIScale.PRESETS[preset]
end

function UIScale.Apply()
	if InCombatLockdown() then UIScale.pending = true return end
	local db = ns.DB()
	local value = UIScale.Value()
	if value then
		if not db.uiScaleBack then db.uiScaleBack = { use = GetCVar("useUiScale"), scale = GetCVar("uiscale") } end
		if GetCVar("useUiScale") ~= "1" then SetCVar("useUiScale", "1") end
		if math.abs((tonumber(GetCVar("uiscale")) or 0) - value) > 0.0001 then SetCVar("uiscale", ("%.6f"):format(value)) end
		if math.abs(UIParent:GetScale() - value) > 0.0001 then UIParent:SetScale(value) end
	elseif db.uiScaleBack then
		local back = db.uiScaleBack
		db.uiScaleBack = nil
		if back.use then SetCVar("useUiScale", back.use) end
		if back.scale then SetCVar("uiscale", back.scale) end
		local scale = back.use == "1" and tonumber(back.scale)
		UIParent:SetScale(scale or 1)
	end
end

StaticPopupDialogs["NOLVUS_KEEP_SCALE"] = {
	text = L["Keep this interface scale?"] .. "\n\n" .. L["Without an answer, the old scale comes back in 15 seconds."],
	button1 = L["Keep"], button2 = L["Go Back"], hideOnEscape = true, timeout = 15, whileDead = true,
	OnAccept = function() UIScale.prev = nil end,
	OnCancel = function() UIScale.GoBack() end,
}

function UIScale.GoBack()
	local prev = UIScale.prev
	if not prev then return end
	UIScale.prev = nil
	UIScale.goingBack = true
	ns.Set("qol.uiScale", prev.preset)
	ns.Set("qol.uiScaleCustom", prev.custom)
	UIScale.goingBack = nil
	UIScale.Apply()
end

local scaleSeen = {}
local function scaleChanged()
	if UIScale.goingBack then return end
	if not UIScale.prev then UIScale.prev = { preset = scaleSeen.preset, custom = scaleSeen.custom } end
	scaleSeen.preset, scaleSeen.custom = ns.Get("qol.uiScale"), ns.Get("qol.uiScaleCustom")
	UIScale.Apply()
	local prev = UIScale.prev
	if prev.preset == scaleSeen.preset and (scaleSeen.preset ~= "custom" or prev.custom == scaleSeen.custom) then
		UIScale.prev = nil
		StaticPopup_Hide("NOLVUS_KEEP_SCALE")
		return
	end
	StaticPopup_Hide("NOLVUS_KEEP_SCALE")
	StaticPopup_Show("NOLVUS_KEEP_SCALE")
end
onChange({ "uiScale", "uiScaleCustom" }, scaleChanged)
ns.OnLogin(function()
	scaleSeen.preset, scaleSeen.custom = ns.Get("qol.uiScale"), ns.Get("qol.uiScaleCustom")
	UIScale.Apply()
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if UIScale.pending then UIScale.pending = nil UIScale.Apply() end
end)

-- /nolvus scale reset: Off, Blizzard's own scale, when the options are too small to use
function W.ResetScale()
	if InCombatLockdown() then Flare.Note(L["Try again after the fight."]) return end
	UIScale.prev = nil
	UIScale.goingBack = true
	ns.Set("qol.uiScale", "off")
	UIScale.goingBack = nil
	scaleSeen.preset = "off"
	UIScale.Apply()
	Flare.Note(L["UI Scale is Off: Blizzard's own scale is back."])
end

---------------------------------------------------------------------------
-- ZONE TEXT FONT (FlareUI's ZoneText.lua): the big zone and subzone names (and the PvP line under
-- them) in another of the game's fonts. Only the face changes: Blizzard's sizes and outline stay.
---------------------------------------------------------------------------

local ZONE_STRINGS = {
	ZoneTextString = "ZoneTextFont", SubZoneTextString = "SubZoneTextFont",
	PVPInfoTextString = "PVPInfoTextFont", PVPArenaTextString = "PVPInfoTextFont",
}
W.ZONE_FONTS = { standard = "STANDARD_TEXT_FONT", unit = "UNIT_NAME_FONT", damage = "DAMAGE_TEXT_FONT", nameplate = "NAMEPLATE_FONT" }
local zoneFontChanged = false
local function applyZoneFont()
	local global = W.ZONE_FONTS[ns.Get("qol.zoneTextFont")]
	local path = global and _G[global]
	for name, objectName in pairs(ZONE_STRINGS) do
		local fs, object = _G[name], _G[objectName]
		if fs and object and object.GetFont then
			if not path then
				if zoneFontChanged then fs:SetFontObject(object) end
			else
				local _, size, flags = object:GetFont()
				fs:SetFont(path, size or 32, flags or "THICKOUTLINE")
			end
		end
	end
	zoneFontChanged = path ~= nil
end
ns.OnLogin(function() if ns.Get("qol.zoneTextFont") ~= "default" then applyZoneFont() end end)
onChange({ "zoneTextFont" }, applyZoneFont)

---------------------------------------------------------------------------
-- EDIT MODE LAYOUT PER MODE (Flare §15): switching the Gamepad UI falls back to the new mode's preset
-- layout. The layout last used in each mode is remembered (per character, by type and name) and
-- offered back after login. The switch runs from the window's secure button, never in combat, and
-- reloads, so no Edit Mode system is left with tainted anchors.
---------------------------------------------------------------------------

local function modeKey() return gamepad() and "gamepad" or "keyboard" end
local function activeLayout()
	local manager = _G.EditModeManagerFrame
	local info = manager and manager.layoutInfo
	if not (info and info.layouts and info.activeLayout) then return nil end
	return info.layouts[info.activeLayout], info
end
local sessionMode, fallbackLayout
local function sameLayout(a, b) return a and b and a.layoutName == b.name and a.layoutType == b.layoutType end
local function byMode()
	local s = QoL.State()
	if type(s.layoutByMode) ~= "table" then s.layoutByMode = {} end
	return s.layoutByMode
end

local function rememberLayout()
	if sessionMode and modeKey() ~= sessionMode then return end
	local layout = activeLayout()
	if not (layout and layout.layoutName) then return end
	if fallbackLayout then
		if sameLayout(layout, fallbackLayout) then return end
		fallbackLayout = nil
	end
	byMode()[modeKey()] = { name = layout.layoutName, layoutType = layout.layoutType }
end

local function adoptActiveLayout()
	local layout = activeLayout()
	if not (layout and layout.layoutName) then return end
	fallbackLayout = nil
	byMode()[modeKey()] = { name = layout.layoutName, layoutType = layout.layoutType }
end

local function rememberedIndex()
	local saved = byMode()[modeKey()]
	local active, info = activeLayout()
	if not (saved and active) then return nil end
	if active.layoutName == saved.name and active.layoutType == saved.layoutType then return nil end
	for index, layout in ipairs(info.layouts) do
		if layout.layoutName == saved.name and layout.layoutType == saved.layoutType then return index, layout end
	end
end

do
	local restored = false
	local events = CreateFrame("Frame")
	local function restore()
		restored = true
		if not on("layoutPerMode") then return end
		local index, layout = rememberedIndex()
		local s = QoL.State()
		local tried = s.layoutRestoreTried
		s.layoutRestoreTried = nil
		if index and tried and tried.name == layout.layoutName and tried.layoutType == layout.layoutType then
			adoptActiveLayout()
			index = nil
		end
		if not index then rememberLayout() return end
		local active = activeLayout()
		fallbackLayout = active and { name = active.layoutName, layoutType = active.layoutType }
		local mode = gamepad() and L["gamepad"] or L["keyboard and mouse"]
		local text = L["Restore your %s Edit Mode layout?"]:format(mode .. " (|cffffff00" .. layout.layoutName .. "|r)")
			.. "\n\n" .. L["This reloads your interface."]
		Ask(text, L["Restore"], L["Not Now"], "/run C_EditMode.SetActiveLayout(" .. index .. ")\n/reload",
			function() QoL.State().layoutRestoreTried = { name = layout.layoutName, layoutType = layout.layoutType } end,
			adoptActiveLayout)
	end
	local function tryRestore()
		if InCombatLockdown() then events:RegisterEvent("PLAYER_REGEN_ENABLED") return end
		C_Timer.After(0, restore)
	end
	events:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			events:UnregisterEvent("PLAYER_REGEN_ENABLED")
			tryRestore()
		elseif restored then
			if on("layoutPerMode") then rememberLayout() end
		else
			tryRestore()
		end
	end)
	ns.OnLogin(function()
		sessionMode = modeKey()
		events:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
		local manager = _G.EditModeManagerFrame
		if manager and manager.IsInitialized and manager:IsInitialized() then tryRestore() end
	end)
end

---------------------------------------------------------------------------
-- GAMEPAD MODE PROMPT AND RUMBLE (FlareUI's GamepadMode.lua): the first controller press with
-- keyboard and mouse offers Blizzard's Gamepad UI (once a session, never in combat, not with another
-- controller addon); the controller rumbles for alerts and briefly when a spell lights up, only while
-- the controller is what you play with.
---------------------------------------------------------------------------

local GAMEPAD_STYLE, MKB_STYLE, STYLE_CVAR = 1, 0, "InputDeviceInterfaceStyle"
local CONTROLLER_ADDONS = { "ConsolePort", "ImprovedForever", "ImprovedForever_Wheel", "EasyController", "ControllerForever" }
local declined, pendingOffer, padActive, armed

local function otherControllerAddon()
	for _, name in ipairs(CONTROLLER_ADDONS) do
		if C_AddOns.IsAddOnLoaded(name) then return name end
	end
end

local function checkSwitched(want)
	C_Timer.After(1, function()
		if gamepad() ~= want then Flare.Note(L["The switch did not go through. Use Blizzard's Settings > Gamepad > Enable Gamepad UI."]) end
	end)
end

local function offer()
	if declined or gamepad() or otherControllerAddon() or not on("gamepadPrompt") then return end
	if InCombatLockdown() then pendingOffer = true return end
	Ask(L["Switch to Gamepad mode?\n\nThe UI reloads into Blizzard's Gamepad UI. Type /nolvus pad to switch back."],
		L["Switch"], L["Not Now"], ('/run SetCVar("%s", %d)'):format(STYLE_CVAR, GAMEPAD_STYLE),
		function() checkSwitched(true) end,
		function() declined = true end,
		function()
			SetCVar(STYLE_CVAR, GAMEPAD_STYLE)
			checkSwitched(true)
		end)
end

-- /nolvus pad
function W.ToggleGamepadMode()
	if InCombatLockdown() then Flare.Note(L["Gamepad mode cannot be switched in combat."]) return end
	local to = not gamepad()
	local text = to and L["Switch to Gamepad mode?\n\nThe UI reloads into Blizzard's Gamepad UI. Type /nolvus pad to switch back."]
		or L["Switch to keyboard and mouse mode?\n\nThe UI reloads without Blizzard's Gamepad UI. Type /nolvus pad to switch back."]
	Ask(text, L["Switch"], CANCEL, ('/run SetCVar("%s", %d)'):format(STYLE_CVAR, to and GAMEPAD_STYLE or MKB_STYLE),
		function() checkSwitched(to) end, nil,
		function()
			SetCVar(STYLE_CVAR, to and GAMEPAD_STYLE or MKB_STYLE)
			checkSwitched(to)
		end)
end

local PROC_GAP = 1
local pulseTicker, lastProc = nil, 0
local function padInUse() return gamepad() or padActive == true end
local function pulse(kind, strength, seconds)
	if not (C_GamePad and C_GamePad.SetVibration) or not padInUse() then return end
	if pulseTicker then pulseTicker:Cancel() end
	local left = math.max(1, math.floor(seconds * 10 + 0.5))
	C_GamePad.SetVibration(kind, strength)
	pulseTicker = C_Timer.NewTicker(0.1, function(self)
		left = left - 1
		if left <= 0 then
			self:Cancel()
			pulseTicker = nil
			C_GamePad.StopVibration()
		else
			C_GamePad.SetVibration(kind, strength)
		end
	end)
end

local function onRumbleAlert(event, initiator)
	if event == "READY_CHECK" and initiator and canAccess(initiator) and UnitIsUnit("player", initiator) then return end
	pulse("High", 0.8, 0.5)
end
for _, event in ipairs({ "READY_CHECK", "CONFIRM_SUMMON", "RESURRECT_REQUEST", "PARTY_INVITE_REQUEST", "LFG_PROPOSAL_SHOW" }) do
	QoL.WhileOn("rumbleAlerts", event, onRumbleAlert)
end
QoL.WhileOn("rumbleProcs", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", function()
	if GetTime() - lastProc < PROC_GAP then return end
	lastProc = GetTime()
	pulse("Low", 0.6, 0.2)
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
	if armed == nil then armed = isInitialLogin and true or false end
end)
ns.RegisterEvent("GAME_PAD_ACTIVE_CHANGED", function(_, active)
	padActive = active
	if gamepad() then return end
	if not active then
		armed = true
	elseif armed then
		offer()
	end
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if pendingOffer then
		pendingOffer = false
		if padActive then offer() end
	end
end)

ns.RegisterCommand("scale", function(rest)
	if (rest or ""):lower():match("reset") then W.ResetScale() else Flare.Note(L["Type /nolvus scale reset to put Blizzard's own scale back."]) end
end, L["Put Blizzard's own interface scale back (scale reset)"])
ns.RegisterCommand("pad", function() W.ToggleGamepadMode() end, L["Switch between Gamepad mode and keyboard and mouse"])
