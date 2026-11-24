local ADDON, NS = ...
local QoL = NS.QoL

---------------------------------------------------------------------------
-- FLARE COMPAT: what the larger modules ported from FlareUI (MIT) expect around them, built on
-- Nolvus's own settings, windows and the game's art. Nothing here reads FlareUI or its settings.
--   F.db.profile.tweaks   Flare's settings table, read and written through ns.Get/ns.Set("qol.<key>")
--   F.LEM                 a small stand-in for FlareUI's edit mode library: frames move in Blizzard's
--                         own Edit Mode, and their settings open in a Nolvus window
---------------------------------------------------------------------------

local F = { L = NS.L, modules = {} }
QoL.FlareNS = F

-- Bags & Looting (QoL/FlareBags.lua, FlareLoot*.lua): every option off, as in FlareUI, until the
-- module is switched on; Skin Item Slots then draws its thin border with rarity colours
local FONT = { face = "", size = 14, flags = "OUTLINE", enableShadow = false, shadowX = 1, shadowY = -1 }
NS.RegisterDefaults("qol", {
	bagModule = false,
	bagColumns = 0, bagGaps = false, bagButtons = false, bagKeyring = false, bagReagent = false,
	bagCombineEmpty = false, bagReverse = false, bagAutoOpen = false, bagView = "all",
	bagWithCharacter = false, bagAutoSort = false,
	bankColumns = 0, bankGaps = false, bankTight = false,
	bagSkinSlots = true, bagThickBorders = false, bagRarity = true, bagJunkIcon = false, bagItemLevel = false,
	bagUncollected = false, bagBoE = false, bagPlainEmpty = false,
	bagItemFont = FONT, bagFreeSlotsFont = FONT, bagMoneyFont = FONT,
	bagItemLevelFont = { face = "", size = 12, flags = "OUTLINE", enableShadow = false, shadowX = 1, shadowY = -1 },
	lootFeed = false, lootFeedIcons = "square", lootFeedQuality = 0, lootFeedMoney = true, lootFeedPosition = "cursor",
	lootFeedAlign = "center", lootFeedSkills = false,
	lootFeedFont = { face = "__global", size = 14, flags = "OUTLINE", enableShadow = false, shadowX = 1, shadowY = -1 },
	lootRolls = false,
	lootRollFont = { face = "__global", size = 12, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 },
	lootWindow = false, lootWindowFreeSlots = false,
})

-- Flare's settings that hold tables: kept as saved tables of their own
local TABLES = { moverLayouts = true, lootFeedLayouts = true, frames = true, lootWindowLayouts = true, xpBarLayouts = true,
	mmButtonMoves = true, mmButtonSpots = true, mmBagLeave = true, mmBagOrder = true, mmNoticeSeen = true,
	ttMouseoverKinds = true, ttForcedCVars = true, chMutedTabs = true, chHeaderOrder = true }

local tweaks = setmetatable({}, {
	__index = function(_, k)
		local path = "qol." .. k
		local v = NS.Get(path)
		if TABLES[k] and type(v) ~= "table" then
			NS.Set(path, {})
			v = NS.Get(path)
		end
		return v
	end,
	-- (the same value again is no change: "t.x = t.x or {}" must not fire SETTING_CHANGED)
	__newindex = function(_, k, v)
		local path = "qol." .. k
		if v ~= nil and rawequal(NS.Get(path), v) then return end
		NS.Set(path, v)
	end,
})
-- Flare's account-wide db.global: NolvusDB.flareGlobal (read when used: saved variables load after this file)
local global = setmetatable({}, {
	__index = function(_, k)
		local g = NS.DB().flareGlobal
		return type(g) == "table" and g[k] or nil
	end,
	__newindex = function(_, k, v)
		local db = NS.DB()
		if type(db.flareGlobal) ~= "table" then db.flareGlobal = {} end
		db.flareGlobal[k] = v
	end,
})
F.db = { profile = { tweaks = tweaks }, global = global }
F.Tweaks = tweaks

-- Minimap (QoL/FlareMinimap*.lua): Flare's minimap.<field> as qol.mm<Field>; off until switched on
NS.RegisterDefaults("qol", {
	mmEnabled = false, mmStyle = "square", mmSquareHeader = "headerless", mmSquareBorder = "bronze", mmAutoZoom = 5,
	mmButtonBag = true, mmDrawerStyle = "sundial", mmSundial = true,
	mmInfoBarHover = false, mmInfoBarBox = true, mmInfoBarBelow = false,
	mmBagHover = false, mmBagButtonSize = 100, mmClockStats = true, mmMicroMenu = false,
	mmFinderEye = false, mmDurability = false, mmVehicleExit = false,
	mmBarLeft = "none", mmBarCenter = "none", mmBarRight = "none",
})
-- the fonts are the game's (the font pickers are not ported): Flare's sizes and shadows
local MM_FONTS = {
	zoneFont = { face = "__global", size = 10, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 },
	clockFont = { face = "__global", size = 12, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 },
	infoFont = { face = "__global", size = 11, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 },
	barFont = { face = "__global", size = 11, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 },
}
-- (FlareUI's own minimap button and its drawer entry: Nolvus Guides' minimap button stands in)
local MM_FIXED = { flareButton = false }
local function mmPath(k) return "mm" .. (k:gsub("^%l", string.upper)) end
local mmBar = setmetatable({}, {
	__index = function(_, side) return type(side) == "string" and tweaks[mmPath("bar" .. (side:gsub("^%l", string.upper)))] or nil end,
	__newindex = function(_, side, v) if type(side) == "string" then tweaks[mmPath("bar" .. (side:gsub("^%l", string.upper)))] = v end end,
})
F.db.profile.minimap = setmetatable({}, {
	__index = function(_, k)
		if type(k) ~= "string" then return nil end
		if k == "infoBar" then return mmBar end
		if MM_FONTS[k] then return MM_FONTS[k] end
		if MM_FIXED[k] ~= nil then return MM_FIXED[k] end
		local key = mmPath(k)
		if TABLES[key] or NS.GetDefault("qol." .. key) ~= nil then return tweaks[key] end
		return nil
	end,
	-- only Flare's own settings are kept (its upgrade code clears old fields: nothing to store)
	__newindex = function(_, k, v)
		if type(k) ~= "string" or k == "infoBar" or MM_FONTS[k] or MM_FIXED[k] ~= nil then return end
		local key = mmPath(k)
		if TABLES[key] or NS.GetDefault("qol." .. key) ~= nil then tweaks[key] = v end
	end,
})
F.MinimapDB = F.db.profile.minimap

