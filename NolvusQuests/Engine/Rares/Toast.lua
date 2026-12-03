











































local ADDON, ns = (...), NolvusQuests
local Rares, Theme, W, Anim = ns.Rares, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local floor, max, min, ceil, format, concat = math.floor, math.max, math.min, math.ceil, string.format, table.concat

local T = {}
Rares.Toast = T



local WIDTH, MAX_W, BAND_H, ROW_H = 368, 520, 56, 48
local PAD = 16
local RING = 32
local GLYPH, FOUNDER_CREST = 16, 40
local TEXT_X = PAD + RING + 12
local DOT = "  \194\183  "
local DEFAULT = { "TOP", 0, -132 }

local f, current

local place

local function waypoint()
	local a = current
	if not a then return end

	local live = a.vignette and Rares.Detect and Rares.Detect.VignetteWhere and Rares.Detect.VignetteWhere(a.vignette)
	local map, x, y, fr = a.map, a.x, a.y, a.f
	if live then map, x, y, fr = live.map, live.x, live.y, nil end
	if not (map and x and y) then return end
	local N = ns.Nav
	if N and N.SetTarget then N.SetTarget(map, x, y, a.name, fr) end
	T.Hide()
end

local function showRare()
	local a = current
	if not a then return end
	Rares.Show(a.kind, a.id)
	T.Hide()
end

local function lockdown()
	return InCombatLockdown and InCombatLockdown() and true or false
end






function T.TargetMacro(a)
	local B = ns.QoL and ns.QoL.Buttons
	if type(a) ~= "table" or a.kind == "treasure" or a.unnamed or (a.source == "sample" and not a.id) then return nil end
	if a.kind == "founder" then return B and B.FounderMacro and B.FounderMacro(a.name) or nil end
	if not (B and B.RareCardMacro) then return nil end
	return B.RareCardMacro(a.name)
end



local function disarm()
	local s = T.secure
	if not s or lockdown() then return end
	s:Hide()
	s:ClearAllPoints()
end




local function paintTarget(shown, armed)
	local b = f.Target
	b:SetShown(shown)
	b:SetEnabled(armed)
	b:SetAlpha(armed and 1 or 0.5)
	if armed or not shown then
		b.psTip, b.psTipLines = nil, nil
		return
	end
	local B = ns.QoL and ns.QoL.Buttons
	local key = B and B.BindingKey and B.BindingKey("CLICK NolvusQuestsRareButton:LeftButton")
	key = key and B.KeyText(key)
	local r, g, bl = Theme.Color("textDim")
	b.psTip = b.Label:GetText()
	b.psTipLines = { { key and format(L["The card can't target during a fight. Use the rare button or its key (%s)."], key)
		or L["The card can't target during a fight. Use the rare button."], r, g, bl } }
end



local function arm()
	local text = current and T.TargetMacro(current)
	if not text then
		disarm()
		paintTarget(false, false)
		return
	end
	if lockdown() then
		paintTarget(true, false)
		return
	end
	local s = T.secure
	s:SetAttribute("useOnKeyDown", false)
	s:SetAttribute("type", "macro")
	s:SetAttribute("macrotext", text)
	s:ClearAllPoints()
	s:SetAllPoints(f.Target)
	s:SetFrameStrata(f:GetFrameStrata())
	s:SetFrameLevel(f.Target:GetFrameLevel() + 2)
	s:Show()
	paintTarget(true, true)
end

local function buildSecure()
	local s = CreateFrame("Button", "NolvusQuestsRareCardTarget", UIParent, "SecureActionButtonTemplate")







	s:RegisterForClicks("LeftButtonUp", "LeftButtonDown", "RightButtonUp", "RightButtonDown")

	s:SetScript("OnEnter", function()
		f.Target:LockHighlight()
		local h = f.Target:GetScript("OnEnter")
		if h then h(f.Target) end
	end)
	s:SetScript("OnLeave", function()
		f.Target:UnlockHighlight()
		local h = f.Target:GetScript("OnLeave")
		if h then h(f.Target) end
	end)
	T.secure = s

	if not lockdown() then s:Hide() end
