-- Nolvus Guides: core. Saved settings, change notifications, events, slash commands.
local ADDON, NG = ...
_G.NolvusGuides = NG
NG.Lazy = NG.Lazy or {} -- big data tables, built on first use

NG.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "?"

-- Every setting the addon has. Saved account-wide in NolvusGuidesDB.settings.
NG.defaults = {
	-- General
	showWindow      = true,
	lockFrames      = false,
	hideInRaid      = false,
	hideInCombat    = false,
	standby         = false,
	minimapButton   = true,
	worldMapButton  = true,
	showArrow       = true,
	-- Look and feel
	theme           = "dusk",
	font            = "default",
	customColors    = false,
	colorBackground = { 0.095, 0.115, 0.178, 0.97 },
	colorList       = { 0.11, 0.133, 0.203, 0.98 },
	colorHighlight  = { 0.139, 0.166, 0.249, 1 },
	colorText       = { 0.967, 0.974, 0.991, 1 },
	preview         = false,
	-- Guide window
	windowScale     = 1.0,
	fontSize        = 11,
	stepAnchor      = "top",     -- "top" or "bottom"
	showStepList    = true,
	hideCompleted   = false,
	hideBackground  = false,
	-- Waypoint arrow
	arrowScale      = 1.0,
	arrowIcon       = "quest",  -- nav / super / quest / vignette (high-res copies of Forever arrows 1, 6, 7, 9)
	arrowTextSize   = 11,
	arrowStyle      = "orbit",   -- "orbit" (circles your character) or "fixed" (stays where dragged)
	arrowOrbit      = 7,         -- size of the circle around your character, 2-10
	arrowClearDist  = 15,        -- yards: you have reached one of your waypoints; 0 = never counts as reached
	clearFinalOnReach = true,    -- clear the last waypoint of yours when you reach it
	manualWaypoints = true,      -- Ctrl / Shift + right-click on the world map places waypoints
	pinsShow        = true,      -- show waypoint pins on the world map and minimap
	pinsLines       = true,      -- dotted line between pins
	previewPins     = true,      -- upcoming guide steps as extra world-map pins
	previewPinCount = 5,         -- how many upcoming steps to show
	zoneMap         = true,      -- small current-zone map (game map art)
	zoneMapAutoZoom = true,      -- zoom so you and the current waypoint both fit
	zoneMapAutoHide = true,      -- hide the zone map when there is no waypoint
	zoneMapScale    = 1.0,       -- size of the zone map window
	mapCoords       = false,     -- player and cursor coords at the bottom of the world map
	mapPreview      = false,     -- briefly show the zone map when a guide waypoint changes
	mapPreviewDuration = 5,      -- seconds the map preview stays up
	trackerGuides   = true,      -- Guides block inside Blizzard's Objective Tracker
	colorCodeQuest  = true,      -- use the game's showQuestDifficultyColor on tracker titles
	autoSuperTrack  = true,      -- super-track the current step's quest
	syncWatchList   = true,      -- add the current step's quests to the watch list
	autoTrackLocal  = false,     -- when syncing, untrack quests that are not in this zone
	autoAccept      = false,     -- accept quests automatically (Shift to stop)
	autoAcceptGuideOnly = true,  -- only auto-accept / turn-in quests that are in the current guide
	autoTurnIn      = false,     -- turn in quests automatically (Shift to stop)
	autoReward      = false,     -- when a turn-in has several rewards, pick the highest item level
	autoLootQuest   = true,      -- loot quest items automatically from a loot window
	skipGossip      = false,     -- if a gossip has a single leftover option, click it
	autoFlight      = false,     -- take the taxi node that matches the current "Fly to" step
	autoBind        = false,     -- confirm innkeeper bind when the current step is Set your hearthstone
	autoShare       = false,     -- share a just-accepted quest with your party
	itemButton      = true,      -- floating use-item button for the current step
	targetButton    = true,      -- floating target button for the current step NPC
	targetInRange   = false,     -- only show the target button when that NPC is your target
	targetMacro     = "",        -- optional custom macro; %n is replaced with the NPC name
	autoSellJunk    = true,      -- sell junk at a merchant (C_MerchantFrame.SellAllJunkItems)
	autoRepair      = true,      -- repair at a merchant
	autoRepairGuild = false,     -- use guild funds for repair when you can
	flightTimer     = true,      -- elapsed time while you are on a taxi
	autoMount       = false,     -- mount a favourite (or first usable) mount when you start moving
	trainReminder   = true,      -- on-screen reminder after you level up
	healthWarning   = false,     -- on-screen warning when health is low
	healthWarningPct = 25,       -- percent health that trips the warning
	levelTimer      = false,     -- session XP per hour and time to level
	stickyFrame     = true,      -- pin steps with Shift-click
	stepTooltips    = true,      -- hover a step in the window to see its lines
	autoTrain       = false,     -- buy every class skill you can afford at a trainer (Shift to stop)
	autoTrainKeep   = 0,         -- gold to keep when auto-training
	rareScan        = true,      -- on-screen alert for rare mobs (game vignettes and nameplates)
	rareTreasures   = false,     -- also alert for treasure vignettes
	rareSound       = true,      -- play the game's raid warning sound with a rare alert
	gearUpgrade     = true,      -- item tooltips say when an item is an item-level upgrade
	partySync       = false,     -- send and show party members' guide step (addon channel, no chat)
	groupQuests     = "always",  -- group-quest steps: always, only in a group, never
	dungeonSteps    = "always",  -- dungeon steps: always, only in a group, never
	travelRouter    = true,      -- work out the quickest way to the guide point (flights, boats, portals, hearth)
	travelArrow     = false,     -- point the arrow at the first stop of that route (flight master, dock)
	travelTracker   = true,      -- show the route in a Travel block in the quest tracker
	travelFlights   = true,      -- use flight paths this character has learned
	travelShips     = true,      -- use boats, zeppelins, the tram and portals
	travelHearth    = true,      -- use the hearthstone when it is ready
	mapIconsWorld   = true,      -- Nolvus icons on the world map
	mapIconsMinimap = true,      -- the same icons on the minimap
	iconSize        = 1.0,       -- icon size on both maps
	iconFlight      = true,      -- flight masters (learned / not learned)
	iconQuestGivers = true,      -- quest givers with quests you can take now
	iconTurnIns     = true,      -- where to turn in finished quests
	iconQuestTargets = true,     -- mobs, items and objects for quests in your log
	iconVendors     = true,      -- vendors
	iconTrainers    = true,      -- trainers
	iconInns        = true,      -- innkeepers
	iconRares       = true,      -- rare mobs
	iconDungeons    = true,      -- dungeon and raid entrances
	iconZoneLevels  = true,      -- zone names with level ranges on continent maps and the map title
	iconLowLevel    = false,     -- also show quest givers for grey (low level) quests
	gearPawnText    = "",        -- Pawn scale string waiting to be imported
	showCorpseArrow = true,      -- point the arrow at your corpse while you are dead or a ghost
	waypointSound   = true,      -- short ping when a waypoint or guide point is reached
	arrowDirColor   = true,      -- tint the arrow by how well you face the target
	arrowColorBad    = { 1, 0, 0, 1 },     -- facing away
	arrowColorMiddle = { 1, 0.5, 0, 1 },
	arrowColorGood   = { 1, 0.5, 0, 1 },
	arrowColorExact  = { 1, 1, 0, 1 },     -- facing it
	updateInterval  = 50,        -- ms between arrow redraws while it is visible
}

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end
NG.CopyValue = copy

