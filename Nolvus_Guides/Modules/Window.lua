-- Nolvus Guides: the guide window.
-- Layout (top to bottom): header (book icon + guide title), current step card,
-- scrollable step list, footer (settings cog, status text, resize grip).
-- When "current step anchor" is bottom, the card moves below the list.
-- Nothing here runs per frame; it only redraws when a setting or the steps change.
local _, NG = ...

local HEADER_H, FOOTER_H, PAD = 30, 18, 4
local MIN_W, MIN_H, MAX_W, MAX_H = 220, 90, 600, 900

local win, header, card, list, scroll, content, footer, grip
local rows, cardLines = {}, {}

local function solid(frame, layer, color)
	return NG:Solid(frame, layer, color or NG:Color("background"))
end

local function border(frame)
	-- 1px outline drawn with four colour fills (never stretched art).
	local edges = {}
	for i = 1, 4 do edges[i] = solid(frame, "BORDER", NG:Color("accent")) end
	edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(1)
	edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(1)
	edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(1)
	edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(1)
	return edges
end

-- Step data -----------------------------------------------------------------
-- A step is { text = "...", done = bool }. Content is supplied by plugins (Plugins\API.lua).
local function visibleSteps()
	local steps = NG.preview and NG.preview.steps or NG.guide and NG.guide.steps or {}
	local current = NG.preview and NG.preview.current or NG.guide and NG.guide.current or 1
	return steps, current
end

local function guideTitle()
	if NG:Get("preview") then return "Preview" end
	return NG.guide and NG.guide.title or "No guide loaded"
end

-- Rows ------------------------------------------------------------------------
local function acquireRow(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, content)
	r.bg = solid(r, "BACKGROUND", NG:Color("list"))
	r.bg:SetAllPoints()
	r.num = NG:CreateText(r, "OVERLAY", NG:Get("fontSize"))
	r.num:SetPoint("TOPLEFT", 4, -3)
	r.num:SetJustifyH("LEFT")
	r.text = NG:CreateText(r, "OVERLAY", NG:Get("fontSize"))
	r.text:SetPoint("TOPLEFT", 28, -3)
	r.text:SetPoint("RIGHT", -4, 0)
	r.text:SetJustifyH("LEFT")
	r.text:SetWordWrap(true)
	r:SetScript("OnClick", function(self)
		if NG:Get("preview") then
			NG.preview.current = self.index
		elseif NG.guide then
			NG.guide.current = self.index
			if NG.guide.onSelect then NG.guide.onSelect(self.index) end
		end
		NG:RefreshWindow()
	end)
	r:SetScript("OnEnter", function(self) NG:Fill(self.bg, NG:Color("highlight")) end)
	r:SetScript("OnLeave", function(self) NG:PaintRow(self) end)
	rows[i] = r
	return r
end

function NG:PaintRow(r)
	local c = r.isCurrent and self:Color("highlight") or self:Color("list")
	self:Fill(r.bg, c, self:Get("hideBackground") and 0 or nil)
end

local function layoutList(steps, current)
	local size = NG:Get("fontSize")
	local width = scroll:GetWidth()
	content:SetWidth(width)
	local tc = NG:Color("text")
	local y, shown = 0, 0
	for i, step in ipairs(steps) do
		local hide = NG:Get("hideCompleted") and step.done and i ~= current
		local r = acquireRow(i)
		if hide then
			r:Hide()
		else
			shown = shown + 1
			r.index, r.isCurrent = i, (i == current)
			NG:StyleText(r.num, size)
			NG:StyleText(r.text, size)
			NG:SetLabel(r.num, i, size)
			NG:SetLabel(r.text, step.text or "", size)
			local a = step.done and 0.5 or 1
			r.num:SetTextColor(tc[1], tc[2], tc[3], a)
			r.text:SetTextColor(tc[1], tc[2], tc[3], a)
			r:SetWidth(width)
			r.text:SetWidth(math.max(80, width - 32))
			local h = math.max(size + 8, r.text:GetStringHeight() + 7)
			r:SetHeight(h)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
			NG:PaintRow(r)
			r:Show()
			y = y + h + 2
		end
	end
	for i = #steps + 1, #rows do rows[i]:Hide() end
	content:SetHeight(math.max(1, y))
	list.empty:SetShown(shown == 0)
	NG:StyleText(list.empty, size)
	list.empty:SetTextColor(tc[1], tc[2], tc[3], 0.6)
