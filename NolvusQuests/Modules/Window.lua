-- Nolvus Guides: the guide window.
-- Classic chrome is built from the pre-remake GuideFrame (Theme.Skin, W.IconButton,
-- tab row, person header, iconed goal rows, W.Scroll). Side tabs stay on the
-- inward vertical edge. The remake stacked list and hanging "Step N" card are not shown.
-- Nothing here runs per frame; it only redraws when a setting or the steps change.
local _, NG = ...

local HEADER_H, FOOTER_H, PAD, NAV_H = 24, 18, 4, 24
local MIN_W, MIN_H, MAX_W, MAX_H = 220, 90, 600, 900
local FOLD_H = HEADER_H + NAV_H + FOOTER_H + PAD * 3
local TAB_H, CARD_GAP = 18, 6 -- the card's "Step N" tab, and the gap between card and window
-- Title and chrome from the pre-remake guide window (Forever kit: gold 1, 0.82, 0;
-- leather fill and gold-brown edges from the hearth palette).
local TITLE_GOLD = { 1, 0.82, 0, 1 }
local LEATHER = { 30 / 255, 23 / 255, 13 / 255, 0.95 }
local EDGE_GOLD = { 0.541, 0.416, 0.165, 1 }
local BTN_TOP = { 0.227, 0.173, 0.078, 1 }
local BTN_BOT = { 0.102, 0.075, 0.035, 1 }

local win, header, card, list, scroll, content, footer, grip, side, menuBtn, nav
local rows = {}
local classic = { active = false }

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
	local live = NG.preview and NG.preview.current or NG.guide and NG.guide.current or 1
	local E = NG.Engine
	local current = (E and E.GetStepIndex and E.GetStepIndex()) or live
	return steps, current, live
end

local function guideTitle()
	if NG:Get("preview") then return "Preview" end
	return NG.guide and NG.guide.title or "No guide loaded"
end

local BAR_W = 16 -- the game's own bar width: round arrow buttons, round knob, own gutter
local GUTTER = BAR_W + 4 -- room the bar takes beside the text
-- The bar uses the scroll frame's own Blizzard art (arrow buttons and knob), greyed
-- so it never takes the accent colour. A touch lighter on hover.
local MUTE, MUTE_HOVER = 0.72, 0.95
local KNOB = "Interface\\Buttons\\UI-ScrollBar-Knob" -- the template's own thumb

local function paintThumb(thumb, hover)
	if not thumb then return end
	if thumb._path ~= KNOB then
		thumb:SetTexture(KNOB)
		thumb._path = KNOB
		thumb:SetTexCoord(0.20, 0.80, 0.125, 0.875)
		if thumb.SetDesaturated then thumb:SetDesaturated(true) end
	end
	if thumb.SetSize then thumb:SetSize(BAR_W, 24) end
	local v = hover and MUTE_HOVER or MUTE
	thumb:SetVertexColor(v, v, v)
	thumb:SetAlpha(NG:Get("hideBackground") and 0.5 or 1)
end

local function scrollBar(sf)
	sf = sf or scroll
	if not sf then return end
	return sf.ScrollBar or (sf.GetName and _G[sf:GetName() .. "ScrollBar"])
end

local function muteButton(btn)
	if not btn then return end
	btn:Show(); btn:SetAlpha(1)
	if btn.SetSize then btn:SetSize(BAR_W, BAR_W) end
	for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
		local t = btn[get] and btn[get](btn)
		if t then
			if t.SetDesaturated then t:SetDesaturated(true) end
			if t.SetVertexColor and t.GetTexture and t:GetTexture() then t:SetVertexColor(MUTE, MUTE, MUTE) end
		end
	end
end

local function styleScrollBar(sf)
	sf = sf or scroll
	local sb = scrollBar(sf)
	if not sb then return end
	-- Round arrow buttons at both ends, the knob between them, in a dark gutter.
	local up = sb.ScrollUpButton or (sb.GetName and _G[sb:GetName() .. "ScrollUpButton"])
	local down = sb.ScrollDownButton or (sb.GetName and _G[sb:GetName() .. "ScrollDownButton"])
	muteButton(up); muteButton(down)
	if sb.SetWidth then sb:SetWidth(BAR_W) end
	if not sb._placed then
		sb._placed = true
		sb:ClearAllPoints()
		sb:SetPoint("TOPLEFT", sf, "TOPRIGHT", 3, -BAR_W)
		sb:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 3, BAR_W)
	end
	local hb = NG:Get("hideBackground")
	if not sb.track then
		-- the gutter runs the full height, behind both arrow buttons
		sb.track = NG:Solid(sb, "BACKGROUND", { 0, 0, 0, 1 })
		sb.track:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, BAR_W)
		sb.track:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", 0, -BAR_W)
		-- a thin groove the knob rides in
		sb.groove = NG:Solid(sb, "BORDER", { 0, 0, 0, 1 })
		sb.groove:SetPoint("TOP", sb, "TOP", 0, 0)
		sb.groove:SetPoint("BOTTOM", sb, "BOTTOM", 0, 0)
		sb.groove:SetWidth(4)
	end
	NG:Fill(sb.track, { 0, 0, 0, 1 }, hb and 0 or 0.25)
	NG:Fill(sb.groove, { 0, 0, 0, 1 }, hb and 0 or 0.45)
	paintThumb(sb.GetThumbTexture and sb:GetThumbTexture(), false)
	if not sb._thumbHover then
		sb._thumbHover = true
		sb:HookScript("OnEnter", function(self)
			paintThumb(self.GetThumbTexture and self:GetThumbTexture(), true)
		end)
		sb:HookScript("OnLeave", function(self)
			paintThumb(self.GetThumbTexture and self:GetThumbTexture(), false)
		end)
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
		scroll:SetPoint("BOTTOMRIGHT", -GUTTER, 0)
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
	complete = "Interface\\GossipFrame\\AvailableQuestIcon",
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
	gossip   = "Interface\\GossipFrame\\GossipGossipIcon", -- the game's talk bubble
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

-- A soft rounded outline, the game's tooltip edge, tinted grey.
local EDGE = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
	insets = { left = 2, right = 2, top = 2, bottom = 2 } }
local function roundEdge(b)
	local e = CreateFrame("Frame", nil, b, BackdropTemplateMixin and "BackdropTemplate" or nil)
	e:SetAllPoints()
	if e.SetBackdrop then e:SetBackdrop(EDGE) end
	b.edge = e
	return e
end
local function tintEdge(b, current)
	local e = b.edge
	if not (e and e.SetBackdropBorderColor) then return end
	if current then
		local ac = NG:Color("accent")
		e:SetBackdropBorderColor(ac[1], ac[2], ac[3], 0.45)
	else
		e:SetBackdropBorderColor(0.5, 0.5, 0.5, NG:Get("hideBackground") and 0.25 or 0.5)
	end
end

local function newBlock(parent, kind)
	local b = CreateFrame(kind or "Frame", nil, parent)
	b.bg = solid(b, "BACKGROUND", NG:Color("list"))
	b.bg:SetPoint("TOPLEFT", 2, -2); b.bg:SetPoint("BOTTOMRIGHT", -2, 2)
	roundEdge(b)
	-- thin, soft marker for the current step
	b.bar = solid(b, "BORDER", NG:Color("accent"))
	b.bar:SetPoint("TOPLEFT", 3, -4); b.bar:SetPoint("BOTTOMLEFT", 3, 4); b.bar:SetWidth(2)
	b.ticon = b:CreateTexture(nil, "ARTWORK")
	b.title = NG:CreateText(b, "OVERLAY", NG:Get("trackerFontSize"))
	b.title:SetJustifyH("LEFT"); b.title:SetJustifyV("TOP")
	b.title:SetWordWrap(true)
	if b.title.SetNonSpaceWrap then b.title:SetNonSpaceWrap(true) end
	b.lines = {}
	return b
end

local function blockLine(b, i)
	local l = b.lines[i]
	if l then return l end
	l = { icon = b:CreateTexture(nil, "ARTWORK"), text = NG:CreateText(b, "OVERLAY", NG:Get("trackerFontSize")) }
	l.text:SetJustifyH("LEFT"); l.text:SetJustifyV("TOP")
	l.text:SetWordWrap(true)
	if l.text.SetNonSpaceWrap then l.text:SetNonSpaceWrap(true) end
	b.lines[i] = l
	return l
end

-- Lays a step out inside block b, width wide, text starting at x0.
-- full = show the action lines; alpha dims the whole block. Returns the height.
local function fillBlock(b, step, index, width, x0, full, alpha, titleSize, top, bottom)
	local size = NG:Get("trackerFontSize")
	local tsize = titleSize or size
	local tc, ac = NG:Color("text"), NG:Color("accent")
	local w = math.max(60, width - x0 - 6)
	local y = top or 4
	NG:StyleText(b.title, tsize)
	b.title:ClearAllPoints()
	local hx = x0
	if b.ticon then
		if step and step.icon and ICONS[step.icon] then
			b.ticon:ClearAllPoints()
			b.ticon:SetSize(tsize + 2, tsize + 2)
			b.ticon:SetPoint("TOPLEFT", b, "TOPLEFT", x0, -(y - 1))
			setIcon(b.ticon, step.icon)
			b.ticon:SetAlpha(alpha)
			hx = x0 + tsize + 6
		else
			b.ticon:Hide()
		end
	end
	b.title:SetPoint("TOPLEFT", b, "TOPLEFT", hx, -y)
	b.title:SetWidth(math.max(40, w - (hx - x0)))
	local label = step and (step.title or step.text) or ""
	if index then label = index .. ". " .. label end
	NG:SetLabel(b.title, label, tsize)
	b.title:SetTextColor(ac[1], ac[2], ac[3], alpha)
	y = y + math.max(tsize, b.title:GetStringHeight() or tsize)
	local n = 0
	local lines = full and step and step.lines
	if lines then
		y = y + 3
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
			-- a long note stays one line here; its full text is on hover
			l.text:SetWordWrap(not line.collapsed)
			NG:SetLabel(l.text, line.text or "", lsize)
			if line.note then
				l.text:SetTextColor(1, 0.82, 0, 0.9 * alpha) -- yellow note line
			elseif line.next then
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
			local h = line.collapsed and lsize or (l.text:GetStringHeight() or lsize)
			y = y + math.max(line.header and size or isz, h) + (line.next and 5 or 2)
		end
	elseif full and step and step.detail then
		y = y + 3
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
	return y + (bottom or 3)
end

local NUM_W = 22 -- room on the right of a list row for its step number
local DOUBLE_CLICK = 0.5

local function acquireRow(i)
	local r = rows[i]
	if r then return r end
	r = newBlock(content, "Button")
	r.num = NG:CreateText(r, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 1))
	r.num:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -5, 4)
	r.num:SetJustifyH("RIGHT")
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
		-- A single click does nothing, so a stray click never skips ahead;
		-- a double click goes to that step.
		local now = GetTime and GetTime() or 0
		if not (self.lastClick and now - self.lastClick <= DOUBLE_CLICK) then
			self.lastClick = now
			return
		end
		self.lastClick = nil
		if NG:Get("preview") then
			NG.preview.current = self.index
		elseif NG.guide then
			NG.guide.current = self.index
			if NG.guide.onSelect then NG.guide.onSelect(self.index) end
		end
		NG:RefreshWindow()
	end)
	r:SetScript("OnEnter", function(self)
		self:SetAlpha(1)
		NG:Fill(self.bg, NG:Color("highlight"))
		if not NG:Get("stepTooltips") then return end
		local step = NG.guide and NG.guide.steps and NG.guide.steps[self.index]
		if not step then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(step.title or step.text or "Step")
		if step.zone and step.zone ~= step.title then GameTooltip:AddLine(step.zone, 0.7, 0.7, 0.7) end
		for _, line in ipairs(step.lines or {}) do
			GameTooltip:AddLine(line.text or "", 1, 1, 1, true)
		end
		if step.detail and not step.lines then
			GameTooltip:AddLine(step.detail, 1, 1, 1, true)
		end
		GameTooltip:AddLine("Double-click to go to this step. Shift-click to pin it.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function(self)
		self:SetAlpha(self.dim or 1)
		NG:PaintRow(self)
		GameTooltip:Hide()
	end)
	rows[i] = r
	return r
end

function NG:PaintRow(r)
	local c = r.isCurrent and self:Color("highlight") or self:Color("list")
	self:Fill(r.bg, c, self:Get("hideBackground") and 0 or nil)
	self:Fill(r.bar, self:Color("accent"), r.isCurrent and 0.5 or 0)
	tintEdge(r, r.isCurrent)
end

-- Inner width of the window, from the window's own size (never from a child
-- that may not have been laid out yet, which is what cut text off before).
local function innerWidth()
	return math.max(MIN_W, win:GetWidth() or MIN_W) - PAD * 2
end

