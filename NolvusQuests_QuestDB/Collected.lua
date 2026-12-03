local E = _G.NolvusQuests
local Q = E and E.QuestDB
local Col = E and E.Collected
if not (Q and Q.AddExtra and Q.NpcRecord and Col and Col.Get) then return end

local format, byte, concat = string.format, string.byte, table.concat

local function esc(s)
	return (tostring(s or ""):gsub("[%%;\t\r\n]", function(c) return format("%%%02X", byte(c)) end))
end

local function lines(kind, record)
	local list = Col.Get()[kind]
	local ids = Col.Sorted(list)
	local out = {}
	for i = 1, #ids do
		local id = ids[i]
		local e = list[id]
		if e.name and e.name ~= "" and not record(id) then
			local clusters = Col.Clusters(e, 30)
			if #clusters > 0 then
				local parts = { "'" .. esc(e.name) }
				local byMap, order = {}, {}
				for k = 1, #clusters do
					local c = clusters[k]
					if not byMap[c.map] then
						byMap[c.map] = {}
						order[#order + 1] = c.map
					end
					local list2 = byMap[c.map]
					list2[#list2 + 1] = c
				end
				for m = 1, #order do
					local group = byMap[order[m]]
					parts[#parts + 1] = order[m]
					parts[#parts + 1] = 1
					parts[#parts + 1] = #group
					for g = 1, #group do
						parts[#parts + 1] = group[g].x
						parts[#parts + 1] = group[g].y
						parts[#parts + 1] = group[g].r
					end
				end
				out[#out + 1] = "\n" .. id .. "\t" .. concat(parts, ";")
			end
		end
	end
	if #out > 0 then return concat(out) .. "\n" end
end

local npcs = lines("npc", Q.NpcRecord)
if npcs then Q.AddExtra("npcs", npcs) end
local objects = lines("object", Q.ObjectRecord)
if objects then Q.AddExtra("objects", objects) end
local rares = lines("rare", Q.NpcRecord)
if rares then Q.AddExtra("npcs", rares) end
