-- Nolvus Guides: the Nolvus main window (our own frame, not the game's settings panel).
-- It holds the guide picker, the NPC journal and every setting.
-- Left: section list. Right: that section's controls. Every control writes one
-- saved key; the module that owns the key reacts through NG:Watch.
local _, NG = ...
local W = NG.Widgets

local panel, category, main
local sections, navButtons, current, currentIndex = {}, {}, nil, 1

local function themeOptions()
	local t = {}
	for _, th in ipairs(NG.themes) do t[#t + 1] = { id = th.id, label = th.label } end
	return t
end
local function fontOptions()
	local t = {}
	for _, f in ipairs(NG.fonts) do t[#t + 1] = { id = f.id, label = f.label } end
	return t
end

local function confirm(text, fn)
	StaticPopupDialogs.NOLVUSGUIDES_CONFIRM = {
		text = text, button1 = YES, button2 = NO, OnAccept = fn,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	StaticPopup_Show("NOLVUSGUIDES_CONFIRM")
end

local GROUP_MODES = {
	{ id = "always", label = "Always show" },
	{ id = "party", label = "Only when in a group" },
	{ id = "never", label = "Never show" },
}

local reshow -- forward: redraw the visible section

local function zoneName(mapID)
	local info = mapID and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
	return info and info.name or ("Map " .. tostring(mapID))
end

local function listRow(f, i)
	f.rows = f.rows or {}
	local r = f.rows[i]
	if not r then
		r = CreateFrame("Button", nil, f)
		r:SetHeight(20)
		r:RegisterForClicks("LeftButtonUp")
		r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		r.text:SetPoint("LEFT", 6, 0)
		r.text:SetPoint("RIGHT", -6, 0)
		r.text:SetJustifyH("LEFT")
		r.text:SetWordWrap(false)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.rows[i] = r
	end
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * 20)
	r:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	r:Show()
	return r
end

local function hideRows(f, from)
	for i = from, #(f.rows or {}) do f.rows[i]:Hide() end
end

-- Guide picker, grouped by category (Leveling, Professions, ...).
local function GuideList(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(20)
	function f:Refresh()
		local list = NG.GuideList and NG:GuideList() or {}
		local cats, order = {}, {}
		for _, g in ipairs(list) do
			if not cats[g.category] then cats[g.category] = {}; order[#order + 1] = g.category end
			table.insert(cats[g.category], g)
		end
		if not cats.Professions then cats.Professions = {}; order[#order + 1] = "Professions" end
		local n = 0
		for _, cat in ipairs(order) do
			n = n + 1
			local h = listRow(f, n)
			h.text:SetFontObject("GameFontNormal")
			h.text:SetText(cat)
			h:SetScript("OnClick", nil)
			h:SetScript("OnEnter", nil)
			h:EnableMouse(false)
			local items = cats[cat]
			table.sort(items, function(a, b) return (a.minLevel or 0) < (b.minLevel or 0) end)
			if #items == 0 then
				n = n + 1
				local r = listRow(f, n)
				r.text:SetFontObject("GameFontDisable")
				r.text:SetText("    No " .. cat:lower() .. " guides are installed yet.")
				r:SetScript("OnClick", nil)
				r:SetScript("OnEnter", nil)
				r:EnableMouse(false)
			end
			for _, g in ipairs(items) do
				n = n + 1
				local r = listRow(f, n)
				r:EnableMouse(true)
				r.text:SetFontObject(g.current and "GameFontGreen" or "GameFontHighlight")
				local lv = g.minLevel and string.format(" (%d-%d)", g.minLevel, g.maxLevel or g.minLevel) or ""
				r.text:SetText("    " .. g.title .. lv .. (g.current and "  - current" or ""))
				r:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetText(g.title)
					GameTooltip:AddLine("Click to load this guide. Your progress in each guide is kept.", 1, 1, 1, true)
					GameTooltip:Show()
				end)
				r:SetScript("OnClick", function()
					if g.current then return end
					if NG:LoadGuideById(g.id) then
						NG:Set("showWindow", true)
						if reshow then reshow() end
					end
				end)
			end
		end
		hideRows(f, n + 1)
		f:SetHeight(math.max(20, n * 20))
	end
	return f
end

-- NPC journal: the NPCs of the loaded guide (our own guide data), with a model of
-- your target when it is one of them. Click a name for a waypoint.
local function NpcJournal(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(20)
	local model = CreateFrame("PlayerModel", nil, f)
	model:SetSize(160, 160)
	model:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, 0)
	local cap = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	cap:SetPoint("TOP", model, "BOTTOM", 0, -2)
	cap:SetWidth(160)
	local body = CreateFrame("Frame", nil, f)
	body:SetPoint("TOPLEFT")
	body:SetPoint("RIGHT", model, "LEFT", -8, 0)
	body:SetHeight(20)
	local names = {}
	local function showModel()
		local t = UnitExists and UnitExists("target") and not UnitIsPlayer("target") and UnitName("target")
		if issecretvalue and issecretvalue(t) then t = nil end
		if t and names[t] then
			model:SetUnit("target")
			model:Show()
			cap:SetText(t)
		else
			model:ClearModel()
			cap:SetText("Target an NPC from this list to see its model.")
		end
	end
	f:RegisterEvent("PLAYER_TARGET_CHANGED")
	f:SetScript("OnEvent", function() if f:IsVisible() then showModel() end end)
	function f:Refresh()
		local list = NG.GuideNPCs and NG:GuideNPCs() or {}
		names = {}
		for i, e in ipairs(list) do
			names[e.name] = true
			local r = listRow(body, i)
			r.text:SetText(string.format("%s  |cff999999%s %.1f, %.1f|r", e.name, zoneName(e.map), e.x, e.y))
			r:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(e.name)
				GameTooltip:AddLine(zoneName(e.map) .. string.format("  %.1f, %.1f", e.x, e.y), 1, 1, 1)
				for _, q in ipairs(e.quests) do GameTooltip:AddLine(q, 1, 0.82, 0) end
				GameTooltip:AddLine("Click: waypoint to this NPC.", 0.7, 0.7, 0.7)
				GameTooltip:Show()
			end)
			r:SetScript("OnClick", function()
				if NG.AddWaypoint then NG:AddWaypoint(e.map, e.x / 100, e.y / 100, e.name) end
			end)
		end
		if #list == 0 then
			local r = listRow(body, 1)
			r.text:SetText("No guide loaded.")
			r:SetScript("OnClick", nil)
			r:SetScript("OnEnter", nil)
		end
		hideRows(body, math.max(#list, 1) + 1)
		body:SetHeight(math.max(1, #list) * 20)
		f:SetHeight(math.max(190, #list * 20))
		showModel()
	end
	return f
end

local layout = {
	{ name = "Guides", build = function(p) return {
		W.Header(p, "Pick a guide"),
		W.Note(p, "The guide loads in the guide window. Profession guides appear under Professions when they are installed."),
		GuideList(p),
		W.Header(p, "Group content"),
		W.Dropdown(p, "groupQuests", "Group quest steps", GROUP_MODES, "Steps our guides tag as group quests (elite quests that need help)."),
		W.Dropdown(p, "dungeonSteps", "Dungeon steps", GROUP_MODES, "Steps our guides tag as dungeon runs."),
	} end },
	{ name = "NPC Journal", build = function(p) return {
		W.Note(p, "Every NPC in the current guide, from the guide itself. Hover for its quests, click for a waypoint."),
		NpcJournal(p),
	} end },
	{ name = "General", build = function(p) return {
		W.Header(p, "Frames"),
		W.Check(p, "showWindow", "Show guide window", "Show or hide the guide window."),
		W.Check(p, "lockFrames", "Lock frames", "Stop the guide window and waypoint arrow from being moved or resized."),
		W.Check(p, "hideInCombat", "Hide in combat", "Hide Nolvus Guides frames while you are in combat. They come back when combat ends."),
		W.Check(p, "hideInRaid", "Hide in raids", "Hide the guide window and arrow while you are in a raid group."),
		W.Check(p, "standby", "Standby mode", "Hide every Nolvus Guides frame and stop all updates until you turn this off (or click the minimap button)."),
		W.Header(p, "Features"),
		W.Check(p, "minimapButton", "Minimap button", "Show the Nolvus Guides button on the minimap edge."),
		W.Check(p, "worldMapButton", "World map button", "Show a button on the world map that shows or hides the guide window."),
		W.Check(p, "showArrow", "Show waypoint arrow", "Show the arrow that points at the current waypoint or your map pin."),
	} end },
	{ name = "Look and Feel", build = function(p) return {
		W.Header(p, "Theme"),
		W.Dropdown(p, "theme", "Theme", themeOptions, "Colour set for the window, step list and arrow."),
		W.Dropdown(p, "font", "Font", fontOptions, "Font used by the guide window and arrow text."),
		W.Header(p, "Custom colours"),
		W.Check(p, "customColors", "Use custom colours", "Use the colours below instead of the theme's."),
		W.Color(p, "colorBackground", "Window background"),
		W.Color(p, "colorList", "Step list background"),
		W.Color(p, "colorHighlight", "Current step highlight"),
		W.Color(p, "colorText", "Text colour"),
		W.Button(p, "Copy theme colours", function()
			NG:Set("customColors", false)
			NG:Set("colorBackground", NG:Color("background"))
			NG:Set("colorList", NG:Color("list"))
			NG:Set("colorHighlight", NG:Color("highlight"))
			NG:Set("colorText", NG:Color("text"))
			NG:Set("customColors", true)
		end, "Start the custom colours from the current theme."),
		W.Header(p, "Preview"),
		W.Check(p, "preview", "Preview mode", "Fill the guide window with sample steps so you can see your layout and colours."),
	} end },
	{ name = "Guide Window", build = function(p) return {
		W.Header(p, "Size and text"),
		W.Slider(p, "windowScale", "Window scale", 0.5, 2.0, 0.05, "%.2f", "Size of the guide window."),
		W.Slider(p, "fontSize", "Font size", 8, 20, 1, "%d", "Text size in the guide window."),
		W.Header(p, "Layout"),
		W.Dropdown(p, "stepAnchor", "Current step position",
			{ { id = "top", label = "Top" }, { id = "bottom", label = "Bottom" } },
			"Put the current step card above or below the step list."),
		W.Check(p, "showStepList", "Show step list", "Show the scrolling list of steps. Off leaves only the current step."),
		W.Check(p, "hideCompleted", "Hide completed steps", "Leave finished steps out of the step list."),
		W.Check(p, "hideBackground", "Hide background", "Make the window background, bars and border transparent."),
		W.Button(p, "Reset window position", function() NG:ResetPosition("window") end,
			"Move the guide window back to the left side of the screen at its default size."),
	} end },
	{ name = "Waypoint Arrow", build = function(p) return {
		W.Note(p, "The arrow points at your own waypoint first (a map pin placed with Ctrl + click on the world map, Ctrl or Shift + right-click, or /ng way X Y; /ng way+ X Y adds one behind), then at the current guide step."),
		W.Header(p, "Arrow"),
		W.Dropdown(p, "arrowStyle", "Arrow style",
			{ { id = "orbit", label = "Around your character" }, { id = "fixed", label = "Fixed in place" } },
			"Around your character: the arrow circles the middle of the screen on the side the target lies. Fixed in place: it stays where you drag it."),
		W.Dropdown(p, "arrowIcon", "Arrow icon",
			{ { id = "nav", label = "Nav chevron" }, { id = "super", label = "Super-tracker" }, { id = "quest", label = "Quest arrow" }, { id = "vignette", label = "Vignette arrow" } },
			"Look of the waypoint arrow. Each is a clean high-res copy of a Forever in-game arrow, so it stays sharp when you make it bigger."),
		W.Slider(p, "arrowOrbit", "Circle size", 2, 10, 1, "%d", "How far from the middle of the screen the arrow circles (Around your character style)."),
		W.Slider(p, "arrowScale", "Arrow size", 0.5, 2.0, 0.05, "%.2f", "Size of the arrow. 2.0 is the art's full size (128 px); it is never drawn larger, so it stays sharp."),
		W.Slider(p, "arrowTextSize", "Arrow text size", 8, 20, 1, "%d", "Size of the name and distance under the arrow."),
		W.Button(p, "Reset arrow position", function() NG:ResetPosition("arrow") end, "Move the fixed arrow back to the top of the screen."),
		W.Header(p, "Direction colour"),
		W.Check(p, "arrowDirColor", "Colour arrow by direction", "Tint the arrow by how well you face the target: bad when facing away, through middle and good, to exact when facing it. Off keeps the art's own colours."),
		W.Color(p, "arrowColorBad", "Bad colour (facing away)", "Arrow colour when you face away from the target.", true),
		W.Color(p, "arrowColorMiddle", "Middle colour", "Arrow colour when the target is off to the side.", true),
		W.Color(p, "arrowColorGood", "Good colour", "Arrow colour when you are nearly facing the target.", true),
		W.Color(p, "arrowColorExact", "Exact colour (facing it)", "Arrow colour when you face the target.", true),
		W.Button(p, "Reset arrow colours", function() NG:ResetArrowColors() end, "Put the four direction colours back to red, orange, orange and yellow."),
		W.Header(p, "Corpse and sound"),
		W.Check(p, "showCorpseArrow", "Show corpse arrow", "While you are dead or a ghost, point the arrow at your corpse (named My Corpse). It goes when you are alive again."),
		W.Check(p, "waypointSound", "Waypoint reached sound", "Play a short ping when you reach one of your waypoints or a guide point."),
		W.Header(p, "Your waypoints"),
		W.Check(p, "manualWaypoints", "Manual waypoints", "Ctrl + right-click on the world map starts a waypoint, Shift + right-click adds another behind it. Turn off if the keys clash with another addon."),
		W.Slider(p, "arrowClearDist", "Arrival distance (yards)", 0, 30, 1, "%d", "You have reached a waypoint of yours at this distance: it is removed and the arrow turns to the next one. 0 never counts as reached. Guide points use their own distance."),
		W.Check(p, "clearFinalOnReach", "Clear final waypoint on reach", "Remove the last waypoint of yours when you reach it. Off keeps it and the arrow says You are here."),
		W.Header(p, "Map and minimap pins"),
		W.Check(p, "pinsShow", "Show waypoint pins", "Show your waypoints, or the guide's current point, as small pins on the world map and minimap. Right-click one of yours to remove it."),
		W.Check(p, "pinsLines", "Show path dots", "Dotted line between the pins (on the minimap, from you to the first pin)."),
		W.Check(p, "previewPins", "Show upcoming step pins", "On the world map and the zone map, also show pins for the next guide steps after the current one, using the game's untracked waypoint pin. The minimap still only shows the current point, so the rim arrow and path dots stay as they are."),
		W.Slider(p, "previewPinCount", "Number of upcoming pins", 1, 12, 1, "%d", "How many upcoming guide steps to show as extra pins."),
		W.Header(p, "Zone map"),
		W.Check(p, "zoneMap", "Show zone map", "A small map of your current zone, drawn with the game's own map art (unfogged). Drag it when frames are unlocked."),
		W.Check(p, "zoneMapAutoZoom", "Zone map auto zoom", "Automatically zoom the zone map so you and the current waypoint both fit."),
		W.Check(p, "zoneMapAutoHide", "Auto hide zone map", "Hide the zone map when there is no waypoint to follow (unless a map preview is showing)."),
		W.Slider(p, "zoneMapScale", "Zone map size", 0.7, 1.5, 0.05, "%.2f", "Size of the zone map window."),
		W.Button(p, "Reset zone map position", function() NG:ResetPosition("zoneMap") end, "Move the zone map back to its default place."),
		W.Header(p, "Map extras"),
		W.Check(p, "mapCoords", "Map coordinates", "Show your position and the cursor position at the bottom of the world map."),
		W.Check(p, "mapPreview", "Map preview", "When the guide's waypoint changes, briefly show the zone map so you can see the next point."),
		W.Slider(p, "mapPreviewDuration", "Map preview duration (s)", 1, 30, 1, "%d", "How long the zone map stays up for a map preview."),
		W.Header(p, "Tracker"),
		W.Check(p, "trackerGuides", "Show Guides in the quest tracker", "Adds a Guides block to Blizzard's Objective Tracker. The quest list itself stays the game's."),
		W.Check(p, "colorCodeQuest", "Colour-code quests by level", "Uses the game's own quest difficulty colours on tracker titles (the showQuestDifficultyColor setting)."),
		W.Check(p, "autoSuperTrack", "Super-track the current step's quest", "Tell the game to super-track the quest in the current guide step, when you have it."),
		W.Check(p, "syncWatchList", "Watch the current step's quests", "Automatically add the current step's quests to Blizzard's watch list when you have them."),
		W.Check(p, "autoTrackLocal", "Only auto-watch local quests", "When watch-sync is on, drop watched quests that are not in this zone and not in the current step."),
	} end },
	{ name = "Auto", build = function(p) return {
		W.Header(p, "Accept and turn-in"),
		W.Note(p, "Hold Shift to stop any of these for a moment, the same way Dugi and RestedXP do."),
		W.Check(p, "autoAccept", "Auto accept", "Accept quests automatically when a quest window or gossip list opens."),
		W.Check(p, "autoAcceptGuideOnly", "Only quests in the current guide", "When auto accept or auto turn-in is on, only handle quests that appear in this guide."),
		W.Check(p, "autoTurnIn", "Auto turn-in", "Turn in quests automatically. If there is no reward choice, or only one reward, it is taken."),
		W.Check(p, "autoReward", "Auto-pick a reward when there is a choice", "If a turn-in has several rewards, pick the one with the highest item level. Off leaves the choice to you."),
		W.Check(p, "skipGossip", "Skip gossip", "If a gossip window is left with exactly one option after quests are handled, click it."),
		W.Header(p, "Loot, travel, and party"),
		W.Check(p, "autoLootQuest", "Auto loot quest items", "When a loot window opens, take items marked as quest items."),
		W.Check(p, "autoFlight", "Auto select flight path", "When the flight map opens, take the node that matches this step's Fly to location, if exactly one node matches."),
		W.Check(p, "autoBind", "Innkeeper bind automation", "Confirm an innkeeper bind only when the current step is to set your hearthstone."),
		W.Check(p, "autoShare", "Share accepted quests", "If you are in a party, share a quest you just accepted."),
		W.Header(p, "Trainer"),
		W.Check(p, "autoTrain", "Auto-train skills", "At a class trainer, learn every skill you can afford, one after another, with the game's own trainer calls. Off by default. Profession trainers are left alone. Hold Shift when you open the trainer to stop it."),
		W.Slider(p, "autoTrainKeep", "Gold to keep when training", 0, 100, 1, "%d", "Auto-train never spends below this much gold."),
		W.Header(p, "Item and target buttons"),
		W.Check(p, "itemButton", "Show item button", "A floating button that uses the current step's item (or the quest's usable item). Drag it when frames are unlocked."),
		W.Check(p, "targetButton", "Show target button", "A floating button that targets the NPC named in the current step."),
		W.Check(p, "targetInRange", "Only show target button when targeted", "Hide the target button until that NPC is already your target (the game has no range check for a named NPC)."),
		W.Input(p, "targetMacro", "Custom target macro", "Optional. Leave blank for /targetexact Name. Use %n for the NPC name. Changes apply out of combat."),
		W.Button(p, "Reset item and target button positions", function()
			NG:ResetPosition("itemButton")
			NG:ResetPosition("targetButton")
		end, "Move the item and target buttons back to their default places."),
	} end },
	{ name = "Extras", build = function(p) return {
		W.Header(p, "Merchant"),
		W.Check(p, "autoSellJunk", "Auto sell junk", "At a merchant, sell grey junk using the game's own sell-all-junk command."),
		W.Check(p, "autoRepair", "Auto repair", "Repair your gear when you open a merchant who can repair."),
		W.Check(p, "autoRepairGuild", "Use guild funds for repair", "If auto repair is on and you can use the guild bank, repair with guild funds first."),
		W.Header(p, "Travel and reminders"),
		W.Check(p, "flightTimer", "Flight timer", "While you are on a taxi, show how long you have been flying. This is elapsed time only; Forever has no flight-duration table."),
		W.Check(p, "autoMount", "Auto mount", "When you start moving outdoors and are not in combat, summon a favourite mount (or the first usable one). Off by default."),
		W.Check(p, "trainReminder", "Training reminder", "After you level up, show a short on-screen reminder to visit a trainer. No chat messages."),
		W.Check(p, "healthWarning", "Low health warning", "Show an on-screen warning when your health drops below the threshold. No chat messages."),
		W.Slider(p, "healthWarningPct", "Health warning percent", 5, 50, 1, "%d", "The health percent that trips the low-health warning."),
		W.Check(p, "levelTimer", "Session leveling timer", "Show this session's XP per hour and an estimate of time to the next level. Drag it when frames are unlocked."),
		W.Header(p, "Rares"),
		W.Check(p, "rareScan", "Rare scan", "Alert on screen when a rare mob shows up: the game's own minimap vignettes and rare nameplates. Click the alert for a waypoint, right-click to hide it. No chat messages."),
		W.Check(p, "rareTreasures", "Also alert for treasures", "Treasure vignettes on the minimap alert too."),
		W.Check(p, "rareSound", "Rare alert sound", "Play the game's raid warning sound with a rare alert."),
		W.Header(p, "Gear"),
		W.Check(p, "gearUpgrade", "Show item level upgrades", "Item tooltips say when an item you can wear has a higher item level than what you have on in that slot. Item level only: Nolvus has no stat weights."),
		W.Header(p, "Party"),
		W.Check(p, "partySync", "Party progress sync", "Share your guide step with party members who also run Nolvus Guides, and show theirs in the Guides tracker block. Only progress is shared, never the guide. Uses the hidden addon channel, no chat."),
		W.Header(p, "Window"),
		W.Check(p, "stickyFrame", "Sticky frame", "Shift-click a step in the window or the Guides tracker to pin it in a small frame. Right-click a pin to remove it."),
		W.Check(p, "stepTooltips", "Step tooltips", "Hover a step in the guide window to see its lines in a tooltip."),
		W.Header(p, "Quest log"),
		W.Button(p, "Drop quests not in this guide", function()
			local n = NG.OrphanQuestIDs and #NG:OrphanQuestIDs() or 0
			if n == 0 then return end
			confirm("Abandon " .. n .. " quest(s) that are not in the current guide? This cannot be undone.", function()
				NG:CleanupOrphanQuests()
			end)
		end, "Abandons quests in your log that do not appear in this guide, one at a time. You will be asked to confirm."),
	} end },
	{ name = "Advanced", build = function(p) return {
		W.Slider(p, "updateInterval", "Arrow update interval (ms)", 16, 250, 1, "%d",
			"How often the arrow redraws while it is on screen. Higher uses less CPU. It does nothing while the arrow is hidden."),
		W.Button(p, "Reset all settings", function()
			confirm("Reset every Nolvus Guides setting to its default?", function() NG:ResetAll() end)
		end, "Put every setting back to its default. Frame positions are kept."),
		W.Note(p, "Settings are saved for your whole account. Commands: /ng (show/hide window), /ng options, /ng standby, /ng lock, /ng arrow, /ng reset, /ng way X Y, /ng way+ X Y, /ng skip (skip the current step), /ng restart (start the guide again)."),
	} end },
	{ name = "About", build = function(p) return {
		W.Header(p, "Nolvus Guides"),
		W.Note(p, "Version " .. (NG.version or "?") .. "."),
		W.Note(p, "The four waypoint arrow icons are our own high-res drawings of Forever in-game arrows (nav, super-tracker, quest, vignette)."),
		W.Note(p, "Based on RestedXP Guides, CC BY-NC-SA 4.0"),
		W.Note(p, "Includes the Nolvus Guides leveling guides: your race's starting zone, then the zone chain to level 60. Steps complete on their own as you accept, finish and turn in quests."),
	} end },
}

local function refreshSection(sec)
	if not sec then return end
	for _, c in ipairs(sec.controls) do if c.Refresh then c:Refresh() end end
	local y = 0
	for _, c in ipairs(sec.controls) do
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", sec.body, "TOPLEFT", 0, -y)
		c:SetPoint("RIGHT", sec.body, "RIGHT", -10, 0)
		y = y + c:GetHeight() + 4
	end
	sec.body:SetHeight(y + 10)
end

local function paintNav(b, state)
	local accent, highlight, textc = NG:Color("accent"), NG:Color("highlight"), NG:Color("text")
	if state == "selected" then
		NG:Fill(b.bg, accent, 0.35)
		if b.bar then NG:Fill(b.bar, accent, 1); b.bar:Show() end
		b.label:SetTextColor(accent[1], accent[2], accent[3], 1)
	elseif state == "hover" then
		NG:Fill(b.bg, highlight)
		if b.bar then b.bar:Hide() end
		b.label:SetTextColor(textc[1], textc[2], textc[3], 1)
	else
		NG:Fill(b.bg, { 0, 0, 0, 0 })
		if b.bar then b.bar:Hide() end
		b.label:SetTextColor(textc[1], textc[2], textc[3], 1)
	end
end

local function showSection(i)
	current, currentIndex = sections[i], i
	for j, sec in ipairs(sections) do
		sec.scroll:SetShown(i == j)
		paintNav(navButtons[j], i == j and "selected" or "idle")
	end
	refreshSection(current)
end

local function build()
	panel = CreateFrame("Frame", "NolvusGuidesSettingsPanel")
	panel.name = "Nolvus Guides"
	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	title:SetPoint("TOPLEFT", 16, -14)
	title:SetText("Nolvus Guides")
	local ver = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	ver:SetPoint("LEFT", title, "RIGHT", 10, -2)
	ver:SetText("v" .. NG.version)

	local nav = CreateFrame("Frame", "NolvusGuidesSettingsNav", panel)
	nav:SetPoint("TOPLEFT", 12, -50)
	nav:SetPoint("BOTTOMLEFT", 12, 12)
	nav:SetWidth(168)
	nav.bg = NG:Solid(nav, "BACKGROUND", NG:Color("list"))
	nav.bg:SetAllPoints()
	NG:Fill(nav.bg, NG:Color("list"), 0.45)

	local ROW_H = 26
	for i, def in ipairs(layout) do
		local b = CreateFrame("Button", "NolvusGuidesSettingsNav" .. i, nav)
		b:SetHeight(ROW_H)
		b:SetPoint("TOPLEFT", 0, -(i - 1) * (ROW_H + 2))
		b:SetPoint("RIGHT", nav, "RIGHT", 0, 0)
		b:EnableMouse(true)
		b:RegisterForClicks("LeftButtonUp")
		b.bg = NG:Solid(b, "BACKGROUND", { 0, 0, 0, 0 })
		b.bg:SetAllPoints()
		b.bar = NG:Solid(b, "ARTWORK", NG:Color("accent"))
		b.bar:SetPoint("TOPLEFT")
		b.bar:SetPoint("BOTTOMLEFT")
		b.bar:SetWidth(3)
		b.bar:Hide()
		b.label = NG:CreateText(b, "OVERLAY", 12)
		b.label:SetPoint("LEFT", 12, 0)
		b.label:SetPoint("RIGHT", -8, 0)
		b.label:SetJustifyH("LEFT")
		b.label:SetWordWrap(false)
		NG:SetLabel(b.label, def.name, 12)
		b:SetScript("OnClick", function() showSection(i) end)
		b:SetScript("OnEnter", function(self)
			if currentIndex ~= i then paintNav(self, "hover") end
		end)
		b:SetScript("OnLeave", function(self)
			paintNav(self, currentIndex == i and "selected" or "idle")
		end)
		navButtons[i] = b

		local scroll = CreateFrame("ScrollFrame", "NolvusGuidesSettingsPage" .. i, panel, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
		scroll:SetPoint("BOTTOMRIGHT", -30, 12)
		local body = CreateFrame("Frame", nil, scroll)
		body:SetSize(420, 10)
		scroll:SetScrollChild(body)
		scroll:SetScript("OnSizeChanged", function(_, w) body:SetWidth(w) end)
		scroll:Hide()
		sections[i] = { scroll = scroll, body = body, name = def.name, controls = def.build(body) }
	end

	panel:SetScript("OnShow", function() showSection(currentIndex) end)
	NG:Watch(nil, function()
		if not panel:IsVisible() then return end
		refreshSection(current)
		for j, b in ipairs(navButtons) do
			paintNav(b, currentIndex == j and "selected" or "idle")
		end
		if nav.bg then NG:Fill(nav.bg, NG:Color("list"), 0.45) end
	end)

	reshow = function() if panel:IsVisible() then showSection(currentIndex) end end

	-- Our own main window, built from the game's basic frame art.
	main = CreateFrame("Frame", "NolvusGuidesMainWindow", UIParent, "BasicFrameTemplateWithInset")
	main:SetSize(780, 600)
	main:SetFrameStrata("HIGH")
	main:SetClampedToScreen(true)
	main:SetMovable(true)
	main:EnableMouse(true)
	main:RegisterForDrag("LeftButton")
	main:SetScript("OnDragStart", function(self) self:StartMoving() end)
	main:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("mainWindow", self)
	end)
	main.title = main:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	main.title:SetPoint("TOP", 0, -5)
	main.title:SetText("Nolvus Guides")
	NG:RestorePosition("mainWindow", main, "CENTER", 0, 0)
	NG:Watch({ "position:mainWindow" }, function() NG:RestorePosition("mainWindow", main, "CENTER", 0, 0) end)
	tinsert(UISpecialFrames, "NolvusGuidesMainWindow")
	panel:SetParent(main)
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", 6, -26)
	panel:SetPoint("BOTTOMRIGHT", -8, 6)
	panel:Show()
	main:Hide()

	-- Options > AddOns > Nolvus Guides keeps one button that opens our window.
	local stub = CreateFrame("Frame", "NolvusGuidesSettingsStub")
	stub.name = "Nolvus Guides"
	local st = stub:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
	st:SetPoint("TOPLEFT", 16, -14)
	st:SetText("Nolvus Guides")
	local open = CreateFrame("Button", nil, stub, "UIPanelButtonTemplate")
	open:SetSize(240, 26)
	open:SetPoint("TOPLEFT", st, "BOTTOMLEFT", 0, -16)
	open:SetText("Open the Nolvus Guides window")
	open:SetScript("OnClick", function()
		if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
		NG:OpenSettings(true)
	end)
	if Settings and Settings.RegisterCanvasLayoutCategory then
		local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, stub, "Nolvus Guides")
		if ok and cat then
			pcall(Settings.RegisterAddOnCategory, cat)
			category = cat
		end
	end
end

-- Opens (or closes) the Nolvus main window. show = true always opens it.
function NG:OpenSettings(show)
	if not main then return end
	if show or not main:IsShown() then
		main:Show()
		main:Raise()
	else
		main:Hide()
	end
end

function NG:OpenMainSection(name)
	if not main then return end
	for i, sec in ipairs(sections) do
		if sec.name == name then currentIndex = i end
	end
	NG:OpenSettings(true)
	showSection(currentIndex)
end

NG:AddModule("Settings", build)
