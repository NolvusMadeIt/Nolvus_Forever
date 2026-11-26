local addonName, addon = ...
local L = addon.locale.Get
local fmt = string.format

local themes = {}
local UnitName = addon.GetUnitName
addon.themes = themes

themes['Nolvo Dusk'] = {
    name = 'Nolvo Dusk',
    background = {0.095, 0.115, 0.178, 0.97},
    bottomFrameBG = {0.11, 0.133, 0.203, 0.98},
    bottomFrameHighlight = {0.139, 0.166, 0.249, 1},
    displayName = L("Nolvo Dusk"),
    mapPins = {0.90, 0.73, 0.40, 1},
    tooltip = "|cFFCE7BFF", -- AARRGGBB
    texturePath = "Interface/AddOns/" .. addonName .. "/Textures/",
    headerTexture = "banner",
    font = _G.GameFontNormal:GetFont(),
    textColor = {0.967, 0.974, 0.991},
    applicable = function() return true end,
    author = "Nolvus",
    bgTextures = {edge = "Interface\\Tooltips\\UI-Tooltip-Background", bottom = "Interface\\Tooltips\\UI-Tooltip-Background"},
    edges = {
        edge = "Interface\\Tooltips\\UI-Tooltip-Border",
        guideName = "Interface\\Tooltips\\UI-Tooltip-Border"
    }
}

-- Built-in themes must provide all properties
themes['Nolvo Ember'] = {
    name = 'Nolvo Ember',
    background = {19 / 255, 0 / 255, 0 / 255, 1},
    bottomFrameBG = {31 / 255, 0 / 255, 0 / 255, 1},
    bottomFrameHighlight = {81 / 255, 0 / 255, 0 / 255, 1},
    displayName = L("Nolvo Ember"),
    mapPins = {0.9, 0.1, 0.1, 1},
    tooltip = "|c0000C1FF", -- AARRGGBB
    texturePath = "Interface/AddOns/" .. addonName .. "/Textures/Hardcore/",
    headerTexture = "banner",
    font = _G.GameFontNormal:GetFont(),
    textColor = {1, 1, 1},
    -- applicable = function() return addon.settings.profile.hardcore end,
    -- applicable = true,
    applicable = function() return not NolvusGuidesChar.GA end,
    author = "Nolvus",
    bgTextures = {edge = "Interface/Tooltips/UI-Tooltip-Background", bottom = "Interface/Tooltips/UI-Tooltip-Background"},
    edges = {
        edge = "Interface/AddOns/" .. addonName .. "/Textures/Hardcore/ng-borders",
        guideName = "Interface/AddOns/" .. addonName .. "/Textures/Hardcore/ng-borders"
    }
}

themes['Savanna'] = {
    name = 'Savanna',
    background = {0.118, 0.090, 0.051, 0.95},
    bottomFrameBG = {0.071, 0.055, 0.039, 0.97},
    bottomFrameHighlight = {1.00, 0.82, 0.00, 0.14},
    displayName = L("Savanna"),
    mapPins = {1.00, 0.82, 0.00, 1},
    tooltip = "|c0000C1FF", -- AARRGGBB
    texturePath = "Interface/AddOns/" .. addonName .. "/Textures/GoldAssistant/",
    headerTexture = "banner",
    font = _G.GameFontNormal:GetFont(),
    textColor = {1, 1, 1},
    applicable = function() return true end,
    -- applicable = true,
    author = "Nolvus"
}

local classColor = _G.RAID_CLASS_COLORS[select(2, UnitClass("player"))]
themes['Nolvo Night'] = {
    name = 'Nolvo Night',
    background = {0.039, 0.051, 0.086, 0.97},
    borderColor = {0.075, 0.094, 0.149, 1},
    bottomFrameBG = {0.051, 0.066, 0.11, 0.98},
    bottomFrameHighlight = {classColor.r, classColor.g, classColor.b, 128 / 255},
    displayName = L("Nolvo Night"),
    mapPins = {classColor.r, classColor.g, classColor.b, 1},
    tooltip = "|c" .. classColor.colorStr,
    texturePath = "Interface/AddOns/" .. addonName .. "/Textures/DarkMode/",
    headerTexture = "banner",
    font = _G.GameFontNormal:GetFont(),
    textColor = {1, 1, 1},
    applicable = function() return not NolvusGuidesChar.GA end,
    -- applicable = true,
    author = "Bypass"
}

