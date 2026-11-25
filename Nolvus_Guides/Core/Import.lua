local ADDON, ns = ...
local L = ns.L
local Guides = ns.Guides

local type, pairs, ipairs, tostring, tonumber, pcall, error = type, pairs, ipairs, tostring, tonumber, pcall, error
local byte, sub, find, char, format, lower, gsub = string.byte, string.sub, string.find, string.char, string.format, string.lower, string.gsub
local concat, floor, huge = table.concat, math.floor, math.huge

local Import = {}
ns.Import = Import

local PACK = "imported"
local LIMITS = {
	length = 50000, steps = 60, payload = 262144, text = 4096, names = 128, goals = 100, candidates = 128,
	spots = 1024, when = 16, skipto = 16, reagents = 32, fromNpcs = 32, pre = 64, tokens = 1024, nextWhen = 16,
}
Import.LIMITS = LIMITS

ns.RegisterPack({ id = PACK, imported = true, title = L["Imported"] })

local MAX_DEPTH = 12
local ESCAPES = { [34] = '"', [92] = "\\", [47] = "/", [98] = "\b", [102] = "\f", [110] = "\n", [114] = "\r", [116] = "\t" }

local function utf8(cp)
	if cp < 0x80 then return char(cp) end
	if cp < 0x800 then return char(0xC0 + floor(cp / 64), 0x80 + cp % 64) end
	if cp < 0x10000 then return char(0xE0 + floor(cp / 4096), 0x80 + floor(cp / 64) % 64, 0x80 + cp % 64) end
	return char(0xF0 + floor(cp / 262144), 0x80 + floor(cp / 4096) % 64, 0x80 + floor(cp / 64) % 64, 0x80 + cp % 64)
end

