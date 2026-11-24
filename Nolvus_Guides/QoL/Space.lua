local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL
local Client = QoL.Client

local format, huge, tonumber = string.format, math.huge, tonumber

local Space = {}
QoL.Space = Space

local ARM = 5

local free, total = 0, 0
local junk
local armed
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

local WEAPON, ARMOR = 2, 4

-- A white weapon or armour piece the gear check rates below what is worn, that sells
-- for something and that no guide step keeps, counts as junk too.
local function whiteDowngrade(info)
	if info.quality ~= Client.QUALITY_COMMON or info.hasNoValue or not info.hyperlink then return false end
	local classID = Client.ItemKind(info.itemID)
	if classID ~= WEAPON and classID ~= ARMOR then return false end
	if (Client.SellPrice(info.itemID) or 0) <= 0 then return false end
	if QoL.Kept and QoL.Kept(info.itemID) then return false end
	local Gear = ns.Gear
	local r = Gear and Gear.CompareToEquipped and Gear.CompareToEquipped(info.hyperlink)
	return r ~= nil and r.usable and not r.equipped and not r.empty and r.delta ~= nil and r.delta < 0
end

local function candidate(info)
	if not info or info.isLocked or not info.itemID then return false end
	local Marks = QoL.Marks
	if Marks.Protected(info.itemID) then return false end
	if info.quality == Client.QUALITY_POOR then return true end
	if Marks.Junk(info.itemID) and info.quality ~= nil and info.quality <= Client.QUALITY_COMMON then return true end
	return whiteDowngrade(info)
end

function Space.Cheapest()
	local best, bestValue
	for bag = 0, Client.NumBags() do
		for slot = 1, Client.NumSlots(bag) do
			local info = Client.SlotInfo(bag, slot)
			if candidate(info) then
				local count = info.stackCount or 1
				local value
				if info.hasNoValue then
					value = 0
				else
					local price = Client.SellPrice(info.itemID)
					value = price and price * count or huge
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

function Space.Threshold()
	return tonumber(ns.Get("qol.bagsLow")) or 0
end

function Space.Low()
	return QoL.On("bagSpace") and free <= Space.Threshold()
end

function Space.Free() return free, total end
function Space.Junk() return junk end

function Space.Armed()
	return armed ~= nil and junk ~= nil and armed.bag == junk.bag and armed.slot == junk.slot and armed.id == junk.id
end

local function signature()
	local j = junk
	return free .. ":" .. total .. ":" .. (j and (j.bag .. "/" .. j.slot .. "/" .. j.id .. "/" .. j.count) or "-")
		.. ":" .. (Space.Armed() and "armed" or "") .. ":" .. (Space.Low() and "low" or "") .. ":" .. (dismissed and "d" or "")
end

function Space.Refresh()
	free, total = Space.Count()
	junk = Space.Low() and Space.Cheapest() or nil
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
		if info and info.itemID == j.id and candidate(info) and Client.DeleteSlot(j.bag, j.slot) then
			ns.Print(format(L["Deleted %s."], itemText(j)))
			result = "deleted"
		end
		Space.Refresh()
		return result
	end
	local this = { bag = j.bag, slot = j.slot, id = j.id, at = now }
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
	return { free = free, junk = junk, armed = Space.Armed() }
end

function Space.Dismiss()
	dismissed = true
	Space.Refresh()
end

ns.OnLogin(Space.Refresh)
ns.RegisterEvent("BAG_UPDATE_DELAYED", refreshSoon)
ns.On("ITEM_MARKS", refreshSoon)
ns.On("GEAR_UPDATED", refreshSoon)
ns.On("SETTING_CHANGED", function(path)
	if path == "" or path == "qol" or path == "qol.bagSpace" or path == "qol.bagsLow" then refreshSoon() end
end)

if ns.RegisterCommand then
	ns.RegisterCommand("bags", function()
		local f, t = Space.Count()
		ns.Print(format(L["Free slots: %d of %d"], f, t))
		local j = Space.Cheapest()
		if j then
			ns.Print(format(L["Cheapest junk: %s (%s)"], itemText(j), j.value < huge and QoL.Money(j.value) or "?"))
		end
	end, L["Free bag slots and the cheapest junk"])
end
