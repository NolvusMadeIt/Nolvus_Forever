

local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local UI, Theme, W, L = ns.UI, ns.Theme, ns.Widgets, ns.L
	local Engine, Derived, whenReady = GF.Engine, GF.Derived, GF.WhenReady


	local PAD
	GF.Bind(function(p, m)
		PAD = m.PAD
	end)














	GF.PACE_SLACK = 1
	function GF.PaceText(stats)
		local d = Derived()
		local pace = d.Pace and d.Pace()
		if not pace then return nil end
		local E = Engine()
		local Q = ns.QoL
		local rate = type(stats) == "table" and type(stats.rate) == "number" and stats.rate > 0 and stats.rate or nil

		local function grind(xp)
			if not (rate and type(xp) == "number" and xp > 0 and Q and Q.Duration) then return nil end
			return Theme.Approx() .. Q.Duration(xp / rate * 3600)
		end
		local level = pace.target % 1 == 0 and string.format("%d", pace.target) or ns.Decimal(pace.target, 1)
		local stepNo = UI.StepNo(pace.step, E)
		local behind = (pace.short or 0) > GF.PACE_SLACK
		if not behind then



			if pace.kind == "end" and type(pace.reach) == "number" and pace.reach > pace.target then level = GF.LevelText(pace.reach) end
			return string.format(L["On pace for level %s by step %d"], level, stepNo)
		end
		local by = string.format(L["%s levels"], ns.Decimal(pace.short, 1))
		local time = grind(pace.xp)
		if pace.kind == "goal" then

			return time and string.format(L["Behind by %s: step %d grinds to level %s (%s)"], by, stepNo, level, time)
				or string.format(L["Behind by %s: step %d grinds to level %s"], by, stepNo, level)
		end
		local text = time and string.format(L["Behind by %s for level %s by step %d: grind %s before then"], by, level, stepNo, time)
			or string.format(L["Behind by %s for level %s by step %d, and no grind step ahead"], by, level, stepNo)
		return "|c" .. Theme.Hex("warning") .. text .. "|r"
	end









	function GF.XPHeight(width)
		local xp = GF.xp
		local h = GF.Space("xpRow", GF.XPROW.h) + (xp.psRest and GF.XPROW.restH or 0)
		local room = GF.Space("xpRoom", (width or 0) - PAD * 2 - 11 - 7, width or 0)
		if xp.psLine and room > 0 and W.TextWidth(xp.Text, xp.psLine) > room then
			h = h + math.floor(xp.Text:GetLineHeight() + 0.5)
		end
		return h
	end






	function GF.SkillText()
		local E = Engine()
		local first, second
		if E and E.SkillBar then first, second = E.SkillBar() end
		if not first then return nil end
		local C, Nearby = ns.Compat, ns.Nav and ns.Nav.nearby
		local parts = {}
		for _, b in ipairs({ first, second }) do
			local name = (Nearby and Nearby.ProfessionName and Nearby.ProfessionName(b.line)) or (C.GetSkillLineName and C.GetSkillLineName(b.line)) or nil
			local have = b.max and b.max > 0 and string.format(L["%d / %d"], b.rank, b.max) or tostring(b.rank)
			parts[#parts + 1] = name and (name .. " " .. have) or have
		end
		local nextTo = (second or first).next
		if nextTo then parts[#parts + 1] = string.format(L["next stretch to %d"], nextTo) end
		local g = first.gate or (second and second.gate)
		if g then
			local stepNo = UI.StepNo(g.step, E)
			parts[#parts + 1] = g.title and string.format(L["step %d needs level %d (%s)"], stepNo, g.level, g.title)
				or string.format(L["step %d needs level %d"], stepNo, g.level)
		end
		return table.concat(parts, "  \194\183  ")
	end

	function GF.UpdateXP(stats)
		if not GF.xp then return end
		local d, Q = Derived(), ns.QoL
		if stats == nil and d.XPStats then stats = d.XPStats() end
		local parts = {}



		local skill = GF.KindHas("skillBar") and GF.SkillInRow() and GF.SkillText()
		if skill then parts[#parts + 1] = skill end



		local xpLine = GF.KindHas("xp", "xpLine")
		if xpLine and type(stats) == "table" and not stats.maxed and Q then
			local short = Q.XP and Q.XP.Short
			if type(stats.rate) == "number" and stats.rate > 0 and short then
				parts[#parts + 1] = string.format(L["%s XP/h"], short(stats.rate))
			end
			if type(stats.timeToLevel) == "number" and Q.Duration then
				parts[#parts + 1] = string.format(L["%s to level"], Q.Duration(stats.timeToLevel))
			end
		end
		local restLine
		if not (type(stats) == "table" and stats.maxed) then

			local pace = xpLine and GF.KindHas("pace", "pace") and GF.PaceText(stats)
			if pace then parts[#parts + 1] = pace end


			local rest = d.RestParts and d.RestParts()
			if rest and #rest > 0 then restLine = table.concat(rest, "  \194\183  ") end
		end
		local xp = GF.xp
		local line = #parts > 0 and table.concat(parts, "  \194\183  ") or nil

		if not line then line, restLine = restLine, nil end
		local had, hadRest = xp.psHas, xp.psRest ~= nil
		xp.psHas, xp.psRest = line ~= nil, restLine
		if line then
			xp.Text:SetText(line)
			xp.psLine = line
			local ok, summary = pcall(function() return Q.XP and Q.XP.Summary and Q.XP.Summary(stats) end)
			xp.psSummary = ok and summary or nil
		end
		xp.Rest:SetText(restLine or "")
		xp.Rest:SetShown(restLine ~= nil)


		local h = GF.XPHeight(GF.frame and GF.frame:GetWidth() or xp:GetWidth())
		if had ~= xp.psHas or hadRest ~= (restLine ~= nil) or h ~= xp:GetHeight() then
			xp:SetHeight(h)
			xp.Icon:SetPoint("LEFT", xp, "LEFT", PAD, restLine and GF.XPROW.iconY or -1)
			GF.Layout()
		end
	end

	if GF.live then
		ns.On("QOL_XP_UPDATED", whenReady(function(stats) GF.UpdateXP(stats) end))
		ns.On("QOL_REST_UPDATED", whenReady(function() GF.UpdateXP() end))
		ns.OnLogin(function() GF.UpdateXP() end)
		ns.On("STEP_CHANGED", whenReady(function() GF.UpdateXP() end))

		ns.RegisterEvent("SKILL_LINES_CHANGED", whenReady(function() GF.UpdateXP() end))
	end






	function GF.UpdateParty()
		if not GF.party then return end
		local P = ns.Party
		local panel = UI.PartyPanel and UI.PartyPanel.Frame and UI.PartyPanel.Frame()
		local text, holding, state
		if P and P.StepLine then text, holding, state = P.StepLine(panel ~= nil and panel:IsShown()) end
		local was = GF.party.psText
		GF.party.psText, GF.party.psHolding, GF.party.psState = text, holding and true or false, state
		if text then GF.party.Text:SetText(text) end
		local goOn = GF.party.GoOn
		goOn:SetShown(holding and true or false)
		GF.party.Text:SetPoint("RIGHT", holding and goOn or GF.party, holding and "LEFT" or "RIGHT", holding and -8 or -PAD, 0)

		if was ~= text then GF.Layout() end
	end
	if GF.live then
		for _, msg in ipairs({ "PARTY_PROGRESS", "STEP_CHANGED", "STEP_UPDATED", "GUIDE_CHANGED", "PARTY_PANEL_TOGGLED" }) do
			ns.On(msg, whenReady(function() GF.UpdateParty() end))
		end
	end
end)
