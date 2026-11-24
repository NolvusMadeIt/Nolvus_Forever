Nolvus Guides - third-party licences
====================================

Nolvus Guides' own code is under the GPL-3.0 (LICENSE in the addon folder).

FlareUI (https://github.com/malkkav/FlareUI)
    Copyright (c) 2026 Malkkav, MIT License ................ FlareUI-MIT.txt
    Nolvus Guides' window and UI kit follow FlareUI's settings window: its layout, spacing, list
    rows, button faces, round game icons and NEW tags (methods and code adapted from
    Settings/Panel.lua and Settings/Registry.lua). No FlareUI art, bar textures or icons
    (Media/Art, Media/Bars, Media/Icons) are included; every texture used is the game's own
    (and Nolvus Guides' own blank mask, Media/UI/empty.tga, for a faded-out minimap, and its own
    chat header icons, Media/UI/chat-*.tga).
    Module code ported from FlareUI (QoL/Flare*.lua, Core/Automation.lua): JunkDelete.lua,
    ItemStats.lua, Fishing.lua, Tweaks.lua, TweaksCVars.lua, ZoneText.lua, GamepadMode.lua and
    FlightDestinations.lua, Bags.lua, LootWindow.lua, LootRolls.lua, LootFeed.lua, XPBar.lua,
    Minimap.lua, MinimapBag.lua, MinimapEye.lua, MinimapVehicle.lua, MinimapDurability.lua,
    Tooltips.lua and Chat.lua, with translations from its Locales/. FlareUI's Edit Mode library is not included: QoL/FlareCompat.lua
    has Nolvus Guides' own small stand-in for moving those frames in Blizzard's Edit Mode.

Account Wide Interface Settings (https://github.com/NinerBull/AccWideUILayoutSelection)
    Copyright (c) 2026 NinerBull, MIT License ...... AccountWideInterfaceSettings.txt
    The list of synced settings in QoL/FlareSync.lua (Sync Blizzard UI) comes from it, by way of
    FlareUI's Modules/TweaksCVars.lua.

ForeverLootRoll (https://www.curseforge.com/wow/addons/foreverlootroll)
    By AKIMRX, MIT License ........................... ForeverLootRoll.txt
    The roll and loot history handling in QoL/FlareLootRolls.lua, by way of FlareUI's
    Modules/LootRolls.lua.

Fonts (Media/Fonts)
    Fira Sans, Fira Mono, Inter, Open Sans - SIL Open Font License 1.1 (the *-OFL.txt files)