-- One of Flare's module tables (db.profile.<module>) as qol.<prefix><Field>: Flare's own settings only
-- (a default or a saved table); fixed[field] answers with a constant; subs[field] = { key = suffix }
-- is a nested table of plain settings (visibility.worldUnits -> qol.ttVisWorldUnits)
function F.ModuleDB(prefix, fixed, subs)
	local function path(k) return prefix .. (k:gsub("^%l", string.upper)) end
	local function known(key) return TABLES[key] or NS.GetDefault("qol." .. key) ~= nil end
	local nested = {}
	for field, map in pairs(subs or {}) do
		nested[field] = setmetatable({}, {
			__index = function(_, k) return map[k] and tweaks[map[k]] or nil end,
			__newindex = function(_, k, v) if map[k] then tweaks[map[k]] = v end end,
		})
	end
	return setmetatable({}, {
		__index = function(_, k)
			if type(k) ~= "string" then return nil end
			if nested[k] then return nested[k] end
			if fixed and fixed[k] ~= nil then return fixed[k] end
			local key = path(k)
			if known(key) then return tweaks[key] end
			return nil
		end,
		__newindex = function(_, k, v)
			if type(k) ~= "string" or nested[k] or (fixed and fixed[k] ~= nil) then return end
			local key = path(k)
			if known(key) then tweaks[key] = v end
		end,
	})
end

-- Tooltips (QoL/FlareTooltips.lua): Flare's tooltips.<field> as qol.tt<Field>; off until switched on
NS.RegisterDefaults("qol", {
	ttEnabled = false, ttScale = 1, ttCursorX = 0, ttCursorY = 0, ttCorner = "auto", ttOpacity = 1,
	ttBorderByReaction = true, ttBorderByClass = true, ttBorderByQuality = true,
	ttHideHealthBar = true, ttHealthBarPlace = "below", ttNameColor = "class",
	ttShowThreat = false, ttShowTarget = false, ttShowGuild = true, ttShowPvP = true, ttShowGuildRank = false,
	ttShowFaction = true, ttItemLevel = false, ttCompareShift = false, ttShowItemID = false, ttShowSpellID = false,
	ttMouseover = false,
	ttVisWorldUnits = "always", ttVisWorldObjects = "always", ttVisFrameUnits = "always", ttVisActionBars = "always",
	ttVisOther = "always", ttVisAuras = "always", ttVisGroupAuras = "always",
})
F.db.profile.tooltips = F.ModuleDB("tt", {
	-- (no old anchor settings to convert; the font pickers are not ported)
	mouseoverSet = true,
	anchor = "default", anchorFrames = "default", anchorAuras = "default", anchorGroupAuras = "default",
	-- Simplified Item Stats is Nolvus Guides' own switch (QoL/FlareItemStats.lua), with or without this module
	shortItemStats = false, healingDamage = "off",
}, {
	visibility = { worldUnits = "ttVisWorldUnits", worldObjects = "ttVisWorldObjects", frameUnits = "ttVisFrameUnits",
		actionBars = "ttVisActionBars", other = "ttVisOther", auras = "ttVisAuras", groupAuras = "ttVisGroupAuras" },
})

-- Chat (QoL/FlareChat.lua): Flare's chat.<field> as qol.ch<Field>; off until switched on
NS.RegisterDefaults("qol", {
	chEnabled = false, chHideCombatLog = false, chSaveHistory = true, chWhisperSound = "off",
	chCopyButton = true, chIncreaseLineHeight = false, chFadeLines = false,
	chFormatNPC = false, chFormatPlayer = false, chBetterTimestamps = false, chShowLevel = false,
	chShortChannels = false, chChannelNames = "full", chRaceIcons = false, chClassIcons = false, chLinkIcons = false,
	chWhisperMarkers = false, chHideBubblesInInstance = false,
	chBorderTexture = "thick", chOpacity = 0.75, chUnreadGlow = "say,yell,party,raid,guild,whisper,channel",
	chTabChannel = false, chEditBoxOpacity = 1, chEditBoxPosition = "inside", chEditBoxStyle = "modern",
	chEditBoxBorder = "thin", chShowVolume = true, chSocialHide = false, chMenuHide = false, chChannelHide = false,
	chTextSize = 12, chTabSize = 12, chEditBoxSize = 12,
})
-- a font of the chat's: the game's face ("__chat": the chat font), Flare's flags and shadow, the size picked
local function chatFont(face, sizeKey)
	return setmetatable({ face = face, flags = "NONE", enableShadow = true, shadowX = 1, shadowY = -1 }, {
		__index = function(_, k) if k == "size" then return NS.Get("qol." .. sizeKey) end end,
	})
