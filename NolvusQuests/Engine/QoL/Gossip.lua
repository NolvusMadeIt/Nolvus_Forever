










local ADDON, ns = (...), NolvusQuests
local QoL = ns.QoL

local Gossip = {}
QoL.Gossip = Gossip

local VENDOR_ICON, TRAINER_ICON = 132060, 132058
Gossip.VENDOR_ICON, Gossip.TRAINER_ICON = VENDOR_ICON, TRAINER_ICON

local SERVICE = { buy = VENDOR_ICON, vendor = VENDOR_ICON, train = TRAINER_ICON }
local picked

local function iconOf(o)
	return o.overrideIconID or o.icon
end


local function atNpc(rg, npc)
	if rg.npc == npc then return true end
	for _, c in ipairs(type(rg.candidates) == "table" and rg.candidates or {}) do
		if c.npc == npc then return true end
	end
	return false
end





function Gossip.Wanted(options, npc)
	local E = ns.Engine
	local live = E and E.GetLiveStep and E.GetLiveStep()
	local g = E and E.GetGuide and E.GetGuide()
	local raw = g and g.steps and g.steps[live] and g.steps[live].goals
	if not (raw and npc) then return nil end
	local here = false
	for i = 1, #raw do
		if atNpc(raw[i], npc) then
			here = true
			break
		end
	end
	if not here then return nil end
	local view = E.GetStepView(live, true)
	if not view then return nil end
	local service
	for i, gv in ipairs(view.goals or {}) do
		local rg = raw[i] or gv
		if QoL.Open(gv) and atNpc(rg, npc) then
			if rg.gossip then
				for _, o in ipairs(options) do
					if o.gossipOptionID == rg.gossip then return o end
				end
			elseif gv.t == "sethome" and not service then


				return nil
			elseif not service and SERVICE[gv.t] then
				service = SERVICE[gv.t]
			end
		end
	end
	if service then
		for _, o in ipairs(options) do
			if iconOf(o) == service then return o end
		end
	end
	return nil
end



function Gossip.OnGossip()
	if not QoL.On("stepGossip") or QoL.Shift() or QoL.HasQuestBusiness() then return false end
	local G = C_GossipInfo
	local options = G and G.GetOptions and G.GetOptions() or {}
	local o = Gossip.Wanted(options, ns.Compat.GetNpcID("npc"))
	if not o or picked == (o.gossipOptionID or o.orderIndex) then return false end
	picked = o.gossipOptionID or o.orderIndex
	return QoL.SelectGossip(o)
end

ns.RegisterEvent("GOSSIP_CLOSED", function() picked = nil end)