-- The current-step card sits outside the window (above or below it), so it can
-- never draw over the footer. It is capped to part of the screen height, in the
-- window's own units, so it holds at any window scale or font size; a taller
-- step scrolls inside it.
local CARD_SCREEN = 0.4
local function roomForCard()
	local size = NG:Get("trackerFontSize")
	local minCard = math.max(size + 16, 36)
	local screen = UIParent and UIParent:GetHeight() or 768
	local ws = win.GetEffectiveScale and win:GetEffectiveScale() or 1
	local us = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	if ws and ws > 0 and us then screen = screen * us / ws end
	return math.max(minCard, math.floor(screen * CARD_SCREEN))
end

-- Cap the card viewport to that room, size the scroll child to the full step,
-- and show a bar only when the step is taller than the viewport.
local function fitCard(h)
	local size = NG:Get("trackerFontSize")
	local cap = roomForCard()
	local view = math.min(math.max(size + 16, h), cap)
	if card.body then card.body:SetHeight(math.max(1, h)) end
	card:SetHeight(view)
	local need = h > view + 1
	if card.scroll then
		local sb = scrollBar(card.scroll)
		if sb then
			if need then
				styleScrollBar(card.scroll)
				sb:Show()
				card.scroll:SetPoint("BOTTOMRIGHT", -GUTTER, 0)
			else
				sb:Hide()
				card.scroll:SetPoint("BOTTOMRIGHT", 0, 0)
			end
		end
		if card.scroll.SetVerticalScroll then
			local maxs = math.max(0, h - view)
			local cur = card.scroll.GetVerticalScroll and card.scroll:GetVerticalScroll() or 0
			if cur > maxs then card.scroll:SetVerticalScroll(maxs) end
		end
	end
	return need
end

local lastScrolled

-- Step numbers are the raw guide index, including hidden steps, so
-- "Step N of M" matches the source guide (hidden class/race steps still count).
local ordinal, listed = {}, 0
local function numberSteps(steps)
	listed = #steps
	for i = 1, #steps do
		ordinal[i] = i
	end
	for i = #steps + 1, #ordinal do ordinal[i] = nil end
end

local function layoutList(steps, current, withBar)
	local width = innerWidth()
	local sb = scrollBar()
	if withBar == nil then withBar = sb and sb:IsShown() or false end
	-- Measure the visible area itself (after making room for the bar), and never lay text
	-- out wider than it, so nothing is clipped at the right edge.
	scroll:SetPoint("BOTTOMRIGHT", withBar and -GUTTER or 0, 0)
	local rowW = width - (withBar and GUTTER or 0)
	local seen = scroll:GetWidth()
	if seen and seen > 40 and seen < rowW then rowW = seen end
	rowW = rowW - 2
	content:SetWidth(rowW)
	local tc = NG:Color("text")
	local size = NG:Get("trackerFontSize")
	-- Every listed step is in the list, the current one highlighted. Finished and
	-- passed steps are dimmed; "Hide completed steps" collapses them away.
	local hideDone = NG:Get("hideCompleted")
	local y, shown, curY = 0, 0, nil
	for i, step in ipairs(steps) do
		local r = acquireRow(i)
		local passed = step.done or i < current
		if step.hidden or (hideDone and passed and i ~= current) then
			r:Hide()
		else
			shown = shown + 1
			r.index, r.isCurrent = i, (i == current)
			r:SetWidth(rowW)
			local h = fillBlock(r, step, nil, rowW - NUM_W, 9, true, 1, nil, 3, 2)
			NG:StyleText(r.num, math.max(8, size - 2))
			r.num:SetTextColor(tc[1], tc[2], tc[3], 0.5)
			NG:SetLabel(r.num, string.format("%02d", ordinal[i] or i))
			r:SetHeight(h)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
			r.dim = (passed and i ~= current) and 0.5 or 1
			r:SetAlpha(r.dim)
			NG:PaintRow(r)
			r:Show()
			if i == current then curY = y end
			y = y + r:GetHeight() + 2 -- tight gap between boxed rows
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
	-- Scroll so the current step is at the top of the list when it changes
	-- (not on every redraw, so you can still scroll around freely).
	if curY and lastScrolled ~= current and scroll.SetVerticalScroll then
		lastScrolled = current
		local max = math.max(0, y - (scroll:GetHeight() or 0))
		scroll:SetVerticalScroll(math.min(max, math.max(0, curY - 2)))
	end
end

local function layoutCard(steps, current, withBar)
	local size = NG:Get("trackerFontSize")
	local tc = NG:Color("text")
	local step = steps[current]
	local width = innerWidth()
	local body = card.body or card
	if withBar == nil then
		local sb = card.scroll and scrollBar(card.scroll)
		withBar = sb and sb:IsShown() or false
	end
	if card.scroll then
		card.scroll:SetPoint("BOTTOMRIGHT", withBar and -GUTTER or 0, 0)
	end
	local textW = width - (withBar and GUTTER or 0)
	card:SetWidth(width)
	body:SetWidth(textW)
	local h
	if step and (step.lines or step.detail or step.text) then
		card.text:Hide()
		h = fillBlock(body, step, nil, textW, 26, true, 1, size + 1, TAB_H)
		card.check:Hide()
		card.check:SetChecked(step.done and true or false)
		NG:StyleText(card.tab.text, math.max(8, size - 1))
		NG:SetLabel(card.tab.text, string.format("Step %d", ordinal[current] or current))
		card.tab:SetWidth((card.tab.text:GetStringWidth() or 30) + 12)
		card.tab:Show()
	else
		card.tab:Hide()
		-- Empty state: one wrapped sentence.
		fillBlock(body, nil, nil, textW, 26, false, 0)
		NG:SetLabel(card.title, "")
		card.check:Hide()
		NG:StyleText(card.text, size + 1)
		card.text:SetTextColor(tc[1], tc[2], tc[3], tc[4])
		card.text:ClearAllPoints()
		card.text:SetPoint("TOPLEFT", body, "TOPLEFT", 26, -7)
		card.text:SetPoint("RIGHT", body, "RIGHT", -8, 0)
		NG:SetLabel(card.text, "Pick a guide to start. Steps will show here.", size + 1)
		card.text:Show()
		card.text:SetJustifyV("TOP")
		card.text:SetWordWrap(true)
		h = math.max(size + 16, (card.text:GetStringHeight() or size) + 14)
	end
	-- If the bar just appeared or went away, lay out once more at the new width
	-- so the note cannot run under the scrollbar.
	if fitCard(h) ~= withBar and card.scroll then
		return layoutCard(steps, current, not withBar)
	end
end

-- Hang the current-step card on the window: above it ("top") or below it
-- ("bottom"). If that side runs off the screen, it flips to the other side.
local function hangCard(top)
	if classic and classic.active then
		if card then card:Hide() end
		return
	end
	card:ClearAllPoints()
	if top then
		card:SetPoint("BOTTOMLEFT", win, "TOPLEFT", PAD, CARD_GAP)
		card:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -PAD, CARD_GAP)
	else
		card:SetPoint("TOPLEFT", win, "BOTTOMLEFT", PAD, -CARD_GAP)
		card:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", -PAD, -CARD_GAP)
	end
	card.side = top and "top" or "bottom"
end

local function placeCard()
	if classic and classic.active then
		if card then card:Hide() end
		return
	end
	local top = NG:Get("stepAnchor") ~= "bottom"
	hangCard(top)
	local ct, cb = card:GetTop(), card:GetBottom()
	local st = UIParent and UIParent:GetTop()
	if not (ct and cb and st) then return end
	local ws = win.GetEffectiveScale and win:GetEffectiveScale() or 1
	local us = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	local k = (ws and us and us > 0) and ws / us or 1
	if top and ct * k > st + 0.5 then
		hangCard(false)
	elseif not top and cb * k < -0.5 then
		hangCard(true)
	end
end

-- Size the window to the current step (header + card + footer). No resizer.
local function sizeToContent()
	if not (win and card) then return end
	local ch = card:GetHeight() or 40
	local h = HEADER_H + NAV_H + FOOTER_H + PAD * 3 + ch
	h = math.min(MAX_H, math.max(MIN_H, h))
	if math.abs((win:GetHeight() or 0) - h) < 0.5 then return end
	NG:PinFrame(win)
	win.sizing = true
	win:SetHeight(h)
	win.sizing = nil
	NG:PinFrame(win)
end

-- Arrange header / list / footer, and the current-step card.
local function arrange()
	local showList = NG:Get("showStepList")
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, -PAD)
	list:SetPoint("BOTTOMRIGHT", footer, "TOPRIGHT", 0, PAD)
	list:SetShown(showList)
	grip:SetShown(false)
	card:ClearAllPoints()
	if not showList then
		-- Current step lives inside the window, under the step nav; height follows the text.
		card:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", PAD, -PAD)
		card:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", -PAD, -PAD)
		card.side = "inside"
		win.folded = true
	else
		hangCard(NG:Get("stepAnchor") ~= "bottom")
		if win.folded then
			win.folded = nil
			NG:PinFrame(win)
			win.sizing = true
			win:SetHeight(math.max(win.listHeight or 300, MIN_H))
			win.sizing = nil
			NG:PinFrame(win)
		end
	end
end

-- Forever's class icons are on the character-create sheet
-- (Interface\\TargetingFrame\\UI-Classes-Circles did not show in game).
local CLASS_TEX = "Interface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes"
local CLASS_COORDS = {
	WARRIOR = { 0, 0.25, 0, 0.25 },
	MAGE = { 0.25, 0.49609375, 0, 0.25 },
	ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
	DRUID = { 0.7421875, 0.98828125, 0, 0.25 },
	HUNTER = { 0, 0.25, 0.25, 0.5 },
	SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
	PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 },
	WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
	PALADIN = { 0, 0.25, 0.5, 0.75 },
	DEATHKNIGHT = { 0.25, 0.49609375, 0.5, 0.75 },
}


-- Side tabs (screen-side edge) and the header menu.
local SIDE_W, SIDE_TAB_H, TAB_LIMIT = 32, 72, 6
local TAB_TUCK, TAB_PAD, TAB_CLOSE = 8, 6, 16
local sideTabs, sideAdd = {}, nil

local function widgets()
	return NG.Legacy and NG.Legacy.Widgets
end

local function media(name)
	local Theme = NG.Legacy and NG.Legacy.Theme
	if Theme and Theme.Media then return Theme.Media(name) end
	return "Interface\\AddOns\\NolvusQuests\\Media\\UI\\" .. name
end

local function engine()
	return NG.Engine
end

local function goldIconButton(parent, icon, size, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	size = size or 22
	b:SetSize(size, size)
	local face = b:CreateTexture(nil, "BACKGROUND")
	face:SetAllPoints()
	face:SetColorTexture(BTN_TOP[1], BTN_TOP[2], BTN_TOP[3], 1)
	b.face = face
	b.edges = {}
	for i = 1, 4 do
		local e = b:CreateTexture(nil, "BORDER")
		e:SetColorTexture(EDGE_GOLD[1], EDGE_GOLD[2], EDGE_GOLD[3], 1)
		b.edges[i] = e
	end
	b.edges[1]:SetPoint("TOPLEFT"); b.edges[1]:SetPoint("TOPRIGHT"); b.edges[1]:SetHeight(1)
	b.edges[2]:SetPoint("BOTTOMLEFT"); b.edges[2]:SetPoint("BOTTOMRIGHT"); b.edges[2]:SetHeight(1)
	b.edges[3]:SetPoint("TOPLEFT"); b.edges[3]:SetPoint("BOTTOMLEFT"); b.edges[3]:SetWidth(1)
	b.edges[4]:SetPoint("TOPRIGHT"); b.edges[4]:SetPoint("BOTTOMRIGHT"); b.edges[4]:SetWidth(1)
	local g = b:CreateTexture(nil, "ARTWORK")
	local gs = math.floor(size * 0.6 + 0.5)
	g:SetTexture(media(icon))
	g:SetSize(gs, gs)
	g:SetPoint("CENTER")
	g:SetVertexColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 1)
	b.Icon = g
	b.psTip = tip
	b:SetScript("OnEnter", function(self)
		if self.Icon then self.Icon:SetVertexColor(1, 0.92, 0.4, 1) end
		if self.psTip then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(self.psTip)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		local a = self:IsEnabled() and 1 or 0.35
		if self.Icon then self.Icon:SetVertexColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], a) end
		GameTooltip_Hide()
	end)
	b:SetScript("OnMouseDown", function(self)
		if self:IsEnabled() and self.Icon then self.Icon:SetPoint("CENTER", self, "CENTER", 0, -1) end
	end)
	b:SetScript("OnMouseUp", function(self)
		if self.Icon then self.Icon:SetPoint("CENTER", self, "CENTER", 0, 0) end
	end)
	if onClick then b:SetScript("OnClick", onClick) end
	return b
end

