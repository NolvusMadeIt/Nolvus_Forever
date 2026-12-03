


































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Dungeons = ns.Dungeons

local type, ipairs, pairs, tonumber, max, lower = type, ipairs, pairs, tonumber, math.max, string.lower

local Run = {}
Dungeons.Run = Run

Run.LOOT_SECONDS = 180
Run.LOOT_MAX = 3

local TRACKED = { party = true, raid = true }
local key
local loot = {}

local function C() return ns.Compat end
local function now() return GetTime and GetTime() or 0 end

local function state()
	local cs = ns.CharState()
	local s = cs.dungeonRun
	if type(s) ~= "table" or type(s.dead) ~= "table" then
		s = { dead = {} }
		cs.dungeonRun = s
	end
	return s
end




local rev, memoAt, memoRev, memo = 0, nil, nil, nil

local function changed()
	rev = rev + 1
	ns.Fire("DUNGEON_RUN_CHANGED", key)
end

function Run.Key() return key end

local function itemCount(id)
	return tonumber(C().GetItemCount(id)) or 0
end

local function held(id) return C().IsOnQuest(id) and true or false end


local function needOf(q, item)
	for _, o in ipairs(q and q.objectives or {}) do
		if (o.k == "item" or o.type == "item") and o.id == item then return tonumber(o.n or o.count) or 1 end
	end
	return 1
end

local function questOf(id)
	return (key and Dungeons.Quest(key, id)) or (ns.Codex and ns.Codex.Quest and ns.Codex.Quest(id)) or nil
end

local function titleOf(id, q)
	return C().GetQuestTitle(id) or (q and q.title) or ""
end



local function standing(e, t)
	if t >= e.untilAt then return false end
	if itemCount(e.item) >= e.need then return false end
	if e.how == "starts" then return not (held(e.quest) or C().IsQuestCompleted(e.quest)) end
	return held(e.quest) and not C().IsQuestReadyForTurnIn(e.quest)
end

