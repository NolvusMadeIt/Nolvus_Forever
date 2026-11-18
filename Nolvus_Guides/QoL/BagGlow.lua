local ADDON, ns = ...

local QoL = ns.QoL
local Client = QoL.Client
local L = ns.L

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall

local BagGlow = {}
QoL.BagGlow = BagGlow

local TEXTURE = "Interface\\Buttons\\UI-ActionButton-Border"
local SCALE = 1.9
local LAYER = 2
local WIDGET = "nolvus_step_item"
local LOCK = "Interface\\PetBattles\\PetBattle-LockIcon"
local LOCK_SIZE = 14
local KEEP_WIDGET = "nolvus_kept_item"

local function paint(t)
	local T = ns.Theme
	local r, g, b = 1, 0.82, 0
	if T and T.Accent then r, g, b = T.Accent() end
	t:SetVertexColor(r, g, b, 1)
end

local items, kept = {}, {}

function BagGlow.Items(view, raw)
	local out = {}
	if not view then return out end
	local goals = view.goals or {}
	for g = 1, #goals do
		local gv = goals[g]
		if QoL.Open(gv) then
			local item = gv.item or (raw and raw[g] and raw[g].item)
			if item and (gv.t == "use" or (gv.t == "collect" and gv.quest)) then out[item] = true end
		end
	end
	local B = QoL.Buttons
	local chosen = B and B.ChooseQuestItem and B.ChooseQuestItem(view, raw)
	if chosen then out[chosen] = true end
	return out
end

local function wanted(itemID)
	return itemID ~= nil and items[itemID] == true
end

local function locked(itemID)
	return itemID ~= nil and kept[itemID] ~= nil and not wanted(itemID) and (Client.SellPrice(itemID) or 0) > 0
end

---------------------------------------------------------------------------
-- The client's bags
---------------------------------------------------------------------------

local glows = setmetatable({}, { __mode = "k" })
local widgets = setmetatable({}, { __mode = "k" })
local locks = setmetatable({}, { __mode = "k" })

local function lockFor(button)
	local t = locks[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, LAYER)
	t:SetSize(LOCK_SIZE, LOCK_SIZE)
	t:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
	t:SetTexture(LOCK)
	locks[button] = t
	return t
end

local function pulse(t)
	if not t.CreateAnimationGroup then return end
	local ag = t:CreateAnimationGroup()
	ag:SetLooping("BOUNCE")
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.35)
	a:SetDuration(0.7)
	t.pulse = ag
end

local function glowFor(button)
	local t = glows[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, LAYER)
	local w, h = 37, 37
	if button.GetSize then w, h = button:GetSize() end
	t:SetSize((w or 37) * SCALE, (h or 37) * SCALE)
	t:SetPoint("CENTER", button, "CENTER", 0, 0)
	t:SetTexture(TEXTURE)
	if t.SetBlendMode then t:SetBlendMode("ADD") end
	paint(t)
	pulse(t)
	glows[button] = t
	return t
end

local function show(t)
	t:Show()
	if t.pulse and not t.pulse:IsPlaying() then t.pulse:Play() end
end

local function hide(t)
	if t.pulse then t.pulse:Stop() end
	t:Hide()
end

local function itemOf(button)
	local ok, bag = pcall(button.GetBagID, button)
	if not (ok and type(bag) == "number") then return nil end
	local info = Client.SlotInfo(bag, button:GetID())
	if info and info.itemID then return info.itemID end
	local C = C_Container
	return C and C.GetContainerItemLink and Client.ItemIDFromLink(C.GetContainerItemLink(bag, button:GetID())) or nil
end

local function updateFrame(frame)
	if type(frame.EnumerateValidItems) ~= "function" then return end
	local on = QoL.On("bagGlow")
	for _, button in frame:EnumerateValidItems() do
		local id = on and itemOf(button)
		if id and wanted(id) then
			show(glowFor(button))
		elseif glows[button] then
			hide(glows[button])
		end
		if id and locked(id) then
			lockFor(button):Show()
		elseif locks[button] then
			locks[button]:Hide()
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
	API.RegisterCornerWidget(L["Nolvus Guides: step item"], WIDGET, function(_, details)
		return QoL.On("bagGlow") and type(details) == "table" and wanted(details.itemID) or false
	end, function(button)
		local t = button:CreateTexture(nil, "OVERLAY")
		local w = button.GetWidth and button:GetWidth() or 37
		t:SetSize(w * 0.6, w * 0.6)
		t:SetTexture(TEXTURE)
		if t.SetBlendMode then t:SetBlendMode("ADD") end
		paint(t)
		widgets[t] = true
		return t
	end, { corner = "bottom_right", priority = 1 })
	API.RegisterCornerWidget(L["Nolvus Guides: kept for the guide"], KEEP_WIDGET, function(_, details)
		return QoL.On("bagGlow") and type(details) == "table" and locked(details.itemID) or false
	end, function(button)
		local t = button:CreateTexture(nil, "OVERLAY")
		t:SetSize(LOCK_SIZE, LOCK_SIZE)
		t:SetTexture(LOCK)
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

---------------------------------------------------------------------------
-- Keeping the glow on the step's items
---------------------------------------------------------------------------

function BagGlow.Redraw()
	for _, f in ipairs(containerFrames()) do
		if hooked[f] and f:IsShown() then onUpdateItems(f) end
	end
	local API = baganator and baganatorAPI()
	local active = API and (not API.IsCornerWidgetActive or API.IsCornerWidgetActive(WIDGET) or API.IsCornerWidgetActive(KEEP_WIDGET))
	if API and API.RequestItemButtonsRefresh and active then
		local reasons = _G.Baganator.Constants and _G.Baganator.Constants.RefreshReason
		API.RequestItemButtonsRefresh(reasons and reasons.ItemWidgets and { reasons.ItemWidgets } or nil)
	end
end

local function same(a, b)
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function refresh()
	local view, raw = QoL.CurrentStep()
	local on = QoL.On("bagGlow")
	local now = on and BagGlow.Items(view, raw) or {}
	local keep = {}
	local E = ns.Engine
	local all = on and E and E.KeptItems and E.KeptItems()
	if all then for id, s in pairs(all) do keep[id] = s end end
	if same(now, items) and same(keep, kept) then return end
	items, kept = now, keep
	BagGlow.Redraw()
end
local refreshSoon = QoL.Coalesce(refresh)
BagGlow.Refresh = refresh

QoL.OnStep(refreshSoon)
ns.RegisterEvent("BAG_UPDATE_DELAYED", refreshSoon)
ns.RegisterEvent("QUEST_LOG_UPDATE", refreshSoon)
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.bagGlow" or path == "qol" or path == "" then
		items, kept = {}, {}
		refreshSoon()
		BagGlow.Redraw()
	end
end)

if ns.Theme and ns.Theme.OnChanged then
	ns.Theme.OnChanged(function()
		for _, t in pairs(glows) do paint(t) end
		for t in pairs(widgets) do paint(t) end
	end)
end
