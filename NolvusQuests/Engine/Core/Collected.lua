local ADDON, ns = (...), NolvusQuests
local Col = {}
ns.Collected = Col

local abs, floor = math.abs, math.floor
local MAX_MAPS, MAX_POINTS = 6, 16
local built

local function fields(line)
	local t, n = {}, 0
	for f in (line .. "\t"):gmatch("([^\t]*)\t") do
		n = n + 1
		t[n] = f
	end
	return t, n
end

local function entry(kind, id)
	local list = built[kind]
	local e = list[id]
	if not e then
		e = { id = id, spots = {}, maps = 0 }
		list[id] = e
	end
	return e
end

local function spot(e, map, x, y)
	if not (map and x and y) then return end
	local pts = e.spots[map]
	if not pts then
		if e.maps >= MAX_MAPS then return end
		pts = {}
		e.spots[map] = pts
		e.maps = e.maps + 1
	end
	for i = 1, #pts, 2 do
		if abs(pts[i] - x) < 2 and abs(pts[i + 1] - y) < 2 then return end
	end
	if #pts < MAX_POINTS * 2 then
		pts[#pts + 1] = x
		pts[#pts + 1] = y
	end
end

local function named(e, name, level)
	if name and name ~= "" and not e.name then e.name = name end
	level = tonumber(level)
	if level and level > 0 and not e.level then e.level = level end
end

local function listAdd(list, v)
	for i = 1, #list do
		if list[i] == v then return end
	end
	if #list < 40 then list[#list + 1] = v end
end

local function build()
	built = { npc = {}, object = {}, rare = {}, quest = {}, item = {}, count = 0 }
	local d = _G.NolvusCollectorDB
	local lines = type(d) == "table" and d.lines
	if type(lines) ~= "table" then return end
	for i = 1, #lines do
		local line = lines[i]
		if type(line) == "string" then
			local t = fields(line)
			local k = t[1]
			local id = tonumber(t[2])
			if k == "n" or k == "k" then
				if id then
					local e = entry("npc", id)
					named(e, t[3], t[4])
					spot(e, tonumber(t[5]), tonumber(t[6]), tonumber(t[7]))
				end
			elseif k == "o" then
				if id then
					local e = entry("object", id)
					named(e, t[3], t[4])
					spot(e, tonumber(t[5]), tonumber(t[6]), tonumber(t[7]))
				end
			elseif k == "r" then
				if id then
					local e = entry("rare", id)
					named(e, t[3], nil)
					e.boss = t[4] == "worldboss"
					spot(e, tonumber(t[5]), tonumber(t[6]), tonumber(t[7]))
				end
			elseif k == "v" then
				if id then
					local e = entry("npc", id)
					e.vendor = true
					spot(e, tonumber(t[3]), tonumber(t[4]), tonumber(t[5]))
					e.sells = e.sells or {}
					for item in (t[6] or ""):gmatch("%d+") do listAdd(e.sells, tonumber(item)) end
				end
			elseif k == "g" then
				local q, role, kind, ref = id, t[3], t[4], tonumber(t[5])
				if q and ref and (kind == "c" or kind == "o") then
					local e = entry("quest", q)
					local key = role == "e" and "finish" or "start"
					e[key] = e[key] or { c = {}, o = {} }
					listAdd(e[key][kind], ref)
				end
			elseif k == "q" then
				if id then entry("quest", id) end
			elseif k == "t" then
				if id and t[4] and t[4] ~= "" then
					local e = entry("quest", id)
					if not e.name then e.name = t[4] end
				end
			elseif k == "l" then
				local item, kind, src = id, t[3], tonumber(t[4])
				if item and src and src > 0 then
					local list = kind == "o" and "object" or "npc"
					if kind == "o" or kind == "c" then
						local e = entry(list, src)
						e.loot = e.loot or {}
						listAdd(e.loot, item)
					end
				end
			elseif k == "i" then
				if id and t[3] and t[3] ~= "" then
					local e = entry("item", id)
					if not e.name then
						e.name = t[3]
						e.quality = tonumber(t[4])
					end
				end
			end
			built.count = built.count + 1
		end
	end
	for item, e in pairs(built.item) do e.droppedBy, e.soldBy = {}, {} end
	for npc, e in pairs(built.npc) do
		for i = 1, #(e.loot or {}) do
			local it = built.item[e.loot[i]]
			if it then listAdd(it.droppedBy, npc) end
		end
		for i = 1, #(e.sells or {}) do
			local it = built.item[e.sells[i]]
			if it then listAdd(it.soldBy, npc) end
		end
	end
	for obj, e in pairs(built.object) do
		for i = 1, #(e.loot or {}) do
			local it = built.item[e.loot[i]]
			if it then it.objects = it.objects or {}; listAdd(it.objects, obj) end
		end
	end
end

function Col.Get()
	if not built then
		local ok, why = pcall(build)
		if not ok then Col.lastError = why; built = { npc = {}, object = {}, rare = {}, quest = {}, item = {}, count = 0 } end
	end
	return built
end

function Col.Reset()
	built = nil
end

function Col.Sorted(list)
	local ids = {}
	for id in pairs(list) do ids[#ids + 1] = id end
	table.sort(ids)
	return ids
end

function Col.Clusters(e, radius)
	local out = {}
	for map, pts in pairs(e.spots) do
		local groups = {}
		for i = 1, #pts, 2 do
			local x, y, hit = pts[i], pts[i + 1], nil
			for g = 1, #groups do
				local c = groups[g]
				if abs(c.x - x) < 4 and abs(c.y - y) < 4 then
					c.x = (c.x * c.n + x) / (c.n + 1)
					c.y = (c.y * c.n + y) / (c.n + 1)
					c.n = c.n + 1
					hit = true
					break
				end
			end
			if not hit then groups[#groups + 1] = { x = x, y = y, n = 1 } end
		end
		for g = 1, #groups do
			local c = groups[g]
			out[#out + 1] = { map = map, x = floor(c.x * 10 + 0.5) / 10, y = floor(c.y * 10 + 0.5) / 10, r = radius or 30 }
		end
	end
	table.sort(out, function(a, b)
		if a.map ~= b.map then return a.map < b.map end
		if a.x ~= b.x then return a.x < b.x end
		return a.y < b.y
	end)
	return out
end
