



















local ADDON, ns = (...), NolvusQuests
local Theme = {}
ns.Theme = Theme

local type, pairs, ipairs, pcall, floor = type, pairs, ipairs, pcall, math.floor
local format = string.format

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\"








local DEFAULT_ACCENT, SHARED = ns.House.DEFAULT_ACCENT, ns.House.SHARED




local ART = {
	mapUnexplored = { 0.6, 0.66, 0.9, 1 },
	haze = { 0.29, 0.376, 0.667, 0.25 },
}






local BRAND = {
	discord = { 0.345, 0.396, 0.949, 1 },
}

local SCHEMES = ns.House.SCHEMES
Theme.SCHEMES = SCHEMES


local HOUSE_SCHEME, EXPERIMENTAL = {}, ns.House.EXPERIMENTAL
for _, s in pairs(SCHEMES) do HOUSE_SCHEME[s] = true end
Theme.SCHEME_ORDER = { "dusk", "night", "graphite" }


local function hex(s, a)
	local r, g, b = s:match("#?(%x%x)(%x%x)(%x%x)")
	return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, a or 1 }
end
Theme.HexColor = hex


















local SKIN_PALETTES = {
	halo = {
		bg = hex("080604", 0.84), panel = hex("120E0A", 0.97), panelAlt = hex("FFFFFF", 0.06),
		sidebar = hex("080604", 0), footer = hex("080604", 0), sky = hex("080604", 0),
		text = hex("F4EFE6"), textDim = hex("C2B9A9"), textMuted = hex("8F8778"), textOff = hex("6E675C"),
		cardTitle = hex("FFFFFF"), title = hex("F4EFE6"), ink = hex("FFFFFF"), star = hex("FFFFFF", 0), shade = hex("000000"),
		scrim = hex("080604"), onAccent = hex("17130E"), shadow = hex("080604", 0.72),
		accent = hex("FFD100"),
		veil = hex("080604", 0.6), veilWindow = hex("080604", 0.84), menuBg = hex("120E0A"),
		inputBg = hex("000000", 0.35), control = hex("FFFFFF", 0.06),
		accentLine = hex("FFD100", 0.35), padSelect = hex("FFD100", 0.12), chipAccent = hex("FFD100", 0.16),
		separator = hex("FFFFFF", 0.12), rowLine = hex("FFFFFF", 0.08),
		border = hex("FFFFFF", 0.14), divider = hex("FFFFFF", 0.12), hover = hex("FFFFFF", 0.07),
		selected = hex("FFFFFF", 0.08), toggle = hex("FFFFFF", 0.16), track = hex("FFFFFF", 0.18),
		progress = hex("FFFFFF", 0.12), chip = hex("FFFFFF", 0.08), box = hex("FFFFFF", 0.35),
		thumb = hex("F4EFE6"), swatch = hex("FFFFFF", 0.25), watermark = hex("FFFFFF", 0.028), mover = hex("FFFFFF", 0.06),
		success = hex("5FD068"), arrive = hex("5FD068"), todo = hex("FFD100"), warning = hex("FF9A3C"),
		later = hex("FF9A3C"), danger = hex("FF9A3C"), manual = hex("B49CFF"), skipped = hex("5CC8D6"),
		icon = hex("C2B9A9"), iconHover = hex("F4EFE6"), buttonText = hex("F4EFE6"), personName = hex("8CCBFF"), tabRest = hex("C2B9A9"),
		rowLabel = hex("F4EFE6"), navRest = hex("C2B9A9"),
		link = hex("8CCBFF"), npc = hex("8CCBFF"), quest = hex("FFE07A"), place = hex("F5AD85"),
		rare = hex("FF8052"), dungeon = hex("A385FF"), experimental = hex("CF8CFF"), discord = hex("5865F2"),
	},
	hearth = {




		bg = hex("2A1A0F", 0.95), bgBottom = hex("160D07", 0.95), panel = hex("2C1A0F", 0.97), panelAlt = hex("3B2616"),
		sidebar = hex("1C1109"), footer = hex("1A1009"), sky = hex("432814"), skyBottom = hex("2A1A0F"),


		text = hex("F5E9D3"), textDim = hex("D2BE9C"), textMuted = hex("B39D79"), textOff = hex("85705A"),
		title = hex("FFD9A0"), cardTitle = hex("FFD9A0"), ink = hex("FFF4E0"), star = hex("FFFFFF", 0), shade = hex("140A04"),
		scrim = hex("1A0F08"), onAccent = hex("1F120A"), shadow = hex("0D0704", 0.7),


		accent = hex("FF9440"), ember = hex("FF7A2E"),
		veil = hex("000000", 0), veilWindow = hex("000000", 0), menuBg = hex("2C1A0F"),
		inputBg = hex("140A04", 0.55), control = hex("3B2616"),
		accentLine = hex("FF9440", 0.5), padSelect = hex("FF9440", 0.14), chipAccent = hex("FF9440", 0.18),

		separator = hex("C8905A", 0.35), rowLine = hex("FFE0B0", 0.06),
		border = hex("8A5A2B", 0.55), windowEdge = hex("7A4A22"), divider = hex("C8905A", 0.22), hover = hex("FFB070", 0.1),
		selected = hex("FF9440", 0.12), toggle = hex("FFE0B0", 0.14), track = hex("FFE0B0", 0.14),
		progress = hex("FFE0B0", 0.13), chip = hex("FFE0B0", 0.08), box = hex("B07A3C"),
		thumb = hex("C8905A", 0.6), swatch = hex("FFFFFF", 0.25), watermark = hex("FFD9A0", 0.035), mover = hex("FF9440", 0.12),
		frameEdge = hex("B07A3C"), frameEdgeDark = hex("5A3618"), titleLine = hex("9A6430"),

		success = hex("8FD66E"), arrive = hex("8FD66E"), todo = hex("FF9440"), warning = hex("FFB84D"),
		later = hex("FFB84D"), danger = hex("FF7A5C"), manual = hex("D6A6FF"), skipped = hex("7FD0E0"), experimental = hex("E0A6FF"),
		icon = hex("D2BE9C"), iconHover = hex("FFD9A0"), buttonText = hex("F5E9D3"), personName = hex("FFD9A0"), tabRest = hex("B39D79"),
		rowLabel = hex("F5E9D3"), navRest = hex("D2BE9C"),
		link = hex("FFB070"), discord = hex("5865F2"),
	},
}




local gamePalette
do
	local GAME_BASE = {
		bg = hex("1E170D", 0.95), bgBottom = hex("090704", 0.95), panel = hex("000000", 0.92), panelAlt = hex("000000"),
		sidebar = hex("000000", 0.3), footer = hex("000000", 0), sky = hex("2C200C"), skyBottom = hex("150F06"),
		text = hex("FFFFFF"), textDim = hex("CCCCCC"), textMuted = hex("9D9D9D"), textOff = hex("808080"),
		cardTitle = hex("FFFFFF"), title = hex("FFD100"), ink = hex("FFFFFF"), star = hex("FFFFFF", 0), shade = hex("000000"),
		scrim = hex("000000"), onAccent = hex("17130E"), shadow = hex("000000", 0.7),
		accent = hex("FFD100"),
		veil = hex("000000", 0), veilWindow = hex("000000", 0), menuBg = hex("000000"),
		inputBg = hex("000000"), control = hex("000000"),
		accentLine = hex("9A7A34", 0.6), padSelect = hex("FFD100", 0.14), chipAccent = hex("FFD100", 0.16),
		separator = hex("9A7A34", 0.45), rowLine = hex("FFFFFF", 0.06),
		border = hex("6B6B6B"), windowEdge = hex("5C4518"), divider = hex("9A7A34", 0.45), hover = hex("FFD100", 0.12),
		selected = hex("6E96FF", 0.28), toggle = hex("000000"), track = hex("000000"),
		progress = hex("000000", 0.75), chip = hex("000000", 0.6), box = hex("8A7A5A"),
		thumb = hex("FFE27A"), swatch = hex("FFFFFF", 0.25), watermark = hex("FFFFFF", 0.028), mover = hex("FFD100", 0.12),
		frameEdge = hex("9A7A34"), frameEdgeDark = hex("5C4518"), titleLine = hex("6B5420"),
		success = hex("1EFF00"), arrive = hex("58C04A"), todo = hex("FFD100"), warning = hex("FF8040"),
		later = hex("FF8040"), danger = hex("FF8040"), manual = hex("C77DFF"), skipped = hex("71D5FF"),
		icon = hex("FFD100"), iconHover = hex("FFD100"), buttonText = hex("FFD100"), personName = hex("FFD100"), tabRest = hex("A38D58"),
		rowLabel = hex("FFFFFF"), navRest = hex("CCCCCC"),
		link = hex("FFD100"), npc = hex("FFFFFF"), discord = hex("5865F2"),

		experimental = hex("C77DFF"),
	}
	function gamePalette(over)
		local p = {}
		for k, v in pairs(GAME_BASE) do p[k] = v end
		for k, v in pairs(over) do p[k] = v end
		return p
	end
end
SKIN_PALETTES.forever = gamePalette({
	bg = hex("000000", 0.96), bgBottom = hex("000000", 0.96), sidebar = hex("000000", 0.25),
	textDim = hex("AE9D81"), tabRest = hex("FFD100"), icon = hex("CEB282"), iconHover = hex("F2D199"),

	rowLabel = hex("FFD100"), navRest = hex("FFD100"), cardTitle = hex("FFD100"),
	separator = hex("AE9D81", 0.35), divider = hex("AE9D81", 0.35), accentLine = hex("AE9D81", 0.5),
	border = hex("5C4A30"), windowEdge = hex("5C4A30"), hover = hex("FFD100", 0.1), selected = hex("FFD100", 0.14),


	dungeon = hex("BBA6FF"),

	experimental = hex("DCA6FF"),
})





SKIN_PALETTES.blizzard = gamePalette({
	bg = hex("000000", 0.96), bgBottom = hex("000000", 0.96), sidebar = hex("000000", 0.25),
	accent = hex("D9D9D9"), accentLine = hex("D9D9D9", 0.45), padSelect = hex("FFFFFF", 0.1), chipAccent = hex("FFFFFF", 0.12),
	mover = hex("FFFFFF", 0.08),
	icon = hex("E8E8E8"), iconHover = hex("FFFFFF"), tabRest = hex("A8A8A8"), rowLabel = hex("FFD100"), navRest = hex("FFD100"),
	cardTitle = hex("FFD100"),
	separator = hex("3A3A3A"), divider = hex("3A3A3A"),
	border = hex("404040"), windowEdge = hex("404040"), hover = hex("FFFFFF", 0.08), selected = hex("FFFFFF", 0.1),
})





SKIN_PALETTES.classic = gamePalette({
	bg = hex("0D0D1C", 0.92), bgBottom = hex("0D0D1C", 0.92), panel = hex("171730", 0.95), menuBg = hex("171730"), sidebar = hex("000000", 0),
	icon = hex("FFD100"), iconHover = hex("FFFFFF"), tabRest = hex("B8A14F"), rowLabel = hex("FFD100"), navRest = hex("FFD100"),
	cardTitle = hex("FFD100"),
	separator = hex("969696", 0.35), divider = hex("969696", 0.25), accentLine = hex("969696", 0.6),
	border = hex("696969"), windowEdge = hex("696969"), hover = hex("FFD100", 0.1), selected = hex("FFD100", 0.14),
	control = hex("000000", 0.4), inputBg = hex("000000", 0.6), chip = hex("000000", 0.5),
})
Theme.SKIN_PALETTES = SKIN_PALETTES
Theme.SKIN_ORDER = { "nolvusquests", "halo", "hearth", "forever", "blizzard", "classic" }






local HIDDEN_SKINS = {}

Theme._testShowHidden = false


local GAME_SKINS = { forever = true, blizzard = true, classic = true }




local SKINS, SCHEME_INFO, FAILED = {}, {}, {}




local CTX = {}


local EXTRA_FAMILIES = {}

local readTokens, readFont, failSkin
Theme.GROUNDS = { "bg", "panel", "panelAlt", "sidebar", "footer", "sky" }


local WASH = {
	border = 0.08, divider = 0.08, hover = 0.06, selected = 0.09, progress = 0.08, track = 0.12,
	toggle = 0.14, box = 0.22, thumb = 0.22, swatch = 0.25, chip = 0.07, watermark = 0.028, mover = 0.06,
}
Theme.WASH = WASH


local SCHEME_WASH = {
	dusk = { border = 0.1, divider = 0.1, selected = 0.12, hover = 0.07 },
	graphite = { border = 0.1, divider = 0.1, selected = 0.12, hover = 0.07 },
	ellesmere = { border = 0.1, divider = 0.1, selected = 0.12, hover = 0.07 },
}


Theme.LEGIBLE = { text = 7, textDim = 4.5, textMuted = 4.5 }





local function toLinear(c)
	if c <= 0.04045 then return c / 12.92 end
	return ((c + 0.055) / 1.055) ^ 2.4
end

local function toGamma(c)
	if c <= 0 then return 0 end
	c = c <= 0.0031308 and 12.92 * c or 1.055 * c ^ (1 / 2.4) - 0.055
	return c > 1 and 1 or c
end

local function cbrt(x)
	if x < 0 then return -((-x) ^ (1 / 3)) end
	return x ^ (1 / 3)
end

local function toLab(r, g, b)
	r, g, b = toLinear(r), toLinear(g), toLinear(b)
	local l = cbrt(0.4122214708 * r + 0.5363151677 * g + 0.0514459929 * b)
	local m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
	local s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
	return 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
end

local function fromLab(L, a, b)
	local l = (L + 0.3963377774 * a + 0.2158037573 * b) ^ 3
	local m = (L - 0.1055613458 * a - 0.0638541728 * b) ^ 3
	local s = (L - 0.0894841775 * a - 1.291485548 * b) ^ 3
	return toGamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
		toGamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
		toGamma(-0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s)
end


function Theme.Luminance(r, g, b)
	return 0.2126 * toLinear(r) + 0.7152 * toLinear(g) + 0.0722 * toLinear(b)
end

function Theme.Contrast(c1, c2)
	local a, b = Theme.Luminance(c1[1], c1[2], c1[3]), Theme.Luminance(c2[1], c2[2], c2[3])
	if a < b then a, b = b, a end
	return (a + 0.05) / (b + 0.05)
end


local function shifted(c, dL, k)
	local L, a, b = toLab(c[1], c[2], c[3])
	k = k or 1
	L = L + dL
	if L < 0 then L = 0 elseif L > 1 then L = 1 end
	local r, g, bb = fromLab(L, a * k, b * k)
	return { r, g, bb, c[4] or 1 }
