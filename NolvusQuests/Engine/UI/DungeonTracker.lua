


























local ADDON, ns = (...), NolvusQuests
local UI, Theme, W, L = ns.UI, ns.Theme, ns.Widgets, ns.L
local floor, ceil, max, min, format, concat = math.floor, math.ceil, math.max, math.min, string.format, table.concat

local DT = {}
UI.DungeonTracker = DT

local DOT = " \194\183 "
local LINE, TITLE, HEAD = 18, 21, 30

local function TR() return UI.Trackers end
local function col(token, text) return "|c" .. Theme.Hex(token) .. tostring(text) .. "|r" end
local function inCombat() local C = ns.Compat; return C and C.InCombat and C.InCombat() or false end
local function hook(row, item, info) Theme.SkinHook("guideKindRow", row, item, info) end





local function headShown(v, m)
	if not v.docked then return true end
	local KD, En = ns.KindDungeon, ns.Engine
	local key = KD and En and En.GetGuide and KD.KeyOf(En.GetGuide())
	return not (key ~= nil and key == m.key)
end





local function section(parent)
	local s = CreateFrame("Frame", nil, parent)
	s.Lines, s.n = {}, 0
	return s
end


local function line(v, s)
	s.n = s.n + 1
	local r = s.Lines[s.n]
	if not r then
		r = CreateFrame("Frame", nil, s)
		r.Icon = W.Tex(r, "ARTWORK")
		r.Text = W.Text(r, "label", "text")
		r.Right = W.Text(r, "small", "textDim")
		r.Right:SetJustifyH("RIGHT")
		r.Dot = W.Tex(r, "ARTWORK", "disc-16", "warning")
		r.Dot:SetSize(5, 5)
		r.Chip = W.Chip(r)
		s.Lines[s.n] = r
		if v.frame and TR() then TR().AddText(v.frame, {}, { r.Text, r.Right }) end
	end
	r.Icon:Hide(); r.Dot:Hide(); r.Chip:Hide()
	r.Right:SetText("")
	Theme.Font(r.Text, "label")
	r.psH, r.psIndent, r.psIcon = LINE, 0, false
	return r
end

local function finish(s)
	for i = s.n + 1, #s.Lines do s.Lines[i]:Hide() end
end

function DT.Build(parent, pad, frame)
	local v = { parent = parent, pad = pad or 10, frame = frame }
	local h = CreateFrame("Frame", nil, parent)
	h.Icon = W.Tex(h, "ARTWORK", "icon-dungeon", "dungeon")
	h.Icon:SetSize(15, 15)
	h.Name = W.Text(h, "heading", "text")
	v.Head = h
	v.Loot = section(parent)
	v.Loot.Cards = {}
	v.Quests = section(parent)
	v.Quests.Label = W.Text(v.Quests, "heading", "text")
	v.Quests.Right = W.Text(v.Quests, "small", "textDim")
	v.Quests.Right:SetJustifyH("RIGHT")
	v.titles = { h.Name, v.Quests.Label }
	v.bodies = { v.Quests.Right }
	return v
end



local function card(v, i)
	local c = v.Loot.Cards[i]
	if not c then
		c = CreateFrame("Frame", nil, v.Loot)
		c.Face = CreateFrame("Frame", nil, c)
		c.Face:SetAllPoints(c)
		c.Face:SetFrameLevel(max(0, c:GetFrameLevel() - 1))
		Theme.Skin(c.Face, "inset")
		c.Wash = W.Tex(c.Face, "BORDER")
		c.Wash:SetAllPoints(c.Face)
		W.Painter(c.Wash, function(t) local r, g, b = Theme.Color("warning"); t:SetVertexColor(r, g, b, 0.13) end)
		c.Bar = W.Tex(c.Face, "ARTWORK", nil, "warning")
		c.Bar:SetWidth(2)
		c.Bar:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
		c.Bar:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
		c.Icon = W.Tex(c, "ARTWORK", "icon-collect", "item")
		c.Icon:SetSize(13, 13)
		c.Text = W.Text(c, "label", "text")
		c.Sub = W.Text(c, "small", "textDim")
		v.Loot.Cards[i] = c
		if v.frame and TR() then TR().AddText(v.frame, {}, { c.Text, c.Sub }) end
	end
	return c
