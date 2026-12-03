




























local ADDON, ns = (...), NolvusQuests
local L = ns.L
local QoL = ns.QoL

local type, lower, format = type, string.lower, string.format

local Flight = {}
QoL.Flight = Flight

local TAXI_ICON = 132057
Flight.TAXI_ICON = TAXI_ICON






function Flight.TaxiOption(options)
	for i = 1, #options do
		local o = options[i]
		if o.icon == TAXI_ICON or o.overrideIconID == TAXI_ICON then return o end
	end
	local npc = ns.Compat and ns.Compat.GetNpcID and ns.Compat.GetNpcID("npc")
	if npc and QoL.data.flightMasters[npc] and #options == 1 then return options[1] end
	return nil
end




local shiftGossip = false



local function automationPaused()
	return ns.PauseHides("automation")
end





function Flight.PauseHolds(o)
	return automationPaused() and Flight.TaxiOption({ o }) ~= nil
end


function Flight.OnGossip()
	local G = C_GossipInfo
	if not (G and G.GetOptions) then return false end
	local opt = Flight.TaxiOption(G.GetOptions() or {})
	shiftGossip = opt ~= nil and QoL.Shift()
	if not QoL.On("flightAutoOpen") or QoL.Shift() or automationPaused() then return false end
	if QoL.HasQuestBusiness(true) then return false end
	return opt ~= nil and QoL.SelectGossip(opt)
end





local function short(name)
	return lower(name:match("^([^,]+),") or name)
end



function Flight.RouteFlight()
	local Nav = ns.Nav
	if not (Nav and Nav.GetRoute) then return nil end
	local legs, ci = Nav.GetRoute()
	if type(legs) ~= "table" then return nil end
	ci = ci or 1
	local leg = legs[ci]
	if leg and leg.kind == "walk" then leg = legs[ci + 1] end
	if leg and leg.kind == "fly" and leg.to then return leg end
	for i = ci, #legs do
		leg = legs[i]
		if leg.kind == "fly" and leg.to then return leg end
	end
	return nil
end



function Flight.Destination()
	local leg = Flight.RouteFlight()
	if leg and (leg.to.name or leg.to.id) then return leg.to.name, tonumber(leg.to.id) end
	local view, raw = QoL.CurrentStep()
	if view then
		local goals = view.goals or {}
		for g = 1, #goals do
			local gv = goals[g]
			local rg = raw and raw[g]
			if gv.t == "fly" and QoL.Open(gv) then
				local loc = (rg and rg.location) or gv.subject
				if type(loc) == "string" and loc ~= "" then return loc end
			end
		end
	end
	return nil
end




function Flight.SlotOf(nodeID)
	if not (nodeID and GetTaxiMapID and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes) then return nil, false end
	local map = GetTaxiMapID()
	local nodes = map and C_TaxiMap.GetAllTaxiNodes(map)
	if type(nodes) ~= "table" or #nodes == 0 then return nil, false end
	local count = NumTaxiNodes and NumTaxiNodes() or 0
	for i = 1, #nodes do
		local n = nodes[i]
		local slot = n.slotIndex
		if n.nodeID == nodeID and slot and slot >= 1 and slot <= count and slot % 1 == 0 then
			local kind = TaxiNodeGetType and TaxiNodeGetType(slot)
			if kind == nil or kind == "REACHABLE" then return slot, true end
			return nil, true
		end
	end
	return nil, true
end


function Flight.FindNode(dest)
	if not (dest and NumTaxiNodes and TaxiNodeName) then return nil end
	local want, wantShort = lower(dest), short(dest)
	local fallback
	for i = 1, NumTaxiNodes() do
		local name = TaxiNodeName(i)
		if type(name) == "string" then
			if lower(name) == want then return i end
			if not fallback and short(name) == wantShort then fallback = i end
		end
	end
	return fallback
end









local BOB = 5
local BOB_TIME = 0.55
local RIPPLE_TIME = 1.6
local RIPPLE_SCALE = 2.4

local mark

local function reduceMotion()
	return ns.Get and ns.Get("ui.reduceMotion") and true or false
end

