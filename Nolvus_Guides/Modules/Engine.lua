-- Nolvus Guides: step engine.
-- Runs our own leveling guides (Guides\*.lua) and shows the steps in the guide window.
--   * The guide is picked from your race's starting zone, then along the zone chain
--     (each guide names the next one) past guides you have finished.
--   * The current step is the first step that is still open and applies to this character.
--   * Goals complete from quest, bag and level events; nothing runs per frame.
--   * A step can hold several jobs (goals). "Along the way" steps stay listed beside the
--     current step until they are done or the guide reaches their stop label.
local _, NG = ...

local Engine = {}
NG.Engine = Engine

local QL = C_QuestLog
local registry, byId = {}, {}

-- Player ---------------------------------------------------------------------
local function lower(v) return type(v) == "string" and v:lower() or "" end
local RACE_ALIAS = { scourge = "undead" }
local function normRace(r) r = lower(r); return RACE_ALIAS[r] or r end

local player = {}
local function readPlayer()
	local _, race = UnitRace("player")
	local _, class = UnitClass("player")
	player.race = normRace(race)
	player.class = lower(class)
	player.faction = lower(UnitFactionGroup("player"))
	player.level = UnitLevel("player") or 1
end

local function listMatches(list, value, norm)
	if type(list) ~= "table" or #list == 0 then return true end
	local positives, hit = false, false
	for i = 1, #list do
		local e = list[i]
		local neg = e:sub(1, 1) == "!"
		if neg then e = e:sub(2) end
		e = norm and norm(e) or lower(e)
		if neg then
			if e == value then return false end
		else
			positives = true
			if e == value then hit = true end
		end
	end
	return hit or not positives
end

local function matches(only)
	if type(only) ~= "table" then return true end
	return listMatches(only.classes, player.class) and listMatches(only.races, player.race, normRace)
		and listMatches(only.factions, player.faction)
end

-- Guide files call these while the addon loads ----------------------------------
-- WantGuide drops guides for the other faction or race before their data is built,
-- so only the guide that can be used stays in memory.
function NG:WantGuide(faction, races)
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if type(f) == "string" and f ~= "" and f ~= faction then return false end
	local _, r = UnitRace and UnitRace("player")
	if type(r) == "string" and r ~= "" and not listMatches(races, normRace(r), normRace) then return false end
	return true
end

function NG:AddGuideData(meta, build)
	local entry = { meta = meta, build = build }
	registry[#registry + 1] = entry
	byId[meta.id] = entry
end

-- Game state (cached for one evaluation) -------------------------------------------
local memo = {}
local recentTurnIn = {}
local visited = {} -- this session: goal keys the arrow has reached

local function onQuest(q)
	local k = "o" .. q
	local v = memo[k]
	if v == nil then
		v = (QL and QL.IsOnQuest and QL.IsOnQuest(q)) and true or false
		memo[k] = v
	end
	return v
end

local function questDone(q)
	if recentTurnIn[q] then return true end
	local k = "d" .. q
	local v = memo[k]
	if v == nil then
		v = (QL and QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q)) and true or false
		memo[k] = v
	end
	return v
end

local function objectives(q)
	local k = "j" .. q
	local list = memo[k]
	if list == nil then
		list = (QL and QL.GetQuestObjectives and QL.GetQuestObjectives(q)) or false
		memo[k] = list
	end
	return list
end

local function objective(q, oi)
	local list = objectives(q)
	return list and list[oi] or nil
end

-- An objective counts as done only when the game reports a real count that is full.
-- (A quest whose details have not loaded yet can report empty objectives.)
local function objectiveDone(o)
	if not o then return false end
	local need = tonumber(o.numRequired) or 0
	if need > 0 then return (tonumber(o.numFulfilled) or 0) >= need end
	return o.finished == true and type(o.text) == "string" and o.text ~= ""
end

-- Ready to hand in: the game says so and every objective it lists is really done.
local function readyForTurnIn(q)
	if not onQuest(q) then return false end
	local k = "r" .. q
	local v = memo[k]
	if v ~= nil then return v end
	local says = (QL.ReadyForTurnIn and QL.ReadyForTurnIn(q)) or (QL.IsComplete and QL.IsComplete(q))
	v = false
	if says then
		v = true
		for _, o in ipairs(objectives(q) or {}) do
			if not objectiveDone(o) then v = false break end
		end
	end
	memo[k] = v
	return v
