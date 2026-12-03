





















































local ADDON, ns = (...), NolvusQuests
local Q = ns.QuestDB

local AB = {}
ns.AuctionBuys = AB

local type, ipairs, tonumber, floor = type, ipairs, tonumber, math.floor

ns.RegisterDefaults("qol", { auctionBuys = true })

AB.LONG_FARM = 20
AB.NODE_CHANCE = 50
AB.AT_AUCTIONEER = 40
local MAX_DROPPERS = 8
local LOOKAHEAD = 40
local QUEST_CLASS = 12


local TRADEABLE_BIND = { [0] = true, [2] = true, [3] = true }


local GATHER = { [9] = 182, [7] = 186 }

function AB.On() return ns.Get("qol.auctionBuys") and true or false end

local function C() return ns.Compat end






local function itemRecord(id)
	return Q.IsLoaded() and Q.ItemRecord(id) or nil
end

local function hasVendor(rec)
	local first = 3 + 2 * (rec[2] or 0)
	return #rec > first + 2 * (rec[first] or 0)
end



local function objectives(objs, q)
	local o = objs[q]
	if o == nil then
		local r = Q.QuestRecord(q)
		o = r and type(r[Q.F.OBJ]) == "table" and r[Q.F.OBJ] or false
		objs[q] = o
	end
	return o
end


local function objectiveCount(objs, q, id)
	local obj = objectives(objs, q)
	if not obj then return nil end
	for k = 1, #obj, 3 do
		if obj[k] == 2 and obj[k + 1] == id then return obj[k + 2] or 1 end
	end
	return nil
end


local function bestOf(rec, first, n, ids)
	local best
	for k = 0, n - 1 do
		local id, c = rec[first + 2 * k], rec[first + 2 * k + 1]
		if c then
			for j = 1, #ids do
				if ids[j] == id and (best == nil or c > best) then best = c end
			end
		end
	end
	return best
end


local function namedSources(goal)
	if not goal then return nil end
	local from = goal.fromNpcs
	if type(from) == "table" and #from > 0 then
		local ids = {}
		for i, f in ipairs(from) do ids[i] = f.npc end
		return ids
	end
	if type(goal.fromId) == "number" then
		local ids = { goal.fromId, goal.fromAlsoId }
		if goal.fromKind == "object" then return nil, ids end
		return ids
	end
	return nil
end





local waiting = {}
local codexWanted = false


local function tradeable(id)
	local Cp = C()
	if Cp.ItemKind(id) == QUEST_CLASS then return false end
	local bind = Cp.ItemBinding(id)
	if bind == nil then
		waiting[id] = true
		Cp.RequestItem(id)
		return nil
	end
	return TRADEABLE_BIND[bind] == true
end



local function atAuctioneer(goal, X)
	if not (goal and goal.map and goal.x and goal.y and X.WithRole) then return false end
	local Cp = C()
	local c, wx, wy = Cp.MapToWorld(goal.map, goal.x, goal.y, goal.f)
	if not c then return false end
	local reach = AB.AT_AUCTIONEER * AB.AT_AUCTIONEER
	for _, id in ipairs(X.WithRole("auctioneer")) do
		local npc = X.Npc(id)
		for _, s in ipairs(npc and npc.spawns or {}) do
			if s.map == goal.map then
				local sc, sx, sy = Cp.MapToWorld(s.map, s.x, s.y, s.f)
				if sc == c and (sx - wx) ^ 2 + (sy - wy) ^ 2 <= reach then return true end
			end
		end
	end
	return false
end


local function sourceless(id, goal)
	local X = ns.Codex
	if not (X and X.IsLoaded and X.Item) then return false end
	if not X.IsLoaded() then
		if C().InCombat() then
			codexWanted = true
			return nil
		end
		if not (X.Load and X.Load()) then return false end
	end
	if atAuctioneer(goal, X) then return "ah" end
	local item = X.Item(id)
	for _, s in ipairs(item and item.sources or {}) do
		if s.type == "craft" then return "made" end
	end
	return false
end

