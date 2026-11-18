local ADDON, ns = ...
local Nav = ns.Nav
if not Nav then return end

local Marker = {}
Nav.worldMarker = Marker

ns.RegisterDefaults("nav", { goalPin = true, goalPinBounce = true, goalPinScale = 1 })

local MEDIA = Nav.MEDIA or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Nav\\")
local PIN_W, PIN_H = 26, 52
local TIP = PIN_H * (171 / 256)
local HOP_HEIGHT, HOP_UP, HOP_DOWN = 14, 0.3, 0.3
local OCCLUDED_ALPHA = 0.6

local pin, driver
local hideGame, hooked = false, false
local elapsed = 0

local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok then return a end
	return nil
end

local function hookGame()
	if hooked then return end
	local f = _G.SuperTrackedFrame
	if not (f and hooksecurefunc and type(f.UpdateAlpha) == "function") then return end
	hooked = true
	hooksecurefunc(f, "UpdateAlpha", function(self)
		if hideGame then self:SetAlpha(0) end
	end)
end
local function setHideGame(on)
	if on and not hooked then hookGame() end
	if not hooked then on = false end
	if on == hideGame then return end
	hideGame = on
	if on and _G.SuperTrackedFrame then _G.SuperTrackedFrame:SetAlpha(0) end
end

local function make()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetSize(PIN_W * 2, PIN_H + 30)
	f:SetFrameStrata("LOW")
	f:EnableMouse(false)
	f.shadow = f:CreateTexture(nil, "BACKGROUND")
	f.shadow:SetTexture(MEDIA .. "goalpin-shadow")
	f.shadow:SetSize(PIN_W * 0.95, PIN_W * 0.42)
	f.shadow:SetPoint("CENTER", f, "BOTTOM", 0, 30)
	f.shadow:SetAlpha(0.65)
	f.hop = CreateFrame("Frame", nil, f)
	f.hop:SetSize(PIN_W, PIN_H)
	f.hop:SetPoint("TOP", f, "BOTTOM", 0, 30 + TIP)
	f.tex = f.hop:CreateTexture(nil, "ARTWORK")
	f.tex:SetTexture(MEDIA .. "goalpin")
	f.tex:SetAllPoints()
	f.dist = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.dist:SetPoint("TOP", f.shadow, "BOTTOM", 0, -1)
	f.dist:SetTextColor(1, 0.82, 0)
	f.dist:SetShadowColor(0, 0, 0, 1)
	f.dist:SetShadowOffset(1, -1)

	local g = f.hop:CreateAnimationGroup()
	g:SetLooping("REPEAT")
	local up = g:CreateAnimation("Translation")
	up:SetOffset(0, HOP_HEIGHT) up:SetDuration(HOP_UP) up:SetSmoothing("OUT") up:SetOrder(1)
	local down = g:CreateAnimation("Translation")
	down:SetOffset(0, -HOP_HEIGHT) down:SetDuration(HOP_DOWN) down:SetSmoothing("IN") down:SetOrder(2)
	f.hopAnim = g
	local sg = f.shadow:CreateAnimationGroup()
	sg:SetLooping("REPEAT")
	local function step(order, from, to, smoothing, duration)
		local s = sg:CreateAnimation("Scale")
		if s.SetScaleFrom then
			s:SetScaleFrom(from, from) s:SetScaleTo(to, to)
		else
			s:SetScale(to / from, to / from)
		end
		s:SetDuration(duration) s:SetSmoothing(smoothing) s:SetOrder(order)
	end
	step(1, 1, 0.6, "OUT", HOP_UP)
	step(2, 0.6, 1, "IN", HOP_DOWN)
	f.shadowAnim = sg
	f:Hide()
	return f
end

local function setBounce(on)
	if not pin then return end
	if on then
		if not pin.hopAnim:IsPlaying() then pin.hopAnim:Play() end
		if not pin.shadowAnim:IsPlaying() then pin.shadowAnim:Play() end
	else
		pin.hopAnim:Stop()
		pin.shadowAnim:Stop()
	end
end

local function hidePin()
	if pin and pin:IsShown() then
		setBounce(false)
		pin:Hide()
	end
	setHideGame(false)
end

local function update()
	local N = C_Navigation
	local nav = ns.Get("nav.goalPin") and N and call(N.GetFrame)
	if not nav then
		if driver then driver:Hide() end
		hidePin()
		return
	end
	if call(N.WasClampedToScreen) or (N.HasValidScreenPosition and not call(N.HasValidScreenPosition)) then
		hidePin()
		return
	end
	local state = N.GetTargetState and call(N.GetTargetState)
	local E = Enum and Enum.NavigationState
	if E and (state == E.Invalid or state == E.Disabled) then
		hidePin()
		return
	end
	local P = Nav.platePin
	if P and P.IsShown and P.IsShown() then
		if pin and pin:IsShown() then setBounce(false) pin:Hide() end
		setHideGame(true)
		return
	end
	pin = pin or make()
	if pin.anchor ~= nav then
		pin:ClearAllPoints()
		pin:SetPoint("BOTTOM", nav, "CENTER", 0, -30)
		pin.anchor = nav
	end
	local scale = tonumber(ns.Get("nav.goalPinScale")) or 1
	if pin.scale ~= scale then pin:SetScale(scale) pin.scale = scale end
	local d = N.GetDistance and call(N.GetDistance)
	local text = type(d) == "number" and d > 0 and ns.FormatDistance(d) or ""
	if pin.text ~= text then pin.dist:SetText(text) pin.text = text end
	pin:SetAlpha(E and state == E.Occluded and OCCLUDED_ALPHA or 1)
	if not pin:IsShown() then pin:Show() end
	setBounce(ns.Get("nav.goalPinBounce") ~= false)
	setHideGame(true)
end
Marker.Update = function() pcall(update) end
Marker.IsShown = function() return pin ~= nil and pin:IsShown() end
Marker.MakePin = make
Marker.SetHideGame = setHideGame

driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(_, dt)
	elapsed = elapsed + dt
	if elapsed < 0.1 then return end
	elapsed = 0
	pcall(update)
end)
local function wake()
	local on = ns.Get("nav.goalPin") and C_Navigation and call(C_Navigation.GetFrame) ~= nil
	if on then
		elapsed = 1
		driver:Show()
	else
		driver:Hide()
		hidePin()
	end
end
Marker.Wake = wake

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "NAVIGATION_FRAME_CREATED", "NAVIGATION_FRAME_DESTROYED", "SUPER_TRACKING_CHANGED" }) do
	pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event)
	if event == "NAVIGATION_FRAME_DESTROYED" and pin then pin.anchor = nil end
	if event == "NAVIGATION_FRAME_CREATED" and pin then pin.anchor = nil end
	wake()
end)
if ns.On then
	ns.On("SETTING_CHANGED", function(path)
		if type(path) == "string" and (path == "" or path == "nav" or path:find("^nav%.goalPin")) then wake() end
	end)
end
