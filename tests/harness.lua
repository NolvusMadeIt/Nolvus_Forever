-- Fake Forever client used to catch first-load errors before install.
-- Mirrors two real client rules:
--   FontString:SetText() errors with "Font not set" if no font has been applied.
--   SetTexture/SetAtlas of an unknown file is a missing-texture error.

local ADDON_DIR = "/workspace/ng_shell/Nolvus_Guides/"

local VALID_FONTS = {
	["Fonts\\FRIZQT__.TTF"] = true,
	["Fonts\\ARIALN.TTF"] = true,
	["Fonts\\MORPHEUS.ttf"] = true,
	["Fonts\\skurri.ttf"] = true,
}
local FONT_OBJECTS = {
	GameFontNormal = "Fonts\\FRIZQT__.TTF",
	GameFontHighlight = "Fonts\\FRIZQT__.TTF",
	GameFontNormalLarge = "Fonts\\FRIZQT__.TTF",
	GameFontNormalHuge = "Fonts\\FRIZQT__.TTF",
	GameFontDisableSmall = "Fonts\\FRIZQT__.TTF",
}
local VALID_TEXTURES = {
	["Interface\\Icons\\INV_Misc_Book_09"] = true,
	["Interface\\Buttons\\UI-OptionsButton"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"] = true,
	["Interface\\Minimap\\UI-Minimap-Background"] = true,
	["Interface\\Minimap\\MiniMap-TrackingBorder"] = true,
	["Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"] = true,
	["Interface\\Buttons\\ButtonHilight-Square"] = true,
}
local VALID_ATLASES = { ["Navigation-Tracked-Arrow"] = true }

local failures = {}
local quiet
local function fail(msg) failures[#failures + 1] = msg; if not quiet then print("FAIL: " .. msg) end end

local function FontString(inherit)
	local fontFile, fontHeight, fontFlags
	local o = {}
	local function hasFont() return fontFile ~= nil end
	function o:SetFontObject(obj)
		local path = type(obj) == "table" and obj._path or FONT_OBJECTS[obj]
		if not path and type(obj) == "table" and obj.GetFont then path = obj:GetFont() end
		if not path then error("FontString:SetFontObject(): invalid font object") end
		fontFile, fontHeight, fontFlags = path, 12, nil
	end
	function o:SetFont(path, height, flags)
		if type(path) ~= "string" or not VALID_FONTS[path] then return false end
		if type(height) ~= "number" or height < 1 then return false end
		fontFile, fontHeight, fontFlags = path, height, flags
		return true
	end
	function o:GetFont()
		if not hasFont() then return nil end
		return fontFile, fontHeight, fontFlags
	end
	function o:SetText(text)
		if not hasFont() then error("FontString:SetText(): Font not set") end
		o._text = text
	end
	function o:GetText() return o._text end
	function o:SetTextColor() end
	function o:SetJustifyH() end
	function o:SetWordWrap() end
	function o:SetPoint() end
	function o:SetWidth() end
	function o:SetShown() end
	function o:Show() end
	function o:Hide() end
	function o:GetStringHeight() return fontHeight or 12 end
	function o:GetWidth() return 100 end
	if inherit and FONT_OBJECTS[inherit] then
		fontFile, fontHeight = FONT_OBJECTS[inherit], 12
	end
	return o
end

local function Texture()
	local file, colored
	local o = {}
	function o:SetTexture(path)
		if type(path) ~= "string" or path == "" or not VALID_TEXTURES[path] then
			file, colored = nil, nil
			fail("Texture:SetTexture(): file not found: " .. tostring(path))
			return false
		end
		file, colored = path, nil
		return true
	end
	function o:SetColorTexture(r, g, b, a)
		if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
			fail("Texture:SetColorTexture(): invalid colour")
			return
		end
		colored = { r, g, b, a }
		file = nil
	end
	function o:SetVertexColor()
		if not file and not colored then
			fail("Texture:SetVertexColor(): no texture set")
		end
	end
	function o:SetAtlas(name, useAtlasSize)
		if not VALID_ATLASES[name] then
			fail("Texture:SetAtlas(): atlas not found: " .. tostring(name))
			return false
		end
		file = "atlas:" .. name
		return true
	end
	function o:SetAllPoints() end
	function o:SetPoint() end
	function o:SetSize() end
	function o:SetWidth() end
	function o:SetHeight() end
	function o:SetTexCoord() end
	function o:SetAlpha() end
	function o:SetRotation() end
	function o:HasContent() return file ~= nil or colored ~= nil end
	function o:GetColor() return colored end
	return o
end

local frames = {}
local function Frame(kind, name, parent, inherit)
	local scripts, points = {}, {}
	local shown, width, height = true, 100, 100
	local clicks, mouse = {}, kind == "Button" or kind == "CheckButton" or kind == "DropdownButton"
	local level = 1
	local o = { _kind = kind, _name = name, _inherit = inherit, Slider = nil, ScrollBar = nil, ScrollContainer = nil }
	if name then _G[name] = o end
	frames[#frames + 1] = o
	function o:SetScript(ev, fn) scripts[ev] = fn end
	function o:HookScript(ev, fn)
		local prev = scripts[ev]
		scripts[ev] = prev and function(...) prev(...); fn(...) end or fn
	end
	function o:GetScript(ev) return scripts[ev] end
	local left, bottom
	local function resolve()
		local p = points[1]
		if not p then return end
		local rel, relPoint, x, y = p[2], p[3], p[4] or 0, p[5] or 0
		if type(rel) ~= "table" then rel, relPoint, x, y = UIParent, p[2] or p[1], p[3] or 0, p[4] or 0 end
		local rl, rb, rr, rt
		if rel == o then rl, rb, rr, rt = 0, 0, width, height
		elseif rel.GetLeft and rel:GetLeft() then rl, rb, rr, rt = rel:GetLeft(), rel:GetBottom(), rel:GetRight(), rel:GetTop()
		else rl, rb, rr, rt = 0, 0, 1920, 1080 end
		local function pt(name)
			if name == "TOPLEFT" then return rl, rt
			elseif name == "TOPRIGHT" then return rr, rt
			elseif name == "BOTTOMLEFT" then return rl, rb
			elseif name == "BOTTOMRIGHT" then return rr, rb
			elseif name == "TOP" then return (rl+rr)/2, rt
			elseif name == "BOTTOM" then return (rl+rr)/2, rb
			elseif name == "LEFT" then return rl, (rb+rt)/2
			elseif name == "RIGHT" then return rr, (rb+rt)/2
			else return (rl+rr)/2, (rb+rt)/2 end
		end
		local ax, ay = pt(p[1])
		-- ax,ay is where this frame's point should sit: relPoint + offset
		local rx, ry = pt(relPoint)
		-- wait, pt() used this frame size when rel==o. For rel frame we already used rel's edges.
		-- Recompute rel point from rel edges only:
		local function relpt(name)
			if name == "TOPLEFT" then return rl, rt
			elseif name == "TOPRIGHT" then return rr, rt
			elseif name == "BOTTOMLEFT" then return rl, rb
			elseif name == "BOTTOMRIGHT" then return rr, rb
			elseif name == "TOP" then return (rl+rr)/2, rt
			elseif name == "BOTTOM" then return (rl+rr)/2, rb
			elseif name == "LEFT" then return rl, (rb+rt)/2
			elseif name == "RIGHT" then return rr, (rb+rt)/2
			else return (rl+rr)/2, (rb+rt)/2 end
		end
		local ox, oy = relpt(relPoint)
		ox, oy = ox + x, oy + y
		local ap = p[1]
		if ap == "TOPLEFT" then left, bottom = ox, oy - height
		elseif ap == "TOPRIGHT" then left, bottom = ox - width, oy - height
		elseif ap == "BOTTOMLEFT" then left, bottom = ox, oy
		elseif ap == "BOTTOMRIGHT" then left, bottom = ox - width, oy
		elseif ap == "TOP" then left, bottom = ox - width/2, oy - height
		elseif ap == "BOTTOM" then left, bottom = ox - width/2, oy
		elseif ap == "LEFT" then left, bottom = ox, oy - height/2
		elseif ap == "RIGHT" then left, bottom = ox - width, oy - height/2
		else left, bottom = ox - width/2, oy - height/2 end
	end
	function o:SetPoint(point, ...)
		points[1] = { point, ... }
		resolve()
	end
	function o:ClearAllPoints() points, left, bottom = {}, nil, nil end
	function o:GetPoint()
		local p = points[1]
		if not p then return nil end
		return p[1], p[2], p[3] or p[1], p[4] or p[3] or 0, p[5] or p[4] or 0
	end
	function o:SetSize(w, h)
		width, height = w, h
		-- TOPLEFT stays put: if we already have left/top, keep left and top (bottom moves).
		if left and bottom and points[1] and points[1][1] == "TOPLEFT" then
			local top = bottom + (height) -- height already updated; need old height
		end
		-- Re-resolve from the stored point so TOPLEFT anchors keep their corner.
		if points[1] then resolve() end
	end
	function o:SetWidth(w) o:SetSize(w, height) end
	function o:SetHeight(h) o:SetSize(width, h) end
	function o:GetWidth() return width end
	function o:GetHeight() return height end
	function o:GetLeft() if not left then resolve() end; return left end
	function o:GetBottom() if not bottom then resolve() end; return bottom end
	function o:GetRight() local l = o:GetLeft(); return l and (l + width) end
	function o:GetTop() local b = o:GetBottom(); return b and (b + height) end
	function o:SetScale() end
	function o:GetEffectiveScale() return 1 end
	function o:GetScale() return 1 end
	function o:GetCenter()
		local l, b = o:GetLeft(), o:GetBottom()
		if not l then return 100, 100 end
		return l + width/2, b + height/2
	end
	function o:StartSizing() end
	function o:StopMovingOrSizing() end
	function o:Show() shown = true; if scripts.OnShow then scripts.OnShow(o) end end
	function o:Hide() shown = false end
	function o:SetShown(v) if v then o:Show() else o:Hide() end end
	function o:IsShown() return shown end
	function o:IsVisible() return shown end
	function o:EnableMouse(v) mouse = v ~= false end
	function o:RegisterForDrag() end
	function o:RegisterForClicks(...)
		clicks = {}
		for i = 1, select("#", ...) do clicks[select(i, ...)] = true end
	end
	function o:CanClick()
		return mouse and (clicks.LeftButtonUp or clicks.AnyUp or clicks[1] ~= nil)
	end
	function o:Click(button)
		button = button or "LeftButton"
		if not o:CanClick() then
			fail((name or kind or "Button") .. ": Click ignored (not registered for clicks)")
			return
		end
		if scripts.OnClick then scripts.OnClick(o, button) end
	end
	function o:CreateFontString(_, layer, inheritName) return FontString(inheritName) end
	function o:CreateTexture() return Texture() end
	function o:SetParent() end
	function o:SetFrameStrata() end
	function o:SetFrameLevel(n) level = n end
	function o:GetFrameLevel() return level end
	function o:SetClampedToScreen() end
	function o:SetResizable() end
	function o:SetResizeBounds() end
	function o:SetMovable() end
	function o:StartMoving() end
	function o:StartSizing() end
	function o:StopMovingOrSizing() end
	function o:SetNormalTexture(path) Texture():SetTexture(path) end
	function o:SetHighlightTexture(path) if path then Texture():SetTexture(path) end end
	function o:SetPushedTexture(path) if path then Texture():SetTexture(path) end end
	function o:SetChecked() end
	function o:GetChecked() return false end
	function o:SetEnabled() end
	function o:SetAlpha() end
	function o:SetText(t) o._text = t end
	function o:GetText() return o._text end
	function o:SetJustifyH() end
	function o:SetWordWrap() end
	function o:SetTexCoord() end
	function o:SetAllPoints() end
	function o:Init() end
	function o:RegisterCallback() end
	function o:SetupMenu() end
	function o:GenerateMenu() end
	function o:SetScrollChild() end
	function o:LockHighlight() end
	function o:UnlockHighlight() end
	function o:GetID() return o._id end
	function o:RegisterEvent() end
	if inherit == "MinimalSliderWithSteppersTemplate" then o.Slider = Frame("Slider") end
	if inherit == "UIPanelScrollFrameTemplate" then o.ScrollBar = Frame("Slider", name and (name .. "ScrollBar")) end
	if kind == "Frame" and name == "WorldMapFrame" then o.ScrollContainer = Frame("Frame") end
	return o
end

-- Globals -----------------------------------------------------------------
_G.CreateFrame = function(kind, name, parent, inherit) return Frame(kind, name, parent, inherit) end
_G.UIParent = Frame("Frame", "UIParent")
UIParent:SetSize(1920, 1080)
UIParent:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
_G.Minimap = Frame("Frame", "Minimap")
_G.WorldMapFrame = Frame("Frame", "WorldMapFrame")
_G.GameTooltip = Frame("Frame", "GameTooltip")
function GameTooltip:SetOwner() end
function GameTooltip:AddLine() end
function GameTooltip_Hide() end

_G.GameFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12 end, _path = "Fonts\\FRIZQT__.TTF" }
_G.GameFontHighlight = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12 end, _path = "Fonts\\FRIZQT__.TTF" }
_G.GameFontNormalLarge = GameFontNormal
_G.GameFontNormalHuge = GameFontNormal
_G.GameFontDisableSmall = GameFontNormal

_G.C_AddOns = { GetAddOnMetadata = function() return "3.0.2-shell" end }
_G.C_Timer = { After = function(_, fn) fn() end }
_G.C_Map = {
	GetBestMapForUnit = function() return 1 end,
	GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.5 end } end,
	GetWorldPosFromMapPos = function(_, v) return 1, { x = -v.y * 1000, y = -v.x * 1000 } end,
	HasUserWaypoint = function() return true end,
	GetUserWaypoint = function() return { uiMapID = 1, position = { x = 0.5, y = 0.4 } } end,
	ClearUserWaypoint = function() end,
	CanSetUserWaypointOnMap = function() return true end,
	SetUserWaypoint = function() end,
}
function CreateVector2D(x, y) return { x = x, y = y } end
_G.UiMapPoint = { CreateFromCoordinates = function() return {} end }
function GetPlayerFacing() return 0 end
function IsInRaid() return false end
function UnitClass() return "Mage", "MAGE" end
_G.RAID_CLASS_COLORS = { MAGE = { r = 0.2, g = 0.6, b = 1 } }
_G.SlashCmdList = {}
_G.SLASH_NOLVUSGUIDES1 = nil
_G.StaticPopupDialogs = {}
function StaticPopup_Show() end
_G.SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1, IG_MAINMENU_OPTION_CHECKBOX_OFF = 2 }
function PlaySound() end
function GetCursorPosition() return 0, 0 end
_G.YES, _G.NO = "Yes", "No"

