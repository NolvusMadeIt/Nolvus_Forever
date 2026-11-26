-- Nolvus Guides: the guide window.
-- Layout (top to bottom): header (book icon + guide title), current step card,
-- scrollable step list, footer (settings cog, status text, resize grip).
-- When "current step anchor" is bottom, the card moves below the list.
-- Nothing here runs per frame; it only redraws when a setting or the steps change.
local _, NG = ...

local HEADER_H, FOOTER_H, PAD = 30, 18, 4
local MIN_W, MIN_H, MAX_W, MAX_H = 220, 90, 600, 900

local win, header, card, list, scroll, content, footer, grip
local rows = {}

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

local BAR_W = 6

local function scrollBar()
	if not scroll then return end
	return scroll.ScrollBar or (scroll.GetName and _G[scroll:GetName() .. "ScrollBar"])
end

local function styleScrollBar()
	local sb = scrollBar()
	if not sb then return end
	-- Hide the default grey up/down buttons; we draw a thin themed track instead.
	local up = sb.ScrollUpButton or (sb.GetName and _G[sb:GetName() .. "ScrollUpButton"])
	local down = sb.ScrollDownButton or (sb.GetName and _G[sb:GetName() .. "ScrollDownButton"])
	if up then up:Hide(); up:SetAlpha(0) end
	if down then down:Hide(); down:SetAlpha(0) end
	if sb.SetWidth then sb:SetWidth(BAR_W) end
	if not sb.track then
		sb.track = NG:Solid(sb, "BACKGROUND", NG:Color("list"))
		sb.track:SetAllPoints()
	end
	local thumb = sb.GetThumbTexture and sb:GetThumbTexture()
	if thumb then
		NG:Fill(thumb, NG:Color("accent"))
		if thumb.SetWidth then thumb:SetWidth(BAR_W) end
	end
end

local function updateScrollBar()
	local sb = scrollBar()
	if not sb or not list:IsShown() then
		if sb then sb:Hide() end
		scroll:SetPoint("BOTTOMRIGHT", 0, 0)
		return
	end
	local view = scroll:GetHeight() or 0
	local need = (content:GetHeight() or 0) > view + 1
	if need then
		styleScrollBar()
		sb:Show()
		scroll:SetPoint("BOTTOMRIGHT", -(BAR_W + 2), 0)
	else
		sb:Hide()
		scroll:SetPoint("BOTTOMRIGHT", 0, 0)
	end
end

-- Step blocks -------------------------------------------------------------------
-- A step may carry lines = { { icon = "accept", text = "...", done = bool, dim = bool,
-- header = bool } }. Each line gets a small Blizzard icon; finished lines get a tick
-- and turn grey. Steps without lines show their text only.
-- Every path below is used by the Forever client's own UI files.
local ICONS = {
	accept   = "Interface\\GossipFrame\\AvailableQuestIcon",
	turnin   = "Interface\\GossipFrame\\ActiveQuestIcon",
	complete = "Interface\\ContainerFrame\\UI-Icon-QuestBang",
	kill     = "Interface\\Cursor\\Attack",
	collect  = "Interface\\Cursor\\Pickup",
	interact = "Interface\\Cursor\\Interact",
	use      = "Interface\\Cursor\\Cast",
	talk     = "Interface\\Cursor\\Speak",
	train    = "Interface\\Cursor\\Trainer",
	buy      = "Interface\\Cursor\\Buy",
	fly      = "Interface\\Cursor\\Taxi",
	getfp    = "Interface\\Cursor\\Taxi",
	sethome  = "Interface\\Cursor\\Innkeeper",
	["goto"] = "Interface\\Icons\\Ability_Hunter_Pet_Goto",
	level    = "Interface\\Icons\\spell_holy_surgeoflight",
	die      = "Interface\\Icons\\ability_rogue_feigndeath",
	note     = "Interface\\Icons\\INV_Misc_Note_02",
	done     = "Interface\\Buttons\\UI-CheckBox-Check",
}
local CROP = { ["goto"] = true, level = true, die = true, note = true }
-- Shared with the arrow, which shows the next action's icon beside its chevron.
function NG.StepIconPath(key)
	return ICONS[key], CROP[key]