end


function T.Facts(a)
	if a.kind == "founder" then
		return a.zone and (a.name .. DOT .. a.zone) or a.name
	end
	local parts = {}
	local lv = Rares.LevelText(a.level, a.levelMax)
	local kind = Rares.KindText(a.kind, a.elite)
	parts[1] = lv and (format(L["Level %s"], lv) .. " " .. kind) or kind
	if a.zone then parts[#parts + 1] = a.zone end
	return concat(parts, DOT)
end



local function capital(s)
	return (s:gsub("^%l", string.upper))
end

function T.Distance(a)
	if a.kind == "founder" then
		if a.enemy then return L["Other faction: wave from a safe distance"] end
		return a.button and L["Say hi with the rare button"] or L["Go say hi"]
	end
	if a.yards then return Rares.YardsText(a.yards) end
	if a.inSight then return capital(L["in sight"]) end
	if a.spawnYards then return capital(format(L["known spawn %s"], Rares.YardsText(a.spawnYards))) end
	return nil
end

local fill



local function looks() return ns.UI and ns.UI.Toasts end





local function newCard(parent, name, sandbox)
	local c = CreateFrame("Frame", name, parent)
	c:SetSize(WIDTH, BAND_H + ROW_H)
	c:EnableMouse(true)
	c.psSandbox = sandbox or nil

	c.psLight = true
	Theme.Skin(c, "window")


	local head = CreateFrame("Frame", nil, c)
	head:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", c, "TOPRIGHT", -1, -1)
	head:SetHeight(BAND_H)
	c.Head = head
	c.Night, c.Haze, c.Band = W.Night(head, { height = BAND_H, sub = -6 })
	c.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, BAND_H))
	c.BandRule = W.Divider(c)
	c.BandRule:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -(BAND_H + 1))
	c.BandRule:SetPoint("TOPRIGHT", c, "TOPRIGHT", -1, -(BAND_H + 1))


	c.Ring = W.Tex(head, "ARTWORK", "qol-ring", "rare")
	c.Ring:SetSize(RING, RING)
	c.Ring:SetPoint("LEFT", head, "LEFT", PAD - 1, 0)
	c.Glyph = W.Tex(head, "OVERLAY", "qol-target", "rare")
	c.Glyph:SetSize(GLYPH, GLYPH)
	c.Glyph:SetPoint("CENTER", c.Ring, "CENTER", 0, 0)

	c.Name = W.Text(head, "title", "title")
	c.Name:SetPoint("BOTTOMLEFT", c.Ring, "RIGHT", 12, 1)
	c.Name:SetPoint("RIGHT", head, "RIGHT", -40, 0)
	c.Name:SetJustifyH("LEFT")
	c.Name:SetWordWrap(false)
	c.Facts = W.Text(head, "small", "textDim")
	c.Facts:SetPoint("TOPLEFT", c.Ring, "RIGHT", 12, -3)
	c.Facts:SetPoint("RIGHT", head, "RIGHT", -PAD, 0)
	c.Facts:SetJustifyH("LEFT")
	c.Facts:SetWordWrap(false)
	for _, fs in ipairs({ c.Name, c.Facts }) do
		W.Painter(fs, function(t)
			local r, g, b = Theme.Color("shade")
			t:SetShadowOffset(0, -1)
			t:SetShadowColor(r, g, b, 0.85)
		end)
	end

	local noop = function() end
	c.Close = W.IconButton(head, "close", 22, L["Dismiss"], sandbox and noop or function() T.Hide() end, 12)
	c.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -8, -8)




	W.Painter(head, function()
		local kit = Theme.Kit()
		c.Close:SetSize(kit and Theme.Metric("guideIconBtnW", 24) or 22, kit and Theme.Metric("guideIconBtnH", 24) or 22)
		local g = kit and Theme.Metric("guideIcon", 14) or 12
		c.Close.Icon:SetSize(g, g)
		Theme.KitIconButton(c.Close)
	end)


	local rowY = BAND_H + 1 + ROW_H / 2
	c.Dart = W.Tex(c, "ARTWORK", "dart-gold")
	c.Dart:SetSize(14, 14)
	c.Dart:SetPoint("LEFT", c, "TOPLEFT", PAD, -rowY)
	c.Distance = W.Text(c, "heading", "text")
	c.Distance:SetPoint("LEFT", c.Dart, "RIGHT", 8, 0)
	c.Distance:SetWordWrap(false)

	c.Waypoint = W.Button(c, L["Set waypoint"], sandbox and noop or waypoint, { primary = true, height = 28, icon = "icon-goto" })
	c.Waypoint:SetPoint("RIGHT", c, "TOPRIGHT", -PAD, -rowY)
	c.Open = W.Button(c, L["Show rare"], sandbox and noop or showRare, { height = 28, icon = "search" })



	c.Target = W.Button(c, L["Target"], sandbox and noop or function()
		if lockdown() then return end
		arm()
		ns.Print(L["Click Target again to target the rare, or use the rare button."])
	end, { height = 28, icon = "qol-target" })

	c.Timer = W.ProgressLine(c, 2)
	c.Timer:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 1, 1)
	c.Timer:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)

	if W.Rim then W.Rim(c, { height = BAND_H }) end
	local TS = looks()
	if TS then
		TS.Attach("rare", c, { titles = { c.Name }, bodies = { c.Facts, c.Distance }, sandbox = sandbox, hide = function() T.Hide() end,
			relayout = function(self) if self.psAlert then fill(self, self.psAlert) end end })
	end
	return c