local function farmReason(id, count, goal, rec)
	local n = rec[2] or 0
	local oi = 3 + 2 * n
	local no = rec[oi] or 0
	local Cp = C()
	local classID, subclassID = Cp.ItemKind(id)
	local skill = classID == 7 and GATHER[subclassID] or nil
	local gathers = skill and Cp.GetSkillRank(skill) ~= nil
	local npcs, objects = namedSources(goal)
	local chance
	if npcs then
		chance = bestOf(rec, 3, n, npcs)
		if chance == nil then

			if n < MAX_DROPPERS then return false end
			chance = rec[2 + 2 * n]
		end
	elseif objects then
		chance = bestOf(rec, oi + 1, no, objects)
		if chance == nil then return false end
		if skill and chance >= AB.NODE_CHANCE and not gathers then return "gather", nil, skill end
	else
		local nodes = false
		if n > 0 then chance = rec[4] end
		for k = 0, no - 1 do
			local c = rec[oi + 2 + 2 * k]
			if c and c >= AB.NODE_CHANCE then
				if skill and not gathers then
					nodes = true
				elseif chance == nil or c > chance then
					chance = c
				end
			end
		end
		if chance == nil then
			if nodes then return "gather", nil, skill end
			return sourceless(id, goal)
		end
	end
	if not chance or chance <= 0 then return false end
	local kills = count / (chance / 100)
	if kills < AB.LONG_FARM then return false end
	return "farm", floor(kills + 0.5)
end


function AB.Judge(id, count, goal, buys)
	if type(id) ~= "number" or (buys and buys[id]) then return false end
	local rec = itemRecord(id)
	if not rec or hasVendor(rec) then return false end
	local trade = tradeable(id)
	if not trade then return trade end
	return farmReason(id, count, goal, rec)
end







