






















local ADDON, ns = (...), NolvusQuests
local type, ipairs, tostring, pairs = type, ipairs, tostring, pairs
local L = ns.L
local Guides = ns.Guides

ns.RegisterDefaults("behavior", {
	autoAccept = true,
	autoTurnin = true,
	guideEnd = "ask",
	autoSelectGuide = true,
	skipGrey = true,
	deathskips = false,
	warnClosing = false,
	closeSkipped = true,
	spokenDelay = true,
	routeChoice = "ask",
	trainReminder = "2",
	offerClassQuests = true,
	groupQuests = "ask",
	dungeons = "skip",
	lostQuests = "ask",
	suggestFrom = "guides",
	whileHere = true,
	whileHereRadius = 180,
	whileHereTurnins = true,
	whileHereTurninSeconds = 20,
	whileHereDungeons = false,
	whileHereFlights = true,
	whileHereGather = false,
	whileHereVendors = true,
	whileHereSellSlots = 4,
	whileHereRepairPercent = 30,
	whileHereSound = true,
	whileHereStepKey = true,
})




ns.OnInit(function()
	local b = ns.DB().settings.behavior
	if type(b) == "table" then b.autoNextGuide = nil end
end)







ns.RegisterMigration("skipGreyOn", function(s)
	if ns.IsNewAccount() then return end
	if type(s.behavior) ~= "table" then s.behavior = {} end
	if s.behavior.skipGrey == nil then s.behavior.skipGrey = false end
end, { strings = false })

local outleveled = {}

local Engine = {}
ns.Engine = Engine



Engine.OUTGROWN = 3



Engine.CLASS_OUTGROWN = 5




local Own = {}

local DEFAULT_RADIUS = 8
local MIN_INTERVAL = 0.1
local ARRIVAL_POLL = 0.5


local guide
local current
local computed
local pin, pinDone
local aim
local passedUpTo = 0
local autoChain, sawIncomplete
local lastSig



local placing
local PLACE_SECONDS = 10

local completedFired = {}
local waypoint
local player
local levelSeen = 0
local turnedIn = {}
local openNpc, openKind
local generation = 0
local logReady = false


local arrived = setmetatable({}, { __mode = "k" })

local function Compat() return ns.Compat end





local function refreshPlayer()
	player = Compat().GetPlayerInfo()

	if levelSeen > (player.level or 0) then player.level, player.xp = levelSeen, 0 end
end




local function stepApplies(step)
	if Own.gone(step) then return false end
	return Guides.Matches(step.only, player) and (step.when == nil or Own.whenHolds(step))
end






local function questDone(q)
	return turnedIn[q] or Compat().IsQuestCompleted(q) or Own.chainPast(q) ~= nil
end













Own.NO_LATER = {}
Own.LATER_MAX = 100
Own.laterCache = { ids = nil, lists = {} }
function Own.laterOf(q)
	local Q = ns.QuestDB
	if not (Q and Q.IsLoaded and Q.IsLoaded()) then return Own.NO_LATER end
	local cache, ids = Own.laterCache, Q.QuestIds()
	if cache.ids ~= ids then
		cache.ids, cache.lists, cache.ctx = ids, {}, Q.PlayerContext(Compat().GetPlayerInfo())
	end
	local list = cache.lists[q]
	if list then return list end
	list = {}
	cache.lists[q] = list
	local F, ctx = Q.F, cache.ctx
	local function eligible(id)
		local r = Q.QuestRecord(id)
		return r ~= nil and Q.IsEligible(r, ctx)
	end
	local function needs(s, p)
		local r = Q.QuestRecord(s)
		if not (r and Q.IsEligible(r, ctx)) then return false end
		for _, x in Q.Each(r[F.PRE_ALL]) do
			if x == p then return true end
		end
		local named = false
		for _, x in Q.Each(r[F.PRE]) do
			if x == p then
				named = true
			elseif eligible(x) then
				return false
			end
		end
		return named
	end
	local seen, queue, head = { [q] = true }, { q }, 1
	local own = F.DONE_BY and Q.QuestRecord(q)
	for _, s in Q.Each(own and own[F.DONE_BY] or nil) do
		if not seen[s] then
			seen[s] = true
			list[#list + 1] = s
			queue[#queue + 1] = s
		end
	end
	while queue[head] and #list < Own.LATER_MAX do
		local p = queue[head]
		head = head + 1
		for _, s in ipairs(Q.FollowUps(p) or Own.NO_LATER) do
			if not seen[s] and needs(s, p) then
				seen[s] = true
				list[#list + 1] = s
				queue[#queue + 1] = s
			end
		end
	end
	return list
end








Own.logStamp, Own.pastGen, Own.pastVal = 0, {}, {}
function Own.chainPast(q)
	local Q = ns.QuestDB
	if not (Q and Q.IsLoaded and Q.IsLoaded()) then return nil end
	local C = Compat()
	if C.IsOnQuest(q) then return nil end
	local ids, stamp = Q.QuestIds(), Own.logStamp
	if Own.pastIds ~= ids then Own.pastIds, Own.pastGen, Own.pastVal = ids, {}, {} end
	if Own.pastGen[q] == stamp then return Own.pastVal[q] or nil end
	local found = false
	for _, s in ipairs(Own.laterOf(q)) do
		if turnedIn[s] or C.IsOnQuest(s) or C.IsQuestCompleted(s) then
			found = s
			break
		end
	end
	Own.pastGen[q], Own.pastVal[q] = stamp, found
	return found or nil
end
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
	ns.RegisterEvent(event, function() Own.logStamp = Own.logStamp + 1 end)
end







local function missingPre(goal)
	if type(goal.preAll) == "table" then
		for _, q in ipairs(goal.preAll) do
			if not questDone(q) then return q end
		end
	end
	if type(goal.pre) == "table" and #goal.pre > 0 then
		local met = false
		for _, q in ipairs(goal.pre) do
			if questDone(q) then
				met = true
				break
			end
		end
		if not met then return goal.pre[1] end
	end
	if type(goal.crumbs) == "table" then
		local C = Compat()
		for _, q in ipairs(goal.crumbs) do
			if C.IsOnQuest(q) then return q end
		end
	end
	return nil
end







function Own.offerTaken(from, id)
	local routes = ns.CharState().routes
	return type(routes) == "table" and routes[from.id] == id and Guides.Get(id) ~= nil
end









local chainNeedsCache = setmetatable({}, { __mode = "k" })
function Own.chainOf(g)
	local c = chainNeedsCache[g.steps]
	if c and c.chain then
		local stale = false
		for _, o in ipairs(c.open) do
			if (o.offer and Own.offerTaken(o.from, o.id) ~= o.taken) or (not o.offer and Own.optionClosed(o.from, o.id)) then
				stale = true
				break
			end
		end
		if not stale then return c.chain end
		c = nil
	end
	if not c then
		c = {}
		chainNeedsCache[g.steps] = c
	end
	local open = {}
	local pres, accepts = {}, {}

	local unknown = false
	local seenIds, queue, head = {}, { g }, 1
	while queue[head] and head <= 200 do
		local cur = queue[head]
		head = head + 1
		if not seenIds[cur.id] then
			seenIds[cur.id] = true
			for _, step in ipairs(cur.steps) do
				for _, goal in ipairs(step.goals) do
					if goal.t == "accept" and goal.quest then
						local list = pres[goal.quest]
						if not list then
							list = {}
							pres[goal.quest] = list
						end


						if type(goal.pre) == "table" then list[#list + 1] = goal.pre end
						if type(goal.preAll) == "table" then list[#list + 1] = goal.preAll end
						accepts[#accepts + 1] = goal
					end
				end
			end
			for _, id in ipairs(cur.nextChoices or { cur.next }) do
				if Guides.ExperimentalOffer(cur, id) then
					local taken = Own.offerTaken(cur, id)
					open[#open + 1] = { from = cur, id = id, offer = true, taken = taken }
					if taken then queue[#queue + 1] = Guides.Get(id) end
				elseif not Own.optionClosed(cur, id) then
					if cur.nextWhen and cur.nextWhen[id] then open[#open + 1] = { from = cur, id = id } end
					local nxt = Guides.Get(id)
					if nxt then queue[#queue + 1] = nxt elseif not Guides.OtherSidePart(cur, id) then unknown = true end
				end
			end
		end
	end
	if queue[head] then unknown = true end
	c.chain, c.open = { accepts = accepts, pres = pres, unknown = unknown }, open
	return c.chain
end





function Own.needsFrom(pres, open)
	local set = {}
	local by, queue, head = {}, {}, 1
	for _, goal in ipairs(open) do
		if not by[goal.quest] then
			by[goal.quest] = goal
			queue[#queue + 1] = goal.quest
		end
	end
	while queue[head] do
		local q = queue[head]
		head = head + 1
		for _, list in ipairs(pres[q] or {}) do
			for _, p in ipairs(list) do
				if not set[p] then set[p] = by[q] end
				if not by[p] then
					by[p] = by[q]
					queue[#queue + 1] = p
				end
			end
		end
	end
	return set
end




function Own.payShare(qlvl, level)
	local Lv, q = ns.Levels, tonumber(qlvl)
	if not (Lv and q and level) then return 1 end
	return Lv.Share(level, q)
end




function Own.greyOut(qlvl, level)
	local q = tonumber(qlvl)
	return q ~= nil and Compat().IsQuestTrivial(q, level) and Own.payShare(q, level) < 1
end









local function chainNeeds(g, level)
	local chain = Own.chainOf(g)
	local c = chainNeedsCache[g.steps]
	local set = c[level]
	if set then return set end

	local open = {}
	for _, goal in ipairs(chain.accepts) do
		if not Own.greyOut(goal.qlvl, level) then open[#open + 1] = goal end
	end
	set = Own.needsFrom(chain.pres, open)
	c[level] = set
	return set
end




function Own.everyStep(g)
	return g ~= nil and not (g.category == nil or g.category == "Leveling")
end











local function greyNeed(goal)
	if not (goal.t == "accept" or goal.direct) or not goal.qlvl or not ns.Get("behavior.skipGrey") or Own.everyStep(guide) then return nil end
	local C = Compat()
	local level = player.level or 1
	if not Own.greyOut(goal.qlvl, level) then return nil end
	local q = goal.quest
	if C.IsOnQuest(q) or questDone(q) then return nil end
	return chainNeeds(guide, level)[q] or false
end






function Engine.GreyLeftOut(id, q, level)
	local g = id and Guides.Get(id)
	if not (g and q and level and ns.Get("behavior.skipGrey")) or Own.everyStep(g) then return false end

	if Own.chainOf(g).unknown then return false end
	return chainNeeds(g, level)[q] == nil
end



function Own.paymentItem(goal)
	return goal.t == "collect" and goal.quest and goal.oi and not goal.upto and not goal.optional and goal.item
end











local NONE = {}
Own.layoutCache = setmetatable({}, { __mode = "k" })
local function layoutOf(g)
	local l = Own.layoutCache[g.steps]
	if l then return l end
	l = { stepOf = {}, accepts = {}, turnins = {}, abandons = {}, starters = {}, at = {}, needs = {} }
	local firstCollect = {}
	for s, step in ipairs(g.steps) do
		for gi, goal in ipairs(step.goals) do
			l.stepOf[goal] = s
			local by = goal.quest and (goal.t == "accept" and l.accepts or goal.t == "turnin" and l.turnins or goal.t == "abandon" and l.abandons)
			if by then
				local list = by[goal.quest]
				if not list then
					list = {}
					by[goal.quest] = list
				end
				list[#list + 1] = { s = s, key = s .. ":" .. gi, step = step, goal = goal }
			end
			if goal.t == "accept" and goal.quest then
				local pre, all = type(goal.pre) == "table" and goal.pre or NONE, type(goal.preAll) == "table" and goal.preAll or NONE
				for i = #pre == 1 and 0 or 1, #all do
					local p = i == 0 and pre[1] or all[i]
					local list = l.needs[p]
					if not list then
						list = {}
						l.needs[p] = list
					end
					list[#list + 1] = goal.quest
				end
			end


			local item = Own.paymentItem(goal)
			if item then
				local first = firstCollect[item]
				if not first then
					firstCollect[item] = goal
				elseif first.quest ~= goal.quest then
					l.sharedItems = l.sharedItems or {}
					local byQuest = l.sharedItems[item]
					if not byQuest then
						byQuest = { [first.quest] = first }
						l.sharedItems[item] = byQuest
					end
					byQuest[goal.quest] = goal
				end
			end
			if goal.t == "collect" and not goal.quest and goal.item and (goal.count or 1) == 1 then
				for j = gi + 1, #step.goals do
					local a = step.goals[j]
					if a.item == goal.item then
						if a.t == "accept" and a.quest and not a.npc and not a.object then l.starters[goal] = a end
						break
					end
				end
			end
			local ref = type(goal.npc) == "number" and goal.npc or type(goal.object) == "number" and -goal.object or nil
			if ref then
				local list = l.at[ref]
				if not list then
					list = {}
					l.at[ref] = list
				end
				list[#list + 1] = { s = s, key = s .. ":" .. gi, step = step, goal = goal }
			end
		end
	end




	l.escorts = {}
	for q, list in pairs(l.accepts) do
		for _, e in ipairs(list) do
			if e.goal.escort and not e.goal.optional then l.escorts[q] = true end
		end
	end
	for _, step in ipairs(g.steps) do
		for _, p in ipairs(step.when or NONE) do
			if p.k == "group" and p.q then l.escorts[p.q] = nil end
		end
	end
	Own.layoutCache[g.steps] = l
	return l
end








Own.usedFor = setmetatable({}, { __mode = "k" })
function Own.usedBy(goal)
	if goal.quest or not goal.item or not (goal.t == "collect" or goal.t == "use") or not guide then return nil end
	local hit = Own.usedFor[goal]
	if hit ~= nil then return hit or nil end
	local Q = ns.QuestDB
	local s = layoutOf(guide).stepOf[goal]
	if not (s and Q and Q.IsLoaded()) then return nil end
	hit = false
	for _, a in ipairs(guide.steps[s].goals) do
		if a == goal then break end
		if a.t == "accept" and a.quest and Q.HandsOver(a.quest, goal.item) then hit = a end
	end
	Own.usedFor[goal] = hit
	return hit or nil
end






function Own.collectFor(goal)
	if goal.t ~= "collect" or goal.quest or not goal.item or not guide then return nil end
	local l = layoutOf(guide)
	local a = l.starters[goal] or Own.usedBy(goal)
	if a then return a end
	local s, Q = l.stepOf[goal], ns.QuestDB
	if not (s and Q and Q.IsLoaded()) then return nil end
	local after = false
	for _, later in ipairs(guide.steps[s].goals) do
		if after and later.quest and later.t ~= "accept" and Q.UsesOnly(later.quest, goal.item) then return later end
		if later == goal then after = true end
	end
	return nil
end








Own.buyFor = setmetatable({}, { __mode = "k" })
function Own.boughtFor(goal)
	if goal.t ~= "buy" or goal.quest or not goal.item or not guide then return nil end
	local hit = Own.buyFor[goal]
	if hit ~= nil then return hit or nil end
	local Q, l = ns.QuestDB, layoutOf(guide)
	if not (l.stepOf[goal] and Q and Q.IsLoaded() and Q.Asks) then return nil end
	hit = false
	for q, list in pairs(l.accepts) do
		if Q.Asks(q, goal.item) then
			hit = hit or {}
			for _, a in ipairs(list) do hit[#hit + 1] = a.goal end
		end
	end
	Own.buyFor[goal] = hit
	return hit or nil
end
























function Own.acceptMissing(q, s, l)
	local list = l.accepts[q]
	if not list then return false end
	local C = Compat()
	if C.IsOnQuest(q) or questDone(q) then return false end
	local skipped = ns.CharState().skipped[guide.id]
	for _, a in ipairs(list) do


		if a.s <= s and not a.goal.optional and not a.goal.either and not (skipped and skipped[a.s])
			and stepApplies(a.step) and Guides.Matches(a.goal.only, player) and not Own.barred(a.goal) and not Own.gone(a.goal) and greyNeed(a.goal) ~= false then
			return false
		end
	end
	return true
end


function Own.needMissing(p, s, l)
	if l.accepts[p] then return Own.acceptMissing(p, s, l) end
	local C = Compat()
	return not (C.IsOnQuest(p) or questDone(p))
end

function Own.directOrphaned(goal, s, l)
	local C, q = Compat(), goal.quest
	if C.IsOnQuest(q) or questDone(q) then return false end
	local parent = tonumber(goal.parent)
	if parent and Own.needMissing(parent, s, l) then return true end
	if type(goal.preAll) == "table" then
		for _, p in ipairs(goal.preAll) do
			if Own.needMissing(p, s, l) then return true end
		end
	end

	local any = goal.pre
	if type(any) ~= "table" or #any == 0 then return false end
	for _, p in ipairs(any) do
		if not Own.needMissing(p, s, l) then return false end
	end
	return true
end

local function orphaned(goal)
	local q = goal.quest
	if not q or goal.t == "accept" or goal.t == "abandon" or not guide then return false end
	local l = layoutOf(guide)
	local s = l.stepOf[goal]
	if not s then return false end
	if goal.direct then return Own.directOrphaned(goal, s, l) end
	if not l.accepts[q] then
		local C = Compat()

		return not (C.IsOnQuest(q) or questDone(q) or Own.lostHere(q))
	end
	return Own.acceptMissing(q, s, l)
end











local function goalApplies(goal)
	if not Guides.Matches(goal.only, player) or Own.barred(goal) or Own.gone(goal) then return false end

	if goal.quest and Own.escortChoice(goal.quest) and Own.groupAnswer(goal.quest) == "skip" then return false end


	local starts = goal.t == "collect" and not goal.quest and guide and layoutOf(guide).starters[goal] or Own.usedBy(goal)
	if starts and not goalApplies(starts) then return false end

	local fors = goal.t == "buy" and Own.boughtFor(goal)
	if fors then
		local any = false
		for i = 1, #fors do
			if goalApplies(fors[i]) then
				any = true
				break
			end
		end
		if not any then return false end
	end
	if goal.t == "die" and not Own.deathskips() then return false end

	if (goal.t == "auction" or goal.gather) and not Own.materialApplies(goal) then return false end
	if goal.profLine or goal.profName then
		local C = Compat()
		local q = goal.quest
		if C.GetSkillRank and C.Supports("skill") and not (q and (C.IsOnQuest(q) or questDone(q))) then
			local rank = goal.profLine and C.GetSkillRank(goal.profLine)
			if not rank and goal.profName then rank = C.GetSkillRank(goal.profName) end
			if (rank or 0) < (goal.profRank or 1) then return false end
		end
	end
	local out = goal.quest and guide and Own.leftOut[guide.id]
	local why = out and out[goal.quest]
	if why and not questDone(goal.quest) then


		local C, q = Compat(), goal.quest
		if why == "log" and not C.IsQuestReadyForTurnIn(q) or why ~= "log" and not C.IsOnQuest(q) then return false end
	end
	return greyNeed(goal) ~= false and not orphaned(goal)
end





Own.leftOut, Own.leftOutWhy = {}, {}





Own.passedWhole, Own.placedThrough, Own.placedChain = {}, {}, {}



Own.passedNow = {}



Own.removed = {}


Own.waitStart = setmetatable({}, { __mode = "k" })



Own.opened = {}


Own.chainSeen = {}








local unavailable = {}


Own.offered = {}


Own.preMarks = setmetatable({}, { __mode = "k" })


Own.levelMarks = setmetatable({}, { __mode = "k" })






function Own.questSkipped(q)
	local list = ns.CharState().skippedQuests
	return type(list) == "table" and list[q] == true
end











function Own.waitList(create)
	local st = ns.CharState()
	if type(st.levelWaits) ~= "table" then
		if not create then return nil end
		st.levelWaits = {}
	end
	return st.levelWaits
end

function Own.waitGone(q)
	local fs = ns.CharState().feedSkips
	return Compat().IsOnQuest(q) or questDone(q) or Own.questSkipped(q) or (type(fs) == "table" and fs[q] == true)
end


function Own.pruneWaits()
	local t = Own.waitList()
	if not t then return nil end
	for q, w in pairs(t) do
		if type(w) ~= "table" or Own.waitGone(q) then t[q] = nil end
	end
	if next(t) == nil then
		ns.CharState().levelWaits = nil
		return nil
	end
	return t
end




function Own.noteWait(goal, level)
	local q = goal.quest
	if not (q and level and guide and Own.leveling(guide)) or goal.optional or Own.waitGone(q) then return end
	local t = Own.waitList(true)
	local old = t[q]
	t[q] = { level = level, guide = guide.id, passed = type(old) == "table" and old.passed == guide.id and old.passed or nil }
end

Own.skipMarks = {}
function Own.skipMark(goal)
	local q = goal.quest
	local m = Own.skipMarks[q]
	if not m then
		m = { reason = "skipped" }
		Own.skipMarks[q] = m
	end

	local a = goal.t == "accept" and goal or nil
	if not a and guide then
		local list = layoutOf(guide).accepts[q]
		a = list and list[1] and list[1].goal or nil
	end
	m.accept = a or m.accept or goal
	return m
end



function Own.closedMark(q, a, by)
	local u = unavailable[q]
	if not (u and u.reason == "closed" and u.accept == a and u.by == by) then
		u = { reason = "closed", accept = a, by = by }
		unavailable[q] = u
	end
	return u
end




























local function unavailableFor(goal, depth)
	local q = goal.quest
	if not q then







		local a = goal.t == "collect" and guide and layoutOf(guide).starters[goal] or Own.usedBy(goal)
		if not a and goal.rewardOf and guide then
			local list = layoutOf(guide).accepts[goal.rewardOf]
			a = list and list[1] and list[1].goal
		end
		if a and not questDone(a.quest) and not Compat().IsOnQuest(a.quest) then return unavailableFor(a, depth) end
		return nil
	end
	if Own.questSkipped(q) and not questDone(q) then return Own.skipMark(goal) end
	local C = Compat()
	if C.IsOnQuest(q) or questDone(q) then return nil end

	local own = goal.t == "accept" or goal.direct
	local list = not own and guide and layoutOf(guide).accepts[q] or NONE
	for i = 1, own and 1 or #list do
		local a = own and goal or list[i].goal
		if type(a.closedBy) == "table" then
			for _, by in ipairs(a.closedBy) do
				if C.IsOnQuest(by) or questDone(by) then return Own.closedMark(q, a, by) end
			end
		end
		local parent = tonumber(a.parent)
		if parent and questDone(parent) then return Own.closedMark(q, a, parent) end
		for _, by in ipairs(guide and layoutOf(guide).needs[q] or NONE) do
			if C.IsOnQuest(by) or questDone(by) then return Own.closedMark(q, a, by) end
		end
	end
	local u = unavailable[q]
	if u and (u.reason == "closed" or (u.reason == "pre" and u.pre ~= nil and u.pre == tonumber(u.accept.parent) and C.IsOnQuest(u.pre))) then


		unavailable[q] = nil
		u = nil
	end
	if u or Own.offered[q] then return u end
	local level = player and player.level
	for i = 1, level and (own and 1 or #list) or 0 do
		local a = own and goal or list[i].goal
		local lvl = tonumber(a.minLevel)
		if lvl and level < lvl then
			local m = Own.levelMarks[a]
			if not m then
				m = { reason = "level", accept = a }
				Own.levelMarks[a] = m
			end
			return m
		end
	end

	if (depth or 0) > 8 then return nil end
	for i = 1, own and 1 or #list do
		local a = own and goal or list[i].goal
		local parent = tonumber(a.parent)
		local pre = parent and not C.IsOnQuest(parent) and not Own.coming(parent, depth) and parent
			or (a.pre or a.preAll) and Own.preBlocked(a, depth)
			or Own.crumbHeld(a, depth)
		if pre then
			local m = Own.preMarks[a]
			if not m then
				m = { reason = "pre", accept = a }
				Own.preMarks[a] = m
			end
			m.pre = pre
			return m
		end
	end
	return nil
end

local function same(a, b)
	return a ~= nil and b ~= nil and a:lower() == b:lower()
end





















function Own.availableNow(p)
	local C, q = Compat(), p.q
	if C.IsOnQuest(q) or questDone(q) then return false end
	if p.minLevel and (player.level or 1) < p.minLevel then return false end
	if missingPre(p) then return false end
	if p.parent and not C.IsOnQuest(p.parent) then return false end
	for _, by in ipairs(type(p.closedBy) == "table" and p.closedBy or NONE) do
		if C.IsOnQuest(by) or questDone(by) then return false end
	end
	return true
end



function Own.samePlace(text, p)
	local C = Compat()
	local area = p.area and C.GetAreaName and C.GetAreaName(p.area)
	return same(text, area) or same(text, p.name)
end




function Own.levelReached(level, frac)
	local lvl = player.level or 1
	if lvl ~= level or not frac then return lvl >= level end
	local max = player.xpMax or 0
	return max > 0 and (player.xp or 0) / max >= frac
end





function Own.xpLeft(goal)
	local lvl, xp, max = player.level or 1, player.xp or 0, player.xpMax or 0
	if max <= 0 or Own.levelReached(goal.level, goal.frac) then return nil end

	local function share(total) return goal.frac and math.ceil(goal.frac * total - 1e-6) or 0 end
	if lvl == goal.level then return share(max) - xp end
	local levels = ns.Levels and ns.Levels.LEVEL_XP
	if not levels then return nil end
	local left = max - xp
	for l = lvl + 1, goal.level - 1 do left = left + (levels[l] or 0) end
	return left + share(levels[goal.level] or 0)
end



function Own.deathskips()
	if not ns.Get("behavior.deathskips") then return false end
	local rules = C_GameRules
	return not (rules and rules.IsHardcoreActive and rules.IsHardcoreActive())
end






function Own.isUpgrade(item)
	local G, link = ns.Gear, "item:" .. item
	if not (G and G.IsEnabled and G.IsEnabled() and G.CompareToEquipped(link)) then return true end
	return G.IsUpgrade(link) and true or false
end





function Own.onCooldown(p)
	Own.cooldownAsked = true
	local C = Compat()
	local start, duration
	if p.item then start, duration = C.GetItemCooldown(p.item) else start, duration = C.GetSpellCooldown(p.spell) end
	if duration <= 1.5 then return false end
	local ends, now = start + duration, GetTime()
	if ends <= now then return false end
	local wake = Own.cooldownWake
	if not (wake and wake > now and wake <= ends) then
		Own.cooldownWake = ends
		ns.After(ends - now, function()
			if Own.cooldownWake == ends then Own.cooldownWake = nil end
			Engine.RequestUpdate()
		end)
	end
	return true
end






function Own.groupAnswer(q)
	local answer = ns.CharState().groupQuests[q]
	if answer ~= nil then return answer end
	local all = ns.Get("behavior.groupQuests")
	if all == "do" or all == "skip" then return all end
	return nil
end










function Own.groupPending(step)
	if step.along then return nil end
	for _, p in ipairs(step.when or NONE) do
		if p.k == "group" and Own.groupAnswer(p.q) == nil and Own.groupOpen(step, p.q) and not Own.groupAskedLater(step, p.q) then return p.q end
	end
	local esc = guide and layoutOf(guide).escorts
	if esc and next(esc) then
		for _, goal in ipairs(step.goals) do
			local q = goal.t == "accept" and goal.quest
			if q and esc[q] and Own.groupAnswer(q) == nil and goalApplies(goal) and Own.groupOpen(step, q) and not Own.groupAskedLater(step, q) then return q end
		end
	end
	return nil
end




function Own.escortChoice(q)
	return guide ~= nil and q ~= nil and layoutOf(guide).escorts[q] == true
end






function Own.groupAskedLater(step, q)
	local steps = guide and guide.steps
	if not steps then return false end
	local s
	for i = 1, #steps do
		if steps[i] == step then s = i break end
	end
	if not s or not Own.goalsDone(s) then return false end
	for t = s + 1, #steps do
		for _, goal in ipairs(steps[t].goals) do
			if goal.quest == q then
				local asks = false
				for _, p in ipairs(steps[t].when or NONE) do
					if p.k == "group" and p.q == q and not p.neg then asks = true break end
				end
				if not asks then return false end
				break
			end
		end
	end
	return true
end









function Own.groupOpen(step, q)
	local C = Compat()
	if questDone(q) or Own.questSkipped(q) then return false end
	if C.IsOnQuest(q) then return not C.IsQuestReadyForTurnIn(q) end
	local takes = false
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" and goal.quest == q then
			takes = true
			local lvl = tonumber(goal.minLevel)
			if goalApplies(goal) and not unavailableFor(goal) and not (lvl and (player.level or 1) < lvl) and not missingPre(goal) then
				return true
			end
		end
	end
	return not takes
end







local CITY_DUNGEONS = {
	[389] = "H", ["ragefire-chasm"] = "H",
	[2999] = "H", ["ruins-of-lordaeron"] = "H",
	[3065] = "A", ["the-hall-of-thanes"] = "A",
	[34] = "A", ["stormwind-stockade"] = "A",
}




function Engine.EnemyCityDungeon(id, side)
	local own = id ~= nil and CITY_DUNGEONS[id]
	if not own then return false end
	if side == nil then
		local f = Compat().GetPlayerFaction()
		side = f == "Alliance" and "A" or f == "Horde" and "H" or nil
	end
	return side ~= nil and side ~= own
end












function Own.dungeonAnswer(map)
	if type(map) ~= "number" or not ns.dungeonRoute or Engine.EnemyCityDungeon(map) then return false end
	local answer = ns.CharState().dungeons[map]
	if answer ~= nil then return answer == true end
	local all = ns.Get("behavior.dungeons")
	if all == "run" then return true elseif all == "ask" then return nil end
	return false
end















Own.dungeonOpening = {}
function Own.dungeonOpen(step)
	if step.along or Own.dungeonOpening[step] then return false end
	Own.dungeonOpening[step] = true
	local open = Own.dungeonOpenNow(step)
	Own.dungeonOpening[step] = nil
	return open
end

function Own.dungeonOpenNow(step)
	for _, p in ipairs(step.when or NONE) do
		if p.k ~= "dungeon" and not Own.predicateHolds(p) then return false end
	end
	local C = Compat()
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" and goal.quest then
			local q, lvl, pre = goal.quest, tonumber(goal.minLevel), missingPre(goal)
			if pre then
				for _, t in ipairs(step.goals) do
					if t.t == "turnin" and t.quest == pre and C.IsQuestReadyForTurnIn(pre) then
						pre = nil
						break
					end
				end
			end
			if not (questDone(q) or Own.questSkipped(q) or C.IsOnQuest(q)) and goalApplies(goal) and not unavailableFor(goal)
				and not (lvl and (player.level or 1) < lvl) and not pre then
				return true
			end
		end
	end
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" and goal.quest then return false end
	end
	return true
end





function Own.dungeonAsks(step)
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" or goal.t == "enter" then return true end
	end
	return false
end






function Own.dungeonPending(step)
	if step.along or not step.when then return nil end
	for _, p in ipairs(step.when) do
		if p.k == "dungeon" and not p.neg and Own.dungeonAnswer(p.map) == nil and Own.dungeonAsks(step) and Own.dungeonOpen(step) then return p end
	end
	return nil
end






function Own.specKey(group, spell)
	if type(group) ~= "table" or #group == 0 then return tostring(spell) end
	return table.concat(group, ",")
end


function Own.specKnown(group)
	local C = Compat()
	for _, s in ipairs(type(group) == "table" and group or NONE) do
		if C.IsSpellKnown(s) or C.IsPlayerSpell(s) == true then return s end
	end
	return nil
end



function Own.specState(spell, group)
	local known = Own.specKnown(group)
	if known then return known == spell and "known" or "other" end
	local picks = ns.CharState().specPicks
	local pick = type(picks) == "table" and picks[Own.specKey(group, spell)] or nil
	if pick == nil then return nil end
	return pick == spell and "picked" or "other"
end

function Own.specHolds(spell, group)
	local state = Own.specState(spell, group)
	return state == "known" or state == "picked"
end




function Own.specOpen(goals)
	local any = false
	for _, goal in ipairs(goals) do
		if goal.t == "spec" then
			if Own.specHolds(goal.spell, goal.specs) then return false end
			any = true
		end
	end
	return any
end

function Own.predicateHolds(p)
	local C, k, ok = Compat(), p.k, false
	if k == "level" then
		local level, n, op = player.level or 1, p.n, p.op
		if p.frac then

			local max = player.xpMax or 0
			if max > 0 then level = level + (player.xp or 0) / max end
			n = n + p.frac
		end
		return (op == "<" and level < n) or (op == "<=" and level <= n) or (op == ">" and level > n) or (op == ">=" and level >= n)
	elseif k == "money" then
		local money, n, op = C.GetMoney(), p.n, p.op
		return (op == "<" and money < n) or (op == "<=" and money <= n) or (op == ">" and money > n) or (op == ">=" and money >= n)
	elseif k == "onquest" then
		for _, q in ipairs(p.q) do
			if C.IsOnQuest(q) then
				ok = true
				break
			end
		end
	elseif k == "complete" then
		ok = C.IsQuestReadyForTurnIn(p.q)
	elseif k == "turnedin" then
		ok = questDone(p.q) and true or false
	elseif k == "available" then
		ok = Own.availableNow(p)
	elseif k == "has" then
		ok = (C.GetItemCount(p.item) or 0) >= (p.n or 1)
	elseif k == "upgrade" then
		ok = Own.isUpgrade(p.item)
	elseif k == "zone" or k == "subzone" then
		local zone, sub = C.GetZoneText()
		ok = Own.samePlace(k == "zone" and zone or sub, p)
	elseif k == "bound" then
		ok = Own.samePlace(C.GetBindLocation(), p)
	elseif k == "dungeon" then

		ok = Own.dungeonAnswer(p.map) == true
	elseif k == "done" then
		ok = Own.labelDone(p.label)
	elseif k == "skill" then

		ok = (C.GetSkillRank and C.GetSkillRank(p.skillLine or p.name) or 0) >= p.n
	elseif k == "cooldown" then
		ok = Own.onCooldown(p)
	elseif k == "taxi" then

		ok = Own.fpKnown(p)
	elseif k == "knows" then

		ok = C.IsSpellKnown(p.spell) or C.IsPlayerSpell(p.spell) == true
	elseif k == "spec" then
		ok = Own.specHolds(p.spell, p.specs)
	elseif k == "rep" then
		ok = Own.standingAtLeast(p.faction, p.standing, p.points)
	elseif k == "buff" then
		local has = C.PlayerHasAura and C.PlayerHasAura(p.spell)

		if has == nil then return false end
		ok = has
	elseif k == "equipped" or k == "indoors" then
		local is
		if k == "indoors" then is = C.IsIndoors and C.IsIndoors() else is = C.IsItemEquipped and C.IsItemEquipped(p.item) end

		if is == nil then return false end
		ok = is
	elseif k == "group" then
		local answer = Own.groupAnswer(p.q)

		if answer == nil then return true end
		ok = answer == "do"
	end
	if p.neg then return not ok end
	return ok
end




function Own.standingAtLeast(faction, standing, points)
	local fn = Compat().GetFactionStanding
	if not fn then return false end
	local now, value, barMin = fn(faction)
	if not now then return false end
	if now ~= standing then return now > standing end
	return not points or ((value or 0) - (barMin or 0)) >= points
end







function Own.predicateFails(step, p)
	if p.k == "dungeon" and not p.neg and Own.dungeonAnswer(p.map) == nil then
		return not (Own.dungeonAsks(step) and Own.dungeonOpen(step))
	end
	return not Own.predicateHolds(p)
end


function Own.whenFails(step)
	for _, p in ipairs(step.when or NONE) do
		if Own.predicateFails(step, p) then return p end
	end
	return nil
end







function Own.failsForNow(step, taken)
	local C, any = Compat(), false
	for _, p in ipairs(step.when or NONE) do
		if Own.predicateFails(step, p) then
			if p.k ~= "complete" or p.neg or (taken ~= false and not C.IsOnQuest(p.q)) then return false end
			any = true
		end
	end
	return any
end





function Own.optionHolds(from, id)
	local list = from.nextWhen and from.nextWhen[id]
	if not list then return true end
	if not player then refreshPlayer() end
	for _, p in ipairs(list) do
		if not Own.predicateHolds(p) then return false end
	end
	return true
end




function Own.optionClosed(from, id)
	local list = from.nextWhen and from.nextWhen[id]
	if not list then return false end
	local level = player and player.level
	for _, p in ipairs(list) do
		if p.k == "level" and level and ((p.op == "<" and level >= p.n) or (p.op == "<=" and level > p.n)) then return true end
		if p.k == "turnedin" and p.neg and questDone(p.q) then return true end
	end
	return false
end



Own.stepNumbers = setmetatable({}, { __mode = "k" })
function Own.stepNumber(step)
	if not guide then return nil end
	local map = Own.stepNumbers[guide.steps]
	if not map then
		map = {}
		for s, st in ipairs(guide.steps) do map[st] = s end
		Own.stepNumbers[guide.steps] = map
	end
	return map[step]
end



function Own.whenLatched(step)
	local s = Own.stepNumber(step)
	if not s then return false end
	local state = ns.CharState()
	local held, skipped = state.when[guide.id], state.skipped[guide.id]
	return (held and held[s]) or (skipped and skipped[s]) or false
end
function Own.whenHolds(step)
	return Own.whenLatched(step) or Own.whenFails(step) == nil
end












function Own.latchWhen(s, final)
	local step = guide.steps[s]
	if not logReady or not (step and step.when) or not Guides.Matches(step.only, player) then return end
	local state = ns.CharState()
	local held, skipped = state.when[guide.id], state.skipped[guide.id]
	if (held and held[s]) or (skipped and skipped[s]) then return end
	local field = Own.whenFails(step) == nil and "when" or "skipped"
	if field == "skipped" and Own.failsForNow(step) then return end
	local pending = Own.whenPending(guide)
	if field == "skipped" and not final and Own.mayComeTrue(step) then
		pending[s] = true
		return
	end
	pending[s] = nil
	local t = state[field][guide.id]
	if not t then
		t = {}
		state[field][guide.id] = t
	end
	t[s] = true
	if field == "skipped" then
		Own.markPassed(guide.id, s, true)
		Own.waitsOf(step)
		return true
	end
end





Own.pendingOf = setmetatable({}, { __mode = "k" })
function Own.whenPending(g)
	local p = Own.pendingOf[g]
	if not p then
		p = {}
		Own.pendingOf[g] = p
	end
	return p
end










function Own.mayComeTrue(step)
	for _, p in ipairs(step.when or NONE) do
		if p.k == "group" or p.k == "dungeon" then return false end
	end
	local any = false
	for _, p in ipairs(step.when or NONE) do
		if Own.predicateFails(step, p) then
			if p.neg then return false end
			if p.k == "level" then
				if p.op ~= ">=" and p.op ~= ">" then return false end
			elseif p.k == "skill" then

			elseif p.k == "onquest" or p.k == "complete" or p.k == "turnedin" then
				local ok = false
				for _, q in ipairs(type(p.q) == "table" and p.q or { p.q }) do
					if Own.mayTake(q, p.k) then
						ok = true
						break
					end
				end
				if not ok then return false end
			else
				return false
			end
			any = true
		end
	end
	return any
end






function Own.mayTake(q, k)
	if not q or Own.questSkipped(q) or questDone(q) then return false end
	if Compat().IsOnQuest(q) then return k ~= "onquest" end
	local sk = ns.CharState().skipped[guide.id]
	for _, e in ipairs(layoutOf(guide).accepts[q] or NONE) do
		if not (sk and (sk[e.s] or sk[e.key])) and Guides.Matches(e.step.only, player) and Guides.Matches(e.goal.only, player) then return true end
	end
	local w = Own.waitList()
	return w ~= nil and w[q] ~= nil
end




function Own.waitsOf(step)
	local n
	for _, p in ipairs(step.when) do
		if p.k == "level" and not p.neg and (p.op == ">=" or p.op == ">") then
			local v = p.op == ">" and p.n + 1 or p.n
			if not n or v > n then n = v end
		elseif Own.predicateFails(step, p) then
			return
		end
	end
	if not n then return end
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" and Guides.Matches(goal.only, player) then Own.noteWait(goal, math.max(n, tonumber(goal.minLevel) or 0)) end
	end
end




Own.caughtUp = setmetatable({}, { __mode = "k" })
function Own.latchCaughtUp(passed)
	if not logReady or Own.caughtUp[guide] then return false end
	Own.caughtUp[guide] = true
	local stored = false
	for s = 1, passed do stored = Own.latchWhen(s) or stored end
	return stored
end




local function inPlace(goal)
	local C = Compat()
	local place = C.GetAreaName and C.GetAreaName(goal.area) or goal.location
	local zone, sub = C.GetZoneText()
	return same(zone, place) or same(sub, place)
end





function Own.inSubzone(goal)
	local C = Compat()
	local place = goal.area and C.GetAreaName and C.GetAreaName(goal.area)
	if not place then return nil end
	local zone, sub = C.GetZoneText()
	return same(sub, place) and not same(zone, place)
end


local function fpTable()
	local flags = ns.CharState().flags
	if type(flags.fp) ~= "table" then flags.fp = {} end
	return flags.fp
end





function Own.fpKnown(goal)
	if goal.node then
		local taxi = ns.CharState().flags.taxi
		return type(taxi) == "table" and taxi[goal.node] == true
	end
	local want = (goal.location or goal.name):lower()
	for name in pairs(fpTable()) do
		local n = name:lower()
		if n == want or n:match("^([^,]+)") == want then return true end
	end
	return false
end

local function manualFor(id, create)
	local all = ns.CharState().manual
	local m = all[id]
	if not m and create then
		m = {}
		all[id] = m
	end
	return m
end

local function skippedFor(id, create)
	local all = ns.CharState().skipped
	local s = all[id]
	if not s and create then
		s = {}
		all[id] = s
	end
	return s
end

local function isSkipped(s)
	local sk = skippedFor(guide.id)
	return sk and sk[s] and true or false
end





function Own.markPassed(id, s, on)
	local all = ns.CharState().whenPassed
	local t = all[id]
	if on then
		if not t then
			t = {}
			all[id] = t
		end
		t[s] = true
	elseif t then
		t[s] = nil
		if not next(t) then all[id] = nil end
	end
end









Own.marks = setmetatable({}, { __mode = "k" })
function Own.marksOf()
	local m = Own.marks[guide]
	if not m then
		m = { labels = {}, along = {} }
		for s, st in ipairs(guide.steps) do
			if type(st.label) == "string" then m.labels[st.label] = s end
			if st.along then m.along[#m.along + 1] = s end
		end
		Own.marks[guide] = m
	end
	return m
end




function Own.alongHeld(goal)
	if goal.quest == nil or goal.t == "accept" or goal.t == "turnin" or goal.t == "note" then return false end
	local C = Compat()
	return goalApplies(goal) and C.IsOnQuest(goal.quest) and not C.IsQuestReadyForTurnIn(goal.quest) or false
end





function Own.alongListed(s)
	local live = computed
	if not (guide and live) or type(s) ~= "number" or s >= live then return false end
	local step = guide.steps[s]
	if not (step and step.along) or isSkipped(s) or not stepApplies(step) then return false end
	if step.along ~= true then
		local stop = Own.marksOf().labels[step.along]
		if stop and live >= stop then
			for _, goal in ipairs(step.goals) do
				if Own.alongHeld(goal) then return "held" end
			end
			return false
		end
	end
	return true
end


function Own.alongShows(s, goal)
	local listed = Own.alongListed(s)
	if listed == "held" then return Own.alongHeld(goal) end
	return listed and true or false
end


function Own.alongOf(goal)
	if not (guide and goal) then return nil end
	for _, s in ipairs(Own.marksOf().along) do
		if Own.alongListed(s) then
			for g, other in ipairs(guide.steps[s].goals) do
				if other == goal and Own.alongShows(s, other) then return s, g end
			end
		end
	end

	if goal.quest and ns.CharState().pinnedQuests[goal.quest] then
		for _, e in ipairs(Own.pinGoals(goal.quest)) do
			if e[3] == goal then return e[1], e[2] end
		end
	end
	return nil
end



function Own.alongWork(q)
	local out = {}
	if not (guide and q) then return out end
	for _, s in ipairs(Own.marksOf().along) do
		if Own.alongListed(s) then
			for g, goal in ipairs(guide.steps[s].goals) do
				if goal.quest == q and Own.alongHeld(goal) then out[#out + 1] = { s, g } end
			end
		end
	end
	return out
end



function Own.goalSkipped(s, g)
	local sk = ns.CharState().skipped[guide.id]
	return sk ~= nil and sk[Own.key(s, g)] and true or false
end











function Own.preBlocked(a, depth)
	if not (guide and missingPre(a)) then return nil end
	if type(a.preAll) == "table" then
		for _, p in ipairs(a.preAll) do
			if not questDone(p) and not Own.coming(p, depth) then return p end
		end
	end
	local any = a.pre
	if type(any) == "table" and #any > 0 then
		for _, p in ipairs(any) do
			if questDone(p) or Own.coming(p, depth) then return nil end
		end
		return Own.heldOf(any) or any[1]
	end
	return nil
end






function Own.crumbHeld(a, depth)
	if not (guide and type(a.crumbs) == "table") then return nil end
	local C = Compat()
	for _, c in ipairs(a.crumbs) do
		if C.IsOnQuest(c) and not Own.questSkipped(c) and not Own.coming(c, depth) then return c end
	end
	return nil
end



function Own.heldOf(list)
	local C = Compat()
	for _, p in ipairs(list) do
		if C.IsOnQuest(p) and not Own.questSkipped(p) then return p end
	end
	return nil
end



























function Own.comingNow(p, depth)
	local state = ns.CharState()
	local skipped, manual = state.skipped[guide.id], state.manual[guide.id]
	local l = layoutOf(guide)
	local turnins, mine = l.turnins[p] or NONE, false
	for _, t in ipairs(turnins) do
		local tg = t.goal
		if stepApplies(t.step) and Guides.Matches(tg.only, player) then
			mine = true
			if not tg.optional and goalApplies(tg)
				and not (skipped and (skipped[t.s] or skipped[t.key])) and not (manual and manual[t.key])
				and not unavailableFor(tg, (depth or 0) + 1) then
				return true
			end
		end
	end
	if mine then return false end
	if Compat().IsOnQuest(p) and not Own.questSkipped(p) then
		if Own.heldUnfinished(p) then return false end

		return Own.heldComing(guide, p, function(t)
			return stepApplies(t.step) and Guides.Matches(t.goal.only, player) and not Own.gone(t.goal) and not (skipped and skipped[t.s])
		end)
	end
	local accepts = l.accepts[p] or NONE
	for _, t in ipairs(accepts) do
		if stepApplies(t.step) and Guides.Matches(t.goal.only, player) then return false end
	end

	local others = false
	for _, list in ipairs({ turnins, accepts }) do
		for _, t in ipairs(list) do
			if not (Own.gone(t.step) or Own.gone(t.goal)) then others = true end
		end
	end
	return others and Own.notMine(p)
end






function Own.coming(p, depth)
	local seen = Own.comingSeen
	if not seen then return Own.comingNow(p, depth) end
	local byDepth = seen[depth or 0]
	if not byDepth then
		byDepth = {}
		seen[depth or 0] = byDepth
	end
	local v = byDepth[p]
	if v == nil then
		v = Own.comingNow(p, depth) and true or false
		byDepth[p] = v
	end
	return v
end




function Own.heldUnfinished(p)
	local C = Compat()
	if C.IsQuestReadyForTurnIn(p) then return false end
	for _, o in ipairs(C.GetQuestObjectives(p) or NONE) do
		if not o.finished then return true end
	end
	return false
end






function Own.heldComing(g, p, fits)
	local e = Own.endersOf(p)
	if not e then return true end
	local at = layoutOf(g).at
	for _, id in ipairs(e.npc or NONE) do
		for _, t in ipairs(at[id] or NONE) do
			if fits(t) then return true end
		end
	end
	for _, id in ipairs(e.object or NONE) do
		for _, t in ipairs(at[-id] or NONE) do
			if fits(t) then return true end
		end
	end
	return false
end



function Own.endersOf(p)
	local X = ns.Codex
	local rec = X and X.Quest and X.Quest(p)
	local e = rec and rec["end"]
	if type(e) ~= "table" or #(e.npc or NONE) + #(e.object or NONE) == 0 then return nil end
	return e
end





function Own.notMine(p)
	local X, Lk = ns.Codex, ns.Lookup
	local rec = X and X.Quest and Lk and Lk.QuestBlock and X.Quest(p)
	if not rec then return true end
	local why = Lk.QuestBlock(rec, player)
	return why == "faction" or why == "race" or why == "class"
end







function Own.skipRoot(p, depth)
	depth = depth or 0
	if depth > 8 or questDone(p) then return nil end
	if Own.questSkipped(p) then return p end
	local skipped = ns.CharState().skipped[guide.id]
	local l = layoutOf(guide)
	for _, list in ipairs({ l.turnins[p] or NONE, l.accepts[p] or NONE }) do
		for _, t in ipairs(list) do
			if skipped and (skipped[t.key] or (skipped[t.s] and t.step.when == nil)) and stepApplies(t.step) and Guides.Matches(t.goal.only, player) then return p end
		end
	end
	for _, t in ipairs(l.accepts[p] or NONE) do
		local u = unavailableFor(t.goal, depth + 1)
		if u and u.reason == "pre" and u.pre then
			local root = Own.skipRoot(u.pre, depth + 1)
			if root then return root end
		end
	end
	return nil
end

















Own.FEED_BACK = 8
Own.FEED_LOCAL = 300
Own.FEED_OBJECTIVE = 90
Own.feedTried = {}








function Own.feederIndex(g)
	local idx, read = { first = {}, goals = {} }, {}
	local into = {}
	for _, h in ipairs(Guides.List()) do
		if h.pack == g.pack and (h.category == nil or h.category == "Leveling") and Guides.GuideMatches(h, player) then
			for _, to in ipairs(h.nextChoices or (h.next and { h.next }) or NONE) do
				into[to] = into[to] or {}
				into[to][#into[to] + 1] = h.id
			end
		end
	end
	local seen, frontier = { [g.id] = true }, { g.id }
	for d = 1, Own.FEED_BACK do
		local further = {}
		for _, id in ipairs(frontier) do
			for _, from in ipairs(into[id] or NONE) do
				local fg = not seen[from] and Guides.Get(from)
				if fg then
					seen[from] = true
					further[#further + 1] = from
					read[#read + 1] = from
					local starters = layoutOf(fg).starters
					for s, step in ipairs(fg.steps) do
						if not step.feeder and Guides.Matches(step.only, player) and Own.dungeonStepMayHold(step) then
							for _, goal in ipairs(step.goals) do


								local starts = starters[goal]
								local q = goal.quest or (starts and starts.quest)
								if q and Guides.Matches(goal.only, player) then
									local list = idx.goals[q]
									if not list then
										list = {}
										idx.goals[q] = list
									end
									list[#list + 1] = { id = from, d = d, s = s, step = step, goal = goal, starter = starts ~= nil }
									if goal.t == "accept" and not idx.first[q] then
										idx.first[q] = { id = from, guide = fg.title, title = goal.title, d = d, s = s, pre = goal.pre, preAll = goal.preAll }
									end
								end
							end
						end
					end
				end
			end
		end
		if #further == 0 then break end
		frontier = further
	end
	return idx, read
end










function Own.feederChain(p, idx)
	local from = idx.first[p]
	if not from then return nil end
	local C, skips = Compat(), ns.CharState().feedSkips
	local ch = { p = p, from = from, ok = true, quests = {}, deps = {}, path = {} }
	local cur = p
	for _ = 1, 8 do
		if Own.questSkipped(cur) or (type(skips) == "table" and skips[cur]) then
			ch.ok, ch.skipped = false, true
			break
		end
		ch.path[#ch.path + 1] = cur
		if C.IsOnQuest(cur) then
			ch.quests[cur] = "turnin"
			break
		end
		local e = idx.first[cur]
		if not e then
			ch.ok = false
			break
		end
		ch.quests[cur] = true
		local m = missingPre(e)
		if not m then break end
		cur = m
	end
	return ch
end


function Own.feedPoint(goals)
	for _, goal in ipairs(goals) do
		if goal.map and goal.x and goal.y then return goal end
	end
	return nil
end




function Own.feedGaps(pointAt, placedAt, steps, U)
	local last = 0
	for _, st in ipairs(steps) do
		local gap = placedAt[st.key]
		if gap then
			last = math.max(last, math.min(gap, U - 1))
		else
			if st.d == 0 then last = math.max(last, U - 1) end
			local pt = Own.feedPoint(st.goals)
			if pt then
				local best, nearest
				for j = last, U - 1 do
					local q = pointAt[math.max(1, j)]
					local d = q and ns.DirectTravelCost(pt, q)
					if d and (not best or d < best) then best, nearest = d, j end
				end
				if not nearest then return false end
				last = nearest
			end
		end
		st.gap = last


		local anchor, after = pointAt[math.max(1, last)], pointAt[math.min(last + 1, U)]
		for _, goal in ipairs(st.goals) do
			if goal.map and goal.x and goal.y and (not anchor or goal.map ~= anchor.map) and (not after or goal.map ~= after.map) then
				local d = anchor and ns.DirectTravelCost(goal, anchor)
				local arrival = after and ns.DirectTravelCost(goal, after)
				if arrival and (not d or arrival < d) then d = arrival end
				if not d or 2 * d > Own.FEED_LOCAL then return false end
			end
		end
	end
	return true
end







function Own.feedCost(own, steps)
	local near = {}
	for i, p in ipairs(own) do near[i] = p end
	local t = 0
	for _, st in ipairs(steps) do
		local pt = Own.feedPoint(st.goals)
		if pt then
			local best
			for _, q in ipairs(near) do
				local c = ns.DirectTravelCost(pt, q)
				if c and (not best or c < best) then best = c end
			end
			if not best then return nil end
			t = t + 2 * best
			near[#near + 1] = pt
		end
		for _, goal in ipairs(st.goals) do
			if goal.t ~= "accept" and goal.t ~= "turnin" then t = t + Own.FEED_OBJECTIVE end
		end
	end
	return t
end



function Own.goneIn(g, j, goal)
	local all = ns.CharState().gone
	local mine = type(all) == "table" and all[g.id]
	if not mine then return false end
	local e = mine[Own.stepKeys(g)[j]]
	if e == true then return true end
	return type(e) == "table" and e[Own.goalId(goal)] == true
end





function Own.goneSource(g, idx)
	local all = ns.CharState().gone
	if not (type(all) == "table" and all[g.id]) then return end
	local passed = {}
	for j, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do
			if goal.t == "accept" and goal.quest and Own.goneIn(g, j, goal) and Guides.Matches(goal.only, player) then
				passed[goal.quest] = true

				idx.first[goal.quest] = { id = g.id, guide = g.title, title = goal.title, d = 0, s = j, pre = goal.pre, preAll = goal.preAll }
			end
		end
	end
	for j, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if q and passed[q] and Guides.Matches(goal.only, player) then
					local list = idx.goals[q] or {}
					idx.goals[q] = list
					list[#list + 1] = { id = g.id, d = 0, s = j, step = step, goal = goal }
				end
			end
		end
	end
end














function Own.dungeonMayHold(p)
	local a = Own.dungeonAnswer(p.map)
	if p.neg then return a ~= true end
	return a ~= false
end



function Own.dungeonStepMayHold(step)
	for _, p in ipairs(step.when or NONE) do
		if p.k == "dungeon" and not Own.dungeonMayHold(p) then return false end
	end
	return true
end

function Own.whenMayHold(step)
	local C = Compat()
	for _, p in ipairs(step.when or NONE) do
		local qs = type(p.q) == "table" and p.q or (p.q and { p.q }) or NONE
		local ok
		if p.k == "dungeon" then
			if not Own.dungeonMayHold(p) then return false end
		elseif p.k == "onquest" then
			ok = false
			for _, q in ipairs(qs) do ok = ok or C.IsOnQuest(q) end
		elseif p.k == "complete" then
			ok = false
			for _, q in ipairs(qs) do ok = ok or (C.IsOnQuest(q) and C.IsQuestReadyForTurnIn(q)) end
		elseif p.k == "turnedin" then
			ok = true
			for _, q in ipairs(qs) do ok = ok and questDone(q) and true end
		end
		if ok ~= nil then
			if p.neg then ok = not ok end
			if not ok then return false end
		end
	end
	return true
end
























function Own.feederPlan(g)
	local C = Compat()
	local level = player.level or 1
	local l = layoutOf(g)



	local function mine(t)
		return Guides.Matches(t.step.only, player) and Guides.Matches(t.goal.only, player) and Own.whenMayHold(t.step)
			and not Own.goneIn(g, t.s, t.goal)
	end
	local function acceptOf(p)
		for _, t in ipairs(l.accepts[p] or NONE) do
			if mine(t) then return t end
		end
		return nil
	end
	local function turnsIn(p)
		for _, t in ipairs(l.turnins[p] or NONE) do
			if mine(t) and not t.goal.optional then return true end
		end
		return false
	end

	local blocker






	local function coming(p, depth)
		if C.IsOnQuest(p) and not Own.questSkipped(p) then return turnsIn(p) or Own.heldComing(g, p, mine) end
		if not turnsIn(p) then



			if acceptOf(p) then return false end
			local others = false
			for _, list in ipairs({ l.turnins[p] or NONE, l.accepts[p] or NONE }) do
				for _, t in ipairs(list) do
					if not Own.goneIn(g, t.s, t.goal) then others = true end
				end
			end
			return others and Own.notMine(p)
		end
		local a = acceptOf(p)
		if not a then return false end
		if depth > 8 then return true end
		return blocker(a.goal, depth + 1) == nil
	end
	blocker = function(a, depth)
		if type(a.preAll) == "table" then
			for _, p in ipairs(a.preAll) do
				if not questDone(p) and not coming(p, depth) then return p end
			end
		end
		if type(a.pre) == "table" and #a.pre > 0 then
			for _, p in ipairs(a.pre) do
				if questDone(p) or coming(p, depth) then return nil end
			end
			return Own.heldOf(a.pre) or a.pre[1]
		end
		return nil
	end





	local function blockers(a)
		local out = {}
		if type(a.preAll) == "table" then
			for _, p in ipairs(a.preAll) do
				if not questDone(p) and not coming(p, 0) then out[#out + 1] = p end
			end
		end
		if type(a.pre) == "table" and #a.pre > 0 then
			local any = false
			for _, p in ipairs(a.pre) do
				if questDone(p) or coming(p, 0) then any = true break end
			end
			if not any then out[#out + 1] = Own.heldOf(a.pre) or a.pre[1] end
		end
		return out
	end
	local idx, read
	local chains, list, seen = {}, {}, {}
	for s, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) and Own.whenMayHold(step) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if goal.t == "accept" and q and not seen[q] and (goal.pre or goal.preAll) and Guides.Matches(goal.only, player)
					and not Own.goneIn(g, s, goal) then
					seen[q] = true
					local roots = not (C.IsOnQuest(q) or questDone(q) or Own.questSkipped(q)) and blockers(goal) or NONE





					local d = #roots > 0 and { q = q, s = s, title = goal.title, whole = true,
						worth = not goal.optional and not (goal.qlvl and C.IsQuestTrivial(tonumber(goal.qlvl), level)) and not Own.optionalClass(q) } or nil
					for _, root in ipairs(roots) do

						local p = root
						for _ = 1, 8 do
							local a = p and acceptOf(p)
							if not a then break end
							p = blocker(a.goal, 0)
						end
						if p and not idx then
							idx, read = Own.feederIndex(g)
							Own.goneSource(g, idx)
						end
						local ch = false
						if p then
							ch = chains[p]
							if ch == nil then
								ch = Own.feederChain(p, idx) or false
								chains[p] = ch
								if ch then
									ch.order = #list + 1
									list[#list + 1] = ch
								end
							end
						end
						if ch then
							ch.deps[#ch.deps + 1] = d
							d.chains = d.chains or {}
							d.chains[#d.chains + 1] = ch
						else
							d.whole = false
						end
					end
				end
			end
		end
	end
	local function getIdx()
		if not idx then
			idx, read = Own.feederIndex(g)
			Own.goneSource(g, idx)
		end
		return idx
	end
	Own.workChains(g, chains, list, getIdx)
	Own.carryChains(g, chains, list, getIdx, acceptOf)
	if #list == 0 then
		for _, id in ipairs(read or NONE) do
			if not Engine.TabIds()[id] then Guides.Release(id) end
		end
		return nil
	end


	local zones, pointAt, ptOf, at = {}, {}, {}, nil
	local goneAll = ns.CharState().gone
	local goneMine = type(goneAll) == "table" and goneAll[g.id] or nil
	local keysG = Own.stepKeys(g)
	for s, step in ipairs(g.steps) do

		if Guides.Matches(step.only, player) and not (goneMine and goneMine[keysG[s]] == true) and Own.dungeonStepMayHold(step) then
			ptOf[s] = Own.feedPoint(step.goals)
			at = ptOf[s] or at
			for _, goal in ipairs(step.goals) do
				if goal.map then zones[goal.map] = true end
			end
		end
		pointAt[s] = at
	end


	local function stepsOf(set)
		local byKey, out = {}, {}
		for q, how in pairs(set) do



			local first = idx.first[q]
			for _, e in ipairs(idx.goals[q] or NONE) do
				local take = e.goal.t ~= "accept" and not e.starter
				local fits = not first or e.id == first.id or (e.d < first.d and take)
				if fits and (how == true or (take and (how ~= "work" or e.goal.t ~= "turnin"))) then
					local k = e.id .. ":" .. e.s
					local st = byKey[k]
					if not st then
						st = { key = k, d = e.d, s = e.s, id = e.id, step = e.step, has = {} }
						byKey[k] = st
						out[#out + 1] = st
					end
					st.has[e.goal] = true
				end
			end
		end
		table.sort(out, function(a, b)
			if a.d ~= b.d then return a.d > b.d end
			return a.s < b.s
		end)
		for _, st in ipairs(out) do
			st.goals = {}
			for _, goal in ipairs(st.step.goals) do
				if st.has[goal] then st.goals[#st.goals + 1] = goal end
			end
		end
		return out
	end
	local function local_(steps)
		for _, st in ipairs(steps) do
			for _, goal in ipairs(st.goals) do
				if goal.map and not zones[goal.map] then return false end
			end
		end
		return true
	end
	local function opens(ch)
		local n = 0
		for _, d in ipairs(ch.deps) do
			if d.worth and d.whole then n = n + 1 end
		end
		return n
	end





	local gaps, placed, placedAt, cost
	local function place()
		gaps, placed, placedAt, cost = {}, {}, {}, 0
		for _, ch in ipairs(list) do ch.inserted = nil end
		table.sort(list, function(a, b)
			local na, nb = opens(a), opens(b)
			if na ~= nb then return na > nb end
			return a.order < b.order
		end)
		for _, ch in ipairs(list) do
			local mine = ch.ok and opens(ch) > 0 and stepsOf(ch.quests)
			if mine and local_(mine) then
				local U = #g.steps + 1
				for _, d in ipairs(ch.deps) do
					if d.s < U then U = d.s end
				end
				local near, fresh = {}, {}
				for s = 1, U - 1 do
					if ptOf[s] then near[#near + 1] = ptOf[s] end
				end
				for _, st in pairs(placed) do
					local pt = Own.feedPoint(st.goals)
					if pt then near[#near + 1] = pt end
				end

				if #near == 0 and pointAt[U] then near[1] = pointAt[U] end
				for _, st in ipairs(mine) do
					if not placed[st.key] then fresh[#fresh + 1] = st end
				end
				local c = Own.feedCost(near, fresh)
				if c and c <= Own.FEED_LOCAL and Own.feedGaps(pointAt, placedAt, mine, U) then
					cost, ch.inserted = cost + c, true
					local last, prev = 0, nil
					for _, st in ipairs(mine) do
						local p = placed[st.key]
						if p then
							for _, goal in ipairs(st.goals) do p.has[goal] = true end
							p.goals = {}
							for _, goal in ipairs(p.step.goals) do
								if p.has[goal] then p.goals[#p.goals + 1] = goal end
							end


							if placedAt[st.key] >= U then
								gaps[U - 1] = gaps[U - 1] or {}
								table.insert(gaps[U - 1], p)
								placedAt[st.key] = U - 1
							end
							if placedAt[st.key] > last then last = placedAt[st.key] end
						else
							local bestJ = math.max(last, st.gap)
							placed[st.key], placedAt[st.key] = st, bestJ
							gaps[bestJ] = gaps[bestJ] or {}
							table.insert(gaps[bestJ], st)
							p = st
							last = bestJ
						end
						if prev then
							p.before = p.before or {}
							p.before[#p.before + 1] = prev
						end
						prev = p
					end
				end
			end
		end
	end




	for _ = 1, #list + 1 do
		place()
		local again = false
		for _, ch in ipairs(list) do
			if ch.inserted then
				for _, d in ipairs(ch.deps) do
					if d.whole then
						for _, c in ipairs(d.chains or NONE) do
							if not c.inserted then d.whole, again = false, true break end
						end
					end
				end
			end
		end
		if not again then break end
	end


	local hidden, drop, onWay = {}, {}, {}
	for _, ch in ipairs(list) do
		if ch.inserted and ch.from.id == g.id then
			for _, d in ipairs(ch.deps) do onWay[d.q] = ch.p end
		end
	end












	local fresh = (g.base or g).fresh
	local function ownAccept(q)
		for _, t in ipairs(l.accepts[q] or NONE) do
			if Guides.Matches(t.step.only, player) and Guides.Matches(t.goal.only, player) then return true end
		end
		return false
	end
	local function needOf(ch)
		local path = ch.path or { ch.p }
		for i = 1, #path do
			local q = path[i]
			if not ownAccept(q) then
				local e = idx and idx.first[q]
				if e and e.id ~= g.id then return q, e.title, e.guide, e.id end
				for _, n in ipairs(type(fresh) == "table" and type(fresh.needs) == "table" and fresh.needs or NONE) do
					local fg = n == q and Guides.Get(fresh.from)
					if fg then
						local a = layoutOf(fg).accepts[q]
						if not Engine.TabIds()[fg.id] then Guides.Release(fg.id) end
						return q, a and a[1].goal.title or nil, fg.title, fg.id
					end
				end
				return q
			end
		end
		return ch.p, ch.from.title, ch.from.guide, ch.from.id
	end
	for _, ch in ipairs(list) do
		local need, needTitle, from, fromId
		if not ch.inserted and not ch.skipped and not ch.work and not ch.carry and ch.quests[ch.p] ~= "turnin" then
			need, needTitle, from, fromId = needOf(ch)
		end
		if need then
			for _, d in ipairs(ch.deps) do
				hidden[d.q] = { title = d.title, need = need, needTitle = needTitle, from = from, fromId = fromId }
				drop[d.q] = true
			end
		end
	end
	if next(placed) == nil and next(hidden) == nil then
		for _, id in ipairs(read or NONE) do
			if not Engine.TabIds()[id] then Guides.Release(id) end
		end
		return nil
	end
	local function feederStep(st)
		local goals = {}
		for i, goal in ipairs(st.goals) do
			local c = {}
			for k, v in pairs(goal) do c[k] = v end
			goals[i] = c
		end
		local src = st.step
		return { title = src.title, note = src.note, image = src.image, label = src.label, only = src.only,
			when = src.when, goals = goals, feeder = st.id, feederStep = st.s }
	end
	local steps, fromBase, legs, feeders, leftOut = {}, {}, {}, 0, {}
	local prevOwn = 0
	local function addStep(st)
		if st.emitted then return end
		st.emitted = true


		for _, prev in ipairs(st.before or NONE) do addStep(prev) end
		steps[#steps + 1] = feederStep(st)
		feeders, prevOwn = feeders + 1, nil
	end
	local function add(list2)
		for _, st in ipairs(list2 or NONE) do addStep(st) end
	end
	add(gaps[0])
	local starters = l.starters
	for s, step in ipairs(g.steps) do
		local kept, lost, quests = {}, false, false
		for _, goal in ipairs(step.goals) do

			local starts = starters[goal]
			if (goal.quest and drop[goal.quest]) or (starts and drop[starts.quest]) then
				lost = true
			else
				kept[#kept + 1] = goal
				if goal.quest then quests = true end
			end
		end
		if not (lost and not quests) then
			local st = step
			if lost then
				st = {}
				for k, v in pairs(step) do st[k] = v end
				st.goals = kept
			end
			steps[#steps + 1] = st
			fromBase[s] = #steps
			if prevOwn == s - 1 then legs[s] = true end
			prevOwn = s
		else
			prevOwn = nil


			if Guides.Matches(step.only, player) and Own.whenMayHold(step) then
				for _, goal in ipairs(step.goals) do
					if goal.t ~= "note" and Guides.Matches(goal.only, player) then
						leftOut[#steps + 1] = true
						break
					end
				end
			end
		end
		add(gaps[s])
	end
	for _, id in ipairs(read or NONE) do
		if not Engine.TabIds()[id] then Guides.Release(id) end
	end
	return { steps = steps, feeders = feeders, hidden = hidden, cost = cost, fromBase = fromBase, legs = legs, onWay = onWay, leftOut = leftOut }
end











function Own.workChains(g, chains, list, getIdx)
	local C = Compat()
	local worked, seen = {}, {}
	for _, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do
			if goal.quest and goal.t ~= "turnin" and goal.t ~= "accept" then worked[goal.quest] = true end
		end
	end
	for s, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) and Own.whenMayHold(step) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if goal.t == "turnin" and q and not goal.direct and not goal.optional and not worked[q] and not seen[q] and not chains[q]
					and Guides.Matches(goal.only, player) and not Own.goneIn(g, s, goal)
					and C.IsOnQuest(q) and not C.IsQuestReadyForTurnIn(q) and not Own.questSkipped(q) then
					seen[q] = true
					local idx = getIdx()
					local work = false
					for _, e in ipairs(idx.goals[q] or NONE) do
						if e.goal.t ~= "accept" and e.goal.t ~= "turnin" and not e.starter then
							work = true
							break
						end
					end
					if work then
						local ch = { p = q, from = idx.first[q] or { id = false }, ok = true, work = true, quests = { [q] = "work" },
							deps = { { q = q, s = s, title = goal.title, whole = true, worth = true } }, order = #list + 1 }
						chains[q] = ch
						list[#list + 1] = ch
					end
				end
			end
		end
	end
end












function Own.carryChains(g, chains, list, getIdx, acceptOf)
	local waits = Own.pruneWaits()
	if not waits or Own.logRoom() < 1 then return end
	local qs = {}
	for q in pairs(waits) do
		if not chains[q] and not acceptOf(q) then qs[#qs + 1] = q end
	end
	table.sort(qs)
	for _, q in ipairs(qs) do
		local idx = getIdx()
		local from = idx.first[q]
		local src
		for _, e in ipairs(from and from.id ~= g.id and idx.goals[q] or NONE) do
			if e.id == from.id and e.goal.t == "accept" then
				src = e
				break
			end
		end
		local open = src ~= nil
		for _, p in ipairs(src and src.step.when or NONE) do
			if p.k == "group" and not p.neg and Own.groupAnswer(p.q) == "skip" then open = false end
		end

		local C = Compat()
		for _, by in ipairs(src and type(src.goal.closedBy) == "table" and src.goal.closedBy or NONE) do
			if C.IsOnQuest(by) or questDone(by) then open = false end
		end
		if src and tonumber(src.goal.parent) and questDone(tonumber(src.goal.parent)) then open = false end
		if open then
			local U = #g.steps + 1
			for s, step in ipairs(g.steps) do
				for _, goal in ipairs(step.goals) do
					if goal.quest == q and s < U then U = s end
				end
			end
			local d = { q = q, s = U, title = from.title, whole = true, worth = true }
			local ch = { p = q, from = from, ok = true, carry = true, quests = { [q] = true }, deps = { d }, order = #list + 1 }
			d.chains = { ch }
			chains[q] = ch
			list[#list + 1] = ch
		end
	end
end





function Own.rebuilt(g, plan)
	local g2 = {}
	for key, v in pairs(g) do
		if key ~= "steps" and key ~= "stepsSrc" and key ~= "legs" then g2[key] = v end
	end
	g2.steps, g2.feeders, g2.hidden, g2.feedCost, g2.fromBase, g2.base = plan.steps, plan.feeders, plan.hidden, plan.cost, plan.fromBase, g
	g2.onWay = next(plan.onWay) and plan.onWay or nil
	g2.leftOut = next(plan.leftOut) and plan.leftOut or nil
	local legs = rawget(g, "legs")
	if type(legs) ~= "table" then legs = Guides.Legs(g.id) end
	if type(legs) == "table" then
		local moved = {}
		for s, leg in pairs(legs) do
			if type(s) == "number" and plan.legs[s] and plan.fromBase[s] then moved[plan.fromBase[s]] = leg end
		end
		g2.legs = moved
	end
	return g2
end






function Own.withFeeders(id, again)
	if (Own.feedTried[id] and not again) or not logReady or not ns.IsLoggedIn() then return end
	local g = Guides.Get(id)
	if not g or not (g.category == nil or g.category == "Leveling") then return end
	g = g.base or g
	Own.feedTried[id] = true
	if not player then refreshPlayer() end
	local plan = Own.feederPlan(g)
	if plan then
		Guides.Replace(id, Own.rebuilt(g, plan))
	elseif Guides.Get(id) ~= g then
		Guides.Replace(id, g)
	end
end



Own.keys = {}
function Own.key(s, g)
	local row = Own.keys[s]
	if not row then
		row = {}
		Own.keys[s] = row
	end
	local k = row[g]
	if not k then
		k = s .. ":" .. g
		row[g] = k
	end
	return k
end










Own.gateCache = setmetatable({}, { __mode = "k" })
function Own.startGate(g)
	if not (g and g.category == "Class" and player) then return nil end
	local level = player.level or 1
	local c = Own.gateCache[g]
	if c and c.gen == generation and c.level == level then return c.gate or nil end
	local gate = Own.findGate(g, level)
	Own.gateCache[g] = { gen = generation, level = level, gate = gate or false }
	return gate
end



function Own.untouched(g)
	local s = ns.CharState()
	local sk, ticks = s.skipped[g.id], s.manual[g.id]
	if (type(sk) == "table" and next(sk)) or (type(ticks) == "table" and next(ticks)) then return false end
	local C = Compat()
	for _, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do
			local q = goal.quest
			if q and (C.IsOnQuest(q) or questDone(q)) then return false end
		end
	end
	return true
end



Own.otherCache = setmetatable({}, { __mode = "k" })
function Own.otherStart(g)
	if not (g and player) then return false end
	local c = Own.otherCache[g]
	if not (c and c.race == player.race and c.class == player.class) then
		c = { race = player.race, class = player.class, v = Guides.OtherStart(g, player) }
		Own.otherCache[g] = c
	end
	return c.v
end







Own.awayCache = setmetatable({}, { __mode = "k" })
function Own.awayStart(g)
	if not (Own.otherStart(g) and type(g.zone) == "number") then return false end
	local c = Own.awayCache[g]
	if c and c.gen == generation then return c.v end
	local v = Compat().GetPlayerMapPosition() ~= g.zone and Own.untouched(g)
	Own.awayCache[g] = { gen = generation, v = v }
	return v
end











Own.questCtx = {}
Own.SERVES = { goto = true, fly = true, use = true, enter = true, hearth = true, die = true, kill = true, collect = true, interact = true, talk = true, level = true, cast = true }
function Own.cannotTake(q)
	local Q = ns.QuestDB
	local r = Q and Q.IsLoaded() and Q.QuestRecord(q)
	if not r then return false end
	return not Q.IsEligible(r, Q.PlayerContext(player, Own.questCtx))
end
function Own.barred(goal)
	if not (guide and Own.otherStart(guide)) then return false end
	local q = goal.quest
	if q then return Own.cannotTake(q) end
	if not Own.SERVES[goal.t] then return false end
	local s = layoutOf(guide).stepOf[goal]
	local step = s and guide.steps[s]
	if not step then return false end
	local barred = false
	for _, g in ipairs(step.goals) do
		if g.quest and Guides.Matches(g.only, player) then
			if not Own.cannotTake(g.quest) then return false end
			barred = true
		end
	end
	return barred
end

function Own.findGate(g, level)
	if not Own.untouched(g) then return nil end
	local C = Compat()
	for i, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) then
			local opening, need, doable, acceptLevel, pre, giver = false, 0, false, nil, nil, nil
			for _, goal in ipairs(step.goals) do
				if Guides.Matches(goal.only, player) then
					if goal.t == "level" then
						opening = true
						if (goal.level or 0) > need then need = goal.level end
					elseif goal.t == "accept" then
						opening = true
						giver = giver or goal
						local lvl = tonumber(goal.minLevel)
						if lvl and level < lvl then
							if not acceptLevel or lvl < acceptLevel then acceptLevel = lvl end
						else
							local p = missingPre(goal)
							if p then
								pre = pre or { quest = p, titles = goal.preTitles }
							else
								local closed = false
								for _, by in ipairs(type(goal.closedBy) == "table" and goal.closedBy or NONE) do
									if C.IsOnQuest(by) or questDone(by) then closed = true end
								end
								if not closed then doable = true end
							end
						end
					end
				end
			end
			if opening then
				if not doable and acceptLevel and acceptLevel > need then need = acceptLevel end
				if need > level then return { step = i, level = need, giver = giver } end
				if not doable and pre then return { step = i, pre = pre.quest, preTitles = pre.titles, giver = giver } end
				return nil
			end
		end
	end
	return nil
end

local MANUAL = { talk = true, hearth = true, getfp = true, fly = true, train = true, vendor = true, task = true }



local function supports(feature)
	local fn = Compat().Supports
	return fn and fn(feature) or false
end



local function craftMode(goal)
	if goal.untilSkill and (goal.skillLine or goal.skill) and supports("skill") then return "skill" end
	if goal.item then return "count" end
	return "manual"
end



Own.RANK_CAPS = { 75, 150, 225, 300 }
Own.RANK_NAMES = { apprentice = 1, journeyman = 2, expert = 3, artisan = 4 }
local function rankCap(goal)
	local r = goal.rank
	if type(r) == "string" then r = Own.RANK_NAMES[r:lower()] or tonumber(r) end
	if type(r) ~= "number" then return nil end
	if r <= 4 then return Own.RANK_CAPS[r] end
	return r
end

local function isProfessionTrain(goal)
	return goal.t == "train" and (goal.skillLine or goal.skill) and rankCap(goal) and supports("skill")
end

local function isManual(goal)
	local t = goal.t
	if t == "train" and isProfessionTrain(goal) then return false end

	if MANUAL[t] and not (t == "talk" and goal.quest) then return true end
	if (t == "kill" or t == "interact" or t == "use") and not goal.quest then return true end
	if t == "skill" then return not supports("skill") end
	if t == "learn" then return not supports("spell") end
	if t == "rep" then return not supports("faction") end
	if t == "buff" then return not supports("aura") end
	if t == "equip" then return not supports("equipment") end
	if t == "achieve" then return not supports("achievement") end
	if t == "craft" then return craftMode(goal) == "manual" end
	return false
end








local contextGen = 0
local picks = setmetatable({}, { __mode = "k" })
























Own.UNMEASURED = 1e9
Own.PLANNED = 8
local RUN_SPEED = 7
Own.HOME_NEAR = 100
Own.OUTGROWN = 8
Own.trainerTop = {}




Own.TOO_HIGH = 2











function Own.isAreaGoal(goal)
	local c = goal.candidates and goal.candidates[1]
	return c ~= nil and c.poly ~= nil
end


function Own.loopLevel(c)
	local l = c.lvl
	if type(l) == "table" then l = l[1] or l.min end
	return tonumber(l) or 1
end



function Own.loopNeed(goal)
	local C = Compat()
	if goal.t == "skill" then
		local function left(g)
			local rank = C.GetSkillRank and ((g.skillLine and C.GetSkillRank(g.skillLine)) or (g.skill and C.GetSkillRank(g.skill))) or 0
			return (tonumber(g.level) or 0) - rank
		end
		local mates = Own.areaMates(goal)
		if not mates then return left(goal) end
		local sum = 0
		for _, g in ipairs(mates) do sum = sum + math.max(0, left(g)) end
		return sum
	end
	return Own.needOf(goal) - (goal.item and C.GetItemCount(goal.item) or 0)
end


function Own.gatherLine(goal)
	if goal.t == "skill" then return goal.skillLine end
	return type(goal.gather) == "table" and goal.gather.skillLine or nil
end
Own.AREA_VERB = { [186] = "mine", [182] = "herb", [393] = "skin", [356] = "fish" }





Own.areaMateOf = setmetatable({}, { __mode = "k" })
function Own.areaMates(goal)
	local m = Own.areaMateOf[goal]
	if m ~= nil then return m or nil end
	m = false
	local list = goal.t == "skill" and goal.candidates
	for _, step in ipairs(list and guide and guide.steps or {}) do
		local mine, mates = false, {}
		for _, g in ipairs(step.goals or {}) do
			if g == goal then mine = true end
			if g.t == "skill" and g.candidates == list then mates[#mates + 1] = g end
		end
		if mine then
			if #mates > 1 then m = mates end
			break
		end
	end
	Own.areaMateOf[goal] = m
	return m or nil
end
function Own.areaVerb(goal)
	local mates = Own.areaMates(goal)
	return Own.AREA_VERB[Own.gatherLine(mates and mates[1] or goal) or 0] or "mine"
end


function Own.gatherRank(goal)
	local C, line = Compat(), Own.gatherLine(goal)
	return C.GetSkillRank and ((line and C.GetSkillRank(line)) or (goal.skill and C.GetSkillRank(goal.skill))) or 0
end

local function farmSeconds(goal, c)
	local level = player.level or 1
	local lo, hi = level, level
	if type(c.lvl) == "table" then lo, hi = c.lvl[1] or c.lvl.min or level, c.lvl[2] or c.lvl.max or level end
	local gap = lo - level

	if c.lap then
		local per = tonumber(goal.t == "skill" and c.gain or c.yield) or 0
		if per <= 0 then return Own.UNMEASURED, gap end
		local need = Own.loopNeed(goal)
		if need < 1 then need = 1 end
		return need / per * c.lap, gap
	end
	local mob = math.floor((lo + hi) / 2 + 0.5)
	local diff = mob - level
	local kpm
	if Compat().IsQuestTrivial(mob, level) then
		kpm = 2.5
	elseif diff >= 1 then
		kpm = 1.0
	elseif diff >= -4 then
		kpm = 1.5
	else
		kpm = 2.0
	end
	kpm = kpm * math.min(1, (tonumber(c.spawns) or 8) / 8)
	local need = Own.needOf(goal) - (goal.item and Compat().GetItemCount(goal.item) or 0)
	if need < 1 then need = 1 end
	local rate = tonumber(c.rate) or 1
	if rate <= 0 or kpm <= 0 then return Own.UNMEASURED, gap end
	return need / (rate * kpm) * 60, gap
end

local function pickFor(goal)
	local p = picks[goal]
	if p and p.gen == contextGen then return p end
	local C = Compat()
	local here = ns.PlayerPoint()
	local hereCont = here and C.GetContinentMap and C.GetContinentMap(here.map)
	local hc, hx, hy
	if here then hc, hx, hy = C.MapToWorld(here.map, here.x, here.y, here.f) end
	local areaGoal = Own.isAreaGoal(goal)
	local farm = (goal.t == "collect" and not goal.quest) or areaGoal
	local zoneLevels = ns.Maps and ns.Maps.GetZoneLevels
	local list, tier, cost, extra, order, gap = {}, {}, {}, {}, {}, {}
	local reasonable = false
	local level, safeFrom, safeMap, skillFrom = player.level or 1, nil, nil, nil
	local rank = areaGoal and Own.gatherRank(goal) or 0
	for i, c in ipairs(goal.candidates) do
		local usable = Guides.CandidateMatches(c, player)

		if usable and areaGoal and not Own.starterHome(c, here, hc, hx, hy) then usable = false end
		if usable and areaGoal and Own.loopLevel(c) > level then
			local l = Own.loopLevel(c)
			if not safeFrom or l < safeFrom then safeFrom, safeMap = l, c.map end
			usable = false
		end

		local ask = areaGoal and tonumber(c.skill)
		if usable and ask and ask > rank then
			if not skillFrom or ask < skillFrom then skillFrom = ask end
			usable = false
		end

		if usable and areaGoal and not Own.tripSafe(c, here, hc, hx, hy) then usable = false end
		if usable then
			list[#list + 1] = c
			order[c] = i * 1e-6
			if farm then
				extra[c], gap[c] = farmSeconds(goal, c)
				if gap[c] < Own.TOO_HIGH then reasonable = true end
			else
				extra[c], gap[c] = 0, 0
			end
			local cc, cx, cy = C.MapToWorld(c.map, c.x, c.y, c.f)
			local line = hc and cc == hc and ((cx - hx) ^ 2 + (cy - hy) ^ 2) ^ 0.5 / RUN_SPEED or nil
			local cont = C.GetContinentMap and C.GetContinentMap(c.map)
			local same
			if hereCont and cont then
				same = hereCont == cont
			else
				same = line ~= nil
			end
			tier[c] = same and 0 or 1



			local zoneMin = not farm and zoneLevels and zoneLevels(c.map)
			if zoneMin and zoneMin > (player.level or 1) + 10 then tier[c] = tier[c] + 2 end
			cost[c] = line or ((here and c.map == here.map) and 0 or Own.UNMEASURED)
		end
	end


	local cityLast = false
	if areaGoal and Own.gatherLine(goal) == 356 then
		for _, c in ipairs(list) do
			if not Own.CITY_WATERS[c.map] and cost[c] <= Own.CITY_TRIP then cityLast = true end
		end
		if cityLast then
			for _, c in ipairs(list) do
				if Own.CITY_WATERS[c.map] then tier[c] = tier[c] + Own.CITY_TIER end
			end
		end
	end




	local home = not Guides.AnyTrainer[goal] and goal.zone
	if home then
		local has = false
		for _, c in ipairs(list) do
			if c.map == home then
				has = true
				break
			end
		end
		if has then
			for _, c in ipairs(list) do
				if c.map ~= home and cost[c] * RUN_SPEED > Own.HOME_NEAR then tier[c] = tier[c] + 4 end
			end
		end
	end

	if goal.t == "train" and goal.class then
		local level = player.level or 1
		for _, c in ipairs(list) do
			local top = c.npc and Own.trainerTop[c.npc]
			if top and top < level then tier[c] = tier[c] + Own.OUTGROWN end
		end
	end


	if farm and reasonable then
		local kept = {}
		for _, c in ipairs(list) do
			if gap[c] < Own.TOO_HIGH then kept[#kept + 1] = c end
		end
		list = kept
	end


	if areaGoal then
		local other = false
		for _, c in ipairs(list) do
			if not Own.starterArea(c) or (player.level or 1) <= Own.loopLevel(c) + Own.STARTER_BAND then
				other = other or not Own.starterArea(c)
			end
		end
		if other then
			local kept = {}
			for _, c in ipairs(list) do
				if not Own.starterArea(c) or (player.level or 1) <= Own.loopLevel(c) + Own.STARTER_BAND then kept[#kept + 1] = c end
			end
			list = kept
		end




		local function samePlace(a, b)
			if a.map ~= b.map or a.area ~= b.area or a.near ~= b.near then return false end
			local wa, wb = Own.areaWorld(a), Own.areaWorld(b)
			if not (wa and wb) then return true end
			return select(4, Own.areaDistance(wa, wb.mx, wb.my)) or select(4, Own.areaDistance(wb, wa.mx, wa.my)) or false
		end
		local kept = {}
		for _, c in ipairs(list) do
			local placed = false
			for k, o in ipairs(kept) do
				if samePlace(c, o) then
					if (tonumber(c.count) or 0) > (tonumber(o.count) or 0) then kept[k] = c end
					placed = true
					break
				end
			end
			if not placed then kept[#kept + 1] = c end
		end
		list = kept
		Own.areaCompass(goal, list)
	end
	local function better(a, b)
		if tier[a] ~= tier[b] then return tier[a] < tier[b] end
		if not reasonable and gap[a] ~= gap[b] then return gap[a] < gap[b] end
		return cost[a] + extra[a] + order[a] < cost[b] + extra[b] + order[b]
	end
	table.sort(list, better)
	if here then
		for k = 1, math.min(Own.PLANNED, #list) do
			local c = list[k]



			local s
			if c.stands then s = ns.TravelCost(nil, Own.standFor(c, true) or c)
			elseif areaGoal and hc then s = select(5, Own.areaWay(goal, c, hc, hx, hy))
			else s = ns.TravelCost(nil, c, true) end
			if s then cost[c] = s end
		end
		table.sort(list, better)
	end


	if areaGoal and here and list[1] and list[1].map ~= here.map then
		local best = list[1]
		for k = 2, #list do
			local c = list[k]
			if c.map == here.map and tier[c] <= tier[best] and cost[c] + extra[c] <= (cost[best] + extra[best]) * (1 + Own.AREA_HOME) then
				table.remove(list, k)
				table.insert(list, 1, c)
				break
			end
		end
	end




	local best1 = list[1]
	local on, why
	if areaGoal then on, why = Own.areaKeep(goal, list) end
	if on and cityLast and Own.CITY_WATERS[on.map] and not Own.sameArea(on, Own.areaPicked(goal)) then on = nil end
	local lead = on ~= nil and list[1] == on
	if on and list[1] ~= on then
		for k = 2, #list do
			if list[k] == on then
				local best = list[1]
				local tb = cost[best] + extra[best]
				if areaGoal and why == "here" and Own.gatherLine(goal) ~= 356 then
					local margin = Own.areaLead[goal] == on and Own.AREA_HERE_KEEP or Own.AREA_HERE_LEAD
					lead = extra[on] <= tb * (1 + margin)
					if extra[on] <= tb * (1 + Own.AREA_HERE_LEAD) then best1 = on end
				else
					lead = true
				end
				if lead then
					table.remove(list, k)
					table.insert(list, 1, on)
				end
				break
			end
		end
	end
	if areaGoal then Own.areaLead[goal] = why == "here" and lead and on or nil end
	p = { list = list, i = #list > 0 and 1 or 0, gen = contextGen, tier = tier, safeFrom = safeFrom, safeMap = safeMap, skillFrom = skillFrom, cost = cost, extra = extra, best = best1 }
	picks[goal] = p
	if areaGoal then Own.applyArea(goal, list[p.i]) end
	return p
end


local function chosen(goal)
	if not goal.candidates then return nil end
	local p = pickFor(goal)
	return p.list[p.i]
end










function Own.farmView(goal)
	if not goal.candidates then return nil end
	local area = Own.isAreaGoal(goal) or nil
	if not area and (goal.t ~= "collect" or goal.quest) then return nil end
	local p = pickFor(goal)
	local c = p.list[p.i]
	if not c then
		if area and p.safeFrom and Own.loopNeed(goal) >= 1 then return { area = true, safeFrom = p.safeFrom } end
		return nil
	end
	local need = area and Own.loopNeed(goal) or Own.needOf(goal) - (goal.item and Compat().GetItemCount(goal.item) or 0)
	if need < 1 then return nil end
	local secs, gap = farmSeconds(goal, c)
	local rate = tonumber(c.rate) or 1
	local n = #p.list
	local second, after
	for k = 1, n - 1 do
		local o = p.list[(p.i - 1 + k) % n + 1]
		after = after or o
		if o.map ~= c.map then
			second = o
			break
		end
	end
	second = second or after
	if area then
		local per = tonumber(goal.t == "skill" and c.gain or c.yield) or 0
		return {
			area = true,
			lap = math.max(1, math.floor(c.lap / 60 + 0.5)),
			laps = per > 0 and math.ceil(need / per) or nil,
			minutes = secs < Own.UNMEASURED and math.max(1, math.floor(secs / 60 + 0.5)) or nil,
			above = gap > 0 and gap or nil,
			second = second and { map = second.map, lvl = second.lvl } or nil,
		}
	end
	return {
		kills = rate > 0 and math.ceil(need / rate) or nil,
		minutes = secs < Own.UNMEASURED and math.max(1, math.floor(secs / 60 + 0.5)) or nil,
		above = gap > 0 and gap or nil,
		second = second and { npcName = second.npcName, map = second.map, lvl = second.lvl } or nil,


		levels = type(goal.gather) == "table" and goal.gather.min and goal.gather.max and { goal.gather.min, goal.gather.max } or nil,
		market = goal.gather ~= nil or nil,
	}
end




local function npcOf(goal)
	local held = (goal.t == "auction" or goal.gather) and Own.materialPlace(goal)
	if held then return held.npc, held.npc and (ns.Names.Npc(held.npc) or held.name) or nil end
	local c = chosen(goal)
	local npc, name
	if c then npc, name = c.npc, c.npcName else npc, name = goal.npc, goal.npcName end
	return npc, name and (ns.Names.Npc(npc) or name)
end














































local Spots = {
	SWITCH = 40,
	LEAVE = 4,
	FORGET = 300,
	ABOVE = 1,
	DWELL = 7,
	STILL = 10,
	chosen = setmetatable({}, { __mode = "k" }),
	pinned = setmetatable({}, { __mode = "k" }),
	seen = setmetatable({}, { __mode = "k" }),
	left = setmetatable({}, { __mode = "k" }),
	stay = setmetatable({}, { __mode = "k" }),
	work = {},
	WORK_KEEP = 16,
	WORK_SAME = 20,
	SETTLE = 5,
	lastWork = -1e9,
	world = setmetatable({}, { __mode = "k" }),
	points = setmetatable({}, { __mode = "k" }),
}














Own.STARTER_BAND, Own.AREA_HOME = 5, 0.5




Own.AREA_HERE_LEAD, Own.AREA_HERE_KEEP = 0.10, 0.25
Own.areaLead = setmetatable({}, { __mode = "k" })






Own.STARTER_ZONES = {
	[1429] = { human = true }, [1426] = { dwarf = true, gnome = true }, [1438] = { nightelf = true, skyborne = "second" },
	[1411] = { orc = true, troll = true }, [1412] = { tauren = true, skyborne = "second" }, [1420] = { undead = true },
	[2521] = { skyborne = true },
}
Own.SECOND_HOME = 1000



Own.STARTER_SUBZONES = {
	[9] = true,
	[132] = true,
	[154] = true,
	[188] = true,
	[220] = true,
	[363] = true,
}

function Own.starterArea(c)
	return c.starter == true or (c.aid ~= nil and Own.STARTER_SUBZONES[c.aid] == true)
end

function Own.starterHome(c, here, hc, hx, hy)
	local races = Own.starterArea(c) and Own.STARTER_ZONES[c.map]
	if not races then return true end
	local home = races[Guides.NormRace(player.race)]
	if home ~= "second" then return home == true end
	if here and here.map == c.map then return true end
	local w = Own.areaWorld(c)
	return (w and hc == w.c and hx and (w.mx - hx) ^ 2 + (w.my - hy) ^ 2 <= Own.SECOND_HOME ^ 2) or false
end
Own.AREA_BORDER, Own.AREA_ENTRY_MOVE, Own.AREA_INSET, Own.AREA_NEAR = 15, 150, 8, 150
Own.AREA_IDLE, Own.AREA_IDLE_MIN, Own.AREA_IDLE_MAX = 0.6, 150, 420
Own.AREA_COVER, Own.AREA_QUIET, Own.AREA_TRACK = 0.7, 180, 200
Own.AREA_RESPAWN = { [186] = 300, [182] = 300, [393] = 300, [356] = 300 }





Own.FISH_SHORE, Own.CITY_TRIP, Own.CITY_TIER = 40, 600, 8


Own.FISH_STAND, Own.STAND_PLANNED = 20, 4
Own.CITY_WATERS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }












Own.TRIP_STEP, Own.TRIP_ABOVE = 150, 2
function Own.tripSafe(c, here, hc, hx, hy)
	if not here or c.map == here.map then return true end
	local level, M = player.level or 1, ns.Maps
	local function low(map)
		if not (M and M.GetZoneLevels) then return nil end
		local min, _, danger = M.GetZoneLevels(map)
		return danger or min
	end
	local cc, cx, cy = Compat().MapToWorld(c.map, c.x, c.y, c.f)
	if not (cc and hc and cc == hc) then return not (Own.starterArea(c) and cc and hc) end


	local C = Compat()
	local D = ns.Nav and ns.Nav.danger
	local cont = C.GetContinentMap and C.GetContinentMap(here.map)
	local function zoneAt(wx, wy)
		local z = D and D.ZoneAt and D.ZoneAt(hc, wx, wy)
		if z then return z end
		if not (cont and C.WorldToMap and C_Map and C_Map.GetMapInfoAtPosition) then return nil end
		local x, y = C.WorldToMap(hc, wx, wy, cont)
		local info = x and C_Map.GetMapInfoAtPosition(cont, x / 100, y / 100)
		return info and info.mapID ~= cont and info.mapID or nil
	end

	local function walk(ax, ay, bx, by)
		local steps = math.max(1, math.ceil(((bx - ax) ^ 2 + (by - ay) ^ 2) ^ 0.5 / Own.TRIP_STEP))
		local seen = false
		for k = 1, steps - 1 do
			local t = k / steps
			local zone = zoneAt(ax + (bx - ax) * t, ay + (by - ay) * t)
			seen = seen or zone ~= nil
			if zone and zone ~= here.map and zone ~= c.map then
				local lo = low(zone)
				if lo and lo > level + Own.TRIP_ABOVE then return "bad" end
			end
		end
		return seen and "ok" or nil
	end
	local way = walk(hx, hy, cx, cy)
	if way == "bad" then
		local N = ns.Nav
		local fa = N and N.NearestKnownFlight and N.NearestKnownFlight(hc, hx, hy)
		local fb = fa and N.NearestKnownFlight(hc, cx, cy)
		return fb ~= nil and fb ~= fa and walk(hx, hy, fa.wx, fa.wy) ~= "bad" and walk(fb.wx, fb.wy, cx, cy) ~= "bad"
	end

	if not way then
		local lo = low(c.map)
		return not lo or lo <= level + Own.TRIP_ABOVE
	end
	return true
end



Own.areaWorlds = setmetatable({}, { __mode = "k" })
function Own.areaWorld(c)
	local w = Own.areaWorlds[c]
	if w ~= nil then return w or nil end
	local C = Compat()
	if not (type(c.poly) == "string" and C.MapToWorld) then return nil end
	local pts, cont, sx, sy = {}, nil, 0, 0
	for x, y in c.poly:gmatch("(-?[%d%.]+),(-?[%d%.]+)") do
		local wc, wx, wy = C.MapToWorld(c.map, tonumber(x), tonumber(y), c.f)
		if not wc then return nil end
		if cont and wc ~= cont then
			pts = nil
			break
		end
		cont, pts[#pts + 1], pts[#pts + 2], sx, sy = wc, wx, wy, sx + wx, sy + wy
	end
	w = pts and #pts >= 6 and { c = cont, pts = pts, mx = sx * 2 / #pts, my = sy * 2 / #pts } or false
	Own.areaWorlds[c] = w
	return w or nil
end


function Own.areaDistance(w, px, py)
	local pts = w.pts
	local n, inside, best, bx, by = #pts, false, math.huge, nil, nil
	local j = n - 1
	for i = 1, n, 2 do
		local ax, ay, qx, qy = pts[i], pts[i + 1], pts[j], pts[j + 1]
		if (ay > py) ~= (qy > py) and px < (qx - ax) * (py - ay) / (qy - ay) + ax then inside = not inside end
		local dx, dy = qx - ax, qy - ay
		local l2 = dx * dx + dy * dy
		local t = l2 > 0 and math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / l2)) or 0
		local ex, ey = ax + t * dx, ay + t * dy
		local d = ((px - ex) ^ 2 + (py - ey) ^ 2) ^ 0.5
		if d < best then best, bx, by = d, ex, ey end
		j = i
	end
	return inside and 0 or best, bx, by, inside
end



function Own.areaWant(goal, c)
	local want = { line = Own.gatherLine(goal) }
	if want.line == 393 then
		local out = {}
		for npc, n in tostring(c.beasts or ""):gmatch("(%d+):(%d+)") do out[#out + 1] = { npc = tonumber(npc), count = tonumber(n) } end
		want.beasts = out
		return want
	end
	local kinds = {}
	for name in tostring(c.nodes or ""):gmatch("[^,]+") do kinds[#kinds + 1] = name end
	if kinds[1] then
		want.kinds = kinds
	elseif goal.t == "collect" and goal.item then
		want.items = { goal.item }
	end
	return want
end




Own.areaSpawns = setmetatable({}, { __mode = "k" })
function Own.areaSpawnsOf(goal, c)
	local s = Own.areaSpawns[c]
	if s then return s end
	local N, w = ns.Nav and ns.Nav.nodes, Own.areaWorld(c)
	s = N and N.SpawnsIn and w and N.SpawnsIn(Own.areaWant(goal, c), w)
	if not (s and s.n > 0) then return nil end
	s.seen = {}
	Own.areaSpawns[c] = s
	return s
end




Own.AREA_CLUSTER, Own.AREA_CLUSTER_YARDS = 3, 60
function Own.areaClusters(goal, c)
	local s = Own.areaSpawnsOf(goal, c)
	if not s then return nil end
	if s.dense then return s.dense end
	local r2, out = Own.AREA_CLUSTER_YARDS ^ 2, {}
	for i = 1, s.n do
		local n = 0
		for j = 1, s.n do
			if j ~= i and (s.x[j] - s.x[i]) ^ 2 + (s.y[j] - s.y[i]) ^ 2 <= r2 then
				n = n + 1
				if n >= Own.AREA_CLUSTER then break end
			end
		end
		if n >= Own.AREA_CLUSTER then
			out[#out + 1] = s.x[i]
			out[#out + 1] = s.y[i]
		end
	end
	if #out == 0 then
		for i = 1, s.n do
			out[#out + 1] = s.x[i]
			out[#out + 1] = s.y[i]
		end
	end
	s.dense = out
	return out
end



function Own.atAreaVeins(goal, c, px, py)
	local s = Own.areaSpawnsOf(goal, c)
	if not s then return false end
	local r2 = Own.AREA_CLUSTER_YARDS ^ 2
	for i = 1, s.n do
		if (s.x[i] - px) ^ 2 + (s.y[i] - py) ^ 2 <= r2 then return true end
	end
	return false
end

function Own.areaCount(goal, c)
	local s = Own.areaSpawnsOf(goal, c)
	return s and s.n or tonumber(c.count)
end







function Own.areaChecked(goal, c, pc, px, py, now)
	local s = Own.areaSpawnsOf(goal, c)
	local w = Own.areaWorld(c)
	if not (s and w) then return true end
	local P = ns.Pins
	local reach = P and P.MinimapView and P.MinimapView() or Own.AREA_TRACK
	local respawn = tonumber(c.respawn) or Own.AREA_RESPAWN[Own.gatherLine(goal) or 0] or 300
	local r2, back, passed = reach ^ 2, math.max(respawn, tonumber(c.lap) or 0), 0
	for i = 1, s.n do
		if pc == w.c and (s.x[i] - px) ^ 2 + (s.y[i] - py) ^ 2 <= r2 then s.seen[i] = now end
		local t = s.seen[i]
		if t and now - t <= back then passed = passed + 1 end
	end
	return passed >= s.n * Own.AREA_COVER
end

Own.areaOn = setmetatable({}, { __mode = "k" })
Own.areaIn = setmetatable({}, { __mode = "k" })
Own.areaTried = setmetatable({}, { __mode = "k" })
Own.areaEnter = setmetatable({}, { __mode = "k" })
Own.areaGather = setmetatable({}, { __mode = "k" })
Own.areaLastNeed = setmetatable({}, { __mode = "k" })
Own.areaOut = setmetatable({}, { __mode = "k" })
Own.areaEntries = setmetatable({}, { __mode = "k" })
Own.areaSeen = setmetatable({}, { __mode = "k" })






function Own.inAreaSubzone(goal, c, px, py)
	local C = Compat()
	local place = c.aid and C.GetAreaName and C.GetAreaName(c.aid)
	if not place then return false end
	local _, sub = C.GetZoneText()
	if same(sub, place) then return true end
	local w = px and Own.areaWorld(c)
	if not (w and select(4, Own.areaDistance(w, px, py))) then return false end
	for _, o in ipairs(goal and goal.candidates or {}) do
		local name = o ~= c and o.aid and C.GetAreaName(o.aid)
		if name and same(sub, name) then return false end
	end
	return true
end



function Own.areaZoneNamed(c)
	local C = Compat()
	local place = c.aid and C.GetAreaName and C.GetAreaName(c.aid)
	local zone = c.map and C.GetMapName and C.GetMapName(c.map)
	return place ~= nil and zone ~= nil and same(place, zone)
end





function Own.areaInside(goal, c, pc, px, py)
	local w = Own.areaWorld(c)
	if not (w and pc == w.c) then return false end
	local now

	if c.stands then
		now = Own.atStand(c, pc, px, py)
	elseif c.aid and not c.near and not Own.areaZoneNamed(c) then
		now = Own.inAreaSubzone(goal, c, px, py) or (Own.gatherLine(goal) ~= 356 and Own.atAreaVeins(goal, c, px, py))
	elseif Own.gatherLine(goal) == 356 then
		now = Own.atShore(c, w, pc, px, py)
	else
		now = Own.areaDistance(w, px, py) <= Own.AREA_NEAR
	end
	local seen = Own.areaSeen[goal]
	if now then
		if seen and seen.c == c then
			seen.px, seen.py = px, py
		else
			Own.areaSeen[goal] = { c = c, px = px, py = py }
		end
		return true
	end
	return Own.areaIn[goal] == c and seen ~= nil and seen.c == c and (px - seen.px) ^ 2 + (py - seen.py) ^ 2 <= Own.AREA_BORDER ^ 2
end




function Own.atShore(c, w, pc, px, py)
	local d = Own.areaDistance(w, px, py)
	if d == 0 then return true end
	if d > Own.AREA_NEAR then return false end
	local pts, r2 = w.pts, Own.FISH_SHORE * Own.FISH_SHORE
	for i = 1, #pts, 2 do
		if (pts[i] - px) ^ 2 + (pts[i + 1] - py) ^ 2 <= r2 then return true end
	end
	local N = ns.Nodes
	return c.nodes ~= nil and N ~= nil and N.Near ~= nil and N.Near(c.nodes, pc, px, py, Own.FISH_SHORE) or false
end



Own.areaStandPts = setmetatable({}, { __mode = "k" })
function Own.areaStands(c)
	local s = Own.areaStandPts[c]
	if s ~= nil then return s or nil end
	if type(c.stands) ~= "string" then return nil end
	local C = Compat()
	s = {}
	for x, y in c.stands:gmatch("(-?[%d%.]+),(-?[%d%.]+)") do
		local wc, wx, wy = C.MapToWorld(c.map, tonumber(x), tonumber(y), c.f)
		if not wc then return nil end
		s[#s + 1] = { c = wc, wx = wx, wy = wy, map = c.map, x = tonumber(x), y = tonumber(y), f = c.f }
	end
	Own.areaStandPts[c] = s[1] and s or false
	return s[1] and s or nil
end



function Own.atStand(c, pc, px, py)
	local r2 = Own.FISH_STAND * Own.FISH_STAND
	for _, s in ipairs(Own.areaStands(c) or {}) do
		if s.c == pc and (s.wx - px) ^ 2 + (s.wy - py) ^ 2 <= r2 then return true end
	end
	return false
end




Own.standPick = setmetatable({}, { __mode = "k" })
function Own.standFor(c, planned)
	local list = Own.areaStands(c)
	if not list then return nil end
	local ok, pc, px, py = pcall(Compat().GetPlayerWorldPosition)
	if not (ok and pc) then return list[1] end
	local k = Own.standPick[c]
	if k and k.pc == pc and k.planned == (planned and true or false) and (px - k.px) ^ 2 + (py - k.py) ^ 2 < Own.AREA_ENTRY_MOVE ^ 2 then return k.s end
	local near = {}
	for _, s in ipairs(list) do
		near[#near + 1] = { s = s, d = s.c == pc and (s.wx - px) ^ 2 + (s.wy - py) ^ 2 or math.huge }
	end
	table.sort(near, function(a, b) return a.d < b.d end)
	local best, cost = near[1].s, nil
	if planned then
		for i = 1, math.min(Own.STAND_PLANNED, #near) do
			local q = near[i].s
			local t = ns.TravelCost(nil, q)
			if t and (not cost or t < cost) then best, cost = q, t end
		end
	end
	Own.standPick[c] = { pc = pc, px = px, py = py, planned = planned and true or false, s = best }
	return best
end


function Own.applyArea(goal, c)
	if Own.areaOn[goal] == c then return end
	Own.areaOn[goal] = c
	Own.areaEntries[goal] = nil
	Own.areaChanged()
end




Own.goalPlaces = setmetatable({}, { __mode = "k" })
function Own.areaKey(goal)
	local k = Own.goalPlaces[goal]
	if k then return k end
	if not guide then return nil end
	local mates = Own.areaMates(goal)
	if mates and mates[1] ~= goal then
		k = Own.areaKey(mates[1])
		Own.goalPlaces[goal] = k
		return k
	end
	for s, step in ipairs(guide.steps) do
		for g, gg in ipairs(step.goals or {}) do
			if gg == goal then
				k = guide.id .. "#" .. s .. "#" .. g
				Own.goalPlaces[goal] = k
				return k
			end
		end
	end
	return nil
end
function Own.areaPicked(goal)
	local k = Own.areaKey(goal)
	local all = k and ns.CharState().areaPicks
	return all and all[k] or nil
end
function Own.setAreaPick(goal, c)
	local k = Own.areaKey(goal)
	if not k then return end
	local st = ns.CharState()
	st.areaPicks = st.areaPicks or {}
	st.areaPicks[k] = c and { map = c.map, area = c.area, near = c.near or nil, x = c.x, y = c.y, f = c.f } or nil
end


function Own.sameArea(c, rec)
	if not (rec ~= nil and c.map == rec.map and c.area == rec.area and (c.near or nil) == (rec.near or nil)) then return false end
	if not rec.x or (c.x == rec.x and c.y == rec.y) then return true end
	local w = Own.areaWorld(c)
	local pc, px, py = Compat().MapToWorld(rec.map, rec.x, rec.y, rec.f)
	if not (w and pc == w.c) then return true end
	return select(4, Own.areaDistance(w, px, py)) or false
end





function Own.areaKeep(goal, list)
	local pick = Own.areaPicked(goal)
	if pick then
		for _, c in ipairs(list) do
			if Own.sameArea(c, pick) then return c, "pick" end
		end
		Own.setAreaPick(goal, nil)
	end
	local inside = Own.areaIn[goal]
	for _, c in ipairs(list) do
		if c == inside then return c, "here" end
	end
	local h = Own.areaHere(goal, list)
	if h then return h, "here" end
	return nil
end


function Own.areaHere(goal, list)
	local ok, pc, px, py = pcall(Compat().GetPlayerWorldPosition)
	if not (ok and pc) then return nil end
	for _, c in ipairs(list) do
		if Own.areaInside(goal, c, pc, px, py) then return c end
	end
	return nil
end


function Own.areaIdle(goal, c)
	local r = tonumber(c.respawn) or Own.AREA_RESPAWN[Own.gatherLine(goal) or 0] or 300
	return math.max(Own.AREA_IDLE_MIN, math.min(Own.AREA_IDLE_MAX, r * Own.AREA_IDLE))
end






function Own.areaEntry(goal, c)
	local C = Compat()
	local w = Own.areaWorld(c)
	local pc, px, py = C.GetPlayerWorldPosition()
	if not (w and pc) then return c.map, c.x, c.y, c.f end
	local inside = pc == w.c and Own.areaInside(goal, c, pc, px, py)
	local e = Own.areaEntries[goal]
	if e and e.c == c and e.pc == pc and e.inside == inside and ((inside and not c.stands) or (px - e.px) ^ 2 + (py - e.py) ^ 2 < Own.AREA_ENTRY_MOVE ^ 2) then return e.map, e.x, e.y, e.f end
	local map, x, y, f = c.map, c.x, c.y, c.f


	local stand = c.stands and Own.standFor(c, not inside)
	if stand then
		Own.areaEntries[goal] = { c = c, pc = pc, px = px, py = py, inside = inside, map = stand.map, x = stand.x, y = stand.y, f = stand.f }
		return stand.map, stand.x, stand.y, stand.f
	end
	if not inside then map, x, y, f = Own.areaWay(goal, c, pc, px, py) end
	Own.areaEntries[goal] = { c = c, pc = pc, px = px, py = py, inside = inside, map = map, x = x, y = y, f = f }
	return map, x, y, f
end








Own.AREA_WAYS = 3
function Own.areaWay(goal, c, pc, px, py)
	local C = Compat()
	local w = Own.areaWorld(c)
	if not (w and pc == w.c) then return c.map, c.x, c.y, c.f, ns.TravelCost(nil, c) end
	local best, cost
	local function try(wx, wy)
		local mx, my = C.WorldToMap(w.c, wx, wy, c.map)
		if not mx then return end
		local q = { map = c.map, x = mx, y = my }
		local s = ns.TravelCost(nil, q)
		if s and (not cost or s < cost) then best, cost = q, s end
	end
	local spots = Own.gatherLine(goal) ~= 356 and Own.areaClusters(goal, c) or nil
	if spots then

		local near = {}
		for i = 1, #spots, 2 do
			local d = (spots[i] - px) ^ 2 + (spots[i + 1] - py) ^ 2
			local k = #near + 1
			while k > 1 and near[k - 1].d > d do
				near[k] = near[k - 1]
				k = k - 1
			end
			near[k] = { d = d, x = spots[i], y = spots[i + 1] }
			near[Own.AREA_WAYS + 1] = nil
		end
		for _, q in ipairs(near) do try(q.x, q.y) end
	else
		local _, bx, by = Own.areaDistance(w, px, py)
		local dx, dy = w.mx - bx, w.my - by
		local l = (dx * dx + dy * dy) ^ 0.5
		if l > 0 then bx, by = bx + dx / l * math.min(Own.AREA_INSET, l), by + dy / l * math.min(Own.AREA_INSET, l) end
		try(bx, by)
	end
	local landings = ns.Nav and ns.Nav.AreaLandings and ns.Nav.AreaLandings(w)
	for _, p in ipairs(landings or {}) do try(p.wx, p.wy) end
	if not best then return c.map, c.x, c.y, c.f, ns.TravelCost(nil, c) end
	return best.map, best.x, best.y, nil, cost
end




function Own.areaName(c)
	local sub = Own.areaPlace(c) or ""
	if not c.near then return sub end
	local C = Compat()
	local zone = (C.GetMapName and C.GetMapName(c.map)) or ""
	if same(sub, zone) then return zone end
	return L["Near %s, %s"]:format(sub, zone)
end






Own.COMPASS = {
	function() return L["North %s"] end, function() return L["Northeast %s"] end, function() return L["East %s"] end,
	function() return L["Southeast %s"] end, function() return L["South %s"] end, function() return L["Southwest %s"] end,
	function() return L["West %s"] end, function() return L["Northwest %s"] end,
}
Own.areaDirs = setmetatable({}, { __mode = "k" })
function Own.areaCompass(goal, list)
	for _, c in ipairs(goal.candidates or {}) do Own.areaDirs[c] = nil end
	local groups, order = {}, {}
	for _, c in ipairs(list) do
		local k = c.map .. "|" .. tostring(c.area) .. "|" .. tostring(c.near)
		if not groups[k] then
			groups[k] = {}
			order[#order + 1] = k
		end
		local g = groups[k]
		g[#g + 1] = c
	end
	for _, k in ipairs(order) do
		local g = groups[k]
		if #g > 1 then
			local pts, n, sx, sy = {}, 0, 0, 0
			for i, c in ipairs(g) do
				local w = Own.areaWorld(c)
				pts[i] = w
				if w then n, sx, sy = n + 1, sx + w.mx, sy + w.my end
			end
			for i, c in ipairs(g) do
				local w = pts[i]

				local ox, oy
				if #g == 2 then
					local o = pts[3 - i]
					ox, oy = o and o.mx, o and o.my
				elseif n > 0 then
					ox, oy = sx / n, sy / n
				end
				if w and ox then
					local north, east = w.mx - ox, oy - w.my
					local sector = math.floor((math.deg(math.atan2(east, north)) + 22.5) % 360 / 45) + 1
					Own.areaDirs[c] = Own.COMPASS[sector]
				end
			end
		end
	end
end








function Own.areaTick(goal, pc, px, py)
	local c = chosen(goal)
	if not c then return false end
	local now, changed, again, state = GetTime(), false, false, true
	local inside = Own.areaInside(goal, c, pc, px, py)


	if not inside and not Own.areaPicked(goal) then
		local p = picks[goal]
		local h = p and Own.areaHere(goal, p.list)
		if h and h ~= c and Own.areaTried[goal] ~= h then
			Own.areaTried[goal] = h
			contextGen = contextGen + 1
			c = chosen(goal)
			inside = c == h
			changed, again, state = true, true, false
		elseif not h then
			Own.areaTried[goal] = nil
		end
	end
	if inside ~= (Own.areaIn[goal] == c) then
		Own.areaIn[goal] = inside and c or nil
		if inside then Own.areaEnter[goal] = now end
		changed, again = true, true
	end
	local need, last = Own.loopNeed(goal), Own.areaLastNeed[goal]
	Own.areaLastNeed[goal] = need
	if inside then
		if last and need < last then
			Own.areaGather[goal] = now
			if Own.areaOut[goal] == c then
				Own.areaOut[goal] = nil
				changed = true
			end
		end
		local since = math.max(Own.areaGather[goal] or 0, Own.areaEnter[goal] or 0)
		local checked = Own.areaChecked(goal, c, pc, px, py, now)
		local quiet = Own.areaSpawnsOf(goal, c) and Own.AREA_QUIET or Own.areaIdle(goal, c)
		if Own.areaOut[goal] ~= c and checked and now - since >= quiet then
			Own.areaOut[goal] = c
			changed = true
		end
	else
		local e = Own.areaEntries[goal]
		if e and (e.pc ~= pc or (px - e.px) ^ 2 + (py - e.py) ^ 2 >= Own.AREA_ENTRY_MOVE ^ 2) then again = true end
	end


	local lured = inside and Compat().MainHandEnchanted() == true or false
	if Own.areaLured[goal] ~= lured then
		Own.areaLured[goal] = lured
		changed = true
	end
	if changed then Own.areaChanged(state and "state" or nil) end
	return again or changed
end

Own.areaLured = setmetatable({}, { __mode = "k" })




function Own.lureShown(s)
	local step = guide and guide.steps[s]
	if not step then return false end
	local at = false
	for _, goal in ipairs(step.goals) do
		if Own.areaIn[goal] then
			at = true
			break
		end
	end
	return at and Compat().MainHandEnchanted() ~= true
end



function Spots.exact(goal)
	local spots = goal.spots
	if not spots then return false end
	local e = Spots.points[spots]
	if e == nil then
		e = spots[1] ~= nil
		for i = 1, #spots do
			if (spots[i].r or 0) ~= 0 then
				e = false
				break
			end
		end
		Spots.points[spots] = e
	end
	return e
end







function Spots.isLeft(goal, place, now)
	now = now or GetTime()
	local t = Spots.left[place]
	if not t or now - t > Spots.FORGET then return false end
	local w = Own.workedNear(goal, place, now, true)
	return not (w and w > t)
end




function Spots.busy(now)
	if UnitAffectingCombat and UnitAffectingCombat("player") then return true end
	return (now or GetTime()) - Spots.lastWork <= Spots.SETTLE
end





function Spots.noteWork(c, x, y, now)
	Spots.lastWork = now
	local list, oldest, oldT = Spots.work, nil, nil
	for i = 1, #list do
		local e = list[i]
		if e.c == c and (e.x - x) ^ 2 + (e.y - y) ^ 2 <= Spots.WORK_SAME * Spots.WORK_SAME then
			e.x, e.y, e.t = x, y, now
			return
		end
		if not oldT or e.t < oldT then oldest, oldT = e, e.t end
	end
	if #list < Spots.WORK_KEEP then
		list[#list + 1] = { c = c, x = x, y = y, t = now }
	else
		oldest.c, oldest.x, oldest.y, oldest.t = c, x, y, now
	end
end


function Spots.dist(goal, s, c, px, py)
	local w = Spots.world[s]
	if w == nil then
		local sc, wx, wy = Compat().MapToWorld(goal.map, s.x, s.y, goal.f)
		w = sc and { sc, wx, wy } or false
		Spots.world[s] = w
	end
	if not (w and w[1] == c) then return nil end
	return ((w[2] - px) ^ 2 + (w[3] - py) ^ 2) ^ 0.5
end


function Spots.edge(goal, s, c, px, py)
	local d = Spots.dist(goal, s, c, px, py)
	if not d then return nil end
	d = d - (s.r or 0)
	return d > 0 and d or 0
end





function Spots.cap(goal)
	local top = player and player.level and player.level + Spots.ABOVE
	if not top then return nil end
	local lvl, low, high = goal.lvl, false, false
	for _, s in ipairs(goal.spots) do
		if not s.alt then
			local l = s.lvl or lvl
			if l and l > top then high = true else low = true end
			if low and high then return top end
		end
	end
	return nil
end









function Spots.repick(goal, c, px, py, moveOn)
	local exact = Spots.exact(goal)
	local now, spread, reach = GetTime(), goal.spread or exact, goal.r or DEFAULT_RADIUS
	local spots = goal.spots
	local cur = Spots.chosen[goal]
	local manual = moveOn == true
	local cap = not manual and Spots.cap(goal)
	local lvl = goal.lvl
	if cur and not c and not moveOn then return false end
	if cur and not moveOn and Spots.busy(now) then return false end
	local curD = cur and c and Spots.edge(goal, cur, c, px, py)


	if cur and not curD and not moveOn then return false end
	if c and spread then
		for _, s in ipairs(spots) do
			local d = Spots.edge(goal, s, c, px, py)
			if d and d <= reach then Spots.seen[s] = now end
		end
	end
	if not moveOn and cur then
		if Spots.pinned[goal] == cur then
			if not (curD and curD <= reach) then return false end
			Spots.pinned[goal] = nil
		end
		if spread and not exact and curD and curD <= reach + Spots.LEAVE then return false end
	end


	local function fresh(s)
		if Spots.isLeft(goal, s, now) then return false end


		if not exact and Own.workedNear(goal, s, now) then
			local d = not moveOn and c and Spots.edge(goal, s, c, px, py)
			if not (d and d <= reach + Spots.SWITCH) then return false end
		end
		local t = (spread or moveOn) and Spots.seen[s]
		if not t or now - t > Spots.FORGET then return true end
		if moveOn or not c or exact then return false end
		local d = Spots.edge(goal, s, c, px, py)
		return d ~= nil and d <= reach
	end


	local at = 0
	for i, s in ipairs(spots) do
		if s == cur then at = i end
	end
	local best, bestKey, old, oldT
	for i, s in ipairs(spots) do
		if not (moveOn and s == cur) and (manual or not s.alt) and not (cap and (s.lvl or lvl or 0) > cap) then
			if fresh(s) then
				local d = c and Spots.edge(goal, s, c, px, py)
				local key = d or (1e9 + (i - at - 1) % #spots)
				if not bestKey or key < bestKey then best, bestKey = s, key end
			else
				local t = Spots.seen[s] or (not exact and Own.workedNear(goal, s, now)) or 0
				if not oldT or t < oldT then old, oldT = s, t end
			end
		end
	end





	local stale = best == nil
	best = best or old
	local new = cur
	if best and (moveOn or not cur or not fresh(cur) or not curD or (not stale and bestKey < curD - Spots.SWITCH) or (cap and (cur.lvl or lvl or 0) > cap)) then new = best end
	new = new or spots[1]
	if new == cur then return false end
	Spots.chosen[goal] = new
	return true
end


function Spots.get(goal)
	if not Spots.chosen[goal] then Spots.repick(goal, Compat().GetPlayerWorldPosition()) end
	return Spots.chosen[goal]
end


function Spots.index(goal)
	local s = Spots.get(goal)
	for i, t in ipairs(goal.spots) do
		if t == s then return i end
	end
end


function Spots.waypointGoal()
	if not (waypoint and guide and current and waypoint.stepIndex == current) then return nil end
	local goal = guide.steps[current].goals[waypoint.goalIndex]
	return goal and goal.spots and goal or nil
end










function Own.onePlace(goal)
	return (goal.npc or goal.object) and not (Own.FIELD[goal.t] or goal.t == "use" or goal.t == "level" or goal.grind or goal.spread) or false
end








Own.recipeBuy = setmetatable({}, { __mode = "k" })
function Own.recipeVendor(goal)
	if goal.t ~= "learn" or not goal.item or goal.map then return nil end
	local found = Own.recipeBuy[goal]
	if found == nil then
		if not guide then return nil end
		local mine = false
		for _, step in ipairs(guide.steps) do
			for _, g in ipairs(step.goals) do
				if g == goal then
					mine = true
				elseif not found and g.t == "buy" and g.item == goal.item and g.candidates then
					found = g
				end
			end
		end

		if not mine then return nil end
		found = found or false
		Own.recipeBuy[goal] = found
	end
	if not found or (Compat().GetItemCount(goal.item) or 0) > 0 then return nil end
	return found
end








local function posOf(goal)

	local held = (goal.t == "auction" or goal.gather) and Own.materialPlace(goal)
	if held then return held.map, held.x, held.y, held.f, nil, held.z end
	local shop = Own.recipeVendor(goal)
	if shop then return posOf(shop) end
	local c = chosen(goal)


	if c and c.poly then return Own.areaEntry(goal, c) end
	if c and not c.lap then return c.map, c.x, c.y, c.f, nil, c.z end
	if not c and goal.candidates and Own.isAreaGoal(goal) then return nil end
	local s = goal.spots and Spots.get(goal)
	if s and Own.onePlace(goal) then
		if #goal.spots == 1 and goal.x then return goal.map, goal.x, goal.y, goal.f, nil, goal.z end
		return goal.map, s.x, s.y, goal.f, nil, s.z or (s.x == goal.x and s.y == goal.y and goal.z) or nil
	end
	if s then return goal.map, s.x, s.y, goal.f, s.r, s.z or (s.x == goal.x and s.y == goal.y and goal.z) or nil end
	return goal.map, goal.x, goal.y, goal.f, nil, goal.z
end



local function isCandidate(goal, npc)
	for _, c in ipairs(goal.candidates) do
		if c.npc == npc then
			if type(c.classes) ~= "table" or not player then return true end
			for _, cls in ipairs(c.classes) do
				if cls == player.class then return true end
			end
		end
	end
	return false
end





function Engine.IsSethomeInnkeeper(goal, npc)
	if not (npc and type(goal) == "table" and goal.t == "sethome") then return false end
	if not goal.location then return goal.candidates ~= nil and isCandidate(goal, npc) end
	local nav = ns.Nav
	local inn = nav and nav.FindInn and nav.FindInn(goal.npc, goal.location)
	return npc == (inn and inn.npc or goal.npc)
end







local function latchable(goal)
	local t = goal.t
	return t == "goto" or t == "explore" or t == "die" or t == "sethome" or t == "hearth" or t == "fly" or t == "getfp" or t == "enter"
		or t == "buy" or t == "auction" or (t == "collect" and (not goal.quest or Own.bagCollect(goal))) or (t == "craft" and craftMode(goal) == "count")
		or (t == "train" and goal.class == true) or t == "money" or t == "destroy" or t == "wait" or t == "abandon"
		or t == "buff" or t == "equip" or t == "deposit"
end


local function checked(s, g)
	local m = ns.CharState().manual[guide.id]
	local mark = m and m[Own.key(s, g)]

	return mark == "tick" or (mark and guide.steps[s].goals[g].t ~= "task") or false
end


local function standingName(n)
	return ns.StandingName(n) or tostring(n)
end





local skillNames
local function skillName(goal)
	local C = Compat()
	local line = goal.skillLine or (goal.skill and C.SKILL_LINES and C.SKILL_LINES[goal.skill:lower()])
	local client = line and C.GetSkillLineName and C.GetSkillLineName(line)
	if client then return client end
	if goal.skill then return L[goal.skill] end
	if not skillNames then
		skillNames = {}
		for name, id in pairs(C.SKILL_LINES or {}) do
			skillNames[id] = name:gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)
		end
	end
	local name = goal.skillLine and skillNames[goal.skillLine]
	return name and L[name] or nil
end

local function skillRank(goal)
	local C = Compat()
	if not C.GetSkillRank then return nil end
	local rank = goal.skillLine and C.GetSkillRank(goal.skillLine)
	if not rank and goal.skill then rank = C.GetSkillRank(goal.skill) end
	return rank
end


local livePos = setmetatable({}, { __mode = "k" })
local function liveXY(goal)
	if not goal.f then return goal.x, goal.y end
	local p = livePos[goal]
	if p == nil then
		p = false
		local C = Compat()
		local c, wx, wy = C.MapToWorld(goal.map, goal.x, goal.y, goal.f)
		if c then
			local x, y = C.WorldToMap(c, wx, wy, goal.map)
			if x then p = { x, y } end
		end
		livePos[goal] = p
	end
	if not p then return nil end
	return p[1], p[2]
end





local goalDone












Own.OBJECTIVE_NAME = {
	kill = function(g, N) return N.Npc(g.npc) or g.target end,
	collect = function(g, N) return N.Item(g.item) or g.itemName end,
	interact = function(g, N) return N.Object(g.object) or g.objName end,
}
function Own.objectiveLine(goal, objs)
	local oi = goal.oi
	local nameOf = #objs > 1 and Own.OBJECTIVE_NAME[goal.t]
	local name = nameOf and nameOf(goal, ns.Names)
	if type(name) ~= "string" or name == "" then return oi end
	local label = Compat().ObjectiveLabel
	local best, bestScore
	for k = 1, #objs do
		local l = label(objs[k].text)
		local score
		if l == name then
			score = 0
		elseif l ~= "" and l:find(name, 1, true) then
			score = #l - #name
		end
		if score and (not bestScore or score < bestScore or (score == bestScore and k == oi)) then
			best, bestScore = k, score
		end
	end
	return best or oi
end






function Engine.ObjectiveLine(goal)
	if type(goal) ~= "table" or not goal.quest or not goal.oi then return goal and goal.oi end
	if Own.bagCollect(goal) then return nil end
	local objs = Compat().GetQuestObjectives(goal.quest)
	return objs and Own.objectiveLine(goal, objs) or goal.oi
end







function Own.bagCollect(goal)
	if goal.t ~= "collect" or not goal.quest or not goal.item then return false end
	local Q = ns.QuestDB
	return Q and Q.IsLoaded() and Q.UsesOnly(goal.quest, goal.item) or false
end



function Own.sharedCollect(goal)
	local shared = guide and layoutOf(guide).sharedItems
	local wants = shared and shared[Own.paymentItem(goal)]
	if not wants then return end
	local C, total = Compat(), 0
	if not C.IsOnQuest(goal.quest) or Own.questSkipped(goal.quest) then return end
	for q, g in pairs(wants) do
		if C.IsOnQuest(q) and not Own.questSkipped(q) and not Own.bagCollect(g) then
			total = total + (g.count or 1)
		end
	end
	if total > 0 then
		local count = C.GetItemCount(goal.item) or 0
		return count >= total, math.min(count, total), total
	end
end



local function objectiveState(goal)
	local q = goal.quest
	if questDone(q) then return true end
	local C = Compat()
	if not C.IsOnQuest(q) then return false end
	local cur, max, finished
	if goal.oi then
		local objs = C.GetQuestObjectives(q)



		if not objs then return false end
		local o = objs[Own.objectiveLine(goal, objs)]
		if o then cur, max, finished = o.numFulfilled, o.numRequired, o.finished end

		local part = goal.upto
		if part and cur and (not max or part < max) then
			if cur >= part or finished then return true, part, part end
			return false, cur, part
		end
	end
	if C.IsQuestReadyForTurnIn(q) then return true, cur, max end
	return finished and true or false, cur, max
end









function Own.talkCounts(goal)
	local q, oi = goal.quest, goal.oi
	if not (q and oi) then return true end
	local C = Compat()
	if not C.IsOnQuest(q) then return false end
	local objs = C.GetQuestObjectives(q)
	if not objs or objs[oi] then return false end
	for k = 1, oi - 1 do
		if not (objs[k] and objs[k].finished) then return false end
	end
	return true
end





function Own.completeState(q)
	local objs = Compat().GetQuestObjectives(q)
	if not objs then return nil end
	local cur, max = 0, 0
	for i = 1, #objs do
		local o = objs[i]
		max = max + o.numRequired
		cur = cur + math.min(o.numFulfilled, o.numRequired)
	end
	return cur, max
end











function Own.objectiveLines(goal, done)
	local C, out = Compat(), {}
	for _, o in ipairs(C.GetQuestObjectives(goal.quest) or NONE) do
		local text = C.ObjectiveLabel(o.text)
		if text ~= "" then out[#out + 1] = { text = text, cur = math.min(o.numFulfilled, o.numRequired), max = o.numRequired } end
	end
	if #out > 0 then return out end
	local translated = ns.Names.Localised()
	for _, o in ipairs(type(goal.objs) == "table" and goal.objs or NONE) do
		if type(o.text) == "string" and o.text ~= "" then
			local text = o.text
			if translated then
				text = Own.objectiveName(goal.quest, text)
				if not text then return nil end
			end
			local max = tonumber(o.count) or 1
			out[#out + 1] = { text = text, cur = done and max or 0, max = max }
		end
	end
	return #out > 0 and out or nil
end





Own.OBJECTIVE_NAMES = { kill = "Npc", item = "Item", object = "Object" }
function Own.objectiveName(q, text)
	local X = ns.Codex
	local rec = X and X.Quest and X.Quest(q)
	for _, o in ipairs(rec and rec.objectives or NONE) do
		if o.text == text then
			local kind = Own.OBJECTIVE_NAMES[o.type]
			return kind and o.id and ns.Names[kind](o.id) or nil
		end
	end
	return nil
end




function Own.useItemName(goal)
	local id = goal.startItem
	if not id then return nil end
	local C = Compat()
	if (C.GetItemCount(id) or 0) <= 0 or not C.ItemUsable(id) then return nil end
	return ns.Names.Item(id) or goal.startItemName
end

local function countState(goal)
	local need = Own.needOf(goal)
	local have = Compat().GetItemCount(goal.item)
	return have >= need, have < need and have or need, need
end














function Own.sectionOf(s)
	local step = guide and guide.steps[s]
	local n = step and step.section
	return n and guide.sections and guide.sections[n] or nil, n
end





function Own.sectionPassed(s)
	local sec = Own.sectionOf(s)
	if not sec then return false end
	local rank = skillRank(sec)
	if not rank or rank < sec.to then return false end
	for g, goal in ipairs(guide.steps[s].goals) do
		if goal.t == "train" and isProfessionTrain(goal) and goalApplies(goal) and not goalDone(s, g, goal) then return false end
		if goal.t == "skill" and goal.candidates and Own.areaMates(goal) then return false end
		if goal.t == "skill" and not (goal.skillLine and sec.skillLine and goal.skillLine == sec.skillLine or goal.skill == sec.skill) then
			return false
		end
	end
	return true
end



Own.sectionPlans = setmetatable({}, { __mode = "k" })
function Own.sectionPlan()
	local plan = Own.sectionPlans[guide]
	if plan then return plan end
	plan = { crafts = {}, goals = {}, memo = {} }
	for s, step in ipairs(guide.steps) do
		local n = step.section
		if n and guide.sections and guide.sections[n] then
			for _, goal in ipairs(step.goals) do
				if goal.t == "craft" then
					plan.crafts[n] = plan.crafts[n] or {}
					local list = plan.crafts[n]
					list[#list + 1] = { s = s, goal = goal }
				elseif (goal.t == "collect" or goal.t == "buy" or goal.t == "auction") and goal.item and not goal.quest and (goal.count or 1) > 1 then
					plan.goals[goal] = n
				end
			end
		end
	end
	Own.sectionPlans[guide] = plan
	return plan
end




function Own.craftsFrom(goal, start, k)
	local y, grey = goal.yellow, goal.grey
	if not (goal.untilSkill and y and grey and grey > y) then return 0 end
	local n = 0
	for x = math.max(start, k), goal.untilSkill - 1 do
		local p = x < y and 1 or (grey - x) / (grey - y)
		if p > 0 then n = n + 1 / p end
	end
	return n
end





function Own.sectionDemand(n, k, untilOnly)
	local plan = Own.sectionPlan()

	if plan.memoGen ~= generation then
		plan.memo = {}
		plan.memoGen = generation
	end
	local key = (untilOnly and "u" or "") .. n .. ":" .. k
	local memo = plan.memo[key]
	if memo then return memo end
	local d, start = {}, guide.sections[n].from
	local counted = {}
	for _, c in ipairs(plan.crafts[n] or {}) do
		local goal = c.goal
		if stepApplies(guide.steps[c.s]) and goalApplies(goal) then
			if goal.untilSkill then
				local crafts = Own.craftsFrom(goal, start, k)
				for _, r in ipairs(goal.reagents or {}) do d[r.item] = (d[r.item] or 0) + crafts * (r.count or 1) end
				start = math.max(start, goal.untilSkill)
			elseif goal.count and goal.item then
				counted[#counted + 1] = goal
			end
		end
	end
	if not untilOnly then
		local now, full = Own.sectionDemand(n, k, true), Own.sectionDemand(n, guide.sections[n].from, true)
		for _, goal in ipairs(counted) do
			local share = 1
			if (full[goal.item] or 0) > 0 then share = math.min(1, (now[goal.item] or 0) / full[goal.item]) end
			for _, r in ipairs(goal.reagents or {}) do d[r.item] = (d[r.item] or 0) + goal.count * (r.count or 1) * share end
		end
	end
	plan.memo[key] = d
	return d
end




function Own.needOf(goal)
	local count = goal.count or 1
	if not guide or not guide.sections or (goal.t ~= "collect" and goal.t ~= "buy" and goal.t ~= "auction") then return count end
	if not player then refreshPlayer() end
	local n = Own.sectionPlan().goals[goal]
	local sec = n and guide.sections[n]
	local rank = sec and skillRank(sec)
	if not rank or rank <= sec.from then return count end
	local k = math.min(rank, sec.to)
	local used = (Own.sectionDemand(n, sec.from)[goal.item] or 0) - (Own.sectionDemand(n, k)[goal.item] or 0)
	return math.max(0, count - math.ceil(used - 0.001))
end











Own.wayCache = setmetatable({}, { __mode = "k" })


function Own.materialWay(goal)
	local M = ns.Materials
	if not (M and guide and goal.item and (goal.t == "auction" or goal.gather)) then return nil end
	local c = Own.wayCache[guide]
	if not c or c.gen ~= generation then
		c = { gen = generation }
		Own.wayCache[guide] = c
	end
	local w = c[goal.item]
	if not w then
		if not player then refreshPlayer() end

		local item = goal.item
		local way, why = M.Way(guide, item, player, Engine.FarmMinutes and function() return Engine.FarmMinutes(item) end)
		w = { way = way, why = why }
		c[goal.item] = w
	end
	return w.way, w.why
end

function Own.materialApplies(goal)
	local way = Own.materialWay(goal)
	return way == nil or way == (goal.t == "auction" and "buy" or "gather")
end







Own.matPlaces = setmetatable({}, { __mode = "k" })
function Own.materialPlace(goal)
	local M = ns.Materials
	if not (M and goal.item) then return nil end
	local p = Own.matPlaces[goal]
	if p and p.gen == generation then return p.place or nil end
	local kind
	local need, bags = Own.needOf(goal), Compat().GetItemCount(goal.item)
	if bags < need then
		local bank, mail, coming = M.Stored(goal.item)
		if bags + bank + mail + coming >= need then kind = (mail + coming > 0 and "mailbox") or (bank > 0 and "bank") or nil end
	end
	local place = false
	if kind and p and p.kind == kind and p.ctx == contextGen then
		place = p.place
	elseif kind then
		local found = M.Nearest(kind)
		if found and found.map and found.x and found.y then
			place = { map = found.map, x = found.x, y = found.y, f = found.f, z = found.z, name = found.name, where = kind == "mailbox" and "mail" or "bank",
				npc = kind == "bank" and found.id or nil, object = kind == "mailbox" and found.id or nil }
		end
	end
	Own.matPlaces[goal] = { gen = generation, ctx = contextGen, kind = kind, place = place }
	return place or nil
end







function Own.materialView(goal, status)
	local M = ns.Materials
	if not (M and goal.item and (goal.t == "auction" or goal.gather)) or status == "na" or status == "done" then return nil end
	local way, why = Own.materialWay(goal)
	local need = Own.needOf(goal)
	local total, parts = M.Have(goal.item)
	local v = { way = way, reason = why, need = need, bags = parts.bags, bank = parts.bank, mail = parts.mail + parts.coming,
		alts = parts.alts, altsCounted = parts.altsCounted, toGet = math.max(0, need - total) }
	if goal.t == "auction" and v.toGet > 0 then
		local price, info = M.Price(goal.item, v.toGet)
		if price then
			v.price, v.each, v.age, v.source = price, info.each, info.age, info.source
			if info.short then v.listed = v.toGet - info.short end
		end
	end
	return v
end


function Own.materialSig(goal)
	local v = Own.materialView(goal, "active")
	if not v then return "-" end
	local m = Own.materialPlace(goal)
	return table.concat({ v.way or "", v.bank, v.mail, v.toGet, #v.alts, v.price or "", m and m.where or "" }, ":")
end




function Own.materialWhy(step, goals)
	local why
	for _, gv in ipairs(goals) do
		local goal = step.goals[gv.index]
		if gv.status ~= "na" or not goal or Own.materialApplies(goal) then return nil end
		if not why then
			local _, reason = Own.materialWay(goal)
			local w = type(goal.gather) == "table" and goal.gather or nil
			if goal.t == "auction" then
				why = reason == "selfFound" and L["No Auction House for self-found characters"] or L["Gathering this yourself"]
			elseif reason == "skill" and w and w.rank then
				why = L["Bought at the Auction House: needs %s skill %d"]:format(skillName(w), w.rank)
			elseif reason == "low" and w and w.min then
				why = L["Bought at the Auction House: it drops from level %d"]:format(w.min)
			elseif reason == "past" then
				why = L["Bought at the Auction House: you're past its levels"]
			else
				why = L["Buying it at the Auction House"]
			end
		end
	end
	return why
end


function Engine.RefreshMaterials()
	Own.wayCache = setmetatable({}, { __mode = "k" })
	Own.matPlaces = setmetatable({}, { __mode = "k" })

	for _, p in pairs(Own.sectionPlans) do
		p.memo = {}
		p.memoGen = nil
	end
	Engine.RequestUpdate()
end






function Engine.MaterialRows()
	local M = ns.Materials
	local out = {}
	if not (M and guide and guide.sections) then return out end
	if not player then refreshPlayer() end
	local bySec = {}
	for s, step in ipairs(guide.steps) do
		local sec, n = Own.sectionOf(s)
		if sec and stepApplies(step) and not Own.sectionPassed(s) then
			for _, goal in ipairs(step.goals) do
				local item = goal.item
				if item and (goal.t == "auction" or goal.gather) and Guides.Matches(goal.only, player) then
					local e = bySec[n]
					if not e then
						e = { n = n, title = ("%s %d-%d"):format(skillName(sec) or sec.skill or "", sec.from, sec.to), from = sec.from, to = sec.to,
							rank = skillRank(sec) or 0, items = {}, at = {} }
						bySec[n] = e
						out[#out + 1] = e
					end
					local row = e.at[item]
					if not row then
						row = { item = item, name = goal.itemName or Compat().GetItemName(item) or ("#" .. item), need = 0 }
						e.at[item] = row
						e.items[#e.items + 1] = row
						row.way, row.reason = Own.materialWay(goal)
					end
					if goal.t == "auction" then
						row.buy, row.need = true, Own.needOf(goal)
					elseif not row.buy then
						row.need = math.max(row.need, Own.needOf(goal))
					end
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.n < b.n end)
	local held = {}
	for _, e in ipairs(out) do
		e.at = nil
		for _, row in ipairs(e.items) do
			local item = row.item
			if held[item] == nil then held[item] = (M.Have(item)) end
			local take = math.min(held[item], row.need)
			held[item] = held[item] - take
			row.held, row.toGet = take, row.need - take
			if row.way == "buy" and row.toGet > 0 then row.price, row.info = M.Price(item, row.toGet) end
		end
	end
	return out
end








function Engine.GetSection(i)
	local sec, n = Own.sectionOf(i)
	if not sec then return nil end
	local rank = skillRank(sec) or 0
	local state = "ahead"
	local same = function(o) return (o.skillLine or o.skill) == (sec.skillLine or sec.skill) end
	if rank >= sec.to then
		state = "done"
	else
		state = "current"


		local start, last = n, sec
		for m = n - 1, 1, -1 do
			local o = guide.sections[m]
			if same(o) then
				if o.to > last.from then break end
				start, last = m, o
			end
		end
		local wayFrom = guide.sections[start].from
		for m = 1, n - 1 do
			local o = guide.sections[m]
			local sibling = m < start and o.from >= wayFrom
			if same(o) and rank < o.to and not sibling then state = "ahead" end
		end
	end
	local name = skillName(sec) or sec.skill or ""
	return {
		index = n, title = ("%s %d-%d"):format(name, sec.from, sec.to), skill = sec.skill, skillLine = sec.skillLine,
		from = sec.from, to = sec.to, rank = rank, state = state,
	}
end


local function skillState(goal, target)
	local rank = skillRank(goal) or 0
	return rank >= target, rank < target and rank or target, target, skillName(goal), "skill"
end

local function repState(goal)
	local fn = Compat().GetFactionStanding
	if not fn then return false end
	local standing, value, barMin, barMax = fn(goal.faction)
	if not standing then return false end
	local done = Own.standingAtLeast(goal.faction, goal.standing, goal.points)

	if goal.points and standing == goal.standing then
		local cur = (value or barMin or 0) - (barMin or 0)
		return done, cur < goal.points and cur or goal.points, goal.points, standingName(standing), "rep"
	end
	if barMax and barMin and barMax > barMin then
		return done, (value or barMin) - barMin, barMax - barMin, standingName(standing), "rep"
	end
	return done
end

local function achieveState(goal)
	local fn = Compat().GetAchievement
	local a = fn and fn(goal.achievement)
	if not a then return false end
	local list = a.criteria or {}
	if goal.criteria then
		local c = list[goal.criteria]
		if not c then return a.completed end
		return a.completed or c.completed, c.cur, c.max, nil, "count"
	end
	if #list == 1 then return a.completed, list[1].cur, list[1].max, nil, "count" end
	if #list == 0 then return a.completed end
	local n = 0
	for i = 1, #list do
		if list[i].completed then n = n + 1 end
	end
	return a.completed, n, #list, nil, "count"
end

local function exploredAt(goal)
	local fn = Compat().IsAreaExploredAt
	if not fn then return false end
	local x, y = liveXY(goal)
	return x and fn(goal.map, x, y) or false
end







function Own.starterTaken(s, g, goal)
	if (goal.count or 1) ~= 1 then return false end
	local goals = guide.steps[s].goals
	for j = g + 1, #goals do
		local a = goals[j]
		if a.item == goal.item then
			if a.t == "collect" and not a.quest then return false end
			if a.t == "accept" and not a.npc and not a.object and goalApplies(a) then
				local C = Compat()
				return C.IsOnQuest(a.quest) or questDone(a.quest) or false
			end
		end
	end
	return false
end







function Own.abandonedByGuide(q, s)
	local list = layoutOf(guide).abandons[q]
	if not list then return false end
	local m = ns.CharState().manual[guide.id]
	for _, a in ipairs(list) do
		if a.s >= s then
			if m and m[a.key] == true then return true end
			if computed and a.s <= computed and not Compat().IsOnQuest(q) then return true end
		end
	end
	return false
end






function Own.lostHeld(q, s)
	local all = ns.CharState().lostQuests
	local mine = all and guide and all[guide.id]
	local upTo = mine and mine[q]
	return upTo ~= nil and s < upTo
end











function Own.lostGoal(goal)
	local q = goal.quest
	if not q or goal.t == "accept" then return false end
	if Own.failedQuest(q) then return true end
	return Own.lostHere(q)
end


function Own.lostHere(q)
	local all = ns.CharState().lostQuests
	local mine = all and guide and all[guide.id]
	return mine ~= nil and mine[q] ~= nil
end




Own.wasFailed = {}
function Own.failedQuest(q)
	if not Compat().IsQuestFailed(q) then return false end
	Own.wasFailed[q] = true
	return true
end





function Own.laterQuestDone(s, g, all)
	local goals = guide.steps[s].goals
	local any = false
	for j = g + 1, #goals do
		local later = goals[j]
		local lt = later.t

		local quest = later.quest and (lt == "accept" or lt == "turnin" or lt == "complete" or lt == "kill"
			or lt == "collect" or lt == "interact" or lt == "use" or lt == "talk")
		if quest and not later.optional and goalApplies(later) then
			local done = goalDone(s, j, later)
			if done and not all then return true end
			if all and not done then return false end
			any = true
		end
	end
	return all and any or false
end






function Own.questXp(q)
	if type(GetQuestLogRewardXP) == "function" then
		local ok, n = pcall(GetQuestLogRewardXP, q)
		if ok and type(n) == "number" and n > 0 then return n end
	end
	local Cx, Lv = ns.Codex, ns.Levels
	local rec = Cx and Cx.IsLoaded and Cx.IsLoaded() and Cx.Quest and Cx.Quest(q)
	if type(rec) == "table" and type(rec.xp) == "number" and rec.xp > 0 then
		local share = Lv and Lv.Share and Lv.Share(player.level or 1, Lv.QuestLevel(q, guide)) or 1
		return math.floor(rec.xp * share)
	end
	return nil
end









Own.coverOf = setmetatable({}, { __mode = "k" })


Own.coverValues = { __mode = "v" }
Own.readyNow = { gen = -1, set = {} }
function Own.levelCover(s, goal)
	local c = Own.coverOf[goal]
	if c and c.gen == generation and c.guide == guide then return c.xp, c.covered end
	local C, r = Compat(), Own.readyNow
	if r.gen ~= generation then
		local set = {}
		for _, q in ipairs(C.GetLogQuests()) do
			if C.IsQuestReadyForTurnIn(q) then set[q] = true end
		end
		r.gen, r.set = generation, set
	end
	local ready = r.set
	local xp, seen = 0, {}
	if next(ready) ~= nil then
		local steps, lvl = guide.steps, player.level or 1
		for i = s + 1, #steps do
			local step = steps[i]
			if stepApplies(step) and not isSkipped(i) then
				local stop = false
				for j, other in ipairs(step.goals) do
					local t, q = other.t, other.quest
					if (t == "level" or t == "accept" or (t == "turnin" and q and ready[q] and not seen[q])) and goalApplies(other) and not Own.goalSkipped(i, j) then
						if t == "level" or (t == "accept" and (tonumber(other.minLevel) or 0) > lvl) then
							stop = true
						elseif t == "turnin" and not goalDone(i, j, other) then
							seen[q] = true
							xp = xp + (Own.questXp(q) or 0)
						end
					end
				end
				if stop then break end
			end
		end
	end
	local left = Own.xpLeft(goal)
	local covered = left ~= nil and xp > 0 and xp >= left
	if not c then
		c = setmetatable({}, Own.coverValues)
		Own.coverOf[goal] = c
	end
	c.gen, c.guide, c.xp, c.covered = generation, guide, xp, covered
	return xp, covered
end











Own.USE_HOLD = 300
Own.useHeld = {}
function Own.useFeed(s, g)
	local goals = guide.steps[s].goals
	local goal = goals[g]
	if not goal or goal.t ~= "use" or goal.quest or goal.optional or not goal.item then return nil end
	for j = g + 1, #goals do
		local later = goals[j]
		if later.quest and not later.optional and goalApplies(later) then
			if not (later.oi and (later.t == "talk" or later.t == "kill" or later.t == "interact")) then return nil end
			local done, _, max = goalDone(s, j, later)
			if done or (max or 0) <= 1 then return nil end
			return j, later
		end
	end
	return nil
end
function Own.useHolds(s, g)
	local key = guide.id .. ":" .. s .. ":" .. g
	local h = Own.useHeld[key]
	if not h then return false end
	local j, feed = Own.useFeed(s, g)
	local cur
	if j then
		local _, c = goalDone(s, j, feed)
		cur = c
	end
	if not cur or cur > h.n or GetTime() - h.at > Own.USE_HOLD then
		Own.useHeld[key] = nil
		return false
	end
	return true
end









function Own.usedLaterDone(s, g, goal)
	local goals = guide.steps[s].goals
	local item = goal.spentBy or goal.item
	for j = g + 1, #goals do
		local later = goals[j]
		if later.t == "use" and later.item == item and goalApplies(later) then
			return goalDone(s, j, later) and true or false
		end
	end
	return false
end










function Own.usedQuestDone(s, g, goal)
	local Q = ns.QuestDB
	if not (goal.item and Q and Q.IsLoaded()) then return false end
	local C = Compat()
	local goals = guide.steps[s].goals
	for j = g + 1, #goals do
		local later = goals[j]
		local q = later.quest
		if q and later.t ~= "accept" and goalApplies(later) and Q.UsesOnly(q, goal.item) then
			if questDone(q) or C.IsQuestReadyForTurnIn(q) then return true end
			if (later.t == "complete" or later.t == "turnin") and goalDone(s, j, later) then return true end
		end
	end
	return false
end











Own.handInsFor = setmetatable({}, { __mode = "k" })
function Own.handInsOf(s, g, goal)
	if goal.t ~= "collect" or goal.quest or not goal.item or (goal.count or 1) ~= 1 then return nil end
	local hit = Own.handInsFor[goal]
	if hit ~= nil then return hit or nil end
	local Q = ns.QuestDB
	if not (Q and Q.IsLoaded()) then return nil end
	hit = false
	for t = s, #guide.steps do
		local goals = guide.steps[t].goals
		for j = t == s and g + 1 or 1, #goals do
			local later = goals[j]
			local q = later.quest
			if later.t == "turnin" and q and not later.direct and not later.repeatable and Q.Asks(q, goal.item) then
				hit = hit or {}
				local seen = false
				for _, h in ipairs(hit) do
					if h == q then seen = true end
				end
				if not seen then hit[#hit + 1] = q end
			end
		end
	end
	Own.handInsFor[goal] = hit
	return hit or nil
end











function Own.refetch(s, g, goal)
	if goal.t == "collect" and not goal.quest and goal.spentBy then return true end
	if goal.t ~= "collect" or goal.quest or not goal.item or (goal.count or 1) > 1 then return false end
	local goals = guide.steps[s].goals
	for j = g + 1, #goals do
		local later = goals[j]
		if later.t == "use" and later.item == goal.item then
			if not (later.quest and later.oi) then return false end
			local done, _, max = goalDone(s, j, later)
			return not done and (max or 0) > 1
		end
	end
	return false
end

















goalDone = function(s, g, goal)
	local memo = Own.doneMemo
	if not memo or Own.eitherIn[s] then return Own.goalDoneLive(s, g, goal) end
	local row = memo[s]
	if not row then
		row = {}
		memo[s] = row
	end
	local r = row[g]
	if r and r.goal == goal then return r[1], r[2], r[3], r[4], r[5] end
	local a, b, c, d, e = Own.goalDoneLive(s, g, goal)
	row[g] = { a, b, c, d, e, goal = goal }
	return a, b, c, d, e
end
function Own.goalDoneLive(s, g, goal)
	local t = goal.t
	local C = Compat()

	if goal.either and Own.eitherDone(s, g) then return true end



	if t == "turnin" and goal.currentLog then return not C.IsOnQuest(goal.quest) end
	if t ~= "accept" and checked(s, g) then return true end
	local now = Own.passedNow[guide.id]
	if now and now[Own.key(s, g)] then return true end

	if goal.quest and t ~= "turnin" and t ~= "abandon" and Own.roundHanded(s, goal.quest) then return true end
	if t == "accept" then
		return C.IsOnQuest(goal.quest) or questDone(goal.quest) or Own.abandonedByGuide(goal.quest, s) or Own.lostHeld(goal.quest, s)
	elseif t == "turnin" then








		if goal.direct then return (C.IsQuestCompleted(goal.quest) or Own.laterQuestDone(s, g)) and true or false end
		if goal.repeatable then return C.IsQuestCompleted(goal.quest) and true or false end
		return questDone(goal.quest) and true or false
	elseif t == "complete" then
		if questDone(goal.quest) or C.IsQuestReadyForTurnIn(goal.quest) then return true end
		local cur, max = Own.completeState(goal.quest)
		return false, cur, max
	elseif t == "kill" or t == "interact" or t == "use" then
		if goal.quest then return objectiveState(goal) end
		local result = guide.steps[s].goals[g + 1]
		if t == "use" and result and result.t == "collect" and not result.quest and goalApplies(result) then
			local done = goalDone(s, g + 1, result)
			return done
		end


		if t == "use" and Own.useHolds(s, g) then return true end



		return Own.laterQuestDone(s, g)
	elseif t == "collect" then
		if goal.quest then
			if not (Own.bagCollect(goal) and C.IsOnQuest(goal.quest)) then
				local done, cur, max = Own.sharedCollect(goal)
				if done ~= nil then return done, cur, max, nil, "shared" end
				return objectiveState(goal)
			end
			if C.IsQuestReadyForTurnIn(goal.quest) then return true end
			return countState(goal)
		end
		if Own.starterTaken(s, g, goal) then return true end
		if Own.usedLaterDone(s, g, goal) or Own.usedQuestDone(s, g, goal) then return true end
		for _, q in ipairs(Own.handInsOf(s, g, goal) or NONE) do
			if questDone(q) then return true end
		end
		return countState(goal)
	elseif t == "buy" or t == "auction" then
		return countState(goal)
	elseif t == "goto" then
		if arrived[goal] then return true end




		local goals = guide.steps[s].goals
		local leads = true
		for j = g + 1, #goals do
			local later = goals[j]
			if later.t == "goto" then
				if (arrived[later] or checked(s, j)) and goalApplies(later) then return true end
			elseif later.t ~= "note" and goalApplies(later) then
				if goalDone(s, j, later) then return true end
				leads = false
			end
		end




		return leads and Own.nextStepDone(s) or false
	elseif t == "train" and isProfessionTrain(goal) then


		local fn = C.GetSkillRank
		local _, maxRank = fn(goal.skillLine or goal.skill)
		if not maxRank and goal.skillLine and goal.skill then _, maxRank = fn(goal.skill) end
		return (maxRank or 0) >= rankCap(goal)
	elseif t == "train" and goal.class and Own.nothingToTrain() then
		return true
	elseif t == "talk" and goal.quest then



		return objectiveState(goal)
	elseif t == "talk" or t == "train" or t == "vendor" then

		return false
	elseif t == "task" then

		return false
	elseif t == "wait" then

		local secs = tonumber(goal.seconds) or 0
		local at = Own.waitStart[goal]
		if not at then return false, secs, secs, nil, "wait" end
		local left = secs - (GetTime() - at)
		if left <= 0 then return true end
		return false, math.ceil(left), secs, nil, "wait"
	elseif t == "abandon" then
		return not C.IsOnQuest(goal.quest)
	elseif t == "destroy" then
		return (C.GetItemCount(goal.item) or 0) == 0
	elseif t == "deposit" then

		local bags = C.GetItemCount(goal.item) or 0
		if not goal.count then return bags == 0 end
		local banked = (C.GetItemCount(goal.item, true) or 0) - bags
		return banked >= goal.count, banked < goal.count and banked or goal.count, goal.count
	elseif t == "equip" then

		if isManual(goal) then return false end
		local worn = C.IsItemEquipped(goal.item)
		if worn == nil then return false end
		return worn ~= (goal.off == true)
	elseif t == "money" then
		return C.GetMoney() >= (goal.money or 0)
	elseif t == "sethome" then

		if not goal.location then return false end






		local nav = ns.Nav
		local want = nav and nav.FindInn and nav.FindInn(goal.npc, goal.location)
		if want and nav.BoundInn and nav.BoundInn() == want then return true end
		local loc, areaName = C.GetBindLocation(), C.GetAreaName
		if areaName and (same(loc, areaName(want and want.area)) or same(loc, areaName(goal.area))) then return true end
		return same(loc, goal.location)
	elseif t == "enter" then


		return inPlace(goal) and not C.IsOnTaxi()
	elseif t == "hearth" or t == "fly" then



		if (inPlace(goal) and (t == "fly" or not C.IsOnTaxi())) or (t == "fly" and Own.landingReached(goal)) then return true end



		local goals = guide.steps[s].goals
		for j = g + 1, #goals do
			local later = goals[j]
			if goalApplies(later) then
				local lt = later.t
				if lt == "hearth" or lt == "fly" then
					if inPlace(later) or checked(s, j) then return true end
				elseif lt == "goto" then
					if arrived[later] or checked(s, j) then return true end
				elseif lt ~= "note" and goalDone(s, j, later) then
					return true
				end
			end
		end
		return false
	elseif t == "getfp" then
		return Own.fpKnown(goal)
	elseif t == "level" then
		if Own.levelReached(goal.level, goal.frac) then return true end


		if s >= 1 then
			local _, covered = Own.levelCover(s, goal)
			if covered then return true end




			if Own.laterQuestDone(s, g, true) then return true end
		end
		return false
	elseif t == "skill" then
		if isManual(goal) then return false end
		return skillState(goal, goal.level)
	elseif t == "cast" then
		return false
	elseif t == "buff" then

		if isManual(goal) then return false end
		local has = C.PlayerHasAura(goal.spell)
		if has == nil then return false end
		return has ~= (goal.off == true)
	elseif t == "learn" then
		if isManual(goal) then return false end
		return C.IsSpellKnown(goal.spell)
	elseif t == "spec" then

		return Own.specHolds(goal.spell, goal.specs)
	elseif t == "craft" then
		local mode = craftMode(goal)
		if mode == "skill" then return skillState(goal, goal.untilSkill) end
		if mode == "count" then return countState(goal) end
		return false
	elseif t == "rep" then
		if isManual(goal) then return false end
		return repState(goal)
	elseif t == "explore" then
		return arrived[goal] or exploredAt(goal)
	elseif t == "die" then
		return arrived[goal] and true or false
	elseif t == "achieve" then
		if isManual(goal) then return false end
		return achieveState(goal)
	end
	return false
end

local function blocks(goal)
	return goal.t ~= "note" and not goal.optional
end






function Own.eitherDone(s, g)
	if Own.eitherIn[s] then return false end
	local goals = guide.steps[s].goals
	for j = 1, #goals do
		local other = goals[j]
		if j ~= g and other.either and goalApplies(other) and Own.ownDone(s, j, other) then return true end
	end
	return false
end





Own.eitherIn = {}
function Own.ownDone(s, g, goal)
	if not goal.either then return goalDone(s, g, goal) end
	local was = Own.eitherIn[s]
	Own.eitherIn[s] = true
	local ok, done, cur, max, label, kind = pcall(goalDone, s, g, goal)
	Own.eitherIn[s] = was
	if not ok then error(done, 0) end
	return done, cur, max, label, kind
end








function Own.sideVendor(s, goal)
	if goal.t ~= "vendor" then return false end
	for _, other in ipairs(guide.steps[s].goals) do
		if other.t ~= "vendor" and blocks(other) and goalApplies(other) then return true end
	end
	return false
end




function Own.holds(s, goal)
	return blocks(goal) and not Own.sideVendor(s, goal) and not Own.carryPassed(s, goal)
end







function Own.carryPassed(s, goal)
	if goal.t ~= "accept" or not guide.steps[s].feeder then return false end
	local t = Own.waitList()
	local w = t and t[goal.quest]
	return w ~= nil and w.passed == guide.id
end


function Own.goalsDone(s)
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if Own.holds(s, goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(s, g, goal) then return false end
	end
	return true
end




local function stepDoneLive(s)









	if guide.steps[s].along or guide.steps[s].via or Own.hearthOnly(guide.steps[s]) or Own.sectionPassed(s) then return true end

	if Own.groupPending(guide.steps[s]) or Own.dungeonPending(guide.steps[s]) then return false end
	return Own.goalsDone(s) or Own.flightPassed(s) or Own.stopEmpty(s) or Own.alreadyAcross(s) or Own.keepPassed(s)
end
local function stepDone(s)
	local m = Own.passMemo
	if not m then return stepDoneLive(s) end
	local r = m.done[s]
	if r == nil then
		r = stepDoneLive(s) and true or false
		m.done[s] = r
	end
	return r
end





Own.asking = {}


function Own.labelDone(label)
	local s = guide and Own.marksOf().labels[label]
	if not s or isSkipped(s) or Own.asking[s] then return false end
	if guide.steps[s].via then return stepApplies(guide.steps[s]) and computed ~= nil and computed > s end
	Own.asking[s] = true
	local ok = stepApplies(guide.steps[s]) and Own.goalsDone(s)
	Own.asking[s] = nil
	return ok
end




local function isBagCount(goal)
	return goal.t == "buy" or goal.t == "auction" or (goal.t == "collect" and (not goal.quest or Own.bagCollect(goal)))
		or (goal.t == "craft" and craftMode(goal) == "count") or goal.t == "money"
		or goal.t == "abandon" or goal.t == "destroy" or goal.t == "deposit"
end


local QUEST_VERBS = { accept = true, turnin = true, complete = true }
local function isQuestGoal(goal)
	return goal.quest and (QUEST_VERBS[goal.t] or goal.t == "kill" or goal.t == "collect"
		or goal.t == "interact" or goal.t == "use" or goal.t == "talk")
end









function Own.nextStepDone(s)
	local steps = guide.steps
	local sk = skippedFor(guide.id)
	for n = s + 1, #steps do
		local step = steps[n]
		if stepApplies(step) then
			if step.only or (sk and sk[n]) then return false end
			for g, goal in ipairs(step.goals) do
				if not goal.only and blocks(goal) and isQuestGoal(goal) and goalApplies(goal) and goalDone(n, g, goal) then
					return stepDone(n)
				end
			end
			return false
		end
	end
	return false
end





Own.movedInSets = {}
function Own.movedIn(id)
	local set = Own.movedInSets[id]
	if set then return set end
	set = {}
	local list = ns.LegacyMovedIn and ns.LegacyMovedIn[id]
	for q in ((type(list) == "string" and list or "") .. ","):gmatch("(%d+),") do set[tonumber(q)] = true end
	Own.movedInSets[id] = set
	return set
end















local function anchorStep(added, fromTab)
	local steps = guide.steps












	local offered = {}
	for s, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			if goal.t == "accept" and goal.quest and not offered[goal.quest] then offered[goal.quest] = s end
		end
	end
	local moved = not fromTab and Own.movedIn(guide.id) or NONE
	local function progress(s)
		local step = steps[s]
		if step.only then return false end
		for g, goal in ipairs(step.goals) do
			if not goal.only and not goal.optional and isQuestGoal(goal) and goalApplies(goal)
				and (goal.direct or (goal.quest and offered[goal.quest] and offered[goal.quest] <= s and not moved[goal.quest]))
				and not (added and Own.goalMoved(added, s, goal)) then
				local done, cur = Own.ownDone(s, g, goal)
				if done or (goal.oi and (cur or 0) > 0) then return true end
			end
		end
		return false
	end
	for _, s in ipairs(fromTab and Own.savedOrder() or NONE) do
		if progress(s) then return s end
	end
	for s = #steps, 1, -1 do
		if progress(s) then return s end
	end
	return 0
end




Own.reworkedOrder = {}
function Own.savedOrder()
	local o = Own.reworkedOrder[guide.id]
	if not o then return {} end
	local m
	if o.guide ~= guide then m = Own.matchSteps(Own.stepKeys(o.guide), Own.stepKeys(guide)) end
	local out = {}
	for i = #o.at, 1, -1 do
		local j = o.at[i]
		if m then j = m[j] end
		if j then out[#out + 1] = j end
	end
	return out
end




















Own.DETOUR_SEC = 60


local function worldPoint(goal)
	local map, x, y, f = posOf(goal)
	if not (map and x and y) then return nil end
	return Compat().MapToWorld(map, x, y, f)
end









function Own.detours(cand, ahead)
	local C = Compat()
	local accepts = layoutOf(guide).accepts
	local route, own = {}, {}
	for s, step in ipairs(guide.steps) do
		if stepApplies(step) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				local mine = q and cand[q]
				local use = Guides.Matches(goal.only, player)
				if use and mine then
					use = not (goal.t == "accept" and C.IsOnQuest(q))
				elseif use then
					local a = q and accepts[q] and accepts[q][1]
					if q then
						use = (ahead(s) or isQuestGoal(goal)) and not questDone(q) and not (a and greyNeed(a.goal) == false)
					else
						use = ahead(s)
					end
				end
				local c, x, y = nil, nil, nil
				if use then c, x, y = worldPoint(goal) end
				if c then
					local list
					if mine then
						list = own[q] or {}
						own[q] = list
					else
						list = route
					end
					list[#list + 1] = { c, x, y }
				end
			end
		end
	end
	local secs = {}
	for q, places in pairs(own) do
		local sum = 0
		for _, p in ipairs(places) do
			local best = math.huge
			for _, r in ipairs(route) do
				if r[1] == p[1] then
					local d = (r[2] - p[2]) ^ 2 + (r[3] - p[3]) ^ 2
					if d < best then best = d end
				end
			end
			sum = sum + 2 * math.sqrt(best) * Own.HERE_WINDING / Own.HERE_SPEED
		end
		secs[q] = sum
	end
	return secs
end




local function awayOf(cand, ahead)
	local secs, away = Own.detours(cand, ahead), {}
	for q in pairs(cand) do
		if not (secs[q] and secs[q] <= Own.DETOUR_SEC) then away[q] = true end
	end
	return away, secs
end








local function settle(cand, ahead, worthOf)
	local pres = Own.chainOf(guide).pres
	local away, secs
	for _ = 1, 4 do
		away, secs = awayOf(cand, ahead)
		local needs, more = Own.needsFrom(pres, worthOf(away)), false
		for q in pairs(needs) do
			if cand[q] then
				cand[q], more = nil, true
			end
		end
		if not more or not next(cand) then break end
	end
	return away, secs
end

function Own.catchUp(anchor, level)
	local _, top = Guides.Levels(guide, player and player.faction)
	if top and level >= top + 2 then return Own.catchUpPast(level) end
	local out, why = {}, {}
	if anchor <= 1 then return out, why end
	local C = Compat()
	local steps = guide.steps

	local cand, list = {}, {}
	for s = 1, anchor - 1 do
		if stepApplies(steps[s]) then
			for _, goal in ipairs(steps[s].goals) do
				local q = goal.quest
				if (goal.t == "accept" or goal.direct) and q and not cand[q] and not goal.optional and Guides.Matches(goal.only, player)
					and not questDone(q) and Own.payShare(goal.qlvl, level) < 1 then
					local onQuest = C.IsOnQuest(q)
					if (onQuest and not C.IsQuestReadyForTurnIn(q)) or (not onQuest and not Own.greyOut(goal.qlvl, level)) then
						cand[q] = true
						list[#list + 1] = goal
					end
				end
			end
		end
	end
	if not next(cand) then return out, why end
	local stepOf = layoutOf(guide).stepOf
	local chain = Own.chainOf(guide)
	local away, secs = settle(cand, function(s) return s >= anchor end, function(away)
		local worth = {}
		for _, goal in ipairs(chain.accepts) do
			local s = stepOf[goal]
			if not Own.greyOut(goal.qlvl, level) and not (s and s < anchor and away[goal.quest]) then worth[#worth + 1] = goal end
		end
		return worth
	end)
	for _, goal in ipairs(list) do
		local q = goal.quest
		if cand[q] and away[q] then
			out[q] = C.IsOnQuest(q) and "log" or true
			why[q] = { share = Own.payShare(goal.qlvl, level), secs = secs[q] }
		end
	end
	return out, why
end










Own.CHAIN_WORTH = 3
function Own.catchUpPast(level)
	local C = Compat()
	local chain = Own.chainOf(guide)
	local cache = chainNeedsCache[guide.steps]
	local key = "past:" .. level
	local counts = cache[key]
	if not counts then

		counts = {}
		local targets = {}
		for _, goal in ipairs(chain.accepts) do
			if goal.qlvl and Own.payShare(goal.qlvl, level) >= 1 and not targets[goal.quest] then
				targets[goal.quest] = true
				local seen, queue, head = { [goal.quest] = true }, { goal.quest }, 1
				while queue[head] do
					local q = queue[head]
					head = head + 1
					for _, list in ipairs(chain.pres[q] or NONE) do
						for _, p in ipairs(list) do
							if not seen[p] then
								seen[p] = true
								counts[p] = (counts[p] or 0) + 1
								queue[#queue + 1] = p
							end
						end
					end
				end
			end
		end
		cache[key] = counts
	end
	local cand, list = {}, {}
	for _, step in ipairs(guide.steps) do
		if stepApplies(step) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if (goal.t == "accept" or goal.direct) and q and not cand[q] and goal.qlvl and Own.payShare(goal.qlvl, level) < 1 and not goal.optional
					and Guides.Matches(goal.only, player) and not questDone(q)
					and (counts[q] or 0) < Own.CHAIN_WORTH
					and not (C.IsOnQuest(q) and C.IsQuestReadyForTurnIn(q)) then
					cand[q] = true
					list[#list + 1] = goal
				end
			end
		end
	end
	local out, why = {}, {}
	if not next(cand) then return out, why end
	local stepOf = layoutOf(guide).stepOf
	local away, secs = settle(cand, function() return false end, function(away)
		local worth = {}
		for _, goal in ipairs(chain.accepts) do
			if stepOf[goal] and (Own.payShare(goal.qlvl, level) >= 1 or (cand[goal.quest] and not away[goal.quest])) then worth[#worth + 1] = goal end
		end
		return worth
	end)
	for _, goal in ipairs(list) do
		local q = goal.quest
		if cand[q] and away[q] then

			out[q] = C.IsOnQuest(q) and "log" or true
			why[q] = { share = Own.payShare(goal.qlvl, level), secs = secs[q] }
		end
	end
	return out, why
end







function Own.levelHoldNow()
	local steps, sk = guide.steps, skippedFor(guide.id)
	for s = 1, #steps do
		if stepApplies(steps[s]) and not (sk and sk[s]) then
			for g, goal in ipairs(steps[s].goals) do
				if (goal.t == "accept" or goal.direct) and blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal) then
					local u = unavailableFor(goal)
					if u and u.reason == "level" then return s end
				end
			end
		end
	end
	return nil
end



function Own.levelHold()
	if Own.comingSeen then return Own.levelHoldNow() end
	Own.comingSeen = {}
	local ok, hold = pcall(Own.levelHoldNow)
	Own.comingSeen = nil
	if not ok then error(hold, 0) end
	return hold
end


function Own.dungeonStep(step)
	for _, p in ipairs(step.when or NONE) do
		if p.k == "dungeon" and not p.neg then return true end
	end
	return false
end






function Own.holdsBefore(s)
	if not (Own.everyStep(guide) or Own.dungeonStep(guide.steps[s])) then return nil end
	local hold = Own.levelHold()
	return hold and hold < s and hold or nil
end






function Own.waitsOnLevel(s)
	if Own.levelHold() ~= s or not stepDone(s) then return false end
	local steps, sk = guide.steps, skippedFor(guide.id)
	for k = 1, #steps do
		if k ~= s and stepApplies(steps[k]) and not (sk and sk[k]) and not stepDone(k) then
			return k > s and (Own.everyStep(guide) or Own.dungeonStep(steps[k]))
		end
	end
	return Own.everyStep(guide)
end




























local function place()
	local steps, C = guide.steps, Compat()
	local level = player.level or 1
	local sk = skippedFor(guide.id)
	local catchUp = ns.Get("behavior.skipGrey") and not Own.everyStep(guide)
	Own.leftOut[guide.id], Own.leftOutWhy[guide.id] = nil, nil
	local addedAll = ns.CharState().added
	local added = type(addedAll) == "table" and addedAll[guide.id] or nil
	local fromTab = logReady and Own.logPlaced[guide.id]
	local anchor = anchorStep(added, fromTab)
	if fromTab then
		Own.logPlaced[guide.id], Own.reworkedOrder[guide.id] = nil, nil
		added = Own.noteMovedBehind(anchor) or added
	end
	if catchUp then Own.leftOut[guide.id], Own.leftOutWhy[guide.id] = Own.catchUp(anchor, level) end
	Own.passedNow[guide.id], Own.passedWhole[guide.id] = nil, nil
	local function open(s, g, goal)
		return blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(s, g, goal)
	end
	local function gated(goal)
		if goal.t ~= "accept" then return nil end
		local lvl = tonumber(goal.minLevel)
		if lvl and level < lvl then return "level" end
		if missingPre(goal) then return "pre" end
		return nil
	end
	local out = Own.leftOut[guide.id]

	local start, later, anyOut = nil, Own.levelHold() ~= nil, nil
	for s = 1, #steps do
		for _, goal in ipairs(steps[s].goals) do
			if (goal.t == "accept" or goal.direct) and goal.quest and ((out and out[goal.quest]) or greyNeed(goal) == false) then anyOut = true end
		end
		if stepApplies(steps[s]) and not (sk and sk[s]) and not stepDone(s) then
			local started, doable = false, false
			for g, goal in ipairs(steps[s].goals) do
				if open(s, g, goal) then
					if goal.t == "accept" then


						doable = doable or (not gated(goal) and not (added and Own.goalAdded(added, s, goal)))



						later = later or gated(goal) == "level"
					elseif isQuestGoal(goal) and C.IsOnQuest(goal.quest) then
						started = true
					end
				end
			end
			if not start and (started or doable) then start = s end
		end
	end
	local limit = start or anchor






	local _, top = Guides.Levels(guide, player and player.faction)
	local past = anyOut or (top ~= nil and level >= top)
	local whole = catchUp and not start and not later and logReady and past
	local through = whole and autoChain and Own.opened[guide.id]
	local allDone = whole and Own.allQuestsDone(guide)
	if whole then
		limit = #steps + 1
		Own.passedWhole[guide.id] = true
		if through then Own.placedThrough[guide.id] = true end
	end


	local lastOut = 0
	for s = 1, limit - 1 do
		for _, goal in ipairs(steps[s].goals) do
			if (goal.t == "accept" or goal.direct) and goal.quest and ((out and out[goal.quest]) or greyNeed(goal) == false) then lastOut = s end
		end
	end
	local here = false
	if start and anchor < start then
		local HERE = 150
		local c, px, py = C.GetPlayerWorldPosition()
		for g, goal in ipairs(steps[start].goals) do
			local map, x, y, f = posOf(goal)
			if c and map and x and y and open(start, g, goal) then
				local gc, gx, gy = C.MapToWorld(map, x, y, f)
				if gc == c and (gx - px) ^ 2 + (gy - py) ^ 2 <= HERE * HERE then
					here = true
					break
				end
			end
		end
	end
	local function travel(t) return t == "goto" or t == "fly" or t == "hearth" or t == "explore" or t == "die" end








	local function leadsToDone(s)
		for t = s + 1, #steps do



			if stepApplies(steps[t]) and not (sk and sk[t]) and not Own.groupPending(steps[t]) and not Own.dungeonPending(steps[t]) then
				for g, goal in ipairs(steps[t].goals) do
					local q = goal.quest
					if added and Own.goalAdded(added, t, goal) then goal = nil end

					if goal and blocks(goal) and isQuestGoal(goal) and q and out and out[q] then return true end
					if goal and blocks(goal) and isQuestGoal(goal) and goalApplies(goal) then
						if (goal.t == "accept" or goal.direct) and greyNeed(goal) == false then return true end
						if not gated(goal) and not unavailableFor(goal) then




							if goalDone(t, g, goal) then return true end
							return q ~= nil and (questDone(q) or (goal.t ~= "turnin" and C.IsOnQuest(q))) or false
						end
					end
				end
			end
		end
		return true
	end
	for s = 1, limit - 1 do
		if stepApplies(steps[s]) and not (sk and sk[s]) and not stepDone(s) then
			local goals, passes = steps[s].goals, true




			local behind = (s < anchor and leadsToDone(s)) or allDone
			local now = not behind and through
			for g, goal in ipairs(goals) do
				local t = goal.t
				local soft = (t ~= "task" and isManual(goal)) or latchable(goal) or isBagCount(goal)

				if open(s, g, goal) and not gated(goal)
					and not (soft and (behind or now or ((s < lastOut or whole) and travel(t))))
					and not (here and travel(t)) and not (added and Own.goalAdded(added, s, goal)) then
					passes = false
					break
				end
			end
			if passes then
				local m = manualFor(guide.id, true)
				for g, goal in ipairs(goals) do
					if open(s, g, goal) and not (added and Own.goalAdded(added, s, goal)) then
						local why = gated(goal)
						if why then
							unavailable[goal.quest] = { reason = why, accept = goal }
						elseif now and not travel(goal.t) then
							local n = Own.passedNow[guide.id] or {}
							Own.passedNow[guide.id] = n
							n[Own.key(s, g)] = true
						else
							m[s .. ":" .. g] = true
						end
					end
				end
			end
		end
	end

	Own.safely("pass", guide.id, Own.passAdded)
end










function Own.jump(s)
	local step = guide.steps[s]
	if not (step.skipto and logReady) then return false end
	local kept = ns.CharState().when[guide.id]
	if kept and kept[s] then return false end
	for _, k in ipairs(step.skipto) do
		local to = Own.marksOf().labels[k.to]
		if to and to > s and not Own.jumpEntered(s, k.to) and Own.predicateHolds(k.when) then
			local sk = skippedFor(guide.id, true)
			for t = s, to - 1 do
				if not sk[t] then sk[t] = "jump" end
			end
			return true
		end
	end
	return false
end











function Own.jumpEntered(s, to)
	local sk = skippedFor(guide.id)
	for t = 1, s do
		local step = guide.steps[t]
		local same = false
		for _, k in ipairs(step.skipto or NONE) do
			if k.to == to then same = true end
		end
		if same and stepApplies(step) and not (sk and sk[t]) then

			if t < s and not step.via and stepDone(t) then return true end
			for g, goal in ipairs(step.goals) do
				if isQuestGoal(goal) and not goal.optional and goalApplies(goal) and goalDone(t, g, goal) then return true end
			end
		end
	end
	return false
end




function Own.keep(s)
	local step = guide.steps[s]
	if not (step and (step.when or step.skipto)) then return end
	local held = ns.CharState().when
	held[guide.id] = held[guide.id] or {}
	held[guide.id][s] = true

	local all = ns.CharState().skipStored
	local mine = type(all) == "table" and all[guide.id]
	for _, rec in pairs(type(mine) == "table" and mine or NONE) do
		if type(rec.steps) == "table" then rec.steps[s] = nil end
	end
end







local function computeCurrent()
	if placing then place() end
	local steps = guide.steps
	local sk = skippedFor(guide.id)
	for s = 1, #steps do

		if steps[s].via then
			if steps[s].skipto and stepApplies(steps[s]) and not (sk and sk[s]) and Own.jump(s) then sk = skippedFor(guide.id) end

		elseif stepApplies(steps[s]) and not (sk and sk[s]) and (not stepDone(s) or (s == computed and Own.partyHold(s))) then
			local hold = Own.holdsBefore(s)
			if hold then
				return hold
			elseif Own.jump(s) then
				sk = skippedFor(guide.id)
			elseif not Own.flightJudged(s) then
				return s
			end
		end
	end


	return Own.everyStep(guide) and Own.levelHold() or nil
end






function Own.noteWaits(s)
	if not logReady or isSkipped(s) then return end
	for g, goal in ipairs(guide.steps[s].goals) do
		if goal.t == "accept" and blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal) then
			local u = unavailableFor(goal)
			if u and u.reason == "level" then
				Own.noteWait(goal, tonumber(goal.minLevel))
				local t = guide.steps[s].feeder and Own.waitList()
				if t and t[goal.quest] then t[goal.quest].passed = guide.id end
			end
		end
	end
end












function Own.settlePending(was, now)
	local p = Own.pendingOf[guide]
	if not (p and next(p) and was) or placing then return false end
	local state = ns.CharState()
	local held, sk = state.when[guide.id], state.skipped[guide.id]
	local stored = false
	for s in pairs(p) do
		local step = guide.steps[s]
		if not step or (held and held[s]) or (sk and sk[s]) then
			p[s] = nil
		elseif s < was and (not now or s <= now) and Own.whenFails(step) == nil then
			p[s] = nil
			local field = stepDone(s) and "when" or "skipped"
			state[field][guide.id] = state[field][guide.id] or {}
			state[field][guide.id][s] = true
			held, sk = state.when[guide.id], state.skipped[guide.id]
			if field == "skipped" then
				Own.markPassed(guide.id, s, true)
				Own.noteBehind(s, was)
				Own.noteOpened(s)
				Own.waitsOf(step)
				stored = true
			end
		end
	end
	return stored
end








function Own.noteOpened(s)
	local step = guide.steps[s]
	local skill = false
	for _, p in ipairs(step.when or NONE) do
		if p.k == "skill" and not p.neg then skill = true end
	end
	if not skill then return end
	local st = ns.CharState()
	for _, goal in ipairs(step.goals) do
		if goal.t == "accept" and goal.quest and Guides.Matches(goal.only, player) then
			if type(st.opened) ~= "table" then st.opened = {} end
			st.opened[guide.id] = st.opened[guide.id] or {}
			st.opened[guide.id][goal.quest] = true
			Own.hereDirty = true
		end
	end
end





function Own.noteBehind(s, live)
	local C, steps, st = Compat(), guide.steps, ns.CharState()
	for _, goal in ipairs(steps[s].goals) do
		local q = goal.quest
		if q and goal.t ~= "accept" and goal.t ~= "turnin" and goal.map and C.IsOnQuest(q) and Guides.Matches(goal.only, player) then
			local ahead = false
			for j = live, #steps do
				if j ~= s and stepApplies(steps[j]) and not isSkipped(j) then
					for _, o in ipairs(steps[j].goals) do
						if o.quest == q and o.t ~= "accept" and o.t ~= "turnin" then
							ahead = true
							break
						end
					end
				end
				if ahead then break end
			end
			if not ahead then
				if type(st.behind) ~= "table" then st.behind = {} end
				st.behind[guide.id] = st.behind[guide.id] or {}
				st.behind[guide.id][q] = true
			end
		end
	end
end



function Own.endPending()
	local p = Own.pendingOf[guide]
	if not p then return end
	for s in pairs(p) do Own.latchWhen(s, true) end
	Own.pendingOf[guide] = nil
end











local function latchPassed(from, to)
	local steps = guide.steps
	local stored = false
	for s = from, to do
		local step = steps[s]
		stored = Own.latchWhen(s) or stored
		if stepApplies(step) then
			Own.noteWaits(s)
			local flown = not Own.goalsDone(s) and (Own.flightPassed(s) or Own.alreadyAcross(s))
			for g, goal in ipairs(step.goals) do
				if latchable(goal) and goalApplies(goal) and not checked(s, g)
					and (Own.ownDone(s, g, goal) or (flown and (goal.t == "goto" or goal.t == "fly"))) then
					manualFor(guide.id, true)[s .. ":" .. g] = true
				end
			end
		end
	end
	return stored
end










local function latchInStep(s, live)
	local step = guide.steps[s]
	if not stepApplies(step) then return end
	for g, goal in ipairs(step.goals) do
		local t = goal.t




		if ((isBagCount(goal) and (live or (t ~= "abandon" and t ~= "deposit"))) or (live and (t == "fly" or t == "hearth" or t == "enter" or t == "wait" or t == "buff" or t == "equip"))) and goalApplies(goal) and not checked(s, g) and not Own.refetch(s, g, goal) and Own.ownDone(s, g, goal) then
			manualFor(guide.id, true)[s .. ":" .. g] = true
		end
	end
end


local function clearInStep(s)
	local m = manualFor(guide.id)
	if not m then return end
	for g, goal in ipairs(guide.steps[s].goals) do
		local key = s .. ":" .. g
		if isBagCount(goal) and m[key] == true then m[key] = nil end
	end
end


local function nextOpen(from, limit)
	local steps = guide.steps
	for s = from + 1, (limit or #steps + 1) - 1 do
		if stepApplies(steps[s]) and not isSkipped(s) and not stepDone(s) then return s end
	end
	return nil
end

local function nextApplicable(from)
	local steps = guide.steps
	for s = from + 1, #steps do
		if stepApplies(steps[s]) then return s end
	end
	return nil
end

local function goalStatus(s, g, goal, stepIsCurrent)
	if not goalApplies(goal) then return "na" end

	if goal.lure and not Own.lureShown(s) then return "na" end
	local done, cur, max, label, kind = goalDone(s, g, goal)
	if done then return "done", cur, max, label, kind end
	if unavailableFor(goal) or Own.goalSkipped(s, g) or Own.lostGoal(goal) then return "skipped", cur, max, label, kind end
	return stepIsCurrent and "active" or "pending", cur, max, label, kind
end







Own.WHO_VERBS = {
	accept = true, turnin = true, talk = true, train = true, vendor = true, sethome = true,
	getfp = true, learn = true, buy = true, auction = true, interact = true, spec = true,
}






function Own.whoOf(goal)

	local held = (goal.t == "auction" or goal.gather) and Own.materialPlace(goal)
	if held then
		if held.npc then return "npc", held.npc, ns.Names.Npc(held.npc) or held.name end
		return "object", held.object, held.name
	end
	if Own.WHO_VERBS[goal.t] then
		local npc, name = npcOf(goal)
		if npc then return "npc", npc, name end
		if goal.object and not (goal.t == "interact" and goal.quest) then
			return "object", goal.object, ns.Names.Object(goal.object) or goal.objName
		end
	end
	return "here"
end


local function stillBlocks(s, g, goal)
	return blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not Own.lostGoal(goal) and not goalDone(s, g, goal)
end





local function stepGroups(s)

	local step = guide.steps[s]
	if not step then return {}, nil, {} end
	local goals = step.goals
	local groups, groupOf = {}, {}
	local cur, held
	local function add(grp, g)
		grp.goals[#grp.goals + 1] = g
		groupOf[g] = grp.index
	end
	for g = 1, #goals do
		local goal = goals[g]
		if not goalApplies(goal) then
			if cur then
				add(cur, g)
			else
				held = held or {}
				held[#held + 1] = g
			end
		else
			local kind, id, name = Own.whoOf(goal)
			if not cur or cur.kind ~= kind or cur.id ~= id then
				cur = { index = #groups + 1, kind = kind, id = id, name = name, goals = {} }
				groups[cur.index] = cur
				if held then
					for _, h in ipairs(held) do add(cur, h) end
					held = nil
				end
			elseif not cur.name and name then
				cur.name = name
			end
			add(cur, g)
		end
	end
	if held then
		cur = { index = 1, kind = "here", goals = {} }
		groups[1] = cur
		for _, h in ipairs(held) do add(cur, h) end
	end
	local focus
	for _, grp in ipairs(groups) do


		local pending, held = 0, 0
		for _, g in ipairs(grp.goals) do
			local goal = goals[g]
			if stillBlocks(s, g, goal) then
				pending = pending + 1
				if goal.t == "turnin" and Own.tickedOpen(goal.quest) then held = held + 1 end
			end
			if not grp.map and goalApplies(goal) then
				local map, x, y, f, _, z = posOf(goal)
				if map and x and y then grp.map, grp.x, grp.y, grp.f, grp.z = map, x, y, f, z end
			end
		end
		grp.pending, grp.done = pending, pending == 0
		if not focus and pending > held then focus = grp.index end
	end




	if focus then
		local lacking
		for _, g in ipairs(groups[focus].goals) do
			if stillBlocks(s, g, goals[g]) then
				lacking = Own.startLacking(goals[g])
				break
			end
		end
		for i = 1, lacking and focus - 1 or 0 do
			for _, g in ipairs(groups[i].goals) do
				local goal = goals[g]
				if goal.optional and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then
					focus = i
					break
				end
			end
			if focus == i then break end
		end
	end
	return groups, focus, groupOf
end





local guideTitles = setmetatable({}, { __mode = "k" })

local function titleMap()
	local map = guideTitles[guide]
	if not map then
		map = {}
		for _, step in ipairs(guide.steps) do
			for _, gl in ipairs(step.goals) do
				if gl.quest and gl.title and not map[gl.quest] then map[gl.quest] = gl.title end
			end
		end
		guideTitles[guide] = map
	end
	return map
end




local function questTitle(goal)
	local q = goal.quest
	if not q then return nil end
	local t = ns.Names.Quest(q) or goal.title or Compat().GetQuestTitle(q)
	if t then return t end
	return titleMap()[q] or (L["Quest"] .. " " .. q)
end


local function titleOfQuest(q, hint)
	return ns.Names.Quest(q) or (hint and hint[q]) or titleMap()[q] or Compat().GetQuestTitle(q) or (L["Quest"] .. " " .. q)
end


local function unavailableText(u)
	if u.reason == "skipped" then return L["You skipped this quest"] end
	local a = u.accept

	local parent = tonumber(a.parent)
	if u.reason == "closed" and u.by == parent then return L["Only before %s is handed in"]:format(ns.Quoted(titleOfQuest(parent, a.preTitles))) end
	if u.reason == "closed" then return L["No longer offered: you took %s"]:format(ns.Quoted(titleOfQuest(u.by, a.preTitles))) end
	if u.reason == "level" then return L["Requires level %d"]:format(tonumber(a.minLevel) or 0) end
	if u.reason == "pre" and u.pre and u.pre == parent then return L["Only with %s in your quest log"]:format(ns.Quoted(titleOfQuest(parent, a.preTitles))) end
	if u.reason == "pre" then
		local pre = u.pre or missingPre(a)

		if pre and Compat().IsOnQuest(pre) and not Own.questSkipped(pre) then
			local title, who = ns.Quoted(titleOfQuest(pre, a.preTitles)), Own.enderName(pre)
			return who and L["Hand in %s to %s first"]:format(title, who) or L["Hand in %s first"]:format(title)
		end
		if pre then return L["Requires %s first"]:format(ns.Quoted(titleOfQuest(pre, a.preTitles))) end
	end
	local N = ns.Names
	local giver = N.Npc(a.npc) or a.npcName or N.Object(a.object) or a.objName or L["the quest giver"]

	if u.reason == "leadin" then return L["Not offered by %s: you can take %s without it"]:format(giver, ns.Quoted(titleOfQuest(u.by, a.preTitles))) end
	return L["Not offered by %s"]:format(giver)
end



function Own.enderName(p)
	local e = Own.endersOf(p)
	if not e then return nil end
	local N, X = ns.Names, ns.Codex
	local npc, obj = e.npc and e.npc[1], e.object and e.object[1]
	if npc then return N.Npc(npc) or (X.Npc and X.Npc(npc) or NONE).name end
	return obj and (N.Object(obj) or (X.Object and X.Object(obj) or NONE).name) or nil
end



function Own.skippedWithTitle(u)
	local pre = u.pre or missingPre(u.accept)
	local root = pre and guide and Own.skipRoot(pre)
	return root and titleOfQuest(root, u.accept.preTitles) or nil
end


function Own.namesakeInLog(q, title)
	local C, l = Compat(), layoutOf(guide)
	for _, by in ipairs({ l.accepts, l.turnins }) do
		for other in pairs(by) do
			if other ~= q and C.IsOnQuest(other) and titleOfQuest(other) == title then return true end
		end
	end
	return false
end









function Own.acceptNotice(s, g, goal, status)
	if goal.t ~= "accept" or not goal.quest or (status ~= "active" and status ~= "pending") then return nil end
	if checked(s, g) then
		local title = questTitle(goal) or titleOfQuest(goal.quest)
		if Own.namesakeInLog(goal.quest, title) then return L["This %s isn't in your quest log yet: the one you have is another quest of that name"]:format(ns.Quoted(title)) end
		return L["%s isn't in your quest log"]:format(ns.Quoted(title))
	end
	local nl = Own.notListed[goal.quest]
	if nl then
		local N = ns.Names
		local who = N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName or L["the quest giver"]
		if nl.chat then return L["Not in %s's quest list: try a chat option, or report it with /nolvusquests if none offers it"]:format(who) end
		return L["Not offered by %s? Report it with /nolvusquests"]:format(who)
	end
	return nil
end












function Engine.AcceptGate(s, g)
	local step = guide and type(s) == "number" and guide.steps[s]
	local goal = step and type(g) == "number" and step.goals[g]
	if not (goal and goal.t == "accept" and goal.quest) then return nil end
	if not player then refreshPlayer() end
	local Q = ns.QuestDB
	local loaded = Q and Q.IsLoaded and Q.IsLoaded() or false
	local rec = loaded and Q.GetQuest(goal.quest) or nil
	local level = tonumber(goal.minLevel) or (rec and tonumber(rec.minLevel)) or nil
	if level and level <= 1 then level = nil end
	local pre, preAll = goal.pre, goal.preAll
	if pre == nil and preAll == nil and rec then pre, preAll = rec.pre, rec.preAll end
	local needs = {}
	local C = Compat()
	if not (C.IsOnQuest(goal.quest) or questDone(goal.quest)) then
		local hint = goal.preTitles
		local function title(q)
			return ns.Names.Quest(q) or (hint and hint[q]) or (loaded and Q.GetQuestTitle(q)) or titleOfQuest(q)
		end
		for _, q in ipairs(type(preAll) == "table" and preAll or NONE) do
			if not questDone(q) then needs[#needs + 1] = title(q) end
		end
		if type(pre) == "table" and #pre > 0 then
			local any = false
			for _, q in ipairs(pre) do
				if questDone(q) then
					any = true
					break
				end
			end
			if not any then
				local text
				for _, q in ipairs(pre) do text = text and L["%s or %s"]:format(text, title(q)) or title(q) end
				needs[#needs + 1] = text
			end
		end
		local parent = tonumber(goal.parent)
		if parent and not C.IsOnQuest(parent) and not questDone(parent) then needs[#needs + 1] = L["%s in your quest log"]:format(title(parent)) end
	end
	if not level and #needs == 0 then return nil end
	return { level = level, short = level ~= nil and (player.level or 1) < level, needs = needs }
end


local function fmt(pattern, value)
	if not value then return nil end
	return pattern:format(value)
end







function Own.onThroughZone(s, goal)
	local text = goal.text
	if not (s and guide and text and not goal.area) then return nil end
	local C = Compat()
	if C.GetMapName(goal.map) ~= text or C.GetZoneText() ~= text then return nil end
	local steps = guide.steps
	for _, other in ipairs(steps[s].goals) do
		if other.t ~= "goto" and other.t ~= "note" then return nil end
	end
	for n = s + 1, #steps do
		local step = steps[n]
		if not step.along and not step.via and stepApplies(step) and not isSkipped(n) and step.title and step.title ~= text then
			return text, step.title
		end
	end
	return nil
end



function Own.namesake(title, who)
	return type(title) == "string" and type(who) == "string" and title:lower() == who:lower()
end






function Own.logLineText(goal)
	local C = Compat()
	local objs = goal.quest and goal.oi and C.GetQuestObjectives(goal.quest)
	local o = objs and objs[Own.objectiveLine(goal, objs)]
	local text = o and C.ObjectiveLabel(o.text)
	if text and text ~= "" then return text end
	if ns.Names.Localised() then return nil end
	return goal.target or goal.npcName
end






local function describe(goal, s)
	local t = goal.t
	local C = Compat()
	local N = ns.Names

	local place = C.GetAreaName and C.GetAreaName(goal.area) or nil

	local held = (t == "auction" or goal.gather) and Own.materialPlace(goal)
	if held then return L["Take"], N.Item(goal.item) or goal.itemName, "item", held.where == "mail" and L["from your mail"] or L["from your bank"] end



	if goal.logLine then
		local text = Own.logLineText(goal)
		if not text then return L["Complete"], questTitle(goal), "quest", nil end
		return "", text, "text", goal.quest and fmt(L["for %s"], ns.Quoted(questTitle(goal))) or nil
	end
	if t == "accept" then


		local title = questTitle(goal)
		local who = N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName or N.Item(goal.item) or goal.itemName
		local detail = not Own.namesake(title, who) and fmt(L["from %s"], who) or nil
		local lvl = tonumber(goal.minLevel)
		if lvl and player and (player.level or 1) < lvl then
			detail = detail and L["%s, from level %d"]:format(detail, lvl) or L["From level %d"]:format(lvl)
		end
		return L["Accept"], title, "quest", detail
	elseif t == "turnin" then
		local title = questTitle(goal)
		local who = N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName


		return goal.direct and L["Hand in"] or L["Turn in"], title, "quest", not Own.namesake(title, who) and fmt(L["at %s"], who) or nil
	elseif t == "complete" then
		return L["Complete"], questTitle(goal), "quest", nil
	elseif t == "abandon" then
		return L["Abandon"], questTitle(goal), "quest", nil
	elseif t == "wait" then
		return L["Wait"], goal.text or L["%d seconds"]:format(tonumber(goal.seconds) or 0), "text", nil
	elseif t == "destroy" then
		return L["Destroy"], N.Item(goal.item) or goal.itemName, "item", nil
	elseif t == "deposit" then
		return L["Put in the bank"], N.Item(goal.item) or goal.itemName, "item", nil
	elseif t == "equip" then
		return goal.off and L["Take off"] or L["Equip"], N.Item(goal.item) or goal.itemName, "item", nil
	elseif t == "kill" then

		return goal.tame and L["Tame"] or L["Kill"], N.Npc(goal.npc) or goal.target, "npc", goal.quest and fmt(L["for %s"], ns.Quoted(questTitle(goal))) or nil
	elseif t == "collect" then
		local item = N.Item(goal.item) or goal.itemName
		if goal.quest then return L["Collect"], item, "item", fmt(L["for %s"], ns.Quoted(questTitle(goal))) end
		local _, npcName = npcOf(goal)

		local q = not npcName and Own.collectFor(goal)
		if q then return L["Collect"], item, "item", fmt(L["for %s"], ns.Quoted(questTitle(q))) end
		return L["Collect"], item, "item", fmt(L["from %s"], npcName)
	elseif t == "goto" then
		local mapName = C.GetMapName(goal.map)
		local zone, onTo = Own.onThroughZone(s, goal)
		if zone then return "", L["On through %s to %s"]:format(zone, onTo), "text", mapName end


		if goal.entrance and goal.text then return L["Enter"], goal.text, "place", mapName end
		if place or goal.text then return L["Go to"], place or goal.text, "place", mapName end
		local lx, ly = liveXY(goal)
		return L["Go to"], ("%.1f, %.1f"):format(lx or goal.x, ly or goal.y), "place", mapName
	elseif t == "talk" then
		return L["Talk to"], N.Npc(goal.npc) or goal.npcName, "npc", goal.quest and fmt(L["for %s"], ns.Quoted(questTitle(goal))) or nil
	elseif t == "interact" then
		return L["Click"], N.Object(goal.object) or goal.objName, "object", goal.quest and fmt(L["for %s"], ns.Quoted(questTitle(goal))) or nil
	elseif t == "use" then
		return L["Use"], N.Item(goal.item) or goal.itemName, "item", goal.quest and fmt(L["for %s"], ns.Quoted(questTitle(goal))) or nil
	elseif t == "sethome" then
		local _, npcName = npcOf(goal)
		if goal.location then return L["Set your home to"], place or goal.location, "place", fmt(L["at %s"], npcName) end
		return L["Set your home at"], npcName or L["the nearest inn"], npcName and "npc" or "text", nil
	elseif t == "hearth" then
		return L["Hearth to"], place or goal.location, "place", nil
	elseif t == "die" then
		return L["Die and resurrect at"], goal.location, "place", nil
	elseif t == "enter" then
		return L["Go to"], place or goal.location, "place", nil
	elseif t == "getfp" then
		return L["Get the flight path at"], place or N.Taxi(goal.node) or goal.location, "place", fmt(L["from %s"], N.Npc(goal.npc) or goal.npcName)
	elseif t == "fly" then

		return Own.unknownLanding(goal) and L["Go to"] or L["Fly to"], place or N.Taxi(goal.node) or goal.location, "place", nil
	elseif t == "train" then

		local _, npcName = npcOf(goal)
		if goal.skillLine and rankCap(goal) then
			local name = skillName(goal)



			local cap = rankCap(goal)
			if name and cap == 150 then name = L["Journeyman %s"]:format(name)
			elseif name and cap == 225 then name = L["Expert %s"]:format(name)
			elseif name and cap == 300 then name = L["Artisan %s"]:format(name) end
			return L["Learn"], name, "skill", fmt(L["from %s"], npcName)
		end
		if goal.class or (goal.npc and Engine.IsClassTrainer(goal.npc)) then
			if npcName then return L["Learn new spells from"], npcName, "npc", nil end
			return L["Learn new spells from"], L["your class trainer"], "text", nil
		end
		if npcName then return L["Learn from"], npcName, "npc", nil end
		return L["Learn from"], L["your trainer"], "text", nil
	elseif t == "buy" then
		local _, npcName = npcOf(goal)
		return L["Buy"], N.Item(goal.item) or goal.itemName, "item", fmt(L["from %s"], npcName)
	elseif t == "auction" then
		return L["Buy"], N.Item(goal.item) or goal.itemName, "item", L["at the Auction House"]
	elseif t == "vendor" then
		local _, npcName = npcOf(goal)
		if npcName then return L["Sell and repair at"], npcName, "npc", nil end
		return L["Sell and repair at"], L["a vendor"], "text", nil
	elseif t == "level" then
		if goal.frac then return L["Reach level"], ns.LC("level and share of it", "%d (%d%%)"):format(goal.level, math.floor(goal.frac * 100 + 0.5)), "level", nil end
		return L["Reach level"], tostring(goal.level), "level", nil
	elseif t == "skill" then
		return L["Raise"], skillName(goal), "skill", fmt(L["to %d"], goal.level)
	elseif t == "cast" then
		return L["Cast"], N.Spell(goal.spell) or goal.spellName, "spell", nil
	elseif t == "learn" then
		local _, npcName = npcOf(goal)
		return L["Learn"], N.Spell(goal.spell) or goal.spellName, "spell", fmt(L["from %s"], npcName)
	elseif t == "spec" then

		local _, npcName = npcOf(goal)
		return "", N.Spell(goal.spell) or goal.spellName, "spell", npcName
	elseif t == "craft" then
		local detail
		if goal.untilSkill then
			local name = skillName(goal)
			detail = name and L["until %s %d"]:format(name, goal.untilSkill) or fmt(L["until skill %d"], goal.untilSkill)
		end


		local verb = goal.skillLine == 186 and L["Smelt"] or L["Craft"]
		local item = type(goal.item) == "number" and (N.Item(goal.item) or goal.itemName) or nil
		if item then return verb, item, "item", detail end
		return verb, N.Spell(goal.spell) or goal.spellName, "spell", detail
	elseif t == "rep" then
		if goal.points then
			return L["Reach %d points into %s with"]:format(goal.points, standingName(goal.standing)), N.Faction(goal.faction) or goal.factionName, "faction", nil
		end
		return L["Reach %s with"]:format(standingName(goal.standing)), N.Faction(goal.faction) or goal.factionName, "faction", nil
	elseif t == "buff" then
		return goal.off and L["Lose"] or L["Gain"], N.Spell(goal.spell) or goal.spellName, "spell", nil
	elseif t == "explore" then
		local mapName = C.GetMapName(goal.map)
		if place or goal.text then return L["Explore"], place or goal.text, "area", mapName end
		local lx, ly = liveXY(goal)
		return L["Explore"], ("%.1f, %.1f"):format(lx or goal.x, ly or goal.y), "area", mapName
	elseif t == "achieve" then
		local detail
		if goal.criteria and C.GetAchievement then
			local a = C.GetAchievement(goal.achievement)
			local c = a and a.criteria and a.criteria[goal.criteria]
			if c and c.text ~= "" then detail = c.text end
		end
		return L["Complete"], goal.achievementName, "achievement", detail
	elseif t == "money" then
		return L["Have at least"], ns.MoneyText(goal.money or 0), "text", nil
	end
	return "", goal.text or "", "text", nil
end


local function tracksProgress(goal)
	local t = goal.t
	return (goal.quest and goal.oi) or t == "buy" or t == "auction" or (t == "collect" and not goal.quest)
		or (t == "craft" and craftMode(goal) ~= "manual")
end


Own.TEXT_IS_PLACE = { ["goto"] = true, explore = true }










local function goalText(goal, verb, subject, detail, kind, noBar)
	local fromKind = goal.fromKind or "npc"
	local nameOf = fromKind == "object" and ns.Names.Object or ns.Names.Npc
	local src = goal.from and {
		name = nameOf(goal.fromId) or goal.from, also = goal.fromAlso and (nameOf(goal.fromAlsoId) or goal.fromAlso),
		kind = fromKind, rank = goal.fromRank,
		enemy = fromKind == "npc" and not (goal.fromFaction == "AH"
			or (goal.fromFaction == "A" and player and player.faction == "Alliance")
			or (goal.fromFaction == "H" and player and player.faction == "Horde")),
	} or nil
	if goal.text and not Own.TEXT_IS_PLACE[goal.t] then return goal.text, src end

	if goal.lure and subject then return fmt(L["Put %s on the pole"], subject), src end
	if kind == "quest" then subject = ns.Quoted(subject) end
	if verb == "" then return subject, src end
	if goal.t == "skill" then return verb .. " " .. tostring(subject) .. " " .. detail, src end
	local count = goal.count and Own.needOf(goal)
	local counted = count and count > 1 and (noBar or not tracksProgress(goal))




	if goal.t == "collect" and subject and src and goal.from ~= goal.itemName then
		local item = counted and (count .. " " .. subject) or subject
		local who = src.name
		local rank = src.rank and ({ L["elite"], L["rare elite"], L["boss"], L["rare"] })[src.rank]
		if rank then who = who .. " (" .. rank .. ")" end
		if src.also then who = L["%s or %s"]:format(who, src.also) end
		src.inText = true
		if src.enemy then return L["Kill %s for %s"]:format(who, item), src end
		return L["Collect %s from %s"]:format(item, who), src
	end
	if counted then
		return verb .. " " .. count .. " " .. tostring(subject), src
	end
	return verb .. " " .. tostring(subject), src
end





function Own.directText(goal, status)
	if not (goal.t == "turnin" and goal.direct) or status == "done" or status == "skipped" or status == "na" then return nil end
	local N = ns.Names
	local who = N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName
	return who and L["%s offers it and takes it back in one talk: it never goes in your quest log"]:format(who)
		or L["Offered and taken back in one talk: it never goes in your quest log"]
end






function Own.carriedTo(s, g, goal, status)
	local to = goal.carriedTo
	if not to or status == "na" or status == "skipped" then return nil end
	local goals = guide.steps[s].goals
	for i = g + 1, #goals do
		local o = goals[i]
		if o.carriedTo and o.quest == goal.quest and goalApplies(o) then return nil end
	end
	return to
end












Own.PURPOSE_STEPS = 6



function Own.purposeOf(n)
	local N = ns.Names
	local w1, w2, wMore, g1, g2
	for g, goal in ipairs(guide.steps[n].goals) do
		local t, q = goal.t, goal.quest
		if q and blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(n, g) and not goalDone(n, g, goal) then
			if t == "accept" or t == "turnin" then
				local npc, name = npcOf(goal)
				name = name or (npc and N.Npc(npc)) or (goal.object and (N.Object(goal.object) or goal.objName)) or nil
				if name and name ~= w1 and name ~= w2 then
					if not w1 then w1 = name elseif not w2 then w2 = name else wMore = true end
				end
			elseif not (g1 and g1.quest == q) and not (g2 and g2.quest == q) then
				if not g1 then g1 = goal elseif not g2 then g2 = goal end
			end
		end
	end
	if w2 then return (wMore and L["For quests from %s, %s and more"] or L["For quests from %s and %s"]):format(w1, w2) end
	if w1 then return L["For %s's quests"]:format(w1) end
	if g2 then return L["For %s and %s"]:format(Own.purposeTitle(g1), Own.purposeTitle(g2)) end
	if g1 then return L["For %s"]:format(Own.purposeTitle(g1)) end
	return nil
end


function Own.purposeTitle(goal)
	return ns.Quoted(questTitle(goal) or titleOfQuest(goal.quest))
end



function Own.travelPurpose(s, g)
	local steps = guide.steps
	local step = steps[s]
	if not (step and Own.transitKind(s)) then return nil end
	for j = #step.goals, 1, -1 do
		local goal = step.goals[j]
		if (goal.t == "fly" or goal.t == "goto") and goalApplies(goal) and not Own.goalSkipped(s, j) and not goalDone(s, j, goal) then
			if j ~= g then return nil end
			break
		end
	end
	local k = 0
	for n = s + 1, #steps do
		local other = steps[n]
		if stepApplies(other) and not isSkipped(n) and not other.along and not other.via then
			if not Own.transitKind(n) and not stepDone(n) then
				local text = Own.purposeOf(n)
				if text then return text end
			end
			k = k + 1
			if k >= Own.PURPOSE_STEPS then return nil end
		end
	end
	return nil
end

local function goalView(s, g, goal, stepStatus, group)
	local status, cur, max, label, pkind
	if stepStatus == "na" then
		status = "na"
	else
		status, cur, max, label, pkind = goalStatus(s, g, goal, stepStatus == "current")
	end
	local progress = (cur and max) and { cur = cur, max = max, label = label, kind = pkind or "count" } or nil
	local verb, subject, kind, detail = describe(goal, s)
	local npc, npcName = npcOf(goal)
	local map, x, y, f, _, z = posOf(goal)
	local alternatives
	if goal.candidates then
		local n = #pickFor(goal).list
		alternatives = n > 0 and n - 1 or 0
	end
	local unavail = status == "skipped" and unavailableFor(goal) or nil







	local waitsLevel
	if unavail and unavail.reason == "level" and (goal.t == "accept" or goal.direct or layoutOf(guide).starters[goal] or Own.usedBy(goal)) and not Own.waitsOnLevel(s) then
		status, unavail, waitsLevel = "na", nil, tonumber(goal.minLevel)
	end

	local lost = status == "skipped" and not unavail and Own.lostGoal(goal)
	local text, src = goalText(goal, verb, subject, detail, kind, status == "done" and progress == nil)

	if stepStatus == "current" and (status == "active" or status == "pending") and (goal.t == "fly" or goal.t == "goto") then
		local way = Own.travelWayFor(s, g)
		if way then text = way end
	end
	local need = player and greyNeed(goal)

	local opens = need or nil
	return {
		index = g,
		group = group,
		t = goal.t,
		status = status,
		text = text,

		directText = Own.directText(goal, status),
		verb = verb,
		subject = subject,
		subjectKind = kind,
		detail = detail,
		progress = progress,
		manual = isManual(goal),



		tickable = goal.t ~= "note" and status ~= "na",
		ticked = checked(s, g),
		dismissed = Own.goalSkipped(s, g) or nil,
		optional = goal.optional and true or false,

		lure = goal.lure or nil,


		side = Own.sideVendor(s, goal) or nil,
		note = goal.note,


		accent = goal.accent == true or nil,
		map = map, x = x, y = y, f = f, z = z,
		quest = goal.quest, oi = goal.oi, npc = npc, npcName = npcName, item = goal.item,

		makes = goal.makes,
		alternatives = alternatives,
		spots = goal.spots and #goal.spots or nil, spread = goal.spread or nil, exact = goal.spots and Spots.exact(goal) or nil,
		lvl = goal.candidates and chosen(goal) and chosen(goal).lvl or nil,

		farm = (status == "active" or status == "pending") and Own.farmView(goal) or nil,
		unavailable = unavail and unavail.reason or nil,
		waitsLevel = waitsLevel,
		unavailableText = unavail and unavailableText(unavail) or nil,


		skippedWith = unavail and unavail.reason == "pre" and Own.skippedWithTitle(unavail) or nil,



		noticeText = Own.acceptNotice(s, g, goal, status) or (lost and (Own.failedQuest(goal.quest)
			and L["%s failed: abandon it and take it again"] or L["%s isn't in your quest log"]):format(ns.Quoted(questTitle(goal)))) or nil,
		lost = lost or nil,
		skippedGrey = need == false or nil,
		keptGrey = opens and opens.quest or nil,
		keptGreyText = opens and L["Grey, kept: opens %s"]:format(ns.Quoted(questTitle(opens))) or nil,


		hearthText = (status == "active" or status == "pending") and Own.hearthText(goal) or nil,


		purposeText = stepStatus == "current" and (goal.t == "fly" or goal.t == "goto") and (status == "active" or status == "pending")
			and Own.travelPurpose(s, g) or nil,

		xpLeft = goal.t == "level" and (status == "active" or status == "pending") and Own.xpLeft(goal) or nil,



		readyXp = goal.t == "level" and s >= 1 and (status == "active" or status == "pending") and Own.levelCover(s, goal) or nil,
		handInFirst = goal.t == "level" and s >= 1 and status == "done" and not Own.levelReached(goal.level, goal.frac) and select(2, Own.levelCover(s, goal)) or nil,
		skillLine = goal.skillLine, spell = goal.spell, faction = goal.faction,

		specState = goal.t == "spec" and Own.specState(goal.spell, goal.specs) or nil,
		standing = goal.standing, standingName = goal.standing and standingName(goal.standing) or nil,
		achievement = goal.achievement, criteria = goal.criteria,
		rewards = goal.rewards,


		objectiveLines = goal.t == "complete" and status ~= "na" and Own.objectiveLines(goal, status == "done") or nil,
		useItem = goal.t == "complete" and (status == "active" or status == "pending") and Own.useItemName(goal) or nil,


		party = type(goal.group) == "table" and type(goal.group.kind) == "string" and goal.group or nil,

		escort = goal.escort == true or nil,



		entrance = (goal.entrance == true or Own.dungeonStep(guide.steps[s] or NONE)) or nil,


		limit = goal.t == "accept" and goal.limit or nil,

		carriedTo = Own.carriedTo(s, g, goal, status),


		source = src,

		materials = Own.materialView(goal, status),
	}
end

local function stepStatusOf(s)
	local step = guide.steps[s]
	if not stepApplies(step) then return "na" end
	if s == current then return "current" end
	if current and s > current then return "upcoming" end
	if stepDone(s) then return "done" end



	if computed and s >= computed and not isSkipped(s) then return "upcoming" end
	return "skipped"
end




function Engine.StepPasses(i)
	if not guide or type(i) ~= "number" or not guide.steps[i] then return false end
	local step = guide.steps[i]
	if not stepApplies(step) then return true end
	if not player then refreshPlayer() end
	return isSkipped(i) or stepDone(i) or false
end








function Own.bindRecall()
	local X = ns.Transit
	if not (X and X.Teleports) then return nil end
	local ok, list = pcall(X.Teleports)
	if not (ok and type(list) == "table") then return nil end
	for _, e in ipairs(list) do
		if e.bind and (e.ready or 0) <= 0 then return e end
	end
	return nil
end





function Own.hearthWait(goal)
	if goal.t ~= "hearth" then return nil end
	local Q = ns.QoL
	local h = Q and Q.GetHearth and Q.GetHearth()
	if not h then return nil end
	local wait = not h.have and 0 or (h.remaining or 0) > 0 and h.remaining or nil
	if wait and Own.bindRecall() then return nil end
	return wait
end


function Own.hearthInn(goal)
	local nav = ns.Nav
	local inn = nav and nav.FindInn and nav.FindInn(goal.npc, goal.location)
	if inn and inn.map and inn.x and inn.y then return inn end
	return nil
end





function Own.hearthElsewhere(goal)
	if goal.t ~= "hearth" then return nil end
	local nav = ns.Nav
	local want = nav and nav.FindInn and nav.FindInn(goal.npc, goal.location)
	local bound = want and nav.BoundInn and nav.BoundInn()
	if not bound or bound == want then return nil end
	local C = Compat()
	local loc, areaName = C.GetBindLocation(), C.GetAreaName
	if not loc or loc == "" or same(loc, goal.location) then return nil end
	if areaName and (same(loc, areaName(want.area)) or same(loc, areaName(goal.area))) then return nil end
	return loc
end




function Own.hearthTrip(inn)
	local nav = ns.Nav
	if not (inn and nav and nav.EstimateTravel) then return nil end
	local ok, s = pcall(nav.EstimateTravel, nil, inn, nil, true)
	if ok and type(s) == "number" then return s end
	return nil
end





function Own.hearthCost()
	local nav = ns.Nav
	return (nav and nav.HEARTH_SECONDS) or 15, (nav and nav.HEARTH_MARGIN) or 120, (nav and nav.HEARTH_MIN_TRIP) or 180
end









function Own.hearthPlan(goal)
	local wait = Own.hearthWait(goal)
	local inn = goal.t == "hearth" and Own.hearthInn(goal) or nil
	local trip = inn and Own.hearthTrip(inn)
	local cast, margin, minTrip = Own.hearthCost()
	local go = wait ~= nil or Own.hearthElsewhere(goal) ~= nil or (trip ~= nil and (trip <= cast + margin or trip < minTrip))
	return wait, inn, trip, go
end



function Own.minutes(seconds)
	return seconds < 60 and L["under a minute"] or L["%d min"]:format(math.ceil(math.floor(seconds * 1000 + 0.5) / 60000))
end






function Own.rides()
	local T = ns.Nav and ns.Nav.travel
	return ns.CanRide() and not (T and T.IsGhost and T.IsGhost())
end






function Own.hearthText(goal)
	if goal.t ~= "hearth" then return nil end
	local wait, inn, trip, go = Own.hearthPlan(goal)
	local elsewhere = Own.hearthElsewhere(goal)
	if elsewhere then
		local _, subject = describe(goal)
		return (inn and (Own.rides() and L["Your Hearthstone is bound to %s, not %s: ride to the inn"] or L["Your Hearthstone is bound to %s, not %s: walk to the inn"])
			or L["Your Hearthstone is bound to %s, not %s"]):format(elsewhere, subject)
	end
	if not wait then
		if go then return L["The inn is only %s away: travel there and keep the Hearthstone"]:format(Own.minutes(trip)) end

		local h = ns.QoL and ns.QoL.GetHearth and ns.QoL.GetHearth()
		local r = not (h and h.have and (h.remaining or 0) <= 0) and Own.bindRecall()
		if r then return L["Cast %s"]:format(r.name or "") end
		return nil
	end
	if wait == 0 then
		return inn and (Own.rides() and L["No Hearthstone in your bags: ride to the inn"] or L["No Hearthstone in your bags: walk to the inn"]) or L["No Hearthstone in your bags"]
	end
	local left = Own.minutes(wait)
	if trip then
		local cast = Own.hearthCost()
		if trip <= wait + cast then return L["Hearthstone ready in %s; the trip takes %s: set off now"]:format(left, Own.minutes(trip)) end
		return L["Hearthstone ready in %s, sooner than the %s trip: wait for it"]:format(left, Own.minutes(trip))
	end
	return (inn and (Own.rides() and L["Hearthstone ready in %s: ride to the inn, or wait for it"] or L["Hearthstone ready in %s: walk to the inn, or wait for it"])
		or L["Hearthstone ready in %s"]):format(left)
end



local function waypointRank(goal)
	if goal.t == "note" then return 3 end
	if goal.optional then return 2 end
	return 1
end












local function waypointOf(g, goal, at, s, held)
	s = s or current
	local map, x, y, f, area, z
	local walk


	if at and goal.candidates and Own.isAreaGoal(goal) then at = nil end
	if at then
		map, x, y, f, z = at.map, at.x, at.y, at.f, at.z
	else
		map, x, y, f, area, z = posOf(goal)



		if not map and goal.t == "hearth" then
			local _, inn, _, go = Own.hearthPlan(goal)
			if go and inn then map, x, y, f, walk = inn.map, inn.x, inn.y, inn.f, true end
		end
	end
	if not (map and x and y) or not goalApplies(goal) or unavailableFor(goal) or Own.goalSkipped(s, g) or Own.lostGoal(goal)
		or (not held and goalDone(s, g, goal)) then return nil end
	local verb, subject, kind, detail = describe(goal, s)
	local many = area and #goal.spots > 1
	local exact = area and Spots.exact(goal) or nil


	local ac = goal.candidates and Own.isAreaGoal(goal) and chosen(goal) or nil
	return {
		map = map, x = x, y = y, f = f, z = z,
		label = (ac and Own.areaLabel(goal, s, ac, subject))
			or walk and (Own.rides() and L["Ride to %s"] or L["Walk to %s"]):format(subject) or (goalText(goal, verb, subject, detail, kind)),
		stepIndex = s, goalIndex = g, kind = goal.t, quest = goal.quest,
		r = goal.r or DEFAULT_RADIUS, area = area,
		placeGoal = (at ~= nil or (goal.t == "goto" and goal.area ~= nil)) or nil,
		search = area and (goal.spread or exact) or nil,
		spots = many and goal.spots or nil, spot = many and Spots.index(goal) or nil, exact = many and exact or nil,
		areaCand = ac, place = ac and Own.areaPlace(ac) or nil,
	}
end



function Own.areaPlace(c)
	local place = (c.aid and ns.Names and ns.Names.Area and ns.Names.Area(c.aid)) or c.area or nil
	local dir = place and Own.areaDirs[c]
	return dir and dir():format(place) or place
end
Engine.AreaPlace = Own.areaPlace










Own.areaLabels = setmetatable({}, { __mode = "k" })
function Own.areaLabel(goal, s, c, subject)
	local m = Own.areaLabels[goal]
	if m and m.s == s and m.c == c and m.subject == subject and m.gen == contextGen then return m.label end
	local label = Own.areaLabelNow(goal, s, c, subject)
	if not m then
		m = {}
		Own.areaLabels[goal] = m
	end
	m.s, m.c, m.subject, m.gen, m.label = s, c, subject, contextGen, label
	return label
end
function Own.areaLabelNow(goal, s, c, subject)
	local line = Own.gatherLine(goal)
	local what
	local KC = ns.KindCraft


	if goal.t == "skill" and Own.areaMates(goal) then
		what = L["Gather and mine"]
	elseif goal.t == "skill" and KC and KC.GatherObject then
		local view = { index = s, title = guide and guide.steps[s] and guide.steps[s].title }
		if KC.GatherObject(view, goal) then what = KC.GatherAction(view, goal) end
	end
	local ids = not what and line == 393 and Own.areaBeastIds(c) or nil
	if ids then
		local N, names = ns.Nodes, {}
		for _, id in ipairs(ids) do
			local n = N and N.KindName and N.KindName(-id)
			if n and n ~= "" then names[#names + 1] = n end
		end
		local who = names[1]
		if #names == 2 then who = L["%s and %s"]:format(names[1], names[2]) end
		if #names > 2 then who = L["%s and %d more"]:format(names[1], #names - 1) end
		if who then what = L["Skin %s"]:format(who) end
	end
	if not what and goal.t == "skill" then
		local title = guide and guide.steps[s] and guide.steps[s].title
		local head = type(title) == "string" and (title:match("^(.-) \194\183 ") or title) or nil
		if head and goal.level then head = head:gsub("%s+until%s+" .. tostring(goal.level) .. "$", "") end
		if head and head ~= "" then what = head end
	end
	if not what and goal.t == "collect" and subject then
		if line == 186 then what = L["Mine %s"]:format(subject)
		elseif line == 182 then what = L["Gather %s"]:format(subject)
		elseif line == 393 then what = L["Skin %s"]:format(subject)
		elseif line == 356 then what = L["Fish for %s"]:format(subject) end
	end
	if not what then return nil end
	local place = Own.areaPlace(c)
	if not place then return what end
	if c.near then
		local C = Compat()
		return L["%s near %s, %s"]:format(what, place, (C.GetMapName and C.GetMapName(c.map)) or "")
	end
	return L["%s in %s"]:format(what, place)
end



function Own.isHeader(step, goal, grp)
	if goal.t ~= "goto" or not step.title or goal.text ~= step.title or not grp or grp.kind ~= "here" then return false end
	for _, j in ipairs(grp.goals) do
		local other = step.goals[j]
		if other ~= goal and other.t ~= "note" and goalApplies(other) then return true end
	end
	return false
end













function Own.currentGoal(s, groups, focus)
	local grp = focus and groups[focus]
	if not grp then return nil end
	local step = guide.steps[s]
	local _, flown = Own.flyAimed(s)
	if flown then
		for _, g in ipairs(grp.goals) do
			if g == flown then return g, nil end
		end
	end
	local header, optional, first, fields, barrier
	for _, g in ipairs(grp.goals) do
		local goal = step.goals[g]
		if goal.t ~= "note" and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, g) and not Own.lostGoal(goal)
			and not goalDone(s, g, goal) then
			if Own.isHeader(step, goal, grp) then
				header = header or g




			elseif goal.optional then
				if not Own.useCompanion(s, g) then optional = optional or g end
			elseif not Own.useCompanion(s, g) then
				first = first or g




				local spent = goal.t == "collect" and not goal.quest and goal.spentBy ~= nil
				if Own.isField(goal) and not spent and not barrier then
					fields = fields or {}
					fields[#fields + 1] = g


					if goal.t == "collect" and not goal.quest and (goal.count or 1) == 1 then barrier = true end
				elseif (spent or not Own.isField(goal)) and not (g == first and goal.t == "goto" and Own.grindAfter(s, grp, g)) then
					barrier = true
				end
			end
		end
	end
	if first and step.goals[first].t == "goto" then first = Own.grindAfter(s, grp, first) or first end



	if first and optional and optional < first and Own.startLacking(step.goals[first]) then return optional, header end
	if first then
		Own.meetKills[step] = nil
		if fields and #fields >= 2 and fields[1] == first then
			first = Own.nearestField(s, Own.pointFields(s, fields) or fields)
		else
			Own.nearPick[step] = nil
		end
		return first, header or Own.headerOf(s, grp, first)
	end
	return optional or header, header
end



function Own.startLacking(goal)
	return goal.t == "accept" and goal.item ~= nil and not goal.npc and not goal.object and (Compat().GetItemCount(goal.item) or 0) < 1
end








function Own.useCompanion(s, g)
	local step = guide.steps[s]
	local goal = step.goals[g]
	if goal.t ~= "use" or not goal.quest or not goal.oi or Own.isSearch(goal) then return nil end
	for j, other in ipairs(step.goals) do
		if j ~= g and other.quest == goal.quest and other.oi == goal.oi and Own.FIELD[other.t] and Own.isField(other)
			and goalApplies(other) and not unavailableFor(other) and not Own.goalSkipped(s, j) then
			return j
		end
	end
	return nil
end



function Own.headerOf(s, grp, after)
	local step = guide.steps[s]
	for _, g in ipairs(grp.goals) do
		local goal = step.goals[g]
		if g > after and Own.isHeader(step, goal, grp) and not goalDone(s, g, goal) then return g end
	end
	return nil
end


function Own.dealsWith(grp, goals, q)
	for _, g in ipairs(grp.goals) do
		if goals[g].quest == q then return true end
	end
	return false
end





function Own.alongAim(q)
	local c, px, py = Compat().GetPlayerWorldPosition()
	local best, bestD
	for _, e in ipairs(Own.alongWork(q)) do
		local goal = guide.steps[e[1]].goals[e[2]]

		local wp = not Own.useCompanion(e[1], e[2]) and waypointOf(e[2], goal, nil, e[1]) or nil
		if wp then
			local d = c and Own.fieldDistance(goal, c, px, py)
			if not best or (d and (not bestD or d < bestD)) then best, bestD = wp, d end
		end
	end
	return best
end









function Own.behindAim(q)
	local b = q and guide and ns.CharState().behind
	local mine = type(b) == "table" and b[guide.id]
	if not (mine and mine[q]) or Compat().IsQuestReadyForTurnIn(q) then return nil end
	for _, e in ipairs(Engine.GetBehind()) do
		if e.quest == q then return waypointOf(e.goal, guide.steps[e.step].goals[e.goal], nil, e.step) end
	end
	return nil
end





function Own.lostAim()
	local q = Engine.LostQuestion()
	if not q then return nil end
	local upTo = ns.CharState().lostQuests[guide.id][q]
	for _, a in ipairs(layoutOf(guide).accepts[q] or NONE) do
		if a.s < upTo and stepApplies(a.step) and not isSkipped(a.s) then
			local wp = waypointOf(tonumber(a.key:match(":(%d+)$")), a.goal, nil, a.s, true)
			if wp then return wp end
		end
	end
	return nil
end





function Own.failedAim(s)
	for _, goal in ipairs(guide.steps[s].goals) do
		local q = goal.quest
		if q and goal.t ~= "accept" and goalApplies(goal) and Own.failedQuest(q) then
			local list, best = layoutOf(guide).accepts[q] or NONE, nil
			for _, a in ipairs(list) do
				if stepApplies(a.step) and (a.s <= s or not best) then best = a end
			end
			local wp = best and waypointOf(tonumber(best.key:match(":(%d+)$")), best.goal, nil, best.s, true)
			if wp then return wp end
		end
	end
	return nil
end






function Own.timedAim()
	local T = ns.Timed
	local q = T and T.Pulling and T.Pulling()
	if not q then return nil end
	local s, g = T.Pulled(q)
	local goal = s and guide.steps[s] and guide.steps[s].goals[g]
	if not (goal and goal.t == "turnin" and goal.quest == q) then return nil end
	return waypointOf(g, goal, nil, s)
end
























function Own.workWaypoint()
	if not current or Guides.OtherFaction(guide, player) or (current == computed and (Own.startGate(guide) or Own.awayStart(guide))) then return nil end
	local goals = guide.steps[current].goals
	if aim then
		for g, goal in ipairs(goals) do
			if goal == aim and not Own.acceptFirst(current, goal) then
				local wp = waypointOf(g, goal)
				if wp then return wp end
			end
		end
		local as, ag = Own.alongOf(aim)
		local wp = as and waypointOf(ag, aim, nil, as)
		if wp then return wp end
		local here = Own.hereOf(aim)
		wp = here and waypointOf(here.g, aim, nil, here.s)
		if wp then return wp end
	end
	if Own.specOpen(goals) then return nil end
	if current == computed then
		local wp = Own.lostAim() or Own.partyAim(current) or Own.timedAim()
		if wp then return wp end
	end
	local fly = Own.flyAim(current) or Own.flyFromAim(current) or Own.crossAim(current)
	if fly then return fly end
	local groups, focus = stepGroups(current)
	local grp = focus and groups[focus]
	if not grp then return current == computed and Own.failedAim(current) or nil end
	local cg, header = Own.currentGoal(current, groups, focus)
	if cg and goals[cg].t == "turnin" then
		local wp = Own.alongAim(goals[cg].quest) or Own.behindAim(goals[cg].quest)
		if wp then return wp end
	end
	local wp = cg and waypointOf(cg, goals[cg])
	if wp then



		local kills = Own.meetKills[guide.steps[current]]
		if kills then
			local led, from = goals[cg], {}
			if (led.fromKind or "npc") == "npc" then
				if led.fromId then from[led.fromId] = true end
				for _, e in ipairs(led.fromNpcs or {}) do
					if e.npc then from[e.npc] = true end
				end
			end
			local names = {}
			for _, g in ipairs(kills) do
				local _, subject = describe(goals[g], current)
				if subject and subject ~= "" and not (goals[g].npc and from[goals[g].npc]) then names[#names + 1] = subject end
			end
			if #names > 0 then wp.label = wp.label .. " · " .. L["kill %s as you meet them"]:format(table.concat(names, ", ")) end
		end
		return wp
	end
	wp = header and waypointOf(header, goals[header])
	if wp then return wp end
	for rank = 1, 3 do
		for _, g in ipairs(grp.goals) do
			local goal = goals[g]
			if waypointRank(goal) == rank then
				wp = waypointOf(g, goal)
				if wp then return wp end
			end
		end
	end






	local quest = cg and goals[cg].quest
	if quest then
		if grp.map then return waypointOf(cg, goals[cg], grp) end
		for i = focus - 1, 1, -1 do
			local before = groups[i]
			if before.map and Own.dealsWith(before, goals, quest) then return waypointOf(cg, goals[cg], before) end
		end
	end
	return nil
end



local function findWaypoint()
	local wp = Own.workWaypoint()
	return Own.viaAim(wp) or wp
end

local function sameWaypoint(a, b)
	if a == b then return true end
	if not a or not b then return false end
	return a.stepIndex == b.stepIndex and a.goalIndex == b.goalIndex and a.map == b.map
		and a.x == b.x and a.y == b.y and a.f == b.f
		and a.label == b.label and a.kind == b.kind and a.r == b.r
		and a.z == b.z and a.area == b.area and a.search == b.search and a.placeGoal == b.placeGoal
		and a.travel == b.travel and a.keepHearth == b.keepHearth and a.via == b.via and a.rest == b.rest
end

local worldOf = setmetatable({}, { __mode = "k" })

local function goalWorld(goal)
	local w = worldOf[goal]
	if not w then
		local c, wx, wy = Compat().MapToWorld(goal.map, goal.x, goal.y, goal.f)
		if not c then return nil end
		w = { c, wx, wy }
		worldOf[goal] = w
	end
	return w[1], w[2], w[3]
end

















Own.FIELD = { kill = true, collect = true, interact = true }
Own.NEAR_SHARE, Own.NEAR_YARDS = 0.75, 40
Own.DETOUR = 80
Own.DELAY_YARDS, Own.DELAY_LEVELS = 40, 10






Own.meetKills = setmetatable({}, { __mode = "k" })
Own.MEET = "kill these as you meet them"
function Own.pointFields(s, fields)
	local step = guide.steps[s]
	if type(step.title) ~= "string" or not step.title:find(Own.MEET, 1, true) then return nil end
	local c, px, py = Compat().GetPlayerWorldPosition()
	if not c then return nil end
	local points, kills
	for _, g in ipairs(fields) do
		local goal = step.goals[g]
		if goal.t == "kill" then
			kills = kills or {}
			kills[#kills + 1] = g
		elseif not goal.spread and Own.fieldDistance(goal, c, px, py) then
			points = points or {}
			points[#points + 1] = g
		end
	end
	if not (points and kills) then return nil end
	Own.meetKills[step] = kills
	return points
end


function Own.allKills(s, list)
	local step = guide.steps[s]
	for _, g in ipairs(list) do
		if step.goals[g].t ~= "kill" then return false end
	end
	return true
end
Own.nearPick = setmetatable({}, { __mode = "k" })
Own.fieldTours = setmetatable({}, { __mode = "k" })


Own.fieldAny, Own.fieldLow = {}, {}




function Own.isGrind(goal)
	return goal.t == "level" and goal.grind ~= nil and goal.spots ~= nil and goal.map ~= nil
end

function Own.isField(goal)

	return (Own.FIELD[goal.t] == true or Own.isGrind(goal)) and not goal.candidates and (goal.spots ~= nil or (goal.map ~= nil and goal.x ~= nil and goal.y ~= nil))
end




Own.SEARCH = { skill = true, accept = true, turnin = true, talk = true, use = true }
function Own.isSearch(goal)
	return Own.SEARCH[goal.t] == true and goal.spread == true and goal.spots ~= nil
end




function Own.grindAfter(s, grp, g)
	local goals = guide.steps[s].goals
	for _, j in ipairs(grp.goals) do
		if j > g then
			local goal = goals[j]
			local open = goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, j) and not goalDone(s, j, goal)
			if open and Own.isGrind(goal) then return j end
			if goal.t == "goto" or (open and goal.t ~= "note" and not goal.optional) then return nil end
		end
	end
	return nil
end








function Own.fieldDistance(goal, c, px, py, top, centre)
	local best, low
	local lvl = goal.lvl
	local now, places = GetTime(), false
	for _, s in ipairs(goal.spots or NONE) do
		if not s.alt then
			places = true
			if not Spots.isLeft(goal, s, now) then
				local d = (centre and Spots.dist or Spots.edge)(goal, s, c, px, py)
				if d then
					if not best or d < best then best = d end
					local l = s.lvl or lvl
					if top and not (l and l > top) and (not low or d < low) then low = d end
				end
			end
		end
	end
	if best or places or not (goal.map and goal.x and goal.y) or Spots.isLeft(goal, goal, now) then return best, low end
	local gc, gx, gy = goalWorld(goal)
	if gc ~= c then return nil end
	local d = ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5
	return d, top and not (lvl and lvl > top) and d or nil
end











function Own.fieldPoint(goal, c, px, py, top, led)
	local now = GetTime()
	if not goal.spots then
		if Spots.isLeft(goal, goal, now) then return nil end
		local gc, x, y = goalWorld(goal)
		if gc == c and not (top and goal.lvl and goal.lvl > top) then return goal, x, y end
		return nil
	end
	local best, bestD
	local chosen = Spots.chosen[goal]
	if not (led or Spots.pinned[goal] == chosen) then chosen = nil end
	for _, spot in ipairs(goal.spots) do
		if not spot.alt and not Spots.isLeft(goal, spot, now) and not (top and (spot.lvl or goal.lvl or 0) > top) then
			local d = Spots.edge(goal, spot, c, px, py)
			if d and (not bestD or d < bestD) then best, bestD = spot, d end
			if spot == chosen and d then best, bestD = spot, -1 end
		end
	end
	local world = best and Spots.world[best]
	if world then return best, world[2], world[3] end
	return nil
end







function Own.fieldExit(s, list, c)
	local groups, _, groupOf = stepGroups(s)
	local group, last = groupOf[list[1]], list[#list]
	local goals, goal = guide.steps[s].goals, nil
	for i = group or #groups + 1, #groups do
		for _, g in ipairs(groups[i].goals) do
			if (i > group or g > last) and stillBlocks(s, g, goals[g]) and not Own.goalSkipped(s, g) then
				goal = goals[g]
				break
			end
		end
		if goal then break end
	end
	if not goal then
		local nextStep = guide.steps[s + 1]
		if not nextStep or isSkipped(s + 1) or not Guides.Matches(nextStep.only, player)
			or not Own.whenHolds(nextStep) then return nil end
		for g, other in ipairs(nextStep.goals) do
			if stillBlocks(s + 1, g, other) and not Own.goalSkipped(s + 1, g) then
				goal = other
				break
			end
		end
		if not goal then return nil end
	end
	if goal.t == "fly" or goal.t == "hearth" or goal.t == "enter" then return nil end
	local destination = goal
	if goal.candidates then
		local p = picks[goal]

		destination = p and p.gen == contextGen and p.list[p.i]
		if not destination then return nil end
	elseif goal.spots then
		local spot = Spots.chosen[goal]
		if not spot then return nil end
		destination = { map = goal.map, x = spot.x, y = spot.y, f = goal.f }
	end
	if not (destination.map and destination.x and destination.y) then return nil end
	local gc, x, y = goalWorld(destination)
	if gc == c then return { x = x, y = y } end
	return nil
end


















function Own.fieldDelay(goal)
	local level = player and player.level
	if not level then return 0 end
	local C = Compat()
	local qlvl = goal.quest and C.GetQuestLevel and C.GetQuestLevel(goal.quest)
	qlvl = qlvl or tonumber(goal.qlvl)
	if not qlvl and goal.quest then
		for _, a in ipairs(layoutOf(guide).accepts[goal.quest] or NONE) do
			if goalApplies(a.goal) then qlvl = tonumber(a.goal.qlvl); if qlvl then break end end
		end
	end
	if not qlvl or qlvl <= 0 then return 0 end
	local above = math.max(0, qlvl - level - Spots.ABOVE)
	return Own.DELAY_YARDS * math.min(above, Own.DELAY_LEVELS) ^ 2
end





















function Own.routedField(s, list, c, px, py, top, cur, low, curD)
	local R = ns.FieldRoute
	if not R then return nil end
	local step, eligible = guide.steps[s], low and Own.fieldLow or Own.fieldAny
	local goals, tour = step.goals, Own.fieldTours[step]
	local same = tour ~= nil and tour.c == c and tour.top == top and tour.low == low and tour.pick == cur
	if same then
		local now, k = GetTime(), 0
		for i, g in ipairs(list) do
			if eligible[i] then
				k = k + 1
				local goal, p = goals[g], tour.points[k]
				if tour.ids[k] ~= g or Spots.isLeft(goal, p.place, now) or p.delay ~= Own.fieldDelay(goal) then
					same = false
					break
				end
			end
		end
		same = same and k == #tour.ids
	end
	if same then
		local moved = tour.d and curD and ((px - tour.x) ^ 2 + (py - tour.y) ^ 2) ^ 0.5
		if moved and moved < Own.DETOUR then return cur end


		if not moved or curD <= (goals[cur].r or DEFAULT_RADIUS) + Spots.SWITCH or (tour.d - curD) * 2 >= moved then
			tour.x, tour.y, tour.d = px, py, curD
			return cur
		end
	end
	Own.fieldTours[step] = nil


	local count = 0
	for i in ipairs(list) do
		if eligible[i] then count = count + 1 end
	end
	if count < 2 then return nil end
	local points, ids, fixed = {}, {}, nil
	for i, g in ipairs(list) do
		if eligible[i] then
			local goal = goals[g]
			local place, x, y = Own.fieldPoint(goal, c, px, py, low and top or nil, g == cur)
			if not place then return nil end
			points[#points + 1] = { x = x, y = y, delay = Own.fieldDelay(goal), place = place }
			ids[#ids + 1] = g
			if g == cur then fixed = #points end
		end
	end
	local start, finish = { x = px, y = py }, Own.fieldExit(s, list, c)
	local order, _, cost = R.Plan(points, start, finish)
	if not order then return nil end


	if fixed and ids[order[1]] ~= cur then
		local held, _, heldCost = R.Plan(points, start, finish, fixed)
		if held and not (cost < heldCost * Own.NEAR_SHARE and cost < heldCost - Own.NEAR_YARDS) then order = held end
	end
	local pick = ids[order[1]]
	Own.fieldTours[step] = { c = c, top = top, low = low, ids = ids, points = points, order = order, pick = pick,
		x = px, y = py, d = pick == cur and curD or nil }
	return pick
end




function Own.workSign(s, g, goal)
	if goal.t == "level" then return (UnitLevel and UnitLevel("player") or 0) * 1e7 + (UnitXP and UnitXP("player") or 0) end
	local done, cur = goalDone(s, g, goal)
	if done then return -1 end
	return tonumber(cur) or 0
end




function Own.dwellPlace(goal, c, px, py)
	if goal.spots then
		local s = Spots.chosen[goal]
		if not s or Spots.pinned[goal] == s then return nil end
		return s, Spots.edge(goal, s, c, px, py)
	end
	if not (goal.map and goal.x and goal.y) then return nil end
	local gc, gx, gy = goalWorld(goal)
	if gc ~= c then return nil end
	return goal, ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5
end





function Own.workedNear(goal, place, now, inside)
	local reach = (goal.r or DEFAULT_RADIUS) + (inside and 0 or Spots.SWITCH)
	local latest
	for _, e in ipairs(Spots.work) do
		if now - e.t <= Spots.FORGET and not (latest and e.t <= latest) then
			local d
			if place == goal then
				local gc, gx, gy = goalWorld(goal)
				if gc == e.c then d = ((gx - e.x) ^ 2 + (gy - e.y) ^ 2) ^ 0.5 end
			else
				d = Spots.edge(goal, place, e.c, e.x, e.y)
			end
			if d and d <= reach then latest = e.t end
		end
	end
	return latest
end


function Own.channelling()
	return UnitChannelInfo ~= nil and UnitChannelInfo("player") ~= nil
end
















function Own.dwelt(s, g, goal, c, px, py)
	local place, d = Own.dwellPlace(goal, c, px, py)
	local st = Spots.stay[goal]
	local reach = goal.r or DEFAULT_RADIUS
	if not (place and d and d <= reach + Spots.SWITCH) then
		if st then Spots.stay[goal] = nil end
		return false
	end
	local now, sign = GetTime(), Own.workSign(s, g, goal)
	if not st then
		Spots.stay[goal] = { place = place, since = now, sign = sign, x = px, y = py }
		return false
	end
	if st.place ~= place then
		st.place, st.since, st.sign, st.x, st.y = place, now, sign, px, py
		return false
	end
	if (UnitAffectingCombat and UnitAffectingCombat("player")) or Own.channelling() or st.sign ~= sign then
		Spots.noteWork(c, px, py, now)
		st.since, st.sign = now, sign
		return false
	end



	if d > reach or (px - st.x) ^ 2 + (py - st.y) ^ 2 > Spots.STILL * Spots.STILL then
		st.since, st.x, st.y = now, px, py
		return false
	end
	if Own.workedNear(goal, place, now) then return false end
	if now - st.since < Spots.DWELL then return false end
	Spots.left[place], Spots.seen[place] = now, now
	Spots.stay[goal] = nil
	return true
end







function Own.nearestField(s, list)
	local step = guide.steps[s]
	local cur = Own.nearPick[step]
	local open = false
	for _, g in ipairs(list) do
		if g == cur then open = true end
	end
	if not open then cur = nil end
	local c, px, py = Compat().GetPlayerWorldPosition()
	local fighting = UnitAffectingCombat and UnitAffectingCombat("player")
	local pick = cur

	if c and not (cur and (fighting or Spots.busy())) then
		local top = player and player.level and player.level + Spots.ABOVE
		local best, bestD, curD, low, lowD, curLow
		local centre = Own.allKills(s, list)
		for i, g in ipairs(list) do
			local d, dl = Own.fieldDistance(step.goals[g], c, px, py, top, centre)
			Own.fieldAny[i], Own.fieldLow[i] = d ~= nil, dl ~= nil
			if g == cur then curD, curLow = d, dl end
			if d and (not bestD or d < bestD) then best, bestD = g, d end
			if dl and (not lowD or dl < lowD) then low, lowD = g, dl end
		end

		if low then best, bestD, curD = low, lowD, curLow end
		local routed = Own.routedField(s, list, c, px, py, top, cur, low ~= nil, curD)
		if routed then
			pick = routed
		elseif best and (not cur or not curD or (bestD < curD * Own.NEAR_SHARE and bestD < curD - Own.NEAR_YARDS)) then
			pick = best
		end
	end
	pick = pick or list[1]
	if pick ~= Own.nearPick[step] then
		Own.nearPick[step] = pick
		Own.nearMoved = true


		local goal = step.goals[pick]
		if c and goal.spots and Spots.chosen[goal] then Spots.repick(goal, c, px, py) end
	end
	return pick
end






function Own.partyHold(s)
	local P = ns.Party
	local step = guide.steps[s]
	if not (P and P.Waiting) or step.along then return false end
	for g, goal in ipairs(step.goals) do
		if goal.quest and goal.oi and blocks(goal) and goalApplies(goal) and goalDone(s, g, goal) and P.Waiting(goal) then return true end
	end
	return false
end





function Own.partyAim(s)
	local P = ns.Party
	if not (P and P.Waiting) then return nil end
	local goals = guide.steps[s].goals
	local list, names
	for g, goal in ipairs(goals) do
		if Own.holds(s, goal) and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, g) then
			local done = goalDone(s, g, goal)
			if not done and not (goal.t == "turnin" and P.HoldsQuest(goal.quest)) then return nil end
			local w = done and goal.quest and goal.oi and P.Waiting(goal)
			if w then
				list, names = list or {}, names or {}
				list[#list + 1] = g
				local who = {}
				for i, m in ipairs(w) do who[i] = m.name end
				names[g] = table.concat(who, ", ")
			end
		end
	end
	if not list then return nil end
	local pick = Own.nearestField(s, list)
	local wp = waypointOf(pick, goals[pick], nil, s, true)
	if wp then wp.label = L["For %s: %s"]:format(names[pick], wp.label) end
	return wp
end










local MAX_TABS = 6
Engine.MAX_TABS = MAX_TABS

local tabs = {}
local activeIndex = 0
local loaded
local tabsDirty = false




function Own.savePin()
	if not guide then return end
	local s = ns.CharState()
	local pins = s.pins
	local stored = type(pins) == "table" and pins[guide.id] or nil
	if pin then
		local done = pinDone and true or false
		if not (type(stored) == "table" and stored.step == pin and stored.done == done) then
			if type(pins) ~= "table" then
				pins = {}
				s.pins = pins
			end
			pins[guide.id] = { step = pin, done = done }
		end
	elseif stored ~= nil then
		pins[guide.id] = nil
	end
end


local function sync()
	local t = loaded
	if not t then return end
	t.guide, t.current, t.computed, t.pin, t.pinDone, t.aim = guide, current, computed, pin, pinDone, aim
	t.passedUpTo, t.autoChain, t.sawIncomplete, t.lastSig, t.placing = passedUpTo, autoChain, sawIncomplete, lastSig, placing

	if t.savedPin ~= pin or t.savedPinDone ~= pinDone or t.savedGuide ~= guide then
		Own.savePin()
		t.savedPin, t.savedPinDone, t.savedGuide = pin, pinDone, guide
	end
end

local function use(tab)
	if loaded == tab then return end
	sync()
	loaded = tab
	if tab then
		guide, current, computed, pin, pinDone, aim = tab.guide, tab.current, tab.computed, tab.pin, tab.pinDone, tab.aim
		passedUpTo, autoChain, sawIncomplete, lastSig = tab.passedUpTo or 0, tab.autoChain, tab.sawIncomplete, tab.lastSig
		placing = tab.placing
	else
		guide, current, computed, pin, pinDone, aim = nil, nil, nil, nil, nil, nil
		passedUpTo, autoChain, sawIncomplete, lastSig, placing = 0, nil, nil, nil, nil
	end
end

local function useActive() use(tabs[activeIndex]) end






function Own.areaChanged(what)
	if not ns.Fire then return end
	if loaded == nil or loaded == tabs[activeIndex] then
		ns.Fire("AREA_CHANGED", what)
		return
	end
	local queued = Own.areaQueued
	Own.areaQueued = (queued == true or what ~= "state") and true or "state"
	if queued then return end
	ns.After(0, function()
		local q = Own.areaQueued
		Own.areaQueued = nil
		ns.Fire("AREA_CHANGED", q == "state" and "state" or nil)
	end)
end

local function tabIndexOf(id)
	sync()
	for i = 1, #tabs do
		if tabs[i].guide.id == id then return i end
	end
	return nil
end


function Own.markStarted(id)
	local flags = ns.CharState().flags
	if type(flags.started) ~= "table" then flags.started = {} end
	flags.started[id] = true
end





Own.partsCache = setmetatable({}, { __mode = "k" })


function Own.stepParts(g)
	local parts = Own.partsCache[g]
	if parts then return parts end
	parts = {}
	for s, step in ipairs(g.steps) do
		local ids = {}
		for i, goal in ipairs(step.goals) do
			ids[i] = goal.t .. ":" .. tostring(goal.quest or goal.npc or goal.item or goal.spell or goal.object
				or goal.faction or goal.achievement or goal.level or goal.location or goal.map or "")
		end
		parts[s] = table.concat(ids, ",")
	end
	Own.partsCache[g] = parts
	return parts
end

function Own.hash(str)
	local h = 5381
	for i = 1, #str do h = (h * 33 + str:byte(i)) % 4294967296 end
	return h
end

Own.shapeCache = setmetatable({}, { __mode = "k" })
local function shapeOf(g)
	local h = Own.shapeCache[g]
	if h then return h end
	h = #g.steps .. "-" .. Own.hash(table.concat(Own.stepParts(g), "|"))
	Own.shapeCache[g] = h
	return h
end



Own.keysCache = setmetatable({}, { __mode = "k" })
function Own.stepKeys(g)
	local keys = Own.keysCache[g]
	if keys then return keys end
	keys = {}
	for s, part in ipairs(Own.stepParts(g)) do keys[s] = Own.hash(part) end
	Own.keysCache[g] = keys
	return keys
end



function Own.matchSteps(old, new)
	local n, m = #old, #new
	local len = {}
	for i = n + 1, 1, -1 do
		local row, below = {}, len[i + 1]
		for j = m + 1, 1, -1 do
			if i > n or j > m then
				row[j] = 0
			elseif old[i] == new[j] then
				row[j] = below[j + 1] + 1
			else
				row[j] = math.max(below[j], row[j + 1])
			end
		end
		len[i] = row
	end
	local map, i, j = {}, 1, 1
	while i <= n and j <= m do
		if old[i] == new[j] then
			map[i] = j
			i, j = i + 1, j + 1
		elseif len[i + 1][j] >= len[i][j + 1] then
			i = i + 1
		else
			j = j + 1
		end
	end
	return map
end












function Own.stepsKept(from, live, g)
	local old, new = Own.stepKeys(from), Own.stepKeys(g)
	local n, m = #old, #new
	local has, keep, map = {}, {}, {}
	for j = 1, m do has[new[j]] = true end
	for k = 1, live - 1 do
		if not has[old[k]] then
			keep[#keep + 1] = from.steps[k]
			map[k] = #keep
		end
	end
	local ra, rb = {}, {}
	for k = n, 1, -1 do ra[#ra + 1] = old[k] end
	for j = m, 1, -1 do rb[#rb + 1] = new[j] end
	for a, b in pairs(Own.matchSteps(ra, rb)) do map[n + 1 - a] = #keep + m + 1 - b end
	return keep, map
end











function Own.remap(id, map, old, g, oldParts)
	local s = ns.CharState()
	local stepTo, goalTo, changedGoals = Own.legacyMaps(id, map, old, g, oldParts)
	local function moved(k)
		if type(k) == "number" then return stepTo(k) end
		local a, b = tostring(k):match("^(%d+):(%d+)$")
		if not a then return nil end
		local j, gi = goalTo(tonumber(a), tonumber(b))
		return j and (j .. ":" .. gi) or nil
	end
	for _, field in ipairs({ "manual", "skipped", "when", "whenPassed" }) do
		local old = s[field][id]
		if type(old) == "table" then
			local out = {}




			local fromSkip = {}
			for k, v in pairs(old) do
				local nk = moved(k)
				if nk then out[nk] = v end
				if field == "skipped" and type(k) == "number" and changedGoals then
					for b = 1, changedGoals(k) do
						local j, gi = goalTo(k, b)
						if j and j ~= nk then
							local f = fromSkip[j] or {}
							fromSkip[j] = f
							f[gi] = v
						end
					end
				end
			end
			for j, f in pairs(fromSkip) do
				local all, v = g and g.steps[j] ~= nil, nil
				for gi in ipairs(all and g.steps[j].goals or NONE) do
					if f[gi] == nil then all = false break end
					v = f[gi]
				end
				if all and v ~= nil and out[j] == nil then out[j] = v end
			end
			s[field][id] = next(out) and out or nil
		end
	end


	local stored = type(s.skipStored) == "table" and s.skipStored[id]
	if type(stored) == "table" then
		local out = {}
		for k, rec in pairs(stored) do
			local nk = type(k) == "number" and map[k]
			if nk and type(rec) == "table" then
				local steps = {}
				for t, v in pairs(type(rec.steps) == "table" and rec.steps or NONE) do
					if type(t) == "number" and map[t] then steps[map[t]] = v end
				end
				out[nk] = { steps = steps, feed = rec.feed }
			end
		end
		s.skipStored[id] = next(out) and out or nil
	end


	local p = type(s.pins) == "table" and s.pins[id]
	if p then
		local to = type(p) == "table" and tonumber(p.step) and (stepTo(p.step) or Own.nextKept(map, p.step)) or nil
		s.pins[id] = to and { step = to, done = p.done } or nil
	end




	local lost = type(s.lostQuests) == "table" and s.lostQuests[id]
	if type(lost) == "table" and next(map) ~= nil then
		for q, upTo in pairs(lost) do
			local to, last = map[upTo], 0
			if not to then
				for k, j in pairs(map) do
					if k > upTo and (not to or j < to) then to = j end
					if k < upTo and j > last then last = j end
				end
			end
			lost[q] = to or (last + 1)
		end
	end
end



function Own.nextKept(map, k)
	if next(map) == nil then return nil end
	local to, last = map[k], 0
	if to then return to end
	for i, j in pairs(map) do
		if i > k and (not to or j < to) then to = j end
		if i < k and j > last then last = j end
	end
	return to or (last + 1)
end




function Own.legacyGoals(id, key)
	local L = Own.legacy()
	local p = L and L[id] and L[id][key]
	if type(p) ~= "string" then
		local planned = Own.plannedOld[id]
		p = planned and planned[key]
	end
	if type(p) ~= "string" then return nil end
	local out = {}
	for x in (p .. ","):gmatch("([^,]*),") do out[#out + 1] = x end
	return out
end





function Own.legacy()
	if Own.legacyTable == nil then
		local load = ns.LegacyStepsLoad
		Own.legacyTable = load and load() or false
	end
	return Own.legacyTable or nil
end

function Own.legacyDrop()
	ns.LegacyStepsLoad, Own.legacyTable = nil, false
end
















Own.plannedOld = {}
Own.PLANNED_MAX_QUESTS = 12
function Own.plannedSteps(g, map, old)
	local found, now = {}, {}
	local base = g.base or g
	local L = Own.legacy()
	local listed = L and L[g.id] or NONE
	local partsOf = {}
	for _, src in ipairs({ g, base }) do
		local parts = Own.stepParts(src)
		for j, key in ipairs(Own.stepKeys(src)) do partsOf[key] = parts[j] end
	end

	local kept, want, left = {}, {}, 0
	for k, key in ipairs(old) do
		local p = partsOf[key] or (type(listed[key]) == "string" and listed[key]) or nil
		if p then
			for x in (p .. ","):gmatch("[^,:]*:([^,]*),") do kept[x] = true end
		elseif not map[k] and not want[key] then
			want[key], left = true, left + 1
		end
	end
	if left == 0 then return found, now end

	local sources, quests = {}, {}
	for _, p in ipairs(Own.stepParts(base)) do sources[#sources + 1] = { p = p, now = true } end
	for key, p in pairs(listed) do
		if type(key) == "number" and type(p) == "string" then sources[#sources + 1] = { p = p } end
	end
	for _, src in ipairs(sources) do
		for v, q in (src.p .. ","):gmatch("(%a+):(%d+),") do
			if v == "accept" or v == "turnin" or v == "complete" then quests[q] = true end
		end
	end
	for _, src in ipairs(sources) do
		local entries, ids, qs, seen = {}, {}, {}, {}
		for x in (src.p .. ","):gmatch("([^,]*),") do
			local n = #entries + 1
			entries[n], ids[n] = x, x:match(":(.*)$") or ""
			local q = ids[n]
			if quests[q] and not kept[q] and not seen[q] then
				seen[q] = true
				qs[#qs + 1] = q
			end
		end
		if #qs > 0 and #qs <= Own.PLANNED_MAX_QUESTS then
			for mask = 1, 2 ^ #qs - 1 do
				local drop, m = {}, mask
				for i = 1, #qs do
					if m % 2 == 1 then drop[qs[i]] = true end
					m = math.floor(m / 2)
				end
				local out = {}
				for n, x in ipairs(entries) do
					if not drop[ids[n]] then out[#out + 1] = x end
				end
				if #out > 0 then
					local p = table.concat(out, ",")
					local key = Own.hash(p)
					if want[key] and not found[key] then
						found[key], now[key], left = p, src.now, left - 1
						if left == 0 then return found, now end
					end
				end
			end
		end
	end
	return found, now
end









function Own.legacyMaps(id, map, old, g, oldParts)
	local function plain(k) return map[k] end
	if type(old) ~= "table" or not g then
		return plain, function(a, b)
			local j = map[a]
			return j, j and b or nil
		end
	end
	local parts = Own.stepParts(g)
	local newGoals = {}
	local function goalsOf(j)
		local list = newGoals[j]
		if not list then
			list = {}
			for x in ((parts[j] or "") .. ","):gmatch("([^,]*),") do list[#list + 1] = x end
			newGoals[j] = list
		end
		return list
	end


	local QUEST_VERBS = { accept = true, turnin = true, complete = true }
	local function questGoal(x)
		local v, q = x:match("^(%a+):(%d+)$")
		return q ~= nil and QUEST_VERBS[v] == true
	end


	local baseAt, baseParts = {}, nil
	if g.base and g.fromBase then
		baseParts = Own.stepParts(g.base)
		for b, key in ipairs(Own.stepKeys(g.base)) do
			if not baseAt[key] then baseAt[key] = b end
		end
	end


	local keptNew, hereAt = {}, {}
	for _, j in pairs(map) do keptNew[j] = true end
	for j, key in ipairs(Own.stepKeys(g)) do
		if not keptNew[j] and not hereAt[key] then hereAt[key] = j end
	end
	local function oldGoals(k)
		local h = hereAt[old[k]]
		if h then return goalsOf(h) end
		local b = baseAt[old[k]]
		if b then
			local list = {}
			for x in ((baseParts[b] or "") .. ","):gmatch("([^,]*),") do list[#list + 1] = x end
			return list
		end
		if oldParts then
			local list = {}
			for x in ((oldParts[k] or "") .. ","):gmatch("([^,]*),") do list[#list + 1] = x end
			return list
		end
		return Own.legacyGoals(id, old[k])
	end
	local best = {}
	local function stepTo(k)
		if map[k] then return map[k] end
		if best[k] ~= nil then return best[k] or nil end
		if hereAt[old[k]] then
			best[k] = hereAt[old[k]]
			return best[k]
		end
		local b = baseAt[old[k]]
		if b and g.fromBase[b] then
			best[k] = g.fromBase[b]
			return best[k]
		end
		local goals = oldGoals(k)
		local want = {}
		for _, x in ipairs(goals or NONE) do
			if questGoal(x) then want[x] = true end
		end
		local near = Own.nextKept(map, k) or k
		local top, topN = nil, 0
		if next(want) then
			for j = 1, #g.steps do
				local n = 0
				for _, x in ipairs(goalsOf(j)) do
					if want[x] then n = n + 1 end
				end
				if n > topN or (n == topN and n > 0 and math.abs(j - near) < math.abs(top - near)) then top, topN = j, n end
			end
		end
		best[k] = top or false
		return top
	end
	local function goalTo(a, b)
		local j = map[a]
		if j then return j, b end
		local goals = oldGoals(a)
		local x = goals and goals[b]
		if not x or x == "" then return nil end
		local to = stepTo(a)
		if to then
			for gi, y in ipairs(goalsOf(to)) do
				if y == x then return to, gi end
			end
		end




		local lo, hi = 1, #g.steps
		for k, j in pairs(map) do
			if k < a and j + 1 > lo then lo = j + 1 end
			if k > a and j - 1 < hi then hi = j - 1 end
		end
		local v, id = x:match("^(%a+):(.*)$")
		local own = id ~= nil and id ~= "" and v ~= "goto"
		local near = Own.nextKept(map, a) or a
		local topJ, topG, topIn
		for jj = 1, #g.steps do
			local inGap = jj >= lo and jj <= hi
			if inGap or own then
				for gi, y in ipairs(goalsOf(jj)) do
					if y == x then
						local better = not topJ or (inGap and not topIn)
							or (inGap == topIn and math.abs(jj - near) < math.abs(topJ - near))
						if better then topJ, topG, topIn = jj, gi, inGap end
					end
				end
			end
		end
		return topJ, topG
	end

	local function changedGoals(k)
		if map[k] then return 0 end
		local list = oldGoals(k)
		return list and #list or 0
	end
	return stepTo, goalTo, changedGoals
end


Own.SNAP_FIELDS = { "manual", "skipped", "when", "whenPassed", "skipStored", "pins", "lostQuests" }
function Own.deepCopy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = Own.deepCopy(x) end
	return out
end
function Own.snapState(id)
	local s, snap = ns.CharState(), {}
	for _, f in ipairs(Own.SNAP_FIELDS) do
		snap[f] = type(s[f]) == "table" and Own.deepCopy(s[f][id]) or nil
	end
	return snap
end
function Own.snapRestore(id, snap)
	local s = ns.CharState()
	for _, f in ipairs(Own.SNAP_FIELDS) do
		if type(s[f]) == "table" then s[f][id] = snap[f] end
	end
end









function Own.updated(g)
	local s = ns.CharState()
	local saved = type(s.shapeVersions) == "table" and s.shapeVersions[g.id] or nil
	if saved == Own.packVersion(g) then return false end
	local own = type(s.ownShapes) == "table" and s.ownShapes[g.id]
	return own ~= shapeOf(g.base or g)
end

local function checkShape(g)
	local s = ns.CharState()
	if type(s.shapes) ~= "table" then s.shapes = {} end
	if type(s.stepKeys) ~= "table" then s.stepKeys = {} end
	if type(s.shapeVersions) ~= "table" then s.shapeVersions = {} end
	if type(s.ownShapes) ~= "table" then s.ownShapes = {} end
	local h = shapeOf(g)
	local stored = s.shapes[g.id]
	if stored ~= nil and stored ~= h then
		local old = s.stepKeys[g.id]

		local map = type(old) == "table" and Own.matchSteps(old, Own.stepKeys(g)) or {}




		local upgrade = type(old) == "table" and Own.updated(g)
		local snap = upgrade and Own.snapState(g.id)
		if not upgrade or not Own.safely("mapping", g.id, function()


			Own.plannedOld[g.id] = Own.plannedSteps(g, map, old)




			if Own.reworkedTabs[g.id] then
				Own.reworkedOrder[g.id] = Own.oldOrder(g, map, old)
			else
				Own.noteAdded(g, map, old)
			end
			Own.remap(g.id, map, old, g)
		end) then
			if snap then Own.snapRestore(g.id, snap) end
			Own.remap(g.id, map, nil, g)
		end
		Own.plannedOld[g.id] = nil


		if type(s.guideEnds) == "table" then s.guideEnds[g.id] = nil end

		if type(s.guideDone) == "table" then s.guideDone[g.id] = nil end
	end
	s.shapes[g.id] = h
	s.shapeVersions[g.id] = Own.packVersion(g)
	s.ownShapes[g.id] = shapeOf(g.base or g)
	if stored ~= h or type(s.stepKeys[g.id]) ~= "table" then
		local copy = {}
		for i, k in ipairs(Own.stepKeys(g)) do copy[i] = k end
		s.stepKeys[g.id] = copy
	end
end



function Own.packVersion(g)
	local r = g.pack and Guides.Pack(g.pack)
	return tostring(r and r.version or "?")
end













function Own.goalId(goal)
	local id = goal.quest or goal.npc or goal.item or goal.spell or goal.object
		or goal.faction or goal.achievement or goal.level or goal.location or goal.map or ""
	return goal.t .. ":" .. tostring(id)
end

function Own.noteAdded(g, map, old)
	local kept = {}
	for _, j in pairs(map) do kept[j] = true end



	local parts = Own.stepParts(g)
	local hereAt = {}
	for j, key in ipairs(Own.stepKeys(g)) do
		if not kept[j] and not hereAt[key] then hereAt[key] = j end
	end
	local had, upTo, prev, changed, unknown, keptHas, inChanged = {}, {}, 0, {}, {}, {}, {}
	for k = 1, #old do
		local list, at, last
		if map[k] then
			list, at, prev = {}, map[k], map[k]
			last = at
			for x in ((parts[map[k]] or "") .. ","):gmatch("([^,]*),") do list[#list + 1] = x end
		else

			local h = hereAt[old[k]]
			if h then
				list = {}
				for x in ((parts[h] or "") .. ","):gmatch("([^,]*),") do list[#list + 1] = x end
			else
				list = Own.legacyGoals(g.id, old[k])
			end
			at = prev + 1




			local nxt
			for i, j in pairs(map) do
				if i > k and (not nxt or j < nxt) then nxt = j end
			end
			last = (nxt or (#g.steps + 1)) - 1
			if last < at then last = at end
			changed[k] = { list = list, at = at, last = last }





			if not list then
				for j = at, last do unknown[j] = true end
			end
		end
		for _, x in ipairs(list or NONE) do
			if not had[x] or at < had[x] then had[x] = at end
			if not upTo[x] or last > upTo[x] then upTo[x] = last end
			if map[k] then
				keptHas[x] = true
			else
				inChanged[x] = inChanged[x] or {}
				table.insert(inChanged[x], { at, last })
			end
		end
	end







	local function copied(x, j)
		if not keptHas[x] then return false end
		for _, r in ipairs(inChanged[x] or NONE) do
			if j >= r[1] and j <= r[2] then return false end
		end
		return true
	end
	local s = ns.CharState()
	if type(s.added) ~= "table" then s.added = {} end



	if type(s.passedBefore) ~= "table" then s.passedBefore = {} end
	if not s.passedBefore[g.id] then
		s.passedBefore[g.id] = { gone = type(s.gone) == "table" and Own.deepCopy(s.gone[g.id]) or nil, behind = type(s.behind) == "table" and s.behind[g.id] or nil }
	end
	Own.carryGone(g, s.passedBefore[g.id], old, changed, parts)
	local mine = s.added[g.id] or {}
	local keys = Own.stepKeys(g)



	local L = Own.legacy()
	local req = L and L[g.id] and L[g.id].required
	local became = {}
	for x in ((type(req) == "string" and req or "") .. ","):gmatch("([^,]+),") do became[x] = true end
	for j, step in ipairs(g.steps) do
		if kept[j] and not step.feeder and next(became) then
			local ids = {}
			for _, goal in ipairs(step.goals) do
				local x = Own.goalId(goal)
				if goal.quest and not goal.optional and became[x] then ids[x] = "req" end
			end
			if next(ids) then
				mine[keys[j]] = ids
				local bk = Own.baseKey(g, j)
				if bk then mine[bk] = ids end
			end
		end
		if not kept[j] and not step.feeder and not unknown[j] then
			local quests, fresh, ids, soft, moved = 0, 0, {}, true, false
			for _, goal in ipairs(step.goals) do
				local x = Own.goalId(goal)
				local new = not had[x] or j < had[x]
				if goal.quest then
					quests = quests + 1
					if new then
						fresh = fresh + 1


						ids[x] = had[x] or true
						if had[x] then moved = true end
					elseif became[x] and not goal.optional then
						ids[x] = "req"
					elseif copied(x, j) then
						fresh = fresh + 1
						ids[x] = true
					elseif j > upTo[x] then


						ids[x] = "later"
					end
				elseif goal.t ~= "note" then
					if new then ids[x] = true else soft = false end
				end
			end

			local whole = (quests > 0 and fresh == quests) or (quests == 0 and soft and #step.goals > 0)
			local entry = (whole and not moved) or (next(ids) and ids) or nil
			if entry then
				mine[keys[j]] = entry
				local bk = Own.baseKey(g, j)
				if bk then mine[bk] = entry end
			end
		end
	end





	local savedKeys = {}
	for _, key in ipairs(old) do savedKeys[key] = true end
	mine.savedKeys = savedKeys
	s.added[g.id] = mine
end









function Own.carryGone(g, before, old, changed, parts)
	local gone = before and before.gone
	if type(gone) ~= "table" then return end
	local keys, kept = Own.stepKeys(g), {}
	for j, key in ipairs(keys) do kept[key] = true end
	for k, c in pairs(changed) do
		local e = gone[old[k]]
		if e ~= nil and not kept[old[k]] then
			local passed = {}
			if e == true then
				for _, x in ipairs(c.list or NONE) do passed[x] = true end
			elseif type(e) == "table" then
				for x, v in pairs(e) do if v == true then passed[x] = true end end
			end
			for j = c.at, math.min(c.last, #g.steps) do
				local ids, all = {}, true
				for x in ((parts[j] or "") .. ","):gmatch("([^,]*),") do
					if passed[x] then ids[x] = true elseif x:sub(1, 5) ~= "note:" then all = false end
				end
				if next(ids) then
					local entry = all or ids
					for _, key in ipairs({ keys[j], Own.baseKey(g, j) }) do
						local was = gone[key]
						if was == true or entry == true then
							gone[key] = true
						elseif type(was) == "table" then
							for x in pairs(entry) do was[x] = true end
						else
							gone[key] = Own.deepCopy(entry)
						end
					end
				end
			end
		end
	end
end



Own.baseIndexCache = setmetatable({}, { __mode = "k" })
function Own.baseKey(g, j)
	if not (g.base and g.fromBase) then return nil end
	local inv = Own.baseIndexCache[g]
	if not inv then
		inv = {}
		for b, n in pairs(g.fromBase) do inv[n] = b end
		Own.baseIndexCache[g] = inv
	end
	local b = inv[j]
	return b and Own.stepKeys(g.base)[b] or nil
end



function Own.stepIn(set, j)
	if not set then return nil end
	local e = set[Own.stepKeys(guide)[j]]
	if e then return e end
	local bk = Own.baseKey(guide, j)
	return bk and set[bk] or nil
end



function Own.feederAdded(added, j)
	if not guide.steps[j].feeder then return false end
	local had = type(added) == "table" and type(added.savedKeys) == "table" and added.savedKeys
	return not (had and had[Own.stepKeys(guide)[j]])
end



function Own.goalAdded(added, j, goal)
	if Own.feederAdded(added, j) then return true end
	local e = Own.stepIn(added, j)
	if e == true then return true end
	local v = type(e) == "table" and e[Own.goalId(goal)]
	return v == true or type(v) == "number" or (v == "req" and Own.carried(goal))
end




function Own.carried(goal)
	return goal.t ~= "accept" and goal.quest ~= nil and Compat().IsOnQuest(goal.quest) or false
end




function Own.goalMoved(added, j, goal)
	if Own.goalAdded(added, j, goal) then return true end
	local e = Own.stepIn(added, j)
	return type(e) == "table" and e[Own.goalId(goal)] ~= nil
end






function Own.addedWork(added, goal)
	local q = goal.quest
	if not q or goal.t == "accept" then return false end
	local C = Compat()
	if C.IsOnQuest(q) or questDone(q) then return false end
	local any = false
	for _, a in ipairs(layoutOf(guide).accepts[q] or NONE) do
		if Guides.Matches(a.step.only, player) and Guides.Matches(a.goal.only, player) then
			if not Own.goalAdded(added, a.s, a.goal) then return false end
			any = true
		end
	end
	return any
end

















Own.goneGen = 0
Own.goneCache = setmetatable({}, { __mode = "k" })





function Own.passAdded()
	local s = ns.CharState()
	local added = type(s.added) == "table" and s.added[guide.id]
	if not added then return end




	local id = guide.id
	local before = type(s.passedBefore) == "table" and s.passedBefore[id] or nil
	if type(s.gone) ~= "table" then s.gone = {} end
	if type(s.behind) ~= "table" then s.behind = {} end
	s.gone[id] = before and Own.deepCopy(before.gone) or nil
	s.behind[id] = before and Own.deepCopy(before.behind) or nil
	Own.goneGen = Own.goneGen + 1
	local C, steps = Compat(), guide.steps
	local sk = skippedFor(guide.id)
	local P = #steps + 1
	for j = 1, #steps do
		if stepApplies(steps[j]) and not (sk and sk[j]) and not stepDone(j) then
			local holds = false
			for g, goal in ipairs(steps[j].goals) do
				if Own.holds(j, goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(j, g, goal)
					and not Own.goalAdded(added, j, goal) and not Own.addedWork(added, goal) then
					holds = true
					break
				end
			end
			if holds then
				P = j
				break
			end
		end
	end



	for j = 1, P - 1 do
		local e = not steps[j].feeder and Own.stepIn(added, j)
		if type(e) == "table" and stepApplies(steps[j]) and not (sk and sk[j]) and not stepDone(j) then
			local holds = false
			for g, goal in ipairs(steps[j].goals) do
				local h = e[Own.goalId(goal)]
				if type(h) == "number" and h <= P and Own.holds(j, goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(j, g, goal) then
					holds = true
					break
				end
			end
			if holds then
				P = j
				break
			end
		end
	end


	local later = {}
	for j = P, #steps do
		for _, goal in ipairs(steps[j].goals) do
			if goal.quest and goal.t ~= "accept" and goal.t ~= "turnin" then later[goal.quest] = true end
		end
	end
	local function held(j, g, goal)
		return goal.t ~= "accept" and isQuestGoal(goal) and C.IsOnQuest(goal.quest) and not later[goal.quest] and not goalDone(j, g, goal)
	end
	local gone, behind = {}, {}
	local keys = Own.stepKeys(guide)
	local function note(j, entry)
		gone[keys[j]] = entry
		local bk = Own.baseKey(guide, j)
		if bk then gone[bk] = entry end
	end
	for j = 1, P - 1 do
		local step = steps[j]
		if Guides.Matches(step.only, player) then
			local e = (Own.feederAdded(added, j) and true) or Own.stepIn(added, j)
			if e then




				local ids, all = {}, true
				for g, goal in ipairs(step.goals) do
					local x = Own.goalId(goal)
					if e == true or e[x] == true or type(e[x]) == "number" or (e[x] == "req" and Own.carried(goal)) then
						if held(j, g, goal) then behind[goal.quest] = true end
						if goal.t ~= "note" and not goalDone(j, g, goal) then ids[x] = true end
					elseif goal.t ~= "note" then
						all = false
					end
				end

				if next(ids) then note(j, all or ids) end
			end
		end
	end


	local all = s.gone[id] or {}
	for j = P, #steps do
		local e = Own.stepIn(all, j)
		if e and Own.backInPlay(j, e) then
			all[keys[j]] = nil
			local bk = Own.baseKey(guide, j)
			if bk then all[bk] = nil end
		end
	end
	for k, e in pairs(gone) do
		local was = all[k]
		if was == true or e == true then
			all[k] = true
		elseif type(was) == "table" then
			for x in pairs(e) do was[x] = true end
		else
			all[k] = e
		end
	end
	local carried = s.behind[id] or {}
	for q in pairs(carried) do
		if later[q] then carried[q] = nil end
	end
	for q in pairs(behind) do carried[q] = true end
	s.gone[id] = next(all) and all or nil
	s.behind[id] = next(carried) and carried or nil
	Own.goneGen = Own.goneGen + 1
	if logReady then
		s.added[id] = nil
		if type(s.passedBefore) == "table" then s.passedBefore[id] = nil end


		if next(gone) then
			ns.After(0, function() Own.safely("replan", id, Own.replan, id) end)
		end
	end
end





function Own.backInPlay(j, e)
	local C = Compat()
	for g, goal in ipairs(guide.steps[j].goals) do
		if goal.quest and (e == true or e[Own.goalId(goal)] == true) and Guides.Matches(goal.only, player)
			and not C.IsQuestCompleted(goal.quest) and not goalDone(j, g, goal) then
			return true
		end
	end
	return false
end





function Own.safely(what, id, f, ...)
	local ok, err = pcall(f, ...)
	if ok then return true end
	ns.Log("upgrade " .. what .. " failed, plain restore: " .. tostring(err):match("^[^\n]*"))
	local s = ns.CharState()
	local before = id and type(s.passedBefore) == "table" and s.passedBefore[id] or nil
	for _, field in ipairs({ "added", "gone", "behind", "passedBefore" }) do
		if id and type(s[field]) == "table" then s[field][id] = nil end
	end
	if before then
		if type(s.gone) == "table" then s.gone[id] = before.gone end
		if type(s.behind) == "table" then s.behind[id] = before.behind end
	end
	Own.goneGen = Own.goneGen + 1
	return false
end





function Engine.GetBehind()
	local ok, out = pcall(Own.behindList)
	if ok then return out end
	Own.safely("behind", guide and guide.id, error, out)
	return {}
end



function Own.behindApplies(step, goal)
	return Guides.Matches(step.only, player) and Guides.Matches(goal.only, player)
		and (not step.when or Own.whenFails(step) == nil)
end

function Own.behindList()
	local s = ns.CharState()
	local mine = guide and type(s.behind) == "table" and s.behind[guide.id]
	if not mine then return {} end
	local C, out, seen = Compat(), {}, {}
	for q in pairs(mine) do
		if not C.IsOnQuest(q) or (ns.CharState().skippedQuests or {})[q] then mine[q] = nil end
	end
	if not next(mine) then s.behind[guide.id] = nil return out end
	if not player then refreshPlayer() end
	local c, px, py = C.GetPlayerWorldPosition()
	for j, step in ipairs(guide.steps) do
		for g, goal in ipairs(step.goals) do
			local q = goal.quest
			if q and mine[q] and not seen[q] and goal.t ~= "accept" and goal.map and Own.behindApplies(step, goal)
				and not Own.goalSkipped(j, g) and not goalDone(j, g, goal) then
				seen[q] = true
				local gc, gx, gy = goalWorld(goal)
				local yards = c and gc == c and math.floor(math.sqrt((gx - px) ^ 2 + (gy - py) ^ 2) + 0.5) or nil
				out[#out + 1] = { quest = q, title = titleOfQuest(q), step = j, goal = g, zone = C.MapName(goal.map), yards = yards }
			end
		end
	end
	return out
end


function Own.behindGoal(goal)
	local b = guide and goal.quest and ns.CharState().behind
	return b and type(b) == "table" and b[guide.id] and b[guide.id][goal.quest] and true or false
end


function Engine.SkipBehind(q)
	local b = guide and ns.CharState().behind
	if type(b) == "table" and b[guide.id] then b[guide.id][q] = nil end
	return Engine.SkipQuest(q, true)
end



function Own.goneOf()
	local c = Own.goneCache[guide]
	if not (c and c.gen == Own.goneGen) then
		local all = ns.CharState().gone
		local mine = type(all) == "table" and all[guide.id]
		local set = false
		if mine then
			set = {}
			for j, st in ipairs(guide.steps) do


				local e = st.feeder ~= guide.id and Own.stepIn(mine, j) or nil
				if e == true then
					set[st] = true
				elseif type(e) == "table" then
					for _, goal in ipairs(st.goals) do
						if e[Own.goalId(goal)] == true then set[goal] = true end
					end
				end
			end
		end
		c = { gen = Own.goneGen, set = set }
		Own.goneCache[guide] = c
	end
	return c.set
end


function Own.gone(x)
	if not guide then return false end
	local set = Own.goneOf()
	return set and set[x] == true or false
end












function Own.reworked(g)
	local s = ns.CharState()
	local stored = type(s.shapes) == "table" and s.shapes[g.id]
	local old = type(s.stepKeys) == "table" and s.stepKeys[g.id]
	if not stored or stored == shapeOf(g) or type(old) ~= "table" or #old == 0 then return false end
	if not Own.updated(g) then return false end
	local kept = 0
	local map = Own.matchSteps(old, Own.stepKeys(g))
	for _ in pairs(map) do kept = kept + 1 end
	local ok, _, now = pcall(Own.plannedSteps, g, map, old)
	for k, key in ipairs(old) do
		if ok and not map[k] and now[key] then kept = kept + 1 end
	end
	return kept * 2 < #old
end






function Own.oldOrder(g, map, old)
	local keys, keptNew, free = Own.stepKeys(g), {}, {}
	for _, j in pairs(map) do keptNew[j] = true end
	for j, key in ipairs(keys) do
		if not keptNew[j] then
			free[key] = free[key] or {}
			table.insert(free[key], j)
		end
	end
	local at = {}
	for k, key in ipairs(old) do
		local j = map[k] or (free[key] and table.remove(free[key], 1))
		if j then at[#at + 1] = j end
	end
	return { guide = g, at = at }
end




local absent = {}

function Own.forgetAbsent(id)
	for i = #absent, 1, -1 do
		if absent[i].id == id then table.remove(absent, i) end
	end
end

local function rememberAbsent(id, at)
	Own.forgetAbsent(id)
	absent[#absent + 1] = { id = id, at = at }
	while #absent > MAX_TABS do table.remove(absent, 1) end
end









Own.MAX_CLOSED = 10
Own.closed = {}

function Own.rememberClosed(id, at)
	local closed = Own.closed
	for i = #closed, 1, -1 do
		if closed[i].id == id then table.remove(closed, i) end
	end
	table.insert(closed, 1, { id = id, at = at })
	while #closed > Own.MAX_CLOSED do table.remove(closed) end
end


function Own.closedEntry(id)
	for i, c in ipairs(Own.closed) do
		if c.id == id then return c, i end
	end
	return nil
end




function Own.takeClosed(id)
	local _, i = Own.closedEntry(id)
	local g = i and Guides.Get(id)
	if not g then return nil end
	table.remove(Own.closed, i)
	checkShape(g)
	local pins = ns.CharState().pins
	local p = type(pins) == "table" and pins[id]
	if type(p) ~= "table" then return nil end
	return tonumber(p.step), p.done
end








local function persist()
	sync()
	local s = ns.CharState()
	local ids, keep = {}, {}
	for i = 1, #tabs do
		ids[i] = tabs[i].guide.id
		keep[ids[i]] = true
		Own.markStarted(ids[i])
		checkShape(tabs[i].guide)
	end
	for i = #absent, 1, -1 do
		if keep[absent[i].id] then table.remove(absent, i) end
	end
	local at
	for _, a in ipairs(absent) do
		ids[#ids + 1] = a.id
		keep[a.id] = true
		at = at or {}
		at[a.id] = a.at
	end
	local closed = Own.closed
	for i = #closed, 1, -1 do
		if keep[closed[i].id] then table.remove(closed, i) end
	end
	local shut = {}
	for i, c in ipairs(closed) do
		shut[i] = { id = c.id, at = c.at }
		keep[c.id] = true
	end
	s.tabs = ids
	s.absentAt = at
	s.closedTabs = #shut > 0 and shut or nil
	s.activeTab = activeIndex > 0 and activeIndex or nil
	s.guide = ids[activeIndex]
	if type(s.pins) == "table" then
		for id in pairs(s.pins) do
			if not keep[id] then s.pins[id] = nil end
		end
	end
end






function Own.levelWaits(s)
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if Own.holds(s, goal) and goalApplies(goal) and not goalDone(s, g, goal) then
			local u = unavailableFor(goal)
			if u and u.reason == "level" then return true end
		end
	end
	return false
end








local function progressLoaded()
	if not guide then return 0, 0 end
	local t = loaded
	if t and t.progGen == generation and t.progGuide == guide and t.progComputed == computed then
		return t.progDone, t.progTotal
	end
	local done, total = Own.countProgress(1, #guide.steps, Own.numbersOf(guide).hidden)
	if t then
		t.progGen, t.progGuide, t.progComputed, t.progDone, t.progTotal = generation, guide, computed, done, total
	end
	return done, total
end








function Own.countProgress(s0, s1, hidden)
	if Own.doneMemo then return Own.countSteps(s0, s1, hidden) end
	Own.doneMemo, Own.passMemo = {}, { done = {}, transit = {} }
	local ok, done, total = pcall(Own.countSteps, s0, s1, hidden)
	Own.doneMemo, Own.passMemo = nil, nil
	if not ok then error(done, 0) end
	return done, total
end
function Own.countSteps(s0, s1, hidden)
	local done, total = 0, 0
	for s = s0, s1 do
		if not hidden[s] then
			total = total + 1
			if (not computed or s < computed) or isSkipped(s) or (stepDone(s) and not Own.levelWaits(s)) then done = done + 1 end
		end
	end
	return done, total
end



function Engine.TabIds()
	local out = {}
	for i = 1, #tabs do out[tabs[i].guide.id] = true end
	return out
end




function Engine.TabLiveSteps()
	sync()
	local out = {}
	for i = 1, #tabs do out[i] = { guide = tabs[i].guide, live = tabs[i].computed } end
	return out
end





function Engine.GetTabs(counts)
	local was = loaded
	sync()
	if not player and #tabs > 0 then refreshPlayer() end
	local out = {}
	for i = 1, #tabs do
		local t = tabs[i]
		use(t)
		local g = t.guide
		local done, total
		if counts then done, total = progressLoaded() end
		out[i] = {
			guideId = g.id, title = g.title, category = g.category or "Leveling",
			stepIndex = t.current, stepCount = #g.steps, done = done, total = total, complete = t.computed == nil,

			stepNumber = t.current and (Engine.StepNumberOf(g, t.current)) or nil, stepTotal = Engine.StepTotalOf(g),
		}
	end
	use(was or tabs[activeIndex])
	return out, activeIndex
end





function Engine.OtherTabPlaces()
	local was = loaded
	sync()
	local out = {}
	for i = 1, #tabs do
		local t = tabs[i]
		if i ~= activeIndex and t.computed then
			use(t)
			local s = computed
			local step = guide.steps[s]
			for g, goal in ipairs(step and step.goals or {}) do
				local map, x, y, f = posOf(goal)
				if map and x and y and goalStatus(s, g, goal, true) == "active" then
					out[#out + 1] = { index = i, guideId = guide.id, title = guide.title, category = guide.category or "Leveling",
						dungeon = guide.dungeon, step = s, stepNumber = (Engine.StepNumberOf(guide, s)), map = map, x = x, y = y, f = f }
					break
				end
			end
		end
	end
	use(was or tabs[activeIndex])
	return out
end

local function fireTabs()
	tabsDirty = false
	local list, active = Engine.GetTabs()
	ns.Fire("TABS_CHANGED", list, active)
end






local ticker
local requestUpdate



local function isArrivalGoal(goal)
	local t = goal.t
	if t == "die" then return not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) end
	if t == "fly" then return Own.landingNode(goal) ~= nil and not Compat().IsOnTaxi() end
	return t == "goto" or t == "explore"
end






function Own.landingNode(goal)
	local node = (ns.Nav and ns.Nav.GetTaxiNode and Own.knownLanding(goal)) or Own.unknownLanding(goal) or Own.maybeLanding(goal)
	return node and node.map and node.x and node.y and node or nil
end
Own.LANDING_RADIUS = 30



function Own.reached(goal, c, px, py)
	local map, x, y, f, area = posOf(goal)
	if not (map and x and y) then return false end
	local gc, gx, gy = Compat().MapToWorld(map, x, y, f)
	if gc ~= c then return false end
	local dx, dy, r = gx - px, gy - py, (area or 0) + (goal.r or DEFAULT_RADIUS)
	return dx * dx + dy * dy <= r * r
end









Own.outside = setmetatable({}, { __mode = "k" })
function Own.enteredPlace(goals, g, goal)
	local inside = Own.inSubzone(goal)
	if inside == nil then return false end
	local C = Compat()
	inside = inside and C.IsIndoors ~= nil and C.IsIndoors()
	if not inside then
		Own.outside[goal] = true
		return false
	end
	if not Own.outside[goal] then return false end
	for j = 1, g - 1 do
		local other = goals[j]
		if other.t == "goto" and other.area == goal.area then return false end
	end
	return true
end















Own.PRESENCE = { goto = true, explore = true, fly = true, hearth = true, enter = true, die = true, vendor = true, sethome = true, getfp = true }
function Own.byPresence(goal)
	local t = goal.t
	if t == "train" then return not isProfessionTrain(goal) end
	return Own.PRESENCE[t] or (t == "talk" and not goal.quest) or false
end



function Own.laterWorkDone(s, g)
	local goals = guide.steps[s].goals
	for j = g + 1, #goals do
		local later = goals[j]
		if later.t ~= "note" and not Own.byPresence(later) and goalApplies(later) and goalDone(s, j, later) then return true end
	end
	return false
end


function Own.endDoneAhead(s)
	if not stepDone(s) then return false end
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if not goal.optional and goalApplies(goal) and not checked(s, g) and Own.byPresence(goal) and not Own.laterWorkDone(s, g) then return false end
	end
	return true
end







function Own.endWorkDone(s)
	local goals, did = guide.steps[s].goals, false
	for g = 1, #goals do
		local goal = goals[g]
		if Own.holds(s, goal) and goalApplies(goal) then
			if goalDone(s, g, goal) then
				did = true
			else
				local u = unavailableFor(goal)
				if not (u and (u.reason == "closed" or u.reason == "skipped")) then return false end
			end
		end
	end
	return did
end



function Own.atCandidate(goal, c, px, py, r)
	local C = Compat()
	local who = player or C.GetPlayerInfo()
	for _, cand in ipairs(goal.candidates) do
		if Guides.CandidateMatches(cand, who) then
			local cc, cx, cy = C.MapToWorld(cand.map, cand.x, cand.y, cand.f)
			if cc == c and (cx - px) ^ 2 + (cy - py) ^ 2 <= r * r then return true end
		end
	end
	return false
end




function Own.arriveStep(s, c, px, py)
	local step = guide.steps[s]
	local goals = step.goals
	local hit = false
	for g = 1, #goals do
		local goal = goals[g]
		if isArrivalGoal(goal) and not arrived[goal] and goalApplies(goal) then
			local gc, gx, gy
			if goal.t == "fly" then

				local node = Own.landingNode(goal)
				gc, gx, gy = Compat().MapToWorld(node.map, node.x, node.y, node.f)
			else
				gc, gx, gy = goalWorld(goal)
			end
			local dx, dy, r = (gx or 0) - px, (gy or 0) - py, goal.r or (goal.t == "die" and Own.DIE_RADIUS) or (goal.t == "fly" and Own.LANDING_RADIUS) or DEFAULT_RADIUS
			local here = gc == c and dx * dx + dy * dy <= r * r


			if not here and goal.t == "goto" and goal.candidates then here = Own.atCandidate(goal, c, px, py, r) end
			if not here and goal.t == "goto" and Own.enteredPlace(goals, g, goal) then here = true end
			if not here and goal.t == "goto" and step.title and goal.text == step.title then
				for j = 1, #goals do
					local other = goals[j]
					if j ~= g and other.t ~= "goto" and other.t ~= "note" and goalApplies(other) and Own.reached(other, c, px, py) then
						here = true
						break
					end
				end
			end
			if here and goal.t == "goto" and goal.z and not goal.area and not goal.spots and not goal.spread
				and ns.Nav and ns.Nav.AllowGuideArrival then
				here = gc == c and ns.Nav.AllowGuideArrival(gc, gx, gy, goal.z, r)
			end
			if here then
				arrived[goal] = true
				hit = true
			end
		end
	end
	return hit
end


function Own.arriveLoaded(c, px, py)
	if not (guide and current) then return false end
	return Own.arriveStep(current, c, px, py)
end

local function checkArrival()
	if #tabs == 0 then return end
	local c, px, py = Compat().GetPlayerWorldPosition()
	if not c then

		if Own.hereTick(nil) then requestUpdate() end
		return
	end
	local hit = false

	if UnitAffectingCombat and UnitAffectingCombat("player") then Spots.noteWork(c, px, py, GetTime()) end
	for i = 1, #tabs do
		use(tabs[i])
		if Own.arriveLoaded(c, px, py) then hit = true end
	end
	useActive()



	local wg = waypoint and guide and current and waypoint.stepIndex == current and guide.steps[current].goals[waypoint.goalIndex]
	if wg and (Own.isField(wg) or Own.isSearch(wg)) and Own.dwelt(current, waypoint.goalIndex, wg, c, px, py) then
		if wg.spots then Spots.repick(wg, c, px, py, "dwell") end
		hit = true
	end
	local sg = Spots.waypointGoal()
	if sg and Spots.repick(sg, c, px, py) then hit = true end

	if wg and Own.isAreaGoal(wg) and Own.areaTick(wg, c, px, py) then hit = true end

	if guide and current and Own.nearPick[guide.steps[current]] then
		Own.nearMoved = false
		local groups, focus = stepGroups(current)
		Own.currentGoal(current, groups, focus)
		if Own.nearMoved then hit = true end
	end

	if Own.hereTick(c, px, py) then hit = true end

	if Own.viaTick(c, px, py) then hit = true end
	if hit then requestUpdate() end
end


function Own.arrivalOpen(s)
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if isArrivalGoal(goal) and goalApplies(goal) and not goalDone(s, g, goal) then return true end
	end
	return false
end


function Own.needsArrival()
	return guide ~= nil and current ~= nil and Own.arrivalOpen(current)
end

local function updateTicker()
	local was = loaded
	local need = false
	for i = 1, #tabs do
		use(tabs[i])
		if Own.needsArrival() then
			need = true
			break
		end
	end
	use(was or tabs[activeIndex])

	if not need then need = Spots.waypointGoal() ~= nil or (waypoint ~= nil and waypoint.areaCand ~= nil) or (guide ~= nil and current ~= nil and Own.nearPick[guide.steps[current]] ~= nil) or (waypoint ~= nil and waypoint.via ~= nil) end




	if not need then need = Own.hereQueued or Own.hereAllN > 0 or Own.hereOnN > 0 or Own.hereFlyN > 0 or Own.hereGatherN > 0 or Own.hereVendorN > 0 end
	if need and not ticker then
		ticker = ns.NewTicker(ARRIVAL_POLL, checkArrival)
	elseif not need and ticker then
		ticker:Cancel()
		ticker = nil
	end
end




Own.DIE_RADIUS = 40
function Own.backAlive()
	checkArrival()
	requestUpdate()
end
ns.RegisterEvent("PLAYER_ALIVE", Own.backAlive)
ns.RegisterEvent("PLAYER_UNGHOST", Own.backAlive)





local sigParts = {}

local function signature()
	local n = 0
	if current then


		n = n + 1
		sigParts[n] = Own.startGate(guide) and "gated" or Own.awayStart(guide) and "away" or "open"
		local goals = guide.steps[current].goals
		for g = 1, #goals do
			local goal = goals[g]
			local status, cur, max = goalStatus(current, g, goal, true)
			n = n + 1
			sigParts[n] = status
			n = n + 1
			sigParts[n] = cur and (cur .. "/" .. (max or "")) or "-"
			if goal.candidates then
				local c = chosen(goal)
				n = n + 1
				sigParts[n] = c and (tostring(c.npc) .. "@" .. c.map .. ":" .. c.x .. "," .. c.y) or "none"
			elseif goal.spots and Spots.chosen[goal] then

				n = n + 1
				sigParts[n] = "spot" .. (Spots.index(goal) or 0)
			elseif goal.t == "accept" and goal.quest then

				n = n + 1
				sigParts[n] = Own.acceptNotice(current, g, goal, status) and "notice" or "-"
			end

			if goal.t == "auction" or goal.gather then
				n = n + 1
				sigParts[n] = Own.materialSig(goal)
			end
		end
		local _, focus = stepGroups(current)
		n = n + 1
		sigParts[n] = "focus" .. tostring(focus)

		for _, s in ipairs(Own.marksOf().along) do
			if Own.alongListed(s) then
				for g, goal in ipairs(guide.steps[s].goals) do
					local status, cur, max = goalStatus(s, g, goal, true)
					n = n + 1
					sigParts[n] = "a" .. s .. ":" .. g .. ":" .. status .. ":" .. (cur and (cur .. "/" .. (max or "")) or "-")
				end
			end
		end

		for _, b in ipairs(Engine.GetBehind()) do
			n = n + 1
			sigParts[n] = "b" .. b.quest .. ":" .. b.step .. ":" .. b.goal
		end

		for _, q in ipairs(Own.pinList()) do
			for _, e in ipairs(Own.pinGoals(q)) do
				local status, cur, max = goalStatus(e[1], e[2], e[3], true)
				n = n + 1
				sigParts[n] = "p" .. e[1] .. ":" .. e[2] .. ":" .. status .. ":" .. (cur and (cur .. "/" .. (max or "")) or "-")
			end
		end
	end
	for i = #sigParts, n + 1, -1 do sigParts[i] = nil end
	return table.concat(sigParts, ",")
end




Own.VENDOR_TOWN = 250






function Own.repairsInTown(goal)
	local C = Compat()
	if not C.CanMerchantRepair() then return false end
	local c, px, py = C.GetPlayerWorldPosition()
	if not c then return false end
	local r2 = Own.VENDOR_TOWN * Own.VENDOR_TOWN
	for _, cand in ipairs(goal.candidates) do
		local cc, cx, cy = goalWorld(cand)
		if cc == c and (cx - px) ^ 2 + (cy - py) ^ 2 <= r2 then return true end
	end
	return false
end
















local function latch(kind, npc)
	if not (guide and current and player) then return false end
	local hit = false
	for pass = 1, 2 do
		local s = pass == 1 and current or computed
		if s and (pass == 1 or s ~= current) then
			local goals = guide.steps[s].goals
			for g = 1, #goals do
				local goal = goals[g]
				local ok = goal.t == kind and goalApplies(goal)
				if ok then
					if kind == "talk" then
						ok = goal.npc == npc and Own.talkCounts(goal)
					elseif kind == "sethome" then


						ok = not goal.location or Engine.IsSethomeInnkeeper(goal, npc)
					elseif kind == "train" and isProfessionTrain(goal) then
						ok = false
					elseif goal.candidates then
						ok = npc ~= nil and isCandidate(goal, npc) or kind == "vendor" and Own.repairsInTown(goal)
					elseif goal.npc then
						ok = goal.npc == npc
					elseif kind == "train" and goal.class then
						ok = Engine.IsClassTrainer(npc)
					end
				end
				if ok then
					local m = manualFor(guide.id, true)
					local key = s .. ":" .. g
					if not m[key] then
						m[key] = true
						hit = true
					end
				end
			end
		end
	end
	return hit
end









function Own.latchTurnin(questID)
	if not (guide and questID) then return false end
	local hit, found = false, false
	for pass = 1, 2 do
		local s = pass == 1 and current or computed
		if s and (pass == 1 or s ~= current) then
			for g, goal in ipairs(guide.steps[s].goals) do
				if goal.t == "turnin" and (goal.direct or goal.repeatable) and goal.quest == questID and goalApplies(goal) then
					found = true
					local m = manualFor(guide.id, true)
					local key = s .. ":" .. g
					if not m[key] then
						m[key] = true
						hit = true
					end
				end
			end
		end
	end
	local ahead = not found and computed and layoutOf(guide).turnins[questID]
	for _, e in ipairs(ahead or NONE) do
		if e.s >= computed and e.goal.repeatable and stepApplies(e.step) and not isSkipped(e.s) and goalApplies(e.goal) then
			local m = manualFor(guide.id, true)
			if not m[e.key] then
				m[e.key] = true
				hit = true
				break
			end
		end
	end
	if current and logReady then
		for s = current, #guide.steps do
			if Own.holdOnQuest(s, questID) then hit = true end
		end
	end
	return hit
end







function Own.roundHanded(s, q)
	local list = layoutOf(guide).turnins[q]
	if not list then return false end
	for i = 1, #list do
		local e = list[i]
		if e.s >= s and e.goal.repeatable and goalApplies(e.goal) then
			local m = manualFor(guide.id)
			return m ~= nil and m[e.key] ~= nil
		end
	end
	return false
end













function Own.holdOnQuest(s, q)
	local step = guide.steps[s]
	if not (step.when and Guides.Matches(step.only, player)) then return false end
	local state = ns.CharState()
	local held, skipped = state.when[guide.id], state.skipped[guide.id]
	if (held and held[s]) or (skipped and skipped[s]) then return false end
	local named = false
	for _, p in ipairs(step.when) do
		local mine = false
		if (p.k == "onquest" or p.k == "complete") and not p.neg then
			for _, x in ipairs(type(p.q) == "table" and p.q or { p.q }) do
				if x == q then mine = true end
			end
		end
		if mine then
			named = true
		elseif Own.predicateFails(step, p) then
			return false
		end
	end
	if not named then return false end
	local after, more = false, false
	for g, goal in ipairs(step.goals) do
		if goalApplies(goal) then
			if goal.t == "turnin" and goal.quest == q then
				after = true
			elseif after and goal.t ~= "note" and not goalDone(s, g, goal) then
				more = true
			end
		end
	end
	if not more then return false end
	if not held then
		held = {}
		state.when[guide.id] = held
	end
	held[s] = true
	return true
end


function Own.latchCast(spellID)
	if not (guide and spellID) then return false end
	local hit = false
	local function tick(s)
		local goals = guide.steps[s].goals
		for g, goal in ipairs(goals) do
			local result = goals[g + 1]
			local summoned = goal.t == "use" and goal.quest and result and result.t == "collect"
				and result.quest == goal.quest and result.oi == goal.oi
				and result.fromKind == "object" and (result.count or 1) == 1
				and Compat().GetItemSpellID(goal.item) == spellID and Compat().IsOnQuest(goal.quest)
				and not Own.goalSkipped(s, g) and not goalDone(s, g, goal)





			local handedOn = not summoned and goal.t == "use" and goal.quest and result and result.t == "complete"
				and result.quest == goal.quest and result.map ~= nil
				and Compat().GetItemSpellID(goal.item) == spellID and Compat().IsOnQuest(goal.quest)
				and not Own.goalSkipped(s, g) and not goalDone(s, g, goal)
			if goalApplies(goal) and ((goal.t == "cast" and goal.spell == spellID) or summoned or handedOn) then
				local m = manualFor(guide.id, true)
				local key = s .. ":" .. g
				if not m[key] then
					m[key] = (summoned or handedOn) and ("item-cast:" .. goal.quest) or true
					hit = true
				end
			elseif goal.t == "use" and not goal.quest and goal.item and goalApplies(goal) and Compat().GetItemSpellID(goal.item) == spellID then


				local j, feed = Own.useFeed(s, g)
				if j then
					local _, cur = goalDone(s, j, feed)
					Own.useHeld[guide.id .. ":" .. s .. ":" .. g] = { n = cur or 0, at = GetTime() }
					hit = true
				end
			end
		end
	end
	if current then tick(current) end
	if computed and computed ~= current then tick(computed) end
	for _, s in ipairs(Own.marksOf().along) do
		if s ~= current and s ~= computed and Own.alongListed(s) then tick(s) end
	end
	return hit
end

local lastEval = -math.huge
local pendingCompleted = {}
local pendingChoices = {}




















local ROUTE_TIE = 60
Own.NO_EXP = {}

local function routesTable()
	local s = ns.CharState()
	if type(s.routes) ~= "table" then s.routes = {} end
	return s.routes
end








local function routeOptions(from)
	local list = {}
	if not (from and from.nextChoices) then return list end
	if not player then refreshPlayer() end
	local level = player.level or 1
	for _, id in ipairs(from.nextChoices) do

		local g, exp = Guides.Get(id), Guides.ExperimentalOffer(from, id) and (Guides.Experimental(id) or Own.NO_EXP) or nil
		local stub = g == nil and exp ~= nil and Guides.ExperimentalLoadable(id)
		if stub then g = exp end
		if g and Guides.GuideMatches(g, player) and Own.optionHolds(from, id) then
			local top = exp and exp.topLevel or select(2, Guides.Levels(g, player.faction))
			list[#list + 1] = { guide = g, outleveled = (top ~= nil and level >= top), exp = exp, stub = stub }
		end
	end
	return list
end




local function rankRoutes(options)
	local here = ns.PlayerPoint()
	local best, k1, k2
	for _, o in ipairs(options) do
		local start = here and (o.exp and o.exp.start or Guides.Start(o.guide))
		o.seconds = start and ns.TravelCost(here, start) or nil
		local a = o.outleveled and 1 or 0
		local b = o.seconds and math.floor(o.seconds / ROUTE_TIE) or math.huge
		if not o.exp and (not best or a < k1 or (a == k1 and b < k2)) then best, k1, k2 = o, a, b end
	end
	return best
end



function Own.plainOptions(options)
	local n = 0
	for _, o in ipairs(options) do
		if not o.exp then n = n + 1 end
	end
	return n
end



function Own.doneIn(g)
	local C, done = Compat(), 0
	for _, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do
			if (goal.t == "accept" or goal.t == "turnin") and goal.quest and (questDone(goal.quest) or C.IsOnQuest(goal.quest)) then done = done + 1 end
		end
	end
	return done
end





function Own.allQuestsDone(g)
	local any = false
	for _, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) then
			for _, goal in ipairs(step.goals) do
				local t = goal.t
				if goal.quest and (t == "accept" or t == "turnin" or t == "complete") and not goal.optional and not goal.either
					and Guides.Matches(goal.only, player) then
					any = true
					if not questDone(goal.quest) then return false end
				end
			end
		end
	end
	if any then return true end
	return nil
end






function Engine.StartingGuide()
	if not player then refreshPlayer() end
	local first = ns.Get("behavior.skipGrey") and Guides.FirstGuide()
	local g = first and Guides.Get(first)
	if g and Own.doneIn(g) > 0 then return first end
	return Guides.Suggest()
end





function Engine.StartGuide()
	local id = Engine.StartingGuide()
	if not id then return nil end
	return Engine.OpenTab(id, true, true)
end





function Own.likeliestRoute(from)
	local best, bestDone = {}, -1
	for _, o in ipairs(routeOptions(from)) do
		if not o.exp then
			local done = Own.doneIn(o.guide)
			if done > bestDone then best, bestDone = { o }, done elseif done == bestDone then best[#best + 1] = o end
		end
	end
	if #best == 0 then return nil end
	return #best == 1 and best[1].guide.id or rankRoutes(best).guide.id
end






local function routeNext(from)
	if not from.nextChoices then return from.next, false end
	local options = routeOptions(from)
	local remembered = routesTable()[from.id]
	for _, o in ipairs(options) do
		if o.guide.id == remembered and not o.stub then return remembered, false end
	end
	if Own.plainOptions(options) == 0 then return nil, false end
	if #options == 1 then return options[1].guide.id, false end
	if ns.Get("behavior.routeChoice") == "recommended" then return rankRoutes(options).guide.id, false end
	return nil, true
end




local function choiceOffering(id)
	if not player then refreshPlayer() end
	for _, from in ipairs(Guides.OfferedBy(id)) do
		if Guides.GuideMatches(from, player) then
			local options = routeOptions(from)
			if #options >= 2 and Own.plainOptions(options) > 0 then return from end
		end
	end
	return nil
end












local classTrainers = { t = "train", class = true, candidates = {} }
local trainerClasses = {}
Own.TRAIN_LOOKAHEAD = 4

function ns.RegisterClassTrainers(list)
	if type(list) ~= "table" then return end
	local c = classTrainers.candidates
	for _, t in ipairs(list) do
		if type(t) == "table" and type(t.npc) == "number" and type(t.map) == "number" and type(t.x) == "number"
			and type(t.y) == "number" and type(t.classes) == "table" then
			c[#c + 1] = t
		end
	end
	picks[classTrainers] = nil
end



function ns.RegisterClassTrainerIds(byClass)
	if type(byClass) ~= "table" then return end
	for cls, ids in pairs(byClass) do
		if type(cls) == "string" and type(ids) == "table" then
			for _, id in ipairs(ids) do
				if type(id) == "number" then
					trainerClasses[id] = trainerClasses[id] or {}
					trainerClasses[id][cls] = true
				end
			end
		end
	end
end





function ns.RegisterClassTrainerTops(tops)
	if type(tops) ~= "table" then return end
	for npc, top in pairs(tops) do
		if type(npc) == "number" and type(top) == "number" then Own.trainerTop[npc] = top end
	end
	contextGen = contextGen + 1
end





Own.ROUTE_STEPS = 8
Own.ROUTE_TIE = 15
function Own.routePoints()
	local pts = {}
	local from = computed or current
	if not (guide and from) then return pts end
	local seen = 0
	for s = from, #guide.steps do
		local step = guide.steps[s]
		if stepApplies(step) then
			for g, goal in ipairs(step.goals) do
				if goalApplies(goal) and goal.map and goal.x and goal.y and not goalDone(s, g, goal) then
					pts[#pts + 1] = { map = goal.map, x = goal.x, y = goal.y, f = goal.f }
					break
				end
			end
			seen = seen + 1
			if seen >= Own.ROUTE_STEPS then break end
		end
	end
	return pts
end




function Own.routeDetour(here, pts, t, cost)
	local best, at_, a = nil, nil, here
	for i, b in ipairs(pts) do
		local ab, at, tb = cost(a, b), cost(a, t), cost(t, b)
		if ab and at and tb and (not best or at + tb - ab < best) then best, at_ = at + tb - ab, i end
		a = b
	end
	return best, at_
end








Own.ROUTE_PLANNED = 4
function Own.trainerOnRoute(list, tier)
	local here = ns.PlayerPoint()
	local pts = here and Own.routePoints()
	if not pts or #pts == 0 then return nil end
	local rough = {}
	for order, c in ipairs(list) do
		if tier[c] == tier[list[1]] then
			local d, leg = Own.routeDetour(here, pts, c, ns.DirectTravelCost)
			if d then rough[#rough + 1] = { c = c, d = d, leg = leg, order = order } end
		end
	end
	table.sort(rough, function(x, y)
		if x.d ~= y.d then return x.d < y.d end
		return x.order < y.order
	end)
	local best, bestCost
	for k = 1, math.min(Own.ROUTE_PLANNED, #rough) do
		local r = rough[k]
		local from = r.leg == 1 and here or pts[r.leg - 1]
		local to = pts[r.leg]
		local ab, at, tb = ns.TravelCost(from, to), ns.TravelCost(from, r.c), ns.TravelCost(r.c, to)
		r.cost = ab and at and tb and at + tb - ab or r.d
	end
	local planned = {}
	for k = 1, math.min(Own.ROUTE_PLANNED, #rough) do planned[#planned + 1] = rough[k] end
	table.sort(planned, function(x, y) return x.order < y.order end)
	for _, r in ipairs(planned) do
		if not best or r.cost < bestCost - Own.ROUTE_TIE then best, bestCost = r.c, r.cost end
	end
	return best
end













function Own.trainLevel(level) return level and level - level % 2 end
function Own.knownFlights()
	local Nav, n = ns.Nav, 0
	for _ in pairs(Nav and Nav.GetKnownTaxiNodes and Nav.GetKnownTaxiNodes() or {}) do n = n + 1 end
	return n
end
Own.trainPicks = false
function Own.trainerOnRouteKept(list, tier)
	local here = ns.PlayerPoint()
	local map = here and here.map
	local level = Own.trainLevel(player and player.level)
	local k = Own.trainPicks
	if not (k and k.guide == guide and k.level == level) then
		k = { guide = guide, level = level, flights = Own.knownFlights(), byMap = {} }
		Own.trainPicks = k
	end
	if Compat().IsOnTaxi() and k.last ~= nil then return k.last or nil end
	local hit = map and k.byMap[map]
	if hit == nil then
		hit = Own.trainerOnRoute(list, tier) or false
		if map then k.byMap[map] = hit end
	end
	k.last = hit
	return hit or nil
end
ns.RegisterEvent("TAXIMAP_CLOSED", function()
	local k = Own.trainPicks
	if k and Own.knownFlights() ~= k.flights then Own.trainPicks = false end
end)




function Engine.NearestClassTrainer(onRoute)
	if #classTrainers.candidates == 0 then return nil end
	if not player then refreshPlayer() end
	local p = pickFor(classTrainers)
	local t = p.list[p.i]
	if onRoute and t then t = Own.trainerOnRouteKept(p.list, p.tier) or t end
	if t then
		t.npcEnglish = t.npcEnglish or t.npcName
		t.npcName = ns.Names.Npc(t.npc) or t.npcEnglish
	end
	return t
end


function Engine.IsClassTrainer(npc)
	local classes = npc and trainerClasses[npc]
	if not classes then return false end
	if not player then refreshPlayer() end
	return classes[player.class] == true
end






function Engine.GuideTrainStop()
	local from = computed or current
	if not (guide and from) then return nil end
	local seen = 0
	for s = from, #guide.steps do
		local step = guide.steps[s]
		if stepApplies(step) then
			seen = seen + 1
			for g, goal in ipairs(step.goals) do
				if goal.t == "train" and goalApplies(goal) and (goal.class or (goal.npc and trainerClasses[goal.npc]))
					and not goalDone(s, g, goal) then
					return seen, step.title
				end
			end
		end
	end
	return false
end







function Own.routeTrainStop()
	local steps, title = Engine.GuideTrainStop()
	local was = loaded
	if steps or not guide or Own.leveling(guide) then return steps, title end
	for i = 1, #tabs do
		local t = tabs[i]
		if i ~= activeIndex and t.guide and Own.leveling(t.guide) then
			use(t)
			local ok, s, ti = pcall(Engine.GuideTrainStop)
			use(was or tabs[activeIndex])
			if ok and s then return s, ti end
		end
	end
	return steps, title
end














function Engine.TrainingAdvice()
	local steps, title = Own.routeTrainStop()
	if type(steps) == "number" then
		return { steps = steps, title = title, guide = true }
	end
	return { steps = steps, title = title, trainer = Engine.NearestClassTrainer(true) }
end



function Own.guideTrainsSoon()
	local n = Engine.GuideTrainStop()
	return n and n <= Own.TRAIN_LOOKAHEAD or false
end


local function checkTrainDue()
	local mode = ns.Get("behavior.trainReminder")
	local every = (mode == "1" and 1) or (mode == "2" and 2) or nil
	local level = player and player.level
	if not (every and level) or Own.trainChecked == level then return end
	Own.trainChecked = level
	local s = ns.CharState()
	local last = tonumber(s.classTrainLevel)
	if not last or last > level then
		s.classTrainLevel = level
		return
	end
	if level - last < every or (every == 2 and level % 2 == 1) or tonumber(s.trainDueShown) == level then return end
	if Own.guideTrainsSoon() then return end
	local t = Engine.NearestClassTrainer(true)
	if not t then return end
	s.trainDueShown = level
	ns.Fire("TRAIN_DUE", level, t)
end





local function noteClassTrainer(npc)
	if not Engine.IsClassTrainer(npc) then return end
	refreshPlayer()
	local s = ns.CharState()
	s.classTrainLevel = player.level or 1
	ns.Fire("CLASS_TRAINED", s.classTrainLevel)
end






function Own.nothingToTrain()
	local visit, level = tonumber(ns.CharState().classTrainVisit), player and player.level
	return visit ~= nil and level ~= nil and visit <= level and level - visit <= level % 2
end


local function resetLoaded(id, auto)


	if not auto then completedFired[id] = nil end
	if not Engine.TabIds()[id] then Own.withFeeders(id, true) end
	guide = Guides.Get(id)
	current, computed, pin, pinDone, aim, lastSig, passedUpTo = nil, nil, nil, nil, nil, nil, 0
	Own.skipQueue[id] = nil
	autoChain, sawIncomplete, placing = auto and true or false, false, GetTime() + PLACE_SECONDS
	Own.opened[id] = true
	Own.endOpen[id], Own.lastOpen[id], Own.leftTold[id] = nil, nil, nil
	tabsDirty = true
end





function Own.replaceTab(index, id, auto)
	use(tabs[index])
	sync()
	Own.rememberClosed(guide.id, index)
	resetLoaded(id, auto)
	pin, pinDone = Own.takeClosed(id)
end




Own.skipQueue = {}









function Own.queueSkips(s)
	local step = guide.steps[s]
	if not step or isSkipped(s) or not stepApplies(step) then return end
	local q = Own.skipQueue[guide.id]
	for g, goal in ipairs(step.goals) do
		local u = blocks(goal) and goalApplies(goal) and unavailableFor(goal)
		local a = u and (goal.quest and goal or layoutOf(guide).starters[goal] or Own.usedBy(goal))
		local quest = a and a.quest
		if quest and not (q and q.seen[quest]) and not goalDone(s, g, goal) then
			if not q then
				q = { from = s, skips = {}, seen = {} }
				Own.skipQueue[guide.id] = q
			end
			q.seen[quest] = true
			local text = u.reason == "level" and goal.t == "accept" and Own.waitText(s, u.accept) or unavailableText(u)
			q.skips[#q.skips + 1] = { quest = quest, title = questTitle(a), reason = u.reason, text = text }
		end
	end
end








function Own.waitText(s, a)
	if not Own.leveling(guide) or a.optional then return nil end
	local lvl = tonumber(a.minLevel) or 0
	local back = false
	if not guide.steps[s].feeder then
		local run = ns.Levels and ns.Levels.ForGuide and ns.Levels.ForGuide(guide.id, nil, s + 1)
		if run and run.to then back = run.to.level >= lvl else back = Own.lastWork(s) ~= nil end
	end
	if back then return L["Requires level %d: the guide comes back for it then"]:format(lvl) end
	return L["Requires level %d: kept for a later guide"]:format(lvl)
end












Own.groupAsked, Own.groupSaid = {}, {}
function Own.queueGroupSkips(from, to)
	local steps = guide.steps
	local said = Own.groupSaid[guide.id] or {}
	Own.groupSaid[guide.id] = said
	local last = math.min(to or #steps + 1, #steps + 1) - 1
	for s = from, last do
		local step = steps[s]
		local p = step and not step.along and Guides.Matches(step.only, player) and Own.whenFails(step)
		local q = p and p.k == "group" and not p.neg and p.q
		if q and not said[q] and not Own.groupAsked[q] and Own.groupAnswer(q) == "skip" and Own.groupOpen(step, q) then
			said[q] = true
			local queue = Own.skipQueue[guide.id]
			if not queue then
				queue = { from = s, skips = {}, seen = {} }
				Own.skipQueue[guide.id] = queue
			end
			if not queue.seen[q] then
				queue.seen[q] = true
				local one = ns.CharState().groupQuests[q] == "skip"
				queue.skips[#queue.skips + 1] = { quest = q, title = titleOfQuest(q), reason = "group",
					text = one and L["Group quest you chose to skip (Discovery, Group quests)"] or L["Group quest: Settings, Automation, Group quests skips them all"] }
			end
		end
	end
end









Own.lostSaid = {}
function Own.holdLost(from, to)
	local st, C = ns.CharState(), Compat()
	local answer = ns.Get("behavior.lostQuests")
	local mine = st.lostQuests and st.lostQuests[guide.id]
	local held = false
	for s = from, to - 1 do
		local step = guide.steps[s]
		if stepApplies(step) and not isSkipped(s) then
			for g, goal in ipairs(step.goals) do
				local q = goal.quest
				if goal.t == "accept" and q and blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal)
					and Own.removed[q] and not C.IsOnQuest(q) and not questDone(q) and not Own.questSkipped(q) then


					local a = Own.wasFailed[q] and "back" or answer
					Own.wasFailed[q] = nil
					if a == "back" or a == "skip" then
						Own.removed[q] = nil
						Own.lostSaid[#Own.lostSaid + 1] = { q, questTitle(goal), a }
						if a == "skip" then
							if type(st.skippedQuests) ~= "table" then st.skippedQuests = {} end
							st.skippedQuests[q] = true
							held = true
						end
					else
						if not mine then
							st.lostQuests = st.lostQuests or {}
							mine = st.lostQuests[guide.id] or {}
							st.lostQuests[guide.id] = mine
						end
						mine[q] = math.max(mine[q] or 0, to)
						held = true
					end
				end
			end
		end
	end
	return held
end



function Own.pruneLost()
	local all = ns.CharState().lostQuests
	local mine = all and all[guide.id]
	if not mine then return end
	local C = Compat()
	for q in pairs(mine) do
		if C.IsOnQuest(q) or questDone(q) or Own.questSkipped(q) then mine[q] = nil end
	end
	if not next(mine) then all[guide.id] = nil end
	if not next(all) then ns.CharState().lostQuests = nil end
end



function Own.takesItself(q)
	for _, e in ipairs(layoutOf(guide).accepts[q] or NONE) do
		if Guides.Matches(e.step.only, player) and Guides.Matches(e.goal.only, player) then return true end
	end
	return false
end





function Own.handInAhead(q, from)
	from = from or computed or 1
	for _, t in ipairs(layoutOf(guide).turnins[q] or NONE) do
		if t.s >= from and not t.goal.direct and stepApplies(t.step) and not isSkipped(t.s) and Guides.Matches(t.goal.only, player) then return t end
	end
	return nil
end










function Own.retakeAsk()
	local st = ns.CharState()
	local left = st.heldLeft
	if type(left) ~= "table" then return end
	local C = Compat()
	for q in pairs(left) do
		if type(q) ~= "number" or C.IsOnQuest(q) or questDone(q) or Own.questSkipped(q) then
			left[q] = nil
		elseif not Own.takesItself(q) then
			local t = Own.handInAhead(q)
			if t then
				left[q] = nil
				local a = ns.Get("behavior.lostQuests")
				if a == "back" or a == "skip" then
					Own.lostSaid[#Own.lostSaid + 1] = { q, questTitle(t.goal), a }
					if a == "skip" then
						if type(st.skippedQuests) ~= "table" then st.skippedQuests = {} end
						st.skippedQuests[q] = true
					else
						Own.retake(q)
					end
				else
					st.lostQuests = st.lostQuests or {}
					local mine = st.lostQuests[guide.id] or {}
					st.lostQuests[guide.id] = mine
					mine[q] = math.max(mine[q] or 0, computed or 1)
				end
			end
		end
	end
	if not next(left) then st.heldLeft = nil end
end








function Own.retake(q)
	local idx = Own.feederIndex(guide.base or guide)
	local from = idx.first[q]
	if not from then return end
	local level = 1
	for _, e in ipairs(idx.goals[q] or NONE) do
		if e.id == from.id and e.goal.t == "accept" then
			level = tonumber(e.goal.minLevel) or 1
			break
		end
	end
	Own.waitList(true)[q] = { level = level, guide = from.id }
	local id = guide.id
	ns.After(0, function() Own.safely("replan", id, Own.replan, id) end)
end







function Own.retakeWants(q)
	if guide == nil or not computed or Own.questSkipped(q) or questDone(q) or Compat().IsOnQuest(q) then return false end
	if (ns.Party and ns.Party.HoldsQuest(q)) or Own.takesItself(q) or Own.logRoom() < 1 then return false end
	local t = Own.handInAhead(q, 1)
	return t ~= nil and Own.groupPending(t.step) ~= q
end



































Own.endOpen = {}
Own.lastOpen = {}


function Own.sawOpen(id, s)
	if not s then return end
	local seen = Own.lastOpen[id]
	if not seen then
		seen = {}
		Own.lastOpen[id] = seen
	end
	seen[s] = true
end
function Own.wasOpen(id, s)
	local seen = Own.lastOpen[id]
	return seen ~= nil and s ~= nil and seen[s] == true
end
Own.leftTold = {}
Own.pendingEnds, Own.pendingContinued = {}, {}

function Own.leveling(g)
	return g ~= nil and not Own.everyStep(g)
end

function Own.endAsks(g)
	return Own.leveling(g) and ns.Get("behavior.guideEnd") ~= "continue"
end








function Own.lastWork(after, forAll, uncarried)
	local steps = guide.steps
	for s = #steps, after + 1, -1 do
		local step = steps[s]
		if not step.along and not step.via and stepApplies(step) and not (forAll and Own.forSome(step)) then
			for _, goal in ipairs(step.goals) do
				if goal.t ~= "note" and not goal.optional and not (uncarried and goal.carriedTo) and goalApplies(goal) then return s end
			end
		end
	end
	return nil
end







function Own.someOnly(only)
	return type(only) == "table" and ((type(only.classes) == "table" and #only.classes > 0) or (type(only.races) == "table" and #only.races > 0))
end
Own.ALL_CLASSES = 1503
function Own.classQuest(q)
	local Q = ns.QuestDB
	local r = q and Q and Q.IsLoaded and Q.IsLoaded() and Q.QuestRecord(q)
	local mask = r and r[Q.F.CLASSES]
	if not mask then return false end
	local band = bit and bit.band
	return not band or band(mask, Own.ALL_CLASSES) ~= Own.ALL_CLASSES
end





function Own.optionalClass(q)
	local list, R = ns.ClassQuestList, ns.ClassRewards
	if not (list and list.OptionalQuest and list.OptionalQuest(q)) then return false end
	if R and R.quests and R.quests[q] then return true end
	return Own.classQuest(q)
end
function Own.forSome(step)
	if Own.someOnly(step.only) then return true end
	local any = false
	for _, goal in ipairs(step.goals) do
		if goal.t ~= "note" and not goal.optional and goalApplies(goal) then
			if not (Own.someOnly(goal.only) or Own.classQuest(goal.quest)) then return false end
			any = true
		end
	end
	return any
end






function Own.endHolds(last)
	if last == nil or isSkipped(last) or not Own.endWorkDone(last) then return false end
	if last == current then return stepDone(last) end
	return Own.endDoneAhead(last)
end










function Own.stepsLeft(last, held)
	local n = 0
	for s = computed, #guide.steps do
		local step = guide.steps[s]
		if s ~= last and stepApplies(step) and not step.along and not isSkipped(s) and (not stepDone(s) or (held and s == computed)) then
			local carried = false
			for g, goal in ipairs(step.goals) do
				if Own.holds(s, goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(s, g, goal) then
					carried = goal.carriedTo ~= nil
					if not carried then break end
				end
			end
			if not carried then n = n + 1 end
		end
	end
	return n
end


function Own.noteEnd()
	if placing or not Own.leveling(guide) then return end

	local asks = Own.endAsks(guide)



	local held = computed and stepDone(computed) and (Own.levelHold() == computed or Own.partyHold(computed))
	local id, steps = guide.id, guide.steps
	local ends = ns.CharState().guideEnds




	local last = Own.lastWork(0, true, true)
	if computed then
		if not (asks or ends[id]) then return end

		if asks then Own.endOpen[id] = true end
		local holds = Own.endHolds(last)








		if ends[id] then
			local old = ns.CharState().guideEndsOld
			local left = holds and old and old[id] and Own.stepsLeft(last, held) or 0
			if old then old[id] = nil end
			if not holds or left > 0 then
				ends[id] = nil
				Own.sawOpen(id, last)
				if left > 0 then Own.leftTold[id] = last end
			end
			return
		end
		if not asks then return end







		local waits = last ~= nil and computed > last and Own.lastWork(computed - 1, false, true) ~= nil
		if waits or not holds then
			Own.sawOpen(id, last)



			if holds then Own.leftTold[id] = last else Own.leftTold[id] = nil end
			return
		end

		if held and computed == last then return end




		local left = Own.stepsLeft(last, held)
		if left > 0 then
			if Own.wasOpen(id, last) and Own.leftTold[id] ~= last then
				local nextId, asks = routeNext(guide)
				if nextId and not Guides.Get(nextId) then nextId = nil end
				Own.pendingEnds[#Own.pendingEnds + 1] = { guideId = id, left = left, live = computed, next = nextId, choose = asks or nil }
			end
			Own.sawOpen(id, last)
			Own.leftTold[id] = last
			return
		end
		if not Own.wasOpen(id, last) then return end
	elseif not asks or ends[id] or not Own.endOpen[id] then
		return
	end
	ends[id] = true
	if ns.CharState().guideEndsOld then ns.CharState().guideEndsOld[id] = nil end
	Own.endPending()
	local undone = 0
	for s = computed or #steps + 1, #steps do
		if stepApplies(steps[s]) and not isSkipped(s) and not stepDone(s) then undone = undone + 1 end
	end
	local nextId, asks = routeNext(guide)
	if nextId and not Guides.Get(nextId) then nextId = nil end
	Own.pendingEnds[#Own.pendingEnds + 1] = { guideId = id, undone = undone, live = computed, next = nextId, choose = asks or nil }
end







function Engine.CarriedQuests(id)
	local g = id and Guides.Get(id)
	local out = {}
	if not (g and player) then return out end
	local C, seen = Compat(), {}
	for _, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) then
			for _, goal in ipairs(step.goals) do
				local q = goal.quest
				if goal.carriedTo and q and not seen[q] and Guides.Matches(goal.only, player) and C.IsOnQuest(q) and not questDone(q) then
					seen[q] = true
					out[#out + 1] = { quest = q, title = questTitle(goal), guideId = goal.carriedTo }
				end
			end
		end
	end
	return out
end





function Own.titlesIn(id, want, into)
	local def = Guides.Get(id)
	if not def then return end
	local had = rawget(def, "steps") ~= nil
	for _, step in ipairs(def.steps or NONE) do
		for _, goal in ipairs(step.goals) do
			local q = goal.quest
			if q and want[q] and goal.title and not into[q] then into[q] = goal.title end
		end
	end
	if not had and not Engine.TabIds()[id] then Guides.Release(id) end
end









function Engine.WaitingQuests(id, toId)
	local out = {}
	local t = id and Own.pruneWaits()
	if not t then return out end
	local to = toId and Guides.Get(toId)
	local taken = {}
	for _, step in ipairs(to and to.steps or NONE) do
		for _, goal in ipairs(step.feeder and step.goals or NONE) do
			if goal.t == "accept" and goal.quest and t[goal.quest] then taken[goal.quest] = true end
		end
	end
	local qs, byGuide = {}, {}
	for q, w in pairs(t) do
		if w.guide == id or taken[q] then
			qs[#qs + 1] = q
			if type(w.guide) == "string" then
				byGuide[w.guide] = byGuide[w.guide] or {}
				byGuide[w.guide][q] = true
			end
		end
	end
	table.sort(qs)
	local named = {}
	for gid, want in pairs(byGuide) do Own.titlesIn(gid, want, named) end
	for i, q in ipairs(qs) do
		out[i] = { quest = q, title = titleOfQuest(q, named), level = tonumber(t[q].level) or 0, next = taken[q] or false }
	end
	return out
end



local function evaluateLoaded(active)
	if not guide then
		current, computed, pin = nil, nil, nil
		if active and waypoint ~= nil then
			waypoint = nil
			ns.Fire("WAYPOINT_CHANGED", nil)
		end
		return
	end


	local gate = Own.startGate(guide)
	local wasComputed = computed
	Own.pruneLost()

	if logReady and not gate then Own.retakeAsk() end
	Own.pruneWaits()
	computed = gate and gate.step or computeCurrent()

	if not gate and Own.settlePending(wasComputed, computed) then computed = computeCurrent() end

	local wasPlacing = placing
	if placing and (logReady or GetTime() >= placing) then placing = nil end
	local placed = wasPlacing and not placing


	if not (gate or wasPlacing) and computed and wasComputed and computed < wasComputed and Own.holdLost(computed, wasComputed) then
		computed = computeCurrent()
		lastSig = nil
	end






	local passed = (computed or #guide.steps + 1) - 1
	local stored = passed > passedUpTo and latchPassed(passedUpTo + 1, passed)
	stored = Own.latchCaughtUp(passed) or stored
	passedUpTo = passed
	while stored and not gate do
		computed = computeCurrent()
		passed = (computed or #guide.steps + 1) - 1
		stored = passed > passedUpTo and latchPassed(passedUpTo + 1, passed)
		passedUpTo = passed
	end
	if computed then
		sawIncomplete = true
		Own.startWaits(computed)
	end







	local oldPin = pin
	if pin and guide.steps[pin] and Own.numbersOf(guide).hidden[pin] then
		local s = pin
		repeat s = nextApplicable(s) until not s or Own.lookable(s)
		pin = s
	end
	if pin and ((computed and pin == computed) or not Own.lookable(pin)) then pin = nil end
	if pin then
		local done = stepDone(pin)
		if done and not pinDone then
			latchPassed(pin, pin)
			pin = nextOpen(pin, (computed and computed > pin) and computed or nil)
			pinDone = pin and stepDone(pin) or nil
		else
			pinDone = done
		end
	end

	local newCurrent = pin or computed
	local changed = newCurrent ~= current



	if newCurrent then latchInStep(newCurrent, newCurrent == computed) end
	if pin and computed then latchInStep(computed, true) end







	if active and not wasPlacing then
		if wasComputed and (not computed or computed > wasComputed) then
			Own.queueSkips(wasComputed)
			Own.queueGroupSkips(wasComputed, computed)
		end
		if oldPin and pin ~= oldPin and oldPin ~= wasComputed and (not newCurrent or newCurrent > oldPin) then Own.queueSkips(oldPin) end
		local q = Own.skipQueue[guide.id]
		if q and not pin then
			Own.skipQueue[guide.id] = nil
			ns.Fire("STEP_SKIPPED", q.from, newCurrent, q.skips)

			if not changed then lastSig = nil end
		end
	end
	if changed then
		current = newCurrent


		if not (aim and (Own.alongOf(aim) or Own.hereOf(aim))) then aim = nil end
		if active then Own.hereDirty = true end






		if current then
			local c, px, py
			for _, goal in ipairs(guide.steps[current].goals) do
				Own.outside[goal] = nil
				if goal.candidates then picks[goal] = nil end
				if goal.spots and Spots.chosen[goal] then
					if px == nil then c, px, py = Compat().GetPlayerWorldPosition() end
					if c then Spots.repick(goal, c, px, py) end
				end
			end
		end
		lastSig = signature()
		tabsDirty = true
		if active then ns.Fire("STEP_CHANGED", current) end
	else
		local sig = signature()
		if sig ~= lastSig then
			lastSig = sig
			tabsDirty = true
			if active and current then ns.Fire("STEP_UPDATED", current) end
		end
	end

	if active then
		local wp = findWaypoint()
		if not sameWaypoint(wp, waypoint) then
			waypoint = wp
			ns.Fire("WAYPOINT_CHANGED", wp)
		end
	end


	if not current and not Engine.SkippedOut() then
		local id = guide.id
		if not completedFired[id] then
			completedFired[id] = true
			Own.endPending()



			if not (Own.passedWhole[id] and Own.allQuestsDone(guide) == false) then
				ns.CharState().guideDone[id] = true
			end
			if active then
				ns.Fire("GUIDE_COMPLETED", id)
			else
				pendingCompleted[#pendingCompleted + 1] = id
			end






			local through = Own.placedThrough[id]
			Own.placedThrough[id] = nil
			local mayChain = (autoChain or sawIncomplete or through) and (through or not Own.endAsks(guide))
			local nextId, asks = routeNext(guide)
			if through and asks then nextId, asks = Own.likeliestRoute(guide), false end
			if mayChain and asks then pendingChoices[#pendingChoices + 1] = id end



			local again = through and not Own.chainSeen[nextId] and nextId ~= id
			if mayChain and nextId and Guides.Get(nextId) and (again or not completedFired[nextId]) and not tabIndexOf(nextId) then
				if through then
					Own.chainSeen[id] = true
					completedFired[nextId] = nil
					if active then Own.placedChain[#Own.placedChain + 1] = id end
				end
				Own.opened[id] = nil

				if not through and Own.leveling(guide) then
					ns.CharState().guideEnds[id] = true
					if ns.CharState().guideEndsOld then ns.CharState().guideEndsOld[id] = nil end
					Own.pendingContinued[#Own.pendingContinued + 1] = { id, nextId, Engine.CarriedQuests(id) }
				end
				resetLoaded(nextId, true)
				persist()
				if active then ns.Fire("GUIDE_CHANGED", nextId) end
				evaluateLoaded(active)
				return
			end
		end
	end
	Own.noteEnd()



	if placed then
		local opened = Own.opened[guide.id]
		local chain = Own.placedChain
		Own.chainSeen, Own.placedChain, Own.opened[guide.id] = {}, {}, nil
		if active and opened then ns.Fire("GUIDE_PLACED", guide.id, computed, chain) end
	end
end



function Own.startWaits(s)
	local goals = guide.steps[s].goals
	local ready = true
	for g = 1, #goals do
		local goal = goals[g]
		if goal.t == "wait" and goalApplies(goal) and not Own.waitStart[goal] and ready then
			Own.waitStart[goal] = GetTime()
		end
		if ready and Own.holds(s, goal) and goalApplies(goal) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then ready = false end
	end
end



function Own.watchWait()
	if Own.waitTimer or not (guide and computed and guide.steps[computed]) then return end
	for g, goal in ipairs(guide.steps[computed].goals) do
		if goal.t == "wait" and Own.waitStart[goal] and not checked(computed, g) and not goalDone(computed, g, goal) then
			Own.waitTimer = true
			ns.After(1, function()
				Own.waitTimer = false
				requestUpdate()
			end)
			return
		end
	end
end





function Own.watchHearth()
	if Own.hearthTimer or not (guide and current and guide.steps[current]) then return end
	local wait
	for g, goal in ipairs(guide.steps[current].goals) do
		if goal.t == "hearth" and goalApplies(goal) and not goalDone(current, g, goal) then
			local w = Own.hearthWait(goal)
			if w and w > 0 and (not wait or w < wait) then wait = w end
		end
	end
	if not wait then return end
	local nextIn = wait % 60
	if nextIn < 0.5 then nextIn = 60 end
	Own.hearthTimer = true
	ns.After(math.min(nextIn, wait) + 0.1, function()
		Own.hearthTimer = false
		requestUpdate()
	end)
end




function Engine.Outgrown(g, p)
	local _, top = Guides.Levels(g, p.faction)
	if not top then return false end
	local level = p.level or 1
	if g.category ~= "Class" then return level >= top + Engine.OUTGROWN end
	if level < top + Engine.CLASS_OUTGROWN then return false end
	for _, r in ipairs(g.reward or {}) do
		if r.spell and not ns.Compat.KnowsSpell(r.spell, r.spellName) then return false end
	end
	return true
end



Own.backgroundTabsDirty = false
local function evaluate()
	lastEval = GetTime()
	generation = generation + 1
	refreshPlayer()
	if not Compat().InCombat() then
		for i = 1, #tabs do
			if i ~= activeIndex then
				use(tabs[i])
				evaluateLoaded(false)
			end
		end
	elseif #tabs > 1 then
		Own.backgroundTabsDirty = true
	end
	useActive()
	evaluateLoaded(true)
	Own.watchHearth()
	Own.watchWait()
	Own.progressQueue()


	local mayPass = placing and autoChain and Own.opened[guide and guide.id or ""] and ns.Get("behavior.skipGrey")
	if guide and not outleveled[guide.id] and not mayPass and Engine.Outgrown(guide, player) then
		outleveled[guide.id] = true
		local suggested = Guides.Suggest()



		local nextId = suggested and suggested ~= guide.id and Engine.NextGuide(guide.id)
		if nextId and nextId ~= suggested and ns.RoutePlan then
			local far, near = ns.RoutePlan.LeftBehind(suggested), ns.RoutePlan.LeftBehind(nextId)
			if far and near and far.n > near.n then suggested = nextId end
		end
		ns.Fire("GUIDE_OUTLEVELED", guide.id, suggested ~= guide.id and suggested or nil)
	end
	checkTrainDue()






	if (Own.hereDirty or Own.hereGuide ~= guide) and not Own.hereQueued then
		Own.hereQueued = true
		ns.After(0, Own.hereLater)
	end
	updateTicker()
	if #pendingCompleted > 0 then
		local list = pendingCompleted
		pendingCompleted = {}
		for i = 1, #list do ns.Fire("GUIDE_COMPLETED", list[i]) end
	end
	if tabsDirty then fireTabs() end
	if #pendingChoices > 0 then
		local list = pendingChoices
		pendingChoices = {}
		for i = 1, #list do ns.Fire("ROUTE_CHOICE", list[i]) end
	end
	if #Own.pendingContinued > 0 then
		local list = Own.pendingContinued
		Own.pendingContinued = {}
		for i = 1, #list do ns.Fire("GUIDE_CONTINUED", list[i][1], list[i][2], list[i][3]) end
	end
	if #Own.pendingEnds > 0 then
		local list = Own.pendingEnds
		Own.pendingEnds = {}
		for i = 1, #list do ns.Fire(list[i].left and "GUIDE_STEPS_LEFT" or "GUIDE_END", list[i].guideId, list[i]) end
	end


	if #Own.lostSaid > 0 then
		local list = Own.lostSaid
		Own.lostSaid = {}
		for _, e in ipairs(list) do
			if e[3] == "skip" then
				ns.Print(L["%s is no longer in your quest log: the guide skips it and what follows."]:format(ns.Quoted(e[2])))
				ns.Fire("PLAYER_SKIPPED_QUEST", e[1], e[2])
			else
				ns.Print(L["%s is no longer in your quest log: the guide goes back for it."]:format(ns.Quoted(e[2])))
			end
		end
	end
end

local scheduled = false
local function flush()
	scheduled = false
	evaluate()
end

requestUpdate = function()
	ns.NewMoment()
	if scheduled or #tabs == 0 or not ns.IsLoggedIn() then return end
	scheduled = true
	local wait = lastEval + MIN_INTERVAL - GetTime()
	ns.After(wait > 0 and wait or 0, flush)
end
Engine.RequestUpdate = requestUpdate





local function announceActive()
	generation = generation + 1
	if not player then refreshPlayer() end
	local was = Own.stepFollows
	Own.stepFollows = guide ~= nil
	ns.Fire("GUIDE_CHANGED", guide and guide.id or nil)
	Own.stepFollows = was
	if guide then ns.Fire("STEP_CHANGED", current) end
	waypoint = findWaypoint()
	ns.Fire("WAYPOINT_CHANGED", waypoint)
end
function Engine.StepChangeFollows() return Own.stepFollows == true end









function Engine.OpenTab(id, activate, auto)
	if id and not Engine.TabIds()[id] then Own.withFeeders(id, true) end
	local g = id and Guides.Get(id)
	if not g or not ns.IsLoggedIn() then return nil end
	local open = tabIndexOf(id)
	if open then
		if activate ~= false then Engine.SelectTab(open) end
		return open
	end
	if #tabs >= MAX_TABS then return nil end
	local tab = { guide = g, passedUpTo = 0, autoChain = auto and true or false, sawIncomplete = false, placing = GetTime() + PLACE_SECONDS }

	tab.pin, tab.pinDone = Own.takeClosed(id)

	completedFired[id] = nil
	Own.opened[id] = true
	Own.endOpen[id], Own.lastOpen[id], Own.leftTold[id] = nil, nil, nil
	tabs[#tabs + 1] = tab
	local index = #tabs
	tabsDirty = true
	if activate ~= false or activeIndex == 0 then
		activeIndex = index
		useActive()
		persist()
		ns.Fire("GUIDE_CHANGED", id)
	else
		persist()
	end
	evaluate()
	return index
end






function Engine.ReloadTab(id)
	local index = id and tabIndexOf(id)
	if not index then return nil end
	Own.withFeeders(id, true)
	local g = Guides.Get(id)
	if not g then return nil end
	if g == tabs[index].guide then return index end
	tabs[index] = { guide = g, passedUpTo = 0, autoChain = false, sawIncomplete = false, placing = GetTime() + PLACE_SECONDS }
	completedFired[id] = nil
	Own.opened[id] = true
	Own.endOpen[id], Own.lastOpen[id], Own.leftTold[id] = nil, nil, nil

	loaded = nil
	useActive()
	tabsDirty = true
	persist()
	if index == activeIndex then ns.Fire("GUIDE_CHANGED", id) end
	evaluate()
	return index
end

function Engine.SelectTab(index)
	if type(index) ~= "number" or not tabs[index] or index == activeIndex then return end
	activeIndex = index
	useActive()
	persist()
	tabsDirty = true
	announceActive()
	evaluate()
end







function Engine.CloseTab(index, quiet)
	if type(index) ~= "number" or not tabs[index] then return end
	sync()
	local tab = table.remove(tabs, index)
	if not quiet then Own.rememberClosed(tab.guide.id, index) end
	tabsDirty = true
	if index == activeIndex then
		activeIndex = math.min(index, #tabs)
		useActive()
		persist()
		announceActive()
	else
		if index < activeIndex then activeIndex = activeIndex - 1 end
		persist()
	end
	evaluate()
	if not quiet then ns.Fire("TAB_CLOSED", tab.guide.id) end
end



function Engine.ClosedTabs()
	local out, openIds = {}, Engine.TabIds()
	for _, c in ipairs(Own.closed) do
		local g = Guides.Get(c.id)
		if g and not openIds[c.id] then out[#out + 1] = { guideId = c.id, title = g.title, at = c.at } end
	end
	return out
end





function Engine.ReopenClosedTab(id)
	if not ns.IsLoggedIn() or #tabs >= MAX_TABS then return nil end
	for _, c in ipairs(Engine.ClosedTabs()) do
		if id == nil or c.guideId == id then
			local index = Engine.OpenTab(c.guideId)
			if index and c.at and c.at < index then
				Engine.MoveTab(index, c.at)
				index = math.max(c.at, 1)
			end
			return index
		end
	end
	return nil
end

function Engine.MoveTab(from, to)
	if type(from) ~= "number" or type(to) ~= "number" or not tabs[from] then return end
	if to < 1 then to = 1 elseif to > #tabs then to = #tabs end
	if from == to then return end
	local activeTab = tabs[activeIndex]
	local tab = table.remove(tabs, from)
	table.insert(tabs, to, tab)
	for i = 1, #tabs do
		if tabs[i] == activeTab then activeIndex = i end
	end
	persist()
	fireTabs()
end







function Engine.GetGuideState(id)
	local g = id and Guides.Get(id)
	if not g then return nil end
	if not player then refreshPlayer() end
	local open = tabIndexOf(id)
	local done, total
	local finished = completedFired[id]
	if open then
		local was = loaded
		use(tabs[open])
		done, total = progressLoaded()
		finished = finished or (computed == nil and not Engine.SkippedOut())
		use(was or tabs[activeIndex])
	else
		local s = ns.CharState()
		local saved, ends = s.guideDone, s.guideEnds
		finished = finished or (type(saved) == "table" and saved[id] == true)
			or (type(ends) == "table" and ends[id] == true)
	end
	if finished and not (Own.passedWhole[id] and Own.allQuestsDone(g) == false) then return "done", done, total end
	local s = ns.CharState()
	local started = type(s.flags.started) == "table" and s.flags.started[id]
	if open or started or s.manual[id] or s.skipped[id] then return "started", done, total end
	return "new", done, total
end





function Engine.GetGuide() return guide end



function Engine.GuideKind()
	local K = ns.GuideKinds
	return K and guide and K.Of(guide) or "leveling"
end








function Engine.SkillBar()
	local K = ns.GuideKinds
	local first, second = nil, nil
	if guide and K then first, second = K.SkillLine(guide) end
	if not first then return nil end
	local C = Compat()
	local level = UnitLevel and UnitLevel("player") or 0
	local pair = second ~= nil
	local function bar(line)
		local rank, max = C.GetSkillRank(line)
		local out = { line = line, rank = rank or 0, max = max }
		for s = current or 1, #(guide.steps or {}) do
			local step = guide.steps[s]
			if stepApplies(step) then
				local trains = {}
				for _, g in ipairs(step.goals or {}) do
					if g.t == "train" then trains[#trains + 1] = g.skillLine or false end
				end
				local mine = not pair or #trains == 0 and line == first
				for _, tl in ipairs(trains) do
					if tl == line then mine = true end
				end
				for _, g in ipairs(step.goals or {}) do
					if not out.next and type(g.untilSkill) == "number" and g.untilSkill > out.rank and (not pair or g.skillLine == line) then
						out.next = g.untilSkill
					end
					if not out.next and pair and g.t == "skill" and g.skillLine == line and type(g.level) == "number" and g.level > out.rank then
						out.next = g.level
					end
					if not out.gate and mine and g.t == "level" and type(g.level) == "number" and g.level > level then
						out.gate = { step = s, level = g.level, title = #trains > 0 and step.title or nil }
					end
				end
			end
			if out.next and out.gate then break end
		end
		return out
	end
	return bar(first), second and bar(second) or nil
end





Engine.KindModels = Engine.KindModels or {}
function Engine.KindModel(region, view, kind)
	local f = Engine.KindModels[region]
	if not f then return nil end
	return f(view, kind or Engine.GuideKind())
end



Engine.KindAccess = {
	guide = function() return guide end,
	current = function() return current end,
	player = function()
		if not player then refreshPlayer() end
		return player
	end,
	stepApplies = function(step) return stepApplies(step) end,
	goalApplies = function(goal) return goalApplies(goal) end,
	goalDone = function(s, g, goal) return goalDone(s, g, goal) end,
	skillRank = function(goal) return skillRank(goal) end,
	skillName = function(goal) return skillName(goal) end,
	rankCap = function(goal) return rankCap(goal) end,
	craftsFrom = function(goal, start, k) return Own.craftsFrom(goal, start, k) end,
	chosen = function(goal) return chosen(goal) end,
	farm = function(goal) return Own.farmView(goal) end,
	needOf = function(goal) return Own.needOf(goal) end,
	materialWay = function(goal) return Own.materialWay(goal) end,
	sectionOf = function(s) return Own.sectionOf(s) end,
	generation = function() return generation end,
}






function Engine.SetGuide(id)
	if id ~= nil and not Guides.Get(id) then return false end
	if not ns.IsLoggedIn() then
		local s = ns.CharState()
		local list = type(s.tabs) == "table" and s.tabs or {}
		local a = math.min(math.max(tonumber(s.activeTab) or 1, 1), #list + 1)
		if id then
			list[a] = id
		else
			table.remove(list, a)
			a = math.min(a, #list)
		end
		s.tabs, s.activeTab, s.guide = list, a > 0 and a or nil, list[a]
		return true
	end
	if id == nil then
		if activeIndex > 0 then Engine.CloseTab(activeIndex) end
		return true
	end
	if guide and guide.id == id then
		evaluate()
		return true
	end
	local open = tabIndexOf(id)
	if open then
		Engine.SelectTab(open)
	elseif activeIndex == 0 then
		Engine.OpenTab(id)
	else
		Own.replaceTab(activeIndex, id, false)
		persist()
		ns.Fire("GUIDE_CHANGED", id)
		evaluate()
	end
	return true
end








function Own.onZone(g, goal)
	if not (g.zone and goal.map == g.zone and goal.x and goal.y) then return nil end
	local x, y = goal.x, goal.y
	if goal.f then
		local C = Compat()
		local c, wx, wy = C.MapToWorld(goal.map, goal.x, goal.y, goal.f)
		if c then x, y = C.WorldToMap(c, wx, wy, goal.map) end
	end
	if x and y then return { x = x, y = y } end
	return nil
end


local function stepFocus(g, step)
	for _, goal in ipairs(step.goals) do
		local f = Own.onZone(g, goal)
		if f then return f end
	end
	return nil
end


Own.focusCache = setmetatable({}, { __mode = "k" })
local function zoneFocus(g)
	local f = Own.focusCache[g]
	if f == nil then
		f = false
		for _, step in ipairs(g.steps) do
			f = stepFocus(g, step) or false
			if f then break end
		end
		Own.focusCache[g] = f
	end
	return f or nil
end





function Engine.GuideFocus(id)
	local g = id and Guides.Get(id)
	if not g then return nil end
	local open = tabIndexOf(id)
	local t = open and tabs[open]
	local step = t and t.computed ~= nil and t.current and g.steps[t.current]
	local f = step and stepFocus(g, step) or zoneFocus(g)
	if not f then return nil end
	return f.x, f.y
end





function Own.followsOn(g)
	local first
	for _, id in ipairs(g.nextChoices or { g.next }) do
		local nxt = not Guides.ExperimentalOffer(g, id) and Guides.Get(id)
		if nxt and Guides.GuideMatches(nxt, player) then
			if Own.optionHolds(g, id) then return id end
			first = first or id
		end
	end
	return first
end




function Own.rejoins(e)
	local found
	for _, id in ipairs(e.joins or NONE) do
		local g = Guides.Get(id)
		if g and Guides.GuideMatches(g, player) then
			if found and found ~= id then return nil end
			found = id
		end
	end
	return found
end





function Own.optionQuests(g, e)
	if e and e.questIds then return e.questIds end
	local out = {}
	for _, step in ipairs(g.steps) do
		if Guides.Matches(step.only, player) and not Own.dungeonStep(step) then
			for _, goal in ipairs(step.goals) do
				if goal.t == "accept" and goal.quest and Guides.Matches(goal.only, player) then out[#out + 1] = goal.quest end
			end
		end
	end
	return out
end



function Own.mostlyNew(quests)
	local N = ns.NewQuests
	if not (N and N.IsNew) or #quests == 0 then return false end
	local new = 0
	for _, q in ipairs(quests) do
		if N.IsNew(q) then new = new + 1 end
	end
	return new * 2 > #quests
end






















function Engine.GetRouteChoice(fromId)
	local from = fromId and Guides.Get(fromId)
	if not (from and from.nextChoices) then return nil end
	local options = routeOptions(from)
	if #options == 0 then return nil end
	local rec = rankRoutes(options)
	local chosenId = routesTable()[from.id]
	local out = { from = from.id, fromTitle = from.title, recommended = rec and rec.guide.id, chosen = chosenId, options = {} }
	local joins, shared, offered = nil, true, {}
	for _, o in ipairs(options) do offered[o.guide.id] = true end
	local here = ns.PlayerPoint()
	for i, o in ipairs(options) do
		local g, e = o.guide, o.exp
		local thenId
		if e then thenId = Own.rejoins(e) else thenId = Own.followsOn(g) end
		if i == 1 then joins = thenId elseif thenId ~= joins then shared = false end
		local quests = Own.optionQuests(g, e)
		local focus = e and e.focus and Own.onZone(g, e.focus) or zoneFocus(g)
		local thenGuide = thenId and Guides.Get(thenId)
		local via
		if e and thenId and offered[thenId] and e.viaMap and not (here and here.map == e.viaMap) then
			via = Compat().GetMapName and Compat().GetMapName(e.viaMap) or e.via
		end
		local lo, hi = Guides.Levels(g, player and player.faction)
		local opt = {
			id = g.id, title = g.title, zone = g.zone, zoneName = g.zoneName, focusX = focus and focus.x, focusY = focus and focus.y,
			minLevel = lo, maxLevel = e and e.topLevel or hi,
			pitch = g.pitch, pros = g.pros, cons = g.cons, seconds = o.seconds, quests = #quests, steps = #g.steps,
			recommended = o == rec, chosen = g.id == chosenId, outleveled = o.outleveled, open = tabIndexOf(g.id) ~= nil,
			experimental = e ~= nil or nil, newInForever = Own.mostlyNew(quests) or nil,
			thenId = thenId, thenGuideTitle = thenGuide and thenGuide.title or nil, detour = via or nil,
		}
		opt.thenLevel = thenGuide and opt.maxLevel or nil
		out.options[i] = opt
	end
	local joinGuide = shared and joins and Guides.Get(joins)
	out.joinsAt = joinGuide and joinGuide.title or nil
	return out
end










function Engine.ChooseRoute(fromId, toId)
	local from = fromId and Guides.Get(fromId)
	if not (from and toId and from.nextChoices) then return false end
	local offered = false
	for _, id in ipairs(from.nextChoices) do
		if id == toId then offered = Own.optionHolds(from, id) end
	end
	if not offered then return false end
	local to = Guides.Get(toId)
	if not to then
		local e = Guides.ExperimentalOffer(from, toId) and Guides.Experimental(toId)
		if not (e and Guides.ExperimentalLoadable(toId)) then return false end


		local before = routesTable()[fromId]
		routesTable()[fromId] = toId
		Guides.SetPackShown(e.pack, true)
		to = Guides.Get(toId)
		if not to then
			if Guides.ExperimentalLoadable(toId) and ns.Guides.PackShown(e.pack) then
				Own.pendingOffer = { from = fromId, to = toId }
				return true
			end
			routesTable()[fromId] = before
			local r = Guides.Pack(e.pack)
			return false, r and r.reason or nil
		end
	end
	Own.pendingOffer = nil
	routesTable()[fromId] = toId
	if not ns.IsLoggedIn() then return true end
	local index = tabIndexOf(toId)
	if index then
		Engine.SelectTab(index)
	else
		index = tabIndexOf(fromId)
		if not index then
			for _, id in ipairs(from.nextChoices) do
				index = tabIndexOf(id)
				if index then break end
			end
		end
		if not index and activeIndex == 0 then
			Engine.OpenTab(toId)
		else
			Own.replaceTab(index or activeIndex, toId, true)
			activeIndex = index or activeIndex
			useActive()
			persist()
			ns.Fire("GUIDE_CHANGED", toId)
			evaluate()
		end
	end
	ns.Fire("ROUTE_CHOSEN", fromId, toId)
	return true
end



function Own.takePendingOffer()
	local p = Own.pendingOffer
	if not (p and Guides.Get(p.to)) then return end
	Own.pendingOffer = nil
	Engine.ChooseRoute(p.from, p.to)
end










function Engine.DungeonChosen(map)
	return Own.dungeonAnswer(map) == true
end



function Engine.DungeonRouteOn() return ns.dungeonRoute == true end


function Engine.DungeonAnswer(map) return Own.dungeonAnswer(map) end





function Engine.ChooseDungeon(map, answer)
	if not ns.dungeonRoute or type(map) ~= "number" or (answer ~= nil and answer ~= true and answer ~= false) then return end
	if answer == true and Engine.EnemyCityDungeon(map) then return end
	ns.CharState().dungeons[map] = answer
	Own.dungeonGen = Own.dungeonGen + 1
	ns.Fire("DUNGEON_ANSWERED", map, answer)
	requestUpdate()
end



function Own.dungeonRunOf(step)
	local p
	for _, w in ipairs(step.when or NONE) do
		if w.k == "dungeon" and not w.neg then p = w break end
	end
	if not p then return nil end
	for _, goal in ipairs(step.goals) do
		if goal.t == "enter" then return p end
	end
	return nil
end



function Own.dungeonQuests(map)
	local out, n = {}, 0
	for _, step in ipairs(guide.steps) do
		for _, p in ipairs(Guides.Matches(step.only, player) and step.when or NONE) do
			if p.k == "dungeon" and not p.neg and p.map == map then
				for _, goal in ipairs(step.goals) do
					if goal.t == "accept" and goal.quest and not out[goal.quest] and goalApplies(goal) then
						out[goal.quest] = questTitle(goal)
						n = n + 1
					end
				end
				break
			end
		end
	end
	return out, n
end





function Own.dungeonInfo(p, from)
	local N = ns.Names
	local _, n = Own.dungeonQuests(p.map)
	local runIn, count = nil, 0
	for s = from + 1, #guide.steps do
		local step = guide.steps[s]
		if Guides.Matches(step.only, player) then count = count + 1 end
		local r = Own.dungeonRunOf(step)
		if r and r.map == p.map then
			runIn = count
			break
		end
	end
	return { map = p.map, name = (N and N.Instance and N.Instance(p.map)) or p.name, quests = n, runIn = runIn }
end




function Engine.DungeonQuestion()
	local step = guide and computed and guide.steps[computed]
	local p = step and Own.dungeonPending(step)
	if not p then return nil end
	return Own.dungeonInfo(p, computed)
end



function Engine.DungeonRun()
	local step = guide and computed and guide.steps[computed]
	local p = step and Own.dungeonRunOf(step)
	if not (p and Own.dungeonAnswer(p.map) == true) then return nil end
	return Own.dungeonInfo(p, computed)
end




Own.DUNGEON_SOON = 6
function Engine.DungeonSoon()
	if not (guide and computed) then return nil end
	local steps, n = guide.steps, 0
	for s = computed + 1, #steps do
		local step = steps[s]
		if stepApplies(step) and not isSkipped(s) and not stepDone(s) then
			n = n + 1
			if n > Own.DUNGEON_SOON then return nil end
			local p = Own.dungeonRunOf(step)
			if p and Own.dungeonAnswer(p.map) == true then
				local info = Own.dungeonInfo(p, computed)
				info.steps = n
				return info
			end
		end
	end
	return nil
end







function Engine.SkipDungeon(map)
	if type(map) ~= "number" or not guide then return {} end
	local quests = Own.dungeonQuests(map)
	local ids, kept, C = {}, {}, Compat()
	for q in pairs(quests) do
		if C.IsOnQuest(q) then ids[#ids + 1] = q end
	end
	table.sort(ids)
	for i, q in ipairs(ids) do kept[i] = quests[q] end
	Engine.ChooseDungeon(map, false)
	return kept
end









Own.guideDungeons = nil
function Engine.GuideDungeons()
	if not ns.dungeonRoute then return {} end
	if not player then refreshPlayer() end
	local list = Guides.List()
	local cached = Own.guideDungeons
	if cached and cached.n == #list then return cached.out end
	local out = {}
	for _, h in ipairs(list) do
		local g = Guides.Get(h.id)
		local src = g and rawget(g, "steps") == nil and rawget(g, "stepsSrc")
		if g and Guides.GuideMatches(g, player) and type(src) == "string" then
			if src:find('k = "dungeon"', 1, true) then
				for map in src:gmatch('{ k = "dungeon", name = "[^"]*", map = (%d+)') do out[tonumber(map)] = true end
			end
		elseif g and Guides.GuideMatches(g, player) then
			for _, step in ipairs(g.steps) do
				for _, p in ipairs(step.when or NONE) do
					if p.k == "dungeon" and not p.neg and type(p.map) == "number" then out[p.map] = true end
				end
			end
		end
	end

	for map in pairs(out) do
		if Engine.EnemyCityDungeon(map) then out[map] = nil end
	end
	Own.guideDungeons = { n = #list, out = out }
	return out
end







function Engine.GroupQuestion()
	local step = guide and computed and guide.steps[computed]
	local q = step and Own.groupPending(step)
	if not q then return nil end
	local info = Own.escortChoice(q) and { escort = true, text = Engine.EscortNote(q) } or nil
	for _, goal in ipairs(step.goals) do
		if goal.quest == q and goal.title then return q, questTitle(goal), info end
	end
	local a = layoutOf(guide).accepts[q]
	return q, (a and questTitle(a[1].goal)) or step.title, info
end







function Engine.EscortNote(q)
	if not Own.escortChoice(q) then return nil end
	local a = layoutOf(guide).accepts[q]
	local goal = a and a[1].goal or NONE
	local secs, fail = tonumber(goal.escortSecs), tonumber(goal.escortFail)
	local head = secs and L["Escort, about %d min"]:format(math.max(1, math.floor(secs / 60 + 0.5))) or L["Escort"]
	if fail and fail >= 0.05 then
		local one = math.max(2, math.floor(1 / fail + 0.5))
		head = L["%s; 1 in %d runs fails"]:format(head, one)
	end
	return L["%s. Optional: the route doesn't need it."]:format(head)
end





function Engine.GroupDoing()
	local step = guide and computed and guide.steps[computed]
	if not step or step.along then return nil end
	for _, p in ipairs(step.when or NONE) do
		if p.k == "group" and not p.neg and Own.groupAnswer(p.q) == "do" and Own.groupOpen(step, p.q) then
			for _, goal in ipairs(step.goals) do
				if goal.quest == p.q and goal.title then return p.q, questTitle(goal) end
			end
			local a = layoutOf(guide).accepts[p.q]
			return p.q, (a and questTitle(a[1].goal)) or step.title
		end
	end
	return nil
end





function Engine.EscortRunning()
	local step = guide and computed and guide.steps[computed]
	if not step then return false end
	local C = Compat()
	for g, goal in ipairs(step.goals) do
		if goal.escort and goal.quest and goalApplies(goal) and C.IsOnQuest(goal.quest) and not goalDone(computed, g, goal) then return true end
	end
	return false
end










function Engine.GroupQuests()
	if not player then refreshPlayer() end
	local list = Guides.List()
	local c = Own.groupQuestsKept
	if c and c.faction == player.faction and c.race == player.race and c.class == player.class and c.n == #list then
		local same, gs = true, c.gs
		for i, h in ipairs(list) do
			local g = Guides.Get(h.id)
			if gs[2 * i - 1] ~= (g or false) or gs[2 * i] ~= (g and rawget(g, "steps") == nil and type(rawget(g, "stepsSrc")) == "string" or false) then
				same = false
				break
			end
		end
		if same then return c.out end
	end
	local out, seen, gs = {}, {}, {}
	for i, h in ipairs(list) do
		local g = Guides.Get(h.id)
		gs[2 * i - 1], gs[2 * i] = g or false, g and rawget(g, "steps") == nil and type(rawget(g, "stepsSrc")) == "string" or false

		if g and Guides.GuideMatches(g, player) and rawget(g, "steps") == nil and type(rawget(g, "stepsSrc")) == "string" then
			for _, gq in ipairs(type(g.groupQuests) == "table" and g.groupQuests or NONE) do
				if type(gq) == "table" and type(gq.quest) == "number" and not seen[gq.quest] then
					seen[gq.quest] = true
					out[#out + 1] = { quest = gq.quest, title = ns.Names.Quest(gq.quest) or gq.title, escort = gq.escort == true or nil }
				end
			end
		elseif g and Guides.GuideMatches(g, player) then
			local escorts = layoutOf(g).escorts
			for _, step in ipairs(g.steps) do
				local mine = Guides.Matches(step.only, player)
				for _, p in ipairs(mine and step.when or NONE) do
					if p.k == "group" and not seen[p.q] then
						seen[p.q] = true
						local title
						for _, goal in ipairs(step.goals) do
							if goal.quest == p.q and goal.title then title = goal.title break end
						end
						out[#out + 1] = { quest = p.q, title = ns.Names.Quest(p.q) or title or step.title }
					end
				end
				for _, goal in ipairs(mine and step.goals or NONE) do
					local q = goal.t == "accept" and goal.quest
					if q and escorts[q] and not seen[q] and Guides.Matches(goal.only, player) then
						seen[q] = true
						out[#out + 1] = { quest = q, title = ns.Names.Quest(q) or goal.title or step.title, escort = true }
					end
				end
			end
		end
	end
	Own.groupQuestsKept = { faction = player.faction, race = player.race, class = player.class, n = #list, gs = gs, out = out }
	return out
end




function Engine.GroupAnswer(q) return Own.groupAnswer(q) end

function Engine.AnswerGroup(q, answer)
	if type(q) ~= "number" or (answer ~= nil and answer ~= "do" and answer ~= "skip") then return end


	if Engine.GroupQuestion() == q then Own.groupAsked[q] = true end
	ns.CharState().groupQuests[q] = answer
	Own.hereDirty = true

	if ns.Levels and ns.Levels.Invalidate then ns.Levels.Invalidate() end
	requestUpdate()
end




function Engine.EscortSkipped(g, q)
	return type(g) == "table" and type(g.steps) == "table" and q ~= nil and layoutOf(g).escorts[q] == true and Own.groupAnswer(q) == "skip"
end





function Engine.LostQuestion()
	local all = guide and ns.CharState().lostQuests
	local mine = all and all[guide.id]
	if not mine then return nil end
	local q
	for id in pairs(mine) do
		if not q or id < q then q = id end
	end
	local l = layoutOf(guide)
	local a = l.accepts[q] or l.turnins[q]
	return q, a and questTitle(a[1].goal) or nil
end





function Engine.AnswerLost(q, answer)
	local all = ns.CharState().lostQuests
	if type(q) ~= "number" or not all or (answer ~= "back" and answer ~= "skip") then return end
	Own.removed[q] = nil
	for id, mine in pairs(all) do
		mine[q] = nil
		if not next(mine) then all[id] = nil end
	end
	if not next(all) then ns.CharState().lostQuests = nil end
	if answer == "skip" then
		Engine.SkipQuest(q, true)
	else
		placing = nil
		if guide and not Own.takesItself(q) then Own.retake(q) end
		evaluate()
	end
end



function Engine.PendingRouteChoice()
	if not (guide and guide.nextChoices) or computed ~= nil or current ~= nil then return nil end
	if not player then refreshPlayer() end
	local _, asks = routeNext(guide)
	return asks and guide.id or nil
end




function Engine.RouteOffered(fromId, toId)
	local from = fromId and Guides.Get(fromId)
	if not (from and toId) then return false end
	local listed = from.next == toId
	for _, id in ipairs(from.nextChoices or NONE) do
		if id == toId then listed = true end
	end
	return listed and Own.optionHolds(from, toId)
end



function Engine.GuideEnded(id)
	return id ~= nil and ns.CharState().guideEnds[id] == true
end







function Engine.StartNext(fromId)
	local nextId = Engine.NextGuide(fromId)
	if not (nextId and Guides.Get(nextId) and ns.IsLoggedIn()) then return false end
	local open = tabIndexOf(nextId)
	if open then
		Engine.SelectTab(open)
		return true
	end
	local index = tabIndexOf(fromId)
	if not index then return Engine.OpenTab(nextId, true, true) ~= nil end
	use(tabs[index])
	Own.opened[fromId] = nil
	completedFired[nextId] = nil
	resetLoaded(nextId, true)
	activeIndex = index
	useActive()
	persist()
	ns.Fire("GUIDE_CHANGED", nextId)
	evaluate()
	return true
end



function Engine.NextGuide(fromId)
	local from = fromId and Guides.Get(fromId)
	if not from then return nil end
	if not player then refreshPlayer() end
	local id, asks = routeNext(from)
	if asks then return nil end
	return id
end
















function Engine.FreshFor(g)
	local FRESH_NOTE = 30
	local f = type(g) == "table" and g.fresh
	if type(f) ~= "table" or type(f.share) ~= "number" or type(f.from) ~= "string" then return nil end
	if not (g.category == nil or g.category == "Leveling") then return nil end
	if not player then refreshPlayer() end
	local lvl = player.level or 1
	local _, top = Guides.Levels(g, player.faction)
	if type(top) == "number" and lvl >= top then return nil end
	local from = Guides.Get(f.from)
	if not (from and Guides.GuideMatches(from, player)) then return nil end

	local onWay = NONE
	if g.base then
		onWay = {}
		for _, step in ipairs(g.steps) do
			if step.feeder then
				for _, goal in ipairs(step.goals) do
					if goal.t == "accept" and goal.quest then onWay[goal.quest] = true end
				end
			end
		end
	end
	local C = Compat()
	local needs, left = type(f.needs) == "table" and f.needs or NONE, {}
	for _, q in ipairs(needs) do
		if not (questDone(q) or C.IsOnQuest(q) or onWay[q]) then left[#left + 1] = q end
	end
	local function shareOf(n) return #needs > 0 and f.share * n / #needs or f.share end
	if math.floor(shareOf(#left) + 0.5) < FRESH_NOTE then return nil end

	local Lv, worth = ns.Levels, 0
	for _, q in ipairs(left) do
		local qlvl = Lv and Lv.QuestLevel and Lv.QuestLevel(q, from)
		if not qlvl then
			worth = worth + 1
		elseif not C.IsQuestTrivial(qlvl, lvl) then
			worth = worth + (Lv.Share and Lv.Share(lvl, qlvl) or 1)
		end
	end
	if not Engine.TabIds()[from.id] then Guides.Release(from.id) end
	local share = math.floor(shareOf(worth) + 0.5)
	if share < FRESH_NOTE then return nil end
	return { guideId = g.id, from = f.from, fromTitle = from.title or f.from, share = share }
end




function Engine.FreshStart()
	if not (guide and computed and logReady) then return nil end
	if computed > math.max(3, #guide.steps / 3) then return nil end
	return Engine.FreshFor(Guides.Get(guide.id) or guide)
end


function Engine.RouteChoiceFor(id)
	local from = id and choiceOffering(id)
	return from and from.id or nil
end



function Engine.OfferRouteChoice()
	local fromId = Engine.PendingRouteChoice() or (guide and Engine.RouteChoiceFor(guide.id))
	if fromId then ns.Fire("ROUTE_CHOICE", fromId) end
	return fromId
end

function Engine.GetStepIndex() return current end

function Engine.GetStepCount() return guide and #guide.steps or 0 end







function Own.hearthOnly(step, who)
	who = who or player
	local any = false
	for _, goal in ipairs(step.goals) do
		if Guides.Matches(goal.only, who) then
			if goal.t ~= "hearth" then return false end
			any = true
		end
	end
	return any
end












































Own.FLY_MARGIN, Own.FLY_SHARE = 60, 0.1
Own.flyVerdicts = setmetatable({}, { __mode = "k" })




function Own.plannerFlies()
	local nav = ns.Nav
	return ns.Get("nav.arrow") ~= false and Own.travelsToLanding() and not (nav.HandedOff and nav.HandedOff())
end





function Own.travelsToLanding()
	local nav = ns.Nav
	if not (nav and nav.GetKnownTaxiNodes and nav.GetTaxiNode and ns.Get("nav.travel")) then return false end
	return not (nav.UsingTomTomArrow and nav.UsingTomTomArrow())
end






Own.travelSteps = setmetatable({}, { __mode = "k" })
function Own.hasTravel(step)
	local has = Own.travelSteps[step]
	if has == nil then
		has = false
		for _, goal in ipairs(step.goals) do
			if goal.t == "fly" or goal.t == "goto" then
				has = true
				break
			end
		end
		Own.travelSteps[step] = has
	end
	return has
end
function Own.transitKind(s)
	local step = guide.steps[s]
	if not Own.hasTravel(step) then return nil end
	local m = Own.passMemo
	if m then
		local r = m.transit[s]
		if r == nil then
			r = Own.transitKindLive(s, step) or false
			m.transit[s] = r
		end
		return r or nil
	end
	return Own.transitKindLive(s, step)
end
function Own.transitKindLive(s, step)
	local kind
	for g, goal in ipairs(step.goals) do
		if blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then
			local t = goal.t
			if t == "fly" then
				kind = "fly"
			elseif t == "goto" then
				kind = kind or "walk"
			else
				return nil
			end
		end
	end
	return kind
end


function Own.flyGoal(s)
	for g, goal in ipairs(guide.steps[s].goals) do
		if goal.t == "fly" and goalApplies(goal) and not goalDone(s, g, goal) then return goal, g end
	end
	return nil
end






function Own.flyNodeId(goal)
	if not goal then return nil end
	if goal.node then return goal.node end
	local nav = ns.Nav
	return goal.t == "fly" and nav and nav.FindTaxiNode and nav.FindTaxiNode(goal.location) or nil
end



function Own.knownLanding(goal)
	local nav = ns.Nav
	local id = Own.flyNodeId(goal)
	local node = id and nav.GetTaxiNode(id)
	return node and nav.GetKnownTaxiNodes()[id] and node or nil
end




function Own.unknownLanding(goal)
	if not (goal and goal.t == "fly" and Own.travelsToLanding()) then return nil end
	local id = Own.flyNodeId(goal)
	if not id then return nil end
	local nav = ns.Nav
	if nav.GetKnownTaxiNodes()[id] or (nav.TaxiMaybe and nav.TaxiMaybe(id)) then return nil end
	local node = nav.GetTaxiNode(id)
	return node and node.map and node.x and node.y and node or nil
end




function Own.maybeLanding(goal)
	if not (goal and goal.t == "fly" and Own.plannerFlies()) then return nil end
	local id = Own.flyNodeId(goal)
	local nav = ns.Nav
	if not (id and nav.TaxiMaybe and nav.TaxiMaybe(id)) then return nil end
	local node = nav.GetTaxiNode(id)
	return node and node.map and node.x and node.y and node or nil
end



Own.ledAsTravel = setmetatable({}, { __mode = "k" })



function Own.landingReached(goal)
	if arrived[goal] then return true end
	local nav = ns.Nav
	local id = Own.ledAsTravel[goal] == true and Own.flyNodeId(goal)
	return id and nav and nav.GetKnownTaxiNodes and nav.GetKnownTaxiNodes()[id] and true or false
end



function Own.transitContinent(s, last)
	local goals, c = guide.steps[s].goals, nil
	for g, goal in ipairs(goals) do
		if blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal) then
			local here
			if goal.t == "fly" then
				local id = Own.flyNodeId(goal)
				local node = id and ns.Nav.GetTaxiNode(id)
				here = node and node.c
			elseif goal.t == "goto" and goal.map and goal.x and goal.y then
				here = Compat().MapToWorld(goal.map, goal.x, goal.y, goal.f)
			end
			if here then
				if not last then return here end
				c = here
			end
		end
	end
	return c
end



function Own.travelOnto(s)
	local steps = guide.steps
	local c = Own.transitContinent(s, true)
	for n = s + 1, #steps do
		local step = steps[n]
		if stepApplies(step) and not isSkipped(n) and not step.along and not step.via then
			local kind = Own.transitKind(n)
			if kind == "fly" or (kind == "walk" and Own.transitContinent(n, false) ~= c) then return n, kind end
			if kind == "walk" then
				c = Own.transitContinent(n, true)
			elseif not stepDone(n) then
				return n, nil
			end
		end
	end
	return nil
end


function Own.flightOn(s)
	local n, kind = Own.travelOnto(s)
	if kind ~= "fly" or Own.transitContinent(n, false) ~= Own.transitContinent(s, true) then return false end
	return Own.knownLanding((Own.flyGoal(n))) ~= nil
end


function Own.knownCount()
	local n = 0
	for _ in pairs(ns.Nav.GetKnownTaxiNodes()) do n = n + 1 end
	return n
end


function Own.flyVerdict(s)
	local v = Own.flyVerdicts[guide]
	v = v and v[s]
	return v and v.known == Own.knownCount() and v or nil
end


function Own.flightPassed(s)
	if not (guide and Own.plannerFlies() and Own.transitKind(s)) then return false end
	if Own.flightOn(s) then return true end
	local v = Own.flyVerdict(s)
	return v ~= nil and v.passed
end



function Own.writtenTravel(step)
	local kind
	for _, goal in ipairs(step.goals) do
		local t = goal.t
		if t ~= "note" and Guides.Matches(goal.only, player) then
			if t == "fly" then
				kind = "fly"
			elseif t == "goto" then
				kind = kind or "walk"
			else
				return nil
			end
		end
	end
	return kind
end



function Own.optionalOpen(n)
	for g, goal in ipairs(guide.steps[n].goals) do
		if goal.optional and goal.t ~= "note" and goalApplies(goal) and not unavailableFor(goal)
			and not Own.goalSkipped(n, g) and not goalDone(n, g, goal) then
			return true
		end
	end
	return false
end




























function Own.stopEmpty(s)
	if not (logReady and guide and Own.plannerFlies()) then return false end
	local steps = guide.steps
	if Own.writtenTravel(steps[s]) ~= "walk" or Own.transitKind(s) ~= "walk" then return false end
	local stop, real, last = false, false, s
	local leftOut = guide.leftOut
	for n = s + 1, #steps do
		if leftOut and leftOut[n] then stop, real = true, true end
		local step = steps[n]
		if not Own.hiddenStep(step) then
			local kind = Own.writtenTravel(step)
			if kind then
				if stepApplies(step) and not isSkipped(n) then
					if stop then return true end


					if kind == "fly" then return false end
					last = n
				end
			else
				local work = false
				for _, goal in ipairs(step.goals) do
					if goal.t ~= "note" and Guides.Matches(goal.only, player) then
						work = true
						break
					end
				end
				if work then
					if stepApplies(step) and not isSkipped(n)
						and (Own.groupPending(step) or Own.dungeonPending(step) or not Own.goalsDone(n) or Own.optionalOpen(n)) then
						return real and Own.stopFar(last, n)
					end
					if stepApplies(step) and not isSkipped(n) then real = true end
					stop = true
				end
			end
		end
	end
	return false
end

Own.STOP_REACH = 300



















function Own.viaPlace(step)
	local goals = step.goals
	for g = #goals, 1, -1 do
		local goal = goals[g]
		if Guides.Matches(goal.only, player) then
			if goal.t == "fly" then
				local nav = ns.Nav
				local id = Own.flyNodeId(goal)
				local node = id and nav and nav.GetTaxiNode and nav.GetTaxiNode(id)
				if node and node.c and node.map then return { c = node.c, wx = node.wx, wy = node.wy, z = node.z, map = node.map, x = node.x, y = node.y, f = node.f } end
			elseif goal.t == "goto" or goal.t == "enter" then
				local map, x, y, f, _, z = posOf(goal)
				if map and x and y then
					local c, wx, wy = Compat().MapToWorld(map, x, y, f)
					if c then return { c = c, wx = wx, wy = wy, z = z, map = map, x = x, y = y, f = f } end
				end
			end
		end
	end
	return nil
end





function Own.viasOf(s)
	local steps, out = guide.steps, nil
	for n = s - 1, 1, -1 do
		local step = steps[n]
		if step.via then
			if stepApplies(step) and not isSkipped(n) then
				local p = Own.viaPlace(step)
				if p then
					p.s = n
					out = out or {}
					table.insert(out, 1, p)
				end
			end
		elseif not Own.hiddenStep(step) and stepApplies(step) and not isSkipped(n) then
			break
		end
	end
	return out
end






Own.viaGone = setmetatable({}, { __mode = "k" })


function Own.viaDone()
	local gone = Own.viaGone[guide]
	if not gone or gone.live ~= current then
		gone = { live = current }
		Own.viaGone[guide] = gone
	end
	return gone
end






function Own.viaAim(wp)
	if not (wp and current and current == computed and wp.stepIndex == current and not wp.travel) then return nil end
	local vias = Own.viasOf(current)
	local nav = ns.Nav
	if not (vias and nav and nav.ViaPick) then return nil end
	local gone = Own.viaDone()
	for _, v in ipairs(vias) do v.gone = gone[v.s] end
	local C = Compat()
	local pc, px, py = C.GetPlayerWorldPosition()
	if not pc then return nil end
	local work = { map = wp.map, x = wp.x, y = wp.y, f = wp.f, z = wp.z }
	local v, done, pending = nav.ViaPick(vias, work, pc, px, py)
	for n = 1, done or 0 do gone[vias[n].s] = true end

	if pending then requestUpdate() end
	if not v then return nil end
	local wc, wx, wy = C.MapToWorld(wp.map, wp.x, wp.y, wp.f)
	return {
		map = v.map, x = v.x, y = v.y, f = v.f, z = v.z, label = wp.label,
		stepIndex = wp.stepIndex, goalIndex = wp.goalIndex, kind = "goto", r = nav.travel and nav.travel.VIA_REACH or DEFAULT_RADIUS,
		via = v.s, detour = v.detour, work = work,
		rest = wc == v.c and math.sqrt((wx - v.wx) ^ 2 + (wy - v.wy) ^ 2) or nil,
	}
end


function Own.viaReachedAt(wp)
	if not (wp and wp.via and wp == waypoint and guide) then return false end
	Own.viaDone()[wp.via] = true
	return true
end




function Own.viaTick(c, px, py)
	local wp = waypoint
	if not (wp and wp.via and guide) then return false end
	local nav = ns.Nav
	if not (nav and nav.ViaJudge) then return false end
	local wc, wx, wy = Compat().MapToWorld(wp.map, wp.x, wp.y, wp.f)
	local verdict = nav.ViaJudge({ c = wc, wx = wx, wy = wy, z = wp.z, detour = wp.detour }, wp.work, c, px, py)
	if verdict == "reached" or verdict == "passed" then return Own.viaReachedAt(wp) end
	return false
end








function Own.keepPassed(s)
	local steps = guide.steps
	if not (steps[s].keep and logReady) then return false end
	for n = s + 1, #steps do
		local step = steps[n]
		if not Own.hiddenStep(step) and not Own.writtenTravel(step) then
			return stepApplies(step) and not isSkipped(n) and stepDone(n)
		end
	end
	return false
end


function Own.walkEnd(s)
	local goals = guide.steps[s].goals
	for g = #goals, 1, -1 do
		local goal = goals[g]
		if goal.t == "goto" and goalApplies(goal) then
			local map, x, y, f = posOf(goal)
			if map and x and y then return Compat().MapToWorld(map, x, y, f) end
			return nil
		end
	end
	return nil
end




function Own.stopFar(s, n)
	local c, x, y = Own.walkEnd(s)
	local wc, wx, wy = Own.stepContinent(n)
	if not (c and x and y and wc == c and wx and wy) or Own.atDock(c, x, y) then return false end
	return (wx - x) ^ 2 + (wy - y) ^ 2 > Own.STOP_REACH * Own.STOP_REACH
end




function Own.nearEnd(e, c, x, y, reach)
	return e and e.c == c and e.wx and e.wy and (e.wx - x) ^ 2 + (e.wy - y) ^ 2 <= reach
end
function Own.atDock(c, x, y)
	local nav = ns.Nav
	local d = nav and nav.GetTravelData and nav.GetTravelData()
	if not d then return false end
	local reach, near = Own.DOCK_REACH * Own.DOCK_REACH, Own.nearEnd
	for _, t in ipairs(d.transports or NONE) do
		if near(t.a, c, x, y, reach) or near(t.b, c, x, y, reach) then return true end
	end
	for _, t in ipairs(d.portals or NONE) do
		if near(t.a, c, x, y, reach) then return true end
	end
	return false
end



function Own.stepContinent(n)
	local C = Compat()
	for g, goal in ipairs(guide.steps[n].goals) do
		if blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(n, g, goal) then
			if goal.t == "fly" then
				local id = ns.Nav and ns.Nav.GetTaxiNode and Own.flyNodeId(goal)
				local node = id and ns.Nav.GetTaxiNode(id)
				if node and node.c then return node.c, node.wx, node.wy end
			else
				local map, x, y, f = posOf(goal)
				local c, wx, wy
				if map and x and y then c, wx, wy = C.MapToWorld(map, x, y, f) end
				if c then return c, wx, wy end
			end
		end
	end
	return nil
end



Own.DOCK_REACH = 60







function Own.farDock(c, x, y, wx, wy)
	local nav = ns.Nav
	local d = nav and nav.GetTravelData and nav.GetTravelData()
	local reach = Own.DOCK_REACH * Own.DOCK_REACH
	local fx, fy, best
	for _, t in ipairs(d and d.transports or NONE) do
		local a, b = t.a, t.b
		if a and b and a.c == c and b.c == c and a.wx and a.wy and b.wx and b.wy then
			local far
			if (a.wx - x) ^ 2 + (a.wy - y) ^ 2 <= reach then
				far = b
			elseif (b.wx - x) ^ 2 + (b.wy - y) ^ 2 <= reach then
				far = a
			end
			if far then
				local dd = (far.wx - wx) ^ 2 + (far.wy - wy) ^ 2
				if not best or dd < best then fx, fy, best = far.wx, far.wy, dd end
			end
		end
	end
	for _, t in ipairs(d and d.portals or NONE) do
		local a, b = t.a, t.b
		if a and b and a.c == c and b.c == c and a.wx and a.wy and b.wx and b.wy and (a.wx - x) ^ 2 + (a.wy - y) ^ 2 <= reach then
			local dd = (b.wx - wx) ^ 2 + (b.wy - wy) ^ 2
			if not best or dd < best then fx, fy, best = b.wx, b.wy, dd end
		end
	end
	return fx, fy
end









function Own.pastDock(s, n)
	local c, x, y = Own.walkEnd(s)
	if not (c and x and y) then return false end
	local pc, px, py = Compat().GetPlayerWorldPosition()
	local wc, wx, wy = Own.stepContinent(n)
	if pc ~= c or wc ~= c or not (px and py and wx and wy) then return false end
	local fx, fy = Own.farDock(c, x, y, wx, wy)
	if not fx then return false end
	return (px - fx) ^ 2 + (py - fy) ^ 2 < (px - x) ^ 2 + (py - y) ^ 2
		and (wx - fx) ^ 2 + (wy - fy) ^ 2 < (wx - x) ^ 2 + (wy - y) ^ 2
end














function Own.alreadyAcross(s)
	if not (logReady and guide) then return false end
	if Own.writtenTravel(guide.steps[s]) ~= "walk" or Own.transitKind(s) ~= "walk" then return false end
	local ends = Own.transitContinent(s, true)
	local n = Own.travelOnto(s)
	local there = n and Own.stepContinent(n)
	if not (ends and there) then return false end
	if there == ends then return Own.pastDock(s, n) end
	return Compat().GetPlayerWorldPosition() == there
end



function Own.flightJudged(s)

	if not logReady or Own.flyVerdict(s) or Compat().IsOnTaxi() or not Own.plannerFlies() or Own.transitKind(s) ~= "fly" then return false end
	local nav = ns.Nav
	local landing = Own.knownLanding((Own.flyGoal(s)))
	local n, kind = Own.travelOnto(s)
	if not (landing and n and kind == nil and nav.EstimateTravel) then return false end
	local to
	for g, goal in ipairs(guide.steps[n].goals) do
		if blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(n, g, goal) then
			local map, x, y, f = posOf(goal)
			if map and x and y then
				to = { map = map, x = x, y = y, f = f }
				break
			end
		end
	end
	if not to then return false end
	local direct = nav.EstimateTravel(nil, to)
	local there = nav.EstimateTravel(nil, landing)
	local on = nav.EstimateTravel(landing, to)
	if not (direct and there and on) then return false end
	local all = Own.flyVerdicts[guide] or {}
	Own.flyVerdicts[guide] = all
	local known = Own.knownCount()
	local via = there + on
	local passed = direct + math.max(Own.FLY_MARGIN, via * Own.FLY_SHARE) < via
	for k = s, passed and n - 1 or s do all[k] = { passed = passed, known = known } end
	return passed
end





function Own.flyAimed(s)
	if not Own.travelsToLanding() then return nil end
	local goal, g
	for j, other in ipairs(guide.steps[s].goals) do
		if blocks(other) and goalApplies(other) and not unavailableFor(other) and not Own.goalSkipped(s, j)
			and not Own.lostGoal(other) and not goalDone(s, j, other) then
			if other.t == "fly" then goal, g = other, j break end
			if other.t ~= "goto" then return nil end
		end
	end
	if not goal then return nil end

	local node
	if Own.plannerFlies() then
		node = Own.knownLanding(goal) or Own.maybeLanding(goal) or Own.unknownLanding(goal)
	else
		node = Own.unknownLanding(goal)
	end
	if not (node and node.map and node.x and node.y) then return nil end
	return goal, g, node
end




function Own.flyAim(s)
	local goal, g, node = Own.flyAimed(s)
	if not goal then return nil end
	local verb, subject, _, detail = describe(goal)
	if Own.unknownLanding(goal) then Own.ledAsTravel[goal] = true end
	return {
		map = node.map, x = node.x, y = node.y, f = node.f,
		label = goalText(goal, verb, subject, detail),
		stepIndex = s, goalIndex = g, kind = goal.t, r = DEFAULT_RADIUS,
		travel = true, keepHearth = Own.keepHearth(s, node.c, node.wx, node.wy) or nil,
	}
end


































function Own.crossEnd(s, n)
	local c, x, y = Own.walkEnd(s)
	local wc, wx, wy = Own.stepContinent(n)
	local nav = ns.Nav
	local d = c and wc and nav and nav.GetTravelData and nav.GetTravelData()
	if not d then return nil end
	local reach = Own.DOCK_REACH * Own.DOCK_REACH
	local mask = player.faction == "Alliance" and 1 or player.faction == "Horde" and 2 or 0
	local function serves(t)
		local f = t.faction or 3
		return mask == 0 or f % (2 * mask) >= mask
	end
	local function far(e)
		if e.c ~= wc then return math.huge end
		return (e.wx - wx) ^ 2 + (e.wy - wy) ^ 2
	end
	local best, bestD = nil, far({ c = c, wx = x, wy = y })
	local function near(e)
		return e and e.c == c and e.wx and e.wy and (e.wx - x) ^ 2 + (e.wy - y) ^ 2 <= reach
	end
	for _, t in ipairs(d.transports or NONE) do
		if serves(t) and t.a and t.b then
			local other = near(t.a) and t.b or near(t.b) and t.a or nil
			if other and other.wx and other.wy and other.map then
				local dd = far(other)
				if dd < bestD then best, bestD = other, dd end
			end
		end
	end
	for _, t in ipairs(d.portals or NONE) do
		if serves(t) and near(t.a) and t.b and t.b.wx and t.b.wy and t.b.map then
			local dd = far(t.b)
			if dd < bestD then best, bestD = t.b, dd end
		end
	end
	return best
end



function Own.crossAim(s)
	if not (logReady and Own.plannerFlies()) then return nil end
	local step = guide.steps[s]
	if Own.writtenTravel(step) ~= "walk" or Own.transitKind(s) ~= "walk" then return nil end
	local n = Own.travelOnto(s)
	local e = n and Own.crossEnd(s, n)
	if not e then return nil end
	local g
	for j, goal in ipairs(step.goals) do
		if goal.t == "goto" and goalApplies(goal) then g = j end
	end
	local name = ns.Nav.travel and ns.Nav.travel.PlaceName and ns.Nav.travel.PlaceName(e) or e.name
	return {
		map = e.map, x = e.x, y = e.y, f = e.f,
		label = L["Go to"] .. " " .. tostring(name),
		stepIndex = s, goalIndex = g, kind = "goto", r = DEFAULT_RADIUS,
		travel = true, place = name, keepHearth = Own.keepHearth(s, e.c, e.wx, e.wy) or nil,
	}
end















Own.KEEP_NEAR, Own.KEEP_STEPS = 400, 60
Own.keepMemo = setmetatable({}, { __mode = "k" })
function Own.keepHearth(s, c, wx, wy)
	local nav = ns.Nav
	local inn = nav and nav.BoundInn and nav.BoundInn()
	if not (inn and inn.c and inn.wx and inn.wy and c and wx and wy) then return false end
	local memo = Own.keepMemo[guide]
	if not memo then
		memo = {}
		Own.keepMemo[guide] = memo
	end
	local m = memo[s]
	if m and m.inn == inn and m.c == c and m.wx == wx and m.wy == wy then return m.keep end
	local reach = Own.KEEP_NEAR * Own.KEEP_NEAR
	local function byInn(pc, px, py)
		return pc == inn.c and px and py and (px - inn.wx) ^ 2 + (py - inn.wy) ^ 2 <= reach
	end
	local springboard = not byInn(c, wx, wy)
	local keep, left = false, Own.KEEP_STEPS
	local C = Compat()
	local function scan(steps, from)
		for n = from, #steps do
			local step = steps[n]
			if Guides.Matches(step.only, player) and not step.along and not step.via then
				for _, goal in ipairs(step.goals) do
					if Guides.Matches(goal.only, player) then
						if goal.t == "sethome" then return true end
						if goal.t == "hearth" then
							keep = true
							return true
						end
						if springboard and goal.t ~= "note" then
							local map, x, y, f = posOf(goal)
							if map and x and y and byInn(C.MapToWorld(map, x, y, f)) then
								keep = true
								return true
							end
						end
					end
				end
				left = left - 1
				if left <= 0 then return true end
			end
		end
		return false
	end
	if not scan(guide.steps, s + 1) then
		local nextId = routeNext(guide)
		if nextId and nextId ~= guide.id then
			local steps, fresh = Guides.Peek(nextId)
			if type(steps) == "table" then scan(steps, 1) end
			Guides.Unpeek(nextId, fresh)
		end
	end
	memo[s] = { inn = inn, c = c, wx = wx, wy = wy, keep = keep }
	return keep
end









Own.WAY_WALK = 60
Own.WAY_THEN = {
	fly = L["%s, then fly to %s"],
	boat = L["%s, then take the boat to %s"],
	zeppelin = L["%s, then take the zeppelin to %s"],
	airship = L["%s, then take the airship to %s"],
	tram = L["%s, then take the tram to %s"],
	portal = L["%s, then take the portal to %s"],
}
function Own.travelWay(s)
	if s ~= current then return nil end
	local nav = ns.Nav
	local t = nav and nav.GetTarget and nav.GetTarget()
	local carried = t and not t.travel and t.stepIndex == s and Own.carriedWhere(s)
	if not (t and (t.travel or carried) and t.stepIndex == s and nav.GetRoute) or (nav.IsOverride and nav.IsOverride()) then return nil end
	local legs, ci = nav.GetRoute()
	if not (legs and ci and legs[ci]) then return nil end
	local place = carried or t.place
	if not place then
		local goal = guide.steps[s].goals[t.goalIndex]
		if not goal then return nil end
		local _, subject = describe(goal, s)
		place = subject
	end
	local main, after, walk = nil, nil, 0
	for i = ci, #legs do
		local leg = legs[i]
		if leg.kind == "walk" or leg.kind == "lift" then
			if main then walk = walk + (leg.seconds or 0) end
		elseif not main then
			main = leg
		else
			after = leg
			walk = 0
		end
	end
	local rides = Own.rides()
	if not main then return (rides and L["Ride to %s"] or L["Walk to %s"]):format(place) end


	local T = nav.travel
	local wait = T and T.LegWait and T.LegWait(main)
	local first = wait and wait > 0 and T.LegLabel(main)
		or main.kind == "hearth" and main.name and L["Hearth to %s"]:format(main.name) or main.label
	if not first then return nil end
	if after then
		local more = Own.WAY_THEN[after.kind]
		if more then return more:format(first, place) end
		return first
	end



	if walk >= Own.WAY_WALK and not t.place and not carried and main.name ~= place then
		return (rides and L["%s, then ride to %s"] or L["%s, then walk to %s"]):format(first, place)
	end
	return first
end






function Own.carriedWhere(s)
	if s ~= current or not Own.viasOf(s) then return nil end
	local t = waypoint
	local w = t and t.stepIndex == s and (t.work or t)
	local C = Compat()
	local name = w and w.map and C.GetMapName and C.GetMapName(w.map)
	if not name or name == "" or (C.GetZoneText and C.GetZoneText() == name) then return nil end
	return name
end



function Own.travelWayFor(s, g)
	local t = ns.Nav and ns.Nav.GetTarget and ns.Nav.GetTarget()
	if not (t and t.travel and t.goalIndex == g) then return nil end
	return Own.travelWay(s)
end



Own.wayShown = false
function Own.wayMoved()
	if not (guide and current) then return end
	local way = Own.travelWay(current) or false
	if way ~= Own.wayShown then
		Own.wayShown = way
		ns.Fire("STEP_UPDATED", current)
	end
end
ns.On("ROUTE_CHANGED", Own.wayMoved)


ns.On("ROUTE_WAIT", function(still)
	if not still then Own.wayMoved() end
end)



ns.On("NAV_VIA_REACHED", function(t)
	if Own.viaReachedAt(t) then requestUpdate() end
end)










Own.FLY_FROM_MARGIN, Own.FLY_FROM_SHARE = 300, 0.5
function Own.flyFromAim(s)
	local nav = ns.Nav
	if not (nav and nav.GetKnownTaxiNodes and nav.GetTaxiNode and nav.UsingTomTomArrow and nav.UsingTomTomArrow()) then return nil end
	if not ns.Get("nav.travel") or Own.transitKind(s) ~= "fly" then return nil end
	local goal, g = Own.flyGoal(s)
	local landing, landingId = Own.knownLanding(goal), Own.flyNodeId(goal)
	if not landing then return nil end

	local C, named, ng = Compat(), nil, nil
	for j = g - 1, 1, -1 do
		local o = guide.steps[s].goals[j]
		if o.t == "goto" and o.map and o.x and o.y and goalApplies(o) and not goalDone(s, j, o) then named, ng = o, j break end
	end
	if not named then return nil end
	local pc, px, py = C.GetPlayerWorldPosition()
	if not pc or pc ~= landing.c then return nil end
	local nc, nx, ny = C.MapToWorld(named.map, named.x, named.y, named.f)
	local function dist(c, x, y)
		if c ~= pc or not (x and y) then return math.huge end
		return math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	end
	local namedD = dist(nc, nx, ny)
	local mask = player.faction == "Alliance" and 1 or player.faction == "Horde" and 2 or 0
	local best, bestD
	for id in pairs(nav.GetKnownTaxiNodes()) do
		local node = nav.GetTaxiNode(id)
		if node and id ~= landingId and node.map and node.x and node.y and (mask == 0 or not node.faction or node.faction % (2 * mask) >= mask)
			and (not node.class or node.class == player.class) then
			local d = dist(C.MapToWorld(node.map, node.x, node.y, node.f))
			if not bestD or d < bestD then best, bestD = node, d end
		end
	end
	if not best or bestD + Own.FLY_FROM_MARGIN >= namedD or bestD >= namedD * Own.FLY_FROM_SHARE then return nil end
	return {
		map = best.map, x = best.x, y = best.y, f = best.f,
		label = Own.rides() and L["Ride to the flight master"] or L["Walk to the flight master"],
		stepIndex = s, goalIndex = ng, kind = "goto", r = DEFAULT_RADIUS,
	}
end











function Own.hiddenStep(step, who)
	who = who or player
	if step.along or step.via or not Guides.Matches(step.only, who) then return true end
	local goals = step.goals
	if #goals == 0 then return false end
	if Own.hearthOnly(step, who) then return true end
	for _, goal in ipairs(goals) do
		if Guides.Matches(goal.only, who) then return false end
	end
	return true
end



function Engine.StepHiddenFor(step, who)
	if type(step) ~= "table" or type(step.goals) ~= "table" then return true end
	if not player then refreshPlayer() end
	return Own.hiddenStep(step, who) and true or false
end






function Own.dungeonHidden(step)
	for _, p in ipairs(step.when or NONE) do
		if p.k == "dungeon" then
			local a = Own.dungeonAnswer(p.map)
			if (a == false and not p.neg) or (a == true and p.neg) then return true end
		end
	end
	return false
end






Own.numbering = setmetatable({}, { __mode = "k" })
Own.dungeonGen = 0
function Own.numbersOf(g)
	if not player then refreshPlayer() end
	local key = tostring(player.class) .. "/" .. tostring(player.race) .. "/" .. tostring(player.faction) .. "/" .. Own.dungeonGen .. (ns.dungeonRoute and "/d" or "")
	local n = Own.numbering[g]
	if n and n.key == key then return n end
	n = { key = key, of = {}, hidden = {}, total = 0 }
	for s, step in ipairs(g.steps) do
		if Own.hiddenStep(step) or Own.dungeonHidden(step) then
			n.hidden[s] = true
			n.of[s] = n.total + 1
		else
			n.total = n.total + 1
			n.of[s] = n.total
		end
	end
	Own.numbering[g] = n
	return n
end




function Engine.StepNumberOf(g, i)
	if type(g) ~= "table" or type(g.steps) ~= "table" or type(i) ~= "number" then return i, false end
	local n = Own.numbersOf(g)
	return n.of[i] or (n.total + 1), n.hidden[i] == true
end
function Engine.StepTotalOf(g)
	if type(g) ~= "table" or type(g.steps) ~= "table" then return 0 end
	return Own.numbersOf(g).total
end
function Engine.StepNumber(i) return Engine.StepNumberOf(guide, i) end
function Engine.StepTotal() return Engine.StepTotalOf(guide) end



function Own.lookable(i)
	local step = guide.steps[i]
	return step ~= nil and stepApplies(step) and not Own.numbersOf(guide).hidden[i]
end




function Own.whenText(p)
	local k, neg = p and p.k, p and p.neg
	if k == "group" then
		return (neg and L["Only if you skip the group quest %s"] or L["Only if you do %s with a group"]):format(ns.Quoted(titleOfQuest(p.q)))
	elseif k == "level" and not neg then
		local n = tostring(p.n + (p.frac or 0))
		local fmt = (p.op == "<" and L["Only below level %s"]) or (p.op == "<=" and L["Only up to level %s"])
			or (p.op == ">" and L["Only above level %s"]) or L["Only from level %s"]
		return fmt:format(n)
	elseif k == "onquest" and type(p.q) == "table" and #p.q == 1 then
		return (neg and L["Only without %s in your quest log"] or L["Only with %s in your quest log"]):format(ns.Quoted(titleOfQuest(p.q[1])))
	elseif k == "turnedin" then
		return (neg and L["Only before %s is handed in"] or L["Only once %s is handed in"]):format(ns.Quoted(titleOfQuest(p.q)))
	elseif k == "dungeon" and type(p.map) == "number" then
		local N = ns.Names
		local name = (N and N.Instance and N.Instance(p.map)) or p.name
		return (neg and L["Only if you skip %s"] or L["Only if you run %s in your route"]):format(name)
	end
	return L["Skipped for your character: its conditions do not hold"]
end






function Own.passedBy(s)
	local state = ns.CharState()
	local sk, wp = state.skipped[guide.id], state.whenPassed[guide.id]
	return (sk and sk[s] == true and wp and wp[s] == true) or false
end





function Own.chainQuest(p)
	if p.neg then return nil end
	if p.k == "turnedin" or p.k == "complete" then return p.q end
	if p.k == "onquest" and type(p.q) == "table" and #p.q == 1 then return p.q[1] end
	return nil
end







function Own.passedReason(p)
	local q = Own.chainQuest(p)
	local P = ns.RoutePlan
	local id, title, qtitle
	if q and P and P.TakenIn then id, title, qtitle = P.TakenIn(q) end
	local name = q and ns.Quoted(titleOfQuest(q, qtitle and { [q] = qtitle } or nil))
	local text
	if p.k == "turnedin" and q then
		text = L["needs %s handed in"]:format(name)
	elseif p.k == "complete" and q then
		text = L["needs %s ready to hand in"]:format(name)
	elseif p.k == "onquest" and q then
		text = L["needs %s in your quest log"]:format(name)
	elseif p.k == "turnedin" and p.neg then
		text = L["only before %s is handed in"]:format(ns.Quoted(titleOfQuest(p.q)))
	elseif p.k == "onquest" and p.neg and type(p.q) == "table" and #p.q == 1 then
		text = L["only without %s in your quest log"]:format(ns.Quoted(titleOfQuest(p.q[1])))
	else
		return nil, false
	end
	local other = id ~= nil and id ~= guide.id
	if other then text = L["%s (%s guide)"]:format(text, title) end
	return text, other
end







function Own.passedLine(step)
	local p = Own.whenFails(step)
	if p and not Own.failsForNow(step) then
		local reason = Own.passedReason(p)
		return reason and L["Not for you: %s"]:format(reason) or Own.whenText(p), false
	end
	return L["Passed by the guide: its condition did not hold when you got there"], true
end











function Engine.WhenPassed()
	local out = {}
	if not guide then return out end
	local state = ns.CharState()
	local sk, wp = state.skipped[guide.id], state.whenPassed[guide.id]
	if not (sk and wp) then return out end
	if not player then refreshPlayer() end
	local accepts = layoutOf(guide).accepts
	local function downstream(q)
		local list = accepts[q]
		if not list then return false end
		for _, e in ipairs(list) do
			if not Own.passedBy(e.s) then return false end
		end
		return true
	end
	for s, step in ipairs(guide.steps) do
		if wp[s] == true and sk[s] == true and step.when and Guides.Matches(step.only, player)
			and not (Own.gone(step) or Own.hiddenStep(step) or Own.dungeonHidden(step)) then
			local p = Own.whenFails(step)
			local q = p and Own.chainQuest(p)
			if q and not downstream(q) and not Own.failsForNow(step) then
				local title = (step.title and step.title ~= "") and step.title or L["Step %d"]:format((Engine.StepNumber(s)))
				local text, other = Own.passedReason(p)
				out[#out + 1] = { step = s, title = title, text = text, other = other }
			end
		end
	end
	return out
end











function Own.stepWhy(step, goals)
	if #goals == 0 or Own.hiddenStep(step) then return nil end
	if not step.when then return Own.materialWhy(step, goals) end
	if not Own.whenHolds(step) then
		local p = Own.whenFails(step)
		return p and Own.whenText(p) or nil
	end
	for _, gv in ipairs(goals) do
		if gv.status ~= "na" then return nil end
	end
	for _, p in ipairs(step.when) do
		if p.k == "group" and not p.neg and Own.groupAnswer(p.q) ~= "do" then return Own.whenText(p) end
	end
	local p = Own.whenFails(step)
	if p then return Own.whenText(p) end
	return L["Skipped for your character: none of its goals apply"]
end



















Own.LEFT_OUT_STEPS = 25
Own.leftOutCache = setmetatable({}, { __mode = "k" })
function Engine.LeftOutHere(i, alone)
	if not (guide and type(i) == "number" and guide.steps[i]) then return {} end
	if not player then refreshPlayer() end
	local cache = Own.leftOutCache[guide]
	if not (cache and cache.gen == generation and cache.level == player.level) then
		cache = { gen = generation, level = player.level, alone = {} }
		Own.leftOutCache[guide] = cache
	end
	local kept = alone and cache.alone or cache
	if kept[i] then return kept[i] end
	local C, l = Compat(), layoutOf(guide)
	local out, seen = {}, {}
	local share = function(qlvl) return math.floor(Own.payShare(qlvl, player.level or 1) * 100 + 0.5) end
	local function add(s, goal, kind, text, fix)
		local q = goal.quest
		seen[q] = true
		out[#out + 1] = { quest = q, title = titleOfQuest(q, goal.preTitles), kind = kind, text = text, fix = fix, step = s }
	end

	local function judge(s, goal, whole, when)
		local q = goal.quest
		if not q or seen[q] or not Guides.Matches(goal.only, player) or questDone(q) then return end
		if when then return add(s, goal, "when", when) end
		local lo = Own.leftOut[guide.id]
		local w = lo and lo[q]
		if w and ((w == "log" and not C.IsQuestReadyForTurnIn(q)) or (w ~= "log" and not C.IsOnQuest(q))) then
			local y = (Own.leftOutWhy[guide.id] or NONE)[q] or NONE
			return add(s, goal, "catchup", L["Pays %d%% XP at your level and is out of the way (Skip grey quests)"]:format(y.share and math.floor(y.share * 100 + 0.5) or share(goal.qlvl)), { kind = "skipGrey" })
		end
		local list = l.accepts[q]
		local a = (goal.t == "accept" or goal.direct) and goal or (list and list[1] and list[1].goal)
		if a and greyNeed(a) == false then
			return add(s, goal, "grey", L["Grey for you: pays %d%% XP (Skip grey quests)"]:format(share(a.qlvl)), { kind = "skipGrey" })
		end
		local u = unavailableFor(goal)
		if not u then return end

		if not whole and not (u.reason == "level" and goal.t == "accept" and not Own.waitsOnLevel(s)) then return end
		if u.reason == "pre" then
			local root = Own.skippedWithTitle(u)
			if root then return add(s, goal, "pre", L["Left out because you skipped %s"]:format(ns.Quoted(root))) end
			return add(s, goal, "pre", unavailableText(u), { kind = "chain", quest = u.accept.quest or q })
		end
		return add(s, goal, u.reason, unavailableText(u))
	end



	local function planned(s)
		for _, h in ipairs(Own.hiddenAt(guide)[s] or NONE) do
			local q = h.q
			if not seen[q] and not questDone(q) then
				seen[q] = true
				out[#out + 1] = { quest = q, title = titleOfQuest(q, { [q] = h.title }), kind = "pre",
					text = L["Requires %s first"]:format(ns.Quoted(titleOfQuest(h.need, { [h.need] = h.needTitle }))), fix = { kind = "chain", quest = q }, step = s }
			end
		end
	end
	local steps = guide.steps
	if alone then
		planned(i)
		if stepApplies(steps[i]) and not (Own.hiddenStep(steps[i]) or Own.dungeonHidden(steps[i])) then
			local whole = stepStatusOf(i) == "skipped"
			for _, goal in ipairs(steps[i].goals) do judge(i, goal, whole) end
		end
		cache.alone[i] = out
		return out
	end

	local first = i
	for j = i - 1, math.max(1, i - Own.LEFT_OUT_STEPS), -1 do
		local step = steps[j]
		if isSkipped(j) then break end
		if not (Own.hiddenStep(step) or Own.dungeonHidden(step)) then
			if stepApplies(step) then
				local any = false
				for g, goal in ipairs(step.goals) do
					if Guides.Matches(goal.only, player) and goalDone(j, g, goal) then
						any = true
						break
					end
				end
				if any then break end
			end
			first = j
		end
	end
	for j = first, i do
		local step = steps[j]
		planned(j)
		if not (Own.hiddenStep(step) or Own.dungeonHidden(step) or Own.gone(step)) then
			local when
			if not stepApplies(step) then
				local p = Own.whenFails(step)
				when = p and p.k ~= "dungeon" and Own.whenText(p) or nil
			end
			if when or stepApplies(step) then
				for _, goal in ipairs(step.goals) do
					judge(j, goal, j < i, when)
				end
			end
		end
	end
	cache[i] = out
	return out
end





Own.hiddenAtCache = setmetatable({}, { __mode = "k" })
function Own.hiddenAt(g)
	if not (g.hidden and g.base and g.fromBase) then return NONE end
	local at = Own.hiddenAtCache[g]
	if at then return at end
	at = {}
	local accepts, base = layoutOf(g.base).accepts, g.base.steps
	local qs = {}
	for q in pairs(g.hidden) do qs[#qs + 1] = q end
	table.sort(qs)
	for _, q in ipairs(qs) do
		local a = accepts[q] and accepts[q][1]
		if a then
			local t
			for b = a.s, #base do
				t = g.fromBase[b]
				if t then break end
			end
			t = t or #g.steps
			local h = g.hidden[q]
			at[t] = at[t] or {}
			at[t][#at[t] + 1] = { q = q, title = h.title, need = h.need, needTitle = h.needTitle }
		end
	end
	Own.hiddenAtCache[g] = at
	return at
end












Own.GRIND_NEXT, Own.GRIND_NEAR_YD, Own.GRIND_NEARBY, Own.GRIND_KEEP = 6, 400, 3, 5
Own.grindCache = {}
function Engine.GrindHint(i)
	local step = guide and type(i) == "number" and guide.steps[i]
	if not (step and stepApplies(step)) then return nil end
	if not player then refreshPlayer() end
	local gc, now = Own.grindCache, GetTime()
	if gc.guide == guide and gc.i == i and gc.level == player.level and now - gc.at < Own.GRIND_KEEP then return gc.hint or nil end
	local grind = false
	for g, goal in ipairs(step.goals) do
		if goal.t == "level" and goalApplies(goal) and not goalDone(i, g, goal) then grind = true end
	end
	gc.guide, gc.i, gc.level, gc.at, gc.hint = guide, i, player.level, now, false
	if not grind then return nil end
	local C = Compat()
	local level = player.level or 1
	local lo, hi, n = nil, nil, 0
	for s = i + 1, #guide.steps do
		local other = guide.steps[s]
		if stepApplies(other) and not Own.dungeonStep(other) then
			for _, goal in ipairs(other.goals) do
				local q, lvl = goal.quest, tonumber(goal.qlvl)
				if goal.t == "accept" and q and lvl and Guides.Matches(goal.only, player) and not questDone(q) and not C.IsOnQuest(q) then
					lo, hi, n = math.min(lo or lvl, lvl), math.max(hi or lvl, lvl), n + 1
				end
			end
		end
		if n >= Own.GRIND_NEXT then break end
	end







	local nearby = {}
	local c, px, py = C.GetPlayerWorldPosition()
	local seen, far = {}, {}
	local near2 = Own.GRIND_NEAR_YD ^ 2
	local function marks(goal)
		return greyNeed(goal) ~= false and not unavailableFor(goal) and not missingPre(goal)
	end
	local function farPassed(q)
		local list = far[q]
		far[q] = nil
		for k = 1, list and #list or 0 do
			if marks(list[k]) then return true end
		end
		return false
	end
	for s, other in ipairs(c and guide.steps or NONE) do
		if #nearby >= Own.GRIND_NEARBY then break end
		if stepApplies(other) then
			for _, goal in ipairs(other.goals) do
				local q = goal.quest
				if #nearby < Own.GRIND_NEARBY and goal.t == "accept" and q and not seen[q] and Guides.Matches(goal.only, player)
					and not questDone(q) and not C.IsOnQuest(q) then
					local fixed = not (goal.candidates or goal.spots or goal.gather)
					local wc, gx, gy
					if fixed then wc, gx, gy = Own.grindPoint(goal) end
					local near = fixed and wc == c and (gx - px) ^ 2 + (gy - py) ^ 2 <= near2
					if fixed and not near then
						far[q] = far[q] or {}
						far[q][#far[q] + 1] = goal
					elseif farPassed(q) then
						seen[q] = true
					elseif marks(goal) then
						seen[q] = true
						if not fixed then
							wc, gx, gy = worldPoint(goal)
							near = wc == c and (gx - px) ^ 2 + (gy - py) ^ 2 <= near2
						end
						if near then
							nearby[#nearby + 1] = { quest = q, title = titleOfQuest(q, goal.preTitles), share = Own.payShare(goal.qlvl, level), step = s }
						end
					end
				end
			end
		end
	end
	if not lo and #nearby == 0 then return nil end
	gc.hint = { lo = lo, hi = hi, nearby = nearby }
	return gc.hint
end



Own.grindPoints = setmetatable({}, { __mode = "k" })
function Own.grindPoint(goal)
	local p = Own.grindPoints[goal]
	if not p then
		local wc, gx, gy = worldPoint(goal)
		if not wc then return nil end
		p = { wc, gx, gy }
		Own.grindPoints[goal] = p
	end
	return p[1], p[2], p[3]
end







function Engine.StepGate(i)
	local step = guide and type(i) == "number" and guide.steps[i]
	if not step then return nil end
	if not player then refreshPlayer() end
	if Own.gone(step) or not Guides.Matches(step.only, player) then return 0 end
	if step.when == nil or Own.whenLatched(step) then return nil end
	local p = Own.whenFails(step)
	if p == nil then return nil end
	for k, q in ipairs(step.when) do
		if q == p then return k end
	end
	return 0
end











Own.shared = { views = {}, weak = { __mode = "v" } }
function Engine.GetStepView(i, shared)
	if shared and not Own.doneMemo then
		local c, now, moment = Own.shared, GetTime(), ns.Moment()
		if c.at ~= now or c.moment ~= moment or c.gen ~= generation or c.guide ~= guide then
			c.at, c.moment, c.gen, c.guide, c.views = now, moment, generation, guide, setmetatable({}, c.weak)
		end
		local v = c.views[i]
		if v == nil then
			v = Engine.GetStepView(i) or false
			c.views[i] = v
		end
		return v or nil
	end
	if Own.doneMemo then return Own.stepView(i) end
	Own.doneMemo = {}
	local seen = Own.comingSeen
	if seen == nil then Own.comingSeen = Own.momentComing() end
	local ok, view = pcall(Own.stepView, i)
	Own.doneMemo, Own.comingSeen = nil, seen
	if not ok then error(view, 0) end
	return view
end











Own.comingMoment = {}
function Own.momentComing()
	local m, now, moment = Own.comingMoment, GetTime(), ns.Moment()
	if m.at ~= now or m.moment ~= moment or m.gen ~= generation or m.guide ~= guide then
		m.at, m.moment, m.gen, m.guide, m.seen = now, moment, generation, guide, {}
	end
	return m.seen
end

function Own.stepView(i)
	if not guide or type(i) ~= "number" then return nil end
	local step = guide.steps[i]
	if not step then return nil end
	if not player then refreshPlayer() end
	local status = stepStatusOf(i)
	local groups, focus, groupOf = stepGroups(i)
	local goals = {}
	local shared
	for g, goal in ipairs(step.goals) do
		goals[g] = goalView(i, g, goal, status, groupOf[g])
		goals[g].pinOpen = Own.pinOpen(i, goal) or nil
		local v = goals[g]
		if v.progress and v.progress.kind == "shared" and v.status ~= "skipped" then
			shared = shared or {}
			if not shared[goal.item] then shared[goal.item] = v end
		end
	end
	if shared then
		for g, goal in ipairs(step.goals) do
			local first = shared[Own.paymentItem(goal)]
			if first and goals[g] ~= first then


				goals[g].folded, goals[g].progress = true, nil
			end
		end
	end







	for a, av in ipairs(goals) do
		local ag = step.goals[a]
		if ag.t == "accept" and ag.item and not ag.npc and not ag.object and av.status ~= "na" then
			for c = a - 1, 1, -1 do
				local cg = step.goals[c]
				if cg.t == "collect" and cg.item == ag.item and not cg.quest then
					local cv = goals[c]
					if cv.status ~= "na" and groupOf[c] == groupOf[a] then
						local starter = { item = ns.Names.Item(ag.item) or ag.itemName or cg.itemName, source = cv.source, note = cv.note }
						local open = av.status ~= "done" and av.status ~= "skipped"
						if open and cv.status ~= "done" and cv.status ~= "skipped" then
							av.folded = true
							cv.starter, cv.starterOf = starter, a
						else
							cv.folded = true
							starter.held = (open and cv.status == "done") or nil
							av.starter = starter
						end
					end
					break
				end
			end
		end
	end



	for g, gv in ipairs(goals) do
		local grp = groups[groupOf[g]]
		if gv.t == "goto" and not gv.entrance and step.title and step.goals[g].text == step.title and grp and grp.kind == "here" then
			gv.header = true
		end
	end
	local outGroups = {}
	for k, grp in ipairs(groups) do
		outGroups[k] = {
			kind = grp.kind,
			npc = grp.kind == "npc" and grp.id or nil,
			object = grp.kind == "object" and grp.id or nil,
			name = grp.name,
			map = grp.map, x = grp.x, y = grp.y, f = grp.f, z = grp.z,
			goals = grp.goals, done = grp.done, pending = grp.pending,
		}
	end













	local passed, held
	if Own.passedBy(i) then passed, held = Own.passedLine(step) end
	local title, travel = step.title, nil
	if status == "current" then
		local where = not Own.writtenTravel(step) and Own.carriedWhere(i)
		if where then
			title, travel = (step.title or "") .. " · " .. where, Own.travelWay(i)
		else
			title = Own.travelWay(i) or title
		end
	end
	return {
		index = i, title = title, travel = travel, note = step.note, image = step.image, status = status, goals = goals,
		groups = outGroups, focus = focus,
		current = status == "current" and (Own.currentGoal(i, groups, focus)) or nil,
		skipped = isSkipped(i), passed = passed, passedHeld = held or nil, live = computed,
		along = step.along, label = step.label,
		why = (passed and not held) and passed or Own.stepWhy(step, goals),
		chosen = type(step.chosen) == "string" and step.chosen or nil,
		section = Engine.GetSection(i),
	}
end








function Engine.GetAlong()
	local out = {}
	if not guide then return out end
	if not player then refreshPlayer() end
	for _, s in ipairs(Own.marksOf().along) do
		local listed = Own.alongListed(s)
		if listed then
			local step, goals = guide.steps[s], {}
			for g, goal in ipairs(step.goals) do
				if goal.t ~= "note" and (listed ~= "held" or Own.alongHeld(goal)) then
					local view = goalView(s, g, goal, "current", nil)
					if view.status == "active" then
						view.step = s
						goals[#goals + 1] = view
					end
				end
			end
			if #goals > 0 then
				local untilStep = type(step.along) == "string" and Own.marksOf().labels[step.along] or nil
				out[#out + 1] = { index = s, title = step.title, untilStep = untilStep, goals = goals }
			end
		end
	end
	for _, q in ipairs(Own.pinList()) do
		local goals = {}
		for _, e in ipairs(Own.pinGoals(q)) do
			local view = goalView(e[1], e[2], e[3], "current", nil)
			if view.status == "active" then
				view.step, view.pinned = e[1], q
				goals[#goals + 1] = view
			end
		end
		if #goals > 0 then out[#out + 1] = { pin = q, title = titleOfQuest(q), goals = goals } end
	end
	return out
end


































































































Own.HERE_MAX = 10
Own.HERE_SHOW = 3
Own.HERE_TAKES = 2
Own.HERE_ORDER = 30
Own.HERE_REPICK = 25
Own.HERE_ABOVE = 2
Own.HERE_MOBS_ABOVE = 1







Own.HERE_TOWN = 100
Own.HERE_FAR = 250
Own.HERE_AT = 30




Own.HERE_SOON_NEAR = 100
Own.HERE_SOON_SECONDS = 60
Own.HERE_SOON_STEPS = 8
Own.HERE_SOON_AWAY = { level = true, fly = true, hearth = true, wait = true, die = true }
Own.HERE_XP = 2
Own.HERE_SLACK = 10
Own.HERE_RECHECK = 15
Own.HERE_FLOOR = 8
Own.HERE_WINDING = 1.25
Own.HERE_CLEAR = 100 / 60
Own.HERE_SEEN = 30
Own.HERE_MOUSE = 5
Own.herePlates, Own.hereSeen = {}, {}
Own.HERE_AGAIN = 60

Own.hereExpiredAt = setmetatable({}, { __mode = "k" })
Own.HERE_MUTE = 120
Own.HERE_DISMISS_AWAY = 100




Own.hereStrikes = setmetatable({}, { __mode = "k" })
Own.hereMutes = setmetatable({}, { __mode = "k" })





function Own.hereDismiss(e)
	local n = (Own.hereStrikes[e.goal] or 0) + 1
	Own.herePickC = nil
	local m = nil
	if n < 2 then
		local c, x, y = Compat().GetPlayerWorldPosition()
		m = { at = GetTime(), c = c, x = x or 0, y = y or 0, far = false }
	end
	local group = e.group
	for k = 1, group and #group or 1 do
		local g = group and group[k].goal or e.goal
		Own.hereStrikes[g] = n
		if m then
			Own.hereMutes[g] = m
		else
			Own.hereQuiet[g], Own.hereMutes[g] = true, nil
		end
	end
end



function Own.hereGroupSet(e, t, value)
	local group = e.group
	if not group then
		t[e.goal] = value
		return
	end
	for k = 1, #group do t[group[k].goal] = value end
end







function Own.hereKey(e)
	local goal = e.goal
	local q = goal.quest
	if e.kind == "turnin" then return "t" .. q end
	if e.kind == "take" then return "a" .. q end
	if goal.oi ~= nil then return q .. ":o" .. tostring(goal.oi) end
	if goal.t == "collect" and goal.item then return q .. ":i" .. tostring(goal.item) end
	if goal.t == "kill" and type(goal.npc) == "number" then return q .. ":n" .. goal.npc end
	if goal.t == "complete" then return q .. ":c" end
	return false
end









function Own.hereGroups(list, n)
	local seen, kept = nil, 0
	for i = 1, n do
		local e = list[i]
		if e.visit then
			for _, a in ipairs(e.visit.accepts) do
				seen = seen or {}
				seen["a" .. a.quest] = true
			end
		end
	end
	local groups = nil
	for i = 1, n do
		local e = list[i]
		local key = Own.hereKey(e)
		e.key = key
		if not key then
			kept = kept + 1
			list[kept] = e
		elseif e.kind ~= "work" then
			if not (seen and seen[key]) then
				kept = kept + 1
				list[kept] = e
				seen = seen or {}
				seen[key] = true
			end
		else
			kept = kept + 1
			list[kept] = e
			groups = groups or {}
			local group = groups[key]
			if not group then
				groups[key] = { e }
			else
				group[#group + 1] = e
			end
		end
	end
	for i = kept + 1, n do list[i] = nil end
	for _, group in pairs(groups or {}) do
		if #group > 1 then
			local first = group[1]
			for k = 1, #group do
				local e = group[k]
				e.group, e.first, e.near = group, first.s, first.near
			end
		end
	end
	return kept
end






function Own.hereMuted(e)
	local m = Own.hereMutes[e.goal]
	return m ~= nil and (GetTime() - m.at < Own.HERE_MUTE or not m.far)
end
Own.HERE_CLEAR_MAX = 600
Own.HERE_SECONDS = 180
Own.HERE_STEP = 5
Own.HERE_WALK, Own.HERE_SPEED = 1.6, 7
Own.HERE_VERBS = { kill = true, collect = true, interact = true, use = true }
Own.HERE_HEARTH = { [8690] = true, [556] = true }
Own.hereAll, Own.hereAllN = {}, 0
Own.hereList, Own.hereN, Own.hereDirty = {}, 0, true
Own.hereOn, Own.hereOnN = {}, 0
Own.herePicked = {}
Own.hereQuiet = setmetatable({}, { __mode = "k" })
Own.hereTo = {}
Own.hereSoonAt, Own.hereSoonTo = {}, 0
Own.hereIndex = setmetatable({}, { __mode = "k" })
Own.HERE_INDEX_RETRY = 10








function Own.hereGoalsOn(c)
	local idx = Own.hereIndex[guide]
	if not idx or (idx.unplaced and GetTime() - idx.at >= Own.HERE_INDEX_RETRY) then
		idx = { at = GetTime(), unplaced = false, by = {}, uses = {}, worked = {} }
		local verbs = Own.HERE_VERBS
		for s, step in ipairs(guide.steps) do
			for g, goal in ipairs(step.goals) do
				if goal.t == "use" and goal.quest and goal.item then
					local items = idx.uses[goal.quest]
					if not items then
						items = {}
						idx.uses[goal.quest] = items
					end
					items[goal.item] = true
				end
				if goal.quest and verbs[goal.t] then idx.worked[goal.quest] = true end
				if goal.map and goal.quest and goal.x and goal.y and not goal.candidates
					and (verbs[goal.t] or goal.t == "turnin" or goal.t == "accept" or (goal.t == "complete" and not goal.escort))

					and not (goal.t == "use" and Own.useCompanion(s, g)) then
					local gc = goalWorld(goal)
					if gc then
						local list = idx.by[gc]
						if not list then
							list = {}
							idx.by[gc] = list
						end
						list[#list + 1] = s
						list[#list + 1] = g
					else

						idx.unplaced = true
					end
				end
			end
		end
		Own.hereIndex[guide] = idx
	end
	return idx.by[c]
end




function Own.hereShown()
	local shown = {}
	local steps = guide.steps
	for _, s in ipairs(Own.marksOf().along) do
		if Own.alongListed(s) then
			for _, goal in ipairs(steps[s].goals) do
				local q = goal.quest
				if q and shown[q] ~= true and Own.alongHeld(goal) then
					if goal.oi == nil then
						shown[q] = true
					else
						local t = shown[q] or {}
						t[goal.oi] = true
						shown[q] = t
					end
				end
			end
		end
	end
	return shown
end




function Own.hereNpcsOf(goal)
	local t = goal.t
	if t ~= "kill" and t ~= "collect" then return false end
	local ids = {}
	local function add(id)
		if type(id) == "number" then ids[#ids + 1] = id end
	end
	if type(goal.npc) == "table" then
		for _, id in ipairs(goal.npc) do add(id) end
	else
		add(goal.npc)
	end
	if t == "collect" then
		if goal.fromKind == "npc" then add(goal.fromId) end
		local QD = ns.QuestDB
		local r = goal.item and QD and QD.IsLoaded and QD.IsLoaded() and QD.ItemRecord and QD.ItemRecord(goal.item)
		if type(r) == "table" then
			for k = 1, (r[2] or 0) do add(r[1 + 2 * k]) end
		end
	end
	return #ids > 0 and ids or false
end



function Own.hereSaw(npc)
	local n = Own.hereSeen[npc]
	if n and n > 0 then return true end
	if npc == Own.hereTarget then return true end
	return npc == Own.hereMouse and GetTime() - (Own.hereMouseAt or 0) <= Own.HERE_MOUSE
end


function Own.hereUnitNpc(unit)
	if UnitIsDead and UnitIsDead(unit) then return nil end
	return Compat().GetNpcID(unit)
end



function Own.hereAgain(e)
	local at = Own.hereExpiredAt[e.goal]
	return not at or GetTime() - at >= Own.HERE_AGAIN
end

ns.RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit)
	if type(unit) ~= "string" then return end
	local npc = Own.hereUnitNpc(unit)
	local old = Own.herePlates[unit]
	if npc ~= old then
		if old then Own.hereSeen[old] = math.max(0, (Own.hereSeen[old] or 1) - 1) end
		Own.herePlates[unit] = npc
		if npc then Own.hereSeen[npc] = (Own.hereSeen[npc] or 0) + 1 end
		Own.herePickC = nil
	end
end)
ns.RegisterEvent("NAME_PLATE_UNIT_REMOVED", function(_, unit)
	local npc = Own.herePlates[unit]
	if npc then
		Own.herePlates[unit] = nil
		Own.hereSeen[npc] = math.max(0, (Own.hereSeen[npc] or 1) - 1)
	end
end)
ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() Own.hereTarget, Own.herePickC = Own.hereUnitNpc("target"), nil end)
ns.RegisterEvent("UPDATE_MOUSEOVER_UNIT", function()
	Own.hereMouse, Own.hereMouseAt, Own.herePickC = Own.hereUnitNpc("mouseover"), GetTime(), nil
end)



function Own.hereLevelOk(goal, top)
	local lvl = goal.lvl
	if goal.spots then
		for _, s in ipairs(goal.spots) do
			local l = s.lvl or lvl
			if not (l and l > top) then return true end
		end
		return false
	end
	return not (lvl and lvl > top)
end















function Own.hereSoon(s, goal, live)
	local steps, k = guide.steps, 0
	local npc, obj = goal.npc, goal.object
	local nc, nx, ny = goalWorld(goal)
	if not nc then return false end
	local near = Own.HERE_SOON_NEAR * Own.HERE_SOON_NEAR
	local budget = Own.HERE_SOON_SECONDS * Own.HERE_SPEED / Own.HERE_WINDING
	local yards, px, py = 0, nil, nil
	for i = live, #steps do
		local step = steps[i]
		if stepApplies(step) and not isSkipped(i) then
			if i == s then return true end
			for j, other in ipairs(step.goals) do
				local t = other.t
				if t ~= "note" and goalApplies(other) and not Own.goalSkipped(i, j) and not goalDone(i, j, other) then
					if i > live and ((npc and other.npc == npc) or (obj and other.object == obj)) then return true end
					if other.map and other.x and other.y then
						local oc, ox, oy = goalWorld(other)
						if not oc or oc ~= nc or (ox - nx) ^ 2 + (oy - ny) ^ 2 > near then return false end
						if px then yards = yards + ((ox - px) ^ 2 + (oy - py) ^ 2) ^ 0.5 end
						if yards > budget then return false end
						px, py = ox, oy
					elseif Own.HERE_SOON_AWAY[t] then
						return false
					end
				end
			end
			k = k + 1
			if k > Own.HERE_SOON_STEPS then return false end
		end
	end
	return false
end





function Own.hereSoonOf(s, goal, live)
	local at = Own.hereSoonAt
	if s <= Own.hereSoonTo or (goal.npc and at[goal.npc]) or (goal.object and at[-goal.object]) then return Own.hereSoon(s, goal, live) end
	return false
end








































Own.AHEAD = 5
Own.LOG_SPARE = 2
Own.LIMIT_SHARE = 0.6
Own.GOAL_SECONDS = 10




function Own.logRoom()
	local m = Own.doneMemo
	if m and m.logRoom then return m.logRoom end
	local C = Compat()


	local room = C.GetLogCap() - Own.LOG_SPARE - #C.GetLogQuests()
	if m then m.logRoom = room end
	return room
end

Own.READY_NONE = {}







function Own.aheadLimitOk(a, npc, c, x, y)
	local steps, q = guide.steps, a.quest
	local yards, secs = 0, 0
	for i = computed, #steps do
		local step = steps[i]
		if stepApplies(step) and not isSkipped(i) then
			for j, other in ipairs(step.goals) do
				if goalApplies(other) and not (npc and other.npc == npc) and (other.quest == q or not goalDone(i, j, other)) and other.t ~= "note" then
					if other.map and other.x and other.y then
						local oc, ox, oy = goalWorld(other)
						if oc ~= c then return false end
						yards, x, y = yards + ((ox - x) ^ 2 + (oy - y) ^ 2) ^ 0.5, ox, oy
					end
					secs = secs + Own.GOAL_SECONDS
					if other.t == "turnin" and other.quest == q then
						return secs + yards * Own.HERE_WINDING / Own.HERE_SPEED <= a.limit * Own.LIMIT_SHARE
					end
				end
			end
		end
	end
	return false
end










function Engine.RouteSeconds(q)
	if not (guide and computed and q) then return nil end
	local c, x, y = Compat().GetPlayerWorldPosition()
	if not c then return nil end
	local steps, yards, secs, errands, far = guide.steps, 0, 0, 0, false
	for i = computed, #steps do
		local step = steps[i]
		if stepApplies(step) and not isSkipped(i) then
			for j, goal in ipairs(step.goals) do
				local t = goal.t
				if t ~= "note" and goalApplies(goal) and not Own.goalSkipped(i, j) and not goalDone(i, j, goal) then
					local oc, ox, oy
					if goal.map and goal.x and goal.y then oc, ox, oy = goalWorld(goal) end
					if t == "turnin" and goal.quest == q then
						if not oc then return nil end
						if errands == 0 then return 0, i, j end
						if far or oc ~= c then return math.huge, i, j end
						yards = yards + ((ox - x) ^ 2 + (oy - y) ^ 2) ^ 0.5
						return secs + yards * Own.HERE_WINDING / Own.HERE_SPEED, i, j
					end
					errands = errands + 1
					secs = secs + Own.GOAL_SECONDS
					if Own.HERE_SOON_AWAY[t] or (oc and oc ~= c) then
						far = true
					elseif oc then
						yards, x, y = yards + ((ox - x) ^ 2 + (oy - y) ^ 2) ^ 0.5, ox, oy
					end
				end
			end
		end
	end
	return nil
end







function Own.aheadOk(i, j, a, ready, near)
	local q = a.quest
	if not q then return false, "no quest" end
	if a.optional then return false, "optional" end

	if a.either then return false, "either" end
	if Own.goalSkipped(i, j) then return false, "goal skipped" end
	if not goalApplies(a) then return false, "goal not for this character" end
	if Own.groupPending(guide.steps[i]) then return false, "the group waits" end
	if Own.dungeonPending(guide.steps[i]) then return false, "the dungeon question waits" end

	if a.group and Own.groupAnswer(q) ~= "do" then return false, "group quest not chosen" end
	local C = Compat()
	if C.IsOnQuest(q) then return false, "in the log" end
	if questDone(q) then return false, "done" end
	if Own.questSkipped(q) then return false, "quest skipped" end
	if layoutOf(guide).abandons[q] then return false, "abandoned later" end
	local lvl = tonumber(a.minLevel)
	if lvl and (player.level or 1) < lvl then return false, "needs level " .. lvl end
	local qlvl = tonumber(a.qlvl)
	if qlvl and qlvl > (player.level or 1) + Own.HERE_ABOVE then return false, "quest level " .. qlvl .. " too high" end
	if a.limit and not near then return false, "timed" end


	if a.escort then return false, "escort" end
	local u = unavailableFor(a)
	if u then return false, "unavailable (" .. tostring(u.reason) .. ")" end
	if ready then
		local function met(p) return questDone(p) or ready[p] end


		local parent = tonumber(a.parent)
		if parent and (not C.IsOnQuest(parent) or ready[parent]) then return false, "needs active quest " .. parent end


		if a.object and not (parent or a.pre or a.preAll) then
			local goals = guide.steps[i].goals
			for n = 1, j - 1 do
				local before = goals[n]
				if before.t == "turnin" and before.object == a.object and not before.optional
					and Guides.Matches(before.only, player) and not met(before.quest) then
					return false, "hand in " .. before.quest .. " first"
				end
			end
		end
		if type(a.preAll) == "table" then
			for _, p in ipairs(a.preAll) do
				if not met(p) then return false, "needs " .. p end
			end
		end
		if type(a.pre) == "table" and #a.pre > 0 then
			local any = false
			for _, p in ipairs(a.pre) do
				if met(p) then any = true end
			end
			if not any then return false, "needs " .. a.pre[1] end
		end
	end
	if a.limit then
		local c, x, y = goalWorld(a)
		if not (c and Own.aheadLimitOk(a, a.npc, c, x, y)) then return false, "timed: the walk to its hand-in does not fit" end
	end
	return true
end





function Own.aheadWants(q)
	if guide == nil or not computed then return false, "no guide placed" end
	if ns.Party and ns.Party.HoldsQuest(q) then return false, "the group holds it" end
	local npc = Compat().GetNpcID("npc")
	if not npc then return false, "no NPC" end
	if not player then refreshPlayer() end
	local steps, k = guide.steps, 0
	for i = computed + 1, #steps do
		local step = steps[i]
		if stepApplies(step) and not isSkipped(i) then
			k = k + 1
			for j, a in ipairs(step.goals) do
				if a.t == "accept" and a.quest == q and a.npc == npc then
					local ok, why = Own.aheadOk(i, j, a, nil, k <= Own.AHEAD)
					if not ok then return false, ("%s (step %d)"):format(why, i) end
					local room = Own.logRoom()
					if room < 1 then return false, ("log full (room %d, step %d)"):format(room, i) end
					return true
				end
			end
		end
	end
	if layoutOf(guide).accepts[q] then return false, ("no accept here after step %d"):format(computed) end
	return Own.laterWants(q, npc)
end

Own.NEXT_MAX = 8






function Own.inGuide(g, fn, ...)
	local was, seen = guide, Own.comingSeen
	guide, Own.comingSeen = g, nil
	local ok, a, b = pcall(fn, ...)
	guide, Own.comingSeen = was, seen
	if not ok then error(a, 0) end
	return a, b
end









function Own.laterGuides()
	local list, from = {}, guide
	if not (from.category == nil or from.category == "Leveling") then return list, nil end
	if not player then refreshPlayer() end
	local level, seen = player.level or 1, { [from.id] = true }
	while #list < Own.NEXT_MAX do
		local id, asks = routeNext(from)
		local g = not asks and id and not seen[id] and Guides.Get(id) or nil
		if not (g and Guides.GuideMatches(g, player)) then break end
		seen[id] = true
		if (tonumber((Guides.Levels(g, player.faction))) or 1) > level + Own.HERE_ABOVE then return list, g end
		list[#list + 1] = g
		from = g
	end
	return list, nil
end





function Own.laterOk(s, j, a, ready)
	if not stepApplies(guide.steps[s]) then return false, "step not for this character" end
	if isSkipped(s) then return false, "step skipped" end
	return Own.aheadOk(s, j, a, ready, false)
end







function Own.laterWants(q, npc)
	local later, past = Own.laterGuides()
	local dropped = layoutOf(guide).abandons[q] and guide.id or nil
	for _, g in ipairs(later) do
		local l = layoutOf(g)
		for _, t in ipairs(l.accepts[q] or NONE) do
			if t.goal.npc == npc then
				if dropped then return false, ("abandoned later (%s)"):format(dropped) end
				local j = 1
				while t.step.goals[j] ~= t.goal do j = j + 1 end
				local ok, why = Own.inGuide(g, Own.laterOk, t.s, j, t.goal, nil)
				if not ok then return false, ("%s (%s step %d)"):format(why, g.id, t.s) end
				local room = Own.logRoom()
				if room < 1 then return false, ("log full (room %d, %s step %d)"):format(room, g.id, t.s) end
				return true, nil, g, t.goal
			end
		end
		if l.abandons[q] then dropped = dropped or g.id end
	end
	if past then
		for _, t in ipairs(layoutOf(past).accepts[q] or NONE) do
			if t.goal.npc == npc then
				return false, ("%s starts at level %d (step %d)"):format(past.id, tonumber((Guides.Levels(past, player.faction))) or 1, t.s)
			end
		end
	end
	return false, ("no accept here after step %d"):format(computed)
end



function Own.stepPoint(i, last)
	local goals = guide.steps[i].goals
	local from, to, by = 1, #goals, 1
	if last then from, to, by = #goals, 1, -1 end
	for j = from, to, by do
		local other = goals[j]
		if other.map and other.x and other.y and goalApplies(other) and not Own.goalSkipped(i, j) and not goalDone(i, j, other) then
			local c, x, y = goalWorld(other)
			if c then return c, x, y end
		end
	end
	return nil
end





function Own.hereVisit(s, goal, live)
	local steps, npc, obj = guide.steps, goal.npc, goal.object
	local nc, nx, ny = goalWorld(goal)
	if not (nc and (npc or obj)) then return nil end
	local r, k = nil, 0
	for i = live + 1, #steps do
		if stepApplies(steps[i]) and not isSkipped(i) then
			if i == s then r = i end
			for j, other in ipairs(steps[i].goals) do
				if not r and ((npc and other.npc == npc) or (obj and other.object == obj)) and goalApplies(other) and not goalDone(i, j, other) then r = i end
			end
			if r then break end
			k = k + 1
			if k >= Own.AHEAD then return nil end
		end
	end
	if not r then return nil end
	local C = Compat()
	local ready, accepts, out = { [goal.quest] = true }, {}, 1
	for j, other in ipairs(steps[r].goals) do
		if other.t ~= "note" and goalApplies(other) and not Own.goalSkipped(r, j) and not goalDone(r, j, other) then
			local at = (npc and other.npc == npc) or (obj and other.object == obj)
			if not at then return nil end
			if other.t == "turnin" and C.IsQuestReadyForTurnIn(other.quest) then
				if not ready[other.quest] then ready[other.quest], out = true, out + 1 end
			elseif other.t == "accept" then
				accepts[#accepts + 1] = j
			else
				return nil
			end
		end
	end
	if Own.logRoom() + out < #accepts then return nil end
	for n, j in ipairs(accepts) do
		local a = steps[r].goals[j]
		if not Own.aheadOk(r, j, a, ready, true) then return nil end
		accepts[n] = a
	end


	local pc, px, py
	for i = r - 1, live, -1 do
		if stepApplies(steps[i]) and not isSkipped(i) then
			pc, px, py = Own.stepPoint(i, true)
			if pc then break end
		end
	end
	if pc ~= nc then return nil end
	local qc, qx, qy
	for i = r + 1, #steps do
		if stepApplies(steps[i]) and not isSkipped(i) then
			qc, qx, qy = Own.stepPoint(i, false)
			if qc then break end
		end
	end
	local yards = ((nx - px) ^ 2 + (ny - py) ^ 2) ^ 0.5
	if qc == nc then yards = yards + ((qx - nx) ^ 2 + (qy - ny) ^ 2) ^ 0.5 - ((qx - px) ^ 2 + (qy - py) ^ 2) ^ 0.5 end


	local credit = yards * Own.HERE_WINDING / Own.HERE_SPEED
	if credit < Own.HERE_SLACK then return nil end
	return { r = r, accepts = accepts, credit = credit }
end






Own.herePlan = { at = {} }
function Own.herePlanned(s, live, level)
	local m = Own.herePlan
	if m.guide ~= guide or m.live ~= live or m.level ~= level then
		m.guide, m.live, m.level, m.at = guide, live, level, {}
	end
	local n = m.at[s]
	if n then return n end
	n = level
	local steps = guide.steps
	for i = live, s - 1 do
		if stepApplies(steps[i]) and not isSkipped(i) then
			for _, goal in ipairs(steps[i].goals) do
				local l = goal.t == "level" and tonumber(goal.level)
				if l and l > n and goalApplies(goal) then n = l end
			end
		end
	end
	local Lv = ns.Levels
	local run = Lv and Lv.ForGuide and Lv.ForGuide(guide.id, nil, live, s)
	local to = type(run) == "table" and run.to
	if to and type(to.level) == "number" and to.level > n then n = to.level end
	m.at[s] = n
	return n
end




function Own.hereXpLoss(s, goal, live)
	local Lv = ns.Levels
	if not (Lv and Lv.Share and Lv.QuestLevel) then return false end
	local q = Lv.QuestLevel(goal.quest, guide)
	if not q then return false end
	local level = player.level or 1
	return Lv.Share(Own.herePlanned(s, live, level), q) < Lv.Share(level, q)
end











function Own.hereCarries(q)
	local Q = ns.QuestDB
	local r = Q and Q.IsLoaded() and Q.QuestRecord(q)
	local v = r and r[Q.F.ITEMS]
	if not v then return true end
	local idx = Own.hereIndex[guide]
	local own = idx and idx.uses[q]
	local C, uses = Compat(), false
	for _, id in Q.Each(v) do
		if not (own and own[id]) and Q.UsesOnly(q, id) then
			if C.GetItemCount(id) > 0 then return true end
			uses = true
		end
	end
	return not uses
end








function Own.hereAfterOwn(s, g, q)
	local Q = ns.QuestDB
	if not (Q and Q.IsLoaded()) then return false end
	local goals = guide.steps[s].goals
	for i = 1, g - 1 do
		local other = goals[i]
		if other.t == "collect" and other.quest == nil and other.item and Q.UsesOnly(q, other.item)
			and goalApplies(other) and not goalDone(s, i, other) then
			return true
		end
	end
	return false
end


function Own.huntPartnerPickup(quest, live, last)
	local C, ready, freed = Compat(), Own.READY_NONE, 0
	for i = live, last do
		local step = guide.steps[i]
		if stepApplies(step) and not isSkipped(i) then
			for j, g in ipairs(step.goals) do
				if g.t == "accept" and g.quest == quest and Own.aheadOk(i, j, g, ready, true) and Own.logRoom() + freed > 0 then return true end
				if g.t == "turnin" and not g.optional and C.IsOnQuest(g.quest) and not ready[g.quest]
					and goalApplies(g) and not Own.goalSkipped(i, j) and not Own.questSkipped(g.quest) then
					if ready == Own.READY_NONE then ready = {} end
					ready[g.quest], freed = true, freed + 1
				end
			end
		end
	end
	return false
end


function Own.huntSources(goal)
	if goal.t == "kill" then return goal.npc end
	if goal.t ~= "collect" or goal.fromKind == "object" then return nil end
	local list = goal.fromNpcs
	if list and #list > 1 then return list end
	return (goal.fromKind == "npc" and goal.fromId) or (list and list[1] and list[1].npc)
end

function Own.huntNpc(source)
	return type(source) == "table" and source.npc or source
end

function Own.huntShares(a, b)
	if type(a) == "number" then
		if type(b) == "number" then return a == b end
		for _, source in ipairs(b) do
			if Own.huntNpc(source) == a then return true end
		end
	else
		for _, source in ipairs(a) do
			if Own.huntShares(Own.huntNpc(source), b) then return true end
		end
	end
	return false
end



function Own.huntLocalSources(goal, sources)
	if type(sources) == "number" or not (goal.spots and goal.fromNpcsAt) then return nil end
	local at, i = {}, 0
	for group in (goal.fromNpcsAt .. ";"):gmatch("([^;]*);") do
		i = i + 1
		local list = {}
		for n in group:gmatch("%d+") do
			local source = sources[tonumber(n)]
			if source then list[#list + 1] = Own.huntNpc(source) end
		end
		at[i] = list
	end
	return at
end



function Own.huntInCamp(sources, map, c, x, y, radius, partners)
	for _, p in ipairs(partners) do
		local other, ids, localIds = p.goal, p.sources, p.at
		local placed = type(ids) == "number"
		if other.map == map and other.spots then
			for i, spot in ipairs(other.spots) do
				local here = localIds and localIds[i]
				if (here or placed) and Own.huntShares(sources, here or ids) then
					local d = Spots.dist(other, spot, c, x, y)
					if d and d <= radius + (spot.r or 0) then return true end
				end
			end
		elseif other.map == map and placed and Own.huntShares(sources, ids) then
			local oc, ox, oy = goalWorld(other)
			if oc == c and (ox - x) ^ 2 + (oy - y) ^ 2 <= radius ^ 2 then return true end
		end
	end
	return false
end

function Own.huntSharesAny(npc, partners)
	for _, p in ipairs(partners) do
		if Own.huntShares(npc, p.sources) then return true end
	end
	return false
end

Own.HERE_HUNT_POINT = 10



function Own.waitForHuntPartner(s, goal, live, nearTo)
	if s <= live then return false end
	local sources = Own.huntSources(goal)
	if not sources then return false end
	local C, last, partners = Compat(), math.min(nearTo, s - 1)
	for gi, other in ipairs(guide.steps[s].goals) do
		local q = other.quest
		if q and q ~= goal.quest
			and not C.IsOnQuest(q) and not questDone(q) and not Own.questSkipped(q)
			and Guides.Matches(other.only, player) and not Own.goalSkipped(s, gi) then
			local ids = Own.huntSources(other)
			if ids and Own.huntShares(sources, ids) and Own.huntPartnerPickup(q, live, last) then

				if type(sources) == "number" then return true end
				partners = partners or {}
				partners[#partners + 1] = { goal = other, sources = ids, at = Own.huntLocalSources(other, ids) }
			end
		end
	end
	if not partners then return false end
	if not goal.spots then
		local c, x, y = goalWorld(goal)
		return c and Own.huntInCamp(sources, goal.map, c, x, y, Own.HERE_HUNT_POINT, partners) or false
	end
	local at, deferred = Own.huntLocalSources(goal, sources), false
	for i, spot in ipairs(goal.spots) do
		local here, wait = at and at[i], false
		if here then
			wait = #here > 0
			for _, id in ipairs(here) do
				if not Own.huntSharesAny(id, partners) then wait = false; break end
			end
		else
			local c, x, y = C.MapToWorld(goal.map, spot.x, spot.y, goal.f)
			wait = c and Own.huntInCamp(sources, goal.map, c, x, y, spot.r or 0, partners)
		end
		if wait then
			deferred = deferred or {}
			deferred[spot] = true
		end
	end
	return deferred
end







function Own.hereFits(s, g, goal, live, shown, nearTo)
	local q, t = goal.quest, goal.t
	local C = Compat()
	local liveGoals = guide.steps[live].goals
	if t == "accept" then






		if not Own.hereTurnins or not Own.aheadOk(s, g, goal, Own.READY_NONE) then return nil end
		for _, other in ipairs(liveGoals) do
			if other.t == "accept" and other.quest == q then return nil end
		end
		return "take", 0, Own.hereSoonOf(s, goal, live)
	end
	if not (goalApplies(goal) or Own.behindGoal(goal)) or Own.goalSkipped(s, g) or unavailableFor(goal) then return nil end
	if t == "turnin" then
		if not Own.hereTurnins or not C.IsQuestReadyForTurnIn(q) or goalDone(s, g, goal) then return nil end
		for _, other in ipairs(liveGoals) do
			if other.t == "turnin" and other.quest == q then return nil end
		end
		return "turnin", 0, Own.hereSoonOf(s, goal, live)
	end


	for _, p in ipairs(guide.steps[s].when or NONE) do
		if p.k == "group" and not p.neg and Own.groupAnswer(p.q) ~= "do" then return nil end
	end



	if t == "complete" then
		local idx = Own.hereIndex[guide]
		if idx and idx.worked[q] then return nil end
	end
	if C.IsQuestReadyForTurnIn(q) or ns.CharState().pinnedQuests[q] then return nil end
	local sh = shown[q]
	if sh and (sh == true or goal.oi == nil or sh[goal.oi]) then return nil end
	local done, cur, max = goalDone(s, g, goal)
	if done then return nil end
	for lg, other in ipairs(liveGoals) do
		if other.quest == q and other.oi == goal.oi and (Own.HERE_VERBS[other.t] or other.t == "complete") and goalApplies(other) and not goalDone(live, lg, other) then return nil end
	end
	if t == "use" and goal.item and C.GetItemCount(goal.item) < 1 then return nil end
	if t == "interact" and not Own.hereCarries(q) then return nil end
	if Own.hereAfterOwn(s, g, q) then return nil end
	if not Own.hereLevelOk(goal, Own.hereTop) then return nil end
	local wait = Own.waitForHuntPartner(s, goal, live, nearTo)
	if wait == true then return nil end
	local left = (max or goal.count or 1) - (cur or 0)
	if left < 1 then return nil end
	return "work", left, false, wait
end













Own.STRAND_STEP = -2
Own.strandGoals, Own.strandMap = {}, nil



function Own.handedInAhead(q, live)
	for _, t in ipairs(layoutOf(guide).turnins[q] or NONE) do
		if t.s >= live and stepApplies(t.step) and not isSkipped(t.s) and goalApplies(t.goal) then return true end
	end
	return false
end









function Own.skipLeftWork(s, goal, live)
	local q = goal.quest
	if not (q and Own.HERE_VERBS[goal.t] and isSkipped(s)) then return false end
	local step = guide.steps[s]
	local other = false
	for _, x in ipairs(step.goals) do
		if x.quest and x.quest ~= q then other = true break end
	end
	if not other or not Guides.Matches(step.only, player) then return false end
	return Compat().IsOnQuest(q) and not Own.questSkipped(q) and Own.handedInAhead(q, live)
end






function Own.strandGoal(q, map)
	if Own.strandMap ~= map then Own.strandGoals, Own.strandMap = {}, map end
	local goal = Own.strandGoals[q]
	if goal ~= nil then return goal or nil end
	local X, Lk = ns.Codex, ns.Lookup
	local rec = X and X.Quest and Lk and Lk.QuestEnd and X.Quest(q)
	if not rec then return nil end
	local e = Lk.QuestEnd(rec["end"], ns.PlayerPoint(), nil, true)
	local sp = e and not e.hostile and e.spawn
	goal = false
	if sp and sp.map == map then
		goal = { t = "turnin", quest = q, title = Compat().GetQuestTitle(q) or rec.title, map = sp.map, x = sp.x, y = sp.y, f = sp.f, z = sp.z,
			npc = e.npc, npcName = e.npc and e.name or nil, object = e.object, objName = e.object and e.name or nil }

		if Lk.Walk then Lk.Walk(goal) end
	end
	Own.strandGoals[q] = goal
	return goal or nil
end




function Own.hereStranded(list, n, live)
	if not Own.hereTurnins then return n end
	local C = Compat()
	local map = C.GetPlayerMapPosition()
	if not map then return n end
	local have
	for _, q in ipairs(C.GetLogQuests() or NONE) do
		if C.IsQuestReadyForTurnIn(q) and not Own.questSkipped(q) and not Own.handedInAhead(q, live) then
			if not have then
				have = {}
				for i = 1, n do have[list[i].goal.quest or 0] = true end
			end
			local goal = not have[q] and Own.strandGoal(q, map)
			if goal then
				local plan = ns.RoutePlan and ns.RoutePlan.GetTurnIn(q)


				local later = plan and not plan.pickupOnly and (plan.status == "later" or plan.status == "future" or plan.status == "other")
				n = n + 1
				list[n] = { s = Own.STRAND_STEP, g = q, goal = goal, kind = "turnin", left = 0, places = 1,
					npcs = false, seen = false, spot = false, d = false, pick = 0,
					budget = Own.hereSeconds, xp = false, soon = false, visit = false, detour = 0, town = false, near = false, key = "t" .. q,
					sub = later and L["Handed in later on the route"] or L["Not handed in on the route ahead"],
					on = false, since = 0, yards = 0, serial = 0, view = false }
			end
		end
	end
	return n
end













Own.OFF_STEP = -4
Own.offGoals, Own.offMap = {}, nil



function Own.workedAhead(q, live)

	local idx = Own.hereIndex[guide]
	if idx and idx.worked and not idx.worked[q] then return false end
	local steps = guide.steps
	for s = live, #steps do
		local step = steps[s]
		if stepApplies(step) and not isSkipped(s) then
			for _, goal in ipairs(step.goals) do
				if goal.quest == q and Own.HERE_VERBS[goal.t] and goalApplies(goal) then return true end
			end
		end
	end
	return false
end


function Own.hereOffRoute(list, n, live)
	local Q = ns.QuestDB
	if not (Q and Q.IsLoaded()) then return n end
	local C = Compat()
	local map = C.GetPlayerMapPosition()
	if not map then return n end
	if Own.offMap ~= map then Own.offGoals, Own.offMap = {}, map end
	local have
	for _, q in ipairs(C.GetLogQuests() or NONE) do
		if not C.IsQuestReadyForTurnIn(q) and not C.IsQuestFailed(q) and not Own.questSkipped(q)
			and not Own.workedAhead(q, live) and not Own.handedInAhead(q, live) then
			if not have then
				have = {}
				for i = 1, n do have[list[i].goal.quest or 0] = true end
			end
			if not have[q] then
				for line, o in ipairs(C.GetQuestObjectives(q) or NONE) do
					if not o.finished then
						local g = q * 100 + line
						local goal = Own.offGoals[g]
						if goal == nil then
							goal = Own.objectiveGoal(q, line, o)
							if not (goal.map == map and goal.spots and Own.HERE_VERBS[goal.t]) then goal = false end
							Own.offGoals[g] = goal
						end
						if goal then
							local plan = ns.RoutePlan and ns.RoutePlan.GetTurnIn(q)
							local later = plan and not plan.pickupOnly and (plan.status == "later" or plan.status == "future" or plan.status == "other")
							n = n + 1
							list[n] = { s = Own.OFF_STEP, g = g, goal = goal, kind = "work", left = o.numRequired - o.numFulfilled, places = #goal.spots,
								npcs = Own.hereNpcsOf(goal), wait = false, seen = false, spot = false, d = false, pick = 0,
								budget = Own.hereSeconds, xp = false, soon = false, visit = false, detour = 0, town = false, near = false,
								key = q .. ":o" .. line,
								sub = later and L["Handed in later on the route"] or L["Not handed in on the route ahead"],
								tip = L["A quest in your log with an objective nearby that the route doesn't do here."],
								opened = false, on = false, since = 0, yards = 0, serial = 0, view = false }
						end
					end
				end
			end
		end
	end
	return n
end










Own.NEXT_STEP = -3
Own.nextGoals = {}
function Own.hereNext(list, n)
	if not Own.hereTurnins then return n end
	local later = Own.laterGuides()
	if #later == 0 then return n end
	local C = Compat()
	local c = C.GetPlayerWorldPosition()
	if not c then return n end
	local level = player.level or 1
	local topQ, mine = level + Own.HERE_ABOVE, layoutOf(guide)
	local dropped, have, room = mine.abandons, nil, nil
	for _, g in ipairs(later) do
		local idx = Own.inGuide(g, Own.hereGoalsOn, c)
		for i = 1, idx and #idx or 0, 2 do
			local s, j = idx[i], idx[i + 1]
			local goal = g.steps[s].goals[j]
			local q = goal.quest
			if goal.t == "accept" and not mine.accepts[q] and not dropped[q] and not goal.limit and not goal.optional and not goal.either
				and (tonumber(goal.qlvl) or 0) <= topQ and (tonumber(goal.minLevel) or 0) <= level
				and not C.IsOnQuest(q) and not questDone(q) and not missingPre(goal) then
				if not have then
					have = {}
					for m = 1, n do have[list[m].key or false] = true end
				end
				if room == nil then room = Own.logRoom() >= 1 end
				if not room then return n end
				if not have["a" .. q] and Own.inGuide(g, Own.laterOk, s, j, goal, Own.READY_NONE) then
					have["a" .. q] = true
					Own.nextGoals[q] = goal
					n = n + 1
					list[n] = { s = Own.NEXT_STEP, g = q, goal = goal, kind = "take", left = 0, places = 1,
						npcs = false, seen = false, spot = false, d = false, pick = 0,
						budget = Own.hereSeconds, xp = false, soon = false, visit = false, detour = 0, town = false, near = false, key = "a" .. q,
						sub = L["For %s, later on your route."]:format(g.title or g.id), later = g,
						tip = L["A guide later on your route takes this quest here: taken now, its step is done when you get there."],
						on = false, since = 0, yards = 0, serial = 0, view = false }
				end
			end
		end

		local abandons = layoutOf(g).abandons
		if next(abandons) then
			local both = {}
			for q in pairs(dropped) do both[q] = true end
			for q in pairs(abandons) do both[q] = true end
			dropped = both
		end
	end
	return n
end













Own.DUNGEON_STEP = -5
Own.dungeonGoals = {}
function Own.hereDungeons(list, n)
	local Dg = ns.Dungeons
	if not (ns.Get("behavior.whileHereDungeons") and Dg and Dg.TakeNow and Dg.IsEnabled and Dg.IsEnabled()) then return n end
	local C = Compat()
	local map = C.GetPlayerMapPosition()
	if not map or Own.logRoom() < Dg.TAKE_ROOM then return n end
	local mine, have = layoutOf(guide), nil
	for _, t in ipairs(Dg.TakeNow(player.level or 1)) do
		local q, pt = t.quest, t.giver
		if pt.map == map and not mine.accepts[q] and not C.IsOnQuest(q) and not questDone(q) then
			if not have then
				have = {}
				for m = 1, n do have[list[m].key or false] = true end
			end
			if not have["a" .. q] then
				have["a" .. q] = true
				local goal = Own.dungeonGoals[q]
				if not goal then
					local npc = pt.kind == "npc"
					goal = { t = "accept", quest = q, title = C.GetQuestTitle(q) or t.title, map = pt.map, x = pt.x, y = pt.y, f = pt.f,
						npc = npc and pt.id or nil, npcName = npc and pt.name or nil, object = not npc and pt.id or nil, objName = not npc and pt.name or nil }
					Own.dungeonGoals[q] = goal
				end
				local range = t.minLevel and t.maxLevel and t.minLevel ~= t.maxLevel and ("%d-%d"):format(t.minLevel, t.maxLevel) or tostring(t.minLevel or "")
				n = n + 1
				list[n] = { s = Own.DUNGEON_STEP, g = q, goal = goal, kind = "take", left = 0, places = 1,
					npcs = false, seen = false, spot = false, d = false, pick = 0,
					budget = Own.hereSeconds, xp = false, soon = false, visit = false, detour = 0, town = false, near = false, key = "a" .. q,
					sub = L["For %s (levels %s), to carry until then"]:format(t.name or t.key, range), dungeon = t.key,
					tip = t.forQuest and L["It opens a quest for %s: take it as you pass, and the dungeon's quest is ready when you get there."]:format(t.name or t.key)
						or L["A quest for %s: take it as you pass, and it is in your log when you get there."]:format(t.name or t.key),
					on = false, since = 0, yards = 0, serial = 0, view = false }
			end
		end
	end
	return n
end












Own.hereDirects = setmetatable({}, { __mode = "k" })



function Own.itemGate(step)
	local gated = false
	for _, p in ipairs(step.when or NONE) do
		if p.k == "has" and not p.neg then
			if not Own.predicateHolds(p) then return true, false end
			gated = true
		end
	end
	return gated, gated
end



function Own.hereDirect(list, n, live, nearTo)
	if not Own.hereTurnins then return n end
	local idx = Own.hereDirects[guide]
	if not idx then
		idx = {}
		for s, step in ipairs(guide.steps) do
			if Own.itemGate(step) then
				for g, goal in ipairs(step.goals) do
					if goal.t == "turnin" and goal.direct and goal.quest and goal.map then
						idx[#idx + 1] = s
						idx[#idx + 1] = g
					end
				end
			end
		end
		Own.hereDirects[guide] = idx
	end
	if #idx == 0 then return n end
	local C, steps = Compat(), guide.steps
	local map = C.GetPlayerMapPosition()
	if not map then return n end
	local have
	for i = 1, #idx, 2 do
		local s, g = idx[i], idx[i + 1]
		local step = steps[s]
		local goal = step.goals[g]
		local q = goal.quest
		local ahead = s > live
		if s ~= live and goal.map == map and select(2, Own.itemGate(step)) and Guides.Matches(step.only, player)
			and not (ahead and (not stepApplies(step) or isSkipped(s)))
			and goalApplies(goal) and not C.IsQuestCompleted(q) and not goalDone(s, g, goal) and not Own.questSkipped(q) then
			if not have then
				have = {}
				for j = 1, n do have[list[j].goal.quest or 0] = true end
			end
			if not have[q] then
				have[q] = true
				n = n + 1
				list[n] = { s = s, g = g, goal = goal, kind = "turnin", left = 0, places = 1,
					npcs = false, seen = false, spot = false, d = false, pick = 0,
					budget = Own.hereSeconds, xp = false, soon = ahead and Own.hereSoonOf(s, goal, live) or false, visit = false,
					detour = 0, town = false, near = not ahead or s <= nearTo, key = "t" .. q,
					on = false, since = 0, yards = 0, serial = 0, view = false }
			end
		end
	end
	return n
end







Own.hereQueued = false
function Own.hereLater()
	Own.hereQueued = false
	if not (Own.hereDirty or Own.hereGuide ~= guide) then return end
	if Compat().InCombat() then
		Own.hereOwed = true
		return
	end
	Own.hereOwed = false
	local aimed = Own.hereBuild()
	updateTicker()
	if aimed then requestUpdate() end
end






function Own.hereBuild()
	Own.hereDirty = false
	Own.hereOwed = false
	local pc = Compat().GetPlayerWorldPosition()
	local aimed = false
	if Own.hereGuide ~= guide then
		aimed = Own.hereClear(false)
		Own.hereGuide = guide
	end
	local list, n = {}, 0
	Own.hereAll, Own.hereEscort = list, false
	local live = computed
	local active = guide and live and logReady and ns.Get("behavior.whileHere")
	Own.hereFlyBuild(active and pc or nil)
	Own.hereGatherBuild(active and pc or nil)
	Own.hereVendorBuild(active and pc or nil, live)
	if active then


		local fresh = not Own.doneMemo
		if fresh then Own.doneMemo = {} end
		local ok, got = pcall(Own.hereCollect, list, live, pc)
		if fresh then Own.doneMemo = nil end
		if not ok then error(got, 0) end
		n = got
	end
	Own.hereAllN = n


	if n <= Own.HERE_MAX then
		Own.hereList, Own.hereN, Own.hereCut = list, n, false
	else
		Own.hereList, Own.hereN, Own.hereCut, Own.herePickC = Own.herePicked, 0, true, nil
	end





	local on, changed = Own.hereOn, false
	local i = 1
	while i <= Own.hereOnN do
		local cur, e = on[i], nil
		for j = 1, n do
			if list[j].goal == cur.goal then
				e = list[j]
				break
			end
		end
		if not e and cur.key and aim ~= cur.goal then
			for j = 1, n do
				local o = list[j]
				if o.key == cur.key and not o.on then
					e = o
					break
				end
			end
		end
		if e then
			e.on, e.since, e.yards, e.serial, e.view, e.spot, e.seen = true, cur.since, cur.yards, cur.serial, cur.view, cur.spot, cur.seen
			if e.goal ~= cur.goal then e.spot, e.view, changed = false, false, true end
			if e.first ~= cur.first or e.near ~= cur.near then e.view, changed = false, true end
			if e.left ~= cur.left then

				e.since, e.view, changed = GetTime(), false, true
			end
			on[i] = e
			i = i + 1
		elseif cur.kind == "flight" and Own.hereFlyHolds(cur) then

			i = i + 1
		elseif (cur.kind == "sell" or cur.kind == "repair" or cur.kind == "rune") and Own.hereVendorHolds(cur) then

			i = i + 1
		elseif cur.kind == "gather" and Own.hereGatherHolds(cur) then

			i = i + 1
		elseif Own.hereRemove(i, false) then
			aimed = true
		end
	end
	Own.here = on[1]
	if changed then ns.Fire("WHILE_HERE_CHANGED") end
	return aimed
end



function Own.hereCollect(list, live, pc)
	local n = 0
	if not player then refreshPlayer() end
	Own.hereTop = (player.level or 1) + Own.HERE_MOBS_ABOVE
	Own.hereRadius = tonumber(ns.Get("behavior.whileHereRadius")) or 180
	Own.hereTurnins = ns.Get("behavior.whileHereTurnins") and true or false
	Own.hereSeconds = tonumber(ns.Get("behavior.whileHereTurninSeconds")) or 20
	local steps = guide.steps


	Own.hereEscort = Engine.EscortRunning()






	local nearTo, k = live, 0
	local soonAt = Own.hereSoonAt
	for key in pairs(soonAt) do soonAt[key] = nil end
	Own.hereSoonTo = live
	local scan = math.max(Own.AHEAD, Own.HERE_SOON_STEPS)
	for s = live + 1, #steps do
		if stepApplies(steps[s]) and not isSkipped(s) then
			k = k + 1
			if k > scan then break end
			if k <= Own.HERE_SOON_STEPS then
				Own.hereSoonTo = s
				for g, other in ipairs(steps[s].goals) do
					if (other.npc or other.object) and goalApplies(other) and not goalDone(s, g, other) then
						if other.npc then soonAt[other.npc] = true end
						if other.object then soonAt[-other.object] = true end
					end
				end
			end
		end
		if k <= Own.AHEAD then nearTo = s end
	end


	local idx = pc and Own.hereGoalsOn(pc)
	if idx then
		local C, shown = Compat(), Own.hereShown()
		local at, ok = nil, false



		local takes, room = Own.hereTurnins, nil
		local level = player.level or 1
		local topQ = level + Own.HERE_ABOVE



		local all = ns.CharState().behind
		local behind = type(all) == "table" and all[guide.id] or nil


		local opens = ns.CharState().opened
		local opened = type(opens) == "table" and opens[guide.id] or nil
		for i = 1, #idx, 2 do
			local s = idx[i]
			local goal = steps[s].goals[idx[i + 1]]
			local q = goal.quest
			local back = behind ~= nil and behind[q] and true or false


			local carried = s < live and Own.carryPassed(s, goal)


			local leftWork = s < live and not back and not carried and Own.skipLeftWork(s, goal, live)
			local fresh = s < live and not back and opened ~= nil and goal.t == "accept" and opened[q] == true
				and Own.whenFails(steps[s]) == nil
			if (back and Own.behindApplies(steps[s], goal)) or (not back and (s > live or carried or leftWork or fresh)) then
				local g = idx[i + 1]
				local on = C.IsOnQuest(q)
				local take = not on and takes and goal.t == "accept" and (s > live or carried or fresh) and not goal.limit and not goal.optional and not goal.either
					and (tonumber(goal.qlvl) or 0) <= topQ and (tonumber(goal.minLevel) or 0) <= level and not questDone(q) and not missingPre(goal)
				if take then
					if room == nil then room = Own.logRoom() >= 1 end
					take = room
				end
				if (on and not C.IsQuestFailed(q)) or take then
					if s ~= at then at, ok = s, stepApplies(steps[s]) and not isSkipped(s) end
					local kind, left, soon, wait = nil, nil, false, false
					if ok or back or leftWork or fresh then kind, left, soon, wait = Own.hereFits(s, g, goal, live, shown, nearTo) end
					if kind then
						n = n + 1



						local spots = kind == "work" and goal.spots




						local xp = kind == "turnin" and Own.hereXpLoss(s, goal, live)
						local visit = kind == "turnin" and not soon and Own.hereVisit(s, goal, live) or false
						local budget = Own.hereSeconds * (xp and Own.HERE_XP or 1)
						if visit and budget > 0 then budget = budget + visit.credit end
						list[n] = { s = s, g = g, goal = goal, kind = kind, left = left, places = spots and #spots or 1,
							npcs = kind == "work" and Own.hereNpcsOf(goal), wait = wait, seen = false, spot = false, d = false, pick = 0,
							budget = budget, xp = xp or false, soon = soon or false, visit = visit, detour = 0, town = false, near = back or s <= nearTo,

							opened = fresh,

							on = false, since = 0, yards = 0, serial = 0, view = false }
					end
				end
			end
		end
	end

	n = Own.hereGroups(list, n)

	n = Own.hereStranded(list, n, live)

	n = Own.hereOffRoute(list, n, live)

	n = Own.hereNext(list, n)

	n = Own.hereDungeons(list, n)

	return Own.hereDirect(list, n, live, nearTo)
end


function Own.hereOf(goal)
	local on = Own.hereOn
	for i = 1, Own.hereOnN do
		if on[i].goal == goal then return on[i] end
	end
	return nil
end



function Own.hereGroupOn(e)
	local group = e.group
	if not group then return false end
	for k = 1, #group do
		local o = group[k]
		if o ~= e and o.on then return true end
	end
	return false
end







function Own.hereNearest(i, c, px, py)
	local on = Own.hereOn
	local cur = on[i]
	local d = Own.hereDistance(cur, c, px, py)
	local group = cur.group
	if not group or aim == cur.goal then return cur, d end
	local best, bestD = cur, d
	for k = 1, #group do
		local o = group[k]
		if o ~= cur and not Own.hereQuiet[o.goal] then
			local od = Own.hereDistance(o, c, px, py)
			if od and (not bestD or od < bestD) then best, bestD = o, od end
		end
	end
	if best ~= cur then
		best.on, best.since, best.yards, best.serial, best.view, best.d = true, cur.since, cur.yards, cur.serial, false, bestD
		cur.on, cur.view = false, false
		on[i] = best
		Own.here = on[1]
		ns.Fire("WHILE_HERE_CHANGED")
	end
	return best, bestD
end



function Own.hereRemove(i, dismissed)
	local on, n = Own.hereOn, Own.hereOnN
	local cur = on[i]
	if not cur then return false end
	if dismissed then Own.hereDismiss(cur) end
	for j = i, n - 1 do on[j] = on[j + 1] end
	on[n] = nil
	Own.hereOnN = n - 1
	cur.on, cur.view = false, false
	Own.here = on[1]
	local aimed = aim == cur.goal
	if aimed then aim = nil end
	ns.Fire("WHILE_HERE_CHANGED")
	return aimed
end



function Own.hereClear()
	local aimed = false
	while Own.hereOnN > 0 do
		if Own.hereRemove(Own.hereOnN, false) then aimed = true end
	end
	for k = Own.hereParkedN, 1, -1 do Own.hereParked[k] = nil end
	Own.hereParkedN = 0
	return aimed
end






function Own.hereBlocked()
	if Own.hereEscort then return "escort" end

	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return "dead" end
	if IsInInstance and IsInInstance() then return "instance" end
	if UnitOnTaxi and UnitOnTaxi("player") then return "flight" end
	local C = Compat()
	local timed = C.QuestTimerRunning and C.QuestTimerRunning()
	if timed == nil then timed = GetQuestTimers and GetQuestTimers() end
	if timed then return "timed quest" end
	if UnitCastingInfo then
		local spell = select(9, UnitCastingInfo("player"))
		if spell and Own.HERE_HEARTH[spell] then return "hearthing" end
	end
	return false
end












function Own.hereDistance(e, c, px, py)
	local goal = e.goal
	local best = nil
	if e.kind == "work" then
		local spots = goal.spots
		local led = spots and aim == goal and Spots.chosen[goal]
		if led then
			best, e.spot = Spots.dist(goal, led, c, px, py), led
		elseif spots then
			local top, lvl = Own.hereTop, goal.lvl
			for i = 1, #spots do
				local s = spots[i]
				local l = s.lvl or lvl
				if not (l and top and l > top) then
					local d = Spots.dist(goal, s, c, px, py)
					if d and (not best or d < best) then best, e.spot = d, s end
				end
			end
		else
			local gc, gx, gy = goalWorld(goal)
			if gc == c then best = ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5 end
		end

		if best and e.wait and e.wait[e.spot] then return nil end
		local npcs, seen = e.npcs, false
		if npcs then
			for i = 1, #npcs do
				if Own.hereSaw(npcs[i]) then
					seen = true
					break
				end
			end
		end
		e.seen = seen
		if seen and not (best and best <= Own.HERE_SEEN) then best = Own.HERE_SEEN end
		return best
	end
	local gc, gx, gy = goalWorld(goal)
	if gc ~= c then return nil end
	local d = ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5
	e.detour = Own.hereDetour(c, px, py, gx, gy, d)
	e.town = d <= Own.HERE_TOWN and Own.hereResting()
	return d
end




function Own.hereHeading()
	local wp = waypoint
	if wp ~= Own.hereWp then
		Own.hereWp, Own.hereWpC = wp, nil
		if wp and wp.map and wp.x and wp.y then Own.hereWpC, Own.hereWpX, Own.hereWpY = Compat().MapToWorld(wp.map, wp.x, wp.y, wp.f) end
	end
	return Own.hereWpC, Own.hereWpX, Own.hereWpY
end







function Own.hereDetour(c, px, py, gx, gy, d)
	local tc, tx, ty = Own.hereHeading()
	local extra
	if tc == c then
		extra = d + ((gx - tx) ^ 2 + (gy - ty) ^ 2) ^ 0.5 - ((px - tx) ^ 2 + (py - ty) ^ 2) ^ 0.5
	else
		extra = 2 * d
	end
	return extra > 0 and extra * Own.HERE_WINDING / Own.HERE_SPEED or 0
end


function Own.hereResting()
	return IsResting ~= nil and Compat().Readable(IsResting()) == true
end






Own.HERE_RADIAL = { work = true, flight = true, gather = true }
function Own.hereIn(e, d)
	if not Own.HERE_RADIAL[e.kind] then
		if Own.hereAt(e, d) then return true end
		return not e.soon and d <= Own.HERE_FAR and (e.town or (e.budget > 0 and e.detour <= e.budget))
	end
	return d <= (Own.hereRadius or 180)
end




function Own.hereAt(e, d)
	return d <= Own.HERE_AT and (e.budget > 0 or e.town)
end







function Own.herePast(e, d)
	local clear, top = Own.HERE_CLEAR, Own.HERE_CLEAR_MAX
	if not Own.HERE_RADIAL[e.kind] then
		if Own.hereAt(e, d) then return false end
		if e.soon then return d > Own.HERE_AT * clear end
		return d > math.min(Own.HERE_FAR * clear, top) or (not e.town and e.detour > e.budget * clear + Own.HERE_SLACK)
	end
	return d > math.min((Own.hereRadius or 180) * clear, top)
end





Own.hereWalked = setmetatable({}, { __mode = "k" })

function Own.hereTurnAway(e, why)
	local w = Own.hereWalked[e.goal]
	if not w then
		w = {}
		Own.hereWalked[e.goal] = w
	end
	local c, x, y = Compat().GetPlayerWorldPosition()
	w.at, w.c, w.x, w.y, w.wp, w.why = GetTime(), c, x or 0, y or 0, waypoint, why
	return false
end




function Own.hereWalkWait(e, c, px, py, d)
	local w = Own.hereWalked[e.goal]
	if not w or w.c ~= c or w.wp ~= waypoint or GetTime() - w.at >= Own.HERE_RECHECK then return false end
	if w.why ~= "floor" and d and Own.hereAt(e, d) then return false end
	return (px - w.x) ^ 2 + (py - w.y) ^ 2 <= Own.HERE_REPICK * Own.HERE_REPICK
end

Own.hereBack = {}









function Own.hereStairs(goal, d)
	local nav = ns.Nav
	if not (d and nav and nav.EstimateTravel) then return false end
	local to = Own.hereTo
	to.map, to.f, to.x, to.y, to.z = goal.map, goal.f, goal.x, goal.y, goal.z
	local ok, there = pcall(nav.EstimateTravel, nil, to, true, true)
	to.z = nil
	return ok and type(there) == "number" and there * Own.HERE_SPEED <= d * Own.HERE_WALK + 20 or false
end











function Own.hereTurninOk(e, d)
	local goal, nav = e.goal, ns.Nav
	local W = nav and nav.walk
	if goal.z and W and W.Floor then
		local c, px, py = Compat().GetPlayerWorldPosition()
		local ok, z = pcall(W.Floor, c, px, py)
		if ok and type(z) == "number" and math.abs(z - goal.z) > Own.HERE_FLOOR and not Own.hereStairs(goal, d) then return Own.hereTurnAway(e, "floor") end
	end
	if Own.hereAt(e, d) then return true end
	if not (nav and nav.EstimateTravel) then return true end
	local to = Own.hereTo
	to.map, to.f, to.x, to.y = goal.map, goal.f, goal.x, goal.y
	local ok, there = pcall(nav.EstimateTravel, nil, to, true, true)
	if not (ok and type(there) == "number") then return true end
	if e.town then
		if there * Own.HERE_SPEED > d * Own.HERE_WALK + 20 then return Own.hereTurnAway(e, "walk") end
		return true
	end
	local extra = 2 * there
	local c = Compat().GetPlayerWorldPosition()
	local wp = waypoint
	if wp and Own.hereHeading() == c then
		local back = Own.hereBack
		back.map, back.f, back.x, back.y = wp.map, wp.f, wp.x, wp.y
		local ok1, on = pcall(nav.EstimateTravel, to, back, true, true)
		local ok2, direct = pcall(nav.EstimateTravel, nil, back, true, true)
		if not (ok1 and ok2 and type(on) == "number" and type(direct) == "number") then return true end
		extra = there + on - direct
	end
	if extra <= e.budget then return true end
	return Own.hereTurnAway(e, "detour")
end





function Own.hereMayShow(e, d)
	local T = ns.Transit
	if T and T.Riding and T.Riding() then return false end
	if not Own.HERE_RADIAL[e.kind] then
		if not Own.hereTurninOk(e, d) then return false end
		Own.hereWalked[e.goal] = nil
		return true
	end
	if e.seen then return true end
	local nav = ns.Nav
	if not (nav and nav.EstimateTravel) then return true end
	local goal, s, to = e.goal, e.spot, Own.hereTo
	to.map, to.f = goal.map, goal.f
	to.x, to.y = s and s.x or goal.x, s and s.y or goal.y
	local ok, seconds = pcall(nav.EstimateTravel, nil, to, true, true)
	if not (ok and type(seconds) == "number") then return true end
	return seconds * Own.HERE_SPEED <= d * Own.HERE_WALK + 20
end



function Own.herePick(c, px, py)
	local all, quiet, picked = Own.hereAll, Own.hereQuiet, Own.herePicked
	local serial = (Own.herePickSerial or 0) + 1
	Own.herePickSerial = serial
	for i = 1, Own.hereAllN do
		local e = all[i]
		e.d = not quiet[e.goal] and Own.hereDistance(e, c, px, py) or false
	end
	local k = 0
	while k < Own.HERE_MAX do
		local best = nil
		for i = 1, Own.hereAllN do
			local e = all[i]
			if e.d and e.pick ~= serial and (not best or e.d < best.d) then best = e end
		end
		if not best then break end
		best.pick, k = serial, k + 1
		picked[k] = best
	end
	for i = k + 1, #picked do picked[i] = nil end
	Own.hereN, Own.herePickC, Own.herePickX, Own.herePickY = k, c, px, py
end






function Own.hereBefore(e, d, other, otherD)
	if not other then return true end
	local timed = Own.hereTimed(e)
	if timed ~= Own.hereTimed(other) then return timed end
	if e.near ~= other.near then return e.near end
	return e.places < other.places or (e.places == other.places and d < otherD)
end







Own.hereParked, Own.hereParkedN, Own.hereTimers = {}, 0, {}



function Own.hereTimed(e)
	local q = e.goal.quest
	return Own.hereTimers[q] ~= nil or (ns.Timed ~= nil and ns.Timed.Left(q) ~= nil)
end



function Own.herePark()
	local on, aimed, moved = Own.hereOn, false, false
	local i = 1
	while i <= Own.hereOnN do
		local e = on[i]
		if Own.hereTimed(e) then
			i = i + 1
		else
			for j = i, Own.hereOnN - 1 do on[j] = on[j + 1] end
			on[Own.hereOnN] = nil
			Own.hereOnN = Own.hereOnN - 1
			Own.hereParkedN = Own.hereParkedN + 1
			Own.hereParked[Own.hereParkedN] = e
			e.on = false
			if aim == e.goal then aim, aimed = nil, true end
			moved = true
		end
	end
	if moved then
		Own.here = on[1]
		ns.Fire("WHILE_HERE_CHANGED")
	end
	return aimed
end






function Own.hereUnpark()
	local all, on, now, back = Own.hereAll, Own.hereOn, GetTime(), false
	for k = 1, Own.hereParkedN do
		local p = Own.hereParked[k]
		Own.hereParked[k] = nil
		local e = nil
		for j = 1, Own.hereAllN do
			if all[j].goal == p.goal then
				e = all[j]
				break
			end
		end
		if e and not e.on and not Own.hereGroupOn(e) and Own.hereOnN < Own.HERE_SHOW then
			if e ~= p then
				e.yards, e.serial, e.spot, e.seen = p.yards, p.serial, p.spot, p.seen
				e.view = e.left == p.left and p.view or false
			end
			e.on, e.since, e.d = true, now, p.yards
			local n, at = Own.hereOnN, Own.hereOnN + 1
			for j = 1, n do
				if e.d < (on[j].d or math.huge) then
					at = j
					break
				end
			end
			for j = n, at, -1 do on[j + 1] = on[j] end
			on[at], Own.hereOnN = e, n + 1
			back = true
		end
	end
	Own.hereParkedN = 0
	if back then
		Own.here = on[1]
		ns.Fire("WHILE_HERE_CHANGED")
	end
end











function Own.hereTick(c, px, py)
	if Own.hereQueued then Own.hereLater() end
	if Own.hereOnN == 0 and Own.hereAllN == 0 and Own.hereFlyN == 0 and Own.hereGatherN == 0 and Own.hereVendorN == 0 then return false end






	local blocked = c and Own.hereBlocked() or false
	local timedOnly = blocked == "timed quest"
	local held = not c or (blocked and not timedOnly) or (ns.Transit and ns.Transit.Riding and ns.Transit.Riding()) or false
	if held then
		if not Own.hereHeld then
			Own.hereHeld = true
			if Own.hereOnN > 0 then ns.Fire("WHILE_HERE_CHANGED") end
		end
		return false
	end
	if Own.hereHeld then
		Own.hereHeld = false
		local now = GetTime()
		for j = 1, Own.hereOnN do Own.hereOn[j].since = now end
		if Own.hereOnN > 0 then ns.Fire("WHILE_HERE_CHANGED") end
	end
	local C, parked = Compat(), false
	if timedOnly then
		Own.hereTimers = C.QuestTimers and C.QuestTimers(Own.hereTimers) or Own.hereTimers
		parked = Own.herePark()
	elseif Own.hereParkedN > 0 then
		Own.hereUnpark()
	end
	if UnitAffectingCombat and UnitAffectingCombat("player") then return parked end
	local step, on, aimed, now = Own.HERE_STEP, Own.hereOn, parked, GetTime()
	local i = 1
	while i <= Own.hereOnN do
		local cur, d = Own.hereNearest(i, c, px, py)
		if not d or Own.herePast(cur, d) then
			if Own.hereRemove(i, false) then aimed = true end
		elseif not Own.hereIn(cur, d) and now - cur.since > Own.HERE_SECONDS then


			Own.hereGroupSet(cur, Own.hereExpiredAt, now)
			if Own.hereRemove(i, false) then aimed = true end
		else


			if Own.hereIn(cur, d) then cur.since = now end
			cur.d = d
			local shown = math.floor(d / step + 0.5) * step
			if shown ~= cur.yards then
				cur.yards = shown
				ns.Fire("WHILE_HERE_MOVED", shown, i)
			end
			i = i + 1
		end
	end



	local swapped = false
	for j = 1, Own.hereOnN - 1 do
		local a, b = on[j], on[j + 1]
		if (b.near and not a.near) or (b.near == a.near and b.d + Own.HERE_ORDER < a.d) then
			on[j], on[j + 1], swapped = b, a, true
		end
	end
	if swapped then
		Own.here = on[1]
		ns.Fire("WHILE_HERE_CHANGED")
	end


	local away = Own.HERE_DISMISS_AWAY * Own.HERE_DISMISS_AWAY
	for _, m in pairs(Own.hereMutes) do
		if not m.far and (m.c ~= c or (px - m.x) ^ 2 + (py - m.y) ^ 2 >= away) then m.far = true end
	end
	if Own.hereOnN >= Own.HERE_SHOW or Own.hereAllN == 0 then
		Own.hereVendorTick(c, px, py, timedOnly)
		Own.hereFlyTick(c, px, py, timedOnly)
		Own.hereGatherTick(c, px, py, timedOnly)
		return aimed
	end


	if Own.hereCut then
		local pc, dx, dy = Own.herePickC, px - (Own.herePickX or 0), py - (Own.herePickY or 0)
		if pc ~= c or dx * dx + dy * dy > Own.HERE_REPICK * Own.HERE_REPICK then Own.herePick(c, px, py) end
	end


	if not timedOnly then Own.hereTimers = C.QuestTimers and C.QuestTimers(Own.hereTimers) or Own.hereTimers end
	local quiet, list, open = Own.hereQuiet, Own.hereList, 0
	local takes = 0
	for j = 1, Own.hereOnN do
		if on[j].kind == "take" then takes = takes + 1 end
	end
	for j = 1, Own.hereN do
		local e = list[j]
		if not e.on and not Own.hereGroupOn(e) then
			local d = not quiet[e.goal] and (not timedOnly or Own.hereTimed(e)) and not (e.kind == "take" and takes >= Own.HERE_TAKES)
				and Own.hereDistance(e, c, px, py)
			if d and Own.hereIn(e, d) and Own.hereAgain(e) and not Own.hereMuted(e) and not (e.kind ~= "work" and Own.hereWalkWait(e, c, px, py, d)) then
				e.d, open = d, open + 1
			else
				e.d = false
			end
		end
	end
	while open > 0 and Own.hereOnN < Own.HERE_SHOW do
		local best = nil
		for j = 1, Own.hereN do
			local e = list[j]
			if not e.on and e.d and not (e.kind == "take" and takes >= Own.HERE_TAKES) and not Own.hereGroupOn(e) and Own.hereBefore(e, e.d, best, best and best.d) then best = e end
		end
		if not best then break end
		open = open - 1
		if Own.hereMayShow(best, best.d) then

			local n, at = Own.hereOnN, Own.hereOnN + 1
			for j = 1, n do
				local o = on[j]
				if (best.near and not o.near) or (best.near == o.near and best.d < o.d) then
					at = j
					break
				end
			end
			for j = n, at, -1 do on[j + 1] = on[j] end
			on[at], Own.hereOnN = best, n + 1
			if best.kind == "take" then takes = takes + 1 end
			Own.hereSerial = (Own.hereSerial or 0) + 1
			best.on, best.since, best.serial, best.view = true, now, Own.hereSerial, false
			best.yards = math.floor(best.d / step + 0.5) * step
			Own.hereGroupSet(best, Own.hereExpiredAt, nil)
			Own.hereGroupSet(best, Own.hereMutes, nil)
			Own.here = on[1]
			ns.Fire("WHILE_HERE_CHANGED")
		elseif best.kind ~= "work" then

			best.d = false
		else
			Own.hereQuiet[best.goal], Own.herePickC = true, nil
			best.d = false
		end
	end


	Own.hereVendorTick(c, px, py, timedOnly)
	Own.hereFlyTick(c, px, py, timedOnly)
	Own.hereGatherTick(c, px, py, timedOnly)
	return aimed
end












function Own.hereViewOf(e)
	local v = e.view
	if not v and e.kind == "flight" then
		v = Own.hereFlyView(e)
		e.view = v
	elseif not v and (e.kind == "sell" or e.kind == "repair" or e.kind == "rune") then
		v = Own.hereVendorView(e)
		e.view = v
	elseif not v and e.kind == "gather" then
		v = Own.hereGatherView(e)
		e.view = v
	end
	if not v then
		local goal, left = e.goal, e.left
		v = goalView(e.s, e.g, goal, "current", nil)
		v.step, v.firstStep, v.here, v.left, v.appeared, v.later = e.s, e.first or e.s, e.kind, left, e.serial, not e.near


		if e.sub then v.hereSub, v.hereTip = e.sub, e.tip or L["Finished, and no step from here on hands it in: handing it in now saves a trip back."] end



		local _, kept
		if goal.quest and ns.RoutePlan then _, kept = ns.RoutePlan.KeptFor(goal.quest) end
		if kept and e.s == Own.STRAND_STEP then
			v.hereSub = L["Kept for %s"]:format(kept)
		elseif kept then
			v.keptFor = kept
		end
		local text
		if e.kind == "turnin" then
			local _, npc = npcOf(goal)
			local raw = questTitle(goal) or titleOfQuest(goal.quest)
			local title = ns.Quoted(raw)
			local visit = e.visit



			local same = npc and Own.namesake(raw, npc)
			if visit and npc then

				local names = {}
				for i, a in ipairs(visit.accepts) do names[i] = ns.Quoted(questTitle(a) or titleOfQuest(a.quest)) end
				if #names > 0 then
					local list = table.concat(names, ", ")
					text = same and L["Hand in %s to them, then take %s: saves a trip back"]:format(title, list)
						or L["Hand in %s to %s, then take %s: saves a trip back"]:format(title, npc, list)
				else
					text = same and L["Hand in %s to them: saves a trip back"]:format(title)
						or L["Hand in %s to %s: saves a trip back"]:format(title, npc)
				end
			elseif same then
				text = L["Hand in %s to them"]:format(title)
			elseif npc and goal.walks then

				text = L["Hand in %s to %s, who walks around here: look inside the circle on the map"]:format(title, npc)
			else
				text = npc and L["Hand in %s to %s"]:format(title, npc) or L["Hand in %s"]:format(title)
			end
			v.hereTitle = title
		elseif e.kind == "take" then




			local _, npc = npcOf(goal)
			local raw = questTitle(goal) or titleOfQuest(goal.quest)
			local title = ns.Quoted(raw)
			if e.opened then

				text = npc and L["%s at %s"]:format(title, npc) or title
			elseif e.soon then
				text = v.text or ""
			else
				text = (not npc or Own.namesake(raw, npc)) and L["Take %s from them: saves a trip back"]:format(title)
					or L["Take %s from %s: saves a trip back"]:format(title, npc)
			end
			v.hereTitle = title
		elseif goal.t == "complete" then


			text = goal.note and goal.note ~= "" and L["%s: %s"]:format(v.text or "", goal.note) or (v.text or "")
		else
			text = L["%s, %d more"]:format(v.text or "", left)
		end
		v.hereText = text
		e.view = v
	end
	v.yards = e.yards
	return v
end



function Own.hereVisible()
	return Own.hereOnN > 0 and not Own.hereHeld and guide ~= nil and current ~= nil and current == computed
end



function Engine.GetWhileHereList()
	local out = {}
	if not Own.hereVisible() then return out end
	for i = 1, Own.hereOnN do out[i] = Own.hereViewOf(Own.hereOn[i]) end
	return out
end


function Engine.GetWhileHere()
	if not Own.hereVisible() then return nil end
	return Own.hereViewOf(Own.hereOn[1])
end




function Engine.AimWhileHere(i)
	local cur = Own.hereOn[i or 1]
	if not (cur and guide and current) then return false end

	if cur.spot and cur.goal.spots then Spots.chosen[cur.goal], Spots.pinned[cur.goal] = cur.spot, cur.spot end
	if not waypointOf(cur.g, cur.goal, nil, cur.s) then return false end
	aim, cur.since = cur.goal, GetTime()
	evaluate()
	return true
end



function Engine.DismissWhileHere(i)
	if not Own.hereOn[i or 1] then return false end
	if Own.hereRemove(i or 1, true) then evaluate() end
	return true
end







function Engine.GetWhileHereCandidates()
	local out = {}
	local cut, serial = Own.hereCut, Own.herePickSerial
	for i = 1, Own.hereAllN do
		local e = Own.hereAll[i]
		out[i] = { step = e.s, index = e.g, kind = e.kind, left = e.left, measured = not cut or (Own.hereN > 0 and e.pick == serial),
			soon = e.soon, credit = e.visit and e.visit.credit or nil, first = e.first }
	end
	return out
end











function Engine.WhileHereState()
	local on = ns.Get("behavior.whileHereTurnins")
	local st = { on = ns.Get("behavior.whileHere") and true or false, candidates = Own.hereAllN,
		radius = Own.hereRadius or tonumber(ns.Get("behavior.whileHereRadius")) or 180,
		turnins = on and (Own.hereSeconds or tonumber(ns.Get("behavior.whileHereTurninSeconds")) or 20) or false }
	local cur = Own.here
	if Own.hereVisible() then
		st.shown = {}
		for i = 1, Own.hereOnN do
			local e = Own.hereOn[i]
			local v = Own.hereViewOf(e)
			st.shown[i] = { text = v.hereText, quest = e.goal.quest, step = e.s, index = e.g, yards = v.yards }
		end
		return st
	end
	local C = Compat()
	local c, px, py = C.GetPlayerWorldPosition()
	local best, bestD
	if c then
		for i = 1, Own.hereAllN do
			local e = Own.hereAll[i]
			local d = Own.hereDistance(e, c, px, py)
			if d and (not bestD or d < bestD) then best, bestD = e, d end
		end
	end
	if best then
		st.nearest = { quest = best.goal.quest, step = best.s, index = best.g, yards = math.floor(bestD + 0.5), seen = best.seen or false,
			detour = best.kind == "turnin" and math.floor(best.detour + 0.5) or nil }
	end
	if not st.on then
		st.why = "off"
	elseif cur then
		st.why = "another step in view"
	elseif Own.hereAllN == 0 then
		st.why = "no candidates"
	elseif not c then
		st.why = "no position"
	else
		local blocked = Own.hereBlocked()
		if blocked then
			st.why = blocked
		elseif UnitAffectingCombat and UnitAffectingCombat("player") then
			st.why = "in combat"
		elseif best and Own.hereQuiet[best.goal] then
			st.why = "quiet (dismissed twice, this zone)"
		elseif best and Own.hereMuted(best) then
			st.why = "muted (dismissed; comes back 2 min on, in reach, once 100 yd from where it was dismissed)"
		elseif best and Own.hereExpiredAt[best.goal] and not Own.hereAgain(best) then
			st.why = "expired (out of reach 3 min; comes again in reach a minute on)"
		elseif best and best.kind ~= "work" and Own.hereWalkWait(best, c, px, py, bestD) then
			local w = Own.hereWalked[best.goal]
			st.why = ("turned away (%s; checked again in %d s or %d yd)"):format(w.why == "floor" and "another floor"
				or w.why == "walk" and "a long way round" or "the walk is too far out of the way", Own.HERE_RECHECK, Own.HERE_REPICK)
		elseif best and best.kind ~= "work" and bestD > Own.HERE_FAR then
			st.why = ("too far for a hand-in or pick-up (over %d yd)"):format(Own.HERE_FAR)
		elseif best and best.kind ~= "work" and best.soon and not Own.hereIn(best, bestD) then
			st.why = ("left to the route (it goes there next; shows within %d yd)"):format(Own.HERE_AT)
		elseif best and not Own.hereIn(best, bestD) then
			st.why = best.kind ~= "work" and ("out of the way (%d s, over %d s%s%s)"):format(math.floor(best.detour + 0.5), math.floor(best.budget + 0.5),
				best.xp and ", doubled for XP" or "", best.visit and (", %d s of it the trip back saved"):format(math.floor(best.visit.credit + 0.5)) or "") or "out of radius"
		elseif best then
			st.why = "in reach, next poll"
		else
			st.why = "none measurable here"
		end
	end
	return st
end


function Engine.WhileHereTick(c, px, py)
	if Own.hereTick(c, px, py) then requestUpdate() end
end








function Own.hereChanged() Own.hereDirty = true end
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "PLAYER_LEVEL_UP", "BAG_UPDATE_DELAYED" }) do
	ns.RegisterEvent(event, Own.hereChanged)
end
for _, event in ipairs({ "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE" }) do
	ns.RegisterEvent(event, function()
		Own.hereDirty = true
		requestUpdate()
	end)
end

for _, msg in ipairs({ "PINS_CHANGED", "PLAYER_SKIPPED_STEP", "PLAYER_SKIPPED_QUEST", "PLAYER_UNSKIPPED_QUEST" }) do
	ns.On(msg, function()
		Own.hereDirty = true
		requestUpdate()
	end)
end
ns.RegisterEvent("PLAYER_LEVEL_UP", function() requestUpdate() end)
for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
	ns.RegisterEvent(event, function()
		Own.hereDirty = true
		local zone = GetRealZoneText and GetRealZoneText() or nil
		if zone ~= Own.hereZone then
			Own.hereZone = zone
			for goal in pairs(Own.hereQuiet) do Own.hereQuiet[goal] = nil end
			for goal in pairs(Own.hereExpiredAt) do Own.hereExpiredAt[goal] = nil end
			for goal in pairs(Own.hereMutes) do Own.hereMutes[goal] = nil end
			for goal in pairs(Own.hereStrikes) do Own.hereStrikes[goal] = nil end
			for i in pairs(Own.hereGatherBad) do Own.hereGatherBad[i] = nil end
		end
	end)
end



ns.On("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	local all = path == "" or path == "behavior"
	if all or path == "behavior.groupQuests" or path:sub(1, 18) == "behavior.whileHere" then
		Own.hereDirty = true

		if all or path == "behavior.whileHereTurninSeconds" then
			for goal in pairs(Own.hereWalked) do Own.hereWalked[goal] = nil end
		end
		if (all or path == "behavior.whileHere") and not ns.Get("behavior.whileHere") and Own.hereClear(false) then evaluate() end
		requestUpdate()
	end
end)






















Own.FLY_STEP = -2
Own.hereFly, Own.hereFlyN, Own.hereFlyNodes = {}, 0, {}
Own.hereFlyEntries = setmetatable({}, { __mode = "k" })



function Own.hereFlyOf(node)
	local e = Own.hereFlyEntries[node]
	if not e then
		local goal = { t = "getfp", map = node.map, x = node.x, y = node.y, f = node.f, node = node.id, location = node.short or node.name }


		if node.c and node.wx and node.wy then worldOf[goal] = { node.c, node.wx, node.wy } end
		e = { s = Own.FLY_STEP, g = node.id, goal = goal, kind = "flight", left = 0, places = 1, npcs = false, seen = false, spot = false,
			d = false, pick = 0, budget = 0, xp = false, soon = false, visit = false, detour = 0, town = false, near = false,
			on = false, since = 0, yards = 0, serial = 0, view = false }
		Own.hereFlyEntries[node] = e
	end
	return e
end





function Own.hereFlyBuild(c)
	local fly, n, nav = Own.hereFly, 0, ns.Nav
	if c and ns.Get("behavior.whileHereFlights") and nav and nav.UnknownTaxiOn then
		for _, node in ipairs(nav.UnknownTaxiOn(c, Own.hereFlyNodes)) do
			if node.map and node.x and node.y and not Own.hereFlyLive(node) then
				n = n + 1
				fly[n] = Own.hereFlyOf(node)
			end
		end
	end
	for i = n + 1, #fly do fly[i] = nil end
	Own.hereFlyN = n
end



function Own.hereFlyLive(node)
	local step = guide and computed and guide.steps[computed]
	if not (step and stepApplies(step)) then return false end
	local name = (node.short or node.name or ""):lower()
	for _, goal in ipairs(step.goals) do
		if goal.t == "getfp" and goalApplies(goal)
			and ((goal.node and goal.node == node.id) or (not goal.node and type(goal.location) == "string" and goal.location:lower() == name)) then
			return true
		end
	end
	return false
end


function Own.hereFlyHolds(e)
	for i = 1, Own.hereFlyN do
		if Own.hereFly[i] == e then return true end
	end
	return false
end





function Own.hereFlyTick(c, px, py, timedOnly)
	if Own.hereFlyN == 0 or timedOnly or Own.hereOnN >= Own.HERE_SHOW then return end
	local on = Own.hereOn
	for j = 1, Own.hereOnN do
		if on[j].kind == "flight" then return end
	end
	local quiet, best, bestD = Own.hereQuiet, nil, nil
	for j = 1, Own.hereFlyN do
		local e = Own.hereFly[j]
		local d = not quiet[e.goal] and Own.hereDistance(e, c, px, py)
		if d and Own.hereIn(e, d) and Own.hereAgain(e) and not Own.hereMuted(e) and (not bestD or d < bestD) then best, bestD = e, d end
	end
	if not best then return end
	if not Own.hereMayShow(best, bestD) then
		Own.hereQuiet[best.goal], Own.herePickC = true, nil
		return
	end

	local n, at = Own.hereOnN, Own.hereOnN + 1
	for j = 1, n do
		local o = on[j]
		if not o.near and bestD < (o.d or math.huge) then
			at = j
			break
		end
	end
	for j = n, at, -1 do on[j + 1] = on[j] end
	on[at], Own.hereOnN = best, n + 1
	Own.hereSerial = (Own.hereSerial or 0) + 1
	best.on, best.since, best.serial, best.view, best.d = true, GetTime(), Own.hereSerial, false, bestD
	best.yards = math.floor(bestD / Own.HERE_STEP + 0.5) * Own.HERE_STEP
	Own.hereExpiredAt[best.goal], Own.hereMutes[best.goal] = nil, nil
	Own.here = on[1]
	ns.Fire("WHILE_HERE_CHANGED")
end



function Own.hereFlyStep(goal)
	local name = goal.location and goal.location:lower()
	local steps = guide.steps
	for s = (computed or 1) + 1, #steps do
		if stepApplies(steps[s]) and not isSkipped(s) then
			for _, other in ipairs(steps[s].goals) do
				if other.t == "getfp" and goalApplies(other)
					and ((other.node and other.node == goal.node) or (not other.node and name and type(other.location) == "string" and other.location:lower() == name)) then
					return s
				end
			end
		end
	end
	return nil
end





function Own.hereFlyView(e)
	local goal = e.goal
	local N = ns.Names
	local name = (N and N.Taxi(goal.node)) or goal.location or ""
	name = name:match("^([^,]+),") or name:match("^(.-)\239\188\140") or name
	local s = Own.hereFlyStep(goal)
	local v = { t = "getfp", step = e.s, index = e.g, here = "flight", left = 0, appeared = e.serial, later = false, node = goal.node,
		map = goal.map, x = goal.x, y = goal.y, f = goal.f, status = "active" }
	v.hereText = L["Learn the flight path at %s"]:format(name)
	v.text = v.hereText
	if s then
		local n = Engine.StepNumber(s)
		v.hereSub = L["Step %d"]:format(n)
		v.hereTip = L["Step %d learns this flight path later; learned now, that step is done when you get there."]:format(n)
	else
		v.hereSub = L["Flight path"]
		v.hereTip = L["You haven't learned this flight path yet: talk to the flight master to learn it."]
	end
	return v
end



ns.RegisterEvent("TAXIMAP_OPENED", function()
	Own.hereDirty = true
	requestUpdate()
end)
ns.RegisterEvent("UI_INFO_MESSAGE", function(_, _, message)
	if message ~= nil and message == ERR_NEWTAXIPATH then
		Own.hereDirty = true
		requestUpdate()
	end
end)













Own.GATHER_STEP = -3
Own.hereGather, Own.hereGatherN, Own.hereGatherKinds = {}, 0, {}
Own.hereGatherEntries = {}
Own.hereGatherBad = {}




function Own.hereGatherOf(k)
	local e = Own.hereGatherEntries[k]
	if not e then
		local goal = { t = "gather", gatherKind = k, text = Own.hereGatherText(k, false) }
		e = { s = Own.GATHER_STEP, g = k, goal = goal, kind = "gather", left = 0, places = 1, npcs = false, seen = false, spot = false,
			d = false, pick = 0, budget = 0, xp = false, soon = false, visit = false, detour = 0, town = false, near = false,
			on = false, since = 0, yards = 0, serial = 0, view = false }
		Own.hereGatherEntries[k] = e
	end
	return e
end



function Own.hereGatherText(k, up)
	local kind = ns.Gather.Kind(k) or {}
	local name = kind.name or ""
	if up then return L["%s is up here"]:format(name) end
	return (kind.line == 182 and L["%s can grow here"] or L["%s can spawn here"]):format(name)
end


function Own.hereGatherBuild(c)
	local list, n, G = Own.hereGather, 0, ns.Gather
	if c and ns.Get("behavior.whileHereGather") and G and G.KindsOn then
		for _, k in ipairs(G.KindsOn(c, Own.hereGatherKinds)) do
			n = n + 1
			list[n] = Own.hereGatherOf(k)
		end
	end
	for i = n + 1, #list do list[i] = nil end
	Own.hereGatherN = n
end


function Own.hereGatherHolds(e)
	for i = 1, Own.hereGatherN do
		if Own.hereGather[i] == e then return true end
	end
	return false
end



function Own.hereGatherOk(k, i)
	local e = Own.hereGatherEntries[k]
	return e ~= nil and not Own.hereGatherBad[i] and not Own.hereQuiet[e.goal] and Own.hereAgain(e) and not Own.hereMuted(e)
end




function Own.hereGatherTick(c, px, py, timedOnly)
	if Own.hereGatherN == 0 or timedOnly or Own.hereOnN >= Own.HERE_SHOW then return end
	local on = Own.hereOn
	for j = 1, Own.hereOnN do
		if on[j].kind == "gather" then return end
	end
	local k, d, map, x, y, f, sx, sy, i = ns.Gather.Nearest(c, px, py, Own.hereRadius or 180, Own.hereGatherOk)
	if not k then return end
	local best = Own.hereGatherOf(k)
	local goal = best.goal
	goal.map, goal.x, goal.y, goal.f = map, x, y, f
	local w = worldOf[goal]
	if not w then
		w = {}
		worldOf[goal] = w
	end
	w[1], w[2], w[3] = c, sx, sy
	if not Own.hereMayShow(best, d) then
		Own.hereGatherBad[i] = true
		return
	end

	local n, at = Own.hereOnN, Own.hereOnN + 1
	for j = 1, n do
		local o = on[j]
		if not o.near and d < (o.d or math.huge) then
			at = j
			break
		end
	end
	for j = n, at, -1 do on[j + 1] = on[j] end
	on[at], Own.hereOnN = best, n + 1
	Own.hereSerial = (Own.hereSerial or 0) + 1
	best.on, best.since, best.serial, best.view, best.d = true, GetTime(), Own.hereSerial, false, d
	best.yards = math.floor(d / Own.HERE_STEP + 0.5) * Own.HERE_STEP
	Own.hereExpiredAt[goal], Own.hereMutes[goal] = nil, nil
	Own.here = on[1]
	ns.Fire("WHILE_HERE_CHANGED")
end




function Own.hereGatherView(e)
	local goal, G = e.goal, ns.Gather
	local kind = G.Kind(goal.gatherKind) or {}
	local _, upKind = G.UpNow()
	local up = upKind == goal.gatherKind
	local v = { t = "gather", step = e.s, index = e.g, here = "gather", left = 0, appeared = e.serial, later = false, gatherKind = goal.gatherKind,
		map = goal.map, x = goal.x, y = goal.y, f = goal.f, status = "active", up = up, tracking = G.Tracking(kind.line) }
	v.hereText = Own.hereGatherText(goal.gatherKind, up)
	v.text = v.hereText
	local profession = kind.line and Compat().GetSkillLineName(kind.line) or nil
	v.hereSub = profession and L["%s %d"]:format(profession, kind.skill or 1) or nil
	v.hereTip = up and L["The Interact Key has one in reach."] or L["A place where it can spawn: it may be up, or gathered already."]
	return v
end



ns.On("GATHER_UP_CHANGED", function()
	for j = 1, Own.hereOnN do
		local e = Own.hereOn[j]
		if e.kind == "gather" then
			e.view = false
			ns.Fire("WHILE_HERE_CHANGED")
			return
		end
	end
end)



ns.On("GATHER_CHANGED", function()
	Own.hereGatherBad = {}
	Own.hereDirty = true
	requestUpdate()
end)





















Own.VENDOR_STEP = -4
Own.VENDOR_OUT = 250
Own.VENDOR_AWAY = 400
Own.VENDOR_KINDS = { "repair", "sell" }
Own.VENDOR_WORN = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
Own.hereVendor, Own.hereVendorN = {}, 0
Own.hereVendorEntries = {}
Own.hereVendorSpent = {}
Own.hereVendorItems = {}
Own.hereVendorAt = false
Own.hereVendorRetry = false
Own.hereVendorAway = false
Own.hereVendorRepair = false
Own.hereVendorFree, Own.hereVendorWant = nil, 0
Own.hereRuneOffer = false




function Own.hereVendorOf(kind)
	local e = Own.hereVendorEntries[kind]
	if not e then
		local goal = { t = kind == "rune" and "sell" or kind, text = "" }

		e = { s = Own.VENDOR_STEP, g = kind == "repair" and 1 or kind == "sell" and 2 or 3, goal = goal, kind = kind, left = 0, places = 1, npcs = false, seen = false, spot = false,
			d = false, pick = 0, budget = 0, xp = false, soon = false, visit = false, detour = 0, town = false, near = false,
			on = false, since = 0, yards = 0, serial = 0, view = false,
			list = false, p = false, pc = false, px = 0, py = 0, free = 0, want = 0, worn = 100, both = false }
		Own.hereVendorEntries[kind] = e
	end
	return e
end


function Own.hereVendorWorn()
	if not GetInventoryItemDurability then return nil end
	local C, worn = Compat(), nil
	for _, slot in ipairs(Own.VENDOR_WORN) do
		local cur, max = GetInventoryItemDurability(slot)
		cur, max = C.Readable(cur), C.Readable(max)
		if type(cur) == "number" and type(max) == "number" and max > 0 then
			local pct = cur / max * 100
			if not worn or pct < worn then worn = pct end
		end
	end
	return worn
end





function Own.hereVendorNeeds(live)
	local S = ns.QoL and ns.QoL.Space
	local free, total = 0, 0
	if S and S.Count then free, total = S.Count() end
	local seen, C, loot = Own.hereVendorItems, Compat(), 0
	for item in pairs(seen) do seen[item] = nil end
	local steps, k = guide.steps, 0
	for s = live, #steps do
		if stepApplies(steps[s]) and not isSkipped(s) then
			for g, goal in ipairs(steps[s].goals) do
				local t = goal.t
				if (t == "collect" or t == "vendor") and goalApplies(goal) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then
					if t == "vendor" then return false, false, free, 0, nil end
					local item = goal.item
					if item and not seen[item] and (C.GetItemCount(item) or 0) == 0 then seen[item], loot = true, loot + 1 end
				end
			end
			k = k + 1
			if k > Own.AHEAD then break end
		end
	end
	local want = math.max(tonumber(ns.Get("behavior.whileHereSellSlots")) or 4, loot)
	local worn = Own.hereVendorWorn()
	local repair = worn ~= nil and worn < (tonumber(ns.Get("behavior.whileHereRepairPercent")) or 30)
	return total > 0 and free < want, repair, free, want, worn
end


function Own.hereVendorBuild(c, live)
	local list, n = Own.hereVendor, 0
	local near = c and ns.Get("behavior.whileHereVendors") and ns.Nav and ns.Nav.nearby
	local sell, repair, free, want, worn = false, false, 0, 0, nil
	if near then sell, repair, free, want, worn = Own.hereVendorNeeds(live) end
	Own.hereVendorRetry, Own.hereVendorRepair, Own.hereVendorAway = false, repair, false
	Own.hereVendorFree, Own.hereVendorWant = near and free or nil, want
	if near and (sell or repair) then
		for g, goal in ipairs(guide.steps[live].goals) do
			if (goal.t == "fly" or goal.t == "hearth") and goalApplies(goal) and not goalDone(live, g, goal) then Own.hereVendorAway = true end
		end
	end
	for _, kind in ipairs(Own.VENDOR_KINDS) do
		if (kind == "repair" and repair) or (kind == "sell" and sell) then
			local places, why = near.PlacesOn(kind == "repair" and "repair" or "vendor", c)
			if places and #places > 0 then
				local e = Own.hereVendorOf(kind)
				if e.list ~= places then e.list, e.p, e.pc = places, false, false end
				local both = kind == "repair" and sell
				local pct = worn or 100
				if e.on and (e.free ~= free or math.floor(e.worn) ~= math.floor(pct) or e.both ~= both) then
					e.view = false
					ns.Fire("WHILE_HERE_CHANGED")
				end
				e.free, e.want, e.worn, e.both = free, want, pct, both
				e.budget = tonumber(ns.Get("behavior.whileHereTurninSeconds")) or 20
				n = n + 1
				list[n] = e
			elseif why == "combat" then
				Own.hereVendorRetry = true
			end
		end
	end
	local rune = near and Own.hereRuneOffer
	if rune then
		local e = Own.hereVendorOf("rune")
		if e.list ~= rune.places then e.list, e.p, e.pc = rune.places, false, false end

		e.offer, e.budget = rune, rune.saves
		n = n + 1
		list[n] = e
	end
	for i = n + 1, #list do list[i] = nil end
	Own.hereVendorN = n
end


function Own.hereVendorHolds(e)
	for i = 1, Own.hereVendorN do
		if Own.hereVendor[i] == e then return true end
	end
	return false
end


function Own.hereVendorSpend(kind)
	local s = Own.hereVendorSpent[kind]
	if not s then
		s = {}
		Own.hereVendorSpent[kind] = s
	end
	local c, x, y = Compat().GetPlayerWorldPosition()
	s.on, s.c, s.x, s.y = true, c, x or 0, y or 0
end



function Own.hereVendorSpentNow(kind, c, px, py)
	local s = Own.hereVendorSpent[kind]
	if not (s and s.on) then return false end
	local away = Own.VENDOR_AWAY
	if s.c ~= c or (px - s.x) ^ 2 + (py - s.y) ^ 2 >= away * away then s.on = false end
	return s.on
end



function Own.hereVendorPick(e, c, px, py)
	local repick = Own.HERE_REPICK
	if e.pc == c and (px - e.px) ^ 2 + (py - e.py) ^ 2 <= repick * repick then return e.p end
	local list, far = e.list, Own.HERE_FAR * Own.HERE_FAR
	local best, bestD = false, nil
	for i = 1, #list do
		local p = list[i]
		local d = (p.wx - px) ^ 2 + (p.wy - py) ^ 2
		if d <= far and (not bestD or d < bestD) then best, bestD = p, d end
	end
	e.p, e.pc, e.px, e.py = best, c, px, py
	return best
end



function Own.hereVendorLeaving(p)
	if Own.hereVendorAway then return true end
	local tc, tx, ty = Own.hereHeading()
	if not tc then return false end
	local out = Own.VENDOR_OUT
	return tc ~= p.c or (tx - p.wx) ^ 2 + (ty - p.wy) ^ 2 > out * out
end


function Own.hereVendorPlace(e, p)
	local goal = e.goal
	if goal.place == p then return end
	goal.place, goal.map, goal.x, goal.y, goal.f, goal.z, goal.npc, goal.npcName = p, p.map, p.x, p.y, p.f, p.z, p.id, p.name
	local w = worldOf[goal]
	if not w then
		w = {}
		worldOf[goal] = w
	end
	w[1], w[2], w[3] = p.c, p.wx, p.wy
end






function Own.hereVendorTick(c, px, py, timedOnly)
	if Own.hereVendorN == 0 or timedOnly or Own.hereVendorAt or Own.hereOnN >= Own.HERE_SHOW then return end
	local on, covered = Own.hereOn, false
	for j = 1, Own.hereOnN do
		if on[j].kind == "repair" and on[j].both then covered = true end
	end
	for k = 1, Own.hereVendorN do
		local e = Own.hereVendor[k]
		if not e.on and not (covered and e.kind == "sell") and not Own.hereVendorSpentNow(e.kind, c, px, py)
			and not Own.hereQuiet[e.goal] and Own.hereAgain(e) and not Own.hereMuted(e) then
			local p = Own.hereVendorPick(e, c, px, py)
			if p and (e.kind == "rune" or Own.hereVendorLeaving(p)) then
				Own.hereVendorPlace(e, p)
				local d = Own.hereDistance(e, c, px, py)
				if d and Own.hereIn(e, d) and not Own.hereWalkWait(e, c, px, py, d) and Own.hereMayShow(e, d) then
					Own.hereVendorShow(e, d)
					return
				end
			end
		end
	end
end



function Own.hereVendorShow(e, d)
	local on, n = Own.hereOn, Own.hereOnN
	local at = n + 1
	for j = 1, n do
		local o = on[j]
		if not o.near and d < (o.d or math.huge) then
			at = j
			break
		end
	end
	for j = n, at, -1 do on[j + 1] = on[j] end
	on[at], Own.hereOnN = e, n + 1
	Own.hereSerial = (Own.hereSerial or 0) + 1
	e.on, e.since, e.serial, e.view, e.d = true, GetTime(), Own.hereSerial, false, d
	e.yards = math.floor(d / Own.HERE_STEP + 0.5) * Own.HERE_STEP

	local goal = e.goal
	goal.text = (e.kind == "rune" and L["Buy a rune at %s"] or e.kind == "repair" and L["Repair at %s"] or L["Sell at %s"]):format(goal.npcName or "")
	Own.hereExpiredAt[goal], Own.hereMutes[goal] = nil, nil


	if e.kind ~= "rune" then Own.hereVendorSpend(e.kind) end
	Own.here = on[1]
	ns.Fire("WHILE_HERE_CHANGED")
end


function Own.hereVendorSlots(free)
	if free <= 0 then return L["bags full"] end
	if free == 1 then return L["1 free slot"] end
	return L["%d free slots"]:format(free)
end




function Own.hereVendorView(e)
	local goal, p = e.goal, e.goal.place
	local v = { t = goal.t, step = e.s, index = e.g, here = e.kind, left = 0, appeared = e.serial, later = false, npc = goal.npc,
		map = goal.map, x = goal.x, y = goal.y, f = goal.f, status = "active" }
	local worn = math.floor(e.worn)
	if e.kind == "rune" then
		local Q = ns.QoL
		local saves = Q and Q.Duration and Q.Duration(e.offer.saves) or ("%ds"):format(e.offer.saves)
		v.hereText = L["Buy a rune and cast %s to save about %s"]:format(e.offer.teleport.name, saves)
		v.hereTip = L["You are out of Runes of Teleportation and this vendor sells them: buying one and teleporting beats the flight on your route."]
	elseif e.kind == "repair" then
		v.hereText = e.both and L["Repair and sell before heading out: gear at %d%%, %s"]:format(worn, Own.hereVendorSlots(e.free))
			or L["Repair before heading out: gear at %d%%"]:format(worn)
		v.hereTip = L["The guide heads out of town next and your gear is worn: repair it here before it breaks."]
	else
		v.hereText = L["Sell before heading out: %s"]:format(Own.hereVendorSlots(e.free))
		v.hereTip = L["The guide heads out of town next and your bags are nearly full: sell what you don't need here."]
	end
	local name = goal.npcName or ""
	v.hereSub = (p and p.sub and p.sub ~= "") and ("%s (%s)"):format(name, p.sub) or name
	v.text = v.hereText
	return v
end



function Engine.SetRuneStop(offer)
	local was = Own.hereRuneOffer
	Own.hereRuneOffer = offer or false
	local e = Own.hereVendorEntries.rune
	if offer and was and was.seller == offer.seller and was.teleport.spell == offer.teleport.spell then
		offer.places = was.places
		if e then
			local moved = math.floor(was.saves / 60) ~= math.floor(offer.saves / 60)
			e.offer, e.budget = offer, offer.saves
			if moved and e.on then
				e.view = false
				ns.Fire("WHILE_HERE_CHANGED")
			end
		end
		return
	end
	Own.hereDirty = true
	requestUpdate()
end


function Engine.RuneStopAimed()
	local e = Own.hereVendorEntries.rune
	return e ~= nil and aim == e.goal
end



ns.RegisterEvent("MERCHANT_SHOW", function()
	Own.hereVendorAt = true
	Own.hereVendorSpend("sell")
	if CanMerchantRepair and Compat().Readable(CanMerchantRepair()) then Own.hereVendorSpend("repair") end
	local aimed, i = false, 1
	while i <= Own.hereOnN do
		local e = Own.hereOn[i]
		local s = (e.kind == "sell" or e.kind == "repair") and Own.hereVendorSpent[e.kind]
		if s and s.on then
			if Own.hereRemove(i, false) then aimed = true end
		else
			i = i + 1
		end
	end
	if aimed then requestUpdate() end
end)
ns.RegisterEvent("MERCHANT_CLOSED", function() Own.hereVendorAt = false end)


ns.RegisterEvent("UPDATE_INVENTORY_DURABILITY", function()
	if not ns.Get("behavior.whileHereVendors") then return end
	local worn = Own.hereVendorWorn()
	local repair = worn ~= nil and worn < (tonumber(ns.Get("behavior.whileHereRepairPercent")) or 30)
	if repair ~= Own.hereVendorRepair then
		Own.hereDirty = true
		requestUpdate()
		return
	end
	local e = Own.hereVendorEntries.repair
	if e and e.on and worn and math.floor(worn) ~= math.floor(e.worn) then
		e.worn, e.view = worn, false
		ns.Fire("WHILE_HERE_CHANGED")
	end
end)


ns.RegisterEvent("BAG_UPDATE_DELAYED", function()
	local was, want = Own.hereVendorFree, Own.hereVendorWant
	if was == nil then return end
	local S = ns.QoL and ns.QoL.Space
	local free = S and S.Count and S.Count() or 0
	if free == was then return end
	local sell, repair = Own.hereVendorEntries.sell, Own.hereVendorEntries.repair
	if (free < want) ~= (was < want) or (sell and sell.on) or (repair and repair.on and repair.both) then
		Own.hereDirty = true
		requestUpdate()
	end
end)





Own.HERE_AFTER_FIGHT = 0.2
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if Own.backgroundTabsDirty or Own.hereVendorRetry then
		Own.backgroundTabsDirty = false
		if Own.hereVendorRetry then Own.hereDirty = true end
		requestUpdate()
	end
	if Own.hereOwed and not Own.hereQueued then
		Own.hereQueued = true
		ns.After(Own.HERE_AFTER_FIGHT, Own.hereLater)
	end
end)















Own.PIN_STEP = 0
Own.PIN_VERBS = { kill = true, collect = true, interact = true, use = true, talk = true }
Own.pinBuilt = {}


function Engine.PinQuest(q, on)
	q = tonumber(q)
	if not q then return false end
	local pins = ns.CharState().pinnedQuests
	if on == false then pins[q] = nil else pins[q] = true end
	Own.pinBuilt[q] = nil
	if on == false and aim and aim.quest == q then aim = nil end
	ns.Fire("PINS_CHANGED", q, pins[q] == true)
	if guide then evaluate() end
	return true
end

function Engine.IsPinned(q)
	return ns.CharState().pinnedQuests[tonumber(q) or 0] == true
end



function Own.pinList()
	local C = Compat()
	local pins, out = ns.CharState().pinnedQuests, {}
	for q in pairs(pins) do
		if C.IsQuestCompleted(q) then
			pins[q] = nil
		elseif C.IsOnQuest(q) and not C.IsQuestReadyForTurnIn(q) then
			out[#out + 1] = q
		end
	end
	table.sort(out)
	return out
end




function Own.pinGoals(q)
	local objs = Compat().GetQuestObjectives(q)
	local out, have = {}, {}
	if not objs then return out end
	for s, step in ipairs(guide.steps) do
		for g, goal in ipairs(step.goals) do
			if goal.quest == q and goal.oi and Own.PIN_VERBS[goal.t] and goalApplies(goal) then
				local line = Own.objectiveLine(goal, objs)
				local o = objs[line]
				if o and not o.finished and not have[line] and not goalDone(s, g, goal) then
					have[line] = true
					out[#out + 1] = { s, g, goal, line }
				end
			end
		end
	end
	for line, o in ipairs(objs) do
		if not o.finished and not have[line] then
			local goal = Own.pinBuild(q, line, o)
			if goal then out[#out + 1] = { Own.PIN_STEP, q * 100 + line, goal, line } end
		end
	end
	table.sort(out, function(a, b) return a[4] < b[4] end)
	return out
end







function Own.pinBuild(q, line, o)
	local built = Own.pinBuilt[q]
	if not built then
		built = {}
		Own.pinBuilt[q] = built
	end
	if built[line] ~= nil then return built[line] or nil end
	local goal = Own.objectiveGoal(q, line, o)
	built[line] = goal
	return goal
end


function Own.objectiveGoal(q, line, o)
	local Q = ns.QuestDB
	local rec = Q and Q.IsLoaded() and Q.GetQuest(q)
	local ob = rec and rec.objectives[line]
	local goal = { quest = q, oi = line, title = rec and rec.title or nil, t = "kill", text = Compat().ObjectiveLabel(o.text) }
	local at
	if ob and ob.kind == "kill" then
		at = Q.GetNpc(ob.id)
		goal.npc, goal.target = ob.id, at and at.name
	elseif ob and ob.kind == "talk" then

		at = Q.GetNpc(ob.id)
		goal.t, goal.npc, goal.npcName = "talk", ob.id, at and at.name
	elseif ob and ob.kind == "item" then
		local item = Q.GetItem(ob.id)
		goal.t, goal.item, goal.itemName = "collect", ob.id, item and item.name
		at = item and ((item.droppers[1] and Q.GetNpc(item.droppers[1].id)) or (item.objects[1] and Q.GetObject(item.objects[1].id)))
	elseif ob and ob.kind == "object" then
		at = Q.GetObject(ob.id)
		goal.t, goal.object, goal.objName = "interact", ob.id, at and at.name
	elseif ob and ob.kind == "event" and ob.map then
		goal.map, goal.x, goal.y, goal.f = ob.map, ob.x, ob.y, ob.f
	elseif not ob and goal.text ~= "" then

		if o.type == "monster" then
			goal.target = goal.text
		elseif o.type == "item" then
			goal.t, goal.itemName = "collect", goal.text
		elseif o.type == "object" then
			goal.t, goal.objName = "interact", goal.text
		end
	end
	if goal.target or goal.npcName or goal.itemName or goal.objName then goal.text = nil end
	if at and at.spawns and #at.spawns > 0 then
		local here = Compat().GetPlayerMapPosition()
		local count, best = {}, nil
		for _, sp in ipairs(at.spawns) do
			count[sp.map] = (count[sp.map] or 0) + 1
			if not best or count[sp.map] > count[best] then best = sp.map end
		end
		local map = count[here or 0] and here or best
		local spots = {}
		for _, sp in ipairs(at.spawns) do
			if sp.map == map then
				spots[#spots + 1] = { x = sp.x, y = sp.y, r = sp.r or 0 }
				goal.f = goal.f or sp.f
			end
		end
		goal.map, goal.x, goal.y, goal.spots = map, spots[1].x, spots[1].y, spots
	end
	return goal
end



function Own.alongGoal(s, g)
	if not guide then return nil end
	if s == Own.PIN_STEP then
		local q = math.floor(g / 100)
		local built = Own.pinBuilt[q]
		return built and built[g - q * 100] or nil
	end

	if s == Own.STRAND_STEP then
		local goal = Own.strandGoals[g]
		return goal or nil
	end

	if s == Own.NEXT_STEP then return Own.nextGoals[g] end

	if s == Own.DUNGEON_STEP then return Own.dungeonGoals[g] end

	if s == Own.OFF_STEP then return Own.offGoals[g] or nil end
	local step = guide.steps[s]
	return step and step.goals[g] or nil
end
Engine.AlongGoal = Own.alongGoal


function Own.pinListed(s, g)
	if not guide then return false end
	for _, q in ipairs(Own.pinList()) do
		for _, e in ipairs(Own.pinGoals(q)) do
			if e[1] == s and e[2] == g then return true end
		end
	end
	return false
end






function Own.pinOpen(s, goal)
	if goal.t ~= "turnin" or not goal.quest then return false end
	if not current or s < current then return false end
	if ns.CharState().pinnedQuests[goal.quest] then
		local C = Compat()
		return C.IsOnQuest(goal.quest) and not C.IsQuestReadyForTurnIn(goal.quest) or false
	end
	if Own.tickedOpen(goal.quest) then return "ticked" end
	return Own.alongWork(goal.quest)[1] and "along" or false
end







Own.OBJECTIVE_VERBS = { kill = true, collect = true, interact = true, use = true }
function Own.tickedOpen(q)
	local m = guide and q and ns.CharState().manual[guide.id]
	if not m then return false end
	local C = Compat()
	if not C.IsOnQuest(q) or C.IsQuestReadyForTurnIn(q) then return false end
	for key, v in pairs(m) do
		if v == "tick" then
			local s, g = key:match("^(%d+):(%d+)$")
			local step = s and guide.steps[tonumber(s)]
			local goal = step and step.goals[tonumber(g)]
			if goal and goal.quest == q and Own.OBJECTIVE_VERBS[goal.t] and not objectiveState(goal) then return true end
		end
	end
	return false
end

function Engine.GetWaypoint() return waypoint or nil end

function Engine.GetProgress()
	if not guide then return 0, 0 end
	if not player then refreshPlayer() end
	return progressLoaded()
end








local PROGRESS_SLICE = 40
function Engine.ProgressSoon(fn)
	if not guide then return 0, 0 end
	if not player then refreshPlayer() end
	local t = loaded
	if t and t.progGen == generation and t.progGuide == guide and t.progComputed == computed then
		return t.progDone, t.progTotal
	end
	local job = Own.progJob
	if not job then
		job = { fns = {} }
		Own.progJob = job
		Own.progressQueue()
	end
	for i = 1, #job.fns do
		if job.fns[i] == fn then return nil end
	end
	job.fns[#job.fns + 1] = fn
	return nil
end



function Own.progressQueue()
	local job = Own.progJob
	if job and not job.queued then
		job.queued = true
		ns.After(0, Own.progressSlice)
	end
end

function Own.progressSlice()
	local job = Own.progJob
	if not job then return end
	job.queued = false
	if not guide then
		Own.progJob = nil
		return
	end
	if scheduled then return end
	if job.gen ~= generation or job.guide ~= guide or job.computed ~= computed or job.tab ~= loaded then
		job.gen, job.guide, job.computed, job.tab = generation, guide, computed, loaded
		job.s, job.done, job.total, job.hidden = 1, 0, 0, Own.numbersOf(guide).hidden
	end
	local n = #guide.steps
	local last = math.min(n, job.s + PROGRESS_SLICE - 1)
	local d, t = Own.countProgress(job.s, last, job.hidden)
	job.done, job.total, job.s = job.done + d, job.total + t, last + 1
	if job.s <= n then return Own.progressQueue() end
	Own.progJob = nil
	local tab = job.tab
	if tab then
		tab.progGen, tab.progGuide, tab.progComputed, tab.progDone, tab.progTotal = generation, guide, computed, job.done, job.total
	end
	for _, fn in ipairs(job.fns) do ns.SafeCall(fn, job.done, job.total) end
end



function Engine.GetLiveStep() return computed end





function Engine.Applies(i, g)
	local step = guide and guide.steps[i]
	if not step then return false end
	if not player then refreshPlayer() end
	if not stepApplies(step) then return false end
	if g == nil then return true end
	local goal = step.goals[g]
	return goal ~= nil and goalApplies(goal)
end







function Engine.LevelTarget(level)
	if not (guide and current) then return nil end
	if not player then refreshPlayer() end
	level = level or player.level or 1
	local sk = skippedFor(guide.id)
	for s = current, #guide.steps do
		local step = guide.steps[s]
		if not (sk and sk[s]) and stepApplies(step) then
			for g, goal in ipairs(step.goals) do
				local n = goal.level or 0
				local ahead = n > level or (goal.frac and n == level and not Own.levelReached(n, goal.frac))
				if goal.t == "level" and ahead and not (sk and sk[Own.key(s, g)]) and goalApplies(goal) then
					return n, s, goal.frac
				end
			end
		end
	end
	return nil
end









Own.kept = {}
function Engine.KeptItems()
	local k = Own.kept
	if k.items and k.generation == generation and k.guide == guide then return k.items end
	local items = {}
	k.items, k.generation, k.guide = items, generation, guide
	local live = computed
	if not (guide and live) then return items end
	if not player then refreshPlayer() end
	local C, sk = Compat(), skippedFor(guide.id)
	local function keep(item, s)
		if type(item) == "number" and not (items[item] and items[item] <= s) then items[item] = s end
	end
	local function wanted(s, g, goal)
		return not (sk and sk[Own.key(s, g)]) and goalApplies(goal)
	end



	local handIn, early, earlyQuest = {}, {}, {}
	for s, step in ipairs(guide.steps) do
		if not (sk and sk[s]) then
			local applies
			for g, goal in ipairs(step.goals) do
				local t, q = goal.t, goal.quest
				local counts
				if s < live then
					counts = t == "collect" and q and C.IsOnQuest(q)
				elseif t == "turnin" then
					counts = q and earlyQuest[q] and not handIn[q]
				elseif t == "craft" then
					counts = type(goal.reagents) == "table"
				else
					counts = (t == "use" or t == "collect" or t == "buy" or t == "auction" or (t == "accept" and goal.item))
						and type(goal.item) == "number"
				end
				if counts then
					if applies == nil then applies = stepApplies(step) and true or false end
					if not applies then break end
					if wanted(s, g, goal) then
						if s < live then
							early[#early + 1] = goal
							earlyQuest[q] = true
						elseif t == "turnin" then
							handIn[q] = s
						elseif t == "craft" then
							for _, r in ipairs(goal.reagents) do keep(r.item, s) end
						else
							keep(goal.item, s)
						end
					end
				end
			end
		end
	end
	for _, goal in ipairs(early) do
		local s = handIn[goal.quest]
		if s then keep(goal.item, s) end
	end
	return items
end





Own.ahead = { n = 3, key = false, index = {} }
function Own.ahead.ids()
	local ids, seen = {}, {}
	local id = guide and guide.id
	if not id then return ids end
	seen[id] = true
	for _ = 1, Own.ahead.n do
		id = Engine.NextGuide(id)
		if not id or seen[id] then break end
		seen[id] = true
		ids[#ids + 1] = id
	end
	return ids
end















function Own.ahead.build()
	local ids = Own.ahead.ids()
	local key = (guide and guide.id or "") .. ">" .. table.concat(ids, ">")
	local a = Own.ahead
	if a.key == key then return a.index end
	local index = {}
	a.key, a.index = key, index
	if not player then refreshPlayer() end
	local tabs = Engine.TabIds()
	for _, id in ipairs(ids) do
		local g = Guides.Get(id)
		local steps = g and g.steps
		if type(steps) == "table" then
			local function add(item)
				if type(item) ~= "number" then return end
				local list = index[item]
				if not list then index[item] = { id } elseif list[#list] ~= id then list[#list + 1] = id end
			end
			for _, step in ipairs(steps) do
				if not Engine.StepHiddenFor(step) and not Own.dungeonHidden(step) then
					for _, goal in ipairs(step.goals) do
						local t = goal.t
						if Guides.Matches(goal.only, player) then
							if t == "use" or t == "collect" or t == "buy" or t == "auction" or (t == "accept" and goal.item) then
								add(goal.item)
							elseif t == "craft" and type(goal.reagents) == "table" then
								for _, r in ipairs(goal.reagents) do add(r.item) end
							end
						end
					end
				end
			end
			if not tabs[id] then Guides.Release(id) end
		end
	end
	return index
end






function Engine.ItemGuides(itemID)
	if type(itemID) ~= "number" then return nil end
	local out = {}
	local s = Engine.KeptItems()[itemID]
	if s and guide then out[1] = { guide = guide, step = s } end
	for _, id in ipairs(Own.ahead.build()[itemID] or NONE) do
		local g = Guides.Get(id)
		if g then out[#out + 1] = { guide = g } end
	end
	return out[1] and out or nil
end





function Engine.OtherFaction(id)
	local g = id and Guides.Get(id)
	if not g then return nil end
	if not player then refreshPlayer() end
	return Guides.OtherFaction(g, player)
end




function Engine.AwayStart(id)
	local g = id and Guides.Get(id)
	if not g then return nil end
	if not player then refreshPlayer() end
	if not Own.awayStart(g) then return nil end
	return { races = g.races, zone = g.zone, zoneName = g.zoneName }
end






function Engine.StartGate(id)
	local g = id and Guides.Get(id)
	if not g then return nil end
	if not player then refreshPlayer() end
	local gate = Own.startGate(g)
	if not gate then return nil end
	local a = gate.giver
	return {
		level = gate.level,
		pre = gate.pre,
		preTitle = gate.pre and titleOfQuest(gate.pre, gate.preTitles) or nil,
		giver = a and (ns.Names.Npc(a.npc) or a.npcName or ns.Names.Object(a.object) or a.objName or ns.Names.Item(a.item) or a.itemName) or nil,
		map = a and a.map or nil,
	}
end


function Own.view(s)
	if not s or (computed and s == computed) then
		pin, pinDone = nil, nil
	else
		pin, pinDone = s, stepDone(s)
	end
end










function Engine.Skip()
	if not (guide and current) then return nil end
	refreshPlayer()
	placing = nil
	local s, id = current, guide.id
	local before = Own.skipState(id)
	skippedFor(id, true)[s] = true
	Own.markPassed(id, s, false)
	local feed = {}
	Own.feedSkip(s, feed)
	if pin then Own.view(nextApplicable(pin)) end
	evaluate()
	Own.skipStore(id, s, before, feed)
	ns.Fire("PLAYER_SKIPPED_STEP", id, s)
	return s
end




function Own.feedSkip(s, feed)
	if not guide.steps[s].feeder then return end
	local st = ns.CharState()
	if type(st.feedSkips) ~= "table" then st.feedSkips = {} end
	for _, goal in ipairs(guide.steps[s].goals) do
		local q = goal.quest
		if q and not st.feedSkips[q] then
			st.feedSkips[q] = true
			feed[#feed + 1] = q
		end
	end
end










function Engine.SkipUpTo(t, keep)
	if not (guide and computed) or type(t) ~= "number" or not guide.steps[t] or t <= computed then return 0 end
	refreshPlayer()
	placing = nil
	local id = guide.id
	local before = Own.skipState(id)
	local sk = skippedFor(id, true)
	local first, n, feed = nil, 0, {}


	for _ = 1, 3 do
		local more = false
		for s = computed, t - 1 do
			if not sk[s] and stepApplies(guide.steps[s]) and not stepDone(s) and not (keep and keep(guide.steps[s])) then
				sk[s] = true
				Own.markPassed(id, s, false)
				first, n, more = math.min(first or s, s), n + 1, true
				Own.feedSkip(s, feed)
			end
		end
		if not more then break end
		Own.view(nil)
		evaluate()
		if not computed or computed >= t then break end
	end
	if not first then
		if not next(sk) then ns.CharState().skipped[id] = nil end
		return 0
	end
	Own.skipStore(id, first, before, feed)
	ns.Fire("PLAYER_SKIPPED_STEP", id, first)
	return n
end



function Own.skipState(id)
	local st = ns.CharState()
	local out = { when = {}, skipped = {} }
	for field, into in pairs(out) do
		local t = st[field][id]
		if type(t) == "table" then
			for k, v in pairs(t) do
				if type(k) == "number" then into[k] = v end
			end
		end
	end
	return out
end










function Own.skipStore(id, s, before, feed)
	local now = Own.skipState(id)
	local steps, any = {}, #feed > 0
	for t in pairs(now.when) do
		if not before.when[t] then steps[t], any = "when", true end
	end
	for t, v in pairs(now.skipped) do
		if t ~= s and before.skipped[t] == nil and (v == true or v == "jump") then steps[t], any = v, true end
	end
	local st = ns.CharState()
	if type(st.skipStored) ~= "table" then st.skipStored = {} end
	local mine = st.skipStored[id]
	if any then
		mine = mine or {}
		st.skipStored[id] = mine
		mine[s] = { steps = steps, feed = feed }
	elseif mine then
		mine[s] = nil
		if not next(mine) then st.skipStored[id] = nil end
	end
	if not next(st.skipStored) then st.skipStored = nil end
end



function Own.skipRestore(id, i)
	local st = ns.CharState()
	local all = type(st.skipStored) == "table" and st.skipStored or nil
	local mine = all and all[id]
	local rec = type(mine) == "table" and mine[i]
	if not rec then return end
	mine[i] = nil
	if not next(mine) then all[id] = nil end
	if not next(all) then st.skipStored = nil end
	local held, sk = st.when[id], st.skipped[id]
	for t, v in pairs(type(rec.steps) == "table" and rec.steps or NONE) do
		if v == "when" then
			if held and held[t] == true then held[t] = nil end
		elseif sk and sk[t] == v then
			sk[t] = nil
			Own.markPassed(id, t, false)
		end
	end
	if held and not next(held) then st.when[id] = nil end
	if sk and not next(sk) then st.skipped[id] = nil end
	local fs = st.feedSkips
	if type(fs) == "table" then
		for _, q in ipairs(type(rec.feed) == "table" and rec.feed or NONE) do fs[q] = nil end
		if not next(fs) then st.feedSkips = nil end
	end
end







function Engine.Unskip(i)
	if not guide or type(i) ~= "number" then return false end
	local sk = skippedFor(guide.id)
	if not (sk and sk[i]) then return false end
	refreshPlayer()
	placing = nil
	sk[i] = nil
	if not next(sk) then ns.CharState().skipped[guide.id] = nil end
	Own.markPassed(guide.id, i, false)
	Own.skipRestore(guide.id, i)
	local step = guide.steps[i]
	if not (step and not step.skipto and Own.failsForNow(step, false)) then Own.keep(i) end
	evaluate()
	return true
end














function Engine.SkippedOut()
	if not guide or computed or not Own.everyStep(guide) then return nil end
	local sk = skippedFor(guide.id)
	if not sk then return nil end
	if not player then refreshPlayer() end
	local steps, found = guide.steps, nil
	for s = 1, #steps do
		if sk[s] == true and steps[s].when == nil and stepApplies(steps[s]) then
			sk[s] = nil
			local ok, opens = pcall(nextOpen, s)
			sk[s] = true
			if ok and opens then
				found = s
				break
			end
		end
	end
	nextOpen(0)
	return found and { step = found, title = steps[found].title } or nil
end




function Engine.Next()
	if not (guide and current) then return end
	refreshPlayer()
	placing = nil
	local s = nextApplicable(current)
	while s and not Own.lookable(s) do s = nextApplicable(s) end
	if not s then return end
	Own.view(s)
	evaluate()
end



function Engine.Goto(i)
	if not guide or type(i) ~= "number" or not guide.steps[i] then return end
	refreshPlayer()
	if not Own.lookable(i) then return end
	placing = nil
	local sk = skippedFor(guide.id)
	if sk and sk[i] then
		sk[i] = nil
		Own.markPassed(guide.id, i, false)
		Own.skipRestore(guide.id, i)

		if guide.steps[i].skipto then Own.keep(i) end
	end
	local comp = computeCurrent()

	if comp and i < comp and current and current == comp then clearInStep(current) end
	computed = comp
	Own.view(i)
	evaluate()
end




function Engine.Prev()
	if not guide then return end
	refreshPlayer()
	placing = nil
	for s = (current or #guide.steps + 1) - 1, 1, -1 do
		if Own.lookable(s) then
			if current and current == computed then clearInStep(current) end
			Own.view(s)
			evaluate()
			return
		end
	end
end


function Engine.GoalDone(stepIndex, goalIndex)
	if not guide then return false end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not goal then return false end
	if not player then refreshPlayer() end
	return goalDone(stepIndex, goalIndex, goal) == true
end







function Engine.ToggleGoal(stepIndex, goalIndex)
	if not guide then return false end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not goal or goal.t == "note" then return false end
	refreshPlayer()


	if goal.t == "spec" then
		if Own.specKnown(goal.specs) then return false end
		local st = ns.CharState()
		local picks = type(st.specPicks) == "table" and st.specPicks or {}
		local pk = Own.specKey(goal.specs, goal.spell)
		if picks[pk] == goal.spell then picks[pk] = nil else picks[pk] = goal.spell end
		st.specPicks = next(picks) and picks or nil
		placing, Own.hereDirty = nil, true
		evaluate()
		return true
	end
	local m = manualFor(guide.id, true)
	local key = stepIndex .. ":" .. goalIndex
	if checked(stepIndex, goalIndex) then
		m[key] = nil
	elseif goalDone(stepIndex, goalIndex, goal) then
		return false
	else
		m[key] = "tick"
	end
	placing, Own.hereDirty = nil, true
	evaluate()
	return true
end








function Engine.SkipQuest(questID, on, ownUndo)
	if type(questID) ~= "number" then return false end
	local st = ns.CharState()
	if type(st.skippedQuests) ~= "table" then st.skippedQuests = {} end
	st.skippedQuests[questID] = on ~= false or nil
	if not next(st.skippedQuests) then st.skippedQuests = nil end
	refreshPlayer()
	placing = nil
	evaluate()

	if on ~= false then
		local title
		for _, step in ipairs(guide and guide.steps or NONE) do
			for _, goal in ipairs(step.goals) do
				if goal.quest == questID and goal.title then title = goal.title break end
			end
			if title then break end
		end
		ns.Fire("PLAYER_SKIPPED_QUEST", questID, ns.Names.Quest(questID) or title, ownUndo == true or nil)
	else

		ns.Fire("PLAYER_UNSKIPPED_QUEST", questID)
	end
	return true
end

function Engine.IsQuestSkipped(questID)
	return Own.questSkipped(questID)
end








function Engine.SetAsideSteps()
	local out = {}
	if not guide then return out end
	local sk = skippedFor(guide.id)
	local quests = ns.CharState().skippedQuests
	if sk and next(sk) == nil then sk = nil end
	if type(quests) ~= "table" or next(quests) == nil then quests = nil end
	if not (sk or quests) then return out end
	for s, step in ipairs(guide.steps) do
		local held = sk and sk[s]
		if not held then
			for g, goal in ipairs(step.goals) do
				if (quests and goal.quest and quests[goal.quest] == true) or (sk and sk[Own.key(s, g)]) then
					held = true
					break
				end
			end
		end
		if held then out[#out + 1] = s end
	end
	return out
end







function Engine.SkipLoses(q)
	if not guide or (q == nil and not current) or (q ~= nil and type(q) ~= "number") then return nil end
	if not player then refreshPlayer() end
	local C, state, s0 = Compat(), ns.CharState(), q == nil and current or nil
	local function open()
		local list, set = {}, {}
		for s, step in ipairs(guide.steps) do
			if s ~= s0 and stepApplies(step) then
				for _, goal in ipairs(step.goals) do
					local id = goal.quest
					if goal.t == "accept" and id and id ~= q and not set[id] and not (C.IsOnQuest(id) or questDone(id))
						and goalApplies(goal) and not unavailableFor(goal) then
						set[id] = true
						list[#list + 1] = goal
					end
				end
			end
		end
		return list, set
	end
	local before = open()
	local undo
	if q then
		local had = state.skippedQuests
		if type(had) ~= "table" then state.skippedQuests = {} end
		local was = state.skippedQuests[q]
		state.skippedQuests[q] = true
		undo = function()
			state.skippedQuests[q] = was
			if type(had) ~= "table" then state.skippedQuests = had end
		end
	else
		local had = skippedFor(guide.id)
		local sk = skippedFor(guide.id, true)
		local was = sk[s0]
		sk[s0] = true
		undo = function()
			sk[s0] = was
			if not had then state.skipped[guide.id] = nil end
		end
	end
	local ok, _, after = pcall(open)
	undo()
	open()
	if not ok then return nil end
	local out = {}
	for _, goal in ipairs(before) do
		if not after[goal.quest] then out[#out + 1] = { id = goal.quest, title = titleOfQuest(goal.quest, { [goal.quest] = goal.title }) } end
	end
	return #out > 0 and out or nil
end






function Engine.SkipGoal(stepIndex, goalIndex)
	if not guide then return false end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not (goal and goal.optional) then return false end
	local sk = skippedFor(guide.id, true)
	local on = not sk[stepIndex .. ":" .. goalIndex] or nil
	local starter = goal.item and ((goal.t == "accept" and not goal.npc and not goal.object) or (goal.t == "collect" and not goal.quest))
	for g, other in ipairs(step.goals) do
		local partner = starter and other ~= goal and other.item == goal.item and other.optional
			and ((other.t == "accept" and not other.npc and not other.object) or (other.t == "collect" and not other.quest))
			and other.t ~= goal.t
		if g == goalIndex or partner then
			sk[stepIndex .. ":" .. g] = on
			if aim == other then aim = nil end
		end
	end
	if not next(sk) then ns.CharState().skipped[guide.id] = nil end
	placing, Own.hereDirty = nil, true
	evaluate()
	return true
end







function Engine.AimGoal(stepIndex, goalIndex)
	if not (guide and current) or stepIndex ~= current then return false end
	local goal = guide.steps[current].goals[goalIndex]
	if not goal then return false end
	local a = Own.acceptFirst(current, goal)
	if a then
		local accept = guide.steps[current].goals[a]
		aim = waypointOf(a, accept) and accept or nil
		evaluate()
		return false, "accept", questTitle(accept)
	end
	if not waypointOf(goalIndex, goal) then return false end
	aim = goal
	evaluate()
	return true
end





function Own.acceptFirst(s, goal)
	local q = goal.quest
	if not q or goal.t == "accept" or goal.t == "note" then return nil end
	if Compat().IsOnQuest(q) or questDone(q) then return nil end
	for g, other in ipairs(guide.steps[s].goals) do
		if other.t == "accept" and other.quest == q and goalApplies(other) and not unavailableFor(other)
			and not Own.goalSkipped(s, g) and not goalDone(s, g, other) then
			return g
		end
	end
	return nil
end




function Engine.AimAlong(stepIndex, goalIndex)
	if not (guide and current) then return false end
	local goal = Own.alongGoal(stepIndex, goalIndex)
	if not (Own.pinListed(stepIndex, goalIndex) or goal and Own.alongShows(stepIndex, goal)) then return false end
	if not goal or goal.t == "note" or not waypointOf(goalIndex, goal, nil, stepIndex) then return false end
	aim = goal
	evaluate()
	return true
end


function Engine.AimBehind(q)
	for _, e in ipairs(Engine.GetBehind()) do
		if e.quest == q then
			local goal = guide.steps[e.step].goals[e.goal]
			if not waypointOf(e.goal, goal, nil, e.step) then return false end
			aim = goal
			evaluate()
			return true
		end
	end
	return false
end




function Engine.CycleCandidate(stepIndex, goalIndex)
	if not guide then return nil end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not (goal and goal.candidates) then return nil end
	if not player then refreshPlayer() end
	local p = pickFor(goal)
	if #p.list < 2 then return p.i > 0 and p.i or nil end
	p.i = p.i % #p.list + 1
	if Own.isAreaGoal(goal) then
		Own.setAreaPick(goal, p.list[p.i])
		Own.applyArea(goal, p.list[p.i])
	end
	if stepIndex == current then aim = goal else ns.Fire("STEP_UPDATED", current) end
	evaluate()
	return p.i
end





function Engine.IsAreaGoal(goal)
	return goal ~= nil and Own.isAreaGoal(goal) or false
end

function Own.areaGoalAt(stepIndex, goalIndex)
	local step = guide and guide.steps[stepIndex]
	local goal = step and step.goals and step.goals[goalIndex]
	if goal and Own.isAreaGoal(goal) then return goal end
	return nil
end


function Own.areaLevels(c)
	local l = c.levels
	return type(l) == "table" and l.min and { l.min, l.max, min = l.min, max = l.max } or nil
end







function Engine.AreaChoices(stepIndex, goalIndex)
	local goal = Own.areaGoalAt(stepIndex, goalIndex)
	if not goal then return nil end
	if not player then refreshPlayer() end
	local p = pickFor(goal)
	local index = {}
	for i, c in ipairs(goal.candidates) do index[c] = i end
	local pick, inside, C = Own.areaPicked(goal), Own.areaIn[goal], Compat()
	local ok, pc, px, py = pcall(C.GetPlayerWorldPosition)
	if not ok then pc = nil end
	local none = #p.list == 0

	local view = { verb = Own.areaVerb(goal), pair = Own.areaMates(goal) ~= nil or nil, list = {}, safeFrom = none and p.safeFrom or nil,
		safeZone = none and p.safeFrom and p.safeMap and C.GetMapName and C.GetMapName(p.safeMap) or nil,
		skillFrom = none and not p.safeFrom and p.skillFrom or nil }
	for k, c in ipairs(p.list) do
		local s = p.cost and p.cost[c]
		local here = inside == c or (inside == nil and pc ~= nil and Own.areaInside(goal, c, pc, px, py))
		local e = {
			i = index[c], name = Own.areaName(c), zone = C.GetMapName and C.GetMapName(c.map) or nil, map = c.map,
			count = Own.areaCount(goal, c), levels = Own.areaLevels(c), beasts = Own.areaBeastIds(c), safeFrom = Own.loopLevel(c),
			minutes = here and 0 or (s and s < Own.UNMEASURED and math.max(1, math.floor(s / 60 + 0.5))) or nil,
			here = here, starter = Own.starterArea(c), current = k == p.i, best = c == p.best, picked = Own.sameArea(c, pick),
		}
		view.list[k] = e
		if e.picked then view.picked = k end
	end
	local out = Own.areaOut[goal]
	if out and out == p.list[p.i] then
		for _, c in ipairs(p.list) do
			if c ~= out then
				view.out = { name = Own.areaName(out), from = index[out], next = Own.areaName(c), i = index[c] }
				break
			end
		end
	end
	return view
end



function Engine.PickArea(stepIndex, goalIndex, i)
	local goal = Own.areaGoalAt(stepIndex, goalIndex)
	local c = goal and goal.candidates[i]
	if not c then return false end
	Own.setAreaPick(goal, c)
	if Own.areaOut[goal] ~= c then Own.areaOut[goal] = nil end
	Own.areaEntries[goal] = nil
	contextGen = contextGen + 1
	ns.Fire("AREA_CHANGED")
	if stepIndex == current then return Engine.AimGoal(stepIndex, goalIndex) end
	ns.Fire("STEP_UPDATED", current)
	return true
end




function Engine.InArea(target, pc, px, py)
	local c = type(target) == "table" and target.areaCand
	local goal = c and Own.areaGoalAt(target.stepIndex, target.goalIndex)
	if not (goal and pc) then return false end
	return Own.areaInside(goal, c, pc, px, py)
end





function Own.nodeWant(goal)
	local line = Own.gatherLine(goal)
	if not (line == 186 or line == 182 or line == 356 or line == 393) then return nil end

	if goal.t == "collect" and goal.gather and not Own.materialApplies(goal) then return nil end
	local want = { line = line }
	local list = goal.candidates and (Own.isAreaGoal(goal) and pickFor(goal).list or nil)
	if line == 393 then

		local by, out = {}, {}
		for _, c in ipairs(list or {}) do
			for npc, n in tostring(c.beasts or ""):gmatch("(%d+):(%d+)") do
				npc, n = tonumber(npc), tonumber(n)
				local e = by[npc]
				if not e then
					e = { npc = npc, count = 0 }
					by[npc] = e
					out[#out + 1] = e
				end
				e.count = e.count + n
			end
		end
		table.sort(out, function(a, b) return a.count > b.count or (a.count == b.count and a.npc < b.npc) end)
		want.beasts = out[1] and out or nil
		return want.beasts and want or nil
	end
	local kinds, seen = {}, {}
	for _, c in ipairs(list or {}) do
		for name in tostring(c.nodes or ""):gmatch("[^,]+") do
			if not seen[name] then
				seen[name] = true
				kinds[#kinds + 1] = name
			end
		end
	end
	if kinds[1] then
		want.kinds = kinds
	elseif goal.t == "collect" and goal.item then
		want.items = { goal.item }
	elseif line ~= 356 then
		local items = {}
		for _, c in ipairs(list or {}) do
			for id in tostring(c.items or ""):gmatch("%d+") do
				id = tonumber(id)
				if not seen[id] then
					seen[id] = true
					items[#items + 1] = id
				end
			end
		end
		want.items = items[1] and items or nil
	end
	return want
end


function Own.stepNodeWants(stepIndex)
	local step = guide and stepIndex and guide.steps[stepIndex]
	local out = {}
	for _, goal in ipairs(step and step.goals or {}) do
		if goalApplies(goal) then
			local w = Own.nodeWant(goal)
			if w then out[#out + 1] = w end
		end
	end
	return out
end


function Engine.StepNodeWants(stepIndex)
	if not player then refreshPlayer() end
	return Own.stepNodeWants(stepIndex or current)
end



function Engine.TabNodeWants()
	local was = loaded
	sync()
	if not player and #tabs > 0 then refreshPlayer() end
	local out = {}
	for i = 1, #tabs do
		local t = tabs[i]
		use(t)
		local wants = t.current and Own.stepNodeWants(t.current) or {}
		if wants[1] then out[#out + 1] = { guideId = t.guide.id, wants = wants } end
	end
	use(was or tabs[activeIndex])
	return out
end




function Engine.AreaRoam()
	if not (waypoint and guide and current and waypoint.stepIndex == current) then return nil end
	local goal = guide.steps[current].goals[waypoint.goalIndex]
	if not (goal and Own.isAreaGoal(goal)) then return nil end
	local c = Own.areaIn[goal]
	if not c or c ~= chosen(goal) then return nil end
	local items
	if goal.t == "collect" and goal.item then
		items = { goal.item }
	elseif type(c.items) == "string" then
		items = {}
		for id in c.items:gmatch("%d+") do items[#items + 1] = tonumber(id) end
	end
	local index
	for i, o in ipairs(goal.candidates) do
		if o == c then index = i break end
	end

	return { i = index, name = Own.areaName(c), verb = Own.areaVerb(goal), pair = Own.areaMates(goal) ~= nil or nil, items = items, levels = Own.areaLevels(c),
		level = goal.t == "skill" and tonumber(goal.level) or nil, beasts = Own.areaBeastIds(c) }
end


function Own.areaBeastIds(c)
	local out = {}
	for npc in tostring(c.beasts or ""):gmatch("(%d+):%d+") do
		out[#out + 1] = tonumber(npc)
	end
	return out[1] and out or nil
end






function Engine.CycleSpot(stepIndex, goalIndex, index)
	if not guide then return nil end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not (goal and goal.spots and #goal.spots > 1) then return nil end
	local cur = Spots.get(goal)
	if cur then Spots.seen[cur] = GetTime() end
	local target = index and goal.spots[index]
	if target then
		Spots.chosen[goal] = target
	else
		local c, px, py = Compat().GetPlayerWorldPosition()
		Spots.repick(goal, c, px, py, true)
	end
	Spots.pinned[goal] = Spots.chosen[goal]
	if stepIndex == current then aim = goal else ns.Fire("STEP_UPDATED", current) end
	evaluate()
	return Spots.index(goal)
end





function Engine.SpotIndexOf(goal)
	local spots = type(goal) == "table" and goal.spots
	if type(spots) ~= "table" or not spots[1] then return nil end
	local s = Spots.chosen[goal]
	if not s then
		local c, px, py = Compat().GetPlayerWorldPosition()
		if not c then return nil end
		local best
		for _, t in ipairs(spots) do
			local d = Spots.edge(goal, t, c, px, py)
			if d and (not best or d < best) then s, best = t, d end
		end
	end
	for i, t in ipairs(spots) do
		if t == s then return i end
	end
	return nil
end




function Engine.SpotsExact(goal)
	return type(goal) == "table" and goal.spots ~= nil and Spots.exact(goal)
end



function Engine.SpotChecked(spot)
	local t = Spots.seen[spot]
	return t ~= nil and GetTime() - t <= Spots.FORGET
end






function Engine.CycleWaypoint(dir)
	if not (guide and current) then return false end
	dir = dir == -1 and -1 or 1
	local step = guide.steps[current]
	local gi = waypoint and waypoint.stepIndex == current and waypoint.goalIndex or nil
	local goal = gi and step.goals[gi]
	if goal and goal.spots and #goal.spots > 1 then
		local n = #goal.spots
		return Engine.CycleSpot(current, gi, ((Spots.index(goal) or 1) - 1 + dir) % n + 1) ~= nil
	end
	local n = #step.goals
	for k = 1, n do
		local g = ((gi or (dir == 1 and 0 or 1)) - 1 + dir * k) % n + 1
		local cand = step.goals[g]
		if cand ~= goal and goalApplies(cand) and not Own.goalSkipped(current, g) and not goalDone(current, g, cand) and not Own.acceptFirst(current, cand) and waypointOf(g, cand) then
			aim = cand
			evaluate()
			return true
		end
	end
	return false
end












function Engine.ResetProgress()
	if not guide then return end
	refreshPlayer()
	local state = ns.CharState()
	local id = guide.id
	local held = { manual = state.manual[id], skipped = state.skipped[id], when = state.when[id], whenPassed = state.whenPassed[id] }
	state.manual[id] = nil
	state.skipped[id] = nil
	state.when[id] = nil
	state.whenPassed[id] = nil
	if type(state.skipStored) == "table" then state.skipStored[id] = nil end

	for _, f in ipairs({ "added", "gone", "behind", "passedBefore", "opened" }) do
		if type(state[f]) == "table" then state[f][id] = nil end
	end
	Own.goneGen = Own.goneGen + 1


	local anchor = logReady and anchorStep(nil) or 0
	for field, t in pairs(held) do
		for k, v in pairs(type(t) == "table" and t or NONE) do
			local s = type(k) == "number" and k or tonumber(tostring(k):match("^(%d+)"))
			if s and s < anchor then
				local into = state[field][id] or {}
				state[field][id] = into
				into[k] = v
			end
		end
	end
	state.guideEnds[id] = nil
	state.guideDone[id] = nil
	Own.endOpen[id], Own.lastOpen[id], Own.leftTold[id] = nil, nil, nil
	pin, pinDone, aim, passedUpTo, placing = nil, nil, nil, 0, GetTime() + PLACE_SECONDS
	for _, p in pairs(Own.sectionPlans) do
		p.memo = {}
		p.memoGen = nil
	end
	evaluate()
end





local function onUpdateEvent() requestUpdate() end





local ASKED_GOAL = { buff = "buff", equip = "equip", deposit = "deposit" }
local ASKED_WHEN = { buff = "buff", equipped = "equip", indoors = "indoors" }
Own.askedBy = setmetatable({}, { __mode = "k" })
function Own.asks(g)
	local asks = Own.askedBy[g]
	if asks then return asks end
	asks = {}
	for _, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do
			local kind = ASKED_GOAL[goal.t]
			if kind then asks[kind] = true end
		end
		for _, p in ipairs(step.when or NONE) do
			local kind = ASKED_WHEN[p.k]
			if kind then asks[kind] = true end
		end
		for _, k in ipairs(step.skipto or NONE) do
			local kind = k.when and ASKED_WHEN[k.when.k]
			if kind then asks[kind] = true end
		end
	end
	Own.askedBy[g] = asks
	return asks
end



for _, event in ipairs({
	"QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE",
	"BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "PLAYER_MONEY",

	"PLAYER_XP_UPDATE",

	"SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE",

	"LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED", "NEW_RECIPE_LEARNED",

	"UPDATE_FACTION", "CHAT_MSG_COMBAT_FACTION_CHANGE",

	"MAP_EXPLORATION_UPDATED",

	"ACHIEVEMENT_EARNED", "CRITERIA_UPDATE", "CRITERIA_EARNED",
}) do
	ns.RegisterEvent(event, onUpdateEvent)
end

local function askedUpdate(kind)
	for i = 1, #tabs do
		local g = tabs[i].guide
		if g and Own.asks(g)[kind] then return requestUpdate() end
	end
end


ns.RegisterEvent("UNIT_AURA", function(_, unit)
	if unit == "player" then askedUpdate("buff") end
end, "player")

ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", function() askedUpdate("equip") end)
ns.RegisterEvent("PLAYERBANKSLOTS_CHANGED", function() askedUpdate("deposit") end)
for _, event in ipairs({ "ZONE_CHANGED_INDOORS", "MINIMAP_UPDATE_ZOOM" }) do
	ns.RegisterEvent(event, function() askedUpdate("indoors") end)
end

ns.On("QUESTDB_LOADED", onUpdateEvent)

ns.On("QOL_HEARTH_CHANGED", onUpdateEvent)
ns.On("TIMED_PULL", onUpdateEvent)


ns.On("GEAR_UPDATED", onUpdateEvent)



ns.On("PARTY_PROGRESS", onUpdateEvent)






ns.On("SETTING_CHANGED", function(path)
	if path == "behavior.dungeons" or path == "behavior" or path == nil or path == "" then
		Own.dungeonGen = Own.dungeonGen + 1
		requestUpdate()
	end


	if path == "behavior.skipGrey" and not ns.Get("behavior.skipGrey") then Own.leftOut, Own.leftOutWhy = {}, {} end
	if path == "behavior.groupQuests" or path == "behavior.deathskips" or path == "behavior.skipGrey" then requestUpdate() end
end)



ns.On("SETTING_CHANGED", function(path, answer)
	if path ~= "behavior.lostQuests" or (answer ~= "back" and answer ~= "skip") then return end
	local q = Engine.LostQuestion()
	while q do
		Engine.AnswerLost(q, answer)
		local nq = Engine.LostQuestion()
		if nq == q then break end
		q = nq
	end
end)



for _, event in ipairs({ "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN" }) do
	ns.RegisterEvent(event, function() if Own.cooldownAsked then requestUpdate() end end)
end






function Own.onContextEvent(event)
	if not (event and event:find("^ZONE_CHANGED") and Compat().IsOnTaxi()) then contextGen = contextGen + 1 end
	requestUpdate()
end
for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_GAINED", "PLAYER_LEVEL_UP" }) do
	ns.RegisterEvent(event, Own.onContextEvent)
end








ns.RegisterEvent("HEARTHSTONE_BOUND", function()
	if player then
		local npc = Compat().GetNpcID("npc") or openNpc
		if not npc and Own.closedNpc and GetTime() - Own.closedAt < 120 then npc = Own.closedNpc end
		for i = 1, #tabs do
			use(tabs[i])
			latch("sethome", npc)
		end
		useActive()
	end
	requestUpdate()
end)



ns.RegisterEvent("QUEST_LOG_UPDATE", function() logReady = true end)



ns.RegisterEvent("QUEST_REMOVED", function(_, questID)
	if type(questID) ~= "number" then return end
	Own.removed[questID] = true


	local P = ns.RoutePlan
	if not (turnedIn[questID] or questDone(questID)) and P and P.StillHandsIn and P.StillHandsIn(questID) then
		local st = ns.CharState()
		if type(st.heldLeft) ~= "table" then st.heldLeft = {} end
		st.heldLeft[questID] = true
	end
end)
ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = type(b) == "number" and b or a
	if type(q) ~= "number" then return end
	Own.removed[q], Own.wasFailed[q] = nil, nil

	local cast = "item-cast:" .. q
	for _, marks in pairs(ns.CharState().manual) do
		for key, mark in pairs(marks) do
			if mark == cast then marks[key] = nil end
		end
	end
end)

ns.RegisterEvent("UNIT_QUEST_LOG_CHANGED", function(_, unit)
	if unit == "player" then requestUpdate() end
end)

ns.RegisterEvent("QUEST_TURNED_IN", function(_, questID)
	if questID then turnedIn[questID] = true end
	if questID and player then
		for i = 1, #tabs do
			use(tabs[i])
			Own.latchTurnin(questID)
		end
		useActive()
	end
	Own.clearMarks()
	requestUpdate()
end)



ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
	local C = Compat()
	spellID = C.Readable(spellID)
	if C.Readable(unit) ~= "player" or type(spellID) ~= "number" or not player then return end
	local hit = false
	for i = 1, #tabs do
		use(tabs[i])
		if Own.latchCast(spellID) then hit = true end
	end
	useActive()
	if hit then requestUpdate() end
end, "player")

ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	if type(level) == "number" and level > levelSeen then levelSeen = level end
	Own.clearMarks()
	requestUpdate()
end)









local function onNpcFrame(kind)
	local npc = Compat().GetNpcID("npc")
	openNpc, openKind = npc, kind
	if player and kind ~= "talk" then
		for i = 1, #tabs do
			use(tabs[i])
			if npc then latch("talk", npc) end
			if kind ~= "train" then latch(kind, npc) end
		end
		useActive()
	end
	requestUpdate()
end
local function onTalkFrame() onNpcFrame("talk") end
for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_GREETING", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
	ns.RegisterEvent(event, onTalkFrame)
end







function Own.talkAct()
	local npc = openNpc
	if not npc and Own.closedNpc and GetTime() - Own.closedAt < 2 then npc = Own.closedNpc end
	if not (npc and player) then return end
	local hit = false
	for i = 1, #tabs do
		use(tabs[i])
		hit = latch("talk", npc) or hit
	end
	useActive()
	if hit then requestUpdate() end
end








function Own.trainerLearned()
	if openKind ~= "train" or not (openNpc and player) then return end
	refreshPlayer()
	if Engine.IsClassTrainer(openNpc) then ns.CharState().classTrainVisit = player.level or 1 end
	for i = 1, #tabs do
		use(tabs[i])
		latch("train", openNpc)
	end
	useActive()
	requestUpdate()
end











function Own.trainerChecked()
	if openKind ~= "train" or not (openNpc and player) or not Engine.IsClassTrainer(openNpc) then return end
	if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
	if GetTrainerServiceTypeFilter and not GetTrainerServiceTypeFilter("available") then return end
	local C = Compat()
	for i = 1, GetNumTrainerServices() or 0 do
		local name, kind = GetTrainerServiceInfo(i)
		if kind == "available" and not C.KnowsSpellNamed(C.Readable(name)) then return end
	end
	refreshPlayer()
	local s, level = ns.CharState(), player.level or 1
	if tonumber(s.classTrainVisit) == level then return end
	s.classTrainVisit = level
	requestUpdate()
end
if hooksecurefunc then
	for _, name in ipairs({ "SelectOption", "SelectOptionByIndex" }) do
		if C_GossipInfo and type(C_GossipInfo[name]) == "function" then hooksecurefunc(C_GossipInfo, name, function() Own.talkAct() end) end
	end
	for _, name in ipairs({ "SelectGossipOption", "AcceptQuest", "CompleteQuest", "GetQuestReward" }) do
		if type(_G[name]) == "function" then hooksecurefunc(name, function() Own.talkAct() end) end
	end
end
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do
	ns.RegisterEvent(event, function() Own.talkAct() end)
end
























Own.LIST_WINDOW = 30
local listedAt = {}
Own.notListed = {}



local function unavailableReason(goal)
	local lvl = tonumber(goal.minLevel)
	if lvl and (player.level or 1) < lvl then return "level" end
	local parent = tonumber(goal.parent)
	if parent and not Compat().IsOnQuest(parent) then return "pre", parent end
	if missingPre(goal) then return "pre" end
	return nil
end



function Own.preReady(goal)
	local C = Compat()
	if type(goal.preAll) == "table" then
		for _, q in ipairs(goal.preAll) do
			if not questDone(q) and not C.IsQuestReadyForTurnIn(q) then return false end
		end
	end
	if type(goal.pre) == "table" and #goal.pre > 0 then
		for _, q in ipairs(goal.pre) do
			if questDone(q) or C.IsQuestReadyForTurnIn(q) then return true end
		end
		return false
	end
	return true
end









function Own.clearMarks()
	if not player then
		wipe(unavailable)
		return
	end
	refreshPlayer()
	local passed = {}
	for i = 1, #tabs do
		use(tabs[i])
		if guide then
			local stepOf = layoutOf(guide).stepOf
			for q, u in pairs(unavailable) do
				local s = stepOf[u.accept]
				if s and s <= passedUpTo and u.reason ~= "closed" then passed[q] = true end
			end
		end
	end
	useActive()
	for q, u in pairs(unavailable) do
		local now, parent
		if passed[q] then
			if u.reason == "leadin" then
				now = "leadin"
			else
				now, parent = unavailableReason(u.accept)
			end
		end
		if now then
			u.reason, u.pre = now, parent
		else
			unavailable[q] = nil
		end
	end
end

function Own.listed(q)
	unavailable[q] = nil
	Own.notListed[q] = nil
end








function Own.leadIn(goal)
	if type(goal.closedBy) ~= "table" then return nil end
	local l = layoutOf(guide)
	if l.needs[goal.quest] then return nil end
	for _, by in ipairs(goal.closedBy) do
		for _, a in ipairs(by ~= goal.quest and l.accepts[by] or NONE) do
			if goalApplies(a.goal) then return by end
		end
	end
	return nil
end

local function checkOffers(source, startItem)
	if not player then return end
	local C = Compat()
	local npc = C.GetNpcID("npc")
	if not npc then return end
	if source == "detail" then
		if startItem and startItem ~= 0 then return end
		local t = listedAt[npc]
		if t and GetTime() - t < Own.LIST_WINDOW then
			local list = C.GetOfferedQuests("detail")
			if list and list[1] then
				Own.listed(list[1])
				Own.offered[list[1]] = true
			end
			return
		end
	else
		listedAt[npc] = GetTime()
	end
	local list = C.GetOfferedQuests(source)
	if not list then return end
	local offered, chat = {}, nil
	for i = 1, #list do
		offered[list[i]] = true
		Own.listed(list[i])
		Own.offered[list[i]] = true
	end


	local active = source ~= "detail" and C.GetActiveQuests(source) or nil
	for i = 1, active and #active or 0 do
		offered[active[i]] = true
		Own.listed(active[i])
	end
	for i = 1, #tabs do
		use(tabs[i])
		if guide and current then
			for _, goal in ipairs(guide.steps[current].goals) do
				local q = goal.quest
				if goal.t == "accept" and q and (goal.npc == npc or goal.object == npc) and goalApplies(goal)
					and not offered[q] and not C.IsOnQuest(q) and not questDone(q) and not unavailable[q] then
					local why, parent = unavailableReason(goal)

					local waits = why == "pre" and not parent and Own.preReady(goal)
					if why and not waits then
						unavailable[q] = { reason = why, accept = goal, pre = parent }
					elseif not why then
						if chat == nil then chat = source == "gossip" and C.GossipHasChat() or false end

						local by = not chat and Own.leadIn(goal)
						if by then
							unavailable[q] = { reason = "leadin", accept = goal, by = by }
						else
							Own.notListed[q] = { goal = goal, chat = chat }
						end
					end
				end
			end
		end
	end
	useActive()
end

ns.RegisterEvent("GOSSIP_SHOW", function() checkOffers("gossip") end)
ns.RegisterEvent("QUEST_GREETING", function() checkOffers("greeting") end)
ns.RegisterEvent("QUEST_DETAIL", function(_, startItem) checkOffers("detail", startItem) end)
ns.RegisterEvent("QUEST_ACCEPTED", function(_, q)
	if type(q) == "number" then Own.listed(q) end
end)



for _, event in ipairs({ "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
	ns.RegisterEvent(event, function()
		local list = Compat().GetOfferedQuests("detail")
		if list and list[1] then
			Own.listed(list[1])
			Own.offered[list[1]] = true
		end
	end)
end
for _, event in ipairs({ "QUEST_COMPLETE", "QUEST_TURNED_IN" }) do
	ns.RegisterEvent(event, function()
		local npc = Compat().GetNpcID("npc")
		if npc then listedAt[npc] = GetTime() end
	end)
end

ns.RegisterEvent("PLAYER_LOGOUT", function() sync() end)

ns.RegisterEvent("TRAINER_SHOW", function()
	onNpcFrame("train")
	noteClassTrainer(openNpc)
	Own.trainerChecked()
end)
ns.RegisterEvent("TRAINER_UPDATE", function() Own.trainerChecked() end)
ns.RegisterEvent("LEARNED_SPELL_IN_SKILL_LINE", function() Own.trainerLearned() end)
ns.RegisterEvent("MERCHANT_SHOW", function() onNpcFrame("vendor") end)



local function onNpcFrameClosed()
	if openNpc then Own.closedNpc, Own.closedAt = openNpc, GetTime() end
	openNpc, openKind = nil, nil
end
ns.RegisterEvent("GOSSIP_CLOSED", onNpcFrameClosed)
ns.RegisterEvent("QUEST_FINISHED", onNpcFrameClosed)
ns.RegisterEvent("TRAINER_CLOSED", onNpcFrameClosed)
ns.RegisterEvent("MERCHANT_CLOSED", onNpcFrameClosed)
ns.RegisterEvent("TAXIMAP_CLOSED", onNpcFrameClosed)

ns.RegisterEvent("TAXIMAP_OPENED", function()
	local C = Compat()
	local node = C.GetCurrentTaxiNode()
	if not node then
		local zone, sub = C.GetZoneText()
		node = sub or zone
	end
	if node then fpTable()[node] = true end
	onNpcFrame("taxi")
end)





function Own.matchesVerb(goal, verb)
	if verb == "direct" then return goal.t == "turnin" and goal.direct == true end
	return goal.t == verb
end







function Own.wantsFrom(from, verb, questID, span)
	local left = span + 1
	local steps = guide.steps
	for s = from, #steps do
		local step = steps[s]
		if stepApplies(step) then


			local waits = Own.groupPending(step)
			if Own.dungeonPending(step) then waits = questID end
			for g, goal in ipairs(step.goals) do
				if Own.matchesVerb(goal, verb) and goal.quest == questID and questID ~= waits and goalApplies(goal)
					and not Own.questSkipped(questID)
					and not (verb == "direct" and (goalDone(s, g, goal) or unavailableFor(goal)))
					and not (verb == "accept" and goal.either and goalDone(s, g, goal))
					and not (verb ~= "accept" and ns.Party and ns.Party.HoldsQuest(questID)) then
					return true
				end
			end
			left = left - 1
			if left == 0 then break end
		end
	end
	return false
end

function Own.wantsLoaded(verb, questID, span)
	return guide ~= nil and computed ~= nil and Own.wantsFrom(computed, verb, questID, span)
end



function Own.openGuidesHandIn(q)
	local was = loaded
	local found = false
	for i = 1, #tabs do
		use(tabs[i])
		for _, t in ipairs(guide and layoutOf(guide).turnins[q] or NONE) do
			if stepApplies(t.step) and not isSkipped(t.s) and goalApplies(t.goal) then
				found = true
				break
			end
		end
		if found then break end
	end
	use(was or tabs[activeIndex])
	return found
end












function Own.hereWants(questID, kind)
	if Own.hereHeld or guide == nil or Own.hereGuide ~= guide or Own.questSkipped(questID)
		or (ns.Party and ns.Party.HoldsQuest(questID)) then return false end
	local npc = kind == "take" and Compat().GetNpcID("npc")
	if kind == "take" and not npc then return false end
	for i = 1, Own.hereOnN do
		local e = Own.hereOn[i]
		local goal = e.goal
		if e.kind == kind and goal.quest == questID
			and (e.s == Own.NEXT_STEP or e.s == Own.DUNGEON_STEP or e.s < 1 and Own.openGuidesHandIn(questID)
				or e.s >= 1 and Own.groupPending(guide.steps[e.s]) ~= questID and not Own.dungeonPending(guide.steps[e.s]))
			and (kind ~= "take" or goal.npc == npc or goal.object == npc) then return true end
	end
	return false
end

function Engine.WantsQuest(verb, questID, span)
	if not questID then return false end
	if not player then refreshPlayer() end


	if scheduled then flush() end
	local found = false
	for i = 1, #tabs do
		use(tabs[i])
		if Own.wantsLoaded(verb, questID, span or 0) then
			found = true
			break
		end
	end
	useActive()
	if not found and (verb == "turnin" or verb == "direct") then found = Own.hereWants(questID, "turnin") end
	if not found and verb == "accept" then found = Own.aheadWants(questID) or Own.hereWants(questID, "take") or Own.retakeWants(questID) end
	return found
end




function Engine.AcceptRefusal(questID)
	if not questID or questID == 0 then return "no quest id" end
	if Engine.WantsQuest("accept", questID) then return nil end
	local _, why = Own.aheadWants(questID)
	return why or "not wanted"
end





function Engine.LaterAcceptGuide(questID)
	if not questID or questID == 0 or guide == nil then return nil end
	if not player then refreshPlayer() end
	if scheduled then flush() end
	local loaded = false
	for i = 1, #tabs do
		use(tabs[i])
		if Own.wantsLoaded("accept", questID, 0) then
			loaded = true
			break
		end
	end
	useActive()
	if loaded then return nil end
	local ok, _, g, goal = Own.aheadWants(questID)
	if ok then return g, goal and questTitle(goal) end
	if not Own.hereWants(questID, "take") then return nil end
	for i = 1, Own.hereOnN do
		local e = Own.hereOn[i]
		if e.s == Own.NEXT_STEP and e.goal.quest == questID then return e.later, questTitle(e.goal) end
	end
	return nil
end




function Engine.EscortQuest(questID)
	if not (guide and questID) then return false end
	for _, step in ipairs(guide.steps) do
		for _, goal in ipairs(step.goals) do
			if goal.quest == questID and goal.escort then return true end
		end
	end
	return false
end




Own.reworkedTabs = {}







function Own.titleThen(g)
	local s = ns.CharState()
	local v = type(s.shapeVersions) == "table" and s.shapeVersions[g.id]
	local L = v and Own.legacy()
	local t = L and L[g.id] and L[g.id].titles
	return type(t) == "table" and type(t[v]) == "string" and t[v] or g.title
end



local function restoredTab(g)
	if (g.category == nil or g.category == "Leveling") and Own.reworked(g) then Own.reworkedTabs[g.id] = Own.titleThen(g) end
	Own.withFeeders(g.id)
	g = Guides.Get(g.id) or g
	checkShape(g)
	local pins = ns.CharState().pins
	local p = type(pins) == "table" and pins[g.id]
	return { guide = g, passedUpTo = 0, autoChain = true, sawIncomplete = false, placing = GetTime() + PLACE_SECONDS,
		pin = type(p) == "table" and tonumber(p.step) or nil, pinDone = type(p) == "table" and p.done or nil }
end









function Own.followReworked()
	local moved = {}
	for id, title in pairs(Own.reworkedTabs) do
		local i = tabIndexOf(id)
		local to = i and Guides.FollowLog(id)
		local g = to and not tabIndexOf(to) and Guides.Get(to)
		if g then
			moved[#moved + 1] = { title = title, to = g, active = i == activeIndex }
			tabs[i] = restoredTab(g)
			Own.logPlaced[g.id] = true
		elseif i then
			Own.logPlaced[id] = true
		end
	end
	Own.reworkedTabs = {}
	if #moved == 0 then return end
	tabsDirty = true
	useActive()
	persist()
	for _, m in ipairs(moved) do
		ns.Print(L["%s changed in this update and holds other quests now. Its tab moved to %s, which has the quests in your log."]:format(m.title, m.to.title))
		if m.active then ns.Fire("GUIDE_CHANGED", m.to.id) end
	end
	evaluate()
end




Own.logPlaced = {}











function Own.noteMovedBehind(anchor)
	if anchor == 0 then
		local C = Compat()
		for s, step in ipairs(guide.steps) do
			if anchor == 0 and stepApplies(step) then
				for _, goal in ipairs(step.goals) do
					if goal.t ~= "accept" and goal.t ~= "turnin" and isQuestGoal(goal) and goalApplies(goal) and C.IsOnQuest(goal.quest) then
						anchor = s
						break
					end
				end
			end
		end
	end
	if anchor <= 1 then return nil end
	local s = ns.CharState()
	if type(s.added) ~= "table" then s.added = {} end
	local mine = s.added[guide.id] or {}
	local keys = Own.stepKeys(guide)
	for j = 1, anchor - 1 do
		if not guide.steps[j].feeder then
			mine[keys[j]] = true
			local bk = Own.baseKey(guide, j)
			if bk then mine[bk] = true end
		end
	end

	if type(mine.savedKeys) ~= "table" then mine.savedKeys = {} end
	s.added[guide.id] = mine
	return mine
end





function Own.feedTabs()
	sync()
	local changed = false
	for _, t in ipairs(tabs) do
		local id = t.guide.id
		if not Own.feedTried[id] then
			Own.withFeeders(id)
			local g2 = Guides.Get(id)
			if g2 and g2 ~= t.guide and g2.fromBase then
				t.guide = g2
				t.current, t.computed, t.lastSig, t.passedUpTo = nil, nil, nil, 0
				t.pin = t.pin and g2.fromBase[t.pin] or nil
				t.placing = GetTime() + PLACE_SECONDS
				changed = true
			end
		end
	end
	if not changed then return end
	loaded = nil
	useActive()
	tabsDirty = true
	persist()
	announceActive()
	evaluate()
end





function Own.replan(id)
	if not (ns.IsLoggedIn() and Guides.Get(id)) then return end
	Own.withFeeders(id, true)
	local g2 = Guides.Get(id)
	sync()
	local changed = false
	for _, t in ipairs(tabs) do
		if t.guide.id == id and g2 ~= t.guide then
			local map = Own.matchSteps(Own.stepKeys(t.guide), Own.stepKeys(g2))
			t.pin = t.pin and map[t.pin] or nil
			t.guide = g2
			t.current, t.computed, t.lastSig, t.passedUpTo = nil, nil, nil, 0
			t.placing = GetTime() + PLACE_SECONDS
			changed = true
		end
	end
	if not changed then return end
	loaded = nil
	useActive()
	tabsDirty = true
	persist()
	announceActive()
	evaluate()
end














function Engine.ReplaceSteps(id, steps)
	local old = Guides.Get(id)
	if not old then return false, "unknown guide" end

	local i = tabIndexOf(id)
	if i then
		evaluate()
		i = tabIndexOf(id)
	end
	local g, err = Guides.ReplaceSteps(id, steps)
	if not g then return false, err end
	local from = i and tabs[i].guide or old
	local s, keep, map = ns.CharState(), NONE, {}



	local mapped = type(rawget(from, "steps")) == "table" and type(s.shapes) == "table" and s.shapes[id] == shapeOf(from)
	if i or mapped then keep, map = Own.stepsKept(from, i and (tabs[i].computed or #from.steps + 1) or 1, g) end
	if #keep > 0 then
		local all, g2 = {}, {}
		for _, step in ipairs(keep) do all[#all + 1] = step end
		for _, step in ipairs(g.steps) do all[#all + 1] = step end
		for k, v in pairs(g) do g2[k] = v end
		g2.steps = all
		Guides.Replace(id, g2)
		g = g2
	end
	if mapped then
		Own.remap(id, map, Own.stepKeys(from), g, Own.stepParts(from))
		s.shapes[id] = nil
		checkShape(g)
	end
	Own.passedNow[id], Own.skipQueue[id], Own.endOpen[id], Own.lastOpen[id], Own.leftTold[id] = nil, nil, nil, nil, nil
	if not i then return true end
	local t = tabs[i]
	if mapped then
		local p = type(s.pins) == "table" and s.pins[id]
		t.pin, t.pinDone = type(p) == "table" and tonumber(p.step) or nil, type(p) == "table" and p.done or nil
	else
		t.pin = t.pin and map[t.pin] or nil
	end
	t.guide, t.computed, t.lastSig, t.passedUpTo, t.aim = g, nil, nil, 0, nil
	t.current = t.current and map[t.current] or nil
	loaded = nil
	useActive()
	tabsDirty = true
	persist()
	if i == activeIndex then ns.Fire("GUIDE_CHANGED", id) end
	evaluate()
	return true
end

ns.RegisterEvent("QUEST_LOG_UPDATE", function()
	if not ns.IsLoggedIn() then return end
	logReady = true
	if next(Own.reworkedTabs) ~= nil then Own.followReworked() end
	if not Own.feedSwept then
		Own.feedSwept = true
		Own.feedTabs()


		Own.legacyDrop()
	end
end)

local function byPlace(list)
	for i, a in ipairs(list) do a.order = i end
	table.sort(list, function(x, y)
		if x.at ~= y.at then return x.at < y.at end
		return x.order < y.order
	end)
	return list
end








ns.OnLogin(function()
	fpTable()
	refreshPlayer()
	local s = ns.CharState()

	for _, c in ipairs(type(s.closedTabs) == "table" and s.closedTabs or {}) do
		local closed = Own.closed
		if type(c) == "table" and type(c.id) == "string" and #closed < Own.MAX_CLOSED and not Own.closedEntry(c.id) then
			closed[#closed + 1] = { id = c.id, at = tonumber(c.at) }
		end
	end
	local ids, seen, back = {}, {}, {}
	local function add(id)
		if type(id) == "string" and not seen[id] and #ids < MAX_TABS and Guides.Get(id) then
			ids[#ids + 1] = id
			seen[id] = true
		end
	end
	local list = type(s.tabs) == "table" and s.tabs or {}
	local absentAt = type(s.absentAt) == "table" and s.absentAt or {}
	for i = 1, MAX_TABS * 2 do
		local id = list[i]

		local successor = type(id) == "string" and not Guides.Get(id) and Guides.Successor(id)
		if successor then id = successor end
		if type(id) == "string" and not seen[id] then
			local at = tonumber(absentAt[id])
			if not Guides.Get(id) then
				seen[id] = true
				rememberAbsent(id, at or i)
			elseif at then
				seen[id] = true
				back[#back + 1] = { id = id, at = at }
			else
				add(id)
			end
		end
	end
	for _, b in ipairs(byPlace(back)) do
		if #ids < MAX_TABS then
			table.insert(ids, math.min(math.max(b.at, 1), #ids + 1), b.id)
		else
			rememberAbsent(b.id, b.at)
		end
	end
	local saved = s.guide
	if type(saved) == "string" and not Guides.Get(saved) then saved = Guides.Successor(saved) or saved end
	add(saved)
	local activeId = s.tabs and list[tonumber(s.activeTab) or 0] or s.guide
	if type(activeId) == "string" and not Guides.Get(activeId) then activeId = Guides.Successor(activeId) or activeId end
	local offerFrom
	if #ids == 0 and ns.Get("behavior.autoSelectGuide") and (player.level or 1) < ns.Levels.MAX_LEVEL then
		local suggested = Engine.StartingGuide()
		add(suggested)
		if suggested then Own.opened[suggested] = true end
		local g = suggested and Guides.Get(suggested)
		local from = g and choiceOffering(suggested)
		if from and routesTable()[from.id] == nil and (player.level or 1) <= (Guides.Levels(g, player.faction) or 1) + 1 then offerFrom = from.id end
	end
	if #ids == 0 then
		persist()
		return
	end
	for i = 1, #ids do
		tabs[i] = restoredTab(Guides.Get(ids[i]))
		if ids[i] == activeId then activeIndex = i end
	end
	if activeIndex == 0 then activeIndex = 1 end

	s.offers = nil
	useActive()
	persist()
	tabsDirty = true
	ns.Fire("GUIDE_CHANGED", guide.id)
	evaluate()
	if offerFrom then ns.Fire("ROUTE_CHOICE", offerFrom) end
end)




ns.On("PACKS_CHANGED", function()
	if not ns.IsLoggedIn() then return end
	sync()




	local replacedActive, replaced = false, false
	for i = 1, #tabs do
		local g = Guides.Get(tabs[i].guide.id)
		if g and g ~= tabs[i].guide then
			tabs[i] = restoredTab(g)
			replaced = true
			if i == activeIndex then replacedActive = true end
		end
	end
	if replaced then
		tabsDirty = true
		useActive()
		persist()
		if replacedActive then ns.Fire("GUIDE_CHANGED", guide.id) end
		evaluate()
	end



	local activeTab, activeGone, before = tabs[activeIndex], false, 0
	local gone = {}
	for i = #tabs, 1, -1 do
		local id = tabs[i].guide.id
		if not Guides.Get(id) then
			if i == activeIndex then activeGone = true elseif i < activeIndex then before = before + 1 end
			table.insert(gone, 1, { id = id, at = i })
			table.remove(tabs, i)
		end
	end
	if #gone > 0 then
		for _, t in ipairs(gone) do rememberAbsent(t.id, t.at) end
		tabsDirty = true
		if activeGone then
			activeIndex = math.min(activeIndex - before, #tabs)
		else
			for i = 1, #tabs do
				if tabs[i] == activeTab then activeIndex = i end
			end
		end
		useActive()
		persist()
		if activeGone then announceActive() end
		evaluate()
	end
	local back = {}
	for _, a in ipairs(absent) do
		if Guides.Get(a.id) then back[#back + 1] = { id = a.id, at = a.at } end
	end
	if #back == 0 then return end
	local activeTab = tabs[activeIndex]
	local opened = false
	for _, b in ipairs(byPlace(back)) do
		if #tabs >= MAX_TABS then break end
		if not tabIndexOf(b.id) then
			table.insert(tabs, math.min(math.max(b.at, 1), #tabs + 1), restoredTab(Guides.Get(b.id)))
			opened = true
		end
	end
	if not opened then
		persist()
		return
	end
	tabsDirty = true
	activeIndex = 1
	for i = 1, #tabs do
		if tabs[i] == activeTab then activeIndex = i end
	end
	useActive()
	persist()
	if not activeTab then announceActive() end
	evaluate()
end)




ns.On("PACKS_CHANGED", function()
	if ns.IsLoggedIn() then Own.takePendingOffer() end
end)
