




















local ADDON, ns = (...), NolvusQuests
local Q = ns.QuestDB
local F = Q.F
local Each = Q.Each
local client = Q._client

local pairs, type, tostring = pairs, type, tostring

local THROTTLE = 0.25


local TURNIN_BRIDGE = 10

local LAYER_OBJECTIVES = "quests.objectives"
local LAYER_TURNIN = "quests.turnin"
local LAYER_AVAILABLE = "quests.available"
Q.LAYERS = { objectives = LAYER_OBJECTIVES, turnin = LAYER_TURNIN, available = LAYER_AVAILABLE }

local KIND_KILL, KIND_ITEM, KIND_OBJECT, KIND_EVENT, KIND_TALK = 1, 2, 3, 4, 5





local STYLE = {
	kill = { icon = "map:kill", color = "danger", size = 16, mini = 14, priority = 2, area = true, rank = 5 },
	skull = { icon = "map:kill", color = "danger", size = 16, mini = 14, priority = 2, area = true, rank = 5 },
	loot = { icon = "map:loot", color = "item", size = 16, mini = 14, priority = 2, area = true, rank = 4 },
	collect = { icon = "map:loot", color = "item", size = 16, mini = 14, priority = 2, area = true, rank = 2 },
	gear = { icon = "map:use", color = "item", size = 16, mini = 14, priority = 2, area = true, rank = 2 },
	vendor = { icon = "map:vendor", color = "item", size = 16, mini = 14, priority = 2, rank = 1 },
	interact = { icon = "map:use", color = "place", size = 16, mini = 14, priority = 2, area = true, rank = 3 },
	event = { icon = "map:explore", color = "place", size = 16, mini = 14, priority = 2 },
	turnin = { icon = "map:quest-turnin", color = "quest", size = 18, mini = 16, priority = 3 },
	available = { icon = "map:quest-available", color = "quest", size = 16, mini = 14, priority = 1 },
}




local FOCUS_SCALE, FOCUS_PRIORITY, DIM_ALPHA = 1.3, 3, 0.6
Q.STYLE, Q.FOCUS_SCALE, Q.DIM_ALPHA = STYLE, FOCUS_SCALE, DIM_ALPHA


local FALLBACK_COLORS = {
	danger = { 0.96, 0.45, 0.45, 1 }, item = { 0.78, 0.68, 1, 1 }, place = { 0.96, 0.68, 0.52, 1 },
	quest = { 1, 0.84, 0.45, 1 }, textDim = { 0.765, 0.793, 0.868, 1 }, success = { 0.42, 0.85, 0.6, 1 }, text = { 0.969, 0.973, 0.992, 1 },
	accent = { 0.902, 0.729, 0.4, 1 }, white = { 1, 1, 1, 1 },
}

local colors = {}
local dimmed = {}
local function color(name)
	local c = colors[name]
	if c then return c end
	local r, g, b, a
	local Theme = ns.Theme
	if Theme and Theme.Color then r, g, b, a = Theme.Color(name) end
	if not r then
		local fb = FALLBACK_COLORS[name] or FALLBACK_COLORS.text
		r, g, b, a = fb[1], fb[2], fb[3], fb[4]
	end
	a = a or 1
	c = { r, g, b, a, r = r, g = g, b = b, a = a }
	colors[name] = c
	return c
end
Q.Color = color

local function dimColor(name)
	local d = dimmed[name]
	if d then return d end
	local c = color(name)
	local a = c.a * DIM_ALPHA
	d = { c.r, c.g, c.b, a, r = c.r, g = c.g, b = c.b, a = a }
	dimmed[name] = d
	return d
end





local running = false
local entries = {}
local logIDs = {}
local generation = 0
local ctx = {}
local candidates = nil
local available = {}
local availableCount = 0
local completed = {}
local haveCompletedSet = false



local turnedIn = {}
local dirtyLog, dirtyAvailable, dirtyPublish = false, false, false
local pending = false






local index = { npc = {}, talk = {}, item = {}, object = {}, objectName = {}, finish = {} }
Q._index = index


local markers = { [LAYER_OBJECTIVES] = {}, [LAYER_TURNIN] = {}, [LAYER_AVAILABLE] = {} }
local flat = { [LAYER_OBJECTIVES] = {}, [LAYER_TURNIN] = {}, [LAYER_AVAILABLE] = {} }

local stats = { scans = 0, changes = 0, rebuilds = 0, availableScans = 0, availableChecks = 0, publishes = 0 }
Q.stats = stats








local function entityName(kind, id)
	local N = ns.Names
	if kind == KIND_KILL or kind == KIND_TALK then
		local r = Q.NpcRecord(id)
		return r and ((N and N.Npc(id)) or r[1])
	elseif kind == KIND_ITEM then
		local r = Q.ItemRecord(id)
		return r and ((N and N.Item(id)) or r[1])
	elseif kind == KIND_OBJECT then
		local r = Q.ObjectRecord(id)
		return r and ((N and N.Object(id)) or r[1])
	end
end

local function newEntry(q)
	local r = Q.QuestRecord(q)
	local e = { q = q, rec = r, objs = {}, ready = nil, seen = 0 }
	local obj = r and r[F.OBJ]
	if obj then
		for i = 1, #obj, 3 do
			local kind, id = obj[i], obj[i + 1]
			e.objs[#e.objs + 1] = {
				q = q, entry = e, kind = kind, id = id, count = obj[i + 2],
				name = entityName(kind, id), cur = 0, max = obj[i + 2] or 1, done = false, ci = nil,
			}
		end
	end
	return e
end

local find, sort = string.find, table.sort






local lineLabel = ns.Compat.ObjectiveLabel



