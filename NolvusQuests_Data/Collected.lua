local E = _G.NolvusQuests
local C = E and E.Codex
local Col = E and E.Collected
if not (C and C.Register and C.Name and Col and Col.Get) then return end

local format, floor, concat = string.format, math.floor, table.concat

local function clean(s)
	return (tostring(s or ""):gsub("[\t\r\n]", " "))
end

local function known(kind, id)
	return C.Name(kind, id) ~= nil
end

local function spawnFields(e)
	local out = {}
	local maps = {}
	for map in pairs(e.spots) do maps[#maps + 1] = map end
	table.sort(maps)
	for i = 1, #maps do
		local pts = e.spots[maps[i]]
		local parts = { maps[i], "" }
		for k = 1, #pts, 2 do
			parts[#parts + 1] = floor(pts[k] * 10 + 0.5)
			parts[#parts + 1] = floor(pts[k + 1] * 10 + 0.5)
		end
		if #parts >= 4 then out[#out + 1] = concat(parts, ",") end
	end
	return out
end

local function csv(list)
	return list and #list > 0 and concat(list, ",") or ""
end

local function group(kind, groupName, make)
	local list = Col.Get()[kind]
	local ids = Col.Sorted(list)
	local names, recs, added = {}, {}, {}
	for i = 1, #ids do
		local id = ids[i]
		local e = list[id]
		if e.name and e.name ~= "" and not known(groupName == "rare" and "npc" or groupName, id) then
			local flags, rec = make(e)
			names[#names + 1] = "\n" .. id .. "\t" .. (flags or "") .. "\t" .. clean(e.name)
			if rec then recs[#recs + 1] = "\n" .. id .. "\t" .. rec end
			added[#added + 1] = e
		end
	end
	if #names == 0 then return end
	C.Register(groupName, concat(names), #recs > 0 and concat(recs) or nil)
	return added
end

local function npcRecord(rare)
	return function(e)
		local lv = e.level and tostring(e.level) or ""
		local flags = (rare and "r" or "") .. ((rare and e.boss) and "b" or "")
		local roles = e.vendor and "vendor" or ""
		local rec = { lv, lv, "", flags, "", roles, csv(e.loot) }
		local sp = spawnFields(e)
		for i = 1, #sp do rec[#rec + 1] = sp[i] end
		return "", concat(rec, ";")
	end
end

local npcs = group("npc", "npc", npcRecord(false))
local rares = group("rare", "rare", npcRecord(true))

group("object", "object", function(e)
	local rec = { "0", csv(e.loot) }
	local sp = spawnFields(e)
	for i = 1, #sp do rec[#rec + 1] = sp[i] end
	return "", concat(rec, ";")
end)

group("quest", "quest", function(e)
	local s, f = e.start, e.finish
	local rec = {
		"", "", "", "", "", "",
		s and csv(s.c) or "", s and csv(s.o) or "", "",
		f and csv(f.c) or "", f and csv(f.o) or "",
		"", "", "", "",
	}
	return "", concat(rec, ";")
end)

group("item", "item", function(e)
	local rec = { tostring(e.quality or ""), "", "", "", "", "", "" }
	for _, npc in ipairs(e.droppedBy or {}) do rec[#rec + 1] = "d" .. npc .. ",,,l" end
	for _, npc in ipairs(e.soldBy or {}) do rec[#rec + 1] = "v" .. npc .. ",,,l" end
	for _, obj in ipairs(e.objects or {}) do rec[#rec + 1] = "o" .. obj .. ",,l" end
	return tostring(e.quality or ""), concat(rec, ";")
end)

local function extend(kind, added)
	local base = C.Index and C.Index(kind)
	local fold = E.Search and E.Search.Fold
	if not (base and fold and added and #added > 0) then return end
	local lines = {}
	for i = 1, #added do
		local e = added[i]
		local name = clean(e.name)
		lines[#lines + 1] = "\2" .. fold(name):gsub("^ ", "") .. "\1" .. e.id .. "," .. (e.quality or "") .. ",," .. #name .. "\n"
	end
	if C.RegisterIndex then C.RegisterIndex(kind, base .. concat(lines)) end
end

extend("npc", npcs)
extend("rare", rares)
