


































local ADDON, ns = (...), NolvusQuests
local QoL = ns.QoL

local ClassQuests = {}
QoL.ClassQuests = ClassQuests

local L = ns.L
local max, tonumber, gmatch, match = math.max, tonumber, string.gmatch, string.match


ClassQuests.ELITE_MARGIN = 2

ClassQuests.QUEST_MARGIN = 1

local LONG_QUESTS, LONG_ZONES = 5, 3

local MOBS_ABOVE = 5


local MAX_LEVEL = 63

local function offered()
	local flags = ns.CharState().flags
	if type(flags.classOffered) ~= "table" then flags.classOffered = {} end
	return flags.classOffered
end


local function underWay(g)
	local C = ns.Compat
	for _, step in ipairs(g.steps or {}) do
		for _, goal in ipairs(step.goals or {}) do
			local q = goal.quest
			if q and (C.IsOnQuest(q) or C.IsQuestCompleted(q)) then return true end
		end
	end
	return false
end




local function real(lvl) return lvl and lvl <= MAX_LEVEL and lvl or nil end
local function spotLevel(goal)
	local top = real(tonumber(rawget(goal, "lvl"))) or 0
	local packed = rawget(goal, "spotsPacked")
	if type(packed) == "string" then
		for spot in gmatch(packed, "[^;]+") do
			local lvl = real(tonumber(match(spot, "^[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,([^,]*)")))
			if lvl and lvl > top then top = lvl end
		end
	elseif type(rawget(goal, "spots")) == "table" then
		for _, spot in ipairs(goal.spots) do
			local lvl = real(tonumber(spot.lvl))
			if lvl and lvl > top then top = lvl end
		end
	end
	return top
end

local function applies(only, player)
	if type(only) ~= "table" then return true end
	local G = ns.Guides
	if not (G and G.Matches) then return true end
	local ok, yes = pcall(G.Matches, only, player)
	return not ok or yes
end






function ClassQuests.Heads(g, player)
	local quests, maps, conts = {}, {}, {}
	local h = { quests = 0, zones = 0, continents = 0, escort = false, mobMax = 0 }
	local C = ns.Compat
	for _, step in ipairs(g.steps or {}) do
		if applies(step.only, player) then
			for _, goal in ipairs(step.goals or {}) do
				if not goal.optional and applies(goal.only, player) then
					if goal.t == "accept" and goal.quest and not quests[goal.quest] then
						quests[goal.quest] = true
						h.quests = h.quests + 1
						if h.quests == 1 then
							local Lv = ns.Levels
							h.firstLevel = tonumber(goal.qlvl) or (Lv and Lv.QuestLevel and Lv.QuestLevel(goal.quest, g)) or nil
						end
					end
					local m = tonumber(goal.map)
					if m and not maps[m] then
						maps[m] = true
						h.zones = h.zones + 1
						local c = C and C.GetContinentMap and C.GetContinentMap(m)
						if c and not conts[c] then
							conts[c] = true
							h.continents = h.continents + 1
						end
					end
					if goal.escort == true then h.escort = true end
					if goal.t == "kill" or goal.t == "collect" then
						local lvl = spotLevel(goal)
						local grp = goal.group
						if type(grp) == "table" and grp.kind == "elite" then
							local e = tonumber(grp.lvl) or (lvl > 0 and lvl) or nil
							if e then
								h.eliteMin = h.eliteMin and math.min(h.eliteMin, e) or e
								h.eliteMax = h.eliteMax and max(h.eliteMax, e) or e
								lvl = max(lvl, e)
							end
						end
						h.mobMax = max(h.mobMax, lvl)
					end
				end
			end
		end
	end
	return h
end



function ClassQuests.HeadsLine(h, g)
	local parts = {}
	if h.quests >= LONG_QUESTS or h.zones >= LONG_ZONES or h.continents >= 2 then
		if h.continents >= 2 then
			parts[#parts + 1] = string.format(L["Long chain: %d quests across %d zones on %d continents"], h.quests, h.zones, h.continents)
		else
			parts[#parts + 1] = string.format(L["Long chain: %d quests across %d zones"], h.quests, h.zones)
		end
	end
	if h.escort then parts[#parts + 1] = L["an escort"] end
	if h.eliteMax then
		local range = h.eliteMin < h.eliteMax and (h.eliteMin .. "-" .. h.eliteMax) or tostring(h.eliteMax)
		parts[#parts + 1] = string.format(L["elite mobs at %s: bring a group"], range)
	elseif h.mobMax > 0 and h.mobMax >= (tonumber(g and g.minLevel) or 0) + MOBS_ABOVE then
		parts[#parts + 1] = string.format(L["mobs up to level %d"], h.mobMax)
	end
	if #parts == 0 then return nil end
	return table.concat(parts, " \194\183 ")
end



local function tooHard(h, level)
	if h.firstLevel and level < h.firstLevel - ClassQuests.QUEST_MARGIN then return true end
	return h.eliteMax ~= nil and level < h.eliteMax - ClassQuests.ELITE_MARGIN
end




function ClassQuests.Prompted(id)
	local list = ns.ClassQuestList
	return not (list and list.OptionalGuide and list.OptionalGuide(id))
end


local pending

function ClassQuests.Ready()
	local G, E, C = ns.Guides, ns.Engine, ns.Compat
	if not (G and G.List and G.Get and G.GuideMatches and E and E.StartGate and E.GetGuideState and E.Outgrown) then return {} end
	local ok, player = pcall(C.GetPlayerInfo)
	if not (ok and type(player) == "table") then return {} end
	local level = player.level or 1
	local seen = offered()
	local out = {}
	for _, h in ipairs(G.List()) do
		local v = seen[h.id]
		local due = v == nil or (type(v) == "number" and level > v)
		if h.category == "Class" and due and ClassQuests.Prompted(h.id) and G.GuideMatches(h, player) and E.GetGuideState(h.id) == "new" then

			local _, fresh = G.Peek(h.id)
			local g = G.Get(h.id)
			if g and not E.StartGate(h.id) and not underWay(g) and not tooHard(ClassQuests.Heads(g, player), level) and not E.Outgrown(g, player) then out[#out + 1] = g end
			G.Unpeek(h.id, fresh)
		end
	end
	return out
end

function ClassQuests.Check()
	if not ns.Get("behavior.offerClassQuests") or pending then return end
	local g = ClassQuests.Ready()[1]
	if not g then return end
	pending = g.id
	local ok, player = pcall(ns.Compat.GetPlayerInfo)
	local _, fresh = ns.Guides.Peek(g.id)
	local heads = ClassQuests.HeadsLine(ClassQuests.Heads(g, ok and type(player) == "table" and player or {}), g)
	ns.Guides.Unpeek(g.id, fresh)
	ns.Fire("CLASS_QUEST_READY", { guideId = g.id, title = g.title or g.id, heads = heads, why = g.why })
end



function ClassQuests.Resolve(id, later)
	if id then
		local level = 1
		local ok, player = pcall(ns.Compat.GetPlayerInfo)
		if ok and type(player) == "table" then level = player.level or 1 end
		offered()[id] = later and level or true
	end
	pending = nil
	ClassQuests.Check()
end






ns.RegisterEvent("PLAYER_LEVEL_UP", function()
	ns.After(1, function() ns.SafeCall(ClassQuests.Check) end)
end)


ns.RegisterEvent("QUEST_TURNED_IN", function()
	ns.After(1, function() ns.SafeCall(ClassQuests.Check) end)
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	ns.After(3, function() ns.SafeCall(ClassQuests.Check) end)
end)
