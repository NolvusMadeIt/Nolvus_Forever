local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL

---------------------------------------------------------------------------
-- SYNC BLIZZARD UI (FlareUI's Modules/Tweaks.lua §4 and Modules/TweaksCVars.lua, MIT; the CVar list
-- comes from Account Wide Interface Settings by ConineSpiritwolf, MIT, LICENSES/
-- AccountWideInterfaceSettings.txt). The source character's per-character Blizzard settings (CVars,
-- Edit Mode layout by name, chat windows, chat colours, bag flags, action bar toggles, guild invite
-- blocking) are kept account-wide (NolvusDB.uiSync), saved on logout and after changes, and applied at
-- login to every other character once per snapshot. Each value carries the time it last changed, so a
-- character copies only what is new to it; a value changed on that character stays until the source
-- changes it. Anything that needs it asks for a reload from a secure button.
---------------------------------------------------------------------------

local Flare = QoL.Flare
local S = {}
QoL.FlareSync = S

ns.RegisterDefaults("qol", { syncUI = false, syncHideAlerts = false })

S.CVARS = {
	"ColorNameplateNameBySelection", "clampTargetNameplateToScreen", "NamePlateClassificationScale", "nameplateClassResourceTopInset",
	"nameplateGameObjectMaxDistance", "nameplateGlobalScale", "nameplateHideHealthAndPower", "NamePlateHorizontalScale",
	"nameplateLargeBottomInset", "nameplateLargerScale", "nameplateLargeTopInset", "nameplateMaxAlpha",
	"nameplateMaxAlphaDistance", "nameplateMaxDistance", "NamePlateMaximumClassificationScale", "nameplateMaxScale",
	"nameplateMaxScaleDistance", "nameplateMinAlpha", "nameplateMinAlphaDistance", "nameplateMinScale",
	"nameplateMinScaleDistance", "nameplateMotion", "nameplateMotionSpeed", "nameplateOccludedAlphaMult",
	"nameplateOtherBottomInset", "nameplateOtherTopInset", "NameplatePersonalClickThrough", "NameplatePersonalHideDelayAlpha",
	"NameplatePersonalHideDelaySeconds", "NameplatePersonalShowAlways", "NameplatePersonalShowInCombat", "NameplatePersonalShowWithTarget",
	"nameplatePlayerLargerScale", "nameplatePlayerMaxDistance", "nameplateResourceOnTarget", "nameplateSelectedAlpha",
	"nameplateSelectedScale", "nameplateSelfAlpha", "nameplateSelfBottomInset", "nameplateSelfScale",
	"nameplateSelfTopInset", "nameplateShowAll", "nameplateShowDebuffsOnFriendly", "nameplateShowEnemies",
	"nameplateShowEnemyGuardians", "nameplateShowEnemyMinions", "nameplateShowEnemyMinus", "nameplateShowEnemyPets",
	"nameplateShowEnemyTotems", "nameplateShowFriendlyBuffs", "nameplateShowFriendlyGuardians", "nameplateShowFriendlyMinions",
	"nameplateShowFriendlyNpcs", "nameplateShowFriendlyPets", "nameplateShowFriendlyTotems", "nameplateShowFriendlyPlayers",
	"nameplateShowFriendlyPlayerMinions",
	"nameplateShowPersonalCooldowns", "nameplateShowSelf", "nameplateTargetBehindMaxDistance", "NamePlateVerticalScale",
	"ShowClassColorInFriendlyNameplate", "ShowClassColorInNameplate", "ShowNamePlateLoseAggroFlash", "nameplateShowOnlyNames",
	"nameplateNotSelectedAlpha", "nameplateRemovalAnimation", "nameplateCommentatorMaxDistance", "showVKeyCastbarSpellName",
	"showVKeyCastbarOnlyOnTarget", "nameplateShowCastBars", "nameplateSimplifiedScale", "nameplateUseClassColorForFriendlyPlayerUnitNames",
	"nameplateShowAllPersonalAuras", "nameplatePlayRemovalAnimation", "nameplateForceShowUnitName", "nameplateCheckDistanceForTarget",
	"raidFramesDisplayAggroHighlight", "raidFramesDisplayClassColor", "raidFramesDisplayDebuffs", "raidFramesDisplayIncomingHeals",
	"raidFramesDisplayOnlyDispellableDebuffs", "raidFramesDisplayPowerBars", "raidFramesHealthText", "raidFramesHeight",
	"raidFramesPosition", "raidFramesWidth", "showPartyPets", "raidOptionLocked",
	"raidOptionIsShown", "raidOptionSortMode", "raidOptionDisplayPets", "raidOptionShowBorders",
	"raidOptionKeepGroupsTogether", "raidOptionDisplayMainTankAndAssist", "raidFramesDisplayOnlyHealerPowerBars", "useCompactPartyFrames",
	"fullSizeFocusFrame", "showDispelDebuffs", "showCastableBuffs", "threatWarning",
	"noBuffDebuffFilterOnTarget", "raidFramesCenterBigDefensive", "raidFramesDispelIndicatorOverlayAnimation", "raidFramesDispelIndicatorOverlay",
	"raidFramesDispelIndicatorType", "raidFramesDisplayLargerRoleSpecificDebuffs", "raidFramesHealthBarColor", "raidFramesHealthBarColorBG",
	"showArenaEnemyCastbar", "showArenaEnemyFrames", "showArenaEnemyPets", "pvpOptionDisplayPets",
	"pvpFramesHealthText", "pvpFramesDisplayPowerBars", "pvpFramesDisplayClassColor", "pvpFramesDisplayOnlyHealerPowerBars",
	"damageMeterEnabled", "damageMeterResetOnNewInstance", "blockChannelInvites", "blockTrades",
	"displaySpellActivationOverlays", "spellActivationOverlayOpacity", "autoLootDefault", "autoLootRate",
	"lossOfControl", "lossOfControlDisarm", "lossOfControlFull", "lossOfControlInterrupt",
	"lossOfControlRoot", "lossOfControlSilence", "SoftTargetEnemy", "SoftTargetEnemyArc",
	"SoftTargetEnemyRange", "SoftTargetForce", "SoftTargetFriend", "SoftTargetFriendArc",
	"SoftTargetFriendRange", "closedInfoFrames", "closedExtraAbiltyTutorials", "lastVoidStorageTutorial",
	"covenantMissionTutorial", "orderHallMissionTutorial", "lastGarrisonMissionTutorial", "shipyardMissionTutorialAreaBuff",
	"shipyardMissionTutorialBlockade", "shipyardMissionTutorialFirst", "dangerousShipyardMissionWarningAlreadyShown", "soulbindsActivatedTutorial",
	"soulbindsLandingPageTutorial", "soulbindsViewedTutorial", "showBattlefieldMinimap", "enableMultiActionBars",
	"multiBarRightVerticalLayout", "enableMouseoverCast", "autoSelfCast", "mapFade",
	"miniWorldMap", "questLogOpen", "questPOI", "questPOILocalStory",
	"questPOIWQ", "scrollToLogQuest", "showDelveEntrancesOnMap", "showQuestObjectivesInLog",
	"showQuestObjectivesOnMap", "showDungeonEntrancesOnMap", "showTamers", "showTamersWQ",
	"dragonRidingRacesFilter", "dragonRidingRacesFilterWQ", "worldQuestFilterAnima", "worldQuestFilterArtifactPower",
	"worldQuestFilterEquipment", "worldQuestFilterGold", "worldQuestFilterProfessionMaterials", "worldQuestFilterReputation",
	"worldQuestFilterResources", "primaryProfessionsFilter", "secondaryProfessionsFilter", "contentTrackingFilter",
	"questHelper", "showBosses", "worldMapOpacity", "digSites",
	"minimapInsideZoom", "minimapShowArchBlobs", "minimapShowQuestBlobs", "minimapZoom",
	"minimapTrackingShowAll", "calendarShowBattlegrounds", "calendarShowDarkmoon", "calendarShowHolidays",
	"calendarShowLockouts", "calendarShowResets", "calendarShowWeeklyHolidays", "cameraSavedDistance",
	"cameraSavedPetBattleDistance", "cameraSavedPitch", "cameraSavedVehicleDistance", "cameraDistanceFixedValue",
	"cameraBobbing", "assistAttack", "autoRangedCombat", "stopAutoAttackOnTargetChange",
	"TargetAutoEnemy", "TargetAutoFriend", "TargetAutoLock", "TargetEnemyAttacker",
	"characterFrameCollapsed", "equipmentManager", "AutoPushSpellToActionBar", "friendsSmallView",
	"friendsViewButtons", "guildNewsFilter", "guildRewardsCategory", "guildRewardsUsable",
	"guildRosterView", "miniCommunitiesFrame", "miniDressUpFrame", "consolidateBuffs",
	"previewTalentsOption", "collapseExpandBuffs", "auctionSortByBuyoutPrice", "auctionSortByUnitPrice",
	"showHonorAsExperience", "showCustomSetDetails", "pvpLocklistMaps0", "pvpLocklistMaps1",
	"missingTransmogSourceInItemTooltips",
}

