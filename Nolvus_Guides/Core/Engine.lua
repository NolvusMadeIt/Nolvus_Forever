local ADDON, ns = ...

local type, ipairs, tostring, pairs = type, ipairs, tostring, pairs
local L = ns.L
local Guides = ns.Guides

ns.RegisterDefaults("behavior", {
	autoAccept = true,
	autoTurnin = true,
	guideEnd = "ask",
	autoSelectGuide = true,
	skipGrey = false,
	deathskips = false,
	warnClosing = false,
	closeSkipped = true,
	spokenDelay = true,
	routeChoice = "ask",
	trainReminder = "2",
	offerClassQuests = true,
	groupQuests = "ask",
	suggestFrom = "guides",
	whileHere = true,
	whileHereRadius = 180,
	whileHereTurnins = true,
	whileHereSound = true,
})

ns.OnInit(function()
	local b = ns.DB().settings.behavior
	if type(b) == "table" then b.autoNextGuide = nil end
end)

local outleveled = {}

local Engine = {}
ns.Engine = Engine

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
Own.passedLead = setmetatable({}, { __mode = "k" })

local function Compat() return ns.Compat end

---------------------------------------------------------------------------
-- Live state helpers
---------------------------------------------------------------------------

local function refreshPlayer()
	player = Compat().GetPlayerInfo()
	if levelSeen > (player.level or 0) then player.level, player.xp = levelSeen, 0 end
end

local function stepApplies(step)
	if Guides.Matches(step.only, player) and (step.when == nil or Own.whenHolds(step)) then return not Own.travelLeft(step) end
	return Own.stepHeld(step)
end

Own.logMemo = {}
function Own.inLog(q)
	local v = Own.logMemo[q]
	if v == nil then
		v = Compat().IsOnQuest(q) and true or false
		Own.logMemo[q] = v
	end
	return v
end

Own.heldMemo = setmetatable({}, { __mode = "k" })
function Own.questHeld(q)
	return q ~= nil and Own.inLog(q) and not Own.questSkipped(q)
end
Own.ownQuestsMemo = setmetatable({}, { __mode = "k" })
function Own.ownQuests(g)
	local key = player and ((player.class or "") .. "/" .. (player.race or "") .. "/" .. (player.faction or "") .. "/" .. tostring(player.level or "")) or ""
	local m = Own.ownQuestsMemo[g]
	if m and m.key == key then return m.set end
	local set = {}
	for _, st in ipairs(g.steps or {}) do
		if st.only == nil or (player and Guides.Matches(st.only, player)) then
			for _, goal in ipairs(st.goals) do
				if goal.quest then set[goal.quest] = true end
			end
		end
	end
	Own.ownQuestsMemo[g] = { key = key, set = set }
	return set
end
function Own.stepHeld(step)
	local v = Own.heldMemo[step]
	if v ~= nil then return v end
	v = false
	local own = step.only ~= nil and guide and Own.ownQuests(guide) or nil
	for _, goal in ipairs(step.goals) do
		local t = goal.t
		if goal.quest and t ~= "abandon" and t ~= "note" and Own.questHeld(goal.quest)
			and not (own and own[goal.quest]) then v = true break end
	end
	Own.heldMemo[step] = v
	return v
end

Own.donePos, Own.doneNeg, Own.posAt, Own.chainMemo = {}, {}, 0, {}
function Own.forgetDone(all)
	Own.doneNeg, Own.chainMemo = {}, {}
	Own.logMemo, Own.heldMemo, Own.progMemo = {}, setmetatable({}, { __mode = "k" }), {}
	if all then Own.donePos, Own.posAt = {}, GetTime() end
end
local function questDone(q)
	if turnedIn[q] or Own.donePos[q] then return true end
	if Own.doneNeg[q] then return false end
	if Compat().IsQuestCompleted(q) then
		if GetTime() - Own.posAt > 60 then Own.donePos, Own.posAt = {}, GetTime() end
		Own.donePos[q] = true
		return true
	end
	Own.doneNeg[q] = true
	return false
end

