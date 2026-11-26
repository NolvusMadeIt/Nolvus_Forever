-- Nolvus Guides: minimap button. Left-click shows/hides the main window (the 2.1.2 guide picker),
-- right-click opens settings, drag moves it around the minimap edge.
local _, NG = ...

local btn

local function place()
	local angle = math.rad(NG.db.minimapAngle or 215)
	local r = (Minimap:GetWidth() / 2) + 5
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function dragUpdate()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local s = Minimap:GetEffectiveScale()
	cx, cy = cx / s, cy / s
	NG.db.minimapAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
	place()
end

function NG:RefreshMinimapButton()
	if not btn then return end
	btn:SetShown(self:Get("minimapButton"))
end

NG:AddModule("MinimapButton", function()
	btn = CreateFrame("Button", "NolvusGuidesMinimapButton", Minimap)
	btn:SetSize(31, 31)
	btn:SetFrameStrata("MEDIUM")
	btn:SetFrameLevel(8)
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:RegisterForDrag("LeftButton")
	btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local disc = btn:CreateTexture(nil, "BACKGROUND")
	disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	disc:SetSize(20, 20)
	disc:SetPoint("TOPLEFT", 7, -5)
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	icon:SetSize(17, 17)
	icon:SetPoint("TOPLEFT", 7, -6)
	icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	btn.icon = icon
	local ring = btn:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT")

	btn:SetScript("OnClick", function(_, button)
		if button == "RightButton" then NG:OpenSettings()
		else
			if NG:Get("standby") then NG:Set("standby", false) end
			if NG.OpenMainWindow then NG:OpenMainWindow() end
		end
	end)
	btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", dragUpdate) end)
	btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	btn:SetScript("OnMouseDown", function() icon:SetPoint("TOPLEFT", 8, -7) end)
	btn:SetScript("OnMouseUp", function() icon:SetPoint("TOPLEFT", 7, -6) end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Nolvus Guides")
		GameTooltip:AddLine("Left-click: show or hide the main window", 1, 1, 1)
		GameTooltip:AddLine("Right-click: settings", 1, 1, 1)
		GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)

	place()
	NG:RefreshMinimapButton()
	NG:Watch({ "minimapButton" }, function() NG:RefreshMinimapButton() end)
end)