themes['Nolvo Grove'] = {
    name = 'Nolvo Grove',
    background = {6 / 255, 23 / 255, 12 / 255, 1},
    bottomFrameBG = {9 / 255, 34 / 255, 17 / 255, 1},
    bottomFrameHighlight = {4 / 255, 113 / 255, 65 / 255, 1},
    displayName = L("Nolvo Grove"),
    mapPins = {0 / 255, 203 / 255, 66 / 255, 1},
    tooltip = "|cFFCE7BFF", -- AARRGGBB
    texturePath = "Interface/AddOns/" .. addonName .. "/Textures/Green/",
    headerTexture = "banner",
    font = _G.GameFontNormal:GetFont(),
    textColor = {1, 1, 1},
    applicable = function() return not NolvusGuidesChar.GA end,
    author = "Nolvus",
    bgTextures = {edge = "Interface/Tooltips/UI-Tooltip-Background", bottom = "Interface/Tooltips/UI-Tooltip-Background"},
    edges = {
        edge = "Interface/AddOns/" .. addonName .. "/Textures/Green/ng-borders",
        guideName = "Interface/AddOns/" .. addonName .. "/Textures/Green/ng-borders"
    }
}

addon.customThemeBase = CopyTable(themes['Nolvo Dusk'])
addon.customThemeBase.name = "Custom"
addon.customThemeBase.displayName = _G.CUSTOM
addon.customThemeBase.applicable = true
local name,lastName = UnitName("player")
if lastName and lastName ~= "" then
    name = format("%s %s", name, lastName)
end
addon.customThemeBase.author = name or L "Unknown"
addon.customThemeBase.bgTextures.guideName = "Interface/Tooltips/UI-Tooltip-Background"

addon.guideTextColors = {}

-- TODO move into themes
addon.guideTextColors.default = {
    ["NG_FRIENDLY_"] = "FF00FF25",
    ["NG_ENEMY_"] = "FFFF5722",
    ["NG_LOOT_"] = "FF00BCD4",
    ["NG_WARN_"] = "FFFCDC00",
    ["NG_PICK_"] = "FFDB2EEF",
    ["NG_BUY_"] = "FF0E8312"
}

local function themeApplies(applicable, isTable)
    if applicable == nil then
        return true
    elseif type(applicable) == "boolean" then
        return applicable
    elseif type(applicable) == "function" then
        return applicable()
    elseif type(applicable) == "table" and not isTable then
        return themeApplies(applicable.applicable, true)
    end
end

local function GetDefaultTheme()
    local guideTheme = addon.currentGuide and addon.currentGuide.theme

    if addon.v2:IsEnabled() then
        if guideTheme and addon.v2.themes[guideTheme] then
            return addon.v2.themes[guideTheme]
        elseif NolvusGuidesChar.GA and addon.v2.themes['Savanna'] then
            return addon.v2.themes['Savanna']
        elseif addon.settings.profile.hardcore and addon.v2.themes['Nolvo Ember'] then
            return addon.v2.themes['Nolvo Ember']
        end
        return addon.v2.themes['Nolvo Dusk V2']
    end

    if guideTheme and themes[addon.currentGuide.theme] then
        return themes[addon.currentGuide.theme]
    elseif NolvusGuidesChar.GA then
        return themes['Savanna']
    elseif addon.settings.profile.hardcore then
        return themes['Nolvo Ember']
    end

    return themes['Nolvo Dusk']
end

function addon:UsesDefaultTheme()
    local profile = self.settings and self.settings.profile
    local theme = profile and profile.activeTheme

    return theme == 'Default' or theme == 'Nolvo Dusk' or theme == 'Nolvo Dusk V2'
end