end

local function itemCount(id)
	if not id then return 0 end
	if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
	if GetItemCount then return GetItemCount(id) or 0 end
	return 0
end

-- nil when the client cannot tell us (no skill API).
local function skillRank(line)
	if not (line and C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID) then return nil end
	local info = C_SkillInfo.GetSkillLineInfoByID(line)
	return info and info.rank or 0
end

local function compare(a, op, b)
	if op == "<" then return a < b elseif op == "<=" then return a <= b
	elseif op == ">" then return a > b else return a >= b end
end

-- A step's "when" conditions. nil = cannot judge yet, which never hides a step.
local function predicate(p)
	local k, ok = p.k, nil
	if k == "level" then
		local level, n = player.level, p.n or 0
		if p.frac then
			local max = UnitXPMax and UnitXPMax("player") or 0
			if max > 0 then level = level + (UnitXP("player") or 0) / max end
			n = n + p.frac
		end
		ok = compare(level, p.op, n)
	elseif k == "money" then
		ok = compare(GetMoney and GetMoney() or 0, p.op, p.n or 0)
	elseif k == "onquest" then
		ok = false
		for _, q in ipairs(type(p.q) == "table" and p.q or { p.q }) do
			if onQuest(q) then ok = true break end
		end
	elseif k == "turnedin" then
		ok = questDone(p.q)
	elseif k == "complete" then
		ok = readyForTurnIn(p.q)
	elseif k == "skill" then
		local rank = skillRank(p.skillLine)
		if rank == nil then return nil end
		ok = rank >= (p.n or 1)
	elseif k == "group" or k == "dungeon" then
		-- Group quests and dungeon runs are tagged in our guides. "always" keeps the
		-- old behaviour (listed), "party" lists them only while you are in a group.
		local mode = NG:Get(k == "group" and "groupQuests" or "dungeonSteps") or "always"
		if mode == "always" then return nil end
		ok = mode == "party" and IsInGroup and IsInGroup() and true or false
	else
		return nil
	end
	if p.neg then ok = not ok end
	return ok
end

local function whenHolds(step)
	for _, p in ipairs(step.when or {}) do
		if predicate(p) == false then return false end
	end
	return true
end

-- Guide state -------------------------------------------------------------------------
local guide, steps, meta, state
local anchor = 0 -- steps before this one are passed (session copy; saved only on real progress)
local turnStep, labelStep, starter = {}, {}, {}

local function coming(q)
	local s = turnStep[q]
	return s ~= nil and s > anchor
end

local function preOK(goal)
	if type(goal.preAll) == "table" then
		for _, p in ipairs(goal.preAll) do
			if not (questDone(p) or onQuest(p) or coming(p)) then return false end
		end
	end
	if type(goal.pre) == "table" and #goal.pre > 0 then
		for _, p in ipairs(goal.pre) do
			if questDone(p) or onQuest(p) or coming(p) then return true end
		end
		return false
	end
	return true
end

local INFO = { ["goto"] = true, note = true }
local QUEST_JOB = { kill = true, collect = true, interact = true, use = true, talk = true }