local openedTo
_G.SettingsPanel = Frame("Frame", "SettingsPanel")
_G.SettingsPanel._id = "panel"
function SettingsPanel:Open() SettingsPanel:Show() end
function SettingsPanel:OpenToCategory(id, el)
	openedTo = id
	SettingsPanel:Open()
	return true
end
_G.Settings = {
	RegisterCanvasLayoutCategory = function(frame, name)
		local cat = { _name = name, _id = 7, GetID = function(self) return self._id end }
		return cat
	end,
	RegisterAddOnCategory = function() end,
	OpenToCategory = function(id) openedTo = "settings-api:" .. tostring(id) end,
}

_G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 }, Event = { OnValueChanged = "OnValueChanged" } }
_G.ColorPickerFrame = {
	SetupColorPickerAndShow = function() end,
	GetColorRGB = function() return 1, 1, 1 end,
	GetColorAlpha = function() return 1 end,
}

-- 1. Prove the mock catches a bare SetText.
do
	local ok, err = pcall(function()
		local f = CreateFrame("Frame")
		local fs = f:CreateFontString(nil, "OVERLAY")
		fs:SetText("should fail")
	end)
	if ok then fail("mock did not catch Font not set") end
	if not ok and not tostring(err):find("Font not set", 1, true) then
		fail("mock error was unexpected: " .. tostring(err))
	end
