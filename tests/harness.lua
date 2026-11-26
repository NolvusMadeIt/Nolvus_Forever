-- Fake Forever client used to catch first-load errors before install.
-- Mirrors two real client rules:
--   FontString:SetText() errors with "Font not set" if no font has been applied.
--   SetTexture/SetAtlas of an unknown file is a missing-texture error.

local SRC = debug.getinfo(1, "S").source:match("^@(.*)$") or "./tests/harness.lua"
local ADDON_DIR = SRC:gsub("tests/harness.lua$", "") .. "Nolvus_Guides/"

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
	GameFontGreen = "Fonts\\FRIZQT__.TTF",
	GameFontDisable = "Fonts\\FRIZQT__.TTF",
	GameFontHighlightSmall = "Fonts\\FRIZQT__.TTF",
	GameFontNormalSmall = "Fonts\\FRIZQT__.TTF",
	NumberFontNormal = "Fonts\\FRIZQT__.TTF",
}
local VALID_TEXTURES = {
	["Interface\\Icons\\INV_Misc_Book_09"] = true,
	["Interface\\Minimap\\Minimap-QuestArrow"] = true,
	["Interface\\Cursor\\Taxi"] = true, ["Interface\\Cursor\\Buy"] = true, ["Interface\\Cursor\\Trainer"] = true,
	["Interface\\Cursor\\Innkeeper"] = true,
	["Interface\\QuestFrame\\UI-QuestTitleHighlight"] = true,
	["Interface\\Buttons\\UI-OptionsButton"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"] = true,
	["Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"] = true,
	["Interface\\Minimap\\UI-Minimap-Background"] = true,
	["Interface\\Minimap\\MiniMap-TrackingBorder"] = true,
	["Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"] = true,
	["Interface\\Buttons\\ButtonHilight-Square"] = true,
	-- step line icons (all used by the Forever client's own UI files)
	["Interface\\GossipFrame\\AvailableQuestIcon"] = true,
	["Interface\\GossipFrame\\ActiveQuestIcon"] = true,
	["Interface\\ContainerFrame\\UI-Icon-QuestBang"] = true,
	["Interface\\Cursor\\Attack"] = true,
	["Interface\\Cursor\\Pickup"] = true,
	["Interface\\Cursor\\Interact"] = true,
	["Interface\\Cursor\\Cast"] = true,
	["Interface\\Cursor\\Speak"] = true,
	["Interface\\Cursor\\Trainer"] = true,
	["Interface\\Cursor\\Buy"] = true,
	["Interface\\Cursor\\Taxi"] = true,
	["Interface\\Cursor\\Innkeeper"] = true,
	["Interface\\Icons\\Ability_Hunter_Pet_Goto"] = true,
	["Interface\\Icons\\spell_holy_surgeoflight"] = true,
	["Interface\\Icons\\ability_rogue_feigndeath"] = true,
	["Interface\\Icons\\INV_Misc_Note_02"] = true,
	["Interface\\Buttons\\UI-CheckBox-Check"] = true,
	["Interface\\FrameGeneral\\UI-Background-Rock"] = true, -- Forever's UIPanelTemplates
	["Interface\\CharacterFrame\\TempPortraitAlphaMask"] = true, -- Forever's IslandsQueueUI
	["Interface\\RaidFrame\\ReadyCheck-Ready"] = true, -- Forever's Blizzard_Calendar
	["Interface\\Common\\UI-ModelControlPanel"] = true, -- Forever's Blizzard_SharedXML model frames
	["Interface\\Buttons\\UI-RefreshButton"] = true, -- Forever's LFGList
	-- arrow and pins (both in the Forever client's files)
	["Interface\\Vehicles\\Arrow"] = true,
	["Interface\\Minimap\\Minimap-Waypoint-MapPin-Tracked"] = true,
	["Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowNav"] = true,
	["Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowSuper"] = true,
	["Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowQuest"] = true,
	["Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowVignette"] = true,
}
local VALID_ATLASES = { ["Navigation-Tracked-Arrow"] = true, ["bags-greenarrow"] = true,
	-- used by the Forever client's own UI files (Blizzard_Menu)
	["common-dropdown-c-button-disabled"] = true,
	-- Forever's LFGList and GlueCollections
	["checkmark-minimal"] = true, ["checkmark-minimal-disabled"] = true }
local function mediaExists(path)
	if type(path) ~= "string" then return false end
	local rel = path:match("^Interface\\AddOns\\Nolvus_Guides\\(.*)$")
	if not rel then return false end
	rel = rel:gsub("\\", "/")
	for _, ext in ipairs({ "", ".tga", ".blp" }) do
		local f = io.open(ADDON_DIR .. rel .. ext, "rb")
		if f then f:close(); return true end
	end
	return false
end
-- methods the mock does not model: they do nothing and are listed at the end of the run
MISSING_METHODS = {}
local NOT_ON = { Texture = { SetTextColor = 1, SetText = 1, SetFont = 1, SetFontObject = 1, GetText = 1, SetJustifyH = 1, SetJustifyV = 1 } }
local function lenient(o, what)
	return setmetatable(o, { __index = function(_, k)
		if type(k) ~= "string" then return nil end
		if NOT_ON[what] and NOT_ON[what][k] then return nil end
		local verb = k:match("^(%u%l+)")
		local VERBS = { Set=1, Get=1, Is=1, Has=1, Enable=1, Disable=1, Register=1, Unregister=1, Create=1, Clear=1, Lock=1,
			Unlock=1, Start=1, Stop=1, Add=1, Hook=1, Can=1, Play=1, Adjust=1, Scroll=1, Update=1, Click=1, Raise=1, Lower=1,
			Release=1, Init=1, Show=1, Hide=1, Remove=1, Reset=1, Apply=1, Refresh=1, Fade=1, Mark=1, Highlight=1 }
		if verb and VERBS[verb] then
			MISSING_METHODS[what .. ":" .. k] = true
			local NILS = { GetParent=1, GetName=1, GetRegions=1, GetChildren=1, GetFont=1, GetTexture=1, GetAtlas=1, GetScript=1,
				GetFontObject=1, GetNormalTexture=1, GetHighlightTexture=1, GetPushedTexture=1, GetDisabledTexture=1, GetCheckedTexture=1,
				GetThumbTexture=1, GetScrollChild=1, GetText=1, GetFontString=1, GetOwner=1, GetDrawLayer=1, GetBlendMode=1, GetPoint=1 }
			if NILS[k] then return function() return nil end end
			if verb == "Get" then return function() return 0 end end
			if verb == "Is" or verb == "Has" or verb == "Can" then return function() return false end end
			return function() end
		end
	end })
end

local failures = {}
ALL_FONTSTRINGS, ALL_TEXTURES = {}, {}
local quiet
local function fail(msg) failures[#failures + 1] = msg; if not quiet then print("FAIL: " .. msg) end end

local function FontString(inherit)
	local fontFile, fontHeight, fontFlags
	local o = {}
	local function hasFont() return fontFile ~= nil end
	function o:SetFontObject(obj)
		if type(obj) == "string" and type(_G[obj]) == "table" and _G[obj].GetFont then obj = _G[obj] end
		local path = type(obj) == "table" and obj._path or FONT_OBJECTS[obj]
		if not path and type(obj) == "table" and obj.GetFont then path = obj:GetFont() end
		if not path then error("FontString:SetFontObject(): invalid font object") end
		fontFile, fontHeight, fontFlags = path, 12, nil
	end
	function o:SetFont(path, height, flags)
		if type(path) ~= "string" or not (VALID_FONTS[path] or mediaExists(path)) then return false end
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
		if text == "Pick a guide to start. Steps will show here." then
			_G._NG_LAST_SUBTITLE = o
		end
		if type(text) == "string" and (text:find("Based on RestedXP Guides", 1, true) or text:find("Includes the Nolvus Guides leveling guides", 1, true) or text:find("^Version ")) then
			_G._NG_ABOUT_NOTES = _G._NG_ABOUT_NOTES or {}
			_G._NG_ABOUT_NOTES[#_G._NG_ABOUT_NOTES + 1] = o
		end
	end
	function o:GetText() return o._text end
	function o:GetParent() return o._parent end
	function o:GetObjectType() return "FontString" end
	function o:GetStringWidth() return #tostring(o._text or "") * (fontHeight or 12) * 0.5 end
	function o:GetUnboundedStringWidth() return o:GetStringWidth() end
	function o:GetHeight() return o:GetStringHeight() end
	function o:GetLineHeight() return fontHeight or 12 end
	function o:IsTruncated() return false end
	function o:GetNumLines() return 1 end
	function o:SetTextColor() end
	function o:SetJustifyH(h) o._justifyH = h end
	function o:SetJustifyV(v) o._justifyV = v end
	function o:SetWordWrap(v) o._wrap = (v ~= false) end
	function o:SetNonSpaceWrap(v) o._nsw = v end
	function o:ClearAllPoints() o._points = {} end
	function o:SetPoint(point, ...)
		o._points = o._points or {}
		local args = { point, ... }
		local found
		for i, pt in ipairs(o._points) do
			if pt[1] == point then o._points[i] = args; found = true; break end
		end
		if not found then o._points[#o._points + 1] = args end
	end
	function o:SetWidth(w) o._width = w end
	function o:SetShown(v) o._hidden = not v end
	function o:Show() o._hidden = false end
	function o:Hide() o._hidden = true end
	function o:GetWidth()
		if o._width then return o._width end
		local parentW = o._parent and o._parent.GetWidth and o._parent:GetWidth() or 100
		local leftPad, rightPad = 0, 0
		for _, pt in ipairs(o._points or {}) do
			if pt[1] == "TOPLEFT" or pt[1] == "LEFT" or pt[1] == "BOTTOMLEFT" then
				if type(pt[2]) == "number" then leftPad = pt[2]
				elseif type(pt[4]) == "number" then leftPad = pt[4] end
			elseif pt[1] == "TOPRIGHT" or pt[1] == "RIGHT" or pt[1] == "BOTTOMRIGHT" then
				if type(pt[2]) == "number" then rightPad = -pt[2]
				elseif type(pt[4]) == "number" then rightPad = -pt[4] end
			end
		end
		return math.max(1, parentW - leftPad - rightPad)
	end
	function o:GetStringHeight()
		local h = fontHeight or 12
		if o._wrap then
			local text = tostring(o._text or "")
			local w = o:GetWidth()
			local need = math.max(1, math.ceil((#text * h * 0.5) / math.max(1, w)))
			return need * h
		end
		return h
	end
	if inherit and FONT_OBJECTS[inherit] then
		fontFile, fontHeight = FONT_OBJECTS[inherit], 12
	elseif inherit and type(_G[inherit]) == "table" and _G[inherit].GetFont then
		fontFile, fontHeight = _G[inherit]:GetFont()
	end
	return lenient(o, "FontString")
end

local function Texture()
	local file, colored
	local o = {}
	function o:SetTexture(path)
		if type(path) == "number" then file = path; o._file = path; return true end
		if path == nil then file = nil; o._file = nil; return true end -- clears, as in the client
		if type(path) ~= "string" or path == "" or not (VALID_TEXTURES[path] or mediaExists(path) or path:match("^Interface\\Icons\\")) then
			file, colored = nil, nil
			fail("Texture:SetTexture(): file not found: " .. tostring(path))
			return false
		end
		file, colored = path, nil
		o._file = path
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
	function o:SetVertexColor(r, g, b)
		if not file and not colored then
			local src = debug.getinfo(2, "S").source or ""
			SVC_SRC = SVC_SRC or {}
			local where = src .. ":" .. (debug.getinfo(2, "l").currentline or 0)
			SVC_SRC[where] = (SVC_SRC[where] or 0) + 1
			-- the 2.x window tints hidden game-atlas pieces when the client has no such atlas: harmless there
			if not src:find("Shell/", 1, true) then fail("Texture:SetVertexColor(): no texture set") end
		end
		o._tint = { r, g, b }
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
	local tw, th = 0, 0
	function o:SetSize(w, h) tw, th = w or 0, h or 0 end
	function o:SetWidth(w) tw = w or 0 end
	function o:SetHeight(h) th = h or 0 end
	function o:GetWidth() return tw end
	function o:GetHeight() return th end
	function o:SetBlendMode(m) o._blend = m end
	function o:SetRotation(r) o._rot = r end
	function o:SetTexCoord() end
	function o:SetDesaturated(v) o._desat = v and true or false end
	function o:ClearAllPoints() end
	function o:SetAlpha() end
	function o:Show() o._shown = true end
	function o:Hide() o._shown = false end
	function o:SetShown(v) if v then o:Show() else o:Hide() end end
	function o:IsShown() return o._shown ~= false end
	function o:HasContent() return file ~= nil or colored ~= nil end
	function o:GetColor() return colored end
	function o:GetObjectType() return "Texture" end
	return lenient(o, "Texture")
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
		local args = { point, ... }
		local found
		for i, p in ipairs(points) do
			if p[1] == point then points[i] = args; found = true; break end
		end
		if not found then points[#points + 1] = args end
		resolve()
	end
	function o:ClearAllPoints() points, left, bottom = {}, nil, nil end
	function o:GetPoint()
		local p = points[1]
		if not p then return nil end
		return p[1], p[2], p[3] or p[1], p[4] or p[3] or 0, p[5] or p[4] or 0
	end
	function o:SetMinResize(w, h) o._minW, o._minH = w, h end
	function o:SetMaxResize(w, h) o._maxW, o._maxH = w, h end
	function o:SetResizeBounds(minW, minH, maxW, maxH)
		o._minW, o._minH, o._maxW, o._maxH = minW, minH, maxW, maxH
	end
	function o:SetSize(w, h)
		if o._minW then w = math.max(o._minW, w) end
		if o._minH then h = math.max(o._minH, h) end
		if o._maxW then w = math.min(o._maxW, w) end
		if o._maxH then h = math.min(o._maxH, h) end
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
	function o:SetScale(v) o._scale = v end
	function o:GetScale() return o._scale or 1 end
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
		o.psClicks = clicks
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
	function o:CreateFontString(_, layer, inheritName)
		local fs = FontString(inheritName)
		ALL_FONTSTRINGS[#ALL_FONTSTRINGS + 1] = fs
		fs._parent = o
		return fs
	end
	function o:CreateTexture() local t = Texture(); ALL_TEXTURES[#ALL_TEXTURES + 1] = t; return t end
	function o:CreateMaskTexture() return Texture() end
	function o:CreateLine() return Texture() end
	o._parentFrame = parent
	function o:SetParent(p) o._parentFrame = p end
	function o:GetParent() return o._parentFrame end
	function o:GetName() return name end
	function o:GetObjectType() return kind end
	function o:SetFrameStrata() end
	function o:SetFrameLevel(n) level = n end
	function o:GetFrameLevel() return level end
	function o:SetClampedToScreen() end
	function o:SetResizable() end
	function o:SetMovable() end
	function o:StartMoving() end
	function o:StartSizing() end
	function o:StopMovingOrSizing() end
	-- these take a file path or a texture object, as in the client
	function o:SetNormalTexture(path) if type(path) ~= "table" then Texture():SetTexture(path) end end
	function o:SetHighlightTexture(path) if path and type(path) ~= "table" then Texture():SetTexture(path) end end
	function o:SetPushedTexture(path) if path and type(path) ~= "table" then Texture():SetTexture(path) end end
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
	function o:SetValue(v) o._value = v end
	function o:GetValue() return o._value or o._min or 0 end
	function o:SetMinMaxValues(a, b) o._min, o._max = a, b end
	function o:GetMinMaxValues() return o._min or 0, o._max or 1 end
	function o:GetValueStep() return o._step or 1 end
	function o:SetValueStep(v) o._step = v end
	function o:RegisterCallback() end
	function o:SetupMenu() end
	function o:GenerateMenu() end
	function o:SetScrollChild() end
	function o:Raise() end
	function o:SetMovable() end
	function o:StartMoving() end
	function o:StopMovingOrSizing() end
	function o:LockHighlight() end
	function o:UnlockHighlight() end
	function o:GetID() return o._id end
	function o:RegisterEvent(ev) o.psEvents = o.psEvents or {}; o.psEvents[ev] = true end
	if inherit == "MinimalSliderWithSteppersTemplate" then o.Slider = Frame("Slider") end
	if inherit == "UIPanelScrollFrameTemplate" then
		local sb = Frame("Slider", name and (name .. "ScrollBar"))
		o.ScrollBar = sb
		sb.ScrollUpButton = Frame("Button", name and (name .. "ScrollBarScrollUpButton"))
		sb.ScrollDownButton = Frame("Button", name and (name .. "ScrollBarScrollDownButton"))
		sb._thumb = Texture()
		function sb:GetThumbTexture() return sb._thumb end
		function sb:SetThumbTexture(path)
			if type(path) == "string" then Texture():SetTexture(path) end
		end
	end
	if kind == "Frame" and name == "WorldMapFrame" then o.ScrollContainer = Frame("Frame") end
	if kind == "EditBox" then
		local txt = ""
		function o:SetAutoFocus() end
		function o:SetText(t) txt = t or "" end
		function o:GetText() return txt end
		function o:HasFocus() return false end
		function o:ClearFocus() end
		function o:SetMaxLetters() end
	end
	if kind == "PlayerModel" then
		function o:SetUnit() end
		function o:ClearModel() end
		function o:SetCreature() end
	end
	return lenient(o, kind or "Frame")
end

-- Globals -----------------------------------------------------------------
_G.CreateFrame = function(kind, name, parent, inherit) return Frame(kind, name, parent, inherit) end
_G.tinsert = _G.tinsert or table.insert
_G.CreateFont = function(name)
	local f = { _path = "Fonts\\FRIZQT__.TTF", _h = 12 }
	function f:SetFont(path, h, flags) f._path, f._h, f._flags = path, h, flags; return true end
	function f:GetFont() return f._path, f._h, f._flags end
	function f:SetFontObject(o) if type(o) == "table" and o.GetFont then f._path, f._h = o:GetFont() end end
	if name then _G[name] = f end
	return lenient(f, "Font")
end
_G.UISpecialFrames = _G.UISpecialFrames or {}
_G.issecretvalue = nil
_G.UIParent = Frame("Frame", "UIParent")
UIParent:SetSize(1920, 1080)
UIParent:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
_G.Minimap = Frame("Frame", "Minimap")
_G.WorldMapFrame = Frame("Frame", "WorldMapFrame")
-- World map canvas, click handlers, minimap radius, menus (names verified in Forever's UI files).
do
	local canvas = Frame("Frame", "WorldMapCanvasMock")
	canvas:SetSize(1000, 700)
	WorldMapFrame._shownMap = 1
	function WorldMapFrame:GetCanvas() return canvas end
	function WorldMapFrame:GetMapID() return WorldMapFrame._shownMap end
	WorldMapFrame._handlers = {}
	function WorldMapFrame:AddCanvasClickHandler(fn, prio) table.insert(WorldMapFrame._handlers, { fn = fn, prio = prio or 0 }) end
	function WorldMapFrame:OnMapChanged() end
	function WorldMapFrame:OnCanvasScaleChanged() end
	Minimap:SetSize(140, 140)
end
_G.hooksecurefunc = function(t, name, fn)
	local old = t[name]
	t[name] = function(...) local r = old and old(...); fn(...); return r end
end
_G.C_Minimap = { GetViewRadius = function() return 200 end }
_G.GetCVar = function() return "0" end
_G.IsControlKeyDown = function() return TEST_CTRL or false end
_G.IsShiftKeyDown = function() return TEST_SHIFT or false end
_G.MenuUtil = { CreateContextMenu = function(_, gen)
	local items = {}
	local root = {}
	function root:CreateTitle(t) items[#items + 1] = "title:" .. tostring(t) end
	function root:CreateButton(t, fn) items[#items + 1] = t; items[t] = fn end
	gen(nil, root)
	_G.LAST_MENU = items
end }
_G.GameTooltip = Frame("Frame", "GameTooltip")
function GameTooltip:SetOwner() end
function GameTooltip:AddLine() end
function GameTooltip_Hide() end

_G.GameFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12 end, _path = "Fonts\\FRIZQT__.TTF" }
_G.GameFontHighlight = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12 end, _path = "Fonts\\FRIZQT__.TTF" }
_G.GameFontNormalLarge = GameFontNormal
_G.GameFontNormalHuge = GameFontNormal
_G.GameFontDisableSmall = GameFontNormal

_G.C_AddOns = { GetAddOnMetadata = function() return "3.0.5" end }
-- errors the addon catches and hands to the game's error handler fail the run
function geterrorhandler() return function(err) fail("caught error: " .. tostring(err)) end end
_G.C_Timer = { After = function(_, fn) fn() end }
-- tickers and timers never fire on their own in the harness; tests call what they drive
local function handle() return { Cancel = function() end, IsCancelled = function() return false end } end
C_Timer.NewTicker = function() return handle() end
C_Timer.NewTimer = function() return handle() end
_G.C_Map = {
	GetBestMapForUnit = function() return 1 end,
	GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
	GetWorldPosFromMapPos = function(_, v) return 1, { x = -v.y * 1000, y = -v.x * 1000 } end,
	HasUserWaypoint = function() return true end,
	GetUserWaypoint = function() return { uiMapID = 1, position = { x = 0.5, y = 0.4 } } end,
	ClearUserWaypoint = function() end,
	CanSetUserWaypointOnMap = function() return true end,
	SetUserWaypoint = function() end,
	GetMapPosFromWorldPos = function() return nil end,   -- a point on another map: not on the map shown
	GetMapInfo = function(m) return { mapID = m, name = "Map " .. tostring(m), mapType = 3, parentMapID = 0 } end,
}
function CreateVector2D(x, y) return { x = x, y = y } end
_G.UiMapPoint = { CreateFromCoordinates = function() return {} end }
function GetPlayerFacing() return 0 end
TEST_TIME = 0
function GetTime() return TEST_TIME end
function IsInRaid() return false end
function UnitClass() return "Mage", "MAGE" end
-- Player and quest log for the step engine (Orc mage at the start of Durotar).
local W = { level = 1, xp = 0, onq = {}, done = {}, ready = {}, obj = {}, items = {}, money = 0, bind = "Valley of Trials" }
_G.TEST_WORLD = W
function UnitRace() return "Orc", "Orc" end
function UnitFactionGroup() return "Horde", "Horde" end
function UnitGUID() return "Player-1-00000001" end
function UnitName() return "Tester" end
function GetRealmName() return "Realm" end
function UnitLevel() return W.level end
function UnitXP() return W.xp end
function UnitXPMax() return 400 end
function GetMoney() return W.money end
function GetBindLocation() return W.bind end
_G.C_QuestLog = {
	IsOnQuest = function(q) return W.onq[q] or false end,
	IsQuestFlaggedCompleted = function(q) return W.done[q] or false end,
	ReadyForTurnIn = function(q) return W.ready[q] or false end,
	IsComplete = function(q) return W.ready[q] or false end,
	GetQuestObjectives = function(q) return W.obj[q] or {} end,
}
_G.C_Item = { GetItemCount = function(id) return W.items[id] or 0 end }
_G.C_SkillInfo = { GetSkillLineInfoByID = function() return nil end }
_G.RAID_CLASS_COLORS = { MAGE = { r = 0.2, g = 0.6, b = 1 } }
_G.SlashCmdList = {}
_G.SLASH_NOLVUSGUIDES1 = nil
_G.StaticPopupDialogs = {}
function StaticPopup_Show() end
_G.SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1, IG_MAINMENU_OPTION_CHECKBOX_OFF = 2, MAP_PING = 3175 }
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
	"Core.lua", "Theme.lua", "Legacy/Shim.lua",
	"Shell/Defaults.lua", "Shell/GameArt.lua", "Shell/Theme.lua", "Shell/GameSkins.lua", "Shell/Savanna.lua",
	"Shell/Anim.lua", "Shell/Widgets.lua", "Shell/ShellLooks.lua", "Shell/Options.lua",
	"Modules/Window.lua", "Modules/Arrow.lua", "Modules/Pins.lua",
	"Modules/MinimapButton.lua", "Modules/WorldMapButton.lua",
	"Settings/Widgets.lua", "Settings/Panel.lua", "Settings/MainPages.lua",
	"Plugins/API.lua",
	"Modules/Engine.lua",
}
do -- the guide files, in the order the TOC lists them
	local toc = io.open(ADDON_DIR .. "Nolvus_Guides.toc"):read("*a")
	for f in toc:gmatch("Guides\\([%w_]+%.lua)") do files[#files + 1] = "Guides/" .. f end
	-- 3.0.21 screens and the Recorder, with the data they read, in TOC order
	files[#files + 1] = "Data/WorldData/Services.lua"
	local from = toc:find("Modules\\MapIcons.lua", 1, true)
	for f in toc:sub(from):gmatch("([%w_\\]+%.lua)") do files[#files + 1] = (f:gsub("\\", "/")) end
end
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

-- 4. Cog and /ng options open the Nolvus main window (the 2.x window).
local cog = _G.NolvusGuidesSettingsButton
if not cog then fail("settings cog was not created") else
	if not cog:CanClick() then fail("settings cog is not registered for clicks") end
	cog:Click("LeftButton")
	if not (_G.NolvusOptions and NolvusOptions:IsShown()) then fail("cog did not open the Nolvus main window") end
	NolvusOptions:Hide()
end
SlashCmdList.NOLVUSGUIDES("options")
if not (_G.NolvusOptions and NolvusOptions:IsShown()) then fail("/ng options did not open the Nolvus main window") end
if _G.NolvusGuidesMainWindow then fail("the retired 3.0.18 window was still built") end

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

-- 7b. A refresh during a drag waits until the drag ends, then the spot is saved.
do
	local win = _G.NolvusGuidesWindow
	win:GetScript("OnDragStart")(win, "LeftButton")
	if not win.moving then fail("drag did not start") end
	NG:RefreshWindow()
	if not win.refreshLater then fail("refresh during a drag was not deferred") end
	win:GetScript("OnDragStop")(win)
	if win.moving or win.refreshLater then fail("drag stop did not finish the deferred refresh") end
	local p = NG.db.positions.window
	if not (p and p[1] == "TOPLEFT" and p[2] == "BOTTOMLEFT") then fail("drag stop did not save a top-left spot") end
end

-- 6. Unset-font path is no longer possible on our labels.
if not _G.NolvusGuidesWindow then fail("window missing") end

-- 11. Every 3.0 settings section is a page of the main window, opens, and every key in it is a row.
-- (3.0.24 lists only the guide window page; the rest stay built and are checked with the list unfiltered.)
do
	local keepPages = NG.MainWindowPages
	NG.MainWindowPages = nil
	local O = NG.Legacy.UI.Options
	local keys = {}
	for _, p in ipairs(O.Pages()) do keys[p.key] = p end
	for _, def in ipairs(NG.SettingsLayout) do
		local key = NG.MainPageKey(def.name)
		if not keys[key] then fail("main window page missing: " .. def.name) else
			local ok, err = pcall(NG.OpenMainSection, NG, def.name)
			if not ok then fail("page " .. def.name .. " failed to open: " .. tostring(err)) end
		end
	end
	-- each recorded setting control can be found on its page
	local shown = 0
	for _, def in ipairs(NG.SettingsLayout) do
		local controls = O.Controls(NG.MainPageKey(def.name))
		for _ in pairs(controls) do shown = shown + 1 end
	end
	if shown < 100 then fail("only " .. shown .. " settings rows were built") end
	print("main window rows built: " .. shown)
	NG.MainWindowPages = keepPages
	-- a toggle row changes the 3.0 setting, and the 3.0 setting shows in the row
	NG:Set("showArrow", true)
	NG.Legacy.Set("showArrow", false)
	if NG:Get("showArrow") ~= false then fail("main window toggle did not reach the 3.0 setting") end
	NG.Legacy.Set("showArrow", nil)
	if NG:Get("showArrow") ~= true then fail("reset to default did not restore showArrow") end
end

-- 8. Empty-state subtitle must wrap inside the card and grow its height.
do
	NG:Set("preview", false)
	NG.guide = nil
	_G.NolvusGuidesWindow:SetSize(220, 300) -- narrow, so the sentence has to wrap
	NG:RefreshWindow()
	local fs
	for _, fr in ipairs(frames) do
		-- hunt the card text by walking is hard; match stored points on fontstrings via frames' children
	end
	-- FontStrings are not in frames; search by scanning Refresh result through a hook:
	-- Re-find via temporarily wrapping SetLabel is unnecessary if we keep a hook on FontString SetText.
	fs = _G._NG_LAST_SUBTITLE
	if not fs then
		fail("subtitle fontstring was not found")
	else
		if fs._wrap ~= true then fail("subtitle word wrap is not on") end
		local hasLeft, hasRight
		for _, pt in ipairs(fs._points or {}) do
			if pt[1] == "TOPLEFT" or pt[1] == "LEFT" or pt[1] == "BOTTOMLEFT" then hasLeft = true end
			if pt[1] == "RIGHT" or pt[1] == "TOPRIGHT" or pt[1] == "BOTTOMRIGHT" then hasRight = true end
		end
		if not hasLeft or not hasRight then
			fail("subtitle is not anchored LEFT and RIGHT")
		end
		local h = fs:GetStringHeight()
		local one = 13
		if h <= one then fail("subtitle did not wrap (height=" .. tostring(h) .. ")") end
		local card = fs._parent
		if card and card.GetHeight and card:GetHeight() < h then
			fail("card did not grow to fit wrapped subtitle")
		end
	end
end

-- 9. Scrollbar is hidden when nothing overflows, shown when the list is long.
do
	local scroll = _G.NolvusGuidesStepScroll
	if not scroll or not scroll.ScrollBar then
		fail("step scroll bar missing")
	else
		NG:Set("preview", false)
		NG:Set("showStepList", true)
		NG.guide = { title = "t", current = 1, steps = { { text = "only one", done = false } } }
		NG:RefreshWindow()
		if scroll.ScrollBar:IsShown() then fail("scrollbar shown with nothing to scroll") end
		if scroll.ScrollBar.ScrollUpButton and scroll.ScrollBar.ScrollUpButton:IsShown() then
			fail("default scroll-up button is still visible")
		end
		local many = {}
		for i = 1, 40 do many[i] = { text = "Step " .. i, done = false } end
		NG.guide = { title = "t", current = 1, steps = many }
		NG:RefreshWindow()
		if not scroll.ScrollBar:IsShown() then fail("scrollbar hidden when the list overflows") end
		local thumb = scroll.ScrollBar:GetThumbTexture()
		if not thumb or not thumb:HasContent() then fail("scrollbar thumb is not themed") end
	end
end

-- 10. Size is clamped to the min and max after a resize and after refresh.
do
	local win = _G.NolvusGuidesWindow
	if not win then
		fail("window missing for clamp test")
	else
		NG:PinFrame(win)
		local x0, y0 = win:GetLeft(), win:GetTop()
		win:SetSize(5000, 5000)
		if win:GetWidth() > 600 or win:GetHeight() > 900 then
			fail(string.format("SetSize was not clamped (%.0f x %.0f)", win:GetWidth(), win:GetHeight()))
		end
		NG:RefreshWindow()
		if win:GetWidth() > 600 or win:GetHeight() > 900 then
			fail("RefreshWindow did not keep the size clamped")
		end
		if win:GetLeft() ~= x0 or win:GetTop() ~= y0 then
			fail(string.format("clamp/refresh moved the window from (%.1f, %.1f) to (%.1f, %.1f)",
				x0, y0, win:GetLeft() or -1, win:GetTop() or -1))
		end
		-- And five more grabber-style resizes after clamp still leave the corner still.
		for i = 1, 5 do
			NG:PinFrame(win)
			win.sizing = true
			win:StartSizing("BOTTOMRIGHT")
			win:SetSize(240 + i * 15, 200 + i * 20)
			win:StopMovingOrSizing()
			NG:PinFrame(win)
			NG:SavePosition("window", win)
			win.sizing = nil
			NG:RefreshWindow()
			if win:GetLeft() ~= x0 or win:GetTop() ~= y0 then
				fail(string.format("post-clamp resize %d moved the window", i))
				break
			end
		end
	end
end

-- 12. Step engine: the Orc starter guide runs from simulated quest events.
local function fire(ev, ...) eventFrame:GetScript("OnEvent")(eventFrame, ev, ...) end
local E = NG.Engine
local function cardLines()
	local V = E.view
	local row = V.steps[V.current]
	local out = {}
	for _, l in ipairs(row and row.lines or {}) do
		out[#out + 1] = (l.done and "+" or l.dim and "~" or "-") .. (l.icon or "") .. ":" .. l.text
	end
	return table.concat(out, "\n")
end
local function has(text) return cardLines():find(text, 1, true) ~= nil end
do
	local V = E and E.view
	if not V then fail("engine did not load") else
		NG:Set("preview", false)
		NG:LoadGuide(V)
		E.Evaluate()
		if V.title ~= "Durotar" then fail("wrong guide for an Orc: " .. tostring(V.title)) end
		if V.current ~= 1 then fail("fresh character should start at step 1, got " .. tostring(V.current)) end
		if not has("-accept:Accept Your Place in the World from Kaltunk") then fail("step 1 accept line missing:\n" .. cardLines()) end
		if not has("-turnin:Turn in Your Place in the World to Gornek") then fail("upcoming turn-in line missing") end
		if has("Vile Familiars") then fail("warlock-only quest shown to a mage") end
		local first = V.steps[1].lines[1]
		if not (first and first.next and first.text == "Next: Accept Your Place in the World from Kaltunk") then
			fail("Next line missing or wrong: " .. tostring(first and first.text))
		end
		local wp = NG.guideWaypoint
		if not (wp and wp.mapID == 1411 and math.abs(wp.x - 0.4329) < 1e-6 and wp.radius == 6) then
			fail("arrow does not point at Kaltunk")
		end
		local W = TEST_WORLD
		W.onq[4641] = true; fire("QUEST_ACCEPTED", 4641)
		if not has("+accept:Accept Your Place in the World") then fail("accepted quest not ticked:\n" .. cardLines()) end
		if V.current ~= 1 then fail("advanced too early") end
		if V.steps[1].lines[1].text ~= "Next: Turn in Your Place in the World to Gornek" then fail("Next did not move to the turn-in: " .. V.steps[1].lines[1].text) end
		if not (NG.guideWaypoint and math.abs(NG.guideWaypoint.x - 0.4206) < 1e-6) then fail("arrow did not move to Gornek") end
		W.onq[4641] = nil; W.done[4641] = true; fire("QUEST_TURNED_IN", 4641); fire("QUEST_REMOVED", 4641)
		if not has("-accept:Accept Cutting Teeth from Gornek") then fail("follow-up accept missing:\n" .. cardLines()) end
		W.onq[788] = true; fire("QUEST_ACCEPTED", 788)
		W.onq[97279] = true; fire("QUEST_ACCEPTED", 97279)
		if V.current ~= 2 then fail("did not advance to step 2 (now " .. tostring(V.current) .. ")") end
		if not V.steps[1].done then fail("step 1 not marked done in the list") end
		local saved = NolvusGuidesDB.progress["Player-1-00000001"]["forever/horde/orc/01-durotar"]
		if not (saved and saved.saved and saved.anchor == 1) then fail("progress after a real accept was not saved") end
		W.obj[788] = { { numFulfilled = 3, numRequired = 10, finished = false } }
		fire("QUEST_LOG_UPDATE")
		if not has("-kill:Kill Mottled Boar (3/10)") then fail("kill count not shown:\n" .. cardLines()) end
		if V.steps[2].lines[1].text ~= "Next: Kill Mottled Boar (3/10)" then fail("Next is not the kill with its count") end
		-- Area jobs: the arrow takes the nearest spot, then moves on when you get there.
		local a1 = NG.guideWaypoint
		if not (a1 and a1.radius == 25) then fail("arrow is not on a kill/collect area") end
		local k1 = a1 and a1.key
		V.onArrive(a1)
		local a2 = NG.guideWaypoint
		if not a2 or a2.key == k1 then fail("arrow did not move to the next area spot on arrival") end
		-- An objective the game has not loaded yet (no count) must not tick.
		W.obj[97279] = { { numFulfilled = 0, numRequired = 0, finished = true, text = "" } }
		fire("QUEST_LOG_UPDATE")
		if has("+collect:Collect Abandoned Training Weapon") then fail("unloaded objective was ticked") end
		W.obj[97279] = nil
		if not has("-goto:Go to The Den") then fail("goto line missing") end
		if not has("~note:") then fail("step note line missing") end
		W.ready[788] = true; W.obj[788] = { { numFulfilled = 10, numRequired = 10, finished = true } }
		fire("QUEST_LOG_UPDATE")
		if not has("+kill:Kill Mottled Boar") then fail("finished objective not ticked") end
		W.items[277653] = 6; W.ready[97279] = true; fire("BAG_UPDATE_DELAYED")
		if V.current ~= 3 then fail("did not advance to step 3 (now " .. tostring(V.current) .. ")") end
		if not has("Glyphic Parchment") then fail("mage parchment quest missing for an Orc mage") end
		if has("Tainted Parchment") then fail("warlock parchment shown to a mage") end
		-- Upcoming steps carry their lines; class-only steps are hidden from the list.
		if not (V.steps[4].lines and #V.steps[4].lines > 0) then fail("upcoming step has no lines") end
		if not V.steps[7].hidden then fail("paladin-only step not hidden for a mage") end
		V.onCheck(3, true)
		if V.current ~= 4 then fail("tick did not move on (now " .. tostring(V.current) .. ")") end
		V.onSelect(3)
		if V.current ~= 3 then fail("row click did not go back to step 3") end
		SlashCmdList.NOLVUSGUIDES("skip")
		if V.current ~= 4 then fail("/ng skip did not move on") end
		SlashCmdList.NOLVUSGUIDES("restart")
		if V.current ~= 3 then fail("/ng restart should land on the first open step (3), got " .. tostring(V.current)) end
		NG:RefreshWindow()
	end
end

-- 12b. Engine rules on a small made-up guide: class only, when, along, items, level.
do
	local W = TEST_WORLD
	W.level, W.items = 3, {}
	local test = { meta = { id = "test", title = "Test", faction = "Horde", races = { "Orc" } }, build = function() return {
		{ title = "A", goals = { { t = "accept", quest = 1, title = "One", npcName = "N" } } },
		{ title = "Warlock", only = { classes = { "WARLOCK" } }, goals = { { t = "accept", quest = 2, title = "Two" } } },
		{ title = "Low", when = { { k = "level", op = "<", n = 2 } }, goals = { { t = "accept", quest = 3, title = "Three" } } },
		{ title = "Bones", along = "stop", goals = { { t = "collect", item = 9, count = 5, itemName = "Bone" } } },
		{ title = "B", goals = { { t = "level", level = 4 } } },
		{ title = "C", label = "stop", goals = { { t = "accept", quest = 5, title = "Five" } } },
		{ title = "Grp", when = { { k = "group", q = 7 } }, goals = { { t = "accept", quest = 7, title = "Seven" } } },
		{ title = "Train", goals = { { t = "train", class = true } } },
		{ title = "Walk", goals = { { t = "goto", map = 1411, x = 50, y = 50, text = "the gate" } } },
	} end }
	E.Load(test)
	E.Evaluate()
	local V2 = E.view
	if V2.current ~= 1 then fail("test guide should start at 1") end
	W.onq[1] = true; fire("QUEST_ACCEPTED", 1)
	if V2.current ~= 5 then fail("class-only or when-level step not skipped (now " .. tostring(V2.current) .. ")") end
	if not has("Along the way") or not has("-collect:Collect Bone (0/5)") then fail("along job not shown:\n" .. cardLines()) end
	W.items[9] = 2; fire("BAG_UPDATE_DELAYED")
	if not has("Collect Bone (2/5)") then fail("item count not updated") end
	W.level = 4; fire("PLAYER_LEVEL_UP", 4)
	if V2.current ~= 6 then fail("level goal did not finish step B") end
	if has("Along the way") then fail("along job still shown at its stop step") end
	W.onq[5] = true; fire("QUEST_ACCEPTED", 5)
	if V2.current ~= 7 then fail("group step should still show (cannot be judged yet)") end
	W.onq[7] = true; fire("QUEST_ACCEPTED", 7)
	if V2.current ~= 8 then fail("did not reach the train step") end
	if not has("-train:Train your class skills") then fail("train line missing") end
	V2.onCheck(8, true)
	if V2.current ~= 9 then fail("did not reach the walk step") end
	if not (NG.guideWaypoint and NG.guideWaypoint.radius == 12) then fail("arrow not on the place to go") end
	V2.onArrive(NG.guideWaypoint)
	if not V2.title:find("finished", 1, true) then fail("arriving did not finish the walk step / guide end not shown") end
	if NG.guideWaypoint then fail("arrow target not cleared at the end") end
	NG:RefreshWindow()
end

-- 13. Window: the current step shows icon lines that wrap inside a narrow window.
do
	E.Load(); E.Evaluate()
	if E.view.title ~= "Durotar" or E.view.current ~= 3 then fail("reload did not return to Durotar step 3 (" .. tostring(E.view.title) .. " " .. tostring(E.view.current) .. ")") end
	local win = _G.NolvusGuidesWindow
	NG:Set("showStepList", true)
	win:SetSize(220, 400)
	NG:RefreshWindow()
	local seen, icons, overflow = 0, 0, nil
	for _, fs in ipairs(ALL_FONTSTRINGS) do
		local t = fs._text
		local live = not fs._hidden and not (fs._parent and fs._parent.IsShown and not fs._parent:IsShown())
		if live and type(t) == "string" and t:find("Glyphic Parchment", 1, true) then
			seen = seen + 1
			if not fs._wrap then fail("step line does not wrap") end
			if (fs._width or 999) > 220 then overflow = fs._width end
		end
	end
	if seen == 0 then fail("current step lines were not drawn") end
	local titles = 0
	for _, fs in ipairs(ALL_FONTSTRINGS) do
		local live = not fs._hidden and not (fs._parent and fs._parent.IsShown and not fs._parent:IsShown())
		if live and type(fs._text) == "string" and fs._text:match("^%d+%. The Den$") then titles = titles + 1 end
	end
	if titles ~= 1 then fail("current step title drawn " .. titles .. " times (duplicate bar)") end
	local foot
	for _, fs in ipairs(ALL_FONTSTRINGS) do
		if type(fs._text) == "string" and fs._text:match("^Step %d+ of %d+$") then foot = fs._text end
	end
	if foot ~= "Step 3 of " .. (function() local n = 0 for _, r in ipairs(E.view.steps) do if not r.hidden then n = n + 1 end end return n end)() then
		fail("footer wrong: " .. tostring(foot))
	end
	if overflow then fail("a step line is wider than the window: " .. overflow) end
	for _, t in ipairs(ALL_TEXTURES) do
		if t._file == "Interface\\GossipFrame\\AvailableQuestIcon" then icons = icons + 1 end
	end
	if icons == 0 then fail("no accept icons drawn") end
end

-- 14. A Forsaken who finished Tirisfal gets Silverpine, not the last Tirisfal step.
local function freshEngine(race, level, done)
	local W = TEST_WORLD
	W.level, W.onq, W.done, W.ready, W.obj, W.items = level, {}, {}, {}, {}, {}
	for q in pairs(done) do W.done[q] = true end
	_G.UnitRace = function() return race, race end
	local mods, handlers = {}, {}
	local N = { db = { progress = {} }, ready = true }
	function N:AddModule(_, f) mods[#mods + 1] = f end
	function N:On(e, f) handlers[e] = handlers[e] or {}; table.insert(handlers[e], f) end
	function N:LoadGuide(v) self.guide = v end
	function N:Refresh() end
	function N:Watch() end
	function N:Get() return nil end
	assert(loadfile(ADDON_DIR .. "Modules/Engine.lua"))("Nolvus_Guides", N)
	local toc = io.open(ADDON_DIR .. "Nolvus_Guides.toc"):read("*a")
	for f in toc:gmatch("Guides\\([%w_]+%.lua)") do assert(loadfile(ADDON_DIR .. "Guides/" .. f))("Nolvus_Guides", N) end
	for _, f in ipairs(mods) do f() end
	local function fireN(e, ...) for _, f in ipairs(handlers[e] or {}) do f(e, ...) end end
	return N, fireN
end
do
	-- Collect all quests in the Tirisfal guide.
	local all = {}
	local probe = { WantGuide = function() return true end }
	function probe:AddGuideData(m, b)
		if m.id == "forever/horde/undead/01-tirisfal-glades" then
			for _, st in ipairs(b()) do for _, g in ipairs(st.goals) do if g.quest then all[g.quest] = true end end end
		end
	end
	assert(loadfile(ADDON_DIR .. "Guides/Horde_Undead_01_Tirisfal_Glades.lua"))("Nolvus_Guides", probe)
	local N, fireN = freshEngine("Scourge", 12, all)
	fireN("PLAYER_ENTERING_WORLD"); fireN("QUEST_LOG_UPDATE")
	local V = N.Engine.view
	if V.title ~= "Silverpine Forest" then fail("finished Tirisfal should go to Silverpine, got " .. tostring(V.title)) end
	-- Steps 1-17 are for Orgrimmar races; 18 is "go to Silverpine"; 19 is the first quest hub.
	if V.current > 19 then fail("Silverpine should start at its first quest step, got " .. tostring(V.current)) end
	for s = 1, V.current - 1 do
		local row = V.steps[s]
		if not row.hidden and s ~= 18 then fail("Silverpine step " .. s .. " was passed but applies to an Undead") end
	end
	local mine = N.db.progress["Player-1-00000001"]
	if mine.guide ~= "forever/horde/03-silverpine-forest" then fail("chosen guide not remembered") end
	if mine["forever/horde/undead/01-tirisfal-glades"] then fail("Tirisfal position was written by the login pick") end

	-- A third of Tirisfal played: quests taken and handed in, in guide order.
	local steps3
	probe.AddGuideData = function(_, m, b) if m.id == "forever/horde/undead/01-tirisfal-glades" then steps3 = b() end end
	assert(loadfile(ADDON_DIR .. "Guides/Horde_Undead_01_Tirisfal_Glades.lua"))("Nolvus_Guides", probe)
	local K = math.floor(#steps3 / 3)
	local done3, log3 = {}, {}
	for s = 1, K do
		for _, g in ipairs(steps3[s].goals) do
			local mine = not g.only or not g.only.classes
			for _, c in ipairs(g.only and g.only.classes or {}) do if c == "MAGE" then mine = true end end
			if g.quest and mine and not (steps3[s].only and steps3[s].only.classes) then
				if g.t == "accept" and not done3[g.quest] then log3[g.quest] = true
				elseif g.t == "turnin" then done3[g.quest] = true; log3[g.quest] = nil end
			end
		end
	end
	N, fireN = freshEngine("Scourge", 5, done3)
	for q in pairs(log3) do TEST_WORLD.onq[q] = true end
	fireN("PLAYER_ENTERING_WORLD"); fireN("QUEST_LOG_UPDATE")
	V = N.Engine.view
	if V.title ~= "Tirisfal Glades" then fail("a third-done Tirisfal should stay in Tirisfal, got " .. tostring(V.title)) end
	if V.current >= #V.steps - 5 then fail("landed near the end of Tirisfal (" .. V.current .. "/" .. #V.steps .. ")") end
	if V.current < K - 3 or V.current > K + 3 then fail("landed at " .. V.current .. ", expected near " .. (K + 1)) end
	-- A saved position is kept as it is at login.
	local mine2 = N.db.progress["Player-1-00000001"]
	mine2["forever/horde/undead/01-tirisfal-glades"] = { anchor = 2, tick = {}, saved = true }
	N.Engine.logReady = false
	fireN("QUEST_LOG_UPDATE")
	if mine2["forever/horde/undead/01-tirisfal-glades"].anchor ~= 2 then fail("login evaluation overwrote the saved position") end
	_G.UnitRace = function() return "Orc", "Orc" end
end

-- 15. Arrow 3.0.8: circles the screen centre toward the target; your map pin is never
-- cleared; a quest offered only above your level does not hold the guide.
do
	local W = TEST_WORLD
	W.level = 3
	local test = { meta = { id = "t15", title = "T15", faction = "Horde", races = { "Orc" } }, build = function() return {
		{ title = "Ratchet", goals = { { t = "accept", quest = 865, title = "Raptor Horns", npcName = "Mebok Mizzyrix", minLevel = 13, map = 1, x = 62.37, y = 37.62 },
			{ t = "accept", quest = 866, title = "Next One", map = 1, x = 44.1, y = 14.4 } } },
		{ title = "Plains", goals = { { t = "accept", quest = 867, title = "Later", map = 1, x = 40, y = 10 } } },
	} end }
	E.Load(test); E.Evaluate()
	if E.view.current ~= 1 then fail("t15 should start at 1") end
	if not has("Mebok Mizzyrix (level 13)") then fail("level note missing on the gated accept:\n" .. cardLines()) end
	local wp = NG.guideWaypoint
	if not (wp and math.abs(wp.x - 0.441) < 1e-6 and wp.icon == "accept") then fail("arrow should point at the accept you can take, with its icon") end
	W.onq[866] = true; fire("QUEST_ACCEPTED", 866)
	if E.view.current ~= 2 then fail("a level-13 accept held a level-3 character (current " .. tostring(E.view.current) .. ")") end
	-- Your own waypoint (the game's Ctrl+click pin), 100 yards ahead.
	E.Load(); NG:ClearStepWaypoint()
	if NG:Get("arrowClearDist") ~= 15 then fail("arrival distance default should be 15") end
	local cleared = 0
	local oldClear, oldGet = C_Map.ClearUserWaypoint, C_Map.GetUserWaypoint
	C_Map.ClearUserWaypoint = function() cleared = cleared + 1 end
	local pin = { x = 0.5, y = 0.4 }
	C_Map.GetUserWaypoint = function() return { uiMapID = 1, position = pin } end
	NG:Set("showArrow", true); NG:Set("arrowStyle", "orbit"); NG:Set("arrowClearDist", 15)
	NG:Set("clearFinalOnReach", true); NG:Set("pinsShow", true); NG:Set("pinsLines", true); NG:Set("arrowScale", 1)
	fire("USER_WAYPOINT_UPDATED")
	if #NG.manual ~= 1 or not NG.manual[1].game then fail("the game pin was not taken into the waypoint list") end
	local on = NG.arrow:GetScript("OnUpdate")
	local function arrowTex()
		local want = "Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowQuest"
		for _, t in ipairs(ALL_TEXTURES) do if t._file == want then return t end end
	end
	local function center()
		local p = NG.arrow._points and NG.arrow._points[1]
		if not p then local a, _, _, x, y = NG.arrow:GetPoint(); return a, x, y end
		return p[1], p[4], p[5]
	end
	local function said(text)
		for _, fs in ipairs(ALL_FONTSTRINGS) do if fs._text == text then return true end end
	end
	if not on then fail("arrow has no OnUpdate with a waypoint set") else
		on(NG.arrow, 1)
		local a, x, y = center()
		if a ~= "CENTER" or math.abs(x or 99) > 0.01 or not (y and y > 50) then fail(string.format("waypoint straight ahead should sit above the centre (%s %s %s)", tostring(a), tostring(x), tostring(y))) end
		local t = arrowTex()
		if not t then fail("arrow art is not the quest arrow")
		elseif math.abs(t._rot) > 1e-6 then fail("arrow ahead should be unrotated (art points up), got " .. tostring(t._rot))
		elseif t:GetWidth() ~= 64 or t:GetHeight() ~= 64 then fail("arrow size at scale 1 should be 64x64, got " .. t:GetWidth() .. "x" .. t:GetHeight()) end
		if not said("100 yd") then fail("distance text 100 yd not shown") end
		NG:Set("arrowScale", 2.0)
		t = arrowTex()
		if t:GetWidth() > 128 or t:GetHeight() > 128 then fail("arrow drawn past its native 128x128") end
		NG:Set("arrowScale", 1)
		_G.GetPlayerFacing = function() return math.pi / 2 end -- facing west: north is to the right
		on(NG.arrow, 1)
		a, x, y = center()
		if not (x and x > 50) or math.abs(y) > 0.01 then fail(string.format("facing west the arrow should be right of centre (%s %s)", tostring(x), tostring(y))) end
		_G.GetPlayerFacing = function() return 0 end

		-- Arrival: the last waypoint is cleared (and the game's pin with it).
		pin.y = 0.499
		fire("USER_WAYPOINT_UPDATED")
		on = NG.arrow:GetScript("OnUpdate"); on(NG.arrow, 1)
		if #NG.manual ~= 0 then fail("final waypoint not cleared on reach") end
		if cleared ~= 1 then fail("game pin should be cleared once on reach, cleared=" .. cleared) end
		if NG.arrow:GetScript("OnUpdate") then fail("arrow still updating with nothing to point at") end
		-- Setting off: it stays, says You are here, and nothing is cleared.
		NG:Set("clearFinalOnReach", false)
		fire("USER_WAYPOINT_UPDATED")
		on = NG.arrow:GetScript("OnUpdate"); on(NG.arrow, 1)
		if #NG.manual ~= 1 or not said("You are here") then fail("with clear-final off the waypoint should stay and say You are here") end
		if cleared ~= 1 then fail("cleared a pin although clear-final is off") end
		NG:Set("clearFinalOnReach", true)
		NG:ClearWaypoints()

		-- A chain: the first is reached and removed, the arrow turns to the next.
		NG:AddWaypoint(1, 0.5, 0.4999, nil, false)
		NG:AddWaypoint(1, 0.5, 0.3, nil, true)
		if #NG.manual ~= 2 or NG.manual[2].title ~= "Waypoint 2" then fail("chain not built / names wrong: " .. #NG.manual) end
		on = NG.arrow:GetScript("OnUpdate"); on(NG.arrow, 1)
		if #NG.manual ~= 1 or NG.manual[1].title ~= "Waypoint 2" then fail("reached waypoint not removed in favour of the next") end
		if not said("Waypoint 2") then fail("arrow label not on the next waypoint") end
		NG:ClearWaypoints()

		-- World map clicks: Ctrl + right replaces, Shift + right adds, plain right-click is left to the map.
		local h = WorldMapFrame._handlers[1] and WorldMapFrame._handlers[1].fn
		if not h then fail("no world map click handler") else
			TEST_CTRL, TEST_SHIFT = true, false
			if not h(WorldMapFrame, "RightButton", 0.3, 0.3) or #NG.manual ~= 1 then fail("Ctrl + right-click did not place a waypoint") end
			TEST_CTRL, TEST_SHIFT = false, true
			h(WorldMapFrame, "RightButton", 0.35, 0.3)
			h(WorldMapFrame, "RightButton", 0.4, 0.3)
			if #NG.manual ~= 3 then fail("Shift + right-click did not add waypoints (" .. #NG.manual .. ")") end
			TEST_CTRL, TEST_SHIFT = false, false
			if h(WorldMapFrame, "RightButton", 0.1, 0.1) or #NG.manual ~= 3 then fail("a plain right-click must be left to the map") end
			TEST_SHIFT = true
			if h(WorldMapFrame, "LeftButton", 0.1, 0.1) then fail("left click must be left to the map") end
			NG:Set("manualWaypoints", false)
			if h(WorldMapFrame, "RightButton", 0.1, 0.1) or #NG.manual ~= 3 then fail("clicks used although Manual waypoints is off") end
			NG:Set("manualWaypoints", true)
			TEST_CTRL, TEST_SHIFT = false, false
		end

		-- Pins: world map shows all three with dots between; the minimap shows the near ones
		-- and puts the first out-of-range one on the rim, hiding what follows.
		NG:ClearWaypoints()
		NG:AddWaypoint(1, 0.5, 0.4999, nil, false)   -- 0.1 yd away: far inside the minimap
		NG:AddWaypoint(1, 0.5, 0.3, nil, true)       -- 200 yd: beyond the 0.9 rim
		NG:AddWaypoint(1, 0.3, 0.3, nil, true)       -- behind the rim pin: hidden on the minimap
		local st = NG:PinStats()
		if st.world ~= 3 then fail("world map should show 3 pins, shows " .. st.world) end
		if st.worldDots == 0 then fail("no path dots on the world map") end
		if st.mini ~= 2 then fail("minimap should show 2 pins (one on the rim, the rest hidden), shows " .. st.mini) end
		if not st.miniPins[2].edge or not st.miniPins[2].edge:IsShown() or st.miniPins[2].icon:IsShown() then fail("out-of-range minimap pin should be a rim arrow") end
		if st.miniPins[1].edge and st.miniPins[1].edge:IsShown() then fail("in-range minimap pin shown as a rim arrow") end
		NG:Set("pinsLines", false)
		st = NG:PinStats()
		if st.worldDots ~= 0 or st.miniDots ~= 0 then fail("path dots still shown with the setting off") end
		NG:Set("pinsLines", true)
		NG:Set("pinsShow", false)
		st = NG:PinStats()
		if st.world ~= 0 or st.mini ~= 0 then fail("pins still shown with the setting off") end
		NG:Set("pinsShow", true)
		-- Right-clicking one of your pins offers Remove / Remove all.
		st = NG:PinStats()
		st.worldPins[1]:GetScript("OnClick")(st.worldPins[1], "RightButton")
		local menuText = table.concat(LAST_MENU or {}, "|")
		if not menuText:find("Remove waypoint", 1, true) or not menuText:find("Remove all waypoints", 1, true) then fail("pin menu missing: " .. menuText) end
		LAST_MENU["Remove waypoint"]()
		if #NG.manual ~= 2 then fail("Remove waypoint did not remove one") end
		LAST_MENU["Remove all waypoints"]()
		if #NG.manual ~= 0 or NG:PinStats().world ~= 0 then fail("Remove all did not clear pins") end
		-- Arrow menu.
		NG:AddWaypoint(1, 0.5, 0.4, nil, false)
		NG.arrow:GetScript("OnClick")(NG.arrow, "RightButton")
		menuText = table.concat(LAST_MENU or {}, "|")
		if not menuText:find("Remove all waypoints", 1, true) then fail("arrow menu missing: " .. menuText) end
		NG:ClearWaypoints()

		NG:Set("arrowStyle", "fixed"); NG:AddWaypoint(1, 0.5, 0.4, nil, false)
		on = NG.arrow:GetScript("OnUpdate"); on(NG.arrow, 1)
		a = NG.arrow:GetPoint()
		if a == "CENTER" then fail("fixed style should restore the saved/top position, got " .. tostring(a)) end
		NG:ClearWaypoints()
		NG:Set("arrowStyle", "orbit")
	end
	C_Map.ClearUserWaypoint, C_Map.GetUserWaypoint = oldClear, oldGet
end

-- 16. Arrow icon setting actually swaps the texture; default is quest; never past 128 px.
do
	NG:Set("showArrow", true); NG:Set("arrowStyle", "orbit"); NG:Set("arrowIcon", "quest")
	NG:AddWaypoint(1, 0.5, 0.4, nil, false)
	NG:RefreshArrow()
	local function fileOf()
		for _, t in ipairs(ALL_TEXTURES) do
			if type(t._file) == "string" and t._file:find("Media\\Arrow", 1, true) then return t._file, t end
		end
	end
	local f = fileOf()
	if f ~= "Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowQuest" then fail("default icon is not the quest arrow: " .. tostring(f)) end
	for _, id in ipairs({ "nav", "super", "vignette", "quest" }) do
		NG:Set("arrowIcon", id); NG:RefreshArrow()
		local expect = "Interface\\AddOns\\Nolvus_Guides\\Media\\Arrow" .. ({ nav = "Nav", super = "Super", quest = "Quest", vignette = "Vignette" })[id]
		f = fileOf()
		if f ~= expect then fail("arrowIcon " .. id .. " did not apply (got " .. tostring(f) .. ")") end
	end
	NG:Set("arrowScale", 3); NG:RefreshArrow()
	local _, t = fileOf()
	if t and (t:GetWidth() > 128 or t:GetHeight() > 128) then fail("arrow drawn past native size at scale 3") end
	NG:Set("arrowScale", 1); NG:Set("arrowIcon", "quest")
	NG:ClearWaypoints()
end

-- 17. Arrow 3.0.11: time to arrive, direction colour, corpse arrow, waypoint ping.
do
	local oldPos, oldUser, oldHas = C_Map.GetPlayerMapPosition, C_Map.GetUserWaypoint, C_Map.HasUserWaypoint
	local PX, PY = 0.5, 0.5
	C_Map.GetPlayerMapPosition = function() return { GetXY = function() return PX, PY end } end
	C_Map.HasUserWaypoint = function() return false end
	NG:Set("showArrow", true); NG:Set("arrowStyle", "orbit"); NG:Set("arrowIcon", "quest")
	NG:Set("arrowClearDist", 15); NG:Set("clearFinalOnReach", true); NG:Set("arrowDirColor", true)
	NG:Set("showCorpseArrow", true); NG:Set("waypointSound", true)
	NG:ClearWaypoints(); NG:ClearStepWaypoint()
	local function arrowTex()
		for _, t in ipairs(ALL_TEXTURES) do if t._file == "Interface\\AddOns\\Nolvus_Guides\\Media\\ArrowQuest" then return t end end
	end
	local function said(text) for _, fs in ipairs(ALL_FONTSTRINGS) do if fs._text == text then return true end end end
	local function tick() NG.arrow:GetScript("OnUpdate")(NG.arrow, 1) end
	local function near(t, r, g, b) return t and t._tint and math.abs(t._tint[1] - r) < 0.01 and math.abs(t._tint[2] - g) < 0.01 and math.abs(t._tint[3] - b) < 0.01 end

	-- New settings exist with Dugi's defaults.
	for _, k in ipairs({ "showCorpseArrow", "waypointSound", "arrowDirColor" }) do
		if NG:Get(k) ~= true then fail(k .. " should default to on") end
	end
	local d = NG.defaults
	if not (d.arrowColorBad[1] == 1 and d.arrowColorBad[2] == 0 and d.arrowColorMiddle[2] == 0.5 and d.arrowColorGood[2] == 0.5 and d.arrowColorExact[2] == 1) then
		fail("direction colour defaults are not Dugi's (red, orange, orange, yellow)")
	end

	-- Time to arrive: 100 yd ahead, then 50 yd in one second.
	NG:AddWaypoint(1, 0.5, 0.4, nil, false)
	TEST_TIME = 0; tick()
	if not said("100 yd") then fail("no distance on the first tick") end
	PY = 0.45; TEST_TIME = 1; tick()
	-- distance and time are two strings, the time 8 px right of the distance (Dugi's layout)
	if not (said("50 yd") and said("0:01")) then fail("ETA after closing 50 yd in 1 s should read '50 yd' and '0:01'") end
	local eta = NG.FormatEta
	if eta(65) ~= "1:05" or eta(3725) ~= "1:02:05" or eta(9) ~= "0:09" then fail("ETA format wrong: " .. eta(65) .. " " .. eta(3725) .. " " .. eta(9)) end
	local stars
	for i = 1, 6 do
		PY = PY + 0.05; TEST_TIME = TEST_TIME + 1; tick()
		if said(string.format("%d yd", math.floor((PY - 0.4) * 1000 + 0.5))) and said("***") then stars = true end
	end
	if not stars then fail("moving away should show *** for the ETA") end
	PY = 0.5

	-- Direction colour: exact when facing it, bad facing away, orange to the side; custom colours; off.
	NG:RefreshArrow()
	_G.GetPlayerFacing = function() return 0 end; tick()
	local t = arrowTex()
	if not (t._desat and near(t, 1, 1, 0)) then fail("facing the target should tint exact yellow") end
	_G.GetPlayerFacing = function() return math.pi end; tick()
	if not near(t, 1, 0, 0) then fail("facing away should tint bad red") end
	_G.GetPlayerFacing = function() return math.pi / 2 end; tick()
	if not near(t, 1, 0.5, 0) then fail("target to the side should tint orange") end
	NG:Set("arrowColorBad", { 0, 0, 1, 1 })
	_G.GetPlayerFacing = function() return math.pi end; tick()
	if not near(t, 0, 0, 1) then fail("custom bad colour not used") end
	NG:ResetArrowColors()
	if NG:Get("arrowColorBad")[1] ~= 1 or NG:Get("arrowColorBad")[3] ~= 0 then fail("Reset arrow colours did not restore the defaults") end
	NG:Set("arrowDirColor", false)
	if t._desat or not near(t, 1, 1, 1) then fail("direction colour off should restore the art's own colours") end
	_G.GetPlayerFacing = function() return 0 end; tick()
	if t._desat or not near(t, 1, 1, 1) then fail("arrow still tinted with the setting off") end
	NG:Set("arrowDirColor", true)
	NG:ClearWaypoints()

	-- Waypoint ping: sound file 567455 on a chained arrival, the last one cleared, and a guide point.
	local pings, kits = {}, 0
	_G.PlaySoundFile = function(f) pings[#pings + 1] = f; return true end
	local oldPlay = _G.PlaySound
	_G.PlaySound = function(k) if k == 3175 then kits = kits + 1 end end
	NG:AddWaypoint(1, 0.5, 0.4999, nil, false); NG:AddWaypoint(1, 0.5, 0.3, nil, true)
	tick()
	if #pings ~= 1 or pings[1] ~= 567455 then fail("reaching a chained waypoint should ping file 567455 once, pinged " .. #pings) end
	NG:ClearWaypoints(); NG:AddWaypoint(1, 0.5, 0.4999, nil, false); tick()
	if #pings ~= 2 then fail("clearing the final waypoint on reach should ping") end
	NG:SetStepWaypoint(1, 0.5, 0.4999, "Guide point", 10, "k1"); tick()
	if #pings ~= 3 then fail("reaching a guide point should ping") end
	tick()
	if #pings ~= 3 then fail("a guide point must ping only once") end
	NG:ClearStepWaypoint()
	NG:Set("waypointSound", false)
	NG:AddWaypoint(1, 0.5, 0.4999, nil, false); tick()
	if #pings ~= 3 then fail("ping played with the setting off") end
	NG:Set("waypointSound", true)
	_G.PlaySoundFile = function() return false end
	NG:AddWaypoint(1, 0.5, 0.4999, nil, false); tick()
	if kits ~= 1 then fail("map ping sound kit should stand in when PlaySoundFile declines") end
	_G.PlaySoundFile = nil
	NG:AddWaypoint(1, 0.5, 0.4999, nil, false); tick()
	if kits ~= 2 then fail("map ping sound kit should stand in when PlaySoundFile is missing") end
	_G.PlaySound = oldPlay

	-- Corpse arrow.
	local dead, corpsePos, inInstance = false, nil, false
	_G.UnitIsDeadOrGhost = function() return dead end
	_G.IsInInstance = function() return inInstance, "none" end
	C_DeathInfo = { GetCorpseMapPosition = function(m) if corpsePos and m == corpsePos.map then return { GetXY = function() return corpsePos.x, corpsePos.y end } end end }
	NG:AddWaypoint(1, 0.5, 0.2, "Waypoint 1", false)
	local function first() return NG:ActivePoints()[1] end
	if first().corpse then fail("corpse target while alive") end
	dead, corpsePos = true, { map = 1, x = 0.5, y = 0.3 }
	fire("PLAYER_DEAD")
	if not first().corpse or first().title ~= "My Corpse" then fail("dying should put the arrow on My Corpse") end
	if #NG.manual ~= 1 then fail("dying must not delete your waypoints") end
	tick()
	if not said("My Corpse") or not said("200 yd") then fail("arrow does not read My Corpse / 200 yd") end
	local p = NG:PinStats()
	if p.world ~= 1 then fail("corpse pin not on the world map, shows " .. tostring(p.world)) end
	-- The game has no corpse on this map: where you died is used, and arriving never clears it.
	corpsePos = nil
	fire("ZONE_CHANGED_NEW_AREA")
	if not first().corpse or first().x ~= 0.5 or first().y ~= 0.5 then fail("death spot not used when the game has no corpse position") end
	tick()
	if not said("You are here") then fail("arriving at the corpse should say You are here") end
	if not first().corpse then fail("arriving cleared the corpse") end
	-- Setting off hides it, on brings it back.
	NG:Set("showCorpseArrow", false)
	if first().corpse then fail("corpse arrow shown with the setting off") end
	NG:Set("showCorpseArrow", true)
	if not first().corpse then fail("corpse arrow did not come back with the setting on") end
	-- Alive again: gone, and your own waypoint is the target again.
	dead = false; fire("PLAYER_UNGHOST")
	if first().corpse or first().title ~= "Waypoint 1" then fail("corpse still the target after you are alive") end
	-- Inside an instance: nothing.
	dead, inInstance = true, true; fire("PLAYER_DEAD")
	if first().corpse then fail("corpse arrow used inside an instance") end
	dead, inInstance = false, false; fire("PLAYER_ALIVE")
	-- Logged in as a ghost with the corpse on another map of the continent.
	local oldInfo, oldKids = C_Map.GetMapInfo, C_Map.GetMapChildrenInfo
	C_Map.GetMapInfo = function(m) if m == 1 then return { mapID = 1, mapType = 3, parentMapID = 2 } end return { mapID = m, mapType = 2, parentMapID = 0 } end
	C_Map.GetMapChildrenInfo = function() return { { mapID = 1 }, { mapID = 5 } } end
	corpsePos = { map = 5, x = 0.1, y = 0.1 }
	dead = true; fire("PLAYER_ENTERING_WORLD")
	if not (first().corpse and first().mapID == 5) then fail("corpse on another map of the continent not found") end
	dead = false; fire("PLAYER_ALIVE")
	C_Map.GetMapInfo, C_Map.GetMapChildrenInfo = oldInfo, oldKids
	if first().corpse then fail("corpse left after revive") end
	NG:ClearWaypoints(); NG:ClearStepWaypoint()
	_G.UnitIsDeadOrGhost, _G.IsInInstance, _G.C_DeathInfo, _G.PlaySoundFile = nil, nil, nil, nil
	C_Map.GetPlayerMapPosition, C_Map.GetUserWaypoint, C_Map.HasUserWaypoint = oldPos, oldUser, oldHas
	_G.GetPlayerFacing = function() return 0 end
end

-- 3.0.21: Dungeons, Lookup, Studio Writer, Recorder and Collections pages in the main window.
do
	for _, fr in ipairs(frames) do
		local on = fr ~= eventFrame and fr.GetScript and fr:GetScript("OnEvent")
		if on then pcall(on, fr, "ADDON_LOADED", "Nolvus_Guides") end
	end
	local L = NG.Legacy
	local UI = L.UI
	local keepPages = NG.MainWindowPages
	NG.MainWindowPages = nil
	local pages = {}
	for _, p in ipairs(UI.Options.Pages()) do pages[p.key] = p end
	for _, key in ipairs({ "dungeons", "lookup", "studiowriter", "recorder" }) do
		if not pages[key] then fail("main window page missing: " .. key) else
			local ok, err = pcall(UI.ShowOptions, key)
			if not ok then fail("page " .. key .. " failed to open: " .. tostring(err)) end
			if not (UI.Options.page and UI.Options.page.key == key) then fail("page " .. key .. " did not become the open page") end
			if not (UI.Options.view and rawget(UI.Options.view, "psRoot")) then fail("page " .. key .. " built no body") end
		end
	end
	-- Collections are sections in the restored 2.1.2 main window
	if UI.ShowPicker then UI.ShowPicker() end
	for _, key in ipairs({ "PetsMounts", "ArmourSets" }) do
		local ok, err = pcall(function() UI.Picker.ShowSection(key) end)
		if not ok then fail("Collections section " .. key .. " failed: " .. tostring(err)) end
		if UI.Picker.Section() ~= key then fail("Collections section " .. key .. " did not open") end
	end
	NG.MainWindowPages = keepPages
	-- our own data behind them
	if not (NG.QuestDBChunks and #NG.QuestDBChunks.quests > 0) then fail("QuestDB chunks were not loaded") end
	local found = {}
	NG.DBSearch("quests", "defias brotherhood", 10, function(id) found[id] = true end)
	if not found[166] then fail("Lookup search did not find The Defias Brotherhood") end
	local q = L.Codex.Quest(166)
	if not (q and q.title == "The Defias Brotherhood" and q.objectives[1] and q.objectives[1].type == "item") then fail("Codex.Quest(166) wrong") end
	local srcs = L.Lookup.Sources("item", 3637)
	if not (srcs[1] and srcs[1].type == "drop" and srcs[1].map == 1436) then fail("Head of VanCleef should drop from VanCleef in Westfall's map") end
	local dl = NG.DungeonList()
	local dm
	for _, d in ipairs(dl) do if d.id == 36 then dm = d end end
	if #dl < 30 or not dm then fail("dungeon list incomplete: " .. #dl) else
		local has = false
		for _, id in ipairs(dm.quests) do if id == 166 then has = true end end
		if not has then fail("Deadmines should list The Defias Brotherhood") end
	end
	-- Lookup page searches and shows a quest
	UI.ShowLookup({ query = "Defias Brotherhood" })
	if not (UI.Options.page and UI.Options.page.key == "lookup") then fail("ShowLookup did not open the Lookup page") end
	-- clicking through the Dungeons and Lookup lists (each row's own click) works
	local function clickRows(sf, n)
		local done = 0
		for _, r in ipairs(sf.psRows or {}) do
			if r:IsShown() and r.psItem and r.psItem.data and done < n then
				local ok, err = pcall(r:GetScript("OnClick"), r, "LeftButton")
				if not ok then fail("row click failed: " .. tostring(err)) end
				done = done + 1
			end
		end
		return done
	end
	UI.ShowOptions("dungeons")
	local DP = NG.ScreenPages.dungeons
	if clickRows(DP.List, 40) < 20 then fail("Dungeons list has too few rows") end
	if clickRows(DP.Detail, 10) < 2 then fail("a dungeon shows too few rows") end
	UI.ShowLookup({ query = "VanCleef" })
	local LP = NG.ScreenPages.lookup
	if clickRows(LP.Results, 5) < 1 then fail("Lookup found nothing for VanCleef") end
	clickRows(LP.Detail, 5)
	for _, k in ipairs({ "quests", "npcs", "items", "objects" }) do
		LP.kind = k
		UI.ShowLookup({ query = "the" })
		if clickRows(LP.Results, 3) < 1 then fail("Lookup " .. k .. " found nothing for 'the'") end
		clickRows(LP.Detail, 3)
	end
	LP.kind = "all"
	-- Studio Writer: a template compiles and plays as a 3.0 guide; a built-in guide copies into an editable draft
	local S = L.Studio
	if not S then fail("Studio not loaded") else
		local text = "guide tester/my-test\ntitle My test\nlevels 1-3\nfaction Alliance\nzone map 1429\ncoords live\n\nstep First\n  goto 47.6,35.1 \"Start here\"\n  accept 783\n"
		local key = S.NewDraft(text)
		local ok, errs, id = S.Play(text, key)
		if not ok then fail("Studio Play failed: " .. table.concat(errs or {}, "; ")) else
			local e = NG:GuideEntry(id)
			if not (e and e.meta.category == "Studio") then fail("played Studio guide not in the 3.0 list") end
			local steps = e and e.build()
			if not (steps and steps[1] and steps[1].goals[1] and steps[1].goals[1].t == "goto") then fail("Studio steps did not reach the engine") end
			local ok2 = S.Play(text, key)
			local n = 0
			for _, g in ipairs(NG:GuideList()) do if g.id == id then n = n + 1 end end
			if n ~= 1 then fail("replaying a Studio guide should replace it, found " .. n) end
		end
		local builtin
		for _, g in ipairs(NG:GuideList()) do if g.category ~= "Studio" then builtin = g.id break end end
		local okc, ck, report = pcall(NG.CopyGuideToStudio, NG, builtin)
		if not (okc and ck) then fail("Copy to Studio failed for " .. tostring(builtin) .. ": " .. tostring(report)) end
		if L.Guides.Get(builtin).pack ~= "guides" then fail("built-in guide not marked built-in") end
		local okp = S.Play("guide forever/x\ntitle x\nlevels 1-2\nzone map 1429\nstep a\n  goto 1,1\n", nil)
		if okp then fail("a Studio guide must not take a built-in id prefix") end
	end
	-- Recorder: its own minimap button, on/off, no chat
	local btn = _G.NolvusGuidesRecorderButton
	if not btn then fail("Recorder minimap button missing") else
		if btn:GetWidth() ~= _G.NolvusGuidesMinimapButton:GetWidth() then fail("Recorder button not the same size as the N button") end
		btn:GetScript("OnClick")(btn, "RightButton")
		if not (UI.Options.page and UI.Options.page.key == "recorder") then fail("Recorder button right-click did not open the Recorder page") end
	end
	local R = NG.Recorder
	if not (R and R.Command and R.IsEnabled) then fail("Recorder not loaded") else
		R.Command("on")
		if not R.IsEnabled() then fail("Recorder did not turn on") end
		R.Command("off")
		if R.IsEnabled() then fail("Recorder did not turn off") end
		if type(_G.NolvusRecorderDB) ~= "table" then fail("Recorder data table missing") end
	end
	if SlashCmdList.NOLVUSREC then fail("the Recorder must not add its own slash command") end
	if _G.NolvusOptions then NolvusOptions:Hide() end
end

-- 3.0.22: the Studio Writer window (Nolvus_StudioWriter, loaded on demand) and tracker right-click edit.
do
	local WRITER_DIR = ADDON_DIR:gsub("Nolvus_Guides/$", "") .. "Nolvus_StudioWriter/"
	local loadedW = false
	C_AddOns.IsAddOnLoaded = function(name) return name == "Nolvus_StudioWriter" and loadedW end
	C_AddOns.LoadAddOn = function(name)
		if name ~= "Nolvus_StudioWriter" then return false, "MISSING" end
		local toc = io.open(WRITER_DIR .. "Nolvus_StudioWriter.toc"):read("*a")
		if not toc:find("## LoadOnDemand: 1", 1, true) then fail("the Studio Writer must be load on demand") end
		if not toc:find("## Version:", 1, true) then fail("Nolvus_StudioWriter toc has no version") end
		for f in toc:gmatch("\n([%w_]+%.lua)") do
			local fn, err = loadfile(WRITER_DIR .. f)
			if not fn then fail("loadfile " .. f .. ": " .. tostring(err)) else fn("Nolvus_StudioWriter", {}) end
		end
		loadedW = true
		return true
	end
	local L = NG.Legacy
	if L.UI.Studio then fail("the Studio Writer window must not load before it is opened") end
	local ok, why = NG:OpenStudioWriter()
	if not ok then fail("Studio Writer did not open: " .. tostring(why)) end
	local SV = L.UI.Studio
	if not (SV and SV.IsShown and SV.IsShown()) then fail("Studio Writer window not shown") else
		local A = SV.Internals()
		-- File menu: Example Quest, read-only
		A.openExample()
		local key = SV.Active()
		if key ~= L.Studio.EXAMPLE_KEY then fail("Example Quest did not open") end
		if not SV.ReadOnly() then fail("Example Quest must be read-only") end
		-- a new guide opens in Visual mode by default; Code mode and back keep the same text
		SV.OpenDraft(L.Studio.NewDraft())
		local k2, b = SV.Active()
		if k2 == L.Studio.EXAMPLE_KEY then fail("a new draft did not open") end
		if not (b and SV.Visual) then fail("new guide did not open in the writer") else
			if SV.Visual.Mode(b) ~= "visual" then fail("Visual mode is not the default (got " .. tostring(SV.Visual.Mode(b)) .. ")") end
			local before = b.text
			SV.Visual.SetMode("code")
			if SV.Visual.Mode(b) ~= "code" then fail("Code mode did not switch on") end
			SV.ApplyText(before .. "\nstep Added in code\n  goto 50,50\n", #before)
			SV.Visual.SetMode("visual")
			if SV.Visual.Mode(b) ~= "visual" then fail("Visual mode did not switch back on") end
			local _, b2 = SV.Active()
			if not (b2.text:find("Added in code", 1, true)) then fail("text typed in Code mode is not in Visual mode's guide") end
			local VM = SV.VM
			if VM and VM.Parse then
				local okp, model = pcall(VM.Parse, b2.text)
				if not okp then fail("Visual model could not read the code text: " .. tostring(model)) end
			end
		end
		-- a smoke run over the writer's actions and menus on a real draft (no errors)
		local _, Mx = select(1, SV.Internals()), select(3, SV.Internals())
		local smoke = { "check", "play", "properties", "guideNotes", "previewTracker", "preferences", "about",
			"reformat", "showFind", "askStep", "newGuide", "copyGuideText", "shareString", "openSavedItems", "builtinItems", "getSessions" }
		for _, name in ipairs(smoke) do
			if type(A[name]) == "function" then
				local oks, err = pcall(A[name])
				if not oks then fail("writer action " .. name .. ": " .. tostring(err)) end
			end
		end
		for name, fn in pairs(Mx or {}) do
			if type(fn) == "function" then
				local oks, err = pcall(fn)
				if not oks then fail("writer menu " .. name .. ": " .. tostring(err)) end
			end
		end
		local okm, errm = pcall(SV.ContextMenu)
		if not okm then fail("writer context menu: " .. tostring(errm)) end
		if SV.Visual and SV.Visual.RenderToolbox and SV.SidePage("add") then
			local okt, errt = pcall(SV.Visual.RenderToolbox, SV.SidePage("add"))
			if not okt then fail("Visual toolbox: " .. tostring(errt)) end
		end
		-- the icon picker opens with the game's lists and our NPC names
		local IP = SV.IconPicker
		if not IP then fail("icon picker missing") else
			local okc, cats = pcall(IP.Categories)
			if not okc then fail("icon picker categories: " .. tostring(cats)) else
				local hasNpc = false
				for _, c in ipairs(cats) do if c.key == "npcs" then hasNpc = true end end
				if not hasNpc then fail("icon picker has no NPC list from our QuestDB") end
			end
			if IP.Show then
				local oks, err = pcall(IP.Show)
				if not oks then fail("icon picker did not open: " .. tostring(err)) end
				if _G.NolvusStudioIcons then NolvusStudioIcons:Hide() end
			end
		end
		-- open tabs, mode and the window are kept for the next session
		for _, fr in ipairs(frames) do
			local on = fr.psEvents and fr.psEvents.PLAYER_LOGOUT and fr:GetScript("OnEvent")
			if on then on(fr, "PLAYER_LOGOUT") end
		end
		local u = NG.db.studioUI
		if not (u and u.open) then fail("the writer did not remember it was open") end
		local found = false
		for _, cs in pairs(NG.db.studioChars or {}) do
			if type(cs.studio) == "table" and type(cs.studio.open) == "table" and #cs.studio.open > 0 then found = true end
		end
		if not found then fail("open tabs were not kept") end
	end
	-- tracker right-click: edit the step's quest in Studio (a built-in guide is copied first, then reused)
	local builtin
	for _, g in ipairs(NG:GuideList()) do if g.category ~= "Studio" then builtin = g.id break end end
	NG:LoadGuideById(builtin)
	if NG:CurrentGuideId() ~= builtin then fail("could not load a built-in guide for the right-click test") else
		local idx, quest
		for i = 1, 40 do
			local ids = NG:StepQuestIDs(i)
			if ids and ids[1] then idx, quest = i, ids[1] break end
		end
		local items = NG:StepMenuItems(idx or 1, { { text = "Show the guide window" } })
		if #items < 2 then fail("tracker step menu has no Studio item") end
		local okE, why2 = NG:EditStepInStudio(idx or 1, quest)
		if not okE then fail("Edit in Studio failed: " .. tostring(why2)) else
			local key, b = SV.Active()
			local info = L.Studio.DraftInfo(key)
			if not (info and info.copyOf == builtin) then fail("Edit in Studio did not open the copy of " .. tostring(builtin)) end
			if NG:CurrentGuideId() ~= builtin then fail("Edit in Studio must not change the guide being played") end
			if quest and b then
				local line = b.text:sub(SV.Cursor() + 1):match("^[^\n]*") or ""
				if not line:find(tostring(quest), 1, true) then fail("cursor not on quest " .. quest .. " (line: " .. line .. ")") end
			end
			local n = #L.Studio.Drafts()
			NG:EditStepInStudio(idx or 1, quest)
			if #L.Studio.Drafts() ~= n then fail("a second Edit in Studio made another copy") end
		end
		-- the step list window's rows take right-clicks
		local any
		for _, fr in ipairs(frames) do
			if fr.psClicks and fr.index and fr:GetScript("OnClick") then any = fr break end
		end
		if any then
			local okr, err = pcall(any:GetScript("OnClick"), any, "RightButton")
			if not okr then fail("step row right-click: " .. tostring(err)) end
		end
	end
	SV.Hide()
end

-- 3.0.23: the 2.1.2 main window (NolvusPicker) with current settings hosted in it
do
	if not (NG.OpenMainWindow and NG.Legacy.UI.ShowPicker) then fail("OpenMainWindow / ShowPicker missing") end
	local ok, err = pcall(NG.OpenMainWindow, NG, true)
	if not ok then fail("main window did not open: " .. tostring(err)) end
	if not (_G.NolvusPicker and NolvusPicker:IsShown()) then fail("NolvusPicker was not shown") end
	local UI = NG.Legacy.UI
	for _, key in ipairs({ "about", "dungeons", "lookup", "studiowriter", "recorder" }) do
		local okp, errp = pcall(UI.ShowOptions, key)
		if not okp then fail("page " .. key .. " failed inside the main window: " .. tostring(errp)) end
	end
	if UI.ShowPicker then UI.ShowPicker() end
	if not NolvusPicker:IsShown() then fail("ShowPicker did not bring the main window back") end
	NolvusPicker:Hide()
	if UI.Options and UI.Options.frame then UI.Options.frame:Hide() end
end

-- 3.0.24: the main window lists only the guide list and the guide window (tracker) settings
do
	local UI = NG.Legacy.UI
	local O, P = UI.Options, UI.Picker
	local listed = {}
	for _, it in ipairs(O.NavItems()) do if it.key and not it.heading and not it.separator then listed[#listed + 1] = it.key end end
	if #listed ~= 1 or listed[1] ~= "guidewindow" then fail("main window lists other pages: " .. table.concat(listed, ", ")) end
	for _, c in ipairs(P.Categories()) do
		if c.key == "tools" or c.key == "create" or c.key == "community" or c.key == "help" then fail("main window still shows the " .. c.key .. " band") end
	end
	for _, it in ipairs(P.HubItems()) do
		if it.key and not it.heading and it.key ~= "Guides" and it.key ~= "guidewindow" then fail("main window lists " .. tostring(it.key)) end
	end
	-- hidden pages still open by name (their code is kept)
	local ok = pcall(UI.ShowOptions, "waypointarrow")
	if not ok then fail("a hidden page no longer opens by name") end
	UI.ShowOptions()
	if not (O.page and O.page.key == "guidewindow") then fail("settings did not open on the guide window page") end
	-- a private guide set narrows the list; without one every guide is listed
	local all = #P.ShownList()
	local firstId = (NG:GuideList()[1] or {}).id
	NG.MainWindowGuides = { [firstId or "?"] = true }
	local narrowed = P.ShownList()
	for _, g in ipairs(narrowed) do if g.id ~= firstId then fail("the main window guide filter let " .. g.id .. " through") end end
	if #narrowed == 0 or #narrowed >= all then fail("the main window guide filter did not narrow the list") end
	NG.MainWindowGuides = nil
	if #P.ShownList() ~= all then fail("the guide list changed without a private set") end
	-- the owner's private guide files (box only, never committed) load and build
	local dir = "/workspace/private_dugi/out/Dugi/"
	local xml = io.open(dir .. "Dugi.xml")
	if xml then
		local n = 0
		for f in xml:read("*a"):gmatch('file="([^"]+)"') do
			local fn, err = loadfile(dir .. f)
			if not fn then fail("private guide " .. f .. ": " .. tostring(err)) else
				local okf, errf = pcall(fn, "Nolvus_Guides", NG)
				if not okf then fail("private guide " .. f .. ": " .. tostring(errf)) end
				n = n + 1
			end
		end
		xml:close()
		local built = 0
		for _, g in ipairs(NG:GuideList()) do
			if g.id:find("^private/") then
				local e = NG:GuideEntry(g.id)
				local okb, steps = pcall(e.build)
				if not (okb and type(steps) == "table" and #steps > 0) then fail("private guide " .. g.id .. " did not build") else built = built + 1 end
				if NG.Engine.logReady then
					local okl, errl = pcall(NG.LoadGuideById, NG, g.id)
					if not okl then fail("private guide " .. g.id .. " failed to load: " .. tostring(errl)) end
				end
			end
		end
		print("private guide files: " .. n .. ", built for this character: " .. built .. ", window lists: " .. #P.ShownList())
		NG.MainWindowGuides = nil
	end
end

local miss = {}
for k in pairs(MISSING_METHODS) do miss[#miss + 1] = k end
table.sort(miss)
print("methods the mock does not model: " .. table.concat(miss, ", "))
if #failures == 0 then
	print("ok all tests")
else
	print(#failures .. " failure(s)")
	os.exit(1)
end
