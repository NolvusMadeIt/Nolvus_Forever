














































local ADDON, ns = (...), NolvusQuests
local L = ns.L

local GuideTexts = {}
ns.GuideTexts = GuideTexts

local type, pairs, ipairs, tonumber = type, pairs, ipairs, tonumber
local find, sub, upper, concat = string.find, string.sub, string.upper, table.concat

local ENGLISH = { enUS = true, enGB = true }
local locale = ns.Names.Language()
local english = ENGLISH[locale] or false

GuideTexts.GUIDE_FIELDS = { "title", "why", "pitch", "folder" }
local GUIDE_FIELDS = { "title", "why", "pitch" }
local GUIDE_LISTS = { "pros", "cons" }
local STEP_FIELDS = { "title", "note" }
local GOAL_FIELDS = { "note", "text" }
local EMPTY_GOALS = {}

local texts = {}
local prepared = setmetatable({}, { __mode = "k" })
local tried = {}

local function valid(s) return type(s) == "string" and s ~= "" end

function ns.RegisterGuideTexts(loc, packId, t)
	if loc ~= locale or english or type(packId) ~= "string" or type(t) ~= "table" then return false end
	local into = { pack = {}, guides = {} }
	if type(t.pack) == "table" then
		for k, v in pairs(t.pack) do if valid(k) and valid(v) then into.pack[k] = v end end
	end
	if type(t.guides) == "table" then
		for id, list in pairs(t.guides) do
			if valid(id) and type(list) == "table" then
				local g = {}
				for k, v in pairs(list) do if valid(k) and valid(v) then g[k] = v end end
				into.guides[id] = g
			end
		end
	end
	texts[packId] = into
	return true
end


local function localName(kind, id, en)
	if kind == "zone" then return ns.Names.Localised() and ns.Names.Native() and ns.Compat.GetMapName(id) or nil end
	if kind == "skill" then return L[en] end
	if kind == "spell" or kind == "faction" or kind == "area" then return ns.Names.Get(kind, id) end
	return ns.Names.Cached(kind, id)
end



local FILL_CAP = 8192

local function fill(s, names, live)
	if not find(s, "{", 1, true) then return s end
	local parts, n, at, total = {}, 0, 1, 0
	while true do
		local a, b, kind, id = find(s, "{(%l+):(%d+)}", at)
		if not a then break end
		local prefix = sub(s, at, a - 1)
		n = n + 1; parts[n] = prefix; total = total + #prefix
		local en = names and names[kind .. ":" .. id]
		local name = en and live and not english and localName(kind, tonumber(id), en) or nil
		local token
		if valid(name) then token = name
		elseif valid(en) then token = en
		else token = sub(s, a, b) end
		n = n + 1; parts[n] = token; total = total + #token
		at = b + 1
		if total >= FILL_CAP then break end
	end
	n = n + 1; parts[n] = sub(s, at)
	return concat(parts, "", 1, n)
end

local function render(def, entry, en, live)


	if english and entry.written and valid(entry.written[en]) then return entry.written[en] end
	local t = texts[def.pack]
	local g = t and t.guides[def.id]
	return fill(g and g[en] or en, entry.names, live)
end

function GuideTexts.PackText(packId, s)
	local t = texts[packId]
	return t and valid(s) and t.pack[s] or s
end

local function headerFields(def, add)
	for _, f in ipairs(GUIDE_FIELDS) do add(def, f) end
	for _, f in ipairs(GUIDE_LISTS) do
		local list = def[f]
		if type(list) == "table" then for i = 1, #list do add(list, i) end end
	end
	if type(def.reward) == "table" then
		for _, r in ipairs(def.reward) do if type(r) == "table" then add(r, "text") end end
	end
end

local function stepFields(def, add)

	local steps = rawget(def, "steps")
	if not steps then return end
	for _, step in ipairs(steps) do
		for _, f in ipairs(STEP_FIELDS) do add(step, f) end
		for _, goal in ipairs(step.goals or EMPTY_GOALS) do
			if type(goal) == "table" then
				for _, f in ipairs(GOAL_FIELDS) do add(goal, f) end

				if goal.t == "kill" and goal.npc == nil then add(goal, "target") end
			end
		end
	end
end

local function applyFolder(def, entry, escape)
	if valid(entry.folder) then
		local v = GuideTexts.PackText(def.pack, entry.folder)

		local class = v == entry.folder and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[upper(v)]
		if valid(class) then v = class end
		if escape then v = escape(v) end
		if def.folder ~= v then
			def.folder = v
			return true
		end
	end
	return false
end



local function newEntry(def)
	local names = type(def.names) == "table" and def.names or nil
	if not english and names then
		local raw = {}
		for k, v in pairs(names) do if valid(k) and valid(v) then raw[k] = v end end
		names = raw
	end
	return { names = names, written = english and type(def.written) == "table" and def.written or nil, fields = {} }
end

local function collectFields(def, entry, withHeader)
	local fields = entry.fields
	local function add(holder, key)
		local en = holder[key]
		if not valid(en) then return end


		local n = #fields
		fields[n + 1] = holder ~= def and holder or false
		fields[n + 2], fields[n + 3] = key, en
	end
	if withHeader then headerFields(def, add) end
	stepFields(def, add)
end

local function apply(def, entry, from, live, escape)
	local changed, fields = false, entry.fields
	for i = from, #fields, 3 do
		local holder, key = fields[i] or def, fields[i + 1]
		local v = render(def, entry, fields[i + 2], live)
		if escape then v = escape(v) end
		if holder[key] ~= v then
			holder[key] = v
			changed = true
		end
	end
	return applyFolder(def, entry, escape) or changed
end

function GuideTexts.Prepare(def, live)
	local entry = newEntry(def)
	entry.folder = def.folder
	if not english then prepared[def] = entry end
	collectFields(def, entry, true)
	apply(def, entry, 1, live)
end



function GuideTexts.PrepareSteps(def)
	local entry = prepared[def] or newEntry(def)
	local from = #entry.fields + 1
	entry.header = entry.header or from - 1
	collectFields(def, entry, false)
	apply(def, entry, from, true)
end


function GuideTexts.DropSteps(def)
	local entry = prepared[def]
	if not (entry and entry.header) then return end
	for i = #entry.fields, entry.header + 1, -1 do entry.fields[i] = nil end
end

function GuideTexts.Refresh(def)
	local entry = prepared[def]
	return entry and apply(def, entry, 1, true, ns.EscapeText) or false
end






local OWN = "NolvusQuests_Guides"

function GuideTexts.TextsAddon(addon)
	if english or not valid(addon) or addon == ADDON then return nil end
	if addon == OWN then return "NolvusQuests_" .. locale end
	return addon .. "_" .. locale
end

function GuideTexts.Load(addon)
	local name = GuideTexts.TextsAddon(addon)
	if not name then return nil end
	local was = tried[addon]
	if was == "loaded" or was == "missing" then return was == "loaded" and "loaded" or nil end
	local ok, reason = ns.Data.Pack(name)
	tried[addon] = ok and "loaded" or (reason == "combat" and "combat" or "missing")
	return tried[addon] ~= "missing" and tried[addon] or nil
end


function GuideTexts.Pending()
	local out = {}
	for addon, state in pairs(tried) do
		if state == "combat" then out[#out + 1] = addon end
	end
	return out
end

function GuideTexts.SetLanguage(loc)
	if type(loc) ~= "string" or loc == locale then return end
	locale = loc
	english = ENGLISH[loc] or false
	texts, tried = {}, {}
end
