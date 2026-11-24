local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local Alts = ns.Alts
local Compat = ns.Compat
local L = ns.L
local max, min, floor, ipairs, pairs, format = math.max, math.min, math.floor, ipairs, pairs, string.format

if not (UI and W and W.SHELL and Alts) then return end

local SH = W.SHELL
local FOOT_PAD = 16
local FOOT_H = 28 + FOOT_PAD * 2
local CARD_MIN_W = 280
local CARD_H = 236
local CARD_GAP = 12
local PORTRAIT = 64
local DOT = "  \194\183  "

local AV = {}
UI.AltsSection = AV

local root, shellRef, scroll, foot, empty
local rows = {}
local selected
local shown = {}

local SORTS = {
	{ key = "seen", label = L["Last played"] },
	{ key = "rested", label = L["Most rested"] },
	{ key = "level", label = L["Level"] },
}

local PROF_NAMES = {
	[171] = L["Alchemy"], [164] = L["Blacksmithing"], [333] = L["Enchanting"], [202] = L["Engineering"],
	[182] = L["Herbalism"], [165] = L["Leatherworking"], [186] = L["Mining"], [393] = L["Skinning"],
	[197] = L["Tailoring"], [185] = L["Cooking"], [356] = L["Fishing"], [129] = L["First Aid"],
}

local function ago(t, now)
	local d = max(0, now - (t or now))
	if d < 60 then return L["just now"] end
	if d < 3600 then return format(L["%d min ago"], floor(d / 60)) end
	if d < 86400 then return format(L["%d h ago"], floor(d / 3600)) end
	local days = floor(d / 86400)
	return days == 1 and L["yesterday"] or format(L["%d days ago"], days)
end

