






local ADDON, ns = (...), NolvusQuests
local QoL = ns.QoL
local Client = QoL.Client

local GCD = 1.5

local info = { item = Client.HEARTHSTONE }

function QoL.GetHearth()
	local id = Client.HEARTHSTONE
	local start, duration = Client.ItemCooldown(id)
	local remaining = 0
	if duration > GCD then
		remaining = start + duration - GetTime()
		if remaining < 0 then remaining = 0 end
	end
	info.have = Client.ItemCount(id) > 0
	info.bind = ns.Compat and ns.Compat.GetBindLocation and ns.Compat.GetBindLocation() or nil
	info.start, info.duration = start, duration
	info.remaining = remaining
	info.ready = info.have and remaining == 0
	return info
end

local lastRemaining
local function changed()
	ns.Fire("QOL_HEARTH_CHANGED", QoL.GetHearth())
end

ns.RegisterEvent("HEARTHSTONE_BOUND", changed)
ns.RegisterEvent("BAG_UPDATE_COOLDOWN", function()

	local start, duration = Client.ItemCooldown(Client.HEARTHSTONE)
	local key = duration > GCD and start or 0
	if key ~= lastRemaining then
		lastRemaining = key
		changed()
	end
end)
