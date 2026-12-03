




























local ADDON, ns = (...), NolvusQuests
local Gear = ns.Gear or {}
ns.Gear = Gear

local type, tonumber, pairs, ipairs, next = type, tonumber, pairs, ipairs, next
local abs = math.abs

local Adjust = {}
Gear.Adjust = Adjust

local EPS = 1e-9

local function store(make)
	local db = ns.DB()
	if type(db.gearAdjust) ~= "table" then
		if not make then return nil end
		db.gearAdjust = {}
	end
	return db.gearAdjust
end

local function finite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function isStat(key)
	for _, k in ipairs(Gear.STAT_KEYS) do
		if k == key then return true end
	end
	return false
end

local function isSpec(class, spec)
	return type(class) == "string" and type(spec) == "string" and Gear.WEIGHTS[class] ~= nil and Gear.WEIGHTS[class][spec] ~= nil
end

local function level(lv)
	lv = tonumber(lv)
	if lv then return lv end
	local p = Gear.GetPlayer and Gear.GetPlayer()
	return p and p.level or 1
end


local function default(class, spec, key, lv)
	local w = Gear.WeightsFor(class, spec, level(lv))
	return w and w[key] or 0
end


local function value(edit, d)
	if edit.x then return d * edit.x end
	return edit.v or 0
end

function Adjust.Edits(class, spec)
	local all = store(false)
	local t = all and all[class] and all[class][spec]
	if type(t) ~= "table" or next(t) == nil then return nil end
	return t
end

function Adjust.Count(class, spec)
	local t = Adjust.Edits(class, spec)
	local n = 0
	if t then
		for _ in pairs(t) do n = n + 1 end
	end
	return n
end



local version = 0
local applied = setmetatable({}, { __mode = "k" })


local function changed()
	version = version + 1
	if Gear.Invalidate then Gear.Invalidate("spec") end
	local W = ns.Widgets
	if W and W.RefreshAll then W.RefreshAll() end
end

function Adjust.Set(class, spec, key, v, lv)
	if not isSpec(class, spec) then return false, "class" end
	if not isStat(key) then return false, "stat" end
	if type(v) == "string" then v = Gear.Pawn and Gear.Pawn.Number and Gear.Pawn.Number(v) or tonumber(v) end
	if not finite(v) then return false, "number" end
	local d = default(class, spec, key, lv)
	if abs(v - d) < EPS then
		Adjust.Clear(class, spec, key)
		return true
	end
	local all = store(true)
	all[class] = all[class] or {}
	all[class][spec] = all[class][spec] or {}
	all[class][spec][key] = d ~= 0 and { x = v / d } or { v = v }
	changed()
	return true
end

function Adjust.Clear(class, spec, key)
	local t = Adjust.Edits(class, spec)
	if not (t and t[key]) then return false end
	t[key] = nil
	if next(t) == nil then store(false)[class][spec] = nil end
	changed()
	return true
end

function Adjust.Revert(class, spec)
	local n = Adjust.Count(class, spec)
	if n == 0 then return 0 end
	store(false)[class][spec] = nil
	changed()
	return n
end

function Adjust.Apply(weights, class, spec)
	local edits = weights and Adjust.Edits(class, spec)
	if not edits then return weights end
	local c = applied[weights]
	if c and c.version == version and c.class == class and c.spec == spec then return c.weights end
	local out = {}
	for k, w in pairs(weights) do out[k] = w end
	for k, edit in pairs(edits) do
		if type(edit) == "table" then out[k] = value(edit, weights[k] or 0) end
	end
	applied[weights] = { version = version, class = class, spec = spec, weights = out }
	return out
end

function Adjust.Rows(class, spec, lv)
	if not isSpec(class, spec) then return {} end
	local base = Gear.WeightsFor(class, spec, level(lv)) or {}
	local edits = Adjust.Edits(class, spec) or {}
	local rows = {}
	for _, key in ipairs(Gear.STAT_KEYS) do
		local d, edit = base[key], edits[key]
		if d ~= nil or edit then
			d = d or 0
			rows[#rows + 1] = { key = key, default = d, value = edit and value(edit, d) or d, edited = edit ~= nil }
		end
	end
	return rows
end