end


Theme.Shifted = shifted



local function brightText(c)
	local to = (c[1] + c[2] + c[3]) / 3 > 0.5 and 1 or 0
	return { to, to, to, c[4] or 1 }
end



local DERIVE = { sidebar = -0.03, footer = -0.02, bg = 0, panel = 0.02, panelAlt = 0.055, sky = 0.09 }

local function deriveGrounds(P, c)
	for name, dL in pairs(DERIVE) do
		local g = shifted(c, dL, name == "sky" and 1.6 or 1)
		g[4] = P[name][4]
		P[name] = g
	end
end








local LEGIBLE_SCRATCH = { roles = {}, keep = {}, trial = {} }
function LEGIBLE_SCRATCH.luminances(P, out)
	local lum = Theme.Luminance
	for role in pairs(Theme.LEGIBLE) do
		local c = P[role]
		out[role] = lum(c[1], c[2], c[3])
	end
	for role in pairs(SHARED) do
		local c = P[role]
		out[role] = lum(c[1], c[2], c[3])
	end
	return out
end
local function legibility(P, roles)
	roles = roles or LEGIBLE_SCRATCH.luminances(P, LEGIBLE_SCRATCH.roles)
	local worst = math.huge
	for _, gname in ipairs(Theme.GROUNDS) do
		local c = P[gname]
		local lg = Theme.Luminance(c[1], c[2], c[3])
		for role, floorRatio in pairs(Theme.LEGIBLE) do
			local a, b = roles[role], lg
			if a < b then a, b = b, a end
			local q = (a + 0.05) / (b + 0.05) / floorRatio
			if q < worst then worst = q end
		end
		if gname ~= "sky" then
			for role in pairs(SHARED) do
				local a, b = roles[role], lg
				if a < b then a, b = b, a end
				local q = (a + 0.05) / (b + 0.05) / 4.5
				if q < worst then worst = q end
			end
		end
	end
	return worst
end
Theme.Legibility = function(P) return legibility(P) end



local function isLight(P)
	local t, g = P.text, P.bg
	return Theme.Luminance(t[1], t[2], t[3]) < Theme.Luminance(g[1], g[2], g[3])
end
Theme.IsLightPalette = isLight










local function keepLegible(P, light, need)
	need = need or 1
	local roles = LEGIBLE_SCRATCH.luminances(P, LEGIBLE_SCRATCH.keep)
	if legibility(P, roles) >= need then return P end
	local base = {}
	for _, gname in ipairs(Theme.GROUNDS) do base[gname] = P[gname] end
	if light == nil then light = isLight(P) end
	local far = light and 1 or -1
	local lo, hi = far, 0
	local trial = LEGIBLE_SCRATCH.trial
	for _, gname in ipairs(Theme.GROUNDS) do
		local c, t = base[gname], trial[gname]
		if not t then
			t = {}
			trial[gname] = t
		end
		t.L, t.a, t.b = toLab(c[1], c[2], c[3])
	end
	for _ = 1, 14 do
		local mid = (lo + hi) / 2
		for _, gname in ipairs(Theme.GROUNDS) do
			local t = trial[gname]
			local L = t.L + mid
			if L < 0 then L = 0 elseif L > 1 then L = 1 end
			t[1], t[2], t[3] = fromLab(L, t.a, t.b)
			P[gname] = t
		end
		if legibility(P, roles) >= need then lo = mid else hi = mid end
	end
	for _, gname in ipairs(Theme.GROUNDS) do P[gname] = shifted(base[gname], lo) end
	return P
end





local S
local provider





function Theme.SkinProvider() return provider end

function Theme.IsEllesmere()
	return S ~= nil
end

local function get(path)
	if ns.Get then return ns.Get(path) end
end

local function isColor(c)
	return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number"
end

local function euiAccent()
	if S and S.GetAccentColor then
		local ok, r, g, b = pcall(S.GetAccentColor)
		if ok and type(r) == "number" then return r, g, b end
	end
end

local function euiPanel()
	if S and S.GetPanelColor then
		local ok, r, g, b, a = pcall(S.GetPanelColor)
		if ok and type(r) == "number" then return { r, g, b, type(a) == "number" and a or 1 } end
	end
end



function Theme.SchemeKey()
	local k = get("ui.scheme")
	if k == "ellesmere" then return S and "ellesmere" or "dusk" end
	return SCHEMES[k] and k or "dusk"
end




