



local ADDON, ns = (...), NolvusQuests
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






local SIDES = { alliance = "Alliance", horde = "Horde" }
function Guides.OtherFaction(g, player)
	local side = type(g) == "table" and type(g.faction) == "string" and SIDES[g.faction:lower()]
	local mine = type(player) == "table" and type(player.faction) == "string" and SIDES[player.faction:lower()]
	if side and mine and side ~= mine then return side end
	return nil
end






function Guides.Levels(g, faction)
	if type(g) ~= "table" then return nil, nil end
	local by = g.factionLevels
	local r = by and by[faction or ns.Compat.GetPlayerFaction() or ""]
	if r then return r.min, r.max end
	return g.minLevel, g.maxLevel
end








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






function ns.TravelCost(from, to, coarse)
	local nav = ns.Nav
	local estimate = coarse and from == nil and nav and nav.EstimateTravelCoarse
	if estimate then
		local ok, s = pcall(estimate, to)
		if ok and type(s) == "number" then return s end
	elseif nav and nav.EstimateTravel then
		local ok, s = pcall(nav.EstimateTravel, from, to)
		if ok and type(s) == "number" then return s end
	end
	from = from or ns.PlayerPoint()
	if not from then return nil end
	return directTravelCost(from, to)
end


function ns.PlayerPoint()
	local map, x, y = ns.Compat.GetPlayerMapPosition()
	if not map then return nil end
	return { map = map, x = x, y = y }
end





local function isNum(v) return type(v) == "number" end
local function isStr(v) return type(v) == "string" and v ~= "" end

local function isSpecs(v)
	if type(v) ~= "table" or #v < 2 then return false end
	for i = 1, #v do
		if not isNum(v[i]) then return false end
	end
	return true
end


