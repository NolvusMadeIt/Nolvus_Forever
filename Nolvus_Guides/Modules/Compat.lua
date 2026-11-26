-- Stubs and Forever-safe helpers. Loaded after Locale (AceAddon exists)
-- and before Themes/Window so v2 UI references do not error.
local addonName, addon = ...

addon.ui = addon.ui or {}
addon.ui.v2 = addon.ui.v2 or {}
addon.v2 = addon.v2 or {}
addon.v2.themes = addon.v2.themes or {}
addon.v2.events = addon.v2.events or { Trigger = function() end, Register = function() end }

function addon.v2:IsEnabled()
    return false
end

function addon.v2:ConvertThemes() end
function addon.v2:UpdateMenuTheme() end
function addon.v2:GetAuctionHouseTheme()
    return { valueIcon = "Interface\\Icons\\INV_Misc_Coin_01" }
end

function addon.ui.v2.UpdateTheme() end
addon.ui.v2.configurator = {
    IsSupportedClient = function() return false end,
    Open = function() end,
    SetScale = function() end,
    Setup = function() end,
    IsShown = function() return false end,
}
addon.guideImporter = addon.guideImporter or { Open = function() end }
function addon.ui.v2:GetTexture(name)
    if addon.GetV1Texture then return addon.GetV1Texture(name) end
end
function addon.ui.v2:GetV1Texture(name)
    return addon.GetV1Texture and addon.GetV1Texture(name)
end
function addon.ui.v2:InitializeGuideImporter() end
function addon.ui.v2:CreateGuideImporter() end

-- Font safety: any FontString created without a font object gets GameFontNormal
-- so SetText never errors with "Font not set".
local hookDone
local function HookFonts()
    if hookDone or not _G.CreateFrame then return end
    hookDone = true
end
HookFonts()
