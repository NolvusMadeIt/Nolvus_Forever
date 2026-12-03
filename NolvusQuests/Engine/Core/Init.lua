








local ADDON, ns = (...), NolvusQuests
NolvusQuests = ns

ns.name = ADDON
ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"


ns.stage = "Beta"




ns.routesBeta = false











ns.dungeonRoute = false



function ns.DocsURL()
	local site = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "X-Website")
	site = type(site) == "string" and site:gsub("/+$", "") or ""
	if site == "" then return nil end
	return site .. "/blob/HEAD/docs/PACKS.md"
end


ns.DiscordURL = ""

ns.IssueURL = ""

local pcall, type, pairs, select, tostring = pcall, type, pairs, select, tostring





local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L





function ns.LC(context, text)
	return rawget(L, context .. ": " .. text) or text
end






local OWN_QUOTES = { '"', "\226\128\156", "\226\128\157", "\226\128\158", "\194\171", "\194\187", "\227\128\140", "\227\128\141", "\227\128\142", "\227\128\143" }
function ns.Quoted(name)
	if type(name) ~= "string" or name == "" then return name end
	for _, q in ipairs(OWN_QUOTES) do
		if name:find(q, 1, true) then return name end
	end
	return ns.LC("quote marks", "\226\128\156%s\226\128\157"):format(name)
end







local NUMBER_FORMS = {
	deDE = { ".", "," }, esES = { ".", "," }, ptBR = { ".", "," }, itIT = { ".", "," },
	frFR = { "\194\160", "," }, ruRU = { "\194\160", "," },
}
local function numberForm()
	local f = NUMBER_FORMS[GetLocale and GetLocale() or "enUS"]
	local large = type(LARGE_NUMBER_SEPERATOR) == "string" and LARGE_NUMBER_SEPERATOR or (f and f[1]) or ","
	local mark = type(DECIMAL_SEPERATOR) == "string" and DECIMAL_SEPERATOR or (f and f[2]) or "."
	return large, mark
end