end


function fill(c, a)
	c.psAlert = a
	local founder = a.kind == "founder"


	if founder then
		c.Glyph:SetTexture(Theme.Media("founder-emblem"))
		c.Glyph:SetSize(FOUNDER_CREST, FOUNDER_CREST)
		W.Uncolor(c.Glyph)
		c.Glyph:SetVertexColor(1, 1, 1, 1)
	else
		c.Glyph:SetTexture(Theme.Media(a.kind == "treasure" and "icon-treasure" or "qol-target"))
		c.Glyph:SetSize(GLYPH, GLYPH)
		W.Color(c.Glyph, Rares.ColorName(a.kind))
	end
	c.Ring:SetShown(not founder)
	W.Color(c.Ring, Rares.ColorName(a.kind))
	c.Name:SetText(founder and L["The Nolvus founder is nearby!"] or a.name or "")
	c.Facts:SetText(T.Facts(a))
	local dist = T.Distance(a)
	c.Distance:SetText(dist or "")
	c.Distance:SetShown(dist ~= nil)
	c.Dart:SetShown(dist ~= nil)
	c.Waypoint:SetShown(a.map ~= nil and a.x ~= nil)

	W.SetButtonText(c.Open, a.kind == "treasure" and L["Show treasure"] or L["Show rare"])
	c.Open:SetShown(a.id ~= nil)
	c.Target:SetShown(T.TargetMacro(a) ~= nil)
	W.SetButtonText(c.Target, founder and L["Wave"] or L["Target"])

	local buttons, last = 0, nil
	for _, b in ipairs({ c.Waypoint, c.Open, c.Target }) do
		if b:IsShown() then
			b:ClearAllPoints()
			if last then
				b:SetPoint("RIGHT", last, "LEFT", -8, 0)
				buttons = buttons + 8
			else
				b:SetPoint("RIGHT", c, "TOPRIGHT", -PAD, -(BAND_H + 1 + ROW_H / 2))
			end
			buttons = buttons + b:GetWidth()
			last = b
		end
	end
	local distW = dist and (14 + 8 + ceil(W.TextWidth(c.Distance)) + 16) or 0
	local need = max(WIDTH,
		TEXT_X + ceil(W.TextWidth(c.Name)) + 40,
		TEXT_X + ceil(W.TextWidth(c.Facts)) + PAD,
		PAD + distW + buttons + PAD)
	local width = min(MAX_W, need)
	c:SetWidth(width)
	if W.LayoutRim then W.LayoutRim(c) end
	c.Distance:SetWidth(max(1, width - PAD * 2 - 22 - buttons - 16))
	c.Band:SetTexCoord(Theme.BandCoords(width - 2, BAND_H))
	W.SetProgress(c.Timer, c.psTotal and c.psLeft and max(0, c.psLeft) / c.psTotal or 1, width - 2)
