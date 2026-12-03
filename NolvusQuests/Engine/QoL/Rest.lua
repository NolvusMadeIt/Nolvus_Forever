
























local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL
local readable = ns.Compat.Readable

local type, ceil, floor, format = type, math.ceil, math.floor, string.format

local Rest = {}
QoL.Rest = Rest

Rest.SPELL = 1229451
Rest.BAG = 211527
local GCD = 1.5

local expires
local bagEnds

local function enabled() return QoL.On("boostedRest") end

local function readAura()
	local A = C_UnitAuras
	if not (A and A.GetPlayerAuraBySpellID) then return nil end
	local ok, aura = pcall(A.GetPlayerAuraBySpellID, Rest.SPELL)
	if not ok or type(aura) ~= "table" then return nil end
	local at = readable(aura.expirationTime)
	if type(at) == "number" and at > 0 then return at end
	return true
end

local function readBag()
	local C = ns.Compat
	if (C.GetItemCount(Rest.BAG) or 0) <= 0 then return nil end
	local start, duration = C.GetItemCooldown(Rest.BAG)
	if duration <= GCD then return 0 end
	local ends = start + duration
	return ends > GetTime() and ends or 0
end

function Rest.Left()
	if expires == true or expires == nil then return expires end
	local left = expires - GetTime()
	return left > 0 and left or nil
end

function Rest.BagLeft()
	if bagEnds == nil or bagEnds == 0 then return bagEnds end
	local left = bagEnds - GetTime()
	return left > 0 and left or 0
end




local function minutes(left)
	local m = ceil(floor(left * 1000 + 0.5) / 60000)
	if left >= 60 and QoL.Duration then return QoL.Duration(m * 60) end
	return format(L["%dm"], m)
end
Rest.Minutes = minutes

local parts = {}
function Rest.Parts()
	for i = #parts, 1, -1 do parts[i] = nil end
	if not enabled() then return parts end
	local left = Rest.Left()
	if left == true then
		parts[1] = L["Boosted Rest: on"]
	elseif left then
		parts[1] = format(L["Boosted Rest: %s"], minutes(left))
	end
	local bag = Rest.BagLeft()
	if bag ~= nil and not parts[1] then parts[1] = L["Boosted Rest: off"] end
	if bag == 0 then
		parts[#parts + 1] = L["Sleeping bag ready"]
	elseif bag then
		parts[#parts + 1] = format(L["Sleeping bag: %s"], minutes(bag))
	end
	return parts
end



local gen = 0
local function nextMinute()
	gen = gen + 1
	if not enabled() or not C_Timer then return end
	local soonest
	local left, bag = Rest.Left(), Rest.BagLeft()
	for _, s in ipairs({ type(left) == "number" and left or 0, bag or 0 }) do
		if s > 0 then
			local wait = s % 60
			if wait < 0.05 then wait = 60 end
			if not soonest or wait < soonest then soonest = wait end
		end
	end
	if not soonest then return end
	local mine = gen
	ns.After(soonest + 0.05, function()
		if mine ~= gen then return end
		ns.Fire("QOL_REST_UPDATED", false)
		nextMinute()
	end)
end

local function refresh(force)
	local e, b = enabled() and readAura() or nil, enabled() and readBag() or nil
	if not force and e == expires and b == bagEnds then return end
	expires, bagEnds = e, b
	ns.Fire("QOL_REST_UPDATED", true)
	nextMinute()
end
Rest.Refresh = refresh

QoL.WhileOn("boostedRest", "UNIT_AURA", function(_, unit)
	if unit == "player" then refresh(false) end
end, "player")
QoL.WhileOn("boostedRest", "BAG_UPDATE_COOLDOWN", function() refresh(false) end)
QoL.WhileOn("boostedRest", "BAG_UPDATE_DELAYED", function() refresh(false) end)
ns.OnLogin(function() refresh(true) end)
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.boostedRest" or path == "qol" or path == "" then refresh(true) end
end)
