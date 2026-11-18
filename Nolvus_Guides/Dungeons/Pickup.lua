local ADDON, ns = ...
local L = ns.L
local Dungeons = ns.Dungeons

local type, ipairs, pairs, format = type, ipairs, pairs, string.format
local max = math.max

local KIND = "pickup"
local FAR = 1e9

local function LK() return ns.Lookup end

local function done(id) return ns.Compat.IsQuestCompleted(id) and true or false end
local function inLog(id) return ns.Compat.IsOnQuest(id) and true or false end

local function closed(pq)
	for _, by in ipairs(type(pq.closedBy) == "table" and pq.closedBy or {}) do
		if done(by) or inLog(by) then return true end
	end
	return false
end

local function located(p)
	return type(p) == "table" and p.map ~= nil and p.x ~= nil and p.y ~= nil
end

local function endPoint(e)
	if not (e and e.spawn) then return nil end
	local s = e.spawn
	return { kind = e.npc and "npc" or "object", id = e.npc or e.object, name = e.name, map = s.map, x = s.x, y = s.y, f = s.f }
end

local function sideOK(pt, p)
	if pt.kind ~= "npc" then return true end
	local npc = ns.Codex and ns.Codex.Npc(pt.id)
	return not npc or LK().SideOK(npc.faction, p)
end