local function thousands(n)
	local s = tostring(floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then return s end
	end
end

local function profLine(profs)
	local list = {}
	for line, rank in pairs(profs or {}) do list[#list + 1] = { line = line, rank = rank } end
	if #list == 0 then return L["None yet"] end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.line < b.line
	end)
	local out = {}
	for i, p in ipairs(list) do
		local name = Compat.GetSkillLineName and Compat.GetSkillLineName(p.line) or PROF_NAMES[p.line] or tostring(p.line)
		out[i] = name .. " " .. p.rank
	end
	return table.concat(out, DOT)
end

local function guideLine(e)
	local t = e.tabs and (e.tabs[e.active or 1] or e.tabs[1])
	if not (t and t.title) then return "" end
	if t.complete then return t.title .. DOT .. L["complete"] end
	return t.title .. DOT .. format(L["step %d of %d"], t.step or 1, t.count or 1)
end

local function rowWidth()
	local full = shellRef and (shellRef:GetWidth() - (shellRef.psRail or 0) - (shellRef.psSidebar or SH.sidebar) - 2) or 0
	if full <= 0 then full = 654 end
	return full - SH.pad * 2
end

local function gridFor(width)
	local cols = max(1, min(3, floor((width + CARD_GAP) / (CARD_MIN_W + CARD_GAP))))
	local cw = floor((width - CARD_GAP * (cols - 1)) / cols)
	return cols, cw
end

-- UnitRace token (NightElf, Scourge, …) plus UnitSex 2/3, matching Forever's TemporaryPortrait files.
local function portraitPath(e)
	local race = e and e.race
	if type(race) ~= "string" or race == "" then return nil end
	race = race:gsub("%s+", "")
	local sex = (e.gender == 3) and "Female" or "Male"
	return "Interface\\CharacterFrame\\TemporaryPortrait-" .. sex .. "-" .. race
end

local function raceAtlasName(e)
	local race = e and e.race
	if type(race) ~= "string" or race == "" then return nil end
	race = race:gsub("%s+", ""):lower()
	local gender = (e.gender == 3) and "female" or "male"
	if GetRaceAtlas then
		local ok, atlas = pcall(GetRaceAtlas, race, gender, true)
		if ok and type(atlas) == "string" and atlas ~= "" then return atlas end
		ok, atlas = pcall(GetRaceAtlas, race, gender)
		if ok and type(atlas) == "string" and atlas ~= "" then return atlas end
	end
	return nil
end

local function applyClassIcon(tex, class)
	local coords = CLASS_ICON_TCOORDS and class and CLASS_ICON_TCOORDS[class]
	if coords then
		tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
		tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
		return true
	end
	if class then
		tex:SetTexture("Interface\\Icons\\ClassIcon_" .. class)
		tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		return true
	end
	return false
end

local function applyPortrait(tex, e, current)
	tex:SetTexCoord(0, 1, 0, 1)
	if current and SetPortraitTexture then
		SetPortraitTexture(tex, "player")
		return
	end
	local atlas = raceAtlasName(e)
	if atlas and tex.SetAtlas then
		local ok = pcall(tex.SetAtlas, tex, atlas)
		if ok then return end
	end
	local path = portraitPath(e)
	if path then
		tex:SetTexture(path)
		return
	end
	if not applyClassIcon(tex, e and e.class) then
		tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	end
end

local function row(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, scroll.Child)
	r:SetHeight(CARD_H)
	W.Fill(r, "panel")
	W.Hover(r)
	-- glass card: the class colour glows behind the portrait, and the facts sit on a frosted pane
	r.Glow = r:CreateTexture(nil, "BACKGROUND", nil, 2)
	r.Glow:SetTexture(Theme.Media("white"))
	r.Glow:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Glow:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
	r.Glow:SetHeight(14 + PORTRAIT + 6)
	r.Glass = W.Glass(r, nil, 0.45, true)
	r.Glass:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -(14 + PORTRAIT + 4))
	r.Glass:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
	r.Selected = r:CreateTexture(nil, "BACKGROUND", nil, 1)
	r.Selected:SetTexture(Theme.Media("white"))
	r.Selected:SetAllPoints(r)
	W.Painter(r.Selected, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Bar = r:CreateTexture(nil, "ARTWORK")
	r.Bar:SetTexture(Theme.Media("white"))
	r.Bar:SetWidth(2)
	r.Bar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
	W.Color(r.Bar, "accent")
	r.Portrait = r:CreateTexture(nil, "ARTWORK")
	r.Portrait:SetSize(PORTRAIT, PORTRAIT)
	r.Portrait:SetPoint("TOPLEFT", r, "TOPLEFT", 14, -14)
	r.Name = W.Text(r, "body", "text")
	r.Name:SetPoint("TOPLEFT", r.Portrait, "TOPRIGHT", 12, -2)
	r.Chip = W.Chip(r)
	r.Chip:SetPoint("TOPRIGHT", r, "TOPRIGHT", -10, -12)
	r.Class = W.Text(r, "small", "textDim")
	r.Class:SetPoint("TOPLEFT", r.Name, "BOTTOMLEFT", 0, -4)
	r.Zone = W.Text(r, "small", "text")
	r.Zone:SetPoint("TOPLEFT", r.Class, "BOTTOMLEFT", 0, -2)
	r.XP = W.ProgressLine(r, 8)
	r.XP:SetPoint("TOPLEFT", r, "TOPLEFT", 14, -(14 + PORTRAIT + 12))
	r.Rested = r.XP:CreateTexture(nil, "BORDER")
	r.Rested:SetTexture(Theme.Media("white"))
	r.Rested:SetPoint("TOPLEFT", r.XP, "TOPLEFT", 0, 0)
	r.Rested:SetPoint("BOTTOMLEFT", r.XP, "BOTTOMLEFT", 0, 0)
	r.Rested:SetWidth(0.01)
	W.Color(r.Rested, "accent", 0.4)
	r.Pct = W.Text(r, "small", "text")
	r.Pct:SetPoint("TOPLEFT", r.XP, "BOTTOMLEFT", 0, -4)
	r.RestedText = W.Text(r, "small", "textDim")
	r.RestedText:SetJustifyH("RIGHT")
	r.Gold = W.Text(r, "small", "text")
	r.Gold:SetPoint("TOPLEFT", r.Pct, "BOTTOMLEFT", 0, -8)
	r.Profs = W.Text(r, "small", "textDim")
	r.Profs:SetPoint("TOPLEFT", r.Gold, "BOTTOMLEFT", 0, -4)
	r.Profs:SetWordWrap(true)
	r.Profs:SetJustifyV("TOP")
	r.Guide = W.Text(r, "small", "text")
	r.Guide:SetPoint("TOPLEFT", r.Profs, "BOTTOMLEFT", 0, -4)
	r.Guide:SetWordWrap(true)
	r.Last = W.Text(r, "small", "textMuted")
	r.Last:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 14, 12)
	r:SetScript("OnClick", function(self)
		AV.Select(self.psKey)
		AV.OpenSheet(self.psKey, self.psCurrent)
	end)
	rows[i] = r
	return r