function Theme.SchemeChoices()
	local out = {}
	for _, id in ipairs(Theme.SCHEME_ORDER) do
		local info = SCHEME_INFO[id]
		if info and info.builtin then out[#out + 1] = { value = id, text = info.label() } end
	end
	if S then out[#out + 1] = { value = "ellesmere", text = provider or "EllesmereUI" } end
	for _, id in ipairs(Theme.SCHEME_ORDER) do
		local info = SCHEME_INFO[id]
		if info and not info.builtin then out[#out + 1] = { value = id, text = info.name, addon = info.addon, desc = info.desc, author = info.author } end
	end
	return out
end


local CLASS_COLORS = {
	WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 }, HUNTER = { 0.67, 0.83, 0.45 },
	ROGUE = { 1, 0.96, 0.41 }, PRIEST = { 1, 1, 1 }, SHAMAN = { 0, 0.44, 0.87 },
	MAGE = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 }, DRUID = { 1, 0.49, 0.04 },
}



local function classColor(file)
	if not file then
		if not UnitClass then return nil end
		local _
		_, file = UnitClass("player")
		if not file then return nil end
	end
	local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(file)
	if not (c and type(c.r) == "number") then c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[file] end
	if c and type(c.r) == "number" then return c.r, c.g, c.b end
	return nil
end




function Theme.ClassColor(file)
	local r, g, b = classColor(file)
	if r then return r, g, b end
	local own = CLASS_COLORS[file or ""]
	if own then return own[1], own[2], own[3] end
	return nil
end



function Theme.FollowsClassAccent()
	if isColor(get("ui.accent")) or not get("ui.classAccent") then return false end
	return classColor() ~= nil
end


function Theme.FollowsEllesmereAccent()
	if not S or isColor(get("ui.accent")) or Theme.FollowsClassAccent() then return false end
	return get("ui.matchAccent") and true or Theme.SchemeKey() == "ellesmere"
end

function Theme.FollowsEllesmereFont()
	return S ~= nil and get("ui.matchFont") and true or false
end

local function copy(c) return { c[1], c[2], c[3], c[4] or 1 } end



local function liftTo(ground, t, c)
	local r, g, b = c[1], c[2], c[3]
	for _ = 1, 24 do
		if Theme.Contrast({ r, g, b }, ground) >= 4.5 then break end
		r, g, b = r + (t[1] - r) * 0.15, g + (t[2] - g) * 0.15, b + (t[3] - b) * 0.15
	end
	return r, g, b
end



local function legibleOn(out, r, g, b)
	return liftTo(out.panel, out.text, { r, g, b })
end



local function lightestOf(pal)
	local p, w = pal.panel, pal.selected
	local a = w[4] or 0
	return { p[1] + (w[1] - p[1]) * a, p[2] + (w[2] - p[2]) * a, p[3] + (w[3] - p[3]) * a }
end




Theme.KIND_COLOURS = { craftOrange = { 1, 0.502, 0.251 }, craftYellow = { 1, 0.882, 0.302 }, craftGreen = { 0.251, 0.749, 0.251 },
	craftGrey = { 0.627, 0.627, 0.627 } }
function Theme.kindColours(out)
	local lightest = lightestOf(out)
	for name, c in pairs(Theme.KIND_COLOURS) do
		if not out[name] then out[name] = { liftTo(lightest, out.text, c) } end
		out[name][4] = 1
	end
end



Theme.SUBJECTS = { "npc", "quest", "item", "place", "object", "area", "dungeon", "rare", "skill", "spell", "faction",
	"achievement", "level", "success", "warning", "danger" }


local OWN_TEXT = { { "text", "ui.textColor" }, { "textDim", "ui.textDimColor" }, { "textMuted", "ui.textMutedColor" } }




local function liftAll(out, t, c, floorRatio)
	local r, g, b = c[1], c[2], c[3]
	for _ = 1, 24 do
		local ok = true
		for _, gname in ipairs(Theme.GROUNDS) do
			local gc = out[gname]
			if gc and (gc[4] or 1) >= 0.5 and Theme.Contrast({ r, g, b }, gc) < floorRatio then
				ok = false
				break
			end
		end
		if ok then break end
		r, g, b = r + (t[1] - r) * 0.15, g + (t[2] - g) * 0.15, b + (t[3] - b) * 0.15
	end
	return { r, g, b, 1 }
end





local function ownColours(out)
	local base = copy(out.text)
	for _, own in ipairs(OWN_TEXT) do
		local c = get(own[2])
		if isColor(c) then out[own[1]] = liftAll(out, own[1] == "text" and base or out.text, c, Theme.LEGIBLE[own[1]]) end
	end
	local lightest = lightestOf(out)
	for _, name in ipairs(Theme.SUBJECTS) do
		local c = get("ui.colors." .. name)
		if isColor(c) then
			out[name] = { liftTo(lightest, out.text, c) }
			out[name][4] = 1
		end
	end

	if out.personName and isColor(get("ui.colors.npc")) then out.personName = copy(out.npc) end
end




local HAIRLINES = { "border", "divider", "separator", "rowLine" }
local function ownDepth(out)
	local k = tonumber(get("ui.hairlineOpacity")) or 1
	if k ~= 1 then
		for _, name in ipairs(HAIRLINES) do
			local c = out[name]
			if c then c[4] = math.max(0, math.min(1, (c[4] or 1) * k)) end
		end
	end
	local s = tonumber(get("ui.shadowStrength")) or 1
	if s ~= 1 and out.shadow then out.shadow[4] = math.max(0, math.min(1, out.shadow[4] * s)) end
	local st = tonumber(get("ui.starAlpha")) or 1
	if st ~= 1 and out.star then out.star[4] = math.max(0, math.min(1, (out.star[4] or 1) * st)) end
	if get("ui.haze") == false and out.haze then out.haze[4] = 0 end
end

local P




local drawing = {}



local skinMemo







function Theme.SkinId()
	if drawing.id then return drawing.id end
	if skinMemo and skinMemo.id then return skinMemo.id end
	local k = get("ui.skin")
	local id = "nolvusquests"
	if SKINS[k] and not FAILED[k] and (Theme._testShowHidden or not HIDDEN_SKINS[k]) then id = k end
	if skinMemo then skinMemo.id = id end
	return id
end






function Theme.SkinChoices()
	if Theme.LoadInstalledSkins then Theme.LoadInstalledSkins() end
	local out = {}
	for _, id in ipairs(Theme.SKIN_ORDER) do
		local s = SKINS[id]
		if s and (Theme._testShowHidden or not HIDDEN_SKINS[id]) then
			if s.builtin then
				out[#out + 1] = { value = id, text = s.label() }
			else
				out[#out + 1] = { value = id, text = s.name, addon = s.addon, desc = s.desc, author = s.author }
			end
		end
	end
	return out
end



local HOUSE_EXTRA = {
	textOff = "textMuted", title = "text", link = "npc", todo = "accent", later = "warning", arrive = "success",
	manual = "item", skipped = "spell", separator = "divider", rowLine = "divider", veil = "bg", veilWindow = "bg",
	menuBg = "panel", control = "panelAlt", icon = "textDim", iconHover = "text", buttonText = "text",
	personName = "npc", tabRest = "textDim", rowLabel = "text", navRest = "textDim",

	closeFill = "danger", closeEdge = "border", closeGlyph = "text",


	experimental = "dungeon",
}

local SKIN_EXTRA = { "closeFill", "closeEdge", "closeGlyph", "experimental" }







local function solidMenu(out, own)
	local MENU_ALPHA = 0.97
	local c = out.menuBg
	if c then c[4] = own and math.max(c[4] or 1, MENU_ALPHA) or 1 end
end




local previewing = {}
local function variantOf(s)
	if not s.variants then return nil end
	local v = previewing[s.id]
	if v ~= nil and s.variantBy[v] then return v end
	v = get("ui.skinVariants." .. s.id)
	if v ~= nil and s.variantBy[v] then return v end
	return s.defaultVariant
end



local function field(s, k)
	local v = s.variants and s.variantBy[variantOf(s)]
	if v and v[k] ~= nil then return v[k] end
	return s[k]
end


local function baseOf(s)
	if s.builtin then return s.base end
	return field(s, "base")
end




function Theme.SkinKey()
	local m = not drawing.id and skinMemo
	if m and m.key then return m.key end
	local s = SKINS[Theme.SkinId()]
	local key = s and baseOf(s) or "nolvusquests"
	if m then m.key = key end
	return key
end




function Theme.GameSkin(key)
	return GAME_SKINS[key or Theme.SkinKey()] or false
end



local ctxRead = false
local function readContext()
	local C = ns.Compat
	ctxRead = true
	if not C then return end
	CTX.faction = C.GetPlayerFaction and C.GetPlayerFaction() or nil
	if UnitClass then
		local _, class = UnitClass("player")
		CTX.class = class
	end
	local zone = C.GetUnitZone and C.GetUnitZone("player") or nil
	local continent = zone and C.GetContinentMap and C.GetContinentMap(zone) or nil
	CTX.zone, CTX.continent = zone, continent
	CTX.continentName = continent and C.GetMapName and C.GetMapName(continent) or nil
end


local function contextFor(s)
	if not ctxRead then readContext() end
	local cr, cg, cb = classColor(CTX.class)
	return { zone = CTX.zone, continent = CTX.continent, continentName = CTX.continentName, faction = CTX.faction,
		class = CTX.class, classColor = cr and { cr, cg, cb } or nil, variant = variantOf(s),
		elvui = type(ElvUI) == "table" and type(ElvUI[1]) == "table" and ElvUI[1] or nil }
end



local resolvedFont = {}



local answered = {}
local function flat(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = tostring(k) end
	table.sort(keys)
	for i, k in ipairs(keys) do
		local x = v[k]
		if x == nil then x = v[tonumber(k)] end
		keys[i] = k .. "=" .. (type(x) == "table" and flat(x) or tostring(x))
	end
	return "{" .. table.concat(keys, ",") .. "}"
end
local function answerKey(tokens, font)
	return flat(tokens) .. "|" .. flat(font)
end





local function effective(s)
	local v = s.variants and s.variantBy[variantOf(s)]
	local t, m = s.tokens, s.media
	if v and (v.tokens or v.media) then
		t, m = {}, {}
		for k, c in pairs(s.tokens or {}) do t[k] = c end
		for k, p in pairs(s.media or {}) do m[k] = p end
		for k, c in pairs(v.tokens or {}) do t[k] = c end
		for k, p in pairs(v.media or {}) do m[k] = p end
	end
	resolvedFont[s.id] = nil
	if not s.resolve then return t, m end
	local ok, rt, rf = pcall(s.resolve, contextFor(s))
	answered[s.id] = ok and answerKey(rt, rf) or nil
	local why
	if not ok then
		why = tostring(rt)
	else
		if rt ~= nil then
			local own
			own, why = readTokens(rt, "the resolver's tokens")
			if own and next(own) then
				local merged = {}
				for k, c in pairs(t or {}) do merged[k] = c end
				for k, c in pairs(own) do merged[k] = c end
				t = merged
			end
		end
		if not why and rf ~= nil then
			local fok, key, family = readFont(rf, s.id .. ":resolved")
			if not fok then
				why = "the resolver's font: " .. tostring(key)
			else
				if family then EXTRA_FAMILIES[key] = family end
				resolvedFont[s.id] = key
			end
		end
	end
	if why then
		failSkin(s.id, "resolve: " .. why, true)
		return t, m, true
	end
	return t, m
end



local givenBy = setmetatable({}, { __mode = "k" })





local function resolveSkin(skin)
	local s = SKINS[skin]
	local out = {}
	for name, c in pairs(SHARED) do out[name] = copy(c) end
	for name, c in pairs(ART) do out[name] = copy(c) end
	for name, c in pairs(BRAND) do out[name] = copy(c) end
	local stoks
	if s and not s.builtin then
		local _media, failed
		stoks, _media, failed = effective(s)
		if failed then return nil end
		givenBy[out] = stoks
		for name, c in pairs(SKIN_PALETTES[baseOf(s)]) do out[name] = copy(c) end
		local need = math.min(1, legibility(out))
		for name, c in pairs(stoks or {}) do out[name] = copy(c) end
		keepLegible(out, isLight(out), need)
	else
		for name, c in pairs(SKIN_PALETTES[skin]) do out[name] = copy(c) end
	end
	ownColours(out)
	ownDepth(out)
	local r, g, b
	local own = get("ui.accent")
	if isColor(own) then
		r, g, b = own[1], own[2], own[3]
	elseif Theme.FollowsClassAccent() then
		r, g, b = classColor()
	elseif Theme.FollowsEllesmereAccent() then
		r, g, b = euiAccent()
	end
	if r then out.accent = { r, g, b, 1 } end
	r, g, b = out.accent[1], out.accent[2], out.accent[3]
	out.scheme, out.skin, out.skinId = skin, s and baseOf(s) or skin, skin


	local edge = get("ui.borderColor")
	if isColor(edge) then
		out.windowBorder = { edge[1], edge[2], edge[3], 1 }
	elseif get("ui.borderAccent") then
		out.windowBorder = { r, g, b, 0.8 }
	else
		out.windowBorder = copy(stoks and stoks.windowBorder or out.windowEdge or out.border)
	end
	for _, name in ipairs(SKIN_EXTRA) do
		if not out[name] then out[name] = copy(out[HOUSE_EXTRA[name]] or out.text) end
	end
	if not out.cardTitle then out.cardTitle = brightText(out.text) end
	solidMenu(out, true)


	if not (stoks and stoks.accent2) then out.accent2 = copy(out.accent) end
	local far, near = get("nav.arrowColor"), get("nav.arrowNearColor")
	out.arrow = isColor(far) and { far[1], far[2], far[3], 1 } or copy(out.accent)
	out.arrowNear = isColor(near) and { near[1], near[2], near[3], 1 } or copy(out.arrive)
	out.arrowText = copy(out.arrow)
	out.arrowNearText = copy(out.arrowNear)
	out.arrowGlow = copy(stoks and stoks.glow or out.arrowNear)
	Theme.kindColours(out)
	return out
end



local function resolve(id, schemeKey)
	id = id or Theme.SkinId()
	local s = SKINS[id]
	if s and baseOf(s) ~= "nolvusquests" then

		return resolveSkin(id) or resolve("nolvusquests", schemeKey)
	end

	local own = s and not s.builtin and field(s, "scheme")
	local key = schemeKey or (own and SCHEMES[own] and own) or Theme.SchemeKey()
	local src = SCHEMES[key == "ellesmere" and "graphite" or key] or SCHEMES.dusk
	local out = {}
	for name, c in pairs(SHARED) do out[name] = copy(c) end
	for name, c in pairs(ART) do out[name] = copy(c) end
	for name, c in pairs(BRAND) do out[name] = copy(c) end
	for name, c in pairs(src) do out[name] = copy(c) end
	if HOUSE_SCHEME[src] then out.experimental = copy(EXPERIMENTAL) end



	local skinAccent, stoks
	if s and not s.builtin then
		local _media, failed
		stoks, _media, failed = effective(s)
		if failed then return resolve("nolvusquests", schemeKey) end
		givenBy[out] = stoks
		for name, c in pairs(stoks or {}) do
			if name == "accent" then skinAccent = c else out[name] = copy(c) end
		end
	end


	local light = isLight(out)
	if key == "ellesmere" then
		local panel = euiPanel()
		if panel then
			deriveGrounds(out, panel)
			out.bg[4] = panel[4]
		end
	end
	local custom = get("ui.bgColor")
	if isColor(custom) then deriveGrounds(out, custom) end

	for _, gname in ipairs({ "panel", "sidebar" }) do
		local c = get("ui." .. gname .. "Color")
		if isColor(c) then out[gname] = { c[1], c[2], c[3], type(c[4]) == "number" and c[4] or out[gname][4] } end
	end
	local bright = get("ui.brightness")
	if type(bright) == "number" and bright ~= 0 then
		for _, gname in ipairs(Theme.GROUNDS) do out[gname] = shifted(out[gname], bright * 0.2) end
	end
	keepLegible(out, light)
	local r, g, b
	local own = get("ui.accent")
	if isColor(own) then
		r, g, b = own[1], own[2], own[3]
	elseif Theme.FollowsClassAccent() then
		r, g, b = legibleOn(out, classColor())
	elseif Theme.FollowsEllesmereAccent() then
		r, g, b = euiAccent()
	end
	if not r then
		local a = skinAccent or SCHEME_INFO[key] and SCHEME_INFO[key].accent or DEFAULT_ACCENT
		r, g, b = a[1], a[2], a[3]
	end
	out.accent = { r, g, b, 1 }


	if Theme.Contrast(out.text, out.accent) > Theme.Contrast(out.onAccent, out.accent) then out.onAccent = copy(out.text) end
	out.scheme = key

	local own = SCHEME_WASH[key]
	for name, a in pairs(WASH) do
		if not out[name] then out[name] = { out.ink[1], out.ink[2], out.ink[3], (own and own[name]) or a } end
	end
	ownColours(out)
	ownDepth(out)



	local edge = get("ui.borderColor")
	if isColor(edge) then
		out.windowBorder = { edge[1], edge[2], edge[3], 1 }
	elseif get("ui.borderAccent") then
		out.windowBorder = { r, g, b, 0.8 }
	else
		out.windowBorder = copy(stoks and stoks.windowBorder or out.border)
	end





	local far, near = get("nav.arrowColor"), get("nav.arrowNearColor")
	out.arrow = isColor(far) and { far[1], far[2], far[3], 1 } or copy(out.accent)
	out.arrowNear = isColor(near) and { near[1], near[2], near[3], 1 } or copy(out.success)
	local lightest = lightestOf(out)
	out.arrowText = { liftTo(lightest, out.text, out.arrow) }
	out.arrowNearText = { liftTo(lightest, out.text, out.arrowNear) }
	out.arrowText[4], out.arrowNearText[4] = 1, 1
	for name, from in pairs(HOUSE_EXTRA) do
		if not out[name] then out[name] = copy(out[from]) end
	end
	if not (stoks and stoks.cardTitle) then out.cardTitle = brightText(out.text) end
	solidMenu(out, stoks ~= nil and stoks.menuBg ~= nil)

	local function derived(name, c) if not (stoks and stoks[name]) then out[name] = c end end
	derived("accentLine", { r, g, b, 0.35 })
	derived("padSelect", { r, g, b, 0.12 })
	derived("chipAccent", { r, g, b, 0.16 })
	derived("inputBg", { out.shade[1], out.shade[2], out.shade[3], 0.35 })
	derived("accent2", { r, g, b, 1 })
	out.arrowGlow = copy(stoks and stoks.glow or out.arrowNear)
	Theme.kindColours(out)
	out.skin, out.skinId = "nolvusquests", id
	return out
end


function Theme.Palette()
	if drawing.pal then return drawing.pal end
	if not P then P = resolve() end
	return P
end

function Theme.Accent()
	local c = Theme.Palette().accent
	return c[1], c[2], c[3]
end

function Theme.Color(name)
	local pal = Theme.Palette()
	local c = pal[name] or pal.text
	return c[1], c[2], c[3], c[4]
end


function Theme.Hex(name)
	local r, g, b = Theme.Color(name)
	return format("ff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end


function Theme.Wash(name)
	local pal = Theme.Palette()
	local c = pal[WASH[name] and name or "border"]
	return c[1], c[2], c[3], c[4]
end



function Theme.LightestGround()
	return lightestOf(Theme.Palette())
end





function Theme.Legible(r, g, b)
	local pal = Theme.Palette()
	r, g, b = liftTo(lightestOf(pal), pal.text, { r, g, b })
	local bg, panel, black = pal.bg, pal.panel, { 0, 0, 0 }
	return liftTo(Theme.Contrast(bg, black) <= Theme.Contrast(panel, black) and bg or panel, pal.text, { r, g, b })
end









Theme.TIP_GROUND = { 0.09, 0.09, 0.19 }
do
	local lifted = setmetatable({}, { __mode = "k" })
	function Theme.TipColor(name)
		local pal = Theme.Palette()
		local byName = lifted[pal]
		if not byName then
			byName = {}
			lifted[pal] = byName
		end
		local c = byName[name]
		if not c then
			c = { liftTo(Theme.TIP_GROUND, isLight(pal) and pal.panel or pal.text, pal[name] or pal.text) }
			byName[name] = c
		end
		return c[1], c[2], c[3]
	end
end





function Theme.AccentGround(share)
	local pal = Theme.Palette()
	local g, a, t = pal.bg, pal.accent, pal.text
	local k = share
	while true do
		local c = { g[1] + (a[1] - g[1]) * k, g[2] + (a[2] - g[2]) * k, g[3] + (a[3] - g[3]) * k }
		if k <= 0 or Theme.Contrast(t, c) >= 7 then return c[1], c[2], c[3], g[4] or 1 end
		k = math.max(0, k - 0.02)
	end
end


















do
	local function mix(a, b, k)
		return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
	end
	Theme.SWITCH_SHADOW_EDGE = 0.5
	local function switchColors(pal, on, hover, enabled)
		local ground, light = pal.panel, isLight(pal)
		local track, edge, knob, shadowA
		if on then
			local t, p = pal.text, pal.panel
			local lighter = Theme.Luminance(t[1], t[2], t[3]) >= Theme.Luminance(p[1], p[2], p[3]) and t or p
			knob = mix(lighter, { 1, 1, 1 }, 0.3)
			track = pal.accent
			if hover then

				local up = shifted(track, 0.04)
				track = Theme.Luminance(up[1], up[2], up[3]) < Theme.Luminance(knob[1], knob[2], knob[3]) and up or shifted(track, -0.04)
			end
			track = { track[1], track[2], track[3] }
			edge = track
			shadowA = light and 0.45 or 0.7
		else
			track = light and shifted(ground, -0.07) or mix(ground, pal.shade, 0.55)
			if hover then track = mix(track, pal.ink, 0.08) end
			local wash = pal.toggle
			edge = mix(ground, wash, math.min(1, (wash[4] or 1) * 1.6))
			knob = { pal.textDim[1], pal.textDim[2], pal.textDim[3] }
			shadowA = light and 0.25 or 0.5
		end
		local s = pal.shade
		if on and enabled then
			while shadowA < 1 and Theme.Contrast(knob, mix(track, s, shadowA * Theme.SWITCH_SHADOW_EDGE)) < 3 do
				shadowA = math.min(1, shadowA + 0.05)
			end
		end
		if not enabled then
			track, edge, knob = shifted(track, 0, 0.12), shifted(edge, 0, 0.12), shifted(knob, 0, 0.12)
			shadowA = shadowA * 0.5
		end
		return {
			track = { track[1], track[2], track[3] }, edge = { edge[1], edge[2], edge[3] }, knob = { knob[1], knob[2], knob[3] },
			shadow = { s[1], s[2], s[3], shadowA }, contact = mix(track, s, shadowA * Theme.SWITCH_SHADOW_EDGE),
		}
	end
	local switchCache = setmetatable({}, { __mode = "k" })
	function Theme.SwitchColors(on, hover, enabled)
		local pal = Theme.Palette()
		local byState = switchCache[pal]
		if not byState then
			byState = {}
			switchCache[pal] = byState
		end
		local i = (on and 4 or 0) + (hover and 2 or 0) + (enabled and 1 or 0) + 1
		local c = byState[i]
		if not c then
			c = switchColors(pal, on, hover, enabled)
			byState[i] = c
		end
		return c
	end
end




function Theme.WindowBorder()
	if get("ui.border") == false then return false, 0 end
	local n = get("ui.borderSize")
	if type(n) ~= "number" then n = 1 end
	return true, math.max(1, math.min(4, floor(n + 0.5)))
end


function Theme.ShowsBand()
	return get("ui.band") ~= false
end


function Theme.ShowsRim()
	return get("ui.rim") ~= false
end


function Theme.GroundAlpha()
	local a = get("ui.bgOpacity")
	if type(a) ~= "number" then a = 0.94 end
	return a
end







function Theme.Media(name)
	if name == "icon-skull" then return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" end
	if type(name) == "string" and name:find("[\\/]") then return name end
	return MEDIA .. "UI\\" .. name
end




function Theme.PixelsPerUnit(region)
	local ph = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize())
	local uh = UIParent and UIParent:GetHeight()
	if not (ph and ph > 0 and uh and uh > 0) then return 1 end
	local own = region and region.GetEffectiveScale and region:GetEffectiveScale() or 1
	local base = UIParent:GetEffectiveScale() or 1
	if base <= 0 then base = 1 end
	return ph / uh * own / base
end






do
	local SHARP_SIZES = { 16, 32, 64 }
	function Theme.SharpMedia(name, region, height)
		local px = (height or 16) * Theme.PixelsPerUnit(region)
		for i = 1, #SHARP_SIZES - 1 do
			if px <= SHARP_SIZES[i] then return Theme.Media(name .. "-" .. SHARP_SIZES[i]) end
		end
		return Theme.Media(name .. "-" .. SHARP_SIZES[#SHARP_SIZES])
	end
end






function Theme.SkinMedia(name)
	local s = SKINS[Theme.SkinId()]
	if not s then return nil end
	local v = s.variants and s.variantBy[variantOf(s)]
	local p = v and v.media and v.media[name]
	if p then return p end
	return s.media and s.media[name] or nil
end



function Theme.SetArt(t, art)
	if type(art) == "string" and art:sub(1, 6) == "atlas:" then return t:SetAtlas(art:sub(7)) end
	t:SetTexture(art)
	t:SetTexCoord(0, 1, 0, 1)
end





function Theme.SkinToken(name)
	local pal = Theme.Palette()
	local given = givenBy[pal]
	local c = given and given[name] and pal[name] or nil
	if not c then return nil end
	return c[1], c[2], c[3], c[4] or 1
end



local GAME_ICON = { bug = "flag", ["icon-goto"] = "house" }
local SKIN_ICON = { halo = GAME_ICON, hearth = GAME_ICON, forever = GAME_ICON, blizzard = GAME_ICON, classic = GAME_ICON }



function Theme.Icon(name)
	local own = SKIN_ICON[Theme.SkinId()]
	local v = own and own[name]
	if v == nil then
		local base = SKIN_ICON[Theme.SkinKey()]
		v = base and base[name]
	end
	return v or name
end



Theme.BAND_W, Theme.BAND_H = 1024, 128
function Theme.BandCoords(w, h, yOffset)
	local x1 = w / Theme.BAND_W
	if x1 > 1 then x1 = 1 end
	local y0 = (yOffset or 0) / Theme.BAND_H
	local y1 = y0 + h / Theme.BAND_H
	if y1 > 1 then y1 = 1 end
	return 0, x1, y0, y1
end







local bands = setmetatable({}, { __mode = "k" })

local function paintBand(sky)
	local on = sky.psArt or Theme.ShowsBand()
	sky:SetTexture(Theme.SkinMedia("band") or Theme.Media("band"))
	sky.psStars:SetTexture(Theme.SkinMedia("bandStars") or Theme.Media("band-stars"))
	local r, g, b = Theme.Color("sky")
	sky:SetVertexColor(r, g, b, on and 1 or 0)
	local sr, sg, sb, sa = Theme.Color("star")
	sky.psStars:SetVertexColor(sr, sg, sb, on and (sa or 1) or 0)
end

function Theme.Band(parent, layer, sub, art)
	sub = sub or -5
	local sky = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	sky:SetTexture(Theme.Media("band"))
	local stars = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub + 1)
	stars:SetTexture(Theme.Media("band-stars"))
	stars:SetAllPoints(sky)
	sky.psStars = stars
	sky.psArt = art and true or nil
	for _, method in ipairs({ "SetTexCoord", "Show", "Hide", "SetShown", "SetAlpha" }) do
		local own, theirs = sky[method], stars[method]
		sky[method] = function(self, ...)
			own(self, ...)
			theirs(stars, ...)
		end
	end
	bands[sky] = true
	paintBand(sky)
	return sky
end




local VERB_ICON = {}
for _, v in ipairs({ "accept", "turnin", "complete", "kill", "collect", "goto", "talk", "interact", "use", "sethome",
	"hearth", "getfp", "fly", "train", "buy", "vendor", "level", "note", "skill", "learn", "craft", "rep", "explore", "achieve" }) do
	VERB_ICON[v] = MEDIA .. "UI\\icon-" .. v
end
VERB_ICON.enter = VERB_ICON.goto
VERB_ICON.cast = VERB_ICON.use
VERB_ICON.auction = VERB_ICON.buy
VERB_ICON.gather = VERB_ICON.collect


VERB_ICON.sell = MEDIA .. "UI\\icon-sell"
VERB_ICON.repair = MEDIA .. "UI\\icon-repair"
VERB_ICON.buff = VERB_ICON.use
VERB_ICON.equip = VERB_ICON.use
VERB_ICON.deposit = VERB_ICON.collect
VERB_ICON.wait = MEDIA .. "UI\\hourglass"

function Theme.VerbIcon(t)
	return VERB_ICON[t] or VERB_ICON.note
end





local ROLES = ns.House.ROLES

local FAMILIES
do
	local FACES = {
		regular = MEDIA .. "Fonts\\Inter-Regular.ttf",
		medium = MEDIA .. "Fonts\\Inter-Medium.ttf",
		semibold = MEDIA .. "Fonts\\Inter-SemiBold.ttf",
	}

	local FIRA = {
		regular = MEDIA .. "Fonts\\FiraSans-Regular.ttf",
		medium = MEDIA .. "Fonts\\FiraSans-Medium.ttf",
		semibold = MEDIA .. "Fonts\\FiraSans-SemiBold.ttf",
	}
	local OPEN_SANS_REGULAR = MEDIA .. "Fonts\\OpenSans-Regular.ttf"
	local OPEN_SANS = {
		regular = OPEN_SANS_REGULAR,
		medium = OPEN_SANS_REGULAR,
		semibold = MEDIA .. "Fonts\\OpenSans-Bold.ttf",
	}
	FAMILIES = setmetatable({ opensans = OPEN_SANS, inter = FACES, fira = FIRA }, { __index = EXTRA_FAMILIES })
end



local SKIN_FONT = { nolvusquests = "game", halo = "fira", hearth = "game", forever = "game", blizzard = "game", classic = "game" }



local SKIN_ROLES = {
	halo = { hero = { "semibold", 24 } },
	hearth = { hero = { "semibold", 24 } },
}








local METRICS = {
	halo = {
		row = 34, menuRow = 26, menuPad = 6, menuWidth = 260, servicesWidth = 290,
		buttonH = 28, buttonPad = 14, dropdownW = 166, dropdownH = 26, chevron = 10, chevronInset = 8,
		sliderW = 112, valueW = 56, checkbox = 16,
		shellW = 930, shellH = 690, shellTabs = 32, shellPad = 28, shellFooter = 56,
		pickerW = 1100, pickerH = 640, pickerDetail = 380, pickerSidebar = 230,
		guidePad = 12, guideIconGap = 9, guideTabs = 28, guideNav = 32, guideNavBtn = 22, guideNavIcon = 12,
		guideIconBtnW = 24, guideIconBtnH = 22, guideIcon = 13, guideRow = 22, guideCheck = 16,
		guideProgress = 3, guideGrip = 8, guideFoot = 17, guideUpRow = 20, guideUpToggle = 26, guideNavGap = 2,
	},


	hearth = {
		row = 32, menuRow = 24, menuPad = 6, menuWidth = 260, servicesWidth = 290,
		buttonH = 26, buttonPad = 14, dropdownW = 170, dropdownH = 26, chevron = 10, chevronInset = 8,
		sliderW = 120, valueW = 56, checkbox = 16,
		shellW = 930, shellH = 690, shellTabs = 32, shellPad = 28, shellFooter = 56,
		pickerW = 1100, pickerH = 640, pickerDetail = 380, pickerSidebar = 230,
		guidePad = 12, guideIconGap = 9, guideTabs = 28, guideNav = 32, guideNavBtn = 22, guideNavIcon = 12,
		guideIconBtnW = 24, guideIconBtnH = 22, guideIcon = 12, guideRow = 22, guideCheck = 15,
		guideProgress = 3, guideGrip = 8, guideFoot = 20, guideUpRow = 20, guideUpToggle = 26, guideNavGap = 4,
	},
}


Theme.METRICS = METRICS

function Theme.Metric(key, house)
	local m = METRICS[Theme.SkinKey()]
	local v = m and m[key]
	if v == nil then return house end
	return v
end



local CJK = { zhCN = true, zhTW = true, koKR = true }

local function gameFont()
	return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end



local function skinFace()
	local id = Theme.SkinId()
	if SKINS[id] and not SKINS[id].builtin then Theme.Palette() end
	return resolvedFont[id] or SKIN_FONT[id] or SKIN_FONT[Theme.SkinKey()] or "game"
end


function Theme.FontKey()
	local f = get("ui.font")
	if f == nil or f == "skin" or not (f == "game" or FAMILIES[f]) then f = skinFace() end
	return f
end




function Theme.TextScale(key)
	local v = tonumber(get(key or "ui.textSize")) or 1
	return math.max(0.8, math.min(1.4, v))
end




local Fonts = {
	scopes = setmetatable({}, { __mode = "k" }),
	frames = setmetatable({}, { __mode = "k" }),
	outside = setmetatable({}, { __mode = "k" }),
}






function Theme.TextScope(frame, key)
	if type(frame) ~= "table" then return end
	Fonts.scopes[frame] = key or false


	for f in pairs(Fonts.frames) do Fonts.frames[f] = nil end
	for f in pairs(Fonts.outside) do Fonts.outside[f] = nil end
end






do
	local markChildren
	local function markScope(frame, key)
		local own = Fonts.scopes[frame]
		if own ~= nil then key = own end
		Fonts.frames[frame] = key
		markChildren(key, frame:GetChildren())
	end








	function markChildren(key, ...)
		for i = 1, select("#", ...) do markScope((select(i, ...)), key) end
	end
	function Fonts.scopeOf(region)
		local p = region.GetParent and region:GetParent()
		if not p then return nil end
		local key = Fonts.frames[p]
		if key ~= nil then return key or nil end
		if Fonts.outside[p] then return nil end
		if Fonts.pass ~= true then
			for frame, k in pairs(Fonts.scopes) do markScope(frame, k) end
			if Fonts.pass == false then Fonts.pass = true end
		end
		key = Fonts.frames[p]
		if key == nil then Fonts.outside[p] = true end
		return key or nil
	end
end



local HEADING_ROLES = { hero = true, display = true, title = true, heading = true, cardTitle = true }
local SMALL_ROLES = { small = true, caption = true, number = true }

local function nudge(key)
	local v = tonumber(get(key)) or 1
	return math.max(0.7, math.min(1.6, v))
end



do
	local OUTLINE_FLAGS = { outline = "OUTLINE", thick = "THICKOUTLINE" }
	function Theme.OutlineFlags()
		return OUTLINE_FLAGS[get("ui.fontOutline")] or ""
	end
end


local function resolveFace(v)
	if v == nil or v == "skin" or not (v == "game" or FAMILIES[v]) then return skinFace() end
	return v
end



local function facePath(face, weight)
	local locale = GetLocale and GetLocale()
	local fam = FAMILIES[face]
	if not fam or CJK[locale] then return gameFont() end
	return fam[weight or "medium"] or fam.medium
end


function Theme.FacePath(family, weight)
	return facePath(resolveFace(family), weight)
end



function Theme.FontChoices()
	local L = ns.L
	return {
		{ value = "skin", label = L["The skin's font"], font = Theme.FacePath("skin") },
		{ value = "opensans", label = "Open Sans", font = facePath("opensans") },
		{ value = "game", label = L["Game font"], font = gameFont() },
		{ value = "inter", label = "Inter", font = facePath("inter") },
		{ value = "fira", label = "Fira Sans", font = facePath("fira") },
	}
end


function Theme.FontSpec(role, scale)
	local own, base = SKIN_ROLES[Theme.SkinId()], SKIN_ROLES[Theme.SkinKey()]

	local r = role == "cardTitle" and "heading" or role
	local spec = (own and own[r]) or (base and base[r]) or ROLES[r] or ROLES.body
	local bump = r ~= role and 1 or 0
	local k = scale or Theme.TextScale()
	if HEADING_ROLES[role] then k = k * nudge("ui.headingSize") elseif SMALL_ROLES[role] then k = k * nudge("ui.smallSize") end
	local size = math.floor((spec[2] + bump) * k * 2 + 0.5) / 2
	local outline = Theme.OutlineFlags()


	local heading = HEADING_ROLES[role] and get("ui.headingFont")
	if heading == "body" then heading = nil end
	if not heading and Theme.FollowsEllesmereFont() and S.GetFont then
		local ok, path, flag = pcall(S.GetFont)
		if ok and type(path) == "string" then return path, size, outline ~= "" and outline or flag or "" end
	end
	local locale = GetLocale and GetLocale()
	local face = heading and resolveFace(heading) or Theme.FontKey()




	local f = heading or get("ui.font")
	if (face == "game" or face == "opensans") and locale == "ruRU" and (f == nil or f == "skin") then face = "fira" end
	return facePath(face, spec[1]), size, outline
end









local SCRIPT_FONTS = {
	hangul = { path = "Fonts\\2002.TTF", locales = { koKR = true } },
	han = { path = "Fonts\\ARKai_T.ttf", locales = { zhCN = true, zhTW = true } },
}
function Theme.ScriptFont(text)
	if type(text) ~= "string" then return nil end
	local at = text:find("[\227-\237]")
	if not at then return nil end
	local b = text:byte(at)
	local script = SCRIPT_FONTS[b >= 234 and "hangul" or "han"]
	local locale = GetLocale and GetLocale()
	if script.locales[locale] then return nil end
	return script.path
end







local APPROX_FACES = {}
for _, file in ipairs({
	"inter-regular.ttf", "inter-medium.ttf", "inter-semibold.ttf",
	"firasans-regular.ttf", "firasans-medium.ttf", "firasans-semibold.ttf",
	"opensans-regular.ttf", "opensans-bold.ttf",
	"barlowsemicondensed-light.ttf", "barlowsemicondensed-regular.ttf", "barlowsemicondensed-medium.ttf",
	"frizqt__.ttf", "arialn.ttf", "morpheus.ttf", "morpheus_cyr.ttf", "nim_____.ttf",
	"arkai_t.ttf", "arkai_c.ttf", "arhei.ttf",
}) do APPROX_FACES[file] = true end
Theme.APPROX_FACES = APPROX_FACES



function Theme.Approx(face)
	if face == nil then face = Theme.FontSpec("body") end
	local file = type(face) == "string" and face:match("([^\\/]+)$")
	return file and APPROX_FACES[file:lower()] and "\226\137\136" or "~"
end











local Dot = {
	CHAR = "\194\183",
	FACES = {},
	NONE = { ["frizqt___cyr.ttf"] = true },
	SIDES = { "TextLeft", "TextRight" },

	less = setmetatable({}, { __mode = "k" }),
}
for _, file in ipairs({
	"inter-regular.ttf", "inter-medium.ttf", "inter-semibold.ttf",
	"firasans-regular.ttf", "firasans-medium.ttf", "firasans-semibold.ttf",
	"opensans-regular.ttf", "opensans-bold.ttf",
	"barlowsemicondensed-light.ttf", "barlowsemicondensed-regular.ttf", "barlowsemicondensed-medium.ttf",
	"frizqt__.ttf", "arkai_t.ttf", "arkai_c.ttf", "arhei.ttf", "2002.ttf",
}) do Dot.FACES[file] = true end
Theme.DOT_FACES = Dot.FACES



function Theme.HasDot(face)
	if face == nil then face = Theme.FontSpec("body") end
	local file = type(face) == "string" and face:match("([^\\/]+)$")
	file = file and file:lower()
	if file and Dot.FACES[file] then return true end
	if file and Dot.NONE[file] then return false end
	return not (GetLocale and GetLocale() == "ruRU")
end


function Theme.Dot(face)
	return Theme.HasDot(face) and Dot.CHAR or "-"
end


function Theme.DotText(text, face)
	if type(text) ~= "string" or not text:find(Dot.CHAR, 1, true) or Theme.HasDot(face) then return text end
	return (text:gsub(Dot.CHAR, "-"))
end



function Theme.TipText(text)
	if type(text) ~= "string" or not text:find(Dot.CHAR, 1, true) then return text end
	local face = GameTooltipText and GameTooltipText.GetFont and (GameTooltipText:GetFont()) or STANDARD_TEXT_FONT
	return Theme.DotText(text, face)
end




function Theme.TipDots(tip)
	local name = tip and tip.NumLines and tip.GetName and tip:GetName()
	if not name then return end
	local n = tip:NumLines()
	if type(n) ~= "number" then return end
	for i = 1, n do
		for _, side in ipairs(Dot.SIDES) do
			local fs = _G[name .. side .. i]
			local text = fs and fs.GetText and fs:GetText()
			if text and text:find(Dot.CHAR, 1, true) and fs.GetFont then
				local shown = Theme.DotText(text, (fs:GetFont()))
				if shown ~= text then fs:SetText(shown) end
			end
		end
	end
end








local ownFonts = setmetatable({}, { __mode = "k" })
local ownFontCount = 0
function Theme.OwnFont(region)
	if ownFonts[region] or not region.SetTextInsets or region:GetObjectType() ~= "EditBox" or not CreateFont then return end
	ownFontCount = ownFontCount + 1
	local font = CreateFont("NolvusQuestsBoxFont" .. ownFontCount)
	local shared = region:GetFontObject()
	if shared then
		font:CopyFontObject(shared)
	else
		local path, size, flags = region:GetFont()
		if path then font:SetFont(path, size, flags or "") end
	end
	region:SetFontObject(font)
	ownFonts[region] = font
end





local function textAgain(fs)
	if fs.HasFocus and fs:HasFocus() then return end
	local text = fs.GetText and fs:GetText()
	if text and text ~= "" then
		fs:SetText(text .. " ")
		fs:SetText(text)
	end
end









Fonts.ready = {}
Fonts.waiting = {}
Fonts.strings = setmetatable({}, { __mode = "k" })
Fonts.queued = false
function Fonts.again()
	Fonts.queued = false
	for path in pairs(Fonts.waiting) do
		Fonts.ready[path] = true
		Fonts.waiting[path] = nil
	end
	local waiting = Fonts.strings
	Fonts.strings = setmetatable({}, { __mode = "k" })
	for fs in pairs(waiting) do
		if fs.GetObjectType and fs:GetObjectType() == "FontString" then textAgain(fs) end
	end
end
function Fonts.later(fs, path)
	if type(path) ~= "string" or Fonts.ready[path] or not path:find("^Interface\\AddOns\\") then return end
	if not Fonts.queued then
		if not (C_Timer and C_Timer.After) then return end
		Fonts.queued = true
		ns.After(0, Fonts.again)
	end
	Fonts.waiting[path] = true
	Fonts.strings[fs] = true
end




function Theme.SetFace(fs, path, size, flags)
	Theme.OwnFont(fs)
	local current, height, outline = fs:GetFont()
	if current == path and height == size and (outline or "") == (flags or "") then return false end
	local fallback = gameFont()
	if path ~= fallback then
		local ok, loaded = pcall(fs.SetFont, fs, path, size, flags)
		if ok and loaded then
			Fonts.later(fs, path)
			return true
		end
	end
	fs:SetFont(fallback, size, flags)
	return true
end

local fonted = setmetatable({}, { __mode = "k" })
local outlined = setmetatable({}, { __mode = "k" })
local scaled = setmetatable({}, { __mode = "k" })
local flat = setmetatable({}, { __mode = "k" })
local scripted = setmetatable({}, { __mode = "k" })




local HARD = { 1, -1, 1 }
local SKIN_SHADOW = { halo = { 0, -1, 0.9 }, forever = HARD, blizzard = HARD, classic = HARD }






local memo
local function memoNow()
	if not memo then return nil end
	if not drawing.id then return memo end
	local pal = drawing.pal
	if not pal then return nil end
	local m = memo.cards[pal]
	if not m then
		m = { faces = {} }
		memo.cards[pal] = m
	end
	return m
end




local function shadowSpec()
	local m = memoNow()
	if m and m.shadow then return m.mode, m.r, m.g, m.b, m.own end
	local mode = get("ui.textShadow")
	local r, g, b = Theme.Color("shade")
	local own = SKIN_SHADOW[Theme.SkinId()]
	if own == nil then own = SKIN_SHADOW[Theme.SkinKey()] end
	if mode == "hard" then own = HARD elseif mode == "soft" then own = nil end
	if m then m.shadow, m.mode, m.r, m.g, m.b, m.own = true, mode, r, g, b, own end
	return mode, r, g, b, own
end

local function paintShadow(fs)
	if not fs.SetShadowOffset then return end
	local mode, r, g, b, own = shadowSpec()
	if mode == "none" then
		fs:SetShadowColor(0, 0, 0, 0)
		return
	end
	if own then
		fs:SetShadowOffset(own[1], own[2])
		fs:SetShadowColor(0, 0, 0, flat[fs] and 0 or own[3])
		return
	end
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(r, g, b, flat[fs] and 0 or (outlined[fs] and 1 or 0.6))
end

local function fontSpec(role)
	local m = memoNow()
	if not m then return Theme.FontSpec(role) end
	local s = m.faces[role]
	if not s then
		s = { Theme.FontSpec(role) }
		m.faces[role] = s
	end
	return s[1], s[2], s[3]
end




do
	local fontsSeen, roleNames = {}, nil



	function Fonts.moved()
		if not roleNames then
			roleNames = {}
			for role in pairs(ROLES) do roleNames[#roleNames + 1] = role end
			table.sort(roleNames)
		end
		local seen, i, moved = fontsSeen, 0, false
		for k = 1, #roleNames do
			local path, size, flags = fontSpec(roleNames[k])
			if seen[i + 1] ~= path or seen[i + 2] ~= size or seen[i + 3] ~= flags then
				seen[i + 1], seen[i + 2], seen[i + 3] = path, size, flags
				moved = true
			end
			i = i + 3
		end
		local mode, r, g, b, own = shadowSpec()
		if seen[i + 1] ~= mode or seen[i + 2] ~= r or seen[i + 3] ~= g or seen[i + 4] ~= b or seen[i + 5] ~= own then
			seen[i + 1], seen[i + 2], seen[i + 3], seen[i + 4], seen[i + 5] = mode, r, g, b, own
			moved = true
		end

		i = i + 5
		for _, key in pairs(Fonts.scopes) do
			if key then
				local k = Theme.TextScale(key)
				if seen[i + 1] ~= k then seen[i + 1], moved = k, true end
				i = i + 1
			end
		end
		return moved
	end
end

local retextQueued = false




function Dot.undo(fs)
	if not Dot.less[fs] then return end
	local text = fs:GetText()
	if type(text) == "string" and text:find(Dot.CHAR, 1, true) then fs:SetText((text:gsub(Dot.CHAR, "-"))) end
end

local function paintFont(fs, role)
	local scope = Fonts.scopeOf(fs)
	local path, size, flags
	if scope then path, size, flags = Theme.FontSpec(role, Theme.TextScale(scope)) else path, size, flags = fontSpec(role) end
	local text = fs.GetText and fs:GetText()
	local script = Theme.ScriptFont(text)
	scripted[fs] = script or false
	if script then path = script end
	if scaled[fs] then size = math.floor(size * scaled[fs] * 2 + 0.5) / 2 end
	if outlined[fs] then flags = (outlined[fs] == "thick" or flags == "THICKOUTLINE") and "THICKOUTLINE" or "OUTLINE" end



	if flat[fs] and flags then flags = flags:gsub("THICKOUTLINE", ""):gsub("OUTLINE", ""):gsub("^,+", ""):gsub(",+$", ""):gsub(",,+", ",") end
	local changed = Theme.SetFace(fs, path, size, flags)
	paintShadow(fs)
	Dot.less[fs] = (not (fs.GetObjectType and fs:GetObjectType() == "EditBox") and not Theme.HasDot(path)) or nil

	if changed then textAgain(fs) end
	Dot.undo(fs)
end



local function retext(fs)
	local role = fonted[fs]
	if role and (Theme.ScriptFont(fs:GetText()) or false) ~= scripted[fs] then paintFont(fs, role) end
	Dot.undo(fs)
end

function Theme.Font(fs, role)
	if type(fs) ~= "table" or not fs.SetFont then return fs end
	role = ROLES[role] and role or "body"
	if fonted[fs] == nil and hooksecurefunc and fs.GetText then
		hooksecurefunc(fs, "SetText", retext)
		if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", retext) end
	end
	fonted[fs] = role
	paintFont(fs, role)
	return fs
end





function Theme.SetOutline(fs, on)
	local want = on == "thick" and "thick" or (on and true or nil)
	if outlined[fs] == want and fonted[fs] ~= nil then return end
	outlined[fs] = want
	if fonted[fs] then paintFont(fs, fonted[fs]) end
end




function Theme.SetFontScale(fs, k)
	local want = (type(k) == "number" and k > 0 and k ~= 1) and k or nil
	if scaled[fs] == want and fonted[fs] ~= nil then return end
	scaled[fs] = want
	if fonted[fs] then paintFont(fs, fonted[fs]) end
end




function Theme.SetShadow(fs, on)
	local was = flat[fs]
	flat[fs] = (not on) or nil
	if fonted[fs] and was ~= flat[fs] then paintFont(fs, fonted[fs]) else paintShadow(fs) end
end






function Theme.Pixel(region)
	local scale = region and region.GetEffectiveScale and region:GetEffectiveScale() or 1
	if PixelUtil and PixelUtil.GetNearestPixelSize then
		local ok, v = pcall(PixelUtil.GetNearestPixelSize, 1, scale, 1)
		if ok and v and v > 0 then return v end
	end
	return 1
end




function Theme.Border(frame, r, g, b, a, layer, size)
	local e = frame.psBorder
	if not e then
		e = {}
		for i = 1, 4 do
			local t = frame:CreateTexture(nil, layer or "BORDER", nil, 7)
			t:SetTexture(Theme.Media("white"))
			e[i] = t
		end
		frame.psBorder = e
	end
	local px = Theme.Pixel(frame)
	local n = (type(size) == "number" and size > 1) and floor(size + 0.5) or 1


	if e.px ~= px or e.n ~= n then
		e.px, e.n = px, n
		local w, o = px * n, px * (n - 1)
		local top, bottom, left, right = e[1], e[2], e[3], e[4]
		top:ClearAllPoints(); top:SetPoint("TOPLEFT", frame, "TOPLEFT", -o, o); top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", o, o); top:SetHeight(w)
		bottom:ClearAllPoints(); bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -o, -o); bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", o, -o); bottom:SetHeight(w)
		left:ClearAllPoints(); left:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT", 0, 0); left:SetWidth(w)
		right:ClearAllPoints(); right:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0); right:SetWidth(w)
	end
	for i = 1, 4 do
		e[i]:SetVertexColor(r, g, b, a)
		e[i]:Show()
	end
	frame.psBorderSize = n
	return e
end

local function hideBorder(frame)
	local e = frame.psBorder
	if e then for i = 1, 4 do e[i]:Hide() end end
end






local function softBox(s, C, S)
	local tex = Theme.Media("shadow")
	local parts = {}
	local spec = {
		{ "TOPLEFT", 0, 0, S, S },
		{ "TOPRIGHT", 1 - S, 0, 1, S },
		{ "BOTTOMLEFT", 0, 1 - S, S, 1 },
		{ "BOTTOMRIGHT", 1 - S, 1 - S, 1, 1 },
	}
	for i = 1, 4 do
		local t = s:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(spec[i][2], spec[i][4], spec[i][3], spec[i][5])
		t:SetSize(C, C)
		t:SetPoint(spec[i][1], s, spec[i][1], 0, 0)
		parts[i] = t
	end
	local function edge(a, b, ul, ur, vt, vb)
		local t = s:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(ul, ur, vt, vb)
		t:SetPoint(a[1], a[2], a[3], 0, 0)
		t:SetPoint(b[1], b[2], b[3], 0, 0)
		parts[#parts + 1] = t
	end
	edge({ "TOPLEFT", parts[1], "TOPRIGHT" }, { "BOTTOMRIGHT", parts[2], "BOTTOMLEFT" }, S, 1 - S, 0, S)
	edge({ "TOPLEFT", parts[3], "TOPRIGHT" }, { "BOTTOMRIGHT", parts[4], "BOTTOMLEFT" }, S, 1 - S, 1 - S, 1)
	edge({ "TOPLEFT", parts[1], "BOTTOMLEFT" }, { "BOTTOMRIGHT", parts[3], "TOPRIGHT" }, 0, S, S, 1 - S)
	edge({ "TOPLEFT", parts[2], "BOTTOMLEFT" }, { "BOTTOMRIGHT", parts[4], "TOPRIGHT" }, 1 - S, 1, S, 1 - S)
	return parts
end






local function shadowFor(frame, out, drop)
	local SHADOW_OUT, SHADOW_DROP, SLICE = 16, 4, 20 / 64
	out, drop = out or SHADOW_OUT, drop or SHADOW_DROP
	local s = frame.psShadow
	if not s then
		s = CreateFrame("Frame", nil, frame)
		s:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
		s.parts = softBox(s, SHADOW_OUT + 6, SLICE)
		frame.psShadow = s
	end
	if s.psOut ~= out or s.psDrop ~= drop then
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out - drop)
		s:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out - drop)
		for i = 1, 4 do s.parts[i]:SetSize(out + 6, out + 6) end
		s.psOut, s.psDrop = out, drop
	end
	return s
end








local SCRIM_SLICE = 31 / 64
function Theme.Scrim(parent, feather)
	local s = CreateFrame("Frame", nil, parent)
	s:SetFrameLevel(parent:GetFrameLevel())
	local parts = softBox(s, feather, SCRIM_SLICE)
	local mid = s:CreateTexture(nil, "BACKGROUND", nil, -8)
	mid:SetTexture(Theme.Media("white"))
	mid:SetPoint("TOPLEFT", parts[1], "BOTTOMRIGHT", 0, 0)
	mid:SetPoint("BOTTOMRIGHT", parts[4], "TOPLEFT", 0, 0)
	parts[#parts + 1] = mid
	s.parts = parts
	s.psClear = math.floor(feather * 9 / 31 + 0.5)
	return s
end






function Theme.TextShade(parent, fx, fy)
	local tex, S = Theme.Media("shadow"), SCRIM_SLICE
	local function part(u0, u1, v0, v1)
		local t = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(u0, u1, v0, v1)
		return t
	end
	local mid = parent:CreateTexture(nil, "BACKGROUND", nil, -8)
	mid:SetTexture(Theme.Media("white"))
	local tl, tr, bl, br = part(0, S, 0, S), part(1 - S, 1, 0, S), part(0, S, 1 - S, 1), part(1 - S, 1, 1 - S, 1)
	for _, c in ipairs({ tl, tr, bl, br }) do c:SetSize(fx, fy) end
	tl:SetPoint("BOTTOMRIGHT", mid, "TOPLEFT", 0, 0)
	tr:SetPoint("BOTTOMLEFT", mid, "TOPRIGHT", 0, 0)
	bl:SetPoint("TOPRIGHT", mid, "BOTTOMLEFT", 0, 0)
	br:SetPoint("TOPLEFT", mid, "BOTTOMRIGHT", 0, 0)
	local top, bottom, left, right = part(S, 1 - S, 0, S), part(S, 1 - S, 1 - S, 1), part(0, S, S, 1 - S), part(1 - S, 1, S, 1 - S)
	top:SetPoint("BOTTOMLEFT", mid, "TOPLEFT", 0, 0)
	top:SetPoint("BOTTOMRIGHT", mid, "TOPRIGHT", 0, 0)
	top:SetHeight(fy)
	bottom:SetPoint("TOPLEFT", mid, "BOTTOMLEFT", 0, 0)
	bottom:SetPoint("TOPRIGHT", mid, "BOTTOMRIGHT", 0, 0)
	bottom:SetHeight(fy)
	left:SetPoint("TOPRIGHT", mid, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMRIGHT", mid, "BOTTOMLEFT", 0, 0)
	left:SetWidth(fx)
	right:SetPoint("TOPLEFT", mid, "TOPRIGHT", 0, 0)
	right:SetPoint("BOTTOMLEFT", mid, "BOTTOMRIGHT", 0, 0)
	right:SetWidth(fx)
	return { parts = { mid, tl, tr, bl, br, top, bottom, left, right } }
end




function Theme.PaintScrim(s, alpha)
	local r, g, b = Theme.Color("scrim")
	for i = 1, #s.parts do s.parts[i]:SetVertexColor(r, g, b, alpha) end
end





local skinned = setmetatable({}, { __mode = "k" })

local function fill(frame, layer, sub)
	local d = frame.psSkin
	if not d.bg then
		d.bg = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -7)
		d.bg:SetTexture(Theme.Media("white"))
		d.bg:SetAllPoints(frame)
	end
	d.bg:Show()
	return d.bg
end

local function hoverWash(frame)
	local d = frame.psSkin
	if not d.hover then
		d.hover = frame:CreateTexture(nil, "HIGHLIGHT")
		d.hover:SetTexture(Theme.Media("white"))
		d.hover:SetAllPoints(frame)
	end
	d.hover:SetVertexColor(Theme.Wash("hover"))
	return d.hover
end

local function glyph(frame, name, size, layer)
	local d = frame.psSkin
	if not d.glyph then
		d.glyph = frame:CreateTexture(nil, layer or "ARTWORK")
		d.glyph:SetPoint("CENTER", frame, "CENTER", 0, 0)
	end
	d.glyph:SetTexture(Theme.Media(name))
	d.glyph:SetSize(size, size)
	d.glyph:Show()
	return d.glyph
end



local function bare(f)
	local d = f.psSkin
	if d.bg then d.bg:Hide() end
	hideBorder(f)
	if f.psShadow then f.psShadow:Hide() end
	if d.veil then d.veil:Hide() end
	if d.nine then for _, n in pairs(d.nine) do if n then n:Hide() end end end
end




ns.House.Bind({ Theme = Theme, fill = fill, hoverWash = hoverWash, glyph = glyph, bare = bare, hideBorder = hideBorder,
	shadowFor = shadowFor, isColor = isColor, get = get })
local HOUSE_PAINT = ns.House.PAINT
ns.House = nil










local function veilFor(frame)
	local VEIL_OUT, VEIL_SLICE = 24, 24 / 64
	local v = frame.psSkin.veil
	if v then return v end
	v = CreateFrame("Frame", nil, frame)
	v:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
	v:SetPoint("TOPLEFT", frame, "TOPLEFT", -VEIL_OUT, VEIL_OUT)
	v:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", VEIL_OUT, -VEIL_OUT)
	local tex, a, b = Theme.Media("veil-soft"), VEIL_SLICE, 1 - VEIL_SLICE

	local cells = {
		{ 0, a, 0, a }, { a, b, 0, a }, { b, 1, 0, a },
		{ 0, a, a, b }, { a, b, a, b }, { b, 1, a, b },
		{ 0, a, b, 1 }, { a, b, b, 1 }, { b, 1, b, 1 },
	}
	v.parts = {}
	for i, c in ipairs(cells) do
		local t = v:CreateTexture(nil, "BACKGROUND", nil, -8)
		t:SetTexture(tex)
		t:SetTexCoord(c[1], c[2], c[3], c[4])
		v.parts[i] = t
	end
	local p, E = v.parts, VEIL_OUT
	p[1]:SetPoint("TOPLEFT", v, "TOPLEFT"); p[1]:SetSize(E, E)
	p[3]:SetPoint("TOPRIGHT", v, "TOPRIGHT"); p[3]:SetSize(E, E)
	p[7]:SetPoint("BOTTOMLEFT", v, "BOTTOMLEFT"); p[7]:SetSize(E, E)
	p[9]:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT"); p[9]:SetSize(E, E)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT"); p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT"); p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
	p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT"); p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
	p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT"); p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
	p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT")
	frame.psSkin.veil = v
	return v
end

local function showVeil(frame, token, alpha, own)
	local v = veilFor(frame)
	local r, g, b, a = Theme.Color(token)
	if isColor(own) then r, g, b = own[1], own[2], own[3] end
	a = alpha or a
	for i = 1, #v.parts do v.parts[i]:SetVertexColor(r, g, b, a) end
	v:Show()
	return v
end




local function gradientFill(frame, top, bottom, layer, sub, orient)
	local t = fill(frame, layer, sub)
	t:SetVertexColor(1, 1, 1, 1)
	if t.SetGradient and CreateColor then
		if orient == "HORIZONTAL" then
			t:SetGradient("HORIZONTAL", CreateColor(top[1], top[2], top[3], top[4] or 1), CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1))
		else
			t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1), CreateColor(top[1], top[2], top[3], top[4] or 1))
		end
	else
		t:SetVertexColor(top[1], top[2], top[3], top[4] or 1)
	end
	return t
