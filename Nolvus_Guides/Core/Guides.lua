local ADDON, ns = ...
local L = ns.L

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local Guides = {}
ns.Guides = Guides
local Own = {}

local guides = {}
local order = {}
local headers = {}
local packs = {}
local records = {}
local early = {}

ns.MapFrames = ns.MapFrames or { era = {} }
local ourFrames = {}

---------------------------------------------------------------------------
-- Conditions (`only` on steps and goals, races/classes on guides)
---------------------------------------------------------------------------

local RACE_ALIAS = { scourge = "undead" }
local function normRace(r)
	if not r then return "" end
	r = r:lower()
	return RACE_ALIAS[r] or r
end
Guides.NormRace = normRace

local function identity(v) return v and v:lower() or "" end

local function listMatches(list, value, norm)
	if type(list) ~= "table" or #list == 0 then return true end
	norm = norm or identity
	value = norm(value)
	local positives, hit = false, false
	for i = 1, #list do
		local e = list[i]
		local neg = e:sub(1, 1) == "!"
		if neg then e = e:sub(2) end
		e = norm(e)
		if neg then
			if e == value then return false end
		else
			positives = true
			if e == value then hit = true end
		end
	end
	return hit or not positives
end
Guides.ListMatches = listMatches

function Guides.Matches(only, player)
	if type(only) ~= "table" then return true end
	return listMatches(only.classes, player.class)
		and listMatches(only.races, player.race, normRace)
		and listMatches(only.factions, player.faction)
end

local function guideMatches(g, player)
	if g.faction and player.faction and g.faction:lower() ~= player.faction:lower() then return false end
	return listMatches(g.races, player.race, normRace) and listMatches(g.classes, player.class)
end
Guides.GuideMatches = guideMatches

function Guides.OtherStart(g, player)
	if type(g) ~= "table" or type(player) ~= "table" then return false end
	if g.category ~= nil and g.category ~= "Leveling" then return false end
	if (g.minLevel or 1) > 1 or type(g.races) ~= "table" or #g.races == 0 then return false end
	if not (g.faction and player.faction and g.faction:lower() == player.faction:lower()) then return false end
	return not listMatches(g.races, player.race, normRace) and listMatches(g.classes, player.class)
end

local FACTION_CODE = { Alliance = "A", Horde = "H" }
function Guides.CandidateMatches(c, player)
	if c.faction and c.faction ~= "AH" then
		local code = FACTION_CODE[player.faction]
		if not code or not c.faction:find(code, 1, true) then return false end
	end
	return listMatches(c.races, player.race, normRace) and listMatches(c.classes, player.class)
end

local RUN_SPEED = 7
local CROSS_CONTINENT = 3600
ns.TRAVEL_CROSS_CONTINENT = CROSS_CONTINENT

local function directTravelCost(from, to)
	local C = ns.Compat
	local c1, x1, y1 = C.MapToWorld(from.map, from.x, from.y, from.f)
	local c2, x2, y2 = C.MapToWorld(to.map, to.x, to.y, to.f)
	if not (c1 and c2) then return nil end
	if c1 ~= c2 then return CROSS_CONTINENT end
	local dx, dy = x2 - x1, y2 - y1
	return (dx * dx + dy * dy) ^ 0.5 / RUN_SPEED
end
ns.DirectTravelCost = directTravelCost

function ns.TravelCost(from, to)
	local nav = ns.Nav
	if nav and nav.EstimateTravel then
		local ok, s = pcall(nav.EstimateTravel, from, to)
		if ok and type(s) == "number" then return s end
	end
	return directTravelCost(from, to)
end

function ns.PlayerPoint()
	local map, x, y = ns.Compat.GetPlayerMapPosition()
	if not map then return nil end
	return { map = map, x = x, y = y }
end

---------------------------------------------------------------------------
-- Validation
---------------------------------------------------------------------------

local function isNum(v) return type(v) == "number" end
local function isStr(v) return type(v) == "string" and v ~= "" end

local REQUIRED = {
	accept = { quest = isNum, title = isStr },
	turnin = { quest = isNum, title = isStr },
	complete = { quest = isNum, title = isStr },
	abandon = { quest = isNum, title = isStr },
	destroy = { item = isNum, itemName = isStr },
	kill = { target = isStr },
	collect = { item = isNum, itemName = isStr },
	["goto"] = { map = isNum, x = isNum, y = isNum },
	talk = { npc = isNum, npcName = isStr },
	interact = { object = isNum, objName = isStr },
	use = { item = isNum, itemName = isStr },
	sethome = {},
	hearth = { location = isStr },
	die = { location = isStr, map = isNum, x = isNum, y = isNum },
	getfp = { location = isStr },
	fly = { location = isStr },
	enter = { location = isStr },
	train = {},
	buy = { item = isNum, itemName = isStr },
	vendor = {},
	level = { level = isNum },
	money = { money = isNum },
	task = { text = isStr },
	note = { text = isStr },
	skill = { skill = isStr, level = isNum },
	learn = { spell = isNum, spellName = isStr },
	cast = { spell = isNum, spellName = isStr },
	craft = { spell = isNum, spellName = isStr },
	rep = { faction = isNum, factionName = isStr, standing = isNum },
	explore = { map = isNum, x = isNum, y = isNum },
	achieve = { achievement = isNum, achievementName = isStr },
	wait = { seconds = isNum },
}
Guides.VERBS = REQUIRED