function addon:LoadActiveTheme()
    if self.activeTheme and not self.settings.profile.enableThemeLiveReload then return self.activeTheme end

    local applicableTheme = addon.settings.profile.activeTheme
    local v2Enabled = addon.v2:IsEnabled()
    local useDefaultTheme = self:UsesDefaultTheme()

    if applicableTheme == 'Default' then
        applicableTheme = 'Nolvo Dusk'

        addon.settings.profile.activeTheme = applicableTheme
    end

    if v2Enabled then
        if applicableTheme == 'Nolvo Dusk' then
            applicableTheme = 'Nolvo Dusk V2'

            addon.settings.profile.activeTheme = applicableTheme
        end
    elseif addon.v2.themes[applicableTheme] and themes[addon.v2.themes[applicableTheme].name] then
        applicableTheme = addon.v2.themes[applicableTheme].name
        addon.settings.profile.activeTheme = applicableTheme
    end

    local defaultTheme = GetDefaultTheme()
    local fallbackTheme = themes[defaultTheme.name] or defaultTheme
    local selectedTheme = v2Enabled and addon.v2.themes[applicableTheme]
    local newTheme = useDefaultTheme and fallbackTheme or
                         themes[selectedTheme and selectedTheme.name or applicableTheme] or fallbackTheme

    -- Reset theme to default if selected goes away

    if not (newTheme and themeApplies(selectedTheme or newTheme)) then newTheme = fallbackTheme end

    addon.activeTheme = newTheme

    local NolvusGuidesWindow = addon.NolvusGuidesWindow

    if newTheme.bgTextures then
        for name, frame in pairs(NolvusGuidesWindow.backdrop) do
            frame.bgFile = newTheme.bgTextures[name] or NolvusGuidesWindow.defaultBackground[name]
        end
    end

    NolvusGuidesWindow.backdrop.edge.edgeFile = addon.GetV1Texture("borders") or NolvusGuidesWindow.defaultEdges.edge
    NolvusGuidesWindow.backdrop.guideName.edgeFile = addon.GetV1Texture("borders") or NolvusGuidesWindow.defaultEdges.guideName
    NolvusGuidesWindow.backdrop.bottom.edgeFile = nil

    if newTheme.edges then
        local frame
        for name, texture in pairs(newTheme.edges) do
            frame = NolvusGuidesWindow.backdrop[name]
            frame.edgeFile = texture
        end
    end

    -- TOOD fix legacy calls
    addon.colors = addon.activeTheme

    addon.font = addon.activeTheme.font

    return addon.activeTheme
end

function addon:ReloadTheme()
    if not self.settings.profile.enableThemeLiveReload then return end

    self:RegisterTheme(CopyTable(self.settings.profile.customTheme))
    if not self.v2:IsEnabled() then self.v2:ConvertThemes() end
    self:UpdateTheme(true)

    if self.v2:IsEnabled() then
        self.v2:UpdateGuideWindow()
        self.v2:GetGuideWindow():UpdateTheme({})

        self.v2:UpdateActiveStepTheme()
    end

    if self.guideImporter then self.guideImporter:UpdateTheme() end
    self.ui.v2.configurator:UpdateTheme()
end

function addon:GetThemeOptions()
    local themeOptions = {}
    local selectedThemes = addon.v2:IsEnabled() and addon.v2.themes or themes

    for k, t in pairs(selectedThemes) do
        if themeApplies(t.applicable) then
            if k == 'Custom' then
                themeOptions[k] = t.displayName
            else
                themeOptions[k] = fmt("%s by %s", t.displayName, t.author)
            end
        end
    end

    return themeOptions
end

function addon:RegisterTheme(theme)
    if not theme then return end

    if not theme['name'] or not theme['author'] then
        self.comms.PrettyPrint(L "Theme missing name or author")
        return
    end

    for k, _ in pairs(themes['Nolvo Dusk']) do
        if not theme[k] and k ~= 'name' and k ~= 'author' then
            self.comms.PrettyDebug("%s theme missing %s using default", theme.name, k)

            theme[k] = themes['Nolvo Dusk'][k]
        end
    end

    if not themeApplies(theme.applicable) then
        self.comms.PrettyPrint(L "%s does not apply to current mode, importing anyway", theme.name)
    end

    themes[theme.name] = theme

    if self.v2:IsEnabled() then self.v2:ConvertThemes() end
end

