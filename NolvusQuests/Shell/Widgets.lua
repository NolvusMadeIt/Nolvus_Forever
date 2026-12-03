-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy
local W = {}
ns.Widgets = W

local Theme, Anim = ns.Theme, ns.Anim
local type, pairs, ipairs, floor, max, min = type, pairs, ipairs, math.floor, math.max, math.min
local L = ns.L

local WHITE = Theme.Media("white")

W.ROW_H = 40

function W.RowH()
	return Theme.Metric("row", W.ROW_H)
end

-- The settings window's tight rows: a lower least height and less padding
W.DENSE_H, W.DENSE_PAD = 30, 5
-- Settings rows: 36 px rows, the label 6 px in (GameFontHighlight,
-- white), 6 px of padding, the control at the row's right end; used by the game-kit window's dense rows
local FS = Theme.SHEET   -- the style sheet (Theme.lua)
W.FLARE_ROW_H, W.FLARE_PAD = FS.ROW_H, FS.ROW_LABEL_X
local function flareRow(row)
	if not rawget(row, "psDense") then return false end
	local kit = Theme.Kit and Theme.Kit()
	return kit and kit.look == "citadel" and true or false
end
W.FlareRow = flareRow
local function rowLeast(row)
	if rawget(row, "psDense") then return flareRow(row) and W.FLARE_ROW_H or W.DENSE_H end
	return W.RowH()
end
W.RowLeast = rowLeast
function W.SetDense(row, on)
	row.psDense = on and true or nil
	if on and row.psMakeDefault then row:psMakeDefault() end
end

---------------------------------------------------------------------------
-- Theme-following paint
---------------------------------------------------------------------------

local colored = setmetatable({}, { __mode = "k" })
local painters = setmetatable({}, { __mode = "k" })

-- Text colours (TEXT_WHITE, GREY, TITLE_YELLOW) for words inside the
-- settings-style windows on the game-kit skin; the guide window keeps the house palette
local FLARE_TEXT = {
	text = { 1, 1, 1 }, rowLabel = { 1, 1, 1 }, ink = { 1, 1, 1 },
	textDim = { 0.5, 0.5, 0.5 }, textMuted = { 0.5, 0.5, 0.5 }, textOff = { 0.5, 0.5, 0.5 },
	title = { 1, 0.82, 0 }, accent = { 1, 0.82, 0 },
}
local function inFlareShell(region)
	if not (Theme.Kit and Theme.Kit()) then return false end
	local o, depth = region.GetParent and region:GetParent(), 0
	while o and depth < 30 do
		if rawget(o, "psDarkTips") then return true end
		o = o.GetParent and o:GetParent()
		depth = depth + 1
	end
	return false
end
W.InFlareShell = inFlareShell

function W.Color(region, name, alpha)
	colored[region] = name
	region.psAlpha = alpha
	local r, g, b, a = Theme.Color(name)
	local fl = FLARE_TEXT[name]
	if fl and region:GetObjectType() == "FontString" and inFlareShell(region) then r, g, b = fl[1], fl[2], fl[3] end
	-- the tracker's second theme (Savanna): its accents and gold titles in the class colour
	if Theme.SavannaColor then
		local sr, sg, sb = Theme.SavannaColor(region, name)
		if sr then r, g, b = sr, sg, sb end
	end
	a = (a or 1) * (alpha or 1)
	if region:GetObjectType() == "Texture" then
		region:SetVertexColor(r, g, b, a)
	else
		region:SetTextColor(r, g, b, a)
	end
	return region
end

function W.Uncolor(region)
	colored[region] = nil
end

function W.Painter(obj, fn)
	painters[obj] = fn
	fn(obj)
	return obj
end

Theme.OnChanged(function()
	for region, name in pairs(colored) do W.Color(region, name, region.psAlpha) end
	for obj, fn in pairs(painters) do fn(obj) end
end)

function W.Text(parent, role, color, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	Theme.Font(fs, role or "body")
	W.Color(fs, color or "text")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

function W.Tex(parent, layer, media, color, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(media and Theme.Media(media) or WHITE)
	if color and media ~= "emblem" then W.Color(t, color) end
	return t
end

function W.Divider(parent, vertical, alpha)
	local t = parent:CreateTexture(nil, "BORDER")
	t:SetTexture(WHITE)
	W.Painter(t, function(tex)
		local r, g, b, a = Theme.Wash("divider")
		tex:SetVertexColor(r, g, b, a * (alpha or 1))
		if vertical then tex:SetWidth(Theme.Pixel(parent)) else tex:SetHeight(Theme.Pixel(parent)) end
	end)
	return t
end

function W.Fill(parent, color, layer, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
	t:SetTexture(WHITE)
	t:SetAllPoints(parent)
	W.Color(t, color)
	return t
end

function W.Tooltip(owner, anchor, title, lines)
	if not GameTooltip then return end
	GameTooltip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
	if Theme.SavannaOwns and Theme.SavannaOwns(owner) then
		-- the tracker's second theme (Savanna): the title in the class colour
		local r, g, b = Theme.SavannaAccent()
		GameTooltip:SetText(title or "", r, g, b)
	else
		GameTooltip:SetText(title or "", 1, 1, 1)
	end
	if lines then
		for i = 1, #lines do
			local l = lines[i]
			if type(l) == "table" then
				if l.right ~= nil then
					local r, g, b = Theme.Color("textDim")
					GameTooltip:AddDoubleLine(l.left, l.right, r, g, b, 1, 1, 1)
				else
					GameTooltip:AddLine(l[1], l[2], l[3], l[4], true)
				end
			else
				local r, g, b = Theme.Color("textDim")
				GameTooltip:AddLine(l, r, g, b, true)
			end
		end
	end
	GameTooltip:Show()
end

function W.HideTooltip(owner)
	if GameTooltip and (not owner or GameTooltip:GetOwner() == owner) then GameTooltip:Hide() end
end

local function simpleTip(self)
	if self.psTip then W.Tooltip(self, self.psTipAnchor or "ANCHOR_TOP", self.psTip, self.psTipLines) end
end
local function hideTip(self) W.HideTooltip(self) end
W.SimpleTip, W.HideTip = simpleTip, hideTip

local gameTip

local function setGameTip(owner, kind, id, extra)
	local tip = GameTooltip
	if not (tip and owner and type(id) == "number") then return end
	local C = ns.Compat
	if kind == "item" then
		if C.RequestItem then C.RequestItem(id) end
	elseif not tip.SetSpellByID then
		return
	elseif C.RequestSpell then
		C.RequestSpell(id)
	end
	tip:SetOwner(owner, "ANCHOR_RIGHT")
	if kind == "item" then tip:SetHyperlink("item:" .. id) else tip:SetSpellByID(id) end
	if extra then extra(tip) end
	tip:Show()
	gameTip = { owner = owner, kind = kind, id = id, extra = extra }
end

function W.ItemTip(owner, itemID, extra) setGameTip(owner, "item", itemID, extra) end
function W.SpellTip(owner, spellID, extra) setGameTip(owner, "spell", spellID, extra) end

local function owns(owner)
	local tip = GameTooltip
	if not tip then return false end
	if tip.IsOwned then return tip:IsOwned(owner) and true or false end
	return tip.GetOwner and tip:GetOwner() == owner or false
end

local function arrived(kind, id)
	local g = gameTip
	if not (g and g.kind == kind and (id == nil or id == g.id)) then return end
	if GameTooltip and GameTooltip.IsShown and not GameTooltip:IsShown() then gameTip = nil return end
	if not owns(g.owner) then gameTip = nil return end
	setGameTip(g.owner, kind, g.id, g.extra)
end

if ns.RegisterEvent then
	ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, itemID) arrived("item", itemID) end)
	ns.RegisterEvent("SPELL_DATA_LOAD_RESULT", function(_, spellID) arrived("spell", spellID) end)
end

function W.PrefetchItem(itemID) if ns.Compat.RequestItem then ns.Compat.RequestItem(itemID) end end
function W.PrefetchSpell(spellID) if ns.Compat.RequestSpell then ns.Compat.RequestSpell(spellID) end end

function W.ItemClick(itemID)
	if type(itemID) ~= "number" or not (IsModifiedClick and IsModifiedClick()) then return false end
	local C = ns.Compat
	local link = C.ItemLink and C.ItemLink(itemID)
	if link and HandleModifiedItemClick then
		HandleModifiedItemClick(link)
	else
		if C.RequestItem then C.RequestItem(itemID) end
		if ns.Hooks and ns.Hooks.OnItemClick then ns.Hooks.OnItemClick("item:" .. itemID) end
	end
	return true
end

function W.SpellClick(spellID)
	if type(spellID) ~= "number" or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return false end
	local link = ns.Compat.SpellLink and ns.Compat.SpellLink(spellID)
	local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
	if link and insert then insert(link) end
	return true
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------

local function hoverTexture(frame, alphaScale)
	local hl = frame:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(WHITE)
	hl:SetAllPoints(frame)
	W.Painter(hl, function(t)
		local r, g, b, a = Theme.Wash("hover")
		t:SetVertexColor(r, g, b, a * (alphaScale or 1))
	end)
	return hl
end
W.Hover = hoverTexture

local FRAMES = {
	icon = { top = { 0.227, 0.173, 0.078 }, bottom = { 0.102, 0.075, 0.035 }, edge = { 0.541, 0.416, 0.165 } },
	red = { top = { 0.541, 0.11, 0.063 }, bottom = { 0.259, 0.043, 0.02 }, edge = { 0.78, 0.612, 0.243 } },
}
local function iconFrame(b)
	Theme.KitIconButton(b)
	local spec = FRAMES[rawget(b, "psFramed") or ""]
	local bliz = Theme.SkinKey() == "hearth" and spec ~= nil
	local f = rawget(b, "psFrame")
	if not f and bliz then
		f = b:CreateTexture(nil, "BACKGROUND", nil, -6)
		f:SetTexture(WHITE)
		f:SetAllPoints(b)
		b.psFrame = f
	end
	if not f then return end
	f:SetShown(bliz)
	if bliz then
		local t, bo, e = spec.top, spec.bottom, spec.edge
		if f.SetGradient and CreateColor then
			f:SetGradient("VERTICAL", CreateColor(bo[1], bo[2], bo[3], 1), CreateColor(t[1], t[2], t[3], 1))
		else
			f:SetVertexColor(t[1], t[2], t[3], 1)
		end
		Theme.Border(b, e[1], e[2], e[3], 1)
	elseif b.psBorder then
		for i = 1, 4 do b.psBorder[i]:Hide() end
	end
end

function W.IconButton(parent, icon, size, tip, onClick, glyphSize)
	local b = CreateFrame("Button", nil, parent)
	size = size or 22
	b:SetSize(size, size)
	hoverTexture(b)
	local g = b:CreateTexture(nil, "ARTWORK")
	b.psIconName = icon
	g:SetTexture(Theme.Media(Theme.Icon(icon)))
	local gs = glyphSize or floor(size * 0.6 + 0.5)
	g:SetSize(gs, gs)
	g:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Icon = g
	W.Color(g, "icon")
	b.psTip = tip
	W.Painter(b, function(self)
		self.Icon:SetTexture(Theme.Media(Theme.Icon(self.psIconName)))
		iconFrame(self)
	end)
	b:SetScript("OnEnter", function(self)
		if self:IsEnabled() then W.Color(self.Icon, self.psActive and "accent" or "iconHover") end
		simpleTip(self)
		if self.psOnEnter then self.psOnEnter(self) end
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Icon, self.psActive and "accent" or "icon", self:IsEnabled() and 1 or 0.35)
		hideTip(self)
		if self.psOnLeave then self.psOnLeave(self) end
	end)
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.Icon:SetPoint("CENTER", self, "CENTER", 0, -1) end end)
	b:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("CENTER", self, "CENTER", 0, 0) end)
	if onClick then b:SetScript("OnClick", onClick) end
	return b
end

function W.SetIcon(b, icon)
	b.psIconName = icon
	b.Icon:SetTexture(Theme.Media(Theme.Icon(icon)))
end

function W.SetFramed(b, kind)
	b.psFramed = kind
	iconFrame(b)
end

function W.SetIconState(b, active, enabled)
	b.psActive = active and true or false
	if enabled == false then b:Disable() else b:Enable() end
	W.Color(b.Icon, b.psActive and "accent" or "icon", b:IsEnabled() and 1 or 0.35)
end

function W.Button(parent, text, onClick, opts)
	opts = opts or {}
	local b = CreateFrame("Button", nil, parent)
	if opts.compact then
		b.psTight = true
		b.psCompact = true
		if not opts.height then opts.height = 22 end
	end
	b.psHeight = opts.height
	b:SetHeight(opts.height or Theme.Metric("buttonH", 28))
	local label = W.Text(b, "label", opts.danger and "danger" or "buttonText")
	label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Label = label
	if opts.icon then
		local g = b:CreateTexture(nil, "ARTWORK")
		g:SetTexture(Theme.Media(opts.icon))
		g:SetSize(13, 13)
		b.Icon = g
	end
	b.psPrimary, b.psGhost, b.psDanger = opts.primary, opts.ghost, opts.danger
	b.psFixedWidth = opts.width
	if opts.ghost then
		hoverTexture(b)
	else
		b.psTextButton = true
		Theme.Skin(b, "button")
	end
	W.Painter(b, function(self)
		local icon = rawget(self, "Icon")
		if not self.psHeight then self:SetHeight(Theme.Metric("buttonH", 28)) end
		local bliz = Theme.GameSkin() and (self.psPrimary or Theme.Kit() ~= nil)
		if bliz and not self.psGhost then
			W.Color(self.Label, "buttonText")
			if self.psBorder then for i = 1, 4 do self.psBorder[i]:Hide() end end
			if icon then icon:SetVertexColor(Theme.Color("buttonText")) end
			Theme.SetShadow(self.Label, true)
			if rawget(self, "psTopHi") then self.psTopHi:Hide() end
			return
		end
		local d = self.psSkin
		local hi = rawget(self, "psTopHi")
		if self.psPrimary then
			local r, g, bb = Theme.Accent()
			if d and d.bg then d.bg:SetVertexColor(r, g, bb, 1) end
			if self.psBorder then for i = 1, 4 do self.psBorder[i]:SetVertexColor(r, g, bb, 1) end end
			W.Uncolor(self.Label)
			self.Label:SetTextColor(Theme.Color("onAccent"))
			if icon then icon:SetVertexColor(Theme.Color("onAccent")) end
			if Theme.SkinKey() == "nolvus" and not self.psGhost then
				if not hi then
					hi = self:CreateTexture(nil, "ARTWORK", nil, 7)
					hi:SetTexture(WHITE)
					hi:SetPoint("TOPLEFT", self, "TOPLEFT", 1, -1)
					hi:SetPoint("TOPRIGHT", self, "TOPRIGHT", -1, -1)
					self.psTopHi = hi
				end
				hi:SetHeight(Theme.Pixel(self))
				hi:SetVertexColor(1, 1, 1, 0.55)
				hi:Show()
			elseif hi then
				hi:Hide()
			end
		else
			if hi then hi:Hide() end
			if self.psDanger and not self.psGhost and Theme.SkinKey() == "nolvus" then
				local r, g, bb = Theme.Color("danger")
				if d and d.bg then d.bg:SetVertexColor(r, g, bb, 0.07) end
				if self.psBorder then for i = 1, 4 do self.psBorder[i]:SetVertexColor(r, g, bb, 0.45) end end
			end
			if icon then icon:SetVertexColor(Theme.Color(self.psDanger and "danger" or "textDim")) end
		end
		Theme.SetShadow(self.Label, not self.psPrimary)
	end)
	b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.Label:SetPoint("CENTER", self, "CENTER", self.psLabelX or 0, -1) end end)
	b:SetScript("OnMouseUp", function(self) self.Label:SetPoint("CENTER", self, "CENTER", self.psLabelX or 0, 0) end)
	b:SetScript("OnEnter", simpleTip)
	b:SetScript("OnLeave", hideTip)
	if onClick then b:SetScript("OnClick", onClick) end
	W.SetButtonText(b, text)
	return b
end

function W.SetButtonText(b, text)
	b.Label:SetText(text or "")
	local w = b.Label:GetStringWidth()
	local icon = rawget(b, "Icon")
	local iconW = icon and 19 or 0
	if icon then
		b.psLabelX = iconW / 2
		b.Icon:ClearAllPoints()
		b.Icon:SetPoint("RIGHT", b.Label, "LEFT", -6, 0)
	end
	b.Label:SetPoint("CENTER", b, "CENTER", b.psLabelX or 0, 0)
	local pad = b.psTight and 8 or Theme.Metric("buttonPad", 16)
	b:SetWidth(b.psFixedWidth or max(b.psTight and 0 or 72, floor(w + iconW + 2 * pad + 0.5)))
end

function W.Link(parent, text, onClick, opts)
	local b = CreateFrame("Button", nil, parent)
	b.Label = W.Text(b, opts and opts.role or "label", "accent")
	b.Label:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.Line = b:CreateTexture(nil, "ARTWORK")
	b.Line:SetTexture(WHITE)
	b.Line:SetPoint("TOPLEFT", b.Label, "BOTTOMLEFT", 0, -2)
	b.Line:SetPoint("TOPRIGHT", b.Label, "BOTTOMRIGHT", 0, -2)
	W.Painter(b.Line, function(t)
		t:SetHeight(Theme.Pixel(b))
		t:SetVertexColor(Theme.Accent())
	end)
	b.Line:Hide()
	b.psTip = L["Click to copy"]
	b:SetScript("OnEnter", function(self)
		W.Color(self.Label, "text")
		self.Line:Show()
		simpleTip(self)
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Label, "accent")
		self.Line:Hide()
		hideTip(self)
	end)
	if onClick then b:SetScript("OnClick", onClick) end
	W.SetLinkText(b, text)
	return b
end

function W.SetLinkText(b, text)
	b.Label:SetText(text or "")
	b:SetSize(floor(b.Label:GetStringWidth() + 0.5), 20)
end

function W.Confirm(b, text, fn)
	b.psConfirmText, b.psConfirmFn = text, fn
	b:SetScript("OnClick", function(self)
		local now = GetTime()
		if self.psArmed and now - self.psArmed < 3 then
			self.psArmed = nil
			if self.psSetText then self.psSetText(self, self.psConfirmText) end
			self.psConfirmFn()
			return
		end
		self.psArmed = now
		if self.psSetText then self.psSetText(self, L["Click again to confirm"]) end
		ns.After(3, function()
			if self.psArmed and GetTime() - self.psArmed >= 2.9 then
				self.psArmed = nil
				if self.psSetText then self.psSetText(self, self.psConfirmText) end
			end
		end)
	end)
	return b
end

function W.Checkbox(parent, onClick)
	local c = CreateFrame("CheckButton", nil, parent)
	c:SetSize(18, 18)
	Theme.Skin(c, "checkbox")
	if onClick then c:SetScript("OnClick", onClick) end
	return c
end

---------------------------------------------------------------------------
-- Pills and chips
---------------------------------------------------------------------------

