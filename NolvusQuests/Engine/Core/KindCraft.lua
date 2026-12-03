

























local _, ns = nil, NolvusQuests
local Engine, Materials = ns.Engine, ns.Materials
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local pairs, ipairs, type = pairs, ipairs, type

local KC = {}
ns.KindCraft = KC

local function access() return Engine.KindAccess end
local function C() return ns.Compat end

local function bags(item) return C().GetItemCount and C().GetItemCount(item) or 0 end

local function itemName(item, fallback)
	return (C().GetItemName and C().GetItemName(item)) or fallback or ("#" .. tostring(item))
end

local function quality(item)
	return C().GetItemQuality and C().GetItemQuality(item) or nil
end


function KC.SkillName(line)
	local Nearby = ns.Nav and ns.Nav.nearby
	return (Nearby and Nearby.ProfessionName and Nearby.ProfessionName(line)) or (C().GetSkillLineName and C().GetSkillLineName(line)) or nil
end





local function madeState()
	local s = ns.CharState()
	local k = s.kindCraft
	if type(k) ~= "table" then
		k = {}
		s.kindCraft = k
	end
	if type(k.made) ~= "table" then k.made = {} end
	return k.made
end

local function madeKey(guide, goal) return tostring(guide.id) .. ":" .. tostring(goal.spell or goal.item) end