end



local PANEL_BUTTON = { "Interface\\Buttons\\UI-Panel-Button-Up", "Interface\\Buttons\\UI-Panel-Button-Down",
	"Interface\\Buttons\\UI-Panel-Button-Disabled", "Interface\\Buttons\\UI-Panel-Button-Highlight" }
local function redButton(f)
	local d = f.psSkin
	if not d.red then
		local red = {}
		for i, coords in ipairs({ { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }) do
			local t = f:CreateTexture(nil, "BACKGROUND", nil, -6)
			t:SetTexCoord(coords[1], coords[2], 0, 0.6875)
			red[i] = t
		end
		red[1]:SetPoint("TOPLEFT"); red[1]:SetPoint("BOTTOMLEFT"); red[1]:SetWidth(12)
		red[3]:SetPoint("TOPRIGHT"); red[3]:SetPoint("BOTTOMRIGHT"); red[3]:SetWidth(12)
		red[2]:SetPoint("TOPLEFT", red[1], "TOPRIGHT"); red[2]:SetPoint("BOTTOMRIGHT", red[3], "BOTTOMLEFT")
		local hl = f:CreateTexture(nil, "HIGHLIGHT")
		hl:SetTexture(PANEL_BUTTON[4])
		hl:SetTexCoord(0, 0.625, 0, 0.6875)
		hl:SetBlendMode("ADD")
		hl:SetAllPoints(f)
		red.hl = hl
		d.red = red
	end
	local enabled = not (f.IsEnabled and not f:IsEnabled())
	local file = enabled and (f.psPressed and PANEL_BUTTON[2] or PANEL_BUTTON[1]) or PANEL_BUTTON[3]
	for i = 1, 3 do
		d.red[i]:SetTexture(file)
		d.red[i]:SetVertexColor(1, 1, 1, 1)
		d.red[i]:Show()
	end
	d.red.hl:Show()
	return d.red
end


local function hideAll(v)
	if type(v) ~= "table" then return end
	if v.Hide then v:Hide() return end
	for _, x in pairs(v) do hideAll(x) end
end


local function desaturate(t, d)
	if t.SetDesaturation then t:SetDesaturation(d) elseif t.SetDesaturated then t:SetDesaturated(d >= 0.5) end
end


local function untint(d)
	if not d.tinted then return end
	for t, rec in pairs(d.tinted) do
		local o = rec.orig
		t:SetVertexColor(o[1], o[2], o[3], o[4] or 1)
		desaturate(t, 0)
	end
	d.tinted = nil
end

local function clearSkin(f)
	local d = f.psSkin
	untint(d)
	if d.bg then d.bg:Hide() end
	if d.bg and d.kitFill then


		d.bg:SetTexture(Theme.Media("white"))
		d.bg:SetTexCoord(0, 1, 0, 1)
		if d.bg.SetHorizTile then d.bg:SetHorizTile(false); d.bg:SetVertTile(false) end
		d.bg:ClearAllPoints()
		d.bg:SetAllPoints(f)
		d.kitFill = nil
	end
	hideBorder(f)
	if f.psShadow then f.psShadow:Hide() end
	if d.veil then d.veil:Hide() end
	if d.nine then for _, n in pairs(d.nine) do if n then n:Hide() end end end
	if d.red then for i = 1, 3 do d.red[i]:Hide() end; d.red.hl:Hide() end
	if d.line then d.line:Hide() end

	if d.edge then hideAll(d.edge) end
	if d.hover then d.hover:SetVertexColor(1, 1, 1, 0) end

	if d.kit then hideAll(d.kit) end
end


local function bottomLine(f, token)
	local d = f.psSkin
	if not d.line then
		d.line = f:CreateTexture(nil, "BORDER")
		d.line:SetTexture(Theme.Media("white"))
		d.line:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		d.line:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		d.line:SetHeight(1)
	end
	d.line:SetVertexColor(Theme.Color(token))
	d.line:Show()
end



local function veilAlpha(f, token)
	local _, _, _, a = Theme.Color(token)
	local scale = (f.psBgAlpha or Theme.GroundAlpha()) / 0.94
	return math.min(1, a * scale)
end






local SKIN_PAINT = {
	halo = {
		window = function(f)
			if f.psBare then return bare(f) end
			local token = f.psGuide and "veil" or "veilWindow"
			showVeil(f, token, veilAlpha(f, token), f.psBgColor)
			local shown, size = Theme.WindowBorder()
			if shown and not f.psNoBorder and (isColor(get("ui.borderColor")) or get("ui.borderAccent")) then
				Theme.Border(f, Theme.Color("windowBorder"))
			else
				hideBorder(f)
			end
		end,
		panel = function(f)
			if f.psBare then return bare(f) end
			fill(f):SetVertexColor(Theme.Color("menuBg"))
			Theme.Border(f, Theme.Color("separator"))
		end,
		sidebar = function(f) end,
		inset = function(f)
			fill(f):SetVertexColor(1, 1, 1, 0.04)
		end,
		button = function(f)
			fill(f):SetVertexColor(Theme.Color("control"))
			Theme.Border(f, Theme.Color("border"))
			hoverWash(f)
		end,
		dropdown = function(f)
			fill(f):SetVertexColor(Theme.Color("control"))
			Theme.Border(f, Theme.Color("divider"))
			bottomLine(f, "accentLine")
			hoverWash(f)
		end,
		tile = function(f)
			fill(f):SetVertexColor(1, 1, 1, 0.05)
			hideBorder(f)
			hoverWash(f)
		end,
		editbox = function(f)
			fill(f):SetVertexColor(Theme.Color("inputBg"))
			if f.psFocused then
				local r, g, b = Theme.Accent()
				Theme.Border(f, r, g, b, 0.8)
			else
				Theme.Border(f, Theme.Color("border"))
			end
		end,
		checkbox = function(f)
			HOUSE_PAINT.checkbox(f)
			local d = f.psSkin
			d.box:SetSize(16, 16)
			fill(d.box):SetVertexColor(Theme.Color("inputBg"))
			Theme.Border(d.box, Theme.Color("box"))
		end,
	},
}
Theme.SKIN_PAINT = SKIN_PAINT

Theme.Paint = { fill = fill, hoverWash = hoverWash, bare = bare, hideBorder = hideBorder, redButton = redButton, house = HOUSE_PAINT }







local hookKits = setmetatable({}, { __mode = "k" })
local function skinStore(f)
	local kit
	if skinned[f] then
		local d = f.psSkin
		kit = d.kit
		if not kit then kit = {}; d.kit = kit end
	else
		kit = hookKits[f]
		if not kit then kit = {}; hookKits[f] = kit end
	end
	local api = kit.api
	if not api then api = {}; kit.api = api end
	local id = Theme.SkinId()
	local own = api[id]
	if not own then own = {}; api[id] = own end
	return own
end



local function kitColor(c, default)
	if type(c) == "string" then return Theme.Color(c) end
	if type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3], c[4] or 1 end
	if default then return kitColor(default) end
	return 1, 1, 1, 1
