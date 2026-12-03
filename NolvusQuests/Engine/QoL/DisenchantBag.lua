





































local ADDON, ns = (...), NolvusQuests
local QoL = ns.QoL
local Client = QoL.Client

local type, ipairs, floor, min, format, sort = type, ipairs, math.floor, math.min, string.format, table.sort

local DB = {}
QoL.DisenchantBag = DB
ns.DisenchantBag = DB

DB.SPELL = 13262
DB.LINE = 333
DB.LIST = 3

local function C() return ns.Compat end




function DB.SkillFor(level)
	if type(level) ~= "number" or level <= 20 then return 1 end
	return min(300, 25 * (floor((level - 21) / 5) + 1))
end

local function rankNow()
	local G = C().GetSkillRank
	return G and G(DB.LINE) or nil
end



local function gearSays(link, bound)
	local G = ns.Gear
	if not (G and G.IsEnabled and G.IsEnabled() and G.CompareToEquipped) then return nil end
	local r = G.CompareToEquipped(link)
	if type(r) ~= "table" then return nil end
	if r.pending then return "pending" end
	if (G.IsUpgrade and G.IsUpgrade(link)) or (G.FillsEmptySlot and G.FillsEmptySlot(link)) then return "upgrade" end
	if bound and r.usable and type(r.delta) == "number" and r.delta > 0 then return "better" end
	return nil
end

local waiting = {}

function DB.Eligible(bag, slot, rank)
	local info = Client.SlotInfo(bag, slot)
	local id = type(info) == "table" and info.itemID
	if type(id) ~= "number" then return nil, "empty" end
	local Cm = C()
	local quality = info.quality or Cm.GetItemQuality(id)
	if quality ~= 2 then return nil, "quality" end
	local class = Cm.ItemKind(id)
	if class ~= 2 and class ~= 4 then return nil, "kind" end
	local link = info.hyperlink
	local level = Cm.ItemLevel(type(link) == "string" and link or id)
	local bind = Cm.ItemBinding(id)
	if not level or not bind then
		waiting[id] = true
		Cm.RequestItem(id)
		return nil, "pending"
	end
	if level < 5 then return nil, "level" end
	if bind == 4 or Client.SlotQuest(bag, slot) then return nil, "quest" end
	if DB.SkillFor(level) > (rank or 0) then return nil, "skill" end
	local says = gearSays(type(link) == "string" and link or ("item:" .. id), info.isBound == true)
	if says then return nil, says end
	return { bag = bag, slot = slot, item = id, link = link, name = info.itemName or Cm.GetItemName(id) or ("item:" .. id),
		icon = info.iconFileID or Cm.ItemIcon(id), quality = quality, level = level }
end

local function before(a, b)
	if a.level ~= b.level then return a.level < b.level end
	if a.bag ~= b.bag then return a.bag < b.bag end
	return a.slot < b.slot
end

local list
function DB.Scan()
	if list then return list end
	list = {}
	local rank = rankNow()
	if not rank then return list end
	for bag = 0, Client.NumBags() do
		if not Client.IsReagentBag(bag) then
			for slot = 1, Client.NumSlots(bag) do
				local e = DB.Eligible(bag, slot, rank)
				if e then list[#list + 1] = e end
			end
		end
	end
	sort(list, before)
	return list
end



local function changed()
	if not list then return end
	list = nil
	ns.Fire("DISENCHANT_BAG_CHANGED")
end
DB.Invalidate = changed

function DB.Holds(e)
	if type(e) ~= "table" then return false end
	local info = Client.SlotInfo(e.bag, e.slot)
	if not (type(info) == "table" and info.itemID == e.item) then return false end
	return e.link == nil or info.hyperlink == e.link
end

function DB.Macro(e)
	local name = C().SpellName(DB.SPELL) or "Disenchant"
	return format("/cast %s\n/use %d %d", name, e.bag, e.slot)
end





local function enchantingSkill(goal)
	return goal.t == "skill" and (goal.skillLine == DB.LINE or goal.skill == "Enchanting")
end

function DB.Step(guide, s)
	local step = type(guide) == "table" and guide.steps and guide.steps[s]
	if not (step and step.goals) then return nil end
	local skill, tasks = nil, {}
	for gi, goal in ipairs(step.goals) do
		if goal.either then
			if enchantingSkill(goal) and goal.text and not skill then
				skill = gi
			elseif goal.t == "task" then
				tasks[#tasks + 1] = gi
			end
		end
	end
	if not (skill and tasks[1]) then return nil end

	return { skill = skill, auction = tasks[2] and tasks[1] or nil, skip = tasks[#tasks] }
end

local function ways()
	local s = QoL.State()
	if type(s.disenchantWays) ~= "table" then s.disenchantWays = {} end
	return s.disenchantWays
end

local WAYS = { disenchant = true, auction = true, skip = true }
function DB.SetWay(guideId, way)
	if type(guideId) ~= "string" or (way ~= nil and not WAYS[way]) then return false end
	ways()[guideId] = way
	ns.Fire("DISENCHANT_BAG_CHANGED")
	return true
end

function DB.Way(guideId, count)
	local pick = type(guideId) == "string" and ways()[guideId]
	if WAYS[pick] then return pick end
	return (count or 0) > 0 and "disenchant" or "skip"
end

function DB.Offer(view)
	if not (type(view) == "table" and view.index and view.goals) then return nil end
	if UnitOnTaxi and UnitOnTaxi("player") then return nil end
	local E = ns.Engine
	local G = E and E.GetGuide and E.GetGuide()
	local st = G and DB.Step(G, view.index)
	if not st then return nil end
	local gv = view.goals[st.skill]
	if not (gv and (gv.status == "active" or gv.status == "pending")) then return nil end
	if not C().IsSpellKnown(DB.SPELL) then return nil end
	local items = DB.Scan()
	if DB.Way(G.id, #items) ~= "disenchant" then return nil end
	return items[1]
end



for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED" }) do
	ns.RegisterEvent(e, changed)
end
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id)
	if id and waiting[id] then
		waiting[id] = nil
		changed()
	end
end)
ns.On("GEAR_UPDATED", changed)
