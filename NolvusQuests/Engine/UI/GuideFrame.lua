



















































































local ADDON, ns = (...), NolvusQuests
local GF, partsOf, copies = { live = true }, {}, setmetatable({}, { __mode = "k" })
ns.UI.GuideFrame = GF
function GF.Part(fn)
	partsOf[#partsOf + 1] = fn
	fn(GF)
	for copy in pairs(copies) do fn(copy) end
end




function GF.Copy(parent, content, opts)
	local copy = { live = false, parent = parent, content = content, layoutChoice = opts and opts.layout }
	for _, fn in ipairs(partsOf) do fn(copy) end
	copy.Build()



	if copy.layoutChoice == nil then
		GF.copies = GF.copies or setmetatable({}, { __mode = "k" })
		GF.copies[copy] = true
	end
	copies[copy] = true
	return copy
end







GF.Part(function(GF)
	local Theme = ns.Theme
	function GF.Hook(surface, ...)
		if GF.layoutChoice == nil then return Theme.SkinHook(surface, ...) end
		return Theme.SkinHookFor(GF.layoutChoice, surface, ...)
	end
	function GF.HookValue(surface, ...)
		if GF.layoutChoice == nil then return Theme.SkinHookValue(surface, ...) end
		return Theme.SkinHookValueFor(GF.layoutChoice, surface, ...)
	end







	function GF.LookSpace(name, px, ...)
		local ran, v = GF.HookValue("guideSpace", name, px, ...)
		if ran and type(v) == "number" and v >= 0 then return v end
		return px
	end
	function GF.Space(name, px, ...)
		px = GF.LookSpace(name, px, ...)
		local key = GF.SPACE_KEYS[name]
		return key and GF.Gap(key, px) or px
	end
	GF.SPACE_KEYS = { upRow = "upRowHeight", lastRow = "lastRowHeight", tipGap = "tipSpace", tipPad = "tipPadding", xpRow = "xpRowHeight" }



	function GF.Gap(key, px)
		if ns.Get("ui.compact") then return px end
		local v = tonumber(ns.Get("guideWindow." .. key))
		if v and v >= 0 then return math.floor(v + 0.5) end
		return px
	end
end)

GF.Part(function(GF)
	local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
	local L = ns.L
	local floor, max, min, abs, type, ipairs = math.floor, math.max, math.min, math.abs, type, ipairs



	local PAD = 14
	local TAB_H = 28
	local NAV_H = 34
	local PROG_H = 26
	local ICON = 15
	local TEXT_X = PAD + ICON + 10
	local ROW_MIN = 24
	local CHECK = 18


	local ROW_PAD = 0
	local CHECK_IN = 0
	local CHECK_MID = false
	local UP_ROW = 24
	local UP_TOGGLE = 30


	local PICTURE_MAX_H = 160
	local PICTURE_ASPECT = 2



	local function placeCheck(r)
		r.Check:ClearAllPoints()
		if CHECK_MID then
			r.Check:SetPoint("RIGHT", r, "RIGHT", -(PAD - 3 + CHECK_IN), 0)
		else
			r.Check:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(PAD - 3 + CHECK_IN), -3 - ROW_PAD)
		end
	end




	local function readMetrics()
		local function k(key) return tonumber(ns.Get("guideWindow." .. key)) or 1 end
		local function px(key) return tonumber(ns.Get("guideWindow." .. key)) or 0 end
		PAD = max(4, Theme.Metric("guidePad", 14) + px("padding"))
		TAB_H = floor(Theme.Metric("guideTabs", 28) * k("tabHeight") + 0.5)
		NAV_H = floor(Theme.Metric("guideNav", 34) * k("navHeight") + 0.5)
		PROG_H = Theme.Metric("guideFoot", 26)
		ICON = floor(15 * k("glyphSize") + 0.5)
		TEXT_X = PAD + ICON + Theme.Metric("guideIconGap", 10)
		ROW_MIN = Theme.Metric("guideRow", 24)
		CHECK = floor(Theme.Metric("guideCheck", 18) * k("checkSize") + 0.5)
		ROW_PAD = Theme.Metric("guideRowPad", 0) + px("rowSpacing")
		CHECK_IN = Theme.Metric("guideCheckIn", 0)
		CHECK_MID = Theme.Metric("guideCheckMiddle", false) and true or false
		UP_ROW = floor(Theme.Metric("guideUpRow", 24) * k("upSize") + 0.5)
		UP_TOGGLE = floor(Theme.Metric("guideUpToggle", 30) * k("upSize") + 0.5)
	end
	local TAB_MAX_W = 150



	GF.XPROW = { h = 28, restH = 16, gap = 3, iconY = 6 }

	local F, strip, nav, body, card, person, after, along, upnext, empty, grip, band, banner, foot, goals
	local rows, upRows, alongRows, tabButtons, lines = {}, {}, {}, {}, {}

	local kindRows = {}
	GF.rows, GF.upRows, GF.alongRows, GF.tabs, GF.lines = rows, upRows, alongRows, tabButtons, lines
	GF.kindRows = kindRows
	local view
	local focusGroup
	local shownIndex, shownGuide, shownFocus
	local tipOpen = false
	local state = "none"
	local texts = {}
	local chrome = {}





	local bound, handed = {}, { parts = {}, sizes = {} }
	local function current()
		local p, m = handed.parts, handed.sizes
		p.F, p.strip, p.nav, p.body, p.card, p.person = F, strip, nav, body, card, person
		p.after, p.along, p.upnext, p.empty, p.grip, p.band = after, along, upnext, empty, grip, band
		p.banner, p.foot, p.goals = banner, foot, goals
		m.PAD, m.TAB_H, m.NAV_H, m.PROG_H, m.ICON, m.TEXT_X = PAD, TAB_H, NAV_H, PROG_H, ICON, TEXT_X
		m.ROW_MIN, m.CHECK, m.ROW_PAD, m.CHECK_IN, m.CHECK_MID, m.UP_ROW = ROW_MIN, CHECK, ROW_PAD, CHECK_IN, CHECK_MID, UP_ROW
		m.UP_TOGGLE, m.PICTURE_MAX_H, m.PICTURE_ASPECT, m.TAB_MAX_W = UP_TOGGLE, PICTURE_MAX_H, PICTURE_ASPECT, TAB_MAX_W
		return p, m
	end
	local function handOver()
		local p, m = current()
		for i = 1, #bound do bound[i](p, m) end
	end


	function GF.Bind(fn)
		bound[#bound + 1] = fn
		fn(current())
	end








	GF.OFF_ROUTE_NUDGE = 3


	GF.offRouteClosed = nil
	GF.CONTENT = { "GetGuide", "GetTabs", "GetStepIndex", "GetLiveStep", "GetStepCount", "GetStepView", "StepNumber", "StepTotal",
		"StepPasses", "GetProgress", "GetAlong", "GetWhileHereList", "LeftOutHere", "Pace", "XPStats", "RestParts", "Target" }
	local DERIVED = GF.live and {
		Pace = function()
			local Lv = ns.Levels
			return Lv and Lv.Pace and Lv.Pace() or nil
		end,
		XPStats = function()
			local Q = ns.QoL
			if not (Q and Q.GetXPStats) then return nil end
			local ok, stats = pcall(Q.GetXPStats)
			return ok and stats or nil
		end,
		RestParts = function()
			local Q = ns.QoL
			return Q and Q.Rest and Q.Rest.Parts and Q.Rest.Parts() or nil
		end,



		Target = function()
			local nav, E = ns.Nav, ns.Engine
			if nav and nav.GetTarget then return nav.GetTarget() end
			return E and E.GetWaypoint and E.GetWaypoint() or nil
		end,
	} or nil
	local provider = GF.content
	local function Engine() return provider or ns.Engine end
	local function Derived() return provider or DERIVED end
	function GF.UseContent(c)
		provider, GF.content = c, c
	end
	local function compact() return ns.Get("ui.compact") and true or false end
	local function transparent() return ns.Get("ui.style") == "transparent" end


	local function T(parent, role, color, layer)
		local fs = W.Text(parent, role, color, layer)
		texts[#texts + 1] = fs
		if F and transparent() then Theme.SetOutline(fs, GF.Outline()) end
		return fs
	end
	GF.Text = T









	GF.LOOK = {
		tabs = true, tabStyle = "underline", tabHeight = 1, navHeight = 1, stepCount = true, guideTitle = true, skipButton = true, reportButton = true, allStepsButton = false,


		lookupButton = true, settingsButton = false, quickSettingsButton = false, handInButton = false, chooseGuideButton = false,
		barTextSize = 1, stepNumberSize = 1, titleSize = 1, goalSize = 1, detailSize = 1, noteSize = 1, upSize = 1,
		outline = "outline", padding = 0, rowSpacing = 0, lineSpacing = 0, glyphSize = 1, checkSize = 1,
		targetBar = true, targetBarColor = false, targetBarWidth = 2,
		progress = true, progressPct = true, progressHeight = 3, progressColor = false, pace = true,


		xpLine = true, stillToDo = true,



		questLogNotices = true,


		offRouteDungeons = true,
		bgColor = false, bgOpacity = false, border = true, idleAlpha = 1, combatAlpha = 0.35, veil = 0.68, shade = 0.2,
		stepAnim = true, animSpeed = 1, foldAnim = true, rules = true, hideTaxi = false, leftOut = true, lastSteps = 0,




		stepSpace = false, titleSpace = false, tipSpace = false, tipPadding = false, upRowHeight = false, lastRowHeight = false, xpRowHeight = false,


		journeyStyle = "inside",



		foldDone = false,


		bannerLinks = "under",
	}
	if GF.live then
		ns.RegisterDefaults("guideWindow", GF.LOOK)



		if ns.RegisterMigration then
			ns.RegisterMigration("handinRowGone", function(s)
				if type(s.guideWindow) == "table" then s.guideWindow.handinRow = nil end
			end)
		end
	end

	function GF.On(key) return ns.Get("guideWindow." .. key) ~= false end




	function GF.KindHas(part, key)
		local E, K = GF.Engine(), ns.GuideKinds
		local kind = E and E.GuideKind and E.GuideKind() or "leveling"
		if K and not K.Has(kind, part, E and E.GetGuide and E.GetGuide()) then return false end
		return key == nil or GF.On(key)
	end
	function GF.Num(key) return tonumber(ns.Get("guideWindow." .. key)) or GF.LOOK[key] end

	function GF.Rgb(key)
		local c = ns.Get("guideWindow." .. key)
		if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3] end
		return nil
	end



	function GF.Outline()
		local o = ns.Get("guideWindow.outline")
		if o == "thick" then return "thick" end
		return o ~= "shadow"
	end






	GF.SIZE_KEYS = { title = "titleSize", goal = "goalSize", detail = "detailSize", note = "noteSize", up = "upSize", bar = "barTextSize",
		count = { "barTextSize", "stepNumberSize" } }
	GF.sized = setmetatable({}, { __mode = "k" })
	GF.spaced = setmetatable({}, { __mode = "k" })
	GF.sizedAt = setmetatable({}, { __mode = "k" })




	GF.numFit = setmetatable({}, { __mode = "k" })

	function GF.SizeOne(fs)
		local key = GF.sized[fs] and GF.SIZE_KEYS[GF.sized[fs]]
		local k = 1
		if type(key) == "table" then
			for _, n in ipairs(key) do k = k * GF.Num(n) end
		elseif key then
			k = GF.Num(key)
		end
		k = k * (GF.numFit[fs] or 1)
		local gap = GF.Num("lineSpacing")
		local at = GF.sizedAt[fs]
		if (at and (at[1] ~= k or at[2] ~= gap)) or (not at and (k ~= 1 or gap ~= 0)) then
			if Theme.SetFontScale then Theme.SetFontScale(fs, k) end
			local base = GF.spaced[fs]
			if base and fs.SetSpacing then fs:SetSpacing(base + gap) end
			GF.sizedAt[fs] = { k, gap }
		end
	end


	function GF.SizeAs(fs, group, spacing)
		GF.sized[fs] = group
		if spacing then GF.spaced[fs] = spacing end
		GF.SizeOne(fs)
		return fs
	end

	function GF.ApplyFonts()
		for fs in pairs(GF.sized) do GF.SizeOne(fs) end
	end









	local MARK_WASH = 0.16
	local function markWash() return GF.Shows and GF.Shows("markWash", false) or false end
	local function litShare() return Theme.House("lit") or (markWash() and MARK_WASH) or nil end

	function GF.PaintMark(t)
		local r, g, b = GF.Rgb("targetBarColor")
		if r then t:SetVertexColor(r, g, b, 1) else t:SetVertexColor(Theme.Color("accent")) end
		t:SetWidth(GF.Num("targetBarWidth"))
		local washed = markWash() and not transparent()
		t:SetAlpha(GF.On("targetBar") and not washed and 1 or 0)
		local lit = t.psLit
		if not lit then return end
		if not r then r, g, b = Theme.Color("accent") end
		local a = GF.On("targetBar") and not transparent() and litShare() or 0
		if lit.SetGradient and CreateColor then
			lit:SetVertexColor(1, 1, 1, 1)
			lit:SetGradient("HORIZONTAL", CreateColor(r, g, b, a), CreateColor(r, g, b, 0))
		else
			lit:SetVertexColor(r, g, b, a * 0.6)
		end
	end




	function GF.ShowMark(r, on)
		on = on and true or false
		local mark = r.Mark
		mark:SetShown(on)
		local lit = mark.psLit
		if on and not lit and litShare() then
			lit = r:CreateTexture(nil, "BACKGROUND", nil, 1)
			lit:SetTexture(Theme.Media("white"))
			local _, _, _, _, top = mark:GetPoint(1)
			local _, _, _, _, bottom = mark:GetPoint(2)
			lit:SetPoint("TOPLEFT", r, "TOPLEFT", 0, top)
			lit:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, bottom)
			mark.psLit = lit
			GF.PaintMark(mark)
		end



		if lit then lit:SetShown(on and not rawget(r, "psKitLit")) end
	end




	function GF.MarkRow(r, on)
		if not rawget(r, "Mark") then
			if not on then return end
			local m = r:CreateTexture(nil, "ARTWORK")
			m:SetTexture(Theme.Media("white"))
			m:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -3)
			m:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 3)
			r.Mark = m
			W.Painter(m, GF.PaintMark)
		end
		GF.ShowMark(r, on)
	end


	function GF.PaintProgressFill(t)
		local r, g, b = GF.Rgb("progressColor")
		if r then t:SetVertexColor(r, g, b, 1) else t:SetVertexColor(Theme.Color("accent")) end
	end



	function GF.GlyphY()
		return 12 + ROW_PAD + floor((GF.Num("goalSize") - 1) * 7 + 0.5)
	end


	function GF.Dur(d)
		return d / max(0.25, GF.Num("animSpeed"))
	end






	local function targetOf()
		local d = Derived()
		return d.Target and d.Target() or nil
	end

	local function isTarget(p, t)
		if not (t and p and p.x and p.map) then return false end
		return t.map == p.map and abs((t.x or -1) - p.x) < 0.05 and abs((t.y or -1) - p.y) < 0.05
	end

	local function tooltipAnchor()
		local x = F:GetCenter()
		local sw = UIParent:GetWidth()
		return (x and sw and x * F:GetEffectiveScale() > sw * UIParent:GetEffectiveScale() / 2) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
	end
	GF.TooltipAnchor = tooltipAnchor




	function GF.RecipeItem(goal)
		if not goal then return nil end
		if goal.t == "craft" then return type(goal.item) == "number" and goal.item or nil end
		if goal.t == "learn" and type(goal.makes) == "number" then
			local E = Engine()
			return E and E.GuideKind and E.GuideKind() == "profession" and goal.makes or nil
		end
		return nil
	end
	function GF.RecipeSpell(goal)
		local spell = goal and goal.spell
		if type(spell) ~= "number" then return nil end
		if goal.t == "craft" then return spell end
		if goal.t == "learn" then
			local E = Engine()
			return E and E.GuideKind and E.GuideKind() == "profession" and spell or nil
		end
		return nil
	end




	GF.STATION_ART = { { "Anvil", 2018 }, { "Forge", 2656 }, { "Cooking Fire", 818 } }
	function GF.StationArt(goal)
		local name = goal and goal.subject
		if type(name) ~= "string" then return nil end
		local E, GT, C = Engine(), ns.GuideTexts, ns.Compat
		local guide = E and E.GetGuide and E.GetGuide()
		local pack = guide and guide.pack
		for _, s in ipairs(GF.STATION_ART) do
			if name == s[1] or (pack and GT and GT.PackText and GT.PackText(pack, s[1]) == name) then
				return C.SpellIcon and C.SpellIcon(s[2]) or nil
			end
		end
		return nil
	end





	GF.SKILL_ART = { [356] = { item = 6256 }, [129] = { item = 1251 }, [633] = { item = 5060 }, [185] = { spell = 818 } }
	function GF.SkillArt(goal)
		local C, KC = ns.Compat, ns.KindCraft
		if not goal then return nil end
		local line = goal.skillLine
		local p = type(goal.progress) == "table" and goal.progress or nil
		local tier = KC and KC.TierItem and KC.TierItem(line, goal.level or (p and p.max))
		local icon = tier and C.ItemIcon and C.ItemIcon(tier)
		if icon then return icon end
		local a = GF.SKILL_ART[line or 0]
		if a then
			icon = (a.item and C.ItemIcon and C.ItemIcon(a.item)) or (a.spell and C.SpellIcon and C.SpellIcon(a.spell))
			if icon then return icon end
		end
		local E = Engine()
		local g = E and E.GetGuide and E.GetGuide()
		local item = g and type(g.collects) == "table" and g.collects[1]
		return type(item) == "number" and C.ItemIcon and C.ItemIcon(item) or nil
	end






	function GF.GoalIcon(goal)
		local C = ns.Compat
		if not goal then return nil end

		if goal.art then return goal.art end
		local recipe = GF.RecipeSpell(goal)
		if recipe then
			local item = GF.RecipeItem(goal)
			return (item and C.ItemIcon and C.ItemIcon(item)) or (C.SpellIcon and C.SpellIcon(recipe)) or nil
		end
		local E = Engine()
		if not (E and E.GuideKind and E.GuideKind() == "profession") then return nil end
		local t, item = goal.t, type(goal.item) == "number" and goal.item or nil
		if item and (t == "collect" or t == "buy" or t == "auction" or t == "use" or t == "equip") then
			return C.ItemIcon and C.ItemIcon(item) or nil
		end

		if (t == "cast" or t == "buff" or t == "spec") and type(goal.spell) == "number" then return C.SpellIcon and C.SpellIcon(goal.spell) or nil end


		if t == "goto" then return GF.StationArt(goal) end

		if t == "skill" then return GF.SkillArt(goal) end
		return nil
	end

	local function goalTooltip(row)

		if row.psTipFn then return row.psTipFn(row) end
		local goal = row.psGoal
		if not goal then return end
		local lines = {}
		local id = "  |c" .. Theme.Hex("textMuted") .. "#"
		local detail = UI.GoalDetail(goal)
		if detail then lines[#lines + 1] = detail end

		if goal.colourNote then lines[#lines + 1] = goal.colourNote end

		if row.psWhereTip then lines[#lines + 1] = { row.psWhereTip, Theme.Color("textDim") } end


		if row.psSubTip then lines[#lines + 1] = { row.psSubTip, Theme.Color("textDim") } end
		if goal.quest then
			local title = UI.QuestTitle(goal.quest) or (goal.subjectKind == "quest" and goal.subject) or nil
			lines[#lines + 1] = { left = L["Quest"], right = title and (title .. id .. goal.quest .. "|r") or ("#" .. goal.quest) }
			local new = ns.NewQuests and ns.NewQuests.TooltipText(goal.quest)
			if new then lines[#lines + 1] = { new, Theme.Accent() } end

			local Lk = ns.Lookup
			local chain = Lk and Lk.ChainTooltipText and Lk.ChainTooltipText(goal.quest)
			if chain then lines[#lines + 1] = { chain, Theme.Color("textDim") } end

			local dungeon = ns.Dungeons and ns.Dungeons.MarkTooltip and ns.Dungeons.MarkTooltip(goal.quest)
			if dungeon then lines[#lines + 1] = { dungeon, Theme.Accent() } end
		end
		if goal.npc then
			local name = goal.subjectKind == "npc" and goal.subject or goal.npcName
			lines[#lines + 1] = { left = L["NPC"], right = name and (name .. id .. goal.npc .. "|r") or ("#" .. goal.npc) }
		end

		local recipeItem = GF.RecipeItem(goal)
		local tipItem = recipeItem or (goal.item and goal.subjectKind == "item" and goal.item) or nil
		local itemTip = tipItem and W.ItemTip and W.TooltipLines

		local recipe = not itemTip and W.RecipeTip and W.TooltipLines and GF.RecipeSpell(goal) or nil

		local Eng = Engine()
		local spellTip = not (itemTip or recipe) and (goal.t == "cast" or goal.t == "buff") and type(goal.spell) == "number"
			and W.SpellTip and W.TooltipLines and Eng and Eng.GuideKind and Eng.GuideKind() == "profession" and goal.spell or nil
		if goal.item and not itemTip then
			lines[#lines + 1] = { left = L["Item"], right = "#" .. goal.item }
		end
		if goal.map and goal.x then
			lines[#lines + 1] = { left = L["Location"], right = UI.PlaceLocation(goal) or "" }
		end


		local E = Engine()
		local gate = goal.t == "accept" and view and E and E.AcceptGate and E.AcceptGate(view.index, goal.index)
		if gate then
			if gate.level then
				local text = L["Requires level %d"]:format(gate.level)
				lines[#lines + 1] = { left = L["Level"], right = gate.short and ("|c" .. Theme.Hex("danger") .. text .. "|r") or text }
			end
			if #gate.needs > 0 then
				lines[#lines + 1] = { left = L["Needs"], right = "|c" .. Theme.Hex("danger") .. table.concat(gate.needs, ", ") .. "|r" }
			end
		end
		local rewards = UI.GoalRewards(goal)
		if rewards then lines[#lines + 1] = { left = L["Reward"], right = rewards } end

		if goal.quest and not (goal.t == "turnin" and goal.status == "done") then UI.UnlockLines(goal.quest, lines) end
		if goal.skippedWith then lines[#lines + 1] = L["Left out because you skipped %s"]:format(ns.Quoted(goal.skippedWith)) end
		local p = goal.progress
		if type(p) == "table" and p.kind == "skill" and p.max then
			lines[#lines + 1] = { left = L["Skill"], right = string.format("%s%d/%d", p.label and (p.label .. "  ") or "", p.cur or 0, p.max) }
		elseif type(p) == "table" and p.kind == "rep" and p.max then
			local right = string.format("%s%d/%d", p.label and (p.label .. "  ") or "", p.cur or 0, p.max)
			if goal.standingName then right = right .. "  \226\128\186  " .. goal.standingName end
			lines[#lines + 1] = { left = L["Reputation"], right = right }
		else
			local text = UI.GoalProgress(goal)
			if text then lines[#lines + 1] = { left = L["Progress"], right = text } end
		end

		if goal.spell and not (recipe or spellTip or GF.RecipeSpell(goal)) then lines[#lines + 1] = { left = L["Spell"], right = "#" .. goal.spell } end
		if goal.achievement then
			lines[#lines + 1] = { left = L["Achievement"], right = "#" .. goal.achievement .. (goal.criteria and ("  \194\183  " .. L["criterion"] .. " " .. goal.criteria) or "") }
		end
		if type(goal.alternatives) == "number" and goal.alternatives > 0 then
			lines[#lines + 1] = goal.alternatives == 1 and L["1 other nearby; the arrow button switches to it."]
				or string.format(L["%d others nearby; the arrow button switches to the next."], goal.alternatives)
		elseif type(goal.spots) == "number" and goal.spots > 1 then
			lines[#lines + 1] = string.format(L["%d spawn spots; the arrow button (or a click on the arrow) moves to the next."], goal.spots)
		end
		local ar, ag, ab = Theme.Accent()
		if goal.x and goal.map and ns.Nav and ns.Nav.SetTarget then
			lines[#lines + 1] = { L["Click to point the arrow here"], ar, ag, ab }
		end

		if ns.QuestClickTips then ns.QuestClickTips(goal.quest, lines) end
		if goal.unavailable == "skipped" then
			lines[#lines + 1] = { L["Right-click to bring this quest back"], ar, ag, ab }
		elseif goal.quest and goal.status ~= "done" then
			lines[#lines + 1] = { L["Right-click to tick it done or skip this quest"], ar, ag, ab }
		elseif goal.tickable and goal.status ~= "skipped" then
			if goal.ticked then
				lines[#lines + 1] = { L["Right-click to untick"], ar, ag, ab }
			elseif goal.status ~= "done" then
				lines[#lines + 1] = { L["Right-click to tick it done"], ar, ag, ab }
			end
		end
		if goal.optional and goal.status ~= "done" then
			lines[#lines + 1] = goal.dismissed and L["Skipped. Undo brings it back."] or L["Optional: not needed for the route. Skip it if you pass on it."]
		end
		if itemTip then
			W.ItemTip(row, tipItem, function(tip)
				tip:AddLine(" ")
				tip:AddLine(goal.text or "", 1, 1, 1, true)
				W.TooltipLines(tip, lines)
			end, tooltipAnchor())
			return
		end
		if recipe then
			W.RecipeTip(row, recipe, function(tip)
				tip:AddLine(" ")
				tip:AddLine(goal.text or "", 1, 1, 1, true)
				W.TooltipLines(tip, lines)
			end, tooltipAnchor())
			return
		end
		if spellTip then
			W.SpellTip(row, spellTip, function(tip)
				tip:AddLine(" ")
				tip:AddLine(goal.text or "", 1, 1, 1, true)
				W.TooltipLines(tip, lines)
			end, tooltipAnchor())
			return
		end
		if #lines == 0 then return end
		W.Tooltip(row, tooltipAnchor(), goal.text or "", lines)
	end


	local function pointAt(p, label)
		local nav = ns.Nav
		if p and p.x and p.map and nav and nav.SetTarget then
			nav.SetTarget(p.map, p.x, p.y, label, p.f, nil, p.z)
			GF.UpdateTargets()
		end
	end






	local function toggleGoal(row)
		local E, goal = Engine(), row.psGoal
		if E and E.ToggleGoal and goal and goal.tickable and view then E.ToggleGoal(view.index, goal.index) end
	end



	local function skipGoal(row)
		local E, goal = Engine(), row.psGoal
		if not (E and goal and view) then return end
		if goal.unavailable == "skipped" and E.SkipQuest then return E.SkipQuest(goal.quest, false) end
		if E.SkipGoal and goal.optional then E.SkipGoal(view.index, goal.index) end
	end






	local function rowMenu(row)
		local E, goal = Engine(), row.psGoal
		if not (E and goal and goal.quest and E.SkipQuest) then return false end
		if goal.unavailable == "skipped" then
			E.SkipQuest(goal.quest, false)
			return true
		end
		local items = {}
		if goal.tickable and goal.status ~= "done" or goal.ticked then
			items[#items + 1] = { text = goal.ticked and L["Untick"] or L["Tick it done"], icon = "check", onClick = function() toggleGoal(row) end }
		end
		local show = ns.QuestLogMenuItem and ns.QuestLogMenuItem(goal.quest)
		if show then items[#items + 1] = show end
		local AU = UI.AuctionBuys
		if AU and AU.CanBuyGoal(goal) then
			items[#items + 1] = { text = L["Auction house buys"], icon = "icon-buy", onClick = AU.Show }
		end


		local free = ns.Free and ns.Free.RowItems(goal.quest)
		if free then
			for _, it in ipairs(free) do items[#items + 1] = it end
		else

			local tip = L["This quest and the ones that follow from it are skipped, in every guide. Right-click it again to bring it back."]
			local loses = E.SkipLoses and UI.SkipLosesText(E.SkipLoses(goal.quest))
			if loses then tip = tip .. " " .. loses end
			items[#items + 1] = { text = L["Skip this quest"], icon = "skip", tip = tip,
				onClick = function() E.SkipQuest(goal.quest, true) end }
		end
		local link = ns.QuestLinkMenuItem and ns.QuestLinkMenuItem(goal.quest)
		if link then items[#items + 1] = link end
		W.ShowMenu(row, items)
		return true
	end






	function GF.AimGoal(goal)
		local E, nav = Engine(), ns.Nav
		if not (goal and goal.index and view and E and E.AimGoal and E.GetStepIndex and E.GetStepIndex() == view.index) then return false end
		local aimed, why, title = E.AimGoal(view.index, goal.index)
		if not (aimed or why == "accept") then return false end
		if nav and nav.ReleaseTarget then nav.ReleaseTarget() end
		GF.UpdateTargets()
		if why == "accept" then
			local message = string.format(L["Take %s first"], ns.Quoted(title) or "")
			if UIErrorsFrame and UIErrorsFrame.AddMessage then
				UIErrorsFrame:AddMessage(message, 1, 0.82, 0)
			else
				ns.Print(message)
			end
		end
		return true
	end

	local function rowClick(row, button)
		local goal = row.psGoal
		if not goal then return end

		if ns.QuestRowClick and ns.QuestRowClick(goal.quest, button) then return end
		if button == "RightButton" then
			if not rowMenu(row) then toggleGoal(row) end
			return
		end

		if not GF.AimGoal(goal) then pointAt(goal, goal.text) end
	end

	local function rowEnter(row)
		local goal = row.psGoal
		if goal and ((goal.x and goal.map) or goal.tickable or row.psTipFn) then row.Hover:Show() end
		goalTooltip(row)
		GF.HoverIn()
		GF.BarWake()
	end

	local function rowLeave(row)
		row.Hover:Hide()
		W.HideTooltip(row)
	end




	local function buildRow(parent)
		local r = CreateFrame("Button", nil, parent)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
		r.Hover = r:CreateTexture(nil, "BACKGROUND")
		r.Hover:SetTexture(Theme.Media("white"))
		r.Hover:SetAllPoints(r)
		W.Painter(r.Hover, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
		r.Hover:Hide()


		r.Mark = r:CreateTexture(nil, "ARTWORK")
		r.Mark:SetTexture(Theme.Media("white"))
		r.Mark:SetWidth(2)
		r.Mark:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -3)
		r.Mark:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 3)
		W.Painter(r.Mark, GF.PaintMark)
		r.Mark:Hide()
		r.Icon = r:CreateTexture(nil, "ARTWORK")
		r.Icon:SetSize(ICON, ICON)
		r.Icon:SetPoint("CENTER", r, "TOPLEFT", PAD + ICON / 2, -GF.GlyphY())
		r.Text = GF.SizeAs(T(r, "goal", "text"), "goal", 0)
		r.Text:SetWordWrap(true)
		r.Text:SetJustifyV("TOP")
		r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", TEXT_X, -4 - ROW_PAD)
		r.Sub = GF.SizeAs(T(r, "small", "textMuted"), "detail", 0)
		r.Sub:SetWordWrap(true)
		r.Sub:SetJustifyV("TOP")
		r.Check = W.Checkbox(r, function(c)


			c:SetChecked(c.psChecked)
			toggleGoal(r)
		end)
		if transparent() then
			r.Check.psOnWorld = true
			Theme.Repaint(r.Check)
		end
		r.Check:SetScript("OnEnter", function(c)
			local goal = r.psGoal
			local tip = not goal and "" or (goal.ticked and L["Untick"]) or (goal.status == "done" and L["Done"]) or L["Tick it done"]
			W.Tooltip(c, "ANCHOR_TOP", tip, goal and goal.status == "done" and not goal.ticked and { L["The game counts this one itself."] } or nil)
			GF.HoverIn()
		end)
		r.Check:SetScript("OnLeave", function(c) W.HideTooltip(c) end)

		r.Skip = CreateFrame("Button", nil, r)
		r.Skip:SetHeight(18)
		W.Hover(r.Skip, 0.7)
		r.Skip.Label = T(r.Skip, "small", "textDim")
		r.Skip.Label:SetPoint("CENTER", r.Skip, "CENTER", 0, 0)
		r.Skip:SetScript("OnClick", function() skipGoal(r) end)
		r.Skip:SetScript("OnEnter", function(b)
			W.Color(b.Label, "text")
			local goal = r.psGoal
			local back = goal and (goal.dismissed or goal.unavailable == "skipped")
			W.Tooltip(b, "ANCHOR_TOP", back and L["Bring it back"] or L["Skip this optional goal"],
				{ back and L["It leads the arrow again."] or L["The arrow moves on; Undo brings it back."] })
			GF.HoverIn()
		end)
		r.Skip:SetScript("OnLeave", function(b)
			W.Color(b.Label, "textDim")
			W.HideTooltip(b)
		end)
		r.Skip:Hide()


		r.Share = CreateFrame("Button", nil, r)
		r.Share:SetHeight(18)
		W.Hover(r.Share, 0.7)
		r.Share.Label = T(r.Share, "small", "textDim")
		r.Share.Label:SetPoint("CENTER", r.Share, "CENTER", 0, 0)
		r.Share:SetScript("OnClick", function(b)
			local P, goal = ns.Party, r.psGoal
			if P and goal and goal.quest then P.Share(goal.quest) end
		end)
		r.Share:SetScript("OnEnter", function(b)
			W.Color(b.Label, "text")
			W.Tooltip(b, "ANCHOR_TOP", L["Share with your party"], { L["Not on it: %s"]:format(table.concat(b.psNames or {}, ", ")) })
			GF.HoverIn()
		end)
		r.Share:SetScript("OnLeave", function(b)
			W.Color(b.Label, "textDim")
			W.HideTooltip(b)
		end)
		r.Share:Hide()



		r.Check:SetSize(CHECK, CHECK)
		placeCheck(r)
		Theme.Repaint(r.Check)



		r.Alt = W.IconButton(r, "reload", 20, nil, function()
			local E, goal = Engine(), r.psGoal
			if not (E and goal and view) then return end
			if type(goal.alternatives) == "number" and goal.alternatives > 0 then
				if E.CycleCandidate then E.CycleCandidate(view.index, goal.index) end
			elseif E.CycleSpot then
				E.CycleSpot(view.index, goal.index)
			end
			local nav = ns.Nav
			if nav and nav.ReleaseTarget and E.GetStepIndex and E.GetStepIndex() == view.index then
				nav.ReleaseTarget()
				GF.UpdateTargets()
			end
		end, 11)
		r.Alt.psOnEnter = function(b)
			local goal = r.psGoal
			if goal and not (type(goal.alternatives) == "number" and goal.alternatives > 0) and type(goal.spots) == "number" then
				W.Tooltip(b, "ANCHOR_TOP", L["Next spot"], { string.format(L["%d spots in this area"], goal.spots) })
			else
				local n = goal and goal.alternatives or 0
				W.Tooltip(b, "ANCHOR_TOP", L["Choose another"], { n == 1 and L["1 other nearby"] or string.format(L["%d others nearby"], n) })
			end
			GF.HoverIn()
		end
		r.Alt:Hide()
		r:SetScript("OnClick", rowClick)
		r:SetScript("OnEnter", rowEnter)
		r:SetScript("OnLeave", rowLeave)
		return r
	end
	function GF.NewGoalRow(parent)
		local r = buildRow(parent)
		kindRows[#kindRows + 1] = r
		return r
	end

	local function goalRow(i)
		local r = rows[i]
		if r then return r end
		r = buildRow(goals.Child)
		rows[i] = r
		return r
	end



	local BAR_ROW, BAR_THICK = 13, 3

	local function rowBar(r)
		local b = r.psBar
		if b then return b end
		b = CreateFrame("Frame", nil, r)
		b:SetHeight(BAR_ROW)
		b.Label = T(b, "small", "textDim")
		b.Label:SetPoint("LEFT", b, "LEFT", 0, 0)
		b.Track = b:CreateTexture(nil, "ARTWORK")
		b.Track:SetTexture(Theme.Media("white"))
		b.Track:SetHeight(BAR_THICK)
		b.Track:SetPoint("RIGHT", b, "RIGHT", 0, 0)
		W.Painter(b.Track, function(t) t:SetVertexColor(Theme.Wash("track")) end)
		b.Fill = b:CreateTexture(nil, "OVERLAY")
		b.Fill:SetTexture(Theme.Media("white"))
		b.Fill:SetHeight(BAR_THICK)
		b.Fill:SetPoint("LEFT", b.Track, "LEFT", 0, 0)
		b.Fill:SetWidth(0.01)
		r.psBar = b
		return b
	end














	local function paintRow(r, goal, pop, sameStep, current, noParty, noMissing, noEscort, who, aside, questHex, noFinder, noReason)
		local sameGoal = sameStep and r.psGoal and r.psGoal.index == goal.index and r.psGoal.t == goal.t
		r.psGoal = goal
		r.psWhereTip = nil
		local status = goal.status
		local done = status == "done"
		local skipped = status == "skipped"

		local art = not (done or skipped or goal.dismissed) and GF.GoalIcon(goal) or nil
		if art then
			r.Icon:SetTexture(art)
			r.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			W.Uncolor(r.Icon)
			r.Icon:SetVertexColor(1, 1, 1, 1)
		else
			r.Icon:SetTexture(done and Theme.Media("check") or (goal.dismissed and Theme.Media("skip")) or Theme.VerbIcon(goal.t))
			r.Icon:SetTexCoord(0, 1, 0, 1)
			if skipped then
				W.Color(r.Icon, "textMuted", 0.8)
			else

				W.Color(r.Icon, done and "success" or (current and "accent" or "textDim"))
			end
		end

		r.psKitLit = Theme.KitRowLit(r, current and not done and not skipped and not transparent(), nil, GF.LookSpace("litInset", Theme.Metric("guideLitInset", 4))) or nil




		local cnt, full = nil, false
		local prof = Engine() and Engine().GuideKind and Engine().GuideKind() == "profession"
		if not skipped then
			cnt = goal.countText
			if cnt then
				full = done or goal.countFull
			elseif prof then
				cnt = UI.GoalProgress(goal)
				full = cnt and (done or (goal.progress.cur or 0) >= goal.progress.max)
			end
		end
		r.psCountText = cnt


		local said = goal
		if prof and goal.t == "train" then
			said = setmetatable({ subjectKind = false }, { __index = goal })
		elseif prof and goal.subjectKind == "spell" and GF.RecipeSpell(goal) and GF.RecipeItem(goal) then
			said = setmetatable({ subjectKind = "item" }, { __index = goal })
		end
		UI.SetCounted(r.Text, UI.GoalLine(said, questHex, true, cnt ~= nil))
		if cnt then
			local c = r.psCountCol
			if not c then
				c = r:CreateFontString(nil, "OVERLAY")
				c:SetJustifyH("RIGHT")
				r.psCountCol = c
			end
			c:SetFont(r.Text:GetFont())
			c:SetText(cnt)
			W.Color(c, full and "success" or "textDim")
			c:Show()
		elseif r.psCountCol then
			r.psCountCol:Hide()
		end





		local warn = goal.pinOpen and not done and not skipped
		W.Color(r.Text, (done or skipped) and "textMuted" or (warn and "warning" or (goal.accent and "accent") or (aside and "textDim" or "text")))
		local sub = UI.GoalSubline(goal, person.Where:IsShown() and person.psPlace and person.psPlace.map or nil, noParty, noMissing, noEscort, noFinder)
		if goal.unavailable and noReason then sub = nil end
		if warn then
			local open = goal.pinOpen == "along" and L["Its objectives are still open."]
				or goal.pinOpen == "ticked" and L["Ticked by you, but the game still counts its objectives open: finish them first."]
				or L["Pinned: its objectives are still open."]
			sub = sub and (open .. "\n" .. sub) or open
		end

		if who and not goal.unavailable then sub = sub and (who .. "  \194\183  " .. sub) or who end
		UI.SetCounted(r.Sub, sub or "")
		r.Sub:SetShown(sub ~= nil)

		W.Color(r.Sub, (goal.unavailable or goal.noticeText) and "textDim" or "textMuted")
		if GF.live and UI.GearPick then UI.GearPick.Paint(r, goal) end
		local alts = type(goal.alternatives) == "number" and goal.alternatives > 0 and Engine() and Engine().CycleCandidate
		local spots = type(goal.spots) == "number" and goal.spots > 1 and Engine() and Engine().CycleSpot


		if alts or spots then
			local E = Engine()
			local G = view and E.IsAreaGoal and E.GetGuide and E.GetGuide()
			local s = G and G.steps and G.steps[view.index]
			if s and s.goals and E.IsAreaGoal(s.goals[goal.index]) then alts, spots = false, false end
		end
		r.Alt:SetShown((alts or spots) and not done and not skipped and true or false)
		local frac, label = UI.GoalBar(goal)
		if frac and not skipped then
			local b = rowBar(r)
			b.Label:SetText(label or "")
			b.Label:SetShown(label ~= nil)
			W.Color(b.Fill, done and "success" or "accent", status == "pending" and 0.6 or 1)


			b.psFrom = (sameGoal and b:IsShown() and b.psFrac ~= frac) and b.psFrac or nil
			b.psFrac = frac
			b:Show()
		elseif r.psBar then
			r.psBar:Hide()
		end


		r.Check:SetShown(goal.tickable and not skipped and true or false)
		r.Check.psChecked = done
		r.Check:SetChecked(done)
		local locked = done and not goal.ticked
		if locked then r.Check:Disable() else r.Check:Enable() end
		r.Check:SetAlpha(locked and 0.45 or 1)

		local questSkipped = goal.unavailable == "skipped" and goal.t == "accept"
		local canSkip = questSkipped or goal.optional and (goal.dismissed or (not done and not skipped)) and Engine() and Engine().SkipGoal
		r.Skip:SetShown(canSkip and true or false)
		if canSkip then
			r.Skip.Label:SetText((goal.dismissed or questSkipped) and L["Undo"] or L["Skip"])
			r.Skip:SetWidth(floor(r.Skip.Label:GetStringWidth() + 12 + 0.5))
		end

		local shareTo = GF.live and not noMissing and ns.Party and ns.Party.ShareFor and ns.Party.ShareFor(goal) or nil
		r.Share.psNames = shareTo
		r.Share:SetShown(shareTo ~= nil)
		if shareTo then
			r.Share.Label:SetText(L["Share"])
			r.Share:SetWidth(floor(r.Share.Label:GetStringWidth() + 12 + 0.5))
		end
		if pop then
			Anim.To(r.Icon, "size", ICON * 0.55, ICON, Anim.BASE, "back")
			Anim.To(r.Icon, "alpha", 0.2, 1, Anim.FAST, "out")
		elseif not Anim.IsRunning(r.Icon, "size") then
			r.Icon:SetSize(ICON, ICON)
		end
		r.psStatus = status


		local info = r.psRowInfo
		if not info then
			info = {}
			r.psRowInfo = info
		end
		info.current, info.done, info.skipped = current and true or false, done, skipped
		GF.Hook("guideRow", r, goal, info)
	end





	function GF.PaintGoalRow(r, goal, current, title)
		local info = r.psRowInfo
		if not info then
			info = {}
			r.psRowInfo = info
		end
		info.title = title and true or nil
		paintRow(r, goal, false, false, current, true, true, true, nil, nil, nil, true)
	end

	local function layoutBar(b, tw)
		local lw = 0
		if b.Label:IsShown() then lw = floor(b.Label:GetStringWidth() + 8 + 0.5) end
		local trackW = max(24, tw - lw)
		b:SetWidth(tw)
		b.Track:SetWidth(trackW)
		local w = max(0.01, trackW * b.psFrac)
		if b.psFrom then
			Anim.To(b.Fill, "width", max(0.01, trackW * b.psFrom), w, Anim.SLOW, "out")
			b.psFrom = nil
		elseif not Anim.IsRunning(b.Fill, "width") then
			b.Fill:SetWidth(w)
		end
	end


	local function measureRow(r, width)

		local right = PAD
		if r.Check:IsShown() then right = right + CHECK + 4 + CHECK_IN end


		if r.psRightMin and r.psRightMin > right and (r.Skip:IsShown() or r.Share:IsShown()) then right = r.psRightMin end


		local sc = r.psSkinCount
		if sc and sc:IsShown() and (r.Skip:IsShown() or r.Share:IsShown()) then
			right = max(right, max(r.psSkinCountInset or 0, r.psButtonRight or 0) + math.ceil(sc:GetUnboundedStringWidth()) + 8)
		end
		if r.Skip:IsShown() then
			r.Skip:ClearAllPoints()
			r.Skip:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -3 - ROW_PAD)
			right = right + r.Skip:GetWidth() + 2
		end
		if r.Share:IsShown() then
			r.Share:ClearAllPoints()
			r.Share:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -3 - ROW_PAD)
			right = right + r.Share:GetWidth() + 2
		end
		if r.Alt:IsShown() then
			r.Alt:ClearAllPoints()
			r.Alt:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -2 - ROW_PAD)
			right = right + 20
		end


		if r.psRightMin and r.psRightMin > right then right = r.psRightMin end
		if r.psButtonRight and r.psButtonRight > right then right = r.psButtonRight end


		local c = r.psCountCol
		if c and c:IsShown() then
			c:ClearAllPoints()
			c:SetPoint("TOP", r.Text, "TOP", 0, 0)
			c:SetPoint("RIGHT", r, "RIGHT", -(right - 4), 0)
			right = right + math.ceil(c:GetUnboundedStringWidth()) + 8
		end
		if sc and sc:IsShown() then
			local inset = max(r.psSkinCountInset or 0, r.psButtonRight or 0)
			sc:ClearAllPoints()
			sc:SetPoint("TOP", r.Text, "TOP", 0, 0)
			sc:SetPoint("RIGHT", r, "RIGHT", -inset, 0)
			right = max(right, inset + math.ceil(sc:GetUnboundedStringWidth()) + 8)
		end
		local tw = max(40, width - TEXT_X - right)
		r.Text:SetWidth(tw)
		UI.FitCounts(r.Text)
		local h = 4 + r.Text:GetStringHeight()


		local col = (c and c:IsShown() and c) or (sc and sc:IsShown() and sc) or nil
		local extra = col and max(0, col:GetStringHeight() - r.Text:GetStringHeight()) or 0
		h = h + extra
		local above = r.Text
		local b = r.psBar
		if b and b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", r.Text, "BOTTOMLEFT", 0, -5)
			layoutBar(b, tw)
			h = h + 5 + BAR_ROW
			above = b
		end
		if GF.live and UI.GearPick then h, above = UI.GearPick.Measure(r, tw, h, above) end
		if r.Sub:IsShown() then
			r.Sub:SetWidth(tw)
			UI.FitCounts(r.Sub)
			r.Sub:ClearAllPoints()
			r.Sub:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -3 - (above == r.Text and extra or 0))
			h = h + 3 + r.Sub:GetStringHeight()
		end
		return max(ROW_MIN, floor(h + 6 + ROW_PAD * 2 + 0.5))
	end














	local CARD = {
		hold = 0.75, stagger = 0.08, time = 0.3, fade = 0.6, reducedFade = 0.2, glow = 0.6,
		lineH = 24,
		minView = 72,
		ahead = 3,
		scrollStep = 48,
		barIdle = 1.5,
	}
	GF.CARD = CARD





	local function twoLines(fs, rowH)
		local inset = max(0, (rowH - fs:GetLineHeight()) / 2)
		return inset, max(rowH, floor(fs:GetStringHeight() + inset * 2 + 0.5))
	end






	local model = { folded = {}, last = {}, open = {}, doneOpen = false, doneN = 0 }





	local area = { items = {}, h = {}, n = 0 }








	local fit = { fixed = 0, top = 0, outer = 0, room = math.huge, below = {}, rel = {}, n = 0, h = 0 }






	local MIN_BODY_H = 40
	GF.MIN_BODY_H = MIN_BODY_H

	local function sizeWindow(y, pad)
		local natural = floor(fit.outer + y + (pad or 0) + 0.5)
		local height, limit = natural, fit.limit
		if limit and natural > limit then height = max(floor(limit), floor(fit.outer + MIN_BODY_H + 0.5)) end
		local cut = height < natural
		if body.SetClipsChildren then body:SetClipsChildren(cut) end
		body:SetHeight(max(1, cut and height - fit.outer or y))
		F:SetHeight(height)
	end







	local fold = { list = {}, n = 0, of = {}, pool = {}, last = 0, serial = 0, glowAt = 0, driver = CreateFrame("Frame") }

	local wholeStep, resetModel, contentHeight, fitGoals, followCurrent, inSight, cardLine, goalsWheel
	do
		function wholeStep() return ns.Get("ui.wholeStep") and true or false end

		local function refreshTargets()
			if GF.live and UI.NameTargets then UI.NameTargets.Refresh() end
		end

		function contentHeight()
			local h, items, hs = 0, area.items, area.h
			for i = 1, area.n do h = h + hs[i] * (items[i].psK or 1) end
			return h
		end


		local function itemTop(f)
			local y, items, hs = 0, area.items, area.h
			for i = 1, area.n do
				local o = items[i]
				if o == f then return y end
				y = y + hs[i] * (o.psK or 1)
			end
			return nil
		end
		GF.ItemTop = itemTop




		local function rowEdge(to, dir)
			local y, items, hs, last = 0, area.items, area.h, nil
			for i = 1, area.n do
				if dir > 0 and y >= to - 0.5 then return y end
				if dir < 0 and y > to + 0.5 then return last end
				last = y
				y = y + hs[i] * (items[i].psK or 1)
			end
			if dir < 0 then return last end
			return nil
		end
		GF.RowEdge = rowEdge


		function GF.CardItems()
			local out = {}
			for i = 1, area.n do out[i] = area.items[i] end
			return out
		end



		local barIdleAt = 0
		local function barFade()
			local bar = goals.Bar
			if GetTime() + 0.01 < barIdleAt or (bar.IsMouseOver and bar:IsMouseOver()) then return end
			Anim.To(bar, "alpha", bar:GetAlpha(), 0, 0.4, "out")
		end
		local function barWake()
			if not goals.psOver then return end
			local bar = goals.Bar
			if bar:GetAlpha() < 1 then Anim.To(bar, "alpha", bar:GetAlpha(), 1, Anim.FAST, "out") end
			barIdleAt = GetTime() + CARD.barIdle
			ns.After(CARD.barIdle, barFade)
		end
		GF.BarWake = barWake












		local sums = {}
		local function wholeItems(limit, content)
			local y, n, items, hs, fits = 0, area.n, area.items, area.h, 0
			for i = 1, n do
				y = y + hs[i] * (items[i].psK or 1)
				sums[i] = y
				if y <= limit + 0.5 then fits = i end
			end
			if fits == n then return limit end
			local down = fits > 0 and sums[fits] or 0
			if down < CARD.minView - 0.5 then
				local cut = sums[fits + 1]
				return cut <= limit + CARD.minView and cut or limit
			end


			local k = 0
			for j = fits, 1, -1 do
				local v = sums[j]
				if v < CARD.minView - 0.5 then break end
				local stop = content - v
				while k < n and sums[k + 1] < stop - 0.5 do k = k + 1 end
				if stop < 0.5 or (k < n and abs(sums[k + 1] - stop) < 0.5) then return v end
			end
			return down
		end






		function fitGoals()
			local content = contentHeight()
			local limit = max(CARD.minView, fit.room)
			local viewH, pad = min(content, limit), 0




			if fit.fixedH and fit.room < math.huge then
				goals.psWhole = false
				if fit.follow then pad = limit - viewH else viewH = limit end
			elseif fold.n > 0 and goals.psWhole then
				viewH = min(content, goals.psViewH)
			else
				goals.psWhole = fit.snap and content > limit + 0.5 or false
				if goals.psWhole then viewH = wholeItems(limit, content) end
			end
			goals:SetHeight(max(0.01, viewH))
			goals.psContentH, goals.psViewH = content, viewH
			W.SetScrollContent(goals, content, viewH)
			local over = content > viewH + 0.5
			if over ~= goals.psOver then
				goals.psOver = over

				goals:EnableMouseWheel(over)
				barWake()
			end


			local strip = over and W.ScrollBarRoom(goals) or 0
			for i = 1, area.n do
				local f = area.items[i]
				if f.psBarStrip ~= strip then
					f.psBarStrip = strip
					f:SetHitRectInsets(0, strip, 0, 0)
				end
			end
			local cardH = fit.fixed + viewH
			card:SetHeight(cardH)
			local y = fit.top + cardH
			local below, rel = fit.below, fit.rel
			for i = 1, fit.n do
				local f, at = below[i], -(y + rel[i])
				f:SetPoint("TOPLEFT", body, "TOPLEFT", f.psInset or 0, at)
				f:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, at)
			end
			y = y + fit.h
			sizeWindow(y, pad)
		end


		local function scrollTo(to, snap)
			local cur = goals:GetVerticalScroll()
			local last = max(0, (goals.psContentH or 0) - (goals.psViewH or 0))
			to = min(last, max(0, to))


			if to > 0.5 and to < last - 0.5 then
				to = min(last, rowEdge(to, to > cur and 1 or -1) or to)
			end
			if abs(to - cur) < 0.5 then return end
			barWake()
			if snap then
				Anim.Stop(goals, "value")
				W.ScrollTo(goals, to)
				refreshTargets()
			else
				Anim.To(goals, "value", cur, to, Anim.BASE, "out", refreshTargets)
			end
		end

		function goalsWheel(self, delta)
			Anim.Stop(self, "value")
			scrollTo(self:GetVerticalScroll() - delta * CARD.scrollStep, true)
		end





		function followCurrent(top, opened)
			if not goals.psOver then
				if goals:GetVerticalScroll() ~= 0 then W.ScrollTo(goals, 0) end
				return
			end
			if top then
				Anim.Stop(goals, "value")
				W.ScrollTo(goals, 0)
			end
			local to = goals:GetVerticalScroll()
			for i = 1, opened and area.n or 0 do
				local o = area.items[i]
				if not o.psGoal and o.psKey == opened then
					local y, h, viewH = itemTop(o), area.h[i], goals.psViewH
					for j = i + 1, area.n do
						if not area.items[j].psGoal then break end
						h = h + area.h[j]
					end
					if y + h > to + viewH then to = y + h - viewH end
					if y < to then to = y end
					scrollTo(to, false)
					return
				end
			end
			for i = 1, area.n do
				local o = area.items[i]
				if o.psGoal and view and o.psGoal.index == view.current and not o.psFold then
					local y, h, viewH = itemTop(o), area.h[i], goals.psViewH
					if y < to then
						to = y
					elseif y + h > to + viewH then
						to = y + h - viewH
					end
					break
				end
			end
			scrollTo(to, false)
		end


		function inSight(f)
			if not goals.psOver then return true end
			local y = itemTop(f)
			if not y then return false end
			local top = goals:GetVerticalScroll()
			return y >= top - 0.5 and y + area.h[f.psAt] <= top + goals.psViewH + 0.5
		end





		local function lineClick(self)
			local key = self.psKey
			W.HideTooltip(self)
			if self.psDungeon then
				UI.DungeonToast.GrindOpen(self.psDungeon.key)
				return
			end

			local item, fix = self.psOutItem, self.psOutFix
			if item then
				if item.fix and item.fix.kind == "chain" then UI.LeftOutGuide(item.fix.quest) end
				return
			end
			if fix then
				ns.Set("behavior.skipGrey", false)
				return
			end
			if self.psRoom then
				UI.ShowQuestRoom("offroute")
				return
			end

			if self.psInfo then return end
			if self.psNear then
				GF.LookAt(self.psNear[1].step)
				return
			end
			if self.psBack then
				GF.GoLevel(self.psBack)
				return
			end
			if key == "done" then
				model.doneOpen = not model.doneOpen
			else
				model.open[key] = (not model.open[key]) or nil
			end
			GF.Refill(key ~= "done" and model.open[key] and key or nil)
		end

		local function lineEnter(self)
			local tips = {}
			local d = self.psDungeon
			local item = self.psOutItem
			if d then
				local where = {}
				local range = UI.LevelRange(d.minLevel, d.maxLevel)
				if range then where[#where + 1] = string.format(L["Levels %s"], range) end
				if d.zoneName then where[#where + 1] = d.zoneName end
				if #where > 0 then tips[1] = table.concat(where, "  \194\183  ") end
				if d.enemy then tips[#tips + 1] = { d.enemy, Theme.TipColor("warning") } end
				tips[#tips + 1] = { d.take > 0 and L["Click to see its quests in Dungeons"] or L["Click to open it in Dungeons"], Theme.Accent() }
			elseif item then
				tips[1] = item.text
				if item.fix and item.fix.kind == "chain" then
					tips[2] = { L["Click for a guide to it, through what it needs first"], Theme.Accent() }
				end
			elseif self.psOutFix then
				tips[1] = L["Brings back the quests it leaves out. Settings, Automation turns it on again."]
			elseif self.psRoom then
				for i = 1, min(#self.psRoom, 12) do tips[#tips + 1] = self.psRoom[i].title or ("#" .. self.psRoom[i].quest) end
				tips[#tips + 1] = { L["Click to see them, each with an Abandon button"], Theme.Accent() }
			elseif self.psInfo then
				tips[1] = L["Too far below the next quests: the guide has you grind to the level they need. Or do what's around you first."]
			elseif self.psNear then
				for i = 1, #self.psNear do
					local o = self.psNear[i]
					tips[#tips + 1] = o.share < 1 and (o.title .. "  " .. string.format(L["%d%% XP"], floor(o.share * 100 + 0.5))) or o.title
				end
				tips[#tips + 1] = { L["Click to see its step"], Theme.Accent() }
			elseif self.psBack then
				tips[1] = L["This guide stays open in its tab and picks up by itself at that level."]
				tips[2] = { self.psBack.open and L["Click to switch to its tab"] or L["Click to open it in a new tab"], Theme.Accent() }
			elseif self.psOut then
				for i = 1, min(#self.psOut, 12) do
					local o = self.psOut[i]
					tips[#tips + 1] = o.title .. ": " .. o.text
				end
				local open = model.open[self.psKey]
				tips[#tips + 1] = { open and L["Click to fold them away"] or L["Click to list them"], Theme.Accent() }
			else
				local list = self.psGoals
				for i = 1, list and min(#list, 12) or 0 do tips[#tips + 1] = UI.GoalLine(list[i]) end
				local open = (self.psKey == "done" and model.doneOpen) or (self.psKey ~= "done" and model.open[self.psKey])
				tips[#tips + 1] = { open and L["Click to fold them away"] or L["Click to list them"], Theme.Accent() }
			end
			W.Tooltip(self, tooltipAnchor(), self.psTitle or "", tips)
			GF.HoverIn()
			barWake()
		end

		local function lineLeave(self) W.HideTooltip(self) end

		function cardLine(i)
			local l = lines[i]
			if l then return l end
			local lh = CARD.lineH
			l = CreateFrame("Button", nil, goals.Child)
			l:SetHeight(lh)
			l.psLine = true
			W.Hover(l, 0.7)
			l.Icon = l:CreateTexture(nil, "ARTWORK")
			l.Icon:SetSize(13, 13)
			l.Icon:SetPoint("CENTER", l, "TOPLEFT", PAD + ICON / 2, -lh / 2)
			l.Text = GF.SizeAs(T(l, "label", "textDim"), "detail")
			l.Text:SetWordWrap(true)
			l.Text:SetMaxLines(2)
			l.Text:SetJustifyH("LEFT")
			l.Text:SetPoint("TOPLEFT", l, "TOPLEFT", TEXT_X, -twoLines(l.Text, lh))
			l.Chevron = l:CreateTexture(nil, "ARTWORK")
			l.Chevron:SetSize(10, 10)
			l.Chevron:SetPoint("CENTER", l, "TOPRIGHT", -PAD - 5, -lh / 2)
			W.Color(l.Chevron, "textMuted")
			l:SetScript("OnClick", lineClick)
			l:SetScript("OnEnter", lineEnter)
			l:SetScript("OnLeave", lineLeave)


			l.Close = CreateFrame("Button", nil, l)
			l.Close:SetSize(ICON + 6, lh)
			l.Close:SetPoint("CENTER", l.Icon, "CENTER", 0, 0)
			l.Close:SetScript("OnClick", function() GF.DismissOffRoute() end)
			l.Close:SetScript("OnEnter", function(self)
				W.Color(l.Icon, "text")
				W.Tooltip(self, "ANCHOR_TOP", L["Close"], { L["Hides this line until more quests are off your route."] })
			end)
			l.Close:SetScript("OnLeave", function(self)
				W.Color(l.Icon, "textMuted")
				W.HideTooltip(self)
			end)
			l.Close:Hide()
			lines[i] = l
			return l
		end

		local EASE_OUT = Anim.EASE.out




		function fold.step()
			local now = GetTime()

			local reduced = Anim.Reduced() or not GF.On("foldAnim")
			local dur = reduced and CARD.reducedFade or GF.Dur(CARD.time)
			local list = fold.list
			local moved, landed = false, false
			local i = 1
			while i <= fold.n do
				local rec = list[i]
				local r = rec.row
				if r and r.psFold ~= rec then r = nil end
				local t = now - rec.at
				if t >= dur then
					list[i] = list[fold.n]
					list[fold.n] = nil
					fold.n = fold.n - 1
					fold.of[rec.goal] = nil
					model.folded[rec.goal] = true
					if r then
						r:SetAlpha(0)
						r.psFold = nil
					end
					rec.row = nil
					fold.pool[#fold.pool + 1] = rec
					landed = true
				else
					if t > 0 and r then
						local p = t / dur
						if reduced then
							rec.a = 1 - p
							r:SetAlpha(rec.a)
						else

							local u = 1 - p
							local k = u * u * u
							rec.k, rec.a = k, max(0, 1 - p / CARD.fade)
							r:SetAlpha(rec.a)
							r.psK = k
							r:SetHeight(max(0.01, area.h[r.psAt] * k))
							local g = fold.grow
							if rec.grow and g then
								g.psK = 1 - k
								g:SetHeight(max(0.01, CARD.lineH * (1 - k)))
								g:SetAlpha(1 - k)
							end
							moved = true
						end
					end
					i = i + 1
				end
			end
			local gl = fold.glow
			if gl then
				local p = (now - fold.glowAt) / CARD.glow
				if p >= 1 then
					W.Color(gl.Text, "textDim")
					fold.glow = nil
				else
					local e = EASE_OUT(p)
					local ar, ag, ab = Theme.Accent()
					local dr, dg, db = Theme.Color("textDim")
					gl.Text:SetTextColor(ar + (dr - ar) * e, ag + (dg - ag) * e, ab + (db - ab) * e)
				end
			end

			if moved and card:IsShown() then fitGoals() end
			if landed then GF.Refill() end
			if fold.n == 0 and not fold.glow then fold.driver:SetScript("OnUpdate", nil) end
		end

		function fold.run()
			fold.tick = fold.tick or ns.Safe(fold.step)
			if fold.driver:GetScript("OnUpdate") ~= fold.tick then fold.driver:SetScript("OnUpdate", fold.tick) end
		end



		function fold.start(gi)
			local pool = fold.pool
			local rec = pool[#pool]
			if rec then pool[#pool] = nil else rec = {} end
			local at = max(GetTime() + CARD.hold, fold.last + CARD.stagger)
			fold.last = at
			rec.goal, rec.at, rec.row, rec.grow, rec.k, rec.a, rec.pop = gi, at, nil, nil, nil, nil, true
			fold.n = fold.n + 1
			fold.list[fold.n] = rec
			fold.of[gi] = rec
			fold.run()
			return rec
		end



		function fold.drop(rec)
			local r = rec.row
			if r and r.psFold == rec then
				r.psFold, r.psK = nil, nil
				r:SetAlpha(1)
			end
			rec.row = nil
			fold.of[rec.goal] = nil
			local list = fold.list
			for i = 1, fold.n do
				if list[i] == rec then
					list[i] = list[fold.n]
					list[fold.n] = nil
					fold.n = fold.n - 1
					break
				end
			end
			fold.pool[#fold.pool + 1] = rec
		end


		function GF.Folding() return fold.driver:GetScript("OnUpdate") ~= nil end

		local function wipe(t) for k in pairs(t) do t[k] = nil end end


		function resetModel()
			while fold.n > 0 do fold.drop(fold.list[fold.n]) end
			wipe(model.folded)
			wipe(model.last)
			wipe(model.open)
			model.doneOpen, model.doneN = false, 0
			fold.grow, fold.last = nil, 0
			if fold.glow then W.Color(fold.glow.Text, "textDim") end
			fold.glow = nil
		end
	end






	local function groupPlace(group)
		if group.map and group.x then return group end
		for _, gi in ipairs(group.goals or {}) do
			local g = view.goals[gi]
			if g and g.map and g.x and g.status ~= "na" then return g end
		end
		return nil
	end


	local GROUP_VERB = { npc = "talk", object = "interact", here = "goto" }



	local function personMarked(t)
		if person.psPerson and isTarget(person.psPlace, t) then return true end
		local hg = person.psHeaderGoal
		return hg ~= nil and hg.status ~= "done" and hg.status ~= "skipped" and isTarget(hg, t)
	end






	local SPELL_WHERE = { "Professions tab (K by default)", "Spellbook (P by default)" }
	function GF.SpellWhere(rest)
		if type(rest) ~= "string" or rest == "" then return nil, nil end
		local facts, last = rest:match("^(.-) \194\183 ([^\194]+)$")
		if not last then facts, last = nil, rest end
		local hint
		for _, h in ipairs(SPELL_WHERE) do
			if last == h or last:sub(-#h - 2) == ": " .. h then hint = last end
		end
		if not hint then facts = rest end
		if facts == "" then facts = nil end
		return facts and (facts:gsub("^%l", string.upper)) or nil, hint
	end

	local function paintPerson(group)
		local kind = group.kind or "here"
		local verb = GROUP_VERB[kind] or "goto"
		person.Icon:SetTexture(Theme.VerbIcon(verb))
		W.Color(person.Icon, "textDim")

		local E = Engine()
		local guide = E and E.GetGuide and E.GetGuide()
		local mark, reason = UI.StepMark(view, guide and guide.steps and view and guide.steps[view.index])



		local name, spellWhere, hint = UI.GroupName(view, group), nil, nil
		if kind == "here" and E and E.GuideKind and E.GuideKind() == "profession" then
			local head, rest = name:match("^(.-) \194\183 (.+)$")
			if head and head ~= "" then
				name = head
				spellWhere, hint = GF.SpellWhere(rest)
			end
		end
		person.psWhereTip = hint
		person.Name:SetText(name .. (mark and (" " .. UI.StepMarkGlyph(mark)) or ""))
		person.psMark, person.psMarkWhy = mark, reason
		W.Color(person.Name, kind == "here" and "text" or (kind == "object" and "object" or "npc"))
		local place = groupPlace(group)
		local where = place and UI.PlaceName(place) or nil
		if spellWhere then where = where and (spellWhere .. " \194\183 " .. where) or spellWhere end
		person.Where:SetText(where or "")
		person.Where:SetShown(where ~= nil)
		person.psPlace = place
		person.psLabel = name
		person.psGroup = group


		person.psPerson = kind ~= "here"
		GF.ShowMark(person, personMarked(targetOf()))
	end

	local function personEnter(self)
		self.Hover:Show()
		local lines = {}
		if self.psPlace then
			lines[#lines + 1] = { left = L["Location"], right = UI.PlaceLocation(self.psPlace) or "" }
			local r, g, b = Theme.Accent()
			lines[#lines + 1] = { L["Click to point the arrow here"], r, g, b }
		end
		if view and view.title and view.title ~= self.psLabel then lines[#lines + 1] = view.title end
		if self.psMark then
			lines[#lines + 1] = { UI.StepMarkGlyph(self.psMark) .. " " .. self.psMarkWhy, Theme.TipColor(self.psMark == "group" and "warning" or "textDim") }
		end
		W.Tooltip(self, tooltipAnchor(), self.psLabel or "", lines)
		GF.HoverIn()
	end

	local function personLeave(self)
		self.Hover:Hide()
		W.HideTooltip(self)
	end
















	local NUM_FLOOR = 11
	local numNatural = setmetatable({}, { __mode = "k" })
	local function naturalOf(n)
		local text, k = n:GetText(), GF.Num(GF.SIZE_KEYS.up)
		local c = numNatural[n]


		local face, drawn, flags = n:GetFont()
		if c and c.text == text and c.k == k and drawn == c.drawn and face == c.face and flags == c.flags then return c.width, c.size end
		if GF.numFit[n] then
			GF.numFit[n] = nil
			GF.SizeOne(n)
		end
		local measure = n.GetUnboundedStringWidth or n.GetStringWidth
		local size
		face, size, flags = n:GetFont()
		c = { text = text, k = k, width = measure(n) or 0, size = size or NUM_FLOOR, drawn = size, face = face, flags = flags }
		numNatural[n] = c
		return c.width, c.size
	end
	function GF.FitNumColumn(rows, count)
		local room = max(22, (TEXT_X - 2) - (PAD - 10) - 2)
		local widest = 0
		for i = 1, count do
			local n = rows[i].Num
			local natural, full = naturalOf(n)
			local want = 1
			if natural > room and full > 0 then
				local size = math.floor(full * room / natural * 2) / 2
				want = max(size, math.min(full, NUM_FLOOR)) / full
			end
			if want ~= (GF.numFit[n] or 1) then
				GF.numFit[n] = want ~= 1 and want or nil
				GF.SizeOne(n)
			end
			local c = numNatural[n]
			c.face, c.drawn, c.flags = n:GetFont()
			widest = max(widest, natural * want)
		end
		local col = min(max(22, math.ceil(widest) + 1), room)
		for i = 1, count do rows[i].Num:SetWidth(col) end
		return col
	end

	local function upRow(i)
		local r = upRows[i]
		if r then return r end
		r = CreateFrame("Button", nil, upnext)
		r:SetHeight(UP_ROW)
		W.Hover(r)
		r.Num = GF.SizeAs(T(r, "number", "textMuted"), "up")
		r.Num:SetJustifyH("RIGHT")
		r.Num:SetWidth(22)
		r.Icon = r:CreateTexture(nil, "ARTWORK")
		r.Icon:SetSize(13, 13)
		W.Color(r.Icon, "textMuted")
		r.Text = GF.SizeAs(T(r, "label", "textDim"), "up")
		r.Text:SetWordWrap(true)
		r.Text:SetMaxLines(2)
		r:SetScript("OnClick", function(self)
			local E = Engine()
			if E and E.Goto and self.psIndex then E.Goto(self.psIndex) end
		end)
		r:SetScript("OnEnter", function(self)
			W.Tooltip(self, tooltipAnchor(), self.psSummary or "", { { L["Click to jump to this step"], Theme.Accent() } })
			GF.HoverIn()
		end)
		r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		upRows[i] = r
		return r
	end

	local function upcomingOpen() return ns.Get("ui.upcomingOpen") and true or false end


















	function GF.Shows(name, default, ...)
		local ran, v = GF.HookValue("guideShows", name, default, ...)
		if ran and type(v) == "boolean" then return v end
		return default
	end






	local ALONG_MAX = 6

	local function alongRow(i)
		local r = alongRows[i]
		if r then return r end
		r = CreateFrame("Button", nil, along)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
		r:SetHeight(UP_ROW)
		W.Hover(r)
		r.Icon = r:CreateTexture(nil, "ARTWORK")
		r.Icon:SetSize(13, 13)
		W.Color(r.Icon, "textMuted")
		r.Text = GF.SizeAs(T(r, "label", "textDim"), "up")
		r.Text:SetWordWrap(true)
		r.Text:SetMaxLines(2)
		r:SetScript("OnClick", function(self, button)
			local E = Engine()

			if ns.QuestRowClick and ns.QuestRowClick(self.psQuest, button) then return end


			if self.psCarried then
				if UI.ShowQuestRoom then UI.ShowQuestRoom("elsewhere") end
				return
			end


			local q = self.psBehind
			if q and E then
				if button ~= "RightButton" then
					if E.AimBehind then E.AimBehind(q) end
					return
				end
				W.ShowMenu(self, {
					{ text = L["Skip this quest"], icon = "skip", onClick = function() E.SkipBehind(q) end },
					{ text = L["Abandon"], icon = "close", onClick = function() ns.Compat.AskAbandonQuest(q) end },
				})
				return
			end

			if button == "RightButton" then
				if self.psPin and E and E.PinQuest then E.PinQuest(self.psPin, false) end
				return
			end
			if E and E.AimAlong and self.psStep then E.AimAlong(self.psStep, self.psGoal) end
		end)
		r:SetScript("OnEnter", function(self)
			local lines = {}
			if self.psPlace then lines[#lines + 1] = { L["Click to point the arrow here"], Theme.Accent() } end
			if self.psPin then lines[#lines + 1] = { L["Pinned by you. Right-click to unpin."], Theme.Color("textDim") } end
			if self.psBehind then
				lines[#lines + 1] = { L["You carry this quest; the update moved what is left of it before your place in the guide."], Theme.Color("textDim") }
				lines[#lines + 1] = { L["Right-click to skip or abandon it."], Theme.Color("textDim") }
			end
			if self.psCarried then
				lines[#lines + 1] = { L["The route ahead never hands these in. Click to see who takes each, with a guide there."], Theme.Color("textDim") }
			end
			if ns.QuestClickTips then ns.QuestClickTips(self.psQuest, lines) end
			W.Tooltip(self, tooltipAnchor(), self.psTitle or "", lines)
			GF.HoverIn()
		end)
		r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		alongRows[i] = r
		return r
	end







	local function pickupKey(guide)
		local lk, Dg = guide and guide.lookup, ns.Dungeons
		if not (lk and lk.kind == "pickup" and Dg and Dg.HandinPlan and UI.DungeonsSection) then return nil end
		local plan = Dg.HandinPlan(lk.id)
		if not plan or #plan.hand + #plan.unfinished + #plan.inside + #plan.unplaced == 0 then return nil end
		return lk.id
	end




	function GF.ClassReturn(id)
		local E = Engine()
		local st = ns.CharState()
		local from = st.classReturn and st.classReturn[id]
		if not (from and E and E.GetTabs) then return nil end
		local list = E.GetTabs()
		for i, t in ipairs(list or {}) do
			if t.guideId == from then return { id = from, title = t.title or from, tab = i } end
		end
		return nil
	end


	function GF.CloseAndReturn(id)
		local E = Engine()
		local back = GF.ClassReturn(id)
		if not (back and E and E.GetTabs and E.CloseTab) then return end
		local list, active = E.GetTabs()
		local mine = list and list[active] and list[active].guideId == id and active
		ns.CharState().classReturn[id] = nil
		if mine then E.CloseTab(mine, true) end
		if E.SetGuide then E.SetGuide(back.id) end
	end









	local LEVEL_BACK = 2
	local function levelingGuide(g) return type(g) == "table" and (g.category == nil or g.category == "Leveling") end
	function GF.LevelBack(guide, goal)
		local E, G = Engine(), ns.Guides
		local want = goal and goal.t == "level" and tonumber(goal.level)
		local lv = (ns.Compat.GetPlayerInfo() or {}).level
		if not (want and lv and want - lv >= LEVEL_BACK and guide and not levelingGuide(guide) and E and E.GetTabs and G and G.Get) then return nil end
		local back = GF.ClassReturn(guide.id)
		if back then return { id = back.id, title = back.title, open = true } end
		for _, t in ipairs(E.GetTabs() or {}) do
			local g = t.guideId ~= guide.id and G.Get(t.guideId)
			if levelingGuide(g) then return { id = g.id, title = t.title or g.title or g.id, open = true } end
		end
		local id = E.StartingGuide and E.StartingGuide()
		local g = id and G.Get(id)
		if not levelingGuide(g) then return nil end
		return { id = g.id, title = g.title or g.id, open = false }
	end



	function GF.GoLevel(back)
		local E = Engine()
		if not (back and E) then return end
		for i, t in ipairs(E.GetTabs and E.GetTabs() or {}) do
			if t.guideId == back.id then
				E.SelectTab(i)
				return
			end
		end
		if E.StartGuide then E.StartGuide() end
	end














	function GF.EndQuestLines(id)
		local E, P, SHOWN = Engine(), ns.RoutePlan, 3
		local carried = E and E.CarriedQuests and #E.CarriedQuests(id) or 0
		local off = GF.On("questLogNotices") and P and P.OffRoute and P.OffRoute(id)
		local stray = off and #off or 0
		local function line(link, n, text, mode)
			if n == 0 then return end
			W.SetLinkText(link, text)
			link.psAction = function() UI.ShowQuestRoom(mode, id) end
			link:Show()
		end
		line(empty.Carried, carried, carried == 1 and L["1 quest in your log carries on to a later guide"]
			or L["%d quests in your log carry on to later guides"]:format(carried), "later")
		line(empty.Stray, stray, stray == 1 and L["1 quest isn't part of your route"] or L["%d quests aren't part of your route"]:format(stray), "offroute")
		local reasons, of = {}, {}
		for _, e in ipairs(E and E.WhenPassed and E.WhenPassed() or {}) do
			local r = of[e.text]
			if not r then
				r = { text = e.text, other = e.other, first = e.step, n = 0, titles = {}, seen = {} }
				of[e.text] = r
				reasons[#reasons + 1] = r
			end
			r.n = r.n + 1
			if not r.seen[e.title] then
				r.seen[e.title] = true
				r.titles[#r.titles + 1] = e.title
			end
		end
		if #reasons == 0 then return end
		table.sort(reasons, function(a, b)
			if a.other ~= b.other then return a.other end
			return a.first < b.first
		end)
		local lines, rest = {}, 0
		for k, r in ipairs(reasons) do
			if k > SHOWN then
				rest = rest + r.n
			else
				local names = {}
				for t = 1, math.min(SHOWN, #r.titles) do names[t] = r.titles[t] end
				local who = table.concat(names, ", ")
				if #r.titles > SHOWN then who = who .. " " .. L["+%d more"]:format(#r.titles - SHOWN) end
				lines[#lines + 1] = L["Left out: %s"]:format(L["%s · %s"]:format(who, r.text))
			end
		end
		if rest > 0 then lines[#lines + 1] = rest == 1 and L["+1 more step left out"] or L["+%d more steps left out"]:format(rest) end
		empty.LeftOut:SetText(table.concat(lines, "\n"))
		empty.LeftOut:Show()
	end

	local function setEmpty(kind)
		state = kind
		local E, G = Engine(), ns.Guides
		empty.Primary:Hide()
		empty.Secondary:Hide()
		empty.Carried:Hide()
		empty.Stray:Hide()
		local free = rawget(empty, "FreeLink")
		if free then free:Hide() end
		empty.LeftOut:Hide()
		if GF.PlayNext then GF.PlayNext.Hide() end
		local glyph, color = "emblem", "accent"
		if kind == "noguides" and UI.Packs and UI.Packs.OursSwitchedOff() then


			empty.Title:SetText(L["No guides shown"])
			empty.Text:SetText(L["Nolvus's own guides are switched off on the Community guides page (/nolvusquests packs)."])
			W.SetButtonText(empty.Primary, L["Show Nolvus's guides"])
			empty.Primary.psAction = function()
				if G and G.SetPackShown then G.SetPackShown("guides", true) end
			end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Community guides"])
			empty.Secondary.psAction = function() UI.ShowOptions("guidepacks") end
			empty.Secondary:Show()
		elseif kind == "noguides" and UI.Packs and UI.Packs.OwnGuidesOff() then


			empty.Title:SetText(L["Nolvus Guides is turned off"])
			empty.Text:SetText(L["It is installed but unticked in the game's AddOns list, so Nolvus has no guides to show."])
			W.SetButtonText(empty.Primary, L["Turn on Nolvus Guides and reload"])
			empty.Primary:SetWidth(math.max(168, math.floor(empty.Primary.Label:GetStringWidth() + 32.5)))
			empty.Primary.psAction = function() UI.Packs.TurnOnOwnGuides() end
			empty.Primary:Show()
		elseif kind == "noguides" and UI.Packs and UI.Packs.AnySwitchedOff() then

			empty.Title:SetText(L["No guides shown"])
			empty.Text:SetText(L["The community addons are switched off. Turn one on under Settings, Community guides (/nolvusquests packs)."])
			W.SetButtonText(empty.Primary, L["Community guides"])
			empty.Primary.psAction = function() UI.ShowOptions("guidepacks") end
			empty.Primary:Show()
		elseif kind == "noguides" then
			empty.Title:SetText(L["No guides installed"])
			empty.Text:SetText(L["Enable Nolvus Guides or a community addon in the AddOns list on the character screen, then reload."])
		elseif kind == "noguide" then
			local id = E and E.StartingGuide and E.StartingGuide() or (G and G.Suggest and G.Suggest())
			local suggested = id and G.Get(id)
			empty.Title:SetText(L["No guide open"])
			if suggested then
				empty.Text:SetText(L["Suggested for you"] .. ": |c" .. Theme.Hex("text") .. suggested.title .. "|r")
				W.SetButtonText(empty.Primary, L["Start guide"])
				empty.Primary.psAction = function()
					if E and E.StartGuide then E.StartGuide() elseif E and E.OpenTab then E.OpenTab(id) elseif E and E.SetGuide then E.SetGuide(id) end
				end
				empty.Primary:Show()
				W.SetButtonText(empty.Secondary, L["Browse guides"])
				empty.Secondary.psAction = function() UI.ShowPicker() end
				empty.Secondary:Show()
			else
				empty.Text:SetText(L["Pick a guide to start."])
				W.SetButtonText(empty.Primary, L["Choose a guide"])
				empty.Primary.psAction = function() UI.ShowPicker() end
				empty.Primary:Show()
			end


			if ns.Free then
				if not rawget(empty, "FreeLink") then
					empty.FreeLink = W.Link(empty, "", empty.act, { role = "note" })
					empty.FreeLink.psTip = L["Your own quests, planned for you: pick up what you like, Nolvus orders them and the arrow leads."]
				end
				W.SetLinkText(empty.FreeLink, L["Or follow your own quests: Free mode"])
				empty.FreeLink.psAction = function() ns.Free.Toggle() end
				empty.FreeLink:Show()
			end
		elseif kind == "notyet" then


			glyph = "icon-level"
			local guide = E and E.GetGuide and E.GetGuide()
			local gate = guide and E.StartGate and E.StartGate(guide.id) or {}
			local lines = {}
			if gate.giver then
				local zone = gate.map and UI.MapName(gate.map) or nil
				lines[1] = string.format(L["%s starts it."], zone and (gate.giver .. ", " .. zone) or gate.giver)
			end
			if gate.level then
				empty.Title:SetText(string.format(L["Available from level %d"], gate.level))
				lines[#lines + 1] = string.format(L["Come back at level %d: the guide picks up by itself then."], gate.level)
			else
				empty.Title:SetText(L["Not available yet"])
				lines[#lines + 1] = string.format(L["Finish %s first: the guide picks up by itself then."], ns.Quoted(gate.preTitle) or "")
			end
			empty.Text:SetText(table.concat(lines, "\n"))
			W.SetButtonText(empty.Primary, L["Choose a guide"])
			empty.Primary.psAction = function() UI.ShowPicker() end
			empty.Primary:Show()
		elseif kind == "away" then




			glyph = "icon-goto"
			local guide = E and E.GetGuide and E.GetGuide()
			local away = guide and E.AwayStart and E.AwayStart(guide.id) or {}
			local zone = (away.zone and UI.MapName(away.zone)) or away.zoneName or ""
			empty.Title:SetText(L["Another race's starting zone"])
			empty.Text:SetText(string.format(L["This is the %s starting zone. Nolvus won't guide you there: make your own way to %s, and the guide picks up when you arrive."],
				UI.RaceList(away.races) or "", zone) .. "\n" .. L["Your class trainer may be elsewhere (check your capital)."])
			W.SetButtonText(empty.Primary, L["Choose a guide"])
			empty.Primary.psAction = function() UI.ShowPicker() end
			empty.Primary:Show()
		elseif kind == "skippedout" then



			glyph = "skip"
			local out = E and E.SkippedOut and E.SkippedOut() or {}
			empty.Title:SetText(L["The rest of this guide follows from a skipped step"])
			empty.Text:SetText(string.format(L["You skipped %s, and the steps after it need its quests. Undo the skip to carry on, or do that step yourself: the guide picks up from there."],
				"|c" .. Theme.Hex("text") .. (out.title or "") .. "|r"))
			W.SetButtonText(empty.Primary, L["Undo the skip"])
			empty.Primary.psAction = function()
				if out.step and E.Unskip then E.Unskip(out.step) end
			end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Choose a guide"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		elseif kind == "complete" and ns.Free and E and E.GetGuide and ns.Free.IsGuide((E.GetGuide() or {}).id) then



			glyph = "icon-freemode"
			empty.Title:SetText(L["No quests to lead to"])
			local back = ns.Free.ReturnTitle()
			empty.Text:SetText(L["Pick up quests and Free mode leads you to them."] .. "\n"
				.. (back and string.format(L["Takes you back to %s"], "|c" .. Theme.Hex("text") .. back .. "|r") or L["Leaves you with no guide open: pick one under Guides."]))
			W.SetButtonText(empty.Primary, L["Turn off Free mode"])
			empty.Primary.psAction = function() ns.Free.Stop() end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Choose a guide"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		elseif kind == "complete" then
			glyph, color = "check", "success"
			local guide = E and E.GetGuide and E.GetGuide()


			local nextId = guide and (E.NextGuide and E.NextGuide(guide.id) or not E.NextGuide and guide.next)
			local nextGuide = nextId and G and G.Get and G.Get(nextId)
			local choiceFrom = guide and E.PendingRouteChoice and E.PendingRouteChoice()
			local afterRun = not choiceFrom and pickupKey(guide)


			local back = guide and not choiceFrom and not afterRun and GF.ClassReturn(guide.id)
			empty.Title:SetText(L["Guide complete"])
			if back then
				empty.Text:SetText(string.format(L["Your class quest is done. Back to %s."], "|c" .. Theme.Hex("text") .. back.title .. "|r"))
				W.SetButtonText(empty.Primary, L["Close and return"])
				empty.Primary.psAction = function() GF.CloseAndReturn(guide.id) end
				empty.Primary:Show()
				W.SetButtonText(empty.Secondary, L["Browse guides"])
				empty.Secondary.psAction = function() UI.ShowPicker() end
				empty.Secondary:Show()
			elseif choiceFrom then

				empty.Text:SetText(L["Choose where to level next."])
				W.SetButtonText(empty.Primary, L["Choose your path"])
				empty.Primary.psAction = function() UI.ShowRouteChoice(choiceFrom) end
				empty.Primary:Show()
				GF.PlayNext.Paint(nil, guide.id)
			elseif afterRun then


				empty.Title:SetText(L["Quests picked up"])
				empty.Text:SetText(L["After the run: hand them in and take the follow-ups."])
				W.SetButtonText(empty.Primary, L["Hand in the quests"])
				empty.Primary.psAction = function() UI.DungeonsSection.HandIn(afterRun) end
				empty.Primary:Show()
				W.SetButtonText(empty.Secondary, L["Choose a guide"])
				empty.Secondary.psAction = function() UI.ShowPicker() end
				empty.Secondary:Show()
			elseif nextGuide then

				empty.Text:SetText(string.format(L["%s is done."], "|c" .. Theme.Hex("text") .. UI.GuideLabel(guide) .. "|r"))
				GF.PlayNext.Paint(nextGuide, guide.id)
			else
				empty.Text:SetText(L["Nice work. Pick your next guide to keep going."])
				GF.PlayNext.Paint(nil, guide.id)
			end

			if guide and not (back or afterRun) then GF.EndQuestLines(guide.id) end
		end
		empty.Glyph:SetTexture(Theme.Media(glyph))
		W.Color(empty.Glyph, color)
		empty.Glyph:SetSize(36, 36)
		W.Color(empty.Glyph.Glow, color, 0.16)
	end




	function GF.PaintSkip(shown, enabled)
		local b = nav.Skip
		b:SetShown(shown and GF.On("skipButton") and true or false)
		if enabled then b:Enable() else b:Disable() end
		local a = enabled and 1 or 0.35
		W.Color(b.Icon, "textDim", a)
		W.Color(b.Label, "textDim", a)
	end



	function GF.AnchorHeader()
		local prev = nav.Menu
		for _, b in ipairs(nav.psButtons) do
			b:ClearAllPoints()
			b:SetPoint("RIGHT", prev, "LEFT", 0, 0)
			if b:IsShown() then prev = b end
		end
		nav.Skip:ClearAllPoints()
		nav.Skip:SetPoint("RIGHT", prev, "LEFT", -2, 0)
	end
	local function anchorSkip() GF.AnchorHeader() end





	function GF.StepCount(guide, index, E)

		local count = UI.StepTotal(E) or 0
		local plain = string.format("%d / %d", index and UI.StepNo(index, E) or count, count)
		local secs = guide.sections
		local step = index and guide.steps and guide.steps[index]
		if not (step and type(secs) == "table" and secs[1] and E and E.GuideKind and E.GuideKind() == "profession") then
			return plain, plain, plain
		end
		local n = step.section or 0
		local k, of = 0, 0
		for i, s in ipairs(guide.steps) do
			if (s.section or 0) == n and not UI.StepHidden(i, E) then
				of = of + 1
				if i <= index then k = of end
			end
		end
		if of == 0 then return plain, plain, plain end
		k = max(1, k)
		local sec = secs[n]
		local KC = ns.KindCraft
		local function skill(s) return (s.skillLine and KC and KC.SkillName(s.skillLine)) or s.skill or "" end
		if not sec then
			return string.format(L["%s · %d of %d"], skill(secs[1]), k, of), string.format("%d/%d", k, of), plain
		end
		local band = (sec.from and sec.to) and (sec.from .. "-" .. sec.to) or nil
		if not band then return string.format(L["%s · %d of %d"], skill(sec), k, of), string.format("%d/%d", k, of), plain end
		return string.format(L["%s · %d of %d"], skill(sec) .. " " .. band, k, of),
			string.format(L["%s · %d/%d"], band, k, of), plain
	end

	local function navigatorFor(guide, index)
		local E = Engine()
		if guide then



			if GF.catchingUp ~= "guides" then
				local full, short, plain = GF.StepCount(guide, index, E)
				nav.psCountFull, nav.psCountShort, nav.psCountPlain = full, short, plain
				nav.Steps.Count:SetText(compact() and short or full)
				nav.Title:SetText(guide.title or guide.id)
			end
			nav.psMeta = UI.GuideMeta(guide)
			nav.psExperimental = ns.Guides.IsExperimental and ns.Guides.IsExperimental(guide) or nil
		else
			nav.Steps.Count:SetText("")
			nav.Title:SetText(L["Nolvus"])
			nav.psMeta, nav.psExperimental = nil, nil
		end
		W.SetIconState(nav.Prev, false, guide ~= nil)
		W.SetIconState(nav.Next, false, guide ~= nil and index ~= nil)
		GF.PaintSkip(guide ~= nil, guide ~= nil and index ~= nil)
		nav.Report:SetShown(guide ~= nil and GF.On("reportButton"))
		local SL = UI.StepList
		nav.AllSteps:SetShown(guide ~= nil and SL ~= nil and GF.On("allStepsButton"))
		W.SetIconState(nav.AllSteps, SL and SL.On() or false, true)
		anchorSkip()

		nav.Steps:SetShown(guide ~= nil and GF.On("stepCount"))
		nav.Title:ClearAllPoints()
		if guide and nav.Steps:IsShown() then
			nav.Title:SetPoint("LEFT", nav.Steps, "RIGHT", 8, 0)
		else
			nav.Title:SetPoint("LEFT", nav, "LEFT", PAD, 0)
		end
		if GF.catchingUp == "guides" then return end


		local navW = nav:GetWidth() or 0
		if guide and navW > 0 and nav.psCountShort and nav.psCountShort ~= nav.psCountFull and not compact() then
			local right = 0
			for _, b in ipairs({ nav.Menu, nav.Lookup, nav.Report, nav.Nearby, nav.AllSteps, nav.Skip }) do
				if b:IsShown() then right = right + b:GetWidth() end
			end
			nav.Steps.Count:SetText(nav.psCountFull)
			if nav.Steps.Count:GetStringWidth() > navW - 8 - 48 - right - 12 then nav.Steps.Count:SetText(nav.psCountShort) end
		end


		local cw = max(floor(nav.Steps.Count:GetStringWidth() + 0.5), floor(40 * GF.Num("stepNumberSize") + 0.5))
		nav.Steps.Count:SetWidth(cw)
		nav.Steps:SetWidth(24 + cw + 24)
	end








	function GF.LastRow(i)
		local last = card.Last
		local r = last.Rows[i]
		if r then return r end
		r = CreateFrame("Button", nil, last)
		r:SetHeight(UP_ROW)
		W.Hover(r)
		r.Num = GF.SizeAs(T(r, "number", "textMuted"), "up")
		r.Num:SetJustifyH("RIGHT")
		r.Num:SetWidth(22)
		r.Icon = r:CreateTexture(nil, "ARTWORK")
		r.Icon:SetSize(13, 13)
		W.Color(r.Icon, "textMuted")
		r.Text = GF.SizeAs(T(r, "label", "textMuted"), "up")
		r.Text:SetJustifyH("LEFT")
		r.Text:SetWordWrap(false)
		r:SetAlpha(0.7)
		r:SetScript("OnClick", function(self)
			local E = Engine()
			if E and E.Goto and self.psIndex then E.Goto(self.psIndex) end
		end)
		r:SetScript("OnEnter", function(self)
			W.Tooltip(self, tooltipAnchor(), self.psTitle or "", { { L["Click to jump to this step"], Theme.Accent() } })
			GF.HoverIn()
		end)
		r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		last.Rows[i] = r
		return r
	end

	function GF.FillLast(E, index)
		local last = card.Last
		local want = compact() and 0 or floor(tonumber(ns.Get("guideWindow.lastSteps")) or 0)
		want = max(0, min(5, want))

		local found, views = {}, {}
		if want > 0 and type(index) == "number" then
			for s = index - 1, 1, -1 do
				local sv = E.GetStepView(s)
				if sv and sv.status ~= "na" and not sv.along and not UI.StepHidden(s, E) then
					local k = #found + 1
					found[k], views[k] = s, sv
					if #found >= want then break end
				end
			end
		end
		local n = #found
		for i = 1, n do
			local s, v, r = found[n + 1 - i], views[n + 1 - i], GF.LastRow(i)
			local skipped = v.skipped or v.status == "skipped"
			r.psIndex, r.psView = s, v
			r.psStatus = skipped and "skipped" or v.status
			r.psSummary = UI.StepSummary(v)
			r.psTitle = v.title or r.psSummary
			r.Num:SetText(UI.StepNo(s, E))
			r.Icon:SetTexture(Theme.VerbIcon(UI.FirstVerb(v)))
			local text = r.psSummary
			if skipped then text = text .. "  |c" .. Theme.Hex("textMuted") .. L["skipped"] .. "|r" end
			r.Text:SetText(text)
			W.Color(r.Text, "textMuted")
			r:Show()
		end
		for i = n + 1, #last.Rows do
			local r = last.Rows[i]
			r.psIndex, r.psView, r.psStatus, r.psSummary, r.psTitle = nil, nil, nil, nil, nil
			r:Hide()
		end

		GF.FitNumColumn(last.Rows, n)
		last.psCount = n
		last:SetShown(n > 0)
	end

	local function fillUpcoming(E, index)
		for i = 1, #upRows do upRows[i]:Hide() end
		local want = compact() and 0 or (ns.Get("ui.upcoming") or 0)

		local rowsShown = upcomingOpen() or not GF.Shows("upnextHead", true)
		local n, count = 0, E.GetStepCount and E.GetStepCount() or 0
		local i = index + 1
		while n < want and i <= count do
			local v = E.GetStepView(i, true)
			if v and v.status ~= "na" and not v.along and not UI.StepHidden(i, E) then
				n = n + 1
				local r = upRow(n)
				r.psIndex = i
				r.psSummary = UI.StepSummary(v)

				local warn = false
				for _, gv in ipairs(v.goals) do
					if gv.pinOpen then warn = warn == true or gv.pinOpen end
				end
				if warn then r.psSummary = r.psSummary .. " (" .. (warn == true and L["pinned, still open"] or L["still open"]) .. ")" end
				r.Num:SetText(UI.StepNo(i, E))
				r.Icon:SetTexture(Theme.VerbIcon(UI.FirstVerb(v)))
				r.Text:SetText(r.psSummary)
				W.Color(r.Text, warn and "warning" or "textDim")
				r:SetShown(rowsShown)


				GF.Hook("guideUpRow", r, v, i)
			end
			i = i + 1
		end
		upnext.psCount = n
		GF.FitNumColumn(upRows, n)
		local open = upcomingOpen()
		upnext.Toggle.Label:SetText(n == 1 and L["Up next \194\183 1 step"] or string.format(L["Up next \194\183 %d steps"], n))
		upnext.Toggle.Icon:SetTexture(Theme.Media(open and "chevron-up" or "chevron-down"))
		upnext:SetShown(n > 0)
	end



	local function nextOf(E, index, groups, focus)
		for gi = (focus or 0) + 1, #groups do
			local g = groups[gi]
			if not g.done then return UI.GroupName(view, g), g.kind end
		end

		local count = E.GetStepCount and E.GetStepCount() or 0
		for s = index + 1, count do
			local v = E.GetStepView(s, true)



			if v and v.status ~= "na" and not v.along and not UI.StepHidden(s, E) and not (E.StepPasses and E.StepPasses(s)) then






				local title = v.title
				if type(title) == "string" and title ~= "" and E.GuideKind and E.GuideKind() == "profession" then
					local KC = ns.KindCraft
					for gi, gv in ipairs(v.goals or {}) do
						if gv.t == "skill" and KC and KC.GatherAction then
							local G = E.GetGuide and E.GetGuide()
							local st = G and G.steps and G.steps[s]
							local goal = st and st.goals and st.goals[gi]
							local action = KC.GatherAction(v, goal)
							local level = tonumber(goal and goal.level)
							if action and level and KC.RowAction and KC.RowAction(E.GetStepView(index, true)) == action then
								return string.format(L["the same, until %d"], level), "here", true
							end
							return action, "here", true
						end
					end
					local action
					if KC and KC.GatherTitle then action = select(3, KC.GatherTitle(v)) end
					action = action or title:match("^(.-) \194\183 ") or title
					local verb, rest = action:match("^(%S+) %d+ (.+)$")
					return verb and (verb .. " " .. rest) or action, "here", true
				end
				local gs, f = UI.StepGroups(v)
				local g = gs[f or 1] or gs[1]
				if g then return UI.GroupName(v, g), g.kind, true end
				return nil
			end
		end
		return nil
	end



	local function alongKeys(g)
		local a = g.quest and g.oi and ("q" .. g.quest .. ":" .. g.oi) or nil
		local id = g.npc or g.item or g.object
		local b = id and ((g.t or "") .. ":" .. id .. ":" .. (g.quest or "")) or nil
		return a, b
	end











	local function fillAlong(E)
		for i = 1, #alongRows do alongRows[i]:Hide() end
		if not GF.Shows("along", not compact()) or not E.GetAlong then
			along:Hide()
			return
		end
		local inStep = {}
		for _, g in ipairs(view and view.goals or {}) do
			if g.status ~= "na" then
				local a, b = alongKeys(g)
				if a then inStep[a] = true end
				if b then inStep[b] = true end
			end
		end
		local n, untilStep, mixed = 0, nil, false



		local stillToDo = GF.KindHas("stillToDo", "stillToDo")


		local back = 0
		for _, b in ipairs(stillToDo and E.GetBehind and E.GetBehind() or {}) do
			if n < ALONG_MAX then
				n, back = n + 1, back + 1
				local r = alongRow(n)
				local where = b.zone and (b.yards and string.format(L["back in %s, %s"], b.zone, ns.FormatDistance(b.yards)) or string.format(L["back in %s"], b.zone)) or nil
				local quest = ns.Quoted(b.title or (L["Quest"] .. " " .. b.quest))
				r.psStep, r.psGoal, r.psTitle, r.psPin, r.psBehind, r.psQuest = nil, nil, b.title, nil, b.quest, b.quest
				r.psPlace, r.psCarried = true, nil

				r.psFacts = { quest = quest, zone = b.zone, yards = b.yards }
				r.Icon:SetTexture(Theme.VerbIcon("turnin"))
				r.Text:SetText(where and string.format(L["Still to do: %s, %s"], quest, where) or string.format(L["Still to do: %s"], quest))
				r:Show()
			end
		end





		local carried = stillToDo and GF.On("questLogNotices") and GF.live and ns.RoutePlan and ns.RoutePlan.Carried()
		if carried and #carried > 0 and n < ALONG_MAX then
			n, back = n + 1, back + 1
			local r, xp = alongRow(n), 0
			for _, c in ipairs(carried) do xp = xp + (c.xp or 0) end
			r.psStep, r.psGoal, r.psTitle, r.psPin, r.psBehind, r.psQuest = nil, nil, L["Finished quests you're still carrying"], nil, nil, nil
			r.psPlace, r.psCarried = nil, true
			r.Icon:SetTexture(Theme.VerbIcon("turnin"))
			local text = #carried == 1 and L["1 finished quest to hand in elsewhere"] or string.format(L["%d finished quests to hand in elsewhere"], #carried)
			r.psFacts = { text = text, count = #carried, xp = xp > 0 and xp or nil }
			r.Text:SetText(xp > 0 and string.format(L["%s (%s XP)"], text, ns.Thousands(xp)) or text)
			r:Show()
		end
		local list, byKey = {}, {}
		for _, s in ipairs(E.GetAlong()) do
			for _, gv in ipairs(s.goals) do
				local a, b = alongKeys(gv)
				if not ((a and inStep[a]) or (b and inStep[b])) then
					local key = a or b
					key = key and (key .. ":" .. (gv.progress and gv.progress.max or "")) or nil
					local place = gv.map and gv.x and gv.y and true or nil
					local kept = key and byKey[key]
					if kept then
						kept.pin = kept.pin or s.pin
						if place and not kept.place then
							kept.gv, kept.step, kept.place = gv, gv.step or s.index, place
						end
					else
						kept = { s = s, gv = gv, step = gv.step or s.index, place = place, pin = s.pin }
						list[#list + 1] = kept
						if key then byKey[key] = kept end
					end
				end
			end
		end
		for _, e in ipairs(list) do
			if n < ALONG_MAX then
				local s, gv = e.s, e.gv
				n = n + 1
				if not s.untilStep or (untilStep and untilStep ~= s.untilStep) then mixed = true end
				untilStep = untilStep or s.untilStep
				local r = alongRow(n)
				r.psStep, r.psGoal, r.psTitle, r.psPin, r.psBehind, r.psQuest = e.step, gv.index, s.title or UI.GoalLine(gv), e.pin, nil, gv.quest
				r.psPlace, r.psCarried, r.psFacts = e.place, nil, nil
				r.Icon:SetTexture(Theme.VerbIcon(gv.t))
				UI.SetCounted(r.Text, UI.GoalLine(gv))
				r:Show()
			end
		end
		along.Label:SetText(back == n and L["Still to do"] or (untilStep and not mixed) and string.format(L["Along the way, until step %d"], UI.StepNo(untilStep, E)) or L["Along the way"])
		along:SetShown(n > 0)
	end





	local function fillAfter(E, index, groups, focus)
		if compact() then
			after:Hide()
			return
		end
		local whole = wholeStep() or not focus
		if not whole then
			for gi = focus + 1, #groups do
				if not groups[gi].done then
					after:Hide()
					return
				end
			end
		end
		local persons, at = 0, nil
		for gi, g in ipairs(groups) do
			if g.kind ~= "here" then
				persons = persons + 1
				if gi == focus then at = persons end
			end
		end
		if not whole then at = nil end
		local name, kind, later = nextOf(E, index, groups, focus)
		if name and name ~= "" then
			local hex = Theme.Hex(kind == "npc" and "npc" or (kind == "object" and "object" or "textDim"))


			after.Text:SetText((later and L["Next step:"] or L["Then:"]) .. " |c" .. hex .. name .. "|r")
		else
			after.Text:SetText("")
		end
		if at and persons > 1 then
			after.Count:SetText(string.format(L["Person %d of %d"], at, persons))
		else
			after.Count:SetText("")
		end
		after:SetShown((name and name ~= "") or (at and persons > 1) and true or false)
	end





	local function shownGroup(v, groups, focus)
		if focus and groups[focus] then return groups[focus] end
		local all = {}
		for i in ipairs(v.goals) do all[#all + 1] = i end
		return { kind = "here", goals = all, done = true }
	end








	local function shownGoals(v, group)
		local list, others = {}, 0
		for _, gi in ipairs(group.goals or {}) do
			local goal = v.goals[gi]
			local ran, taken
			if goal then ran, taken = GF.HookValue("guideTakes", goal) end
			if goal and goal.status ~= "na" and not goal.folded and not (ran and taken == true) and not GF.RegionCovers(v, gi) then
				list[#list + 1] = UI.ReadingGoal(v, goal)
				if not goal.header then others = others + 1 end
			end
		end
		if others == 0 then return list, nil end
		local out, header = {}, nil
		for _, goal in ipairs(list) do
			if goal.header then header = header or goal else out[#out + 1] = goal end
		end
		return out, header
	end










	local function cardGoals(v, groups, focus)
		local _, header = shownGoals(v, shownGroup(v, groups, focus))


		local CC, E = GF.live and UI.ClassCard or nil, Engine()
		local fold = CC and E and E.GetGuide and CC.Fold(E.GetGuide(), v)
		local list = {}
		for gi, goal in ipairs(v.goals) do
			if goal.status ~= "na" and not goal.folded and gi ~= fold and not (header and header.index == gi) and not GF.RegionCovers(v, gi) then
				list[#list + 1] = UI.ReadingGoal(v, goal)
			end
		end
		return list, header
	end



	local function rowWho(goal, groups, focus)
		local grp = focus and goal.group ~= focus and groups[goal.group]
		if not grp or not grp.name or grp.name == "" or (grp.kind ~= "npc" and grp.kind ~= "object") then return nil end
		return "|c" .. Theme.Hex(grp.kind) .. grp.name .. "|r"
	end





	local function countsOf(list, here)
		if here then
			local kills, items, other, gotos = 0, 0, 0, 0
			for _, g in ipairs(list) do
				if g.status ~= "done" and g.status ~= "skipped" then
					if g.t == "kill" then
						kills = kills + 1
					elseif g.t == "collect" then
						items = items + 1
					elseif g.t == "goto" then
						gotos = gotos + 1
					else
						other = other + 1
					end
				end
			end
			local all = kills + items + other
			if all == 0 then all = gotos end
			if all == 0 then return nil end
			if other > 0 or kills + items == 0 then return all == 1 and L["1 goal"] or string.format(L["%d goals"], all) end
			if items == 0 then return kills == 1 and L["1 kill"] or string.format(L["%d kills"], kills) end
			if kills == 0 then return items == 1 and L["1 item"] or string.format(L["%d items"], items) end
			return string.format(L["%d kills and items"], all)
		end
		local n, kinds = { quest = 0, handin = 0, task = 0 }, {}
		for _, g in ipairs(list) do
			if g.status ~= "done" and g.status ~= "skipped" then
				local k = (g.t == "accept" and "quest") or (g.t == "turnin" and "handin") or "task"
				if n[k] == 0 then kinds[#kinds + 1] = k end
				n[k] = n[k] + 1
			end
		end
		if #kinds == 0 then return nil end
		for i, k in ipairs(kinds) do
			local c = n[k]
			if k == "quest" then
				kinds[i] = c == 1 and L["1 quest"] or string.format(L["%d quests"], c)
			elseif k == "handin" then
				kinds[i] = c == 1 and L["1 hand-in"] or string.format(L["%d hand-ins"], c)
			else
				kinds[i] = c == 1 and L["1 task"] or string.format(L["%d tasks"], c)
			end
		end
		return table.concat(kinds, ", ")
	end




	local function paintLine(l, key, icon, iconColor, text, list, title, open)
		l.psKey, l.psGoals, l.psTitle, l.psDungeon = key, list, title, nil
		l.psOut, l.psOutItem, l.psOutFix, l.psRoom, l.psInfo, l.psNear, l.psBack = nil, nil, nil, nil, nil, nil, nil
		if l.Close then l.Close:Hide() end
		l.Icon:SetTexture((icon == "check" or icon == "icon-dungeon" or icon == "skip" or icon == "cross") and Theme.Media(icon) or Theme.VerbIcon(icon))
		W.Color(l.Icon, iconColor)
		l.Text:SetText(text)
		if l ~= fold.glow then W.Color(l.Text, "textDim") end
		l.Chevron:SetTexture(Theme.Media(key == "dungeon" and "chevron-right" or open and "chevron-up" or "chevron-down"))
		l.Chevron:Show()
		l.psK = nil
		l:SetAlpha(1)
		l:Show()
	end

	local DOT = "  \194\183  "



	function GF.LevelText(v)
		if v % 1 == 0 then return string.format("%d", v) end
		return string.format("%.1f", floor(v * 10) / 10)
	end





	local function fillCard(sameFocus)


		GF.FillRegions(view)
		local groups, focus = UI.StepGroups(view)
		local g = shownGroup(view, groups, focus)
		focusGroup = g
		if not sameFocus then resetModel() end
		local _, header = shownGoals(view, g)
		person.psHeaderGoal = header
		paintPerson(g)




		local why = view.why or view.travel or view.chosen
		person.Why:SetText(why or "")
		person.Why:SetShown(why ~= nil)
		local E = Engine()



		local sv = view.section
		card.Section:SetText(sv and sv.title or "")
		if sv then W.Color(card.Section, sv.state == "current" and "accent" or "textDim") end

		card.Section:SetShown(sv ~= nil and not GF.RegionShown("meter"))
		person:Show()


		local CC = GF.live and UI.ClassCard or nil
		local guide = E.GetGuide and E.GetGuide()
		local step = guide and guide.steps and guide.steps[view.index]
		local classHex = CC and CC.Fill(guide, view.index, view) or nil

		local classFold = CC and guide and CC.Fold(guide, view)
		local t = targetOf()
		local n, m = 0, 0
		area.n = 0


		local partySaid = {}
		local missingSaid = {}
		local escortSaid = false
		local finderSaid = false
		local reasonSaid = {}




		local function addRow(goal, who, aside, rec)
			n = n + 1
			local r = goalRow(n)
			local last = model.last[goal.index]
			local pop = (rec and rec.pop) or (not rec and sameFocus and goal.status == "done" and last ~= nil and last ~= "done")
			if rec then rec.pop = nil end
			local isCurrent = view.current ~= nil and goal.index == view.current and goal.status == "active"
			local party = UI.GroupLine(goal)
			local escort = UI.EscortLine(goal) ~= nil
			local finder = UI.FinderLine(goal) ~= nil
			local raw = classHex and step and step.goals[goal.index]
			local hex = raw and CC.Colours(raw) and classHex or nil
			local reason = goal.unavailable and goal.quest or nil

			if r.psRowInfo then r.psRowInfo.title = nil end
			paintRow(r, goal, pop and true or false, sameFocus, isCurrent, party and partySaid[party], goal.quest and missingSaid[goal.quest], escort and escortSaid, who, aside, hex, finder and finderSaid, reason and reasonSaid[reason])
			if reason then reasonSaid[reason] = true end
			if party then partySaid[party] = true end
			if escort then escortSaid = true end
			if finder then finderSaid = true end
			if goal.quest and goal.oi and goal.status ~= "skipped" then missingSaid[goal.quest] = true end
			GF.ShowMark(r, goal.status ~= "done" and goal.status ~= "skipped" and isTarget(goal, t) and not person.Mark:IsShown())
			r.psFold = rec
			if rec then
				rec.row = r
				r.psK = rec.k
				r:SetAlpha(rec.a or 1)
			else
				r.psK = nil
				r:SetAlpha(1)
			end
			r:Show()
			area.n = area.n + 1
			area.items[area.n], r.psAt = r, area.n
		end
		local function addLine(key, icon, iconColor, text, list, title, open)
			m = m + 1
			local l = cardLine(m)
			paintLine(l, key, icon, iconColor, text, list, title, open)
			area.n = area.n + 1
			area.items[area.n], l.psAt = l, area.n
			return l
		end






		local function addGrind(goal)
			if goal.t ~= "level" or not GF.live then return end
			local h = goal.status ~= "done" and GF.On("leftOut") and E.GrindHint and E.GrindHint(view.index)
			if h then
				local lv = (ns.Compat.GetPlayerInfo() or {}).level
				if h.lo and lv then
					local l = addLine("grindWhy", "level", "textDim", string.format(L["You're %d: the quests after this are level %s"], lv, UI.LevelRange(h.lo, h.hi)), nil, nil, false)
					l.psInfo = true
					l.Chevron:Hide()
				end
				if #h.nearby > 0 then
					local names = {}
					for k, o in ipairs(h.nearby) do names[k] = o.title end
					local l = addLine("grindNear", "accept", "textDim", string.format(L["Worth doing near here: %s"], table.concat(names, ", ")), nil, nil, false)
					l.psNear = h.nearby
					l.Chevron:SetTexture(Theme.Media("chevron-right"))
				end
			end


			local back = goal.status ~= "done" and step and GF.LevelBack(guide, step.goals[goal.index])
			if back then
				local l = addLine("grindBack", "level", "textDim", string.format(L["Level with %s meanwhile: this guide picks up at level %d"], back.title, tonumber(step.goals[goal.index].level)), nil, nil, false)
				l.psBack = back
				l.Chevron:SetTexture(Theme.Media("chevron-right"))
			end
			local DT = UI.DungeonToast
			local d = DT and DT.GrindLine and DT.GrindLine(guide, view, goal)
			if not d then return end
			local l = addLine("dungeon", "icon-dungeon", "dungeon", d.text, nil, d.name, false)
			l.psDungeon = d
		end

		local function goalsOf(grp)
			local list = shownGoals(view, grp)
			if classFold then
				for i = #list, 1, -1 do
					if list[i].index == classFold then table.remove(list, i) end
				end
			end
			return list
		end
		local function nameHex(grp)
			return Theme.Hex((grp.kind == "npc" or grp.kind == "object") and grp.kind or "text")
		end



		local function personOf(grp)
			if grp.kind == "npc" and grp.npc then return "npc:" .. grp.npc end
			if grp.kind == "object" and grp.object then return "object:" .. grp.object end
			return nil
		end
		fold.grow = nil
		if wholeStep() or not focus then


			for _, goal in ipairs(cardGoals(view, groups, focus)) do
				addRow(goal, rowWho(goal, groups, focus), focus ~= nil and goal.group ~= focus)
				addGrind(goal)
			end
		else






			local me, mine = personOf(g), {}
			if me then
				for gi = focus + 1, #groups do
					local who = personOf(groups[gi])
					if not who then break end
					if who == me then mine[gi] = true end
				end
				for gi = focus - 1, 1, -1 do
					local who = personOf(groups[gi])
					if not who then break end
					if who == me then mine[gi] = true end
				end
			end
			local mineBefore, mineAfter = {}, {}
			local later, laterOf = {}, {}
			for gi = focus + 1, #groups do
				local grp = groups[gi]
				local list2 = goalsOf(grp)
				if #list2 > 0 then
					local who = personOf(grp)
					local e = who and laterOf[who]
					if mine[gi] then
						for _, goal in ipairs(list2) do mineAfter[#mineAfter + 1] = goal end
					elseif e then
						for _, goal in ipairs(list2) do e.list[#e.list + 1] = goal end
					else
						e = { gi = gi, list = list2, prev = groups[gi - 1].kind }
						later[#later + 1] = e
						if who then laterOf[who] = e end
					end
				end
			end



			local before, names, named, early = {}, {}, {}, {}
			for gi = 1, focus - 1 do
				local grp = groups[gi]
				local list = goalsOf(grp)
				local who = personOf(grp)
				local e = who and laterOf[who]
				if #list > 0 and mine[gi] then
					for _, goal in ipairs(list) do mineBefore[#mineBefore + 1] = goal end
				elseif #list > 0 and e then
					local into = early[e]
					if not into then
						into = {}
						early[e] = into
					end
					for _, goal in ipairs(list) do into[#into + 1] = goal end
				elseif #list > 0 then
					for _, goal in ipairs(list) do before[#before + 1] = goal end
					if not (who and named[who]) then
						names[#names + 1] = "|c" .. nameHex(grp) .. UI.GroupName(view, grp) .. "|r"
						if who then named[who] = true end
					end
				end
			end
			for e, into in pairs(early) do
				for _, goal in ipairs(e.list) do into[#into + 1] = goal end
				e.list = into
			end
			if #before > 0 then
				addLine("before", "check", "success", table.concat(names, ", "), before, L["Done"], model.open.before)
				if model.open.before then
					for _, goal in ipairs(before) do addRow(goal, rowWho(goal, groups, focus), true) end
				end
			end


			local inPlace = GF.Shows("done", false)
			fold.serial = fold.serial + 1
			local list = mineBefore
			for _, goal in ipairs(goalsOf(g)) do list[#list + 1] = goal end
			for _, goal in ipairs(mineAfter) do list[#list + 1] = goal end
			local kept, doneList, first = {}, {}, nil
			for i, goal in ipairs(list) do
				local gi = goal.index
				local rec = fold.of[gi]
				if goal.status == "done" then
					if not rec and not model.folded[gi] and not inPlace then
						local last = model.last[gi]
						if sameFocus and last and last ~= "done" then
							rec = fold.start(gi)
						else
							model.folded[gi] = true
						end
					end
					if rec then
						rec.seen = fold.serial
						if not first or rec.at < first.at then first = rec end
					else
						doneList[#doneList + 1] = goal
					end
					kept[i] = rec or false
				else
					model.folded[gi] = nil
					if rec then fold.drop(rec) end
					kept[i] = true
				end
			end
			for i = fold.n, 1, -1 do
				if fold.list[i].seen ~= fold.serial then fold.drop(fold.list[i]) end
			end
			local done = #doneList
			if (done > 0 or first) and not inPlace then
				local l = addLine("done", "check", "success", string.format(L["%d done"], max(done, 1)), doneList, L["Done"], model.doneOpen)
				for i = 1, fold.n do fold.list[i].grow = nil end
				if done == 0 then

					fold.grow = l
					first.grow = true
					local k = first.k or 1
					l.psK = 1 - k
					l:SetAlpha(1 - k)
				elseif sameFocus and done > model.doneN and not Anim.Reduced() then
					fold.glow, fold.glowAt = l, GetTime()
					W.Color(l.Text, "accent")
					fold.run()
				end
			end
			model.doneN = done
			for i, goal in ipairs(list) do
				local k = kept[i]
				if k == true then
					addRow(goal, nil, false)
					addGrind(goal)
				elseif k then
					addRow(goal, nil, false, k)
				elseif model.doneOpen or inPlace then
					addRow(goal, nil, false)
				end
			end



			local shown = #later > CARD.ahead + 1 and CARD.ahead or #later





			local function namesOf(list2)
				local open, places = {}, {}
				for _, goal in ipairs(list2) do
					if goal.status ~= "done" and goal.status ~= "skipped" then
						local into = goal.t == "goto" and places or open
						into[#into + 1] = goal
					end
				end
				if #open == 0 then open = places end
				if #open == 0 or #open > 2 then return nil end
				local said = UI.GoalText(open[1])
				if open[2] then said = said .. ", " .. UI.GoalText(open[2]) end
				return said
			end
			local function groupLine(e)
				local gi, grp, list2 = e.gi, groups[e.gi], e.list
				local open = model.open[gi]
				local here = grp.kind ~= "npc" and grp.kind ~= "object"
				local counts = countsOf(list2, here)
				local said = counts and namesOf(list2)
				local name = UI.GroupName(view, grp)
				local muted = Theme.Hex("textMuted")
				if counts and here then
					local prev = e.prev == "npc" or e.prev == "object"
					local label = open and (prev and L["Then out here"] or L["Out here"])
						or ((prev and L["Then out here:"] or L["Out here:"]) .. " " .. (said or counts))
					addLine(gi, "goto", "textDim", label, list2, name, open)
				elseif counts then
					local tail = said and ("|c" .. muted .. DOT .. "|r" .. said) or ("|c" .. muted .. DOT .. counts .. "|r")
					addLine(gi, GROUP_VERB[grp.kind], "textDim", L["Then:"] .. " |c" .. nameHex(grp) .. name .. "|r" .. (open and "" or tail), list2, name, open)
				else
					addLine(gi, "check", "success", "|c" .. nameHex(grp) .. name .. "|r", list2, name, open)
				end
				if open then
					for _, goal in ipairs(list2) do addRow(goal, nil, true) end
				end
			end
			for i = 1, shown do groupLine(later[i]) end
			if shown < #later then
				local rest = {}
				for i = shown + 1, #later do
					for _, goal in ipairs(later[i].list) do rest[#rest + 1] = goal end
				end
				local counts = countsOf(rest, false)
				local text = string.format(L["+ %d more people"], #later - shown)
				if counts then text = text .. "|c" .. Theme.Hex("textMuted") .. DOT .. counts .. "|r" end
				addLine("more", "talk", "textDim", text, rest, L["Later in this step"], model.open.more)
				if model.open.more then
					for i = shown + 1, #later do groupLine(later[i]) end
				end
			end
		end





		local outList = GF.live and GF.On("leftOut") and E.LeftOutHere and E.LeftOutHere(view.index) or nil
		if outList and #outList > 0 then
			local open = model.open.leftOut
			local l = addLine("leftOut", "skip", "textMuted", string.format(L["%d left out here"], #outList), nil, L["Left out here"], open)
			l.psOut = outList
			if open then
				local grey = false
				for k, o in ipairs(outList) do
					local chain = o.fix and o.fix.kind == "chain"
					local text = "|c" .. Theme.Hex("text") .. o.title .. "|r" .. DOT .. o.text
					if chain then text = text .. DOT .. "|c" .. Theme.Hex("accent") .. L["Guide me"] .. "|r" end
					local il = addLine("leftOut" .. k, "accept", "textMuted", text, nil, o.title, false)
					il.psOutItem = o
					il.Chevron:SetTexture(Theme.Media("chevron-right"))
					il.Chevron:SetShown(chain)
					grey = grey or (o.fix ~= nil and o.fix.kind == "skipGrey")
				end
				if grey then
					local fl = addLine("leftOutFix", "skip", "accent", "|c" .. Theme.Hex("accent") .. L["Turn off Skip grey quests"] .. "|r", nil, L["Skip grey quests"], false)
					fl.psOutFix = true
					fl.Chevron:SetTexture(Theme.Media("chevron-right"))
				end
			end
		end





		if GF.live and GF.On("leftOut") and GF.On("questLogNotices") then
			if not sameFocus or model.offRoute == nil then
				local P = ns.RoutePlan
				model.offRoute = P and P.OffRoute and P.OffRoute() or false
			end
			local off = model.offRoute
			if off and #off >= GF.OFF_ROUTE_NUDGE and #off > (GF.offRouteClosed or 0) then
				local l = addLine("offRoute", "cross", "textMuted", string.format(L["%d quests aren't part of your route"], #off), nil, L["Clean up quest log (%d)"]:format(#off), false)
				l.psRoom = off
				l.Chevron:SetTexture(Theme.Media("chevron-right"))
				if l.Close then l.Close:Show() end
			end
		else

			model.offRoute = nil
		end





		local sm, am, dm = GF.RegionModel("stretch"), GF.RegionModel("areas"), GF.RegionModel("disenchant")
		local titled = (sm and sm.skill and sm.title) or (am and am.title) or (dm and dm.title)
		if (n == 0 and GF.RegionsActive() and GF.RegionsCoverAny() and not GF.RegionsKeepHeader()) or titled then person:Hide() end






		local open = 0
		for _, gv in ipairs(view.goals) do
			if (gv.status == "active" or gv.status == "pending") and gv.t ~= "note" then open = open + 1 end
		end






		local profession = E.GuideKind and E.GuideKind() == "profession"
		local trainGoal, others = nil, 0
		for _, gv in ipairs(view.goals) do
			if gv.t == "train" then trainGoal = gv elseif gv.t ~= "level" and gv.t ~= "note" then others = others + 1 end
		end
		local trainStep = profession and not titled and trainGoal and others == 0 and n >= 1 and rows[1].psGoal and person:IsShown()
		if trainStep then
			if rows[1].psGoal.t ~= "train" then GF.PaintGoalRow(rows[1], trainGoal, true) end
			n, m = 1, 0
		end
		local train = rows[1] and rows[1].psGoal and rows[1].psGoal.t == "train"
		local foldedTrain = false
		if not titled and n == 1 and m == 0 and (#groups <= 1 or trainStep) and ((open == 1 and g.kind == "here") or train) and person:IsShown()
			and profession then
			local r = rows[1]
			local goal = r.psGoal


			local head = person.psLabel
			if train and type(view.title) == "string" and view.title ~= "" then head = view.title:match("^(.-) \194\183 ") or view.title end
			if goal and (train or (goal.status ~= "done" and goal.status ~= "skipped")) and type(head) == "string" and head ~= "" then

				local verb, rest = head:match("^(%S+) %d+ (.+)$")
				if r.psCountText and verb then head = verb .. " " .. rest end
				UI.SetCounted(r.Text, UI.GoalLine(setmetatable({ text = head, subjectKind = false }, { __index = goal }), nil, nil, r.psCountText ~= nil))
				local where = person.Where:IsShown() and person.Where:GetText() or (trainStep and goal.map and UI.MapName(goal.map)) or nil
				local sub = r.Sub:IsShown() and r.Sub:GetText() or nil
				local line = where and sub and (sub:find(where, 1, true) and sub or (where .. " \194\183 " .. sub)) or where or sub


				if train and goal.status ~= "done" then
					for _, gv in ipairs(view.goals) do
						local lvl = gv.t == "level" and gv.status ~= "done" and tonumber(gv.level or gv.subject) or nil
						if lvl then
							local needs = string.format(L["needs level %d"], lvl)
							line = line and (line .. " \194\183 " .. needs) or needs
						end
					end
				end
				UI.SetCounted(r.Sub, line or "")
				r.Sub:SetShown(line ~= nil)
				r.psWhereTip = person.psWhereTip
				foldedTrain = train
				person:Hide()
				GF.ShowMark(r, isTarget(goal, t))


				r.psRowInfo.title = true
				GF.Hook("guideRow", r, goal, r.psRowInfo)
			end
		end
		for gi, goal in ipairs(view.goals) do model.last[gi] = goal.status end
		for i = n + 1, #rows do
			local r = rows[i]
			r:Hide()
			r.psGoal, r.psStatus, r.psFold, r.psK = nil, nil, nil, nil
		end
		for i = m + 1, #lines do lines[i]:Hide() end
		local i = area.n + 1
		while area.items[i] do
			area.items[i] = nil
			i = i + 1
		end
		local shown = ns.Get("ui.showNotes") and GF.Shows("tip", not compact()) or false
		local note = shown and view.note or nil

		if note and foldedTrain then note = note:gsub("^Needs level %d+%.%s*", "") end
		if note == "" then note = nil end


		local pic = shown and view.image and view.image.texture and view.image or nil
		if pic and not card.Tip.Image:SetTexture(pic.texture) then pic = nil end
		if not pic then card.Tip.Image:SetTexture(nil) end
		card.Tip.psImage = pic

		card.Tip.psNote = note
		card.Tip.Text:SetText(note or (pic and L["Picture of this spot"]) or "")
		card.Tip:SetShown(note ~= nil or pic ~= nil)

		card.Tip.psLine = E and E.GuideKind and E.GuideKind() == "profession" and true or nil
		card.Tip.psNote = note
		W.SetIcon(card.Tip.Toggle, card.Tip.psLine and "info" or tipOpen and "chevron-up" or "chevron-down")
		return groups, focus
	end

	local function showSteps(show)
		card:SetShown(show)
		after:SetShown(show and after:IsShown())
		along:SetShown(show and along:IsShown())
		GF.here:SetShown(show and GF.here:IsShown())
		upnext:SetShown(show and upnext:IsShown())
		empty:SetShown(not show)
	end

	local function render()
		if not F or not ns.IsLoggedIn() then return end
		local E, G = Engine(), ns.Guides
		local tl = GF.TabsOf(E)
		strip.psHasTabs = tl ~= nil
		strip.psTabN = tl and #tl or 0
		local guide = E and E.GetGuide and E.GetGuide()
		local list = G and G.List and G.List()
		if not guide then
			navigatorFor(nil)
			view, shownIndex, shownGuide, shownFocus = nil, nil, nil, nil
			setEmpty((list and #list > 0) and "noguide" or "noguides")
			showSteps(false)
			GF.Layout()
			return
		end
		local index = GF.catchUpIndex or (E.GetStepIndex and E.GetStepIndex())
		navigatorFor(guide, index)

		local k = GF.notices.stepSkip
		if k and k.guideId == guide.id then
			local sv = E.GetStepView(k.step, true)
			if not (sv and sv.skipped) then GF.notices.stepSkip = nil end
		end
		local v = index and E.GetStepView(index, true)
		if not v then
			view, shownIndex, shownGuide, shownFocus = nil, nil, guide.id, nil


			setEmpty(E.SkippedOut and E.SkippedOut() and "skippedout" or "complete")
			showSteps(false)
			GF.Layout()
			GF.PaintProgress(true)
			return
		end



		local live = index == (E.GetLiveStep and E.GetLiveStep())
		local notice = live and ((E.StartGate and E.StartGate(guide.id) and "notyet") or (E.AwayStart and E.AwayStart(guide.id) and "away"))
		if notice then
			view, shownIndex, shownGuide, shownFocus = nil, nil, guide.id, nil
			setEmpty(notice)
			showSteps(false)
			GF.Layout()
			return
		end
		local stepChanged = shownGuide ~= guide.id or shownIndex ~= index
		if stepChanged then tipOpen = ns.Get("ui.notesOpen") and true or false end
		view = v
		if v.skipped then GF.PaintSkip(true, false) end
		state = "steps"
		local _, f0 = UI.StepGroups(v)
		local focusChanged = stepChanged or shownFocus ~= f0
		local groups, focus = fillCard(not focusChanged)
		fillAfter(E, index, groups, focus)
		fillAlong(E)
		GF.FillHere(E)
		fillUpcoming(E, index)
		GF.FillLast(E, index)
		showSteps(true)
		GF.Layout()
		followCurrent(focusChanged)
		GF.PaintProgress(shownGuide == guide.id)
		if focusChanged and GF.live and F:IsVisible() and not GF.catchingUp and GF.On("stepAnim") then



			Anim.To(card, "alpha", 0, 1, GF.Dur(Anim.BASE), "out")
			Anim.To(card, "offset", -6, 0, GF.Dur(Anim.BASE), "out")
		end

		if GF.live and F:IsVisible() and not GF.catchingUp and UI.ClassCard then UI.ClassCard.Celebrate() end
		shownIndex, shownGuide, shownFocus = index, guide.id, focus
	end



	function GF.Render()
		render()
		if F then GF.Hook("guideRender", state == "steps" and view or nil, GF.SkinParts()) end
	end


	function GF.ShownStep() return shownIndex end




	function GF.Update()
		if not F or state ~= "steps" or not view then return GF.Render() end
		local E = Engine()
		local index = E.GetStepIndex and E.GetStepIndex()
		if index ~= shownIndex then return GF.Render() end
		local v = E.GetStepView(index, true)
		if not v then return GF.Render() end
		local groups, focus = UI.StepGroups(v)
		if focus ~= shownFocus then return GF.Render() end
		view = v
		fillCard(true)
		fillAfter(E, index, groups, focus)
		fillAlong(E)
		GF.FillHere(E)
		GF.Layout()
		GF.PaintProgress(true)
		followCurrent(false)
	end





	function GF.DismissOffRoute()
		local off = model and model.offRoute
		GF.offRouteClosed = type(off) == "table" and #off or math.huge
		GF.Refill()
	end

	function GF.Refill(opened)
		if not F or state ~= "steps" or not view then return end
		fillCard(true)
		GF.Layout()
		followCurrent(false, opened)
	end



	function GF.TimerTick()
		if not F or state ~= "steps" or not view or not F:IsVisible() then return end
		fillCard(true)
		GF.FillHere(Engine())
		GF.Layout()
		followCurrent(false)
	end

	function GF.UpdateTargets()
		if not F or state ~= "steps" or not focusGroup then return end
		local t = targetOf()
		GF.ShowMark(person, personMarked(t))
		for i = 1, #rows do
			local r = rows[i]
			if r:IsShown() and r.psGoal then
				GF.ShowMark(r, r.psGoal.status ~= "done" and r.psGoal.status ~= "skipped" and isTarget(r.psGoal, t) and not person.Mark:IsShown())
			end
		end
	end




	function GF.Metrics()
		readMetrics()
		return { pad = PAD, tabH = TAB_H, navH = NAV_H, progH = PROG_H, icon = ICON, textX = TEXT_X, rowMin = ROW_MIN,
			check = CHECK, rowPad = ROW_PAD, checkIn = CHECK_IN, upRow = UP_ROW, upToggle = UP_TOGGLE, glyphY = GF.GlyphY(), lineH = CARD.lineH }
	end








	local function hoverable(frame)
		if GF.live then frame:HookScript("OnEnter", function() GF.HoverIn() end) end
		return frame
	end

	local function draggable(frame)
		if not GF.live then return frame end
		ns.DragWindow(frame, F, { locked = function() return ns.Get("ui.locked") end, onStop = function() GF.DragStop() end })
		return hoverable(frame)
	end

	local function build()
		readMetrics()
		handOver()
		F = CreateFrame("Frame", GF.live and "NolvusQuestsGuideFrame" or nil, GF.live and ns.UIParent or GF.parent)


		Theme.TextScope(F, "ui.guideTextSize")
		if GF.live then
			F:SetFrameStrata("MEDIUM")






			F:Raise()
			F:SetFrameLevel(F:GetFrameLevel() + 1)
			F:SetClampedToScreen(true)
			F:SetMovable(true)
			F:EnableMouse(true)
		else

			F:EnableMouse(true)
			if F.SetMouseClickEnabled then F:SetMouseClickEnabled(false) end
		end
		F:SetSize(ns.Get("ui.width") or 340, 200)





		F.psGuide, F.psGuideWindow = true, true
		Theme.Skin(F, "window")
		F:SetScript("OnEnter", function() GF.HoverIn() end)
		GF.frame = F


		band = Theme.Band(F, "BACKGROUND", -5)
		band:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
		band:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)


		GF.veil = Theme.Scrim(F, GF.VEIL_FEATHER)
		band.Veil = Theme.Scrim(F, GF.VEIL_FEATHER)
		GF.veil:Hide()
		band.Veil:Hide()
		chrome[#chrome + 1] = band.Veil


		strip = CreateFrame("Frame", nil, F)
		strip:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
		strip:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
		strip:SetHeight(TAB_H)
		draggable(strip)
		strip.Rule = W.Divider(strip)
		strip.Rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
		strip.Rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
		strip.Add = W.IconButton(strip, "plus", 24, L["Open a guide in a new tab"], function()
			UI.ShowPicker({ newTab = true })
		end, 12)
		strip.Add.psOnEnter = function(self) GF.IconTipAbove(self) end
		hoverable(strip.Add)
		chrome[#chrome + 1] = strip

		F.psStrip = strip



		nav = CreateFrame("Frame", nil, F)
		nav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
		nav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
		nav:SetHeight(NAV_H)
		draggable(nav)
		nav.Rule = W.Divider(nav)
		nav.Rule:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", 0, 0)
		nav.Rule:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)


		nav.TitleBar = nav:CreateTexture(nil, "BACKGROUND", nil, -4)
		nav.TitleBar:SetTexture(Theme.Media("white"))
		nav.TitleBar:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, 0)
		nav.TitleBar:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 1)
		W.Painter(nav.TitleBar, function(t)
			local top, bottom = { Theme.Color("sky") }, { Theme.Color("skyBottom") }
			if t.SetGradient and CreateColor then
				t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 1), CreateColor(top[1], top[2], top[3], 1))
			else
				t:SetVertexColor(top[1], top[2], top[3], 1)
			end
		end)
		nav.TitleBar:Hide()

		nav.Close = CreateFrame("Button", nil, nav)
		nav.Close:SetSize(18, 18)
		nav.Close:SetPoint("RIGHT", nav, "RIGHT", -5, 0)
		W.Fill(nav.Close, "closeFill", "BACKGROUND", -3)
		local closeGlyph = W.Tex(nav.Close, "ARTWORK", "close", "closeGlyph")
		closeGlyph:SetSize(10, 10)
		closeGlyph:SetPoint("CENTER", nav.Close, "CENTER", 0, 0)
		W.Painter(nav.Close, function(b) Theme.Border(b, Theme.Color("closeEdge")) end)
		nav.Close:SetScript("OnEnter", function(self) W.Tooltip(self, tooltipAnchor(), L["Hide window"]) end)
		nav.Close:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		nav.Close:SetScript("OnClick", function()
			ns.Set("ui.shown", false)
			ns.Print(L["Guide window hidden. Type /nolvusquests to bring it back."])
		end)
		nav.Close:Hide()
		nav.Steps = CreateFrame("Frame", nil, nav)
		nav.Steps:SetSize(100, 24)
		nav.Steps:SetPoint("LEFT", nav, "LEFT", PAD - 6, 0)
		nav.Prev = W.IconButton(nav.Steps, "chevron-left", 24, L["Previous step"], function()
			local E = Engine()
			if E and E.Prev then E.Prev() end
		end)
		nav.Prev.psTipLines = { L["A look back: nothing changes."] }
		nav.Prev:SetPoint("LEFT", nav.Steps, "LEFT", 0, 0)
		nav.Steps.Count = GF.SizeAs(T(nav.Steps, "number", "text"), "count")
		nav.Steps.Count:SetJustifyH("CENTER")
		nav.Steps.Count:SetPoint("LEFT", nav.Prev, "RIGHT", 0, 0)
		nav.Next = W.IconButton(nav.Steps, "chevron-right", 24, L["Next step"], function()
			local E = Engine()
			if E and E.Next then E.Next() end
		end)
		nav.Next.psTipLines = { L["A look ahead: nothing is skipped. Skip moves on for good."] }
		nav.Next:SetPoint("LEFT", nav.Steps.Count, "RIGHT", 0, 0)
		nav.Menu = W.IconButton(nav, "menu", 24, L["Menu"], GF.OpenMenu)
		nav.Menu:SetPoint("RIGHT", nav, "RIGHT", -8, 0)
		GF.menuButton = nav.Menu

		nav.Lookup = W.IconButton(nav, "search", 24, L["Lookup"], function() UI.ShowLookup() end)
		nav.Lookup.psTipLines = { L["Search quests, NPCs, items, mounts and guides."] }
		nav.Lookup:SetPoint("RIGHT", nav.Menu, "LEFT", 0, 0)


		nav.Report = W.IconButton(nav, "bug", 24, L["Report a problem"], function() UI.ShowReport() end)
		nav.Report.psTipLines = { L["Write what went wrong, copy the report and paste it on the Nolvus Discord."] }
		nav.Report:SetPoint("RIGHT", nav.Lookup, "LEFT", 0, 0)
		nav.Report:Hide()

		nav.Nearby = W.IconButton(nav, "icon-goto", 24, L["Nearby services"], GF.OpenNearby)
		nav.Nearby.psTipLines = { L["Points the arrow at the nearest vendor, repair, inn, flight master or trainer."] }
		nav.Nearby:SetPoint("RIGHT", nav.Report, "LEFT", 0, 0)
		nav.Nearby:SetShown(ns.Get("nav.nearbyButton") ~= false)
		GF.nearbyButton = nav.Nearby


		nav.AllSteps = W.IconButton(nav, "layers", 24, L["All steps"], function()
			if UI.StepList then UI.StepList.Toggle() end
		end)
		nav.AllSteps.psTipLines = { L["Every step of the guide in one list. Click one to look at it."] }
		nav.AllSteps:SetPoint("RIGHT", nav.Nearby, "LEFT", 0, 0)
		nav.AllSteps:Hide()


		nav.Settings = W.IconButton(nav, "gear", 24, L["Settings"], function() UI.ShowOptions() end)
		nav.QuickSettings = W.IconButton(nav, "sliders", 24, L["Quick settings"], function(self)
			if UI.QuickSettings then UI.QuickSettings.Show(self) end
		end)
		nav.HandIn = W.IconButton(nav, "icon-turnin", 24, L["Hand in finished quests"], function()
			if ns.Handins and UI.GuideCarried then UI.GuideCarried() end
		end)
		nav.HandIn.psTipLines = { L["Points the arrow at every quest ready to hand in."] }
		nav.ChooseGuide = W.IconButton(nav, "guides", 24, L["Choose guide"], function() UI.ShowPicker() end)
		for _, b in ipairs({ nav.Settings, nav.QuickSettings, nav.HandIn, nav.ChooseGuide }) do b:Hide() end



		nav.psButtons = { nav.Lookup, nav.Report, nav.Nearby, nav.AllSteps, nav.Settings, nav.QuickSettings, nav.HandIn, nav.ChooseGuide }


		local skip = CreateFrame("Button", nil, nav)
		skip:SetHeight(24)
		W.Hover(skip, 0.7)
		skip.Icon = W.Tex(skip, "ARTWORK", "skip", "textDim")
		skip.Icon:SetSize(11, 11)
		skip.Icon:SetPoint("LEFT", skip, "LEFT", 7, 0)
		skip.Label = GF.SizeAs(T(skip, "small", "textDim"), "bar")
		skip.Label:SetPoint("LEFT", skip.Icon, "RIGHT", 5, 0)
		skip.Label:SetText(L["Skip"])
		skip:SetWidth(floor(7 + 11 + 5 + skip.Label:GetStringWidth() + 8 + 0.5))
		skip:SetScript("OnClick", function() GF.SkipStep() end)
		skip:SetScript("OnEnter", function(self)
			if self:IsEnabled() then
				W.Color(self.Icon, "text")
				W.Color(self.Label, "text")
			end
			local lines = { L["The guide moves on and remembers it. Undo in the banner, or go back to the step to unskip it."] }

			local E = Engine()
			local loses = self:IsEnabled() and E and E.SkipLoses and UI.SkipLosesText(E.SkipLoses())
			if loses then lines[#lines + 1] = { loses, Theme.Color("text") } end
			W.Tooltip(self, "ANCHOR_BOTTOM", L["Skip this step"], lines)
			GF.HoverIn()
		end)
		skip:SetScript("OnLeave", function(self)
			GF.PaintSkip(self:IsShown(), self:IsEnabled())
			W.HideTooltip(self)
		end)
		skip:Hide()
		nav.Skip = skip
		anchorSkip()
		nav.Title = GF.SizeAs(T(nav, "small", "textDim"), "bar")

		local countHit = CreateFrame("Frame", nil, nav.Steps)
		countHit:SetAllPoints(nav.Steps.Count)
		countHit:EnableMouse(true)
		countHit:SetScript("OnEnter", function(self)
			local lines = {}
			if view and view.title and view.title ~= "" then lines[#lines + 1] = view.title end

			if nav.psCountPlain and nav.psCountPlain ~= nav.psCountFull then
				lines[#lines + 1] = string.format(L["Step %s"], nav.psCountPlain)
			end
			if nav.psMeta and nav.psMeta ~= "" then lines[#lines + 1] = nav.psMeta end
			if nav.psExperimental then lines[#lines + 1] = { L["Experimental"], Theme.Color("experimental") } end
			W.Tooltip(self, tooltipAnchor(), nav.Title:GetText() or "", lines)
			GF.HoverIn()
		end)
		countHit:SetScript("OnLeave", function(self) W.HideTooltip(self) end)


		nav.Steps.Hit = countHit
		countHit:EnableMouseWheel(true)
		countHit:SetScript("OnMouseWheel", function(_, delta) GF.Scrub(delta) end)
		countHit:SetScript("OnMouseUp", function(_, button)
			if button ~= "LeftButton" or not UI.StepList then return end
			GF.ScrubDone()
			UI.StepList.Toggle()
		end)
		for _, b in ipairs({ nav.Menu, nav.Next, nav.Prev, nav.Skip }) do hoverable(b) end
		for _, b in ipairs(nav.psButtons) do hoverable(b) end



		for _, c in ipairs({ nav.Menu, nav.Skip, nav.Steps, nav.Title }) do chrome[#chrome + 1] = c end
		for _, c in ipairs(nav.psButtons) do chrome[#chrome + 1] = c end


		body = CreateFrame("Frame", nil, F)
		body:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, 0)
		body:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", 0, 0)
		body:SetHeight(100)

		card = CreateFrame("Frame", nil, body)
		Anim.Anchor(card, "TOPLEFT", body, "TOPLEFT", 0, 0)



		goals = W.Scroll(card)
		goals:SetHeight(0.01)
		goals:EnableMouseWheel(false)
		goals:SetScript("OnMouseWheel", goalsWheel)
		goals.psOnValue = W.ScrollTo
		goals.Bar:SetAlpha(0)
		goals.Bar:HookScript("OnEnter", function() GF.BarWake() end)
		goals.Bar:HookScript("OnLeave", function() GF.BarWake() end)


		person = CreateFrame("Button", nil, card)
		person:RegisterForClicks("LeftButtonUp")


		person.Hover = person:CreateTexture(nil, "BACKGROUND")
		person.Hover:SetTexture(Theme.Media("white"))
		person.Hover:SetAllPoints(person)
		W.Painter(person.Hover, function(t)
			local r, g, b, a = Theme.Wash("hover")
			t:SetVertexColor(r, g, b, a * 0.7)
		end)
		person.Hover:Hide()

		person.Mark = person:CreateTexture(nil, "ARTWORK")
		person.Mark:SetTexture(Theme.Media("white"))
		person.Mark:SetPoint("TOPLEFT", person, "TOPLEFT", 0, -6)
		person.Mark:SetPoint("BOTTOMLEFT", person, "BOTTOMLEFT", 0, 4)
		W.Painter(person.Mark, GF.PaintMark)
		person.Mark:Hide()
		person.Icon = person:CreateTexture(nil, "ARTWORK")
		person.Icon:SetSize(ICON + 1, ICON + 1)
		person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", PAD - 1, -11)
		person.Name = GF.SizeAs(T(person, "name", "personName"), "title")
		person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", TEXT_X, -10)
		person.Where = GF.SizeAs(T(person, "small", "textDim"), "detail")
		person.Where:SetPoint("TOPLEFT", person.Name, "BOTTOMLEFT", 0, -3)

		person.Why = GF.SizeAs(T(person, "small", "textDim"), "detail", 0)
		person.Why:SetJustifyH("LEFT")
		person.Why:SetWordWrap(true)
		person.Why:Hide()

		card.Section = T(card, "label", "accent")
		card.Section:SetJustifyH("LEFT")
		card.Section:SetWordWrap(false)
		card.Section:Hide()

		card.Last = CreateFrame("Frame", nil, card)
		card.Last.Rows = {}
		card.Last.psCount = 0
		card.Last:Hide()

		person.Rule = person:CreateTexture(nil, "ARTWORK")
		person.Rule:SetTexture(Theme.Media("white"))
		person.Rule:SetHeight(1)
		person.Rule:SetPoint("BOTTOMLEFT", person, "BOTTOMLEFT", PAD, 0)
		person.Rule:SetPoint("BOTTOMRIGHT", person, "BOTTOMRIGHT", -PAD, 0)
		W.Color(person.Rule, "separator")
		person.Rule:Hide()




		person:SetScript("OnClick", function(self)
			local group, goal = self.psGroup, nil
			for _, gi in ipairs(group and view and group.goals or {}) do
				local g = view.goals[gi]
				if g and g.map and g.x and (g.status == "active" or g.status == "pending") then
					goal = g
					break
				end
			end
			if not GF.AimGoal(goal) then pointAt(self.psPlace, self.psLabel) end
		end)
		person:SetScript("OnEnter", personEnter)
		person:SetScript("OnLeave", personLeave)
		person:SetScript("OnHide", personLeave)


		local tip = CreateFrame("Button", nil, card)
		W.Hover(tip, 0.6)
		tip.Text = T(tip, "note", "textDim")
		tip.Text:SetJustifyV("TOP")
		tip.Text:SetSpacing(3)
		GF.SizeAs(tip.Text, "note", 3)
		tip.Text:SetPoint("TOPLEFT", tip, "TOPLEFT", TEXT_X, -6)
		tip.Toggle = W.IconButton(tip, "chevron-down", 18, nil, nil, 10)

		tip.Image = tip:CreateTexture(nil, "ARTWORK")
		tip.Image:Hide()
		tip.Toggle:EnableMouse(false)
		tip.Toggle:SetPoint("TOPLEFT", tip, "TOPLEFT", PAD - 2, -3)
		tip:SetScript("OnClick", function()
			if tip.psLine then return end
			tipOpen = not tipOpen
			W.SetIcon(tip.Toggle, tipOpen and "chevron-up" or "chevron-down")
			GF.Layout()
		end)
		tip:SetScript("OnEnter", function()
			GF.HoverIn()
		end)
		tip:SetScript("OnLeave", function() W.HideTooltip(tip) end)
		card.Tip = tip


		after = CreateFrame("Frame", nil, body)
		after:SetHeight(28)
		after.Rule = W.Divider(after)
		after.Rule:SetPoint("TOPLEFT", after, "TOPLEFT", PAD, 0)
		after.Rule:SetPoint("TOPRIGHT", after, "TOPRIGHT", -PAD, 0)
		after.Text = GF.SizeAs(T(after, "label", "textDim"), "detail")
		after.Text:SetWordWrap(true)
		after.Text:SetMaxLines(2)
		after.Text:SetPoint("LEFT", after, "LEFT", PAD, 0)
		after.Count = GF.SizeAs(T(after, "small", "textMuted"), "detail")
		after.Count:SetJustifyH("RIGHT")
		after.Count:SetPoint("RIGHT", after, "RIGHT", -PAD, 0)



		along = CreateFrame("Frame", nil, body)
		along.Rule = W.Divider(along)
		along.Rule:SetPoint("TOPLEFT", along, "TOPLEFT", PAD, 0)
		along.Rule:SetPoint("TOPRIGHT", along, "TOPRIGHT", -PAD, 0)
		along.Label = GF.SizeAs(T(along, "small", "textMuted"), "up")
		along.Label:SetPoint("LEFT", along, "TOPLEFT", PAD, -UP_TOGGLE / 2)
		along:Hide()
		handOver()
		GF.BuildHere()

		upnext = CreateFrame("Frame", nil, body)
		local toggle = CreateFrame("Button", nil, upnext)
		toggle:SetHeight(UP_TOGGLE)
		W.Hover(toggle, 0.7)
		toggle.Rule = W.Divider(toggle)
		toggle.Rule:SetPoint("TOPLEFT", toggle, "TOPLEFT", PAD, 0)
		toggle.Rule:SetPoint("TOPRIGHT", toggle, "TOPRIGHT", -PAD, 0)
		toggle.Label = GF.SizeAs(T(toggle, "small", "textMuted"), "up")
		toggle.Label:SetPoint("LEFT", toggle, "LEFT", PAD, 0)
		toggle.Icon = toggle:CreateTexture(nil, "ARTWORK")
		toggle.Icon:SetSize(12, 12)
		toggle.Icon:SetPoint("RIGHT", toggle, "RIGHT", -PAD, 0)
		toggle.Icon:SetTexture(Theme.Media("chevron-down"))
		W.Color(toggle.Icon, "textMuted")
		toggle:SetScript("OnClick", function() ns.Set("ui.upcomingOpen", not upcomingOpen()) end)
		toggle:SetScript("OnEnter", function(self) W.Color(self.Label, "textDim"); GF.HoverIn() end)
		toggle:SetScript("OnLeave", function(self) W.Color(self.Label, "textMuted") end)
		upnext.Toggle = toggle


		local xp = CreateFrame("Frame", nil, body)
		xp:SetHeight(GF.XPROW.h)
		xp:EnableMouse(true)
		xp.Rule = W.Divider(xp)
		xp.Rule:SetPoint("TOPLEFT", xp, "TOPLEFT", PAD, 0)
		xp.Rule:SetPoint("TOPRIGHT", xp, "TOPRIGHT", -PAD, 0)
		xp.Icon = W.Tex(xp, "ARTWORK", "icon-level", "textMuted")
		xp.Icon:SetSize(11, 11)
		xp.Icon:SetPoint("LEFT", xp, "LEFT", PAD, -1)
		xp.Text = T(xp, "small", "textDim")
		xp.Text:SetPoint("LEFT", xp.Icon, "RIGHT", 7, 0)


		xp.Text:SetPoint("RIGHT", xp, "RIGHT", -PAD, 0)
		xp.Text:SetJustifyH("LEFT")
		xp.Text:SetWordWrap(true)
		xp.Text:SetMaxLines(2)


		xp.Rest = T(xp, "small", "textDim")
		xp.Rest:SetPoint("TOPLEFT", xp.Text, "BOTTOMLEFT", 0, -GF.XPROW.gap)
		xp.Rest:SetPoint("RIGHT", xp, "RIGHT", -PAD, 0)
		xp.Rest:SetJustifyH("LEFT")
		xp.Rest:SetWordWrap(false)
		xp.Rest:Hide()
		xp:SetScript("OnEnter", function(self)
			if self.psSummary or self.psLine then
				local lines = {}
				for _, l in ipairs({ self.psLine or false, self.psRest or false, self.psSummary or false }) do
					if l then lines[#lines + 1] = l end
				end
				W.Tooltip(self, tooltipAnchor(), L["Experience"], lines)
			end
			GF.HoverIn()
		end)
		xp:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		xp:Hide()
		GF.xp = xp




		local party = CreateFrame("Button", nil, body)
		party:SetHeight(28)
		party.Rule = W.Divider(party)
		party.Rule:SetPoint("TOPLEFT", party, "TOPLEFT", PAD, 0)
		party.Rule:SetPoint("TOPRIGHT", party, "TOPRIGHT", -PAD, 0)
		party.Icon = W.Tex(party, "ARTWORK", "icon-talk", "textMuted")
		party.Icon:SetSize(11, 11)
		party.Icon:SetPoint("LEFT", party, "LEFT", PAD, -1)
		party.GoOn = W.Link(party, L["Go on without them"], function()
			if ns.Party and ns.Party.GoOn then ns.Party.GoOn() end
		end, { role = "small" })
		party.GoOn.psTip = L["The step stops waiting for the party and moves on as usual."]
		party.GoOn:SetPoint("RIGHT", party, "RIGHT", -PAD, -1)
		party.GoOn:Hide()
		party.Text = T(party, "small", "textDim")
		party.Text:SetPoint("LEFT", party.Icon, "RIGHT", 7, 0)
		party.Text:SetPoint("RIGHT", party, "RIGHT", -PAD, 0)
		party.Text:SetJustifyH("LEFT")
		party.Text:SetWordWrap(false)
		party:SetScript("OnClick", function()
			if UI.PartyPanel then UI.PartyPanel.Toggle() end
		end)
		party:SetScript("OnEnter", function(self)
			W.Tooltip(self, tooltipAnchor(), L["Party"], { L["Click to show or hide the party panel."] })
			GF.HoverIn()
		end)
		party:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		party:Hide()
		GF.party = party


		banner = CreateFrame("Frame", nil, body)
		banner.Fill = banner:CreateTexture(nil, "BACKGROUND")
		banner.Fill:SetTexture(Theme.Media("white"))
		banner.Fill:SetAllPoints(banner)

		banner.Fill.psPaint = function(t) local r, g, b = Theme.Color(banner.psRole or "textDim"); t:SetVertexColor(r, g, b, 0.1) end
		W.Painter(banner.Fill, banner.Fill.psPaint)
		banner.Rule = W.Divider(banner)
		banner.Rule:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 0, 0)
		banner.Rule:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", 0, 0)
		banner.Icon = W.Tex(banner, "ARTWORK", "icon-level", "textDim")
		banner.Icon:SetSize(13, 13)
		banner.Icon:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD, -10)
		banner.Text = T(banner, "label", "text")
		banner.Text:SetWordWrap(true)
		banner.Text:SetJustifyV("TOP")
		banner.Text:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD + 21, -9)


		banner.Item = CreateFrame("Button", nil, banner)
		banner.Item:SetPoint("TOPLEFT", banner.Text, "TOPLEFT", 0, 0)
		banner.Item:SetPoint("BOTTOMRIGHT", banner.Text, "BOTTOMRIGHT", 0, 0)
		banner.Item:SetScript("OnEnter", function(self) W.ItemTip(self, self.psItem); GF.HoverIn() end)
		banner.Item:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		banner.Item:SetScript("OnClick", function(self) W.ItemClick(self.psItem) end)
		banner.Item:Hide()
		banner.Jump = CreateFrame("Button", nil, banner)
		banner.Jump:SetHeight(18)
		banner.Jump.Label = T(banner.Jump, "label", "accent")
		banner.Jump.Label:SetPoint("LEFT", banner.Jump, "LEFT", 0, 0)
		banner.Jump.Arrow = W.Tex(banner.Jump, "ARTWORK", "chevron-right", "accent")
		banner.Jump.Arrow:SetSize(11, 11)
		banner.Jump.Arrow:SetPoint("LEFT", banner.Jump.Label, "RIGHT", 3, 0)
		banner.Jump:SetScript("OnClick", function() GF.TakeBanner() end)
		banner.Jump:SetScript("OnEnter", function(self) W.Color(self.Label, "text"); GF.HoverIn() end)
		banner.Jump:SetScript("OnLeave", function(self) W.Color(self.Label, "accent") end)
		banner.Later = CreateFrame("Button", nil, banner)
		banner.Later:SetHeight(18)
		banner.Later.Label = T(banner.Later, "label", "textDim")
		banner.Later.Label:SetPoint("LEFT", banner.Later, "LEFT", 0, 0)
		banner.Later:SetScript("OnClick", function() GF.LaterBanner() end)
		banner.Later:SetScript("OnEnter", function(self) W.Color(self.Label, "text"); GF.HoverIn() end)
		banner.Later:SetScript("OnLeave", function(self) W.Color(self.Label, "textDim") end)

		banner.Close = W.IconButton(banner, "close", 24, L["Dismiss"], function() GF.DismissBanner() end, 12)
		banner.Close:SetPoint("TOPRIGHT", banner, "TOPRIGHT", -5, -3)
		banner:Hide()

		empty = CreateFrame("Frame", nil, body)
		empty.Glyph = empty:CreateTexture(nil, "ARTWORK")
		empty.Glyph:SetSize(36, 36)
		empty.Glyph.Glow = empty:CreateTexture(nil, "BACKGROUND")
		empty.Glyph.Glow:SetTexture(Theme.Media("glow"))
		empty.Glyph.Glow:SetSize(84, 84)
		empty.Glyph.Glow:SetPoint("CENTER", empty.Glyph, "CENTER", 0, 0)
		empty.Title = T(empty, "display", "text")
		empty.Title:SetJustifyH("CENTER")
		empty.Text = T(empty, "note", "textDim")
		empty.Text:SetJustifyH("CENTER")
		empty.Text:SetWordWrap(true)
		empty.Text:SetSpacing(3)
		local function act(b) if b.psAction then b.psAction() end end
		empty.Primary = W.Button(empty, "", act, { primary = true, width = 168 })
		empty.Secondary = W.Button(empty, "", act, { width = 168 })


		empty.Carried = W.Link(empty, "", act, { role = "note" })
		empty.Carried.psTip = L["A later guide of your route hands these in: keep them. Click to see each with its guide."]
		empty.Carried:Hide()
		empty.Stray = W.Link(empty, "", act, { role = "note" })
		empty.Stray.psTip = L["No guide of your route takes, works or hands these in. Click to see them and keep or abandon each."]
		empty.Stray:Hide()
		empty.act = act


		empty.LeftOut = T(empty, "note", "textMuted")
		empty.LeftOut:SetJustifyH("CENTER")
		empty.LeftOut:SetWordWrap(true)
		empty.LeftOut:SetSpacing(3)
		empty.LeftOut:Hide()


		foot = CreateFrame("Frame", nil, F)
		foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
		foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
		foot:SetHeight(PROG_H)
		draggable(foot)
		foot.Line = W.ProgressLine(foot, 3)
		W.Uncolor(foot.Line.Fill)
		W.Painter(foot.Line.Fill, GF.PaintProgressFill)
		foot.Line:SetPoint("LEFT", foot, "LEFT", PAD, 0)
		foot.Pct = GF.SizeAs(T(foot, "number", "textDim"), "bar")
		foot.Pct:SetJustifyH("RIGHT")
		foot.Pct:SetWidth(40)
		foot.Pct:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
		foot:SetScript("OnEnter", function(self)
			if self.psTotal and self.psTotal > 0 then
				W.Tooltip(self, tooltipAnchor(), L["Guide progress"], { string.format(L["%d of %d steps done"], self.psDone or 0, self.psTotal) })
			end
			GF.HoverIn()
		end)
		foot:SetScript("OnLeave", function(self) W.HideTooltip(self) end)


		grip = CreateFrame("Button", nil, F)
		grip:SetSize(16, 16)
		grip:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
		grip:SetFrameLevel(F:GetFrameLevel() + 10)
		grip.Icon = grip:CreateTexture(nil, "OVERLAY")
		grip.Icon:SetTexture(Theme.Media("resize"))
		grip.Icon:SetSize(10, 10)
		grip.Icon:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -1, 1)
		W.Color(grip.Icon, "textMuted", 0.6)
		grip:SetScript("OnEnter", function(self) W.Color(self.Icon, "text"); GF.HoverIn() end)
		grip:SetScript("OnLeave", function(self) W.Color(self.Icon, "textMuted", 0.6) end)
		grip:SetScript("OnMouseDown", GF.ResizeStart)
		grip:SetScript("OnMouseUp", GF.ResizeStop)
		grip:SetScript("OnHide", GF.ResizeStop)
		GF.grip = grip
		chrome[#chrome + 1] = grip

		GF.parts = {
			strip = strip, nav = nav, body = body, card = card, person = person, tip = tip, after = after,
			along = along, upnext = upnext, empty = empty, band = band, banner = banner, foot = foot, line = foot.Line, here = GF.here,
			goals = goals, last = card.Last,
		}
		GF.chrome = chrome


		local skinParts = { window = F, rows = rows }


		F.psGuideWindow = true
		for k, v in pairs(GF.parts) do skinParts[k] = v end
		function GF.SkinParts() return skinParts end
		handOver()



		if not GF.live then return end
		F:SetScript("OnShow", function()
			GF.UpdateXP()
			GF.Render()
		end)


		ns.WatchSight(F, "window")
		if UI.NameTargets then
			UI.NameTargets.Bind(F, function()
				local entries = {}
				if state ~= "steps" or not view then return entries end
				if person:IsShown() and focusGroup and focusGroup.kind == "npc" then
					entries[#entries + 1] = { owner = person, region = person.Name,
						goal = { t = "talk", npc = focusGroup.npc, npcName = focusGroup.name } }
				end
				local E = Engine()
				local g = E and E.GetGuide and E.GetGuide()
				local raw = g and g.steps and g.steps[view.index]
				for _, row in ipairs(rows) do


					if row:IsShown() and row.psGoal and inSight(row) then
						entries[#entries + 1] = { owner = row, region = row, wholeRow = true, goal = row.psGoal, right = true,
							controls = { row.Check, row.Skip, row.Alt, row.psGearPick },
							raw = raw and raw.goals and raw.goals[row.psGoal.index] }
					end
				end




				local here = GF.here
				local bb, bt = body:GetBottom(), body:GetTop()
				for _, r in ipairs(here and here:IsShown() and here.Rows or {}) do
					local v = r.psView
					local rb, rt = r:GetBottom(), r:GetTop()
					if r:IsShown() and v and r.psAt and rb and bb and rb >= bb - 0.5 and rt <= bt + 0.5 then
						entries[#entries + 1] = { owner = r, region = r, wholeRow = true, goal = v, right = true,
							controls = { r.Close }, raw = E and E.AlongGoal and E.AlongGoal(v.step, v.index) or nil }
					end
				end
				return entries
			end)
		end


		Theme.OnChanged(function() if ns.IsLoggedIn() then GF.Render() end end, true)
	end






	local function whenReady(fn)
		return function(...)
			if F and F:IsShown() and ns.IsLoggedIn() then fn(...) end
		end
	end












	local CATCH_GUIDE = 0.35
	GF.catchUpState = { entered = false }

	local function catchUpDone()
		GF.catchingUp, GF.catchUpIndex = nil, nil
		ns.Fire("CATCH_UP", false)
		GF.Render()
	end

	function GF.PlayCatchUp(guideId, step, chain)
		local cs = GF.catchUpState
		if not cs.entered then
			cs.queued = { guideId, step, chain }
			return
		end
		local passed = chain and #chain or 0
		if not (F and F:IsShown() and ns.IsLoggedIn()) or Anim.Reduced() then return end

		if not step or (step <= 2 and passed == 0) then return end
		local Count = nav.Steps.Count

		ns.Fire("CATCH_UP", true)
		local function roll()
			GF.catchingUp = "steps"
			local shown
			Count.psOnValue = function(_, v)
				local i = max(1, min(step - 1, floor(v)))

				if i ~= shown and not UI.StepHidden(i, Engine()) then
					shown = i
					GF.catchUpIndex = i
					GF.Render()
				end
			end

			local dur = min(2.5, 0.5 + 0.06 * (step - 1))
			Anim.To(Count, "value", 1, step - 0.001, dur, "in", catchUpDone)
		end
		if passed == 0 then return roll() end

		GF.catchingUp = "guides"
		local titles = {}
		for i, id in ipairs(chain) do
			local g = ns.Guides.Get(id)
			titles[i] = { g and (g.title or g.id) or id, g and #g.steps or 0 }
		end
		Count.psOnValue = function(o, v)
			local t = titles[min(passed, floor(v) + 1)]
			nav.Title:SetText(t[1])
			o:SetText(string.format("%d / %d", t[2], t[2]))
		end
		Anim.To(Count, "value", 0, passed - 0.001, min(1.2, CATCH_GUIDE * passed), "linear", function()
			if step > 1 then return roll() end
			catchUpDone()
		end)
	end



	function GF.TaxiChanged()
		if not ns.Get("guideWindow.hideTaxi") then return end
		GF.ApplyVisibility()
		ns.After(0.5, GF.ApplyVisibility)
	end





	if GF.live then
		ns.OnInit(function()
			build()
			GF.ApplyAll()
		end)




		ns.On("GUIDE_CHANGED", whenReady(function()
			local E = Engine()
			if E and E.StepChangeFollows and E.StepChangeFollows() then return end
			GF.Render()
		end))
		ns.On("STEP_CHANGED", whenReady(GF.Render))
		ns.On("STEP_UPDATED", whenReady(GF.Update))
		ns.On("AUCTION_BUYS_CHANGED", whenReady(GF.Refill))
		ns.On("PARTY_PROGRESS", whenReady(GF.Update))

		ns.On("CARRIED_CHANGED", whenReady(GF.Update))


		ns.RegisterEvent("QUEST_LOG_UPDATE", function()
			if state == "complete" and F and F:IsShown() and ns.IsLoggedIn() then GF.Render() end
		end)
		ns.On("GUIDES_REGISTERED", whenReady(GF.Render))
		ns.On("PACKS_CHANGED", whenReady(GF.Render))
		ns.On("GUIDE_COMPLETED", whenReady(GF.Render))
		ns.On("WAYPOINT_CHANGED", whenReady(GF.UpdateTargets))
		ns.On("QUEST_TIMER", whenReady(GF.TimerTick))


		ns.On("ROUTE_WAIT", whenReady(function(still)
			if still and F and F:IsVisible() then GF.Update() end
		end))


		ns.RegisterEvent("DISPLAY_SIZE_CHANGED", whenReady(function() GF.Layout() end))
		ns.RegisterEvent("UI_SCALE_CHANGED", whenReady(function() GF.Layout() end))





		ns.On("TABS_CHANGED", whenReady(function()
			local tl = GF.TabsOf(Engine())
			local has, was = tl ~= nil, GF.StripShown()
			strip.psTabN = tl and #tl or 0
			if has ~= strip.psHasTabs or was ~= GF.StripShown() then
				strip.psHasTabs = has
				GF.Layout()
			else
				GF.RenderTabStyle()
			end
		end))

		ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
			local cs = GF.catchUpState
			if cs.entered then return end
			cs.entered = true
			local q = cs.queued
			cs.queued = nil
			if q and F then GF.PlayCatchUp(q[1], q[2], q[3]) end
		end)
		ns.On("GUIDE_PLACED", function(guideId, step, chain)
			if F then GF.PlayCatchUp(guideId, step, chain) end
		end)

		ns.RegisterEvent("PLAYER_CONTROL_LOST", function() GF.TaxiChanged() end)
		ns.RegisterEvent("PLAYER_CONTROL_GAINED", function() GF.TaxiChanged() end)
	end


	if not GF.live then GF.Build = build end



	GF.Engine, GF.Derived, GF.Compact, GF.Transparent, GF.PlaceCheck = Engine, Derived, compact, transparent, placeCheck
	GF.TwoLines, GF.MeasureRow, GF.UpcomingOpen = twoLines, measureRow, upcomingOpen
	GF.ContentHeight, GF.FitGoals, GF.SizeWindow, GF.ResetModel = contentHeight, fitGoals, sizeWindow, resetModel
	GF.AnchorSkip, GF.WhenReady = anchorSkip, whenReady
	GF.area, GF.fit, GF.texts, GF.chrome = area, fit, texts, chrome
	function GF.ReadMetrics()
		readMetrics()
		handOver()
	end


	function GF.View() return view end
	function GF.State() return state end
	function GF.TipOpen() return tipOpen end
	function GF.SetTipOpen(open) tipOpen = open end
end)
