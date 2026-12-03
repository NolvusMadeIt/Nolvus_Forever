-- Nolvus Guides: merchant, flight timer, auto mount, class trainer reminder,
-- low-health warning, session leveling timer, and quest-log cleanup.
-- On-screen frames only; no chat messages. All actions use Forever UI APIs.
local _, NG = ...

-- Merchant -----------------------------------------------------------------
-- Greys are sold one at a time with a short gap (sales sent too fast are dropped) and selling stops
-- when the merchant closes. Repairs use guild funds first when that is on and allowed, else your own
-- gold. What the current step still needs to buy is offered once per merchant visit.
local Vendor = {}
do
	local open, queue, total, count
	local function money(c)
		c = math.floor(tonumber(c) or 0)
		if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then return C_CurrencyInfo.GetCoinTextureString(c) end
		if GetCoinTextureString then return GetCoinTextureString(c) end
		return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
	end
	Vendor.money = money
	local function say(msg)
		if NG:Get("vendorChat") and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffd200Nolvus Guides:|r " .. msg) end
	end
	local function slots(b)
		if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(b) or 0 end
		return GetContainerNumSlots and GetContainerNumSlots(b) or 0
	end
	local function info(b, s)
		if C_Container and C_Container.GetContainerItemInfo then return C_Container.GetContainerItemInfo(b, s) end
		if GetContainerItemInfo then
			local _, n, locked, quality, _, _, link, _, noValue, id = GetContainerItemInfo(b, s)
			if link then return { stackCount = n, isLocked = locked, quality = quality, hyperlink = link, hasNoValue = noValue, itemID = id } end
		end
	end
	Vendor.slots, Vendor.info = slots, info
	local function use(b, s)
		if C_Container and C_Container.UseContainerItem then C_Container.UseContainerItem(b, s)
		elseif UseContainerItem then UseContainerItem(b, s) end
	end
	local function price(link)
		local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
		return tonumber(get and select(11, get(link))) or 0
	end
	local function greys()
		local list, sum = {}, 0
		for b = 0, 4 do
			for s = 1, slots(b) do
				local i = info(b, s)
				if i and i.hyperlink and i.quality == 0 and not i.hasNoValue and not i.isLocked then
					local p = price(i.hyperlink) * (i.stackCount or 1)
					if p > 0 then list[#list + 1] = { b, s, p }; sum = sum + p end
				end
			end
		end
		return list, sum
	end
	Vendor.greys = greys
	local function nextSale()
		if not queue then return end
		local it = open and table.remove(queue, 1)
		if not it then
			if count > 0 then
				say(string.format("Sold %d grey item%s for %s.", count, count == 1 and "" or "s", money(total))
					.. (open and "" or " (the merchant closed before the rest)"))
			end
			queue = nil
			return
		end
		local i = info(it[1], it[2])
		if i and i.quality == 0 and not i.isLocked then
			use(it[1], it[2])
			count, total = count + 1, total + it[3]
		end
		if C_Timer and C_Timer.After then C_Timer.After(0.2, nextSale) else nextSale() end
	end
	local function startSelling(list)
		if queue or not open then return end
		queue, total, count = list, 0, 0
		nextSale()
	end
	function Vendor.SellGreys()
		local list, sum = greys()
		if #list == 0 then return end
		if NG:Get("sellJunkConfirm") and StaticPopupDialogs and StaticPopup_Show then
			StaticPopupDialogs.NOLVUS_SELL_GREYS = StaticPopupDialogs.NOLVUS_SELL_GREYS or {
				text = "Nolvus Guides: sell %s grey items for %s?", button1 = YES or "Yes", button2 = NO or "No",
				OnAccept = function(self, data) startSelling(data or self.data) end,
				timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
			}
			local d = StaticPopup_Show("NOLVUS_SELL_GREYS", tostring(#list), money(sum))
			if d then d.data = list end
		else
			startSelling(list)
		end
	end
	function Vendor.Repair()
		if not (NG:Get("autoRepair") and GetRepairAllCost and RepairAllItems) then return end
		if CanMerchantRepair and not CanMerchantRepair() then return end
		local cost, can = GetRepairAllCost()
		if not (can and cost and cost > 0) then return end
		if NG:Get("autoRepairGuild") and IsInGuild and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
			RepairAllItems(true)
			-- (the guild may not cover it: look again and pay the rest yourself)
			local function check()
				local left = GetRepairAllCost()
				if left and left > 0 then
					if (GetMoney() or 0) >= left then RepairAllItems(); say("Repaired for " .. money(left) .. " (the guild bank could not cover it).")
					else say("Not enough gold to repair (" .. money(left) .. ").") end
				else
					say("Repaired for " .. money(cost) .. " from the guild bank.")
				end
			end
			if C_Timer and C_Timer.After then C_Timer.After(0.5, check) else check() end
			return
		end
		if (GetMoney() or 0) >= cost then
			RepairAllItems()
			say("Repaired for " .. money(cost) .. ".")
		else
			say("Not enough gold to repair (" .. money(cost) .. ").")
		end
	end
	-- the current step's open buy jobs that this merchant sells for gold, one at a time per item
	local function wanted()
		local list = NG.CurrentStepBuys and NG:CurrentStepBuys() or {}
		local out, cost = {}, 0
		if #list == 0 or not (GetMerchantNumItems and GetMerchantItemInfo) then return out, 0 end
		local countOf = (C_Item and C_Item.GetItemCount) or GetItemCount
		for _, b in ipairs(list) do
			local need = b.count - (countOf and countOf(b.id) or 0)
			if need > 0 then
				for i = 1, GetMerchantNumItems() do
					local link = GetMerchantItemLink and GetMerchantItemLink(i)
					local id = (GetMerchantItemID and GetMerchantItemID(i)) or (link and tonumber(link:match("item:(%d+)")))
					if id == b.id then
						local name, _, cost1, per, avail, _, _, extended = GetMerchantItemInfo(i)
						-- (only items sold singly for gold; anything else is left to you)
						if cost1 and cost1 > 0 and (per or 1) == 1 and not extended and (avail == -1 or avail == nil or avail >= need) then
							out[#out + 1] = { index = i, id = id, name = name or b.name, need = need, cost = cost1 * need }
							cost = cost + cost1 * need
						end
						break
					end
				end
			end
		end
		return out, cost
	end
	local function buy(list)
		if not open then return end
		for _, w in ipairs(list) do
			local left = w.need
			local stack = (GetMerchantItemMaxStack and GetMerchantItemMaxStack(w.index)) or left
			while left > 0 do
				local n = math.min(left, math.max(1, stack or 1))
				BuyMerchantItem(w.index, n)
				left = left - n
			end
			say("Bought " .. w.need .. "x " .. tostring(w.name) .. " for the current step.")
		end
	end
	function Vendor.BuyForStep()
		if not (NG:Get("autoBuyGuide") and BuyMerchantItem) then return end
		local list, cost = wanted()
		if #list == 0 then return end
		local names = {}
		for _, w in ipairs(list) do names[#names + 1] = w.need .. "x " .. tostring(w.name) end
		if (GetMoney() or 0) < cost then say("Not enough gold for " .. table.concat(names, ", ") .. " (" .. money(cost) .. ").") return end
		if NG:Get("autoBuyConfirm") and StaticPopupDialogs and StaticPopup_Show then
			StaticPopupDialogs.NOLVUS_BUY_STEP = StaticPopupDialogs.NOLVUS_BUY_STEP or {
				text = "Nolvus Guides: buy %s for %s?", button1 = YES or "Yes", button2 = NO or "No",
				OnAccept = function(self, data) buy(data or self.data) end,
				timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
			}
			local d = StaticPopup_Show("NOLVUS_BUY_STEP", table.concat(names, ", "), money(cost))
			if d then d.data = list end
		else
			buy(list)
		end
	end
	function Vendor.Show()
		open = true
		if NG:IsSuppressed() then return end
		if NG:Get("autoSellJunk") then Vendor.SellGreys() end
		Vendor.Repair()
		Vendor.BuyForStep()
	end
	function Vendor.Closed()
		open = false
		if StaticPopup_Hide then StaticPopup_Hide("NOLVUS_SELL_GREYS"); StaticPopup_Hide("NOLVUS_BUY_STEP") end
	end
end
local onMerchant = Vendor.Show

-- Flight timer (time left from the client's flight times; elapsed when the flight is unknown) -
local flight
local function ensureFlight()
	if flight then return flight end
	flight = CreateFrame("Frame", "NolvusGuidesFlightTimer", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	flight:SetSize(160, 28)
	flight:SetPoint("TOP", 0, -80)
	flight:SetClampedToScreen(true)
	if flight.SetBackdrop then
		flight:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
	end
	flight.text = flight:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	flight.text:SetPoint("CENTER")
	flight:Hide()
	return flight
end

local flightStart
local function flightTick()
	local f = ensureFlight()
	if not NG:Get("flightTimer") or NG:IsSuppressed() then
		f:Hide(); return
	end
	local on = UnitOnTaxi and UnitOnTaxi("player")
	if on then
		flightStart = flightStart or GetTime()
		local sec = math.floor(GetTime() - flightStart)
		local eta = NG.FlightETA and NG:FlightETA()
		if eta then
			-- The client's own flight times (Data\Travel), counted from when you took off.
			local left = math.max(0, math.floor(eta.seconds - (GetTime() - eta.start)))
			f.text:SetText(string.format("Landing in  %d:%02d", math.floor(left / 60), left % 60))
		else
			f.text:SetText(string.format("In flight  %d:%02d", math.floor(sec / 60), sec % 60))
		end
		f:Show()
	else
		flightStart = nil
		f:Hide()
	end
end

-- Auto mount ---------------------------------------------------------------
local function pickMount()
	if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then return end
	local fav, any
	for _, id in ipairs(C_MountJournal.GetMountIDs() or {}) do
		local name, spellID, icon, isActive, isUsable, sourceType, isFavorite, _, _, _, isCollected = C_MountJournal.GetMountInfoByID(id)
		if isCollected and isUsable and not isActive then
			if isFavorite then fav = id; break end
			any = any or id
		end
	end
	return fav or any
end

local mountAcc, wasMoving = 0, false
local function mountTick(dt)
	if not NG:Get("autoMount") then return end
	if NG:IsSuppressed() then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if IsMounted and IsMounted() then return end
	if UnitOnTaxi and UnitOnTaxi("player") then return end
	if IsSwimming and IsSwimming() then return end
	if IsFlying and IsFlying() then return end
	if IsIndoors and IsIndoors() then return end
	if IsFalling and IsFalling() then return end
	if not (GetUnitSpeed and GetUnitSpeed("player") > 0) then
		wasMoving = false
		return
	end
	-- Wait a moment after you start moving so a brief sidestep does not mount.
	if not wasMoving then
		wasMoving = true
		mountAcc = 0
		return
	end
	mountAcc = (mountAcc or 0) + dt
	if mountAcc < 0.8 then return end
	mountAcc = 0
	local id = pickMount()
	if id and C_MountJournal.SummonByID then
		C_MountJournal.SummonByID(id)
	end
end

-- Class trainer reminder ----------------------------------------------------
-- After a level-up (and when you log in with something still to learn), show
-- a Blizzard portrait dialog of class abilities you can train now: icon,
-- full name, rank, cost in the game's coin icons, a dismiss button per row,
-- Find Trainer (arrow to the nearest class trainer we have data for), and
-- Snooze. The list hides itself once those spells are learned.
-- Spell lists and trainer positions come from Data\WorldData (Services);
-- costs are the copper values stored there. No guessed locations.

local CLASS_TEX = "Interface\\GLUES\\CHARACTERCREATE\\UI-CharacterCreate-Classes"
local CLASS_COORDS = {
	WARRIOR = { 0, 0.25, 0, 0.25 },
	MAGE = { 0.25, 0.49609375, 0, 0.25 },
	ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
	DRUID = { 0.7421875, 0.98828125, 0, 0.25 },
	HUNTER = { 0, 0.25, 0.25, 0.5 },
	SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
	PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 },
	WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
	PALADIN = { 0, 0.25, 0.5, 0.75 },
	DEATHKNIGHT = { 0.25, 0.49609375, 0.5, 0.75 },
}

-- Distinctive trained-ability names used only to label a trainer's service
-- list as a class (the spells and positions themselves come from Services).
local CLASS_SEEDS = {
	MAGE = { ["Frostbolt"] = true, ["Fireball"] = true, ["Arcane Intellect"] = true, ["Fire Blast"] = true, ["Frost Nova"] = true, ["Polymorph"] = true, ["Conjure Food"] = true, ["Conjure Water"] = true, ["Arcane Explosion"] = true, ["Blizzard"] = true, ["Counterspell"] = true },
	WARLOCK = { ["Shadow Bolt"] = true, ["Immolate"] = true, ["Corruption"] = true, ["Summon Imp"] = true, ["Summon Voidwalker"] = true, ["Curse of Weakness"] = true, ["Life Tap"] = true, ["Fear"] = true, ["Drain Life"] = true, ["Create Healthstone"] = true },
	PRIEST = { ["Lesser Heal"] = true, ["Smite"] = true, ["Power Word: Fortitude"] = true, ["Shadow Word: Pain"] = true, ["Renew"] = true, ["Flash Heal"] = true, ["Psychic Scream"] = true, ["Mind Blast"] = true, ["Power Word: Shield"] = true, ["Holy Fire"] = true },
	WARRIOR = { ["Heroic Strike"] = true, ["Battle Shout"] = true, ["Charge"] = true, ["Rend"] = true, ["Thunder Clap"] = true, ["Hamstring"] = true, ["Overpower"] = true, ["Shield Bash"] = true, ["Demoralizing Shout"] = true, ["Sunder Armor"] = true },
	PALADIN = { ["Holy Light"] = true, ["Seal of Righteousness"] = true, ["Blessing of Might"] = true, ["Hammer of Justice"] = true, ["Devotion Aura"] = true, ["Lay on Hands"] = true, ["Consecration"] = true, ["Flash of Light"] = true, ["Seal of the Crusader"] = true },
	HUNTER = { ["Serpent Sting"] = true, ["Arcane Shot"] = true, ["Hunter's Mark"] = true, ["Aspect of the Hawk"] = true, ["Raptor Strike"] = true, ["Concussive Shot"] = true, ["Track Beasts"] = true, ["Mend Pet"] = true, ["Wing Clip"] = true, ["Multi-Shot"] = true },
	ROGUE = { ["Sinister Strike"] = true, ["Eviscerate"] = true, ["Stealth"] = true, ["Backstab"] = true, ["Gouge"] = true, ["Sprint"] = true, ["Kick"] = true, ["Evasion"] = true, ["Slice and Dice"] = true, ["Vanish"] = true },
	SHAMAN = { ["Lightning Bolt"] = true, ["Healing Wave"] = true, ["Earth Shock"] = true, ["Stoneclaw Totem"] = true, ["Lightning Shield"] = true, ["Rockbiter Weapon"] = true, ["Flame Shock"] = true, ["Ghost Wolf"] = true, ["Chain Lightning"] = true, ["Windfury Weapon"] = true },
	DRUID = { ["Healing Touch"] = true, ["Wrath"] = true, ["Mark of the Wild"] = true, ["Moonfire"] = true, ["Rejuvenation"] = true, ["Bear Form"] = true, ["Cat Form"] = true, ["Entangling Roots"] = true, ["Regrowth"] = true, ["Faerie Fire"] = true },
	DEATHKNIGHT = { ["Death Grip"] = true, ["Plague Strike"] = true, ["Icy Touch"] = true, ["Blood Strike"] = true, ["Death and Decay"] = true, ["Frost Presence"] = true, ["Blood Presence"] = true, ["Unholy Presence"] = true },
}

local catalog -- built once from Services
local train, pendingShow, refreshTrain

local function playerClass()
	local _, token = UnitClass("player")
	if type(token) == "string" then return string.upper(token) end
end

local function playerFaction()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f == "Alliance" then return 1 end
	if f == "Horde" then return 2 end
end

local function parseCost(s)
	if type(s) == "number" then return s end
	if type(s) ~= "string" or s == "" then return nil end
	return tonumber(s:match('"6":%s*(%d+)'))
end

local function coinString(copper)
	if not copper or copper < 0 then return "" end
	if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
		return C_CurrencyInfo.GetCoinTextureString(copper)
	end
	if GetCoinTextureString then return GetCoinTextureString(copper) end
	return tostring(copper) .. "c"
end

local function isClassLike(services)
	if not services or #services == 0 then return false end
	local withProf, withLevel = 0, 0
	for i = 1, #services do
		local s = services[i]
		local prof, level = s[3], tonumber(s[5]) or 0
		if type(prof) == "string" and prof ~= "" then
			withProf = withProf + 1
		elseif level > 0 then
			withLevel = withLevel + 1
		end
	end
	return withLevel >= 1 and withProf < (#services * 0.5)
end

local function classifyTrainer(services)
	if not services then return end
	local portalOnly, anyPortal, n = true, false, 0
	local scores = {}
	for i = 1, #services do
		local name = services[i][2]
		if type(name) == "string" and name ~= "" then
			n = n + 1
			local isPortal = name:find("^Portal:") or name:find("^Teleport:")
			if isPortal then anyPortal = true else portalOnly = false end
			for class, seeds in pairs(CLASS_SEEDS) do
				if seeds[name] then scores[class] = (scores[class] or 0) + 1 end
			end
		end
	end
	if n > 0 and portalOnly and anyPortal then return "MAGE" end
	local best, bestN
	for class, c in pairs(scores) do
		if not bestN or c > bestN then best, bestN = class, c end
	end
	if best and bestN >= 1 then return best end
end

local function buildCatalog()
	if catalog then return catalog end
	catalog = {}
	local S = NG.ServicesData and NG:ServicesData()
	if not (S and S.trainers) then return catalog end
	for npcId, entry in pairs(S.trainers) do
		local services = entry.services
		if isClassLike(services) then
			local class = classifyTrainer(services)
			if class then
				local bucket = catalog[class]
				if not bucket then
					bucket = { spells = {}, trainers = {} }
					catalog[class] = bucket
				end
				local pos = entry.pos
				if pos and pos[1] and pos[2] and pos[3] then
					bucket.trainers[#bucket.trainers + 1] = {
						id = npcId, name = entry.name, map = pos[1], x = pos[2], y = pos[3],
					}
				end
				for i = 1, #services do
					local s = services[i]
					local prof = s[3]
					if not (type(prof) == "string" and prof ~= "") then
						local id, name = s[1], s[2]
						local level, cost = tonumber(s[5]) or 0, parseCost(s[6])
						if type(id) == "number" and type(name) == "string" then
							local prev = bucket.spells[id]
							if not prev or (level > (prev.level or 0)) or (cost and not prev.cost) then
								bucket.spells[id] = { id = id, name = name, level = level, cost = cost }
							end
						end
					end
				end
			end
		end
	end
	-- Assign ranks by required level (then spell id) among the same name.
	for _, bucket in pairs(catalog) do
		local byName = {}
		for _, sp in pairs(bucket.spells) do
			local list = byName[sp.name]
			if not list then list = {}; byName[sp.name] = list end
			list[#list + 1] = sp
		end
		for _, list in pairs(byName) do
			table.sort(list, function(a, b)
				if a.level ~= b.level then return a.level < b.level end
				return a.id < b.id
			end)
			if #list > 1 then
				for r, sp in ipairs(list) do sp.rank = r end
			end
		end
	end
	return catalog
end

local function charKey()
	local name, realm = UnitName("player")
	if UnitFullName then
		local n, r = UnitFullName("player")
		if n then name, realm = n, r or realm end
	end
	if not realm and GetNormalizedRealmName then realm = GetNormalizedRealmName() end
	if not realm and GetRealmName then realm = GetRealmName() end
	if not name then return "player" end
	return name .. "-" .. (realm or "")
end

local function dismissedDB()
	if not NG.db then return {} end
	NG.db.trainerDismissed = NG.db.trainerDismissed or {}
	local key = charKey()
	NG.db.trainerDismissed[key] = NG.db.trainerDismissed[key] or {}
	return NG.db.trainerDismissed[key]
end

function NG:ResetTrainerDismissed()
	if not NG.db then return end
	NG.db.trainerDismissed = NG.db.trainerDismissed or {}
	NG.db.trainerDismissed[charKey()] = {}
	if refreshTrain then refreshTrain(true) end
end

local function isSpellKnown(id)
	if not (id and C_SpellBook and C_SpellBook.IsSpellKnown) then return false end
	local ok, v = pcall(C_SpellBook.IsSpellKnown, id)
	return ok and v and true or false
end

-- Highest rank of each ability name the player already knows, by spell id
-- (so a later rank still counts after the earlier id has left the book)
-- and by walking the spell book subtext when that API is present.
local function knownRanks()
	local ranks = {}
	local data = buildCatalog()[playerClass() or ""]
	if data then
		for _, sp in pairs(data.spells) do
			if isSpellKnown(sp.id) then
				local r = sp.rank or 1
				if not ranks[sp.name] or r > ranks[sp.name] then ranks[sp.name] = r end
			end
		end
	end
	local B = C_SpellBook
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
	if B and B.GetNumSpellBookSkillLines and B.GetSpellBookSkillLineInfo and B.GetSpellBookItemName then
		for i = 1, B.GetNumSpellBookSkillLines() do
			local line = B.GetSpellBookSkillLineInfo(i)
			if line and not line.shouldHide and line.numSpellBookItems then
				local off = line.itemIndexOffset or 0
				for j = 1, line.numSpellBookItems do
					local name, sub = B.GetSpellBookItemName(off + j, bank)
					if name then
						local r = 1
						if type(sub) == "string" then r = tonumber(sub:match("(%d+)")) or 1 end
						if not ranks[name] or r > ranks[name] then ranks[name] = r end
					end
				end
			end
		end
	end
	return ranks
end

local function trainableSpells()
	local class = playerClass()
	local data = class and buildCatalog()[class]
	if not data then return {}, class end
	local level = UnitLevel("player") or 0
	local ignored, known, out = dismissedDB(), knownRanks(), {}
	for _, sp in pairs(data.spells) do
		if (sp.level or 0) > 0 and sp.level <= level and not ignored[sp.id] then
			local have = known[sp.name] or 0
			local need = sp.rank or 1
			if have < need and (need == 1 or have >= need - 1) then
				out[#out + 1] = sp
			end
		end
	end
	table.sort(out, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.name ~= b.name then return a.name < b.name end
		return (a.rank or 1) < (b.rank or 1)
	end)
	return out, class, data
end

-- Skip trainers whose nearest flight point on that map belongs to the other
-- faction (verified taxi data). Same-continent distance comes from NG:MapDistance.
local function trainerFriendly(tr, faction)
	if not faction then return true end
	local travel = NG.TravelData and NG:TravelData()
	if not (travel and travel.taxi) then return true end
	local bestD, bestFac
	for _, t in ipairs(travel.taxi) do
		if t[5] == tr.map and t[8] then
			local dx, dy = (t[6] or 0) - tr.x, (t[7] or 0) - tr.y
			local d = dx * dx + dy * dy
			if not bestD or d < bestD then bestD, bestFac = d, t[8] end
		end
	end
	if bestFac and bestFac ~= 3 and bestFac ~= faction then return false end
	return true
end

local function nearestTrainer(data)
	if not (data and data.trainers and NG.MapDistance) then return nil, "nodata" end
	local faction, best, bestD, anyFriendly = playerFaction()
	for i = 1, #data.trainers do
		local tr = data.trainers[i]
		if trainerFriendly(tr, faction) then
			anyFriendly = true
			local d = NG:MapDistance(tr.map, tr.x / 100, tr.y / 100)
			if d and (not bestD or d < bestD) then best, bestD = tr, d end
		end
	end
	if best then return best end
	if anyFriendly then return nil, "continent" end
	if #data.trainers == 0 then return nil, "nodata" end
	return nil, "faction"
end

local function showSpellTip(owner, spellId)
	if not (GameTooltip and spellId) then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if GameTooltip.SetSpellByID then
		GameTooltip:SetSpellByID(spellId)
	else
		local link = C_Spell and C_Spell.GetSpellLink and C_Spell.GetSpellLink(spellId)
		GameTooltip:SetHyperlink(link or ("spell:" .. spellId))
	end
	GameTooltip:Show()
end

local ROW_H, FRAME_W, LIST_MAX_H = 32, 440, 280 -- (440: about 15% narrower than the old 520, #41)
local function spellIcon(id, fallbackName)
	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(id)
		if info then return info.iconID, info.name or fallbackName end
	end
	return nil, fallbackName
end

local function ensureTrain()
	if train then return train end
	local f = CreateFrame("Frame", "NolvusGuidesTrainFrame", UIParent, "PortraitFrameTemplate")
	f:SetSize(FRAME_W, 220)
	f:SetPoint("CENTER", 0, 80)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self)
		if not NG:Get("lockFrames") then self:StartMoving() end
	end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("trainReminder", self)
	end)
	f:SetFrameStrata("DIALOG")
	if f.SetTitle then f:SetTitle("Trainable Abilities") end
	if f.SetPortraitTextureRaw and f.SetPortraitTexCoord then
		f:SetPortraitTextureRaw(CLASS_TEX)
	elseif f.GetPortrait then
		f:GetPortrait():SetTexture(CLASS_TEX)
	end
	f.subtitle = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.subtitle:SetPoint("TOPLEFT", 70, -32)
	f.subtitle:SetPoint("TOPRIGHT", -20, -32)
	f.subtitle:SetJustifyH("LEFT")
	f.subtitle:SetText("You can train the following abilities:")
	local scroll = CreateFrame("ScrollFrame", "NolvusGuidesTrainScroll", f, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 12, -58)
	scroll:SetPoint("BOTTOMRIGHT", -30, 62)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(FRAME_W - 48, 10)
	scroll:SetScrollChild(child)
	f.scroll, f.child, f.rows = scroll, child, {}
	f.status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	f.status:SetPoint("BOTTOMLEFT", 16, 40)
	f.status:SetPoint("BOTTOMRIGHT", -16, 40)
	f.status:SetJustifyH("LEFT")
	f.find = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.find:SetSize(120, 22)
	f.find:SetPoint("BOTTOMLEFT", 16, 12)
	f.find:SetText("Find Trainer")
	f.later = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.later:SetSize(120, 22)
	f.later:SetPoint("LEFT", f.find, "RIGHT", 8, 0)
	f.later:SetText("Snooze")
	f.later:SetScript("OnClick", function() f:Hide() end)
	if f.CloseButton then
		f.CloseButton:SetScript("OnClick", function() f:Hide() end)
	end
	local pick
	local function hidePick()
		if pick then pick:Hide() end
	end

	local function openTrainerTab(tr, choice)
		hidePick()
		local E = NG.Engine
		if not (E and E.OpenTaskTab) then
			f.status:SetText("The guide engine is not ready yet.")
			return
		end
		local name = tr.name or "Class trainer"
		local steps = choice and choice.steps
		if not (steps and steps[1]) then
			steps = { { goals = { { t = "goto", map = tr.map, x = tr.x, y = tr.y, text = "Train with " .. name } } } }
		end
		local ok, why = E.OpenTaskTab({
			id = "task/trainer",
			title = "Trainer",
			category = "Travel",
			steps = steps,
		})
		if not ok then
			if why == "full" then
				f.status:SetText("The tracker already has six tabs. Close one to open the trainer route.")
			else
				f.status:SetText("Could not open a trainer tab yet.")
			end
			return
		end
		f:Hide()
	end

	local function showTravelPick(tr, choices)
		if #choices <= 1 then
			openTrainerTab(tr, choices[1])
			return
		end
		if not pick then
			local ok, frame = pcall(CreateFrame, "Frame", "NolvusGuidesTravelPick", UIParent, "BasicFrameTemplateWithInset")
			if not (ok and frame) then
				frame = CreateFrame("Frame", "NolvusGuidesTravelPick", UIParent)
				if frame.SetBackdrop then
					frame:SetBackdrop({
						bgFile = "Interface\DialogFrame\UI-DialogBox-Background",
						edgeFile = "Interface\DialogFrame\UI-DialogBox-Border",
						tile = true, tileSize = 32, edgeSize = 32,
						insets = { left = 8, right = 8, top = 8, bottom = 8 },
					})
				end
			end
			pick = frame
			pick:SetSize(340, 230)
			pick:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
			pick:SetFrameStrata("DIALOG")
			pick:SetToplevel(true)
			if pick.TitleText then pick.TitleText:SetText("Travel to trainer") end
			pick.caption = pick:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			pick.caption:SetPoint("TOP", 0, -32)
			pick.caption:SetWidth(300)
			pick.caption:SetWordWrap(true)
			pick.buttons = {}
			pick.cancel = CreateFrame("Button", nil, pick, "UIPanelButtonTemplate")
			pick.cancel:SetSize(100, 22)
			pick.cancel:SetPoint("BOTTOM", 0, 12)
			pick.cancel:SetText("Cancel")
			pick.cancel:SetScript("OnClick", hidePick)
			if pick.CloseButton then pick.CloseButton:SetScript("OnClick", hidePick) end
		end
		for _, b in ipairs(pick.buttons) do b:Hide() end
		pick.caption:SetText("How do you want to get to " .. (tr.name or "the trainer") .. "?")
		local y = -58
		for i, c in ipairs(choices) do
			local b = pick.buttons[i]
			if not b then
				b = CreateFrame("Button", nil, pick, "UIPanelButtonTemplate")
				b:SetSize(280, 22)
				pick.buttons[i] = b
			end
			b:ClearAllPoints()
			b:SetPoint("TOP", pick, "TOP", 0, y)
			local label = c.title
			if c.detail then label = label .. "  (" .. c.detail .. ")" end
			b:SetText(label)
			b:SetScript("OnClick", function() openTrainerTab(tr, c) end)
			b:Show()
			y = y - 26
		end
		pick:SetHeight(math.max(160, 90 + 26 * #choices))
		pick:Show()
	end

	f.find:SetScript("OnClick", function()
		local list, _, data = trainableSpells()
		local tr, why = nearestTrainer(data)
		if not tr then
			if why == "continent" then
				f.status:SetText("No class trainer found on this continent.")
			elseif why == "faction" then
				f.status:SetText("No class trainer found for your faction in Nolvus data.")
			else
				f.status:SetText("No class trainer locations in Nolvus data for your class.")
			end
			return
		end
		local name = tr.name or "Class trainer"
		local choices = NG.TravelChoicesTo and NG:TravelChoicesTo(tr.map, tr.x / 100, tr.y / 100, "Train with " .. name) or {}
		if #choices == 0 then
			choices = { { key = "walk", title = "Go directly", steps = { { goals = { { t = "goto", map = tr.map, x = tr.x, y = tr.y, text = "Train with " .. name } } } } } }
		end
		showTravelPick(tr, choices)
	end)
	NG:RestorePosition("trainReminder", f, "CENTER", 0, 80)
	f:Hide()
	train = f
	return f
end

local function acquireRow(parent, i)
	local row = train.rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, parent)
	row:SetHeight(ROW_H)
	row:SetPoint("LEFT", 0, 0)
	row:SetPoint("RIGHT", 0, 0)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(24, 24)
	row.icon:SetPoint("LEFT", 4, 0)
	row.border = row:CreateTexture(nil, "OVERLAY")
	row.border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
	row.border:SetSize(38, 38)
	row.border:SetPoint("CENTER", row.icon, "CENTER")
	row.dismiss = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	-- tighter columns for the narrower window: the cost takes its own text's width, and a long
	-- ability name wraps to a second line (the row has room) instead of being cut (#41)
	row.dismiss:SetSize(70, 22)
	row.dismiss:SetPoint("RIGHT", -2, 0)
	row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.cost:SetPoint("RIGHT", row.dismiss, "LEFT", -6, 0)
	row.cost:SetJustifyH("RIGHT")
	row.cost:SetWordWrap(false)
	row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.rank:SetPoint("RIGHT", row.cost, "LEFT", -6, 0)
	row.rank:SetWidth(52)
	row.rank:SetJustifyH("LEFT")
	row.rank:SetWordWrap(false)
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.name:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)
	row.name:SetPoint("RIGHT", row.rank, "LEFT", -6, 0)
	row.name:SetHeight(ROW_H - 4)
	row.name:SetJustifyH("LEFT")
	row.name:SetJustifyV("MIDDLE")
	row.name:SetWordWrap(true)
	if row.name.SetMaxLines then row.name:SetMaxLines(2) end
	row.dismiss:SetText("Dismiss")
	row:SetScript("OnEnter", function(self)
		if self.spellId then showSpellTip(self, self.spellId) end
	end)
	row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	row.dismiss:SetScript("OnClick", function(self)
		local id = self:GetParent().spellId
		if id then dismissedDB()[id] = true end
		refreshTrain(true)
	end)
	train.rows[i] = row
	return row
end

refreshTrain = function(keepOpen)
	if not NG:Get("trainReminder") then
		if train then train:Hide() end
		return
	end
	if NG:IsSuppressed() then
		if train then train:Hide() end
		return
	end
	local list, class, data = trainableSpells()
	if #list == 0 then
		if train then train:Hide() end
		return
	end
	if not keepOpen and train and not train:IsShown() and not pendingShow then
		-- A later refresh from SPELLS_CHANGED should not re-open a list the
		-- player closed with Snooze; level-up / login sets pendingShow.
		return
	end
	local f = ensureTrain()
	-- the text at the normal size (NPC & Tips Font Size is that window's only), in the Font setting's face
	local size = 11
	NG:StyleText(f.subtitle, size)
	f.subtitle:SetTextColor(1, 1, 1)
	NG:StyleText(f.status, math.max(8, size - 1))
	local coords = class and CLASS_COORDS[class]
	if coords and f.SetPortraitTexCoord then
		if f.SetPortraitTextureRaw then f:SetPortraitTextureRaw(CLASS_TEX) end
		f:SetPortraitTexCoord(coords[1], coords[2], coords[3], coords[4])
	end
	local money = (GetMoney and GetMoney()) or 0
	local total, shown = 0, 0
	for i, sp in ipairs(list) do
		local row = acquireRow(f.child, i)
		row.spellId = sp.id
		for _, fs in ipairs({ row.name, row.rank, row.cost }) do
			NG:StyleText(fs, size)
			fs:SetTextColor(1, 1, 1)
		end
		local icon, liveName = spellIcon(sp.id, sp.name)
		if icon then row.icon:SetTexture(icon) else row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
		row.name:SetText(liveName or sp.name)
		if sp.rank then
			row.rank:SetText("|cff11ff11Rank " .. sp.rank .. "|r")
			row.rank:Show()
		else
			row.rank:SetText("")
			row.rank:Hide()
		end
		if sp.cost then
			total = total + sp.cost
			row.cost:SetText(coinString(sp.cost))
			if money < sp.cost then row.cost:SetTextColor(1, 0.15, 0.15) else row.cost:SetTextColor(1, 1, 1) end
		else
			row.cost:SetText("")
		end
		row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
		row:Show()
		shown = i
	end
	for i = shown + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(10, shown * ROW_H))
	local listH = math.min(LIST_MAX_H, shown * ROW_H)
	f:SetHeight(58 + listH + 70)
	if total > 0 then
		f.status:SetText("Total  " .. coinString(total))
	else
		f.status:SetText("")
	end
	local _, why = nearestTrainer(data)
	if why == "nodata" then
		f.find:Disable()
		f.status:SetText((f.status:GetText() or "") .. (#(f.status:GetText() or "") > 0 and "    " or "") .. "No class trainer locations in Nolvus data for your class.")
	else
		f.find:Enable()
	end
	f:Show()
	pendingShow = nil
end

local function queueTrain()
	if not NG:Get("trainReminder") then return end
	pendingShow = true
	local function go()
		if InCombatLockdown and InCombatLockdown() then return end
		refreshTrain(true)
	end
	if InCombatLockdown and InCombatLockdown() then return end
	if C_Timer and C_Timer.After then
		C_Timer.After(1, go)
	else
		go()
	end
end

local function showTrain()
	queueTrain()
end
-- Low health warning (on-screen, not chat) --------------------------------
local warn, warnAcc = nil, 0
local function healthTick()
	if not NG:Get("healthWarning") then
		if warn then warn:Hide() end
		return
	end
	if not UnitHealth or not UnitHealthMax then return end
	local max = UnitHealthMax("player") or 0
	if max <= 0 then return end
	local pct = (UnitHealth("player") / max) * 100
	local need = tonumber(NG:Get("healthWarningPct")) or 25
	if pct > need or UnitIsDeadOrGhost("player") then
		if warn then warn:Hide() end
		return
	end
	if not warn then
		warn = CreateFrame("Frame", "NolvusGuidesHealthWarning", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		warn:SetSize(220, 36)
		warn:SetPoint("CENTER", 0, 80)
		warn:SetClampedToScreen(true)
		if warn.SetBackdrop then
			warn:SetBackdrop({
				bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				tile = true, tileSize = 16, edgeSize = 12,
				insets = { left = 4, right = 4, top = 4, bottom = 4 },
			})
		end
		warn.text = warn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		warn.text:SetPoint("CENTER")
	end
	warn.text:SetText(string.format("Low health  %d%%", math.floor(pct + 0.5)))
	warn:Show()
end

-- Reminders ---------------------------------------------------------------------
-- Food, drink, ammo, reagents, bag space, repairs, full rested XP and the Hearthstone.
-- When: a reminder comes up the moment its condition starts (you drop under the amount). While it
-- stays true it only comes back at a good time to act - opening a merchant, entering an inn or
-- city, logging in - and never sooner than the repeat interval. Nothing shows in combat: it waits
-- and comes up a moment after combat ends. Output: popup, chat or both, with an optional sound.
local Remind = {}
do
	local last, low, held = {}, {}, {}
	local frame, lines, hideAt = nil, {}, 0
	local REAGENTS = { 17030, 5140, 17028, 17029, 17020, 17031, 17032, 17033, 17056, 17026, 17021, 5565, 16583, 21177 }
	local HEARTH = 6948
	local function now() return GetTime and GetTime() or 0 end
	local function inCombat()
		return (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) or false
	end
	local function paint()
		if not frame then
			frame = CreateFrame("Button", "NolvusGuidesReminder", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
			frame:SetSize(300, 40)
			frame:SetPoint("TOP", 0, -120)
			frame:SetFrameStrata("HIGH")
			frame:SetClampedToScreen(true)
			if frame.SetBackdrop then
				frame:SetBackdrop({
					bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
					edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
					tile = true, tileSize = 16, edgeSize = 12,
					insets = { left = 4, right = 4, top = 4, bottom = 4 },
				})
			end
			frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			frame.title:SetPoint("TOP", 0, -8)
			frame.title:SetText("Nolvus Guides")
			frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			frame.text:SetPoint("TOP", frame.title, "BOTTOM", 0, -4)
			frame.text:SetWidth(280)
			frame.text:SetJustifyH("CENTER")
			frame:SetScript("OnClick", function(self) wipe(lines); self:Hide() end)
			frame:SetScript("OnUpdate", function(self)
				if now() >= hideAt then wipe(lines); self:Hide() end
			end)
		end
		local list = {}
		for _, l in ipairs(lines) do list[#list + 1] = l.text end
		local text = table.concat(list, "\n")
		local dur = math.max(2, tonumber(NG:Get("remindDuration")) or 8)
		hideAt = now() + dur
		-- Overlay notice uses the tracker look (Adapter.lua). Fall back to the
		-- original box only if that API is missing.
		if NG.ShowNotice then
			if frame then frame:Hide() end
			NG:ShowNotice("supply", "Reminder", text, {
				duration = dur,
				hold = true,
				onClick = function() wipe(lines) end,
			})
			return
		end
		frame.text:SetText(text)
		frame:SetHeight(30 + 14 * #list)
		frame:Show()
	end
	local function show(key, text)
		local out = NG:Get("remindOutput") or "popup"
		if (out == "chat" or out == "both") and DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffffd200Nolvus Guides:|r " .. text)
		end
		if out == "popup" or out == "both" then
			-- one line per reminder (the Hearthstone's "cooldown" line gives way to its "ready" line)
			local slot = key:match("^hearth") and "hearth" or key
			for i = #lines, 1, -1 do if lines[i].key == slot then table.remove(lines, i) end end
			lines[#lines + 1] = { key = slot, text = text }
			while #lines > 5 do table.remove(lines, 1) end
			paint()
		end
		if NG:Get("remindSound") and PlaySound then
			local kit = SOUNDKIT and (SOUNDKIT.TELL_MESSAGE or SOUNDKIT.RAID_WARNING)
			if kit then pcall(PlaySound, kit) end
		end
	end
	Remind.show = show
	-- key: which reminder; isLow: its condition now; text: what to say; visit: a good time to act
	local function check(key, isLow, text, visit)
		if not isLow then low[key], held[key] = nil, nil; return end
		local was = low[key]
		low[key] = true
		if was and not visit then return end
		local gap = math.max(1, tonumber(NG:Get("remindInterval")) or 10) * 60
		if last[key] and now() - last[key] < gap then return end
		if NG.IsSuppressed and NG:IsSuppressed() then return end
		if inCombat() then held[key] = text; return end
		last[key] = now()
		show(key, text)
	end
	Remind.check = check
	function Remind.Flush()
		for key, text in pairs(held) do
			held[key] = nil
			if low[key] then last[key] = now(); show(key, text) end
		end
	end
	local function bagCount(test)
		local n = 0
		for b = 0, 4 do
			for sl = 1, Vendor.slots(b) do
				local i = Vendor.info(b, sl)
				if i and i.itemID and test(i.itemID) then n = n + (i.stackCount or 1) end
			end
		end
		return n
	end
	local function spellOf(id)
		local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
		return f and f(id) or nil
	end
	local function countOf(id)
		local f = (C_Item and C_Item.GetItemCount) or GetItemCount
		return f and f(id) or 0
	end
	function Remind.Supplies(visit)
		if NG:Get("remindFood") then
			local n = bagCount(function(id) return spellOf(id) == "Food" end)
			local min = tonumber(NG:Get("remindFoodMin")) or 5
			check("food", n < min, string.format("Low on food: %d left.", n), visit)
		else check("food", false) end
		local mana = UnitPowerMax and (UnitPowerMax("player", 0) or 0) > 0
		if NG:Get("remindWater") and mana then
			local n = bagCount(function(id) return spellOf(id) == "Drink" end)
			local min = tonumber(NG:Get("remindWaterMin")) or 5
			check("water", n < min, string.format("Low on drink: %d left.", n), visit)
		else check("water", false) end
		local _, class = UnitClass("player")
		local ranged = GetInventoryItemID and GetInventoryItemID("player", 18)
		if NG:Get("remindAmmo") and class == "HUNTER" and ranged and GetInventoryItemCount then
			local n = GetInventoryItemCount("player", INVSLOT_AMMO or 0) or 0
			local min = tonumber(NG:Get("remindAmmoMin")) or 200
			check("ammo", n < min, string.format("Low on ammo: %d left.", n), visit)
		else check("ammo", false) end
		local min = tonumber(NG:Get("remindReagentsMin")) or 5
		for _, id in ipairs(REAGENTS) do
			local n = countOf(id)
			local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id)) or ("item " .. id)
			check("reagent" .. id, NG:Get("remindReagents") and n > 0 and n < min or false, string.format("Low on %s: %d left.", name, n), visit)
		end
	end
	function Remind.Bags(visit)
		if not ((C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots) then return end
		local free = 0
		for b = 0, 4 do
			local f, kind
			if C_Container and C_Container.GetContainerNumFreeSlots then f, kind = C_Container.GetContainerNumFreeSlots(b)
			elseif GetContainerNumFreeSlots then f, kind = GetContainerNumFreeSlots(b) end
			if f and (kind == nil or kind == 0) then free = free + f end
		end
		local min = tonumber(NG:Get("remindBagsMin")) or 3
		check("bags", NG:Get("remindBags") and free < min or false, string.format("Bags nearly full: %d free slot%s.", free, free == 1 and "" or "s"), visit)
	end
	function Remind.Durability(visit)
		local lowest
		if GetInventoryItemDurability then
			for slot = 1, 18 do
				local cur, max = GetInventoryItemDurability(slot)
				if cur and max and max > 0 then
					local p = cur / max * 100
					if not lowest or p < lowest then lowest = p end
				end
			end
		end
		local min = tonumber(NG:Get("remindRepairPct")) or 25
		check("repair", NG:Get("remindRepair") and lowest ~= nil and lowest < min or false,
			string.format("Gear needs repair: down to %d%%.", math.floor((lowest or 0) + 0.5)), visit)
	end
	function Remind.Rested(visit)
		local rest = GetXPExhaustion and GetXPExhaustion() or 0
		local max = UnitXPMax and UnitXPMax("player") or 0
		local full = max > 0 and rest >= max * 1.5 - 1
		check("rested", NG:Get("remindRested") and IsResting and IsResting() and full or false,
			"Rested XP is full: leveling now uses it all.", visit)
	end
	-- the live step uses the Hearthstone: say when it is on cooldown, then when it is ready
	local hearthState
	function Remind.Hearth()
		local item = NG.CurrentUseItem and NG:CurrentUseItem()
		local on = NG:Get("remindHearth") and item == HEARTH
		if not on then hearthState = nil; check("hearthcd", false); check("hearthready", false); return end
		local cd = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
		local start, dur = 0, 0
		if cd then start, dur = cd(HEARTH) end
		local left = (start and start > 0 and dur and dur > 1.5) and (start + dur - now()) or 0
		if left > 0 then
			hearthState = "cd"
			check("hearthcd", true, string.format("This step uses your Hearthstone: %d min left on its cooldown.", math.ceil(left / 60)))
		else
			check("hearthcd", false)
			check("hearthready", hearthState == "cd", "Your Hearthstone is ready for this step.")
			if hearthState == "cd" then hearthState = "ready" end
		end
	end
	function Remind.All(visit)
		Remind.Supplies(visit); Remind.Bags(visit); Remind.Durability(visit); Remind.Rested(visit); Remind.Hearth()
	end
	Remind.lines = lines
	Remind.state = { last = last, low = low, held = held }
end

-- Session leveling timer ---------------------------------------------------
-- Two placements, same frame (always parented to UIParent, never to the guide
-- window, so the window's size and layout stay as they are):
--   * attached (the default): a boxed strip just under the window's bottom edge,
--     the same width, following it when it moves, is resized or is hidden, painted
--     like the window (fill, 1px accent border, guide font).
--   * off: the floating box at its saved position, as in 3.0.59.
local xpFrame, xpStart, xpStartXP, xpStartLevel, xpAcc, xpHooked, xpAttached

-- The tracker's stone on the pieces drawn here (the leveling timer under the window, the NPC and
-- Statistics tabs) takes the Theme setting's colour, as the window's own stone does.
local stoneTex = {}
local function stone(t, backdrop)
	local T = NG.Legacy and NG.Legacy.Theme
	local r, g, b = 0.55, 0.5, 0.45
	if T and T.StoneTint then r, g, b = T.StoneTint() end
	if backdrop then t:SetBackdropColor(r, g, b, 0.95) else t:SetVertexColor(r, g, b, 1) end
	stoneTex[t] = backdrop and "backdrop" or "tex"
end
NG:Watch({ "theme", "customColors", "colorBackground" }, function()
	for t, kind in pairs(stoneTex) do
		if kind ~= "backdrop" or t.SetBackdropColor then stone(t, kind == "backdrop") end
	end
end)

local function xpAttachedOn()
	return NG:Get("levelTimerAttach") ~= false
end

local function hookWindow()
	local win = NG.window
	if not win or xpHooked then return end
	xpHooked = true
	win:HookScript("OnShow", function() if NG.PlaceLevelTimer then NG:PlaceLevelTimer() end end)
	win:HookScript("OnHide", function() if xpFrame then xpFrame:Hide() end end)
	win:HookScript("OnSizeChanged", function() if NG.PlaceLevelTimer and xpAttachedOn() then NG:PlaceLevelTimer() end end)
end

local function styleXPAttached(f, win)
	f:SetClampedToScreen(false)
	f:SetMovable(false)
	f:EnableMouse(false)
	f:SetParent(UIParent)
	f:SetFrameStrata(win.GetFrameStrata and win:GetFrameStrata() or "MEDIUM")
	-- Sit under the window so its top edge tucks under the tracker's own
	-- bottom metal; no gap, no second hard rectangle.
	local hostLevel = win:GetFrameLevel() or 1
	f:SetFrameLevel(math.max(0, hostLevel - 1))
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 0, 6)
	f:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, 6)
	local size = math.max(8, (tonumber(NG:Get("trackerFontSize")) or 11))
	f:SetHeight(size + 16)
	-- Drop the 1px square fill and edges; use the same bronze tooltip
	-- border and rock fill as the old Statistics tab.
	if f.bg then f.bg:Hide() end
	if f.edges then for _, e in ipairs(f.edges) do e:Hide() end end
	local hideBg = NG:Get("hideBackground")
	if f.SetBackdrop then
		if hideBg then
			f:SetBackdrop(nil)
		else
			f:SetBackdrop({
				bgFile = "Interface\\FrameGeneral\\UI-Background-Rock",
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				tile = true, tileSize = 16, edgeSize = 12,
				insets = { left = 3, right = 3, top = 3, bottom = 3 },
			})
			stone(f, true)
			f:SetBackdropBorderColor(0.6, 0.45, 0.25, 1)
		end
	end
	local Theme = NG.Legacy and NG.Legacy.Theme
	if Theme and Theme.Font then Theme.Font(f.text, "small") else NG:StyleText(f.text, size) end
	if Theme and Theme.Color then
		local tr, tg, tb, ta = Theme.Color("textDim")
		if not tr then tr, tg, tb, ta = Theme.Color("text") end
		if Theme.ApplyTextColor then
			Theme.ApplyTextColor(f.text, tr, tg, tb, ta or 1)
		else
			f.text:SetTextColor(tr or 0.7, tg or 0.65, tb or 0.55, ta or 1)
		end
	else
		local c = NG:Color("text") or { 1, 1, 1, 1 }
		f.text:SetTextColor(c[1] * 0.75, c[2] * 0.75, c[3] * 0.75, c[4] or 1)
	end
	f.text:ClearAllPoints()
	f.text:SetPoint("LEFT", 10, -1)
	f.text:SetPoint("RIGHT", -10, -1)
	f.text:SetJustifyH("CENTER")
	f.text:SetWordWrap(false)
	xpAttached = true
end

local function styleXPFloating(f)
	f:SetParent(UIParent)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f.bg:Hide()
	for _, e in ipairs(f.edges) do e:Hide() end
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true, tileSize = 16, edgeSize = 12,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
	end
	f:SetSize(200, 32)
	if f.text.SetFontObject and GameFontHighlightSmall then f.text:SetFontObject(GameFontHighlightSmall) end
	f.text:ClearAllPoints()
	f.text:SetPoint("CENTER")
	f:ClearAllPoints()
	NG:RestorePosition("levelTimer", f, "TOPLEFT", 20, -80)
	xpAttached = false
end

local function guideFrameXP()
	local GF = NG.Legacy and NG.Legacy.UI and NG.Legacy.UI.GuideFrame
	if not (GF and GF.frame and GF.UpdateXP) then return nil end
	-- "Session leveling timer" and "Attach ... to guide window": the window's XP line shows only
	-- when both are on (off: no line; detached: the floating box below instead)
	if not GF.psXPGate then
		GF.psXPGate = true
		local orig = GF.UpdateXP
		GF.UpdateXP = function(stats)
			if not (NG:Get("levelTimer") and xpAttachedOn() and not NG:IsSuppressed()) then stats = { maxed = true } end
			return orig(stats)
		end
	end
	if not xpAttachedOn() then GF.UpdateXP() return nil end
	return GF
end

function NG:PlaceLevelTimer()
	if not xpFrame then return end
	-- The copied guide window already has the XP line inside the body.
	if guideFrameXP() then xpFrame:Hide(); return end
	hookWindow()
	local want = NG:Get("levelTimer") and not (NG.IsSuppressed and NG:IsSuppressed())
	if not want then xpFrame:Hide(); return end
	local win = NG.window
	if xpAttachedOn() and win then
		styleXPAttached(xpFrame, win)
		if win:IsShown() then xpFrame:Show() else xpFrame:Hide() end
	else
		styleXPFloating(xpFrame)
		xpFrame:Show()
	end
end

local function ensureXP()
	if xpFrame then return xpFrame end
	local f = CreateFrame("Frame", "NolvusGuidesLevelTimer", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	xpFrame = f
	f:SetSize(200, 32)
	f:SetFrameStrata("MEDIUM")
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self)
		if xpAttached or NG:Get("lockFrames") then return end
		self:StartMoving()
	end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if not xpAttached then NG:SavePosition("levelTimer", self) end
	end)
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints()
	f.bg:Hide()
	f.edges = {}
	for i, pt in ipairs({ "TOP", "BOTTOM" }) do
		local e = f:CreateTexture(nil, "BORDER")
		e:SetHeight(1)
		e:SetPoint(pt .. "LEFT")
		e:SetPoint(pt .. "RIGHT")
		f.edges[i] = e
	end
	for i, pt in ipairs({ "LEFT", "RIGHT" }) do
		local e = f:CreateTexture(nil, "BORDER")
		e:SetWidth(1)
		e:SetPoint("TOP" .. pt)
		e:SetPoint("BOTTOM" .. pt)
		f.edges[2 + i] = e
	end
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.text:SetPoint("CENTER")
	f.text:SetWordWrap(false)
	hookWindow()
	NG:PlaceLevelTimer()
	return f
end

local function xpTick()
	local f = ensureXP()
	local GF = guideFrameXP()
	if GF then
		f:Hide()
		if NG.Legacy and NG.Legacy.QoL and NG.Legacy.QoL.GetXPStats then
			GF.UpdateXP(NG.Legacy.QoL.GetXPStats())
		end
		return
	end
	if not NG:Get("levelTimer") or NG:IsSuppressed() then
		f:Hide(); return
	end
	if xpAttachedOn() and NG.window and not NG.window:IsShown() then
		f:Hide(); return
	end
	if not xpStart then
		xpStart = GetTime()
		xpStartXP = UnitXP and UnitXP("player") or 0
		xpStartLevel = UnitLevel and UnitLevel("player") or 0
	end
	local elapsed = math.max(1, GetTime() - xpStart)
	local xp = UnitXP and UnitXP("player") or 0
	local gained = xp - xpStartXP
	-- Ignore a level-up reset (negative gain) by restarting the sample.
	if gained < 0 or (UnitLevel and UnitLevel("player") or 0) ~= xpStartLevel then
		xpStart = GetTime()
		xpStartXP = xp
		xpStartLevel = UnitLevel and UnitLevel("player") or xpStartLevel
		gained = 0
	end
	local perHour = gained / elapsed * 3600
	local max = UnitXPMax and UnitXPMax("player") or 0
	local toGo = max - xp
	local eta = (perHour > 0 and toGo > 0) and (toGo / perHour * 3600) or 0
	local etaText = "---"
	if eta > 0 then
		etaText = string.format("%d:%02d", math.floor(eta / 60), math.floor(eta % 60))
		if eta >= 3600 then
			etaText = string.format("%d:%02d:%02d", math.floor(eta / 3600), math.floor((eta % 3600) / 60), math.floor(eta % 60))
		end
	end
	f.text:SetText(string.format("XP/h  %.0f    Level in  %s", perHour, etaText))
	-- keep attach points fresh if the window appeared after the frame was built
	if xpAttachedOn() and NG.window and not xpAttached then NG:PlaceLevelTimer() end
	if not (xpAttachedOn() and NG.window and not NG.window:IsShown()) then f:Show() end
end

-- Quest log cleanup (user-clicked; one abandon at a time) -----------------
local cleaning
function NG:OrphanQuestIDs()
	local list = {}
	if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return list end
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			if not (NG.GuideHasQuest and NG:GuideHasQuest(info.questID)) then
				list[#list + 1] = { id = info.questID, title = info.title or ("Quest " .. info.questID) }
			end
		end
	end
	return list
end

function NG:CleanupOrphanQuests()
	if cleaning then return end
	local list = NG:OrphanQuestIDs()
	if #list == 0 then return end
	cleaning = true
	local i = 1
	local function step()
		if i > #list then cleaning = nil; return end
		local q = list[i]
		i = i + 1
		if q and C_QuestLog.SetSelectedQuest and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
			C_QuestLog.SetSelectedQuest(q.id)
			C_QuestLog.SetAbandonQuest()
			C_QuestLog.AbandonQuest()
		end
		C_Timer.After(0.4, step)
	end
	step()
end

-- Shared OnUpdate ---------------------------------------------------------
local acc = 0
local ticker
local function startTicker()
	if ticker then return end
	ticker = CreateFrame("Frame")
	ticker:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		mountTick(dt)
		if acc < 0.25 then return end
		acc = 0
		flightTick()
		healthTick()
		xpTick()
	end)
end

NG:AddModule("Extras", function()
	startTicker()
	NG:On("MERCHANT_SHOW", onMerchant)
	NG:On("PLAYER_LEVEL_UP", function()
		if C_Timer and C_Timer.After then C_Timer.After(3, function() showTrain() end) else showTrain() end
	end)
	NG:On("PLAYER_ENTERING_WORLD", function(_, isLogin, isReload)
		flightStart, xpStart = nil, nil
		flightTick(); xpTick()
		-- the training list after logging in (not on every loading screen), when that is on
		if (isLogin or isReload) and NG:Get("trainOnLogin") then
			if C_Timer and C_Timer.After then C_Timer.After(8, function() showTrain() end)
			else showTrain() end
		end
		if C_Timer and C_Timer.After then C_Timer.After(10, function() Remind.All(isLogin or isReload) end) end
	end)
	NG:On("MERCHANT_CLOSED", function() Vendor.Closed() end)
	NG:On("MERCHANT_SHOW", function() Remind.All(true) end)
	NG:On("PLAYER_UPDATE_RESTING", function() Remind.All(IsResting and IsResting() or false) end)
	NG:On("UPDATE_INVENTORY_DURABILITY", function() Remind.Durability(false) end)
	NG:On("UPDATE_EXHAUSTION", function() Remind.Rested(false) end)
	NG:On("PLAYER_XP_UPDATE", function() Remind.Rested(false) end)
	NG:On("BAG_UPDATE_COOLDOWN", function() Remind.Hearth() end)
	-- bag changes come in bursts: look once they settle
	local bagsAt
	NG:On("BAG_UPDATE_DELAYED", function()
		if bagsAt then return end
		bagsAt = true
		local function go() bagsAt = nil; Remind.Supplies(false); Remind.Bags(false); Remind.Hearth() end
		if C_Timer and C_Timer.After then C_Timer.After(2, go) else go() end
	end)
	-- held back by combat: a moment after it ends
	NG:On("PLAYER_REGEN_ENABLED", function()
		if C_Timer and C_Timer.After then C_Timer.After(2, function() Remind.Flush() end) else Remind.Flush() end
	end)
	NG:Watch({ "remindFood", "remindFoodMin", "remindWater", "remindWaterMin", "remindAmmo", "remindAmmoMin",
		"remindReagents", "remindReagentsMin", "remindBags", "remindBagsMin", "remindRepair", "remindRepairPct",
		"remindRested", "remindHearth" }, function() Remind.All(false) end)
	NG.Remind, NG.Vendor = Remind, Vendor
	NG:On("LEARNED_SPELL_IN_SKILL_LINE", function() if train and train:IsShown() then refreshTrain(true) end end)
	NG:On("SPELLS_CHANGED", function() if train and train:IsShown() then refreshTrain(true) end end)
	NG:On("TRAINER_UPDATE", function() if train and train:IsShown() then refreshTrain(true) end end)
	NG:On("TRAINER_CLOSED", function() if train and train:IsShown() then refreshTrain(true) end end)
	NG:On("PLAYER_MONEY", function() if train and train:IsShown() then refreshTrain(true) end end)
	NG:On("PLAYER_REGEN_ENABLED", function() if pendingShow then refreshTrain(true) end end)
	NG:On("PLAYER_CONTROL_LOST", flightTick)
	NG:On("PLAYER_CONTROL_GAINED", flightTick)
	NG:Watch({
		"autoSellJunk", "autoRepair", "autoRepairGuild", "flightTimer", "autoMount",
		"trainReminder", "healthWarning", "healthWarningPct", "levelTimer", "levelTimerAttach",
		"standby", "hideInRaid", "hideInCombat", "lockFrames", "position:levelTimer",
		"position:trainReminder", "showWindow", "windowHidden", "theme", "font", "fontSize",
		"customColors", "colorBackground", "colorList", "colorText", "hideBackground", "ui.classAccent",
	}, function(key)
		flightTick(); if NG.PlaceLevelTimer then NG:PlaceLevelTimer() end; xpTick(); healthTick()
		if key == "trainReminder" or key == "standby" or key == "framesShown" or key == "hideInRaid" or key == "hideInCombat" then
			if NG:Get("trainReminder") and not NG:IsSuppressed() then
				-- Turning the setting on should show the list if anything is trainable.
				if key == "trainReminder" then showTrain() else refreshTrain(train and train:IsShown()) end
			elseif train then
				train:Hide()
			end
		end
		-- (an open list takes a new text size or face at once)
		if (key == "fontSize" or key == "font") and train and train:IsShown() then refreshTrain(true) end
	end)
end)

-- NPC & Tips (3.0.60, back from the 2.x tracker) ----------------------------------------
-- A small window in the guide window's look: the current step's NPC (its 3D model), what to do
-- with them, where they are, the step's tips and items. With nothing in the step it shows the
-- NPC you have targeted. Movable and resizable (unless frames are locked); its own on/off.
local tipsFrame, tipsKey
local TIPS_MIN_W, TIPS_MIN_H, TIPS_MAX_W, TIPS_MAX_H = 180, 160, 800, 900

local function tipsUnitInfo(unit)
	if not (UnitExists and UnitExists(unit)) or UnitIsPlayer(unit) then return nil end
	local guid = UnitGUID(unit)
	local kind, id = guid and guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
	return { npcName = UnitName(unit), npcId = tonumber(id), tips = {}, items = {}, unit = unit }
end

local function tipsWhere(info)
	if not info.map then return nil end
	local name = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(info.map)
	name = name and name.name
	local x, y = tonumber(info.x), tonumber(info.y)
	if x and y then
		if x <= 1 and y <= 1 then x, y = x * 100, y * 100 end
		return string.format("%s  %.1f, %.1f", name or "", x, y)
	end
	return name
end

local function tipsLine(f, i)
	local fs = f.lines[i]
	if not fs then
		fs = f.content:CreateFontString(nil, "OVERLAY")
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(true)
		f.lines[i] = fs
	end
	return fs
end

local function layoutTips()
	local f = tipsFrame
	if not f or not f:IsShown() then return end
	local info = (NG.CurrentStepInfo and NG:CurrentStepInfo()) or tipsUnitInfo("target")
	local size = tonumber(NG:Get("fontSize")) or 11
	local text = NG:Color("text") or { 1, 1, 1, 1 }
	local accent = NG:Color("accent") or { 0.9, 0.73, 0.4, 1 }
	local bw = f.psSkinned and math.floor((f.body:GetWidth() or 0) + 0.5) or (f:GetWidth() - 16)
	if bw < 60 then bw = f:GetWidth() - 16 end
	local bh = f.psSkinned and (f.body:GetHeight() or 0) or (f:GetHeight() - 36)
	if bh < 60 then bh = f:GetHeight() - 36 end
	local inner = math.max(60, bw - 12)
	for _, fs in ipairs(f.lines) do fs:Hide() end
	local rows, n = {}, 0
	local function put(str, sz, c)
		if type(str) ~= "string" or str == "" then return end
		n = n + 1
		local fs = tipsLine(f, n)
		NG:StyleText(fs, sz)
		fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
		fs:SetWidth(inner)
		fs:SetText(str)
		fs:Show()
		rows[#rows + 1] = fs
	end
	local dim = { text[1] * 0.75, text[2] * 0.75, text[3] * 0.75, 1 }
	if not info then
		put("No NPC or tips for this step. Target an NPC to see it here.", size - 1, dim)
	else
		local name = info.npcName
		local first = info.items and info.items[1]
		if (not name or name == "") and first then
			name = first.name or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(first.id)) or ""
		end
		put(name, size + 3, accent)
		if info.objectName and info.objectName ~= name then
			put((info.objectName:gsub("%+$","")), name and size or size + 3, name and text or accent)
		end
		put(info.role, size - 1, dim)
		put(tipsWhere(info), size - 1, dim)
		for _, t in ipairs(info.tips or {}) do put("\226\128\162 " .. t, size, text) end
		for i, it in ipairs(info.items or {}) do
			if i > 1 or info.npcName then
				local nm = it.name or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(it.id))
				if nm then put("Item: " .. nm, size - 1, text) end
			end
		end
	end
	-- the NPC stays pinned at the top; the text under it scrolls
	local m = f.model
	local key = info and (info.npcId and ("n" .. info.npcId) or (info.unit and ("u" .. (info.npcName or "")))) or nil
	local imgH = math.max(110, math.min(260, math.floor(bh * 0.45)))
	imgH = math.min(imgH, math.floor(bh - 70))
	local shown = false
	if key and imgH >= 60 then
		if key ~= tipsKey or not m:IsShown() then
			m:Show()
			local ok
			if info.npcId then ok = pcall(m.SetCreature, m, info.npcId) else ok = pcall(m.SetUnit, m, info.unit) end
			if ok then
				pcall(m.SetPortraitZoom, m, 0)
				pcall(m.SetCamDistanceScale, m, 1)
				pcall(m.SetFacing, m, 0)
				shown = true
			end
		else
			shown = true
		end
	end
	if shown then
		tipsKey = key
		m:ClearAllPoints()
		m:SetPoint("TOP", f.body, "TOP", 0, 0)
		m:SetSize(bw, imgH)
		m:Show()
	else
		tipsKey = nil
		pcall(m.ClearModel, m)
		m:Hide()
		imgH = 0
	end
	if not f.objIcon then
		f.objIcon = f.body:CreateTexture(nil, "ARTWORK")
		f.objIcon:SetTexture("Interface\\Icons\\INV_Box_01")
		f.objIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		f.objIcon:SetSize(64, 64)
	end
	if not shown and info and info.objectName and imgH == 0 and bh >= 150 then
		f.objIcon:ClearAllPoints()
		f.objIcon:SetPoint("TOP", f.body, "TOP", 0, -4)
		f.objIcon:Show()
		imgH = 72
		shown = true
	else
		f.objIcon:Hide()
	end
	local top = shown and (imgH + 6) or 0
	local sc = f.scroll
	sc:ClearAllPoints()
	sc:SetPoint("TOPLEFT", f.body, "TOPLEFT", 0, -top)
	sc:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", 0, 0)
	f.content:SetWidth(inner)
	local y = 0
	for _, fs in ipairs(rows) do
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, -y)
		y = y + math.max(12, fs:GetStringHeight() or 12) + 3
	end
	f.content:SetHeight(math.max(1, y))
	local viewH = math.max(1, bh - top)
	local range = math.max(0, y - viewH)
	local bar = f.bar
	bar.psBusy = true
	bar:SetMinMaxValues(0, math.max(1, range))
	bar:SetValue(math.min(sc:GetVerticalScroll() or 0, range))
	bar.psBusy = false
	sc:SetVerticalScroll(math.min(sc:GetVerticalScroll() or 0, range))
	bar:SetShown(range > 0)
	f.psRange = range
end
local function styleTips()
	local f = tipsFrame
	if not f then return end
	local locked = NG:Get("lockFrames")
	f.grip:SetShown(not locked)
	if f.psSkinned then
		-- the tracker's own window look (its frame, name row, theme colours, borders): the plain
		-- fill, strip, edges and title below are not drawn; the text starts under the name row
		f.bg:Hide(); f.head:Hide(); f.title:Hide()
		for _, e in ipairs(f.edges) do e:Hide() end
		local LT = NG.Legacy and NG.Legacy.Theme
		if LT and LT.Repaint then LT.Repaint(f) end
		local ins = math.max(rawget(f, "psFrameInset") or 0, 8) + 2
		local headH = rawget(f, "psGuideHeadH") or 24
		f.body:ClearAllPoints()
		f.body:SetPoint("TOPLEFT", f, "TOPLEFT", ins, -(headH + 6))
		f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ins, ins)
		f.close:ClearAllPoints()
		f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -2)
		f:SetMovable(true)
		f:SetResizable(true)
		return
	end
	local hideBg = NG:Get("hideBackground")
	NG:Fill(f.bg, NG:Color("background"), hideBg and 0.35 or nil)
	NG:Fill(f.head, NG:Color("list"))
	local a = NG:Color("accent") or { 0.9, 0.73, 0.4, 1 }
	for _, e in ipairs(f.edges) do e:SetColorTexture(a[1], a[2], a[3], 0.35) end
	local size = tonumber(NG:Get("fontSize")) or 11
	NG:StyleText(f.title, size)
	f.title:SetTextColor(a[1], a[2], a[3], 1)
	local locked = NG:Get("lockFrames")
	f.grip:SetShown(not locked)
	f:SetMovable(true)
	f:SetResizable(true)
end

local function ensureTips()
	if tipsFrame then return tipsFrame end
	local f = CreateFrame("Frame", "NolvusGuidesNpcTips", UIParent)
	tipsFrame = f
	f:SetSize(260, 340)
	f:SetClampedToScreen(true)
	f:SetFrameStrata("MEDIUM")
	f:SetMovable(true)
	f:SetResizable(true)
	if f.SetResizeBounds then f:SetResizeBounds(TIPS_MIN_W, TIPS_MIN_H, TIPS_MAX_W, TIPS_MAX_H) end
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if not NG:Get("lockFrames") then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		NG:SavePosition("npcTips", self)
		if NG.KeepNpcTipsClear then NG:KeepNpcTipsClear(self) end
	end)
	f.bg = f:CreateTexture(nil, "BACKGROUND")
	f.bg:SetAllPoints()
	f.head = f:CreateTexture(nil, "BORDER")
	f.head:SetPoint("TOPLEFT")
	f.head:SetPoint("TOPRIGHT")
	f.head:SetHeight(22)
	f.edges = {}
	for i, pt in ipairs({ "TOP", "BOTTOM" }) do
		local e = f:CreateTexture(nil, "ARTWORK")
		e:SetHeight(1)
		e:SetPoint(pt .. "LEFT")
		e:SetPoint(pt .. "RIGHT")
		f.edges[i] = e
	end
	for i, pt in ipairs({ "LEFT", "RIGHT" }) do
		local e = f:CreateTexture(nil, "ARTWORK")
		e:SetWidth(1)
		e:SetPoint("TOP" .. pt)
		e:SetPoint("BOTTOM" .. pt)
		f.edges[2 + i] = e
	end
	f.title = f:CreateFontString(nil, "OVERLAY")
	NG:StyleText(f.title, 12)
	f.title:SetPoint("TOPLEFT", 8, -5)
	f.title:SetPoint("TOPRIGHT", -24, -5)
	f.title:SetJustifyH("LEFT")
	f.title:SetText("NPC & Tips")
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetSize(20, 20)
	close:SetPoint("TOPRIGHT", 1, 1)
	f.close = close
	close:SetScript("OnClick", function() NG:Set("npcTips", false) end)
	f.body = CreateFrame("Frame", nil, f)
	f.body:SetPoint("TOPLEFT", 8, -28)
	f.body:SetPoint("BOTTOMRIGHT", -8, 8)
	f.lines = {}
	f.model = CreateFrame("PlayerModel", nil, f.body)
	f.model:Hide()
	f.scroll = CreateFrame("ScrollFrame", nil, f.body)
	f.scroll:SetClipsChildren(true)
	f.content = CreateFrame("Frame", nil, f.scroll)
	f.content:SetSize(100, 1)
	f.scroll:SetScrollChild(f.content)
	local bar = CreateFrame("Slider", nil, f.body)
	bar:SetOrientation("VERTICAL")
	bar:SetWidth(8)
	bar:SetPoint("TOPRIGHT", f.scroll, "TOPRIGHT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", f.scroll, "BOTTOMRIGHT", 0, 0)
	bar:SetFrameLevel(f.scroll:GetFrameLevel() + 5)
	bar.Track = bar:CreateTexture(nil, "BACKGROUND")
	bar.Track:SetAllPoints(bar)
	bar.Track:SetColorTexture(0, 0, 0, 0.35)
	bar:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
	local th = bar:GetThumbTexture()
	th:SetSize(8, 36)
	th:SetVertexColor(0.75, 0.62, 0.35, 0.9)
	bar:SetMinMaxValues(0, 1)
	bar:SetValueStep(1)
	bar:SetObeyStepOnDrag(false)
	bar:SetScript("OnValueChanged", function(self, v)
		if not self.psBusy then f.scroll:SetVerticalScroll(v) end
	end)
	bar:Hide()
	f.bar = bar
	local function wheel(_, d)
		local range = f.psRange or 0
		if range <= 0 then return end
		local v = math.max(0, math.min(range, (f.scroll:GetVerticalScroll() or 0) - d * 36))
		f.scroll:SetVerticalScroll(v)
		f.bar.psBusy = true
		f.bar:SetValue(v)
		f.bar.psBusy = false
	end
	f.scroll:EnableMouseWheel(true)
	f.scroll:SetScript("OnMouseWheel", wheel)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", wheel)
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetScript("OnMouseDown", function() if not NG:Get("lockFrames") then f:StartSizing("BOTTOMRIGHT") end end)
	grip:SetScript("OnMouseUp", function()
		f:StopMovingOrSizing()
		NG:SavePosition("npcTips", f)
		layoutTips()
	end)
	f.grip = grip
	f:SetScript("OnSizeChanged", function() if f:IsShown() then layoutTips() end end)
	NG:RestorePosition("npcTips", f, "RIGHT", -320, 0, true)
	if NG.KeepNpcTipsClear then NG:KeepNpcTipsClear(f) end
	-- dressed as part of the tracker: the same window skin, name row, theme and borders
	local LT = NG.Legacy and NG.Legacy.Theme
	if LT and LT.Skin then
		f.psGuide, f.psHeadInside, f.psSavanna = true, true, true
		f.psTitle = "NPC & Tips"
		f.psDragStart = function() if not NG:Get("lockFrames") then f:StartMoving() end end
		f.psDragStop = function()
			f:StopMovingOrSizing()
			if f:GetParent() == UIParent then NG:SavePosition("npcTips", f) end
		end
		LT.Skin(f, "window")
		f.psSkinned = true
		-- above the skin's border art (drawn at the window's level + 500)
		close:SetFrameLevel(f:GetFrameLevel() + 600)
		grip:SetFrameLevel(f:GetFrameLevel() + 600)
	end
	styleTips()
	return f
end

-- As a tab on the tracker (the "npcTipsMode" setting): the Statistics tab's rules. It sits on the
-- tracker's edge facing the screen centre, under the crest and the Statistics tab, a compact tab
-- that slides the same window out flush against the tracker at its width (OnUpdate only while it
-- slides). Separate window is the default and stays exactly as it was.
-- Savanna dresses the window over its frame: no art reaches past its edges then
local function dressed(f)
	local k = f and rawget(f, "psSavannaKit")
	return k and k.bg and k.bg:IsShown() and true or false
end
-- how far a closed side tab reaches back past the tracker's outer art (both tabs use it, so they
-- sit in one line against the tracker): under the metal (10), or exactly on a Savanna edge; 3 else
function NG.TabTuck(host, hostL)
	local TH = NG.Legacy and NG.Legacy.Theme
	if TH and TH.Nolvus2026 and TH.Nolvus2026() then return 0 end
	if not host.psBare and dressed(host) then return hostL end
	return (not host.psBare and host.psHeadInside) and 10 or 3
end
-- the edge the guide's side tabs run down ("LEFT" / "RIGHT"), nil when they are not on the side
local function guideStripSide()
	local GF = NG.Legacy and NG.Legacy.UI and NG.Legacy.UI.GuideFrame
	if not (GF and GF.SideTabsOn and GF.SideTabsOn()) then return nil end
	return GF.InwardRight() and "RIGHT" or "LEFT"
end
-- a closed tab that moved to the other edge slides out from under the tracker (Reduce motion: no slide)
local function slideIn(f, side)
	if not (f and f.CreateAnimationGroup) or NG:Get("ui.reduceMotion") then return end
	local ag = f.psSlide
	if not ag then
		ag = f:CreateAnimationGroup()
		f.psSlideA = ag:CreateAnimation("Translation")
		f.psSlideA:SetOrder(1)
		f.psSlideA:SetDuration(0)
		f.psSlideB = ag:CreateAnimation("Translation")
		f.psSlideB:SetOrder(2)
		f.psSlideB:SetDuration(0.25)
		f.psSlideB:SetSmoothing("OUT")
		f.psSlideF = ag:CreateAnimation("Alpha")
		f.psSlideF:SetOrder(2)
		f.psSlideF:SetDuration(0.25)
		f.psSlideF:SetFromAlpha(0)
		f.psSlideF:SetToAlpha(1)
		f.psSlide = ag
	end
	local dx = side == "LEFT" and 16 or -16
	f.psSlideA:SetOffset(dx, 0)
	f.psSlideB:SetOffset(-dx, 0)
	f:SetAlpha(1)
	ag:Stop()
	ag:Play()
end
local npcTab = { t = 0, goal = 0, TAB_W = 22, TAB_H = 30, SLIDE = 0.2, LINGER = 0.75 }

local function npcTabMode() return NG:Get("npcTipsMode") == "tab" end

-- the strata just under the tracker's
local STRATA_DOWN = { TOOLTIP = "FULLSCREEN_DIALOG", FULLSCREEN_DIALOG = "FULLSCREEN", FULLSCREEN = "DIALOG",
	DIALOG = "HIGH", HIGH = "MEDIUM", MEDIUM = "LOW", LOW = "BACKGROUND", BACKGROUND = "BACKGROUND" }
function npcTab.under(host)
	return STRATA_DOWN[host and host.GetFrameStrata and host:GetFrameStrata() or "MEDIUM"] or "LOW"
end

-- its own window: never over the tracker, and never on top of it; if it lands on the tracker it
-- moves beside it, on the side facing the screen centre (#39)
function npcTab.clear(f)
	local host = NG.window
	if not (f and host and host:IsShown() and f:GetParent() == UIParent) then return end
	f:SetFrameStrata(npcTab.under(host))
	local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
	local hl, hr, ht, hb = host:GetLeft(), host:GetRight(), host:GetTop(), host:GetBottom()
	if not (l and hl) then return end
	local fs, hs = f:GetEffectiveScale(), host:GetEffectiveScale()
	l, r, t, b = l * fs, r * fs, t * fs, b * fs
	hl, hr, ht, hb = hl * hs, hr * hs, ht * hs, hb * hs
	if l >= hr or r <= hl or b >= ht or t <= hb then return end
	f:ClearAllPoints()
	if npcTab.side(host) == "RIGHT" then
		f:SetPoint("TOPLEFT", host, "TOPRIGHT", 8, 0)
	else
		f:SetPoint("TOPRIGHT", host, "TOPLEFT", -8, 0)
	end
	NG:SavePosition("npcTips", f)
end

function NG:KeepNpcTipsClear(f) npcTab.clear(f) end

function npcTab.side(host)
	-- the guide's tabs on the side: the other edge
	local strip = guideStripSide()
	if strip then return strip == "LEFT" and "RIGHT" or "LEFT" end
	local cx = host:GetCenter()
	local sx = UIParent:GetCenter()
	local scale = host:GetEffectiveScale() / UIParent:GetEffectiveScale()
	if cx and sx and cx * scale < sx then return "RIGHT" end
	return "LEFT"
end

-- under the crest, the guide's side tabs and the Statistics tab
function npcTab.down(host)
	local GF = NG.Legacy and NG.Legacy.UI and NG.Legacy.UI.GuideFrame
	-- (the guide's side tabs and the crest are on the other edge then)
	local y = (not guideStripSide()) and GF and GF.CrestDrop and GF.CrestDrop() or 0
	-- (the Statistics tab: 8 down, 30 tall, then a small gap)
	return y + 8 + 30 + 4
end

function npcTab.place(t)
	local f, clip, tab = tipsFrame, npcTab.clip, npcTab.tab
	local w = f:GetWidth()
	local left = npcTab.sideNow == "LEFT"
	local off = math.floor(w * (1 - t) + 0.5)
	-- closed: in line with the Statistics tab, against the tracker; open: against the window
	local tuck = math.floor((npcTab.tuckC or 3) * (1 - t) + 3 * t + 0.5)
	f:ClearAllPoints()
	if left then
		f:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off, 0)
		tab:ClearAllPoints()
		tab:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off - w + tuck, 0)
	else
		f:SetPoint("TOPLEFT", clip, "TOPLEFT", -off, 0)
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", clip, "TOPLEFT", w - off - tuck, 0)
	end
	f:SetShown(t > 0)
end

function npcTab.update(_, elapsed)
	local d = elapsed / npcTab.SLIDE
	local lin = npcTab.lin + (npcTab.goal > npcTab.lin and d or -d)
	if (npcTab.goal == 1 and lin >= 1) or (npcTab.goal == 0 and lin <= 0) then lin = npcTab.goal end
	npcTab.lin = lin
	npcTab.t = lin * lin * (3 - 2 * lin)
	npcTab.place(npcTab.t)
	if lin == npcTab.goal then npcTab.clip:SetScript("OnUpdate", nil) end
end

function npcTab.slide(out)
	local goal = out and 1 or 0
	npcTab.goal = goal
	npcTab.lin = npcTab.lin or npcTab.t
	if out then
		npcTab.layout()
		tipsFrame:Show()
		layoutTips()
	end
	if NG:Get("ui.reduceMotion") then
		npcTab.lin, npcTab.t = goal, goal
		npcTab.place(goal)
		npcTab.clip:SetScript("OnUpdate", nil)
	elseif npcTab.lin ~= goal then
		npcTab.clip:SetScript("OnUpdate", npcTab.update)
	end
end

function npcTab.lingerStop()
	if npcTab.linger then npcTab.linger:Cancel() end
	npcTab.linger, npcTab.away = nil, nil
end
function npcTab.lingerCheck()
	if npcTab.goal ~= 1 then npcTab.lingerStop() return end
	if npcTab.tab:IsMouseOver() or (tipsFrame:IsShown() and tipsFrame:IsMouseOver()) then
		npcTab.away = 0
		return
	end
	npcTab.away = (npcTab.away or 0) + 0.1
	if npcTab.away >= npcTab.LINGER then
		npcTab.lingerStop()
		npcTab.slide(false)
	end
end
function npcTab.onLeave()
	GameTooltip:Hide()
	if npcTab.linger or npcTab.goal ~= 1 or not (C_Timer and C_Timer.NewTicker) then return end
	npcTab.away = 0
	npcTab.linger = C_Timer.NewTicker(0.1, npcTab.lingerCheck)
end

function npcTab.build()
	if npcTab.tab then return end
	local clip = CreateFrame("Frame", nil, UIParent)
	clip:SetClipsChildren(true)
	clip:SetSize(200, 1)
	clip:Hide()
	npcTab.clip = clip
	local tab = CreateFrame("Button", "NolvusGuidesNpcTipsTab", UIParent)
	tab:SetSize(npcTab.TAB_W, npcTab.TAB_H)
	tab:RegisterForClicks("LeftButtonUp")
	-- the game's own "talk to" speech bubble
	tab.Icon = tab:CreateTexture(nil, "ARTWORK")
	tab.Icon:SetTexture("Interface\\GossipFrame\\GossipGossipIcon")
	tab.Icon:SetSize(14, 14)
	tab.Icon:SetPoint("CENTER", tab, "CENTER", 0, 0)
	tab.Bg = tab:CreateTexture(nil, "BACKGROUND", nil, -7)
	tab.Bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
	if tab.Bg.SetHorizTile then tab.Bg:SetHorizTile(true); tab.Bg:SetVertTile(true) end
	stone(tab.Bg)
	tab.Bg:SetPoint("TOPLEFT", tab, "TOPLEFT", 2, -2)
	tab.Bg:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -2, 2)
	tab.Shade = tab:CreateTexture(nil, "BACKGROUND", nil, -5)
	tab.Shade:SetColorTexture(0, 0, 0, 0.35)
	tab.Shade:SetAllPoints(tab.Bg)
	tab.Edge = CreateFrame("Frame", nil, tab, BackdropTemplateMixin and "BackdropTemplate" or nil)
	tab.Edge:SetAllPoints(tab)
	tab.Edge:EnableMouse(false)
	if tab.Edge.SetBackdrop then
		tab.Edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
		tab.Edge:SetBackdropBorderColor(0.6, 0.45, 0.25, 1)
	end
	tab.Hi = tab:CreateTexture(nil, "HIGHLIGHT")
	tab.Hi:SetAllPoints()
	tab.Hi:SetColorTexture(1, 1, 1, 0.08)
	tab:SetScript("OnClick", function() npcTab.slide(npcTab.goal ~= 1) end)
	tab:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, npcTab.sideNow == "LEFT" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
		GameTooltip:SetText("NPC & Tips")
		GameTooltip:AddLine(npcTab.goal == 1 and "Click to slide it back." or "Click to slide it out. It stays while the mouse is over it.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	tab:SetScript("OnLeave", npcTab.onLeave)
	tab:Hide()
	npcTab.tab = tab
end

-- place the tab and the window on the tracker (also after the tracker is dragged)
function npcTab.layout()
	local host, f = NG.window, tipsFrame
	if not (host and f and npcTab.tab and npcTabMode()) then return end
	local clip, tab = npcTab.clip, npcTab.tab
	local side = npcTab.side(host)
	local moved = npcTab.sideNow and npcTab.sideNow ~= side
	npcTab.sideNow = side
	-- flush against the tracker's border (its art reaches 8 past the guide window's left, 4 past its right)
	local hostL = host.psBare and 0 or (host.psHeadInside and 8 or 4)
	local hostR = host.psBare and 0 or 4
	-- the tab's reach back over that edge, the same as the Statistics tab's: under the metal, or
	-- (Savanna, no art outside the window) right on the tracker's edge
	npcTab.tuckC = NG.TabTuck(host, side == "LEFT" and hostL or hostR)
	local w = math.max(TIPS_MIN_W, math.floor((host:GetWidth() or 0) + hostL + hostR + 0.5))
	if f:GetParent() ~= clip then f:SetParent(clip) end
	f:SetClampedToScreen(false)
	f:SetWidth(w)
	clip:SetParent(host)
	-- a layer below the tracker, so no part of it ever draws over the tracker (#39)
	clip:SetFrameStrata(npcTab.under(host))
	clip:SetFrameLevel(1)
	clip:ClearAllPoints()
	local down = npcTab.down(host)
	if side == "LEFT" then
		clip:SetPoint("TOPRIGHT", host, "TOPLEFT", -hostL, -down)
	else
		clip:SetPoint("TOPLEFT", host, "TOPRIGHT", hostR, -down)
	end
	clip:SetSize(w, f:GetHeight())
	clip:Show()
	-- (under an open Statistics window, over the tracker)
	tab:SetParent(host)
	tab:SetFrameStrata(npcTab.under(host))
	tab:SetFrameLevel(2)
	f.grip:Hide()
	npcTab.place(npcTab.t)
	tab:Show()
	if moved then slideIn(tab, side) end
end
function NG:LayoutNpcTipsTab() npcTab.layout() end

-- back to its own window, where it was saved
function npcTab.release()
	if npcTab.clip then
		npcTab.clip:SetScript("OnUpdate", nil)
		npcTab.clip:Hide()
		npcTab.tab:Hide()
	end
	npcTab.lingerStop()
	npcTab.t, npcTab.lin, npcTab.goal = 0, 0, 0
	local f = tipsFrame
	if f and f:GetParent() ~= UIParent then
		f:SetParent(UIParent)
		f:SetFrameStrata("MEDIUM")
		f:SetClampedToScreen(true)
		f:ClearAllPoints()
		NG:RestorePosition("npcTips", f, "RIGHT", -320, 0, true)
		npcTab.clear(f)
	end
end

function NG:RefreshNpcTips()
	local want = NG:Get("npcTips") and not (NG.IsSuppressed and NG:IsSuppressed())
		and not (NG.window and not NG.window:IsShown())
	if not want then
		if tipsFrame then tipsFrame:Hide() end
		if npcTab.tab then npcTab.tab:Hide(); npcTab.clip:Hide() end
		return
	end
	local f = ensureTips()
	if npcTabMode() and NG.window then
		npcTab.build()
		f:SetScript("OnDragStart", nil)
		styleTips()
		f.grip:Hide()
		npcTab.layout()
		if npcTab.t > 0 then layoutTips() end
		return
	end
	npcTab.release()
	f:SetScript("OnDragStart", function(self) if not NG:Get("lockFrames") then self:StartMoving() end end)
	f:Show()
	styleTips()
	layoutTips()
end

NG:AddModule("NpcTips", function()
	NG:On("PLAYER_TARGET_CHANGED", function() if tipsFrame and tipsFrame:IsShown() then layoutTips() end end)
	NG:On("PLAYER_ENTERING_WORLD", function() NG:RefreshNpcTips() end)
	NG:On("QUEST_LOG_UPDATE", function() if tipsFrame and tipsFrame:IsShown() then layoutTips() end end)
	NG:Watch({ "npcTips", "npcTipsMode", "showWindow", "windowHidden", "standby", "hideInRaid", "suppressed", "lockFrames",
		"theme", "font", "fontSize", "customColors", "colorBackground", "colorList", "colorText",
		"hideBackground", "ui.classAccent" }, function() NG:RefreshNpcTips() end)
end)

-- Statistics slide-out: the pre-remake tracker's Statistics window (its rows, its XP tracking of
-- kills, quests, gold and time on this level, the XP bar with its rested part, its gold title),
-- in the tracker's own frame, flush against the tracker's edge that faces the screen centre,
-- with its bar-chart tab against that edge.
NG:AddModule("Statistics", function()
	local Lg = NG.Legacy
	local Theme, W = Lg and Lg.Theme, Lg and Lg.Widgets
	if not (Theme and W) then return end
	local L = Lg.L or setmetatable({}, { __index = function(_, k) return k end })
	local function Get(path) return Lg.Get and Lg.Get(path) end
	local function readable(v) return v end

	local type, ipairs, pcall, floor, ceil, max, min, format = type, ipairs, pcall, math.floor, math.ceil, math.max, math.min, string.format

	local PAD, HEAD_H, LINE_GAP = 10, 24, 3
	local PAIR_GAP, COL_GAP = 8, 14
	local BAR_PAD = 4
	local TICK = 30
	-- (a compact tab, the height of the tracker's other side buttons)
	local TAB_W, TAB_H, TAB_GAP, TAB_TOP = 22, 30, 0, 8
	local TAB_TUCK, TAB_TUCK_METAL = 3, 10
	local NO_EDGE = { l = 0, r = 0, t = 0, b = 0 }
	local TAB_MIN_W = 220
	local SLIDE, LINGER, FADE = 0.2, 0.75, 0.25

	local function textWidth(fs)
		local w = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
		return math.ceil((w or 0) + 1)
	end
	local function kitLook() return Theme.Kit and Theme.Kit() ~= nil end
	local function fontObj(...)
		for i = 1, select("#", ...) do
			local f = _G[(select(i, ...))]
			if type(f) == "table" and f.GetFont then return f end
		end
	end

	local function duration(seconds)
		if not seconds then return "-" end
		seconds = floor(seconds + 0.5)
		if seconds >= 3600 then return format(L["%dh %02dm"], floor(seconds / 3600), floor(seconds / 60) % 60) end
		if seconds >= 60 then return format(L["%dm"], floor(seconds / 60)) end
		return format(L["%ds"], seconds)
	end

	local function short(n)
		n = n or 0
		if n >= 10000 then return format("%.1fk", n / 1000) end
		return format("%d", floor(n + 0.5))
	end

	local function money()
		local m = GetMoney and readable(GetMoney())
		return type(m) == "number" and m or nil
	end

	local function moneyText(copper)
		local neg = copper < 0
		copper = neg and -copper or copper
		local s = GetMoneyString and GetMoneyString(copper, true) or format("%dg", floor(copper / 10000))
		return (neg and "-" or "+") .. s
	end

	---------------------------------------------------------------------------
	-- XP tracking (the old tracker's: rolling rate, kills and quests, time on this level)
	---------------------------------------------------------------------------

	local ROLLING, MIN_SPAN, RING, KILL_KEEP, QUEST_KEEP, MATCH = 900, 60, 256, 20, 10, 1
	local gainT, gainA, gainHead, gainN = {}, {}, 0, 0
	local kills, killHead, killN = {}, 0, 0
	local quests, questHead, questN = {}, 0, 0

	local function pushGain(t, a)
		gainHead = gainHead % RING + 1
		gainT[gainHead], gainA[gainHead] = t, a
		if gainN < RING then gainN = gainN + 1 end
	end
	local function rollingSum(now)
		local sum, i = 0, gainHead
		for _ = 1, gainN do
			if now - gainT[i] > ROLLING then break end
			sum = sum + gainA[i]
			i = i - 1
			if i < 1 then i = RING end
		end
		return sum
	end
	local function pushKill(a)
		killHead = killHead % KILL_KEEP + 1
		kills[killHead] = a
		if killN < KILL_KEEP then killN = killN + 1 end
	end
	local function popKill()
		if killN == 0 then return end
		kills[killHead] = nil
		killHead = killHead - 1
		if killHead < 1 then killHead = KILL_KEEP end
		killN = killN - 1
	end
	local function pushQuest(a)
		questHead = questHead % QUEST_KEEP + 1
		quests[questHead] = a
		if questN < QUEST_KEEP then questN = questN + 1 end
	end
	local function average(list, n, keep, head)
		if n == 0 then return nil end
		local sum, i = 0, head
		for _ = 1, n do
			sum = sum + list[i]
			i = i - 1
			if i < 1 then i = keep end
		end
		return sum / n
	end

	local session = { start = nil, xp = 0, kills = 0, quests = 0, money = nil }
	local last = { level = nil, xp = 0, xpMax = 0 }
	local lastTick
	local pendingQuest, pendingAt = 0, 0
	local unclaimed, unclaimedAt = 0, 0
	local killMsgAt
	local lastKill, lastKillAt

	local function now() return GetTime() end

	-- this character's level timing, saved with the rest of its progress
	local spare = {}
	local function levelState()
		local E = NG.Engine
		local mine = E and E.charData and NG.db and E.charData() or nil
		local s = mine and mine.xpStats or spare
		if type(s) ~= "table" then s = {} end
		if mine then mine.xpStats = s end
		if type(s.splits) ~= "table" then s.splits = {} end
		return s
	end

	local function freshLevel(s, level, partial)
		s.level = level
		s.levelSeconds, s.levelXP, s.levelKills, s.levelQuests = 0, 0, 0, 0
		s.partial = partial and true or nil
	end

	local function tick()
		local t = now()
		if lastTick then
			local s = levelState()
			s.levelSeconds = (s.levelSeconds or 0) + (t - lastTick)
		end
		lastTick = t
	end

	local function readClient()
		local level = readable(UnitLevel and UnitLevel("player"))
		local xp = readable(UnitXP and UnitXP("player"))
		local xpMax = readable(UnitXPMax and UnitXPMax("player"))
		return level, xp, xpMax
	end

	local function closeLevel(s, level)
		s.splits[level] = {
			seconds = floor((s.levelSeconds or 0) + 0.5),
			xp = s.levelXP or 0,
			kills = s.levelKills or 0,
			quests = s.levelQuests or 0,
			at = GetServerTime and GetServerTime() or nil,
			partial = s.partial,
		}
	end

	local function killSample(a)
		pushKill(a)
		session.kills = session.kills + 1
		local s = levelState()
		s.levelKills = (s.levelKills or 0) + 1
		lastKill, lastKillAt = a, now()
	end

	local function start()
		if session.start then return end
		local level, xp, xpMax = readClient()
		session.start = now()
		session.money = money()
		lastTick = now()
		if not level then return end
		local s = levelState()
		if s.level ~= level then freshLevel(s, level, (xp or 0) > 0) end
		last.level, last.xp, last.xpMax = level, xp or 0, xpMax or 0
	end

	local refresh -- redraws the window while it is out

	local function classify(d)
		local t = now()
		if pendingQuest > 0 and t - pendingAt > MATCH * 2 then pendingQuest = 0 end
		local q = min(d, pendingQuest)
		pendingQuest = pendingQuest - q
		local rest = d - q
		if rest <= 0 then return end
		if killMsgAt and t - killMsgAt <= MATCH then
			killMsgAt = nil
			killSample(rest)
		else
			unclaimed, unclaimedAt = rest, t
		end
	end

	local function onXP()
		start()
		local level, xp, xpMax = readClient()
		if not (level and xp and xpMax) then return end
		tick()
		local s = levelState()
		local d = 0
		if last.level then
			if level > last.level or xp < last.xp then
				local newLevel = max(level, last.level + 1)
				local carry = max(0, last.xpMax - last.xp)
				s.levelXP = (s.levelXP or 0) + carry
				closeLevel(s, last.level)
				freshLevel(s, newLevel, false)
				d = carry + xp
				s.levelXP = xp
				level = newLevel
			else
				d = xp - last.xp
				s.levelXP = (s.levelXP or 0) + d
			end
		end
		last.level, last.xp, last.xpMax = level, xp, xpMax
		if d > 0 then
			session.xp = session.xp + d
			pushGain(now(), d)
			classify(d)
		end
		refresh()
	end

	local function onKillMessage()
		local t = now()
		if unclaimed > 0 and t - unclaimedAt <= MATCH then
			local a = unclaimed
			unclaimed = 0
			killSample(a)
		else
			killMsgAt = t
		end
	end

	local function onTurnedIn(_, questID, xpReward)
		start()
		xpReward = tonumber(readable(xpReward)) or 0
		local s = levelState()
		session.quests = session.quests + 1
		s.levelQuests = (s.levelQuests or 0) + 1
		if xpReward <= 0 then refresh() return end
		pushQuest(xpReward)
		local t = now()
		if unclaimed > 0 and t - unclaimedAt <= MATCH then
			local a = min(unclaimed, xpReward)
			unclaimed = unclaimed - a
			xpReward = xpReward - a
		elseif lastKill and lastKillAt and t - lastKillAt <= MATCH and lastKill == xpReward then
			popKill()
			session.kills = session.kills - 1
			s.levelKills = max(0, (s.levelKills or 0) - 1)
			lastKill = nil
			xpReward = 0
		end
		if xpReward > 0 then
			pendingQuest, pendingAt = pendingQuest + xpReward, t
		end
		refresh()
	end

	local stats = {}
	local function getStats()
		start()
		local level, xp, xpMax = readClient()
		level, xp, xpMax = level or last.level or 0, xp or last.xp or 0, xpMax or last.xpMax or 0
		local t = now()
		local s = levelState()
		local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel() or nil
		local maxed = xpMax <= 0 or (maxLevel ~= nil and level >= maxLevel)
		local remaining = maxed and 0 or max(0, xpMax - xp)
		local rested = readable(GetXPExhaustion and GetXPExhaustion()) or 0
		local sessionSeconds = session.start and (t - session.start) or 0
		local sessionRate = session.xp / max(sessionSeconds, MIN_SPAN) * 3600
		local rollingRate = rollingSum(t) / max(min(sessionSeconds, ROLLING), MIN_SPAN) * 3600
		local rate = rollingRate > 0 and rollingRate or sessionRate
		local avgKill = average(kills, killN, KILL_KEEP, killHead)
		local avgQuest = average(quests, questN, QUEST_KEEP, questHead)
		stats.level, stats.xp, stats.xpMax, stats.remaining = level, xp, xpMax, remaining
		stats.percent = xpMax > 0 and xp / xpMax * 100 or 100
		stats.rested = rested
		stats.restedPercent = xpMax > 0 and rested / xpMax * 100 or 0
		stats.maxed = maxed
		stats.sessionXP, stats.sessionSeconds = session.xp, sessionSeconds
		stats.sessionRate, stats.rollingRate, stats.rate = sessionRate, rollingRate, rate
		stats.timeToLevel = (not maxed and rate > 0) and remaining / rate * 3600 or nil
		stats.sessionKills, stats.sessionQuests = session.kills, session.quests
		stats.avgKillXP, stats.avgQuestXP = avgKill, avgQuest
		stats.killsToLevel = (not maxed and avgKill and avgKill > 0) and ceil(remaining / avgKill) or nil
		stats.questsToLevel = (not maxed and avgQuest and avgQuest > 0) and ceil(remaining / avgQuest) or nil
		stats.levelSeconds = (s.levelSeconds or 0) + (lastTick and (t - lastTick) or 0)
		stats.splits = s.splits
		return stats
	end

	---------------------------------------------------------------------------
	-- The window
	---------------------------------------------------------------------------

	local function style() return Theme.TRACKER_STYLE end
	local function pads(p)
		local S = p.psFramed and style()
		if S then
			return Theme.TrackerPadX(), S.titleY + S.titleH, S.headGap, S.padB
		end
		return PAD, HEAD_H, 2, PAD
	end

	local function paintHead(p)
		local head, kit = p.head, kitLook()
		if (p.psBare and true or false) ~= kit then
			p.psBare = kit or nil
			if Theme.Repaint then Theme.Repaint(p) end
		end
		local framed = p.psFramed
		local S = framed and style()
		local padX, headH, gap = pads(p)
		head:ClearAllPoints()
		if S then
			head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -S.titleY)
			head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -S.titleY)
			head:SetHeight(S.titleH)
			-- over the border art (its top corners), as the game's own title row
			head:SetFrameLevel(p:GetFrameLevel() + 21)
		else
			head:SetFrameLevel(p:GetFrameLevel() + 1)
			head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
			head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
			head:SetHeight(headH)
		end
		p.body:ClearAllPoints()
		p.body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", padX, -gap)
		p.body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -padX, -gap)
		head.Bg:SetShown(kit and not framed)
		if framed then
			-- the tracker's own header: its gold name centred in the metal's title row
			local tf = fontObj(S.titleFont, "GameFontNormal")
			if tf then head.Title:SetFontObject(tf) end
			local r, g, b
			if Theme.SavannaTitleColor then
				r, g, b = Theme.SavannaTitleColor(S.titleColor)
			elseif type(S.titleColor) == "table" then
				r, g, b = S.titleColor[1], S.titleColor[2], S.titleColor[3]
			end
			if Theme.ApplyTextColor then
				Theme.ApplyTextColor(head.Title, r, g, b)
			elseif type(r) == "number" and type(g) == "number" and type(b) == "number" then
				head.Title:SetTextColor(r, g, b)
			end
			head.Title:SetJustifyH("CENTER")
		elseif kit then
			head.Bg:SetAtlas("ui-questtracker-primary-objective-header", false)
			local hf = fontObj("ObjectiveTrackerHeaderFont", "GameFontNormalMed2", "GameFontNormal")
			if hf then head.Title:SetFontObject(hf) end
			head.Title:SetTextColor(1, 0.82, 0)
			head.Title:SetJustifyH("LEFT")
		else
			if Theme.Font then Theme.Font(head.Title, "heading") end
			W.Color(head.Title, "title")
		end
		head:EnableMouse(false)
		head.Title:ClearAllPoints()
		if framed then
			head.Title:SetPoint("LEFT", head, "LEFT", padX, 0)
			head.Title:SetPoint("RIGHT", head, "RIGHT", -padX, 0)
		else
			head.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
			head.Title:SetPoint("RIGHT", head, "RIGHT", -PAD, 0)
		end
	end

	-- the tracker's own frame on the window (its border, solid stone and title row) when the tracker
	-- wears it; false otherwise (the skin's own look)
	local function frameAs(p, want)
		want = want and kitLook() and Theme.TrackerBackdrop and style() and true or nil
		p.psFramed = want
		paintHead(p)
		local framed = want and Theme.TrackerBackdrop(p, true) or false
		if not framed and Theme.TrackerBackdrop then Theme.TrackerBackdrop(p, false) end
		if (framed and true or nil) ~= want then
			p.psFramed = framed and true or nil
			paintHead(p)
		end
		return framed
	end

	local p -- the window
	local function newPanel()
		p = CreateFrame("Frame", "NolvusGuidesStats", UIParent)
		p:EnableMouse(true)
		p:SetSize(300, HEAD_H)
		p.psLight = true
		p.psGuide = true
		p.psSavanna = true -- part of the tracker: the second theme dresses it when chosen
		if Theme.Skin then Theme.Skin(p, "window") end
		local head = CreateFrame("Frame", nil, p)
		head:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
		head:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
		head:SetHeight(HEAD_H)
		head.Bg = head:CreateTexture(nil, "BACKGROUND")
		head.Bg:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
		head.Bg:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
		head.Bg:Hide()
		head.Title = W.Text(head, "heading", "title")
		head.Title:SetText(L["Statistics"])
		head.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
		head.Title:SetPoint("RIGHT", head, "RIGHT", -PAD, 0)
		p.head = head
		p.body = CreateFrame("Frame", nil, p)
		p.body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", PAD, -2)
		p.body:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -PAD, -2)
		p.body:SetHeight(1)
		p:Hide()
		return p
	end

	local function pair(i)
		p.pairs = p.pairs or {}
		local r = p.pairs[i]
		if not r then
			r = {}
			r.L = W.Text(p.body, "small", "textDim")
			r.V = W.Text(p.body, "number", "text")
			r.V:SetJustifyH("RIGHT")
			p.pairs[i] = r
		end
		r.L:Show(); r.V:Show()
		return r
	end

	local function statRows()
		local rows = {}
		local function add(label, value) rows[#rows + 1] = { label, value } end
		local st = getStats()
		if st then
			if st.maxed then
				add(L["Level"], format("%d", st.level or 0))
			else
				add(L["Level"], format("%d  (%.1f%%)", st.level or 0, st.percent or 0))
				add(L["XP to level"], short(st.remaining))
				add(L["XP per hour"], st.rate and st.rate > 0 and short(st.rate) or "-")
				add(L["Time to level"], st.timeToLevel and duration(st.timeToLevel) or "-")
				if st.killsToLevel then add(L["Kills to level"], format("%d", st.killsToLevel)) end
				if st.questsToLevel then add(L["Quests to level"], format("%d", st.questsToLevel)) end
				if (st.rested or 0) > 0 then add(L["Rested XP"], format("%s  (%.0f%%)", short(st.rested), st.restedPercent or 0)) end
				add(L["Time on this level"], duration(st.levelSeconds))
			end
			add(L["Session time"], duration(st.sessionSeconds))
			add(L["XP this session"], short(st.sessionXP))
			add(L["Quests turned in"], format("%d", st.sessionQuests or 0))
			add(L["Kills"], format("%d", st.sessionKills or 0))
		end
		local nowMoney = money()
		if nowMoney and session.money then
			local d = nowMoney - session.money
			add(L["Gold this session"], moneyText(d))
			local secs = session.start and (GetTime() - session.start) or 0
			if secs >= 300 and d ~= 0 then add(L["Gold per hour"], moneyText(floor(d / secs * 3600))) end
		end
		local gp = NG.guideProgress
		if type(gp) == "table" and type(gp.at) == "number" and type(gp.total) == "number" and gp.total > 0 then
			add(L["Guide progress"], format("%d / %d  (%d%%)", gp.at, gp.total, floor(gp.at / gp.total * 100 + 0.5)))
		end
		return rows
	end

	local function num(n) return (BreakUpLargeNumbers and BreakUpLargeNumbers(n)) or tostring(n) end
	local function pct(a, b) return (b and b > 0) and format("%.1f%%", a / b * 100) or "" end
	local function call(f, ...)
		if type(f) ~= "function" then return nil end
		local ok, a, b, c, d = pcall(f, ...)
		if ok then return a, b, c, d end
	end

	local XPBAR = { color = { 0.58, 0.0, 0.55 }, rest = { 0.0, 0.39, 0.88, 0.6 },
		read = function()
			local G = GameRulesUtil
			if G and G.CanShowExperienceBar then
				if not call(G.CanShowExperienceBar) then return nil end
			elseif call(IsXPUserDisabled) then return nil end
			local cur, mx = readable(call(UnitXP, "player")), readable(call(UnitXPMax, "player"))
			if type(cur) ~= "number" or type(mx) ~= "number" or mx <= 0 then return nil end
			local rested = readable(call(GetXPExhaustion))
			rested = type(rested) == "number" and rested or 0
			local lv = readable(call(UnitLevel, "player"))
			local lines = { format(L["%s / %s XP (%s)"], num(cur), num(mx), pct(cur, mx)), format(L["%s XP to level"], num(mx - cur)) }
			if rested > 0 then lines[#lines + 1] = format(L["Rested: %s XP (%s)"], num(rested), pct(rested, mx)) end
			return cur, mx, rested, format(L["Level %d"], type(lv) == "number" and lv or 0), lines
		end }

	local function barTooltip(self)
		local d = self.psData
		if not d then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(d.title or "", 1, 0.82, 0)
		for _, l in ipairs(d.lines or {}) do GameTooltip:AddLine(l, 1, 1, 1) end
		GameTooltip:Show()
	end

	local STATS_XP_H = 8
	local function layoutStatsXp(inner, y)
		local b = p.XpBar
		if not b then
			b = CreateFrame("StatusBar", nil, p.body)
			b:SetStatusBarTexture(Theme.Media("white"))
			b:SetMinMaxValues(0, 1)
			b:EnableMouse(true)
			b:SetHitRectInsets(0, 0, -BAR_PAD, -BAR_PAD)
			b.Bg = b:CreateTexture(nil, "BACKGROUND")
			b.Bg:SetAllPoints()
			b.Bg:SetColorTexture(0, 0, 0, 0.55)
			b.Rest = b:CreateTexture(nil, "BORDER")
			b.Rest:SetTexture(Theme.Media("white"))
			b.Rest:Hide()
			b:SetScript("OnEnter", barTooltip)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			p.XpBar = b
		end
		local def = XPBAR
		local cur, mx, rested, title, lines
		if Get("ui.xpBar") ~= false then
			local ok
			ok, cur, mx, rested, title, lines = pcall(def.read)
			if not ok then cur = nil end
		end
		if not (cur and mx) then
			b:Hide()
			return 0
		end
		local c = def.color
		b:SetStatusBarColor(c[1], c[2], c[3], 1)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", p.body, "TOPLEFT", 0, -y)
		b:SetSize(inner, STATS_XP_H)
		b:SetMinMaxValues(0, mx)
		b:SetValue(min(cur, mx))
		if (rested or 0) > 0 then
			local x0 = inner * min(cur, mx) / mx
			local x1 = inner * min(mx, cur + rested) / mx
			b.Rest:ClearAllPoints()
			b.Rest:SetPoint("TOPLEFT", b, "TOPLEFT", x0, 0)
			b.Rest:SetSize(max(1, x1 - x0), STATS_XP_H)
			b.Rest:SetVertexColor(def.rest[1], def.rest[2], def.rest[3], def.rest[4])
			b.Rest:SetShown(x1 - x0 >= 1)
		else
			b.Rest:Hide()
		end
		b.psData = { title = title, lines = lines }
		b:Show()
		return STATS_XP_H
	end

	-- two columns in the slide-out (as the old tracker's), at least the tracker's width
	local function layoutStats(hostW)
		p.head.Title:SetText(L["Statistics"])
		if p.pairs then for _, r in ipairs(p.pairs) do r.L:Hide(); r.V:Hide() end end
		p.body:Show()
		local padX, headH, gap, padB = pads(p)
		local rows = statRows()
		local need, lineH = 0, 13
		for i, row in ipairs(rows) do
			local r = pair(i)
			r.L:SetWordWrap(false); r.V:SetWordWrap(false)
			r.L:SetWidth(0); r.V:SetWidth(0)
			r.L:SetText(row[1]); r.V:SetText(row[2])
			r.lw, r.vw = textWidth(r.L), textWidth(r.V)
			need = max(need, r.lw + PAIR_GAP + r.vw)
			lineH = max(lineH, floor(r.V:GetStringHeight() + 0.5), floor(r.L:GetStringHeight() + 0.5))
		end
		local cols = #rows > 1 and 2 or 1
		local inner = max(TAB_MIN_W - padX * 2, cols * need + (cols - 1) * COL_GAP, (hostW or 0) - padX * 2)
		p.tabW = inner + padX * 2
		local colW = floor((inner - (cols - 1) * COL_GAP) / cols)
		local y = 0
		for i in ipairs(rows) do
			local r = p.pairs[i]
			local c = (i - 1) % cols
			local x = c * (colW + COL_GAP)
			r.L:ClearAllPoints(); r.V:ClearAllPoints()
			r.L:SetPoint("TOPLEFT", p.body, "TOPLEFT", x, -y)
			r.V:SetPoint("TOPLEFT", p.body, "TOPLEFT", x + colW - r.vw, -y)
			r.V:SetWidth(r.vw)
			r.L:SetWidth(max(20, min(r.lw, colW - r.vw - PAIR_GAP)))
			if c == cols - 1 or i == #rows then y = y + lineH + LINE_GAP end
		end
		p.statCols = cols
		local barH = layoutStatsXp(inner, y)
		if barH > 0 then
			y = y + barH + (p.psFramed and 0 or BAR_PAD)
			p.body:SetHeight(max(1, y))
			return floor(headH + gap + y + padB + 0.5)
		end
		p.body:SetHeight(max(1, y))
		return floor(headH + gap + y + padB - LINE_GAP + 0.5)
	end

	---------------------------------------------------------------------------
	-- The pull-out tab
	---------------------------------------------------------------------------

	local drawer = { t = 0, goal = 0 }
	local tab, clip, ticker
	local layoutTab

	local function reduceMotion() return Get("ui.reduceMotion") and true or false end

	-- the tracker's edge that faces the screen centre
	local function openSide(host)
		-- the guide's tabs on the side: the other edge
		local strip = guideStripSide()
		if strip then return strip == "LEFT" and "RIGHT" or "LEFT" end
		local cx = host and host:GetCenter()
		local sx = UIParent:GetCenter()
		local scale = host and host:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
		if cx and sx and cx * scale < sx then return "RIGHT" end
		return "LEFT"
	end

	-- (the window's border art reaches past it: the clip holds that reach too; closed, the whole of it
	-- sits past the clip's host-side edge)
	local function place(t)
		local w = p.tabW or TAB_MIN_W
		local m = drawer.edge or NO_EDGE
		local left = drawer.side == "LEFT"
		local full = w + m.l + m.r
		local off = floor(full * (1 - t) + 0.5)
		p:ClearAllPoints()
		if left then
			p:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off - m.r, -m.t)
		else
			p:SetPoint("TOPLEFT", clip, "TOPLEFT", -off + m.l, -m.t)
		end
		-- the tab against the window's outer border edge (closed: against the tracker's), tucked under it
		local tuck = floor((drawer.tuckC or TAB_TUCK) * (1 - t) + (drawer.tuckO or TAB_TUCK) * t + 0.5)
		tab:ClearAllPoints()
		if left then
			tab:SetPoint("TOPRIGHT", clip, "TOPRIGHT", off - full + tuck, -m.t - TAB_TOP)
		else
			tab:SetPoint("TOPLEFT", clip, "TOPLEFT", full - off - tuck, -m.t - TAB_TOP)
		end
		p:SetShown(t > 0)
	end

	local function setTicker(on)
		if on and not ticker and C_Timer and C_Timer.NewTicker then
			ticker = C_Timer.NewTicker(TICK, function() if layoutTab then layoutTab() end end)
		elseif not on and ticker then
			ticker:Cancel()
			ticker = nil
		end
	end

	local function slideUpdate(_, elapsed)
		local d = elapsed / SLIDE
		local lin = drawer.lin + (drawer.goal > drawer.lin and d or -d)
		if (drawer.goal == 1 and lin >= 1) or (drawer.goal == 0 and lin <= 0) then lin = drawer.goal end
		drawer.lin = lin
		drawer.t = lin * lin * (3 - 2 * lin)
		place(drawer.t)
		if lin == drawer.goal then
			clip:SetScript("OnUpdate", nil)
			if lin == 0 then setTicker(false) end
		end
	end

	local function slide(out)
		local goal = out and 1 or 0
		drawer.goal = goal
		drawer.lin = drawer.lin or drawer.t
		if out then layoutTab() end
		if reduceMotion() then
			drawer.lin, drawer.t = goal, goal
			place(goal)
			clip:SetScript("OnUpdate", nil)
		elseif drawer.lin ~= goal then
			clip:SetScript("OnUpdate", slideUpdate)
		end
		setTicker(out)
	end

	-- open while the mouse is over the tab or the window; slides back once both are left for LINGER
	local LINGER_TICK = 0.1
	local function lingerStop()
		if drawer.linger then drawer.linger:Cancel() end
		drawer.linger, drawer.away = nil, nil
	end
	local function lingerCheck()
		if drawer.goal ~= 1 then lingerStop(); return end
		if (tab and tab:IsMouseOver()) or (p and p:IsShown() and p:IsMouseOver()) then
			drawer.away = 0
			return
		end
		drawer.away = (drawer.away or 0) + LINGER_TICK
		if drawer.away >= LINGER then
			lingerStop()
			slide(false)
		end
	end
	local function onLeave()
		GameTooltip:Hide()
		if drawer.linger or drawer.goal ~= 1 or not (C_Timer and C_Timer.NewTicker) then return end
		drawer.away = 0
		drawer.linger = C_Timer.NewTicker(LINGER_TICK, lingerCheck)
	end

	-- a short fade when the tab moves to the other edge (OnUpdate only while it runs)
	local function fadeIn(f)
		f:SetAlpha(0)
		f.psFade = 0
		f:SetScript("OnUpdate", function(self, e)
			self.psFade = self.psFade + e
			local a = min(1, self.psFade / FADE)
			self:SetAlpha(a)
			if a >= 1 then self:SetScript("OnUpdate", nil) end
		end)
	end

	local function buildTab()
		if tab then return end
		newPanel()
		clip = CreateFrame("Frame", nil, UIParent)
		clip:SetClipsChildren(true)
		clip:SetSize(TAB_MIN_W, 1)
		clip:Hide()
		tab = CreateFrame("Button", "NolvusGuidesStatsTab", UIParent)
		tab:SetSize(TAB_W, TAB_H)
		tab:RegisterForClicks("LeftButtonUp")
		local BARS_ICON = { { 0.35, 0.85, 0.45, 7 }, { 1, 0.78, 0.2, 12 }, { 0.35, 0.65, 1, 17 } }
		tab.Bars = {}
		for i, b in ipairs(BARS_ICON) do
			local t = tab:CreateTexture(nil, "ARTWORK")
			t:SetTexture(Theme.Media("white"))
			t:SetVertexColor(b[1], b[2], b[3], 1)
			t:SetSize(4, b[4])
			t:SetPoint("BOTTOMLEFT", tab, "BOTTOM", -7 + (i - 1) * 5, (TAB_H - 17) / 2)
			tab.Bars[i] = t
		end
		-- the tracker's own stone and a bronze edge: a tab of the tracker, not a loose icon
		tab.Bg = tab:CreateTexture(nil, "BACKGROUND", nil, -7)
		tab.Bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
		if tab.Bg.SetHorizTile then tab.Bg:SetHorizTile(true); tab.Bg:SetVertTile(true) end
		stone(tab.Bg)
		tab.Bg:SetPoint("TOPLEFT", tab, "TOPLEFT", 2, -2)
		tab.Bg:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -2, 2)
		tab.Shade = tab:CreateTexture(nil, "BACKGROUND", nil, -5)
		tab.Shade:SetColorTexture(0, 0, 0, 0.35)
		tab.Shade:SetAllPoints(tab.Bg)
		tab.Edge = CreateFrame("Frame", nil, tab, BackdropTemplateMixin and "BackdropTemplate" or nil)
		tab.Edge:SetAllPoints(tab)
		tab.Edge:EnableMouse(false)
		if tab.Edge.SetBackdrop then
			tab.Edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
			tab.Edge:SetBackdropBorderColor(0.6, 0.45, 0.25, 1)
		end
		tab.Hi = tab:CreateTexture(nil, "HIGHLIGHT")
		tab.Hi:SetAllPoints()
		tab.Hi:SetTexture(Theme.Media("white"))
		tab.Hi:SetVertexColor(1, 1, 1, 0.08)
		tab:SetScript("OnClick", function() slide(drawer.goal ~= 1) end)
		tab:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, drawer.side == "LEFT" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
			GameTooltip:SetText(L["Statistics"])
			GameTooltip:AddLine(drawer.goal == 1 and L["Click to slide it back."] or L["Click to slide it out. It stays while the mouse is over it."], 1, 1, 1, true)
			GameTooltip:Show()
		end)
		tab:SetScript("OnLeave", onLeave)
		tab:Hide()
		p:SetScript("OnLeave", function() onLeave() end)
	end

	-- how far down the tracker's inward edge the tab starts: under the crest and the guide's side tabs
	local function downBy(host)
		local GF = Lg.UI and Lg.UI.GuideFrame
		-- (the guide's side tabs and the crest are on the other edge then)
		if guideStripSide() then return 0 end
		return GF and GF.CrestDrop and GF.CrestDrop() or 0
	end

	layoutTab = function()
		local host = NG.window
		if not (host and p and tab) then return end
		local side = openSide(host)
		local moved = drawer.side and drawer.side ~= side
		drawer.side = side
		if p:GetParent() ~= clip then p:SetParent(clip) end
		p:SetClampedToScreen(false)
		-- the tracker's own background and border (kit looks; the skin leaves the window bare there)
		local framed = frameAs(p, not host.psBare)
		drawer.edge = framed and Theme.TRACKER_BORDER_OUT or NO_EDGE
		-- the tab tucks under the metal it meets (the guide window's, the window's), else just under the edge
		local hostL = host.psBare and 0 or (host.psHeadInside and 8 or 4)
		local hostR = host.psBare and 0 or 4
		drawer.tuckC = NG.TabTuck(host, side == "LEFT" and hostL or hostR)
		drawer.tuckO = framed and (dressed(p) and (side == "LEFT" and drawer.edge.l or drawer.edge.r) or TAB_TUCK_METAL) or TAB_TUCK
		local ok, h = pcall(layoutStats, (host:GetWidth() or 0) + hostL + hostR - (drawer.edge.l + drawer.edge.r))
		if not ok then
			if geterrorhandler then geterrorhandler()(h) end
			h = HEAD_H
		end
		local w = p.tabW or TAB_MIN_W
		p:SetSize(w, h)
		clip:SetParent(host)
		clip:SetFrameStrata(host:GetFrameStrata() or "MEDIUM")
		clip:SetFrameLevel(host:GetFrameLevel() + 5)
		clip:ClearAllPoints()
		-- flush against the tracker's border (its art reaches 8 past the guide window's left, 4 past
		-- its right), under the crest
		local m = drawer.edge
		local down = downBy(host)
		if side == "LEFT" then
			clip:SetPoint("TOPRIGHT", host, "TOPLEFT", -TAB_GAP - hostL, m.t - down)
		else
			clip:SetPoint("TOPLEFT", host, "TOPRIGHT", TAB_GAP + hostR, m.t - down)
		end
		clip:SetSize(w + m.l + m.r, h + m.t + m.b)
		clip:Show()
		tab:SetParent(host)
		tab:SetFrameStrata(host:GetFrameStrata() or "MEDIUM")
		tab:SetFrameLevel(host:GetFrameLevel() + 6)
		place(drawer.t)
		tab:Show()
		if moved then slideIn(tab, side) end
	end

	local function hideTab()
		setTicker(false)
		if not tab then return end
		clip:SetScript("OnUpdate", nil)
		drawer.t, drawer.lin, drawer.goal = 0, 0, 0
		lingerStop()
		tab:Hide()
		clip:Hide()
		if p then p:Hide() end
	end

	refresh = function()
		if tab and drawer.t > 0 then layoutTab() end
	end

	function NG:RefreshStatistics()
		local host = NG.window
		local show = host and host:IsShown() and not (NG.IsSuppressed and NG:IsSuppressed())
		if not show then return hideTab() end
		buildTab()
		layoutTab()
		-- the NPC & Tips tab follows the same edge (after a drag too)
		if NG.LayoutNpcTipsTab then NG:LayoutNpcTipsTab() end
	end

	NG:Watch({ "showWindow", "windowHidden", "standby", "hideInRaid", "suppressed" }, function()
		if NG.RefreshStatistics then NG:RefreshStatistics() end
	end)
	NG:On("PLAYER_ENTERING_WORLD", function()
		start()
		if NG.RefreshStatistics then NG:RefreshStatistics() end
	end)
	NG:On("PLAYER_XP_UPDATE", function(_, unit)
		if unit == nil or unit == "player" then onXP() end
	end)
	NG:On("QUEST_TURNED_IN", onTurnedIn)
	NG:On("CHAT_MSG_COMBAT_XP_GAIN", onKillMessage)
	NG:On("UPDATE_EXHAUSTION", function() refresh() end)
	NG:On("PLAYER_MONEY", function() refresh() end)
	NG:On("PLAYER_LOGOUT", tick)
	if NG.window then NG:RefreshStatistics() end
end)