end





local function objectiveText(o)
	local count = (o.max and o.max > 1 or o.cur) and format(" %d/%d", o.cur or 0, o.max or 1) or ""
	return (o.text or "") .. col(o.done and "success" or "text", count)
end

function DT.Paint(v, m, compact)
	v.model, v.compact = m, compact
	local h = v.Head
	h.Name:SetText(m.name or "")
	v.showHead = headShown(v, m)

	local loot = m.loot or {}
	for i, e in ipairs(loot) do
		local c = card(v, i)
		local item = col("item", e.itemName or "?")
		if e.how == "starts" then
			c.Text:SetText(format(L["Loot %s"], item))
			c.Sub:SetText(format(L["from %s: it starts a quest"], col("npc", e.boss or "")))
		elseif compact then
			c.Text:SetText(format(L["Loot %s"], item) .. DOT .. col("npc", e.boss or ""))
			c.Sub:SetText("")
		else
			c.Text:SetText(format(L["Loot %s"], item))
			c.Sub:SetText(format(L["from %s"], col("npc", e.boss or "")) .. DOT .. format(L["for %s"], e.questTitle or ""))
		end
	end
	v.Loot.cards = #loot
	for i = #loot + 1, #v.Loot.Cards do v.Loot.Cards[i]:Hide() end

	local q = v.Quests
	q.n = 0
	local done, total = 0, #(m.quests or {})

	q.total = total
	for _, quest in ipairs(m.quests or {}) do if quest.done then done = done + 1 end end
	q.Label:SetText(L["Quests here"])
	q.Right:SetText(format(L["%d of %d done"], done, total))
	if compact then

		for _, quest in ipairs(m.quests or {}) do
			for _, o in ipairs(quest.done and {} or quest.objectives) do
				if not o.done then
					local r = line(v, q)
					r.Text:SetText(objectiveText(o))
					if o.boss then r.Right:SetText(col(o.pending and "warning" or "npc", o.boss)) end
					r.Dot:SetShown(o.pending and true or false)
					hook(r, o, { kind = "objective", done = false })
				end
			end
		end
	elseif total > 0 and done == total then
		local r = line(v, q)
		r.psIcon = true
		r.Icon:SetTexture(Theme.Media("check")); W.Color(r.Icon, "success"); r.Icon:Show()
		r.Text:SetText(total == 1 and L["Its quest is ready to turn in: hand it in after the run"]
			or format(L["All %d quests ready to turn in: hand them in after the run"], total))
		r.psH = LINE + 4
		hook(r, m, { kind = "objective", done = true })
	else
		for _, quest in ipairs(m.quests or {}) do
			local r = line(v, q)
			r.psH = TITLE
			if quest.done then
				r.psIcon = true
				r.Icon:SetTexture(Theme.Media("check")); W.Color(r.Icon, "success"); r.Icon:Show()
				r.Text:SetText(col("textDim", quest.title or ""))
				W.SetChip(r.Chip, L["Ready to turn in"], "success")
				hook(r, quest, { kind = "objective", done = true })
			else
				Theme.Font(r.Text, "label")
				r.Text:SetText(col("quest", quest.title or ""))
				hook(r, quest, { kind = "objective", done = false })
				for _, o in ipairs(quest.objectives or {}) do
					local ro = line(v, q)
					ro.psIndent = 12
					ro.Text:SetText(objectiveText(o))
					if o.boss then ro.Right:SetText(col(o.pending and "warning" or "npc", o.boss)) end
					ro.Dot:SetShown(o.pending and true or false)
					hook(ro, o, { kind = "objective", done = o.done })
				end
			end
		end
	end
	finish(q)
end






