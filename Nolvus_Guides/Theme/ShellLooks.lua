local _, ns = ...
local Theme, W = ns.Theme, ns.Widgets
local L = ns.L
local max, min, floor, ipairs = math.max, math.min, math.floor, ipairs

local SHELL = W.SHELL
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GOLD = { 1, 0.82, 0 }

local LOOKS = {
	bag = { left = 8, top = 62, right = 8, bottom = 30, gap = 6, head = 84, search = "row" },
	citadel = { left = 14, top = 62, right = 14, bottom = 14, gap = 8, head = 84, info = 280, band = 48, search = "band" },
}

function W.ShellLook(f)
	if not f or f.psBare then return nil end
	local kit = Theme.Kit()
	return kit and kit.look and LOOKS[kit.look] or nil
end

local function ringed(parent, size, layer)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(size, size)
	r.Disc = r:CreateTexture(nil, layer or "ARTWORK", nil, 0)
	r.Disc:SetTexture(MASK)
	r.Disc:SetVertexColor(0.07, 0.055, 0.04, 1)
	r.Disc:SetPoint("TOPLEFT", r, "TOPLEFT", size * 0.08, -size * 0.08)
	r.Disc:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -size * 0.08, size * 0.08)
	r.Art = r:CreateTexture(nil, layer or "ARTWORK", nil, 1)
	r.Art:SetAllPoints(r.Disc)
	if r.CreateMaskTexture then
		local m = r:CreateMaskTexture()
		m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(r.Disc)
		r.Art:AddMaskTexture(m)
		r.Mask = m
	end
	r.Glyph = r:CreateTexture(nil, layer or "ARTWORK", nil, 2)
	r.Glyph:SetPoint("CENTER", r, "CENTER", 0, 0)
	r.Ring = r:CreateTexture(nil, layer or "ARTWORK", nil, 3)
	r.Ring:SetAllPoints(r)
	function r.Paint()
		if Theme.KitDraw and Theme.KitDraw(r.Ring, Theme.KITS.citadel, "talents-node-circle-gray") then
			r.Ring:SetVertexColor(0.8, 0.6, 0.34, 1)
		else
			r.Ring:Hide()
		end
	end
	return r
end
W.Ringed = ringed

local function brandBand(f)
	local band = rawget(f, "ChromeBand")
	if band then return band end
	band = CreateFrame("Frame", nil, f)
	band:SetFrameLevel(f:GetFrameLevel() + 6)
	band:EnableMouse(true)
	band:RegisterForDrag("LeftButton")
	band:SetScript("OnDragStart", function() if f:IsMovable() then f:StartMoving() end end)
	band:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	band.Logo = ringed(band, 38)
	band.Logo:SetPoint("LEFT", band, "LEFT", 2, 0)
	band.Logo.Glyph:SetTexture(Theme.Media("logo"))
	band.Logo.Glyph:SetSize(30, 30)
	band.Logo.Art:Hide()
	band.Name = band:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	band.Name:SetPoint("LEFT", band.Logo, "RIGHT", 10, 1)
	band.Name:SetText("Nolvus Guides")
	band.Version = band:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	band.Version:SetPoint("BOTTOMLEFT", band.Name, "BOTTOMRIGHT", 8, 1)
	band.Version:SetTextColor(0.64, 0.6, 0.54, 1)
	band.Tabs = {}
	f.ChromeBand = band
	return band
end

local function bandTab(band, i)
	local b = band.Tabs[i]
	if b then return b end
	b = CreateFrame("Button", nil, band)
	b:SetHeight(30)
	b.Label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	b.Hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.Hl:SetTexture(Theme.Media("white"))
	b.Hl:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -7)
	b.Hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 5)
	b.Hl:SetVertexColor(0.98, 0.74, 0.36, 0.12)
	b:SetScript("OnClick", function(self) if self.psOnClick then self.psOnClick() end end)
	band.Tabs[i] = b
	return b
end

