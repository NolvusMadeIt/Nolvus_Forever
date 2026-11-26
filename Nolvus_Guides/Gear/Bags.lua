-- From Nolvus 2.x (Gear). Runs on the small 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy

local Gear = ns.Gear
local L = ns.L

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall

local Bags = {}
Gear.Bags = Bags

local BADGE = 20
local LAYER = 3
local REDRAW = 0.2
local WIDGET = "nolvus_upgrade"

function Bags.IsOn()
	if not (Gear.IsEnabled() and ns.Get("gear.bagArrows")) then return false end
	if ns.Get("gear.hideForPawn") and ns.Compat.AddOnPresent("Pawn") then return false end
	return true
end

function Bags.IsUpgrade(link)
	if type(link) ~= "string" or not Bags.IsOn() then return false end
	return (Gear.IsUpgrade(link) or Gear.FillsEmptySlot(link)) and true or false
end

local function media() return nil end -- the game's own green arrow atlas is used instead

local function paint(t)
	local T = ns.Theme
	if not (T and T.Color) then return end
	local r, g, b = T.Color("success")
	if r then t:SetVertexColor(r, g, b, 1) end
end

local arrows = setmetatable({}, { __mode = "k" })
local widgets = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- The client's bags
---------------------------------------------------------------------------

local function arrowFor(button)
	local t = arrows[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, LAYER)
	t:SetSize(BADGE, BADGE)
	t:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	t:SetAtlas("bags-greenarrow")
	arrows[button] = t
	return t
end

local function linkOf(button)
	local ok, bag = pcall(button.GetBagID, button)
	if not (ok and type(bag) == "number") then return nil end
	return Gear.Client.BagLink(bag, button:GetID())
end

local function updateFrame(frame)
	if type(frame.EnumerateValidItems) ~= "function" then return end
	local on = Bags.IsOn()
	for _, button in frame:EnumerateValidItems() do
		local up = on and Bags.IsUpgrade(linkOf(button))
		if up then
			arrowFor(button):Show()
		elseif arrows[button] then
			arrows[button]:Hide()
		end
	end
end

local function onUpdateItems(frame)
	ns.SafeCall(updateFrame, frame)
end

local function containerFrames()
	local out = {}
	local list = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
	if type(list) == "table" then
		for _, f in ipairs(list) do out[#out + 1] = f end
	end
	if ContainerFrameCombinedBags then out[#out + 1] = ContainerFrameCombinedBags end
	return out
end

local hooked = setmetatable({}, { __mode = "k" })

local function hookBags()
	if not hooksecurefunc then return end
	for _, f in ipairs(containerFrames()) do
		if not hooked[f] and type(f.UpdateItems) == "function" then
			hooksecurefunc(f, "UpdateItems", onUpdateItems)
			hooked[f] = true
		end
	end
end
hookBags()
ns.OnLogin(hookBags)

local baganator = false

local function baganatorAPI()
	local B = _G.Baganator
	local API = type(B) == "table" and B.API
	if type(API) == "table" and API.RegisterCornerWidget then return API end
	return nil
end

local function registerBaganator()
	if baganator then return true end
	local API = baganatorAPI()
	if not API then return false end
	baganator = true
	API.RegisterCornerWidget(L["Nolvus Guides"], WIDGET, function(_, details)
		return Bags.IsUpgrade(type(details) == "table" and details.itemLink or nil)
	end, function(button)
		local t = button:CreateTexture(nil, "OVERLAY")
		t:SetSize(BADGE, BADGE)
		t:SetAtlas("bags-greenarrow")
		paint(t)
		widgets[t] = true
		return t
	end, { corner = "top_left", priority = 1 })
	return true
end

local function onAddonLoaded(_, name)
	if name == "Baganator" and registerBaganator() then
		ns.UnregisterEvent("ADDON_LOADED", onAddonLoaded)
	end
end

if not registerBaganator() then ns.RegisterEvent("ADDON_LOADED", onAddonLoaded) end

local ELLESMERE = "Nolvus Guides"
local ellesmere = false
local marks = setmetatable({}, { __mode = "k" })
local painted = setmetatable({}, { __mode = "k" })

local function ellesmereAPI()
	local B = _G.EUI_Bags
	if type(B) == "table" and type(B.RegisterItemOverlayIcon) == "function" then return B end
	return nil
end

local function markEllesmere(button, link)
	local t = marks[button]
	if link and Bags.IsUpgrade(link) then
		if not t then
			local host = button._textOverlay or button
			t = host:CreateTexture(nil, "OVERLAY", nil, LAYER)
			t:SetSize(BADGE, BADGE)
			t:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
			t:SetAtlas("bags-greenarrow")
			paint(t)
			marks[button] = t
		end
		t:Show()
	elseif t then
		t:Hide()
	end
end

local function paintEllesmere(button, data)
	local link
	if type(data) == "table" then
		link = data.itemLink
		if not link and data.bag and data.slot and data.slot > 0 then link = Gear.Client.BagLink(data.bag, data.slot) end
	end
	painted[button] = link or false
	markEllesmere(button, link)
end

local function registerEllesmere()
	if ellesmere then return true end
	local B = ellesmereAPI()
	if not B then return false end
	ellesmere = true
	B.RegisterItemOverlayIcon(ELLESMERE, paintEllesmere)
	return true
end

local function onEllesmereLoaded(_, name)
	if name == "EllesmereUIBags" and registerEllesmere() then
		ns.UnregisterEvent("ADDON_LOADED", onEllesmereLoaded)
	end
end

if not registerEllesmere() then ns.RegisterEvent("ADDON_LOADED", onEllesmereLoaded) end

---------------------------------------------------------------------------
-- Keeping the arrows fresh
---------------------------------------------------------------------------

function Bags.Redraw()
	for _, f in ipairs(containerFrames()) do
		if hooked[f] and f:IsShown() then onUpdateItems(f) end
	end
	for button, link in pairs(painted) do
		if button:IsVisible() then markEllesmere(button, link or nil) end
	end
	local API = baganator and baganatorAPI()
	if API and API.RequestItemButtonsRefresh and (not API.IsCornerWidgetActive or API.IsCornerWidgetActive(WIDGET)) then
		local reasons = Baganator.Constants and Baganator.Constants.RefreshReason
		API.RequestItemButtonsRefresh(reasons and reasons.ItemWidgets and { reasons.ItemWidgets } or nil)
	end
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

if ns.Theme and ns.Theme.OnChanged then
	ns.Theme.OnChanged(function()
		for _, t in pairs(arrows) do paint(t) end
		for t in pairs(widgets) do paint(t) end
		for _, t in pairs(marks) do paint(t) end
	end)
end
