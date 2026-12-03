-- Nolvus Guides: puts every 3.0 setting into the Nolvus main window (the 2.x window, Shell\Options.lua).
-- Each section of the settings layout (Settings\Panel.lua) becomes a page; its headers become the
-- page's boxes. Toggles, sliders, dropdowns and buttons use the window's own rows; anything with its
-- own frame (guide list, NPC journal, notes, colours, inputs, status lines) is shown as it is.
local _, NG = ...
local ns = NG.Legacy

local ICON = {
	["Guides"] = "guides", ["NPC Journal"] = "icon-talk", ["General"] = "gear", ["Look and Feel"] = "palette",
	["Guide Window"] = "window", ["Waypoint Arrow"] = "icon-goto", ["Auto"] = "bolt", ["Extras"] = "layers",
	["Travel"] = "icon-fly", ["Gear Advisor"] = "qol-upgrade", ["Map Icons"] = "icon-explore", ["Advanced"] = "sliders", ["About"] = "info", ["World data"] = "info",
}
local GAME_ICON = {
	guides = "INV_Misc_Book_11", npcjournal = "INV_Misc_Book_09", general = "INV_Misc_Gear_01",
	lookandfeel = "INV_Misc_Gem_Variety_02", guidewindow = "Ability_Tracking", waypointarrow = "Ability_Hunter_Pathfinding",
	auto = "INV_Misc_PocketWatch_01", extras = "INV_Misc_Bag_08", travel = "Ability_Mount_Wyvern_01",
	gearadvisor = "INV_Helmet_03", mapicons = "INV_Misc_Map_01", advanced = "Trade_Engineering", about = "INV_Misc_QuestionMark",
	dungeons = "INV_Misc_Map_01", lookup = "INV_Misc_Spyglass_02", studiowriter = "INV_Misc_Book_07", recorder = "INV_Misc_Note_02",
	screenpetsmounts = "INV_Misc_Bag_08", screenarmoursets = "INV_Helmet_03",
	mwtracker = "Ability_Tracking", mwquesting = "INV_Misc_Note_01", mwarrow = "Ability_Hunter_Pathfinding",
	mwmaps = "INV_Misc_Map_01", mwtravel = "Ability_Mount_Wyvern_01", mwother = "INV_Misc_Bag_08",
}
NG.MainGameIcons = GAME_ICON

local function keyOf(name) return (name:lower():gsub("[^%w]", "")) end
function NG.MainPageKey(name) return name and keyOf(name) or nil end

-- A recorder with the 3.0 widget calls: rows the window draws itself come back as specs.
local REC = {}
local function spec(t) t.psSpec = true; return t end
function REC.Header(_, text) return spec({ header = text }) end
function REC.Check(_, key, label, desc) return spec({ kind = "toggle", key = key, label = label, help = desc }) end
function REC.Slider(_, key, label, lo, hi, step, fmt, desc)
	return spec({ kind = "slider", key = key, label = label, min = lo, max = hi, step = step, format = fmt or "%s", help = desc })
end
function REC.Dropdown(_, key, label, options, desc)
	local function conv()
		local out = {}
		for i, o in ipairs(type(options) == "function" and options() or options) do out[i] = { value = o.id, text = o.label } end
		return out
	end
	return spec({ kind = "dropdown", key = key, label = label, help = desc, choices = type(options) == "function" and conv or conv() })
end
-- custom colour pickers: the window's own colour rows, usable while Use custom colours is on
function REC.Color(_, key, label, desc)
	return spec({ kind = "color", key = key, label = label, help = desc, disabled = function() return not NG:Get("customColors") end })
end
function REC.Button(_, label, onClick, desc)
	return spec({ kind = "button", label = label, button = label, help = desc, onClick = onClick })
end

