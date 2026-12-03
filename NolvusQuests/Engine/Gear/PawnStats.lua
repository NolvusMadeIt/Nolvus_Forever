






























local ADDON, ns = (...), NolvusQuests
local Gear = ns.Gear or {}
ns.Gear = Gear


Gear.PAWN_STATS = {
	{ pawn = "Strength", to = { "str" } },
	{ pawn = "Agility", to = { "agi" } },
	{ pawn = "Stamina", to = { "sta" } },
	{ pawn = "Intellect", to = { "int" } },
	{ pawn = "Spirit", to = { "spi" } },

	{ pawn = "Armor", to = { "armor" } },
	{ pawn = "Health", to = { "health" } },
	{ pawn = "Mana", to = { "mana" } },
	{ pawn = "Hp5", to = { "hp5" } },
	{ pawn = "Mp5", to = { "mp5" } },

	{ pawn = "Ap", to = { "ap" } },
	{ pawn = "Rap", to = { "rap" } },
	{ pawn = "Dps", to = { "dps", "rdps" }, generic = true },
	{ pawn = "MeleeDps", to = { "dps" } },
	{ pawn = "OffHandDps", to = { "ohDps" } },
	{ pawn = "RangedDps", to = { "rdps" } },

	{ pawn = "SpellDamage", to = { "sp" } },
	{ pawn = "ArcaneSpellDamage", to = { "spArcane" } },
	{ pawn = "FireSpellDamage", to = { "spFire" } },
	{ pawn = "FrostSpellDamage", to = { "spFrost" } },
	{ pawn = "HolySpellDamage", to = { "spHoly" } },
	{ pawn = "NatureSpellDamage", to = { "spNature" } },
	{ pawn = "ShadowSpellDamage", to = { "spShadow" } },
	{ pawn = "Healing", to = { "heal" } },

	{ pawn = "CritRating", to = { "crit" } },
	{ pawn = "HitRating", to = { "hit" } },
	{ pawn = "SpellCritRating", to = { "spellCrit" } },
	{ pawn = "SpellHitRating", to = { "spellHit" } },
	{ pawn = "DefenseRating", to = { "defense" } },
	{ pawn = "DodgeRating", to = { "dodge" } },
	{ pawn = "ParryRating", to = { "parry" } },
	{ pawn = "BlockRating", to = { "block" } },
	{ pawn = "BlockValue", to = { "blockValue" } },
	{ pawn = "HasteRating", to = { "haste" } },
	{ pawn = "ExpertiseRating", to = { "expertise" } },
	{ pawn = "ArmorPenetration", to = { "armorPen" } },
}



Gear.PAWN_META = {
	class = true, spec = true, classid = true, specid = true,
	icon = true, color = true, visible = true, provider = true, version = true,
}
