--[[
  Full Forever startup mock for Nolvus_Guides.
  Loads the TOC in order, then fires ADDON_LOADED, OnInitialize, OnEnable,
  PLAYER_LOGIN / PLAYER_ENTERING_WORLD, and queued AceEvent / C_Timer callbacks.
  Any nil call or geterrorhandler report fails the run.
]]

local ROOT = arg[1] or "/workspace/ng_shell/Nolvus_Guides"
local ADDON_NAME = "Nolvus_Guides"

local failures = {}
local function fail(msg)
    failures[#failures + 1] = msg
    io.stderr:write("FAIL: " .. msg .. "\n")
end

-- Uncaught errors plus AceAddon safecall (which uses geterrorhandler) must fail.
-- World of Warcraft xpcall passes extra arguments through, unlike stock Lua 5.1.
do
    local orig_xpcall = xpcall
    function xpcall(fn, err, ...)
        local n = select("#", ...)
        if n == 0 then
            return orig_xpcall(fn, err)
        end
        local args = { ... }
        return orig_xpcall(function() return fn(unpack(args, 1, n)) end, err)
    end
end

function geterrorhandler()
    return function(msg)
        fail("errorhandler: " .. tostring(msg) .. "\n" .. debug.traceback("", 2))
    end
end
_G.geterrorhandler = geterrorhandler

-- ---------------------------------------------------------------------------
-- Minimal Forever-like WoW API
-- ---------------------------------------------------------------------------
local eventFrames = {}
local timers = {}
local now = 1000

local function newtex()
    local o = { __alpha = 1, __shown = true, __points = {} }
    local mt
    mt = {
        __index = function(_, k)
            if k == "SetTexture" or k == "SetColorTexture" or k == "SetTexCoord"
                or k == "SetVertexColor" or k == "SetBlendMode" or k == "SetDrawLayer"
                or k == "SetAllPoints" or k == "ClearAllPoints" or k == "SetPoint"
                or k == "SetSize" or k == "SetWidth" or k == "SetHeight"
                or k == "SetRotation" or k == "SetDesaturated" or k == "SetAtlas"
                or k == "SetSnapToPixelGrid" or k == "SetTexelSnappingBias"
                or k == "SetHorizTile" or k == "SetVertTile" or k == "SetParent"
                or k == "SetShown" or k == "Show" or k == "Hide" or k == "SetAlpha"
                or k == "SetIgnoreParentAlpha" then
                return function(self, ...) return self end
            end
            if k == "GetWidth" or k == "GetHeight" or k == "GetStringWidth" then
                return function() return 32 end
            end
            if k == "IsShown" or k == "IsVisible" then
                return function(self) return self.__shown ~= false end
            end
            if k == "GetParent" then
                return function(self) return self.__parent end
            end
            if k == "GetVertexColor" then
                return function() return 1, 1, 1, 1 end
            end
            if k == "GetTexture" then
                return function() return "Interface\\Icons\\INV_Misc_QuestionMark" end
            end
            return nil
        end
    }
    return setmetatable(o, mt)
end

local function newfs()
    local o = { __text = "", __shown = true, __font = "Fonts\\FRIZQT__.TTF", __size = 12 }
    return setmetatable(o, { __index = function(_, k)
        if k == "SetText" then return function(self, t) self.__text = t or "" end end
        if k == "GetText" then return function(self) return self.__text end end
        if k == "SetFont" then return function(self, f, s, fl) self.__font = f; self.__size = s or self.__size end end
        if k == "GetFont" then return function(self) return self.__font, self.__size, "" end end
        if k == "SetFontObject" then return function() end end
        if k == "GetFontObject" then return function() return GameFontNormal end end
        if k == "SetTextColor" or k == "SetJustifyH" or k == "SetJustifyV"
            or k == "SetAllPoints" or k == "ClearAllPoints" or k == "SetPoint"
            or k == "SetSize" or k == "SetWidth" or k == "SetHeight" or k == "SetParent"
            or k == "SetShown" or k == "Show" or k == "Hide" or k == "SetAlpha"
            or k == "SetWordWrap" or k == "SetNonSpaceWrap" or k == "SetSpacing"
            or k == "SetShadowOffset" or k == "SetShadowColor" or k == "SetDrawLayer"
            or k == "SetTextInsets" then
            return function(self) return self end
        end
        if k == "GetStringWidth" or k == "GetStringHeight" or k == "GetWidth" or k == "GetHeight" then
            return function() return 40 end
        end
        if k == "IsShown" then return function(self) return self.__shown ~= false end end
        return nil
    end })
end

local function newframe(kind, name, parent, template)
    local f = {
        __kind = kind or "Frame",
        __name = name,
        __parent = parent,
        __scripts = {},
        __events = {},
        __shown = true,
        __points = {},
        __width = 100,
        __height = 100,
        __scale = 1,
        __alpha = 1,
        __id = 1,
        __children = {},
        __props = {},
        -- common child keys some templates have
        ScrollBar = nil,
        ScrollUpButton = nil,
        ScrollDownButton = nil,
        ThumbTexture = nil,
        Normal = nil,
        Highlight = nil,
        Pushed = nil,
        Disabled = nil,
    }
    if name then _G[name] = f end

    local function meth(k)
        if k == "SetScript" then
            return function(self, ev, fn) self.__scripts[ev] = fn end
        end
        if k == "HookScript" then
            return function(self, ev, fn)
                local prev = self.__scripts[ev]
                if prev and fn then
                    self.__scripts[ev] = function(...) prev(...); fn(...) end
                else
                    self.__scripts[ev] = fn
                end
            end
        end
        if k == "GetScript" then return function(self, ev) return self.__scripts[ev] end end
        if k == "HasScript" then return function() return true end end
        if k == "RegisterEvent" then
            return function(self, ev)
                self.__events[ev] = true
                eventFrames[ev] = eventFrames[ev] or {}
                eventFrames[ev][#eventFrames[ev] + 1] = self
            end
        end
        if k == "UnregisterEvent" then
            return function(self, ev) self.__events[ev] = nil end
        end
        if k == "UnregisterAllEvents" then
            return function(self) self.__events = {} end
        end
        if k == "RegisterForClicks" or k == "RegisterForDrag" or k == "RegisterUnitEvent"
            or k == "EnableMouse" or k == "EnableMouseWheel" or k == "EnableKeyboard"
            or k == "SetMovable" or k == "SetResizable" or k == "SetClampedToScreen"
            or k == "SetToplevel" or k == "SetFrameStrata" or k == "SetFrameLevel"
            or k == "Raise" or k == "Lower" or k == "SetParent" or k == "SetID"
            or k == "SetIgnoreParentScale" or k == "SetIgnoreParentAlpha"
            or k == "SetDontSavePosition" or k == "SetUserPlaced"
            or k == "SetBackdrop" or k == "SetBackdropColor" or k == "SetBackdropBorderColor"
            or k == "SetHitRectInsets" or k == "SetClampRectInsets" or k == "SetObeyStepOnDrag"
            or k == "SetMinResize" or k == "SetMaxResize" or k == "SetResizeBounds"
            or k == "StartMoving" or k == "StartSizing" or k == "StopMovingOrSizing"
            or k == "SetPropagateKeyboardInput" or k == "SetHyperlinksEnabled"
            or k == "SetAutoFocus" or k == "ClearFocus" or k == "SetFocus"
            or k == "SetNumeric" or k == "SetMaxLetters" or k == "SetMaxBytes"
            or k == "SetPassword" or k == "SetMultiLine" or k == "HighlightText"
            or k == "SetCursorPosition" or k == "SetJustifyH" or k == "SetJustifyV"
            or k == "SetTextInsets" or k == "SetFontObject" or k == "SetFont"
            or k == "SetText" or k == "SetFormattedText" or k == "SetTextColor"
            or k == "SetNormalTexture" or k == "SetPushedTexture" or k == "SetHighlightTexture"
            or k == "SetDisabledTexture" or k == "SetCheckedTexture" or k == "SetDisabledCheckedTexture"
            or k == "SetNormalFontObject" or k == "SetHighlightFontObject"
            or k == "SetDisabledFontObject" or k == "SetChecked" or k == "SetEnabled"
            or k == "Disable" or k == "Enable" or k == "Click" or k == "LockHighlight"
            or k == "UnlockHighlight" or k == "SetButtonState" or k == "SetAttribute"
            or k == "SetOrientation" or k == "SetObeyStepOnDrag" or k == "SetValueStep"
            or k == "SetMinMaxValues" or k == "SetValue" or k == "SetStepsPerPage"
            or k == "SetThumbTexture" or k == "SetDrawLayer" or k == "SetAlpha"
            or k == "SetScale" or k == "SetWidth" or k == "SetHeight" or k == "SetSize"
            or k == "SetPoint" or k == "SetAllPoints" or k == "ClearAllPoints"
            or k == "SetShown" or k == "Show" or k == "Hide" or k == "SetOwner"
            or k == "ClearLines" or k == "AddLine" or k == "AddDoubleLine"
            or k == "NumLines" or k == "SetUnit" or k == "SetSpellByID" or k == "SetItemByID"
            or k == "SetHyperlink" or k == "SetPadding" or k == "AdvanceTime"
            then
            return function(self, a, b, c)
                if k == "SetWidth" then self.__width = a or self.__width end
                if k == "SetHeight" then self.__height = a or self.__height end
                if k == "SetSize" then self.__width = a or self.__width; self.__height = b or self.__height end
                if k == "SetScale" then self.__scale = a or 1 end
                if k == "SetShown" then self.__shown = not not a end
                if k == "Show" then self.__shown = true end
                if k == "Hide" then self.__shown = false end
                if k == "SetText" then self.__text = a end
                if k == "SetValue" then self.__value = a end
                if k == "SetMinMaxValues" then self.__min, self.__max = a, b end
                if k == "SetParent" then self.__parent = a end
                return self
            end
        end
        if k == "GetName" then return function(self) return self.__name end end
        if k == "GetParent" then return function(self) return self.__parent end end
        if k == "GetWidth" then return function(self) return self.__width end end
        if k == "GetHeight" then return function(self) return self.__height end end
        if k == "GetSize" then return function(self) return self.__width, self.__height end end
        if k == "GetLeft" then return function() return 100 end end
        if k == "GetRight" then return function() return 200 end end
        if k == "GetTop" then return function() return 200 end end
        if k == "GetBottom" then return function() return 100 end end
        if k == "GetCenter" then return function() return 150, 150 end end
        if k == "GetNumPoints" then return function() return 1 end end
        if k == "GetPoint" then return function() return "CENTER", UIParent, "CENTER", 0, 0 end end
        if k == "GetScale" or k == "GetEffectiveScale" then return function(self) return self.__scale or 1 end end
        if k == "GetAlpha" then return function(self) return self.__alpha or 1 end end
        if k == "GetFrameLevel" then return function() return 1 end end
        if k == "GetFrameStrata" then return function() return "MEDIUM" end end
        if k == "GetID" then return function(self) return self.__id or 1 end end
        if k == "GetText" then return function(self) return self.__text or "" end end
        if k == "GetValue" then return function(self) return self.__value or 0 end end
        if k == "GetMinMaxValues" then return function(self) return self.__min or 0, self.__max or 1 end end
        if k == "GetObjectType" then return function(self) return self.__kind end end
        if k == "IsObjectType" then return function(self, t) return self.__kind == t or t == "Frame" or t == "Region" end end
        if k == "IsShown" or k == "IsVisible" then return function(self) return self.__shown ~= false end end
        if k == "IsVisible" then return function(self) return self.__shown ~= false end end
        if k == "IsProtected" or k == "IsForbidden" or k == "IsMouseOver" or k == "IsDragging" then
            return function() return false end
        end
        if k == "IsEnabled" then return function() return true end end
        if k == "GetChildren" then return function(self) return unpack(self.__children) end end
        if k == "GetRegions" then return function() end end
        if k == "GetNormalTexture" then
            return function(self)
                self.Normal = self.Normal or newtex()
                return self.Normal
            end
        end
        if k == "GetHighlightTexture" then
            return function(self)
                self.Highlight = self.Highlight or newtex()
                return self.Highlight
            end
        end
        if k == "GetPushedTexture" then
            return function(self)
                self.Pushed = self.Pushed or newtex()
                return self.Pushed
            end
        end
        if k == "GetDisabledTexture" then
            return function(self)
                self.Disabled = self.Disabled or newtex()
                return self.Disabled
            end
        end
        if k == "CreateTexture" then
            return function(self, childName, ...)
                local t = newtex()
                t.__parent = self
                if childName then self[childName] = t; t.__name = childName end
                return t
            end
        end
        if k == "CreateFontString" then
            return function(self, childName, ...)
                local t = newfs()
                t.__parent = self
                if childName then self[childName] = t; t.__name = childName end
                return t
            end
        end
        if k == "CreateLine" then return function() return newtex() end end
        if k == "CreateMaskTexture" then return function() return newtex() end end
        if k == "CreateAnimationGroup" then
            return function()
                local group = {}
                function group:CreateAnimation()
                    local anim = {}
                    setmetatable(anim, { __index = function() return function() return anim end end })
                    return anim
                end
                function group:Play() end
                function group:Stop() end
                function group:SetToFinalAlpha() end
                function group:SetScript() end
                setmetatable(group, { __index = function(_, key)
                    return function(self) return self end
                end })
                return group
            end
        end
        if k == "SetColorTexture" or k == "SetTexture" then
            return function() end
        end
        return nil
    end

    setmetatable(f, {
        __index = function(self, k)
            local m = meth(k)
            if m then return m end
            if type(k) == "string" then
                local prefix = k:match("^(%u%l+)")
                if prefix == "Set" or prefix == "Enable" or prefix == "Disable"
                    or prefix == "Register" or prefix == "Unregister" or prefix == "Clear"
                    or prefix == "Start" or prefix == "Stop" or prefix == "Lock"
                    or prefix == "Unlock" or prefix == "Raise" or prefix == "Lower"
                    or prefix == "Click" or prefix == "Play" or prefix == "Hide"
                    or prefix == "Show" or prefix == "Hook" then
                    return function(self) return self end
                end
                if prefix == "Get" or prefix == "Is" or prefix == "Has" or prefix == "Can" then
                    return function() return nil end
                end
            end
            return nil
        end
    })

    -- Scrollbar-style children used by UIPanelScrollBarTemplate / guide window
    if (template and tostring(template):find("ScrollBar")) or kind == "Slider" then
        f.ScrollUpButton = newframe("Button", name and (name .. "ScrollUpButton") or nil, f)
        f.ScrollDownButton = newframe("Button", name and (name .. "ScrollDownButton") or nil, f)
        f.ScrollUpButton.Normal = newtex()
        f.ScrollUpButton.Highlight = newtex()
        f.ScrollUpButton.Pushed = newtex()
        f.ScrollUpButton.Disabled = newtex()
        f.ScrollDownButton.Normal = newtex()
        f.ScrollDownButton.Highlight = newtex()
        f.ScrollDownButton.Pushed = newtex()
        f.ScrollDownButton.Disabled = newtex()
        f.ThumbTexture = newtex()
        f.thumbTexture = f.ThumbTexture
    end
    return f
end

function CreateFrame(kind, name, parent, template)
    local f = newframe(kind, name, parent, template)
    if parent and parent.__children then
        parent.__children[#parent.__children + 1] = f
    end
    -- ScrollFrame template: attach a ScrollBar
    if template and tostring(template):find("ScrollFrame") then
        f.ScrollBar = newframe("Slider", name and (name .. "ScrollBar") or nil, f, "UIPanelScrollBarTemplate")
        f.ScrollChild = f.ScrollChild or newframe("Frame", nil, f)
    end
    -- UIDropDownMenuTemplate / L_UIDropDownMenuTemplate child regions
    if template and tostring(template):find("DropDown") and name then
        for _, key in ipairs({"Left", "Middle", "Right", "Button", "Text", "Icon"}) do
            local childName = name .. key
            local child
            if key == "Button" then
                child = newframe("Button", childName, f)
            elseif key == "Text" then
                child = newfs()
                child.__name = childName
            else
                child = newtex()
                child.__name = childName
                child.__parent = f
            end
            f[key] = child
            _G[childName] = child
        end
    end
    return f
end
function UnitInBattleground() return false end
function UnitIsPVP() return false end
VOICEMACRO_1_Sc_0 = "Incoming"

UIParent = CreateFrame("Frame", "UIParent")
WorldFrame = CreateFrame("Frame", "WorldFrame")
Minimap = CreateFrame("Frame", "Minimap")
Minimap.GetZoom = function() return 0 end
Minimap.SetZoom = function() end
Minimap.GetZoomLevels = function() return 5 end
MinimapCluster = CreateFrame("Frame", "MinimapCluster")
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame")
WorldMapFrame.pinPools = {}
WorldMapFrame.GetCanvas = function(self) return self end
WorldMapFrame.RemoveAllPinsByTemplate = function() end
WorldMapFrame.EnumeratePinsByTemplate = function() return function() return nil end end
WorldMapFrame.RemovePin = function() end
WorldMapFrame.AcquirePin = function(self) return CreateFrame("Frame", nil, self) end
WorldMapFrame.GetMapID = function() return 1429 end
WorldMapFrame.AddDataProvider = function(self, provider)
        if type(provider) == "table" then
            provider.GetMap = function() return self end
        end
    end
WorldMapFrame.GetMap = function(self) return self end

WorldMapFrame.GetCanvasContainer = function(self) return self end

GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip")
ShoppingTooltip1 = CreateFrame("GameTooltip", "ShoppingTooltip1")
DEFAULT_CHAT_FRAME = CreateFrame("ScrollingMessageFrame", "DEFAULT_CHAT_FRAME")
DEFAULT_CHAT_FRAME.AddMessage = function() end
ChatTypeInfo = { SYSTEM = { r = 1, g = 1, b = 1 } }
UISpecialFrames = {}
StaticPopupDialogs = {}
SlashCmdList = {}
BINDING_HEADER_TARGETING = "Targeting"
HASH_ITEM_QUALITY_COLORS = {}
ITEM_QUALITY_COLORS = {}
RAID_CLASS_COLORS = { WARRIOR = { r = 0.8, g = 0.6, b = 0.4, colorStr = "ffc79c6e" }, MAGE = { r = 0.4, g = 0.8, b = 1, colorStr = "ff3fc7eb" } }
NORMAL_FONT_COLOR = { r = 1, g = 0.8, b = 0 }
HIGHLIGHT_FONT_COLOR = { r = 1, g = 1, b = 1 }
RED_FONT_COLOR = { r = 1, g = 0.1, b = 0.1 }
GREEN_FONT_COLOR = { r = 0.1, g = 1, b = 0.1 }
FONT_COLOR_CODE_CLOSE = "|r"
UIDROPDOWNMENU_MENU_LEVEL = 1
UIDROPDOWNMENU_MENU_VALUE = nil
NUM_BAG_SLOTS = 4
NUM_BANKBAGSLOTS = 7
MAX_PLAYER_LEVEL = 60
LE_PARTY_CATEGORY_HOME = 1
LE_PARTY_CATEGORY_INSTANCE = 2
Enum = { ItemQuality = {}, TooltipDataType = {},
    UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 },
    ItemArmorSubclass = { Generic = 0, Cloth = 1, Leather = 2, Mail = 3, Plate = 4, Cosmetic = 5, Shield = 6, Libram = 7, Idol = 8, Totem = 9, Sigil = 10, Relic = 11 },
    ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Bows = 2, Guns = 3, Mace1H = 4, Mace2H = 5, Polearm = 6, Sword1H = 7, Sword2H = 8, Warglaive = 9, Staff = 10, Bearclaw = 11, Catclaw = 12, Unarmed = 13, Generic = 14, Dagger = 15, Thrown = 16, Obsolete = 17, Crossbow = 18, Wand = 19, Fishingpole = 20 },
    ItemClass = { Consumable = 0, Container = 1, Weapon = 2, Gem = 3, Armor = 4, Reagent = 5, Projectile = 6, Tradegoods = 7, ItemEnhancement = 8, Recipe = 9, Quiver = 11, QuestItem = 12, Key = 13, Misc = 15, Glyph = 16 },
    GameRule = { HardcoreRuleset = 1, RPRuleset = 2, PvPRuleset = 3 },
}

local function fontProto()
    return setmetatable({ __font = "Fonts\\FRIZQT__.TTF", __size = 12 }, { __index = {
        GetFont = function(self) return self.__font, self.__size, "" end,
        SetFont = function(self, f, s) self.__font = f; self.__size = s or 12 end,
        SetTextColor = function() end,
        SetShadowColor = function() end,
        SetShadowOffset = function() end,
        SetJustifyH = function() end,
        SetJustifyV = function() end,
        SetFontObject = function() end,
        GetShadowOffset = function() return 1, -1 end,
        GetShadowColor = function() return 0, 0, 0, 1 end,
    }})
end
function CreateFont(name)
    local f = fontProto()
    if name then _G[name] = f end
    return f
end
GameFontNormal = CreateFont("GameFontNormal")
GameFontNormalSmall = CreateFont("GameFontNormalSmall")
GameFontHighlight = CreateFont("GameFontHighlight")
GameFontHighlightSmall = CreateFont("GameFontHighlightSmall")
GameFontDisable = CreateFont("GameFontDisable")
GameTooltipText = CreateFont("GameTooltipText")
NumberFontNormal = CreateFont("NumberFontNormal")
ChatFontNormal = CreateFont("ChatFontNormal")
SystemFont_Shadow_Med1 = GameFontNormal
BackdropTemplateMixin = {
    OnBackdropLoaded = function() end,
    OnBackdropSizeChanged = function() end,
    SetBackdrop = function() end,
    SetBackdropColor = function() end,
    SetBackdropBorderColor = function() end,
    GetBackdrop = function() return {} end,
}

function GetBuildInfo() return "1.60.1", "71139", "Nov 04 2026", 16001 end
GAME_VERSION_LABEL = "Version"
TOOLTIP_DEFAULT_COLOR = { r = 1, g = 1, b = 1 }
TOOLTIP_DEFAULT_BACKGROUND_COLOR = { r = 0, g = 0, b = 0 }
CONFIRM_BINDER = "Do you want to bind your hearthstone to %s?"
COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED = "You gain %d experience."
ERR_ZONE_EXPLORED = "Discovered: %s"
ERR_QUEST_OBJECTIVE_COMPLETE_S = "%s completed."
GENERAL = "General"
HELP_LABEL = "Help"
POWER_TYPE_EXPERIENCE = "Experience"
FEATURES_LABEL = "Features"
MAP_OPTIONS_TEXT = "Map"
TRACK_QUEST_TOP_SORTING = "Top"
LOCALE_TEXT_LABEL = "Text"
YES = "Yes"
NO = "No"
OKAY = "OK"
CANCEL = "Cancel"
CLOSE = "Close"
SETTINGS = "Settings"
OPTIONS = "Options"
RESET = "Reset"
ENABLE = "Enable"
DISABLE = "Disable"
UNKNOWN = "Unknown"
HOME = "Home"
ALL = "All"
NONE = "None"
function CreateFromMixins(...)
    local o = {}
    Mixin(o, ...)
    return o
end
function CreateVector2D(x, y)
    return { x = x or 0, y = y or 0, GetXY = function(self) return self.x, self.y end, SetXY = function(self, a, b) self.x, self.y = a, b end }
end
GameFontHighlightSmallOutline = CreateFont("GameFontHighlightSmallOutline")
C_GameRules = { IsGameRuleActive = function() return false end }
Enum.GameRule = { HardcoreRuleset = 1, RPRuleset = 2, PvPRuleset = 3 }
C_NamePlate = { GetNamePlates = function() return {} end }
function TargetUnit() end
function GetRaidTargetIndex() return nil end
function SetRaidTarget() end
function UnitIsGroupLeader() return false end
function GetNamePlates() return {} end

C_ActionBar = { FindSpellActionButtons = function() return end, HasBonusActionBar = function() return false end }
function CreateFramePool(frameType, parent, template)
    local pool = { frames = {} }
    function pool:Acquire()
        local f = CreateFrame(frameType, nil, parent, template)
        self.frames[#self.frames+1] = f
        return f
    end
    function pool:Release() end
    function pool:ReleaseAll() end
    return pool
end
CreateUnsecuredTexturePool = function(...)
    return CreateFramePool("Texture", ...)
end
CreateUnsecuredFramePool = CreateFramePool
ITEM_LEVEL_RANGE_CURRENT = "Item level %d to %d"
function GetItemInfoInstant() return 0, "item:0", "INVTYPE", 1, 0, "Miscellaneous", 4 end
C_SpellBook = { }

string.join = string.join or function(d, ...) return table.concat({...}, d) end

WOW_PROJECT_ID = 18
WOW_PROJECT_CAMELOT = 18
WOW_PROJECT_MAINLINE = 1
WOW_PROJECT_CLASSIC = 2
function IsLoggedIn() return true end -- match a /reload so OnEnable runs with ADDON_LOADED

function GetLocale() return "enUS" end
function GetRealmName() return "TestRealm" end
function UnitName(u) return "TestPlayer", "Test" end
function UnitFullName() return "TestPlayer", "TestRealm" end
function UnitGUID(u) return "Player-1-00000001" end
function UnitClass() return "Warrior", "WARRIOR", 1 end
function UnitRace() return "Human", "Human", 1 end
function UnitFactionGroup() return "Alliance", "Alliance" end
function UnitLevel() return 10 end
function UnitXP() return 0 end
function UnitXPMax() return 1000 end
function UnitHealth() return 100 end
function UnitHealthMax() return 100 end
function UnitPower() return 0 end
function UnitPowerMax() return 100 end
function UnitExists() return false end
function UnitIsDead() return false end
function UnitIsDeadOrGhost() return false end
function UnitIsGhost() return false end
function UnitOnTaxi() return false end
function UnitInRaid() return nil end
function UnitInParty() return false end
function UnitIsPlayer() return true end
function UnitIsUnit() return false end
function UnitCanAttack() return false end
function UnitIsFriend() return true end
function UnitAffectingCombat() return false end
function UnitCastingInfo() return end
function UnitChannelInfo() return end
function UnitPosition() return 0, 0, 0, 0 end
function UnitSex() return 2 end
function GetMoney() return 0 end
function GetTime() return now end
function time() return os.time() end
function date(fmt) return os.date(fmt) end
function debugprofilestop() return now * 1000 end
function debugprofilestart() end
function GetFramerate() return 60 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function GetPhysicalScreenSize() return 1920, 1080 end
function securecallfunction(fn, ...) return fn(...) end
securecall = securecallfunction

function InCombatLockdown() return false end
function IsInInstance() return false, "none" end
function IsInGroup() return false end
function IsInRaid() return false end
function IsInGuild() return false end
function GetNumGroupMembers() return 0 end
function GetNumSubgroupMembers() return 0 end
function GetInstanceInfo() return "World", "none", 0, "", 0, 0, false, 0, 0 end
function GetRealZoneText() return "Elwynn Forest" end
function GetZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "" end
function GetMinimapZoneText() return "Northshire" end
function GetBindLocation() return "Northshire" end
function GetMaxPlayerLevel() return 60 end
function UnitOnTaxi() return false end
function IsMounted() return false end
function IsFlying() return false end
function IsFalling() return false end
function IsStealthed() return false end
function IsResting() return false end
function IsMacClient() return false end
function GetCVar(name)
    if name == "questPOI" then return "1" end
    if name == "InputDeviceInterfaceStyle" then return "0" end
    return "0"
end
function SetCVar() end
function GetCVarBool() return false end
function GetCVarDefault() return "0" end
function RegisterCVar() end
function GetAddOnMetadata(n, k)
    if k == "Version" then return "3.1.2" end
    if k == "Title" then return "Nolvus Guides" end
    return ""
end
function GetAddOnInfo() return ADDON_NAME, "Nolvus Guides", "", true, "INSECURE", false end
function IsAddOnLoaded() return false end
function IsAddOnLoadOnDemand() return false end
function LoadAddOn() return false end
function GetNumAddOns() return 1 end
function GetAddOnEnableState() return 2 end
C_AddOns = {
    GetAddOnMetadata = GetAddOnMetadata,
    IsAddOnLoaded = IsAddOnLoaded,
    IsAddOnLoadOnDemand = IsAddOnLoadOnDemand,
    LoadAddOn = LoadAddOn,
    GetAddOnInfo = GetAddOnInfo,
    GetNumAddOns = GetNumAddOns,
    GetAddOnEnableState = function() return 2 end,
}
C_CVar = { GetCVar = GetCVar, SetCVar = SetCVar, GetCVarBool = GetCVarBool }
C_GamePad = { IsEnabled = function() return false end }
C_EventUtils = { IsEventValid = function() return false end }

C_Timer = {
    After = function(sec, fn)
        timers[#timers + 1] = { t = now + (sec or 0), fn = fn }
    end,
    NewTimer = function(sec, fn)
        local rec = { t = now + (sec or 0), fn = fn, cancelled = false }
        rec.Cancel = function() rec.cancelled = true end
        timers[#timers + 1] = rec
        return rec
    end,
    NewTicker = function(sec, fn, times)
        local rec = { cancelled = false, fn = fn }
        rec.Cancel = function() rec.cancelled = true end
        -- run once later; test flushes After-style callbacks
        timers[#timers + 1] = { t = now + (sec or 0), fn = function()
            if not rec.cancelled then fn() end
        end, rec = rec }
        return rec
    end,
}

function FlushTimers()
    local guard = 0
    while guard < 50 do
        guard = guard + 1
        local batch = timers
        if #batch == 0 then break end
        timers = {}
        for _, rec in ipairs(batch) do
            if not rec.cancelled then
                local ok, err = xpcall(rec.fn, function(m) return tostring(m) .. "\n" .. debug.traceback("", 2) end)
                if not ok then fail("timer: " .. tostring(err)) end
            end
        end
    end
end

C_Map = {
    GetBestMapForUnit = function() return 1429 end,
    GetMapInfo = function(id) return { mapID = id, name = "Elwynn Forest", mapType = 3, parentMapID = 1415 } end,
    GetPlayerMapPosition = function()
        return { GetXY = function() return 0.5, 0.5 end, x = 0.5, y = 0.5 }
    end,
    GetWorldPosFromMapPos = function() return 0, CreateVector2D(0, 0) end,
    GetMapWorldSize = function() return 1000, 1000 end,
    GetMapRectOnMap = function() return 0, 1, 0, 1 end,
    GetMapPosFromWorldPos = function() return 0, 0.5, 0.5 end,
    GetMapChildrenInfo = function() return {} end,
    GetMapGroupMembersInfo = function() return {} end,
    GetMapArtLayers = function() return {} end,
    GetExploreText = function() return "" end,
}
C_QuestLog = {
    IsQuestFlaggedCompleted = function() return false end,
    IsOnQuest = function() return false end,
    ReadyForTurnIn = function() return false end,
    GetNumQuestLogEntries = function() return 0 end,
    GetInfo = function() return nil end,
    GetTitleForQuestID = function() return nil end,
    GetLogIndexForQuestID = function() return nil end,
    GetQuestObjectives = function() return {} end,
    RequestLoadQuestByID = nil, -- Forever may lack this; Core already guards it
    GetQuestTagInfo = function() end,
    GetQuestIDForLogIndex = function() end,
    SetSelectedQuest = function() end,
    IsComplete = function() return false end,
}
C_Spell = {
    RequestLoadSpellData = function() end,
    IsSpellDataCached = function() return true end,
    GetSpellInfo = function(id)
        if not id then return end
        return { name = "Spell" .. tostring(id), iconID = 1, castTime = 0, minRange = 0, maxRange = 0, spellID = id, originalIconID = 1 }
    end,
    GetSpellTexture = function() return 1 end,
    GetSpellSubtext = function() return "" end,
    GetSpellCooldown = function() return { startTime = 0, duration = 0, isEnabled = true, isActive = false } end,
    IsCurrentSpell = function() return false end,
    IsSpellKnown = function() return false end,
    IsPlayerSpell = function() return false end,
    IsSpellUsable = function() return true, false end,
}
C_Item = {
    GetItemInfo = function() return end,
    GetItemInfoInstant = GetItemInfoInstant,
    GetItemCount = function() return 0 end,
    GetItemIconByID = function() return 1 end,
    GetItemQualityByID = function() return 1 end,
    DoesItemExistByID = function() return false end,
}
C_Container = {
    GetContainerNumSlots = function() return 16 end,
    GetContainerItemInfo = function() return end,
    GetContainerItemID = function() return end,
    GetContainerItemLink = function() return end,
    PickupContainerItem = function() end,
    GetBagName = function() return "Bag" end,
}
C_GossipInfo = {
    GetOptions = function() return {} end,
    GetAvailableQuests = function() return {} end,
    GetActiveQuests = function() return {} end,
    SelectAvailableQuest = function() end,
    SelectActiveQuest = function() end,
    SelectOption = function() end,
}
C_Calendar = { GetDate = function() return { year = 2026, month = 11, monthDay = 26, weekday = 5 } end, OpenCalendar = function() end }
C_CurrencyInfo = { GetCurrencyInfo = function() return { quantity = 0 } end }
C_DateAndTime = { GetCurrentCalendarTime = function() return { year = 2026, month = 11, monthDay = 26 } end, GetServerTimeLocal = function() return os.time() end }
C_Texture = { GetAtlasInfo = function() return end }
C_Timer = C_Timer
C_Seasons = { HasActiveSeason = function() return false end, GetActiveSeason = function() return 0 end }

function GetSpellInfo(id) local t = C_Spell.GetSpellInfo(id); if t then return t.name, t.rank, t.iconID, t.castTime, t.minRange, t.maxRange, t.spellID end end
function GetSpellTexture() return 1 end
function GetSpellCooldown() return 0, 0, 1 end
function IsSpellKnown() return false end
function IsPlayerSpell() return false end
function IsCurrentSpell() return false end
function GetItemInfo() return end
function GetItemCount() return 0 end
function GetItemIcon() return 1 end
function GetInventoryItemID() return nil end
function GetInventoryItemLink() return nil end
function GetInventorySlotInfo(n) return 1, "INVTYPE" end
function GetNumQuestLogEntries() return 0 end
function GetQuestLogTitle() return end
function SelectQuestLogEntry() end
function GetQuestLogQuestText() return "", "" end
function GetNumQuestLeaderBoards() return 0 end
function GetQuestLogLeaderBoard() return end
function GetQuestLogChoiceInfo() return end
function GetQuestLogRewardInfo() return end
function GetNumGossipAvailableQuests() return 0 end
function GetNumGossipActiveQuests() return 0 end
function GetNumGossipOptions() return 0 end
function GetMerchantNumItems() return 0 end
function GetNumSkillLines() return 0 end
function GetSkillLineInfo() return end
function GetProfessionInfo() return end
function GetProfessions() return end
function GetNumFactions() return 0 end
function GetFactionInfo() return end
function GetNumAbilities() return 0 end
function GetNumTalentTabs() return 0 end
function GetTalentTabInfo() return end
function GetNumTalents() return 0 end
function GetTalentInfo() return end
function GetBindingKey() return nil end
function GetBindingAction() return "" end
function GetBindingText() return "" end
function SetOverrideBinding() end
function SetOverrideBindingClick() end
function ClearOverrideBindings() end
function GetCursorInfo() return end
function ClearCursor() end
function PickupItem() end
function IsAltKeyDown() return false end
function IsControlKeyDown() return false end
function IsShiftKeyDown() return false end
function IsModifierKeyDown() return false end
function GetMouseFocus() return nil end
function GetMouseFoci() return {} end
function PlaySound() end
function PlaySoundFile() end
function ReloadUI() end
function Screenshot() end
function ToggleDropDownMenu() end
function UIDropDownMenu_Initialize() end
function UIDropDownMenu_SetWidth() end
function UIDropDownMenu_SetText() end
function UIDropDownMenu_SetSelectedValue() end
function UIDropDownMenu_SetSelectedID() end
function UIDropDownMenu_GetSelectedValue() end
function UIDropDownMenu_AddButton() end
function UIDropDownMenu_CreateInfo() return {} end
function CloseDropDownMenus() end
function EasyMenu() end
function UIPanelScrollBar_OnValueChanged() end
function UIPanelScrollBarScrollUpButton_OnClick() end
function UIPanelScrollBarScrollDownButton_OnClick() end
function ScrollFrame_OnLoad() end
function ShowUIPanel() end
function HideUIPanel() end
function CloseSpecialWindows() end
function StaticPopup_Show() end
function StaticPopup_Hide() end
function StaticPopup_Visible() return end
function FlashClientIcon() end
function HelpPlate_TooltipHide() end
function GetSpecialisation() return 1 end
function GetSpecialization() return 1 end
function GetLootMethod() return "freeforall", nil, nil end
function GetAutoCompleteResults() return end
function IsUsableItem() return true end
function IsUsableSpell() return true end
function IsAttackSpell() return false end
function IsCurrentItem() return false end
function GetWeaponEnchantInfo() return end
function GetQuestResetTime() return 3600 end
function GetServerTime() return os.time() end
function GetGameTime() return 5, 42 end
function GetNetStats() return 0, 0, 30, 0 end
function GetTalentResetTime() return 0 end
function CalendarGetDate() return 5, 11, 26, 2026 end
function GetCurrentRegion() return 1 end
function GetCurrentRegionName() return "US" end
function GetAreaInfo() return "Elwynn Forest" end
function GetMapNameByID() return "Elwynn Forest" end
function GetPlayerFacing() return 0 end
function GetMirrorTimerProgress() return 0 end
function GetCorpseMapPosition() return 0, 0 end
function GetNumSavedInstances() return 0 end
function RequestTimePlayed() end
function GetRestState() return 2, "", 1 end
function IsQuestFlaggedCompleted() return false end
function GetQuestsCompleted() return {} end
function QueryQuestsCompleted() end
function GetNumAutoQuestPopUps() return 0 end
function GetAutoQuestPopUp() return end
function GetInventoryItemCooldown() return 0, 0, 0 end
function GetContainerNumSlots() return 16 end
function GetContainerItemInfo() return end
function GetContainerItemID() return end
function GetMacroInfo() return end
function GetNumMacros() return 0 end
function CreateMacro() return 1 end
function EditMacro() return 1 end
function DeleteMacro() end
function PickupMacro() end
function GetMacroIndexByName() return 0 end
function GetActionInfo() return end
function GetActionText() return end
function GetActionTexture() return end
function HasAction() return false end
function IsEquippedItem() return false end
function GetAverageItemLevel() return 10, 10 end
function GetNumCompanions() return 0 end
function GetCompanionInfo() return end
function GetAutoCompleteFlag() return 0 end
function SendChatMessage() end
function SendSystemMessage() end
function BNGetNumFriends() return 0 end
function BNGetFriendInfo() return end
function GetChannelName() return 0 end
function JoinChannelByName() end
function GetRegisteredAddonMessagePrefixes() return end
function RegisterAddonMessagePrefix() return true end
function SendAddonMessage() end
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function() end,
    IsAddonMessagePrefixRegistered = function() return true end,
    SwapChatChannelsByChannelIndex = function() end,
}
C_Club = {}
C_PartyInfo = { GetActiveCategories = function() return {} end, GetInviteConfirmationInvalidQueues = function() return {} end }
C_PlayerInfo = { CanPlayerEnterChromieTime = function() return false end }
C_ClassTalents = {}
C_Traits = {}
C_CurrencyInfo = C_CurrencyInfo
C_Reputation = { GetFactionDataByID = function() return end, GetNumFactions = function() return 0 end }
C_TooltipInfo = { GetHyperlink = function() return { lines = {} } end, GetItemByID = function() return { lines = {} } end }

Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        return { GetID = function() return name or "NolvusGuides" end, id = name }
    end,
    RegisterAddOnCategory = function() end,
    GetCategory = function(id) return { GetID = function() return id end } end,
    OpenToCategory = function() end,
    RegisterVerticalLayoutCategory = function() return { GetID = function() return "x" end } end,
}
SettingsPanel = {
    OpenToCategory = function() end,
}
InterfaceOptions_AddCategory = function() end
InterfaceOptionsFrame_OpenToCategory = function() end

function hooksecurefunc(obj, name, hook)
    if type(obj) == "string" then
        hook = name
        name = obj
        obj = _G
    end
    local orig = obj[name]
    if type(orig) ~= "function" then
        obj[name] = hook
        return
    end
    obj[name] = function(...)
        local r = { orig(...) }
        hook(...)
        return unpack(r)
    end
end

function Mixin(obj, ...)
    for i = 1, select("#", ...) do
        local src = select(i, ...)
        if type(src) == "table" then
            for k, v in pairs(src) do obj[k] = v end
        end
    end
    return obj
end
function CopyTable(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do
        n[k] = type(v) == "table" and CopyTable(v) or v
    end
    return n
end
function wipe(t) for k in pairs(t) do t[k] = nil end; return t end
table.wipe = wipe
function MergeTable(a, b) Mixin(a, b); return a end
tinsert = table.insert
tremove = table.remove
tContains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end end
tostringall = function(...) local n = select("#", ...); local r = {}; for i=1,n do r[i] = tostring(select(i,...)) end; return unpack(r,1,n) end
strsplit = function(delim, str, pieces)
    local t = {}
    if str == nil then return end
    delim = delim or " "
    local pat = "[^" .. delim:gsub("(%W)", "%%%1") .. "]+"
    for s in string.gmatch(tostring(str), pat) do t[#t+1] = s; if pieces and #t >= pieces then break end end
    return unpack(t)
end
function strsplittable(delim, str)
    local t = {}
    if str == nil or str == "" then return t end
    delim = delim or " "
    if delim == "" then
        for i = 1, #str do t[i] = str:sub(i, i) end
        return t
    end
    local pat = "(.-)" .. delim:gsub("(%W)", "%%%1")
    local last = 1
    for part, pos in str:gmatch("()" .. pat) do -- fallback below
    end
    local acc, i = "", 1
    -- simple split
    local d = delim
    local start = 1
    while true do
        local s, e = str:find(d, start, true)
        if not s then
            t[#t+1] = str:sub(start)
            break
        end
        t[#t+1] = str:sub(start, s - 1)
        start = e + 1
    end
    return t
end
strjoin = function(d, ...) return table.concat({...}, d) end
strtrim = function(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
strlen = string.len
strmatch = string.match
strfind = string.find
strsub = string.sub
strlower = string.lower
strupper = string.upper
strbyte = string.byte
strchar = string.char
format = string.format
strlenutf8 = string.len
fastrandom = math.random
floor = math.floor
ceil = math.ceil
abs = math.abs
max = math.max
min = math.min
sin = math.sin
cos = math.cos
sqrt = math.sqrt
mod = math.mod or function(a,b) return a % b end
PI = math.pi
function Round(n) return math.floor((n or 0) + 0.5) end
function lerp(a,b,t) return a + (b-a)*t end
function Clamp(v, a, b) if v < a then return a elseif v > b then return b else return v end end
function Saturate(v) return Clamp(v, 0, 1) end
function GetSmoothProgress(v) return v end
function nop() end
function getprinthandler() return print end
function setprinthandler() end
function message(m) print(m) end
function assert(v, m) if not v then error(m or "assertion failed", 2) end; return v end

function FireEvent(event, ...)
    local list = eventFrames[event]
    if not list then return end
    -- copy in case handlers register more
    local snap = { unpack(list) }
    for _, frame in ipairs(snap) do
        if frame.__events[event] then
            local s = frame.__scripts.OnEvent
            if s then
                local ok, err = xpcall(function(...) s(frame, event, ...) end, function(m)
                    return tostring(m) .. "\n" .. debug.traceback("", 2)
                end, ...)
                if not ok then fail("event " .. event .. ": " .. tostring(err)) end
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- TOC / XML loader
-- ---------------------------------------------------------------------------
local function strip_xml_comments(s)
    return (s:gsub("<!%-%-.-%-%->", ""))
end

local function dirname(path)
    return path:match("^(.*)/[^/]+$") or "."
end

local function join(a, b)
    b = b:gsub("\\", "/")
    if b:sub(1,1) == "/" then return b end
    -- resolve ..
    local parts = {}
    for p in (a .. "/" .. b):gmatch("[^/]+") do
        if p == ".." then
            if #parts > 0 then table.remove(parts) end
        elseif p ~= "." then
            parts[#parts+1] = p
        end
    end
    local s = "/" .. table.concat(parts, "/")
    -- Windows-unfriendly but we're on Linux paths starting /workspace
    return s
end

local loadedLua = {}
local addonTable = {}

local function load_lua(path)
    path = path:gsub("\\", "/")
    if loadedLua[path] then return end
    loadedLua[path] = true
    local chunk, err = loadfile(path)
    if not chunk then
        fail("loadfile " .. path .. ": " .. tostring(err))
        return
    end
    local envAddon = addonTable
    if _G.LibStub then
        local AceAddon = LibStub("AceAddon-3.0", true)
        if AceAddon and AceAddon.GetAddon then
            envAddon = AceAddon:GetAddon(ADDON_NAME, true) or envAddon
            addonTable = envAddon
        end
    end
    local ok, err2 = xpcall(function()
        chunk(ADDON_NAME, envAddon)
    end, function(m) return tostring(m) .. "\n" .. debug.traceback("", 2) end)
    if not ok then
        fail("running " .. path .. ": " .. tostring(err2))
    end
end

local function load_xml(path)
    path = path:gsub("\\", "/")
    local f = io.open(path, "r")
    if not f then
        fail("missing xml " .. path)
        return
    end
    local body = strip_xml_comments(f:read("*a"))
    f:close()
    local base = dirname(path)
    -- Lua patterns have no alternation; collect Script and Include separately.
    local tags = {}
    for rel in body:gmatch('<Script%s+file="([^"]+)"') do
        tags[#tags + 1] = { kind = "Script", rel = rel }
    end
    -- Preserve document order by scanning sequentially
    tags = {}
    local pos = 1
    while true do
        local s1, e1, r1 = body:find('<Script%s+file="([^"]+)"', pos)
        local s2, e2, r2 = body:find('<Include%s+file="([^"]+)"', pos)
        if not s1 and not s2 then break end
        local kind, rel, e
        if s1 and (not s2 or s1 < s2) then
            kind, rel, e = "Script", r1, e1
        else
            kind, rel, e = "Include", r2, e2
        end
        tags[#tags + 1] = { kind = kind, rel = rel }
        pos = e + 1
    end
    for _, tag in ipairs(tags) do
        local kind, rel = tag.kind, tag.rel
        local reln = rel:gsub("\\", "/")
        local target = join(base, reln)
        -- some DB xml paths are addon-root relative
        local alt = join(ROOT, reln)
        if kind == "Include" then
            if io.open(target, "r") then
                load_xml(target)
            elseif io.open(alt, "r") then
                load_xml(alt)
            else
                fail("missing include " .. rel .. " from " .. path)
            end
        else
            if io.open(target, "r") then
                load_lua(target)
            elseif io.open(alt, "r") then
                load_lua(alt)
            else
                fail("missing script " .. rel .. " from " .. path)
            end
        end
    end
end

local function load_toc()
    local toc = ROOT .. "/" .. ADDON_NAME .. ".toc"
    local f = io.open(toc, "r")
    if not f then error("missing toc " .. toc) end
    for line in f:lines() do
        line = line:gsub("\r", ""):gsub("%s+$", "")
        if line ~= "" and not line:match("^%s*#") then
            line = line:gsub("%s*%[.*", "")
            line = line:gsub("\\", "/")
            if line ~= "" then
                local path = join(ROOT, line)
                if path:match("%.xml$") or path:match("%.XML$") then
                    load_xml(path)
                else
                    load_lua(path)
                end
            end
        end
    end
    f:close()
end

-- ---------------------------------------------------------------------------
-- AceGUI:Create must fail (not return nil) when a type is missing
-- ---------------------------------------------------------------------------
local function wrap_acegui()
    local AceGUI = LibStub and LibStub("AceGUI-3.0", true)
    if not AceGUI then
        fail("AceGUI-3.0 was not loaded")
        return
    end
    local orig = AceGUI.Create
    function AceGUI:Create(widgetType)
        if not widgetType then
            error("AceGUI:Create(nil)", 2)
        end
        -- GetWidgetVersion is nil / 0 if unregistered
        local ver = self.GetWidgetVersion and self:GetWidgetVersion(widgetType)
        if not ver or ver == 0 then
            -- also check registry
            local reg = self.WidgetRegistry or (self.GetWidgetVersion and nil)
        end
        local widget = orig(self, widgetType)
        if widget == nil then
            error("AceGUI:Create(" .. tostring(widgetType) .. ") returned nil (widget type not registered)", 2)
        end
        return widget
    end
end

-- ---------------------------------------------------------------------------
-- Run
-- ---------------------------------------------------------------------------

-- Slot ids and quest strings used at file load
INVSLOT_HEAD, INVSLOT_NECK, INVSLOT_SHOULDER, INVSLOT_BODY = 1, 2, 3, 4
INVSLOT_CHEST, INVSLOT_WAIST, INVSLOT_LEGS, INVSLOT_FEET = 5, 6, 7, 8
INVSLOT_WRIST, INVSLOT_HAND, INVSLOT_FINGER1, INVSLOT_FINGER2 = 9, 10, 11, 12
INVSLOT_TRINKET1, INVSLOT_TRINKET2, INVSLOT_BACK = 13, 14, 15
INVSLOT_MAINHAND, INVSLOT_OFFHAND, INVSLOT_RANGED, INVSLOT_TABARD = 16, 17, 18, 19
QUEST_MONSTERS_KILLED = "%s slain: %d/%d"
QUEST_ITEMS_NEEDED = "%s: %d/%d"
QUEST_OBJECTS_FOUND = "%s: %d/%d"
-- LibUIDropDownMenu expects XML-created font strings
for list = 1, 3 do
    for btn = 1, 40 do
        local prefix = ("L_DropDownList%dButton%d"):format(list, btn)
        if not _G[prefix] then _G[prefix] = CreateFrame("Button", prefix) end
        _G[prefix .. "NormalText"] = (_G[prefix].CreateFontString and _G[prefix]:CreateFontString(prefix .. "NormalText")) or newfs()
        _G[prefix .. "NormalText"].GetFont = function() return "Fonts\\FRIZQT__.TTF", 10, "" end
        _G[prefix .. "Check"] = newtex()
        _G[prefix .. "UnCheck"] = newtex()
        _G[prefix .. "Highlight"] = newtex()
        _G[prefix .. "ColorSwatch"] = newtex()
        _G[prefix .. "ExpandArrow"] = newtex()
        _G[prefix .. "InvisibleButton"] = CreateFrame("Button", prefix .. "InvisibleButton")
    end
end


do
    local mods = {
        "ITEM_MOD_AGILITY","ITEM_MOD_AGILITY_SHORT","ITEM_MOD_ATTACK_POWER","ITEM_MOD_ATTACK_POWER_SHORT",
        "ITEM_MOD_BLOCK_RATING","ITEM_MOD_BLOCK_RATING_SHORT","ITEM_MOD_CRIT_RANGED_RATING","ITEM_MOD_CRIT_RANGED_RATING_SHORT",
        "ITEM_MOD_CRIT_RATING","ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_SPELL_RATING","ITEM_MOD_CRIT_SPELL_RATING_SHORT",
        "ITEM_MOD_CR_SPEED_SHORT","ITEM_MOD_DAMAGE_PER_SECOND_SHORT","ITEM_MOD_DAMAGE_PER_SECOND_SHORT_RANGED",
        "ITEM_MOD_DEFENSE_SKILL_RATING","ITEM_MOD_DEFENSE_SKILL_RATING_SHORT","ITEM_MOD_DODGE_RATING","ITEM_MOD_DODGE_RATING_SHORT",
        "ITEM_MOD_HEALTH_REGEN","ITEM_MOD_HEALTH_REGEN_SHORT","ITEM_MOD_HIT_RANGED_RATING","ITEM_MOD_HIT_RANGED_RATING_SHORT",
        "ITEM_MOD_HIT_RATING","ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_SPELL_RATING","ITEM_MOD_HIT_SPELL_RATING_SHORT",
        "ITEM_MOD_INTELLECT","ITEM_MOD_INTELLECT_SHORT","ITEM_MOD_MANA_REGENERATION","ITEM_MOD_MASTERY_RATING","ITEM_MOD_MASTERY_RATING_SHORT",
        "ITEM_MOD_PARRY_RATING","ITEM_MOD_PARRY_RATING_SHORT","ITEM_MOD_POWER_REGEN0_SHORT","ITEM_MOD_RANGED_ATTACK_POWER","ITEM_MOD_RANGED_ATTACK_POWER_SHORT",
        "ITEM_MOD_RESILIENCE_RATING","ITEM_MOD_RESILIENCE_RATING_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE","ITEM_MOD_SPELL_HEALING_DONE",
        "ITEM_MOD_SPELL_PENETRATION","ITEM_MOD_SPELL_PENETRATION_SHORT","ITEM_MOD_SPELL_POWER","ITEM_MOD_SPIRIT","ITEM_MOD_SPIRIT_SHORT",
        "ITEM_MOD_STAMINA","ITEM_MOD_STAMINA_SHORT","ITEM_MOD_STRENGTH","ITEM_MOD_STRENGTH_SHORT"
    }
    for _, name in ipairs(mods) do
        _G[name] = _G[name] or name:gsub("ITEM_MOD_", ""):gsub("_SHORT$", ""):gsub("_", " "):lower()
    end
end

INVTYPE_HEAD, INVTYPE_NECK, INVTYPE_SHOULDER, INVTYPE_BODY = "Head", "Neck", "Shoulder", "Shirt"
INVTYPE_CHEST, INVTYPE_ROBE, INVTYPE_WAIST, INVTYPE_LEGS = "Chest", "Robe", "Waist", "Legs"
INVTYPE_FEET, INVTYPE_WRIST, INVTYPE_HAND, INVTYPE_FINGER = "Feet", "Wrist", "Hands", "Finger"
INVTYPE_TRINKET, INVTYPE_CLOAK, INVTYPE_HOLDABLE = "Trinket", "Back", "Held In Off-hand"
INVTYPE_WEAPONMAINHAND, INVTYPE_WEAPONOFFHAND, INVTYPE_WEAPON = "Main Hand", "Off Hand", "One-Hand"
INVTYPE_2HWEAPON, INVTYPE_SHIELD, INVTYPE_RANGED, INVTYPE_RANGEDRIGHT = "Two-Hand", "Shield", "Ranged", "Ranged"
INVTYPE_THROWN, INVTYPE_WAND, INVTYPE_TABARD = "Thrown", "Wand", "Tabard"
SPELL_SCHOOL1_NAME, SPELL_SCHOOL2_NAME = "Holy", "Fire"
SPELL_SCHOOL3_NAME, SPELL_SCHOOL4_NAME = "Nature", "Frost"
SPELL_SCHOOL5_NAME, SPELL_SCHOOL6_NAME = "Shadow", "Arcane"

BACKPACK_CONTAINER = 0
NUM_BAG_FRAMES = 4
NUM_BANKBAGSLOTS = NUM_BANKBAGSLOTS or 7
REAGENTBANK_CONTAINER = -3
BANK_CONTAINER = -1
QuestLogFrame = CreateFrame("Frame", "QuestLogFrame")
QuestLogFrameAbandonButton = CreateFrame("Button", "QuestLogFrameAbandonButton", QuestLogFrame)
QuestFrame = CreateFrame("Frame", "QuestFrame")
GossipFrame = CreateFrame("Frame", "GossipFrame")
MerchantFrame = CreateFrame("Frame", "MerchantFrame")
TaxiFrame = CreateFrame("Frame", "TaxiFrame")
LFG_LIST_SELECT = "Select"
DUNGEONS = "Dungeons"

-- Forever ships a large set of uppercase UI strings. Missing ones fall back to their key
-- so options tables can be built; real functions/tables already on _G are unchanged.
do
    local mt = getmetatable(_G)
    local prev = mt and mt.__index
    setmetatable(_G, {
        __index = function(t, k)
            if type(prev) == "function" then
                local v = prev(t, k)
                if v ~= nil then return v end
            elseif type(prev) == "table" then
                local v = prev[k]
                if v ~= nil then return v end
            end
            if type(k) == "string" and k:match("^[A-Z][A-Z0-9_]*$") then
                return k
            end
            return nil
        end
    })
end

print("Loading TOC from " .. ROOT)

load_toc()
if #failures > 0 then
    io.stderr:write("Load failed with " .. #failures .. " error(s)\n")
    os.exit(1)
end
print("TOC loaded")

wrap_acegui()

-- ADDON_LOADED (IsLoggedIn true => OnInitialize + OnEnable)
print("Firing ADDON_LOADED")
FireEvent("ADDON_LOADED", ADDON_NAME)
FlushTimers()

print("Firing PLAYER_LOGIN")
FireEvent("PLAYER_LOGIN")
FlushTimers()

print("Firing PLAYER_ENTERING_WORLD")
FireEvent("PLAYER_ENTERING_WORLD", true, true) -- isInitialLogin, isReload
FlushTimers()

-- Confirm the three previously failing entry points are now real functions / widgets
local addon = _G[ADDON_NAME] or addonTable
if not addon then
    -- AceAddon stores as GetAddon
    local AceAddon = LibStub("AceAddon-3.0")
    addon = AceAddon:GetAddon(ADDON_NAME, true) or addonTable
end

if not (addon.ui and addon.ui.v2 and type(addon.ui.v2.Initialize) == "function") then
    fail("addon.ui.v2.Initialize is still nil")
end
if type(addon.v2.UpdateGuideWindow) ~= "function" then
    fail("addon.v2.UpdateGuideWindow is still nil")
end
local AceGUI = LibStub("AceGUI-3.0")
if not AceGUI:GetWidgetVersion("NGV2MiniFrame") then
    fail("NGV2MiniFrame was not registered")
end
-- Creating the widget must not return nil
local w = AceGUI:Create("NGV2MiniFrame")
if not w then
    fail("AceGUI:Create('NGV2MiniFrame') returned nil")
end

if #failures > 0 then
    io.stderr:write("Startup finished with " .. #failures .. " error(s)\n")
    os.exit(1)
end
print("OK full startup: ADDON_LOADED, OnInitialize, OnEnable, PLAYER_LOGIN, PLAYER_ENTERING_WORLD")