end
F.db.profile.chat = F.ModuleDB("ch", {
	-- Frame Style FlareUI needs FlareUI's quest tracker (not ported); the fading options come with the
	-- Visibility module (not ported yet), so Keep Messages Shown has nothing to keep yet
	frameStyle = "modern", keepMessages = false,
	chatFont = chatFont("__chat", "chTextSize"), tabFont = chatFont(F.GLOBAL_FONT, "chTabSize"),
	editBoxFont = chatFont(F.GLOBAL_FONT, "chEditBoxSize"),
})

-- AceHook's SecureHook / SecureHookScript and AceTimer's ScheduleTimer on a module table (hooks stay for
-- the session, as Flare's do; a second hook on the same method is skipped, as AceHook refuses it)
function F.EmbedHooks(obj)
	local done = setmetatable({}, { __mode = "k" })
	local function once(target, name)
		local per = done[target]
		if not per then per = {}; done[target] = per end
		if per[name] then return false end
		per[name] = true
		return true
	end
	function obj:SecureHook(a, b, c)
		if type(a) == "string" then
			if once(_G, a) then hooksecurefunc(a, b) end
		elseif a and once(a, b) then
			hooksecurefunc(a, b, c)
		end
	end
	function obj:SecureHookScript(frame, script, handler)
		if frame and once(frame, "script:" .. script) then frame:HookScript(script, handler) end
	end
	function obj:ScheduleTimer(fn, delay)
		if type(fn) == "string" then local name = fn; fn = function() obj[name](obj) end end
		C_Timer.After(delay or 0, fn)
	end
end

-- Keeps Blizzard's controller navigation off a frame (Blizzard's own call; in a fight it waits)
do
	local waiting, waiter
	function F.IgnorePadNav(frame)
		local mark = _G.SmartNavigation_MarkFrameIgnored
		if not (frame and mark) then return end
		if not InCombatLockdown() then pcall(mark, frame) return end
		waiting = waiting or {}
		waiting[#waiting + 1] = frame
		waiter = waiter or CreateFrame("Frame")
		waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
		waiter:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			local list = waiting or {}
			waiting = nil
			for _, f in ipairs(list) do pcall(mark, f) end
		end)
	end
end

-- Flare's settings panel, for the ported modules: its scroll line, and opening a module's options
-- (Quality of Life, on that module's tab)
F.SettingsPanel = {}
local PANEL_TABS = { chat = "Chat" }
function F.SettingsPanel:Open(key)
	local UI = NS.UI
	if not (UI and UI.ShowOptions) then return end
	UI.ShowOptions("qol")
	local tab = PANEL_TABS[key]
	if tab and UI.Options and UI.Options.Select then UI.Options.Select("qol", F.L[tab]) end
end
-- Blizzard's own thin scroll bar in a ScrollFrame's right gutter, shown when there is something to
-- scroll, plus mouse wheel scrolling
function F.SettingsPanel.AttachScrollLine(scroll, parent, step)
	local SCALE = 0.7
	local line = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
	line:SetScale(SCALE)
	line:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 5 / SCALE, 0)
	line:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 5 / SCALE, 0)
	local setting = false
	local function Update()
		local range = scroll:GetVerticalScrollRange() or 0
		local h = scroll:GetHeight() or 0
		if not scroll:IsShown() or range <= 0.5 or h <= 0 then line:Hide() return end
		local visible = h / (h + range)
		line:Show()
		setting = true
		line:SetVisibleExtentPercentage(visible)
		line:SetPanExtentPercentage(math.max(0.01, visible * 0.25))
		line:SetScrollPercentage(math.max(0, math.min(1, (scroll:GetVerticalScroll() or 0) / range)), true)
		setting = false
	end
	line:RegisterCallback("OnScroll", function(_, position)
		if setting then return end
		scroll:SetVerticalScroll(math.max(0, math.min(1, position or 0)) * (scroll:GetVerticalScrollRange() or 0))
	end, line)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local range = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * (step or 40))))
	end)
	scroll:HookScript("OnVerticalScroll", Update)
	scroll:HookScript("OnScrollRangeChanged", Update)
	scroll:HookScript("OnSizeChanged", Update)
	scroll:HookScript("OnShow", Update)
	scroll:HookScript("OnHide", Update)
	Update()
end

-- aura icons of the ported modules: "solo" or "group", for Tooltips' At the Cursor on Buffs/Debuffs and
-- Party/Raid Auras (only noted, never written on the buttons)
F.auraTipKind = setmetatable({}, { __mode = "k" })
function F.MarkAuraTooltip(button, kind) if button then F.auraTipKind[button] = kind end end

-- an enemy's level colour as Blizzard's target frame has it: the server's difficulty for the unit
function F.SetFontObjectFace(fontObject, path, size, flags)
	if fontObject and fontObject.SetFont then pcall(fontObject.SetFont, fontObject, path or F.GetFontPath(), size or 12, flags or "") end
end

function F.LevelDifficultyColor(unit, level)
	local api = C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer
	if api and GetDifficultyColor and unit then
		local ok, difficulty = pcall(api, unit)
		if ok and (not canaccessvalue or canaccessvalue(difficulty)) and difficulty ~= nil then
			local color = GetDifficultyColor(difficulty)
			if color then return color end
		end
	end
	return level and GetQuestDifficultyColor and GetQuestDifficultyColor(level) or nil
end

function F.CharDB()
	local s = QoL.State()
	if type(s.flare) ~= "table" then s.flare = {} end
	return s.flare
end

