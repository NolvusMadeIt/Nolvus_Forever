-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local _, NG = ...
local ns = NG.Legacy
local Theme, W = ns.Theme, ns.Widgets
local L = ns.L
local max, min, floor, ipairs = math.max, math.min, math.floor, ipairs

local SHELL = W.SHELL
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GOLD = { 1, 0.82, 0 }

-- The settings window's layout in every skin: the page header (round icon, gold title, one line of
-- white text, gold-edged tabs), the list on the left and the Info Panel on the right (the live
-- preview, then the hovered option's name, text and tip). The skins keep their own window art.
local LOOKS = {
	bag = { left = 8, top = 62, right = 8, bottom = 30, gap = 6, head = 72, info = 270, search = "row" },
	-- The window: the boxes 14 px from the window's edge (EDGE),
	-- 8 px apart (GAP), the right-hand column 280 wide (RIGHT_W); the band above them holds the name
	citadel = { left = Theme.SHEET.EDGE, top = 62, right = Theme.SHEET.EDGE, bottom = Theme.SHEET.EDGE,
		gap = Theme.SHEET.GAP, head = 60, info = Theme.SHEET.RIGHT_W, band = 48, search = "band" },
	flat = { left = 8, top = 8, right = 8, bottom = 8, gap = 8, head = 72, info = 280, search = "head", brand = true },
	-- a game-art window with its own title along the top (WoW Forever)
	flatKit = { left = 8, top = 34, right = 8, bottom = 8, gap = 8, head = 72, info = 280, search = "head", brand = true },
}
local INFO_PAD, INFO_PIC = 14, 72

function W.ShellLook(f)
	if not f or f.psBare then return nil end
	local kit = Theme.Kit()
	local look = kit and kit.look and LOOKS[kit.look] or nil
	if not look and f.psInfoWanted then look = kit and LOOKS.flatKit or LOOKS.flat end
	return look
end

-- light text on the window (most skins) or dark text on parchment (Forever Classic)
function W.DarkInk()
	local r, g, b = Theme.Color("text")
	return (r + g + b) < 1.2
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
	band:SetScript("OnDragStart", function() if rawget(f, "psDragStart") then return f.psDragStart() end if f:IsMovable() then f:StartMoving() end end)
	band:SetScript("OnDragStop", function() if rawget(f, "psDragStop") then return f.psDragStop() end f:StopMovingOrSizing() end)
	band.Logo = ringed(band, 38)
	band.Logo:SetPoint("LEFT", band, "LEFT", 2, 0)
	band.Logo.Glyph:SetTexture(Theme.Media("logo"))
	band.Logo.Glyph:SetSize(30, 30)
	band.Logo.Art:Hide()
	band.Name = band:CreateFontString(nil, "OVERLAY", "NolvusFlare_TitleHuge")
	band.Name:SetPoint("LEFT", band.Logo, "RIGHT", 10, 1)
	-- the window's name in Friz Quadrata 22, the game's yellow, as the header
	Theme.Font(band.Name, "hero")
	band.Name:SetTextColor(1, 0.82, 0, 1)
	band.Name:SetText("Nolvus Guides")
	band.Version = band:CreateFontString(nil, "OVERLAY", "NolvusFlare_GreySmall")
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
	b.Label = b:CreateFontString(nil, "OVERLAY", "NolvusFlare_Gold")
	b.Hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.Hl:SetTexture(Theme.Media("white"))
	b.Hl:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -7)
	b.Hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 5)
	b.Hl:SetVertexColor(0.98, 0.74, 0.36, 0.12)
	b:SetScript("OnClick", function(self) if self.psOnClick then self.psOnClick() end end)
	band.Tabs[i] = b
	return b
end

