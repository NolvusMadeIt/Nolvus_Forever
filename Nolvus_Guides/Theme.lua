-- Nolvus Guides: palettes and fonts. Only Blizzard font files are used.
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

NG.fonts = {
	{ id = "default", label = "Game default" },
	{ id = "friz",    label = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
	{ id = "arialn",  label = "Arial Narrow",  path = "Fonts\\ARIALN.TTF" },
	{ id = "morpheus",label = "Morpheus",      path = "Fonts\\MORPHEUS.TTF" },
	{ id = "skurri",  label = "Skurri",        path = "Fonts\\skurri.ttf" },
}

local function classColor(alpha)
	local _, class = UnitClass("player")
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if c then return { c.r, c.g, c.b, alpha or 1 } end
	return { 0.8, 0.8, 0.8, alpha or 1 }
end

function NG:GetTheme()
	local id = self:Get("theme")
	for _, t in ipairs(self.themes) do if t.id == id then return t end end
	return self.themes[1]
end

-- Resolved colour for a role: "background", "list", "highlight", "text", "accent".
local customKey = { background = "colorBackground", list = "colorList", highlight = "colorHighlight", text = "colorText" }
function NG:Color(role)
	if self:Get("customColors") and customKey[role] then
		return self:Get(customKey[role])
	end
	local v = self:GetTheme()[role]
	if v == "class" then return classColor(role == "highlight" and 0.6 or 1) end
	return v
end

function NG:FontPath()
	local id = self:Get("font")
	for _, f in ipairs(self.fonts) do
		if f.id == id and f.path then return f.path end
	end
	return (GameFontNormal:GetFont())
end

-- Apply our font to a FontString at a size.
function NG:StyleText(fs, size, flags)
	if not fs:SetFont(self:FontPath(), size, flags or "") then
		fs:SetFont((GameFontNormal:GetFont()), size, flags or "")
	end
end
