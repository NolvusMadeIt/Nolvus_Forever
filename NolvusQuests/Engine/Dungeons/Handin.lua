








































































































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Dungeons = ns.Dungeons

local type, ipairs, format, concat, sort = type, ipairs, string.format, table.concat, table.sort

local KIND = "handin"
local NEAR = 60
local SAME_STOP = 60

local function LK() return ns.Lookup end

local function done(id) return ns.Compat.IsQuestCompleted(id) and true or false end
local function inLog(id) return ns.Compat.IsOnQuest(id) and true or false end


local function yards(a, b)
	local W = ns.Compat.MapToWorld
	local c1, x1, y1 = W(a.map, a.x, a.y, a.f)
	local c2, x2, y2 = W(b.map, b.x, b.y, b.f)
	if not (c1 and c2) or c1 ~= c2 then return nil end
	return math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
end


local function endPoint(e)
	if not (e and e.spawn) then return nil end
	local s = e.spawn
	return { kind = e.npc and "npc" or "object", id = e.npc or e.object, name = e.name, map = s.map, x = s.x, y = s.y, f = s.f }
end








local function startPoint(key)
	local here = not ns.Compat.IsInInstance() and ns.PlayerPoint()
	if here then return here end
	local map, x, y, f = Dungeons.Entrance(key)
	if map then return { map = map, x = x, y = y, f = f } end
	return nil
end

local function pointKey(p) return p.kind .. p.id end

local function continentOf(pt)
	return pt and pt.map and (ns.Compat.MapToWorld(pt.map, pt.x, pt.y, pt.f)) or nil
end



local function finished(id, rec)
	local C = ns.Compat
	if C.IsQuestReadyForTurnIn(id) then return true end
	return rec ~= nil and #(rec.objectives or {}) == 0 and C.GetQuestObjectives(id) == nil
end




local function carried(rec)
	local C = ns.Compat
	for _, o in ipairs(rec.objectives or {}) do
		if not (o.type == "item" and o.id and C.GetItemCount(o.id) >= (o.count or 1)) then return false end
	end
	return true
end









local LINE_NAME = { item = "Item", kill = "Npc", talk = "Npc", object = "Object" }
local function linesOf(objs, lines)
	local bound = {}
	if not lines then return bound, false end
	local label, N = ns.Compat.ObjectiveLabel, ns.Names
	local taken = {}
	for oi, o in ipairs(objs) do
		local kind = LINE_NAME[o.type]
		local name = kind and o.id and N and N[kind] and N[kind](o.id) or nil
		for k = 1, #lines do
			local l = not taken[k] and label(lines[k].text) or ""
			if l ~= "" and (l == o.text or l == name) then
				bound[oi], taken[k] = lines[k], true
				break
			end
		end
	end
	for oi = 1, #objs do
		if not bound[oi] then
			local k = lines[oi] and not taken[oi] and oi or nil
			for j = 1, #lines do
				if k then break end
				if not taken[j] then k = j end
			end
			if k then bound[oi], taken[k] = lines[k], true end
		end
	end
	for k = 1, #lines do
		if not taken[k] and not lines[k].finished then return bound, true end
	end
	return bound, false
end






