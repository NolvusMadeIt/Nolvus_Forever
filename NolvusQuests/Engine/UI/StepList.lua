



































local ADDON, ns = (...), NolvusQuests
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, min, ipairs = math.floor, math.max, math.min, ipairs

local SL = { rows = {}, n = 0, open = false }
UI.StepList = SL

local PAD = 14
local IN = PAD - 4
local GAP = 4
local PX, PT, PB = 8, 6, 7
local TAB_H = 14
local ONE_H = 20
local GLYPH = 13
local MAX_LINES = 6
local LINE_GAP = 2
local HEAD_H = 16
local GROUP_VERB = { npc = "talk", object = "interact", here = "goto" }

local function GF() return UI.GuideFrame end
local function transparent() return ns.Get("ui.style") == "transparent" end

local function T(parent, role, color) return GF().Text(parent, role, color) end

function SL.On() return SL.open end


function SL.Toggle(on)
	if on == nil then on = not SL.open end
	local G = GF()

	if on and not SL.open then
		local h = ns.Get("ui.stepListHeight")
		SL.height = type(h) == "number" and h > 0 and h or (G and G.frame and G.frame:GetHeight())
	end
	if not on then SL.height = nil end
	SL.open = on and true or false
	SL.sig, SL.opened = nil, SL.open
	if G and G.Render then G.Render() end
end

local function build(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(1)
	f:Hide()
	SL.frame = f






	_G.NolvusQuestsStepList = f
	ns.CloseOnEscape("NolvusQuestsStepList")
	f:SetScript("OnHide", function(self)
		if SL.placing or not SL.wantShown then return end
		if self:IsShown() then
			SL.placing = true
			self:Hide()
			SL.placing = false
		else
			SL.wantShown = false
			SL.Toggle(false)
		end
	end)
	SL.scroll = W.Scroll(f)
	SL.scroll:SetAllPoints(f)
end



function SL.Place(parent, steps)


	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	local id = guide and guide.id or false
	if SL.open and (not steps or id ~= SL.guide) then SL.open, SL.sig, SL.height = false, nil, nil end
	SL.guide = id
	local on = SL.open and steps and true or false
	if not SL.frame then
		if not on then return nil end
		build(parent)
	end
	SL.wantShown = on

	SL.placing = true
	SL.frame:SetShown(on and parent:IsVisible())
	SL.placing = false
	return on and SL.frame or nil
end






function SL.Skips()
	local E = ns.Engine
	if not (E and E.SetAsideSteps and E.GetStepView and E.GetGuide and E.GetGuide()) then return 0 end
	local n, seen = 0, {}
	for _, i in ipairs(E.SetAsideSteps()) do
		local v = E.GetStepView(i, true)
		if v and v.skipped == true and not v.passed then
			n = n + 1
		elseif v and v.goals then
			for _, goal in ipairs(v.goals) do
				if goal.status ~= "done" then
					local q = goal.quest and E.IsQuestSkipped and E.IsQuestSkipped(goal.quest) and goal.quest
					if q and not seen[q] then seen[q] = true; n = n + 1
					elseif not q and goal.dismissed then n = n + 1 end
				end
			end
		end
	end
	return n
end


function SL.Refresh()
	SL.sig, SL.lsig = nil, nil
	local G = GF()
	if G and G.Render then G.Render() end
end



ns.On("PLAYER_UNSKIPPED_QUEST", function() if SL.On() then SL.Refresh() end end)


local function unskipLink(r, onClick)
	local b = CreateFrame("Button", nil, r)
	b:RegisterForClicks("LeftButtonUp")
	b.Label = T(b, "caption", "accent")
	b.Label:SetText(L["Unskip it"])
	b.Label:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	b:SetSize(floor(b.Label:GetStringWidth() + 0.5) + 4, TAB_H)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self)
		W.Color(self.Label, "text")
		local G = GF()
		W.Tooltip(self, G.TooltipAnchor(), self.psTip or L["Unskip it"])
		G.HoverIn()
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Label, "accent")
		W.HideTooltip(self)
	end)
	b:Hide()
	return b
end

