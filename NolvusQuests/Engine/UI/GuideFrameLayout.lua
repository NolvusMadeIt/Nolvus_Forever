


local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local UI, Theme, W, Anim, floor, max, min = ns.UI, ns.Theme, ns.Widgets, ns.Anim, math.floor, math.max, math.min
	local Engine, compact, CARD, area, fit = GF.Engine, GF.Compact, GF.CARD, GF.area, GF.fit
	local twoLines, contentHeight, fitGoals, sizeWindow, measureRow = GF.TwoLines, GF.ContentHeight, GF.FitGoals, GF.SizeWindow, GF.MeasureRow
	local upcomingOpen, upRows, alongRows, tabButtons, bannerNotice = GF.UpcomingOpen, GF.upRows, GF.alongRows, GF.tabs, GF.BannerNotice
	local barsBottom = GF.BarsBottom


	local F, strip, nav, body, card, person, after, along, upnext, empty
	local band, banner, foot, goals
	local PAD, TAB_H, NAV_H, PROG_H, ICON, TEXT_X, UP_ROW, UP_TOGGLE, PICTURE_MAX_H, PICTURE_ASPECT
	GF.Bind(function(p, m)
		F, strip, nav, body, card, person, after, along = p.F, p.strip, p.nav, p.body, p.card, p.person, p.after, p.along
		upnext, empty, band, banner, foot, goals = p.upnext, p.empty, p.band, p.banner, p.foot, p.goals
		PAD, TAB_H, NAV_H, PROG_H, ICON, TEXT_X, UP_ROW, UP_TOGGLE = m.PAD, m.TAB_H, m.NAV_H, m.PROG_H, m.ICON, m.TEXT_X, m.UP_ROW, m.UP_TOGGLE
		PICTURE_MAX_H, PICTURE_ASPECT = m.PICTURE_MAX_H, m.PICTURE_ASPECT
	end)











	local function stripShown()
		if not (strip.psHasTabs and GF.On("tabs")) then return false end
		local style = GF.TabStyle()
		if compact() then return style == nil and (strip.psTabN or 0) >= 2 end
		return style == "underline"
	end






	local function claimed(name, frame, width, h)
		local home = frame.psHome
		if not home then
			home = frame:GetParent()
			frame.psHome = home
		end
		local ran, mine = GF.HookValue("guidePlace", name, frame, width, h)
		if ran and mine == true then return true end
		if frame:GetParent() ~= home then frame:SetParent(home) end
		return false
	end
	GF.Claimed = claimed



	local CAUTION = { Careful = true, Vorsicht = true, Cuidado = true, Attention = true, Prudence = true,
		["Осторожно"] = true, ["주의"] = true, ["注意"] = true, ["小心"] = true }
	local function caution(line)
		local ascii, wide = line:match("^%s*(.-)%s*:"), line:match("^%s*(.-)：")
		return (ascii ~= nil and CAUTION[ascii] == true) or (wide ~= nil and CAUTION[wide] == true)
	end


	local fold = {}
	local function foldNote(note)
		local n = 0
		for line in (note .. "\n"):gmatch("([^\n]*)\n") do
			if n == 0 or caution(line) then
				n = n + 1
				fold[n] = line
			end
		end
		for i = #fold, n + 1, -1 do fold[i] = nil end
		return table.concat(fold, "\n"), n
	end




	local TIP_IN = 16
	local function layoutCard(width)
		local tipOpen = GF.TipOpen()
		local y = 0
		local cw = width - PAD * 2


		local CC = GF.live and UI.ClassCard or nil
		if CC then
			y = CC.Layout(width)

			local f = CC.Frame and CC.Frame()
			if y > 0 and f and claimed("classCard", f, width, y) then y = 0 end
		end


		local OT = GF.live and UI.OtherTabCard or nil
		if OT then
			local oh = OT.Layout(width, 0)

			local OF = OT.Frame and OT.Frame()
			if oh > 0 and OF and claimed("otherTab", OF, width, OF:GetHeight()) then oh = 0 end
			if oh > 0 then
				local CF = CC and CC.Frame and CC.Frame()
				if y > 0 and CF and CF:GetParent() == card then
					local p, rel, rp, x, cy = CF:GetPoint(1)
					CF:SetPoint(p, rel, rp, x, (cy or 0) - oh)
				end
				y = y + oh
			end
		end


		local headTop = GF.Space("headTop", 0)
		local headY = GF.LayoutRegions(width, y + headTop, true)
		if headY > y + headTop then y = headY end

		local sec = card.Section
		if sec:IsShown() then
			sec:SetWidth(cw)
			sec:ClearAllPoints()
			sec:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -(y + 8))
			y = y + 8 + sec:GetStringHeight()
		end



		local last = card.Last
		if last:IsShown() then
			local n, rowH = last.psCount or 0, GF.Space("lastRow", GF.LookSpace("upRow", UP_ROW))
			last:ClearAllPoints()
			last:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
			last:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
			last:SetHeight(n * rowH)
			for i = 1, n do
				local r = last.Rows[i]
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", last, "TOPLEFT", 0, -(i - 1) * rowH)
				r:SetPoint("TOPRIGHT", last, "TOPRIGHT", 0, -(i - 1) * rowH)
				r:SetHeight(rowH)
				r.Num:ClearAllPoints()
				r.Num:SetPoint("LEFT", r, "TOPLEFT", PAD - 10, -rowH / 2)
				r.Icon:ClearAllPoints()
				r.Icon:SetPoint("LEFT", r, "TOPLEFT", TEXT_X - 2, -rowH / 2)
				r.Text:ClearAllPoints()
				r.Text:SetPoint("LEFT", r, "TOPLEFT", TEXT_X - 2 + 13 + 9, -rowH / 2)
				r.Text:SetWidth(max(40, width - TEXT_X - 14 - PAD))
			end
			y = y + n * rowH
		end

		y = GF.LayoutRegions(width, y)
		if person:IsShown() then
			local nameW = cw - ICON - 10
			person.Name:SetWidth(nameW)
			person.Where:SetWidth(nameW)
			person.Why:SetWidth(nameW)


			local top = GF.Gap("stepSpace", 10)
			person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", TEXT_X, -top)
			person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", PAD - 1, -(top + 1 + floor((GF.Num("titleSize") - 1) * 7 + 0.5)))
			local h = top + person.Name:GetStringHeight()
			local above = person.Where:IsShown() and person.Where or person.Name
			if person.Where:IsShown() then h = h + 3 + person.Where:GetStringHeight() end
			if person.Why:IsShown() then
				person.Why:ClearAllPoints()
				person.Why:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -3)
				h = h + 3 + person.Why:GetStringHeight()
			end
			h = floor(h + GF.Gap("titleSpace", 8) + 0.5)


			local ran, skinH = GF.HookValue("guidePerson", person, cw, h)
			if ran and type(skinH) == "number" and skinH >= 0 then h = floor(skinH + 0.5) end
			person:SetHeight(h)
			person:ClearAllPoints()
			person:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
			person:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
			y = y + h
		end

		goals:ClearAllPoints()
		goals:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
		goals:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
		goals.Child:SetWidth(width)
		local prev = goals.Child
		for i = 1, area.n do
			local f = area.items[i]
			local h
			if f.psLine then
				f.Text:SetWidth(max(40, width - TEXT_X - PAD - 18))
				local inset
				inset, h = twoLines(f.Text, CARD.lineH)
				f.Text:SetPoint("TOPLEFT", f, "TOPLEFT", TEXT_X, -inset)
			else
				h = measureRow(f, width)
			end
			area.h[i] = h
			f:SetHeight(max(0.01, h * (f.psK or 1)))
			f:ClearAllPoints()
			local edge = prev == goals.Child and "TOP" or "BOTTOM"
			f:SetPoint("TOPLEFT", prev, edge .. "LEFT", 0, 0)
			f:SetPoint("TOPRIGHT", prev, edge .. "RIGHT", 0, 0)
			prev = f
		end
		local tip, below = card.Tip, goals
		if tip:IsShown() then

			local open = tipOpen or tip.psLine and true or false

			local tipIn = tip.psLine and TIP_IN or 0
			tip.Text:SetWidth(cw - 18 - tipIn)



			local note = tip.psNote
			local lines = 1
			if note then
				local text
				if open then text = note else text, lines = foldNote(note) end
				tip.Text:SetText(text)
			end
			tip.Text:SetWordWrap(open)
			tip.psOpen = open
			local lh = tip.Text:GetLineHeight()
			local th = open and tip.Text:GetStringHeight()
				or min(tip.Text:GetStringHeight(), lines * lh + (lines - 1) * (tip.Text.GetSpacing and tip.Text:GetSpacing() or 0))


			local pad, gap = GF.Space("tipPad", 6), GF.Space("tipGap", 2)
			tip.Text:SetPoint("TOPLEFT", tip, "TOPLEFT", TEXT_X, -pad)
			tip.Toggle:SetPoint("TOPLEFT", tip, "TOPLEFT", PAD - 2, 3 - pad)
			tip.psGap = gap
			local h = floor(pad + th + pad + 0.5)


			local pic = open and tip.psImage or nil
			if pic then
				local aspect = (pic.w and pic.h) and pic.w / pic.h or PICTURE_ASPECT
				local iw = max(1, width - TEXT_X - PAD - tipIn)
				local ih = iw / aspect
				if ih > PICTURE_MAX_H then ih, iw = PICTURE_MAX_H, PICTURE_MAX_H * aspect end
				iw, ih = floor(iw + 0.5), floor(ih + 0.5)
				tip.Image:SetSize(iw, ih)
				tip.Image:ClearAllPoints()
				tip.Image:SetPoint("TOPLEFT", tip, "TOPLEFT", TEXT_X, -h)
				tip.Image:Show()
				h = h + ih + 6
			else
				tip.Image:Hide()
			end
			tip:SetHeight(h)
			if not claimed("tip", tip, width, h) then
				tip:ClearAllPoints()
				tip:SetPoint("TOPLEFT", goals, "BOTTOMLEFT", tipIn, -gap)
				tip:SetPoint("TOPRIGHT", goals, "BOTTOMRIGHT", 0, -gap)
				y = y + gap + h
				below = tip
			end
		end

		y = GF.LayoutRegionsAfter(width, y, below)
		return y + 6
	end



	local function layoutAfter(width)
		after.Text:SetWidth(width - PAD * 2 - after.Count:GetStringWidth() - 12)
		local _, h = twoLines(after.Text, 28)
		after:SetHeight(h)
		return h
	end

	local layoutUpnext, layoutAlong
	do



		local function placeRow(r, parent, y, width)
			local rowH = parent == upnext and GF.Space("upRow", UP_ROW) or UP_ROW
			if parent == upnext then r.Num:SetPoint("LEFT", r, "TOPLEFT", PAD - 10, -rowH / 2) end
			r.Icon:SetPoint("LEFT", r, "TOPLEFT", TEXT_X - 2, -rowH / 2)
			r.Text:SetWidth(width - TEXT_X - 14 - PAD)
			UI.FitCounts(r.Text)
			local inset, h = twoLines(r.Text, rowH)
			r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", TEXT_X - 2 + 13 + 9, -inset)
			r:SetHeight(h)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
			r:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
			return h
		end

		function layoutUpnext(width)
			upnext.Toggle:ClearAllPoints()
			upnext.Toggle:SetPoint("TOPLEFT", upnext, "TOPLEFT", 0, 0)
			upnext.Toggle:SetPoint("TOPRIGHT", upnext, "TOPRIGHT", 0, 0)


			local head = GF.Shows("upnextHead", true)
			upnext.Toggle:SetShown(head)
			local y = head and -UP_TOGGLE or 0
			if upcomingOpen() or not head then
				for i = 1, #upRows do
					local r = upRows[i]
					if r:IsShown() then y = y - placeRow(r, upnext, y, width) end
				end

				y = y - GF.Space("upnextFoot", 6)
			end
			upnext:SetHeight(-y)
			return -y
		end

		function layoutAlong(width)
			local y = -UP_TOGGLE
			for i = 1, #alongRows do
				local r = alongRows[i]
				if r:IsShown() then y = y - placeRow(r, along, y, width) end
			end
			y = y - 6
			along:SetHeight(-y)
			return -y
		end
	end

	local function layoutEmpty(width)
		local cw = width - PAD * 4
		local y = -26
		empty.Glyph:ClearAllPoints()
		empty.Glyph:SetPoint("TOP", empty, "TOP", 0, y)
		y = y - 36 - 14
		empty.Title:SetWidth(cw)
		empty.Title:ClearAllPoints()
		empty.Title:SetPoint("TOP", empty, "TOP", 0, y)
		y = y - empty.Title:GetStringHeight() - 8
		empty.Text:SetWidth(cw)
		empty.Text:ClearAllPoints()
		empty.Text:SetPoint("TOP", empty, "TOP", 0, y)
		y = y - empty.Text:GetStringHeight() - 18

		local lines = empty.Carried:IsShown() or empty.Stray:IsShown()
		if lines then
			y = y + 10
			if empty.Carried:IsShown() then
				empty.Carried:ClearAllPoints()
				empty.Carried:SetPoint("TOP", empty, "TOP", 0, y)
				y = y - 20 - 2
			end
			if empty.Stray:IsShown() then
				empty.Stray:ClearAllPoints()
				empty.Stray:SetPoint("TOP", empty, "TOP", 0, y)
				y = y - 20 - 2
			end
			y = y - 10
		end

		if empty.LeftOut:IsShown() then
			empty.LeftOut:SetWidth(cw)
			empty.LeftOut:ClearAllPoints()
			empty.LeftOut:SetPoint("TOP", empty, "TOP", 0, y)
			y = y - empty.LeftOut:GetStringHeight() - 18
		end
		local pn = GF.PlayNext
		if pn then
			local h = pn.Layout(width - PAD * 2)
			if h > 0 then
				local c = pn.card()
				c:ClearAllPoints()
				c:SetPoint("TOP", empty, "TOP", 0, y)
				y = y - h - 12
			end
		end
		if empty.Primary:IsShown() then
			empty.Primary:ClearAllPoints()
			empty.Primary:SetPoint("TOP", empty, "TOP", 0, y)
			y = y - empty.Primary:GetHeight() - 8
		end
		if empty.Secondary:IsShown() then
			empty.Secondary:ClearAllPoints()
			empty.Secondary:SetPoint("TOP", empty, "TOP", 0, y)
			y = y - empty.Secondary:GetHeight()
		end
		local skips = pn and pn.skips()
		if skips and skips:IsShown() then
			skips:ClearAllPoints()
			skips:SetPoint("TOP", empty, "TOP", 0, y)
			y = y - 20
		end
		local other = pn and pn.other()
		if other and other:IsShown() then
			other:ClearAllPoints()
			other:SetPoint("TOP", empty, "TOP", 0, y)
			y = y - 20
		end

		local free = rawget(empty, "FreeLink")
		if free and free:IsShown() then
			empty.FreeLink:ClearAllPoints()
			empty.FreeLink:SetPoint("TOP", empty, "TOP", 0, y - 10)
			y = y - 10 - 20
		end
		y = y - 24
		empty:SetHeight(-y)
		return -y
	end



	local function stack(frame, y, h)
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
		frame:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -y)
		if fit.from then
			fit.n = fit.n + 1
			fit.below[fit.n], fit.rel[fit.n] = frame, y - fit.from
		end
		return y + h
	end




	local function place(name, frame, y, h, width, x)
		if claimed(name, frame, width, h) then return y end
		frame.psInset = x
		y = stack(frame, y, h)
		if x and x > 0 then frame:SetPoint("TOPLEFT", body, "TOPLEFT", x, -(y - h)) end
		return y
	end




	local function inset(name)
		local ran, x = GF.HookValue("guideInset", name)
		return (ran and type(x) == "number" and x > 0) and floor(x + 0.5) or 0
	end



	local function screenScale()
		if GF.live then return F:GetEffectiveScale() end
		return (tonumber(ns.Get("ui.scale")) or 1) * UIParent:GetEffectiveScale()
	end

	local roomAbove






	local function capHeight()

		local share = GF.dragShare or tonumber(ns.Get("ui.maxHeight")) or 0.5
		local screen = UIParent:GetHeight() * UIParent:GetEffectiveScale()
		local scale = max(0.01, screenScale())
		local mode = ns.Get("ui.heightMode")
		if GF.live and (mode == "auto" or mode == "fixed") then
			local room = ns.Get("ui.growUp") and roomAbove() or F:GetTop()
			if type(room) == "number" then
				local fits = min(screen / scale, max(room - 24, screen * 0.3 / scale))
				return max(UI.MIN_HEIGHT or 0, mode == "auto" and fits or min(fits, screen * share / scale))
			end
		end
		return max(UI.MIN_HEIGHT or 0, screen * share / scale)
	end
	GF.CapHeight = function() return F and capHeight() or nil end






	local function stackJourney(y, width)
		local JP = UI.JourneyPanel
		if not GF.live then
			if not (JP and JP.Sample) then return y end
			if not GF.journeySample then GF.journeySample = JP.Sample(body) or false end
			local s = GF.journeySample
			if not s then return y end
			if ns.Get("nav.journeySteps") and GF.Shows("journey", not compact()) then
				s.frame:Show()
				return place("journey", s.frame, y, s.Layout(width), width)
			end
			s.frame:Hide()
			return y
		end
		local jf = JP and JP.frame
		if not jf then return y end
		if jf.psHas and GF.Shows("journey", not compact()) then
			jf:Show()
			return place("journey", jf, y, JP.Layout(width), width)
		end
		jf:Hide()
		return y
	end

	local function placeBars(showFoot)
		local flip = barsBottom()
		strip:ClearAllPoints()
		nav:ClearAllPoints()
		body:ClearAllPoints()
		foot:ClearAllPoints()
		band:ClearAllPoints()
		strip.Rule:ClearAllPoints()
		nav.Rule:ClearAllPoints()
		local edge = flip and "TOP" or "BOTTOM"
		strip.Rule:SetPoint(edge .. "LEFT", strip, edge .. "LEFT", 0, 0)
		strip.Rule:SetPoint(edge .. "RIGHT", strip, edge .. "RIGHT", 0, 0)
		nav.Rule:SetPoint(edge .. "LEFT", nav, edge .. "LEFT", 0, 0)
		nav.Rule:SetPoint(edge .. "RIGHT", nav, edge .. "RIGHT", 0, 0)
		if flip then
			strip:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
			strip:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
			nav:SetPoint("BOTTOMLEFT", strip, "TOPLEFT", 0, 0)
			nav:SetPoint("BOTTOMRIGHT", strip, "TOPRIGHT", 0, 0)
			foot:SetPoint("BOTTOMLEFT", nav, "TOPLEFT", 0, 0)
			foot:SetPoint("BOTTOMRIGHT", nav, "TOPRIGHT", 0, 0)
			if fit.follow then

				body:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 0)
				body:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
			else
				body:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
				body:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
			end
			band:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 1, 1)
			band:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
		else
			strip:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
			strip:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
			nav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
			nav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
			foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
			foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
			if fit.follow and ns.Get("ui.growUp") then

				body:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 0)
				body:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
			else
				body:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, 0)
				body:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", 0, 0)
				if fit.follow then

					foot:ClearAllPoints()
					foot:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, 0)
					foot:SetPoint("TOPRIGHT", body, "BOTTOMRIGHT", 0, 0)
				end
			end
			band:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
			band:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
		end
		for _, b in ipairs(tabButtons) do
			b.Bar:ClearAllPoints()
			b.Bar:SetPoint(edge .. "LEFT", b, edge .. "LEFT", 0, 0)
			b.Bar:SetPoint(edge .. "RIGHT", b, edge .. "RIGHT", 0, 0)
		end






		local v, bv = GF.veil, band.Veil
		local o = (GF.VEIL_FEATHER + v.psClear) / 2
		local out = 8 + (strip:IsShown() and max(0, TAB_H - strip:GetHeight()) or 0)
		v:ClearAllPoints()
		bv:ClearAllPoints()
		if flip then
			v:SetPoint("TOPLEFT", F, "TOPLEFT", -14, 8)
			v:SetPoint("BOTTOMRIGHT", nav, "TOPRIGHT", 14, -o)
			bv:SetPoint("TOPLEFT", nav, "TOPLEFT", -14, o)
			bv:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 14, -out)
		else
			v:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", -14, o)
			v:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 14, -8)
			bv:SetPoint("TOPLEFT", F, "TOPLEFT", -14, out)
			bv:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 14, -o)
		end
	end




	function roomAbove()
		if not (GF.live and ns.Get("ui.growUp")) then return nil end
		local top = UIParent:GetTop()
		local scale, uiScale = F:GetEffectiveScale(), UIParent:GetEffectiveScale()
		if not (top and scale and uiScale and scale > 0) then return nil end

		local point, rel, relPoint, _, bottom = F:GetPoint(1)
		if not (rel == UIParent and type(point) == "string" and point:find("^BOTTOM") and type(relPoint) == "string" and relPoint:find("^BOTTOM")) then
			bottom = F:GetBottom()
		end
		if type(bottom) ~= "number" then return nil end
		return top * uiScale / scale - bottom
	end






	function GF.PlaceGrip()
		local grip = GF.grip
		if not grip then return end
		local mode = ns.Get("ui.heightMode")
		local up = ns.Get("ui.growUp") and (mode == "fixed" or mode == "auto")
		grip:ClearAllPoints()
		grip:SetPoint("BOTTOMRIGHT", F, up and "TOPRIGHT" or "BOTTOMRIGHT", -1, 1)
		grip.Icon:SetTexCoord(0, 1, up and 1 or 0, up and 0 or 1)
	end



	function GF.ShowLimit(on)
		local limitLine = GF.limitLine
		if not limitLine then
			if not on then return end
			limitLine = CreateFrame("Frame", nil, F)
			GF.limitLine = limitLine
			limitLine:SetHeight(2)
			limitLine:SetFrameLevel(F:GetFrameLevel() + 20)
			limitLine.Line = limitLine:CreateTexture(nil, "OVERLAY")
			limitLine.Line:SetAllPoints()
			W.Color(limitLine.Line, "accent")
			limitLine.Text = W.Text(limitLine, "number", "text")
			limitLine.Text:SetPoint("BOTTOMRIGHT", limitLine, "TOPRIGHT", -4, 2)
		end
		limitLine:SetShown(on)
		if not on then return end

		local toast = UI.ClassToast
		local cap = capHeight() - (toast and toast.Reserved and toast.Reserved() or 0)
		local up = ns.Get("ui.growUp")
		limitLine:ClearAllPoints()
		limitLine:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT", F, up and "BOTTOMLEFT" or "TOPLEFT", 0, up and cap or -cap)
		limitLine:SetPoint(up and "BOTTOMRIGHT" or "TOPRIGHT", F, up and "BOTTOMRIGHT" or "TOPRIGHT", 0, up and cap or -cap)
		limitLine.Text:SetText(string.format(ns.L["%d px"], floor(cap * Theme.PixelsPerUnit(F) + 0.5)))
	end




	function GF.Below()
		local h = F and tonumber(F.psBelow) or 0
		return h > 0 and floor(h + 0.5) or 0
	end

	function GF.Layout()
		local state = GF.State()
		if not F then return end
		local width = F:GetWidth()
		local isCompact = compact()
		local showStrip = stripShown()
		GF.PlaceTabStyle()
		strip:SetShown(showStrip)
		local SH = GF.StripH()
		strip:SetHeight(showStrip and SH or 0.01)

		local steps = nav.Steps:IsShown()



		local skipShown = nav.Skip:IsShown()

		local buttonsW = 0
		for _, b in ipairs(nav.psButtons) do
			if b:IsShown() then buttonsW = buttonsW + b:GetWidth() end
		end
		local function titleRoom(skipW)
			return width - PAD - (steps and nav.Steps:GetWidth() + 12 or 0) - 24 - 8 - 8 - (nav.Close:IsShown() and 18 or 0) - skipW - buttonsW
		end
		local skip = nav.Skip

		local labelW = skip.psGlyphOnly and floor(7 + 11 + 5 + skip.Label:GetStringWidth() + 8 + 0.5) or skip:GetWidth()
		if skipShown and titleRoom(labelW + 4) < 0 then
			skip.psGlyphOnly = true
			skip.Label:Hide()
			skip:SetWidth(7 + 11 + 7)
		elseif skip.psGlyphOnly then
			skip.psGlyphOnly = nil
			skip.Label:Show()
			skip:SetWidth(labelW)
		end
		local skipW = skipShown and skip:GetWidth() + 4 or 0
		local titleW = titleRoom(skipW)



		nav.Title:SetShown((not showStrip or not steps) and GF.On("guideTitle") and nav.Title:GetText() ~= nil and nav.Title:GetText() ~= "" and (nav.psFitTitle or titleW >= 40))
		if not nav.psFitTitle then nav.Title:SetWidth(max(40, titleW)) end
		card:SetWidth(width)

		local y = 0


		local kind, notice = bannerNotice()
		if kind and ((state ~= "noguide" and state ~= "noguides") or kind == "closedTab" or kind == "update") then
			banner:Show()
			y = place("banner", banner, y, GF.LayoutBanner(width, true, kind, notice), width)
		else
			banner:Hide()
			banner.Jump.psDefault = nil
		end
		fit.n = 0
		local content = 0


		local list = GF.live and UI.StepList and UI.StepList.Place(body, state == "steps" or state == "complete" or state == "skippedout")
		if list then
			for _, f in ipairs({ card, after, along, GF.here, upnext, empty, UI.JourneyPanel and UI.JourneyPanel.frame }) do f:Hide() end
			local outer = (showStrip and SH or 0) + NAV_H + PROG_H
			local kept = UI.StepList.height or F:GetHeight()
			local limit = max(outer + GF.MIN_BODY_H, roomAbove() or math.huge)
			if isCompact then


				y = stack(list, y, UI.StepList.Layout(width, min(capHeight(), limit) - outer - y, kept - outer - y))
			else
				y = stack(list, y, UI.StepList.Layout(width, min(kept, limit) - outer - y))
			end
		elseif state == "steps" then
			local cx = inset("card")
			card:SetWidth(width - cx)
			fit.fixed = layoutCard(width - cx)
			fit.top = y

			if Anim.IsRunning(card, "offset") then
				card.psAnchor[4], card.psAnchor[5] = cx, -y
			else
				Anim.Anchor(card, "TOPLEFT", body, "TOPLEFT", cx, -y)
			end
			content = contentHeight()
			y = y + fit.fixed + content
			fit.from = y
			y = stackJourney(y, width)

			if GF.here:IsShown() then y = place("here", GF.here, y, GF.LayoutHere(width), width) end
			if after:IsShown() then y = place("after", after, y, layoutAfter(width), width) end
			if along:IsShown() then y = place("along", along, y, layoutAlong(width), width) end
			if upnext:IsShown() then
				local ux = inset("upnext")
				y = place("upnext", upnext, y, layoutUpnext(width - ux), width - ux, ux)
			end
		else
			y = stack(empty, y, layoutEmpty(width))
			y = stackJourney(y, width)
		end
		if GF.party.psText and not isCompact and state == "steps" and not list then
			GF.party:Show()
			y = place("party", GF.party, y, GF.party:GetHeight(), width)
		else
			GF.party:Hide()
		end

		if GF.xp.psHas and GF.Shows("xp", not isCompact) and state == "steps" and not list then
			GF.xp:Show()

			local xh = GF.XPHeight and GF.XPHeight(width) or GF.xp:GetHeight()
			GF.xp:SetHeight(xh)
			y = place("xp", GF.xp, y, xh, width)
		else
			GF.xp:Hide()
		end



		local ran, extra = GF.HookValue("guideLayout", GF.SkinParts(), width, y)
		if ran and type(extra) == "number" and extra > 0 then y = y + extra end
		local showFoot = (state == "steps" or state == "complete" or state == "skippedout") and GF.On("progress")
			and GF.Shows("progressFoot", true)
		foot:SetShown(showFoot)
		local stripH = showStrip and SH or 0
		fit.outer = stripH + NAV_H + (showFoot and PROG_H or 0)
		fit.limit = roomAbove()



		fit.fixedH = GF.live and ns.Get("ui.heightMode") == "fixed" or false
		fit.follow = showFoot and fit.fixedH and ns.Get("ui.footAt") ~= "edge" or false
		if fit.from then


			fit.h = y - fit.from
			fit.from = nil


			if GF.Shows("goalScroll", true) then


				local toast = UI.ClassToast
				local toastRoom = toast and toast.Reserved and toast.Reserved() or 0
				local cap = capHeight() - toastRoom


				fit.snap = cap <= (fit.limit or math.huge)
				fit.room = min(cap, fit.limit or math.huge) - (fit.outer + y - content)
			else
				fit.room = math.huge
			end
			fitGoals()
		else
			sizeWindow(y)
		end
		placeBars(showFoot)
		GF.PlaceGrip()
		band:SetHeight(stripH + NAV_H)
		local x0, x1, y0, y1 = Theme.BandCoords(width - 2, stripH + NAV_H, 30)
		if barsBottom() then y0, y1 = y1, y0 end
		band:SetTexCoord(x0, x1, y0, y1)
		GF.RenderTabStyle()
		GF.PaintProgress(false)
		if GF.live and UI.NameTargets then UI.NameTargets.Refresh() end
		GF.PaintShades()

		if GF.live and UI.ClassToast and UI.ClassToast.Refit then UI.ClassToast.Refit() end
	end









	function GF.Placed()
		local out = {}
		if not F then return out end
		local height = F:GetHeight()
		local barsH = (strip:IsShown() and strip:GetHeight() or 0) + nav:GetHeight()
		local flip = barsBottom()
		local bodyTop = flip and 0 or barsH
		local function add(name, frame, top, h)
			if not frame or frame:IsShown() then out[#out + 1] = { name, frame, top, top + h } end
		end

		local function inBody(name, f)
			if not (f and f:IsShown()) then return end
			local _, rel, _, _, y = f:GetPoint(1)
			if rel == body then add(name, f, bodyTop - (y or 0), f:GetHeight()) end
		end
		add("bars", nil, flip and height - barsH or 0, barsH)
		inBody("banner", banner)
		if card:IsShown() then
			local cardTop = bodyTop - (card.psAnchor and card.psAnchor[5] or 0)
			local function inCard(f)
				local _, _, _, _, y = f:GetPoint(1)
				return cardTop - (y or 0)
			end
			if person:IsShown() then add("person", person, inCard(person), person:GetHeight()) end
			for _, r in ipairs(GF.PlacedRegions()) do add(r[1], r[2], inCard(r[2]), r[2]:GetHeight()) end
			local goalsTop, scroll = inCard(goals), goals:GetVerticalScroll() or 0
			for _, f in ipairs(GF.CardItems()) do
				local y = GF.ItemTop(f)
				if y then add("goals", f, goalsTop + y - scroll, f:GetHeight()) end
			end
			local tip = card.Tip
			local _, under = tip:GetPoint(1)
			if under == goals then add("tip", tip, goalsTop + goals:GetHeight() + (tip.psGap or 2), tip:GetHeight()) end
		end
		for _, part in ipairs({ { "here", GF.here }, { "after", after }, { "along", along }, { "upnext", upnext }, { "party", GF.party }, { "xp", GF.xp } }) do
			inBody(part[1], part[2])
		end
		if foot:IsShown() then
			local footH = foot:GetHeight()
			add("foot", foot, flip and height - barsH - footH or height - footH, footH)
		end
		table.sort(out, function(a, b) return a[3] < b[3] end)
		return out
	end








	local paintLater, laterAnimate
	local function progress(animate)
		local E = Engine()
		if not (E and E.GetProgress and E.GetGuide and E.GetGuide()) then return 0, 0 end
		local done, total
		if E.ProgressSoon then
			done, total = E.ProgressSoon(paintLater)
			if not done then
				laterAnimate = laterAnimate or animate
				return nil
			end
		else
			done, total = E.GetProgress()
		end
		return done or 0, total or 0
	end
	paintLater = function()
		local animate = laterAnimate
		laterAnimate = nil
		if F then GF.PaintProgress(animate) end
	end

	function GF.PaintProgress(animate)
		local done, total = progress(animate)

		if not done then
			if not foot.psTotal then return end
			done, total, animate = foot.psDone, foot.psTotal, false
		end
		local frac = total > 0 and min(1, done / total) or 0
		foot.Pct:SetText(floor(frac * 100 + 0.5) .. "%")
		local w = F:GetWidth() - PAD * 2 - (foot.Pct:IsShown() and 44 or 0)
		foot.Line:SetWidth(max(1, w))
		W.SetProgress(foot.Line, frac, w, animate)
		GF.PaintStatus(frac, foot.Pct:GetText())
		foot.psDone, foot.psTotal = done, total

		GF.Hook("guideProgress", foot, frac)
	end

	GF.StripShown = stripShown
end)
