local _, ns = ...

local Lv = {}
ns.Leveling = Lv
Lv.PACK = "leveling"
Lv.PREFIX = "leveling/"

ns.RegisterPack({ id = Lv.PACK, builtin = true, title = "Nolvus Guides" })

local defs, order = {}, {}
Lv.defs, Lv.order = defs, order

local function C() return ns.Compat end

function Lv.QuestState(q)
	local c = C()
	if c.IsQuestCompleted(q) then return 3 end
	if c.IsOnQuest(q) then
		return c.IsQuestReadyForTurnIn and c.IsQuestReadyForTurnIn(q) and 2 or 1
	end
	return 0
end

local function compare(a, op, b)
	if op == "<" then return a < b elseif op == "<=" then return a <= b
	elseif op == ">" then return a > b elseif op == ">=" then return a >= b
	elseif op == "==" then return a == b elseif op == "~=" then return a ~= b end
	return false
end

local me = {}
local function who()
	if not me.race then
		local p = C().GetPlayerInfo()
		me.race, me.class, me.faction = p.race, p.class, p.faction
	end
	return me
end

local function onMap(m)
	local map = C().GetPlayerMapPosition and C().GetPlayerMapPosition()
	for _ = 1, 8 do
		if not map or map == 0 then return false end
		if map == m then return true end
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		map = info and info.parentMapID
	end
	return false
end

function Lv.Test(e)
	if type(e) ~= "table" then return e ~= false end
	local k = e.k
	if k == "and" then
		for _, p in ipairs(e.ps) do if not Lv.Test(p) then return false end end
		return #e.ps > 0
	elseif k == "or" then
		for _, p in ipairs(e.ps) do if Lv.Test(p) then return true end end
		return false
	elseif k == "not" then
		return not Lv.Test(e.p)
	elseif k == "q" then
		return compare(Lv.QuestState(e.q), e.op, e.n)
	elseif k == "lvl" then
		local level = C().Readable(UnitLevel("player")) or 1
		return compare(level, e.op, e.n)
	elseif k == "item" then
		return compare(C().GetItemCount(e.id) or 0, e.op, e.n)
	elseif k == "map" then
		return onMap(e.m)
	elseif k == "fac" then
		return (who().faction or "") == e.v
	elseif k == "race" then
		return ns.Guides.NormRace(who().race) == ns.Guides.NormRace(e.v)
	elseif k == "cls" then
		return (who().class or "") == e.v
	elseif k == "hc" then
		return false
	end
	return false
end

---------------------------------------------------------------------------
-- Map safety check
---------------------------------------------------------------------------
local mapOk = {}
local function knownMap(m)
	if mapOk[m] == nil then
		mapOk[m] = (C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)) ~= nil
	end
	return mapOk[m]
end
local function normName(n) return (tostring(n or ""):lower():gsub("^the ", ""):gsub("[^%w]", "")) end

function Lv.BadMaps(def)
	if not (C_Map and C_Map.GetMapInfo) then return nil end
	local bad
	local english = (GetLocale and GetLocale() or "enUS"):match("^en") ~= nil
	local want = {}
	for _, e in ipairs(def.mapCheck or {}) do want[e.map] = e.name end
	for _, m in ipairs(def.maps or {}) do
		local okm = knownMap(m)
		if okm and english and want[m] then
			local info = C_Map.GetMapInfo(m)
			local a, b = normName(info and info.name), normName(want[m])
			okm = a == b or a:find(b, 1, true) ~= nil or b:find(a, 1, true) ~= nil
		end
		if not okm then
			bad = bad or {}
			bad[m] = true
		end
	end
	return bad
end

function Lv.CheckMaps(def, steps)
	local bad = def.badMaps
	if not bad then return 0 end
	local dropped = 0
	for _, st in ipairs(steps) do
		if st.atPoint and bad[st.atPoint.map] then st.atPoint = nil end
		for _, g in ipairs(st.goals or {}) do
			if g.map and bad[g.map] then
				g.map, g.x, g.y, g.f = nil, nil, nil, nil
				dropped = dropped + 1
			end
		end
	end
	return dropped
end