end



function Theme.ReduceMotion()
	return get("ui.reduceMotion") and true or false
end



local function kitGlow(f, o)
	o = o or {}
	local st = skinStore(f)
	local key = "glow:" .. tostring(o.key or o.point or "CENTER")
	local t = st[key]
	if not t then
		t = f:CreateTexture(nil, o.layer or "BACKGROUND", nil, o.sub or -5)
		t:SetTexture(Theme.Media("glow"))
		st[key] = t
	end
	t:SetBlendMode(o.blend or "ADD")
	local w, h = 96, 96
	if type(o.size) == "number" then w, h = o.size, o.size elseif type(o.size) == "table" then w, h = o.size[1] or w, o.size[2] or h end
	t:SetSize(w, h)
	local off = type(o.offset) == "table" and o.offset or {}
	t:ClearAllPoints()
	t:SetPoint("CENTER", f, o.point or "CENTER", off[1] or 0, off[2] or 0)
	t:SetVertexColor(kitColor(o.color, "accent"))
	t:Show()
	return t
end








local ART_FADES = { bottom = true, top = true, both = true, none = true, left = true, right = true }
local ARTINFO = setmetatable({}, { __mode = "k" })
local function artLayout(tex, twin, info)
	local o, f = info.opts, info.frame
	local w = o.width or f:GetWidth() or 0
	local h = o.height or f:GetHeight() or 0
	local c = type(o.coords) == "table" and o.coords or { 0, 1, 0, 1 }
	local l, r, t, b = c[1] or 0, c[2] or 1, c[3] or 0, c[4] or 1
	if o.crop ~= "stretch" and w > 0 and h > 0 then
		local aspect = tonumber(o.aspect) or 4 / 3
		local fa = w / h
		if fa > aspect then
			local keep = (b - t) * aspect / fa
			local mid = t + (b - t) * (tonumber(o.focus) or 0.5)
			local top0, bottom0 = t, b
			t, b = mid - keep / 2, mid + keep / 2
			if t < top0 then t, b = top0, top0 + keep elseif b > bottom0 then t, b = bottom0 - keep, bottom0 end
		else
			local keep = (r - l) * fa / aspect
			local mid = (l + r) / 2
			l, r = mid - keep / 2, mid + keep / 2
		end
	end
	local tr, tg, tb = kitColor(o.tint, { 1, 1, 1, 1 })
	local alpha = math.max(0, math.min(0.35, tonumber(o.alpha) or 0.2))
	local function place(tx, part)
		tx:ClearAllPoints()
		local fade = o.fade or "bottom"
		local tt, bb = t, b
		if part then

			local half = h / 2
			tx:SetPoint("TOPLEFT", f, "TOPLEFT", 0, part == "top" and 0 or -half)
			tx:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, part == "top" and 0 or -half)
			tx:SetHeight(half)
			if part == "top" then bb = (t + b) / 2 else tt = (t + b) / 2 end
			fade = part
		else
			local anchors = o.anchors
			if type(anchors) == "table" and #anchors > 0 then
				for _, p in ipairs(anchors) do tx:SetPoint(p[1], p[2] or f, p[3] or p[1], p[4] or 0, p[5] or 0) end
			else
				tx:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
				tx:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
				if o.height then tx:SetHeight(o.height) else tx:SetPoint("BOTTOM", f, "BOTTOM", 0, 0) end
			end
		end
		tx:SetTexCoord(l, r, tt, bb)
		desaturate(tx, math.max(0, math.min(1, tonumber(o.desaturate) or 0.7)))
		if fade ~= "none" and tx.SetGradient and CreateColor then
			local on, off = CreateColor(tr, tg, tb, alpha), CreateColor(tr, tg, tb, 0)
			if fade == "bottom" then tx:SetGradient("VERTICAL", off, on)
			elseif fade == "top" then tx:SetGradient("VERTICAL", on, off)
			elseif fade == "left" then tx:SetGradient("HORIZONTAL", off, on)
			else tx:SetGradient("HORIZONTAL", on, off) end
		else
			tx:SetVertexColor(tr, tg, tb, alpha)
		end
	end
	local both = (o.fade == "both")
	place(tex, both and "top" or nil)
	if both then place(twin, "bottom"); twin:Show() else twin:Hide() end