local REQUIRED = {
	accept = { quest = isNum, title = isStr },
	turnin = { quest = isNum, title = isStr },
	complete = { quest = isNum, title = isStr },
	abandon = { quest = isNum, title = isStr },
	destroy = { item = isNum, itemName = isStr },
	deposit = { item = isNum, itemName = isStr },
	equip = { item = isNum, itemName = isStr },
	kill = { target = isStr },
	collect = { item = isNum, itemName = isStr },
	["goto"] = {},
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

	auction = { item = isNum, itemName = isStr },
	vendor = {},
	level = { level = isNum },
	money = { money = isNum },
	task = { text = isStr },
	note = { text = isStr },
	skill = { skill = isStr, level = isNum },
	learn = { spell = isNum, spellName = isStr },

	spec = { spell = isNum, spellName = isStr, specs = isSpecs },
	cast = { spell = isNum, spellName = isStr },
	buff = { spell = isNum, spellName = isStr },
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
	goalNumbers = { "skillLine", "untilSkill", "yellow", "grey", "criteria", "level", "profLine", "profRank", "lvl", "grind", "limit", "xp", "upto" },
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
		elseif k == "spec" then

			if not (isNum(p.spell) and isSpecs(p.specs)) then return false end
		elseif k == "taxi" then

			if not (isStr(p.name) and (p.node == nil or isNum(p.node))) then return false end
		elseif k == "buff" then

			if not isNum(p.spell) then return false end
		elseif k == "rep" then

			if not (isNum(p.faction) and isNum(p.standing) and p.standing >= 1 and p.standing <= 8) then return false end
			if p.points ~= nil and not (isNum(p.points) and p.points >= 1) then return false end
		elseif k == "equipped" then

			if not isNum(p.item) then return false end
		elseif k == "indoors" then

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


Own.POINT = { __index = function(p, k)
	if k == "x" then return p[1] elseif k == "y" then return p[2] elseif k == "z" then return p[3] elseif k == "r" then return 0 end
end }




function Own.unpackSpots(s)
	local out = {}
	for rec in gmatch(s, "[^;]+") do
		local i, x, y, z, r, n, alt, lvl = 0
		for f in gmatch(rec .. ",", "([^,]*),") do
			i = i + 1
			if f ~= "" then
				if i == 6 then
					alt = true
				else
					local v = tonumber(f)
					if not v then return nil end
					if i == 1 then x = v elseif i == 2 then y = v elseif i == 3 then z = v elseif i == 4 then r = v elseif i == 5 then n = v else lvl = v end
				end
			end
		end
		local spot
		if r == 0 then
			spot = setmetatable(z and { x, y, z } or { x, y }, Own.POINT)
		else
			spot = { x = x, y = y, r = r }
			if z then spot.z = z end
			if n then spot.n = n end
		end
		if alt then spot.alt = alt end
		if lvl then spot.lvl = lvl end
		out[#out + 1] = spot
	end
	return out
end


Own.spotsShared = {}
local WEAK_VALUES = { __mode = "v" }

local function sharedSpots(goal)
	local m = rawget(goal, "map") or 0
	local byMap = Own.spotsShared[m]
	if not byMap then
		byMap = {}
		Own.spotsShared[m] = byMap
	end
	local f = rawget(goal, "f") or "l"
	local lists = byMap[f]
	if not lists then
		lists = setmetatable({}, WEAK_VALUES)
		byMap[f] = lists
	end
	return lists
end

Own.PACKED = { __index = function(goal, k)
	if k ~= "spots" then return nil end
	local s = rawget(goal, "spotsPacked")
	if not s then return nil end
	local lists = sharedSpots(goal)
	local spots = lists[s] or Own.unpackSpots(s)
	if spots then
		lists[s] = spots
		rawset(goal, "spots", spots)
	end
	return spots
end }


function Own.packedGoals(steps)
	for _, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			if rawget(goal, "spotsPacked") ~= nil and getmetatable(goal) == nil then setmetatable(goal, Own.PACKED) end
		end
	end
end










Guides.AnyTrainer = setmetatable({}, { __mode = "k" })
function Own.trainZones(steps, r)
	if r and Guides.RESERVED[r.id] and not r.imported then return end
	for _, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			if goal.t == "train" and goal.class and rawget(goal, "zone") ~= nil then Guides.AnyTrainer[goal] = true end
		end
	end
end

local function checkGoal(goal)
	if type(goal) ~= "table" then return "not a table" end
	local rules = REQUIRED[goal.t]
	if not rules then return "unknown verb " .. tostring(goal.t) end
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

	local w = goal.gather
	if w ~= nil and (goal.t ~= "collect" or not (w == true or (type(w) == "table" and (w.skill == nil or isStr(w.skill))
		and (w.skillLine == nil or isNum(w.skillLine)) and (w.rank == nil or isNum(w.rank)) and (w.min == nil or isNum(w.min))
		and (w.max == nil or isNum(w.max))))) then
		return "bad gather"
	end
	if goal.text ~= nil and type(goal.text) ~= "string" then return "bad text" end
	if goal.currentLog ~= nil and (goal.currentLog ~= true or goal.t ~= "turnin") then return "bad currentLog" end
	if goal.t == "rep" and (goal.standing < 1 or goal.standing > 8) then return "standing outside 1-8" end

	if goal.either ~= nil and goal.either ~= true then return "bad either" end

	if goal.lure ~= nil and not (goal.lure == true and goal.t == "use") then return "bad lure" end

	if goal.points ~= nil and not (goal.t == "rep" and isNum(goal.points) and goal.points >= 1) then return "bad points" end
	if goal.off ~= nil and not ((goal.t == "buff" or goal.t == "equip") and goal.off == true) then return "bad off" end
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
	if goal.t == "goto" and type(goal.candidates) ~= "table" and not (isNum(goal.map) and isNum(goal.x) and isNum(goal.y)) then
		return "goto needs map, x, y"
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

	if goal.fromNpcsAt ~= nil and not (isStr(goal.fromNpcsAt) and goal.fromNpcsAt:find("^[%d,;]*$")) then return "bad fromNpcsAt" end

	if goal.carriedTo ~= nil and not isStr(goal.carriedTo) then return "bad carriedTo" end
	for _, key in ipairs(KEYS.goalRanks) do
		if goal[key] ~= nil and not isNum(goal[key]) and not isStr(goal[key]) then return "bad " .. key end
	end
	if goal.pre ~= nil and type(goal.pre) ~= "table" then return "bad pre" end
	if goal.preAll ~= nil and type(goal.preAll) ~= "table" then return "bad preAll" end
	if goal.closedBy ~= nil and type(goal.closedBy) ~= "table" then return "bad closedBy" end
	if goal.crumbs ~= nil and type(goal.crumbs) ~= "table" then return "bad crumbs" end
	if goal.endNpcs ~= nil and type(goal.endNpcs) ~= "table" then return "bad endNpcs" end
	if goal.parent ~= nil and not isNum(goal.parent) then return "bad parent" end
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


function Own.levelsOk(by)
	if type(by) ~= "table" then return false end
	for side, r in pairs(by) do
		if not (type(side) == "string" and SIDES[side:lower()] == side and type(r) == "table" and isNum(r.min) and isNum(r.max) and r.min <= r.max) then return false end
	end
	return true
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
	if def.factionLevels ~= nil and not Own.levelsOk(def.factionLevels) then return "bad factionLevels" end
	if def.next ~= nil and not isStr(def.next) then return "bad next" end
	if def.faction ~= nil and not isStr(def.faction) then return "bad faction" end
	if def.category ~= nil and not isStr(def.category) then return "bad category" end
	if def.kind ~= nil and not isStr(def.kind) then return "bad kind" end
	if def.pitch ~= nil and not isStr(def.pitch) then return "bad pitch" end
	if def.folder ~= nil and not isStr(def.folder) then return "bad folder" end
	if def.skillLines ~= nil then
		if type(def.skillLines) ~= "table" or #def.skillLines < 1 then return "bad skillLines" end
		for i = 1, #def.skillLines do
			if not isNum(def.skillLines[i]) then return "bad skillLines" end
		end
	end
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


	if def.sections ~= nil then
		if type(def.sections) ~= "table" then return "bad sections" end
		for i = 1, #def.sections do
			local sec = def.sections[i]
			if type(sec) ~= "table" or not (isStr(sec.skill) or isNum(sec.skillLine)) or (sec.skill ~= nil and not isStr(sec.skill))
				or (sec.skillLine ~= nil and not isNum(sec.skillLine)) or not isNum(sec.from) or not isNum(sec.to) or sec.from >= sec.to then
				return "bad section " .. i
			end
		end
	end
	if deferred then return nil end
	return Own.validateSteps(def.steps)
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
		if step.section ~= nil and not (isNum(step.section) and step.section >= 1 and step.section % 1 == 0) then return ("step %d: bad section"):format(s) end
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









Guides.FORMATS = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true }







Guides.RESERVED = { guides = true, forever = true, lookup = true, draft = true, nolvusquests = true, imported = true, ["nolvusquests-experimental"] = true }
local OFFICIAL_ADDON = "NolvusQuests_Guides"
local RESERVED_ADDON = { guides = OFFICIAL_ADDON, ["nolvusquests-experimental"] = ADDON }

local INSIDE = { ["nolvusquests-experimental"] = "Experimental" }


local function reservedAgainst(id, addon)
	return Guides.RESERVED[id] ~= nil and not (addon ~= nil and RESERVED_ADDON[id] == addon)
end







Guides.OWN_EXTRA = { ["nolvusquests-experimental"] = "behavior.experimentalGuides" }
ns.RegisterDefaults("behavior", { experimentalGuides = true })



function Own.ownExtra(r)
	return Guides.OWN_EXTRA[r.id] ~= nil and r.addon == RESERVED_ADDON[r.id]
end

local REQUIRED_META = { "addon", "title", "author", "version", "license" }
local OPTIONAL_META = { "website", "source", "notes" }

local find = string.find





function Guides.OwnsId(packId, guideId)
	if type(packId) ~= "string" or type(guideId) ~= "string" then return false end
	if packId == "guides" then return guideId:sub(1, 8) == "forever/" or guideId:sub(1, 6) == "draft/" end
	if packId == "lookup" then return guideId:sub(1, 7) == "lookup/" end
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
	return needs and (L["Needs Nolvus %s or newer."]):format(needs) or L["Needs a newer Nolvus."]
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

	local addon = meta.addon
	local r = newRecord(meta, addon)
	loadingRefused = nil
	if meta.internal then


		if Guides.RESERVED[id] or packs[id] then loadingRefused = r end
		return refuse(r, L["Only Nolvus's own Lookup pack may register as internal."])
	end
	if not validPackId(id) then
		return refuse(r, (L["Pack id %s is not valid: 2 to 32 lower-case letters, digits or hyphens, starting with a letter or digit."]):format(escape(r.id)))
	end
	if reservedAgainst(id, addon) then
		loadingRefused = r
		return refuse(r, (L["Pack id %s is reserved for Nolvus."]):format(id))
	end
	local holder = packs[id]
	if holder then
		loadingRefused = r
		return refuse(r, (L["Pack id %s is already taken by %s; %s was refused."]):format(id,
			escape(tostring(holder.addon or "?")), escape(tostring(addon or "?"))))
	end
	packs[id] = r

	if type(addon) == "string" and Own.isDemand(addon) then Own.markDemand(id, addon) end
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
	local home = r and r.addon and (r.addon == ADDON and INSIDE[r.id] and (ADDON .. "\\Engine\\" .. INSIDE[r.id]) or r.addon)
	for _, step in ipairs(steps) do
		local image = step.image
		if image then
			image.texture = home and ("Interface\\AddOns\\" .. home .. "\\" .. (image.file:gsub("/", "\\"))) or nil
		end
	end
end













Own.live = {}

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
	Own.trainZones(list, packs[def.pack])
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


function Guides.StepsDeferred(def)
	return type(def) == "table" and type(rawget(def, "stepsSrc")) == "string"
end






function Guides.Peek(id)
	local def = Guides.Get(id)
	if not def then return nil, false end
	local fresh = Guides.StepsDeferred(def) and rawget(def, "steps") == nil
	return def.steps, fresh
end

function Guides.Unpeek(id, fresh)
	local E = ns.Engine
	if fresh and not (E and E.TabIds and E.TabIds()[id]) then Guides.Release(id) end
end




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
		Own.trainZones(def.steps, r)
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
	local db = NolvusQuestsDB
	local all = type(db) == "table" and db.packs
	local p = type(all) == "table" and all[id]
	return type(p) == "table" and p or nil
end







Own.demand = {}




function Guides.PackShown(id)
	local r = packs[id]
	if r and r.internal then return true end
	local setting = Guides.OWN_EXTRA[id]
	if setting then return ns.Get(setting) ~= false end
	local p = packState(id)
	if Own.demand[id] then return p ~= nil and p.on == true end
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


	local setting = Guides.OWN_EXTRA[id]
	if setting then
		ns.Set(setting, shown)
		return
	end
	local db = ns.DB()
	if type(db.packs) ~= "table" then db.packs = {} end
	local demand = Own.demand[id] ~= nil
	if demand then

		local p = db.packs[id]
		if shown then
			if type(p) ~= "table" then
				p = {}
				db.packs[id] = p
			end
			p.on, p.off = true, nil
		elseif type(p) == "table" then
			p.on = nil
			if next(p) == nil then db.packs[id] = nil end
		end
	elseif shown then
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
	if demand and shown and Own.loadDemand(id) and ns.IsLoggedIn() then ns.Fire("GUIDES_REGISTERED") end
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
		local r = records[i]
		if not (r.internal or r.imported or Own.ownExtra(r)) then out[#out + 1] = syncStatus(r) end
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


function Own.isDemand(name)
	local f = C_AddOns and C_AddOns.IsAddOnLoadOnDemand
	if not f then return false end
	local ok, v = pcall(f, name)
	return ok and ns.Compat.Readable(v) == true
end




function Own.markDemand(id, name)
	if Own.demand[id] or reservedAgainst(id, name) then return end
	local holder = packs[id]
	if holder and holder.addon ~= name then return end
	Own.demand[id] = name
end

Own.demandFailed = {}
Own.demandWaiting = {}






Own.deferred = {}
function ns.DeferGuides(packId, fn)
	if type(packId) ~= "string" or type(fn) ~= "function" or not Guides.OWN_EXTRA[packId] then return end
	local r = packs[packId]
	if not (r and Own.ownExtra(r)) then return end
	Own.deferred[packId] = fn
	Own.demand[packId] = r.addon
end


function Guides.Deferred(id)
	return Own.deferred[id] ~= nil
end







function Own.loadDemand(id)
	local deferred = Own.deferred[id]
	if deferred then
		if not packShown(id) then return false end

		if InCombatLockdown and InCombatLockdown() then
			Own.demandWaiting[id] = true
			return false
		end
		Own.demandWaiting[id], Own.deferred[id] = nil, nil
		local count = #order
		local ok, err = pcall(deferred)
		if not ok then ns.Debug("Guides: " .. id .. ": " .. tostring(err)) end
		return #order > count
	end
	local name = Own.demand[id]
	local r = name and installed[name]
	if not r then return false end
	syncStatus(r)
	if r.status ~= "on" then return false end
	local count = #order
	local ok, reason = ns.Data.Pack(name)
	if reason == "combat" then
		Own.demandWaiting[id] = true
		return false
	end
	Own.demandWaiting[id] = nil
	if not ok then Own.demandFailed[name] = reason or "unknown" end
	Guides.ScanInstalled()
	return #order > count
end


function Own.loadDemandAll()
	local ids = {}
	for id in pairs(Own.demand) do ids[#ids + 1] = id end
	table.sort(ids)
	local came = false
	for _, id in ipairs(ids) do came = Own.loadDemand(id) or came end
	return came
end




Own.extraShown = {}
function Own.extraChanged(id)
	local shown = packShown(id)
	if not ns.IsLoggedIn() or Own.extraShown[id] == shown then return end
	Own.extraShown[id] = shown
	local r = Guides.Pack(id)
	if r then syncStatus(r) end
	if shown and Own.demand[id] and Own.loadDemand(id) then ns.Fire("GUIDES_REGISTERED") end
	ns.Fire("PACKS_CHANGED", id)
end

ns.On("SETTING_CHANGED", function(path)
	for id, key in pairs(Guides.OWN_EXTRA) do
		if path == key or path == "behavior" or path == "" then Own.extraChanged(id) end
	end
end)





ns.OnInit(function()
	local all = NolvusQuestsDB and NolvusQuestsDB.packs
	if type(all) ~= "table" then return end
	for id, key in pairs(Guides.OWN_EXTRA) do
		local p = all[id]
		if type(p) == "table" and p.off and ns.GetStored(key) == nil then ns.Set(key, false) end
		all[id] = nil
	end
end)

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







local function fromToc(r, name, reason, enabled, demand)
	local title = meta(name, "Title")
	if title then title = title:gsub("^Nolvus Community: ", ""):gsub("^Nolvus Pack: ", "") end
	r.title = escape(title or name)
	for key, field in pairs({ author = "Author", version = "Version", license = "X-License", website = "X-Website" }) do
		local v = meta(name, field)
		r[key] = v and escape(v) or nil
	end
	r.format = tonumber(meta(name, "X-Nolvus-Format"))
	local needs = meta(name, "X-Nolvus-Needs")
	r.needs = needs and escape(needs) or nil
	r.reason = nil
	local failed = Own.demandFailed[name]
	if r.format and not Guides.FORMATS[r.format] then
		r.status = "too-new"
		r.reason = tooNewReason(r.needs)
	elseif reason == "DISABLED" or not enabled then
		r.status = "disabled"
	elseif demand and not failed and not C_AddOns.IsAddOnLoaded(name) then
		r.status = packShown(r.id) and "on" or "off"
	elseif not C_AddOns.IsAddOnLoaded(name) then
		r.status = "not-loaded"
		if failed then reason = failed:upper() end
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

		local id = type(name) == "string" and not ns.Data.Folded(name) and meta(name, "X-Nolvus-Pack") or nil
		if id then
			if reason == "DEMAND_LOADED" or Own.isDemand(name) then Own.markDemand(id, name) end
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
					r.tocOnly = true
					installed[name] = r
				end
				local enabled = true
				if A.GetAddOnEnableState then
					local ok, state = pcall(A.GetAddOnEnableState, name, player)
					enabled = not (ok and state == 0)
				end
				fromToc(r, name, reason, enabled, Own.demand[id] == name)
			end
		end
	end
end








local GuideTexts = ns.GuideTexts
local loggedIn = false

local function relocalise(packId)
	local changed = false

	if packId == nil or packId == "guides" then Own.refreshExperimental() end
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
local racesCarried = {}
local partLoading






function ns.IsPlayerRace(race)
	if partLoading then racesCarried[partLoading] = true end
	local mine = UnitRace and ns.Compat.Readable((select(2, UnitRace("player"))))
	return type(mine) ~= "string" or mine == "" or mine == race
end

local function loadParts(name)
	local faction = ns.Compat.GetPlayerFaction()
	if not faction and not loggedIn then
		partsWaiting[name] = true
		return
	end
	partsWaiting[name] = nil
	for _, f in ipairs(FACTIONS) do

		if not faction or f == faction then
			partLoading = name
			local _, reason = ns.Data.Pack(name .. "_" .. f)
			partLoading = nil
			if reason == "combat" then partsWaiting[name] = true end
		end
	end
	if partsWaiting[name] or racesCarried[name] or not UnitRace then return end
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









function Guides.OtherSidePart(from, id)
	if type(from) ~= "table" or type(id) ~= "string" or guides[id] or not ownsId(from.pack, id) then return false end
	local r = packs[from.pack]
	local mine = ns.Compat.GetPlayerFaction()
	if not (r and r.addon and mine and loaded[r.addon .. "_" .. mine]) then return false end
	for _, f in ipairs(FACTIONS) do
		if f ~= mine and not loaded[r.addon .. "_" .. f] then return true end
	end
	return false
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

	if next(Own.demandWaiting) then
		local ids = {}
		for id in pairs(Own.demandWaiting) do ids[#ids + 1] = id end
		table.sort(ids)
		local came = false
		for _, id in ipairs(ids) do came = Own.loadDemand(id) or came end
		if loggedIn then
			if came then ns.Fire("GUIDES_REGISTERED") end
			for _, id in ipairs(ids) do ns.Fire("PACKS_CHANGED", id) end
		end
	end
end)





function Guides.Get(id)
	local g = id and guides[id]
	if g and visible(g) then return g end
	return nil
end




function Guides.Replace(id, g2)
	if not (guides[id] and type(g2) == "table" and g2.id == id and type(g2.steps) == "table") then return false end
	guides[id] = g2
	if headers[id] then headers[id].stepCount = #g2.steps end
	return true
end










function Guides.ReplaceSteps(id, steps)
	local def = Guides.Get(id)
	if not def then return nil, "unknown guide" end
	if def.pack == "guides" then return nil, "Nolvus's own guide" end
	if type(steps) ~= "table" or #steps == 0 then return nil, "no steps" end
	local err = Own.validateSteps(steps)
	if err then return nil, err end
	local g = {}
	for k, v in pairs(def.base or def) do
		if k ~= "steps" and k ~= "stepsSrc" and k ~= "stepCount" then g[k] = v end
	end
	g.steps, g.legs = steps, {}
	Own.stepImages(steps, packs[def.pack])
	Own.packedGoals(steps)
	ns.GuideTexts.PrepareSteps(g)
	escapeTree(steps, {}, ID_KEYS)
	Guides.Replace(id, g)
	return g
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
local function guideStart(g, player)
	player = player or ns.Compat.GetPlayerInfo()
	local who = tostring(player.race) .. "|" .. tostring(player.class) .. "|" .. tostring(player.faction)
	local mine = startOf[g]
	if not mine then
		mine = {}
		startOf[g] = mine
	end
	local p = mine[who]
	if p == nil then
		p = false
		for _, step in ipairs(g.steps) do
			if Guides.Matches(step.only, player) then
				for _, goal in ipairs(step.goals) do
					if goal.map and goal.x and goal.y and Guides.Matches(goal.only, player) then
						p = { map = goal.map, x = goal.x, y = goal.y, f = goal.f }
						break
					end
				end
			end
			if p then break end
		end
		mine[who] = p
	end
	return p or nil
end
Guides.Start = guideStart






Guides.NEVER_SUGGESTED = { ["nolvusquests-experimental"] = true }


function Guides.IsExperimental(g)
	return type(g) == "table" and g.pack ~= nil and Guides.NEVER_SUGGESTED[g.pack] == true
end




Guides.FOREVER_ZONES = { [2482] = true, [2548] = true, [2652] = true }




function Guides.InForeverZone(g)
	if type(g) ~= "table" then return false end
	return Guides.FOREVER_ZONES[g.zone] == true or Guides.IsExperimental(g)
end




function Guides.OfferedBy(id)
	local out = {}
	local E = ns.Engine
	for i = 1, #order do
		local g = guides[order[i]]
		if g.nextChoices and visible(g) and not Guides.NEVER_SUGGESTED[g.pack] then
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


















Own.experimental = {}
Own.EXP_KEYS = {
	strings = { "title", "faction", "zoneName", "pitch", "via" },
	numbers = { "minLevel", "maxLevel", "zone", "topLevel", "viaMap" },
	lists = { "races", "classes", "pros", "cons", "joins" },
	maps = { "names", "written" },
}

function Own.expPoint(p)
	if type(p) ~= "table" or not (isNum(p.map) and isNum(p.x) and isNum(p.y)) then return nil end
	return { map = p.map, x = p.x, y = p.y, f = isStr(p.f) and p.f or nil }
end




function ns.RegisterExperimental(list)
	if type(list) ~= "table" then return end
	local K = Own.EXP_KEYS
	for _, e in ipairs(list) do
		if type(e) == "table" and isStr(e.id) and isStr(e.pack) and Guides.NEVER_SUGGESTED[e.pack] and ownsId(e.pack, e.id) and isStr(e.title) then
			local def = { id = e.id, pack = e.pack, category = "Leveling" }
			for _, k in ipairs(K.strings) do if isStr(e[k]) then def[k] = e[k] end end
			for _, k in ipairs(K.numbers) do if isNum(e[k]) then def[k] = e[k] end end
			if e.factionLevels ~= nil and Own.levelsOk(e.factionLevels) then
				def.factionLevels = {}
				for side, r in pairs(e.factionLevels) do def.factionLevels[side] = { min = r.min, max = r.max } end
			end
			for _, k in ipairs(K.lists) do
				if type(e[k]) == "table" then
					local l = {}
					for _, v in ipairs(e[k]) do if isStr(v) then l[#l + 1] = v end end
					def[k] = l
				end
			end
			for _, k in ipairs(K.maps) do
				if type(e[k]) == "table" then
					local m = {}
					for t, v in pairs(e[k]) do if isStr(t) and isStr(v) then m[t] = v end end
					def[k] = m
				end
			end
			if type(e.questIds) == "table" then
				local q = {}
				for _, v in ipairs(e.questIds) do if isNum(v) then q[#q + 1] = v end end
				def.questIds = q
			end
			def.start, def.focus = Own.expPoint(e.start), Own.expPoint(e.focus)
			def.steps = {}


			ns.GuideTexts.Prepare(def, false)
			escapeTree(def, {}, ID_KEYS)
			Own.experimental[e.id] = def
		end
	end
end


function Own.refreshExperimental()
	for _, def in pairs(Own.experimental) do ns.GuideTexts.Refresh(def) end
end



function Guides.Experimental(id)
	return id and Own.experimental[id] or nil
end





function Guides.ExperimentalOffer(from, id)
	if type(from) ~= "table" or not id or Guides.NEVER_SUGGESTED[from.pack] then return false end
	local g = guides[id]
	if g then return Guides.NEVER_SUGGESTED[g.pack] == true end
	return Own.experimental[id] ~= nil
end




function Guides.ExperimentalLoadable(id)
	local e = Own.experimental[id]
	local r = e and Guides.Pack(e.pack)
	if not (r and accepted(r)) then return false end
	if r.tocOnly or Own.deferred[r.id] then return true end
	return guides[id] ~= nil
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
	local r = type(id) == "string" and packs[id]
	return r and not r.internal and not r.imported and not Guides.NEVER_SUGGESTED[id] and packVisible(r) and hasLeveling(r) or false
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
	if type(from) == "string" and canSuggest(from) then return from end
	return "guides"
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
	local level = player.level or 1
	local fitting, best, bestKey = {}, nil, nil
	for i, id in ipairs(r.guides) do
		local g = guides[id]
		if (g.category == nil or g.category == "Leveling") and guideMatches(g, player) then
			local lo, hi = Guides.Levels(g, player.faction)
			lo = lo or 1
			hi = hi or lo
			if hi < lo then hi = lo end
			if level >= lo and level <= hi then
				local specific = ((g.races and #g.races > 0) or (g.classes and #g.classes > 0)) and 0 or 1
				local inZone = ((here and g.zone == here.map) or (zone and g.zoneName == zone)) and 0 or 1
				local band = math.huge
				local start = here and guideStart(g, player)
				if start then
					local cost = ns.TravelCost(here, start)
					if cost then band = math.floor(cost / TRAVEL_TIE) end
				end



				local E = ns.Engine
				local fresh = E and E.FreshFor and E.FreshFor(g) and 1 or 0
				fitting[#fitting + 1] = { id = g.id, key = { inZone, band, fresh, specific, hi - lo, lo, i } }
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
local retiredTo = {}

function ns.RetireGuides(packId, list)
	if type(packId) ~= "string" or type(list) ~= "table" then return end
	for _, id in ipairs(list) do
		if type(id) == "string" then retired[id] = packId end
	end
	for id, to in pairs(list) do
		if type(id) == "string" and type(to) == "string" and retired[id] == packId then retiredTo[id] = to end
	end
end

function Guides.IsRetired(id)
	return retired[id] ~= nil
end






local partGuides = {}

function ns.PartGuides(packId, index)
	if type(packId) ~= "string" or type(index) ~= "table" then return end
	local kept = {}
	for k, ids in pairs(index) do
		if type(k) == "string" and type(ids) == "string" then kept[k] = ids end
	end
	partGuides[packId] = kept
end



function Own.partHas(packId, faction, id, race)
	local index = partGuides[packId]
	if not index then return false end
	local line = "\n" .. id .. "\n"
	local all = index[faction]
	if all and all:find(line, 1, true) then return true end
	for k, ids in pairs(index) do
		local f, r = k:match("^([^_]+)_(.+)$")
		if f == faction and (race == nil or r == race) and ids:find(line, 1, true) then return true end
	end
	return false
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
	local player = ns.Compat.GetPlayerInfo()
	local to = retiredTo[id]
	if to and guides[to] and not Guides.OtherFaction(guides[to], player) then return to end
	local fitting, best = rank(retired[id], player, ns.PlayerPoint(), ns.Compat.GetZoneText())
	return fitting[1] or best
end








function Guides.FollowLog(id)
	local g = id and guides[id]
	local r = g and packs[g.pack]
	if not (r and packVisible(r)) then return nil end
	local log = {}
	for _, q in ipairs(ns.Compat.GetLogQuests()) do log[q] = true end
	if next(log) == nil then return nil end
	local player = ns.Compat.GetPlayerInfo()
	local function score(guide)
		local seen, n = {}, 0
		for _, step in ipairs(guide.steps or {}) do
			for _, goal in ipairs(step.goals or {}) do
				local q = goal.quest
				if q and log[q] and not seen[q] and goal.t ~= "accept" then
					seen[q] = true
					n = n + 1
				end
			end
		end
		return n
	end
	local own, best, bestN = score(g), nil, 0
	for _, other in ipairs(r.guides) do
		local o = other ~= id and Guides.Get(other)
		if o and (o.category == nil or o.category == "Leveling") and guideMatches(o, player) then
			local n = score(o)
			if n > bestN then best, bestN = other, n end
		end
	end
	return bestN > own and best or nil
end





function Guides.FirstGuide()
	local p = {}
	for k, v in pairs(ns.Compat.GetPlayerInfo()) do p[k] = v end
	p.level = 1
	local source = Guides.SuggestSource()
	local fitting = rank(source, p, nil, nil)
	if #fitting == 0 and source ~= "guides" then fitting = rank("guides", p, nil, nil) end
	return fitting[1]
end









function Own.loadForSaved()
	local s = ns.CharState and ns.CharState()
	if type(s) ~= "table" then return end
	local mine = ns.Compat.GetPlayerFaction()
	local race = UnitRace and ns.Compat.Readable((select(2, UnitRace("player"))))
	if type(race) ~= "string" or race == "" then race = nil end
	local want, names = {}, {}
	local function need(id)
		if type(id) ~= "string" or guides[id] or retired[id] then return end
		for _, r in ipairs(records) do
			if r.addon and loaded[r.addon] and accepted(r) and ownsId(r.id, id) then
				for _, f in ipairs(FACTIONS) do
					local name = r.addon .. "_" .. f
					if f ~= mine and not want[name] and Own.partHas(r.id, f, id, race) then
						want[name] = true
						names[#names + 1] = name
					end
				end
			end
		end
	end
	need(s.guide)
	for _, id in ipairs(type(s.tabs) == "table" and s.tabs or {}) do need(id) end
	for _, name in ipairs(names) do ns.Data.Pack(name) end
end




















local GuideKinds = {}
ns.GuideKinds = GuideKinds

GuideKinds.KINDS = {
	leveling = {},
	profession = {
		parts = { xp = false, pace = false, skillBar = true, whileHereQuests = false, stillToDo = false,
			shoppingList = function(def) return not GuideKinds.GatheringOnly(def) end },
		menu = { free = false, handins = false, questLog = false },
		lead = { "trainer" },
	},
	reputation = { parts = { pace = false } },
	dungeon = { parts = { pace = false } },
	class = { parts = { pace = false } },
	collectible = { parts = { pace = false } },
	exploration = { parts = { pace = false } },
	misc = { parts = { pace = false } },
	handin = { parts = { pace = false } },
}

GuideKinds.OFF_BY_DEFAULT = { skillBar = true }
GuideKinds.BY_CATEGORY = {
	Leveling = "leveling", Professions = "profession", Reputation = "reputation", Dungeons = "dungeon", Class = "class",
	Collectibles = "collectible", Exploration = "exploration", Miscellaneous = "misc", Legacy = "misc",
}




function GuideKinds.Of(def)
	if type(def) == "string" then def = Guides.Get(def) end
	if type(def) ~= "table" then return "leveling" end
	if GuideKinds.KINDS[def.kind] then return def.kind end
	if def.category == nil then return "leveling" end
	return GuideKinds.BY_CATEGORY[def.category] or "misc"
end


function GuideKinds.Has(kind, part, def)
	local k = GuideKinds.KINDS[kind] or GuideKinds.KINDS.leveling
	local v = k.parts and k.parts[part]
	if type(v) == "function" then return v(def) and true or false end
	if v ~= nil then return v end
	return not GuideKinds.OFF_BY_DEFAULT[part]
end


function GuideKinds.Menu(kind, entry)
	local k = GuideKinds.KINDS[kind] or GuideKinds.KINDS.leveling
	return not (k.menu and k.menu[entry] == false)
end


function GuideKinds.Lead(kind)
	local k = GuideKinds.KINDS[kind] or GuideKinds.KINDS.leveling
	return k.lead or {}
end




function GuideKinds.SkillLine(def)
	if type(def) ~= "table" then return nil end
	local lines = def.skillLines
	if type(lines) == "table" and type(lines[1]) == "number" then
		return lines[1], type(lines[2]) == "number" and lines[2] or nil
	end
	for _, s in ipairs(type(def.sections) == "table" and def.sections or {}) do
		if type(s.skillLine) == "number" then return s.skillLine end
	end
	for _, step in ipairs(type(def.steps) == "table" and def.steps or {}) do
		for _, g in ipairs(step.goals or {}) do
			if type(g.skillLine) == "number" and (g.t == "skill" or g.t == "train" or g.untilSkill) then return g.skillLine end
		end
	end
	return nil
end


GuideKinds.GATHERING = { [186] = true, [182] = true, [393] = true, [356] = true }



function GuideKinds.GatheringOnly(def)
	if type(def) ~= "table" then return false end
	local lines = type(def.skillLines) == "table" and def.skillLines or nil
	if lines and #lines > 1 then
		for _, l in ipairs(lines) do
			if GuideKinds.GATHERING[l] ~= true then return false end
		end
		return true
	end
	local line = (lines and lines[1]) or GuideKinds.SkillLine(def)
	return GuideKinds.GATHERING[line] == true
end

ns.OnLogin(function()
	loggedIn = true

	for name in pairs(partsWaiting) do loadParts(name) end
	Own.loadForSaved()
	Guides.ScanInstalled()



	Own.loadDemandAll()
	for id in pairs(Guides.OWN_EXTRA) do Own.extraShown[id] = packShown(id) end



	if ns.Import then ns.Import.Load() end
	ns.Fire("GUIDES_REGISTERED")
end)