function Dungeons.Giver(pq, from, rec)
	local s = pq.start
	if pq.startItem or pq.inside or (s and (s.kind == "item" or s.inside)) then return nil end
	local Lk = LK()
	rec = rec or (ns.Codex and ns.Codex.Quest(pq.id))
	local st = rec and rec.start
	if st and st.item and st.item[1] then return nil end
	local p = Lk.PlayerInfo()
	local page = s and (s.kind == "npc" or s.kind == "object") and s.id and located(s) and sideOK(s, p)
		and { kind = s.kind, id = s.id, name = s.name, map = s.map, x = s.x, y = s.y, f = s.f } or nil
	local givers = st and (#(st.npc or {}) + #(st.object or {})) or 0
	if page and givers <= 1 then return page end
	if givers > 0 then
		local e = Lk.QuestEnd(st, from, p)
		if e and e.hostile then return nil end
		if e then return endPoint(e) end
	end
	return page
end

local function hasClass(list, class)
	if type(list) ~= "table" or #list == 0 or not class then return true end
	for _, c in ipairs(list) do
		if c == class then return true end
	end
	return false
end

local NOT_YOURS = { faction = true, race = true, class = true }

local function errand(r, from, p)
	if #(r.objectives or {}) > 0 then return false end
	if r.repFaction and r.repStanding
		and (tonumber((ns.Compat.GetFactionStanding(r.repFaction))) or 4) < r.repStanding then
		return false
	end
	local st = r.start
	if not st or (st.item and st.item[1]) then return false end
	local Lk = LK()
	local g = Lk.QuestEnd(st, from, p)
	if not (g and g.spawn and not g.hostile) then return false end
	local e = Lk.QuestEnd(r["end"], g.spawn, p)
	return (e and e.spawn and not e.hostile) and true or false
end

local function ledSide(key, pq)
	local Lk, C = LK(), ns.Codex
	local side
	local function by(id)
		local q = Dungeons.Quest(key, id)
		local r = C.Quest(id)
		local s = (r and Lk.QuestSide(r)) or (q and q.faction)
		if s == "AH" or (side and s and s ~= side) then side = false end
		if side ~= false and s then side = s end
	end
	for _, id in ipairs(type(pq.closedBy) == "table" and pq.closedBy or {}) do by(id) end
	for _, q in ipairs(Dungeons.Quests(key)) do
		for _, id in ipairs(q.chain or {}) do
			if id == pq.id then by(q.id) end
		end
	end
	return side or nil
end

local function notYours(key, pq, rec, p)
	local Lk = LK()
	if rec then
		local why = Lk.QuestBlock(rec, p)
		if NOT_YOURS[why] then return why end
	end
	local side = (rec and Lk.QuestSide(rec)) or pq.faction or ledSide(key, pq)
	if not Lk.SideOK(side, p) then return "faction" end
	if not hasClass(pq.classes, p.class) then return "class" end
	return nil
end

local function startsAt(r, ends)
	local st = r.start
	if not (st and type(ends) == "table") then return false end
	for _, kind in ipairs({ "npc", "object" }) do
		for _, a in ipairs(st[kind] or {}) do
			for _, b in ipairs(ends[kind] or {}) do
				if a == b then return true end
			end
		end
	end
	return false
end

local function preDone(r)
	for _, id in ipairs(r.pre or {}) do
		if not done(id) then return false end
	end
	local any = r.preAny or {}
	if #any == 0 then return true end
	for _, id in ipairs(any) do
		if done(id) then return true end
	end
	return false
end

local function withBreadcrumbs(pq, rec, pre, onPage, from, p, closedBy)
	local ids = type(pq.chain) == "table" and pq.chain or nil
	if not ids or #pre == 0 then return pre end
	local C, Lk = ns.Codex, LK()
	local named = { [pq.id] = true }
	local function name(r)
		for _, id in ipairs(r.pre or {}) do named[id] = true end
		for _, id in ipairs(r.preAny or {}) do named[id] = true end
	end
	name(rec)
	for _, r in ipairs(pre) do
		named[r.id] = true
		name(r)
	end
	local before = {}
	for _, id in ipairs(ids) do
		local b = not (named[id] or onPage[id] or done(id) or inLog(id)) and C.Quest(id) or nil
		if b and not Lk.QuestBlock(b, p) and preDone(b) and errand(b, from, p) then
			for _, r in ipairs(pre) do
				if not inLog(r.id) and startsAt(r, b["end"]) then
					local list = before[r.id] or {}
					before[r.id] = list
					list[#list + 1] = b
					closedBy[id] = { r.id }
					break
				end
			end
		end
	end
	if not next(before) then return pre end
	local out = {}
	for _, r in ipairs(pre) do
		for _, b in ipairs(before[r.id] or {}) do out[#out + 1] = b end
		out[#out + 1] = r
	end
	return out
end

function Dungeons.PickupPlan(key)
	local d = Dungeons.Get(key)
	if not d then return nil, "unknown" end
	local Lk, C = LK(), ns.Codex
	if not (Lk and Lk.QuestChain and C) then return nil, "missing" end
	local Q = ns.QuestDB
	if Q and Q.Load and not Q.IsLoaded() then Q.Load() end
	local p = Lk.PlayerInfo()
	local from = ns.PlayerPoint()
	local reach = max(p.level or 1, d.minLevel or 1)
	local quests = Dungeons.Quests(key)
	local onPage = {}
	for _, q in ipairs(quests) do onPage[q.id] = true end
	local plan = { dungeon = d, take = {}, carried = {}, done = 0, later = 0, closedBy = {} }
	for _, pq in ipairs(quests) do
		local rec = C.Quest(pq.id)
		if not notYours(key, pq, rec, p) then
			if done(pq.id) then
				plan.done = plan.done + 1
			elseif inLog(pq.id) then
				plan.carried[#plan.carried + 1] = pq
			elseif closed(pq) then
				plan.done = plan.done + 1
			elseif ((rec and rec.minLevel) or pq.minLevel or 1) > reach then
				plan.later = plan.later + 1
			else
				local giver = Dungeons.Giver(pq, from, rec)
				local pre, ok, wait = {}, giver ~= nil, false
				if ok and rec then
					local chain = Lk.QuestChain(pq.id, p)
					for i = 1, #chain - 1 do
						local r = chain[i]
						if (onPage[r.id] and not errand(r, from, p)) or NOT_YOURS[Lk.QuestBlock(r, p)] then ok = false end
						if (r.minLevel or 1) > reach then wait = true end
						pre[#pre + 1] = r
					end
				end
				if ok and wait then
					plan.later = plan.later + 1
				elseif ok then
					pre = withBreadcrumbs(pq, rec, pre, onPage, from, p, plan.closedBy)
					plan.take[#plan.take + 1] = { quest = pq, rec = rec, giver = giver, pre = pre }
				end
			end
		end
	end
	local onTheWay = {}
	for _, t in ipairs(plan.take) do
		for _, r in ipairs(t.pre) do onTheWay[r.id] = true end
	end
	if next(onTheWay) then
		local take = {}
		for _, t in ipairs(plan.take) do
			if not onTheWay[t.quest.id] then take[#take + 1] = t end
		end
		plan.take = take
		local carried = {}
		for _, pq in ipairs(plan.carried) do
			if not onTheWay[pq.id] then carried[#carried + 1] = pq end
		end
		plan.carried = carried
	end
	return plan
end

---------------------------------------------------------------------------
-- The route
---------------------------------------------------------------------------

local function savedOrder(field, key)
	local s = ns.CharState()
	local all = type(s[field]) == "table" and s[field] or nil
	return all and type(all[key]) == "table" and all[key] or nil
end

local function saveOrder(field, key, order)
	local s = ns.CharState()
	if type(s[field]) ~= "table" then s[field] = {} end
	s[field][key] = order
end

local function acceptGoal(pq, rec, g)
	local goal = { t = "accept", quest = pq.id, title = pq.title or (rec and rec.title),
		map = g.map, x = g.x, y = g.y, f = g.f == "e" and "e" or nil, minLevel = (rec and rec.minLevel) or pq.minLevel,
		closedBy = type(pq.closedBy) == "table" and pq.closedBy or nil }
	if g.kind == "object" then
		goal.object, goal.objName = g.id, g.name
	else
		goal.npc, goal.npcName = g.id, g.name
	end
	goal.z = LK().SpawnZ(g.kind == "object" and "object" or "npc", g.id, g)
	return goal
end

local EXACT = 12

function Dungeons.PlanStops(stops, from, finish, travel)
	local n = #stops
	local memoT = {}
	local function T(a, b)
		if a == nil or b == nil then return FAR end
		if a == b then return 0 end
		local row = memoT[a]
		if not row then
			row = {}
			memoT[a] = row
		end
		local t = row[b]
		if t == nil then
			t = travel(a, b) or FAR
			row[b] = t
		end
		return t
	end
	local function outOf(i) return i == 0 and from or stops[i].outP end
	local function tail(i) return finish and T(outOf(i), finish) or 0 end
	local pow = {}
	for i = 1, n do pow[i] = 2 ^ (i - 1) end
	local function has(mask, i) return math.floor(mask / pow[i]) % 2 == 1 end
	local function ready(mask, i)
		if has(mask, i) then return false end
		for _, d in ipairs(stops[i].deps) do
			if not has(mask, d) then return false end
		end
		return true
	end
	local order = {}
	if n == 0 then return order, tail(0) end
	if n <= EXACT then
		local full, memo, nextOf = 2 ^ n - 1, {}, {}
		local function best(mask, last)
			if mask == full then return tail(last) end
			local id = mask * (n + 1) + last
			local c = memo[id]
			if c then return c end
			local here = outOf(last)
			local bc, bi = math.huge, nil
			for i = 1, n do
				if ready(mask, i) then
					local v = T(here, stops[i].inP) + best(mask + pow[i], i)
					if v < bc then bc, bi = v, i end
				end
			end
			memo[id], nextOf[id] = bc, bi
			return bc
		end
		local total = best(0, 0)
		local mask, last = 0, 0
		while mask ~= full do
			local i = nextOf[mask * (n + 1) + last]
			if not i then break end
			order[#order + 1] = i
			mask, last = mask + pow[i], i
		end
		if #order == n then return order, total end
		order = {}
	end
	local mask, last = 0, 0
	for _ = 1, n do
		local bc, bi = math.huge, nil
		for i = 1, n do
			if ready(mask, i) then
				local v = T(outOf(last), stops[i].inP)
				if v < bc then bc, bi = v, i end
			end
		end
		if not bi then break end
		order[#order + 1] = bi
		mask, last = mask + pow[bi], bi
	end
	local function cost(o)
		local c, prev = 0, 0
		for _, i in ipairs(o) do
			c = c + T(outOf(prev), stops[i].inP)
			prev = i
		end
		return c + tail(prev)
	end
	local function valid(o)
		local pos = {}
		for p, i in ipairs(o) do pos[i] = p end
		for p, i in ipairs(o) do
			for _, d in ipairs(stops[i].deps) do
				if not pos[d] or pos[d] > p then return false end
			end
		end
		return true
	end
	local c = cost(order)
	local improved, rounds = true, 0
	while improved and rounds < 50 do
		improved, rounds = false, rounds + 1
		for a = 1, #order do
			for b = 1, #order do
				if a ~= b then
					local o = {}
					for k, v in ipairs(order) do o[k] = v end
					local moved = table.remove(o, a)
					table.insert(o, b, moved)
					if valid(o) then
						local oc = cost(o)
						if oc < c then order, c, improved = o, oc, true end
					end
				end
			end
		end
	end
	return order, c
end

local function stopsOf(plan, from)
	local Lk = LK()
	local stops, byKey = {}, {}
	local function add(s)
		stops[#stops + 1] = s
		byKey[s.key] = #stops
		return s
	end
	for _, t in ipairs(plan.take) do
		local prev
		local deps = {}
		for _, r in ipairs(t.pre) do
			local k = "q" .. r.id
			if not byKey[k] then
				local start = endPoint(Lk.QuestEnd(r.start, from))
				local finish = endPoint(Lk.QuestEnd(r["end"], start or from))
				add({ key = k, rec = r, inP = start, outP = finish or start, deps = {} })
			end
			local s = stops[byKey[k]]
			if prev and prev ~= byKey[k] then
				local dup = false
				for _, d in ipairs(s.deps) do dup = dup or d == prev end
				if not dup then s.deps[#s.deps + 1] = prev end
			end
			prev = byKey[k]
			deps[#deps + 1] = k
		end
		table.sort(deps)
		local g = t.giver
		local gk = "g" .. g.kind .. g.id
		local k = #deps > 0 and (gk .. "<" .. table.concat(deps, ",")) or gk
		local s = stops[byKey[k] or 0]
		if not s then
			local idx = {}
			for i, dk in ipairs(deps) do idx[i] = byKey[dk] end
			s = add({ key = k, giverKey = gk, giver = g, inP = g, outP = g, deps = idx, accepts = {} })
		end
		s.accepts[#s.accepts + 1] = t
	end
	return stops
end

function Dungeons.OrderStops(stops, from, finish, field, key)
	local order
	if from then
		order = Dungeons.PlanStops(stops, from, finish, LK().Travel)
		local keys = {}
		for i, s in ipairs(order) do keys[i] = stops[s].key end
		saveOrder(field, key, keys)
		return order
	end
	local rank = {}
	for i, k in ipairs(savedOrder(field, key) or {}) do rank[k] = i end
	local placed = {}
	order = {}
	for _ = 1, #stops do
		local bi, br
		for i, s in ipairs(stops) do
			local ok = not placed[i]
			for _, d in ipairs(s.deps) do ok = ok and placed[d] end
			local r = rank[s.key] or (1000 + i)
			if ok and (not br or r < br) then bi, br = i, r end
		end
		if not bi then break end
		placed[bi] = true
		order[#order + 1] = bi
	end
	return order
end

local function route(key, plan)
	local Lk = LK()
	local from = ns.PlayerPoint()
	local stops = stopsOf(plan, from)
	local e = plan.dungeon.entrance
	local finish = located(e) and { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil } or nil
	local order = Dungeons.OrderStops(stops, from, finish, "dungeonPickup", key)
	local steps, pos, lastGiver = {}, from, nil
	for _, i in ipairs(order) do
		local s = stops[i]
		if s.giver then
			local step = lastGiver == s.giverKey and steps[#steps] or nil
			if not step then
				step = { title = s.giver.name or L["Quest giver"], goals = {} }
				steps[#steps + 1] = step
			end
			for _, t in ipairs(s.accepts) do step.goals[#step.goals + 1] = acceptGoal(t.quest, t.rec, s.giver) end
			lastGiver = s.giverKey
		else
			local step = Lk.QuestStep(s.rec, s.inP or pos)
			local by = plan.closedBy and plan.closedBy[s.rec.id]
			if by and step then
				for _, g in ipairs(step.goals or {}) do
					if g.t == "accept" and g.quest == s.rec.id then g.closedBy = by end
				end
			end
			steps[#steps + 1] = step
			lastGiver = nil
		end
		pos = s.outP or pos
	end
	return steps
end

function Dungeons.PickupGuide(key)
	local plan, err = Dungeons.PickupPlan(key)
	if not plan then return nil, err end
	if #plan.take == 0 then return nil, "nothing" end
	local d = plan.dungeon
	local steps = route(key, plan)
	if #steps == 0 then return nil, "nothing" end
	local last = { title = d.name, goals = {} }
	for _, pq in ipairs(plan.carried) do
		last.goals[#last.goals + 1] = { t = "note", text = format(L["In your log already: %s"], pq.title or "") }
	end
	local e = d.entrance
	if located(e) then
		local enemy = Dungeons.EnemyEntrance and Dungeons.EnemyEntrance(key)
		if enemy then last.note = enemy end
		last.goals[#last.goals + 1] = { t = "goto", text = L["Enter"] .. " " .. d.name, map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil }
	end
	last.goals[#last.goals + 1] = { t = "note", text = format(L["After the run: open this dungeon's page (/nolvus dungeons %s) and choose Hand in the quests."], d.name) }
	steps[#steps + 1] = last
	return { title = format(L["%s: pick up the quests"], d.name), steps = steps, dungeon = key }
end

function Dungeons.PickUp(key)
	if not Dungeons.IsEnabled() then return nil, "off" end
	local Lk = LK()
	if not (Lk and Lk.Guide) then return nil, "missing" end
	return Lk.Guide(KIND, key)
end

if ns.Lookup and ns.Lookup.RegisterPlanner then
	ns.Lookup.RegisterPlanner(KIND, function(key)
		if not Dungeons.IsEnabled() then return nil, "off" end
		local ok, reason = Dungeons.Load()
		if not ok then return nil, reason end
		return Dungeons.PickupGuide(key)
	end)
end

---------------------------------------------------------------------------
-- One quest's giver
---------------------------------------------------------------------------

local function chainPoint(key, id, rec, from)
	local Lk = LK()
	local cq = Dungeons.Quest(key, id)
	if inLog(id) then
		local e = rec and endPoint(Lk.QuestEnd(rec["end"], from))
		if e then return e, true end
		if cq and located(cq.finish) then return cq.finish, true end
		return nil
	end
	if cq then
		local g = Dungeons.Giver(cq, from, rec)
		if g then return g, false end
		local s = cq.start
		if located(s) and not s.inside and (s.kind == "item" or cq.startItem) then return s, false end
	end
	local e = rec and Lk.QuestEnd(rec.start, from)
	return e and not e.hostile and endPoint(e) or nil, false
end

function Dungeons.GiverTarget(key, questId)
	local pq = Dungeons.Quest(key, questId)
	if not pq then return nil end
	if not (done(questId) or inLog(questId)) then
		local Lk, C = LK(), ns.Codex
		local rec = Lk and Lk.QuestChain and C and C.Quest(questId)
		if rec then
			local first = Lk.QuestChain(questId, Lk.PlayerInfo())[1]
			if first and first.id ~= questId then
				local pt, turnIn = chainPoint(key, first.id, first, ns.PlayerPoint())
				if pt then return pt, pt.name, first.title, turnIn end
			end
		else
			for _, cid in ipairs(pq.chain or {}) do
				if not done(cid) then
					local cq = Dungeons.Quest(key, cid)
					local pt, turnIn = chainPoint(key, cid, nil, nil)
					if pt then return pt, pt.name, cq and cq.title, turnIn end
					break
				end
			end
		end
	end
	local g = Dungeons.Giver(pq, ns.PlayerPoint())
	if g then return g, g.name end
	local s = pq.start
	if located(s) and (s.inside or s.kind == "item" or pq.startItem) then return s, s.name end
	return nil
end