local function pill(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local l = f:CreateTexture(nil, "ARTWORK")
	l:SetTexture(Theme.Media("circle"))
	l:SetTexCoord(0, 0.5, 0, 1)
	l:SetSize(h / 2, h)
	l:SetPoint("LEFT", f, "LEFT", 0, 0)
	local r = f:CreateTexture(nil, "ARTWORK")
	r:SetTexture(Theme.Media("circle"))
	r:SetTexCoord(0.5, 1, 0, 1)
	r:SetSize(h / 2, h)
	r:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	local m = f:CreateTexture(nil, "ARTWORK")
	m:SetTexture(WHITE)
	m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
	f.parts = { l, m, r }
	function f.SetColor(self, cr, cg, cb, ca)
		for i = 1, 3 do self.parts[i]:SetVertexColor(cr, cg, cb, ca) end
	end
	return f
end
W.Pill = pill

W.CHIP_H = 20
function W.Chip(parent)
	local c = CreateFrame("Frame", nil, parent)
	c:SetHeight(W.CHIP_H)
	c.Bg = pill(c, 40, W.CHIP_H)
	c.Bg:SetAllPoints(c)
	c.Text = W.Text(c, "caption", "textDim")
	c.Text:SetPoint("CENTER", c, "CENTER", 0, 0)
	return c
end

function W.SetChip(c, text, kind)
	c.Text:SetWordWrap(false)
	c.Text:SetWidth(0)
	c.Text:SetText(text)
	local w = floor(c.Text:GetStringWidth() + 24 + 0.5)
	if w < 40 then w = 40 end
	c:SetWidth(w)
	c.Bg:SetSize(w, W.CHIP_H)
	c.Text:SetWidth(max(w - 12, 1))
	if kind == "accent" then
		local r, g, b = Theme.Accent()
		c.Bg:SetColor(r, g, b, 0.16)
		W.Color(c.Text, "accent")
	elseif kind == "success" or kind == "warning" or kind == "dungeon" then
		local r, g, b = Theme.Color(kind)
		c.Bg:SetColor(r, g, b, 0.14)
		W.Color(c.Text, kind)
	else
		c.Bg:SetColor(Theme.Wash("chip"))
		W.Color(c.Text, "textDim")
	end
	c:Show()
	return w
end

function W.ProgressLine(parent, height)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(height or 2)
	f.Track = f:CreateTexture(nil, "BACKGROUND")
	f.Track:SetTexture(WHITE)
	f.Track:SetAllPoints(f)
	W.Painter(f.Track, function(t) t:SetVertexColor(Theme.Wash("progress")) end)
	f.Fill = f:CreateTexture(nil, "ARTWORK")
	f.Fill:SetTexture(WHITE)
	f.Fill:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.Fill:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.Fill:SetWidth(0.01)
	W.Color(f.Fill, "accent")
	f.psFrac = 0
	return f
end

function W.SetProgress(f, frac, width, animate)
	if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
	local w = max(0.01, (width or f:GetWidth()) * frac)
	if animate and f.psFrac ~= frac and f.Fill:GetWidth() > 0 then
		Anim.To(f.Fill, "width", f.Fill:GetWidth(), w, Anim.SLOW, "out")
	elseif not Anim.IsRunning(f.Fill, "width") then
		f.Fill:SetWidth(w)
	end
	f.Fill:SetShown(frac > 0)
	f.psFrac = frac
end

---------------------------------------------------------------------------
-- Setting bindings
---------------------------------------------------------------------------

local bound = {}
local dependents = {}

local function track(map, path, control)
	local list = map[path]
	if not list then
		list = {}
		map[path] = list
	end
	list[#list + 1] = control
end

function W.Bind(control, path, depends)
	control.psPath = path
	control.psDepends = depends
	if path then track(bound, path, control) end
	if depends then track(dependents, depends, control) end
	control:Refresh()
	return control
end

local conditional = setmetatable({}, { __mode = "k" })

function W.SetDisabledWhen(control, fn)
	control.psDisabledFn = fn
	conditional[control] = fn and true or nil
	if control.Refresh then control:Refresh() end
end

function W.Enabled(control)
	local fn = control.psDisabledFn
	if fn then
		local ok, off = pcall(fn)
		if ok and off then return false end
	end
	if not control.psDepends then return true end
	return ns.Get(control.psDepends) and true or false
end

local function refreshList(list)
	if not list then return end
	for i = 1, #list do list[i]:Refresh() end
end

function W.RefreshAll()
	for _, list in pairs(bound) do refreshList(list) end
end

ns.On("SETTING_CHANGED", function(path)
	path = path or ""
	if path == "" or not path:find(".", 1, true) then
		for p, list in pairs(bound) do
			if path == "" or p:sub(1, #path + 1) == path .. "." then refreshList(list) end
		end
		for p, list in pairs(dependents) do
			if path == "" or p:sub(1, #path + 1) == path .. "." then refreshList(list) end
		end
		return
	end
	refreshList(bound[path])
	refreshList(dependents[path])
	for control in pairs(conditional) do control:Refresh() end
end)

Theme.OnChanged(W.RefreshAll)

local fontHandlers, fontKey = {}, nil
local function currentFont()
	local path, _, flags = Theme.FontSpec("body")
	return tostring(path) .. "|" .. tostring(flags)
end
function W.OnFontChanged(fn)
	fontHandlers[#fontHandlers + 1] = fn
end
Theme.OnChanged(function()
	local key = currentFont()
	if key == fontKey then return end
	fontKey = key
	for _, fn in ipairs(fontHandlers) do fn() end
end)

local function settingRow(parent, label, desc)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(W.RowH())
	hoverTexture(row, 0.6)
	row.Rule = W.Divider(row, false, 0.6)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Label = W.Text(row, "body", "rowLabel")
	row.Label:SetWordWrap(true)
	row.Label:SetText(label)
	row.Label:SetPoint("LEFT", row, "LEFT", 12, 0)
	row.psLabel, row.psDesc = label, desc
	row.psTip = label
	row.psTipLines = desc and { desc } or nil
	row.psTipAnchor = "ANCHOR_TOPLEFT"
	return row
end

local function fitLabel(row, control, span)
	row.Label:SetPoint("RIGHT", control, "LEFT", -10, 0)
	row.psSpan = span
end

local function textWidth(fs, text)
	if text then fs:SetText(text) end
	if fs.GetUnboundedStringWidth then return fs:GetUnboundedStringWidth() end
	return fs:GetStringWidth()
end
W.TextWidth = textWidth

local ROW_PAD, ROW_MIN, HELP_MAX, RESET_W = 9, 50, 440, 22
function W.LayoutRow(row, width)
	if row.FlareLayout then return row:FlareLayout(width) end
	row:SetWidth(width)
	local span = row.psSpan and row.psSpan(row, width) or 22
	if not row.psDetails then
		row.Label:SetWidth(max(1, width - 12 - span))
		local h = max(W.ROW_H, math.ceil(row.Label:GetStringHeight()) + 16)
		row.psLaidH = h
		row:SetHeight(h)
		return h
	end
	span = span + (row.psKitGap or 0)
	local inset = row.psInset or 12
	local lw = max(1, width - inset - span - (row.psMarks and RESET_W + 8 or 0))
	local label, help = row.Label, row.Help
	label:ClearAllPoints()
	label:SetWidth(lw)
	local lh = math.ceil(label:GetStringHeight())
	local dense = rawget(row, "psDense")
	local flare = flareRow(row)
	local least = flare and W.FLARE_ROW_H or dense and W.DENSE_H or (Theme.SkinKey() == "nolvus" and ROW_MIN or W.RowH())
	local pad = flare and W.FLARE_PAD or dense and W.DENSE_PAD or ROW_PAD
	if flare then
		W.Uncolor(label)
		label:SetTextColor(1, 1, 1, 1)
		if help then W.Uncolor(help); help:SetTextColor(0.72, 0.70, 0.66, 1) end
	end
	local h, top
	if help:IsShown() then
		help:SetWidth(min(lw, HELP_MAX))
		local content = lh + 2 + math.ceil(help:GetStringHeight())
		h = max(least, content + 2 * pad)
		top = floor((h - content) / 2)
	else
		h = max(least, lh + 2 * pad)
		top = floor((h - lh) / 2)
	end
	label:SetPoint("TOPLEFT", row, "TOPLEFT", inset, -top)
	local dot = rawget(row, "ModDot")
	if dot then
		dot:ClearAllPoints()
		if flare then
			-- the changed mark right after the name, on its first line's middle (clear of the box edge)
			local x = math.min(math.ceil(label:GetStringWidth() or 0), lw) + 7
			dot:SetPoint("CENTER", label, "TOPLEFT", x, -7)
		else
			dot:SetPoint("RIGHT", label, "TOPLEFT", -6, -8)
		end
	end
	local c = row.psConnector
	if c then
		local px = Theme.Pixel(row)
		local mid = top + 8
		c[1]:ClearAllPoints()
		c[1]:SetPoint("TOPLEFT", row, "TOPLEFT", inset - 18, 0)
		c[1]:SetSize(px, mid)
		c[2]:ClearAllPoints()
		c[2]:SetPoint("TOPLEFT", row, "TOPLEFT", inset - 18, -mid)
		c[2]:SetSize(8, px)
	end
	local reset = row.psResetButton
	if reset then
		reset:ClearAllPoints()
		reset:SetPoint("RIGHT", row, "RIGHT", -(span - 2), 0)
	end
	row.psLaidH = h
	row:SetHeight(h)
	return h
end

local function sameValue(a, b)
	if type(a) == "table" and type(b) == "table" then
		for k, v in pairs(a) do if not sameValue(v, b[k]) then return false end end
		for k in pairs(b) do if a[k] == nil then return false end end
		return true
	end
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-6 end
	return a == b
end

function W.Modified(path)
	if not (path and ns.GetDefault) then return false end
	local d = ns.GetDefault(path)
	if d == nil then return false end
	return not sameValue(ns.Get(path), d)
end

local function markRow(row)
	if not row.psMarks then return end
	local mod = W.Modified(row.psPath)
	row.psModified = mod
	row.ModDot:SetShown(mod)
	if not (mod and W.Enabled(row) and row.IsMouseOver and row:IsMouseOver()) then row.psResetButton:Hide() end
end

local function dimRow(row, enabled)
	row:SetAlpha(enabled and 1 or 0.45)
	if enabled then row:Enable() else row:Disable() end
	markRow(row)
end

local function resetEnter(self) W.Color(self.Glyph, "text"); simpleTip(self) end
local function resetLeave(self) W.Color(self.Glyph, "textDim"); hideTip(self) end

function W.RowDetails(row, opts)
	opts = opts or {}
	row.psDetails, row.psInset = true, opts.inset
	if not rawget(row, "Help") then
		row.Help = W.Text(row, "note", "textMuted")
		row.Help:SetWordWrap(true)
		row.Help:SetSpacing(2)
		row.Help:SetJustifyV("TOP")
		row.Help:SetPoint("TOPLEFT", row.Label, "BOTTOMLEFT", 0, -2)
	end
	local desc = row.psDesc
	row.Help:SetText(desc or "")
	row.Help:SetShown(desc ~= nil and desc ~= "")
	if row.Help:IsShown() then row.psTip, row.psTipLines = nil, nil end
	if opts.child and not row.psConnector then
		local c = {}
		for i = 1, 2 do
			c[i] = row:CreateTexture(nil, "BORDER")
			c[i]:SetTexture(WHITE)
			W.Painter(c[i], function(t) t:SetVertexColor(Theme.Wash("border")) end)
		end
		row.psConnector = c
	end
	if opts.marks ~= false and row.psPath and not row.psMarks then
		row.psMarks = true
		row.ModDot = W.Tex(row, "ARTWORK", "circle", "accent")
		row.ModDot:SetSize(6, 6)
		row.ModDot:SetPoint("RIGHT", row.Label, "TOPLEFT", -6, -8)
		local b = CreateFrame("Button", nil, row)
		b:SetSize(RESET_W, RESET_W)
		b.Ground = W.Tex(b, "BACKGROUND")
		b.Ground:SetAllPoints(b)
		W.Painter(b, function(self)
			self.Ground:SetVertexColor(Theme.Wash("hover"))
			Theme.Border(self, Theme.Wash("border"))
		end)
		b.Glyph = W.Tex(b, "ARTWORK", "reset", "textDim")
		b.Glyph:SetSize(11, 11)
		b.Glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.psTip = L["Reset to default"]
		b:SetScript("OnEnter", resetEnter)
		b:SetScript("OnLeave", resetLeave)
		b:SetScript("OnClick", function()
			local click = row:GetScript("OnClick")
			if click and W.Enabled(row) then click(row, "RightButton") end
			b:Hide()
		end)
		b:SetScript("OnUpdate", function(self)
			if not (row.IsMouseOver and row:IsMouseOver()) then self:Hide() end
		end)
		b:Hide()
		row.psResetButton = b
		row:HookScript("OnEnter", function(self)
			if self.psModified and W.Enabled(self) then self.psResetButton:Show() end
		end)
		markRow(row)
	end
	return row
end

local function rowEnter(self)
	simpleTip(self)
end

local TOGGLE_W, TOGGLE_H, KNOB = 30, 16, 12

local function toggleValue(self)
	if self.psGet then return self.psGet() and true or false end
	return ns.Get(self.psPath) and true or false
end

local CHECK_UP, CHECK_ON = "Interface\\Buttons\\UI-CheckBox-Up", "Interface\\Buttons\\UI-CheckBox-Check"

local function gameCheck(self, on)
	local game, kit = Theme.GameSkin(), Theme.Kit()
	-- the settings window's dense rows take Blizzard's small square checkbox in every skin
	local square = rawget(self, "psDense") and not kit
	local bliz = (game and not kit) or square
	local box = rawget(self, "psGameBox")
	if bliz and not box then
		box = self.Track:GetParent():CreateTexture(nil, "ARTWORK")
		box:SetPoint("CENTER", self.Track, "CENTER", 0, 0)
		local check = self.Track:GetParent():CreateTexture(nil, "OVERLAY")
		check:SetAllPoints(box)
		box.Check = check
		self.psGameBox = box
	end
	if box and bliz and box.psSquare ~= (square and true or false) then
		box.psSquare = square and true or false
		local atlas = square and box.SetAtlas and C_Texture and C_Texture.GetAtlasInfo
			and C_Texture.GetAtlasInfo("checkbox-minimal") and C_Texture.GetAtlasInfo("checkmark-minimal")
		if atlas then
			box:SetAtlas("checkbox-minimal")
			box.Check:SetAtlas("checkmark-minimal")
			box:SetSize(22, 22)
		else
			box:SetTexture(CHECK_UP)
			box:SetTexCoord(0, 1, 0, 1)
			box.Check:SetTexture(CHECK_ON)
			box.Check:SetTexCoord(0, 1, 0, 1)
			box:SetSize(24, 24)
		end
	end
	game = game or square
	for i = 1, #self.Track.parts do self.Track.parts[i]:SetShown(not game) end
	self.Knob:SetShown(not game)
	if box then
		box:SetShown(bliz and true or false)
		box.Check:SetShown((bliz and on) and true or false)
	end
	if kit then
		Theme.KitCheck(self, self.Track:GetParent(), self.Track, on)
	else
		Theme.KitHide(self, "toggle")
		Theme.KitHide(self, "toggleCheck")
	end
	return game
end

local function toggleRefresh(self)
	local on = toggleValue(self)
	local enabled = W.Enabled(self)
	if self.psRow and rawget(self, "Track") then
		-- The checkbox ends 4 px inside the row (its art sits 2 px in); otherwise 12
		local x = flareRow(self) and -4 or -12
		if self.psTrackX ~= x then
			self.psTrackX = x
			self.Track:ClearAllPoints()
			self.Track:SetPoint("RIGHT", self, "RIGHT", x, 0)
		end
	end
	if self.SetHeight and self.psRow then self:SetHeight(max(rowLeast(self), self.psDetails and self.psLaidH or 0)) end
	dimRow(self, enabled)
	if gameCheck(self, on) then
		self.psOn = on
		self.checked = on
		return
	end
	if on then
		local r, g, b = Theme.Accent()
		self.Track:SetColor(r, g, b, 1)
		self.Knob:SetVertexColor(Theme.Color("onAccent"))
	else
		self.Track:SetColor(Theme.Wash("toggle"))
		self.Knob:SetVertexColor(Theme.Color("textDim"))
	end
	local x = on and (TOGGLE_W - KNOB - 2) or 2
	if self.psOn ~= nil and self.psOn ~= on then
		self.Knob.psAnchor[4] = x
		Anim.To(self.Knob, "offsetX", (self.psKnobX or x) - x, 0, Anim.FAST, "out")
	else
		Anim.Anchor(self.Knob, "LEFT", self.Track, "LEFT", x, 0)
	end
	self.psKnobX = x
	self.psOn = on
	self.checked = on
end

local GEAR, GEAR_GAP = 22, 6
function W.Toggle(parent, label, path, desc, depends, opts)
	local row = settingRow(parent, label, desc)
	row.psRow = true
	row.Track = pill(row, TOGGLE_W, TOGGLE_H)
	row.psGet, row.psSet = opts and opts.get, opts and opts.set
	row.Track:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	row.Knob = row.Track:CreateTexture(nil, "OVERLAY")
	row.Knob:SetTexture(Theme.Media("circle"))
	row.Knob:SetSize(KNOB, KNOB)
	local gear = opts and opts.gear
	if gear then
		row.Gear = W.IconButton(row, "gear", GEAR, gear.tip, function() gear.onClick() end)
		row.Gear:SetPoint("RIGHT", row.Track, "LEFT", -GEAR_GAP, 0)
		fitLabel(row, row.Gear, function() return 12 + TOGGLE_W + GEAR_GAP + GEAR + 10 end)
	else
		fitLabel(row, row.Track, function(r) return (flareRow(r) and 4 or 12) + TOGGLE_W + 10 end)
	end
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", function(self, button)
		if not W.Enabled(self) then return end
		if self.psSet then
			if button == "RightButton" then self.psSet(nil) else self.psSet(not toggleValue(self)) end
			self:Refresh()
		elseif button == "RightButton" then
			ns.Set(self.psPath, nil)
		else
			ns.Set(self.psPath, not ns.Get(self.psPath))
		end
	end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	row.Refresh = toggleRefresh
	return W.Bind(row, path, depends)
end

function W.Switch(parent, get, set, tip)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(TOGGLE_W + 8, 24)
	b.Track = pill(b, TOGGLE_W, TOGGLE_H)
	b.Track:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Knob = b.Track:CreateTexture(nil, "OVERLAY")
	b.Knob:SetTexture(Theme.Media("circle"))
	b.Knob:SetSize(KNOB, KNOB)
	b.psGet, b.psTip = get, tip
	b:SetScript("OnClick", function(self)
		set(not toggleValue(self))
		self:Refresh()
	end)
	b:SetScript("OnEnter", simpleTip)
	b:SetScript("OnLeave", hideTip)
	b.Refresh = toggleRefresh
	return W.Painter(b, toggleRefresh)
end

local SLIDER_W, SLIDER_MIN, VALUE_W = 112, 64, 44

local function roundTo(v, stepSize)
	return floor(v / stepSize + 0.5) * stepSize
end

local function sliderText(self, v)
	local fmt = self.psFormat
	if type(fmt) == "function" then return fmt(v) end
	return string.format(fmt or "%.2f", v)
end

local SLIDER_THUMB = "Interface\\Buttons\\UI-SliderBar-Button-Horizontal"

local function sliderPaint(self, value)
	local s = self.Slider
	local lo, hi = s:GetMinMaxValues()
	local v = value or s:GetValue()
	local w = self.psTrackW or Theme.Metric("sliderW", SLIDER_W)
	local frac = hi > lo and (v - lo) / (hi - lo) or 0
	self.Fill:SetWidth(max(0.01, w * frac))
	self.Value:SetText(sliderText(self, v))
	if self.psDefault then self.psDefault:Paint(v) end
end

local function sliderValue(self)
	if self.psGet then return self.psGet() end
	return ns.Get(self.psPath)
end

local function sliderWrite(self, value)
	if self.psSet then
		self.psSet(value)
		self:Refresh()
	else
		ns.Set(self.psPath, value)
	end
end

local function sliderRefresh(self)
	local v = sliderValue(self)
	if type(v) ~= "number" then v = self.psMin end
	self.psRefreshing = true
	if not self.psDragging then self.Slider:SetValue(v) end
	self.psRefreshing = false
	dimRow(self, W.Enabled(self))
	W.SkinSlider(self)
	sliderPaint(self)
end

function W.SkinSlider(self)
	local bliz = Theme.SkinKey() == "hearth"
	local s = self.Slider
	if self.psRow then
		self:SetHeight(max(rowLeast(self), self.psDetails and self.psLaidH or 0))
		s:SetWidth(self.psTrackW or Theme.Metric("sliderW", SLIDER_W))
		self.Value:SetWidth(Theme.Metric("valueW", VALUE_W))
	end
	self.Thumb:SetTexCoord(0, 1, 0, 1)
	-- the settings window's rows: Blizzard's minimal slider with its two arrows in every skin
	local kitDrawn = Theme.KitSlider(self, s, self.Thumb, rawget(self, "psDense") and Theme.KITS and Theme.KITS.citadel or nil)
	self.psKitGap = kitDrawn and 10 or 0
	if self.psRow and self.Label and not self.psDetails then self.Label:SetPoint("RIGHT", s, "LEFT", kitDrawn and -20 or -10, 0) end
	if kitDrawn then
		self.Track:Hide()
		self.Fill:Hide()
		if s.psBorder then for i = 1, 4 do s.psBorder[i]:Hide() end end
		if self.Value then
			if flareRow(self) then
				-- GameFontNormal: Blizzard's gold at 13
				Theme.Font(self.Value, "body")
				W.Uncolor(self.Value)
				self.Value:SetTextColor(1, 0.82, 0, 1)
			else
				W.Color(self.Value, "accent")
			end
		end
		return
	end
	self.Track:Show()
	if bliz then
		self.Track:SetHeight(8)
		self.Track:SetVertexColor(0, 0, 0, 1)
		Theme.Border(s, 0.42, 0.42, 0.42, 1)
		self.Fill:Hide()
		self.Thumb:SetTexture(SLIDER_THUMB)
		self.Thumb:SetSize(32, 32)
		self.Thumb:SetVertexColor(1, 1, 1, 1)
		if self.Value then W.Color(self.Value, "accent") end
	else
		self.Track:SetHeight(2)
		self.Track:SetVertexColor(Theme.Wash("track"))
		if s.psBorder then for i = 1, 4 do s.psBorder[i]:Hide() end end
		self.Fill:Show()
		self.Fill:SetVertexColor(Theme.Accent())
		self.Thumb:SetTexture(Theme.Media("circle"))
		self.Thumb:SetSize(12, 12)
		self.Thumb:SetVertexColor(Theme.Color("text"))
		if self.Value then W.Color(self.Value, "textDim") end
	end
end

local function sliderParts(owner, parent, width)
	local s = CreateFrame("Slider", nil, parent)
	s:SetOrientation("HORIZONTAL")
	s:SetSize(width, 16)
	s:EnableMouseWheel(true)
	s:SetObeyStepOnDrag(true)
	local trk = s:CreateTexture(nil, "BACKGROUND")
	trk:SetTexture(WHITE)
	trk:SetHeight(2)
	trk:SetPoint("LEFT", s, "LEFT", 0, 0)
	trk:SetPoint("RIGHT", s, "RIGHT", 0, 0)
	W.Painter(trk, function(t) t:SetVertexColor(Theme.Wash("track")) end)
	owner.Track = trk
	local fillTex = s:CreateTexture(nil, "ARTWORK")
	fillTex:SetTexture(WHITE)
	fillTex:SetHeight(2)
	fillTex:SetPoint("LEFT", trk, "LEFT", 0, 0)
	owner.Fill = fillTex
	local thumb = s:CreateTexture(nil, "OVERLAY")
	thumb:SetTexture(Theme.Media("circle"))
	thumb:SetSize(12, 12)
	s:SetThumbTexture(thumb)
	owner.Thumb = thumb
	owner.Slider = s
	return s
end

local FLARE_SLIDER_W, FLARE_SLIDER_HALF = 234, 150
local function flareSliderSpan(row, width)
	-- Range row: the value (GameFontNormal, 48 to 96 px) 6 px from the right, the slider
	-- with its steppers 10 px left of it, 234 px (150 on a half line)
	local v = row.Value
	local shown = v:GetText()
	local need = max(textWidth(v, sliderText(row, row.psMin)), textWidth(v, sliderText(row, row.psMax)))
	v:SetText(shown or "")
	local valueW = min(96, max(48, math.ceil(need) + 2))
	v:SetWidth(valueW)
	local d = row.psDefault
	v:ClearAllPoints()
	if d then
		d:ClearAllPoints()
		d:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		v:SetPoint("RIGHT", d, "LEFT", -8, 0)
	else
		v:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	end
	local fixed = 6 + valueW + (d and d:GetWidth() + 8 or 0) + 10 + 20
	local want = width < 400 and FLARE_SLIDER_HALF or FLARE_SLIDER_W
	local trackW = max(SLIDER_MIN, min(want, width - 12 - fixed - math.ceil(textWidth(row.Label))))
	row.Slider:SetWidth(trackW)
	row.psTrackW = trackW
	sliderPaint(row)
	return fixed + trackW
end

local function sliderSpan(row, width)
	if flareRow(row) then return flareSliderSpan(row, width) end
	local v = row.Value
	local shown = v:GetText()
	local need = max(textWidth(v, sliderText(row, row.psMin)), textWidth(v, sliderText(row, row.psMax)))
	v:SetText(shown or "")
	local valueW = max(VALUE_W, math.ceil(need))
	v:SetWidth(valueW)
	local fixed = 12 + valueW + 8 + 10
	local d = row.psDefault
	if d then fixed = fixed + d:GetWidth() + 8 end
	local trackW = max(SLIDER_MIN, min(SLIDER_W, width - 12 - fixed - math.ceil(textWidth(row.Label))))
	row.Slider:SetWidth(trackW)
	row.psTrackW = trackW
	sliderPaint(row)
	return fixed + trackW
end

-- The settings window's sliders: a gold "Default" beside the value. Dim while the value is the
-- default; bright and clickable (back to the default) once it is changed. Right-click and the
-- reset button keep working as before.
local function defaultPaint(d, v)
	local row = d.psRow
	local at = sameValue(v, ns.GetDefault(row.psPath))
	d.psAt = at
	local r, g, b = 1, 0.82, 0
	if W.DarkInk and W.DarkInk() then r, g, b = Theme.Color("title") end
	if d.psLit and not at then r, g, b = 1, 1, 1 end
	d.Text:SetTextColor(r, g, b, at and 0.45 or 1)
	d:EnableMouse(true)
end

local function defaultEnter(d)
	d.psLit = true
	d:Paint(d.psRow.Slider:GetValue())
	if not d.psAt then simpleTip(d) end
end

local function defaultLeave(d)
	d.psLit = nil
	d:Paint(d.psRow.Slider:GetValue())
	hideTip(d)
end

local function defaultClick(d)
	local row = d.psRow
	if d.psAt or not W.Enabled(row) then return end
	row.psPending = nil
	sliderWrite(row, nil)
	if row.Refresh then row:Refresh() end
end

local function sliderDefault(row)
	if row.psDefault then return end
	local d = CreateFrame("Button", nil, row)
	d.psRow = row
	d.Text = d:CreateFontString(nil, "OVERLAY")
	Theme.Font(d.Text, "note")
	d.Text:SetWordWrap(false)
	d.Text:SetPoint("RIGHT", d, "RIGHT", 0, 0)
	d.Text:SetText(L["Default"])
	d:SetSize(math.max(24, math.ceil(textWidth(d.Text)) + 2), 16)
	d:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	d.psTip = L["Reset to default"]
	d.Paint = defaultPaint
	d:SetScript("OnEnter", defaultEnter)
	d:SetScript("OnLeave", defaultLeave)
	d:SetScript("OnClick", defaultClick)
	row.psDefault = d
	row.Value:ClearAllPoints()
	row.Value:SetPoint("RIGHT", d, "LEFT", -8, 0)
	d:Paint(row.Slider:GetValue())
end

function W.Slider(parent, label, path, lo, hi, stepSize, fmt, desc, depends, opts)
	local row = settingRow(parent, label, desc)
	row.psRow = true
	row.psGet, row.psSet = opts and opts.get, opts and opts.set
	row.psMin, row.psMax, row.psStep, row.psFormat = lo, hi, stepSize, fmt
	row.Value = W.Text(row, "number", "textDim")
	row.Value:SetJustifyH("RIGHT")
	row.Value:SetWidth(VALUE_W)
	row.Value:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	local s = sliderParts(row, row, SLIDER_W)
	s:SetPoint("RIGHT", row.Value, "LEFT", -8, 0)
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(stepSize)
	fitLabel(row, s, sliderSpan)
	s:SetScript("OnValueChanged", function(_, value, userInput)
		value = roundTo(value, stepSize)
		sliderPaint(row, value)
		if userInput and not row.psRefreshing and W.Enabled(row) and sliderValue(row) ~= value then
			if opts and opts.release then row.psPending = value else sliderWrite(row, value) end
		end
	end)
	-- (3.0.60) while dragging the page is not redrawn under the knob; the wheel scrolls the
	-- page instead of nudging whatever slider the pointer passes over
	local function endDrag()
		s:SetScript("OnUpdate", nil)
		if row.psDragging then
			row.psDragging = nil
			NG.SliderDragging = nil
		end
		if row.psPending ~= nil then
			local v = row.psPending
			row.psPending = nil
			sliderWrite(row, v)
		end
		if NG.RefreshMain then NG:RefreshMain() end
	end
	s:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or not W.Enabled(row) then return end
		row.psDragging = true
		NG.SliderDragging = true
		s:SetScript("OnUpdate", function() if not IsMouseButtonDown("LeftButton") then endDrag() end end)
	end)
	s:SetScript("OnMouseUp", endDrag)
	s:SetHitRectInsets(-4, -4, -8, -8)
	s:SetScript("OnMouseWheel", nil)
	if s.EnableMouseWheel then s:EnableMouseWheel(false) end
	row:RegisterForClicks("RightButtonUp")
	row:SetScript("OnClick", function(self, button)
		if button == "RightButton" and W.Enabled(self) then sliderWrite(self, nil) end
	end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	row.Refresh = sliderRefresh
	if path and not (opts and opts.get) and ns.GetDefault and ns.GetDefault(path) ~= nil then
		row.psMakeDefault = sliderDefault
	end
	return W.Bind(row, path, depends)
end

local menu, catcher
local MENU_ROW, MENU_SEP, MENU_PAD = 26, 9, 4

local function paintMenuRow(row, lit)
	local item = row.psItem
	if not item then return end
	local off = item.disabled and 0.45 or 1
	local on = (lit and not item.disabled) or item.checked
	W.Color(row.Text, item.color or (on and "text" or "textDim"), off)
	if item.icon then W.Color(row.Icon, item.color or (on and "text" or "textDim"), off) end
end

local function menuRowClick(self)
	local item = self.psItem
	if not item or item.disabled then return end
	if item.confirm and not self.psArmed then
		self.psArmed = true
		self.Text:SetText(L["Click again to confirm"])
		W.Color(self.Text, "danger")
		return
	end
	W.HideMenu()
	if item.onClick then item.onClick(item) end
end

local function menuRowEnter(self)
	if not self.psArmed then paintMenuRow(self, true) end
	if self.psItem and self.psItem.tip then W.Tooltip(self, "ANCHOR_RIGHT", self.psItem.text, { self.psItem.tip }) end
end

local function menuRowLeave(self)
	if not self.psArmed then paintMenuRow(self, false) end
	hideTip(self)
end

local function buildMenu()
	catcher = CreateFrame("Button", nil, UIParent)
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	catcher:SetFrameLevel(1)
	catcher:RegisterForClicks("AnyUp")
	catcher:SetScript("OnClick", function() W.HideMenu() end)
	catcher:Hide()

	menu = CreateFrame("Frame", "NolvusMenu", UIParent)
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetFrameLevel(20)
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	Theme.Skin(menu, "panel")
	-- Popups: the tooltip border on near-black, over the house panel
	-- while the menu belongs to one of the settings-style windows on the game-kit skin
	menu.Flare = CreateFrame("Frame", nil, menu, BackdropTemplateMixin and "BackdropTemplate" or nil)
	menu.Flare:SetAllPoints()
	menu.Flare:SetFrameLevel(menu:GetFrameLevel() + 1)
	if menu.Flare.SetBackdrop then
		menu.Flare:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		menu.Flare:SetBackdropColor(FS.DIALOG_BG[1], FS.DIALOG_BG[2], FS.DIALOG_BG[3], FS.DIALOG_BG[4])
		menu.Flare:SetBackdropBorderColor(0.60, 0.45, 0.25, 1)
	end
	menu.Flare:Hide()
	menu.Top = CreateFrame("Frame", nil, menu)
	menu.Top:SetAllPoints()
	menu.Top:SetFrameLevel(menu:GetFrameLevel() + 2)
	menu.rows = {}
	menu.seps = {}
	menu:SetScript("OnHide", function() catcher:Hide() end)
	menu:Hide()
	ns.CloseOnEscape("NolvusMenu")
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(menu, {
			rows = function()
				local out = {}
				for _, r in ipairs(menu.rows) do
					if r:IsShown() and not (r.psItem and r.psItem.disabled) then out[#out + 1] = r end
				end
				return out
			end,
			initial = function(rows)
				for i, r in ipairs(rows) do if r.psItem and r.psItem.checked then return i end end
			end,
			back = function() W.HideMenu() end,
		})
	end
end

local function menuRow(i)
	local row = menu.rows[i]
	if row then return row end
	row = CreateFrame("Button", nil, menu)
	row:SetFrameLevel(menu:GetFrameLevel() + 3)
	row:SetHeight(MENU_ROW)
	hoverTexture(row)
	row.Icon = row:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(14, 14)
	row.Icon:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.Text = W.Text(row, "label", "text")
	row.Text:SetPoint("LEFT", row, "LEFT", 32, 0)
	row.Check = row:CreateTexture(nil, "ARTWORK")
	row.Check:SetTexture(Theme.Media("check"))
	row.Check:SetSize(12, 12)
	row.Check:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row:SetScript("OnClick", menuRowClick)
	row:SetScript("OnEnter", menuRowEnter)
	row:SetScript("OnLeave", menuRowLeave)
	menu.rows[i] = row
	return row
end

function W.ShowMenu(anchor, items, opts)
	if not menu then buildMenu() end
	opts = opts or {}
	local pad, rowH = Theme.Metric("menuPad", MENU_PAD), Theme.Metric("menuRow", MENU_ROW)
	local y, width, nrow, nsep = -pad, opts.minWidth or Theme.Metric(opts.wide and "servicesWidth" or "menuWidth", 176), 0, 0
	local anyIcon = false
	for i = 1, #items do if items[i].icon then anyIcon = true end end
	for i = 1, #menu.rows do menu.rows[i]:Hide() end
	for i = 1, #menu.seps do menu.seps[i]:Hide() end
	local flare = false
	if Theme.Kit() then
		local o, depth = anchor, 0
		while o and depth < 30 do
			if rawget(o, "psDarkTips") then flare = true break end
			o = o.GetParent and o:GetParent()
			depth = depth + 1
		end
	end
	-- the tracker's second theme (Savanna): a menu opened from the tracker wears its frame
	local savanna = Theme.SavannaOwns and Theme.SavannaOwns(anchor) or false
	if savanna then flare = false end
	if not menu.Savanna then
		menu.Savanna = CreateFrame("Frame", nil, menu)
		menu.Savanna:SetAllPoints()
		menu.Savanna:EnableMouse(false)
	end
	menu.Savanna:SetFrameLevel(menu:GetFrameLevel() + 1)
	menu.psSavanna = savanna or nil
	if savanna then
		Theme.KitHide(menu, "menuBg")
		Theme.SavannaDress(menu.Savanna, "menu")
	elseif menu.psSavannaWorn then
		Theme.SavannaDress(menu.Savanna, false)
		Theme.Repaint(menu)
	end
	menu.psSavannaWorn = savanna or nil
	-- one border only (#34): the tooltip-border frame replaces the panel skin's own edge, it does
	-- not sit inside it; the skin comes back when a menu opens without it
	if flare then
		Theme.KitHide(menu, "menuBg")
		Theme.KitHide(menu, "tipBd")
	elseif menu.psFlared and not savanna then
		Theme.Repaint(menu)
	end
	menu.psFlared = flare or nil
	menu.Flare:SetShown(flare)
	if flare then pad = max(pad, 6) end
	for i = 1, #items do
		local item = items[i]
		if item.separator then
			nsep = nsep + 1
			local sep = menu.seps[nsep]
			if not sep then
				sep = W.Divider(menu.Top)
				menu.seps[nsep] = sep
			end
			sep:ClearAllPoints()
			sep:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, y - 4)
			sep:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -8, y - 4)
			sep:Show()
			y = y - MENU_SEP
		else
			nrow = nrow + 1
			local row = menuRow(nrow)
			row.psItem = item
			row.psArmed = nil
			row.Text:SetText(item.text)
			row.Text:SetPoint("LEFT", row, "LEFT", anyIcon and 32 or 12, 0)
			if item.icon then
				row.Icon:SetTexture(Theme.Media(Theme.Icon(item.icon)))
				row.Icon:Show()
			else
				row.Icon:Hide()
			end
			paintMenuRow(row, false)
			row.Check:SetShown(item.checked and true or false)
			W.Color(row.Check, "accent")
			row:ClearAllPoints()
			row:SetHeight(rowH)
			row:SetPoint("TOPLEFT", menu, "TOPLEFT", 1, y)
			row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -1, y)
			row:Show()
			width = max(width, row.Text:GetStringWidth() + (anyIcon and 32 or 12) + 36)
			y = y - rowH
		end
	end
	menu:SetSize(floor(width + 0.5), -y + pad)
	menu:ClearAllPoints()
	menu.psOwner = anchor
	local point, relPoint = opts.point or "TOPRIGHT", opts.relPoint or "BOTTOMRIGHT"
	Anim.Anchor(menu, point, anchor, relPoint, opts.x or 0, opts.y or -4)
	catcher:Show()
	menu:Show()
	Anim.To(menu, "alpha", 0, 1, Anim.FAST, "out")
	Anim.To(menu, "offset", 4, 0, Anim.FAST, "out")
	return menu
end

function W.HideMenu()
	if menu and menu:IsShown() then menu:Hide() end
end

function W.MenuShown(owner)
	return menu and menu:IsShown() and (not owner or menu.psOwner == owner) or false
end

local DROPDOWN_W, DROPDOWN_MIN = 150, 72

local function choicesOf(row)
	local c = row.psChoices
	if type(c) == "function" then return c() or {} end
	return c
end

local function valueOf(row)
	if row.psGet then return row.psGet() end
	return ns.Get(row.psPath)
end

local function choiceText(choices, v)
	for i = 1, #choices do
		if choices[i].value == v then return choices[i].text end
	end
	return tostring(v == nil and "" or v)
end

local DROPDOWN_ARROW = "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up"

local function dropdownRefresh(self)
	self.Button.Label:SetText(choiceText(choicesOf(self), valueOf(self)))
	self:SetHeight(max(rowLeast(self), self.psDetails and self.psLaidH or 0))
	local b = self.Button
	b:SetSize(self.psBoxW or Theme.Metric("dropdownW", DROPDOWN_W), Theme.Metric("dropdownH", 28))
	local bliz = Theme.GameSkin()
	local size = bliz and 22 or Theme.Metric("chevron", 12)
	b.Arrow:SetTexture(bliz and DROPDOWN_ARROW or Theme.Media("chevron-down"))
	b.Arrow:SetTexCoord(0, 1, 0, 1)
	b.Arrow:SetAlpha(1)
	b.Label:SetJustifyH((Theme.Kit() and Theme.Kit().dropdown) and "CENTER" or "LEFT")
	b.Arrow:SetSize(size, size)
	Theme.KitDropArrow(b.Arrow)
	b.Arrow:ClearAllPoints()
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", bliz and (Theme.Kit() and -3 or 0) or -Theme.Metric("chevronInset", 9), 0)
	if bliz then W.Uncolor(b.Arrow); b.Arrow:SetVertexColor(1, 1, 1, 1) else W.Color(b.Arrow, "textDim") end
	if flareRow(self) and Theme.KitDraw and Theme.KITS and Theme.KITS.citadel then
		-- The box: a gold down chevron 10 px in at the right (Blizzard's own chevron), the text
		-- centred 26 px clear of both ends, white
		W.Uncolor(b.Arrow)
		if Theme.KitDraw(b.Arrow, Theme.KITS.citadel, "uitools-icon-chevron-down") then
			b.Arrow:SetSize(12, 12)
			b.Arrow:ClearAllPoints()
			b.Arrow:SetPoint("RIGHT", b, "RIGHT", -10, 0)
			b.Arrow:SetVertexColor(1, 0.82, 0, 1)
		else
			b.Arrow:Show()
		end
		b.Label:ClearAllPoints()
		b.Label:SetPoint("LEFT", b, "LEFT", 26, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -26, 0)
		b.Label:SetJustifyH("CENTER")
		Theme.Font(b.Label, "body")
		W.Uncolor(b.Label)
		b.Label:SetTextColor(1, 1, 1, 1)
	end
	dimRow(self, W.Enabled(self))
end

local function openChoices(self)
	local row = self.psRow
	if W.MenuShown(self) then return W.HideMenu() end
	local items = {}
	local cur = valueOf(row)
	local list = choicesOf(row)
	for i = 1, #list do
		local c = list[i]
		items[i] = { text = c.text, checked = c.value == cur, onClick = function()
			if row.psSet then row.psSet(c.value) else ns.Set(row.psPath, c.value) end
		end }
	end
	W.ShowMenu(self, items, { minWidth = self:GetWidth() })
end

local function widestWord(row)
	local w = 0
	for word in (row.psLabel or ""):gmatch("%S+") do w = max(w, textWidth(row.Label, word)) end
	row.Label:SetText(row.psLabel)
	return w
end

local FLARE_BOX_W, FLARE_BOX_HALF = 200, 150
local function dropdownSpan(row, width)
	local b = row.Button
	if flareRow(row) then
		-- Dropdown row: Blizzard's dropdown box 6 px from the right, 200 px (150 on a half line)
		local bw = max(DROPDOWN_MIN, min(width < 400 and FLARE_BOX_HALF or FLARE_BOX_W, width - 6 - 10 - 12 - math.ceil(widestWord(row))))
		b:SetWidth(bw)
		b:ClearAllPoints()
		b:SetPoint("RIGHT", row, "RIGHT", -6, 0)
		row.psBoxW = bw
		return 6 + bw + 10
	end
	local shown = b.Label:GetText()
	local need = 0
	for _, c in ipairs(choicesOf(row)) do need = max(need, textWidth(b.Label, c.text)) end
	b.Label:SetText(shown or "")
	local desired = max(DROPDOWN_W, math.ceil(need) + 36)
	local room = width - 12 - 10 - 12 - math.ceil(widestWord(row))
	local bw = max(DROPDOWN_MIN, min(desired, room))
	b:SetWidth(bw)
	row.psBoxW = bw
	return 12 + bw + 10
end

function W.Dropdown(parent, label, path, choices, desc, depends, opts)
	local row = settingRow(parent, label, desc)
	row.psChoices = choices
	row.psGet, row.psSet = opts and opts.get, opts and opts.set
	local b = CreateFrame("Button", nil, row)
	b:SetSize(DROPDOWN_W, 28)
	b:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	b.Label = W.Text(b, "label", "text")
	b.Label:SetWordWrap(true)
	b.Label:SetMaxLines(2)
	b.Label:SetPoint("LEFT", b, "LEFT", 10, 0)
	b.Label:SetPoint("RIGHT", b, "RIGHT", -26, 0)
	b.Arrow = b:CreateTexture(nil, "ARTWORK")
	b.Arrow:SetTexture(Theme.Media("chevron-down"))
	b.Arrow:SetSize(12, 12)
	b.Arrow:SetPoint("RIGHT", b, "RIGHT", -9, 0)
	W.Color(b.Arrow, "textDim")
	Theme.Skin(b, "dropdown")
	b.psRow = row
	b:SetScript("OnClick", openChoices)
	row.Button = b
	fitLabel(row, b, dropdownSpan)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if W.Enabled(row) then W.HideMenu(); ns.Set(path, nil) end
			return
		end
		openChoices(b)
	end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	row.Refresh = dropdownRefresh
	return W.Bind(row, path, depends)
end

local function swatchColor(self)
	local c = ns.Get(self.psPath)
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3], true end
	if self.psShown then
		local r, g, b = self.psShown()
		return r, g, b, false
	end
	c = ns.GetDefault(self.psPath)
	if type(c) == "table" then return c[1], c[2], c[3], false end
	return 1, 1, 1, false
end

local function swatchRefresh(self)
	local r, g, b, own = swatchColor(self)
	self.Chip:SetVertexColor(r, g, b, 1)
	self.Note:SetText((not own and self.psSource and self.psSource()) or "")
	dimRow(self, W.Enabled(self))
end

local function openPicker(self)
	if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then return end
	local path = self.psPath
	local r, g, b = swatchColor(self)
	local previous = ns.Get(path)
	local linked = {}
	for i, p in ipairs(self.psLinked or {}) do linked[i] = ns.Get(p) end
	ColorPickerFrame:SetupColorPickerAndShow({
		r = r, g = g, b = b,
		hasOpacity = false,
		swatchFunc = function()
			local nr, ng, nb = ColorPickerFrame:GetColorRGB()
			ns.Set(path, { nr, ng, nb })
		end,
		cancelFunc = function()
			ns.Set(path, previous)
			for i, p in ipairs(self.psLinked or {}) do ns.Set(p, linked[i]) end
		end,
	})
end

W.SwatchColor, W.OpenSwatchPicker = swatchColor, openPicker

function W.Swatch(parent, label, path, desc, opts)
	opts = opts or {}
	local row = settingRow(parent, label, desc)
	row.psShown, row.psSource, row.psLinked = opts.shown, opts.source, opts.linked
	local chip = CreateFrame("Frame", nil, row)
	chip:SetSize(34, 18)
	chip:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	local fillTex = chip:CreateTexture(nil, "ARTWORK")
	fillTex:SetTexture(WHITE)
	fillTex:SetPoint("TOPLEFT", chip, "TOPLEFT", 2, -2)
	fillTex:SetPoint("BOTTOMRIGHT", chip, "BOTTOMRIGHT", -2, 2)
	W.Painter(chip, function(f) Theme.Border(f, Theme.Wash("swatch")) end)
	row.Chip = fillTex
	row.Note = W.Text(row, "small", "textMuted")
	row.Note:SetPoint("RIGHT", chip, "LEFT", -8, 0)
	fitLabel(row, row.Note, function(self) return 12 + 34 + 8 + math.ceil(textWidth(self.Note)) + 10 end)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", function(self, button)
		if not W.Enabled(self) then return end
		if button == "RightButton" then ns.Set(self.psPath, nil) else openPicker(self) end
	end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	row.Refresh = swatchRefresh
	return W.Bind(row, path)
end

---------------------------------------------------------------------------
-- A read-only value row (status pages): label left, value right.
---------------------------------------------------------------------------

function W.InfoRow(parent, label, desc)
	local row = settingRow(parent, label, desc)
	row.Value = W.Text(row, "label", "textDim")
	row.Value:SetJustifyH("RIGHT")
	row.Value:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	fitLabel(row, row.Value, function(self) return 12 + math.ceil(textWidth(self.Value)) + 10 end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	return row
end

local function actionRowRefresh(self)
	local on = W.Enabled(self)
	dimRow(self, on)
	if on then self.Button:Enable() else self.Button:Disable() end
end

function W.ActionRow(parent, label, desc, text, onClick, opts)
	opts = opts or {}
	local row = settingRow(parent, label, desc)
	local b = W.Button(row, text, function() if W.Enabled(row) then onClick(row) end end,
		{ icon = opts.icon, danger = opts.danger })
	b:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	row.Button = b
	fitLabel(row, b, function(self) return 12 + math.ceil(self.Button:GetWidth()) + 10 end)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", hideTip)
	row.Refresh = actionRowRefresh
	return row
end

local TILE_H, TILE_PAD = 60, 13

function W.ActionTile(parent, icon, title, desc, onClick, opts)
	opts = opts or {}
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(TILE_H)
	Theme.Skin(b, "tile")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetTexture(Theme.Media(icon))
	b.Icon:SetSize(18, 18)
	b.Icon:SetPoint("LEFT", b, "LEFT", 16, 0)
	W.Color(b.Icon, opts.danger and "danger" or "accent")
	b.Title = W.Text(b, "body", "text")
	b.Title:SetWordWrap(true)
	b.Title:SetPoint("TOPLEFT", b, "TOPLEFT", 48, -TILE_PAD)
	b.Title:SetPoint("TOPRIGHT", b, "TOPRIGHT", -12, -TILE_PAD)
	b.Title:SetText(title)
	b.Desc = W.Text(b, "small", "textMuted")
	b.Desc:SetWordWrap(true)
	b.Desc:SetPoint("TOPLEFT", b.Title, "BOTTOMLEFT", 0, -5)
	b.Desc:SetPoint("TOPRIGHT", b.Title, "BOTTOMRIGHT", 0, -5)
	b.Desc:SetText(desc or "")
	b.psTitle = title
	b.psSetText = function(self, text)
		self.Title:SetText(text)
		W.Color(self.Title, text == self.psTitle and "text" or "danger")
	end
	if opts.confirm then
		W.Confirm(b, title, onClick)
	else
		b:SetScript("OnClick", onClick)
	end
	return b
end

function W.LayoutTile(b, width)
	b:SetWidth(width)
	local tw = max(1, width - 48 - 12)
	b.Title:SetWidth(tw)
	b.Desc:SetWidth(tw)
	local titleH = b.Title:GetStringHeight()
	if b.psConfirmText then
		local shown = b.Title:GetText()
		b.Title:SetText(L["Click again to confirm"])
		titleH = max(titleH, b.Title:GetStringHeight())
		b.Title:SetText(shown)
	end
	local descH = (b.Desc:GetText() or "") ~= "" and (5 + b.Desc:GetStringHeight()) or 0
	local h = max(TILE_H, math.ceil(TILE_PAD + titleH + descH + TILE_PAD))
	b:SetHeight(h)
	return h
end

---------------------------------------------------------------------------
-- Search box
---------------------------------------------------------------------------

local PLACEHOLDER_X, PLACEHOLDER_PAD = 30, 10

local function fitPlaceholder(e)
	local ph, list = e.Placeholder, e.psPlaceholders
	if not list then return end
	local room = floor(e:GetWidth() - PLACEHOLDER_X - PLACEHOLDER_PAD)
	for i, text in ipairs(list) do
		ph:SetWidth(0)
		ph:SetText(text)
		if i == #list or room <= 0 or ph:GetStringWidth() <= room then break end
	end
	if room > 0 then ph:SetWidth(room) end
end

function W.SetSearchPlaceholder(e, placeholder)
	e.psPlaceholders = type(placeholder) == "table" and placeholder or { placeholder or L["Search"] }
	fitPlaceholder(e)
end

function W.SearchBox(parent, placeholder, onChange)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetHeight(30)
	e:SetAutoFocus(false)
	e:SetTextInsets(30, 26, 0, 0)
	Theme.Font(e, "label")
	W.Color(e, "text")
	local deco = CreateFrame("Frame", nil, e)
	deco:SetAllPoints(e)
	e.Icon = deco:CreateTexture(nil, "ARTWORK")
	e.Icon:SetTexture(Theme.Media("search"))
	e.Icon:SetSize(13, 13)
	e.Icon:SetPoint("LEFT", e, "LEFT", 10, 0)
	W.Color(e.Icon, "textMuted")
	W.Painter(e.Icon, function(t)
		local kit = Theme.Kit()
		if kit and kit.searchIcon and Theme.KitDraw(t, kit, kit.searchIcon) then
			t:SetSize(14, 14)
		else
			t:SetTexture(Theme.Media("search"))
			t:SetTexCoord(0, 1, 0, 1)
			t:SetSize(13, 13)
			t:SetVertexColor(Theme.Color("textMuted"))
		end
	end)
	e.Placeholder = W.Text(deco, "label", "textMuted")
	e.Placeholder:SetPoint("LEFT", e, "LEFT", PLACEHOLDER_X, 0)
	W.SetSearchPlaceholder(e, placeholder)
	e:HookScript("OnSizeChanged", fitPlaceholder)
	W.Painter(e.Placeholder, function() fitPlaceholder(e) end)
	e.Clear = W.IconButton(e, "close", 20, nil, function()
		e:SetText("")
		e:ClearFocus()
		if onChange then onChange("") end
	end)
	e.Clear:SetPoint("RIGHT", e, "RIGHT", -4, 0)
	e.Clear:Hide()
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		self.Placeholder:SetShown(text == "")
		self.Clear:SetShown(text ~= "")
		if onChange then onChange(text) end
	end)
	return e
end

function W.CopyBox(parent, opts)
	opts = opts or {}
	local e = CreateFrame("EditBox", nil, parent)
	local lines = opts.lines or 1
	e:SetAutoFocus(false)
	Theme.Font(e, "label")
	W.Color(e, "text")
	if lines > 1 then
		e:SetMultiLine(true)
		e:SetHeight(lines * 16 + 16)
		e:SetTextInsets(10, 10, 8, 8)
	else
		e:SetHeight(30)
		e:SetTextInsets(10, 10, 0, 0)
	end
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self)
		Theme.SetFocused(self, true)
		self:HighlightText()
	end)
	e:SetScript("OnEditFocusLost", function(self)
		Theme.SetFocused(self, false)
		self:HighlightText(0, 0)
	end)
	e:SetScript("OnMouseUp", function(self) self:SetFocus(); self:HighlightText() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, userInput)
		if userInput and self:GetText() ~= self.psText then
			self:SetText(self.psText or "")
			self:HighlightText()
		end
	end)
	return e
end

function W.SetCopyText(e, text)
	e.psText = text or ""
	e:SetText(e.psText)
	e:SetCursorPosition(0)
end

local function scrollUpdate(sf)
	local view = sf.psView or sf:GetHeight()
	local content = sf.psContent or 0
	local range = max(0, content - view)
	local cur = min(range, max(0, sf:GetVerticalScroll()))
	if cur ~= sf:GetVerticalScroll() then sf:SetVerticalScroll(cur) end
	local bar = sf.Bar
	if range <= 0 or view <= 0 then
		bar:Hide()
		return
	end
	bar:Show()
	local inset = bar.psInset or 0
	local track = max(1, view - 2 * inset)
	local h = max(24, track * view / content)
	bar.Thumb:SetHeight(h)
	bar.Thumb:ClearAllPoints()
	bar.Thumb:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, -(inset + (track - h) * (cur / range)))