local function markFrame()
	if mark then return mark end
	local T = ns.Theme
	local media = function(name) return T and T.Media and T.Media(name) or nil end
	mark = CreateFrame("Frame", nil, ns.UIParent)
	mark:SetSize(40, 40)
	mark:Hide()

	local halo = mark:CreateTexture(nil, "BACKGROUND")
	halo:SetAllPoints(mark)
	halo:SetTexture(media("glow"))
	halo:SetVertexColor(0, 0, 0, 0.3)
	local ripple = mark:CreateTexture(nil, "BORDER")
	ripple:SetSize(30, 30)
	ripple:SetPoint("CENTER", mark, "CENTER", 0, 0)
	ripple:SetTexture(media("qol-fly-ring"))
	local ring = mark:CreateTexture(nil, "OVERLAY")
	ring:SetSize(30, 30)
	ring:SetPoint("CENTER", mark, "CENTER", 0, 0)
	ring:SetTexture(media("qol-fly-ring"))
	local arrow = mark:CreateTexture(nil, "OVERLAY")
	arrow:SetSize(26, 26)
	arrow:SetPoint("BOTTOM", mark, "CENTER", 0, 14)
	arrow:SetTexture(media("qol-fly-arrow"))
	local label = mark:CreateFontString(nil, "OVERLAY")
	if T and T.Font then T.Font(label, "body") end
	if T and T.SetOutline then T.SetOutline(label, true) end
	label:SetPoint("BOTTOM", arrow, "TOP", 0, BOB + 1)
	mark.Label, mark.Arrow, mark.Ripple = label, arrow, ripple

	local bob = arrow:CreateAnimationGroup()
	bob:SetLooping("BOUNCE")
	local move = bob:CreateAnimation("Translation")
	move:SetOffset(0, BOB)
	move:SetDuration(BOB_TIME)
	move:SetSmoothing("IN_OUT")
	mark.Bob = bob

	local wave = ripple:CreateAnimationGroup()
	wave:SetLooping("REPEAT")
	local grow = wave:CreateAnimation("Scale")
	if grow.SetScaleFrom then
		grow:SetScaleFrom(1, 1)
		grow:SetScaleTo(RIPPLE_SCALE, RIPPLE_SCALE)
	else
		grow:SetScale(RIPPLE_SCALE, RIPPLE_SCALE)
	end
	grow:SetDuration(RIPPLE_TIME)
	grow:SetSmoothing("OUT")
	local fade = wave:CreateAnimation("Alpha")
	fade:SetFromAlpha(0.9)
	fade:SetToAlpha(0)
	fade:SetDuration(RIPPLE_TIME)
	fade:SetSmoothing("OUT")
	mark.Wave = wave

	local function paint()
		if not (T and T.Accent) then return end
		local r, g, b = T.Accent()
		ripple:SetVertexColor(r, g, b, 1)
		ring:SetVertexColor(r, g, b, 1)
		arrow:SetVertexColor(r, g, b, 1)
		label:SetTextColor(r, g, b, 1)
	end
	paint()
	if T and T.OnChanged then T.OnChanged(paint) end
	return mark
end


local function animate(m)
	if reduceMotion() then
		m.Bob:Stop()
		m.Wave:Stop()
		m.Ripple:Hide()
	else
		m.Ripple:Show()
		if not m.Bob:IsPlaying() then m.Bob:Play() end
		if not m.Wave:IsPlaying() then m.Wave:Play() end
	end
end


local function nodeLabel(index, dest)
	local name = (TaxiNodeName and TaxiNodeName(index)) or dest or ""
	return name:match("^([^,]+),") or name
end

local function nodeFrame(index)
	if TaxiFrame and TaxiFrame.IsShown and TaxiFrame:IsShown() then
		local b = _G["TaxiButton" .. index]
		if b and b:IsShown() then return b end
	end
	local fm = FlightMapFrame
	if fm and fm.IsShown and fm:IsShown() and fm.EnumeratePinsByTemplate then
		for pin in fm:EnumeratePinsByTemplate("FlightMap_FlightPointPinTemplate") do
			if pin.taxiNodeData and pin.taxiNodeData.slotIndex == index then return pin end
		end
	end
	return nil
end










local lines = {}
local hooked = {}
local drawnSlot

local function hideLines()
	for i = 1, #lines do lines[i]:Hide() end
end

local function anchorOf(slot)
	local b = slot and _G["TaxiButton" .. slot]
	if not b then return nil end
	local point, _, relPoint, x, y = b:GetPoint(1)
	if point == "CENTER" and relPoint == "BOTTOMLEFT" then return x, y end
	return nil
end






function Flight.DrawRoute(slot)
	hideLines()
	drawnSlot = nil
	local map = TaxiRouteMap
	if ns.GamepadUI() or not (slot and map and TaxiFrame and TaxiFrame:IsShown() and GetNumRoutes and TaxiGetNodeSlot and DrawLine) then return 0 end
	local hops = GetNumRoutes(slot) or 0
	local previous
	for hop = 1, hops do
		local from, to = TaxiGetNodeSlot(slot, hop, true), TaxiGetNodeSlot(slot, hop, false)
		local sx, sy = anchorOf(from)
		local dx, dy = anchorOf(to)
		if not (sx and dx) or (previous and from ~= previous) then
			hideLines()
			return 0
		end
		previous = to
		local line = lines[hop]
		if not line then
			line = map:CreateTexture(nil, "ARTWORK")
			line:SetTexture("Interface\\TaxiFrame\\UI-Taxi-Line")
			lines[hop] = line
		end
		local T = ns.Theme
		if T and T.Accent then
			local r, g, b = T.Accent()
			line:SetVertexColor(r, g, b, 1)
		end
		DrawLine(line, "TaxiRouteMap", sx, sy, dx, dy, 32, TAXIROUTE_LINEFACTOR)
		line:Show()
	end
	if previous ~= slot then
		hideLines()
		return 0
	end
	drawnSlot = slot
	return hops