-- These drift with play (camera distance, windows left open): copied, with no reason to ask for a reload
S.NO_RELOAD = {
	cameraSavedDistance = true, cameraSavedPitch = true, cameraSavedVehicleDistance = true,
	cameraSavedPetBattleDistance = true, minimapZoom = true, minimapInsideZoom = true,
	questLogOpen = true, miniWorldMap = true, characterFrameCollapsed = true, closedInfoFrames = true,
	friendsSmallView = true, friendsViewButtons = true, guildRosterView = true,
	miniCommunitiesFrame = true, miniDressUpFrame = true,
	closedExtraAbiltyTutorials = true, lastVoidStorageTutorial = true, covenantMissionTutorial = true,
	orderHallMissionTutorial = true, lastGarrisonMissionTutorial = true, shipyardMissionTutorialAreaBuff = true,
	shipyardMissionTutorialBlockade = true, shipyardMissionTutorialFirst = true,
	dangerousShipyardMissionWarningAlreadyShown = true, soulbindsActivatedTutorial = true,
	soulbindsLandingPageTutorial = true, soulbindsViewedTutorial = true, guildNewsFilter = true,
	guildRewardsCategory = true, guildRewardsUsable = true, auctionSortByBuyoutPrice = true,
	auctionSortByUnitPrice = true, raidOptionIsShown = true, showBattlefieldMinimap = true,
	nameplateShowAll = true, nameplateShowEnemies = true, nameplateShowFriendlyPlayers = true,
	nameplateShowFriendlyNpcs = true, nameplateShowFriendlyPlayerMinions = true, nameplateShowEnemyMinions = true,
	nameplateShowEnemyMinus = true, nameplateShowEnemyGuardians = true, nameplateShowEnemyPets = true,
	nameplateShowEnemyTotems = true, collapseExpandBuffs = true, consolidateBuffs = true,
}

