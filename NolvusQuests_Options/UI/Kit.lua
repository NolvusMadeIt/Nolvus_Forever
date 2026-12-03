









local ns = NolvusQuests
local Theme, W = ns.Theme, ns.Widgets
local L = ns.L
local type, pairs, ipairs, floor, max, min = type, pairs, ipairs, math.floor, math.max, math.min

local SHELL = W.SHELL
local P = W.RowParts
local simpleTip, hideTip, hoverTexture = P.simpleTip, P.hideTip, P.hoverTexture
local choicesOf, choiceText, openChoices = P.choicesOf, P.choiceText, P.openChoices
local sliderParts, sliderPaint, roundTo, SLIDER_W = P.sliderParts, P.sliderPaint, P.roundTo, P.SLIDER_W
local textWidth = W.TextWidth













do
	local PIN_H = { toggle = 36, slider = 52, dropdown = 60, font = 60, link = 36 }

	local function pinGet(f)
		local c = f.psSpec
		if c.get then return c.get() end
		return ns.Get(c.key)
	end

	local function pinSet(f, v)
		if not W.Enabled(f) then
			f:Refresh()
			return
		end
		local c = f.psSpec
		if c.set then
			c.set(v)
			f:Refresh()
		else
			ns.Set(c.key, v)
		end
	end




	local function pinChoices(c)
		local list = c.choices
		if type(list) == "function" then
			local ok, got = pcall(list)
			list = ok and got or nil
		end
		local out = {}
		for i, ch in ipairs(type(list) == "table" and list or {}) do
			out[i] = { value = ch.value, text = ch.text or ch.label or tostring(ch.value), font = ch.font, preview = ch.preview, disabled = ch.disabled }
		end
		return out
	end

	local function pinRefresh(f)
		local on = W.Enabled(f)
		f.Label:SetText(f.psLabel or "")
		f.Label:SetAlpha(on and 1 or 0.45)
		local kind = f.psKind
		if kind == "toggle" then
			f.Sw.psDisabledFn = f.psDisabledFn
			f.Sw:Refresh()
		elseif kind == "slider" then
			local v = pinGet(f)
			if type(v) ~= "number" then v = f.psMin end
			f.psRefreshing = true
			f.Slider:SetValue(v)
			f.psRefreshing = false
			local tw = f.Slider:GetWidth()
			if tw and tw > 0 then f.psTrackW = tw end
			W.SkinSlider(f)
			sliderPaint(f, v)
			f.Slider:SetAlpha(on and 1 or 0.45)
			f.Value:SetAlpha(on and 1 or 0.45)
			f.Slider:EnableMouse(on)
		elseif kind == "dropdown" or kind == "font" then
			f.Face.Label:SetText(choiceText(choicesOf(f), pinGet(f)))
			f.Face:SetAlpha(on and 1 or 0.45)
			if on then f.Face:Enable() else f.Face:Disable() end
		end
	end


	local function pinMenu(face)
		if not W.Enabled(face.psRow) then return end
		openChoices(face)
	end

	function W.PinControl(parent, c)
		local kind = c.kind
		if not PIN_H[kind] or not c.key then kind = "link" end
		local f = CreateFrame("Button", nil, parent)
		f.psSpec, f.psKind = c, kind
		f:SetHeight(PIN_H[kind])
		f.Label = W.Text(f, "body", "textDim")
		f.Label:SetJustifyH("LEFT")
		f.Label:SetWordWrap(false)
		f:SetScript("OnClick", function(self) if self.psOnClick then self.psOnClick() end end)
		if kind == "toggle" then
			f.Sw = W.Switch(f, function() return pinGet(f) end, function(v) pinSet(f, v) end)
			f.Sw:SetPoint("RIGHT", f, "RIGHT", 0, 0)
			f.Label:SetPoint("LEFT", f, "LEFT", 0, 0)
			f.Label:SetPoint("RIGHT", f.Sw, "LEFT", -8, 0)
		elseif kind == "slider" then
			f.psMin, f.psMax, f.psStep, f.psFormat = c.min or 0, c.max or 1, c.step or 0.1, c.format
			f.Value = W.Text(f, "number", "textDim")
			f.Value:SetJustifyH("RIGHT")
			f.Value:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -6)
			f.Label:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -6)
			f.Label:SetPoint("RIGHT", f.Value, "LEFT", -8, 0)
			local s = sliderParts(f, f, SLIDER_W)
			s:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 8)
			s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 8)
			s:SetMinMaxValues(f.psMin, f.psMax)
			s:SetValueStep(f.psStep)


			s:SetScript("OnValueChanged", function(_, value, userInput)
				value = roundTo(value, f.psStep)
				if userInput and f.psDragging and not f.psSnapping then
					local v = W.SliderSnap(f, value)
					if v ~= value then
						value = v
						f.psSnapping = true
						s:SetValue(v)
						f.psSnapping = false
					end
				end
				sliderPaint(f, value)
				if not userInput or f.psRefreshing then return end
				if pinGet(f) == value then return end
				if c.release then
					if W.Enabled(f) then f.psPending = value else f:Refresh() end
				elseif f.psDragging and W.Enabled(f) and not c.set then

					f.psLive = true
					ns.Live(pinSet, f, value)
				else
					pinSet(f, value)
				end
			end)
			local function dragEnd()
				f.psDragging = nil
				if f.psLive then
					f.psLive = nil
					ns.SettleLive()
				end
			end
			s:HookScript("OnMouseDown", function() f.psDragging = true end)
			s:HookScript("OnHide", dragEnd)
			s:SetScript("OnMouseUp", function()
				dragEnd()
				if f.psPending ~= nil then
					local v = f.psPending
					f.psPending = nil
					pinSet(f, v)
				end
			end)
			s:SetScript("OnMouseWheel", function(_, delta)
				local v = pinGet(f)
				if type(v) ~= "number" then v = f.psMin end
				pinSet(f, min(f.psMax, max(f.psMin, roundTo(v + delta * f.psStep, f.psStep))))
			end)
		elseif kind == "dropdown" or kind == "font" then
			f.Label:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -6)
			f.Label:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -6)
			local face = CreateFrame("Button", nil, f)
			face:SetHeight(28)
			face:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 4)
			face:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 4)
			face.Label = W.Text(face, "label", "text")
			face.Label:SetJustifyH("LEFT")
			face.Label:SetWordWrap(false)
			face.Label:SetPoint("LEFT", face, "LEFT", 10, 0)
			face.Label:SetPoint("RIGHT", face, "RIGHT", -26, 0)
			face.Arrow = face:CreateTexture(nil, "ARTWORK")
			face.Arrow:SetTexture(Theme.Media("chevron-down"))
			face.Arrow:SetSize(12, 12)
			face.Arrow:SetPoint("RIGHT", face, "RIGHT", -9, 0)
			W.Color(face.Arrow, "textDim")
			Theme.Skin(face, "dropdown")
			face.psRow = f
			face:SetScript("OnClick", pinMenu)
			f.Face = face
			f.psFaces = kind == "font" or nil
			f.psChoices = function() return pinChoices(c) end
			f.psGet = function() return pinGet(f) end
			f.psSet = function(v) pinSet(f, v) end
		else
			f.Label:SetPoint("LEFT", f, "LEFT", 0, 0)
			f.Label:SetPoint("RIGHT", f, "RIGHT", 0, 0)
		end
		f.psLabel = type(c.label) == "function" and c.label() or c.label
		f.Refresh = pinRefresh
		if kind == "link" then
			pinRefresh(f)
			return f
		end
		return W.Bind(f, c.key)
	end