local function row(i)
	local r = SL.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, SL.scroll.Child)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	r.Card = r:CreateTexture(nil, "BACKGROUND", nil, -1)
	r.Card:SetTexture(Theme.Media("white"))
	r.Card:SetAllPoints(r)
	W.Painter(r.Card, function(t) t:SetVertexColor(Theme.Wash("chip")) end)
	r.View = r:CreateTexture(nil, "BACKGROUND", nil, 0)
	r.View:SetTexture(Theme.Media("white"))
	r.View:SetAllPoints(r)
	W.Painter(r.View, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
	r.View:Hide()
	W.Hover(r)

	r.Mark = W.Tex(r, "ARTWORK", nil, "accent")
	r.Mark:SetWidth(2)
	r.Mark:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Mark:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
	r.Mark:Hide()
	r.Tab = T(r, "caption", "textMuted")
	r.Tab:SetJustifyH("LEFT")
	r.Tab:SetWordWrap(false)
	r.Tab:SetMaxLines(1)
	r.Live = T(r, "caption", "accent")
	r.Live:SetText(ns.Upper(L["Live"]))
	r.Live:Hide()


	r.Unskip = unskipLink(r, function(self)
		local E = ns.Engine
		if self:GetParent().psIndex and E and E.Unskip then E.Unskip(self:GetParent().psIndex) end
		SL.Refresh()
	end)
	r.G = {}

	r.Head = T(r, "caption", "textMuted")
	r.Head:SetJustifyH("LEFT")
	r.Head:SetWordWrap(false)
	r.Head:SetMaxLines(1)
	r.Head:Hide()
	r.More = T(r, "small", "textMuted")
	r.More:SetJustifyH("LEFT")
	r.More:Hide()
	r.Tick = W.Tex(r, "ARTWORK", "check", "success")
	r.Tick:SetSize(12, 12)
	r.Tick:Hide()
	r:SetScript("OnClick", function(self, button)
		if not self.psIndex then return end
		if button == "RightButton" then

			local E, F = ns.Engine, ns.Free
			local v = F and E and E.GetStepView(self.psIndex, true)
			for _, g in ipairs(v and v.goals or {}) do
				local items = g.quest and F.RowItems(g.quest)
				if items then return W.ShowMenu(self, items) end
			end
			return
		end
		GF().LookAt(self.psIndex)
		SL.Toggle(false)
	end)
	r:SetScript("OnEnter", function(self)
		local G = GF()
		if self.psRun then
			local lines = {}
			for _, s in ipairs(self.psRun.steps) do lines[#lines + 1] = s end
			W.Tooltip(self, G.TooltipAnchor(), self.psSummary or "", lines)
		else
			local lines = {}
			for k = 1, self.psOut and math.min(#self.psOut, 12) or 0 do
				local o = self.psOut[k]
				lines[#lines + 1] = { o.title .. ": " .. o.text, Theme.TipColor("textDim") }
			end
			for _, w in ipairs(self.psWhy or {}) do lines[#lines + 1] = w end
			lines[#lines + 1] = { L["Click to jump to this step"], Theme.Accent() }
			W.Tooltip(self, G.TooltipAnchor(), self.psSummary or "", lines)
		end
		G.HoverIn()
	end)
	r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	SL.rows[i] = r
	return r
end


local function line(r, j)
	local g = r.G[j]

	if g and g.psArt then
		g.psArt = nil
		g.Icon:SetTexCoord(0, 1, 0, 1)
	end
	if g then g.psCnt = nil return g end
	g = {}
	g.Icon = r:CreateTexture(nil, "ARTWORK")
	g.Icon:SetSize(GLYPH, GLYPH)
	g.Text = T(r, "label", "text")
	g.Text:SetWordWrap(true)
	g.Text:SetMaxLines(3)
	g.Text:SetJustifyH("LEFT")
	g.Text:SetJustifyV("TOP")

	g.Count = T(r, "label", "textDim")
	g.Count:SetJustifyH("RIGHT")
	g.Count:Hide()

	g.Unskip = unskipLink(r, function(self)
		local E = ns.Engine

		if self.psQuest and E and E.SkipQuest then E.SkipQuest(self.psQuest, false)
		elseif self.psStep and E and E.Unskip then E.Unskip(self.psStep); SL.Refresh() end
	end)
	g.Unskip.psTip = L["Bring it back"]
	r.G[j] = g
	return g
end



local function entries(v)
	local list = {}
	if #v.groups > 0 then
		for _, grp in ipairs(v.groups) do
			local any, open = false, false
			for _, gi in ipairs(grp.goals or {}) do
				local goal = v.goals[gi]
				if goal and goal.status ~= "na" and not goal.folded then
					if not any and (grp.kind == "npc" or grp.kind == "object") then
						any = { psPerson = grp }
						list[#list + 1] = any
					end
					any = any or true
					list[#list + 1] = goal
					if goal.status ~= "done" and goal.status ~= "skipped" then open = true end
				end
			end
			if type(any) == "table" then any.psDone = not open end
		end
	else
		for _, goal in ipairs(v.goals) do
			if goal.status ~= "na" and not goal.folded then list[#list + 1] = goal end
		end
	end
	return list
end


local function fillRow(r, v, i, live, at)
	local E = ns.Engine
	local gone = v.status == "done" or v.status == "skipped" or v.skipped == true
	r.psIndex, r.psRun = i, nil
	r.psSummary = UI.StepSummary(v)



	local function mySkip(goal)
		if goal.psPerson or goal.status == "done" then return false end
		return goal.dismissed or (goal.quest and E.IsQuestSkipped and E.IsQuestSkipped(goal.quest)) or false
	end
	local list = entries(v)
	local held = false
	for _, goal in ipairs(list) do
		if mySkip(goal) then held = true break end
	end








	local passed = v.passed and i ~= live and v.passed or nil
	local back = passed and v.passedHeld == true
	local mine = v.skipped == true and not passed and i ~= live
	local only = gone and i ~= at and held and not mine and not passed
	local one = gone and i ~= at and not held and not mine and not passed
	r.psOne = one
	local no = UI.StepNo(i)


	local plain = r.psSummary ~= "" and UI.PlainGoalText({ text = r.psSummary }) or nil
	local title = (v.title and v.title ~= "") and v.title or plain or string.format(L["Step %d"], no)


	local guide = E.GetGuide and E.GetGuide()
	local mark, reason = UI.StepMark(v, guide and guide.steps and guide.steps[i])
	r.Tab:SetText(no .. " \194\183 " .. (mark and (UI.StepMarkGlyph(mark) .. " ") or "") .. title)
	W.Color(r.Tab, gone and "textMuted" or (i == live and "accent" or "textMuted"))
	r.Live:SetShown(i == live and not one)
	local why = {}
	if mark then why[1] = { UI.StepMarkGlyph(mark) .. " " .. reason, Theme.TipColor(mark == "group" and "warning" or "textDim") } end
	r.psWhy = why
	r.Unskip:SetShown(false)
	r.Unskip.psTip = L["Bring it back"]
	local n, more, key = 0, 0, { (mine or back) and "unskip" or "" }




	local KC = ns.KindCraft
	local gather = E.GuideKind and E.GuideKind() == "profession" and KC and KC.GatherTitle and KC.GatherTitle(v) or nil
	local lone = gather and #list == 1 and not list[1].psPerson and not (mine or back) and not only
	local prof = E.GuideKind and E.GuideKind() == "profession"
	local titled = false

	local pairOf


	local said = false
	if mine then
		n = 1
		local g = line(r, 1)
		g.Icon:SetTexture(Theme.Media("skip"))
		W.Color(g.Icon, "accent")
		g.Text:SetText(L["You skipped this step."])
		W.Color(g.Text, "textMuted")
		key[1] = "unskip"
	elseif passed then
		n = 1
		local g = line(r, 1)
		g.psUnskip = nil
		g.Icon:SetTexture(Theme.Media("skip"))
		W.Color(g.Icon, "textMuted")
		g.Text:SetText(passed)
		W.Color(g.Text, "textMuted")
		key[1] = passed .. (back and "|unskip" or "")
	end
	for _, goal in ipairs((mine or passed) and {} or list) do
		if only and not mySkip(goal) then

		elseif n >= MAX_LINES then
			more = more + 1
		elseif goal.psPerson then
			n = n + 1
			local g, grp = line(r, n), goal.psPerson
			g.psUnskip = nil
			local name = UI.GroupName(v, grp)
			g.Icon:SetTexture(goal.psDone and Theme.Media("check") or Theme.VerbIcon(GROUP_VERB[grp.kind]))
			W.Color(g.Icon, goal.psDone and "success" or (gone and "textMuted" or "textDim"), (goal.psDone and gone) and 0.6 or 1)
			local text = (gone or goal.psDone) and name or ("|c" .. Theme.Hex(grp.kind) .. name .. "|r")
			if grp.kind == "npc" then text = L["Talk to"] .. " " .. text end
			g.Text:SetText(text)
			W.Color(g.Text, (gone or goal.psDone) and "textMuted" or "text")
			key[n] = text
		elseif n == 0 and not said and not only and not mine and not mySkip(goal) and not UI.GoalProgress(goal)
			and not UI.GoalBar(goal) and UI.PlainGoalText(UI.ReadingGoal(v, goal)) == title then
			said = true
		elseif pairOf and goal.t == "skill" and guide and guide.steps[i] and (guide.steps[i].goals[goal.index] or {}).candidates == pairOf then

		else
			n = n + 1
			goal = UI.ReadingGoal(v, goal)
			local g = line(r, n)
			local done = goal.status == "done"
			local off = gone or done or goal.status == "skipped" or goal.dismissed




			local qskip = not done and goal.quest and E.IsQuestSkipped and E.IsQuestSkipped(goal.quest) or false
			local skip = not done and (qskip or goal.dismissed or v.skipped == true)
			if goal.status == "skipped" and not skip and goal.unavailableText then
				why[#why + 1] = { UI.PlainGoalText(goal) .. ": " .. goal.unavailableText, Theme.TipColor("textDim") }
			end
			g.Icon:SetTexture(done and Theme.Media("check") or (skip and Theme.Media("skip")) or Theme.VerbIcon(goal.t))
			W.Color(g.Icon, done and "success" or (skip and "accent" or (off and "textMuted" or "textDim")), (done and gone) and 0.6 or 1)
			g.Unskip.psQuest, g.Unskip.psStep = qskip and goal.quest or nil, nil
			g.psUnskip = qskip and true or nil
			local text = (gone and not done) and UI.PlainGoalText(goal) or UI.GoalLine(goal, nil, nil, prof)
			if gather and goal.t == "skill" and not titled then
				titled = true



				local compiled = guide and guide.steps and guide.steps[i] and guide.steps[i].goals[goal.index]
				pairOf = compiled and compiled.candidates and KC.Mates and KC.Mates(v, compiled) and compiled.candidates or nil
				local _, _, base = KC.GatherTitle(v)
				local action, rest = KC.GatherAction(v, compiled), gather:sub(#base + 1)
				local words = action .. rest
				if pairOf and rest:match("^%s+%S") then words = L["%s · %s"]:format(action, (rest:gsub("^%s+", ""))) end
				text = (gone and not done) and words or UI.GoalLine(setmetatable({ text = words, subjectKind = false, progress = false }, { __index = goal }))
				local item = not (done or skip) and KC.GatherItem(v, compiled)
				local art = item and ns.Compat.ItemIcon and ns.Compat.ItemIcon(item)
				if art then
					UI.SetArtOrGlyph(g.Icon, art)
					if off then g.Icon:SetVertexColor(1, 1, 1, 0.6) end
					g.psArt = true
				end
			elseif lone and not titled and not skip then
				titled = true
				text = (gone and not done) and gather or UI.GoalLine(setmetatable({ text = gather, subjectKind = false }, { __index = goal }), nil, nil, prof)
			end

			local cnt = prof and not (done or skip or gone) and goal.progress ~= false and UI.GoalProgress(goal) or nil
			g.psCnt = cnt
			g.Count:SetText(cnt or "")
			g.Text:SetText(text)
			key[n] = text .. (qskip and "|unskip" or "") .. (cnt or "")
		end
	end


	if n == 0 and not said then
		n = 1
		local g = line(r, 1)
		g.psUnskip = nil
		g.Icon:SetTexture(Theme.VerbIcon(UI.FirstVerb(v)))
		W.Color(g.Icon, gone and "textMuted" or "textDim")
		g.Text:SetText(r.psSummary)
		W.Color(g.Text, gone and "textMuted" or "text")
		key[1] = r.psSummary
	end


	local out = not one and not only and not mine and not passed and E.LeftOutHere and E.LeftOutHere(i, true) or nil
	r.psOut = out and #out > 0 and out or nil
	if r.psOut then
		n = n + 1
		local g = line(r, n)
		g.psUnskip = nil
		g.Icon:SetTexture(Theme.Media("skip"))
		W.Color(g.Icon, "textMuted")
		g.Text:SetText(string.format(L["%d left out here"], #out))
		W.Color(g.Text, "textMuted")
		key[#key + 1] = "out" .. #out
	end
	if one then n, more, key = 0, 0, { "one" } end

	r.psNumCol = (titled and not one and not mark) or nil
	if titled and not one then
		r.Tab:SetText(no .. (mark and (" \194\183 " .. UI.StepMarkGlyph(mark)) or ""))
		key[#key + 1] = "titled"
	end

	if (mine or back) and n > 0 then
		local g = r.G[1]
		g.psUnskip = true
		g.Unskip.psQuest, g.Unskip.psStep = nil, i
	end
	for j = 1, #r.G do
		r.G[j].Icon:SetShown(j <= n)
		r.G[j].Text:SetShown(j <= n)
		r.G[j].Unskip:SetShown(j <= n and r.G[j].psUnskip == true)
		r.G[j].Count:SetShown(j <= n and r.G[j].psCnt ~= nil)
	end
	r.psN = n
	r.More:SetText(more > 0 and string.format(L["+%d more"], more) or "")
	r.More:SetShown(more > 0)
	r.Tick:SetShown(v.status == "done" and not held and not mine)
	r.Mark:SetShown(i == live)
	r.View:SetShown(i == at)
	r:Show()


	local head = r.psHead
	r.Head:SetShown(head ~= nil)
	if head then
		r.Head:SetText(head.title)
		W.Color(r.Head, head.state == "current" and "accent" or "textMuted")
		key[#key + 1] = head.title .. "|" .. head.state
	end
	key[#key + 1] = more
	key[#key + 1] = r.Tab:GetText() .. (i == live and "|live" or "")
	return table.concat(key, "\n")
end




local function fillSkipped(r, run)
	r.psIndex, r.psRun, r.psOne, r.psHead, r.psWhy = nil, run, false, nil, nil
	local nums = run.first == run.last and tostring(run.first) or (run.first .. "\226\128\147" .. run.last)
	r.Tab:SetText(nums .. " \194\183 " .. L["Skipped for you"])
	W.Color(r.Tab, "textMuted")
	r.psSummary = #run.steps == 1 and L["This step does not apply to you now"] or string.format(L["These %d steps do not apply to you now"], #run.steps)
	r.Live:Hide()
	r.Unskip:Hide()
	r.Head:Hide()
	local n, more, key = 0, 0, { r.Tab:GetText() }
	for _, why in ipairs(run.whys) do
		if n >= MAX_LINES then
			more = more + 1
		else
			n = n + 1
			local g = line(r, n)
			g.psUnskip = nil
			g.Icon:SetTexture(Theme.Media("skip"))
			W.Color(g.Icon, "textMuted")
			g.Text:SetText(why)
			W.Color(g.Text, "textMuted")
			key[#key + 1] = why
		end
	end
	for j = 1, #r.G do
		r.G[j].Icon:SetShown(j <= n)
		r.G[j].Text:SetShown(j <= n)
		r.G[j].Unskip:SetShown(j <= n and r.G[j].psUnskip == true)
		r.G[j].Count:SetShown(j <= n and r.G[j].psCnt ~= nil)
	end
	r.psN = n
	r.More:SetText(more > 0 and string.format(L["+%d more"], more) or "")
	r.More:SetShown(more > 0)
	r.Tick:Hide()
	r.Mark:Hide()
	r.View:Hide()
	r:Show()
	return table.concat(key, "\n")
end



local function skippedKey()
	local st = ns.CharState and ns.CharState()
	local q = st and st.skippedQuests
	if type(q) ~= "table" then return "" end
	local ids = {}
	for id in pairs(q) do ids[#ids + 1] = id end
	table.sort(ids)
	return table.concat(ids, ",")
end








function SL.Fill()
	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	if not (SL.scroll and guide and E.GetStepCount and E.GetStepView) then return end
	local count, at, live = E.GetStepCount(), E.GetStepIndex and E.GetStepIndex(), E.GetLiveStep and E.GetLiveStep()
	local done, total = 0, 0
	if E.GetProgress then done, total = E.GetProgress() end
	local gates = {}
	for i = 1, E.StepGate and count or 0 do gates[i] = E.StepGate(i) or "" end
	local names = ns.Names and ns.Names.revision or 0

	local level = (ns.Compat.GetPlayerInfo() or {}).level or 0
	local sig = table.concat({ guide.id or "", count, at or 0, live or 0, done or 0, total or 0, names, table.concat(gates, ","),
		ns.Get("behavior.skipGrey") and 1 or 0, level, skippedKey() }, "|")
	if sig == SL.sig then
		for k = 1, 2 do
			local i = k == 1 and live or (at ~= live and at)
			local r = i and SL.rowOf and SL.rowOf[i]
			local v = r and E.GetStepView(i)
			if v then
				local key = fillRow(r, v, i, live, at)
				if key ~= r.psKey then r.psKey, SL.lsig = key, nil end
			end
		end
		return
	end
	SL.sig, SL.at, SL.live, SL.lsig = sig, at, live, nil
	SL.rowOf = {}
	local n, last, run = 0, nil, nil


	local function flush()
		if not run then return end
		n = n + 1
		local r = row(n)
		r.psKey = fillSkipped(r, run)
		run = nil
	end
	for i = 1, count do
		local v = not UI.StepHidden(i) and E.GetStepView(i)
		if v and v.status ~= "na" then
			flush()
			n = n + 1
			local r = row(n)
			local sec = v.section
			r.psHead = sec and sec.index ~= last and sec or nil
			last = sec and sec.index or nil
			r.psKey = fillRow(r, v, i, live, at)
			SL.rowOf[i] = r
		elseif v and v.why then
			local no = UI.StepNo(i)
			run = run or { first = no, steps = {}, whys = {}, seen = {} }
			run.last = no
			run.steps[#run.steps + 1] = no .. " \194\183 " .. ((v.title and v.title ~= "") and v.title or string.format(L["Step %d"], no))
			if not run.seen[v.why] then run.seen[v.why] = true; run.whys[#run.whys + 1] = v.why end
		elseif v then


			flush()
		end
	end
	flush()
	for i = n + 1, #SL.rows do SL.rows[i]:Hide() end
	SL.n = n
end





function SL.Layout(width, room, least)
	SL.Fill()
	local sc = SL.scroll
	local first = SL.n > 0 and SL.rows[1].G[1]
	local lsig = table.concat({ width, transparent() and 1 or 0, first and first.Text:GetLineHeight() or 0 }, "|")
	if lsig ~= SL.lsig then
		SL.lsig = lsig
		sc.Child:SetWidth(width)
		local textX = PX + GLYPH + 6
		local tw = max(40, width - IN * 2 - textX - PX)
		local y, top = GAP, {}
		for i = 1, SL.n do
			local r = SL.rows[i]
			if r.psHead then
				r.Head:SetWidth(max(40, width - IN * 2 - PX))
				r.Head:ClearAllPoints()
				r.Head:SetPoint("BOTTOMLEFT", r, "TOPLEFT", 2, 3)
				y = y + HEAD_H
			end
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", sc.Child, "TOPLEFT", IN, -y)
			r:SetPoint("TOPRIGHT", sc.Child, "TOPRIGHT", -IN, -y)

			local nc = (r.psNumCol and r.psN > 0) and 24 or 0
			r.Tab:SetWidth(nc > 0 and nc or max(40, width - IN * 2 - PX * 2 - (r.Unskip:IsShown() and r.Unskip:GetWidth() + 8 or 34)))
			r.Unskip:ClearAllPoints()
			r.Unskip:SetPoint("TOPRIGHT", r, "TOPRIGHT", -PX, -(r.psOne and PT - 3 or PT) + 1)
			r.Tab:ClearAllPoints()
			r.Tab:SetPoint("TOPLEFT", r, "TOPLEFT", PX, -(r.psOne and PT - 3 or PT))
			r.Live:ClearAllPoints()
			r.Live:SetPoint("TOPRIGHT", r, "TOPRIGHT", -PX, -PT)
			r.Tick:ClearAllPoints()
			r.Tick:SetPoint("TOPRIGHT", r, "TOPRIGHT", -PX, -(r.psOne and PT - 2 or PT))
			local ly = nc > 0 and PT or (PT + TAB_H + 3)
			for j = 1, r.psN do
				local g = r.G[j]
				local lw = g.Unskip:IsShown() and g.Unskip:GetWidth() + 8 or 0

				if j == 1 and nc > 0 then
					if r.Live:IsShown() then lw = lw + math.ceil(r.Live:GetWidth()) + 6 end
					if r.Tick:IsShown() then lw = lw + math.ceil(r.Tick:GetWidth()) + 6 end
				end
				if g.Count:IsShown() then
					g.Count:ClearAllPoints()
					g.Count:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(PX + lw), -ly)
					lw = lw + math.ceil(g.Count:GetUnboundedStringWidth()) + 8
				end
				g.Text:SetWidth(max(40, tw - lw - nc))
				g.Text:ClearAllPoints()
				g.Text:SetPoint("TOPLEFT", r, "TOPLEFT", textX + nc, -ly)
				local lh = g.Text:GetLineHeight()
				g.Unskip:ClearAllPoints()
				g.Unskip:SetPoint("TOPRIGHT", r, "TOPRIGHT", -PX, -ly + 1)
				g.Unskip:SetHeight(lh + 2)
				g.Icon:ClearAllPoints()
				g.Icon:SetPoint("TOPLEFT", r, "TOPLEFT", PX + nc, -(ly + floor(max(0, (lh - GLYPH) / 2) + 0.5)))
				ly = ly + max(lh, floor(g.Text:GetStringHeight() + 0.5)) + LINE_GAP
			end
			if r.More:IsShown() then
				r.More:ClearAllPoints()
				r.More:SetPoint("TOPLEFT", r, "TOPLEFT", textX + nc, -ly)
				ly = ly + floor(r.More:GetStringHeight() + 0.5) + LINE_GAP
			end
			local h = r.psOne and ONE_H or (r.psN == 0 and PT + TAB_H + PB or (ly - LINE_GAP + PB))
			r:SetHeight(h)
			r.Card:SetShown(not transparent())
			if r.psIndex then top[r.psIndex] = y - (r.psHead and HEAD_H or 0) end
			y = y + h + GAP
		end
		SL.top, SL.H = top, y
	end
	local y = SL.H or GAP
	local view = max(1, room or y)
	if least then view = max(1, min(view, max(least, y))) end
	SL.frame:SetHeight(view)
	W.SetScrollContent(sc, y, view)


	if SL.opened then
		local want = SL.top and (SL.top[SL.at or 0] or SL.top[SL.live or 0])
		if want then
			SL.wantScroll, SL.scrollTries = max(0, min(y - view, want - GAP)), 0
			SL.opened = false
		end
	end


	if SL.wantScroll then
		W.ScrollTo(sc, SL.wantScroll)
		SL.scrollTries = SL.scrollTries + 1
		if sc:GetVerticalScroll() >= SL.wantScroll - 1 or SL.scrollTries > 8 then
			SL.wantScroll = nil
		else
			ns.After(0.05, function()
				local G = GF()
				if SL.frame:IsShown() and G and G.Layout then G.Layout() end
			end)
		end
	end
	return view
end
