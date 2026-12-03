-- Nolvus Error Log: error capture. This is the first file of the main TOC and has no
-- dependencies, so the handler is installed before any other Nolvus file loads.
local ADDON, NG = ...
NG.ErrorLogSpace = NG.ErrorLogSpace or {}
local ns = NG.ErrorLogSpace

local MAX_ENTRIES = 300
local MAX_MESSAGE = 1200
local MAX_STACK = 2400
local MAX_LOCALS = 1800

local pending = {}          -- entries recorded before the saved variables exist
local list = pending        -- the active entry list (oldest first)
local index = {}            -- key -> entry, for de-duplication
local db = nil
local session = 0

local busy = false          -- true while our handler runs, blocks re-entry
local prevHandler = nil     -- the handler that was installed before ours
local dirty = false
local scheduled = false
local watching = false
local textCache = nil
local textStale = true

local function keyOf(e)
    return tostring(e.kind) .. "\n" .. tostring(e.msg) .. "\n" .. tostring(e.stack)
end

local function cap(s, n)
    s = tostring(s == nil and "" or s)
    if #s > n then
        return s:sub(1, n) .. "\n... (truncated)"
    end
    return s
end

-- Drops this file's own frames (and C frames) from the top of a stack string.
-- Returns the cleaned stack and how many top lines were dropped.
local function cleanStack(s)
    if type(s) ~= "string" then return "", 0 end
    local out, skipped, skipping = {}, 0, true
    for line in s:gmatch("[^\n]+") do
        if skipping and (line:find("Nolvus_Plugins[/\\]ErrorLog[/\\]Capture.lua") or line:find("[C]:", 1, true)) then
            skipped = skipped + 1
        else
            skipping = false
            out[#out + 1] = line
        end
    end
    return table.concat(out, "\n"), skipped
end

local schedule

local function trim()
    while #list > MAX_ENTRIES do
        local old = table.remove(list, 1)
        if old then index[keyOf(old)] = nil end
    end
end

local quick = {}         -- kind and message -> entry, so a repeating error costs almost nothing

local function record(kind, msg, wantLocals)
    msg = cap(msg, MAX_MESSAGE)
    local qk = kind .. "\n" .. msg
    local q = quick[qk]
    if q and (tonumber(q.count) or 1) >= 3 then
        q.count = (tonumber(q.count) or 1) + 1
        q.last = time()
        dirty = true
        textStale = true
        schedule()
        return
    end
    local rawStack
    if debugstack then rawStack = debugstack(1, 16, 8) end
    local stack, skipped = cleanStack(rawStack)
    stack = cap(stack, MAX_STACK)
    local key = kind .. "\n" .. msg .. "\n" .. stack
    local now = time()
    local e = index[key]
    if e then
        e.count = (tonumber(e.count) or 1) + 1
        e.last = now
        quick[qk] = e
    else
        local loc
        if wantLocals and debuglocals then
            loc = debuglocals(skipped + 1)
            if type(loc) ~= "string" or loc == "" then
                loc = debuglocals(skipped + 2)
            end
            if type(loc) == "string" and loc ~= "" then
                loc = cap(loc, MAX_LOCALS)
            else
                loc = nil
            end
        end
        e = { kind = kind, msg = msg, stack = stack, locals = loc,
              count = 1, first = now, last = now, session = session }
        list[#list + 1] = e
        index[key] = e
        quick[qk] = e
        trim()
    end
    dirty = true
    textStale = true
    schedule()
end

local function handler(msg)
    if busy then return end
    busy = true
    pcall(record, "error", msg, true)
    local p = prevHandler
    local ok, a, b
    if type(p) == "function" then
        ok, a, b = pcall(p, msg)
    end
    busy = false
    if ok then return a, b end
end

local function install()
    if not geterrorhandler or not seterrorhandler then return end
    local ok, cur = pcall(geterrorhandler)
    if ok and cur ~= handler then
        prevHandler = cur
        pcall(seterrorhandler, handler)
    end
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
local function stamp(t)
    if type(t) == "number" and t > 0 then
        local ok, s = pcall(date, "%Y-%m-%d %H:%M:%S", t)
        if ok and s then return s end
    end
    return "?"
end

local SEP = string.rep("-", 64)

local function formatEntry(e, i)
    local out = {}
    local kind = (e.kind == "blocked") and "BLOCKED ACTION" or "ERROR"
    out[#out + 1] = string.format("#%d  [%s]  Count: %d  Session: %s", i, kind,
        tonumber(e.count) or 1, tostring(e.session or "?"))
    local when = "Time: " .. stamp(e.first)
    if (tonumber(e.count) or 1) > 1 then when = when .. "   Last: " .. stamp(e.last) end
    out[#out + 1] = when
    out[#out + 1] = "Message: " .. tostring(e.msg)
    if e.stack and e.stack ~= "" then
        out[#out + 1] = "Stack:"
        out[#out + 1] = e.stack
    end
    if e.locals and e.locals ~= "" then
        out[#out + 1] = "Locals:"
        out[#out + 1] = e.locals
    end
    out[#out + 1] = SEP
    return table.concat(out, "\n")
end

local function newestFirst()
    if db and db.newestFirst == false then return false end
    return true
end

local function counts()
    local total = 0
    for i = 1, #list do total = total + (tonumber(list[i].count) or 1) end
    return #list, total
end

local function buildText()
    local u, t = counts()
    local out = {}
    local ver, build, _, toc = "?", "?", nil, "?"
    if GetBuildInfo then
        local ok, v, b, d, tc = pcall(GetBuildInfo)
        if ok then ver, build, toc = tostring(v), tostring(b), tostring(tc) end
    end
    out[#out + 1] = "Nolvus Error Log report"
    out[#out + 1] = "Generated: " .. stamp(time()) .. "   Client: " .. ver .. " (build " .. build .. ", interface " .. toc .. ")   Session: " .. tostring(session)
    out[#out + 1] = string.format("Entries: %d unique, %d total   Order: %s first", u, t, newestFirst() and "newest" or "oldest")
    out[#out + 1] = string.rep("=", 64)
    if u == 0 then
        out[#out + 1] = "No errors recorded."
    else
        local a, b, step = 1, u, 1
        if newestFirst() then a, b, step = u, 1, -1 end
        for i = a, b, step do
            out[#out + 1] = formatEntry(list[i], i)
        end
    end
    return table.concat(out, "\n")
end

function ns.GetText()
    if textStale or not textCache then
        textCache = buildText()
        textStale = false
    end
    return textCache
end

function ns.Counts() return counts() end
function ns.GetNewestFirst() return newestFirst() end

function ns.SetNewestFirst(v)
    if db then db.newestFirst = v and true or false end
    textStale = true
    dirty = true
    schedule()
end

local function flush()
    dirty = false
    pcall(function()
        local t = ns.GetText()
        if db then
            db.text = t
            db.count = #list
        end
    end)
    if ns.OnChanged then pcall(ns.OnChanged) end
end
ns.Flush = flush

function ns.Clear()
    for i = #list, 1, -1 do list[i] = nil end
    index = {}
    quick = {}
    textStale = true
    dirty = true
    flush()
end

---------------------------------------------------------------------------
-- Deferred work (flush happens outside of the error handler)
---------------------------------------------------------------------------
local tick = CreateFrame("Frame")
schedule = function()
    if scheduled then return end
    scheduled = true
    local acc = 0
    tick:SetScript("OnUpdate", function(self, elapsed)
        acc = acc + (elapsed or 0)
        if acc >= 0.3 then
            self:SetScript("OnUpdate", nil)
            scheduled = false
            if dirty then pcall(flush) end
        end
    end)
end

local function startWatch()
    if watching then return end
    watching = true
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(15, install)
    else
        local w = CreateFrame("Frame")
        local acc = 0
        w:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + (elapsed or 0)
            if acc >= 15 then
                acc = 0
                install()
            end
        end)
    end
end

---------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------
local function attachDB()
    if type(NolvusErrorLogDB) ~= "table" then NolvusErrorLogDB = {} end
    db = NolvusErrorLogDB
    if type(db.entries) ~= "table" then db.entries = {} end
    for i = #db.entries, 1, -1 do
        local e = db.entries[i]
        if type(e) ~= "table" or type(e.msg) ~= "string" then table.remove(db.entries, i) end
    end
    db.sessions = (tonumber(db.sessions) or 0) + 1
    session = db.sessions
    if db.newestFirst == nil then db.newestFirst = true end

    local early = pending
    list = db.entries
    index = {}
    quick = {}
    for i = 1, #list do
        list[i].kind = list[i].kind or "error"
        list[i].stack = list[i].stack or ""
        index[keyOf(list[i])] = list[i]
    end
    for i = 1, #early do
        local p = early[i]
        p.session = session
        local k = keyOf(p)
        local e = index[k]
        if e then
            e.count = (tonumber(e.count) or 1) + (tonumber(p.count) or 1)
            e.last = p.last
        else
            list[#list + 1] = p
            index[k] = p
        end
    end
    pending = {}
    trim()
    textStale = true
    dirty = true
    schedule()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(self, event, a1, a2)
    if event == "ADDON_LOADED" then
        if a1 == ADDON then pcall(attachDB) end
        pcall(install)
    elseif event == "PLAYER_LOGIN" then
        pcall(install)
        pcall(startWatch)
    elseif event == "PLAYER_LOGOUT" then
        pcall(function()
            if db then
                db.text = ns.GetText()
                db.count = #list
            end
        end)
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local what = (event == "ADDON_ACTION_BLOCKED") and "protected" or "forbidden"
        pcall(record, "blocked", event .. ": AddOn '" .. tostring(a1) .. "' tried to call the " .. what .. " function '" .. tostring(a2) .. "'.", false)
    elseif event == "MACRO_ACTION_BLOCKED" or event == "MACRO_ACTION_FORBIDDEN" then
        local what = (event == "MACRO_ACTION_BLOCKED") and "protected" or "forbidden"
        pcall(record, "blocked", event .. ": a macro tried to call the " .. what .. " function '" .. tostring(a1) .. "'.", false)
    end
end)
for _, ev in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_LOGOUT",
        "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
        "MACRO_ACTION_BLOCKED", "MACRO_ACTION_FORBIDDEN" }) do
    pcall(events.RegisterEvent, events, ev)
end

ns.Install = install
ns.Handler = handler
install()
