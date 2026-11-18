local ADDON, ns = ...
Nolvus = ns

ns.name = ADDON
ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"
ns.stage = "Alpha - test"
ns.routesBeta = true

function ns.DocsURL()
	local site = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "X-Website")
	site = type(site) == "string" and site:gsub("/+$", "") or ""
	if site == "" then return nil end
	return site .. "/blob/HEAD/docs/PACKS.md"
end

do
	local L0 = type(NOLVUS_LINKS) == "table" and NOLVUS_LINKS or {}
	local function link(k) local v = L0[k]; return type(v) == "string" and (v:gsub("^%s+", ""):gsub("%s+$", "")) or "" end
	ns.Links = { discord = link("discord"), bugs = link("bugs"), repo = link("repo"), website = link("website"), curseforge = link("curseforge") }
	ns.LinkOrNote = function(url) return (type(url) == "string" and url ~= "") and url or "Not set yet: add this link in Interface/AddOns/Nolvus_Guides/Links.lua" end
end
ns.DiscordURL = ns.Links.discord
ns.IssueURL = ns.Links.bugs

local pcall, type, pairs, select, tostring = pcall, type, pairs, select, tostring

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

function ns.LC(context, text)
	return rawget(L, context .. ": " .. text) or text
end

function ns.MoneyText(copper)
	copper = math.floor(copper or 0)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local parts = {}
	if g > 0 then parts[#parts + 1] = g .. "g" end
	if s > 0 then parts[#parts + 1] = s .. "s" end
	if c > 0 then parts[#parts + 1] = c .. "c" end
	return #parts > 0 and table.concat(parts, " ") or "0c"
end

ns.AI_LOCALES = { koKR = true, ptBR = true, ruRU = true, zhCN = true, zhTW = true }

function ns.AITranslation()
	return (GetLocale and ns.AI_LOCALES[GetLocale()] == true and next(L) ~= nil) or false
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
		if n >= 1000 then return L["%.1f km"]:format(m / 1000) end
		return L["%d m"]:format(n)
	end
	if opts and opts.compact and yards >= 1000 then return L["%.1fk yd"]:format(yards / 1000) end
	return L["%d yd"]:format(math.floor(yards / round + 0.5) * round)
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
	local now = time and time() or 0
	for i = 1, #errors do
		if errors[i].msg == msg then
			errors[i].count, errors[i].seq, errors[i].at = errors[i].count + 1, seq, now
			return
		end
	end
	if #errors >= MAX_ERRORS then table.remove(errors, 1) end
	local stack = type(debugstack) == "function" and (debugstack(3, 12, 0) or "") or ""
	local locals = type(debuglocals) == "function" and (debuglocals(4) or "") or ""
	errors[#errors + 1] = { msg = msg, count = 1, seq = seq, at = now, stack = stack:sub(1, 1500), locals = locals:sub(1, 800) }
	if type(NolvusDB) == "table" then NolvusDB.recentErrors = errors end
end
function ns.Errors() return errors end

local MAX_BLOCKED = 5
local blocked = {}
local function ownAddon(addon)
	if addon == ADDON then return true end
	if not addon:find("^Nolvus_") then return false end
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	local author = get and get(addon, "Author")
	return type(author) == "string" and (author == "Nolvus Guides" or author:find("^Nolvus Guides;") ~= nil)
end
local function blockedSite()
	if type(debugstack) ~= "function" then return nil end
	local stack = debugstack(2, 40, 0) or ""
	for path, line in stack:gmatch("AddOns[/\\](Nolvus_[%w_]*[/\\][^:\"%]\n]-%.lua)\"?%]?:(%d+)") do
		local rel = path:gsub("\\", "/")
		if rel ~= ADDON .. "/Core/Init.lua" then return rel .. ":" .. line end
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

local function call(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		ns.NoteError(err)
		raise(err)
	end
end
ns.SafeCall = call

function ns.Safe(fn)
	if fn == nil then return nil end
	return function(...) call(fn, ...) end
end

function ns.After(seconds, fn) return C_Timer.After(seconds, ns.Safe(fn)) end
function ns.NewTicker(seconds, fn, n) return C_Timer.NewTicker(seconds, ns.Safe(fn), n) end
function ns.NewTimer(seconds, fn) return C_Timer.NewTimer(seconds, ns.Safe(fn)) end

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

function ns.CloseOnEscape(name)
	if gamepadUI or not (UISpecialFrames and name) then return end
	tinsert(UISpecialFrames, name)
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

function ns.Fire(msg, ...)
	local list = listeners[msg]
	if not list then return end
	busDepth = busDepth + 1
	for i = 1, #list do
		local h = list[i]
		if h.live then call(h.fn, ...) end
	end
	busDepth = busDepth - 1
	if busDepth == 0 and busDirty then
		busDirty = false
		for _, l in pairs(listeners) do compact(l) end
	end
end

---------------------------------------------------------------------------
-- Game events, all through one hidden frame.
---------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local gameHandlers = {}
local eventDepth, eventsDirty = 0, false

local function settle(event)
	local list = gameHandlers[event]
	if not list then return end
	compact(list)
	if #list == 0 then
		gameHandlers[event] = nil
		eventFrame:UnregisterEvent(event)
	end
end

function ns.RegisterEvent(event, fn)
	local list = gameHandlers[event]
	if not list then
		if not pcall(eventFrame.RegisterEvent, eventFrame, event) then
			if ns.Debug then ns.Debug("unknown event", event) end
			return false
		end
		list = {}
		gameHandlers[event] = list
	end
	for i = 1, #list do
		if list[i].fn == fn and list[i].live then return true end
	end
	list[#list + 1] = { fn = fn, live = true }
	return true
end

function ns.UnregisterEvent(event, fn)
	local list = gameHandlers[event]
	if not list then return end
	for i = 1, #list do
		if list[i].fn == fn then list[i].live = false end
	end
	if eventDepth > 0 then
		eventsDirty = true
	else
		settle(event)
	end
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
	local list = gameHandlers[event]
	if not list then return end
	eventDepth = eventDepth + 1
	for i = 1, #list do
		local h = list[i]
		if h.live then call(h.fn, event, ...) end
	end
	eventDepth = eventDepth - 1
	if eventDepth == 0 and eventsDirty then
		eventsDirty = false
		local events = {}
		for ev in pairs(gameHandlers) do events[#events + 1] = ev end
		for i = 1, #events do settle(events[i]) end
	end
end)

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
	local node = root
	for i = 1, #keys do
		if type(node) ~= "table" then return nil end
		node = node[keys[i]]
	end
	return node
end

local function DB()
	local db = NolvusDB
	if type(db) ~= "table" then
		db = { schema = 1 }
		NolvusDB = db
	end
	if type(db.settings) ~= "table" then db.settings = {} end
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

function ns.Get(path)
	local keys = keysOf(path)
	local v = lookup(DB().settings, keys)
	if v == nil then v = lookup(defaults, keys) end
	return v
end

function ns.GetDefault(path)
	return lookup(defaults, keysOf(path))
end

function ns.Set(path, value)
	local keys = keysOf(path)
	local node = DB().settings
	for i = 1, #keys - 1 do
		local k = keys[i]
		if type(node[k]) ~= "table" then node[k] = {} end
		node = node[k]
	end
	if value == lookup(defaults, keys) then value = nil end
	node[keys[#keys]] = value
	ns.Fire("SETTING_CHANGED", path, ns.Get(path))
end

function ns.DragLocked()
	return ns.Get("ui.lockHud") and not ns.Compat.IsShiftKeyDown() and true or false
end

local awayInside = false
function ns.GuideShown()
	return ns.Get("ui.shown") ~= false and not awayInside
end

function ns.SetGuideAwayInside(away)
	away = away and true or false
	if away == awayInside then return end
	awayInside = away
	ns.Fire("GUIDE_SHOWN", ns.GuideShown())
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

function ns.CharState()
	local s = NolvusCharDB
	if type(s) ~= "table" then
		s = {}
		NolvusCharDB = s
	end
	if s.schema == nil then s.schema = 1 end
	if type(s.manual) ~= "table" then s.manual = {} end
	if type(s.skipped) ~= "table" then s.skipped = {} end
	if type(s.when) ~= "table" then s.when = {} end
	if type(s.dungeons) ~= "table" then s.dungeons = {} end
	if type(s.groupQuests) ~= "table" then s.groupQuests = {} end
	if type(s.flags) ~= "table" then s.flags = {} end
	if type(s.pinnedQuests) ~= "table" then s.pinnedQuests = {} end
	if type(s.guideEnds) ~= "table" then s.guideEnds = {} end
	return s
end

local newCharacter = false

function ns.IsNewCharacter()
	return newCharacter
end

---------------------------------------------------------------------------
-- Lifecycle
---------------------------------------------------------------------------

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
	DB()
	newCharacter = type(NolvusCharDB) ~= "table"
	ns.CharState()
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
end

ns.RegisterEvent("ADDON_LOADED", onAddonLoaded)
local function onBlocked(_, addon, fn) ns.NoteBlocked(addon, fn) end
ns.RegisterEvent("ADDON_ACTION_BLOCKED", onBlocked)
ns.RegisterEvent("ADDON_ACTION_FORBIDDEN", onBlocked)
ns.RegisterEvent("PLAYER_LOGIN", onLogin)

---------------------------------------------------------------------------
-- Chat output
---------------------------------------------------------------------------

local PREFIX = "|cff4fd1c5Nolvus Guides|r: "

function ns.Print(...)
	local n = select("#", ...)
	local parts = {}
	for i = 1, n do parts[i] = tostring((select(i, ...))) end
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. table.concat(parts, " "))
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

function ns.RegisterCommand(name, fn, help)
	name = name:lower()
	if not commands[name] then commandOrder[#commandOrder + 1] = name end
	commands[name] = { fn = fn, help = help }
end

local function showHelp()
	ns.Print(L["Commands"])
	for i = 1, #commandOrder do
		local name = commandOrder[i]
		DEFAULT_CHAT_FRAME:AddMessage(("  /nolvus %s  |cff8a8f98%s|r"):format(name, commands[name].help or ""))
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
	call(c.fn, rest)
end
if not gamepadUI then
	SLASH_NOLVUS1 = "/nolvus"
	SLASH_NOLVUS2 = "/ng"
	SlashCmdList.NOLVUS = ns.RunCommand
end
