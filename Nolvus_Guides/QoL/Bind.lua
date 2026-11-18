local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL
local readable = ns.Compat.Readable

local Bind = {}
QoL.Bind = Bind

local BINDER_ICON = 132052
Bind.BINDER_ICON = BINDER_ICON

local seen, held

function Bind.Wanted(npc)
	local E = ns.Engine
	if not (npc and E and E.IsSethomeInnkeeper) then return false end
	local Nav = ns.Nav
	local bound = Nav and Nav.BoundInn and Nav.BoundInn()
	if bound and bound.npc == npc then return false end
	local view, raw = QoL.CurrentStep()
	if not (view and raw) then return false end
	for g, gv in ipairs(view.goals or {}) do
		local goal = raw[g]
		if goal and goal.t == "sethome" and QoL.Open(gv) and E.IsSethomeInnkeeper(goal, npc) then return true end
	end
	return false
end

function Bind.BinderOption(options)
	for i = 1, #options do
		local o = options[i]
		if o.icon == BINDER_ICON or o.overrideIconID == BINDER_ICON then return o end
	end
	return nil
end

function Bind.OnGossip()
	if not QoL.On("autoBind") then return false end
	local npc = ns.Compat.GetNpcID and ns.Compat.GetNpcID("npc")
	seen, held = npc, QoL.Shift()
	if held or not Bind.Wanted(npc) then return false end
	local G = C_GossipInfo
	if not (G and G.GetOptions) or QoL.HasQuestBusiness() then return false end
	local opt = Bind.BinderOption(G.GetOptions() or {})
	return opt ~= nil and QoL.SelectGossip(opt)
end

function Bind.OnConfirm(_, areaName)
	if not QoL.On("autoBind") or held or QoL.Shift() then return end
	local npc = ns.Compat.GetNpcID and ns.Compat.GetNpcID("npc") or seen
	if not Bind.Wanted(npc) then return end
	local P = C_PlayerInteractionManager
	local binder = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Binder
	if not (P and P.ConfirmationInteraction and binder) then return end
	P.ConfirmationInteraction(binder)
	if P.ClearInteraction then P.ClearInteraction(binder) end
	QoL.ClosePopup("CONFIRM_BINDER")
	areaName = readable(areaName)
	ns.Print(areaName and string.format(L["Bound your Hearthstone to %s."], areaName) or L["Bound your Hearthstone."])
end

QoL.WhileOn("autoBind", "CONFIRM_BINDER", Bind.OnConfirm)