end

local function scrollDrag(bar)
	local sf = bar.psScroll
	local _, y = GetCursorPosition()
	local scale = bar:GetEffectiveScale()
	local view = sf.psView or sf:GetHeight()
	local range = max(0, (sf.psContent or 0) - view)
	local h = bar.Thumb:GetHeight()
	local track = view - 2 * (bar.psInset or 0)
	if track - h <= 0 then return end
	local dy = (bar.psStartY - y / scale)
	sf:SetVerticalScroll(min(range, max(0, bar.psStartScroll + dy * range / (track - h))))
	scrollUpdate(sf)
end

function W.Scroll(parent)
	local sf = CreateFrame("ScrollFrame", nil, parent)
	local child = CreateFrame("Frame", nil, sf)
	child:SetSize(1, 1)
	sf:SetScrollChild(child)
	sf.Child = child
	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(self:GetVerticalScroll() - delta * 60)
		scrollUpdate(self)
	end)
	sf:SetScript("OnSizeChanged", scrollUpdate)
	local bar = CreateFrame("Button", nil, sf)
	bar:SetWidth(8)
	-- (5 in: the game scrollbar's arrows, wider than its track, stay inside the frame)
	bar:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -5, -4)   -- (clear of the box's top and bottom edges)
	bar:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -5, 4)
	bar.Thumb = bar:CreateTexture(nil, "OVERLAY")
	bar.Thumb:SetTexture(WHITE)
	bar.Thumb:SetWidth(3)
	bar.psScroll = sf
	bar.psThumb = bar.Thumb
	bar:SetScript("OnMouseDown", function(self)
		local _, y = GetCursorPosition()
		self.psStartY = y / self:GetEffectiveScale()
		self.psStartScroll = sf:GetVerticalScroll()
		self:SetScript("OnUpdate", ns.Safe(scrollDrag))
	end)
	bar:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
	bar:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
	bar:SetScript("OnEnter", function(self) if not Theme.Kit() then self.Thumb:SetWidth(5) end end)
	bar:SetScript("OnLeave", function(self) if not Theme.Kit() then self.Thumb:SetWidth(3) end end)
	bar:Hide()
	sf.Bar = bar
	Theme.Skin(bar, "scrollbar")
	return sf