end





do
	local flyout
	local FLY_ROW, FLY_PAD, FLY_MIN = 28, 6, 160
	local function flyHeld(fly)
		local a = fly.psAnchor
		return (fly.IsMouseOver and fly:IsMouseOver() == true) or (a and a.IsMouseOver and a:IsMouseOver() == true)
	end

	function W.ShellFlyout(anchor, items, onSelect)
		if not flyout then
			flyout = CreateFrame("Frame", nil, ns.UIParent)
			flyout:SetFrameStrata("DIALOG")
			flyout:SetClampedToScreen(true)
			flyout:EnableMouse(true)
			flyout.psMenu = true
			Theme.Skin(flyout, "panel")
			flyout.rows = {}

			flyout:SetScript("OnUpdate", function(self, elapsed)
				if flyHeld(self) then
					self.psAway = 0
				else
					self.psAway = (self.psAway or 0) + (elapsed or 0)
					if self.psAway > 0.3 then self:Hide() end
				end
			end)
			flyout:Hide()
		end
		local fly = flyout
		fly.psAnchor, fly.psOnSelect, fly.psAway = anchor, onSelect, 0
		local wd, y = FLY_MIN, FLY_PAD
		for i, item in ipairs(items or {}) do
			local b = fly.rows[i]
			if not b then
				b = CreateFrame("Button", nil, fly)
				b:SetHeight(FLY_ROW)
				hoverTexture(b)
				b.Label = W.Text(b, "body", "textDim")
				b.Label:SetJustifyH("LEFT")
				b.Label:SetPoint("LEFT", b, "LEFT", 12, 0)
				b:SetScript("OnClick", function(self)
					fly:Hide()
					if not self.psHeading and fly.psOnSelect then fly.psOnSelect(self.psKey) end
				end)
				fly.rows[i] = b
			end
			b.psKey, b.psHeading = item.key, item.heading and true or false
			b.Label:SetText(item.label or "")
			W.Color(b.Label, item.heading and "textMuted" or "textDim")
			if item.heading then b:Disable() else b:Enable() end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", fly, "TOPLEFT", 0, -y)
			b:SetPoint("TOPRIGHT", fly, "TOPRIGHT", 0, -y)
			b:Show()
			wd = max(wd, math.ceil(textWidth(b.Label)) + 24)
			y = y + FLY_ROW
		end
		for i = #(items or {}) + 1, #fly.rows do fly.rows[i]:Hide() end
		fly:SetSize(wd, y + FLY_PAD)
		fly:ClearAllPoints()
		fly:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, FLY_PAD)
		fly:SetFrameLevel((anchor:GetFrameLevel() or 0) + 20)
		fly:Show()
		return fly
	end


	function W.ShellFlyoutFrame() return flyout end


	function W.ShellFlyoutHide(f)
		if not (flyout and flyout:IsShown()) then return end
		local a = flyout.psAnchor
		if f and a and rawget(a, "psShell") ~= f then return end
		flyout:Hide()
	end