end

local function restedText(e, now)
	local rested = Alts.Rested(e, now)
	if not rested or rested <= 0 or not e.xpMax or e.xpMax <= 0 then return "" end
	if rested >= Alts.REST_CAP * e.xpMax - 1 then return format(L["Fully rested (%s levels)"], Alts.REST_CAP) end
	if not Alts.IsCurrent(e) and not e.resting then
		return format(L["+%d%% \194\183 not at an inn, slower"], floor(rested / e.xpMax * 100 + 0.5))
	end
	return format(L["+%s rested"], thousands(rested))
end

local function paint(r, e, now, width)
	local current = Alts.IsCurrent(e)
	local cr, cg, cb
	if e.class then cr, cg, cb = Theme.ClassColor(e.class) end
	r.psKey = e.key
	r.psCurrent = current
	r:SetWidth(width)
	r:SetHeight(CARD_H)
	local on = selected == e.key
	r.Selected:SetShown(on)
	r.Bar:SetShown(on)
	applyPortrait(r.Portrait, e, current)
	if cr and r.Glow.SetGradient and CreateColor then
		r.Glow:SetVertexColor(1, 1, 1, 1)
		r.Glow:SetGradient("VERTICAL", CreateColor(cr, cg, cb, 0), CreateColor(cr, cg, cb, 0.28))
	else
		r.Glow:SetVertexColor(1, 1, 1, 0.04)
	end
	r.Name:SetText(e.name or "?")
	if cr then
		W.Uncolor(r.Name)
		r.Name:SetTextColor(cr, cg, cb, 1)
	else
		W.Color(r.Name, "text")
	end
	local nameW = width - 14 - PORTRAIT - 12 - 14
	if current then
		W.SetChip(r.Chip, L["Playing"])
		nameW = nameW - (r.Chip:GetWidth() or 60) - 8
	else
		r.Chip:Hide()
	end
	r.Name:SetWidth(max(40, nameW))
	local classText = UI.ClassName and UI.ClassName(e.class) or tostring(e.class or "")
	local raceText = UI.RaceName and UI.RaceName(e.race) or tostring(e.race or "")
	r.Class:SetText(format(L["Level %d %s %s"], e.level or 1, raceText, classText))
	r.Class:SetWidth(nameW)
	r.Zone:SetText(e.zone or e.bind or "")
	r.Zone:SetWidth(nameW)
	r.Last:SetText(current and L["Playing now"] or format(L["Last played %s"], ago(e.seen, now)))
	local barW = width - 28
	r.XP:SetWidth(barW)
	local frac = (e.xpMax and e.xpMax > 0) and min(1, (e.xp or 0) / e.xpMax) or 0
	local rested = Alts.Rested(e, now)
	local restedFrac = (rested and e.xpMax and e.xpMax > 0) and min(1, ((e.xp or 0) + rested) / e.xpMax) or 0
	W.SetProgress(r.XP, frac, barW)
	r.Rested:SetWidth(max(0.01, barW * restedFrac))
	r.Rested:SetShown(restedFrac > frac)
	local level = e.level or 1
	if level >= Alts.MaxLevel() then
		r.Pct:SetText(L["Max level"])
	elseif e.xpMax and e.xpMax > 0 then
		r.Pct:SetText(format(L["%d%% to %d"], floor(frac * 100), level + 1))
	else
		r.Pct:SetText("")
	end
	local rt = restedText(e, now)
	r.RestedText:SetText(rt)
	r.RestedText:ClearAllPoints()
	r.RestedText:SetPoint("TOPRIGHT", r.XP, "BOTTOMRIGHT", 0, -4)
	r.Gold:SetText((e.money and ns.MoneyText(e.money)) or "")
	r.Profs:SetText(profLine(e.profs))
	r.Guide:SetText(guideLine(e))
	for _, fs in ipairs({ r.Gold, r.Profs, r.Guide, r.Last }) do fs:SetWidth(barW) end
	r:Show()
	return rt
