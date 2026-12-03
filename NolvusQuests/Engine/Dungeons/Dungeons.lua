



















































































local ADDON, ns = (...), NolvusQuests
local L = ns.L

local Dungeons = {}
ns.Dungeons = Dungeons

local type, pairs, ipairs, pcall, tostring = type, pairs, ipairs, pcall, tostring
local find, lower, format, gsub = string.find, string.lower, string.format, string.gsub
local sort, floor = table.sort, math.floor

ns.RegisterDefaults("dungeons", { enabled = true, headsUp = true })

local function enabled() return ns.Get("dungeons.enabled") and true or false end
Dungeons.IsEnabled = enabled

local meta
local summaries = {}
local sources = {}
local openKey, openPage
local bestAt = {}





function Dungeons.Register(group, a, b)
	if group == "meta" then
		if type(a) == "table" then meta = a end
	elseif group == "dungeon" then
		if type(a) == "table" then for k, v in pairs(a) do summaries[k] = v end end
		if type(b) == "table" then for k, v in pairs(b) do sources[k] = v end end
		openKey, openPage, bestAt = nil, nil, {}
	elseif group == "marks" then

		if type(a) == "table" then Dungeons.marks = a end
		if Dungeons.MarksChanged then Dungeons.MarksChanged() end
	end
end

function Dungeons.Meta() return meta end

function Dungeons.Load()
	if not enabled() then return false, "off" end
	if meta then return true end
	local C = ns.Codex
	if not (C and C.Load) then return false, "missing" end
	local loaded, reason = C.Load()
	if not loaded then return false, reason end
	if not meta then return false, "nodata" end
	return true
end

local function ready()
	if meta then return enabled() end
	return (Dungeons.Load())
end





local ITEM_KEYS = { item = true, startItem = true, items = true }
local NAMED = { npc = true, object = true, item = true }

local function localise(N, t, key)
	local itemWas = type(t.item) == "table" and t.item.name
	for k, v in pairs(t) do
		if type(v) == "table" then localise(N, v, type(k) == "number" and key or k) end
	end
	local id = t.id
	if type(id) == "number" then
		if t.title then
			t.title = N.Quest(id) or t.title
		elseif t.name then
			local kind = NAMED[t.kind] and t.kind or (ITEM_KEYS[key] and "item")
			if kind then t.name = N.Get(kind, id) or t.name end
		end
	elseif itemWas and t.name == itemWas then
		t.name = t.item.name
	end
	if type(t.item) == "number" and t.itemName then t.itemName = N.Item(t.item) or t.itemName end
end

local function localisePage(p)
	local N = ns.Names
	if not (N and N.Localised()) then return end
	local bossName = {}
	for _, b in ipairs(p.bosses) do
		local was = b.name
		b.name = N.Encounter(b.encounter) or N.Npc(b.npc) or N.Object(b.object) or was
		if was then bossName[was] = b.name end
		for _, q in ipairs(b.quests or {}) do
			if type(q.item) == "number" and q.itemName then q.itemName = N.Item(q.item) or q.itemName end
		end
	end



	local goalStep = {}
	for _, a in ipairs(p.attunement) do
		local g = type(a.goal) == "table" and a.goal[1]
		for _, s in ipairs(a.steps or {}) do
			if g and s.kind == "quest" and s.id == g and s.title == a.name then goalStep[a] = s end
		end
	end
	for _, group in ipairs({ p.quests, p.chain, p.attunement }) do
		localise(N, group)
		for _, q in pairs(group) do
			if type(q) == "table" and type(q.bosses) == "table" then
				for i, name in ipairs(q.bosses) do q.bosses[i] = bossName[name] or name end
			end
		end
	end
	for _, a in ipairs(p.attunement) do
		local g = a.kind == "attunement" and type(a.goal) == "table" and a.goal[1]
		if goalStep[a] then a.name = goalStep[a].title
		elseif type(g) == "number" then a.name = N.Quest(g) or a.name end
	end
end