end



do
	local PROFILE = 48




	local function pinOf(f, item)
		f.navPins = rawget(f, "navPins") or {}
		local pc = f.navPins[item.pin]
		if not pc or pc.psSpec ~= item.control then
			if pc then pc:Hide() end
			pc = W.PinControl(f.NavScroll.Child, item.control)
			f.navPins[item.pin] = pc
		end
		return pc
	end
	W.NavParts.pin = {
		reset = function(f) for _, pc in pairs(rawget(f, "navPins") or {}) do pc:Hide() end end,
		height = function(item, f) return pinOf(f, item):GetHeight() end,
		place = function(f, item, y)
			local pc, pad = pinOf(f, item), max(12, SHELL.side - (f.psNavRoom or 0))
			pc:ClearAllPoints()
			pc:SetPoint("TOPLEFT", f.NavScroll.Child, "TOPLEFT", SHELL.side, -y)
			pc:SetPoint("TOPRIGHT", f.NavScroll.Child, "TOPRIGHT", -pad, -y)
			pc.psLabel = item.label or pc.psLabel
			pc.psOnClick = function() if f.psOnNav then f.psOnNav(item.key) end end
			if item.choices and rawget(pc, "Face") then pc.psChoices = item.choices end
			if item.disabled then W.SetDisabledWhen(pc, item.disabled) else pc:Refresh() end
			pc:Show()
		end,
	}




	local function cardOf(f)
		local card = rawget(f, "NavProfile")
		if card then return card end
		card = CreateFrame("Frame", nil, f.NavScroll.Child)
		card:SetHeight(PROFILE)
		card.Icon = W.Tex(card, "ARTWORK", "layers", "textDim")
		card.Icon:SetSize(16, 16)
		card.Icon:SetPoint("LEFT", card, "LEFT", SHELL.side, 0)
		card.Action = W.Button(card, "", function() if f.psOnNav and card.psKey then f.psOnNav(card.psKey) end end, { height = 24, ghost = true })
		card.Action.psTight = true
		card.Action:SetPoint("RIGHT", card, "RIGHT", -SHELL.side + 8, 0)
		card.Caption = W.Text(card, "small", "textMuted")
		card.Caption:SetPoint("BOTTOMLEFT", card.Icon, "RIGHT", 12, 1)
		card.Caption:SetPoint("RIGHT", card.Action, "LEFT", -8, 0)
		card.Name = W.Text(card, "body", "text")
		card.Name:SetPoint("TOPLEFT", card.Icon, "RIGHT", 12, -1)
		card.Name:SetPoint("RIGHT", card.Action, "LEFT", -8, 0)
		f.NavProfile = card
		return card
	end
	W.NavParts.profile = {
		reset = function(f) if rawget(f, "NavProfile") then f.NavProfile:Hide() end end,
		height = function() return PROFILE end,
		place = function(f, item, y)
			local card = cardOf(f)
			card.psKey = item.key
			card.Name:SetText(item.label or tostring(item.profile))
			card.Caption:SetText(item.caption or "")
			W.SetButtonText(card.Action, item.action or "")
			card.Action:SetShown(item.action ~= nil)
			card.Action.psTip = item.tip
			card:ClearAllPoints()
			card:SetPoint("TOPLEFT", f.NavScroll.Child, "TOPLEFT", 0, -y)
			card:SetPoint("TOPRIGHT", f.NavScroll.Child, "TOPRIGHT", 0, -y)
			card:Show()
		end,
	}



	W.NavParts.fill = {
		reset = function() end,
		place = function() end,
		height = function(item, f, items)
			local total = 0
			for _, it in ipairs(items or {}) do
				if it ~= item and not it.fill then total = total + W.NavRowHeight(it, f, items) end
			end
			return max(0, W.ShellNavHeight(f) - total)
		end,
	}







	function W.NavRowAfter(b, item, on)
		local f = b.psShell
		local O = ns.UI and ns.UI.Options
		if not (O and O.Grouped and f == rawget(O, "frame") and O.Grouped.On()) then
			if rawget(b, "Guide") then
				b.Guide:Hide()
				b.Tick:Hide()
			end
			return
		end
		local rail = rawget(f, "psNavRail")
		local sub = item.indent and not rail and true or false
		if sub and not rawget(b, "Guide") then
			b.Guide = W.Divider(b, true)
			b.Tick = W.Tex(b, "ARTWORK", nil, "accent")
			b.Tick:SetSize(2, 16)
		end
		if rawget(b, "Guide") then
			b.Guide:ClearAllPoints()
			b.Guide:SetPoint("TOP", b, "TOPLEFT", SHELL.side + 8, 0)
			b.Guide:SetPoint("BOTTOM", b, "BOTTOMLEFT", SHELL.side + 8, 0)
			b.Guide:SetShown(sub)
			b.Tick:ClearAllPoints()
			b.Tick:SetPoint("CENTER", b, "LEFT", SHELL.side + 8, 0)
			b.Tick:SetShown(sub and on)
		end
		b.psSub = sub
		b.Icon:SetSize(16, 16)
		if item.heading or item.group then return end
		if sub then
			b.Bar:Hide()
			b.Icon:Hide()
			b.Label:ClearAllPoints()
			b.Label:SetPoint("LEFT", b, "LEFT", SHELL.side + 28, 0)
			b.Label:SetPoint("RIGHT", b, "RIGHT", -(b.psRight or 12), 0)
		end
		local empty = item.count == 0
		W.Color(b.Label, (on or item.open) and "text" or (empty and "textMuted" or (item.indent and "textDim" or "navRest")))
		W.Color(b.Icon, (on or item.open) and "accent" or (empty and "textOff" or "textDim"))
		b.Label:SetShown(not rail)
		if rail then
			b.Icon:SetSize(20, 20)
			b.Icon:ClearAllPoints()
			b.Icon:SetPoint("CENTER", b, "LEFT", (f.psSidebar or SHELL.sidebar) / 2, 0)
			b.Count:Hide()
			b.Dot:Hide()
			b.Chevron:Hide()
			b.Changed:ClearAllPoints()
			b.Changed:SetPoint("CENTER", b.Icon, "TOPRIGHT", 2, 0)
			b.Changed:SetShown(item.new == true)
		end
	end


	function W.NavRowEnter(b, f)
		local item = b.psItem
		if not (item and rawget(f, "psNavRail")) then return false end
		if item.flyout then
			W.ShellFlyout(b, item.flyout, f.psOnNav)
		elseif item.label then
			W.Tooltip(b, "ANCHOR_RIGHT", item.label)
		end
		return true
	end






	function W.ShellNavRail(f, on)
		on = on and true or false
		if (rawget(f, "psNavRail") or false) == on then return end
		f.psNavRail = on or nil
		f.psSidebarFull = rawget(f, "psSidebarFull") or f.psSidebar or SHELL.sidebar
		local wd = on and (SHELL.side * 2 + 24) or f.psSidebarFull
		f.psSidebar = wd
		f.Sidebar:SetWidth(wd)
		f.NavScroll.Child:SetWidth(wd - 1)
		f.psNavRoom = nil
		f.Wordmark:SetShown(not on)
		f.Tagline:SetShown(not on)
		f.Status:SetShown(not on)


		local glow = rawget(f.Emblem, "Glow")
		if glow then
			glow.psFull = glow.psFull or glow:GetWidth()
			local gs = on and min(wd, glow.psFull) or glow.psFull
			glow:SetSize(gs, gs)
		end
		if not rawget(f, "Rail") then
			f.Emblem:ClearAllPoints()
			if on then
				f.Emblem:SetPoint("TOP", f.Sidebar, "TOP", 0, -(47 - f.Emblem:GetHeight() / 2))
			else
				f.Emblem:SetPoint("TOPLEFT", f.Sidebar, "TOPLEFT", SHELL.side - 6, -(47 - f.Emblem:GetHeight() / 2))
			end
		end
		if on then f.Stage:Hide() else W.ShellStatus(f) end
		W.ShellLayout(f)
	end