local function parseJSON(s, tick)
	local pos, depth, ops = 1, 0, 0
	local function fail(why) error({ json = why }, 0) end
	local function skip()
		if tick then ops = ops + 1; if ops % 64 == 0 then tick() end end
		pos = find(s, "[^ \t\r\n]", pos) or (#s + 1)
	end
	local function str()
		local i, parts, n = pos + 1, {}, 0
		while true do
			local j = find(s, '["\\%z\1-\31]', i)
			if not j then fail("unterminated string") end
			if j > i then
				n = n + 1
				parts[n] = sub(s, i, j - 1)
			end
			local c = byte(s, j)
			if c == 34 then
				pos = j + 1
				return concat(parts)
			end
			if c ~= 92 then fail("control character in a string") end
			local e = byte(s, j + 1)
			if e == 117 then
				local h = sub(s, j + 2, j + 5)
				if not find(h, "^%x%x%x%x$") then fail("bad escape") end
				local cp, after = tonumber(h, 16), j + 6
				if cp < 0x20 and cp ~= 0x09 and cp ~= 0x0A then fail("control character in a string") end
				if cp >= 0xD800 and cp <= 0xDBFF then
					local low = sub(s, j + 6, j + 11)
					if not find(low, "^\\u[dD][c-fC-F]%x%x$") then fail("bad surrogate") end
					cp = 0x10000 + (cp - 0xD800) * 1024 + (tonumber(sub(low, 3), 16) - 0xDC00)
					after = j + 12
				elseif cp >= 0xDC00 and cp <= 0xDFFF then
					fail("bad surrogate")
				end
				n = n + 1
				parts[n] = utf8(cp)
				i = after
			else
				local m = e and ESCAPES[e]
				if not m then fail("bad escape") end
				n = n + 1
				parts[n] = m
				i = j + 2
			end
		end
	end
	local value
	local function open()
		depth = depth + 1
		if depth > MAX_DEPTH then fail("nested too deep") end
		pos = pos + 1
		skip()
	end
	local function after(close)
		skip()
		local d = byte(s, pos)
		pos = pos + 1
		if d == close then
			depth = depth - 1
			return true
		end
		if d ~= 44 then fail("expected , or the end") end
		return false
	end
	function value()
		skip()
		local c = byte(s, pos)
		if c == 123 then
			open()
			local t = {}
			if byte(s, pos) == 125 then
				pos = pos + 1
				depth = depth - 1
				return t
			end
			repeat
				skip()
				if byte(s, pos) ~= 34 then fail("expected a key") end
				local k = str()
				if t[k] ~= nil then fail("a key twice") end
				skip()
				if byte(s, pos) ~= 58 then fail("expected :") end
				pos = pos + 1
				t[k] = value()
			until after(125)
			return t
		elseif c == 91 then
			open()
			local t, n = {}, 0
			if byte(s, pos) == 93 then
				pos = pos + 1
				depth = depth - 1
				return t
			end
			repeat
				n = n + 1
				t[n] = value()
			until after(93)
			return t
		elseif c == 34 then
			return str()
		elseif sub(s, pos, pos + 3) == "true" then
			pos = pos + 4
			return true
		elseif sub(s, pos, pos + 4) == "false" then
			pos = pos + 5
			return false
		end
		local a, b = find(s, "^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
		local v = a and tonumber(sub(s, a, b))
		if not v or v ~= v or v == huge or v == -huge then fail("unexpected text") end
		pos = b + 1
		return v
	end
	if tick then
		local r = value()
		skip()
		if pos <= #s then fail("text after the end") end
		return r
	end
	local ok, v = pcall(function()
		local r = value()
		skip()
		if pos <= #s then fail("text after the end") end
		return r
	end)
	if ok then return v end
	return nil, type(v) == "table" and v.json or tostring(v)
end
Import.ParseJSON = parseJSON

local S, N, B, NS, NL, BS, SM = "s", "n", "b", "ns", "nl", "bs", "sm"
local function list(of) return { list = of } end
local function rec(fields) return { rec = fields } end
local LS, LN = list(S), list(N)

local ONLY = rec({ classes = LS, races = LS, factions = LS })
local REWARD_ITEM = rec({ item = N, itemName = S, quality = N })
local GOAL = rec({
	t = S, class = B, spell = N, spellName = S, faction = N, factionName = S, standing = N, achievement = N, achievementName = S, criteria = N,
	quest = N, title = S, target = S, npc = N, npcName = S, object = N, objName = S, item = N, itemName = S, count = N, oi = N, skill = S, skillLine = N,
	rank = NS, rankMax = N, level = N, frac = N, money = N, untilSkill = N,
	reagents = list(rec({ item = N, itemName = S, count = N })),
	location = S, minLevel = N, qlvl = NS, pre = LN, preAll = LN, closedBy = LN, preTitles = { idmap = S }, text = S, node = N, area = N,
	map = N, x = N, y = N, z = N, f = S, r = N,
	spots = list(rec({ x = N, y = N, z = N, r = N, n = N, alt = B, lvl = N })),
	spread = B, lvl = N, optional = B, only = ONLY, profLine = N, profName = S, profRank = N, note = S,
	from = S, fromKind = S, fromRank = N, fromFaction = S, fromAlso = S, fromId = N, fromAlsoId = N,
	fromNpcs = list(rec({ npc = N, npcName = S })),
	candidates = list(rec({ npc = N, npcName = S, map = N, x = N, y = N, z = N, f = S, faction = S, races = LS, classes = LS,
		lvl = rec({ min = N, max = N }), rate = N, spawns = N })),
	rewards = rec({ choices = list(REWARD_ITEM), items = list(REWARD_ITEM), xp = N, money = N }),
	group = rec({ kind = S, rank = N, name = S, size = N, map = N }),
	direct = B, escort = B, gossip = N, seconds = N,
	objs = list(rec({ text = S, count = N })), startItem = N, startItemName = S,
})
local WHEN = rec({ k = S, neg = B, op = S, n = N, frac = N, q = NL, item = N, spell = N, name = S, label = S, area = N, map = N, skillLine = N, minLevel = N, pre = LN, preAll = LN, closedBy = LN })
local IMAGE = rec({ file = S, w = N, h = N })
local STEP = rec({ title = S, note = S, image = IMAGE, label = S, only = ONLY, when = list(WHEN), along = BS, skipto = list(rec({ to = S, when = WHEN })), goals = list(GOAL) })
local GUIDE = rec({
	id = S, title = S, faction = S, races = LS, classes = LS, minLevel = N, maxLevel = N, category = S, folder = S, keywords = LS,
	collects = LN, reward = list(rec({ item = N, itemName = S, quality = N, choice = B, spell = N, spellName = S, text = S })),
	why = S, zone = N, zoneName = S, next = S, nextChoices = LS, nextWhen = { map = list(WHEN) }, pitch = S, pros = LS, cons = LS, author = S, version = N, group = B,
	names = { map = SM }, written = { map = SM }, steps = list(STEP),
})
local PAYLOAD = rec({ format = N, license = S, guide = GUIDE, frames = { idmap = rec({ c = N, left = N, right = N, top = N, bottom = N }) } })

local function keysOf(spec)
	local out = {}
	for k in pairs(spec.rec) do out[#out + 1] = k end
	table.sort(out)
	return out
end
Import.KEYS = {
	guide = keysOf(GUIDE), step = keysOf(STEP), goal = keysOf(GOAL), only = keysOf(ONLY),
	reagents = keysOf(GOAL.rec.reagents.list), candidates = keysOf(GOAL.rec.candidates.list), spots = keysOf(GOAL.rec.spots.list),
	fromNpcs = keysOf(GOAL.rec.fromNpcs.list),
	items = keysOf(REWARD_ITEM), reward = keysOf(GUIDE.rec.reward.list), when = keysOf(WHEN), image = keysOf(IMAGE),
}

local function finite(v) return type(v) == "number" and v == v and v ~= huge and v ~= -huge end

local function build(v, spec, where)
	if type(v) == "string" and #v > LIMITS.text and (spec == S or spec == NS or spec == BS) then error({ field = where, long = true }, 0) end
	if type(v) == "string" and #v > LIMITS.names and spec == SM then error({ field = where, long = true }, 0) end
	if spec == S or spec == SM then
		if type(v) == "string" then return v end
	elseif spec == N then
		if finite(v) then return v end
	elseif spec == B then
		if type(v) == "boolean" then return v end
	elseif spec == NS then
		if type(v) == "string" or finite(v) then return v end
	elseif spec == BS then
		if type(v) == "string" or type(v) == "boolean" then return v end
	elseif spec == NL then
		if finite(v) then return v end
		if type(v) == "table" then return build(v, LN, where) end
	elseif type(v) == "table" then
		local out = {}
		if spec.list then
			local n = #v
			for k in pairs(v) do
				if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then error({ field = where }, 0) end
			end
			for i = 1, n do out[i] = build(v[i], spec.list, where .. "[" .. i .. "]") end
			return out
		elseif spec.rec then
			for k, x in pairs(v) do
				local inner = type(k) == "string" and spec.rec[k]
				local at = where == "" and tostring(k) or (where .. "." .. tostring(k))
				if not inner then error({ field = at }, 0) end
				out[k] = build(x, inner, at)
			end
			return out
		elseif spec.map then
			for k, x in pairs(v) do
				if type(k) ~= "string" or k == "" then error({ field = where }, 0) end
				if #k > LIMITS.text then error({ field = where, long = true }, 0) end
				out[k] = build(x, spec.map, where .. "." .. k)
			end
			return out
		elseif spec.idmap then
			for k, x in pairs(v) do
				local id = type(k) == "number" and k or (type(k) == "string" and find(k, "^%d+$") and tonumber(k))
				if not (id and id % 1 == 0) then error({ field = where }, 0) end
				out[id] = build(x, spec.idmap, where .. "." .. tostring(k))
			end
			return out
		end
	end
	error({ field = where }, 0)
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end

---------------------------------------------------------------------------
-- The store
---------------------------------------------------------------------------

local function store(make)
	local db = ns.DB()
	local t = db.imports
	if type(t) ~= "table" then
		if not make then return nil end
		t = {}
		db.imports = t
	end
	return t
end

local function stored(id)
	local t = store(false)
	return t and type(t[id]) == "table" and t[id] or nil
end

---------------------------------------------------------------------------
-- Reading a string
---------------------------------------------------------------------------

local escape = ns.EscapeText

local function damaged() return L["This import string is damaged or incomplete. Copy the whole string again."] end

local function adler32(s)
	local a, b = 1, 0
	for i = 1, #s, 4096 do
		local bytes = { byte(s, i, i + 4095) }
		for j = 1, #bytes do
			a = a + bytes[j]
			b = b + a
		end
		a, b = a % 65521, b % 65521
	end
	return format("%04x%04x", b, a)
end
Import.Adler32 = adler32

local QUEST_LISTS = { "pre", "preAll", "closedBy", "preTitles" }
local function crowded(g)
	local function over(t, cap, where)
		if type(t) ~= "table" then return nil end
		local n = 0
		for _ in pairs(t) do n = n + 1 end
		if n > cap then return where, n, cap end
	end
	local function quests(t, where)
		for _, k in ipairs(QUEST_LISTS) do
			local at, n, cap = over(t[k], LIMITS.pre, where .. "." .. k)
			if at then return at, n, cap end
		end
		return over(t.q, LIMITS.pre, where .. ".q")
	end
	local function whens(list, where)
		local at, n, cap = over(list, LIMITS.when, where)
		if at then return at, n, cap end
		for i, w in ipairs(list or {}) do
			at, n, cap = quests(w, where .. "[" .. i .. "]")
			if at then return at, n, cap end
		end
	end
	local at, n, cap = over(g.names, LIMITS.tokens, "guide.names")
	if not at then at, n, cap = over(g.written, LIMITS.tokens, "guide.written") end
	if not at then at, n, cap = over(g.nextChoices, LIMITS.nextWhen, "guide.nextChoices") end
	if not at then at, n, cap = over(g.nextWhen, LIMITS.nextWhen, "guide.nextWhen") end
	if at then return at, n, cap end
	for k, list in pairs(g.nextWhen or {}) do
		at, n, cap = whens(list, "guide.nextWhen." .. tostring(k))
		if at then return at, n, cap end
	end
	for i, step in ipairs(g.steps or {}) do
		local s = "guide.steps[" .. i .. "]"
		at, n, cap = whens(step.when, s .. ".when")
		if not at then at, n, cap = over(step.skipto, LIMITS.skipto, s .. ".skipto") end
		if at then return at, n, cap end
		for j, jump in ipairs(step.skipto or {}) do
			if type(jump.when) == "table" then
				at, n, cap = quests(jump.when, s .. ".skipto[" .. j .. "].when")
				if at then return at, n, cap end
			end
		end
		for j, goal in ipairs(step.goals or {}) do
			local at2 = s .. ".goals[" .. j .. "]"
			at, n, cap = over(goal.spots, LIMITS.spots, at2 .. ".spots")
			if not at then at, n, cap = over(goal.reagents, LIMITS.reagents, at2 .. ".reagents") end
			if not at then at, n, cap = over(goal.fromNpcs, LIMITS.fromNpcs, at2 .. ".fromNpcs") end
			if not at then at, n, cap = quests(goal, at2) end
			if at then return at, n, cap end
		end
	end
	return nil
end

local function placed(c)
	if c.x == nil and c.y == nil then return true end
	return type(c.x) == "number" and type(c.y) == "number" and c.x >= 0 and c.x <= 100 and c.y >= 0 and c.y <= 100
end

local function check(entry)
	local g = entry.guide
	if not Guides.FORMATS[entry.format] then return L["This import string needs a newer Nolvus Guides."] end
	if type(entry.license) ~= "string" or entry.license == "" or type(g) ~= "table" then return L["This import string holds no guide."] end
	local id = g.id
	if type(id) ~= "string" or not Guides.OwnsId(PACK, id) then
		return (L["Its guide id %s must start with its author's own id, as in yendi/cozy-sleeping-bag."]):format(escape(tostring(id)))
	end
	if not id:match("^[a-z0-9][a-z0-9%-]*/[a-z0-9][a-z0-9%-]*$") then
		return (L["Its guide id %s must start with its author's own id, as in yendi/cozy-sleeping-bag."]):format(escape(id))
	end
	local prefix = id:match("^([^/]+)/")
	local holder = Guides.Pack(prefix)
	if holder and not holder.imported then
		return (L["Guides under %s/ come from the community addon %s, which is installed."]):format(prefix, holder.title or escape(tostring(holder.id)))
	end
	if type(g.steps) == "table" and #g.steps > LIMITS.steps then
		return (L["Its guide has %d steps; an import string holds %d at most. A bigger guide comes as a community addon."]):format(#g.steps, LIMITS.steps)
	end
	local where, count, cap = crowded(g)
	if where then
		return (L["Its guide has %d entries in %s; an import string holds %d there at most."]):format(count, escape(where), cap)
	end
	local ahead = { g.next }
	for _, t in ipairs(g.nextChoices or {}) do ahead[#ahead + 1] = t end
	for _, t in ipairs(ahead) do
		if not (Guides.OwnsId("guides", t) or t == id or stored(t)) then
			return (L["It leads on to %s, which is neither one of Nolvus Guides' guides nor an imported one: import that guide first."]):format(escape(t))
		end
	end
	for i, step in ipairs(g.steps or {}) do
		if #(step.goals or {}) > LIMITS.goals then
			return (L["Its guide has %d goals in step %d; an import string holds %d per step at most."]):format(#step.goals, i, LIMITS.goals)
		end
		local directSeen = {}
		for _, goal in ipairs(step.goals or {}) do
			if goal.candidates and #goal.candidates > LIMITS.candidates then
				return (L["Its guide has %d candidates in a goal; an import string holds %d per goal at most."]):format(#goal.candidates, LIMITS.candidates)
			end
			if goal.t == "turnin" and goal.direct and goal.quest then
				if directSeen[goal.quest] then
					return (L["Its guide has more than one direct turn-in for quest %d in step %d."]):format(goal.quest, i)
				end
				directSeen[goal.quest] = true
			end
			for _, c in ipairs(goal.candidates or {}) do
				if not placed(c) then
					return (L["Its guide has a candidate coordinate outside 0-100."]):format()
				end
			end
			for _, sp in ipairs(goal.spots or {}) do
				if not placed(sp) then
					return (L["Its guide has a spot coordinate outside 0-100."]):format()
				end
			end
		end
	end
	for _, frame in pairs(entry.frames or {}) do
		if type(frame) == "table" then
			local l, r, t, b, c = frame.left, frame.right, frame.top, frame.bottom, frame.c
			if type(l) ~= "number" or type(r) ~= "number" or type(t) ~= "number" or type(b) ~= "number" or type(c) ~= "number" then
				return L["Its guide has a map frame with missing fields."]
			end
			if l == r or t == b then return L["Its guide has a degenerate map frame (zero extent)."] end
			if math.abs(l) >= 1e6 or math.abs(r) >= 1e6 or math.abs(t) >= 1e6 or math.abs(b) >= 1e6 then
				return L["Its guide has a map frame with out-of-range coordinates."]
			end
		end
	end
	local err = Guides.Validate(g)
	if err then return (L["Guide %s was refused: %s."]):format(escape(id), escape(err)) end
	return nil
end

local function fromTree(tree)
	if type(tree) ~= "table" then return nil, L["This import string holds no guide."] end
	if finite(tree.format) and not Guides.FORMATS[tree.format] then return nil, L["This import string needs a newer Nolvus Guides."] end
	local ok, entry = pcall(build, tree, PAYLOAD, "")
	if not ok then
		if type(entry) == "table" and entry.long then
			return nil, (L["This import string holds a text longer than Nolvus Guides reads (%s): %d characters at most."]):format(escape(entry.field), LIMITS.text)
		end
		if type(entry) == "table" and entry.field then
			return nil, (L["This import string holds a field Nolvus Guides does not read (%s). It may need a newer Nolvus Guides."]):format(escape(entry.field))
		end
		return nil, damaged()
	end
	local reason = check(entry)
	if reason then return nil, reason end
	return entry
end

function Import.Decode(text)
	if type(text) ~= "string" then return nil, L["Paste an import string."] end
	local s = gsub(text, "%s+", "")
	if s == "" then return nil, L["Paste an import string."] end
	if #s > LIMITS.length then return nil, (L["This import string is too long: Nolvus Guides reads up to %d characters."]):format(LIMITS.length) end
	local version = s:match("^!PS(%d+)!")
	if not version then return nil, L["This is not a Nolvus Guides import string."] end
	if version ~= "1" then return nil, L["This import string needs a newer Nolvus Guides."] end
	local sum, body = s:match("^!PS1!(%x%x%x%x%x%x%x%x)!([A-Za-z0-9+/]+=?=?)$")
	if not sum or #body % 4 ~= 0 then return nil, damaged() end
	local enc = C_EncodingUtil
	if not (type(enc) == "table" and type(enc.DecodeBase64) == "function" and type(enc.DecompressString) == "function") then
		return nil, L["This game client cannot read import strings."]
	end
	local ok, packed = pcall(enc.DecodeBase64, body)
	if not ok or type(packed) ~= "string" then return nil, damaged() end
	local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
	local raw
	ok, raw = pcall(enc.DecompressString, packed, method)
	if not ok or type(raw) ~= "string" then return nil, damaged() end
	if #raw > LIMITS.payload then return nil, (L["This import string holds too much: Nolvus Guides reads up to %d KB of guide data."]):format(LIMITS.payload / 1024) end
	if adler32(raw) ~= lower(sum) then return nil, damaged() end
	local tree = parseJSON(raw)
	if tree == nil then return nil, damaged() end
	return fromTree(tree)
end

local function shown(g)
	local c = copy(g)
	if ns.GuideTexts and ns.GuideTexts.Prepare then ns.GuideTexts.Prepare(c, true) end
	return c
end

local function versionOf(g) return type(g) == "table" and tonumber(g.version) or 0 end

function Import.Preview(text)
	local entry, reason = Import.Decode(text)
	if not entry then return nil, reason end
	local g = entry.guide
	local have = stored(g.id)
	local state = "new"
	local authorChanged, licenseChanged = false, false
	if have then
		local v, h = versionOf(g), versionOf(have.guide)
		state = v > h and "update" or v == h and "same" or "older"
		if state == "update" then
			authorChanged = g.author ~= (type(have.guide) == "table" and have.guide.author)
			licenseChanged = entry.license ~= (type(have) == "table" and have.license)
		end
	end
	local c = shown(g)
	return {
		entry = entry, id = g.id, title = escape(c.title or g.id), author = g.author and escape(g.author) or nil,
		version = g.version, steps = #g.steps, minLevel = g.minLevel, maxLevel = g.maxLevel, faction = g.faction,
		license = escape(entry.license), state = state, have = have and versionOf(have.guide) or nil,
		authorChanged = authorChanged or nil, licenseChanged = licenseChanged or nil,
	}
end

---------------------------------------------------------------------------
-- Registering, saving, deleting
---------------------------------------------------------------------------

local problems = {}

local function newFrames(entry)
	if type(entry.frames) ~= "table" then return nil end
	local used = {}
	for _, step in ipairs(entry.guide.steps or {}) do
		for _, goal in ipairs(step.goals or {}) do
			if goal.map then used[goal.map] = true end
			for _, c in ipairs(goal.candidates or {}) do
				if c.map then used[c.map] = true end
			end
		end
	end
	local era = ns.MapFrames and ns.MapFrames.era or {}
	local out, any = {}, false
	for map, frame in pairs(entry.frames) do
		if used[map] and era[map] == nil then
			out[map] = copy(frame)
			any = true
		end
	end
	return any and out or nil
end
Import.NewFrames = newFrames

local function register(entry)
	local frames = newFrames(entry)
	if frames then ns.RegisterMapFrames({ era = frames }, PACK) end
	local def = copy(entry.guide)
	def.pack = PACK
	def.license = entry.license
	return ns.RegisterGuide(def)
end

function Import.Save(entry)
	if type(entry) ~= "table" or type(entry.guide) ~= "table" then return false, L["This import string holds no guide."] end
	local checked, reason = fromTree(entry)
	if not checked then return false, reason end
	local id = checked.guide.id
	local ok, err = register(checked)
	if not ok then return false, (L["Guide %s was refused: %s."]):format(escape(id), escape(tostring(err))) end
	store(true)[id] = copy(checked)
	problems[id] = nil
	ns.Fire("PACKS_CHANGED", PACK)
	return true
end

function Import.Delete(id)
	local t = store(false)
	if not (t and t[id]) then return false end
	t[id] = nil
	problems[id] = nil
	Guides.DropImported(id)
	ns.Fire("PACKS_CHANGED", PACK)
	return true
end

function Import.List()
	local out = {}
	for id, e in pairs(store(false) or {}) do
		if type(id) == "string" and type(e) == "table" and type(e.guide) == "table" then
			local g = Guides.Get(id)
			local title
			if g and g.pack == PACK then
				title = g.title
			else
				title = type(e.guide.title) == "string" and escape(e.guide.title) or escape(id)
			end
			out[#out + 1] = {
				id = id, title = title, author = type(e.guide.author) == "string" and escape(e.guide.author) or nil,
				version = tonumber(e.guide.version), license = type(e.license) == "string" and escape(e.license) or nil,
				steps = type(e.guide.steps) == "table" and #e.guide.steps or 0, problem = problems[id],
			}
		end
	end
	table.sort(out, function(a, b)
		local ta, tb = lower(a.title), lower(b.title)
		if ta ~= tb then return ta < tb end
		return a.id < b.id
	end)
	return out
end

function Import.Load()
	if Import.LoadLocked then Import.LoadLocked() end
	local t = store(false)
	if not t then return end
	local ids = {}
	for id in pairs(t) do
		if type(id) == "string" then ids[#ids + 1] = id end
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local entry, reason = fromTree(t[id])
		if entry and entry.guide.id ~= id then entry, reason = nil, L["This import string holds no guide."] end
		if entry then
			local ok, err = register(entry)
			if not ok then reason = (L["Guide %s was refused: %s."]):format(escape(id), escape(tostring(err))) end
		end
		problems[id] = reason
		if reason then ns.Debug(("import %s: %s"):format(id, reason)) end
	end
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64I = {}
for i = 1, 64 do B64I[sub(B64, i, i)] = i - 1 end

local function decodeBase64(s)
	s = gsub(s, "%s+", "")
	if s == "" or #s % 4 ~= 0 then return nil end
	local out, acc, bits, n = {}, 0, 0, 0
	for i = 1, #s do
		local ch = sub(s, i, i)
		if ch ~= "=" then
			local v = B64I[ch]
			if v == nil then return nil end
			acc = acc * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				n = n + 1
				out[n] = char(floor(acc / 2 ^ bits) % 256)
				acc = acc % 2 ^ bits
			end
		end
	end
	return concat(out)
end

local function inflateZlib(packed)
	local enc = C_EncodingUtil
	if type(enc) == "table" and type(enc.DecompressString) == "function" then
		local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
		local ok, raw = pcall(enc.DecompressString, packed, method)
		if ok and type(raw) == "string" then return raw end
		return nil
	end
	if ns.TestCodec and type(ns.TestCodec.inflate) == "function" then
		local ok, raw = pcall(ns.TestCodec.inflate, packed)
		if ok and type(raw) == "string" then return raw end
	end
	return nil
end

local function escJson(s)
	s = gsub(s, "\\", "\\\\")
	s = gsub(s, "\"", "\\\"")
	s = gsub(s, "\b", "\\b")
	s = gsub(s, "\f", "\\f")
	s = gsub(s, "\n", "\\n")
	s = gsub(s, "\r", "\\r")
	s = gsub(s, "\t", "\\t")
	s = gsub(s, "[\1-\31]", function(c) return format("\\u%04x", byte(c)) end)
	return "\"" .. s .. "\""
end

local function canonicalJson(v)
	local tv = type(v)
	if v == nil then return "null" end
	if tv == "boolean" then return v and "true" or "false" end
	if tv == "number" then
		if v ~= v or v == huge or v == -huge then return nil end
		if v % 1 == 0 and v >= -1e15 and v <= 1e15 then return format("%.0f", v) end
		return format("%.16g", v)
	end
	if tv == "string" then return escJson(v) end
	if tv ~= "table" then return nil end
	local n = #v
	local isArr = true
	local count = 0
	for k in pairs(v) do
		count = count + 1
		if type(k) ~= "number" or k < 1 or k % 1 ~= 0 or k > n then isArr = false end
	end
	if isArr and (n == count) then
		local parts = {}
		for i = 1, n do
			local e = canonicalJson(v[i])
			if not e then return nil end
			parts[i] = e
		end
		return "[" .. concat(parts, ",") .. "]"
	end
	local keys = {}
	for k in pairs(v) do
		if type(k) ~= "string" then return nil end
		keys[#keys + 1] = k
	end
	table.sort(keys)
	local parts = {}
	for i = 1, #keys do
		local e = canonicalJson(v[keys[i]])
		if not e then return nil end
		parts[i] = escJson(keys[i]) .. ":" .. e
	end
	return "{" .. concat(parts, ",") .. "}"
end

local bitlib = bit or bit32
local function sha256(msg, tick)
	local band, bxor, rshift, lshift, bnot = bitlib.band, bitlib.bxor, bitlib.rshift, bitlib.lshift, bitlib.bnot
	local function ror(x, n) return band(rshift(x, n) + lshift(x, 32 - n), 0xFFFFFFFF) end
	local K = {
		0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
		0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
		0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
		0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
		0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
		0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
		0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
		0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2,
	}
	local h = { 0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19 }
	local len = #msg
	local pad = 64 - ((len + 9) % 64)
	if pad == 64 then pad = 0 end
	local bits = len * 8
	local tail = { "\128", string.rep("\0", pad), char(0,0,0,0) }
	for i = 3, 0, -1 do tail[#tail + 1] = char(floor(bits / 2 ^ (i * 8)) % 256) end
	msg = msg .. concat(tail)
	local blocks = 0
	for off = 1, #msg, 64 do
		if tick then blocks = blocks + 1; if blocks % 16 == 0 then tick() end end
		local w = {}
		for i = 0, 15 do
			local j = off + i * 4
			w[i] = byte(msg, j) * 16777216 + byte(msg, j + 1) * 65536 + byte(msg, j + 2) * 256 + byte(msg, j + 3)
		end
		for i = 16, 63 do
			local v = w[i - 15]
			local s0 = bxor(ror(v, 7), ror(v, 18), rshift(v, 3))
			v = w[i - 2]
			local s1 = bxor(ror(v, 17), ror(v, 19), rshift(v, 10))
			w[i] = band(w[i - 16] + s0 + w[i - 7] + s1, 0xFFFFFFFF)
		end
		local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
		for i = 0, 63 do
			local S1 = bxor(ror(e, 6), ror(e, 11), ror(e, 25))
			local ch = bxor(band(e, f), band(bnot(e), g))
			local t1 = band(hh + S1 + ch + K[i + 1] + w[i], 0xFFFFFFFF)
			local S0 = bxor(ror(a, 2), ror(a, 13), ror(a, 22))
			local maj = bxor(band(a, b), band(a, c), band(b, c))
			local t2 = band(S0 + maj, 0xFFFFFFFF)
			hh, g, f, e, d, c, b, a = g, f, e, band(d + t1, 0xFFFFFFFF), c, b, a, band(t1 + t2, 0xFFFFFFFF)
		end
		h[1] = band(h[1] + a, 0xFFFFFFFF)
		h[2] = band(h[2] + b, 0xFFFFFFFF)
		h[3] = band(h[3] + c, 0xFFFFFFFF)
		h[4] = band(h[4] + d, 0xFFFFFFFF)
		h[5] = band(h[5] + e, 0xFFFFFFFF)
		h[6] = band(h[6] + f, 0xFFFFFFFF)
		h[7] = band(h[7] + g, 0xFFFFFFFF)
		h[8] = band(h[8] + hh, 0xFFFFFFFF)
	end
	local hex = {}
	for i = 1, 8 do
		local v = h[i] % 4294967296
		hex[i] = format("%04x%04x", floor(v / 65536), v % 65536)
	end
	return concat(hex)
end

local function hexbytes(h)
	return (gsub(h, "%x%x", function(c) return char(tonumber(c, 16)) end))
end

-- Obfuscation pepper shared with the site (lib/guide-string.ts). This is not a signing key.
local NLVG2_PAYLOAD_PEPPER = "NOLVUS_NLVG2_PAYLOAD_PEPPER_1"

local function deriveLockedV2Key(accountKey, salt)
	return sha256(accountKey .. "\n" .. salt .. "\n" .. NLVG2_PAYLOAD_PEPPER)
end

local function rc4Xor(keyBytes, input, tick)
	local S = {}
	for i = 0, 255 do S[i] = i end
	local j, klen = 0, #keyBytes
	for i = 0, 255 do
		j = (j + S[i] + byte(keyBytes, (i % klen) + 1)) % 256
		S[i], S[j] = S[j], S[i]
	end
	local bitxor = bitlib.bxor
	local i, out, n = 0, {}, #input
	j = 0
	for p = 1, n do
		if tick and p % 4096 == 0 then tick() end
		i = (i + 1) % 256
		j = (j + S[i]) % 256
		S[i], S[j] = S[j], S[i]
		out[p] = char(bitxor(byte(input, p), S[(S[i] + S[j]) % 256]))
	end
	return concat(out)
end

local function xorSha256Ctr(accountKey, salt, input, from, to)
	local keyHex = deriveLockedV2Key(accountKey, salt)
	local bitxor = bitlib.bxor
	local out = {}
	local i = 0
	local pos = from
	-- skip complete 32-byte blocks before `from`
	if pos > 1 then
		i = floor((pos - 1) / 32)
		pos = i * 32 + 1
	end
	while pos <= to do
		local block = hexbytes(sha256(keyHex .. ":" .. tostring(i)))
		local n = #block
		if pos + n - 1 > to then n = to - pos + 1 end
		local start = pos
		if start < from then
			local skip = from - start
			for j = skip + 1, n do
				out[#out + 1] = char(bitxor(byte(input, start + j - 1), byte(block, j)))
			end
		else
			for j = 1, n do
				out[#out + 1] = char(bitxor(byte(input, start + j - 1), byte(block, j)))
			end
		end
		pos = start + #block
		i = i + 1
	end
	return concat(out)
end

local function acctLockedStore(make)
	local s = ns.DB and ns.DB()
	if type(s) ~= "table" then return nil end
	if type(s.lockedGuides) ~= "table" then
		if not make then return nil end
		s.lockedGuides = {}
	end
	return s.lockedGuides
end

local function charLockedStore(make)
	local s = ns.CharState and ns.CharState()
	if type(s) ~= "table" then return nil end
	if type(s.lockedGuides) ~= "table" then
		if not make then return nil end
		s.lockedGuides = {}
	end
	return s.lockedGuides
end

local function lockedReason(kind)
	if kind == "bad" then return L["This is not a valid Nolvus guide string."] or "This is not a valid Nolvus guide string." end
	if kind == "damaged" then return L["This import string is damaged or incomplete. Copy the whole string again."] end
	if kind == "expired" then return L["This import string has expired. Export a new one from your account page."] or "This import string has expired. Export a new one from your account page." end
	if kind == "character" then return L["This string is locked to a different character."] or "This string is locked to a different character." end
	if kind == "account" then return L["This string is locked to a different Battle.net account."] or "This string is locked to a different Battle.net account." end
	if kind == "bnet_offline" then return L["Battle.net is not connected in game right now. Log in through Battle.net or wait for Battle.net friends to connect, then try again."] or "Battle.net is not connected in game right now. Log in through Battle.net or wait for Battle.net friends to connect, then try again." end
	if kind == "bnet_disabled" then return L["Battle.net social features are disabled on this account, so your BattleTag cannot be read."] or "Battle.net social features are disabled on this account, so your BattleTag cannot be read." end
	if kind == "bnet_unavailable" then return L["This game client cannot read your BattleTag."] or "This game client cannot read your BattleTag." end
	if kind == "game" then return L["This string is for a different game."] or "This string is for a different game." end
	if kind == "sig" then return L["This import string failed its signature check."] or "This import string failed its signature check." end
	if kind == "player" then return L["Your character is still loading. Try again in a moment."] end
	return L["This is not a valid Nolvus guide string."] or "This is not a valid Nolvus guide string."
end

local function isTransientReason(code)
	return code == "bnet_offline" or code == "bnet_disabled" or code == "bnet_unavailable" or code == "player"
end

function Import.SplitStrings(text)
	if type(text) ~= "string" then return {} end
	local s = gsub(text, "%s+", "")
	if s == "" then return {} end
	local starts = {}
	for _, pat in ipairs({ "!NLVG1!", "!NLVG2!", "!NLVS1!", "!PS1!" }) do
		local pos = 1
		while true do
			local idx = find(s, pat, pos, true)
			if not idx then break end
			starts[#starts + 1] = idx
			pos = idx + #pat
		end
	end
	if #starts == 0 then return {} end
	table.sort(starts)
	local out = {}
	for i = 1, #starts do
		local a = starts[i]
		local b = starts[i + 1] and (starts[i + 1] - 1) or #s
		if b >= a then out[#out + 1] = sub(s, a, b) end
	end
	return out
end

local function afterFrame(fn)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, fn)
	elseif ns.After then
		ns.After(0, fn)
	else
		fn()
	end
end

local function runBudgeted(work, done, budgetMs)
	local clock = debugprofilestop or function() return (os.clock and os.clock() or 0) * 1000 end
	local limit = budgetMs or 6
	local start = 0
	local function tick()
		if clock() - start > limit then coroutine.yield() end
	end
	local co = coroutine.create(function() return work(tick) end)
	local function step()
		start = clock()
		local r1, r2, r3 = coroutine.resume(co)
		if not r1 then return done(nil, "damaged") end
		if coroutine.status(co) == "dead" then return done(r2, r3) end
		afterFrame(step)
	end
	step()
end

local function unpackLockedAsync(text, done)
	if type(text) ~= "string" then return done(nil, "bad") end
	local s = text:find("%s") and gsub(text, "%s+", "") or text
	local verStr = s:match("^!NLVG([12])!")
	if not verStr then return done(nil, "bad") end
	local ver = tonumber(verStr)
	local body = sub(s, 8)
	local packed = decodeBase64(body)
	if not packed then return done(nil, "damaged") end
	local raw = inflateZlib(packed)
	if not raw then return done(nil, "damaged") end
	local ok, env = pcall(parseJSON, raw)
	if not ok or type(env) ~= "table" then return done(nil, "damaged") end
	local encrypted = ver == 2 and type(env.salt) == "string" and env.salt ~= "" and type(env.data) == "string"
	if env.v ~= ver or env.kind ~= "locked" or (env.game ~= "F" and env.game ~= "R") or type(env.id) ~= "string" or type(env.key) ~= "string" or type(env.exp) ~= "number" or type(env.sig) ~= "string" or env.data == nil then
		return done(nil, "damaged")
	end
	if not encrypted and type(env.data) ~= "table" then
		return done(nil, "damaged")
	end
	local sig = decodeBase64(env.sig)
	if not sig or #sig ~= 64 then return done(nil, "damaged") end
	local signed
	if encrypted then
		if env.alg == "z1" or env.alg == "z2" then
			signed = { alg = env.alg, data = env.data, salt = env.salt }
		else
			signed = { data = env.data, salt = env.salt }
		end
	else
		signed = env.data
	end
	local canon = canonicalJson(signed)
	if not canon then return done(nil, "damaged") end
	runBudgeted(function(tick)
		local digest = sha256(canon, tick)
		local prefix = "NLVG" .. tostring(env.v)
		local msg = prefix .. "|" .. tostring(env.v) .. "|locked|" .. env.game .. "|" .. env.id .. "|" .. env.key .. "|" .. format("%.0f", env.exp) .. "|" .. digest
		return { env = env, msg = msg, sig = sig, text = s }
	end, function(pack, err)
		done(pack, err)
	end, 6)
end

local function verifyLockedSig(pack, done)
	local A = ns.Access
	local pubHex = A and A.PublicKey and A.PublicKey(1)
	local Ed = ns.Ed25519
	if not (type(pubHex) == "string" and Ed and Ed.Verify) then return done(false) end
	local pub = hexbytes(pubHex)
	runBudgeted(function(tick)
		return Ed.Verify(pack.sig, pack.msg, pub, tick)
	end, function(res)
		done(res == true)
	end, 6)
end

local function lockOk(env)
	local A = ns.Access
	local now = (A and A.Now and A.Now()) or (GetServerTime and GetServerTime()) or time()
	if env.exp <= now then return nil, "expired" end
	if env.game ~= "F" then return nil, "game" end
	if env.v == 2 then
		if not (A and A.BattleTagKey) then return nil, "bnet_unavailable" end
		local key, why = A.BattleTagKey()
		if not key then return nil, why or "bnet_offline" end
		if key ~= env.key then return nil, "account" end
		return true
	end
	local key = A and A.CharKey and A.CharKey()
	if not key then return nil, "player" end
	if key ~= env.key then return nil, "character" end
	return true
end

local function incomingPackVersion(env)
	local v = env and env.data and env.data.version
	if type(v) == "string" or type(v) == "number" then return v end
	return nil
end

local function versionParts(v)
	local s = type(v) == "number" and format("%.16g", v) or tostring(v or "")
	local parts = {}
	for n in s:gmatch("%d+") do
		parts[#parts + 1] = tonumber(n)
		if #parts >= 4 then break end
	end
	return parts
end

local function versionNewer(incoming, existing)
	local a, b = versionParts(incoming), versionParts(existing)
	if not a or #a == 0 then return false end
	if not b or #b == 0 then return true end
	local n = #a
	if #b > n then n = #b end
	for i = 1, n do
		local x, y = a[i] or 0, b[i] or 0
		if x > y then return true end
		if x < y then return false end
	end
	return false
end

local function existingPackVersion(id)
	local G = Guides
	local g = G and G.Get and G.Get(id)
	if type(g) ~= "table" then return nil end
	if type(g.signedPackVersion) == "string" and g.signedPackVersion ~= "" then return g.signedPackVersion end
	if type(g.signedPackVersion) == "number" then return g.signedPackVersion end
	local r = g.pack and G.Pack and G.Pack(g.pack)
	if r and (type(r.version) == "string" or type(r.version) == "number") then return r.version end
	if type(ns.version) == "string" or type(ns.version) == "number" then return ns.version end
	return nil
end

local function shouldReplaceLocked(id, incoming)
	local have = existingPackVersion(id)
	if have == nil then return true end
	return versionNewer(incoming, have)
end

local function registerLockedGuide(lua, fallbackId, packVer)
	if type(lua) ~= "string" or lua == "" then return false, lockedReason("damaged") end
	local captured
	local prev = ns.RegisterGuide
	ns.RegisterGuide = function(def)
		captured = def
	end
	local fn, err = loadstring(lua, "=" .. tostring(fallbackId))
	local ok
	if fn then ok, err = pcall(fn) else ok = false end
	ns.RegisterGuide = prev
	if not ok or type(captured) ~= "table" then
		return false, lockedReason("damaged")
	end
	captured.signedImport = true
	captured.pack = "guides"
	if packVer ~= nil then captured.signedPackVersion = packVer end
	if type(captured.id) ~= "string" then captured.id = fallbackId end
	local ok2, why = ns.RegisterGuide(captured)
	if not ok2 then return false, (L["Guide %s was refused: %s."]):format(escape(tostring(captured.id)), escape(tostring(why))) end
	return true, captured
end

local function validDecryptedData(data)
	if type(data) ~= "table" then return false end
	if type(data.lua) == "string" and data.lua ~= "" then return true end
	if type(data.guides) == "table" and #data.guides > 0 then
		for i = 1, #data.guides do
			local g = data.guides[i]
			if type(g) ~= "table" or type(g.id) ~= "string" or type(g.lua) ~= "string" or g.lua == "" then
				return false
			end
		end
		return true
	end
	return false
end

local function decryptLockedV2(pack, accountKey, done)
	local env = pack.env
	local packed = decodeBase64(env.data)
	if not packed then return done(nil, "damaged") end
	local salt = env.salt
	local alg = env.alg
	runBudgeted(function(tick)
		local decrypted
		if alg == "z2" then
			local keyBytes = hexbytes(deriveLockedV2Key(accountKey, salt))
			decrypted = rc4Xor(keyBytes, packed, tick)
		else
			local total = #packed
			local chunks, pos = {}, 1
			while pos <= total do
				local to = pos + 512 - 1
				if to > total then to = total end
				chunks[#chunks + 1] = xorSha256Ctr(accountKey, salt, packed, pos, to)
				pos = to + 1
				if pos <= total then tick() end
			end
			decrypted = concat(chunks)
		end
		local raw = (alg == "z1" or alg == "z2") and inflateZlib(decrypted) or decrypted
		if not raw then return nil, "damaged" end
		local data = parseJSON(raw, tick)
		if not validDecryptedData(data) then
			return nil, "damaged"
		end
		env.data = data
		return pack
	end, function(res, why)
		if not res then return done(nil, why or "damaged") end
		done(res)
	end, 6)
end

function Import.DecodeLocked(text, done)
	unpackLockedAsync(text, function(pack, why)
		if not pack then
			done(nil, lockedReason(why), why)
			return
		end
		verifyLockedSig(pack, function(ok)
			if not ok then
				done(nil, lockedReason("sig"), "sig")
				return
			end
			local good, reason = lockOk(pack.env)
			if not good then
				done(nil, lockedReason(reason), reason)
				return
			end
			local env = pack.env
			if env.v == 2 and type(env.salt) == "string" and env.salt ~= "" and type(env.data) == "string" then
				local A = ns.Access
				local key = A and A.BattleTagKey and A.BattleTagKey() or env.key
				decryptLockedV2(pack, key, function(ready, dw)
					if not ready then
						done(nil, lockedReason(dw or "damaged"), dw or "damaged")
						return
					end
					done(pack, nil, nil)
				end)
				return
			end
			if not validDecryptedData(env.data) then
				done(nil, lockedReason("damaged"), "damaged")
				return
			end
			done(pack, nil, nil)
		end)
	end)
end

local loadedLocked = {}

local function applyLockedEnv(env, tick)
	local packVer = incomingPackVersion(env)
	local d = env.data
	if type(d) == "table" and type(d.guides) == "table" then
		local total, updated, unchanged = #d.guides, 0, 0
		for i = 1, total do
			if tick then tick() end
			local g = d.guides[i]
			local gver = g.version or packVer
			if shouldReplaceLocked(g.id, gver) then
				local ok, cap = registerLockedGuide(g.lua, g.id, gver)
				if not ok then return false, cap end
				updated = updated + 1
			else
				unchanged = unchanged + 1
			end
		end
		local title = (type(d.title) == "string" and d.title ~= "") and d.title or env.id
		return true, { id = env.id, title = title, count = total, updated = updated, unchangedCount = unchanged, unchanged = updated == 0 }
	end
	local id = env.id
	if not shouldReplaceLocked(id, packVer) then
		local have = Guides.Get and Guides.Get(id)
		local title = type(have) == "table" and (have.title or id) or id
		return true, { id = id, title = title, unchanged = true }
	end
	return registerLockedGuide(d and d.lua, id, packVer)
end

function Import.SaveLockedAsync(pack, done)
	if type(pack) ~= "table" or type(pack.env) ~= "table" then return done(false, lockedReason("bad")) end
	local good, reason = lockOk(pack.env)
	if not good then return done(false, lockedReason(reason)) end
	local env = pack.env
	local incoming = incomingPackVersion(env)
	runBudgeted(function(tick)
		return applyLockedEnv(env, tick)
	end, function(ok, cap)
		if not ok then return done(false, cap) end
		local t = env.v == 2 and acctLockedStore(true) or charLockedStore(true)
		if t then
			t[env.id] = {
				text = pack.text,
				exp = env.exp,
				id = env.id,
				title = (type(cap) == "table" and cap.title) or (env.data and env.data.title) or env.id,
				version = incoming,
			}
		end
		loadedLocked[env.id] = true
		if not (type(cap) == "table" and cap.unchanged) then
			ns.Fire("PACKS_CHANGED", "guides")
		end
		done(true, cap)
	end, 6)
end

function Import.SaveLocked(pack)
	if type(pack) ~= "table" or type(pack.env) ~= "table" then return false, lockedReason("bad") end
	local good, reason = lockOk(pack.env)
	if not good then return false, lockedReason(reason) end
	local env = pack.env
	local incoming = incomingPackVersion(env)
	local ok, cap = applyLockedEnv(env, nil)
	if not ok then return false, cap end
	local t = env.v == 2 and acctLockedStore(true) or charLockedStore(true)
	if t then
		t[env.id] = {
			text = pack.text,
			exp = env.exp,
			id = env.id,
			title = (type(cap) == "table" and cap.title) or (env.data and env.data.title) or env.id,
			version = incoming,
		}
	end
	loadedLocked[env.id] = true
	if not (type(cap) == "table" and cap.unchanged) then
		ns.Fire("PACKS_CHANGED", "guides")
	end
	return true, cap
end

function Import.LoadLocked()
	local A = ns.Access
	local now = (A and A.Now and A.Now()) or (GetServerTime and GetServerTime()) or time()
	local queue = {}
	local seen = {}
	local mq = type(NolvusModuleQueue) == "table" and NolvusModuleQueue.lockedGuides
	if type(mq) == "table" then
		local ids = {}
		for id in pairs(mq) do
			if type(id) == "string" and not loadedLocked[id] then ids[#ids + 1] = id end
		end
		table.sort(ids)
		for _, id in ipairs(ids) do
			seen[id] = true
			queue[#queue + 1] = { store = mq, id = id, fromLauncher = true }
		end
	end
	for _, storeTbl in ipairs({ acctLockedStore(false), charLockedStore(false) }) do
		if type(storeTbl) == "table" then
			local ids = {}
			for id in pairs(storeTbl) do
				if type(id) == "string" and not loadedLocked[id] and not seen[id] then ids[#ids + 1] = id end
			end
			table.sort(ids)
			for _, id in ipairs(ids) do
				seen[id] = true
				queue[#queue + 1] = { store = storeTbl, id = id }
			end
		end
	end
	if #queue == 0 then return end
	local i = 0
	local changed = false
	local function nextOne()
		i = i + 1
		local item = queue[i]
		if not item then
			if changed then ns.Fire("PACKS_CHANGED", "guides") end
			return
		end
		local t, id = item.store, item.id
		if loadedLocked[id] then
			afterFrame(nextOne)
			return
		end
		local rec = t[id]
		if type(rec) ~= "table" or type(rec.text) ~= "string" or (type(rec.exp) == "number" and rec.exp <= now) then
			t[id] = nil
			afterFrame(nextOne)
			return
		end
		Import.DecodeLocked(rec.text, function(pack, err, code)
			if pack then
				runBudgeted(function(tick)
					return applyLockedEnv(pack.env, tick)
				end, function(ok, cap)
					if ok then
						loadedLocked[id] = true
						if not (type(cap) == "table" and cap.unchanged) then
							changed = true
							local incoming = incomingPackVersion(pack.env)
							if incoming ~= nil then rec.version = incoming end
						end
					end
					afterFrame(nextOne)
				end, 6)
				return
			elseif not isTransientReason(code) and not item.fromLauncher then
				t[id] = nil
			end
			afterFrame(nextOne)
		end)
	end
	afterFrame(nextOne)
end

if ns.RegisterEvent then
	ns.RegisterEvent("BN_CONNECTED", function()
		if Import.LoadLocked then Import.LoadLocked() end
	end)
end

ns.RegisterCommand("import", function(rest)
	local sub = rest and rest:match("^%s*(%S+)")
	if sub == "clear" then
		local t = store(false)
		if not t or not next(t) then
			ns.Print(L["No imported guides to remove."])
			return
		end
		local ids = {}
		for id in pairs(t) do if type(id) == "string" then ids[#ids + 1] = id end end
		for _, id in ipairs(ids) do Import.Delete(id) end
		ns.Print((L["Removed %d imported guide(s)."]):format(#ids))
	elseif sub == "delete" then
		local id = rest:match("^%s*%S+%s+(.-)%s*$")
		if not id or id == "" then
			ns.Print(L["Usage: /nolvus import delete <guide-id>"])
			return
		end
		if Import.Delete(id) then
			ns.Print((L["Removed imported guide %s."]):format(escape(id)))
		else
			ns.Print((L["No imported guide with id %s."]):format(escape(id)))
		end
	else
		local tokens = Import.SplitStrings(rest or "")
		if #tokens == 1 then
			local tok = tokens[1]
			if find(tok, "^!NLVG[12]!") then
				ns.Print(L["Checking your import string..."] or "Checking your import string...")
				Import.DecodeLocked(tok, function(pack, err)
					if not pack then
						ns.Print(err)
						return
					end
					local saveFn = Import.SaveLockedAsync or function(pk, cb) cb(Import.SaveLocked(pk)) end
					saveFn(pack, function(ok, cap)
						if ok then
							local title = type(cap) == "table" and cap.title or pack.env.id
							if type(cap) == "table" and cap.unchanged then
								ns.Print((L["%s is already up to date. Nothing was changed."] or "%s is already up to date. Nothing was changed."):format(title))
							elseif type(cap) == "table" and type(cap.updated) == "number" and cap.count then
								ns.Print((L["Updated %d of %d guides in %s."] or "Updated %d of %d guides in %s."):format(cap.updated, cap.count, title))
							else
								ns.Print((L["Imported %s. Find it with your other members-only guides."] or "Imported %s. Find it with your other members-only guides."):format(title))
							end
						else
							ns.Print(cap)
						end
					end)
				end)
			else
				local entry, reason = Import.Decode(tok)
				if not entry then
					ns.Print(reason or lockedReason("bad"))
					return
				end
				local ok, why = Import.Save(entry)
				if ok then
					ns.Print((L["Imported %s. Find it in the guide menu under Community guides."]):format(escape(entry.guide.title or entry.guide.id)))
				else
					ns.Print(why or lockedReason("bad"))
				end
			end
			return
		elseif #tokens > 1 then
			ns.Print((L["Checking %d import strings..."] or "Checking %d import strings..."):format(#tokens))
			local idx, imported, failed, lastErr = 0, 0, 0, nil
			local function nextTok()
				idx = idx + 1
				local tok = tokens[idx]
				if not tok then
					if imported > 0 and failed == 0 then
						ns.Print((L["Imported %d guides. Find them with your other members-only guides."] or "Imported %d guides. Find them with your other members-only guides."):format(imported))
					elseif imported > 0 then
						ns.Print((L["Imported %d of %d guides (%d failed: %s)."] or "Imported %d of %d guides (%d failed: %s)."):format(imported, #tokens, failed, tostring(lastErr or "")))
					else
						ns.Print(lastErr or lockedReason("bad"))
					end
					return
				end
				if find(tok, "^!NLVG[12]!") then
					Import.DecodeLocked(tok, function(pack, err)
						if not pack then
							failed = failed + 1
							lastErr = err
						else
							local ok, cap = Import.SaveLocked(pack)
							if ok then imported = imported + 1 else failed = failed + 1; lastErr = cap end
						end
						afterFrame(nextTok)
					end)
				else
					local entry, reason = Import.Decode(tok)
					if not entry then
						failed = failed + 1
						lastErr = reason or lockedReason("bad")
					else
						local ok, why = Import.Save(entry)
						if ok then imported = imported + 1 else failed = failed + 1; lastErr = why or lockedReason("bad") end
					end
					afterFrame(nextTok)
				end
			end
			afterFrame(nextTok)
			return
		end
		ns.Fire("SHOW_IMPORT")
	end
end, L["Open the Import page, or paste a string: /nolvus import <string>"])
