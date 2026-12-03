






















local ADDON, ns = (...), NolvusQuests
local UI = ns.UI
local L = ns.L

local floor = math.floor

ns.RegisterDefaults("ui", {
	launcher = false,

	launcherSize = 32,
	launcherAlpha = 1,
	launcherIcon = "logo",
	launcherBack = true,
})

local Launcher = {}
UI.Launcher = Launcher



local DEFAULT_X, DEFAULT_Y = -440, -256

local button



function Launcher.PaintIcon(tex, mode)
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



function Launcher.Face(b)
	local W = ns.Widgets
	local back = W.Tex(b, "BACKGROUND", "circle", "panel")
	back:SetAllPoints(b)
	b.Back = back
	local logo = b:CreateTexture(nil, "ARTWORK")
	logo:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = logo


	local hover = W.HoldColorAlpha(W.Color(W.Tex(b, "HIGHLIGHT", "circle"), "accent", 0.25))
	hover:SetAllPoints(b)
	b.Hover = hover
	Launcher.Paint(b)
	return b
end




function Launcher.Paint(b)
	local size = tonumber(ns.Get("ui.launcherSize")) or 32
	size = math.max(16, math.min(96, size))
	b:SetSize(size, size)
	local mark = floor(size * 22 / 32 + 0.5)
	b.Icon:SetSize(mark, mark)
	Launcher.PaintIcon(b.Icon, ns.Get("ui.launcherIcon"))
	b:SetAlpha(math.max(0.1, math.min(1, tonumber(ns.Get("ui.launcherAlpha")) or 1)))
	b.Back:SetShown(ns.Get("ui.launcherBack") and true or false)
	local T = ns.Theme
	if T and T.SkinHooks and T.SkinHooks("actionButton") then
		local p = b.psSkinParts
		if not p then
			p = { ground = b.Back, icon = b.Icon, highlight = b.Hover }
			b.psSkinParts = p
		end
		T.SkinHook("actionButton", b, "launcher", p, false)
	end
end

local function place()
	button:ClearAllPoints()
	local pos = ns.Get("ui.launcherPos")
	if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then
		button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	else
		button:SetPoint("CENTER", UIParent, "TOPRIGHT", DEFAULT_X, DEFAULT_Y)
	end
end


local function showTip(self)
	local M = ns.Maps
	if M and M.ButtonTip then M.ButtonTip(self, ns.Get("ui.lockHud") and L["Shift-drag: move it"] or L["Drag: move it"]) end
end

local function paintHidden()
	local M = ns.Maps
	if button and M and M.PaintHidden then M.PaintHidden(button) end
end

local function build()
	if button then return button end
	local W = ns.Widgets
	if not (W and W.Tex and UIParent) then return nil end
	button = CreateFrame("Button", "NolvusQuestsLauncher", UIParent)
	button:SetFrameStrata("MEDIUM")
	button:SetMovable(true)
	button:SetClampedToScreen(true)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	Launcher.Face(button)
	button:SetScript("OnClick", function(self, which)
		if which == "RightButton" then
			W.HideTooltip(self)
			ns.Maps.ShowMenu(self)
		elseif not ns.DragMoved(self) then
			ns.ToggleHidden()
			if GameTooltip and GameTooltip:GetOwner() == self then showTip(self) end
		end
	end)
	button:SetScript("OnEnter", showTip)
	button:SetScript("OnLeave", function(self) W.HideTooltip(self) end)

	ns.DragWindow(button, button, {
		locked = function() return ns.DragLocked() end,
		onStart = function(self) W.HideTooltip(self) end,
		onStop = function(self)
			local x, y = self:GetCenter()
			if x and y then ns.Set("ui.launcherPos", { floor(x + 0.5), floor(y + 0.5) }) end
		end,
	})

	button:SetScript("OnDragStart", function(self) self.psDragMoved = true end)
	button:Hide()
	return button
end


function Launcher.Wanted()
	if not ns.Get("ui.launcher") then return false end
	local GF = UI.GuideFrame
	return not (GF and GF.RulesHide and GF.RulesHide())
end

function Launcher.Refresh()
	if Launcher.Wanted() then
		if not build() then return end
		place()
		paintHidden()
		button:Show()
	elseif button then
		button:Hide()
	end
end

ns.On("GUIDE_VISIBILITY", function()
	if ns.IsLoggedIn() and (button or ns.Get("ui.launcher")) then Launcher.Refresh() end
end)

ns.On("NOLVUSQUESTS_HIDDEN", paintHidden)

ns.On("SETTING_CHANGED", function(path)
	if not ns.IsLoggedIn() then return end
	if path == "ui.launcher" or path == "ui.launcherPos" or path == "ui" or path == "" then Launcher.Refresh() end
	if button and (path == "ui.launcherSize" or path == "ui.launcherAlpha" or path == "ui.launcherIcon" or path == "ui.launcherBack" or path == "ui" or path == "") then
		Launcher.Paint(button)
	end
end)

ns.OnLogin(Launcher.Refresh)


if ns.Theme and ns.Theme.OnChanged then
	ns.Theme.OnChanged(function() if button then Launcher.Paint(button) end end)
end
