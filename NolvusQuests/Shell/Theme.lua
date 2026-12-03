-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy
local Theme = {}
ns.Theme = Theme

local type, pairs, ipairs, pcall, floor = type, pairs, ipairs, pcall, math.floor
local format = string.format

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

---------------------------------------------------------------------------
-- Style sheet: every layout and style value of the settings window, copied once here
-- and read by every page and widget of the main and settings windows.
-- A wider window keeps these spacings; only the content widens. Type sizes: the sheet's + FONT_BUMP.
---------------------------------------------------------------------------
local FS = {
	-- window (P.13-18, P.31)
	WIDTH = 1180, HEIGHT = 730, HEADER_H = 46, FOOTER_H = 34, FOOTER_RISE = 8,
	LEFT_W = 200, RIGHT_W = 280, PAD = 12, EDGE = 14, GAP = 8, INNER = 10, SCROLL_GUTTER = 14,
	-- rows and sections (P.19-29)
	ROW_H = 36, SECTION_H = 34, ROW_GAP = 4, HALF_GAP = 8,
	SEC_X = 10, SEC_TOP = 2, SEC_BOTTOM = 10, SEC_GAP = 10, INDENT = 0,
	BOX_W = 200, BOX_HALF_W = 150,
	ROW_LABEL_X = 6, ROW_CONTROL_R = 4, ROW_BOX_R = 6, ROW_LABEL_GAP = 10,   -- P.766-800, P.1269, P.1325
	ROW_HOVER = { 1, 0.84, 0.50, 0.26 },          -- P.783 goldHighlight hover plate
	-- section heading (P.1851-1910): title 24 in (6 without chevron), 8 up; chevron 14, 5 left; line 2 up
	SECTION_TITLE_X = 24, SECTION_TITLE_X_PLAIN = 6, SECTION_TITLE_Y = 8, SECTION_CHEVRON = 14,
	SECTION_CHEVRON_GAP = 5, SECTION_LINE_Y = 2, SECTION_RESET_R = 8, SECTION_RESET_Y = 6,
	SECTION_BOX_ALPHA = 0.25,                      -- P.1962 Box(b, 0.25)
	BOX_ALPHA = 0.28,                              -- P.386 Box default
	-- controls (P.458 Switch, P.1065 range, P.1325 button, P.1392 key button, P.1492 button groups)
	SWITCH_W = 30, SWITCH_H = 29,
	SLIDER_W = 234, SLIDER_HALF_W = 150, SLIDER_H = 20, SLIDER_R = 58, VALUE_W = 48, VALUE_R = 6,
	BUTTON_W = 200, BUTTON_H = 22, BUTTON_GAP = 6, BUTTON_TEXT_PAD = 40,
	KEY_W = 170, KEY_H = 24,
	SWATCH = 18, SWATCH_RIM = 2, SWATCH_RIM_COLOR = { 0.65, 0.49, 0.27 },   -- ColorPicker.lua 700-706
	-- plates and tabs (P.423 Plate, P.3254-3266, P.2169)
	PLATE_TEXT_PAD = 8, TAB_H = 26, TAB_ROW_H = 32, TAB_LEFT = 4, TAB_GAP = 4, TAB_PAD = 28, TAB_PAD_MIN = 12,
	TAB_LINE_GAP = 6,                              -- P.3254-3266: 26 high tabs in the 32 row, the line under the row (32 - 26)
	TAB_LINE = { 0.50, 0.38, 0.21, 1 },
	-- page header (P.3183-3235, P.2108-2111): plate 42 at (0,-2); title 12 right, 2 down; desc 4 under;
	-- height max(52, title + 4 + desc + 10); the page 10 under the header
	HEAD_PLATE = 42, HEAD_PLATE_Y = 2, HEAD_ICON = 26, HEAD_TITLE_GAP = 12, HEAD_TITLE_Y = 2,
	HEAD_DESC_GAP = 4, HEAD_MIN = 52, HEAD_BOTTOM = 10, PAGE_TOP = 10,
	HEAD_DESC_COLOR = { 0.64, 0.6, 0.54 },
	-- the list on the left (P.2462, P.2580-2640)
	NAV_H = 30, NAV_TEXT_X = 36, NAV_RIGHT = 6, NAV_ICON = 18, NAV_RING_ICON = 24, NAV_ICON_X = 10,
	NAV_X = 6, NAV_GROUP_Y = 12, NAV_GROUP_STEP = 30, NAV_GROUP_X = 8, NAV_BAR_Y = 5,
	NAV_GROUP_COLOR = { 0.66, 0.55, 0.36 }, NAV_ON = { 0.85, 0.80, 0.70 }, NAV_SELECTED = { 1, 0.84, 0.50 },
	-- NEW label (P.44)
	NEW_SCALE = 0.65, NEW_GAP = 3, NEW_W = 20,
	-- colours (P.40, P.244, P.272, P.340-341, P.449-452, P.2031)
	TEXT_WHITE = { 1, 1, 1 }, GREY = { 0.5, 0.5, 0.5 }, TITLE_YELLOW = { 1, 0.82, 0 },
	GOLD_HIGHLIGHT = { 1, 0.84, 0.50 }, BRONZE = { 0.65, 0.49, 0.27 }, EDGE_HOVER = { 0.98, 0.74, 0.36 },
	RING_TINT = { 0.80, 0.60, 0.34 },
	-- type (P.241-300): Friz Quadrata in the sheet's sizes
	-- quest tracker (Modules/ObjectiveTracker.lua C, from BetterQuestTracker's layout, MIT): O.34-41, used O.2381-2773, 3667
	QT_HEADER = 30, QT_HEADER_INSET = 8, QT_PAD = 14,            -- O.34-36: header band, its inset, text from the frame edges
	QT_INDENT = 10,                                              -- O.37, O.2459: objectives this far in from their quest's title
	QT_LIST_TOP = 10, QT_LIST_BOTTOM = 14,                       -- O.38-39, O.3667, O.2773: header line to first line; last line to bottom
	QT_LINE_GAP = 2, QT_QUEST_GAP = 9, QT_GROUP_GAP = 10,        -- O.40, O.2381/2448/2522: under every line; between quests; between groups
	QT_ZONE_GAP = 5,                                             -- O.41, O.2428: under a heading, before its first quest
	QT_ART_TEXT = 7,                                             -- O.2208: text inset on Blizzard's header strip
	FONT = { Huge = 22, Large = 17, Normal = 13, Small = 12, Tiny = 11, Button = 13, ButtonSmall = 11 },
	-- the dialog (D.32-36, D.240-266)
	DIALOG_W = 360, DIALOG_PAD = 18, DIALOG_BUTTON_W = 130, DIALOG_BUTTON_H = 24, DIALOG_BUTTON_GAP = 12,
	DIALOG_BG = { 0.05, 0.05, 0.05, 0.95 }, DIALOG_TOP = 135, DIALOG_EDGE = 16, DIALOG_INSET = 4,
}
-- the user asked twice for the windows' words one point larger than the sheet's
FS.FONT_BUMP = 1
function FS.Size(key) return (FS.FONT[key] or 13) + FS.FONT_BUMP end
Theme.SHEET = FS
ns.FlareStyle = FS

---------------------------------------------------------------------------
-- Palette data
---------------------------------------------------------------------------

local DEFAULT_ACCENT = { 0.9, 0.73, 0.4 }

local SHARED = {
	success = { 0.42, 0.85, 0.6, 1 },
	warning = { 0.98, 0.75, 0.3, 1 },
	danger = { 0.96, 0.45, 0.45, 1 },
	quest = { 1, 0.84, 0.45, 1 },
	npc = { 0.58, 0.79, 1, 1 },
	item = { 0.78, 0.68, 1, 1 },
	place = { 0.96, 0.68, 0.52, 1 },
	object = { 0.86, 0.79, 0.66, 1 },
	level = { 0.96, 0.97, 0.99, 1 },
	skill = { 0.6, 0.88, 0.46, 1 },
	spell = { 0.47, 0.86, 0.93, 1 },
	faction = { 0.97, 0.6, 0.79, 1 },
	area = { 0.93, 0.75, 0.6, 1 },
	achievement = { 1, 0.64, 0.32, 1 },
	dungeon = { 0.64, 0.52, 1, 1 },
	rare = { 1, 0.5, 0.32, 1 },
}

local ART = {
	mapUnexplored = { 0.6, 0.66, 0.9, 1 },
	haze = { 0.29, 0.376, 0.667, 0.25 },
}

local BRAND = {
	discord = { 0.345, 0.396, 0.949, 1 },
}

local SCHEMES = {
	dusk = {
		bg = { 0.095, 0.115, 0.178, 0.97 },
		panel = { 0.11, 0.133, 0.203, 0.98 },
		panelAlt = { 0.139, 0.166, 0.249, 1 },
		sidebar = { 0.072, 0.088, 0.14, 1 },
		footer = { 0.08, 0.097, 0.151, 1 },
		sky = { 0.156, 0.196, 0.329, 1 },
		text = { 0.967, 0.974, 0.991, 1 },
		textDim = { 0.765, 0.793, 0.868, 1 },
		textMuted = { 0.606, 0.637, 0.726, 1 },
		ink = { 1, 1, 1, 1 },
		star = { 1, 1, 1, 1 },
		shade = { 0, 0, 0.02, 1 },
		scrim = { 0.02, 0.03, 0.06, 1 },
		onAccent = { 0.04, 0.05, 0.08, 1 },
		shadow = { 0, 0, 0.02, 0.6 },
	},
	night = {
		bg = { 0.039, 0.051, 0.086, 0.97 },
		panel = { 0.051, 0.066, 0.11, 0.98 },
		panelAlt = { 0.075, 0.094, 0.149, 1 },
		sidebar = { 0.027, 0.035, 0.063, 1 },
		footer = { 0.031, 0.04, 0.071, 1 },
		sky = { 0.075, 0.106, 0.2, 1 },
		text = { 0.96, 0.97, 0.99, 1 },
		textDim = { 0.69, 0.72, 0.8, 1 },
		textMuted = { 0.5, 0.54, 0.63, 1 },
		ink = { 1, 1, 1, 1 },
		star = { 1, 1, 1, 1 },
		shade = { 0, 0, 0.02, 1 },
		scrim = { 0.02, 0.03, 0.06, 1 },
		onAccent = { 0.04, 0.05, 0.08, 1 },
		shadow = { 0, 0, 0.02, 0.6 },
	},
	graphite = {
		bg = { 0.131, 0.137, 0.146, 0.97 },
		panel = { 0.15, 0.156, 0.165, 0.98 },
		panelAlt = { 0.182, 0.19, 0.202, 1 },
		sidebar = { 0.104, 0.109, 0.116, 1 },
		footer = { 0.113, 0.118, 0.125, 1 },
		sky = { 0.2, 0.215, 0.239, 1 },
		text = { 0.974, 0.974, 0.974, 1 },
		textDim = { 0.793, 0.801, 0.813, 1 },
		textMuted = { 0.635, 0.646, 0.663, 1 },
		ink = { 1, 1, 1, 1 },
		star = { 1, 1, 1, 1 },
		shade = { 0, 0, 0, 1 },
		scrim = { 0.03, 0.03, 0.035, 1 },
		onAccent = { 0.05, 0.05, 0.06, 1 },
		shadow = { 0, 0, 0, 0.6 },
	},
}
Theme.SCHEMES = SCHEMES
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
		title = hex("F4EFE6"), ink = hex("FFFFFF"), star = hex("FFFFFF", 0), shade = hex("000000"),
		scrim = hex("080604"), onAccent = hex("17130E"), shadow = hex("080604", 0.72),
		accent = hex("FFD100"),
		veil = hex("080604", 0.6), veilWindow = hex("080604", 0.84), menuBg = hex("120E0A", 0.97),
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
		rare = hex("FF8052"), dungeon = hex("A385FF"), discord = hex("5865F2"),
	},
	hearth = {
		bg = hex("1E170D", 0.95), bgBottom = hex("090704", 0.95), panel = hex("000000", 0.92), panelAlt = hex("000000"),
		sidebar = hex("000000", 0.3), footer = hex("000000", 0), sky = hex("2C200C"), skyBottom = hex("150F06"),
		text = hex("FFFFFF"), textDim = hex("CCCCCC"), textMuted = hex("9D9D9D"), textOff = hex("808080"),
		title = hex("FFD100"), ink = hex("FFFFFF"), star = hex("FFFFFF", 0), shade = hex("000000"),
		scrim = hex("000000"), onAccent = hex("17130E"), shadow = hex("000000", 0.7),
		accent = hex("FFD100"),
		veil = hex("000000", 0), veilWindow = hex("000000", 0), menuBg = hex("000000", 0.92),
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
	},
}

