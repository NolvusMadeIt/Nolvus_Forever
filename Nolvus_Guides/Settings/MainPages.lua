-- Nolvus Guides: puts every 3.0 setting into the Nolvus main window (the 2.x window, Shell\Options.lua).
-- Each section of the settings layout (Settings\Panel.lua) becomes a page; its headers become the
-- page's boxes. Toggles, sliders, dropdowns and buttons use the window's own rows; anything with its
-- own frame (guide list, NPC journal, notes, colours, inputs, status lines) is shown as it is.
local _, NG = ...
local ns = NG.Legacy

local ICON = {
	["Guides"] = "guides", ["NPC Journal"] = "icon-talk", ["General"] = "gear", ["Look and Feel"] = "palette",
	["Guide Window"] = "window", ["Waypoint Arrow"] = "icon-goto", ["Auto"] = "bolt", ["Extras"] = "layers",
	["Travel"] = "icon-fly", ["Gear Advisor"] = "qol-upgrade", ["Map Icons"] = "icon-explore", ["Advanced"] = "sliders", ["About"] = "info",
}
local GAME_ICON = {
	guides = "INV_Misc_Book_11", npcjournal = "INV_Misc_Book_09", general = "INV_Misc_Gear_01",
	lookandfeel = "INV_Misc_Gem_Variety_02", guidewindow = "Ability_Tracking", waypointarrow = "Ability_Hunter_Pathfinding",
	auto = "INV_Misc_PocketWatch_01", extras = "INV_Misc_Bag_08", travel = "Ability_Mount_Wyvern_01",
	gearadvisor = "INV_Helmet_03", mapicons = "INV_Misc_Map_01", advanced = "Trade_Engineering", about = "INV_Misc_QuestionMark",
	dungeons = "INV_Misc_Map_01", lookup = "INV_Misc_Spyglass_02", studiowriter = "INV_Misc_Book_07", recorder = "INV_Misc_Note_02",
	screenpetsmounts = "INV_Misc_Bag_08", screenarmoursets = "INV_Helmet_03",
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
function REC.Button(_, label, onClick, desc)
	return spec({ kind = "button", label = label, button = label, help = desc, onClick = onClick })
end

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
		local page, key = def.name, keyOf(def.name)
		local order = def.name == "About" and 200 or i * 5
		local section, controls = page, {}
		local function flush()
			if #controls > 0 then
				O.Add({ page = page, key = key, icon = ICON[page], order = order, tab = page, section = section, controls = controls })
			end
			controls = {}
		end
		for _, item in ipairs(record(def)) do
			if type(item) == "table" and item.psSpec then
				if item.header then
					flush()
					section = item.header
				elseif item.key and NG.defaults[item.key] == nil then
					-- no default to fall back on: keep the 3.0 control itself
					local w = NG.Widgets
					if item.kind == "toggle" then controls[#controls + 1] = widget(w.Check(holder, item.key, item.label, item.help))
					elseif item.kind == "slider" then controls[#controls + 1] = widget(w.Slider(holder, item.key, item.label, item.min, item.max, item.step, item.format, item.help))
					end
				else
					item.psSpec = nil
					controls[#controls + 1] = item
				end
			elseif type(item) == "table" and item.GetObjectType then
				controls[#controls + 1] = widget(item)
			end
		end
		flush()
	end
	-- the main window's own look (the 2.x window's Appearance settings)
	local Theme = ns.Theme
	local function pct(v) return math.floor(v * 100 + 0.5) .. "%" end
	O.Add({ page = "Look and Feel", key = "lookandfeel", tab = "Look and Feel", section = "Main window", controls = {
		{ kind = "color", key = "ui.accent", label = "Accent colour", linked = { "ui.classAccent" },
			help = "Click to pick your own, right-click to go back to the skin's.",
			shown = function() return Theme.Accent() end, source = function() return "Nolvus Guides gold" end },
		{ kind = "toggle", key = "ui.classAccent", label = "Class colour accent", help = "The accent follows your class colour." },
		{ kind = "dropdown", key = "ui.font", label = "Window font", help = "The font of this window.",
			choices = { { value = "skin", label = "The skin's font" }, { value = "game", label = "Game font" },
				{ value = "opensans", label = "Open Sans" }, { value = "inter", label = "Inter" }, { value = "fira", label = "Fira Sans" } } },
		{ kind = "slider", key = "ui.textSize", label = "Window text size", min = 0.8, max = 1.4, step = 0.05, format = pct },
		{ kind = "slider", key = "ui.menuScale", label = "Window scale", min = 0.7, max = 1.4, step = 0.05, format = pct, release = true,
			help = "Applies when you let go. Right-click to reset." },
		{ kind = "toggle", key = "ui.border", label = "Window border" },
		{ kind = "toggle", key = "ui.borderAccent", label = "Accent border", disabled = function() return not ns.Get("ui.border") end },
		{ kind = "toggle", key = "ui.reduceMotion", label = "Reduce motion", help = "No sliding or popping; fades stay short." },
	} })
end

NG:AddModule("MainPages", register)

-- Any setting change redraws the open page once, on the next frame.
local pending
function NG:RefreshMain()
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
