-- Nolvus Guides: the Recorder's own minimap button (same size and look as the Nolvus button).
-- Left-click: the Recorder panel. Right-click: the Recorder page in the main window.
-- Drag: move it around the minimap edge. Art: the game's own minimap ring and an item icon.
local _, NG = ...
local ns = NG.Recorder

NG.defaults.recorderButton = true

local btn

local function place()
	local angle = math.rad(NG.db.recorderAngle or 250)
	local r = (Minimap:GetWidth() / 2) + 5
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function dragUpdate()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local s = Minimap:GetEffectiveScale()
	cx, cy = cx / s, cy / s
	NG.db.recorderAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
	place()
end

local function paint()
	if not btn then return end
	local on = ns.IsEnabled and ns.IsEnabled()
	btn.icon:SetDesaturated(not on)
	btn.dot:SetShown(on and true or false)
end
ns.PaintButton = paint

function NG:RefreshRecorderButton()
	if not btn then return end
	btn:SetShown(self:Get("recorderButton"))
	paint()
end

NG:AddModule("RecorderButton", function()
	btn = CreateFrame("Button", "NolvusGuidesRecorderButton", Minimap)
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
	icon:SetTexture("Interface\\Icons\\INV_Misc_Note_02")
	icon:SetSize(17, 17)
	icon:SetPoint("TOPLEFT", 7, -6)
	icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	btn.icon = icon
	local ring = btn:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT")
	-- recording: the game's small green ready-check tick in the corner
	local dot = btn:CreateTexture(nil, "OVERLAY", nil, 2)
	dot:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
	dot:SetSize(11, 11)
	dot:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -4, 4)
	btn.dot = dot

	btn:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if NG.OpenMainSection then NG:OpenMainSection("Recorder") end
		elseif ns.TogglePanel then
			ns.TogglePanel()
		end
	end)
	btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", dragUpdate) end)
	btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	btn:SetScript("OnMouseDown", function() icon:SetPoint("TOPLEFT", 8, -7) end)
	btn:SetScript("OnMouseUp", function() icon:SetPoint("TOPLEFT", 7, -6) end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Nolvus Recorder")
		local on = ns.IsEnabled and ns.IsEnabled()
		GameTooltip:AddLine(on and "Recording" or "Recording is off", on and 0.31 or 0.7, on and 0.82 or 0.7, on and 0.56 or 0.7)
		GameTooltip:AddLine("Left-click: the Recorder panel", 1, 1, 1)
		GameTooltip:AddLine("Right-click: Recorder page and saved sessions", 1, 1, 1)
		GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)

	place()
	NG:RefreshRecorderButton()
	NG:Watch({ "recorderButton" }, function() NG:RefreshRecorderButton() end)
	-- every on/off goes through ns.Command (panel, page): repaint after it, no timer
	local run = ns.Command
	if run then ns.Command = function(...) run(...) paint() if NG.RefreshMain then NG:RefreshMain() end end end
end)
