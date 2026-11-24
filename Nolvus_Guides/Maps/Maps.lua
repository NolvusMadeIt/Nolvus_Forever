local ADDON, ns = ...
local L = ns.L

local type, floor, format, pcall = type, math.floor, string.format, pcall

local Maps = {}
ns.Maps = Maps

ns.RegisterDefaults("maps", {
	zoneLevels = true,
	coords = true,
	minimapCoords = false,
	minimapButton = ns.GamepadUI(),
	minimapButtonAngle = 225,
	updatePulse = true,
	reveal = "tint",
	dungeonPins = false,
	taxiPins = false,
	dockPins = false,
	innPins = false,
	travelMinimap = false,
	flightTimer = true,
	instances = true,
	instanceDisplay = false,
	perHour = 5,
	perDay = 30,
	timerPos = false,
	trackerPos = false,
})

---------------------------------------------------------------------------
-- Shared helpers
---------------------------------------------------------------------------

function Maps.FormatTime(seconds)
	seconds = floor((seconds or 0) + 0.5)
	if seconds < 0 then seconds = 0 end
	local h = floor(seconds / 3600)
	local m = floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then return format("%d:%02d:%02d", h, m, s) end
	return format("%d:%02d", m, s)
end

function Maps.FormatCoords(x, y)
	if not (type(x) == "number" and type(y) == "number") then return "—" end
	return format("%.1f, %.1f", floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10)
end

function Maps.Faction()
	local C = ns.Compat
	local info = C and C.GetPlayerInfo and C.GetPlayerInfo()
	local f = info and info.faction
	return f == "Alliance" and 1 or f == "Horde" and 2 or 0
end

function Maps.Allowed(mask, faction)
	return mask == 3 or (faction ~= 0 and mask == faction)
end

function Maps.CharTable(key)
	local s = ns.CharState()
	if type(s[key]) ~= "table" then s[key] = {} end
	return s[key]
end

function Maps.AccountTable(key)
	local db = ns.DB()
	if type(db[key]) ~= "table" then db[key] = {} end
	return db[key]
end

---------------------------------------------------------------------------
-- Client calls Compat does not cover (verified against Forever FrameXML)
---------------------------------------------------------------------------

local Client = {}
Maps.Client = Client

local readable = ns.Compat.Readable

function Client.GetInstance()
	if not (IsInInstance and GetInstanceInfo) then return nil end
	local inside, kind = IsInInstance()
	if not inside then return nil end
	local name, itype, difficultyID, _, _, _, _, instanceID = GetInstanceInfo()
	return name, itype or kind, difficultyID, instanceID
end

function Client.GetSavedInstances()
	local out = {}
	if not (GetNumSavedInstances and GetSavedInstanceInfo) then return out end
	for i = 1, GetNumSavedInstances() or 0 do
		local name, id, reset, difficulty, locked, extended, _, isRaid, maxPlayers, difficultyName, total, done = GetSavedInstanceInfo(i)
		if name then
			out[#out + 1] = {
				name = name, id = id, reset = reset or 0, difficulty = difficulty,
				locked = locked and true or false, extended = extended and true or false,
				isRaid = isRaid and true or false, maxPlayers = maxPlayers,
				difficultyName = difficultyName, total = total, done = done,
			}
		end
	end
	return out
end

function Client.RequestRaidInfo()
	if RequestRaidInfo then RequestRaidInfo() end
end

function Client.GetXP()
	local level = readable(UnitLevel and UnitLevel("player"))
	local xp = readable(UnitXP and UnitXP("player"))
	local xpMax = readable(UnitXPMax and UnitXPMax("player"))
	return level, xp, xpMax
end

function Client.TaxiSlot(slot)
	local id, name
	local mapID = GetTaxiMapID and GetTaxiMapID()
	if mapID and C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
		local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
		if ok and type(list) == "table" then
			for i = 1, #list do
				local info = list[i]
				if type(info) == "table" and info.slotIndex == slot then
					id, name = info.nodeID, info.name
					break
				end
			end
		end
	end
	if not name and TaxiNodeName then
		name = TaxiNodeName(slot)
		if name == "" then name = nil end
	end
	return id, name