local function setIconEnabled(b, on)
	if not b then return end
	if on then b:Enable() else b:Disable() end
	local a = on and 1 or 0.35
	if b.Icon then b.Icon:SetVertexColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], a) end
	if b.Label then b.Label:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], a) end
end

local OVERVIEW_BEFORE, OVERVIEW_AFTER = 5, 10
local function showOverview(anchor)
	local W, E = widgets(), engine()
	if not (W and W.ShowMenu and E and E.GetStepIndex and E.GetStepCount) then return end
	local at, live, count = E.GetStepIndex(), E.GetLiveStep and E.GetLiveStep(), E.GetStepCount()
	if not at or count == 0 then return end
	local steps = NG.preview and NG.preview.steps or NG.guide and NG.guide.steps or {}
	local items = {}
	for i = math.max(1, at - OVERVIEW_BEFORE), math.min(count, at + OVERVIEW_AFTER) do
		local step = steps[i]
		if step then
			local title = step.title
			if not title or title == "" then
				local line = step.lines and step.lines[1]
				title = (line and (line.text or line.label)) or step.text or ("Step " .. i)
			end
			items[#items + 1] = {
				text = i .. "  " .. title,
				icon = (live and i == live) and "chevron-right" or nil,
				checked = step.done or nil,
				onClick = function() if E.LookAt then E.LookAt(i) end end,
			}
		end
	end
	if #items > 0 then W.ShowMenu(anchor, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 260 }) end
end

local function openNearby(button)
	local W = widgets()
	if not (W and W.ShowMenu) then return end
	if W.MenuShown and W.MenuShown(button) then return W.HideMenu() end
	local Nearby = NG.Legacy and NG.Legacy.Nav and NG.Legacy.Nav.nearby
	if Nearby and Nearby.MenuItems then
		-- The old Nearby module is not part of this build; keep the hook if it returns.
		local items = {}
		for _, e in ipairs(Nearby.MenuItems()) do items[#items + 1] = e end
		if #items > 0 then return W.ShowMenu(button, items) end
	end
	W.ShowMenu(button, {
		{ text = "Nearby services", disabled = true },
		{ text = "Not in this build yet", disabled = true },
	})
end


local function levelRange(a, b)
	if a and b then return "(" .. a .. "-" .. b .. ")" end
	if a then return "(" .. a .. "+)" end
	return nil
end

-- The guide title often already ends with "(1-13)"; don't also draw the range.
local function titleHasRange(title, range)
	title = title or ""
	if range and range ~= "" and title:find(range, 1, true) then return true end
	if title:find("%(%d+%-%d+%)%s*$") or title:find("%(%d+%+%)%s*$") then return true end
	return false
end

local function plainText(s)
	if type(s) ~= "string" then return s end
	return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function utf8chars(s)
	local chars = {}
	for ch in (s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
	return chars
end

-- Fit a (possibly rotated) label into maxW pixels; full name stays on the tooltip.
local function fitLabel(fs, title, maxW)
	title = title or ""
	NG:SetLabel(fs, title)
	if (fs:GetStringWidth() or 0) <= maxW then return title end
	local chars = utf8chars(title)
	for n = #chars, 1, -1 do
		local t = table.concat(chars, "", 1, n) .. "..."
		NG:SetLabel(fs, t)
		if (fs:GetStringWidth() or 0) <= maxW then return t end
	end
	NG:SetLabel(fs, "...")
	return "..."
end

local function verticalLabel(fs, title)
	local avail = SIDE_TAB_H - TAB_PAD - TAB_CLOSE
	if fs.SetRotation then
		-- Width = channel length, LEFT justified. +pi/2 (CCW) reads bottom-to-top.
		-- Forever's FontString rotation pivot is the left of the layout box, not
		-- the center (CENTER-anchoring put the name beside the tab). The LEFT
		-- is pinned to the tab's horizontal center in placeTabContents.
		fs:SetWordWrap(false)
		if fs.SetJustifyV then fs:SetJustifyV("MIDDLE") end
		fs:SetJustifyH("LEFT")
		fs:SetWidth(0)
		fitLabel(fs, title, avail)
		fs:SetWidth(avail)
		fs:SetRotation(math.pi / 2)
		return SIDE_TAB_H
	end
	local chars = utf8chars(fitLabel(fs, title, avail))
	NG:SetLabel(fs, table.concat(chars, "\n"))
	fs:SetWordWrap(true)
	fs:SetJustifyH("LEFT")
	fs:SetWidth(16)
	return SIDE_TAB_H
end

local function openGuidePicker(newTab)
	if NG.OpenMainWindow then
		-- the picker reads ShowPicker options when present
		local UI = NG.Legacy and NG.Legacy.UI
		if UI and UI.ShowPicker then UI.ShowPicker(newTab and { newTab = true } or nil)
		else NG:OpenMainWindow() end
	end
end

local function openHeaderMenu(btn)
	local W = widgets()
	if not (W and W.ShowMenu) then return end
	if W.MenuShown and W.MenuShown(btn) then return W.HideMenu() end
	local E = engine()
	local has = E and E.GetGuide and E.GetGuide()
	local cur = NG.guide and NG.guide.current or 1
	local n = NG.guide and NG.guide.steps and #NG.guide.steps or 0
	local items = {
		{ text = "Choose guide", onClick = function() openGuidePicker() end },
		{ text = "Open in a new tab", disabled = not (E and E.OpenTab), onClick = function() openGuidePicker(true) end },
		{ text = "Previous step", disabled = not has or cur <= 1, onClick = function() if E and E.PeekStep then E.PeekStep(-1) end end },
		{ text = "Next step", disabled = not has or cur >= n, onClick = function() if E and E.PeekStep then E.PeekStep(1) end end },
		{ text = "Back to the current step", disabled = not has or not (E and E.GetLiveStep and E.GetStepIndex and E.GetStepIndex() ~= E.GetLiveStep()), onClick = function() if E and E.GoHome then E.GoHome() end end },
		{ text = "Skip this step", disabled = not has, onClick = function() if E and E.Command then E.Command("skip") end end },
		{ separator = true },
		{ text = "Lock window", checked = NG:Get("lockFrames") and true or false, onClick = function() NG:Set("lockFrames", not NG:Get("lockFrames")) end },
		{ text = "Reset guide progress", disabled = not has, onClick = function() if E and E.ResetProgress then E.ResetProgress() end end },
	}
	if NG.OpenMainSection then
		items[#items + 1] = { text = "Recorder", onClick = function() NG:OpenMainSection("Recorder") end }
	end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = "Settings", onClick = function() NG:OpenSettings() end }
	items[#items + 1] = { text = "Hide window", onClick = function() NG:Set("showWindow", false) end }
	W.ShowMenu(btn, items)
end

local function tabMenu(self)
	local W, E = widgets(), engine()
	if not (W and W.ShowMenu and E) then return end
	local i = self.psIndex
	local tabs = E.GetTabs and select(1, E.GetTabs()) or {}
	W.ShowMenu(self, {
		{ text = "Choose guide", onClick = function()
			if E.SelectTab and not self.psActive then E.SelectTab(i) end
			openGuidePicker()
		end },
		{ text = "Close tab", onClick = function() if E.CloseTab then E.CloseTab(i) end end },
		{ text = "Move up", disabled = i <= 1 or not E.MoveTab, onClick = function() E.MoveTab(i, i - 1) end },
		{ text = "Move down", disabled = i >= #tabs or not E.MoveTab, onClick = function() E.MoveTab(i, i + 1) end },
	})
end


-- Forever Camelot Class Talents (ClassTalentsFrameMixin:InitializeTabSystem)
-- uses ClassTalentsFrameTabTemplate -> TabSystemButtonArtTemplate for the
-- Primary/Secondary spec tabs (DUAL_SPEC_PRIMARY / DUAL_SPEC_SECONDARY).
-- Active: uiframe-activetab-*; inactive: uiframe-tab-*. Not the square
-- spellbook-Tab-Frame-C60 side buttons. Art is in the wowf FrameXML.
local ATLAS_OFF = { left = "uiframe-tab-left", mid = "_uiframe-tab-center", right = "uiframe-tab-right" }
local SIDE_ADD_H, TAB_CAP_FALLBACK = 32, 16
-- Forever atlas 4707839: the grey border starts 4px in on uiframe-tab-left
-- (35px) and 8px in on uiframe-tab-right (37px); the rest is a fade.
-- Caps are scaled the same way as layoutSliceGroup, so the overlap uses
-- those scaled pads and the visible art of neighboring tabs can touch.
local TAB_CAP_NATIVE_L, TAB_CAP_NATIVE_R, TAB_FADE_L, TAB_FADE_R = 35, 37, 4, 8

local function scaledTabPads(len)
	local capL, capR = TAB_CAP_NATIVE_L, TAB_CAP_NATIVE_R
	if capL + capR > len - 8 then
		capL = math.floor((len - 8) / 2)
		capR = capL
	end
	return TAB_FADE_L * capL / TAB_CAP_NATIVE_L, TAB_FADE_R * capR / TAB_CAP_NATIVE_R
end

local function tabArtOverlap(lowerH, upperH)
	local topPad = scaledTabPads(lowerH)
	local _, botPad = scaledTabPads(upperH)
	return math.floor(topPad + botPad + 0.5)
end

local function makeTabSlice(parent, layer, highlight)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	if highlight then
		t:SetBlendMode("ADD")
		t:SetAlpha(0.25)
	end
	return t
end

local function buildTabArt(btn)
	btn.on, btn.off, btn.hlS = {}, {}, {}
	for _, slot in ipairs({ "left", "mid", "right" }) do
		btn.on[slot] = makeTabSlice(btn, "ARTWORK", true)
		btn.off[slot] = makeTabSlice(btn, "BACKGROUND")
		btn.hlS[slot] = makeTabSlice(btn, "HIGHLIGHT", true)
	end
	for _, tex in pairs(btn.on) do tex:SetAlpha(0.18) end
	btn.clip = CreateFrame("Frame", nil, btn)
	-- Do not SetClipsChildren: the rotated name's layout box is wide (the tab
	-- length) and short, and clipping that box hides every glyph.
end

local function sliceCap(tex)
	local w = tex.GetWidth and tex:GetWidth()
	if w and w > 1 then return w end
	return TAB_CAP_FALLBACK
end

local function layoutSliceGroup(btn, group, atlases, rot, shown, len, thick, tileMid)
	if not group then return 16, 16 end
	for _, slot in ipairs({ "left", "mid", "right" }) do
		local tex, atlas = group[slot], atlases[slot]
		if tex.SetAtlas then tex:SetAtlas(atlas, slot ~= "mid") end
		if tex.SetHorizTile then tex:SetHorizTile(slot == "mid" and tileMid or false) end
		if tex.SetRotation then tex:SetRotation(rot) end
		tex:SetShown(shown)
	end
	local capL, capR = sliceCap(group.left), sliceCap(group.right)
	if capL + capR > len - 8 then
		capL = math.floor((len - 8) / 2)
		capR = capL
	end
	local midLen = math.max(8, len - capL - capR)
	-- Each slice is a horizontal tab piece (along x = length, y = thickness),
	-- then SetRotation around its center stands it up inside the 32x72 button.
	if shown then
		group.left:ClearAllPoints()
		group.left:SetSize(capL, thick)
		group.left:SetPoint("CENTER", btn, "TOP", 0, -capL / 2)
		group.right:ClearAllPoints()
		group.right:SetSize(capR, thick)
		group.right:SetPoint("CENTER", btn, "BOTTOM", 0, capR / 2)
		group.mid:ClearAllPoints()
		group.mid:SetSize(midLen, thick)
		group.mid:SetPoint("CENTER", btn, "CENTER", 0, (capR - capL) / 2)
	end
	return capL, capR
end

local function paintTabArt(btn, active, onLeft)
	if not btn then return end
	local L = NG.Legacy
	local Theme, W = L and L.Theme, L and L.Widgets
	-- Old tracker side tabs used the kit tab art, not the remake talent-tab slices.
	if Theme and Theme.Kit and Theme.Kit() and Theme.KitTab then
		if btn.off then for _, t in ipairs({ btn.off.left, btn.off.mid, btn.off.right }) do if t then t:Hide() end end end
		if btn.on then for _, t in ipairs({ btn.on.left, btn.on.mid, btn.on.right }) do if t then t:Hide() end end end
		if btn.hlS then for _, t in ipairs({ btn.hlS.left, btn.hlS.mid, btn.hlS.right }) do if t then t:Hide() end end end
		Theme.KitTab(btn, active, nil, true)
		if btn.label and W and W.Color then W.Color(btn.label, active and "title" or "tabRest") end
		if btn.clip then
			btn.clip:ClearAllPoints()
			btn.clip:SetAllPoints(btn)
		end
		return
	end
	if not (btn.on and btn.off) then return end
	local len = btn:GetHeight()
	if not len or len == 0 then len = SIDE_TAB_H end
	local thick = SIDE_W
	-- Left of the tracker: CW so the tab's flat base (texture top) faces the window.
	local rot = onLeft and -math.pi / 2 or math.pi / 2
	layoutSliceGroup(btn, btn.off, ATLAS_OFF, rot, true, len, thick, true)
	layoutSliceGroup(btn, btn.on, ATLAS_OFF, rot, active, len, thick, true)
	layoutSliceGroup(btn, btn.hlS, ATLAS_OFF, rot, true, len, thick, true)
	if btn.clip then
		btn.clip:ClearAllPoints()
		btn.clip:SetAllPoints(btn)
	end
end

local function placeTabContents(btn, active, onLeft, isAdd)
	if not btn then return end
	local clip = btn.clip or btn
	if btn.close then
		btn.close:ClearAllPoints()
		btn.close:SetPoint("TOPLEFT", clip, "TOPLEFT", 1, -1)
	end
	if btn.label then
		btn.label:ClearAllPoints()
		if btn.label.SetRotation and btn.label.SetRotation ~= nil then
			-- Pin the layout-box LEFT (the rotation pivot) to the tab's
			-- horizontal center, at the bottom of the channel below the close X,
			-- so +pi/2 draws the name upward, inside the art.
			-- Center across the visible stick-out (not the tucked 8px under the tracker).
			local xOff = onLeft and -(TAB_TUCK / 2) or (TAB_TUCK / 2)
			btn.label:SetPoint("LEFT", clip, "BOTTOM", xOff, TAB_PAD)
		else
			btn.label:SetPoint("TOP", clip, "TOP", 0, -TAB_CLOSE)
		end
	end
	if btn.icon then
		btn.icon:ClearAllPoints()
		btn.icon:SetPoint("CENTER", clip, "CENTER")
	end
end

local function restackSide()
	if not (win and side) then return end
	-- Tabs parented to the tracker always paint over its border. Keep them a
	-- sibling of the window, two frame levels behind it, so only the part that
	-- sticks out is visible (3.0.44+). The 3.0.54 emblem raise (topLevel+3)
	-- can bump the window; re-park the strip after any such raise.
	local parent = (win.GetParent and win:GetParent()) or UIParent
	if parent == win then parent = UIParent end
	if side.SetParent then side:SetParent(parent) end
	if win.GetFrameStrata and side.SetFrameStrata then
		side:SetFrameStrata(win:GetFrameStrata())
	end
	local lvl = win:GetFrameLevel() or 1
	local slvl = side.GetFrameLevel and side:GetFrameLevel() or 0
	if slvl >= lvl then
		win:SetFrameLevel(slvl + 2)
		lvl = win:GetFrameLevel() or (slvl + 2)
	end
	side:SetFrameLevel(math.max(0, lvl - 2))
end

local function acquireSideTab(i)
	local b = sideTabs[i]
	if b then return b end
	b = CreateFrame("Button", nil, side)
	b:SetWidth(SIDE_W)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
	buildTabArt(b)
	b.label = NG:CreateText(b, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 1))
	b.label:SetJustifyH("LEFT")
	b.close = CreateFrame("Button", nil, b)
	b.close:SetSize(14, 14)
	b.close:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
	b.close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
	b.close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
	b.close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
	b.close:SetScript("OnClick", function(self)
		local E = engine()
		local t = self:GetParent()
		if E and E.CloseTab and t and t.psIndex then E.CloseTab(t.psIndex) end
	end)
	b.close:Hide()
	b:SetScript("OnClick", function(self, button)
		local E = engine()
		if not E then return end
		if button == "RightButton" then return tabMenu(self) end
		if button == "MiddleButton" and E.CloseTab then return E.CloseTab(self.psIndex) end
		if E.SelectTab and not self.psActive then E.SelectTab(self.psIndex) end
	end)
	b:SetScript("OnEnter", function(self)
		self.close:Show()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.psTitle or "Guide")
		if self.psRange then GameTooltip:AddLine(self.psRange, 0.8, 0.8, 0.8) end
		GameTooltip:AddLine("Right-click for tab options.", 0.7, 0.7, 0.7, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self)
		if not (self.close.IsMouseOver and self.close:IsMouseOver()) then self.close:Hide() end
		GameTooltip:Hide()
	end)
	sideTabs[i] = b
	return b
end

local function screenLeft()
	-- "left" here means the tab strip is on the left edge of the window.
	-- Put the strip on the inward side so it stays on the screen: window in
	-- the left half of the screen → tabs on the right, and vice versa.
	local cx, cy = win and win.GetCenter and win:GetCenter()
	local sw = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 0
	if not (cx and sw and sw > 0) then return false end
	return cx > sw / 2
end

local function layoutSide()
	if not (win and side) then return end
	local E = engine()
	local tabs, active = {}, 1
	if E and E.GetTabs then tabs, active = E.GetTabs() end
	if NG:Get("preview") then tabs, active = { { title = "Preview", category = "Leveling" } }, 1 end
	local n = #tabs
	local fromTop = NG:Get("sideTabsFrom") == "top"
	restackSide()
	side:SetWidth(SIDE_W)
	side:SetShown(n > 0 or true) -- plus stays so you can open a guide
	local left = screenLeft()
	side:ClearAllPoints()
	if left then
		if fromTop then side:SetPoint("TOPRIGHT", win, "TOPLEFT", TAB_TUCK, -PAD)
		else side:SetPoint("BOTTOMRIGHT", win, "BOTTOMLEFT", TAB_TUCK, PAD) end
	else
		if fromTop then side:SetPoint("TOPLEFT", win, "TOPRIGHT", -TAB_TUCK, -PAD)
		else side:SetPoint("BOTTOMLEFT", win, "BOTTOMRIGHT", -TAB_TUCK, PAD) end
	end
	local y, tc, ac = 0, NG:Color("text"), NG:Color("accent")
	local size = math.max(8, NG:Get("trackerFontSize") - 1)
	local function place(btn, h)
		btn:ClearAllPoints()
		btn:SetWidth(SIDE_W)
		btn:SetHeight(h)
		if fromTop then
			btn:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -y)
			btn:SetPoint("TOPRIGHT", side, "TOPRIGHT", 0, -y)
		else
			btn:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", 0, y)
			btn:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, y)
		end
	end
	if (not fromTop) and sideAdd then
		place(sideAdd, SIDE_ADD_H)
		paintTabArt(sideAdd, false, left)
		placeTabContents(sideAdd, false, left, true)
		local full = n >= TAB_LIMIT
		sideAdd:SetAlpha(full and 0.45 or 1)
		sideAdd.psFull = full
		sideAdd:Show()
		y = y + SIDE_ADD_H
	end
	for i, t in ipairs(tabs) do
		if y > 0 then
			-- Overlap the transparent fade so neighboring tab art touches.
			-- Lower button is the plus only for the first tab of a bottom stack.
			local lowerH = (fromTop or i > 1) and SIDE_TAB_H or SIDE_ADD_H
			y = y - tabArtOverlap(lowerH, SIDE_TAB_H)
		end
		local b = acquireSideTab(i)
		b.psIndex, b.psActive = i, (i == active)
		b.psTitle = t.title or t.guideId or "Guide"
		b.psRange = levelRange(t.minLevel, t.maxLevel)
		if b.psRange then b.psTitle = b.psTitle -- range only on the tooltip
		end
		NG:StyleText(b.label, size)
		b.label:ClearAllPoints()
		local h = verticalLabel(b.label, b.psTitle)
		if b.psActive then b.label:SetTextColor(1, 1, 1, 1) else b.label:SetTextColor(0.6, 0.6, 0.62, 1) end
		place(b, SIDE_TAB_H)
		paintTabArt(b, b.psActive, left)
		placeTabContents(b, b.psActive, left)
		b:Show()
		y = y + SIDE_TAB_H
	end
	for i = n + 1, #sideTabs do sideTabs[i]:Hide() end
	if fromTop and sideAdd then
		if y > 0 then
			y = y - tabArtOverlap(SIDE_ADD_H, SIDE_TAB_H)
		end
		place(sideAdd, SIDE_ADD_H)
		paintTabArt(sideAdd, false, left)
		placeTabContents(sideAdd, false, left, true)
		local full = n >= TAB_LIMIT
		sideAdd:SetAlpha(full and 0.45 or 1)
		sideAdd.psFull = full
		sideAdd:Show()
		y = y + SIDE_ADD_H
	end
	side:SetHeight(math.max(y, 24))
	restackSide()