local function gamePalette(over)
	local p = {}
	for k, v in pairs(SKIN_PALETTES.hearth) do p[k] = v end
	for k, v in pairs(over) do p[k] = v end
	return p
end
SKIN_PALETTES.forever = gamePalette({
	bg = hex("000000", 0.96), bgBottom = hex("000000", 0.96), sidebar = hex("000000", 0.25),
	textDim = hex("AE9D81"), tabRest = hex("FFD100"), icon = hex("CEB282"), iconHover = hex("F2D199"),
	rowLabel = hex("FFD100"), navRest = hex("FFD100"),
	separator = hex("AE9D81", 0.35), divider = hex("AE9D81", 0.35), accentLine = hex("AE9D81", 0.5),
	border = hex("5C4A30"), windowEdge = hex("5C4A30"), hover = hex("FFD100", 0.1), selected = hex("FFD100", 0.14),
})
SKIN_PALETTES.foreverclassic = gamePalette({
	bg = hex("E3CFA4", 0.98), bgBottom = hex("D6BE8E", 0.98), sidebar = hex("000000", 0),
	panel = hex("FFF4DA", 0.35), panelAlt = hex("D9C49A"), menuBg = hex("EAD8B0", 0.98),
	sky = hex("E3CFA4"), skyBottom = hex("D6BE8E"),
	text = hex("2E1F0F"), textDim = hex("4F3A20"), textMuted = hex("6B5536"), textOff = hex("8A7656"),
	title = hex("5C3A06"), ink = hex("2E1F0F"), accent = hex("7A5000"),
	tabRest = hex("5C3A0A"), icon = hex("5C3F1E"), iconHover = hex("2E1F0F"),
	rowLabel = hex("2E1F0F"), navRest = hex("4A2E0C"), personName = hex("5C3A0A"),
	inputBg = hex("FFF6E0", 0.85), control = hex("FFF6E0", 0.6), toggle = hex("FFF6E0", 0.7), track = hex("5C3A12", 0.25),
	progress = hex("5C3A12", 0.2), chip = hex("5C3A12", 0.12), chipAccent = hex("7A5000", 0.16), padSelect = hex("7A5000", 0.14),
	thumb = hex("6B4A1C"), watermark = hex("5C3A12", 0.04), mover = hex("7A5000", 0.12),
	separator = hex("5C3A12", 0.35), divider = hex("5C3A12", 0.35), accentLine = hex("5C3A12", 0.5), rowLine = hex("5C3A12", 0.1),
	border = hex("5A5A5A"), windowEdge = hex("5A5A5A"), hover = hex("5C3A0A", 0.1), selected = hex("7A5000", 0.18),
	success = hex("1B6B10"), arrive = hex("2E7A22"), todo = hex("8A6200"), warning = hex("B34700"),
	later = hex("B34700"), danger = hex("B34700"), manual = hex("6A2FA0"), skipped = hex("1C6E8A"),
	link = hex("7A3D00"), npc = hex("1F3F7A"), quest = hex("7A4A00"), place = hex("8A3A10"),
})
SKIN_PALETTES.citadel = gamePalette({
	bg = hex("14110E", 0.97), bgBottom = hex("0E0C0A", 0.97), sidebar = hex("000000", 0),
	text = hex("F2EDE4"), textDim = hex("A39A8A"), textMuted = hex("8A8172"),
	tabRest = hex("FFD100"), icon = hex("D1A35C"), iconHover = hex("FABD5C"),
	rowLabel = hex("F2EDE4"), navRest = hex("D9CCB3"), title = hex("FFD100"), buttonText = hex("FFD100"),
	separator = hex("A67D45", 0.45), divider = hex("A67D45", 0.4), accentLine = hex("A67D45", 0.6),
	border = hex("6E5530"), windowEdge = hex("A67D45"), hover = hex("FABD5C", 0.1), selected = hex("FFD100", 0.14),
})
Theme.SKIN_PALETTES = SKIN_PALETTES
Theme.SKIN_ORDER = { "nolvus", "halo", "forever", "foreverclassic", "citadel" }
local HIDDEN_SKINS = { hearth = true }
local GAME_SKINS = { forever = true, foreverclassic = true, citadel = true }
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