end

local function setIcon(tex, key)
	local path = key and ICONS[key]
	if not path then tex:Hide(); return end
	if tex._path ~= path then
		tex:SetTexture(path)
		tex._path = path
		if CROP[key] then tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) else tex:SetTexCoord(0, 1, 0, 1) end
	end
	tex:Show()
end

local function newBlock(parent, kind)
	local b = CreateFrame(kind or "Frame", nil, parent)
	b.bg = solid(b, "BACKGROUND", NG:Color("list"))
	b.bg:SetAllPoints()
	b.bar = solid(b, "BORDER", NG:Color("accent"))
	b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("BOTTOMLEFT"); b.bar:SetWidth(3)
	b.title = NG:CreateText(b, "OVERLAY", NG:Get("fontSize"))
	b.title:SetJustifyH("LEFT"); b.title:SetJustifyV("TOP")
	b.title:SetWordWrap(true)
	if b.title.SetNonSpaceWrap then b.title:SetNonSpaceWrap(true) end
	b.lines = {}
	return b
end

local function blockLine(b, i)
	local l = b.lines[i]
	if l then return l end
	l = { icon = b:CreateTexture(nil, "ARTWORK"), text = NG:CreateText(b, "OVERLAY", NG:Get("fontSize")) }
	l.text:SetJustifyH("LEFT"); l.text:SetJustifyV("TOP")
	l.text:SetWordWrap(true)
	if l.text.SetNonSpaceWrap then l.text:SetNonSpaceWrap(true) end
	b.lines[i] = l
	return l
end

-- Lays a step out inside block b, width wide, text starting at x0.
-- full = show the action lines; alpha dims the whole block. Returns the height.
local function fillBlock(b, step, index, width, x0, full, alpha, titleSize)
	local size = NG:Get("fontSize")
	local tsize = titleSize or size
	local tc, ac = NG:Color("text"), NG:Color("accent")
	local w = math.max(60, width - x0 - 6)
	local y = 4
	NG:StyleText(b.title, tsize)
	b.title:ClearAllPoints()
	b.title:SetPoint("TOPLEFT", b, "TOPLEFT", x0, -y)
	b.title:SetWidth(w)
	local label = step and (step.title or step.text) or ""
	if index then label = index .. ". " .. label end
	NG:SetLabel(b.title, label, tsize)
	b.title:SetTextColor(ac[1], ac[2], ac[3], alpha)
	y = y + math.max(tsize, b.title:GetStringHeight() or tsize) + 3
	local n = 0
	local lines = full and step and step.lines
	if lines then
		local isz = size + 2
		for _, line in ipairs(lines) do
			n = n + 1
			local l = blockLine(b, n)
			local lsize = line.next and (size + 1) or size
			NG:StyleText(l.text, lsize)
			l.text:ClearAllPoints()
			local tx = x0
			if line.header then
				l.icon:Hide()
			else
				l.icon:ClearAllPoints()
				l.icon:SetSize(isz, isz)
				l.icon:SetPoint("TOPLEFT", b, "TOPLEFT", x0, -(y - 1))
				setIcon(l.icon, line.done and "done" or line.icon)
				if l.icon.SetDesaturated then l.icon:SetDesaturated(line.dim and true or false) end
				l.icon:SetAlpha((line.done or line.dim) and 0.6 * alpha or alpha)
				tx = x0 + isz + 4
			end
			l.text:SetPoint("TOPLEFT", b, "TOPLEFT", tx, -y)
			l.text:SetWidth(math.max(40, w - (tx - x0)))
			NG:SetLabel(l.text, line.text or "", lsize)
			if line.next then
				l.text:SetTextColor(1, 0.82, 0, alpha) -- gold, like the game's quest titles
			elseif line.header then
				l.text:SetTextColor(ac[1], ac[2], ac[3], alpha)
			elseif line.done then
				l.text:SetTextColor(0.55, 0.55, 0.55, alpha)
			elseif line.dim then
				l.text:SetTextColor(tc[1], tc[2], tc[3], 0.6 * alpha)
			else
				l.text:SetTextColor(tc[1], tc[2], tc[3], alpha)
			end
			l.text:Show()
			local h = l.text:GetStringHeight() or lsize
			y = y + math.max(line.header and size or isz, h) + (line.next and 5 or 2)
		end
	elseif full and step and step.detail then
		n = 1
		local l = blockLine(b, 1)
		NG:StyleText(l.text, size)
		l.icon:Hide()
		l.text:ClearAllPoints()
		l.text:SetPoint("TOPLEFT", b, "TOPLEFT", x0, -y)
		l.text:SetWidth(w)
		NG:SetLabel(l.text, step.detail, size)
		l.text:SetTextColor(tc[1], tc[2], tc[3], alpha)
		l.text:Show()
		y = y + (l.text:GetStringHeight() or size) + 2
	end
	for i = n + 1, #b.lines do
		b.lines[i].icon:Hide()
		b.lines[i].text:Hide()
	end
	return y + 3