---------------------------------------------------------------------------
-- Registration (Core/LevelingGuides.lua calls Lv.Add once per guide)
---------------------------------------------------------------------------
function Lv.Add(def, src)
	def.pack = Lv.PACK
	def.section = "nolvus"
	def.badMaps = Lv.BadMaps(def)
	if def.badMaps then
		local fn = loadstring(src, "=" .. tostring(def.id))
		local ok, steps = false, nil
		if fn then setfenv(fn, {}); ok, steps = pcall(fn) end
		if ok and type(steps) == "table" then
			if Lv.PlaceSteps then pcall(Lv.PlaceSteps, def, steps) end
			Lv.CheckMaps(def, steps)
			def.steps = steps
		else
			def.stepsSrc = src
		end
	else
		def.stepsSrc = src
	end
	local ok, err = ns.RegisterGuide(def)
	if ok then
		defs[def.id] = def
		order[#order + 1] = def.id
	else
		ns.Debug(("leveling guide %s: %s"):format(tostring(def.id), tostring(err)))
	end
	return ok, err
end

function Lv.Owns(id)
	return type(id) == "string" and id:sub(1, #Lv.PREFIX) == Lv.PREFIX
end

---------------------------------------------------------------------------
-- Finished guides (per character)
---------------------------------------------------------------------------
local function finishedSet()
	local s = ns.CharState and ns.CharState()
	if type(s) ~= "table" then return {} end
	if type(s.levelingDone) ~= "table" then s.levelingDone = {} end
	return s.levelingDone
end
function Lv.IsFinished(id) return finishedSet()[id] == true end
function Lv.SetFinished(id, v) if Lv.Owns(id) then finishedSet()[id] = v and true or nil end end
if ns.On then
	ns.On("GUIDE_COMPLETED", function(id)
		if Lv.Owns(id) then finishedSet()[id] = true end
	end)
end

---------------------------------------------------------------------------
-- Picking a guide
---------------------------------------------------------------------------
function Lv.Available(g, player)
	if not ns.Guides.GuideMatches(g, player) then return false end
	local p = g.pick
	if type(p) == "table" and ns.Cond then
		if p.v and ns.Cond.Eval(p.v) == false then return false end
		if p.e and ns.Cond.Eval(p.e) == true then return false end
	end
	return true
end

function Lv.Recommended(g, player)
	local p = g.pick
	if type(p) == "table" and p.s and ns.Cond then
		local r = ns.Cond.Eval(p.s)
		if r ~= nil then return r end
	end
	if g.recommend == nil then return nil end
	return Lv.Test(g.recommend)
end

function Lv.AvailableGuides(player)
	local G, list = ns.Guides, {}
	for i, id in ipairs(order) do
		local g = G.Get(id)
		if g and Lv.Available(g, player) then list[#list + 1] = { g = g, i = i } end
	end
	table.sort(list, function(a, b)
		local ea, eb = a.g.lead and 0 or 1, b.g.lead and 0 or 1
		if ea ~= eb then return ea < eb end
		local la, lb = a.g.minLevel or 1, b.g.minLevel or 1
		if la ~= lb then return la < lb end
		return a.i < b.i
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.g end
	return out
end

function Lv.Best(player)
	local level = player.level or 1
	for _, lead in ipairs({ true, false }) do
		local fallback
		for _, g in ipairs(Lv.AvailableGuides(player)) do
			if (g.lead and true or false) == lead and not Lv.IsFinished(g.id) then
				local r = Lv.Recommended(g, player)
				if r == true then return g.id end
				if not fallback and r == nil and (g.minLevel or not lead) and level >= (g.minLevel or 1) and level <= (g.maxLevel or g.minLevel or 1) then fallback = g.id end
			end
		end
		if fallback then return fallback end
	end
	return nil
end

function Lv.BestAny(player)
	local level, fallback = player.level or 1, nil
	for _, g in ipairs(Lv.AvailableGuides(player)) do
		if not Lv.IsFinished(g.id) then
			local r = Lv.Recommended(g, player)
			if r == true then return g.id end
			if not fallback and r == nil and level >= (g.minLevel or 1) and level <= (g.maxLevel or g.minLevel or 1) then fallback = g.id end
		end
	end
	return fallback
end

function Lv.Rank(player)
	local level = player.level or 1
	local out, seen = {}, {}
	local function put(id) if id and not seen[id] then seen[id] = true; out[#out + 1] = id end end
	put(Lv.Best(player))
	local list = Lv.AvailableGuides(player)
	for _, g in ipairs(list) do
		if not Lv.IsFinished(g.id) and Lv.Recommended(g, player) == true then put(g.id) end
	end
	for _, g in ipairs(list) do
		if not Lv.IsFinished(g.id) and level >= (g.minLevel or 1) and level <= (g.maxLevel or g.minLevel or 1) then put(g.id) end
	end
	if #out > 0 then return out, nil end
	local best, bestKey
	for _, g in ipairs(list) do
		local lo, hi = g.minLevel or 1, g.maxLevel or g.minLevel or 1
		local key = lo > level and (lo - level) or (1000 + level - hi)
		if not bestKey or key < bestKey then best, bestKey = g.id, key end
	end
	return out, best
end

function Lv.ZoneGuide(player, exclude)
	local map = C().GetPlayerMapPosition and C().GetPlayerMapPosition()
	if not map then return nil end
	local level = player.level or 1
	local best, bestScore
	for _, g in ipairs(Lv.AvailableGuides(player)) do
		if g.id ~= exclude and not Lv.IsFinished(g.id) then
			local hits = type(g.zoneHits) == "table" and g.zoneHits[map] or 0
			if hits >= 3 then
				local fit = (level >= (g.minLevel or 1) - 1 and level <= (g.maxLevel or 1)) and 1000 or 0
				local score = fit + hits
				if not bestScore or score > bestScore then best, bestScore = g.id, score end
			end
		end
	end
	return best
end

---------------------------------------------------------------------------
-- Arrow points as the route's source places them
---------------------------------------------------------------------------
local CONTINENT = { [0] = 1415, [1] = 1414 }
local vec
local function worldToMap(inst, north, west, map)
	if not (map and C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
	vec = vec or CreateVector2D(0, 0)
	vec:SetXY(north, west)
	local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, inst, vec, map)
	if not (ok and pos) then return nil end
	local x, y = pos:GetXY()
	if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
	return nil
end

local zoneAt = {}
function Lv.WorldPoint(w, prefer)
	local inst, north, west = w and w[1], w and w[2], w and w[3]
	if not (inst and north and west) then return nil end
	if prefer then
		local x, y = worldToMap(inst, north, west, prefer)
		if x then return prefer, x * 100, y * 100 end
	end
	local cont = CONTINENT[inst]
	if not cont then return nil end
	local cx, cy = worldToMap(inst, north, west, cont)
	if not cx then return nil end
	local key = ("%d:%.3f:%.3f"):format(cont, cx, cy)
	local zone = zoneAt[key]
	if zone == nil then
		zone = false
		if C_Map.GetMapInfoAtPosition then
			local ok, info = pcall(C_Map.GetMapInfoAtPosition, cont, cx, cy)
			if ok and info and info.mapID and info.mapID ~= cont then zone = info.mapID end
		end
		zoneAt[key] = zone
	end
	if zone then
		local x, y = worldToMap(inst, north, west, zone)
		if x then return zone, x * 100, y * 100 end
	end
	return cont, cx * 100, cy * 100
end

local function sameName(a, b)
	if type(a) ~= "string" or type(b) ~= "string" then return false end
	return (a:lower():gsub("[^%a]", "")) == (b:lower():gsub("[^%a]", ""))
end

local function goalActive(g, p)
	if g.only and not ns.Guides.Matches(g.only, p) then return false end
	if g.lv ~= nil and not Lv.Test(g.lv) then return false end
	return true
end

local function put(g, m, x, y)
	g.map, g.x, g.y, g.f = m, x, y, nil
end

local placed = setmetatable({}, { __mode = "k" })
function Lv.PlaceSteps(def, steps)
	if type(steps) ~= "table" or placed[steps] then return end
	placed[steps] = true
	if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return end
	local p = C().GetPlayerInfo() or {}
	local count, home = {}, nil
	for _, st in ipairs(steps) do
		local m = st.ah and st.ap
		if m then
			count[m] = (count[m] or 0) + 1
			if not home or count[m] > count[home] then home = m end
		end
	end
	for _, st in ipairs(steps) do
		local goals = st.goals or {}
		local function pick(role)
			for _, g in ipairs(goals) do
				if g.ak == role and g.aw and goalActive(g, p) then return g end
			end
		end
		local e
		if st.ah then
			e = pick("e") or pick("s")
			if e and not sameName(st.al, e.aw[4]) then e = nil end
		else
			e = pick("o") or pick("e") or pick("s")
		end
		local pm, px, py
		if e then pm, px, py = Lv.WorldPoint(e.aw, st.ah and st.ap or home) end
		local npc = false
		for _, g in ipairs(goals) do
			if (g.ak == "s" or g.ak == "e" or g.an) and goalActive(g, p) then npc = true end
		end
		local at = st.atPoint
		for _, g in ipairs(goals) do
			if not g.via then
				local m, x, y
				if g.ak == "o" and g.aw and npc and (st.ah or pm) then
					m, x, y = Lv.WorldPoint(g.aw, pm or st.ap)
				end
				if m then
					put(g, m, x, y)
				elseif pm then
					if st.ah then
						if at and g.map == at.map and g.x == at.x and g.y == at.y then put(g, pm, px, py) end
					elseif g.map or g.ak then
						put(g, pm, px, py)
					end
				end
			end
		end
		if pm then st.atPoint = { map = pm, x = px, y = py } end
	end
end

do
	local G = ns.Guides
	local steps = G and G.Steps
	if steps then
		G.Steps = function(def)
			local list = steps(def)
			if type(list) == "table" and type(def) == "table" and Lv.Owns(def.id) and not placed[list] then
				local ok, err = pcall(Lv.PlaceSteps, def, list)
				if not ok then ns.Debug(("leveling points %s: %s"):format(tostring(def.id), tostring(err))) end
			end
			return list
		end
	end
end

---------------------------------------------------------------------------
-- Step numbers: the steps that apply to the character now
---------------------------------------------------------------------------
do
	local E = ns.Engine
	if E and E.StepNumberOf and E.StepTotalOf then
		local numberOf, totalOf = E.StepNumberOf, E.StepTotalOf
		local cache = setmetatable({}, { __mode = "k" })
		local function holds(step)
			for _, w in ipairs(step.when or {}) do
				if w.k == "lv" and not Lv.Test(w.e) then return false end
			end
			return true
		end
		local function counts(g)
			local now = GetTime and GetTime() or 0
			local c = cache[g]
			if c and c.t == now then return c end
			c = { t = now, before = {}, total = 0 }
			local p = C().GetPlayerInfo() or {}
			for s, step in ipairs(g.steps) do
				c.before[s] = c.total
				if ns.Guides.Matches(step.only, p) and holds(step) then c.total = c.total + 1 end
			end
			cache[g] = c
			return c
		end
		local function ours(g) return type(g) == "table" and Lv.Owns(g.id) and type(g.steps) == "table" end
		E.StepNumberOf = function(g, i)
			if not (ours(g) and type(i) == "number") then return numberOf(g, i) end
			local _, hidden = numberOf(g, i)
			local c = counts(g)
			return (c.before[i] or c.total) + 1, hidden
		end
		E.StepTotalOf = function(g)
			if not ours(g) then return totalOf(g) end
			return counts(g).total
		end
	end
end

---------------------------------------------------------------------------
-- Objective routing (as retail Core/Leveling.lua): the game's quest markers,
-- the nearest open objective spot of a step, and its auto points
---------------------------------------------------------------------------
local function onQuest(q) return C().IsOnQuest(q) end
local function turnedIn(q) return C().IsQuestCompleted(q) end

function Lv.QuestPOI(questID)
	local Q = C_QuestLog
	if not (Q and questID) then return nil end
	if Q.GetNextWaypoint then
		local ok, m, x, y = pcall(Q.GetNextWaypoint, questID)
		if ok and m and x and y and x > 0 and y > 0 then return m, x * 100, y * 100 end
	end
	local map = C().GetPlayerMapPosition and C().GetPlayerMapPosition()
	if map and Q.GetQuestsOnMap then
		local ok, list = pcall(Q.GetQuestsOnMap, map)
		if ok and type(list) == "table" then
			for _, q in ipairs(list) do
				if q.questID == questID and q.x and q.y and q.x > 0 then return map, q.x * 100, q.y * 100 end
			end
		end
	end
	return nil
end

function Lv.QuestStart(questID, mapID)
	local QL = C_QuestLine
	if not (QL and QL.GetQuestLineInfo and questID and mapID) then return nil end
	local ok, info = pcall(QL.GetQuestLineInfo, questID, mapID)
	if ok and type(info) == "table" and type(info.x) == "number" and type(info.y) == "number"
		and info.x > 0 and info.y > 0 and info.x < 1 and info.y < 1 then
		return mapID, info.x * 100, info.y * 100
	end
	return nil
end

function Lv.AutoPoint(g, step, isDone)
	local goals = step.goals or {}
	for _, kind in ipairs({ "turnin", "complete" }) do
		for gi, goal in ipairs(goals) do
			if goal.t == kind and goal.quest and onQuest(goal.quest) and not (isDone and isDone(gi)) then
				local m, x, y = Lv.QuestPOI(goal.quest)
				if m then return { map = m, x = x, y = y, label = goal.title, goal = gi } end
			end
		end
	end
	local here = C().GetPlayerMapPosition and C().GetPlayerMapPosition()
	local maps = { here, g and g.zone }
	for gi, goal in ipairs(goals) do
		if goal.t == "accept" and goal.quest and not onQuest(goal.quest) and not turnedIn(goal.quest) then
			for _, m in ipairs(maps) do
				local mm, x, y = Lv.QuestStart(goal.quest, m)
				if mm then return { map = mm, x = x, y = y, label = goal.title, goal = gi } end
			end
		end
	end
	return nil
end

Lv.VISIT_YARDS = 30
-- Another spot of the same objective takes over only when it is clearly nearer (40% and 40 yd),
-- the current one is more than LOCK yards away and the last change is HOLD seconds old.
Lv.SWITCH_SHARE, Lv.SWITCH_YARDS, Lv.LOCK_YARDS, Lv.HOLD = 0.6, 40, 60, 6

local STOP = {}
for w in ("speak talk with kill slay defeat recruit meet find collect gather free near then the and from into onto from around report return take use help hear reports investigate mark place destroy steal examine recover deal confront focus explore search apply listen witness enter close yank control approx area areas zone map nearby your their them this that these those also first further inside outside back left right north south east west optional"):gmatch("%a+") do STOP[w] = true end

local function stems(text, out)
	out = out or {}
	for w in tostring(text or ""):lower():gsub("'s%f[%A]", ""):gsub("'", ""):gmatch("%a+") do
		if #w >= 4 and not STOP[w] then out[w:sub(1, 5)] = true end
	end
	return out
end

local spotMemo = setmetatable({}, { __mode = "k" })
function Lv.NoteSpots(step)
	local memo = spotMemo[step]
	if memo then return memo end
	local list = {}
	local note = type(step) == "table" and type(step.note) == "string" and step.note or ""
	local map = type(step) == "table" and type(step.atPoint) == "table" and step.atPoint.map
	if map then
		local pos, last = 1, 1
		while true do
			local s, e, open, xs, ys, close = note:find("([%[%(])%s*(%d+%.?%d*)%s*,%s*(%d+%.?%d*)%s*([%]%)])", pos)
			if not s then break end
			pos = e + 1
			local ok = (open == "[" and close == "]") or (open == "(" and close == ")")
			local before = note:sub(1, s - 1)
			local after = note:sub(e + 1)
			if before:find("~%s*$") then ok = false end
			if after:find("^ %u") then ok = false end
			local seg = before:sub(last)
			local cut = 0
			for i = #seg, 1, -1 do
				local ch = seg:sub(i, i)
				if ch == "," or ch == ";" or ch == ":" or ch == "(" or ch == ")" or ch == "." then cut = i break end
			end
			local label = seg:sub(cut + 1):gsub("^%s*and%s+", ""):gsub("^%s*then%s+", "")
			local tag = after:match("^%s*%((%a[%a ]*)%)")
			local part = (label .. " " .. (tag or "")):lower()
			if part:find("optional") or seg:lower():find("optional") or after:match("^%s*optional") then ok = false end
			local x, y = tonumber(xs), tonumber(ys)
			if ok and x and y and x > 0 and x < 100 and y > 0 and y < 100 then
				local words = stems(label .. " " .. (tag or ""))
				label = label:gsub("^%s+", ""):gsub("%s+$", "")
				local prev = list[#list]
				if next(words) == nil and prev and label == "" then words, label = prev.words, prev.label end
				list[#list + 1] = { map = map, x = x, y = y, label = label, words = words }
			end
			last = e + 1
		end
	end
	spotMemo[step] = list
	return list
end

local questSpots
function Lv.QuestSpots(quest)
	if not questSpots then
		questSpots = {}
		for _, id in ipairs(order) do
			for _, st in ipairs(defs[id] and defs[id].steps or {}) do
				local q, n = nil, 0
				for _, goal in ipairs(st.goals or {}) do
					if goal.t == "complete" and goal.quest then q, n = goal.quest, n + 1 end
				end
				if n == 1 and not questSpots[q] and #Lv.NoteSpots(st) >= 2 then questSpots[q] = Lv.NoteSpots(st) end
			end
		end
	end
	return questSpots[quest]
end

local function stepQuests(step, goalDone)
	local out = {}
	for gi, goal in ipairs(step.goals or {}) do
		if goal.t == "complete" and goal.quest and onQuest(goal.quest) and not (goalDone and goalDone(gi)) then
			out[#out + 1] = { gi = gi, quest = goal.quest }
		end
	end
	return out
end

function Lv.SpotObjective(spot, quests)
	local bestQ, bestI, bestN, tie = nil, nil, 0, false
	for _, q in ipairs(quests) do
		for i, o in ipairs(q.objs or {}) do
			local w = stems(C().ObjectiveLabel(o.text))
			local n = 0
			for k in pairs(spot.words) do if w[k] then n = n + 1 end end
			if n > bestN then bestQ, bestI, bestN, tie = q, i, n, false
			elseif n > 0 and n == bestN then tie = true end
		end
	end
	if bestN == 0 or tie then return nil end
	return bestQ, bestI
end

local function visitedSet(quest, create)
	local st = ns.CharState and ns.CharState()
	if not st then return nil end
	if create and type(st.levelingVisited) ~= "table" then st.levelingVisited = {} end
	local all = st.levelingVisited
	if type(all) ~= "table" then return nil end
	if create and type(all[quest]) ~= "table" then all[quest] = {} end
	return all[quest]
end
local function spotKey(sp) return string.format("%.1f:%.1f", sp.x, sp.y) end

function Lv.ObjectiveSpots(step, goalDone)
	local quests = stepQuests(step, goalDone)
	if #quests == 0 then return nil end
	local spots = Lv.NoteSpots(step)
	if #spots < 2 and #quests == 1 then spots = Lv.QuestSpots(quests[1].quest) or spots end
	if #spots < 2 then return nil end
	local any = false
	for _, q in ipairs(quests) do
		q.objs = C().GetQuestObjectives(q.quest)
		if q.objs then any = true end
	end
	if not any then return nil end
	local out, uses = {}, {}
	for _, sp in ipairs(spots) do
		local q, oi = Lv.SpotObjective(sp, quests)
		if q then
			local k = q.quest .. ":" .. oi
			uses[k] = (uses[k] or 0) + 1
		end
		out[#out + 1] = { spot = sp, q = q, oi = oi }
	end
	local claimed = {}
	for _, r in ipairs(out) do
		if r.q then
			if r.q == quests[1] then claimed[r.oi] = true end
		end
	end
	local rows = {}
	for _, r in ipairs(out) do
		if r.q and uses[r.q.quest .. ":" .. r.oi] > 1 then
			local v = visitedSet(r.q.quest)
			rows[#rows + 1] = { spot = r.spot, quest = r.q.quest, gi = r.q.gi, obj = r.oi,
				done = r.q.objs[r.oi].finished or (v and v[spotKey(r.spot)] == true) }
		elseif r.q then
			local o = r.q.objs[r.oi]
			rows[#rows + 1] = { spot = r.spot, quest = r.q.quest, gi = r.q.gi, oi = r.oi, obj = r.oi, done = o.finished }
		elseif #quests == 1 then
			local q = quests[1]
			local open, any = false, false
			for i, o in ipairs(q.objs or {}) do
				if not claimed[i] then
					any = true
					if not o.finished then open = true end
				end
			end
			if any then
				local v = visitedSet(q.quest)
				rows[#rows + 1] = { spot = r.spot, quest = q.quest, gi = q.gi, done = not open or (v and v[spotKey(r.spot)] == true) }
			end
		end
	end
	if #rows == 0 then return nil end
	return rows, quests
end

local function yardsTo(sp, c, px, py)
	local sc, sx, sy = C().MapToWorld(sp.map, sp.x, sp.y)
	if not sc or sc ~= c then return nil end
	return ((sx - px) ^ 2 + (sy - py) ^ 2) ^ 0.5
end

Lv.objPick = setmetatable({}, { __mode = "k" })
Lv.objPickAt = setmetatable({}, { __mode = "k" })

-- The tracker's order: the step's quests as listed, each quest's objectives in the quest log's
-- order (spots matching no single objective last). Only that first open objective's spots count.
local function rowOrder(r)
	return (r.gi or 0) * 1000 + (r.obj or 999)
end

function Lv.PickSpot(step, rows)
	local lead
	for _, r in ipairs(rows) do
		if not r.done and (not lead or rowOrder(r) < lead) then lead = rowOrder(r) end
	end
	if not lead then return nil end
	local c, px, py = C().GetPlayerWorldPosition()
	local cur = Lv.objPick[step]
	local curRow, curD, best, bestD, first
	for _, r in ipairs(rows) do
		if not r.done and rowOrder(r) == lead then
			first = first or r
			local d = c and yardsTo(r.spot, c, px, py)
			if r.spot == cur then curRow, curD = r, d end
			if d and (not bestD or d < bestD) then best, bestD = r, d end
		end
	end
	local now = GetTime and GetTime() or 0
	local fighting = C().InCombat and C().InCombat()
	local held = now - (Lv.objPickAt[step] or -1e9) < Lv.HOLD
	local pick
	if curRow and (fighting or held or not best or not curD or curD <= Lv.LOCK_YARDS
		or not (bestD < curD * Lv.SWITCH_SHARE and bestD < curD - Lv.SWITCH_YARDS)) then
		pick = curRow
	else
		pick = best or first
	end
	local spot = pick and pick.spot or nil
	if spot ~= cur then Lv.objPickAt[step] = now end
	Lv.objPick[step] = spot
	return pick
end

function Lv.ObjectiveTarget(wp, step, s, goalDone)
	local rows = Lv.ObjectiveSpots(step, goalDone)
	if not rows then return nil end
	local r = Lv.PickSpot(step, rows)
	if r then
		local goal = step.goals[r.gi]
		return { map = r.spot.map, x = r.spot.x, y = r.spot.y, label = r.spot.label ~= "" and r.spot.label or (wp and wp.label),
			stepIndex = s, goalIndex = r.gi, kind = goal and goal.t, quest = r.quest, r = 10, point = true, objSpot = true }
	end
	local first = rows[1]
	local m, x, y = Lv.QuestPOI(first.quest)
	if m then
		return { map = m, x = x, y = y, label = wp and wp.label, stepIndex = s, goalIndex = first.gi,
			kind = "complete", quest = first.quest, r = 40, point = true, auto = true }
	end
	return nil
end

function Lv.Moved(step, goalDone)
	if not step then return false end
	local before = Lv.objPick[step]
	if before == nil then return false end
	local rows = Lv.ObjectiveSpots(step, goalDone)
	if not rows then return false end
	local r = Lv.PickSpot(step, rows)
	return (r and r.spot) ~= before
end

local counts = {}
function Lv.NoteProgress(step, goalDone)
	if not step then return false end
	local rows, quests = Lv.ObjectiveSpots(step, goalDone)
	if not rows then return false end
	local rose = {}
	for _, q in ipairs(quests) do
		local prev = counts[q.quest]
		local now = {}
		for i, o in ipairs(q.objs or {}) do
			now[i] = o.numFulfilled or 0
			if prev and prev[i] and now[i] > prev[i] then rose[q.quest] = true end
		end
		counts[q.quest] = now
	end
	local c, px, py = C().GetPlayerWorldPosition()
	if not c then return false end
	local hit, hitD
	for _, r in ipairs(rows) do
		if not r.oi and not r.done and rose[r.quest] then
			local d = yardsTo(r.spot, c, px, py)
			if d and d <= Lv.VISIT_YARDS and (not hitD or d < hitD) then hit, hitD = r, d end
		end
	end
	if not hit then return false end
	visitedSet(hit.quest, true)[spotKey(hit.spot)] = true
	return true
end

function Lv.ClearVisited(quest)
	local st = ns.CharState and ns.CharState()
	if st and type(st.levelingVisited) == "table" then st.levelingVisited[quest] = nil end
	counts[quest] = nil
end

function Lv.Route(wp, guide, step, s, goalDone)
	if not (guide and step) then return wp end
	local spotWp = (not wp or wp.stepIndex == s) and Lv.ObjectiveTarget(wp, step, s, goalDone)
	if spotWp then
		wp = spotWp
	elseif wp and wp.stepIndex == s then
		local goal = step.goals[wp.goalIndex]
		if goal and goal.t == "complete" and not goal.map and goal.quest then
			local m, x, y = Lv.QuestPOI(goal.quest)
			if m then
				wp = { map = m, x = x, y = y, label = wp.label, stepIndex = s, goalIndex = wp.goalIndex,
					kind = wp.kind, quest = goal.quest, r = 40, point = true, auto = true }
			end
		end
	elseif not wp then
		local p = Lv.AutoPoint(guide, step, goalDone)
		if p then
			local goal = step.goals[p.goal]
			wp = { map = p.map, x = p.x, y = p.y, label = p.label, stepIndex = s, goalIndex = p.goal,
				kind = goal and goal.t, quest = goal and goal.quest, r = 15, point = true, auto = true }
		end
	end
	return wp
end

local function onLog()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	if not (g and g.pack == Lv.PACK and g.steps) then return end
	local step = g.steps[E.GetStepIndex() or 0]
	if step and Lv.NoteProgress(step) and E.RequestUpdate then E.RequestUpdate() end
end
ns.RegisterEvent("QUEST_LOG_UPDATE", onLog)
ns.RegisterEvent("UNIT_QUEST_LOG_CHANGED", function(_, unit) if unit == "player" then onLog() end end)
ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = type(b) == "number" and b or a
	if type(q) == "number" then Lv.ClearVisited(q) end
end)


do
	local GAME = "F"
	local PUBKEYS = { [1] = "ea403c3f1451069bc5daf9becfc9f44d035c91219150a66573de15c2bdc6b388" }
	local TIERS = { public = 1, member = 2, tester = 3, admin = 4, owner = 5 }

	local Mod = { loaded = {}, hidden = {}, marks = {}, state = "none" }
	ns.Modules = Mod
	local Q = rawget(_G, "NolvusModuleQueue")
	if type(Q) ~= "table" then Q = {}; NolvusModuleQueue = Q end

	local function buildEd25519()
		local bit = bit or bit32
		local band, bor, bxor, bnot, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.bnot, bit.rshift, bit.lshift
		local floor = math.floor
		local byte, char, sub, concat = string.byte, string.char, string.sub, table.concat
		local M32 = 4294967296

		---------------------------------------------------------------------------
		-- SHA-512 (FIPS 180-4)
		---------------------------------------------------------------------------
		local K = {
			0x428a2f98, 0xd728ae22, 0x71374491, 0x23ef65cd,
			0xb5c0fbcf, 0xec4d3b2f, 0xe9b5dba5, 0x8189dbbc,
			0x3956c25b, 0xf348b538, 0x59f111f1, 0xb605d019,
			0x923f82a4, 0xaf194f9b, 0xab1c5ed5, 0xda6d8118,
			0xd807aa98, 0xa3030242, 0x12835b01, 0x45706fbe,
			0x243185be, 0x4ee4b28c, 0x550c7dc3, 0xd5ffb4e2,
			0x72be5d74, 0xf27b896f, 0x80deb1fe, 0x3b1696b1,
			0x9bdc06a7, 0x25c71235, 0xc19bf174, 0xcf692694,
			0xe49b69c1, 0x9ef14ad2, 0xefbe4786, 0x384f25e3,
			0x0fc19dc6, 0x8b8cd5b5, 0x240ca1cc, 0x77ac9c65,
			0x2de92c6f, 0x592b0275, 0x4a7484aa, 0x6ea6e483,
			0x5cb0a9dc, 0xbd41fbd4, 0x76f988da, 0x831153b5,
			0x983e5152, 0xee66dfab, 0xa831c66d, 0x2db43210,
			0xb00327c8, 0x98fb213f, 0xbf597fc7, 0xbeef0ee4,
			0xc6e00bf3, 0x3da88fc2, 0xd5a79147, 0x930aa725,
			0x06ca6351, 0xe003826f, 0x14292967, 0x0a0e6e70,
			0x27b70a85, 0x46d22ffc, 0x2e1b2138, 0x5c26c926,
			0x4d2c6dfc, 0x5ac42aed, 0x53380d13, 0x9d95b3df,
			0x650a7354, 0x8baf63de, 0x766a0abb, 0x3c77b2a8,
			0x81c2c92e, 0x47edaee6, 0x92722c85, 0x1482353b,
			0xa2bfe8a1, 0x4cf10364, 0xa81a664b, 0xbc423001,
			0xc24b8b70, 0xd0f89791, 0xc76c51a3, 0x0654be30,
			0xd192e819, 0xd6ef5218, 0xd6990624, 0x5565a910,
			0xf40e3585, 0x5771202a, 0x106aa070, 0x32bbd1b8,
			0x19a4c116, 0xb8d2d0c8, 0x1e376c08, 0x5141ab53,
			0x2748774c, 0xdf8eeb99, 0x34b0bcb5, 0xe19b48a8,
			0x391c0cb3, 0xc5c95a63, 0x4ed8aa4a, 0xe3418acb,
			0x5b9cca4f, 0x7763e373, 0x682e6ff3, 0xd6b2b8a3,
			0x748f82ee, 0x5defb2fc, 0x78a5636f, 0x43172f60,
			0x84c87814, 0xa1f0ab72, 0x8cc70208, 0x1a6439ec,
			0x90befffa, 0x23631e28, 0xa4506ceb, 0xde82bde9,
			0xbef9a3f7, 0xb2c67915, 0xc67178f2, 0xe372532b,
			0xca273ece, 0xea26619c, 0xd186b8c7, 0x21c0c207,
			0xeada7dd6, 0xcde0eb1e, 0xf57d4f7f, 0xee6ed178,
			0x06f067aa, 0x72176fba, 0x0a637dc5, 0xa2c898a6,
			0x113f9804, 0xbef90dae, 0x1b710b35, 0x131c471b,
			0x28db77f5, 0x23047d84, 0x32caab7b, 0x40c72493,
			0x3c9ebe0a, 0x15c9bebc, 0x431d67c4, 0x9c100d4c,
			0x4cc5d4be, 0xcb3e42b6, 0x597f299c, 0xfc657e2a,
			0x5fcb6fab, 0x3ad6faec, 0x6c44198c, 0x4a475817,
		}
		local H0 = { 0x6a09e667, 0xf3bcc908, 0xbb67ae85, 0x84caa73b, 0x3c6ef372, 0xfe94f82b, 0xa54ff53a, 0x5f1d36f1, 0x510e527f, 0xade682d1, 0x9b05688c, 0x2b3e6c1f, 0x1f83d9ab, 0xfb41bd6b, 0x5be0cd19, 0x137e2179 }

		local function u32(x) return x % M32 end

		local function sha512(msg)
			local len = #msg
			local pad = 128 - ((len + 17) % 128)
			if pad == 128 then pad = 0 end
			local bits = len * 8
			local tail = { "\128", string.rep("\0", pad), string.rep("\0", 8) }
			for i = 7, 0, -1 do tail[#tail + 1] = char(floor(bits / 2 ^ (i * 8)) % 256) end
			msg = msg .. concat(tail)
			local h = {}
			for i = 1, 16 do h[i] = H0[i] end
			local wh, wl = {}, {}
			for pos = 1, #msg, 128 do
				for i = 0, 15 do
					local a, b, c, d = byte(msg, pos + i * 8, pos + i * 8 + 3)
					local e, f, g, k = byte(msg, pos + i * 8 + 4, pos + i * 8 + 7)
					wh[i] = ((a * 256 + b) * 256 + c) * 256 + d
					wl[i] = ((e * 256 + f) * 256 + g) * 256 + k
				end
				for i = 16, 79 do
					local xh, xl = wh[i - 15], wl[i - 15]
					local s0h = bxor(bor(rshift(xh, 1), lshift(xl, 31)), bor(rshift(xh, 8), lshift(xl, 24)), rshift(xh, 7))
					local s0l = bxor(bor(rshift(xl, 1), lshift(xh, 31)), bor(rshift(xl, 8), lshift(xh, 24)), bor(rshift(xl, 7), lshift(xh, 25)))
					xh, xl = wh[i - 2], wl[i - 2]
					local s1h = bxor(bor(rshift(xh, 19), lshift(xl, 13)), bor(rshift(xl, 29), lshift(xh, 3)), rshift(xh, 6))
					local s1l = bxor(bor(rshift(xl, 19), lshift(xh, 13)), bor(rshift(xh, 29), lshift(xl, 3)), bor(rshift(xl, 6), lshift(xh, 26)))
					local lo = u32(wl[i - 16]) + u32(s0l) + u32(wl[i - 7]) + u32(s1l)
					local hi = u32(wh[i - 16]) + u32(s0h) + u32(wh[i - 7]) + u32(s1h) + floor(lo / M32)
					wh[i], wl[i] = hi % M32, lo % M32
				end
				local ah, al, bh, bl, ch, cl, dh, dl = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
				local eh, el, fh, fl, gh, gl, hh, hl = h[9], h[10], h[11], h[12], h[13], h[14], h[15], h[16]
				for i = 0, 79 do
					local S1h = bxor(bor(rshift(eh, 14), lshift(el, 18)), bor(rshift(eh, 18), lshift(el, 14)), bor(rshift(el, 9), lshift(eh, 23)))
					local S1l = bxor(bor(rshift(el, 14), lshift(eh, 18)), bor(rshift(el, 18), lshift(eh, 14)), bor(rshift(eh, 9), lshift(el, 23)))
					local chh = bxor(band(eh, fh), band(bnot(eh), gh))
					local chl = bxor(band(el, fl), band(bnot(el), gl))
					local t1l = u32(hl) + u32(S1l) + u32(chl) + K[i * 2 + 2] + wl[i]
					local t1h = u32(hh) + u32(S1h) + u32(chh) + K[i * 2 + 1] + wh[i] + floor(t1l / M32)
					t1l, t1h = t1l % M32, t1h % M32
					local S0h = bxor(bor(rshift(ah, 28), lshift(al, 4)), bor(rshift(al, 2), lshift(ah, 30)), bor(rshift(al, 7), lshift(ah, 25)))
					local S0l = bxor(bor(rshift(al, 28), lshift(ah, 4)), bor(rshift(ah, 2), lshift(al, 30)), bor(rshift(ah, 7), lshift(al, 25)))
					local mjh = bxor(band(ah, bh), band(ah, ch), band(bh, ch))
					local mjl = bxor(band(al, bl), band(al, cl), band(bl, cl))
					local t2l = u32(S0l) + u32(mjl)
					local t2h = u32(S0h) + u32(mjh) + floor(t2l / M32)
					t2l = t2l % M32
					hh, hl, gh, gl, fh, fl = gh, gl, fh, fl, eh, el
					local nel = u32(dl) + t1l
					eh, el = (u32(dh) + t1h + floor(nel / M32)) % M32, nel % M32
					dh, dl, ch, cl, bh, bl = ch, cl, bh, bl, ah, al
					local nal = t1l + t2l
					ah, al = (t1h + t2h + floor(nal / M32)) % M32, nal % M32
				end
				local v = { ah, al, bh, bl, ch, cl, dh, dl, eh, el, fh, fl, gh, gl, hh, hl }
				for i = 1, 16, 2 do
					local lo = h[i + 1] + u32(v[i + 1])
					h[i] = (h[i] + u32(v[i]) + floor(lo / M32)) % M32
					h[i + 1] = lo % M32
				end
			end
			local out = {}
			for i = 1, 16 do
				local x = h[i]
				out[i] = char(floor(x / 16777216) % 256, floor(x / 65536) % 256, floor(x / 256) % 256, x % 256)
			end
			return concat(out)
		end

		local function gf(v)
			local r = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
			if v then r[1] = v end
			return r
		end
		local function cpy(o, a) for i = 1, 16 do o[i] = a[i] end end

		local function car(o)
			for i = 1, 16 do
				local c = floor(o[i] / 65536)
				o[i] = o[i] - c * 65536
				if i < 16 then o[i + 1] = o[i + 1] + c else o[1] = o[1] + 38 * c end
			end
		end
		local function A(o, a, b) for i = 1, 16 do o[i] = a[i] + b[i] end end
		local function Z(o, a, b) for i = 1, 16 do o[i] = a[i] - b[i] end end

		local T = {}
		for i = 1, 31 do T[i] = 0 end
		local function M(o, a, b)
			local t = T
			for i = 1, 31 do t[i] = 0 end
			for i = 1, 16 do
				local ai = a[i]
				if ai ~= 0 then
					for j = 1, 16 do t[i + j - 1] = t[i + j - 1] + ai * b[j] end
				end
			end
			for i = 1, 15 do t[i] = t[i] + 38 * t[i + 16] end
			for i = 1, 16 do o[i] = t[i] end
			car(o); car(o)
		end
		local function S(o, a) M(o, a, a) end

		local function inv(o, x)
			local c = gf(); cpy(c, x)
			for a = 253, 0, -1 do
				S(c, c)
				if a ~= 2 and a ~= 4 then M(c, c, x) end
			end
			cpy(o, c)
		end
		local function pow2523(o, x)
			local c = gf(); cpy(c, x)
			for a = 250, 0, -1 do
				S(c, c)
				if a ~= 1 then M(c, c, x) end
			end
			cpy(o, c)
		end

		local P = { 0xffed, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff,
			0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0xffff, 0x7fff }
		local function pack(n)
			local t = gf(); cpy(t, n)
			car(t); car(t); car(t)
			for _ = 1, 2 do
				local m, borrow = {}, 0
				for i = 1, 16 do
					local d = t[i] - P[i] - borrow
					if d < 0 then d = d + 65536; borrow = 1 else borrow = 0 end
					m[i] = d
				end
				if borrow == 0 then t = m end
			end
			local out = {}
			for i = 1, 16 do out[i] = char(t[i] % 256, floor(t[i] / 256)) end
			return concat(out)
		end
		local function unpack(s)
			local o = gf()
			for i = 1, 16 do
				local lo, hi = byte(s, 2 * i - 1, 2 * i)
				o[i] = lo + 256 * hi
			end
			o[16] = o[16] % 32768
			return o
		end
		local function parity(a) return byte(pack(a), 1) % 2 end

		---------------------------------------------------------------------------
		-- Curve constants, derived at load instead of pasted
		---------------------------------------------------------------------------
		local gf0, gf1 = gf(0), gf(1)
		local D, D2, I = gf(), gf(), gf()
		do
			local t = gf(121666); inv(t, t)
			M(D, t, gf(121665)); Z(D, gf0, D)
			A(D2, D, D); car(D2)
			local r, two = gf(1), gf(2)
			for b = 252, 0, -1 do
				S(r, r)
				if b ~= 2 then M(r, r, two) end
			end
			cpy(I, r)
		end

		---------------------------------------------------------------------------
		-- Points in extended coordinates {X, Y, Z, T}
		---------------------------------------------------------------------------
		local ta, tb, tc, td, te, tf, tg, th, tt = gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf()
		local function padd(p, q)
			Z(ta, p[2], p[1]); Z(tt, q[2], q[1]); M(ta, ta, tt)
			A(tb, p[1], p[2]); A(tt, q[1], q[2]); M(tb, tb, tt)
			M(tc, p[4], q[4]); M(tc, tc, D2)
			M(td, p[3], q[3]); A(td, td, td)
			Z(te, tb, ta); Z(tf, td, tc); A(tg, td, tc); A(th, tb, ta)
			M(p[1], te, tf); M(p[2], th, tg); M(p[3], tg, tf); M(p[4], te, th)
		end
		local function pcopy(p)
			local r = { gf(), gf(), gf(), gf() }
			for k = 1, 4 do cpy(r[k], p[k]) end
			return r
		end
		local function encode(p)
			local zi, tx, ty = gf(), gf(), gf()
			inv(zi, p[3]); M(tx, p[1], zi); M(ty, p[2], zi)
			local s = pack(ty)
			local last = byte(s, 32) + 128 * parity(tx)
			return sub(s, 1, 31) .. char(last)
		end
		local function decode(s)
			if #s ~= 32 then return nil end
			local y = unpack(s)
			local sign = floor(byte(s, 32) / 128)
			if pack(y) ~= sub(s, 1, 31) .. char(byte(s, 32) % 128) then return nil end
			local num, den, den2, den4, den6, t, chk, x = gf(), gf(), gf(), gf(), gf(), gf(), gf(), gf()
			S(num, y); M(den, num, D); Z(num, num, gf1); A(den, gf1, den)
			S(den2, den); S(den4, den2); M(den6, den4, den2); M(t, den6, num); M(t, t, den)
			pow2523(t, t); M(t, t, num); M(t, t, den); M(t, t, den); M(x, t, den)
			S(chk, x); M(chk, chk, den)
			if pack(chk) ~= pack(num) then M(x, x, I) end
			S(chk, x); M(chk, chk, den)
			if pack(chk) ~= pack(num) then return nil end
			local xp = pack(x)
			if xp == pack(gf0) and sign == 1 then return nil end
			if parity(x) ~= sign then Z(x, gf0, x) end
			local tt2 = gf(); M(tt2, x, y)
			return { x, y, gf(1), tt2 }
		end

		local function hexbytes(h) return (h:gsub("%x%x", function(c) return char(tonumber(c, 16)) end)) end
		local BASE = decode(hexbytes("5866666666666666666666666666666666666666666666666666666666666666"))

		---------------------------------------------------------------------------
		-- Scalars mod L = 2^252 + 27742317777372353535851937790883648493
		---------------------------------------------------------------------------
		local L = { 0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
			0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10 }
		local function modL(h)
			local x = {}
			for i = 0, 63 do x[i] = byte(h, i + 1) end
			for i = 63, 32, -1 do
				local carry, j = 0, i - 32
				while j < i - 12 do
					x[j] = x[j] + carry - 16 * x[i] * L[j - (i - 32) + 1]
					carry = floor((x[j] + 128) / 256)
					x[j] = x[j] - carry * 256
					j = j + 1
				end
				x[j] = x[j] + carry
				x[i] = 0
			end
			local carry = 0
			for j = 0, 31 do
				x[j] = x[j] + carry - floor(x[31] / 16) * L[j + 1]
				carry = floor(x[j] / 256)
				x[j] = x[j] % 256
			end
			for j = 0, 31 do x[j] = x[j] - carry * L[j + 1] end
			local r = {}
			for i = 0, 31 do
				x[i + 1] = (x[i + 1] or 0) + floor(x[i] / 256)
				r[i] = x[i] % 256
			end
			return r
		end
		local function lessThanL(s)
			for i = 32, 1, -1 do
				local a, b = byte(s, i), L[i]
				if a < b then return true elseif a > b then return false end
			end
			return false
		end

		local function verify(sig, msg, pub, tick)
			if type(sig) ~= "string" or type(pub) ~= "string" or #sig ~= 64 or #pub ~= 32 then return false end
			local Rs, Ss = sub(sig, 1, 32), sub(sig, 33, 64)
			if not lessThanL(Ss) then return false end
			local Ap = decode(pub)
			if not Ap or not decode(Rs) then return false end
			if tick then tick() end
			local h = modL(sha512(Rs .. pub .. msg))
			Z(Ap[1], gf0, Ap[1]); Z(Ap[4], gf0, Ap[4])
			local BA = pcopy(BASE); padd(BA, Ap)
			local Q = { gf(0), gf(1), gf(1), gf(0) }
			for i = 255, 0, -1 do
				padd(Q, Q)
				local bi = floor(i / 8)
				local sb = floor(byte(Ss, bi + 1) / 2 ^ (i % 8)) % 2
				local hb = floor(h[bi] / 2 ^ (i % 8)) % 2
				if sb == 1 and hb == 1 then padd(Q, BA)
				elseif sb == 1 then padd(Q, BASE)
				elseif hb == 1 then padd(Q, Ap) end
				if tick and i % 16 == 0 then tick() end
			end
			return encode(Q) == Rs
		end

		return { Verify = verify, SHA512 = sha512 }
	end

	local char, tonumber, type, pairs, ipairs, pcall, tostring = string.char, tonumber, type, pairs, ipairs, pcall, tostring
	local function hexbytes(h) return (h:gsub("%x%x", function(c) return char(tonumber(c, 16)) end)) end
	local function norm(s) return (tostring(s or ""):lower():gsub("%s", "")) end

	local function parse(p)
		local f = {}
		for line in p:gmatch("[^\n]+") do
			local k, v = line:match("^([%w_]+)=(.*)$")
			if k and f[k] == nil then f[k] = v end
		end
		return f
	end

	local function now()
		local t = GetServerTime and GetServerTime()
		if type(t) ~= "number" or t <= 0 then t = time() end
		return t
	end

	local function me()
		local name = UnitName and UnitName("player")
		local realm = GetRealmName and GetRealmName()
		if type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return nil end
		return norm(name .. "-" .. (realm or ""))
	end

	local Ed
	function Mod.Check(lic)
		if type(lic) ~= "table" or type(lic.p) ~= "string" or type(lic.s) ~= "string" then return nil, "none" end
		local p, s = lic.p, lic.s:lower()
		if #p > 8192 or not s:match("^" .. ("%x"):rep(128) .. "$") then return nil, "bad" end
		local f = parse(p)
		local pub = PUBKEYS[tonumber(f.kid or "")]
		if f.v ~= "1" or not pub then return nil, "bad" end
		Ed = Ed or buildEd25519()
		local ok, good = pcall(Ed.Verify, hexbytes(s), "NVL1\n" .. p, hexbytes(pub))
		if not (ok and good) then return nil, "bad" end
		if f.game ~= GAME then return nil, "game" end
		f.rank = TIERS[f.tier or ""] or 0
		local mods, chars = {}, {}
		for id in (f.mods or ""):gmatch("[^,%s]+") do mods[id] = true end
		for c in (f.chars or ""):gmatch("[^,]+") do chars[norm(c)] = true end
		f.modSet, f.charSet = mods, chars
		return f
	end

	local license
	local function status(f)
		local t, iat, exp, grace = now(), tonumber(f.iat), tonumber(f.exp), tonumber(f.grace) or 0
		if not (iat and exp) then return "bad" end
		if t + 86400 < iat then return "bad" end
		if t <= exp then return "ok" end
		if t <= exp + grace then return "grace" end
		return "expired"
	end

	local function pick()
		local db = ns.DB and ns.DB()
		local cands, seen = {}, {}
		for i = 1, 2 do
			local lic = i == 1 and db and db.license or nil
			if i == 2 then lic = Q.license end
			if type(lic) == "table" and type(lic.p) == "string" and type(lic.s) == "string" and not seen[lic.p .. lic.s] then
				seen[lic.p .. lic.s] = true
				local f, why = Mod.Check(lic)
				if f then
					f.status = status(f)
					f.source = lic
					cands[#cands + 1] = f
				else
					Mod.lastRefusal = why
				end
			end
		end
		local best
		for _, f in ipairs(cands) do
			local live = f.status == "ok" or f.status == "grace"
			local bestLive = best and (best.status == "ok" or best.status == "grace")
			if not best or (live and not bestLive) or (live == bestLive and (tonumber(f.iat) or 0) > (tonumber(best.iat) or 0)) then best = f end
		end
		if best and db and db.license ~= best.source then
			db.license = { p = best.source.p, s = best.source.s }
		end
		Q.license = nil
		license = best
		Mod.state = best and best.status or (Mod.lastRefusal or "none")
		if best and best.wm and best.wm ~= "" then Mod.marks.license = best.wm end
	end

	local function charOk(f)
		if f.charSet["*"] then return true end
		local who = me()
		if not who then return true end
		return f.charSet[who] == true
	end

	local function accessTier()
		local A = ns.Access
		if not (A and A.IsUnlocked and A.IsUnlocked()) then return nil end
		return (A.Tier and A.Tier()) or "tester"
	end

	function Mod.Allowed(e)
		if type(e) ~= "table" or type(e.m) ~= "string" then return false end
		if e.free and not e.own then return true end
		local tier = accessTier()
		if tier then
			if e.own and tier ~= "owner" then return false end
			return true
		end
		local f = license
		if not f or not (f.status == "ok" or f.status == "grace") or not charOk(f) then return false end
		if not (f.modSet["*"] or f.modSet[e.m]) then return false end
		if e.own and f.tier ~= "owner" then return false end
		return true
	end

	local ready = false
	local stores = {}
	local held = {}

	local function report(err)
		if ns.Debug then ns.Debug("module: " .. tostring(err)) end
		local h = geterrorhandler and geterrorhandler()
		if h then pcall(h, err) end
	end

	local function runEntry(e)
		local id = type(e) == "table" and e.m or "?"
		local run = type(e) == "table" and e.run
		if type(run) ~= "function" then return end
		if not Mod.Allowed(e) then
			Mod.hidden[id] = (Mod.hidden[id] or 0) + (tonumber(e.n) or 0)
			held[#held + 1] = e
			return
		end
		e.run = nil
		local ok, err
		if e.kind == "store" then
			local T = {}
			ok, err = pcall(run, T)
			if ok then stores[#stores + 1] = T end
		else
			ok, err = pcall(run)
		end
		if not ok then report(id .. ": " .. tostring(err)) end
		Mod.loaded[id] = (Mod.loaded[id] or 0) + (tonumber(e.n) or 0)
		if type(e.wm) == "string" and e.wm ~= "" then Mod.marks[id] = e.wm end
	end

	local function mergeStores()
		if #stores == 0 then return end
		local D = rawget(_G, "NolvusGuideData")
		if type(D) ~= "table" or type(D.guides) ~= "table" then stores = {}; return end
		local ids, from = {}, {}
		for _, T in ipairs(stores) do
			for id, rec in pairs(T) do
				if from[id] == nil then ids[#ids + 1] = id end
				from[id] = rec
			end
		end
		stores = {}
		table.sort(ids)
		local G = D.guides
		for i = 1, #ids do G[ids[i]] = from[ids[i]] end
		local n = 0
		for _ in pairs(G) do n = n + 1 end
		D.count = n
	end

	local function note()
		local db = ns.DB and ns.DB()
		if type(db) ~= "table" then return end
		local loaded, hidden = {}, {}
		for id in pairs(Mod.loaded) do loaded[#loaded + 1] = id end
		for id in pairs(Mod.hidden) do hidden[#hidden + 1] = id end
		table.sort(loaded); table.sort(hidden)
		db.moduleStatus = {
			at = now(), license = Mod.state, tier = license and license.tier or nil,
			exp = license and tonumber(license.exp) or nil, acct = license and license.acct or nil,
			loaded = table.concat(loaded, ","), hidden = table.concat(hidden, ","),
		}
	end

	function Q.drain()
		if not ready then return end
		while Q[1] ~= nil do
			local e = table.remove(Q, 1)
			runEntry(e)
		end
		mergeStores()
		note()
	end

	function Mod.Retry()
		if not ready or #held == 0 then return end
		local again = held
		held, Mod.hidden = {}, {}
		for i = 1, #again do runEntry(again[i]) end
		mergeStores()
		note()
	end

	function Mod.Loaded(id) return (Mod.loaded[id] or 0) > 0 end
	function Mod.Marks() return Mod.marks end
	function Mod.License() return license end

	ns.OnInit(function()
		ready = true
		local ok, err = pcall(pick)
		if not ok then report("license: " .. tostring(err)); license = nil; Mod.state = "error" end
		Q.drain()
	end)

	ns.OnLogin(function()
		if ns.Access and ns.Access.Evaluate then ns.Access.Evaluate() end
		Mod.Retry()
		if next(Mod.hidden) == nil then return end
		local L = ns.L or {}
		local msg
		if Mod.state == "expired" then
			msg = "Your Nolvus guide license has expired. Open the Nolvus launcher to refresh it."
		elseif Mod.state == "grace" then
			msg = "Your Nolvus guide license needs a refresh soon. Open the Nolvus launcher."
		else
			msg = "Levels 21+ are locked. Get a code at https://nolvusaddons.vercel.app, then type /nolvus unlock CODE."
		end
		if msg and ns.Print then ns.Print(L[msg] or msg) end
	end)
end