---------------------------------------------------------------------------
-- Colour maths (sRGB, OKLab for perceptual lightness)
---------------------------------------------------------------------------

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

local DERIVE = { sidebar = -0.03, footer = -0.02, bg = 0, panel = 0.02, panelAlt = 0.055, sky = 0.09 }

local function deriveGrounds(P, c)
	for name, dL in pairs(DERIVE) do
		local g = shifted(c, dL, name == "sky" and 1.6 or 1)
		g[4] = P[name][4]
		P[name] = g
	end
end

local function legibility(P)
	local worst = math.huge
	for _, gname in ipairs(Theme.GROUNDS) do
		for role, floorRatio in pairs(Theme.LEGIBLE) do
			local q = Theme.Contrast(P[role], P[gname]) / floorRatio
			if q < worst then worst = q end
		end
		if gname ~= "sky" then
			for role in pairs(SHARED) do
				local q = Theme.Contrast(P[role], P[gname]) / 4.5
				if q < worst then worst = q end
			end
		end
	end
	return worst
end
Theme.Legibility = legibility

local function keepLegible(P)
	if legibility(P) >= 1 then return P end
	local base = {}
	for _, gname in ipairs(Theme.GROUNDS) do base[gname] = P[gname] end
	local lo, hi = -1, 0
	for _ = 1, 14 do
		local mid = (lo + hi) / 2
		for _, gname in ipairs(Theme.GROUNDS) do P[gname] = shifted(base[gname], mid) end
		if legibility(P) >= 1 then lo = mid else hi = mid end
	end
	for _, gname in ipairs(Theme.GROUNDS) do P[gname] = shifted(base[gname], lo) end
	return P
end

