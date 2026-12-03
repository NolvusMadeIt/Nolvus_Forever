-- Nolvus Guides: palettes and fonts. Only Blizzard font files are used.
-- Every FontString goes through StyleText or CreateText before SetText, so the
-- client never sees "Font not set". Solid fills use SetColorTexture.
local _, NG = ...

-- Palettes taken from the backed-up NolvusQuests theme (Nolvo Dusk / Night /
-- Graphite schemes, plus Savanna). Accent gold is the Nolvus default.
NG.themes = {
	{ id = "dusk", label = "Nolvo Dusk",
	  background = { 0.148, 0.135, 0.126, 0.97 }, list = { 0.167, 0.154, 0.145, 0.98 },
	  highlight = { 0.199, 0.188, 0.182, 1 }, text = { 0.985, 0.970, 0.955, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "night", label = "Nolvo Night",
	  background = { 0.116, 0.126, 0.148, 0.97 }, list = { 0.135, 0.145, 0.167, 0.98 },
	  highlight = { 0.167, 0.179, 0.204, 1 }, text = { 0.955, 0.966, 0.985, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "graphite", label = "Nolvo Graphite",
	  background = { 0.131, 0.137, 0.146, 0.97 }, list = { 0.15, 0.156, 0.165, 0.98 },
	  highlight = { 0.182, 0.19, 0.202, 1 }, text = { 0.974, 0.974, 0.974, 1 }, accent = { 0.90, 0.73, 0.40, 1 } },
	{ id = "nolvus2026", label = "Nolvus 2026",
	  background = { 0.075, 0.066, 0.058, 0.97 }, list = { 0.1, 0.09, 0.085, 0.98 },
	  highlight = { 0.122, 0.067, 0.024, 1 }, text = { 0.93, 0.93, 0.93, 1 }, accent = { 0.92, 0.78, 0.0, 1 } },
}

-- Paths match Forever's Fonts.xml / GameFonts.xml exactly (case included).
-- 3.0.60: the game's own fonts plus Open Sans, the face the guide addons on this PC ship
-- (our Media copy is the same family, already in the folder, so nothing new to load).
-- Anything SetFont refuses on this client is dropped from the lists at load.
local OWN = "Interface\\AddOns\\NolvusQuests\\Media\\Fonts\\"
NG.fonts = {
	{ id = "default",  label = "Game default" },
	{ id = "friz",     label = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
	{ id = "arialn",   label = "Arial Narrow",  path = "Fonts\\ARIALN.TTF" },
	{ id = "morpheus", label = "Morpheus",      path = "Fonts\\MORPHEUS.ttf" },
	{ id = "skurri",   label = "Skurri",        path = "Fonts\\skurri.ttf" },
	{ id = "opensans", label = "Open Sans",     path = OWN .. "OpenSans-Regular.ttf" },
	{ id = "opensansb", label = "Open Sans Bold", path = OWN .. "OpenSans-Bold.ttf" },
}

-- Load every font once now (a face used for the first time can draw blank until it is
-- loaded) and keep only those that load.
local probe
local function fontWorks(path)
	if not path then return true end
	if not (CreateFrame and UIParent) then return true end
	if not probe then
		local holder = CreateFrame("Frame", nil, UIParent)
		holder:Hide()
		probe = holder:CreateFontString(nil, "OVERLAY")
	end
	local ok, res = pcall(probe.SetFont, probe, path, 12, "")
	return ok and res and true or false
end
NG.FontWorks = fontWorks
for _, f in ipairs(NG.fonts) do fontWorks(f.path) end

-- A face SetFont takes but cannot draw measures 0 wide. Once in the world (every face loaded
-- above by then) each listed face is measured against the game's own; one that draws nothing
-- leaves the lists, and what used it falls back to the game font (the saved choice is kept).
local dead = {}
function NG.FontDead(path) return path ~= nil and dead[path] == true end
local function width(path)
	if not fontWorks(path) then return 0 end
	if not (probe and probe.SetText and probe.GetStringWidth) then return nil end
	probe:SetText("Ag")
	local w = tonumber(probe:GetStringWidth()) or 0
	probe:SetText("")
	return w
end
local function checkFonts()
	local ref = width("Fonts\\FRIZQT__.TTF")
	if not (ref and ref > 0) then return false end
	local any = false
	for i = #NG.fonts, 1, -1 do
		local f = NG.fonts[i]
		local w = f.path and width(f.path)
		if w and w <= 0 then
			dead[f.path] = true
			table.remove(NG.fonts, i)
			any = true
		end
	end
	return any
end
local checked = false
if NG.On then
	NG:On("PLAYER_ENTERING_WORLD", function()
		if checked then return end
		checked = true
		local function run()
			if checkFonts() and NG.db then
				NG:Fire("font", NG:Get("font"))
				NG:Fire("ui.font", NG:Get("ui.font"))
			end
		end
		if C_Timer and C_Timer.After then C_Timer.After(1, run) else run() end
	end)
end

-- the main window's font choices (Look and Feel > Window font)
local WINDOW_FONTS = {
	{ value = "skin", label = "The skin's font" },
	{ value = "game", label = "Friz Quadrata (game)" },
	{ value = "opensans", label = "Open Sans", path = OWN .. "OpenSans-Regular.ttf" },
}
function NG.WindowFontChoices()
	local out = {}
	for _, c in ipairs(WINDOW_FONTS) do
		if fontWorks(c.path) and not dead[c.path] then out[#out + 1] = { value = c.value, label = c.label } end
	end
	return out
end

local function classColor(alpha)
	local _, class = UnitClass("player")
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if c then return { c.r, c.g, c.b, alpha or 1 } end
	return { 0.8, 0.8, 0.8, alpha or 1 }
end

function NG:GetTheme()
	local id = self.db and self:Get("theme")
	for _, t in ipairs(self.themes) do if t.id == id then return t end end
	for _, t in ipairs(self.themes) do if t.id == "graphite" then return t end end
	return self.themes[1]
end

local customKey = { background = "colorBackground", list = "colorList", highlight = "colorHighlight", text = "colorText" }
function NG:Color(role)
	-- Class Color (Look and Feel): the accent is the player's class colour everywhere
	if role == "accent" and self.db and self:Get("ui.classAccent") then return classColor(1) end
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
