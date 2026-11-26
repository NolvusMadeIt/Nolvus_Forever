-- Nolvus Guides: map icons on the world map and the minimap (from Nolvus 2.x quest map pins,
-- WorldData service pins and the travel data). Every icon type has its own switch, and clicking
-- any icon sets our waypoint there so the arrow points at it, like a map pin in the game.
-- Data: Data\QuestDB (packed text, decoded per record), Data\WorldData, Data\Travel. Everything is
-- built the first time a map needs it, and the minimap only looks at your current zone.
-- Art: only the game's own icons (cursor icons, quest atlases, taxi icons).
local _, NG = ...

---------------------------------------------------------------------------
-- QuestDB reader (records stay as text until asked for)
---------------------------------------------------------------------------
local chunks = { quests = {}, npcs = {}, objects = {}, items = {} }
NG.QuestDBChunks = chunks -- read-only, for the Lookup and Dungeons pages (Screens\Data.lua)
function NG.AddDBChunk(kind, lo, hi, text)
	if chunks[kind] and type(text) == "string" then
		local list = chunks[kind]
		list[#list + 1] = { lo = lo, hi = hi, text = "\n" .. text }
	end
end

local function decode(s)
	local out, n = {}, 0
	for f in (s .. ";"):gmatch("([^;]*);") do
		n = n + 1
		local c = f:byte(1)
		if c == 39 then
			local text = f:sub(2)
			if text:find("%", 1, true) then text = text:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end) end
			out[n] = text
		elseif c == 123 then
			local list = {}
			for e in (f:sub(2) .. ","):gmatch("([^,]*),") do list[#list + 1] = tonumber(e) end
			out[n] = list
		else
			out[n] = tonumber(f)
		end
	end
	return out
end

local cache = { quests = {}, npcs = {}, objects = {}, items = {} }
local function record(kind, id)
	if not id then return nil end
	local c = cache[kind][id]
	if c ~= nil then return c or nil end
	local rec = false
	for _, ch in ipairs(chunks[kind]) do
		if id >= ch.lo and id <= ch.hi then
			local key = "\n" .. id .. "\t"
			local s = ch.text:find(key, 1, true)
			if s then
				local e = ch.text:find("\n", s + 1, true)
				rec = decode(ch.text:sub(s + #key, (e or 0) - 1))
			end
			break
		end
	end
	cache[kind][id] = rec
	return rec or nil
end
NG.QuestDBRecord = record

local function each(v, fn)
	if type(v) == "table" then for _, x in ipairs(v) do fn(x) end elseif v then fn(v) end
end

-- Spawns of an NPC (ref > 0) or object (ref < 0) on one map, in 0-1 coords.
local function spawns(ref, map, out, limit)
	local rec = ref > 0 and record("npcs", ref) or record("objects", -ref)
	if not rec then return nil end
	local i, n = 2, #rec
	while i + 2 <= n do
		local m, count = rec[i], rec[i + 2] or 0
		local j = i + 3
		if m == map then
			for _ = 1, count do
				if rec[j] and rec[j + 1] and #out < limit then out[#out + 1] = { rec[j] / 100, rec[j + 1] / 100 } end
				j = j + 3
			end
		else
			j = j + 3 * count
		end
		i = j
	end
	return rec[1]
end

---------------------------------------------------------------------------
-- Which quests you can pick up (same rules as Nolvus 2.x QuestDB)
---------------------------------------------------------------------------
local RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64, Troll = 128 }
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local band = bit and bit.band

local questIndex -- { [startRef] = { questID, ... } }
local function buildQuestIndex()
	if questIndex then return end
	questIndex = {}
	for _, ch in ipairs(chunks.quests) do
		for id, rest in ch.text:gmatch("\n(%d+)\t([^\n]*)") do
			local starts = rest:match("^[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;[^;]*;([^;]*)")
			if starts and starts ~= "" then
				local qid = tonumber(id)
				for ref in starts:gsub("^{", ""):gmatch("[-%d]+") do
					local r = tonumber(ref)
					questIndex[r] = questIndex[r] or {}
					table.insert(questIndex[r], qid)
				end
			end
		end
	end
end

local function greyLevel(level)
	if level <= 5 then return 0 end
	if level <= 39 then return level - 5 - math.floor(level / 10) end
	if level <= 59 then return level - 1 - math.floor(level / 5) end
	return level - 9
end

local function isDone(q) return C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q) or false end
local function isOn(q) return C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(q) ~= nil end

local function available(qid, ctx)
	local r = record("quests", qid)
	if not r or r[16] then return false end
	if r[6] and r[6] ~= ctx.faction then return false end
	if band and r[4] and ctx.race and band(r[4], ctx.race) == 0 then return false end
	if band and r[5] and ctx.class and band(r[5], ctx.class) == 0 then return false end
	if isDone(qid) or isOn(qid) then return false end
	if r[3] and ctx.level < r[3] then return false end
	local lvl = r[2]
	if not NG:Get("iconLowLevel") and lvl and lvl > 0 and lvl <= greyLevel(ctx.level) then return false end
	if lvl and lvl > ctx.level + 4 then return false end
	local ok = true
	each(r[17], function(p) if not isDone(p) then ok = false end end)
	if not ok then return false end
	if r[10] then
		local any = false
		each(r[10], function(p) if isDone(p) then any = true end end)
		if not any then return false end
	end
	each(r[11], function(x) if isDone(x) or isOn(x) then ok = false end end)
	return ok and r or false
end

local function playerCtx()
	local f = UnitFactionGroup("player")
	local _, race = UnitRace("player")
	local _, class = UnitClass("player")
	return { level = UnitLevel("player") or 1, faction = f == "Alliance" and 1 or f == "Horde" and 2 or nil,
		race = race and RACE_BIT[race], class = class and CLASS_BIT[class] }
end

---------------------------------------------------------------------------
-- Icons for one map
---------------------------------------------------------------------------
local TEX = {
	flight = "Interface\\Cursor\\Taxi", vendor = "Interface\\Cursor\\Buy", trainer = "Interface\\Cursor\\Trainer",
	inn = "Interface\\Cursor\\Innkeeper", kill = "Interface\\Cursor\\Attack", loot = "Interface\\Cursor\\Pickup",
	object = "Interface\\Cursor\\Interact",
}
local ATLAS = { giver = "QuestNormal", turnin = "QuestTurnin", rare = "VignetteKill", dungeon = "Dungeon", raid = "Raid" }
local SETTING = { flight = "iconFlight", giver = "iconQuestGivers", turnin = "iconTurnIns", kill = "iconQuestTargets",
	loot = "iconQuestTargets", object = "iconQuestTargets", vendor = "iconVendors", trainer = "iconTrainers",
	inn = "iconInns", rare = "iconRares", dungeon = "iconDungeons", raid = "iconDungeons" }

local services
function NG:ServicesData()
	if services == nil then
		local fn = NG.Lazy and NG.Lazy.services
		services = false
		if fn then
			NG.Lazy.services = nil
			local ok, t = pcall(fn)
			services = ok and t or false
		end
	end
	return services or nil
end

local mapCache = {}
local function invalidate() mapCache = {} end

local function addTargets(map, out)
	if not (C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return end
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			local qid = info.questID
			local r = record("quests", qid)
			local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(qid)
			if complete then
				if r then
					each(r[8], function(ref)
						local pts = {}
						local name = spawns(ref, map, pts, 2)
						for _, p in ipairs(pts) do
							out[#out + 1] = { kind = "turnin", x = p[1], y = p[2], title = name or "", sub = string.format("[%d] %s", info.level or 0, info.title or ""), line2 = "Ready to turn in" }
						end
					end)
				end
			elseif r and r[12] then
				local objs = C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(qid) or {}
				local o = r[12]
				for k = 1, #o, 3 do
					local kind, id = o[k], o[k + 1]
					local idx = (k + 2) / 3
					local ob = objs[idx]
					if not (ob and ob.finished) then
						local text = ob and ob.text or ""
						local function put(ref, icon, limit)
							local pts = {}
							local name = spawns(ref, map, pts, limit)
							for _, p in ipairs(pts) do
								out[#out + 1] = { kind = icon, x = p[1], y = p[2], title = string.format("[%d] %s", info.level or 0, name or ""), sub = text, line2 = info.title }
							end
						end
						if kind == 1 then put(id, "kill", 8)
						elseif kind == 3 then put(-id, "object", 8)
						elseif kind == 2 then
							local ir = record("items", id)
							if ir then
								local nd = ir[2] or 0
								for d = 1, math.min(nd, 4) do put(ir[1 + 2 * d], "loot", 4) end
								local j = 3 + 2 * nd
								for d = 1, math.min(ir[j] or 0, 4) do put(-ir[j + 2 * d - 1], "object", 4) end
							end
						end
					end
				end
			end
		end
	end
end

local function build(map)
	local out = {}
	local ctx = playerCtx()
	-- Flight masters (Data\Travel)
	local data = NG.TravelData and NG:TravelData()
	if data then
		local known = NG.KnownFlightSet and NG:KnownFlightSet() or {}
		for _, t in ipairs(data.taxi) do
			if t[5] == map and (t[8] == 3 or t[8] == ctx.faction) then
				out[#out + 1] = { kind = "flight", x = t[6] / 100, y = t[7] / 100, title = t[9], taxi = t[1], known = known[t[1]] }
			end
		end
	end
	-- Services, rares, dungeon entrances (Data\WorldData)
	local S = NG.ServicesData and NG:ServicesData()
	if S then
		local function each2(list, kind, line2)
			for _, e in pairs(list or {}) do
				local p = e.pos
				if p and p[1] == map then out[#out + 1] = { kind = kind, x = p[2] / 100, y = p[3] / 100, title = e.name, sub = line2 } end
			end
		end
		each2(S.vendors, "vendor", "Vendor")
		each2(S.trainers, "trainer", "Trainer")
		each2(S.innkeepers, "inn", "Innkeeper")
		for _, e in pairs(S.rares or {}) do
			local p = e.pos
			if p and p[1] == map and e.kind == "rare" then out[#out + 1] = { kind = "rare", x = p[2] / 100, y = p[3] / 100, title = e.name, sub = "Rare" } end
		end
		for _, e in pairs(S.dungeonEntrances or {}) do
			for _, p in ipairs(e.pos or {}) do
				if p[1] == map then
					out[#out + 1] = { kind = e.type == 2 and "raid" or "dungeon", x = p[2] / 100, y = p[3] / 100, title = e.name,
						sub = e.minLevel and string.format("Level %d-%d", e.minLevel, e.maxLevel or e.minLevel) or nil }
				end
			end
		end
	end
	-- Quest givers you can take now (Data\QuestDB)
	if #chunks.quests > 0 then
		buildQuestIndex()
		local seen = {}
		for ref, list in pairs(questIndex) do
			local names
			for _, qid in ipairs(list) do
				local r = available(qid, ctx)
				if r then
					names = names or {}
					names[#names + 1] = string.format("[%d] %s", r[2] or 0, r[1] or "")
				end
			end
			if names and not seen[ref] then
				seen[ref] = true
				local pts = {}
				local name = spawns(ref, map, pts, 3)
				for _, p in ipairs(pts) do
					out[#out + 1] = { kind = "giver", x = p[1], y = p[2], title = name or "", lines = names }
				end
			end
		end
		addTargets(map, out)
	end
	return out
end

local function iconsFor(map)
	if not map then return {} end
	local c = mapCache[map]
	if not c then
		local ok, res = pcall(build, map)
		c = ok and res or {}
		mapCache[map] = c
	end
	return c
end

---------------------------------------------------------------------------
-- Pins
---------------------------------------------------------------------------
local routeFrom -- taxi node picked with right-click on a flight master

local function tip(self)
	local d = self.data
	if not d then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(d.title or "", 1, 0.82, 0)
	if d.sub and d.sub ~= "" then GameTooltip:AddLine(d.sub, 1, 1, 1, true) end
	if d.line2 then GameTooltip:AddLine(d.line2, 0.7, 0.7, 0.7, true) end
	for _, l in ipairs(d.lines or {}) do GameTooltip:AddLine(l, 1, 1, 1) end
	if d.kind == "flight" then
		GameTooltip:AddLine(d.known and "Learned" or "Not learned", d.known and 0.1 or 1, d.known and 1 or 0.3, d.known and 0.1 or 0.3)
		if routeFrom and routeFrom ~= d.taxi and NG.FlightTime then
			local t = NG:FlightTime(routeFrom, d.taxi)
			GameTooltip:AddLine(t and ("Flight from the picked flight master: " .. NG.FormatDuration(t)) or "No flight route from the picked flight master", 0.6, 0.8, 1)
		end
		GameTooltip:AddLine("Right-click: pick as start, then hover another flight master for the route time.", 0.6, 0.6, 0.6, true)
	end
	GameTooltip:AddLine("Click: waypoint here.", 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

local function click(self, button)
	local d = self.data
	if not d then return end
	if button == "RightButton" and d.kind == "flight" then
		routeFrom = d.taxi
		tip(self)
		return
	end
	if button == "LeftButton" and NG.AddWaypoint then
		NG:AddWaypoint(self.map, d.x, d.y, d.title)
	end
end

local function newPin(parent)
	local b = CreateFrame("Button", nil, parent)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b:SetScript("OnEnter", tip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", click)
	return b
end

local function paint(pin, d)
	local atlas = ATLAS[d.kind]
	if atlas then pin.icon:SetAtlas(atlas) else pin.icon:SetTexture(TEX[d.kind]) end
	pin.icon:SetDesaturated(d.kind == "flight" and not d.known or false)
	pin.icon:SetAlpha(d.kind == "flight" and not d.known and 0.7 or 1)
end

local function wanted(d) return NG:Get(SETTING[d.kind]) end

-- World map --------------------------------------------------------------------
local worldLayer, worldPins, labels, title = nil, {}, {}, nil

local function zoneLabels(shown, canvas, w, h, k)
	local n = 0
	if NG:Get("iconZoneLevels") and C_Map.GetMapChildrenInfo and C_Map.GetMapLevels and C_Map.GetMapRectOnMap and Enum and Enum.UIMapType then
		local kids = C_Map.GetMapChildrenInfo(shown, Enum.UIMapType.Zone) or {}
		for _, z in ipairs(kids) do
			local lo, hi = C_Map.GetMapLevels(z.mapID)
			local l, r, t, b = C_Map.GetMapRectOnMap(z.mapID, shown)
			if lo and lo > 0 and l then
				n = n + 1
				local fs = labels[n]
				if not fs then
					fs = worldLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
					labels[n] = fs
				end
				fs:SetText(string.format("%s\n|cff66bbff(%d-%d)|r", z.name, lo, hi or lo))
				fs:SetScale(k)
				fs:ClearAllPoints()
				fs:SetPoint("CENTER", canvas, "TOPLEFT", (l + r) / 2 * w / k, -(t + b) / 2 * h / k)
				fs:Show()
			end
		end
	end
	for i = n + 1, #labels do labels[i]:Hide() end
	if title then
		local lo, hi = C_Map.GetMapLevels and C_Map.GetMapLevels(shown)
		local info = C_Map.GetMapInfo(shown)
		if NG:Get("iconZoneLevels") and lo and lo > 0 and info then
			title:SetText(string.format("%s (%d-%d)", info.name, lo, hi or lo))
			title:Show()
		else
			title:Hide()
		end
	end
end

local function refreshWorld()
	if not worldLayer then return end
	local on = WorldMapFrame:IsShown() and NG:Get("mapIconsWorld") and not NG:IsSuppressed()
	local shown = on and WorldMapFrame:GetMapID()
	local n = 0
	if shown then
		local canvas = WorldMapFrame:GetCanvas()
		local w, h = canvas:GetWidth(), canvas:GetHeight()
		local k = 1 / ((canvas:GetScale() or 1) > 0 and canvas:GetScale() or 1)
		local size = 16 * (NG:Get("iconSize") or 1) * k
		for _, d in ipairs(iconsFor(shown)) do
			if wanted(d) then
				n = n + 1
				local pin = worldPins[n] or newPin(worldLayer)
				worldPins[n] = pin
				pin.data, pin.map = d, shown
				paint(pin, d)
				pin:SetSize(size, size)
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", canvas, "TOPLEFT", d.x * w, -d.y * h)
				pin:Show()
			end
		end
		zoneLabels(shown, canvas, w, h, k)
	else
		for _, fs in ipairs(labels) do fs:Hide() end
		if title then title:Hide() end
	end
	for i = n + 1, #worldPins do worldPins[i]:Hide() end
end

-- Minimap ----------------------------------------------------------------------
local miniLayer, miniPins, acc = nil, {}, 0
local EDGE = 0.92

local axisCache = {}
local function axes(map)
	local a = axisCache[map]
	if a ~= nil then return a end
	local c0, x0, y0 = NG.WorldPos(map, 0, 0)
	local _, x1, y1 = NG.WorldPos(map, 1, 0)
	local _, x2, y2 = NG.WorldPos(map, 0, 1)
	a = false
	if c0 and x1 and x2 then
		local ex, ey, sx, sy = x1 - x0, y1 - y0, x2 - x0, y2 - y0
		local el, sl = math.sqrt(ex * ex + ey * ey), math.sqrt(sx * sx + sy * sy)
		if el > 0 and sl > 0 then a = { ex / el, ey / el, sx / sl, sy / sl } end
	end
	axisCache[map] = a
	return a
end

local function refreshMini()
	if not miniLayer then return end
	local n = 0
	local map = NG:Get("mapIconsMinimap") and not NG:IsSuppressed() and C_Map.GetBestMapForUnit("player")
	local radius = map and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
	if map and radius and radius > 0 then
		local half = Minimap:GetWidth() / 2
		local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or nil
		local sinF, cosF = facing and math.sin(facing), facing and math.cos(facing)
		local size = 12 * (NG:Get("iconSize") or 1)
		local pos = C_Map.GetPlayerMapPosition(map, "player")
		local ax = pos and axes(map)
		local cp, pwx, pwy
		if ax then cp, pwx, pwy = NG.WorldPos(map, pos.x, pos.y) end
		for _, d in ipairs(cp and iconsFor(map) or {}) do
			if wanted(d) and n < 60 then
				if d.wx == nil then
					local c, wx, wy = NG.WorldPos(map, d.x, d.y)
					d.wc, d.wx, d.wy = c, wx or false, wy
				end
				local east, north
				if d.wx and d.wc == cp then
					local dx, dy = d.wx - pwx, d.wy - pwy
					east, north = dx * ax[1] + dy * ax[2], -(dx * ax[3] + dy * ax[4])
				end
				if east then
					local nx, ny = east / radius, north / radius
					if facing then nx, ny = nx * cosF + ny * sinF, -nx * sinF + ny * cosF end
					if nx * nx + ny * ny <= EDGE * EDGE then
						n = n + 1
						local pin = miniPins[n] or newPin(miniLayer)
						miniPins[n] = pin
						pin.data, pin.map = d, map
						paint(pin, d)
						pin:SetSize(size, size)
						pin:ClearAllPoints()
						pin:SetPoint("CENTER", Minimap, "CENTER", nx * half, ny * half)
						pin:Show()
					end
				end
			end
		end
	end
	for i = n + 1, #miniPins do miniPins[i]:Hide() end
end

function NG:RefreshMapIcons()
	refreshWorld()
	refreshMini()
end

local function setupWorld()
	if worldLayer or not (WorldMapFrame and WorldMapFrame.GetCanvas) then return end
	local canvas = WorldMapFrame:GetCanvas()
	worldLayer = CreateFrame("Frame", nil, canvas)
	worldLayer:SetAllPoints(canvas)
	worldLayer:SetFrameLevel(canvas:GetFrameLevel() + 50) -- under our waypoint pins (+60)
	local host = WorldMapFrame.ScrollContainer or WorldMapFrame
	title = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOP", host, "TOP", 0, -12)
	WorldMapFrame:HookScript("OnShow", refreshWorld)
	WorldMapFrame:HookScript("OnHide", refreshWorld)
	hooksecurefunc(WorldMapFrame, "OnMapChanged", refreshWorld)
	hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", refreshWorld)
	refreshWorld()
end

NG:AddModule("MapIcons", function()
	miniLayer = CreateFrame("Frame", nil, Minimap)
	miniLayer:SetAllPoints(Minimap)
	miniLayer:SetFrameLevel(Minimap:GetFrameLevel() + 8) -- under the waypoint pins and rim arrow (+12)
	miniLayer:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < 0.25 then return end
		acc = 0
		refreshMini()
	end)
	setupWorld()
	NG:On("ADDON_LOADED", function() setupWorld() end)
	local pending
	local function changed()
		if pending then return end
		pending = true
		C_Timer.After(0.5, function()
			pending = false
			invalidate()
			refreshWorld()
		end)
	end
	for _, ev in ipairs({ "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "QUEST_ACCEPTED", "PLAYER_LEVEL_UP", "TAXIMAP_OPENED", "UNIT_QUEST_LOG_CHANGED" }) do
		NG:On(ev, changed)
	end
	NG:Watch({ "mapIconsWorld", "mapIconsMinimap", "iconSize", "iconFlight", "iconQuestGivers", "iconTurnIns", "iconQuestTargets",
		"iconVendors", "iconTrainers", "iconInns", "iconRares", "iconDungeons", "iconZoneLevels", "iconLowLevel", "suppressed", "standby" }, function(key)
		if key == "iconLowLevel" then invalidate() end
		NG:RefreshMapIcons()
	end)
end)