local S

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
	local out = {
		{ value = "dusk", text = ns.L["Dusk"] },
		{ value = "night", text = ns.L["Night"] },
		{ value = "graphite", text = ns.L["Graphite"] },
	}
	if S then out[#out + 1] = { value = "ellesmere", text = "EllesmereUI" } end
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

local P

function Theme.SkinKey()
	-- one look: the game's own kit (rock, bronze, Friz Quadrata); every older skin is gone
	return "citadel"
end

local GONE_SKINS = { hearth = true, blizzard = true, classic = true }
ns.OnLogin(function()
	if get("ui.skin") ~= nil and get("ui.skin") ~= "citadel" then ns.Set("ui.skin", "citadel") end
end)

function Theme.GameSkin(key)
	return GAME_SKINS[key or Theme.SkinKey()] or false
end

function Theme.SkinChoices()
	return { { value = "citadel", text = ns.L["Nolvus Personal"] } }
end

local HOUSE_EXTRA = {
	textOff = "textMuted", title = "text", link = "npc", todo = "accent", later = "warning", arrive = "success",
	manual = "item", skipped = "spell", separator = "divider", rowLine = "divider", veil = "bg", veilWindow = "bg",
	menuBg = "panel", control = "panelAlt", icon = "textDim", iconHover = "text", buttonText = "text",
	personName = "npc", tabRest = "textDim", rowLabel = "text", navRest = "textDim",
}

local function resolveSkin(skin)
	local out = {}
	for name, c in pairs(SHARED) do out[name] = copy(c) end
	for name, c in pairs(ART) do out[name] = copy(c) end
	for name, c in pairs(BRAND) do out[name] = copy(c) end
	for name, c in pairs(SKIN_PALETTES[skin]) do out[name] = copy(c) end
	-- the Theme setting (Nolvo Dusk / Night / Graphite, or your custom colours) colours the guide
	-- window's grounds and text; the frame art, the gold and the accents stay the game kit's
	if NG.Color and NG.db and NG:Get("theme") ~= "savanna" then
		local function col(role)
			local c = NG:Color(role)
			if type(c) == "table" and type(c[1]) == "number" then return { c[1], c[2], c[3], c[4] or 1 } end
		end
		local bgc, list, hi, text = col("background"), col("list"), col("highlight"), col("text")
		if bgc then
			out.bg = bgc
			out.bgBottom = { bgc[1] * 0.75, bgc[2] * 0.75, bgc[3] * 0.75, bgc[4] }
			out.sky = copy(bgc)
			out.skyBottom = copy(out.bgBottom)
		end
		if list then out.panel = list; out.menuBg = copy(list) end
		if hi then out.panelAlt = hi end
		if text then out.text = text; out.rowLabel = copy(text) end
	end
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
	out.scheme, out.skin = skin, skin
	local edge = get("ui.borderColor")
	if isColor(edge) then
		out.windowBorder = { edge[1], edge[2], edge[3], 1 }
	elseif get("ui.borderAccent") then
		out.windowBorder = { r, g, b, 0.8 }
	else
		out.windowBorder = copy(out.windowEdge or out.border)
	end
	local far, near = get("nav.arrowColor"), get("nav.arrowNearColor")
	out.arrow = isColor(far) and { far[1], far[2], far[3], 1 } or copy(out.accent)
	out.arrowNear = isColor(near) and { near[1], near[2], near[3], 1 } or copy(out.arrive)
	out.arrowText = copy(out.arrow)
	out.arrowNearText = copy(out.arrowNear)
	return out
end

local function resolve()
	local skin = Theme.SkinKey()
	if skin ~= "nolvus" then return resolveSkin(skin) end
	local key = Theme.SchemeKey()
	local src = SCHEMES[key == "ellesmere" and "graphite" or key]
	local out = {}
	for name, c in pairs(SHARED) do out[name] = copy(c) end
	for name, c in pairs(ART) do out[name] = copy(c) end
	for name, c in pairs(BRAND) do out[name] = copy(c) end
	for name, c in pairs(src) do out[name] = copy(c) end
	if key == "ellesmere" then
		local panel = euiPanel()
		if panel then
			deriveGrounds(out, panel)
			out.bg[4] = panel[4]
		end
	end
	local custom = get("ui.bgColor")
	if isColor(custom) then deriveGrounds(out, custom) end
	local bright = get("ui.brightness")
	if type(bright) == "number" and bright ~= 0 then
		for _, gname in ipairs(Theme.GROUNDS) do out[gname] = shifted(out[gname], bright * 0.2) end
	end
	keepLegible(out)
	local r, g, b
	local own = get("ui.accent")
	if isColor(own) then
		r, g, b = own[1], own[2], own[3]
	elseif Theme.FollowsClassAccent() then
		r, g, b = legibleOn(out, classColor())
	elseif Theme.FollowsEllesmereAccent() then
		r, g, b = euiAccent()
	end
	if not r then r, g, b = DEFAULT_ACCENT[1], DEFAULT_ACCENT[2], DEFAULT_ACCENT[3] end
	out.accent = { r, g, b, 1 }
	if Theme.Contrast(out.text, out.accent) > Theme.Contrast(out.onAccent, out.accent) then out.onAccent = copy(out.text) end
	out.scheme = key
	local own = SCHEME_WASH[key]
	for name, a in pairs(WASH) do
		if not out[name] then out[name] = { out.ink[1], out.ink[2], out.ink[3], (own and own[name]) or a } end
	end
	local edge = get("ui.borderColor")
	if isColor(edge) then
		out.windowBorder = { edge[1], edge[2], edge[3], 1 }
	elseif get("ui.borderAccent") then
		out.windowBorder = { r, g, b, 0.8 }
	else
		out.windowBorder = copy(out.border)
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
	out.accentLine = { r, g, b, 0.35 }
	out.padSelect = { r, g, b, 0.12 }
	out.chipAccent = { r, g, b, 0.16 }
	out.inputBg = { out.shade[1], out.shade[2], out.shade[3], 0.35 }
	out.skin = "nolvus"
	return out
end

function Theme.Palette()
	if not P then P = resolve() end
	return P
end

-- FontString:SetTextColor needs three numbers; a table, a ColorMixin or a missing value must never error.
function Theme.ApplyTextColor(fs, r, g, b, a)
	if type(fs) ~= "table" or not fs.SetTextColor then return end
	if type(r) == "table" then
		if type(r.GetRGB) == "function" then
			r, g, b = r:GetRGB()
		elseif type(r.r) == "number" then
			a = a or r.a
			r, g, b = r.r, r.g, r.b
		elseif type(r[1]) == "number" then
			a = a or r[4]
			r, g, b = r[1], r[2], r[3]
		else
			r, g, b = nil, nil, nil
		end
	end
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then r, g, b = 1, 0.82, 0 end
	fs:SetTextColor(r, g, b, type(a) == "number" and a or 1)
end

function Theme.Accent()
	local c = Theme.Palette().accent
	return c[1], c[2], c[3]
end

-- The guide window's stone (the game kit's rock) takes the Theme setting's colour: Nolvo Dusk a blue
-- stone, Night a near-black one, Graphite a grey one, custom colours their window background.
-- The rock texture is multiplied by this, so the background colour is brightened to show on it.
function Theme.StoneTint()
	-- (Savanna draws its own frames: the stone keeps the game kit's colour under it)
	if NG.db and NG:Get("theme") == "savanna" then return 0.55, 0.5, 0.45 end
	local c = NG.Color and NG.db and NG:Color("background")
	if type(c) ~= "table" or type(c[1]) ~= "number" then return 0.55, 0.5, 0.45 end
	local function lift(v) return math.min(1, v * 3.1) end
	return lift(c[1]), lift(c[2]), lift(c[3])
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
	return liftTo(lightestOf(pal), pal.text, { r, g, b })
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

function Theme.WindowBorder()
	if get("ui.border") == false then return false, 0 end
	local n = get("ui.borderSize")
	if type(n) ~= "number" then n = 1 end
	return true, math.max(1, math.min(4, floor(n + 0.5)))
end

function Theme.ShowsBand()
	return get("ui.band") ~= false
end

function Theme.GroundAlpha()
	local a = get("ui.bgOpacity")
	if type(a) ~= "number" then a = 1 end
	return a
end

---------------------------------------------------------------------------
-- Media
---------------------------------------------------------------------------

function Theme.Media(name)
	if name == "icon-skull" then return "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" end
	return MEDIA .. "UI\\" .. name
end

local GAME_ICON = { bug = "flag", ["icon-goto"] = "house" }
local SKIN_ICON = { halo = GAME_ICON, forever = GAME_ICON, foreverclassic = GAME_ICON, citadel = GAME_ICON }

function Theme.Icon(name)
	local own = SKIN_ICON[Theme.SkinKey()]
	return own and own[name] or name
end

Theme.BAND_W, Theme.BAND_H = 2048, 128
function Theme.BandCoords(w, h, yOffset)
	local x1 = w / Theme.BAND_W
	if x1 > 1 then x1 = 1 end
	local y0 = (yOffset or 0) / Theme.BAND_H
	local y1 = y0 + h / Theme.BAND_H
	if y1 > 1 then y1 = 1 end
	return 0, x1, y0, y1
end

local bands = setmetatable({}, { __mode = "k" })

local function factionKey()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f == "Alliance" or f == "Horde" then return f:lower() end
	return nil
end

local function bannerPath(name)
	return MEDIA .. "Banners\\" .. name
end

function Theme.Banner(name)
	return bannerPath(name)
end

local function cropBand(sky)
	if not sky.psSetTexCoord then return end
	if not sky.psFaction then return end
	local w, h = sky:GetSize()
	if not w or w <= 0 or not h or h <= 0 then return end
	local x1 = w / Theme.BAND_W
	if x1 > 1 then x1 = 1 end
	local y1 = h / Theme.BAND_H
	if y1 > 1 then y1 = 1 end
	sky.psSetTexCoord(sky, 0, x1, 0, y1)
end

local function paintBand(sky)
	if sky.psStars then
		sky.psStars:SetTexture(nil)
		sky.psStars:Hide()
		sky.psStars:SetAlpha(0)
	end
	local on = (not sky.psOff) and (sky.psArt or Theme.ShowsBand())
	local fac = on and factionKey() or nil
	sky.psFaction = fac
	if fac then
		sky:SetTexture(bannerPath(fac .. "-band"))
		sky:SetVertexColor(1, 1, 1, 1)
		cropBand(sky)
	else
		if sky.SetColorTexture then
			sky:SetColorTexture(0, 0, 0, on and 0.55 or 0)
		else
			sky:SetVertexColor(0, 0, 0, on and 0.55 or 0)
		end
	end
	if sky.psEmblem then
		local em, sh, opt = sky.psEmblem, sky.psEmblemShadow, sky.psEmblemOpt
		if fac and opt ~= false then
			em:SetTexture(bannerPath(fac .. "-emblem"))
			sh:SetTexture(bannerPath(fac .. "-emblem-shadow"))
			local a = type(opt) == "table" and opt.alpha or 0.9
			if type(opt) == "table" and opt.fade and em.SetGradient and CreateColor then
				em:SetAlpha(1)
				sh:SetAlpha(1)
				em:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, a))
				sh:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, a))
			else
				em:SetVertexColor(1, 1, 1, 1)
				sh:SetVertexColor(1, 1, 1, 1)
				em:SetAlpha(a)
				sh:SetAlpha(a)
			end
			em:Show()
			sh:Show()
		else
			em:SetTexture(nil)
			em:SetAlpha(0)
			em:Hide()
			sh:SetTexture(nil)
			sh:SetAlpha(0)
			sh:Hide()
		end
	end
	if sky.psShade then
		if on and sky.psShade.SetGradient and CreateColor then
			sky.psShade:SetColorTexture(1, 1, 1, 1)
			sky.psShade:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.58), CreateColor(0, 0, 0, 0.28))
			sky.psShade:Show()
		else
			sky.psShade:SetColorTexture(0, 0, 0, 0)
			if not on then sky.psShade:Hide() end
		end
	end