end

local function layoutCard(steps, current)
	local size = NG:Get("fontSize")
	local tc = NG:Color("text")
	local step = steps[current]
	NG:StyleText(card.text, size + 1)
	card.text:SetTextColor(tc[1], tc[2], tc[3], tc[4])
	NG:StyleText(card.num, size + 1)
	local ac = NG:Color("accent")
	card.num:SetTextColor(ac[1], ac[2], ac[3], 1)
	if step then
		NG:SetLabel(card.num, current, size + 1)
		NG:SetLabel(card.text, step.text or "", size + 1)
		card.check:Show()
		card.check:SetChecked(step.done and true or false)
	else
		NG:SetLabel(card.num, "")
		NG:SetLabel(card.text, "Pick a guide to start. Steps will show here.")
		card.check:Hide()
	end
	card.text:SetWidth(math.max(120, card:GetWidth() - 44))
	card:SetHeight(math.max(size + 16, card.text:GetStringHeight() + 14))
end

-- Arrange header / card / list / footer for the current anchor and list setting.
local function arrange()
	local showList = NG:Get("showStepList")
	local top = NG:Get("stepAnchor") ~= "bottom"
	card:ClearAllPoints(); list:ClearAllPoints()
	if top then
		card:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -PAD)
		card:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -PAD)
		list:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -PAD)
		list:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, PAD)
	else
		card:SetPoint("BOTTOMLEFT", footer, "TOPLEFT", 0, PAD)
		card:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, PAD)
		list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -PAD)
		list:SetPoint("BOTTOMRIGHT", card, "TOPRIGHT", 0, PAD)
	end
	list:SetShown(showList)
	grip:SetShown(showList and not NG:Get("lockFrames"))
	-- Never change width/height here while the list is shown: SetHeight on a
	-- non-TOPLEFT anchor is what made the window jump. Only collapse height
	-- when the list is hidden, after pinning the top-left corner.
	if not showList then
		NG:PinFrame(win)
		win.sizing = true
		win:SetHeight(HEADER_H + card:GetHeight() + FOOTER_H + PAD * 4)
		win.sizing = nil
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -PAD)
		card:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -PAD)
	else
		local pos = NG.db.positions.window
		local want = pos and pos[6]
		if want and win:GetHeight() < want - 10 then
			NG:PinFrame(win)
			win.sizing = true
			win:SetHeight(want)
			win.sizing = nil
		end
	end
end

function NG:RefreshColors()
	if not win then return end
	local hb = self:Get("hideBackground")
	local bg, lc, ac = self:Color("background"), self:Color("list"), self:Color("accent")
	self:Fill(win.bg, bg, hb and 0 or nil)
	for _, e in ipairs(win.edges) do self:Fill(e, ac, hb and 0 or 0.5) end
	self:Fill(header.bg, lc, hb and 0 or nil)
	self:Fill(footer.bg, lc, hb and 0 or nil)
	self:Fill(card.bg, lc, hb and 0 or nil)
	local tc, ac = self:Color("text"), self:Color("accent")
	self:StyleText(header.title, self:Get("fontSize") + 2)
	header.title:SetTextColor(ac[1], ac[2], ac[3], 1)
	self:StyleText(footer.text, math.max(8, self:Get("fontSize") - 2))
	footer.text:SetTextColor(tc[1], tc[2], tc[3], 0.7)