-- The category buttons along the band, spaced from the shared style sheet (Theme.SHEET: tab padding,
-- its smallest padding, the gap): the same gaps however wide the window is. When the window is too
-- narrow for them, the padding shrinks first, then the name and version give way to the buttons.
local FS = Theme.SHEET
function W.ShellBandTabs(f, items, active)
	f.psBandItems, f.psBandActive = items, active
	local band = rawget(f, "ChromeBand")
	if not band or not band:IsShown() then return end
	items = items or {}
	local n, text = #items, 0
	for i, it in ipairs(items) do
		local b = bandTab(band, i)
		b.Label:SetText(it.label or "")
		text = text + b.Label:GetStringWidth()
	end
	local logo = 2 + 38 + 10
	band.Name:Show()
	band.Version:Show()
	local x = logo + band.Name:GetStringWidth() + 8 + band.Version:GetStringWidth() + 24
	-- the room up to the search box at the band's right
	local right = band:GetWidth() or 0
	local search = rawget(f, "Search")
	if search and search:IsShown() and search:GetParent() == band then right = right - (search:GetWidth() or 0) - 2 - FS.TAB_PAD_MIN end
	local gaps = math.max(0, n - 1) * FS.TAB_GAP
	local pad = FS.TAB_PAD
	if right > 0 and n > 0 then
		local need = function(at, p) return at + text + n * p + gaps end
		if need(x, pad) > right then pad = math.max(FS.TAB_PAD_MIN, floor((right - x - text - gaps) / n)) end
		if need(x, pad) > right then
			band.Name:Hide()
			band.Version:Hide()
			x = logo + FS.TAB_PAD_MIN
			pad = math.max(FS.TAB_PAD_MIN, math.min(FS.TAB_PAD, floor((right - x - text - gaps) / n)))
		end
	end
	local prev
	for i, it in ipairs(items) do
		local b = band.Tabs[i]
		local on = it.key == active
		b.psOnClick = it.onClick
		b:SetWidth(floor(b.Label:GetStringWidth() + pad + 0.5))
		Theme.KitTab(b, on, b.Label)
		b.Label:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3], 1)
		b:ClearAllPoints()
		if prev then
			b:SetPoint("LEFT", prev, "RIGHT", FS.TAB_GAP, 0)
		else
			b:SetPoint("LEFT", band, "LEFT", floor(x + 0.5), 0)
		end
		b:Show()
		prev = b
	end
	for i = n + 1, #band.Tabs do band.Tabs[i]:Hide() end
end

local function moneyBar(f)
	local m = rawget(f, "ChromeMoney")
	if m then return m end
	m = CreateFrame("Frame", nil, f)
	m:SetHeight(17)
	m:SetFrameLevel(f:GetFrameLevel() + 4)
	m.Text = m:CreateFontString(nil, "OVERLAY", "NolvusFlare_TextSmall")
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
	if look and (look.search == "band" or look.search == "head") then
		Theme.KitThinBox(main, "chromeBox", nil, 0.045, 0.038, 0.03, 0.72, -1)
	else
		Theme.KitHide(main, "chromeBox")
	end
	-- the list on the left in its own box as well (the skins without a game-art layout)
	if look and look.search == "head" then
		Theme.KitThinBox(f.Sidebar, "chromeBox", nil, 0, 0, 0, 0, 0)
	else
		Theme.KitHide(f.Sidebar, "chromeBox")
	end
end

local function infoColumn(f)
	local info = rawget(f, "Info")
	if info then return info end
	info = CreateFrame("Frame", nil, f)
	info:SetFrameLevel(f:GetFrameLevel() + 1)
	-- the live preview's place at the top (its frame is the page's own: W.ShellInfoPreview)
	info.Stage = CreateFrame("Frame", nil, info)
	info.Stage:SetPoint("TOPLEFT", info, "TOPLEFT", INFO_PAD - 4, -(INFO_PAD - 4))
	info.Stage:SetPoint("TOPRIGHT", info, "TOPRIGHT", -(INFO_PAD - 4), -(INFO_PAD - 4))
	info.Stage:SetHeight(1)
	info.StageRule = info:CreateTexture(nil, "ARTWORK")
	info.StageRule:SetTexture(Theme.Media("white"))
	info.StageRule:SetHeight(1)
	info.StageRule:SetVertexColor(0.65, 0.49, 0.27, 0.6)
	info.StageRule:SetPoint("TOPLEFT", info.Stage, "BOTTOMLEFT", 4, -8)
	info.StageRule:SetPoint("TOPRIGHT", info.Stage, "BOTTOMRIGHT", -4, -8)
	-- or, with no preview, the page's game icon in its ring
	info.Art = ringed(info, INFO_PIC)
	info.Art:SetPoint("TOP", info, "TOP", 0, -INFO_PAD)
	info.Art.Glyph:Hide()
	info.Title = info:CreateFontString(nil, "OVERLAY", "NolvusFlare_Title")
	info.Title:SetPoint("TOPLEFT", info, "TOPLEFT", INFO_PAD, -(INFO_PAD + INFO_PIC + 14))
	info.Title:SetPoint("RIGHT", info, "RIGHT", -INFO_PAD, 0)
	info.Title:SetJustifyH("LEFT")
	info.Title:SetWordWrap(true)
	info.Desc = info:CreateFontString(nil, "OVERLAY", "NolvusFlare_Text")
	info.Desc:SetPoint("TOPLEFT", info.Title, "BOTTOMLEFT", 0, -8)
	info.Desc:SetPoint("RIGHT", info, "RIGHT", -INFO_PAD, 0)
	info.Desc:SetJustifyH("LEFT")
	info.Desc:SetJustifyV("TOP")
	info.Desc:SetSpacing(3)
	info.Desc:SetWordWrap(true)
	info.Tip = info:CreateFontString(nil, "OVERLAY", "NolvusFlare_Gold")
	info.Tip:SetPoint("TOPLEFT", info.Desc, "BOTTOMLEFT", 0, -12)
	info.Tip:SetPoint("RIGHT", info, "RIGHT", -INFO_PAD, 0)
	info.Tip:SetJustifyH("LEFT")
	info.Tip:SetWordWrap(true)
	info.Tip:SetSpacing(2)
	f.Info = info
	return info