end

local function acquireRow(i)
	local r = rows[i]
	if r then return r end
	r = newBlock(content, "Button")
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			-- authors: edit this step (or one of its quests) in the Studio Writer
			if self.index and NG.ShowStepMenu then NG:ShowStepMenu(self, self.index) end
			return
		end
		if button == "LeftButton" and IsShiftKeyDown and IsShiftKeyDown() then
			if NG.AddStickyStep and self.index then NG:AddStickyStep(self.index) end
			return
		end
		if NG:Get("preview") then
			NG.preview.current = self.index
		elseif NG.guide then
			NG.guide.current = self.index
			if NG.guide.onSelect then NG.guide.onSelect(self.index) end
		end
		NG:RefreshWindow()
	end)
	r:SetScript("OnEnter", function(self)
		NG:Fill(self.bg, NG:Color("highlight"))
		if not NG:Get("stepTooltips") then return end
		local step = NG.guide and NG.guide.steps and NG.guide.steps[self.index]
		if not step then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(step.title or step.text or "Step")
		for _, line in ipairs(step.lines or {}) do
			GameTooltip:AddLine(line.text or "", 1, 1, 1, true)
		end
		if step.detail and not step.lines then
			GameTooltip:AddLine(step.detail, 1, 1, 1, true)
		end
		GameTooltip:AddLine("Shift-click to pin this step.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function(self)
		NG:PaintRow(self)
		GameTooltip:Hide()
	end)
	rows[i] = r
	return r
end

function NG:PaintRow(r)
	local c = r.isCurrent and self:Color("highlight") or self:Color("list")
	self:Fill(r.bg, c, self:Get("hideBackground") and 0 or nil)
	self:Fill(r.bar, self:Color("accent"), r.isCurrent and 1 or 0)
end

-- Inner width of the window, from the window's own size (never from a child
-- that may not have been laid out yet, which is what cut text off before).
local function innerWidth()
	return math.max(MIN_W, win:GetWidth() or MIN_W) - PAD * 2
end

local FULL_AHEAD = 8 -- upcoming steps that show their action lines; the rest show titles
local lastScrolled

-- Step numbers count only the steps listed for you, so they match the footer.
local ordinal, listed = {}, 0
local function numberSteps(steps)
	listed = 0
	for i, step in ipairs(steps) do
		if step.hidden then
			ordinal[i] = nil
		else
			listed = listed + 1
			ordinal[i] = listed
		end
	end
	for i = #steps + 1, #ordinal do ordinal[i] = nil end
end

