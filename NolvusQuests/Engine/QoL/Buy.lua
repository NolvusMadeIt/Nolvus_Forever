





















local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local format, ceil, floor, min, max = string.format, math.ceil, math.floor, math.min, math.max

local Buy = {}
QoL.Buy = Buy

local LAND_WAIT = 1
local PENDING_WAIT = 5


local MAX_SPEND = 500000

local pending = {}


local function onTheWay(id)
	local p = pending[id]
	if not p then return 0 end
	local left = p.before + p.items - Client.ItemCount(id)
	if left <= 0 or GetTime() - p.at > PENDING_WAIT then
		pending[id] = nil
		return 0
	end
	return left
end



local function ownGuide()
	local E, G = ns.Engine, ns.Guides
	local guide = E and E.GetGuide and E.GetGuide()
	local pack = guide and G and G.Pack and G.Pack(guide.pack)
	return type(pack) == "table" and pack.official == true
end


local function wanted()
	local view, raw = QoL.CurrentStep()
	if not (view and raw) then return nil end
	local out
	for g, gv in ipairs(view.goals) do
		local goal = raw[g]
		if goal and goal.t == "buy" and goal.item and not goal.optional and QoL.Open(gv) then
			out = out or {}
			local w = out[goal.item]
			local count = goal.count or 1
			if not w or count > w.count then out[goal.item] = { count = count, name = goal.itemName } end
		end
	end
	return out
end





function Buy.Plan(need, price, perStack, numAvailable, money)
	local stacks = ceil(need / perStack)
	if numAvailable and numAvailable >= 0 then
		stacks = min(stacks, numAvailable > 0 and max(1, floor(numAvailable / perStack)) or 0)
	end
	local afford = floor(money / price)
	local short = stacks > afford and stacks - afford or 0
	stacks = stacks - short
	return stacks * perStack, stacks * price, short * perStack, short * price
end





local function itemInfo(i)
	local M = C_MerchantFrame
	if M and M.GetItemInfo then
		local info = M.GetItemInfo(i)
		if not info then return nil end
		return info.name, info.price, info.stackCount, info.numAvailable, info.hasExtendedCost
	end
	local name, _, price, perStack, numAvailable, _, _, extendedCost = GetMerchantItemInfo(i)
	return name, price, perStack, numAvailable, extendedCost
end
Buy.ItemInfo = itemInfo
Buy.OnTheWay = onTheWay
Buy.MAX_SPEND = MAX_SPEND






function Buy.Purchase(i, id, name, items, price, perStack)
	local maxStack = GetMerchantItemMaxStack(i) or perStack
	local per = maxStack >= perStack and (maxStack - maxStack % perStack) or perStack
	local left = items
	while left > 0 do
		local n = min(left, per)
		BuyMerchantItem(i, n)
		left = left - n
	end
	local p = onTheWay(id) > 0 and pending[id]
	if p then
		p.items, p.at = p.items + items, GetTime()
	else
		p = { before = Client.ItemCount(id), items = items, at = GetTime(), reported = 0 }
		pending[id] = p
	end
	if C_Timer and C_Timer.After then
		local function report()
			local got = min(Client.ItemCount(id) - p.before, p.items) - p.reported
			if got > 0 then
				p.reported = p.reported + got
				ns.Notice(format(L["Bought %d %s for %s."], got, name, QoL.Money(got * price / perStack)))
			end

			if p.reported < p.items and GetTime() - p.at < PENDING_WAIT then
				ns.After(LAND_WAIT, report)
			end
		end
		ns.After(LAND_WAIT, report)
	end
end

function Buy.Run()
	if not QoL.On("buyGoals") then return end
	local want = wanted()
	if not want then return end
	local own = ownGuide()
	local money = Client.Money()
	local spent = 0
	for i = 1, GetMerchantNumItems() do
		local id = GetMerchantItemID(i)
		local w = id and want[id]
		if w then
			want[id] = nil
			local name, price, perStack, numAvailable, extendedCost = itemInfo(i)
			name = w.name or name or ("item " .. id)
			local need = w.count - Client.ItemCount(id) - onTheWay(id)
			if need > 0 and not extendedCost and (price or 0) > 0 then
				perStack = (perStack and perStack > 0) and perStack or 1
				local items, cost, shortItems, shortCost = Buy.Plan(need, price, perStack, numAvailable, money)


				local goalCost = ceil(need / perStack) * price



				if not own or goalCost > MAX_SPEND or spent + cost > MAX_SPEND then
					ns.Print(format(L["Left %d %s (%s) for you to buy."], need, name, QoL.Money(goalCost)))
					items, shortItems = 0, 0
				end
				if shortItems > 0 then
					ns.Print(format(L["Not enough money to buy %d %s (%s)."], shortItems, name, QoL.Money(shortCost)))
				end
				if items > 0 then
					Buy.Purchase(i, id, name, items, price, perStack)
					money = money - cost
					spent = spent + cost

				end
			end
		end
	end
end
