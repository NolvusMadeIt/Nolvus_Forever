

















































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local floor, tonumber, type, pairs, ipairs = math.floor, tonumber, type, pairs, ipairs
local sort, concat = table.sort, table.concat

local Spells = {}
QoL.Spells = Spells

ns.RegisterDefaults("qol", { levelUpSpells = true, oldRanks = true })

Spells.SLOTS = 180
Spells.SETTLE = 1
Spells.LOGIN_DELAY = 6





local raw = {}
local unpacked = {}

function QoL.SetClassSpells(t)
	if type(t) == "table" then
		raw = t
		unpacked = {}
	end
end


function Spells.Data(class)
	local d = unpacked[class]
	if d then return d end
	d = { byLevel = {}, byId = {} }
	unpacked[class] = d
	local s = raw[class]
	if type(s) ~= "string" then return d end
	for lvl, list in s:gmatch("(%d+)=([^;]*)") do
		local level = tonumber(lvl)
		local out = {}
		for e in list:gmatch("[^,]+") do
			local id, cost, rank, prev, races = e:match("^(%d+):(%d+):(%d+):?(%d*):?(%d*)$")
			if id then
				local entry = { id = tonumber(id), cost = tonumber(cost), rank = tonumber(rank), prev = tonumber(prev) or 0, races = tonumber(races) or 0, level = level }
				out[#out + 1] = entry
				d.byId[entry.id] = entry
			end
		end
		d.byLevel[level] = out
	end
	return d
end





local function known(id)
	local C = ns.Compat
	if C.IsSpellKnown(id) then return true end
	return IsPlayerSpell and IsPlayerSpell(id) and true or false
end

local function spellName(id) return Client.SpellName(id) end


function Spells.RankOf(id)
	local fn = (C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext
	local text = fn and fn(id)
	if type(text) ~= "string" then return nil end
	return tonumber(text:match("(%d+)"))
end


local function eachBookSpell(fn)
	local SB = C_SpellBook
	if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo then
		local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
		local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
		for i = 1, SB.GetNumSpellBookSkillLines() or 0 do
			local line = SB.GetSpellBookSkillLineInfo(i)
			if line then
				local off = line.itemIndexOffset or 0
				for k = off + 1, off + (line.numSpellBookItems or 0) do
					local info = SB.GetSpellBookItemInfo(k, bank)
					if info and info.spellID and info.itemType == spellType then fn(info.spellID) end
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
		for i = 1, GetNumSpellTabs() or 0 do
			local _, _, off, n = GetSpellTabInfo(i)
			for k = (off or 0) + 1, (off or 0) + (n or 0) do
				local kind, id = GetSpellBookItemInfo(k, "spell")
				if kind == "SPELL" and id then fn(id) end
			end
		end
	end
end


function Spells.BookBest()
	local best = {}
	eachBookSpell(function(id)
		local name, rank = spellName(id), Spells.RankOf(id)
		if name and rank then
			local b = best[name]
			if not b or rank > b.rank then best[name] = { rank = rank, id = id } end
		end
	end)
	return best
end

local function player()
	local ok, p = pcall(ns.Compat.GetPlayerInfo)
	return ok and type(p) == "table" and p or {}
end

local function raceBit()
	local id = UnitRace and select(3, UnitRace("player"))
	return tonumber(id)
end

local function raceOk(entry, rid)
	if entry.races == 0 then return true end
	if not rid then return true end
	return floor(entry.races / 2 ^ (rid - 1)) % 2 == 1
end







function Spells.NewAt(level, class)
	class = class or player().class
	if not (class and level) then return {} end
	local d = Spells.Data(class)
	local rid = raceBit()
	local book
	local out = {}
	for _, e in ipairs(d.byLevel[level] or {}) do
		if raceOk(e, rid) and not known(e.id) then
			local ok = true
			if e.rank > 1 then
				local p = e.prev ~= 0 and d.byId[e.prev]
				if e.prev ~= 0 then
					ok = known(e.prev) or (p and p.level <= level and raceOk(p, rid)) or false
				else
					book = book or Spells.BookBest()
					local name = spellName(e.id)
					ok = name ~= nil and book[name] ~= nil
				end
			end
			if ok then out[#out + 1] = { id = e.id, rank = e.rank, cost = e.cost } end
		end
	end
	return out
end

local waiting
local held



function Spells.CheckLevel(level, from)
	if not QoL.On("levelUpSpells") or not level then return false end
	from = math.min(from or level, level)
	local C = ns.Compat
	if C.IsInInstance() then
		held = math.min(held or from, from)
		return false
	end
	if held then
		from, held = math.min(from, held), nil
	end
	if C.InCombat() then
		waiting = { from = from, level = level }
		return false
	end
	waiting = nil
	local list = {}
	for l = from, level do
		for _, s in ipairs(Spells.NewAt(l)) do list[#list + 1] = s end
	end
	if #list == 0 then return false end
	local total = 0
	for _, s in ipairs(list) do total = total + (s.cost or 0) end
	ns.Fire("LEVELUP_SPELLS", { level = level, spells = list, cost = total, money = Client.Money() })
	return true
end





local function hasAction(slot)
	local fn = (C_ActionBar and C_ActionBar.HasAction) or HasAction
	return fn and fn(slot) and true or false
end


local function slotSpell(slot)
	if not (GetActionInfo and hasAction(slot)) then return nil end
	local kind, id = GetActionInfo(slot)
	if kind == "spell" and type(id) == "number" then return id end
	return nil
end
Spells.SlotSpell = slotSpell

local function state(key)
	local s = QoL.State()
	if type(s[key]) ~= "table" then s[key] = {} end
	return s[key]
end

function Spells.Kept(id) return state("keptRanks")[id] == true end


function Spells.Keep(id, on)
	state("keptRanks")[id] = (on ~= false) or nil
end

function Spells.ForgetKept()
	local s = QoL.State()
	s.keptRanks, s.keptSlots = nil, nil
end


local function better(id, book)
	local rank = Spells.RankOf(id)
	local name = spellName(id)
	local b = name and book[name]
	if rank and b and b.rank > rank and b.id ~= id then return b, rank, name end
	return nil
end



function Spells.OldRanks()
	local book = Spells.BookBest()
	local slots, top = {}, {}
	for slot = 1, Spells.SLOTS do
		local id = slotSpell(slot)
		slots[slot] = id
		local name, rank = id and spellName(id), id and Spells.RankOf(id)
		if name and rank and rank > (top[name] or 0) then top[name] = rank end
	end
	local keptSlots, byId, list, n = state("keptSlots"), {}, {}, 0
	for slot = 1, Spells.SLOTS do
		local id = slots[slot]
		if id and keptSlots[slot] ~= id and not Spells.Kept(id) then
			local b, have, name = better(id, book)
			if b and have >= (top[name] or 0) then
				local e = byId[id]
				if not e then
					e = { id = id, bestId = b.id, name = name, have = have, best = b.rank, slots = {} }
					byId[id] = e
					list[#list + 1] = e
				end
				e.slots[#e.slots + 1] = slot
				n = n + 1
			end
		end
	end
	sort(list, function(a, b) return a.slots[1] < b.slots[1] end)
	return list, n
end



local seen
local upgrading = false
local lifted = {}
local LIFT_WINDOW = 30

local function snapshot()
	seen = {}
	for slot = 1, Spells.SLOTS do seen[slot] = slotSpell(slot) or false end
end

function Spells.OnSlotChanged(slot)
	slot = tonumber(slot)
	if not (seen and slot and slot >= 1 and slot <= Spells.SLOTS) then return end
	local id = slotSpell(slot)
	local was = seen[slot]
	seen[slot] = id or false
	if upgrading then return end

	if was and was ~= id then lifted[was] = GetTime and GetTime() or 0 end
	if not id or id == was then return end

	local at = lifted[id]
	lifted[id] = nil
	if at and (not GetTime or GetTime() - at <= LIFT_WINDOW) then return end
	for s, other in pairs(seen) do
		if s ~= slot and other == id then return end
	end
	if better(id, Spells.BookBest()) then state("keptSlots")[slot] = id end
end

local told

local function key(list)
	local parts = {}
	for _, e in ipairs(list) do parts[#parts + 1] = e.id .. ">" .. e.bestId .. "@" .. concat(e.slots, ".") end
	return concat(parts, ",")
end


function Spells.CheckRanks(force)
	if not QoL.On("oldRanks") then return false end
	local C = ns.Compat
	if C.InCombat() then return false end
	local list, n = Spells.OldRanks()
	if #list == 0 then
		told = nil
		ns.Fire("OLD_RANKS", nil)
		return false
	end
	local k = key(list)
	if k == told and not force then return false end
	told = k
	ns.Fire("OLD_RANKS", { spells = list, slots = n })
	return true
end

local function cursorFree()
	return not (GetCursorInfo and GetCursorInfo())
end

local function pickup(id)
	local fn = (C_Spell and C_Spell.PickupSpell) or PickupSpell
	if fn then fn(id) end
end

local function upgradeNow()
	if not (PlaceAction and cursorFree()) then
		ns.Print(L["Empty the cursor first, then press Upgrade again."])
		return 0
	end
	local list = Spells.OldRanks()
	local done = 0
	upgrading = true
	for _, e in ipairs(list) do
		for _, slot in ipairs(e.slots) do
			if slotSpell(slot) == e.id then
				pickup(e.bestId)
				PlaceAction(slot)

				if ClearCursor then ClearCursor() end
				if slotSpell(slot) == e.bestId then done = done + 1 end
				if seen then seen[slot] = slotSpell(slot) or false end
			end
		end
	end
	upgrading = false
	if done > 0 then
		ns.Notice(string.format(done == 1 and L["Upgraded %d action button to the highest rank."] or L["Upgraded %d action buttons to the highest rank."], done))
	end
	told = nil
	Spells.CheckRanks()
	return done
end


function Spells.Upgrade()
	local result
	local now = QoL.Secure("oldRanks", function() result = upgradeNow() end)
	if not now then
		ns.Notice(L["Upgrading your action buttons after combat."])
		return nil
	end
	return result
end





ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	local n = tonumber(level)
	if n then ns.After(2, function() ns.SafeCall(Spells.CheckLevel, n) end) end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if waiting then
		local n = waiting
		ns.After(1, function() if waiting == n then ns.SafeCall(Spells.CheckLevel, n.level, n.from) end end)
	end
end)



ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if not held then return end
	ns.After(2, function()
		local level = tonumber(player().level)
		if held and level and not ns.Compat.IsInInstance() then ns.SafeCall(Spells.CheckLevel, level, held) end
	end)
end)


local changes = 0
local function spellbookChanged()
	if not seen then return end
	changes = changes + 1
	local this = changes
	ns.After(Spells.SETTLE, function()
		if this == changes then ns.SafeCall(Spells.CheckRanks) end
	end)
end
ns.RegisterEvent("LEARNED_SPELL_IN_TAB", spellbookChanged)
ns.RegisterEvent("SPELLS_CHANGED", spellbookChanged)

ns.RegisterEvent("ACTIONBAR_SLOT_CHANGED", function(_, slot) ns.SafeCall(Spells.OnSlotChanged, slot) end)

local loggedIn = false
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if loggedIn then return end
	loggedIn = true
	ns.After(Spells.LOGIN_DELAY, function()
		snapshot()
		ns.SafeCall(Spells.CheckRanks)
	end)
end)

ns.On("SETTING_CHANGED", function(path)
	if path == "qol.oldRanks" and not QoL.On("oldRanks") then ns.Fire("OLD_RANKS", nil) end
end)
