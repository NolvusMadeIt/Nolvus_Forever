


















































local _, ns = nil, NolvusQuests
local Compat = ns.Compat
local pairs, ipairs, type, next, min, max = pairs, ipairs, type, next, math.min, math.max

local Materials = {}
ns.Materials = Materials

ns.RegisterDefaults("professions", {
	altMaterials = false,
})



ns.RegisterMigration("materialsAskGone", function(s)
	if type(s.professions) == "table" then s.professions.materials = nil end
end)


Materials.LOW, Materials.PAST, Materials.LONG = 2, 5, 45
local PRICE_DAYS = 14
local PRICE_ROWS = 40
local CALLER = "Nolvus"







local function state()
	local s = ns.CharState()
	local m = s.materials
	if type(m) ~= "table" then
		m = {}
		s.materials = m
	end
	if type(m.guides) ~= "table" then m.guides = {} end
	if type(m.bank) ~= "table" then m.bank = {} end
	if type(m.mail) ~= "table" then m.mail = {} end
	if type(m.coming) ~= "table" then m.coming = {} end
	return m
end


ns.OnLogin(function()
	local g = state().guides
	for id, c in pairs(g) do
		if type(c) == "table" then c.mode, c.asked = nil, nil end
		if type(c) ~= "table" or type(c.ways) ~= "table" or next(c.ways) == nil then g[id] = nil end
	end
end)


local function prices()
	local db = ns.DB()
	if type(db.materials) ~= "table" then db.materials = {} end
	if type(db.materials.prices) ~= "table" then db.materials.prices = {} end
	return db.materials.prices
end

local function refresh()
	local E = ns.Engine
	if E and E.RequestUpdate then E.RequestUpdate() end
end






local function wayOf(goal)
	local way = (goal.t == "auction" and "auction") or (goal.t == "collect" and goal.gather and "gather") or nil
	if way and goal.item then return way end
	return nil
end




local reachedByGuide = setmetatable({}, { __mode = "k" })


local function raise(known, g)
	local rank = (g.t == "train" and 1) or (g.t == "skill" and type(g.level) == "number" and g.level) or nil
	if not rank then return end
	local keys = { g.skillLine or false, type(g.skill) == "string" and g.skill:lower() or false }

	if g.t == "skill" and not ((keys[1] and known[keys[1]]) or (keys[2] and known[keys[2]])) then return end
	for _, key in ipairs(keys) do
		if key and (known[key] or 0) < rank then known[key] = rank end
	end
end

local function reaches(known, w)
	local have = max(w.skillLine and known[w.skillLine] or 0, type(w.skill) == "string" and known[w.skill:lower()] or 0)
	return have >= (w.rank or 1)
end




