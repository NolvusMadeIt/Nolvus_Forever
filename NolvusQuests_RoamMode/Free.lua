













































local ns = NolvusQuests

local Lookup, L = ns.Lookup, ns.L
local Free = ns.Free

local type, pairs, ipairs, tonumber, tostring = type, pairs, ipairs, tonumber, tostring
local format, floor, min, max, sort, concat = string.format, math.floor, math.min, math.max, table.sort, table.concat

local KIND, ID = "free", "log"
local GID = Free.GUIDE


local Order = ns.FreeOrder
local RUN = Order.RUN
local FAR_SECONDS = 300
local LOW_CHANCE = 20
local HARD_ABOVE = 3
local HINT_ABOVE = 3
local HUB_YARDS = 150
local HINT_SLICE = 300
local PLAN_DELAY = 0.3

local function Codex() return ns.Codex end
local function Engine() return ns.Engine end






local saved = Free.State


local function pick()
	return Free.Pick()
end








local held = {}
local logRead = false
local function heldQuests()
	local K = ns.Compat
	for _, q in ipairs(K.GetLogQuests()) do held[q] = true end
	local out = {}
	for q in pairs(held) do
		if K.IsOnQuest(q) then out[#out + 1] = q else held[q] = nil end
	end
	sort(out)
	return out
end




local function goalName(g)
	return g.target or g.itemName or g.objName or g.npcName
end
local function lineOf(g, lines)
	if not lines then return nil end
	local name = goalName(g)
	if type(name) == "string" and name ~= "" then
		local hit, label = nil, ns.Compat.ObjectiveLabel
		for i, line in ipairs(lines) do
			local l = label(line.text)
			if l ~= "" and (l == name or l:find(name, 1, true)) then
				if hit then
					hit = nil
					break
				end
				hit = i
			end
		end
		if hit then return lines[hit] end
	end
	return g.oi and lines[g.oi] or nil
end

local WORK = { kill = true, collect = true, interact = true, talk = true, use = true, complete = true }



local function goalOpen(g, ready, lines)
	if g.t == "turnin" then return ready end
	if not WORK[g.t] or ready then return false end
	local line = lineOf(g, lines)
	if line then return not line.finished end
	return true
end





local function located(p)
	return type(p) == "table" and type(p.map) == "number" and type(p.x) == "number" and type(p.y) == "number"
end


local function places(g, out)
	if located(g) then out[#out + 1] = g end
	for _, s in ipairs(g.spots or {}) do
		if not s.alt and s.x and s.y then out[#out + 1] = { map = g.map, x = s.x, y = s.y, f = g.f } end
	end
	return out
end

local CROSS = ns.TRAVEL_CROSS_CONTINENT or 3600





local worldAt = {}
local function world(p)
	local w = worldAt[p]
	if w == nil then
		local c, x, y = ns.Compat.MapToWorld(p.map, p.x, p.y, p.f)
		w = c and { c, x, y } or false
		worldAt[p] = w
	end
	return w
end
local function direct(a, b)
	local wa, wb = world(a), world(b)
	if not (wa and wb) then return nil end
	if wa[1] ~= wb[1] then return CROSS end
	local dx, dy = wb[2] - wa[2], wb[3] - wa[3]
	return (dx * dx + dy * dy) ^ 0.5 / RUN
end




local function walk(from, to)
	local nav = ns.Nav
	if nav and nav.EstimateTravel then
		local ok, s = pcall(nav.EstimateTravel, from, to, true)
		if ok and type(s) == "number" then return s end
	end
	return direct(from, to)
end





local function percent(n)
	return format("%.3g%%", n)
end



local function dropChance(id)
	local C = Codex()
	local item = C.Item(id)
	local best, group
	for _, src in ipairs(item and item.sources or {}) do
		local rec
		if src.type == "drop" and src.npc then
			rec = C.Npc(src.npc)
		elseif src.type == "object" and src.object then
			rec = C.Object(src.object)
		end
		if rec and type(src.chance) == "number" and rec.spawns and #rec.spawns > 0 then
			if src.type == "drop" and (rec.elite or rec.boss) then
				group = max(group or 0, src.chance)
			else
				best = max(best or 0, src.chance)
			end
		end
	end
	return best or group
end

local function questXP(rec, qlvl, level)
	if not (rec and type(rec.xp) == "number" and rec.xp > 0) then return nil end
	local share = ns.Levels and ns.Levels.Share
	return floor(rec.xp * (share and share(level, qlvl) or 1) + 0.5)
end





local function questRow(q, from, p, details)
	local C, K = Codex(), ns.Compat
	local rec = C and C.Quest(q)
	local title = K.GetQuestTitle(q) or (rec and rec.title) or ("#" .. q)
	local ready = K.IsQuestReadyForTurnIn(q) and true or false
	local lines = not ready and K.GetQuestObjectives(q) or nil
	local qlvl = K.GetQuestLevel(q) or (rec and rec.level)
	local row = { quest = q, title = title, ready = ready, qlvl = qlvl, effort = Order.Effort(lines, ready, p.level) }
	row.xp = questXP(rec, qlvl, p.level)
	row.hard = (qlvl and qlvl >= p.level + HARD_ABOVE) and true or false
	for _, line in ipairs(lines or {}) do
		if line.finished or (line.numFulfilled or 0) > 0 then row.started = true end
	end
	local goals = {}
	local built = rec and Lookup.QuestStep(rec, from, { direct = true })
	for _, g in ipairs(built and built.goals or {}) do
		if g.t ~= "accept" and g.t ~= "note" then
			g.title = title
			goals[#goals + 1] = g
		end
	end
	local hasEnd = false
	for _, g in ipairs(goals) do
		if g.t == "turnin" then hasEnd = true end
		if g.group and not ready then row.hard = true end
		if details and g.t == "collect" and g.item then
			local chance = dropChance(g.item)
			if chance and chance > 0 and chance < LOW_CHANCE then
				local text = format(L["Low drop rate: %s"], percent(chance))
				g.note = g.note and (g.note .. " " .. text) or text
			end
		end
		if details and g.t == "turnin" and row.xp then g.rewards = { xp = row.xp } end
	end
	if not hasEnd then


		goals[#goals + 1] = { t = "complete", quest = q, title = title }
	end
	row.step = { title = title, goals = goals, note = built and built.note or nil }




	if from then
		local best, bestD, open, mobs = nil, nil, {}, {}
		for _, g in ipairs(goals) do
			if goalOpen(g, ready, lines) then
				for _, pt in ipairs(places(g, {})) do
					open[#open + 1] = pt
					local d = direct(from, pt)
					if d and (not bestD or d < bestD) then best, bestD = pt, d end
				end
				if g.t == "kill" and g.npc then mobs["n" .. g.npc] = true end
				if g.t == "collect" and g.fromKind == "npc" then
					if g.fromId then mobs["n" .. g.fromId] = true end
					if g.fromAlsoId then mobs["n" .. g.fromAlsoId] = true end
				end
				if g.t == "turnin" then
					row.ender = (g.npc and "n" .. g.npc) or (g.object and "o" .. g.object) or nil
					row.enderName = g.npcName or g.objName
				end
			end
		end
		row.open, row.mobs = open, mobs
		if best then row.place, row.travel = best, walk(from, best) or bestD end
	end
	return row
end






local WHY = {
	pinned = function() return L["pinned"] end,
	stop = function(n) return format(L["%d hand-ins at one stop"], n) end,
	ready = function() return L["ready to hand in"] end,
	shared = function(n) return format(L["%d of your quests here"], n) end,
	way = function() return L["hand-in on the way"] end,
	started = function() return L["started"] end,
	nearest = function() return L["nearest"] end,
	xp = function() return L["most XP for the trip"] end,
	held = function() return L["kept while you walk"] end,
}



local function reasonList(rows, i, rule, pin)
	local rest = {}
	for k = i, #rows do rest[#rest + 1] = rows[k] end
	local out = {}
	for _, e in ipairs(Order.Why(rest, rule, pin)) do out[#out + 1] = { key = e.key, text = WHY[e.key](e.n) } end
	return out
end


local function reasons(rows, i, rule, pin)
	local parts = {}
	for _, e in ipairs(reasonList(rows, i, rule, pin)) do parts[#parts + 1] = e.text end
	if #parts == 0 then return nil end
	return concat(parts, " \194\183 ")
end

local function whyText(rows, rule, pin)
	local r = reasons(rows, 1, rule, pin)
	return r and format(L["Why %s first: %s"], rows[1].title, r) or nil
end

function Free.Reasons(rows, i)
	if not (rows and rows[i]) then return nil end
	return reasons(rows, i, pick(), saved().pin)
end

function Free.ReasonList(rows, i)
	if not (rows and rows[i]) then return {} end
	return reasonList(rows, i, pick(), saved().pin)
end









local hint = { level = nil, busy = false, zones = nil }

local function greyLevel(level)
	local Q = ns.QuestDB
	return Q and Q.GreyLevel and Q.GreyLevel(level) or 0
end

local function prereqsDone(q)
	local K = ns.Compat
	for _, id in ipairs(q.pre or {}) do
		if not K.IsQuestCompleted(id) then return false end
	end
	local any = q.preAny or {}
	if #any == 0 then return true end
	for _, id in ipairs(any) do
		if K.IsQuestCompleted(id) then return true end
	end
	return false
end



local function giverOf(q, p)
	local C = Codex()
	for _, id in ipairs(q.start and q.start.npc or {}) do
		local npc = C.Npc(id)
		if npc and npc.spawns and #npc.spawns > 0 and Lookup.SideOK(npc.faction, p) then
			local at = npc.spawns[1]
			for _, s in ipairs(npc.spawns) do
				if s.map == q.zone then
					at = s
					break
				end
			end
			if located(at) then return { npc = id, name = npc.name, map = at.map, x = at.x, y = at.y, f = at.f == "e" and "e" or nil } end
		end
	end
	return nil
end

local function takeable(q, p, grey)
	if type(q) ~= "table" or not q.level then return false end
	if q.level <= grey or q.level > p.level + HINT_ABOVE then return false end
	if Lookup.QuestBlock(q, p) then return false end
	local K = ns.Compat
	if K.IsOnQuest(q.id) then return false end
	return prereqsDone(q)
end


local function scanHints()
	local C = Codex()
	local p = Lookup.PlayerInfo()
	if hint.busy or hint.level == p.level or not (C and C.IsLoaded()) then return end
	hint.busy = true
	local ids = {}
	C.Each("quest", function(id) ids[#ids + 1] = id end)
	local grey, zones, k = greyLevel(p.level), {}, 1
	local function slice()
		local stop = min(#ids, k + HINT_SLICE - 1)
		for i = k, stop do
			local q = C.Quest(ids[i])
			if takeable(q, p, grey) then
				local giver = giverOf(q, p)
				if giver then
					local z = zones[giver.map]
					if not z then
						z = { map = giver.map, n = 0, givers = {} }
						zones[giver.map] = z
					end
					z.n = z.n + 1
					z.givers[#z.givers + 1] = giver
				end
			end
		end
		k = stop + 1
		if k <= #ids then return ns.After(0, slice) end
		hint.zones, hint.level, hint.busy = zones, p.level, false
		Free.Plan(true)
	end

	ns.After(0, slice)
end



local function hubOf(z)
	local best, bestN
	for _, a in ipairs(z.givers) do
		local n = 0
		for _, b in ipairs(z.givers) do
			local d = direct(a, b)
			if d and d * RUN <= HUB_YARDS then n = n + 1 end
		end
		if not bestN or n > bestN then best, bestN = a, n end
	end
	return best, bestN
end






local HINT_MINUTES = 5
local function hintStep(from)
	local zones = hint.zones
	if not zones then return nil end
	local list, near = {}, false
	for _, z in pairs(zones) do
		local hub, here = hubOf(z)
		if hub then
			local d = from and direct(from, hub)
			if d and d * RUN <= HUB_YARDS then return nil end
			local e = { z = z, hub = hub, here = here, d = d or CROSS }
			e.score = z.n / (1 + min(e.d, CROSS) / 60 / HINT_MINUTES)
			if e.d < CROSS then near = true end
			list[#list + 1] = e
		end
	end
	sort(list, function(a, b)
		if (a.d < CROSS) ~= (b.d < CROSS) then return a.d < CROSS end
		if a.score ~= b.score then return a.score > b.score end
		return a.z.map < b.z.map
	end)
	local best = list[1]
	if not best or (near and best.d >= CROSS) then return nil end
	local z, hub, here, n = best.z, best.hub, best.here, best.z.n
	local note
	if n == 1 then
		note = format(L["1 quest for your level: %s gives it."], hub.name)
	elseif here == n then
		note = format(L["%d quests for your level, all here."], n)
	else
		note = format(L["%d quests for your level, %d of them here."], n, here)
	end
	return {
		title = L["Quests for your level"],
		note = note,
		goals = { { t = "goto", map = hub.map, x = hub.x, y = hub.y, f = hub.f, text = hub.name, r = 30 } },
		hint = z.map,
	}
end





local lastFirst, lastWhy
local lastRows, lastInfo

function Free.Steps(from)
	from = from or ns.PlayerPoint()
	worldAt = {}
	local f, p = saved(), Lookup.PlayerInfo()
	local details = ns.Get("free.details") and true or false
	local rows = {}
	for _, q in ipairs(heldQuests()) do
		if not f.out[q] then rows[#rows + 1] = questRow(q, from, p, details) end
	end
	local rule = pick()
	rows = Order.Sort(rows, rule, f.pin, lastFirst, direct)
	local steps, info = {}, { rows = rows, why = whyText(rows, rule, f.pin) }
	local first = rows[1]
	local far = not (first and first.place and first.travel and first.travel <= FAR_SECONDS)
	if far and ns.Get("free.hints") then
		local h = hintStep(from)
		if h then
			steps[1] = h
			info.hint = h.hint
		elseif not hint.zones or hint.level ~= p.level then
			scanHints()
		end
	end
	for i, r in ipairs(rows) do
		if rule == "xp" and r.rate and r.rate > 0 then
			local text = format(L["About %s XP a minute"], ns.Thousands(floor(r.rate + 0.5)))
			r.step.note = r.step.note and (text .. ". " .. r.step.note) or text
		end

		if i == 1 then
			local because = reasons(rows, 1, rule, f.pin)
			r.step.chosen = because and format(L["Why first: %s"], because) or nil
		end
		steps[#steps + 1] = r.step
	end
	if #steps == 0 then
		steps[1] = { title = L["Free mode"], goals = { { t = "note", text = L["Pick up quests and Free mode leads you to them."] } } }
	end
	info.first = first and first.quest or nil
	return steps, info
end




local function fieldsOf(t, depth)
	local out = {}
	for k, v in pairs(t) do
		local tv = type(v)
		if tv == "table" then
			if depth < 5 then out[#out + 1] = tostring(k) .. "{" .. fieldsOf(v, depth + 1) .. "}" end
		elseif tv ~= "function" then
			out[#out + 1] = tostring(k) .. "=" .. tostring(v)
		end
	end
	sort(out)
	return concat(out, ";")
end



local builtAs = setmetatable({}, { __mode = "k" })


function Free.Build()
	local C = Codex()
	if not (C and C.Load()) then return nil, "missing" end
	local steps, info = Free.Steps()
	lastFirst, lastWhy = info.first, info.why
	lastRows, lastInfo = info.rows, info
	local def = { title = L["Free mode"], steps = steps, category = "Lookup" }
	builtAs[def] = fieldsOf(steps, 1)
	return def
end



function Free.Why()
	return lastWhy
end

local function tabIndex()
	local E = Engine()
	if not (E and E.GetTabs) then return nil end
	local tabs, active = E.GetTabs()
	for i, t in ipairs(tabs) do
		if t.guideId == GID then return i, active, tabs end
	end
	return nil, active, tabs
end

function Free.IsOn()
	return tabIndex() ~= nil
end



local function signature()
	local K, f = ns.Compat, saved()
	local parts = { pick(), tostring(f.pin), tostring(ns.Compat.GetPlayerLevel and K.GetPlayerLevel() or ""),
		tostring((ns.PlayerPoint() or {}).map), ns.Get("free.hints") and "h" or "", ns.Get("free.details") and "d" or "", tostring(hint.level) }
	for _, q in ipairs(heldQuests()) do
		local s = q .. (f.out[q] and "o" or "")
		if K.IsQuestReadyForTurnIn(q) then
			s = s .. "r"
		else
			for _, line in ipairs(K.GetQuestObjectives(q) or {}) do s = s .. (line.finished and "1" or "0") end
		end
		parts[#parts + 1] = s
	end
	return concat(parts, ",")
end




local PREVIEW_SECONDS = 10
local preview
function Free.Route()
	if lastRows and Free.IsOn() then return lastRows, lastInfo end
	local C = Codex()
	if not (C and C.Load()) then return {}, {} end
	local sig, now = signature(), GetTime()
	if preview and preview.sig == sig and now - preview.at < PREVIEW_SECONDS then return preview.rows, preview.info end
	local _, info = Free.Steps()
	preview = { sig = sig, at = now, rows = info.rows, info = info }
	return info.rows, info
end






local HANDIN_SECONDS = 6
function Free.HandinTrip()
	local C = Codex()
	if not (C and C.IsLoaded()) then return nil end
	local from, p, K = ns.PlayerPoint(), Lookup.PlayerInfo(), ns.Compat
	if not from then return nil end
	local stops, at = {}, {}
	for _, q in ipairs(heldQuests()) do
		if K.IsQuestReadyForTurnIn(q) then
			local r = questRow(q, from, p, false)
			if r.place then
				local key = r.ender or (tostring(r.place.map) .. ":" .. tostring(r.place.x) .. ":" .. tostring(r.place.y))
				local s = at[key]
				if not s then
					s = { place = r.place, n = 0 }
					at[key] = s
					stops[#stops + 1] = s
				end
				s.n = s.n + 1
			end
		end
	end
	if #stops == 0 then return nil end
	local total, here, left = 0, from, {}
	for i, s in ipairs(stops) do left[i] = s end
	while #left > 0 do
		local bi, bd
		for i, s in ipairs(left) do
			local d = direct(here, s.place) or CROSS
			if not bd or d < bd then bi, bd = i, d end
		end
		local s = table.remove(left, bi)
		total = total + bd + HANDIN_SECONDS * s.n
		here = s.place
	end
	return total, #stops
end

local planned






local function rebuild()
	local E = Engine()
	if not tabIndex() then return false end
	local def = Lookup.BuildGuide(KIND, ID)
	if not def then return false end
	local held = ns.Guides.Get(GID)
	if held and builtAs[held] ~= nil and builtAs[held] == builtAs[def] then
		planned = signature()
		return true
	end
	local ok = ns.RegisterGuide(def)
	if not ok then return false end
	planned = signature()
	return E.ReloadTab(GID) ~= nil
end


function Free.Plan(force)
	if not Free.IsOn() then return end
	local C = Codex()
	if not (C and C.IsLoaded()) then return end
	if not force and planned == signature() then return end
	rebuild()
end



local function forget()
	if not logRead then return end
	local f, K = saved(), ns.Compat
	if f.pin and not K.IsOnQuest(f.pin) then f.pin = nil end
	for q in pairs(f.out) do
		if not K.IsOnQuest(q) then f.out[q] = nil end
	end
end

local pending = false
local function later()
	if pending then return end
	pending = true
	ns.After(PLAN_DELAY, function()
		pending = false
		forget()
		Free.Plan()
	end)
end



local open = false
ns.On("TABS_CHANGED", function(list)
	open = false
	for _, t in ipairs(type(list) == "table" and list or {}) do
		if t.guideId == GID then open = true end
	end
end)

local function changed()
	if open then later() end
end
ns.RegisterEvent("QUEST_LOG_UPDATE", function()
	logRead = true
	changed()
end)
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP" }) do
	ns.RegisterEvent(event, changed)
end

ns.On("SETTING_CHANGED", function(path)
	if open and type(path) == "string" and (path == "" or path:find("^free")) then Free.Plan(true) end
end)









local function chime(on)
	local kit = SOUNDKIT or {}
	pcall(ns.PlaySound, on and (kit.IG_QUEST_LOG_OPEN or 844) or (kit.IG_QUEST_LOG_CLOSE or 845), "SFX")
end

function Free.Start()
	local E, C = Engine(), Codex()
	if not (E and E.OpenTab and ns.IsLoggedIn()) then return nil, "login" end
	if not C then return nil, "missing" end
	local i = tabIndex()
	if i then
		E.SelectTab(i)
		return true
	end
	local loaded, reason = C.Load()
	if not loaded then return nil, reason end
	lastFirst, lastWhy, lastRows, lastInfo, preview = nil, nil, nil, nil, nil
	local ok, err = Lookup.Guide(KIND, ID)
	if not ok then return nil, err end
	planned = signature()
	chime(true)
	ns.Fire("FREE_MODE", true)
	return true
end





local function returnTab()
	local i, _, tabs = tabIndex()
	if not tabs then return nil end
	local from = saved().from
	for k, t in ipairs(tabs) do
		if k ~= i and t.guideId == from and Free.IsBackTarget(t.guideId) then return t.title, k end
	end
	for k, t in ipairs(tabs) do
		if k ~= i and Free.IsBackTarget(t.guideId) then return t.title, k end
	end
	return nil
end

function Free.ReturnTitle()
	return (returnTab())
end

function Free.Stop()
	local E = Engine()
	local i = tabIndex()
	if not (E and i) then return end
	local _, k = returnTab()
	if k then
		E.SelectTab(k)
		i = tabIndex()
	end
	E.CloseTab(i, true)
	planned, lastFirst, lastWhy, lastRows, lastInfo = nil, nil, nil, nil, nil
	chime(false)
	ns.Fire("FREE_MODE", false)
end

function Free.Toggle()
	local i, active = tabIndex()
	if i and i == active then return Free.Stop() end
	local ok, why = Free.Start()
	if not ok then Free.Say(why) end
end

function Free.Pinned()
	return saved().pin
end



local function changed()
	Free.Plan(true)
	ns.Fire("FREE_CHANGED")
end

function Free.Pin(q, on)
	local f = saved()
	if on then
		f.pin = q
		f.out[q] = nil
	elseif f.pin == q then
		f.pin = nil
	end
	changed()
end

function Free.LeaveOut(q, on)
	local f = saved()
	f.out[q] = on and true or nil
	if on and f.pin == q then f.pin = nil end
	changed()
end

function Free.LeftOut()
	local out = {}
	for q in pairs(saved().out) do out[#out + 1] = q end
	sort(out)
	return out
end

function Free.BringBack()
	saved().out = {}
	changed()
end









local groupOf = {}
local function takesGroup(q, rec)
	local known = groupOf[q]
	if known ~= nil then return known end
	if not rec then return false end
	local C, code = Codex(), Lookup.PlayerInfo().code
	local group = false
	for _, o in ipairs(rec.objectives or {}) do
		local npc = o.type == "kill" and C.Npc(o.id) or nil
		if npc and (npc.elite or npc.boss or npc.instance) and not npc.faction then group = true end
		local mark = o.elites and code and o.elites[code]
		if mark and mark.rank then group = true end
	end
	groupOf[q] = group
	return group
end






function Free.Quests()
	local f, K, C = saved(), ns.Compat, Codex()
	if C and not C.IsLoaded() then C.Load() end
	local known = C and C.IsLoaded()
	local rows = {}
	for _, q in ipairs(heldQuests()) do
		local rec = known and C.Quest(q) or nil
		local ready = K.IsQuestReadyForTurnIn(q) and true or false
		rows[#rows + 1] = {
			quest = q,
			title = K.GetQuestTitle(q) or (rec and rec.title) or ("#" .. q),
			level = K.GetQuestLevel(q) or (rec and rec.level),
			zone = rec and rec.zone or nil,
			zoneName = rec and rec.zone and K.MapName(rec.zone) or nil,
			ready = ready,
			group = not ready and takesGroup(q, rec),
			out = f.out[q] and true or false,
			pinned = f.pin == q,
		}
	end
	sort(rows, function(a, b)
		if a.out ~= b.out then return not a.out end
		local za, zb = a.zoneName or "", b.zoneName or ""
		if za ~= zb then return za < zb end
		if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
		if a.title ~= b.title then return a.title < b.title end
		return a.quest < b.quest
	end)
	return rows
end



function Free.Zones()
	local by, list = {}, {}
	for _, r in ipairs(Free.Quests()) do
		if r.zone and r.zoneName and not r.out then
			local z = by[r.zone]
			if not z then
				z = { zone = r.zone, name = r.zoneName, quests = {} }
				by[r.zone] = z
				list[#list + 1] = z
			end
			z.quests[#z.quests + 1] = r.quest
		end
	end
	sort(list, function(a, b)
		if #a.quests ~= #b.quests then return #a.quests > #b.quests end
		return a.name < b.name
	end)
	return list
end

local function leaveOutAll(list)
	local f = saved()
	for _, q in ipairs(list) do
		f.out[q] = true
		if f.pin == q then f.pin = nil end
	end
	changed()
end


function Free.LeaveOutZone(zone)
	local list = {}
	for _, z in ipairs(Free.Zones()) do
		if z.zone == zone then list = z.quests end
	end
	leaveOutAll(list)
end


function Free.LeaveOutGroup()
	local list = {}
	for _, r in ipairs(Free.Quests()) do
		if r.group and not r.out then list[#list + 1] = r.quest end
	end
	leaveOutAll(list)
end








function Free.MenuItems()
	if not Free.IsOn() then
		return { { text = L["Turn on Free mode"], icon = "icon-freemode", tip = L["Your own quests, planned for you: pick up what you like, Nolvus orders them and the arrow leads."],
			onClick = function() Free.Toggle() end } }
	end
	local items = {}
	items[1] = { text = L["Free mode page"], icon = "icon-freemode", tip = L["Your quests in Free mode's order, which quest first and the quests left out."],
		onClick = function() if ns.UI.ShowFreeMode then ns.UI.ShowFreeMode("quests") end end }
	local back = Free.ReturnTitle()
	items[2] = { text = L["Turn off Free mode"], icon = "close", onClick = Free.Stop,
		tip = back and format(L["Takes you back to %s"], back) or L["Leaves you with no guide open: pick one under Guides."] }
	local rule = Free.Pick()
	local ORDER_ROW = { balanced = L["Order: balanced"], near = L["Order: nearest first"], xp = L["Order: most XP a minute first"] }
	for _, r in ipairs(Free.ORDERS) do
		items[#items + 1] = { text = ORDER_ROW[r], icon = "sliders", checked = r == rule, tip = Free.PickRule(r), onClick = function() Free.SetPick(r) end }
	end
	local out = Free.LeftOut()
	if #out > 0 then
		items[#items + 1] = { text = format(L["Bring back left-out quests (%d)"], #out), icon = "reset", onClick = Free.BringBack }
	end
	return items
end



function Free.RowItems(q)
	if not q then return nil end
	local E = Engine()
	local g = E and E.GetGuide and E.GetGuide()
	if not (g and g.id == GID) then return nil end
	local pinned = saved().pin == q
	return {
		{ text = pinned and L["Unpin"] or L["Pin to the top"], icon = "flag", tip = L["Free mode takes this quest first, whatever the order."],
			onClick = function() Free.Pin(q, not pinned) end },
		{ text = L["Leave out of Free mode"], icon = "close", tip = L["Free mode stops listing this quest. The menu's Bring back left-out quests lists it again."],
			onClick = function() Free.LeaveOut(q, true) end },
	}
end

function Free.Command(arg)
	arg = type(arg) == "string" and arg:lower():match("^%s*(%S*)") or ""
	if arg == "off" or arg == "back" then return Free.Stop() end
	if arg == "balanced" then return Free.SetPick("balanced") end
	if arg == "nearest" or arg == "near" then return Free.SetPick("near") end
	if arg == "xp" then return Free.SetPick("xp") end
	if arg == "on" then
		local ok, why = Free.Start()
		if not ok then Free.Say(why) end
		return
	end
	Free.Toggle()
end