function W.ShellBandTabs(f, items, active)
	f.psBandItems, f.psBandActive = items, active
	local band = rawget(f, "ChromeBand")
	if not band or not band:IsShown() then return end
	local prev
	items = items or {}
	for i, it in ipairs(items) do
		local b = bandTab(band, i)
		local on = it.key == active
		b.psOnClick = it.onClick
		b.Label:SetText(it.label or "")
		b:SetWidth(floor(b.Label:GetStringWidth() + 36))
		Theme.KitTab(b, on, b.Label)
		b.Label:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3], 1)
		b:ClearAllPoints()
		if prev then
			b:SetPoint("LEFT", prev, "RIGHT", 6, 0)
		else
			local x = 2 + 38 + 10 + band.Name:GetStringWidth() + 8 + band.Version:GetStringWidth() + 24
			b:SetPoint("LEFT", band, "LEFT", floor(x + 0.5), 0)
		end
		b:Show()
		prev = b
	end
	for i = #items + 1, #band.Tabs do band.Tabs[i]:Hide() end
end

local function moneyBar(f)
	local m = rawget(f, "ChromeMoney")
	if m then return m end
	m = CreateFrame("Frame", nil, f)
	m:SetHeight(17)
	m:SetFrameLevel(f:GetFrameLevel() + 4)
	m.Text = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	m.Text:SetPoint("RIGHT", m, "RIGHT", -8, 0)
	m.Text:SetJustifyH("RIGHT")
	function m.Update()
		if not m:IsShown() then return end
		local copper = GetMoney and GetMoney() or 0
		if GetCoinTextureString then
			m.Text:SetText(GetCoinTextureString(copper))
		elseif GetMoneyString then
			m.Text:SetText(GetMoneyString(copper))
		end
	end
	m:RegisterEvent("PLAYER_MONEY")
	m:RegisterEvent("PLAYER_ENTERING_WORLD")
	m:SetScript("OnEvent", m.Update)
	m:SetScript("OnShow", m.Update)
	f.ChromeMoney = m
	return m
end

local function mainInset(f, look)
	local main = f.Main
	local inset = rawget(f, "ChromeInset")
	if look and look.search == "row" then
		if inset == nil then
			local ok, made = pcall(CreateFrame, "Frame", nil, main, "InsetFrameTemplate")
			inset = ok and made or false
			f.ChromeInset = inset
			if inset then inset:SetAllPoints(main) end
		end
		if inset then
			inset:SetFrameLevel(main:GetFrameLevel())
			if inset.Bg then inset.Bg:Hide() end
			inset:Show()
		end
	elseif inset then
		inset:Hide()
	end
	if look and look.search == "band" then
		Theme.KitThinBox(main, "chromeBox", nil, 0.045, 0.038, 0.03, 0.72, -1)
	else
		Theme.KitHide(main, "chromeBox")
	end
end

local function infoColumn(f)
	local info = rawget(f, "Info")
	if info then return info end
	info = CreateFrame("Frame", nil, f)
	info:SetFrameLevel(f:GetFrameLevel() + 1)
	info.Art = ringed(info, 168)
	info.Art:SetPoint("TOP", info, "TOP", 0, -18)
	info.Art.Glyph:SetTexture(Theme.Media("logo"))
	info.Art.Glyph:SetSize(96, 96)
	info.Title = info:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	info.Title:SetPoint("TOPLEFT", info, "TOPLEFT", 16, -204)
	info.Title:SetPoint("RIGHT", info, "RIGHT", -16, 0)
	info.Title:SetJustifyH("LEFT")
	info.Title:SetWordWrap(true)
	info.Desc = info:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	info.Desc:SetPoint("TOPLEFT", info.Title, "BOTTOMLEFT", 0, -10)
	info.Desc:SetPoint("RIGHT", info, "RIGHT", -16, 0)
	info.Desc:SetJustifyH("LEFT")
	info.Desc:SetJustifyV("TOP")
	info.Desc:SetSpacing(3)
	info.Desc:SetWordWrap(true)
	info.Tip = info:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	info.Tip:SetPoint("TOPLEFT", info.Desc, "BOTTOMLEFT", 0, -14)
	info.Tip:SetPoint("RIGHT", info, "RIGHT", -16, 0)
	info.Tip:SetJustifyH("LEFT")
	info.Tip:SetWordWrap(true)
	info.Tip:SetSpacing(2)
	f.Info = info
	return info
