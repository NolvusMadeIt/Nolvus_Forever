






























local ADDON, ns = (...), NolvusQuests
local QoL = ns.QoL
local Client = QoL.Client
local L = ns.L
local Slots = ns.BagSlots

local type, pairs = type, pairs

local BagGlow = {}
QoL.BagGlow = BagGlow

local TEXTURE = "Interface\\Buttons\\UI-ActionButton-Border"
local SCALE = 1.9
local LAYER = 2



local WIDGET = "nolvusquests_step_glow"
local LOCK = "Interface\\PetBattles\\PetBattle-LockIcon"
local LOCK_SIZE = 14



local KEEP_WIDGET = "nolvusquests_keep_lock"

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





local glows = setmetatable({}, { __mode = "k" })
local widgets = setmetatable({}, { __mode = "k" })
local locks = setmetatable({}, { __mode = "k" })
local eGlows = setmetatable({}, { __mode = "k" })
local eLocks = setmetatable({}, { __mode = "k" })

local function lockFor(button, view)
	local cache = view == "ellesmere" and eLocks or locks
	local t = cache[button]
	if t then return t end
	local host = view == "ellesmere" and (button._textOverlay or button) or button
	t = host:CreateTexture(nil, "OVERLAY", nil, LAYER)
	t:SetSize(LOCK_SIZE, LOCK_SIZE)
	if view ~= "ellesmere" then t:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 1, 1) end
	t:SetTexture(LOCK)
	cache[button] = t
	return t
end

local function placeEllesmereLock(t, button, itemID)
	local host = button._textOverlay or button
	local Q = ns.QuestDB
	local beside = Q and Q.BagMarkShown and Q.BagMarkShown(itemID)
	t:ClearAllPoints()
	t:SetPoint("TOPRIGHT", host, "TOPRIGHT", beside and -17 or -1, -1)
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


local function ring(parent, anchor, button)
	local t = parent:CreateTexture(nil, "OVERLAY", nil, LAYER)
	local w, h = 37, 37
	if button.GetSize then w, h = button:GetSize() end
	t:SetSize((w and w > 0 and w or 37) * SCALE, (h and h > 0 and h or 37) * SCALE)
	t:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	t:SetTexture(TEXTURE)
	if t.SetBlendMode then t:SetBlendMode("ADD") end
	paint(t)
	return t
end

local function glowFor(button, view)
	local cache = view == "ellesmere" and eGlows or glows
	local t = cache[button]
	if t then return t end
	local host = view == "ellesmere" and (button._textOverlay or button) or button
	t = ring(host, host, button)
	pulse(t)
	cache[button] = t
	return t
end

local function show(t)
	t:Show()
	if not t.pulse then return end
	if ns.Get("ui.reduceMotion") then
		t.pulse:Stop()

		if t.SetAlpha then t:SetAlpha(1) end
		return
	end
	if not t.pulse:IsPlaying() then t.pulse:Play() end
end

local function hide(t)
	if t.pulse then t.pulse:Stop() end
	t:Hide()
end


local function glowing()
	return QoL.On("bagGlow") and not ns.Hidden()
end

local function paintBagSlot(button, view, itemID, link)
	local glowCache = view == "ellesmere" and eGlows or glows
	local lockCache = view == "ellesmere" and eLocks or locks
	local id = glowing() and itemID
	if id and wanted(id) then
		show(glowFor(button, view))
	elseif glowCache[button] then
		hide(glowCache[button])
	end
	if id and locked(id) then
		local lock = lockFor(button, view)
		if view == "ellesmere" then placeEllesmereLock(lock, button, id) end
		lock:Show()
	elseif lockCache[button] then
		lockCache[button]:Hide()
	end
end





local function showStepItem(details)
	return glowing() and type(details) == "table" and wanted(details.itemID) or false
end


local function makeStepItem(button)
	local frame = CreateFrame("Frame")
	frame:SetParent(button)
	frame:SetSize(1, 1)
	widgets[ring(frame, button, button)] = true
	return frame
end

local function showKeptItem(details)
	return glowing() and type(details) == "table" and locked(details.itemID) or false
end

local function makeKeptItem(button)
	local t = button:CreateTexture(nil, "OVERLAY")
	t:SetSize(LOCK_SIZE, LOCK_SIZE)
	t:SetTexture(LOCK)
	return t
end

if Slots then
	Slots.Painter("step-glow", paintBagSlot)

	Slots.Widget("step-glow", WIDGET, L["Nolvus: step item"], showStepItem, makeStepItem, "bottom_left")
	Slots.Widget("step-glow", KEEP_WIDGET, L["Nolvus: kept for the guide"], showKeptItem, makeKeptItem, "bottom_left")
end





function BagGlow.Redraw()
	if Slots then Slots.Redraw("step-glow") end
end


local function same(a, b)
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end


local function refresh()
	if not glowing() then return end
	local view, raw = QoL.CurrentStep()
	local now = BagGlow.Items(view, raw)
	local keep = {}
	local E = ns.Engine
	local all = E and E.KeptItems and E.KeptItems()
	if all then for id, s in pairs(all) do keep[id] = s end end
	if same(now, items) and same(keep, kept) then return end
	items, kept = now, keep
	BagGlow.Redraw()
end
local refreshSoon, refreshOnLog = QoL.Coalesce(refresh)
BagGlow.Refresh = refresh

QoL.OnStep(refreshSoon)
QoL.WhileOn("bagGlow", "BAG_UPDATE_DELAYED", refreshSoon)
QoL.WhileOn("bagGlow", "QUEST_LOG_UPDATE", refreshOnLog)
local function reset()
	items, kept = {}, {}
	if glowing() then refreshSoon() end
	BagGlow.Redraw()
end
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.bagGlow" or path == "qol" or path == "" then reset() end
	if path == "ui.reduceMotion" or path == "ui" then BagGlow.Redraw() end
end)
ns.On("NOLVUSQUESTS_HIDDEN", reset)

if ns.Theme and ns.Theme.OnChanged then
	ns.Theme.OnChanged(function()
		for _, t in pairs(glows) do paint(t) end
		for _, t in pairs(eGlows) do paint(t) end
		for t in pairs(widgets) do paint(t) end
	end)
end