local function layoutLines(s, width, pad, y, k)
	for i = 1, s.n do
		local r = s.Lines[i]
		local h = r.psH
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -y)
		r:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -y)
		h = floor(h * k + 0.5)
		r:SetHeight(h)
		local x = pad + r.psIndent
		if r.psIcon then
			r.Icon:SetSize(13, 13)
			r.Icon:ClearAllPoints()
			r.Icon:SetPoint("LEFT", r, "LEFT", x, 0)
			x = x + 19
		end
		r.Dot:ClearAllPoints()
		r.Dot:SetPoint("RIGHT", r, "LEFT", x - 4, 0)
		local right = 0
		if r.Chip:IsShown() then
			r.Chip:ClearAllPoints()
			r.Chip:SetPoint("RIGHT", r, "RIGHT", -pad, 0)
			right = r.Chip:GetWidth() + 8
		else
			local text = r.Right:GetText() or ""
			if text ~= "" then
				r.Right:ClearAllPoints()
				r.Right:SetPoint("RIGHT", r, "RIGHT", -pad, 0)


				local want = ceil(W.TextWidth(r.Right))
				local nameW = ceil(W.TextWidth(r.Text))
				local room = width - x - pad - 8
				local rw = min(want, max(floor(width * 0.45), room - nameW))
				r.Right:SetWidth(rw)
				right = rw + 8
			end
		end
		r.Text:ClearAllPoints()
		r.Text:SetPoint("LEFT", r, "LEFT", x, 0)
		r.Text:SetWidth(max(20, width - x - pad - right))
		r:Show()
		y = y + h
	end
	return y
end


local function claimed(name, f, width, h)
	local ran, mine = Theme.SkinHookValue("trackerPlace", name, f, width, h)
	return ran and mine == true
end

function DT.Layout(v, width, compact)
	local pad, m = v.pad, v.model
	if not m then return 0 end
	local k = max(1, v.frame and v.frame.psTextK or 1)
	local function s(n) return floor(n * k + 0.5) end
	local h = v.Head
	h:ClearAllPoints()
	h:SetPoint("TOPLEFT", v.parent, "TOPLEFT", 0, 0)
	h:SetPoint("TOPRIGHT", v.parent, "TOPRIGHT", 0, 0)
	h:SetHeight(s(HEAD))
	h.Icon:ClearAllPoints()
	h.Icon:SetPoint("LEFT", h, "LEFT", pad, 0)
	h.Name:ClearAllPoints()
	h.Name:SetPoint("LEFT", h.Icon, "RIGHT", 8, 0)
	h.Name:SetPoint("RIGHT", h, "RIGHT", -pad, 0)


	local pending, y, onCards = {}, 0, false
	local function put(name, sec, ph)
		sec:SetHeight(max(1, ph))
		if ph <= 0 then sec:Hide(); return end
		sec:Show()
		if claimed(name, sec, width, ph) then
			if name == "quests" then onCards = true end
			return
		end
		pending[#pending + 1] = { sec, y }
		y = y + ph
	end

	local ly = 0
	for i = 1, v.Loot.cards or 0 do
		local c = v.Loot.Cards[i]
		local two = c.Sub:GetText() ~= ""
		local ch = s(two and 38 or 24)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", v.Loot, "TOPLEFT", pad, -ly)
		c:SetPoint("TOPRIGHT", v.Loot, "TOPRIGHT", -pad, -ly)
		c:SetHeight(ch)
		c.Icon:ClearAllPoints()
		c.Icon:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -6)
		c.Text:ClearAllPoints()
		c.Text:SetPoint("TOPLEFT", c, "TOPLEFT", 29, -5)
		c.Text:SetPoint("RIGHT", c, "RIGHT", -8, 0)
		c.Sub:ClearAllPoints()
		c.Sub:SetPoint("TOPLEFT", c, "TOPLEFT", 29, -s(21))
		c.Sub:SetPoint("RIGHT", c, "RIGHT", -8, 0)
		c.Sub:SetShown(two)
		c:Show()
		ly = ly + ch + 4
	end
	put("loot", v.Loot, ly > 0 and ly + 4 or 0)

	local q = v.Quests
	local qy = 0
	local any = (q.total or 0) > 0
	if any and not compact then
		q.Label:ClearAllPoints()
		q.Label:SetPoint("TOPLEFT", q, "TOPLEFT", pad, -4)
		q.Right:ClearAllPoints()
		q.Right:SetPoint("TOPRIGHT", q, "TOPRIGHT", -pad, -5)
		qy = s(24)
	end
	q.Label:SetShown(any and not compact)
	q.Right:SetShown(any and not compact)
	qy = layoutLines(q, width, pad, qy, k)
	put("quests", q, qy > 0 and qy + 4 or 0)

	local shown = not onCards and v.showHead ~= false
	h:SetShown(shown)
	if v.frame then v.frame.psHeadless = onCards or nil end
	local base = shown and s(HEAD) or (onCards and 0 or 4)
	for _, p in ipairs(pending) do
		p[1]:ClearAllPoints()
		p[1]:SetPoint("TOPLEFT", v.parent, "TOPLEFT", 0, -(base + p[2]))
		p[1]:SetPoint("TOPRIGHT", v.parent, "TOPRIGHT", 0, -(base + p[2]))
	end
	return base + y
