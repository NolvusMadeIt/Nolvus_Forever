local ADDON, ns = ...
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local WIDTH, HEIGHT = 560, 420
local PAD, HEAD_H, LIST_H, ROW_H, BTN_H, HINT_H = 16, 56, 132, 22, 28, 28
local LOCALS_SHOW = 1500

local E = {}
UI.LuaErrors = E

local F
local selected, shooting
local rows = {}
local lastToast = 0

local function fighting()
	if InCombatLockdown and InCombatLockdown() then return true end
	return UnitAffectingCombat and UnitAffectingCombat("player") and true or false
end

local function short(s, n)
	s = tostring(s or ""):gsub("^Interface[/\\]AddOns[/\\]", "")
	s = s:gsub("[\r\n].*", "")
	if #s > n then return s:sub(1, n - 1) .. "…" end
	return s
end

local function dump(e)
	if not e then return "" end
	local t = (e.at and e.at > 0 and date("%a %b %d %H:%M:%S %Y", e.at)) or date()
	local out = {
		L["Message: %s"]:format(e.msg or ""),
		L["Time: %s"]:format(t),
		L["Count: %s"]:format(tostring(e.count or 1)),
		L["Stack:"],
		e.stack ~= "" and e.stack or "—",
	}
	if e.locals and e.locals ~= "" then
		out[#out + 1] = L["Locals:"]
		if #e.locals > LOCALS_SHOW then
			out[#out + 1] = e.locals:sub(1, LOCALS_SHOW) .. "\n" .. L["Locals were cut short."]
		else
			out[#out + 1] = e.locals
		end
	end
	if e.stopped then
		out[#out + 1] = L["A repeating error was stopped so it would not freeze the game."]
	end
	return table.concat(out, "\n")
end

local function measureHeight(text, width)
	if not F then return 16 end
	local m = F.Measure
	if not m then
		m = F:CreateFontString(nil, "OVERLAY")
		m:Hide()
		Theme.Font(m, "label")
		m:SetJustifyH("LEFT")
		m:SetWordWrap(true)
		F.Measure = m
	end
	m:SetWidth(math.max(1, (width or 1) - 20))
	m:SetText(text or "")
	return (m:GetStringHeight() or 16) + 16
end

local function fitDetail()
	if not (F and F.Detail and F.Box) then return end
	local view = F.Detail:GetHeight() or 1
	local width = math.max(1, F.Detail:GetWidth() or (WIDTH - PAD * 2))
	F.Detail.Child:SetWidth(width)
	F.Box:SetWidth(width)
	local h = math.max(view, measureHeight(F.Box.psText or F.Box:GetText() or "", width))
	F.Box:SetHeight(h)
	W.SetScrollContent(F.Detail, h, view)
	W.ScrollTo(F.Detail, 0)
end

local function setDump(text)
	if not (F and F.Box) then return end
	W.SetCopyText(F.Box, text or "")
	fitDetail()
end

local function layoutButtons()
	if not F then return end
	local gap, x = 8, PAD
	for _, b in ipairs({ F.Copy, F.Report, F.Clear }) do
		local w = b.psFixedWidth or (b.Label and (b.Label:GetStringWidth() + 24) or 80)
		b:SetWidth(w)
		b:ClearAllPoints()
		b:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", x, PAD)
		x = x + w + gap
	end
end

local function selectRow(index, keepScroll)
	local list = ns.Errors and ns.Errors() or {}
	if index < 1 then index = 1 end
	if index > #list then index = #list end
	selected = index
	for i, row in ipairs(rows) do
		local on = i == selected
		row.bg:SetShown(on)
		if row.Label then
			if on then W.Color(row.Label, "accent") else W.Color(row.Label, "text") end
		end
	end
	local e = list[selected]
	if F and F.Box then
		setDump(e and dump(e) or "")
	end
	if F and F.Status then
		if e and e.stopped then
			F.Status:SetText(L["A repeating error was stopped so it would not freeze the game."])
		elseif F.Status.psShot then
			-- keep screenshot status until the next refresh without a shot flag
		else
			F.Status:SetText(e and L["Selected for you: copy it with Ctrl+C (Cmd+C on a Mac), then press Escape."] or L["No errors"])
		end
	end
end

local function refreshList()
	if not F then return end
	local list = ns.Errors and ns.Errors() or {}
	local child = F.List.Child
	for i = 1, #list do
		local row = rows[i]
		if not row then
			row = CreateFrame("Button", nil, child)
			row:SetHeight(ROW_H)
			row.bg = row:CreateTexture(nil, "BACKGROUND")
			row.bg:SetAllPoints(row)
			row.bg:SetColorTexture(1, 1, 1, 0.08)
			row.bg:Hide()
			row.Label = W.Text(row, "small", "text")
			row.Label:SetPoint("LEFT", row, "LEFT", 8, 0)
			row.Label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
			row.Label:SetJustifyH("LEFT")
			row.Label:SetWordWrap(false)
			row:SetScript("OnClick", function(self) F.Status.psShot = nil; selectRow(self.psIndex) end)
			rows[i] = row
		end
		row.psIndex = i
		row:Show()
		row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * ROW_H)
		row:SetPoint("RIGHT", child, "RIGHT", 0, 0)
		row.Label:SetText(L["%dx %s"]:format(list[i].count or 1, short(list[i].msg, 72)))
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	local h = math.max(1, #list * ROW_H)
	child:SetWidth(F.List:GetWidth() or (WIDTH - PAD * 2))
	W.SetScrollContent(F.List, h, F.List:GetHeight() or LIST_H)
	if #list == 0 then
		selected = 0
		setDump(L["No errors"])
		F.Status.psShot = nil
		F.Status:SetText(L["No errors"])
	else
		if not selected or selected < 1 or selected > #list then selected = #list end
		selectRow(selected)
	end
	layoutButtons()
end

local function build()
	if F then return F end
	F = CreateFrame("Frame", "NolvusLuaErrors", UIParent)
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:SetSize(WIDTH, HEIGHT)
	F:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	F:Hide()
	Theme.Skin(F, "window")

	local head = CreateFrame("Frame", nil, F)
	head:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	head:SetHeight(HEAD_H)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() F:StartMoving() end)
	head:SetScript("OnDragStop", function() F:StopMovingOrSizing() end)
	F.Band = Theme.Band(head, "BACKGROUND", -5)
	F.Band:SetAllPoints(head)
	F.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, HEAD_H))
	W.Haze(head, { width = WIDTH * 0.9, height = HEAD_H })
	W.Rim(F, { width = WIDTH * 0.7 })
	F.Close = W.IconButton(head, "close", 28, L["Close"], function() F:Hide() end, 14)
	F.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -14)
	F.Title = W.Text(head, "title", "text")
	F.Grab = CreateFrame("Button", nil, head)
	F.Grab:SetSize(28, 28)
	F.Grab:SetPoint("RIGHT", F.Close, "LEFT", -4, 0)
	F.Grab:EnableMouse(true)
	F.Grab:RegisterForDrag("LeftButton")
	F.Grab:SetScript("OnDragStart", function() F:StartMoving() end)
	F.Grab:SetScript("OnDragStop", function() F:StopMovingOrSizing() end)
	F.Grab.Bars = {}
	for i = 1, 3 do
		local bar = F.Grab:CreateTexture(nil, "ARTWORK")
		bar:SetTexture(Theme.Media("white"))
		bar:SetSize(14, 2)
		bar:SetPoint("CENTER", F.Grab, "CENTER", 0, 6 - (i - 1) * 6)
		W.Color(bar, "textDim")
		F.Grab.Bars[i] = bar
	end
	F.Grab:SetScript("OnEnter", function(self)
		for _, bar in ipairs(self.Bars) do W.Color(bar, "iconHover") end
		W.Tooltip(self, "ANCHOR_LEFT", L["Drag to move."])
	end)
	F.Grab:SetScript("OnLeave", function(self)
		for _, bar in ipairs(self.Bars) do W.Color(bar, "textDim") end
		W.HideTooltip(self)
	end)

	F.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
	F.Title:SetPoint("RIGHT", F.Grab, "LEFT", -8, 0)
	F.Title:SetJustifyH("LEFT")
	F.Title:SetWordWrap(false)
	F.Title:SetText(L["Lua errors"])

	F.List = W.Scroll(F)
	F.List:SetPoint("TOPLEFT", F, "TOPLEFT", PAD, -(HEAD_H + 8))
	F.List:SetPoint("TOPRIGHT", F, "TOPRIGHT", -PAD, -(HEAD_H + 8))
	F.List:SetHeight(LIST_H)

	F.Detail = W.Scroll(F)
	F.Detail:SetPoint("TOPLEFT", F.List, "BOTTOMLEFT", 0, -10)
	F.Detail:SetPoint("TOPRIGHT", F.List, "BOTTOMRIGHT", 0, -10)
	F.Detail:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", PAD, PAD + BTN_H + HINT_H + 8)
	F.Detail:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -PAD, PAD + BTN_H + HINT_H + 8)
	F.Detail:SetScript("OnSizeChanged", function() fitDetail() end)

	F.Box = W.CopyBox(F.Detail.Child, { lines = 10 })
	F.Box:ClearAllPoints()
	F.Box:SetPoint("TOPLEFT", F.Detail.Child, "TOPLEFT", 0, 0)
	F.Box:SetPoint("RIGHT", F.Detail.Child, "RIGHT", 0, 0)
	if F.Box.SetMaxLetters then F.Box:SetMaxLetters(12000) end
	F.Box:SetScript("OnEscapePressed", function() F:Hide() end)
	F.Box:EnableMouseWheel(true)
	F.Box:SetScript("OnMouseWheel", function(_, delta)
		local wheel = F.Detail:GetScript("OnMouseWheel")
		if wheel then wheel(F.Detail, delta) end
	end)

	F.Copy = W.Button(F, L["Copy and screenshot"], function()
		if not F.Box then return end
		F.Box:SetFocus()
		F.Box:HighlightText()
		shooting = true
		F.Status.psShot = true
		if Screenshot then
			if C_Timer and C_Timer.After then
				C_Timer.After(0.1, function() Screenshot() end)
			else
				Screenshot()
			end
		end
	end, { primary = true, height = BTN_H })
	F.Report = W.Button(F, L["Report a problem"], function()
		if UI.ShowReport then UI.ShowReport("error") end
	end, { height = BTN_H })
	F.Clear = W.Button(F, L["Clear"], function()
		if ns.ClearErrors then ns.ClearErrors() end
		F.Status.psShot = nil
		refreshList()
	end, { height = BTN_H })

	F.Status = W.Text(F, "note", "textDim")
	F.Status:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", PAD, PAD + BTN_H + 4)
	F.Status:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -PAD, PAD + BTN_H + 4)
	F.Status:SetHeight(HINT_H)
	F.Status:SetJustifyH("LEFT")
	F.Status:SetJustifyV("TOP")
	F.Status:SetWordWrap(true)

	F:SetScript("OnShow", function(self)
		Anim.To(self, "alpha", 0, 1, Anim.FAST, "out")
		if ns.MarkErrorsRead then ns.MarkErrorsRead() end
		refreshList()
		if ns.Maps and ns.Maps.RefreshErrorBadge then ns.Maps.RefreshErrorBadge() end
	end)
	ns.CloseOnEscape("NolvusLuaErrors")
	if ns.Gamepad and ns.Gamepad.Register then ns.Gamepad.Register(F, {}) end
	return F