end

local function kitGameArt(f, o)
	if type(o) ~= "table" or (o.file == nil) then error("kit.gameArt needs { file = path or fileID, ... }", 2) end
	if o.fade ~= nil and not ART_FADES[o.fade] then error("kit.gameArt: fade must be bottom, top, both, left, right or none", 2) end
	local st = skinStore(f)
	local key = "gameArt:" .. tostring(o.key or "art")
	local a = st[key]
	if not a then
		local layer, sub = o.layer or "BACKGROUND", o.sub or -6
		a = { tex = f:CreateTexture(nil, layer, nil, sub), twin = f:CreateTexture(nil, layer, nil, sub) }
		a.tex.psArt = a
		st[key] = a
		ARTINFO[a] = { frame = f }
		if f.HookScript then
			f:HookScript("OnSizeChanged", function()
				local info = ARTINFO[a]
				if info and info.opts and a.tex:IsShown() then artLayout(a.tex, a.twin, info) end
			end)
		end
	end
	local info = ARTINFO[a]
	info.opts = o
	if info.file ~= o.file and not info.fading then
		info.file = o.file
		a.tex:SetTexture(o.file)
		a.twin:SetTexture(o.file)
	end
	a.tex:Show()
	artLayout(a.tex, a.twin, info)
	return a.tex