-- The main window's three sections: Tracker, Guide helpers (questing, arrow, maps, travel, vendors)
-- and Nolvus (our own pages). Each setting below is wired to our own code; a setting sits in one
-- section only, so the Nolvus pages leave out the ones listed here while the main window is in use.
local function T(key, label, help) return { kind = "toggle", key = key, label = label, help = help } end
local function S(key, label, lo, hi, step, fmt, help) return { kind = "slider", key = key, label = label, min = lo, max = hi, step = step, format = fmt, help = help } end
-- Tracker Window Size: while dragging, only the tracker's scale changes (live); the setting is
-- written, and the tracker repainted, once on release. Tracker Font Size the same way: only the
-- tracker's text is repainted while dragging.
local function previewScale(v)
	local GF = ns and ns.UI and ns.UI.GuideFrame
	if GF and GF.PreviewScale then GF.PreviewScale(v) end
end
local function trackerScale(row)
	row.release, row.preview = true, previewScale
	return row
end
local function previewFont(v)
	local Th = ns and ns.Theme
	if Th and Th.PreviewGuideFont then Th.PreviewGuideFont(v) end
end
local function trackerFont(row)
	row.release, row.preview = true, previewFont
	return row
end
local function PCT(v) return math.floor(v * 100 + 0.5) .. "%" end

-- The game's own nameplate switches, beside the droplet (it needs them to sit on a mob or NPC).
-- Forever has nameplateShowEnemies and nameplateShowFriendlyNpcs (no nameplateShowFriends).
local function cvarRow(name, label, help)
	if C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name) == nil then return nil end
	return { kind = "toggle", label = label, help = help,
		get = function()
			if C_CVar and C_CVar.GetCVarBool then return C_CVar.GetCVarBool(name) and true or false end
			return GetCVarBool and GetCVarBool(name) and true or false
		end,
		set = function(on)
			if on == nil then return end -- "reset" leaves the game's own setting alone
			if InCombatLockdown and InCombatLockdown() then
				if UIErrorsFrame then UIErrorsFrame:AddMessage("Nameplate settings can't change in combat.", 1, 0.25, 0.25) end
				return
			end
			if C_CVar and C_CVar.SetCVar then C_CVar.SetCVar(name, on and "1" or "0") else SetCVar(name, on and "1" or "0") end
		end }
end