function F.BagModuleOn() return QoL.On("bagModule") and true or false end
function F.IsGamepadUI() return NS.GamepadUI and NS.GamepadUI() and true or false end
function F.LogError(where, err) if NS.NoteError then NS.NoteError(tostring(where) .. ": " .. tostring(err)) end end

local A = C_AddOns
function F.IsAddOnLoaded(name)
	if A and A.IsAddOnLoaded then return A.IsAddOnLoaded(name) and true or false end
	return IsAddOnLoaded and IsAddOnLoaded(name) and true or false
end
function F.GetAddOnMetadata(name, field)
	if A and A.GetAddOnMetadata then return A.GetAddOnMetadata(name, field) end
	return GetAddOnMetadata and GetAddOnMetadata(name, field)
end
function F.GetAddOnTitle(name) return F.GetAddOnMetadata(name, "Title") or name end

-- colours (numbers, no art): the bronze of Flare's borders, its warm grey
F.BORDER_COLOR = { r = 0.65, g = 0.49, b = 0.27, a = 1 }
F.PALETTE = {
	bronze1 = { 0.32, 0.24, 0.13 }, bronze2 = { 0.50, 0.38, 0.21 }, bronze3 = { 0.65, 0.49, 0.27 },
	bronze4 = { 0.80, 0.60, 0.34 }, bronze5 = { 0.85, 0.68, 0.47 }, goldHighlight = { 1, 0.84, 0.50 },
	goldOn = { 1, 0.82, 0.25 }, warmGrey = { 0.56, 0.51, 0.46 }, ground = { 0.05, 0.04, 0.03 },
	infoBlue = { 0.25, 0.60, 1 },
}

-- borders: the game's own (Flare's border art is not shipped)
F.EDGE_THIN = "Interface\\Buttons\\WHITE8x8"
F.EDGE_THICK = "Interface\\Tooltips\\UI-Tooltip-Border"
F.BAR = "Interface\\TargetingFrame\\UI-StatusBar"
function F.Edge(kind)
	if kind == "thick" then return { edgeFile = F.EDGE_THICK, edgeSize = 12 } end
	return { edgeFile = F.EDGE_THIN, edgeSize = 1 }
end
function F.BorderEdgeSize(_, size) return size or 16 end

-- fonts: the game's font for the client's language (it has every letter); Flare's font pickers are
-- not ported
F.GLOBAL_FONT = "__global"
function F.GetFontPath() return _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF" end
function F.SetFont(fs, path, size, flags)
	if not fs then return end
	if flags == "NONE" then flags = "" end
	if not pcall(fs.SetFont, fs, path or F.GetFontPath(), size or 12, flags or "") then
		pcall(fs.SetFont, fs, F.GetFontPath(), size or 12, flags or "")
	end
end
F.SetFontFamily = F.SetFont
function F.ApplyShadow(fs, font)
	if not (fs and font) then return end
	if font.enableShadow then
		fs:SetShadowColor(0, 0, 0, 1)
		fs:SetShadowOffset(font.shadowX or 1, font.shadowY or -1)
	else
		fs:SetShadowOffset(0, 0)
	end
end

function F.OwnGameTooltip(owner, anchor)
	if GameTooltip:IsShown() and not GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
	GameTooltip:SetOwner(owner, anchor)
	if GameTooltip.StatusBar then GameTooltip.StatusBar:Hide() end
end

-- Flare's bronze icon: the glyph lit top to bottom, with a soft shadow (no art of its own)
F.BronzeIcon = { TOP = 1.12, BOTTOM = 0.68, HOVER = 0.15, SHADOW = { 0, 0, 0, 0.85 }, LIGHT = { 1, 0.93, 0.75, 0.16 } }
function F.BronzeIcon.Paint(icon, color, hover)
	local B = F.BronzeIcon
	local r, g, b, a = color.r, color.g, color.b, color.a or 1
	local lift = hover and B.HOVER or 0
	local top = CreateColor(math.min(1, r * B.TOP + lift), math.min(1, g * B.TOP + lift), math.min(1, b * B.TOP + lift), a)
	local bottom = CreateColor(math.min(1, r * B.BOTTOM + lift), math.min(1, g * B.BOTTOM + lift), math.min(1, b * B.BOTTOM + lift), a)
	icon:SetVertexColor(1, 1, 1, 1)
	if icon.SetGradient then icon:SetGradient("VERTICAL", bottom, top) end
end
function F.BronzeIcon.Apply(icon, path, color)
	local B = F.BronzeIcon
	local layer, sub = icon:GetDrawLayer()
	sub = math.max(sub or 0, 2)
	icon:SetDrawLayer(layer, sub)
	if not icon.nolvusShadow then
		local parent = icon:GetParent()
		local shadow = parent:CreateTexture(nil, layer, nil, sub - 2)
		shadow:SetPoint("TOPLEFT", icon, "TOPLEFT", 1, -1)
		shadow:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
		icon.nolvusShadow = shadow
		hooksecurefunc(icon, "Show", function() shadow:Show() end)
		hooksecurefunc(icon, "Hide", function() shadow:Hide() end)
	end
	icon:SetTexture(path)
	icon.nolvusShadow:SetTexture(path)
	icon.nolvusShadow:SetVertexColor(B.SHADOW[1], B.SHADOW[2], B.SHADOW[3], B.SHADOW[4])
	B.Paint(icon, color, false)
end

-- a reload offer (the secure reload button of QoL/FlareWindows.lua); out of combat
function F.AskReload(text)
	local W = QoL.FlareWindows
	if not (W and W.Ask) or InCombatLockdown() then
		if QoL.Flare then QoL.Flare.Note(text) end
		return
	end
	W.Ask(text, F.L["Reload Now"], F.L["Later"], "/reload", nil, nil, function() C_UI.Reload() end)