end

-- the bar's distance from the scroll area's right edge (5 by default)
function W.ScrollBarInset(sf, right)
	local bar = sf and sf.Bar
	if not bar then return end
	bar:ClearAllPoints()
	bar:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -right, -4)
	bar:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -right, 4)
end

function W.SetScrollContent(sf, contentHeight, viewHeight)
	sf.psContent = contentHeight
	sf.psView = viewHeight
	sf.Child:SetHeight(max(1, contentHeight))
	scrollUpdate(sf)
end

function W.ScrollTo(sf, offset)
	sf:SetVerticalScroll(max(0, offset or 0))
	scrollUpdate(sf)
end

function W.AccentHi()
	local r, g, b = Theme.Accent()
	return r + (1 - r) * 0.4, g + (1 - g) * 0.4, b + (1 - b) * 0.4
end

local RIM_EDGE, RIM_MID, RIM_HI = 0, 0.18, 0.9
local RIM_OUTER = 0.22
local THROW_H, THROW_A = 110, 0.1

local function gradient(t, r1, g1, b1, a1, r2, g2, b2, a2)
	if t.SetGradient and CreateColor then
		t:SetVertexColor(1, 1, 1, 1)
		t:SetGradient("HORIZONTAL", CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
	else
		t:SetVertexColor(r2, g2, b2, (a1 + a2) / 2)
	end
end
W.Gradient = gradient

local function layoutRim(rim)
	local w = rim.psOwner:GetWidth() or 0
	if w <= 0 then return end
	local inner = w * (0.5 - RIM_OUTER)
	rim.parts[2]:SetWidth(inner)
	rim.parts[3]:SetWidth(inner)
	local tw = rim.psWidth or w * 0.6
	local th = rim.psHeight or THROW_H
	rim:SetHeight(th)
	rim.Throw:SetSize(tw, th)
	rim.Throw:ClearAllPoints()
	rim.Throw:SetPoint("TOP", rim, "TOP", rim.psOffset or 0, 0)
end

local function paintRim(rim)
	local on = Theme.SkinKey() == "nolvus" and not rim.psOwner.psBare
	rim:SetShown(on)
	if not on then return end
	local px = Theme.Pixel(rim)
	local r, g, b = Theme.Accent()
	local hr, hg, hb = W.AccentHi()
	local p = rim.parts
	for i = 1, 4 do p[i]:SetHeight(px) end
	gradient(p[1], r, g, b, RIM_EDGE, r, g, b, RIM_MID)
	gradient(p[2], r, g, b, RIM_MID, hr, hg, hb, RIM_HI)
	gradient(p[3], hr, hg, hb, RIM_HI, r, g, b, RIM_MID)
	gradient(p[4], r, g, b, RIM_MID, r, g, b, RIM_EDGE)
	rim.Throw:SetVertexColor(hr, hg, hb, THROW_A)
	layoutRim(rim)
end

function W.Rim(frame, opts)
	opts = opts or {}
	local rim = rawget(frame, "psRim")
	if rim then
		rim.psWidth, rim.psOffset, rim.psHeight = opts.width, opts.offset, opts.height
		paintRim(rim)
		return rim
	end
	rim = CreateFrame("Frame", nil, frame)
	rim:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
	rim:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	rim:SetHeight(opts.height or THROW_H)
	rim:SetFrameLevel(frame:GetFrameLevel() + 30)
	rim.psOwner, rim.psWidth, rim.psOffset, rim.psHeight = frame, opts.width, opts.offset, opts.height
	local p = {}
	for i = 1, 4 do
		p[i] = rim:CreateTexture(nil, "OVERLAY", nil, 7)
		p[i]:SetTexture(WHITE)
	end
	p[2]:SetPoint("TOPRIGHT", rim, "TOP", 0, 0)
	p[3]:SetPoint("TOPLEFT", rim, "TOP", 0, 0)
	p[1]:SetPoint("TOPLEFT", rim, "TOPLEFT", 0, 0)
	p[1]:SetPoint("TOPRIGHT", p[2], "TOPLEFT", 0, 0)
	p[4]:SetPoint("TOPLEFT", p[3], "TOPRIGHT", 0, 0)
	p[4]:SetPoint("TOPRIGHT", rim, "TOPRIGHT", 0, 0)
	rim.parts = p
	rim.Throw = rim:CreateTexture(nil, "OVERLAY", nil, 6)
	rim.Throw:SetTexture(Theme.Media("glow"))
	rim.Throw:SetTexCoord(0, 1, 0.5, 1)
	frame.psRim = rim
	frame:HookScript("OnSizeChanged", function() layoutRim(rim) end)
	W.Painter(rim, paintRim)
	return rim
end

function W.LayoutRim(frame)
	local rim = rawget(frame, "psRim")
	if rim then layoutRim(rim) end
end

function W.Haze(parent, opts)
	opts = opts or {}
	local t = parent:CreateTexture(nil, opts.layer or "BACKGROUND", nil, opts.sub or -4)
	t:SetTexture(Theme.Media("glow"))
	t:SetTexCoord(0, 1, 0.5, 1)
	t:SetPoint("TOP", parent, "TOP", opts.offset or 0, 0)
	W.Painter(t, function(tex)
		local w = opts.width or (parent:GetWidth() or 0) * 0.8
		tex:SetSize(math.max(1, w), opts.height or 120)
		tex:SetVertexColor(Theme.Color("haze"))
		tex:SetShown((not tex.psHide) and Theme.SkinKey() == "nolvus" and Theme.ShowsBand())
	end)
	return t
end

local modal
local MODAL_W, MODAL_PAD, MODAL_FOOT, MODAL_SCRIM = 400, 24, 54, 0.55

function W.HideModal()
	if modal and modal:IsShown() then modal:Hide() end
end

-- Dialog for the game-kit skin: 360 wide at the top of the screen, the
-- tooltip border on near-black, Blizzard's alert mark, the question centred in white GameFontHighlight,
-- UIPanelButtonTemplate answers 130 x 24, 12 apart, centred under it
local flareDlg
local FD_W, FD_PAD, FD_BW, FD_BH, FD_GAP = FS.DIALOG_W, FS.DIALOG_PAD, FS.DIALOG_BUTTON_W, FS.DIALOG_BUTTON_H, FS.DIALOG_BUTTON_GAP
local function flareAnswer(accept)
	local spec = flareDlg.psSpec
	flareDlg.psSpec = nil
	flareDlg:Hide()
	if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
	local fn = spec and (accept and spec.onAccept or (not accept and spec.onCancel))
	if fn then fn() end
end
local function buildFlareDialog()
	local f = CreateFrame("Frame", "NolvusDialog", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetWidth(FD_W)
	f:SetPoint("TOP", UIParent, "TOP", 0, -FS.DIALOG_TOP)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
		f:SetBackdropColor(FS.DIALOG_BG[1], FS.DIALOG_BG[2], FS.DIALOG_BG[3], FS.DIALOG_BG[4])
		f:SetBackdropBorderColor(0.60, 0.45, 0.25, 1)
	end
	f:Hide()
	f.Alert = f:CreateTexture(nil, "ARTWORK")
	f.Alert:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
	f.Alert:SetSize(32, 32)
	f.Alert:SetPoint("TOPLEFT", FD_PAD, -FD_PAD + 4)
	f.Title = W.Flare.Text(f, "GameFontNormal", "CENTER")
	f.Text = W.Flare.Text(f, "GameFontHighlight", "CENTER")
	f.Text:SetSpacing(2)
	f.Button1 = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.Button1:SetSize(FD_BW, FD_BH)
	f.Button1:SetScript("OnClick", function() flareAnswer(true) end)
	f.Button2 = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	f.Button2:SetSize(FD_BW, FD_BH)
	f.Button2:SetScript("OnClick", function() flareAnswer(false) end)
	f:EnableKeyboard(true)
	f:SetScript("OnKeyDown", function(self, key)
		local esc = key == "ESCAPE"
		if self.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
			self:SetPropagateKeyboardInput(not esc)
		end
		if esc then flareAnswer(false) end
	end)
	flareDlg = f
end
local function flareDialog(spec)
	if not flareDlg then buildFlareDialog() end
	W.HideMenu()
	local f = flareDlg
	f.psSpec = spec
	local alert = spec.danger and 20 or 0
	local side = 2 * (FD_PAD + alert)
	local width = math.max(FD_W, side + 2 * FD_BW + FD_GAP)
	f:SetWidth(width)
	f.Alert:SetShown(spec.danger and true or false)
	f.Title:ClearAllPoints()
	f.Title:SetPoint("TOP", f, "TOP", alert, -FD_PAD)
	f.Title:SetWidth(width - side)
	f.Title:SetText(spec.title or "")
	local h = FD_PAD
	if (spec.title or "") ~= "" then h = h + f.Title:GetStringHeight() + 8; f.Title:Show() else f.Title:Hide() end
	f.Text:ClearAllPoints()
	f.Text:SetPoint("TOP", f, "TOP", alert, -h)
	f.Text:SetWidth(width - side)
	f.Text:SetText(spec.text or "")
	if (spec.text or "") ~= "" then h = h + f.Text:GetStringHeight(); f.Text:Show() else f.Text:Hide() end
	f.Button1:SetText(spec.action or L["OK"])
	f.Button2:SetText(spec.cancel or L["Cancel"])
	f.Button1:ClearAllPoints()
	f.Button1:SetPoint("TOP", f, "TOP", alert - (FD_BW + FD_GAP) / 2, -h - 16)
	f.Button2:ClearAllPoints()
	f.Button2:SetPoint("LEFT", f.Button1, "RIGHT", FD_GAP, 0)
	f:SetHeight(h + 16 + FD_BH + FD_PAD)
	f:Show()
	f:Raise()
	return f
end

function W.ModalShown()
	return (modal ~= nil and modal:IsShown()) or (flareDlg ~= nil and flareDlg:IsShown()) or false
end

local function closeModal(accept)
	local spec = modal.psSpec
	modal:Hide()
	local fn = spec and (accept and spec.onAccept or (not accept and spec.onCancel))
	if fn then fn() end
end

local function buildModal()
	local s = CreateFrame("Button", "NolvusModal", UIParent)
	s:SetAllPoints(UIParent)
	s:SetFrameStrata("FULLSCREEN_DIALOG")
	s:EnableMouse(true)
	s:Hide()
	s.Scrim = W.Fill(s, "scrim", "BACKGROUND")
	s.Scrim:SetAlpha(MODAL_SCRIM)
	s:SetScript("OnClick", function() closeModal(false) end)
	local box = CreateFrame("Frame", nil, s)
	box:SetWidth(MODAL_W)
	box:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	box:EnableMouse(true)
	W.Painter(box, function(f)
		local d = rawget(f, "Ground") or W.Fill(f, "bg", "BACKGROUND")
		f.Ground = d
		local r, g, b = Theme.Color("bg")
		d:SetVertexColor(r, g, b, 1)
		Theme.Border(f, Theme.Wash("border"))
	end)
	s.Box = box
	box.Icon = W.Tex(box, "ARTWORK")
	box.Icon:SetSize(16, 16)
	box.Title = W.Text(box, "title", "text")
	box.Text = W.Text(box, "note", "textDim")
	box.Text:SetWordWrap(true)
	box.Text:SetSpacing(3)
	box.Text:SetJustifyV("TOP")
	box.Text:SetWidth(MODAL_W - 2 * MODAL_PAD)
	local foot = CreateFrame("Frame", nil, box)
	foot:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(MODAL_FOOT)
	W.Fill(foot, "footer")
	local rule = W.Divider(foot)
	rule:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	rule:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	box.Foot = foot
	box.Action = W.Button(foot, "", function() closeModal(true) end)
	box.Action:SetPoint("RIGHT", foot, "RIGHT", -16, 0)
	box.Cancel = W.Button(foot, L["Cancel"], function() closeModal(false) end)
	box.Cancel:SetPoint("RIGHT", box.Action, "LEFT", -8, 0)
	W.Rim(box, { width = MODAL_W * 0.7 })
	box:EnableKeyboard(true)
	box:SetScript("OnKeyDown", function(self, key)
		local esc = key == "ESCAPE"
		if self.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
			self:SetPropagateKeyboardInput(not esc)
		end
		if esc then closeModal(false) end
	end)
	s:HookScript("OnShow", function(self) Anim.To(self, "alpha", 0, 1, Anim.FAST, "out") end)
	modal = s
end

function W.Modal(spec)
	if Theme.Kit() and W.Flare then return flareDialog(spec) end
	if not modal then buildModal() end
	W.HideMenu()
	local box = modal.Box
	modal.psSpec = spec
	local x = MODAL_PAD
	box.Icon:SetShown(spec.icon ~= nil)
	if spec.icon then
		box.Icon:SetTexture(Theme.Media(spec.icon))
		W.Color(box.Icon, spec.danger and "danger" or "accent")
		box.Icon:ClearAllPoints()
		box.Icon:SetPoint("TOPLEFT", box, "TOPLEFT", MODAL_PAD, -(MODAL_PAD + 2))
		x = x + 16 + 10
	end
	box.Title:ClearAllPoints()
	box.Title:SetPoint("TOPLEFT", box, "TOPLEFT", x, -MODAL_PAD)
	box.Title:SetPoint("RIGHT", box, "RIGHT", -MODAL_PAD, 0)
	box.Title:SetText(spec.title or "")
	if box.Icon:IsShown() then
		box.Icon:ClearAllPoints()
		box.Icon:SetPoint("RIGHT", box.Title, "LEFT", -10, 0)
		box.Icon:SetPoint("TOP", box.Title, "TOP", 0, 0)
	end
	local th = math.ceil(box.Title:GetStringHeight())
	box.Text:ClearAllPoints()
	box.Text:SetPoint("TOPLEFT", box, "TOPLEFT", MODAL_PAD, -(MODAL_PAD + th + 8))
	box.Text:SetText(spec.text or "")
	box.Text:SetShown((spec.text or "") ~= "")
	local body = box.Text:IsShown() and math.ceil(box.Text:GetStringHeight()) + 8 or 0
	box:SetHeight(MODAL_PAD + th + body + 20 + MODAL_FOOT)
	local a = box.Action
	a.psDanger, a.psPrimary = spec.danger and true or false, not spec.danger
	W.SetButtonText(a, spec.action or L["OK"])
	W.RepaintButton(a)
	W.SetButtonText(box.Cancel, spec.cancel or L["Cancel"])
	modal:Show()
	modal:Raise()
	return modal
end

---------------------------------------------------------------------------
-- The shell
---------------------------------------------------------------------------

local HOUSE_SHELL = {
	width = 960, height = 700, sidebar = 240, header = 140, tabs = 32, footer = 48, pad = 24,
	side = 24,
	top = 152,
	rail = 88,
	brand = 69,
	foot = 23,
}
local SHELL_METRIC = { width = "shellW", height = "shellH", sidebar = "shellSidebar", header = "shellHeader",
	tabs = "shellTabs", footer = "shellFooter", pad = "shellPad" }
local SHELL = setmetatable({}, {
	__index = function(_, k)
		if k == "top" then
			return Theme.Metric("shellHeader", HOUSE_SHELL.header) + Theme.Metric("shellTabs", HOUSE_SHELL.tabs)
		end
		local m = SHELL_METRIC[k]
		if m then return Theme.Metric(m, HOUSE_SHELL[k]) end
		return HOUSE_SHELL[k]
	end,
})
W.SHELL = SHELL

function W.AddonMemory()
	if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return nil end
	local ok = pcall(UpdateAddOnMemoryUsage)
	if not ok then return nil end
	local ok2, kb = pcall(GetAddOnMemoryUsage, ADDON)
	if ok2 and type(kb) == "number" then return kb end
	return nil
end

local function statusText()
	return L["Version"] .. " " .. tostring(ns.version or "dev")
end

function W.SetStageChip(c)
	if not ns.stage then
		c:Hide()
		return 0
	end
	return W.SetChip(c, L[ns.stage], "warning")
end

function W.ShellStatus(f)
	local status = f.Status
	local room = (f.psSidebar or SHELL.sidebar) - SHELL.side * 2
	local mark = rawget(f, "Discord")
	if mark and mark:IsShown() then
		room = room - mark:GetWidth() - 8
	end
	local chip = W.SetStageChip(f.Stage)
	local look = W.ShellLook and W.ShellLook(f)
	if look and look.band then
		-- the game-kit window: no pill; a small plain "Alpha 1.2.3" under the bottom bar's last row
		f.Stage:Hide()
		status:SetWidth(0)
		status:SetText((ns.stage and (L[ns.stage] .. " ") or "") .. tostring(ns.version or "dev"))
		if textWidth(status, status:GetText()) > room then status:SetWidth(math.max(room, 1)) end
		if f.PlaceDock then f.PlaceDock() end
		return
	elseif f.Stage:GetParent() ~= f.Dock then
		f.Stage:SetParent(f.Dock)
		f.Stage:SetScale(1)
		f.Stage:ClearAllPoints()
		f.Stage:SetPoint("LEFT", f.Status, "RIGHT", 8, 0)
	end
	if chip > 0 then room = room - chip - 8 end
	status:SetWidth(0)
	local text = statusText()
	if textWidth(status, text) > room then text = tostring(ns.version or "dev") end
	if textWidth(status, text) > room then status:SetWidth(math.max(room, 1)) end
	if f.PlaceDock then f.PlaceDock() end
end

local NAV_ROW = 36
local function navButton(f, i)
	local b = f.navButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.NavScroll.Child)
	b.psShell = f
	b:SetHeight(NAV_ROW)
	hoverTexture(b)
	b.Selected = b:CreateTexture(nil, "BACKGROUND")
	b.Selected:SetTexture(WHITE)
	b.Selected:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Selected:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	W.Painter(b.Selected, function(t)
		local w = (f.psSidebar or SHELL.sidebar) - 1
		if Theme.SkinKey() == "nolvus" then
			local r, g, bb = Theme.Accent()
			t:SetWidth(w * 0.85)
			gradient(t, r, g, bb, 0.12, r, g, bb, 0)
		else
			t:SetWidth(w)
			if t.SetGradient and CreateColor then
				local r, g, bb, a = Theme.Wash("selected")
				t:SetGradient("HORIZONTAL", CreateColor(r, g, bb, a), CreateColor(r, g, bb, a))
			else
				t:SetVertexColor(Theme.Wash("selected"))
			end
		end
	end)
	b.Bar = b:CreateTexture(nil, "ARTWORK")
	b.Bar:SetTexture(WHITE)
	b.Bar:SetWidth(2)
	b.Bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	W.Color(b.Bar, "accent")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(16, 16)
	b.Icon:SetPoint("LEFT", b, "LEFT", SHELL.side, 0)
	b.Label = W.Text(b, "body", "textDim")
	b.Label:SetWordWrap(true)
	b.Label:SetMaxLines(2)
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 12, 0)
	b.Count = W.Text(b, "number", "textMuted")
	b.Count:SetJustifyH("RIGHT")
	b.Count:SetPoint("RIGHT", b, "RIGHT", -SHELL.side, 0)
	b.Dot = b:CreateTexture(nil, "ARTWORK")
	b.Dot:SetTexture(Theme.Media("circle"))
	b.Dot:SetSize(6, 6)
	b.Dot:SetPoint("RIGHT", b, "RIGHT", -SHELL.side, 0)
	W.Color(b.Dot, "warning")
	b.Dot:Hide()
	b:SetScript("OnClick", function(self)
		if self.psOnClick then
			self.psOnClick(self.psKey)
		elseif self.psHeading then
			return
		elseif f.psOnNav then
			f.psOnNav(self.psKey)
		end
	end)
	f.navButtons[i] = b
	return b