-- Blizzard art only; this addon does not ship third-party texture files.
local NG_ART = {
    logo = "Interface\\Icons\\INV_Misc_Book_09",
    cog = "Interface\\Buttons\\UI-OptionsButton",
    borders = "Interface\\Tooltips\\UI-Tooltip-Border",
    banner = "Interface\\Tooltips\\UI-Tooltip-Background",
    ["btn-blank"] = "Interface\\Buttons\\UI-Quickslot2",
    ["btn-close"] = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up",
    checked = "Interface\\Buttons\\UI-CheckBox-Check",
    scrollbar = "Interface\\Buttons\\UI-ScrollBar-Knob",
    ["scrollbar_up"] = "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up",
    ["scrollbar_down"] = "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up",
    ["scrollbar_knob"] = "Interface\\Buttons\\UI-ScrollBar-Knob",
    arrow = "Interface\\Minimap\\MiniMap-TrackingArrow",
    ["dropdown-chevron"] = "Interface\\ChatFrame\\ChatFrameExpandArrow",
    ["skip-step-hover"] = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
    ["icon-stopwatch"] = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    ["icon-speed"] = "Interface\\Icons\\Spell_Nature_Earthbind",
    ["icon-route"] = "Interface\\Icons\\INV_Misc_Map_01",
    ["icon-group"] = "Interface\\Icons\\INV_Misc_GroupNeedMore",
}
function addon.GetV1Texture(name)
    if not name then return end
    if NG_ART[name] then return NG_ART[name] end
    if name:match("^[A-Z]+$") then
        return "Interface\\Icons\\ClassIcon_" .. name
    end
    if name:find("croll") then
        return NG_ART.scrollbar
    end
    return NG_ART.logo
end

function addon:ImportCustomThemes()
    -- Register empty custom theme
    self:RegisterTheme(CopyTable(self.settings.profile.customTheme))

    if not _G.NolvusGuidesThemes then return end

    -- TODO use loop to strip array?
    for _, theme in pairs(_G.NolvusGuidesThemes) do self:RegisterTheme(theme) end

    wipe(_G.NolvusGuidesThemes)
end

addon.v2 = addon.v2 or {}
addon.v2.themes = {}

addon.v2.themes['Nolvo Dusk V2'] = {
    author = "Nolvus",
    displayName = "Nolvo Dusk V2",
    name = 'Nolvo Dusk',
    version = 2,
    applicable = function() return addon.v2:IsEnabled() end,
    font = _G.GameFontNormal:GetFont(),
    mapPins = {26 / 255, 28 / 255, 48 / 255, 0.95}, -- #1A1C30F2
    headerTexture = {
        path = addon.ui.v2:GetTexture("banner"),
        texCoords = {0, 1, 0, 63 / 64}
    },
    guideWindow = {
        logo = addon.GetV1Texture("logo"),
        settingsIcon = addon.GetV1Texture("cog"),
        guideSelectIcon = addon.GetV1Texture("logo")
    },
    auctionHouse = {
        upgradeRatioColor = "|cffffff00",
        upgradeEPColor = "|cffff00ff",
        upgradeIcon = addon.GetV1Texture("logo"),
        valueIcon = addon.GetV1Texture("logo"),
        legacyUpgradeIcon = addon.GetV1Texture("logo"),
        legacyValueIcon = "Interface/GossipFrame/VendorGossipIcon.blp"
    },
    navigationArrow = addon.GetV1Texture("arrow"),

    backgroundColors = {
        common = {26 / 255, 28 / 255, 48 / 255, 0.95}, -- #1A1C30F2
        guideName = {26 / 255, 28 / 255, 48 / 255, 1}, -- #1A1C30FF
        guideWindow = {7 / 255, 8 / 255, 19 / 255, 0.95}, -- #070813F2
        scrollbar = {1 / 255, 1 / 255, 11 / 255, 1}, -- #01010BFF
        guideSelector = {57 / 255, 51 / 255, 95 / 255, 1}, -- #39335FFF
        inactivePartyTab = {32 / 255, 33 / 255, 49 / 255, 1}, -- #202131FF
        activeStepCheckbox = {5 / 255, 7 / 255, 19 / 255, 1}, -- #050713FF
        activeStepCheckboxChecked = {17 / 255, 132 / 255, 1, 1} -- #118401FF
    },

    borderColors = {
        common = {55 / 255, 62 / 255, 109 / 255, 1}, -- #373E6DFF
        commonEdge = {184 / 255, 190 / 255, 215 / 255, 1}, -- #B8BED7FF
        inactivePartyTab = {62 / 255, 66 / 255, 102 / 255, 1}, -- #3E4266FF
        activeStepCheckboxChecked = {17 / 255, 132 / 255, 1, 1} -- #118401FF
    },

    edge = {
        edgeFile = addon.ui.v2:GetTexture("borders"),
        edgeSize = 1,
        texCoords = {
            top = {0, 0.25, 0, 1},
            bottom = {0.25, 0.5, 0, 1},
            left = {0.5, 0.75, 0, 1},
            right = {0.75, 1, 0, 1}
        }
    },

    textColor = {
        common = {210 / 255, 210 / 255, 220 / 255, 1}, -- #D2D2DCFF
        title = {24 / 255, 210 / 255, 255 / 255, 1}, -- #18D2FFFF
        inactivePartyTab = {0.62, 0.62, 0.72, 1} -- #9E9EB8FF
    }
}

