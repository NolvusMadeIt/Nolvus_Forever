





























local ADDON, ns = (...), NolvusQuests
local Maps = ns.Maps
local L = ns.L

local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local cos, sin, atan2, rad, deg = math.cos, math.sin, math.atan2, math.rad, math.deg

local EDGE = 5


ns.RegisterDefaults("maps", {
	minimapButtonSize = 32,
	minimapButtonIcon = "logo",
})

local button

local placedX, placedY



local function ours()
	if button:GetParent() ~= Minimap then return false end
	if placedX == nil then return true end
	local point, rel, relPoint, x, y = button:GetPoint(1)
	if point == nil then return true end
	return point == "CENTER" and rel == Minimap and relPoint == "CENTER"
		and abs((x or 0) - placedX) < 0.5 and abs((y or 0) - placedY) < 0.5
end

local function angle()
	local a = tonumber(ns.Get("maps.minimapButtonAngle"))
	return a and a % 360 or 225
end

local function place(a)
	if not ours() then return end
	local x, y = cos(rad(a)), sin(rad(a))
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local m = max(abs(x), abs(y))
		x, y = x / m, y / m
	end
	placedX, placedY = x * (Minimap:GetWidth() / 2 + EDGE), y * (Minimap:GetHeight() / 2 + EDGE)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", placedX, placedY)
end


local function cursorAngle()
	local mx, my = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	return floor(deg(atan2(cy / scale - my, cx / scale - mx)) + 0.5) % 360
end