local function layoutList(steps, current, withBar)
	local width = innerWidth()
	local sb = scrollBar()
	if withBar == nil then withBar = sb and sb:IsShown() or false end
	-- Measure the visible area itself (after making room for the bar), and never lay text
	-- out wider than it, so nothing is clipped at the right edge.
	scroll:SetPoint("BOTTOMRIGHT", withBar and -(BAR_W + 2) or 0, 0)
	local rowW = width - (withBar and (BAR_W + 2) or 0)
	local seen = scroll:GetWidth()
	if seen and seen > 40 and seen < rowW then rowW = seen end
	rowW = rowW - 2
	content:SetWidth(rowW)
	local tc = NG:Color("text")
	local size = NG:Get("fontSize")
	local y, shown, ahead, curY = 0, 0, 0, nil
	for i, step in ipairs(steps) do
		local r = acquireRow(i)
		-- The current step is shown in full on the card above, so the list skips it.
		local hide = step.hidden or i == current or (NG:Get("hideCompleted") and step.done)
		if hide then
			r:Hide()
		else
			shown = shown + 1
			r.index, r.isCurrent = i, (i == current)
			local full = false
			if i > current and ahead < FULL_AHEAD then
				full = true
				ahead = ahead + 1
			end
			r:SetWidth(rowW)
			local h = fillBlock(r, step, ordinal[i] or i, rowW, 8, full, step.done and 0.5 or 1)
			r:SetHeight(h)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
			NG:PaintRow(r)
			r:Show()
			if not curY and i > current then curY = y end
			y = y + h + 2
		end
	end
	for i = #steps + 1, #rows do rows[i]:Hide() end
	content:SetHeight(math.max(1, y))
	-- If the scroll bar is about to appear or go away, lay out once more at the new width.
	local need = y > (scroll:GetHeight() or 0) + 1
	if sb and need ~= withBar then return layoutList(steps, current, need) end
	list.empty:SetShown(shown == 0 and #steps == 0)
	NG:StyleText(list.empty, size)
	list.empty:SetTextColor(tc[1], tc[2], tc[3], 0.6)
	-- Keep the current step in view when it changes (not on every redraw).
	if curY and lastScrolled ~= current and scroll.SetVerticalScroll then
		lastScrolled = current
		local max = math.max(0, y - (scroll:GetHeight() or 0))
		scroll:SetVerticalScroll(math.min(max, math.max(0, curY - 4)))
	end
end

local function layoutCard(steps, current)
	local size = NG:Get("fontSize")
	local tc = NG:Color("text")
	local step = steps[current]
	local width = innerWidth()
	if step and (step.lines or step.detail or step.text) then
		card.text:Hide()
		card:SetWidth(width)
		local h = fillBlock(card, step, ordinal[current] or current, width, 26, true, 1, size + 1)
		card.check:Show()
		card.check:SetChecked(step.done and true or false)
		card:SetHeight(math.max(size + 16, h))
		return
	end
	-- Empty state: one wrapped sentence.
	card:SetWidth(width)
	fillBlock(card, nil, nil, width, 26, false, 0)
	NG:SetLabel(card.title, "")
	card.check:Hide()
	NG:StyleText(card.text, size + 1)
	card.text:SetTextColor(tc[1], tc[2], tc[3], tc[4])
	NG:SetLabel(card.text, "Pick a guide to start. Steps will show here.", size + 1)
	card.text:Show()
	card.text:SetJustifyV("TOP")
	card.text:SetWordWrap(true)
	card:SetHeight(math.max(size + 16, (card.text:GetStringHeight() or size) + 14))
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
	-- Refresh never changes the window size while the list is shown. A
	-- SetHeight here is what made the grabber feel jumpy. Collapse only
	-- when the list is hidden, pinning the top-left corner before and after.
	if not showList then
		NG:PinFrame(win)
		win.sizing = true
		win:SetHeight(HEADER_H + card:GetHeight() + FOOTER_H + PAD * 4)
		win.sizing = nil
		NG:PinFrame(win)
		card:ClearAllPoints()
		card:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -PAD)
		card:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, -PAD)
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
	self:Fill(card.bar, ac, 1)
	local tc, ac = self:Color("text"), self:Color("accent")
	self:StyleText(header.title, self:Get("fontSize") + 2)
	header.title:SetTextColor(ac[1], ac[2], ac[3], 1)
	self:StyleText(footer.text, math.max(8, self:Get("fontSize") - 2))
	footer.text:SetTextColor(tc[1], tc[2], tc[3], 0.7)
	local sb = scrollBar()
	if sb then
		if sb.track then self:Fill(sb.track, lc, hb and 0 or nil) end
		local thumb = sb.GetThumbTexture and sb:GetThumbTexture()
		if thumb then self:Fill(thumb, ac, hb and 0 or 1) end
	end
