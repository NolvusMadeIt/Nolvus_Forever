-- Nolvus Guides: minimap button. Left-click shows/hides the main window (the 2.1.2 guide picker),
-- right-click opens settings, drag moves it around the minimap edge.
local _, NG = ...

local btn

-- What the Nolvus app hands over in Core\LevelingGuides.lua (NolvusModuleQueue, read at login or
-- /reload): the waiting updates, the credits and the license. A missing, empty or malformed entry
-- reads as nothing; text is cleaned and capped before it is shown.
local KIND = { addon = "addon", plugin = "plugin", module = "module", launcher = "launcher" }
local function queue()
	local Q = rawget(_G, "NolvusModuleQueue")
	return type(Q) == "table" and Q or nil
end
local function clean(v, n)
	if type(v) ~= "string" then return nil end
	v = v:gsub("[^%w%s%._%-%+%(%)&']", ""):match("^%s*(.-)%s*$")
	if v == "" then return nil end
	return v:sub(1, n)
end
local function nums(v)
	local t = {}
	for n in tostring(v):gmatch("%d+") do t[#t + 1] = tonumber(n) end
	return t
end
-- a is a later version than b
local function newer(a, b)
	local x, y = nums(a), nums(b)
	if #x == 0 or #y == 0 then return a ~= b end
	for i = 1, math.max(#x, #y) do
		local p, q = x[i] or 0, y[i] or 0
		if p ~= q then return p > q end
	end
	return false
end
local function installedVersion(folder)
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	if not (folder and get) then return nil end
	local ok, v = pcall(get, folder, "Version")
	return ok and clean(v, 20) or nil
end

-- The updates still waiting: anything already at (or past) the new version on this PC is left out.
function NG:LauncherUpdates()
	if self.psLauncherUpdates then return self.psLauncherUpdates end
	local out = {}
	local Q = queue()
	local u = Q and Q.updates
	local items = type(u) == "table" and u.items
	if type(items) == "table" then
		for i = 1, math.min(#items, 40) do
			local e = items[i]
			local name, new = type(e) == "table" and clean(e.n, 48), type(e) == "table" and clean(e.v, 20)
			if name and new then
				local have = installedVersion(clean(e.f, 64)) or clean(e.h, 20)
				if not have or newer(new, have) then
					out[#out + 1] = { kind = KIND[e.k] or "addon", name = name, have = have, new = new }
				end
			end
		end
	end
	self.psLauncherUpdates = out
	return out
end

-- The credits the app passes on (testers and top contributors), cleaned names only.
function NG:LauncherCredits()
	local Q = queue()
	local c = Q and Q.credits
	local out = { contributors = {}, top = {} }
	if type(c) ~= "table" then return out end
	for key, max in pairs({ contributors = 300, top = 5 }) do
		local list = type(c[key]) == "table" and c[key] or {}
		for i = 1, math.min(#list, max) do
			local n = clean(list[i], 48)
			if n then out[key][#out[key] + 1] = n end
		end
	end
	return out
end

-- The license the app wrote for this PC ({ p = payload, s = signature }), or nil.
function NG:LauncherLicense()
	local Q = queue()
	local l = Q and Q.license
	if type(l) ~= "table" or type(l.p) ~= "string" or type(l.s) ~= "string" then return nil end
	return l
end

local function updatesKey()
	local list = NG:LauncherUpdates()
	if #list == 0 then return nil end
	local parts = {}
	for i, e in ipairs(list) do parts[i] = e.name .. "=" .. e.new end
	return table.concat(parts, ";")
end

-- The pulse on the icon: on while updates wait that the player has not looked at yet (hovering the
-- button marks them read); a steady glow instead of a pulse with Reduce motion on.
local function refreshPulse()
	if not (btn and btn.Glow) then return end
	local key = updatesKey()
	local on = key ~= nil and NG.db.launcherSeen ~= key
	local still = NG:Get("ui.reduceMotion")
	btn.Glow:SetShown(on)
	if on and not still then
		if not btn.Pulse:IsPlaying() then btn.Pulse:Play() end
	else
		btn.Pulse:Stop()
		btn.Glow:SetAlpha(0.8)
	end
end

local function updateLines(tt)
	local list = NG:LauncherUpdates()
	if #list == 0 then return end
	local addon, launcher = false, false
	tt:AddLine(" ")
	tt:AddLine("Updates waiting in the Nolvus app", 1, 0.82, 0)
	for _, e in ipairs(list) do
		if e.kind == "launcher" then launcher = true else addon = true end
		local what = e.kind == "launcher" and "launcher" or e.kind
		tt:AddLine(e.have and string.format("%s (%s): v%s to v%s", e.name, what, e.have, e.new)
			or string.format("%s (%s): v%s", e.name, what, e.new), 1, 1, 1)
	end
	if addon then
		tt:AddLine("Addon: installs by itself after you close WoW when Auto-update is on in the Nolvus app; otherwise click Update there.", 0.8, 0.8, 0.8, true)
	end
	if launcher then
		tt:AddLine("Launcher: does not update by itself; update it from the Nolvus app.", 0.8, 0.8, 0.8, true)
	end
end

local function place()
	local angle = math.rad(NG.db.minimapAngle or 215)
	local r = (Minimap:GetWidth() / 2) + 5
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function dragUpdate()
	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local s = Minimap:GetEffectiveScale()
	cx, cy = cx / s, cy / s
	NG.db.minimapAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
	place()
end

function NG:RefreshMinimapButton()
	if not btn then return end
	btn:SetShown(self:Get("minimapButton"))
end

NG:AddModule("MinimapButton", function()
	btn = CreateFrame("Button", "NolvusGuidesMinimapButton", Minimap)
	btn:SetSize(31, 31)
	btn:SetFrameStrata("MEDIUM")
	btn:SetFrameLevel(8)
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:RegisterForDrag("LeftButton")
	btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local disc = btn:CreateTexture(nil, "BACKGROUND")
	disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	disc:SetSize(20, 20)
	disc:SetPoint("TOPLEFT", 7, -5)
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
	icon:SetSize(17, 17)
	icon:SetPoint("TOPLEFT", 7, -6)
	icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	btn.icon = icon
	-- game art: the minimap zoom-button light, tinted gold, pulsing while updates wait
	local glow = btn:CreateTexture(nil, "OVERLAY", nil, 7)
	glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	glow:SetBlendMode("ADD")
	glow:SetVertexColor(1, 0.82, 0)
	glow:SetAllPoints(btn)
	glow:Hide()
	local pulse = glow:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local fade = pulse:CreateAnimation("Alpha")
	fade:SetFromAlpha(0.15)
	fade:SetToAlpha(1)
	fade:SetDuration(0.8)
	btn.Glow, btn.Pulse = glow, pulse
	local ring = btn:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT")

	btn:SetScript("OnClick", function(_, button)
		if button == "RightButton" then NG:OpenSettings()
		else
			if NG:Get("standby") then NG:Set("standby", false) end
			if NG.OpenMainWindow then NG:OpenMainWindow() end
		end
	end)
	btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", dragUpdate) end)
	btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	btn:SetScript("OnMouseDown", function() icon:SetPoint("TOPLEFT", 8, -7) end)
	btn:SetScript("OnMouseUp", function() icon:SetPoint("TOPLEFT", 7, -6) end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Nolvus Guides")
		GameTooltip:AddLine("Left-click: show or hide the main window", 1, 1, 1)
		GameTooltip:AddLine("Right-click: settings", 1, 1, 1)
		GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
		updateLines(GameTooltip)
		GameTooltip:Show()
		local key = updatesKey()
		if key and NG.db.launcherSeen ~= key then
			NG.db.launcherSeen = key
			refreshPulse()
		end
	end)
	btn:SetScript("OnLeave", GameTooltip_Hide)

	place()
	NG:RefreshMinimapButton()
	refreshPulse()
	NG:Watch({ "minimapButton" }, function() NG:RefreshMinimapButton() end)
end)
