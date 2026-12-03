

local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local UI, Theme, W, L, floor, max, min = ns.UI, ns.Theme, ns.Widgets, ns.L, math.floor, math.max, math.min
	local Engine, T, tabButtons = GF.Engine, GF.Text, GF.tabs


	local F, strip
	local TAB_H, TAB_MAX_W
	GF.Bind(function(p, m)
		F, strip = p.F, p.strip
		TAB_H, TAB_MAX_W = m.TAB_H, m.TAB_MAX_W
	end)
	local compact = GF.Compact





	local SLIM_H = 18
	local slim = compact
	function GF.StripH() return slim() and min(SLIM_H, TAB_H) or TAB_H end







	local function tabsOf(E, counts)
		if not (E and E.GetTabs) then return nil, nil end
		local ok, tabs, active = pcall(E.GetTabs, counts)
		if not ok or type(tabs) ~= "table" then return nil, nil end
		return tabs, active
	end

	local function tabMenu(self)
		local E = Engine()
		local i = self.psIndex
		local tabs = tabsOf(E) or {}
		local vertical = self.psStyle == "strip"
		local items = {

			{ text = L["Choose guide"], icon = "search", onClick = function()
				if E.SelectTab and not self.psActive then E.SelectTab(i) end
				UI.ShowPicker()
			end },
			{ text = L["Close tab"], icon = "close", onClick = function() E.CloseTab(i) end },
			{ text = vertical and L["Move up"] or L["Move left"], icon = vertical and "chevron-up" or "chevron-left", disabled = i <= 1, onClick = function() E.MoveTab(i, i - 1) end },
			{ text = vertical and L["Move down"] or L["Move right"], icon = vertical and "chevron-down" or "chevron-right", disabled = i >= #tabs, onClick = function() E.MoveTab(i, i + 1) end },
		}
		local reopen = GF.ReopenItem()
		if reopen then table.insert(items, 3, reopen) end
		W.ShowMenu(self, items, self.psMenuAt or { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 })
	end



	local function tabClick(self, button)
		local E = Engine()
		if not E then return end
		if button == "RightButton" then return tabMenu(self) end
		if button == "MiddleButton" and E.CloseTab then return E.CloseTab(self.psIndex) end
		if E.SelectTab and not self.psActive then E.SelectTab(self.psIndex) end
	end




	local function tipFitsAbove(owner)
		local top, screenTop = owner:GetTop(), UIParent:GetTop()
		if not (top and screenTop and GameTooltip) then return true end
		return top * owner:GetEffectiveScale() + GameTooltip:GetHeight() * GameTooltip:GetEffectiveScale()
			<= screenTop * UIParent:GetEffectiveScale()
	end
	local function tipAbove(owner, title, lines)
		W.Tooltip(owner, "ANCHOR_TOP", title, lines)
		if not tipFitsAbove(owner) then W.Tooltip(owner, "ANCHOR_BOTTOM", title, lines) end
	end

	local function iconTipAbove(b)
		if b.psTip and not tipFitsAbove(b) then W.Tooltip(b, "ANCHOR_BOTTOM", b.psTip, b.psTipLines) end
	end
	GF.TipAbove, GF.IconTipAbove = tipAbove, iconTipAbove

	local function tabTip(self, anchor)
		local lines = {}
		if self.psMeta and self.psMeta ~= "" then lines[#lines + 1] = self.psMeta end

		if self.psExperimental then lines[#lines + 1] = { L["Experimental"], Theme.Color("experimental") } end
		local t = (tabsOf(Engine(), true) or {})[self.psIndex]
		local total = t and (t.total or t.stepCount)
		if t and t.done and total and total > 0 then lines[#lines + 1] = string.format(L["%d of %d steps done"], t.done, total) end
		lines[#lines + 1] = { L["Right-click for tab options"], Theme.Accent() }
		if (anchor or "ANCHOR_TOP") == "ANCHOR_TOP" then
			tipAbove(self, self.psTitle or "", lines)
		else
			W.Tooltip(self, anchor, self.psTitle or "", lines)
		end
		GF.HoverIn()
	end
	GF.TabMenu, GF.TabClick, GF.TabTip = tabMenu, tabClick, tabTip








	local TAB_TEXT_X = 27
	local TAB_RANGE_GAP = 4
	local TAB_TITLE_MIN = 36
	local TAB_CLOSE_PAD = 20



	local TAB_CLOSE_REST, SLIM_CLOSE_REST = 0.35, 0.55
	local function closeRest()
		local rest = Theme.Metric("guideTabCloseRest", TAB_CLOSE_REST)
		return slim() and max(SLIM_CLOSE_REST, rest) or rest
	end
	GF.TabCloseRest = closeRest
	local function layoutTab(b)


		local room = b:GetWidth() - TAB_TEXT_X - Theme.Metric("guideTabClosePad", TAB_CLOSE_PAD) - Theme.Metric("guideTabInset", 0)
		local rangeW = b.psRange and (floor(b.Range:GetStringWidth() + 1) + TAB_RANGE_GAP) or 0
		local fits = rangeW + min(b.psTitleW, TAB_TITLE_MIN) <= room
		local titleW = max(0, min(b.psTitleW, room - (fits and rangeW or 0)))
		b.Label:SetShown(titleW >= 1)
		if titleW >= 1 then b.Label:SetWidth(titleW) end
		b.Range:SetShown(b.psRange and fits or false)
		b.Range:ClearAllPoints()
		b.Range:SetPoint("LEFT", b.Icon, "RIGHT", 6 + (titleW >= 1 and titleW + TAB_RANGE_GAP or 0), 0)
	end




	local function barsBottom()
		return ns.Get("ui.growUp") and ns.Get("ui.barsBottom") and true or false
	end

	local function tabButton(i)
		local b = tabButtons[i]
		if b then return b end
		b = CreateFrame("Button", nil, strip)
		b:SetHeight(TAB_H)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
		b.Selected = b:CreateTexture(nil, "BACKGROUND")
		b.Selected:SetTexture(Theme.Media("white"))
		b.Selected:SetAllPoints(b)
		W.Painter(b.Selected, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
		W.Hover(b, 0.7)
		b.Bar = b:CreateTexture(nil, "OVERLAY")
		b.Bar:SetTexture(Theme.Media("white"))
		b.Bar:SetHeight(2)
		local edge = barsBottom() and "TOP" or "BOTTOM"
		b.Bar:SetPoint(edge .. "LEFT", b, edge .. "LEFT", 0, 0)
		b.Bar:SetPoint(edge .. "RIGHT", b, edge .. "RIGHT", 0, 0)
		W.Color(b.Bar, "accent")
		b.Icon = b:CreateTexture(nil, "ARTWORK")
		b.Icon:SetSize(12, 12)
		b.Icon:SetPoint("LEFT", b, "LEFT", 9, 0)
		b.Label = GF.SizeAs(T(b, "small", "textDim"), "bar")
		b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 6, 0)
		b.Range = GF.SizeAs(T(b, "small", "textMuted"), "bar")
		b.Close = W.IconButton(b, "close", 16, L["Close tab"], function(self)
			local E = Engine()
			if E and E.CloseTab then E.CloseTab(self:GetParent().psIndex) end
		end, 9)
		b.Close:SetPoint("RIGHT", b, "RIGHT", -3, 0)

		b.Close.psTabClose = true
		Theme.KitIconButton(b.Close)
		b.Close:SetAlpha(closeRest())
		b.Close.psOnEnter = function(c) c:SetAlpha(1); iconTipAbove(c) end
		b.Close.psOnLeave = function(c) if not c:GetParent():IsMouseOver() then c:SetAlpha(closeRest()) end end

		b.psParts = { selected = b.Selected, bar = b.Bar, label = b.Label, range = b.Range, icon = b.Icon, close = b.Close }
		b:SetScript("OnClick", tabClick)
		b:SetScript("OnEnter", function(self)
			self.Close:SetAlpha(1)
			tabTip(self, "ANCHOR_TOP")
		end)
		b:SetScript("OnLeave", function(self)
			if not self.Close:IsMouseOver() then self.Close:SetAlpha(closeRest()) end
			W.HideTooltip(self)
		end)
		tabButtons[i] = b
		return b
	end




	local function tabIcon(t, guide)
		local own = UI.GuideGlyph and UI.GuideGlyph(t.guideId)
		if own then return own end
		guide = guide or (ns.Guides and ns.Guides.Get and ns.Guides.Get(t.guideId)) or nil
		return UI.ProfessionGlyph(guide) or UI.CategoryIcon(guide or t.category, true)
	end



	function GF.TabFacts(b, t)
		b.psTitle = t.title or t.guideId


		local G = ns.Guides
		local guide = G and G.Get and G.Get(t.guideId) or (t.minLevel and t) or nil
		b.psMeta = guide and UI.GuideMeta(guide) or nil
		b.psExperimental = G and G.IsExperimental and G.IsExperimental(guide) or nil
		local lv = guide and UI.GuideRange(guide)
		b.psRange = lv and ("(" .. lv .. ")") or nil
		b.psIcon = tabIcon(t, guide)
	end


	function GF.PaintTabIcon(t, b, active)
		t:SetTexture(Theme.Media(b.psIcon))
		W.Color(t, active and "accent" or "textMuted")
	end



	function GF.RenderTabs()
		if not F then return end
		local tabs, active = tabsOf(Engine())
		local n = tabs and #tabs or 0
		strip.psCount = n


		local thin = slim()
		local tabH = GF.StripH()
		local addW = thin and tabH or 24
		local avail = F:GetWidth() - 2 - addW - (thin and 4 or 6)

		local share = n > 0 and floor(avail / n) or 0
		local activeW, otherW = share, share
		if n >= 2 and active then
			activeW = min(TAB_MAX_W, max(share, floor(avail * (n == 2 and 0.55 or 0.42))))
			otherW = floor((avail - activeW) / (n - 1))
		end
		activeW, otherW = min(TAB_MAX_W, activeW), min(TAB_MAX_W, otherW)
		local x = 1
		for i = 1, n do
			local t = tabs[i]
			local b = tabButton(i)
			b.psIndex = i
			b.psActive = i == active
			GF.TabFacts(b, t)

			if thin then b.psRange = nil end
			b.Label:SetText(b.psTitle)
			b.Label:SetWidth(0)
			b.psTitleW = floor(b.Label:GetStringWidth() + 1)
			b:SetHeight(tabH)
			b.Range:SetText(b.psRange or "")
			W.Color(b.Label, b.psActive and "text" or "textMuted")
			W.Color(b.Range, b.psActive and "textDim" or "textMuted")
			GF.PaintTabIcon(b.Icon, b, b.psActive)
			b.Selected:SetShown(b.psActive and not GF.Transparent())
			b.Bar:SetShown(b.psActive)
			GF.PaintTab(b)
			local w = b.psActive and activeW or otherW


			if n == 1 then
				local need = TAB_TEXT_X + b.psTitleW + (b.psRange and floor(b.Range:GetStringWidth() + 1) + TAB_RANGE_GAP or 0)
					+ Theme.Metric("guideTabClosePad", TAB_CLOSE_PAD) + Theme.Metric("guideTabInset", 0)
				w = min(avail, max(w, need))
			end
			b:SetWidth(w)
			layoutTab(b)
			b:ClearAllPoints()
			b:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", x, 0)
			x = x + w
			b:Show()
		end
		for i = n + 1, #tabButtons do tabButtons[i]:Hide() end
		strip.Add:ClearAllPoints()
		strip.Add:SetSize(addW, addW)
		if thin then
			strip.Add:SetPoint("RIGHT", strip, "BOTTOMRIGHT", -3, tabH / 2)
		else
			strip.Add:SetPoint("LEFT", strip, "BOTTOMLEFT", x + 2, tabH / 2)
		end
		local full = n >= 6
		W.SetIconState(strip.Add, false, not full)
		strip.Add.psTip = full and L["Six tabs is the limit"] or L["Open a guide in a new tab"]
	end



	function GF.TabListItems()
		local E = Engine()
		local tabs, active = tabsOf(E)
		local items, G = {}, ns.Guides
		for i, t in ipairs(tabs or {}) do
			local guide = G and G.Get and G.Get(t.guideId) or (t.minLevel and t) or nil
			local lv = guide and UI.GuideRange(guide)
			local text = (t.title or t.guideId) .. (lv and ("  |c" .. Theme.Hex("textMuted") .. "(" .. lv .. ")|r") or "")
			items[#items + 1] = { text = text, icon = tabIcon(t, guide), checked = i == active,
				onClick = function() if E.SelectTab and i ~= active then E.SelectTab(i) end end }
		end
		items[#items + 1] = { separator = true }
		local n = tabs and #tabs or 0
		items[#items + 1] = { text = L["Open in new tab"], icon = "plus", disabled = not (E and E.OpenTab) or n >= (E.MAX_TABS or 6),
			onClick = function() UI.ShowPicker({ newTab = true }) end }
		local reopen = GF.ReopenItem and GF.ReopenItem()
		if reopen then items[#items + 1] = reopen end
		return items
	end

	function GF.TabsOf(E) return tabsOf(E) end

	GF.BarsBottom = barsBottom
end)