end




local function kitCrossfade(tex, file, seconds)
	local a = type(tex) == "table" and tex.psArt
	local info = a and ARTINFO[a]
	if not info then
		if type(tex) == "table" and tex.SetTexture then tex:SetTexture(file) end
		return
	end
	if info.file == file then return end
	local A = ns.Anim
	if Theme.ReduceMotion() or not (A and A.To) or not a.tex:IsVisible() then
		info.file = file
		a.tex:SetTexture(file)
		a.twin:SetTexture(file)
		return
	end
	local f = info.frame
	if not a.ntex then
		local layer, sub = a.tex:GetDrawLayer()
		a.ntex, a.ntwin = f:CreateTexture(nil, layer, nil, sub), f:CreateTexture(nil, layer, nil, sub)
	end
	a.ntex:SetTexture(file)
	a.ntwin:SetTexture(file)
	artLayout(a.ntex, a.ntwin, info)
	a.ntex:Show()
	local dur = tonumber(seconds) or 0.6
	info.fading = true
	a.ntex:SetAlpha(0); a.ntwin:SetAlpha(0)
	A.To(a.ntex, "alpha", 0, 1, dur, "linear")
	A.To(a.ntwin, "alpha", 0, 1, dur, "linear")
	A.To(a.twin, "alpha", 1, 0, dur, "linear")
	A.To(a.tex, "alpha", 1, 0, dur, "linear", function()
		info.file, info.fading = file, nil
		a.tex:SetTexture(file); a.twin:SetTexture(file)
		a.tex:SetAlpha(1); a.twin:SetAlpha(1)
		a.ntex:Hide(); a.ntwin:Hide()
	end)
end





local function kitTintArt(f, o)
	local d = f.psSkin
	if not (d and o) then return end
	d.tinted = d.tinted or {}
	local tr, tg, tb = kitColor(o.tint, { 1, 1, 1, 1 })
	local k = 1 + math.max(-1, math.min(1, tonumber(o.brightness) or 0))
	tr, tg, tb = math.min(1, tr * k), math.min(1, tg * k), math.min(1, tb * k)
	local desat = math.max(0, math.min(1, tonumber(o.desaturate) or 0))
	local function each(t, depth)
		if type(t) ~= "table" or depth > 6 then return end
		if t.GetObjectType then

			if t.SetVertexColor and t:GetObjectType() == "Texture" and not t.psArtTinted then
				local rec = d.tinted[t]
				local cr, cg, cb, ca = t:GetVertexColor()

				if not rec or not (rec.set and math.abs(cr - rec.set[1]) < 1e-3 and math.abs(cg - rec.set[2]) < 1e-3 and math.abs(cb - rec.set[3]) < 1e-3) then
					rec = { orig = { cr, cg, cb, ca or 1 } }
					d.tinted[t] = rec
				end
				local o0 = rec.orig
				rec.set = { o0[1] * tr, o0[2] * tg, o0[3] * tb }
				t:SetVertexColor(rec.set[1], rec.set[2], rec.set[3], o0[4])
				desaturate(t, desat)
			end
			return
		end
		for key, x in pairs(t) do
			if key ~= "api" then each(x, depth + 1) end
		end
	end
	each(d.kit, 0)
	each(d.red, 0)
	each(d.nine, 0)
	if d.kitFill and d.bg then each(d.bg, 0) end
end

local KIT = {
	fill = fill, hoverWash = hoverWash, hideBorder = hideBorder, store = skinStore,

	gradient = gradientFill,
	border = function(f, r, g, b, a, layer, size) return Theme.Border(f, r, g, b, a, layer, size) end,
	bare = function(f)
		bare(f)
		hideAll(skinStore(f))
	end,
	glow = kitGlow, gameArt = kitGameArt, crossfade = kitCrossfade, tintArt = kitTintArt,
	color = kitColor,
}
Theme.SkinKit = KIT



local function ownPainter(s, frame, kind)
	local own = s.paint
	if not own then return nil end
	if kind == "window" then
		if frame.psGuide and own.guide then return own.guide end
		if frame.psLight and own.toast then return own.toast end
	end
	return own[kind]
end






local refreshing, refreshAgain = false, false
failSkin = function(id, err, deferred)
	local s = SKINS[id]
	if FAILED[id] or not s or s.builtin then return end
	FAILED[id] = tostring(err)
	if skinMemo then skinMemo.id, skinMemo.key = nil, nil end
	local who = s.addon or "?"
	if ns.NoteError then ns.NoteError(format("skin %s (%s): %s", id, who, tostring(err))) end
	if ns.Print and ns.L then
		ns.Print(format(ns.L["The skin %s (from %s) ran into an error, so Nolvus's own look stands in until you reload. Its addon may need an update."], s.name or id, who))
	end
	if refreshing then
		refreshAgain = true
	elseif deferred then
		if ns.After then ns.After(0, function() Theme.Refresh() end) end
	elseif Theme.Refresh then
		Theme.Refresh()
	end
end


local ART_BASES = { hearth = true, forever = true, blizzard = true, classic = true }



local function artTintNow()
	local s = SKINS[Theme.SkinId()]
	if not s or s.builtin or not ART_BASES[baseOf(s)] then return nil end
	return field(s, "artTint")
end






function Theme.TintArt(t, r, g, b, a)
	r, g, b, a = r or 1, g or 1, b or 1, a or 1
	local o = artTintNow()
	local desat = 0
	if o then
		local tr, tg, tb = kitColor(o.tint, { 1, 1, 1, 1 })
		local k = 1 + math.max(-1, math.min(1, tonumber(o.brightness) or 0))
		r, g, b = math.min(1, r * tr * k), math.min(1, g * tg * k), math.min(1, b * tb * k)
		desat = math.max(0, math.min(1, tonumber(o.desaturate) or 0))
	end
	t:SetVertexColor(r, g, b, a)
	desaturate(t, desat)
	t.psArtTinted = o and true or nil
end



local function finishPaint(s, frame, kind, base)
	if kind == "window" then
		local sh = field(s, "shadow")
		if sh == false or (sh and (frame.psBare or get("ui.shadow") == false)) then
			if frame.psShadow then frame.psShadow:Hide() end
		elseif sh then
			local sd = shadowFor(frame, sh.size, sh.drop)
			local r, g, b = kitColor(sh.color, "shadow")
			local strength = tonumber(get("ui.shadowStrength")) or 1
			local ground = frame.psBgAlpha or Theme.GroundAlpha()
			local a = math.min(1, sh.alpha * strength) * math.min(1, ground + 0.1)
			for i = 1, #sd.parts do sd.parts[i]:SetVertexColor(r, g, b, a) end
			sd:Show()
		end
	end
	local tint = ART_BASES[base] and field(s, "artTint")
	if tint then kitTintArt(frame, tint) end
end

local function paint(frame, kind)
	frame.psSkin = frame.psSkin or {}
	local id = Theme.SkinId()
	local s = SKINS[id]
	local base = s and baseOf(s) or "nolvusquests"

	local look = id == base and id or (id .. "/" .. base)
	if frame.psSkin.skin ~= look then
		if frame.psSkin.skin then
			clearSkin(frame)



			if hookKits[frame] then hideAll(hookKits[frame]) end
		end
		frame.psSkin.skin = look
	end
	local own = SKIN_PAINT[base]
	local fn = (own and own[kind]) or HOUSE_PAINT[kind] or HOUSE_PAINT.panel
	local registered = s and not s.builtin
	local mine = registered and ownPainter(s, frame, kind)
	local ok, err = true, nil
	if mine then
		ok, err = pcall(mine, frame, fn, KIT)
	else
		fn(frame)
	end
	if ok and registered then ok, err = pcall(finishPaint, s, frame, kind, base) end
	if not ok then


		if drawing.id then return pcall(fn, frame) end
		failSkin(id, err)

		if refreshing then paint(frame, kind) end
		return
	end




	local after = frame.psAfterPaint
	if after then after(frame) end
end

function Theme.Skin(frame, kind)
	if type(frame) ~= "table" then return frame end
	kind = kind or "panel"
	skinned[frame] = kind
	paint(frame, kind)
	return frame
end


function Theme.Repaint(frame)
	local kind = skinned[frame]
	if kind then paint(frame, kind) end
end


function Theme.SetTabSelected(tab, selected)
	tab.psSelected = selected and true or false
	if skinned[tab] then paint(tab, "tab") end
end


function Theme.SetFocused(box, focused)
	box.psFocused = focused and true or false
	if skinned[box] == "editbox" then paint(box, "editbox") end
end





local handlers = {}
local fullOnly = {}





