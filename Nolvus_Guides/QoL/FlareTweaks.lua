local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL

---------------------------------------------------------------------------
-- QUALITY OF LIFE TWEAKS (FlareUI's Modules/Tweaks.lua, MIT): vendor (sell junk, repair, guild
-- repair), camera, faster loot, hiding (errors, zone text, frame numbers, tips, loot toasts), map fade,
-- cast on key press, auto-type DELETE, skip loot confirmations, alert sounds, train all, accept
-- summons and resurrections, skip gossip and the flight map (QoL/Toggles.lua, Flight.lua call in).
-- Every switch applies live. Events are registered only while their switch is on (QoL.WhileOn).
-- Messages go to the top of the screen, never the chat.
---------------------------------------------------------------------------

local Flare = QoL.Flare
local T = {}
QoL.FlareTweaks = T

ns.RegisterDefaults("qol", {
	cameraMaxZoom = 0.9, cameraZoomSpeed = 0, mapFade = false, keyDown = false,
	hideZoneText = false, hidePortraitNumbers = false, hideTips = false, hideLootAlerts = false,
	autoDelete = false, skipLootConfirm = false, alertSounds = false,
})

local function on(key) return QoL.On(key) end
local function shift() return QoL.Shift() end
local function gamepad() return ns.GamepadUI and ns.GamepadUI() or false end
local canAccess = rawget(_G, "canaccessvalue") or function() return true end
local function money(c) return (C_CurrencyInfo and C_CurrencyInfo.GetCoinText and C_CurrencyInfo.GetCoinText(c)) or GetMoneyString(c) end

local changed = {}
local function onChange(keys, fn)
	for _, k in ipairs(keys) do changed["qol." .. k] = fn end
end
ns.On("SETTING_CHANGED", function(path)
	if path == "qol" or path == "" then
		for _, fn in pairs(changed) do fn() end
	elseif changed[path] then
		changed[path]()
	end
end)

---------------------------------------------------------------------------
-- VENDOR: SELL JUNK / REPAIR (Flare §5). Junk is sold by Blizzard's C_MerchantFrame.SellAllJunkItems;
-- the value is the gold that came in. Then Nolvus's Buy for the guide runs (QoL/Buy.lua).
---------------------------------------------------------------------------

local vendor = CreateFrame("Frame")
local function buyAfter()
	if QoL.Buy and QoL.Buy.Run and MerchantFrame and MerchantFrame:IsShown() and not shift() then QoL.Buy.Run() end
end

function T.OnMerchantShow()
	if shift() then return end
	local M = C_MerchantFrame
	local selling = on("sellJunk") and M and M.IsSellAllJunkEnabled and M.IsSellAllJunkEnabled() and M.GetNumJunkItems() > 0
	local repairing = on("autoRepair") and CanMerchantRepair()
	local before, spent, repaired = GetMoney(), 0, not repairing

	local function tryRepair()
		local cost, canRepair = GetRepairAllCost()
		if not (canRepair and cost and cost > 0) then return true end
		if on("repairGuild") and CanGuildBankRepair and CanGuildBankRepair() then
			local limit = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney() or 0
			if limit < 0 or limit >= cost then
				RepairAllItems(true)
				Flare.Note(string.format(L["Repaired for %s from guild funds."], money(cost)))
				C_Timer.After(0.5, function()
					local left, can = GetRepairAllCost()
					if can and left and left > 0 and GetMoney() >= left and CanMerchantRepair() then RepairAllItems() end
				end)
				return true
			end
		end
		if GetMoney() < cost then return false end
		RepairAllItems()
		spent = spent + cost
		Flare.Note(string.format(L["Repaired for %s."], money(cost)))
		return true
	end
	local function cantAfford()
		local cost = GetRepairAllCost()
		if cost and cost > 0 then Flare.Note(string.format(L["Not enough gold to repair (%s)."], money(cost))) end
	end
	local function finish()
		vendor:UnregisterEvent("PLAYER_MONEY")
		vendor:UnregisterEvent("MERCHANT_CLOSED")
	end

	if repairing then repaired = tryRepair() end
	if not selling then
		if not repaired then cantAfford() end
		buyAfter()
		return
	end

	local sold = M.GetNumJunkItems()
	M.SellAllJunkItems()
	if not repaired then
		vendor:RegisterEvent("PLAYER_MONEY")
		vendor:RegisterEvent("MERCHANT_CLOSED")
		vendor:SetScript("OnEvent", function(_, event)
			if event == "MERCHANT_CLOSED" then finish() return end
			if tryRepair() then
				repaired = true
				vendor:UnregisterEvent("PLAYER_MONEY")
			end
		end)
	end
	local function report()
		local gained = GetMoney() - before + spent
		if gained > 0 then Flare.Note(string.format(L["Sold %d junk items for %s."], sold, money(gained))) end
		if not repaired then
			finish()
			cantAfford()
		end
		buyAfter()
	end
	C_Timer.After(1.5, function()
		local open = MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab == 1
		if open and on("sellJunk") and not shift() and M.GetNumJunkItems() > 0 then
			sold = sold + M.GetNumJunkItems()
			M.SellAllJunkItems()
			C_Timer.After(1.5, report)
		else
			report()
		end
	end)
