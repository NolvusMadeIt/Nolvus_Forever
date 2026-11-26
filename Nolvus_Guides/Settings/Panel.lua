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
		W.Note(p, "The arrow points at the current step's waypoint. With no guide loaded it points at the map pin you place on the world map, or one set with /ng way X Y."),
		W.Slider(p, "arrowScale", "Arrow scale", 0.5, 2.0, 0.05, "%.2f", "Size of the waypoint arrow."),
		W.Slider(p, "arrowTextSize", "Arrow text size", 8, 20, 1, "%d", "Size of the name and distance under the arrow."),
		W.Slider(p, "arrowClearDist", "Arrival distance (yards)", 0, 30, 1, "%d", "Clear a map pin when you get this close. 0 never clears it."),
		W.Button(p, "Reset arrow position", function() NG:ResetPosition("arrow") end, "Move the arrow back to the top of the screen."),
	} end },
	{ name = "Advanced", build = function(p) return {
		W.Slider(p, "updateInterval", "Arrow update interval (ms)", 16, 250, 1, "%d",
			"How often the arrow redraws while it is on screen. Higher uses less CPU. It does nothing while the arrow is hidden."),
		W.Button(p, "Reset all settings", function()
			confirm("Reset every Nolvus Guides setting to its default?", function() NG:ResetAll() end)
		end, "Put every setting back to its default. Frame positions are kept."),
		W.Note(p, "Settings are saved for your whole account. Commands: /ng (show/hide window), /ng options, /ng standby, /ng lock, /ng arrow, /ng reset, /ng way X Y."),
	} end },
	{ name = "About", build = function(p) return {
		W.Header(p, "Nolvus Guides"),
		W.Note(p, "Version " .. (NG.version or "?") .. "."),
		W.Note(p, "Based on RestedXP Guides, CC BY-NC-SA 4.0"),
		W.Note(p, "This addon ships with no guide content. A content plugin can load steps through the plugin interface."),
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

local function showSection(i)
	for j, sec in ipairs(sections) do
		sec.scroll:SetShown(i == j)
		if i == j then navButtons[j]:LockHighlight() else navButtons[j]:UnlockHighlight() end
	end
	current, currentIndex = sections[i], i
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

	local nav = CreateFrame("Frame", nil, panel)
	nav:SetPoint("TOPLEFT", 12, -50)
	nav:SetPoint("BOTTOMLEFT", 12, 12)
	nav:SetWidth(140)

	for i, def in ipairs(layout) do
		local b = CreateFrame("Button", nil, nav, "UIPanelButtonTemplate")
		b:SetSize(136, 24)
		b:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
		b:SetText(def.name)
		b:SetScript("OnClick", function() showSection(i) end)
		navButtons[i] = b

		local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
		scroll:SetPoint("BOTTOMRIGHT", -30, 12)
		local body = CreateFrame("Frame", nil, scroll)
		body:SetSize(420, 10)
		scroll:SetScrollChild(body)
		scroll:SetScript("OnSizeChanged", function(_, w) body:SetWidth(w) end)
		scroll:Hide()
		sections[i] = { scroll = scroll, body = body, controls = def.build(body) }
	end

	panel:SetScript("OnShow", function() showSection(currentIndex) end)
	NG:Watch(nil, function() if panel:IsVisible() then refreshSection(current) end end)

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
