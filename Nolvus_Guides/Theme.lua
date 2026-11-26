-- Nolvus Guides: palettes and fonts. Only Blizzard font files are used.
-- Every FontString goes through StyleText or CreateText before SetText, so the
-- client never sees "Font not set". Solid fills use SetColorTexture.
local _, NG = ...

-- Palettes taken from the backed-up Nolvus_Guides theme (Nolvo Dusk / Night /
-- Graphite schemes, plus Savanna). Accent gold is the Nolvus default.
NG.themes = {
	{ id = "dusk", label = "Nolvo Dusk",
	  background = { 0.095, 0.115, 0.178, 0.97 }, list = { 0.11, 0.133, 0.203, 0.98 },
	  highlight = { 0.139, 0.166, 0.249, 1 }, text = { 0.967, 0.974, 0.991, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "night", label = "Nolvo Night",
	  background = { 0.039, 0.051, 0.086, 0.97 }, list = { 0.051, 0.066, 0.11, 0.98 },
	  highlight = { 0.075, 0.094, 0.149, 1 }, text = { 0.96, 0.97, 0.99, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "graphite", label = "Nolvo Graphite",
	  background = { 0.131, 0.137, 0.146, 0.97 }, list = { 0.15, 0.156, 0.165, 0.98 },
	  highlight = { 0.182, 0.19, 0.202, 1 }, text = { 0.974, 0.974, 0.974, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "savanna", label = "Savanna",
	  background = { 0.118, 0.090, 0.051, 0.95 }, list = { 0.071, 0.055, 0.039, 0.97 },
	  highlight = { 1.00, 0.82, 0.00, 0.14 }, text = { 0.957, 0.937, 0.902, 1 }, accent = { 1.00, 0.82, 0.00, 1 } },
}

-- Paths match Forever's Fonts.xml / GameFonts.xml exactly (case included).
NG.fonts = {
	{ id = "default",  label = "Game default" },
	{ id = "friz",     label = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
	{ id = "arialn",   label = "Arial Narrow",  path = "Fonts\\ARIALN.TTF" },
	{ id = "morpheus", label = "Morpheus",      path = "Fonts\\MORPHEUS.ttf" },
	{ id = "skurri",   label = "Skurri",        path = "Fonts\\skurri.ttf" },
}

local function classColor(alpha)
	local _, class = UnitClass("player")
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if c then return { c.r, c.g, c.b, alpha or 1 } end
	return { 0.8, 0.8, 0.8, alpha or 1 }
end

function NG:GetTheme()
	local id = self.db and self:Get("theme")
	for _, t in ipairs(self.themes) do if t.id == id then return t end end
	return self.themes[1]
end

local customKey = { background = "colorBackground", list = "colorList", highlight = "colorHighlight", text = "colorText" }
function NG:Color(role)
	if self.db and self:Get("customColors") and customKey[role] then
		return self:Get(customKey[role])
	end
	local v = self:GetTheme()[role]
	if v == "class" then return classColor(role == "highlight" and 0.6 or 1) end
	return v
end

function NG:FontPath()
	if self.db then
		local id = self:Get("font")
		for _, f in ipairs(self.fonts) do
			if f.id == id and f.path then return f.path end
		end
	end
	if GameFontNormal and GameFontNormal.GetFont then
		return GameFontNormal:GetFont()
	end
end

-- Establish a working font, then try the chosen face and size.
-- SetFont returns false on a missing file or a bad height; we then fall back.
-- Flags are omitted unless the caller asked for them (an empty string is not valid).
function NG:StyleText(fs, size, flags)
	if not fs then return end
	if GameFontNormal then fs:SetFontObject(GameFontNormal) end
	size = tonumber(size) or 12
	if size < 1 then size = 12 end
	local function apply(path)
		if type(path) ~= "string" or path == "" then return false end
		if flags then return fs:SetFont(path, size, flags) end
		return fs:SetFont(path, size)
	end
	if apply(self:FontPath()) then return true end
	local fallback
	if GameFontNormal and GameFontNormal.GetFont then fallback = GameFontNormal:GetFont() end
	if apply(fallback) then return true end
	-- GameFontNormal remains set, so SetText is always safe.
	return false
end

function NG:CreateText(parent, layer, size, flags)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	self:StyleText(fs, size, flags)
	return fs
end

function NG:SetLabel(fs, text, size, flags)
	if not fs:GetFont() then self:StyleText(fs, size, flags) end
	fs:SetText(text or "")
end

-- Solid colour fill. Forever uses SetColorTexture for this, not a white texture file.
function NG:Fill(texture, color, alpha)
	if not texture then return end
	local c = color or { 0, 0, 0, 1 }
	local a = alpha
	if a == nil then a = c[4] end
	if a == nil then a = 1 end
	texture:SetColorTexture(c[1], c[2], c[3], a)
end

function NG:Solid(parent, layer, color)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	self:Fill(t, color)
	return t
end