end

-- the text under the preview or the picture
local function placeInfo(info)
	local top
	local stage = info.psPreview
	if stage and stage:IsShown() then
		top = (INFO_PAD - 4) + (info.psStageH or 0) + 18
		info.StageRule:Show()
		info.Art:Hide()
	else
		info.StageRule:Hide()
		info.Art:SetShown(info.psPicture ~= nil)
		top = info.psPicture and (INFO_PAD + INFO_PIC + 12) or INFO_PAD
	end
	info.Title:ClearAllPoints()
	info.Title:SetPoint("TOPLEFT", info, "TOPLEFT", INFO_PAD, -top)
	info.Title:SetPoint("RIGHT", info, "RIGHT", -INFO_PAD, 0)
end

local function layoutPreview(info)
	local frame = info.psPreview
	if not frame then return end
	local w = floor((info:GetWidth() or 0) - 2 * (INFO_PAD - 4))
	if w <= 0 then w = 250 end
	frame:SetParent(info.Stage)
	frame:SetFrameLevel(info:GetFrameLevel() + 2)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", info.Stage, "TOPLEFT", 0, 0)
	local h = frame.Layout and frame:Layout(w, true) or frame:GetHeight() or 0
	info.psStageH = h
	info.Stage:SetHeight(max(1, h))
	frame:Show()
end

-- the page's live preview at the top of the Info Panel (nil: none); returns false with no panel
function W.ShellInfoPreview(f, frame)
	local info = rawget(f, "Info")
	if not (info and info:IsShown()) then return false end
	if info.psPreview and info.psPreview ~= frame then info.psPreview:Hide() end
	info.psPreview = frame
	if frame then layoutPreview(info) end
	placeInfo(info)
	return true
end

-- the picture shown when the page has no preview: a game icon (Interface\Icons) in its ring
function W.ShellInfoPicture(f, icon)
	local info = rawget(f, "Info")
	if not info then return end
	info.psPicture = icon
	if icon then
		info.Art.Art:SetTexture(icon)
		info.Art.Art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		info.Art.Art:SetVertexColor(1, 1, 1, 1)
		info.Art.Art:Show()
	end
	placeInfo(info)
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