end

do






	local FOLDER = { TOP = 8, RISE = 4, GAP = 6, PAD = 14, ICON = 14, ICON_GAP = 8, DOT = 7, DOT_GAP = 6, END = 8 }


	local function placeFolderTab(b)
		local compact = b.psCompact
		b.Icon:ClearAllPoints()
		b.Icon:SetPoint("LEFT", b, "LEFT", FOLDER.PAD, 0)
		b.Label:ClearAllPoints()
		b.Label:SetPoint("LEFT", b.Icon, "RIGHT", FOLDER.ICON_GAP, 0)
		b.Label:SetShown(not compact)
		local x = FOLDER.PAD + FOLDER.ICON
		if not compact then x = x + FOLDER.ICON_GAP + b.Label:GetStringWidth() end
		b.Dot:ClearAllPoints()
		if b.psDot then
			b.Dot:SetPoint("LEFT", b, "LEFT", x + FOLDER.DOT_GAP, 0)
			x = x + FOLDER.DOT_GAP + FOLDER.DOT
		end
		return floor(x + FOLDER.PAD + 0.5)
	end

	local function paintFolderTab(b)
		local on = b.psOn
		b.Ground:SetShown(not on)
		b.Under:SetShown(not on)
		W.Color(b.Label, on and "text" or "textDim")
		W.Color(b.Icon, on and "accent" or "textDim")
		b.Dot:SetTexture(Theme.Media(b.psDot == "hollow" and "ring" or "circle"))
		b.Dot:SetShown(b.psDot ~= nil)
	end

	local function folderTab(f, i)
		local b = f.buttons[i]
		if b then return b end
		b = CreateFrame("Button", nil, f)
		b.Ground = W.Tex(b, "BACKGROUND")
		b.Ground:SetAllPoints(b)
		W.Color(b.Ground, "shade", 0.22)
		b.Top = W.Divider(b)
		b.Top:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.Top:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
		b.Left = W.Divider(b, true)
		b.Left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.Left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		b.Right = W.Divider(b, true)
		b.Right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
		b.Right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)

		b.Under = W.Divider(b)
		b.Under:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		b.Under:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)

		b.Gap = W.Divider(f)
		b.Icon = W.Tex(b, "ARTWORK", "gear", "textDim")
		b.Icon:SetSize(FOLDER.ICON, FOLDER.ICON)
		b.Label = W.Text(b, "label", "textDim")
		b.Dot = W.Tex(b, "ARTWORK", "circle", "accent")
		b.Dot:SetSize(FOLDER.DOT, FOLDER.DOT)



		W.Hover(b)
		b:SetScript("OnClick", function(self)
			W.HideTooltip(self)
			if f.psOnSelect then f.psOnSelect(self.psKey) end
		end)
		b:SetScript("OnEnter", function(self)
			if not self.psOn then W.Color(self.Label, "text") end
			if f.compact or self.Label:IsTruncated() then W.Tooltip(self, "ANCHOR_BOTTOM", self.psTip) end
		end)
		b:SetScript("OnLeave", function(self)
			if not self.psOn then W.Color(self.Label, "textDim") end
			W.HideTooltip(self)
		end)
		f.buttons[i] = b
		return b
	end







	function W.FolderTabs(parent, tabs, opts)
		local f = CreateFrame("Frame", nil, parent)
		f:SetAllPoints(parent)
		f.buttons = {}
		f.Lead = W.Divider(f)
		f.Tail = W.Divider(f)
		local rule = rawget(parent, "Rule")
		f:SetScript("OnShow", function(self) if rule and self.psOwnRule then rule:Hide() end end)
		f:SetScript("OnHide", function() if rule then rule:Show() end end)
		function f:Set(list, active, o)
			if o then self.psOpts = o end
			o = self.psOpts or {}
			if active == nil then active = o.active end
			o.active = active
			self.psOnSelect = o.onSelect
			self.psList = list
			local n = list and #list or 0
			if n == 1 then n = 0 end
			local x0 = SHELL.pad
			local room = (o.width or parent:GetWidth() or 0) - x0 - (o.rightWidth or 0) - FOLDER.END
			local rest = SHELL.tabs - FOLDER.TOP
			local widths, total = {}, 0
			for i = 1, n do
				local t, b = list[i], folderTab(self, i)
				b.psKey, b.psTip, b.psIcon, b.psDot = t.key, t.label, t.icon or "gear", t.dot
				b.psOn = t.key == active
				b.Label:SetText(t.label)
				b.Icon:SetTexture(Theme.Media(b.psIcon))
				b.psCompact = false
				widths[i] = placeFolderTab(b)
				total = total + widths[i] + (i > 1 and FOLDER.GAP or 0)
			end
			self.compact = n > 0 and total > room
			local x, prev = x0, nil
			for i = 1, n do
				local b = self.buttons[i]
				b.psCompact = self.compact
				b:SetSize(placeFolderTab(b), b.psOn and rest + FOLDER.RISE or rest)
				b:ClearAllPoints()
				b:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, 0)
				paintFolderTab(b)
				b.Gap:ClearAllPoints()
				if prev then
					b.Gap:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", 0, 0)
					b.Gap:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", 0, 0)
				end
				b.Gap:SetShown(prev ~= nil)
				b:Show()
				x = x + b:GetWidth() + FOLDER.GAP
				prev = b
			end
			for i = n + 1, #self.buttons do
				self.buttons[i]:Hide()
				self.buttons[i].Gap:Hide()
			end


			self.psOwnRule = n > 0
			self.Lead:ClearAllPoints()
			self.Tail:ClearAllPoints()
			if n > 0 then
				self.Lead:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, 0)
				self.Lead:SetPoint("BOTTOMRIGHT", self.buttons[1], "BOTTOMLEFT", 0, 0)
				self.Tail:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", 0, 0)
				self.Tail:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
			end
			self.Lead:SetShown(n > 0)
			self.Tail:SetShown(n > 0)
			if rule then rule:SetShown(not (self:IsShown() and n > 0)) end
			return self
		end
		return f:Set(tabs, (opts or {}).active, opts or {})
	end
