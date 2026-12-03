










local ADDON, ns = (...), NolvusQuests
local L = ns.L

local type, floor, format, pcall = type, math.floor, string.format, pcall

local Maps = {}
ns.Maps = Maps

ns.RegisterDefaults("maps", {
	zoneLevels = true,
	coords = true,
	minimapCoords = false,





	minimapButton = true,
	minimapButtonAngle = 225,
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






local function undoMinimapButtonKept()
	local db = ns.DB()
	if not db.minimapButtonKept then return end
	db.minimapButtonKept = nil
	if ns.GamepadUI() then return end
	local maps = type(db.settings) == "table" and db.settings.maps
	if type(maps) == "table" and maps.minimapButton == false then maps.minimapButton = nil end
end
ns.OnInit(undoMinimapButtonKept)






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








function Maps.CompactFrame(name, posKey, defaultPoint, dx, dy)
	local f = CreateFrame("Frame", name, ns.UIParent)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)


	f.psLight = true
	local T = ns.Theme
	if T and T.Skin then T.Skin(f, "window") end
	local function place()
		f:ClearAllPoints()
		local p = ns.Get(posKey)
		if type(p) == "table" and type(p[1]) == "string" then
			f:SetPoint(p[1], UIParent, p[1], p[2] or 0, p[3] or 0)
		else
			f:SetPoint(defaultPoint, UIParent, defaultPoint, dx, dy)
		end
	end


	f.psDrag = { locked = function() return ns.DragLocked() end, onStop = function(self)
		local cx, cy = self:GetCenter()
		local ux, uy = UIParent:GetCenter()
		local s = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
		ns.Set(posKey, { "CENTER", floor(cx * s - ux + 0.5), floor(cy * s - uy + 0.5) })
	end }
	ns.DragWindow(f, f, f.psDrag)
	f.Place = place
	place()
	f:Hide()
	return f
end
