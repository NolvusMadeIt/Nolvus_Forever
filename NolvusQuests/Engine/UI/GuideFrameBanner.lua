


local ADDON, ns = (...), NolvusQuests
ns.RegisterDefaults("ui", { outlevelNotice = true })
ns.UI.GuideFrame.Part(function(GF)
	local UI, Theme, L, floor = ns.UI, ns.Theme, ns.L, math.floor
	local Engine = GF.Engine


	local F, banner
	local PAD
	GF.Bind(function(p, m)
		F, banner = p.F, p.banner
		PAD = m.PAD
	end)

































	local SKIPPED_SECONDS = 20
	local notices = { closedTab = nil, questSkip = nil, groupSkip = nil, groupDoSeen = nil, stepSkip = nil, skipped = nil, away = nil, outlevel = nil, train = nil, riding = nil, classQuest = nil, dungeonKept = nil, soonSeen = nil, freshSeen = {}, taxiMap = nil }
	GF.notices = notices









	local function awayNotice(E, g)
		local view = GF.View()
		if not (E.GetLiveStep and view and g) then return nil end
		local index, live = E.GetStepIndex(), E.GetLiveStep()
		if not index or index ~= view.index or index == live then return nil end
		local skipped = view.skipped and not view.why
		if not skipped and not live then return nil end
		local a = { guideId = g.id, index = index, live = live, skipped = skipped and true or false, passed = skipped and view.passedHeld and view.passed or nil }
		if notices.away == g.id .. ":" .. index then return nil end
		return a
	end

	local function navTrip()
		local nav = ns.Nav
		return nav and nav.Trip and nav.Trip() or nil
	end





	local function ownPoint()
		local nav = ns.Nav
		if not (nav and nav.IsOverride and nav.IsOverride()) or navTrip() then return nil end
		local t = nav.GetTarget()
		return t and t.mine and { label = t.label } or nil
	end








	local function playerContinent()
		local C = ns.Compat
		return C and C.GetPlayerWorldPosition and C.GetPlayerWorldPosition() or nil
	end



	local function maybeFlightHere(legs)
		local N, pc = ns.Nav, playerContinent()
		if pc == nil or type(legs) ~= "table" or not (N and N.TaxiMaybe) then return nil end
		local asked = ns.CharState().flags.taxiMapAsked
		if asked and asked[pc] then return nil end
		for _, leg in ipairs(legs) do
			if leg.kind == "fly" and type(leg.stops) == "table" then
				for _, s in ipairs(leg.stops) do
					if s.c == pc and N.TaxiMaybe(s.id) then return pc end
				end
			end
		end
		return nil
	end



	local function taxiMapNotice()
		local c = notices.taxiMap
		if c == nil or c ~= playerContinent() then return nil end
		local N = ns.Nav
		local seen = N and N.GetTaxiSeen and N.GetTaxiSeen()
		local asked = ns.CharState().flags.taxiMapAsked
		if (seen and seen[c]) or (asked and asked[c]) then return nil end
		return c
	end







	function GF.EndOffer(E, g)
		if not (g and E and E.GuideEnded and E.GetLiveStep and E.GetLiveStep() ~= nil) then return nil end
		if notices.endSeen == g.id or not E.GuideEnded(g.id) then return nil end
		local G = ns.Guides
		local nextId = E.NextGuide and E.NextGuide(g.id)
		local nextGuide = nextId and G and G.Get and G.Get(nextId)
		if nextGuide then
			local lv = UI.GuideLevels(nextGuide)
			return { guideId = g.id, label = (nextGuide.title or nextId) .. (lv and (" (" .. lv .. ")") or "") }
		end
		local choice = E.GetRouteChoice and E.GetRouteChoice(g.id)
		if choice and #choice.options >= 2 then return { guideId = g.id, choose = true } end
		return nil
	end




	local function bannerNotice()
		if not GF.live then return nil end
		local view = GF.View()
		local E = Engine()
		local g = E and E.GetGuide and E.GetGuide()


		local t = navTrip()
		if t then return "trip", t end
		local own = ownPoint()
		if own then return "own", own end


		local side = g ~= nil and E.OtherFaction and E.OtherFaction(g.id)
		if side then return "faction", side end

		local ct = notices.closedTab
		if ct and not (E and E.TabIds and E.TabIds()[ct.guideId]) then return "closedTab", ct end
		if notices.questSkip then return "questSkip", notices.questSkip end

		local gs = notices.groupSkip
		if gs and ns.CharState().groupQuests[gs.quest] == "skip" then return "groupSkip", gs end

		local c = notices.continued
		if c and g ~= nil and g.id == c.to then return "continued", c end

		local lq, ltitle
		if E and E.LostQuestion then lq, ltitle = E.LostQuestion() end
		if lq then return "lost", { quest = lq, title = ltitle } end

		local gq, gtitle, ginfo
		if E and E.GroupQuestion then gq, gtitle, ginfo = E.GroupQuestion() end
		if gq then return "group", { quest = gq, title = gtitle, escort = ginfo and ginfo.escort or nil, note = ginfo and ginfo.text or nil } end


		local dq = ns.dungeonRoute and E and E.DungeonQuestion and E.DungeonQuestion()
		if dq then return "dungeon", dq end

		if ns.dungeonRoute and notices.dungeonKept then return "dungeonKept", notices.dungeonKept end
		local k = notices.stepSkip
		if k and g ~= nil and g.id == k.guideId and (not view or view.index ~= k.step) then return "stepSkip", k end
		local s = notices.skipped
		if s and g ~= nil and g.id == s.guideId and E.GetStepIndex() == s.to then return "skipped", s end

		local doq, dotitle
		if E and E.GroupDoing then doq, dotitle = E.GroupDoing() end
		if doq and notices.groupDoSeen ~= doq then return "groupDo", { quest = doq, title = dotitle } end
		local a = E and awayNotice(E, g)
		if a then return "away", a end

		local dr = ns.dungeonRoute and E and E.DungeonRun and E.DungeonRun()
		local C = ns.Compat
		if dr and not (C and C.IsInInstance and C.IsInInstance()) then return "dungeonRun", dr end
		local ds = ns.dungeonRoute and E and E.DungeonSoon and E.DungeonSoon()
		if ds and notices.soonSeen ~= ds.map then return "dungeonSoon", ds end

		local lo = g ~= nil and view and E.GetLiveStep and view.index == E.GetLiveStep() and ns.RoutePlan and ns.RoutePlan.LogOverflow()
		if lo and notices.logSeen ~= g.id .. ":" .. view.index then
			lo.key = g.id .. ":" .. view.index
			return "log", lo
		end
		local en = GF.EndOffer(E, g)
		if en then return "ended", en end


		local fr = g ~= nil and not notices.freshSeen[g.id] and E.FreshStart and E.FreshStart()
		if fr then return "fresh", fr end
		local o = notices.outlevel
		if o and g ~= nil and g.id == o.guideId and ns.Get("ui.outlevelNotice") then return "outlevel", o end
		if notices.train then return "train", notices.train end
		if notices.riding then return "riding", notices.riding end
		if notices.classQuest then return "classQuest", notices.classQuest end
		local tm = taxiMapNotice()
		if tm then return "taxiMap", tm end
		local Q = ns.QoL
		local bags = Q and Q.Space and Q.Space.Banner and Q.Space.Banner()
		if bags then return "bags", bags end
		local wear = Q and Q.Wear and Q.Wear.Offer and Q.Wear.Offer()
		if wear then return "wear", wear end



		local FM = ns.Free
		if FM and g ~= nil and FM.IsGuide(g.id) and notices.freeWelcome then
			return "free", true
		end

		local UC = UI.UpdateCard
		local up = UC and UC.Banner and UC.Banner()
		if up then return "update", up end
		return nil
	end
	GF.BannerNotice = bannerNotice


	function GF.SkipStep()
		local E = Engine()
		if E and E.Skip and E.GetGuide and E.GetGuide() then E.Skip() end
	end




	function GF.LookAt(i)
		local E = Engine()
		if not (E and E.GetStepIndex and E.Next and E.Prev and type(i) == "number") then return end
		for _ = 1, E.GetStepCount() do
			local at = E.GetStepIndex()
			if not at or at == i then return end
			if at < i then E.Next() else E.Prev() end
			if E.GetStepIndex() == at then return end
		end
	end







	local SCRUB_BACK = 4
	local scrubAt


	function GF.ScrubMark(E, i)
		local v = E.GetStepView(i, true)
		if not v then return "" end
		local parts = { tostring(v.status) }
		for g, goal in ipairs(v.goals or {}) do
			parts[#parts + 1] = g .. ":" .. tostring(goal.status) .. ":" .. tostring(goal.progress and goal.progress.cur or "")
		end
		return table.concat(parts, ",")
	end

	function GF.Scrub(delta)
		local E = Engine()
		if not (E and E.GetStepIndex and E.GetLiveStep and E.GetStepIndex()) then return end
		local n = ns.Compat.IsShiftKeyDown() and 10 or 1
		GF.LookAt(math.max(1, math.min(E.GetStepCount(), E.GetStepIndex() + (delta > 0 and -n or n))))
		local at = E.GetStepIndex()
		local mine = { step = at, mark = GF.ScrubMark(E, at) }
		scrubAt = mine
		local function back()
			if scrubAt ~= mine then return end
			local live = E.GetLiveStep()
			if E.GetStepIndex() ~= at or not live or at == live or GF.ScrubMark(E, at) ~= mine.mark then
				scrubAt = nil
				return
			end
			if ns.Compat.InCombat() then
				ns.After(SCRUB_BACK, back)
				return
			end
			scrubAt = nil
			GF.LookAt(live)
		end
		ns.After(SCRUB_BACK, back)
	end




	GF.CLOSED_SECONDS = 10


	if GF.live then


		ns.On("PLAYER_SKIPPED_STEP", function(guideId, step)
			if not F or type(step) ~= "number" then return end
			local G = ns.Guides
			local g = G and G.Get and G.Get(guideId)
			local st = g and g.steps and g.steps[step]
			local notice = { guideId = guideId, step = step, title = st and st.title }
			notices.stepSkip = notice
			if ns.IsLoggedIn() then GF.Layout() end
			ns.After(SKIPPED_SECONDS, function()
				if notices.stepSkip == notice then
					notices.stepSkip = nil
					if F and ns.IsLoggedIn() then GF.Layout() end
				end
			end)
		end)





		ns.On("PLAYER_SKIPPED_QUEST", function(questID, title, ownUndo)
			if not F or type(questID) ~= "number" or ownUndo then return end
			local notice = { quest = questID, title = title }
			notices.questSkip = notice
			if ns.IsLoggedIn() then GF.Layout() end
			ns.After(SKIPPED_SECONDS, function()
				if notices.questSkip == notice then
					notices.questSkip = nil
					if F and ns.IsLoggedIn() then GF.Layout() end
				end
			end)
		end)



		ns.On("TAB_CLOSED", function(guideId)
			if not F or type(guideId) ~= "string" then return end
			local G = ns.Guides
			local g = G and G.Get and G.Get(guideId)
			local notice = { guideId = guideId, title = g and g.title or guideId }
			notices.closedTab = notice
			if ns.IsLoggedIn() then GF.Layout() end
			ns.After(GF.CLOSED_SECONDS, function()
				if notices.closedTab == notice then
					notices.closedTab = nil
					if F and ns.IsLoggedIn() then GF.Layout() end
				end
			end)
		end)
	end



	local function groupSkipped(quest, title)
		local notice = { quest = quest, title = title }
		notices.groupSkip = notice
		ns.After(SKIPPED_SECONDS, function()
			if notices.groupSkip == notice then
				notices.groupSkip = nil
				if F and ns.IsLoggedIn() then GF.Layout() end
			end
		end)
	end

	local function trainerPlace(t)
		local zone = t.map and UI.MapName(t.map) or nil
		if t.npcName and zone then return t.npcName .. ", " .. zone end
		return t.npcName or zone
	end



	local function ridingGuide(n)
		local G = ns.Guides
		return n.guide and G and G.Get and G.Get(n.guide) and n.guide or nil
	end








	local secondRow = false




	local laterPlaced = false


	GF.BANNER_ROLE = { bags = "warning", away = "npc", train = "npc", riding = "npc", skipped = "textMuted", questSkip = "textMuted" }
	local onRight = 0
	local jumpUnder = false
	local jumpY = -4
	local closeRoom = 24
	local function placeLink(link, text, x, y)
		link.Label:SetWordWrap(false)
		if link == banner.Later then laterPlaced = true end
		link.Label:SetWidth(0)
		link.Label:SetText(text)
		local right = link == banner.Jump and ns.Get("guideWindow.bannerLinks") == "right"
		local room = right and floor(banner.Text:GetWidth() * 0.45) or floor(banner.Text:GetWidth() - x - 16)


		local under = right and link.Label:GetStringWidth() > room
		if under then
			right = false
			room = floor(banner.Text:GetWidth() - 16)
		end
		if not right and x > 0 and link.Label:GetStringWidth() > room then
			x, y = 0, y - 18 - 4
			room = floor(banner.Text:GetWidth() - 16)
			secondRow = true
		end



		local textW = link.Label:GetStringWidth()
		if room > 0 and textW > room then
			link.Label:SetWidth(room)
			textW = room
		end
		link:SetWidth(floor(textW + 16 + 0.5))
		link:ClearAllPoints()
		if link == banner.Jump then jumpY = y end
		if right then
			link:SetPoint("TOPRIGHT", banner, "TOPRIGHT", -(5 + closeRoom + 4), -7)
			onRight = link:GetWidth() + 10
		elseif under then
			link:SetPoint("TOPRIGHT", banner.Text, "BOTTOMRIGHT", 0, y)
			jumpUnder = true
		else
			if onRight > 0 or jumpUnder then


				onRight, jumpUnder = 0, false
				banner.Jump:ClearAllPoints()
				banner.Jump:SetPoint("TOPLEFT", banner.Text, "BOTTOMLEFT", 0, jumpY)
			end
			link:SetPoint("TOPLEFT", banner.Text, "BOTTOMLEFT", x, y)
		end
		link:Show()
		return link:GetWidth()
	end



	local function layoutBanner(width, known, kind, n)
		if not known then kind, n = bannerNotice() end
		banner.psKind = kind
		banner.psRole = GF.BANNER_ROLE[kind] or "textDim"
		ns.Widgets.Color(banner.Icon, banner.psRole)
		if banner.Fill.psPaint then banner.Fill.psPaint(banner.Fill) end


		local noClose = not GF.Shows("bannerClose", true, kind)
		closeRoom = noClose and 0 or 24
		banner.Jump.psDefault = (kind == "group" or kind == "lost" or kind == "dungeon" or kind == "dungeonRun") or nil
		banner.Text:SetWidth(width - PAD * 2 - 21 - closeRoom)
		secondRow = false
		onRight, jumpUnder = 0, false
		jumpY = -4
		local oneLine = false

		local item = (kind == "wear" and n) or (kind == "bags" and (n.spare or n.junk)) or nil
		banner.Item.psItem = item and (item.link or item.id) or nil
		banner.Item:SetShown(banner.Item.psItem ~= nil)
		if kind == "skipped" then
			banner.Icon:SetTexture(Theme.Media("skip"))
			local lines = {}
			for i, k in ipairs(n.skips) do
				lines[i] = string.format(L["Skipped %s"], ns.Quoted(k.title) or "") .. (k.text and ("  \194\183  " .. k.text) or "")
			end
			banner.Text:SetText(table.concat(lines, "\n"))
			banner.Jump:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "continued" then

			banner.Icon:SetTexture(Theme.Media("check"))
			banner.Text:SetText(string.format(L["%s complete \226\128\148 continuing with %s"], n.fromTitle, n.toTitle))
			banner.Jump:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "dungeonKept" then

			banner.Icon:SetTexture(Theme.Media("icon-dungeon"))
			local names = {}
			for i, t in ipairs(n.titles) do names[i] = ns.Quoted(t) or t end
			banner.Text:SetText(string.format(L["Kept in your log: %s"], table.concat(names, ", ")) .. "\n"
				.. L["If you run it later, the dungeon's page has a hand-in guide for them."])
			banner.Jump:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "dungeonSoon" then

			banner.Icon:SetTexture(Theme.Media("icon-dungeon"))
			banner.Text:SetText(n.steps == 1 and string.format(L["%s next: start looking for a group."], n.name or "")
				or string.format(L["%s in %d steps: start looking for a group."], n.name or "", n.steps or 0))
			banner.Jump:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "faction" then

			banner.Icon:SetTexture(Theme.Media("flag"))
			banner.Text:SetText(string.format(L["This guide is for %s characters. Nolvus won't guide you through it."], ns.FactionName(n) or n))
			banner.Jump:Hide()
			banner.Close:Hide()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "taxiMap" then

			banner.Icon:SetTexture(Theme.Media("icon-fly"))
			banner.Text:SetText(L["Open any flight master's map once on this continent so Nolvus knows your flight paths."])
			banner.Jump:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "closedTab" then
			banner.Icon:SetTexture(Theme.Media("close"))
			banner.Text:SetText(string.format(L["Closed %s"], n.title))
			placeLink(banner.Jump, L["Reopen"], 0, -4)
			banner.Close:Show()
		elseif kind == "questSkip" or kind == "groupSkip" then
			banner.Icon:SetTexture(Theme.Media("skip"))
			local text = string.format(L["Skipped %s"], ns.Quoted(n.title) or L["the quest"])
			if kind == "questSkip" then text = text .. "  \194\183  " .. L["and the quests that follow from it"] end
			banner.Text:SetText(text)
			placeLink(banner.Jump, L["Undo"], 0, -4)
			banner.Close:Show()
		elseif kind == "lost" then
			banner.Icon:SetTexture(Theme.Media("icon-accept"))
			banner.Text:SetText(string.format(L["%s is no longer in your quest log."], ns.Quoted(n.title) or L["the quest"]) .. "\n" .. L["The guide stays here until you choose."])
			local w = placeLink(banner.Jump, L["Go back for it"], 0, -4)
			placeLink(banner.Later, L["Skip it and what follows"], w + 10, -4)
			banner.Close:Hide()
		elseif kind == "log" then
			banner.Icon:SetTexture(Theme.Media("icon-accept"))
			local text = string.format(L["Quest log full: this step takes %d, and there is room for %d."], n.take, n.free)
			local names = {}
			for i, d in ipairs(n.drop) do names[i] = ns.Quoted(d.title) or ("#" .. d.quest) end
			if #names > 0 then text = text .. "\n" .. string.format(L["Room to make: %s"], table.concat(names, ", ")) end
			banner.Text:SetText(text)
			placeLink(banner.Jump, L["Make room"], 0, -4)
			banner.Close:Show()
		elseif kind == "group" and n.escort then

			banner.Icon:SetTexture(Theme.Media("icon-group"))
			banner.Text:SetText(string.format(L["Escort: %s"], ns.Quoted(n.title) or "") .. "\n" .. (n.note or ""))

			local w = placeLink(banner.Jump, L["Skip it"], 0, -4)
			placeLink(banner.Later, L["Do it"], w + 10, -4)
			banner.Close:Hide()
		elseif kind == "group" then
			banner.Icon:SetTexture(Theme.Media("icon-kill"))
			banner.Text:SetText(string.format(L["Group quest: %s"], ns.Quoted(n.title) or "") .. "\n" .. L["It needs a group. Skip it and the guide keeps to the solo route."])

			local w = placeLink(banner.Jump, L["Skip it"], 0, -4)
			placeLink(banner.Later, L["Do it with a group"], w + 10, -4)
			banner.Close:Hide()
		elseif kind == "groupDo" then

			banner.Icon:SetTexture(Theme.Media("icon-kill"))
			local line = L["In your route: the guide takes you to it. Bring a group."]
			banner.Text:SetText(string.format(L["Group quest: %s"], ns.Quoted(n.title) or "") .. "\n" .. line)
			placeLink(banner.Jump, L["No group? Skip it"], 0, -4)
			banner.Close:Show()
		elseif kind == "dungeon" then

			banner.Icon:SetTexture(Theme.Media("icon-dungeon"))
			local text = string.format(L["Dungeon on your way: %s, for a group of five."], n.name or "")
			if n.quests and n.quests > 0 and n.runIn then
				text = text .. "\n" .. (n.quests == 1 and string.format(L["The guide picks up 1 quest for it and runs it in about %d steps."], n.runIn)
					or string.format(L["The guide picks up %d quests for it and runs it in about %d steps."], n.quests, n.runIn))
			end
			banner.Text:SetText(text .. "\n" .. L["Skip it and the guide keeps to the solo route."])
			local w = placeLink(banner.Jump, L["Run it"], 0, -4)
			placeLink(banner.Later, L["Skip it"], w + 10, -4)
			banner.Close:Hide()
		elseif kind == "dungeonRun" then

			banner.Icon:SetTexture(Theme.Media("icon-dungeon"))
			banner.Text:SetText(string.format(L["%s: a group of five runs it in about an hour."], n.name or "") .. "\n"
				.. L["No group? Skip it: the guide goes on with the solo route, and its quests stay in your log."])
			placeLink(banner.Jump, L["No group? Skip it"], 0, -4)
			banner.Close:Hide()
		elseif kind == "stepSkip" then
			banner.Icon:SetTexture(Theme.Media("skip"))
			local what = string.format(L["Step %d"], UI.StepNo(n.step))
			if n.title and n.title ~= "" then what = what .. "  \194\183  " .. n.title end
			banner.Text:SetText(string.format(L["Skipped %s"], what))
			placeLink(banner.Jump, L["Undo"], 0, -4)
			banner.Close:Show()
		elseif kind == "away" then
			banner.Icon:SetTexture(Theme.Media(n.skipped and "skip" or (n.live and n.index > n.live and "chevron-right" or "chevron-left")))
			if n.skipped then
				banner.Text:SetText(n.passed or L["You skipped this step."])
				local w = placeLink(banner.Jump, L["Unskip it"], 0, -4)

				if n.live and n.live ~= n.index then
					placeLink(banner.Later, string.format(L["Back to step %d"], UI.StepNo(n.live)), w + 10, -4)
				end
			else
				local live = UI.StepNo(n.live)


				if ns.Get("guideWindow.bannerLinks") == "right" then
					banner.Text:SetText(n.index > n.live and L["Looking ahead."] or L["Looking back."])
				else
					banner.Text:SetText(string.format(n.index > n.live and L["Looking ahead. The guide is at step %d."]
						or L["Looking back. The guide is at step %d."], live))
				end
				placeLink(banner.Jump, string.format(L["Back to step %d"], live), 0, -4)
			end
			banner.Close:Show()
		elseif kind == "trip" or kind == "own" then
			banner.Icon:SetTexture(Theme.Media("icon-goto"))
			banner.Text:SetText(kind == "own" and string.format(L["On the way to your map point (%s)."], n.label or "")
				or string.format(L["On the way to %s (%s)."], n.name or "", n.label or ""))
			placeLink(banner.Jump, L["Back to the guide"], 0, -4)
			banner.Close:Hide()
		elseif kind == "ended" then

			banner.Icon:SetTexture(Theme.Media("check"))
			banner.Text:SetText(L["You've reached the end of this guide."])
			placeLink(banner.Jump, n.choose and L["Choose where to go next"] or string.format(L["Start %s"], n.label), 0, -4)
			banner.Close:Show()
		elseif kind == "fresh" then


			banner.Icon:SetTexture(Theme.Media("icon-level"))
			banner.Text:SetText(string.format(L["Some of this guide's quests follow on from %s. Start there for the full set, or carry on here; the guide fills in with nearby quests."], n.fromTitle))
			placeLink(banner.Jump, string.format(L["Open %s"], n.fromTitle), 0, -4)
			banner.Close:Show()
		elseif kind == "outlevel" then
			banner.Icon:SetTexture(Theme.Media("icon-level"))


			local left = ns.RoutePlan and ns.RoutePlan.LeftBehind(n.to)
			n.left = left and left.n > 0 and left or nil

			local G = ns.Guides
			local from = G and G.Get and G.Get(n.guideId)
			local text = (from and from.category == "Class") and L["You are past this class quest's levels."] or L["You have outlevelled this guide."]
			if n.left then
				local what = n.left.n == 1 and L["1 finished quest here first"] or string.format(L["%d finished quests here first"], n.left.n)
				text = text .. "\n" .. (n.left.xp > 0 and string.format(L["%s (%s XP)"], what, ns.Thousands(n.left.xp)) or what)
				if n.asked then text = text .. "\n" .. L["Jump anyway? They stay in your log, and the guide lists who takes each in."] end
			end
			banner.Text:SetText(text)

			local E = Engine()
			n.choiceFrom = n.to and E and E.RouteChoiceFor and E.RouteChoiceFor(n.to) or nil
			placeLink(banner.Jump, (n.left and n.asked) and L["Jump anyway"] or n.choiceFrom and L["Choose where to level next"] or string.format(L["Jump to %s"], n.title or ""), 0, -4)
			banner.Close:Show()
		elseif kind == "train" then
			banner.Icon:SetTexture(Theme.Media("icon-train"))
			local class = UI.PlayerClass and UI.PlayerClass() or nil
			local parts = { string.format(L["Level %d"], n.level or 0),
				class and string.format(L["new %s skills"], class) or L["new class skills"] }




			local E = Engine()
			local advice = E and E.TrainingAdvice and E.TrainingAdvice() or {}
			local trainer = not advice.guide and (advice.trainer or n.trainer) or nil
			local place = trainer and trainerPlace(trainer)
			if place then parts[#parts + 1] = place end
			local text = table.concat(parts, "  \194\183  ")

			local steps, title = advice.steps, advice.title
			if steps == false then
				text = text .. "\n" .. L["The guide has no class training ahead."]
			elseif advice.guide and steps <= 1 then
				text = text .. "\n" .. L["Your guide's current step trains you."]
			elseif steps then
				text = text .. "\n" .. string.format(L["The guide trains you in %d steps"], steps)
					.. (title and title ~= "" and (" (" .. title .. ")") or "") .. "."
			end
			banner.Text:SetText(text)
			local w = 0
			if trainer then
				w = placeLink(banner.Jump, L["Show"], 0, -4) + 10
			else
				banner.Jump:Hide()
			end
			placeLink(banner.Later, L["Later"], w, -4)
			banner.Close:Hide()
		elseif kind == "riding" then
			banner.Icon:SetTexture(Theme.Media("icon-mount"))
			local copper = GetMoney and GetMoney() or 0

			local cost = n.cost or 0
			local canAfford = n.classKind ~= nil or copper >= cost
			local DOT = "  \194\183  "
			local title, body
			if n.classKind == "WARLOCK" then
				title = L["Level 40: class mount (Warlock)"]
				body  = L["Summon Felsteed quest chain (Strahad Farsan, Ratchet); riding trainer otherwise."]
			elseif n.classKind == "PALADIN" then
				title = L["Level 40: class mount (Paladin)"]
				body  = L["Tome of Nobility quest chain (Lord Grayson Shadowbreaker, Stormwind); riding trainer otherwise."]
			elseif n.classKind == "PALADIN_FORSAKEN" then
				title = L["Level 40: class mount (Paladin)"]
				body  = L["Report to Danitha (Garen Largo, the Undercity), then A Paladin's Steed (Danitha Morr, Bandarion Keep): it teaches you to summon your Warhorse."]
			else
				title = n.tier == 1 and L["Level 40: you can learn to ride"] or L["Level 60: Journeyman Riding"]
				local tierName = n.tier == 1 and L["Apprentice Riding"] or L["Journeyman Riding"]

				local function gold(g) return ns.Thousands(g) .. " " .. (ns.CoinSymbols()) end
				local bodyParts = { tierName .. DOT .. gold(n.tier == 1 and 100 or 1000) }

				local C = ns.Compat
				local standing = n.factionID and C and C.GetFactionStanding and C.GetFactionStanding(n.factionID)
				if standing and standing >= 5 then

					local discountedGold = n.tier == 1 and 90 or 900
					bodyParts[#bodyParts + 1] = string.format(L["Honored: %s"], gold(discountedGold))
				else
					bodyParts[#bodyParts + 1] = L["10% off at Honored"]
				end

				bodyParts[#bodyParts + 1] = string.format(L["You have %s."], gold(floor(copper / 10000)))
				body = table.concat(bodyParts, DOT)
			end
			banner.Text:SetText(title .. "\n" .. body)
			if ridingGuide(n) then
				placeLink(banner.Jump, L["Open in a tab"], 0, -4)
			elseif canAfford then
				placeLink(banner.Jump, L["Take me there"], 0, -4)
			else
				banner.Jump:Hide()
			end
			banner.Later:Hide()
			banner.Close:Show()
		elseif kind == "classQuest" then
			banner.Icon:SetTexture(Theme.Media("icon-train"))
			local title = string.format(L["Class quest ready: %s"], n.title or "")
			local lines = { title }
			if n.heads then lines[#lines + 1] = n.heads end
			if n.why then lines[#lines + 1] = n.why end
			banner.Text:SetText(table.concat(lines, "\n"))
			local w = placeLink(banner.Jump, L["Open in a tab"], 0, -4)
			placeLink(banner.Later, L["Later"], w + 10, -4)
			banner.Close:Show()
		elseif kind == "bags" then
			banner.Icon:SetTexture(Theme.Media("icon-collect"))
			local title = n.free == 0 and L["Your bags are full."]
				or string.format(n.free == 1 and L["Bags nearly full: %d slot left."] or L["Bags nearly full: %d slots left."], n.free)
			local j, Q = n.junk, ns.QoL


			if n.spare then

				local s = n.spare
				banner.Text:SetText(title .. "  \194\183  " .. string.format(L["Spare bag: %s"], s.link or (L["Item"] .. " " .. s.id)))
				placeLink(banner.Jump, L["Equip it"], 0, -4)
			elseif j then
				local worth = j.value < math.huge and Q.Money(j.value) or "?"
				banner.Text:SetText(title .. "  \194\183  " .. string.format(L["Cheapest junk: %s (%s)"], Q.Space.ItemText(j), worth))
				placeLink(banner.Jump, n.armed and L["Click again to delete it"] or L["Delete it"], 0, -4)
			else
				banner.Text:SetText(title)
				banner.Jump:Hide()
				oneLine = true
			end
			banner.Close:Show()
		elseif kind == "wear" then
			banner.Icon:SetTexture(Theme.Media("icon-use"))
			local G = ns.Gear
			local parts = { string.format(L["Upgrade: %s"], n.link or "") }
			local gain = n.pct and G and G.GainText and G.GainText(n.pct)
			if gain then parts[#parts + 1] = gain end
			local slot = G and G.SlotName and G.SlotName(n.slot)
			if slot then parts[#parts + 1] = slot end
			banner.Text:SetText(table.concat(parts, "  \194\183  "))
			local w = placeLink(banner.Jump, L["Wear it"], 0, -4)
			placeLink(banner.Later, L["Not this one"], w + 10, -4)
			banner.Close:Show()
		elseif kind == "free" then


			banner.Icon:SetTexture(Theme.Media("icon-freemode"))
			banner.Text:SetText(L["You're in Free mode: your own quests, planned for you."])
			banner.Jump:Hide()
			banner.Later:Hide()
			banner.Close:Show()
			local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
			banner:SetHeight(h)
			return h
		elseif kind == "update" then
			banner.Icon:SetTexture(Theme.Media("reset"))
			banner.Text:SetText(UI.UpdateCard.BannerText(n))
			placeLink(banner.Jump, n.kind == "old" and L["How to update"] or L["Update"], 0, -4)
			banner.Close:SetShown(n.closable)
		end





		if onRight > 0 and banner.Jump:IsShown() then
			local full = banner.Text:GetWidth()
			banner.Text:SetWidth(full - onRight)
			local text = banner.Text:GetText() or ""
			local lineH = banner.Text:GetLineHeight() or 12
			if not text:find("\n", 1, true) and banner.Text:GetStringHeight() <= lineH * 1.5 then
				oneLine = true
			else
				banner.Text:SetWidth(full)
				banner.Jump:ClearAllPoints()
				banner.Jump:SetPoint("TOPRIGHT", banner.Text, "BOTTOMRIGHT", 0, -4)
				onRight = 0
			end
		end
		if noClose then banner.Close:Hide() end
		local h = floor(9 + banner.Text:GetStringHeight() + (oneLine and 0 or 4 + 18) + (secondRow and laterPlaced and 4 + 18 or 0) + 9 + 0.5)
		banner:SetHeight(h)
		return h
	end

	function GF.LayoutBanner(width, known, kind, n)
		laterPlaced = false
		local h = layoutBanner(width, known, kind, n)
		if not laterPlaced then banner.Later:Hide() end
		return h
	end




	function GF.TakeBanner()
		local kind, n = bannerNotice()
		local E = Engine()
		if kind == "trip" then
			ns.Nav.EndTrip()
		elseif kind == "own" then
			ns.Nav.BackToGuide()
		elseif kind == "closedTab" then
			notices.closedTab = nil
			if E and E.ReopenClosedTab then E.ReopenClosedTab(n.guideId) end
		elseif kind == "questSkip" then
			notices.questSkip = nil
			if E and E.SkipQuest then E.SkipQuest(n.quest, false) end
		elseif kind == "lost" then
			if E and E.AnswerLost then E.AnswerLost(n.quest, "back") end
		elseif kind == "log" then
			if UI.ShowQuestRoom then UI.ShowQuestRoom() end
		elseif kind == "group" then
			if E and E.AnswerGroup then
				E.AnswerGroup(n.quest, "skip")
				if GF.live then groupSkipped(n.quest, n.title) end
			end
		elseif kind == "groupDo" then

			if E and E.AnswerGroup then
				E.AnswerGroup(n.quest, "skip")
				if GF.live then groupSkipped(n.quest, n.title) end
			end
		elseif kind == "groupSkip" then

			notices.groupSkip = nil
			if E and E.AnswerGroup then E.AnswerGroup(n.quest, nil) end
		elseif kind == "dungeon" then
			if E and E.ChooseDungeon then E.ChooseDungeon(n.map, true) end
		elseif kind == "dungeonRun" then

			local kept = E and E.SkipDungeon and E.SkipDungeon(n.map)
			if kept and #kept > 0 then notices.dungeonKept = { map = n.map, titles = kept } end
		elseif kind == "stepSkip" then
			notices.stepSkip = nil
			if E and E.Unskip then E.Unskip(n.step) end
		elseif kind == "away" then
			if n.skipped then
				if E and E.Unskip then E.Unskip(n.index) end
			elseif E and E.Goto and n.live then
				E.Goto(n.live)
			end
		elseif kind == "ended" then
			if n.choose then
				UI.ShowRouteChoice(n.guideId)
			elseif E and E.StartNext then
				E.StartNext(n.guideId)
			end
		elseif kind == "fresh" then
			notices.freshSeen[n.guideId] = true
			if E and E.OpenTab then E.OpenTab(n.from, true) end
		elseif kind == "outlevel" then

			if n.left and not n.asked then
				n.asked = true
			else
				notices.outlevel = nil

				if not (n.choiceFrom and UI.ShowRouteChoice(n.choiceFrom)) and E and E.SetGuide and n.to then
					E.SetGuide(n.to)
				end
			end
		elseif kind == "train" then
			notices.train = nil
			local advice = E and E.TrainingAdvice and E.TrainingAdvice() or {}
			local t, nav2 = not advice.guide and (advice.trainer or n.trainer) or nil, ns.Nav
			if t and t.map and t.x and nav2 and nav2.SetTarget then
				nav2.StartTrip(nav2.SetTarget(t.map, t.x, t.y, t.npcName or L["Class trainer"], t.f, "trainer", t.z), nil, L["Class trainer"])
			end
		elseif kind == "riding" then
			notices.riding = nil
			local guide = ridingGuide(n)
			if guide then

				if notices.classQuest and notices.classQuest.guideId == guide then notices.classQuest = nil end
				if E and E.OpenTab then E.OpenTab(guide) end
				local CQ = ns.QoL and ns.QoL.ClassQuests
				if CQ and CQ.Resolve then CQ.Resolve(guide) end
			else
				local t, nav2 = n.trainer, ns.Nav
				if t and t.map and t.x and nav2 and nav2.SetTarget then
					nav2.StartTrip(nav2.SetTarget(t.map, t.x, t.y, t.npcName or L["Riding trainer"], t.f, "trainer"), nil, L["Riding trainer"])
				end
			end
			local R = ns.QoL and ns.QoL.Riding
			if R and R.OnResolve then R.OnResolve(n.tier) end
		elseif kind == "classQuest" then
			notices.classQuest = nil
			if E and E.OpenTab then E.OpenTab(n.guideId) end
			local CQ = ns.QoL and ns.QoL.ClassQuests
			if CQ and CQ.Resolve then CQ.Resolve(n.guideId) end
		elseif kind == "bags" then

			ns.QoL.Space.Press()
		elseif kind == "wear" then
			ns.QoL.Wear.Take()
		elseif kind == "update" then
			UI.UpdateCard.Show(true)
		end
		GF.Layout()
	end




	function GF.LaterBanner()
		local kind, n = bannerNotice()
		local E = Engine()
		if kind == "group" then
			if E and E.AnswerGroup then E.AnswerGroup(n.quest, "do") end
			GF.Layout()
		elseif kind == "dungeon" then
			if E and E.ChooseDungeon then E.ChooseDungeon(n.map, false) end
			GF.Layout()
		elseif kind == "lost" then
			if E and E.AnswerLost then E.AnswerLost(n.quest, "skip") end
			GF.Layout()
		elseif kind == "wear" then
			ns.QoL.Wear.Decline()
			GF.Layout()
		elseif kind == "away" and n.live then

			if E and E.Goto then E.Goto(n.live) end
		else
			GF.DismissBanner(true)
		end
	end






	function GF.DismissBanner(later)
		local kind, n = bannerNotice()
		if kind == "trip" then
			ns.Nav.EndTrip()
		elseif kind == "own" then
			ns.Nav.BackToGuide()
		elseif kind == "away" then

			notices.away = n.guideId .. ":" .. n.index
		elseif kind == "group" or kind == "lost" or kind == "dungeon" or kind == "dungeonRun" or kind == "faction" then

		elseif kind == "groupDo" then

			notices.groupDoSeen = n.quest
		elseif kind == "dungeonSoon" then

			notices.soonSeen = n.map
		elseif kind == "log" then
			notices.logSeen = n.key
		elseif kind == "riding" then
			local R = ns.QoL and ns.QoL.Riding
			if R and R.OnResolve then R.OnResolve(n.tier) end
			notices.riding = nil
		elseif kind == "classQuest" then
			notices.classQuest = nil
			local CQ = ns.QoL and ns.QoL.ClassQuests
			if CQ and CQ.Resolve then CQ.Resolve(n.guideId, later == true) end
		elseif kind == "taxiMap" then

			local flags = ns.CharState().flags
			flags.taxiMapAsked = flags.taxiMapAsked or {}
			flags.taxiMapAsked[n] = true
			notices.taxiMap = nil
		elseif kind == "bags" then
			ns.QoL.Space.Dismiss()
		elseif kind == "wear" then
			ns.QoL.Wear.Dismiss()
		elseif kind == "free" then
			notices.freeWelcome = nil
		elseif kind == "update" then
			UI.UpdateCard.DismissBanner()
		elseif kind == "fresh" then
			notices.freshSeen[n.guideId] = true
		elseif kind == "ended" then
			notices.endSeen = n.guideId
		elseif kind then
			notices[kind] = nil
		end
		GF.Layout()
	end


	if GF.live then




		ns.On("STEP_SKIPPED", function(_, to, skips)
			if not F or type(skips) ~= "table" or #skips == 0 then return end
			local E = Engine()
			local g = E and E.GetGuide and E.GetGuide()
			if not g then return end
			local n = { guideId = g.id, to = to, skips = skips }
			notices.skipped = n
			if not F:IsShown() then
				for _, k in ipairs(skips) do
					ns.Print(string.format(L["Skipped %s"], ns.Quoted(k.title) or "") .. (k.text and (": " .. k.text) or ""))
				end
			end
			ns.After(SKIPPED_SECONDS, function()
				if notices.skipped ~= n then return end
				notices.skipped = nil
				if F:IsShown() and ns.IsLoggedIn() then GF.Layout() end
			end)
		end)


		ns.On("GUIDE_OUTLEVELED", function(guideId, suggestedId)
			if not F or not ns.Get("ui.outlevelNotice") then return end
			local G = ns.Guides
			local target = suggestedId and G and G.Get and G.Get(suggestedId)
			if not target then return end
			notices.outlevel = { guideId = guideId, to = suggestedId, title = target.title or suggestedId }
			if ns.IsLoggedIn() then GF.Layout() end
		end)

		ns.On("SETTING_CHANGED", function(path)
			if (path == "ui.outlevelNotice" or path == "" or path == "ui") and F and notices.outlevel and ns.IsLoggedIn() then GF.Layout() end
		end)






		ns.On("GUIDE_CONTINUED", function(fromId, toId, carried)
			local G = ns.Guides
			local from, to = G and G.Get and G.Get(fromId), G and G.Get and G.Get(toId)
			if not (from and to) then return end
			local n = { to = toId, fromTitle = from.title or fromId, toTitle = to.title or toId }
			if not (F and F:IsShown()) then
				ns.Print(string.format(L["%s complete \226\128\148 continuing with %s"], n.fromTitle, n.toTitle))
			end
			if type(carried) == "table" and #carried > 0 then
				local titles = {}
				for i, c in ipairs(carried) do titles[i] = ns.Quoted(c.title) end
				ns.Print(string.format(L["Keep these, a later guide hands them in: %s"], table.concat(titles, ", ")))
			end
			local E = Engine()
			local waiting = E and E.WaitingQuests and E.WaitingQuests(fromId, toId) or {}
			local here, later = {}, {}
			for _, w in ipairs(waiting) do
				local line = string.format(L["%s (level %d)"], ns.Quoted(w.title), w.level)
				if w.next then here[#here + 1] = line else later[#later + 1] = line end
			end
			if #here > 0 then ns.Print(string.format(L["%s takes these once you reach their level: %s"], n.toTitle, table.concat(here, ", "))) end
			if #later > 0 then ns.Print(string.format(L["Waiting for your level, taken where a later guide passes the giver: %s"], table.concat(later, ", "))) end
			if not F then return end
			notices.continued = n
			if ns.IsLoggedIn() then GF.Layout() end
			ns.After(SKIPPED_SECONDS, function()
				if notices.continued ~= n then return end
				notices.continued = nil
				if F:IsShown() and ns.IsLoggedIn() then GF.Layout() end
			end)
		end)


		ns.On("TRAIN_DUE", function(level, trainer)
			if not F then return end
			notices.train = { level = level, trainer = type(trainer) == "table" and trainer or nil }
			if ns.IsLoggedIn() then GF.Layout() end
		end)

		ns.On("RIDING_DUE", function(notice)
			if not F then return end
			notices.riding = notice
			if ns.IsLoggedIn() then GF.Layout() end
		end)


		ns.On("CLASS_QUEST_READY", function(notice)
			if not F then return end
			notices.classQuest = notice
			if ns.IsLoggedIn() then GF.Layout() end
		end)

		ns.On("FREE_MODE", function(on)
			if not F then return end
			notices.freeWelcome = on and true or nil
			if ns.IsLoggedIn() then GF.Layout() end
		end)



		ns.On("ROUTE_CHANGED", function(legs)
			if not F then return end
			local c = maybeFlightHere(legs)
			if c == nil or notices.taxiMap == c then return end
			notices.taxiMap = c
			if ns.IsLoggedIn() then GF.Layout() end
		end)


		ns.RegisterEvent("TAXIMAP_OPENED", function()
			if not (F and notices.taxiMap ~= nil) then return end
			ns.After(0, function()
				if ns.IsLoggedIn() then GF.Layout() end
			end)
		end)


		ns.On("RIDING_MONEY", function()
			if F and notices.riding and ns.IsLoggedIn() then GF.Layout() end
		end)


		ns.On("CLASS_TRAINED", function()
			if not F or not notices.train then return end
			notices.train = nil
			if ns.IsLoggedIn() then GF.Layout() end
		end)

		ns.On("NAV_TRIP", function()
			if F and ns.IsLoggedIn() then GF.Layout() end
		end)



		local ownShown = false
		local function ownChanged()
			local own = ownPoint() ~= nil
			if own == ownShown then return end
			ownShown = own
			if F and ns.IsLoggedIn() then GF.Layout() end
		end
		ns.On("WAYPOINT_CHANGED", function() ns.After(0, ownChanged) end)


		ns.On("BAG_SPACE", function()
			if F and ns.IsLoggedIn() then GF.Layout() end
		end)
		ns.On("WEAR_OFFER", function()
			if F and ns.IsLoggedIn() then GF.Layout() end
		end)
	end



	function GF.ScrubDone() scrubAt = nil end
end)