end

function E.Show()
	build()
	if ns.MarkErrorsRead then ns.MarkErrorsRead() end
	refreshList()
	F:Show()
	F:Raise()
	if F.Box then
		F.Box:SetFocus()
		F.Box:HighlightText()
	end
	if ns.Maps and ns.Maps.RefreshErrorBadge then ns.Maps.RefreshErrorBadge() end
end

function E.Shown()
	return F and F:IsShown() and true or false
end

local toast
local function buildToast()
	if toast then return toast end
	toast = CreateFrame("Button", "NolvusErrorToast", UIParent)
	toast:SetFrameStrata("DIALOG")
	toast:SetHeight(40)
	toast:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local bg = toast:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(toast)
	bg:SetColorTexture(0, 0, 0, 0.8)
	local hl = toast:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(toast)
	hl:SetColorTexture(1, 1, 1, 0.06)
	local icon = W.Tex(toast, "ARTWORK", "logo")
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
		if which == "RightButton" then self:Hide() return end
		self:Hide()
		E.Show()
	end)
	toast:Hide()
	return toast
end

local function showToast(title, sub)
	local t = buildToast()
	t.Title:SetText(title)
	t.Sub:SetText(sub)
	t:SetWidth(math.floor(math.max(t.Title:GetStringWidth() or 0, t.Sub:GetStringWidth() or 0) + 52))
	t:ClearAllPoints()
	local btn = _G.NolvusMinimapButton
	if btn and btn:IsShown() then
		local bx = btn:GetCenter()
		if bx and bx * (btn:GetEffectiveScale() or 1) < (UIParent:GetWidth() * UIParent:GetEffectiveScale()) / 2 then
			t:SetPoint("LEFT", btn, "RIGHT", 4, 0)
		else
			t:SetPoint("RIGHT", btn, "LEFT", -4, 0)
		end
	else
		t:SetPoint("TOP", UIParent, "TOP", 0, -80)
	end
	t:Show()
	lastToast = GetTime and GetTime() or 0