function Own.chainIndex()
	if Own.chains then return Own.chains end
	if Own.chainsBuilding or type(ns.QuestLines) ~= "table" then return nil end
	Own.chainsBuilding = true
	local idx, chunks, c = {}, ns.QuestLines, 0
	local function step()
		for _ = 1, 2 do
			c = c + 1
			local chunk = chunks[c]
			if not chunk then
				Own.chains, Own.chainsBuilding = idx, nil
				Own.forgetDone()
				if Engine.RequestUpdate then Engine.RequestUpdate() end
				return
			end
			for list in string.gmatch(chunk, "[^;]+") do
				local line, n = {}, 0
				for q in string.gmatch(list, "%d+") do
					n = n + 1
					q = tonumber(q)
					line[n] = q
					local at = idx[q]
					if not at then at = {} idx[q] = at end
					at[#at + 1] = line
					at[#at + 1] = n
				end
			end
		end
		ns.After(0, step)
	end
	if ns.After then ns.After(0, step) else while not Own.chains do step() end end
	return nil
end

function Own.chainPassed(q)
	local m = Own.chainMemo
	local v = m[q]
	if v ~= nil then return v end
	v = false
	local idx = Own.chainIndex()
	local at = idx and idx[q]
	if at and not questDone(q) and not Compat().IsOnQuest(q) then
		local C = Compat()
		for i = 1, #at, 2 do
			local line = at[i]
			for j = at[i + 1] + 1, #line do
				local later = line[j]
				if questDone(later) or C.IsOnQuest(later) then v = true break end
			end
			if v then break end
		end
	end
	m[q] = v
	return v
end

local function missingPre(goal)
	if type(goal.preAll) == "table" then
		for _, q in ipairs(goal.preAll) do
			if not questDone(q) then return q end
		end
	end
	if type(goal.pre) == "table" and #goal.pre > 0 then
		for _, q in ipairs(goal.pre) do
			if questDone(q) then return nil end
		end
		return goal.pre[1]
	end
	return nil
end

local chainNeedsCache = setmetatable({}, { __mode = "k" })
function Own.chainOf(g)
	local c = chainNeedsCache[g]
	if c and c.chain then
		local stale = false
		for _, o in ipairs(c.open) do
			if Own.optionClosed(o.from, o.id) then
				stale = true
				break
			end
		end
		if not stale then return c.chain end
		c = nil
	end
	if not c then
		c = {}
		chainNeedsCache[g] = c
	end
	local open = {}
	local pres, accepts = {}, {}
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
				if not Own.optionClosed(cur, id) then
					if cur.nextWhen and cur.nextWhen[id] then open[#open + 1] = { from = cur, id = id } end
					local nxt = Guides.Get(id)
					if nxt then queue[#queue + 1] = nxt end
				end
			end
		end
	end
	c.chain, c.open = { accepts = accepts, pres = pres }, open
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

local function chainNeeds(g, level)
	local chain = Own.chainOf(g)
	local c = chainNeedsCache[g]
	local set = c[level]
	if set then return set end
	local open = {}
	for _, goal in ipairs(chain.accepts) do
		if not Own.isGrey(goal, level) then open[#open + 1] = goal end
	end
	set = Own.needsFrom(chain.pres, open)
	c[level] = set
	return set
end

function Own.isGrey(goal, level)
	local C = Compat()
	local qlvl = tonumber(goal.qlvl)
	if qlvl then return C.IsQuestTrivial(qlvl, level) end
	return goal.quest ~= nil and C.IsQuestTrivialByID ~= nil and C.IsQuestTrivialByID(goal.quest) or false
end

function Own.everyStep(g)
	return g ~= nil and not (g.category == nil or g.category == "Leveling")
end

local function greyNeed(goal)
	if not (goal.t == "accept" or goal.direct) or not goal.quest or not ns.Get("behavior.skipGrey") or Own.everyStep(guide) then return nil end
	local C = Compat()
	local level = player.level or 1
	if not Own.isGrey(goal, level) then return nil end
	local q = goal.quest
	if C.IsOnQuest(q) or questDone(q) then return nil end
	return chainNeeds(guide, level)[q] or false
end

function Own.branchAccepts(g)
	if type(g.id) ~= "string" or not g.id:find("/nolv/", 1, true) then return {} end
	local follows, anyAlt = {}, false
	for _, step in ipairs(g.steps) do
		for _, goal in ipairs(step.goals) do if goal.alt then anyAlt = true break end end
		if type(step.when) == "table" then
			for _, p in ipairs(step.when) do
				if p.k == "onquest" and not p.neg and type(p.q) == "table" and #p.q == 1 then follows[p.q[1]] = true end
			end
		end
	end
	local out = {}
	if not next(follows) and not anyAlt then return out end
	for _, step in ipairs(g.steps) do
		local group
		for gi, goal in ipairs(step.goals) do
			if goal.t == "accept" and goal.quest and follows[goal.quest] and not goal.optional then
				group = group or {}
				group[#group + 1] = { goal, gi }
			end
		end
		if group and #group > 1 then
			for _, e in ipairs(group) do out[e[1]] = group end
		end
		local alts
		for gi, goal in ipairs(step.goals) do
			if goal.alt and not out[goal] then
				alts = alts or {}
				alts[#alts + 1] = { goal, gi }
			end
		end
		if alts and #alts > 1 then
			for _, e in ipairs(alts) do out[e[1]] = alts end
		end
	end
	return out
end

local NONE = {}
local layoutCache = setmetatable({}, { __mode = "k" })
local function layoutOf(g)
	local l = layoutCache[g]
	if l then return l end
	l = { stepOf = {}, accepts = {}, turnins = {}, abandons = {} }
	l.branch = Own.branchAccepts(g)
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
		end
	end
	layoutCache[g] = l
	return l
end

local function orphaned(goal)
	local q = goal.quest
	if not q or goal.t == "accept" or goal.t == "abandon" or goal.direct or not guide then return false end
	local C = Compat()
	if C.IsOnQuest(q) or questDone(q) then return false end
	if Own.chainPassed(q) then return true end
	local l = layoutOf(guide)
	local s = l.stepOf[goal]
	if not s then return false end
	local skipped = ns.CharState().skipped[guide.id]
	for _, a in ipairs(l.accepts[q] or NONE) do
		if a.s <= s and not a.goal.optional and not (skipped and skipped[a.s])
			and stepApplies(a.step) and Guides.Matches(a.goal.only, player) and not Own.barred(a.goal) and greyNeed(a.goal) ~= false then
			return false
		end
	end
	return true
end

local function goalApplies(goal)
	local held = goal.quest and Own.questHeld(goal.quest)
	if not held and (not Guides.Matches(goal.only, player) or Own.barred(goal)) then return false end
	if goal.when and not held then
		for _, p in ipairs(goal.when) do
			if not Own.predicateHolds(p) then return false end
		end
	end
	if goal.lv and not (ns.Leveling and ns.Leveling.Test(goal.lv)) then return false end
	if goal.t == "die" and not Own.deathskips() then return false end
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

function Own.travelLeft(step)
	local anyQuest, gated = false, false
	for _, goal in ipairs(step.goals) do
		if goal.quest and goal.t ~= "note" then
			anyQuest = true
			if goal.when or goal.only then gated = true end
		elseif goal.t ~= "note" and goal.t ~= "goto" then
			return false
		end
	end
	if not (anyQuest and gated) then return false end
	for _, goal in ipairs(step.goals) do
		if goal.quest and goal.t ~= "note" and goalApplies(goal) then return false end
	end
	return true
end

Own.leftOut = {}
Own.passedWhole, Own.placedThrough, Own.placedChain = {}, {}, {}
Own.passedNow = {}
Own.removed = {}
Own.waitStart = setmetatable({}, { __mode = "k" })
Own.opened = {}
Own.chainSeen = {}

local unavailable = {}
Own.offered = {}
Own.preMarks = setmetatable({}, { __mode = "k" })

function Own.questSkipped(q)
	local list = ns.CharState().skippedQuests
	return type(list) == "table" and list[q] == true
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

local function unavailableFor(goal, depth)
	local q = goal.quest
	if not q then return nil end
	if Own.questSkipped(q) and not questDone(q) then return Own.skipMark(goal) end
	local C = Compat()
	if C.IsOnQuest(q) or questDone(q) then return nil end
	local own = goal.t == "accept"
	local list = not own and guide and layoutOf(guide).accepts[q] or NONE
	for i = 1, own and 1 or #list do
		local a = own and goal or list[i].goal
		if type(a.closedBy) == "table" then
			for _, by in ipairs(a.closedBy) do
				if C.IsOnQuest(by) or questDone(by) then
					local u = unavailable[q]
					if not (u and u.reason == "closed" and u.accept == a and u.by == by) then
						u = { reason = "closed", accept = a, by = by }
						unavailable[q] = u
					end
					return u
				end
			end
		end
	end
	local u = unavailable[q]
	if u and u.reason == "closed" then
		unavailable[q] = nil
		u = nil
	end
	if u or Own.offered[q] or (depth or 0) > 8 then return u end
	for i = 1, own and 1 or #list do
		local a = own and goal or list[i].goal
		local pre = (a.pre or a.preAll) and Own.preBlocked(a, depth)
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
	if step.along or not step.when then return nil end
	for _, p in ipairs(step.when) do
		if p.k == "group" and Own.groupAnswer(p.q) == nil and Own.groupOpen(step, p.q) then return p.q end
	end
	return nil
end

function Own.groupOpen(step, q)
	local C = Compat()
	if questDone(q) or Own.questSkipped(q) then return false end
	if C.IsOnQuest(q) then return true end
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

do
	local Cond = {}
	ns.Cond = Cond
	local NOPE = {}
	local RACES = { "nightelf", "dwarf", "human", "gnome", "draenei", "worgen", "orc", "troll", "scourge", "tauren", "bloodelf", "goblin", "pandaren", "dracthyr", "skyborne" }
	local CLASSES = { "warrior", "paladin", "hunter", "rogue", "priest", "deathknight", "shaman", "mage", "warlock", "monk", "druid", "demonhunter", "evoker" }
	local STANDINGS = { Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
	local WEAPONS = { SWORD = 43, TH_SWORD = 55, AXE = 44, TH_AXE = 172, MACE = 54, TH_MACE = 160, DAGGER = 173, TH_STAFF = 136, TH_POLE = 229,
		FIST = 473, BOW = 45, CROSSBOW = 226, GUN = 46, THROWN = 176, WAND = 228, DUALWIELD = 118 }
	local SKILLS = { lockpicking = 633 }
	local PETS = { felhunter = 417, voidwalker = 1860, succubus = 1863, imp = 416 }
	local SAME_FACTION = { ["Darkspear Trolls"] = 530 }

	local charKey
	local function state()
		if not charKey then
			local name = UnitName and UnitName("player")
			local realm = GetRealmName and GetRealmName()
			if type(name) ~= "string" or name == "" then return ns.CharState().cond or {} end
			charKey = name .. "-" .. tostring(realm or "")
		end
		local db = ns.DB()
		if type(db.cond) ~= "table" then db.cond = {} end
		local c = db.cond[charKey]
		if type(c) ~= "table" then
			local old = ns.CharState().cond
			c = type(old) == "table" and old or {}
			db.cond[charKey] = c
			ns.CharState().cond = nil
		end
		if type(c.flags) ~= "table" then c.flags = {} end
		if type(c.recipes) ~= "table" then c.recipes = {} end
		if type(c.scanned) ~= "table" then c.scanned = {} end
		if type(c.taxi) ~= "table" then c.taxi = {} end
		return c
	end
	Cond.State = state

	local function C() return ns.Compat end

	local function ids(list, fn)
		for i = 1, #list do
			local v = list[i]
			local n = tonumber(v)
			if n then
				if fn(n) then return true end
			elseif type(v) == "string" then
				local q, o = v:match("^(%d+)/(%d+)$")
				local a, b = v:match("^(%d+)%-(%d+)$")
				if q then
					if fn(tonumber(q), tonumber(o)) then return true end
				elseif a then
					for k = tonumber(a), tonumber(b) do
						if fn(k) then return true end
					end
				end
			end
		end
		return false
	end

	local function questDone(q, o)
		local c = C()
		if c.IsQuestCompleted(q) then return true end
		if o then
			if not c.IsOnQuest(q) then return false end
			if c.IsQuestReadyForTurnIn(q) then return true end
			local objs = c.GetQuestObjectives(q)
			local obj = objs and objs[o]
			return obj ~= nil and obj.finished == true
		end
		return false
	end

	local function skillRank(name)
		local c = C()
		local key = type(name) == "string" and (WEAPONS[name] or SKILLS[name:lower()]) or name
		local rank, max = c.GetSkillRank(key)
		if not rank and key ~= name then rank, max = c.GetSkillRank(name) end
		return rank or 0, max or 0
	end

	local factionIds
	local function factionId(name)
		if SAME_FACTION[name] then return SAME_FACTION[name] end
		if not factionIds then
			factionIds = {}
			local c = C()
			for id = 1, 3000 do
				local ok, standing, _, _, _, fname = pcall(c.GetFactionStanding, id)
				if ok and standing and type(fname) == "string" and factionIds[fname] == nil then factionIds[fname] = id end
			end
		end
		return factionIds[name]
	end
	local function repOf(name)
		local id = factionId(name)
		if not id then return 4, 0, 0 end
		local standing, val, min = C().GetFactionStanding(id)
		if not standing then return 4, 0, 0 end
		return standing, val or 0, min or 0
	end

	local function aura(spell, texture, count)
		local U = C_UnitAuras
		if spell and U and U.GetPlayerAuraBySpellID then
			local ok, a = pcall(U.GetPlayerAuraBySpellID, spell)
			if ok and a then return math.max(tonumber(a.applications) or 0, 1) >= (count or 1) end
			if ok then return false end
		end
		local get = U and U.GetAuraDataByIndex
		if not get then return false end
		local stacks = 0
		for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
			for i = 1, 50 do
				local ok, a = pcall(get, "player", i, filter)
				if not ok or not a then break end
				if (texture and a.icon == texture) or (spell and a.spellId == spell) then
					local n = tonumber(a.applications) or 0
					if not count or n >= count then return true end
					stacks = stacks + n
					if stacks >= count then return true end
				end
			end
		end
		return false
	end

	local function season(want)
		local S = C_Seasons
		if not (S and S.HasActiveSeason and S.GetActiveSeason) then return false end
		local ok, has = pcall(S.HasActiveSeason)
		if not (ok and has) then return false end
		local id = S.GetActiveSeason()
		for i = 1, #want do
			if want[i] ~= nil and id == want[i] then return true end
		end
		return false
	end

	local function hardcore()
		local R = C_GameRules
		if R and R.IsHardcoreActive then
			local ok, on = pcall(R.IsHardcoreActive)
			if ok and on then return true end
		end
		local E = Enum and Enum.SeasonID or NOPE
		return season({ E.Hardcore, E.FreshHardcore })
	end

	local function playerMap()
		local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
		return map
	end

	local F = {}
	function F.completedq(...)
		return ids({ ... }, questDone)
	end
	function F.completedallq(...)
		local list = { ... }
		for i = 1, #list do
			if not ids({ list[i] }, questDone) then return false end
		end
		return true
	end
	function F.haveq(...)
		return ids({ ... }, function(q) return C().IsOnQuest(q) and true or false end)
	end
	function F.readyq(...)
		return ids({ ... }, function(q) return C().IsOnQuest(q) and C().IsQuestReadyForTurnIn(q) and true or false end)
	end
	function F.itemcount(...)
		local n = 0
		for _, id in ipairs({ ... }) do n = n + (C().GetItemCount(id) or 0) end
		return n
	end
	function F.itembanked(...)
		local n = 0
		for _, id in ipairs({ ... }) do n = n + (C().GetItemCount(id, true) or 0) - (C().GetItemCount(id) or 0) end
		return n
	end
	function F.skill(name) return (skillRank(name)) end
	function F.skillmax(name) local _, max = skillRank(name) return max end
	function F.weaponskill(name) return (skillRank(name)) end
	function F.hasprof(name, min)
		local rank = skillRank(name)
		return rank > 0 and rank >= (tonumber(min) or 1)
	end
	function F.hasprofunscanned(name)
		if skillRank(name) <= 0 then return false end
		return not state().scanned[tostring(name):lower()]
	end
	function F.knowsrecipe(id)
		id = tonumber(id)
		if not id then return false end
		local s = state()
		if s.recipes[id] then return true end
		local c = C()
		if (c.IsPlayerSpell and c.IsPlayerSpell(id) == true) or (c.IsSpellKnown and c.IsSpellKnown(id)) then
			s.recipes[id] = true
			return true
		end
		return false
	end
	function F.knowspell(id)
		return C().IsSpellKnown(id) or C().IsPlayerSpell(id) == true
	end
	function F.rep(name) return (repOf(name)) end
	function F.repval(name, base)
		base = STANDINGS[base] or tonumber(base) or 4
		local standing, val, min = repOf(name)
		if standing < base then return -99999 end
		if standing > base then return 99999 end
		return val - min
	end
	function F.discountgold(name, amount)
		local standing = repOf(name)
		local need = tonumber(amount) or 0
		if standing >= 6 then need = need * 0.9 end
		return C().GetMoney() >= need
	end
	function F.hasbuff(query, count)
		local spell = tonumber(query) or tonumber(tostring(query):match("spell:(%d+)"))
		local texture = not spell and tonumber(tostring(query):match("texture:(%d+)")) or nil
		if not (spell or texture) then return false end
		Cond.auraAsked = true
		return aura(spell, texture, tonumber(count))
	end
	function F.selfmade() Cond.auraAsked = true return aura(431567) end
	function F.hardcore() return hardcore() end
	function F.seasonofdiscovery()
		local E = Enum and Enum.SeasonID or NOPE
		return season({ E.SeasonOfDiscovery or 2 })
	end
	function F.isdead() return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") and true or false end
	function F.indoors() return C().IsIndoors() and true or false end
	function F.equipped(id)
		local fn = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
		return fn and fn(id) and true or false
	end
	function F.subzone(name, area)
		local t = GetMinimapZoneText and GetMinimapZoneText() or ""
		if t == name then return true end
		local local_ = area and C().GetAreaName(area)
		return local_ ~= nil and t == local_
	end
	function F.zone(name, id)
		local map = playerMap()
		if id and map == id then return true end
		local info = map and C_Map.GetMapInfo(map)
		return info ~= nil and info.name == name
	end
	function F.dist(map, x, y)
		local c = C()
		local pc, px, py = c.GetPlayerWorldPosition()
		local tc, tx, ty = c.MapToWorld(map, x, y)
		if not (pc and tc and pc == tc and px and tx) then return 9999 end
		local dx, dy = px - tx, py - ty
		return math.sqrt(dx * dx + dy * dy)
	end
	function F.guideflag(name) return state().flags[name] == true end
	function F.raceclass(fit)
		local p = C().GetPlayerInfo()
		local race, class, faction = tostring(p.race or ""):upper(), tostring(p.class or ""):upper(), tostring(p.faction or ""):upper()
		fit = tostring(fit):upper()
		local neg = fit:sub(1, 1) == "!"
		if neg then fit = fit:sub(2) end
		fit = fit:gsub("UNDEAD", "SCOURGE")
		local r = race == fit or class == fit or faction == fit or (race .. " " .. class) == fit
		if neg then return not r end
		return r
	end
	function F.warlockpet(id)
		if type(id) == "string" then id = PETS[id:lower()] end
		local guid = UnitGUID and UnitGUID("pet")
		local npc = type(guid) == "string" and tonumber((select(6, strsplit("-", guid)))) or nil
		return npc ~= nil and npc == id
	end
	function F.bankseen()
		local s = state()
		if s.bank == true then return true end
		if Cond.BankReadable() then
			s.bank = true
			return true
		end
		return false
	end
	function F.taxiknown()
		local map = playerMap()
		local cont = map and C().GetContinentMap(map)
		if not cont then return true end
		local s = state()
		if s.taxi[cont] == true then return true end
		if Cond.TaxiReadable(cont) then
			s.taxi[cont] = true
			return true
		end
		return false
	end
	function F.talentbuild() return Cond.TalentsChosen() end
	function F.auctionscanned(minutes)
		Cond.auctionAsked = true
		local at = tonumber(state().auction)
		if not at then return false end
		minutes = tonumber(minutes)
		if not minutes then return true end
		return (time() - at) <= minutes * 60
	end

	local env = {}
	for k, v in pairs(F) do env[k] = v end
	for k, v in pairs(STANDINGS) do env[k] = v end
	local function refresh()
		local p = C().GetPlayerInfo()
		local race = tostring(p.race or ""):lower()
		local class = tostring(p.class or ""):lower()
		local faction = tostring(p.faction or ""):lower()
		for _, r in ipairs(RACES) do env[r] = race == r end
		env.undead = env.scourge
		for _, c in ipairs(CLASSES) do env[c] = class == c end
		for _, f in ipairs({ "alliance", "horde", "neutral" }) do env[f] = faction == f end
		local level = tonumber(p.level) or 1
		local max = tonumber(p.xpMax) or 0
		if max > 0 then level = level + (tonumber(p.xp) or 0) / max end
		env.level = level
		env.intlevel = math.floor(level)
		env.walking = not (IsFlying and IsFlying())
	end
	setmetatable(env, { __index = function(t, k)
		local v = rawget(t, type(k) == "string" and k:lower() or k)
		if v ~= nil then return v end
		return _G[k]
	end })

	local compiled = {}
	function Cond.Eval(src)
		if type(src) ~= "string" then return nil end
		local fn = compiled[src]
		if fn == nil then
			fn = loadstring("return (" .. src .. ")", "=cond") or false
			if fn then setfenv(fn, env) end
			compiled[src] = fn
		end
		if not fn then return nil end
		refresh()
		local ok, v = pcall(fn)
		if not ok then return nil end
		return v and true or false
	end

	function Cond.SetFlag(name, on)
		if type(name) ~= "string" or name == "" then return end
		state().flags[name] = on and true or nil
	end

	function Cond.ScanTrade()
		local T = C_TradeSkillUI
		if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return end
		if T.IsTradeSkillReady and not T.IsTradeSkillReady() then return end
		if (T.IsTradeSkillGuild and T.IsTradeSkillGuild()) or (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) then return end
		local info = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
		local name = info and (info.professionName or info.parentProfessionName)
		local s = state()
		local list = T.GetAllRecipeIDs()
		if type(list) ~= "table" then return end
		for _, id in ipairs(list) do
			local r = T.GetRecipeInfo(id)
			if r and r.learned then s.recipes[id] = true end
		end
		if type(name) == "string" and name ~= "" then s.scanned[name:lower()] = true end
	end

	function Cond.SawTaxi()
		local map = playerMap()
		local cont = map and C().GetContinentMap(map)
		if cont then state().taxi[cont] = true end
	end
	function Cond.SawBank() state().bank = true end

	function Cond.BankReadable()
		local B = C_Container
		local slots = B and B.GetContainerNumSlots and B.GetContainerNumSlots(BANK_CONTAINER or -1)
		if not slots and GetContainerNumSlots then slots = GetContainerNumSlots(BANK_CONTAINER or -1) end
		return type(slots) == "number" and slots > 0
	end

	function Cond.TaxiReadable(cont)
		local T = C_TaxiMap
		if not (T and T.GetTaxiNodesForMap) then return false end
		if T.ShouldMapShowTaxiNodes then
			local ok, show = pcall(T.ShouldMapShowTaxiNodes, cont)
			if not (ok and show) then return false end
		end
		local ok, nodes = pcall(T.GetTaxiNodesForMap, cont)
		if not (ok and type(nodes) == "table") then return false end
		for _, n in ipairs(nodes) do
			if type(n) == "table" and type(n.isUndiscovered) == "boolean" then return true end
		end
		return false
	end

	function Cond.TalentsChosen()
		local T = ns.Talents
		if T and T.Choice then
			local ok, pick = pcall(T.Choice)
			if ok and pick and pick ~= "auto" then return true end
		end
		if not (GetNumTalentTabs and GetTalentTabInfo) then return false end
		local okTabs, tabs = pcall(GetNumTalentTabs)
		if not okTabs then return false end
		for tab = 1, tonumber(tabs) or 0 do
			local r = { pcall(GetTalentTabInfo, tab) }
			if r[1] then
				local spent = type(r[4]) == "number" and r[4] or (type(r[6]) == "number" and r[6]) or 0
				if spent > 0 then return true end
			end
		end
		return false
	end

	local scanAsked = false
	function Cond.AuctionOpened()
		if not Cond.auctionAsked or (ns.Get and ns.Get("qol.auctionScan") == false) then return end
		local A = C_AuctionHouse
		if A and A.ReplicateItems then
			scanAsked = true
			pcall(A.ReplicateItems)
		elseif QueryAuctionItems and CanSendAuctionQuery then
			local ok, _, all = pcall(CanSendAuctionQuery)
			if ok and all then
				scanAsked = true
				pcall(QueryAuctionItems, "", nil, nil, 0, false, -1, true)
			end
		end
	end
	function Cond.AuctionResults()
		if not scanAsked then return end
		scanAsked = false
		state().auction = time()
	end
	function Cond.AuctionClosed() scanAsked = false end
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
	elseif k == "lv" then
		ok = ns.Leveling ~= nil and ns.Leveling.Test(p.e)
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
		ok = p.map ~= nil and Engine.DungeonChosen(p.map)
	elseif k == "done" then
		ok = Own.labelDone(p.label)
	elseif k == "skill" then
		ok = (C.GetSkillRank and C.GetSkillRank(p.skillLine or p.name) or 0) >= p.n
	elseif k == "cooldown" then
		ok = Own.onCooldown(p)
	elseif k == "knows" then
		ok = C.IsSpellKnown(p.spell) or C.IsPlayerSpell(p.spell) == true
	elseif k == "indoors" then
		local inside = C.IsIndoors and C.IsIndoors()
		if inside ~= nil then
			ok = (p.on and inside) or ((not p.on) and (not inside))
		end
	elseif k == "vehicle" then
		local inside = (C.IsInVehicle and C.IsInVehicle()) or C.IsOnTaxi()
		if p.taxi then inside = C.IsOnTaxi() end
		ok = (p.on and inside) or ((not p.on) and (not inside))
	elseif k == "or" then
		for _, q in ipairs(p.ps or NONE) do
			if Own.predicateHolds(q) then ok = true break end
		end
	elseif k == "all" then
		ok = p.only == nil or Guides.Matches(p.only, player)
		if ok then
			for _, q in ipairs(p.ps or NONE) do
				if not Own.predicateHolds(q) then ok = false break end
			end
		end
	elseif k == "x" then
		local r = Own.exprValue(p)
		if r == nil then return not Own.inDone end
		ok = r
	elseif k == "group" then
		local answer = Own.groupAnswer(p.q)
		if answer == nil then return true end
		ok = answer == "do"
	end
	if p.neg then return not ok end
	return ok
end

Own.inDone = false
Own.exprCache, Own.exprGen = {}, -1
function Own.exprValue(p)
	if Own.exprGen ~= generation then Own.exprCache, Own.exprGen = {}, generation end
	local src = p.src
	local hit = Own.exprCache[src]
	if hit ~= nil then
		if hit == "nil" then return nil end
		return hit
	end
	local r = ns.Cond and ns.Cond.Eval(src)
	Own.exprCache[src] = r == nil and "nil" or r
	return r
end

function Own.whenFails(step)
	for _, p in ipairs(step.when or NONE) do
		if not Own.predicateHolds(p) then return p end
	end
	return nil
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
	local map = Own.stepNumbers[guide]
	if not map then
		map = {}
		for s, st in ipairs(guide.steps) do map[st] = s end
		Own.stepNumbers[guide] = map
	end
	return map[step]
end

function Own.whenHolds(step)
	local s = Own.stepNumber(step)
	if s then
		local state = ns.CharState()
		local held, skipped = state.when[guide.id], state.skipped[guide.id]
		if (held and held[s]) or (skipped and skipped[s]) then return true end
	end
	return Own.whenFails(step) == nil
end

function Own.latchWhen(s)
	local step = guide.steps[s]
	if not logReady or not (step and step.when) or not Guides.Matches(step.only, player) then return end
	local state = ns.CharState()
	local held, skipped = state.when[guide.id], state.skipped[guide.id]
	if (held and held[s]) or (skipped and skipped[s]) then return end
	local field = (Own.whenFails(step) == nil or Own.stepHeld(step)) and "when" or "skipped"
	local t = state[field][guide.id]
	if not t then
		t = {}
		state[field][guide.id] = t
	end
	t[s] = true
end

Own.caughtUp = setmetatable({}, { __mode = "k" })
function Own.latchCaughtUp(passed)
	if not logReady or Own.caughtUp[guide] then return end
	Own.caughtUp[guide] = true
	for s = 1, passed do Own.latchWhen(s) end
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

local function fpKnown(goal)
	if goal.node then
		local taxi = ns.CharState().flags.taxi
		return type(taxi) == "table" and taxi[goal.node] == true
	end
	local want = goal.location:lower()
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
			if not questDone(p) and not Own.inLog(p) and not Own.coming(p, depth) then return p end
		end
	end
	local any = a.pre
	if type(any) == "table" and #any > 0 then
		-- (a prerequisite in the quest log counts: a breadcrumb the guide never turns in is handed in
		-- at the giver, then the follow-up is offered)
		for _, p in ipairs(any) do
			if questDone(p) or Own.inLog(p) or Own.coming(p, depth) then return nil end
		end
		return any[1]
	end
	return nil
end

function Own.coming(p, depth)
	local state = ns.CharState()
	local skipped, manual = state.skipped[guide.id], state.manual[guide.id]
	local l = layoutOf(guide)
	local turnins, mine = l.turnins[p] or NONE, false
	for _, t in ipairs(turnins) do
		local tg = t.goal
		if stepApplies(t.step) and Guides.Matches(tg.only, player) then
			mine = true
			-- a turn-in behind the live step, its quest not in the log: passed without it, not coming
			-- (a follow-up gated on it stays blocked: e.g. 831 at Gar'Thok when 830's envelope was never had)
			local behind = computed and t.s < computed and not Compat().IsOnQuest(p)
			if not behind and not tg.optional and goalApplies(tg)
				and not (skipped and (skipped[t.s] or skipped[t.key])) and not (manual and manual[t.key])
				and not unavailableFor(tg, (depth or 0) + 1) then
				return true
			end
		end
	end
	if mine then return false end
	local accepts = l.accepts[p] or NONE
	for _, t in ipairs(accepts) do
		if stepApplies(t.step) and Guides.Matches(t.goal.only, player) then return false end
	end
	return #turnins + #accepts > 0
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
function Own.barred(goal)
	local q = goal.quest
	if not (q and guide and Own.otherStart(guide)) then return false end
	local Q = ns.QuestDB
	local r = Q and Q.IsLoaded() and Q.QuestRecord(q)
	if not r then return false end
	return not Q.IsEligible(r, Q.PlayerContext(player, Own.questCtx))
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

local RANK_CAPS = { 75, 150, 225, 300 }
local RANK_NAMES = { apprentice = 1, journeyman = 2, expert = 3, artisan = 4 }
local function rankCap(goal)
	local r = goal.rank
	if type(r) == "string" then r = RANK_NAMES[r:lower()] or tonumber(r) end
	if type(r) ~= "number" then return nil end
	if r <= 4 then return RANK_CAPS[r] end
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
	if t == "achieve" then return not supports("achievement") end
	if t == "craft" then return craftMode(goal) == "manual" end
	return false
end

local contextGen = 0
local picks = setmetatable({}, { __mode = "k" })

local UNMEASURED = 1e9
local PLANNED = 8
local RUN_SPEED = 7
local TOO_HIGH = 3
local function farmSeconds(goal, c)
	local level = player.level or 1
	local lo, hi = level, level
	if type(c.lvl) == "table" then lo, hi = c.lvl[1] or c.lvl.min or level, c.lvl[2] or c.lvl.max or level end
	local gap = lo - level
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
	local need = (goal.count or 1) - (goal.item and Compat().GetItemCount(goal.item) or 0)
	if need < 1 then need = 1 end
	local rate = tonumber(c.rate) or 1
	if rate <= 0 or kpm <= 0 then return UNMEASURED, gap end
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
	local farm = goal.t == "collect" and not goal.quest
	local zoneLevels = ns.Maps and ns.Maps.GetZoneLevels
	local list, tier, cost, extra, order, gap = {}, {}, {}, {}, {}, {}
	local reasonable = false
	for i, c in ipairs(goal.candidates) do
		if Guides.CandidateMatches(c, player) then
			list[#list + 1] = c
			order[c] = i * 1e-6
			if farm then
				extra[c], gap[c] = farmSeconds(goal, c)
				if gap[c] < TOO_HIGH then reasonable = true end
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
			cost[c] = line or ((here and c.map == here.map) and 0 or UNMEASURED)
		end
	end
	if farm and reasonable then
		local kept = {}
		for _, c in ipairs(list) do
			if gap[c] < TOO_HIGH then kept[#kept + 1] = c end
		end
		list = kept
	end
	local function better(a, b)
		if tier[a] ~= tier[b] then return tier[a] < tier[b] end
		if not reasonable and gap[a] ~= gap[b] then return gap[a] < gap[b] end
		return cost[a] + extra[a] + order[a] < cost[b] + extra[b] + order[b]
	end
	table.sort(list, better)
	if here then
		for k = 1, math.min(PLANNED, #list) do
			local c = list[k]
			local s = ns.TravelCost(here, c)
			if s then cost[c] = s end
		end
		table.sort(list, better)
	end
	-- A zone change re-sorts the candidates; the one the arrow is on stays unless another is
	-- clearly better (same tier and well under 60% of its cost), so crossing a subzone border
	-- never swaps the NPC under you.
	local at = #list > 0 and 1 or 0
	local was = p and p.list and p.list[p.i]
	if was and at == 1 and list[1] ~= was then
		for k, c in ipairs(list) do
			if c == was then
				local b = list[1]
				if tier[c] == tier[b] and not (cost[b] + extra[b] < (cost[c] + extra[c]) * 0.6) then at = k end
				break
			end
		end
	end
	p = { list = list, i = at, gen = contextGen, tier = tier }
	picks[goal] = p
	return p
end

local function chosen(goal)
	if not goal.candidates then return nil end
	local p = pickFor(goal)
	return p.list[p.i]
end

local function npcOf(goal)
	local c = chosen(goal)
	local npc, name
	if c then npc, name = c.npc, c.npcName else npc, name = goal.npc, goal.npcName end
	return npc, name and (ns.Names.Npc(npc) or name)
end

local Spots = {
	-- A nearer spawn spot takes over only when it is clearly nearer (40 yd and 40% nearer), the
	-- current one is not close yet, and the last change is a few seconds old: running past or
	-- turning never flips the arrow between two spots.
	SWITCH = 40,
	SHARE = 0.6,
	LOCK = 60,
	HOLD = 6,
	changedAt = setmetatable({}, { __mode = "k" }),
	LEAVE = 4,
	FORGET = 300,
	ABOVE = 1,
	chosen = setmetatable({}, { __mode = "k" }),
	pinned = setmetatable({}, { __mode = "k" }),
	seen = setmetatable({}, { __mode = "k" }),
	world = setmetatable({}, { __mode = "k" }),
}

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
	local now, spread, reach = GetTime(), goal.spread, goal.r or DEFAULT_RADIUS
	local spots = goal.spots
	local cur = Spots.chosen[goal]
	local cap = not moveOn and Spots.cap(goal)
	local lvl = goal.lvl
	if cur and not c and not moveOn then return false end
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
		if spread and curD and curD <= reach + Spots.LEAVE then return false end
	end
	local function fresh(s)
		local t = (spread or moveOn) and Spots.seen[s]
		if not t or now - t > Spots.FORGET then return true end
		if moveOn or not c then return false end
		local d = Spots.edge(goal, s, c, px, py)
		return d ~= nil and d <= reach
	end
	local at = 0
	for i, s in ipairs(spots) do
		if s == cur then at = i end
	end
	local best, bestKey, old, oldT
	for i, s in ipairs(spots) do
		if not (moveOn and s == cur) and (moveOn or not s.alt) and not (cap and (s.lvl or lvl or 0) > cap) then
			if fresh(s) then
				local d = c and Spots.edge(goal, s, c, px, py)
				local key = d or (1e9 + (i - at - 1) % #spots)
				if not bestKey or key < bestKey then best, bestKey = s, key end
			elseif not oldT or Spots.seen[s] < oldT then
				old, oldT = s, Spots.seen[s]
			end
		end
	end
	best = best or old
	local new = cur
	local nearer = curD and bestKey and bestKey < curD - Spots.SWITCH and bestKey < curD * Spots.SHARE and curD > Spots.LOCK
		and now - (Spots.changedAt[goal] or -1e9) >= Spots.HOLD
	if best and (moveOn or not cur or not fresh(cur) or not curD or nearer or (cap and (cur.lvl or lvl or 0) > cap)) then new = best end
	new = new or spots[1]
	if new == cur then return false end
	Spots.chosen[goal] = new
	Spots.changedAt[goal] = now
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

local function posOf(goal)
	local c = chosen(goal)
	if c then return c.map, c.x, c.y, c.f, nil, c.z end
	local s = goal.spots and Spots.get(goal)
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
		or t == "buy" or (t == "collect" and (not goal.quest or Own.bagCollect(goal))) or (t == "craft" and craftMode(goal) == "count")
		or (t == "train" and goal.class == true) or t == "money" or t == "destroy" or t == "wait" or t == "abandon"
		or (t == "task" and goal.doneIf ~= nil)
end

local function checked(s, g)
	local m = ns.CharState().manual[guide.id]
	return m ~= nil and m[Own.key(s, g)] and true or false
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

---------------------------------------------------------------------------
-- Done rules (contract table "Goal fields")
---------------------------------------------------------------------------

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
		local part = goal.t == "complete" and tonumber(goal.count)
		if part and cur and max and part < max then
			if cur >= part then return true, part, part end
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
	local need = goal.count or 1
	local have = Compat().GetItemCount(goal.item)
	return have >= need, have < need and have or need, need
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
	local done = standing >= goal.standing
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
	if not Own.HOLD_LOST then return false end
	local all = ns.CharState().lostQuests
	local mine = all and guide and all[guide.id]
	local upTo = mine and mine[q]
	return upTo ~= nil and s < upTo
end

function Own.laterQuestDone(s, g)
	local goals = guide.steps[s].goals
	for j = g + 1, #goals do
		local later = goals[j]
		local lt = later.t
		local quest = later.quest and (lt == "accept" or lt == "turnin" or lt == "complete" or lt == "kill"
			or lt == "collect" or lt == "interact" or lt == "use" or lt == "talk")
		if quest and not later.optional and goalApplies(later) and goalDone(s, j, later) then return true end
	end
	return false
end

function Own.acceptHeld(s, g, goal)
	if checked(s, g) then return true end
	local q = goal.quest
	return Compat().IsOnQuest(q) or questDone(q) or Own.abandonedByGuide(q, s) or Own.lostHeld(q, s) or Own.chainPassed(q)
end
Own.answeredMemo = {}
function Own.stepAnswered(s)
	local id = guide and guide.id
	local head = id and string.sub(id, 1, 5)
	if head ~= "nolg/" and head ~= "nolt/" then return false end
	local m = Own.answeredMemo
	if m.gen ~= generation or m.guide ~= guide then
		m = { gen = generation, guide = guide }
		Own.answeredMemo = m
	end
	local v = m[s]
	if v ~= nil then return v end
	m[s] = false
	local any, all = false, true
	for g, goal in ipairs(guide.steps[s].goals) do
		if (goal.doneIf or goal.quest) and not goal.optional and goal.t ~= "note" and goalApplies(goal) then
			any = true
			if not goalDone(s, g, goal) then all = false break end
		end
	end
	v = any and all
	m[s] = v
	return v
end

goalDone = function(s, g, goal)
	local t = goal.t
	local C = Compat()
	if checked(s, g) then return true end
	local now = Own.passedNow[guide.id]
	if now and now[Own.key(s, g)] then return true end
	if goal.doneIf then
		local holds = true
		Own.inDone = true
		for _, p in ipairs(goal.doneIf) do
			if not Own.predicateHolds(p) then holds = false break end
		end
		Own.inDone = false
		if holds then return true end
		return not Own.anchoring and s < Own.anchorNow()
	end
	if not Own.anchoring and isManual(goal) and (s < Own.anchorNow() or Own.stepAnswered(s)) then return true end
	if t == "accept" then
		return Own.acceptHeld(s, g, goal)
	elseif t == "turnin" then
		if goal.direct then return (C.IsQuestCompleted(goal.quest) or Own.laterQuestDone(s, g)) and true or false end
		return questDone(goal.quest) and true or false
	elseif t == "complete" then
		if questDone(goal.quest) or C.IsQuestReadyForTurnIn(goal.quest) then return true end
		if goal.future and not C.IsOnQuest(goal.quest) then
			return false
		end
		if goal.oi then
			local d, oc, om = objectiveState(goal)
			if d then return true end
			if goal.count and oc and om then return false, oc, om end
		end
		local cur, max = Own.completeState(goal.quest)
		return false, cur, max
	elseif t == "kill" or t == "interact" or t == "use" then
		if goal.quest then return objectiveState(goal) end
		return Own.laterQuestDone(s, g)
	elseif t == "collect" then
		if goal.quest then
			if not (Own.bagCollect(goal) and C.IsOnQuest(goal.quest)) then return objectiveState(goal) end
			if C.IsQuestReadyForTurnIn(goal.quest) then return true end
			return countState(goal)
		end
		if Own.starterTaken(s, g, goal) then return true end
		return countState(goal)
	elseif t == "buy" then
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
		return inPlace(goal)
	elseif t == "hearth" or t == "fly" then
		if inPlace(goal) then return true end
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
		return fpKnown(goal)
	elseif t == "level" then
		return Own.levelReached(goal.level, goal.frac)
	elseif t == "skill" then
		if isManual(goal) then return false end
		return skillState(goal, goal.level)
	elseif t == "cast" then
		return false
	elseif t == "learn" then
		if isManual(goal) then return false end
		return C.IsSpellKnown(goal.spell)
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

Own.goalDoneSelf = goalDone
goalDone = function(s, g, goal)
	local done, cur, max, label, kind = Own.goalDoneSelf(s, g, goal)
	if done then return done, cur, max, label, kind end
	local group = layoutOf(guide).branch[goal]
	if group then
		for _, e in ipairs(group) do
			if e[1] ~= goal and goalApplies(e[1]) and Own.goalDoneSelf(s, e[2], e[1]) then return true end
		end
	end
	return done, cur, max, label, kind
end

local function blocks(goal)
	return goal.t ~= "note" and not goal.optional
end

function Own.sideVendor(s, goal)
	if goal.t ~= "vendor" then return false end
	for _, other in ipairs(guide.steps[s].goals) do
		if other.t ~= "vendor" and blocks(other) and goalApplies(other) then return true end
	end
	return false
end

function Own.holds(s, goal)
	return blocks(goal) and not Own.sideVendor(s, goal)
end

function Own.goalsDone(s)
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if Own.holds(s, goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(s, g, goal) then return false end
	end
	return not Own.optionalHeld(s)
end

function Own.optionalHeld(s)
	local goals = guide.steps[s].goals
	local held = false
	for g = 1, #goals do
		local goal = goals[g]
		if goalApplies(goal) then
			if Own.holds(s, goal) then return false end
			if not held and goal.optional and not goal.sticky and goal.quest and goal.t ~= "accept" and goal.t ~= "note"
				and Own.questHeld(goal.quest) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then
				held = true
			end
		end
	end
	return held
end

local function stepDone(s)
	if guide.steps[s].along or Own.hearthOnly(guide.steps[s]) then return true end
	if Own.groupPending(guide.steps[s]) then return false end
	return Own.goalsDone(s) or Own.flightPassed(s)
end

Own.asking = {}
function Own.labelDone(label)
	local s = guide and Own.marksOf().labels[label]
	if not s or isSkipped(s) or Own.asking[s] then return false end
	Own.asking[s] = true
	local ok = stepApplies(guide.steps[s]) and Own.goalsDone(s)
	Own.asking[s] = nil
	return ok
end

local function isBagCount(goal)
	return goal.t == "buy" or (goal.t == "collect" and (not goal.quest or Own.bagCollect(goal)))
		or (goal.t == "craft" and craftMode(goal) == "count") or goal.t == "money"
		or goal.t == "abandon" or goal.t == "destroy"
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

Own.WEAK_REACH = 25
local function anchorStep()
	local steps = guide.steps
	local weak
	for s = #steps, 1, -1 do
		local step = steps[s]
		if not step.only then
			for g, goal in ipairs(step.goals) do
				if not goal.only and not goal.optional and isQuestGoal(goal) and goalApplies(goal) then
					local done, cur = goalDone(s, g, goal)
					local q = goal.quest
					if done and goal.t == "accept" and not questDone(q) and Own.inLog(q)
						and not ((cur or 0) > 0) and not Own.questProgress(q) then
						weak = weak or s
					elseif done or (goal.oi and (cur or 0) > 0) then
						if weak and weak - s <= Own.WEAK_REACH then return weak end
						return s
					end
				elseif goal.doneIf and not goal.optional and goalApplies(goal) and stepApplies(step)
					and Own.goalDoneSelf(s, g, goal) and Own.saysProgress(goal) then
					if weak and weak - s <= Own.WEAK_REACH then return weak end
					return s
				end
			end
		end
	end
	return weak or 0
end

Own.progMemo = {}
function Own.questProgress(q)
	local v = Own.progMemo[q]
	if v ~= nil then return v end
	local C = Compat()
	v = C.IsQuestReadyForTurnIn(q) and true or false
	if not v then
		local objs = C.GetQuestObjectives(q)
		for _, o in ipairs(type(objs) == "table" and objs or NONE) do
			if o.finished or (tonumber(o.numFulfilled) or 0) > 0 then v = true break end
		end
	end
	Own.progMemo[q] = v
	return v
end

function Own.holdsByDefault(p)
	if p.neg then return true end
	if p.k == "x" then return true end
	if p.k == "vehicle" or p.k == "indoors" then return not p.on end
	if p.k == "or" then
		for _, q in ipairs(p.ps or NONE) do
			if Own.holdsByDefault(q) then return true end
		end
	end
	return false
end
function Own.saysProgress(goal)
	local idle = false
	for _, p in ipairs(goal.doneIf) do
		if Own.holdsByDefault(p) then idle = true break end
	end
	if not idle then return true end
	local q = goal.quest
	return q ~= nil and (questDone(q) or Own.questProgress(q)) and true or false
end

function Own.anchorNow()
	if Own.anchorGen == generation and Own.anchorGuide == guide then return Own.anchorAt end
	if Own.anchoring then return 0 end
	Own.anchoring = true
	local ok, a = pcall(anchorStep)
	Own.anchoring = nil
	a = ok and a or 0
	Own.anchorGen, Own.anchorGuide, Own.anchorAt = generation, guide, a
	return a
end

function Own.catchUp(anchor, level)
	if guide.maxLevel and level >= guide.maxLevel + 2 then return Own.catchUpPast(level) end
	local out = {}
	if anchor <= 1 then return out end
	local C = Compat()
	local stepOf = layoutOf(guide).stepOf
	local chain = Own.chainOf(guide)
	local function low(goal)
		local qlvl = tonumber(goal.qlvl)
		if qlvl then return qlvl < level - 2 end
		return Own.isGrey(goal, level)
	end
	local worth = {}
	for _, goal in ipairs(chain.accepts) do
		local s = stepOf[goal]
		if not Own.isGrey(goal, level) and not (s and s < anchor and low(goal)) then
			worth[#worth + 1] = goal
		end
	end
	local needs = Own.needsFrom(chain.pres, worth)
	local steps = guide.steps
	for s = 1, anchor - 1 do
		if stepApplies(steps[s]) then
			for _, goal in ipairs(steps[s].goals) do
				local q = goal.quest
				if (goal.t == "accept" or goal.direct) and q and not goal.optional and Guides.Matches(goal.only, player)
					and low(goal) and not needs[q] and not questDone(q) then
					if C.IsOnQuest(q) then
						if not C.IsQuestReadyForTurnIn(q) then out[q] = "log" end
					elseif not Own.isGrey(goal, level) then
						out[q] = true
					end
				end
			end
		end
	end
	return out
end

Own.CHAIN_WORTH = 3
function Own.catchUpPast(level)
	local C = Compat()
	local chain = Own.chainOf(guide)
	local cache = chainNeedsCache[guide]
	local key = "past:" .. level
	local counts = cache[key]
	if not counts then
		counts = {}
		local targets = {}
		for _, goal in ipairs(chain.accepts) do
			local qlvl = tonumber(goal.qlvl)
			local worth
			if qlvl then worth = qlvl >= level - 2 else worth = not Own.isGrey(goal, level) end
			if worth and not targets[goal.quest] then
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
	local out = {}
	for _, step in ipairs(guide.steps) do
		if stepApplies(step) then
			for _, goal in ipairs(step.goals) do
				local q, qlvl = goal.quest, tonumber(goal.qlvl)
				local behind
				if qlvl then behind = qlvl < level - 2 else behind = q ~= nil and Own.isGrey(goal, level) end
				if (goal.t == "accept" or goal.direct) and q and behind and not goal.optional
					and Guides.Matches(goal.only, player) and not questDone(q)
					and (counts[q] or 0) < Own.CHAIN_WORTH then
					if not C.IsOnQuest(q) then
						out[q] = true
					elseif not C.IsQuestReadyForTurnIn(q) then
						out[q] = "log"
					end
				end
			end
		end
	end
	return out
end

local function place()
	local steps, C = guide.steps, Compat()
	local level = player.level or 1
	local sk = skippedFor(guide.id)
	local catchUp = ns.Get("behavior.skipGrey") and not Own.everyStep(guide)
	Own.leftOut[guide.id] = nil
	local anchor = anchorStep()
	if catchUp then Own.leftOut[guide.id] = Own.catchUp(anchor, level) end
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
	local start, later, anyOut
	for s = 1, #steps do
		for _, goal in ipairs(steps[s].goals) do
			if (goal.t == "accept" or goal.direct) and goal.quest and ((out and out[goal.quest]) or greyNeed(goal) == false) then anyOut = true end
		end
		if stepApplies(steps[s]) and not (sk and sk[s]) and not stepDone(s) then
			local started, doable = false, false
			for g, goal in ipairs(steps[s].goals) do
				if open(s, g, goal) then
					if goal.t == "accept" then
						doable = doable or not gated(goal)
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
	local past = anyOut or (guide.maxLevel ~= nil and level >= guide.maxLevel)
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
	for s = 1, limit - 1 do
		if stepApplies(steps[s]) and not (sk and sk[s]) and not stepDone(s) then
			local goals, passes = steps[s].goals, true
			local behind = s < anchor or allDone
			local now = not behind and through
			for g, goal in ipairs(goals) do
				local t = goal.t
				local soft = isManual(goal) or latchable(goal) or isBagCount(goal)
				if open(s, g, goal) and not gated(goal)
					and not (soft and (behind or now or ((s < lastOut or whole) and travel(t))))
					and not (here and travel(t)) then
					passes = false
					break
				end
			end
			if passes then
				local m = manualFor(guide.id, true)
				for g, goal in ipairs(goals) do
					if open(s, g, goal) then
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
end

function Own.jump(s)
	local step = guide.steps[s]
	if not (step.skipto and logReady) then return false end
	local kept = ns.CharState().when[guide.id]
	if kept and kept[s] then return false end
	for _, k in ipairs(step.skipto) do
		local to = Own.marksOf().labels[k.to]
		if to and to > s and Own.predicateHolds(k.when) then
			local sk = skippedFor(guide.id, true)
			for t = s, to - 1 do
				if not sk[t] and not Own.stepHeld(guide.steps[t]) then sk[t] = "jump" end
			end
			return true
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
end

function Own.goTaken(create)
	local st = ns.CharState()
	if type(st.go) ~= "table" then
		if not create then return nil end
		st.go = {}
	end
	local t = st.go[guide.id]
	if not t and create then t = {}; st.go[guide.id] = t end
	return t
end

function Own.goLabel(s, name, steps)
	steps = steps or guide.steps
	local sign = string.sub(name, 1, 1)
	if sign == "+" or sign == "-" then name = string.sub(name, 2) else sign = nil end
	local n = tonumber(name)
	if n then
		if sign == "-" then return s - n elseif sign == "+" then return s + n end
		return n
	end
	local back, fore
	for i, st in ipairs(steps) do
		local named = st.lbl == name or st.label == name
		if not named and st.lbls then
			for _, l in ipairs(st.lbls) do if l == name then named = true break end end
		end
		if named then
			if i < s then back = i elseif i > s then fore = i break end
		end
	end
	if sign == "+" then return fore elseif sign == "-" then return back end
	if not fore or (back and s - back < fore - s) then return back end
	return fore
end

function Own.goPick(s, clickOnly)
	local step = guide.steps[s]
	if not player then refreshPlayer() end
	for _, e in ipairs(step.go or NONE) do
		if (e.click and true or false) == (clickOnly and true or false) then
			local goal = e.g and step.goals[e.g]
			if goal then
				if goalApplies(goal) and (goal.t == "note" or Own.goalDoneSelf(s, e.g, goal)) then return e end
			elseif not e.g and Guides.Matches(e.only, player) then
				local holds = true
				for _, p in ipairs(e.when or NONE) do
					if not Own.predicateHolds(p) then holds = false break end
				end
				if holds then return e end
			end
		end
	end
	return nil
end

function Own.goGuideId(e)
	local fallback
	for _, id in ipairs(e.ids or NONE) do
		local g = Guides.Get(id)
		if g then
			if Guides.GuideMatches(g, player) then return id end
			fallback = fallback or id
		end
	end
	return fallback
end

function Own.goHeld(step)
	local C = Compat()
	for _, goal in ipairs(step.goals) do
		local t = goal.t
		if goal.quest and t ~= "abandon" and t ~= "note" and C.IsOnQuest(goal.quest) and not Own.questSkipped(goal.quest) then return true end
	end
	return false
end

function Own.goTake(s, e)
	local taken = Own.goTaken(true)
	taken[s] = true
	if e.ids then
		local id = Own.goGuideId(e)
		if id and id ~= guide.id then Own.goGuide = { id = id, at = e.at } end
		return false
	end
	if not e.to then return false end
	local to = Own.goLabel(s, e.to)
	if not to or to < 1 or to > #guide.steps or to == s + 1 then return false end
	local sk = skippedFor(guide.id, true)
	if to > s then
		for t = s + 1, to - 1 do
			if not sk[t] and not Own.stepHeld(guide.steps[t]) then sk[t] = "jump" end
		end
	else
		local m = manualFor(guide.id)
		for t = to, s do
			if sk[t] == "jump" then sk[t] = nil end
			taken[t] = nil
			if m then
				for g = 1, #guide.steps[t].goals do m[t .. ":" .. g] = nil end
			end
		end
	end
	return true
end

local function computeCurrent(depth)
	if placing then place() end
	local steps = guide.steps
	local sk = skippedFor(guide.id)
	if logReady and (depth or 0) < 20 then
		local taken, from = Own.goTaken(), computed or 1
		for s = from, #steps do
			local st = steps[s]
			if st.go and not (taken and taken[s]) and not (sk and sk[s]) and stepApplies(st) then
				local e = Own.goPick(s, true)
				if not e and stepDone(s) then e = Own.goPick(s) end
				if e then
					if Own.goTake(s, e) then return computeCurrent((depth or 0) + 1) end
					if Own.goGuide then break end
					taken = Own.goTaken()
				elseif not stepDone(s) then
					break
				end
			elseif stepApplies(st) and not (sk and sk[s]) and not stepDone(s) then
				break
			end
		end
	end
	for s = 1, #steps do
		if stepApplies(steps[s]) and not (sk and sk[s]) and (not stepDone(s) or (s == computed and Own.partyHold(s))) then
			if Own.jump(s) then
				sk = skippedFor(guide.id)
			elseif not Own.flightJudged(s) then
				return s
			end
		end
	end
	return nil
end

local function latchPassed(from, to)
	local steps = guide.steps
	for s = from, to do
		local step = steps[s]
		Own.latchWhen(s)
		if stepApplies(step) then
			for g, goal in ipairs(step.goals) do
				if latchable(goal) and goalApplies(goal) and not checked(s, g) and goalDone(s, g, goal) then
					manualFor(guide.id, true)[s .. ":" .. g] = true
				end
			end
		end
	end
end

local function latchInStep(s, live)
	local step = guide.steps[s]
	if not stepApplies(step) then return end
	for g, goal in ipairs(step.goals) do
		local t = goal.t
		if ((isBagCount(goal) and (live or t ~= "abandon")) or (live and (t == "fly" or t == "hearth" or t == "enter" or t == "wait"))) and goalApplies(goal) and not checked(s, g) and goalDone(s, g, goal) then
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
	local done, cur, max, label, kind = goalDone(s, g, goal)
	if done then return "done", cur, max, label, kind end
	if unavailableFor(goal) or Own.goalSkipped(s, g) then return "skipped", cur, max, label, kind end
	return stepIsCurrent and "active" or "pending", cur, max, label, kind
end

local WHO_VERBS = {
	accept = true, turnin = true, talk = true, train = true, vendor = true, sethome = true,
	getfp = true, learn = true, buy = true, interact = true,
}

local function whoOf(goal)
	if WHO_VERBS[goal.t] then
		local npc, name = npcOf(goal)
		if npc then return "npc", npc, name end
		if goal.object and not (goal.t == "interact" and goal.quest) then
			return "object", goal.object, ns.Names.Object(goal.object) or goal.objName
		end
	end
	return "here"
end

local function stillBlocks(s, g, goal)
	return blocks(goal) and goalApplies(goal) and not unavailableFor(goal) and not goalDone(s, g, goal)
end

local function stepGroups(s)
	local goals = guide.steps[s].goals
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
			local kind, id, name = whoOf(goal)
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
			if not grp.map and goalApplies(goal) and not goal.noway then
				local map, x, y, f, _, z = posOf(goal)
				if map and x and y then grp.map, grp.x, grp.y, grp.f, grp.z = map, x, y, f, z end
			end
		end
		grp.pending, grp.done = pending, pending == 0
		if not focus and pending > held then focus = grp.index end
	end
	return groups, focus, groupOf
end

---------------------------------------------------------------------------
-- View models
---------------------------------------------------------------------------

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
	if u.reason == "closed" then return L["No longer offered: you took %s"]:format(titleOfQuest(u.by, a.preTitles)) end
	if u.reason == "level" then return L["Requires level %d"]:format(tonumber(a.minLevel) or 0) end
	if u.reason == "pre" then
		local pre = u.pre or missingPre(a)
		if pre then return L["Requires %s first"]:format(titleOfQuest(pre, a.preTitles)) end
	end
	local N = ns.Names
	return L["Not offered by %s"]:format(N.Npc(a.npc) or a.npcName or N.Object(a.object) or a.objName or L["the quest giver"])
end

function Own.skippedWithTitle(u)
	local pre = u.pre or missingPre(u.accept)
	local root = pre and guide and Own.skipRoot(pre)
	return root and titleOfQuest(root, u.accept.preTitles) or nil
end

function Own.acceptNotice(s, g, goal, status)
	if goal.t ~= "accept" or not goal.quest or (status ~= "active" and status ~= "pending") then return nil end
	if checked(s, g) then return L["%s isn't in your quest log"]:format(questTitle(goal) or titleOfQuest(goal.quest)) end
	if Own.notListed[goal.quest] then
		local N = ns.Names
		return L["Not offered by %s? Report it with /nolvus"]:format(N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName or L["the quest giver"])
	end
	return nil
end

local function fmt(pattern, value)
	if not value then return nil end
	return pattern:format(value)
end

local function describe(goal)
	local t = goal.t
	local C = Compat()
	local N = ns.Names
	local place = C.GetAreaName and C.GetAreaName(goal.area) or nil
	if t == "accept" then
		local detail = fmt(L["from %s"], N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName or N.Item(goal.item) or goal.itemName)
		local lvl = tonumber(goal.minLevel)
		if lvl and player and (player.level or 1) < lvl then
			detail = detail and L["%s, from level %d"]:format(detail, lvl) or L["From level %d"]:format(lvl)
		end
		return L["Accept"], questTitle(goal), "quest", detail
	elseif t == "turnin" then
		return L["Turn in"], questTitle(goal), "quest", fmt(L["at %s"], N.Npc(goal.npc) or goal.npcName or N.Object(goal.object) or goal.objName)
	elseif t == "complete" then
		return L["Complete"], questTitle(goal), "quest", nil
	elseif t == "abandon" then
		return L["Abandon"], questTitle(goal), "quest", nil
	elseif t == "wait" then
		return L["Wait"], goal.text or L["%d seconds"]:format(tonumber(goal.seconds) or 0), "text", nil
	elseif t == "destroy" then
		return L["Destroy"], N.Item(goal.item) or goal.itemName, "item", nil
	elseif t == "kill" then
		return goal.tame and L["Tame"] or L["Kill"], N.Npc(goal.npc) or goal.target, "npc", goal.quest and fmt(L["for %s"], questTitle(goal)) or nil
	elseif t == "collect" then
		local item = N.Item(goal.item) or goal.itemName
		if goal.quest then return L["Collect"], item, "item", fmt(L["for %s"], questTitle(goal)) end
		local _, npcName = npcOf(goal)
		return L["Collect"], item, "item", fmt(L["from %s"], npcName)
	elseif t == "goto" then
		local mapName = C.GetMapName(goal.map)
		if place or goal.text then return L["Go to"], place or goal.text, "place", mapName end
		local lx, ly = liveXY(goal)
		return L["Go to"], ("%.1f, %.1f"):format(lx or goal.x, ly or goal.y), "place", mapName
	elseif t == "talk" then
		return L["Talk to"], N.Npc(goal.npc) or goal.npcName, "npc", goal.quest and fmt(L["for %s"], questTitle(goal)) or nil
	elseif t == "interact" then
		return L["Click"], N.Object(goal.object) or goal.objName, "object", goal.quest and fmt(L["for %s"], questTitle(goal)) or nil
	elseif t == "use" then
		return L["Use"], N.Item(goal.item) or goal.itemName, "item", goal.quest and fmt(L["for %s"], questTitle(goal)) or nil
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
		return L["Fly to"], place or N.Taxi(goal.node) or goal.location, "place", nil
	elseif t == "train" then
		local _, npcName = npcOf(goal)
		if goal.skillLine and rankCap(goal) then
			local name = skillName(goal)
			return L["Train"], name, "skill", fmt(L["at %s"], npcName)
		end
		if npcName then return L["Train at"], npcName, "npc", nil end
		return L["Train at"], L["your trainer"], "text", nil
	elseif t == "buy" then
		local _, npcName = npcOf(goal)
		return L["Buy"], N.Item(goal.item) or goal.itemName, "item", fmt(L["from %s"], npcName)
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
	elseif t == "craft" then
		local detail
		if goal.untilSkill then
			local name = skillName(goal)
			detail = name and L["until %s %d"]:format(name, goal.untilSkill) or fmt(L["until skill %d"], goal.untilSkill)
		end
		return L["Craft"], N.Spell(goal.spell) or goal.spellName, "spell", detail
	elseif t == "rep" then
		return L["Reach %s with"]:format(standingName(goal.standing)), N.Faction(goal.faction) or goal.factionName, "faction", nil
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
	return (goal.quest and goal.oi) or t == "buy" or (t == "collect" and not goal.quest)
		or (t == "craft" and craftMode(goal) ~= "manual")
end

local TEXT_IS_PLACE = { ["goto"] = true, explore = true }

local function goalText(goal, verb, subject, detail)
	local fromKind = goal.fromKind or "npc"
	local nameOf = fromKind == "object" and ns.Names.Object or ns.Names.Npc
	local src = goal.from and {
		name = nameOf(goal.fromId) or goal.from, also = goal.fromAlso and (nameOf(goal.fromAlsoId) or goal.fromAlso),
		kind = fromKind, rank = goal.fromRank,
		enemy = fromKind == "npc" and not (goal.fromFaction == "AH"
			or (goal.fromFaction == "A" and player and player.faction == "Alliance")
			or (goal.fromFaction == "H" and player and player.faction == "Horde")),
	} or nil
	if goal.text and not TEXT_IS_PLACE[goal.t] then return goal.text, src end
	if verb == "" then return subject, src end
	if goal.t == "skill" then return verb .. " " .. tostring(subject) .. " " .. detail, src end
	local counted = goal.count and goal.count > 1 and not tracksProgress(goal)
	if goal.t == "collect" and subject and src and goal.from ~= goal.itemName then
		local item = counted and (goal.count .. " " .. subject) or subject
		local who = src.name
		local rank = src.rank and ({ L["elite"], L["rare elite"], L["boss"], L["rare"] })[src.rank]
		if rank then who = who .. " (" .. rank .. ")" end
		if src.also then who = L["%s or %s"]:format(who, src.also) end
		src.inText = true
		if src.enemy then return L["Kill %s for %s"]:format(who, item), src end
		return L["Collect %s from %s"]:format(item, who), src
	end
	if counted then
		return verb .. " " .. goal.count .. " " .. tostring(subject), src
	end
	return verb .. " " .. tostring(subject), src
end

local function goalView(s, g, goal, stepStatus, group)
	local status, cur, max, label, pkind
	if stepStatus == "na" then
		status = "na"
	else
		status, cur, max, label, pkind = goalStatus(s, g, goal, stepStatus == "current")
	end
	local progress = (cur and max) and { cur = cur, max = max, label = label, kind = pkind or "count" } or nil
	local verb, subject, kind, detail = describe(goal)
	local npc, npcName = npcOf(goal)
	local map, x, y, f, _, z = posOf(goal)
	local alternatives
	if goal.candidates then
		local n = #pickFor(goal).list
		alternatives = n > 0 and n - 1 or 0
	end
	local unavail = status == "skipped" and unavailableFor(goal) or nil
	local text, src = goalText(goal, verb, subject, detail)
	local need = player and greyNeed(goal)
	local opens = need or nil
	return {
		index = g,
		group = group,
		t = goal.t,
		status = status,
		text = text,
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
		side = Own.sideVendor(s, goal) or nil,
		note = goal.note,
		map = map, x = x, y = y, f = f, z = z,
		quest = goal.quest, oi = goal.oi, npc = npc, npcName = npcName, item = goal.item,
		alternatives = alternatives,
		spots = goal.spots and #goal.spots or nil, spread = goal.spread or nil,
		lvl = goal.candidates and chosen(goal) and chosen(goal).lvl or nil,
		unavailable = unavail and unavail.reason or nil,
		unavailableText = unavail and unavailableText(unavail) or nil,
		skippedWith = unavail and unavail.reason == "pre" and Own.skippedWithTitle(unavail) or nil,
		noticeText = Own.acceptNotice(s, g, goal, status),
		skippedGrey = need == false or nil,
		keptGrey = opens and opens.quest or nil,
		keptGreyText = opens and L["Grey, kept: opens %s"]:format(questTitle(opens)) or nil,
		hearthText = (status == "active" or status == "pending") and Own.hearthText(goal) or nil,
		xpLeft = goal.t == "level" and (status == "active" or status == "pending") and Own.xpLeft(goal) or nil,
		skillLine = goal.skillLine, spell = goal.spell, faction = goal.faction,
		standing = goal.standing, standingName = goal.standing and standingName(goal.standing) or nil,
		achievement = goal.achievement, criteria = goal.criteria,
		rewards = goal.rewards,
		objectiveLines = goal.t == "complete" and status ~= "na" and Own.objectiveLines(goal, status == "done") or nil,
		useItem = goal.t == "complete" and (status == "active" or status == "pending") and Own.useItemName(goal) or nil,
		party = type(goal.group) == "table" and type(goal.group.kind) == "string" and goal.group or nil,
		escort = goal.escort == true or nil,
		source = src,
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

---------------------------------------------------------------------------
-- Waypoint and goto arrival
---------------------------------------------------------------------------

function Own.hearthWait(goal)
	if goal.t ~= "hearth" then return nil end
	local Q = ns.QoL
	local h = Q and Q.GetHearth and Q.GetHearth()
	if not h then return nil end
	if not h.have then return 0 end
	if (h.remaining or 0) > 0 then return h.remaining end
	return nil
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
	return seconds < 60 and L["under a minute"] or L["%d min"]:format(math.ceil(seconds / 60))
end

function Own.hearthText(goal)
	if goal.t ~= "hearth" then return nil end
	local wait, inn, trip, go = Own.hearthPlan(goal)
	local elsewhere = Own.hearthElsewhere(goal)
	if elsewhere then
		local _, subject = describe(goal)
		return (inn and L["Your Hearthstone is bound to %s, not %s: walk to the inn"] or L["Your Hearthstone is bound to %s, not %s"]):format(elsewhere, subject)
	end
	if not wait then
		if go then return L["The inn is only %s away: travel there and keep the Hearthstone"]:format(Own.minutes(trip)) end
		return nil
	end
	if wait == 0 then
		return inn and L["No Hearthstone in your bags: walk to the inn"] or L["No Hearthstone in your bags"]
	end
	local left = Own.minutes(wait)
	if trip then
		local cast = Own.hearthCost()
		if trip <= wait + cast then return L["Hearthstone ready in %s; the trip takes %s: set off now"]:format(left, Own.minutes(trip)) end
		return L["Hearthstone ready in %s, sooner than the %s trip: wait for it"]:format(left, Own.minutes(trip))
	end
	return (inn and L["Hearthstone ready in %s: walk to the inn, or wait for it"] or L["Hearthstone ready in %s"]):format(left)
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
	if at then
		map, x, y, f, z = at.map, at.x, at.y, at.f, at.z
	else
		map, x, y, f, area, z = posOf(goal)
		if not map and goal.t == "hearth" then
			local _, inn, _, go = Own.hearthPlan(goal)
			if go and inn then map, x, y, f, walk = inn.map, inn.x, inn.y, inn.f, true end
		end
	end
	if not (map and x and y) or not goalApplies(goal) or unavailableFor(goal) or Own.goalSkipped(s, g)
		or (not held and goalDone(s, g, goal)) then return nil end
	if goal.noway and not at then return nil end
	local verb, subject, _, detail = describe(goal)
	local many = area and #goal.spots > 1
	return {
		map = map, x = x, y = y, f = f, z = z,
		label = walk and L["Walk to %s"]:format(subject) or (goalText(goal, verb, subject, detail)),
		stepIndex = s, goalIndex = g, kind = goal.t, quest = goal.quest, notravel = goal.notravel,
		r = goal.r or DEFAULT_RADIUS, area = area,
		search = area and goal.spread or nil,
		spots = many and goal.spots or nil, spot = many and Spots.index(goal) or nil,
		point = (not area) or nil,
	}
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
	local header, optional, first
	for _, g in ipairs(grp.goals) do
		local goal = step.goals[g]
		if goal.t ~= "note" and goalApplies(goal) and not unavailableFor(goal) and not Own.goalSkipped(s, g)
			and not goalDone(s, g, goal) then
			if Own.isHeader(step, goal, grp) then
				header = header or g
			elseif not goal.optional then
				first = first or g
			else
				optional = optional or g
			end
		end
	end
	if first then
		-- The tracker's order: the first open objective leads; the arrow moves on when it is done.
		return first, header or Own.headerOf(s, grp, first)
	end
	return optional or header, header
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
	-- The quest's open objectives carried along from earlier steps, in the guide's order
	for _, e in ipairs(Own.alongWork(q)) do
		local wp = waypointOf(e[2], guide.steps[e[1]].goals[e[2]], nil, e[1])
		if wp then return wp end
	end
	return nil
end

function Own.findGuideWaypoint()
	if not current or (current == computed and (Own.startGate(guide) or Own.awayStart(guide))) then return nil end
	local goals = guide.steps[current].goals
	if aim then
		for g, goal in ipairs(goals) do
			if goal == aim then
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
	if current == computed then
		local wp = Own.partyAim(current)
		if wp then return wp end
	end
	local fly = Own.flyAim(current)
	if fly then return fly end
	local groups, focus = stepGroups(current)
	local grp = focus and groups[focus]
	if not grp then
		-- Looking back at a finished (or empty) step still has a location.
		if computed and current ~= computed then
			for g, goal in ipairs(goals) do
				local wp = waypointOf(g, goal, nil, current, true)
				if wp then return wp end
			end
		end
		return nil
	end
	local cg, header = Own.currentGoal(current, groups, focus)
	local lead = cg and Own.leadGoal(current, cg)
	if lead then
		local wp = waypointOf(lead, goals[lead])
		if wp then return wp end
	end
	if cg and goals[cg].t == "turnin" then
		local wp = Own.alongAim(goals[cg].quest)
		if wp then return wp end
	end
	local wp = cg and waypointOf(cg, goals[cg])
	if wp then return wp end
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
	local cgoal = cg and goals[cg]
	if cgoal and WHO_VERBS[cgoal.t] then
		local who = npcOf(cgoal)
		for g = cg + 1, #goals do
			local nx = goals[g]
			if nx.t ~= "accept" and nx.t ~= "turnin" then break end
			local other = npcOf(nx)
			if other and other ~= who then break end
			local map, x, y, f, _, z = posOf(nx)
			if map and x and y then
				wp = waypointOf(cg, cgoal, { map = map, x = x, y = y, f = f, z = z })
				if wp then return wp end
				break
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
	-- Looking back (or ahead) at a step that is already done: still point at its
	-- location so the arrow does not vanish while the window is on that step.
	if computed and current ~= computed then
		for g, goal in ipairs(goals) do
			local wp = waypointOf(g, goal, nil, current, true)
			if wp then return wp end
		end
	end
	return nil
end

function Own.levelRoute(wp)
	local Lv = ns.Leveling
	if not (Lv and guide and current and guide.pack == Lv.PACK) then return wp end
	if current == computed and (Own.startGate(guide) or Own.awayStart(guide)) then return wp end
	local s = current
	local step = guide.steps[s]
	local ok, out = pcall(Lv.Route, wp, guide, step, s, function(g)
		local goal = step.goals[g]
		return goal == nil or not goalApplies(goal) or goalDone(s, g, goal)
	end)
	if ok then return out end
	return wp
end

function Own.levelMoved()
	local Lv = ns.Leveling
	if not (Lv and Lv.Moved and guide and current and guide.pack == Lv.PACK) then return false end
	local s = current
	local step = guide.steps[s]
	local ok, moved = pcall(Lv.Moved, step, function(g)
		local goal = step.goals[g]
		return goal == nil or not goalApplies(goal) or goalDone(s, g, goal)
	end)
	return ok and moved == true
end

local function findWaypoint()
	return Own.levelRoute(Own.findGuideWaypoint())
end

Own.LEAD = { talk = true, interact = true, use = true }
Own.LEAD_SAME = 0.3

function Own.leadGoal(s, cg)
	local goals = guide.steps[s].goals
	local cur = goals[cg]
	if not (cur and cur.map and cur.x and cur.y) then return nil end
	for g = 1, cg - 1 do
		local goal = goals[g]
		if goal.optional and Own.LEAD[goal.t] and not goal.sticky and goal.map and goal.x and goal.y
			and not Own.passedLead[goal] and goalApplies(goal) and not Own.goalSkipped(s, g) and not goalDone(s, g, goal) then
			local far = goal.map ~= cur.map or math.abs(goal.x - cur.x) >= Own.LEAD_SAME or math.abs(goal.y - cur.y) >= Own.LEAD_SAME
			if far then
				local later = false
				for j = g + 1, #goals do
					local o = goals[j]
					if o.t ~= "note" and not o.optional and goalApplies(o) and goalDone(s, j, o) then later = true break end
				end
				if not later then return g end
			end
		end
	end
	return nil
end

local function sameWaypoint(a, b)
	if a == b then return true end
	if not a or not b then return false end
	return a.stepIndex == b.stepIndex and a.goalIndex == b.goalIndex and a.map == b.map
		and a.x == b.x and a.y == b.y and a.f == b.f
		and a.label == b.label and a.kind == b.kind and a.r == b.r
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

Own.NEAR_SHARE, Own.NEAR_YARDS = 0.75, 40
Own.nearPick = setmetatable({}, { __mode = "k" })

function Own.fieldDistance(goal, c, px, py, top)
	local best, low
	local lvl = goal.lvl
	for _, s in ipairs(goal.spots or NONE) do
		if not s.alt then
			local d = Spots.edge(goal, s, c, px, py)
			if d then
				if not best or d < best then best = d end
				local l = s.lvl or lvl
				if top and not (l and l > top) and (not low or d < low) then low = d end
			end
		end
	end
	if best or not (goal.map and goal.x and goal.y) then return best, low end
	local gc, gx, gy = goalWorld(goal)
	if gc ~= c then return nil end
	local d = ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5
	return d, top and not (lvl and lvl > top) and d or nil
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
	if c and not (cur and fighting) then
		local top = player and player.level and player.level + Spots.ABOVE
		local best, bestD, curD, low, lowD, curLow
		for _, g in ipairs(list) do
			local d, dl = Own.fieldDistance(step.goals[g], c, px, py, top)
			if g == cur then curD, curLow = d, dl end
			if d and (not bestD or d < bestD) then best, bestD = g, d end
			if dl and (not lowD or dl < lowD) then low, lowD = g, dl end
		end
		if low then best, bestD, curD = low, lowD, curLow end
		if best and (not cur or not curD or (bestD < curD * Own.NEAR_SHARE and bestD < curD - Own.NEAR_YARDS)) then pick = best end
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

local function tabIndexOf(id)
	sync()
	for i = 1, #tabs do
		if tabs[i].guide.id == id then return i end
	end
	return nil
end

local function markStarted(id)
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

local shapeCache = setmetatable({}, { __mode = "k" })
local function shapeOf(g)
	local h = shapeCache[g]
	if h then return h end
	h = #g.steps .. "-" .. Own.hash(table.concat(Own.stepParts(g), "|"))
	shapeCache[g] = h
	return h
end

function Own.stepKeys(g)
	local keys = {}
	for s, part in ipairs(Own.stepParts(g)) do keys[s] = Own.hash(part) end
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

function Own.remap(id, map)
	local s = ns.CharState()
	local function moved(k)
		if type(k) == "number" then return map[k] end
		local a, b = tostring(k):match("^(%d+):(%d+)$")
		local j = a and map[tonumber(a)]
		return j and (j .. ":" .. b) or nil
	end
	for _, field in ipairs({ "manual", "skipped", "when" }) do
		local old = s[field][id]
		if type(old) == "table" then
			local out = {}
			for k, v in pairs(old) do
				local nk = moved(k)
				if nk then out[nk] = v end
			end
			s[field][id] = next(out) and out or nil
		end
	end
	local p = type(s.pins) == "table" and s.pins[id]
	if p then s.pins[id] = type(p) == "table" and map[p.step] and { step = map[p.step], done = p.done } or nil end
end

local function checkShape(g)
	local s = ns.CharState()
	if type(s.shapes) ~= "table" then s.shapes = {} end
	if type(s.stepKeys) ~= "table" then s.stepKeys = {} end
	local h = shapeOf(g)
	local stored = s.shapes[g.id]
	if stored ~= nil and stored ~= h then
		local old = s.stepKeys[g.id]
		Own.remap(g.id, type(old) == "table" and Own.matchSteps(old, Own.stepKeys(g)) or {})
	end
	s.shapes[g.id] = h
	if stored ~= h or type(s.stepKeys[g.id]) ~= "table" then s.stepKeys[g.id] = Own.stepKeys(g) end
end

local absent = {}

local function forgetAbsent(id)
	for i = #absent, 1, -1 do
		if absent[i].id == id then table.remove(absent, i) end
	end
end

local function rememberAbsent(id, at)
	forgetAbsent(id)
	absent[#absent + 1] = { id = id, at = at }
	while #absent > MAX_TABS do table.remove(absent, 1) end
end

local function persist()
	sync()
	local s = ns.CharState()
	local ids, keep = {}, {}
	for i = 1, #tabs do
		ids[i] = tabs[i].guide.id
		keep[ids[i]] = true
		markStarted(ids[i])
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
	s.tabs = ids
	s.absentAt = at
	s.activeTab = activeIndex > 0 and activeIndex or nil
	s.guide = ids[activeIndex]
	if type(s.pins) == "table" then
		for id in pairs(s.pins) do
			if not keep[id] then s.pins[id] = nil end
		end
	end
end

local function progressLoaded()
	if not guide then return 0, 0 end
	local t = loaded
	if t and t.progGen == generation and t.progGuide == guide and t.progComputed == computed then
		return t.progDone, t.progTotal
	end
	local done, total = 0, 0
	for s, step in ipairs(guide.steps) do
		if stepApplies(step) and not Own.numbersOf(guide).hidden[s] then
			total = total + 1
			if (not computed or s < computed) or isSkipped(s) or stepDone(s) then done = done + 1 end
		end
	end
	if t then
		t.progGen, t.progGuide, t.progComputed, t.progDone, t.progTotal = generation, guide, computed, done, total
	end
	return done, total
end

function Engine.TabIds()
	local out = {}
	for i = 1, #tabs do out[tabs[i].guide.id] = true end
	return out
end

function Engine.GetTabs()
	sync()
	if not player and #tabs > 0 then refreshPlayer() end
	local out = {}
	for i = 1, #tabs do
		local t = tabs[i]
		use(t)
		local g = t.guide
		local done, total = progressLoaded()
		out[i] = {
			guideId = g.id, title = g.title, category = g.category or "Leveling",
			stepIndex = t.current, stepCount = #g.steps, done = done, total = total, complete = t.computed == nil,
			stepNumber = t.current and (Engine.StepNumberOf(g, t.current)) or nil, stepTotal = Engine.StepTotalOf(g),
		}
	end
	useActive()
	return out, activeIndex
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
	return t == "goto" or t == "explore"
end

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

function Own.endLast()
	if not (guide and computed) or not Own.endAsks(guide) or ns.CharState().guideEnds[guide.id] then return nil end
	local s = Own.lastWork(computed, true)
	return s
end

function Own.placeClear(s, goal)
	local steps = guide.steps
	local area, map = goal.area, goal.map
	local loc = type(goal.location) == "string" and goal.location:lower() or nil
	for i = computed, s - 1 do
		local step = steps[i]
		if stepApplies(step) and not isSkipped(i) then
			for _, o in ipairs(step.goals) do
				if goalApplies(o) and ((area and o.area == area) or (map and o.map == map)
					or (loc and type(o.location) == "string" and o.location:lower() == loc)) then
					if not stepDone(i) then return false end
					break
				end
			end
		end
	end
	return true
end

Own.endWatchCache = setmetatable({}, { __mode = "k" })
function Own.endWatch()
	local last = Own.endLast()
	if not last then return nil end
	local c = Own.endWatchCache[guide]
	if c and c.gen == generation and c.computed == computed then return c.s or nil end
	local watch = false
	for _, goal in ipairs(guide.steps[last].goals) do
		if (goal.t == "goto" or goal.t == "explore") and goalApplies(goal) then
			if not Own.placeClear(last, goal) then
				watch = false
				break
			end
			watch = true
		end
	end
	Own.endWatchCache[guide] = { gen = generation, computed = computed, s = watch and last or false }
	return watch and last or nil
end

function Own.endDoneAhead(s)
	if not stepDone(s) then return false end
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		local t = goal.t
		if not goal.optional and goalApplies(goal) and not checked(s, g) then
			if t == "train" and goal.class then return false end
			if (t == "fly" or t == "hearth" or t == "enter" or t == "explore") and not arrived[goal] and not Own.placeClear(s, goal) then return false end
		end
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

function Own.arriveStep(s, c, px, py)
	local step = guide.steps[s]
	local goals = step.goals
	local hit = false
	for g = 1, #goals do
		local goal = goals[g]
		if isArrivalGoal(goal) and not arrived[goal] and goalApplies(goal) then
			local gc, gx, gy = goalWorld(goal)
			local dx, dy, r = (gx or 0) - px, (gy or 0) - py, goal.r or (goal.t == "die" and Own.DIE_RADIUS) or DEFAULT_RADIUS
			local here = gc == c and dx * dx + dy * dy <= r * r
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
			if here then
				arrived[goal] = true
				hit = true
			end
		elseif Own.LEAD[goal.t] and goal.optional and not Own.passedLead[goal] and goalApplies(goal) and Own.reached(goal, c, px, py) then
			Own.passedLead[goal] = true
			hit = true
		end
	end
	return hit
end

local function arriveLoaded(c, px, py)
	if not (guide and current) then return false end
	local hit = Own.arriveStep(current, c, px, py)
	local last = Own.endWatch()
	if last and last ~= current and Own.arriveStep(last, c, px, py) then hit = true end
	return hit
end

local function checkArrival()
	if #tabs == 0 then return end
	local c, px, py = Compat().GetPlayerWorldPosition()
	if not c then
		if Own.hereTick(nil) then requestUpdate() end
		return
	end
	local hit = false
	for i = 1, #tabs do
		use(tabs[i])
		if arriveLoaded(c, px, py) then hit = true end
	end
	useActive()
	local sg = Spots.waypointGoal()
	if sg and Spots.repick(sg, c, px, py) then hit = true end
	if Own.levelMoved() then hit = true end
	if Own.hereTick(c, px, py) then hit = true end
	if Own.waypointOwed() then hit = true end
	if hit then requestUpdate() end
end

-- A step whose point comes from the game (its quest marker) can have none yet when the step
-- starts: the quest's map data lands a moment later, often with no event Nolvus Guides hears.
-- Look again every RETRY seconds until the step has a point (every 2 x RETRY while the point is
-- the game's marker, which moves), so the arrow shows by itself.
Own.WAYPOINT_RETRY = 1
Own.waypointTriedAt = 0
function Own.waypointOwed()
	if not (guide and current) or (waypoint and not waypoint.auto) then return false end
	local now = GetTime()
	if now - Own.waypointTriedAt < (waypoint and Own.WAYPOINT_RETRY * 2 or Own.WAYPOINT_RETRY) then return false end
	Own.waypointTriedAt = now
	return true
end

function Own.arrivalOpen(s)
	local goals = guide.steps[s].goals
	for g = 1, #goals do
		local goal = goals[g]
		if isArrivalGoal(goal) and goalApplies(goal) and not goalDone(s, g, goal) then return true end
	end
	return false
end

local function needsArrival()
	if not (guide and current) then return false end
	if Own.arrivalOpen(current) then return true end
	local last = Own.endWatch()
	return last ~= nil and last ~= current and Own.arrivalOpen(last)
end

local function updateTicker()
	local need = false
	for i = 1, #tabs do
		use(tabs[i])
		if needsArrival() then
			need = true
			break
		end
	end
	useActive()
	if not need then need = Spots.waypointGoal() ~= nil end
	if not need then need = guide ~= nil and current ~= nil and (waypoint == nil or waypoint.auto == true) end
	if not need and guide ~= nil and current ~= nil and ns.Leveling and ns.Leveling.objPick then need = ns.Leveling.objPick[guide.steps[current]] ~= nil end
	if not need then need = Own.hereAllN > 0 or Own.hereOnN > 0 end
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

---------------------------------------------------------------------------
-- Evaluation
---------------------------------------------------------------------------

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

local function latch(kind, npc)
	if not (guide and current and player) then return false end
	local hit = false
	for pass = 1, 3 do
		local s = pass == 1 and current or pass == 2 and computed or Own.endLast()
		if s and (pass == 1 or s ~= current) and (pass ~= 3 or s ~= computed) then
			local goals = guide.steps[s].goals
			for g = 1, #goals do
				local goal = goals[g]
				local ok = goal.t == kind and goalApplies(goal) and (pass ~= 3 or goal.npc ~= nil)
				if ok then
					if kind == "talk" then
						ok = goal.npc == npc and Own.talkCounts(goal)
					elseif kind == "sethome" then
						ok = not goal.location or Engine.IsSethomeInnkeeper(goal, npc)
					elseif kind == "train" and isProfessionTrain(goal) then
						ok = false
					elseif goal.candidates then
						ok = npc ~= nil and isCandidate(goal, npc)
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
	local hit = false
	for pass = 1, 2 do
		local s = pass == 1 and current or computed
		if s and (pass == 1 or s ~= current) then
			for g, goal in ipairs(guide.steps[s].goals) do
				if goal.t == "turnin" and goal.direct and goal.quest == questID and goalApplies(goal) then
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

function Own.latchCast(spellID)
	if not (guide and spellID) then return false end
	local hit = false
	local function tick(s)
		for g, goal in ipairs(guide.steps[s].goals) do
			if goal.t == "cast" and goal.spell == spellID and goalApplies(goal) then
				local m = manualFor(guide.id, true)
				local key = s .. ":" .. g
				if not m[key] then
					m[key] = true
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
		local g = Guides.Get(id)
		if g and Guides.GuideMatches(g, player) and Own.optionHolds(from, id) then
			list[#list + 1] = { guide = g, outleveled = (g.maxLevel ~= nil and level >= g.maxLevel) }
		end
	end
	return list
end

local function rankRoutes(options)
	local here = ns.PlayerPoint()
	local best, k1, k2
	for _, o in ipairs(options) do
		local start = here and Guides.Start(o.guide)
		o.seconds = start and ns.TravelCost(here, start) or nil
		local a = o.outleveled and 1 or 0
		local b = o.seconds and math.floor(o.seconds / ROUTE_TIE) or math.huge
		if not best or a < k1 or (a == k1 and b < k2) then best, k1, k2 = o, a, b end
	end
	return best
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
				if goal.quest and (t == "accept" or t == "turnin" or t == "complete") and not goal.optional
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
	local options = routeOptions(from)
	if #options == 0 then return nil end
	local best, bestDone = {}, -1
	for _, o in ipairs(options) do
		local done = Own.doneIn(o.guide)
		if done > bestDone then best, bestDone = { o }, done elseif done == bestDone then best[#best + 1] = o end
	end
	return #best == 1 and best[1].guide.id or rankRoutes(best).guide.id
end

local function routeNext(from)
	if not from.nextChoices then return from.next, false end
	local options = routeOptions(from)
	if #options == 0 then return nil, false end
	if #options == 1 then return options[1].guide.id, false end
	local remembered = routesTable()[from.id]
	for _, o in ipairs(options) do
		if o.guide.id == remembered then return remembered, false end
	end
	if ns.Get("behavior.routeChoice") == "recommended" then return rankRoutes(options).guide.id, false end
	return nil, true
end

local function choiceOffering(id)
	if not player then refreshPlayer() end
	for _, from in ipairs(Guides.OfferedBy(id)) do
		if Guides.GuideMatches(from, player) and #routeOptions(from) >= 2 then return from end
	end
	return nil
end

local classTrainers = { candidates = {} }
local trainerClasses = {}
local TRAIN_LOOKAHEAD = 4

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

function Engine.NearestClassTrainer(onRoute)
	if #classTrainers.candidates == 0 then return nil end
	if not player then refreshPlayer() end
	local p = pickFor(classTrainers)
	local t = p.list[p.i]
	if onRoute and t then t = Own.trainerOnRoute(p.list, p.tier) or t end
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

local function guideTrainsSoon()
	local n = Engine.GuideTrainStop()
	return n and n <= TRAIN_LOOKAHEAD or false
end

local trainChecked
local function checkTrainDue()
	local mode = ns.Get("behavior.trainReminder")
	local every = (mode == "1" and 1) or (mode == "2" and 2) or nil
	local level = player and player.level
	if not (every and level) or trainChecked == level then return end
	trainChecked = level
	local s = ns.CharState()
	local last = tonumber(s.classTrainLevel)
	if not last or last > level then
		s.classTrainLevel = level
		return
	end
	if level - last < every or (every == 2 and level % 2 == 1) or tonumber(s.trainDueShown) == level then return end
	if guideTrainsSoon() then return end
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
	guide = Guides.Get(id)
	current, computed, pin, pinDone, aim, lastSig, passedUpTo = nil, nil, nil, nil, nil, nil, 0
	Own.skipQueue[id] = nil
	autoChain, sawIncomplete, placing = auto and true or false, false, GetTime() + PLACE_SECONDS
	Own.opened[id] = true
	Own.endOpen[id], Own.lastOpen[id] = nil, nil
	tabsDirty = true
end

Own.skipQueue = {}

function Own.queueSkips(s)
	local step = guide.steps[s]
	if not step or isSkipped(s) or not stepApplies(step) then return end
	local q = Own.skipQueue[guide.id]
	for g, goal in ipairs(step.goals) do
		local u = blocks(goal) and goalApplies(goal) and unavailableFor(goal)
		if u and not (q and q.seen[goal.quest]) and not goalDone(s, g, goal) then
			if not q then
				q = { from = s, skips = {}, seen = {} }
				Own.skipQueue[guide.id] = q
			end
			q.seen[goal.quest] = true
			q.skips[#q.skips + 1] = { quest = goal.quest, title = questTitle(goal), reason = u.reason, text = unavailableText(u) }
		end
	end
end

Own.HOLD_LOST = false
function Own.holdLost(from, to)
	if not Own.HOLD_LOST then return false end
	local st, C = ns.CharState(), Compat()
	local mine = st.lostQuests and st.lostQuests[guide.id]
	local held = false
	for s = from, to - 1 do
		local step = guide.steps[s]
		if stepApplies(step) and not isSkipped(s) then
			for g, goal in ipairs(step.goals) do
				local q = goal.quest
				if goal.t == "accept" and q and blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal)
					and Own.removed[q] and not C.IsOnQuest(q) and not questDone(q) and not Own.questSkipped(q) then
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

Own.endOpen = {}
Own.lastOpen = {}
Own.pendingEnds, Own.pendingContinued = {}, {}

function Own.leveling(g)
	return g ~= nil and not Own.everyStep(g)
end

function Own.endAsks(g)
	return Own.leveling(g) and ns.Get("behavior.guideEnd") ~= "continue"
end

function Own.lastWork(after, forAll)
	local steps = guide.steps
	for s = #steps, after + 1, -1 do
		local step = steps[s]
		if not step.along and stepApplies(step) and not (forAll and Own.forSome(step)) then
			for _, goal in ipairs(step.goals) do
				if goal.t ~= "note" and not goal.optional and goalApplies(goal) then return s end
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

function Own.noteEnd()
	if placing or not Own.endAsks(guide) then return end
	local id, steps = guide.id, guide.steps
	local ends = ns.CharState().guideEnds
	if ends[id] then return end
	local last = Own.lastWork(0, true)
	if computed then
		Own.endOpen[id] = true
		local waits = last ~= nil and computed > last and Own.lastWork(computed - 1) ~= nil
		local done = last ~= nil and not waits and not isSkipped(last) and Own.endWorkDone(last)
			and (last == current and stepDone(last) or last ~= current and Own.endDoneAhead(last))
		if not done then
			if last then Own.lastOpen[id] = last end
			return
		end
		if Own.lastOpen[id] ~= last then return end
	elseif not Own.endOpen[id] then
		return
	end
	ends[id] = true
	local undone = 0
	for s = computed or #steps + 1, #steps do
		if stepApplies(steps[s]) and not isSkipped(s) and not stepDone(s) then undone = undone + 1 end
	end
	local nextId, asks = routeNext(guide)
	if nextId and not Guides.Get(nextId) then nextId = nil end
	Own.pendingEnds[#Own.pendingEnds + 1] = { guideId = id, undone = undone, live = computed, next = nextId, choose = asks or nil }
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
	computed = gate and gate.step or computeCurrent()
	local go = Own.goGuide
	Own.goGuide = nil
	if go and Guides.Get(go.id) and not tabIndexOf(go.id) then
		Own.opened[guide.id] = nil
		resetLoaded(go.id, true)
		if go.at then
			local to = Own.goLabel(0, go.at)
			if to and to > 1 then
				local sk = skippedFor(guide.id, true)
				for t = 1, math.min(to, #guide.steps + 1) - 1 do
					if not sk[t] and not Own.stepHeld(guide.steps[t]) then sk[t] = "jump" end
				end
			end
		end
		persist()
		if active then ns.Fire("GUIDE_CHANGED", go.id) end
		evaluateLoaded(active)
		return
	end
	local wasPlacing = placing
	if placing and (logReady or GetTime() >= placing) then placing = nil end
	local placed = wasPlacing and not placing
	if not (gate or wasPlacing) and computed and wasComputed and computed < wasComputed and Own.holdLost(computed, wasComputed) then
		computed = computeCurrent()
		lastSig = nil
	end
	if computed then
		sawIncomplete = true
		Own.startWaits(computed)
	end
	local passed = (computed or #guide.steps + 1) - 1
	if passed > passedUpTo then latchPassed(passedUpTo + 1, passed) end
	Own.latchCaughtUp(passed)
	passedUpTo = passed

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
		if wasComputed and (not computed or computed > wasComputed) then Own.queueSkips(wasComputed) end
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

	if not current then
		local id = guide.id
		if not completedFired[id] then
			completedFired[id] = true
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
					Own.pendingContinued[#Own.pendingContinued + 1] = { id, nextId }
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

local function evaluate()
	lastEval = GetTime()
	generation = generation + 1
	refreshPlayer()
	for i = 1, #tabs do
		if i ~= activeIndex then
			use(tabs[i])
			evaluateLoaded(false)
		end
	end
	useActive()
	evaluateLoaded(true)
	Own.watchHearth()
	Own.watchWait()
	local mayPass = placing and autoChain and Own.opened[guide and guide.id or ""] and ns.Get("behavior.skipGrey")
	if guide and guide.maxLevel and (player.level or 1) >= guide.maxLevel + 2 and not outleveled[guide.id] and not mayPass then
		outleveled[guide.id] = true
		local suggested = Guides.Suggest()
		ns.Fire("GUIDE_OUTLEVELED", guide.id, suggested ~= guide.id and suggested or nil)
	end
	checkTrainDue()
	if Own.hereDirty or Own.hereGuide ~= guide then
		if Own.hereBuild() then requestUpdate() end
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
		for i = 1, #list do ns.Fire("GUIDE_CONTINUED", list[i][1], list[i][2]) end
	end
	if #Own.pendingEnds > 0 then
		local list = Own.pendingEnds
		Own.pendingEnds = {}
		for i = 1, #list do ns.Fire("GUIDE_END", list[i].guideId, list[i]) end
	end
end

local scheduled = false
local function flush()
	scheduled = false
	evaluate()
end

requestUpdate = function()
	if scheduled or #tabs == 0 or not ns.IsLoggedIn() then return end
	scheduled = true
	local wait = lastEval + MIN_INTERVAL - GetTime()
	ns.After(wait > 0 and wait or 0, flush)
end
Engine.RequestUpdate = requestUpdate

local function announceActive()
	generation = generation + 1
	if not player then refreshPlayer() end
	ns.Fire("GUIDE_CHANGED", guide and guide.id or nil)
	if guide then ns.Fire("STEP_CHANGED", current) end
	waypoint = findWaypoint()
	ns.Fire("WAYPOINT_CHANGED", waypoint)
end

---------------------------------------------------------------------------
-- Tab API
---------------------------------------------------------------------------

function Engine.OpenTab(id, activate, auto)
	local g = id and Guides.Get(id)
	if not g or not ns.IsLoggedIn() then return nil end
	local open = tabIndexOf(id)
	if open then
		if activate ~= false then Engine.SelectTab(open) end
		return open
	end
	if #tabs >= MAX_TABS then return nil end
	local tab = { guide = g, passedUpTo = 0, autoChain = auto and true or false, sawIncomplete = false, placing = GetTime() + PLACE_SECONDS }
	completedFired[id] = nil
	Own.opened[id] = true
	Own.endOpen[id], Own.lastOpen[id] = nil, nil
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

function Engine.OpenNextTab(id, auto)
	local index = Engine.OpenTab(id, true, auto)
	if not index and ns.IsLoggedIn() and #tabs >= MAX_TABS and Guides.Get(id) then
		ns.Print(L["Six tabs is the limit. Close one to open another."])
	end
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

function Engine.CloseTab(index)
	if type(index) ~= "number" or not tabs[index] then return end
	sync()
	table.remove(tabs, index)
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
		use(tabs[open])
		done, total = progressLoaded()
		finished = finished or computed == nil
		useActive()
	end
	if finished and not (Own.passedWhole[id] and Own.allQuestsDone(g) == false) then return "done", done, total end
	local s = ns.CharState()
	local started = type(s.flags.started) == "table" and s.flags.started[id]
	if open or started or s.manual[id] or s.skipped[id] then return "started", done, total end
	return "new", done, total
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------

function Engine.GetGuide() return guide end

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
		resetLoaded(id, false)
		persist()
		ns.Fire("GUIDE_CHANGED", id)
		evaluate()
	end
	return true
end

---------------------------------------------------------------------------
-- Route choice API (see "Route choice" above)
---------------------------------------------------------------------------

local function onZone(g, goal)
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
		local f = onZone(g, goal)
		if f then return f end
	end
	return nil
end

local focusCache = setmetatable({}, { __mode = "k" })
local function zoneFocus(g)
	local f = focusCache[g]
	if f == nil then
		f = false
		for _, step in ipairs(g.steps) do
			f = stepFocus(g, step) or false
			if f then break end
		end
		focusCache[g] = f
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

function Engine.GetRouteChoice(fromId)
	local from = fromId and Guides.Get(fromId)
	if not (from and from.nextChoices) then return nil end
	local options = routeOptions(from)
	if #options == 0 then return nil end
	local rec = rankRoutes(options)
	local chosenId = routesTable()[from.id]
	local out = { from = from.id, fromTitle = from.title, recommended = rec.guide.id, chosen = chosenId, options = {} }
	local joins = options[1].guide.next
	for i, o in ipairs(options) do
		local g = o.guide
		if g.next ~= joins then joins = nil end
		local quests = 0
		for _, step in ipairs(g.steps) do
			if Guides.Matches(step.only, player) then
				for _, goal in ipairs(step.goals) do
					if goal.t == "accept" and Guides.Matches(goal.only, player) then quests = quests + 1 end
				end
			end
		end
		local focus = zoneFocus(g)
		out.options[i] = {
			id = g.id, title = g.title, zone = g.zone, zoneName = g.zoneName, focusX = focus and focus.x, focusY = focus and focus.y,
			minLevel = g.minLevel, maxLevel = g.maxLevel,
			pitch = g.pitch, pros = g.pros, cons = g.cons, seconds = o.seconds, quests = quests, steps = #g.steps,
			recommended = o == rec, chosen = g.id == chosenId, outleveled = o.outleveled, open = tabIndexOf(g.id) ~= nil,
		}
	end
	local joinGuide = joins and Guides.Get(joins)
	out.joinsAt = joinGuide and joinGuide.title or nil
	return out
end

function Engine.ChooseRoute(fromId, toId)
	local from, to = fromId and Guides.Get(fromId), toId and Guides.Get(toId)
	if not (from and to and from.nextChoices) then return false end
	local offered = false
	for _, id in ipairs(from.nextChoices) do
		if id == toId then offered = Own.optionHolds(from, id) end
	end
	if not offered then return false end
	routesTable()[fromId] = toId
	if not ns.IsLoggedIn() then return true end
	Engine.OpenNextTab(toId, true)
	ns.Fire("ROUTE_CHOSEN", fromId, toId)
	return true
end

function Engine.DungeonChosen(map)
	return ns.CharState().dungeons[map] == true
end

function Engine.ChooseDungeon(map, on)
	if type(map) ~= "number" then return end
	ns.CharState().dungeons[map] = on and true or nil
	requestUpdate()
end

function Engine.GroupQuestion()
	local step = guide and computed and guide.steps[computed]
	local q = step and Own.groupPending(step)
	if not q then return nil end
	for _, goal in ipairs(step.goals) do
		if goal.quest == q and goal.title then return q, goal.title end
	end
	local a = layoutOf(guide).accepts[q]
	return q, (a and a[1].goal.title) or step.title
end

function Engine.GroupQuests()
	if not player then refreshPlayer() end
	local out, seen = {}, {}
	for _, h in ipairs(Guides.List()) do
		local g = Guides.Get(h.id)
		if g and Guides.GuideMatches(g, player) and rawget(g, "steps") == nil and type(rawget(g, "stepsSrc")) == "string" then
			for _, gq in ipairs(type(g.groupQuests) == "table" and g.groupQuests or NONE) do
				if type(gq) == "table" and type(gq.quest) == "number" and not seen[gq.quest] then
					seen[gq.quest] = true
					out[#out + 1] = { quest = gq.quest, title = gq.title }
				end
			end
		elseif g and Guides.GuideMatches(g, player) then
			for _, step in ipairs(g.steps) do
				for _, p in ipairs(Guides.Matches(step.only, player) and step.when or NONE) do
					if p.k == "group" and not seen[p.q] then
						seen[p.q] = true
						local title
						for _, goal in ipairs(step.goals) do
							if goal.quest == p.q and goal.title then title = goal.title break end
						end
						out[#out + 1] = { quest = p.q, title = title or step.title }
					end
				end
			end
		end
	end
	return out
end

function Engine.GroupAnswer(q) return Own.groupAnswer(q) end

function Engine.AnswerGroup(q, answer)
	if type(q) ~= "number" or (answer ~= nil and answer ~= "do" and answer ~= "skip") then return end
	ns.CharState().groupQuests[q] = answer
	requestUpdate()
end

function Engine.LostQuestion()
	local all = guide and ns.CharState().lostQuests
	local mine = all and all[guide.id]
	if not mine then return nil end
	local q
	for id in pairs(mine) do
		if not q or id < q then q = id end
	end
	local a = layoutOf(guide).accepts[q]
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
	return Engine.OpenNextTab(nextId, true) ~= nil
end

function Engine.NextGuide(fromId)
	local from = fromId and Guides.Get(fromId)
	if not from then return nil end
	if not player then refreshPlayer() end
	local id, asks = routeNext(from)
	if asks then return nil end
	return id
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

function Own.hearthOnly(step)
	local any = false
	for _, goal in ipairs(step.goals) do
		if Guides.Matches(goal.only, player) then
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
	if not (nav and nav.GetKnownTaxiNodes and nav.GetTaxiNode and ns.Get("nav.travel") and ns.Get("nav.arrow") ~= false) then return false end
	if nav.UsingTomTomArrow and nav.UsingTomTomArrow() then return false end
	return not (nav.HandedOff and nav.HandedOff())
end

function Own.transitKind(s)
	local kind
	for g, goal in ipairs(guide.steps[s].goals) do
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

function Own.knownLanding(goal)
	local nav = ns.Nav
	local node = goal and nav.GetTaxiNode(goal.node)
	return node and nav.GetKnownTaxiNodes()[goal.node] and node or nil
end

function Own.transitContinent(s, last)
	local goals, c = guide.steps[s].goals, nil
	for g, goal in ipairs(goals) do
		if blocks(goal) and goalApplies(goal) and not goalDone(s, g, goal) then
			local here
			if goal.t == "fly" then
				local node = ns.Nav.GetTaxiNode(goal.node)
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
		if stepApplies(step) and not isSkipped(n) and not step.along then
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
	if not (Own.plannerFlies() and Own.transitKind(s) == "fly") then return nil end
	local goal, g = Own.flyGoal(s)
	local node = Own.knownLanding(goal)
	if not (node and node.map and node.x and node.y) then return nil end
	return goal, g, node
end

function Own.flyAim(s)
	local goal, g, node = Own.flyAimed(s)
	if not goal then return nil end
	local verb, subject, _, detail = describe(goal)
	return {
		map = node.map, x = node.x, y = node.y, f = node.f,
		label = goalText(goal, verb, subject, detail),
		stepIndex = s, goalIndex = g, kind = goal.t, r = DEFAULT_RADIUS,
	}
end

function Own.hiddenStep(step)
	if step.along or not Guides.Matches(step.only, player) then return true end
	local goals = step.goals
	if #goals == 0 then return false end
	if Own.hearthOnly(step) then return true end
	for _, goal in ipairs(goals) do
		if Guides.Matches(goal.only, player) then return false end
	end
	return true
end

Own.numbering = setmetatable({}, { __mode = "k" })
function Own.numbersOf(g)
	if not player then refreshPlayer() end
	local key = tostring(player.class) .. "/" .. tostring(player.race) .. "/" .. tostring(player.faction)
	local n = Own.numbering[g]
	if n and n.key == key then return n end
	n = { key = key, of = {}, hidden = {}, total = 0 }
	for s, step in ipairs(g.steps) do
		if Own.hiddenStep(step) then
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
		return (neg and L["Only if you skip the group quest %s"] or L["Only if you do %s with a group"]):format(titleOfQuest(p.q))
	elseif k == "level" and not neg then
		local n = tostring(p.n + (p.frac or 0))
		local fmt = (p.op == "<" and L["Only below level %s"]) or (p.op == "<=" and L["Only up to level %s"])
			or (p.op == ">" and L["Only above level %s"]) or L["Only from level %s"]
		return fmt:format(n)
	elseif k == "onquest" and type(p.q) == "table" and #p.q == 1 then
		return (neg and L["Only without %s in your quest log"] or L["Only with %s in your quest log"]):format(titleOfQuest(p.q[1]))
	elseif k == "turnedin" then
		return (neg and L["Only before %s is handed in"] or L["Only once %s is handed in"]):format(titleOfQuest(p.q))
	end
	return L["Skipped for your character: its conditions do not hold"]
end

function Own.stepWhy(step, goals)
	if #goals == 0 or not step.when or Own.hiddenStep(step) then return nil end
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
	return L["Skipped for your character: none of its goals apply"]
end

function Engine.GetStepView(i)
	if not guide or type(i) ~= "number" then return nil end
	local step = guide.steps[i]
	if not step then return nil end
	if not player then refreshPlayer() end
	local status = stepStatusOf(i)
	local groups, focus, groupOf = stepGroups(i)
	local goals = {}
	for g, goal in ipairs(step.goals) do
		goals[g] = goalView(i, g, goal, status, groupOf[g])
		goals[g].pinOpen = Own.pinOpen(i, goal) or nil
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
		if gv.t == "goto" and step.title and step.goals[g].text == step.title and grp and grp.kind == "here" then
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
	return {
		index = i, title = step.title, note = step.note, image = step.image, status = status, goals = goals,
		groups = outGroups, focus = focus,
		current = status == "current" and (Own.currentGoal(i, groups, focus)) or nil,
		skipped = isSkipped(i), live = computed,
		along = step.along, label = step.label,
		why = Own.stepWhy(step, goals),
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
Own.HERE_ORDER = 30
Own.HERE_REPICK = 25
Own.HERE_ABOVE = 2
Own.HERE_TURNIN = 30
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
	local g = e.goal
	local n = (Own.hereStrikes[g] or 0) + 1
	Own.hereStrikes[g], Own.herePickC = n, nil
	if n >= 2 then
		Own.hereQuiet[g], Own.hereMutes[g] = true, nil
		return
	end
	local c, x, y = Compat().GetPlayerWorldPosition()
	Own.hereMutes[g] = { at = GetTime(), c = c, x = x or 0, y = y or 0, far = false }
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
Own.hereIndex = setmetatable({}, { __mode = "k" })

function Own.hereGoalsOn(map)
	local idx = Own.hereIndex[guide]
	if not idx then
		idx = {}
		local verbs = Own.HERE_VERBS
		for s, step in ipairs(guide.steps) do
			for g, goal in ipairs(step.goals) do
				local m = goal.map
				if m and goal.quest and goal.x and goal.y and not goal.candidates and (verbs[goal.t] or goal.t == "turnin") then
					local list = idx[m]
					if not list then
						list = {}
						idx[m] = list
					end
					list[#list + 1] = s
					list[#list + 1] = g
				end
			end
		end
		Own.hereIndex[guide] = idx
	end
	return idx[map]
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

function Own.hereFits(s, g, goal, live, shown)
	local q, t = goal.quest, goal.t
	local C = Compat()
	if not goalApplies(goal) or Own.goalSkipped(s, g) or unavailableFor(goal) then return nil end
	local liveGoals = guide.steps[live].goals
	if t == "turnin" then
		if not Own.hereTurnins or not C.IsQuestReadyForTurnIn(q) or goalDone(s, g, goal) then return nil end
		for _, other in ipairs(liveGoals) do
			if other.t == "turnin" and other.quest == q then return nil end
		end
		return "turnin", 0
	end
	if C.IsQuestReadyForTurnIn(q) or ns.CharState().pinnedQuests[q] then return nil end
	local sh = shown[q]
	if sh and (sh == true or goal.oi == nil or sh[goal.oi]) then return nil end
	local done, cur, max = goalDone(s, g, goal)
	if done then return nil end
	for lg, other in ipairs(liveGoals) do
		if other.quest == q and other.oi == goal.oi and Own.HERE_VERBS[other.t] and goalApplies(other) and not goalDone(live, lg, other) then return nil end
	end
	if t == "use" and goal.item and C.GetItemCount(goal.item) < 1 then return nil end
	if not Own.hereLevelOk(goal, Own.hereTop) then return nil end
	local left = (max or goal.count or 1) - (cur or 0)
	if left < 1 then return nil end
	return "work", left
end

function Own.hereBuild()
	Own.hereDirty = false
	local aimed = false
	if Own.hereGuide ~= guide then
		aimed = Own.hereClear(false)
		Own.hereGuide = guide
	end
	local list, n = {}, 0
	Own.hereAll, Own.hereEscort = list, false
	local live = computed
	if guide and live and logReady and ns.Get("behavior.whileHere") then
		if not player then refreshPlayer() end
		Own.hereTop = (player.level or 1) + Own.HERE_ABOVE
		Own.hereRadius = tonumber(ns.Get("behavior.whileHereRadius")) or 180
		Own.hereTurnins = ns.Get("behavior.whileHereTurnins") and true or false
		local steps = guide.steps
		for g, goal in ipairs(steps[live].goals) do
			if goal.escort and goalApplies(goal) and not goalDone(live, g, goal) then Own.hereEscort = true end
		end
		local idx = Own.hereGoalsOn(Compat().GetPlayerMapPosition())
		if idx then
			local C, shown = Compat(), Own.hereShown()
			local at, ok = nil, false
			for i = 1, #idx, 2 do
				local s = idx[i]
				if s > live then
					local g = idx[i + 1]
					local goal = steps[s].goals[g]
					if C.IsOnQuest(goal.quest) then
						if s ~= at then at, ok = s, stepApplies(steps[s]) and not isSkipped(s) end
						local kind, left = nil, nil
						if ok then kind, left = Own.hereFits(s, g, goal, live, shown) end
						if kind then
							n = n + 1
							local spots = kind == "work" and goal.spots
							list[n] = { s = s, g = g, goal = goal, kind = kind, left = left, places = spots and #spots or 1,
								npcs = kind == "work" and Own.hereNpcsOf(goal), seen = false, spot = false, d = false, pick = 0,
								on = false, since = 0, yards = 0, serial = 0, view = false }
						end
					end
				end
			end
		end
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
		if e then
			e.on, e.since, e.yards, e.serial, e.view, e.spot, e.seen = true, cur.since, cur.yards, cur.serial, cur.view, cur.spot, cur.seen
			if e.left ~= cur.left then
				e.since, e.view, changed = GetTime(), false, true
			end
			on[i] = e
			i = i + 1
		elseif Own.hereRemove(i, false) then
			aimed = true
		end
	end
	Own.here = on[1]
	if changed then ns.Fire("WHILE_HERE_CHANGED") end
	return aimed
end

function Own.hereOf(goal)
	local on = Own.hereOn
	for i = 1, Own.hereOnN do
		if on[i].goal == goal then return on[i] end
	end
	return nil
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
	return aimed
end

function Own.hereBlocked()
	if Own.hereEscort then return "escort" end
	if IsInInstance and IsInInstance() then return "instance" end
	if UnitOnTaxi and UnitOnTaxi("player") then return "flight" end
	if GetQuestTimers and GetQuestTimers() then return "timed quest" end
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
	return ((gx - px) ^ 2 + (gy - py) ^ 2) ^ 0.5
end

function Own.hereReach(e)
	return e.kind == "turnin" and Own.HERE_TURNIN or Own.hereRadius or 180
end

function Own.hereMayShow(e, d)
	local T = ns.Transit
	if T and T.Riding and T.Riding() then return false end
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
	return not other or e.places < other.places or (e.places == other.places and d < otherD)
end

function Own.hereTick(c, px, py)
	if Own.hereOnN == 0 and Own.hereAllN == 0 then return false end
	local held = not c or Own.hereBlocked() or (ns.Transit and ns.Transit.Riding and ns.Transit.Riding()) or false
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
	if UnitAffectingCombat and UnitAffectingCombat("player") then return false end
	local step, on, aimed, now = Own.HERE_STEP, Own.hereOn, false, GetTime()
	local i = 1
	while i <= Own.hereOnN do
		local cur = on[i]
		local d = Own.hereDistance(cur, c, px, py)
		if not d or d > math.min(Own.hereReach(cur) * Own.HERE_CLEAR, Own.HERE_CLEAR_MAX) then
			if Own.hereRemove(i, false) then aimed = true end
		elseif d > Own.hereReach(cur) and now - cur.since > Own.HERE_SECONDS then
			Own.hereExpiredAt[cur.goal] = now
			if Own.hereRemove(i, false) then aimed = true end
		else
			if d <= Own.hereReach(cur) then cur.since = now end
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
		if b.d + Own.HERE_ORDER < a.d then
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
	if Own.hereOnN >= Own.HERE_SHOW or Own.hereAllN == 0 then return aimed end
	if Own.hereCut then
		local pc, dx, dy = Own.herePickC, px - (Own.herePickX or 0), py - (Own.herePickY or 0)
		if pc ~= c or dx * dx + dy * dy > Own.HERE_REPICK * Own.HERE_REPICK then Own.herePick(c, px, py) end
	end
	local quiet, list, open = Own.hereQuiet, Own.hereList, 0
	for j = 1, Own.hereN do
		local e = list[j]
		if not e.on then
			local d = not quiet[e.goal] and Own.hereDistance(e, c, px, py)
			if d and d <= Own.hereReach(e) and Own.hereAgain(e) and not Own.hereMuted(e) then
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
			if not e.on and e.d and Own.hereBefore(e, e.d, best, best and best.d) then best = e end
		end
		if not best then break end
		open = open - 1
		if Own.hereMayShow(best, best.d) then
			local n, at = Own.hereOnN, Own.hereOnN + 1
			for j = 1, n do
				if best.d < on[j].d then
					at = j
					break
				end
			end
			for j = n, at, -1 do on[j + 1] = on[j] end
			on[at], Own.hereOnN = best, n + 1
			Own.hereSerial = (Own.hereSerial or 0) + 1
			best.on, best.since, best.serial, best.view = true, now, Own.hereSerial, false
			best.yards = math.floor(best.d / step + 0.5) * step
			Own.hereExpiredAt[best.goal], Own.hereMutes[best.goal] = nil, nil
			Own.here = on[1]
			ns.Fire("WHILE_HERE_CHANGED")
		else
			Own.hereQuiet[best.goal], Own.herePickC = true, nil
			best.d = false
		end
	end
	return aimed
end

function Own.hereViewOf(e)
	local v = e.view
	if not v then
		local goal, left = e.goal, e.left
		v = goalView(e.s, e.g, goal, "current", nil)
		v.step, v.here, v.left, v.appeared = e.s, e.kind, left, e.serial
		local text
		if e.kind == "turnin" then
			local _, npc = npcOf(goal)
			local title = questTitle(goal) or titleOfQuest(goal.quest)
			text = npc and L["Hand in %s to %s"]:format(title, npc) or L["Hand in %s"]:format(title)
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
		out[i] = { step = e.s, index = e.g, kind = e.kind, left = e.left, measured = not cut or (Own.hereN > 0 and e.pick == serial) }
	end
	return out
end

function Engine.WhileHereState()
	local st = { on = ns.Get("behavior.whileHere") and true or false, candidates = Own.hereAllN,
		radius = Own.hereRadius or tonumber(ns.Get("behavior.whileHereRadius")) or 180 }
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
	if best then st.nearest = { quest = best.goal.quest, step = best.s, index = best.g, yards = math.floor(bestD + 0.5), seen = best.seen or false } end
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
		elseif best and bestD > Own.hereReach(best) then
			st.why = "out of radius"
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
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "PLAYER_LEVEL_UP" }) do
	ns.RegisterEvent(event, Own.hereChanged)
end
for _, msg in ipairs({ "PINS_CHANGED", "PLAYER_SKIPPED_STEP", "PLAYER_SKIPPED_QUEST" }) do
	ns.On(msg, function()
		Own.hereDirty = true
		requestUpdate()
	end)
end
ns.RegisterEvent("PLAYER_LEVEL_UP", function() requestUpdate() end)
-- The game's quest markers (where the arrow goes for steps without their own point) move or
-- arrive on these
for _, event in ipairs({ "QUEST_POI_UPDATE", "SUPER_TRACKING_PATH_UPDATED", "WAYPOINT_UPDATE" }) do
	ns.RegisterEvent(event, function()
		if guide and current and (waypoint == nil or waypoint.auto) then requestUpdate() end
	end)
end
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
		end
	end)
end
ns.On("SETTING_CHANGED", function(path)
	if type(path) == "string" and path:sub(1, 18) == "behavior.whileHere" then
		Own.hereDirty = true
		if path == "behavior.whileHere" and not ns.Get(path) and Own.hereClear(false) then evaluate() end
		requestUpdate()
	end
end)

Own.PIN_STEP = 0
Own.PIN_VERBS = { kill = true, collect = true, interact = true, use = true }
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
	local Q = ns.QuestDB
	local rec = Q and Q.IsLoaded() and Q.GetQuest(q)
	local ob = rec and rec.objectives[line]
	local goal = { quest = q, oi = line, title = rec and rec.title or nil, t = "kill", text = Compat().ObjectiveLabel(o.text) }
	local at
	if ob and ob.kind == "kill" then
		at = Q.GetNpc(ob.id)
		goal.npc, goal.target = ob.id, at and at.name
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
	if goal.target or goal.itemName or goal.objName then goal.text = nil end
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
	built[line] = goal
	return goal
end

function Own.alongGoal(s, g)
	if not guide then return nil end
	if s == Own.PIN_STEP then
		local q = math.floor(g / 100)
		local built = Own.pinBuilt[q]
		return built and built[g - q * 100] or nil
	end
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
	local handIn, early = {}, {}
	for s, step in ipairs(guide.steps) do
		if not (sk and sk[s]) and stepApplies(step) then
			for g, goal in ipairs(step.goals) do
				local t = goal.t
				if s < live then
					if t == "collect" and goal.quest and C.IsOnQuest(goal.quest) and wanted(s, g, goal) then early[#early + 1] = goal end
				elseif wanted(s, g, goal) then
					if t == "use" or t == "collect" or t == "buy" or (t == "accept" and goal.item) then
						keep(goal.item, s)
					elseif t == "craft" and type(goal.reagents) == "table" then
						for _, r in ipairs(goal.reagents) do keep(r.item, s) end
					elseif t == "turnin" and goal.quest and not handIn[goal.quest] then
						handIn[goal.quest] = s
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
	skippedFor(id, true)[s] = true
	if pin then Own.view(nextApplicable(pin)) end
	evaluate()
	ns.Fire("PLAYER_SKIPPED_STEP", id, s)
	return s
end

function Engine.Unskip(i)
	if not guide or type(i) ~= "number" then return false end
	local sk = skippedFor(guide.id)
	if not (sk and sk[i]) then return false end
	refreshPlayer()
	placing = nil
	sk[i] = nil
	if not next(sk) then ns.CharState().skipped[guide.id] = nil end
	Own.keep(i)
	evaluate()
	return true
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
	local m = manualFor(guide.id, true)
	local key = stepIndex .. ":" .. goalIndex
	if m[key] then
		m[key] = nil
		if goal.setflag then ns.Cond.SetFlag(goal.setflag, false) end
	elseif goalDone(stepIndex, goalIndex, goal) then
		return false
	else
		m[key] = "tick"
		if goal.setflag then ns.Cond.SetFlag(goal.setflag, true) end
	end
	placing, Own.hereDirty = nil, true
	evaluate()
	return true
end

function Engine.SkipQuest(questID, on)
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
		ns.Fire("PLAYER_SKIPPED_QUEST", questID, title)
	end
	return true
end

function Engine.IsQuestSkipped(questID)
	return Own.questSkipped(questID)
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
	if not (goal and waypointOf(goalIndex, goal)) then return false end
	aim = goal
	evaluate()
	return true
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

function Engine.CycleCandidate(stepIndex, goalIndex)
	if not guide then return nil end
	local step = guide.steps[stepIndex]
	local goal = step and step.goals[goalIndex]
	if not (goal and goal.candidates) then return nil end
	if not player then refreshPlayer() end
	local p = pickFor(goal)
	if #p.list < 2 then return p.i > 0 and p.i or nil end
	p.i = p.i % #p.list + 1
	if stepIndex == current then aim = goal else ns.Fire("STEP_UPDATED", current) end
	evaluate()
	return p.i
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
		if cand ~= goal and goalApplies(cand) and not Own.goalSkipped(current, g) and not goalDone(current, g, cand) and waypointOf(g, cand) then
			aim = cand
			evaluate()
			return true
		end
	end
	return false
end

function Engine.ResetProgress()
	if not guide then return end
	local state = ns.CharState()
	state.manual[guide.id] = nil
	state.skipped[guide.id] = nil
	state.when[guide.id] = nil
	if type(state.go) == "table" then state.go[guide.id] = nil end
	pin, pinDone, aim, passedUpTo, placing = nil, nil, nil, 0, GetTime() + PLACE_SECONDS
	evaluate()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local function onUpdateEvent() requestUpdate() end

for _, event in ipairs({
	"QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE",
	"BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "PLAYER_MONEY",
	"UNIT_PHASE",
	"PLAYER_XP_UPDATE",
	"SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE",
	"LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED", "NEW_RECIPE_LEARNED",
	"UPDATE_FACTION", "CHAT_MSG_COMBAT_FACTION_CHANGE",
	"MAP_EXPLORATION_UPDATED",
	"ACHIEVEMENT_EARNED", "CRITERIA_UPDATE", "CRITERIA_EARNED",
}) do
	ns.RegisterEvent(event, onUpdateEvent)
end
ns.On("QUESTDB_LOADED", onUpdateEvent)
ns.On("QOL_HEARTH_CHANGED", onUpdateEvent)

ns.On("GEAR_UPDATED", onUpdateEvent)

ns.On("PARTY_PROGRESS", onUpdateEvent)

ns.On("SETTING_CHANGED", function(path)
	if path == "behavior.groupQuests" or path == "behavior.deathskips" then requestUpdate() end
end)

for _, event in ipairs({ "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN" }) do
	ns.RegisterEvent(event, function() if Own.cooldownAsked then requestUpdate() end end)
end

local function onContextEvent()
	contextGen = contextGen + 1
	requestUpdate()
end
for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_GAINED" }) do
	ns.RegisterEvent(event, onContextEvent)
end

ns.RegisterEvent("UNIT_AURA", function(_, unit)
	if unit == "player" and ns.Cond.auraAsked then requestUpdate() end
end)
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "UNIT_PET" }) do
	ns.RegisterEvent(event, onUpdateEvent)
end
ns.RegisterEvent("BANKFRAME_OPENED", function()
	ns.Cond.SawBank()
	requestUpdate()
end)
ns.RegisterEvent("TAXIMAP_OPENED", function() ns.Cond.SawTaxi() end)
ns.RegisterEvent("AUCTION_HOUSE_SHOW", function() ns.Cond.AuctionOpened() end)
ns.RegisterEvent("AUCTION_HOUSE_CLOSED", function() ns.Cond.AuctionClosed() end)
for _, event in ipairs({ "REPLICATE_ITEM_LIST_UPDATE", "AUCTION_ITEM_LIST_UPDATE" }) do
	ns.RegisterEvent(event, function()
		ns.Cond.AuctionResults()
		requestUpdate()
	end)
end
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED" }) do
	ns.RegisterEvent(event, function()
		pcall(ns.Cond.ScanTrade)
		requestUpdate()
	end)
end

ns.RegisterEvent("HEARTHSTONE_BOUND", function()
	if player then
		local npc = Compat().GetNpcID("npc")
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
	if type(questID) == "number" then Own.removed[questID] = true end
end)
ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = type(b) == "number" and b or a
	if type(q) == "number" then Own.removed[q] = nil end
end)

ns.RegisterEvent("UNIT_QUEST_LOG_CHANGED", function(_, unit)
	if unit == "player" then requestUpdate() end
end)

for _, event in ipairs({ "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_ACCEPTED", "QUEST_LOG_UPDATE", "QUEST_LOG_CRITERIA_UPDATE" }) do
	ns.RegisterEvent(event, function() Own.forgetDone() end)
end
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function() Own.forgetDone(true) end)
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
end)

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

local LIST_WINDOW = 30
local listedAt = {}
Own.notListed = {}

local function unavailableReason(goal)
	local lvl = tonumber(goal.minLevel)
	if lvl and (player.level or 1) < lvl then return "level" end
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
		local now = passed[q] and unavailableReason(u.accept)
		if now then
			u.reason = now
		else
			unavailable[q] = nil
		end
	end
end

function Own.listed(q)
	unavailable[q] = nil
	Own.notListed[q] = nil
end

local function checkOffers(source, startItem)
	if not player then return end
	local C = Compat()
	local npc = C.GetNpcID("npc")
	if not npc then return end
	if source == "detail" then
		if startItem and startItem ~= 0 then return end
		local t = listedAt[npc]
		if t and GetTime() - t < LIST_WINDOW then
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
	local offered = {}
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
					local why = unavailableReason(goal)
					local waits = why == "pre" and Own.preReady(goal)
					if why and not waits then
						unavailable[q] = { reason = why, accept = goal }
					elseif not why then
						Own.notListed[q] = goal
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
end)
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

local function matchesVerb(goal, verb)
	if verb == "direct" then return goal.t == "turnin" and goal.direct == true end
	return goal.t == verb
end

local function wantsFrom(from, verb, questID, span)
	local left = span + 1
	local steps = guide.steps
	for s = from, #steps do
		local step = steps[s]
		if stepApplies(step) then
			local waits = Own.groupPending(step)
			for g, goal in ipairs(step.goals) do
				if matchesVerb(goal, verb) and goal.quest == questID and questID ~= waits and goalApplies(goal)
					and not Own.questSkipped(questID)
					and not (verb == "direct" and goalDone(s, g, goal))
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

local function wantsLoaded(verb, questID, span)
	return guide ~= nil and computed ~= nil and wantsFrom(computed, verb, questID, span)
end

function Engine.WantsQuest(verb, questID, span)
	if not questID then return false end
	if not player then refreshPlayer() end
	if scheduled then flush() end
	local found = false
	for i = 1, #tabs do
		use(tabs[i])
		if wantsLoaded(verb, questID, span or 0) then
			found = true
			break
		end
	end
	useActive()
	return found
end

local function restoredTab(g)
	checkShape(g)
	local pins = ns.CharState().pins
	local p = type(pins) == "table" and pins[g.id]
	return { guide = g, passedUpTo = 0, autoChain = true, sawIncomplete = false, placing = GetTime() + PLACE_SECONDS,
		pin = type(p) == "table" and tonumber(p.step) or nil, pinDone = type(p) == "table" and p.done or nil }
end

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
	if #ids == 0 and ns.Get("behavior.autoSelectGuide") then
		local suggested = Engine.StartingGuide()
		add(suggested)
		if suggested then Own.opened[suggested] = true end
		local g = suggested and Guides.Get(suggested)
		local from = g and choiceOffering(suggested)
		if from and routesTable()[from.id] == nil and (player.level or 1) <= (g.minLevel or 1) + 1 then offerFrom = from.id end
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