function ns.Thousands(n)
	n = math.floor((tonumber(n) or 0) + 0.5)
	if type(BreakUpLargeNumbers) == "function" then
		local ok, s = pcall(BreakUpLargeNumbers, n)
		if ok and s ~= nil then return tostring(s) end
	end
	local sep = numberForm():reverse()
	local digits = tostring(math.abs(n)):reverse():gsub("(%d%d%d)", function(d) return d .. sep end):reverse()
	if digits:sub(1, #sep) == sep:reverse() then digits = digits:sub(#sep + 1) end
	return (n < 0 and "-" or "") .. digits
end


function ns.Decimal(x, places)
	local s = string.format("%." .. (places or 1) .. "f", tonumber(x) or 0)
	local _, mark = numberForm()
	if mark == "." then return s end
	return (s:gsub("%.", function() return mark end))
end



local function coin(client, own) return type(client) == "string" and client ~= "" and client or own end
function ns.CoinSymbols()
	return coin(GOLD_AMOUNT_SYMBOL, L["g"]), coin(SILVER_AMOUNT_SYMBOL, L["s"]), coin(COPPER_AMOUNT_SYMBOL, L["c"])
end




function ns.MoneyText(copper)
	copper = math.floor(copper or 0)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local G, S, C = ns.CoinSymbols()
	local parts = {}
	if g > 0 then parts[#parts + 1] = ns.Thousands(g) .. G end
	if s > 0 then parts[#parts + 1] = s .. S end
	if c > 0 or #parts == 0 then parts[#parts + 1] = c .. C end
	return table.concat(parts, " ")
end





local function upperChar(a, b)
	local cp = (a:byte() % 32) * 64 + (b:byte() % 64)
	local up = cp
	if (cp >= 0xE0 and cp <= 0xFE and cp ~= 0xF7) or (cp >= 0x430 and cp <= 0x44F) then
		up = cp - 0x20
	elseif cp == 0xFF then
		up = 0x178
	elseif cp >= 0x450 and cp <= 0x45F then
		up = cp - 0x50
	elseif (cp >= 0x100 and cp <= 0x137) or (cp >= 0x14A and cp <= 0x177) then
		if cp % 2 == 1 then up = cp - 1 end
	elseif (cp >= 0x139 and cp <= 0x148) or (cp >= 0x179 and cp <= 0x17E) then
		if cp % 2 == 0 then up = cp - 1 end
	end
	if up == cp then return a .. b end
	return string.char(0xC0 + math.floor(up / 64), 0x80 + up % 64)
end
function ns.Upper(s)
	return (tostring(s or ""):upper():gsub("([\192-\223])([\128-\191])", upperChar))
end



ns.AI_LOCALES = { koKR = true, ptBR = true, ruRU = true, zhCN = true, zhTW = true }




function ns.AITranslation()
	return (ns.AI_LOCALES[ns.Names.Language()] == true and next(L) ~= nil) or false
end





function ns.StandingName(n)
	if type(n) ~= "number" then return nil end
	local tag = "FACTION_STANDING_LABEL" .. n
	if type(_G[tag]) ~= "string" then return nil end
	return GetText and GetText(tag, UnitSex and UnitSex("player")) or _G[tag]
end


function ns.QualityName(q)
	if type(q) ~= "number" then return nil end
	local s = _G["ITEM_QUALITY" .. q .. "_DESC"]
	if type(s) == "string" and s ~= "" then return s end
	return nil
end


local FACTION_TAG = { Alliance = "FACTION_ALLIANCE", A = "FACTION_ALLIANCE", Horde = "FACTION_HORDE", H = "FACTION_HORDE" }
function ns.FactionName(f)
	local tag = FACTION_TAG[f]
	local s = tag and _G[tag]
	if type(s) == "string" and s ~= "" then return s end
	return nil
end



function ns.EscapeText(s)
	if type(s) ~= "string" then s = tostring(s) end
	if not s:find("|", 1, true) then return s end
	return (s:gsub("|", "||"))
end





local YARD_METRES = 0.9144
function ns.FormatDistance(yards, opts)
	local round = opts and opts.round or 1
	if ns.Get("nav.distanceUnit") == "metres" then
		local m = yards * YARD_METRES
		local n = math.floor(m / round + 0.5) * round
		if n >= 1000 then return L["%s km"]:format(ns.Decimal(m / 1000, 1)) end
		return L["%d m"]:format(n)
	end
	if opts and opts.compact and yards >= 1000 then return L["%sk yd"]:format(ns.Decimal(yards / 1000, 1)) end
	return L["%d yd"]:format(math.floor(yards / round + 0.5) * round)
end






local RIDING = 762
function ns.CanRide()
	local C = ns.Compat
	local rank = C and C.GetSkillRank and C.GetSkillRank(RIDING)
	return type(rank) == "number" and rank > 0
end





local DEBUG_LINES = 200
local debugLog, debugNext, debugCount = {}, 1, 0
function ns.Log(text)
	debugLog[debugNext] = date("%H:%M:%S ") .. tostring(text)
	debugNext = debugNext % DEBUG_LINES + 1
	if debugCount < DEBUG_LINES then debugCount = debugCount + 1 end
end

function ns.DebugLog(n)
	n = math.min(n or debugCount, debugCount)
	local out = {}
	for i = n, 1, -1 do
		out[#out + 1] = debugLog[(debugNext - i - 1) % DEBUG_LINES + 1]
	end
	return out
end





local MAX_ERRORS = 5
local errors = {}
local seq = 0
function ns.NoteError(err)
	local msg = tostring(err):match("^[^\n]*")
	ns.Log("error: " .. msg)
	seq = seq + 1
	for i = 1, #errors do
		if errors[i].msg == msg then
			errors[i].count, errors[i].seq = errors[i].count + 1, seq
			return
		end
	end
	if #errors >= MAX_ERRORS then table.remove(errors, 1) end
	errors[#errors + 1] = { msg = msg, count = 1, seq = seq }
end
function ns.Errors() return errors end













local MAX_BLOCKED = 5
local blocked = {}
local function ownAddon(addon)
	if addon == ADDON then return true end
	if not addon:find("^NolvusQuests_") then return false end
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	local author = get and get(addon, "Author")
	return type(author) == "string" and (author == "Nolvus" or author:find("^Nolvus;") ~= nil)
end
ns.OwnAddon = ownAddon



function ns.OurSite(stack, skip)
	for path, line in stack:gmatch("AddOns[/\\](Nolvus[%w_]*[/\\][^:\"%]\n]-%.lua)\"?%]?:(%d+)") do
		local rel = path:gsub("\\", "/")
		if not skip[rel] then return rel .. ":" .. line end
	end
	return nil
end




local madeAt = setmetatable({}, { __mode = "k" })
function ns.NoteMadeAt(fn, from)
	if type(debugstack) == "function" then
		madeAt[fn] = ns.OurSite(debugstack(2, 8, 0) or "", { [ADDON .. "/Engine/Core/Init.lua"] = true, [from] = true })
	end
	return fn
end
function ns.MadeAt(fn) return madeAt[fn] end

local SKIP_INIT = { [ADDON .. "/Engine/Core/Init.lua"] = true }
local function blockedSite()
	if type(debugstack) ~= "function" then return nil end
	local stack = debugstack(2, 40, 0) or ""
	local site = ns.OurSite(stack, SKIP_INIT)
	if site then return site end

	local fn
	for l in stack:gmatch("[^\n]+") do
		fn = l:match("^%[C%]: in function [`']([^`']+)'") or fn
		local path, line = l:match("Interface[/\\]([^:\"%]\n]-%.lua)\"?%]?:(%d+)")
		if path then
			path = path:gsub("\\", "/"):gsub("^AddOns/", "")
			if not path:find("^Nolvus") then return "via " .. (fn and (fn .. " ") or "") .. path .. ":" .. line end
		end
	end
	return nil
end
function ns.NoteBlocked(addon, fn)
	if type(addon) ~= "string" or not ownAddon(addon) then return end
	fn = tostring(fn or "?")
	local where = blockedSite()
	local at = date("%H:%M:%S")
	ns.Log("blocked: " .. addon .. " " .. fn .. (where and (" at " .. where) or ""))
	seq = seq + 1
	for i = 1, #blocked do
		local e = blocked[i]
		if e.addon == addon and e.fn == fn and e.where == where then
			table.remove(blocked, i)
			e.count, e.at, e.seq = e.count + 1, at, seq
			blocked[#blocked + 1] = e
			return
		end
	end
	if #blocked >= MAX_BLOCKED then table.remove(blocked, 1) end
	blocked[#blocked + 1] = { addon = addon, fn = fn, where = where, count = 1, at = at, seq = seq }
end
function ns.Blocked() return blocked end




local REPEAT_SECONDS = 30
local raisedAt = {}
local function raise(err)
	local msg = tostring(err):match("^[^\n]*")
	local now = GetTime and GetTime() or 0
	local at = raisedAt[msg]
	if at and now - at < REPEAT_SECONDS then return end
	raisedAt[msg] = now
	geterrorhandler()(err)
end







local serial = 0
function ns.Moment() return serial end
function ns.NewMoment() serial = serial + 1 end


local function call(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		ns.NoteError(err)
		raise(err)
	end
end
ns.SafeCall = call


local run = call










local noteMaking = true
local INIT = ADDON .. "/Engine/Core/Init.lua"
local function noteMade(fn)
	if madeAt[fn] == nil then ns.NoteMadeAt(fn, INIT) end
end
function ns.Safe(fn)
	if fn == nil then return nil end
	if noteMaking then noteMade(fn) end
	return function(...)
		serial = serial + 1
		run(fn, ...)
	end
end


function ns.After(seconds, fn) return C_Timer.After(seconds, ns.Safe(fn)) end
function ns.NewTicker(seconds, fn, n)
	if fn ~= nil then noteMade(fn) end
	return C_Timer.NewTicker(seconds, ns.Safe(fn), n)
end
function ns.NewTimer(seconds, fn)
	if fn ~= nil then noteMade(fn) end
	return C_Timer.NewTimer(seconds, ns.Safe(fn))
end









function ns.CreateFrameUnder(kind, name, parent, template)
	local f = CreateFrame(kind, name, nil, template)
	if parent then f:SetParent(parent) end
	return f
end

















local function readGamepadUI()
	local E = Enum and Enum.InputDeviceInterfaceType
	if not (E and E.Gamepad) then return false end
	local S = C_InputInterfaceStyle
	if S and S.GetCurrentStyle then return S.GetCurrentStyle() == E.Gamepad end
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	return get and tonumber(get("InputDeviceInterfaceStyle")) == E.Gamepad or false
end
local gamepadUI = readGamepadUI()
function ns.GamepadUI() return gamepadUI end
























local layer = CreateFrame("Frame", "NolvusQuestsUIParent", UIParent)
layer:SetAllPoints(UIParent)
layer:SetFrameLevel(UIParent:GetFrameLevel())
ns.UIParent = layer

local hidden, keepArrow = false, false

function ns.Hidden() return hidden end
function ns.HideKeepsArrow() return keepArrow end

function ns.ArrowHidden() return hidden and not keepArrow end

local function underLayer(f)
	while f do
		if f == layer then return true end
		f = f.GetParent and f:GetParent()
	end
	return false
end







local escapes, escapeOut = {}, {}
function ns.CloseOnEscape(name)
	if gamepadUI or not (UISpecialFrames and name) then return end
	escapes[name] = true
	if hidden and underLayer(_G[name]) then
		escapeOut[name] = true
		return
	end
	tinsert(UISpecialFrames, name)
end

local function applyLayer()
	layer:SetShown(not hidden)
	local list = not gamepadUI and UISpecialFrames
	if not list then return end
	if hidden then
		for i = #list, 1, -1 do
			local name = list[i]
			if escapes[name] and underLayer(_G[name]) then
				table.remove(list, i)
				escapeOut[name] = true
			end
		end
	else
		for name in pairs(escapeOut) do
			tinsert(list, name)
			escapeOut[name] = nil
		end
	end
end



function ns.SetHidden(on)
	on = on and true or false
	if on == hidden then return end
	local guide = ns.GuideShown()
	hidden = on
	ns.CharState().hidden = on or nil
	applyLayer()
	ns.Fire("NOLVUSQUESTS_HIDDEN", on)
	if ns.GuideShown() ~= guide then ns.Fire("GUIDE_SHOWN", not guide) end
end

function ns.ToggleHidden() ns.SetHidden(not hidden) end


function ns.SetHideKeepsArrow(on)
	on = on and true or false
	if on == keepArrow then return end
	keepArrow = on
	ns.CharState().hideKeepsArrow = on or nil
	if hidden then ns.Fire("NOLVUSQUESTS_HIDDEN", true) end
end


local function loadHidden()
	local s = ns.CharState()
	hidden, keepArrow = s.hidden == true, s.hideKeepsArrow == true
	if hidden then applyLayer() end
end




function ns.PlaySound(kit, channel, arrow)
	if not PlaySound or (arrow and ns.ArrowHidden()) or (not arrow and hidden) then return false end
	return PlaySound(kit, channel)
end

function ns.PlaySoundFile(file, channel, arrow)
	if not PlaySoundFile or (arrow and ns.ArrowHidden()) or (not arrow and hidden) then return false end
	return PlaySoundFile(file, channel)
end
























local DUNGEON_KINDS = { party = true, raid = true, pvp = true, arena = true }
local pauseState

function ns.Paused() return pauseState and pauseState.state or nil end






function ns.PauseHides(part)
	if not pauseState then return false end
	if part == "arrow" or part == "window" or part == "nagging" then return true end
	if part == "map" or part == "automation" then return ns.Get("pause." .. part) and true or false end
	return false
end


function ns.PauseInside()
	local C = ns.Compat
	if not (C and C.IsInInstance) then return false end
	local ok, inside, kind = pcall(C.IsInInstance)
	if not (ok and inside and DUNGEON_KINDS[kind]) then return false end
	local map
	if C.GetInstanceMapID then
		local okMap, id = pcall(C.GetInstanceMapID)
		if okMap and type(id) == "number" then map = id end
	end
	return true, map
end



function ns.Now()
	local C = ns.Compat
	local n = C and C.Now and C.Now()
	if type(n) ~= "number" then n = time and time() or 0 end
	return n
end







function ns.SetPaused(on, why)
	local new
	if on then
		local inside, map = ns.PauseInside()
		if inside then
			new = { state = "inside", map = map, at = pauseState and pauseState.at or ns.Now() }
		elseif pauseState then
			new = pauseState
		else
			new = { state = "armed", at = ns.Now() }
		end
		if pauseState and new.state == pauseState.state and new.map == pauseState.map then return end
	else
		if not pauseState then return end
	end
	local guide = ns.GuideShown()
	pauseState = new
	ns.CharState().pause = new
	ns.Fire("NOLVUSQUESTS_PAUSED", new and new.state or nil, why)
	if ns.GuideShown() ~= guide then ns.Fire("GUIDE_SHOWN", not guide) end
end

function ns.TogglePaused(why) ns.SetPaused(not pauseState, why or "hand") end



local function loadPause()
	local s = ns.CharState().pause
	if type(s) == "table" and (s.state == "armed" or s.state == "inside") then
		if type(s.at) ~= "number" then s.at = ns.Now() end
		pauseState = s
	else
		pauseState = nil
		ns.CharState().pause = nil
	end
end

local function compact(list)
	local j = 0
	for i = 1, #list do
		local h = list[i]
		if h.live then
			j = j + 1
			list[j] = h
		end
	end
	for i = #list, j + 1, -1 do list[i] = nil end
end






local listeners = {}
local busDepth, busDirty = 0, false

function ns.On(msg, fn)
	local list = listeners[msg]
	if not list then
		list = {}
		listeners[msg] = list
	end
	local h = { msg = msg, fn = fn, live = true }
	list[#list + 1] = h
	return h
end

function ns.Off(h)
	if type(h) ~= "table" or not h.live then return end
	h.live = false
	if busDepth > 0 then
		busDirty = true
	else
		compact(listeners[h.msg])
	end
end

local function busDone()
	busDepth = busDepth - 1
	if busDepth == 0 and busDirty then
		busDirty = false
		for _, l in pairs(listeners) do compact(l) end
	end
end

function ns.Fire(msg, ...)
	serial = serial + 1
	local list = listeners[msg]
	if not list then return end
	busDepth = busDepth + 1
	for i = 1, #list do
		local h = list[i]
		if h.live then call(h.fn, ...) end
	end
	busDone()
end



function ns.Dispatching() return busDepth > 0 end









local buses = {}
local eventDepth, eventsDirty = 0, false

local function settle(bus, event)
	local list = bus.handlers[event]
	if not list then return end
	compact(list)
	if #list == 0 then
		bus.handlers[event] = nil
		bus.frame:UnregisterEvent(event)
	end
end



local eventRun = call

local function dispatch(bus, event, ...)
	serial = serial + 1
	local list = bus.handlers[event]
	if not list then return end
	eventDepth = eventDepth + 1
	for i = 1, #list do
		local h = list[i]
		if h.live then eventRun(h.fn, event, ...) end
	end
	eventDepth = eventDepth - 1
	if eventDepth == 0 and eventsDirty then
		eventsDirty = false
		for _, b in pairs(buses) do
			local events = {}
			for ev in pairs(b.handlers) do events[#events + 1] = ev end
			for i = 1, #events do settle(b, events[i]) end
		end
	end
end

local function busOf(unit)
	local key = unit or ""
	local bus = buses[key]
	if not bus then
		bus = { frame = CreateFrame("Frame"), handlers = {}, unit = unit }
		bus.frame:SetScript("OnEvent", function(_, event, ...) dispatch(bus, event, ...) end)
		buses[key] = bus
	end
	return bus
end
busOf(nil)





function ns.RegisterEvent(event, fn, unit)
	local bus = busOf(unit)
	local list = bus.handlers[event]
	if not list then
		local f = bus.frame
		local ok
		if unit and f.RegisterUnitEvent then
			ok = pcall(f.RegisterUnitEvent, f, event, unit)
		else
			ok = pcall(f.RegisterEvent, f, event)
		end
		if not ok then
			if ns.Debug then ns.Debug("unknown event", event) end
			return false
		end
		list = {}
		bus.handlers[event] = list
	end
	for i = 1, #list do
		if list[i].fn == fn and list[i].live then return true end
	end
	list[#list + 1] = { fn = fn, live = true }
	return true
end

function ns.UnregisterEvent(event, fn, unit)
	local bus = buses[unit or ""]
	local list = bus and bus.handlers[event]
	if not list then return end
	for i = 1, #list do
		if list[i].fn == fn then list[i].live = false end
	end
	if eventDepth > 0 then
		eventsDirty = true
	else
		settle(bus, event)
	end
end













ns.PROBE = { EVENT = 1, MESSAGE = 2, SAFE = 3, CALL = 4 }
local probe
local plainFire = ns.Fire

local function probedEvent(fn, event, ...) probe(fn, 1, event, event, ...) end

local function probedFire(msg, ...)
	serial = serial + 1
	local list = listeners[msg]
	if not list then return end
	busDepth = busDepth + 1
	for i = 1, #list do
		local h = list[i]
		if h.live then probe(h.fn, 2, msg, ...) end
	end
	busDone()
end

local function probedSafe(fn, ...) probe(fn, 3, nil, ...) end
local function probedCall(fn, ...) probe(fn, 4, nil, ...) end

function ns.SetProbe(timed)
	probe = timed
	eventRun = timed and probedEvent or call
	ns.Fire = timed and probedFire or plainFire
	ns.SafeCall = timed and probedCall or call
	run = timed and probedSafe or call
end





local function place(list, fn, n, at)
	for i = 1, #(list or {}) do
		local h = list[i]
		if h.live then
			n = n + 1
			if h.fn == fn and not at then at = n end
		end
	end
	return n, at
end
function ns.HandlerPlace(kind, where, fn)
	local n, at = 0, nil
	if kind == 1 then
		for _, b in pairs(buses) do n, at = place(b.handlers[where], fn, n, at) end
	else
		n, at = place(listeners[where], fn, n, at)
	end
	if at then return at, n end
	return nil
end






local defaults = {}
local pathKeys = {}

local function keysOf(path)
	local keys = pathKeys[path]
	if not keys then
		keys = {}
		for key in path:gmatch("[^.]+") do keys[#keys + 1] = key end
		pathKeys[path] = keys
	end
	return keys
end


local function lookup(root, keys)
	local k1, k2 = keys[1], keys[2]
	if k1 ~= nil and keys[3] == nil and type(root) == "table" then
		local node = root[k1]
		if k2 == nil then return node end
		if type(node) ~= "table" then return nil end
		return node[k2]
	end
	local node = root
	for i = 1, #keys do
		if type(node) ~= "table" then return nil end
		node = node[keys[i]]
	end
	return node
end





local madeDB


local checkedDB

local function DB()
	local db = NolvusQuestsDB
	if db ~= nil and db == checkedDB then return db end
	if type(db) ~= "table" then
		db = { schema = 1 }
		NolvusQuestsDB = db
		madeDB = db
	end
	if type(db.settings) ~= "table" then db.settings = {} end
	checkedDB = db
	return db
end
ns.DB = DB

function ns.RegisterDefaults(section, tbl)
	local d = defaults[section]
	if not d then
		d = {}
		defaults[section] = d
	end
	for k, v in pairs(tbl) do d[k] = v end
end




local layered = {}
local function defaultOf(path, keys)
	local v = layered[path]
	if v == nil then v = lookup(defaults, keys) end
	return v
end



function ns.Get(path)
	local keys = keysOf(path)
	local v = lookup(DB().settings, keys)
	if v == nil then v = defaultOf(path, keys) end
	return v
end


function ns.GetDefault(path)
	return defaultOf(path, keysOf(path))
end


function ns.GetBaseDefault(path)
	return lookup(defaults, keysOf(path))
end



function ns.GetStored(path)
	return lookup(DB().settings, keysOf(path))
end


function ns.SetLayoutDefaults(t)
	layered = {}
	for p, v in pairs(t or {}) do layered[p] = v end
end














local SETTLE = 0.25
local liveDepth, liveAt, settleQueued = 0, 0, false
local livePaths, liveOrder = {}, {}

local batched = { depth = 0, paths = {}, seen = {} }

function ns.Set(path, value)
	local keys = keysOf(path)
	local node = DB().settings
	for i = 1, #keys - 1 do
		local k = keys[i]
		if type(node[k]) ~= "table" then node[k] = {} end
		node = node[k]
	end
	if value == defaultOf(path, keys) then value = nil end
	node[keys[#keys]] = value
	if liveDepth > 0 then
		if not livePaths[path] then
			livePaths[path] = true
			liveOrder[#liveOrder + 1] = path
		end
	elseif livePaths[path] then



		livePaths[path] = nil
		for i = #liveOrder, 1, -1 do
			if liveOrder[i] == path then table.remove(liveOrder, i) end
		end
	end
	if batched.depth > 0 then
		if not batched.seen[path] then
			batched.seen[path] = true
			batched.paths[#batched.paths + 1] = path
		end
		return
	end
	ns.Fire("SETTING_CHANGED", path, ns.Get(path))
end







function ns.Batch(fn, ...)
	batched.depth = batched.depth + 1
	local ok, err = pcall(fn, ...)
	batched.depth = batched.depth - 1
	if batched.depth == 0 and #batched.paths > 0 then
		local list = batched.paths
		batched.paths, batched.seen = {}, {}
		if #list == 1 then
			ns.Fire("SETTING_CHANGED", list[1], ns.Get(list[1]))
		else
			ns.Fire("SETTING_CHANGED", "", nil)
		end
	end
	if not ok then error(err, 0) end
end

function ns.SettingLive() return liveDepth > 0 end

function ns.SettleLive()
	if #liveOrder == 0 then return end
	local list = liveOrder
	livePaths, liveOrder = {}, {}
	for i = 1, #list do ns.Fire("SETTING_CHANGED", list[i], ns.Get(list[i])) end
end

local function settleIdle()
	settleQueued = false
	if #liveOrder == 0 then return end
	local wait = liveAt + SETTLE - GetTime()
	if wait > 0.01 then
		settleQueued = true
		ns.After(wait, settleIdle)
	else
		ns.SettleLive()
	end
end


function ns.Live(fn, ...)
	liveDepth = liveDepth + 1
	local ok, err = pcall(fn, ...)
	liveDepth = liveDepth - 1
	liveAt = GetTime()
	if #liveOrder > 0 and not settleQueued then
		settleQueued = true
		ns.After(SETTLE, settleIdle)
	end
	if not ok then error(err, 0) end
end



function ns.DragLocked()
	return ns.Get("ui.lockHud") and not ns.Compat.IsShiftKeyDown() and true or false
end




















local dragging
local dragDriver = CreateFrame("Frame")
dragDriver:Hide()

local function dragTo(d)
	local f = d.frame
	local s = f:GetEffectiveScale()
	if not s or s <= 0 then return end
	local cx, cy = GetCursorPosition()
	local dx, dy = (cx - d.x0) / s, (cy - d.y0) / s
	if not d.moved and dx == 0 and dy == 0 then return end
	if not d.moved then
		d.moved = true
		d.handle.psDragMoved = true
		if d.opts.onStart then d.opts.onStart(f) end
	end
	local left, top = d.left + dx, d.top + dy
	if f.IsClampedToScreen and f:IsClampedToScreen() then
		local us = UIParent:GetEffectiveScale()
		local sw, sh = UIParent:GetWidth() * us / s, UIParent:GetHeight() * us / s
		local w, h = f:GetWidth(), f:GetHeight()
		left = math.min(math.max(left, 0), math.max(0, sw - w))
		top = math.max(math.min(top, sh), math.min(sh, h))
	end
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end

local function dragEnd()
	local d = dragging
	if not d then return end
	dragging = nil
	dragDriver:Hide()
	if d.moved and d.opts.onStop then d.opts.onStop(d.frame) end
end

dragDriver:SetScript("OnUpdate", function()
	local d = dragging
	if not d then return end
	dragTo(d)

	if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then dragEnd() end
end)







function ns.StartDrag(handle, frame, opts, x0, y0)
	if dragging then return false end
	if frame.IsMovable and not frame:IsMovable() then return false end
	local left, top = frame:GetLeft(), frame:GetTop()
	if not (left and top) then return false end
	if not (x0 and y0) then x0, y0 = GetCursorPosition() end
	handle.psDragMoved = nil
	dragging = { frame = frame, handle = handle, opts = opts or {}, x0 = x0, y0 = y0, left = left, top = top, moved = false }
	dragDriver:Show()
	return true
end



function ns.StopDrag(keepPosition)
	if not dragging then return end
	if not keepPosition then dragTo(dragging) end
	dragEnd()
end



function ns.DragMoved(handle)
	return handle.psDragMoved == true
end




function ns.PointOffsets(frame, point)
	local k = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
	local uw, uh = UIParent:GetWidth() * k, UIParent:GetHeight() * k
	local function along(size, low, high)
		if point:find(low) then return 0 elseif point:find(high) then return size end
		return size / 2
	end
	local x = frame:GetLeft() + along(frame:GetWidth(), "LEFT", "RIGHT") - along(uw, "LEFT", "RIGHT")
	local y = frame:GetBottom() + along(frame:GetHeight(), "BOTTOM", "TOP") - along(uh, "BOTTOM", "TOP")
	return x, y
end

function ns.DragWindow(handle, frame, opts)
	opts = opts or {}
	handle:EnableMouse(true)
	handle:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" or dragging then return end
		self.psDragMoved = nil
		if opts.locked and opts.locked() then return end
		ns.StartDrag(self, frame, opts)
	end)
	handle:SetScript("OnMouseUp", function(_, button)
		if button ~= "LeftButton" or not dragging or dragging.handle ~= handle then return end
		ns.StopDrag()
	end)
	handle:HookScript("OnHide", function()
		if dragging and dragging.handle == handle then dragEnd() end
	end)
end






local awayInside = false
function ns.GuideShown()
	return not hidden and not ns.PauseHides("window") and ns.GuideWindowOn()
end




function ns.GuideWindowOn()
	return ns.Get("ui.shown") ~= false and not awayInside
end



function ns.SetGuideAwayInside(away)
	away = away and true or false
	if away == awayInside then return end
	awayInside = away
	ns.Fire("GUIDE_SHOWN", ns.GuideShown())
end












local SIGHT_SCALE = 0.2
local sight = { pending = false }


function ns.OutOfSight(frame)
	return frame ~= nil and frame:IsShown() and frame:GetScale() < SIGHT_SCALE or false
end



function ns.SayOutOfSight()
	local window, arrow = ns.OutOfSight(sight.window), ns.OutOfSight(sight.arrow)
	if not (window or arrow) then return false end
	DB().sightTold = true
	if window and arrow then
		ns.Print(L["Another addon is keeping the guide window and the arrow out of sight. Some UI addons show the guide's steps in their own quest tracker and route instead: turn that off in that addon to get Nolvus's back."])
	elseif window then
		ns.Print(L["Another addon is keeping the guide window out of sight. Some UI addons show the guide's steps in their own quest tracker instead: turn that off in that addon to get it back."])
	else
		ns.Print(L["Another addon is keeping the arrow out of sight. Some UI addons lead the way with their own arrow or route instead: turn that off in that addon to get it back."])
	end
	return true
end




function sight.check()
	sight.pending = false
	if DB().sightTold or hidden then return end
	if not (ns.OutOfSight(sight.window) or ns.OutOfSight(sight.arrow)) then return end
	local alerts = ns.Nav and ns.Nav.alerts
	if alerts and alerts.ShowNotice then
		alerts.ShowNotice(L["Nolvus is out of sight"], L["Another addon is hiding the guide window or the arrow. The chat says how to get it back."], 12)
	end
	ns.SayOutOfSight()
end
function sight.soon()
	if sight.pending then return end
	sight.pending = true
	ns.After(0, sight.check)
end
function sight.scale(_, s) if type(s) == "number" and s < SIGHT_SCALE then sight.soon() end end
function sight.show(self) if ns.OutOfSight(self) then sight.soon() end end





function ns.WatchSight(frame, role)
	sight[role] = frame
	hooksecurefunc(frame, "SetScale", sight.scale)
	frame:HookScript("OnShow", sight.show)
end


function ns.ResetSettings(section)
	local settings = DB().settings
	if section then
		settings[section] = nil
	else
		for k in pairs(settings) do settings[k] = nil end
	end
	ns.Fire("SETTING_CHANGED", section or "", nil)
end




local checkedChar
function ns.CharState()
	local s = NolvusQuestsCharDB
	if s ~= nil and s == checkedChar then return s end
	if type(s) ~= "table" then
		s = {}
		NolvusQuestsCharDB = s
	end
	if s.schema == nil then s.schema = 1 end
	if type(s.manual) ~= "table" then s.manual = {} end
	if type(s.skipped) ~= "table" then s.skipped = {} end

	if type(s.when) ~= "table" then s.when = {} end

	if type(s.whenPassed) ~= "table" then s.whenPassed = {} end

	if type(s.dungeons) ~= "table" then s.dungeons = {} end

	if type(s.groupQuests) ~= "table" then s.groupQuests = {} end
	if type(s.flags) ~= "table" then s.flags = {} end

	if type(s.pinnedQuests) ~= "table" then s.pinnedQuests = {} end




	if type(s.guideEnds) == "table" and s.guideEndsV == 2 then
		s.guideEndsOld = {}
		for id in pairs(s.guideEnds) do s.guideEndsOld[id] = true end
		s.guideEndsV = 3
	end
	if type(s.guideEnds) ~= "table" or s.guideEndsV ~= 3 then
		s.guideEnds, s.guideEndsV, s.guideEndsOld = {}, 3, nil
	end



	if type(s.guideDone) ~= "table" then s.guideDone = {} end
	checkedChar = s
	return s
end



local newCharacter = false


local newAccount = false

function ns.IsNewCharacter()
	return newCharacter
end

function ns.IsNewAccount()
	return newAccount
end





local initQueue, loginQueue = {}, {}
local initialized, loggedIn = false, false

function ns.OnInit(fn)
	if initialized then call(fn) else initQueue[#initQueue + 1] = fn end
end

function ns.OnLogin(fn)
	if loggedIn then call(fn) else loginQueue[#loginQueue + 1] = fn end
end

function ns.IsLoggedIn() return loggedIn end

local function onAddonLoaded(_, name)
	if name ~= ADDON then return end
	ns.UnregisterEvent("ADDON_LOADED", onAddonLoaded)
	newAccount = type(NolvusQuestsDB) ~= "table" or NolvusQuestsDB == madeDB
	DB()
	newCharacter = type(NolvusQuestsCharDB) ~= "table"
	ns.CharState()


	if ns.Profiles and ns.Profiles.Load then call(ns.Profiles.Load) end
	loadHidden()
	loadPause()
	initialized = true
	local queue = initQueue
	initQueue = nil
	for i = 1, #queue do call(queue[i]) end
end

local function onLogin()
	ns.UnregisterEvent("PLAYER_LOGIN", onLogin)
	loggedIn = true
	local queue = loginQueue
	loginQueue = nil
	for i = 1, #queue do call(queue[i]) end
	noteMaking = false
end

ns.RegisterEvent("ADDON_LOADED", onAddonLoaded)
local function onBlocked(_, addon, fn) ns.NoteBlocked(addon, fn) end
ns.RegisterEvent("ADDON_ACTION_BLOCKED", onBlocked)
ns.RegisterEvent("ADDON_ACTION_FORBIDDEN", onBlocked)
ns.RegisterEvent("PLAYER_LOGIN", onLogin)





local PREFIX = "|cff4fd1c5Nolvus Quests|r: "

function ns.Print(...)
	local n = select("#", ...)
	local parts = {}
	for i = 1, n do parts[i] = tostring((select(i, ...))) end
	local text = PREFIX .. table.concat(parts, " ")

	local T, frame = ns.Theme, DEFAULT_CHAT_FRAME
	if T and T.DotText and frame.GetFont then text = T.DotText(text, (frame:GetFont())) end
	frame:AddMessage(text)
end





ns.RegisterDefaults("ui", { chatMessages = true })
function ns.Notice(...)
	if ns.Get("ui.chatMessages") == false then return end
	ns.Print(...)
end

ns.debug = false


function ns.Debug(...)
	local n = select("#", ...)
	local parts = {}
	for i = 1, n do parts[i] = tostring((select(i, ...))) end
	ns.Log(table.concat(parts, " "))
	if ns.debug then ns.Print("|cff8a8f98[debug]|r", ...) end
end










local commands, commandOrder = {}, {}




function ns.RegisterCommand(name, fn, help, quiet)
	name = name:lower()
	if not commands[name] then commandOrder[#commandOrder + 1] = name end
	commands[name] = { fn = fn, help = help, quiet = quiet and true or nil }
end

local function showHelp()
	ns.Print(L["Commands"])
	for i = 1, #commandOrder do
		local name = commandOrder[i]
		DEFAULT_CHAT_FRAME:AddMessage(("  /nolvusquests %s  |cff8a8f98%s|r"):format(name, commands[name].help or ""))
	end
end

function ns.RunCommand(msg)
	local name, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	if name == "" then
		ns.Fire("TOGGLE_FRAME")
		return
	end
	name = name:lower()
	if name == "help" then
		showHelp()
		return
	end
	local c = commands[name]
	if not c then
		ns.Print((L["Unknown command '%s'."]):format(name))
		showHelp()
		return
	end
	if hidden and not c.quiet then ns.SetHidden(false) end
	call(c.fn, rest)
end


function ns.CommandNames()
	local out = {}
	for i = 1, #commandOrder do out[i] = commandOrder[i] end
	return out
end


function ns.HasCommand(name)
	name = (name or ""):lower()
	return name == "" or name == "help" or commands[name] ~= nil
end
if not gamepadUI then
	SLASH_NOLVUSQUESTS1 = "/nolvusquests"
	SLASH_NOLVUSQUESTS2 = "/nolcore"
	SlashCmdList.NOLVUSQUESTS = ns.RunCommand
end
if not gamepadUI and not SLASH_NOLVUSQUESTS_RL1 then
	SLASH_NOLVUSQUESTS_RL1 = "/rl"
	SlashCmdList.NOLVUSQUESTS_RL = function()
		if C_UI and C_UI.Reload then
			C_UI.Reload()
		elseif ReloadUI then
			ReloadUI()
		end
	end
end