end
QoL.WhileOn({ "sellJunk", "autoRepair", "buyGoals" }, "MERCHANT_SHOW", T.OnMerchantShow)

ns.OnLogin(function()
	local b = _G.MerchantSellAllJunkButton
	if b then b:HookScript("OnShow", function(btn) if on("sellJunk") then btn:Hide() end end) end
end)
onChange({ "sellJunk" }, function()
	local b = _G.MerchantSellAllJunkButton
	if b and MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab == 1 then b:SetShown(not on("sellJunk")) end
end)

---------------------------------------------------------------------------
-- CAMERA (Flare §7). Max Zoom and Zoom Speed: 0 = the game's own (left alone). The wheel bindings
-- call CameraZoomIn / Out, so the step grows with the speed; the originals come back at 0.
---------------------------------------------------------------------------

local ZOOM_STEP = 4.0
local origZoomIn, origZoomOut

function T.CameraDefault(cvar)
	local ok, v = pcall(C_CVar.GetCVarDefault, cvar)
	return ok and tonumber(v) or nil
end

function T.ApplyCamera()
	local zoom = tonumber(ns.Get("qol.cameraMaxZoom")) or 0
	Flare.ForceCVar("maxZoom", "cameraDistanceMaxZoomFactor", zoom >= 1, zoom)
	local speed = tonumber(ns.Get("qol.cameraZoomSpeed")) or 0
	if speed > 0 and not gamepad() then
		local base = T.CameraDefault("cameraZoomSpeed") or 20
		local wheel = 1
		if speed > base then wheel = 1 + (ZOOM_STEP - 1) * math.min(1, (speed - base) / math.max(1, 50 - base)) end
		origZoomIn = origZoomIn or _G.CameraZoomIn
		origZoomOut = origZoomOut or _G.CameraZoomOut
		_G.CameraZoomIn = function(step, ...)
			if step == 1 then step = wheel end
			return origZoomIn(step, ...)
		end
		_G.CameraZoomOut = function(step, ...)
			if step == 1 then step = wheel end
			return origZoomOut(step, ...)
		end
		Flare.ForceCVar("zoomSpeed", "cameraZoomSpeed", true, speed)
	else
		if origZoomIn then _G.CameraZoomIn, _G.CameraZoomOut = origZoomIn, origZoomOut end
		Flare.ForceCVar("zoomSpeed", "cameraZoomSpeed", false)
	end
end
onChange({ "cameraMaxZoom", "cameraZoomSpeed" }, T.ApplyCamera)

-- Fade Map While Moving (mapFade) and Cast on Key Press (ActionButtonUseKeyDown): the player's own
-- values come back when off
function T.ApplyMapFade() Flare.ForceCVar("mapFade", "mapFade", on("mapFade"), 1) end
function T.ApplyKeyDown() Flare.ForceCVar("keyDown", "ActionButtonUseKeyDown", on("keyDown"), 1) end
onChange({ "mapFade" }, T.ApplyMapFade)
onChange({ "keyDown" }, T.ApplyKeyDown)

---------------------------------------------------------------------------
-- FASTER AUTO LOOT (Flare §7): with auto-loot, every slot is taken at once on the window's first event
---------------------------------------------------------------------------