end

local function crest(t)
	local side = UnitFactionGroup and UnitFactionGroup("player")
	side = (side == "Horde") and "horde" or "alliance"
	t:SetTexture(Theme.Banner(side .. "-emblem"))
	t:SetTexCoord(0, 1, 0, 1)
	t:SetVertexColor(0.8, 0.62, 0.36, 0.35)
	t:Show()
end

function W.ShellInfo(f, title, desc, tip)
	local info = rawget(f, "Info")
	if not info or not info:IsShown() then return end
	info.Title:SetText(title or "")
	info.Title:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)
	info.Desc:SetText(desc or "")
	info.Desc:SetTextColor(0.95, 0.93, 0.89, 1)
	if tip and tip ~= "" then
		info.Tip:SetText("|cffffd100" .. L["Tip:"] .. "|r |cfffff0a0" .. tip .. "|r")
		info.Tip:Show()
	else
		info.Tip:SetText("")
		info.Tip:Hide()
	end
end

function W.ShellPageIcon(f, icon)
	f.psPageIcon = icon
	local ring = rawget(f, "PageIcon")
	local look = W.ShellLook(f)
	if not (look and icon) then
		if ring then ring:Hide() end
		return
	end
	if not ring then
		ring = ringed(f.Header, 44)
		ring.Art:Hide()
		f.PageIcon = ring
	end
	ring.Paint()
	if look.search == "row" then ring.Ring:SetVertexColor(0.78, 0.78, 0.78, 1) end
	ring.Glyph:SetTexture(Theme.Media(Theme.Icon(icon)))
	ring.Glyph:SetSize(20, 20)
	ring.Glyph:SetVertexColor(0.98, 0.78, 0.4, 1)
	ring:ClearAllPoints()
	ring:SetPoint("TOPLEFT", f.Header, "TOPLEFT", SHELL.pad - 6, -14)
	ring:Show()
end

local function setBrand(f, shown)
	for _, key in ipairs({ "Emblem", "Wordmark", "Tagline" }) do
		local o = rawget(f, key)
		if o then o:SetShown(shown) end
	end
	local e = rawget(f, "Emblem")
	if e then
		if e.Hot then e.Hot:SetShown(shown) end
		if e.Glow then e.Glow:SetShown(shown) end
	end
end