end

local EMBLEM_PAD = 12 / 128
local function placeEmblem(sky)
	local opt = type(sky.psEmblemOpt) == "table" and sky.psEmblemOpt or nil
	local size = opt and opt.size or 108
	local right = opt and opt.right or 56
	local x = -(right - floor(size * EMBLEM_PAD + 0.5))
	for _, t in ipairs({ sky.psEmblem, sky.psEmblemShadow }) do
		t:ClearAllPoints()
		t:SetSize(size, size)
		t:SetPoint("RIGHT", sky, "RIGHT", x, 0)
	end
end

function Theme.BandEmblem(sky, opt)
	if not (sky and sky.psEmblem) then return end
	sky.psEmblemOpt = opt
	placeEmblem(sky)
	paintBand(sky)
end

function Theme.Band(parent, layer, sub, art)
	sub = sub or -5
	layer = layer or "BACKGROUND"
	local sky = parent:CreateTexture(nil, layer, nil, sub)
	local shade = parent:CreateTexture(nil, layer, nil, math.min(7, sub + 1))
	shade:SetColorTexture(1, 1, 1, 1)
	shade:SetAllPoints(sky)
	local eshadow = parent:CreateTexture(nil, layer, nil, math.min(7, sub + 2))
	local emblem = parent:CreateTexture(nil, layer, nil, math.min(7, sub + 3))
	sky.psShade, sky.psEmblem, sky.psEmblemShadow = shade, emblem, eshadow
	placeEmblem(sky)
	sky.psArt = art and true or nil
	sky.psSetTexCoord = sky.SetTexCoord
	sky.SetTexCoord = function(self, ...)
		if self.psFaction then cropBand(self) else sky.psSetTexCoord(self, ...) end
	end
	for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAlpha" }) do
		local own = sky[method]
		sky[method] = function(self, ...)
			own(self, ...)
			shade[method](shade, ...)
			emblem[method](emblem, ...)
			eshadow[method](eshadow, ...)
		end
	end
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetAllPoints(sky)
	holder:SetScript("OnSizeChanged", function() cropBand(sky) end)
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
VERB_ICON.wait = MEDIA .. "UI\\hourglass"

function Theme.VerbIcon(t)
	return VERB_ICON[t] or VERB_ICON.note
end

---------------------------------------------------------------------------
-- Fonts
---------------------------------------------------------------------------

local FACES = {
	regular = MEDIA .. "Fonts\\Inter-Regular.ttf",
	medium = MEDIA .. "Fonts\\Inter-Medium.ttf",
	semibold = MEDIA .. "Fonts\\Inter-SemiBold.ttf",
}

