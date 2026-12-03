-- Nolvus Guides: the Nolvus main window (our own frame, not the game's settings panel).
-- It holds the guide picker, the NPC journal and every setting.
-- Left: section list. Right: that section's controls. Every control writes one
-- saved key; the module that owns the key reacts through NG:Watch.
local _, NG = ...
-- W is looked up on each call so another window can record the same layout (see Settings\Shell.lua).
local W = setmetatable({}, { __index = function(_, k) return (NG.WidgetsOverride or NG.Widgets)[k] end })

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

local reshow -- forward: redraw the visible section

-- Pawn import needs Pawn itself: nil while Pawn is loaded, else what the player has to do (C_AddOns
-- tells a missing Pawn from one that is installed but turned off)
local function pawnNeeded()
	local A = C_AddOns
	local loaded = (A and A.IsAddOnLoaded) or IsAddOnLoaded
	if loaded and loaded("Pawn") then return nil end
	local exists = false
	if A and A.DoesAddOnExist then
		local ok, yes = pcall(A.DoesAddOnExist, "Pawn")
		exists = ok and yes and true or false
	elseif A and A.GetAddOnInfo then
		local ok, name, _, _, _, reason = pcall(A.GetAddOnInfo, "Pawn")
		exists = ok and name ~= nil and reason ~= "MISSING"
	end
	if not exists then return "Pawn is not installed. Download Pawn and enable it to import a Pawn scale." end
	return "Pawn is installed but turned off. Enable Pawn in your AddOns list, then /reload."
end

-- A line of text that is worked out again each time the page refreshes.
local function Status(parent, fn)
	if NG.WidgetsOverride and NG.WidgetsOverride.Status then return NG.WidgetsOverride.Status(parent, fn) end
	local f = CreateFrame("Frame", nil, parent)
	local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	fs:SetPoint("TOPLEFT")
	fs:SetPoint("RIGHT")
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(true)
	f:SetHeight(18)
	function f:Refresh()
		fs:SetWidth(math.max(80, f:GetWidth() or 80))
		fs:SetText(fn() or "")
		f:SetHeight((fs:GetStringHeight() or 12) + 6)
	end
	return f
end

local function travelStatus()
	local r = NG.TravelRoute and NG:TravelRoute()
	local known = NG.KnownFlightCount and NG:KnownFlightCount() or 0
	local head = string.format("Flight paths learned on this character: %d (open a flight master's map to update).", known)
	if not r then return head .. "\nNo quicker route than walking to the current guide point." end
	local lines = { head, "Current route:" }
	for i, l in ipairs(r.legs) do lines[#lines + 1] = i .. ". " .. l.text end
	lines[#lines + 1] = string.format("About %s%s", NG.FormatDuration(r.total), r.direct and (" (walking: " .. NG.FormatDuration(r.direct) .. ")") or "")
	return table.concat(lines, "\n")
end

local function gearL() return NG.Legacy and NG.Legacy.Gear end

local function specOptions()
	local G = gearL()
	local _, class = UnitClass("player")
	local out = { { id = "auto", label = "Automatic (from your talents)" } }
	local c = G and G.CLASSES and G.CLASSES[class]
	for _, sp in ipairs(c and c.specs or {}) do out[#out + 1] = { id = sp.key, label = sp.label } end
	for _, sc in ipairs(G and G.Scales and G.Scales.List(class) or {}) do
		out[#out + 1] = { id = "custom:" .. sc.id, label = "Custom: " .. (sc.name or sc.id) }
	end
	return out
end

local gearMessage
local function gearStatus()
	local G = gearL()
	if not G then return "" end
	local _, label = G.GetSpec()
	local info = G.GetWeightsInfo and G.GetWeightsInfo()
	local lines = {}
	lines[#lines + 1] = G.GetWeights() and ("Scoring with: " .. tostring(label or "?") .. (info and info.label and (" (" .. info.label .. ")") or ""))
		or "No stat weights for this class yet: item tooltips fall back to the item-level check."
	if gearMessage then lines[#lines + 1] = gearMessage end
	return table.concat(lines, "\n")
end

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
	if r.copy then r.copy:Hide() end
	r.text:SetPoint("RIGHT", -6, 0)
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
				-- Built-in guides cannot be edited: Copy to Studio makes an editable copy (Studio Writer page).
				if NG.CopyGuideToStudio then
					if not r.copy then
						r.copy = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
						r.copy:SetSize(112, 18)
						r.copy:SetPoint("RIGHT", r, "RIGHT", -4, 0)
						r.copy:SetNormalFontObject("GameFontHighlightSmall")
						r.copy:SetHighlightFontObject("GameFontHighlightSmall")
					end
					local mine = g.category == "Studio"
					r.copy:SetText(mine and "Edit in Studio" or "Copy to Studio")
					r.copy:SetScript("OnClick", function()
						if mine then
							if NG.Legacy and NG.Legacy.UI.ShowOptions then NG.Legacy.UI.ShowOptions("studiowriter") end
						else
							NG:CopyGuideToStudio(g.id)
						end
					end)
					r.copy:Show()
					r.text:SetPoint("RIGHT", r.copy, "LEFT", -6, 0)
				end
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
	} end },
	{ name = "NPC Journal", build = function(p) return {
		W.Note(p, "Every NPC in the current guide, from the guide itself. Hover for its quests, click for a waypoint."),
		NpcJournal(p),
	} end },
	{ name = "General", build = function(p) return {
		W.Header(p, "Frames"),
		W.Check(p, "lockFrames", "Lock frames", "Stop the guide window and waypoint arrow from being moved or resized."),
		W.Check(p, "hideInCombat", "Hide in combat", "Hide Nolvus Guides frames while you are in combat. They come back when combat ends."),
		W.Check(p, "hideInRaid", "Hide in raids", "Hide the guide window and arrow while you are in a raid group."),
		W.Header(p, "Features"),
		W.Check(p, "minimapButton", "Minimap button", "Show the Nolvus Guides button on the minimap edge."),
		W.Check(p, "worldMapButton", "World map button", "Show a button on the world map that shows or hides the guide window."),
		W.Check(p, "showArrow", "Show waypoint arrow", "Show the arrow that points at the current waypoint or your map pin."),
	} end },
	{ name = "Look and Feel", build = function(p) return {
		W.Header(p, "Theme"),
		W.Dropdown(p, "theme", "Theme", themeOptions, "Colour set for the window, step list and arrow."),
		W.Dropdown(p, "font", "Font", fontOptions, "Font of every window: the guide window, the main window, the arrow text and the small windows (NPC & Tips, training list). Game default uses the skin's own font."),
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
	} end },
	{ name = "Guide Window", build = function(p) return {
		W.Header(p, "Size and text"),
		W.Slider(p, "windowScale", "Tracker Window Size", 0.5, 2.0, 0.05, "%.2f", "Size of the tracker only.", function(v)
			local GF = NG.Legacy and NG.Legacy.UI and NG.Legacy.UI.GuideFrame
			if GF and GF.PreviewScale then GF.PreviewScale(v) end
		end),
		W.Slider(p, "trackerFontSize", "Tracker Font Size", 8, 20, 1, "%d", "Text size of the tracker only.", function(v)
			local Th = NG.Legacy and NG.Legacy.Theme
			if Th and Th.PreviewGuideFont then Th.PreviewGuideFont(v) end
		end),
		W.Slider(p, "fontSize", "NPC & Tips Font Size", 8, 20, 1, "%d", "Text size of the NPC & Tips window only."),
		W.Header(p, "Layout"),
		W.Dropdown(p, "stepAnchor", "Current step position",
			{ { id = "top", label = "Top" }, { id = "bottom", label = "Bottom" } },
			"The current step box above the guide window or under it. It flips side when there is no room."),
		W.Dropdown(p, "tabPosition", "Tab position",
			{ { id = "top", label = "Top" },
			  { id = "side", label = "Left/Right side (auto inward flip)" },
			  { id = "bottom", label = "Bottom" } },
			"Where the guide tabs sit. Bottom is the default. Side flips to the inward edge so the tabs stay on screen."),
		W.Check(p, "showStepList", "Show step list", "Show the scrolling list of steps. Off leaves only the current step."),
		W.Check(p, "hideBackground", "Hide background", "See-through guide window. Same as Transparent in the window's menu."),
		W.Button(p, "Reset window position", function() NG:ResetPosition("window") end,
			"Move the guide window back to the left side of the screen at its default size."),
	} end },
	{ name = "Waypoint Arrow", build = function(p) return {
		W.Note(p, "The arrow points at your own waypoint first (a map pin placed with Ctrl + click on the world map, Ctrl or Shift + right-click, or /ng way X Y; /ng way+ X Y adds one behind), then at the current guide step."),
		W.Header(p, "Arrow"),
		W.Dropdown(p, "navDisplay", "Navigation display",
			{ { id = "arrow", label = "Arrow only" }, { id = "arrow_gps", label = "Arrow + GPS" },
			  { id = "gps", label = "GPS only" }, { id = "all", label = "All" } },
			"Arrow only (default) is the swinging waypoint arrow. Arrow + GPS also shows a compass strip at the top of the screen with nearby map icons and distances in yards. GPS only shows that compass and hides the arrows. All adds a small ground chevron around your character as well. The in-world waypoint label is unchanged."),
		W.Dropdown(p, "arrowStyle", "Arrow style",
			{ { id = "orbit", label = "Around your character" }, { id = "fixed", label = "Fixed in place" } },
			"Around your character: the arrow circles the middle of the screen on the side the target lies. Fixed in place: it stays where you drag it."),
		W.Dropdown(p, "arrowIcon", "Arrow icon",
			{ { id = "nav", label = "Nav chevron" }, { id = "super", label = "Super-tracker" }, { id = "quest", label = "Quest arrow" }, { id = "vignette", label = "Vignette arrow" }, { id = "solid", label = "3D arrow" } },
			"Look of the waypoint arrow. Each is a clean high-res copy of a Forever in-game arrow, so it stays sharp when you make it bigger."),
		W.Slider(p, "arrowOrbit", "Circle size", 2, 10, 1, "%d", "How far from the middle of the screen the arrow circles (Around your character style)."),
		W.Slider(p, "arrowScale", "Arrow size", 0.5, 2.0, 0.05, "%.2f", "Size of the arrow. 1.00 is the normal size; 0.50 to 2.00."),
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
		W.Check(p, "worldWaypointLabels", "In-world waypoint labels", "Show a floating label on the current waypoint in the world: the game's quest circle and icon, the objective text (for example Collect X or an NPC name), and the distance in yards. When the point is off the screen, a direction arrow points toward it. Uses the game's own navigation frame. On by default."),
		W.Check(p, "worldDroplet", "Droplet world marker", "Swaps the marker for a gold map-pin that bobs over the target's nameplate."),
		W.Slider(p, "dropletSize", "Droplet size", 0.5, 2.0, 0.05, "%.2f", "Size of the droplet. 1.00 is the normal size."),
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
		W.Check(p, "hideGameTracker", "Hide game tracker", "On by default. Makes the Blizzard objective tracker invisible and unclickable (alpha only). If you see interface errors, turn it off and hide the tracker in Edit Mode instead."),
		W.Check(p, "colorCodeQuest", "Colour-code quests by level", "Uses the game's own quest difficulty colours on tracker titles (the showQuestDifficultyColor setting)."),
		W.Check(p, "autoSuperTrack", "Super-track the current step's quest", "Tell the game to super-track the quest in the current guide step, when you have it."),
		W.Check(p, "syncWatchList", "Watch the current step's quests", "Automatically add the current step's quests to Blizzard's watch list when you have them."),
		W.Check(p, "autoTrackLocal", "Only auto-watch local quests", "When watch-sync is on, drop watched quests that are not in this zone and not in the current step."),
	} end },
	{ name = "Auto", build = function(p) return {
		W.Header(p, "Accept and turn-in"),
		W.Note(p, "Hold Shift to stop any of these for a moment."),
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
		W.Check(p, "itemButton", "Show step button", "A floating button for the current step: it uses the step's item (or the quest's usable item), or shows the NPC's portrait (click to target them) or the object to look for. Drag it when frames are unlocked."),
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
		W.Check(p, "autoSellJunk", "Auto sell greys", "Sell grey items at any merchant, one at a time. Stops if you close the merchant."),
		W.Check(p, "sellJunkConfirm", "Ask before selling", "Show how many greys and for how much, and sell only if you say yes."),
		W.Check(p, "autoRepair", "Auto repair", "Repair your gear at a merchant who can repair."),
		W.Check(p, "autoRepairGuild", "Use guild funds first", "Repair with guild funds when you can; your own gold pays what the guild can't."),
		W.Check(p, "autoBuyGuide", "Buy what the step needs", "At a merchant who sells it, buy what the current step needs."),
		W.Check(p, "autoBuyConfirm", "Ask before buying", "Show what it will buy and the cost first."),
		W.Check(p, "vendorChat", "Report in chat", "One chat line with what was sold, repaired or bought."),
		W.Header(p, "Travel and reminders"),
		W.Check(p, "flightTimer", "Flight timer", "While you are on a taxi, show how long you have been flying. This is elapsed time only; Forever has no flight-duration table."),
		W.Check(p, "autoMount", "Auto mount", "When you start moving outdoors and are not in combat, summon a favourite mount (or the first usable one). Off by default."),
		W.Check(p, "trainOnLogin", "Training list after login", "Also show the training list after you log in, not only on level-up."),
		W.Check(p, "trainReminder", "Training reminder", "After you level up (and when you log in with abilities still to learn), show a list of class abilities you can train: full names, ranks, gold/silver/copper costs, and spell tooltips. Dismiss hides one ability for this character; Snooze closes the list until you level up or log in again; Find Trainer sets the Nolvus arrow to the nearest class trainer in Nolvus data on this continent. The list hides itself when you learn the abilities. On by default."),
		W.Button(p, "Show dismissed abilities again", function()
			if NG.ResetTrainerDismissed then NG:ResetTrainerDismissed() end
		end, "Clears abilities you dismissed in the training reminder so they can appear again."),
		W.Check(p, "healthWarning", "Low health warning", "Show an on-screen warning when your health drops below the threshold. No chat messages."),
		W.Slider(p, "healthWarningPct", "Health warning percent", 5, 50, 1, "%d", "The health percent that trips the low-health warning."),
		W.Check(p, "levelTimer", "Session leveling timer", "Show this session's XP per hour and an estimate of time to the next level."),
		W.Check(p, "levelTimerAttach", "Attach leveling timer to guide window", "On (the default): a boxed strip just under the guide window, the same width, in the window's colours, border and font. The guide window itself is not resized or covered. Off: the floating box at its saved position, which you can drag when frames are unlocked."),
		W.Check(p, "npcTips", "NPC & Tips window", "A small window with the current step's NPC (its model), what to do there, where, and the step's tips. Drag to move, drag the corner to resize."),
		W.Dropdown(p, "npcTipsMode", "Show NPC & Tips as",
			{ { id = "window", label = "Separate window" }, { id = "tab", label = "Tab on the tracker" } },
			"Separate window (the default): its own window you can move and size. Tab on the tracker: a small tab on the tracker's side, under the Statistics tab, that slides NPC & Tips out at the tracker's width."),
		W.Header(p, "Reminders"),
		W.Dropdown(p, "remindOutput", "Show reminders as", { { id = "popup", label = "Popup" }, { id = "chat", label = "Chat" }, { id = "both", label = "Popup and chat" } }, "Popup, chat line or both. A reminder comes up when it starts, comes back only at a merchant, an inn or city, or login, and waits out combat."),
		W.Check(p, "remindSound", "Reminder sound", "Play a sound with each reminder."),
		W.Slider(p, "remindInterval", "Repeat after (minutes)", 1, 60, 1, "%d", "The same reminder never comes back sooner than this."),
		W.Slider(p, "remindDuration", "Popup time (seconds)", 3, 30, 1, "%d", "How long a reminder popup stays. Click it to close it sooner."),
		W.Check(p, "remindFood", "Food", "Remind when your food runs low."),
		W.Slider(p, "remindFoodMin", "Food: fewer than", 1, 40, 1, "%d", "Remind when you carry fewer food items than this."),
		W.Check(p, "remindWater", "Drink", "Remind when your drinks run low (only if you use mana)."),
		W.Slider(p, "remindWaterMin", "Drink: fewer than", 1, 40, 1, "%d", "Remind when you carry fewer drinks than this."),
		W.Check(p, "remindAmmo", "Ammo", "Hunters: remind when arrows or bullets run low."),
		W.Slider(p, "remindAmmoMin", "Ammo: fewer than", 50, 1000, 50, "%d", "Remind when you have less ammo than this."),
		W.Check(p, "remindReagents", "Reagents", "Remind when a class reagent you carry runs low (Ankh, candles, powders, runes and so on)."),
		W.Slider(p, "remindReagentsMin", "Reagents: fewer than", 1, 20, 1, "%d", "Remind when a reagent you carry drops under this."),
		W.Check(p, "remindBags", "Bag space", "Remind when your bags are nearly full."),
		W.Slider(p, "remindBagsMin", "Bags: free slots under", 1, 10, 1, "%d", "Remind when you have fewer free slots than this."),
		W.Check(p, "remindRepair", "Repairs", "Remind when your gear is badly damaged."),
		W.Slider(p, "remindRepairPct", "Repairs: durability under (%)", 5, 75, 5, "%d", "Remind when any item you wear drops under this durability."),
		W.Check(p, "remindRested", "Rested XP full", "Remind when your rested XP is full while you rest."),
		W.Check(p, "remindHearth", "Hearthstone", "When the step uses your Hearthstone: say if it is on cooldown, then when it is ready."),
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
		W.Header(p, "Quest log"),
		W.Button(p, "Drop quests not in this guide", function()
			local n = NG.OrphanQuestIDs and #NG:OrphanQuestIDs() or 0
			if n == 0 then return end
			confirm("Abandon " .. n .. " quest(s) that are not in the current guide? This cannot be undone.", function()
				NG:CleanupOrphanQuests()
			end)
		end, "Abandons quests in your log that do not appear in this guide, one at a time. You will be asked to confirm."),
	} end },
	{ name = "Travel", build = function(p) return {
		W.Note(p, "Works out the quickest way to the current guide point: walking, flight paths you have learned, boats, zeppelins, the tram, portals and your hearthstone. Flight times are the game's own. Walking is measured in straight lines."),
		W.Header(p, "Router"),
		W.Check(p, "travelRouter", "Travel router", "Find a quicker way than walking to the current guide point."),
		W.Check(p, "travelTracker", "Show the route in the quest tracker", "A Travel block in the Guides tracker lists each leg and the time."),
		W.Check(p, "travelArrow", "Point the arrow at the first stop", "When the route starts at a flight master, dock or portal, the arrow and pins go there first. Off keeps the arrow on the guide point."),
		W.Header(p, "Use"),
		W.Check(p, "travelFlights", "Flight paths", "Use flight paths this character has learned. Open a flight master's map once to record them."),
		W.Check(p, "travelShips", "Boats, zeppelins, tram and portals", "Use the boats, zeppelins, the Deeprun Tram and city portals of your faction."),
		W.Check(p, "travelHearth", "Hearthstone", "Use your hearthstone when it is ready and the inn it is set to is closer."),
		W.Check(p, "flightTimer", "Flight timer", "While you are on a taxi, show the time left (from the game's flight times), or the time flown when the flight is not known."),
		W.Header(p, "Now"),
		Status(p, travelStatus),
		W.Button(p, "Forget learned flight paths", function() NG:ForgetFlightPaths() end, "Clear this character's list of learned flight paths. It fills again the next time you open a flight master's map."),
	} end },
	{ name = "Gear Advisor", build = function(p) return {
		W.Note(p, "Scores items with stat weights for your class and spec (Nolvus Guides leveling weights, mixed with wowsims Classic and SoD sims at higher levels; wowsims is MIT licensed). Item stats come from the game and from our item database."),
		W.Header(p, "Advisor"),
		W.Check(p, "gear.enabled", "Gear advisor", "Score gear with stat weights."),
		W.Dropdown(p, "gear.spec." .. (select(2, UnitClass("player")) or "WARRIOR"), "Weights for", specOptions, "Automatic picks the spec you have the most talent points in. Custom scales come from a Pawn import below."),
		W.Check(p, "gear.tooltip", "Upgrade line on item tooltips", "Shows how much better or worse an item is than what you wear in that slot."),
		W.Check(p, "gear.pickTooltip", "Reward pick on item tooltips", "On a quest reward item, say if it is the best pick of that quest's rewards."),
		W.Check(p, "gear.rewards", "Use the advisor for auto reward picks", "When Auto-pick a reward is on (Auto section), take the advisor's pick instead of the highest item level."),
		W.Check(p, "gear.bagArrows", "Green arrow on bag upgrades", "Marks items in your bags that are upgrades, with the game's own green arrow."),
		W.Check(p, "gear.popup", "Gear upgrade popup", "When an upgrade lands in your bags, a small window offers to equip it, with Dismiss and a don't-remind-me box."),
		W.Check(p, "gear.hideForPawn", "Hide bag arrows when Pawn is installed", "Leave the bag arrows to Pawn if you use it."),
		W.Check(p, "gear.useBags", "Count items in your bags", "Compare against the best item you carry as well as what you wear (weapons and off-hands)."),
		W.Slider(p, "gear.minUpgrade", "Smallest upgrade to mark (%)", 0, 20, 1, "%d", "Upgrades smaller than this are not marked."),
		(function()
			-- the section is covered with what to do while Pawn is not loaded
			local h = W.Header(p, "Pawn import")
			h.overlay = pawnNeeded
			return h
		end)(),
		(function()
			local f = W.Input(p, "gearPawnText", "Pawn scale string", "Paste a Pawn scale string, starting with ( Pawn: v1: \"Name\": ... ), then click Import.")
			local box
			for _, c in ipairs({ f:GetChildren() }) do
				if c.GetObjectType and c:GetObjectType() == "EditBox" then box = c end
			end
			local refresh = f.Refresh
			function f:Refresh()
				if refresh then refresh(self) end
				if box and box.SetEnabled then
					local on = not pawnNeeded()
					if not on and box:HasFocus() then box:ClearFocus() end
					box:SetEnabled(on)
				end
			end
			return f
		end)(),
		(function() local b = W.Button(p, "Import Pawn scale", function()
			if pawnNeeded() then return end
			local G = gearL()
			if not (G and G.Scales) then return end
			local _, class = UnitClass("player")
			local ok, res = G.Scales.Import(NG:Get("gearPawnText") or "", class)
			gearMessage = ok and G.Scales.Summary(res) or G.Scales.ErrorText(res)
			if ok then
				NG:Set("gear.spec." .. res.class, "custom:" .. res.scale.id)
				NG:Set("gearPawnText", "")
			end
			if reshow then reshow() end
		end, "Adds the pasted scale as a custom scale for your class and uses it.")
		b.disabled = pawnNeeded
		return b end)(),
		(function() local b = W.Button(p, "Delete the chosen custom scale", function()
			if pawnNeeded() then return end
			local G = gearL()
			local _, class = UnitClass("player")
			local id = tostring(NG:Get("gear.spec." .. class) or ""):match("^custom:(.+)$")
			if not (G and id) then return end
			confirm("Delete this custom scale?", function()
				G.Scales.Delete(class, id)
				NG:Set("gear.spec." .. class, "auto")
				gearMessage = nil
			end)
		end, "Removes the custom scale picked in Weights for.")
		b.disabled = pawnNeeded
		return b end)(),
		W.Header(p, "Now"),
		Status(p, gearStatus),
	} end },
	{ name = "Map Icons", build = function(p) return {
		W.Note(p, "Icons from our own quest and world data on the world map and the minimap. Click any icon to set a waypoint there; the arrow points at it."),
		W.Header(p, "Where"),
		W.Check(p, "mapIconsWorld", "Show on the world map", "Nolvus icons on the world map."),
		W.Check(p, "mapIconsMinimap", "Show on the minimap", "The same icons on the minimap, for your current zone."),
		W.Slider(p, "iconSize", "Icon size", 0.6, 2.0, 0.05, "%.2f", "Size of the icons on both maps."),
		W.Header(p, "Icons"),
		W.Check(p, "iconFlight", "Flight masters", "Flight masters of your faction, grey when this character has not learned them. Right-click one, then hover another for the flight time."),
		W.Check(p, "iconQuestGivers", "Quest givers", "Yellow ! where a quest you can take now starts."),
		W.Check(p, "iconLowLevel", "Include low-level quests", "Also show quest givers for grey quests."),
		W.Check(p, "iconTurnIns", "Turn-ins", "Yellow ? where a finished quest is turned in."),
		W.Check(p, "iconQuestTargets", "Quest targets", "Mobs to kill, items to loot and objects to use for quests in your log, with your progress."),
		W.Check(p, "iconVendors", "Vendors", "Vendors from our world data."),
		W.Check(p, "iconTrainers", "Trainers", "Class and profession trainers."),
		W.Check(p, "iconInns", "Innkeepers", "Innkeepers."),
		W.Check(p, "iconRares", "Rare mobs", "Known rare mob spots."),
		W.Check(p, "iconDungeons", "Dungeon entrances", "Dungeon and raid entrances with their level range."),
		W.Check(p, "iconZoneLevels", "Zone level ranges", "Zone names with their level range on continent maps, and the level range in the map title (from the game's own map data)."),
	} end },
	{ name = "Advanced", build = function(p) return {
		W.Slider(p, "updateInterval", "Arrow update interval (ms)", 16, 250, 1, "%d",
			"How often the arrow redraws while it is on screen. Higher uses less CPU. It does nothing while the arrow is hidden."),
		W.Button(p, "Reset all settings", function()
			confirm("Reset every Nolvus Guides setting to its default?", function() NG:ResetAll() end)
		end, "Put every setting back to its default. Frame positions are kept."),
		W.Note(p, "Settings are saved for your whole account. Commands: /ng (show/hide window), /ng options, /ng lock, /ng arrow, /ng reset, /ng way X Y, /ng way+ X Y, /ng skip (skip the current step), /ng restart (start the guide again)."),
	} end },
	{ name = "About", build = function(p) return {
		W.Header(p, "Nolvus Guides"),
		W.Note(p, "Version " .. (NG.version or "?") .. "."),
		W.Note(p, "The four waypoint arrow icons are our own high-res drawings of Forever in-game arrows (nav, super-tracker, quest, vignette)."),
		W.Note(p, "Based on RestedXP Guides, CC BY-NC-SA 4.0"),
		W.Note(p, "Window and settings layout: FlareUI 7.0.11 (Malkkav), MIT licence."),
		W.Note(p, "Gear advisor weights: Nolvus Guides leveling weights mixed with wowsims (Classic and Season of Discovery sims), MIT licence."),
		W.Note(p, "Quest, NPC, item and world data: NGForeverDB (ForeverDB.net, Forever client tables and the credited open Forever data). Travel data: Nolvus 2.x, flight times from the game client."),
		W.Note(p, "Includes the Forever guide set: leveling (your race's starter, then the chain to 60), dungeons, professions, events, reputations, pets and mounts, gold and points of interest. Steps complete on their own as you accept, finish and turn in quests."),
	} end },
}

-- The layout above is shown in the Nolvus main window (the 2.x window, Shell\Options.lua), which
-- turns each section into a page (Settings\MainPages.lua). The 3.0.18 basic-frame window is retired.
NG.SettingsLayout = layout
reshow = function() if NG.RefreshMain then NG:RefreshMain() end end

local function U() return NG.Legacy and NG.Legacy.UI end

-- Opens (or closes) the Nolvus main window. show = true always opens it.
function NG:OpenSettings(show)
	local ui = U()
	if not (ui and ui.ShowOptions) then return end
	local win = ui.Options and ui.Options.frame
	if not show and win and win:IsShown() then
		win:Hide()
		return
	end
	ui.ShowOptions()
end

-- the 2.1.2 main window (guide picker); settings still open with OpenSettings
function NG:OpenMainWindow(show)
	local ui = U()
	if not (ui and ui.ShowPicker) then return end
	local win = ui.Picker and ui.Picker.frame
	if not show and win and win:IsShown() then
		win:Hide()
		return
	end
	ui.ShowPicker()
end

function NG:OpenMainSection(name)
	local ui = U()
	if not (ui and ui.ShowOptions) then return end
	ui.ShowOptions(NG.MainPageKey and NG.MainPageKey(name) or nil)
end