end

local NAV_SEP = 17

local NAV_INDENT = 18
local NAV_HEAD_H = 22

local function navRow(b, item, on)
	b.psKey = item.key
	b.psOnClick = item.onClick
	local empty = item.count == 0
	local indent = item.indent and NAV_INDENT or 0
	b.Icon:SetTexture(Theme.Media(item.icon or "compact"))
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("LEFT", b, "LEFT", SHELL.side + indent, 0)
	b.Count:SetText(item.count or "")
	b.Count:SetShown(item.count ~= nil and not empty)
	b.Dot:SetShown(item.dot and true or false)
	if item.dot then b.Count:Hide() end
	b.Selected:SetShown(on)
	b.Bar:SetShown(on)
	local shell = rawget(b, "psShell")
	local settings = shell and rawget(shell, "psInfoWanted") and rawget(shell, "psChrome")
	local kit0 = Theme.Kit()
	if settings and not (kit0 and kit0.navPlate) then
		Theme.KitRowLit(b, false, "navLit", 10)
		if Theme.KitNavPlate(b, on, 6) then
			b.Selected:Hide()
			b.Bar:Hide()
		end
	elseif Theme.KitRowLit(b, on, "navLit", 10) then
		b.Selected:Hide()
		b.Bar:Hide()
	end
	W.Color(b.Label, on and "text" or (empty and "textMuted" or "navRest"))
	W.Color(b.Icon, on and "accent" or (empty and "textMuted" or "textDim"))
	local gameIcon = item.gameIcon and not item.heading
	if settings and not W.DarkInk() then
		W.Uncolor(b.Label)
		if on then b.Label:SetTextColor(1, 0.84, 0.5, 1)
		elseif empty then b.Label:SetTextColor(0.5, 0.5, 0.5, 1)
		else b.Label:SetTextColor(0.9, 0.87, 0.8, 1) end
	end
	b:SetAlpha((empty and not on) and 0.55 or 1)
	b.psEmpty = empty
	b.psHeading = item.heading and true or false
	b.Icon:SetShown(not item.heading)
	local kit = Theme.Kit()
	local ringed = gameIcon and not item.heading
	b.psOn, b.psGameIconOn = on, gameIcon
	if ringed and not rawget(b, "Ring") then
		b.Disc = b:CreateTexture(nil, "ARTWORK", nil, -2)
		b.Disc:SetTexture(Theme.Media("circle"))
		b.Ring = b:CreateTexture(nil, "OVERLAY", nil, 1)
	end
	-- a game icon (Interface\Icons) cropped to a circle under the bronze ring
	if gameIcon and not rawget(b, "IconMask") and b.CreateMaskTexture then
		b.IconMask = b:CreateMaskTexture()
		b.IconMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		b.IconMask:SetAllPoints(b.Icon)
	end
	local mask = rawget(b, "IconMask")
	if mask and (b.psMasked and true or false) ~= (gameIcon and true or false) then
		if gameIcon then b.Icon:AddMaskTexture(mask) else b.Icon:RemoveMaskTexture(mask) end
		b.psMasked = gameIcon and true or nil
	end
	if gameIcon then
		W.Uncolor(b.Icon)
		b.Icon:SetTexture(item.gameIcon)
		b.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.Icon:SetVertexColor(1, 1, 1, 1)
		b.Icon:SetDesaturated(empty and not on)
	else
		b.Icon:SetTexCoord(0, 1, 0, 1)
		b.Icon:SetDesaturated(false)
	end
	if rawget(b, "Ring") then
		b.Ring:SetShown(ringed and true or false)
		b.Disc:SetShown((ringed and not gameIcon) and true or false)
		if ringed then
			Theme.KitDraw(b.Ring, Theme.KITS.citadel, "talents-node-circle-gray")
			if on then b.Ring:SetVertexColor(1, 0.84, 0.5, 1) else b.Ring:SetVertexColor(0.8, 0.6, 0.34, 1) end
			b.Ring:SetSize(gameIcon and 28 or 26, gameIcon and 28 or 26)
			b.Ring:ClearAllPoints()
			b.Ring:SetPoint("CENTER", b.Icon, "CENTER", 0, 0)
			b.Disc:SetVertexColor(0.08, 0.06, 0.04, 1)
			b.Disc:SetSize(20, 20)
			b.Disc:ClearAllPoints()
			b.Disc:SetPoint("CENTER", b.Icon, "CENTER", 0, 0)
		end
	end
	if gameIcon then b.Icon:SetSize(24, 24) else b.Icon:SetSize(ringed and 12 or 16, ringed and 12 or 16) end
	b.Label:ClearAllPoints()
	if item.heading then
		b:SetHeight(NAV_HEAD_H)
		Theme.Font(b.Label, "caption")
		local text = item.label or ""
		b.Label:SetText((kit and kit.plainHeadings) and text or text:upper())
		b.Label:SetPoint("LEFT", b, "LEFT", SHELL.side, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -(SHELL.side + (item.group and 16 or 0)), 0)
		W.Color(b.Label, "textMuted")
		b:SetAlpha(1)
		b.Selected:Hide()
		b.Bar:Hide()
		if item.onClick then b:Enable() else b:Disable() end
	else
		b:SetHeight(NAV_ROW)
		Theme.Font(b.Label, "body")
		b.Label:SetText(item.label)
		local reserve = b.Dot:IsShown() and 6 + 8 or b.Count:IsShown() and math.ceil(textWidth(b.Count)) + 8 or 0
		b.Label:SetPoint("LEFT", b.Icon, "RIGHT", gameIcon and 10 or 12, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -(SHELL.side + reserve), 0)
		b:Enable()
	end
	if kit and kit.look == "citadel" then W.FlareNavRow(b, item, on, gameIcon, empty) end
end

-- The list, laid out with the game's own pieces: 30 px rows 6 px in from the box, the
-- round game icon (24 px in its bronze ring) 10 px in, the name 36 px in; small bronze-grey group
-- names with 20 px above them; the open page gold, the others warm white.
-- (the heading row: the 30 px group step plus its 8 px label inset)
local FLARE_NAV_H, FLARE_HEAD_H, FLARE_X, FLARE_ICON = FS.NAV_H, FS.NAV_GROUP_STEP + FS.NAV_GROUP_X, FS.NAV_X, FS.NAV_RING_ICON
function W.FlareNavRow(b, item, on, gameIcon, empty)
	local indent = item.indent and 14 or 0
	if item.heading then
		b:SetHeight(FLARE_HEAD_H)
		W.Uncolor(b.Label)
		Theme.Font(b.Label, "caption")
		b.Label:SetText(item.label or "")
		b.Label:ClearAllPoints()
		b.Label:SetPoint("TOPLEFT", b, "TOPLEFT", FLARE_X + FS.NAV_GROUP_X, -(FS.NAV_GROUP_Y + FS.NAV_GROUP_X))
		b.Label:SetPoint("RIGHT", b, "RIGHT", -(FLARE_X + FS.NAV_GROUP_X), 0)
		b.Label:SetTextColor(FS.NAV_GROUP_COLOR[1], FS.NAV_GROUP_COLOR[2], FS.NAV_GROUP_COLOR[3], 1)
		Theme.KitRowLit(b, false, "navLit", FLARE_X)
		if rawget(b, "NewBadge") then b.NewBadge:Hide() end
		b.psNewW = 0
		return
	end
	b:SetHeight(FLARE_NAV_H)
	if W.NavNewBadge then W.NavNewBadge(b, item) end
	Theme.KitRowLit(b, on, "navLit", FLARE_X)
	if rawget(b, "Selected") then b.Selected:Hide() end
	if rawget(b, "Bar") then b.Bar:Hide() end
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("LEFT", b, "LEFT", FLARE_X + FS.NAV_ICON_X + indent, 0)
	-- only the game's own icons in the list: a row without one shows its name alone
	b.Icon:SetShown(gameIcon and true or false)
	if gameIcon then
		b.Icon:SetSize(FLARE_ICON, FLARE_ICON)
		if rawget(b, "Ring") then
			b.Ring:SetSize(FLARE_ICON + 2, FLARE_ICON + 2)
			b.Ring:SetVertexColor(FS.RING_TINT[1], FS.RING_TINT[2], FS.RING_TINT[3], 1)
		end
	else
		b.Icon:SetSize(16, 16)
	end
	local toggle = item.header and 24 or 0
	b.Label:ClearAllPoints()
	b.Label:SetPoint("LEFT", b, "LEFT", FLARE_X + (gameIcon and FS.NAV_TEXT_X or 12) + indent, 0)
	b.Label:SetPoint("RIGHT", b, "RIGHT", -(FLARE_X + FS.NAV_RIGHT + toggle + (rawget(b, "psNewW") or 0)
		+ ((b.Count:IsShown() and math.ceil(textWidth(b.Count)) + 8) or (b.Dot:IsShown() and 14) or 0)), 0)
	W.Uncolor(b.Label)
	if on then b.Label:SetTextColor(FS.NAV_SELECTED[1], FS.NAV_SELECTED[2], FS.NAV_SELECTED[3], 1)
	elseif empty then b.Label:SetTextColor(0.5, 0.5, 0.5, 1)
	else b.Label:SetTextColor(FS.NAV_ON[1], FS.NAV_ON[2], FS.NAV_ON[3], 1) end
	b.Count:ClearAllPoints()
	b.Count:SetPoint("RIGHT", b, "RIGHT", -(FLARE_X + 8 + toggle), 0)
	b.Dot:ClearAllPoints()
	b.Dot:SetPoint("RIGHT", b, "RIGHT", -(FLARE_X + 8), 0)