local ROLES = {
	hero = { "semibold", 26 },
	display = { "semibold", 18 },
	title = { "semibold", 15 },
	heading = { "semibold", 13 },
	body = { "medium", 13 },
	label = { "medium", 12 },
	note = { "regular", 12 },
	small = { "medium", 11 },
	number = { "semibold", 12 },
	caption = { "semibold", 11 },
	goal = { "medium", 14 },
	name = { "semibold", 15 },
	mono = { "medium", 12 },
	svHead = { "semibold", 12 }, -- the second theme's (Savanna) header title
	svTiny = { "medium", 9 },    -- its step and level lines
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
local FAMILIES = { opensans = OPEN_SANS, inter = FACES, fira = FIRA }

local SKIN_FONT = { nolvus = "game", halo = "fira", forever = "game", foreverclassic = "game", citadel = "game" }

local SKIN_ROLES = {
	halo = { hero = { "semibold", 24 } },
	hearth = { hero = { "semibold", 24 } },
}

local METRICS = {
	halo = {
		row = 34, menuRow = 26, menuPad = 6, menuWidth = 260, servicesWidth = 290,
		buttonH = 28, buttonPad = 14, dropdownW = 166, dropdownH = 26, chevron = 10, chevronInset = 8,
		sliderW = 112, valueW = 56, checkbox = 16,
		shellW = 930, shellH = 690, shellSidebar = 200, shellTabs = 32, shellPad = 28, shellFooter = 56,
		pickerW = 1100, pickerH = 760, pickerDetail = 380, pickerSidebar = 230,
		guidePad = 12, guideIconGap = 9, guideTabs = 28, guideNav = 32, guideNavBtn = 22, guideNavIcon = 12,
		guideIconBtnW = 24, guideIconBtnH = 22, guideIcon = 13, guideRow = 22, guideCheck = 16,
		guideProgress = 3, guideGrip = 8, guideFoot = 17, guideUpRow = 20, guideUpToggle = 26, guideNavGap = 2,
	},
	hearth = {
		row = 28, menuRow = 22, menuPad = 6, menuWidth = 260, servicesWidth = 290,
		buttonH = 22, buttonPad = 14, dropdownW = 170, dropdownH = 24, chevron = 10, chevronInset = 6,
		sliderW = 120, valueW = 56, checkbox = 18,
		shellW = 1000, shellH = 690, shellSidebar = 230, shellTabs = 32, shellPad = 28, shellFooter = 56,
		pickerW = 1170, pickerH = 760, pickerDetail = 380, pickerSidebar = 230,
		guidePad = 12, guideIconGap = 9, guideTabs = 30, guideNav = 36, guideNavBtn = 20, guideNavIcon = 12,
		guideIconBtnW = 20, guideIconBtnH = 20, guideIcon = 11, guideRow = 22, guideCheck = 15,
		guideProgress = 14, guideGrip = 8, guideFoot = 28, guideUpRow = 20, guideUpToggle = 26, guideNavGap = 8,
	},
}
for _, k in ipairs({ "forever", "foreverclassic", "citadel" }) do
	METRICS[k] = METRICS.hearth
	SKIN_ROLES[k] = SKIN_ROLES.hearth
end
-- the game's own window type sizes (Friz Quadrata): 22 for the window's name, 17 for page titles
-- Window fonts: 22 window/page title (GameFontNormalHuge), 17 section titles (GameFontNormalLarge),
-- 13 rows and buttons (GameFontHighlight / its button font), 12 notes, 11 small grey text
SKIN_ROLES.citadel = { hero = { "semibold", 22 }, display = { "semibold", 17 }, label = { "medium", 13 } }
METRICS.forever = setmetatable({ guidePad = 18, guideLitInset = 10, guideRowPad = 4, guideCheckIn = 10, guideCheckMiddle = true }, { __index = METRICS.hearth })
METRICS.foreverclassic = setmetatable({}, { __index = METRICS.forever })
-- the game-kit windows take their size from the style sheet: its size, its 200 px list and
-- the page 10 px in from its box (INNER) on every page
METRICS.citadel = setmetatable({ shellW = FS.WIDTH, shellH = FS.HEIGHT, shellSidebar = FS.LEFT_W, row = FS.ROW_H,
	shellPad = FS.INNER, shellTabs = FS.TAB_ROW_H,
	pickerW = FS.WIDTH, pickerH = FS.HEIGHT, pickerSidebar = FS.LEFT_W }, { __index = METRICS.forever })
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

function Theme.FontKey()
	return SKIN_FONT[Theme.SkinKey()]
end

-- The Font setting (Look and Feel > Font) is the one font pick: it sets every window's text.
-- Nil for Game default (the skin's own font) or a face this client cannot draw.
local function pickedFace(spec, locale)
	if not (NG.db and NG.fonts) then return nil end
	local id = NG:Get("font")
	if id == nil or id == "default" then return nil end
	local path
	for _, f in ipairs(NG.fonts) do
		if f.id == id then path = f.path end
	end
	if not path or (NG.FontDead and NG.FontDead(path)) then return nil end
	-- these faces have no Cyrillic: the game's Cyrillic font, or the Cyrillic sans for Open Sans
	if locale == "ruRU" then
		if id == "opensans" or id == "opensansb" then return FAMILIES.fira[spec[1]] or FAMILIES.fira.regular end
		return "Fonts\\FRIZQT___CYR.TTF"
	end
	if id == "opensans" and spec[1] == "semibold" and not (NG.FontDead and NG.FontDead(OPEN_SANS.semibold)) then
		path = OPEN_SANS.semibold
	end
	return path
end

-- The Font setting (Settings: Look and Feel) also sets the guide window's text when a face is
-- picked there: that face for every role (Open Sans: its bold for the bold roles). Nil for the
-- game default, a face this client cannot draw, or another window's text.
local function inGuide(fs)
	local GF = ns.UI and ns.UI.GuideFrame
	local host = GF and GF.frame
	if not host then return false end
	local p, n = fs, 0
	while p and n < 40 do
		if p == host or (GF.top and p == GF.top) then return true end
		p = p.GetParent and p:GetParent() or nil
		n = n + 1
	end
	return false
end
local function guideFace(fs, role)
	if not (NG.db and NG.fonts and inGuide(fs)) then return nil end
	local id = NG:Get("font")
	if id == nil or id == "default" then return nil end
	local locale = GetLocale and GetLocale()
	if CJK[locale] then return nil end
	local path
	for _, f in ipairs(NG.fonts) do
		if f.id == id then path = f.path end
	end
	if not path then return nil end
	if id == "opensans" then
		local own = SKIN_ROLES[Theme.SkinKey()]
		local spec = (own and own[role]) or ROLES[role] or ROLES.body
		local bold = OPEN_SANS.semibold
		if spec[1] == "semibold" and not (NG.FontDead and NG.FontDead(bold)) then path = bold end
	end
	return path
end

-- inside the main window: the guide menu or the settings shell (both W.Shell frames)
function Theme.InMainWindow(fs)
	local o, depth = fs.GetParent and fs:GetParent(), 0
	while o and depth < 30 do
		if rawget(o, "psDarkTips") then return true end
		o = o.GetParent and o:GetParent()
		depth = depth + 1
	end
	return false
end

function Theme.TextScale()
	local v = tonumber(get("ui.textSize")) or 1
	return math.max(0.8, math.min(1.4, v))
end

function Theme.FontSpec(role, scale)
	local own = SKIN_ROLES[Theme.SkinKey()]
	local spec = (own and own[role]) or ROLES[role] or ROLES.body
	local size = math.floor(spec[2] * (scale or Theme.TextScale()) * 2 + 0.5) / 2
	if Theme.FollowsEllesmereFont() and S.GetFont then
		local ok, path, flag = pcall(S.GetFont)
		if ok and type(path) == "string" then return path, size, flag or "" end
	end
	local locale = GetLocale and GetLocale()
	if not CJK[locale] then
		local picked = pickedFace(spec, locale)
		if picked then return picked, size, "" end
	end
	local face = Theme.FontKey()
	if face == "game" and locale == "ruRU" then return "Fonts\\FRIZQT___CYR.TTF", size, "" end
	if face == "opensans" and locale == "ruRU" then face = "fira" end
	if face == "game" or CJK[locale] then
		return gameFont(), size, ""
	end
	return FAMILIES[face][spec[1]], size, ""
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

function Theme.SetFace(fs, path, size, flags)
	local current, height, outline = fs:GetFont()
	if current == path and height == size and (outline or "") == flags then return end
	local fallback = gameFont()
	if path ~= fallback then
		local ok, loaded = pcall(fs.SetFont, fs, path, size, flags)
		if ok and loaded then return end
	end
	fs:SetFont(fallback, size, flags)
end

local fonted = setmetatable({}, { __mode = "k" })
local outlined = setmetatable({}, { __mode = "k" })
local flat = setmetatable({}, { __mode = "k" })
local scripted = setmetatable({}, { __mode = "k" })

local HARD = { 1, -1, 1 }
local SKIN_SHADOW = { halo = { 0, -1, 0.9 }, forever = HARD, foreverclassic = { 0, 0, 0 }, citadel = HARD }

local function paintShadow(fs)
	if not fs.SetShadowOffset then return end
	local r, g, b = Theme.Color("shade")
	local own = SKIN_SHADOW[Theme.SkinKey()]
	if own then
		fs:SetShadowOffset(own[1], own[2])
		fs:SetShadowColor(0, 0, 0, flat[fs] and 0 or own[3])
		return
	end
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(r, g, b, flat[fs] and 0 or (outlined[fs] and 1 or 0.6))
end

local function textAgain(fs)
	local text = fs.GetText and fs:GetText()
	if text and text ~= "" then
		fs:SetText(text .. " ")
		fs:SetText(text)
	end
end

local retextQueued = false

-- Type scale (22 / 17 / 13 / 12 / 11) inside the settings-style windows on the game-kit skin:
-- the in-between house sizes take the sheet's nearest step; the guide window keeps its own
local FLARE_ROLE = { title = "display", name = "display", goal = "body" }
local function paintFont(fs, role)
	local W = ns.Widgets
	local shell = W and W.InFlareShell and W.InFlareShell(fs)
	if shell and FLARE_ROLE[role] then role = FLARE_ROLE[role] end
	-- the tracker's text follows Tracker Font Size (11 is normal); Window text size is the main
	-- window's only (its two shells: the guide menu and settings); every other window stays at 100%
	local k
	if not shell and NG.db and inGuide(fs) then
		local n = Theme.guideFontPreview or tonumber(NG:Get("trackerFontSize")) or 11
		k = math.max(0.7, math.min(1.9, n / 11))
	elseif not (shell or Theme.InMainWindow(fs)) then
		k = 1
	end
	local path, size, flags = Theme.FontSpec(role, k)
	-- the main and settings windows read one point larger than the sheet's scale (asked for twice)
	if shell and type(size) == "number" then size = size + FS.FONT_BUMP end
	if not shell then path = guideFace(fs, role) or path end
	local text = fs.GetText and fs:GetText()
	local script = Theme.ScriptFont(text)
	scripted[fs] = script or false
	if script then path = script end
	if outlined[fs] then flags = "OUTLINE" end
	if flat[fs] and flags then flags = flags:gsub("THICKOUTLINE", ""):gsub("OUTLINE", ""):gsub("^,+", ""):gsub(",+$", ""):gsub(",,+", ",") end
	Theme.SetFace(fs, path, size, flags)
	paintShadow(fs)
	textAgain(fs)
end

local function retext(fs)
	local role = fonted[fs]
	if role and (Theme.ScriptFont(fs:GetText()) or false) ~= scripted[fs] then paintFont(fs, role) end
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
	outlined[fs] = on and true or nil
	if fonted[fs] then paintFont(fs, fonted[fs]) end
end

function Theme.SetShadow(fs, on)
	local was = flat[fs]
	flat[fs] = (not on) or nil
	if fonted[fs] and was ~= flat[fs] then paintFont(fs, fonted[fs]) else paintShadow(fs) end
end

---------------------------------------------------------------------------
-- Pixel-exact lines
---------------------------------------------------------------------------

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
	local w, o = px * n, px * (n - 1)
	local top, bottom, left, right = e[1], e[2], e[3], e[4]
	top:ClearAllPoints(); top:SetPoint("TOPLEFT", frame, "TOPLEFT", -o, o); top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", o, o); top:SetHeight(w)
	bottom:ClearAllPoints(); bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -o, -o); bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", o, -o); bottom:SetHeight(w)
	left:ClearAllPoints(); left:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT", 0, 0); left:SetWidth(w)
	right:ClearAllPoints(); right:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0); right:SetWidth(w)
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