end

local function paintClass()
	if not (header and header.class) then return end
	local loc, file = UnitClass and UnitClass("player")
	local class = file or loc
	if type(class) == "string" then class = string.upper(class) end
	local c = class and ((CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]) or CLASS_COORDS[class]) or nil
	if not c then
		header.class:Hide()
		return
	end
	header.class:Hide()
end

function NG:RefreshColors()
	if not win then return end
	if classic and classic.active then
		if classic.applyStyle then classic.applyStyle() end
		return
	end
	local hb = self:Get("hideBackground")
	local leather = { LEATHER[1], LEATHER[2], LEATHER[3], hb and 0 or LEATHER[4] }
	local edge = { EDGE_GOLD[1], EDGE_GOLD[2], EDGE_GOLD[3], hb and 0 or 1 }
	self:Fill(win.bg, leather, hb and 0 or nil)
	for _, e in ipairs(win.edges) do self:Fill(e, edge, hb and 0 or 1) end
	self:Fill(header.bg, leather, hb and 0 or nil)
	self:Fill(footer.bg, leather, hb and 0 or nil)
	self:Fill(card.bg, leather, hb and 0 or nil)
	self:Fill(card.bar, TITLE_GOLD, 0)
	tintEdge(card, true)
	if card.tab then
		self:Fill(card.tab.bg, { BTN_TOP[1], BTN_TOP[2], BTN_TOP[3], hb and 0 or 1 }, hb and 0 or nil)
		card.tab.text:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 0.95)
	end
	local tc = self:Color("text")
	self:StyleText(header.title, self:Get("trackerFontSize") + 2)
	if header.title.SetMaxLines then header.title:SetMaxLines(1) end
	header.title:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 1)
	if header.emblem then header.emblem:Hide() end
	if header.class then header.class:Hide() end
	if menuBtn then menuBtn:Hide() end
	self:StyleText(footer.text, math.max(8, self:Get("trackerFontSize") - 3))
	footer.text:SetTextColor(tc[1], tc[2], tc[3], 0.6)
	styleScrollBar()
	if card and card.scroll then styleScrollBar(card.scroll) end
end

local function clampWindow()
	if not win then return end
	local w, h = win:GetWidth() or MIN_W, win:GetHeight() or MIN_H
	local nw = math.min(MAX_W, math.max(MIN_W, w))
	local nh = math.min(MAX_H, math.max(win.folded and FOLD_H or MIN_H, h))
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

local function guideFrame()
	local UI = NG.Legacy and NG.Legacy.UI
	return UI and UI.GuideFrame or nil
end

function NG:RefreshWindow()
	local GF = guideFrame()
	if GF and GF.frame then
		if win then win:Hide() end
		if side then side:Hide() end
		NG.window = GF.frame
		if GF.ApplyVisibility then GF.ApplyVisibility() end
		if GF.ApplyLock then GF.ApplyLock() end
		if GF.ApplyScale then GF.ApplyScale() end
		if GF.Update then GF.Update() elseif GF.Render then GF.Render() end
		if GF.UpdateXP and NG.Legacy and NG.Legacy.QoL and NG.Legacy.QoL.GetXPStats then
			GF.UpdateXP(NG.Legacy.QoL.GetXPStats())
		end
		if self.RefreshStatistics then self:RefreshStatistics() end
		if self.PlaceLevelTimer then self:PlaceLevelTimer() end
		return
	end
	if not win then return end
	-- Never re-anchor or resize while the window is being dragged or sized: that is what threw it
	-- around the screen. The refresh runs once the drag ends.
	if win.moving or win.sizing then win.refreshLater = true; return end
	win.refreshLater = nil
	local show = self:Get("showWindow") and not self:Get("windowHidden") and not self:IsSuppressed()
	win:SetShown(show)
	if not show then
		if side then side:Hide() end
		return
	end
	self:PinFrame(win)
	applyScale(self:Get("windowScale"))
	if classic and classic.active then
		classic.layout()
		layoutSide()
		if self.RefreshStatistics then self:RefreshStatistics() end
		if self.PlaceLevelTimer then self:PlaceLevelTimer() end
		win:SetMovable(not self:Get("lockFrames"))
		self:PinFrame(win)
		return
	end
	self:RefreshColors()
	self:SetLabel(header.title, "Nolvus Guides")
	local steps, current = visibleSteps()
	numberSteps(steps)
	-- Anchor the card before measuring text so LEFT+RIGHT wrap uses the real width.
	arrange()
	layoutCard(steps, current)
	if self:Get("showStepList") then
		layoutList(steps, current)
	else
		sizeToContent()
	end
	updateScrollBar()
	local h0 = win:GetHeight()
	clampWindow()
	-- A clamp can shrink the window after the card was measured; cap it again
	-- so the step still ends above the footer.
	if win:GetHeight() ~= h0 then
		layoutCard(steps, current)
		if self:Get("showStepList") then layoutList(steps, current) else sizeToContent() end
		updateScrollBar()
	end
	self:PinFrame(win)
	if self:Get("showStepList") then placeCard() end
	-- Footer: which listed step you are on, out of how many.
	local at = ordinal[current]
	local name = "Nolvus Guides v" .. tostring(self.version)
	if listed > 0 and at then
		self:SetLabel(footer.text, string.format("%s  -  Step %d of %d", name, at, listed))
	elseif listed > 0 then
		self:SetLabel(footer.text, string.format("%s  -  %d steps", name, listed))
	else
		self:SetLabel(footer.text, name)
	end
	paintClass()
	layoutSide()
	if self.RefreshNav then self:RefreshNav() end
	if self.RefreshStatistics then self:RefreshStatistics() end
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
	placeCard()
	if win.refreshLater then NG:RefreshWindow() end