local function nameGroups(objs)
	local groups, byName = {}, {}
	for i = 1, #objs do
		local o = objs[i]
		if o.name then
			local g = byName[o.name]
			if not g then
				g = { name = o.name, first = i }
				byName[o.name] = g
				groups[#groups + 1] = g
			end
			g[#g + 1] = o
		end
	end
	sort(groups, function(a, b)
		local la, lb = #a.name, #b.name
		if la ~= lb then return la > lb end
		return a.first < b.first
	end)
	return groups
end




local function claim(g, client, n, used, fits)
	for pass = 1, 2 do
		for j = 1, #g do
			local o = g[j]
			if not o.ci then
				for k = 1, n do
					if not used[k] and fits(k) and (pass == 2 or client[k].numRequired == o.count) then
						o.ci, used[k] = k, true
						break
					end
				end
			end
		end
	end
end











local function matchLines(objs, client, n)
	local labels, used, settled = {}, {}, true
	for k = 1, n do
		local text = client[k].text
		local label = type(text) == "string" and lineLabel(text) or ""
		if label ~= "" then
			labels[k] = label
		else
			settled = false
		end
	end
	for i = 1, #objs do objs[i].ci = nil end
	local groups = nameGroups(objs)
	for j = 1, #groups do
		local name = groups[j].name
		claim(groups[j], client, n, used, function(k) return labels[k] == name end)
	end
	for j = 1, #groups do
		local name = groups[j].name
		claim(groups[j], client, n, used, function(k)
			return labels[k] ~= nil and find(client[k].text, name, 1, true) ~= nil
		end)
	end
	for i = 1, #objs do
		local o = objs[i]
		if not o.ci and o.name then
			for j = 1, #objs do
				local p = objs[j]
				if p.ci and p.name == o.name then
					o.ci = p.ci
					break
				end
			end
		end
	end
	for i = 1, #objs do
		local o = objs[i]
		if not o.ci and i <= n and not used[i] then o.ci, used[i] = i, true end
	end
	local left, free = {}, {}
	for i = 1, #objs do
		if not objs[i].ci then left[#left + 1] = objs[i] end
	end
	for k = 1, n do
		if not used[k] then free[#free + 1] = k end
	end
	if #left == #free then
		for j = 1, #left do left[j].ci = free[j] end
	end
	return settled
end






local function readProgress(e)
	local shape, progress = false, false
	local title = ns.Compat.GetQuestTitle(e.q) or (e.rec and e.rec[F.TITLE]) or ("Quest " .. e.q)
	if title ~= e.title then
		e.title = title
		shape = true
	end
	local ready = ns.Compat.IsQuestReadyForTurnIn(e.q) and true or false
	if ready ~= e.ready then
		e.ready = ready
		shape = true
	end
	local objs = e.objs
	if #objs == 0 then return shape, progress end
	local client = ns.Compat.GetQuestObjectives(e.q)
	local n = client and #client or 0
	if e.lines ~= n then e.lines = matchLines(objs, client, n) and n or nil end
	for i = 1, #objs do
		local o = objs[i]
		local ci = o.ci
		local cur, max, done
		if ci then
			local c = client[ci]
			cur, max, done = c.numFulfilled or 0, c.numRequired or o.max, c.finished and true or false
		else
			cur, max, done = 0, o.max, ready
		end
		if ready then done = true end
		if done ~= o.done then
			o.done = done
			shape = true
		end
		if cur ~= o.cur or max ~= o.max then
			o.cur, o.max = cur, max
			progress = true
		end
	end
	return shape, progress
end




local hidden = {}



local function visit(q)
	local e = entries[q]
	local added = false
	if not e then
		e = newEntry(q)
		entries[q] = e
		added = true
		dirtyAvailable = true
	end
	e.seen = generation
	local shape, progress = readProgress(e)
	return shape or added, progress
end



local function scanLog()
	stats.scans = stats.scans + 1
	generation = generation + 1
	local shape, progress = false, false
	client.LogQuestIDs(logIDs)
	for i = 1, #logIDs do
		local s, p = visit(logIDs[i])
		shape, progress = shape or s, progress or p
	end
	for q in pairs(hidden) do
		local e = entries[q]
		if not (e and e.seen == generation) and ns.Compat.IsOnQuest(q) then
			local s, p = visit(q)
			shape, progress = shape or s, progress or p
		end
		hidden[q] = nil
	end
	for q, e in pairs(entries) do
		if e.seen ~= generation then
			if ns.Compat.IsOnQuest(q) then
				e.seen = generation
				local s, p = readProgress(e)
				shape, progress = shape or s, progress or p
			else
				entries[q] = nil
				shape = true
				dirtyAvailable = true
			end
		end
	end
	return shape, progress
end

local function sweepLog()
	for _, q in ipairs(Q.QuestIds()) do
		if ns.Compat.IsOnQuest(q) then hidden[q] = true end
	end
end








local function push(t, id, o)
	local list = t[id]
	if not list then
		t[id] = { o }
		return
	end
	for i = 1, #list do
		if list[i] == o then return end
	end
	list[#list + 1] = o
end

local function rebuildIndex()
	for _, t in pairs(index) do
		for k in pairs(t) do t[k] = nil end
	end
	for _, e in pairs(entries) do

		if e.rec then
			for _, ref in Each(e.rec[F.FINISH]) do
				if ref > 0 then push(index.finish, ref, e) end
			end
		end
		for i = 1, #e.objs do
			local o = e.objs[i]
			if o.kind == KIND_KILL then
				push(index.npc, o.id, o)
			elseif o.kind == KIND_TALK then
				push(index.talk, o.id, o)
			elseif o.kind == KIND_OBJECT then
				push(index.object, o.id, o)
				if o.name then push(index.objectName, o.name, o) end
			elseif o.kind == KIND_ITEM then
				push(index.item, o.id, o)
				local r = Q.ItemRecord(o.id)
				if r then
					local nd = r[2] or 0
					for k = 1, nd do push(index.npc, r[1 + 2 * k], o) end
					local j = 3 + 2 * nd
					for k = 1, (r[j] or 0) do
						local obj = r[j + 2 * k - 1]
						push(index.object, obj, o)


						local name = Q.EntityName(-obj)
						if name then push(index.objectName, name, o) end
					end
				end
			end
		end
	end
end


function Q.ObjectivesForNpc(id) return id and index.npc[id] or nil end

function Q.ObjectivesForTalk(id) return id and index.talk[id] or nil end
function Q.ObjectivesForItem(id) return id and index.item[id] or nil end
function Q.ObjectivesForObject(id) return id and index.object[id] or nil end
function Q.ObjectivesForObjectName(name) return name and index.objectName[name] or nil end


function Q.ProgressText(o)
	if o.kind == KIND_EVENT or (o.max or 0) <= 1 then
		return o.done and ns.L["Done"] or ns.L["Not done"]
	end
	return (o.cur or 0) .. "/" .. (o.max or 0)
end








local function clickQuest(pin)
	local first
	for i = 1, #(pin.refs or {}) do
		local q = pin.refs[i]
		q = type(q) == "table" and q.q or q
		if type(q) == "number" then
			if ns.Free and ns.Free.Pinned() == q then return q, true end
			first = first or q
		end
	end
	return first, false
end



function Q.PinnedQuest(pin)
	if not (ns.Free and ns.Free.IsOn and ns.Free.IsOn() and ns.Free.Pin) then return nil end
	local q, pinned = clickQuest(pin)
	if not q then return nil end
	return pinned
end




function Q.PinClick(pin, button, owner)
	if button ~= "LeftButton" or IsShiftKeyDown() or IsAltKeyDown() or IsControlKeyDown() then return end
	local P = ns.Pins
	if owner and not (P and P.WorldPinOf and P.WorldPinOf(owner)) then return end
	local q, pinned = clickQuest(pin)
	if q and Q.PinnedQuest(pin) ~= nil then ns.Free.Pin(q, not pinned) end
end

local function addTooltipLines(tt, pin)
	local head = pin.header
	if head then tt:AddLine(head, 1, 1, 1) end
	local qc, dim = color("quest"), color("textDim")
	local refs = pin.refs
	for i = 1, #refs do
		local ref = refs[i]
		if pin.kind == "turnin" then
			tt:AddLine(ns.L["Turn in"] .. ": " .. (ns.Quoted(ref.title) or ""), qc.r, qc.g, qc.b)
		elseif pin.kind == "available" then
			local r = Q.QuestRecord(ref)
			local lvl = r and r[F.LEVEL]
			local title = (r and Q.GetQuestTitle(ref) or tostring(ref)) .. ((lvl and lvl > 0) and (" (" .. lvl .. ")") or "")
			tt:AddLine(title, qc.r, qc.g, qc.b)
		else
			local e = ref.entry
			tt:AddLine(e.title or ("Quest " .. e.q), qc.r, qc.g, qc.b)
			local what = ref.name and (ref.name .. ": ") or ""
			tt:AddLine("  " .. what .. Q.ProgressText(ref), dim.r, dim.g, dim.b)
		end
	end

	local free = pin.kind ~= "available" and Q.PinnedQuest(pin)
	if free ~= nil then
		tt:AddLine(free and ns.L["Click to unpin it from Free mode"] or ns.L["Click to make it Free mode's first quest"], dim.r, dim.g, dim.b)
	end
end






local pools = { [LAYER_OBJECTIVES] = {}, [LAYER_TURNIN] = {}, [LAYER_AVAILABLE] = {} }
local poolGen = 0

local function prune(layer)
	local pool = pools[layer]
	for key, pin in pairs(pool) do
		if pin.gen ~= poolGen then pool[key] = nil end
	end
end





local function newPin(layer, key, kind, style, map, f, x, y, header, byKey, radius)
	local s = STYLE[style]
	local area = s.area and radius or nil
	local pin = byKey[key]
	if pin then
		if (s.rank or 0) > (STYLE[pin.style].rank or 0) then pin.style, pin.icon = style, s.icon end
		if area and area > (pin.radius or 0) then pin.radius = area end
		return pin
	end
	local pool = pools[layer]
	pin = pool[key]
	if pin then
		local refs = pin.refs
		for i = #refs, 1, -1 do refs[i] = nil end
		pin.kind, pin.header, pin.style, pin.icon, pin.radius = kind, header, style, s.icon, area
	else
		pin = {
			map = map, x = x, y = y, f = f,
			icon = s.icon, size = s.size, color = color(s.color), priority = s.priority,
			kind = kind, header = header, refs = {}, layer = layer, style = style, radius = area, key = key,
		}
		local C = ns.Compat
		if C and C.MapToWorld then pin.c, pin.wx, pin.wy = C.MapToWorld(map, x, y, f) end
		pin.tooltip = function(tt) addTooltipLines(tt, pin) end
		if layer ~= LAYER_AVAILABLE then pin.onClick = function(button, owner) Q.PinClick(pin, button, owner) end end
		pool[key] = pin
	end
	pin.gen = poolGen
	byKey[key] = pin
	local byMap = markers[layer]
	local list = byMap[map]
	if not list then
		list = {}
		byMap[map] = list
	end
	list[#list + 1] = pin
	return pin
end

local function addRef(pin, ref)
	local refs = pin.refs
	for i = 1, #refs do
		if refs[i] == ref then return end
	end
	refs[#refs + 1] = ref
end


local spawnCtx = {}
local function onSpawn(c, _, map, f, x, y, r, ci)
	local key = c.prefix .. map .. ":" .. ci
	local pin = newPin(c.layer, key, c.kind, c.style, map, f, x, y, c.header, c.byKey, r)
	addRef(pin, c.ref)
end

local function spawnPins(layer, kind, style, entity, ref, byKey)
	local c = spawnCtx
	c.layer, c.kind, c.style, c.ref, c.byKey = layer, kind, style, ref, byKey
	c.prefix = layer .. ":" .. entity .. ":"
	c.header = Q.EntityName(entity)
	Q.EachSpawn(entity, onSpawn, c)
end





local guideQuests, nextGuideQuests = {}, {}
local guideRunning = false


local function readGuide()
	local set = nextGuideQuests
	for k in pairs(set) do set[k] = nil end
	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	local i = guide and E.GetStepIndex()
	local step = i and type(guide.steps) == "table" and guide.steps[i]
	local runningNow = type(step) == "table"
	if runningNow and type(step.goals) == "table" then
		for g = 1, #step.goals do
			local q = step.goals[g].quest
			if type(q) == "number" then set[q] = true end
		end
	end
	local changed = runningNow ~= guideRunning
	if not changed then
		for q in pairs(set) do
			if not guideQuests[q] then changed = true break end
		end
		for q in pairs(guideQuests) do
			if not set[q] then changed = true break end
		end
	end
	guideRunning = runningNow
	guideQuests, nextGuideQuests = set, guideQuests
	return changed
end

function Q.IsGuideQuest(q) return guideQuests[q] == true end

local function refQuest(ref)
	if type(ref) == "number" then return ref end
	return ref.q
end



local function focusWith(pin, highlight, dim)
	if not (guideRunning and highlight) then return nil end
	local refs = pin.refs
	for i = 1, #refs do
		if guideQuests[refQuest(refs[i])] then return "focus" end
	end
	if dim then return "dim" end
	return nil
end

local function focusOf(pin)
	return focusWith(pin, ns.Get("qol.guideHighlight"), ns.Get("qol.guideDim"))
end
Q.FocusOf = focusOf


local function stylePin(pin, highlight, dim, sizeK)
	local s = STYLE[pin.style]
	local focus = focusWith(pin, highlight, dim)
	local k = (focus == "focus" and FOCUS_SCALE or 1) * sizeK
	pin.focus = focus
	pin.icon = s.icon
	pin.size, pin.minimapSize = s.size * k, s.mini * k
	pin.priority = s.priority + (focus == "focus" and FOCUS_PRIORITY or 0)
	pin.ring = focus == "focus" and color("accent") or nil
	pin.glow = focus == "focus" and pin.style == "turnin" or nil
	pin.color = focus == "dim" and dimColor(s.color) or color(s.color)
end


local function clearMarkers(layer)
	local byMap = markers[layer]
	for k in pairs(byMap) do byMap[k] = nil end
end

local function objectivePins(e, byKey)
	local r = e.rec
	if not r then return end
	if e.ready then
		for _, ref in Each(r[F.FINISH]) do spawnPins(LAYER_TURNIN, "turnin", "turnin", ref, e, byKey) end
		return
	end
	local ev = r[F.EVENTS]
	for i = 1, #e.objs do
		local o = e.objs[i]
		if not o.done then
			if o.kind == KIND_KILL then
				spawnPins(LAYER_OBJECTIVES, "objective", "skull", o.id, o, byKey)
			elseif o.kind == KIND_OBJECT then
				spawnPins(LAYER_OBJECTIVES, "objective", "gear", -o.id, o, byKey)
			elseif o.kind == KIND_ITEM then
				local ir = Q.ItemRecord(o.id)
				if ir then
					local nd = ir[2] or 0
					for k = 1, nd do spawnPins(LAYER_OBJECTIVES, "objective", "loot", ir[1 + 2 * k], o, byKey) end
					local j = 3 + 2 * nd
					local no = ir[j] or 0
					for k = 1, no do spawnPins(LAYER_OBJECTIVES, "objective", "gear", -ir[j + 2 * k - 1], o, byKey) end
					for k = j + 2 * no + 1, #ir do spawnPins(LAYER_OBJECTIVES, "objective", "vendor", ir[k], o, byKey) end
				end
			elseif o.kind == KIND_EVENT and ev and o.id and o.id > 0 then
				local k = (o.id - 1) * 4
				local map = ev[k + 1]
				local pin = newPin(LAYER_OBJECTIVES, "event:" .. e.q .. ":" .. o.id, "objective", "event", map,
					ev[k + 2] == 0 and "e" or nil, ev[k + 3], ev[k + 4], e.title, byKey)
				addRef(pin, o)
			end
		end
	end
end































local GROUP_MIN, GROUP_WORK = 3, 250000
local SPOT_MODES = { groups = true, icons = true, areas = true }
Q.GROUP_MIN = GROUP_MIN


local spotRegions = {}
local grouped = {}
local regioned = {}

local groupingOf = setmetatable({}, { __mode = "k" })
local regionPool = {}
local regionGen = 0
local regionsDirty = true

local function spotMode()
	local m = ns.Get("qol.objectiveSpots")
	return SPOT_MODES[m] and m or "groups"
end

local function clearRegions()
	for i = #spotRegions, 1, -1 do spotRegions[i] = nil end
	for p in pairs(grouped) do grouped[p] = nil end
	for p in pairs(regioned) do regioned[p] = nil end
end


local hasRef, heads, named = {}, {}, {}




local function addRegion(cr, members)
	local rg, n = cr.rg, #members
	local g = regionPool[cr.sig]
	if not g then
		g = { refs = {} }
		g.area = { c = rg.c, wx = rg.wx, wy = rg.wy, hull = rg.hull, areaOnly = true, refs = g.refs }
		g.area.onClick = function(button, owner) Q.PinClick(g.area, button, owner) end
		regionPool[cr.sig] = g
	end
	g.gen = regionGen
	local refs = g.refs
	for i = #refs, 1, -1 do refs[i] = nil end
	for k in pairs(hasRef) do hasRef[k] = nil end
	for k in pairs(named) do named[k] = nil end
	for i = #heads, 1, -1 do heads[i] = nil end
	local style, rank = nil, -1
	for m = 1, n do
		local p = members[m]
		regioned[p] = true
		local prefs = p.refs
		for i = 1, #prefs do
			local ref = prefs[i]
			if not hasRef[ref] then
				hasRef[ref] = true
				refs[#refs + 1] = ref
			end
		end
		if p.header and not named[p.header] then
			named[p.header] = true
			heads[#heads + 1] = p.header
		end
		local r = STYLE[p.style].rank or 0
		if r > rank then style, rank = p.style, r end
	end
	if n >= GROUP_MIN then
		for m = 1, n do grouped[members[m]] = true end
		local s = STYLE[style]
		local pin = g.pin
		if not pin then
			pin = { c = rg.c, wx = rg.wx, wy = rg.wy, kind = "objective", refs = refs, layer = LAYER_OBJECTIVES, spots = n }
			pin.tooltip = function(tt) addTooltipLines(tt, pin) end
			g.pin = pin
		end
		pin.style, pin.icon, pin.size, pin.priority = style, s.icon, s.size, s.priority
		pin.color, pin.header = color(s.color), table.concat(heads, ", ")
	end
	spotRegions[#spotRegions + 1] = g
end



local cs, xs, ys, rs = {}, {}, {}, {}
local function groupObjective(o, pins, R)
	local n = #pins
	local keys = {}
	for i = 1, n do
		local p = pins[i]
		cs[i], xs[i], ys[i], rs[i] = p.c, p.wx, p.wy, p.radius or 0
		keys[i] = p.key
	end
	for i = #cs, n + 1, -1 do cs[i], xs[i], ys[i], rs[i] = nil, nil, nil, nil end
	local found = R.Of(cs, xs, ys, rs, GROUP_WORK)
	local regions = false
	if found then
		regions = {}
		for r, rg in ipairs(found) do
			local idx, sorted = rg.members, {}
			for m = 1, #idx do sorted[m] = keys[idx[m]] end
			table.sort(sorted)
			regions[r] = { rg = rg, sig = table.concat(sorted, "|") }
		end
	end
	local grouping = { keys = keys, regions = regions }
	groupingOf[o] = grouping
	return grouping
end


local function fits(grouping, pins)
	local keys = grouping.keys
	if #keys ~= #pins then return false end
	for i = 1, #pins do
		if keys[i] ~= pins[i].key then return false end
	end
	return true
end

local function buildRegions()
	regionsDirty = false
	clearRegions()
	local R = ns.Regions
	if not R then return end
	regionGen = regionGen + 1

	local byMap = markers[LAYER_OBJECTIVES]
	local maps = {}
	for map in pairs(byMap) do maps[#maps + 1] = map end
	table.sort(maps)
	local of, objs = {}, {}
	for i = 1, #maps do
		local list = byMap[maps[i]]
		for k = 1, #list do
			local pin = list[k]
			if pin.c and STYLE[pin.style].area then
				local refs = pin.refs
				for r = 1, #refs do
					local o = refs[r]
					local mine = of[o]
					if not mine then
						mine = {}
						of[o], objs[#objs + 1] = mine, o
					end
					mine[#mine + 1] = pin
				end
			end
		end
	end


	local seen, members = {}, {}
	for _, o in ipairs(objs) do
		local pins = of[o]
		local grouping = groupingOf[o]
		if not (grouping and fits(grouping, pins)) then grouping = groupObjective(o, pins, R) end
		if grouping.regions then
			for _, cr in ipairs(grouping.regions) do
				if not seen[cr.sig] then
					seen[cr.sig] = true
					local idx = cr.rg.members
					for m = 1, #idx do members[m] = pins[idx[m]] end
					for m = #members, #idx + 1, -1 do members[m] = nil end
					addRegion(cr, members)
				end
			end
		end
	end
	for sig, g in pairs(regionPool) do
		if g.gen ~= regionGen then regionPool[sig] = nil end
	end
end



local tracked




local rebuildIDs = {}
local function rebuildObjectiveMarkers()
	stats.rebuilds = stats.rebuilds + 1
	poolGen = poolGen + 1
	clearMarkers(LAYER_OBJECTIVES)
	clearMarkers(LAYER_TURNIN)
	local byKey = {}
	local n = 0
	for q in pairs(entries) do
		n = n + 1
		rebuildIDs[n] = q
	end
	for i = #rebuildIDs, n + 1, -1 do rebuildIDs[i] = nil end
	table.sort(rebuildIDs)
	for i = 1, n do
		local q = rebuildIDs[i]
		if not tracked or tracked[q] then objectivePins(entries[q], byKey) end
	end
	prune(LAYER_OBJECTIVES)
	prune(LAYER_TURNIN)
	regionsDirty = true
end





local markersDirty = false
local function ensureMarkers()
	if markersDirty then
		markersDirty = false
		rebuildObjectiveMarkers()
	end
end







local function bridged(q, listed)
	local t = turnedIn[q]
	if not t then return false end
	if listed or GetTime() >= t then
		turnedIn[q] = nil
		return false
	end
	return true
end

local function isDone(q)
	if haveCompletedSet then return completed[q] == true end
	if ns.Compat.IsQuestCompleted(q) then
		turnedIn[q] = nil
		return true
	end
	return bridged(q, false)
end


local function isOn(q)
	return entries[q] ~= nil
end
local function skillRank(line)
	if not (ns.Compat.Supports and ns.Compat.Supports("skill")) then return nil end
	return ns.Compat.GetSkillRank(line) or 0
end
local checkOpts = { lowLevel = false, skillRank = skillRank, levelAbove = nil }


function Q.RefreshCheckOptions()
	checkOpts.lowLevel = ns.Get("qol.lowLevelQuests") and true or false
	local window = tonumber(ns.Get("qol.questLevelWindow"))
	checkOpts.levelAbove = (window and window < Q.LEVEL_WINDOW_ANY) and window or nil
	return checkOpts
end

local function hasGiver(r)
	for _, ref in Each(r[F.START]) do
		if Q.HasSpawns(ref) then return true end
	end
	return false
end




local dependents = {}
local skillCandidates = {}
local fullAvailable = true
local lastCompleted = {}
local lastOn = {}

local function buildCandidates()
	candidates, dependents, skillCandidates = {}, {}, {}
	for _, q in ipairs(Q.QuestIds()) do
		local r = Q.QuestRecord(q)
		if Q.IsEligible(r, ctx) and hasGiver(r) then candidates[#candidates + 1] = q end
	end
	for i = 1, #candidates do
		local q = candidates[i]
		local needsSkill = Q.EachAvailabilityRef(q, function(ref)
			local list = dependents[ref]
			if not list then
				list = {}
				dependents[ref] = list
			end
			if list[#list] ~= q then list[#list + 1] = q end
		end)
		if needsSkill then skillCandidates[#skillCandidates + 1] = q end
	end
	fullAvailable = true
end


local function recheck(q)
	stats.availableChecks = stats.availableChecks + 1
	local ok = Q.CheckAvailable(q, ctx, isDone, isOn, checkOpts)
	if ok then
		if not available[q] then
			available[q] = true
			availableCount = availableCount + 1
			return true
		end
	elseif available[q] then
		available[q] = nil
		availableCount = availableCount - 1
		return true
	end
	return false
end





local function scanAvailable()
	stats.availableScans = stats.availableScans + 1
	local changed = false
	if not candidates then
		buildCandidates()

		if next(available) then
			for q in pairs(available) do available[q] = nil end
			changed = true
		end
		availableCount = 0
	end
	local prev = completed
	completed, lastCompleted = lastCompleted, prev
	local hadSet = haveCompletedSet
	haveCompletedSet = client.CompletedSet(completed)
	if haveCompletedSet then
		for q in pairs(turnedIn) do
			if bridged(q, completed[q]) then completed[q] = true end
		end
	end
	Q.RefreshCheckOptions()
	if fullAvailable or not (haveCompletedSet and hadSet) then
		for i = 1, #candidates do
			if recheck(candidates[i]) then changed = true end
		end
	else
		local touched = {}
		for q in pairs(completed) do
			if not prev[q] then touched[q] = true end
		end
		for q in pairs(prev) do
			if not completed[q] then touched[q] = true end
		end
		for q in pairs(entries) do
			if not lastOn[q] then touched[q] = true end
		end
		for q in pairs(lastOn) do
			if not entries[q] then touched[q] = true end
		end
		for q in pairs(touched) do
			local list = dependents[q]
			if list then
				for i = 1, #list do
					if recheck(list[i]) then changed = true end
				end
			end
		end
		for i = 1, #skillCandidates do
			if recheck(skillCandidates[i]) then changed = true end
		end
	end
	for q in pairs(lastOn) do lastOn[q] = nil end
	for q in pairs(entries) do lastOn[q] = true end
	fullAvailable = false
	return changed
end

local function rebuildAvailableMarkers()
	poolGen = poolGen + 1
	clearMarkers(LAYER_AVAILABLE)
	local byKey = {}
	for i = 1, #candidates do
		local q = candidates[i]
		if available[q] then
			for _, ref in Each(Q.QuestRecord(q)[F.START]) do spawnPins(LAYER_AVAILABLE, "available", "available", ref, q, byKey) end
		end
	end
	prune(LAYER_AVAILABLE)
end


function Q.GetAvailableQuests()
	local out = {}
	if candidates then
		for i = 1, #candidates do
			if available[candidates[i]] then out[#out + 1] = candidates[i] end
		end
	end
	return out
end

function Q.IsAvailable(q) return available[q] == true end


function Q.TurnInsAt(id) return id and index.finish[id] or nil end





function Q.AvailableFrom(id)
	local starts = running and id and Q.StartedByNpc(id)
	if not starts then return nil end
	Q.RefreshCheckOptions()
	local out
	for i = 1, #starts do
		local q = starts[i]
		if Q.CheckAvailable(q, ctx, isDone, isOn, checkOpts) then
			out = out or {}
			out[#out + 1] = q
		end
	end
	return out
end


function Q.WhyUnavailable(q)
	local ok, reason = Q.CheckAvailable(q, ctx, isDone, isOn, checkOpts)
	return ok and nil or reason
end







local function layerOpts(layer)
	local mm = ns.Get("qol.minimapObjectives") and true or false
	local world
	if layer == LAYER_AVAILABLE then
		world = ns.Get("qol.availableQuests") and true or false
		return world, mm and world
	elseif layer == LAYER_TURNIN then
		world = ns.Get("qol.turnInMarkers") and true or false
		return world, mm and world
	end
	return ns.Get("qol.mapObjectives") and true or false, mm
end

local function setting(key, default, lo, hi)
	local v = tonumber(ns.Get(key)) or default
	if v < lo then return lo elseif v > hi then return hi end
	return v
end



local areaPlain, areaFaded = { 1, 1, 1, 1 }, { 1, 1, 1, 1 }




local function flatten(layer)
	local out = {}
	local byMap = markers[layer]
	local maps = {}
	for map in pairs(byMap) do maps[#maps + 1] = map end
	table.sort(maps)
	local mode = layer == LAYER_OBJECTIVES and spotMode() or "icons"
	if mode ~= "icons" and regionsDirty then buildRegions() end
	local hide = mode == "groups" and grouped or mode == "areas" and regioned or nil
	local highlight, dim = ns.Get("qol.guideHighlight"), ns.Get("qol.guideDim")
	local sizeK = setting("qol.questMarkerSize", 1, 0.6, 1.6)
	for i = 1, #maps do
		local list = byMap[maps[i]]
		for k = 1, #list do
			local pin = list[k]
			if not (hide and hide[pin]) then
				stylePin(pin, highlight, dim, sizeK)
				out[#out + 1] = pin
			end
		end
	end
	if mode ~= "icons" then
		local a = color("accent")
		local alpha = a.a * setting("qol.objectiveAreaAlpha", 0.6, 0.2, 1)
		local plain, faded = areaPlain, areaFaded
		plain[1], plain[2], plain[3], plain[4] = a.r, a.g, a.b, alpha
		faded[1], faded[2], faded[3], faded[4] = a.r, a.g, a.b, alpha * DIM_ALPHA
		for i = 1, #spotRegions do
			local g = spotRegions[i]
			local pin = mode == "groups" and g.pin
			if pin or mode == "areas" then
				local focus
				if pin then
					stylePin(pin, highlight, dim, sizeK)
					out[#out + 1] = pin
					focus = pin.focus
				else
					focus = focusWith(g.area, highlight, dim)
				end
				g.area.color = focus == "dim" and faded or plain
				out[#out + 1] = g.area
			end
		end
	end
	flat[layer] = out
	return out
end

local published = {}

local function publish(layer)
	local Pins = ns.Pins
	if not (Pins and Pins.SetLayer) then return end
	local world, minimap = layerOpts(layer)

	local shown = running and (world or minimap)
	if shown and layer ~= LAYER_AVAILABLE then ensureMarkers() end
	local pins = shown and flatten(layer)
	if not pins or #pins == 0 then
		if published[layer] then
			Pins.ClearLayer(layer)
			published[layer] = nil
			stats.publishes = stats.publishes + 1
		end
		return
	end

	local areas = layer == LAYER_OBJECTIVES and spotMode() ~= "icons"
	Pins.SetLayer(layer, pins, { world = world, minimap = minimap, edge = false, scale = 1, minimapAreas = areas or nil, summary = layer == LAYER_TURNIN and ns.L["Hand-ins"] or layer == LAYER_AVAILABLE and ns.L["Available quests"] or ns.L["Objectives"] })
	published[layer] = true
	stats.publishes = stats.publishes + 1
end


function Q.GetMarkers(map, which)
	ensureMarkers()
	local out = {}
	for name, layer in pairs(Q.LAYERS) do
		if not which or which == name then
			local list = markers[layer][map]
			if list then
				for i = 1, #list do out[#out + 1] = list[i] end
			end
		end
	end
	return out
end





local function flush()
	pending = false
	if not running then return end
	local logChanged, progressChanged, availChanged = false, false, false
	if dirtyLog then
		dirtyLog = false
		logChanged, progressChanged = scanLog()
	end
	if logChanged then
		stats.changes = stats.changes + 1
		rebuildIndex()
		markersDirty = true
		publish(LAYER_OBJECTIVES)
		publish(LAYER_TURNIN)
		ns.Fire("QUESTDB_UPDATED")
	elseif progressChanged then

		stats.changes = stats.changes + 1
		ns.Fire("QUESTDB_UPDATED")
	end
	if dirtyAvailable then
		dirtyAvailable = false
		if ns.Get("qol.availableQuests") then
			availChanged = scanAvailable()
		else

			fullAvailable = true
			if availableCount > 0 or next(available) then
				for k in pairs(available) do available[k] = nil end
				availableCount = 0
				availChanged = true
			end
		end
		if availChanged then
			rebuildAvailableMarkers()
			publish(LAYER_AVAILABLE)
		end
	end
	if dirtyPublish then
		dirtyPublish = false
		if not logChanged then
			publish(LAYER_OBJECTIVES)
			publish(LAYER_TURNIN)
		end
		if not availChanged then publish(LAYER_AVAILABLE) end
	end
end

local function schedule()
	if pending or not running then return end
	pending = true
	ns.After(THROTTLE, flush)
end



function Q.SetTracked(set)
	tracked = type(set) == "table" and set or nil
	if not running then return end
	markersDirty, dirtyPublish = true, true
	schedule()
end
function Q.Tracked() return tracked end

local function onLogEvent(event, arg)
	if event == "UNIT_QUEST_LOG_CHANGED" and arg ~= "player" then return end
	if event == "QUEST_ACCEPTED" and type(arg) == "number" then
		hidden[arg] = true
		turnedIn[arg] = nil
	elseif event == "QUEST_TURNED_IN" and type(arg) == "number" then
		turnedIn[arg] = GetTime() + TURNIN_BRIDGE

		ns.After(TURNIN_BRIDGE, function()
			if not running then return end
			dirtyAvailable = true
			schedule()
		end)
	end
	dirtyLog = true
	if event == "QUEST_TURNED_IN" or event == "QUEST_ACCEPTED" or event == "QUEST_REMOVED" then dirtyAvailable = true end
	schedule()
end

local function onLevel(_, level)
	Q.PlayerContext(nil, ctx)
	if type(level) == "number" and level > ctx.level then ctx.level = level end
	dirtyAvailable, fullAvailable = true, true
	schedule()
end

local function onSkill()
	dirtyAvailable, fullAvailable = true, true
	schedule()
end

local LOG_EVENTS = { "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_WATCH_UPDATE" }

function Q.Start()
	if running or not Q.IsEnabled() then return false end
	running = true
	Q.PlayerContext(nil, ctx)
	candidates = nil
	sweepLog()
	for i = 1, #LOG_EVENTS do ns.RegisterEvent(LOG_EVENTS[i], onLogEvent) end
	ns.RegisterEvent("PLAYER_LEVEL_UP", onLevel)
	ns.RegisterEvent("SKILL_LINES_CHANGED", onSkill)
	dirtyLog, dirtyAvailable = true, true
	schedule()
	ns.Fire("QUESTDB_STARTED")
	return true
end

function Q.Stop()
	if not running then return end
	running = false
	for i = 1, #LOG_EVENTS do ns.UnregisterEvent(LOG_EVENTS[i], onLogEvent) end
	ns.UnregisterEvent("PLAYER_LEVEL_UP", onLevel)
	ns.UnregisterEvent("SKILL_LINES_CHANGED", onSkill)
	for q in pairs(entries) do entries[q] = nil end
	for q in pairs(available) do available[q] = nil end
	availableCount = 0
	candidates = nil
	for q in pairs(hidden) do hidden[q] = nil end
	for q in pairs(turnedIn) do turnedIn[q] = nil end
	rebuildIndex()
	clearRegions()
	for sig in pairs(regionPool) do regionPool[sig] = nil end
	regionsDirty, markersDirty = true, false
	for layer in pairs(markers) do
		clearMarkers(layer)
		local pool = pools[layer]
		for key in pairs(pool) do pool[key] = nil end
		publish(layer)
	end
	ns.Fire("QUESTDB_UPDATED")
end

function Q.IsRunning() return running end


function Q.Flush()
	if pending or dirtyLog or dirtyAvailable or dirtyPublish then flush() end
end







local retryAfterCombat = false
local function enable()
	if not Q.IsWanted() then
		Q.Stop()
		return
	end
	local ok, reason = Q.Load()
	if ok then
		Q.Start()
	elseif reason == "combat" and not retryAfterCombat then
		retryAfterCombat = true
		local function again()
			ns.UnregisterEvent("PLAYER_REGEN_ENABLED", again)
			retryAfterCombat = false
			enable()
		end
		ns.RegisterEvent("PLAYER_REGEN_ENABLED", again)
	end
end

local function onGuide()
	if not running then return end
	if readGuide() then
		dirtyPublish = true
		schedule()
	end
end



local WANT = { ["qol.questDB"] = true, ["qol.mapObjectives"] = true, ["qol.minimapObjectives"] = true, ["qol.availableQuests"] = true,
	["qol.turnInMarkers"] = true, ["qol.questTooltips"] = true, ["qol.questBagMarks"] = true, ["qol.questSellWarning"] = true, ["qol.nameplateIcons"] = true, ["qol.questLoot"] = true,
	["qol.auctionBuys"] = true }
local FILTER = { ["qol.availableQuests"] = true, ["qol.lowLevelQuests"] = true, ["qol.questLevelWindow"] = true }
local LOOK = { ["qol.mapObjectives"] = true, ["qol.minimapObjectives"] = true, ["qol.availableQuests"] = true,
	["qol.turnInMarkers"] = true, ["qol.objectiveSpots"] = true, ["qol.objectiveAreaAlpha"] = true, ["qol.questMarkerSize"] = true,
	["qol.guideHighlight"] = true, ["qol.guideDim"] = true }

ns.On("SETTING_CHANGED", function(path)
	if type(path) ~= "string" then return end
	local all = path == "" or path == "qol"
	if not (all or path:sub(1, 4) == "qol.") then return end
	if all or WANT[path] then enable() end
	if not running then return end
	if all or FILTER[path] then dirtyAvailable, fullAvailable = true, true end
	if all or LOOK[path] then
		readGuide()
		dirtyPublish = true
	end
	schedule()
end)

ns.On("STEP_CHANGED", onGuide)
ns.On("GUIDE_CHANGED", onGuide)
ns.On("QUESTDB_STARTED", onGuide)




ns.On("NAMES_LOADED", function()
	for _, e in pairs(entries) do
		for i = 1, #e.objs do
			local o = e.objs[i]
			o.name = entityName(o.kind, o.id)
		end
		e.lines = nil
	end
	if not running then return end
	rebuildIndex()
	markersDirty = true
	publish(LAYER_OBJECTIVES)
	dirtyLog = true
	schedule()
end)

local function onTheme()
	for k in pairs(colors) do colors[k] = nil end
	for k in pairs(dimmed) do dimmed[k] = nil end
	if not running then return end

	dirtyPublish = true
	schedule()
end

ns.OnInit(function()
	if ns.Theme and ns.Theme.OnChanged then ns.Theme.OnChanged(onTheme) end
end)

ns.OnLogin(enable)
