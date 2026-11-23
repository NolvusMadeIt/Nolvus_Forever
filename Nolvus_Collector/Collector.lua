local ADDON = ...
local ns = Nolvus
if not ns then return end

local STORE_MAX = 262144
local THROTTLE = 0.5
local type, tonumber, tostring, floor = type, tonumber, tostring, math.floor
local concat, format = table.concat, string.format
local GetTime = GetTime

local db, seen, primed
local lastAt, lastKey = -1e9, ""
local vendorWaiting
local detail, complete

local function usable(v)
	if v == nil then return false end
	if issecretvalue and issecretvalue(v) then return false end
	return true
end

local function num(v)
	if usable(v) and type(v) == "number" then return v end
end

local function str(v)
	if usable(v) and type(v) == "string" and v ~= "" then return v end
end

local function enabled()
	return ns.Get and ns.Get("collector.enabled") == true
end

local function coord(v)
	v = floor((v or 0) * 10 + 0.5) / 10
	if v < 0 then return 0 end
	if v > 100 then return 100 end
	return v
end

local function position(unit)
	if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
	if unit and unit ~= "player" then
		local map = C_Map.GetBestMapForUnit(unit)
		if usable(map) and type(map) == "number" then
			local p = C_Map.GetPlayerMapPosition(map, unit)
			if p and usable(p.x) and usable(p.y) and type(p.x) == "number" and type(p.y) == "number" and not (p.x == 0 and p.y == 0) then
				return map, coord(p.x * 100), coord(p.y * 100)
			end
		end
	end
	local map = C_Map.GetBestMapForUnit("player")
	if not (usable(map) and type(map) == "number") then return end
	local p = C_Map.GetPlayerMapPosition(map, "player")
	if not (p and usable(p.x) and usable(p.y) and type(p.x) == "number" and type(p.y) == "number") then return map end
	return map, coord(p.x * 100), coord(p.y * 100)
end

local function parseGUID(guid)
	if not (usable(guid) and type(guid) == "string") then return end
	local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
	return kind, tonumber(id)
end

local function npcRef(unit)
	local kind, id = parseGUID(UnitGUID and UnitGUID(unit or "npc"))
	if not id then return end
	if kind == "Creature" or kind == "Vehicle" then return "c", id end
	if kind == "GameObject" then return "o", id end
end

local function store()
	local d = NolvusCollectorDB
	if type(d) ~= "table" or d.v ~= 1 then
		d = { v = 1, lines = {} }
		NolvusCollectorDB = d
	end
	if type(d.lines) ~= "table" then d.lines = {} end
	if not primed or db ~= d then
		seen, primed = {}, true
		local n = 0
		for i = 1, #d.lines do
			local line = d.lines[i]
			if type(line) == "string" then
				n = n + #line + 1
				seen[line] = true
			end
		end
		d.bytes = n
	end
	db = d
	return d
end

