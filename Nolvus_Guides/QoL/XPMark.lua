local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL
local readable = ns.Compat.Readable

local type, max, format = type, math.max, string.format

local Mark = {}
QoL.XPMark = Mark

local TICK = 2
local OVERHANG = 2
local GAP = 3

function Mark.Label(level, target, frac)
	if type(level) ~= "number" or type(target) ~= "number" or target < level then return nil end
	local pct = type(frac) == "number" and frac > 0 and frac < 1 and math.floor(frac * 100 + 0.5) or nil
	if target == level then return pct and format(L["Guide: %d%% of this level"], pct) or nil end
	if pct then return format(L["Guide: %d (%d%%)"], target, pct) end
	if target == level + 1 then return format(L["Guide: %d"], target) end
	return format(L["Guide: %d (%d levels)"], target, target - level)
end

-- the bar the mark sits on: the XP Bar (QoL/FlareXPBar.lua) while it shows XP, else Blizzard's;
-- returns the holder and the status bar
local function xpBar()
	local XPB = QoL.FlareNS and QoL.FlareNS.XPBar
	local host = XPB and XPB.MarkHost and XPB.MarkHost()
	if host then return host, host end
	local info = StatusTrackingBarInfo
	local exp = type(info) == "table" and type(info.BarsEnum) == "table" and info.BarsEnum.Experience
	local manager = StatusTrackingBarManager
	local containers = exp and type(manager) == "table" and manager.barContainers
	if type(containers) ~= "table" then return nil end
	for i = 1, #containers do
		local bars = containers[i].bars
		local bar = type(bars) == "table" and bars[exp]
		if type(bar) == "table" and bar.StatusBar and bar.IsShown and bar:IsShown() then return bar, bar.StatusBar end
	end
	return nil
end

local levelSeen = 0

local function playerLevel()
	return max(readable(UnitLevel and UnitLevel("player")) or 0, levelSeen)
end

local frame

local function paint()
	local T = ns.Theme
	if not (frame and T and T.Accent) then return end
	local r, g, b = T.Accent()
	frame.Tick:SetVertexColor(r, g, b, 1)
	frame.Label:SetTextColor(r, g, b, 1)
end

local function place(share)
	local tick = frame.Tick
	local x = share and -(1 - share) * (frame:GetWidth() or 0) or 0
	tick:ClearAllPoints()
	tick:SetPoint("TOPRIGHT", frame, "TOPRIGHT", x, OVERHANG)
	tick:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", x, -OVERHANG)
end

local function build(bar)
	local T = ns.Theme
	frame = ns.CreateFrameUnder("Frame", nil, bar)
	local tick = frame:CreateTexture(nil, "OVERLAY")
	tick:SetTexture(T and T.Media and T.Media("white") or nil)
	tick:SetWidth(TICK)
	local label = frame:CreateFontString(nil, "OVERLAY")
	if T and T.Font then T.Font(label, "small") end
	if T and T.SetOutline then T.SetOutline(label, true) end
	label:SetJustifyH("RIGHT")
	label:SetPoint("RIGHT", tick, "LEFT", -GAP, 0)
	frame.Tick, frame.Label = tick, label
	place(nil)
	frame:SetScript("OnSizeChanged", function() place(frame.share) end)
	Mark.frame = frame
	paint()
	return frame
end

local function attach(bar, status)
	if not frame then build(bar) end
	if frame.bar ~= bar then
		frame.bar = bar
		frame:SetParent(bar)
		frame:ClearAllPoints()
		frame:SetAllPoints(status or bar)
	end
	frame:SetFrameStrata(bar:GetFrameStrata() == "LOW" and "LOW" or "MEDIUM")
	local over = bar.OverlayFrame
	frame:SetFrameLevel(((over and over:GetFrameLevel()) or bar:GetFrameLevel() or 1) + 3)
	return frame
end

function Mark.Refresh()
	local text, share
	if QoL.On("xpTargetMark") then
		local level = playerLevel()
		local cap = readable(GetMaxPlayerLevel and GetMaxPlayerLevel())
		local E = ns.Engine
		if level > 0 and not (cap and level >= cap) and E and E.LevelTarget then
			local target, _, frac = E.LevelTarget(level)
			text = Mark.Label(level, target, frac)
			if text and target == level then share = frac end
		end
	end
	local bar, status
	if text then bar, status = xpBar() end
	if not bar then
		if frame then frame:Hide() end
		return
	end
	attach(bar, status).Label:SetText(text)
	if frame.share ~= share then
		frame.share = share
		place(share)
	end
	frame:Show()
end

local schedule = QoL.Coalesce(Mark.Refresh)

ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	levelSeen = readable(level) or levelSeen
	schedule()
end)
QoL.WhileOn("xpTargetMark", "PLAYER_XP_UPDATE", schedule)
QoL.WhileOn("xpTargetMark", "PLAYER_ENTERING_WORLD", schedule)
QoL.OnStep(schedule)
ns.OnLogin(schedule)
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.xpTargetMark" or path == "qol" or path == "" then schedule() end
end)
if ns.Theme and ns.Theme.OnChanged then ns.Theme.OnChanged(paint) end