-- Settings access --------------------------------------------------------
local listeners = {}

function NG:Get(key)
	local v = self.db.settings[key]
	if v == nil then return self.defaults[key] end
	return v
end

function NG:Set(key, value)
	self.db.settings[key] = copy(value)
	self:Fire(key, value)
end

-- fn(key, value) runs whenever one of `keys` changes (or any key when keys is nil)
function NG:Watch(keys, fn)
	if keys == nil then
		listeners["*"] = listeners["*"] or {}
		table.insert(listeners["*"], fn)
		return
	end
	for _, k in ipairs(keys) do
		listeners[k] = listeners[k] or {}
		table.insert(listeners[k], fn)
	end
end

function NG:Fire(key, value)
	if listeners[key] then for _, fn in ipairs(listeners[key]) do fn(key, value) end end
	if listeners["*"] then for _, fn in ipairs(listeners["*"]) do fn(key, value) end end
end

function NG:ResetAll()
	local keepPositions = self.db.positions
	self.db.settings = {}
	self.db.positions = keepPositions
	for k in pairs(self.defaults) do self:Fire(k, self:Get(k)) end
end

-- Positions (window, arrow) ------------------------------------------------
-- Always re-attach at TOPLEFT so a later width or height change cannot move
-- the top-left corner (a LEFT or CENTER anchor makes the window jump).
function NG:PinFrame(frame)
	if not frame or not frame.GetLeft then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	if not left or not top then return end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