end

-- 2. Prove the mock catches a missing texture.
do
	local before = #failures
	quiet = true
	local t = CreateFrame("Frame"):CreateTexture()
	t:SetTexture("Interface\\DoesNotExist")
	quiet = false
	if #failures == before then fail("mock did not catch missing texture") end
	-- drop that expected failure so it doesn't fail the run
	table.remove(failures, before + 1)
end

-- 3. Load the addon.
local NG = {}
local files = {
	"Core.lua", "Theme.lua",
	"Modules/Window.lua", "Modules/Arrow.lua",
	"Modules/MinimapButton.lua", "Modules/WorldMapButton.lua",
	"Settings/Widgets.lua", "Settings/Panel.lua",
	"Plugins/API.lua",
}
for _, f in ipairs(files) do
	local fn, err = loadfile(ADDON_DIR .. f)
	if not fn then error("loadfile " .. f .. ": " .. tostring(err)) end
	fn("Nolvus_Guides", NG)
end

-- Fire ADDON_LOADED on the core event frame (first anonymous frame created in Core.lua).
local eventFrame
for _, fr in ipairs(frames) do
	if fr:GetScript("OnEvent") then eventFrame = fr; break end
end
if not eventFrame then error("no event frame") end
eventFrame:GetScript("OnEvent")(eventFrame, "ADDON_LOADED", "Nolvus_Guides")
eventFrame:GetScript("OnEvent")(eventFrame, "PLAYER_ENTERING_WORLD")

