





































local ADDON, ns = (...), NolvusQuests
local Search = {}
ns.Search = Search

local L = ns.L
local type, ipairs, tostring, tonumber = type, ipairs, tostring, tonumber
local find, sub, gsub, lower, byte, match, gmatch = string.find, string.sub, string.gsub, string.lower, string.byte, string.match, string.gmatch
local min = math.min

local STATUS = { r = "retired", n = "nosource" }

local CODEX_PACK = "NolvusQuests_Data"

Search.KINDS = {
	{ key = "guide", label = L["Guides"] },
	{ key = "mount", label = L["Mounts"] },
	{ key = "pet", label = L["Pets"] },
	{ key = "item", label = L["Items"] },
	{ key = "recipe", label = L["Recipes"] },
	{ key = "tabard", label = L["Tabards"] },
	{ key = "quest", label = L["Quests"] },
	{ key = "npc", label = L["NPCs"] },
	{ key = "rare", label = L["Rares"] },
	{ key = "instance", label = L["Dungeons and raids"] },
	{ key = "zone", label = L["Zones"] },
	{ key = "treasure", label = L["Treasures"] },
}

local KIND_INDEX = {}
local function reindexKinds()
	for k in pairs(KIND_INDEX) do KIND_INDEX[k] = nil end
	for i, k in ipairs(Search.KINDS) do KIND_INDEX[k.key] = i end
end
reindexKinds()

local DEFAULT_LIMIT = 60
local DEFAULT_PER_KIND = 20






local FOLD = {}
do
	local runs = {
		{ 0x80, 0x85, "a" }, { 0x86, 0x86, "ae" }, { 0x87, 0x87, "c" }, { 0x88, 0x8B, "e" },
		{ 0x8C, 0x8F, "i" }, { 0x90, 0x90, "d" }, { 0x91, 0x91, "n" }, { 0x92, 0x96, "o" },
		{ 0x98, 0x98, "o" }, { 0x99, 0x9C, "u" }, { 0x9D, 0x9D, "y" }, { 0x9E, 0x9E, "th" },
		{ 0x9F, 0x9F, "ss" },
		{ 0xA0, 0xA5, "a" }, { 0xA6, 0xA6, "ae" }, { 0xA7, 0xA7, "c" }, { 0xA8, 0xAB, "e" },
		{ 0xAC, 0xAF, "i" }, { 0xB0, 0xB0, "d" }, { 0xB1, 0xB1, "n" }, { 0xB2, 0xB6, "o" },
		{ 0xB8, 0xB8, "o" }, { 0xB9, 0xBC, "u" }, { 0xBD, 0xBD, "y" }, { 0xBE, 0xBE, "th" },
		{ 0xBF, 0xBF, "y" },
	}
	for _, r in ipairs(runs) do
		for b = r[1], r[2] do FOLD["\195" .. string.char(b)] = r[3] end
	end

	FOLD["\197\146"], FOLD["\197\147"] = "oe", "oe"


	for b = 0x90, 0x9F do FOLD["\208" .. string.char(b)] = "\208" .. string.char(b + 0x20) end
	for b = 0xA0, 0xAF do FOLD["\208" .. string.char(b)] = "\209" .. string.char(b - 0x20) end
	FOLD["\208\129"], FOLD["\209\145"] = "\208\181", "\208\181"
end



local function fold(s)
	s = lower(s)
	if find(s, "[\128-\255]") then
		s = gsub(s, "[\195\197\208\209][\128-\191]", FOLD)
		s = gsub(s, "\226\128\153", "")
	end
	s = gsub(s, "'", "")
	s = gsub(s, "[%p%c]", " ")
	s = gsub(s, "%s+", " ")
	if byte(s, 1) ~= 32 then s = " " .. s end
	if byte(s, -1) == 32 then s = sub(s, 1, -2) end
	return s
end
Search.Fold = fold





local EXACT, PREFIX, WORD, SUBSTRING, WORDS = 4, 3, 2, 1, 0