local cache = {}
function KC.Stretches()
	local a = access()
	local G = a and a.guide()
	if not (G and G.steps) then return {} end
	local gen = a.generation()
	if cache.guide == G and cache.gen == gen then return cache.list end
	local list, last = {}, {}
	for s, step in ipairs(G.steps) do
		if a.stepApplies(step) then
			local sec = a.sectionOf(s)
			for g, goal in ipairs(step.goals or {}) do
				if goal.t == "craft" and type(goal.untilSkill) == "number" and a.goalApplies(goal) then
					local line = goal.skillLine or 0
					local from = last[line] or (sec and sec.from) or 1
					list[#list + 1] = { s = s, g = g, goal = goal, from = from }
					last[line] = goal.untilSkill
				end
			end
		end
	end
	cache.guide, cache.gen, cache.list = G, gen, list
	return list
end




function KC.Stretch(index, rank)
	local list = KC.Stretches()
	local function under(st)
		local r = type(rank) == "table" and (rank[st.goal.skillLine or 0] or rank[0]) or rank
		return st.goal.untilSkill > (r or 0)
	end
	for k, st in ipairs(list) do
		if st.s >= (index or 1) and under(st) then return st, k end
	end
	for k, st in ipairs(list) do
		if under(st) then return st, k end
	end
	return nil
end



local function skills()
	local out = {}
	local first, second
	if Engine.SkillBar then first, second = Engine.SkillBar() end
	for _, bar in ipairs({ first, second }) do
		local rank, cap = C().GetSkillRank(bar.line)
		if type(rank) ~= "number" or rank <= 0 then rank = nil end
		out[#out + 1] = { b = bar, rank = rank, cap = cap }
	end
	return out
end



local function skillOf(list, line)
	for _, s in ipairs(list) do
		if s.b.line == line then return s end
	end
	return list[#list]
end


local function ranksOf(list)
	local r = {}
	for _, s in ipairs(list) do
		r[s.b.line] = s.rank or 0
		r[0] = s.rank or 0
	end
	return r
end

local function craftName(goal)
	return goal.item and itemName(goal.item, goal.itemName) or goal.spellName or ""
end


function KC.Colour(goal, k)
	local y, grey = goal.yellow, goal.grey
	if not (y and grey) then return nil end
	local green = floor((y + grey) / 2)
	if k < y then return "orange", green end
	if k < green then return "yellow", green end
	if k < grey then return "green", green end
	return "grey", green
end



local DIFFICULTY = { optimal = "orange", medium = "yellow", easy = "green", trivial = "grey" }
function KC.WindowColour(goal)
	if not (goal.spell and GetNumTradeSkills and GetTradeSkillInfo) then return nil end
	local spellName = (C_Spell and C_Spell.GetSpellName) or (GetSpellInfo and function(id) return (GetSpellInfo(id)) end)
	local ok, name = pcall(spellName or function() return nil end, goal.spell)
	if not ok or type(name) ~= "string" then return nil end
	local okN, n = pcall(GetNumTradeSkills)
	if not okN or type(n) ~= "number" then return nil end
	for i = 1, n do
		local okI, label, kind = pcall(GetTradeSkillInfo, i)
		if okI and label == name then return DIFFICULTY[kind] end
	end
	return nil
end


local function maker(G, item)
	for _, step in ipairs(G.steps) do
		for _, goal in ipairs(step.goals or {}) do
			if goal.t == "craft" and goal.item == item and type(goal.reagents) == "table" and goal.reagents[1] then return goal end
		end
	end
	return nil
end


local function placeOf(goal)
	local c = access().chosen(goal)
	local npc = c and (c.npcName or c.name) or goal.npcName
	local id = c and c.npc or goal.npc
	if id and ns.Names and ns.Names.Npc then npc = ns.Names.Npc(id) or npc end
	return npc, c and c.map or goal.map, id
end


local function coverTypes(view, types, out, done)
	out = out or {}
	for gi, gv in ipairs(view and view.goals or {}) do
		if types[gv.t] or (done and gv.status == "done") then out[#out + 1] = gi end
	end
	return out
end








function KC.StretchNeeds(st, rank)
	local a = access()
	local G = a.guide()
	local goal = st.goal
	local left = ceil(a.craftsFrom(goal, st.from, max(rank or 0, st.from)) - 0.001)
	local rows, at = {}, {}
	local function add(item, name, need, have, parts)
		local r = at[item]
		if not r then
			r = { item = item, name = name, need = 0, have = 0, parts = { bags = 0, bank = 0, mail = 0, coming = 0, made = 0 } }
			at[item] = r
			rows[#rows + 1] = r
			local total, p = Materials.Have(item)
			r.own = total
			r.parts.bags, r.parts.bank, r.parts.mail, r.parts.coming = p.bags, p.bank, p.mail, p.coming
		end
		r.need = r.need + need
		if parts then
			r.parts.made = r.parts.made + parts.made
			r.madeItem, r.madeName, r.madeCount = parts.item, parts.name, (r.madeCount or 0) + parts.count
		end
	end
	for _, rg in ipairs(goal.reagents or {}) do
		local per = rg.count or 1
		local need = left * per
		local mk = maker(G, rg.item)
		if mk then
			local held = Materials.Have(rg.item)
			local use = min(held, need)
			for _, raw in ipairs(mk.reagents) do
				local k = raw.count or 1
				add(raw.item, itemName(raw.item, raw.itemName), need * k, nil, { made = use * k, item = rg.item, name = itemName(rg.item, rg.itemName), count = use })
			end
		else
			add(rg.item, itemName(rg.item, rg.itemName), need)
		end
	end
	for _, r in ipairs(rows) do
		r.have = min(r.need, r.own + r.parts.made)
	end
	return rows, left
end



local busy = false
function Engine.FarmMinutes(item)
	if busy then return nil end
	local a = access()
	local G = a and a.guide()
	if not (G and Materials) then return nil end
	local e = Materials.Index(G)[item]
	local gg = e and e.gather and e.gather[1] and e.gather[1].goal
	if not gg then return nil end
	busy = true
	local ok, minutes = pcall(function()
		local fv = a.farm(gg)

		if not (fv and fv.minutes) or (Engine.IsAreaGoal and Engine.IsAreaGoal(gg)) then return nil end
		local missing = a.needOf(gg) - bags(item)
		local list = skills()
		local st = list[1] and KC.Stretch(a.current(), ranksOf(list))
		if st and missing > 0 then
			local rank = skillOf(list, st.goal.skillLine).rank
			for _, r in ipairs(KC.StretchNeeds(st, rank)) do
				if r.item == item then return ceil(fv.minutes * max(0, r.need - r.have) / missing) end
			end
		end
		return fv.minutes
	end)
	busy = false
	return ok and minutes or nil
end





local M = Engine.KindModels


local function skillMeter(s)
	local b, rank, cap = s.b, s.rank, s.cap
	local name = KC.SkillName(b.line)
	if not rank then
		return { kind = "skill", name = name, nameKind = "skill", value = 0, max = 0, frac = 0, learned = false, skillLine = b.line }
	end
	cap = (type(cap) == "number" and cap > 0) and cap or max(rank, 1)
	return { kind = "skill", name = name, nameKind = "skill", value = rank, max = cap, frac = min(1, rank / cap), learned = true, skillLine = b.line }
end


local function professionMeter(view)
	local list = skills()
	if #list == 0 then return nil end
	local covers = coverTypes(view, { skill = true })
	if #list == 1 then
		local m = skillMeter(list[1])
		m.covers = covers
		return m
	end
	return { kind = "skill", pair = { skillMeter(list[1]), skillMeter(list[2]) }, covers = covers }
end

M.meter = function(view, kind)
	if kind == "profession" then return professionMeter(view) end
	if kind == "reputation" then return KC.RepMeter(view) end
	return nil
end






function KC.GatherTitle(view)
	local t = view and view.title
	if type(t) ~= "string" or t == "" then return nil end
	local head, rest = t:match("^(.-) \194\183 (.+)$")
	if not (head and head ~= "") then head, rest = t, nil end
	local action = head:match("^(.-)%s+" .. (ns.L and ns.L["until"] or "until") .. "%s+.+$") or head:match("^(.-)%s+until%s+.+$")
		or head:match("^(.-)%s+to%s+%d+$")
	return head, rest, (action and action ~= "") and action or head
end





local function plural(name)

	local head, tail = name:match("^(.-)( of .+)$")
	if head and head ~= "" then return plural(head) .. tail end
	if name:find("[sx]$") or name:find("[cs]h$") then return name .. "es" end
	if name:find("[^aeiou]y$") then return name:sub(1, -2) .. "ies" end
	if name:find("wolf$") or name:find("Wolf$") then return name:sub(1, -2) .. "ves" end
	return name .. "s"
end
function KC.Beasts(view, goal, areas)
	local sum, order = {}, {}
	local function add(npc, n)
		npc, n = tonumber(npc), tonumber(n) or 0
		if not npc then return end
		if not sum[npc] then order[#order + 1] = npc end
		sum[npc] = (sum[npc] or 0) + n
	end
	if not areas and view and goal then
		local a = access()
		local G = a and a.guide()
		local step = G and G.steps[view.index]
		for gi, g in ipairs(step and step.goals or {}) do
			if g == goal then
				areas = KC.Areas(view.index, gi, goal)
				break
			end
		end
	end
	local cands = goal and goal.candidates or {}
	for _, ar in ipairs(areas and areas.list or {}) do
		local c = cands[ar.i]
		if c and type(c.beasts) == "string" then
			for npc, n in c.beasts:gmatch("(%d+):(%d+)") do add(npc, n) end
		end
	end
	if #order == 0 then
		local wants = view and Engine.StepNodeWants and Engine.StepNodeWants(view.index)
		for _, w in ipairs(type(wants) == "table" and wants or {}) do
			for _, b in ipairs(type(w.beasts) == "table" and w.beasts or {}) do add(b.npc, b.count) end
		end
	end
	table.sort(order, function(a, b) if sum[a] ~= sum[b] then return sum[a] > sum[b] end return a < b end)
	local english = not GetLocale or GetLocale():sub(1, 2) == "en"
	local out = {}
	for _, npc in ipairs(order) do

		local name = ns.Nodes and ns.Nodes.KindName and ns.Nodes.KindName(-npc)
		if name then out[#out + 1] = english and plural(name) or name end
		if #out == 3 then break end
	end
	return out
end









local function nodeKinds(view, line, whole)
	local N = ns.Nodes
	local wants = view and Engine.StepNodeWants and Engine.StepNodeWants(view.index)
	if whole then
		local G = access().guide()
		local step = G and view and G.steps[view.index]
		local kinds, seen = {}, {}

		local side = UnitFactionGroup and UnitFactionGroup("player")
		local code = side == "Alliance" and "A" or side == "Horde" and "H" or nil
		for _, g in ipairs(step and step.goals or {}) do
			for _, c in ipairs(g.t == "skill" and g.candidates or {}) do
				local theirs = not (code and c.faction and c.faction ~= "AH" and not c.faction:find(code, 1, true))
				for name in tostring(theirs and c.nodes or ""):gmatch("[^,]+") do
					if not seen[name] then seen[name], kinds[#kinds + 1] = true, name end
				end
			end
		end
		wants = { { line = line, kinds = kinds } }
	end
	if type(wants) ~= "table" or not (N and N.KindsOf and N.KindName) then return {} end
	local all = N.Kinds and N.Kinds() or {}

	local rank = not whole and C().GetSkillRank and C().GetSkillRank(line) or nil
	if rank == 0 then rank = nil end
	local set, list = {}, {}
	for _, w in ipairs(wants) do
		for i in pairs((w.line == nil or w.line == line) and N.KindsOf(w, {}) or {}) do
			if all[i] and all[i].line and all[i].line ~= line then i = nil end
			if i and rank and all[i] and tonumber(all[i].skill) and all[i].skill > rank then i = nil end

			local k = i and all[i]
			local base = i and (k and k.base and k.base > 0 and k.base or i)
			if base and not set[base] then
				set[base] = true
				list[#list + 1] = base
			end
		end
	end
	table.sort(list)
	local out, ids = {}, {}
	for _, i in ipairs(list) do
		local name = N.KindName(i)
		if name then out[#out + 1], ids[#out + 1] = name, i end
		if #out == 3 then break end
	end
	return out, ids
end

local function andList(names)
	local L = ns.L
	if #names == 1 then return names[1] end
	if #names == 2 then return string.format(L["%s and %s"], names[1], names[2]) end
	return string.format(L["%s, %s and %s"], names[1], names[2], names[3])
end




function KC.Mates(view, goal)
	local list = goal and goal.t == "skill" and goal.candidates
	local G = list and view and access().guide()
	local step = G and G.steps[view.index]
	if not step then return nil end
	local out = {}
	for _, g in ipairs(step.goals or {}) do
		if g.t == "skill" and g.candidates == list then out[#out + 1] = g end
	end
	return #out > 1 and out or nil
end













function KC.GatherObject(view, goal, areas, most, alone, bare)
	local L = ns.L
	if not L then return nil end
	local mates = not alone and KC.Mates(view, goal)
	if mates then
		local parts, phrases, rest = {}, {}, 0
		for _, g in ipairs(mates) do
			local words = KC.GatherObject(view, g, areas, nil, 2, true)
			if words then
				parts[#parts + 1] = { words = words, line = g.skillLine }
				local n = g.skillLine == 393 and KC.Beasts(view, g, areas) or nodeKinds(view, g.skillLine)
				if g.skillLine == 182 then
					for k = math.max(1, #n - 1), #n do phrases[#phrases + 1] = n[k] end
				else
					phrases[#phrases + 1] = KC.GatherObject(view, g, areas, nil, 2)
				end
				rest = rest + math.max(0, #n - 2)
			end
		end

		if #parts < #mates then return nil end
		local words
		if most then
			if #phrases > 3 then
				rest = rest + #phrases - 2
				phrases = { phrases[1], phrases[2] }
			end
			words = rest > 0 and string.format(L["%s, %s and %d more"], phrases[1], phrases[2], rest) or andList(phrases)
		else
			words = string.format(L["%s and %s"], parts[1].words, parts[2].words)
		end
		return words, mates[1].skillLine, parts
	end
	local line = goal and (goal.skillLine or (type(goal.gather) == "table" and goal.gather.skillLine))
	local names
	if line == 393 then
		names = KC.Beasts(view, goal, areas)
	elseif line == 186 or line == 182 then
		names = nodeKinds(view, line)

		if #names == 0 and bare then names = nodeKinds(view, line, true) end
	end
	if not names or #names == 0 then return nil end

	local more = most and #names > math.max(most, 1) and #names - 1 or nil
	if most == 0 then names = { names[1] } end
	if more then names = { names[1] } end
	if type(alone) == "number" and #names > alone then
		local keep = {}
		for k = #names - alone + 1, #names do keep[#keep + 1] = names[k] end
		names = keep
	end
	local words
	if line == 186 and (not GetLocale or GetLocale():sub(1, 2) == "en") and bare then
		for i, n in ipairs(names) do names[i] = n:match("^(.-) Vein$") or n:match("^(.-) Deposit$") or plural(n) end
	elseif line == 186 and (not GetLocale or GetLocale():sub(1, 2) == "en") then

		local stems, veins = {}, true
		for i, n in ipairs(names) do
			stems[i] = n:match("^(.-) Vein$")
			if not stems[i] then veins = false end
		end
		if veins then
			words = andList(stems) .. " Veins"
		else
			for i, n in ipairs(names) do names[i] = plural(n) end
		end
	end
	words = words or andList(names)
	if more and most > 0 then words = string.format(L["%s and %d more"], words, more) end
	return words, line
end






function KC.GatherAction(view, goal, areas)
	local _, _, action = KC.GatherTitle(view)
	local words, line, parts = KC.GatherObject(view, goal, areas)
	if not words then return action end
	local L = ns.L


	local rows = parts and #parts == 2 and KC.GatherRows(view, goal, areas)
	if rows and #rows == 2 then return string.format(L["%s · %s"], rows[1].title, rows[2].title) end
	if line == 393 then return string.format(L["Skin %s"], words) end
	if line == 182 then return string.format(L["Gather %s"], words) end
	return string.format(L["Mine %s"], words)
end





local TIER_ITEM = {
	[186] = { { 65, 2770 }, { 125, 2771 }, { 175, 2772 }, { 245, 3858 }, { 300, 10620 } },
	[182] = { { 70, 2447 }, { 115, 2450 }, { 160, 3355 }, { 205, 3358 }, { 230, 8836 }, { 300, 13464 } },
	[393] = { { 100, 2318 }, { 150, 2319 }, { 200, 4234 }, { 250, 4304 }, { 300, 8170 } },
}

function KC.TierItem(line, level)
	for _, t in ipairs(TIER_ITEM[line or 0] or {}) do
		if (level or 0) <= t[1] then return t[2] end
	end
	return nil
end


local function namedKindItem(view, line)
	local _, ids = nodeKinds(view, line)
	if #ids == 0 then ids = select(2, nodeKinds(view, line, true)) end
	local all = ns.Nodes and ns.Nodes.Kinds and ns.Nodes.Kinds() or {}
	local kind = all[ids[math.max(1, #ids - 1)] or 0]
	return kind and kind.icon or nil
end



function KC.GatherItem(view, goal, areas)
	local mates = KC.Mates(view, goal)
	if mates and goal.skillLine ~= 393 then
		local icon = namedKindItem(view, goal.skillLine)
		if icon then return icon end
	end
	local cands = goal and goal.candidates
	local i = areas and areas.list and areas.list[1] and areas.list[1].i
	for _, a in ipairs(areas and areas.list or {}) do if a.current then i = a.i end end
	local c = cands and (cands[i or 1] or cands[1])
	local first = c and type(c.items) == "string" and tonumber(c.items:match("^(%d+)"))
	if first then return first end
	local G = access().guide()
	local step = G and view and G.steps[view.index]
	local raw = step and step.title
	local named = type(raw) == "string" and tonumber(raw:match("{item:(%d+)}"))
	if named then return named end
	return goal and KC.TierItem(goal.skillLine, goal.level) or nil
end





function KC.GatherRows(view, goal, areas)
	local mates = KC.Mates(view, goal)
	if not mates then return nil end
	local G = access().guide()
	local step = G and G.steps[view.index]
	local L = ns.L
	local rows = {}
	for _, g in ipairs(mates) do
		local words = KC.GatherObject(view, g, areas, nil, 2, true)
		if not words then return nil end
		local gi
		for k, sg in ipairs(step and step.goals or {}) do if sg == g then gi = k end end
		local verb = g.skillLine == 182 and L["Gather %s"] or g.skillLine == 393 and L["Skin %s"] or L["Mine %s"]
		rows[#rows + 1] = { gi = gi, title = string.format(verb, words), item = KC.GatherItem(view, g, areas) }
	end
	return rows
end






local function skillRow(view)
	local gi
	for i, gv in ipairs(view.goals or {}) do
		if (gv.status == "active" or gv.status == "pending") and gv.t ~= "note" then
			if gv.t ~= "skill" or gi then return nil end
			gi = i
		end
	end
	if not gi or (M.areas and M.areas(view, "profession")) then return nil end
	local G = access().guide()
	local goal = G and G.steps[view.index] and G.steps[view.index].goals[gi]
	local _, where = KC.GatherTitle(view)
	local title = KC.GatherAction(view, goal)
	return { skill = view.goals[gi], goalIndex = gi, step = view.index, title = title, where = where, item = KC.GatherItem(view, goal),
		covers = { gi } }
end




function KC.RowAction(view)
	if not view then return nil end
	local m = (M.areas and M.areas(view, "profession")) or skillRow(view)
	return m and m.title or nil
end





M.stretch = function(view, kind)
	if kind ~= "profession" then return nil end
	local list = skills()
	if #list == 0 then return nil end
	local st = KC.Stretch(view and view.index, ranksOf(list))
	if not (st and view and st.s == view.index) then return view and skillRow(view) or nil end

	local own = skillOf(list, st.goal.skillLine)
	local learned = own.rank ~= nil
	local rank = own.rank or 0
	local a = access()
	local G = a.guide()
	local goal = st.goal
	local colour, green = KC.Colour(goal, rank)
	colour = learned and (KC.WindowColour(goal) or colour) or nil
	local left = goal.yellow and ceil(a.craftsFrom(goal, st.from, max(rank, st.from)) - 0.001) or nil
	local made = 0
	local rec = madeState()[madeKey(G, goal)]
	if type(rec) == "table" and type(rec.n) == "number" then made = rec.n end
	local gv = view.goals and view.goals[st.g]
	local covers = coverTypes(view, {}, { st.g }, true)
	return { item = goal.item, recipe = goal.spell, name = craftName(goal), quality = goal.item and quality(goal.item), colour = colour,
		yellow = goal.yellow, green = green, grey = goal.grey, made = made, left = left, moveOn = goal.untilSkill, rank = rank,
		learned = learned, spell = KC.SkillName(own.b.line), step = st.s, goalIndex = st.g, done = gv and gv.status == "done" or false,
		covers = covers }
end



local GATHER_LINE = { [186] = "mine", [393] = "skin", [182] = "herb", [356] = "fish", [333] = "disenchant" }
local GATHER_SKILL = { mining = "mine", skinning = "skin", herbalism = "herb", fishing = "fish", enchanting = "disenchant" }
function KC.GatherVerb(goal)
	local w = type(goal.gather) == "table" and goal.gather or nil
	if not w then return "farm" end
	local v = (w.skillLine and GATHER_LINE[w.skillLine]) or (type(w.skill) == "string" and GATHER_SKILL[w.skill:lower()])
	if v then return v end
	if w.skill or w.skillLine then return "make" end
	return "farm"
end


local function materialGoal(goal)
	if not goal.item or goal.quest then return false end
	return (goal.t == "collect" and goal.gather ~= nil) or goal.t == "auction" or goal.t == "buy"
end







function KC.AreaParts(c)
	if type(c) ~= "table" then return nil end
	local N = ns.Names
	local place = (Engine.AreaPlace and Engine.AreaPlace(c)) or (c.aid and N and N.Area and N.Area(c.aid)) or c.area or ""
	local zone = c.map and C().GetMapName and C().GetMapName(c.map) or ""
	return place, zone, (c.near and place:lower() ~= zone:lower()) and true or false
end







KC.AREA_ROWS = 3
function KC.Areas(s, gi, goal)
	if not (s and goal and Engine.IsAreaGoal and Engine.AreaChoices and Engine.IsAreaGoal(goal)) then return nil end
	local v = Engine.AreaChoices(s, gi)
	if type(v) ~= "table" then return nil end
	local all, list = v.list or {}, {}
	for i = 1, min(#all, KC.AREA_ROWS) do list[i] = all[i] end
	for i = KC.AREA_ROWS + 1, #all do
		if all[i].current or all[i].picked then
			list[KC.AREA_ROWS] = all[i]
			break
		end
	end
	local cands = goal.candidates or {}
	local out
	if type(v.out) == "table" then
		local o = v.out
		out = { name = o.name, fromC = o.from and cands[o.from] or nil, next = o.next, nextC = o.i and cands[o.i] or nil, i = o.i }
	end
	local item = goal.item
	if not item then
		local c = cands[1]
		item = c and tonumber(type(c.items) == "string" and c.items:match("^(%d+)") or nil)
	end
	local verb = v.verb
	if not verb then
		local line = goal.skillLine or (type(goal.gather) == "table" and goal.gather.skillLine)
		verb = GATHER_LINE[line or 0] or KC.GatherVerb(goal)
	end

	return { verb = verb, pair = v.pair, list = list, safeFrom = #list == 0 and v.safeFrom or nil, safeZone = #list == 0 and v.safeZone or nil, out = out, what = item and itemName(item) or nil,
		step = s, goalIndex = gi }
end




function KC.NoSkill(G, step, goal)
	local w = type(goal.gather) == "table" and goal.gather or nil
	if not (w and (w.skillLine or w.skill)) then return false end
	local buys = false
	for _, o in ipairs(step.goals or {}) do
		if o.t == "auction" and o.item == goal.item then buys = true end
	end
	if not buys then return false end
	Materials.Index(G)
	local _, why = Materials.CanGather(goal)
	return why == "skill"
end










M.get = function(view, kind)
	if kind ~= "profession" then return nil end
	local a = access()
	local G = a.guide()
	local step = view and G and G.steps[view.index]
	if not step then return nil end
	local list, byItem, covers = {}, {}, {}
	local selfFound = Materials.SelfFound()
	local gatherOnly = ns.GuideKinds and ns.GuideKinds.GatheringOnly and ns.GuideKinds.GatheringOnly(G) or false
	for gi, goal in ipairs(step.goals or {}) do
		local gv = view.goals and view.goals[gi]
		if gv and materialGoal(goal) then
			covers[#covers + 1] = gi
			local e = byItem[goal.item]
			if not e then
				e = { item = goal.item, name = itemName(goal.item, goal.itemName), quality = quality(goal.item), ways = {} }
				byItem[goal.item] = e
				list[#list + 1] = e
			end
			local applies = gv.status ~= "na"
			if applies and not e.goalIndex then
				e.goalIndex, e.status = gi, gv.status
				local p = type(gv.progress) == "table" and gv.progress or nil
				e.need = p and p.max or a.needOf(goal)
				e.have = min(p and p.cur or bags(goal.item), e.need)
			end
			local w



			if goal.t == "collect" and not (selfFound or gatherOnly) and KC.NoSkill(G, step, goal) then
				w = nil
			elseif goal.t == "collect" then
				local npc, map = placeOf(goal)
				w = { way = "gather", verb = KC.GatherVerb(goal), npc = npc, map = map }
				local areas = KC.Areas(view.index, gi, goal)
				if areas then

					w.areas, w.verb = areas, areas.verb or w.verb
					if areas.safeFrom then w.map = nil end
				else
					local fv = a.farm(goal)
					local missing = a.needOf(goal) - bags(goal.item)
					if fv and fv.minutes and fv.minutes > 0 and missing > 0 then
						w.minutes = fv.minutes
						w.rate = max(1, floor(missing * 60 / fv.minutes + 0.5))
					end
				end
				local gw = type(goal.gather) == "table" and goal.gather or nil
				if w.verb == "disenchant" and gw and gw.min and gw.max then w.levels = { gw.min, gw.max } end
			elseif goal.t == "auction" then
				if not (selfFound or gatherOnly) then
					local toGet = max(0, a.needOf(goal) - Materials.Have(goal.item))
					w = { way = "buy", toGet = toGet }
					if toGet > 0 then w.copper = Materials.Price(goal.item, toGet) end
				end
			else
				local npc, map = placeOf(goal)
				w = { way = "vendor", npc = npc, map = map }
			end
			if w then
				w.goalIndex, w.current = gi, applies or (gatherOnly and w.way == "gather")
				e.ways[#e.ways + 1] = w
			end
		end
	end
	if #list == 0 then return nil end
	for _, e in ipairs(list) do
		e.need = e.need or 0
		e.have = e.have or 0
		e.done = e.status == "done"
	end
	return { items = list, covers = covers }
end








M.choice = function(view, kind)
	if kind ~= "profession" then return nil end
	local a = access()
	local G = a.guide()
	local step = view and G and G.steps[view.index]
	if not step then return nil end
	local sec = G.sections and step.section and G.sections[step.section]
	local prof = sec and ((sec.skillLine and KC.SkillName(sec.skillLine)) or sec.skill)
	local function short(name)
		if type(name) ~= "string" or type(prof) ~= "string" or prof == "" then return name end
		local s = (name:gsub("%s+" .. prof:gsub("%p", "%%%0") .. "$", ""))
		return s ~= "" and s or name
	end
	local options, covers, skip, note = {}, {}, nil, nil
	for gi, goal in ipairs(step.goals or {}) do
		local gv = view.goals and view.goals[gi]
		if gv and gv.status ~= "na" then
			if goal.t == "spec" then
				options[#options + 1] = { goalIndex = gi, spell = goal.spell, name = short(gv.subject or goal.spellName), note = goal.note, npc = gv.npc,
					npcName = gv.npcName, map = gv.map, state = gv.specState }
				covers[#covers + 1] = gi
			elseif goal.t == "task" and goal.either then
				skip = { goalIndex = gi, text = goal.text, on = gv.ticked and true or false }
				covers[#covers + 1] = gi
			elseif goal.t == "note" then
				note = note or goal.text
				covers[#covers + 1] = gi
			end
		end
	end
	if #options == 0 then return nil end
	return { title = view.title, step = view.index, options = options, skip = skip, note = note, covers = covers }
end







M.areas = function(view, kind)
	if kind ~= "profession" then return nil end
	local a = access()
	local G = a.guide()
	local step = view and G and G.steps[view.index]
	if not step then return nil end
	for gi, goal in ipairs(step.goals or {}) do
		local gv = view.goals and view.goals[gi]
		if goal.t == "skill" and gv and (gv.status == "active" or gv.status == "pending") then
			local areas = KC.Areas(view.index, gi, goal)
			if areas then


				local _, where = KC.GatherTitle(view)
				local title = KC.GatherAction(view, goal, areas)
				local covers, goals, rows = { gi }, nil, nil
				local mates = KC.Mates(view, goal)
				if mates then
					covers, goals = {}, {}
					for mi, g in ipairs(step.goals) do
						for _, m in ipairs(mates) do
							if m == g and view.goals[mi] then
								covers[#covers + 1] = mi
								goals[#goals + 1] = view.goals[mi]
							end
						end
					end
					rows = KC.GatherRows(view, goal, areas)
					for _, r in ipairs(rows or {}) do r.goal = view.goals[r.gi] end
				end
				return { goal = gv, goals = goals, rows = rows, step = view.index, goalIndex = gi, verb = areas.verb, areas = areas, covers = covers,
					title = title, where = where, item = KC.GatherItem(view, goal, areas) }
			end
		end
	end
	return nil
end








M.disenchant = function(view, kind)
	if kind ~= "profession" then return nil end
	local DB = ns.DisenchantBag
	local G = access().guide()
	local st = DB and view and G and DB.Step(G, view.index)
	if not st then return nil end
	local gv = view.goals and view.goals[st.skill]
	if not (gv and (gv.status == "active" or gv.status == "pending")) then return nil end
	local step = G.steps[view.index]
	local bagItems = DB.Scan()
	local count = #bagItems
	local items = {}
	for i = 1, min(count, DB.LIST) do items[i] = bagItems[i] end
	local current = DB.Way(G.id, count)
	local ways, covers = {}, { st.skill }
	local function way(name, gi)
		if not gi then return end
		local goal = step.goals[gi]
		ways[#ways + 1] = { way = name, goalIndex = gi, text = goal.text, note = goal.note, current = current == name }
		if gi ~= st.skill then covers[#covers + 1] = gi end
	end
	way("disenchant", st.skill)
	way("auction", st.auction)
	way("skip", st.skip)



	local _, where, title = KC.GatherTitle(view)
	local sg = step.goals[st.skill]
	return { goal = gv, step = view.index, goalIndex = st.skill, title = title, where = where,
		skill = KC.SkillName(sg.skillLine) or sg.skill, level = sg.level, count = count, items = items, more = count - #items,
		ways = ways, current = current, covers = covers }
end




M.shopping = function(view, kind)
	if kind ~= "profession" then return nil end
	local a = access()
	local G = a.guide()
	if not (G and view) then return nil end
	local sec = a.sectionOf(view.index)
	local rows, at = {}, {}
	for s, step in ipairs(G.steps) do
		if a.sectionOf(s) == sec and a.stepApplies(step) then
			for _, goal in ipairs(step.goals or {}) do
				if materialGoal(goal) and a.goalApplies(goal) then
					local r = at[goal.item]
					if not r then
						r = { item = goal.item, name = itemName(goal.item, goal.itemName), quality = quality(goal.item), need = 0, way = "vendor" }
						at[goal.item] = r
						rows[#rows + 1] = r
					end
					r.need = max(r.need, a.needOf(goal))
					local way = a.materialWay(goal)
					if way then r.way = way end
				end
			end
		end
	end
	if #rows == 0 then return nil end
	local buy, met = {}, 0
	for _, r in ipairs(rows) do
		r.have = min(r.need, (Materials.Have(r.item)))
		r.toGet = r.need - r.have
		if r.toGet == 0 then met = met + 1 end
		if r.way == "buy" and r.toGet > 0 then buy[#buy + 1] = { item = r.item, name = r.name, count = r.toGet } end
	end
	return { rows = rows, met = met, buy = buy }
end


if ns.RegisterEvent then
	for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE" }) do
		ns.RegisterEvent(e, function() ns.Fire("KIND_CRAFT_MADE") end)
	end
end


if ns.RegisterEvent then
	ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
		if unit ~= "player" or type(spellID) ~= "number" then return end
		local a = access()
		local G = a and a.guide()
		if not G then return end
		for _, st in ipairs(KC.Stretches()) do
			if st.goal.spell == spellID then
				local made = madeState()
				local key = madeKey(G, st.goal)
				local rec = made[key]
				if type(rec) ~= "table" then
					rec = { n = 0 }
					made[key] = rec
				end
				rec.n = rec.n + 1
				ns.Fire("KIND_CRAFT_MADE", spellID)
				return
			end
		end
	end, "player")
end






local function repGoal(view)
	local a = access()
	local G = a.guide()
	if not (G and G.steps) then return nil end
	local from = view and view.index or 1
	for pass = 1, 2 do
		for s = pass == 1 and from or 1, #G.steps do
			local step = G.steps[s]
			if a.stepApplies(step) then
				for g, goal in ipairs(step.goals or {}) do
					if goal.t == "rep" and goal.faction and a.goalApplies(goal) then return goal, s, g end
				end
			end
		end
	end
	return nil
end


local function repValue(goal, quest, faction)
	local r = goal and type(goal.rewards) == "table" and goal.rewards.rep
	if type(r) ~= "table" and ns.Codex and ns.Codex.Quest then
		local rec = ns.Codex.Quest(quest)
		r = rec and rec.rewards and type(rec.rewards) == "table" and rec.rewards.rep or (rec and rec.rep)
	end
	if type(r) ~= "table" then return nil end
	for _, e in ipairs(r) do
		if type(e) == "table" and (e.faction == faction or not faction) and type(e.value) == "number" then return e.value end
	end
	return nil
end



local function stepTurnin(view, faction)
	local a = access()
	local G = a.guide()
	local step = view and G.steps[view.index]
	if not step then return nil end
	for g, goal in ipairs(step.goals or {}) do
		if goal.t == "turnin" and goal.quest and a.goalApplies(goal) then
			local items, covers = {}, { g }
			for gi, o in ipairs(step.goals) do
				if o.t == "collect" and o.item and (not o.quest or o.quest == goal.quest) then
					items[#items + 1] = { item = o.item, count = o.count or 1, name = itemName(o.item, o.itemName), goal = o }
					covers[#covers + 1] = gi
				elseif o.t == "accept" and o.quest == goal.quest then
					covers[#covers + 1] = gi
				end
			end
			local rec = ns.Codex and ns.Codex.Quest and ns.Codex.Quest(goal.quest)
			if #items == 0 and rec then
				for _, ob in ipairs(rec.objectives or {}) do
					if ob.type == "item" and ob.id then items[#items + 1] = { item = ob.id, count = ob.count or 1, name = itemName(ob.id, ob.text) } end
				end
			end
			if #items > 0 then
				local ready
				for _, it in ipairs(items) do
					local n = floor(bags(it.item) / it.count)
					ready = ready and min(ready, n) or n
				end
				local npc, map = placeOf(goal)
				return { quest = goal.quest, title = goal.title or (rec and rec.title) or ("#" .. goal.quest), repeatable = goal.repeatable or (rec and rec.repeatable) or nil,
					items = items, rep = repValue(goal, goal.quest, faction), npc = npc, map = map, ready = ready or 0, covers = covers, goalIndex = g, step = view.index }
			end
		end
	end
	return nil
end

local STANDING_TOP = 8

function KC.RepMeter(view)
	local goal = repGoal(view)
	if not goal then return nil end
	local standing, value, lo, hi, name = C().GetFactionStanding(goal.faction)
	name = name or goal.factionName or ""
	local covers = coverTypes(view, { rep = true })
	if not standing then
		return { kind = "rep", name = name, nameKind = "faction", value = 0, max = 0, frac = 0, seg = { 0, 0 }, ticks = {}, line = {}, faction = goal.faction,
			known = false, covers = covers }
	end
	local span = max(1, hi - lo)
	local into = value - lo
	local t = stepTurnin(view, goal.faction)
	local gain = t and t.rep and t.ready > 0 and t.rep * t.ready or 0
	local toNext = max(0, hi - value)
	local reached = type(goal.standing) == "number" and standing >= goal.standing
	local line = { toNext = toNext, next = standing < STANDING_TOP and ns.StandingName(standing + 1) or nil,
		turnins = t and t.rep and t.rep > 0 and toNext > 0 and ceil(toNext / t.rep) or nil, target = ns.StandingName(goal.standing), reached = reached }
	return { kind = "rep", name = name, nameKind = "faction", value = into, max = span, rank = ns.StandingName(standing), standing = standing,
		frac = min(1, into / span), seg = { min(1, into / span), min(1, (into + gain) / span) }, ticks = {}, line = line, faction = goal.faction,
		known = true, done = standing >= STANDING_TOP, covers = covers }
end

M.turnin = function(view, kind)
	if kind ~= "reputation" then return nil end
	local goal = repGoal(view)
	local t = stepTurnin(view, goal and goal.faction)
	if not t then return nil end

	for _, it in ipairs(t.items) do
		local short = it.count - (bags(it.item) % it.count)
		if t.ready == 0 then
			short = it.count - min(it.count, bags(it.item))
			if short > 0 then
				t.short = { item = it.item, name = it.name, count = short }
				break
			end
		end
	end
	return t
end




M.more = function(view, kind)
	if kind ~= "reputation" then return nil end
	local goal = repGoal(view)
	if not goal then return nil end
	local a = access()
	local G = a.guide()
	local here = view and view.index or 1
	local out, seen, covers = {}, {}, {}
	local function finish()
		if #out == 0 then return nil end
		out.covers = covers
		return out
	end
	local step = G.steps[here]
	local t = step and stepTurnin(view, goal.faction)
	if t then
		local taken = {}
		for _, gi in ipairs(t.covers) do taken[gi] = true end
		for _, gi in ipairs(coverTypes(view, { rep = true })) do taken[gi] = true end
		for gi, o in ipairs(step.goals or {}) do
			if #out < 4 and not taken[gi] and o.quest and not seen[o.quest] and a.goalApplies(o) then


				local mine, rep, progress, open = {}, nil, nil, false
				for gj, p in ipairs(step.goals) do
					if p.quest == o.quest and not taken[gj] and a.goalApplies(p) then
						mine[#mine + 1] = gj
						rep = rep or repValue(p, o.quest, goal.faction)
						local gv = view.goals and view.goals[gj]
						local st = gv and gv.status
						if st ~= "done" and st ~= "skipped" and st ~= "na" then open = true end
						if gv and type(gv.progress) == "table" and p.t ~= "accept" and p.t ~= "turnin" and not progress then
							progress = { cur = gv.progress.cur, max = gv.progress.max }
						end
					end
				end
				if rep and open then
					seen[o.quest] = true
					local rec = ns.Codex and ns.Codex.Quest and ns.Codex.Quest(o.quest)
					out[#out + 1] = { quest = o.quest, title = o.title or (rec and rec.title) or ("#" .. o.quest), rep = rep,
						once = not (o.repeatable or (rec and rec.repeatable)), progress = progress, current = true, step = here, goalIndex = gi }
					for _, gj in ipairs(mine) do covers[#covers + 1] = gj end
				end
			end
		end
	end
	for s = here + 1, #G.steps do
		local ahead = G.steps[s]
		if a.stepApplies(ahead) then
			for g, o in ipairs(ahead.goals or {}) do
				if o.t == "turnin" and o.quest and not seen[o.quest] and a.goalApplies(o) and not a.goalDone(s, g, o) then
					seen[o.quest] = true
					local rec = ns.Codex and ns.Codex.Quest and ns.Codex.Quest(o.quest)
					local from = rec and rec.repFaction == goal.faction and rec.repStanding and ns.StandingName(rec.repStanding) or nil
					local standing = C().GetFactionStanding(goal.faction)
					if from and standing and rec.repStanding <= standing then from = nil end
					out[#out + 1] = { quest = o.quest, title = o.title or (rec and rec.title) or ("#" .. o.quest), rep = repValue(o, o.quest, goal.faction),
						once = not (o.repeatable or (rec and rec.repeatable)), from = from, step = s }
					if #out >= 4 then return finish() end
				end
			end
		end
	end
	return finish()
end

return KC
