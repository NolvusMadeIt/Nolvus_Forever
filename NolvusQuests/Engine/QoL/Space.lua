
































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local format, huge, tonumber = string.format, math.huge, tonumber

local Space = {}
QoL.Space = Space

local ARM = 5

local free, total = 0, 0
local junk
local spare
local armed
local pendingPrices = {}
local dismissed = false
local sig


function Space.Count()
	local f, t = 0, 0
	for bag = 0, Client.NumBags() do
		local n, family = Client.FreeSlots(bag)
		if (not family or family == 0) and not Client.IsReagentBag(bag) then
			f = f + n
			t = t + Client.NumSlots(bag)
		end
	end
	return f, t
end

local function candidate(info, bag, slot)
	if not info or info.isLocked or not info.itemID then return false end
	local Marks = QoL.Marks
	if Marks.Protected(info.itemID) then return false end
	if Client.SlotQuest(bag, slot) then return false end
	if info.quality == Client.QUALITY_POOR then return true end
	return Marks.Junk(info.itemID) and info.quality ~= nil and info.quality <= Client.QUALITY_COMMON
end


function Space.Cheapest(pending)
	local best, bestValue
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			if candidate(info, bag, slot) then
				local count = info.stackCount or 1
				local value
				if info.hasNoValue then
					value = 0
				else
					local price = Client.SlotSellPrice(bag, slot, info.itemID, count)
					value = price and price * count or huge
					if price == nil and pending then pending[info.itemID] = true end
				end
				if not best or value < bestValue then
					best = { bag = bag, slot = slot, id = info.itemID, count = count, value = value, link = info.hyperlink }
					bestValue = value
				end
			end
		end
	end
	return best
end

local CLASS_CONTAINER, SUBCLASS_BAG = 1, 0



function Space.SpareBag()
	local into
	for bag = 1, Client.NumBags() do
		if Client.BagSlotEmpty(bag) then
			into = bag
			break
		end
	end
	if not into then return nil end
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			if info and info.itemID and not info.isLocked and not Client.SlotQuest(bag, slot) then
				local class, subclass = Client.ItemKind(info.itemID)
				if class == CLASS_CONTAINER and subclass == SUBCLASS_BAG then
					return { bag = bag, slot = slot, id = info.itemID, link = info.hyperlink, into = into }
				end
			end
		end
	end
	return nil
end

function Space.Threshold()
	return tonumber(ns.Get("qol.bagsLow")) or 0
end


function Space.Low()
	return QoL.On("bagSpace") and free <= Space.Threshold()
end

function Space.Free() return free, total end
function Space.Junk() return junk end
function Space.Spare() return spare end


function Space.Armed()
	return armed ~= nil and junk ~= nil and armed.bag == junk.bag and armed.slot == junk.slot and armed.id == junk.id
		and armed.count == junk.count and armed.value == junk.value and armed.link == junk.link
end

local function signature()
	local j, b = junk, spare
	return free .. ":" .. total .. ":" .. (j and (j.bag .. "/" .. j.slot .. "/" .. j.id .. "/" .. j.count .. "/" .. j.value .. "/" .. (j.link or "")) or "-")
		.. ":" .. (b and (b.bag .. "/" .. b.slot .. "/" .. b.id .. ">" .. b.into) or "-")
		.. ":" .. (Space.Armed() and "armed" or "") .. ":" .. (Space.Low() and "low" or "") .. ":" .. (dismissed and "d" or "")
end


function Space.Refresh()
	free, total = Space.Count()
	spare = Space.Low() and QoL.On("spareBag") and Space.SpareBag() or nil
	pendingPrices = {}
	junk = Space.Low() and Space.Cheapest(pendingPrices) or nil
	if spare or not Space.Armed() then armed = nil end
	if not Space.Low() then dismissed = false end
	local s = signature()
	if s ~= sig then
		sig = s
		ns.Fire("BAG_SPACE")
	end
end
local refreshSoon = QoL.Coalesce(Space.Refresh)

local function itemText(j)
	local name = j.link or (L["Item"] .. " " .. j.id)
	if j.count > 1 then name = name .. " x" .. j.count end
	return name
end
Space.ItemText = itemText





function Space.Press()
	if not QoL.On("bagSpace") then return "off" end
	Space.Refresh()
	local b = spare
	if b then
		armed = nil
		local info = Client.SlotInfo(b.bag, b.slot)
		local result = "busy"
		if info and info.itemID == b.id and Client.BagSlotEmpty(b.into) and Client.EquipBag(b.bag, b.slot, b.into) then
			ns.Print(format(L["Equipped %s."], b.link or (L["Item"] .. " " .. b.id)))
			result = "equipped"
		end
		Space.Refresh()
		return result
	end
	local j = junk
	if not j then
		armed = nil
		return "none"
	end
	local now = GetTime()
	if Space.Armed() and now - armed.at <= ARM then
		armed = nil
		local info = Client.SlotInfo(j.bag, j.slot)
		local result = "busy"
		if info and info.itemID == j.id and (info.stackCount or 1) == j.count and info.hyperlink == j.link
			and candidate(info, j.bag, j.slot) and Client.DeleteSlot(j.bag, j.slot) then
			ns.Print(format(L["Deleted %s."], itemText(j)))
			result = "deleted"
		end
		Space.Refresh()
		return result
	end
	local this = { bag = j.bag, slot = j.slot, id = j.id, count = j.count, value = j.value, link = j.link, at = now }
	armed = this
	if C_Timer and C_Timer.After then
		ns.After(ARM, function()
			if armed == this then
				armed = nil
				Space.Refresh()
			end
		end)
	end
	Space.Refresh()
	return "armed"
end

local function collecting()
	local view, raw = QoL.CurrentStep()
	if not (view and raw) then return false end
	for g, gv in ipairs(view.goals) do
		local goal = raw[g]
		if goal and goal.t == "collect" and QoL.Open(gv) then return true end
	end
	return false
end




function Space.Banner()
	if dismissed or not Space.Low() or not collecting() then return nil end
	return { free = free, spare = spare, junk = junk, armed = Space.Armed() }
end

function Space.Dismiss()
	dismissed = true
	Space.Refresh()
end

ns.OnLogin(Space.Refresh)
ns.RegisterEvent("BAG_UPDATE_DELAYED", refreshSoon)
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id, success)
	if success == false or not pendingPrices[id] then return end
	pendingPrices[id] = nil
	refreshSoon()
end)
ns.On("ITEM_MARKS", refreshSoon)
ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "qol" or path == "qol.bagSpace" or path == "qol.bagsLow" or path == "qol.spareBag" then refreshSoon() end
end)


if ns.RegisterCommand then
	ns.RegisterCommand("bags", function()
		local f, t = Space.Count()
		ns.Print(format(L["Free slots: %d of %d"], f, t))
		local b = QoL.On("spareBag") and Space.SpareBag()
		if b then ns.Print(format(L["Spare bag: %s"], b.link or (L["Item"] .. " " .. b.id))) end
		local j = Space.Cheapest()
		if j then
			ns.Print(format(L["Cheapest junk: %s (%s)"], itemText(j), j.value < huge and QoL.Money(j.value) or "?"))
		end
	end, L["Free bag slots and the cheapest junk"], true)
end