local indexes = setmetatable({}, { __mode = "k" })
local itemSets = setmetatable({}, { __mode = "k" })
function Materials.Index(guide)
	local steps = guide and guide.steps
	if not steps then return {} end
	local ix = indexes[steps]
	if ix then return ix end
	ix = {}
	local known = {}
	for _, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			local way = wayOf(goal)
			if way then
				local w = way == "gather" and type(goal.gather) == "table" and goal.gather or nil
				if w and (w.skillLine or w.skill) and reaches(known, w) then reachedByGuide[goal] = true end
				local e = ix[goal.item]
				if not e then
					e = { gather = {}, auction = {} }
					ix[goal.item] = e
				end
				local list = e[way]
				list[#list + 1] = { goal = goal, step = step }
			end
		end

		for _, goal in ipairs(step.goals) do raise(known, goal) end
	end
	indexes[steps], itemSets[steps] = ix, nil
	return ix
end


local function itemsOf(steps)
	local set = indexes[steps] or itemSets[steps]
	if set then return set end
	set = {}
	for _, step in ipairs(steps) do
		for _, goal in ipairs(step.goals) do
			if wayOf(goal) then set[goal.item] = true end
		end
	end
	itemSets[steps] = set
	return set
end


local function firstFor(list, player)
	local matches = ns.Guides.Matches
	for _, e in ipairs(list) do
		if matches(e.step.only, player) and matches(e.goal.only, player) then return e.goal end
	end
	return nil
end

function Materials.SelfFound()
	local P = C_PlayerInfo
	if not (P and P.IsSelfFoundActive) then return false end
	local ok, v = pcall(P.IsSelfFoundActive)
	return ok and Compat.Readable(v) == true
end




function Materials.CanGather(g, player)
	local w = type(g.gather) == "table" and g.gather or nil
	if not w then return true end
	if (w.skillLine or w.skill) and not reachedByGuide[g] and Compat.GetSkillRank and Compat.Supports("skill") then
		local rank = Compat.GetSkillRank(w.skillLine or w.skill)
		if (rank or 0) < (w.rank or 1) then return false, "skill" end
	end
	local level = player and player.level or 1
	if w.min and level < w.min - Materials.LOW then return false, "low" end


	if w.max and level > w.max + Materials.PAST and not g.x and not g.candidates then return false, "past" end
	return true
end




local function pairedGather(guide, g)
	local lines = type(guide.skillLines) == "table" and guide.skillLines
	local w = type(g.gather) == "table" and g.gather
	return lines and #lines >= 2 and w and w.skillLine ~= nil and w.skillLine == lines[1] or false
end

function Materials.Pick(guideId, item)
	local c = guideId and state().guides[guideId]
	local pick = type(c) == "table" and type(c.ways) == "table" and c.ways[item] or nil
	return (pick == "gather" or pick == "buy") and pick or nil
end



function Materials.Way(guide, item, player, farmMinutes)
	local e = guide and item and Materials.Index(guide)[item]
	if not e then return "gather", "noBuy" end
	if Materials.SelfFound() then return "gather", "selfFound" end
	if not firstFor(e.auction, player) then return "gather", "noBuy" end
	local g = firstFor(e.gather, player)
	if not g then return "buy", "noGather" end
	local pick = Materials.Pick(guide.id, item)
	local can, why = Materials.CanGather(g, player)


	if pick and not (pick == "gather" and why == "skill") then return pick, "picked" end
	if pairedGather(guide, g) then

		if why == "skill" then return "buy", "skill" end
		return "gather", "paired"
	end
	if not can then return "buy", why end
	if type(farmMinutes) == "function" then
		local m = farmMinutes()
		if type(m) == "number" and m > Materials.LONG then return "buy", "long" end
	end
	return "gather", "can"
end

local function changed(guideId)
	ns.Fire("MATERIALS_CHANGED", guideId)
	local E = ns.Engine
	if E and E.RefreshMaterials then E.RefreshMaterials() end
end

function Materials.SetWay(guideId, item, way)
	if not (type(guideId) == "string" and type(item) == "number") or (way ~= nil and way ~= "gather" and way ~= "buy") then return false end
	local g = state().guides
	local c = g[guideId]
	if way then
		if type(c) ~= "table" then
			c = {}
			g[guideId] = c
		end
		if type(c.ways) ~= "table" then c.ways = {} end
		c.ways[item] = way
	elseif type(c) == "table" and type(c.ways) == "table" then
		c.ways[item] = nil
		if next(c.ways) == nil then g[guideId] = nil end
	end
	changed(guideId)
	return true
end


ns.On("SETTING_CHANGED", function(path)
	if path == "professions.altMaterials" or path == "professions" or path == "" then changed(nil) end
end)







local tracked
function Materials.Tracked()
	if tracked then return tracked end
	tracked = {}
	local G, E = ns.Guides, ns.Engine
	local tabs = E and E.TabIds and E.TabIds() or {}
	for _, h in ipairs(G and G.List and G.List() or {}) do
		local def = (h.category == "Professions" or tabs[h.id]) and G.Get(h.id)
		local steps = def and rawget(def, "steps")
		if steps then
			for item in pairs(itemsOf(steps)) do tracked[item] = true end
		end
	end
	return tracked
end
ns.On("GUIDES_REGISTERED", function() tracked = nil end)
ns.On("TABS_CHANGED", function() tracked = nil end)

local bankOpen = false

local function bagCount(item)
	return Compat.GetItemCount(item) or 0
end

local function liveBank(item, bags)
	return max(0, (Compat.GetItemCount(item, true) or 0) - (bags or bagCount(item)))
end



local function stored(s, item, bags)
	local bank
	if not bankOpen and s.bankSeen then bank = s.bank[item] end
	if bank == nil then bank = liveBank(item, bags) end
	return bank, s.mail[item] or 0, s.coming[item] or 0
end


local function takeBank()
	local s = state()
	local bank = {}
	for item in pairs(Materials.Tracked()) do bank[item] = liveBank(item) end
	s.bank, s.bankSeen = bank, true
end



local function takeMail()
	if not (GetInboxNumItems and GetInboxHeaderInfo and GetInboxItem) then return end
	local mail = {}
	for i = 1, Compat.Readable(GetInboxNumItems()) or 0 do
		local _, _, _, _, _, cod, _, itemCount = GetInboxHeaderInfo(i)
		if (Compat.Readable(cod) or 0) == 0 and (Compat.Readable(itemCount) or 0) > 0 then
			for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
				local _, id, _, count = GetInboxItem(i, a)
				id, count = Compat.Readable(id), Compat.Readable(count)
				if id and (count or 0) > 0 then mail[id] = (mail[id] or 0) + count end
			end
		end
	end
	local s = state()
	s.mail, s.coming = mail, {}
end

local function counted()
	refresh()
	ns.Fire("MATERIALS_COUNTS")
end

ns.RegisterEvent("BANKFRAME_OPENED", function()
	bankOpen = true
	takeBank()
	counted()
end)
ns.RegisterEvent("PLAYERBANKSLOTS_CHANGED", function()
	if not bankOpen then return end
	takeBank()
	counted()
end)
ns.RegisterEvent("BANKFRAME_CLOSED", function()
	if bankOpen then takeBank() end
	bankOpen = false
	counted()
end)
ns.RegisterEvent("MAIL_INBOX_UPDATE", function()
	takeMail()
	counted()
end)


local function bought(item, quantity)
	item = Compat.Readable(item)
	if type(item) ~= "number" then return end
	local coming = state().coming
	coming[item] = (coming[item] or 0) + max(1, Compat.Readable(quantity) or 1)
	counted()
end
ns.RegisterEvent("COMMODITY_PURCHASED", function(_, item, quantity) bought(item, quantity) end)
ns.RegisterEvent("ITEM_PURCHASED", function(_, item) bought(item, 1) end)

function Materials.Stored(item)
	return stored(state(), item)
end



function Materials.Nearest(kind)
	local nav = ns.Nav
	local nearby = nav and nav.nearby
	if not (nearby and nearby.Find) then return nil end
	return (nearby.Find(kind))
end


local function known(realm)
	return type(realm) == "string" and realm ~= "" and realm or nil
end




local function altsWith(item)
	local A = ns.Alts
	local out = {}
	if not (A and A.List and A.Enabled and A.Enabled()) then return out end
	local info = Compat.GetPlayerInfo()
	local list = A.List()
	local mine = known(info.realm)
	if not mine then
		for _, e in ipairs(list) do
			if A.IsCurrent(e) then mine = known(e.realm) end
		end
	end
	for _, e in ipairs(list) do
		local n = type(e.mats) == "table" and e.mats[item]
		local realm = known(e.realm)
		if type(n) == "number" and n > 0 and not A.IsCurrent(e) and e.faction == info.faction and (not realm or not mine or realm == mine) then
			out[#out + 1] = { name = e.name or e.key, count = n }
		end
	end
	table.sort(out, function(a, b) return a.count > b.count end)
	return out
end

function Materials.Have(item)
	local bags = bagCount(item)
	local bank, mail, coming = stored(state(), item, bags)
	local parts = { bags = bags, bank = bank, mail = mail, coming = coming, alts = altsWith(item) }
	local total = parts.bags + bank + mail + coming
	parts.altsCounted = ns.Get("professions.altMaterials") and true or false
	if parts.altsCounted then
		for _, a in ipairs(parts.alts) do total = total + a.count end
	end
	return total, parts
end

function Materials.OwnCounts()
	local tracked = Materials.Tracked()
	if not next(tracked) then return nil end
	local s, out = state(), nil
	for item in pairs(tracked) do
		local bags = bagCount(item)
		local bank, mail, coming = stored(s, item, bags)
		local n = bags + bank + mail + coming
		if n > 0 then
			out = out or {}
			out[item] = n
		end
	end
	return out
end







local function house()
	local info = Compat.GetPlayerInfo()
	local faction = info.faction or "?"
	return info.realm and (info.realm .. "-" .. faction) or faction
end




local function claimPrices()
	if Compat.RealmName() then return end
	local all, to = prices(), house()
	local suffix = "-" .. to
	local blank, realmed = nil, {}
	for k, items in pairs(all) do
		if type(k) == "string" and type(items) == "table" and k:sub(-#suffix) == suffix then
			if k == suffix then blank = k else realmed[#realmed + 1] = k end
		end
	end
	local from = {}
	if #realmed == 1 then from[1] = realmed[1] end
	if blank then from[#from + 1] = blank end
	for _, k in ipairs(from) do
		local dest = type(all[to]) == "table" and all[to] or {}
		all[to] = dest
		for item, rec in pairs(all[k]) do
			local held = dest[item]
			if type(rec) == "table" and (type(held) ~= "table" or (rec.t or 0) > (held.t or 0)) then dest[item] = rec end
		end
		all[k] = nil
	end
end

function Materials.NoteSearch(item, rows)
	if type(item) ~= "number" or type(rows) ~= "table" then return end
	local list = {}
	for _, r in ipairs(rows) do
		local p, q = Compat.Readable(r.price), Compat.Readable(r.quantity)
		if type(p) == "number" and p > 0 and type(q) == "number" and q > 0 then list[#list + 1] = { p = p, q = q } end
	end
	table.sort(list, function(a, b) return a.p < b.p end)
	for i = #list, PRICE_ROWS + 1, -1 do list[i] = nil end
	local all = prices()
	local h = house()
	all[h] = all[h] or {}
	all[h][item] = #list > 0 and { t = Compat.Now(), rows = list } or nil
	refresh()
	ns.Fire("MATERIALS_PRICES", item)
end

local function auctionator(item)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.GetAuctionPriceByItemID) then return nil end
	local ok, price = pcall(api.GetAuctionPriceByItemID, CALLER, item)
	if not (ok and type(price) == "number" and price > 0) then return nil end
	local days
	if api.GetAuctionAgeByItemID then
		local okAge, d = pcall(api.GetAuctionAgeByItemID, CALLER, item)
		days = okAge and type(d) == "number" and d or nil
	end
	return price, days
end

function Materials.Price(item, count)
	count = max(1, count or 1)
	local h = prices()[house()]
	local rec = h and h[item]
	local now = Compat.Now()
	if type(rec) == "table" and type(rec.rows) == "table" and rec.rows[1] and now - (rec.t or 0) <= PRICE_DAYS * 86400 then
		local total, left = 0, count
		for _, r in ipairs(rec.rows) do
			local take = min(left, r.q)
			total, left = total + take * r.p, left - take
			if left <= 0 then break end
		end
		return total, { each = rec.rows[1].p, age = now - rec.t, source = "search", short = left > 0 and left or nil }
	end
	local each, days = auctionator(item)
	if each then return each * count, { each = each, age = days and days * 86400 or nil, source = "auctionator" } end
	return nil
end


local auctionatorWatched
local function watchAuctionator()
	if auctionatorWatched then return end
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.RegisterForDBUpdate) then return end
	auctionatorWatched = pcall(api.RegisterForDBUpdate, CALLER, function()
		refresh()
		ns.Fire("MATERIALS_PRICES")
	end)
	if auctionatorWatched then ns.Fire("MATERIALS_PRICES") end
end

ns.OnLogin(watchAuctionator)
ns.RegisterEvent("ADDON_LOADED", function(_, name)
	if name == "Auctionator" then ns.After(0, watchAuctionator) end
end)


ns.OnLogin(function()
	claimPrices()
	local cutoff = Compat.Now() - PRICE_DAYS * 86400
	for _, items in pairs(prices()) do
		if type(items) == "table" then
			for item, rec in pairs(items) do
				if type(rec) ~= "table" or (rec.t or 0) < cutoff then items[item] = nil end
			end
		end
	end
end)




function Materials.ToAuctionator(title, list)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.CreateShoppingList and api.ConvertToSearchString) then return false end
	local terms = {}
	for _, e in ipairs(list) do
		local name = Compat.GetItemName(e.item) or e.name
		local ok, term = pcall(api.ConvertToSearchString, CALLER, { searchString = name, isExact = true, quantity = e.count })
		if ok and type(term) == "string" then terms[#terms + 1] = term end
	end
	if #terms == 0 then return false end
	return (pcall(api.CreateShoppingList, CALLER, title, terms))
end

function Materials.AuctionatorLoaded()
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	return api and api.CreateShoppingList and true or false
end







function Materials.BuyRows()
	local out = {}
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	if not (g and E.MaterialRows) or Materials.SelfFound() then return out end
	for _, sec in ipairs(E.MaterialRows()) do
		for _, row in ipairs(sec.items) do
			if row.way == "buy" and row.toGet > 0 then
				out[#out + 1] = { guide = g.id, guideTitle = g.title, section = sec.title, item = row.item, name = row.name, toBuy = row.toGet,
					need = row.need, have = row.held, price = row.price, info = row.info }
			end
		end
	end
	return out
end
















Materials.SEARCH_TIMEOUT = 5

local searching = {}
local keyWait
local pending
local waiting
local failed = {}
local token = 0

local function shown(frame)
	return type(frame) == "table" and frame.IsShown and frame:IsShown()
end

function Materials.AuctionFrame()
	if shown(AuctionHouseFrame) then return AuctionHouseFrame end
	if shown(AuctionFrame) then return AuctionFrame end
end

local function nativeSearch()
	local AH = C_AuctionHouse
	if not (shown(AuctionHouseFrame) and AH and AH.MakeItemKey and AH.GetItemKeyInfo) then return false end
	if ns.GamepadUI() then return AH.SendBrowseQuery ~= nil end
	return AuctionHouseFrame.SelectBrowseResult ~= nil
end

local function auctionatorSearch()
	if ns.GamepadUI() then return nil end
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	return api and api.MultiSearchAdvanced
end

function Materials.CanSearch()
	return not not (nativeSearch() or (Materials.AuctionFrame() and auctionatorSearch()))
end

local function ready()
	local AH = C_AuctionHouse
	return not (AH and AH.IsThrottledMessageSystemReady) or AH.IsThrottledMessageSystemReady() and true or false
end

function Materials.SearchWait()
	return nativeSearch() and (pending ~= nil or waiting ~= nil or not ready()) or false
end

function Materials.SearchFailed(item)
	return failed[item] == true
end

local function changed()
	ns.Fire("MATERIALS_SEARCH")
end

local function openItem(item)
	local AH = C_AuctionHouse
	local key = AH.MakeItemKey(item)
	local info = AH.GetItemKeyInfo(key)
	if not info then
		keyWait = item
		return
	end
	keyWait = nil
	if ns.GamepadUI() then
		searching[item] = nil
		local order = Enum and Enum.AuctionHouseSortOrder
		AH.SendBrowseQuery({ searchString = info.itemName or "", sorts = { { sortOrder = order and order.Price or 0, reverseSort = false } },
			filters = {}, itemClassFilters = {} })
		return
	end


	local F, ctx = AuctionHouseFrame, AuctionHouseSearchContext
	local up = shown(info.isCommodity and F.CommoditiesBuyFrame or F.ItemBuyFrame)
	F:SelectBrowseResult({ itemKey = key, minPrice = 0, totalQuantity = 0 })
	if up and ctx and F.RefreshSearchResults then
		F:RefreshSearchResults(info.isCommodity and ctx.BuyCommodities or ctx.BuyItems, key)
	end
end

local send


local function pump()
	if pending or not waiting or not ready() or not nativeSearch() then return end
	local w = waiting
	waiting = nil
	send(w.item, w.count, w.resent)
end


local function settle()
	pending = nil
	pump()
	changed()
end

function send(item, count, resent)
	token = token + 1
	local mine = token
	failed[item] = nil
	searching[item] = count
	pending = { item = item, count = count, resent = resent, browse = ns.GamepadUI(), token = mine }
	ns.After(Materials.SEARCH_TIMEOUT, function()
		if not (pending and pending.token == mine) then return end
		searching[item], keyWait = nil, nil
		settle()
	end)
	openItem(item)
	changed()
end

function Materials.Search(item, count)
	if type(item) ~= "number" or not Materials.AuctionFrame() then return false end
	count = max(1, count or 1)
	if nativeSearch() then
		if pending or not ready() then
			waiting = { item = item, count = count }
			changed()
		else
			send(item, count)
		end
		return true
	end
	local search, name = auctionatorSearch(), Compat.GetItemName(item)
	if not (search and name) then return false end
	return (pcall(search, CALLER, { { searchString = name, isExact = true, quantity = count } }))
end


local function answered(item)
	if pending and not pending.browse and pending.item == item then settle() end
end



ns.RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, item)
	item = Compat.Readable(item)
	answered(item)
	local AH = C_AuctionHouse
	if type(item) ~= "number" or not AH or not (searching[item] or Materials.Tracked()[item]) then return end
	local rows = {}
	for i = 1, Compat.Readable(AH.GetNumCommoditySearchResults(item)) or 0 do
		local r = AH.GetCommoditySearchResultInfo(item, i)
		if type(r) == "table" then rows[#rows + 1] = { price = r.unitPrice, quantity = r.quantity } end
	end
	Materials.NoteSearch(item, rows)
	local want = searching[item]
	if not want then return end
	searching[item] = nil
	local F, M = AuctionHouseFrame, AuctionHouseFrameMixin
	local event = M and M.Event and M.Event.CommoditiesQuantitySelectionChanged
	if event and F and F.TriggerEvent then
		ns.After(0, function()
			if not ns.GamepadUI() and nativeSearch() then F:TriggerEvent(event, want) end
		end)
	end
end)


ns.RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED", function(_, key)
	local item = type(key) == "table" and Compat.Readable(key.itemID) or nil
	answered(item)
	local AH = C_AuctionHouse
	if type(item) ~= "number" or not AH or not (searching[item] or Materials.Tracked()[item]) then return end
	searching[item] = nil
	local rows = {}
	for i = 1, Compat.Readable(AH.GetNumItemSearchResults(key)) or 0 do
		local r = AH.GetItemSearchResultInfo(key, i)
		local q = type(r) == "table" and max(1, Compat.Readable(r.quantity) or 1)
		local buyout = q and Compat.Readable(r.buyoutAmount)
		if buyout then rows[#rows + 1] = { price = math.floor(buyout / q), quantity = q } end
	end
	Materials.NoteSearch(item, rows)
end)


ns.RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function()
	if pending and pending.browse then settle() end
end)

ns.RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED", function(_, item)
	if keyWait and Compat.Readable(item) == keyWait and nativeSearch() then openItem(keyWait) end
end)




ns.RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT", function()
	if pending then pending.wire = true end
	changed()
end)
ns.RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED", function()
	if pending and pending.wire then settle() end
end)
ns.RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED", function()
	if not pending or pending.wire then return end
	local p = pending
	pending, searching[p.item], keyWait = nil, nil, nil
	if p.resent then
		failed[p.item] = true
	elseif not waiting then
		waiting = { item = p.item, count = p.count, resent = true }
	end
	settle()
end)
ns.RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function()
	pump()
	changed()
end)

ns.RegisterEvent("AUCTION_HOUSE_CLOSED", function()
	searching, keyWait, pending, waiting, failed = {}, nil, nil, nil, {}
	changed()
end)
