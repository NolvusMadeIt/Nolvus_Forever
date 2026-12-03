


















































local ADDON, ns = (...), NolvusQuests
local Gear = ns.Gear or {}
ns.Gear = Gear

local type, pairs, ipairs, pcall, tonumber = type, pairs, ipairs, pcall, tonumber
local huge = math.huge

local FLB = {}
Gear.FLB = FLB

local GLOBAL = "ForeverLevelingBiS_API"


local function num(v)
	v = tonumber(v)
	if v and v == v and v ~= huge and v ~= -huge then return v end
	return nil
end

local function api()
	local t = _G[GLOBAL]
	return type(t) == "table" and t or nil
end

function FLB.Installed()
	return api() ~= nil
end


function FLB.HasGain()
	local t = api()
	return t ~= nil and type(t.GetGain) == "function"
end


local function ask(name, ...)
	local t = api()
	local f = t and t[name]
	if type(f) ~= "function" then return false end
	local ok, a, b, c = pcall(f, ...)
	if not ok then return false end
	return true, a, b, c
end


local queued = false
local function changed()
	if queued or not FLB.Version() then return end
	queued = true
	ns.After(0, function()
		queued = false
		if Gear.Invalidate then Gear.Invalidate("flbis") end
	end)
end

local listening = setmetatable({}, { __mode = "k" })

function FLB.Version()
	if not (ns.Get("gear.useFlbis") and Gear.IsEnabled and Gear.IsEnabled()) then return nil end
	local t = api()
	if not t then return nil end
	local v = t.version == nil and 1 or num(t.version)
	if not v or v < 1 then return nil end
	if not listening[t] then
		listening[t] = true
		ask("OnChanged", changed)
	end
	return v
end

function FLB.BagUpgrade(link)
	if type(link) ~= "string" or not FLB.Version() then return nil end
	local ok, up = ask("IsUpgrade", link)
	if not ok then return nil end
	return up == true
end




local function answer(ok, v, loading)
	if not ok then return nil, false, false end
	if v == nil then return nil, loading == true, true end
	v = num(v)
	return v, false, v ~= nil
end



local function item(link)
	if type(link) == "number" then return link > 0 and link or nil end
	if type(link) ~= "string" or link == "" then return nil end
	return tonumber(link:match("^item:(%d+)$")) or link
end

function FLB.Gain(link)
	link = item(link)
	if not link or (FLB.Version() or 0) < 2 then return nil, false, false end
	return answer(ask("GetGain", link))
end

function FLB.Score(link, offHand)
	link = item(link)
	if not link or (FLB.Version() or 0) < 2 then return nil, false, false end
	return answer(ask("ScoreItem", link, offHand and true or false))
end



local SPEC_OF = { bear = { "feral", "Bear" }, survivalmelee = { "survival", "Survival (melee)" } }

local SETUPS = { twohand = true, dualwield = true, shield = true, held = true, onehand = true }

function FLB.Spec(class)
	if type(class) ~= "string" or (FLB.Version() or 0) < 2 then return nil end
	local ok, spec, setup, classFile = ask("GetSpec")
	if not ok or type(spec) ~= "string" then return nil end
	if classFile ~= nil and classFile ~= class then return nil end
	local own = SPEC_OF[spec]
	local key = own and own[1] or spec
	local meta = Gear.CLASSES and Gear.CLASSES[class]
	for _, s in ipairs(meta and meta.specs or {}) do
		if s.key == key then
			return key, spec, (type(setup) == "string" and SETUPS[setup]) and setup or nil, own and own[2] or nil
		end
	end
	return nil
end









local NAMES = {
	str = "str", agi = "agi", sta = "sta", int = "int", spi = "spi", armor = "armor",
	atkpwr = "ap", rgdatkpwr = "rap",
	arcsplpwr = "spArcane", firsplpwr = "spFire", frosplpwr = "spFrost", holsplpwr = "spHoly", natsplpwr = "spNature", shasplpwr = "spShadow",
	manargn = "mp5", healthrgn = "hp5", dps = "dps", ohDps = "ohDps", rangedDps = "rdps",
	defrtng = "defense", dodgePct = "dodge", parryPct = "parry", blockPct = "block", block = "blockValue",
}


local SPELLS = {
	PALADIN = { holy = true },
	PRIEST = { discipline = true, holy = true, shadow = true },
	SHAMAN = { elemental = true, restoration = true },
	MAGE = { arcane = true, fire = true, frost = true },
	WARLOCK = { affliction = true, demonology = true, destruction = true },
	DRUID = { balance = true, restoration = true },
}

function FLB.Weights(class, spec, level, setup)
	if (FLB.Version() or 0) < 2 then return nil end
	local ok, t, info = ask("GetWeights", class, spec, level, setup)
	if not (ok and type(t) == "table") then return nil end
	local spells = SPELLS[class] and SPELLS[class][spec] or false
	local w, n = {}, 0
	local function put(k, v)
		w[k] = (w[k] or 0) + v
		n = n + 1
	end
	local r = {}
	for k, v in pairs(t) do
		v = num(v)
		if type(k) == "string" and v then r[k] = v end
	end
	for k, v in pairs(r) do
		if v ~= 0 then
			if NAMES[k] then
				put(NAMES[k], v)
			elseif k == "critPct" then
				put(spells and "spellCrit" or "crit", v)
			elseif k == "hitPct" then
				put(spells and "spellHit" or "hit", v)
			elseif k == "exprtng" then
				put("expertise", v * (Gear.RATING_RATE and Gear.RATING_RATE.expertise or 10))
			end
		end
	end


	local splpwr, spldmg, splheal = r.splpwr or 0, r.spldmg, r.splheal
	local sp = spldmg or (splpwr - (splheal or 0))
	local heal = splheal or (splpwr - (spldmg or 0))
	if sp > 0 then put("sp", sp) end
	if heal > 0 then put("heal", heal) end
	if n == 0 then return nil end
	local out = { source = "flbis" }
	if type(info) == "table" then
		out.profile = info.profile == true or nil
		if out.profile and type(info.source) == "string" then out.note = info.source end
		out.from, out.upTo = num(info.fromLevel), num(info.toLevel)
	end
	return w, out
end