end

function W.ShellNav(f, items, active, onSelect)
	f.psOnNav = onSelect
	local sf = f.NavScroll
	local y, activeY = 0, nil
	local rules = rawget(f, "navRules") or {}
	f.navRules = rules
	local bi, ri = 0, 0
	for _, item in ipairs(items) do
		if item.separator then
			ri = ri + 1
			local t = rules[ri]
			if not t then
				t = W.Divider(sf.Child)
				rules[ri] = t
			end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", SHELL.side, -(y + 8))
			t:SetPoint("TOPRIGHT", sf.Child, "TOPRIGHT", -SHELL.side, -(y + 8))
			t:Show()
			y = y + NAV_SEP
		else
			bi = bi + 1
			local b = navButton(f, bi)
			local on = item.key == active
			navRow(b, item, on)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", 0, -y)
			b:SetPoint("TOPRIGHT", sf.Child, "TOPRIGHT", 0, -y)
			b:Show()
			if on then activeY = y end
			y = y + b:GetHeight()
		end
	end
	for i = bi + 1, #f.navButtons do f.navButtons[i]:Hide() end
	for i = ri + 1, #rules do rules[i]:Hide() end
	local view = W.ShellNavHeight(f)
	sf.Child:SetWidth((f.psSidebar or SHELL.sidebar) - 1)
	W.SetScrollContent(sf, y, view)
	if activeY and active ~= sf.psActive then
		local cur = sf:GetVerticalScroll()
		if activeY < cur then
			W.ScrollTo(sf, activeY)
		elseif activeY + NAV_ROW > cur + view then
			W.ScrollTo(sf, activeY + NAV_ROW - view)
		end
	end
	sf.psActive = active
end

function W.ShellNavHeight(f)
	return f:GetHeight() - (f.psChromeV or 2) - f.psNavTop - (f.psDockH or SHELL.footer)
end

local function shellTab(f, i)
	local t = f.tabButtons[i]
	if t then return t end
	t = CreateFrame("Button", nil, f.TabRow)
	t:SetHeight(SHELL.tabs)
	t.Label = W.Text(t, "label", "textDim")
	t.Label:SetPoint("CENTER", t, "CENTER", 0, 0)
	Theme.Skin(t, "tab")
	t.Line = t:CreateTexture(nil, "ARTWORK")
	t.Line:SetTexture(WHITE)
	t.Line:SetHeight(2)
	t.Line:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 2, 1)
	t.Line:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -2, 1)
	W.Color(t.Line, "accent")
	t.Line:Hide()
	t:SetScript("OnClick", function(self) if f.psOnTab then f.psOnTab(self.psKey) end end)
	f.tabButtons[i] = t
	return t
end

local function layoutBody(f)
	local tabs, foot = f.TabRow:IsShown(), f.Footer:IsShown()
	f.Content:ClearAllPoints()
	f.Content:SetPoint("TOPLEFT", tabs and f.TabRow or f.Header, "BOTTOMLEFT", 0, 0)
	f.Content:SetPoint("BOTTOMRIGHT", f.Footer, foot and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
	local headH = max(f.psHeadH or 0, f.psFitHeadH or 0)
	if headH == 0 then headH = SHELL.header end
	f.psViewH = f:GetHeight() - (f.psChromeV or 0) - headH - (tabs and (f.psTabRowH or SHELL.tabs) or 0) - (foot and SHELL.footer or 0)
end

local placeHeaderText, flareHeader

function W.ShellLayout(f)
	if not f then return end
	if W.ShellChrome then W.ShellChrome(f) end
	local wd, sb = f:GetWidth(), f.psSidebar or SHELL.sidebar
	f.BodyWidth = wd - sb - 2 - (f.psRail or 0) - SHELL.pad * 2
	if f.Subtitle then f.Subtitle:SetWidth(f.BodyWidth) end
	layoutBody(f)
	placeHeaderText(f)
	local sf = rawget(f, "NavScroll")
	if sf then
		sf.Child:SetWidth((f.psSidebar or SHELL.sidebar) - 1)
		W.SetScrollContent(sf, sf.Child:GetHeight() or 0, W.ShellNavHeight(f))
	end
	if f.psOnLayout then f.psOnLayout(f) end
end

function W.ShellResize(f, opts)
	opts = opts or {}
	local wKey, hKey = opts.widthKey or "ui.pickerW", opts.heightKey or "ui.pickerH"
	local minW, minH = opts.minW or 900, opts.minH or 540
	local function limits()
		local maxW, maxH = 1800, 1200
		if UIParent and UIParent.GetWidth then
			maxW = math.min(maxW, math.floor((UIParent:GetWidth() or maxW) - 40))
			maxH = math.min(maxH, math.floor((UIParent:GetHeight() or maxH) - 40))
		end
		if maxW < minW then maxW = minW end
		if maxH < minH then maxH = minH end
		return minW, minH, maxW, maxH
	end
	local function clamp(w, h)
		local mnW, mnH, mxW, mxH = limits()
		if w then w = math.min(mxW, math.max(mnW, math.floor(w + 0.5))) end
		if h then h = math.min(mxH, math.max(mnH, math.floor(h + 0.5))) end
		return w, h
	end
	local function apply(w, h)
		w, h = clamp(w, h)
		if w then f:SetWidth(w) end
		if h then f:SetHeight(h) end
		W.ShellLayout(f)
	end
	local function load()
		local w, h = ns.Get(wKey), ns.Get(hKey)
		if type(w) == "number" and w > 0 then apply(w, nil) end
		if type(h) == "number" and h > 0 then apply(nil, h) end
		W.ShellLayout(f)
	end
	local grip = rawget(f, "ResizeGrip")
	if not grip then
		-- the game's own size grabber (normal, highlight and pressed), inside the bottom-right corner
		-- of the window's border and above the skin's frame art, so it can always be seen
		grip = CreateFrame("Button", nil, f)
		grip:SetSize(16, 16)
		grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
		grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
		grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
		grip.psPlace = function()
			local ins = math.max(rawget(f, "psFrameInset") or 0, 4)
			grip:ClearAllPoints()
			grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ins, ins)
			grip:SetFrameLevel(f:GetFrameLevel() + 600)
		end
		grip.psPlace()
		grip:SetScript("OnEnter", function(self)
			if W.Tooltip then
				W.Tooltip(self, "ANCHOR_RIGHT", L["Resize"], { L["Drag to make the window wider or taller."] })
			end
		end)
		grip:SetScript("OnLeave", function(self)
			if W.HideTooltip then W.HideTooltip(self) end
		end)
		local function resizeUpdate(self)
			local cx, cy = GetCursorPosition()
			local s = f:GetEffectiveScale()
			local x, y = cx / s, cy / s
			local w = self.psStartW + (x - self.psStartX)
			local h = self.psStartH + (self.psStartY - y)
			w, h = clamp(w, h)
			local curW, curH = math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5)
			if w ~= curW or h ~= curH then apply(w, h) end
		end
		local function resizeStart(self)
			local l, t = f:GetLeft(), f:GetTop()
			if l and t then
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
			end
			local cx, cy = GetCursorPosition()
			local s = f:GetEffectiveScale()
			self.psStartX, self.psStartY = cx / s, cy / s
			self.psStartW, self.psStartH = f:GetWidth(), f:GetHeight()
			self:SetScript("OnUpdate", ns.Safe(resizeUpdate))
		end
		local function resizeStop(self)
			if not self:GetScript("OnUpdate") then return end
			self:SetScript("OnUpdate", nil)
			ns.Set(wKey, math.floor(f:GetWidth() + 0.5))
			ns.Set(hKey, math.floor(f:GetHeight() + 0.5))
			W.ShellLayout(f)
		end
		grip:SetScript("OnMouseDown", resizeStart)
		grip:SetScript("OnMouseUp", resizeStop)
		grip:SetScript("OnHide", resizeStop)
		f.ResizeGrip = grip
	end
	f:HookScript("OnShow", function() load(); grip.psPlace() end)
	load()
	return grip
end

function W.ShellTabs(f, tabs, active, onSelect)
	f.psOnTab = onSelect
	local n = tabs and #tabs or 0
	if n == 1 and not f.psKeepOneTab then n = 0 end
	-- Module tabs: plates 26 high on the row's bottom edge, the first 4 px in from
	-- the page (10 px in), 4 apart, each its name plus 28
	local flareTabs = rawget(f, "psChrome") and true or false
	local x = flareTabs and (FS.INNER + FS.TAB_LEFT) or (SHELL.pad - 12)
	-- the bronze line under the tab row sits TAB_LINE_GAP below the tabs (26 high tabs in a
	-- 32 row): the row grows downward by that much and the tabs keep their place above it
	local lift = flareTabs and FS.TAB_LINE_GAP or 0
	f.psTabLift = lift
	f.psTabRowH = SHELL.tabs + lift
	f.TabRow:SetHeight(f.psTabRowH)
	for i = 1, n do
		local t = shellTab(f, i)
		t.psKey = tabs[i].key
		t.Label:SetText(tabs[i].label)
		local on = tabs[i].key == active
		Theme.SetTabSelected(t, on)
		local plate = flareTabs
		t:SetHeight(plate and FS.TAB_H or SHELL.tabs)
		local kit
		if plate then
			kit = Theme.KitPlateTab(t, on, t.Label)
			local d = t.psSkin
			if d and d.bg then d.bg:SetAlpha(0) end
			if t.psBorder then for j = 1, 4 do t.psBorder[j]:Hide() end end
		else
			Theme.KitHide(t, "tabPlate")
			kit = Theme.KitTab(t, on, t.Label)
		end
		if not kit then
			t.Label:ClearAllPoints()
			t.Label:SetPoint("CENTER", t, "CENTER", 0, 1)
			local d = t.psSkin
			if d and d.bg then d.bg:SetAlpha(0) end
			if t.psBorder then for i = 1, 4 do t.psBorder[i]:Hide() end end
			if rawget(t, "Line") then t.Line:SetShown(on) end
		elseif rawget(t, "Line") then
			t.Line:Hide()
		end
		if plate then
			-- Top tabs: Plate(header, "GameFontHighlight") - 13 pt, yellow at rest, white when
			-- selected or under the pointer
			W.Flare.SetFont(t.Label, "GameFontHighlight")
		else
			Theme.Font(t.Label, kit and "small" or "label")
		end
		t:SetWidth(floor(t.Label:GetStringWidth() + (plate and FS.TAB_PAD or kit and 40 or 20) + 0.5))
		t.psFlareOn, t.psFlarePlate = on, plate
		if plate and not t.psFlareHooked then
			t.psFlareHooked = true
			t:HookScript("OnEnter", function(self) if self.psFlarePlate then self.Label:SetTextColor(1, 1, 1, 1) end end)
			t:HookScript("OnLeave", function(self)
				if self.psFlarePlate and not self.psFlareOn then self.Label:SetTextColor(1, 0.82, 0, 1) end
			end)
		end
		if plate then
			W.Uncolor(t.Label)
			if on then t.Label:SetTextColor(1, 1, 1, 1) else t.Label:SetTextColor(1, 0.82, 0, 1) end
		else
			W.Color(t.Label, on and "text" or (kit and "tabRest" or "textDim"))
		end
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", f.TabRow, "BOTTOMLEFT", x, lift)
		t:Show()
		x = x + t:GetWidth() + (plate and FS.TAB_GAP or 4)
	end
	for i = n + 1, #f.tabButtons do f.tabButtons[i]:Hide() end
	f.TabRow:SetShown(n > 0 or f.psKeepTabRow and true or false)
	layoutBody(f)
end

local function footerButton(f, side, i, ghost)
	local list = f.footerButtons[side]
	local b = list[i]
	if b and (b.psGhost and true or false) == ghost then return b end
	if b then b:Hide() end
	b = W.Button(f.Footer, "", nil, { ghost = ghost, compact = f.psCompact })
	b.psTight = ghost or f.psCompact or nil
	b.psSetText = W.SetButtonText
	list[i] = b
	return b
end

function W.ShellFooter(f, left, right)
	f.Footer:SetShown(#(left or {}) + #(right or {}) > 0)
	layoutBody(f)
	for _, side in ipairs({ "left", "right" }) do
		local specs
		if side == "left" then specs = left or {} else specs = right or {} end
		local list = f.footerButtons[side]
		local prev
		for i, spec in ipairs(specs) do
			local ghost = spec.opts and spec.opts.ghost and true or false
			local b = footerButton(f, side, i, ghost)
			b.psPrimary = spec.opts and spec.opts.primary
			b.psArmed = nil
			if spec.opts and spec.opts.icon then
				if not rawget(b, "Icon") then
					b.Icon = b:CreateTexture(nil, "ARTWORK")
					b.Icon:SetSize(13, 13)
				end
				b.Icon:SetTexture(Theme.Media(spec.opts.icon))
				b.Icon:Show()
			elseif rawget(b, "Icon") then
				b.Icon:Hide()
				b.Icon = nil
			end
			W.SetButtonText(b, spec.label)
			if spec.opts and spec.opts.confirm then
				W.Confirm(b, spec.label, spec.onClick)
			else
				b:SetScript("OnClick", spec.onClick)
			end
			Theme.Repaint(b)
			W.RepaintButton(b)
			b:ClearAllPoints()
			if side == "left" then
				if prev then b:SetPoint("LEFT", prev, "RIGHT", 8, 0) else b:SetPoint("LEFT", f.Footer, "LEFT", SHELL.pad - (ghost and 8 or 0), 0) end
			else
				if prev then b:SetPoint("RIGHT", prev, "LEFT", -8, 0) else b:SetPoint("RIGHT", f.Footer, "RIGHT", -SHELL.pad, 0) end
			end
			b:Show()
			prev = b
		end
		for i = #specs + 1, #list do list[i]:Hide() end
	end
end

function W.RepaintButton(b)
	local fn = painters[b]
	if fn then
		if not b.psPrimary then W.Color(b.Label, b.psDanger and "danger" or (b.psGhost and "textDim" or "text")) end
		fn(b)
	end
end

local SUBTITLE_LINES, SUBTITLE_H = 2, 32
local ELLIPSIS = "\226\128\166"

local function fitLines(fs, text, lines)
	fs:SetText(text)
	if fs:GetNumLines() <= lines then return end
	local words = {}
	for w in text:gmatch("%S+") do words[#words + 1] = w end
	for k = #words - 1, 1, -1 do
		fs:SetText(table.concat(words, " ", 1, k):gsub("[,;:%.%s]+$", "") .. ELLIPSIS)
		if fs:GetNumLines() <= lines then return end
	end
end

local SCALE_TRACK, SCALE_LO, SCALE_HI, SCALE_STEP = 64, 0.7, 1.4, 0.05
local function scaleText(v) return floor(v * 100 + 0.5) .. "%" end

local SEARCH_W = 220

local function placeHeaderCluster(f)
	local head, close = f.Header, rawget(f, "Close")
	local search, tools = rawget(f, "Search"), rawget(f, "HeaderTools")
	if f.psChrome and W.ShellChromeSearch and W.ShellChromeSearch(f, search, tools) then return end
	if close and close:GetParent() == head then
		close:ClearAllPoints()
		close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -12)
	end
	local rightPad = 12
	if close and close:IsShown() and close:GetParent() == head then
		rightPad = 12 + (close:GetWidth() or 24) + 12
	end
	if search then
		search:SetParent(head)
		search:ClearAllPoints()
		search:SetWidth(SEARCH_W)
		search:SetHeight(30)
		search:SetPoint("TOPRIGHT", head, "TOPRIGHT", -rightPad, -10)
	end
	if tools then
		tools:ClearAllPoints()
		if search and search:IsShown() then
			tools:SetPoint("TOPRIGHT", search, "BOTTOMRIGHT", 0, -8)
			tools:Show()
		elseif close and close:IsShown() and close:GetParent() == head then
			tools:SetPoint("RIGHT", close, "LEFT", -14, 0)
			tools:Show()
		else
			tools:SetPoint("TOPRIGHT", head, "TOPRIGHT", -SHELL.pad, -12)
			tools:Show()
		end
	end
end

local function headerRight(f)
	local search = rawget(f, "Search")
	if search and search:IsShown() then
		return search, "LEFT", -20
	end
	local tools = rawget(f, "HeaderTools")
	if tools and tools:IsShown() then
		return tools, "LEFT", -16
	end
	return f.Header, "RIGHT", -(12 + 28 + 12)
end


-- Page header, to its pixels: the page
-- 10 px in (INNER); a 42 px plate 2 px down at the left (here Back and Forward stand in it); the
-- title in GameFontNormalHuge 12 px right of the plate and 2 px down; the description
-- (GameFontHighlightSmall, 0.64 0.6 0.54) 4 px under the title; the header max(52, title + 4 +
-- description + 10) high; then the tab row (26 px tabs on its bottom edge, 32 high) and the page 10 px
-- under it. A wider window only widens the text.
local FH_INNER, FH_PLATE, FH_GAP = FS.INNER, FS.HEAD_PLATE, FS.HEAD_TITLE_GAP
function flareHeader(f)
	local head, title, crumb = f.Header, f.Title, rawget(f, "Crumb")
	local sub, tools, thanks = rawget(f, "Subtitle"), rawget(f, "HeaderTools"), rawget(f, "ThanksLink")
	local back, fwd, hit = rawget(f, "Back"), rawget(f, "Forward"), rawget(f, "BackHit")
	if crumb then crumb:SetAlpha(0) end
	if not rawget(f, "psFlareHead") then
		f.psFlareHead = true
		Theme.Font(title, "hero")
		if sub then
			Theme.Font(sub, "note")
			W.Uncolor(sub)
		end
	end
	W.Uncolor(title)
	title:SetTextColor(1, 0.82, 0, 1)
	if sub then sub:SetTextColor(FS.HEAD_DESC_COLOR[1], FS.HEAD_DESC_COLOR[2], FS.HEAD_DESC_COLOR[3], 1) end
	-- the plate's room is kept whether Back shows or not, so the title never shifts
	local plate = back ~= nil
	local x = FH_INNER + (plate and (FH_PLATE + FH_GAP) or 0)
	if plate then
		back:ClearAllPoints()
		back:SetPoint("TOPLEFT", head, "TOPLEFT", FH_INNER - 1, -(FH_INNER + FS.HEAD_PLATE_Y + (FH_PLATE - 22) / 2))
		if fwd then
			fwd:ClearAllPoints()
			fwd:SetPoint("LEFT", back, "RIGHT", -2, 0)
		end
	end
	if hit then hit:SetAlpha(0); hit:EnableMouse(false) end
	-- the right end: the menu scale at the Edit Mode button's place (TOPRIGHT, 2 down)
	local rightW = 0
	if tools and tools:IsShown() then
		tools:ClearAllPoints()
		tools:SetPoint("TOPRIGHT", head, "TOPRIGHT", -FH_INNER, -(FH_INNER + FS.HEAD_PLATE_Y))
		rightW = tools:GetWidth() or 0
	end
	if thanks and thanks.IsShown and thanks:IsShown() then
		thanks:ClearAllPoints()
		if tools and tools:IsShown() then
			thanks:SetPoint("TOPRIGHT", tools, "BOTTOMRIGHT", 0, -4)
		else
			thanks:SetPoint("TOPRIGHT", head, "TOPRIGHT", -FH_INNER, -(FH_INNER + FS.HEAD_PLATE_Y))
		end
		rightW = max(rightW, thanks:GetWidth() or 0)
	end
	local room = max(120, (head:GetWidth() or 600) - x - FH_INNER - (rightW > 0 and rightW + 16 or 0))
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", head, "TOPLEFT", x, -(FH_INNER + FS.HEAD_PLATE_Y + FS.HEAD_TITLE_Y))
	title:SetWidth(room)
	local h = math.ceil(title:GetStringHeight() or 22) + FS.HEAD_DESC_GAP
	if sub then
		sub:ClearAllPoints()
		sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -FS.HEAD_DESC_GAP)
		sub:SetWidth(room)
		if sub:IsShown() and (sub:GetText() or "") ~= "" then h = h + math.ceil(sub:GetStringHeight() or 0) end
	end
	local need = FH_INNER + max(FS.HEAD_MIN, h + FS.HEAD_BOTTOM)
	if f.psFitHeadH ~= need then
		f.psFitHeadH = need
		head:SetHeight(need)
		layoutBody(f)
	end