-- Goal status: "done", "open", "manual" (the game cannot report it), "info" (never blocks),
-- "optional" (shown, never blocks) or "na" (does not apply right now).
-- Also returns progress have, need when the game reports it.
local function goalStatus(goal)
	if not matches(goal.only) then return "na" end
	local t, q = goal.t, goal.quest
	local status, have, need
	if t == "accept" then
		if onQuest(q) or questDone(q) then return "done" end
		for _, c in ipairs(goal.closedBy or {}) do
			if questDone(c) or onQuest(c) then return "done" end
		end
		if not preOK(goal) then return "na" end
		-- Not offered below the quest's level: skip it rather than send you back for it.
		if goal.minLevel and player.level < goal.minLevel then return "na", nil, nil, true end
		status = "open"
	elseif t == "turnin" then
		if questDone(q) then return "done" end
		if not goal.direct and not onQuest(q) then return "na" end
		status = "open"
	elseif q and (t == "complete" or QUEST_JOB[t]) then
		if questDone(q) then return "done" end
		if not onQuest(q) then return "na" end
		local o = goal.oi and objective(q, goal.oi)
		if o then
			if objectiveDone(o) then return "done" end
			have, need = o.numFulfilled, o.numRequired
		elseif readyForTurnIn(q) then
			return "done"
		end
		status = "open"
	elseif (t == "collect" or t == "buy") and goal.item then
		-- An item that starts a quest is used up when the quest is taken.
		local starts = starter[goal.item]
		if starts and (onQuest(starts) or questDone(starts)) then return "done" end
		have, need = itemCount(goal.item), goal.count or 1
		if have >= need then return "done" end
		status = "open"
	elseif t == "level" then
		if player.level >= (goal.level or 0) then return "done" end
		have, need = player.level, goal.level
		status = "open"
	elseif t == "sethome" and goal.location and GetBindLocation then
		if lower(GetBindLocation()) == lower(goal.location) then return "done" end
		status = "open"
	elseif t == "train" and goal.skillLine then
		local rank = skillRank(goal.skillLine)
		if rank and rank >= (goal.rank or 1) then return "done" end
		status = "manual"
	elseif (t == "skill" or t == "craft") and goal.skillLine then
		-- Profession guides: reach a skill rank (skill) or craft until a rank (craft).
		local want = t == "craft" and goal.untilSkill or goal.rank or goal.level or 1
		local rank = skillRank(goal.skillLine)
		if rank == nil then
			status = "manual"
		else
			if rank >= want then return "done" end
			have, need = rank, want
			status = "open"
		end
	elseif t == "learn" and goal.spell then
		local known
		if C_SpellBook and C_SpellBook.IsSpellKnown then
			local ok, v = pcall(C_SpellBook.IsSpellKnown, goal.spell)
			if ok then known = v end
		end
		if known then return "done" end
		status = "manual"
	elseif t == "goto" and visited[goal._key] then
		return "done"
	elseif INFO[t] then
		return "info"
	else
		status = "manual"
	end
	if goal.optional then status = "optional" end
	return status, have, need
end

-- Step status: "open", "done" or "na".
local function stepStatus(s)
	local step = steps[s]
	if not matches(step.only) or not whenHolds(step) then return "na" end
	if state.tick[s] then return "done" end
	local any, open, done = false, false, false
	for _, goal in ipairs(step.goals) do
		local st = goalStatus(goal)
		if st ~= "na" then any = true end
		if st == "open" then open = true
		elseif st == "done" then done = true end
	end
	if not any then return "na" end
	if open then return "open" end
	-- Jobs the game cannot report (train, flight path, ...) stay listed as reminders
	-- while tracked jobs are open; a step made only of them waits for a tick.
	if done then return "done" end
	return "open"
end

-- Lines shown in the window ------------------------------------------------------------
local function goalText(goal)
	local t = goal.t
	if goal.text and t ~= "goto" then return goal.text end
	if t == "accept" then return "Accept " .. (goal.title or "quest") .. (goal.npcName and (" from " .. goal.npcName) or "")
	elseif t == "turnin" then return "Turn in " .. (goal.title or "quest") .. (goal.npcName and (" to " .. goal.npcName) or "")
	elseif t == "complete" then return "Complete " .. (goal.title or "the quest")
	elseif t == "kill" then return "Kill " .. (goal.target or goal.title or "")
	elseif t == "collect" then return "Collect " .. (goal.itemName or goal.title or "")
	elseif t == "interact" then return "Use " .. (goal.objName or goal.title or "")
	elseif t == "use" then return "Use " .. (goal.itemName or goal.title or "")
	elseif t == "talk" then return "Talk to " .. (goal.npcName or "")
	elseif t == "goto" then return "Go to " .. (goal.text or "the marked spot")
	elseif t == "level" then return "Reach level " .. tostring(goal.level)
	elseif t == "train" then
		if goal.class then return "Train your class skills" end
		return "Learn " .. (goal.skill or "the skill") .. (goal.npcName and (" from " .. goal.npcName) or "")
	elseif t == "buy" then return "Buy " .. (goal.count and goal.count > 1 and (goal.count .. " ") or "") .. (goal.itemName or "") .. (goal.npcName and (" from " .. goal.npcName) or "")
	elseif t == "skill" then return "Reach " .. (goal.skill or "skill") .. " " .. tostring(goal.rank or goal.level or "")
	elseif t == "craft" then return "Craft " .. (goal.spellName or goal.itemName or "") .. (goal.untilSkill and (" until skill " .. goal.untilSkill) or "")
	elseif t == "learn" then return "Learn " .. (goal.spellName or "the recipe") .. (goal.npcName and (" from " .. goal.npcName) or "")
	elseif t == "fly" then return "Fly to " .. (goal.location or "")
	elseif t == "getfp" then return "Get the flight path" .. (goal.location and (" at " .. goal.location) or "")
	elseif t == "sethome" then return "Set your hearthstone" .. (goal.location and (" at " .. goal.location) or "")
	elseif t == "die" then return "Die and come back at the spirit healer" .. (goal.location and (" (" .. goal.location .. ")") or "")
	end
	return goal.note or t
