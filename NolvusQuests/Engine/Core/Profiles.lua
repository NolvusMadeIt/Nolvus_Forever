
































































local ADDON, ns = (...), NolvusQuests
local L = ns.L

local type, pairs, ipairs, next, tostring, pcall = type, pairs, ipairs, next, tostring, pcall
local format, gsub, lower = string.format, string.gsub, string.lower
local concat, sort = table.concat, table.sort

local P = {}
ns.Profiles = P

local DEFAULT = "Default"
P.DEFAULT = DEFAULT

local PREFIX = "!NCS1!"
local FORMAT = 1



local LIMITS = { length = 100000, payload = 131072, settings = 2000, path = 128, text = 512, name = 48, profiles = 64, migrations = 256 }
P.LIMITS = LIMITS



local NOT_SHARED = { ["ui.shown"] = true }





local function store()
	local db = ns.DB()
	if type(db.profiles) ~= "table" then db.profiles = {} end
	return db.profiles
end

function P.Active()
	local name = ns.DB().profileActive
	return type(name) == "string" and name or DEFAULT
end

function P.Exists(name)
	return type(name) == "string" and (name == P.Active() or type(store()[name]) == "table")
end


local function data(name)
	if name == P.Active() then return ns.DB().settings end
	local t = store()[name]
	return type(t) == "table" and t or nil
end

local function deepCopy(v, depth)
	if type(v) ~= "table" then return v end
	depth = (depth or 0) + 1
	if depth > 16 then return nil end
	local out = {}
	for k, x in pairs(v) do out[k] = deepCopy(x, depth) end
	return out
end


function P.Label(name)
	if name == DEFAULT then return L["Default"] end
	return ns.EscapeText(tostring(name))
end