function W.ShellPageIcon(f, icon, gameIcon)
	f.psPageIcon = icon
	if gameIcon ~= nil then f.psPageGameIcon = gameIcon or nil end
	gameIcon = f.psPageGameIcon
	local ring = rawget(f, "PageIcon")
	local look = W.ShellLook(f)
	if not (look and (icon or gameIcon)) then
		if ring then ring:Hide() end
		return
	end
	if not ring then
		ring = ringed(f.Header, 44)
		ring.Art:Hide()
		f.PageIcon = ring
	end
	ring.Paint()
	if gameIcon then
		ring:SetSize(42, 42)
		ring.Disc:ClearAllPoints()
		ring.Disc:SetPoint("TOPLEFT", ring, "TOPLEFT", 3, -3)
		ring.Disc:SetPoint("BOTTOMRIGHT", ring, "BOTTOMRIGHT", -3, 3)
		ring.Art:SetTexture(gameIcon)
		ring.Art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		ring.Art:SetVertexColor(1, 1, 1, 1)
		ring.Art:Show()
		ring.Glyph:Hide()
	else
		ring:SetSize(44, 44)
		ring.Art:Hide()
		if look.search == "row" then ring.Ring:SetVertexColor(0.78, 0.78, 0.78, 1) end
		ring.Glyph:SetTexture(Theme.Media(Theme.Icon(icon)))
		ring.Glyph:SetSize(20, 20)
		ring.Glyph:SetVertexColor(0.98, 0.78, 0.4, 1)
		ring.Glyph:Show()
	end
	ring:ClearAllPoints()
	ring:SetPoint("TOPLEFT", f.Header, "TOPLEFT", SHELL.pad - 8, -12)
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
		f.psRail, f.psChromeV, f.psHeadH, f.psInfoOn, f.psFitHeadH = 0, nil, nil, nil, nil
		if band then band:Hide() end
		if money then money:Hide() end
		if info then info:Hide() end
		mainInset(f, nil)
		setBrand(f, true)
		if rawget(f, "SideRule") then f.SideRule:Show() end
		if f.HeadRule then f.HeadRule:Show() end
		if f.Band then
			f.Band.psOff = nil
			if Theme.BandEmblem then Theme.BandEmblem(f.Band, f.Band.psEmblemOpt) end
			f.Band:SetAlpha(1)
		end
		f.psNavTop = f.psNavTop0
		f.Header:SetHeight(SHELL.header)
		W.Color(f.Title, "text")
		W.Color(f.Subtitle, "textDim")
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
		-- a fitted height (title + thanks + menu scale) may be taller than the look's base head
		local headH = max(f.psHeadH or 0, f.psFitHeadH or 0)
		if headH == 0 then headH = SHELL.header end
		f.Header:SetHeight(headH)
		mainInset(f, look)
		setBrand(f, look.brand and true or false)
		if rawget(f, "SideRule") then f.SideRule:SetShown(look.brand and true or false) end
		if f.HeadRule then f.HeadRule:Hide() end
		-- no faction banner behind the page header: its emblem ran past the header's height
		if f.Band then
			f.Band.psOff = true
			if Theme.BandEmblem then Theme.BandEmblem(f.Band, f.Band.psEmblemOpt) end
			f.Band:SetAlpha(0)
		end
		f.psNavTop = look.brand and f.psNavTop0 or 10
		if W.DarkInk() then
			W.Color(f.Title, "title")
			W.Color(f.Subtitle, "text")
		else
			W.Uncolor(f.Title)
			f.Title:SetTextColor(1, 0.82, 0, 1)
			W.Uncolor(f.Subtitle)
			f.Subtitle:SetTextColor(0.95, 0.93, 0.89, 1)
		end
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
			Theme.KitThinBox(info, "chromeBox", nil, 0.045, 0.038, 0.03, 0.86, -1)
			info.Art.Paint()
			info:Show()
			if info.psPreview then layoutPreview(info) end
			placeInfo(info)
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
	if not look or look.search == "head" then return false end
	if search then
		search:ClearAllPoints()
		if look.search == "band" then
			local band = rawget(f, "ChromeBand") or f
			search:SetParent(band)
			search:SetFrameLevel(band:GetFrameLevel() + 3)
			-- the search: SearchBoxTemplate at the right column's width less 6, 24 high
			search:SetHeight(24)
			search:SetWidth(f.psInfoOn and (look.info - 6) or 240)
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

---------------------------------------------------------------------------
-- Window kit: font objects, text, lines, boxes, the grey plate face, plate
-- buttons, the panel button, the switch, Blizzard's dropdown box with its chevron and Blizzard's
-- stepper slider. The game's own pieces stand in for custom art (round rect, chevron, thin border).
---------------------------------------------------------------------------
local K = {}
W.Flare = K