-- 4. Cog must open settings via SettingsPanel:OpenToCategory.
local cog = _G.NolvusGuidesSettingsButton
if not cog then fail("settings cog was not created") else
	if not cog:CanClick() then fail("settings cog is not registered for clicks") end
	openedTo = nil
	cog:Click("LeftButton")
	if openedTo ~= 7 then
		fail("cog did not open settings (openedTo=" .. tostring(openedTo) .. ")")
	end
	if not SettingsPanel:IsShown() then fail("SettingsPanel was not shown") end
end

-- Slash command should do the same.
openedTo = nil
SlashCmdList.NOLVUSGUIDES("options")
if openedTo ~= 7 then fail("/ng options did not open settings") end

-- 5. Exercise settings that used to crash on first load.
NG:Set("preview", true)
NG:Set("theme", "savanna")
NG:Set("font", "skurri")
NG:Set("customColors", true)
NG:Set("showStepList", false)
NG:Set("showStepList", true)
NG:Set("stepAnchor", "bottom")
NG:Set("hideBackground", true)
NG:Set("hideBackground", false)
NG:RefreshWindow()
NG:RefreshArrow()
if NG.arrow then
	local on = NG.arrow:GetScript("OnUpdate")
	if on then on(NG.arrow, 1) end
end


-- 7. Repeated resizes must keep the top-left corner still.
do
	local win = _G.NolvusGuidesWindow
	if not win then
		fail("window missing for resize test")
	else
		NG:PinFrame(win)
		local x0, y0 = win:GetLeft(), win:GetTop()
		local grip
		for _, fr in ipairs(frames) do
			if fr._kind == "Button" and fr.GetScript and fr:GetScript("OnMouseDown") and fr ~= _G.NolvusGuidesSettingsButton and fr ~= win then
				-- identify grip as the button with StartSizing in its OnMouseDown via we stored scripts
			end
		end
		-- Drive the same path the grabber uses: pin, change size from bottom-right, pin again, save.
		for i = 1, 5 do
			NG:PinFrame(win)
			win.sizing = true
			win:StartSizing("BOTTOMRIGHT")
			win:SetSize(260 + i * 20, 300 + i * 30)
			win:StopMovingOrSizing()
			NG:PinFrame(win)
			NG:SavePosition("window", win)
			win.sizing = nil
			if win:GetLeft() ~= x0 or win:GetTop() ~= y0 then
				fail(string.format("resize %d moved the window from (%.1f, %.1f) to (%.1f, %.1f)",
					i, x0, y0, win:GetLeft() or -1, win:GetTop() or -1))
				break
			end
		end
		-- Refresh must not move it either.
		NG:RefreshWindow()
		if win:GetLeft() ~= x0 or win:GetTop() ~= y0 then
			fail(string.format("RefreshWindow moved the window from (%.1f, %.1f) to (%.1f, %.1f)",
				x0, y0, win:GetLeft() or -1, win:GetTop() or -1))
		end
	end
end

-- 6. Unset-font path is no longer possible on our labels.
if not _G.NolvusGuidesWindow then fail("window missing") end

if #failures == 0 then
	print("ok all tests")
else
	print(#failures .. " failure(s)")
	os.exit(1)
end