end

function AV.Build(parent, shell)
	if root then return root end
	shellRef = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)

	foot = CreateFrame("Frame", nil, root)
	foot:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(FOOT_H)
	foot.Rule = W.Divider(foot)
	foot.Rule:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	foot.Rule:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	local xpSwatch = W.Tex(foot, "ARTWORK", "white", "accent")
	xpSwatch:SetSize(12, 8)
	xpSwatch:SetPoint("LEFT", foot, "LEFT", SH.pad, 0)
	local xpText = W.Text(foot, "small", "textDim")
	xpText:SetPoint("LEFT", xpSwatch, "RIGHT", 6, 0)
	xpText:SetText(L["Experience"])
	local restSwatch = W.Tex(foot, "ARTWORK", "white", "accent")
	W.Color(restSwatch, "accent", 0.4)
	restSwatch:SetSize(12, 8)
	restSwatch:SetPoint("LEFT", xpText, "RIGHT", 16, 0)
	local restText = W.Text(foot, "small", "textDim")
	restText:SetPoint("LEFT", restSwatch, "RIGHT", 6, 0)
	restText:SetText(L["Rested, projected to now"])
	foot.Forget = W.Button(foot, L["Forget"], nil, { compact = true, height = 24 })
	foot.Forget.psSetText = W.SetButtonText
	W.Confirm(foot.Forget, L["Forget"], function() AV.Forget() end)
	foot.Forget:SetPoint("RIGHT", foot, "RIGHT", -SH.pad, 0)

	scroll = W.Scroll(root)
	scroll:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	scroll:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
	empty = W.Text(scroll.Child, "note", "textMuted")
	empty:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", SH.pad, -8)
	empty:SetText(L["No characters yet."])
	root.Note = W.Text(scroll.Child, "note", "textDim")
	root.Note:SetWordWrap(true)
	root.Note:SetJustifyV("TOP")
	root.Note:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", SH.pad, -12)
	return root
end

local function entries()
	local on = Alts.Enabled()
	if on then Alts.Write(true) end
	return Alts.List(ns.Get("alts.sort")), on
end

local function subtitle(list, on)
	local me = Alts.Key()
	local info = Compat.GetPlayerInfo()
	local n = #list
	local realms, nRealms = {}, 0
	for _, e in ipairs(list) do
		if not realms[e.realm or ""] then
			realms[e.realm or ""] = true
			nRealms = nRealms + 1
		end
	end
	local sub
	if not on then
		sub = L["Turned off: showing what was saved"]
	elseif nRealms > 1 then
		sub = format(L["%d characters on %d realms \194\183 each as of their last logout"], n, nRealms)
	elseif n == 1 and list[1].key == me then
		sub = format(L["1 character on %s"], info.realm or "")
	elseif n == 1 then
		sub = format(L["1 character on %s \194\183 each as of their last logout"], info.realm or "")
	else
		sub = format(L["%d characters on %s \194\183 each as of their last logout"], n, info.realm or "")
	end
	local Maps = ns.Maps
	if on and Maps and Maps.GetInstanceStatus and ns.Get("maps.instances") then
		local st = Maps.GetInstanceStatus()
		shown.instances = { st.inHour, st.perHour }
		sub = sub .. "\n" .. format(L["Instances this hour: %d/%d"], st.inHour or 0, st.perHour or 0)
	end
	return sub
end

