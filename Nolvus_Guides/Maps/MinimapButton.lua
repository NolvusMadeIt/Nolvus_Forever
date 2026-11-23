local ADDON, ns = ...
local Maps = ns.Maps
local L = ns.L

local abs, floor, max = math.abs, math.floor, math.max
local cos, sin, atan2, rad, deg = math.cos, math.sin, math.atan2, math.rad, math.deg

local SIZE = 31
local EDGE = 5
local RING_SIZE = 50
local DISC_SIZE = 24
local ICON_SIZE = 20
local RING_R, RING_G, RING_B = 1.45, 1.38, 1.22

local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local DISC = "Interface\\Minimap\\UI-Minimap-Background"
local HIGHLIGHT = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"

local button
local Notice = {}

local function angle()
	local a = tonumber(ns.Get("maps.minimapButtonAngle"))
	return a and a % 360 or 225
end

local function place(a)
	local x, y = cos(rad(a)), sin(rad(a))
	if GetMinimapShape and GetMinimapShape() == "SQUARE" then
		local m = max(abs(x), abs(y))
		x, y = x / m, y / m
	end
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", x * (Minimap:GetWidth() / 2 + EDGE), y * (Minimap:GetHeight() / 2 + EDGE))
end

local function cursorAngle()
	local mx, my = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	return floor(deg(atan2(cy / scale - my, cx / scale - mx)) + 0.5) % 360
end

