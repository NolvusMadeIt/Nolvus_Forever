local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local type, pairs, ipairs, tonumber, format = type, pairs, ipairs, tonumber, string.format
local floor, max = math.floor, math.max

local Restock = {}
QoL.Restock = Restock

local DRINK_SPELL, FOOD_SPELL = 430, 433
local ARROW, BULLET = 2, 3
local SHOOTS = { [2] = ARROW, [18] = ARROW, [3] = BULLET }
local KINDS = { "drink", "food", "ammo" }
Restock.LIMITS = { drink = 100, food = 100, ammo = 2000 }

local open = false
local button

local function amounts()
	local s = QoL.State()
	local r = s.restock
	if type(r) ~= "table" then
		r = {}
		s.restock = r
	end
	if type(r.items) ~= "table" then r.items = {} end
	return r
end

function Restock.Get(kind)
	return tonumber(amounts()[kind]) or 0
end

function Restock.Set(kind, n)
	n = tonumber(n)
	amounts()[kind] = n and n > 0 and floor(n) or nil
	ns.Fire("RESTOCK_CHANGED")
end

function Restock.GetItem(id) return tonumber(amounts().items[id]) or 0 end

function Restock.SetItem(id, n)
	n = tonumber(n)
	amounts().items[id] = n and n > 0 and floor(n) or nil
	ns.Fire("RESTOCK_CHANGED")
end

function Restock.Items() return amounts().items end

local function ammoType()
	local id = Client.WornID(Client.RANGED_SLOT)
	if not id then return nil end
	local classID, subclassID = Client.ItemKind(id)
	if classID ~= 2 then return nil end
	return SHOOTS[subclassID]
end

function Restock.KindOf(id, shoots)
	local classID, subclassID = Client.ItemKind(id)
	if classID == Client.CLASS_PROJECTILE then
		return shoots ~= nil and subclassID == shoots and "ammo" or nil
	end
	if classID ~= 0 then return nil end
	local spell = Client.ItemSpell(id)
	if not spell then return nil end
	if spell == Client.SpellName(DRINK_SPELL) then return "drink" end
	if spell == Client.SpellName(FOOD_SPELL) then return "food" end
	return nil
end

local function have(shoots)
	local out = { drink = 0, food = 0, ammo = 0 }
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			local kind = info and info.itemID and Restock.KindOf(info.itemID, shoots)
			if kind then out[kind] = out[kind] + (info.stackCount or 1) end
		end
	end
	return out
end

local function usable(i)
	local M = C_MerchantFrame
	if M and M.GetItemInfo then
		local info = M.GetItemInfo(i)
		return not info or info.isUsable ~= false
	end
	return true
end

