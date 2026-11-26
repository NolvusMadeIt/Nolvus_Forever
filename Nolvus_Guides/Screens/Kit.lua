-- Nolvus Guides: small building blocks the 3.0 screens share (a scrolling row list, a panel, a
-- multi-line editor). Built on the main window's own widgets (Shell\Widgets.lua), so every
-- look and theme setting applies.
local _, NG = ...
local ns = NG.Legacy
local W, Theme = ns.Widgets, ns.Theme

local K = {}
NG.ScreenKit = K
local max = math.max

-- A scrolling list of one-line rows. items: { text, sub, icon, color, data }.
function K.List(parent, rowH)
	local sf = W.Scroll(parent)
	sf.psRowH = rowH or 24
	sf.psRows = {}
	return sf
end

local function rowAt(sf, i)
	local r = sf.psRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, sf.Child)
	r:SetHeight(sf.psRowH)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(r)
	hl:SetTexture(Theme.Media("white"))
	hl:SetVertexColor(1, 1, 1, 0.06)
	r.Sel = r:CreateTexture(nil, "BACKGROUND")
	r.Sel:SetAllPoints(r)
	r.Sel:SetTexture(Theme.Media("white"))
	r.Sel:Hide()
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(16, 16)
	r.Icon:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.Text = W.Text(r, "body", "text")
	r.Sub = W.Text(r, "small", "textMuted")
	r.Sub:SetJustifyH("RIGHT")
	r.Sub:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	r.Text:SetPoint("RIGHT", r.Sub, "LEFT", -8, 0)
	r:SetScript("OnClick", function(self, button)
		if sf.psOnClick and self.psItem then sf.psOnClick(self.psItem, button) end
	end)
	r:SetScript("OnEnter", function(self)
		local it = self.psItem
		if it and it.tip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(it.text or "", 1, 1, 1)
			for _, l in ipairs(it.tip) do GameTooltip:AddLine(l, 0.85, 0.85, 0.85, true) end
			GameTooltip:Show()
		end
	end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	sf.psRows[i] = r
	return r
end

function K.SetItems(sf, items, onClick, selected)
	sf.psOnClick = onClick
	local w = max(100, sf:GetWidth() - 12)
	sf.Child:SetWidth(w)
	local h = sf.psRowH
	for i, it in ipairs(items) do
		local r = rowAt(sf, i)
		r.psItem = it
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", 0, -(i - 1) * h)
		r:SetWidth(w)
		if it.icon then
			r.Icon:SetTexture(it.icon)
			r.Icon:Show()
			r.Text:SetPoint("LEFT", r, "LEFT", 28, 0)
		else
			r.Icon:Hide()
			r.Text:SetPoint("LEFT", r, "LEFT", it.indent or 8, 0)
		end
		r.Text:SetText(it.text or "")
		W.Color(r.Text, it.color or (it.header and "accent") or "text")
		r.Sub:SetText(it.sub or "")
		local on = selected ~= nil and it.data ~= nil and it.data == selected
		r.Sel:SetShown(on)
		if on then r.Sel:SetVertexColor(Theme.Accent()) r.Sel:SetAlpha(0.18) end
		r:EnableMouse(not it.header)
		r:Show()
	end
	for i = #items + 1, #sf.psRows do sf.psRows[i]:Hide() end
	sf.Child:SetHeight(max(1, #items * h))
	W.SetScrollContent(sf, #items * h, sf:GetHeight())
end

-- A panel with a title line and a wrapped text below.
function K.Panel(parent)
	local p = W.RowPanel(parent)
	p.Title = W.Text(p, "heading", "text")
	p.Title:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -12)
	p.Title:SetPoint("RIGHT", p, "RIGHT", -14, 0)
	p.Body = W.Text(p, "body", "textDim")
	p.Body:SetWordWrap(true)
	p.Body:SetJustifyV("TOP")
	p.Body:SetPoint("TOPLEFT", p.Title, "BOTTOMLEFT", 0, -8)
	p.Body:SetPoint("RIGHT", p, "RIGHT", -14, 0)
	return p
end

-- A multi-line editor that scrolls; e.Scroll is its frame for placing.
function K.Editor(parent)
	local sf = W.Scroll(parent)
	local e = CreateFrame("EditBox", nil, sf.Child)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetTextInsets(10, 10, 8, 8)
	Theme.Font(e, "body")
	W.Color(e, "text")
	e:SetPoint("TOPLEFT", sf.Child, "TOPLEFT", 0, 0)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	local bg = W.RowPanel(sf)
	bg:SetAllPoints(sf)
	bg:SetFrameLevel(max(0, sf:GetFrameLevel() - 1))
	local function fit()
		local h = max(sf:GetHeight(), (e:GetHeight() or 0))
		sf.Child:SetHeight(h)
		W.SetScrollContent(sf, h, sf:GetHeight())
	end
	e:SetScript("OnTextChanged", function(self, user)
		fit()
		if self.psOnChange then self.psOnChange(user) end
	end)
	e:SetScript("OnCursorChanged", function(self, _, y, _, h)
		local top = sf:GetVerticalScroll()
		local view = sf:GetHeight()
		y = -y
		if y < top then W.ScrollTo(sf, y)
		elseif y + h > top + view then W.ScrollTo(sf, y + h - view + 8) end
	end)
	sf:SetScript("OnMouseDown", function() e:SetFocus() end)
	e.Scroll = sf
	function e:Layout(w, h)
		sf:SetSize(w, h)
		sf.Child:SetWidth(w - 12)
		e:SetWidth(w - 12)
		if (e:GetHeight() or 0) < h then e:SetHeight(h) end
		fit()
	end
	return e
end

function K.Button(parent, text, onClick, opts) return W.Button(parent, text, onClick, opts or { compact = true }) end
function K.Text(parent, role, color) return W.Text(parent, role, color) end