end


local function hookButtons()
	if ns.GamepadUI() then return end
	for i = 1, NumTaxiNodes and NumTaxiNodes() or 0 do
		local b = _G["TaxiButton" .. i]
		if b and not hooked[b] then
			hooked[b] = true
			b:HookScript("OnEnter", function(self)
				if Flight.node and self:GetID() ~= Flight.node then hideLines() end
			end)
			b:HookScript("OnLeave", function()
				if Flight.node and TaxiFrame and TaxiFrame:IsShown() then Flight.DrawRoute(Flight.node) end
			end)
		end
	end
end

Flight.destination, Flight.node = nil, nil


local told = false

local function markNode()
	Flight.destination, Flight.node = nil, nil
	if mark then mark:Hide() end
	hideLines()
	if not QoL.On("flightHighlight") then return end
	local dest, nodeID = Flight.Destination()
	local index, listed
	if nodeID then index, listed = Flight.SlotOf(nodeID) end
	if not index and not listed then index = Flight.FindNode(dest) end
	if not index then return end
	Flight.destination, Flight.node = dest or (TaxiNodeName and TaxiNodeName(index)), index

	if ns.Hidden() then return end
	local anchor = nodeFrame(index)
	if anchor then
		local m = markFrame()
		m:SetParent(anchor)
		m:ClearAllPoints()
		m:SetPoint("CENTER", anchor, "CENTER", 0, 0)
		m:SetFrameLevel((anchor:GetFrameLevel() or 1) + 5)
		m.Label:SetText(nodeLabel(index, dest))
		m:Show()
		animate(m)
		hookButtons()
		Flight.DrawRoute(index)
	elseif not told then
		told = true
		ns.Notice(format(L["Route: fly to %s."], TaxiNodeName(index) or dest))
	end
end


function Flight.Highlight()
	markNode()
	ns.Fire("FLIGHT_MARK_CHANGED", Flight.node)
end




function Flight.TakeSlot()
	local slot = Flight.node
	if not (slot and Flight.open) then return nil end
	local E = ns.Engine
	if E and E.GetLiveStep and E.GetStepIndex and E.GetLiveStep() ~= E.GetStepIndex() then return nil end
	local kind = TaxiNodeGetType and TaxiNodeGetType(slot)
	if kind ~= nil and kind ~= "REACHABLE" then return nil end
	return slot, TaxiNodeCost and tonumber(TaxiNodeCost(slot)) or 0
end



function Flight.Take()
	local slot, cost = Flight.TakeSlot()
	if not slot then return false end
	local money = GetMoney and GetMoney() or 0
	local name = nodeLabel(slot, Flight.destination)
	if cost > money then
		ns.Print(format(L["Not enough money to fly to %s: it costs %s."], name, QoL.Money(cost)))
		return false
	end
	TakeTaxiNode(slot)
	return true
end


local autoTried = false





function Flight.AutoTake()
	if autoTried or not QoL.On("flightAutoTake") or shiftGossip or QoL.Shift() or automationPaused() then return false end
	autoTried = true
	return Flight.Take()
end


local function onOpen()
	Flight.Highlight()
	Flight.AutoTake()
end

function Flight.Drawn() return drawnSlot end

ns.RegisterEvent("TAXIMAP_OPENED", function()
	told = false
	Flight.open = true

	if C_Timer and C_Timer.After then ns.After(0, onOpen) else onOpen() end
end)
ns.RegisterEvent("TAXIMAP_CLOSED", function()
	Flight.destination, Flight.node, Flight.open = nil, nil, false
	shiftGossip, autoTried = false, false
	if mark then mark:Hide() end
	hideLines()
	drawnSlot = nil
	told = false
	ns.Fire("FLIGHT_MARK_CHANGED", nil)
end)


local function remark()
	if TaxiFrame and TaxiFrame:IsShown() then Flight.Highlight() end
end
ns.On("ROUTE_CHANGED", remark)
ns.On("NOLVUSQUESTS_HIDDEN", remark)

ns.On("SETTING_CHANGED", function(path)
	if path ~= "" and path ~= "ui" and path ~= "ui.reduceMotion" then return end
	if mark and mark:IsShown() then animate(mark) end
end)