end

-- a layout's own store of positions
function F.LayoutHome(layouts, name)
	layouts[name] = layouts[name] or {}
	return layouts[name]
end

-- Conditions.Set: "a,b,c" -> { a = true, ... } (one of each rival pair)
F.Conditions = {}
function F.Conditions.Set(value, spec)
	local set = {}
	for token in tostring(value or ""):gmatch("[^,]+") do set[token] = true end
	if spec and spec.rivals then
		for a, b in pairs(spec.rivals) do if set[a] and set[b] then set[b] = nil end end
	end
	return set
end
function F.Conditions.Has(value, token)
	for t in tostring(value or ""):gmatch("[^,]+") do if t == token then return true end end
	return false
end

-- Hide past any hook on the frame's own Hide/Show (the Frame method itself)
local RAW_HIDE = CreateFrame("Frame").Hide
function F.RawHide(frame) (frame.HideBase or RAW_HIDE)(frame) end

-- SetScale that keeps the frame in place on screen, without Edit Mode's re-layout (Edit Mode systems
-- override SetScale / SetPoint with Lua that would spread taint: the engine methods, *Base)
function F.SetSystemScale(frame, scale)
	local setScale = frame.SetScaleBase or frame.SetScale
	local old = frame:GetScale()
	setScale(frame, scale)
	if not frame.SetScaleBase or math.abs(old - scale) < 0.0001 then return end
	local setPoint = frame.SetPointBase or frame.SetPoint
	for i = 1, frame:GetNumPoints() do
		local point, relativeTo, relativePoint, x, y = frame:GetPoint(i)
		setPoint(frame, point, relativeTo, relativePoint, x * old / scale, y * old / scale)
	end
end

