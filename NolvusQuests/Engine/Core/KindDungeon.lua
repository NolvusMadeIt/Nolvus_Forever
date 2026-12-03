

































local ADDON, ns = (...), NolvusQuests
local type, format = type, string.format

local KD = {}
ns.KindDungeon = KD

local Engine = ns.Engine
Engine.KindModels = Engine.KindModels or {}
local M = Engine.KindModels

local function D() return ns.Dungeons end

local function openGuide() local En = ns.Engine; return En and En.GetGuide and En.GetGuide() end

function KD.KeyOf(def)
	if type(def) ~= "table" then return nil end
	if type(def.dungeon) == "string" then return def.dungeon end
	local lk = def.lookup
	if type(lk) == "table" and (lk.kind == "pickup" or lk.kind == "handin") and type(lk.id) == "string" then return lk.id end
	local Dg = D()
	return Dg and Dg.Find and type(def.title) == "string" and Dg.Find(def.title) or nil
end


local function keyOf(view)
	local Dg = D()
	if not (Dg and Dg.IsEnabled() and Dg.Load()) then return nil end
	local key = KD.KeyOf(view and view.guide or openGuide())
	return key and Dg.Get(key) and key or nil
end

local function player()
	local Lk = ns.Lookup
	return Lk and Lk.PlayerInfo and Lk.PlayerInfo() or { level = UnitLevel and UnitLevel("player") or 1 }
end

function M.brief(view)
	local key = keyOf(view)
	if not key then return nil end
	local Dg = D()
	local d = Dg.Get(key)
	return { key = key, name = d.name, art = Dg.Art and Dg.Art(key) or nil }
end

function M.ready(view)
	local key = keyOf(view)
	if not key then return nil end
	local d = D().Get(key)
	local level = player().level or 1
	local fl = math.ceil(d.floor or d.minLevel or 1)
	if level >= fl then return nil end
	return { level = level, floor = fl }
end






local cached = {}
local function forget() cached = {} end
for _, e in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do ns.RegisterEvent(e, forget) end
for _, m in ipairs({ "PLAYER_SKIPPED_QUEST", "PLAYER_UNSKIPPED_QUEST", "CODEX_LOADED", "QUESTDB_LOADED" }) do ns.On(m, forget) end

local ranks
local function professionRanks()
	local Lk, C, out = ns.Lookup, ns.Compat, {}
	for line in pairs(Lk and Lk.PROFESSIONS or {}) do out[#out + 1] = line .. ":" .. tostring(C.GetSkillRank(line)) end
	table.sort(out)
	return table.concat(out, " ")
end
ns.RegisterEvent("SKILL_LINES_CHANGED", function()
	local now = professionRanks()
	if now ~= ranks then
		ranks = now
		forget()
	end
end)
KD.Forget = forget



function M.skipped(view)
	local key = keyOf(view)
	if not key then return nil end
	local list = ns.CharState().skippedQuests
	if type(list) ~= "table" or not next(list) then return nil end
	local level = player().level
	local e = cached[key]
	if not (e and e.level == level) then
		local plan = D().PickupPlan(key)

		if not plan then return nil end
		e = { list = plan.skipped or {}, level = level }
		cached[key] = e
	end
	if #e.list == 0 then return nil end
	local C, Cx = ns.Compat, ns.Codex
	local items = {}
	for i, s in ipairs(e.list) do
		local id = s.quest.id
		local rec = s.by ~= id and Cx and Cx.Quest and Cx.Quest(s.by) or nil
		items[i] = { quest = id, title = C.GetQuestTitle(id) or s.quest.title, by = s.by,
			byTitle = s.by ~= id and (C.GetQuestTitle(s.by) or ns.Names.Quest(s.by) or (rec and rec.title)) or nil }
	end
	return { key = key, count = #items, items = items }
end

local function quests(n) return n == 1 and ns.L["1 quest"] or format(ns.L["%d quests"], n) end


function KD.RunFacts(c)
	local q, xp = quests(c.n), D().RunXP(c.xp)
	if xp then return format(ns.L["+%s, about %s XP"], q, xp) end
	return format(ns.L["+%s"], q)
end

function M.tracker()
	local Dg = D()
	return Dg and Dg.Run and Dg.Run.Model() or nil
end



local function picks() return ns.CharState().nextRunPicks end

function M.nextrun(view)
	local g = (view and view.guide) or openGuide()
	local step = type(g) == "table" and view and g.steps and g.steps[view.index]
	local list = type(step) == "table" and step.nextRun
	if type(list) ~= "table" or #list == 0 then return nil end
	local C, En, picked = ns.Compat, ns.Engine, picks() or {}
	local open, left, cover = {}, {}, {}
	for _, c in ipairs(list) do
		local q = c.quest
		if not (C.IsQuestCompleted(q) or C.IsOnQuest(q)) then
			if En.IsQuestSkipped(q) then
				left[#left + 1] = c
				cover[q] = true
			elseif not picked[q] then
				open[#open + 1] = c
				cover[q] = true
			end
		end
	end
	if #open == 0 and #left == 0 then return nil end
	local covers, object = {}, nil
	for gi, gv in ipairs(view.goals or {}) do
		if gv.t == "accept" and gv.quest and cover[gv.quest] then covers[#covers + 1] = gi end
	end

	for _, sg in ipairs(step.goals or {}) do
		if sg.t == "accept" and sg.quest and cover[sg.quest] and sg.object then object = true end
	end
	local n, xp, other = 0, 0, #open > 0
	for _, c in ipairs(open) do
		n, xp = n + c.n, xp + c.xp
		if not c.other then other = false end
	end
	return { key = g.dungeon, npc = step.title, object = object, open = open, left = left, n = n, xp = xp, other = other or nil, covers = covers,
		header = true }
end

function KD.NextRunLine(c, title)
	local L = ns.L
	if (c.of or 0) >= 3 then return format(L["Run %d of %d: %s is done inside %s."], c.run, c.of, title, c.name) end
	return format(L["%s is done inside %s."], title, c.name)
end

function KD.PickNextRun(m)
	local st = ns.CharState()
	st.nextRunPicks = st.nextRunPicks or {}
	for _, c in ipairs(m.open) do st.nextRunPicks[c.quest] = true end
end

function KD.LeaveNextRun(m)
	for _, c in ipairs(m.open) do ns.Engine.SkipQuest(c.quest, true, true) end
end
