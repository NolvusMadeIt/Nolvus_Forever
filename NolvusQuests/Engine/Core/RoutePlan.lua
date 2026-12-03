


local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Plan = {}
ns.RoutePlan = Plan
local plans = {}
local others
local uses = {}
local chainQuests

local function nextGuide(g, player)
	local G = ns.Guides
	if not g.nextChoices then
		local target = g.next and G.Get(g.next)
		if target and not G.GuideMatches(target, player) then return nil, false end
		return g.next, false
	end
	local options, remembered = {}, (ns.CharState().routes or {})[g.id]
	local unloaded, conditional = false, false
	for _, id in ipairs(g.nextChoices) do
		local target = G.Get(id)


		local cond = g.nextWhen ~= nil and g.nextWhen[id] ~= nil


		if G.ExperimentalOffer(g, id) then
			if id == remembered and target and not cond then return id, false end
		elseif not target and G.OtherSidePart(g, id) then
		elseif not target then
			unloaded = true
			if id == remembered and not cond then return id, false end
		elseif G.GuideMatches(target, player) then
			options[#options + 1] = id
			if cond then conditional = true end
			if id == remembered and not cond then return id, false end
		end
	end


	if unloaded then return nil, false, true end
	if conditional then return nil, true end
	if #options == 1 then return options[1], false end


	return nil, #options > 1
end



local function firstOf(g, player)
	local G, first, before = ns.Guides, g, {}
	while first and not before[first.id] do
		before[first.id] = true
		local predecessor, ambiguous
		for _, h in ipairs(G.List()) do
			local p = G.Get(h.id)
			if p and p.id ~= first.id and G.GuideMatches(p, player) and nextGuide(p, player) == first.id then
				if predecessor then ambiguous = true; break end
				predecessor = p
			end
		end
		if ambiguous or not predecessor or before[predecessor.id] then break end
		first = predecessor
	end
	return first
end

local function build(active)
	local G, player = ns.Guides, ns.Compat.GetPlayerInfo() or {}
	local route, seen = {}, {}

	local current, pending, missing = firstOf(active, player), false, false
	while current and not seen[current.id] do
		seen[current.id] = #route + 1
		route[#route + 1] = current
		local id, unloaded
		id, pending, unloaded = nextGuide(current, player)
		current = id and G.Get(id) or nil
		if unloaded or (id and not current) then missing = true end
	end





	local index, carried, opens = {}, {}, {}
	for chapter, g in ipairs(route) do
		for si, step in ipairs(g.steps or {}) do
			if G.Matches(step.only, player) then
				for gi, goal in ipairs(step.goals or {}) do
					if goal.t == "turnin" and goal.quest and G.Matches(goal.only, player) then
						local entries = index[goal.quest] or {}
						index[goal.quest] = entries
						entries[#entries + 1] = { guide = g.id, title = g.title, step = si, goal = gi,
							chapter = chapter, optional = goal.optional or step.optional or false }
					elseif goal.carriedTo and goal.quest and not carried[goal.quest] and G.Matches(goal.only, player) then
						carried[goal.quest] = goal.carriedTo
					end
					if goal.t == "accept" and G.Matches(goal.only, player) then
						for _, list in ipairs({ goal.pre or {}, goal.preAny or {} }) do
							for _, q in ipairs(list) do
								local entries = opens[q] or {}
								opens[q] = entries
								entries[#entries + 1] = { chapter = chapter, step = si }
							end
						end
					end
				end
			end
		end
	end
	return { active = active, chapter = seen[active.id], seen = seen, index = index, carried = carried, opens = opens, pending = pending, missing = missing }
end

local function planOf(g)
	local p = plans[g]
	if not p then
		p = build(g)
		plans[g] = p
	end
	return p
end

function Plan.Invalidate() plans, others, uses = {}, nil, {} end

local function copy(entry, status)
	local out = {}
	for k, v in pairs(entry) do out[k] = v end
	out.status = status
	return out
end



local function turnIn(plan, questId, step)
	step = step or math.huge
	local past, skipped
	local flags = ns.CharState().skipped or {}
	for _, entry in ipairs(plan.index[questId] or {}) do
		local s = flags[entry.guide] or {}
		local isSkipped = s[entry.step] or s[entry.step .. ":" .. entry.goal]
		local behind = entry.chapter < plan.chapter or (entry.chapter == plan.chapter and entry.step < step)
		if isSkipped then skipped = entry
		elseif behind then past = entry
		else
			return copy(entry, entry.chapter > plan.chapter and "later" or (entry.step == step and "now" or "future"))
		end
	end
	local entry = past or skipped
	if entry then return copy(entry, past and "missed" or "skipped") end


	local to = plan.carried[questId]
	if to then
		local later = ns.Guides.Get(to)
		return { status = "later", guide = to, title = later and later.title or nil, carried = true }
	end



	if plan.pending and not plan.missing then
		local all = chainQuests(plan.active)
		if all and not all[questId] then return { status = "unplanned" } end
	end
	return { status = plan.pending and "choice" or plan.missing and "unloaded" or "unplanned" }
end

local function leveling(g) return (g.category or "Leveling") == "Leveling" end








local function elsewhere(active)
	if others then return others end
	local E, D = ns.Engine, ns.Dungeons
	local tabs = E.TabLiveSteps and E.TabLiveSteps() or {}
	local routes, keys, quests = {}, {}, {}
	for pass = 1, 2 do
		for _, t in ipairs(tabs) do
			local g = t.guide
			if g and leveling(g) == (pass == 1) then
				if g.id ~= active.id then routes[#routes + 1] = { plan = planOf(g), live = t.live, leveling = pass == 1 } end
				local lk = g.lookup
				if lk and (lk.kind == "pickup" or lk.kind == "handin") and lk.id ~= nil then keys[#keys + 1] = { key = lk.id, handin = lk.kind == "handin" } end
			end
		end
	end
	if #keys > 0 and D and D.Meta and D.Meta() then
		for _, k in ipairs(keys) do
			local d = D.Get(k.key)
			if d then
				local title = L["%s: hand in the quests"]:format(d.name)
				for _, pq in ipairs(D.Quests(k.key)) do
					local q = quests[pq.id]
					if not q then quests[pq.id] = { key = k.key, title = title, handin = k.handin }
					elseif k.handin then q.handin = true end
				end
			end
		end
	end
	others = { routes = routes, dungeons = quests }
	return others
end

local AHEAD = { now = true, future = true, later = true }
local OPEN = { choice = true, unloaded = true }







function Plan.GetTurnIn(questId)
	local E = ns.Engine
	local active = E and E.GetGuide and E.GetGuide()
	if not active then return { status = "noGuide" } end
	local step
	if E.GetLiveStep then step = E.GetLiveStep() else step = E.GetStepIndex() end
	local r = turnIn(planOf(active), questId, step)
	if AHEAD[r.status] then return r end
	local o, seen = elsewhere(active), {}
	for i, route in ipairs(o.routes) do
		local x = turnIn(route.plan, questId, route.live)
		if AHEAD[x.status] then
			local out = copy(x, "other")
			out.via = x.status
			return out
		end
		seen[i] = x
	end
	local dg = o.dungeons[questId]
	if dg then return { status = "other", title = dg.title, dungeon = dg.key, pickupOnly = not dg.handin or nil } end
	local order = {}
	if leveling(active) then order[1] = r end
	for i, route in ipairs(o.routes) do
		if route.leveling then order[#order + 1] = seen[i] end
	end
	if not leveling(active) then order[#order + 1] = r end
	for i, route in ipairs(o.routes) do
		if not route.leveling then order[#order + 1] = seen[i] end
	end
	for _, x in ipairs(order) do
		if OPEN[x.status] then return x end
	end
	for _, x in ipairs(order) do
		if x.status ~= "unplanned" then return x end
	end
	return r
end

local function keptFor(r)
	if r.status == "later" and type(r.guide) == "string" then return r.guide, r.title or r.guide end
end






function Plan.KeptFor(q)
	local C = ns.Compat
	if not (q and C and C.IsOnQuest and C.IsOnQuest(q)) then return nil end
	return keptFor(Plan.GetTurnIn(q))
end




function Plan.StillHandsIn(q)
	local r = q and Plan.GetTurnIn(q)
	return r ~= nil and AHEAD[r.status] == true
end

function Plan.Describe(result)
	local r = result or { status = "noGuide" }
	local E = ns.Engine
	local active = E and E.GetGuide and E.GetGuide()

	local g = r.guide and ns.Guides and ns.Guides.Get and ns.Guides.Get(r.guide) or active
	local n = r.step and E and E.StepNumberOf and g and (E.StepNumberOf(g, r.step)) or r.step
	local where = n and L["step %d"]:format(n) or nil


	if (r.guide and (not active or active.id ~= r.guide)) or (r.dungeon and r.title) then
		where = where and L["%s · %s"]:format(r.title or r.guide, where) or (r.title or r.guide)
	end
	where = where or ""
	local text


	if r.status == "now" then text = L["Turn in at this step · %s"]:format(where)


	elseif r.pickupOnly then text = L["%s · %s"]:format(L["No turn-in in this route"], where)
	elseif r.status == "future" or r.status == "later" or r.status == "other" then text = L["Turn in at %s"]:format(where)
	elseif r.status == "missed" then text = L["Earlier turn-in · %s — check"]:format(where)
	elseif r.status == "skipped" then text = L["Skipped turn-in · %s — check"]:format(where)
	elseif r.status == "choice" then text = L["Turn-in plan depends on your next route choice"]
	elseif r.status == "unloaded" then text = L["Next guide is not loaded; turn-in plan unavailable"]
	elseif r.status == "unplanned" then text = L["No turn-in in this route"]
	else text = L["Select a guide to see its turn-in plan"] end
	if r.optional then text = L["%s (optional)"]:format(text) end
	return text
end






local NEVER = { missed = true, skipped = true, unplanned = true }



local function grey(C, q, level)
	local qlvl = level and C.GetQuestLevel and C.GetQuestLevel(q)
	return qlvl and C.IsQuestTrivial(qlvl, level) or false
end

















function Plan.Unneeded()
	local C, E, out = ns.Compat, ns.Engine, {}
	local level = (C.GetPlayerInfo() or {}).level
	for _, q in ipairs(C.GetLogQuests() or {}) do
		local r = Plan.GetTurnIn(q)
		if r.status == "noGuide" or r.status == "choice" or r.status == "unloaded" then return nil end
		local status = r.status
		if NEVER[status] and grey(C, q, level) then
			status = "grey"
		elseif (status == "later" or (status == "other" and r.via == "later")) and grey(C, q, level) and E and E.GreyLeftOut and E.GreyLeftOut(r.guide, q, level) then
			status = "grey"
		end
		if (NEVER[status] or status == "grey") and not Plan.OpensAhead(q) then out[#out + 1] = { quest = q, title = C.GetQuestTitle(q), status = status } end
	end
	return out
end



local function acceptIn(g, q, player)
	local G = ns.Guides
	for _, step in ipairs(g and g.steps or {}) do
		if G.Matches(step.only, player) then
			for _, goal in ipairs(step.goals or {}) do
				if goal.t == "accept" and goal.quest == q and G.Matches(goal.only, player) then return goal.title or false end
			end
		end
	end
	return nil
end








function Plan.TakenIn(q)
	local E, G = ns.Engine, ns.Guides
	local active = E and E.GetGuide and E.GetGuide()
	if not (active and q) then return nil end
	local plan = planOf(active)
	plan.taken = plan.taken or {}
	local hit = plan.taken[q]
	if hit == nil then
		hit = false
		local here = plan.chapter or 0
		local order = {}
		for id, ch in pairs(plan.seen) do
			if id ~= active.id then order[#order + 1] = { id = id, ch = ch } end
		end

		table.sort(order, function(a, b)
			local ab, bb = a.ch < here, b.ch < here
			if ab ~= bb then return ab end
			if ab then return a.ch > b.ch end
			return a.ch < b.ch
		end)
		table.insert(order, 1, { id = active.id })
		local player = ns.Compat.GetPlayerInfo() or {}
		for _, o in ipairs(order) do
			local g = o.id == active.id and active or G.Get(o.id)
			local title = g and acceptIn(g, q, player)
			if title ~= nil then
				hit = { guide = o.id, title = g.title or o.id, quest = title or nil }
				break
			end
		end
		plan.taken[q] = hit
	end
	if not hit then return nil end
	return hit.guide, hit.title, hit.quest
end



function Plan.OpensAhead(q)
	local E = ns.Engine
	local active = E and E.GetGuide and E.GetGuide()
	if not active then return false end
	local plan = planOf(active)
	local step
	if E.GetLiveStep then step = E.GetLiveStep() else step = E.GetStepIndex() end
	step = step or math.huge
	for _, at in ipairs(plan.opens[q] or {}) do
		if at.chapter > plan.chapter or (at.chapter == plan.chapter and at.step >= step) then return true end
	end
	return false
end







function Plan.LogOverflow()
	local E, C = ns.Engine, ns.Compat
	local live = E and E.GetLiveStep and E.GetLiveStep()
	local view = live and E.GetStepView(live, true)
	if not view then return nil end
	local log = C.GetLogQuests() or {}
	local free = (C.GetLogCap() or 40) - #log
	local here, inLog = {}, {}
	for _, q in ipairs(log) do inLog[q] = true end
	local take, want = 0, 0
	local blockingTake, blockingFree


	for _, g in ipairs(view.goals or {}) do
		local q = g.quest
		if q then here[q] = true end
		if q and (g.status == "active" or g.status == "pending") then
			if g.t == "turnin" and inLog[q] and C.IsQuestReadyForTurnIn(q) then
				inLog[q] = nil
				free = free + 1
			elseif g.t == "accept" and not C.IsOnQuest(q) then
				take = take + 1
				local shortfall = take - free
				if shortfall > want then
					want, blockingTake, blockingFree = shortfall, take, math.max(free, 0)
				end
			end
		end
	end
	if want == 0 then return nil end
	local drop = {}


	for _, u in ipairs(Plan.Unneeded() or {}) do
		if #drop < want and not here[u.quest] then
			drop[#drop + 1] = { quest = u.quest, title = u.title }
			here[u.quest] = true
		end
	end
	if #drop < want then
		local later = {}
		for _, q in ipairs(log) do
			local r = Plan.GetTurnIn(q)
			if not here[q] and (r.status == "future" or r.status == "later") then

				later[#later + 1] = { quest = q, title = C.GetQuestTitle(q), chapter = r.chapter or math.huge, step = r.step or 0 }
			end
		end
		table.sort(later, function(a, b)
			if a.chapter ~= b.chapter then return a.chapter > b.chapter end
			return a.step > b.step
		end)
		for i = 1, #later do
			if #drop >= want then break end
			drop[#drop + 1] = { quest = later[i].quest, title = later[i].title }
		end
	end
	return { take = blockingTake, free = blockingFree, drop = drop }
end











local turned = {}

local function finished(q)
	local C = ns.Compat
	if C.IsQuestReadyForTurnIn(q) then return true end
	if C.GetQuestObjectives(q) ~= nil then return false end


	local rec = ns.Codex and ns.Codex.Quest(q)
	return rec ~= nil and #(rec.objectives or {}) == 0
end



function Plan.Ready()
	local C, out, seen, now = ns.Compat, {}, {}, GetTime()
	for q, untilTime in pairs(turned) do if untilTime <= now then turned[q] = nil end end
	for _, q in ipairs(C.GetLogQuests() or {}) do
		if not seen[q] and not turned[q] and not C.IsQuestFailed(q) and finished(q) then
			out[#out + 1], seen[q] = q, true
		end
	end
	return out
end

ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = b or a
	if q then turned[q] = nil end
end)
ns.RegisterEvent("QUEST_TURNED_IN", function(_, q)
	if q then turned[q] = GetTime() + 10 end
end)



local function xpNow(C, q, level)
	local X, Lv = ns.Codex, ns.Levels
	local rec = X and X.Quest and X.Quest(q)
	if not (rec and rec.xp and Lv and Lv.Share) then return nil end
	local qlvl = C.GetQuestLevel and C.GetQuestLevel(q) or rec.level
	return math.floor(rec.xp * Lv.Share(level or 1, qlvl) + 0.5)
end





local carriedSig











function Plan.Carried(all)
	local C, out, ids, waiting = ns.Compat, {}, {}, 0
	local level = (C.GetPlayerInfo() or {}).level
	for _, q in ipairs(Plan.Ready()) do
		local r = Plan.GetTurnIn(q)
		local status = r.status
		if not all and (status == "noGuide" or status == "unloaded") then
			carriedSig = "?"
			return nil
		end
		if not all and status == "choice" then
			waiting = waiting + 1
		elseif all or NEVER[status] or r.pickupOnly then
			local _, kept = keptFor(r)
			out[#out + 1] = { quest = q, title = C.GetQuestTitle(q), status = status, keptFor = kept, grey = grey(C, q, level), xp = xpNow(C, q, level) }
			ids[#ids + 1] = q
		end
	end
	if not all then carriedSig = table.concat(ids, ",") .. "/" .. waiting end
	return out, waiting
end







local RARE, LOW, GOOD = 8, 0.04, 0.12
local WORTH = { grey = L["Grey for your level"], rare = L["Rare drop, slow"],
	low = L["Low XP for the walk"], good = L["Good XP: worth keeping"] }
function Plan.Worth(q)
	local C, X, Lv = ns.Compat, ns.Codex, ns.Levels
	local level = (C.GetPlayerInfo() or {}).level
	if grey(C, q, level) then return "grey", WORTH.grey end
	local rec = X and X.Quest and X.Quest(q)
	if not (rec and level) then return nil end
	local xp = xpNow(C, q, level)
	if Lv and Lv.LootKills and not C.IsQuestReadyForTurnIn(q) then
		local have = C.GetQuestObjectives and C.GetQuestObjectives(q) or {}
		for i, o in ipairs(rec.objectives or {}) do
			if o.type == "item" and not (have[i] and have[i].finished) then
				local n = Lv.LootKills(o.id, o.count)
				if n and n >= (o.count or 1) * RARE then return "rare", WORTH.rare, xp end
			end
		end
	end
	local need = Lv and Lv.LEVEL_XP and Lv.LEVEL_XP[level]
	if xp and need and need > 0 then
		if xp < need * LOW then return "low", WORTH.low, xp end
		if xp >= need * GOOD then return "good", WORTH.good, xp end
	end
	return nil
end








function Plan.LeftBehind(toId)
	local E, C = ns.Engine, ns.Compat
	local active = E and E.GetGuide and E.GetGuide()
	if not active then return nil end
	local before = toId and planOf(active).seen[toId] or math.huge
	local level = (C.GetPlayerInfo() or {}).level
	local out = { n = 0, xp = 0, quests = {} }
	for _, q in ipairs(C.GetLogQuests() or {}) do
		if C.IsQuestReadyForTurnIn(q) then
			local r = Plan.GetTurnIn(q)
			if AHEAD[r.status] and r.chapter and r.chapter < before then
				local xp = xpNow(C, q, level)
				out.n, out.xp = out.n + 1, out.xp + (xp or 0)
				out.quests[out.n] = { quest = q, title = C.GetQuestTitle(q), xp = xp, guide = r.guide }
			end
		end
	end
	return out
end




local function insideEnder(ends)
	local X, D = ns.Codex, ns.Dungeons
	if type(ends) ~= "table" or not (X and X.Npc and D and D.Get) then return nil end
	for _, id in ipairs(ends.npc or {}) do
		local npc = X.Npc(id)
		local inst = npc and npc.instance and D.Get(npc.instance)
		local e = inst and inst.entrance
		if e and e.map and e.x and e.y then
			return { npc = id, name = npc.name, map = e.map, x = e.x, y = e.y, f = e.f, zone = inst.name, inside = true }
		end
	end
	return nil
end





function Plan.Ender(q)
	local X, Lk = ns.Codex, ns.Lookup
	local rec = X and X.Quest and Lk and Lk.QuestEnd and X.Quest(q)
	local e = rec and Lk.QuestEnd(rec["end"], ns.PlayerPoint(), nil, true)
	if e and e.hostile then return nil end
	local s = e and e.spawn
	if not (s and s.map and s.x and s.y) then return rec and insideEnder(rec["end"]) or nil end


	return { npc = e.npc, object = e.object, name = e.name, map = s.map, x = s.x, y = s.y,
		f = s.f == "e" and "e" or nil, z = s.z, zone = ns.Compat.MapName(s.map) }
end










local function dungeonSkipped(step, E)
	for _, p in ipairs(step.when or {}) do
		if p.k == "dungeon" and not p.neg and E and E.DungeonAnswer and E.DungeonAnswer(p.map) == false then return true end
	end
	return false
end

local function addQuests(set, list)
	if type(list) == "number" then set[list] = true
	elseif type(list) == "table" then
		for _, q in ipairs(list) do set[q] = true end
	end
end








function chainQuests(g)
	local set = uses[g.id]
	if set ~= nil then return set or nil end
	local G, E, player = ns.Guides, ns.Engine, ns.Compat.GetPlayerInfo() or {}
	set = {}
	local queue, seen, i = { firstOf(g, player) }, {}, 1
	while queue[i] do
		local cur = queue[i]
		i = i + 1
		if not seen[cur.id] then
			seen[cur.id] = true
			for _, step in ipairs(cur.steps or {}) do
				if G.Matches(step.only, player) and not dungeonSkipped(step, E) then
					for _, p in ipairs(step.when or {}) do addQuests(set, p.q) end
					for _, goal in ipairs(step.goals or {}) do
						if goal.quest and G.Matches(goal.only, player) then
							set[goal.quest] = true
							addQuests(set, goal.pre)
							addQuests(set, goal.preAll)
							addQuests(set, goal.crumbs)
						end
					end
				end
			end
			local id, pending, unloaded = nextGuide(cur, player)
			if unloaded or (id and not G.Get(id)) then
				uses[g.id] = false
				return nil
			end
			if id then
				queue[#queue + 1] = G.Get(id)
			elseif pending then
				for _, option in ipairs(cur.nextChoices or {}) do
					local t = G.Get(option)
					if t and G.GuideMatches(t, player) then queue[#queue + 1] = t end
				end
			end
		end
	end
	uses[g.id] = set
	return set
end










function Plan.OffRoute(id)
	local E, C, G = ns.Engine, ns.Compat, ns.Guides
	local active = (id and G.Get(id)) or (E and E.GetGuide and E.GetGuide())
	if not active then return nil end
	local sets = { chainQuests(active) }
	if not sets[1] then return nil end
	for _, t in ipairs(E.TabLiveSteps and E.TabLiveSteps() or {}) do
		if t.guide and t.guide.id ~= active.id then
			local set = chainQuests(t.guide)
			if not set then return nil end
			sets[#sets + 1] = set
		end
	end
	local dungeons, out = elsewhere(active).dungeons, {}
	local D = ns.Dungeons
	local skipDungeon = ns.Get("guideWindow.offRouteDungeons") == false and D and D.QuestMark
	for _, q in ipairs(C.GetLogQuests() or {}) do
		local used = dungeons[q] ~= nil or (skipDungeon and D.QuestMark(q) ~= nil) or false
		for _, set in ipairs(sets) do
			if used then break end
			used = set[q] == true
		end
		if not used then out[#out + 1] = { quest = q, title = C.GetQuestTitle(q), ready = C.IsQuestReadyForTurnIn(q) or false } end
	end
	return out
end

for _, event in ipairs({ "GUIDES_REGISTERED", "PACKS_CHANGED", "ROUTE_CHOSEN", "CODEX_LOADED", "DUNGEON_ANSWERED" }) do
	ns.On(event, Plan.Invalidate)
end






local tabGuides = {}
ns.On("TABS_CHANGED", function(list)
	local G, now = ns.Guides, {}
	for i, t in ipairs(type(list) == "table" and list or {}) do now[i] = G.Get(t.guideId) or false end
	local same = #now == #tabGuides
	for i = 1, #now do
		if now[i] ~= tabGuides[i] then same = false; break end
	end
	tabGuides = now
	if same then others = nil else Plan.Invalidate() end
end)





ns.On("GUIDE_CHANGED", function()
	local E, G = ns.Engine, ns.Guides
	local open = E and E.TabIds and E.TabIds() or {}
	local n = 0
	for _ in pairs(open) do n = n + 1 end
	local same = n == #tabGuides
	for i = 1, #tabGuides do
		local g = tabGuides[i]
		if not (g and open[g.id] and G.Get(g.id) == g) then same = false; break end
	end
	if same then others = nil else Plan.Invalidate() end
end)

ns.On("SETTING_CHANGED", function(path)
	if path == "behavior.dungeons" or path == "behavior" or path == nil or path == "" then Plan.Invalidate() end
end)








local carriedQueued = false
function Plan.CheckCarried()
	carriedQueued = false
	local before = carriedSig
	if before == nil then return end
	Plan.Carried()
	if carriedSig ~= before then ns.Fire("CARRIED_CHANGED") end
end
local function queueCarried()
	if carriedQueued or carriedSig == nil then return end
	carriedQueued = true
	ns.After(1, Plan.CheckCarried)
end
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
	ns.RegisterEvent(event, queueCarried)
end
for _, event in ipairs({ "GUIDES_REGISTERED", "PACKS_CHANGED", "ROUTE_CHOSEN", "CODEX_LOADED", "DUNGEON_ANSWERED" }) do
	ns.On(event, queueCarried)
end