end

local function clampWindow()
	if not win then return end
	local w, h = win:GetWidth() or MIN_W, win:GetHeight() or MIN_H
	local nw = math.min(MAX_W, math.max(MIN_W, w))
	local nh = math.min(MAX_H, math.max(MIN_H, h))
	if nw ~= w or nh ~= h then
		NG:PinFrame(win)
		win.sizing = true
		win:SetSize(nw, nh)
		win.sizing = nil
		NG:PinFrame(win)
	end
end

-- Scale change keeps the top-left corner on the same screen spot (offsets are in the frame's own
-- scale), and the saved spot follows, so /reload puts it back exactly there.
local function applyScale(s)
	local old = win:GetScale() or 1
	if math.abs(old - s) < 1e-4 then return end
	local left, top = win:GetLeft(), win:GetTop()
	win:SetScale(s)
	if left and top then
		win:ClearAllPoints()
		win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / s, top * old / s)
		if NG.db.positions.window then NG:SavePosition("window", win) end
	end
end

function NG:RefreshWindow()
	if not win then return end
	-- Never re-anchor or resize while the window is being dragged or sized: that is what threw it
	-- around the screen. The refresh runs once the drag ends.
	if win.moving or win.sizing then win.refreshLater = true; return end
	win.refreshLater = nil
	local show = self:Get("showWindow") and not self:IsSuppressed()
	win:SetShown(show)
	if not show then return end
	self:PinFrame(win)
	applyScale(self:Get("windowScale"))
	self:RefreshColors()
	self:SetLabel(header.title, guideTitle())
	local steps, current = visibleSteps()
	numberSteps(steps)
	-- Anchor the card before measuring text so LEFT+RIGHT wrap uses the real width.
	arrange()
	layoutCard(steps, current)
	if self:Get("showStepList") then layoutList(steps, current) end
	updateScrollBar()
	if not self:Get("showStepList") then
		-- Collapse height now that the card has its wrapped size.
		arrange()
	end
	clampWindow()
	self:PinFrame(win)
	-- Footer: which listed step you are on, out of how many.
	local at = ordinal[current]
	if listed > 0 and at then
		self:SetLabel(footer.text, string.format("Step %d of %d", at, listed))
	elseif listed > 0 then
		self:SetLabel(footer.text, string.format("%d steps", listed))
	else
		self:SetLabel(footer.text, "v" .. self.version)
	end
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