local SHADOW_OUT = 16
local SHADOW_DROP = 4
local SLICE = 20 / 64
local function shadowFor(frame)
	local s = frame.psShadow
	if s then return s end
	s = CreateFrame("Frame", nil, frame)
	s:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
	s:SetPoint("TOPLEFT", frame, "TOPLEFT", -SHADOW_OUT, SHADOW_OUT - SHADOW_DROP)
	s:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", SHADOW_OUT, -SHADOW_OUT - SHADOW_DROP)
	local tex = Theme.Media("shadow")
	local parts = {}
	local spec = {
		{ "TOPLEFT", 0, 0, SLICE, SLICE },
		{ "TOPRIGHT", 1 - SLICE, 0, 1, SLICE },
		{ "BOTTOMLEFT", 0, 1 - SLICE, SLICE, 1 },
		{ "BOTTOMRIGHT", 1 - SLICE, 1 - SLICE, 1, 1 },
	}
	local C = SHADOW_OUT + 6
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
	edge({ "TOPLEFT", parts[1], "TOPRIGHT" }, { "BOTTOMRIGHT", parts[2], "BOTTOMLEFT" }, SLICE, 1 - SLICE, 0, SLICE)
	edge({ "TOPLEFT", parts[3], "TOPRIGHT" }, { "BOTTOMRIGHT", parts[4], "BOTTOMLEFT" }, SLICE, 1 - SLICE, 1 - SLICE, 1)
	edge({ "TOPLEFT", parts[1], "BOTTOMLEFT" }, { "BOTTOMRIGHT", parts[3], "TOPRIGHT" }, 0, SLICE, SLICE, 1 - SLICE)
	edge({ "TOPLEFT", parts[2], "BOTTOMLEFT" }, { "BOTTOMRIGHT", parts[4], "TOPRIGHT" }, 1 - SLICE, 1, SLICE, 1 - SLICE)
	s.parts = parts
	frame.psShadow = s
	return s
end

---------------------------------------------------------------------------
-- Skins (always the house style; see the header comment)
---------------------------------------------------------------------------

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

