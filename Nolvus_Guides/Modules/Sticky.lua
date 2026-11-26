-- Nolvus Guides: sticky step frame. Shift-click a step in the window or the
-- Guides tracker block to pin it here until you right-click to remove it.
local _, NG = ...

local frame, rows = nil, {}

local function list()
	NG.db.sticky = NG.db.sticky or {}
	return NG.db.sticky
end

function NG:AddStickyStep(index)
	local g = NG.guide
	if not (g and index and g.steps and g.steps[index]) then return end
	local title = g.steps[index].title or g.steps[index].text or ("Step " .. index)
	local items = list()
	for _, it in ipairs(items) do
		if it.index == index and it.title == title then
			if NG.RefreshSticky then NG:RefreshSticky() end
			return
		end
	end
	items[#items + 1] = { index = index, title = title }
	if NG.RefreshSticky then NG:RefreshSticky() end
end

function NG:RemoveStickyStep(index)
	local items = list()
	for i = #items, 1, -1 do
		if items[i].index == index then table.remove(items, i) end
	end
	if NG.RefreshSticky then NG:RefreshSticky() end
end

local function acquire(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, frame)
	r:SetHeight(18)
	r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	r.text:SetPoint("LEFT", 4, 0)
	r.text:SetPoint("RIGHT", -4, 0)
	r.text:SetJustifyH("LEFT")
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			NG:RemoveStickyStep(self.index)
			return
		end
		if NG.guide and self.index then
			NG.guide.current = self.index
			if NG.guide.onSelect then NG.guide.onSelect(self.index) end
			NG:Refresh()
		end
	end)
	r:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.tip or "Sticky step")
		GameTooltip:AddLine("Left-click to jump to this step. Right-click to remove it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	rows[i] = r
	return r
end

function NG:RefreshSticky()
	if not frame then return end
	if not NG:Get("stickyFrame") or NG:IsSuppressed() then
		frame:Hide()
		return
	end
	local items = list()
	if #items == 0 then
		frame:Hide()
		return
	end
	local y, width = 22, 220
	for i, it in ipairs(items) do
		local r = acquire(i)
		r.index = it.index
		r.tip = it.title
		r.text:SetText(it.title)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 6, -y)
		r:SetPoint("RIGHT", -6, 0)
		r:Show()
		y = y + 18
	end
	for i = #items + 1, #rows do rows[i]:Hide() end
	frame:SetHeight(y + 8)
	frame:SetWidth(width)
	frame:Show()
end

NG:AddModule("Sticky", function()
	frame = CreateFrame("Frame", "NolvusGuidesSticky", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") then self:StartMoving() end
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("sticky", self)
	end)
	if frame.SetBackdrop then
		frame:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 },
		})
	end
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 8, -6)
	title:SetText("Sticky")
	NG:RestorePosition("sticky", frame, "CENTER", 0, 120)
	NG:RefreshSticky()
	NG:Watch({ "stickyFrame", "lockFrames", "standby", "hideInRaid", "hideInCombat", "suppressed", "position:sticky" }, function(key)
		if key == "position:sticky" then NG:RestorePosition("sticky", frame, "CENTER", 0, 120) end
		NG:RefreshSticky()
	end)
end)