local function gamepad() return ns.GamepadUI and ns.GamepadUI() or false end

-- The Gamepad UI puts its own values in these while it is on, and takes them out after
function S.GamepadOwns(name)
	if not gamepad() then return false end
	name = name:lower()
	return name:find("^softtarget") ~= nil or name:find("^targetauto") ~= nil or name == "targetenemyattacker"
end

-- CVars another Nolvus switch holds (Flare.ForceCVar): the player's own value travels instead
local FORCED_KEYS = { mapFade = "mapFade", cameraDistanceMaxZoomFactor = "maxZoom", cameraZoomSpeed = "zoomSpeed", ActionButtonUseKeyDown = "keyDown" }
local function forcedValue(name)
	local key = FORCED_KEYS[name]
	local old = key and Flare.Forced()[key]
	if old == nil or old == false then return nil end
	return old
end

local function me()
	local guid, name = UnitGUID("player"), UnitName("player")
	if not (guid and name) then return nil end
	local _, class = UnitClass("player")
	local _, surname = UnitName("player")
	local full = (type(surname) == "string" and surname ~= "") and (name .. " " .. surname) or name
	return { guid = guid, name = name, full = full, realm = GetRealmName(), class = class }
end

local function account()
	local db = ns.DB()
	if type(db.uiSync) ~= "table" then db.uiSync = {} end
	return db.uiSync
end

local function isSource(store)
	local source, guid = store and store.source, UnitGUID("player")
	return type(source) == "table" and guid ~= nil and source.guid == guid
end

local function sourceLabel(source)
	if type(source) ~= "table" then return nil end
	return source.full or source.name or "?"
end

local function cvarKnown(name)
	local ok, value = pcall(C_CVar.GetCVarInfo, name)
	return ok and value ~= nil
end

