-- Nolvus Guides: merchant, flight timer, auto mount, training reminder,
-- low-health warning, session leveling timer, and quest-log cleanup.
-- On-screen frames only; no chat messages. All actions use Forever UI APIs.
local _, NG = ...

-- Merchant -----------------------------------------------------------------
local function onMerchant()
	if NG:IsSuppressed() then return end
	if NG:Get("autoSellJunk") and C_MerchantFrame and C_MerchantFrame.SellAllJunkItems then
		if not C_MerchantFrame.IsSellAllJunkEnabled or C_MerchantFrame.IsSellAllJunkEnabled() then
			C_MerchantFrame.SellAllJunkItems()
		end
	end
	if NG:Get("autoRepair") and GetRepairAllCost and RepairAllItems then
		local cost, can = GetRepairAllCost()
		if can and cost and cost > 0 then
			if NG:Get("autoRepairGuild") and CanGuildBankRepair and CanGuildBankRepair() then
				RepairAllItems(true)
			else
				RepairAllItems()
			end
		end
	end
end

-- Flight timer (time left from the client's flight times; elapsed when the flight is unknown) -
local flight
local function ensureFlight()
	if flight then return flight end
	flight = CreateFrame("Frame", "NolvusGuidesFlightTimer", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	flight:SetSize(160, 28)
	flight:SetPoint("TOP", 0, -80)
	flight:SetClampedToScreen(true)
	if flight.SetBackdrop then
		flight:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
	end
	flight.text = flight:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	flight.text:SetPoint("CENTER")
	flight:Hide()
	return flight
end

local flightStart
local function flightTick()
	local f = ensureFlight()
	if not NG:Get("flightTimer") or NG:IsSuppressed() then
		f:Hide(); return
	end
	local on = UnitOnTaxi and UnitOnTaxi("player")
	if on then
		flightStart = flightStart or GetTime()
		local sec = math.floor(GetTime() - flightStart)
		local eta = NG.FlightETA and NG:FlightETA()
		if eta then
			-- The client's own flight times (Data\Travel), counted from when you took off.
			local left = math.max(0, math.floor(eta.seconds - (GetTime() - eta.start)))
			f.text:SetText(string.format("Landing in  %d:%02d", math.floor(left / 60), left % 60))
		else
			f.text:SetText(string.format("In flight  %d:%02d", math.floor(sec / 60), sec % 60))
		end
		f:Show()
	else
		flightStart = nil
		f:Hide()
	end
end

-- Auto mount ---------------------------------------------------------------
local function pickMount()
	if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then return end
	local fav, any
	for _, id in ipairs(C_MountJournal.GetMountIDs() or {}) do
		local name, spellID, icon, isActive, isUsable, sourceType, isFavorite, _, _, _, isCollected = C_MountJournal.GetMountInfoByID(id)
		if isCollected and isUsable and not isActive then
			if isFavorite then fav = id; break end
			any = any or id
		end
	end
	return fav or any
end

local mountAcc, wasMoving = 0, false
local function mountTick(dt)
	if not NG:Get("autoMount") then return end
	if NG:IsSuppressed() then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if IsMounted and IsMounted() then return end
	if UnitOnTaxi and UnitOnTaxi("player") then return end
	if IsSwimming and IsSwimming() then return end
	if IsFlying and IsFlying() then return end
	if IsIndoors and IsIndoors() then return end
	if IsFalling and IsFalling() then return end
	if not (GetUnitSpeed and GetUnitSpeed("player") > 0) then
		wasMoving = false
		return
	end
	-- Wait a moment after you start moving so a brief sidestep does not mount.
	if not wasMoving then
		wasMoving = true
		mountAcc = 0
		return
	end
	mountAcc = (mountAcc or 0) + dt
	if mountAcc < 0.8 then return end
	mountAcc = 0
	local id = pickMount()
	if id and C_MountJournal.SummonByID then
		C_MountJournal.SummonByID(id)
	end
end

-- Training reminder (on-screen, not chat) ---------------------------------
local train
local function showTrain()
	if not NG:Get("trainReminder") then return end
	if not train then
		train = CreateFrame("Frame", "NolvusGuidesTrainReminder", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		train:SetSize(260, 40)
		train:SetPoint("TOP", 0, -120)
		train:SetClampedToScreen(true)
		if train.SetBackdrop then
			train:SetBackdrop({
				bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				tile = true, tileSize = 16, edgeSize = 12,
				insets = { left = 4, right = 4, top = 4, bottom = 4 },
			})
		end
		train.text = train:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		train.text:SetPoint("LEFT", 12, 0)
		train.text:SetPoint("RIGHT", -28, 0)
		train.text:SetText("Visit a trainer when you can.")
		local close = CreateFrame("Button", nil, train, "UIPanelCloseButton")
		close:SetPoint("RIGHT", 2, 0)
		close:SetScript("OnClick", function() train:Hide() end)
	end
	train:Show()
	C_Timer.After(20, function() if train then train:Hide() end end)
end

-- Low health warning (on-screen, not chat) --------------------------------
local warn, warnAcc = nil, 0
local function healthTick()
	if not NG:Get("healthWarning") then
		if warn then warn:Hide() end
		return
	end
	if not UnitHealth or not UnitHealthMax then return end
	local max = UnitHealthMax("player") or 0
	if max <= 0 then return end
	local pct = (UnitHealth("player") / max) * 100
	local need = tonumber(NG:Get("healthWarningPct")) or 25
	if pct > need or UnitIsDeadOrGhost("player") then
		if warn then warn:Hide() end
		return
	end
	if not warn then
		warn = CreateFrame("Frame", "NolvusGuidesHealthWarning", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		warn:SetSize(220, 36)
		warn:SetPoint("CENTER", 0, 80)
		warn:SetClampedToScreen(true)
		if warn.SetBackdrop then
			warn:SetBackdrop({
				bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				tile = true, tileSize = 16, edgeSize = 12,
				insets = { left = 4, right = 4, top = 4, bottom = 4 },
			})
		end
		warn.text = warn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		warn.text:SetPoint("CENTER")
	end
	warn.text:SetText(string.format("Low health  %d%%", math.floor(pct + 0.5)))
	warn:Show()
end

-- Session leveling timer ---------------------------------------------------
local xpFrame, xpStart, xpStartXP, xpStartLevel, xpAcc
local function ensureXP()
	if xpFrame then return xpFrame end
	xpFrame = CreateFrame("Frame", "NolvusGuidesLevelTimer", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	xpFrame:SetSize(200, 32)
	xpFrame:SetPoint("TOPLEFT", 20, -80)
	xpFrame:SetClampedToScreen(true)
	xpFrame:SetMovable(true)
	xpFrame:RegisterForDrag("LeftButton")
	xpFrame:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") then self:StartMoving() end
	end)
	xpFrame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("levelTimer", self)
	end)
	if xpFrame.SetBackdrop then
		xpFrame:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
	end
	xpFrame.text = xpFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	xpFrame.text:SetPoint("CENTER")
	NG:RestorePosition("levelTimer", xpFrame, "TOPLEFT", 20, -80)
	return xpFrame
end

local function xpTick()
	local f = ensureXP()
	if not NG:Get("levelTimer") or NG:IsSuppressed() then
		f:Hide(); return
	end
	if not xpStart then
		xpStart = GetTime()
		xpStartXP = UnitXP and UnitXP("player") or 0
		xpStartLevel = UnitLevel and UnitLevel("player") or 0
	end
	local elapsed = math.max(1, GetTime() - xpStart)
	local xp = UnitXP and UnitXP("player") or 0
	local gained = xp - xpStartXP
	-- Ignore a level-up reset (negative gain) by restarting the sample.
	if gained < 0 or (UnitLevel and UnitLevel("player") or 0) ~= xpStartLevel then
		xpStart = GetTime()
		xpStartXP = xp
		xpStartLevel = UnitLevel and UnitLevel("player") or xpStartLevel
		gained = 0
	end
	local perHour = gained / elapsed * 3600
	local max = UnitXPMax and UnitXPMax("player") or 0
	local toGo = max - xp
	local eta = (perHour > 0 and toGo > 0) and (toGo / perHour * 3600) or 0
	local etaText = "---"
	if eta > 0 then
		etaText = string.format("%d:%02d", math.floor(eta / 60), math.floor(eta % 60))
		if eta >= 3600 then
			etaText = string.format("%d:%02d:%02d", math.floor(eta / 3600), math.floor((eta % 3600) / 60), math.floor(eta % 60))
		end
	end
	f.text:SetText(string.format("XP/h  %.0f    Level in  %s", perHour, etaText))
	f:Show()
end

-- Quest log cleanup (user-clicked; one abandon at a time) -----------------
local cleaning
function NG:OrphanQuestIDs()
	local list = {}
	if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return list end
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			if not (NG.GuideHasQuest and NG:GuideHasQuest(info.questID)) then
				list[#list + 1] = { id = info.questID, title = info.title or ("Quest " .. info.questID) }
			end
		end
	end
	return list
end

function NG:CleanupOrphanQuests()
	if cleaning then return end
	local list = NG:OrphanQuestIDs()
	if #list == 0 then return end
	cleaning = true
	local i = 1
	local function step()
		if i > #list then cleaning = nil; return end
		local q = list[i]
		i = i + 1
		if q and C_QuestLog.SetSelectedQuest and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
			C_QuestLog.SetSelectedQuest(q.id)
			C_QuestLog.SetAbandonQuest()
			C_QuestLog.AbandonQuest()
		end
		C_Timer.After(0.4, step)
	end
	step()
end

-- Shared OnUpdate ---------------------------------------------------------
local acc = 0
local ticker
local function startTicker()
	if ticker then return end
	ticker = CreateFrame("Frame")
	ticker:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		mountTick(dt)
		if acc < 0.25 then return end
		acc = 0
		flightTick()
		healthTick()
		xpTick()
	end)
end

NG:AddModule("Extras", function()
	startTicker()
	NG:On("MERCHANT_SHOW", onMerchant)
	NG:On("PLAYER_LEVEL_UP", function() showTrain() end)
	NG:On("PLAYER_CONTROL_LOST", flightTick)
	NG:On("PLAYER_CONTROL_GAINED", flightTick)
	NG:On("PLAYER_ENTERING_WORLD", function()
		flightStart, xpStart = nil, nil
		flightTick(); xpTick()
	end)
	NG:Watch({
		"autoSellJunk", "autoRepair", "autoRepairGuild", "flightTimer", "autoMount",
		"trainReminder", "healthWarning", "healthWarningPct", "levelTimer",
		"standby", "hideInRaid", "hideInCombat", "lockFrames", "position:levelTimer",
	}, function()
		flightTick(); xpTick(); healthTick()
	end)
end)