-- For Blizzard systems a ported module redraws (the minimap): Edit Mode's selection box and the screen
-- clamp go on the visible border, not Blizzard's larger frame. bounds() returns the reference frame
-- and the offsets of its TOPLEFT and BOTTOMRIGHT corners.
local fittedBoxes = {}
function F.FitEditModeBox(system, bounds)
	if not (system and system.Selection) then return end
	if system.Nolvus_FitBox then system.Nolvus_FitBox(system) return end
	local retries = 0
	local function Fit(self)
		if InCombatLockdown() and self:IsProtected() then return end
		local ref, left, top, right, bottom = bounds()
		if not (ref and ref:GetLeft() and self:GetLeft()) then
			if retries < 10 then
				retries = retries + 1
				C_Timer.After(0.5, function() Fit(self) end)
			end
			return
		end
		local selection = self.Selection
		local scale = ref:GetEffectiveScale() / self:GetEffectiveScale()
		local k = self:GetEffectiveScale() / selection:GetEffectiveScale()
		left, right = (ref:GetLeft() + left) * scale - self:GetLeft(), (ref:GetRight() + right) * scale - self:GetRight()
		top, bottom = (ref:GetTop() + top) * scale - self:GetTop(), (ref:GetBottom() + bottom) * scale - self:GetBottom()
		selection:ClearAllPoints()
		selection:SetPoint("TOPLEFT", self, "TOPLEFT", left * k, top * k)
		selection:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", right * k, bottom * k)
		self:SetClampRectInsets(left, right, top, bottom)
		-- Blizzard's login placement used the old clamp: re-anchor once with ApplySystemAnchor's arithmetic
		if not self.Nolvus_Replaced then
			self.Nolvus_Replaced = true
			local anchor = self.systemInfo and self.systemInfo.anchorInfo
			local s = self:GetScale()
			if anchor and anchor.point and s and s > 0 then
				local clear = self.ClearAllPointsBase or self.ClearAllPoints
				local setPoint = self.SetPointBase or self.SetPoint
				clear(self)
				setPoint(self, anchor.point, anchor.relativeTo or UIParent, anchor.relativePoint or anchor.point,
					(anchor.offsetX or 0) / s, (anchor.offsetY or 0) / s)
			end
		end
	end
	system.Nolvus_FitBox = Fit
	fittedBoxes[#fittedBoxes + 1] = system
	if #fittedBoxes == 1 and EditModeManagerFrame then
		EditModeManagerFrame:HookScript("OnShow", function()
			C_Timer.After(0, function() for _, s in ipairs(fittedBoxes) do s.Nolvus_FitBox(s) end end)
		end)
	end
	if type(system.AnchorSelectionFrame) == "function" then hooksecurefunc(system, "AnchorSelectionFrame", Fit) end
	if type(system.UpdateClampOffsets) == "function" then hooksecurefunc(system, "UpdateClampOffsets", Fit) end
	system:SetClampedToScreen(true)
	Fit(system)
end

-- the font a string shows (the font pickers are not ported, so nothing waits to be applied)
function F.GetWantedFont(fontString) return fontString:GetFont() end
F.TEXT_SCALE = 1

-- a frame's strata can be secret and can't be passed on: the frame then keeps its own
function F.CopyStrata(frame, from)
	local strata = from and from:GetFrameStrata()
	if strata ~= nil and (not canaccessvalue or canaccessvalue(strata)) then frame:SetFrameStrata(strata) end
end

-- AceEvent's RegisterEvent / UnregisterEvent on a module table: obj:RegisterEvent(event, "Method" or fn)
function F.EmbedEvents(obj)
	local frame = CreateFrame("Frame")
	local handlers = {}
	frame:SetScript("OnEvent", function(_, event, ...)
		local h = handlers[event]
		if type(h) == "string" then h = obj[h] end
		if type(h) == "function" then NS.SafeCall(h, obj, event, ...) end
	end)
	function obj:RegisterEvent(event, handler)
		handlers[event] = handler or event
		frame:RegisterEvent(event)
	end
	function obj:UnregisterEvent(event)
		handlers[event] = nil
		frame:UnregisterEvent(event)
	end
end

-- a one-button notice (Flare's ns.ShowDialog): F.Dialogs[key].text, with %s filled from textArg
F.Dialogs = {}
function F.ShowDialog(key, textArg)
	local d = F.Dialogs[key]
	local W = QoL.FlareWindows
	if not d then return false end
	local text = textArg and d.text:format(textArg) or d.text
	if W and W.Ask and not InCombatLockdown() then
		W.Ask(text, _G.OKAY or "Okay", nil, "")
	elseif QoL.Flare then
		QoL.Flare.Note(text)
	end
	return true
end

-- Blizzard's panels, opened through a macro on a secure button (a micro button /click or Blizzard's
-- toggle): FlareUI's RadialMenu MICRO_PANELS, with Nolvus Guides in place of FlareUI's settings
F.MICRO_PANELS = {
	bags        = { order = 1,  label = F.L["Bags"],         icon = 133633,  button = "MainMenuBarBackpackButton",
	                macrotext = "/run ToggleAllBags()" },
	character   = { order = 2,  label = F.L["Character"],    icon = 136047,  button = "CharacterMicroButton" },
	collections = { order = 3,  label = F.L["Collections"],  icon = 132261,  button = "CollectionsMicroButton" },
	groupfinder = { order = 4,  label = F.L["Group Finder"], icon = 132161,  button = "LFDMicroButton" },
	guild       = { order = 5,  label = F.L["Guild & Communities"], icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01", button = "GuildMicroButton" },
	legacy      = { order = 6,  label = F.L["Legacy"],       icon = 4279397, button = "LegacyMicroButton" },
	macros      = { order = 6.5, label = F.L["Macros"],      icon = "Interface\\Icons\\INV_Misc_Note_06", macrotext = "/macro" },
	professions = { order = 7,  label = F.L["Professions"],  icon = 4202228, button = "ProfessionMicroButton" },
	quests      = { order = 8,  label = F.L["Quest Log"],    icon = 8197102, button = "QuestLogMicroButton" },
	social      = { order = 9,  label = F.L["Social"],       icon = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend",
	                button = "QuickJoinToastButton", macrotext = "/run ToggleFriendsFrame()" },
	spellbook   = { order = 10, label = F.L["Spellbook"],    icon = 133741,  button = "SpellbookMicroButton" },
	talents     = { order = 11, label = F.L["Talents"],      icon = 132222,  button = "TalentMicroButton" },
	nolvus      = { order = 12, label = "Nolvus Guides",     icon = "Interface\\AddOns\\Nolvus_Guides\\Media\\UI\\logo",
	                macrotext = "/run Nolvus_OnAddonCompartmentClick(nil, 'LeftButton')" },
}

-- one screen pixel in the region's own units
function F.PixelSize(region)
	local _, h = GetPhysicalScreenSize()
	local scale = region and region.GetEffectiveScale and region:GetEffectiveScale() or 1
	if not h or h <= 0 or scale <= 0 then return 1 end
	return 768 / h / scale
end

---------------------------------------------------------------------------
-- EDIT MODE STAND-IN (the part of FlareUI's FlareEditMode / LibEditMode the ported modules use)
-- Registered frames show a selection box in Blizzard's Edit Mode; drag to move; click to open their
-- settings in a Nolvus window (Scale, Fading...). The spot is saved per Edit Mode layout.
---------------------------------------------------------------------------
local LEM = { frameSelections = {}, frameCallbacks = {}, frameDefaults = {}, frameNames = {}, frameSettings = {} }
F.LEM = LEM
LEM.SettingType = { Dropdown = 0, Checkbox = 1, Slider = 2, Divider = 3, Expander = 4, Header = 5, ColorPicker = 10 }
local cbEnter, cbExit, cbLayout = {}, {}, {}
local editing = false
local activeName

local function layoutName()
	if activeName then return activeName end
	local ok, info = pcall(C_EditMode and C_EditMode.GetLayouts)
	if ok and type(info) == "table" and info.activeLayout then
		local i = info.activeLayout
		if i == 1 then activeName = "Modern"
		elseif i == 2 then activeName = "Classic"
		else
			local l = info.layouts and info.layouts[i - 2]
			activeName = l and l.layoutName or "Modern"
		end
	end
	return activeName or "Modern"
end
function LEM:GetActiveLayoutName() return layoutName() end
function LEM:IsInEditMode() return editing end

local function normalize(frame)
	local scale = frame:GetScale() or 1
	local left, top, right, bottom = frame:GetLeft(), frame:GetTop(), frame:GetRight(), frame:GetBottom()
	if not left then return "CENTER", 0, 0 end
	left, top, right, bottom = left * scale, top * scale, right * scale, bottom * scale
	local pw, ph = UIParent:GetSize()
	local x, y, point
	if left < (pw - right) and left < math.abs((left + right) / 2 - pw / 2) then
		x, point = left, "LEFT"
	elseif (pw - right) < math.abs((left + right) / 2 - pw / 2) then
		x, point = right - pw, "RIGHT"
	else
		x, point = (left + right) / 2 - pw / 2, ""
	end
	if bottom < (ph - top) and bottom < math.abs((bottom + top) / 2 - ph / 2) then
		y, point = bottom, "BOTTOM" .. point
	elseif (ph - top) < math.abs((bottom + top) / 2 - ph / 2) then
		y, point = top - ph, "TOP" .. point
	else
		y = (bottom + top) / 2 - ph / 2
	end
	if point == "" then point = "CENTER" end
	return point, x / scale, y / scale
end

local function moved(frame)
	local point, x, y = normalize(frame)
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, point, x, y)
	local cb = LEM.frameCallbacks[frame]
	if cb then NS.SafeCall(cb, frame, layoutName(), point, x, y) end
end

local dialog
local function hideDialog() if dialog then dialog:Hide() end end

local function selectionClick(sel, button)
	if button ~= "LeftButton" then return end
	LEM:OpenSettings(sel.parent)
end

function LEM:AddFrame(frame, callback, default, name)
	local sel = CreateFrame("Frame", nil, frame)
	sel:SetAllPoints()
	sel:SetFrameStrata("DIALOG")
	sel:EnableMouse(true)
	sel:RegisterForDrag("LeftButton")
	sel.parent = frame
	local fill = sel:CreateTexture(nil, "BACKGROUND")
	fill:SetAllPoints()
	fill:SetColorTexture(0.25, 0.6, 1, 0.22)
	sel.fill = fill
	for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
		{ "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local line = sel:CreateTexture(nil, "BORDER")
		line:SetColorTexture(0.25, 0.6, 1, 0.9)
		line:SetPoint(e[1]); line:SetPoint(e[2])
		if e[3] then line:SetHeight(1) else line:SetWidth(1) end
	end
	sel.label = sel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	sel.label:SetPoint("CENTER")
	sel.label:SetText(name or frame:GetName() or "")
	sel:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		local f = self.parent
		f:SetMovable(true)
		f:StartMoving()
		self.dragging = true
	end)
	sel:SetScript("OnDragStop", function(self)
		if not self.dragging then return end
		self.dragging = nil
		self.parent:StopMovingOrSizing()
		moved(self.parent)
	end)
	sel:SetScript("OnMouseUp", selectionClick)
	sel:Hide()
	self.frameSelections[frame] = sel
	self.frameCallbacks[frame] = callback
	self.frameDefaults[frame] = default
	self.frameNames[frame] = name
	if editing then sel:Show() end
end

function LEM:AddFrameSettings(frame, settings) self.frameSettings[frame] = settings end
function LEM:RefreshFrameSettings(frame) if dialog and dialog:IsShown() and dialog.frame == frame then LEM:OpenSettings(frame) end end
function LEM:RefreshOpenSettings() if dialog and dialog:IsShown() and dialog.frame then LEM:OpenSettings(dialog.frame) end end
function LEM:SetFrameSnapper() end
function LEM:AddSelectionArea() end
function LEM:GetFrameName(frame) return self.frameNames[frame] end
function LEM:GetFrameSettings(frame) return self.frameSettings[frame] end
function LEM:GetFrameDefaultPosition(frame) return self.frameDefaults[frame] end

function LEM:RegisterCallback(event, fn)
	if event == "enter" then cbEnter[#cbEnter + 1] = fn
	elseif event == "exit" then cbExit[#cbExit + 1] = fn
	elseif event == "layout" then
		cbLayout[#cbLayout + 1] = fn
		if NS.IsLoggedIn and NS.IsLoggedIn() then NS.SafeCall(fn, layoutName()) end
	end
end

local function setEditing(on)
	if editing == on then return end
	editing = on
	for _, sel in pairs(LEM.frameSelections) do sel:SetShown(on) end
	for _, fn in ipairs(on and cbEnter or cbExit) do NS.SafeCall(fn) end
	if not on then hideDialog() end
end
LEM.SetEditing = setEditing

-- open Blizzard's Edit Mode (out of combat), where the frames can be moved
function LEM:Open()
	if InCombatLockdown() then return false end
	local m = _G.EditModeManagerFrame
	if m and not m:IsShown() then ShowUIPanel(m) end
	return true
end

do
	local hooked
	local function hook()
		if hooked then return end
		if EventRegistry and EventRegistry.RegisterCallback then
			EventRegistry:RegisterCallback("EditMode.Enter", function() setEditing(true) end, LEM)
			EventRegistry:RegisterCallback("EditMode.Exit", function() setEditing(false) end, LEM)
			hooked = true
		elseif _G.EditModeManagerFrame then
			_G.EditModeManagerFrame:HookScript("OnShow", function() setEditing(true) end)
			_G.EditModeManagerFrame:HookScript("OnHide", function() setEditing(false) end)
			hooked = true
		end
	end
	hook()
	NS.OnLogin(hook)
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
	ev:SetScript("OnEvent", function()
		local old = activeName
		activeName = nil
		local now = layoutName()
		if now ~= old then for _, fn in ipairs(cbLayout) do NS.SafeCall(fn, now) end end
	end)
end

-- sections, as Flare's ns.EditSections: a header, then its rows
function F.EditSections()
	local settings = {}
	local function Section(key, items)
		if not items or #items == 0 then return end
		settings[#settings + 1] = { kind = LEM.SettingType.Header, name = F.L[key] }
		for _, item in ipairs(items) do settings[#settings + 1] = item end
	end
	return Section, settings
end
function F.EditSection(key, items)
	local Section, settings = F.EditSections()
	Section(key, items)
	return settings
end

-- the settings window
local DW, PAD, HEAD = 360, 16, 44
local function buildDialog()
	local UI, Theme, W = NS.UI, NS.Theme, NS.Widgets
	dialog = CreateFrame("Frame", "NolvusEditSettings", UIParent)
	dialog:SetFrameStrata("DIALOG")
	dialog:SetToplevel(true)
	dialog:SetClampedToScreen(true)
	dialog:EnableMouse(true)
	dialog:SetMovable(true)
	dialog:SetWidth(DW)
	dialog:Hide()
	Theme.Skin(dialog, "window")
	local head = CreateFrame("Frame", nil, dialog)
	head:SetPoint("TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", -1, -1)
	head:SetHeight(HEAD)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() dialog:StartMoving() end)
	head:SetScript("OnDragStop", function() dialog:StopMovingOrSizing() end)
	dialog.Close = W.IconButton(head, "close", 24, NS.L["Close"], function() dialog:Hide() end, 12)
	dialog.Close:SetPoint("RIGHT", head, "RIGHT", -10, 0)
	dialog.Title = W.Text(head, "title", "text")
	dialog.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
	dialog.Title:SetPoint("RIGHT", dialog.Close, "LEFT", -8, 0)
	dialog.body = CreateFrame("Frame", nil, dialog)
	dialog.body:SetPoint("TOPLEFT", PAD, -HEAD)
	dialog.body:SetPoint("TOPRIGHT", -PAD, -HEAD)
	dialog.rows = {}
	dialog.Reset = W.Button(dialog, NS.L["Reset Position"], function()
		local f = dialog.frame
		local d = f and LEM.frameDefaults[f]
		if not d then return end
		f:ClearAllPoints()
		f:SetPoint(d.point or "CENTER", UIParent, d.point or "CENTER", d.x or 0, d.y or 0)
		local cb = LEM.frameCallbacks[f]
		if cb then NS.SafeCall(cb, f, layoutName(), d.point or "CENTER", d.x or 0, d.y or 0) end
	end)
	NS.CloseOnEscape("NolvusEditSettings")
end

local function hidden(item)
	local h = item.hidden
	if type(h) == "function" then local ok, v = pcall(h, layoutName()) return ok and v end
	return h
end
local function disabled(item)
	local d = item.disabled
	if type(d) == "function" then local ok, v = pcall(d, layoutName()) return ok and v end
	return d
end

function LEM:OpenSettings(frame)
	if not dialog then buildDialog() end
	local W = NS.Widgets
	for _, r in ipairs(dialog.rows) do r:Hide() end
	wipe(dialog.rows)
	dialog.frame = frame
	dialog.Title:SetText(LEM.frameNames[frame] or "")
	local y = 0
	local width = DW - PAD * 2
	local ST = LEM.SettingType
	for _, item in ipairs(LEM.frameSettings[frame] or {}) do
		if not hidden(item) then
			local row
			local function getv() local ok, v = pcall(item.get, layoutName()) if ok then return v end end
			local function setv(v)
				if v == nil then v = item.default end
				NS.SafeCall(item.set, layoutName(), v, false)
				C_Timer.After(0, function() LEM:RefreshOpenSettings() end)
			end
			if item.kind == ST.Header then
				row = CreateFrame("Frame", nil, dialog.body)
				row:SetHeight(28)
				row.Text = W.Text(row, "label", "accent")
				row.Text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 4)
				row.Text:SetText(item.name or "")
				row:SetWidth(width)
			elseif item.kind == ST.Checkbox then
				row = W.Toggle(dialog.body, item.name or "", nil, item.desc, nil, { get = getv, set = setv })
			elseif item.kind == ST.Slider then
				local step = item.valueStep or 1
				local fmt = item.formatter or (step < 1 and "%.2f" or "%d")
				row = W.Slider(dialog.body, item.name or "", nil, item.minValue or 0, item.maxValue or 1, step, fmt, item.desc, nil,
					{ get = function() return getv() or item.default end, set = setv, release = true })
			elseif item.kind == ST.Dropdown and item.values then
				local function choices()
					local list, out = item.values, {}
					if type(list) == "function" then list = list() end
					for _, c in ipairs(list or {}) do
						if not c.isDivider then out[#out + 1] = { value = c.value or c.text, text = c.text } end
					end
					return out
				end
				row = W.Dropdown(dialog.body, item.name or "", nil, choices, item.desc, nil, { get = getv, set = setv })
			end
			if row then
				if row.Refresh then row:Refresh() end
				if disabled(item) and W.SetDisabledWhen then W.SetDisabledWhen(row, function() return disabled(item) end) end
				local h = (row.psRow and W.LayoutRow(row, width)) or row:GetHeight()
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", dialog.body, "TOPLEFT", 0, -y)
				row:Show()
				y = y + h
				dialog.rows[#dialog.rows + 1] = row
			end
		end
	end
	dialog.body:SetHeight(math.max(1, y))
	dialog.Reset:ClearAllPoints()
	dialog.Reset:SetPoint("TOPLEFT", dialog.body, "BOTTOMLEFT", 0, -10)
	dialog:SetHeight(HEAD + y + 10 + dialog.Reset:GetHeight() + PAD)
	dialog:ClearAllPoints()
	local right = frame:GetRight() and (frame:GetRight() * frame:GetEffectiveScale() / UIParent:GetEffectiveScale()) or 0
	if right + DW + 20 < UIParent:GetWidth() then
		dialog:SetPoint("LEFT", frame, "RIGHT", 12, 0)
	else
		dialog:SetPoint("RIGHT", frame, "LEFT", -12, 0)
	end
	dialog:Show()
	dialog:Raise()
end

-- settings added to one of Blizzard's own Edit Mode dialogs (FlareUI's fading rows): none here
function LEM:AddSystemSettings() end

-- the old mover command
if NS.RegisterCommand then
	NS.RegisterCommand("move", function() LEM:Open() end, NS.L["Open Edit Mode to move the Nolvus frames"])
end
