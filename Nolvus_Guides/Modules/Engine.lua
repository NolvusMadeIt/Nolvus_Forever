-- Nolvus Guides: step engine (part 1).
-- Runs one of our own guides (Guides\*.lua) and shows its current step in the guide window.
--   * The current step is the first step that is still open and applies to this character.
--   * Goals complete from quest, bag and level events; nothing runs per frame.
--   * A step can hold several jobs (goals). "Along the way" steps stay listed beside the
--     current step until they are done or the guide reaches their stop label.
local _, NG = ...

local Engine = {}
NG.Engine = Engine

local QL = C_QuestLog
local registry = {}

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
	registry[#registry + 1] = { meta = meta, build = build }
end

-- Game state (cached for one evaluation) -------------------------------------------
local memo = {}
local recentTurnIn = {}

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

local function readyForTurnIn(q)
	if not onQuest(q) then return false end
	if QL.ReadyForTurnIn and QL.ReadyForTurnIn(q) then return true end
	return (QL.IsComplete and QL.IsComplete(q)) and true or false
end

local function objective(q, oi)
	local k = "j" .. q
	local list = memo[k]
	if list == nil then
		list = (QL and QL.GetQuestObjectives and QL.GetQuestObjectives(q)) or false
		memo[k] = list
	end
	return list and list[oi] or nil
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
	else
		return nil -- e.g. "group": the group-quest question is a later part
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
local turnStep, labelStep, starter = {}, {}, {}
local logReady = false

local function coming(q)
	local s = turnStep[q]
	return s ~= nil and s > state.anchor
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
		status = "open"
	elseif t == "turnin" then
		if questDone(q) then return "done" end
		if not goal.direct and not onQuest(q) then return "na" end
		status = "open"
	elseif q and (t == "complete" or QUEST_JOB[t]) then
		if questDone(q) or readyForTurnIn(q) then return "done" end
		if not onQuest(q) then return "na" end
		if goal.oi then
			local o = objective(q, goal.oi)
			if o then
				if o.finished then return "done" end
				have, need = o.numFulfilled, o.numRequired
			end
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

-- Text ------------------------------------------------------------------------------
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
	elseif t == "buy" then return "Buy " .. (goal.itemName or "")
	elseif t == "fly" then return "Fly to " .. (goal.location or "")
	elseif t == "getfp" then return "Get the flight path" .. (goal.location and (" at " .. goal.location) or "")
	elseif t == "sethome" then return "Set your hearthstone" .. (goal.location and (" at " .. goal.location) or "")
	elseif t == "die" then return "Die and come back at the spirit healer" .. (goal.location and (" (" .. goal.location .. ")") or "")
	end
	return goal.note or t
end

local DIM, GREEN, END = "|cff8c8c8c", "|cff8fd18f", "|r"

local function goalLines(step, out)
	for _, goal in ipairs(step.goals) do
		local st, have, need = goalStatus(goal)
		if st ~= "na" then
			local line = goalText(goal)
			if have and need and need > 1 then line = string.format("%s (%d/%d)", line, have, need) end
			if st == "done" then
				out[#out + 1] = GREEN .. "+ " .. line .. END
			elseif st == "optional" then
				out[#out + 1] = DIM .. "- " .. line .. " (optional)" .. END
			else
				out[#out + 1] = "- " .. line
			end
		end
	end
end

-- Evaluation --------------------------------------------------------------------------
local view = { title = "", steps = {}, current = 1 }
Engine.view = view
local lastSig

local function alongOpen(s, current)
	local step = steps[s]
	if state.tick[s] then return false end
	if step.along ~= true then
		local stop = labelStep[step.along]
		if stop and current and current >= stop then return false end
	end
	return stepStatus(s) == "open"
end

function Engine.Evaluate()
	if not (guide and logReady) then return end
	memo = {}
	readPlayer()
	local current
	for s = state.anchor + 1, #steps do
		if not steps[s].along and stepStatus(s) == "open" then current = s break end
	end
	state.anchor = (current or (#steps + 1)) - 1

	local list = view.steps
	for s = 1, #steps do
		local row = list[s] or {}
		list[s] = row
		row.text = steps[s].title or ("Step " .. s)
		row.done = s < (current or (#steps + 1))
		row.detail = nil
	end
	for s = #steps + 1, #list do list[s] = nil end

	local sig
	if current then
		local step = steps[current]
		local lines = { step.title or ("Step " .. current) }
		goalLines(step, lines)
		if step.note then lines[#lines + 1] = DIM .. step.note .. END end
		local along
		for s, st in ipairs(steps) do
			if st.along and s < current and alongOpen(s, current) then
				if not along then along = true; lines[#lines + 1] = "Along the way:" end
				goalLines(st, lines)
			end
		end
		list[current].detail = table.concat(lines, "\n")
		view.current = current
		sig = current .. "\1" .. list[current].detail
	else
		view.current = #steps
		sig = "end"
	end
	view.title = meta.title .. (current and "" or " (finished)")
	if sig ~= lastSig then
		lastSig = sig
		NG:Refresh()
	end
end

local pending
local function schedule()
	if pending then return end
	pending = true
	C_Timer.After(0.2, function()
		pending = nil
		Engine.Evaluate()
	end)
end
Engine.Schedule = schedule

-- Resume an older character: pass everything before the furthest step whose
-- turn-in is already done (only when the guide is loaded, never mid-play).
local function resumePoint()
	local best = 0
	for s, step in ipairs(steps) do
		if not step.along and matches(step.only) then
			for _, goal in ipairs(step.goals) do
				if goal.t == "turnin" and matches(goal.only) and not goal.optional and questDone(goal.quest) then
					if stepStatus(s) ~= "open" then best = s end
					break
				end
			end
		end
	end
	return best
end

local function charKey()
	local guid = UnitGUID and UnitGUID("player")
	if type(guid) == "string" and guid ~= "" then return guid end
	return tostring(UnitName("player")) .. "-" .. tostring(GetRealmName and GetRealmName() or "")
end

local function pickGuide()
	readPlayer()
	for _, r in ipairs(registry) do
		local m = r.meta
		if lower(m.faction) == player.faction and listMatches(m.races, player.race, normRace) then return r end
	end
end

function Engine.Load(entry)
	local r = entry or pickGuide()
	if not r then return end
	meta = r.meta
	guide = r.build()
	steps = guide
	turnStep, labelStep, starter = {}, {}, {}
	for s, step in ipairs(steps) do
		if step.label then labelStep[step.label] = s end
		for _, goal in ipairs(step.goals) do
			if goal.t == "turnin" and goal.quest then turnStep[goal.quest] = s end
			if goal.t == "accept" and goal.item and goal.quest then starter[goal.item] = goal.quest end
		end
	end
	local db = NG.db
	db.progress = db.progress or {}
	local key = charKey()
	db.progress[key] = db.progress[key] or {}
	local mine = db.progress[key]
	mine[meta.id] = mine[meta.id] or { anchor = 0, tick = {} }
	state = mine[meta.id]
	state.anchor = state.anchor or 0
	state.tick = state.tick or {}
	lastSig = nil
	view.title = meta.title
	view.steps = {}
	view.current = 1
	view.onCheck = function(index, done)
		state.tick[index] = done and true or nil
		if not done and index <= state.anchor then state.anchor = index - 1 end
		lastSig = nil
		schedule()
	end
	view.onSelect = function(index)
		state.anchor = math.max(0, index - 1)
		for s in pairs(state.tick) do if s >= index then state.tick[s] = nil end end
		lastSig = nil
		schedule()
	end
	NG:LoadGuide(view)
end

local function startLog()
	if logReady or not guide then return end
	logReady = true
	memo = {}
	readPlayer()
	local resume = resumePoint()
	if resume > state.anchor then state.anchor = resume end
	Engine.Evaluate()
end

-- /ng restart, /ng skip
function Engine.Command(msg)
	if not state then return false end
	if msg == "restart" then
		state.anchor, state.tick = 0, {}
		lastSig = nil
		Engine.Evaluate()
		return true
	elseif msg == "skip" then
		if view.current then state.tick[view.current] = true end
		lastSig = nil
		Engine.Evaluate()
		return true
	end
	return false
end

NG:AddModule("Engine", function()
	NG:On("PLAYER_ENTERING_WORLD", function()
		if not guide then Engine.Load() end
		if not logReady then C_Timer.After(3, startLog) end
	end)
	NG:On("QUEST_LOG_UPDATE", function()
		if not logReady then startLog() else schedule() end
	end)
	NG:On("QUEST_TURNED_IN", function(_, q)
		if q then recentTurnIn[q] = true end
		schedule()
	end)
	for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP",
		"PLAYER_XP_UPDATE", "PLAYER_MONEY", "SKILL_LINES_CHANGED", "HEARTHSTONE_BOUND" }) do
		NG:On(ev, schedule)
	end
end)