local function add(line)
	if not enabled() or type(line) ~= "string" or line == "" then return end
	local d = store()
	if seen[line] then return end
	if (d.bytes or 0) + #line + 1 > STORE_MAX then return end
	seen[line] = true
	d.lines[#d.lines + 1] = line
	d.bytes = (d.bytes or 0) + #line + 1
end

local function fmt(...)
	local n = select("#", ...)
	local out = {}
	for i = 1, n do
		local v = select(i, ...)
		if v == nil then
			out[i] = ""
		elseif type(v) == "number" then
			if v == floor(v) then out[i] = format("%d", v) else out[i] = tostring(v) end
		else
			out[i] = tostring(v)
		end
	end
	return concat(out, "\t")
end

local function seeUnit(unit)
	if not enabled() then return end
	local now = GetTime and GetTime() or 0
	if now - lastAt < THROTTLE then return end
	if UnitIsPlayer and UnitIsPlayer(unit) then return end
	local kind, id = npcRef(unit)
	if not id then return end
	local map, x, y = position(unit)
	if not (map and x and y) then return end
	local key = kind .. ":" .. id .. ":" .. map .. ":" .. x .. ":" .. y
	if key == lastKey and now - lastAt < 2 then return end
	lastAt, lastKey = now, key
	local name = str(UnitName and UnitName(unit)) or ""
	name = name:gsub("[\t\r\n]", " ")
	if #name > 80 then name = name:sub(1, 80) end
	local level = num(UnitLevel and UnitLevel(unit)) or 0
	add(fmt(kind == "o" and "o" or "n", id, name, level, map, x, y))
end

local function vendorItems()
	if not (GetMerchantNumItems and GetMerchantItemID) then return nil, 0 end
	local n = GetMerchantNumItems() or 0
	local out = {}
	for i = 1, n do
		local id = num(GetMerchantItemID(i))
		if id then out[#out + 1] = format("%d", id) end
	end
	return #out > 0 and concat(out, ",") or nil, n
end

local function recordVendor()
	if not enabled() then return end
	local kind, id = npcRef("npc")
	if not id or kind == "o" then
		kind, id = npcRef("target")
	end
	local items, n = vendorItems()
	if n == 0 then
		vendorWaiting = true
		return
	end
	vendorWaiting = nil
	local map, x, y = position("npc")
	if not (map and x and y) then map, x, y = position("player") end
	if not (map and x and y and id) then return end
	add(fmt("v", id, map, x, y, items or ""))
end

local function questID()
	local q = GetQuestID and GetQuestID()
	return num(q)
end

local function questCtx()
	local kind, id = npcRef("npc")
	local map, x, y = position("npc")
	if not (map and x and y) then map, x, y = position("player") end
	return { q = questID(), kind = kind, id = id, map = map, x = x, y = y, at = GetTime and GetTime() or 0 }
end

local function recordGiver(role, ctx)
	if not (ctx and ctx.q and ctx.kind and ctx.id and ctx.map and ctx.x and ctx.y) then return end
	add(fmt("g", ctx.q, role, ctx.kind, ctx.id, ctx.map, ctx.x, ctx.y))
end

local function recordQuest(flag, ctx, q)
	q = q or (ctx and ctx.q)
	if not q then return end
	local map, x, y
	if ctx then map, x, y = ctx.map, ctx.x, ctx.y end
	if not (map and x and y) then map, x, y = position("player") end
	if not (map and x and y) then return end
	add(fmt("q", q, flag, map, x, y))
end

local function take(ctx, q)
	if not ctx then return end
	if ctx.q and q and ctx.q ~= q then return end
	if (GetTime and GetTime() or 0) - (ctx.at or 0) > 30 then return end
	return ctx
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, a, b)
	if event == "ADDON_LOADED" then
		if a == ADDON then store() end
		return
	end
	if not enabled() then return end
	if event == "PLAYER_TARGET_CHANGED" then
		seeUnit("target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		seeUnit("mouseover")
	elseif event == "MERCHANT_SHOW" then
		recordVendor()
	elseif event == "MERCHANT_UPDATE" then
		if vendorWaiting then recordVendor() end
	elseif event == "MERCHANT_CLOSED" then
		vendorWaiting = nil
	elseif event == "QUEST_DETAIL" then
		detail = questCtx()
		recordGiver("s", detail)
	elseif event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then
		complete = questCtx()
		recordGiver("e", complete)
	elseif event == "QUEST_ACCEPTED" then
		local q = num(a) or num(b)
		local ctx = take(detail, q)
		if ctx then detail = nil end
		recordQuest("a", ctx, q)
		if ctx then recordGiver("s", ctx) end
	elseif event == "QUEST_TURNED_IN" then
		local q = num(a) or num(b)
		local ctx = take(complete, q)
		if ctx then complete = nil end
		recordQuest("c", ctx, q)
		if ctx then recordGiver("e", ctx) end
	end
end)

local events = {
	"ADDON_LOADED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT",
	"MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED",
	"QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_ACCEPTED", "QUEST_TURNED_IN",
}
for i = 1, #events do
	pcall(frame.RegisterEvent, frame, events[i])
end

if ns.On then
	ns.On("SETTING_CHANGED", function(path)
		if path == "collector.enabled" then store() end
	end)
end

ns.RegisterDefaults("collector", { enabled = false })
