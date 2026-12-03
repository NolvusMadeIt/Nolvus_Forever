





































local ADDON, ns = (...), NolvusQuests
local Gear = ns.Gear
local L = ns.L
local Slots = ns.BagSlots

local type, pairs = type, pairs

local Bags = {}
Gear.Bags = Bags

local BADGE = 20
local LAYER = 3
local REDRAW = 0.2
local WIDGET = "nolvusquests_upgrade"



function Bags.IsOn()
	if ns.Hidden() or not (Gear.IsEnabled() and ns.Get("gear.bagArrows")) then return false end
	if ns.Get("gear.hideForPawn") and ns.Compat.AddOnPresent("Pawn") then return false end
	return true
end

function Bags.IsUpgrade(link)
	if type(link) ~= "string" or not Bags.IsOn() then return false end



	if Gear.UsesFLB and Gear.UsesFLB(1) and not Gear.UsesFLB(2) then
		local up = Gear.FLB.BagUpgrade(link)
		if up ~= nil then return up end
	end
	return (Gear.IsUpgrade(link) or Gear.FillsEmptySlot(link)) and true or false
end

local function media()
	local T = ns.Theme
	return T and T.Media and T.Media("qol-upgrade") or nil
end

local function paint(t)
	local T = ns.Theme
	if not (T and T.Color) then return end
	local r, g, b = T.Color("success")
	if r then t:SetVertexColor(r, g, b, 1) end
end

local arrows = setmetatable({}, { __mode = "k" })
local widgets = setmetatable({}, { __mode = "k" })





local function arrowFor(button)
	local t = arrows[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, LAYER)
	t:SetSize(BADGE, BADGE)
	t:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	t:SetTexture(media())
	paint(t)
	arrows[button] = t
	return t
end





local function showWidget(details)
	return Bags.IsUpgrade(type(details) == "table" and details.itemLink or nil)
end

local function makeWidget(button)
	local t = button:CreateTexture(nil, "OVERLAY")
	t:SetSize(BADGE, BADGE)
	t:SetTexture(media())
	paint(t)
	widgets[t] = true
	return t
end





local marks = setmetatable({}, { __mode = "k" })

local function ellesmereArrow(button)
	local t = marks[button]
	if t then return t end
	local host = button._textOverlay or button
	t = host:CreateTexture(nil, "OVERLAY", nil, LAYER)
	t:SetSize(BADGE, BADGE)
	t:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
	t:SetTexture(media())
	paint(t)
	marks[button] = t
	return t
end



local function markEllesmere(button, link)
	local t = marks[button]
	if link and Bags.IsUpgrade(link) then
		ellesmereArrow(button):Show()
	elseif t then
		t:Hide()
	end
end

local function paintBagSlot(button, view, itemID, link)
	if view == "ellesmere" then markEllesmere(button, link); return end
	if Bags.IsUpgrade(link) then
		arrowFor(button):Show()
	elseif arrows[button] then
		arrows[button]:Hide()
	end
end

if Slots then
	Slots.Painter("bag-arrows", paintBagSlot)
	Slots.Widget("bag-arrows", WIDGET, L["Nolvus"], showWidget, makeWidget, "top_left")
end





function Bags.Redraw()
	if Slots then Slots.Redraw("bag-arrows") end
end

local pending = false
local function schedule()
	if pending then return end
	pending = true
	local function run()
		pending = false
		Bags.Redraw()
	end
	if C_Timer and C_Timer.After then ns.After(REDRAW, run) else run() end
end

ns.On("GEAR_UPDATED", schedule)
ns.On("NOLVUSQUESTS_HIDDEN", schedule)

if ns.Theme and ns.Theme.OnChanged then
	ns.Theme.OnChanged(function()
		for _, t in pairs(arrows) do paint(t) end
		for t in pairs(widgets) do paint(t) end
		for _, t in pairs(marks) do paint(t) end
	end)
end
