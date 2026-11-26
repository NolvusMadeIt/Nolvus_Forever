-- Nolvus Guides: rare scan.
-- Uses the game's own vignettes (C_VignetteInfo, the skull icons on the minimap) and
-- nameplate classification. Shows an on-screen alert, never a chat message. Click the
-- alert to set a waypoint on the rare (when the game gives its position); right-click hides it.
-- Raid target markers are not set: SetRaidTarget is a restricted call in Forever.
local _, NG = ...

local REALERT = 300 -- seconds before the same rare can alert again
local seen = {}
local alert, hideAt

local function now() return GetTime and GetTime() or 0 end

local function fresh(key)
	local t = seen[key]
	if t and now() - t < REALERT then return false end
	seen[key] = now()
	return true
end

local function ensure()
	if alert then return alert end
	alert = CreateFrame("Button", "NolvusGuidesRareAlert", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	alert:SetSize(280, 44)
	alert:SetPoint("TOP", 0, -170)
	alert:SetClampedToScreen(true)
	alert:SetFrameStrata("HIGH")
	alert:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	if alert.SetBackdrop then
		alert:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12,
			insets = { left = 4, right = 4, top = 4, bottom = 4 },
		})
	end
	alert.icon = alert:CreateTexture(nil, "ARTWORK")
	alert.icon:SetSize(28, 28)
	alert.icon:SetPoint("LEFT", 8, 0)
	alert.title = alert:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	alert.title:SetPoint("TOPLEFT", alert.icon, "TOPRIGHT", 8, -1)
	alert.title:SetPoint("RIGHT", -10, 0)
	alert.title:SetJustifyH("LEFT")
	alert.sub = alert:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	alert.sub:SetPoint("BOTTOMLEFT", alert.icon, "BOTTOMRIGHT", 8, 1)
	alert.sub:SetPoint("RIGHT", -10, 0)
	alert.sub:SetJustifyH("LEFT")
	alert:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and self.mapID and self.x and NG.AddWaypoint then
			NG:AddWaypoint(self.mapID, self.x, self.y, self.name)
		end
		self:Hide()
	end)
	alert:SetScript("OnUpdate", function(self)
		if hideAt and now() > hideAt then self:Hide() end
	end)
	alert:Hide()
	return alert
end

local function show(name, atlas, treasure, mapID, x, y)
	if NG:IsSuppressed() then return end
	local a = ensure()
	a.name, a.mapID, a.x, a.y = name, mapID, x, y
	if atlas and a.icon.SetAtlas then
		a.icon:SetAtlas(atlas)
	else
		a.icon:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01")
	end
	a.title:SetText((treasure and "Treasure: " or "Rare: ") .. name)
	a.sub:SetText(mapID and "Click: waypoint  ·  Right-click: hide" or "Right-click: hide")
	a:Show()
	hideAt = now() + 20
	if NG:Get("rareSound") and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
		PlaySound(SOUNDKIT.RAID_WARNING)
	end
end

local function checkVignette(guid)
	if not (guid and C_VignetteInfo and C_VignetteInfo.GetVignetteInfo) then return end
	local ok, info = pcall(C_VignetteInfo.GetVignetteInfo, guid)
	if not (ok and type(info) == "table") then return end
	local name, atlas = info.name, info.atlasName
	if issecretvalue and (issecretvalue(name) or issecretvalue(atlas)) then return end
	if type(name) ~= "string" or name == "" or info.isDead then return end
	local isTreasure = info.type == 3 or (type(atlas) == "string" and atlas:find("Loot") ~= nil)
	local isRare = type(atlas) == "string" and atlas:find("Kill") ~= nil
	if isTreasure and not NG:Get("rareTreasures") then return end
	if not (isRare or isTreasure) then return end
	if not fresh("v" .. tostring(guid)) or not fresh("n" .. name) then return end
	local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local x, y
	if mapID and C_VignetteInfo.GetVignettePosition then
		local okp, pos = pcall(C_VignetteInfo.GetVignettePosition, guid, mapID)
		if okp and pos and pos.x then x, y = pos.x, pos.y end
	end
	show(name, atlas, isTreasure, x and mapID or nil, x, y)
end

local function scanAll()
	if not (NG:Get("rareScan") and C_VignetteInfo and C_VignetteInfo.GetVignettes) then return end
	local ok, list = pcall(C_VignetteInfo.GetVignettes)
	if not (ok and type(list) == "table") then return end
	for _, guid in ipairs(list) do checkVignette(guid) end
end

local function onPlate(_, unit)
	if not (NG:Get("rareScan") and unit and UnitClassification) then return end
	local ok, class = pcall(UnitClassification, unit)
	if issecretvalue and issecretvalue(class) then return end
	if not ok or (class ~= "rare" and class ~= "rareelite") then return end
	if UnitIsDead and UnitIsDead(unit) then return end
	local name = UnitName(unit)
	if issecretvalue and issecretvalue(name) then return end
	if type(name) ~= "string" or not fresh("n" .. name) then return end
	show(name, class == "rareelite" and "VignetteKillElite" or "VignetteKill", false)
end

NG:AddModule("Rares", function()
	NG:On("VIGNETTE_MINIMAP_UPDATED", function(_, guid, onMinimap)
		if NG:Get("rareScan") and onMinimap then checkVignette(guid) end
	end)
	NG:On("VIGNETTES_UPDATED", scanAll)
	NG:On("NAME_PLATE_UNIT_ADDED", onPlate)
	NG:Watch({ "rareScan", "suppressed" }, function()
		if alert and (not NG:Get("rareScan") or NG:IsSuppressed()) then alert:Hide() end
	end)
end)