local LOCALE = GetLocale and GetLocale() or "enUS"
local CJK_LOCALE = { koKR = true, zhCN = true, zhTW = true }
local PANEL_FACE = CJK_LOCALE[LOCALE] and (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
	or (LOCALE == "ruRU" and "Fonts\\FRIZQT___CYR.TTF" or "Fonts\\FRIZQT__.TTF")
local TEXT_WHITE, TITLE_YELLOW, GREY = { 1, 1, 1 }, { 1, 0.82, 0 }, { 0.5, 0.5, 0.5 }
K.TITLE_YELLOW, K.GOLD = TITLE_YELLOW, { 1, 0.84, 0.50 }
K.S = Theme.SHEET   -- the style sheet (Theme.lua)
K.EDGE_COLOR, K.EDGE_HOVER = K.S.BRONZE, K.S.EDGE_HOVER

-- the window's own font objects (never copies of Blizzard's: a copy would change the game's text)
local function PanelFont(name, size, color)
	local font = _G[name] or CreateFont(name)
	font:SetFont(PANEL_FACE, size, "")
	font:SetShadowColor(0, 0, 0, 1)
	font:SetShadowOffset(1, -1)
	local c = color or TEXT_WHITE
	font:SetTextColor(c[1], c[2], c[3])
	return font
end
K.FONT = {}
for blizzard, def in pairs({
	-- the sizes, each one point larger in these windows (asked for twice)
	GameFontHighlight = { "Text", Theme.SHEET.Size("Normal"), TEXT_WHITE },
	GameFontHighlightSmall = { "TextSmall", Theme.SHEET.Size("Small"), TEXT_WHITE },
	GameFontNormal = { "Gold", Theme.SHEET.Size("Normal"), TITLE_YELLOW },
	GameFontNormalSmall = { "GoldSmall", Theme.SHEET.Size("Small"), TITLE_YELLOW },
	GameFontDisable = { "Grey", Theme.SHEET.Size("Normal"), GREY },
	GameFontDisableSmall = { "GreySmall", Theme.SHEET.Size("Tiny"), GREY },
	GameFontNormalLarge = { "Title", Theme.SHEET.Size("Large"), TITLE_YELLOW },
	GameFontNormalHuge = { "TitleHuge", Theme.SHEET.Size("Huge"), TITLE_YELLOW },
}) do
	local name = "NolvusFlare_" .. def[1]
	PanelFont(name, def[2], def[3])
	K.FONT[blizzard] = name
end
local BUTTON_FONTS = {
	[false] = { PanelFont("NolvusFlare_Button", Theme.SHEET.Size("Button"), TITLE_YELLOW), PanelFont("NolvusFlare_ButtonHover", Theme.SHEET.Size("Button"), TEXT_WHITE), PanelFont("NolvusFlare_ButtonOff", Theme.SHEET.Size("Button"), GREY) },
	[true] = { PanelFont("NolvusFlare_ButtonSmall", Theme.SHEET.Size("ButtonSmall"), TITLE_YELLOW), PanelFont("NolvusFlare_ButtonSmallHover", Theme.SHEET.Size("ButtonSmall"), TEXT_WHITE), PanelFont("NolvusFlare_ButtonSmallOff", Theme.SHEET.Size("ButtonSmall"), GREY) },
}

function K.Text(parent, font, justify)
	font = font or "GameFontHighlight"
	local fs = parent:CreateFontString(nil, "OVERLAY", K.FONT[font] or font)
	fs:SetJustifyH(justify or "LEFT")
	return fs
end
function K.SetFont(fs, font)
	fs:SetFontObject(_G[K.FONT[font or "GameFontHighlight"]] or font)
	return fs
end

-- shrink a label until it fits in maxLines (the FitText)
function K.FitText(fs, width, maxLines)
	if not (fs and width and width > 0) then return end
	if fs.SetTextScale then fs:SetTextScale(1) end
	fs:SetWidth(width)
	maxLines = maxLines or 1
	local lineH = select(2, fs:GetFont()) or 13
	local scale = 1
	while scale > 0.7 and (fs:GetStringHeight() or 0) > lineH * maxLines * 1.35 do
		scale = scale - 0.05
		if fs.SetTextScale then fs:SetTextScale(scale) else break end
	end
end

function K.Line(parent, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetColorTexture(K.EDGE_COLOR[1], K.EDGE_COLOR[2], K.EDGE_COLOR[3], 0.6)
	t:SetHeight(1)
	return t
end

-- a dark box with the thin bronze edge (the Box: black at alpha, default 0.28)
function K.Box(f, alpha, key)
	return Theme.KitThinBox(f, key or "flareBox", nil, 0, 0, 0, alpha or K.S.BOX_ALPHA, 0)
end

-- a highlight or a selection: the warm rounded plate (the game's settings-list highlight,
-- desaturated, in the goldHighlight 1, 0.84, 0.50)
function K.Rounded(tex, r, g, b, a, atlas)
	local kit = Theme.KITS and Theme.KITS.citadel
	if not (kit and Theme.KitDraw(tex, kit, atlas or "Options_List_Hover")) then
		tex:SetColorTexture(1, 1, 1, 1)
	end
	if tex.SetDesaturated then tex:SetDesaturated(true) end
	tex:SetBlendMode("BLEND")
	if r then tex:SetVertexColor(r, g, b, a or 1) end
	tex:Show()
	return tex
end

-- Blizzard's own button face (WowStyle2: common-dropdown-c-button) in its states
local FACE = "common-dropdown-c-button"
function K.PaintFace(b)
	local atlas
	if not b:IsEnabled() then atlas = FACE .. "-disabled"
	elseif b.fDown and b.fOver then atlas = FACE .. "-pressedhover-1"
	elseif b.fDown then atlas = FACE .. "-pressed-1"
	elseif b.fOver then atlas = FACE .. "-hover-1"
	elseif b.fSelected then atlas = FACE .. "-open"
	else atlas = FACE end
	b.fFace:SetAtlas(atlas)
end
function K.GreyFace(b)
	if b.fFace then return b end
	local face = b:CreateTexture(nil, "BACKGROUND", nil, 2)
	face:SetPoint("TOPLEFT", -7, 7)
	face:SetPoint("BOTTOMRIGHT", 7, -7)
	b.fFace = face
	b:HookScript("OnEnter", function(self) self.fOver = true; K.PaintFace(self) end)
	b:HookScript("OnLeave", function(self) self.fOver = nil; K.PaintFace(self) end)
	b:HookScript("OnMouseDown", function(self) if self:IsEnabled() then self.fDown = true; K.PaintFace(self) end end)
	b:HookScript("OnMouseUp", function(self) self.fDown = nil; K.PaintFace(self) end)
	b:HookScript("OnEnable", K.PaintFace)
	b:HookScript("OnDisable", function(self) self.fDown, self.fOver = nil, nil; K.PaintFace(self) end)
	b:HookScript("OnShow", K.PaintFace)
	K.PaintFace(b)
	return b
end

-- a plate button (the page tabs, Settings / What's New): gold text, white under the pointer or selected
function K.Plate(parent, font)
	local b = CreateFrame("Button", nil, parent)
	K.GreyFace(b)
	b.Text = K.Text(b, font or "GameFontHighlightSmall", "CENTER")
	b.Text:SetPoint("LEFT", 8, 0)
	b.Text:SetPoint("RIGHT", -8, 0)
	b.Text:SetWordWrap(false)
	local function TextColor(self)
		if self.fSelected or self.fOver then self.Text:SetTextColor(1, 1, 1) else self.Text:SetTextColor(1, 0.82, 0) end
		if not self:IsEnabled() then self.Text:SetTextColor(0.5, 0.5, 0.5) end
	end
	function b:SetSelected(selected)
		self.isSelected = selected and true or false
		self.fSelected = self.isSelected
		K.PaintFace(self)
		TextColor(self)
	end
	b:HookScript("OnEnter", TextColor)
	b:HookScript("OnLeave", TextColor)
	b:HookScript("OnEnable", TextColor)
	b:HookScript("OnDisable", TextColor)
	b:SetSelected(false)
	return b
end

-- Blizzard's panel button in the grey face: gold text, white on hover; 22 px and under a size smaller
function K.SkinButton(b)
	for _, r in ipairs({ b:GetRegions() }) do
		if r:IsObjectType("Texture") then r:SetAlpha(0) end
	end
	if b.NineSlice then b.NineSlice:Hide() end
	b:SetHighlightTexture(b:CreateTexture())
	K.GreyFace(b)
	b:SetNormalFontObject(BUTTON_FONTS[false][1])
	local function FitFont(self)
		local small = (self:GetHeight() or 0) <= 22.5
		if self.ftSmallFont ~= small then
			self.ftSmallFont = small
			local set = BUTTON_FONTS[small]
			self:SetNormalFontObject(set[1])
			self:SetHighlightFontObject(set[2])
			self:SetDisabledFontObject(set[3])
		end
	end
	b:HookScript("OnSizeChanged", FitFont)
	FitFont(b)
	return b
end
function K.Button(parent, text, width, height)
	local b = K.SkinButton(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"))
	b:SetSize(width or 120, height or K.S.BUTTON_H)
	if text then b:SetText(text) end
	return b
end
function K.ButtonWidth(text, least)
	local fs = K.Measure or UIParent:CreateFontString(nil, "OVERLAY", "NolvusFlare_Button")
	K.Measure = fs
	fs:SetText(text or "")
	return math.max(least or 90, math.ceil(fs:GetStringWidth() or 0) + K.S.BUTTON_TEXT_PAD)
end

-- Switch: Blizzard's minimal checkbox and gold tick when this client has
-- those atlases; otherwise the game's own checkbox art, so a ticked box is never blank.
function K.Switch(parent)
	local s = CreateFrame("CheckButton", nil, parent)
	s:SetSize(K.S.SWITCH_W, K.S.SWITCH_H)
	local info = C_Texture and C_Texture.GetAtlasInfo
	local box = info and info("checkbox-minimal")
	local mark = info and info("checkmark-minimal")
	if box and mark and (box.file or box.filename) then
		s:SetNormalAtlas("checkbox-minimal")
		s:SetPushedAtlas("checkbox-minimal")
		local tick = s:CreateTexture(nil, "ARTWORK")
		tick:SetAtlas("checkmark-minimal", true)
		tick:SetPoint("CENTER")
		s:SetCheckedTexture(tick)
		if info("checkmark-minimal-disabled") then
			local greyTick = s:CreateTexture(nil, "ARTWORK")
			greyTick:SetAtlas("checkmark-minimal-disabled", true)
			greyTick:SetPoint("CENTER")
			s:SetDisabledCheckedTexture(greyTick)
		end
	else
		s:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
		s:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
		s:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
		s:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
		s:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
	end
	s:SetMotionScriptsWhileDisabled(true)
	s:SetScript("OnDisable", function(self) self:SetAlpha(0.45) end)
	s:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
	return s
end

-- a gold down chevron inside a dropdown box at its right end (Blizzard's own chevron), the text
-- centred clear of it
function K.BoxArrow(dd)
	local arrow = dd:CreateTexture(nil, "OVERLAY")
	-- the game's chevron only when the client has it (checked, not assumed); else our own
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("uitools-icon-chevron-down")
	if info then arrow:SetAtlas("uitools-icon-chevron-down") else arrow:SetTexture(Theme.Media("chevron-down")) end
	arrow:SetSize(12, 12)
	arrow:SetPoint("RIGHT", -10, 0)
	dd.fBoxArrow = arrow
	if dd.Arrow then dd.Arrow:SetAlpha(0) end
	local text = dd.Text or (dd.GetFontString and dd:GetFontString())
	if text then
		text:ClearAllPoints()
		text:SetPoint("LEFT", 26, 0)
		text:SetPoint("RIGHT", -26, 0)
		text:SetJustifyH("CENTER")
	end
	local function Paint(self)
		if not self:IsEnabled() then arrow:SetVertexColor(0.45, 0.42, 0.36)
		elseif self:IsMouseOver() then arrow:SetVertexColor(1, 1, 1)
		else arrow:SetVertexColor(TITLE_YELLOW[1], TITLE_YELLOW[2], TITLE_YELLOW[3]) end
	end
	dd:HookScript("OnEnter", Paint)
	dd:HookScript("OnLeave", Paint)
	dd:HookScript("OnEnable", Paint)
	dd:HookScript("OnDisable", Paint)
	Paint(dd)
end

-- Blizzard's dropdown box (WowStyle2DropdownTemplate) with Blizzard's menu; nil when the client
-- has no such template (then the caller keeps its own)
function K.Dropdown(parent, width)
	local ok, dd = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle2DropdownTemplate")
	if not ok or not dd or not dd.SetupMenu then return nil end
	dd:SetWidth(width or 200)
	if dd.Text and _G.NolvusFlare_Text then dd.Text:SetFontObject(_G.NolvusFlare_Text) end
	K.BoxArrow(dd)
	return dd
end

-- Blizzard's stepper slider (MinimalSliderWithSteppersTemplate): bar, thumb and the two arrows
function K.Slider(parent, width)
	local ok, holder = pcall(CreateFrame, "Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
	if not ok or not holder or not holder.Slider then return nil end
	holder:SetSize(width or K.S.SLIDER_W, K.S.SLIDER_H)
	local slider = holder.Slider
	slider:SetValueStep(1)
	slider:SetObeyStepOnDrag(true)
	function slider:PaintFill() if holder.UpdateStepperStates then holder:UpdateStepperStates() end end
	return holder, slider
end

-- Blizzard's NEW label, smaller, its text at the frame's left (the NewBadge)
K.NEW_SCALE, K.NEW_GAP, K.NEW_W = K.S.NEW_SCALE, K.S.NEW_GAP, K.S.NEW_W
function K.NewBadge(parent)
	local ok, badge = pcall(CreateFrame, "Frame", nil, parent, "NewFeatureLabelNoAnimateTemplate")
	if not ok or not badge or not badge.Label then return W.NewBadge and W.NewBadge(parent) end
	badge:SetScale(K.NEW_SCALE)
	badge.Label:ClearAllPoints()
	badge.Label:SetPoint("LEFT")
	if badge.BGLabel then
		badge.BGLabel:ClearAllPoints()
		badge.BGLabel:SetPoint("LEFT", 0.5, -0.5)
	end
	if badge.Glow then
		badge.Glow:ClearAllPoints()
		badge.Glow:SetPoint("TOPLEFT", badge.Label, -6, 4)
		badge.Glow:SetPoint("BOTTOMRIGHT", badge.Label, 6, -4)
	end
	return badge
end

-- Dark tooltips: the game's own tooltip, its centre painted black
-- while it belongs to one of these windows (the game-kit skin only; the guide window keeps its own)
local function wantsDark(owner)
	if not (Theme.Kit and Theme.Kit()) then return false end
	local depth = 0
	while owner and depth < 30 do
		if owner.IsForbidden and owner:IsForbidden() then return false end
		if rawget(owner, "psDarkTips") then return true end
		owner = owner.GetParent and owner:GetParent()
		depth = depth + 1
	end
	return false
end
function K.DarkTooltips(tooltip)
	local nine = tooltip and tooltip.NineSlice
	if not nine or rawget(tooltip, "psNolvusDark") ~= nil then return end
	tooltip.psNolvusDark = false
	local painting = false
	local function paint()
		if painting then return end
		painting = true
		if tooltip.psNolvusDark then pcall(nine.SetCenterColor, nine, 0, 0, 0, 1) end
		painting = false
	end
	if nine.SetCenterColor then hooksecurefunc(nine, "SetCenterColor", paint) end
	if nine.Center and nine.Center.SetVertexColor then hooksecurefunc(nine.Center, "SetVertexColor", paint) end
	-- the larger size never outlives the tooltip's time over these windows
	tooltip:HookScript("OnHide", function(self)
		if self.psNolvusScale then self:SetScale(self.psNolvusScale); self.psNolvusScale = nil end
	end)
	tooltip:HookScript("OnShow", function(self)
		local ok, owner = pcall(self.GetOwner, self)
		if ok and wantsDark(owner) then
			if not self.psNolvusScale then
				-- one point larger, as the rest of these windows (13 -> 14 on the game's tooltip font)
				self.psNolvusScale = self:GetScale()
				local F = Theme.SHEET
				self:SetScale((self.psNolvusScale or 1) * F.Size("Normal") / F.FONT.Normal)
			end
			self.psNolvusDark = true
			paint()
		else
			if self.psNolvusScale then self:SetScale(self.psNolvusScale); self.psNolvusScale = nil end
			if self.psNolvusDark then
				self.psNolvusDark = false
				local c = TOOLTIP_DEFAULT_BACKGROUND_COLOR
				if c then pcall(nine.SetCenterColor, nine, c.r, c.g, c.b, c.a or 1) end
			end
		end
	end)
end
if GameTooltip then K.DarkTooltips(GameTooltip) end