end

function Client.TaxiCurrent()
	if not (NumTaxiNodes and TaxiNodeGetType) then return nil end
	for i = 1, NumTaxiNodes() or 0 do
		if TaxiNodeGetType(i) == "CURRENT" then return Client.TaxiSlot(i) end
	end
	return nil
end

local function off(key)
	return function() return not ns.Get(key) end
end

local MAP = L["Map"]

local function register(spec)
	if not ns.RegisterOptions then return end
	local ok, err = ns.RegisterOptions(spec)
	if not ok and err then ns.Debug(err) end
end

register({
	page = MAP, tab = L["Rares & travel"], section = L["Dungeons and travel"],
	controls = {
		{ kind = "toggle", key = "maps.dungeonPins", label = L["Dungeon entrances"], search = "instance, dungeon, entrance, map pins, icons, markers",
			help = L["Marks each dungeon entrance with its level range. Click to open the dungeon's guide, or to set a waypoint when there is none; Shift-click always sets a waypoint. Needs the Codex pack."] },
		{ kind = "toggle", key = "maps.taxiPins", label = L["Flight masters"], search = "flight, taxi, flight path, gryphon, wind rider, map pins, icons, markers",
			help = L["Your faction's and neutral flight masters: green when known, amber when not yet discovered. The tooltip lists destinations and flight times."] },
		{ kind = "toggle", key = "maps.dockPins", label = L["Boats and zeppelins"], search = "boat, ship, zeppelin, tram, dock, map pins, icons, markers",
			help = L["Docks, zeppelin towers and the Deeprun Tram, with where they go."] },
		{ kind = "toggle", key = "maps.innPins", label = L["Inns"], search = "inn, innkeeper, hearth, hearthstone, map pins, icons, markers",
			help = L["Innkeepers; the one your Hearthstone is bound to is marked."] },
		{ kind = "toggle", key = "maps.travelMinimap", label = L["Travel icons on the minimap"], search = "flight, taxi, boat, inn, minimap icons, markers",
			help = L["Shows the flight masters, docks and inns turned on here on the minimap as well."] },
	},
})

register({
	page = MAP, tab = L["Zones"], section = L["Zones"],
	controls = {
		{ kind = "dropdown", key = "maps.reveal", label = L["Unexplored areas"], search = "fog of war, reveal map, unexplored, explore, undiscovered",
			help = L["Shows the parts of each zone you have not explored yet, so the whole map is there before you visit. Tinted keeps them apart from where you have been."],
			choices = { { value = "off", label = L["Hidden"] }, { value = "on", label = L["Revealed"] }, { value = "tint", label = L["Revealed and tinted"] } } },
		{ kind = "toggle", key = "maps.zoneLevels", label = L["Zone level ranges"], search = "zone levels, level range, where to level",
			help = L["Shows each zone's level range on the continent and zone maps, coloured by difficulty for your level."] },
	},
})

local function coords()
	return { kind = "toggle", key = "maps.coords", label = L["Coordinates"], search = "coords, position, location, xy, cursor",
		help = L["Shows your position and the cursor's position under the world map."] }
end
local function minimapCoords()
	return { kind = "toggle", key = "maps.minimapCoords", label = L["Coordinates on the minimap"], search = "coords, position, location, xy",
		help = L["A small readout of your position at the bottom of the minimap."] .. " " .. L["With the Minimap module on (Quality of Life > Map), its Info Bar shows your coordinates instead."],
		disabled = function() return ns.Get("qol.mmEnabled") and true or false end }
end
local function updatePulse()
	return { kind = "toggle", key = "maps.updatePulse", label = L["Pulse for updates"], search = "update, new version, pulse, glow, minimap, reload, restart",
		help = L["The minimap button pulses when a newer Nolvus Guides is seen in your guild or group, or right after you update, until you click it. Click it to read the notice."] }
end
local function minimapButton()
	return { kind = "toggle", key = "maps.minimapButton", label = L["Minimap button"], search = "minimap icon, minimap button, hide button, launcher",
		help = L["A Nolvus Guides button on the edge of the minimap. Click to open Nolvus, right-click for the menu, drag to move it."] }
