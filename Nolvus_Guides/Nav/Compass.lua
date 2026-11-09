--[[
    Nolvus Guides - Compass (plugin) v1.5.1-forever - Compass.lua (Forever Year-1; Zygor-style chrome; no delves/WQ): a compass strip across the top of the screen.
    v1.4.9: moved out of Nolvus_Guides into its own addon (Nolvus_Guides). Settings and learned
    NPC spots live in this plugin's NolvusCompassDB (Init.lua); the settings page is registered into
    Nolvus Guides' Options through the old plugin API:RegisterSettings (Register.lua).
    A line with arrow ends, N / E / S / W, a centre marker, and the world-map icons around you placed by bearing,
    each with its distance above it. Quest objectives are always shown; every other icon type has its own checkbox
    (Options > Compass). Verified against wow-ui-source live 12.1.5 (70448):
      APIs  Blizzard_APIDocumentationGenerated/*Documentation.lua (names, args, returns, SecretArguments)
      icons Blizzard_UIPanels_Game/Mainline/MapLegendFrame.lua (the world map legend: one atlas per pin type),
            the map data providers in Blizzard_SharedMapDataProviders (which API feeds which pin, and how its
            texture is set: atlasName, "%s-%s" textureKit prefix, or Interface/Minimap/POIIcons + GetPOITextureCoords)
      arrow talents-arrow-head-yellow (Blizzard_SharedTalentUI/Blizzard_SharedTalentEdgeTemplates.lua L142). v1.4.8a:
            the image itself (wago.tools file 4556093, 953-981 x 148-172) points down, so -pi/2 / +pi/2 = left / right
    Restrictions: every map API here takes "SecretArguments = AllowedWhenUntainted" (we only pass plain numbers);
    anything that comes back secret (issecretvalue, FrameScriptDocumentation) is skipped. In instances
    C_Map.GetPlayerMapPosition and GetPlayerFacing return nil: the strip then shows "No position here" and no icons.
    NPC services (v1.4.8b): no API returns their positions (MinimapDocumentation.lua has tracking on/off only), so they
    are LEARNED: when you open one (PLAYER_INTERACTION_MANAGER_FRAME_SHOW, PlayerInteractionManagerDocumentation.lua
    L109, type = Enum.PlayerInteractionType) your own map position is saved per account (v1.4.9: NolvusCompassDB.spots),
    keyed by the NPC's npcID + map. Icons: the minimap tracking icon for that filter (C_Minimap.GetTrackingInfo
    texture, matched by C_Minimap.GetTrackingFilter filterID = Enum.MinimapTrackingFilter), else the minimap atlas.
]]
local ADDON, ns = ...
-- Nolvus Guides: the compass strip lives in the addon now. Its settings are in
-- Options > Guide > Arrow & routes > Compass (the compass.* settings); the NPC
-- spots it learns are kept per account in NolvusCompassDB.spots.
local NS = {}
ns.Compass = NS
ns.RegisterDefaults("compass", { on = true, width = 600, y = 30, scale = 1, fov = 180, hide = "never", range = 1000, focus = true, focusName = true })
do
	local MAP = { compassOn = "on", compassWidth = "width", compassScale = "scale", compassFov = "fov", compassRange = "range",
		compassFocus = "focus", compassFocusName = "focusName" }
	local function get(k) local ok, v = pcall(ns.Get, "compass." .. k); if ok then return v end end
	local PROXY = setmetatable({}, { __index = function(_, k)
		local m = MAP[k]
		if m then return get(m) end
		if k == "compassY" then local v = get("y"); return v and -v end
		if k == "compassHideInstance" then local h = get("hide"); return h == "instances" or h == "both" end
		if k == "compassHideCombat" then local h = get("hide"); return h == "combat" or h == "both" end
		return nil
	end, __newindex = function() end })
	NS.GetDB = function() return PROXY end
	NS.NPCDB = function()
		NolvusCompassDB = type(NolvusCompassDB) == "table" and NolvusCompassDB or {}
		NolvusCompassDB.spots = type(NolvusCompassDB.spots) == "table" and NolvusCompassDB.spots or {}
		return NolvusCompassDB
	end
	ns.On("SETTING_CHANGED", function(path)
		if type(path) == "string" and (path == "" or path:find("^compass") or path == "nav.distanceUnit") and NS.ApplyCompass then pcall(NS.ApplyCompass) end
	end)
end
local function DB() return NS.GetDB and NS.GetDB() or nil end
-- v1.6.0: 9 settings; every other compass option is fixed at its default (a value saved before is ignored and removed)
local KEEP9 = {compassOn = true, compassWidth = true, compassY = true, compassScale = true, compassFov = true,
    compassHideInstance = true, compassHideCombat = true, compassRange = true, compassFocus = true, compassFocusName = true}
local function Opt(k, def)
    if k == "compassUnits" then   -- follows Nolvus Guides's Navigation > Distance unit
        local ok, m = pcall(ns.Get, "nav.distanceUnit")
        return (ok and m == "metres") and "m" or "yd"
    end
    if not KEEP9[k] and (k:match("^compass") or k:match("^cpNpc_")) and k ~= "compassClearNPC" then return def end
    local db = DB(); local v = db and db[k]; if v == nil then return def end; return v
end
NS.KEEP9 = KEEP9
local function Try(f, ...) if type(f) ~= "function" then return nil end local r = {pcall(f, ...)} if r[1] then return unpack(r, 2) end end
local function Secret(v) return issecretvalue and v ~= nil and issecretvalue(v) or false end
local PI, TWO = math.pi, 2 * math.pi

-- icon types (key, label, default, tip). Quest objectives are not here: always on.
local TYPES = {
    {"cpOffers", "Quest givers", true, "Quests you can pick up (the map's '!'): C_QuestLine.GetAvailableQuestLines."},
    {"cpWorldQuests", "World quests", false, "C_TaskQuest.GetQuestsOnMap, world quests (C_QuestLog.IsWorldQuest)."},
    {"cpBonus", "Bonus objectives", false, "C_TaskQuest.GetQuestsOnMap, the ones that aren't world quests."},
    {"cpRares", "Rares", true, "Vignettes whose map icon is VignetteKill / VignetteKillElite / vignettekillboss (C_VignetteInfo)."},
    {"cpVignettes", "Treasures and other vignettes", true, "Every other world-map / minimap vignette: treasures, events, objects (C_VignetteInfo)."},
    {"cpEvents", "Events", true, "Zone events (C_AreaPoiInfo.GetEventsForMap)."},
    {"cpAreaPOI", "Points of interest", true, "Area POIs: towns, portals' sites, world bosses and the rest (C_AreaPoiInfo.GetAreaPOIForMap)."},
    {"cpDelves", "Delves", false, "Delve entrances (C_AreaPoiInfo.GetDelvesForMap)."},
    {"cpHubs", "Quest hubs", false, "Quest hubs (C_AreaPoiInfo.GetQuestHubsForMap)."},
    {"cpDungeons", "Dungeon and raid entrances", true, "C_EncounterJournal.GetDungeonEntrancesForMap."},
    {"cpTaxi", "Flight paths", true, "C_TaxiMap.GetTaxiNodesForMap (only on maps where C_TaxiMap.ShouldMapShowTaxiNodes)."},
    {"cpTaxiUnknown", "Undiscovered flight paths", false, "Flight paths you haven't learned yet."},
    {"cpCaves", "Caves and map links", true, "Cave entrances and other map links (C_Map.GetMapLinksForMap)."},
    {"cpPetTamers", "Pet tamers", false, "Battle pet tamers (C_PetInfo.GetPetTamersForMap)."},
    {"cpDigSites", "Dig sites", false, "Archaeology dig sites (C_ResearchInfo.GetDigSitesForMap)."},
    {"cpGossip", "Gossip points", true, "A point an NPC's gossip put on the map (C_GossipInfo.GetPoiForUiMapID)."},
    {"cpWaypoint", "Your map pin", true, "The map pin you placed (C_Map.GetUserWaypoint)."},
}
NS.COMPASS_TYPES = TYPES

-- Forever Year-1: no world quests / delves / pet tamers / dig sites content.
local FOREVER_SKIP_TYPES = {cpWorldQuests=true, cpBonus=true, cpDelves=true, cpHubs=true, cpPetTamers=true, cpDigSites=true}
local function ForeverSkip(key)
    return FOREVER_SKIP_TYPES[key] and true or false
end


-- ---------------------------------------------------------------- geometry
-- the player's map, map position and world axes (east / north unit vectors in world space, found from the map itself,
-- so no guess about the world axis convention is needed)
local here = {}
local f, pool, letters, items
local function W(map, x, y)
    local v = CreateVector2D and CreateVector2D(x, y) or {x = x, y = y}
    local c, p = Try(C_Map.GetWorldPosFromMapPos, map, v)
    if not c or not p or Secret(c) then return nil end
    local wx, wy = p.x, p.y
    if p.GetXY then wx, wy = p:GetXY() end
    if Secret(wx) or wx == nil then return nil end
    return c, wx, wy
end
local function UpdateHere()
    here.ok = false
    if not C_Map then return end
    local map = Try(C_Map.GetBestMapForUnit, "player")
    if not map or Secret(map) then return end
    local pos = Try(C_Map.GetPlayerMapPosition, map, "player")
    if not pos then return end
    local px, py = pos.x, pos.y
    if pos.GetXY then px, py = pos:GetXY() end
    if px == nil or Secret(px) then return end
    local c, wx, wy = W(map, px, py)
    if not c then return end
    local _, ex, ey = W(map, px + 0.01, py)
    local _, sx, sy = W(map, px, py + 0.01)
    if not ex or not sx then return end
    local eX, eY = ex - wx, ey - wy
    local nX, nY = -(sx - wx), -(sy - wy)
    local el, nl = math.sqrt(eX * eX + eY * eY), math.sqrt(nX * nX + nY * nY)
    if el == 0 or nl == 0 then return end
    here.map, here.c, here.x, here.y = map, c, wx, wy
    here.eX, here.eY, here.nX, here.nY = eX / el, eY / el, nX / nl, nY / nl
    here.ok = true
end
-- bearing (radians clockwise from north) and distance (yards) from the player to map point (x, y) on map
local function BearingTo(map, x, y)
    if not here.ok or x == nil or y == nil or Secret(x) or Secret(y) then return nil end
    local c, wx, wy = W(map, x, y)
    if not c or c ~= here.c then return nil end
    local dx, dy = wx - here.x, wy - here.y
    local east = dx * here.eX + dy * here.eY
    local north = dx * here.nX + dy * here.nY
    return math.atan2(east, north), math.sqrt(dx * dx + dy * dy)
end
NS.CompassBearingTo = BearingTo
local function Wrap(a) a = (a + PI) % TWO; if a < 0 then a = a + TWO end; return a - PI end

-- ---------------------------------------------------------------- sources
local function XY(p) if not p then return nil end if p.GetXY then return p:GetXY() end return p.x, p.y end
local function Add(list, kind, map, x, y, look, name, always)
    if x == nil or y == nil then return end
    if Secret(name) or (name ~= nil and type(name) ~= "string") then name = nil end   -- v1.4.9a: names are shown, keep only plain strings
    list[#list + 1] = {kind = kind, map = map, x = x, y = y, look = look, name = name, always = always}
end
-- v1.5.1-forever (#41 "Less Pixalation"): the strip's own icons come from one hi-res sheet shipped with this plugin.
-- Why: the focus zoom draws the centre icon at 64 UI units (ICON_DEF 32 x FOCUS_DEF 2) times the strip scale, but the
-- Blizzard art it used is 32 x 32 (minimap tracking textures, e.g. Interface/Minimap/Tracking/Food FDID 136457 = BLP2
-- DXT5 32x32; atlases food / innkeeper / repair / UI-QuestPoi-QuestBangTurnIn / Quest-In-Progress-Icon-yellow etc. are
-- 32x32 in UiTextureAtlasMember 12.1.5.70448), so it was magnified ~3x and went soft and blocky.
-- Method (as Zygor does for its arrow and icon art): draw art made far above display size and scale it DOWN.
-- Media/CompassIcons.tga = 1024x512, 8x4 cells of 128 px (4 px clear border), original art; glyphs from game-icons.net
-- (CC BY 3.0, credits in Media/CREDITS.txt). One texture for every sheet icon: loaded once, ~2 MB.
local SHEET_FILE = "Interface\\AddOns\\" .. ADDON .. "\\Media\\UI\\compass-icons"
local SHEET_CELLS = {vendor = {0, 0}, repair = {1, 0}, innkeeper = {2, 0}, mailbox = {3, 0}, banker = {4, 0}, auctioneer = {5, 0},
    flightmaster = {6, 0}, stablemaster = {7, 0}, trainerProf = {0, 1}, trainerClass = {1, 1}, transmog = {2, 1}, barber = {3, 1},
    upgrade = {4, 1}, battlemaster = {5, 1}, mappin = {6, 1}, taxi = {7, 1},
    questTurnIn = {0, 2}, questProgress = {1, 2}, questOffer = {2, 2}, questCampaign = {3, 2}}
local LOOK = {}   -- one shared table per icon, so a pin only re-sets its texture when the icon really changes
for k, c in pairs(SHEET_CELLS) do LOOK[k] = {sheet = k, l = c[1] / 8, r = (c[1] + 1) / 8, t = c[2] / 4, b = (c[2] + 1) / 4} end
-- Blizzard atlases that come from the APIs (vignettes, POIs, dungeons, map links): use Blizzard's own "-2x" member
-- when the client has one (C_Texture.GetAtlasInfo, TextureUtilsDocumentation; e.g. ui-eventpoi-*-2x 64 px), else the
-- plain one. Asked once per name; nothing is assumed about which atlases a client ships.
local hiAtlas = {}
local function HiAtlas(a)
    local v = hiAtlas[a]
    if v == nil then
        v = a
        local gi = C_Texture and C_Texture.GetAtlasInfo
        if gi and not a:find("%-2x$") then
            local info = Try(gi, a .. "-2x")
            if info and (info.width or 0) > 0 then v = a .. "-2x" end
        end
        hiAtlas[a] = v
    end
    return v
end
NS.CompassLOOK = LOOK
local TAXI_PLAIN = {taxinode_neutral = true, taxinode_alliance = true, taxinode_horde = true, flightpath = true}
local function AtlasLook(atlas, kit) if not atlas or atlas == "" or Secret(atlas) then return nil end
    if kit and kit ~= "" and not Secret(kit) then atlas = ("%s-%s"):format(kit, atlas) end   -- SharedMapPoiTemplates L14 / L22
    return {atlas = atlas} end
local function IndexLook(i) if type(i) ~= "number" or Secret(i) then return nil end return {index = i} end
local function PoiLook(info) return AtlasLook(info.atlasName) or IndexLook(info.textureIndex) end
local AddLearned
local function Collect()
    local list = {}
    local map = here.map
    if not map then return list end
    -- quest objectives: ALWAYS (QuestDataProvider / SharedMapPoiTemplates L360 C_QuestLog.GetQuestsOnMap)
    local seen = {}
    for _, q in ipairs(Try(C_QuestLog.GetQuestsOnMap, map) or {}) do
        if q.questID and not Secret(q.questID) then
            seen[q.questID] = true
            local done = Try(C_QuestLog.IsComplete, q.questID)
            -- MapLegendFrame L27-28: in progress / turn in
            Add(list, "quest", map, q.x, q.y, done and LOOK.questTurnIn or LOOK.questProgress,
                Try(C_QuestLog.GetTitleForQuestID, q.questID), true)
        end
    end
    -- the super-tracked quest even when its POI is on another map: its next waypoint on this map
    local st = C_SuperTrack and Try(C_SuperTrack.GetSuperTrackedQuestID)
    if st and st ~= 0 and not Secret(st) and not seen[st] then
        local x, y = Try(C_QuestLog.GetNextWaypointForMap, st, map)
        if x then Add(list, "quest", map, x, y, LOOK.questProgress, Try(C_QuestLog.GetTitleForQuestID, st), true) end
    end
    local function On(k, def)
        if ForeverSkip(k) then return false end
        return Opt(k, def) ~= false
    end
    if On("cpOffers") and C_QuestLine then
        for _, o in ipairs(Try(C_QuestLine.GetAvailableQuestLines, map) or {}) do
            if not o.isHidden then
                Add(list, "cpOffers", map, o.x, o.y, o.isCampaign and LOOK.questCampaign or LOOK.questOffer, o.questName)
            end
        end
    end
    if (On("cpWorldQuests") or On("cpBonus")) and C_TaskQuest then
        for _, t in ipairs(Try(C_TaskQuest.GetQuestsOnMap, map) or {}) do
            if t.questID and not Secret(t.questID) and (t.mapID == nil or t.mapID == map) then
                local wq = Try(C_QuestLog.IsWorldQuest, t.questID)
                local k = wq and "cpWorldQuests" or "cpBonus"
                if On(k) then Add(list, k, map, t.x, t.y, {atlas = wq and "worldquest-icon" or "Bonus-Objective-Star"},
                    Try(C_TaskQuest.GetQuestInfoByQuestID, t.questID)) end
            end
        end
    end
    if (On("cpRares") or On("cpVignettes")) and C_VignetteInfo then
        for _, g in ipairs(Try(C_VignetteInfo.GetVignettes) or {}) do
            if not Secret(g) then
                local v = Try(C_VignetteInfo.GetVignetteInfo, g)
                if v and not v.isDead and (v.onWorldMap or v.onMinimap) and v.atlasName and not Secret(v.atlasName) then
                    local a = v.atlasName
                    local rare = (a == "VignetteKill" or a == "VignetteKillElite" or a == "vignettekillboss")
                    local k = rare and "cpRares" or "cpVignettes"
                    if On(k) then
                        local p = Try(C_VignetteInfo.GetVignettePosition, g, map)
                        local x, y = XY(p)
                        if x and not Secret(x) then Add(list, k, map, x, y, {atlas = a}, v.name) end
                    end
                end
            end
        end
    end
    if C_AreaPoiInfo then
        local used = {}
        local function Pois(fn, k)
            if not On(k) then return end
            for _, id in ipairs(Try(fn, map) or {}) do
                if not used[id] and not Secret(id) then
                    used[id] = true
                    local p = Try(C_AreaPoiInfo.GetAreaPOIInfo, map, id)
                    if p then local x, y = XY(p.position); Add(list, k, map, x, y, AtlasLook(p.atlasName) or IndexLook(p.textureIndex), p.name) end
                end
            end
        end
        Pois(C_AreaPoiInfo.GetEventsForMap, "cpEvents")
        Pois(C_AreaPoiInfo.GetDelvesForMap, "cpDelves")
        Pois(C_AreaPoiInfo.GetQuestHubsForMap, "cpHubs")
        Pois(C_AreaPoiInfo.GetAreaPOIForMap, "cpAreaPOI")
    end
    if On("cpDungeons") and C_EncounterJournal then
        for _, d in ipairs(Try(C_EncounterJournal.GetDungeonEntrancesForMap, map) or {}) do
            local x, y = XY(d.position); Add(list, "cpDungeons", map, x, y, AtlasLook(d.atlasName), d.name)
        end
    end
    if (On("cpTaxi") or On("cpTaxiUnknown", false)) and C_TaxiMap and Try(C_TaxiMap.ShouldMapShowTaxiNodes, map) then
        local fac = UnitFactionGroup and UnitFactionGroup("player")
        for _, n in ipairs(Try(C_TaxiMap.GetTaxiNodesForMap, map) or {}) do
            local k = n.isUndiscovered and "cpTaxiUnknown" or "cpTaxi"
            local other = Enum and Enum.FlightPathFaction and ((fac == "Horde" and n.faction == Enum.FlightPathFaction.Alliance)
                or (fac == "Alliance" and n.faction == Enum.FlightPathFaction.Horde))
            if Opt(k, k == "cpTaxi") ~= false and not other then
                local x, y = XY(n.position); Add(list, k, map, x, y, (not Secret(n.textureKit) and (not n.textureKit or n.textureKit == "") and type(n.atlasName) == "string" and not Secret(n.atlasName) and TAXI_PLAIN[n.atlasName:lower()] and LOOK.taxi)
                    or AtlasLook(n.atlasName, n.textureKit) or LOOK.taxi, n.name)
            end
        end
    end
    if On("cpCaves") then
        for _, l in ipairs(Try(C_Map.GetMapLinksForMap, map) or {}) do
            local x, y = XY(l.position); Add(list, "cpCaves", map, x, y, AtlasLook(l.atlasName) or {atlas = "CaveUnderground-Up"}, l.name)
        end
    end
    if On("cpPetTamers") and C_PetInfo then
        for _, t in ipairs(Try(C_PetInfo.GetPetTamersForMap, map) or {}) do
            local x, y = XY(t.position); Add(list, "cpPetTamers", map, x, y, PoiLook(t) or {atlas = "WildBattlePetCapturable"}, t.name)
        end
    end
    if On("cpDigSites") and C_ResearchInfo then
        for _, s in ipairs(Try(C_ResearchInfo.GetDigSitesForMap, map) or {}) do
            local x, y = XY(s.position); Add(list, "cpDigSites", map, x, y, IndexLook(s.textureIndex) or {atlas = "ArchBlob"}, s.name)
        end
    end
    if On("cpGossip") and C_GossipInfo then
        local id = Try(C_GossipInfo.GetPoiForUiMapID, map)
        local g = id and not Secret(id) and Try(C_GossipInfo.GetPoiInfo, map, id)
        if g then local x, y = XY(g.position); Add(list, "cpGossip", map, x, y, IndexLook(g.textureIndex), g.name) end
    end
    if On("cpWaypoint") and C_Map.HasUserWaypoint and Try(C_Map.HasUserWaypoint) then
        local p = Try(C_Map.GetUserWaypoint)
        if p and p.uiMapID then local x, y = XY(p.position); Add(list, "cpWaypoint", p.uiMapID, x, y, LOOK.mappin, MAP_PIN or "Map pin") end
    end
    -- Nolvus Guides: the guide's own waypoint, the arrow's target, always on the strip
    local Nav = ns.Nav
    local t = Nav and Nav.GetTarget and Try(Nav.GetTarget)
    if type(t) == "table" and t.map and t.x and t.y then
        local x, y = t.x, t.y
        if x > 1 or y > 1 then x, y = x / 100, y / 100 end
        Add(list, "cpWaypoint", t.map, x, y, LOOK.mappin, type(t.label) == "string" and t.label or "Guide waypoint", true)
    end
    pcall(AddLearned, list)
    return list
end
NS.CompassCollect = function() UpdateHere(); return Collect() end

-- ---------------------------------------------------------------- v1.4.8b: learned NPC services
-- kind = {label, Enum.MinimapTrackingFilter value (MinimapConstantsDocumentation), fallback atlas (UiTextureAtlasMember 12.1.5.70448)}
local NPC = {
    {"trainerProf", "Profession trainers", 128, "profession"},
    {"trainerClass", "Class trainers", nil, "class"},
    {"vendor", "Vendors", 16, "food"},
    {"repair", "Repair", 512, "repair"},
    {"innkeeper", "Innkeepers", 32, "innkeeper"},
    {"mailbox", "Mailboxes", 64, "mailbox"},
    {"banker", "Banks", 2, "banker"},
    {"auctioneer", "Auction house", 1, "auctioneer"},
    {"flightmaster", "Flight masters", 8, "flightmaster"},
    {"stablemaster", "Stable masters", 2048, "stablemaster"},
    {"transmog", "Transmogrifiers", 4096, "poi-transmogrifier"},
    {"barber", "Barbers", 262144, "barbershop-32x32"},
    {"upgrade", "Item upgrades", 524288, "upgradeitem-32x32"},
    {"battlemaster", "Battlemasters", 4, "battlemaster"},
}
NS.COMPASS_NPC = NPC
local NPC_BY = {}; for _, n in ipairs(NPC) do NPC_BY[n[1]] = n end
-- Enum.PlayerInteractionType (PlayerInteractionManagerDocumentation.lua) -> kind
local PIT = {[5] = "vendor", [12] = "vendor", [6] = "flightmaster", [7] = "trainer", [8] = "banker", [67] = "banker", [68] = "banker",
    [17] = "mailbox", [20] = "innkeeper", [21] = "auctioneer", [22] = "stablemaster", [23] = "battlemaster", [24] = "transmog",
    [62] = "barber", [53] = "upgrade"}
local function Store()
    local s = NS.NPCDB()   -- v1.4.9: the plugin's own saved variable (Init.lua)
    s.spots = type(s.spots) == "table" and s.spots or {}
    return s.spots
end
NS.CompassNPCStore = Store
local trackTex
local function TrackIcon(filter)
    if not filter then return nil end
    if not trackTex then
        trackTex = {}
        local n = C_Minimap and Try(C_Minimap.GetNumTrackingTypes) or 0
        for i = 1, n do
            local info = Try(C_Minimap.GetTrackingInfo, i)
            local fl = Try(C_Minimap.GetTrackingFilter, i)
            if info and info.texture and fl and fl.filterID then trackTex[fl.filterID] = info.texture end
        end
        if n == 0 then trackTex = nil; return nil end
    end
    return trackTex[filter]
end
local function NpcLook(kind)
    local n = NPC_BY[kind]; if not n then return nil end
    if LOOK[kind] then return LOOK[kind] end   -- v1.5.1 (#41): hi-res sheet art; the 32 px tracking icon only as a fallback
    local t = TrackIcon(n[3])
    if t then return {file = t} end
    return {atlas = n[4]}
end
local function Learn(kind, extra)
    if Opt("compassLearn", true) == false or not kind then return end
    if IsInInstance and IsInInstance() then return end
    local map = Try(C_Map.GetBestMapForUnit, "player")
    local pos = map and Try(C_Map.GetPlayerMapPosition, map, "player")
    local x, y = XY(pos)
    if not x or Secret(x) or Secret(map) then return end
    local guid = UnitGUID and UnitGUID("npc")
    local npcID
    if guid and not Secret(guid) then local p = {}; for part in tostring(guid):gmatch("[^-]+") do p[#p + 1] = part end; local t, id = p[1], p[6]; if t == "Creature" or t == "Vehicle" or t == "GameObject" then npcID = tonumber(id) end end
    local name = UnitName and UnitName("npc")
    if Secret(name) then name = nil end
    local key = npcID and (npcID .. ":" .. map .. ":" .. kind) or (kind .. ":" .. map .. ":" .. math.floor(x * 200) .. ":" .. math.floor(y * 200))
    local spots = Store()
    local s = spots[key] or {}
    s.kind, s.map, s.x, s.y, s.npcID = kind, map, x, y, npcID
    s.name = name or s.name or NPC_BY[kind][2]
    if extra then for k, v in pairs(extra) do s[k] = v end end
    s.t = time and time() or 0
    spots[key] = s
    if f then f.dirty = true end
    return key
end
NS.CompassLearn = Learn
local function TrainerKind()
    local prof = Try(IsTradeskillTrainer)
    local skill
    for i = 1, (Try(GetNumTrainerServices) or 0) do
        local s = Try(GetTrainerServiceSkillLine, i)   -- Blizzard_TrainerUI.lua L28
        if s and s ~= "" and not Secret(s) then skill = s; break end
    end
    return prof and "trainerProf" or "trainerClass", skill
end
local learnEv = CreateFrame("Frame")
learnEv:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
learnEv:RegisterEvent("MERCHANT_SHOW"); learnEv:RegisterEvent("TRAINER_SHOW"); learnEv:RegisterEvent("TRAINER_UPDATE")
learnEv:SetScript("OnEvent", function(_, e, itype)
    if e == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        local kind = PIT[itype]
        if kind == "trainer" then local k, sk = TrainerKind(); Learn(k, {skill = sk})
        elseif kind == "vendor" then Learn("vendor"); if Try(CanMerchantRepair) then Learn("repair") end   -- MerchantFrame.lua L934
        elseif kind then Learn(kind) end
    elseif e == "MERCHANT_SHOW" then
        Learn("vendor"); if Try(CanMerchantRepair) then Learn("repair") end
    else   -- TRAINER_SHOW / TRAINER_UPDATE: the service list (and so the profession) may arrive after the frame opens
        local k, sk = TrainerKind(); Learn(k, sk and {skill = sk} or nil)
    end
end)
AddLearned = function(list)
    for _, s in pairs(Store()) do
        if type(s) == "table" and s.kind and NPC_BY[s.kind] and Opt("cpNpc_" .. s.kind, true) ~= false then
            local nm = s.name
            if s.skill then nm = nm .. " (" .. s.skill .. ")" end
            Add(list, "npc_" .. s.kind, s.map, s.x, s.y, NpcLook(s.kind), nm)
        end
    end
end

-- ---------------------------------------------------------------- frame
local COLORS = {gold = {1, 0.82, 0}, white = {1, 1, 1}, red = {1, 0.3, 0.25}, blue = {0.35, 0.7, 1}, green = {0.3, 1, 0.4}}
local FONTS = {GameFontNormal = true, NumberFontNormal = true, Fancy16Font = true, SystemFont_Shadow_Med1 = true}
pool, letters, items = {}, {}, {}
-- v1.4.9a: bigger by default. Measured on the user's v1.4.9 screenshot: at icon size 24 the quest "?" glyph was
-- 12-13 px tall, the same height as the 12 px "E" (letter size 14), and the centre one 17 px at 150%. 32 makes the
-- glyph ~17 px (about 1.4x the letters) and 200% at the centre ~34 px. Unset values follow these; values the
-- player picked (stored in NolvusCompassDB.settings) are kept as they are.
local ICON_DEF, FOCUS_DEF = 32, 2
local NOTCH = {small = {2, 14, 0}, medium = {3, 18, 10}, large = {4, 22, 13}}   -- bar width, bar height, pointer size
local function FontFile()
    -- v1.4.9f: prefer Nolvus Guides's shared Font setting (addon-wide), then the compass's own GameFont pick
    local api = nil
    if api and api.GetFont then
        local p = api:GetFont()
        if type(p) == "string" and p ~= "" then return p end
    end
    if NS and NS.FONT and type(NS.FONT) == "string" and NS.FONT ~= "" then return NS.FONT end
    local o = _G[Opt("compassFont", "GameFontNormal")] or _G.GameFontNormal
    local file = o and o.GetFont and o:GetFont()
    return file or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end
local function SetLook(tex, look)
    if look and look.sheet then
        local ok, set = pcall(tex.SetTexture, tex, SHEET_FILE, nil, nil, "TRILINEAR")
        if ok and set ~= false then tex:SetTexCoord(look.l, look.r, look.t, look.b); return true end
    end
    tex:SetTexCoord(0, 1, 0, 1)
    if look and look.atlas and tex.SetAtlas then
        local hi = HiAtlas(look.atlas)
        if hi ~= look.atlas and pcall(tex.SetAtlas, tex, hi, false) then return true end
        if pcall(tex.SetAtlas, tex, look.atlas, false) then return true end
    end
    if look and look.file and pcall(tex.SetTexture, tex, look.file) then return true end
    if look and look.index and C_Minimap and C_Minimap.GetPOITextureCoords then
        local x1, x2, y1, y2 = Try(C_Minimap.GetPOITextureCoords, look.index)
        if x1 then tex:SetTexture("Interface/Minimap/POIIcons"); tex:SetTexCoord(x1, x2, y1, y2); return true end
    end
    tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); return false
end
local function Units(yd)
    if Opt("compassUnits", "yd") == "m" then return ("%dm"):format(math.floor(yd * 0.9144 + 0.5)) end
    return ("%d yd"):format(math.floor(yd + 0.5))
end

local function DistFont(fs, file, size)
    local st = Opt("compassDistStyle", "outline")
    fs:SetFont(file, size, st == "thick" and "THICKOUTLINE" or (st == "shadow" and "" or "OUTLINE"))
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1); fs:SetShadowOffset(st == "outline" and 1 or (st == "shadow" and 1 or 0), st == "thick" and 0 or -1) end
end
local function Pin(i)
    local p = pool[i]
    if p then return p end
    p = CreateFrame("Frame", nil, f)
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetPoint("CENTER")
    -- v1.5.1 (#41): the icon's size eases every frame (focus zoom); it gets the same texel / pixel-grid settings
    -- Blizzard gives its own continuously resized textures (PlayerFrame.lua / TargetFrame.lua / NineSlice.lua 12.1.5).
    if p.icon.SetSnapToPixelGrid then p.icon:SetSnapToPixelGrid(false) end
    if p.icon.SetTexelSnappingBias then p.icon:SetTexelSnappingBias(0) end
    p.dist = (f.labels or p):CreateFontString(nil, "OVERLAY"); p.dist:SetPoint("BOTTOM", p, "TOP", 0, 1)   -- v1.4.8d: labels sit on their own layer above every icon
    p.count = p:CreateFontString(nil, "OVERLAY"); p.count:SetPoint("TOP", p, "BOTTOM", 0, 0)   -- v1.4.9a: under the icon, clear of it and of its neighbours
    p:EnableMouse(true)
    p:SetScript("OnEnter", function(self)
        self.over = true
        if GameTooltip and self.members then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            for _, m in ipairs(self.members) do GameTooltip:AddDoubleLine(tostring(m.it and m.it.name or "?"), Units(m.d or 0), 1, 1, 1, 1, 0.82, 0) end
            GameTooltip:Show()
        end
    end)
    p:SetScript("OnLeave", function(self) self.over = nil; if GameTooltip then GameTooltip:Hide() end end)
    pool[i] = p
    return p
end
local function Hidden()
    if Opt("compassHideInstance", false) and IsInInstance and IsInInstance() then return true end
    if Opt("compassHideCombat", false) and InCombatLockdown and InCombatLockdown() then return true end
    return false
end
-- v1.4.9e: Blizzard's top-centre widget bar (frame UIWidgetTopCenterContainerFrame, Blizzard_UIWidgetTopCenterFrame.xml,
-- 12.1.5.70448: TOP of UIParent, y -15; e.g. "Service Award" or a zone's progress bar). While it shows widgets the
-- strip moves down to clear its real bottom; its layout hook and size changes call this, no polling.
local function TopBarRoom()
    local w = _G.UIWidgetTopCenterContainerFrame
    if not (Opt("compassAvoidTopBar", true) and w and w.IsShown and w:IsShown() and w.GetBottom) then return 0 end
    local n = (w.GetNumWidgetsShowing and w:GetNumWidgetsShowing()) or w.numWidgetsShowing or 0
    if (tonumber(n) or 0) <= 0 then return 0 end
    local b, top = w:GetBottom(), UIParent:GetTop()
    if not (b and top) then return 0 end
    local ws, us = w:GetEffectiveScale() or 1, UIParent:GetEffectiveScale() or 1
    return math.max(0, top - b * ws / us)   -- in UIParent units
end
local function Position()
    if not f then return end
    local sc = Opt("compassScale", 1)
    local y = Opt("compassY", -30)
    local room = TopBarRoom()
    if room > 0 and -y * sc < room + 4 then y = -(room + 4) / sc end   -- SetPoint offsets are in the strip's own scale
    f.topBarY = (room > 0) and y or nil
    f:ClearAllPoints(); f:SetPoint("TOP", UIParent, "TOP", Opt("compassX", 0), y)
end
NS.CompassPosition = Position
local topBarHooked
local function HookTopBar()
    local w = _G.UIWidgetTopCenterContainerFrame
    if topBarHooked or not w then return end
    topBarHooked = true
    local function again() pcall(Position) end
    if type(w.UpdateWidgetLayout) == "function" then hooksecurefunc(w, "UpdateWidgetLayout", again) end
    if type(w.RemoveAllWidgets) == "function" then hooksecurefunc(w, "RemoveAllWidgets", again) end
    w:HookScript("OnSizeChanged", again); w:HookScript("OnShow", again); w:HookScript("OnHide", again)
end
local function Layout()
    if not f then return end
    local w = Opt("compassWidth", 600)
    f:SetScale(Opt("compassScale", 1)); f:SetAlpha(Opt("compassAlpha", 1))
    HookTopBar(); Position()
    f:SetSize(w, 34)
    f.bg:SetShown(Opt("compassBg", false)); f.bg:SetColorTexture(0, 0, 0, Opt("compassBgAlpha", 0.8))
    local c = COLORS[Opt("compassLetterColor", "gold")] or COLORS.gold
    f.line:SetColorTexture(c[1], c[2], c[3], 0.9)
    f.line:ClearAllPoints(); f.line:SetPoint("LEFT", f, "LEFT", 14, -6); f.line:SetPoint("RIGHT", f, "RIGHT", -14, -6); f.line:SetHeight(2)
    for _, a in ipairs({f.arrowL, f.arrowR}) do a:SetVertexColor(c[1], c[2], c[3]) end
    -- v1.4.8d: centre notch, a little stronger: a bar plus a small pointer above it, size and colour settable
    local nz = NOTCH[Opt("compassNotchSize", "medium")] or NOTCH.medium
    local nc = Opt("compassNotchColor", "line"); nc = (nc ~= "line" and COLORS[nc]) or c
    f.mark:SetColorTexture(1, 1, 1, 1); f.mark:SetVertexColor(nc[1], nc[2], nc[3], 1); f.mark:SetSize(nz[1], nz[2])
    f.notch:SetSize(nz[3], nz[3]); f.notch:SetVertexColor(nc[1], nc[2], nc[3], 1); f.notch:SetShown(nz[3] > 0)
    f.notch:ClearAllPoints(); f.notch:SetPoint("BOTTOM", f.mark, "TOP", 0, -2)
    local file, size = FontFile(), Opt("compassFontSize", 14)
    for _, l in ipairs(letters) do l:SetFont(file, size, "OUTLINE"); l:SetTextColor(c[1], c[2], c[3]) end
    f.none:SetFont(file, math.max(10, size - 2), "OUTLINE")
    local isz = Opt("compassIconSize", ICON_DEF)
    f.nameLabel:SetFont(file, Opt("compassNameSize", 16), "OUTLINE"); f.nameLabel:SetTextColor(1, 1, 1)
    f.nameLabel:SetWidth(math.max(100, Opt("compassWidth", 600) - 60))
    for _, p in ipairs(pool) do p:SetSize(isz, isz); p.icon:SetSize(isz, isz); DistFont(p.dist, file, math.max(9, size - 3)); p.count:SetFont(file, math.max(9, size - 4), "OUTLINE") end
    f.dirty = true
end
NS.CompassLayout = Layout

local function Place(region, rel, half, fov, clamp)
    local lim = fov / 2
    if fov >= TWO then lim = PI end
    if rel > lim or rel < -lim then
        if not clamp then return false end
        rel = rel > 0 and lim or -lim
    end
    local px = rel / lim * half
    if region then region:ClearAllPoints(); region:SetPoint("CENTER", f.line, "CENTER", px, 0) end
    return true, px
end

-- v1.4.9: Paint runs every frame, so it reuses its scratch tables instead of making new ones (no garbage per frame)
local scratch = {vis = {}, shown = {}, cands = {}, labeled = {}, takenL = {[0] = {}, [1] = {}}, takenR = {[0] = {}, [1] = {}}, entries = {}}
local function wipeT(t) for i = #t, 1, -1 do t[i] = nil end return t end
local function Entry(i)
    local e = scratch.entries[i]
    if not e then e = {members = {}}; scratch.entries[i] = e end
    wipeT(e.members); e.row, e.distHide, e.pin, e.focus, e.target = 0, nil, nil, 0, nil
    return e
end
local function ByPriority(a, b)   -- quest objectives first, then the nearest
    if (a.it.always and 1 or 0) ~= (b.it.always and 1 or 0) then return a.it.always and true or false end
    return a.d < b.d
end
local labelCentre
local function ByLabel(a, b)   -- hovered, then the centre icon, then the nearest
    if (a.pin.over and 1 or 0) ~= (b.pin.over and 1 or 0) then return a.pin.over and true or false end
    if (a == labelCentre) ~= (b == labelCentre) then return a == labelCentre end
    return a.d < b.d
end
local function Paint(dt)
    if not f then return end
    -- v1.4.8d smoothing: one easing factor per frame from the real elapsed time (frame-rate independent)
    local smooth = Opt("compassSmooth", true)
    local ease = 1
    if smooth and dt and dt > 0 then ease = 1 - math.exp(-Opt("compassSmoothSpeed", 12) * math.min(dt, 0.25)) end
    f.anim = f.anim or {}
    UpdateHere()
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing ~= nil and Secret(facing) then facing = nil end
    local half = (Opt("compassWidth", 600) - 28) / 2
    local fov = math.rad(Opt("compassFov", 180))
    if not facing then
        for _, l in ipairs(letters) do l:Hide() end
        for _, p in ipairs(pool) do p:Hide() end
        f.none:Show(); return
    end
    f.none:SetShown(not here.ok)
    for i, l in ipairs(letters) do   -- N E S W at bearings 0, 90, 180, 270
        local rel = Wrap((i - 1) * PI / 2 + facing)
        l:SetShown(Place(l, rel, half, fov, false))
    end
    if f.dirty or not f.list or (GetTime() - (f.collected or 0)) > 1 then
        f.list = here.ok and Collect() or {}; f.collected = GetTime(); f.dirty = false
    end
    local range, showDist, clamp = Opt("compassRange", 1000), Opt("compassDist", true), Opt("compassClamp", true)
    local isz, file, size = Opt("compassIconSize", ICON_DEF), FontFile(), Opt("compassFontSize", 14)
    local maxN, mode, distOn = Opt("compassMax", 15), Opt("compassOverlap", "group"), Opt("compassDistOn", "fit")
    local shrink, minScale = Opt("compassShrink", true), Opt("compassMinScale", 0.6)
    local focusOn, focusMax, focusW = Opt("compassFocus", true), Opt("compassFocusMax", FOCUS_DEF), math.rad(Opt("compassFocusWidth", 20))
    local fade, within = Opt("compassEdgeFade", true), Opt("compassDistWithin", 100)
    -- v1.4.8c: where each icon goes, then the nearest / quest icons first, a cap, and overlap handling
    local vis = wipeT(scratch.vis)
    for _, it in ipairs(f.list) do
        local b, d = BearingTo(it.map, it.x, it.y)
        if b and (it.always or range == 0 or d <= range) then
            local ok, px = Place(nil, Wrap(b + facing), half, fov, it.always and clamp)
            if ok then
                local sc = 1
                if shrink and not it.always then
                    local r = range > 0 and range or 2000
                    sc = math.max(minScale, 1 - (1 - minScale) * math.min(1, d / r))
                end
                local e = Entry(#vis + 1)
                e.it, e.d, e.x, e.size, e.base, e.rel = it, d, px, isz * sc, sc, math.abs(Wrap(b + facing))
                vis[#vis + 1] = e
            end
        end
    end
    table.sort(vis, ByPriority)
    if maxN > 0 then for i = #vis, maxN + 1, -1 do vis[i] = nil end end
    -- groups: an icon overlapping an already placed one (nearest first) joins it
    local shown = wipeT(scratch.shown)
    for _, v in ipairs(vis) do
        local host
        if mode ~= "off" then
            for _, s in ipairs(shown) do if math.abs(s.x - v.x) < (s.size + v.size) / 2 * 0.9 then host = s; break end end
        end
        if host and mode == "group" then
            host.members[#host.members + 1] = v
        else
            v.members[1] = v; v.row = 0
            if host and mode == "stagger" then v.row = (host.row == 0) and 1 or 0 end
            shown[#shown + 1] = v
        end
    end
    -- v1.4.8d focus: icons grow smoothly as they near the centre notch (smoothstep), so the centre one is clearly biggest
    local centre
    for _, v in ipairs(shown) do
        local k = 0
        if focusOn and focusW > 0 and v.rel < focusW then local t = 1 - v.rel / focusW; k = t * t * (3 - 2 * t) end
        v.focus = k
        v.target = v.base * (1 + (focusMax - 1) * k)
        if not centre or v.rel < centre.rel then centre = v end
    end
    local n = 0
    for _, v in ipairs(shown) do
        n = n + 1
        local p = Pin(n)
        local it = v.it
        -- ease towards the target size so growing / shrinking is smooth, not a jump
        -- the eased state belongs to the map object (not the pooled frame), so re-sorting never makes an icon jump
        local key = it.akey
        if not key then key = (it.kind or "?") .. ":" .. tostring(it.map) .. ":" .. math.floor((it.x or 0) * 10000) .. ":" .. math.floor((it.y or 0) * 10000); it.akey = key end
        -- edge fade: dims across the outer 40% and (unless held at the edge) fades fully out at the very end
        local a = 1
        if fade then
            local e = math.abs(v.x) / half
            if e > 0.6 then a = 1 - (e - 0.6) / 0.4 * (it.always and 0.4 or 0.65) end
            if not it.always and e > 0.9 then a = a * math.max(0, (1 - e) / 0.1) end
        end
        local st = f.anim[key]
        if not st then st = {s = v.target, a = smooth and 0 or a}; f.anim[key] = st end   -- new icons fade in
        st.s = st.s + (v.target - st.s) * ease; st.a = st.a + (a - st.a) * ease
        if math.abs(st.s - v.target) < 0.002 then st.s = v.target end
        st.t = f.frame or 0
        v.size = isz * st.s
        p:SetSize(v.size, v.size); p.icon:SetSize(v.size, v.size)
        p:SetAlpha(st.a)
        if not p.fonted then DistFont(p.dist, file, math.max(9, size - 3)); p.count:SetFont(file, math.max(9, size - 4), "OUTLINE"); p.fonted = true end
        p:ClearAllPoints(); p:SetPoint("CENTER", f.line, "CENTER", v.x, v.row == 1 and -(isz * 0.6) or 0)
        if p.look ~= it.look then SetLook(p.icon, it.look); p.look = it.look end
        p.members = v.members
        p.dist:SetText(Units(v.d)); p.dist:Hide()
        v.pin = p
        p.count:SetText(#v.members > 1 and ("+" .. (#v.members - 1)) or ""); p.count:SetShown(#v.members > 1)
        p:SetFrameLevel((f.GetFrameLevel and f:GetFrameLevel() or 1) + (it.always and 3 or 2))
        p:Show()
    end
    for i = n + 1, #pool do pool[i]:Hide(); pool[i].dist:Hide() end
    -- v1.4.8d labels: never overlap. Candidates in priority order (hovered, centre-most, then nearest);
    -- each one's measured width is reserved on its row and a label that would touch a reserved one stays hidden.
    local cands = wipeT(scratch.cands)
    for _, v in ipairs(shown) do
        local p = v.pin
        local near = within == 0 or v.d <= within
        local ok = showDist and not v.distHide
        if p.over then ok = showDist   -- hover always shows its distance
        elseif distOn == "hover" then ok = false
        elseif distOn == "centre" then ok = ok and v == centre and near
        else ok = ok and near end
        if ok then cands[#cands + 1] = v end
    end
    labelCentre = centre
    table.sort(cands, ByLabel)
    local TL, TR, labeled = scratch.takenL, scratch.takenR, wipeT(scratch.labeled)
    wipeT(TL[0]); wipeT(TL[1]); wipeT(TR[0]); wipeT(TR[1])
    for _, v in ipairs(cands) do
        local p = v.pin
        local w = (p.dist.GetStringWidth and p.dist:GetStringWidth() or 30) + 6
        local l, r = v.x - w / 2, v.x + w / 2
        local lim = half + 14
        local free = l >= -lim and r <= lim
        local row = v.row or 0
        local tl, tr = TL[row], TR[row]
        for q = 1, #tl do if l < tr[q] and r > tl[q] then free = false; break end end
        if free or p.over then
            tl[#tl + 1], tr[#tr + 1] = l, r; p.dist:Show(); labeled[#labeled + 1] = v
        end
    end
    -- v1.4.9a: labels share one baseline above the tallest icon (below the lowest for the staggered row), so a
    -- small icon's label can never sit on a big neighbour
    local top, low, badge = 0, 0, false
    for _, v in ipairs(shown) do
        local h = v.size / 2
        if (v.row or 0) == 0 then if h > top then top = h end else if h > low then low = h end end
        if #v.members > 1 then badge = true end
    end
    local dy1 = -(isz * 0.6) - low - (badge and 12 or 1)
    for _, v in ipairs(labeled) do
        local d = v.pin.dist
        d:ClearAllPoints()
        if (v.row or 0) == 1 then d:SetPoint("TOP", f.line, "CENTER", v.x, dy1) else d:SetPoint("BOTTOM", f.line, "CENTER", v.x, top + 1) end
    end
    -- v1.4.9a: the focused icon's name, one label for the whole strip, fading in and out
    local nameOn, nameAbove = Opt("compassFocusName", true), Opt("compassNamePos", "above") ~= "below"
    local want
    if nameOn and centre and centre.rel <= ((focusOn and focusW > 0) and focusW or math.rad(10)) then
        local nm = centre.it.name
        if nm and nm ~= "" then want = (#centre.members > 1) and (nm .. "  +" .. (#centre.members - 1)) or nm end
    end
    local nl = f.nameLabel
    nl.want = want
    if nl.cur ~= nl.want then   -- fade the old one out first, then swap and fade in
        nl.a = smooth and (nl.a - nl.a * ease) or 0
        if nl.a < 0.05 or not nl.cur then nl.cur = nl.want; nl:SetText(nl.cur or ""); nl.a = 0 end
    elseif nl.cur then nl.a = nl.a + (1 - nl.a) * (smooth and ease or 1) end
    if nl.cur and nl.a > 0.01 then
        local lh = (#labeled > 0) and ((labeled[1].pin.dist.GetStringHeight and labeled[1].pin.dist:GetStringHeight() or 12) + 2) or 0
        nl:ClearAllPoints()
        if nameAbove then nl:SetPoint("BOTTOM", f.line, "CENTER", 0, top + 1 + lh)
        else nl:SetPoint("TOP", f.line, "CENTER", 0, -(math.max(top, low > 0 and (isz * 0.6 + low) or 0)) - (badge and 13 or 2) - ((low > 0 and #labeled > 0) and 12 or 0)) end
        nl:SetAlpha(nl.a); nl:Show()
    else nl:Hide() end
    f.labeled = labeled
    f.frame = (f.frame or 0) + 1
    if f.frame % 120 == 0 then for k, st in pairs(f.anim) do if (st.t or 0) < f.frame - 60 then f.anim[k] = nil end end end   -- forget icons gone for a while
    f.centreIcon = centre
    f.shownPins = n
    f.shownList = shown
end
NS.PaintCompass = Paint
NS.CompassPins = function() return pool end

local function Build()
    if f then return f end
    f = CreateFrame("Frame", "Nolvus GuidessWarDiaryCompass", UIParent)
    f:SetFrameStrata("MEDIUM")
    f.bg = f:CreateTexture(nil, "BACKGROUND"); f.bg:SetAllPoints()
    f.line = f:CreateTexture(nil, "ARTWORK")
    -- arrow ends: the talent tree's arrow head (drawn pointing down; rotation = angle - pi/2 there)
    f.arrowL = f:CreateTexture(nil, "ARTWORK"); f.arrowR = f:CreateTexture(nil, "ARTWORK")
    for i, a in ipairs({f.arrowL, f.arrowR}) do
        if not pcall(a.SetAtlas, a, "talents-arrow-head-yellow", false) then a:SetColorTexture(1, 0.82, 0) end
        a:SetSize(14, 14)
        if a.SetRotation then a:SetRotation(i == 1 and -PI / 2 or PI / 2) end
    end
    f.arrowL:SetPoint("RIGHT", f.line, "LEFT", 4, 0); f.arrowR:SetPoint("LEFT", f.line, "RIGHT", -4, 0)
    f.mark = f:CreateTexture(nil, "OVERLAY"); f.mark:SetColorTexture(1, 1, 1, 1); f.mark:SetSize(3, 18)
    -- the pointer is the talent tree's arrow head, which is drawn pointing down
    f.notch = f:CreateTexture(nil, "OVERLAY")
    if not pcall(f.notch.SetAtlas, f.notch, "talents-arrow-head-yellow", false) then f.notch:SetColorTexture(1, 1, 1, 1) end
    f.labels = CreateFrame("Frame", nil, f); f.labels:SetAllPoints(); f.labels:SetFrameLevel((f:GetFrameLevel() or 1) + 10)
    f.mark:SetPoint("CENTER", f.line, "CENTER", 0, 0)
    for _, t in ipairs({"N", "E", "S", "W"}) do
        local l = f:CreateFontString(nil, "OVERLAY"); l:SetFont(NS.FONT or "Fonts\\FRIZQT__.TTF", 14, "OUTLINE"); l:SetText(t)
        letters[#letters + 1] = l
    end
    f.nameLabel = f.labels:CreateFontString(nil, "OVERLAY"); f.nameLabel.a = 0
    if f.nameLabel.SetWordWrap then f.nameLabel:SetWordWrap(false) end
    f.none = f:CreateFontString(nil, "OVERLAY"); f.none:SetFont(NS.FONT or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    f.none:SetPoint("TOP", f, "BOTTOM", 0, -2); f.none:SetText("No position here"); f.none:SetTextColor(0.7, 0.7, 0.7); f.none:Hide()
    local acc = 0
    -- v1.4.8d / v1.7.3: OnUpdate only while the strip is shown (nil on Hide). Smooth = every frame; else 0.05s.
    local function CompassUpdate(_, e)
        if not f:IsShown() then f:SetScript("OnUpdate", nil); return end
        acc = acc + (e or 0)
        if not Opt("compassSmooth", true) and acc < 0.05 then return end
        local dt = acc; acc = 0
        local ok, err = pcall(Paint, dt); if not ok then f.err = err end
    end
    f:HookScript("OnShow", function(self) self:SetScript("OnUpdate", CompassUpdate) end)
    f:HookScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    if f:IsShown() then f:SetScript("OnUpdate", CompassUpdate) end
    f:RegisterEvent("PLAYER_ENTERING_WORLD"); f:RegisterEvent("ZONE_CHANGED_NEW_AREA"); f:RegisterEvent("QUEST_LOG_UPDATE")
    f:RegisterEvent("VIGNETTES_UPDATED"); f:RegisterEvent("AREA_POIS_UPDATED"); f:RegisterEvent("SUPER_TRACKING_CHANGED")
    f:RegisterEvent("USER_WAYPOINT_UPDATED"); f:RegisterEvent("PLAYER_REGEN_DISABLED"); f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function() f.dirty = true; NS.ApplyCompass() end)
    Layout()
    return f
end

NS.ApplyCompass = function()
    local db = DB()
    if db then   -- one-time moves, on the live settings and on every saved profile
        local function each(fn) fn(db); for _, pr in pairs(type(db.profiles) == "table" and db.profiles or {}) do if type(pr) == "table" then fn(pr) end end end
        if not db.compassBg148c then each(function(t) t.compassBg = false; t.compassBg148c = true end) end   -- v1.4.8c: transparent strip by default
        if not db.compassOpt2 then each(function(t) for k in pairs(t) do if type(k) == "string" and (k:match("^compass") or k:match("^cpNpc_")) and not KEEP9[k] and k ~= "compassOpt2" and k ~= "compassBg148c" and k ~= "compassLbl148d" then t[k] = nil end end; t.compassOpt2 = true end) end   -- v1.6.0
        if not db.compassLbl148d then each(function(t) if t.compassDistOn == "all" or t.compassDistOn == "nearest" then t.compassDistOn = nil end; t.compassLbl148d = true end) end   -- v1.4.8d: no-overlap labels
    end
    if not Opt("compassOn", true) then if f then f:Hide() end return end
    Build(); Layout()
    if Hidden() then f:Hide() else f:Show() end
end

-- ---------------------------------------------------------------- settings (Options > Compass)
local SETTINGS = NS.SETTINGS
local function N(section, kind, key, label, tip, options, def)
    if not SETTINGS then return end
    if not KEEP9[key] or key == "compassHideInstance" or key == "compassHideCombat" then return end
    SETTINGS[#SETTINGS + 1] = {page = "Compass", section = section, kind = kind, label = label, tip = tip, options = options, key = key,
        get = function() return Opt(key, def) end,
        set = function(v) local db = DB(); if db then db[key] = v end; if f then f.dirty = true end; pcall(NS.ApplyCompass) end}
    local sp = SETTINGS[#SETTINGS]
    if key == "compassFocusName" then sp.label = "Show the centre icon's name" end
    if key == "compassFocus" then sp.label = "Enlarge the centre icon" end
    if key ~= "compassOn" then sp.isEnabled = function() return Opt("compassOn", true) and true or false end; sp.disabledTip = "Turn on Show the compass first." end
end
N("Compass strip", "check", "compassOn", "Show the compass", "A compass strip across the top of the screen with N / E / S / W and the map's icons around you by direction, each with its distance.", nil, true)
N("Compass strip", "choice", "compassWidth", "Width", "How wide the strip is.", {{400, "400"}, {500, "500"}, {600, "600"}, {800, "800"}, {1000, "1000"}, {1200, "1200"}}, 600)
N("Compass strip", "choice", "compassY", "Distance from the top", "How far below the top of the screen the strip sits.", {{-10, "10"}, {-30, "30"}, {-60, "60"}, {-100, "100"}, {-150, "150"}, {-200, "200"}}, -30)
N("Compass strip", "check", "compassAvoidTopBar", "Stay below Blizzard's top-centre bar", "While Blizzard's bar at the top centre of the screen shows something (for example Service Award or a zone's progress), the strip moves down just below it, and back up when it's gone.", nil, true)
N("Compass strip", "choice", "compassX", "Left / right", "Moves the strip left or right of the screen's centre.", {{-400, "-400"}, {-200, "-200"}, {0, "Centre"}, {200, "+200"}, {400, "+400"}}, 0)
N("Compass strip", "choice", "compassScale", "Scale", "Size of the whole strip.", {{0.75, "75%"}, {0.9, "90%"}, {1, "100%"}, {1.15, "115%"}, {1.3, "130%"}, {1.5, "150%"}}, 1)
N("Compass strip", "choice", "compassAlpha", "Opacity", "How solid the strip and its icons are.", {{0.4, "40%"}, {0.6, "60%"}, {0.8, "80%"}, {1, "100%"}}, 1)
N("Compass strip", "choice", "compassFov", "Field of view", "How much of the circle the strip covers, centred on where you face. 360 shows everything around you.", {{90, "90°"}, {120, "120°"}, {180, "180°"}, {240, "240°"}, {360, "360°"}}, 180)
N("Compass strip", "check", "compassHideInstance", "Hide in dungeons and raids", "Hides the strip inside an instance (there's no map position there anyway).", nil, false)
N("Compass strip", "check", "compassHideCombat", "Hide in combat", "Hides the strip while you're in combat.", nil, false)
if SETTINGS then   -- v1.6.0: the two Hide checks are one choice
    local HV = {never = {false, false}, combat = {false, true}, instances = {true, false}, both = {true, true}}
    SETTINGS[#SETTINGS + 1] = {page = "Compass", section = "Compass strip", kind = "choice", key = "compassHide", label = "Hide",
        tip = "Hides the strip in combat, inside dungeons and raids, or both.",
        options = {{"never", "Never"}, {"combat", "Combat"}, {"instances", "Instances"}, {"both", "Both"}},
        isEnabled = function() return Opt("compassOn", true) and true or false end, disabledTip = "Turn on Show the compass first.",
        get = function() local i, c = Opt("compassHideInstance", false), Opt("compassHideCombat", false)
            return (i and c) and "both" or (i and "instances") or (c and "combat") or "never" end,
        set = function(v) local db = DB(); local h = HV[v] or HV.never
            if db then db.compassHideInstance, db.compassHideCombat = h[1], h[2] end; if f then f.dirty = true end; pcall(NS.ApplyCompass) end}
end
N("Compass look", "check", "compassBg", "Background", "A dark band behind the strip. Off (default): the strip is transparent.", nil, false)
N("Compass look", "choice", "compassBgAlpha", "Background opacity", "How dark the band is.", {{0.4, "40%"}, {0.6, "60%"}, {0.8, "80%"}, {1, "100%"}}, 0.8)
N("Compass look", "choice", "compassLetterColor", "Letter and line colour", "Colour of N / E / S / W, the line, its arrows and the centre mark.", {{"gold", "Gold"}, {"white", "White"}, {"red", "Red"}, {"blue", "Blue"}, {"green", "Green"}}, "gold")
N("Compass look", "choice", "compassFont", "Font", "Font for the letters and distances (Blizzard's own font objects).", {{"GameFontNormal", "Friz Quadrata (GameFontNormal)"}, {"NumberFontNormal", "Numbers (NumberFontNormal)"}, {"Fancy16Font", "Fancy (Fancy16Font)"}, {"SystemFont_Shadow_Med1", "System (SystemFont_Shadow_Med1)"}}, "GameFontNormal")
N("Compass look", "choice", "compassFontSize", "Letter size", "Size of N / E / S / W; distances are a little smaller.", {{10, "10"}, {12, "12"}, {14, "14"}, {16, "16"}, {18, "18"}}, 14)
N("Compass look", "choice", "compassIconSize", "Icon size", "Size of the icons on the strip.", {{20, "20"}, {24, "24"}, {28, "28"}, {32, "32"}, {36, "36"}, {40, "40"}}, ICON_DEF)
N("Compass icons", "check", "compassDist", "Distance above icons", "Each icon shows how far away it is.", nil, true)
N("Compass icons", "choice", "compassUnits", "Distance units", "Yards (the game's unit) or metres.", {{"yd", "Yards"}, {"m", "Metres"}}, "yd")
N("Compass icons", "choice", "compassRange", "Range", "Icons further away than this are left off. Quest objectives always show.", {{250, "250 yd"}, {500, "500 yd"}, {1000, "1000 yd"}, {2000, "2000 yd"}, {0, "No limit"}}, 1000)
N("Compass icons", "choice", "compassDistStyle", "Distance text style", "How the distance numbers are drawn so they read over any background.", {{"outline", "Outline"}, {"thick", "Thick outline"}, {"shadow", "Shadow"}}, "outline")
N("Compass icons", "choice", "compassDistOn", "Distance shown on", "Labels never overlap. Fit: the centre icon first, then every other one that fits without touching. Centre only: just the icon at the notch. Mouse-over only: none until you hover. The hovered icon always shows its distance.", {{"fit", "Centre + any that fit"}, {"centre", "Centre icon only"}, {"hover", "Mouse-over only"}}, "fit")
N("Compass icons", "choice", "compassDistWithin", "Show distance within", "Distances only show for things this close; further ones stay hidden (hover an icon to see its distance).", {{25, "25 yd"}, {50, "50 yd"}, {100, "100 yd"}, {200, "200 yd"}, {500, "500 yd"}, {0, "Always"}}, 100)
N("Compass icons", "choice", "compassOverlap", "Overlapping icons", "Group: icons on top of each other become one (the nearest) with a +n count; hover it for the list. Stagger: every other one drops below the line. Off: drawn as they fall.", {{"group", "Group"}, {"stagger", "Stagger"}, {"off", "Off"}}, "group")
N("Compass icons", "choice", "compassMax", "Most icons", "At most this many icons (quest objectives first, then the nearest).", {{5, "5"}, {10, "10"}, {15, "15"}, {20, "20"}, {30, "30"}, {0, "No limit"}}, 15)
N("Compass icons", "check", "compassShrink", "Smaller when far", "Icons get smaller the further away they are (quest objectives keep full size).", nil, true)
N("Compass icons", "choice", "compassMinScale", "Smallest far icon", "How small the furthest icons get.", {{0.4, "40%"}, {0.5, "50%"}, {0.6, "60%"}, {0.75, "75%"}}, 0.6)
N("Compass focus", "check", "compassFocus", "Enlarge icons at the centre", "Icons grow smoothly as they come towards the centre notch, so the one you face is the biggest.", nil, true)
N("Compass focus", "choice", "compassFocusMax", "Centre icon size", "How big the icon right at the notch gets.", {{1.25, "125%"}, {1.5, "150%"}, {1.75, "175%"}, {2, "200%"}, {2.5, "250%"}, {3, "300%"}}, FOCUS_DEF)
N("Compass focus", "check", "compassFocusName", "Name of the centre icon", "The name of the icon at the notch (quest title, NPC, place, flight path...) shown once for the whole strip, fading in and out. A group shows its nearest one's name and +n.", nil, true)
N("Compass focus", "choice", "compassNameSize", "Name text size", "Size of the centre icon's name.", {{12, "12"}, {14, "14"}, {16, "16"}, {18, "18"}, {20, "20"}}, 16)
N("Compass focus", "choice", "compassNamePos", "Name position", "Above or below the strip.", {{"above", "Above"}, {"below", "Below"}}, "above")
N("Compass focus", "choice", "compassFocusWidth", "Focus width", "How far either side of the notch icons start to grow.", {{10, "10°"}, {15, "15°"}, {20, "20°"}, {30, "30°"}, {45, "45°"}}, 20)
N("Compass focus", "check", "compassSmooth", "Smooth animation", "Icons move every frame as you turn, and their size and fade ease in and out. Off: a lighter 20-times-a-second update with instant changes.", nil, true)
N("Compass focus", "choice", "compassSmoothSpeed", "Smoothing speed", "How quickly size and fade catch up.", {{6, "Slow"}, {12, "Normal"}, {20, "Fast"}}, 12)
N("Compass focus", "check", "compassEdgeFade", "Fade towards the ends", "Icons near the ends of the strip are dimmer (quest objectives less so).", nil, true)
N("Compass look", "choice", "compassNotchSize", "Centre notch size", "The mark at the middle of the strip. Small is the old thin line; Medium and Large add a small pointer above it.", {{"small", "Small"}, {"medium", "Medium"}, {"large", "Large"}}, "medium")
N("Compass look", "choice", "compassNotchColor", "Centre notch colour", "Colour of the centre mark.", {{"line", "Same as the line"}, {"white", "White"}, {"gold", "Gold"}, {"red", "Red"}, {"blue", "Blue"}, {"green", "Green"}}, "white")
N("Compass icons", "check", "compassClamp", "Quest objectives stay at the edge", "A quest objective outside the field of view sits at the strip's end on its side instead of disappearing.", nil, true)
for _, t in ipairs(TYPES) do N("Icons on the compass", "check", t[1], t[2], t[4] .. " Quest objectives are always shown.", nil, t[3]) end
N("Learned NPC services", "check", "compassLearn", "Learn NPC spots", "No game API gives the positions of trainers, vendors, banks and other services, so the compass learns them: when you open one, where you stand is saved (for all your characters). Off: nothing new is saved; spots already learned still show.", nil, true)
for _, n in ipairs(NPC) do N("Learned NPC services", "check", "cpNpc_" .. n[1], n[2], "Show learned " .. n[2]:lower() .. " on the compass. Learned when you open one.", nil, true) end
if SETTINGS and false then   -- v1.6.0: not one of the 9 settings
    SETTINGS[#SETTINGS + 1] = {page = "Compass", section = "Learned NPC services", kind = "button", label = "Forget learned spots", buttonText = "Clear",
        tip = "Deletes every learned NPC spot (all characters). They come back as you visit the NPCs again.", key = "compassClearNPC",
        get = function() return nil end,
        set = function() NS.NPCDB().spots = {}; if f then f.dirty = true end
            print("|cFFFFD100Nolvus Guides:|r compass: learned NPC spots cleared") end}
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(NS.ApplyCompass) end)

-- v1.4.9f: follow Nolvus Guides's shared Font setting
do
    local api = nil
    if api and api.RegisterFontCallback then
        api:RegisterFontCallback(function()
            if NS and type(NS.ApplyCompass) == "function" then pcall(NS.ApplyCompass)
            elseif type(Layout) == "function" then pcall(Layout)
            end
        end)
    end
end

