-- Nolvus Guides: button on the world map that shows/hides the guide window.
local _, NG = ...

local btn

function NG:RefreshWorldMapButton()
	if btn then btn:SetShown(self:Get("worldMapButton")) end
end

local function build()
	if btn or not WorldMapFrame then return end
	btn = CreateFrame("Button", "NolvusGuidesWorldMapButton", WorldMapFrame)
	btn:SetSize(28, 28)
	btn:EnableMouse(true)
	btn:RegisterForClicks("LeftButtonUp")
	btn:SetFrameStrata("HIGH")
	local anchor = WorldMapFrame.ScrollContainer or WorldMapFrame
	btn:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -8, -8)
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	icon:SetAllPoints()
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	btn:SetScript("OnClick", function()
		if NG:Get("standby") then NG:Set("standby", false) end
		NG:Set("showWindow", not NG:Get("showWindow"))
	end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Nolvus Guides")
		GameTooltip:AddLine("Show or hide the guide window", 1, 1, 1)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)
	NG:RefreshWorldMapButton()
end

NG:AddModule("WorldMapButton", function()
	build()
	if not btn then
		NG:On("ADDON_LOADED", function(_, name) if name == "Blizzard_WorldMap" then build() end end)
	end
	NG:Watch({ "worldMapButton" }, function() NG:RefreshWorldMapButton() end)
end)
