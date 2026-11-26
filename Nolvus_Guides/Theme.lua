-- Nolvus Guides: palettes and fonts. Only Blizzard font files are used.
-- Every FontString goes through StyleText or CreateText before SetText, so the
-- client never sees "Font not set". Solid fills use SetColorTexture.
local _, NG = ...

NG.themes = {
	{ id = "midnight", label = "Midnight",
	  background = { 0.05, 0.06, 0.11, 0.95 }, list = { 0.08, 0.09, 0.16, 0.95 },
	  highlight = { 0.22, 0.27, 0.46, 1 }, text = { 0.95, 0.93, 0.86, 1 }, accent = { 0.55, 0.65, 1.00, 1 } },
	{ id = "ember", label = "Ember",
	  background = { 0.10, 0.03, 0.02, 0.95 }, list = { 0.15, 0.05, 0.03, 0.95 },
	  highlight = { 0.42, 0.12, 0.06, 1 }, text = { 1.00, 0.90, 0.80, 1 }, accent = { 1.00, 0.55, 0.25, 1 } },
	{ id = "grove", label = "Grove",
	  background = { 0.03, 0.08, 0.05, 0.95 }, list = { 0.05, 0.12, 0.07, 0.95 },
	  highlight = { 0.10, 0.36, 0.20, 1 }, text = { 0.90, 1.00, 0.90, 1 }, accent = { 0.35, 0.90, 0.45, 1 } },
	{ id = "slate", label = "Slate",
	  background = { 0.07, 0.07, 0.07, 0.95 }, list = { 0.10, 0.10, 0.10, 0.95 },
	  highlight = { 0.30, 0.30, 0.30, 1 }, text = { 0.92, 0.92, 0.92, 1 }, accent = { 0.80, 0.80, 0.80, 1 } },
	{ id = "class", label = "Class colour",
	  background = { 0.06, 0.06, 0.06, 0.95 }, list = { 0.09, 0.09, 0.09, 0.95 },
	  highlight = "class", text = { 0.95, 0.95, 0.95, 1 }, accent = "class" },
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