local function stillNeeded(id, rec, goals, other)
	local objs = rec.objectives or {}
	local bound = linesOf(objs, ns.Compat.GetQuestObjectives(id))
	local C = ns.Codex
	local function left(oi)
		local line = bound[oi]
		if line and line.numRequired then return math.max(line.numRequired - (line.numFulfilled or 0), 1) end
		return objs[oi] and objs[oi].count or 1
	end
	local byName = {}
	for oi, o in ipairs(objs) do
		local name = (o.type == "item" and o.id and C.Name and C.Name("item", o.id)) or o.text
		if name and not byName[name] then byName[name] = oi end
	end
	local COUNTED = { item = true, kill = true, object = true }
	local out, seen = {}, {}
	local function add(name, oi)
		if not name or name == "" or seen[name] then return end
		seen[name] = true

		local counted = oi and objs[oi] and COUNTED[objs[oi].type]
		out[#out + 1] = counted and format(L["%d %s"], left(oi), name) or name
	end
	for _, g in ipairs(goals) do add(g.itemName or g.target or g.npcName or g.objName, g.oi) end
	for _, name in ipairs(other) do add(name, byName[name]) end
	return out
end



local function instanceOf(kind, id)
	local C = ns.Codex
	if kind == "item" then
		local it = C.Item(id)
		for _, src in ipairs(it and it.sources or {}) do
			local x = (src.npc and C.Npc(src.npc)) or (src.object and C.Object(src.object)) or nil
			local key = src.instance or (x and x.instance)
			if key then return key end
		end
		return nil
	end
	local x = (kind == "object" and C.Object(id)) or (kind ~= "object" and C.Npc(id)) or nil
	return x and x.instance
end








local function runNote(rec, here)
	local _, inside = Dungeons.WorkLeft(rec, here)
	local C, of = ns.Codex, {}
	local KIND = { kill = "npc", talk = "npc", object = "object", item = "item" }
	for _, o in ipairs(rec.objectives or {}) do
		local kind = KIND[o.type]
		if kind and o.id then
			local name = (o.type == "item" and C.Name and C.Name("item", o.id)) or o.text
			if name then of[name] = of[name] or { kind, o.id } end
			for _, part in ipairs(type(o.madeFrom) == "table" and o.madeFrom or {}) do
				local pn = C.Name and C.Name("item", part)
				if pn then of[pn] = of[pn] or { "item", part } end
			end
		end
	end
	local by, order, keys = {}, {}, {}
	local function put(key, name)
		local d = key and Dungeons.Get(key)
		local where = d and d.name or key
		if not where then return end
		if not by[where] then
			by[where] = {}
			order[#order + 1] = where
			keys[#keys + 1] = key
		end
		for _, n in ipairs(by[where]) do if n == name then return end end
		by[where][#by[where] + 1] = name
	end
	for _, name in ipairs(inside) do
		local src = of[name]
		put(src and instanceOf(src[1], src[2]), name)
	end

	local ends = rec["end"]
	local e = type(ends) == "table" and LK().QuestEnd(ends, here)
	if type(ends) == "table" and not (e and e.spawn) then
		for _, kind in ipairs({ "npc", "object" }) do
			for _, id in ipairs(ends[kind] or {}) do
				local key = instanceOf(kind, id)
				if key then put(key, (C.Name and C.Name(kind, id)) or tostring(id)) end
			end
		end
	end
	local lines = {}
	for i, where in ipairs(order) do lines[i] = format(L["Next run: %s in %s."], concat(by[where], ", "), where) end
	if #lines == 0 then return nil end
	return concat(lines, " "), keys
end








local function farNote(f, here)
	local t = f.turnin
	if not t then return nil end
	local Lk, C = LK(), ns.Codex
	local zone = ns.Compat.MapName(t.map)
	local who = zone and format(L["%s, %s"], t.name or "", zone) or t.name or ""
	local parts = { format(L["Hand it in to %s."], who) }
	local p, titles, runs = Lk.PlayerInfo(), {}, {}
	for _, n in ipairs(C.FollowUps and C.FollowUps(f.rec.id) or {}) do
		if not (done(n.id) or inLog(n.id) or Lk.QuestBlock(n, p)) then
			titles[#titles + 1] = ns.Quoted(n.title) or ""
			runs[#runs + 1] = runNote(n, here)
		end
	end
	if #titles > 0 and #runs == 0 then parts[#parts + 1] = format(L["Leads to %s."], concat(titles, ", ")) end
	for _, r in ipairs(runs) do parts[#parts + 1] = r end
	return concat(parts, " ")
end











local function talksLeft(id, rec, from, p)
	local objs = rec and rec.objectives
	if type(objs) ~= "table" or #objs == 0 then return nil end
	local lines = ns.Compat.GetQuestObjectives(id)
	local bound, extra = linesOf(objs, lines)
	if extra then return nil end
	local Lk, out = LK(), {}
	local endC
	for oi = 1, #objs do
		local line = bound[oi]
		if not (line and line.finished) then
			local o = objs[oi]
			if o and o.type == "talk" and o.id then
				local e = Lk.QuestEnd({ npc = { o.id } }, from, p)
				local at = e and not e.hostile and endPoint(e)
				if not at then return nil end
				at.oi = oi
				out[#out + 1] = at
			elseif o and not o.id and o.map and o.x and o.y then
				if endC == nil then
					local e = rec["end"] and Lk.QuestEnd(rec["end"], from, p)
					endC = continentOf(endPoint(e)) or false
				end
				if not endC or continentOf(o) ~= endC then return nil end
				out[#out + 1] = { kind = "event", id = id * 100 + oi, name = o.text or rec.title, map = o.map, x = o.x, y = o.y, f = o.f, oi = oi, event = true }
			else
				return nil
			end
		end
	end
	return #out > 0 and out or nil
end

local function titleOf(pq, rec) return pq.title or (rec and rec.title) or "" end






local ERRAND_CHANCE = 25


local function sourceOf(src)
	local C = ns.Codex
	local r, k
	if src.type == "drop" and src.npc then
		r, k = C.Npc(src.npc), "npc"
	elseif src.type == "object" and src.object then
		r, k = C.Object(src.object), "object"
	end
	if not r then return nil end
	if src.instance or r.instance then return r, k, "inside" end
	local ok = type(r.spawns) == "table" and #r.spawns > 0 and (src.chance == nil or src.chance >= ERRAND_CHANCE)
	return r, k, ok and "world" or nil
end


local function errandItem(item)
	if not item then return false end
	local ok = false
	for _, src in ipairs(item.sources or {}) do
		local _, _, where = sourceOf(src)
		if where == "inside" then return false end
		ok = ok or where == "world" or (src.type == "vendor" and src.npc ~= nil)
	end
	return ok
end




local function itemSource(item, at, p)
	local C, Lk = ns.Codex, LK()
	if not errandItem(item) then return nil end
	local spot, chance, rec, kind
	for _, src in ipairs(item.sources or {}) do
		local r, k, where = sourceOf(src)
		if where == "world" then
			local c = src.chance or 100
			if not spot or c > chance then
				spot, chance, rec, kind = Lk.Nearest(r.spawns, at), c, r, k
			end
		end
	end
	if spot then return spot, rec, kind end
	local sellers = {}
	for _, src in ipairs(item.sources or {}) do
		if src.type == "vendor" and src.npc then sellers[#sellers + 1] = src.npc end
	end
	local e = #sellers > 0 and Lk.QuestEnd({ npc = sellers }, at, p) or nil
	if not (e and e.spawn and not e.hostile) then return nil end
	return e.spawn, C.Npc(e.npc), "npc", true
end







local function errandable(key, rec)
	local pq = rec and Dungeons.Quest(key, rec.id)
	if not pq or pq.inside or (pq.finish and pq.finish.inside) then return false end
	local after = false
	for _, list in ipairs({ rec.pre or {}, rec.preAny or {} }) do
		for _, id in ipairs(list) do after = after or (Dungeons.Quest(key, id) ~= nil and done(id)) end
	end
	local objs = rec.objectives or {}
	if not after or #objs == 0 then return false end
	local C = ns.Codex
	for _, o in ipairs(objs) do
		if not (o.type == "item" and o.id and errandItem(C.Item(o.id))) then return false end
	end
	return true
end






local function errandGoals(key, rec, from, p, direct)
	local pq = Dungeons.Quest(key, rec.id)
	if not (pq or direct) or (pq and (pq.inside or (pq.finish and pq.finish.inside))) then return nil end
	local objs = rec.objectives or {}
	if #objs == 0 then return nil end
	local C = ns.Codex
	local goals, at = {}, from
	for oi, o in ipairs(objs) do
		local item = o.type == "item" and o.id and C.Item(o.id)
		local spot, src, kind, sold
		if item then spot, src, kind, sold = itemSource(item, at, p) end
		if not spot then return nil end

		local goal = { t = "collect", quest = not direct and rec.id or nil, oi = not direct and oi or nil, title = rec.title, item = o.id,
			itemName = item.name or o.text, count = o.count or 1, map = spot.map, x = spot.x, y = spot.y, f = spot.f == "e" and "e" or nil }
		if src and src.name then
			goal.from, goal.fromId, goal.fromKind = src.name, src.id, kind

			local fac = src.faction
			if fac == "A" or fac == "H" or fac == "AH" then
				goal.fromFaction = fac
			elseif sold then
				goal.fromFaction = "AH"
			end
		end

		if src and src.spawns and LK().SpawnSpots then LK().SpawnSpots(goal, src.spawns) end
		goals[#goals + 1] = goal
		at = spot
	end
	return goals
end

function Dungeons.HandinPlan(key)
	local d = Dungeons.Get(key)
	if not d then return nil, "unknown" end
	local Lk, C = LK(), ns.Codex
	if not (Lk and Lk.QuestEnd and C) then return nil, "missing" end
	local from = startPoint(key)
	local p = Lk.PlayerInfo()
	local plan = { dungeon = d, hand = {}, unfinished = {}, inside = {}, unplaced = {}, errands = {} }
	for _, pq in ipairs(Dungeons.Quests(key)) do
		if inLog(pq.id) and not done(pq.id) then
			local rec = C.Quest(pq.id)
			local ready = finished(pq.id, rec)
			local talks = not ready and talksLeft(pq.id, rec, from, p) or nil
			if not (ready or talks) then
				plan.unfinished[#plan.unfinished + 1] = pq



				if errandable(key, rec) then plan.errands[#plan.errands + 1] = { quest = pq, rec = rec } end
			elseif pq.finish and pq.finish.inside then
				plan.inside[#plan.inside + 1] = pq
			else
				local ender = Dungeons.Ender(pq, from, rec)
				if ender then
					plan.hand[#plan.hand + 1] = { quest = pq, rec = rec, ender = ender, talks = talks }
				else
					plan.unplaced[#plan.unplaced + 1] = pq
				end
			end
		elseif pq.direct and not (pq.finish and pq.finish.inside) then




			local rec = C.Quest(pq.id)
			if rec and #(rec.objectives or {}) > 0 and carried(rec) and not Lk.QuestBlock(rec, p) and Dungeons.PreDone(rec) then
				local ender = Dungeons.Ender(pq, from, rec)
				if ender then plan.hand[#plan.hand + 1] = { quest = pq, rec = rec, ender = ender, direct = true } end
			end
		end
	end
	return plan
end

function Dungeons.HandinFollowUps(plan)
	local Lk, C = LK(), ns.Codex
	local out = {}
	if not (Lk and C and C.FollowUps and #plan.hand > 0) then return out end
	local p = Lk.PlayerInfo()
	local handed = {}
	for _, h in ipairs(plan.hand) do handed[h.quest.id] = h end
	local function behind(id) return done(id) or handed[id] ~= nil end
	local seen = {}


	local places = {}
	for _, h in ipairs(plan.hand) do
		places[#places + 1] = h.ender
		for _, t in ipairs(h.talks or {}) do places[#places + 1] = t end
	end
	for _, x in ipairs(plan.errands or {}) do
		for _, g in ipairs(x.errand or {}) do places[#places + 1] = g end
		if x.ender then places[#places + 1] = x.ender end
	end








	local Nav = ns.Nav
	local function away(a, b)
		local t = Lk.Travel(a, b)
		local est = Nav and Nav.EstimateTravel
		if est then
			local with, without = est(a, b, false, false, nil, true), est(a, b, false, true)
			if with and without and with < without then t = t and math.min(t, with) or with end
		end
		return t
	end


	local function detour(giver, errand, ender)
		local T = Lk.Travel
		local leg, at = 0, giver
		for i, g in ipairs(errand or {}) do
			local t = (i == 1 and away or T)(at, g)
			if not t then return nil end
			leg, at = leg + t, g
		end
		local t = (at == giver and away or T)(at, ender)
		if not t then return nil end
		leg = leg + t
		local best = T(ender, giver)
		for _, b in ipairs(places) do
			local back, straight = T(ender, b), T(giver, b)
			if back and straight and (not best or back - straight < best) then best = back - straight end
		end
		return best and math.max(0, leg + best) or nil, leg
	end
	local endTaken = false





	local sources = {}
	for _, h in ipairs(plan.hand) do sources[#sources + 1] = { id = h.quest.id, ender = h.ender } end
	local at = 0
	while at < #sources do
		at = at + 1
		local h = sources[at]
		for _, f in ipairs(C.FollowUps(h.id)) do
			if not seen[f.id] then
				seen[f.id] = true
				local open = not (done(f.id) or inLog(f.id) or Lk.QuestBlock(f, p))
				local after = {}
				for _, id in ipairs(f.pre or {}) do
					open = open and behind(id)
					if handed[id] then after[#after + 1] = id end
				end
				local any = f.preAny or {}
				if #any > 0 then
					local one = false
					for _, id in ipairs(any) do
						one = one or behind(id)
						if handed[id] then after[#after + 1] = id end
					end
					open = open and one
				end
				local giver = open and endPoint(Lk.QuestEnd(f.start, h.ender)) or nil
				local near = false
				if giver then
					for _, id in ipairs(after) do
						local e = handed[id].ender
						local t = pointKey(e) ~= pointKey(giver) and Lk.Travel(e, giver) or 0
						near = near or (t ~= nil and t <= NEAR)
					end
				end
				if near then









					local errand = not carried(f) and errandGoals(plan.dungeon.key, f, giver, p, f.direct) or nil
					if not (errand or carried(f) or f.direct) then
						local talks = talksLeft(f.id, f, giver, p)
						if talks then
							errand = {}
							for _, t in ipairs(talks) do
								local g = { quest = f.id, oi = t.oi, title = f.title, map = t.map, x = t.x, y = t.y, f = t.f == "e" and "e" or nil }
								if t.event then
									g.t, g.logLine, g.target, g.count = "kill", true, t.name, 1
								else
									g.t, g.npc, g.npcName = "talk", t.id, t.name
								end
								errand[#errand + 1] = g
							end
						end
					end
					local last = errand and errand[#errand]
					local e = (carried(f) or errand) and Lk.QuestEnd(f["end"], last or giver, p) or nil
					local ender = e and not e.hostile and endPoint(e) or nil
					if errand and not ender then errand = nil end








					local cost, alone
					if ender then cost, alone = detour(giver, errand, ender) end
					if cost and cost > Dungeons.DETOUR then
						if not endTaken and alone and alone <= Dungeons.DETOUR then
							cost, endTaken = alone, true
						else
							ender, errand = nil, nil
						end
					end



					if not (f.direct and not ender) then



						local te = not ender and Lk.QuestEnd(f["end"], giver, p) or nil
						local far = te and not te.hostile and endPoint(te) or nil
						if far and pointKey(far) == pointKey(giver) then far = nil end
						out[#out + 1] = { rec = f, giver = giver, after = after, ender = ender, errand = errand, direct = f.direct or nil,
							detour = ender and cost or nil, turnin = far }
						if ender then
							handed[f.id] = { ender = ender }
							sources[#sources + 1] = { id = f.id, ender = ender }
							places[#places + 1] = ender
						end
					end
				end
			end
		end
	end
	return out
end



local function questGoal(t, id, title, at)
	local goal = { t = t, quest = id, title = title, map = at.map, x = at.x, y = at.y, f = at.f == "e" and "e" or nil }
	if at.kind == "object" then
		goal.object, goal.objName = at.id, at.name
	else
		goal.npc, goal.npcName = at.id, at.name
	end
	goal.z = LK().SpawnZ(at.kind == "object" and "object" or "npc", at.id, at)



	return LK().GhostOnly(LK().Walk(goal))
end







local function stopsOf(plan, follow)
	local stops, byKey = {}, {}
	local function add(s)
		stops[#stops + 1] = s
		byKey[s.key] = #stops
		return s
	end
	local enderStop = {}
	for _, h in ipairs(plan.hand) do
		local before = {}
		for _, t in ipairs(h.talks or {}) do
			local k = "t" .. pointKey(t)
			local s = stops[byKey[k] or 0] or add({ key = k, npcKey = pointKey(t), at = t, inP = t, outP = t,
				deps = {}, talks = {}, turnins = {}, accepts = {} })
			s.talks[#s.talks + 1] = { quest = h.quest, rec = h.rec, at = t }


			if h.rec and h.rec.timed then
				s.note = s.note or (type(h.rec.how) == "string" and h.rec.how ~= "" and h.rec.how or nil)
				s.timed = true
			end
			before[#before + 1] = byKey[k]
		end
		local k = "e" .. pointKey(h.ender)
		local s = stops[byKey[k] or 0] or add({ key = k, npcKey = pointKey(h.ender), at = h.ender, inP = h.ender, outP = h.ender,
			deps = {}, talks = {}, turnins = {}, accepts = {} })
		s.turnins[#s.turnins + 1] = h
		enderStop[h.quest.id] = byKey[k]
		if h.rec and h.rec.timed and h.talks then s.timed = true end
		for _, i in ipairs(before) do
			local dup = false
			for _, d in ipairs(s.deps) do dup = dup or d == i end
			if not dup then s.deps[#s.deps + 1] = i end
		end
	end

	for _, x in ipairs(plan.errands or {}) do
		local k = "r" .. x.quest.id
		local r = stops[byKey[k] or 0] or add({ key = k, npcKey = k, at = { name = titleOf(x.quest, x.rec) }, inP = x.errand[1],
			outP = x.errand[#x.errand], deps = {}, talks = {}, turnins = {}, accepts = {}, errand = { rec = x.rec, errand = x.errand }, note = x.note })
		local ek = "d" .. pointKey(x.ender) .. "<" .. k
		local d = stops[byKey[ek] or 0] or add({ key = ek, npcKey = pointKey(x.ender), at = x.ender, inP = x.ender, outP = x.ender,
			deps = { byKey[r.key] }, talks = {}, turnins = {}, accepts = {} })
		d.turnins[#d.turnins + 1] = { quest = x.quest, rec = x.rec }
	end
	for _, f in ipairs(follow) do
		local deps, set = {}, {}
		for _, id in ipairs(f.after) do
			local i = enderStop[id]
			if i and not set[i] then
				set[i] = true
				deps[#deps + 1] = i
			end
		end
		sort(deps)
		if f.direct then




			local need = deps
			if f.errand then
				local k = "r" .. f.rec.id
				local r = stops[byKey[k] or 0] or add({ key = k, npcKey = k, at = { name = f.rec.title }, inP = f.errand[1],
					outP = f.errand[#f.errand], deps = {}, talks = {}, turnins = {}, accepts = {}, errand = f })
				need = { byKey[r.key] }
				for _, i in ipairs(deps) do need[#need + 1] = i end
			end
			local keys = {}
			for i, j in ipairs(need) do keys[i] = stops[j].key end
			local k = "d" .. pointKey(f.ender) .. "<" .. concat(keys, ",")
			local d = stops[byKey[k] or 0] or add({ key = k, npcKey = pointKey(f.ender), at = f.ender, inP = f.ender, outP = f.ender,
				deps = need, talks = {}, turnins = {}, accepts = {} })
			d.turnins[#d.turnins + 1] = { quest = f.rec, rec = f.rec, direct = true }
			enderStop[f.rec.id] = byKey[d.key]
		else
			local gk = pointKey(f.giver)
			local s
			if #deps == 1 and stops[deps[1]].npcKey == gk then
				s = stops[deps[1]]
			else
				local keys = {}
				for i, d in ipairs(deps) do keys[i] = stops[d].key end
				local k = "g" .. gk .. "<" .. concat(keys, ",")
				s = stops[byKey[k] or 0] or add({ key = k, npcKey = gk, at = f.giver, inP = f.giver, outP = f.giver,
					deps = deps, talks = {}, turnins = {}, accepts = {} })
			end
			s.accepts[#s.accepts + 1] = f


			local before = s
			if f.errand then
				local first, last = f.errand[1], f.errand[#f.errand]
				local k = "r" .. f.rec.id .. "<" .. s.key
				before = stops[byKey[k] or 0] or add({ key = k, npcKey = k, at = { name = f.rec.title }, inP = first, outP = last,
					deps = { byKey[s.key] }, talks = {}, turnins = {}, accepts = {}, errand = f })
			end

			if f.ender then
				local k = "d" .. pointKey(f.ender) .. "<" .. before.key
				local d = stops[byKey[k] or 0] or add({ key = k, npcKey = pointKey(f.ender), at = f.ender, inP = f.ender, outP = f.ender,
					deps = { byKey[before.key] }, talks = {}, turnins = {}, accepts = {} })
				d.turnins[#d.turnins + 1] = { quest = f.rec, rec = f.rec }

				enderStop[f.rec.id] = byKey[d.key]
			end
		end
	end
	return stops
end






local function nextRun(rec, where, key)
	local title = ns.Compat.GetQuestTitle(rec.id) or rec.title
	local run, of, _, rest = Dungeons.ChainRun(rec.id)
	local n, xp
	if run and rest then
		n, xp = #rest.quests, rest.xp or 0
	else
		run = where == key and 2 or 1
		of, n, xp = run, 1, tonumber(rec.xp) or 0
	end
	local d = Dungeons.Get(where)
	return { quest = rec.id, title = title, dungeon = where, name = d and d.name or where, other = where ~= key or nil,
		n = n, xp = xp, run = run, of = of }
end

function Dungeons.HandinGuide(key)
	local plan, err = Dungeons.HandinPlan(key)
	if not plan then return nil, err end
	if #plan.hand == 0 and #plan.errands == 0 and #plan.unfinished == 0 then return nil, "nothing" end
	local d = plan.dungeon
	local from = startPoint(key)


	local p, placed, led = LK().PlayerInfo(), {}, {}
	for _, x in ipairs(plan.errands) do
		local errand = errandGoals(key, x.rec, from, p)
		local ender = errand and Dungeons.Ender(x.quest, errand[#errand], x.rec)
		if ender then
			placed[#placed + 1] = { quest = x.quest, rec = x.rec, errand = errand, ender = ender }
			led[x.quest.id] = true
		end
	end







	local e = d.entrance
	local here = e and e.map and e.x and e.y and { map = e.map, x = e.x, y = e.y, f = e.f == "e" and "e" or nil } or nil
	local left = {}
	for _, pq in ipairs(plan.unfinished) do
		local rec = not led[pq.id] and ns.Codex.Quest(pq.id) or nil
		if rec then
			local within = pq.finish and pq.finish.inside
			local goals, inside, other = Dungeons.WorkLeft(rec, here)
			local ender = not within and #inside == 0 and #goals > 0 and #other == 0 and Dungeons.Ender(pq, goals[#goals], rec)
			if ender then
				local how = type(rec.how) == "string" and rec.how ~= "" and rec.how or nil
				placed[#placed + 1] = { quest = pq, rec = rec, errand = goals, ender = ender, note = how }
				led[pq.id] = true
			elseif #inside > 0 then
				left[pq.id] = format(L["%s: inside %s."], concat(inside, ", "), d.name)
			elseif #goals + #other > 0 then


				left[pq.id] = format(L["Still to do: %s"], concat(stillNeeded(pq.id, rec, goals, other), ", "))
			end
		end
	end
	plan.errands = placed
	if #plan.hand == 0 and #plan.errands == 0 then return nil, "nothing" end
	local stops = stopsOf(plan, Dungeons.HandinFollowUps(plan))



	local timed, ahead = {}, {}
	local function mark(i)
		if ahead[i] then return end
		ahead[i] = true
		for _, d in ipairs(stops[i].deps) do mark(d) end
	end
	for i, s in ipairs(stops) do
		if s.timed and #s.turnins > 0 then
			timed[#timed + 1] = i
			mark(i)
		end
	end
	if #timed > 0 then
		for i, s in ipairs(stops) do
			if not ahead[i] then
				for _, t in ipairs(timed) do s.deps[#s.deps + 1] = t end
			end
		end
	end
	local order = Dungeons.OrderStops(stops, from, nil, "dungeonHandin", key)
	local steps, lastKey, lastAt = {}, nil, nil
	for _, i in ipairs(order) do
		local s = stops[i]






		local here = s.at.map and s.at or nil
		local same = #s.accepts > 0 and #s.turnins == 0 and #s.talks == 0 and not s.errand and here and lastAt
			and lastAt.kind and lastAt.id
		if same and not (here.name and here.name == lastAt.name) then
			for _, f in ipairs(s.accepts) do
				local st = f.rec.start
				local ids = type(st) == "table" and st[lastAt.kind] or nil
				local has = false
				for _, id in ipairs(type(ids) == "table" and ids or {}) do if id == lastAt.id then has = true end end
				if not has then same = false end
			end
		end
		local d = same and yards(lastAt, here)
		local step = (lastKey == s.npcKey or (d and d <= SAME_STOP)) and steps[#steps] or nil
		if not step then
			step = { title = s.at.name or L["Quest giver"], goals = {} }
			steps[#steps + 1] = step
		end

		if s.note and not step.note then step.note = s.note end


		for _, t in ipairs(s.talks) do
			local goal
			if t.at.event then
				goal = { t = "kill", logLine = true, target = t.at.name, quest = t.quest.id, title = titleOf(t.quest, t.rec), count = 1,
					map = t.at.map, x = t.at.x, y = t.at.y, f = t.at.f == "e" and "e" or nil }
			else
				goal = questGoal("talk", t.quest.id, titleOf(t.quest, t.rec), t.at)
			end
			goal.oi = t.at.oi
			step.goals[#step.goals + 1] = goal
		end

		for _, g in ipairs(s.errand and s.errand.errand or {}) do
			local goal = {}
			for k, v in pairs(g) do goal[k] = v end
			step.goals[#step.goals + 1] = goal
		end
		for _, h in ipairs(s.turnins) do
			local goal = questGoal("turnin", h.quest.id, titleOf(h.quest, h.rec), s.at)

			goal.direct = h.direct
			step.goals[#step.goals + 1] = goal
		end
		for _, f in ipairs(s.accepts) do


			local goal = LK().AcceptPre(questGoal("accept", f.rec.id, f.rec.title, s.at), f.rec)
			goal.minLevel = f.rec.minLevel




			local n, where = runNote(f.rec, here)
			if where and not f.rec.repeatable then
				step.nextRun = step.nextRun or {}
				step.nextRun[#step.nextRun + 1] = nextRun(f.rec, where[1], key)
			end
			n = n or farNote(f, here)
			if n then goal.note = goal.note and (goal.note .. " " .. n) or n end
			step.goals[#step.goals + 1] = goal
		end
		lastKey, lastAt = s.npcKey, here
	end
	if #steps == 0 then return nil, "nothing" end
	local last = steps[#steps]
	local function note(pattern, list)
		for _, pq in ipairs(list) do
			if not led[pq.id] then
				local rest = left[pq.id]
				local text = rest and (format(L["Not finished yet: %s."], ns.Quoted(pq.title) or "") .. " " .. rest)
					or format(pattern, ns.Quoted(pq.title) or "")
				last.goals[#last.goals + 1] = { t = "note", text = text }
			end
		end
	end
	note(L["Not finished yet: %s"], plan.unfinished)
	note(L["Turned in inside the dungeon: %s"], plan.inside)
	note(L["Where it is turned in is not known: %s"], plan.unplaced)
	return { title = format(L["%s: hand in the quests"], d.name), steps = steps, dungeon = key, kind = "handin" }
end


function Dungeons.HandinText(plan)
	if not plan then return L["None of this dungeon's quests is in your log."] end
	local function titles(list)
		local out = {}
		for i, pq in ipairs(list) do out[i] = ns.Quoted(pq.title) or "" end
		return concat(out, ", ")
	end
	local parts = {}
	if #plan.unfinished > 0 then parts[#parts + 1] = format(L["Not finished yet: %s."], titles(plan.unfinished)) end
	if #plan.inside > 0 then parts[#parts + 1] = format(L["Turned in inside the dungeon: %s."], titles(plan.inside)) end
	if #plan.unplaced > 0 then parts[#parts + 1] = format(L["Where it is turned in is not known: %s."], titles(plan.unplaced)) end
	if #parts == 0 then return L["None of this dungeon's quests is in your log."] end
	return concat(parts, " ")
end



local function pickupDone(key)
	local E, Lk = ns.Engine, LK()
	if not (E and E.GetTabs and Lk.GuideId) then return nil end
	local id = Lk.GuideId("pickup", key)
	for i, t in ipairs(E.GetTabs()) do
		if t.guideId == id and (t.complete or t.stepIndex == t.stepCount) then return i, id end
	end
	return nil
end

function Dungeons.HandIn(key)
	if not Dungeons.IsEnabled() then return nil, "off" end
	local Lk = LK()
	if not (Lk and Lk.Guide) then return nil, "missing" end
	local E = ns.Engine
	local done, pickupId = pickupDone(key)
	local gid, reason = Lk.Guide(KIND, key)
	if not gid and reason == "tabs" and done then

		E.CloseTab(done, true)
		gid, reason = Lk.Guide(KIND, key)
		if not gid then return gid, reason end
		for i, t in ipairs(E.GetTabs()) do
			if t.guideId == gid and i ~= done then E.MoveTab(i, done) end
		end
		return gid
	end
	if not (gid and pickupId) then return gid, reason end

	local at, from
	for i, t in ipairs(E.GetTabs()) do
		if t.guideId == pickupId then at = i end
		if t.guideId == gid then from = i end
	end
	if at and from then
		E.CloseTab(at, true)
		if at < from then from = from - 1 end
		E.MoveTab(from, at)
	end
	return gid
end







local function openKey()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local id = g and g.id
	return type(id) == "string" and id:match("^lookup/" .. KIND .. "/(.+)$") or nil, g
end

function Dungeons.HandinStale(key, guide)
	local have = {}
	for _, s in ipairs(type(guide) == "table" and guide.steps or {}) do
		for _, g in ipairs(s.goals or {}) do
			if g.t == "turnin" and g.quest then have[g.quest] = true end
		end
	end
	local plan = Dungeons.HandinPlan(key)
	for _, h in ipairs(plan and plan.hand or {}) do
		if not have[h.quest.id] then return true end
	end
	return false
end

local pending = false
local function keepUp()
	pending = false
	local key, guide = openKey()
	if key and Dungeons.IsEnabled() and Dungeons.HandinStale(key, guide) then LK().Guide(KIND, key) end
end
local function soon()
	if pending then return end
	pending = true
	ns.After(0.5, keepUp)
end
ns.RegisterEvent("QUEST_ACCEPTED", soon)
ns.RegisterEvent("QUEST_LOG_UPDATE", soon)
ns.On("GUIDE_CHANGED", soon)


if ns.Lookup and ns.Lookup.RegisterPlanner then
	ns.Lookup.RegisterPlanner(KIND, function(key)
		if not Dungeons.IsEnabled() then return nil, "off" end
		local ok, reason = Dungeons.Load()
		if not ok then return nil, reason end
		return Dungeons.HandinGuide(key)
	end)
end








ns.OnInit(function()
	local s = ns.CharState()
	local tabs = type(s.tabs) == "table" and s.tabs or nil
	local Lk = LK()
	if not (tabs and Lk and Lk.GuideId and Lk.BuildGuide) then return end
	local open = {}
	for _, gid in pairs(tabs) do open[gid] = true end
	for i, gid in pairs(tabs) do
		local key = type(gid) == "string" and gid:match("^lookup/pickup/(.+)$")
		local hid = key and Lk.GuideId(KIND, key)
		if hid and not open[hid] and not ns.Guides.Get(gid) and Dungeons.IsEnabled() then
			local def = Lk.BuildGuide(KIND, key)
			if def and def.id == hid and ns.RegisterGuide(def) then
				tabs[i], open[hid] = hid, true
				if s.guide == gid then s.guide = hid end
			end
		end
	end
end)