local function tier(f, q, body, short, words)
	if f == q then return EXACT end
	local pos = find(f, body, 2, true)
	if pos == 2 then return PREFIX end
	if short then
		if find(f, q, 1, true) then return WORD end
		return nil
	end
	if pos then
		if find(f, q, 1, true) then return WORD end
		return SUBSTRING
	end
	if words then
		for i = 1, #words do
			if not find(f, words[i], 2, true) then return nil end
		end
		return WORDS
	end
	return nil
end






local function score(t, kind, len, standing)
	return (standing or 1) * 10000000 + t * 1000000 - (KIND_INDEX[kind] or 99) * 10000 - min(len, 9999)
end





local guideIndex, guideCount, guideSource

local curated = {}


local function codexOn()
	return ns.Get("lookup.enabled") ~= false
end





local function codexBlob(kind)
	if not codexOn() then return nil end
	local C = ns.Codex
	if not (C and C.IsLoaded and C.IsLoaded() and C.Index) then return nil end
	return C.Index(kind)
end



local NAMES_KIND = { item = "item", mount = "item", pet = "item", recipe = "item", tabard = "item",
	npc = "npc", rare = "npc", quest = "quest", treasure = "object", zone = "zone" }
local localIndex = {}

local function localised()
	local N = ns.Names
	return N and N.Localised() or false
end



local function localName(kind, id, cursor)
	if kind == "instance" then
		local C = ns.Codex
		local inst = C and C.Instance and C.Instance(id)
		return inst and type(inst.map) == "number" and ns.Names.Instance(inst.map) or nil
	end
	local nk = NAMES_KIND[kind]
	if not nk or type(id) ~= "number" then return nil end
	if nk == "zone" then return ns.Compat.GetMapName(id) end
	return ns.Names.Cached(nk, id, cursor)
end