function Maps.ButtonTip(owner, drag)
	local T = ns.Theme
	local lines = { ns.Hidden() and { L["Nolvus is hidden: click to show"], T.Accent() } or L["Click: hide Nolvus"] }

	if ns.Paused() then lines[#lines + 1] = { L["Nolvus is paused: right-click to resume"], T.Accent() } end
	lines[#lines + 1] = L["Right-click: menu"]
	lines[#lines + 1] = drag
	ns.Widgets.Tooltip(owner, "ANCHOR_LEFT", "Nolvus", lines)
end

local function showTip(self)
	Maps.ButtonTip(self, self == button and L["Drag: move it around the minimap"] or nil)
end



function Maps.PaintHidden(b)
	local icon = b and b.Icon
	if not icon then return end
	local hidden = ns.Hidden()
	icon:SetDesaturated(hidden)
	icon:SetAlpha(hidden and 0.4 or 1)
end





function Maps.ShowMenu(anchor)
	local W = ns.Widgets
	if not (W and W.ShowMenu and anchor) then return end
	if W.MenuShown(anchor) then return W.HideMenu() end
	local function open(msg)
		return function()
			ns.SetHidden(false)
			ns.Fire(msg)
		end
	end
	local items = { { text = L["Guide window"], icon = "window", checked = ns.GuideShown(), onClick = function() ns.Fire("TOGGLE_FRAME") end } }
	local Nav = ns.Nav
	if Nav and Nav.ToggleArrow then
		items[#items + 1] = { text = ns.Get("nav.arrow") and L["Hide arrow"] or L["Show arrow"], icon = "dart", onClick = Nav.ToggleArrow }
	end
	items[#items + 1] = { text = ns.Hidden() and L["Show Nolvus"] or L["Hide Nolvus"], icon = "emblem", onClick = ns.ToggleHidden }
	items[#items + 1] = { text = L["Keep the arrow when hidden"], checked = ns.HideKeepsArrow(),
		onClick = function() ns.SetHideKeepsArrow(not ns.HideKeepsArrow()) end }

	items[#items + 1] = { text = L["Pause"], icon = "pause", checked = ns.Paused() ~= nil,
		onClick = function() ns.TogglePaused() end }
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = L["Guides"], icon = "guides", onClick = open("SHOW_PICKER") }
	items[#items + 1] = { text = L["Lookup"], icon = "search", onClick = open("SHOW_LOOKUP") }
	items[#items + 1] = { text = L["Settings"], icon = "sliders", onClick = open("SHOW_OPTIONS") }

	if ns.GamepadUI() then
		items[#items + 1] = { text = L["Run a command"], icon = "chevron-right", onClick = open("SHOW_COMMAND_BOX") }
	end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = L["Report a problem"], icon = "bug", onClick = open("SHOW_REPORT") }
	W.ShowMenu(anchor, items, { point = "TOPRIGHT", relPoint = "BOTTOMLEFT", x = 4, y = 4 })
end



function NolvusQuests_OnAddonCompartmentClick(_, which, row)
	if which == "RightButton" then
		Maps.ShowMenu(row or UIParent)
	else
		ns.ToggleHidden()
	end
end

function NolvusQuests_OnAddonCompartmentEnter(_, row)
	if row then showTip(row) end
end

function NolvusQuests_OnAddonCompartmentLeave(_, row)
	if ns.Widgets then ns.Widgets.HideTooltip(row) end
end




local function paintIcon(tex, mode)
	local W = ns.Widgets
	if mode == "accent" or mode == "white" then
		tex:SetTexture(ns.Theme.Media("emblem"))
		if mode == "accent" then
			W.Color(tex, "accent")
			return
		end
	else
		tex:SetTexture(ns.Theme.Media("logo"))
	end
	W.Uncolor(tex)
	tex:SetVertexColor(1, 1, 1, 1)
end




function Maps.PaintMinimapButton(b)
	local size = max(20, min(64, tonumber(ns.Get("maps.minimapButtonSize")) or 32))
	b:SetSize(size, size)
	local mark = floor(size * 22 / 32 + 0.5)
	b.Icon:SetSize(mark, mark)
	paintIcon(b.Icon, ns.Get("maps.minimapButtonIcon"))
end



function Maps.MinimapButtonFace(b, iconName)
	local W = ns.Widgets
	local back = W.Tex(b, "BACKGROUND", "circle", "panel")
	back:SetAllPoints(b)
	local logo = b:CreateTexture(iconName, "ARTWORK")
	logo:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = logo





	local hover = W.HoldColorAlpha(W.Color(W.Tex(b, "HIGHLIGHT", "circle"), "accent", 0.25))
	hover:SetAllPoints(b)
	b.Hover = hover
	Maps.PaintMinimapButton(b)
	return b
end

local function build()
	if button then return button end
	local W = ns.Widgets
	if not (W and W.Tex and Minimap) then return nil end
	button = ns.CreateFrameUnder("Button", "NolvusQuestsMinimapButton", Minimap)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")




	Maps.MinimapButtonFace(button, "NolvusQuestsMinimapButtonIcon")
	button:SetScript("OnClick", function(self, which)
		if which == "RightButton" then
			W.HideTooltip(self)
			Maps.ShowMenu(self)
		else
			ns.ToggleHidden()

			if GameTooltip and GameTooltip:GetOwner() == self then showTip(self) end
		end
	end)
	button:SetScript("OnEnter", showTip)
	button:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	button:SetScript("OnDragStart", function(self)
		W.HideTooltip(self)
		if not ours() then return end
		self:SetScript("OnUpdate", ns.Safe(function() place(cursorAngle()) end))
	end)
	button:SetScript("OnDragStop", function(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		ns.Set("maps.minimapButtonAngle", cursorAngle())
	end)

	Minimap:HookScript("OnSizeChanged", function()
		if button:IsShown() then place(angle()) end
	end)
	button:Hide()
	return button
end

function Maps.RefreshMinimapButton()
	if ns.Get("maps.minimapButton") then
		if not build() then return end
		place(angle())
		Maps.PaintHidden(button)
		button:Show()
	elseif button then
		button:Hide()
	end
end

ns.On("NOLVUSQUESTS_HIDDEN", function()
	if button then Maps.PaintHidden(button) end
end)

ns.On("SETTING_CHANGED", function(path)
	if not ns.IsLoggedIn() then return end
	if path == "maps.minimapButton" or path == "maps.minimapButtonAngle" or path == "maps" or path == "" then
		Maps.RefreshMinimapButton()
	end
	if button and (path == "maps.minimapButtonSize" or path == "maps.minimapButtonIcon" or path == "maps" or path == "") then
		Maps.PaintMinimapButton(button)
	end
end)

ns.OnLogin(Maps.RefreshMinimapButton)