end

-- Build ---------------------------------------------------------------------
-- Classic tracker chrome, ported from the pre-remake GuideFrame (Theme.Skin,
-- W.IconButton, tab row, person header, iconed goal rows, W.Scroll).
local C_PAD, C_TAB_H, C_NAV_H, C_PROG_H, C_ICON, C_TEXT_X, C_ROW_MIN, C_ROW_PAD = 14, 28, 34, 26, 15, 23, 24, 0
local C_TAB_MIN_W, C_MORE_W = 90, 22
local CATEGORY_ICON = { Leveling = "icon-level", Dungeons = "icon-dungeon", Gear = "icon-gear", Professions = "icon-profession" }

local function UIKit()
	local L = NG.Legacy
	return L and L.Theme, L and L.Widgets
end

local function readMetrics(Theme)
	C_PAD = Theme.Metric("PAD", Theme.Metric("guidePad", 14))
	C_TAB_H = Theme.Metric("TAB_H", 28)
	C_NAV_H = Theme.Metric("NAV_H", 34)
	C_PROG_H = Theme.Metric("PROG_H", 26)
	C_ICON = Theme.Metric("ICON", 15)
	C_TEXT_X = C_ICON + 8
	C_ROW_MIN = Theme.Metric("ROW_MIN", 24)
	C_ROW_PAD = Theme.Metric("ROW_PAD", 0)
	if Theme.Kit and Theme.Kit() then
		C_PAD = C_PAD + ((Theme.TRACKER_STYLE and Theme.TRACKER_STYLE.kitPad) or 4)
	end
end

local function mapName(id)
	if type(id) == "string" and id ~= "" then
		local num = tonumber(id)
		if num and C_Map and C_Map.GetMapInfo then
			local info = C_Map.GetMapInfo(num)
			if info and info.name then return info.name end
		end
		return id
	end
	if not (id and C_Map and C_Map.GetMapInfo) then return nil end
	local info = C_Map.GetMapInfo(id)
	return info and info.name or nil
end

local function colorQuest(Theme, line)
	local text, icon = line.text or "", line.icon
	if line.done or (icon ~= "accept" and icon ~= "turnin") then return text end
	local hex = (Theme.Hex and (Theme.Hex("quest") or Theme.Hex("accent"))) or "ffffd100"
	local verb = (icon == "turnin") and "Turn in " or "Accept "
	if text:sub(1, #verb) == verb then
		return verb .. "|c" .. hex .. text:sub(#verb + 1) .. "|r"
	end
	return text
end

local function hideRemake()
	for _, f in ipairs({ header, nav, footer, list, card, grip, menuBtn }) do
		if f then f:Hide(); f:SetAlpha(0); f:EnableMouse(false) end
	end
	if win and win.bg then win.bg:Hide() end
	if win and win.edges then
		for _, e in ipairs(win.edges) do if e then e:Hide() end end
	end
	if win and win.emblem then win.emblem:Hide() end
end

local function setBtn(b, on)
	if not b then return end
	if b.SetEnabled then b:SetEnabled(on and true or false) end
	if b.Icon then
		local _, W = UIKit()
		if W and W.Color then W.Color(b.Icon, "icon", on and 1 or 0.35) end
	end
end

local function PeekStep(n)
	local E = engine()
	if E and E.PeekStep then E.PeekStep(n) end
end

local function GoHome()
	local E = engine()
	if E and E.GoHome then E.GoHome() end
end

local function paintTab(b)
	local Theme, W = UIKit()
	if not (Theme and b) then return end
	if Theme.KitRowLit then Theme.KitRowLit(b, false, "rowLit", 0) end
	local kit = Theme.KitTab and Theme.KitTab(b, b.psActive, nil, true)
	local bliz = Theme.SkinKey and Theme.SkinKey() == "hearth"
	local f = rawget(b, "psFrameTex")
	if bliz and not f then
		f = b:CreateTexture(nil, "BACKGROUND", nil, -7)
		f:SetTexture(Theme.Media and Theme.Media("white"))
		b.psFrameTex = f
	end
	if f then
		f:SetShown(bliz and true or false)
		f:ClearAllPoints()
		f:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		f:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
		f:SetHeight(b.psActive and 24 or 21)
		local top = b.psActive and { 0.231, 0.176, 0.078 } or { 0.122, 0.094, 0.047 }
		local bottom = b.psActive and { 0.09, 0.067, 0.039 } or { 0.051, 0.039, 0.02 }
		if f.SetGradient and CreateColor then
			f:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 1), CreateColor(top[1], top[2], top[3], 1))
		else
			f:SetVertexColor(top[1], top[2], top[3], 1)
		end
	end
	if bliz or kit then
		if b.Selected then b.Selected:Hide() end
		if b.Bar then b.Bar:Hide() end
		if W and W.Color then W.Color(b.Label, b.psActive and "title" or "tabRest") end
	else
		if b.Selected then b.Selected:SetShown(b.psActive) end
		if b.Bar then b.Bar:SetShown(b.psActive) end
		if W and W.Color then W.Color(b.Label, b.psActive and "title" or "text") end
	end
	if b.Bar and b.psActive then
		b.Bar:Show()
		if W and W.Color then W.Color(b.Bar, "accent") end
	end
end

local function layoutHTab(b)
	local fs = b.Label
	if fs.SetRotation then fs:SetRotation(0) end
	fs:SetWordWrap(false)
	fs:SetJustifyH("LEFT")
	b:SetHeight(C_TAB_H)
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("LEFT", b, "LEFT", 9, 0)
	b.Close:ClearAllPoints()
	b.Close:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", b.Icon, "RIGHT", 6, 0)
end

local function tabButton(parent)
	local Theme, W = UIKit()
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(C_TAB_H)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(12, 12)
	b.Icon:SetPoint("LEFT", b, "LEFT", 9, 0)
	b.Label = W.Text(b, "small", "text")
	b.Label:SetJustifyH("LEFT")
	b.Label:SetWordWrap(false)
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 6, 0)
	b.Range = W.Text(b, "small", "textDim")
	b.Range:SetJustifyH("LEFT")
	b.Range:SetPoint("LEFT", b.Label, "RIGHT", 4, 0)
	b.Close = CreateFrame("Button", nil, b)
	b.Close:SetSize(12, 12)
	b.Close:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	b.Close:Hide()
	b.Bar = b:CreateTexture(nil, "ARTWORK")
	b.Bar:SetHeight(2)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 8, 1)
	b.Bar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -8, 1)
	if W.Color then W.Color(b.Bar, "accent") end
	b.Selected = b:CreateTexture(nil, "BACKGROUND")
	b.Selected:SetAllPoints()
	if W.Color then W.Color(b.Selected, "selected") end
	b:SetScript("OnEnter", function(self)
		if not self.psActive then
			if Theme.KitTab then Theme.KitTab(self, false, true, true) elseif self.Selected then self.Selected:Show() end
		end
		local E = engine()
		if E and E.CloseTab and self.Close then self.Close:Show() end
	end)
	b:SetScript("OnLeave", function(self)
		if self.Close then self.Close:Hide() end
		paintTab(self)
	end)
	b:SetScript("OnClick", function(self)
		local E = engine()
		if E and E.SelectTab and self.psIndex and not self.psActive then E.SelectTab(self.psIndex) end
	end)
	b.Close:SetScript("OnClick", function(self)
		local t = self:GetParent()
		local E = engine()
		if E and E.CloseTab and t and t.psIndex then E.CloseTab(t.psIndex) end
	end)
	return b
end

local function makeRow(parent)
	local _, W = UIKit()
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(C_ROW_MIN)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(C_ICON, C_ICON)
	r.Icon:SetPoint("LEFT", r, "LEFT", 0, 0)
	r.Text = W.Text(r, "goal", "text")
	r.Text:SetJustifyH("LEFT")
	r.Text:SetWordWrap(true)
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", C_TEXT_X, -C_ROW_PAD)
	r.Text:SetPoint("RIGHT", r, "RIGHT", 0, 0)
	r.Mark = r:CreateTexture(nil, "ARTWORK")
	r.Mark:SetWidth(2)
	r.Mark:SetPoint("TOPLEFT", r, "TOPLEFT", -4, 0)
	r.Mark:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", -4, 0)
	return r
end

local function paintRow(r, line, current)
	local Theme, W = UIKit()
	if line.done then
		r.Icon:SetTexture(Theme.Media("check"))
		if W.Color then W.Color(r.Icon, "success") end
	else
		r.Icon:SetTexture(Theme.VerbIcon and Theme.VerbIcon(line.icon or "note"))
		local ic = (line.icon == "note") and "textDim" or "accent"
		if W.Color then W.Color(r.Icon, ic) end
	end
	r.Text:SetText(colorQuest(Theme, line))
	if line.done then
		if W.Color then W.Color(r.Text, "textDim") end
		r.Text:SetAlpha(0.55)
	else
		if W.Color then W.Color(r.Text, "text") end
		r.Text:SetAlpha(1)
	end
	if Theme.KitRowLit then Theme.KitRowLit(r, current and true or false) end
	local showMark = current and not (Theme.Kit and Theme.Kit())
	r.Mark:SetShown(showMark and true or false)
	if current and W.Color then W.Color(r.Mark, "accent") end
	r.Icon:SetSize(C_ICON, C_ICON)
	r.Text:ClearAllPoints()
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", C_TEXT_X, -C_ROW_PAD)
	r.Text:SetPoint("RIGHT", r, "RIGHT", 0, 0)
	local th = r.Text:GetStringHeight() or 14
	r:SetHeight(math.max(C_ROW_MIN, th + C_ROW_PAD * 2 + 4))
end