end

local ICON = { accept = "accept", turnin = "turnin", complete = "complete", kill = "kill", collect = "collect",
	interact = "interact", use = "use", talk = "talk", ["goto"] = "goto", level = "level", train = "train",
	buy = "buy", skill = "train", craft = "use", learn = "train", fly = "fly", getfp = "getfp", sethome = "sethome", die = "die", note = "note" }

-- One line per goal that applies to this character. Goals for a quest you do not have
-- yet still show (they are coming up); an accept whose quest is not offered is dimmed.
local function addLines(step, out)
	for _, goal in ipairs(step.goals) do
		if matches(goal.only) then
			local st, have, need, lowLevel = goalStatus(goal)
			local text = goalText(goal)
			if lowLevel then text = string.format("%s (level %d)", text, goal.minLevel) end
			if have and need and need > 1 then text = string.format("%s (%d/%d)", text, have, need) end
			local line = { icon = ICON[goal.t] or "note", text = text }
			if st == "done" then
				line.done = true
			elseif st == "optional" then
				line.dim = true
				line.text = text .. " (optional)"
			elseif st == "na" and goal.t == "accept" then
				line.dim = true
			end
			out[#out + 1] = line
		end
	end
end

local function stepLines(s, current, withAlong)
	local step = steps[s]
	local out = {}
	addLines(step, out)
	if step.note then out[#out + 1] = { icon = "note", text = step.note, dim = true } end
	if withAlong then
		local header
		for a, st in ipairs(steps) do
			if a >= current then break end
			if st.along and not state.tick[a] then
				local stop = st.along ~= true and labelStep[st.along]
				if not (stop and current >= stop) and stepStatus(a) == "open" then
					if not header then header = true; out[#out + 1] = { header = true, text = "Along the way" } end
					addLines(st, out)
				end
			end
		end
	end
	return out
end

-- The next thing to do in a step: the first job still open, in guide order; when only
-- directions are left, the first place not reached yet.
local function nextGoal(s)
	local gotoGoal
	for _, goal in ipairs(steps[s].goals) do
		if matches(goal.only) then
			local st = goalStatus(goal)
			if st == "open" or st == "manual" then return goal end
			if st == "info" and goal.t == "goto" and not gotoGoal then gotoGoal = goal end
		end
	end
	return gotoGoal
end

local function nextLine(s)
	local goal = nextGoal(s)
	if not goal then return end
	local _, have, need = goalStatus(goal)
	local text = goalText(goal)
	if have and need and need > 1 then text = string.format("%s (%d/%d)", text, have, need) end
	return { next = true, icon = ICON[goal.t] or "note", text = "Next: " .. text }
end

-- Arrow ---------------------------------------------------------------------------------
-- The arrow points at the next job's place. For kill and collect areas it points at the
-- nearest listed spot not yet reached and moves to the next one when you arrive there.
local AREA = { kill = true, collect = true, interact = true, use = true }
local RADIUS = { area = 25, ["goto"] = 12, npc = 6 } -- arrival distance in yards
local byKey = {}
local wpKey, lastArea

local function hasPos(g) return g.map and g.x and g.y end

local function nearestArea(step)
	local cands, pool = {}, {}
	for _, goal in ipairs(step.goals) do
		if AREA[goal.t] and hasPos(goal) and matches(goal.only) and goalStatus(goal) == "open" then
			cands[#cands + 1] = goal
			if not visited[goal._key] then pool[#pool + 1] = goal end
		end
	end
	if #cands == 0 then return end
	if #pool == 0 then
		-- Every spot reached once: start the round again, away from where you stand.
		for _, c in ipairs(cands) do
			visited[c._key] = nil
			if c._key ~= lastArea or #cands == 1 then pool[#pool + 1] = c end
		end
	end
	local best, bd
	for _, c in ipairs(pool) do
		local d = NG.MapDistance and NG:MapDistance(c.map, c.x / 100, c.y / 100)
		if not best or (d and (not bd or d < bd)) then best, bd = c, d end
	end
	return best
end

local function pickWaypoint(current)
	if not current then return end
	local step = steps[current]
	local g = nextGoal(current)
	if g and AREA[g.t] and hasPos(g) then return nearestArea(step) or g end
	if g and hasPos(g) then return g end
	local a = nearestArea(step)
	if a then return a end
	for _, goal in ipairs(step.goals) do
		if hasPos(goal) and matches(goal.only) then
			local st = goalStatus(goal)
			if st == "open" or st == "manual" or (st == "info" and goal.t == "goto") then return goal end
		end
	end
end

local function updateWaypoint(current)
	local wp = pickWaypoint(current)
	local key = wp and wp._key
	if key == wpKey then return end
	wpKey = key
	if not wp then
		if NG.ClearStepWaypoint then NG:ClearStepWaypoint() end
		return
	end
	local kind = AREA[wp.t] and "area" or (wp.t == "goto" and "goto" or "npc")
	if NG.SetStepWaypoint then
		NG:SetStepWaypoint(wp.map, wp.x / 100, wp.y / 100, goalText(wp), RADIUS[kind], key, ICON[wp.t] or "note")
	end
end
Engine.Waypoint = function() return wpKey and byKey[wpKey] end

-- Evaluation --------------------------------------------------------------------------
local view = { title = "", steps = {}, current = 1 }
Engine.view = view
local lastSig
local FULL_AHEAD = 8

-- Upcoming open steps after the current one, for preview pins (row 52). Does not
-- change which point the arrow follows.
function Engine.UpcomingPoints(maxN)
	maxN = tonumber(maxN) or 5
	local list = {}
	local current = view.current
	if not (current and steps) or maxN < 1 then return list end
	for s = current + 1, #steps do
		if #list >= maxN then break end
		local step = steps[s]
		if step and not step.along and stepStatus(s) == "open" then
			local g = pickWaypoint(s)
			if g and hasPos(g) and g._key ~= wpKey then
				list[#list + 1] = {
					mapID = g.map,
					x = g.x / 100,
					y = g.y / 100,
					title = goalText(g),
					preview = true,
				}
			end
		end
	end
	return list
end

function NG:UpcomingPoints(maxN)
	return Engine.UpcomingPoints(maxN)
end

function Engine.StepQuestIDs(s)
	local ids, seen = {}, {}
	local step = steps and steps[s]
	if not step then return ids end
	for _, goal in ipairs(step.goals or {}) do
		local q = goal.quest
		if q and not seen[q] and matches(goal.only) then
			seen[q] = true
			ids[#ids + 1] = q
		end
	end
	return ids
end

function NG:StepQuestIDs(s)
	return Engine.StepQuestIDs(s)
end

function Engine.GuideHasQuest(qid)
	if not (qid and steps) then return false end
	for _, step in ipairs(steps) do
		if matches(step.only) then
			for _, goal in ipairs(step.goals or {}) do
				if goal.quest == qid and matches(goal.only) then return true end
			end
		end
	end
	return false
end

function NG:GuideHasQuest(qid)
	return Engine.GuideHasQuest(qid)
end

function Engine.StepHasType(s, kind)
	local step = steps and steps[s]
	if not step then return false end
	for _, goal in ipairs(step.goals or {}) do
		if goal.t == kind and matches(goal.only) then return true end
	end
	return false
end

function NG:StepHasType(s, kind)
	return Engine.StepHasType(s, kind)
end

function Engine.CurrentFlyLocation()
	local current = view.current
	local step = current and steps and steps[current]
	if not step then return end
	for _, goal in ipairs(step.goals or {}) do
		if goal.t == "fly" and goal.location and matches(goal.only) then
			return goal.location
		end
	end
end

function NG:CurrentFlyLocation()
	return Engine.CurrentFlyLocation()
end

function Engine.CurrentUseItem()
	local current = view.current
	local step = current and steps and steps[current]
	if not step then return end
	for _, goal in ipairs(step.goals or {}) do
		if (goal.t == "use") and matches(goal.only) and goalStatus(goal) == "open" then
			return goal.item or goal.itemName, goal.itemName or goal.item
		end
	end
	if GetQuestLogSpecialItemInfo and C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
		for _, qid in ipairs(Engine.StepQuestIDs(current)) do
			local idx = C_QuestLog.GetLogIndexForQuestID(qid)
			if idx then
				local link, item, charges, showWhenComplete = GetQuestLogSpecialItemInfo(idx)
				if item then
					if showWhenComplete or not (C_QuestLog.IsComplete and C_QuestLog.IsComplete(qid)) then
						return item, item, charges
					end
				end
			end
		end
	end
end

function NG:CurrentUseItem()
	return Engine.CurrentUseItem()
end

function Engine.CurrentNpcName()
	local current = view.current
	local step = current and steps and steps[current]
	if not step then return end
	local g = nextGoal(current)
	if g and g.npcName and matches(g.only) then return g.npcName end
	for _, goal in ipairs(step.goals or {}) do
		if goal.npcName and matches(goal.only) and goalStatus(goal) ~= "done" and goalStatus(goal) ~= "na" then
			return goal.npcName
		end
	end
end

function NG:CurrentNpcName()
	return Engine.CurrentNpcName()
end

local function firstOpen(from)
	for s = from, #steps do
		if not steps[s].along and stepStatus(s) == "open" then return s end
	end
end

-- On a guide's first use: the first step with a quest job still to do. Steps made only
-- of directions or trainer visits before it are passed; nothing is ever saved by this.
local function hasTrackedOpen(s)
	for _, goal in ipairs(steps[s].goals) do
		-- Loose items are skipped here: once handed in they are gone from the bags.
		local loose = (goal.t == "collect" or goal.t == "buy") and not goal.quest
		if not loose and goalStatus(goal) == "open" then return true end
	end
	return false
end

local function landing()
	for s = 1, #steps do
		if not steps[s].along and stepStatus(s) == "open" and hasTrackedOpen(s) then return s end
	end
end

local loadEntry -- forward

function Engine.Evaluate(persist)
	if not (guide and Engine.logReady) then return end
	memo = {}
	readPlayer()
	local current = firstOpen(anchor + 1)
	if not current then
		-- This guide is finished: go on to the next one in the chain.
		local nxt = meta.next and byId[meta.next]
		if nxt and Engine.switches < 3 then
			Engine.switches = Engine.switches + 1
			Engine.charData().guide = nxt.meta.id
			loadEntry(nxt)
			return Engine.Evaluate(persist)
		end
	end
	if current then Engine.switches = 0 end
	anchor = (current or (#steps + 1)) - 1
	if persist then
		state.anchor = anchor
		state.saved = true
	end

	local list = view.steps
	local last = current or #steps
	for s = 1, #steps do
		local step = steps[s]
		local row = list[s] or {}
		list[s] = row
		row.title = step.title or ("Step " .. s)
		row.text = row.title
		row.done = s < (current or (#steps + 1))
		row.hidden = step.along or not matches(step.only) or not whenHolds(step) or nil
		if s == current then
			row.lines = stepLines(s, current, true)
			local nl = nextLine(s)
			if nl then table.insert(row.lines, 1, nl) end
		elseif current and s > current and s <= current + FULL_AHEAD and not row.hidden then
			row.lines = stepLines(s, current, false)
		else
			row.lines = nil
		end
	end
	for s = #steps + 1, #list do list[s] = nil end
	view.current = current or #steps
	view.title = meta.title .. (current and "" or " (finished)")

	-- Redraw only when something visible changed.
	local parts = { view.title, view.current }
	for s = view.current, math.min(#steps, view.current + FULL_AHEAD) do
		local row = list[s]
		parts[#parts + 1] = row.hidden and "h" or "v"
		for _, l in ipairs(row.lines or {}) do
			parts[#parts + 1] = (l.done and "+" or l.dim and "~" or "-") .. l.text
		end
	end
	local sig = table.concat(parts, "\1")
	if sig ~= lastSig then
		lastSig = sig
		NG:Refresh()
	end
	updateWaypoint(current)
end

local pending, pendingPersist
local function schedule(persist)
	if persist == true then pendingPersist = true end
	if pending then return end
	pending = true
	C_Timer.After(0.2, function()
		pending = nil
		local p = pendingPersist
		pendingPersist = nil
		Engine.Evaluate(p)
	end)
end
Engine.Schedule = schedule

local function charKey()
	local guid = UnitGUID and UnitGUID("player")
	if type(guid) == "string" and guid ~= "" then return guid end
	return tostring(UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName() or "")
end

function Engine.charData()
	local db = NG.db
	db.progress = db.progress or {}
	local key = charKey()
	local mine = db.progress[key]
	if type(mine) ~= "table" then mine = {}; db.progress[key] = mine end
	return mine
end

-- Picking the guide ---------------------------------------------------------------------
-- Finished = at least nine in ten of the guide's turn-ins for you are done.
local function finished(entry)
	local list = entry.build()
	local total, done = 0, 0
	for _, step in ipairs(list) do
		if matches(step.only) then
			for _, goal in ipairs(step.goals) do
				if goal.t == "turnin" and goal.quest and not goal.optional and matches(goal.only) then
					total = total + 1
					if questDone(goal.quest) then done = done + 1 end
				end
			end
		end
	end
	return total > 0 and done >= total * 0.9
end

local function starterFor()
	local fallback
	for _, r in ipairs(registry) do
		local m = r.meta
		if lower(m.faction) == player.faction and (m.category or "Leveling") == "Leveling" then
			if type(m.races) == "table" and #m.races > 0 then
				if listMatches(m.races, player.race, normRace) then return r end
			elseif not fallback or (m.minLevel or 99) < (fallback.meta.minLevel or 99) then
				fallback = r
			end
		end
	end
	return fallback
end

function Engine.Pick()
	memo = {}
	readPlayer()
	local mine = Engine.charData()
	local entry = mine.guide and byId[mine.guide]
	local saved = entry ~= nil
	if entry and lower(entry.meta.faction) ~= player.faction then entry, saved = nil, false end
	entry = entry or starterFor()
	-- Walk the chain past guides that are finished (or, for a new pick, out-levelled).
	for _ = 1, 80 do
		if not entry then break end
		local m = entry.meta
		local nxt = m.next and byId[m.next]
		if not nxt then break end
		local outLevelled = not saved and player.level > (m.maxLevel or 99)
		if not (outLevelled or finished(entry)) then break end
		entry, saved = nxt, false
	end
	return entry
end

loadEntry = function(r)
	meta = r.meta
	view.id = meta.id
	view.category = meta.category or "Leveling"
	guide = r.build()
	steps = guide
	turnStep, labelStep, starter, byKey, visited = {}, {}, {}, {}, {}
	wpKey, lastArea = nil, nil
	for s, step in ipairs(steps) do
		if step.label then labelStep[step.label] = s end
		for gi, goal in ipairs(step.goals) do
			goal._key = s * 1000 + gi
			byKey[goal._key] = goal
			if goal.t == "turnin" and goal.quest then turnStep[goal.quest] = s end
			if goal.t == "accept" and goal.item and goal.quest then starter[goal.item] = goal.quest end
		end
	end
	local mine = Engine.charData()
	local st = mine[meta.id]
	-- Positions saved before 3.0.6 came from an old skip-ahead rule and are not trusted.
	if type(st) ~= "table" or not st.saved then st = { tick = {} } end
	mine[meta.id] = st
	st.tick = st.tick or {}
	state = st
	lastSig = nil
	view.title = meta.title
	view.steps = {}
	view.current = 1
	memo = {}
	if st.saved and st.anchor then
		anchor = st.anchor
	else
		anchor = (landing() or (#steps + 1)) - 1
	end
	view.onCheck = function(index, done)
		state.tick[index] = done and true or nil
		if not done and index <= anchor then anchor = index - 1 end
		lastSig = nil
		Engine.Evaluate(true)
	end
	-- The arrow reached a point: places to go are done; area spots move on to the next.
	view.onArrive = function(target)
		local goal = target and target.key and byKey[target.key]
		if not goal then return end
		if goal.t == "goto" then
			visited[goal._key] = true
			Engine.Evaluate(true)
		elseif AREA[goal.t] then
			visited[goal._key] = true
			lastArea = goal._key
			Engine.Evaluate(false)
		end
	end
	view.onSelect = function(index)
		anchor = math.max(0, index - 1)
		for s in pairs(state.tick) do if s >= index then state.tick[s] = nil end end
		lastSig = nil
		Engine.Evaluate(true)
	end
	NG:LoadGuide(view)
end

-- For tests and future guide pickers: load one guide by its entry.
function Engine.Load(entry)
	Engine.switches = 0
	local r = entry or Engine.Pick()
	if not r then return end
	Engine.charData().guide = r.meta.id
	loadEntry(r)
end

-- Guide picker: every guide loaded for this character, with its category.
-- Profession guides set category = "Professions" in their meta; the rest are Leveling.
function Engine.List()
	local out = {}
	for _, r in ipairs(registry) do
		local m = r.meta
		out[#out + 1] = {
			id = m.id, title = m.title or m.id, category = m.category or "Leveling",
			minLevel = m.minLevel, maxLevel = m.maxLevel, current = meta and m.id == meta.id or false,
		}
	end
	return out
end

function NG:GuideList() return Engine.List() end

-- Studio Writer guides are added while you play: one entry per id (a new one replaces the old).
function NG:GuideEntry(id) return id and byId[id] or nil end
function NG:CurrentGuideId() return meta and meta.id or nil end
function NG:RemoveGuideData(id)
	if not (id and byId[id]) then return end
	for i = #registry, 1, -1 do
		if registry[i].meta.id == id then table.remove(registry, i) end
	end
	byId[id] = nil
end

function NG:LoadGuideById(id)
	local r = id and byId[id]
	if not (r and Engine.logReady) then return false end
	Engine.Load(r)
	Engine.Evaluate(true)
	return true
end

-- NPC journal: every named NPC in the loaded guide, from the guide's own data.
function Engine.GuideNPCs()
	local out, seen = {}, {}
	if not steps then return out end
	for s, step in ipairs(steps) do
		if matches(step.only) then
			for _, g in ipairs(step.goals) do
				if g.npcName and g.map and g.x and g.y and matches(g.only) then
					local key = g.npcName .. "@" .. g.map
					local e = seen[key]
					if not e then
						e = { name = g.npcName, map = g.map, x = g.x, y = g.y, step = s, quests = {}, qseen = {} }
						seen[key] = e
						out[#out + 1] = e
					end
					local qt = g.title
					if qt and not e.qseen[qt] then
						e.qseen[qt] = true
						e.quests[#e.quests + 1] = qt
					end
				end
			end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

function NG:GuideNPCs() return Engine.GuideNPCs() end

Engine.switches = 0
Engine.logReady = false

local function startLog()
	if Engine.logReady then return end
	Engine.logReady = true
	Engine.Load()
	Engine.Evaluate(false)
end

-- /ng restart, /ng skip
function Engine.Command(msg)
	if not state then return false end
	if msg == "restart" then
		anchor, state.tick = 0, {}
		lastSig = nil
		Engine.Evaluate(true)
		return true
	elseif msg == "skip" then
		if view.current then state.tick[view.current] = true end
		lastSig = nil
		Engine.Evaluate(true)
		return true
	end
	return false
end

NG:AddModule("Engine", function()
	-- The quest log is ready after the first QUEST_LOG_UPDATE that follows login;
	-- three seconds after entering the world is the fallback.
	NG:On("PLAYER_ENTERING_WORLD", function()
		if not Engine.logReady then C_Timer.After(3, startLog) end
	end)
	NG:On("QUEST_LOG_UPDATE", function()
		if not Engine.logReady then startLog() else schedule(false) end
	end)
	NG:On("QUEST_TURNED_IN", function(_, q)
		if q then recentTurnIn[q] = true end
		schedule(true)
	end)
	for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP",
		"HEARTHSTONE_BOUND", "SKILL_LINES_CHANGED" }) do
		NG:On(ev, function() schedule(true) end)
	end
	NG:On("GROUP_ROSTER_UPDATE", function()
		if NG:Get("groupQuests") == "party" or NG:Get("dungeonSteps") == "party" then
			lastSig = nil
			schedule(false)
		end
	end)
	NG:Watch({ "groupQuests", "dungeonSteps" }, function()
		lastSig = nil
		schedule(false)
	end)
	for _, ev in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_MONEY" }) do
		NG:On(ev, function() schedule(false) end)
	end
end)