local lootTakenAt = 0
local function fastLoot(_, autoLoot)
	if not autoLoot then return end
	if GetTime() - lootTakenAt < 0.5 then return end
	if GetNumLootItems() == 0 then return end
	lootTakenAt = GetTime()
	for slot = GetNumLootItems(), 1, -1 do LootSlot(slot) end
end
QoL.WhileOn("fastLoot", "LOOT_READY", fastLoot)
QoL.WhileOn("fastLoot", "LOOT_OPENED", fastLoot)
QoL.WhileOn("fastLoot", "LOOT_CLOSED", function() lootTakenAt = 0 end)

---------------------------------------------------------------------------
-- HIDE (Flare §8)
---------------------------------------------------------------------------

-- Error Messages: only the errors you'd otherwise miss stay (loot, money, quest log)
local KEPT_ERRORS = { "ERR_INV_FULL", "ERR_ITEM_MAX_COUNT", "ERR_LOOT_GONE", "ERR_BAG_FULL", "ERR_LOOT_NO_SPACE",
	"ERR_NOT_ENOUGH_MONEY", "ERR_TOO_MUCH_GOLD", "ERR_QUEST_LOG_FULL" }
local errors = { listener = nil, off = false }
function T.ApplyErrors()
	local frame = _G.UIErrorsFrame
	if not frame then return end
	if on("hideErrors") then
		if errors.off then return end
		local kept = {}
		for _, key in ipairs(KEPT_ERRORS) do if _G[key] then kept[_G[key]] = true end end
		frame:UnregisterEvent("UI_ERROR_MESSAGE")
		errors.listener = errors.listener or CreateFrame("Frame")
		errors.listener:RegisterEvent("UI_ERROR_MESSAGE")
		errors.listener:SetScript("OnEvent", function(_, _, messageType, message)
			if message and kept[message] then frame:TryDisplayMessage(messageType, message, RED_FONT_COLOR:GetRGB()) end
		end)
		errors.off = true
	elseif errors.off then
		errors.listener:UnregisterEvent("UI_ERROR_MESSAGE")
		frame:RegisterEvent("UI_ERROR_MESSAGE")
		errors.off = false
	end
end
onChange({ "hideErrors" }, T.ApplyErrors)

-- Zone Text: the big zone and subzone names stay hidden
local zoneHooked = false
function T.ApplyZoneText()
	if not on("hideZoneText") then return end
	for _, f in ipairs({ _G.ZoneTextFrame, _G.SubZoneTextFrame }) do
		if f then
			if not zoneHooked then f:HookScript("OnShow", function(self) if on("hideZoneText") then self:Hide() end end) end
			f:Hide()
		end
	end
	zoneHooked = true
end
onChange({ "hideZoneText" }, T.ApplyZoneText)