function classic.renderTabs()
	local Theme, W = UIKit()
	if not (Theme and classic.strip) then return end
	local E = engine()
	local tabsList, active = {}, 1
	if E and E.GetTabs then tabsList, active = E.GetTabs() end
	if NG:Get("preview") then tabsList, active = { { title = "Preview", category = "Leveling" } }, 1 end
	local n = #tabsList
	local tabs = classic.tabs
	for i = 1, n do
		local b = tabs[i]
		if not b then
			b = tabButton(classic.strip)
			tabs[i] = b
		end
		local t = tabsList[i]
		b.psTitle = t.title or t.guideId or ""
		b.psRange = levelRange(t.minLevel, t.maxLevel)
		b.psActive = (i == active)
		b.psIndex = i
		layoutHTab(b)
		local icon = CATEGORY_ICON[t.category or t.kind or "Leveling"] or "icon-level"
		b.Icon:SetTexture(Theme.Media(icon))
		if W.Color then W.Color(b.Icon, b.psActive and "accent" or "textDim") end
		b.Label:SetText(b.psTitle)
		if b.psRange and not titleHasRange(b.psTitle, b.psRange) then
			b.Range:SetText(b.psRange)
			b.Range:Show()
		else
			b.Range:SetText("")
			b.Range:Hide()
			b.psRange = nil
		end
		b.Close:Hide()
		paintTab(b)
		b:Show()
	end
	for i = n + 1, #tabs do tabs[i]:Hide() end

	local avail = math.max(40, (classic.strip:GetWidth() or 300) - C_PAD * 2 - 22 - 4)
	local fitN = (n > 0) and math.max(1, math.min(n, math.floor(avail / C_TAB_MIN_W))) or 0
	classic.hiddenTabs = {}
	if n > fitN and fitN > 0 then
		avail = avail - C_MORE_W - 4
		fitN = math.max(1, math.floor(avail / C_TAB_MIN_W))
		for i = fitN + 1, n do classic.hiddenTabs[#classic.hiddenTabs + 1] = i end
	end
	local shown = math.max(1, math.min(n, fitN))
	local slot = (n > 0) and math.floor(avail / shown) or 80
	local x = C_PAD
	for i = 1, n do
		local b = tabs[i]
		if i <= fitN then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", classic.strip, "TOPLEFT", x, 0)
			b:SetWidth(slot)
			local rangeW = 0
			if b.psRange and b.Range then rangeW = (b.Range:GetStringWidth() or 0) + 6 end
			local labelW = math.max(20, slot - 9 - 12 - 6 - rangeW - 8)
			b.Label:SetWidth(labelW)
			b:Show()
			x = x + slot
		else
			b:Hide()
		end
	end
	if classic.plus then
		classic.plus:ClearAllPoints()
		classic.plus:SetPoint("LEFT", classic.strip, "TOPLEFT", x + 2, -C_TAB_H / 2)
		classic.plus:Show()
	end
	if classic.more then
		if #classic.hiddenTabs > 0 then
			classic.more:ClearAllPoints()
			classic.more:SetPoint("LEFT", classic.plus, "RIGHT", 2, 0)
			classic.more:Show()
		else
			classic.more:Hide()
		end
	end
end

function classic.paintNav()
	local _, W = UIKit()
	local cnav = classic.nav
	if not cnav then return end
	local E = engine()
	local total = (E and E.GetStepCount and E.GetStepCount()) or 0
	local view = (E and E.GetStepIndex and E.GetStepIndex()) or 0
	local live = (E and E.GetLiveStep and E.GetLiveStep()) or view
	cnav.Count:SetText((view > 0 and total > 0) and (view .. " / " .. total) or "\226\128\148")
	local cw = math.max(48, (cnav.Count:GetStringWidth() or 48) + 8)
	cnav.Prev:ClearAllPoints()
	cnav.Prev:SetPoint("LEFT", cnav, "LEFT", C_PAD, 0)
	cnav.Count:ClearAllPoints()
	cnav.Count:SetPoint("LEFT", cnav.Prev, "RIGHT", 4, 0)
	cnav.Count:SetWidth(cw)
	cnav.Next:ClearAllPoints()
	cnav.Next:SetPoint("LEFT", cnav.Count, "RIGHT", 4, 0)
	cnav.CountHit:ClearAllPoints()
	cnav.CountHit:SetPoint("TOPLEFT", cnav.Count, "TOPLEFT", -4, 8)
	cnav.CountHit:SetPoint("BOTTOMRIGHT", cnav.Count, "BOTTOMRIGHT", 4, -8)
	cnav.Menu:ClearAllPoints()
	cnav.Menu:SetPoint("RIGHT", cnav, "RIGHT", -C_PAD, 0)
	cnav.Report:ClearAllPoints()
	cnav.Report:SetPoint("RIGHT", cnav.Menu, "LEFT", -2, 0)
	cnav.Home:ClearAllPoints()
	cnav.Home:SetPoint("RIGHT", cnav.Report, "LEFT", -2, 0)
	cnav.Skip:ClearAllPoints()
	cnav.Skip:SetPoint("RIGHT", cnav.Home, "LEFT", -6, 0)
	local skipW = 6 + 11 + 4 + (cnav.Skip.Label:GetStringWidth() or 24) + 8
	cnav.Skip:SetWidth(skipW)
	setBtn(cnav.Prev, view > 1)
	setBtn(cnav.Next, total > 0 and view < total)
	setBtn(cnav.Home, live ~= nil)
	local frac = 0
	if live and live > 0 and total > 0 then
		frac = math.max(0, live - 1) / total
	end
	NG.guideProgress = { at = live or view, total = total }
	if classic.foot then
		classic.foot.Pct:SetText(math.floor(frac * 100 + 0.5) .. "%")
		if classic.foot.Line and W and W.SetProgress then
			local lw = math.max(1, (classic.foot:GetWidth() or 200) - C_PAD * 2 - 48)
			classic.foot.Line:SetWidth(lw)
			W.SetProgress(classic.foot.Line, frac, lw, false)
		end
	end
end

function classic.paintStep()
	local Theme, W = UIKit()
	local E = engine()
	local person, goals = classic.person, classic.goals
	if not (person and goals) then return 0 end
	-- Engine has no CurrentStep(); the visible row (with .lines) lives on the
	-- guide view loaded into NG.guide, indexed by GetStepIndex (including peek).
	local steps, current, live = visibleSteps()
	local step = current and steps and steps[current]
	local info = {}
	if E and E.CurrentStepInfo and current and live and current == live then
		info = E.CurrentStepInfo() or {}
	end
	local name = info.npcName
	local zone = mapName(info.map)
	if (not name or name == "") and step then
		local title = plainText(step.title or "")
		if step.icon == "gossip" or title:find("^Talk to ") then
			name = title:gsub("^Talk to ", "")
		end
	end
	if not zone and step and step.zone and step.zone ~= (step.title or "") then
		zone = step.zone
	end
	name = plainText(name)
	if name and name ~= "" then
		person:Show()
		person.Icon:SetTexture(Theme.VerbIcon and Theme.VerbIcon("talk"))
		if W.Color then W.Color(person.Icon, "accent") end
		person.Name:SetText(name)
		person.Name:Show()
		if W.Color then W.Color(person.Name, "npc") end
		person.Name:SetAlpha(1)
		person.Where:SetText(zone or "")
		person.Where:SetShown(zone and zone ~= "")
		local nh = person.Name:GetStringHeight() or 0
		if nh < 8 and Theme.Font then Theme.Font(person.Name, "name"); nh = person.Name:GetStringHeight() or 15 end
		if nh < 8 then nh = 15 end
		local wh = (zone and zone ~= "" and math.max(10, person.Where:GetStringHeight() or 12) + 1) or 0
		person:SetHeight(math.max(28, 4 + nh + wh + 6))
	else
		local title = plainText((step and (step.title or step.text)) or info.title or "")
		if title ~= "" then
			person:Show()
			person.Icon:SetTexture(Theme.VerbIcon and Theme.VerbIcon("goto"))
			if W.Color then W.Color(person.Icon, "accent") end
			person.Name:SetText(title)
			person.Name:Show()
			if W.Color then W.Color(person.Name, "text") end
			person.Name:SetAlpha(1)
			person.Where:SetText(zone or "")
			person.Where:SetShown(zone and zone ~= "")
			local nh = person.Name:GetStringHeight() or 0
			if nh < 8 and Theme.Font then Theme.Font(person.Name, "name"); nh = person.Name:GetStringHeight() or 15 end
			if nh < 8 then nh = 15 end
			local wh = (zone and zone ~= "" and math.max(10, person.Where:GetStringHeight() or 12) + 1) or 0
			person:SetHeight(math.max(28, 4 + nh + wh + 6))
		else
			person:Hide()
			person:SetHeight(0)
		end
	end
	if Theme.KitHeader then Theme.KitHeader(person, person:IsShown() and true or false) end

	local child = goals.Child or (goals.GetScrollChild and goals:GetScrollChild())
	if not child then return 0 end
	local lines = (step and step.lines) or {}
	-- Never leave the body empty when the step itself has a title.
	if #lines == 0 and step and (step.text or step.title) then
		lines = { { text = step.text or step.title, icon = step.icon or "note", done = step.done } }
	end
	local currentSet = false
	local y = 0
	local barPad = (goals.Bar and goals.Bar:IsShown()) and 18 or 0
	local width = math.max(80, (classic.card:GetWidth() or 280) - barPad)
	local shown = 0
	for i, line in ipairs(lines) do
		if not line.header then
			shown = shown + 1
			local r = classic.rows[shown]
			if not r then
				r = makeRow(child)
				classic.rows[shown] = r
			end
			r:Show()
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
			r:SetWidth(width)
			local current = (not currentSet) and (not line.done)
			if current then currentSet = true end
			paintRow(r, line, current)
			if r.Text then
				r.Text:Show()
				r.Text:SetAlpha(line.done and 0.55 or 1)
				local th = r.Text:GetStringHeight() or 0
				if th < 8 and Theme.Font then
					Theme.Font(r.Text, "goal")
					th = r.Text:GetStringHeight() or 14
				end
				if th < 8 then r:SetHeight(math.max(C_ROW_MIN, 18)) end
			end
			y = y + r:GetHeight() + 2
		end
	end
	for i = shown + 1, #classic.rows do classic.rows[i]:Hide() end
	child:SetWidth(width)
	child:SetHeight(math.max(1, y))
	goals:Show()
	child:Show()
	return y
end

function classic.placeBars()
	local Theme = UIKit()
	if not Theme then return end
	readMetrics(Theme)
	local hh = win.psGuideHeadH or 0
	local inset = win.psFrameInset or 0
	local strip, cnav, body, foot = classic.strip, classic.nav, classic.body, classic.foot
	strip:ClearAllPoints()
	strip:SetPoint("TOPLEFT", win, "TOPLEFT", inset, -hh)
	strip:SetPoint("TOPRIGHT", win, "TOPRIGHT", -inset, -hh)
	strip:SetHeight(C_TAB_H)
	cnav:ClearAllPoints()
	cnav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
	cnav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	cnav:SetHeight(C_NAV_H)
	foot:ClearAllPoints()
	foot:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", inset, inset)
	foot:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -inset, inset)
	foot:SetHeight(C_PROG_H)
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT", cnav, "BOTTOMLEFT", 0, 0)
	body:SetPoint("TOPRIGHT", cnav, "BOTTOMRIGHT", 0, 0)
	body:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 0)
	body:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
	classic.card:ClearAllPoints()
	classic.card:SetPoint("TOPLEFT", body, "TOPLEFT", C_PAD, -4)
	classic.card:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -C_PAD, 4)
	classic.person:ClearAllPoints()
	classic.person:SetPoint("TOPLEFT", classic.card, "TOPLEFT", 0, 0)
	classic.person:SetPoint("TOPRIGHT", classic.card, "TOPRIGHT", 0, 0)
	local goals = classic.goals
	goals:ClearAllPoints()
	goals:SetPoint("TOPLEFT", classic.person, "BOTTOMLEFT", 0, -6)
	goals:SetPoint("BOTTOMRIGHT", classic.card, "BOTTOMRIGHT", 0, 0)
	if strip.Rule then
		strip.Rule:ClearAllPoints()
		strip.Rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", C_PAD, 0)
		strip.Rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", -C_PAD, 0)
		strip.Rule:Show()
	end
	if cnav.Rule then
		cnav.Rule:ClearAllPoints()
		cnav.Rule:SetPoint("BOTTOMLEFT", cnav, "BOTTOMLEFT", C_PAD, 0)
		cnav.Rule:SetPoint("BOTTOMRIGHT", cnav, "BOTTOMRIGHT", -C_PAD, 0)
		cnav.Rule:Show()
	end
end

function classic.applyStyle()
	local Theme, W = UIKit()
	if not Theme then return end
	win.psBare = NG:Get("hideBackground") and true or nil
	win.psGuide = true
	win.psHeadInside = true
	win.psTitle = "Nolvus Guides"
	if Theme.Repaint then Theme.Repaint(win) else Theme.Skin(win, "window") end
	hideRemake()
	-- The skin title can sit under the Friends nine-slice cap; lift it and
	-- make sure the font string still has the name and a visible size.
	if win.GetChildren then
		for _, child in ipairs({ win:GetChildren() }) do
			local fs = child and child.Text
			if fs and fs.GetText and (fs:GetText() == (win.psTitle or "Nolvus Guides") or fs:GetText() == "Nolvus Guides") then
				local base = win:GetFrameLevel() or 1
				child:SetFrameLevel(base + 510)
				fs:SetText(win.psTitle or "Nolvus Guides")
				if fs.SetFontObject and GameFontNormal then fs:SetFontObject(GameFontNormal) end
				if Theme.ApplyTextColor then
					local S = Theme.TRACKER_STYLE
					local c = S and S.titleColor or { 1, 0.82, 0 }
					Theme.ApplyTextColor(fs, c[1], c[2], c[3], 1)
				end
				fs:Show()
				child:Show()
				break
			end
		end
	end
	if Theme.KitStrip then Theme.KitStrip(classic.strip, not win.psBare) end
	if Theme.KitHeader then Theme.KitHeader(classic.person, not win.psBare) end
	if classic.goals and classic.goals.Bar and Theme.Skin then Theme.Skin(classic.goals.Bar, "scrollbar") end
	if classic.foot and classic.foot.Line then
		if classic.foot.Line.Track and W and W.Painter then
			W.Painter(classic.foot.Line.Track, function(t)
				local r, g, b, a = Theme.Wash("progress")
				t:SetVertexColor(r, g, b, a)
			end)
		end
		if classic.foot.Line.Fill and W and W.Color then W.Color(classic.foot.Line.Fill, "accent") end
		if classic.foot.Pct and Theme.Font then Theme.Font(classic.foot.Pct, "number") end
		if classic.foot.Pct and W and W.Color then W.Color(classic.foot.Pct, "textDim") end
	end
end

