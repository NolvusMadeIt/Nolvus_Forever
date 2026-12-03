











local ns = NolvusQuests
local Theme = ns and ns.Theme
local I = ns and ns.ThemeInternal
if not (Theme and I and Theme.SKIN_PAINT) or Theme.SKIN_PAINT.hearth then return end

local P = Theme.Paint
local fill, hoverWash, bare, hideBorder, HOUSE_PAINT = P.fill, P.hoverWash, P.bare, P.hideBorder, P.house
local get, isColor, shifted, shadowFor, veilAlpha = I.get, I.isColor, I.shifted, I.shadowFor, I.veilAlpha

local function store(f)
	local d = f.psSkin
	d.kit = d.kit or {}
	return d.kit
end



local function board(f, top, bottom)
	local k = store(f)
	local t = k.board
	if not t then
		t = f:CreateTexture(nil, "BACKGROUND", nil, -7)
		t:SetTexture(Theme.Media("white"))
		t:SetAllPoints(f)
		k.board = t
	end
	if f.psSkin.bg then f.psSkin.bg:Hide() end
	if t.SetGradient and CreateColor then
		t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1), CreateColor(top[1], top[2], top[3], top[4] or 1))
	else
		t:SetVertexColor(top[1], top[2], top[3], top[4] or 1)
	end
	t:Show()
	return t
end




local EMBER_H = 120
local function ember(f, alpha)
	local k = store(f)
	local g = k.ember
	if not g then
		g = f:CreateTexture(nil, "BACKGROUND", nil, -6)
		g:SetTexture(Theme.Media("glow"))
		g:SetTexCoord(0, 1, 0.5, 1)
		g:SetBlendMode("ADD")
		g:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		g:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
		k.ember = g
	end
	local h = f.GetHeight and f:GetHeight() or 0
	g:SetHeight(h > 0 and math.min(EMBER_H, h) or EMBER_H)
	local r, gg, b = Theme.Color("ember")
	g:SetVertexColor(r, gg, b, alpha)
	g:Show()
	return g
end


local function bareBoard(f)
	bare(f)
	local k = f.psSkin.kit
	if k then
		if k.board then k.board:Hide() end
		if k.ember then k.ember:Hide() end
	end
end




local function plank(f)
	if f.psPrimary then
		local k = f.psSkin.kit
		if k and k.board then k.board:Hide() end
		fill(f):SetVertexColor(Theme.Color("control"))
	else
		local top = { Theme.Color("control") }
		board(f, top, shifted(top, -0.06))
	end
	local r, g, b = Theme.Color("frameEdge")
	Theme.Border(f, r, g, b, 0.6)
	hoverWash(f)
end

Theme.SKIN_PAINT.hearth = {





	window = function(f)
		if f.psBare then return bareBoard(f) end
		local a = veilAlpha(f, "bg")
		local top, bottom = { Theme.Color("bg") }, { Theme.Color("bgBottom") }
		if isColor(f.psBgColor) then
			top = { f.psBgColor[1], f.psBgColor[2], f.psBgColor[3] }
			bottom = shifted(top, -0.08)
		end
		top[4], bottom[4] = a, a
		board(f, top, bottom)


		ember(f, ((f.psGuide or f.psLight) and 0.2 or 0.16) * math.min(1, a + 0.2))
		local shown, size = Theme.WindowBorder()
		if shown and not f.psNoBorder then
			local br, bg, bb, ba = Theme.Color("windowBorder")
			Theme.Border(f, br, bg, bb, ba, nil, size)
		else
			hideBorder(f)
		end
		if get("ui.shadow") == false then
			if f.psShadow then f.psShadow:Hide() end
			return
		end
		local s = shadowFor(f)
		local sr, sg, sb, sa = Theme.Color("shadow")
		for i = 1, #s.parts do s.parts[i]:SetVertexColor(sr, sg, sb, sa * math.min(1, a + 0.1)) end
		s:Show()
	end,


	panel = function(f)
		if f.psBare then return bare(f) end
		fill(f):SetVertexColor(Theme.Color(f.psMenu and "menuBg" or "panel"))
		Theme.Border(f, Theme.Color("frameEdgeDark"))
	end,

	tile = function(f)
		local r, g, b = Theme.Color("shade")
		fill(f):SetVertexColor(r, g, b, 0.35)
		Theme.Border(f, Theme.Color("titleLine"))
		hoverWash(f)
	end,
	sidebar = function(f)
		fill(f):SetVertexColor(Theme.Color("sidebar"))
	end,
	inset = function(f)
		local r, g, b = Theme.Color("shade")
		fill(f):SetVertexColor(r, g, b, 0.4)
		hideBorder(f)
	end,




	button = function(f)
		if f.psTextButton then return plank(f) end
		local r, g, b = Theme.Color("shade")
		fill(f):SetVertexColor(r, g, b, 0.35)
		Theme.Border(f, Theme.Color("titleLine"))
		hoverWash(f)
	end,
	dropdown = plank,
	editbox = function(f)
		fill(f):SetVertexColor(Theme.Color("inputBg"))
		if f.psFocused then
			local r, g, b = Theme.Accent()
			Theme.Border(f, r, g, b, 0.8)
		else
			Theme.Border(f, Theme.Color("frameEdgeDark"))
		end
	end,


	checkbox = function(f)
		HOUSE_PAINT.checkbox(f)
		local d = f.psSkin
		d.box:SetSize(15, 15)
		if f.psOnWorld then return end
		fill(d.box):SetVertexColor(Theme.Color("inputBg"))
		Theme.Border(d.box, Theme.Color("box"))
	end,
}
