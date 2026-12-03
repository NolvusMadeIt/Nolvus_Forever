


















































































































































































































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Dungeons = ns.Dungeons

local type, ipairs, pairs, format, sort = type, ipairs, pairs, string.format, table.sort
local max = math.max

local KIND = "pickup"
local FAR = 1e9
local MIN_DROP = 25
local SAME_SPOT = 10

Dungeons.OFFER_MARGIN = 1




Dungeons.PICKUP_DETOUR = 10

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







local function sourced(id)
	local it = id and ns.Codex and ns.Codex.Item(id)
	return type(it) == "table" and type(it.sources) == "table" and #it.sources > 0
end
local function codexStartItem(st)
	local id = st and st.item and st.item[1]
	if id and (#(st.npc or {}) + #(st.object or {})) > 0 and not sourced(id) then return nil end
	return id
end
local function pageStartItem(pq)
	local id = type(pq.startItem) == "table" and pq.startItem.id or nil
	local s = pq.start
	if id and s and (s.kind == "npc" or s.kind == "object") and s.id and not sourced(id) then return nil end
	return id
end

function Dungeons.Giver(pq, from, rec)
	local s = pq.start
	if pageStartItem(pq) or pq.inside or (s and (s.kind == "item" or s.inside)) then return nil end
	local Lk = LK()
	rec = rec or (ns.Codex and ns.Codex.Quest(pq.id))
	local st = rec and rec.start
	if codexStartItem(st) then return nil end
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

function Dungeons.Ender(pq, from, rec)
	local f = pq.finish
	local page = f and (f.kind == "npc" or f.kind == "object") and f.id and located(f)
		and { kind = f.kind, id = f.id, name = f.name, map = f.map, x = f.x, y = f.y, f = f.f } or nil
	local Lk = LK()
	local p = Lk.PlayerInfo()
	if page and sideOK(page, p) then return page end
	rec = rec or (ns.Codex and ns.Codex.Quest(pq.id))
	local e = rec and Lk.QuestEnd(rec["end"], from, p)
	if e and not e.hostile then return endPoint(e) end
	return page or endPoint(e)
end


local function startItemOf(pq, rec)
	local own = pageStartItem(pq)
	if own then return own end
	local s = pq.start
	if s and s.kind == "item" and s.id then return s.id end
	return codexStartItem(rec and rec.start)
end

local function byChance(a, b) return (a.chance or 0) > (b.chance or 0) end

function Dungeons.StartDrops(key, pq, rec)
	local C = ns.Codex
	if not C then return nil end
	rec = rec or C.Quest(pq.id)
	local id = startItemOf(pq, rec)
	local item = id and C.Item(id)
	if not item then return nil end
	local out = { item = id, itemName = item.name, inside = {}, outside = {} }
	for _, src in ipairs(item.sources or {}) do
		local kind, sid, r
		if src.type == "drop" and src.npc then
			kind, sid, r = "npc", src.npc, C.Npc(src.npc)
		elseif src.type == "object" and src.object then
			kind, sid, r = "object", src.object, C.Object(src.object)
		end
		if r then
			local d = { kind = kind, id = sid, name = r.name, chance = src.chance, spawns = r.spawns, faction = r.faction,
				requiresQuests = src.requiresQuests }
			if (src.instance or r.instance) == key then
				out.inside[#out.inside + 1] = d
			elseif not (src.instance or r.instance) and r.spawns and #r.spawns > 0 then
				out.outside[#out.outside + 1] = d
			end
		end
	end
	sort(out.inside, byChance)
	sort(out.outside, byChance)
	return out
end






local function spawnOn(spawns, from, zone)
	local Lk = LK()
	local best, t = Lk.Nearest(spawns, from)
	if not (best and zone) or best.map == zone then return best end
	local own = {}
	for _, s in ipairs(spawns) do if s.map == zone then own[#own + 1] = s end end
	local o, ot = Lk.Nearest(own, from)
	if o and (not t or not ot or ot <= t + SAME_SPOT) then return o end
	return best
end

function Dungeons.DropPoint(key, pq, from, rec)
	local d = Dungeons.StartDrops(key, pq, rec)
	if not d then return nil end
	local dg = Dungeons.Get(key)
	local zone = dg and dg.entrance and dg.entrance.map







	local only = #d.inside == 0
	local blocked
	for _, s in ipairs(d.outside) do
		if (s.chance and s.chance >= MIN_DROP) or (only and s.kind == "npc" and not s.faction) then
			local p = spawnOn(s.spawns, from, zone)
			if p then
				local point = { kind = "drop", source = s.kind, id = s.id, name = s.name, map = p.map, x = p.x, y = p.y, f = p.f, z = p.z,
					item = d.item, itemName = d.itemName, chance = s.chance, requiresQuests = s.requiresQuests }
				if (ns.Compat.GetItemCount(d.item, true) or 0) > 0 then return point end
				local steps, why, q = LK().DropQuestSteps(s, LK().PlayerInfo(), from)
				if steps then point.dropSteps = steps; return point end
				point.dropBlocked, point.dropQuest = why, q
				blocked = blocked or point
			end
		end
	end
	return blocked
end

local function hasClass(list, class)
	if type(list) ~= "table" or #list == 0 or not class then return true end
	for _, c in ipairs(list) do
		if c == class then return true end
	end
	return false
end




local NOT_YOURS = { faction = true, race = true, class = true, profession = true }








local function errand(r, from, p)
	if #(r.objectives or {}) > 0 then return false end
	if r.repFaction and r.repStanding
		and (tonumber((ns.Compat.GetFactionStanding(r.repFaction))) or 4) < r.repStanding then
		return false
	end
	local st = r.start
	if not st or codexStartItem(st) then return false end
	local Lk = LK()
	local g = Lk.QuestEnd(st, from, p)
	if not (g and g.spawn and not g.hostile) then return false end
	local e = Lk.QuestEnd(r["end"], g.spawn, p)
	return (e and e.spawn and not e.hostile) and true or false
end










local function placedOut(x) return x and not x.instance and type(x.spawns) == "table" and #x.spawns > 0 end
local function outsideFirst(r, nextRec, from, p, e)
	local objs = r.objectives or {}
	if #objs == 0 or not nextRec then return false end
	local C = ns.Codex
	for _, o in ipairs(objs) do
		local ok = false
		if (o.type == "kill" or o.type == "talk") and o.id then ok = placedOut(C.Npc(o.id))
		elseif o.type == "object" and o.id then ok = placedOut(C.Object(o.id))
		elseif o.type == "item" and o.id then
			local it = C.Item(o.id)
			for _, src in ipairs(it and it.sources or {}) do
				local x = (src.type == "drop" and src.npc and C.Npc(src.npc)) or (src.type == "object" and src.object and C.Object(src.object)) or nil
				if not src.instance and placedOut(x) then ok = true end
			end
		end
		if not ok then return false end
	end
	local ends, starts = r["end"] or {}, nextRec.start or {}
	local same = false
	for _, kind in ipairs({ "npc", "object" }) do
		for _, a in ipairs(ends[kind] or {}) do
			for _, b in ipairs(starts[kind] or {}) do if a == b then same = true end end
		end
	end
	if not same then return false end
	local Lk = LK()
	local g = Lk.QuestEnd(r.start, from, p)
	if not (g and g.spawn and not g.hostile) then return false end
	local en = Lk.QuestEnd(ends, g.spawn, p)
	if not (en and en.spawn and not en.hostile) then return false end
	if not (e and e.map and e.x and e.y) then return false end
	if en.spawn.map == e.map then return true end
	local there = { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil }
	local a, b = Lk.Travel(there, en.spawn), Lk.Travel(en.spawn, there)
	return a ~= nil and b ~= nil and a + b <= Dungeons.PICKUP_DETOUR * 60
end







local function startable(r, before, from, p)
	local Lk = LK()
	local st = r.start
	local g = Lk.QuestEnd(st, from, p)
	local e = Lk.QuestEnd(r["end"], g and g.spawn or from, p)
	if not (e and e.spawn) then return false end
	if g and g.spawn then return true end
	local item = st and st.item and st.item[1]
	if not item then return false end
	if (tonumber(ns.Compat.GetItemCount(item, true)) or 0) > 0 then return true end
	for _, b in ipairs(before) do
		for _, list in ipairs({ b.rewards or {}, b.choices or {} }) do
			for _, id in ipairs(list) do
				if id == item then return true end
			end
		end
	end
	return false
end












local function insideOnly(r)
	local C = ns.Codex
	local function inside(x) return x and x.instance and not (x.spawns and #x.spawns > 0) end
	for _, o in ipairs(r.objectives or {}) do
		if (o.type == "kill" or o.type == "talk") and o.id then
			if inside(C.Npc(o.id)) then return true end
		elseif o.type == "object" and o.id then
			if inside(C.Object(o.id)) then return true end
		elseif o.type == "item" and o.id then
			local it = C.Item(o.id)
			local sources = it and it.sources or {}
			local within, outside = false, false
			for _, src in ipairs(sources) do
				local x = (src.type == "drop" and src.npc and C.Npc(src.npc)) or (src.type == "object" and src.object and C.Object(src.object)) or nil
				if (src.type == "drop" or src.type == "object") and src.instance then
					within = true
				elseif not x then
					outside = true
				elseif x.instance then
					within = true
				elseif x.spawns and #x.spawns > 0 then
					outside = true
				end
			end
			if within and not outside then return true end
		end
	end
	return false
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



	for _, id in ipairs(type(pq.closedBy) == "table" and pq.closedBy or {}) do
		if Dungeons.Quest(key, id) then by(id) end
	end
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
Dungeons.PreDone = preDone








local function dropErrand(key, r, from, p)
	if #(r.objectives or {}) > 0 or not preDone(r) then return false end
	local d = Dungeons.DropPoint(key, r, from, r)
	if not d then return false end
	local e = LK().QuestEnd(r["end"], d, p)
	return (e and e.spawn and not e.hostile) and true or false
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



		if b and b.level and ns.Compat.IsQuestTrivial(b.level, p.level) then b = nil end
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









































Dungeons.DETOUR = 300
local DETOUR = Dungeons.DETOUR
local NEAR = 150

local function continentOf(pt)
	return pt and pt.map and (ns.Compat.MapToWorld(pt.map, pt.x, pt.y, pt.f)) or nil
end




local function dropDetours(plan, from, p)
	local Lk, C = LK(), ns.Codex
	local T = Lk.Travel
	local recs, at, named, ids = {}, {}, {}, {}
	local stops = {}
	local function stop(pt) if located(pt) then stops[#stops + 1] = pt end end
	local function add(id, r, pt)
		if recs[id] or not r then return end
		recs[id], at[id] = r, pt
		ids[#ids + 1] = id
	end
	for _, t in ipairs(plan.take) do
		add(t.quest.id, t.rec or C.Quest(t.quest.id), t.giver)
		for _, q in ipairs(t.pre) do
			local g = Lk.QuestEnd(q.start, from, p)
			add(q.id, q, g and g.spawn)
		end
	end
	table.sort(ids)
	for _, r in pairs(recs) do
		for _, id in ipairs(r.pre or {}) do named[id] = true end
		for _, id in ipairs(r.preAny or {}) do named[id] = true end
	end


	local crumbs = {}
	for _, id in ipairs(ids) do
		local r = recs[id]
		if not named[id] and not inLog(id) and #(r.objectives or {}) == 0 and located(at[id]) and not startsAt(r, r["end"]) then
			for _, tid in ipairs(ids) do
				if tid ~= id and located(at[tid]) and startsAt(recs[tid], r["end"]) then
					crumbs[id] = crumbs[id] or {}
					crumbs[id][#crumbs[id] + 1] = tid
				end
			end
		end
	end
	if not next(crumbs) then return plan end


	stop(from)
	stop(plan.dungeon.entrance)
	for _, id in ipairs(ids) do
		if not crumbs[id] then
			stop(at[id])
			local e = Lk.QuestEnd(recs[id]["end"], at[id] or from, p)
			stop(e and e.spawn)
		end
	end







	local function afterOwn(r)
		local list
		for _, k in ipairs({ "pre", "preAny" }) do
			for _, pid in ipairs(r[k] or {}) do
				if recs[pid] then
					local e = Lk.QuestEnd(recs[pid]["end"], at[pid] or from, p)
					if e and located(e.spawn) then
						list = list or {}
						list[#list + 1] = e.spawn
					end
				end
			end
		end
		if list and located(plan.dungeon.entrance) then list[#list + 1] = plan.dungeon.entrance end
		return list
	end
	local drop = {}
	plan.breadcrumbs = {}
	for _, id in ipairs(ids) do
		local targets = crumbs[id]
		if targets then
			local g = at[id]
			local c, near = continentOf(g), false

			local sea = c ~= nil
			for _, tid in ipairs(targets) do
				local tc = continentOf(at[tid])
				if tc == nil or tc == c then sea = false end
			end
			local own = afterOwn(recs[id])
			local anchors = own or (sea and located(from) and { from }) or stops
			for _, a in ipairs(anchors) do near = near or continentOf(a) == c end
			local best
			for _, a in ipairs(anchors) do
				for _, tid in ipairs(targets) do
					local x, y, z = T(a, g), T(g, at[tid]), T(a, at[tid])
					if x and y and z and (not best or x + y - z < best) then best = x + y - z end
				end
			end
			local far = c ~= nil and not near
			drop[id] = far or (best ~= nil and (best > DETOUR or (sea and best > NEAR)))
			plan.breadcrumbs[#plan.breadcrumbs + 1] = { id = id, targets = targets, detour = best, far = far, sea = sea, taken = not drop[id] }
		end
	end
	if not next(drop) then return plan end
	local take = {}
	for _, t in ipairs(plan.take) do
		if not drop[t.quest.id] then
			local pre = {}
			for _, q in ipairs(t.pre) do
				if not drop[q.id] then pre[#pre + 1] = q end
			end
			t.pre = pre
			take[#take + 1] = t
		end
	end
	plan.take = take
	return plan
end












local function crumbsFirst(plan, key)
	local C = ns.Codex
	local function recOf(t) return t.rec or C.Quest(t.quest.id) end
	local function crumb(r)
		return r and #(r.objectives or {}) == 0 and not startsAt(r, r["end"])
	end
	local function onWay(id, r)
		for _, t in ipairs(plan.take) do
			local tr = recOf(t)
			if t.quest.id ~= id and not t.crumbOf and tr and startsAt(tr, r["end"]) then
				for _, q in ipairs(t.pre) do
					if q.id == id then return true end
				end
				t.pre[#t.pre + 1] = r
				local pq = Dungeons.Quest(key, id)
				plan.closedBy[id] = (pq and type(pq.closedBy) == "table" and pq.closedBy) or { t.quest.id }
				return true
			end
		end
		return false
	end
	local take = {}
	for _, t in ipairs(plan.take) do
		local r = recOf(t)
		if #t.pre == 0 and crumb(r) and onWay(t.quest.id, r) then
			t.crumbOf = true
		else
			take[#take + 1] = t
		end
	end
	plan.take = take
	local carried = {}
	for _, pq in ipairs(plan.carried) do
		local r = C.Quest(pq.id)
		if not (crumb(r) and onWay(pq.id, r)) then carried[#carried + 1] = pq end
	end
	plan.carried = carried
	return plan
end





function Dungeons.OfferLevel(pq, rec)
	local qlvl = (rec and tonumber(rec.level)) or tonumber(pq.level) or 0
	return max(qlvl - Dungeons.OFFER_MARGIN, (rec and rec.minLevel) or pq.minLevel or 1)
end







local function moneyOnly(pq, rec)
	local r = type(pq.rewards) == "table" and pq.rewards or nil
	local money = r and tonumber(r.money)
	if not (money and money > 0) then return false end
	if tonumber(r.xp) or (rec and tonumber(rec.xp)) then return false end
	if type(r.items) == "table" and #r.items > 0 then return false end
	if rec and ((type(rec.rewards) == "table" and #rec.rewards > 0) or (type(rec.choices) == "table" and #rec.choices > 0)) then return false end
	return true
end







local WAY_SAVES = 180
local function wayPortal(pq, d, from)
	local e = d and d.entrance
	local items = type(pq.rewards) == "table" and pq.rewards.items
	local T = ns.Nav and ns.Nav.travel
	if not (located(e) and type(items) == "table" and T and ns.Nav.GetTravelData) then return nil end
	for _, t in ipairs(ns.Nav.GetTravelData().portals or {}) do
		if t.item and t.b and t.b.map == e.map then
			for _, it in ipairs(items) do
				if it.id == t.item and not it.choice then
					local saves
					local travel = LK().Travel
					local there = { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil }
					local direct = from and travel(from, there)
					local to, on = direct and travel(from, t.a), direct and travel(t.b, there)
					if to and on and direct - (to + (t.seconds or 5) + on) >= WAY_SAVES then saves = direct - (to + (t.seconds or 5) + on) end
					return { to = T.PlaceName(t.b) or t.name, from = T.PlaceName(t.a) or "", item = it.name or "", saves = saves }
				end
			end
		end
	end
	return nil
end






local AT_GIVER = 25
local function yards(a, b)
	local W = ns.Compat.MapToWorld
	local c1, x1, y1 = W(a.map, a.x, a.y, a.f)
	local c2, x2, y2 = W(b.map, b.x, b.y, b.f)
	if not (c1 and c2) or c1 ~= c2 then return nil end
	return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end
local function atGiver(rec, g)
	local out = {}
	if not (rec and g.kind ~= "drop" and located(g)) then return out end
	local step = LK().QuestStep(rec, g)
	for _, goal in ipairs(step and step.goals or {}) do
		local d = goal.t == "collect" and goal.fromKind == "object" and located(goal) and yards(goal, g)
		if d and d <= AT_GIVER then out[#out + 1] = goal end
	end
	return out
end

function Dungeons.PickupPlan(key, offer)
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
	local plan = { dungeon = d, take = {}, carried = {}, done = 0, later = 0, waiting = {}, closedBy = {}, skipped = {} }
	local function wait(pq, level, needs)
		plan.later = plan.later + 1
		plan.waiting[#plan.waiting + 1] = { quest = pq, level = level, needs = needs }
	end






	local chosen = {}
	local function closes(a, b)
		local q = Dungeons.Quest(key, a)
		for _, by in ipairs(q and type(q.closedBy) == "table" and q.closedBy or {}) do
			if by == b then return true end
		end
		return false
	end
	local function clashes(id)
		local q = Dungeons.Quest(key, id)
		for _, by in ipairs(q and type(q.closedBy) == "table" and q.closedBy or {}) do
			if (chosen[by] or inLog(by)) and closes(by, id) then return true end
		end
		return false
	end



	local skips = ns.CharState().skippedQuests
	local function skippedBy(pq, rec)
		if type(skips) ~= "table" or not next(skips) then return nil end
		if skips[pq.id] == true then return pq.id end
		if not rec then return nil end
		for _, r in ipairs(Lk.QuestChain(pq.id, p, clashes)) do
			if skips[r.id] == true and not done(r.id) then return r.id end
		end
		return nil
	end
	for _, pq in ipairs(quests) do
		local rec = C.Quest(pq.id)
		local by = not (done(pq.id) or inLog(pq.id)) and skippedBy(pq, rec) or nil
		if not notYours(key, pq, rec, p) then
			if done(pq.id) then
				plan.done = plan.done + 1
			elseif inLog(pq.id) then
				plan.carried[#plan.carried + 1] = pq
			elseif closed(pq) then
				plan.done = plan.done + 1
			elseif moneyOnly(pq, rec) then


			elseif pq.direct then



			elseif by then


				plan.skipped[#plan.skipped + 1] = { quest = pq, by = by }
			elseif ((rec and rec.minLevel) or pq.minLevel or 1) > reach then


				if Dungeons.Giver(pq, from, rec) or Dungeons.DropPoint(key, pq, from, rec) then wait(pq, (rec and rec.minLevel) or pq.minLevel) end
			elseif offer and Dungeons.OfferLevel(pq, rec) > (p.level or 1) then


				if Dungeons.Giver(pq, from, rec) or Dungeons.DropPoint(key, pq, from, rec) then wait(pq, Dungeons.OfferLevel(pq, rec)) end
			else


				local giver = Dungeons.Giver(pq, from, rec) or (rec and preDone(rec) and Dungeons.DropPoint(key, pq, from, rec)) or nil
				local pre, ok, waitOn = {}, giver ~= nil, nil
				if ok and rec then
					local chain = Lk.QuestChain(pq.id, p, clashes)
					for i = 1, #chain - 1 do
						local r = chain[i]





						local outFirst = chain[i + 1] and insideOnly(chain[i + 1]) and outsideFirst(r, chain[i + 1], from, p, d.entrance)
						if (onPage[r.id] and not (errand(r, from, p) or dropErrand(key, r, from, p) or outFirst)) or NOT_YOURS[Lk.QuestBlock(r, p)] then ok = false end



						if (r.minLevel or 1) > reach and (not waitOn or r.minLevel > waitOn.minLevel) then waitOn = r end





						if not inLog(r.id) and not startable(r, pre, from, p)
							and not (preDone(r) and Dungeons.DropPoint(key, r, from, r)) then ok = false end



						if not inLog(r.id) and insideOnly(r) then ok = false end
						pre[#pre + 1] = r
					end
				end



				local function checkDrop(drop)
					if not (drop and drop.dropBlocked) then return end
					local q = drop.dropQuest
					if drop.dropBlocked == "level" and q then
						if not waitOn or (q.minLevel or 1) > (waitOn.minLevel or 1) then waitOn = q end
					else ok = false end
				end
				checkDrop(giver)
				for _, r in ipairs(pre) do
					if not inLog(r.id) then checkDrop(Dungeons.DropPoint(key, r, from, r)) end
				end


				if ok and clashes(pq.id) then ok = false end
				for _, r in ipairs(ok and pre or {}) do
					if clashes(r.id) then ok = false; break end
				end
				if ok and waitOn then
					wait(pq, max(waitOn.minLevel, (rec and rec.minLevel) or pq.minLevel or 1), waitOn)
				elseif ok then
					pre = withBreadcrumbs(pq, rec, pre, onPage, from, p, plan.closedBy)
					plan.take[#plan.take + 1] = { quest = pq, rec = rec, giver = giver, pre = pre, way = rec and wayPortal(pq, d, from) or nil }
					chosen[pq.id] = true
					for _, r in ipairs(pre) do chosen[r.id] = true end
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
	plan = crumbsFirst(dropDetours(plan, from, p), key)




	plan.fetch = {}
	for _, pq in ipairs(offer and {} or plan.carried) do
		local rec = C.Quest(pq.id)
		local g = rec and not ns.Compat.IsQuestReadyForTurnIn(pq.id) and Dungeons.Giver(pq, from, rec)
		for _, goal in ipairs(g and atGiver(rec, g) or {}) do
			if (tonumber(ns.Compat.GetItemCount(goal.item, true)) or 0) < (goal.count or 1) then
				plan.fetch[#plan.fetch + 1] = { quest = pq, rec = rec, giver = g, fetch = true }
				break
			end
		end
	end
	return plan
end


local function firstLevel(plan)
	local lo, same = nil, true
	for _, w in ipairs(plan and plan.waiting or {}) do
		if type(w.level) == "number" then
			if lo and w.level ~= lo then same = false end
			if not lo or w.level < lo then lo = w.level end
		end
	end
	return lo, same
end

function Dungeons.PickupLabel(plan)
	local take, n = plan and #plan.take or 0, plan and #plan.waiting or 0
	local lo, same = firstLevel(plan)
	if n == 0 or not lo then return L["Pick up the quests"] end
	if take == 0 then return format(L["Pick up the quests from level %d"], lo) end
	return format(same and L["Pick up the quests (%d now · %d at level %d)"] or L["Pick up the quests (%d now · %d from level %d)"], take, n, lo)
end

function Dungeons.WaitingLines(plan)
	local out = {}
	for _, w in ipairs(plan and plan.waiting or {}) do
		local title = ns.Quoted(w.quest.title) or ""
		if w.needs then
			out[#out + 1] = format(L["%s: level %d, needs %s first"], title, w.level, ns.Quoted(w.needs.title) or "")
		else
			out[#out + 1] = format(L["%s: level %d"], title, w.level)
		end
	end
	return out
end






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
		minLevel = (rec and rec.minLevel) or pq.minLevel, closedBy = type(pq.closedBy) == "table" and pq.closedBy or nil }
	if rec then LK().AcceptPre(goal, rec) end
	if g.kind == "drop" then
		goal.item, goal.itemName = g.item, g.itemName
		return goal
	end
	if g.kind == "quest" then return goal end
	goal.map, goal.x, goal.y, goal.f = g.map, g.x, g.y, g.f == "e" and "e" or nil
	if g.kind == "object" then
		goal.object, goal.objName = g.id, g.name
	else
		goal.npc, goal.npcName = g.id, g.name

		goal.candidates = rec and LK().GiverCandidates(rec.start, g) or nil
	end
	goal.z = LK().SpawnZ(g.kind == "object" and "object" or "npc", g.id, g)


	if rec and rec.rotation then
		goal.optional = true
		local text = format(L["%s offers one of these a week: take it if it is this week's."], g.name or L["Quest giver"])
		goal.note = goal.note and (text .. " " .. goal.note) or text
	end

	return LK().GhostOnly(goal)
end





local function collectGoal(d)
	local goal = { t = "collect", item = d.item, itemName = d.itemName, count = 1, map = d.map, x = d.x, y = d.y, f = d.f == "e" and "e" or nil }
	if d.source == "object" then
		goal.object, goal.objName = d.id, d.name
	else
		goal.npc, goal.npcName = d.id, d.name
		goal.z = LK().SpawnZ("npc", d.id, d)
		goal.from, goal.fromId, goal.fromKind = d.name, d.id, "npc"
		local r = ns.Codex and ns.Codex.Npc(d.id)
		if r then
			goal.fromRank = (r.boss and 3) or (r.rare and r.elite and 2) or (r.elite and 1) or (r.rare and 4) or nil
			if r.faction == "A" or r.faction == "H" or r.faction == "AH" then goal.fromFaction = r.faction end
		end
	end
	return goal
end







local EXACT = 12
local AT_HAND = 15












function Dungeons.PlanStops(stops, from, finish, travel, opts)
	local n = #stops
	local cap = opts and opts.cap
	local pause = opts and opts.pause



	local memoT, placeKey = {}, {}
	local function pk(p)
		local k = placeKey[p]
		if not k then
			k = type(p) == "table" and p.map and (p.map .. ":" .. tostring(p.x) .. ":" .. tostring(p.y) .. ":" .. tostring(p.f)) or p
			placeKey[p] = k
		end
		return k
	end
	local function T(a, b)
		if pause then pause() end
		if a == nil or b == nil then return FAR end
		if a == b then return 0 end
		local ka, kb = pk(a), pk(b)
		if ka == kb then return 0 end
		local row = memoT[ka]
		if not row then
			row = {}
			memoT[ka] = row
		end
		local t = row[kb]
		if t == nil then
			t = travel(a, b) or FAR
			row[kb] = t
		end
		return t
	end
	local function outOf(i) return i == 0 and from or stops[i].outP end
	local function tail(i) return finish and T(outOf(i), finish) or 0 end
	local function delta(i) return stops[i].log or 0 end

	local pow = {}
	for i = 1, n do pow[i] = 2 ^ (i - 1) end
	local function has(mask, i) return math.floor(mask / pow[i]) % 2 == 1 end

	local openMemo = {}
	local function openOf(mask)
		local v = openMemo[mask]
		if v then return v end
		v = 0
		for i = 1, n do
			if has(mask, i) then v = v + delta(i) end
		end
		openMemo[mask] = v
		return v
	end
	local function ready(mask, i)
		if has(mask, i) then return false end
		for _, d in ipairs(stops[i].deps) do
			if not has(mask, d) then return false end
		end
		if cap and delta(i) > 0 and openOf(mask) + delta(i) > cap then return false end
		return true
	end
	local order = {}
	if n == 0 then return order, tail(0) end





	local mask0, last0, cost0 = 0, 0, 0
	while true do
		local here, bc, bi = outOf(last0), math.huge, nil
		for i = 1, n do
			if ready(mask0, i) and T(from, stops[i].inP) <= AT_HAND then
				local v = T(here, stops[i].inP)
				if v < bc then bc, bi = v, i end
			end
		end
		if not bi then break end
		order[#order + 1] = bi
		mask0, last0, cost0 = mask0 + pow[bi], bi, cost0 + bc
	end
	local fixed = #order
	local function prefix()
		local o = {}
		for k = 1, fixed do o[k] = order[k] end
		return o
	end
	if fixed == n then return order, cost0 + tail(last0) end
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
		local total = cost0 + best(mask0, last0)
		local mask, last = mask0, last0
		while mask ~= full do
			local i = nextOf[mask * (n + 1) + last]
			if not i then break end
			order[#order + 1] = i
			mask, last = mask + pow[i], i
		end
		if #order == n then return order, total end
		order = prefix()
	end


	local deps = {}
	for i = 1, n do
		local set = {}
		for _, d in ipairs(stops[i].deps) do set[d] = true end
		deps[i] = set
	end
	local function capOk(o)
		if not cap then return true end
		local open = 0
		for _, i in ipairs(o) do
			open = open + delta(i)
			if open > cap then return false end
		end
		return true
	end
	local function valid(o)
		if #o ~= n then return false end
		local pos = {}
		for p, i in ipairs(o) do pos[i] = p end
		for p, i in ipairs(o) do
			if not pos[i] then return false end
			for d in pairs(deps[i]) do
				if not pos[d] or pos[d] > p then return false end
			end
		end
		return capOk(o)
	end
	local candidates = {}

	local near = prefix()
	local mask, last = mask0, last0
	for _ = fixed + 1, n do
		local bc, bi = math.huge, nil
		for i = 1, n do
			if ready(mask, i) then
				local v = T(outOf(last), stops[i].inP)
				if v < bc then bc, bi = v, i end
			end
		end
		if not bi then break end
		near[#near + 1] = bi
		mask, last = mask + pow[bi], bi
	end
	candidates[#candidates + 1] = near


	local ins = prefix()
	local placed = {}
	for k = 1, fixed do placed[ins[k]] = true end
	for _ = fixed + 1, n do
		local bi
		for i = 1, n do
			if not placed[i] then
				local ok = true
				for d in pairs(deps[i]) do ok = ok and placed[d] end
				if ok then
					bi = i
					break
				end
			end
		end
		if not bi then break end
		local lo = fixed
		for p = fixed + 1, #ins do
			if deps[bi][ins[p]] then lo = p end
		end

		local peak = {}
		if cap and delta(bi) > 0 then
			local open, at = 0, {}
			for p, i in ipairs(ins) do
				open = open + delta(i)
				at[p] = open
			end
			at[0] = 0
			local m = -math.huge
			for p = #ins, 0, -1 do
				m = math.max(m, at[p])
				peak[p] = m
			end
		end
		local bc, bp = math.huge, nil
		for p = lo, #ins do
			if not (peak[p] and peak[p] + delta(bi) > cap) then
				local a = p == 0 and 0 or ins[p]
				local nx = ins[p + 1]
				local v = T(outOf(a), stops[bi].inP) + (nx and (T(stops[bi].outP, stops[nx].inP) - T(outOf(a), stops[nx].inP)) or (tail(bi) - tail(a)))
				if v < bc then bc, bp = v, p end
			end
		end
		if not bp then break end
		table.insert(ins, bp + 1, bi)
		placed[bi] = true
	end
	candidates[#candidates + 1] = ins

	for _, seed in ipairs(opts and opts.seeds or {}) do
		local o, first = prefix(), {}
		for k = 1, fixed do first[o[k]] = true end
		for _, i in ipairs(seed) do
			if not first[i] then o[#o + 1] = i end
		end
		candidates[#candidates + 1] = o
	end
	local function cost(o)
		local c, prev = 0, 0
		for _, i in ipairs(o) do
			c = c + T(outOf(prev), stops[i].inP)
			prev = i
		end
		return c + tail(prev)
	end






	local function improve(o)
		local m = #o
		local function outAt(k) return k <= 0 and from or stops[o[k]].outP end
		local function inAt(k) return stops[o[k]].inP end
		local function tailAt(k) return tail(k <= 0 and 0 or o[k]) end

		local function edge(k) return k < m and T(outAt(k), inAt(k + 1)) or tailAt(k) end
		local function movable(a, L, b)
			if b < a then
				for q = b + 1, a - 1 do
					for s = a, a + L - 1 do
						if deps[o[s]][o[q]] then return false end
					end
				end
			else
				for q = a + L, b do
					for s = a, a + L - 1 do
						if deps[o[q]][o[s]] then return false end
					end
				end
			end
			return true
		end
		local function moved(a, L, b)
			local x, run = {}, {}
			for k, v in ipairs(o) do
				if k >= a and k < a + L then run[#run + 1] = v end
			end
			for k = 0, m do
				if k > 0 and (k < a or k >= a + L) then x[#x + 1] = o[k] end
				if k == b then
					for _, v in ipairs(run) do x[#x + 1] = v end
				end
			end
			return x
		end
		local rounds, improved = 0, true
		while improved and rounds < 50 do
			improved, rounds = false, rounds + 1
			for L = 1, 3 do
				for a = fixed + 1, m - L + 1 do
					local z = a + L - 1

					local out = (z < m and T(outAt(a - 1), inAt(z + 1)) or tailAt(a - 1)) - T(outAt(a - 1), inAt(a)) - edge(z)
					for b = fixed, m do
						if b < a - 1 or b > z then
							local into = T(outAt(b), inAt(a)) + (b < m and T(outAt(z), inAt(b + 1)) or tail(o[z])) - edge(b)
							if out + into < -0.5 and movable(a, L, b) then
								local x = moved(a, L, b)
								if capOk(x) then
									o = x
									improved = true
									break
								end
							end
						end
					end
					if improved then break end
				end
				if improved then break end
			end
		end
		return o
	end
	local bestO, bestC
	for _, o in ipairs(candidates) do
		if valid(o) then
			o = improve(o)
			local c = cost(o)
			if not bestC or c < bestC then bestO, bestC = o, c end
		end
	end
	if bestO then return bestO, bestC end

	if cap then return Dungeons.PlanStops(stops, from, finish, travel, { seeds = opts.seeds, pause = pause }) end
	return near, cost(near)
end






local function placedOutside(x) return type(x) == "table" and not x.instance and type(x.spawns) == "table" and #x.spawns > 0 end







local function madeOrSold(it)
	for _, src in ipairs(it and it.sources or {}) do
		if src.type == "craft" or src.type == "vendor" then return true end
	end
	return false
end
local function worthIt(src, made) return not made or src.chance == nil or src.chance >= MIN_DROP end




local function itemPlaces(itemId)
	local C = ns.Codex
	local it = C.Item(itemId)
	local made = madeOrSold(it)
	local within, outside = false, false
	for _, src in ipairs(it and it.sources or {}) do
		local x = (src.type == "drop" and src.npc and C.Npc(src.npc)) or (src.type == "object" and src.object and C.Object(src.object)) or nil
		if (src.type == "drop" or src.type == "object") and (src.instance or (x and x.instance)) then
			within = true
		elseif placedOutside(x) and worthIt(src, made) then
			outside = true
		end
	end
	return within, outside
end





local function outsideOnly(o)
	local C = ns.Codex
	if (o.type == "kill" or o.type == "talk") and o.id then return placedOutside(C.Npc(o.id)) end
	if o.type == "object" and o.id then return placedOutside(C.Object(o.id)) end
	if o.type == "item" and o.id then
		local within, outside = itemPlaces(o.id)
		return outside and not within
	end
	return false
end








local function partGoal(itemId, here)
	local C, Lk = ns.Codex, LK()
	local within, outside = itemPlaces(itemId)
	if within or not outside then return nil end
	local it = C.Item(itemId)
	local made = madeOrSold(it)
	local p = Lk.PlayerInfo()
	local best, bestT, bestSrc, bestFriendly
	for _, src in ipairs(it.sources or {}) do
		local x = (src.type == "drop" and src.npc and C.Npc(src.npc)) or (src.type == "object" and src.object and C.Object(src.object)) or nil
		if placedOutside(x) and worthIt(src, made) then
			local s, t = Lk.Nearest(x.spawns, here)
			local friendly = src.npc and type(x.faction) == "string" and x.faction ~= "" and Lk.SideOK(x.faction, p) and true or false


			local nearer = s and (not best or (here and s.map == here.map and best.map ~= here.map)
				or ((not here or (s.map == here.map) == (best.map == here.map)) and t and (not bestT or t < bestT)))
			local better = s and (not best or (friendly and not bestFriendly) or (friendly == bestFriendly and nearer))
			if better then best, bestT, bestSrc, bestFriendly = s, t, { src = src, rec = x }, friendly end
		end
	end
	if not best then return nil end
	local g = { t = "collect", item = itemId, itemName = (C.Name and C.Name("item", itemId)) or nil, count = 1,
		map = best.map, x = best.x, y = best.y, f = best.f }
	if bestSrc.src.npc then g.npc, g.npcName = bestSrc.src.npc, bestSrc.rec.name end
	return g, bestFriendly
end



local function insideOnlyObjective(o)
	local C = ns.Codex
	if (o.type == "kill" or o.type == "talk") and o.id then local n = C.Npc(o.id); return n ~= nil and n.instance ~= nil end
	if o.type == "object" and o.id then local x = C.Object(o.id); return x ~= nil and x.instance ~= nil end
	if o.type == "item" and o.id then
		local within, outside = itemPlaces(o.id)
		return within and not outside
	end
	return false
end

function Dungeons.WorkLeft(r, here)
	local goals, inside, other = {}, {}, {}
	if type(r) ~= "table" then return goals, inside, other end
	local C, K = ns.Codex, ns.Compat


	local step = LK().QuestStep(r, here, { inside = Dungeons.InsideEntrance })
	local open = inLog(r.id) and K.GetQuestObjectives(r.id) or nil
	local function finished(oi) return open and open[oi] and open[oi].finished end
	local function held(id) return (tonumber(K.GetItemCount(id, true)) or 0) >= 1 end
	local function itemName(id) local it = C.Item(id); return (C.Name and C.Name("item", id)) or (it and it.name) or tostring(id) end
	local function name(o) return (o.type == "item" and o.id and itemName(o.id)) or o.text or "" end
	local placed = {}
	for _, g in ipairs(step and step.goals or {}) do
		local o = g.oi and r.objectives and r.objectives[g.oi]
		if o and not finished(g.oi) and g.t ~= "accept" and g.t ~= "turnin" and outsideOnly(o) and located(g) then
			goals[#goals + 1] = g
			placed[g.oi] = true
		end
	end
	for oi, o in ipairs(r.objectives or {}) do
		if not finished(oi) and not placed[oi] then
			local within, outside = false, false
			if o.type == "item" and o.id then within, outside = itemPlaces(o.id) end
			if o.type == "item" and type(o.madeFrom) == "table" and not within and not outside then


				local later = {}
				for _, part in ipairs(o.madeFrom) do
					if not held(part) then
						local pg, friendly = partGoal(part, here)
						if pg then
							pg.title = r.title
							if friendly then later[#later + 1] = pg else goals[#goals + 1] = pg end
						else
							local pIn, pOut = itemPlaces(part)
							local list = (pIn and not pOut) and inside or other
							list[#list + 1] = itemName(part)
						end
					end
				end
				for _, pg in ipairs(later) do goals[#goals + 1] = pg end
			elseif insideOnlyObjective(o) then
				inside[#inside + 1] = name(o)
			else
				other[#other + 1] = name(o)
			end
		end
	end
	return goals, inside, other
end


local function instanceOfSource(itemId)
	local C = ns.Codex
	local it = C.Item(itemId)
	for _, src in ipairs(it and it.sources or {}) do
		local x = (src.type == "drop" and src.npc and C.Npc(src.npc)) or (src.type == "object" and src.object and C.Object(src.object)) or nil
		local i = src.instance or (x and x.instance)
		if (src.type == "drop" or src.type == "object") and i then return i end
	end
	return nil
end



local function objectivePlace(o)
	local C = ns.Codex
	if insideOnlyObjective(o) then
		if (o.type == "kill" or o.type == "talk") and o.id then return C.Npc(o.id).instance, false end
		if o.type == "object" and o.id then return C.Object(o.id).instance, false end
		if o.type == "item" and o.id then return instanceOfSource(o.id), false end
	end
	if outsideOnly(o) then return nil, true end
	local w, out = false, false
	if o.type == "item" and o.id then w, out = itemPlaces(o.id) end
	local inst, world = nil, false
	if not (w or out) and type(o.madeFrom) == "table" then
		for _, part in ipairs(o.madeFrom) do
			local within, outside = itemPlaces(part)
			if within and not outside then inst = inst or instanceOfSource(part) end
			if outside and not within then world = true end
		end
	end
	return inst, world
end



local function sideInstance(r, which)
	local C, s = ns.Codex, r[which] or {}
	local key, n = nil, 0
	for _, kind in ipairs({ "npc", "object" }) do
		for _, id in ipairs(s[kind] or {}) do
			local x = kind == "npc" and C.Npc(id) or C.Object(id)
			if not (x and x.instance) or (key and x.instance ~= key) then return nil end
			key, n = x.instance, n + 1
		end
	end
	if n > 0 or which ~= "start" then return key end
	for _, id in ipairs(s.item or {}) do
		local k = instanceOfSource(id)
		if k then return k end
	end
	return nil
end




local function runOf(r)
	local k = sideInstance(r, "start")
	if k then return k end
	for _, o in ipairs(r.objectives or {}) do
		k = objectivePlace(o)
		if k then return k end
	end
	return sideInstance(r, "end")
end
local function uses(r, where)
	if sideInstance(r, "start") == where or sideInstance(r, "end") == where then return true end
	for _, o in ipairs(r.objectives or {}) do if objectivePlace(o) == where then return true end end
	return false
end












local function nextRun(p) return p % 2 == 1 and p or p + 1 end
local function nextOut(p) return p % 2 == 0 and p or p + 1 end
local function holdable(itemId)
	local it = ns.Codex.Item(itemId)
	return type(it) == "table" and ((tonumber(it.quality) or 0) >= 2 or madeOrSold(it))
end
local function phases(r, avail, where, taken)
	local st = r.start or {}
	local byItem = #(st.npc or {}) + #(st.object or {}) == 0 and #(st.item or {}) > 0
	local inside = sideInstance(r, "start") == where
	local at, ran, first
	local function use(p)
		ran = math.max(ran or 0, p)
		first = math.min(first or p, p)
	end
	if taken then
		at = 0
	elseif byItem and inside then
		at = math.max(avail, 1)
		use(1)
	elseif inside then
		at = nextRun(avail)
		use(at)
	else
		at = nextOut(avail)
	end
	local work = at
	for _, o in ipairs(r.objectives or {}) do
		local inst, world = objectivePlace(o)
		local early = o.type == "item" and o.id and holdable(o.id)
		if inst == where then
			work = math.max(work, nextRun(at))
			use(nextRun(at))
		elseif (inst or world) and not early then
			work = math.max(work, nextOut(at))
		end
	end
	if sideInstance(r, "end") == where then
		local e = nextRun(work)
		use(e)
		return e, ran, first
	end
	return nextOut(work), ran, first
end


















local CHAIN_GAP, CHAIN_MAX = 6, 40
function Dungeons.RunPlan(key, plan)
	plan = plan or Dungeons.PickupPlan(key)
	if type(plan) ~= "table" then return nil end
	local C, Lk = ns.Codex, LK()
	local p = Lk.PlayerInfo()


	local function given(r)
		local st = r.start or {}
		return #(st.npc or {}) + #(st.object or {}) + #(st.item or {}) > 0
	end
	local function takeable(r)
		if r.repeatable or not given(r) or done(r.id) or inLog(r.id) then return false end
		local why = Lk.QuestBlock(r, p)
		return why == nil or why == "level"
	end
	local xpOf = function(r) return tonumber(r and r.xp) or 0 end

	local function avail(r, ph)
		local a = 0
		for _, id in ipairs(r.pre or {}) do a = math.max(a, ph[id] or 0) end
		local first
		for _, id in ipairs(r.preAny or {}) do
			local v = done(id) and 0 or ph[id]
			if v and (not first or v < first) then first = v end
		end
		return math.max(a, first or 0)
	end
	local P, seen, order = {}, {}, {}
	local function add(r, ph)
		P[r.id], seen[r.id] = ph, true
		order[#order + 1] = r
	end



	local function after(ph) return ph == 0 and 2 or ph end
	for _, t in ipairs(plan.take or {}) do
		local r = t.rec or C.Quest(t.quest.id)
		if r and not seen[r.id] then add(r, after((phases(r, 0, key)))) end
	end
	for _, pq in ipairs(plan.carried or {}) do
		local r = C.Quest(pq.id)
		if r and not seen[r.id] then add(r, after((phases(r, 0, key, true)))) end
	end



	local before = {}
	for _, t in ipairs(plan.take or {}) do
		for _, r in ipairs(t.pre or {}) do before[r.id] = true end
	end
	for _, s in ipairs(Dungeons.KeySteps(key) or {}) do
		for _, g in ipairs(s.goals or {}) do
			if g.t == "turnin" and g.quest then before[g.quest] = true end
		end
	end
	local function behind(id) return done(id) or P[id] or before[id] end
	local function ready(r)
		for _, id in ipairs(r.pre or {}) do if not behind(id) then return false end end
		if r.preAny and #r.preAny > 0 then
			for _, id in ipairs(r.preAny) do if behind(id) then return true end end
			return false
		end
		return true
	end


	local late, lateOrder = {}, {}
	local grew = true
	while grew do
		grew = false
		local cand = {}
		for _, r in ipairs(order) do
			for _, f in ipairs(C.FollowUps(r.id)) do cand[#cand + 1] = f end
		end
		for _, pq in ipairs(Dungeons.Quests(key) or {}) do cand[#cand + 1] = C.Quest(pq.id) end
		for _, f in ipairs(cand) do
			if f and not seen[f.id] and not late[f.id] and takeable(f) and sideInstance(f, "start") == key and ready(f) then
				local ph = phases(f, avail(f, P), key)
				if ph <= 2 then
					add(f, ph)
					grew = true
				else
					late[f.id] = true
					lateOrder[#lateOrder + 1] = { r = f, where = key }
				end
			end
		end
	end
	local one = { n = #order, xp = 0 }
	for _, r in ipairs(order) do one.xp = one.xp + xpOf(r) end


	local anchors, looked = lateOrder, {}
	for id in pairs(late) do looked[id] = true end
	local PH = {}
	for id, v in pairs(P) do PH[id] = v end
	local frontier, i = {}, 0
	for _, r in ipairs(order) do frontier[#frontier + 1] = { r = r, hops = 0 } end
	while i < #frontier do
		i = i + 1
		local from = frontier[i]
		for _, f in ipairs(C.FollowUps(from.r.id)) do
			if not (seen[f.id] or looked[f.id]) and takeable(f) then
				looked[f.id] = true
				local where = runOf(f)
				if where then
					anchors[#anchors + 1] = { r = f, where = where }
				elseif from.hops < CHAIN_GAP then
					PH[f.id] = phases(f, avail(f, PH), key)
					frontier[#frontier + 1] = { r = f, hops = from.hops + 1 }
				end
			end
		end
	end

	local more, titles = {}, {}
	for _, a in ipairs(anchors) do
		if not seen[a.r.id] then
			local where = a.where
			local ph = {}
			if where == key then for id, v in pairs(PH) do ph[id] = v end end
			local nodes, parent, gap, keep = { a.r }, {}, { [a.r.id] = 0 }, {}
			local last, j = 0, 0
			while j < #nodes do
				j = j + 1
				local r = nodes[j]
				local ends, ran = phases(r, avail(r, ph), where)
				ph[r.id] = ends
				if ran then
					local x = r
					while x and not keep[x.id] do
						keep[x.id] = true
						x = parent[x.id]
					end
					last = math.max(last, (ran + 1) / 2)
				end
				for _, g in ipairs(C.FollowUps(r.id)) do
					if #nodes < CHAIN_MAX and not (seen[g.id] or gap[g.id]) and takeable(g) then
						local gp = uses(g, where) and 0 or gap[r.id] + 1
						if gp <= CHAIN_GAP then
							gap[g.id], parent[g.id] = gp, r
							nodes[#nodes + 1] = g
						end
					end
				end
			end
			local runs = where == key and last - 1 or last
			local title = ns.Compat.GetQuestTitle(a.r.id) or a.r.title

			if runs > 0 and not titles[title] then
				titles[title] = true
				local ids, xp = {}, 0
				for _, r in ipairs(nodes) do
					if keep[r.id] then
						ids[#ids + 1] = r.id
						xp = xp + xpOf(r)
						seen[r.id] = true
					end
				end
				more[#more + 1] = { title = title, quest = a.r.id, final = ids[#ids],
					quests = ids, xp = xp, runs = runs, dungeon = where }
			end
		end
	end
	return { key = key, one = one, more = more }
end











local CHAIN_BACK = 30
function Dungeons.ChainRun(questId)
	local C, Lk = ns.Codex, LK()
	local q = C.Quest(questId)
	if not q or q.repeatable then return nil end
	local where = runOf(q)
	if not where then return nil end
	local p = Lk.PlayerInfo()
	local function mine(r)
		if r.repeatable then return false end
		local why = Lk.QuestBlock(r, p)
		return why == nil or why == "level" or why == "done"
	end
	if not mine(q) then return nil end

	local root, back, path = q, 0, { [q.id] = true }
	while back < CHAIN_BACK do
		local prev = (root.pre and root.pre[1]) or (root.preAny and root.preAny[1])
		local pr = prev and C.Quest(prev)
		if not (pr and mine(pr)) or path[pr.id] then break end
		root, back = pr, back + 1
		path[pr.id] = true
	end
	local function avail(r, ph)
		local a = 0
		for _, id in ipairs(r.pre or {}) do a = math.max(a, ph[id] or 0) end
		local first
		for _, id in ipairs(r.preAny or {}) do
			local v = ph[id]
			if v and (not first or v < first) then first = v end
		end
		return math.max(a, first or 0)
	end




	local onPage = {}
	for _, pq in ipairs(Dungeons.Quests(where) or {}) do
		local r = C.Quest(pq.id)
		if r and #(r.objectives or {}) > 0 then onPage[pq.id] = true end
	end
	local ph, nodes, gap, parent = {}, { root }, { [root.id] = 0 }, {}
	local mineRun, j = nil, 0
	local keep, ranOf = {}, {}
	while j < #nodes do
		j = j + 1
		local r = nodes[j]
		local ends, ran, first = phases(r, avail(r, ph), where)
		ph[r.id] = (ends == 0 and onPage[r.id]) and 2 or ends
		if ran then
			ranOf[r.id] = ran

			if r.id == q.id then mineRun = (first + 1) / 2 end
			local x = r
			while x and not keep[x.id] do
				keep[x.id] = true
				x = parent[x.id]
			end
		end
		for _, g in ipairs(C.FollowUps(r.id)) do
			if #nodes < CHAIN_MAX and not gap[g.id] and mine(g) then
				local gp = (uses(g, where) or path[g.id]) and 0 or gap[r.id] + 1
				if gp <= CHAIN_GAP then
					gap[g.id], parent[g.id] = math.min(gp, CHAIN_GAP), r
					nodes[#nodes + 1] = g
				end
			end
		end
	end
	if not mineRun then return nil end



	local after = { [q.id] = true }
	local rest = { quests = {}, xp = 0 }
	local last = 0
	for _, r in ipairs(nodes) do
		if not after[r.id] and parent[r.id] and after[parent[r.id].id] then after[r.id] = true end
		if (after[r.id] or path[r.id]) and ranOf[r.id] then last = math.max(last, (ranOf[r.id] + 1) / 2) end
		if after[r.id] and keep[r.id] then
			rest.quests[#rest.quests + 1] = r.id
			rest.xp = rest.xp + (tonumber(r.xp) or 0)
		end
	end
	return mineRun, last, where, rest
end




function Dungeons.RunXP(n)
	n = tonumber(n) or 0
	if n <= 0 then return nil end
	local h = math.max(100, math.floor(n / 100 + 0.5) * 100)
	if h >= 1000 then return format("%dk", math.floor(n / 1000 + 0.5)) end
	return format("%d", h)
end




local function farWork(goals, e)
	if not located(e) then return false end
	for _, g in ipairs(goals) do if g.map == e.map then return false end end
	local travel = LK().Travel
	local a, b = goals[1], goals[#goals]
	local there, back = travel(e, a), travel(b, e)
	return there ~= nil and back ~= nil and there + back > Dungeons.PICKUP_DETOUR * 60
end

function Dungeons.OutsideWork(plan)
	local out = {}
	if type(plan) ~= "table" or not plan.dungeon then return out end
	local C, Lk = ns.Codex, LK()
	local e = plan.dungeon.entrance
	local here = located(e) and { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil } or nil
	local seen = {}


	local function work(r, take, giver)
		if not r or seen[r.id] then return end
		seen[r.id] = true
		local goals = Dungeons.WorkLeft(r, here)
		if giver then
			local there = {}
			for _, g in ipairs(atGiver(r, giver)) do if g.item then there[g.item] = true end end
			local kept = {}
			for _, g in ipairs(goals) do if not (g.item and there[g.item]) then kept[#kept + 1] = g end end
			goals = kept
		end
		if #goals == 0 then return end
		local far = farWork(goals, e)
		if far then for _, g in ipairs(goals) do g.optional = true end end


		local how = type(r.how) == "string" and r.how ~= "" and r.how or nil
		out[#out + 1] = { quest = r.id, title = ns.Compat.GetQuestTitle(r.id) or r.title, rec = r, goals = goals, take = take, optional = far, note = how }
	end
	for _, t in ipairs(plan.take or {}) do

		local open = {}
		for _, r in ipairs(t.pre or {}) do open[r.id] = true end
		local line = Lk.ChainProgress and Lk.ChainProgress(t.quest.id)
		for _, r in ipairs(t.pre or {}) do
			local ready = not seen[r.id]
			for _, id in ipairs(r.pre or {}) do if open[id] and not done(id) then ready = false end end
			for _, id in ipairs(r.preAny or {}) do if open[id] and not done(id) then ready = false end end
			if ready then
				seen[r.id] = true
				local step = Lk.QuestStep(r, here)
				local n, of = 1, #t.pre
				if line then
					for i, q in ipairs(line.quests) do if q.id == r.id then n, of = i, line.total - 1 end end
				end
				out[#out + 1] = { quest = r.id, title = ns.Compat.GetQuestTitle(r.id) or r.title, rec = r, goals = step and step.goals or {},
					chain = { n = n, of = math.max(n, of) }, opens = t.quest.id }
			end
		end
		if not t.way then work(t.rec or C.Quest(t.quest.id), true, t.giver) end
	end
	for _, pq in ipairs(plan.carried or {}) do
		if not (ns.Compat.IsQuestReadyForTurnIn and ns.Compat.IsQuestReadyForTurnIn(pq.id)) then
			local r = C.Quest(pq.id)
			work(r, false, r and Dungeons.Giver(pq, here, r))
		end
	end
	return out
end

















local function stopsOf(plan, from, outside)
	local Lk = LK()
	local stops, byKey, takeKey = {}, {}, {}
	local function add(s)
		stops[#stops + 1] = s
		byKey[s.key] = #stops
		return s
	end
	local function depend(s, index)
		if not index or byKey[s.key] == index then return end
		for _, d in ipairs(s.deps) do if d == index then return end end
		s.deps[#s.deps + 1] = index
	end
	local function giverStop(g, deps, take)
		table.sort(deps)
		local gk = "g" .. g.kind .. g.id
		local k = #deps > 0 and (gk .. "<" .. table.concat(deps, ",")) or gk
		local s = stops[byKey[k] or 0]
		if not s then
			local idx = {}
			for i, dk in ipairs(deps) do idx[i] = byKey[dk] end
			s = add({ key = k, giverKey = gk, giver = g, inP = g, outP = g, deps = idx, accepts = {} })
		end
		for _, t in ipairs(s.accepts) do if t.quest.id == take.quest.id then return k end end
		s.accepts[#s.accepts + 1] = take
		local held = true
		for _, t in ipairs(s.accepts) do if t.fetch or not inLog(t.quest.id) then held = false; break end end
		s.inP, s.outP = held and from or g, held and from or g
		return k
	end



	local function dropStops(drop, opens)
		local deps = {}
		for _, step in ipairs(drop and drop.dropSteps or {}) do
			local first, last = step.goals[1], step.goals[#step.goals]
			local r = ns.Codex.Quest(first.quest) or { id = first.quest, title = first.title }
			local k
			if last.t == "turnin" then
				k = "q" .. r.id
				local s = stops[byKey[k] or 0] or add({ key = k, rec = r, inP = first, outP = last, deps = {}, opens = {} })
				for _, dep in ipairs(deps) do depend(s, byKey[dep]) end
				if s.opens[#s.opens] ~= opens then s.opens[#s.opens + 1] = opens end
			else
				local g = { kind = first.npc and "npc" or first.object and "object" or "quest", id = first.npc or first.object or first.quest,
					name = first.npcName or first.objName, map = first.map, x = first.x, y = first.y, f = first.f }
				k = giverStop(g, deps, { quest = r, rec = r })
			end
			deps = { k }
		end
		return deps[1]
	end
	for _, t in ipairs(plan.take) do
		local prev
		local deps = {}


		local list = t.pre
		if t.way then
			list = {}
			for i, r in ipairs(t.pre) do list[i] = r end
			list[#list + 1] = t.rec
		end
		for _, r in ipairs(list) do
			local k = "q" .. r.id
			if not byKey[k] then

				local start = endPoint(Lk.QuestEnd(r.start, from))
				local drop = not start and not inLog(r.id) and Dungeons.DropPoint(plan.dungeon.key, r, from, r) or nil
				local finish = endPoint(Lk.QuestEnd(r["end"], start or drop or from))
				add({ key = k, rec = r, inP = start or drop, outP = finish or start or drop, deps = {}, drop = drop, opens = {}, item = start == nil })
			end
			local s = stops[byKey[k]]



			local dropKey = dropStops(s.drop, t.quest)
			if dropKey then depend(s, byKey[dropKey]) end
			local opens = s.opens
			if opens[#opens] ~= t.quest then opens[#opens + 1] = t.quest end
			for _, id in ipairs(r.pre or {}) do depend(s, byKey["q" .. id]) end
			for _, id in ipairs(r.preAny or {}) do depend(s, byKey["q" .. id]) end
			if prev and (s.item or (plan.closedBy and plan.closedBy[stops[prev].rec.id])) then depend(s, prev) end
			prev = byKey[k]
			deps[#deps + 1] = k
		end
		if not t.way then
			local g = t.giver
			local dropKey = dropStops(g, t.quest)
			if dropKey then deps[#deps + 1] = dropKey end
			takeKey[t.quest.id] = giverStop(g, deps, t)
		end
	end

	for _, t in ipairs(plan.fetch or {}) do giverStop(t.giver, {}, t) end
	for _, w in ipairs(outside or {}) do
		if not w.chain then
			local a, b = w.goals[1], w.goals[#w.goals]
			local s = add({ key = "w" .. w.quest, rec = w.rec, work = w, deps = {},
				inP = { map = a.map, x = a.x, y = a.y, f = a.f }, outP = { map = b.map, x = b.x, y = b.y, f = b.f } })
			depend(s, byKey[takeKey[w.quest] or ""])
		end
	end
	return stops
end






function Dungeons.OrderStops(stops, from, finish, field, key, opts)
	local order
	if from then
		order = Dungeons.PlanStops(stops, from, finish, opts and opts.travel or LK().Travel, opts)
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

function Dungeons.OpensNote(quests, breadcrumb, note)
	local titles = {}
	for _, q in ipairs(type(quests) == "table" and quests or {}) do
		local t = ns.Quoted(q.title)
		if t and t ~= "" then titles[#titles + 1] = t end
	end
	if #titles == 0 then return note end
	local text = format(breadcrumb and L["Leads to %s."] or L["Needed for %s."], table.concat(titles, ", "))
	return note and (text .. " " .. note) or text
end

function Dungeons.MarkOpens(step, quest, opens, breadcrumb)
	local goals = step and step.goals
	if type(goals) ~= "table" then return end
	local target = goals[1]
	for _, g in ipairs(goals) do
		if g.t == "accept" and g.quest == quest then
			target = g
			break
		end
	end
	if target then target.note = Dungeons.OpensNote(opens, breadcrumb, target.note) end
end



local KILL_SECONDS = 40
local USE_SECONDS = 30
local MIN_CHANCE = 2








local TRAVEL_FACTOR = 0.7
local STEP_SECONDS = 75

function Dungeons.ObjectiveSeconds(o)
	local n = math.max(1, tonumber(o and o.count) or 1)
	if o.type == "kill" then return n * KILL_SECONDS end
	if o.type == "item" then
		local C = ns.Codex
		local it = C and C.Item and C.Item(o.id)
		local best
		for _, src in ipairs(it and it.sources or {}) do
			local c = src.type == "drop" and src.npc and tonumber(src.chance)
			if c and c > 0 and (not best or c > best) then best = c end
		end
		if best then return n * KILL_SECONDS * 100 / math.max(MIN_CHANCE, math.min(100, best)) end
	end
	return n * USE_SECONDS
end

function Dungeons.PrereqSeconds(step, rec, pos)
	local Lk = LK()
	local travel = Lk and Lk.Travel
	local t, at = 0, pos
	for _, g in ipairs(step and step.goals or {}) do
		if g.map and g.x and g.y then
			local p = { map = g.map, x = g.x, y = g.y, f = g.f }
			if travel and at then t = t + (travel(at, p) or 0) end
			at = p
		end
	end
	t = t * TRAVEL_FACTOR + STEP_SECONDS
	for _, o in ipairs(rec and rec.objectives or {}) do t = t + Dungeons.ObjectiveSeconds(o) end
	return t
end


function Dungeons.PrereqTime(seconds)
	local m = math.max(5, math.floor(((tonumber(seconds) or 0) / 60 + 2.5) / 5) * 5)
	if m >= 60 and m % 60 == 0 then return format(L["%d h"], m / 60) end
	if m >= 60 then return format(L["%d h %d min"], math.floor(m / 60), m % 60) end
	return format(L["%d min"], m)
end












local LOG_FREE = 5

local function pointOf(g) return { map = g.map, x = g.x, y = g.y, f = g.f } end

local function timed(id)
	local Q = ns.QuestDB
	return Q and Q.IsLoaded and Q.IsLoaded() and Q.TimeLimit and Q.TimeLimit(id) ~= nil or false
end


local function npcKeyOf(g)
	if g and g.npc then return "gnpc" .. g.npc end
	if g and g.object then return "gobject" .. g.object end
	return nil
end





local function splitStops(whole, from)
	local Lk = LK()
	local out, parts = {}, {}
	local function add(s)
		out[#out + 1] = s
		return #out
	end
	for i, s in ipairs(whole) do
		local list = {}
		if s.work then
			list[1] = add({ key = s.key, kind = "work", rec = s.rec, work = s.work, inP = s.inP, outP = s.outP, log = 0, deps = {} })
		elseif s.giver then
			local takes = 0
			for _, t in ipairs(s.accepts) do if not t.fetch then takes = takes + 1 end end
			list[1] = add({ key = s.key, kind = "giver", giverKey = s.giverKey, giver = s.giver, inP = s.inP, outP = s.outP,
				accepts = s.accepts, log = takes, deps = {} })
		else
			local r = s.rec
			local step = Lk.QuestStep(r, s.inP or from)
			local goals = step and step.goals or {}
			local acc, turn = goals[1], goals[#goals]
			local split = #goals >= 2 and acc.t == "accept" and turn.t == "turnin" and located(turn) and not timed(r.id)
			local objs, placed = {}, {}
			for k = 2, #goals - 1 do
				local g = goals[k]
				if g.t == "complete" then split = false end
				objs[#objs + 1] = g
				if located(g) then placed[#placed + 1] = g end
			end
			local base = { rec = r, drop = s.drop, opens = s.opens, step = step }
			local function part(t)
				for k, v in pairs(base) do t[k] = v end
				t.deps = {}
				return add(t)
			end
			if not split then
				list[1] = part({ key = s.key, kind = "whole", inP = s.inP, outP = s.outP, log = 0, first = true })
			else
				local aGoals = { acc }
				if #placed == 0 then
					for _, g in ipairs(objs) do aGoals[#aGoals + 1] = g end
					objs = {}
				end


				local own = inLog(r.id)
				if not own then
					list[1] = part({ key = "a" .. r.id, kind = "a", inP = s.inP, outP = s.inP, goals = aGoals, npcKey = npcKeyOf(acc), log = 1, hasObj = #objs > 0 })
				end
				if #objs > 0 then
					local goals = objs
					if own then
						goals = aGoals
						for _, g in ipairs(objs) do goals[#goals + 1] = g end
					end
					list[#list + 1] = part({ key = "o" .. r.id, kind = "o", inP = pointOf(placed[1]), outP = pointOf(placed[#placed]), goals = goals, log = 0 })
				end
				local tp = pointOf(turn)
				local tGoals = { turn }
				if own and #list == 0 then
					tGoals = aGoals
					tGoals[#tGoals + 1] = turn
				end
				list[#list + 1] = part({ key = "t" .. r.id, kind = "t", inP = tp, outP = tp, goals = tGoals, npcKey = npcKeyOf(turn), log = -1 })
				out[list[1]].first = true
				for k = 2, #list do out[list[k]].deps[1] = list[k - 1] end
			end
		end
		parts[i] = list
	end


	for i, s in ipairs(whole) do
		local first = out[parts[i][1]]
		for _, d in ipairs(s.deps) do
			local l = parts[d]
			first.deps[#first.deps + 1] = l[#l]
		end
	end
	return out, parts
end




local function logRoom(stops)
	local C = ns.Compat
	local room = (C.GetLogCap and C.GetLogCap() or 20) - LOG_FREE - #(C.GetLogQuests and C.GetLogQuests() or {})
	local need = 1
	for _, s in ipairs(stops) do
		if s.kind == "giver" then need = need + s.log end
	end
	return math.max(room, need)
end


local function cachedTravel()
	local cache, travel = {}, LK().Travel
	return function(a, b)
		local k = a.map .. ":" .. tostring(a.x) .. ":" .. tostring(a.y) .. ":" .. tostring(a.f) .. ">" .. b.map .. ":" .. tostring(b.x) .. ":" .. tostring(b.y) .. ":" .. tostring(b.f)
		local t = cache[k]
		if t == nil then
			t = travel(a, b) or false
			cache[k] = t
		end
		return t or nil
	end
end

local function finishOf(plan)
	local e = plan.dungeon.entrance
	return located(e) and { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil } or nil
end










local SAME_STOP = 60
local function lastPlaced(goals)
	for i = #goals, 1, -1 do if located(goals[i]) then return goals[i] end end
end
local function firstPlaced(goals)
	for _, g in ipairs(goals) do if located(g) then return g end end
end

local function sameStop(a, b)
	local p, q = lastPlaced(a), firstPlaced(b)
	local d = p and q and yards(p, q)
	return d ~= nil and d <= SAME_STOP
end




local function titleTwice(a, b)
	local seen = {}
	for _, g in ipairs(a) do
		if g.t == "accept" and g.quest then seen[tostring(g.title) .. "@" .. tostring(g.npc or g.object or g.item or "")] = g.quest end
	end
	for _, g in ipairs(b) do
		if g.t == "accept" and g.quest then
			local q = seen[tostring(g.title) .. "@" .. tostring(g.npc or g.object or g.item or "")]
			if q and q ~= g.quest then return true end
		end
	end
	return false
end
local function route(key, plan, outside)
	local from = ns.PlayerPoint()
	local whole = stopsOf(plan, from, outside)
	local finish = finishOf(plan)
	local stops, parts = splitStops(whole, from)
	local opts
	if from then
		local cached = cachedTravel()
		local seed = {}
		for _, i in ipairs((Dungeons.PlanStops(whole, from, finish, cached))) do
			for _, j in ipairs(parts[i]) do seed[#seed + 1] = j end
		end
		opts = { cap = logRoom(stops), seeds = { seed }, travel = cached }
	end
	local order = Dungeons.OrderStops(stops, from, finish, "dungeonPickup", key, opts)

	local units, pos, prereq = {}, from, {}
	local pre = { n = 0, seconds = 0 }
	local last
	local NEXT = { a = { o = true, t = true }, o = { t = true } }

	local ways = {}
	for _, t in ipairs(plan.take) do if t.way then ways[t.quest.id] = t.way end end

	local worked = {}
	for _, w in ipairs(outside or {}) do if not w.chain then worked[w.quest] = true end end
	for _, i in ipairs(order) do
		local s = stops[i]
		if s.kind == "giver" then
			local u = { npcKey = s.giverKey, lone = true, title = s.giver.name or L["Quest giver"], goals = {} }
			if s.giver.kind == "drop" then u.goals[#u.goals + 1] = collectGoal(s.giver) end
			for _, t in ipairs(s.accepts) do

				local a = not t.fetch and acceptGoal(t.quest, t.rec, s.giver) or nil
				if a then


					local how = t.rec and type(t.rec.how) == "string" and t.rec.how ~= "" and not worked[t.quest.id] and t.rec.how or nil
					if how then a.note = a.note and (a.note .. " " .. how) or how end
					u.goals[#u.goals + 1] = a
				end
				for _, g in ipairs(atGiver(t.rec, s.giver)) do u.goals[#u.goals + 1] = g end


				if a and a.candidates and #s.accepts == 1 then u.title = t.quest.title or (t.rec and t.rec.title) or u.title end
			end
			units[#units + 1] = u
			last = nil
		elseif s.kind == "work" then

			local goals = {}
			for _, g in ipairs(s.work.goals) do goals[#goals + 1] = g end
			units[#units + 1] = { quest = s.rec.id, title = s.work.title, goals = goals, note = s.work.note }
			last = nil
		else
			local r = s.rec
			prereq[r.id] = true
			local goals = {}
			for _, g in ipairs(s.kind == "whole" and (s.step and s.step.goals or {}) or s.goals) do goals[#goals + 1] = g end
			local first = s.first
			if first then

				if s.drop and goals[1] and goals[1].t == "accept" then table.insert(goals, 1, collectGoal(s.drop)) end
				pre.seconds = pre.seconds + Dungeons.PrereqSeconds(s.step, r, pos)
			end
			local u
			if last and last.quest == r.id and NEXT[last.kind] and NEXT[last.kind][s.kind] then
				u = last
				u.lone = false
			else
				u = { quest = r.id, title = (s.step and s.step.title) or r.title, goals = {}, npcKey = s.npcKey,
					lone = s.kind == "a" or s.kind == "t" }
				units[#units + 1] = u
			end
			u.kind = s.kind
			for _, g in ipairs(goals) do u.goals[#u.goals + 1] = g end

			if s.step and s.step.note and (s.kind == "whole" or s.kind == "o" or (s.kind == "a" and not s.hasObj) or (s.kind == "t" and s.first)) then u.note = s.step.note end
			if first then

				local by = plan.closedBy and plan.closedBy[r.id]
				if by then
					for _, g in ipairs(goals) do
						if g.t == "accept" and g.quest == r.id then g.closedBy = by end
					end
				end





				local way = ways[r.id]
				for _, q in ipairs(way and {} or s.opens or {}) do way = way or ways[q.id] end
				if way then

					local text = ways[r.id] and format(L["Get the %s for the pad to %s"], way.item, way.to)
						or way.saves and format(L["Unlocks a teleport to %s from %s. Saves about %d min."], way.to, way.from, math.floor(way.saves / 60 + 0.5))
						or format(L["Unlocks a teleport to %s from %s"], way.to, way.from)
					local target = goals[1]
					for _, g in ipairs(goals) do
						if g.t == "accept" and g.quest == r.id then target = g; break end
					end
					if target then target.note = target.note and (text .. " " .. target.note) or text end
				else
					Dungeons.MarkOpens({ goals = goals }, r.id, s.opens, by ~= nil)
				end
			end
			last = s.kind ~= "whole" and u or nil
		end
		pos = s.outP or pos
	end



	local steps = {}
	local prev
	for _, u in ipairs(units) do
		local name
		if u.lone and u.quest then
			local g = u.goals[#u.goals]

			name = g and not g.candidates and (g.npcName or g.objName) or nil
		end
		local join = u.lone and prev and ((prev.lone and prev.npcKey and prev.npcKey == u.npcKey) or sameStop(prev.step.goals, u.goals))
			and not titleTwice(prev.step.goals, u.goals)
		if join then
			for _, g in ipairs(u.goals) do prev.step.goals[#prev.step.goals + 1] = g end
			if u.note then prev.step.note = prev.step.note and (prev.step.note .. " " .. u.note) or u.note end
		else
			local step = { title = (u.lone and u.quest and name) or u.title, goals = u.goals, note = u.note }
			steps[#steps + 1] = step
			u.step = step
			prev = u
		end
	end
	for _, step in ipairs(steps) do
		for _, g in ipairs(step.goals) do
			if g.quest and prereq[g.quest] then
				pre.n = pre.n + 1
				break
			end
		end
	end
	return steps, pre
end





function Dungeons.KeyMissing(key)
	for _, a in ipairs(Dungeons.Attunements(key, LK().PlayerInfo().code)) do
		if (a.kind == "key" or a.kind == "attunement") and not Dungeons.AttunementState(a).done then return true end
	end
	return false
end

function Dungeons.KeySteps(key)
	local steps = {}
	for _, a in ipairs(Dungeons.Attunements(key, LK().PlayerInfo().code)) do
		if (a.kind == "key" or a.kind == "attunement") and not Dungeons.AttunementState(a).done then
			local def = Dungeons.AttuneGuide(key, a.id)
			if def and #def.steps > 0 then
				for _, s in ipairs(def.steps) do
					local goals = {}
					for _, g in ipairs(s.goals) do
						if not (g.t == "goto" and g.entrance) then goals[#goals + 1] = g end
					end
					if #goals == #s.goals then
						steps[#steps + 1] = s
					elseif #goals > 0 then

						local into = steps[#steps]
						if into then
							for _, g in ipairs(goals) do into.goals[#into.goals + 1] = g end
						else
							s.goals = goals
							steps[#steps + 1] = s
						end
					end
				end
			else

				local name = a.item and a.item.name or a.name
				steps[#steps + 1] = { title = name, goals = { { t = "note", text = L["Not in your bags"] } } }
			end
		end
	end
	return steps
end

function Dungeons.PickupGuide(key)
	local plan, err = Dungeons.PickupPlan(key)
	if not plan then return nil, err end


	local keys = Dungeons.KeySteps(key)
	local keyed = {}
	for _, s in ipairs(keys) do
		for _, g in ipairs(s.goals or {}) do if g.t == "accept" and g.quest then keyed[g.quest] = true end end
	end
	if next(keyed) then
		local take = {}
		for _, t in ipairs(plan.take) do if not keyed[t.quest.id] then take[#take + 1] = t end end
		plan.take = take
	end
	local outside = Dungeons.OutsideWork(plan)
	local work = 0
	for _, w in ipairs(outside) do if not w.chain then work = work + 1 end end
	if #plan.take == 0 and #plan.fetch == 0 and work == 0 and #plan.skipped == 0 and #keys == 0 then return nil, "nothing" end
	local d = plan.dungeon
	local steps, pre = route(key, plan, outside)
	if #steps == 0 and #plan.skipped == 0 and #keys == 0 then return nil, "nothing" end
	local last = { title = d.name, goals = {} }


	local notes, carried = {}, {}
	for i, pq in ipairs(plan.carried) do carried[i] = ns.Quoted(pq.title) or "" end
	if #carried > 0 then notes[1] = format(L["In your log already: %s"], table.concat(carried, ", ")) end




	local watched = {}
	for _, w in ipairs(plan.waiting) do
		local text = format(L["Comes back at level %d: %s"], w.level, ns.Quoted(w.quest.title) or "")
		last.goals[#last.goals + 1] = { t = "note", text = text, accent = true }
		watched[#watched + 1] = { id = w.quest.id, title = w.quest.title, level = w.level }
	end
	Dungeons.watch[key] = watched



	for _, a in ipairs(Dungeons.Attunements(key, LK().PlayerInfo().code)) do
		if a.kind == "item" and a.note and not Dungeons.AttunementState(a).done then
			last.goals[#last.goals + 1] = { t = "note", text = format(L["%s: %s"], a.item and a.item.name or a.name, L[a.note]) }
		end
	end
	local e = d.entrance
	if located(e) then

		local enemy = Dungeons.EnemyEntrance and Dungeons.EnemyEntrance(key)
		if enemy then table.insert(notes, 1, enemy) end
		last.goals[#last.goals + 1] = { t = "goto", text = d.name, map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil, entrance = true }
	end
	if #notes > 0 then last.note = table.concat(notes, " ") end



	last.goals[#last.goals + 1] = { t = "note", text = L["After the run: Hand in the quests"] }



	for _, s in ipairs(keys) do
		local prev, accepts = steps[#steps], false
		for _, g in ipairs(s.goals or {}) do
			if g.t == "accept" then accepts = true elseif g.t ~= "note" then accepts = nil; break end
		end
		if accepts and prev and sameStop(prev.goals, s.goals) and not titleTwice(prev.goals, s.goals) then
			for _, g in ipairs(s.goals) do prev.goals[#prev.goals + 1] = g end
			if s.note then prev.note = prev.note and (prev.note .. " " .. s.note) or s.note end
		else
			steps[#steps + 1] = s
		end
	end
	steps[#steps + 1] = last


	local first = steps[1] and steps[1].goals and steps[1].goals[1]
	if pre.n > 0 and first then
		local head = format(L["Prerequisite quests first, about %s."], Dungeons.PrereqTime(pre.seconds))
		first.note = first.note and (head .. " " .. first.note) or head
	end

	return { title = format(L["%s: pick up the quests"], d.name), steps = steps, dungeon = key, kind = "dungeon" }
end

function Dungeons.PickUp(key)
	if not Dungeons.IsEnabled() then return nil, "off" end
	local Lk = LK()
	if not (Lk and Lk.Guide) then return nil, "missing" end

	ns.CharState().pickupOffer = nil
	return Lk.Guide(KIND, key)
end







Dungeons.watch = {}
local PINS = "dungeonPickupLater"
local marked = {}


local function openKey()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local id = g and g.id
	return type(id) == "string" and id:match("^lookup/" .. KIND .. "/(.+)$") or nil
end

local function showPins()
	local P = ns.Pins
	if not (P and P.SetLayer) then return end
	local pins = {}
	for id, pin in pairs(marked) do
		if inLog(id) or done(id) then marked[id] = nil else pins[#pins + 1] = pin end
	end
	if #pins > 0 then P.SetLayer(PINS, pins, { world = true, minimap = true }) else P.ClearLayer(PINS) end
end

function Dungeons.LevelReached(level)
	local key = openKey()
	local list = key and Dungeons.watch[key]
	if type(level) ~= "number" or not list then return end
	local Theme, changed = ns.Theme, false
	for _, w in ipairs(list) do
		if not w.told and w.level <= level and not done(w.id) and not inLog(w.id) then
			w.told = true
			ns.Notice(format(L["Level %d: you can take %s now. Its giver is marked on your map; pick up the quests again to add it to the guide."], level, ns.Quoted(w.title) or ""))
			local pt = Dungeons.GiverTarget(key, w.id)
			if pt and located(pt) then
				local r, g, b = 1, 0.82, 0
				if Theme and Theme.Accent then r, g, b = Theme.Accent() end
				marked[w.id] = { map = pt.map, x = pt.x, y = pt.y, f = pt.f == "e" and "e" or nil, icon = "map:quest-available", size = 22,
					color = { r, g, b, 1 }, ring = { r, g, b, 1 }, tooltip = w.title }
				changed = true
			end
		end
	end
	if changed then showPins() end
end

ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level) Dungeons.LevelReached(level) end)
ns.RegisterEvent("QUEST_ACCEPTED", function() if next(marked) then showPins() end end)
ns.On("GUIDE_CHANGED", function()
	if next(marked) and not openKey() then
		marked = {}
		showPins()
	end
end)


if ns.Lookup and ns.Lookup.RegisterPlanner then
	ns.Lookup.RegisterPlanner(KIND, function(key)
		if not Dungeons.IsEnabled() then return nil, "off" end
		local ok, reason = Dungeons.Load()
		if not ok then return nil, reason end
		return Dungeons.PickupGuide(key)
	end)
end





local function dropTarget(drop)
	if drop.dropBlocked then return nil, nil, nil, true end
	local first
	for _, step in ipairs(drop.dropSteps or {}) do
		if #step.goals > 1 or not inLog(step.goals[1].quest) then first = step; break end
	end
	if not first then return drop, false end
	local goal = first.goals[1]
	local turnIn = goal.quest and inLog(goal.quest)
	if turnIn then goal = first.goals[#first.goals] end
	if not located(goal) then return nil end
	return { kind = goal.npc and "npc" or "object", id = goal.npc or goal.object,
		name = goal.npcName or goal.objName, map = goal.map, x = goal.x, y = goal.y, f = goal.f }, turnIn, first.title
end




local function chainPoint(key, id, rec, from)
	local Lk = LK()
	local cq = Dungeons.Quest(key, id)
	if inLog(id) then
		local e = rec and endPoint(Lk.QuestEnd(rec["end"], from))
		if e then return e, true end
		if cq and located(cq.finish) then return cq.finish, true end
		return nil
	end
	local pageStart
	if cq then
		local g = Dungeons.Giver(cq, from, rec)
		if g then return g, false end
		local s = cq.start
		if located(s) and not s.inside and (s.kind == "item" or cq.startItem) then pageStart = s end
	end
	local d = (cq or rec) and Dungeons.DropPoint(key, cq or rec, from, rec)
	if d then
		local pt, turnIn, required, blocked = dropTarget(d)

		if pt == d and pageStart then return pageStart, false end
		return pt, turnIn, required, blocked
	end
	if pageStart then return pageStart, false end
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
				local pt, turnIn, required, blocked = chainPoint(key, first.id, first, ns.PlayerPoint())
				if blocked then return nil, nil, nil, nil, true end
				if pt then return pt, pt.name, required or first.title, turnIn end
			end
		else
			for _, cid in ipairs(pq.chain or {}) do
				if not done(cid) then
					local cq = Dungeons.Quest(key, cid)
					local pt, turnIn, required, blocked = chainPoint(key, cid, nil, nil)
					if blocked then return nil, nil, nil, nil, true end
					if pt then return pt, pt.name, required or (cq and cq.title), turnIn end
					break
				end
			end
		end
	end
	local g = Dungeons.Giver(pq, ns.PlayerPoint())
	if g then return g, g.name end
	local d = Dungeons.DropPoint(key, pq, ns.PlayerPoint())
	if d then
		local pt, turnIn, required, blocked = dropTarget(d)
		return pt, pt and pt.name, required, turnIn, blocked
	end
	local s = pq.start
	if located(s) and (s.inside or s.kind == "item" or pq.startItem) then return s, s.name end
	return nil
end