end

function placeHeaderText(f)
	placeHeaderCluster(f)
	local title, head, crumb = f.Title, f.Header, rawget(f, "Crumb")
	local right, edge, x = headerRight(f)
	local crumbOn = crumb and crumb:IsShown()
	if f.psChrome and f.psHeadH then
		local tools = rawget(f, "HeaderTools")
		if crumb then crumb:SetAlpha(0) end
		local icon = rawget(f, "PageIcon")
		local ix = (icon and icon:IsShown()) and 46 or 0
		-- Page title: GameFontNormalHuge (22); its line under it GameFontHighlightSmall (12)
		if not f.psHugeTitle then
			f.psHugeTitle = true
			Theme.Font(title, "hero")
			if rawget(f, "Subtitle") then Theme.Font(f.Subtitle, "note") end
		end
		-- the title and subtitle stay in the room left of the Menu scale and the thanks line,
		-- and the header grows so nothing overlaps at any width
		local thanks = rawget(f, "ThanksLink")
		local sub = rawget(f, "Subtitle")
		local rightW = 0
		if tools and tools:IsShown() then rightW = tools:GetWidth() or 0 end
		if thanks and thanks.IsShown and thanks:IsShown() then rightW = max(rightW, thanks:GetWidth() or 0) end
		local left = SHELL.pad + ix
		local room = max(80, (head:GetWidth() or 600) - left - SHELL.pad - (rightW > 0 and rightW + 16 or 0))
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", head, "TOPLEFT", left, -14)
		title:SetWidth(room)
		local titleH = math.ceil(title:GetStringHeight() or 22)
		local subH = 0
		if sub then
			sub:ClearAllPoints()
			sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
			sub:SetWidth(room)
			if sub:IsShown() and (sub:GetText() or "") ~= "" then
				fitLines(sub, f.psSubtitle or sub:GetText() or "", SUBTITLE_LINES)
				subH = math.ceil(sub:GetStringHeight() or 0)
			end
		end
		if thanks and thanks.IsShown and thanks:IsShown() then
			thanks:ClearAllPoints()
			if tools and tools:IsShown() then
				thanks:SetPoint("TOPRIGHT", tools, "BOTTOMRIGHT", 0, -4)
			else
				thanks:SetPoint("TOPRIGHT", head, "TOPRIGHT", -SHELL.pad, -14)
			end
		end
		local toolsH = (tools and tools:IsShown()) and (tools:GetHeight() or 20) or 0
		local thanksH = (thanks and thanks.IsShown and thanks:IsShown()) and (thanks:GetHeight() or 20) or 0
		local rightH = 14 + toolsH + ((thanks and thanks:IsShown() and thanks:IsShown()) and (4 + thanksH) or 0) + 8
		local leftH = 14 + titleH + (subH > 0 and (6 + subH) or 0) + 10
		local need = max(f.psHeadH, leftH, rightH)
		if f.psFitHeadH ~= need then
			f.psFitHeadH = need
			head:SetHeight(need)
			layoutBody(f)
		end
		return
	end
	if f.psChrome then return flareHeader(f) end
	if f.psFitHeadH then
		f.psFitHeadH = nil
		head:SetHeight(SHELL.header)
		layoutBody(f)
	end
	if crumb then crumb:SetAlpha(1) end
	-- Leave a tool row (back/forward and search) at the top, then typography below it.
	if crumbOn then
		crumb:ClearAllPoints()
		crumb:SetPoint("TOPLEFT", head, "TOPLEFT", SHELL.pad, -42)
		crumb:SetPoint("RIGHT", right, edge, x, 0)
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", crumb, "BOTTOMLEFT", 0, -6)
		title:SetPoint("RIGHT", crumb, "RIGHT", 0, 0)
	else
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", head, "TOPLEFT", SHELL.pad, -42)
		title:SetPoint("RIGHT", right, edge, x, 0)
	end
	local thanks = rawget(f, "ThanksLink")
	if thanks and thanks.IsShown and thanks:IsShown() then
		thanks:ClearAllPoints()
		local sub = rawget(f, "Subtitle")
		local anchor = (sub and sub:IsShown()) and sub or title
		local tools = rawget(f, "HeaderTools")
		if tools and tools:IsShown() then
			thanks:SetPoint("TOPRIGHT", tools, "BOTTOMRIGHT", 0, -4)
		else
			thanks:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
		end
	end
end
W.PlaceHeaderText = placeHeaderText

function W.HeaderScale(f, path)
	local head = f.Header
	local t = CreateFrame("Frame", nil, head)
	t:SetHeight(20)
	t.Label = W.Text(t, "small", "textMuted")
	t.Label:SetText(L["Menu scale"])
	t.Value = W.Text(t, "number", "textDim")
	t.Value:SetJustifyH("RIGHT")
	local s = sliderParts(t, t, SCALE_TRACK)
	s:SetMinMaxValues(SCALE_LO, SCALE_HI)
	s:SetValueStep(SCALE_STEP)
	t.Thumb:SetSize(9, 9)
	local function paint(v)
		v = v or s:GetValue()
		t.Fill:SetWidth(max(0.01, SCALE_TRACK * (v - SCALE_LO) / (SCALE_HI - SCALE_LO)))
		t.Value:SetText(scaleText(v))
	end
	function t.Refresh()
		local v = ns.Get(path)
		if type(v) ~= "number" then v = 1 end
		t.psRefreshing = true
		s:SetValue(min(SCALE_HI, max(SCALE_LO, v)))
		t.psRefreshing = false
		paint()
	end
	function t.Place()
		local vw = math.ceil(max(textWidth(t.Value, scaleText(SCALE_HI)), textWidth(t.Value, scaleText(1))))
		paint()
		t.Value:SetWidth(vw)
		t.Value:ClearAllPoints()
		t.Value:SetPoint("RIGHT", t, "RIGHT", 0, 0)
		s:ClearAllPoints()
		s:SetPoint("RIGHT", t.Value, "LEFT", -10, 0)
		t.Label:ClearAllPoints()
		t.Label:SetPoint("RIGHT", s, "LEFT", -10, 0)
		t:SetWidth(math.ceil(textWidth(t.Label)) + 10 + SCALE_TRACK + 10 + vw)
		local inHeader = f.Close:GetParent() == head
		t:SetShown(inHeader or not f.Close:IsShown())
		placeHeaderText(f)
	end
	W.Painter(t.Track, function(tex) tex:SetHeight(3); tex:SetVertexColor(Theme.Wash("track")) end)
	W.Painter(t.Fill, function(tex) tex:SetHeight(3); tex:SetVertexColor(Theme.Accent()) end)
	W.Painter(t.Thumb, function(tex) tex:SetVertexColor(Theme.Color("text")) end)
	s:SetScript("OnValueChanged", function(_, v, userInput)
		v = roundTo(v, SCALE_STEP)
		paint(v)
		if userInput and not t.psRefreshing then t.psPending = v end
	end)
	s:SetScript("OnMouseUp", function(_, button)
		local v = t.psPending
		t.psPending = nil
		if button == "RightButton" then
			ns.Set(path, nil)
		elseif v ~= nil and ns.Get(path) ~= v then
			ns.Set(path, v)
		end
	end)
	s:SetScript("OnMouseWheel", function(_, delta)
		local v = roundTo((ns.Get(path) or 1) + delta * SCALE_STEP, SCALE_STEP)
		ns.Set(path, min(SCALE_HI, max(SCALE_LO, v)))
	end)
	s.psTip = L["Menu scale"]
	s.psTipLines = { L["The guide menu and this window; applies when you let go. Right-click to reset."] }
	s:SetScript("OnEnter", simpleTip)
	s:SetScript("OnLeave", hideTip)
	ns.On("SETTING_CHANGED", function(p)
		if p == path or p == "" or p == "ui" or p == nil then t.Refresh() end
	end)
	t.Place()
	t.Refresh()
	return t
end

function W.Shell(name, opts)
	opts = opts or {}
	local Wd, Hd = opts.width or SHELL.width, opts.height or SHELL.height
	local SB = opts.sidebar or SHELL.sidebar
	local f = CreateFrame("Frame", name, UIParent)
	f.psDarkTips = true
	f.psSidebar = SB
	f:SetSize(Wd, Hd)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	-- the game's own windows' layer (#40): character, bags, spellbook and the rest can open on top
	-- of it; clicking it brings it to the front again (toplevel within that layer only)
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:Hide()
	Theme.Skin(f, "window")
	f.navButtons, f.tabButtons, f.footerButtons, f.railButtons, f.dockButtons = {}, {}, { left = {}, right = {} }, {}, {}
	f.psRail = 0
	f.psCompact = true

	local function draggable(frame)
		frame:EnableMouse(true)
		frame:RegisterForDrag("LeftButton")
		frame:SetScript("OnDragStart", function() f:StartMoving() end)
		frame:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	end

	local side = CreateFrame("Frame", nil, f)
	side:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	side:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	side:SetWidth(SB)
	Theme.Skin(side, "sidebar")
	draggable(side)
	f.Sidebar = side
	local rule = W.Divider(side, true)
	f.SideRule = rule
	rule:SetPoint("TOPRIGHT", side, "TOPRIGHT", 0, 0)
	rule:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 0)

	local WORD_INK, WORD_TOP, EMBLEM, EMBLEM_INK, EMBLEM_INK_W = 2, 22, 44, 6, 32
	f.Emblem = W.Tex(side, "ARTWORK", "emblem", "accent")
	f.Emblem:SetSize(EMBLEM, EMBLEM)
	f.Emblem:SetPoint("TOPLEFT", side, "TOPLEFT", SHELL.side - EMBLEM_INK, -(47 - EMBLEM / 2))
	local textX = SHELL.side + EMBLEM_INK_W + 12
	f.Emblem.Hot = W.Tex(side, "OVERLAY", "emblem-hot")
	f.Emblem.Hot:SetAllPoints(f.Emblem)
	f.Emblem.Hot:SetVertexColor(1, 0.93, 0.76)
	f.Emblem.Glow = W.Tex(side, "BORDER", "glow")
	f.Emblem.Glow:SetSize(EMBLEM * 2, EMBLEM * 2)
	f.Emblem.Glow:SetPoint("CENTER", f.Emblem, "CENTER", 0, 0)
	W.Painter(f.Emblem.Glow, function(t) local r, g, b = Theme.Accent(); t:SetVertexColor(r, g, b, 0.22) end)
	f.Wordmark = W.Tex(side, "ARTWORK", "wordmark-small", "text")
	f.Wordmark:SetSize(256, 32)
	f.Wordmark:SetPoint("TOPLEFT", side, "TOPLEFT", textX - WORD_INK, -WORD_TOP)
	local function fitWord()
		local room = math.floor((side:GetWidth() or 0) - (textX - WORD_INK) - 6)
		if room > 40 and room < 256 then f.Wordmark:SetSize(room, room / 8) else f.Wordmark:SetSize(256, 32) end
	end
	side:HookScript("OnSizeChanged", fitWord)
	fitWord()
	f.Tagline = W.Text(side, "small", "textDim")
	f.Tagline:SetPoint("TOPLEFT", side, "TOPLEFT", textX, -(WORD_TOP + 30))
	f.Tagline:SetText(L["A community project"])
	f.psNavTop = WORD_TOP + 30 + 22
	f.psDockH = 100
	f.Dock = CreateFrame("Frame", nil, side)
	f.Dock:SetPoint("BOTTOMLEFT", side, "BOTTOMLEFT", 0, 0)
	f.Dock:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", -1, 0)
	f.Dock:SetHeight(f.psDockH)
	local dockRule = W.Divider(f.Dock)
	dockRule:SetPoint("TOPLEFT", f.Dock, "TOPLEFT", SHELL.side, 0)
	dockRule:SetPoint("TOPRIGHT", f.Dock, "TOPRIGHT", -SHELL.side, 0)
	f.NavScroll = W.Scroll(side)
	f.NavScroll:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -f.psNavTop)
	f.NavScroll:SetPoint("BOTTOMRIGHT", f.Dock, "TOPRIGHT", 0, 0)
	f.NavScroll.Child:SetWidth(SB - 1)

	f.Status = W.Text(f.Dock, "small", "textMuted")
	f.Status:SetPoint("BOTTOMLEFT", f.Dock, "BOTTOMLEFT", SHELL.side, SHELL.foot)
	f.Stage = W.Chip(f.Dock)
	f.Stage:SetPoint("LEFT", f.Status, "RIGHT", 8, 0)

	local main = CreateFrame("Frame", nil, f)
	main:SetPoint("TOPLEFT", side, "TOPRIGHT", 0, 0)
	main:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	f.Main = main
	local head = CreateFrame("Frame", nil, main)
	head:SetPoint("TOPLEFT", main, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", main, "TOPRIGHT", 0, 0)
	head:SetHeight(SHELL.header)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() f:StartMoving() end)
	head:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	f.Header = head
	f.Band = Theme.Band(head, "BACKGROUND", -5)
	f.Band:SetAllPoints(head)
	f.Band.psOff = nil
	f.Band:Show()
	f.Haze = W.Haze(head, { width = (Wd - SB - 2) * 0.9, height = SHELL.header })
	f.Haze.psHide = true
	f.Haze:Hide()
	f.HeadRule = W.Divider(head)
	f.HeadRule:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", SHELL.pad, 0)
	f.HeadRule:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", -SHELL.pad, 0)
	f.Crumb = W.Text(head, "caption", "textMuted")
	f.Crumb:SetWordWrap(false)
	f.Crumb:Hide()
	f.Title = W.Text(head, "display", "text")
	f.Title:SetPoint("TOPLEFT", head, "TOPLEFT", SHELL.pad, -42)
	f.Title:SetPoint("TOPRIGHT", head, "TOPRIGHT", -(12 + 28 + 12), -42)
	f.Subtitle = W.Text(head, "note", "textDim")
	f.Subtitle:SetPoint("TOPLEFT", f.Title, "BOTTOMLEFT", 0, -6)
	f.Subtitle:SetHeight(SUBTITLE_H)
	f.Subtitle:SetWordWrap(true)
	f.Subtitle:SetJustifyV("TOP")
	f.Subtitle:SetSpacing(1)
	f.Close = W.IconButton(head, "close", 24, L["Close"], function() f:Hide() end, 12)
	f.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -12)
	f.Search = W.SearchBox(head, opts.searchPlaceholder or L["Search"], opts.onSearch)
	f.Search:SetWidth(SEARCH_W)
	f.Search:SetHeight(30)
	f.Search:SetFrameLevel(head:GetFrameLevel() + 5)
	f.Close:SetShown(not Theme.Kit())
	Theme.OnChanged(function()
		f.Close:SetShown(not Theme.Kit())
		if rawget(f, "HeaderTools") then f.HeaderTools:Place() end
	end)
	Theme.Repaint(f)
	if opts.scalePath then
		f.HeaderTools = W.HeaderScale(f, opts.scalePath)
		placeHeaderText(f)
	end
	W.Rim(f, { offset = Wd * 0.1 })

	f.TabRow = CreateFrame("Frame", nil, main)
	f.TabRow:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
	f.TabRow:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", 0, 0)
	f.TabRow:SetHeight(SHELL.tabs)
	local tabRule = W.Divider(f.TabRow)
	tabRule:SetPoint("BOTTOMLEFT", f.TabRow, "BOTTOMLEFT", 0, 0)
	tabRule:SetPoint("BOTTOMRIGHT", f.TabRow, "BOTTOMRIGHT", 0, 0)

	f.Footer = CreateFrame("Frame", nil, main)
	f.Footer:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 0, 0)
	f.Footer:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", 0, 0)
	f.Footer:SetHeight(SHELL.footer)
	W.Fill(f.Footer, "footer")
	local footRule = W.Divider(f.Footer)
	footRule:SetPoint("TOPLEFT", f.Footer, "TOPLEFT", 0, 0)
	footRule:SetPoint("TOPRIGHT", f.Footer, "TOPRIGHT", 0, 0)

	f.Content = CreateFrame("Frame", nil, main)
	f.Watermark = f.Content:CreateTexture(nil, "BACKGROUND", nil, -4)
	f.Watermark:SetTexture(Theme.Media("watermark"))
	f.Watermark:SetSize(300, 300)
	f.Watermark:SetPoint("CENTER", f.Content, "CENTER", 0, 0)
	W.Painter(f.Watermark, function(t) t:SetVertexColor(Theme.Wash("watermark")) end)
	f.Watermark:Hide()
	f.Scroll = W.Scroll(f.Content)
	f.Scroll:SetPoint("TOPLEFT", f.Content, "TOPLEFT", 0, -4)
	f.Scroll:SetPoint("BOTTOMRIGHT", f.Content, "BOTTOMRIGHT", -4, 4)
	f.Body = f.Scroll.Child
	f.BodyWidth = Wd - SB - 2 - SHELL.pad * 2
	W.ShellTitle(f, opts.title, opts.subtitle)
	placeHeaderText(f)
	W.Painter(f.Subtitle, function(fs) fitLines(fs, f.psSubtitle or "", SUBTITLE_LINES) end)
	W.ShellTabs(f, nil)

	if opts.scalePath then
		local function applyScale()
			f:SetScale(ns.Get(opts.scalePath) or 1)
			if f:IsShown() then Theme.RetextLater(f) end
		end
		applyScale()
		ns.On("SETTING_CHANGED", function(path)
			if path == opts.scalePath or path == "" or path == "ui" then applyScale() end
		end)
	end
	local function sound(key)
		if W.psQuiet then return end
		if Theme.GameSkin() and PlaySound and SOUNDKIT and SOUNDKIT[key] then PlaySound(SOUNDKIT[key]) end
	end
	f:HookScript("OnHide", function() sound("IG_CHARACTER_INFO_CLOSE") end)
	f:HookScript("OnShow", function(self)
		sound("IG_CHARACTER_INFO_OPEN")
		W.ShellStatus(self)
		Theme.RetextLater(self)
		if W.psQuiet then self:SetAlpha(1) else Anim.To(self, "alpha", 0, 1, Anim.FAST, "out") end
	end)
	W.OnFontChanged(function() if f:IsShown() then W.ShellStatus(f) end end)
	f:HookScript("OnHide", function()
		W.HideMenu()
		-- the visit ends when the window really closes (not when it turns to another page view)
		if not W.psQuiet and W.EndNewVisit then W.EndNewVisit() end
	end)
	f.psInfoWanted = opts.info and true or nil
	if W.ShellChrome then
		W.ShellChrome(f)
		f.psChromeSkin = Theme.SkinKey()
		Theme.OnChanged(function()
			local now = Theme.SkinKey()
			if now == f.psChromeSkin then return end
			f.psChromeSkin = now
			W.ShellLayout(f)
		end)
	end
	ns.CloseOnEscape(name)
	return f
end

function W.ShellWatermark(f, shown)
	f.Watermark:SetShown(shown and true or false)
end

function W.ShellRail(f, items)
	return items and #items or 0
end

local DOCK_OPT, DOCK_LINK, DOCK_GAP = 32, 20, 4

local function dockButton(f, i, ghost)
	local b = f.dockButtons[i]
	if b and (b.psDockLink and true or false) == (ghost and true or false) then return b end
	if b then b:Hide() end
	if ghost then
		b = W.Link(f.Dock, "", nil, { role = "small" })
		b.psTip = nil
	else
		b = CreateFrame("Button", nil, f.Dock)
		b:SetHeight(DOCK_OPT)
		hoverTexture(b)
		b.Bar = b:CreateTexture(nil, "ARTWORK")
		b.Bar:SetTexture(WHITE)
		b.Bar:SetWidth(2)
		b.Bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.Bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		W.Color(b.Bar, "accent")
		b.Bar:Hide()
		b.Icon = b:CreateTexture(nil, "ARTWORK")
		b.Icon:SetSize(14, 14)
		b.Icon:SetPoint("LEFT", b, "LEFT", SHELL.side, 0)
		b.Label = W.Text(b, "body", "textDim")
		b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 10, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -SHELL.side, 0)
		b:SetScript("OnEnter", simpleTip)
		b:SetScript("OnLeave", hideTip)
		b.psTipAnchor = "ANCHOR_RIGHT"
	end
	b.psDockLink = ghost or nil
	b:SetScript("OnClick", function(self) if self.psOnClick then self.psOnClick() end end)
	f.dockButtons[i] = b
	return b