-- Frame Numbers: portrait damage numbers and the health / power text on Blizzard's frames
local numbers = {}
local function statusBars()
	local bars = {}
	local function add(bar) if bar then bars[#bars + 1] = bar end end
	if PlayerFrame_GetHealthBar then add(PlayerFrame_GetHealthBar()) end
	if PlayerFrame_GetManaBar then add(PlayerFrame_GetManaBar()) end
	add(_G.PetFrameHealthBar)
	add(_G.PetFrameManaBar)
	for _, frame in ipairs({ _G.TargetFrame, _G.FocusFrame }) do
		local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
		local container = main and main.HealthBarsContainer
		add(container and container.HealthBar)
		add(main and main.ManaBar)
	end
	return bars
end
function T.ApplyPortraitNumbers()
	local hide = on("hidePortraitNumbers")
	if hide or numbers.text then
		for _, bar in ipairs(statusBars()) do
			for _, key in ipairs({ "TextString", "LeftText", "RightText" }) do
				local text = bar[key]
				if text and text.SetAlpha then text:SetAlpha(hide and 0 or 1) end
			end
		end
		numbers.text = hide or nil
	end
	local main = PlayerFrame and PlayerFrame.PlayerFrameContent and PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
	local indicator = main and main.HitIndicator
	if indicator and (hide or numbers.hit) then
		indicator:SetShown(not hide)
		numbers.hit = hide or nil
	end
	if PetHitIndicator and hide then
		if not numbers.petHooked then
			numbers.petHooked = true
			hooksecurefunc(PetHitIndicator, "Show", function(f) if on("hidePortraitNumbers") then f:Hide() end end)
		end
		PetHitIndicator:Hide()
	end
end
onChange({ "hidePortraitNumbers" }, T.ApplyPortraitNumbers)

-- Contextual Tips: Blizzard's tutorial pop-ups (showTutorials, showNPETutorials); open ones close
function T.ApplyTips()
	local forced = Flare.Forced()
	if on("hideTips") then
		forced.tips = forced.tips or { tutorials = GetCVar("showTutorials"), npe = GetCVar("showNPETutorials") }
		pcall(SetCVar, "showTutorials", 0)
		pcall(SetCVar, "showNPETutorials", 0)
		if HelpTip and HelpTip.framePool then
			local open = {}
			for frame in HelpTip.framePool:EnumerateActive() do open[#open + 1] = frame end
			for _, frame in ipairs(open) do frame:Close() end
		end
	elseif forced.tips then
		pcall(SetCVar, "showTutorials", forced.tips.tutorials or 1)
		pcall(SetCVar, "showNPETutorials", forced.tips.npe or 1)
		forced.tips = nil
	end
end
onChange({ "hideTips" }, T.ApplyTips)

-- Loot Toasts: Blizzard's loot, upgrade and money pop-ups skip their alert
function T.ApplyLootAlerts()
	if not on("hideLootAlerts") then return end
	for _, name in ipairs({ "LootAlertSystem", "LootUpgradeAlertSystem", "MoneyWonAlertSystem" }) do
		local queue = _G[name]
		if queue and queue.SetShouldIgnoreAlertsFunction and not queue.psNolvusLoot then
			queue.psNolvusLoot = true
			local own = queue.shouldIgnoreAlertsFunc
			queue:SetShouldIgnoreAlertsFunction(function(...)
				if on("hideLootAlerts") then return true end
				return own and own(...) or false
			end)
		end
	end
end
onChange({ "hideLootAlerts" }, T.ApplyLootAlerts)

---------------------------------------------------------------------------
-- AUTO-TYPE DELETE (Flare §13): the word goes into the box; Yes still has to be pressed
---------------------------------------------------------------------------

local DELETE_DIALOGS = { DELETE_GOOD_ITEM = true, DELETE_GOOD_QUEST_ITEM = true }
ns.OnLogin(function()
	hooksecurefunc("StaticPopup_Show", function(which)
		if not (on("autoDelete") and DELETE_DIALOGS[which]) then return end
		local dialog = StaticPopup_FindVisible and StaticPopup_FindVisible(which)
		local editBox = dialog and (dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox)
		if editBox then
			editBox:SetText(DELETE_ITEM_CONFIRM_STRING)
			editBox:ClearFocus()
		end
	end)
end)

---------------------------------------------------------------------------
-- SKIP LOOT CONFIRMATIONS (Flare §17): "will bind to you" when looting and rolling
---------------------------------------------------------------------------

local function lootConfirm(event, id, rollType)
	if gamepad() then return end
	C_Timer.After(0, function()
		if event == "LOOT_BIND_CONFIRM" then
			ConfirmLootSlot(id)
			StaticPopup_Hide("LOOT_BIND")
		else
			ConfirmLootRoll(id, rollType)
			StaticPopup_Hide("CONFIRM_LOOT_ROLL")
		end
	end)
end
QoL.WhileOn("skipLootConfirm", "LOOT_BIND_CONFIRM", lootConfirm)
QoL.WhileOn("skipLootConfirm", "CONFIRM_LOOT_ROLL", lootConfirm)
QoL.WhileOn("skipLootConfirm", "CONFIRM_DISENCHANT_ROLL", lootConfirm)

---------------------------------------------------------------------------
-- ALERT SOUNDS (Flare §17): taskbar flash and a Master-channel sound
---------------------------------------------------------------------------

local BLIZZARD_SOUNDS = { READY_CHECK = true, LFG_PROPOSAL_SHOW = true }
local function onAlert(event, initiator)
	if event == "READY_CHECK" and initiator and canAccess(initiator) and UnitIsUnit("player", initiator) then return end
	if BLIZZARD_SOUNDS[event] and GetCVarBool("Sound_EnableSFX") then return end
	if FlashClientIcon then FlashClientIcon() end
	PlaySound(SOUNDKIT.READY_CHECK, "Master")
end
for _, event in ipairs({ "READY_CHECK", "CONFIRM_SUMMON", "RESURRECT_REQUEST", "PARTY_INVITE_REQUEST", "LFG_PROPOSAL_SHOW" }) do
	QoL.WhileOn("alertSounds", event, onAlert)
end

---------------------------------------------------------------------------
-- TRAIN ALL (Flare §14): a Train All button at trainers; never a new profession, not at pet trainers
---------------------------------------------------------------------------

local trainAll
local function trainableSkills()
	local list, total, cash = {}, 0, GetMoney()
	for i = GetNumTrainerServices(), 1, -1 do
		if select(2, GetTrainerServiceInfo(i)) == "available" then
			local cost, isProfession = GetTrainerServiceCost(i)
			cost = cost or 0
			if not isProfession and total + cost <= cash then
				total = total + cost
				list[#list + 1] = i
			end
		end
	end
	return list, total
end
local function updateTrainAll()
	if not trainAll then return end
	local show = on("trainAll") and not (C_Trainer and C_Trainer.GetTrainerType and Enum.TrainerType
		and C_Trainer.GetTrainerType() == Enum.TrainerType.Pet)
	trainAll:SetShown(show or false)
	if show then trainAll:SetEnabled(#trainableSkills() > 0) end
end
local function createTrainAll()
	local train = _G.ClassTrainerTrainButton
	if trainAll or not train then return end
	trainAll = CreateFrame("Button", nil, train:GetParent(), "MagicButtonTemplate")
	trainAll:SetText(L["Train All"])
	trainAll:SetSize(90, train:GetHeight())
	trainAll:SetPoint("RIGHT", train, "LEFT", 0, 0)
	trainAll:SetScript("OnClick", function()
		for _, index in ipairs((trainableSkills())) do BuyTrainerService(index) end
	end)
	trainAll:SetScript("OnEnter", function(self)
		local list, total = trainableSkills()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Train All"], 1, 1, 1)
		if #list == 0 then
			GameTooltip:AddLine(L["Nothing you can afford to learn here."], nil, nil, nil, true)
		else
			local line = #list == 1 and string.format(L["Learns 1 skill for %s."], GetMoneyString(total))
				or string.format(L["Learns %d skills for %s."], #list, GetMoneyString(total))
			GameTooltip:AddLine(line, nil, nil, nil, true)
		end
		GameTooltip:Show()
	end)
	trainAll:SetScript("OnLeave", GameTooltip_Hide)
	hooksecurefunc("ClassTrainerFrame_Update", updateTrainAll)
	updateTrainAll()
end
ns.OnLogin(function()
	if EventUtil and EventUtil.ContinueOnAddOnLoaded then EventUtil.ContinueOnAddOnLoaded("Blizzard_TrainerUI", createTrainAll) end
end)
onChange({ "trainAll" }, updateTrainAll)

---------------------------------------------------------------------------
-- ACCEPT RESURRECTIONS (Flare): at once, never while you or the caster fights
---------------------------------------------------------------------------

QoL.WhileOn("acceptResurrect", "RESURRECT_REQUEST", function(_, inviter)
	if InCombatLockdown() then return end
	local fighting = type(inviter) == "string" and select(2, pcall(UnitAffectingCombat, inviter))
	if canAccess(fighting) and fighting then return end
	AcceptResurrect()
end)

---------------------------------------------------------------------------
-- ACCEPT SUMMONS (Flare): taken 10 seconds after it comes unless you cancel; a small window says where
-- to and counts: Go Now takes it at once, Cancel leaves Blizzard's own pop-up to answer. Never in a
-- fight or where you can't teleport: it waits for that to end.
---------------------------------------------------------------------------

local SUMMON_SECONDS = 10
local S = { listener = CreateFrame("Frame") }
local function summonPending() return C_SummonInfo and (C_SummonInfo.GetSummonConfirmTimeLeft() or 0) > 0 end
local function summonStop()
	S.pending = nil
	if S.ticker then S.ticker:Cancel(); S.ticker = nil end
	S.listener:UnregisterEvent("PLAYER_REGEN_ENABLED")
	S.closing = true
	StaticPopup_Hide("NOLVUS_ACCEPT_SUMMON")
	S.closing = nil
end
local function summonTake()
	if not (S.pending and summonPending()) then summonStop() return end
	if UnitAffectingCombat("player") or (PlayerCanTeleport and not PlayerCanTeleport()) then
		S.listener:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	C_SummonInfo.ConfirmSummon()
	if not gamepad() then StaticPopup_Hide("CONFIRM_SUMMON") end
	summonStop()
end
StaticPopupDialogs["NOLVUS_ACCEPT_SUMMON"] = {
	text = "%s", button1 = L["Go Now"], button2 = CANCEL, hideOnEscape = true, timeout = 0, whileDead = true,
	OnAccept = function() summonTake() end,
	OnCancel = function() if not S.closing then summonStop() end end,
}
S.listener:SetScript("OnEvent", function() C_Timer.After(0.5, summonTake) end)
QoL.WhileOn("acceptSummon", "CONFIRM_SUMMON", function()
	if not C_SummonInfo or S.pending then return end
	S.pending = true
	local area = C_SummonInfo.GetSummonConfirmAreaName and C_SummonInfo.GetSummonConfirmAreaName()
	if not (canAccess(area) and type(area) == "string" and area ~= "") then area = L["your summoner"] end
	StaticPopup_Show("NOLVUS_ACCEPT_SUMMON", string.format(L["Taking the summon to %s in 10 seconds."], area))
	local left = SUMMON_SECONDS
	S.ticker = C_Timer.NewTicker(1, function()
		if not summonPending() then summonStop() return end
		left = left - 1
		if left <= 0 and S.ticker then
			S.ticker:Cancel(); S.ticker = nil
			summonTake()
		end
	end)
end)
onChange({ "acceptSummon" }, function() if not on("acceptSummon") and S.pending then summonStop() end end)

---------------------------------------------------------------------------
-- SKIP GOSSIP and OPEN FLIGHT MAP AT ONCE (Flare §13b): called from QoL/Toggles.lua's GOSSIP_SHOW
---------------------------------------------------------------------------

local TAXI_ICON = 132057
function T.IsServiceGossip(option)
	if not T.serviceIcons then
		T.serviceIcons = { [TAXI_ICON] = true }
		for _, name in ipairs({ "Banker", "Binder", "Taxi", "Trainer", "Vendor", "Tabard", "Petition", "BattleMaster" }) do
			local id = GetFileIDFromPath and GetFileIDFromPath("Interface/GossipFrame/" .. name .. "GossipIcon")
			if id then T.serviceIcons[id] = true end
		end
	end
	return T.serviceIcons[option.overrideIconID or option.icon] or false
end

local function noQuests()
	return #C_GossipInfo.GetAvailableQuests() == 0 and #C_GossipInfo.GetActiveQuests() == 0
end

function T.SkipGossip()
	if not on("skipGossip") or shift() or gamepad() or IsInInstance() or not noQuests() then return false end
	local options = C_GossipInfo.GetOptions() or {}
	local option = #options == 1 and options[1]
	if option and option.gossipOptionID and T.IsServiceGossip(option)
		and (not Enum.GossipOptionStatus or option.status == Enum.GossipOptionStatus.Available)
		and T.gossipPicked ~= option.gossipOptionID then
		T.gossipPicked = option.gossipOptionID
		C_GossipInfo.SelectOption(option.gossipOptionID)
		return true
	end
	return false
end

function T.TaxiMap()
	if not on("flightAutoOpen") or shift() or gamepad() or not noQuests() then return false end
	for _, option in ipairs(C_GossipInfo.GetOptions() or {}) do
		if option.gossipOptionID and (option.icon == TAXI_ICON or option.overrideIconID == TAXI_ICON) then
			C_GossipInfo.SelectOption(option.gossipOptionID)
			return true
		end
	end
	return false
end
ns.RegisterEvent("GOSSIP_CLOSED", function() T.gossipPicked = nil end)

---------------------------------------------------------------------------
-- at login: everything that sets something once
---------------------------------------------------------------------------

ns.OnLogin(function()
	T.ApplyCamera()
	T.ApplyMapFade()
	T.ApplyKeyDown()
	T.ApplyErrors()
	T.ApplyZoneText()
	T.ApplyPortraitNumbers()
	T.ApplyTips()
	T.ApplyLootAlerts()
end)