local function page(key)
	if key == nil or not ready() then return nil end
	if key == openKey then return openPage end
	local src = sources[key]
	if type(src) ~= "string" then return nil end
	local fn = loadstring(src, "=Dungeons:" .. tostring(key))
	if not fn then return nil end
	setfenv(fn, {})
	local ok, p = pcall(fn)
	if not ok or type(p) ~= "table" then return nil end
	p.quests = p.quests or {}
	p.chain = p.chain or {}
	p.bosses = p.bosses or {}
	p.attunement = p.attunement or {}
	localisePage(p)
	openKey, openPage = key, p
	return p
end



ns.On("NAMES_LOADED", function() openKey, openPage = nil, nil end)
ns.On("NAME_LEARNED", function(_, id)
	local src = openKey and sources[openKey]
	if type(src) ~= "string" then return end
	for _, field in ipairs({ "id=", "npc=", "object=" }) do
		if find(src, field .. id .. ",", 1, true) or find(src, field .. id .. "}", 1, true) then
			openKey, openPage = nil, nil
			return
		end
	end
end)













local function entranceOf(s)
	local e = s.entrance
	if e and e.A and ns.Compat.GetPlayerFaction() == "Alliance" then return e.A end
	if not (e and type(e.doors) == "table" and e.doors[1]) then return e end
	local C = ns.Compat
	local pc, px, py = C.GetPlayerWorldPosition()
	if not pc then return e end
	local best, bestD = e, nil
	local function try(d)
		local c, wx, wy = C.MapToWorld(d.map, d.x, d.y, d.f)
		if c ~= pc then return end
		local dd = (wx - px) * (wx - px) + (wy - py) * (wy - py)
		if not bestD or dd < bestD then best, bestD = d, dd end
	end
	try(e)
	for _, d in ipairs(e.doors) do try(d) end
	return best
end





local TERRITORY = {
	["ruins-of-lordaeron"] = { side = "H", text = L["Entrance in Horde territory (outside the Undercity)"] },
	["the-hall-of-thanes"] = { side = "A", text = L["Entrance in Alliance territory (in Ironforge)"] },
	["ragefire-chasm"] = { side = "H", text = L["Entrance in Horde territory (in Orgrimmar)"] },
	["stormwind-stockade"] = { side = "A", text = L["Entrance in Alliance territory (in Stormwind)"] },
}



function Dungeons.EnemyEntrance(key, side)
	local t = key and TERRITORY[key]
	if not t then return nil end
	if side == nil then
		local f = ns.Compat.GetPlayerFaction()
		side = f == "Alliance" and "A" or f == "Horde" and "H" or nil
	end
	if side == nil or side == t.side then return nil end
	return t.text
end

function Dungeons.EnemyCapital(key, side)
	local E = ns.Engine
	if key and (side == "A" or side == "H") and E and E.EnemyCityDungeon and E.EnemyCityDungeon(key, side) then return true end
	return nil
end

local function summary(key, s)
	local N = ns.Names
	local localised = N and N.Localised and N.Localised()
	local zoneName = s.zoneName
	if localised and s.zone then zoneName = ns.Compat.MapName(s.zone) or zoneName end
	return {
		key = key, name = (localised and s.map and N.Instance(s.map)) or s.name or key, kind = s.kind or "dungeon", forever = s.forever and true or false,
		minLevel = s.minLevel, maxLevel = s.maxLevel, floor = s.floor or s.minLevel, players = s.players, playersMax = s.playersMax,
		map = s.map, zone = s.zone, zoneName = zoneName,
		entrance = entranceOf(s),
		quests = { A = s.quests and s.quests.A or 0, H = s.quests and s.quests.H or 0 }, bosses = s.bosses or 0,
		attune = { A = s.attune and s.attune.A or 0, H = s.attune and s.attune.H or 0 },
	}
end