local HOUSE_PAINT = {
	window = function(f)
		if f.psBare then return bare(f) end
		local r, g, b = Theme.Color("bg")
		local alpha = f.psBgAlpha or Theme.GroundAlpha()
		fill(f):SetVertexColor(r, g, b, alpha)
		local shown, size = Theme.WindowBorder()
		if shown then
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
		for i = 1, #s.parts do s.parts[i]:SetVertexColor(sr, sg, sb, sa * math.min(1, alpha + 0.1)) end
		s:Show()
	end,
	panel = function(f)
		if f.psBare then return bare(f) end
		fill(f):SetVertexColor(Theme.Color("panel"))
		Theme.Border(f, Theme.Color("border"))
	end,
	sidebar = function(f)
		fill(f):SetVertexColor(Theme.Color("sidebar"))
	end,
	inset = function(f)
		local r, g, b = Theme.Color("shade")
		fill(f):SetVertexColor(r, g, b, 0.25)
		hideBorder(f)
	end,
	button = function(f)
		fill(f):SetVertexColor(Theme.Color("panelAlt"))
		Theme.Border(f, Theme.Color("border"))
		hoverWash(f)
	end,
	dropdown = function(f)
		fill(f):SetVertexColor(Theme.Color("panelAlt"))
		Theme.Border(f, Theme.Color("border"))
		hoverWash(f)
	end,
	tile = function(f)
		fill(f):SetVertexColor(Theme.Color("panelAlt"))
		Theme.Border(f, Theme.Color("border"))
		hoverWash(f)
	end,
	editbox = function(f)
		local r, g, b = Theme.Color("shade")
		fill(f):SetVertexColor(r, g, b, 0.35)
		if f.psFocused then
			local r, g, b = Theme.Accent()
			Theme.Border(f, r, g, b, 0.8)
		else
			Theme.Border(f, Theme.Color("border"))
		end
	end,
	checkbox = function(f)
		local d = f.psSkin
		if not d.box then
			d.box = CreateFrame("Frame", nil, f)
			d.box:SetPoint("CENTER", f, "CENTER", 0, 0)
			d.box:SetSize(14, 14)
			d.box.psSkin = {}
			if f.SetCheckedTexture then
				local check = f:CreateTexture(nil, "OVERLAY")
				check:SetTexture(Theme.Media("check"))
				check:SetSize(12, 12)
				check:SetPoint("CENTER", f, "CENTER", 0, 0)
				f:SetCheckedTexture(check)
				d.check = check
			end
		end
		local r, g, b = Theme.Color("shade")
		fill(d.box):SetVertexColor(r, g, b, 0.35)
		Theme.Border(d.box, Theme.Wash("box"))
		if d.check then d.check:SetVertexColor(Theme.Accent()) end
		d.box:Show()
		hoverWash(f)
	end,
	tab = function(f)
		local d = f.psSkin
		if not d.bar then
			d.bar = f:CreateTexture(nil, "OVERLAY")
			d.bar:SetTexture(Theme.Media("white"))
			d.bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
			d.bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		end
		d.bar:SetHeight(2)
		d.bar:SetVertexColor(Theme.Accent())
		d.bar:SetShown(f.psSelected and true or false)
		hoverWash(f)
		local label = rawget(f, "Label")
		if f.psKitLabel and label then
			label:ClearAllPoints()
			label:SetPoint("CENTER", f, "CENTER", 0, 0)
			f.psKitLabel = nil
		end
	end,
	close = function(f)
		glyph(f, "close", 14):SetVertexColor(Theme.Color("textDim"))
		hoverWash(f):SetVertexColor(Theme.Wash("hover"))
	end,
	scrollbar = function(f)
		-- every skin: the game's own scrollbar (MinimalScrollBar's track, thumb and arrows: GameSkins)
		if Theme.GameScrollbar then return Theme.GameScrollbar(f) end
		local thumb = f.thumb or f.psThumb
		if f.psInset then
			f.psInset = nil
			f:SetWidth(6)
			if thumb and thumb.SetTexture then
				thumb:SetTexture(Theme.Media("white"))
				thumb:SetTexCoord(0, 1, 0, 1)
				thumb:SetWidth(2)
			end
		end
		if thumb and thumb.SetVertexColor then thumb:SetVertexColor(Theme.Wash("thumb")) end
	end,
}

local VEIL_OUT = 24
local VEIL_SLICE = 24 / 64
local function veilFor(frame)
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

local function showVeil(frame, token, alpha)
	local v = veilFor(frame)
	local r, g, b, a = Theme.Color(token)
	a = alpha or a
	for i = 1, #v.parts do v.parts[i]:SetVertexColor(r, g, b, a) end
	v:Show()
	return v
end

local function gradientFill(frame, top, bottom, layer, sub)
	local t = fill(frame, layer, sub)
	t:SetVertexColor(1, 1, 1, 1)
	if t.SetGradient and CreateColor then
		t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4] or 1), CreateColor(top[1], top[2], top[3], top[4] or 1))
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

local function clearSkin(f)
	local d = f.psSkin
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
			showVeil(f, token, veilAlpha(f, token))
			local shown, size = Theme.WindowBorder()
			if shown and (isColor(get("ui.borderColor")) or get("ui.borderAccent") or size > 1) then
				local br, bg, bb, ba = Theme.Color("windowBorder")
				Theme.Border(f, br, bg, bb, ba, nil, size)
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

local function paint(frame, kind)
	frame.psSkin = frame.psSkin or {}
	local skin = Theme.SkinKey()
	if frame.psSkin.skin ~= skin then
		if frame.psSkin.skin then clearSkin(frame) end
		frame.psSkin.skin = skin
	end
	local painters = SKIN_PAINT[skin]
	local fn = (painters and painters[kind]) or HOUSE_PAINT[kind] or HOUSE_PAINT.panel
	fn(frame)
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

---------------------------------------------------------------------------
-- Change notification
---------------------------------------------------------------------------

local handlers = {}

function Theme.OnChanged(fn)
	if type(fn) == "function" then handlers[#handlers + 1] = fn end
end

-- Tracker Font Size while its slider is dragged: only the tracker's text is repainted, live; the
-- setting is written (and the tracker laid out again) on release
function Theme.PreviewGuideFont(n)
	Theme.guideFontPreview = n
	if not n then return end
	for fs, role in pairs(fonted) do
		if inGuide(fs) then paintFont(fs, role) end
	end
end

function Theme.Refresh()
	P = nil
	for sky in pairs(bands) do paintBand(sky) end
	for frame, kind in pairs(skinned) do paint(frame, kind) end
	for fs, role in pairs(fonted) do paintFont(fs, role) end
	if Theme.FollowsEllesmereFont() and C_Timer and C_Timer.After and not retextQueued then
		retextQueued = true
		ns.After(0, function()
			retextQueued = false
			for fs in pairs(fonted) do textAgain(fs) end
		end)
	end
	for i = 1, #handlers do
		local ok, err = pcall(handlers[i])
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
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
	["ui.accent"] = true, ["ui.theme"] = true, ["ui.font"] = true, ["ui.textSize"] = true, ["ui.skin"] = true, ["ui.scheme"] = true, ["ui.bgColor"] = true, ["ui.bgOpacity"] = true,
	["ui.brightness"] = true, ["ui.matchAccent"] = true, ["ui.classAccent"] = true, ["ui.matchFont"] = true,
	["ui.border"] = true, ["ui.borderColor"] = true, ["ui.borderAccent"] = true, ["ui.borderSize"] = true,
	["ui.band"] = true, ["ui.shadow"] = true, ["nav.arrowColor"] = true, ["nav.arrowNearColor"] = true, ["nav.mapIcons"] = true,
	["ui"] = true, ["nav"] = true, [""] = true,
	-- the Theme setting and the custom colours (Settings: Look and Feel)
	["theme"] = true, ["customColors"] = true, ["colorBackground"] = true, ["colorList"] = true,
	["colorHighlight"] = true, ["colorText"] = true,
}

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

if ns.On then
	ns.On("SETTING_CHANGED", function(path, value)
		local rivals = RIVALS[path]
		if rivals and (COLOURS[path] and isColor(value) or not COLOURS[path] and value) then
			local changed = false
			for _, rival in ipairs(rivals) do changed = sourceOff(rival) or changed end
			if changed then return end
		end
		if LOOKS[path] then Theme.Refresh() end
	end)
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
if ns.OnLogin then ns.OnLogin(function() if get("ui.classAccent") then Theme.Refresh() end end) end

local function onSkin(primitives)
	S = primitives
	if S.OnLooksChanged then
		pcall(S.OnLooksChanged, function() Theme.Refresh() end)
	end
	Theme.Refresh()
end

if EllesmereUI and EllesmereUI.RegisterSkin then
	pcall(EllesmereUI.RegisterSkin, ADDON, onSkin)
end

if ns.RegisterEvent then
	ns.RegisterEvent("UI_SCALE_CHANGED", function() Theme.Refresh() end)
	ns.RegisterEvent("DISPLAY_SIZE_CHANGED", function() Theme.Refresh() end)
end