end





local frame, fv, sample
local deferred = false


local function windowShown()
	local F = rawget(_G, "NolvusQuestsGuideFrame")
	return F and F:IsShown() and true or false
end

local function enabled() return TR() == nil or TR().Get("dungeon", "enabled") ~= false end

local function wanted(m)
	if sample then return sample == "float" end
	if not m or windowShown() then return false end
	if not enabled() or ns.Hidden() then return false end
	return TR() == nil or TR().Allowed("dungeon") ~= false
end

local function compactSetting() return TR() ~= nil and TR().Get("dungeon", "compact") == true end

local function paint(m, force)
	if not frame then return end
	DT.Paint(fv, m, compactSetting())
	local width = frame.psWidth or frame:GetWidth()

	local cur = frame:GetHeight()
	local h = DT.Layout(fv, width, compactSetting())
	if not force and inCombat() and cur and cur > 1 and math.abs(cur - h) > 0.5 then
		deferred = true
		return
	end

	frame:SetHeight(frame.psHeadless and 1 or max(HEAD, h))
end

local function buildFrame()
	if frame or not (ns.Maps and ns.Maps.CompactFrame) then return end
	frame = ns.Maps.CompactFrame("NolvusQuestsDungeonTracker", "trackers.dungeon.pos", "TOPRIGHT", -220, -290)
	frame:SetSize(300, HEAD)
	fv = DT.Build(frame, 10, frame)
	if TR() then
		TR().Attach("dungeon", frame, { titles = fv.titles, bodies = fv.bodies,
			refresh = function() DT.Refresh() end,
			relayout = function() if frame:IsShown() and fv.model then paint(fv.model, true) end end })
	end
	frame:Hide()
end



function DT.NewSandbox(parent)
	local f = CreateFrame("Frame", nil, parent)
	f.psLight = true
	Theme.Skin(f, "window")
	f:SetSize(300, HEAD)
	local v = DT.Build(f, 10, f)
	local function fill(self)
		DT.Paint(v, DT.SHORT, compactSetting())
		self:SetHeight(max(HEAD, DT.Layout(v, self.psWidth or self:GetWidth(), compactSetting())))
	end
	f.Fill = fill
	if TR() then TR().Attach("dungeon", f, { titles = v.titles, bodies = v.bodies, sandbox = true, relayout = fill }) end
	return f
end



local OWN = { ["trackers.dungeon.enabled"] = true, ["trackers.dungeon.compact"] = true }
ns.On("SETTING_CHANGED", function(path)
	if path == "trackers.dungeon.pos" and frame then frame.Place() end
	if OWN[path] then DT.Refresh() end
end)