-- Move: the game drags the window; when you let go it is re-anchored at its top-left corner and
-- that spot is saved (offsets in the window's own scale).
local function startMove()
	if not win or NG:Get("lockFrames") or win.sizing then return end
	win.moving = true
	win:StartMoving()
end
local function stopMove()
	if not (win and win.moving) then return end
	win:StopMovingOrSizing()
	if win.SetUserPlaced then win:SetUserPlaced(false) end
	win.moving = nil
	NG:SavePosition("window", win)
	if win.refreshLater then NG:RefreshWindow() end
end

-- Build ---------------------------------------------------------------------
NG:AddModule("Window", function()
	win = CreateFrame("Frame", "NolvusGuidesWindow", UIParent)
	win:SetSize(260, 300)
	win:SetClampedToScreen(true)
	win:SetFrameStrata("MEDIUM")
	win:SetResizable(true)
	if win.SetResizeBounds then
		win:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
	else
		if win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) end
		if win.SetMaxResize then win:SetMaxResize(MAX_W, MAX_H) end
	end
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	-- Our own saved spot is the only one: the game's layout cache must not move it at login.
	if win.SetDontSavePosition then win:SetDontSavePosition(true) end
	win:SetScript("OnDragStart", startMove)
	win:SetScript("OnDragStop", stopMove)
	win:HookScript("OnHide", stopMove)
	win.bg = solid(win); win.bg:SetAllPoints()
	win.edges = border(win)
	-- the scale first: the saved offsets are in the window's own scale
	win:SetScale(NG:Get("windowScale") or 1)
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
	header:SetScript("OnDragStart", startMove)
	header:SetScript("OnDragStop", stopMove)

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
	grip:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or NG:Get("lockFrames") or win.sizing then return end
		NG:PinFrame(win) -- top-left fixed: only the bottom-right corner follows the mouse
		win.sizing = true
		win:StartSizing("BOTTOMRIGHT")
	end)
	local function stopSizing()
		if not win.sizing then return end
		win:StopMovingOrSizing()
		if win.SetUserPlaced then win:SetUserPlaced(false) end
		win.sizing = nil
		NG:PinFrame(win)
		clampWindow()
		NG:SavePosition("window", win)
		local steps, current = visibleSteps()
		layoutCard(steps, current)
		if NG:Get("showStepList") then layoutList(steps, current) end
		updateScrollBar()
		if win.refreshLater then NG:RefreshWindow() end
	end
	grip:SetScript("OnMouseUp", stopSizing)
	grip:SetScript("OnHide", stopSizing)

	card = newBlock(win)
	card:SetHeight(40)
	NG:Fill(card.bar, NG:Color("accent"), 1)
	card.check = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
	card.check:SetSize(20, 20)
	card.check:SetPoint("TOPLEFT", 4, -2)
	card.check:SetScript("OnClick", function(self)
		local steps, current = visibleSteps()
		local s = steps[current]
		if s then
			s.done = self:GetChecked() and true or false
			if NG.guide and not NG:Get("preview") and NG.guide.onCheck then NG.guide.onCheck(current, s.done) end
			NG:RefreshWindow()
		end
	end)
	card.text = NG:CreateText(card, "OVERLAY", NG:Get("fontSize") + 1)
	card.text:SetPoint("TOPLEFT", card, "TOPLEFT", 26, -7)
	card.text:SetPoint("RIGHT", card, "RIGHT", -8, 0)
	card.text:SetJustifyH("LEFT")
	card.text:SetJustifyV("TOP")
	card.text:SetWordWrap(true)

	list = CreateFrame("Frame", nil, win)
	scroll = CreateFrame("ScrollFrame", "NolvusGuidesStepScroll", list, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", 0, 0)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(1, 1)
	scroll:SetScrollChild(content)
	styleScrollBar()
	list.empty = NG:CreateText(list, "OVERLAY", NG:Get("fontSize"))
	list.empty:SetPoint("CENTER")
	NG:SetLabel(list.empty, "No steps")

	-- Re-wrap text as the window is resized, live while sizing, at most once per frame. Never change
	-- the frame size or its anchor here, or the window will jump.
	local pending
	win:SetScript("OnSizeChanged", function()
		if pending then return end
		pending = true
		C_Timer.After(0, function()
			pending = nil
			if not win:IsShown() then return end
			local steps, current = visibleSteps()
			layoutCard(steps, current)
			if NG:Get("showStepList") then layoutList(steps, current) end
			if win.sizing then updateScrollBar() end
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