end










do







	local LEGEND = { H = 30, INSET = 18, PAD = 10, GAP = 12, EDGE = 2, ROOM = 12 }
	local PILL = { W = 64, H = 26, KNOB = 20, IN = 3 }
	W.LEGEND = LEGEND



	local function capsule(f, layer, sub, inset, h)
		local d = h - 2 * inset
		local l = W.Tex(f, layer, "circle", nil, sub)
		l:SetSize(d / 2, d)
		l:SetPoint("LEFT", f, "LEFT", inset, 0)
		l:SetTexCoord(0, 0.5, 0, 1)
		local r = W.Tex(f, layer, "circle", nil, sub)
		r:SetSize(d / 2, d)
		r:SetPoint("RIGHT", f, "RIGHT", -inset, 0)
		r:SetTexCoord(0.5, 1, 0, 1)
		local m = W.Tex(f, layer, nil, nil, sub)
		m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
		m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
		return { l, m, r }
	end
	local function tint(parts, c)
		for _, t in ipairs(parts) do t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
	end

	local function pillValue(self) return self.psGet() and true or false end




	local function pillRefresh(self)
		local on, enabled = pillValue(self), W.Enabled(self)
		local tone = Theme.SwitchColors(on, self.psHover and enabled or false, enabled)
		tint(self.Edge, tone.edge)
		tint(self.Fill, tone.track)
		local k = tone.knob
		self.Knob:SetVertexColor(k[1], k[2], k[3], k[4] or 1)
		self.Text:SetTextColor(k[1], k[2], k[3], k[4] or 1)
		self.Knob:ClearAllPoints()
		self.Text:ClearAllPoints()
		local room = PILL.W - PILL.KNOB - 2 * PILL.IN
		if on then
			self.Knob:SetPoint("RIGHT", self, "RIGHT", -PILL.IN, 0)
			self.Text:SetPoint("CENTER", self, "LEFT", PILL.IN + room / 2, 0)
		else
			self.Knob:SetPoint("LEFT", self, "LEFT", PILL.IN, 0)
			self.Text:SetPoint("CENTER", self, "RIGHT", -(PILL.IN + room / 2), 0)
		end
		self.Text:SetText(on and L["ON"] or L["OFF"])
		self.psOn = on
		self.checked = on
	end




	function W.PillSwitch(parent, get, set, tip)
		local b = CreateFrame("Button", nil, parent)
		b:SetSize(PILL.W, PILL.H)
		b.Edge = capsule(b, "BACKGROUND", 1, 0, PILL.H)
		b.Fill = capsule(b, "BACKGROUND", 2, 1, PILL.H)
		b.Knob = W.Tex(b, "ARTWORK", "circle")
		b.Knob:SetSize(PILL.KNOB, PILL.KNOB)
		b.Text = W.Text(b, "label", "text")
		W.Uncolor(b.Text)
		b.Text:SetJustifyH("CENTER")
		b.psGet, b.psTip, b.psPill = get, tip, true
		b:SetScript("OnClick", function(self)
			if not W.Enabled(self) then return end
			set(not pillValue(self))
			self:Refresh()
		end)
		b:SetScript("OnEnter", function(self)
			self.psHover = true
			pillRefresh(self)
			simpleTip(self)
		end)
		b:SetScript("OnLeave", function(self)
			self.psHover = nil
			pillRefresh(self)
			hideTip(self)
		end)
		b.Refresh = pillRefresh
		return W.Painter(b, pillRefresh)
	end




	local function placeLegend(lg)
		local o = lg.psOpts or {}
		local width = lg:GetWidth()
		lg.Title:SetText(o.title or "")
		lg.TitleGround:SetShown((o.title or "") ~= "")
		local n = o.count or 0
		lg.Count:SetShown(n > 0)
		lg.Reset:SetShown(n > 0 and o.onReset ~= nil)
		if n > 0 then lg.Count:SetText(string.format(L["%d changed"], n)) end
		local x = LEGEND.INSET + LEGEND.PAD
		local placed = false
		local function put(f, w)
			f:ClearAllPoints()
			f:SetPoint("RIGHT", lg, "RIGHT", -x, 0)
			x = x + w + LEGEND.GAP
			placed = true
		end
		if lg.Reset:IsShown() then put(lg.Reset, lg.Reset:GetWidth()) end
		if lg.Count:IsShown() then put(lg.Count, math.ceil(lg.Count:GetStringWidth())) end
		local pill = o.toggle
		lg.Pill = pill
		if pill then
			if pill:GetParent() ~= lg then pill:SetParent(lg) end
			pill:Show()
			put(pill, pill:GetWidth())
		end
		for _, f in ipairs(o.extras or {}) do
			if f:IsShown() then put(f, f:GetWidth()) end
		end
		local right = placed and (x - LEGEND.GAP + LEGEND.PAD - LEGEND.INSET) or 0
		lg.RightGround:ClearAllPoints()
		lg.RightGround:SetPoint("TOPRIGHT", lg, "RIGHT", -LEGEND.INSET, 0)
		lg.RightGround:SetSize(max(1, right), LEGEND.EDGE)
		lg.RightGround:SetShown(placed)

		local room = width - 2 * LEGEND.INSET - 2 * LEGEND.PAD - (placed and (right + LEGEND.GAP) or 0)
		local tw = max(1, min(math.ceil(lg.Title:GetStringWidth()), room))
		lg.Title:SetWidth(tw)
		lg.TitleGround:SetSize(tw + 2 * LEGEND.PAD, LEGEND.EDGE)
		return lg
	end





	function W.LegendHeader(card, opts)
		local lg = CreateFrame("Frame", nil, card)
		lg:SetPoint("TOPLEFT", card, "TOPLEFT", 0, LEGEND.H / 2)
		lg:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, LEGEND.H / 2)
		lg:SetHeight(LEGEND.H)
		lg:SetFrameLevel(card:GetFrameLevel() + 2)


		lg.TitleGround = W.Tex(lg, "BACKGROUND", nil, "panel")
		lg.TitleGround:SetPoint("TOPLEFT", lg, "LEFT", LEGEND.INSET, 0)
		lg.RightGround = W.Tex(lg, "BACKGROUND", nil, "panel")
		lg.Title = W.Text(lg, "heading", "text")
		lg.Title:SetPoint("LEFT", lg, "LEFT", LEGEND.INSET + LEGEND.PAD, 0)
		lg.Count = W.Text(lg, "label", "textMuted")
		lg.Reset = W.Button(lg, L["Reset"], function()
			local o = lg.psOpts
			if o and o.onReset then o.onReset() end
		end, { ghost = true, icon = "reset", height = 22 })
		lg.Reset.psTight = true
		W.SetButtonText(lg.Reset, L["Reset"])

		lg.Reset.psPadSkip = true
		function lg:Set(o)
			self.psOpts = o or {}
			return placeLegend(self)
		end
		return lg:Set(opts)
	end