local function dropOff() return not NG:Get("worldDroplet") end
local SECTION_PAGES = {
	{ page = "Tracker", key = "mwtracker", order = 1, icon = "window", parts = {
		{ "Frames", {
			T("framesShown", "Show all frames", "Affects: every Nolvus frame (guide window, arrow, buttons, zone map). Off hides them all."),
			T("lockFrames", "Lock frames", "Affects: guide window, arrow, buttons, zone map. Stops dragging and resizing."),
			T("hideInRaid", "Hide in raids", "Affects: every Nolvus frame. Hidden while you are in a raid group, back when you leave."),
			T("hideInCombat", "Hide frames during combat", "Affects: every Nolvus frame. Back when combat ends."),
		} },
		{ "Guide window", {
			trackerScale(S("windowScale", "Tracker Window Size", 0.5, 2.0, 0.05, PCT, "Affects: the tracker only. 100% is normal; 50% to 200%.")),
			trackerFont(S("trackerFontSize", "Tracker Font Size", 8, 20, 1, "%d", "Affects: the tracker's text only. 11 is normal. Applies when you let go.")),
			S("fontSize", "NPC & Tips Font Size", 8, 20, 1, "%d", "Affects: the NPC & Tips window's text only. 11 is normal."),
			{ kind = "toggle", key = "ui.border", label = "Window border", help = "Affects: the tracker only. Its metal border; off hides it. Other windows keep theirs." },
			{ kind = "toggle", key = "ui.borderAccent", label = "Accent border", help = "Affects: the tracker only. Its metal border takes a light tint of the accent colour (your class colour with Class Color on).", disabled = function() return not ns.Get("ui.border") end },
			{ kind = "dropdown", key = "stepAnchor", label = "Current step position", help = "Affects: guide window. The current step box above the window or under it; it flips side when there is no room.",
				choices = { { value = "top", text = "Top" }, { value = "bottom", text = "Bottom" } } },
			{ kind = "dropdown", key = "tabPosition", label = "Tab position", help = "Affects: guide window. Where the guide tabs sit. Bottom is the default. Side flips to the inward edge so the tabs stay on screen.",
				choices = { { value = "top", text = "Top" }, { value = "side", text = "Left/Right side (auto inward flip)" }, { value = "bottom", text = "Bottom" } } },
			T("showStepList", "Show step list", "Affects: guide window. Off leaves only the current step."),
			(function() local c = S("ui.upcoming", "Upcoming steps", 0, 6, 1, "%d", "Affects: guide window. How many steps the Up next list holds; 0 turns it off. Needs Show step list on."); c.disabled = function() return not NG:Get("showStepList") end; return c end)(),
			T("questLevelTags", "Show quest level", "Affects: guide window step lines. Puts [level] before quest names (from our quest database)."),
			T("stickyFrame", "Sticky steps", "Affects: guide window and quest tracker. Shift-click a step to pin it in a small frame."),
			T("otherRaceGuides", "Show unused guides", "Affects: guide list. Also lists the guides meant for the other races and classes of your faction."),
		} },
		{ "Quest tracker", {
			T("hideGameTracker", "Hide game tracker", "Affects: Blizzard's objective tracker. On by default. Makes it invisible and unclickable (its alpha only; Nolvus never hooks or changes it otherwise). If you see interface errors, turn this off and hide it in Edit Mode instead."),
			T("colorCodeQuest", "Colour quests by level", "Affects: quest tracker titles (the game's own difficulty colours)."),
			(function() local c = T("autoSuperTrack", "Super-track the current step's quest", "Affects: quest tracker. Tells the game to super-track the quest in the current guide step, when you have it. Off while In-world waypoint labels is on (that label super-tracks the waypoint itself)."); c.disabled = function() return NG:Get("worldWaypointLabels") end; return c end)(),
			T("syncWatchList", "Match tracked quests to the guide", "Affects: quest tracker. Tracks the current step's quests when you have them."),
			(function() local c = T("autoTrackLocal", "Only auto-watch local quests", "Affects: quest tracker. Needs Match tracked quests to the guide on. Drops watched quests that are not in this zone and not in the current step."); c.disabled = function() return not NG:Get("syncWatchList") end; return c end)(),
		} },
	} },
	{ page = "Questing", key = "mwquesting", order = 2, icon = "bolt", parts = {
		{ "Quests", {
			T("autoAccept", "Auto accept quests", "Affects: quest windows. Accepts quests by itself; hold Shift to stop it."),
			T("autoAcceptGuideOnly", "Only quests in the current guide", "Affects: auto accept and auto turn-in. Only quests that are in this guide."),
			T("autoTurnIn", "Auto turn in quests", "Affects: quest windows. Turns quests in by itself; hold Shift to stop it."),
			T("autoLootQuest", "Auto loot quest items", "Affects: loot windows. Takes quest items."),
			T("turnInCapOn", "Turn-in cap", "Affects: the guide's route and the arrow. Off (default): the guide's own order. On: when too many quests are ready to hand in, the nearest turn-in comes first."),
			S("maxWaitingTurnIns", "Max waiting turn-ins", 2, 5, 1, "%d", "Affects: the guide's route and the arrow, only while Turn-in cap is on. When this many quests in your log are ready to hand in (and the guide has the NPC), the arrow, GPS and pins go to the nearest turn-in first; the guide order resumes once you are under the number."),
			T("routeOnTheWay", "Take jobs on the way first", "Affects: the guide's route and the arrow. Off (default): the guide's own order. On: a job whose area you stand in, or that lies on the way to the current step, comes first."),
			T("gatherOwnMaterials", "Gather my own materials", "Affects: profession guides. On: the guides send you to gather or farm materials. Off: they assume you buy them."),
			T("autoQuestWatch", "Auto quest tracking", "Affects: quest tracker. The game adds a quest to the tracker when you accept it or its objectives change."),
		} },
		{ "Buttons", {
			T("itemButton", "Show step button", "Affects: a button for the current step: it uses the step's item, or shows the NPC (click to target them) or the object to look for."),
			S("itemButtonSize", "Item button size", 1, 10, 1, "%d", "Affects: item button size. 5 is normal."),
			T("targetButton", "Target button", "Affects: a button that targets the NPC the current step needs."),
			S("targetButtonSize", "Target button size", 1, 10, 1, "%d", "Affects: target button size. 5 is normal."),
		} },
	} },
	{ page = "Arrow and waypoints", key = "mwarrow", order = 3, icon = "icon-goto", parts = {
		{ "Arrow", {
			{ kind = "dropdown", key = "navDisplay", label = "Navigation display",
				help = "Affects: the arrow and the GPS compass. Arrow only (default) is the swinging waypoint arrow. Arrow + GPS also shows a compass strip at the top of the screen with nearby map icons and distances in yards. GPS only shows that compass and hides the arrows. All adds a small ground chevron around your character as well. The in-world waypoint label is unchanged.",
				choices = {
					{ value = "arrow", text = "Arrow only" },
					{ value = "arrow_gps", text = "Arrow + GPS" },
					{ value = "gps", text = "GPS only" },
					{ value = "all", text = "All" },
				} },
			T("showArrow", "Show arrow", "Affects: the waypoint arrow. Off hides the swinging arrow; the GPS compass and in-world label follow their own settings."),
			{ kind = "dropdown", key = "arrowStyle", label = "Arrow style", help = "Affects: arrow. Around your character: the arrow circles the middle of the screen on the side the target lies. Fixed in place: it stays where you drag it.",
				choices = { { value = "orbit", text = "Around your character" }, { value = "fixed", text = "Fixed in place" } } },
			{ kind = "dropdown", key = "arrowIcon", label = "Arrow icon", help = "Affects: the look of the waypoint arrow. Nav chevron is the game's orange navigation arrow. The others are high-res copies of in-game arrows.",
				choices = { { value = "nav", text = "Nav chevron" }, { value = "super", text = "Super-tracker" }, { value = "quest", text = "Quest arrow" }, { value = "vignette", text = "Vignette arrow" }, { value = "solid", text = "3D arrow" } } },
			S("arrowOrbit", "Circle size", 2, 10, 1, "%d", "Affects: arrow. How far from the middle of the screen the arrow circles (Around your character style)."),
			S("arrowScale", "Arrow size", 0.5, 2.0, 0.05, PCT, "Affects: arrow size. 100% is the normal size; 50% to 200%."),
			S("arrowTextSize", "Arrow text size", 8, 20, 1, "%d", "Affects: the name and distance under the arrow."),
			{ kind = "button", label = "Reset arrow position", button = "Reset arrow position", help = "Affects: the fixed arrow. Moves it back to the top of the screen.",
				onClick = function() NG:ResetPosition("arrow") end },
			T("showCorpseArrow", "Show corpse arrow", "Affects: arrow. Points at your body while you are dead."),
			T("autoWaypoints", "Automatic waypoints", "Affects: arrow. Guide steps set the arrow by themselves; off leaves it to your own waypoints."),
			T("worldWaypointLabels", "In-world waypoint labels", "Affects: the world. A floating label sits on the current waypoint with the game's quest circle and icon, the objective text (for example Collect X or an NPC name), and the distance in yards. A direction arrow shows when the point is off the screen. On by default."),
			T("worldDroplet", "Droplet world marker", "Swaps the marker for a gold map-pin that bobs over the target's nameplate."),
			{ kind = "slider", key = "dropletSize", label = "Droplet size", min = 0.5, max = 2.0, step = 0.05, format = PCT,
				help = "Affects: the droplet. 100% is the normal size; 50% to 200%.", disabled = dropOff },
			{ kind = "color", key = "dropletColor", label = "Droplet colour", help = "Affects: the droplet. Click for the colour picker, right-click for gold.",
				shown = function() local g = NG.DROPLET_GOLD or { 1, 0.8, 0.24 }; return g[1], g[2], g[3] end,
				source = function() return "Gold" end, disabled = dropOff },
			cvarRow("nameplateShowEnemies", "Enemy nameplates", "Affects: the game's own enemy nameplates (a game setting, not saved by Nolvus). On lets the droplet sit over the mob to kill or loot."),
			cvarRow("nameplateShowFriendlyNpcs", "Friendly NPC nameplates", "Affects: the game's own friendly NPC nameplates (a game setting). On lets the droplet sit over the NPC to talk to."),
		} },
		{ "Direction colour", {
			T("arrowDirColor", "Colour arrow by direction", "Affects: arrow. Tint the arrow by how well you face the target: bad when facing away, through middle and good, to exact when facing it. Off keeps the art's own colours."),
			{ kind = "color", key = "arrowColorBad", label = "Bad colour (facing away)", help = "Affects: arrow colour when you face away from the target." },
			{ kind = "color", key = "arrowColorMiddle", label = "Middle colour", help = "Affects: arrow colour when the target is off to the side." },
			{ kind = "color", key = "arrowColorGood", label = "Good colour", help = "Affects: arrow colour when you are nearly facing the target." },
			{ kind = "color", key = "arrowColorExact", label = "Exact colour (facing it)", help = "Affects: arrow colour when you face the target." },
			{ kind = "button", label = "Reset arrow colours", button = "Reset arrow colours", help = "Affects: arrow. Puts the four direction colours back to red, orange, orange and yellow.",
				onClick = function() if NG.ResetArrowColors then NG:ResetArrowColors() end end },
		} },
		{ "Your waypoints", {
			T("manualWaypoints", "Manual waypoints", "Affects: world map. Ctrl + right-click places a waypoint, Shift + right-click adds one behind it."),
			S("arrowClearDist", "Arrival distance (yards)", 0, 30, 1, "%d", "Affects: your waypoints. You have reached one at this distance: it is removed and the arrow turns to the next one. 0 never counts as reached. Guide points use their own distance."),
			T("clearFinalOnReach", "Clear final waypoint on reach", "Affects: arrow. Removes your last waypoint when you reach it."),
			T("waypointSound", "Waypoint reached sound", "Affects: arrow. A ping when you reach a waypoint."),
		} },
		{ "Map and minimap pins", {
			T("pinsShow", "Show waypoint pins", "Affects: world map and minimap. Shows the current step (or your own waypoints) as the game's waypoint pins. Right-click one of yours to remove it."),
			T("pinsLines", "Show path dots", "Affects: world map and minimap. A dotted trail between waypoints."),
			T("previewPins", "Show upcoming step pins", "Affects: world map and zone map. Also show pins for the next guide steps after the current one, using the game's untracked waypoint pin. The minimap still only shows the current point."),
			S("previewPinCount", "Number of upcoming pins", 1, 12, 1, "%d", "Affects: upcoming pins. How many upcoming guide steps to show."),
		} },
	} },
	{ page = "Maps", key = "mwmaps", order = 4, icon = "icon-explore", parts = {
		{ "World map", {
			T("mapCoords", "Map coordinates", "Affects: world map. Your position and the cursor position at the bottom."),
			T("mapPreview", "Map preview", "Affects: zone map. Shows it briefly when the guide waypoint changes."),
			S("mapPreviewDuration", "Map preview duration (s)", 1, 30, 1, "%d", "Affects: map preview. How long it stays up."),
		} },
		{ "Zone map", {
			T("zoneMap", "Show zone map", "Affects: a small map of your zone (the game's map art)."),
			T("zoneMapAutoZoom", "Zone map auto zoom", "Affects: zone map. Zooms so you and the waypoint both fit."),
			T("zoneMapAutoHide", "Auto hide zone map", "Affects: zone map. Hide it when there is no waypoint to follow (unless a map preview is showing)."),
			S("zoneMapScale", "Zone map size", 0.7, 1.5, 0.05, PCT, "Affects: the size of the zone map window. 100% is normal; 70% to 150%."),
			{ kind = "button", label = "Reset zone map position", button = "Reset zone map position", help = "Affects: zone map. Moves it back to its default place.",
				onClick = function() NG:ResetPosition("zoneMap") end },
		} },
	} },
	{ page = "Travel", key = "mwtravel", order = 4.2, icon = "icon-fly", parts = {
		{ "Routes", {
			T("travelRouter", "Use travel routes", "Affects: arrow. Finds a quicker way than walking (flights, boats, portals, hearth); off gives a direct waypoint."),
			T("travelShips", "Use boats and portals", "Affects: travel routes. Boats, zeppelins, the tram and city portals."),
			T("autoFlight", "Auto select flight path", "Affects: flight master map. Takes the node of the current Fly to step."),
			T("flightTimer", "Show flight time", "Affects: an on-screen timer while you are on a taxi."),
		} },
	} },
	{ page = "Vendors and reminders", key = "mwother", order = 4.4, icon = "layers", parts = {
		{ "Vendors", {
			T("autoSellJunk", "Auto sell greys", "Affects: merchants. Sells grey items at any merchant, one at a time; stops if you close it."),
			T("sellJunkConfirm", "Ask before selling", "Affects: auto sell. Shows how many greys and for how much first."),
			T("autoRepair", "Auto repair", "Affects: merchants. Repairs your gear."),
			T("autoRepairGuild", "Use guild funds first", "Affects: auto repair. Guild funds when you can; your own gold pays the rest."),
			T("autoBuyGuide", "Buy what the step needs", "Affects: merchants. Buys what the current step needs when this merchant sells it."),
			T("autoBuyConfirm", "Ask before buying", "Affects: step buying. Shows what it will buy and the cost first."),
			T("vendorChat", "Report in chat", "Affects: chat. One line with what was sold, repaired or bought."),
		} },
		{ "Training", {
			T("trainReminder", "Training reminder", "Affects: a class-trainer list after you level up, with costs and a waypoint to the nearest class trainer."),
			T("trainOnLogin", "Training list after login", "Affects: training reminder. Also shows it after you log in."),
			T("autoMount", "Auto mount", "Affects: mounting. Summons a mount when you start moving outdoors."),
		} },
		{ "Reminders", {
			{ kind = "dropdown", key = "remindOutput", label = "Show reminders as", help = "Affects: reminders. Popup on screen, a chat line, or both. A reminder comes up when it starts, comes back only at a merchant, an inn or city, or login, and waits out combat.",
				choices = { { value = "popup", text = "Popup" }, { value = "chat", text = "Chat" }, { value = "both", text = "Popup and chat" } } },
			T("remindSound", "Reminder sound", "Affects: reminders. A sound with each one."),
			S("remindInterval", "Repeat after (minutes)", 1, 60, 1, "%d", "Affects: reminders. The same one never comes back sooner than this."),
			S("remindDuration", "Popup time (seconds)", 3, 30, 1, "%d", "Affects: reminder popup. How long it stays; click it to close it."),
			T("remindFood", "Food", "Affects: reminders. When your food runs low."),
			S("remindFoodMin", "Food: fewer than", 1, 40, 1, "%d", "Affects: food reminder."),
			T("remindWater", "Drink", "Affects: reminders. When your drinks run low (mana users)."),
			S("remindWaterMin", "Drink: fewer than", 1, 40, 1, "%d", "Affects: drink reminder."),
			T("remindAmmo", "Ammo", "Affects: reminders. Hunters, when arrows or bullets run low."),
			S("remindAmmoMin", "Ammo: fewer than", 50, 1000, 50, "%d", "Affects: ammo reminder."),
			T("remindReagents", "Reagents", "Affects: reminders. When a class reagent you carry runs low."),
			S("remindReagentsMin", "Reagents: fewer than", 1, 20, 1, "%d", "Affects: reagent reminder."),
			T("remindBags", "Bag space", "Affects: reminders. When your bags are nearly full."),
			S("remindBagsMin", "Bags: free slots under", 1, 10, 1, "%d", "Affects: bag reminder."),
			T("remindRepair", "Repairs", "Affects: reminders. When your gear is badly damaged."),
			S("remindRepairPct", "Repairs: durability under (%)", 5, 75, 5, "%d", "Affects: repair reminder."),
			T("remindRested", "Rested XP full", "Affects: reminders. When rested XP is full while you rest."),
			T("remindHearth", "Hearthstone", "Affects: reminders. When the step uses your Hearthstone: on cooldown, then ready."),
		} },
	} },
	{ page = "World data", key = "mwcollect", order = 4.6, icon = "info", parts = {
		{ "Nolvus Collector", {
			T("collector.enabled", "Help improve Nolvus data", "Affects: the Nolvus Collector. On by default. Records what your game already sees (quests, NPCs, kills, loot, vendors and zones). The game only writes this to disk when you log out or type /reload; the Nolvus Launcher then sends new rows, about every 10 minutes and after you close the game. Your character name is not included. Type /nolc in chat for a count."),
			T("collector.remindFlush", "Remind me after 10 minutes to /reload", "Affects: the Nolvus Collector. Off by default. After about 10 minutes of new records, posts a one-time chat note that the game still needs a /reload or logout before the launcher can send them."),
		} },
	} },
}
-- rows that are not on this client (a missing CVar) leave holes; close them up
for _, pg in ipairs(SECTION_PAGES) do
	for _, part in ipairs(pg.parts) do
		local list, n, out = part[2], 0, {}
		for k in pairs(list) do if type(k) == "number" and k > n then n = k end end
		for k = 1, n do if list[k] then out[#out + 1] = list[k] end end
		part[2] = out
	end
end
NG.MainSectionOf = { mwtracker = 1, mwquesting = 2, mwarrow = 2, mwmaps = 2, mwtravel = 2, mwother = 2, mwcollect = 3 }
NG.MainSectionNames = { "Tracker", "Guide helpers", "Nolvus" }
local MOVED = {}
for _, pg in ipairs(SECTION_PAGES) do
	for _, part in ipairs(pg.parts) do
		for _, c in ipairs(part[2]) do if c.key then MOVED[c.key] = true end end
	end
end
-- What each of our own pages changes, said at the start of every setting's help line
local AFFECTS = {
	["General"] = "frames and buttons", ["Look and Feel"] = "guide window and arrow look", ["Guide Window"] = "guide window",
	["Waypoint Arrow"] = "arrow, map pins and zone map", ["Auto"] = "questing", ["Extras"] = "extra frames and vendors",
	["Travel"] = "travel routes", ["Gear Advisor"] = "item tooltips", ["Map Icons"] = "world map and minimap icons",
	["Advanced"] = "arrow updates", ["Guides"] = "guides",
}
local function notInMainWindow() return type(NG.MainWindowPages) ~= "table" end

local holder
local function record(def)
	NG.WidgetsOverride = setmetatable({}, { __index = function(_, k) return REC[k] or NG.Widgets[k] end })
	local ok, list = pcall(def.build, holder)
	NG.WidgetsOverride = nil
	if not ok then
		if geterrorhandler then geterrorhandler()(list) end
		return {}
	end
	return list
end

local function widget(frame)
	frame:Hide()
	return { kind = "widget", make = function(view)
		frame:SetParent(view)
		frame:Show()
		return frame
	end }
end

local function register()
	local O = ns.UI.Options
	if not (O and O.Add and NG.SettingsLayout) then return end
	holder = CreateFrame("Frame", nil, UIParent)
	holder:Hide()
	for i, def in ipairs(NG.SettingsLayout) do
		-- Merged into the "Arrow and waypoints" page below.
		if def.name == "Waypoint Arrow" then
			-- skip
		else
		local page, key = def.name, keyOf(def.name)
		local order = def.name == "About" and 200 or i * 5
		local section, controls, overlay = page, {}, nil
		local function flush()
			if #controls > 0 then
				O.Add({ page = page, key = key, icon = ICON[page], order = order, tab = page, section = section, controls = controls, overlay = overlay })
			end
			controls = {}
		end
		for _, item in ipairs(record(def)) do
			if type(item) == "table" and item.psSpec then
				if item.header then
					flush()
					section = item.header
					overlay = item.overlay
				elseif item.key and NG.defaults[item.key] == nil then
					-- no default to fall back on: keep the 3.0 control itself
					local w = NG.Widgets
					if item.kind == "toggle" then controls[#controls + 1] = widget(w.Check(holder, item.key, item.label, item.help))
					elseif item.kind == "slider" then controls[#controls + 1] = widget(w.Slider(holder, item.key, item.label, item.min, item.max, item.step, item.format, item.help))
					end
				else
					item.psSpec = nil
					-- in the main window a setting lives in one section only
					if MOVED[item.key] then item.needs = notInMainWindow end
					if AFFECTS[page] and type(item.help) == "string" and not item.help:find("^Affects:") then
						item.help = "Affects: " .. AFFECTS[page] .. ". " .. item.help
					end
					controls[#controls + 1] = item
				end
			elseif type(item) == "table" and item.GetObjectType then
				controls[#controls + 1] = widget(item)
			end
		end
		flush()
		end
	end
	-- the main window's Tracker and Guide helpers sections
	for _, pg in ipairs(SECTION_PAGES) do
		for _, part in ipairs(pg.parts) do
			O.Add({ page = pg.page, key = pg.key, icon = pg.icon, order = pg.order, tab = pg.page, section = part[1], controls = part[2] })
		end
	end
	-- the main window's own look (the 2.x window's Appearance settings)
	local Theme = ns.Theme
	local function pct(v) return math.floor(v * 100 + 0.5) .. "%" end
	local look = {
		{ kind = "color", key = "ui.accent", label = "Accent colour", linked = { "ui.classAccent" },
			help = "Click to pick your own, right-click to go back to the skin's.",
			shown = function() return Theme.Accent() end, source = function() return "Nolvus Guides gold" end },
		{ kind = "toggle", key = "ui.classAccent", label = "Class Color", help = "Affects: every Nolvus window. The accent takes your class colour: the tracker's highlights and edges, NPC & Tips, the arrow, this window's accents and, with Accent border on, the tracker border." },
		{ kind = "toggle", key = "ui.reduceMotion", label = "Reduce motion", help = "Affects: every Nolvus window. No sliding or popping; fades stay short." },
	}
	-- the accent and motion reach every window, so they sit in All windows, not in Main window (#36)
	look[1].help = "Affects: every Nolvus window. " .. look[1].help
	local mainOnly = {
		{ kind = "slider", key = "ui.textSize", label = "Window text size", min = 0.8, max = 1.4, step = 0.05, format = pct },
		{ kind = "slider", key = "ui.menuScale", label = "Window scale", min = 0.7, max = 1.4, step = 0.05, format = pct, release = true,
			help = "Applies when you let go. Right-click to reset." },
	}
	for _, c in ipairs(mainOnly) do c.help = "Affects: this window only (the guide menu and settings)." .. (c.help and (" " .. c.help) or "") end
	O.Add({ page = "Look and Feel", key = "lookandfeel", tab = "Look and Feel", section = "Main window", controls = mainOnly })
	O.Add({ page = "Look and Feel", key = "lookandfeel", tab = "Look and Feel", section = "All windows", controls = look })
end

NG:AddModule("MainPages", register)

-- Any setting change redraws the open page once, on the next frame.
local pending
function NG:RefreshMain()
	-- not while a slider is being dragged: its own row shows the value, and redrawing the page
	-- under the knob made it jump; the release redraws once
	if NG.SliderDragging then return end
	if pending then return end
	pending = true
	C_Timer.After(0, function()
		pending = false
		local O = ns.UI.Options
		local win = O and O.frame
		local view = O and O.view
		if win and win:IsShown() and view and view:IsShown() and view.Refresh then
			local h = view.Refresh()
			view:SetHeight(h)
			if ns.Widgets and ns.Widgets.ShellBody then ns.Widgets.ShellBody(win, h) end
		end
	end)
end
NG:Watch(nil, function() NG:RefreshMain() end)
