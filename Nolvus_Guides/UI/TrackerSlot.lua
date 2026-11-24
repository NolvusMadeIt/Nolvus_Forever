local ADDON, ns = ...
local UI = ns.UI
local GF = UI and UI.GuideFrame

ns.RegisterDefaults("ui", {
})

local TS = {}
ns.TrackerSlot = TS

local editing = false

local function trackerFrame()
	local f = ObjectiveTrackerFrame
	if type(f) == "table" and f.GetTop then return f end
end

function TS.Editing() return editing end

function TS.InKeystone()
	local C = C_ChallengeMode
	if not (C and C.IsChallengeModeActive) then return false end
	local ok, on = pcall(C.IsChallengeModeActive)
	return ok and on == true
end

function TS.Active()
	if not ns.Get("qol.hideQuestTracker") then return false end
	if ns.GamepadUI and ns.GamepadUI() then return false end
	if TS.InKeystone() then return false end
	return true
end

function TS.GuideInSlot()
	if not TS.Active() then return false end
	if not (ns.GuideShown and ns.GuideShown()) then return false end
	return true
end

function TS.Capture(force)
	if not force and ns.Get("ui.trackerSpotManual") then return false end
	local f = trackerFrame()
	if not f then return false end
	local ok, right, top, scale = pcall(function() return f:GetRight(), f:GetTop(), f:GetEffectiveScale() end)
	if not ok or type(right) ~= "number" or type(top) ~= "number" or type(scale) ~= "number" or scale <= 0 then return false end
	local px, py = math.floor(right * scale + 0.5), math.floor(top * scale + 0.5)
	if px <= 0 or py <= 0 then return false end
	local old = ns.Get("ui.trackerSpot")
	if not (type(old) == "table" and old[1] == px and old[2] == py) then
		ns.Set("ui.trackerSpot", { px, py })
	end
	return true
end

function TS.SaveDrag(F)
	if not F then return end
	local ok, right, top, scale = pcall(function() return F:GetRight(), F:GetTop(), F:GetEffectiveScale() end)
	if not ok or type(right) ~= "number" or type(top) ~= "number" or type(scale) ~= "number" or scale <= 0 then return end
	ns.Set("ui.trackerSpot", { math.floor(right * scale + 0.5), math.floor(top * scale + 0.5) })
	-- its bottom too: Grow upward pins the window's bottom edge in this spot
	local okB, bottom = pcall(function() return F:GetBottom() end)
	if okB and type(bottom) == "number" then ns.Set("ui.trackerBottom", math.floor(bottom * scale + 0.5)) end
	ns.Set("ui.trackerSpotManual", true)
	TS.Place(F)
end

function TS.Docked()
	return TS.GuideInSlot() and not editing
end

function TS.Place(F)
	if not F then return false end
	local spot = ns.Get("ui.trackerSpot")
	if not (type(spot) == "table" and type(spot[1]) == "number" and type(spot[2]) == "number") then
		TS.Capture()
		spot = ns.Get("ui.trackerSpot")
	end
	local s = F:GetEffectiveScale()
	F:ClearAllPoints()
	local bottom = ns.Get("ui.trackerBottom")
	if ns.Get("ui.growUp") and type(bottom) == "number" and type(spot) == "table" and type(spot[1]) == "number" and s and s > 0 then
		-- Grow upward: the bottom edge stays put, longer steps extend the window up
		F:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", spot[1] / s, bottom / s)
	elseif type(spot) == "table" and type(spot[1]) == "number" and type(spot[2]) == "number" and s and s > 0 then
		F:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", spot[1] / s, spot[2] / s)
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -64, -240)
	end
	return true
end

local HIDE_MIGRATION = 1
local function migrateHideSetting()
	local db = ns.DB and ns.DB()
	if type(db) ~= "table" then return end
	if type(db.migrations) ~= "table" then db.migrations = {} end
	if (tonumber(db.migrations.hideQuestTracker) or 0) >= HIDE_MIGRATION then return end
	db.migrations.hideQuestTracker = HIDE_MIGRATION
	local settings = db.settings
	local ui = type(settings) == "table" and settings.ui
	local qol = type(settings) == "table" and settings.qol
	local replaceOff = type(ui) == "table" and ui.replaceTracker == false
	local hideOn = type(qol) == "table" and qol.hideQuestTracker == true
	if replaceOff and not hideOn then
		if type(settings) ~= "table" then
			db.settings = {}
			settings = db.settings
		end
		if type(settings.qol) ~= "table" then settings.qol = {} end
		settings.qol.hideQuestTracker = false
	end
end
ns.OnInit(migrateHideSetting)

local function apply()
	local QoL = ns.QoL
	if QoL and QoL.Toggles and QoL.Toggles.ApplyTracker then QoL.Toggles.ApplyTracker() end
	if GF and GF.frame and GF.ApplyPosition then
		GF.ApplyPosition()
		if GF.Layout then GF.Layout() end
	end
	if ns.QuestTracker and ns.QuestTracker.Refresh then ns.QuestTracker.Refresh() end
end
TS.Apply = apply

ns.On("SETTING_CHANGED", function(path)
	if path == "qol.hideQuestTracker" or path == "qol" or path == "ui.shown" or path == "ui" or path == "" then apply() end
end)
ns.On("GUIDE_SHOWN", apply)
local keystone = nil
local function keystoneCheck()
	local now = TS.InKeystone()
	if now ~= keystone then
		keystone = now
		apply()
	end
end
for _, e in ipairs({ "CHALLENGE_MODE_START", "CHALLENGE_MODE_COMPLETED", "CHALLENGE_MODE_RESET", "PLAYER_ENTERING_WORLD" }) do
	ns.RegisterEvent(e, function() C_Timer.After(0.5, keystoneCheck) end)
end
ns.OnLogin(function()
	TS.Capture()
	apply()
end)

if EventRegistry and EventRegistry.RegisterCallback then
	EventRegistry:RegisterCallback("EditMode.Enter", function()
		editing = true
		if not ns.Get("qol.hideQuestTracker") then return end
		local f = trackerFrame()
		if f and not f:IsShown() and not (f.IsProtected and f:IsProtected() and InCombatLockdown and InCombatLockdown()) then f:Show() end
		if GF and GF.frame and GF.ApplyPosition then GF.ApplyPosition() end
		if ns.QuestTracker and ns.QuestTracker.Refresh then ns.QuestTracker.Refresh() end
	end, TS)
	EventRegistry:RegisterCallback("EditMode.Exit", function()
		editing = false
		if ns.Get("qol.hideQuestTracker") then
			ns.Set("ui.trackerSpotManual", nil)
			TS.Capture(true)
		end
		apply()
	end, TS)
end