function P.List()
	local out, seen = { DEFAULT }, { [DEFAULT] = true }
	local function add(name)
		if not seen[name] then
			seen[name] = true
			out[#out + 1] = name
		end
	end
	add(P.Active())
	for name, t in pairs(store()) do
		if type(name) == "string" and type(t) == "table" then add(name) end
	end
	local first = table.remove(out, 1)
	sort(out, function(a, b)
		local la, lb = lower(a), lower(b)
		if la ~= lb then return la < lb end
		return a < b
	end)
	table.insert(out, 1, first)
	return out
end

function P.ForCharacter()
	return type(ns.CharState().profile) == "string"
end



function P.AccountProfile()
	local name = ns.DB().profile
	return type(name) == "string" and name or DEFAULT
end


local function classToken()
	if type(UnitClass) ~= "function" then return nil end
	local ok, _, class = pcall(UnitClass, "player")
	return ok and type(class) == "string" and class or nil
end

local function classProfiles()
	local t = ns.DB().classProfiles
	return type(t) == "table" and t or nil
end


function P.ClassProfile()
	local class, t = classToken(), classProfiles()
	local name = class and t and t[class]
	return type(name) == "string" and name or nil
end


function P.ClassName()
	if type(UnitClass) ~= "function" then return nil end
	local ok, name = pcall(UnitClass, "player")
	return ok and type(name) == "string" and name or nil
end


function P.Source()
	if P.ForCharacter() then return "character" end
	if P.ClassProfile() then return "class" end
	return "account"
end


local function cleanName(s)
	if type(s) ~= "string" then return nil, L["Give the profile a name."] end
	s = gsub(s, "[%z\1-\31|]", "")
	s = s:match("^%s*(.-)%s*$")
	if s == "" then return nil, L["Give the profile a name."] end
	if #s > LIMITS.name then return nil, L["That name is too long."] end
	return s
end
P.CleanName = cleanName

local function taken(name)
	return (L["A profile called %s already exists."]):format(P.Label(name))
end

local function missing(name)
	return (L["There is no profile called %s."]):format(P.Label(tostring(name)))
end


local function swapTo(name)
	local db = ns.DB()
	local cur = P.Active()
	if name == cur then return false end
	local profiles = store()
	local incoming = profiles[name]
	profiles[name] = nil
	profiles[cur] = db.settings
	db.settings = type(incoming) == "table" and incoming or {}
	db.profileActive = name
	return true
end

local function changed(moved)
	if moved then ns.Fire("SETTING_CHANGED", "", nil) end
	ns.Fire("PROFILES_CHANGED")
end


local function resolve(name)
	local renamed = ns.DB().profileRenamed
	if type(renamed) ~= "table" then return name end
	for _ = 1, 16 do
		local to = renamed[name]
		if type(to) ~= "string" then break end
		name = to
	end
	return name
end

local function forgetRenames(name)
	local renamed = ns.DB().profileRenamed
	if type(renamed) ~= "table" then return end
	renamed[name] = nil
	for from, to in pairs(renamed) do
		if to == name then renamed[from] = nil end
	end
	if next(renamed) == nil then ns.DB().profileRenamed = nil end
end


local function fallback()
	local name = P.ClassProfile()
	if name and P.Exists(name) then return name end
	name = P.AccountProfile()
	if not P.Exists(name) then
		name = DEFAULT
		ns.DB().profile = DEFAULT
	end
	return name
end



function P.Switch(name)
	if not P.Exists(name) then return nil, missing(name) end
	local source = P.Source()
	if source == "character" then
		ns.CharState().profile = name
	elseif source == "class" then
		classProfiles()[classToken()] = name
	else
		ns.DB().profile = name
	end
	changed(swapTo(name))
	return true
end

function P.UseForCharacter(on)
	local char = ns.CharState()
	if on then
		char.profile = P.Active()
		changed(false)
		return true
	end
	char.profile = nil
	changed(swapTo(fallback()))
	return true
end



function P.UseForClass(on)
	local class = classToken()
	if not class then return nil end
	local db = ns.DB()
	if on then
		if type(db.classProfiles) ~= "table" then db.classProfiles = {} end
		db.classProfiles[class] = P.Active()
		changed(false)
		return true
	end
	if type(db.classProfiles) == "table" then
		db.classProfiles[class] = nil
		if next(db.classProfiles) == nil then db.classProfiles = nil end
	end
	changed(not P.ForCharacter() and swapTo(fallback()))
	return true
end

local function count()
	local n = 0
	for _, t in pairs(store()) do if type(t) == "table" then n = n + 1 end end
	return n + 1
end

function P.New(name, copyFrom)
	local clean, why = cleanName(name)
	if not clean then return nil, why end
	if P.Exists(clean) then return nil, taken(clean) end
	if count() >= LIMITS.profiles then return nil, (L["Nolvus keeps up to %d profiles. Delete one first."]):format(LIMITS.profiles) end
	local t = {}
	if copyFrom ~= nil then
		local src = data(copyFrom)
		if not src then return nil, missing(copyFrom) end
		t = deepCopy(src)
	end
	forgetRenames(clean)
	store()[clean] = t
	changed(false)
	return clean
end

function P.Copy(from, to)
	local src = data(from)
	if not src then return nil, missing(from) end
	if not P.Exists(to) then
		local made, why = P.New(to, from)
		if not made then return nil, why end
		return true
	end
	if to == from then return true end
	local t = deepCopy(src)
	if to == P.Active() then
		ns.DB().settings = t
		changed(true)
	else
		store()[to] = t
		changed(false)
	end
	return true
end

function P.Rename(old, new)
	if not P.Exists(old) then return nil, missing(old) end
	if old == DEFAULT then return nil, L["Default stays: it is the profile every character falls back to."] end
	local clean, why = cleanName(new)
	if not clean then return nil, why end
	if clean == old then return true end
	if P.Exists(clean) then return nil, taken(clean) end
	local db = ns.DB()
	if old == P.Active() then
		db.profileActive = clean
	else
		local profiles = store()
		profiles[clean], profiles[old] = profiles[old], nil
	end
	if db.profile == old then db.profile = clean end
	for class, name in pairs(classProfiles() or {}) do
		if name == old then db.classProfiles[class] = clean end
	end
	local char = ns.CharState()
	if char.profile == old then char.profile = clean end
	forgetRenames(clean)
	local renamed = type(db.profileRenamed) == "table" and db.profileRenamed or {}
	for from, to in pairs(renamed) do
		if to == old then renamed[from] = clean end
	end
	renamed[old] = clean
	db.profileRenamed = renamed

	local keys = db.profileKeys
	if type(keys) == "table" and keys[old] then
		keys[clean], keys[old] = keys[old], nil
		P.ApplyKeys()
	end
	changed(false)
	return true
end

function P.Delete(name)
	if not P.Exists(name) then return nil, missing(name) end
	if name == DEFAULT then return nil, L["Default stays: it is the profile every character falls back to."] end
	if name == P.Active() then return nil, L["This profile is in use. Switch to another one first."] end
	store()[name] = nil
	local db = ns.DB()
	if db.profile == name then db.profile = DEFAULT end
	for class, n in pairs(classProfiles() or {}) do
		if n == name then db.classProfiles[class] = nil end
	end
	forgetRenames(name)
	if type(db.profileKeys) == "table" and db.profileKeys[name] then
		db.profileKeys[name] = nil
		if next(db.profileKeys) == nil then db.profileKeys = nil end
		P.ApplyKeys()
	end
	changed(false)
	return true
end









local keyButton, keyFor = nil, {}

local function keyStore()
	local db = ns.DB()
	if type(db.profileKeys) ~= "table" then db.profileKeys = {} end
	return db.profileKeys
end

function P.Key(name)
	local keys = ns.DB().profileKeys
	return type(keys) == "table" and keys[name] or nil
end

local function onKey(_, mouse, down)
	if down == false then return end
	local name = keyFor[mouse]
	if not (name and P.Exists(name)) then return end
	if InCombatLockdown and InCombatLockdown() then
		ns.Print(L["Profiles switch out of combat."])
		return
	end
	local ok, why = true, nil
	if name ~= P.Active() then ok, why = P.Switch(name) end
	ns.Print(ok and (L["Profile: %s"]):format(P.Label(name)) or why)
end

local waitingKeys = false
function P.ApplyKeys()
	if InCombatLockdown and InCombatLockdown() then
		if not waitingKeys then
			waitingKeys = true
			ns.RegisterEvent("PLAYER_REGEN_ENABLED", P.ApplyKeys)
		end
		return false
	end
	if waitingKeys then
		waitingKeys = false
		ns.UnregisterEvent("PLAYER_REGEN_ENABLED", P.ApplyKeys)
	end
	local keys = ns.DB().profileKeys
	if not keyButton then
		if type(keys) ~= "table" or next(keys) == nil then return true end
		keyButton = CreateFrame("Button", "NolvusQuestsProfileKey", ns.UIParent)
		keyButton:SetSize(1, 1)
		keyButton:RegisterForClicks("AnyDown", "AnyUp")
		keyButton:SetScript("OnClick", onKey)
	end
	local clear, bind = _G.ClearOverrideBindings, _G.SetOverrideBindingClick
	if not (clear and bind) then return false end
	clear(keyButton)
	for k in pairs(keyFor) do keyFor[k] = nil end


	local G, padUI = ns.Gamepad, ns.GamepadUI and ns.GamepadUI()
	local i = 0
	for name, key in pairs(type(keys) == "table" and keys or {}) do
		local held = padUI and G and G.IsPadKey and G.IsPadKey(key)
		if type(key) == "string" and P.Exists(name) and not held then
			i = i + 1
			keyFor["p" .. i] = name
			bind(keyButton, false, key, "NolvusQuestsProfileKey", "p" .. i)
		end
	end
	return true
end


function P.SetKey(name, key)
	if not P.Exists(name) then return nil, missing(name) end
	if key ~= nil and (type(key) ~= "string" or key == "") then return nil, L["That is no key."] end
	local keys = keyStore()
	if key then
		for other, k in pairs(keys) do if k == key then keys[other] = nil end end
	end
	keys[name] = key
	if next(keys) == nil then ns.DB().profileKeys = nil end
	P.ApplyKeys()
	changed(false)
	return true
end

ns.OnLogin(function() P.ApplyKeys() end)







local migrations, migrationOrder, savedOnly = {}, {}, {}
local loaded = false


local ranBefore = {}

local function runMigration(id)
	local db = ns.DB()
	if type(db.migrations) ~= "table" then db.migrations = {} end
	if db.migrations[id] then return false end
	db.migrations[id] = true
	local fn = migrations[id]
	ns.SafeCall(fn, db.settings, ranBefore)
	for _, t in pairs(store()) do
		if type(t) == "table" then ns.SafeCall(fn, t, ranBefore) end
	end
	return true
end









function ns.RegisterMigration(id, fn, opts)
	if type(id) ~= "string" or id == "" then return false, "RegisterMigration: id must be a string" end
	if type(fn) ~= "function" then return false, "RegisterMigration: fn must be a function" end
	if migrations[id] then return false, "RegisterMigration: " .. id .. " is registered already" end
	migrations[id] = fn
	migrationOrder[#migrationOrder + 1] = id
	if type(opts) == "table" and opts.strings == false then savedOnly[id] = true end
	if loaded and runMigration(id) then ns.Fire("SETTING_CHANGED", "", nil) end
	return true
end


function P.Load()
	local db = ns.DB()
	local profiles = store()
	for name, t in pairs(profiles) do
		if type(name) ~= "string" or type(t) ~= "table" or cleanName(name) ~= name then profiles[name] = nil end
	end

	if type(db.profileActive) ~= "string" or cleanName(db.profileActive) ~= db.profileActive then db.profileActive = DEFAULT end
	profiles[db.profileActive] = nil
	if not P.Exists(DEFAULT) then profiles[DEFAULT] = {} end
	local account = type(db.profile) == "string" and resolve(db.profile) or DEFAULT
	if not P.Exists(account) then account = DEFAULT end
	db.profile = account
	local classes = classProfiles()
	if classes then
		for class, name in pairs(classes) do
			local to = type(name) == "string" and resolve(name)
			classes[class] = (to and P.Exists(to)) and to or nil
		end
		if next(classes) == nil then db.classProfiles = nil end
	end
	local char = ns.CharState()
	if char.profile ~= nil then
		local own = type(char.profile) == "string" and resolve(char.profile) or nil
		char.profile = (own and P.Exists(own)) and own or nil
	end
	swapTo(char.profile or fallback())
	loaded = true
	ranBefore = {}
	if type(db.migrations) == "table" then
		for id, done in pairs(db.migrations) do ranBefore[id] = done and true or nil end
	end
	for _, id in ipairs(migrationOrder) do runMigration(id) end
end








P.Parts = { PREFIX = PREFIX, FORMAT = FORMAT, NOT_SHARED = NOT_SHARED, store = store, data = data,
	deepCopy = deepCopy, missing = missing, migrations = migrations, migrationOrder = migrationOrder, savedOnly = savedOnly }


P.pendingPositions = {}
function P.RegisterPosition(path, shape)
	if type(path) ~= "string" then return false end
	P.pendingPositions[#P.pendingPositions + 1] = { path, shape }
	return true
end

for _, name in ipairs({ "Same", "CategoryOf", "LabelOf", "ValueText", "Pack", "Portable", "Export", "Import", "Changes", "FreeName", "Apply", "Undo" }) do
	local stub
	stub = function(...)
		local UI, ok, why = ns.UI, false, "unavailable"
		if UI and UI.LoadOptions then ok, why = UI.LoadOptions() end
		if not ok or P[name] == stub then return nil, why end
		return P[name](...)
	end
	P[name] = stub
end





ns.RegisterCommand("profile", function(rest)
	local name = rest and rest:match("^%s*(.-)%s*$") or ""
	if name == "" then
		local names = {}
		for i, n in ipairs(P.List()) do names[i] = P.Label(n) end
		ns.Print((L["Profile in use: %s."]):format(P.Label(P.Active())), (L["Profiles: %s."]):format(concat(names, ", ")))
		return
	end

	local found
	for _, n in ipairs(P.List()) do
		if lower(n) == lower(name) or lower(P.Label(n)) == lower(name) then
			found = n
			break
		end
	end
	if not found then
		ns.Print(missing(name))
		return
	end
	P.Switch(found)
	ns.Print((L["Profile in use: %s."]):format(P.Label(found)))
end, L["Switch to a settings profile: /nolvusquests profile <name>"])
