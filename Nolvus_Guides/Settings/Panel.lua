-- Nolvus Guides: settings panel, shown under Options > AddOns > Nolvus Guides.
-- Left: section list. Right: that section's controls. Every control writes one
-- saved key; the module that owns the key reacts through NG:Watch.
local _, NG = ...
local W = NG.Widgets

local panel, category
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

local layout = {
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

	if Settings and Settings.RegisterCanvasLayoutCategory then
		local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, "Nolvus Guides")
		if ok and cat then
			pcall(Settings.RegisterAddOnCategory, cat)
			category = cat
		end
	end
end

function NG:OpenSettings()
	if not panel then return end
	local id = category and category.GetID and category:GetID()
	-- Prefer the panel's own Lua API. Settings.OpenToCategory goes through
	-- C_SettingsUtil.OpenSettingsPanel, which Forever marks as restricted.
	if id and SettingsPanel and SettingsPanel.OpenToCategory then
		SettingsPanel:OpenToCategory(id)
		return
	end
	if id and Settings and Settings.OpenToCategory then
		Settings.OpenToCategory(id)
		return
	end
	panel:SetParent(UIParent)
	panel:SetFrameStrata("DIALOG")
	panel:SetSize(640, 520)
	panel:ClearAllPoints()
	panel:SetPoint("CENTER")
	panel:SetShown(not panel:IsShown())
end

NG:AddModule("Settings", build)