end

function W.PlaceDock(f)
	local dock = rawget(f, "Dock")
	if not dock then return end
	local mark = rawget(f, "Discord")
	if mark then
		mark:SetParent(dock)
		mark:ClearAllPoints()
		mark:SetPoint("RIGHT", dock, "BOTTOMRIGHT", -(SHELL.side - 6), SHELL.foot + 7)
	end
end

function W.ShellDock(f, items, active)
	local dock = rawget(f, "Dock")
	if not dock then return end
	items = items or {}
	f.psDockItems, f.psDockActive = items, active
	f.PlaceDock = function() W.PlaceDock(f) end
	local look = W.ShellLook and W.ShellLook(f)
	local banded = look and look.band and true or false
	local y = 10
	for i, spec in ipairs(items) do
		local link = spec.link and true or false
		local b = dockButton(f, i, link)
		do
			b.psOnClick = spec.onClick
			b.psTip = spec.tip or spec.label
			b:ClearAllPoints()
			if link then
				W.SetLinkText(b, spec.label)
				b:SetPoint("TOPLEFT", dock, "TOPLEFT", SHELL.side, -(y))
				y = y + DOCK_LINK + DOCK_GAP
			else
				local on = spec.key and spec.key == active
				b:SetPoint("TOPLEFT", dock, "TOPLEFT", 0, -y)
				b:SetPoint("TOPRIGHT", dock, "TOPRIGHT", 0, -y)
				b.Icon:SetTexture(Theme.Media(spec.icon or "sliders"))
				b.Label:SetText(spec.label or "")
				if rawget(b, "Bar") then b.Bar:SetShown(on) end
				W.Color(b.Icon, on and "accent" or "textDim")
				W.Color(b.Label, on and "text" or "textDim")
				y = y + DOCK_OPT + DOCK_GAP
			end
			b:Show()
		end
	end
	for i = #items + 1, #f.dockButtons do f.dockButtons[i]:Hide() end
	local h = y + 28 + 8
	-- the game-kit window: the stage and version as small plain text right under the last row
	if rawget(f, "Status") then
		f.Status:Show()
		f.Status:ClearAllPoints()
		if banded then
			f.Status:SetPoint("TOPLEFT", dock, "TOPLEFT", SHELL.side, -(y + 2))
			h = y + 2 + 14 + 8
		else
			f.Status:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", SHELL.side, SHELL.foot)
		end
	end
	if banded and rawget(f, "Stage") then f.Stage:Hide() end
	f.psDockH = h
	dock:SetHeight(h)
	W.PlaceDock(f)
	W.ShellStatus(f)
end

function W.ShellCrumb(f, text)
	local crumb = rawget(f, "Crumb")
	if not crumb then return end
	text = text or ""
	f.psCrumb = text
	crumb:SetText(text)
	crumb:SetShown(text ~= "")
	placeHeaderText(f)
end

function W.ShellTitle(f, title, subtitle, crumb)
	f.Title:SetText(title or "")
	f.psSubtitle = subtitle or ""
	f.Subtitle:SetWidth(f.BodyWidth)
	fitLines(f.Subtitle, f.psSubtitle, SUBTITLE_LINES)
	f.Subtitle:SetShown(subtitle ~= nil and subtitle ~= "")
	if crumb ~= nil then W.ShellCrumb(f, crumb) else placeHeaderText(f) end
end

function W.ShellBody(f, height)
	f.Body:SetWidth(f.BodyWidth + SHELL.pad * 2)
	W.SetScrollContent(f.Scroll, height, f.psViewH)
end

W.PLAIN_SECTION_H = 30
function W.SectionHeader(parent, opts)
	local plain = opts and opts.plain
	local h = CreateFrame("Frame", nil, parent)
	h:SetHeight(plain and W.PLAIN_SECTION_H or 44)
	h.Text = W.Text(h, "heading", "text")
	h.Text:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, plain and 8 or 10)
	h.Rule = W.Divider(h)
	h.Rule:SetPoint("LEFT", h.Text, "RIGHT", 12, 0)
	h.Rule:SetPoint("RIGHT", h, "RIGHT", 0, 0)
	h.Rule:SetShown(not plain)
	h.Count = W.Text(h, "number", "textMuted")
	h.Count:SetJustifyH("RIGHT")
	h.Count:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, plain and 8 or 10)
	h.Count:Hide()
	return h
end

function W.RowPanel(parent)
	local p = CreateFrame("Frame", nil, parent)
	p:SetFrameLevel(parent:GetFrameLevel())
	Theme.Skin(p, "panel")
	return p
end

function W.SetSection(h, text, count)
	h.Text:SetText(text)
	if count then
		h.Count:SetText(count)
		h.Count:Show()
		h.Rule:SetPoint("RIGHT", h.Count, "LEFT", -12, 0)
	else
		h.Count:Hide()
		h.Rule:SetPoint("RIGHT", h, "RIGHT", 0, 0)
	end
end

local registry = {}
local registryListeners = {}
W.OptionsRegistry = registry

local CONTROL_KINDS = { toggle = true, slider = true, dropdown = true, color = true, button = true, binding = true }

function ns.RegisterOptions(spec)
	if type(spec) ~= "table" then return false, "RegisterOptions: spec must be a table" end
	if type(spec.page) ~= "string" or spec.page == "" then return false, "RegisterOptions: page must be a string" end
	if spec.key ~= nil and (type(spec.key) ~= "string" or spec.key == "") then return false, "RegisterOptions: key must be a string" end
	if type(spec.controls) ~= "table" then return false, "RegisterOptions: controls must be a list" end
	for i, c in ipairs(spec.controls) do
		if type(c) ~= "table" or not CONTROL_KINDS[c.kind] then
			return false, ("RegisterOptions(%s): control %d has unknown kind %s"):format(spec.page, i, tostring(c and c.kind))
		end
		local state = (c.kind == "toggle" or c.kind == "slider") and c.key == nil and type(c.get) == "function" and type(c.set) == "function"
		if c.kind ~= "button" and c.kind ~= "binding" and not state and type(c.key) ~= "string" then
			return false, ("RegisterOptions(%s): control %d needs a settings key"):format(spec.page, i)
		end
		if c.kind == "binding" and type(c.action) ~= "string" then
			return false, ("RegisterOptions(%s): binding %d needs an action"):format(spec.page, i)
		end
		if c.kind == "button" and type(c.onClick) ~= "function" then
			return false, ("RegisterOptions(%s): button %d needs onClick"):format(spec.page, i)
		end
	end
	registry[#registry + 1] = spec
	for i = 1, #registryListeners do
		local ok, err = pcall(registryListeners[i], spec)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
	return true
end

function W.OnOptionsRegistered(fn)
	registryListeners[#registryListeners + 1] = fn
	for i = 1, #registry do fn(registry[i]) end
end

---------------------------------------------------------------------------
-- NEW tags: the game's own NEW label (NewFeatureLabelNoAnimateTemplate) on whatever a version adds or
-- changes, from data (ns.NEW: key -> the version it came in). A tag shows while that version is
-- installed and until the player has opened the item; it stays for the rest of that visit and clears
-- when the window closes. A fresh install starts with nothing new.
---------------------------------------------------------------------------
do
	ns.NEW = ns.NEW or {}
	local NEW_SCALE, NEW_GAP = 0.65, 3
	local showing = {}
	local version

	local function seenTable()
		local db = ns.DB and ns.DB()
		if not db then return nil end
		if type(db.newSeen) ~= "table" then
			local fresh = next(db.settings or {}) == nil
			db.newSeen = {}
			if fresh then for key, since in pairs(ns.NEW) do db.newSeen[key] = since end end
		end
		return db.newSeen
	end

	function W.IsNew(key)
		local since = key and ns.NEW[key]
		if not since then return false end
		version = version or tostring(ns.version or ""):match("^[^-]*") or ""
		if not (version == since or version:sub(1, #since + 1) == since .. ".") then return false end
		if showing[key] then return true end
		local seen = seenTable()
		return not (seen and seen[key] == since)
	end

	-- the player opened it: seen from now on, still tagged until the window closes
	function W.MarkSeen(key)
		if not W.IsNew(key) then return end
		local seen = seenTable()
		if seen then seen[key] = ns.NEW[key] end
		showing[key] = true
	end

	-- every key with this prefix ("opt:"), for a page's own NEW tag
	function W.AnyNew(prefix, keys)
		for _, k in ipairs(keys or {}) do if W.IsNew(prefix .. k) then return true end end
		return false
	end

	function W.EndNewVisit()
		for k in pairs(showing) do showing[k] = nil end
	end

	function W.NewBadge(parent)
		local ok, badge = pcall(CreateFrame, "Frame", nil, parent, "NewFeatureLabelNoAnimateTemplate")
		if not ok or not badge then return nil end
		badge:SetScale(NEW_SCALE)
		if badge.Label then
			badge.Label:ClearAllPoints()
			badge.Label:SetPoint("LEFT")
		end
		if badge.BGLabel then
			badge.BGLabel:ClearAllPoints()
			badge.BGLabel:SetPoint("LEFT", 0.5, -0.5)
		end
		if badge.Glow and badge.Label then
			badge.Glow:ClearAllPoints()
			badge.Glow:SetPoint("TOPLEFT", badge.Label, -6, 4)
			badge.Glow:SetPoint("BOTTOMRIGHT", badge.Label, 6, -4)
		end
		badge:SetFrameLevel(parent:GetFrameLevel() + 5)
		badge:Hide()
		return badge
	end

	local function badgeWidth(badge)
		local w = badge and badge.Label and badge.Label:GetUnboundedStringWidth() or 20
		return math.ceil(w * NEW_SCALE)
	end
	W.NewBadgeWidth = badgeWidth

	-- a row of the list: right-aligned, before its count
	function W.NavNewBadge(b, item)
		local key = item and item.newKey
		local on = key and not item.heading and (W.IsNew(key) or (item.newAny and item.newAny())) or false
		local badge = rawget(b, "NewBadge")
		if on and not badge then
			badge = W.NewBadge(b)
			b.NewBadge = badge
		end
		if not badge then return end
		badge:SetShown(on and true or false)
		b.psNewW = on and (badgeWidth(badge) + NEW_GAP + 4) or 0
		if on then
			badge:ClearAllPoints()
			local right = 12 + (item.header and 24 or 0) + ((b.Count:IsShown() and math.ceil(textWidth(b.Count)) + 8) or 0)
			badge:SetPoint("LEFT", b, "RIGHT", -(right + badgeWidth(badge)) / NEW_SCALE, 0)
			if badge.Label then
				badge.Label:ClearAllPoints()
				badge.Label:SetPoint("LEFT", badge, "LEFT", 0, 0)
			end
		end
	end

	-- after a setting's label
	function W.RowNewBadge(row, key)
		local on = key and W.IsNew(key) or false
		local badge = rawget(row, "NewBadge")
		if on and not badge then
			badge = W.NewBadge(row)
			row.NewBadge = badge
		end
		if not badge then return end
		badge:SetShown(on and true or false)
		local label = rawget(row, "Label")
		if on and label then
			badge:ClearAllPoints()
			local x = math.min(label:GetStringWidth() or 0, label:GetWidth() or 0) + NEW_GAP + 3
			local dot = rawget(row, "ModDot")
			if dot and dot:IsShown() and flareRow(row) then x = x + 12 end
			badge:SetPoint("LEFT", label, "LEFT", x / NEW_SCALE, 0)
		end
	end
end

-- A 3D model the way the game's own character window and dressing room handle one: drag with the
-- left button to turn it, the mouse wheel to zoom, and the game's own row of square buttons
-- (zoom in, zoom out, rotate left, rotate right, reset) that shows while the mouse is over it.
-- Works on a PlayerModel; the zoom is the camera distance, so whole creatures stay in view.
function W.ModelControls(m, opts)
	if not m or rawget(m, "psControls") then return m and m.psControls end
	opts = opts or {}
	local PI2 = math.pi * 2
	local atlas = C_Texture and C_Texture.GetAtlasInfo
	local function hasAtlas(n) return atlas and pcall(atlas, n) and atlas(n) ~= nil end
	local modern = hasAtlas("common-icon-rotateleft") and hasAtlas("common-button-square-gray-up")
	local OLD = "Interface\\Common\\UI-ModelControlPanel"
	m.psRot, m.psDist = opts.facing or 0, opts.dist or 1.4
	m.psRot0, m.psDist0 = m.psRot, m.psDist
	local minD, maxD = opts.minDist or 0.5, opts.maxDist or 3.5
	local function apply()
		if m.SetFacing then pcall(m.SetFacing, m, m.psRot) end
		if m.SetCamDistanceScale then pcall(m.SetCamDistanceScale, m, m.psDist) end
	end
	m.psApply = apply
	local function zoom(delta)
		m.psDist = math.max(minD, math.min(maxD, m.psDist - delta * 0.15))
		apply()
	end
	local function turn(by)
		m.psRot = (m.psRot + by) % PI2
		apply()
	end
	function m.psReset()
		m.psRot, m.psDist = m.psRot0, m.psDist0
		if m.SetPosition then pcall(m.SetPosition, m, 0, 0, 0) end
		apply()
	end
	local bar = CreateFrame("Frame", nil, m)
	bar:SetSize(5 * 26 + 6, 32)
	bar:SetPoint(opts.point or "BOTTOM", m, opts.point or "BOTTOM", 0, opts.y or 4)
	bar:SetFrameLevel(m:GetFrameLevel() + 5)
	bar:SetAlpha(0.5)
	bar:Hide()
	m.psControls = bar
	local held
	local SPECS = {
		{ "common-icon-zoomin", { 0.578125, 0.828125, 0.1484375, 0.2734375 }, _G.ZOOM_IN or ns.L["Zoom in"], function() zoom(1) end },
		{ "common-icon-zoomout", { 0.296875, 0.546875, 0.0078125, 0.1328125 }, _G.ZOOM_OUT or ns.L["Zoom out"], function() zoom(-1) end },
		{ "common-icon-rotateleft", { 0.015625, 0.265625, 0.2890625, 0.4140625 }, _G.ROTATE_LEFT or ns.L["Rotate left"], nil, -1 },
		{ "common-icon-rotateright", { 0.578125, 0.828125, 0.2890625, 0.4140625 }, _G.ROTATE_RIGHT or ns.L["Rotate right"], nil, 1 },
		{ "common-icon-undo", nil, _G.RESET_POSITION or ns.L["Reset"], function() m.psReset() end },
	}
	local function leave()
		if not (m:IsMouseOver() or bar:IsMouseOver()) and not m.psDrag then bar:Hide() end
		bar:SetAlpha(0.5)
		if GameTooltip then GameTooltip:Hide() end
	end
	local prev
	for _, s in ipairs(SPECS) do
		local b = CreateFrame("Button", nil, bar)
		b:SetSize(32, 32)
		b:SetHitRectInsets(4, 4, 4, 4)
		b.Icon = b:CreateTexture(nil, "OVERLAY")
		b.Icon:SetSize(16, 16)
		b.Icon:SetPoint("CENTER")
		if modern then
			b:SetNormalAtlas("common-button-square-gray-up")
			b:SetPushedAtlas("common-button-square-gray-down")
			b.Icon:SetAtlas(s[1])
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints(b.Icon)
			hl:SetAtlas(s[1])
			hl:SetBlendMode("ADD")
			hl:SetAlpha(0.4)
		else
			b:SetSize(18, 18)
			local bg = b:CreateTexture(nil, "BACKGROUND")
			bg:SetTexture(OLD)
			bg:SetSize(16, 16)
			bg:SetPoint("CENTER")
			bg:SetTexCoord(0.296875, 0.546875, 0.1484375, 0.2734375)
			if s[2] then
				b.Icon:SetTexture(OLD)
				b.Icon:SetTexCoord(s[2][1], s[2][2], s[2][3], s[2][4])
			else
				b.Icon:SetTexture("Interface\\Buttons\\UI-RefreshButton")
				b.Icon:SetSize(12, 12)
			end
			local hl = b:CreateTexture(nil, "HIGHLIGHT")
			hl:SetTexture(OLD)
			hl:SetSize(16, 16)
			hl:SetPoint("CENTER")
			hl:SetTexCoord(0.578125, 0.828125, 0.0078125, 0.1328125)
		end
		b:RegisterForClicks("AnyUp")
		if prev then b:SetPoint("LEFT", prev, "RIGHT", modern and -6 or 0, 0) else b:SetPoint("LEFT", bar, "LEFT", 0, 0) end
		prev = b
		local dir, click = s[5], s[4]
		b:SetScript("OnMouseDown", function() b.Icon:AdjustPointsOffset(1, -1) if dir then held = dir m.psTick() end end)
		b:SetScript("OnMouseUp", function() b.Icon:AdjustPointsOffset(-1, 1) held = nil end)
		b:SetScript("OnClick", function()
			if click then click() end
			if PlaySound and SOUNDKIT and SOUNDKIT.IG_INVENTORY_ROTATE_CHARACTER then PlaySound(SOUNDKIT.IG_INVENTORY_ROTATE_CHARACTER) end
		end)
		b:SetScript("OnEnter", function()
			bar:SetAlpha(1)
			if GameTooltip and s[3] then
				GameTooltip:SetOwner(b, "ANCHOR_TOP")
				GameTooltip:SetText(s[3], 1, 1, 1)
				GameTooltip:Show()
			end
		end)
		b:SetScript("OnLeave", leave)
	end
	if modern then bar:SetWidth(5 * 32 - 4 * 6) else bar:SetSize(5 * 18, 20) end
	m:EnableMouse(true)
	if m.EnableMouseWheel then m:EnableMouseWheel(true) end
	m:SetScript("OnMouseWheel", function(_, delta) zoom(delta) end)
	local function tick(_, elapsed)
		if m.psDrag then
			local x = GetCursorPosition()
			turn((x - m.psDrag) * 0.010)
			m.psDrag = x
		elseif held then
			turn(held * elapsed * PI2 * 0.5)
		else
			m:SetScript("OnUpdate", nil)
		end
	end
	-- the turning runs only while a button or the mouse is held: nothing ticks when the model is left alone
	m.psTick = function() m:SetScript("OnUpdate", tick) end
	m:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then m.psDrag = GetCursorPosition() m.psTick() end
	end)
	m:SetScript("OnMouseUp", function(_, button)
		if button == "LeftButton" then m.psDrag = nil leave() end
	end)
	m:SetScript("OnEnter", function() bar:Show() end)
	m:SetScript("OnLeave", leave)
	m:SetScript("OnHide", function() m.psDrag, held = nil, nil bar:Hide() m:SetScript("OnUpdate", nil) end)
	return bar
end

-- Frosted glass, the shared look for picture cards (dungeons, characters): a smoked pane with a
-- soft white sheen and a bright hairline on top, laid over whatever is behind it. The game has no
-- blur, so the frost is the wash and the sheen; it follows the theme's scrim colour.
-- flat = true paints the pane straight onto parent (under its own text) and returns the smoke
-- texture to anchor; otherwise it is its own frame for text to sit on.
function W.Glass(parent, height, alpha, flat)
	local g, host
	if flat then
		host = parent
		g = parent:CreateTexture(nil, "BACKGROUND", nil, 4)
		g.Smoke = g
	else
		g = CreateFrame("Frame", nil, parent)
		host = g
		g.Smoke = g:CreateTexture(nil, "BACKGROUND")
		g.Smoke:SetAllPoints(g)
	end
	if height then g:SetHeight(height) end
	g.Smoke:SetTexture(Theme.Media("white"))
	g.Sheen = host:CreateTexture(nil, "BACKGROUND", nil, 5)
	g.Sheen:SetTexture(Theme.Media("white"))
	g.Sheen:SetAllPoints(g)
	g.Line = host:CreateTexture(nil, "BORDER", nil, 7)
	g.Line:SetTexture(Theme.Media("white"))
	g.Line:SetHeight(1)
	g.Line:SetPoint("TOPLEFT", g, "TOPLEFT", 0, 0)
	g.Line:SetPoint("TOPRIGHT", g, "TOPRIGHT", 0, 0)
	W.Painter(g, function()
		local r, gg, b = Theme.Color("scrim")
		g.Smoke:SetVertexColor(r, gg, b, alpha or 0.62)
		if g.Sheen.SetGradient and CreateColor then
			g.Sheen:SetVertexColor(1, 1, 1, 1)
			g.Sheen:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0.02), CreateColor(1, 1, 1, 0.09))
		else
			g.Sheen:SetVertexColor(1, 1, 1, 0.05)
		end
		g.Line:SetVertexColor(1, 1, 1, 0.22)
	end)
	return g
end