function classic.layout()
	if not classic.active then return end
	local Theme = UIKit()
	if not Theme then return end
	readMetrics(Theme)
	classic.applyStyle()
	local w = math.max(280, tonumber(NG:Get("windowW")) or 360)
	win:SetWidth(w)
	classic.placeBars()
	classic.renderTabs()
	classic.paintNav()
	local rowsH = classic.paintStep() or 0
	local personH = (classic.person:IsShown() and classic.person:GetHeight()) or 0
	local hh = win.psGuideHeadH or 0
	local inset = win.psFrameInset or 0
	local h = hh + C_TAB_H + C_NAV_H + 4 + personH + 6 + rowsH + 8 + C_PROG_H + inset
	h = math.max(h, ((Theme.TRACKER_STYLE and Theme.TRACKER_STYLE.minH) or 34) + 120)
	h = math.min(h, 700)
	win:SetSize(w, h)
	classic.placeBars()
	classic.renderTabs()
	classic.paintNav()
	classic.paintStep()
	if NG.PlaceLevelTimer then NG:PlaceLevelTimer() end
end

local function installClassic()
	local Theme, W = UIKit()
	if not (win and Theme and W and Theme.Skin and W.IconButton) then return false end
	readMetrics(Theme)
	win.psGuide = true
	win.psHeadInside = true
	win.psTitle = "Nolvus Guides"
	win.psBare = NG:Get("hideBackground") and true or nil
	Theme.Skin(win, "window")
	hideRemake()

	local function draggable(f)
		f:EnableMouse(true)
		f:SetScript("OnMouseDown", function(_, b) if b == "LeftButton" then startMove() end end)
		f:SetScript("OnMouseUp", function(_, b) if b == "LeftButton" then stopMove() end end)
	end

	local strip = CreateFrame("Frame", nil, win)
	strip:SetHeight(C_TAB_H)
	draggable(strip)
	strip.Rule = W.Divider(strip)
	strip.Rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", C_PAD, 0)
	strip.Rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", -C_PAD, 0)
	classic.strip = strip
	classic.tabs = {}
	classic.plus = W.IconButton(strip, "plus", 22, "Add a guide", function() openGuidePicker() end)
	classic.more = W.IconButton(strip, "chevron-right", 22, "More guides", function()
		if not (W.ShowMenu and classic.hiddenTabs) then return end
		if W.MenuShown and W.MenuShown(classic.more) then return W.HideMenu() end
		local E = engine()
		local tabsList = (E and E.GetTabs and E.GetTabs()) or {}
		local items = {}
		for _, i in ipairs(classic.hiddenTabs) do
			local t = tabsList[i]
			if t then
				local text = t.title or t.guideId or ""
				local rng = levelRange(t.minLevel, t.maxLevel)
				if rng then text = text .. "  " .. rng end
				items[#items + 1] = { text = text, icon = CATEGORY_ICON[t.category or "Leveling"] or "icon-level",
					onClick = function() if E and E.SelectTab then E.SelectTab(i) end end }
			end
		end
		if #items > 0 then W.ShowMenu(classic.more, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 }) end
	end)

	local cnav = CreateFrame("Frame", nil, win)
	cnav:SetHeight(C_NAV_H)
	draggable(cnav)
	cnav.Rule = W.Divider(cnav)
	cnav.Rule:SetPoint("BOTTOMLEFT", cnav, "BOTTOMLEFT", C_PAD, 0)
	cnav.Rule:SetPoint("BOTTOMRIGHT", cnav, "BOTTOMRIGHT", -C_PAD, 0)
	classic.nav = cnav
	cnav.Prev = W.IconButton(cnav, "chevron-left", 24, "Look at the previous step", function() PeekStep(-1) end)
	cnav.Count = W.Text(cnav, "number", "text")
	cnav.Count:SetJustifyH("CENTER")
	cnav.Next = W.IconButton(cnav, "chevron-right", 24, "Look at the next step", function() PeekStep(1) end)
	cnav.CountHit = CreateFrame("Button", nil, cnav)
	cnav.CountHit:SetScript("OnClick", function() showOverview(cnav.CountHit) end)
	cnav.CountHit:SetScript("OnMouseWheel", function(_, delta)
		if IsShiftKeyDown and IsShiftKeyDown() then
			if delta > 0 then PeekStep(-10) else PeekStep(10) end
		else
			if delta > 0 then PeekStep(-1) else PeekStep(1) end
		end
	end)
	cnav.CountHit:EnableMouseWheel(true)
	cnav.CountHit:SetScript("OnEnter", function()
		if W.Tooltip then W.Tooltip(cnav.CountHit, "ANCHOR_TOP", "Jump to a step", { "Click to pick a nearby step.", "Mouse wheel: look ahead or back. Shift jumps 10." }) end
	end)
	cnav.CountHit:SetScript("OnLeave", function() if W.HideTooltip then W.HideTooltip(cnav.CountHit) end end)

	cnav.Skip = CreateFrame("Button", nil, cnav)
	cnav.Skip:SetHeight(24)
	cnav.Skip:SetScript("OnClick", function()
		local E = engine()
		if E and E.Command then E.Command("skip") end
	end)
	cnav.Skip.Icon = cnav.Skip:CreateTexture(nil, "ARTWORK")
	cnav.Skip.Icon:SetSize(11, 11)
	cnav.Skip.Icon:SetPoint("LEFT", cnav.Skip, "LEFT", 6, 0)
	cnav.Skip.Icon:SetTexture(Theme.Media("skip"))
	if W.Color then W.Color(cnav.Skip.Icon, "icon") end
	cnav.Skip.Label = W.Text(cnav.Skip, "small", "text")
	cnav.Skip.Label:SetText("Skip")
	cnav.Skip.Label:SetPoint("LEFT", cnav.Skip.Icon, "RIGHT", 4, 0)
	cnav.Skip:SetScript("OnEnter", function(self)
		if Theme.KitIconButton then Theme.KitIconButton(self) end
		if W.Tooltip then W.Tooltip(self, "ANCHOR_TOP", "Skip this step") end
	end)
	cnav.Skip:SetScript("OnLeave", function(self)
		if W.HideTooltip then W.HideTooltip(self) end
	end)
	if Theme.KitIconButton then Theme.KitIconButton(cnav.Skip) end

	cnav.Home = W.IconButton(cnav, "house", 24, "Return to the current step", function() GoHome() end)
	cnav.Report = W.IconButton(cnav, "flag", 24, "Nearby quests", function() openNearby(cnav.Report) end)
	cnav.Menu = W.IconButton(cnav, "menu", 24, "Menu", function() openHeaderMenu(cnav.Menu) end)

	local body = CreateFrame("Frame", nil, win)
	classic.body = body
	local ccard = CreateFrame("Frame", nil, body)
	ccard:SetPoint("TOPLEFT", body, "TOPLEFT", C_PAD, 0)
	ccard:SetPoint("TOPRIGHT", body, "TOPRIGHT", -C_PAD, 0)
	classic.card = ccard

	local person = CreateFrame("Frame", nil, ccard)
	person:SetPoint("TOPLEFT", ccard, "TOPLEFT", 0, 0)
	person:SetPoint("TOPRIGHT", ccard, "TOPRIGHT", 0, 0)
	person.Icon = person:CreateTexture(nil, "ARTWORK")
	person.Icon:SetSize(C_ICON + 2, C_ICON + 2)
	person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", 0, -2)
	person.Name = W.Text(person, "name", "npc")
	person.Name:SetJustifyH("LEFT")
	person.Name:SetPoint("TOPLEFT", person.Icon, "TOPRIGHT", 8, 2)
	person.Name:SetPoint("RIGHT", person, "RIGHT", 0, 0)
	person.Where = W.Text(person, "small", "textDim")
	person.Where:SetJustifyH("LEFT")
	person.Where:SetPoint("TOPLEFT", person.Name, "BOTTOMLEFT", 0, -1)
	person.Where:SetPoint("RIGHT", person, "RIGHT", 0, 0)
	classic.person = person
	if Theme.KitHeader then Theme.KitHeader(person, true) end

	local goals = W.Scroll(ccard)
	if W.ScrollBarInset then W.ScrollBarInset(goals, 11) end
	classic.goals = goals
	classic.rows = {}

	local foot = CreateFrame("Frame", nil, win)
	foot:SetHeight(C_PROG_H)
	draggable(foot)
	if W.ProgressLine then
		foot.Line = W.ProgressLine(foot, 3)
		foot.Line:SetPoint("LEFT", foot, "LEFT", C_PAD, 0)
	end
	foot.Pct = W.Text(foot, "number", "textDim")
	foot.Pct:SetJustifyH("RIGHT")
	foot.Pct:SetWidth(40)
	foot.Pct:SetPoint("RIGHT", foot, "RIGHT", -C_PAD, 0)
	classic.foot = foot
	if Theme.KitStrip then Theme.KitStrip(strip, true) end

	classic.active = true
	return true
end