end






do
	local fitLines, SUBTITLE_H, SUBTITLE_LINES, SEARCH_LEAST = P.fitLines, P.SUBTITLE_H, P.SUBTITLE_LINES, P.SEARCH_LEAST











	local SF = { CRUMB = 16, ROW = 0.6, GAP = 8, SEARCH = 16, DESC = 18, LINE = 16 }

	function SF.place(f, t)
		local head = f.Header
		t:Hide()
		if not rawget(f, "psSFLaid") then
			f.psSFLaid = true
			Theme.Font(f.Title, "small")
			W.Color(f.Title, "textMuted")
			f.Subtitle:SetHeight(SF.LINE)
			f.Subtitle:SetJustifyV("MIDDLE")
			f.Subtitle:SetWordWrap(false)
		end
		Theme.SetFontScale(f.Title, nil)
		local mainW = tonumber(rawget(f, "psMainW")) or head:GetWidth()
		local mid = -floor(SHELL.header * SF.ROW + 0.5)
		local inHeader = f.Close:GetParent() == head
		if inHeader then
			f.Close:ClearAllPoints()
			f.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -12)
		end
		local prev = nil
		local edge = SHELL.pad
		local search = rawget(f, "Search")
		for _, w in ipairs(rawget(f, "psHeadTools") or {}) do
			if w ~= search and w:IsShown() then
				local gap = SF.GAP
				w:ClearAllPoints()
				if prev then
					w:SetPoint("RIGHT", prev, "LEFT", -gap, 0)
					edge = edge + gap
				else
					w:SetPoint("RIGHT", head, "TOPRIGHT", -SHELL.pad, mid)
				end
				edge = edge + w:GetWidth()
				prev = w
			end
		end
		if search and search:IsShown() then
			search:ClearAllPoints()
			if prev then
				search:SetPoint("RIGHT", prev, "LEFT", -SF.SEARCH, 0)
				edge = edge + SF.SEARCH
			else
				search:SetPoint("RIGHT", head, "TOPRIGHT", -SHELL.pad, mid)
			end
			search:SetWidth(max(SEARCH_LEAST, floor(mainW - SHELL.pad - edge)))
		end

		local room = mainW - SHELL.pad - ((inHeader and f.Close:IsShown()) and (12 + f.Close:GetWidth() + 12) or SHELL.pad)
		f.Title:ClearAllPoints()
		f.Title:SetPoint("TOPLEFT", head, "TOPLEFT", SHELL.pad, -SF.CRUMB)
		local tw = min(room, math.ceil(textWidth(f.Title)))
		f.Title:SetWidth(max(1, tw))
		local after, used = f.Title, tw
		local chip = rawget(f, "UndoChip")
		if chip and chip:IsShown() and chip:GetParent() == head then
			after, used = chip, used + 16 + chip:GetWidth()
		end
		f.Subtitle:ClearAllPoints()
		f.Subtitle:SetPoint("LEFT", after, "RIGHT", SF.DESC, 0)
		f.Subtitle:SetWidth(max(1, room - used - SF.DESC))
		fitLines(f.Subtitle, f.psSubtitle or "", 1)
	end



	function SF.back(f)
		local head = f.Header
		f.psSFLaid = nil
		Theme.Font(f.Title, "hero")
		W.Color(f.Title, "text")
		f.Title:ClearAllPoints()
		f.Title:SetWidth(0)
		f.Title:SetPoint("TOPLEFT", head, "TOPLEFT", SHELL.pad, -32)
		f.Title:SetPoint("TOPRIGHT", head, "TOPRIGHT", -(12 + 28 + 12), -32)
		f.Subtitle:ClearAllPoints()
		f.Subtitle:SetPoint("TOPLEFT", f.Title, "BOTTOMLEFT", 0, -8)
		f.Subtitle:SetHeight(SUBTITLE_H)
		f.Subtitle:SetJustifyV("TOP")
		f.Subtitle:SetWordWrap(true)
		f.Subtitle:SetWidth(f.BodyWidth)
		fitLines(f.Subtitle, f.psSubtitle or "", SUBTITLE_LINES)
		if f.Close:GetParent() == head then
			f.Close:ClearAllPoints()
			f.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -12)
		end
	end

	W.SearchFirst = { place = SF.place, back = SF.back }