function W.ShellChrome(f)
	if not f or not f.Sidebar then return end
	local look = W.ShellLook(f)
	local side, main = f.Sidebar, f.Main
	local sb = f.psSidebar or SHELL.sidebar
	local wd = f:GetWidth()
	f.psNavTop0 = f.psNavTop0 or f.psNavTop
	side:ClearAllPoints()
	main:ClearAllPoints()
	local band, money, info = rawget(f, "ChromeBand"), rawget(f, "ChromeMoney"), rawget(f, "Info")
	f.psChrome = look and true or nil
	if not look then
		side:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
		side:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
		side:SetWidth(sb)
		side:Show()
		main:SetPoint("TOPLEFT", side, "TOPRIGHT", 0, 0)
		main:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
		f.psRail, f.psChromeV, f.psHeadH, f.psInfoOn = 0, nil, nil, nil
		if band then band:Hide() end
		if money then money:Hide() end
		if info then info:Hide() end
		mainInset(f, nil)
		setBrand(f, true)
		if rawget(f, "SideRule") then f.SideRule:Show() end
		if f.HeadRule then f.HeadRule:Show() end
		if f.Band then f.Band:SetAlpha(1) end
		f.psNavTop = f.psNavTop0
		f.Header:SetHeight(SHELL.header)
		W.Color(f.Title, "text")
		if rawget(f, "PageIcon") then f.PageIcon:Hide() end
	else
		local wide = f.psWide and true or false
		local l, t, r, b, gap = look.left, look.top, look.right, look.bottom, look.gap
		if look.info and f.psInfoWanted and f.psLookKey ~= Theme.SkinKey() then
			local need = l + r + sb + gap * 2 + look.info + 600
			local room = UIParent and UIParent.GetWidth and floor((UIParent:GetWidth() or need) - 40) or need
			if wd < need and room > wd then
				wd = min(need, room)
				f:SetWidth(wd)
			end
		end
		local infoW = 0
		if look.info and f.psInfoWanted and not wide and wd - l - r - sb - gap - look.info - gap >= 520 then infoW = look.info end
		f.psInfoOn = infoW > 0 or nil
		if wide then
			side:Hide()
			main:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
		else
			side:Show()
			side:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
			side:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", l, b)
			side:SetWidth(sb)
			main:SetPoint("TOPLEFT", side, "TOPRIGHT", gap, 0)
		end
		main:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(r + (infoW > 0 and infoW + gap or 0)), b)
		local mainW = wd - l - r - (wide and 0 or sb + gap) - (infoW > 0 and infoW + gap or 0)
		f.psRail = wd - sb - 2 - mainW
		f.psChromeV = t + b
		f.psHeadH = f.psInfoWanted and look.head or nil
		f.Header:SetHeight(f.psHeadH or SHELL.header)
		mainInset(f, look)
		setBrand(f, false)
		if rawget(f, "SideRule") then f.SideRule:Hide() end
		if f.HeadRule then f.HeadRule:Hide() end
		if f.Band then f.Band:SetAlpha(0) end
		f.psNavTop = 10
		W.Color(f.Title, "title")
		if look.band then
			band = brandBand(f)
			band:ClearAllPoints()
			band:SetPoint("TOPLEFT", f, "TOPLEFT", l, -8)
			band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(r + 34), -8)
			band:SetHeight(look.band)
			band.Logo.Paint()
			band.Version:SetText("v" .. tostring(ns.version or ""))
			band:Show()
			W.ShellBandTabs(f, f.psBandItems, f.psBandActive)
		elseif band then
			band:Hide()
		end
		if look.search == "row" then
			money = moneyBar(f)
			money:ClearAllPoints()
			money:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", l, 8)
			money:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(r + 22), 8)
			Theme.KitThree(money, "coinbox", Theme.Kit(), { "common-coinbox-left", "_common-coinbox-center", "common-coinbox-right" }, money, 8, nil, "BACKGROUND", 0)
			money:Show()
			money.Update()
		elseif money then
			money:Hide()
		end
		if infoW > 0 then
			info = infoColumn(f)
			info:ClearAllPoints()
			info:SetPoint("TOPRIGHT", f, "TOPRIGHT", -r, -t)
			info:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, b)
			info:SetWidth(infoW)
			Theme.KitThinBox(info, "chromeBox", nil, 0.045, 0.038, 0.03, 0.72, -1)
			info.Art.Paint()
			crest(info.Art.Art)
			info:Show()
		elseif info then
			info:Hide()
		end
	end
	local sf = rawget(f, "NavScroll")
	if sf then
		sf:ClearAllPoints()
		sf:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -f.psNavTop)
		sf:SetPoint("BOTTOMRIGHT", f.Dock, "TOPRIGHT", 0, 0)
	end
	W.ShellPageIcon(f, f.psPageIcon)
	local key = look and Theme.SkinKey() or "none"
	if f.psLookKey ~= key then
		f.psLookKey = key
		if f.psDockItems and W.ShellDock then W.ShellDock(f, f.psDockItems, f.psDockActive) end
	end
end

function W.ShellChromeSearch(f, search, tools)
	local look = W.ShellLook(f)
	if not look then return false end
	if search then
		search:ClearAllPoints()
		if look.search == "band" then
			local band = rawget(f, "ChromeBand") or f
			search:SetParent(band)
			search:SetFrameLevel(band:GetFrameLevel() + 3)
			search:SetHeight(26)
			search:SetWidth(f.psInfoOn and (look.info - 4) or 240)
			search:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(look.right + 36), -19)
		else
			search:SetParent(f)
			search:SetFrameLevel(f:GetFrameLevel() + 8)
			search:SetHeight(24)
			search:SetWidth(max(120, min(330, f:GetWidth() - 62 - 140)))
			search:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -32)
		end
	end
	if tools then
		tools:ClearAllPoints()
		tools:SetPoint("TOPRIGHT", f.Header, "TOPRIGHT", -SHELL.pad, -14)
		tools:Show()
	end
	return true
end