function S.Same(a, b)
	if type(a) ~= type(b) then return false end
	if type(a) ~= "table" then return a == b end
	for k, v in pairs(a) do
		if not S.Same(v, b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k] == nil then return false end
	end
	return true
end

function S.Stamp(acct, old, store)
	local same = S.Same
	local fresh = old.sourceGuid ~= nil and old.sourceGuid ~= acct.source.guid or old.sourceGuid == nil and old.savedAt == nil
	local now = GetServerTime()
	if old.savedAt and now <= old.savedAt then now = old.savedAt + 1 end
	local changed = fresh
	local oldCVars, oldStamps = old.cvars or {}, old.cvarStamps or {}
	store.cvarStamps = {}
	for name, value in pairs(store.cvars) do
		if fresh or (oldCVars[name] ~= nil and oldCVars[name] ~= value) then
			store.cvarStamps[name] = now
			changed = true
		else
			if oldCVars[name] == nil then changed = true end
			store.cvarStamps[name] = oldStamps[name] or old.savedAt
		end
	end
	for name in pairs(oldCVars) do
		if store.cvars[name] == nil then changed = true end
	end
	local function names(list)
		local out = {}
		for _, v in ipairs(list or {}) do
			if type(v) == "string" then out[#out + 1] = v end
		end
		table.sort(out)
		return out
	end
	local function filters(chat)
		local out = {}
		for i, w in pairs(chat or {}) do out[i] = { messages = names(w.messages), channels = names(w.channels) } end
		return out
	end
	local function looks(chat)
		local out = {}
		for i, w in pairs(chat or {}) do
			out[i] = {}
			for k, v in pairs(w) do
				if k ~= "messages" and k ~= "channels" then out[i][k] = v end
			end
		end
		return out
	end
	local parts = {
		layout = function(s) return { s.editModeLayout, s.editModeLayoutType } end,
		chatFilters = function(s) return filters(s.chat) end,
		chat = function(s) return looks(s.chat) end,
		bags = function(s) return s.bags end,
		bagFlags = function(s) return s.bagFlags end,
		guild = function(s) return s.declineGuildInvites end,
		actionBars = function(s) return s.actionBars end,
		chatColors = function(s) return { s.chatColors, s.chatClassNames } end,
	}
	local oldParts = old.stamps or {}
	store.stamps = {}
	for part, read in pairs(parts) do
		if fresh or not same(read(old), read(store)) then
			store.stamps[part] = now
			changed = true
		else
			store.stamps[part] = oldParts[part] or old.savedAt
		end
	end
	if not changed then return false end
	store.sourceGuid = acct.source.guid
	store.savedAt = now
	acct.snapshot = store
	return true
end

function S.Save(event)
	if not QoL.On("syncUI") or InCombatLockdown() or S.loading then return end
	local acct = account()
	if not acct.source then acct.source = me() end
	if not isSource(acct) then return end
	local old = acct.snapshot or {}
	local store = { cvars = {} }
	for _, name in ipairs(S.CVARS) do
		if cvarKnown(name) then
			local ok, value = pcall(GetCVar, name)
			if S.GamepadOwns(name) then ok, value = true, old.cvars and old.cvars[name] end
			local own = forcedValue(name)
			if own ~= nil then ok, value = true, own end
			if ok and value ~= nil then store.cvars[name] = value end
		end
	end
	local manager = EditModeManagerFrame
	if manager and manager.GetActiveLayoutInfo then
		local ok, active = pcall(manager.GetActiveLayoutInfo, manager)
		if ok and type(active) == "table" then
			store.editModeLayout = active.layoutName
			store.editModeLayoutType = active.layoutType
		end
	end
	store.chat = {}
	local maxWindows = Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows or NUM_CHAT_WINDOWS or 10
	for i = 1, maxWindows do
		local name, size, r, g, b, a, shown, locked, docked, uninteractable = GetChatWindowInfo(i)
		local point, x, y = GetChatWindowSavedPosition(i)
		local width, height = GetChatWindowSavedDimensions(i)
		store.chat[i] = {
			name = name, size = size, r = r, g = g, b = b, a = a,
			shown = shown, locked = locked, docked = docked, uninteractable = uninteractable,
			point = point, x = x, y = y, width = width, height = height,
			messages = { GetChatWindowMessages(i) }, channels = { GetChatWindowChannels(i) },
		}
	end
	-- at a real logout the bag sort setting reads false while it is still true: the last values stay
	if event == "PLAYER_LOGOUT" then
		store.bags, store.bagFlags = old.bags, old.bagFlags
	else
		store.bags = {
			sortRightToLeft = C_Container.GetSortBagsRightToLeft(),
			insertLeftToRight = C_Container.GetInsertItemsLeftToRight(),
			bankAutosortDisabled = C_Container.GetBankAutosortDisabled(),
			backpackSellJunkDisabled = C_Container.GetBackpackSellJunkDisabled(),
			backpackAutosortDisabled = C_Container.GetBackpackAutosortDisabled(),
		}
		store.bagFlags = {}
		for bag = 1, NUM_BAG_SLOTS do
			local flags = {}
			for _, flag in pairs(Enum.BagSlotFlags or {}) do
				local ok, set = pcall(C_Container.GetBagSlotFlag, bag, flag)
				if ok and type(set) == "boolean" then flags[flag] = set end
			end
			store.bagFlags[bag] = flags
		end
	end
	local okDecline, decline = pcall(GetAutoDeclineGuildInvites)
	if okDecline and type(decline) == "boolean" then store.declineGuildInvites = decline end
	store.actionBars = { GetActionBarToggles() }
	store.chatColors, store.chatClassNames = {}, {}
	for chatType, info in pairs(ChatTypeInfo) do
		local ok, r, g, b = pcall(GetMessageTypeColor, chatType)
		if ok and r then store.chatColors[chatType] = { r, g, b } end
		if type(info) == "table" and info.colorNameByClass ~= nil then
			store.chatClassNames[chatType] = info.colorNameByClass and true or false
		end
	end
	S.Stamp(acct, old, store)
end

local saveTimer
local function queueSave()
	if saveTimer then saveTimer:Cancel() end
	saveTimer = C_Timer.NewTimer(5, function() saveTimer = nil S.Save() end)
end

local atLogout
local function setAtLogout(name, value)
	if not atLogout then
		atLogout = {}
		ns.RegisterEvent("PLAYER_LOGOUT", function() for cvar, v in pairs(atLogout) do pcall(SetCVar, cvar, v) end end)
	end
	atLogout[name] = value
end

local function askReload(sourceName, layoutIndex)
	local W = QoL.FlareWindows
	if not (W and W.Ask) or QoL.On("syncHideAlerts") or InCombatLockdown() then return end
	local text = L["Nolvus Guides copied this character's interface settings from %s.\n\nReload now to finish applying them. Until you do, some of Blizzard's own panels - Edit Mode in particular - can throw errors."]:format(sourceName)
	local macro = (layoutIndex and ("/run C_EditMode.SetActiveLayout(" .. layoutIndex .. ")\n") or "") .. "/reload"
	W.Ask(text, L["Reload Now"], L["Later"], macro, nil, nil, not layoutIndex and function() C_UI.Reload() end or nil)
end

function S.Load()
	if not QoL.On("syncUI") then return end
	local acct = account()
	if not acct.source or isSource(acct) then return end
	local store = acct.snapshot
	if not (store and store.savedAt) then return end
	local state = QoL.State()
	if state.syncApplied == store.savedAt or InCombatLockdown() then return end
	local sourceName = sourceLabel(acct.source) or L["another character"]
	S.loading = true
	local since = state.syncApplied
	local function isNew(stamp) return since == nil or (tonumber(stamp) or 0) > since end
	local stamps, cvarStamps = store.stamps or {}, store.cvarStamps or {}
	local function sameCVar(a, b)
		local na, nb = tonumber(a), tonumber(b)
		if na and nb then return math.abs(na - nb) < 1e-4 end
		return tostring(a) == tostring(b)
	end

	local changed = 0
	for name, value in pairs(store.cvars or {}) do
		if isNew(cvarStamps[name]) and not S.GamepadOwns(name) and cvarKnown(name) then
			local ok, current = pcall(GetCVar, name)
			if ok and not sameCVar(current, value) then
				if gamepad() then
					setAtLogout(name, value)
					changed = changed + 1
				elseif pcall(SetCVar, name, value) and not S.NO_RELOAD[name] then
					changed = changed + 1
				end
			end
		end
	end

	-- the Edit Mode layout rides on the reload window's secure button; only one of this input mode,
	-- once per character, and only one the source picked since
	local layoutIndex
	local manager = EditModeManagerFrame
	local info = manager and manager.layoutInfo
	local expected = gamepad() and Enum.InputDeviceInterfaceType.Gamepad or Enum.InputDeviceInterfaceType.Mkb
	if store.editModeLayout and info and info.layouts and not state.syncLayoutTaken and isNew(stamps.layout) then
		for index, layout in ipairs(info.layouts) do
			local sameKind = store.editModeLayoutType == nil or layout.layoutType == store.editModeLayoutType
			if layout.layoutName == store.editModeLayout and sameKind then
				local style = layout.interfaceStyle
				local sameMode = style == expected or (style == nil and expected == Enum.InputDeviceInterfaceType.Mkb)
				if index ~= info.activeLayout and sameMode then
					layoutIndex = index
					state.syncLayoutTaken = true
					if type(state.layoutByMode) ~= "table" then state.layoutByMode = {} end
					state.layoutByMode[gamepad() and "gamepad" or "keyboard"] = { name = layout.layoutName, layoutType = layout.layoutType }
				end
				break
			end
		end
	end

	-- chat windows: tabs read their filters at login, so a filter change asks for the reload
	local chatChanged = false
	local function strings(list)
		local out = {}
		for _, v in ipairs(list or {}) do
			if type(v) == "string" then out[#out + 1] = v end
		end
		return out
	end
	local function sameSet(a, b)
		a, b = strings(a), strings(b)
		if #a ~= #b then return false end
		local seen = {}
		for _, v in ipairs(a) do seen[v] = true end
		for _, v in ipairs(b) do
			if not seen[v] then return false end
		end
		return true
	end
	local function check(before, read, i)
		local ok, after = pcall(function() return { read(i) } end)
		if not ok or not sameSet(before, after) then chatChanged = true end
	end
	local lookNew, filtersNew = isNew(stamps.chat), isNew(stamps.chatFilters)
	if store.chat and (lookNew or filtersNew) then
		for i, w in pairs(store.chat) do
			if lookNew then
				if w.name then pcall(SetChatWindowName, i, w.name) end
				if w.size and w.size >= 10 then pcall(SetChatWindowSize, i, w.size) end
				if w.r then pcall(SetChatWindowColor, i, w.r, w.g, w.b) end
				if w.a then pcall(SetChatWindowAlpha, i, w.a) end
				pcall(SetChatWindowDocked, i, w.docked or false)
				pcall(SetChatWindowLocked, i, w.locked or false)
				pcall(SetChatWindowShown, i, w.shown or false)
				pcall(SetChatWindowUninteractable, i, w.uninteractable or false)
				if w.point and w.x then pcall(SetChatWindowSavedPosition, i, w.point, w.x, w.y) end
				if w.width then pcall(SetChatWindowSavedDimensions, i, w.width, w.height) end
			end
			if w.messages and filtersNew then
				local ok, current = pcall(function() return { GetChatWindowMessages(i) } end)
				current = ok and current or {}
				if not sameSet(current, w.messages) then
					for _, group in ipairs(current) do pcall(RemoveChatWindowMessages, i, group) end
					for _, group in ipairs(w.messages) do pcall(AddChatWindowMessages, i, group) end
					check(current, GetChatWindowMessages, i)
				end
			end
			if w.channels and filtersNew then
				local ok, current = pcall(function() return { GetChatWindowChannels(i) } end)
				current = ok and current or {}
				if not sameSet(current, w.channels) then
					for _, name in ipairs(current) do
						if type(name) == "string" then pcall(RemoveChatWindowChannel, i, name) end
					end
					for _, name in ipairs(w.channels) do
						if type(name) == "string" then pcall(AddChatWindowChannel, i, name) end
					end
					check(current, GetChatWindowChannels, i)
				end
			end
		end
		if gamepad() then
			chatChanged = chatChanged or lookNew
		else
			C_Timer.After(1, function()
				for i = 1, NUM_CHAT_WINDOWS or 10 do pcall(FloatingChatFrame_Update, i, true) end
				pcall(FCF_DockUpdate)
			end)
		end
	end

	local b = store.bags
	if b and isNew(stamps.bags) then
		if b.sortRightToLeft ~= nil then pcall(C_Container.SetSortBagsRightToLeft, b.sortRightToLeft) end
		if b.insertLeftToRight ~= nil then pcall(C_Container.SetInsertItemsLeftToRight, b.insertLeftToRight) end
		if b.bankAutosortDisabled ~= nil then pcall(C_Container.SetBankAutosortDisabled, b.bankAutosortDisabled) end
		if b.backpackSellJunkDisabled ~= nil then pcall(C_Container.SetBackpackSellJunkDisabled, b.backpackSellJunkDisabled) end
		if b.backpackAutosortDisabled ~= nil then pcall(C_Container.SetBackpackAutosortDisabled, b.backpackAutosortDisabled) end
	end
	for bag, flags in pairs(isNew(stamps.bagFlags) and store.bagFlags or {}) do
		for flag, set in pairs(flags) do
			local ok, current = pcall(C_Container.GetBagSlotFlag, bag, flag)
			if ok and current ~= set then pcall(C_Container.SetBagSlotFlag, bag, flag, set) end
		end
	end
	local okDecline, decline = pcall(GetAutoDeclineGuildInvites)
	if store.declineGuildInvites ~= nil and isNew(stamps.guild) and okDecline and decline ~= store.declineGuildInvites then
		pcall(SetAutoDeclineGuildInvites, store.declineGuildInvites)
	end
	local colorsNew = isNew(stamps.chatColors)
	for chatType, c in pairs(colorsNew and store.chatColors or {}) do pcall(ChangeChatColor, chatType, c[1], c[2], c[3]) end
	for chatType, byClass in pairs(colorsNew and store.chatClassNames or {}) do
		local ci = ChatTypeInfo[chatType]
		if ci and (ci.colorNameByClass and true or false) ~= byClass then pcall(SetChatColorNameByClass, chatType, byClass) end
	end
	if store.actionBars and isNew(stamps.actionBars) then
		local toggles = store.actionBars
		C_Timer.After(4, function()
			if InCombatLockdown() then return end
			pcall(SetActionBarToggles, unpack(toggles))
			C_Timer.After(1, function()
				if not InCombatLockdown() and MultiActionBar_Update then pcall(securecall, MultiActionBar_Update) end
			end)
		end)
	end

	if changed > 0 or layoutIndex or chatChanged then
		C_Timer.After(6, function() askReload(sourceName, layoutIndex) end)
	end
	state.syncApplied = store.savedAt
	S.loading = false
end

local function runLoad()
	local ok, err = pcall(S.Load)
	if not ok then
		S.loading = false
		Flare.Note(L["Sync Blizzard UI stopped partway:"] .. " " .. tostring(err))
	end
end

function S.IsSource() return isSource(account()) end
function S.SourceLabel() return sourceLabel(account().source) end

-- the snapshot is taken at once, for the other characters' next login
function S.MakeSource()
	local acct, mine = account(), me()
	if not mine then return end
	if not (type(acct.source) == "table" and acct.source.guid == mine.guid) then acct.snapshot = nil end
	acct.source = mine
	QoL.State().syncApplied = nil
	S.Save()
	Flare.Note(L["This character is now the source: your other characters copy its settings when they log in."])
end

local watched = {}
for _, n in ipairs(S.CVARS) do watched[n:lower()] = true end
QoL.WhileOn("syncUI", "PLAYER_LOGOUT", function(event) S.Save(event) end)
QoL.WhileOn("syncUI", "CVAR_UPDATE", function(_, name)
	if type(name) == "string" and watched[name:lower()] then queueSave() end
end)
QoL.WhileOn("syncUI", "EDIT_MODE_LAYOUTS_UPDATED", queueSave)
QoL.WhileOn("syncUI", "UPDATE_CHAT_WINDOWS", queueSave)
QoL.WhileOn("syncUI", "UPDATE_FLOATING_CHAT_WINDOWS", queueSave)

local function start()
	if not QoL.On("syncUI") then return end
	C_Timer.After(3, function()
		runLoad()
		C_Timer.After(1, function() S.Save() end)
	end)
end
ns.OnLogin(start)
ns.On("SETTING_CHANGED", function(path) if path == "qol.syncUI" and ns.IsLoggedIn() then start() end end)
