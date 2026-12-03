



















































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local floor, format, pairs = math.floor, string.format, pairs

local Riding = {}
QoL.Riding = Riding

ns.RegisterDefaults("qol", { ridingReminder = true })





local APPRENTICE_SPELL  = 33388
local JOURNEYMAN_SPELL  = 33391
local RIDING_SKILL_LINE = 762



function Riding.HasRiding(tier)
	local C = ns.Compat
	local spellID = tier == 1 and APPRENTICE_SPELL or JOURNEYMAN_SPELL
	if C.IsSpellKnown(spellID) then return true end
	local rank, maxRank
	if C.GetSkillRank then rank, maxRank = C.GetSkillRank(RIDING_SKILL_LINE) end
	if tier == 1 then
		return rank ~= nil and rank > 0
	else
		return maxRank ~= nil and maxRank >= 150
	end
end





local TRAINERS = {
	Orc      = { map = 1454, x = 69.4,  y = 13.1,  npc = 4752, npcName = "Kildar",               faction = 76  },
	Troll    = { map = 1411, x = 55.3,  y = 75.5,  npc = 7953, npcName = "Xar'Ti",               faction = 530 },
	Tauren   = { map = 1412, x = 46.8,  y = 62.0,  npc = 3690, npcName = "Kar Stormsinger",       faction = 81  },
	Scourge  = { map = 1420, x = 60.1,  y = 52.6,  npc = 4773, npcName = "Velma Warnam",          faction = 68  },
	Human    = { map = 1429, x = 84.3,  y = 64.9,  npc = 4732, npcName = "Randal Hunter",         faction = 72  },
	NightElf = { map = 1438, x = 25.3,  y = 50.2,  npc = 4753, npcName = "Jartsam",              faction = 69  },
	Dwarf    = { map = 1426, x = 63.7,  y = 50.1,  npc = 4772, npcName = "Ultham Ironhorn",       faction = 47  },
	Gnome    = { map = 1426, x = 49.2,  y = 48.1,  npc = 7954, npcName = "Binjy Featherwhistle", faction = 54  },
}
local TRAINERS_SKYBORNE = {
	Alliance = { map = 2521, x = 53.5, y = 80.5, npc = 265756, npcName = "Genn Fairweather", faction = 2779 },
	Horde    = { map = 2521, x = 53.5, y = 80.5, npc = 265756, npcName = "Genn Fairweather", faction = 2778 },
}
local STRAHAD = { map = 1413, x = 62.6,  y = 35.5,  npc = 6251, npcName = "Strahad Farsan"             }
local GRAYSON = { map = 1453, x = 48.43, y = 50.22, npc = 928, npcName = "Lord Grayson Shadowbreaker"  }
local GAREN   = { map = 1458, x = 47.12, y = 15.49, npc = 260093, npcName = "Garen Largo" }
local DANITHA = { map = 1420, x = 22.0,  y = 44.66, npc = 246378, npcName = "Danitha Morr" }

function Riding.TrainerFor(race, faction)
	if race == "Skyborne" then return TRAINERS_SKYBORNE[faction] end
	return TRAINERS[race]
end





local BASE_COST = { [1] = 1000000, [2] = 10000000 }
local HONORED   = 5

local function effectiveCost(tier, factionID)
	local base = BASE_COST[tier]
	if factionID then
		local standing = ns.Compat.GetFactionStanding(factionID)
		if standing and standing >= HONORED then
			return floor(base * 0.9 + 0.5)
		end
	end
	return base
end



function Riding.EffectiveCost(tier, factionID)
	return effectiveCost(tier, factionID)
end

local function isHonored(factionID)
	if not factionID then return false end
	local standing = ns.Compat.GetFactionStanding(factionID)
	return standing ~= nil and standing >= HONORED
end





local WARLOCK_FINAL = 4490
local PALADIN_FINAL = 4486




local DANITHA_REPORT, FORSAKEN_PALADIN_FINAL = 97022, 94971
local FORSAKEN_WARHORSE_GUIDE = "forever/collectibles/mounts/horde/paladin-warhorse"