local function showTip(self)
	local lines = { L["Click: show or hide the guide"], L["Right-click: menu"] }
	if self == button then lines[#lines + 1] = L["Drag: move it around the minimap"] end
	local n = ns.ErrorUnread and ns.ErrorUnread() or 0
	if n > 0 then
		lines[#lines + 1] = n == 1 and L["A Lua error is waiting in the menu."] or L["%d Lua errors"]:format(n)
	end
	local up = Notice.TipLines and Notice.TipLines()
	if up then
		for i = 1, #up do lines[#lines + 1] = up[i] end
	end
	ns.Widgets.Tooltip(self, "ANCHOR_LEFT", "Nolvus Guides", lines)
end

function Maps.ShowMenu(anchor)
	local W = ns.Widgets
	if not (W and W.ShowMenu and anchor) then return end
	if W.MenuShown(anchor) then return W.HideMenu() end
	local shown = ns.GuideShown()
	local menu = {
		{ text = shown and L["Hide window"] or L["Show window"], icon = "window", onClick = function() ns.Fire("TOGGLE_FRAME") end },
		{ text = L["Guides"], icon = "guides", onClick = function() ns.Fire("SHOW_PICKER") end },
		{ text = L["Lookup"], icon = "search", onClick = function() ns.Fire("SHOW_LOOKUP") end },
		{ text = L["Options"], icon = "sliders", onClick = function() ns.Fire("SHOW_OPTIONS") end },
		{ separator = true },
		{ text = L["Report a problem"], icon = "bug", onClick = function() ns.Fire("SHOW_REPORT") end },
	}
	local errs = ns.Errors and ns.Errors() or {}
	if #errs > 0 then
		menu[#menu + 1] = { text = #errs == 1 and L["Open Lua errors"] or L["%d Lua errors"]:format(#errs), icon = "bug", onClick = function() ns.Fire("SHOW_LUA_ERRORS") end }
	end
	W.ShowMenu(anchor, menu, { point = "TOPRIGHT", relPoint = "BOTTOMLEFT", x = 4, y = 4 })
end

function Nolvus_OnAddonCompartmentClick(_, which, row)
	if which == "RightButton" then
		Maps.ShowMenu(row or UIParent)
	elseif not Notice.Click(row or UIParent) then
		ns.Fire("TOGGLE_FRAME")
	end
end

function Nolvus_OnAddonCompartmentEnter(_, row)
	if row then showTip(row) end
end

function Nolvus_OnAddonCompartmentLeave(_, row)
	if ns.Widgets then ns.Widgets.HideTooltip(row) end
end

local function build()
	if button then return button end
	local W = ns.Widgets
	if not (W and W.Tex and Minimap) then return nil end
	button = ns.CreateFrameUnder("Button", "NolvusMinimapButton", Minimap)
	button:SetSize(SIZE, SIZE)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	local disc = button:CreateTexture(nil, "BACKGROUND")
	disc:SetTexture(DISC)
	disc:SetVertexColor(0, 0, 0, 1)
	disc:SetSize(DISC_SIZE, DISC_SIZE)
	disc:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.Background = disc
	local logo = W.Tex(button, "ARTWORK", "logo")
	logo:SetSize(ICON_SIZE, ICON_SIZE)
	logo:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.Icon = logo
	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetTexture(RING)
	ring:SetVertexColor(RING_R, RING_G, RING_B, 1)
	ring:SetSize(RING_SIZE, RING_SIZE)
	ring:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	button.Border = ring
	button:SetHighlightTexture(HIGHLIGHT, "ADD")
	local upGlow = button:CreateTexture(nil, "OVERLAY")
	upGlow:SetTexture(HIGHLIGHT)
	upGlow:SetVertexColor(1, 0.82, 0.25, 1)
	upGlow:SetBlendMode("ADD")
	upGlow:SetSize(SIZE + 2, SIZE + 2)
	upGlow:SetPoint("CENTER", button, "CENTER", 0, 0)
	upGlow:Hide()
	button.UpdateGlow = upGlow
	local uag = upGlow:CreateAnimationGroup()
	uag:SetLooping("BOUNCE")
	local ua = uag:CreateAnimation("Alpha")
	ua:SetFromAlpha(0.15)
	ua:SetToAlpha(0.8)
	ua:SetDuration(1.2)
	if ua.SetSmoothing then ua:SetSmoothing("IN_OUT") end
	button.UpdatePulse = uag
	local badge = button:CreateTexture(nil, "OVERLAY")
	badge:SetColorTexture(0.55, 0.08, 0.08, 0.95)
	badge:SetSize(14, 14)
	badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, 1)
	badge:Hide()
	button.ErrorBadge = badge
	local badgeText = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	badgeText:SetPoint("CENTER", badge, "CENTER", 0, 0)
	badgeText:SetTextColor(1, 0.92, 0.7)
	badgeText:Hide()
	button.ErrorBadgeText = badgeText
	button:SetScript("OnClick", function(self, which)
		if which == "RightButton" then
			W.HideTooltip(self)
			Maps.ShowMenu(self)
		elseif not Notice.Click(self) then
			ns.Fire("TOGGLE_FRAME")
		end
	end)
	button:SetScript("OnEnter", showTip)
	button:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	button:SetScript("OnDragStart", function(self)
		W.HideTooltip(self)
		self:SetScript("OnUpdate", ns.Safe(function() place(cursorAngle()) end))
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		ns.Set("maps.minimapButtonAngle", cursorAngle())
	end)
	Minimap:HookScript("OnSizeChanged", function()
		if button:IsShown() then place(angle()) end
	end)
	button:Hide()
	return button
end

function Maps.RefreshErrorBadge()
	if not button then return end
	local n = ns.ErrorUnread and ns.ErrorUnread() or 0
	if n <= 0 then
		local list = ns.Errors and ns.Errors() or {}
		n = #list
	end
	if n <= 0 then
		if button.ErrorBadge then button.ErrorBadge:Hide() end
		if button.ErrorBadgeText then button.ErrorBadgeText:Hide() end
		return
	end
	if button.ErrorBadgeText then
		button.ErrorBadgeText:SetText(n > 9 and "9+" or tostring(n))
		button.ErrorBadgeText:Show()
	end
	if button.ErrorBadge then button.ErrorBadge:Show() end
end

function Maps.RefreshMinimapButton()
	if ns.Get("maps.minimapButton") then
		if not build() then return end
		place(angle())
		button:Show()
		Notice.Apply()
		Maps.RefreshErrorBadge()
	elseif button then
		button:Hide()
	end
end

ns.On("SETTING_CHANGED", function(path)
	if not ns.IsLoggedIn() then return end
	if path == "maps.updatePulse" or path == "maps" or path == "" then Notice.Apply() end
	if path == "maps.minimapButton" or path == "maps.minimapButtonAngle" or path == "maps" or path == "" then
		Maps.RefreshMinimapButton()
	end
end)

local VER_PREFIX = "NolvusVer"
local RESEND = 120
local REPLY = 300
local format = string.format

local function validVersion(v)
	return type(v) == "string" and #v <= 20 and v:match("^%d+%.%d+[%.%d]*$") ~= nil
end

local function newer(a, b)
	if not (validVersion(a) and validVersion(b)) then return false end
	local pa, pb = {}, {}
	for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
	for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
	for i = 1, max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then return x > y end
	end
	return false
end

local function state()
	local db = ns.DB()
	local u = db.updateNotice
	if type(u) ~= "table" then
		u = {}
		db.updateNotice = u
	end
	return u
end

local KINDS = { addon = "addon", plugin = "plugin", module = "module", launcher = "launcher" }
local launcherList

local function cleanText(v, n)
	if type(v) ~= "string" then return nil end
	v = v:gsub("[^%w%s%._%-%+%(%)&']", "")
	if v == "" then return nil end
	return v:sub(1, n)
end

local function installedVersion(folder)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not (folder and get) then return nil end
	local ok, v = pcall(get, folder, "Version")
	if ok and type(v) == "string" and v ~= "" then return v end
	return nil
end

function Notice.Launcher()
	if launcherList ~= nil then return launcherList end
	launcherList = {}
	local Q = rawget(_G, "NolvusModuleQueue")
	local u = type(Q) == "table" and Q.updates
	local items = type(u) == "table" and u.items
	if type(items) ~= "table" then return launcherList end
	for i = 1, math.min(#items, 40) do
		local e = items[i]
		local name = type(e) == "table" and cleanText(e.n, 48)
		local new = type(e) == "table" and cleanText(e.v, 20)
		if name and new then
			local folder = cleanText(e.f, 64)
			local have = installedVersion(folder) or cleanText(e.h, 20)
			local done = have ~= nil and (have == new or (validVersion(have) and validVersion(new) and not newer(new, have)))
			if not done then
				launcherList[#launcherList + 1] = { kind = KINDS[e.k] or "addon", name = name, have = have, new = new }
			end
		end
	end
	return launcherList
end

local function launcherKey()
	local list = Notice.Launcher()
	if #list == 0 then return nil end
	local parts = {}
	for i = 1, #list do parts[i] = list[i].name .. "=" .. list[i].new end
	return table.concat(parts, ";")
end

local function launcherLine(e)
	local kind = L[e.kind]
	if e.have then
		return format(L["%s (%s): v%s to v%s"], e.name, kind, e.have, e.new)
	end
	return format(L["%s (%s): v%s"], e.name, kind, e.new)
end

function Notice.Seen()
	local u = state()
	if newer(u.seen, ns.version) then return u.seen end
	return nil
end

function Notice.Unread()
	local u = state()
	local seen = Notice.Seen()
	local lk = launcherKey()
	return (seen ~= nil and u.seenRead ~= seen) or validVersion(u.updated) or (lk ~= nil and u.launcherRead ~= lk)
end

function Notice.TipLines()
	local out = {}
	local list = Notice.Launcher()
	if #list > 0 then
		out[#out + 1] = { L["Updates waiting in the Nolvus app"], 1, 0.82, 0 }
		for i = 1, #list do out[#out + 1] = { launcherLine(list[i]), 1, 1, 1 } end
		out[#out + 1] = { L["Open the Nolvus launcher to update."], 1, 0.82, 0 }
	end
	local seen = Notice.Seen()
	local up = state().updated
	if seen and #list == 0 then
		out[#out + 1] = { format(L["Update available: v%s (you have v%s)"], seen, tostring(ns.version)), 1, 0.82, 0 }
	elseif validVersion(up) then
		out[#out + 1] = { format(L["Updated to v%s: click to see"], up), 1, 0.82, 0 }
	end
	if #out == 0 then return nil end
	return out
end

local toast
local function buildToast()
	if toast then return toast end
	toast = CreateFrame("Button", "NolvusUpdateToast", UIParent)
	toast:SetFrameStrata("MEDIUM")
	toast:SetHeight(40)
	toast:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local bg = toast:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(toast)
	bg:SetColorTexture(0, 0, 0, 0.8)
	local hl = toast:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(toast)
	hl:SetColorTexture(1, 1, 1, 0.06)
	local icon = ns.Widgets.Tex(toast, "ARTWORK", "logo")
	icon:SetSize(24, 24)
	icon:SetPoint("LEFT", toast, "LEFT", 8, 0)
	local title = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 1)
	title:SetJustifyH("LEFT")
	toast.Title = title
	local sub = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
	sub:SetJustifyH("LEFT")
	sub:SetTextColor(0.75, 0.75, 0.75)
	toast.Sub = sub
	toast:SetScript("OnClick", function(self, which)
		if which == "RightButton" then self:Hide() self.dismissed = true return end
		if button then Notice.Click(button) end
	end)
	toast:Hide()
	return toast
end

local function showToast()
	local t = buildToast()
	local list = Notice.Launcher()
	if #list > 0 then
		t.Title:SetText(L["Nolvus updates waiting"])
		local s = launcherLine(list[1])
		if #list > 1 then s = s .. format(L[" and %d more"], #list - 1) end
		t.Sub:SetText(s)
	elseif Notice.Seen() then
		t.Title:SetText(L["New Nolvus Guides available"])
		t.Sub:SetText(L["Click to see what's new."])
	else
		t.Title:SetText(L["Nolvus Guides updated"])
		t.Sub:SetText(L["Click to see what's new."])
	end
	t:SetWidth(floor(max(t.Title:GetStringWidth() or 0, t.Sub:GetStringWidth() or 0) + 52))
	t:ClearAllPoints()
	local bx = button:GetCenter()
	if bx and bx * (button:GetEffectiveScale() or 1) < (UIParent:GetWidth() * UIParent:GetEffectiveScale()) / 2 then
		t:SetPoint("LEFT", button, "RIGHT", 4, 0)
	else
		t:SetPoint("RIGHT", button, "LEFT", -4, 0)
	end
	t:Show()
end

function Notice.Apply()
	if not (button and button.UpdatePulse) then return end
	if Notice.Unread() and ns.Get("maps.updatePulse") ~= false then
		button.UpdateGlow:Show()
		if not button.UpdatePulse:IsPlaying() then button.UpdatePulse:Play() end
		if button:IsShown() and not (toast and toast.dismissed) then showToast() end
	else
		button.UpdatePulse:Stop()
		button.UpdateGlow:Hide()
		if toast then toast:Hide() toast.dismissed = nil end
	end
end

local popup
local function buildPopup()
	if popup then return popup end
	local W = ns.Widgets
	if not (W and W.Fill and W.Text and UIParent) then return nil end
	popup = CreateFrame("Frame", "NolvusUpdateNotice", UIParent)
	popup:SetFrameStrata("DIALOG")
	popup:SetClampedToScreen(true)
	popup:EnableMouse(true)
	popup:SetWidth(270)
	W.Fill(popup, "accent", "BACKGROUND", -7)
	local inner = W.Fill(popup, "panel", "BACKGROUND", -6)
	inner:ClearAllPoints()
	inner:SetPoint("TOPLEFT", popup, "TOPLEFT", 1, -1)
	inner:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -1, 1)
	local title = W.Text(popup, "body", "accent")
	title:SetPoint("TOPLEFT", popup, "TOPLEFT", 10, -9)
	title:SetText("Nolvus Guides")
	if W.IconButton then
		W.IconButton(popup, "close", 20, L["Close"], function() popup:Hide() end, 10):SetPoint("TOPRIGHT", popup, "TOPRIGHT", -3, -3)
	end
	local body = W.Text(popup, "small", "text")
	body:SetWordWrap(true)
	body:SetJustifyV("TOP")
	body:SetWidth(250)
	body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -7)
	popup.Body = body
	popup:SetScript("OnMouseUp", function(self) self:Hide() end)
	popup:Hide()
	return popup
end

local function showPopup(anchor, lines)
	local p = buildPopup()
	if not p then
		for i = 1, #lines do ns.Print(lines[i]) end
		return
	end
	p.Body:SetText(table.concat(lines, "\n\n"))
	p:SetHeight(floor((p.Body:GetStringHeight() or 30) + 42))
	p:ClearAllPoints()
	if anchor and anchor ~= UIParent and anchor.GetCenter and anchor:GetCenter() then
		local ax = anchor:GetCenter() * (anchor:GetEffectiveScale() or 1)
		local right = ax > (UIParent:GetWidth() * UIParent:GetEffectiveScale()) / 2
		if right then
			p:SetPoint("TOPRIGHT", anchor, "BOTTOMLEFT", 6, 6)
		else
			p:SetPoint("TOPLEFT", anchor, "BOTTOMRIGHT", -6, 6)
		end
	else
		p:SetPoint("TOP", UIParent, "TOP", 0, -140)
	end
	p:Show()
end

function Notice.Click(anchor)
	if not Notice.Unread() then return false end
	local u = state()
	local lines = {}
	local list = Notice.Launcher()
	local lk = launcherKey()
	if lk then
		local rows = {}
		for i = 1, #list do rows[i] = launcherLine(list[i]) end
		lines[#lines + 1] = L["Updates waiting:"] .. "\n" .. table.concat(rows, "\n")
		lines[#lines + 1] = L["Open the Nolvus launcher to update. It installs them once the game is closed."]
		u.launcherRead = lk
	end
	local seen = Notice.Seen()
	if seen then
		lines[#lines + 1] = format(L["A newer Nolvus Guides (v%s) is out. Update, then fully restart the game."], seen)
		lines[#lines + 1] = format(L["You have v%s. A /reload is not enough here: an update's new files load only after a full restart."], tostring(ns.version))
		u.seenRead = seen
	end
	if validVersion(u.updated) then
		lines[#lines + 1] = format(L["Nolvus Guides updated to v%s."], u.updated)
		lines[#lines + 1] = L["It is loaded and running: no reload or restart needed."]
		u.updated = nil
	end
	if ns.Widgets then ns.Widgets.HideTooltip(anchor) end
	showPopup(anchor, lines)
	Notice.Apply()
	return true
end

local prefixOK = false
local lastSent, lastReply = {}, {}
local queued, waitCombat = false, false
local lastGroup = "none"

local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end

local function canSend()
	if not (prefixOK and C_ChatInfo and C_ChatInfo.SendAddonMessage and validVersion(ns.version)) then return false end
	if inCombat() then return false end
	if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
	return true
end

local function groupChannel()
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid and IsInRaid() then return "RAID" end
	if IsInGroup and IsInGroup() then return "PARTY" end
	return nil
end

local function sendTo(channel, gap, last)
	local now = GetTime and GetTime() or 0
	if last[channel] and now - last[channel] < gap then return end
	last[channel] = now
	pcall(C_ChatInfo.SendAddonMessage, VER_PREFIX, "V|" .. ns.version, channel)
end

local function broadcast()
	queued = false
	if not canSend() then
		if inCombat() then waitCombat = true end
		return
	end
	if IsInGuild and IsInGuild() then sendTo("GUILD", RESEND, lastSent) end
	local ch = groupChannel()
	if ch then sendTo(ch, RESEND, lastSent) end
end

local function schedule(delay)
	if queued then return end
	queued = true
	ns.After(delay, broadcast)
end

local function isMe(sender)
	local me = UnitName and UnitName("player")
	local short = sender:match("^([^%-]+)") or sender
	return me ~= nil and short == me
end

local REPLY_CHANNELS = { GUILD = true, PARTY = true, RAID = true, INSTANCE_CHAT = true }

local function onVersionMessage(_, prefix, text, channel, sender)
	local C = ns.Compat
	if C and C.IsSecret and (C.IsSecret(prefix) or C.IsSecret(text) or C.IsSecret(channel) or C.IsSecret(sender)) then return end
	if prefix ~= VER_PREFIX or type(text) ~= "string" or type(sender) ~= "string" then return end
	local v = text:match("^V|([%d%.]+)$")
	if not (validVersion(v) and validVersion(ns.version)) or isMe(sender) then return end
	if newer(v, ns.version) then
		if tonumber(v:match("^%d+")) > tonumber(ns.version:match("^%d+")) + 1 then return end
		local u = state()
		if not newer(u.seen, v) and u.seen ~= v then
			u.seen = v
			Notice.Apply()
		end
	elseif newer(ns.version, v) and REPLY_CHANNELS[channel] and canSend() then
		sendTo(channel, REPLY, lastReply)
	end
end

ns.RegisterEvent("CHAT_MSG_ADDON", onVersionMessage)
ns.RegisterEvent("GROUP_ROSTER_UPDATE", function()
	local g = groupChannel() or "none"
	if g == lastGroup then return end
	lastGroup = g
	if g ~= "none" then schedule(5) end
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if waitCombat then
		waitCombat = false
		schedule(3)
	end
end)

ns.OnLogin(function()
	local u = state()
	local v = ns.version
	if validVersion(v) then
		if u.last == nil then
			u.last = v
		elseif u.last ~= v then
			u.updated, u.last = v, v
		end
		if u.seen ~= nil and not newer(u.seen, v) then u.seen, u.seenRead = nil, nil end
	end
	if not launcherKey() then u.launcherRead = nil end
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		local ok, r = pcall(C_ChatInfo.RegisterAddonMessagePrefix, VER_PREFIX)
		prefixOK = ok and r ~= false and not (type(r) == "number" and r > 1)
	end
	lastGroup = groupChannel() or "none"
	schedule(15)
end)

ns.OnLogin(Maps.RefreshMinimapButton)