function Theme.OnChanged(fn, full)
	if type(fn) ~= "function" then return end
	handlers[#handlers + 1] = fn
	if full then fullOnly[fn] = true end
end


local applied
local function switchSkin()
	local id = Theme.SkinId()
	if id == applied then return end
	local was = applied and SKINS[applied]
	applied = id

	local internal = ns.ThemeInternal
	if internal and internal.onSwitch then internal.onSwitch(id) end

	for _, kit in pairs(hookKits) do hideAll(kit) end
	for _, step in ipairs({ { was, "onLeave" }, { SKINS[id], "onApply" } }) do
		local s, name = step[1], step[2]
		if s and type(s[name]) == "function" then
			local ok, err = pcall(s[name], s.id)
			if not ok then failSkin(s.id, err) end
		end
	end
end

local function tell(live)
	for i = 1, #handlers do
		local fn = handlers[i]
		if not (live and fullOnly[fn]) then
			local ok, err = pcall(fn)
			if not ok and geterrorhandler then geterrorhandler()(err) end
		end
	end
end

local livePending, liveFrame, liveRun = false, nil, nil
local liveChanged






local repaintAll
do
	local paintWhenShown
	local weak = { __mode = "k" }
	local stale = setmetatable({}, weak)
	local hooked = setmetatable({}, weak)
	local walked
	local function hider(o)
		local up = o.GetParent
		local p = up and up(o)
		if not p then return false end
		local r = walked and walked[p]
		if r == nil then
			local shown = p.IsShown
			if shown and not shown(p) then
				r = p.HookScript and p or true
			else
				r = hider(p)
			end
			if walked then walked[p] = r end
		end
		return r
	end


	local waitOn, waitParent = setmetatable({}, weak), setmetatable({}, weak)
	local function showStale(h)
		local set = stale[h]
		if not set then return end
		stale[h] = nil
		for frame in pairs(set) do
			waitOn[frame] = nil
			local kind = skinned[frame]
			if kind then paintWhenShown(frame, kind) end
		end
	end
	function paintWhenShown(frame, kind)
		if not frame.IsShown then return paint(frame, kind) end
		local h = hider(frame)
		if not h or h == true then return paint(frame, kind) end
		local set = stale[h]
		if not set then
			set = setmetatable({}, weak)
			stale[h] = set
			if not hooked[h] then
				hooked[h] = true
				h:HookScript("OnShow", showStale)
			end
		end
		set[frame] = true
		waitOn[frame], waitParent[frame] = h, frame:GetParent()
	end
	local function paintSkinned()
		for frame, kind in pairs(skinned) do
			local h = waitOn[frame]
			if not (h and not h:IsShown() and waitParent[frame] == frame:GetParent()) then paintWhenShown(frame, kind) end
		end
	end
	function repaintAll()
		switchSkin()
		for sky in pairs(bands) do paintBand(sky) end
		walked = {}
		local ok, err = pcall(paintSkinned)
		walked = nil
		if not ok then error(err, 0) end
		if Fonts.moved() then
			Fonts.pass = false
			local ok2, err2 = pcall(function() for fs, role in pairs(fonted) do paintFont(fs, role) end end)
			Fonts.pass = nil
			if not ok2 then error(err2, 0) end
		end
	end
end



function Theme.Refresh()
	P = nil
	livePending = false
	refreshing = true
	memo, skinMemo = { faces = {}, cards = {} }, {}
	local ok, err = pcall(repaintAll)
	refreshing = false
	if not ok then
		memo, skinMemo = nil, nil
		error(err, 0)
	end

	if refreshAgain then
		refreshAgain = false
		memo, skinMemo = nil, nil
		return Theme.Refresh()
	end



	if Theme.FollowsEllesmereFont() and C_Timer and C_Timer.After and not retextQueued then
		retextQueued = true
		ns.After(0, function()
			retextQueued = false
			for fs in pairs(fonted) do textAgain(fs) end
		end)
	end
	tell(false)
	memo, skinMemo = nil, nil
end


local function sameEntry(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in pairs(a) do if b[k] ~= v then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local function repaintShown(changed)
	for sky in pairs(bands) do
		if sky:IsVisible() then paintBand(sky) end
	end
	for frame, kind in pairs(skinned) do
		if frame:IsVisible() then paint(frame, kind) end
	end
	if changed.shade then
		for fs in pairs(fonted) do
			if fs:IsVisible() then paintShadow(fs) end
		end
	end
end






local function liveRepaint()
	local was = P
	P = nil
	local pal = Theme.Palette()
	local changed = {}
	for name, c in pairs(pal) do
		if not (was and sameEntry(was[name], c)) then changed[name] = true end
	end
	if was then
		for name in pairs(was) do
			if pal[name] == nil then changed[name] = true end
		end
	end
	refreshing = true
	memo, skinMemo = { faces = {}, cards = {} }, {}
	local ok, err = pcall(repaintShown, changed)
	refreshing = false
	if not ok then
		memo, skinMemo = nil, nil
		error(err, 0)
	end
	if refreshAgain then
		refreshAgain = false
		memo, skinMemo = nil, nil
		return Theme.Refresh()
	end
	liveChanged = changed
	tell(true)
	liveChanged, memo, skinMemo = nil, nil, nil
end




function Theme.LiveChanged() return liveChanged end



function Theme.LiveHidden(frame) return liveChanged ~= nil and not frame:IsVisible() end



local function runLive(self)
	self:SetScript("OnUpdate", nil)
	if not livePending then return end
	livePending = false
	liveRepaint()
end
local function queueLive()
	livePending = true
	if not liveFrame then
		liveFrame = CreateFrame("Frame")
		liveRun = ns.Safe and ns.Safe(runLive) or runLive
	end
	liveFrame:SetScript("OnUpdate", liveRun)
end







local retextFrames = {}
local function within(region, frame)
	local p = region:GetParent()
	while p do
		if p == frame then return true end
		p = p:GetParent()
	end
	return false
end
function Theme.RetextLater(frame)
	if type(frame) ~= "table" or not (C_Timer and C_Timer.After) then return end
	if retextFrames[frame] then return end
	retextFrames[frame] = true
	ns.After(0, function()
		retextFrames[frame] = nil
		if not frame:IsVisible() then return end
		for fs in pairs(fonted) do

			if fs:GetObjectType() == "FontString" and fs:IsVisible() and within(fs, frame) then textAgain(fs) end
		end
	end)
end

local LOOKS = {
	["ui.accent"] = true, ["ui.font"] = true, ["ui.textSize"] = true, ["ui.guideTextSize"] = true, ["ui.skin"] = true, ["ui.scheme"] = true, ["ui.bgColor"] = true, ["ui.bgOpacity"] = true,
	["ui.brightness"] = true, ["ui.matchAccent"] = true, ["ui.classAccent"] = true, ["ui.matchFont"] = true,
	["ui.border"] = true, ["ui.borderColor"] = true, ["ui.borderAccent"] = true, ["ui.borderSize"] = true,
	["ui.band"] = true, ["ui.shadow"] = true, ["nav.arrowColor"] = true, ["nav.arrowNearColor"] = true, ["nav.mapIcons"] = true,
	["ui.fontOutline"] = true, ["ui.textShadow"] = true, ["ui.headingFont"] = true, ["ui.headingSize"] = true, ["ui.smallSize"] = true,
	["ui.textColor"] = true, ["ui.textDimColor"] = true, ["ui.textMutedColor"] = true, ["ui.panelColor"] = true, ["ui.sidebarColor"] = true,
	["ui.hairlineOpacity"] = true, ["ui.shadowStrength"] = true, ["ui.starAlpha"] = true, ["ui.haze"] = true, ["ui.rim"] = true,
	["ui.colors"] = true,
	["ui"] = true, ["nav"] = true, [""] = true,
}
for _, name in ipairs(Theme.SUBJECTS) do LOOKS["ui.colors." .. name] = true end




local LIVE = {
	["ui.accent"] = true, ["ui.bgColor"] = true, ["ui.bgOpacity"] = true, ["ui.brightness"] = true,
	["ui.panelColor"] = true, ["ui.sidebarColor"] = true, ["ui.borderColor"] = true,
	["ui.textColor"] = true, ["ui.textDimColor"] = true, ["ui.textMutedColor"] = true,
	["ui.hairlineOpacity"] = true, ["ui.shadowStrength"] = true, ["ui.starAlpha"] = true,
	["nav.arrowColor"] = true, ["nav.arrowNearColor"] = true,
}
for _, name in ipairs(Theme.SUBJECTS) do LIVE["ui.colors." .. name] = true end



function Theme.LivePaints(path) return LIVE[path] == true end




function Theme.IsLook(path)
	if LOOKS[path] or path == "ui.skinVariants" then return true end
	return path:sub(1, 16) == "ui.skinVariants." and path:sub(17) == Theme.SkinId()
end



if ns.RegisterDefaults then
	local colors = {}
	for _, name in ipairs(Theme.SUBJECTS) do colors[name] = false end
	ns.RegisterDefaults("ui", {
		fontOutline = "none",
		textShadow = "skin",
		headingFont = "body",
		headingSize = 1,
		smallSize = 1,
		textColor = false, textDimColor = false, textMutedColor = false,
		colors = colors,
		panelColor = false, sidebarColor = false,
		hairlineOpacity = 1,
		shadowStrength = 1,
		starAlpha = 1,
		haze = true,
		rim = true,
		animSpeed = 1,
		skinVariants = {},
	})
end


local COLOURS = { ["ui.accent"] = true, ["ui.borderColor"] = true }


local function sourceOff(path)
	if COLOURS[path] then
		if not isColor(get(path)) then return false end
		ns.Set(path, nil)
	else
		if not get(path) then return false end
		ns.Set(path, false)
	end
	return true
end



local RIVALS = {
	["ui.accent"] = { "ui.matchAccent", "ui.classAccent" },
	["ui.matchAccent"] = { "ui.accent", "ui.classAccent" },
	["ui.classAccent"] = { "ui.accent", "ui.matchAccent" },
	["ui.borderColor"] = { "ui.borderAccent" },
	["ui.borderAccent"] = { "ui.borderColor" },
}



local batching, batchRefresh = false, false
if ns.On then
	ns.On("SETTING_CHANGED", function(path, value)
		local rivals = RIVALS[path]
		if rivals and (COLOURS[path] and isColor(value) or not COLOURS[path] and value) then
			local changed = false
			for _, rival in ipairs(rivals) do changed = sourceOff(rival) or changed end

			if changed then return end
		end
		if Theme.IsLook(path) then
			if batching then
				batchRefresh = true
			elseif LIVE[path] and ns.SettingLive and ns.SettingLive() then
				queueLive()
			else
				Theme.Refresh()
			end
		end
	end)
end




if ns.RegisterEvent then
	local function moved()
		ctxRead = false
		local s = SKINS[Theme.SkinId()]
		if not (s and s.resolve and not FAILED[s.id]) then return end
		readContext()
		local ok, rt, rf = pcall(s.resolve, contextFor(s))
		if not ok or answerKey(rt, rf) ~= answered[s.id] then Theme.Refresh() end
	end
	ns.RegisterEvent("PLAYER_ENTERING_WORLD", moved)
	ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", moved)
end




local function migrate()
	local db = ns.DB and ns.DB()
	local ui = db and db.settings and db.settings.ui
	if type(ui) ~= "table" then return end
	local c = ui.accent
	if isColor(c) then
		local same = true
		for i = 1, 3 do
			if math.abs(c[i] - DEFAULT_ACCENT[i]) > 0.002 then same = false end
		end
		if same then ui.accent = nil end
	elseif c ~= nil then
		ui.accent = nil
	end
	P = nil
end
if ns.OnInit then ns.OnInit(migrate) end






if ns.RegisterMigration then
	ns.RegisterMigration("guideTextSize", function(s)
		local ui = s.ui
		if type(ui) == "table" and ui.guideTextSize == nil and tonumber(ui.textSize) then ui.guideTextSize = ui.textSize end
	end)
end



if ns.RegisterMigration then
	ns.RegisterMigration("pickerScale", function(s)
		local ui = s.ui
		if type(ui) == "table" and ui.pickerScale == nil and tonumber(ui.menuScale) and tonumber(ui.menuScale) ~= 1 then ui.pickerScale = ui.menuScale end
	end)
end









if ns.RegisterMigration then
	ns.RegisterMigration("menuScale092", function(s, ran)
		local ui = s.ui
		local v = type(ui) == "table" and tonumber(ui.menuScale)
		if not v then return end
		v = math.min(1.4, math.max(0.7, v / (ran.pickerScale and 1.15 or 0.92)))
		ui.menuScale = v ~= 1 and v or nil
	end)
end


if ns.OnLogin then ns.OnLogin(function() if get("ui.classAccent") then Theme.Refresh() end end) end







local function onSkin(primitives)
	S = primitives
	if S.OnLooksChanged then
		pcall(S.OnLooksChanged, function() Theme.Refresh() end)
	end
	Theme.Refresh()
end

if EllesmereUI and EllesmereUI.RegisterSkin then
	provider = "EllesmereUI"
	pcall(EllesmereUI.RegisterSkin, ADDON, onSkin)


elseif ErgoBarsLooks and ErgoBarsLooks.RegisterSkin then
	provider = "ErgoBars"
	pcall(ErgoBarsLooks.RegisterSkin, ADDON, onSkin)
end


if ns.RegisterEvent then
	ns.RegisterEvent("UI_SCALE_CHANGED", function() Theme.Refresh() end)
	ns.RegisterEvent("DISPLAY_SIZE_CHANGED", function() Theme.Refresh() end)
end




local function batch(fn)
	batching, batchRefresh = true, false
	local ok, err = pcall(fn)
	batching = false
	if batchRefresh then
		batchRefresh = false
		Theme.Refresh()
	end
	return ok, err
end




ns.ThemeInternal = {
	ART = ART,
	BRAND = BRAND,
	FAILED = FAILED,
	FAMILIES = FAMILIES,
	HOUSE_EXTRA = HOUSE_EXTRA,
	RIVALS = RIVALS,
	ROLES = ROLES,
	SCHEMES = SCHEMES,
	SCHEME_INFO = SCHEME_INFO,
	SCHEME_WASH = SCHEME_WASH,
	SHARED = SHARED,
	SKINS = SKINS,
	SKIN_FONT = SKIN_FONT,
	SKIN_ICON = SKIN_ICON,
	SKIN_PALETTES = SKIN_PALETTES,
	SKIN_ROLES = SKIN_ROLES,
	SKIN_SHADOW = SKIN_SHADOW,
	WASH = WASH,
	copy = copy,
	failSkin = failSkin,
	floor = floor,
	format = format,
	get = get,
	ipairs = ipairs,
	isColor = isColor,
	isLight = isLight,
	pairs = pairs,
	pcall = pcall,
	resolve = resolve,
	shifted = shifted,
	shadowFor = shadowFor,
	veilAlpha = veilAlpha,
	switchSkin = switchSkin,
	type = type,
	batch = batch,
	field = field,
	variantOf = variantOf,
	previewing = previewing,



	drawing = drawing,
	paint = paint,
	paintFont = paintFont,
	provide = function(tokens, font) readTokens, readFont = tokens, font end,
}