end

function NG:RefreshWindow()
	if not win then return end
	local show = self:Get("showWindow") and not self:IsSuppressed()
	win:SetShown(show)
	if not show then return end
	win:SetScale(self:Get("windowScale"))
	self:RefreshColors()
	self:SetLabel(header.title, guideTitle())
	local steps, current = visibleSteps()
	layoutCard(steps, current)
	arrange()
	if self:Get("showStepList") then layoutList(steps, current) end
	local done = 0
	for _, s in ipairs(steps) do if s.done then done = done + 1 end end
	self:SetLabel(footer.text, #steps > 0 and string.format("%d / %d", done, #steps) or ("v" .. self.version))
	win:SetMovable(not self:Get("lockFrames"))
end

-- Preview: placeholder steps so every layout option can be seen without a guide.
local function setPreview(on)
	if on then
		NG.preview = { current = 2, steps = {
			{ text = "Sample step one. Finished steps fade out.", done = true },
			{ text = "Sample step two. This is the current step; it uses the highlight colour.", done = false },
			{ text = "Sample step three. Long lines wrap to the window width so you can check the font size.", done = false },
			{ text = "Sample step four.", done = false },
		} }
	else
		NG.preview = nil
	end
end

-- Build ---------------------------------------------------------------------
NG:AddModule("Window", function()
	win = CreateFrame("Frame", "NolvusGuidesWindow", UIParent)
	win:SetSize(260, 300)
	win:SetClampedToScreen(true)
	win:SetFrameStrata("MEDIUM")
	win:SetResizable(true)
	if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H) end
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", function(self) if not NG:Get("lockFrames") then self:StartMoving() end end)
	win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); NG:SavePosition("window", self) end)
	win.bg = solid(win); win.bg:SetAllPoints()
	win.edges = border(win)
	NG:RestorePosition("window", win, "LEFT", 20, 40, true)

	header = CreateFrame("Frame", nil, win)
	header:SetPoint("TOPLEFT", PAD, -PAD); header:SetPoint("TOPRIGHT", -PAD, -PAD)
	header:SetHeight(HEADER_H)
	header.bg = solid(header); header.bg:SetAllPoints()
	header.icon = header:CreateTexture(nil, "ARTWORK")
	header.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	header.icon:SetSize(HEADER_H - 6, HEADER_H - 6)
	header.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	header.icon:SetPoint("LEFT", 3, 0)
	header.title = NG:CreateText(header, "OVERLAY", NG:Get("fontSize") + 2)
	header.title:SetPoint("LEFT", header.icon, "RIGHT", 6, 0)
	header.title:SetPoint("RIGHT", -24, 0)
	header.title:SetJustifyH("LEFT")
	header.title:SetWordWrap(false)
	header.close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
	header.close:SetSize(22, 22)
	header.close:SetPoint("RIGHT", 1, 0)
	header.close:SetScript("OnClick", function() NG:Set("showWindow", false) end)
	-- Header also drags the window.
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() if not NG:Get("lockFrames") then win:StartMoving() end end)
	header:SetScript("OnDragStop", function() win:StopMovingOrSizing(); NG:SavePosition("window", win) end)

	footer = CreateFrame("Frame", nil, win)
	footer:SetPoint("BOTTOMLEFT", PAD, PAD); footer:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	footer:SetHeight(FOOTER_H)
	footer.bg = solid(footer); footer.bg:SetAllPoints()
	footer.cog = CreateFrame("Button", "NolvusGuidesSettingsButton", footer)
	footer.cog:SetSize(18, 18)
	footer.cog:SetPoint("LEFT", 1, 0)
	footer.cog:SetFrameLevel(footer:GetFrameLevel() + 5)
	footer.cog:EnableMouse(true)
	footer.cog:RegisterForClicks("LeftButtonUp")
	footer.cog:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
	footer.cog:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
	footer.cog:SetScript("OnClick", function() NG:OpenSettings() end)
	footer.cog:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Settings"); GameTooltip:Show()
	end)
	footer.cog:SetScript("OnLeave", GameTooltip_Hide)
	footer.text = NG:CreateText(footer, "OVERLAY", math.max(8, NG:Get("fontSize") - 2))
	footer.text:SetPoint("LEFT", footer.cog, "RIGHT", 6, 0)
	footer.text:SetPoint("RIGHT", -20, 0)
	footer.text:SetJustifyH("LEFT")

	grip = CreateFrame("Button", nil, win)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -2, 2)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function()
		if NG:Get("lockFrames") then return end
		win.sizing = true
		NG:PinFrame(win)
		win:StartSizing("BOTTOMRIGHT")
	end)
	grip:SetScript("OnMouseUp", function()
		win:StopMovingOrSizing()
		NG:PinFrame(win)
		NG:SavePosition("window", win)
		win.sizing = nil
		local steps, current = visibleSteps()
		layoutCard(steps, current)
		if NG:Get("showStepList") then layoutList(steps, current) end
	end)

	card = CreateFrame("Frame", nil, win)
	card:SetHeight(40)
	card.bg = solid(card); card.bg:SetAllPoints()
	card.check = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
	card.check:SetSize(20, 20)
	card.check:SetPoint("TOPLEFT", 2, -3)
	card.check:SetScript("OnClick", function(self)
		local steps, current = visibleSteps()
		local s = steps[current]
		if s then
			s.done = self:GetChecked() and true or false
			if NG.guide and not NG:Get("preview") and NG.guide.onCheck then NG.guide.onCheck(current, s.done) end
			NG:RefreshWindow()
		end
	end)
	card.num = NG:CreateText(card, "OVERLAY", NG:Get("fontSize") + 1)
	card.num:SetPoint("TOPRIGHT", -4, -6)
	card.text = NG:CreateText(card, "OVERLAY", NG:Get("fontSize") + 1)
	card.text:SetPoint("TOPLEFT", 26, -7)
	card.text:SetJustifyH("LEFT")
	card.text:SetWordWrap(true)

	list = CreateFrame("Frame", nil, win)
	scroll = CreateFrame("ScrollFrame", "NolvusGuidesStepScroll", list, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", -22, 0)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(1, 1)
	scroll:SetScrollChild(content)
	list.empty = NG:CreateText(list, "OVERLAY", NG:Get("fontSize"))
	list.empty:SetPoint("CENTER")
	NG:SetLabel(list.empty, "No steps")

	-- Re-wrap text when the window is resized. Do not change the frame size
	-- or its anchor here, or the window will jump.
	local pending
	win:SetScript("OnSizeChanged", function()
		if win.sizing or pending then return end
		pending = true
		C_Timer.After(0.05, function()
			pending = nil
			if not win:IsShown() then return end
			local steps, current = visibleSteps()
			layoutCard(steps, current)
			if NG:Get("showStepList") then layoutList(steps, current) end
		end)
	end)

	setPreview(NG:Get("preview"))
	NG:Watch({ "preview" }, function(_, v) setPreview(v); NG:RefreshWindow() end)
	NG:Watch({ "showWindow", "windowScale", "fontSize", "stepAnchor", "showStepList", "hideCompleted",
		"hideBackground", "theme", "font", "customColors", "colorBackground", "colorList", "colorHighlight",
		"colorText", "lockFrames", "suppressed" }, function() NG:RefreshWindow() end)
	NG:Watch({ "position:window" }, function()
		win:SetSize(260, 300)
		NG:RestorePosition("window", win, "LEFT", 20, 40, true)
		NG:PinFrame(win)
		NG:RefreshWindow()
	end)
	NG:On("PLAYER_ENTERING_WORLD", function() NG:RefreshWindow() end)
	NG.window = win
	NG:RefreshWindow()
end)