function AV.Render()
	if not root then return end
	for k in pairs(shown) do shown[k] = nil end
	local sortKey = ns.Get("alts.sort")
	local list, on = entries()
	local q = AV.psQuery
	if type(q) == "string" and q ~= "" then
		local filtered = {}
		for _, e in ipairs(list) do
			local hay = ((e.name or "") .. " " .. (e.zone or "") .. " " .. (e.class or "") .. " " .. (e.race or "")):lower()
			if hay:find(q, 1, true) then filtered[#filtered + 1] = e end
		end
		list = filtered
	end
	local now = Compat.Now()
	local width = rowWidth()
	local me = Alts.Key()
	if not selected then selected = me end

	local sub = subtitle(list, on)
	if shellRef then
		W.ShellTitle(shellRef, L["Characters"], sub)
		local tabs = {}
		for i, t in ipairs(SORTS) do tabs[i] = { key = t.key, label = t.label } end
		W.ShellTabs(shellRef, tabs, sortKey, function(k) AV.SetSort(k) end)
	end
	shown.subtitle = sub

	local y = 8
	if on then
		root.Note:Hide()
	else
		root.Note:SetWidth(width)
		root.Note:SetText(L["Characters is turned off. Turn it on under Options > Discovery > Characters."])
		root.Note:Show()
		y = 12 + floor(root.Note:GetStringHeight() + 0.5) + 12
	end
	shown.keys, shown.rested, shown.tops = {}, {}, {}
	local cols, cardW = gridFor(width)
	for i, e in ipairs(list) do
		local r = row(i)
		local col = (i - 1) % cols
		local rowI = floor((i - 1) / cols)
		local x = SH.pad + col * (cardW + CARD_GAP)
		local top = y + rowI * (CARD_H + CARD_GAP)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", x, -top)
		shown.rested[i] = paint(r, e, now, cardW)
		shown.keys[i] = e.key
		shown.tops[i] = top
	end
	if #list > 0 then
		local rowsN = floor((#list + cols - 1) / cols)
		y = y + rowsN * (CARD_H + CARD_GAP)
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	empty:SetText(L["No characters yet."])
	empty:ClearAllPoints()
	empty:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", SH.pad, -y)
	empty:SetShown(#list == 0)
	shown.off = not on
	scroll.Child:SetWidth(width + SH.pad * 2)
	W.SetScrollContent(scroll, y + 8)

	local sel
	for _, e in ipairs(list) do if e.key == selected then sel = e end end
	if not sel then selected = me end
	local canForget = sel ~= nil and sel.key ~= me
	foot.Forget:SetEnabled(canForget)
	local text = canForget and format(L["Forget %s"], sel.name or "") or L["Forget"]
	if foot.Forget.psFor ~= selected then foot.Forget.psArmed, foot.Forget.psFor = nil, selected end
	foot.Forget.psConfirmText = text
	if not foot.Forget.psArmed then W.SetButtonText(foot.Forget, text) end
	shown.selected = selected
	shown.rows = #list
end

function AV.Nav()
	local list = Alts.List(ns.Get("alts.sort"))
	local out = {}
	for i, e in ipairs(list) do
		local r, g, b
		if e.class then r, g, b = Theme.ClassColor(e.class) end
		local name = e.name or "?"
		if r then name = format("|cff%02x%02x%02x%s|r", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5), name) end
		out[i] = { key = e.key, label = name, count = e.level }
	end
	return out, selected or Alts.Key()
end

local function repaint()
	local P = UI.Picker
	if root and root:IsVisible() and P and P.Render then P.Render() else AV.Render() end
end

function AV.Select(key)
	selected = key
	repaint()
end

function AV.OnNav(key)
	AV.Select(key)
	for i, k in ipairs(shown.keys or {}) do
		if k == key and scroll then W.ScrollTo(scroll, max(0, shown.tops[i] - 8)) end
	end
end

function AV.SetSort(key)
	ns.Set("alts.sort", key)
	repaint()
end

function AV.Forget()
	if selected and Alts.Forget(selected) then
		selected = nil
		repaint()
	end
end

function AV.Shown() return shown end
AV.rows = rows

-- The character sheet. The character being played opens the game's own character window (our
-- window steps aside and comes back when it closes). Any other character can't be shown by the
-- game, so we draw a copy of its sheet from what was saved at its last logout: the gear it wore
-- (real item links, so the tooltips are the game's), its main stats, and its 3D look only where
-- the client can draw another race; nothing is made up.
local sheet
local SLOT_NAMES = {
	[1] = "HeadSlot", [2] = "NeckSlot", [3] = "ShoulderSlot", [4] = "ShirtSlot", [5] = "ChestSlot",
	[6] = "WaistSlot", [7] = "LegsSlot", [8] = "FeetSlot", [9] = "WristSlot", [10] = "HandsSlot",
	[11] = "Finger0Slot", [12] = "Finger1Slot", [13] = "Trinket0Slot", [14] = "Trinket1Slot",
	[15] = "BackSlot", [16] = "MainHandSlot", [17] = "SecondaryHandSlot", [18] = "RangedSlot", [19] = "TabardSlot",
}
local LEFT_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_SLOTS = { 10, 6, 7, 8, 11, 12, 13, 14 }
local SLOT = 37
local SLOT_GAP = 4

local function emptyIcon(slot)
	if not GetInventorySlotInfo then return nil end
	local ok, _, tex = pcall(GetInventorySlotInfo, SLOT_NAMES[slot])
	return ok and tex or nil
end
local function slotExists(slot)
	if not GetInventorySlotInfo then return slot ~= 18 end
	return (pcall(GetInventorySlotInfo, SLOT_NAMES[slot]))
end
local function itemIcon(link)
	local C = C_Item
	if C and C.GetItemIconByID then
		local ok, icon = pcall(C.GetItemIconByID, link)
		if ok and icon then return icon end
	end
	if GetItemIcon then
		local ok, icon = pcall(GetItemIcon, link)
		if ok and icon then return icon end
	end
	return nil
end
local function itemQuality(link)
	local C = C_Item
	if C and C.GetItemQualityByID then
		local ok, q = pcall(C.GetItemQualityByID, link)
		if ok and q then return q end
	end
	if GetItemInfo then
		local ok, _, _, q = pcall(GetItemInfo, link)
		if ok and q then return q end
	end
	return nil
end

local function slotButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(SLOT, SLOT)
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetAllPoints(b)
	b.Border = b:CreateTexture(nil, "OVERLAY")
	b.Border:SetTexture("Interface\\Common\\WhiteIconFrame")
	b.Border:SetAllPoints(b)
	b:SetScript("OnEnter", function(self)
		if not self.psLink then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		pcall(GameTooltip.SetHyperlink, GameTooltip, self.psLink)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

local function paintSlot(b, slot, link)
	b.psLink = link
	if link then
		b.Icon:SetTexture(itemIcon(link) or 134400)
		b.Icon:SetDesaturated(false)
		local q = itemQuality(link)
		local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		if c and q >= 2 then
			b.Border:SetVertexColor(c.r, c.g, c.b, 1)
			b.Border:Show()
		else
			b.Border:Hide()
		end
	else
		b.Icon:SetTexture(emptyIcon(slot) or 136528)
		b.Icon:SetDesaturated(true)
		b.Border:Hide()
	end
	b:SetShown(link ~= nil or slotExists(slot))
end

local function buildSheet()
	if sheet then return sheet end
	sheet = CreateFrame("Frame", nil, root)
	sheet:SetAllPoints(root)
	sheet:SetFrameLevel(root:GetFrameLevel() + 20)
	sheet:EnableMouse(true)
	W.Fill(sheet, "panel")
	sheet.Back = W.Button(sheet, L["Back"], nil, { compact = true, height = 24 })
	sheet.Back:SetPoint("TOPLEFT", sheet, "TOPLEFT", SH.pad, -10)
	sheet.Back:SetScript("OnClick", function() sheet:Hide() end)
	sheet.Name = W.Text(sheet, "title", "text")
	sheet.Name:SetPoint("LEFT", sheet.Back, "RIGHT", 14, 0)
	sheet.Info = W.Text(sheet, "small", "textDim")
	sheet.Info:SetPoint("TOPLEFT", sheet.Back, "BOTTOMLEFT", 0, -10)
	sheet.Info:SetWordWrap(true)
	sheet.Info:SetJustifyH("LEFT")
	local top = -76
	sheet.Left, sheet.Right = {}, {}
	for i, slot in ipairs(LEFT_SLOTS) do
		local b = slotButton(sheet)
		b:SetPoint("TOPLEFT", sheet, "TOPLEFT", SH.pad, top - (i - 1) * (SLOT + SLOT_GAP))
		b.psSlot = slot
		sheet.Left[i] = b
	end
	sheet.Mid = CreateFrame("Frame", nil, sheet)
	sheet.Mid:SetPoint("TOPLEFT", sheet, "TOPLEFT", SH.pad + SLOT + 10, top)
	sheet.Mid:SetSize(230, 8 * (SLOT + SLOT_GAP) - SLOT_GAP)
	W.Fill(sheet.Mid, "panelAlt")
	for i, slot in ipairs(RIGHT_SLOTS) do
		local b = slotButton(sheet)
		b:SetPoint("TOPLEFT", sheet.Mid, "TOPRIGHT", 10, -(i - 1) * (SLOT + SLOT_GAP))
		b.psSlot = slot
		sheet.Right[i] = b
	end
	sheet.Weapons = {}
	for i, slot in ipairs({ 16, 17, 18 }) do
		local b = slotButton(sheet)
		b.psSlot = slot
		sheet.Weapons[i] = b
	end
	if CreateFrame then
		local ok, m = pcall(CreateFrame, "DressUpModel", nil, sheet.Mid)
		if ok and m then
			m:SetAllPoints(sheet.Mid)
			if W.ModelControls then W.ModelControls(m, { dist = 1, minDist = 0.5, maxDist = 2.5 }) end
			m:Hide()
			sheet.Model = m
		end
	end
	sheet.MidNote = W.Text(sheet.Mid, "small", "textMuted")
	sheet.MidNote:SetPoint("CENTER", sheet.Mid, "CENTER", 0, 0)
	sheet.MidNote:SetWidth(200)
	sheet.MidNote:SetWordWrap(true)
	sheet.Stats = W.Text(sheet, "body", "text")
	sheet.Stats:SetPoint("TOPLEFT", sheet.Right[1], "TOPRIGHT", 18, 0)
	sheet.Stats:SetJustifyH("LEFT")
	sheet.Stats:SetJustifyV("TOP")
	sheet.Stats:SetSpacing(4)
	sheet.Note = W.Text(sheet, "small", "textMuted")
	sheet.Note:SetWordWrap(true)
	sheet.Note:SetJustifyH("LEFT")
	sheet.Note:SetJustifyV("TOP")
	return sheet
end

local STAT_LABELS = { "SPELL_STAT1_NAME", "SPELL_STAT2_NAME", "SPELL_STAT3_NAME", "SPELL_STAT4_NAME", "SPELL_STAT5_NAME" }
local function statLines(st)
	local out = {}
	if st.ilvl then out[#out + 1] = format("%s: %s", _G.STAT_AVERAGE_ITEM_LEVEL or L["Item level"], st.ilvl) end
	if st.health then out[#out + 1] = format("%s: %s", _G.HEALTH or L["Health"], thousands(st.health)) end
	for i = 1, 5 do
		local label = _G[STAT_LABELS[i]]
		if st[i] and label then out[#out + 1] = format("%s: %s", label, thousands(st[i])) end
	end
	if st.armor then out[#out + 1] = format("%s: %s", _G.ARMOR or L["Armor"], thousands(st.armor)) end
	return table.concat(out, "\n")
end

local function paintModel(e)
	local m = sheet.Model
	if not m then return false end
	local ok = false
	if m.SetCustomRace and e.raceID then
		ok = pcall(m.SetCustomRace, m, e.raceID, e.gender == 3 and 1 or 0)
	end
	if not ok then m:Hide() return false end
	m:Show()
	if m.Undress then pcall(m.Undress, m) end
	for slot, link in pairs(e.gear or {}) do
		pcall(m.TryOn, m, link)
	end
	if m.psReset then m.psReset() end
	return true
end

function AV.ShowSheet(e)
	if not (root and e) then return end
	buildSheet()
	local now = Compat.Now()
	local cr, cg, cb
	if e.class then cr, cg, cb = Theme.ClassColor(e.class) end
	sheet.Name:SetText(e.name or "?")
	if cr then
		W.Uncolor(sheet.Name)
		sheet.Name:SetTextColor(cr, cg, cb, 1)
	else
		W.Color(sheet.Name, "text")
	end
	local classText = UI.ClassName and UI.ClassName(e.class) or tostring(e.class or "")
	local raceText = UI.RaceName and UI.RaceName(e.race) or tostring(e.race or "")
	local info = format(L["Level %d %s %s"], e.level or 1, raceText, classText)
	if e.sheetAt then info = info .. "  \194\183  " .. format(L["As saved %s"], ago(e.sheetAt, now)) end
	sheet.Info:SetText(info)
	sheet.Info:SetWidth(max(200, (root:GetWidth() or 600) - SH.pad * 2))
	local gearT = e.gear or {}
	for _, b in ipairs(sheet.Left) do paintSlot(b, b.psSlot, gearT[b.psSlot]) end
	for _, b in ipairs(sheet.Right) do paintSlot(b, b.psSlot, gearT[b.psSlot]) end
	local shownW = {}
	for _, b in ipairs(sheet.Weapons) do
		paintSlot(b, b.psSlot, gearT[b.psSlot])
		if b:IsShown() then shownW[#shownW + 1] = b end
	end
	local rowW = #shownW * SLOT + (#shownW - 1) * 10
	for i, b in ipairs(shownW) do
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", sheet.Mid, "BOTTOM", -rowW / 2 + (i - 1) * (SLOT + 10), -10)
	end
	if not e.gear then
		sheet.MidNote:SetText(L["No gear saved yet. Log in to this character once and its gear is saved here."])
		sheet.MidNote:Show()
		if sheet.Model then sheet.Model:Hide() end
	elseif paintModel(e) then
		sheet.MidNote:Hide()
	else
		sheet.MidNote:SetText(L["The game can only draw the character you are playing in 3D, so this one shows its gear only."])
		sheet.MidNote:Show()
	end
	sheet.Stats:SetText(e.stats and statLines(e.stats) or L["No stats saved yet."])
	sheet.Note:ClearAllPoints()
	sheet.Note:SetPoint("TOPLEFT", sheet.Mid, "BOTTOMLEFT", -(SLOT + 10), -(SLOT + 24))
	sheet.Note:SetWidth(max(200, (root:GetWidth() or 600) - SH.pad * 2))
	sheet.Note:SetText(L["A copy of this character's sheet from its last logout. Hover an item for the game's tooltip."])
	sheet:Show()
end

local returnTo
function AV.OpenSheet(key, current)
	local e
	for _, x in ipairs(Alts.List(ns.Get("alts.sort"))) do
		if x.key == key then e = x break end
	end
	if current and ToggleCharacter and CharacterFrame and not Compat.InCombat() then
		if not (CharacterFrame.IsShown and CharacterFrame:IsShown()) then
			-- the game's own window sits under ours; step aside and come back when it closes
			if shellRef and shellRef:IsShown() then
				returnTo = shellRef
				shellRef:Hide()
			end
			if not CharacterFrame.psAltsHook and CharacterFrame.HookScript then
				CharacterFrame.psAltsHook = true
				CharacterFrame:HookScript("OnHide", function()
					local s = returnTo
					returnTo = nil
					if s and not Compat.InCombat() then s:Show() end
				end)
			end
			local ok = pcall(ToggleCharacter, "PaperDollFrame")
			if ok then return end
			if returnTo then returnTo:Show() returnTo = nil end
		end
	end
	if e then AV.ShowSheet(e) end
end

AV.forgetButton = function() return foot and foot.Forget end

function AV.Show()
	local P = UI.Picker
	if UI.ShowPicker then UI.ShowPicker() end
	if P and P.ShowSection then P.ShowSection("Characters") end
	AV.Render()
end

ns.On("SHOW_ALTS", AV.Show)
ns.On("ALTS_UPDATED", function() if root and root:IsVisible() then repaint() end end)

function AV.Search(text)
	text = type(text) == "string" and text:lower() or ""
	AV.psQuery = text
	if root and root:IsVisible() then AV.Render() end
end

function AV.OnSearch(key)
	if key then AV.Select(key) end
end

if UI.RegisterSection then
	UI.RegisterSection({
		key = "Characters", label = L["Characters"], icon = "house", order = 60,
		build = AV.Build, render = AV.Render,
		nav = AV.Nav, onNav = AV.OnNav,
		search = AV.Search, onSearch = AV.OnSearch,
	})
end