function Restock.Plan()
	local buy, left = {}, {}
	if not QoL.On("restock") then return buy, left end
	local shoots = ammoType()
	local targets = {}
	for _, kind in ipairs(KINDS) do targets[kind] = Restock.Get(kind) end
	local items = amounts().items
	local best = {}
	local level = (UnitLevel and UnitLevel("player")) or 1
	local wantItem = {}
	for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
		local id = GetMerchantItemID(i)
		if id then
			local _, price, _, _, extendedCost = QoL.Buy.ItemInfo(i)
			if not extendedCost and (price or 0) > 0 and usable(i) then
				if (tonumber(items[id]) or 0) > 0 and not wantItem[id] then wantItem[id] = i end
				local kind = Restock.KindOf(id, shoots)
				if kind and targets[kind] > 0 then
					local lvl = Client.ItemMinLevel(id) or 0
					local b = best[kind]
					if lvl <= level and (not b or lvl > b.level or (lvl == b.level and price > b.price)) then
						best[kind] = { i = i, id = id, level = lvl, price = price }
					end
				end
			end
		end
	end
	local need = {}
	local bags = have(shoots)
	local Buy = QoL.Buy
	for _, kind in ipairs(KINDS) do
		local b = best[kind]
		if b then
			local n = targets[kind] - bags[kind] - Buy.OnTheWay(b.id)
			if n > 0 then need[b.i] = (need[b.i] or 0) + n end
		end
	end
	for id, i in pairs(wantItem) do
		local n = (tonumber(items[id]) or 0) - Client.ItemCount(id) - Buy.OnTheWay(id)
		if n > 0 then need[i] = max(need[i] or 0, n) end
	end
	local money, spent = Client.Money(), 0
	for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
		local n = need[i]
		if n then
			local id = GetMerchantItemID(i)
			local name, price, perStack, numAvailable = Buy.ItemInfo(i)
			name = name or (L["Item"] .. " " .. id)
			perStack = (perStack and perStack > 0) and perStack or 1
			local got, cost, shortItems, shortCost = Buy.Plan(n, price, perStack, numAvailable, money)
			if spent + cost > Buy.MAX_SPEND then
				left[#left + 1] = { name = name, need = n, cost = cost + shortCost, why = "cap" }
			else
				if got > 0 then
					buy[#buy + 1] = { i = i, id = id, name = name, need = n, items = got, cost = cost, price = price, perStack = perStack }
					money, spent = money - cost, spent + cost
				end
				if shortItems > 0 then left[#left + 1] = { name = name, need = shortItems, cost = shortCost, why = "money" } end
			end
		end
	end
	return buy, left
end

local function total(list)
	local t = 0
	for _, e in ipairs(list) do t = t + e.cost end
	return t
end

function Restock.Run()
	if not open then return end
	local buy, left = Restock.Plan()
	for _, e in ipairs(buy) do QoL.Buy.Purchase(e.i, e.id, e.name, e.items, e.price, e.perStack) end
	for _, e in ipairs(left) do
		if e.why == "money" then
			ns.Print(format(L["Not enough money to buy %d %s (%s)."], e.need, e.name, QoL.Money(e.cost)))
		else
			ns.Print(format(L["Left %d %s (%s) for you to buy."], e.need, e.name, QoL.Money(e.cost)))
		end
	end
	Restock.Update()
end

---------------------------------------------------------------------------
-- The button under the merchant window
---------------------------------------------------------------------------

local function makeButton()
	local W = ns.Widgets
	local parent = MerchantFrame or UIParent
	if W and W.Button then
		button = W.Button(parent, L["Restock"], function() Restock.Run() end, { primary = true })
	else
		button = CreateFrame("Button", nil, parent)
		button:SetSize(120, 26)
		button:SetScript("OnClick", function() Restock.Run() end)
	end
	button:SetFrameStrata("HIGH")
	button:ClearAllPoints()
	button:SetPoint("TOPRIGHT", parent, "BOTTOMRIGHT", 0, -4)
	button:Hide()
end

function Restock.Update()
	if not open then
		if button then button:Hide() end
		return
	end
	local buy = Restock.Plan()
	if #buy == 0 then
		if button then button:Hide() end
		return
	end
	if not button then makeButton() end
	local text = format(L["Restock (%s)"], QoL.Money(total(buy)))
	local W = ns.Widgets
	if W and W.SetButtonText and button.Label then W.SetButtonText(button, text) end
	local lines = {}
	for _, e in ipairs(buy) do lines[#lines + 1] = format("%d %s", e.items, e.name) end
	button.psTip, button.psTipLines = L["Restock"], lines
	button:Show()
end
local updateSoon = QoL.Coalesce(Restock.Update)

ns.RegisterEvent("MERCHANT_SHOW", function()
	open = true
	updateSoon()
end)
ns.RegisterEvent("MERCHANT_UPDATE", function() if open then updateSoon() end end)
ns.RegisterEvent("BAG_UPDATE_DELAYED", function() if open then updateSoon() end end)
ns.RegisterEvent("MERCHANT_CLOSED", function()
	open = false
	if button then button:Hide() end
end)
ns.On("RESTOCK_CHANGED", function() if open then updateSoon() end end)
ns.On("SETTING_CHANGED", function(path)
	if open and (path == "" or path == "qol" or path == "qol.restock") then updateSoon() end
end)

local WORDS = { drink = "drink", drinks = "drink", water = "drink", food = "food", ammo = "ammo", ammunition = "ammo", arrows = "ammo", shot = "ammo" }
local LABEL = { drink = L["Drinks"], food = L["Food"], ammo = L["Ammunition"] }
Restock.Label = LABEL

function Restock.Command(rest)
	rest = rest or ""
	local n = tonumber(rest:match("(%d+)%s*$"))
	local what = n and rest:gsub("%s*%d+%s*$", "") or rest
	what = what:match("^%s*(.-)%s*$")
	if what == "" then
		local any = false
		for _, kind in ipairs(KINDS) do
			local v = Restock.Get(kind)
			if v > 0 then
				ns.Print(format(L["Restock: %s to %d"], LABEL[kind], v))
				any = true
			end
		end
		for id, v in pairs(amounts().items) do
			local link = ns.Compat.ItemLink and ns.Compat.ItemLink(id) or (L["Item"] .. " " .. id)
			ns.Print(format(L["Restock: %s to %d"], link, v))
			any = true
		end
		if not any then ns.Print(L["Nothing to restock. Set amounts on the options page, or: /nolvus restock <item> <amount>."]) end
		return
	end
	local kind = WORDS[what:lower()]
	local id = not kind and (Client.ItemIDFromLink(what) or tonumber(what))
	if not (kind or id) or not n then
		ns.Print(L["Usage: /nolvus restock [drink|food|ammo|<item>] <amount>"])
		return
	end
	if kind then
		Restock.Set(kind, n)
		ns.Print(format(L["Restock: %s to %d"], LABEL[kind], Restock.Get(kind)))
	else
		Restock.SetItem(id, n)
		local name = what:find("|H", 1, true) and what or (L["Item"] .. " " .. id)
		if n > 0 then ns.Print(format(L["Restock: %s to %d"], name, n)) else ns.Print(format(L["Restock: %s forgotten"], name)) end
	end
end

if ns.RegisterCommand then
	ns.RegisterCommand("restock", Restock.Command, L["Amounts to restock at merchants: drink, food, ammo or an item"])
end