end



W.HEAD_GLYPH = 16









do



	local ICON_X, TEXT_X, TEXT_BARE, PAD, SLIDER_MENU_W = 11, 33, 13, 4, 232



	local function menuSlider(menu, c, list)
		local pool = rawget(menu, "psSliders")
		if not pool then
			pool = {}
			menu.psSliders = pool
		end
		local f = pool[c.key]
		if not f then
			f = W.PinControl(menu, c)
			f.Glyph = W.Tex(f, "ARTWORK", c.icon or "sliders", "textDim")
			f.Glyph:SetSize(14, 14)
			f.Glyph:SetPoint("LEFT", f.Label, "LEFT", ICON_X - TEXT_X, 0)

			f:SetScript("OnUpdate", function(self)
				if menu.psItems ~= self.psList or not menu:IsShown() then self:Hide() end
			end)
			pool[c.key] = f
		end
		for _, o in pairs(pool) do if o ~= f then o:Hide() end end
		f.psList = list
		local textX = TEXT_BARE
		for _, it in ipairs(list) do if it.icon then textX = TEXT_X end end
		f.Glyph:SetShown(textX == TEXT_X)
		local h = f:GetHeight()
		local function down(r)
			if not r:IsShown() then return end
			local pts = {}
			for i = 1, r:GetNumPoints() do pts[i] = { r:GetPoint(i) } end
			r:ClearAllPoints()
			for _, pt in ipairs(pts) do r:SetPoint(pt[1], pt[2], pt[3], pt[4], (pt[5] or 0) - h) end
		end
		for _, r in ipairs(menu.rows or {}) do down(r) end
		for _, r in ipairs(menu.seps or {}) do down(r) end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", menu, "TOPLEFT", textX, -PAD)
		f:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -10, -PAD)
		menu:SetHeight(menu:GetHeight() + h)
		f:Show()
		f:Refresh()
		return f
	end

	function W.HeaderMenu(parent, items)
		local b = W.IconButton(parent, "menu", 24, L["More"], nil, W.HEAD_GLYPH)
		b:SetScript("OnClick", function(self)
			local list, slider = {}, nil
			for _, it in ipairs((type(items) == "function" and items() or items) or {}) do
				if it.slider then
					slider = it.slider
				else
					list[#list + 1] = { text = it.text, icon = it.icon, disabled = it.disabled, onClick = it.onClick,
						color = it.danger and "danger" or nil }
				end
			end
			local menu = W.ShowMenu(self, list, slider and { minWidth = SLIDER_MENU_W, short = true } or nil)
			if slider and menu then
				self.psSlider = menuSlider(menu, slider, list)
			elseif rawget(menu or {}, "psSliders") then
				for _, o in pairs(menu.psSliders) do o:Hide() end
			end
		end)
		return b
	end
end