end



function T.NewCard(parent) return newCard(parent, nil, true) end
function T.FillCard(c, a) fill(c, a) end

local function build()
	f = newCard(ns.UIParent, "NolvusQuestsRareToast")
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	buildSecure()




	ns.DragWindow(f, f, {
		locked = function()
			local TS = looks()
			return TS and TS.Stacked("rare") and true or false
		end,
		onStop = function(self)
			local p = Rares.Get("toastPoint")
			local point = type(p) == "table" and type(p[1]) == "string" and p[1] or DEFAULT[1]
			local x, y = ns.PointOffsets(self, point)
			ns.Set("rares.toastPoint", { point, floor(x + 0.5), floor(y + 0.5) })
		end,
	})
	f:SetScript("OnUpdate", ns.Safe(function(self, elapsed)
		if self:IsMouseOver() then return end
		self.psLeft = (self.psLeft or 0) - elapsed
		local total = self.psTotal or 1
		W.SetProgress(self.Timer, max(0, self.psLeft) / total, self:GetWidth() - 2)
		if self.psLeft <= 0 then T.Hide() end
	end))
	f:Hide()
	T.frame = f
end



local function ownPlace()
	local p = Rares.Get("toastPoint")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = DEFAULT end
	Anim.Anchor(f, p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0)
end

function place()
	local TS = looks()
	if TS and TS.Place("rare", f, ownPlace) then return end
	ownPlace()
end

function T.Show(a)
	if type(a) ~= "table" then return end
	if not f then build() end
	current = a

	local secs = tonumber(Rares.Get("toastSeconds")) or 20
	f.psTotal, f.psLeft = secs, secs
	fill(f, a)
	local wasShown = f:IsShown()
	place()
	f:Show()
	arm()
	if not wasShown then


		local TS = looks()
		if TS then
			TS.Enter("rare", f, 18, Anim.SLOW * 1.5)
		else
			Anim.To(f, "alpha", 0, 1, Anim.SLOW, "out")
			Anim.To(f, "offset", 18, 0, Anim.SLOW * 1.5, "out")
		end
	end
end

function T.Hide()
	current = nil
	disarm()
	if f then f:Hide() end
end




ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
	if not (f and current) then return end
	disarm()
	paintTarget(T.TargetMacro(current) ~= nil, false)
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	if f and current and f:IsShown() then arm() else disarm() end
end)

function T.Current() return current end




ns.On("RARE_NAMED", function(key, name)
	if not (f and current and current.unnamed and f:IsShown()) or current.key ~= key then return end
	current.name, current.unnamed = name, nil
	local left = f.psLeft
	T.Show(current)


	f.psLeft = left
	W.SetProgress(f.Timer, max(0, left) / (f.psTotal or 1), f:GetWidth() - 2)
end)



ns.On("RARE_SPOTTED", function(a)
	if not ns.Hidden() then T.Show(a) end
end)



ns.On("NOLVUSQUESTS_HIDDEN", function(hidden)
	if hidden and f and f:IsShown() then T.Hide() end
end)


ns.On("SETTING_CHANGED", function(path)
	if (path == "rares.toastPoint" or path == "rares" or path == "") and f and f:IsShown() then place() end
end)
