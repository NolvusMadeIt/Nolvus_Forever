






















local ADDON, ns = (...), NolvusQuests
local Dungeons = ns.Dungeons

Dungeons.TAKE_AHEAD = 10
Dungeons.TAKE_ROOM = 5

local SIDE = { Alliance = "A", Horde = "H" }
local cache, cacheLevel

local function dirty() cache = nil end
ns.RegisterEvent("QUEST_ACCEPTED", dirty)
ns.RegisterEvent("QUEST_TURNED_IN", dirty)
ns.RegisterEvent("QUEST_REMOVED", dirty)
ns.RegisterEvent("PLAYER_LEVEL_UP", dirty)

local function open(id)
	local C = ns.Compat
	return not (C.IsOnQuest(id) or C.IsQuestCompleted(id))
end

local function build(level)
	local out, seen = {}, {}
	local side = SIDE[UnitFactionGroup("player") or ""]
	if not (side and Dungeons.IsEnabled() and Dungeons.PickupPlan and Dungeons.PreDone) then return out end
	local from = ns.PlayerPoint()
	for _, d in ipairs(Dungeons.List()) do
		local floor = d.floor or d.minLevel
		if d.kind == "dungeon" and floor and floor <= level + Dungeons.TAKE_AHEAD and not (d.maxLevel and level > d.maxLevel)
			and (d.quests and d.quests[side] or 0) > 0 and not (Dungeons.EnemyCapital and Dungeons.EnemyCapital(d.key, side)) then
			local plan = Dungeons.PickupPlan(d.key)
			for _, t in ipairs(plan and plan.take or {}) do

				local id, rec, giver, first
				for _, r in ipairs(t.pre or {}) do
					if open(r.id) then
						first = r
						break
					end
				end
				if first then
					id, rec = first.id, first
					if Dungeons.PreDone(first) then giver = Dungeons.Giver({ id = id }, from, first) end
				else
					id, rec, giver = t.quest.id, t.rec, t.giver
				end
				local lowest = (rec and rec.minLevel) or (not first and t.quest.minLevel) or 1
				if giver and giver.kind ~= "drop" and giver.map and giver.x and giver.y and lowest <= level and not seen[id] and open(id) then
					seen[id] = true
					out[#out + 1] = { quest = id, title = (rec and rec.title) or (not first and t.quest.title) or nil, key = d.key, name = d.name,
						minLevel = d.minLevel, maxLevel = d.maxLevel, giver = giver, forQuest = first and t.quest or nil }
				end
			end
		end
	end
	return out
end

function Dungeons.TakeNow(level)
	if type(level) ~= "number" then return {} end
	if not cache or cacheLevel ~= level then
		local ok, got = pcall(build, level)
		cache, cacheLevel = ok and got or {}, level
	end
	return cache
end