function NG:SavePosition(name, frame)
	self:PinFrame(frame)
	local left, top = frame:GetLeft(), frame:GetTop()
	if not left or not top then return end
	self.db.positions[name] = { "TOPLEFT", "BOTTOMLEFT", left, top, frame:GetWidth(), frame:GetHeight() }
end

function NG:RestorePosition(name, frame, defPoint, defX, defY, sizable)
	local p = self.db.positions[name]
	frame:ClearAllPoints()
	if p then
		frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
		if sizable and p[5] and p[6] then frame:SetSize(p[5], p[6]) end
		if p[1] ~= "TOPLEFT" or p[2] ~= "BOTTOMLEFT" then
			self:PinFrame(frame)
			self:SavePosition(name, frame)
		end
	else
		frame:SetPoint(defPoint, UIParent, defPoint, defX, defY)
		self:PinFrame(frame)
	end
end

function NG:ResetPosition(name)
	self.db.positions[name] = nil
	self:Fire("position:" .. name, nil)
end

-- Visibility rules shared by every frame -----------------------------------
function NG:IsSuppressed()
	if self:Get("standby") then return true end
	if self:Get("hideInRaid") and IsInRaid and IsInRaid() then return true end
	if self:Get("hideInCombat") and UnitAffectingCombat and UnitAffectingCombat("player") then return true end
	return false
end

-- Events -----------------------------------------------------------------
local events = CreateFrame("Frame")
local handlers = {}
function NG:On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		events:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end
events:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if list then for _, fn in ipairs(list) do fn(event, ...) end end
end)

local modules = {}
function NG:AddModule(name, initFn) table.insert(modules, { name = name, init = initFn }) end

NG:On("ADDON_LOADED", function(_, name)
	if name ~= ADDON then return end
	NolvusGuidesDB = NolvusGuidesDB or {}
	local db = NolvusGuidesDB
	db.settings = db.settings or {}
	db.positions = db.positions or {}
	db.minimapAngle = db.minimapAngle or 215
	NG.db = db
	for _, m in ipairs(modules) do m.init(NG) end
	NG.ready = true
end)

-- Raid auto-hide: re-check when the group changes.
local wasSuppressed
local function recheck()
	if not NG.ready then return end
	local s = NG:IsSuppressed()
	if s ~= wasSuppressed then
		wasSuppressed = s
		NG:Fire("suppressed", s)
	end
end
NG:On("GROUP_ROSTER_UPDATE", recheck)
NG:On("PLAYER_ENTERING_WORLD", recheck)
NG:On("PLAYER_REGEN_DISABLED", recheck)
NG:On("PLAYER_REGEN_ENABLED", recheck)
NG:Watch({ "standby", "hideInRaid", "hideInCombat" }, recheck)

-- Slash commands ---------------------------------------------------------
local function help()
	-- Shown in the settings panel instead of chat; open it.
	NG:OpenSettings()
end

SLASH_NOLVUSGUIDES1 = "/nolvus"
SLASH_NOLVUSGUIDES2 = "/ng"
SlashCmdList.NOLVUSGUIDES = function(msg)
	msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if msg == "" or msg == "toggle" then
		if NG:Get("standby") then NG:Set("standby", false) end
		NG:Set("showWindow", not NG:Get("showWindow"))
	elseif msg == "options" or msg == "settings" or msg == "config" then
		NG:OpenSettings()
	elseif msg == "standby" then
		NG:Set("standby", not NG:Get("standby"))
	elseif msg == "lock" then
		NG:Set("lockFrames", not NG:Get("lockFrames"))
	elseif msg == "arrow" then
		NG:Set("showArrow", not NG:Get("showArrow"))
	elseif NG.Engine and NG.Engine.Command and NG.Engine.Command(msg) then
		return
	elseif msg == "reset" then
		NG:ResetPosition("window")
		NG:ResetPosition("arrow")
	else
		local add, x, y = msg:match("^way(%+?)%s+([%d%.]+)[,%s]+([%d%.]+)")
		if x and NG.SetMapWaypoint then
			NG:SetMapWaypoint(tonumber(x), tonumber(y), add == "+")
		else
			help()
		end
	end
end

function NolvusGuides_OnCompartmentClick(_, button)
	if button == "RightButton" then NG:OpenSettings() else SlashCmdList.NOLVUSGUIDES("") end
end