local function questFor(objs, steps, s, id)
	for t = s, math.min(#steps, s + LOOKAHEAD) do
		local goals = steps[t].goals
		for i = 1, goals and #goals or 0 do
			local q = goals[i].quest
			if type(q) == "number" and objectiveCount(objs, q, id) then return q end
		end
	end
	return nil
end

local function open(q, id)
	local Cp, E = C(), ns.Engine
	if Cp.IsQuestCompleted(q) then return false end
	if E and E.IsQuestSkipped and E.IsQuestSkipped(q) then return false end
	return not Q.HandsOver(q, id)
end

local function questTitle(q, goal)
	return Q.GetQuestTitle(q) or (goal and goal.title) or C().GetQuestTitle(q) or tostring(q)
end

local function itemName(id, w, rec)
	local N = ns.Names
	return C().GetItemName(id) or (N and N.Item and N.Item(id)) or w.itemName or (rec and rec[1]) or ("#" .. id)
end

local judged = {}
local cache = {}

local function judge(scope)
	local cands, pending = {}, false
	local M = ns.Materials
	if not AB.On() or (M and M.SelfFound and M.SelfFound()) then return cands, pending end

	if not Q.IsLoaded() then return cands, Q.IsWanted() end
	local Cp, E = C(), ns.Engine
	local objs = {}
	local wants, order = {}, {}
	local function want(id, q, count, goal)
		local w = wants[id]
		if not w then
			w = { quests = {}, qorder = {}, goals = {} }
			wants[id] = w
			order[#order + 1] = id
		end
		if not w.quests[q] then
			w.quests[q] = 0
			w.qorder[#w.qorder + 1] = { id = q, title = questTitle(q, goal) }
		end
		if count > w.quests[q] then w.quests[q] = count end
		if goal then
			w.goals[#w.goals + 1] = goal
			w.itemName = w.itemName or goal.itemName
		end
	end
	local buys = {}





	local optionalOnly = {}
	local function wantObjectives(q)
		if optionalOnly[q] then return end
		local obj = objectives(objs, q)
		if not obj then return end
		for k = 1, #obj, 3 do
			local id = obj[k + 1]
			if obj[k] == 2 and type(id) == "number" and open(q, id) then
				want(id, q, obj[k + 2] or 1)
			end
		end
	end
	local g = E and E.GetGuide and E.GetGuide()
	local steps = g and type(g.steps) == "table" and g.steps
	local live = steps and E.GetLiveStep and E.GetLiveStep()
	if live and E.Applies then
		for s = 1, #steps do
			local goals = steps[s].goals
			for i = 1, goals and #goals or 0 do
				local goal = goals[i]
				if goal.t == "buy" and type(goal.item) == "number" and E.Applies(s, i) then buys[goal.item] = true end
				local q = goal.quest
				if type(q) == "number" and optionalOnly[q] ~= false then
					optionalOnly[q] = (goal.optional or steps[s].optional) and true or false
				end
			end
		end
		for s = 1, #steps do
			local goals = steps[s].goals
			for i = 1, goals and #goals or 0 do
				local goal = goals[i]
				if not goal.optional and not steps[s].optional then
					local id, q = goal.item, goal.quest
					local collect = goal.t == "collect" and type(id) == "number" and not goal.npc
					local allItems = goal.t == "complete" or goal.t == "turnin"
					if collect and not q then q = questFor(objs, steps, s, id) end
					if (collect or allItems) and q and not optionalOnly[q] and (s >= live or Cp.IsOnQuest(q)) and E.Applies(s, i) then
						if allItems then
							wantObjectives(q)
						elseif open(q, id) then
							want(id, q, tonumber(goal.count) or objectiveCount(objs, q, id) or 1, goal)
						end
					end
				end
			end
		end
	end
	if scope == "all" then
		for _, q in ipairs(Cp.GetLogQuests()) do if not optionalOnly[q] then wantObjectives(q) end end
	end
	for _, id in ipairs(order) do
		local w = wants[id]
		local count = 0
		for _, qe in ipairs(w.qorder) do count = count + w.quests[qe.id] end
		local why, kills, skill
		local tries = #w.goals > 0 and w.goals or { false }
		for _, goal in ipairs(tries) do
			local v, k, sk = AB.Judge(id, count, goal or nil, buys)
			if v == nil then
				pending = true
			elseif v then
				why, kills, skill = v, k, sk
				break
			end
		end
		if why then
			cands[#cands + 1] = { item = id, name = itemName(id, w, itemRecord(id)), count = count, quests = w.qorder,
				why = why, kills = kills, skill = skill }
		end
	end
	return cands, pending
end

function AB.List(scope)
	scope = scope == "guide" and "guide" or "all"
	local hit = cache[scope]
	if hit then return hit.list, hit.pending end
	local j = judged[scope]
	if not j then
		local cands, pending = judge(scope)
		j = { cands = cands, pending = pending }
		judged[scope] = j
	end

	local list, Cp, M = {}, C(), ns.Materials
	for _, c in ipairs(j.cands) do
		local have = M and M.Have and tonumber((M.Have(c.item))) or Cp.GetItemCount(c.item, true) or 0
		if have < c.count then
			list[#list + 1] = { item = c.item, name = c.name, need = c.count - have, have = have, count = c.count,
				quests = c.quests, why = c.why, kills = c.kills, skill = c.skill }
		end
	end
	cache[scope] = { list = list, pending = j.pending }
	return list, j.pending
end










local announcing, arrivals, rejudged = false, false, false
local counted
local function sameList(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do
		local x, y = a[i], b[i]
		if x.item ~= y.item or x.need ~= y.need or x.have ~= y.have or x.count ~= y.count then return false end
	end
	return true
end
local function unchanged(before)
	for scope, hit in pairs(before) do
		local list, pending = AB.List(scope)
		if pending ~= hit.pending or not sameList(list, hit.list) then return false end
	end
	return true
end
local function announce()
	if announcing then return end
	announcing = true
	ns.After(0.2, function()
		announcing = false
		local arrived, judgedAgain, before = arrivals, rejudged, counted
		arrivals, rejudged, counted = false, false, nil
		if not judgedAgain and before and unchanged(before) then return end
		ns.Fire("AUCTION_BUYS_CHANGED", arrived)
	end)
end

local function changed()
	judged, cache = {}, {}
	rejudged = true
	announce()
end
AB.Changed = changed

local function recount()
	counted = counted or cache
	cache = {}
	announce()
end

local function arrived()
	arrivals = true
	changed()
end

for _, msg in ipairs({ "STEP_CHANGED", "GUIDE_CHANGED", "NAMES_LOADED" }) do ns.On(msg, changed) end
ns.On("MATERIALS_PRICES", arrived)
for _, msg in ipairs({ "QUESTDB_STARTED", "CODEX_LOADED" }) do ns.On(msg, arrived) end
ns.On("MATERIALS_COUNTS", recount)
ns.RegisterEvent("BAG_UPDATE_DELAYED", recount)
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "SKILL_LINES_CHANGED" }) do
	ns.RegisterEvent(event, changed)
end
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id)
	if id and waiting[id] then
		waiting[id] = nil
		arrived()
	end
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if codexWanted then
		codexWanted = false
		arrived()
	end
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "qol" or path == "qol.auctionBuys" then changed() end
end)
