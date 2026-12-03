























local ADDON, ns = (...), NolvusQuests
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


local function xpBar()
	local info = StatusTrackingBarInfo
	local exp = type(info) == "table" and type(info.BarsEnum) == "table" and info.BarsEnum.Experience
	local manager = StatusTrackingBarManager
	local containers = exp and type(manager) == "table" and manager.barContainers
	if type(containers) ~= "table" then return nil end
	for i = 1, #containers do
		local bars = containers[i].bars
		local bar = type(bars) == "table" and bars[exp]
		if type(bar) == "table" and bar.StatusBar and bar.IsShown and bar:IsShown() then return bar end
	end
	return nil
end
Mark.Bar = xpBar


local levelSeen = 0

local function playerLevel()
	return max(readable(UnitLevel and UnitLevel("player")) or 0, levelSeen)
end

local frame



local function look(prop, fallback)
	local TR = ns.UI and ns.UI.Trackers
	local v = TR and TR.Get("xp", prop)
	if v == nil then return fallback end
	return v
end

local function paint(m)
	m = m or frame
	local T = ns.Theme
	if not (m and T and T.Accent) then return end
	local r, g, b = T.Accent()
	local own = look("tickColor", false)
	if type(own) == "table" and tonumber(own[1]) then r, g, b = own[1], own[2], own[3] end
	m.Tick:SetVertexColor(r, g, b, 1)
	m.Tick:SetWidth(math.max(1, tonumber(look("tickWidth", TICK)) or TICK))
	m.Label:SetTextColor(r, g, b, 1)
	m.Label:SetShown(look("label", true) ~= false)
	if T.SetOutline then T.SetOutline(m.Label, look("outline", true) ~= false) end
	if T.SetFontScale then T.SetFontScale(m.Label, tonumber(look("labelSize", 1)) or 1) end
end


local function place(share, m)
	m = m or frame
	local tick = m.Tick
	local x = share and -(1 - share) * (m:GetWidth() or 0) or 0
	tick:ClearAllPoints()
	tick:SetPoint("TOPRIGHT", m, "TOPRIGHT", x, OVERHANG)
	tick:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", x, -OVERHANG)
end



local function dress(m)
	local T = ns.Theme
	local tick = m:CreateTexture(nil, "OVERLAY")
	tick:SetTexture(T and T.Media and T.Media("white") or nil)
	tick:SetWidth(TICK)
	local label = m:CreateFontString(nil, "OVERLAY")
	if T and T.Font then T.Font(label, "small") end
	if T and T.SetOutline then T.SetOutline(label, true) end
	label:SetJustifyH("RIGHT")
	label:SetPoint("RIGHT", tick, "LEFT", -GAP, 0)
	m.Tick, m.Label = tick, label
	place(nil, m)

	m:SetScript("OnSizeChanged", function(self) place(self.share, self) end)
	paint(m)
	return m
end

local function build(bar)
	frame = dress(ns.CreateFrameUnder("Frame", nil, bar))
	Mark.frame = frame
	return frame
end



function Mark.NewDemo(bar)
	local m = CreateFrame("Frame", nil, bar)
	m:SetAllPoints(bar)
	return dress(m)
end
function Mark.FillDemo(m, text, share)
	paint(m)
	m.Label:SetText(text)
	m.share = share
	place(share, m)
end
Mark.Paint = paint


local function attach(bar)
	if not frame then build(bar) end
	if frame.bar ~= bar then
		frame.bar = bar
		frame:SetParent(bar)
		frame:ClearAllPoints()
		frame:SetAllPoints(bar.StatusBar)
	end
	frame:SetFrameStrata("MEDIUM")
	local over = bar.OverlayFrame
	frame:SetFrameLevel(((over and over:GetFrameLevel()) or bar:GetFrameLevel() or 1) + 1)
	return frame
end

function Mark.Refresh()
	local text, share

	local shown = xpBar()
	if not shown then
		if frame then frame:Hide() end
		return
	end



	if not (shown.IsVisible and shown:IsVisible()) then return end
	if QoL.On("xpTargetMark") and not ns.Hidden() then
		local level = playerLevel()
		local cap = readable(GetMaxPlayerLevel and GetMaxPlayerLevel())
		local E = ns.Engine
		if level > 0 and not (cap and level >= cap) and E and E.LevelTarget then
			local target, _, frac = E.LevelTarget(level)
			text = Mark.Label(level, target, frac)
			if text and target == level then share = frac end
		end
	end
	local bar = text and xpBar()
	if not bar then
		if frame then frame:Hide() end
		return
	end
	attach(bar).Label:SetText(text)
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
	if (path == "" or path == "trackers" or path:sub(1, 12) == "trackers.xp.") and frame then paint() end
end)

ns.On("NOLVUSQUESTS_HIDDEN", schedule)
if ns.Theme and ns.Theme.OnChanged then ns.Theme.OnChanged(function() paint() end) end