local REQUIRED_ORDER = {}
for verb, rules in pairs(REQUIRED) do
	local fields = {}
	for field in pairs(rules) do fields[#fields + 1] = field end
	table.sort(fields)
	REQUIRED_ORDER[verb] = fields
end

local KEYS = {
	only = { "classes", "races", "factions" },
	goalNumbers = { "skillLine", "untilSkill", "criteria", "level", "profLine", "profRank", "lvl" },
	goalRanks = { "rank", "qlvl" },
	rewardLists = { "items", "choices" },
	guideMaps = { "names", "written" },
	guideLists = { "races", "classes", "nextChoices", "pros", "cons", "keywords" },
}

local function checkOnly(only)
	if only == nil then return true end
	if type(only) ~= "table" then return false end
	for _, key in ipairs(KEYS.only) do
		local list = only[key]
		if list ~= nil then
			if type(list) ~= "table" then return false end
			for i = 1, #list do
				if type(list[i]) ~= "string" then return false end
			end
		end
	end
	return true
end

local WHEN_OPS = { ["<"] = true, ["<="] = true, [">"] = true, [">="] = true }
local WHEN_QUEST = { complete = true, turnedin = true, available = true, group = true }
local WHEN_PLACE = { zone = true, subzone = true, bound = true }
local function isFrac(v) return isNum(v) and v > 0 and v < 1 end
local function checkWhen(list)
	if list == nil then return true end
	if type(list) ~= "table" or #list == 0 then return false end
	for i = 1, #list do
		local p = list[i]
		if type(p) ~= "table" then return false end
		local k = p.k
		if k == "level" then
			if not (WHEN_OPS[p.op] and isNum(p.n)) then return false end
			if p.frac ~= nil and not isFrac(p.frac) then return false end
		elseif k == "money" then
			if not (WHEN_OPS[p.op] and isNum(p.n)) then return false end
		elseif k == "lv" then
			if type(p.e) ~= "table" then return false end
		elseif k == "onquest" then
			if type(p.q) ~= "table" or #p.q == 0 then return false end
			for j = 1, #p.q do
				if not isNum(p.q[j]) then return false end
			end
		elseif WHEN_QUEST[k] then
			if not isNum(p.q) then return false end
		elseif k == "has" or k == "upgrade" then
			if not isNum(p.item) then return false end
		elseif k == "dungeon" then
			if not (isStr(p.name) and (p.map == nil or isNum(p.map))) then return false end
		elseif k == "done" then
			if not isStr(p.label) then return false end
		elseif k == "skill" then
			if not (isStr(p.name) and isNum(p.n) and (p.skillLine == nil or isNum(p.skillLine))) then return false end
		elseif k == "cooldown" then
			if not ((isNum(p.item) and p.spell == nil) or (isNum(p.spell) and p.item == nil)) then return false end
		elseif k == "knows" then
			if not isNum(p.spell) then return false end
		elseif k == "vehicle" then
			if p.on ~= true and p.on ~= false then return false end
			if p.taxi ~= nil and p.taxi ~= true then return false end
		elseif k == "indoors" then
			if p.on ~= true and p.on ~= false then return false end
		elseif k == "x" then
			if not (isStr(p.src) and #p.src <= 400) then return false end
		elseif k == "or" then
			if type(p.ps) ~= "table" or #p.ps == 0 then return false end
			if not checkWhen(p.ps) then return false end
		elseif k == "all" then
			if type(p.ps) ~= "table" or not (p.only == nil or checkOnly(p.only)) then return false end
			if #p.ps > 0 and not checkWhen(p.ps) then return false end
		elseif not (WHEN_PLACE[k] and isStr(p.name)) then
			return false
		end
	end
	return true
end

local function checkImage(image)
	if image == nil then return true end
	if type(image) ~= "table" or not isStr(image.file) then return false end
	for _, key in ipairs({ "w", "h" }) do
		local v = image[key]
		if v ~= nil and not (isNum(v) and v > 0) then return false end
	end
	local file = image.file
	local ext = file:match("%.(%w+)$")
	if ext then
		ext = ext:lower()
		if ext ~= "tga" and ext ~= "blp" then return false end
		file = file:sub(1, #file - #ext - 1)
	end
	for part in (file:gsub("/", "\\") .. "\\"):gmatch("(.-)\\") do
		if not part:find("^[%w_%-]+$") then return false end
	end
	return true
end

local strfind, strbyte, gmatch = string.find, string.byte, string.gmatch
local SEMICOLON = 59
local SPOT_HEAD = "^%-?%d+%.?%d*,%-?%d+%.?%d*,%-?%d*%.?%d*,%d+%.?%d*"
local SPOT_FIELDS = { "x", "y", "z", "r", "n", "alt", "lvl" }

function Own.spotsPackedOk(s)
	if type(s) ~= "string" or s == "" then return false end
	local i, last = 1, #s
	while true do
		local _, e = strfind(s, SPOT_HEAD, i)
		if not e then return false end
		local _, n = strfind(s, "^,%d*%.?%d*", e + 1)
		if n then
			e = n
			local _, alt = strfind(s, "^,1?", e + 1)
			if alt then
				local _, lvl = strfind(s, "^,%d+", alt + 1)
				if lvl then e = lvl elseif alt > e + 1 then e = alt end
			end
		end
		if e == last then return true end
		if strbyte(s, e + 1) ~= SEMICOLON then return false end
		i = e + 2
	end
end

function Own.unpackSpots(s)
	local out = {}
	for rec in gmatch(s, "[^;]+") do
		local spot, i = {}, 0
		for f in gmatch(rec .. ",", "([^,]*),") do
			i = i + 1
			if f ~= "" then
				if i == 6 then
					spot.alt = true
				else
					local v = tonumber(f)
					if not v then return nil end
					spot[SPOT_FIELDS[i]] = v
				end
			end
		end
		out[#out + 1] = spot
	end
	return out
end

Own.PACKED = { __index = function(goal, k)
	if k ~= "spots" then return nil end
	local s = rawget(goal, "spotsPacked")
	local spots = s and Own.unpackSpots(s)
	if spots then rawset(goal, "spots", spots) end
	return spots
end }

function Own.packedGoals(steps)
	for _, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			if rawget(goal, "spotsPacked") ~= nil and getmetatable(goal) == nil then setmetatable(goal, Own.PACKED) end
		end
	end
end

local function checkGoal(goal)
	if type(goal) ~= "table" then return "not a table" end
	local rules = REQUIRED[goal.t]
	if not rules then return "unknown verb " .. tostring(goal.t) end
	if goal.macro ~= nil and not Own.macroOk(goal.macro) then return "bad macro" end
	if goal.notravel ~= nil and goal.notravel ~= true then return "bad notravel" end
	local fields = REQUIRED_ORDER[goal.t]
	for i = 1, #fields do
		local field = fields[i]
		if not rules[field](goal[field]) then return goal.t .. " needs " .. field end
	end
	if goal.x ~= nil or goal.y ~= nil then
		if not (isNum(goal.map) and isNum(goal.x) and isNum(goal.y)) then return "coordinates need map, x and y" end
		if goal.x < 0 or goal.x > 100 or goal.y < 0 or goal.y > 100 then return "coordinates outside 0-100" end
	end
	if goal.f ~= nil and goal.f ~= "e" then return "unknown frame " .. tostring(goal.f) end
	if goal.r ~= nil and not (isNum(goal.r) and goal.r > 0) then return "bad radius" end
	if goal.oi ~= nil and not (isNum(goal.oi) and goal.oi >= 1) then return "bad objective index" end
	if goal.count ~= nil and not isNum(goal.count) then return "bad count" end
	if goal.text ~= nil and type(goal.text) ~= "string" then return "bad text" end
	if not checkWhen(goal.when) then return "bad when" end
	if not checkWhen(goal.doneIf) then return "bad doneIf" end
	if goal.alt ~= nil and goal.alt ~= true then return "bad alt" end
	if goal.setflag ~= nil and not isStr(goal.setflag) then return "bad setflag" end
	if goal.t == "rep" and (goal.standing < 1 or goal.standing > 8) then return "standing outside 1-8" end
	if goal.t == "level" and goal.frac ~= nil and not isFrac(goal.frac) then return "bad frac" end
	for _, key in ipairs(KEYS.goalNumbers) do
		if goal[key] ~= nil and not isNum(goal[key]) then return "bad " .. key end
	end
	if goal.profName ~= nil and not isStr(goal.profName) then return "bad profName" end
	if goal.reagents ~= nil then
		if type(goal.reagents) ~= "table" then return "bad reagents" end
		for i = 1, #goal.reagents do
			local r = goal.reagents[i]
			if type(r) ~= "table" or not isNum(r.item) then return "bad reagent " .. i end
		end
	end
	if goal.t == "sethome" and not isStr(goal.location) and type(goal.candidates) ~= "table" then
		return "sethome needs location"
	end
	if goal.candidates ~= nil then
		if type(goal.candidates) ~= "table" or #goal.candidates == 0 then return "bad candidates" end
		for i = 1, #goal.candidates do
			local c = goal.candidates[i]
			if type(c) ~= "table" or not (isNum(c.map) and isNum(c.x) and isNum(c.y)) then return "bad candidate " .. i end
			if c.faction ~= nil and c.faction ~= "A" and c.faction ~= "H" and c.faction ~= "AH" then
				return "bad candidate faction " .. i
			end
		end
	end
	local spots, packed = rawget(goal, "spots"), rawget(goal, "spotsPacked")
	if packed ~= nil then
		if (spots ~= nil and getmetatable(goal) ~= Own.PACKED) or not Own.spotsPackedOk(packed) or not isNum(goal.map) then return "bad spots" end
	elseif spots ~= nil then
		if type(spots) ~= "table" or #spots == 0 or not isNum(goal.map) then return "bad spots" end
		for i = 1, #spots do
			local s = spots[i]
			if type(s) ~= "table" or not (isNum(s.x) and isNum(s.y) and isNum(s.r) and s.r >= 0) or (s.alt ~= nil and s.alt ~= true) or (s.lvl ~= nil and not isNum(s.lvl)) then return "bad spot " .. i end
		end
	end
	if goal.spread ~= nil and not (goal.spread == true and (spots ~= nil or packed ~= nil)) then return "bad spread" end
	if goal.from ~= nil and not isStr(goal.from) then return "bad from" end
	if goal.fromAlso ~= nil and not isStr(goal.fromAlso) then return "bad fromAlso" end
	if goal.fromId ~= nil and not isNum(goal.fromId) then return "bad fromId" end
	if goal.fromAlsoId ~= nil and not isNum(goal.fromAlsoId) then return "bad fromAlsoId" end
	if goal.fromKind ~= nil and goal.fromKind ~= "npc" and goal.fromKind ~= "object" then return "bad fromKind" end
	if goal.fromRank ~= nil and not isNum(goal.fromRank) then return "bad fromRank" end
	if goal.fromFaction ~= nil and goal.fromFaction ~= "A" and goal.fromFaction ~= "H" and goal.fromFaction ~= "AH" then
		return "bad fromFaction"
	end
	for _, key in ipairs(KEYS.goalRanks) do
		if goal[key] ~= nil and not isNum(goal[key]) and not isStr(goal[key]) then return "bad " .. key end
	end
	if goal.pre ~= nil and type(goal.pre) ~= "table" then return "bad pre" end
	if goal.preAll ~= nil and type(goal.preAll) ~= "table" then return "bad preAll" end
	if goal.closedBy ~= nil and type(goal.closedBy) ~= "table" then return "bad closedBy" end
	if goal.rewards ~= nil then
		local r = goal.rewards
		if type(r) ~= "table" then return "bad rewards" end
		if (r.xp ~= nil and not isNum(r.xp)) or (r.money ~= nil and not isNum(r.money)) then return "bad rewards" end
		for _, key in ipairs(KEYS.rewardLists) do
			local list = r[key]
			if list ~= nil then
				if type(list) ~= "table" then return "bad rewards" end
				for i = 1, #list do
					local it = list[i]
					if type(it) ~= "table" or not isNum(it.item) then return "bad reward " .. i end
				end
			end
		end
	end
	if not checkOnly(goal.only) then return "bad only" end
	return nil
end

local function validate(def)
	if type(def) ~= "table" then return "guide is not a table" end
	if not isStr(def.id) then return "missing id" end
	if not isStr(def.title) then return "missing title" end
	local deferred = rawget(def, "steps") == nil and isStr(def.stepsSrc)
	if deferred then
		if not (isNum(def.stepCount) and def.stepCount > 0) then return "no steps" end
	elseif type(def.steps) ~= "table" or #def.steps == 0 then return "no steps" end
	if def.minLevel ~= nil and not isNum(def.minLevel) then return "bad minLevel" end
	if def.maxLevel ~= nil and not isNum(def.maxLevel) then return "bad maxLevel" end
	if def.next ~= nil and not isStr(def.next) then return "bad next" end
	if def.faction ~= nil and not isStr(def.faction) then return "bad faction" end
	if def.category ~= nil and not isStr(def.category) then return "bad category" end
	if def.pitch ~= nil and not isStr(def.pitch) then return "bad pitch" end
	if def.folder ~= nil and not isStr(def.folder) then return "bad folder" end
	if def.collects ~= nil then
		if type(def.collects) ~= "table" then return "bad collects" end
		for i = 1, #def.collects do
			if not isNum(def.collects[i]) then return "bad collects" end
		end
	end
	if def.reward ~= nil then
		if type(def.reward) ~= "table" then return "bad reward" end
		for i = 1, #def.reward do
			local r = def.reward[i]
			if type(r) ~= "table" or not (isNum(r.item) or isNum(r.spell) or isStr(r.text)) then return "bad reward " .. i end
		end
	end
	if def.why ~= nil and not isStr(def.why) then return "bad why" end
	if def.pick ~= nil then
		if type(def.pick) ~= "table" then return "bad pick" end
		for _, k in ipairs({ "s", "v", "e" }) do
			local v = def.pick[k]
			if v ~= nil and not (isStr(v) and #v <= 400) then return "bad pick" end
		end
	end
	for _, key in ipairs(KEYS.guideMaps) do
		local map = def[key]
		if map ~= nil then
			if type(map) ~= "table" then return "bad " .. key end
			for k, v in pairs(map) do
				if not (isStr(k) and isStr(v)) then return "bad " .. key end
			end
		end
	end
	for _, key in ipairs(KEYS.guideLists) do
		local list = def[key]
		if list ~= nil then
			if type(list) ~= "table" then return "bad " .. key end
			for i = 1, #list do
				if not isStr(list[i]) then return "bad " .. key end
			end
		end
	end
	if def.nextWhen ~= nil then
		if type(def.nextWhen) ~= "table" or type(def.nextChoices) ~= "table" then return "bad nextWhen" end
		for id, list in pairs(def.nextWhen) do
			local listed = false
			for i = 1, #def.nextChoices do
				if def.nextChoices[i] == id then listed = true end
			end
			if not (listed and list ~= nil and checkWhen(list)) then return "bad nextWhen" end
			for i = 1, #list do
				if list[i].k == "done" or list[i].k == "group" then return "bad nextWhen" end
			end
		end
	end
	if deferred then return nil end
	return Own.validateSteps(def.steps)
end

local MACRO_BLOCKED = { run = true, script = true, dump = true, console = true, tinker = true, eval = true }
function Own.macroOk(text)
	if type(text) ~= "string" or #text > 120 or text:find("[\r\n]") then return false end
	local cmd = text:match("^/(%a+)")
	return cmd ~= nil and not MACRO_BLOCKED[cmd:lower()]
end

function Own.marksOk(m)
	if m == nil then return true end
	if type(m) ~= "table" or #m == 0 or #m % 3 ~= 0 or #m > 900 then return false end
	for i = 1, #m, 3 do
		if not (isNum(m[i]) and isNum(m[i + 1]) and isNum(m[i + 2])) then return false end
	end
	return true
end

function Own.validateSteps(steps)
	local labelAt = {}
	for s, step in ipairs(steps) do
		if type(step) ~= "table" then return ("step %d is not a table"):format(s) end
		if type(step.goals) ~= "table" or #step.goals == 0 then return ("step %d has no goals"):format(s) end
		if not checkOnly(step.only) then return ("step %d: bad only"):format(s) end
		if not checkWhen(step.when) then return ("step %d: bad when"):format(s) end
		if step.label ~= nil then
			if not isStr(step.label) then return ("step %d: bad label"):format(s) end
			if labelAt[step.label] then return ("step %d: duplicate label %s"):format(s, step.label) end
			labelAt[step.label] = s
		end
		if not checkImage(step.image) then return ("step %d: bad image"):format(s) end
		if not Own.marksOk(step.marks) then return ("step %d: bad marks"):format(s) end
		for g, goal in ipairs(step.goals) do
			local err = checkGoal(goal)
			if err then return ("step %d goal %d: %s"):format(s, g, err) end
		end
	end
	for s, step in ipairs(steps) do
		local along = step.along
		if along ~= nil and along ~= true and not (isStr(along) and (labelAt[along] or 0) > s) then
			return ("step %d: bad along"):format(s)
		end
		if step.skipto ~= nil then
			if type(step.skipto) ~= "table" or #step.skipto == 0 then return ("step %d: bad skipto"):format(s) end
			for _, k in ipairs(step.skipto) do
				if type(k) ~= "table" or not (isStr(k.to) and (labelAt[k.to] or 0) > s) or type(k.when) ~= "table"
					or not checkWhen({ k.when }) or k.when.k == "group" then
					return ("step %d: bad skipto"):format(s)
				end
			end
		end
		for _, p in ipairs(step.when or {}) do
			if p.k == "done" and not labelAt[p.label] then return ("step %d: bad when"):format(s) end
		end
		for _, k in ipairs(step.skipto or {}) do
			if k.when.k == "done" and not labelAt[k.when.label] then return ("step %d: bad skipto"):format(s) end
		end
	end
	return nil
end
Guides.Validate = validate

Guides.FORMATS = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true }
Guides.RESERVED = { guides = true, forever = true, lookup = true, draft = true, nolvus = true, imported = true, leveling = true }
local OFFICIAL_ADDON = "Nolvus_Pack"
local REQUIRED_META = { "addon", "title", "author", "version", "license" }
local OPTIONAL_META = { "website", "source", "notes" }

local find = string.find

function Guides.OwnsId(packId, guideId)
	if type(packId) ~= "string" or type(guideId) ~= "string" then return false end
	if packId == "guides" then return guideId:sub(1, 8) == "forever/" or guideId:sub(1, 6) == "draft/" end
	if packId == "lookup" then return guideId:sub(1, 7) == "lookup/" end
	if packId == "leveling" then return guideId:sub(1, 9) == "leveling/" end
	if packId == "imported" then
		local prefix = guideId:match("^([a-z0-9][a-z0-9%-]*)/.")
		return prefix ~= nil and #prefix >= 2 and #prefix <= 32 and not Guides.RESERVED[prefix]
	end
	return guideId:sub(1, #packId + 1) == packId .. "/"
end
local ownsId = Guides.OwnsId

local function prefixOf(packId)
	if packId == "guides" then return "forever/, draft/" end
	if packId == "imported" then return "<author>/" end
	return packId .. "/"
end

local function validPackId(id)
	return type(id) == "string" and #id >= 2 and #id <= 32 and find(id, "^[a-z0-9][a-z0-9%-]*$") ~= nil
end

local function accepted(r)
	return r.status == "on" or r.status == "off"
end

local function tooNewReason(needs)
	return needs and (L["Needs Nolvus Guides %s or newer."]):format(needs) or L["Needs a newer Nolvus Guides."]
end

local function problem(r, kind, message, guideId)
	r.problems[#r.problems + 1] = { kind = kind, guide = guideId, message = message }
	ns.Debug(("pack %s: %s"):format(tostring(r.id), message))
end

local escape = ns.EscapeText
local ID_KEYS = { id = true, pack = true, next = true, nextChoices = true }
local DEFERRED_SKIP = { id = true, pack = true, next = true, nextChoices = true, stepsSrc = true }
local function escapeTree(t, seen, skip)
	seen[t] = true
	for k, v in pairs(t) do
		if not (skip and skip[k]) then
			local tv = type(v)
			if tv == "string" then
				if find(v, "|", 1, true) then t[k] = escape(v) end
			elseif tv == "table" and not seen[v] then
				escapeTree(v, seen)
			end
		end
	end
end

local function newRecord(meta, addon)
	local r = {
		id = type(meta.id) == "string" and meta.id or tostring(meta.id),
		addon = type(addon) == "string" and addon or nil,
		format = meta.format,
		official = meta.id == "guides" and addon == OFFICIAL_ADDON,
		problems = {},
		guides = {},
		guideCount = 0,
	}
	for _, key in ipairs(REQUIRED_META) do
		if key ~= "addon" and type(meta[key]) == "string" then r[key] = escape(meta[key]) end
	end
	for _, key in ipairs(OPTIONAL_META) do
		if type(meta[key]) == "string" then r[key] = escape(meta[key]) end
	end
	r.english = { title = type(meta.title) == "string" and meta.title or nil, notes = type(meta.notes) == "string" and meta.notes or nil }
	records[#records + 1] = r
	return r
end

local function refuse(r, message)
	r.status = "refused"
	r.reason = message
	r.refusal = message
	problem(r, "pack-refused", message)
	r.refusalProblem = r.problems[#r.problems]
	return false, message
end

local loadingRefused = nil
local loaded = {}

local function dropGuide(r, id)
	r.dropped = (r.dropped or 0) + 1
	local n = r.dropped == 1 and L["1 guide dropped."] or (L["%d guides dropped."]):format(r.dropped)
	r.reason = r.refusal .. " " .. n
	r.refusalProblem.message = r.reason
	ns.Debug(("guide %s dropped: pack %s from %s was refused"):format(id, tostring(r.id), tostring(r.addon)))
	return false, "pack refused"
end

function ns.RegisterPack(meta)
	if type(meta) ~= "table" then
		ns.Debug("RegisterPack: the pack is not a table")
		return false, "pack is not a table"
	end
	local id = meta.id
	if id == "lookup" and meta.internal and not packs[id] then
		local r = newRecord(meta, nil)
		r.internal = true
		packs[id] = r
		r.status = "on"
		return true
	end
	if id == "imported" and meta.imported and not packs[id] then
		local r = newRecord(meta, nil)
		r.imported = true
		packs[id] = r
		r.status = "on"
		return true
	end
	if id == "leveling" and meta.builtin and not packs[id] then
		local r = newRecord(meta, nil)
		r.internal = true
		r.builtin = true
		packs[id] = r
		r.status = "on"
		return true
	end
	local addon = meta.addon
	local r = newRecord(meta, addon)
	loadingRefused = nil
	if meta.internal then
		if Guides.RESERVED[id] or packs[id] then loadingRefused = r end
		return refuse(r, L["Only Nolvus Guides' own Lookup pack may register as internal."])
	end
	if not validPackId(id) then
		return refuse(r, (L["Pack id %s is not valid: 2 to 32 lower-case letters, digits or hyphens, starting with a letter or digit."]):format(escape(r.id)))
	end
	if Guides.RESERVED[id] and not (id == "guides" and addon == OFFICIAL_ADDON) then
		loadingRefused = r
		return refuse(r, (L["Pack id %s is reserved for Nolvus Guides."]):format(id))
	end
	local holder = packs[id]
	if holder then
		loadingRefused = r
		return refuse(r, (L["Pack id %s is already taken by %s; %s was refused."]):format(id,
			escape(tostring(holder.addon or "?")), escape(tostring(addon or "?"))))
	end
	packs[id] = r
	if type(meta.format) ~= "number" then return refuse(r, L["The pack is missing format."]) end
	if not Guides.FORMATS[meta.format] then
		local needs = type(addon) == "string" and C_AddOns and C_AddOns.GetAddOnMetadata
			and C_AddOns.GetAddOnMetadata(addon, "X-Nolvus-Needs") or nil
		r.status = "too-new"
		r.needs = type(needs) == "string" and needs ~= "" and escape(needs) or nil
		r.reason = tooNewReason(r.needs)
		problem(r, "pack-refused", r.reason)
		return false, r.reason
	end
	for _, key in ipairs(REQUIRED_META) do
		if not isStr(meta[key]) then return refuse(r, (L["The pack is missing %s."]):format(key)) end
	end
	r.status = "on"
	local before = early[id]
	if before then
		early[id] = nil
		for _, gid in ipairs(before) do
			problem(r, "guide-refused", (L["Guide %s was refused: it was registered before its pack."]):format(escape(gid)), gid)
		end
	end
	return true
end

function Own.stepImages(steps, r)
	for _, step in ipairs(steps) do
		local image = step.image
		if image then
			image.texture = r and r.addon and ("Interface\\AddOns\\" .. r.addon .. "\\" .. (image.file:gsub("/", "\\"))) or nil
		end
	end
end

Own.live = {}
Own.hiddenLeveling = {}
function Guides.HiddenLeveling()
	local n = 0
	for _ in pairs(Own.hiddenLeveling) do n = n + 1 end
	return n, Own.hiddenLeveling
end

function Guides.Steps(def)
	local steps = rawget(def, "steps")
	if steps or type(rawget(def, "stepsSrc")) ~= "string" then return steps end
	local fn = loadstring(def.stepsSrc, "=" .. tostring(def.id))
	local ok, list = false, nil
	if fn then setfenv(fn, {}); ok, list = pcall(fn) end
	local err = not (ok and type(list) == "table") and "bad steps" or Own.validateSteps(list)
	if err then
		local r = packs[def.pack]
		if r then problem(r, "guide-refused", (L["Guide %s was refused: %s."]):format(escape(def.id), escape(err)), def.id) end
		list = { { title = def.title, goals = { { t = "note", text = L["This guide could not be read."] } } } }
	end
	Own.stepImages(list, packs[def.pack])
	Own.packedGoals(list)
	rawset(def, "steps", list)
	ns.GuideTexts.PrepareSteps(def)
	escapeTree(list, {}, ID_KEYS)
	Own.live[def.id] = true
	return list
end

Own.DEFERRED = { __index = function(def, k) if k == "steps" then return Guides.Steps(def) end end }

function Guides.Release(id)
	local def = guides[id]
	if not (def and Own.live[id] and type(rawget(def, "stepsSrc")) == "string") then return false end
	ns.GuideTexts.DropSteps(def)
	rawset(def, "steps", nil)
	Own.live[id] = nil
	return true
end

function Guides.ReleaseExcept(keep)
	for id in pairs(Own.live) do
		if not keep[id] then Guides.Release(id) end
	end
end

function Own.sweep()
	local E = ns.Engine
	if E and E.TabIds then Guides.ReleaseExcept(E.TabIds()) end
end
ns.On("TABS_CHANGED", Own.sweep)
ns.On("GUIDE_CHANGED", Own.sweep)

function ns.PartWants(classes)
	if type(classes) ~= "table" or #classes == 0 then return true end
	if not UnitClass then return true end
	local _, cls = UnitClass("player")
	if not cls then return true end
	for i = 1, #classes do
		if classes[i] == cls then return true end
	end
	return false
end

function ns.RegisterGuide(def)
	if type(def) ~= "table" or not isStr(def.id) then
		local err = type(def) ~= "table" and "guide is not a table" or "missing id"
		ns.Debug("RegisterGuide: rejected:", err)
		return false, err
	end
	local id, packId = def.id, def.pack
	if not isStr(packId) then
		ns.Debug(("guide %s rejected: no pack"):format(id))
		return false, "no pack"
	end
	if loadingRefused and loadingRefused.id == packId then return dropGuide(loadingRefused, id) end
	if packId == "guides" and def.category == "Leveling" and ns.Leveling and not def.signedImport then
		Own.hiddenLeveling[id] = true
		ns.RetireGuides(ns.Leveling.PACK, { id })
		return false, "hidden"
	end
	local r = packs[packId]
	if not r then
		local list = early[packId]
		if not list then
			list = {}
			early[packId] = list
		end
		list[#list + 1] = id
		ns.Debug(("guide %s rejected: pack %s is not registered"):format(id, packId))
		return false, "pack not registered"
	end
	if not accepted(r) then
		ns.Debug(("guide %s dropped: pack %s was not loaded"):format(id, packId))
		return false, "pack " .. r.status
	end
	if not ownsId(packId, id) then
		local message = (L["Guide %s was refused: its id must start with %s."]):format(escape(id), prefixOf(packId))
		problem(r, "guide-refused", message, id)
		return false, message
	end
	local held = guides[id]
	if held and held.pack ~= packId then
		local message = (L["Guide %s was refused: %s already holds that id."]):format(escape(id), escape(tostring(held.pack)))
		problem(r, "guide-refused", message, id)
		return false, message
	end
	local err = validate(def)
	if err then
		problem(r, "guide-refused", (L["Guide %s was refused: %s."]):format(escape(id), escape(err)), id)
		return false, err
	end
	local deferred = rawget(def, "steps") == nil
	if not deferred then
		Own.stepImages(def.steps, r)
		Own.packedGoals(def.steps)
	end
	ns.GuideTexts.Prepare(def, not (r.addon and not loaded[r.addon]))
	escapeTree(def, {}, DEFERRED_SKIP)
	if deferred then setmetatable(def, Own.DEFERRED) end
	if not guides[id] then
		order[#order + 1] = id
		r.guides[#r.guides + 1] = id
		r.guideCount = #r.guides
	end
	guides[id] = def
	local h = {}
	for k, v in pairs(def) do
		if k ~= "steps" and k ~= "stepsSrc" then h[k] = v end
	end
	h.stepCount = deferred and def.stepCount or #def.steps
	headers[id] = h
	return true
end

function ns.RegisterMapFrames(frames, packId)
	if type(frames) ~= "table" then return end
	local era = frames.era
	if type(era) ~= "table" then return end
	if loadingRefused and loadingRefused.id == packId then
		ns.Debug("RegisterMapFrames: pack", tostring(packId), "was refused")
		return
	end
	local ours = packId == nil or packId == "guides"
	if not ours then
		local r = packs[packId]
		if not (r and accepted(r)) then
			ns.Debug("RegisterMapFrames: pack not registered", tostring(packId))
			return
		end
	end
	for map, b in pairs(era) do
		if type(b) == "table" and isNum(b.c) and isNum(b.left) and isNum(b.right) and isNum(b.top) and isNum(b.bottom) then
			local key = tonumber(map) or map
			if ours then
				ns.MapFrames.era[key] = b
				ourFrames[key] = true
			elseif not ourFrames[key] then
				ns.MapFrames.era[key] = b
			else
				ns.Debug("RegisterMapFrames: pack", packId, "differs from ours for map", tostring(map))
			end
		else
			ns.Debug("RegisterMapFrames: bad bounds for map", tostring(map))
		end
	end
end

local function packState(id)
	local db = NolvusDB
	local all = type(db) == "table" and db.packs
	local p = type(all) == "table" and all[id]
	return type(p) == "table" and p or nil
end

function Guides.PackShown(id)
	local r = packs[id]
	if r and r.internal then return true end
	local p = packState(id)
	return not (p and p.off)
end
local packShown = Guides.PackShown

local function packVisible(r)
	return accepted(r) and packShown(r.id)
end

local function visible(g)
	local r = packs[g.pack]
	return r ~= nil and packVisible(r)
end

local function syncStatus(r)
	if accepted(r) then r.status = packShown(r.id) and "on" or "off" end
	return r
end

function Guides.SetPackShown(id, shown)
	if type(id) ~= "string" or (packs[id] and packs[id].internal) then return end
	shown = shown and true or false
	if packShown(id) == shown then return end
	local db = ns.DB()
	if type(db.packs) ~= "table" then db.packs = {} end
	if shown then
		local p = db.packs[id]
		if type(p) == "table" then
			p.off = nil
			if next(p) == nil then db.packs[id] = nil end
		end
	else
		if type(db.packs[id]) ~= "table" then db.packs[id] = {} end
		db.packs[id].off = true
	end
	if packs[id] then syncStatus(packs[id]) end
	ns.Fire("PACKS_CHANGED", id)
end

function Guides.Pack(id)
	if id == nil then return nil end
	local r = packs[id]
	if r then return syncStatus(r) end
	for i = 1, #records do
		if records[i].id == id then return syncStatus(records[i]) end
	end
	return nil
end

function Guides.Packs()
	local out = {}
	for i = 1, #records do
		if not (records[i].internal or records[i].imported) then out[#out + 1] = syncStatus(records[i]) end
	end
	table.sort(out, function(a, b)
		if a.official ~= b.official then return a.official end
		local ta, tb = (a.title or a.id):lower(), (b.title or b.id):lower()
		if ta ~= tb then return ta < tb end
		if a.id ~= b.id then return a.id < b.id end
		return tostring(a.addon) < tostring(b.addon)
	end)
	return out
end

function Guides.ProblemCount()
	local n = 0
	for _, r in ipairs(Guides.Packs()) do n = n + #r.problems end
	return n
end

local installed = {}

local function meta(addon, field)
	local v = C_AddOns.GetAddOnMetadata(addon, field)
	return type(v) == "string" and v ~= "" and v or nil
end

local function registeredBy(addon)
	for i = 1, #records do
		local r = records[i]
		if r.addon == addon and r ~= installed[addon] then return r end
	end
end

local function forget(r)
	for i = #records, 1, -1 do
		if records[i] == r then table.remove(records, i) end
	end
end

local function noGuides(r)
	r.status = "broken"
	r.reason = L["Registered no guides."]
	if not r.noGuides then
		r.noGuides = true
		problem(r, "no-guides", r.reason)
	end
end

local function fromToc(r, name, reason, enabled)
	local title = meta(name, "Title")
	if title then title = title:gsub("^Nolvus Guides Community: ", ""):gsub("^Nolvus Guides Pack: ", "") end
	r.title = escape(title or name)
	for key, field in pairs({ author = "Author", version = "Version", license = "X-License", website = "X-Website" }) do
		local v = meta(name, field)
		r[key] = v and escape(v) or nil
	end
	r.format = tonumber(meta(name, "X-Nolvus-Format"))
	local needs = meta(name, "X-Nolvus-Needs")
	r.needs = needs and escape(needs) or nil
	r.reason = nil
	if r.format and not Guides.FORMATS[r.format] then
		r.status = "too-new"
		r.reason = tooNewReason(r.needs)
	elseif reason == "DISABLED" or not enabled then
		r.status = "disabled"
	elseif not C_AddOns.IsAddOnLoaded(name) then
		r.status = "not-loaded"
		local text = type(reason) == "string" and reason ~= "" and (_G["ADDON_" .. reason] or reason) or nil
		r.reason = text and escape(text) or nil
	else
		noGuides(r)
	end
end

function Guides.ScanInstalled()
	local A = C_AddOns
	if not (A and A.GetNumAddOns and A.GetAddOnInfo and A.GetAddOnMetadata and A.IsAddOnLoaded) then return end
	local C = ns.Compat
	local player = C.Readable(UnitGUID and UnitGUID("player")) or C.Readable(UnitName and UnitName("player")) or nil
	for i = 1, A.GetNumAddOns() do
		local name, _, _, _, reason = A.GetAddOnInfo(i)
		local id = type(name) == "string" and meta(name, "X-Nolvus-Pack") or nil
		if id then
			local r = registeredBy(name)
			if r then
				if installed[name] then
					forget(installed[name])
					installed[name] = nil
				end
				if accepted(r) and r.guideCount == 0 then noGuides(r) end
			else
				r = installed[name]
				if not r then
					r = newRecord({ id = id }, name)
					installed[name] = r
				end
				local enabled = true
				if A.GetAddOnEnableState then
					local ok, state = pcall(A.GetAddOnEnableState, name, player)
					enabled = not (ok and state == 0)
				end
				fromToc(r, name, reason, enabled)
			end
		end
	end
end

local GuideTexts = ns.GuideTexts
local loggedIn = false

local function relocalise(packId)
	local changed = false
	for id, def in pairs(guides) do
		if (packId == nil or def.pack == packId) and GuideTexts.Refresh(def) then
			changed = true
			local h = headers[id]
			if h then
				for _, k in ipairs(GuideTexts.GUIDE_FIELDS) do h[k] = def[k] end
			end
		end
	end
	for _, r in ipairs(records) do
		if (packId == nil or r.id == packId) and r.english then
			if r.english.title then r.title = escape(GuideTexts.PackText(r.id, r.english.title)) end
			if r.english.notes then r.notes = escape(GuideTexts.PackText(r.id, r.english.notes)) end
		end
	end
	if changed and loggedIn then ns.Fire("GUIDES_REGISTERED") end
end

local FACTIONS = { "Alliance", "Horde" }
local partsWaiting = {}

local function loadParts(name)
	local faction = ns.Compat.GetPlayerFaction()
	if not faction and not loggedIn then
		partsWaiting[name] = true
		return
	end
	partsWaiting[name] = nil
	for _, f in ipairs(FACTIONS) do
		if not faction or f == faction then
			local _, reason = ns.Data.Pack(name .. "_" .. f)
			if reason == "combat" then partsWaiting[name] = true end
		end
	end
	if partsWaiting[name] or not UnitRace then return end
	local _, race = UnitRace("player")
	race = ns.Compat.Readable(race)
	if type(race) ~= "string" or race == "" then return end
	local _, reason = ns.Data.Pack(name .. "_" .. race)
	if reason == "combat" then partsWaiting[name] = true end
end

local function registering(fn)
	local before = {}
	for _, r in ipairs(records) do before[r] = #r.guides end
	local count = #order
	fn()
	if #order == count then return false end
	if loggedIn then
		ns.Fire("GUIDES_REGISTERED")
		for _, r in ipairs(records) do
			if #r.guides > (before[r] or 0) then ns.Fire("PACKS_CHANGED", r.id) end
		end
	end
	return true
end

function Own.loadFactions(faction)
	for _, r in ipairs(records) do
		if r.addon and loaded[r.addon] and accepted(r) then
			for _, f in ipairs(FACTIONS) do
				if faction == "All" or f == faction then ns.Data.Pack(r.addon .. "_" .. f) end
			end
		end
	end
end

function Guides.LoadFaction(faction)
	return registering(function() Own.loadFactions(faction) end)
end

function Guides.LoadParts(name)
	if type(name) ~= "string" or not name:find("^Nolvus_") then return false end
	return registering(function() loadParts(name) end)
end

ns.RegisterEvent("ADDON_LOADED", function(_, name)
	loadingRefused = nil
	if type(name) ~= "string" then return end
	loaded[name] = true
	for _, r in ipairs(records) do
		if r.addon == name and accepted(r) then loadParts(name) end
	end
	if not ns.Names.Localised() then return end
	for _, r in ipairs(records) do
		if r.addon == name and accepted(r) then
			GuideTexts.Load(name)
			relocalise(r.id)
		end
	end
end)

ns.On("NAMES_LOADED", function() relocalise(nil) end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	for _, addon in ipairs(GuideTexts.Pending()) do
		if GuideTexts.Load(addon) == "loaded" then
			for _, r in ipairs(records) do
				if r.addon == addon and accepted(r) then relocalise(r.id) end
			end
		end
	end
	if next(partsWaiting) then
		registering(function()
			for name in pairs(partsWaiting) do loadParts(name) end
		end)
	end
end)

---------------------------------------------------------------------------
-- Queries (guides of hidden packs are left out)
---------------------------------------------------------------------------

function Guides.Get(id)
	local g = id and guides[id]
	if g and visible(g) then return g end
	return nil
end

function Guides.List()
	local out = {}
	for i = 1, #order do
		local g = guides[order[i]]
		if visible(g) then out[#out + 1] = headers[order[i]] end
	end
	return out
end

local startOf = setmetatable({}, { __mode = "k" })
local function guideStart(g)
	local p = startOf[g]
	if p == nil then
		p = false
		for _, step in ipairs(g.steps) do
			for _, goal in ipairs(step.goals) do
				if goal.map and goal.x and goal.y then
					p = { map = goal.map, x = goal.x, y = goal.y, f = goal.f }
					break
				end
			end
			if p then break end
		end
		startOf[g] = p
	end
	return p or nil
end
Guides.Start = guideStart

function Guides.OfferedBy(id)
	local out = {}
	local E = ns.Engine
	for i = 1, #order do
		local g = guides[order[i]]
		if g.nextChoices and visible(g) then
			for _, c in ipairs(g.nextChoices) do
				if c == id then
					if not (E and E.RouteOffered) or E.RouteOffered(g.id, id) then out[#out + 1] = g end
					break
				end
			end
		end
	end
	return out
end

local function hasLeveling(r)
	for _, id in ipairs(r.guides) do
		local g = guides[id]
		if g and (g.category == nil or g.category == "Leveling") then return true end
	end
	return false
end

local function canSuggest(id)
	if id == "guides" then return true end
	if id == "leveling" then return packs[id] ~= nil end
	local r = type(id) == "string" and packs[id]
	return r and not r.internal and not r.imported and packVisible(r) and hasLeveling(r) or false
end

function Guides.SuggestSources()
	local out = { "guides" }
	for _, r in ipairs(Guides.Packs()) do
		if r.id ~= "guides" and packs[r.id] == r and canSuggest(r.id) then out[#out + 1] = r.id end
	end
	return out
end

function Guides.SuggestSource()
	local from = ns.Get and ns.Get("behavior.suggestFrom")
	if (from == nil or from == "guides") and packs.leveling then return "leveling" end
	if type(from) == "string" and canSuggest(from) then return from end
	return packs.leveling and "leveling" or "guides"
end

local TRAVEL_TIE = 120

local function less(a, b)
	for i = 1, #a do
		if a[i] ~= b[i] then return a[i] < b[i] end
	end
	return false
end

local function rank(packId, player, here, zone)
	local r = packs[packId]
	if not (r and packVisible(r)) then return {}, nil end
	if packId == "leveling" and ns.Leveling then return ns.Leveling.Rank(player) end
	local level = player.level or 1
	local fitting, best, bestKey = {}, nil, nil
	for i, id in ipairs(r.guides) do
		local g = guides[id]
		if (g.category == nil or g.category == "Leveling") and guideMatches(g, player) then
			local lo, hi = g.minLevel or 1, g.maxLevel or g.minLevel or 1
			if hi < lo then hi = lo end
			if level >= lo and level <= hi then
				local specific = ((g.races and #g.races > 0) or (g.classes and #g.classes > 0)) and 0 or 1
				local inZone = ((here and g.zone == here.map) or (zone and g.zoneName == zone)) and 0 or 1
				local band = math.huge
				local start = here and guideStart(g)
				if start then
					local cost = ns.TravelCost(here, start)
					if cost then band = math.floor(cost / TRAVEL_TIE) end
				end
				fitting[#fitting + 1] = { id = g.id, key = { inZone, band, specific, hi - lo, lo, i } }
			elseif #fitting == 0 then
				local key = lo > level and { 1, lo - level, hi - lo, i } or { 2, level - hi, hi - lo, i }
				if not bestKey or less(key, bestKey) then best, bestKey = g.id, key end
			end
		end
	end
	table.sort(fitting, function(a, b) return less(a.key, b.key) end)
	local out = {}
	for i = 1, #fitting do out[i] = fitting[i].id end
	return out, best
end

function Guides.Suggestions()
	local player = ns.Compat.GetPlayerInfo()
	local here = ns.PlayerPoint()
	local zone = ns.Compat.GetZoneText()
	local source = Guides.SuggestSource()
	local fitting, best = rank(source, player, here, zone)
	if #fitting > 0 then return fitting end
	if source ~= "guides" then
		local ours, oursBest = rank("guides", player, here, zone)
		if #ours > 0 then return ours end
		best = oursBest or best
	end
	return { best }
end

function Guides.Suggest()
	return Guides.Suggestions()[1]
end

function Guides.DropImported(id)
	local g = type(id) == "string" and guides[id]
	if not (g and g.pack == "imported") then return false end
	guides[id], headers[id] = nil, nil
	for i = #order, 1, -1 do
		if order[i] == id then table.remove(order, i) end
	end
	local r = packs.imported
	for i = #r.guides, 1, -1 do
		if r.guides[i] == id then table.remove(r.guides, i) end
	end
	r.guideCount = #r.guides
	return true
end

local retired = {}

function ns.RetireGuides(packId, list)
	if type(packId) ~= "string" or type(list) ~= "table" then return end
	for _, id in ipairs(list) do
		if type(id) == "string" then retired[id] = packId end
	end
end

function Guides.IsRetired(id)
	return retired[id] ~= nil
end

local bakedLegs = {}

function ns.RegisterLegs(packId, grid, list)
	if type(packId) ~= "string" or type(grid) ~= "string" or type(list) ~= "table" or not packs[packId] then return end
	local mine = ns.Compat and ns.Compat.GetPlayerFaction and ns.Compat.GetPlayerFaction()
	mine = mine and mine:lower()
	for id, steps in pairs(list) do
		local g = type(id) == "string" and guides[id]
		local side = g and type(g.faction) == "string" and g.faction:lower()
		if g and type(steps) == "table" and ownsId(packId, id) and not (mine and side and side ~= mine) then
			local kept = {}
			for s, leg in pairs(steps) do
				if type(s) == "number" and type(leg) == "string" then kept[s] = leg end
			end
			bakedLegs[id] = kept
		end
	end
end

function Guides.Legs(id)
	return bakedLegs[id]
end

function Guides.Successor(id)
	if not retired[id] or guides[id] then return nil end
	local fitting, best = rank(retired[id], ns.Compat.GetPlayerInfo(), ns.PlayerPoint(), ns.Compat.GetZoneText())
	return fitting[1] or best
end

function Guides.FirstGuide()
	local p = {}
	for k, v in pairs(ns.Compat.GetPlayerInfo()) do p[k] = v end
	local source = Guides.SuggestSource()
	if source ~= "leveling" then p.level = 1 end
	local fitting = rank(source, p, nil, nil)
	if #fitting == 0 and source ~= "guides" then fitting = rank("guides", p, nil, nil) end
	return fitting[1]
end

function Own.loadForSaved()
	local s = ns.CharState and ns.CharState()
	if type(s) ~= "table" then return end
	local function absent(id)
		if type(id) ~= "string" or guides[id] or retired[id] then return false end
		for _, r in ipairs(records) do
			if r.addon and accepted(r) and ownsId(r.id, id) then return true end
		end
		return false
	end
	local missing = absent(s.guide)
	for _, id in ipairs(type(s.tabs) == "table" and s.tabs or {}) do missing = missing or absent(id) end
	if missing then Own.loadFactions("All") end
end

ns.OnLogin(function()
	loggedIn = true
	if ns.Access and ns.Access.Evaluate then ns.Access.Evaluate() end
	if ns.Modules and ns.Modules.Retry then ns.Modules.Retry() end
	for name in pairs(partsWaiting) do loadParts(name) end
	Own.loadForSaved()
	Guides.ScanInstalled()
	if ns.Import then ns.Import.Load() end
	if ns.Studio then ns.Studio.Load() end
	ns.Fire("GUIDES_REGISTERED")
end)