function addon.v2:ConvertThemes()
    local convertedBorderColors = {"common", "inactivePartyTab", "activeStepCheckboxChecked"}
    local convertedTextColors = {"common", "title", "inactivePartyTab"}

    local baseTheme = self.themes['Nolvo Dusk V2']
    local converted, edgeColor, backgroundColors, borderColors, textColor, sourceVersion, existingTheme

    for name, source in pairs(addon.themes) do
        sourceVersion = source.version or 1
        existingTheme = self.themes[name]

        if not (existingTheme and existingTheme.version and sourceVersion < existingTheme.version) then
            if name ~= 'Nolvo Dusk' then
                converted = CopyTable(baseTheme)
                converted.backgroundColors = CopyTable(baseTheme.backgroundColors)
                converted.borderColors = CopyTable(baseTheme.borderColors)
                converted.edge = CopyTable(baseTheme.edge)
                converted.textColor = CopyTable(baseTheme.textColor)
                edgeColor = CopyTable(source.bottomFrameHighlight)
                backgroundColors = converted.backgroundColors
                borderColors = converted.borderColors
                textColor = converted.textColor

                converted.font = source.font
                converted.displayName = source.displayName
                converted.author = source.author
                converted.name = name
                converted.version = sourceVersion
                converted.headerTexture = {path = source.texturePath .. source.headerTexture, texCoords = {0, 1, 0, 1}}
                converted.guideWindow = {
                    logo = source.texturePath .. "logo",
                    settingsIcon = source.texturePath .. "cog",
                    guideSelectIcon = addon.GetV1Texture("logo")
                }
                converted.navigationArrow = addon.GetV1Texture("arrow")
                converted.edge.edgeFile = source.bgTextures and source.bgTextures.edge or "Interface/Tooltips/UI-Tooltip-Background"
                converted.applicable = source.applicable

                backgroundColors.common = CopyTable(source.background)
                backgroundColors.inactivePartyTab = CopyTable(source.bottomFrameBG)
                backgroundColors.guideSelector = CopyTable(source.bottomFrameBG)
                backgroundColors.guideWindow = CopyTable(source.background)
                backgroundColors.scrollbar = CopyTable(source.bottomFrameBG)
                backgroundColors.activeStepCheckbox = CopyTable(source.background)
                backgroundColors.activeStepCheckboxChecked = CopyTable(source.mapPins)
                for _, key in ipairs(convertedBorderColors) do borderColors[key] = edgeColor end
                borderColors.commonEdge = source.borderColor and CopyTable(source.borderColor) or edgeColor
                for _, key in ipairs(convertedTextColors) do textColor[key] = CopyTable(source.textColor) end
                converted.mapPins = CopyTable(backgroundColors.common)

                self.themes[name] = converted
            end
        end
    end
end

function addon.v2:GetTheme()
    if not addon.activeTheme then return self.themes['Nolvo Dusk V2'] end
    if addon.activeTheme.backgroundColors then return addon.activeTheme end
    return self.themes[addon.activeTheme.name] or self.themes['Nolvo Dusk V2']
end

function addon.v2:GetAuctionHouseTheme()
    local theme = self:GetTheme()

    return theme.auctionHouse or self.themes['Nolvo Dusk V2'].auctionHouse
end