function Dungeons.List()
	if not ready() then return {} end
	local out = {}
	for key, s in pairs(summaries) do out[#out + 1] = summary(key, s) end
	sort(out, function(a, b)
		local la, lb = a.minLevel or 99, b.minLevel or 99
		if la ~= lb then return la < lb end
		if a.name ~= b.name then return a.name < b.name end
		return a.key < b.key
	end)
	return out
end

function Dungeons.Get(key)
	local s = key ~= nil and ready() and summaries[key]
	if not s then return nil end
	return summary(key, s)
end

function Dungeons.ForMap(mapID)
	if type(mapID) ~= "number" or not ready() then return nil end
	for key, s in pairs(summaries) do
		if s.map == mapID then return key end
	end
	return nil
end








local function median(t)
	local n = #t
	if n == 0 then return nil end
	sort(t)
	if n % 2 == 1 then return t[(n + 1) / 2] end
	return (t[n / 2] + t[n / 2 + 1]) / 2
end

local function pageFacts(key)
	if key == openKey then return openPage end
	local src = sources[key]
	if type(src) ~= "string" then return nil end
	local fn = loadstring(src, "=Dungeons:" .. tostring(key))
	if not fn then return nil end
	setfenv(fn, {})
	local ok, p = pcall(fn)
	return ok and type(p) == "table" and p or nil
end

local function deriveBestAt(key, s)
	local lo, hi = s.minLevel, s.maxLevel or s.minLevel
	if type(lo) ~= "number" then return nil end

	if type(s.floor) == "number" then lo = math.max(lo, math.ceil(s.floor)) end
	if hi <= lo then return lo end
	local p = pageFacts(key)
	local encounters, bosses, quests = {}, {}, {}
	for _, b in ipairs(p and p.bosses or {}) do
		if type(b.level) == "number" then
			bosses[#bosses + 1] = b.level
			if not b.role then encounters[#encounters + 1] = b.level end
		end
	end
	for _, q in ipairs(p and p.quests or {}) do
		if type(q.level) == "number" and q.level > 0 then quests[#quests + 1] = q.level end
	end
	local function inside(m, under)
		if not m then return nil end
		local v = floor(m + 0.5) - under
		return v >= lo and v <= hi and v or nil
	end
	return inside(median(encounters), 1) or inside(median(bosses), 1) or inside(median(quests), 0) or floor((lo + hi) / 2)
end

function Dungeons.BestAt(key)
	local s = key ~= nil and ready() and summaries[key]
	if not s then return nil end
	local v = bestAt[key]
	if v == nil then
		v = deriveBestAt(key, s) or false
		bestAt[key] = v
	end
	return v or nil
end

function Dungeons.Entrance(key)
	local s = key ~= nil and ready() and summaries[key]
	local e = s and entranceOf(s)
	if not e then return nil end
	return e.map, e.x, e.y, e.f
end

function Dungeons.Quests(key, faction)
	local p = page(key)
	if not p then return {} end
	local out = {}
	for _, q in ipairs(p.quests) do
		if faction == nil or q.faction == nil or q.faction == faction then out[#out + 1] = q end
	end
	return out
end

function Dungeons.Quest(key, id)
	local p = page(key)
	if not (p and id) then return nil end
	for _, q in ipairs(p.quests) do if q.id == id then return q end end
	return p.chain[id]
end

local WHO_WHY = { class = true, race = true }
function Dungeons.QuestFor(q)
	if type(q) ~= "table" or not q.id then return nil end
	local Lk, C = ns.Lookup, ns.Codex
	local rec = C and C.Quest and C.Quest(q.id)
	local who = rec and Lk and Lk.QuestFor and Lk.QuestFor(rec)
	if not who and not rec and type(q.classes) == "table" and #q.classes > 0 then who = { classes = q.classes } end
	if not who then return nil end
	local p = Lk and Lk.PlayerInfo and Lk.PlayerInfo()
	local why
	if rec and p then
		why = Lk.QuestBlock(rec, p)
		if not WHO_WHY[why] then why = nil end
	elseif p and who.classes then
		why = "class"
		for _, c in ipairs(who.classes) do if c == p.class then why = nil end end
	end
	return who, why
end

function Dungeons.Bosses(key)
	local p = page(key)
	return p and p.bosses or {}
end









local OBJECTIVE = {
	kill = { L["Kill %s"], L["Kill %d %s"], "npc" },
	item = { L["Collect %s"], L["Collect %d %s"], "item" },
	object = { L["Use %s"], nil, "object" },
	talk = { L["Speak with %s"], nil, "npc" },
}



local function fill(s)
	local name = UnitName and UnitName("player") or ""
	local class = UnitClass and UnitClass("player") or ""
	local race = UnitRace and UnitRace("player") or ""
	local female = UnitSex and UnitSex("player") == 3
	s = gsub(gsub(s, "%s*%$[Bb]%s*", " "), "  +", " ")
	s = gsub(s, "%$[Gg]%s*([^:;]*):([^;]*);", function(m, f) return female and f or m end)
	s = gsub(s, "%$([NnCcRr])", function(t)
		t = lower(t)
		return t == "n" and name or t == "c" and class or race
	end)
	return s
end

function Dungeons.ObjectiveText(q)
	local list = type(q) == "table" and q.objectives
	if type(list) ~= "table" or #list == 0 then
		return type(q) == "table" and type(q.objective) == "string" and q.objective ~= "" and q.objective or nil
	end
	local N = ns.Names
	local lines, summaryDone = {}, false
	for _, o in ipairs(list) do
		local f = OBJECTIVE[o.k]
		if f then
			local name = (N and N.Get(f[3], o.id)) or o.name or ""
			lines[#lines + 1] = (o.n and f[2]) and format(f[2], o.n, name) or format(f[1], name)
		elseif not summaryDone then
			local text = N and N.Get("objective", q.id)
			if text then
				summaryDone = true
				lines[#lines + 1] = fill(text)
			elseif o.name then
				local count = o.k == "event" and o.n
				lines[#lines + 1] = type(count) == "number" and count > 1 and format("%s ×%d", o.name, count) or o.name
			end
		end
	end
	if #lines == 0 then return nil end
	return table.concat(lines, "\n")
end

function Dungeons.Attunements(key, faction)
	local p = page(key)
	if not p then return {} end
	local out = {}
	for _, a in ipairs(p.attunement) do
		if not faction or not a.faction or a.faction == faction then out[#out + 1] = a end
	end
	return out
end


function Dungeons.Find(text)
	if type(text) ~= "string" or text == "" then return nil end
	local want, hit = lower(text), nil
	for _, d in ipairs(Dungeons.List()) do
		local n, en = lower(d.name), lower(summaries[d.key].name or d.key)
		if n == want or en == want or d.key == want then return d.key end
		if not hit and (find(n, want, 1, true) or find(en, want, 1, true)) then hit = d.key end
	end
	return hit
end





function Dungeons.Open(key)
	if not enabled() then
		ns.Print(L["Dungeons are turned off (Settings > Discovery > Lookup)."])
		return false
	end
	ns.Fire("SHOW_DUNGEON", key)
	return true
end








function Dungeons.GuideToPoint(point, label, stop, warning, what)
	local Nav = ns.Nav
	if not (type(point) == "table" and point.map and point.x and point.y and Nav and Nav.SetTarget) then return false end
	local t = Nav.SetTarget(point.map, point.x, point.y, label or point.name, point.f, stop, type(point.z) == "number" and point.z or nil, warning)
	if not t then return false end
	if stop == "dungeon" then Nav.StartTrip(t, label or point.name, what or L["Dungeon"], "instance") end
	return true
end

function Dungeons.GuideTo(key)
	local d = Dungeons.Get(key)
	if not (d and d.entrance) then return false end
	return Dungeons.GuideToPoint(d.entrance, d.name, "dungeon", Dungeons.EnemyEntrance(key), d.kind == "raid" and L["Raid"] or L["Dungeon"])
end





function Dungeons.ShowOnMap(key)
	local map, x, y, f = Dungeons.Entrance(key)
	if not map then return false end
	local opened = ns.Compat.OpenWorldMap(map)
	local M = ns.Maps
	if opened and M and M.ShowDungeonEntrance then M.ShowDungeonEntrance(key, map, x, y, f) end
	return opened
end

ns.RegisterCommand("dungeons", function(rest)
	Dungeons.Open(rest ~= "" and Dungeons.Find(rest) or nil)
end, L["Dungeon quests, bosses and entrances"])