local function classRoute(class, faction, tier, race)
	if tier ~= 1 then return nil end
	local C = ns.Compat
	if class == "WARLOCK" then
		if not C.IsQuestCompleted(WARLOCK_FINAL) then
			return STRAHAD, nil, "WARLOCK"
		end
	elseif class == "PALADIN" and faction == "Alliance" then
		if not C.IsQuestCompleted(PALADIN_FINAL) then
			return GRAYSON, nil, "PALADIN"
		end
	elseif class == "PALADIN" and race == "Scourge" then
		if not C.IsQuestCompleted(FORSAKEN_PALADIN_FINAL) then
			local reported = C.IsQuestCompleted(DANITHA_REPORT) or C.IsOnQuest(DANITHA_REPORT)
			return reported and DANITHA or GAREN, nil, "PALADIN_FORSAKEN", FORSAKEN_WARHORSE_GUIDE
		end
	end
	return nil
end





local NOTE_FLAGS  = { [1] = "ridingReminder40", [2] = "ridingReminder60" }
local ARROW_FLAGS = { [1] = "ridingArrow40",    [2] = "ridingArrow60"    }

local function markNote(tier)  local s = ns.CharState(); s.flags[NOTE_FLAGS[tier]]  = true end
local function markArrow(tier) local s = ns.CharState(); s.flags[ARROW_FLAGS[tier]] = true end
local function noteSeen(tier)  return ns.CharState().flags[NOTE_FLAGS[tier]]  == true end
local function arrowSeen(tier) return ns.CharState().flags[ARROW_FLAGS[tier]] == true end





local ridingMoneyWatch = {}
local moneyRegistered  = false

local onMoney

local function unregisterMoney()
	if moneyRegistered then
		ns.UnregisterEvent("PLAYER_MONEY", onMoney)
		moneyRegistered = false
	end
end

local function stopMoneyWatch(tier)
	ridingMoneyWatch[tier] = nil
	if not next(ridingMoneyWatch) then unregisterMoney() end
end

local function startMoneyWatch(tier)
	ridingMoneyWatch[tier] = true
	if not moneyRegistered then
		ns.RegisterEvent("PLAYER_MONEY", onMoney)
		moneyRegistered = true
	end
end




local shownGold
onMoney = function()
	if not next(ridingMoneyWatch) then unregisterMoney(); return end

	for tier in pairs(ridingMoneyWatch) do
		if arrowSeen(tier) or Riding.HasRiding(tier) then
			ridingMoneyWatch[tier] = nil
		end
	end
	if not next(ridingMoneyWatch) then unregisterMoney(); return end
	local gold = floor((GetMoney and GetMoney() or 0) / 10000)
	if gold == shownGold then return end
	shownGold = gold

	ns.Fire("RIDING_MONEY")
end





function Riding.OnResolve(tier)
	markArrow(tier)
	stopMoneyWatch(tier)
end






local function tierForLevel(level)
	if level >= 60 then return 2
	elseif level >= 40 then return 1
	end
end

function Riding.Check(level)
	if not QoL.On("ridingReminder") then return end

	local tier = tierForLevel(level)
	if not tier then return end


	if arrowSeen(tier) then
		stopMoneyWatch(tier)
		return
	end


	if Riding.HasRiding(tier) then
		stopMoneyWatch(tier)
		return
	end

	local info = ns.Compat.GetPlayerInfo()
	local race    = info and info.race    or ""
	local class   = info and info.class   or ""
	local faction = info and info.faction or ""

	local classNpc, classFaction, classKind, classGuide = classRoute(class, faction, tier, race)
	local trainer   = classNpc or Riding.TrainerFor(race, faction)
	local factionID = classNpc and classFaction or (trainer and trainer.faction)


	if not noteSeen(tier) then
		markNote(tier)

		local trainerNotice
		if trainer then
			local N = ns.Names
			trainerNotice = {
				npc     = trainer.npc,
				map     = trainer.map,
				x       = trainer.x,
				y       = trainer.y,
				npcName = (trainer.npc and N and N.Npc and N.Npc(trainer.npc)) or trainer.npcName,
				faction = trainer.faction,
			}
		end
		local notice = {
			tier      = tier,
			trainer   = trainerNotice,
			classKind = classKind,
			factionID = factionID,
			guide     = classGuide,
			cost      = classKind and 0 or effectiveCost(tier, factionID),
		}
		ns.Fire("RIDING_DUE", notice)
	end



	if classKind == nil and not ridingMoneyWatch[tier] then
		startMoneyWatch(tier)
	end
end





ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	ns.SafeCall(Riding.Check, level)
end)


ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	local C = ns.Compat
	local info = C.GetPlayerInfo and C.GetPlayerInfo()
	if info then ns.SafeCall(Riding.Check, info.level) end
end)