end

function E.Notify()
	local list = ns.Errors and ns.Errors() or {}
	local unread = ns.ErrorUnread and ns.ErrorUnread() or 0
	if F and F:IsShown() then
		if ns.MarkErrorsRead then ns.MarkErrorsRead() end
		refreshList()
	elseif unread > 0 and not fighting() and not (ns.ErrorsFlooded and ns.ErrorsFlooded()) then
		E.Show()
	elseif unread > 0 then
		local now = GetTime and GetTime() or 0
		if now - lastToast > 8 then
			local n = #list
			local title = n == 1 and L["Lua error"] or L["%d Lua errors"]:format(n)
			local sub = fighting() and L["Lua error saved. Open it when you are out of combat."] or L["Lua error saved."]
			if ns.ErrorsFlooded and ns.ErrorsFlooded() then
				sub = L["A repeating error was stopped so it would not freeze the game."]
			end
			showToast(title, sub)
		end
	elseif toast then
		toast:Hide()
	end
	if ns.Maps and ns.Maps.RefreshErrorBadge then ns.Maps.RefreshErrorBadge() end
end

ns.OnLuaError = E.Notify

ns.On("SHOW_LUA_ERRORS", function() E.Show() end)

local function shotDone(ok)
	if not shooting then return end
	shooting = false
	if F and F:IsShown() then
		F.Status.psShot = true
		F.Status:SetText(ok and L["Screenshot taken. Copy the selected text with Ctrl+C (Cmd+C on a Mac)."] or L["The screenshot failed. Try again."])
		if ok and F.Box then
			F.Box:SetFocus()
			F.Box:HighlightText()
		end
	end
end
ns.RegisterEvent("SCREENSHOT_SUCCEEDED", function() shotDone(true) end)
ns.RegisterEvent("SCREENSHOT_FAILED", function() shotDone(false) end)

ns.OnLogin(function()
	if ns.Maps and ns.Maps.RefreshErrorBadge then ns.Maps.RefreshErrorBadge() end
end)