local function translatedBlob(kind, blob)
	if not (NAMES_KIND[kind] and localised()) then return nil end
	local cached = localIndex[kind]
	if cached and cached.base == blob then return cached.extra end


	local lines, cursor = {}, { dense = kind == "item" or kind == "npc" or kind == "quest" }
	for folded, id, quality, st in gmatch(blob, "\2([^\1]*)\1([^,]*),(%d*),(%a?),%d+\n") do
		local name = localName(kind, tonumber(id), cursor)
		if name then
			local f = sub(fold(name), 2)
			if f ~= folded and f ~= "" then
				lines[#lines + 1] = "\2" .. f .. "\1" .. id .. "," .. quality .. "," .. st .. "," .. #name .. "\n"
			end
		end
	end
	local extra = lines[1] and table.concat(lines) or nil

	if ns.Names.Ready() then localIndex[kind] = { base = blob, extra = extra } end
	return extra
end




local function guideList()
	local G = ns.Guides
	local list = G and G.List and G.List() or {}
	local source = G and G.SuggestSource and G.SuggestSource() or "guides"
	if guideIndex and guideCount == #list and guideSource == source then return guideIndex end
	guideCount, guideSource = #list, source
	guideIndex = {}
	curated = {}
	local player = ns.Compat.GetPlayerInfo()
	for _, h in ipairs(list) do
		local id = h.id
		local fits = G.GuideMatches(h, player) or G.OtherStart(h, player)
		if fits and type(id) == "string" and sub(id, 1, 7) ~= "lookup/" and type(h.collects) == "table"
			and (h.pack == source or h.pack == "guides") then
			for i = 1, #h.collects do curated[h.collects[i]] = true end
		end
		if fits and type(id) == "string" and sub(id, 1, 7) ~= "lookup/" and type(h.title) == "string" then
			local keys = {}
			if type(h.keywords) == "table" then
				for i = 1, #h.keywords do
					if type(h.keywords[i]) == "string" then keys[#keys + 1] = fold(h.keywords[i]) end
				end
			end
			local where = {}

			local zone = type(h.zone) == "number" and ns.Compat.MapName(h.zone) or h.zoneName
			if type(h.zoneName) == "string" then where[#where + 1] = fold(h.zoneName) end
			if type(zone) == "string" and zone ~= h.zoneName then where[#where + 1] = fold(zone) end
			if type(h.category) == "string" then where[#where + 1] = fold(h.category) end


			local cat = type(h.category) == "string" and h.category ~= "" and h.category or "Leveling"
			local sublabel = (cat == "Leveling" or h.faction) and zone or L[cat]
			local lo, hi = G.Levels(h)
			if lo and hi then
				sublabel = (sublabel and (sublabel .. " \194\183 ") or "") .. lo .. "-" .. hi
			end
			guideIndex[#guideIndex + 1] = {
				id = id, title = h.title, folded = fold(h.title), keys = keys, where = where, subtitle = sublabel,
			}
		end
	end
	return guideIndex
end

if ns.On then

	ns.On("GUIDES_REGISTERED", function() guideIndex = nil end)
	ns.On("PACKS_CHANGED", function() guideIndex = nil end)
end






local function keep(top, cap, s, i)
	local n = top.n
	if n >= cap and s <= top.s[n] then return end
	local scores, idx = top.s, top.i
	local pos = n < cap and n + 1 or n
	while pos > 1 and scores[pos - 1] < s do
		scores[pos], idx[pos] = scores[pos - 1], idx[pos - 1]
		pos = pos - 1
	end
	scores[pos], idx[pos] = s, i
	if n < cap then top.n = n + 1 end
end

local META = "^([^,]*),(%d*),(%a?),(%d+)"




local BUDGET = 200



local function matchTier(t, at, e, blob, blen, words)
	if t == PREFIX then return e == at + 1 + blen and EXACT or PREFIX end
	if t ~= WORDS then return t end
	local s = at
	while byte(blob, s) ~= 2 do s = s - 1 end
	local f = sub(blob, s + 1, e - 1)
	for i = 1, #words do
		if not find(f, words[i], 1, true) then return nil end
	end
	return WORDS
end






local function scanBlob(base, extra, kind, body, short, words, cap, top)
	local seen, ids, n, reads = {}, {}, 0, 0
	local blen = #body
	local function hit(blob, e, key, t)
		seen[key] = true
		local id, _, st, len = match(blob, META, e + 1)


		if ids[id] then return end
		ids[id] = true
		n = n + 1
		local standing = st ~= "" and 0 or curated[tonumber(id)] and 2 or 1
		keep(top, cap, score(t, kind, tonumber(len) or 0, standing), key)
	end

	local function each(q, tier)
		for part = 1, extra and 2 or 1 do
			local blob, offset = base, 0
			if part == 2 then blob, offset = extra, #base end
			local at = find(blob, q, 1, true)
			while at do
				local e = find(blob, "\1", at, true)
				if not e then break end

				local s2 = find(blob, "\2", at + 1, true)
				if s2 and s2 < e then
					at = find(blob, q, s2, true)
				else
					local key = e + offset
					if not seen[key] then
						if reads >= BUDGET then return true end
						reads = reads + 1
						local t = matchTier(tier, at, e, blob, blen, words)
						if t then hit(blob, e, key, t) end
					end
					at = find(blob, q, e, true)
				end
			end
		end
		return false
	end
	if each("\2" .. body, PREFIX) then return n, true end
	if short then return n, false end
	if each(" " .. body, WORD) then return n, true end
	if each(body, SUBSTRING) then return n, true end
	if words then
		local longest = words[1]
		for i = 2, #words do if #words[i] > #longest then longest = words[i] end end
		if each(longest, WORDS) then return n, true end
	end
	return n, false
end

local function wants(kinds, kind)
	return kinds == nil or kinds[kind]
end

local function guideTier(g, q, body, short, words)
	local best = tier(g.folded, q, body, short, words)
	if best == EXACT then return best end
	for i = 1, #g.keys do
		local t = tier(g.keys[i], q, body, short, words)

		if t then t = t - 1 end
		if t and (not best or t > best) then best = t end
	end
	if not best then
		for i = 1, #g.where do
			local t = tier(g.where[i], q, body, short, words)
			if t and t >= WORD then return SUBSTRING end
		end
	end
	return best
end

function Search.Query(text, opts)
	opts = opts or {}
	local results, counts, more = {}, {}, {}
	if type(text) ~= "string" then return results, counts, more end
	local q = fold(text)
	if q == "" or q == " " then return results, counts, more end
	local body = sub(q, 2)
	local short = #body < 2
	local words
	if find(body, " ", 1, true) then
		words = {}
		for w in body:gmatch("%S+") do words[#words + 1] = w end
	end
	local kinds = opts.kinds
	local limit = opts.limit or DEFAULT_LIMIT
	local offset = opts.offset or 0
	local several = 0
	for _, k in ipairs(Search.KINDS) do
		if wants(kinds, k.key) then several = several + 1 end
	end
	local cap = opts.perKind or (several > 1 and min(DEFAULT_PER_KIND, limit) or limit)
	local keepN = cap + offset



	local list = guideList()
	if wants(kinds, "guide") then
		local top, n = { n = 0, s = {}, i = {} }, 0
		for i = 1, #list do
			local g = list[i]
			local t = guideTier(g, q, body, short, words)
			if t then
				n = n + 1
				keep(top, keepN, score(t, "guide", #g.title), i)
			end
		end
		if n > 0 then counts.guide = n end
		for j = offset + 1, top.n do
			local g = list[top.i[j]]
			results[#results + 1] = { kind = "guide", id = g.id, title = g.title, subtitle = g.subtitle, score = top.s[j] }
		end
	end


	local wantCodex = false
	for _, k in ipairs(Search.KINDS) do
		if k.key ~= "guide" and wants(kinds, k.key) and codexOn() then wantCodex = true end
	end
	local C = ns.Codex
	if wantCodex and C and C.IsLoaded and not C.IsLoaded() and C.Load then C.Load() end
	for _, k in ipairs(Search.KINDS) do
		local kind = k.key
		local blob = kind ~= "guide" and wants(kinds, kind) and codexBlob(kind)
		if blob then
			local extra = translatedBlob(kind, blob)
			local top = { n = 0, s = {}, i = {} }
			local n, capped = scanBlob(blob, extra, kind, body, short, words, keepN, top)
			if n > 0 then counts[kind] = n end
			if capped then more[kind] = true end
			for j = offset + 1, top.n do
				local source, at = blob, top.i[j]
				if at > #blob then source, at = extra, at - #blob end
				local rawId, quality, st = match(source, META, at + 1)
				local id = kind == "instance" and rawId or tonumber(rawId)
				results[#results + 1] = {
					kind = kind, id = id, title = (localised() and localName(kind, id)) or C.Name(kind, id) or rawId, quality = tonumber(quality), score = top.s[j],
					status = STATUS[st], curated = curated[id] or nil,
				}
			end
		end
	end

	table.sort(results, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		if a.title ~= b.title then return a.title < b.title end
		return tostring(a.id) < tostring(b.id)
	end)
	for i = #results, limit + 1, -1 do results[i] = nil end
	if opts.subtitles ~= false then
		for _, r in ipairs(results) do Search.Subtitle(r) end
	end
	return results, counts, more
end



function Search.LocalName(kind, id)
	return localised() and localName(kind, id) or nil
end



function Search.Subtitle(r)
	if r.subtitle == nil and r.kind ~= "guide" then
		local subtitle = ns.Lookup and ns.Lookup.Subtitle
		r.subtitle = subtitle and subtitle(r.kind, r.id) or false
	end
	return r.subtitle or nil
end

function Search.Status()
	local C = ns.Codex
	if not (C and C.IsLoaded) then return false, "missing" end
	if not codexOn() then return false, "off" end
	if C.IsLoaded() then return true, nil end
	if C.IsLoading and C.IsLoading() then return false, "loading" end
	local info = ns.Data and ns.Data.Info and ns.Data.Info(CODEX_PACK)
	return false, (info and info.reason) or "notloaded"
end
