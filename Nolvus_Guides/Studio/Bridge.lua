-- Nolvus Guides: what the Studio Writer (from Nolvus 2.x, Studio\Studio.lua) needs from the guide addon.
-- Guides you write are compiled by the 2.x Studio and played by the 3.0 engine: the compiled steps and
-- goals use the same fields as our own guides, so they go straight into NG:AddGuideData.
-- Names and places come from our NGForeverDB data (Screens\Data.lua), never from a codex.
local _, NG = ...
local ns = NG.Legacy

local PACK = "imported"

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end

ns.Debug = ns.Debug or function() end

local Compat = ns.Compat
local function readable(v) if issecretvalue and issecretvalue(v) then return nil end return v end
function Compat.GetQuestTitle(q)
	local t = q and C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(q)
	return readable(t)
end
function Compat.GetItemName(id)
	return id and C_Item and C_Item.GetItemNameByID and readable(C_Item.GetItemNameByID(id)) or nil
end
function Compat.GetMapName(map)
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or nil
end
function Compat.ObjectiveLabel(text)
	if type(text) ~= "string" then return "" end
	return (text:gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", ""))
end
function Compat.GetNpcID(unit)
	local guid = UnitGUID and readable(UnitGUID(unit))
	if type(guid) ~= "string" then return nil end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
	return nil
end
function Compat.GetZoneText() return readable(GetZoneText and GetZoneText()) end
function Compat.GetBindLocation() return readable(GetBindLocation and GetBindLocation()) end

local Names = ns.Names
Names.Taxi = Names.Taxi or function() return nil end
Names.Spell = Names.Spell or function(id)
	local info = id and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(id)
	return info and info.name or nil
end
Names.Npc = function(id) return ns.Codex and ns.Codex.Name("npc", id) end
Names.Object = function(id) return ns.Codex and ns.Codex.Name("object", id) end
Names.Quest = function(id) return ns.Codex and ns.Codex.Name("quest", id) end
Names.Cached = Names.Cached or function() return nil end

-- ns.Guides as the Studio uses it
local G = ns.Guides or {}
ns.Guides = G
G.RESERVED = { forever = true, nolvus = true, nolvusguides = true }
function G.List() return NG.GuideList and NG:GuideList() or {} end
function G.Pack() return nil end
function G.Validate(def)
	if type(def) ~= "table" or type(def.steps) ~= "table" or #def.steps == 0 then return "no steps" end
	return nil
end
local studio = {}  -- id -> the 2.x guide table the Studio played
function G.Get(id)
	if not id then return nil end
	if studio[id] then return studio[id] end
	local r = NG.GuideEntry and NG:GuideEntry(id)
	if not r then return nil end
	local m = r.meta
	return { id = m.id, title = m.title, pack = "guides", minLevel = m.minLevel, maxLevel = m.maxLevel,
		faction = m.faction, zoneName = m.zoneName, category = m.category, next = m.next, psEntry = r }
end
function G.Steps(def)
	if type(def) ~= "table" then return nil end
	if def.steps then return def.steps end
	if def.psEntry then
		local ok, steps = pcall(def.psEntry.build)
		return ok and steps or nil
	end
	return nil
end
function G.DropImported(id)
	studio[id] = nil
	if NG.RemoveGuideData then NG:RemoveGuideData(id) end
end

-- A compiled Studio guide into the 3.0 engine.
function ns.RegisterGuide(d)
	if type(d) ~= "table" or type(d.id) ~= "string" or type(d.steps) ~= "table" then return false, "not a guide" end
	local held = NG.GuideEntry and NG:GuideEntry(d.id)
	if held and held.meta.category ~= "Studio" then return false, "that id belongs to a built-in guide" end
	studio[d.id] = d
	local faction = d.faction or (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
	local meta = { id = d.id, title = d.title or d.id, faction = faction, category = "Studio",
		minLevel = d.minLevel, maxLevel = d.maxLevel, next = d.next, zoneName = d.zoneName, studio = true }
	if d.races or d.classes then meta.races = d.races end
	local steps = d.steps
	NG:RemoveGuideData(d.id)
	NG:AddGuideData(meta, function() return copy(steps) end)
	-- the guide you are playing is rebuilt at once
	if NG.CurrentGuideId and NG:CurrentGuideId() == d.id and NG.LoadGuideById then NG:LoadGuideById(d.id) end
	return true
end

-- Load your saved Studio guides with the addon (before the engine picks this character's guide).
NG:AddModule("Studio", function()
	local S = ns.Studio
	if S and S.Load then
		local ok, err = pcall(S.Load)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end)