NG:AddModule("Window", function()
	win = CreateFrame("Frame", "NolvusGuidesWindow", UIParent)
	win:SetSize(260, 300)
	win:SetClampedToScreen(true)
	win:SetFrameStrata("MEDIUM")
	win:SetResizable(false)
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
	header:SetPoint("TOPLEFT", 1, -1); header:SetPoint("TOPRIGHT", -1, -1)
	header:SetHeight(HEADER_H)
	header.bg = solid(header); header.bg:SetAllPoints()
	-- Round emblem on the header's left edge: our Nolvus N, about 1.5x the old size.
	-- No circular mask, so the letter is not cropped. The title starts clear of it.
	header.emblem = CreateFrame("Frame", nil, header)
	header.emblem:SetSize(47, 47)
	header.emblem:SetPoint("CENTER", header, "LEFT", 0, 4)
	header.emblem:SetFrameLevel((header:GetFrameLevel() or 1) + 8)
	header.disc = header.emblem:CreateTexture(nil, "BACKGROUND")
	header.disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	header.disc:SetSize(36, 36)
	header.disc:SetPoint("CENTER")
	header.icon = header.emblem:CreateTexture(nil, "ARTWORK")
	header.icon:SetTexture("Interface\\AddOns\\NolvusQuests\\Media\\UI\\logo")
	header.icon:SetSize(32, 32)
	header.icon:SetPoint("CENTER", header.emblem, "CENTER", 0, 0)
	header.icon:SetTexCoord(0, 1, 0, 1)
	-- Class badge at the N's bottom-right, a few pixels higher than 3.0.35, no ring.
	header.class = CreateFrame("Frame", nil, header.emblem)
	header.class:SetSize(22, 22)
	header.class:SetPoint("CENTER", header.emblem, "BOTTOMRIGHT", -5, 6)
	header.class:SetFrameLevel((header.emblem:GetFrameLevel() or 1) + 4)
	header.classDisc = header.class:CreateTexture(nil, "BACKGROUND")
	header.classDisc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	header.classDisc:SetAllPoints()
	header.classIcon = header.class:CreateTexture(nil, "ARTWORK")
	header.classIcon:SetAllPoints()
	if header.class.CreateMaskTexture and header.classIcon.AddMaskTexture then
		local m = header.class:CreateMaskTexture()
		m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(header.classIcon)
		header.classIcon:AddMaskTexture(m)
	end
	header.class:Hide()
	header.title = NG:CreateText(header, "OVERLAY", NG:Get("trackerFontSize") + 2)
	header.title:SetPoint("LEFT", header, "LEFT", 8, 0)
	header.title:SetPoint("RIGHT", header, "RIGHT", -8, 0)
	header.title:SetJustifyH("CENTER")
	header.title:SetJustifyV("MIDDLE")
	header.title:SetWordWrap(false)
	header.close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
	header.close:SetSize(22, 22)
	header.close:SetPoint("RIGHT", 1, 0)
	header.close:SetScript("OnClick", function() NG:Set("showWindow", false) end)
	header.close:Hide()
	header.close:EnableMouse(false)
	-- Three-dot menu takes the close button's place (close is on the side tab, on hover).
	menuBtn = CreateFrame("Button", nil, header)
	menuBtn:SetSize(22, 22)
	menuBtn:SetPoint("RIGHT", 1, 0)
	menuBtn:SetFrameLevel((header:GetFrameLevel() or 1) + 6)
	local mt = menuBtn:CreateTexture(nil, "ARTWORK")
	mt:SetTexture(media("menu"))
	mt:SetSize(14, 14)
	mt:SetPoint("CENTER")
	menuBtn.icon = mt
	menuBtn:SetScript("OnClick", function(self) openHeaderMenu(self) end)
	menuBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Menu")
		GameTooltip:Show()
	end)
	menuBtn:SetScript("OnLeave", GameTooltip_Hide)
	menuBtn:RegisterForDrag("LeftButton")
	menuBtn:SetScript("OnDragStart", startMove)
	menuBtn:SetScript("OnDragStop", stopMove)
	menuBtn:Hide()
	if header.emblem then header.emblem:Hide() end

	-- Step nav: < n/N > Skip    house  flag  menu
	nav = CreateFrame("Frame", nil, win)
	nav:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	nav:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	nav:SetHeight(NAV_H)
	nav:EnableMouse(true)
	nav:RegisterForDrag("LeftButton")
	nav:SetScript("OnDragStart", startMove)
	nav:SetScript("OnDragStop", stopMove)
	nav.prev = goldIconButton(nav, "chevron-left", 22, "A look back: nothing is skipped.", function()
		local E = engine()
		if E and E.PeekStep then E.PeekStep(-1) end
	end)
	nav.prev:SetPoint("LEFT", 6, 0)
	nav.countBtn = CreateFrame("Button", nil, nav)
	nav.countBtn:SetSize(64, 22)
	nav.countBtn:SetPoint("LEFT", nav.prev, "RIGHT", 2, 0)
	nav.countBtn:EnableMouse(true)
	nav.countBtn:EnableMouseWheel(true)
	nav.count = NG:CreateText(nav.countBtn, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 1))
	nav.count:SetAllPoints()
	nav.count:SetJustifyH("CENTER")
	nav.countBtn:SetScript("OnClick", function(self) showOverview(self) end)
	nav.countBtn:SetScript("OnMouseWheel", function(_, delta)
		local E = engine()
		if not (E and E.PeekStep) then return end
		local n = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
		E.PeekStep(delta > 0 and -n or n)
	end)
	nav.countBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Click for a step list. Mouse wheel looks ahead or back.")
		GameTooltip:Show()
	end)
	nav.countBtn:SetScript("OnLeave", GameTooltip_Hide)
	nav.next = goldIconButton(nav, "chevron-right", 22, "A look ahead: nothing is skipped.", function()
		local E = engine()
		if E and E.PeekStep then E.PeekStep(1) end
	end)
	nav.next:SetPoint("LEFT", nav.countBtn, "RIGHT", 2, 0)
	nav.skip = CreateFrame("Button", nil, nav)
	nav.skip:SetSize(48, 22)
	nav.skip:SetPoint("LEFT", nav.next, "RIGHT", 6, 0)
	nav.skip.face = nav.skip:CreateTexture(nil, "BACKGROUND")
	nav.skip.face:SetAllPoints()
	nav.skip.face:SetColorTexture(BTN_TOP[1], BTN_TOP[2], BTN_TOP[3], 1)
	nav.skip.edges = {}
	for i = 1, 4 do
		local e = nav.skip:CreateTexture(nil, "BORDER")
		e:SetColorTexture(EDGE_GOLD[1], EDGE_GOLD[2], EDGE_GOLD[3], 1)
		nav.skip.edges[i] = e
	end
	nav.skip.edges[1]:SetPoint("TOPLEFT"); nav.skip.edges[1]:SetPoint("TOPRIGHT"); nav.skip.edges[1]:SetHeight(1)
	nav.skip.edges[2]:SetPoint("BOTTOMLEFT"); nav.skip.edges[2]:SetPoint("BOTTOMRIGHT"); nav.skip.edges[2]:SetHeight(1)
	nav.skip.edges[3]:SetPoint("TOPLEFT"); nav.skip.edges[3]:SetPoint("BOTTOMLEFT"); nav.skip.edges[3]:SetWidth(1)
	nav.skip.edges[4]:SetPoint("TOPRIGHT"); nav.skip.edges[4]:SetPoint("BOTTOMRIGHT"); nav.skip.edges[4]:SetWidth(1)
	nav.skip.Label = NG:CreateText(nav.skip, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 2))
	nav.skip.Label:SetPoint("CENTER")
	NG:SetLabel(nav.skip.Label, "Skip")
	nav.skip.Label:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 1)
	nav.skip:SetScript("OnClick", function()
		local E = engine()
		if E and E.Command then E.Command("skip") end
	end)
	nav.skip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Skip this step")
		GameTooltip:Show()
	end)
	nav.skip:SetScript("OnLeave", GameTooltip_Hide)
	nav.menu = goldIconButton(nav, "menu", 22, "Menu", function(self) openHeaderMenu(self) end)
	nav.menu:SetPoint("RIGHT", -6, 0)
	nav.flag = goldIconButton(nav, "flag", 22, "Nearby services", function(self) openNearby(self) end)
	nav.flag:SetPoint("RIGHT", nav.menu, "LEFT", -4, 0)
	nav.home = goldIconButton(nav, "house", 22, "Back to the current step", function()
		local E = engine()
		if E and E.GoHome then E.GoHome() end
	end)
	nav.home:SetPoint("RIGHT", nav.flag, "LEFT", -4, 0)
	function NG:RefreshNav()
		if classic and classic.active then
			if classic.paintNav then classic.paintNav() end
			return
		end
		if not nav then return end
		local steps, current, live = visibleSteps()
		numberSteps(steps)
		local n = listed or 0
		local at = current or 0
		NG:SetLabel(nav.count, (n > 0 and at > 0) and string.format("%d/%d", at, n) or "--")
		local cw = math.max(40, math.floor((nav.count:GetStringWidth() or 40) + 8))
		nav.countBtn:SetWidth(cw)
		nav.next:ClearAllPoints()
		nav.next:SetPoint("LEFT", nav.countBtn, "RIGHT", 2, 0)
		NG.guideProgress = { at = at, total = n }
		nav.count:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 1)
		if nav.skip.Label then nav.skip.Label:SetTextColor(TITLE_GOLD[1], TITLE_GOLD[2], TITLE_GOLD[3], 1) end
		setIconEnabled(nav.prev, n > 0 and at > 1)
		setIconEnabled(nav.next, n > 0 and at > 0 and at < n)
		setIconEnabled(nav.home, live ~= nil and current ~= live)
		setIconEnabled(nav.skip, n > 0 and live ~= nil)
		setIconEnabled(nav.flag, true)
		setIconEnabled(nav.menu, true)
	end

	-- Header also drags the window.
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", startMove)
	header:SetScript("OnDragStop", stopMove)

	side = CreateFrame("Frame", nil, win)
	side:SetSize(SIDE_W, 30)
	restackSide()
	sideAdd = CreateFrame("Button", nil, side)
	sideAdd:SetSize(SIDE_W, SIDE_ADD_H)
	sideAdd:SetPoint("TOP", 0, 0)
	buildTabArt(sideAdd)
	local at = sideAdd:CreateTexture(nil, "ARTWORK")
	at:SetTexture(media("plus"))
	at:SetSize(12, 12)
	at:SetPoint("CENTER")
	sideAdd.icon = at
	sideAdd:SetScript("OnClick", function(self)
		if self.psFull then return end
		openGuidePicker(true)
	end)
	sideAdd:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.psFull and "Six tabs is the limit" or "Open a guide in a new tab")
		GameTooltip:Show()
	end)
	sideAdd:SetScript("OnLeave", GameTooltip_Hide)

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
	footer.text = NG:CreateText(footer, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 2))
	footer.text:SetPoint("LEFT", footer.cog, "RIGHT", 2, 0)
	footer.text:SetPoint("RIGHT", -20, 0)
	footer.text:SetJustifyH("CENTER")
	footer.text:SetWordWrap(false)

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
	NG:Fill(card.bar, NG:Color("accent"), 0)
	-- Hover the card for the full text of its notes (they show as one short line).
	card:SetScript("OnEnter", function(self)
		local steps, current = visibleSteps()
		local st = steps[current]
		if not (st and st.lines and NG:Get("stepTooltips")) then return end
		local any
		for _, line in ipairs(st.lines) do
			if line.collapsed then
				if not any then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(st.title or "Step"); any = true end
				GameTooltip:AddLine(line.text or "", 1, 0.82, 0, true)
			end
		end
		if any then GameTooltip:Show() end
	end)
	card:SetScript("OnLeave", GameTooltip_Hide)
	card.check = CreateFrame("CheckButton", nil, card, "UICheckButtonTemplate")
	card.check:SetSize(20, 20)
	card.check:SetPoint("TOPLEFT", 4, -(TAB_H - 2))
	card.check:SetScript("OnClick", function(self)
		local steps, current = visibleSteps()
		local s = steps[current]
		if s then
			s.done = self:GetChecked() and true or false
			if NG.guide and not NG:Get("preview") and NG.guide.onCheck then NG.guide.onCheck(current, s.done) end
			NG:RefreshWindow()
		end
	end)
	card.text = NG:CreateText(card, "OVERLAY", NG:Get("trackerFontSize") + 1)
	card.text:SetJustifyH("LEFT")
	card.text:SetJustifyV("TOP")
	card.text:SetWordWrap(true)
	-- Put the step's text on a scroll child so a tall step is clipped to the
	-- card viewport (which stops above the footer) instead of drawing over it.
	card.scroll = CreateFrame("ScrollFrame", "NolvusGuidesCardScroll", card, "UIPanelScrollFrameTemplate")
	card.scroll:SetPoint("TOPLEFT", 0, 0)
	card.scroll:SetPoint("BOTTOMRIGHT", 0, 0)
	card.body = CreateFrame("Frame", nil, card.scroll)
	card.body:SetSize(1, 1)
	card.body.title = card.title
	card.title:SetParent(card.body)
	card.body.lines = card.lines
	card.body.text = card.text
	card.text:SetParent(card.body)
	card.text:SetPoint("TOPLEFT", card.body, "TOPLEFT", 26, -7)
	card.text:SetPoint("RIGHT", card.body, "RIGHT", -8, 0)
	card.scroll:SetScrollChild(card.body)
	if card.scroll.EnableMouseWheel then card.scroll:EnableMouseWheel(true) end
	if card.SetClipsChildren then card:SetClipsChildren(true) end
	card.check:SetFrameLevel((card:GetFrameLevel() or 1) + 5)
	-- The card drags the window, like the header.
	card:EnableMouse(true)
	card:RegisterForDrag("LeftButton")
	card:SetScript("OnDragStart", startMove)
	card:SetScript("OnDragStop", stopMove)
	-- The "Step N" tab on the card's top edge.
	card.tab = CreateFrame("Frame", nil, card)
	card.tab:SetPoint("TOPLEFT", card, "TOPLEFT", 6, -2)
	card.tab:SetSize(50, TAB_H - 4)
	card.tab:SetFrameLevel((card:GetFrameLevel() or 1) + 6)
	card.tab.bg = solid(card.tab, "BACKGROUND", NG:Color("highlight"))
	card.tab.bg:SetAllPoints()
	card.tab.text = NG:CreateText(card.tab, "OVERLAY", math.max(8, NG:Get("trackerFontSize") - 1))
	card.tab.text:SetPoint("CENTER", card.tab, "CENTER", 0, 0)
	card.tab:Hide()
	styleScrollBar(card.scroll)
	local csb = scrollBar(card.scroll)
	if csb then csb:Hide() end

	list = CreateFrame("Frame", nil, win)
	if list.SetClipsChildren then list:SetClipsChildren(true) end
	scroll = CreateFrame("ScrollFrame", "NolvusGuidesStepScroll", list, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", 0, 0)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(1, 1)
	scroll:SetScrollChild(content)
	styleScrollBar()
	-- Footer and grip stay above the card and list so a missed clip cannot
	-- paint step text over them; the card height cap is what keeps text out.
	local topLevel = (win:GetFrameLevel() or 1) + 8
	footer:SetFrameLevel(topLevel)
	grip:SetFrameLevel(topLevel + 1)
	footer.cog:SetFrameLevel(topLevel + 2)
	-- Keep the emblem and class badge above the step list so they are not covered.
	if header.emblem then
		header.emblem:SetFrameLevel(topLevel + 3)
		if header.class then header.class:SetFrameLevel(topLevel + 4) end
	end
	restackSide()
	if menuBtn then menuBtn:SetFrameLevel(topLevel + 6) end
	list.empty = NG:CreateText(list, "OVERLAY", NG:Get("trackerFontSize"))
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
			layoutSide()
		end)
	end)

	setPreview(NG:Get("preview"))
	NG:Watch({ "preview" }, function(_, v) setPreview(v); NG:RefreshWindow() end)
	NG:Watch({ "showWindow", "windowHidden", "windowScale", "trackerFontSize", "stepAnchor", "sideTabsFrom", "tabPosition", "showStepList", "hideCompleted",
		"hideBackground", "ui.classAccent", "theme", "font", "customColors", "colorBackground", "colorList", "colorHighlight",
		"colorText", "lockFrames", "suppressed" }, function() NG:RefreshWindow() end)
	NG:Watch({ "position:window" }, function()
		local GF = guideFrame()
		local host = (GF and GF.frame) or win
		if host then
			NG:RestorePosition("window", host, "LEFT", 20, 40, true)
			NG:PinFrame(host)
		end
		NG:RefreshWindow()
	end)
	NG:On("PLAYER_ENTERING_WORLD", function() NG:RefreshWindow() end)
	local GF = guideFrame()
	if GF and GF.frame then
		if win then win:Hide() end
		if side then side:Hide() end
		NG.window = GF.frame
	else
		NG.window = win
		if installClassic then installClassic() end
	end
	NG:RefreshWindow()
end)