end

register({ page = MAP, tab = L["Zones"], section = L["Coordinates"], controls = { coords(), minimapCoords() } })
register({ page = MAP, tab = L["Guide & quests"], section = L["Guide"], controls = { minimapButton(), updatePulse() } })
register({ page = L["Quality of Life"], tab = L["Map"], section = L["Minimap"], controls = { minimapButton(), updatePulse() } })
register({ page = L["Quality of Life"], tab = L["Map"], section = L["Coordinates"], controls = { coords(), minimapCoords() } })

do
	local QOL = L["Quality of Life"]
	register({
		page = QOL, tab = L["Travel"], section = L["Flight timer"],
		controls = {
			{ kind = "toggle", key = "maps.flightTimer", label = L["Flight timer"], search = "flight, taxi, timer, time left",
				help = L["While flying, shows the destination and the time left. Learns each route's real duration for this character; drag to move."] },
			{ kind = "button", button = L["Forget"], label = L["Forget learned flight times"],
				help = L["Clears this character's recorded flight durations; estimates are used until they are flown again."],
				onClick = function()
					ns.CharState().flightTimes = {}
					ns.Print(L["Learned flight times cleared."])
				end },
		},
	})
	register({
		page = QOL, tab = L["Trackers"], section = L["Instances"],
		controls = {
			{ kind = "toggle", key = "maps.instances", label = L["Track instances"], search = "dungeon, instance lockout, instance cap, reset, runs",
				help = L["Records dungeon and raid entries, time and experience per run. /nolvus instances lists them."] },
			{ kind = "toggle", key = "maps.instanceDisplay", label = L["Compact display"],
				help = L["Shows the hourly instance count and the current run while it matters; drag to move."],
				disabled = off("maps.instances") },
		},
	})
	register({
		page = QOL, tab = L["Trackers"], section = L["Instance limits"],
		controls = {
			{ kind = "slider", key = "maps.perHour", label = L["Instances per hour"], min = 1, max = 10, step = 1, format = "%d",
				help = L["Classic allows 5 new instances per hour per account. Forever may differ; adjust if it does."],
				disabled = off("maps.instances") },
			{ kind = "slider", key = "maps.perDay", label = L["Instances per day"], min = 0, max = 60, step = 1, format = "%d",
				help = L["Classic Era allows 30 new instances per 24 hours per account; 0 ignores the daily cap. Forever may differ."],
				disabled = off("maps.instances") },
			{ kind = "button", button = L["Clear"], label = L["Clear instance history"],
				help = L["Forgets recorded entries and runs (the server's own limit is not affected)."],
				onClick = function() if Maps.ClearInstances then Maps.ClearInstances() end end },
		},
	})
end

---------------------------------------------------------------------------
-- Draggable compact frames (flight timer, instance tracker)
---------------------------------------------------------------------------

function Maps.CompactFrame(name, posKey, defaultPoint, dx, dy)
	local f = CreateFrame("Frame", name, UIParent)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	local T = ns.Theme
	if T and T.Skin then T.Skin(f, "panel") end
	local function place()
		f:ClearAllPoints()
		local p = ns.Get(posKey)
		if type(p) == "table" and type(p[1]) == "string" then
			f:SetPoint(p[1], UIParent, p[1], p[2] or 0, p[3] or 0)
		else
			f:SetPoint(defaultPoint, UIParent, defaultPoint, dx, dy)
		end
	end
	local moving = false
	f:SetScript("OnDragStart", function(self)
		if ns.DragLocked() then return end
		moving = true
		self:StartMoving()
	end)
	f:SetScript("OnDragStop", function(self)
		if not moving then return end
		moving = false
		self:StopMovingOrSizing()
		local cx, cy = self:GetCenter()
		local ux, uy = UIParent:GetCenter()
		local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
		ns.Set(posKey, { "CENTER", floor(cx * s - ux + 0.5), floor(cy * s - uy + 0.5) })
	end)
	f.Place = place
	place()
	f:Hide()
	return f
end