local function prune(t)
	local kept, gone = {}, false
	for _, e in ipairs(loot) do
		if standing(e, t) then kept[#kept + 1] = e else gone = true end
	end
	loot = kept
	return gone
end

function Run.Killed(boss, t)
	if not (key and boss) then return end
	t = t or now()
	state().dead[boss.order] = true
	for _, tie in ipairs(boss.quests or {}) do
		local id, item = tie.id, tie.item
		local q = item and questOf(id)
		local want
		if tie.how == "item" then
			want = held(id) and not C().IsQuestReadyForTurnIn(id) and itemCount(item) < needOf(q, item)
		elseif tie.how == "starts" then
			want = not (held(id) or C().IsQuestCompleted(id)) and itemCount(item) < 1
		end
		if want then
			local e = { item = item, itemName = C().GetItemName(item) or tie.itemName, boss = boss.name, quest = id,
				questTitle = titleOf(id, q), how = tie.how, need = tie.how == "item" and needOf(q, item) or 1,
				untilAt = t + Run.LOOT_SECONDS }
			table.insert(loot, 1, e)
		end
	end
	while #loot > Run.LOOT_MAX do loot[#loot] = nil end
	if #loot > 0 and ns.After then ns.After(Run.LOOT_SECONDS + 0.5, function() if prune(now()) then changed() end end) end
	changed()
end







local function facts(q)
	local out = {}
	for i, o in ipairs(q and q.objectives or {}) do
		out[i] = { k = o.k or o.type, id = o.id, name = o.name or o.text, useItem = o.useItem }
	end
	return out
end



local function bossFor(f, bosses)
	if not (f and f.id) then return nil end
	for _, b in ipairs(bosses) do
		if f.k == "kill" and b.npc == f.id then return b end
		if f.k == "item" then
			for _, tie in ipairs(b.quests or {}) do if tie.item == f.id then return b end end
			for _, it in ipairs(b.loot or {}) do if it == f.id then return b end end
		end
	end
	return nil
end



local function heldQuests(bosses)
	local out, seen = {}, {}
	for _, q in ipairs(Dungeons.Quests(key)) do
		if not seen[q.id] and held(q.id) then
			seen[q.id] = true
			out[#out + 1] = { id = q.id, q = q }
		end
	end
	local Cx = ns.Codex
	for _, id in ipairs(C().GetLogQuests()) do
		if not seen[id] then
			local rec = Cx and Cx.Quest and Cx.Quest(id)
			for _, f in ipairs(rec and facts(rec) or {}) do
				if bossFor(f, bosses) then
					seen[id] = true
					out[#out + 1] = { id = id, q = rec }
					break
				end
			end
		end
	end
	return out
end

local function pendingFor(quest, item)
	for _, e in ipairs(loot) do
		if e.quest == quest and e.item == item then return true end
	end
	return false
end

local function objectives(h, bosses)
	local fs = facts(h.q)
	local lines = C().GetQuestObjectives(h.id) or {}
	local out = {}
	for i, o in ipairs(lines) do
		local label = C().ObjectiveLabel(o.text)
		local f = (#fs == #lines) and fs[i] or nil
		if not f then
			for _, x in ipairs(fs) do
				if x.name and label ~= "" and lower(x.name) == lower(label) then f = x; break end
			end
		end
		if label == "" then label = f and f.name or "" end
		local b = bossFor(f, bosses)
		out[#out + 1] = { text = label, cur = o.numFulfilled, max = o.numRequired, done = o.finished,
			boss = b and b.name or nil, pending = (f and f.k == "item" and pendingFor(h.id, f.id)) or false }
	end
	return out
end





local build
function Run.Model(t)
	if not key then return nil end
	t = t or now()
	if memoAt == t and memoRev == rev and memo ~= nil then return memo or nil end
	local m = build(t)
	memoAt, memoRev, memo = t, rev, m or false
	return m
end

function build(t)
	local d = Dungeons.Get(key)
	if not d then return nil end
	prune(t)
	local bosses = Dungeons.Bosses(key)
	local hs = heldQuests(bosses)
	if #hs == 0 and #loot == 0 then return nil end
	local m = { key = key, name = d.name, loot = loot, quests = {}, use = {} }
	for _, h in ipairs(hs) do
		local done = C().IsQuestReadyForTurnIn(h.id) and true or false
		m.quests[#m.quests + 1] = { id = h.id, title = titleOf(h.id, h.q), done = done, objectives = objectives(h, bosses) }
		if not done then
			for _, f in ipairs(facts(h.q)) do
				if f.useItem and itemCount(f.useItem) > 0 then m.use[#m.use + 1] = { item = f.useItem, quest = h.id } end
			end
		end
	end
	return m
end





local function bossBy(field, value)
	if not (key and value) then return nil end
	for _, b in ipairs(Dungeons.Bosses(key)) do
		if b[field] == value then return b end
	end
	return nil
end

local function onDied(_, guid)
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return end
	local kind, _, _, _, _, id = strsplit("-", guid)
	if kind ~= "Creature" then return end
	local b = bossBy("npc", tonumber(id))
	if b and not b.encounter and not state().dead[b.order] then Run.Killed(b) end
end

local listening = false
local function listen(on)
	if on == listening then return end
	listening = on
	if on then ns.RegisterEvent("UNIT_DIED", onDied) else ns.UnregisterEvent("UNIT_DIED", onDied) end
end

local function where()
	local inside, kind = C().IsInInstance()
	if not (inside and TRACKED[kind]) then return nil end
	if not Dungeons.IsEnabled() or not Dungeons.Load() then return nil end
	return Dungeons.ForMap(C().GetInstanceMapID())
end

local function check()
	local was = key
	key = where()
	if key then
		local s = state()
		local St = ns.Maps and ns.Maps.GetInstanceStatus and ns.Maps.GetInstanceStatus()
		local entered = St and St.run and St.run.entered or nil
		if s.key ~= key or (entered and s.entered ~= entered) then
			s.key, s.entered, s.dead = key, entered, {}
			loot = {}
		end
		local needDeaths = false
		for _, b in ipairs(Dungeons.Bosses(key)) do
			if b.npc and not b.encounter then needDeaths = true; break end
		end
		listen(needDeaths)
	else
		listen(false)
		loot = {}
	end
	if was ~= key or key then changed() end
end
Run.Check = check

ns.RegisterEvent("PLAYER_ENTERING_WORLD", check)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", check)
ns.RegisterEvent("ENCOUNTER_START", function()
	if not key then return end
	if #loot > 0 then
		loot = {}
		changed()
	end
end)
ns.RegisterEvent("ENCOUNTER_END", function(_, encounterID, _, _, _, success)
	if not key or success ~= 1 and success ~= true then return end
	local b = bossBy("encounter", encounterID)
	if b then Run.Killed(b) end
end)
local function recount()
	if not key then return end
	prune(now())
	changed()
end
ns.RegisterEvent("BAG_UPDATE_DELAYED", recount)
ns.RegisterEvent("QUEST_LOG_UPDATE", recount)
