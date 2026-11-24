local ADDON, ns = ...
local QoL = ns.QoL

---------------------------------------------------------------------------
-- FISHING (FlareUI's Fishing.lua, MIT)
-- Double-click to fish: with a fishing pole in hand, two quick right-clicks on the world cast Fishing.
-- The first arms an override binding that hands the second click to a secure button, out of combat
-- only. Fishing sounds: from the first cast until you move, fight or zone, the music and ambience go
-- down and sound effects up, so the splash is heard. Your volumes come back after, and at the next
-- login if the game closed mid-session. With both off, no event is registered at all.
---------------------------------------------------------------------------

local Flare = QoL.Flare
local Fishing = {}
QoL.FlareFishing = Fishing

ns.RegisterDefaults("qol", { flareFishCast = false, flareFishSound = false })

local BUTTON_NAME = "NolvusFishingCast"
local FISHING_SPELL = 7620
local DOUBLE_CLICK = 0.4
local SESSION_IDLE = 30

local SOUNDS = {
	Sound_MusicVolume = function(v) return v * 0.3 end,
	Sound_AmbienceVolume = function(v) return v * 0.3 end,
	Sound_SFXVolume = function(v) return math.max(v, 0.8) end,
}

local function castOn() return Flare.On("flareFishCast", "tweaks", "fishCast") end
local function soundOn() return Flare.On("flareFishSound", "tweaks", "fishSound") end

local function fishingName() return C_Spell.GetSpellName(FISHING_SPELL) end

local function poleInHand()
	local itemID = GetInventoryItemID("player", INVSLOT_MAINHAND or 16)
	if not itemID then return false end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
	return classID == Enum.ItemClass.Weapon and subclassID == Enum.ItemWeaponSubclass.Fishingpole
end

local events = CreateFrame("Frame")
local canAccess = rawget(_G, "canaccessvalue")

-- the player's volumes are kept account-wide until put back
local function savedSounds() return ns.DB and ns.DB() end

local inSession, idleTimer = false, nil

local function endSession()
	if idleTimer then idleTimer:Cancel(); idleTimer = nil end
	inSession = false
	events:UnregisterEvent("PLAYER_STARTED_MOVING")
	local db = savedSounds()
	local saved = db and db.fishingSounds
	if not saved then return end
	for name, value in pairs(saved) do pcall(SetCVar, name, value) end
	db.fishingSounds = nil
end

local function startSession()
	if idleTimer then idleTimer:Cancel(); idleTimer = nil end
	if inSession then return end
	local db = savedSounds()
	if not (soundOn() and db) or InCombatLockdown() then return end
	inSession = true
	events:RegisterEvent("PLAYER_STARTED_MOVING")
	if db.fishingSounds then return end
	local saved = {}
	for name, lower in pairs(SOUNDS) do
		local current = tonumber(GetCVar(name))
		if current then
			local want = lower(current)
			if math.abs(want - current) > 0.001 and pcall(SetCVar, name, ("%.2f"):format(want)) then
				saved[name] = tostring(current)
			end
		end
	end
	db.fishingSounds = saved
end

local button, owner
local armed, armedAt = false, 0
local press
local CLICK = { quick = 0.25, travel = 12 }

local function disarm()
	if armed and owner and not InCombatLockdown() then ClearOverrideBindings(owner) end
	armed = false
end

local function buildButton()
	if button then return end
	button = CreateFrame("Button", BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
	button:RegisterForClicks("AnyUp")
	button:SetAttribute("type", "spell")
	button:SetAttribute("useOnKeyDown", false)
	button:Hide()
	button:SetScript("PostClick", disarm)
	owner = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
	owner:SetAttribute("_onstate-combat", [[ if newstate == "combat" then self:ClearBindings() end ]])
	RegisterStateDriver(owner, "combat", "[combat] combat; peace")
end

local function onWorld()
	local foci = GetMouseFoci and GetMouseFoci()
	if foci then
		for _, focus in ipairs(foci) do
			if focus ~= WorldFrame then return false end
		end
		return true
	end
	local focus = GetMouseFocus and GetMouseFocus()
	return focus == nil or focus == WorldFrame
end

local function canCast()
	return castOn() and button and not ns.GamepadUI() and not InCombatLockdown()
		and not UnitChannelInfo("player")
		and not UnitExists("mouseover") and not IsModifierKeyDown() and poleInHand()
end

local function onRightMouse(event)
	if event == "GLOBAL_MOUSE_DOWN" then
		if armed then return end
		if onWorld() and canCast() then
			local x, y = GetCursorPosition()
			press = { at = GetTime(), x = x, y = y }
		else
			press = nil
		end
		return
	end
	if armed then
		C_Timer.After(0, disarm)
		return
	end
	local p = press
	press = nil
	if not p or GetTime() - p.at > CLICK.quick or not canCast() then return end
	local x, y = GetCursorPosition()
	if (x - p.x) ^ 2 + (y - p.y) ^ 2 > CLICK.travel ^ 2 then return end
	local name = fishingName()
	if not (name and C_Spell.GetSpellInfo(name)) then return end
	button:SetAttribute("spell", name)
	SetOverrideBindingClick(owner, true, "BUTTON2", BUTTON_NAME)
	armed, armedAt = true, GetTime()
	local at = armedAt
	local function expire()
		if not armed or armedAt ~= at then return end
		if IsMouseButtonDown("RightButton") then C_Timer.After(0.2, expire) else disarm() end
	end
	C_Timer.After(DOUBLE_CLICK, expire)
end

events:SetScript("OnEvent", function(_, event, ...)
	if event == "GLOBAL_MOUSE_DOWN" or event == "GLOBAL_MOUSE_UP" then
		local mouseButton = ...
		if mouseButton == "RightButton" then
			onRightMouse(event)
		elseif event == "GLOBAL_MOUSE_DOWN" then
			press = nil
			disarm()
		end
		return
	end
	local spellID = select(3, ...)
	if event == "UNIT_SPELLCAST_CHANNEL_START" then
		if (not canAccess or canAccess(spellID)) and spellID and C_Spell.GetSpellName(spellID) == fishingName() then
			startSession()
		end
	elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		if inSession then
			if idleTimer then idleTimer:Cancel() end
			idleTimer = C_Timer.NewTimer(SESSION_IDLE, endSession)
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		Fishing.Apply()
	elseif event == "PLAYER_REGEN_DISABLED" then
		armed, press = false, nil
		endSession()
	else
		endSession()
	end
end)

function Fishing.Apply()
	if InCombatLockdown() then
		events:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	events:UnregisterEvent("PLAYER_REGEN_ENABLED")
	local cast, sound = castOn(), soundOn()
	if not sound then endSession() end
	disarm()
	if not (cast or sound) then
		events:UnregisterAllEvents()
		return
	end
	events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
	events:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
	events:RegisterEvent("PLAYER_REGEN_DISABLED")
	events:RegisterEvent("PLAYER_LEAVING_WORLD")
	if cast then
		buildButton()
		events:RegisterEvent("GLOBAL_MOUSE_DOWN")
		events:RegisterEvent("GLOBAL_MOUSE_UP")
	else
		events:UnregisterEvent("GLOBAL_MOUSE_DOWN")
		events:UnregisterEvent("GLOBAL_MOUSE_UP")
	end
end

ns.OnLogin(function()
	local db = savedSounds()
	if db and db.fishingSounds then
		for name, value in pairs(db.fishingSounds) do pcall(SetCVar, name, value) end
		db.fishingSounds = nil
	end
	Fishing.Apply()
end)

ns.On("SETTING_CHANGED", function(path)
	if path == "qol.flareFishCast" or path == "qol.flareFishSound" or path == "qol" or path == "" then
		Fishing.Apply()
	end
end)