local function current()
	if sample then return DT.SAMPLE end
	local Dg = ns.Dungeons
	return Dg and Dg.Run and Dg.Run.Model() or nil
end

DT.Model = current




function DT.UseItem()
	if sample or not enabled() then return nil end
	local Dg = ns.Dungeons
	local m = Dg and Dg.Run and Dg.Run.Key() and Dg.Run.Model()
	local u = m and m.use and m.use[1]
	return u and u.item or nil
end

function DT.Refresh()
	local m = current()
	if not wanted(m) then
		if frame then frame:Hide() end
	else
		buildFrame()
	end
	if frame and wanted(m) then
		paint(m)
		frame:Show()
	end

	local GF = UI.GuideFrame
	if windowShown() and GF and GF.Render and (m or (GF.RegionShown and GF.RegionShown("tracker"))) then GF.Render() end
end


local pending = false
local function soon()
	if pending then return end
	pending = true
	ns.After(0.1, function()
		pending = false
		DT.Refresh()
	end)
end

ns.On("DUNGEON_RUN_CHANGED", soon)
ns.On("GUIDE_VISIBILITY", soon)
ns.On("GUIDE_SHOWN", soon)
ns.On("NOLVUSQUESTS_HIDDEN", soon)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if deferred then
		deferred = false
		if frame and frame:IsShown() and fv.model then paint(fv.model, true) end
	end
end)



DT.CARD_HEADS = { loot = L["Loot now"], quests = L["%s · quests"] }





DT.SAMPLE = {
	key = "wailing-caverns", name = "Wailing Caverns",
	loot = { { item = 9738, itemName = "Gem of Cobrahn", boss = "Lord Cobrahn", quest = 914, questTitle = "Leaders of the Fang", how = "item" } },
	quests = {
		{ id = 914, title = "Leaders of the Fang", done = false, objectives = {
			{ text = "Gem of Anacondra", cur = 1, max = 1, done = true, boss = "Lady Anacondra" },
			{ text = "Gem of Cobrahn", cur = 0, max = 1, done = false, boss = "Lord Cobrahn", pending = true },
			{ text = "Gem of Pythas", cur = 0, max = 1, done = false, boss = "Lord Pythas" },
			{ text = "Gem of Serpentis", cur = 0, max = 1, done = false, boss = "Lord Serpentis" } } },
		{ id = 1486, title = "Deviate Hides", done = false, objectives = { { text = "Deviate Hide", cur = 14, max = 20, done = false } } },
		{ id = 1491, title = "Smart Drinks", done = true, objectives = {} },
	},
	use = {},
}


DT.SHORT = {
	key = DT.SAMPLE.key, name = DT.SAMPLE.name, loot = DT.SAMPLE.loot,
	quests = { DT.SAMPLE.quests[1], DT.SAMPLE.quests[3] },
	use = {},
}



function DT.ShowSample(docked)
	sample = docked and "dock" or "float"
	DT.Refresh()
	return frame
end

function DT.HideSample()
	sample = nil
	DT.Refresh()
end





UI.GuideFrame.Part(function(GF)
	local PAD = 14
	GF.Bind(function(_, m) PAD = m.PAD end)


	function GF.RegionOverride()
		if not (GF.live and enabled()) or sample == "float" then return nil end
		return current() and { "tracker" } or nil
	end
	GF.RegisterRegion("tracker", {
		build = function(parent)
			local f = CreateFrame("Frame", nil, parent)
			f.psView = DT.Build(f, PAD)
			f.psView.docked = true
			return f
		end,
		model = function(view)
			local m = current()
			if not m then return nil end
			local covers = {}
			for gi in ipairs(view and view.goals or {}) do covers[gi] = gi end
			m.covers = covers
			return m
		end,
		paint = function(f, m, mode) DT.Paint(f.psView, m, mode == "compact") end,
		layout = function(f, m, width, mode)
			f.psView.pad = PAD
			return DT.Layout(f.psView, width, mode == "compact")
		end,
	})
end)
