














































































local ADDON, ns = (...), NolvusQuests
local tonumber, ipairs, pairs, next, type = tonumber, ipairs, pairs, next, type
local concat = table.concat

local Party = {}
ns.Party = Party

Party.PREFIX = "Nolvus"
Party.MAX_BYTES = 255
local VERSION = "1"


local MAX_QUESTS, MAX_OBJECTIVES, MAX_COUNT = 40, 10, 999





local function piece(e)
	if e.counts == false then return e.q .. ":-" end
	local parts = {}
	for i, c in ipairs(e.counts) do parts[i] = c[1] .. "/" .. c[2] end
	return e.q .. ":" .. concat(parts, ",")
end





function Party.Encode(entries, snapshot, asks)
	local out, ends, parts, size = {}, {}, {}, 0
	local function header()
		if #out > 0 or not (snapshot or asks) then return VERSION .. "|" end
		return VERSION .. (asks and "R|" or "S|")
	end
	for i, e in ipairs(entries) do
		local p = piece(e)
		local extra = (#parts > 0 and 1 or 0) + #p
		if #parts > 0 and (#parts >= MAX_QUESTS or #header() + size + extra > Party.MAX_BYTES) then
			out[#out + 1] = header() .. concat(parts, ";")
			ends[#out] = i - 1
			parts, size, extra = {}, 0, #p
		end
		parts[#parts + 1] = p
		size = size + extra
	end
	if #parts > 0 or #out == 0 then
		out[#out + 1] = header() .. concat(parts, ";")
		ends[#out] = #entries
	end
	return out, ends
end

local function count(s)
	local n = tonumber(s)
	return n and n <= MAX_COUNT and n or nil
end



function Party.Decode(text)
	if type(text) ~= "string" then return nil end
	local mark, body = text:match("^" .. VERSION .. "([SRQ]?)|(.*)$")
	if not mark or (mark == "Q" and body ~= "") then return nil end
	local entries = {}
	if body ~= "" then
		for p in (body .. ";"):gmatch("([^;]*);") do
			local q, rest = p:match("^(%d+):(.*)$")
			q = q and tonumber(q)
			if not q or q <= 0 or #entries >= MAX_QUESTS then return nil end
			local counts
			if rest == "-" then
				counts = false
			else
				counts = {}
				if rest ~= "" then
					for c in (rest .. ","):gmatch("([^,]*),") do
						local cur, max = c:match("^(%d+)/(%d+)$")
						cur, max = count(cur), count(max)
						if not (cur and max) or #counts >= MAX_OBJECTIVES then return nil end
						counts[#counts + 1] = { cur, max }
					end
				end
			end
			entries[#entries + 1] = { q = q, counts = counts }
		end
	end
	return mark == "S" or mark == "R", entries, mark == "R" or mark == "Q"
end


Party.ASK = VERSION .. "Q|"






function Party.EncodeHello(reply)
	return VERSION .. (reply and "Y|" or "H|") .. (tostring(ns.version or ""):gsub("|", ""))
end
function Party.DecodeHello(text)
	if type(text) ~= "string" then return nil end
	local mark, version = text:match("^" .. VERSION .. "([HY])|([^|]*)$")
	return mark, version
end



function Party.EncodePos(pos)
	if type(pos) ~= "table" or type(pos.guide) ~= "string" or pos.guide == "" then return nil end
	local function field(v) return (tostring(v or ""):gsub("|", "")) end
	local text = VERSION .. "P|" .. (tonumber(pos.step) or 0) .. "|" .. field(pos.addon) .. "|" .. field(pos.pack) .. "|"
		.. field(pos.packVersion) .. "|" .. pos.guide
	return #text <= Party.MAX_BYTES and text or nil
end


function Party.DecodePos(text)
	if type(text) ~= "string" then return nil end
	local step, addon, pack, packVersion, guide = text:match("^" .. VERSION .. "P|(%d+)|([^|]*)|([^|]*)|([^|]*)|(.+)$")
	if not step then return nil end
	step = tonumber(step)
	return { step = step > 0 and step or nil, addon = addon, pack = pack, packVersion = packVersion, guide = guide }
end



function Party.Newer(a, b)
	if type(a) ~= "string" or type(b) ~= "string" or not a:match("^%d+[%.%d]*$") or not b:match("^%d+[%.%d]*$") then return false end
	local pa, pb = {}, {}
	for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
	for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
	for i = 1, math.max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then return x > y end
	end
	return false
end



local UNIT_VERSION = "2"
local VERSION_MAX = 32
function Party.EncodeUnit(u)
	local level = type(u) == "table" and tonumber(u.level)
	if not level or level < 1 then return nil end
	local function n(v, top)
		v = tonumber(v)
		return v and v >= 0 and v <= top and tostring(math.floor(v)) or ""
	end
	local text = UNIT_VERSION .. "U|" .. n(level, MAX_COUNT) .. "|" .. (n(u.xp, 100) ~= "" and n(u.xp, 100) or "0") .. "|"
		.. n(u.class, MAX_COUNT) .. "|" .. n(u.race, MAX_COUNT)
	local version = u.version ~= nil and tostring(u.version):gsub("|", ""):sub(1, VERSION_MAX) or ""
	return version ~= "" and (text .. "|" .. version) or text
end




function Party.DecodeUnit(text)
	if type(text) ~= "string" then return nil end
	local level, xp, class, race, rest = text:match("^" .. UNIT_VERSION .. "U|(%d+)|(%d+)|(%d*)|(%d*)(.*)$")
	if not level or (rest ~= "" and rest:sub(1, 1) ~= "|") then return nil end
	level, xp = count(level), tonumber(xp)
	if not level or level < 1 or xp > 100 then return nil end
	local version = rest:match("^|([^|]*)")
	return { level = level, xp = xp, class = count(class), race = count(race), version = version ~= "" and version or nil }
end



local DONE_HEAD = UNIT_VERSION .. "D|"
function Party.EncodeDone(ids)
	local parts, size = {}, #DONE_HEAD
	for _, q in ipairs(type(ids) == "table" and ids or {}) do
		q = tonumber(q)
		if q and q > 0 and q == math.floor(q) then
			local p = tostring(q)
			local extra = (#parts > 0 and 1 or 0) + #p
			if #parts >= MAX_QUESTS or size + extra > Party.MAX_BYTES then break end
			parts[#parts + 1], size = p, size + extra
		end
	end
	return DONE_HEAD .. concat(parts, ",")
end




function Party.DecodeDone(text)
	if type(text) ~= "string" then return nil end
	local body, rest = text:match("^" .. UNIT_VERSION .. "D|([%d,]*)(.*)$")
	if not body or (rest ~= "" and rest:sub(1, 1) ~= "|") then return nil end
	local out, n = {}, 0
	if body == "" then return out end
	for p in (body .. ","):gmatch("([^,]*),") do
		local q = tonumber(p)
		if not q or q <= 0 or n >= MAX_QUESTS then return nil end
		if not out[q] then out[q], n = true, n + 1 end
	end
	return out
end




function Party.EncodeAt(pos, request)
	if type(pos) ~= "table" or type(pos.guide) ~= "string" or pos.guide == "" then return nil end
	if type(pos.key) ~= "string" or not pos.key:match("^[%w%.]+$") then return nil end
	local text = UNIT_VERSION .. (request and "G|" or "P|") .. pos.key .. "|" .. pos.guide
	return #text <= Party.MAX_BYTES and text or nil
end



function Party.DecodeAt(text)
	if type(text) ~= "string" then return nil end
	local mark, key, guide = text:match("^" .. UNIT_VERSION .. "([PG])|([%w%.]+)|(.+)$")
	if not mark then return nil end
	return { key = key, guide = guide }, mark == "G"
end



local ANSWERS = { y = true, n = true, x = true, ["="] = true }
function Party.EncodeAnswer(code)
	return ANSWERS[code] and (UNIT_VERSION .. "A|" .. code) or nil
end
function Party.DecodeAnswer(text)
	if type(text) ~= "string" then return nil end
	local code = text:match("^" .. UNIT_VERSION .. "A|(.)$")
	return code and ANSWERS[code] and code or nil
end



function Party.EncodeRest(left)
	if left == true then return UNIT_VERSION .. "B|*" end
	if type(left) ~= "number" or left <= 0 then return UNIT_VERSION .. "B|0" end
	return UNIT_VERSION .. "B|" .. math.min(math.ceil(left), 86400)
end



function Party.DecodeRest(text)
	if type(text) ~= "string" then return nil end
	local v, rest = text:match("^" .. UNIT_VERSION .. "B|([%d%*]+)(.*)$")
	if not v or (rest ~= "" and rest:sub(1, 1) ~= "|") then return nil end
	if v == "*" then return true end
	local n = tonumber(v)
	if not n or n > 86400 then return nil end
	return n > 0 and n or false
end










local function scalar(v)
	local t = type(v)
	return (t == "number" or t == "string") and v or nil
end
local function goalSig(goal)
	if type(goal) ~= "table" then return "" end
	local q = scalar(goal.quest)
	local id = scalar(goal.npc) or scalar(goal.object) or scalar(goal.item) or scalar(goal.spell) or scalar(goal.level)
	local s = (scalar(goal.t) or "") .. ":" .. (q or "") .. "." .. (scalar(goal.oi) or "") .. ":" .. (id or "")
	if not (q or id) then
		s = s .. ":" .. (scalar(goal.map) or "") .. "@" .. math.floor(tonumber(goal.x) or 0) .. "," .. math.floor(tonumber(goal.y) or 0)
	end
	return s
end



local function hash(s)
	local h = 5381
	for i = 1, #s do h = (h * 33 + s:byte(i)) % 2147483648 end
	return ("%x"):format(h)
end




local stepKeys = setmetatable({}, { __mode = "k" })
local function keysOf(g)
	local steps = type(g) == "table" and g.steps
	if type(steps) ~= "table" then return nil end
	local k = stepKeys[steps]
	if k then return k end
	k = { of = {}, at = {} }
	local seen = {}
	for i, step in ipairs(steps) do
		local parts = {}
		for j, goal in ipairs(type(step.goals) == "table" and step.goals or {}) do parts[j] = goalSig(goal) end
		local h = hash(concat(parts, ";"))
		local n = (seen[h] or 0) + 1
		seen[h] = n
		local key = n > 1 and (h .. "." .. n) or h
		k.of[i], k.at[key] = key, i
	end
	stepKeys[steps] = k
	return k
end


function Party.StepKey(g, i)
	local k = keysOf(g)
	return k and k.of[i] or nil
end



function Party.StepAt(g, key)
	local k = keysOf(g)
	return k and type(key) == "string" and k.at[key] or nil
end





function Party.SharedSteps(g, a, b, who)
	local hidden = ns.Engine and ns.Engine.StepHiddenFor
	if not (hidden and type(g) == "table" and type(g.steps) == "table") then return b - a end
	local lo, hi, sign = a, b, 1
	if b < a then lo, hi, sign = b, a, -1 end
	local n = 0
	for s = lo, hi - 1 do
		local step = g.steps[s]
		if step and not hidden(step) and not hidden(step, who) then n = n + 1 end
	end
	return n * sign
end






function Party.ReadLog()
	local out = {}
	local Q = C_QuestLog
	if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo) then return out end
	local n, kept = Q.GetNumQuestLogEntries() or 0, 0
	for i = 1, n do
		local info = Q.GetInfo(i)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and q > 0 and not out[q] and kept < MAX_QUESTS then
			kept = kept + 1
			local objs = ns.Compat.GetQuestObjectives(q) or {}
			local parts = {}
			for j = 1, math.min(#objs, MAX_OBJECTIVES) do
				local o = objs[j]
				parts[j] = math.min(o.numFulfilled, MAX_COUNT) .. "/" .. math.min(o.numRequired, MAX_COUNT)
			end
			out[q] = concat(parts, ",")
		end
	end
	return out
end


















ns.RegisterDefaults("party", { share = true, show = true, waitForGroup = true, lootNeeds = true, panel = true, panelPos = false, chat = true,
	chatLoot = true, chatEcho = false, chatHideOthers = false, chatOnlyNeeded = false })

local DEBOUNCE = 2
local JOIN_MIN, JOIN_SPREAD = 3, 3


local REPLY_GAP = JOIN_MIN

local lastSent = {}
local shared = false
local flushPending, snapPending, pendingAsks = false, false, false
local owed
local askOwed = false
local lastSnapshotAt
local roster = {}



local spoken = {}

local function grouped()
	return IsInGroup and IsInGroup() and not (IsInRaid and IsInRaid()) or false
end

local function sharing() return ns.Get("party.share") and grouped() and next(spoken) ~= nil end

local function countsOf(s)
	if s == nil then return false end
	local out = {}
	for cur, max in s:gmatch("(%d+)/(%d+)") do out[#out + 1] = { tonumber(cur), tonumber(max) } end
	return out
end



local diag = { sends = 0, heard = 0, matched = 0 }



local function send(msgs)
	local fn = C_ChatInfo and C_ChatInfo.SendAddonMessage
	if not fn then return 0 end
	local results = Enum and Enum.SendAddonMessageResult
	local ok = results and results.Success or 0
	for i, m in ipairs(msgs) do
		local r = fn(Party.PREFIX, m, "PARTY")
		diag.sends, diag.lastSend, diag.lastResult = diag.sends + 1, m:sub(1, 3), r
		if r == false or (type(r) == "number" and r ~= ok) then return i - 1 end
	end
	return #msgs
end



local function sendQuests(ids, now, snapshot, asks)
	local entries = {}
	for i, q in ipairs(ids) do entries[i] = { q = q, counts = countsOf(now[q]) } end
	local msgs, ends = Party.Encode(entries, snapshot, asks)
	local n = send(msgs)
	if n == 0 then return false end
	if snapshot then lastSent = {} end
	for i = 1, ends[n] do
		local q = ids[i]
		lastSent[q] = now[q]
	end
	if ends[n] > 0 then shared = true elseif snapshot then shared = false end
	return true
end




function Party.MyPos()
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	if not g then return nil end
	local G = ns.Guides
	local pack = g.pack and G and G.Pack and G.Pack(g.pack)
	local step = E.GetLiveStep and E.GetLiveStep() or nil
	return { step = step, key = step and Party.StepKey(g, step) or nil, addon = ns.version, pack = g.pack or "",
		packVersion = pack and pack.version and tostring(pack.version) or "", guide = g.id }
end

local posSent
local posPending = false






local DONE_BACK, DONE_AHEAD = 20, 5
function Party.MyDone()
	local E, C = ns.Engine, ns.Compat
	local g = E and E.GetGuide and E.GetGuide()
	local steps = g and g.steps
	local out = {}
	if type(steps) ~= "table" then return out end
	local live = E.GetLiveStep and E.GetLiveStep() or (#steps + 1)
	local seen = {}
	local function look(s)
		local step = steps[s]
		if type(step) ~= "table" or type(step.goals) ~= "table" then return end
		for _, goal in ipairs(step.goals) do
			local q = type(goal) == "table" and goal.quest
			if type(q) == "number" and not seen[q] then
				seen[q] = true
				if C.IsQuestCompleted(q) then out[#out + 1] = q end
			end
		end
	end
	for d = 0, DONE_BACK do
		look(live - d)
		if d > 0 and d <= DONE_AHEAD then look(live + d) end
	end
	return out
end



local doneSent



local function sendDone()
	local text = Party.EncodeDone(Party.MyDone())
	if text == (doneSent or DONE_HEAD) then return end
	if send({ text }) == 1 then doneSent = text ~= DONE_HEAD and text or nil end
end




local function sendPos(force)
	posPending = false
	if force then doneSent = nil end
	if not sharing() then return end
	local pos = Party.MyPos()
	local text = Party.EncodePos(pos)
	if not text then return end
	local msgs = { text, Party.EncodeAt(pos) }
	local all = concat(msgs, "\n")
	if all ~= posSent or force then
		if send(msgs) ~= #msgs then return end
		posSent = all
	end
	sendDone()
end

local function onStep()
	if posPending or not sharing() or not C_Timer then return end
	posPending = true
	ns.After(DEBOUNCE, function() sendPos(false) end)
end



function Party.MyUnit()
	local level = UnitLevel and UnitLevel("player")
	local xp, top = UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player")
	local class, race
	if UnitClass then class = select(3, UnitClass("player")) end
	if UnitRace then race = select(3, UnitRace("player")) end
	return { level = level, xp = (xp and top and top > 0) and math.floor(xp * 100 / top) or 0, class = class, race = race,
		version = ns.version }
end

local unitSent
local unitPending = false

local function sendUnit(force)
	unitPending = false
	if not sharing() then return end
	local text = Party.EncodeUnit(Party.MyUnit())
	if not text or (text == unitSent and not force) then return end
	if send({ text }) == 1 then unitSent = text end
end


local function onUnit()
	if unitPending or not sharing() or not C_Timer then return end
	unitPending = true
	ns.After(DEBOUNCE, function() sendUnit(false) end)
end




local restShared = false
local restPending = false
local function myRest()
	local R = ns.QoL and ns.QoL.Rest
	if not (R and R.Left and ns.QoL.On and ns.QoL.On("boostedRest")) then return nil end
	return R.Left()
end
local function sendRest()
	restPending = false
	if not sharing() then return end
	local left = myRest()
	if left == nil and not restShared then return end
	if send({ Party.EncodeRest(left) }) == 1 then restShared = left ~= nil end
end


local function onRest(changed)
	if not changed or restPending or not sharing() or not C_Timer then return end
	restPending = true
	ns.After(DEBOUNCE, sendRest)
end
ns.On("QOL_REST_UPDATED", onRest)



local function snapshot(asks)
	snapPending, pendingAsks = false, false

	if not grouped() or next(spoken) == nil then return end
	if not ns.Get("party.share") then

		if asks and ns.Get("party.show") then askOwed = send({ Party.ASK }) == 0 end
		return
	end
	askOwed = false
	local now, ids = Party.ReadLog(), {}
	for q in pairs(now) do ids[#ids + 1] = q end
	table.sort(ids)
	if sendQuests(ids, now, true, asks) then
		owed, lastSnapshotAt = nil, GetTime()
		sendPos(true)
		sendUnit(true)
		if myRest() ~= nil then sendRest() end
	else
		owed = { asks = (owed and owed.asks) or asks }
	end
end

local function scheduleSnapshot(asks)
	if asks then pendingAsks = true end
	if snapPending or not C_Timer then return end
	snapPending = true
	ns.After(JOIN_MIN + math.random() * JOIN_SPREAD, function() snapshot(pendingAsks) end)
end






local HELLO_RETRY, HELLO_TRIES = 10, 5
local helloPending, helloOwed, helloTries = false, false, 0
local scheduleHello
local function hello()
	helloPending = false
	if not grouped() or not (ns.Get("party.share") or ns.Get("party.show")) then return end
	helloOwed = send({ Party.EncodeHello(false) }) == 0
	if not helloOwed then
		helloTries = 0
	elseif helloTries < HELLO_TRIES and C_Timer then
		helloTries = helloTries + 1
		ns.After(HELLO_RETRY, function() if helloOwed then scheduleHello() end end)
	end
end
scheduleHello = function()
	if helloPending or not C_Timer then return end
	helloPending = true
	ns.After(JOIN_MIN + math.random() * JOIN_SPREAD, hello)
end

local function flush()
	flushPending = false


	if not sharing() or snapPending then return end
	if owed then return snapshot(owed.asks) end
	local now, ids = Party.ReadLog(), {}
	for q, s in pairs(now) do
		if lastSent[q] ~= s then ids[#ids + 1] = q end
	end
	for q in pairs(lastSent) do
		if now[q] == nil then ids[#ids + 1] = q end
	end
	if #ids == 0 then return end
	table.sort(ids)
	sendQuests(ids, now, false)
end

local function onLog()
	if flushPending or not sharing() or not C_Timer then return end
	flushPending = true
	ns.After(DEBOUNCE, flush)
end





local members = {}


local gone = {}
local GONE_GRACE = 120
local units = {}
local released = {}
local progressPending = false
local PROGRESS_DELAY = 0.5
local wantLive

local function progressChanged()
	if progressPending then return end
	if not C_Timer then return ns.Fire("PARTY_PROGRESS") end
	progressPending = true
	ns.After(PROGRESS_DELAY, function()
		progressPending = false
		ns.Fire("PARTY_PROGRESS")
	end)
end





local panelPending = false
local function panelChanged()
	if progressPending or panelPending then return end
	if not C_Timer then return ns.Fire("PARTY_PANEL") end
	panelPending = true
	ns.After(PROGRESS_DELAY, function()
		panelPending = false
		ns.Fire("PARTY_PANEL")
	end)
end




local sync = { asked = {}, heardAt = {} }
local SYNC_POPUP = "NOLVUSQUESTS_PARTY_SYNC"

local function forgetAll()
	local had = next(members) ~= nil or next(roster) ~= nil or next(gone) ~= nil
	roster, lastSent, members, owed, shared, askOwed, posSent, unitSent, doneSent = {}, {}, {}, nil, false, false, nil, nil, nil
	gone, units, released, spoken, helloOwed, helloTries = {}, {}, {}, {}, false, 0
	sync.asked, sync.heardAt = {}, {}
	if sync.pending then
		sync.pending = nil
		if StaticPopup_Hide then StaticPopup_Hide(SYNC_POPUP) end
	end
	if wantLive then wantLive() end
	if had then progressChanged() end
end





local function memberKey(unit) return ns.Compat.UnitFullName(unit) end







local function readRoster()
	if not grouped() then return forgetAll() end
	if wantLive then wantLive() end
	local now, offline, unitOf, gained, changed, fresh = {}, {}, {}, false, false, false
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, n do
		local unit = "party" .. i
		local key, short = memberKey(unit)

		if key == false then return end
		if key then
			unitOf[key] = unit
			if UnitIsConnected and not UnitIsConnected(unit) then
				offline[key] = true
			else
				now[key] = short
				if not roster[key] then
					gained = true
					if not spoken[key] then fresh = true end
				end


				local g = gone[key]
				if g and not members[key] and GetTime() - g.at < GONE_GRACE then members[key] = g.m end
			end
		end
	end
	for key in pairs(roster) do
		if not now[key] then changed = true end
	end
	roster, units = now, unitOf
	for key, m in pairs(members) do
		if not now[key] then
			members[key] = nil
			if offline[key] then
				gone[key] = { m = m, at = GetTime() }

				if C_Timer then ns.After(GONE_GRACE + 0.5, progressChanged) end
			end
		end
	end
	for key in pairs(gone) do
		if not offline[key] then gone[key] = nil end
	end
	for key in pairs(spoken) do
		if not (now[key] or offline[key]) then spoken[key] = nil end
	end
	if gained or changed then progressChanged() end
	if fresh then scheduleHello() end
end

local function onRoster() readRoster() end

local function onConnection(_, unit)
	if type(unit) == "string" and unit:match("^party%d$") then readRoster() end
end



local function onUnitQuestLog(_, unit)
	if type(unit) == "string" and unit:match("^party%d$") then
		if askOwed then scheduleSnapshot(true) end
		if helloOwed then scheduleHello() end
		progressChanged()
	end
end



local function apply(m, entries, snap)
	if snap then m.quests, m.n, m.done = {}, 0, nil end
	for _, e in ipairs(entries) do
		local had = m.quests[e.q] ~= nil
		if e.counts == false then
			if had then
				m.quests[e.q] = nil
				m.n = m.n - 1
			end
		elseif had or m.n < MAX_QUESTS then
			if not had then m.n = m.n + 1 end
			m.quests[e.q] = e.counts
		end
	end
end


local function release(v)
	return type(v) == "string" and v:match("^%d+[%.%d]*$") ~= nil
end





local toldVersion = {}
local function noticeVersion(key, name, version)
	if not ns.Get("party.show") or not release(version) or not release(ns.version) or toldVersion[key] == version then return end
	local newer = Party.Newer(version, ns.version)
	if not (newer or Party.Newer(ns.version, version)) then return end
	toldVersion[key] = version
	local L = ns.L


	local U = ns.Update
	if newer and not (U and U.Covers(version)) then
		ns.Print(L["%s is on Nolvus %s: your guides can differ. A newer version is out."]:format(name, version))
	else
		ns.Print(L["%s is on Nolvus %s: your guides can differ."]:format(name, version))
	end
end



local toldPack = {}
local function noticePack(name, pos)
	local G = ns.Guides
	local mine = pos.pack ~= "" and G and G.Pack and G.Pack(pos.pack)
	if mine and not toldPack[pos.pack] and Party.Newer(pos.packVersion, tostring(mine.version or "")) then
		toldPack[pos.pack] = true
		ns.Print(ns.L["%s has a newer %s guide pack (%s; yours is %s)."]:format(name, mine.title or pos.pack, pos.packVersion, tostring(mine.version)))
	end
end





local function tellOnce()
	local db = ns.DB()
	if db.partySyncTold or not (ns.Get("party.share") and ns.Get("party.show")) then return end
	db.partySyncTold = true
	ns.Print(ns.L["Party sync is on: you and your party see each other's quest progress. Turn it off in Settings."])
end



local function memberFor(key, short)
	local m = members[key]
	if not m then
		m = { name = short, key = key, quests = {}, n = 0 }
		members[key] = m
	end
	tellOnce()
	return m
end




local function heard(key, asks)
	if spoken[key] then return false end
	spoken[key] = true
	progressChanged()
	if not asks and ns.Get("party.share") then scheduleSnapshot(false) end
	return true
end





local SYNC_GAP = 30
local ANSWER_WINDOW = 300
local NOTE_MAX = 6

local function answer(code)
	if grouped() then send({ Party.EncodeAnswer(code) }) end
end




local function memberWho(key)
	local me = ns.Compat.GetPlayerInfo()
	local info = Party.UnitInfo(units[key], key)
	return { class = info.class or me.class, race = info.race or me.race, faction = me.faction }
end


local function questList(goals)
	local L, N = ns.L, ns.Names
	local names = {}
	for i = 1, math.min(#goals, NOTE_MAX) do
		local goal = goals[i]
		names[i] = ns.Quoted(N and N.Quest and N.Quest(goal.quest) or goal.title or tostring(goal.quest))
	end
	local text = concat(names, ", ")
	if #goals > NOTE_MAX then text = L["%s and %d more"]:format(text, #goals - NOTE_MAX) end
	return text
end













function Party.SyncOffer(at, who)
	local G, E, C = ns.Guides, ns.Engine, ns.Compat
	local g = type(at) == "table" and G and G.Get and G.Get(at.guide)
	if not g then return nil end
	local me = C.GetPlayerInfo()
	if not (G.GuideMatches(g, me) or G.OtherStart(g, me)) then return nil end
	local t = Party.StepAt(g, at.key)
	if not t then return nil end
	local cur = E.GetGuide()
	local active = cur ~= nil and cur.id == g.id
	local live = active and E.GetLiveStep() or nil
	local offer = { guide = g, step = t, who = who, switch = not active, passed = {}, done = {} }
	if live and Party.SharedSteps(g, live, t, who) == 0 then
		offer.same = true
		return offer
	end
	local seen = {}


	local function quests(s, list, want, shared)
		local step = g.steps[s]
		if not step or E.StepHiddenFor(step) or (shared and E.StepHiddenFor(step, who)) then return end
		for _, goal in ipairs(step.goals) do
			local q = goal.quest
			if q and not seen[q] and G.Matches(goal.only, me) and want(goal) then
				seen[q] = true
				list[#list + 1] = goal
			end
		end
	end
	local function did(q) return C.IsQuestCompleted(q) and true or false end
	local function done(goal) return did(goal.quest) end
	if active and (not live or live > t) then
		offer.ahead = true
		for s = t, (live or #g.steps + 1) - 1 do quests(s, offer.done, done) end
		return offer
	end
	local skipped = E.IsQuestSkipped
	local function owed(goal)
		local q = goal.quest
		if did(q) or (active and skipped and skipped(q)) then return false end
		if goal.t == "accept" then return not C.IsOnQuest(q) end
		if goal.t == "turnin" then return true end
		return not (C.IsOnQuest(q) and C.IsQuestReadyForTurnIn(q))
	end
	for s = live or 1, t - 1 do quests(s, offer.passed, owed, true) end


	for s = t, #g.steps do
		local step = g.steps[s]
		if not E.StepHiddenFor(step) then
			local any = false
			for _, goal in ipairs(step.goals) do
				if goal.quest and G.Matches(goal.only, me) then
					if not did(goal.quest) then
						any = false
						break
					end
					any = true
				end
			end
			if not any then break end
			quests(s, offer.done, done)
		end
	end
	return offer
end


function Party.SyncPrompt(name, offer)
	local L, E = ns.L, ns.Engine
	local lines = { L["%s asks you to sync to their guide."]:format(name) }
	if offer.switch then lines[#lines + 1] = L["You'll switch to %s."]:format(offer.guide.title or offer.guide.id) end
	local step = offer.guide.steps[offer.step]
	local title = step and step.title
	if type(title) ~= "string" or title == "" then title = L["Step %d"]:format((E.StepNumberOf(offer.guide, offer.step))) end
	lines[#lines + 1] = L["Their step: %s"]:format(title)
	if offer.ahead then lines[#lines + 1] = L["You're past their step: your guide stays where you are."] end
	if #offer.passed > 0 then
		lines[#lines + 1] = L["%s is past these, which you haven't done: %s"]:format(name, questList(offer.passed))
	end
	if #offer.done > 0 then lines[#lines + 1] = L["You've done these already, so your guide passes them: %s"]:format(questList(offer.done)) end
	return concat(lines, "\n\n")
end

local function showPrompt(text, req)
	if ns.GamepadUI() or not (StaticPopupDialogs and StaticPopup_Show) then return false end
	StaticPopupDialogs[SYNC_POPUP] = StaticPopupDialogs[SYNC_POPUP] or {
		text = "%s",
		button1 = ACCEPT or YES,
		button2 = DECLINE or NO,
		OnAccept = function(_, data) Party.AcceptSync(data) end,

		OnCancel = function(_, data, reason) if reason ~= "override" then Party.DeclineSync(data) end end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}
	StaticPopup_Show(SYNC_POPUP, text, nil, req)
	return true
end






local function onSyncRequest(key, name, at)
	local now = GetTime()
	local last = sync.heardAt[key]
	if last and now - last < SYNC_GAP then return end
	sync.heardAt[key] = now
	local who = memberWho(key)
	local offer = Party.SyncOffer(at, who)
	if not offer then
		answer("x")
		ns.Print(ns.L["%s asked you to sync to their guide, but it isn't for your character or your copy lacks their step."]:format(name))
		return
	end
	if offer.same then return answer("=") end
	local req = { key = key, name = name, at = at, who = who }
	sync.pending = req
	if not showPrompt(Party.SyncPrompt(name, offer), req) then
		sync.pending = nil
		answer("n")
		ns.Print(ns.L["%s asked you to sync to their guide; that prompt can't show with the gamepad interface."]:format(name))
	end
end






function Party.AcceptSync(req)
	req = req or sync.pending
	if not req or req ~= sync.pending then return false end
	sync.pending = nil
	local E = ns.Engine
	local offer = Party.SyncOffer(req.at, req.who)
	if not offer then
		answer("x")
		return false
	end
	local cur = E.GetGuide()
	if not (cur and cur.id == offer.guide.id) and not E.OpenTab(offer.guide.id) then
		ns.Print(ns.L["No room for another guide tab: close one, then ask %s again."]:format(req.name))
		answer("n")
		return false
	end
	local t = Party.StepAt(E.GetGuide(), req.at.key)

	if t then E.SkipUpTo(t, function(step) return E.StepHiddenFor(step, req.who) end) end
	answer("y")
	return true
end


function Party.DeclineSync(req)
	req = req or sync.pending
	if not req or req ~= sync.pending then return false end
	sync.pending = nil
	answer("n")
	return true
end


local function onSyncAnswer(key, name, code)
	local at = sync.asked[key]
	if not at or GetTime() - at > ANSWER_WINDOW then return end
	sync.asked[key] = nil
	local L = ns.L
	if code == "y" then
		ns.Print(L["%s synced to your guide."]:format(name))
	elseif code == "n" then
		ns.Print(L["%s declined to sync."]:format(name))
	elseif code == "x" then
		ns.Print(L["%s can't sync: your guide isn't for their character, or their copy lacks your step."]:format(name))
	else
		ns.Print(L["%s is already on your step."]:format(name))
	end
end




function Party.RequestSync()
	local L = ns.L
	if not grouped() or next(spoken) == nil then
		ns.Print(L["No one else in your party has been heard running Nolvus yet."])
		return false
	end
	local text = Party.EncodeAt(Party.MyPos(), true)
	if not text then
		ns.Print(L["You have no step to sync to: open a guide you haven't finished."])
		return false
	end
	local now = GetTime()
	if sync.askedAt and now - sync.askedAt < SYNC_GAP then
		local wait = math.ceil(SYNC_GAP - (now - sync.askedAt))
		ns.Print(wait == 1 and L["You asked a moment ago: wait 1 second."] or L["You asked a moment ago: wait %d seconds."]:format(wait))
		return false
	end
	if send({ text }) ~= 1 then
		ns.Print(L["The game didn't send it: try again in a moment."])
		return false
	end
	sync.askedAt = now
	for key in pairs(spoken) do sync.asked[key] = now end
	ns.Print(L["Asked your party to sync to your step. Each of them chooses."])
	return true
end

local function onAddonMessage(_, prefix, text, channel, sender)
	local C = ns.Compat
	if C.IsSecret(prefix) or C.IsSecret(channel) or C.IsSecret(text) then return end
	if prefix ~= Party.PREFIX or channel ~= "PARTY" or type(sender) ~= "string" then return end
	local key = C.SenderName(sender)
	if not key then return end
	diag.heard, diag.lastSender = diag.heard + 1, sender
	if C.SenderIsMe(sender) then return end
	local short = roster[key]
	if not short then




		readRoster()
		short = roster[key]
		for k, unit in pairs(units) do
			if short then break end
			if roster[k] and C.SenderIsUnit(sender, unit) then key, short = k, roster[k] end
		end
		if not short then return end
	end
	diag.matched = diag.matched + 1
	local mark, version = Party.DecodeHello(text)

	if mark and ns.Update then ns.Update.NotePeer(version) end
	if mark == "H" then


		heard(key, true)
		noticeVersion(key, short, version)
		if ns.Get("party.share") then
			scheduleSnapshot(true)
		else
			send({ Party.EncodeHello(true) })
		end
		return
	elseif mark == "Y" then
		heard(key, false)
		noticeVersion(key, short, version)
		return
	end
	local pos = Party.DecodePos(text)
	if pos and ns.Update then ns.Update.NotePeer(pos.addon) end
	if pos then
		heard(key, false)
		if not ns.Get("party.show") then return end

		local m = memberFor(key, short)
		m.pos, m.at = pos, nil
		noticeVersion(key, short, pos.addon)
		noticePack(short, pos)
		progressChanged()
		return
	end
	local at, request = Party.DecodeAt(text)
	if at then
		heard(key, false)
		if request then return onSyncRequest(key, short, at) end
		if not ns.Get("party.show") then return end
		memberFor(key, short).at = at
		progressChanged()
		return
	end
	local code = Party.DecodeAnswer(text)
	if code then
		heard(key, false)
		return onSyncAnswer(key, short, code)
	end
	local done = Party.DecodeDone(text)
	if done then
		heard(key, false)
		if not ns.Get("party.show") then return end
		memberFor(key, short).done = done
		progressChanged()
		return
	end
	local u = Party.DecodeUnit(text)
	if u then
		heard(key, false)
		if ns.Update then ns.Update.NotePeer(u.version) end
		if not ns.Get("party.show") then return end
		local m = members[key]
		local old = m and m.unit
		memberFor(key, short).unit = u
		noticeVersion(key, short, u.version)



		if old and old.level == u.level and old.class == u.class and old.race == u.race then
			if old.xp ~= u.xp then panelChanged() end
		else
			progressChanged()
		end
		return
	end
	local rest = Party.DecodeRest(text)
	if rest ~= nil then
		heard(key, false)
		if not ns.Get("party.show") then return end
		memberFor(key, short).rest = rest and { left = rest, at = GetTime() } or nil
		progressChanged()
		return
	end
	local snap, entries, asks = Party.Decode(text)
	if snap == nil then return end
	heard(key, asks)
	if asks and sharing() and not snapPending and not (lastSnapshotAt and GetTime() - lastSnapshotAt < REPLY_GAP) then
		scheduleSnapshot(false)
	end

	if not ns.Get("party.show") or (not snap and #entries == 0) then return end
	local m = memberFor(key, short)
	apply(m, entries, snap)
	progressChanged()
end


function Party.Spoke(key) return spoken[key] == true end





function Party.AllRunNolvusQuests()
	if not grouped() then return false end
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	if n == 0 then return false end
	for i = 1, n do
		local unit = "party" .. i
		if not (UnitIsConnected and not UnitIsConnected(unit)) then
			local key = memberKey(unit)
			if not (key and spoken[key]) then return false end
		end
	end
	return true
end



function Party.Members()
	local out = {}
	for _, m in pairs(members) do out[#out + 1] = m end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

local L = ns.L
local DOT = "  \194\183  "







local function farAway(unit)
	if not unit then return false end
	local C = ns.Compat
	local mine = C.GetUnitZone and C.GetUnitZone("player")
	local theirs = mine and C.GetUnitZone(unit)
	return theirs ~= nil and theirs ~= mine
end

local function waits()
	return ns.Get("party.waitForGroup") and ns.Get("party.show") and grouped() or false
end



local function holders()
	local out, now = {}, GetTime()
	for key, m in pairs(members) do
		if not farAway(units[key]) then out[#out + 1] = m end
	end
	for _, g in pairs(gone) do
		if now - g.at < GONE_GRACE then out[#out + 1] = g.m end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

local function unfinished(counts)
	for _, c in ipairs(counts) do
		if c[1] < c[2] then return true end
	end
	return false
end





function Party.Waiting(goal)
	if type(goal) ~= "table" or not goal.quest or not goal.oi or released[goal.quest] or not waits() then return nil end
	if not ns.Compat.IsOnQuest(goal.quest) then return nil end
	local line = ns.Engine.ObjectiveLine(goal)
	if not line then return nil end
	local out
	for _, m in ipairs(holders()) do
		local counts = m.quests[goal.quest]
		local c = counts and counts[line]

		local max = c and (goal.upto and goal.upto < c[2] and goal.upto or c[2])
		if c and c[1] < max then
			out = out or {}
			out[#out + 1] = { name = m.name, cur = c[1], max = max }
		end
	end
	return out
end



local function notDoneWith(q)
	local names, any = {}, false
	for _, m in ipairs(holders()) do
		local counts = m.quests[q]
		if counts then
			any = true
			if unfinished(counts) then names[#names + 1] = m.name end
		end
	end
	return names, any
end



function Party.HoldsQuest(q)
	if not q or released[q] or not waits() or not ns.Compat.IsOnQuest(q) then return false end
	return #(notDoneWith(q)) > 0
end



function Party.GoOn()
	local E = ns.Engine
	local s = E and E.GetLiveStep and E.GetLiveStep()
	local view = s and E.GetStepView(s, true)
	for _, goal in ipairs(view and view.goals or {}) do
		if goal.quest then released[goal.quest] = true end
	end
	progressChanged()
end




function Party.StepWait()
	if not waits() then return nil end
	local E = ns.Engine
	local s = E.GetLiveStep and E.GetLiveStep()
	local view = s and E.GetStepView(s, true)
	if not view then return nil end
	local names, seen, ready = {}, {}, false
	local function add(n)
		if not seen[n] then
			seen[n] = true
			names[#names + 1] = n
		end
	end
	local C = ns.Compat
	for _, goal in ipairs(view.goals or {}) do
		local q = goal.quest
		if q and not released[q] then
			if goal.oi and goal.status == "done" then
				for _, w in ipairs(Party.Waiting(goal) or {}) do add(w.name) end
			elseif goal.t == "turnin" and goal.status ~= "done" and goal.status ~= "skipped" and C.IsOnQuest(q) and C.IsQuestReadyForTurnIn(q) then
				local who, any = notDoneWith(q)
				for _, n in ipairs(who) do add(n) end
				if any and #who == 0 then ready = true end
			end
		end
	end
	table.sort(names)
	return names, ready and #names == 0
end





local WATCH = 5
local watchTicker, watchSig
local function holdSignature()
	local parts, now = {}, GetTime()
	for key in pairs(members) do
		if farAway(units[key]) then parts[#parts + 1] = key end
	end
	for key, g in pairs(gone) do
		if now - g.at < GONE_GRACE then parts[#parts + 1] = key .. "~" end
	end
	table.sort(parts)
	return concat(parts, ",")
end
local function watch()
	local sig = holdSignature()
	if sig ~= watchSig then
		watchSig = sig
		progressChanged()
	end
end







local pushed = {}
local PUSH_WINDOW = 10
local pushQuest, pushAt, pushPatterns

local BLOCKS = { done = true, invalid = true, low = true, class = true, race = true }
local PUSH_ERRORS = {
	ERR_QUEST_PUSH_ALREADY_DONE_S = "done", ERR_QUEST_PUSH_LOG_FULL_S = "full", ERR_QUEST_PUSH_INVALID_S = "invalid",
	ERR_QUEST_PUSH_TOO_FAR_S = "far", ERR_QUEST_PUSH_ONQUEST_S = "on", ERR_QUEST_PUSH_LOW_LEVEL_S = "low",
	ERR_QUEST_PUSH_CLASS_S = "class", ERR_QUEST_PUSH_RACE_S = "race",
}

local function reasonText(why)
	if why == "done" then return L["already done"] end
	if why == "full" then return L["quest log full"] end
	if why == "invalid" then return L["can't take it"] end
	if why == "far" then return L["too far to share"] end
	if why == "low" then return L["level too low"] end
	if why == "class" then return L["another class"] end
	if why == "race" then return L["another race"] end
	return nil
end


local function patternOf(fmt)
	local p = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	p = p:gsub("%%%%s", "(.+)")
	return "^" .. p .. "$"
end



local function onSystem(_, text)
	if not pushQuest or type(text) ~= "string" or ns.Compat.IsSecret(text) then return end
	if not pushPatterns then
		pushPatterns = {}
		for global, why in pairs(PUSH_ERRORS) do
			local fmt = _G[global]
			if type(fmt) == "string" and fmt:find("%s", 1, true) then pushPatterns[#pushPatterns + 1] = { patternOf(fmt), why } end
		end
	end
	for _, p in ipairs(pushPatterns) do
		local who = text:match(p[1])
		if who then
			who = who:match("^[^%-]+") or who
			local said = pushed[pushQuest] or {}
			pushed[pushQuest] = said
			said[who] = p[2] ~= "on" and p[2] or nil
			progressChanged()
			return
		end
	end
end





function Party.Share(q)
	if not ns.Compat.ShareQuest(q) then return false end
	local said = pushed[q]
	if said then
		for name, why in pairs(said) do
			if not BLOCKS[why] then said[name] = nil end
		end
	end
	pushQuest, pushAt = q, GetTime()
	ns.RegisterEvent("CHAT_MSG_SYSTEM", onSystem)
	if C_Timer then
		ns.After(PUSH_WINDOW, function()
			if pushAt and GetTime() - pushAt >= PUSH_WINDOW - 0.05 then
				pushQuest, pushAt = nil, nil
				ns.UnregisterEvent("CHAT_MSG_SYSTEM", onSystem)
			end
		end)
	end
	return true
end




function Party.UnitInfo(unit, key)
	local m = key and (members[key] or (gone[key] and gone[key].m))
	local u = m and m.unit
	local level = u and u.level
	if not level and unit and UnitLevel then
		level = UnitLevel(unit)
		if type(level) ~= "number" or level <= 0 then level = nil end
	end
	local class, race
	if unit and UnitClass then class = select(2, UnitClass(unit)) end
	if not class and u and u.class and GetClassInfo then
		local _, file = GetClassInfo(u.class)
		class = file
	end
	if unit and UnitRace then race = select(2, UnitRace(unit)) end
	if not race and u and u.race and C_CreatureInfo and C_CreatureInfo.GetRaceInfo then
		local info = C_CreatureInfo.GetRaceInfo(u.race)
		race = info and info.clientFileString
	end
	return { level = level, xp = u and u.xp, class = class, race = race }
end






local function whyNot(unit, key, name, q)
	local said = pushed[q] and pushed[q][name]
	if said then return reasonText(said), BLOCKS[said] or false, said end
	local m = key and members[key]
	if m and m.done and m.done[q] then return L["already done"], true, "done" end
	local Q = ns.QuestDB
	local r = Q and Q.IsLoaded and Q.IsLoaded() and Q.GetQuest and Q.GetQuest(q)
	if not r then return nil, false end
	local info = Party.UnitInfo(unit, key)
	local ctx = Q.PlayerContext({ level = info.level or 1, race = info.race, class = info.class })
	local band = bit and bit.band
	if band and r.classes and r.classes > 0 and ctx.classBit and band(r.classes, ctx.classBit) == 0 then return L["another class"], true, "class" end
	if band and r.races and r.races > 0 and ctx.raceBit and band(r.races, ctx.raceBit) == 0 then return L["another race"], true, "race" end
	if r.minLevel and info.level and info.level < r.minLevel then return L["level %d, needs %d"]:format(info.level, r.minLevel), true, "low" end
	return nil, false
end






function Party.Lacking(q)
	local out = {}
	local check = C_QuestLog and C_QuestLog.IsUnitOnQuest
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, n do
		local unit = "party" .. i
		local key, name = memberKey(unit)
		if key and spoken[key] and not (UnitIsConnected and not UnitIsConnected(unit)) then


			local m = members[key]
			local on = (m and m.quests[q] ~= nil) or nil
			if not on and check then on = check(unit, q) end
			if on == nil and m then on = false end
			if on == false then
				local why, blocked, kind = whyNot(unit, key, name, q)
				out[#out + 1] = { name = name, unit = unit, key = key, why = why, blocked = blocked, kind = kind }
			end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end


function Party.Missing(q)
	local out = {}
	for i, e in ipairs(Party.Lacking(q)) do out[i] = e.name end
	return out
end





function Party.ShareFor(goal)
	if type(goal) ~= "table" or not goal.quest or not goal.oi or goal.status == "skipped" then return nil end
	if not ns.Get("party.show") or not grouped() or not ns.Compat.IsOnQuest(goal.quest) then return nil end
	local QL = C_QuestLog
	if not (QL and QL.SetSelectedQuest and QuestLogPushQuest) then return nil end
	if QL.IsPushableQuest and not QL.IsPushableQuest(goal.quest) then return nil end
	local out = {}
	for _, e in ipairs(Party.Lacking(goal.quest)) do
		if not e.blocked then out[#out + 1] = e.name end
	end
	return #out > 0 and out or nil
end





local prefixed = false
local wasShare, wasShow, wasWait
local liveOn = false

local function want(event, on, fn)
	if on then ns.RegisterEvent(event, fn) else ns.UnregisterEvent(event, fn) end
end

local function onZone() progressChanged() end




wantLive = function()
	local share, show = ns.Get("party.share") and true or false, ns.Get("party.show") and true or false
	local on = (share or show) and grouped() or false
	want("UNIT_CONNECTION", on, onConnection)
	want("QUEST_LOG_UPDATE", on and share, onLog)

	want("CHAT_MSG_ADDON", on, onAddonMessage)
	want("UNIT_QUEST_LOG_CHANGED", on and show, onUnitQuestLog)
	want("PLAYER_XP_UPDATE", on and share, onUnit)
	want("PLAYER_LEVEL_UP", on and share, onUnit)
	want("ZONE_CHANGED_NEW_AREA", on and show, onZone)
	local watching = on and show and ns.Get("party.waitForGroup") and true or false
	if watching and not watchTicker and C_Timer and C_Timer.NewTicker then
		watchSig = holdSignature()
		watchTicker = ns.NewTicker(WATCH, watch)
	elseif not watching and watchTicker then
		watchTicker:Cancel()
		watchTicker = nil
	end
	if on ~= liveOn then
		liveOn = on
		ns.Fire("PARTY_LIVE", on)
	end
end


function Party.IsLive() return liveOn end




function Party.Debug()
	local C, out = ns.Compat, {}
	local function add(s) out[#out + 1] = s end
	local registered = C_ChatInfo and C_ChatInfo.IsAddonMessagePrefixRegistered and C_ChatInfo.IsAddonMessagePrefixRegistered(Party.PREFIX)
	add(("version %s; prefix %s registered %s (result %s)"):format(tostring(ns.version), Party.PREFIX, tostring(registered), tostring(diag.prefixResult)))
	add(("grouped %s, raid %s, live %s, share %s, show %s, panel %s"):format(tostring(grouped()), tostring(IsInRaid and IsInRaid() or false),
		tostring(liveOn), tostring(ns.Get("party.share")), tostring(ns.Get("party.show")), tostring(ns.Get("party.panel"))))
	add(("sent %d, last %s result %s; received %d, from party members %d, last sender %s"):format(diag.sends, tostring(diag.lastSend),
		tostring(diag.lastResult), diag.heard, diag.matched, tostring(diag.lastSender)))
	local me = C.UnitFullName("player")
	add(("you %s"):format(tostring(me)))
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, n do
		local key = memberKey("party" .. i)
		add(("party%d %s: in roster %s, spoke Nolvus %s"):format(i, key == false and "(secret)" or tostring(key),
			tostring(key and roster[key] ~= nil or false), tostring(key and spoken[key] or false)))
	end
	return out
end





function Party.Apply()
	local share, show = ns.Get("party.share") and true or false, ns.Get("party.show") and true or false
	local wait = ns.Get("party.waitForGroup") and true or false
	local any = share or show

	if wasShare == nil and share and grouped() then shared = true end
	want("GROUP_ROSTER_UPDATE", any, onRoster)
	want("GROUP_LEFT", any, forgetAll)
	wantLive()
	local turnedOff = wasShare and not share
	local turnedOn = (wasShare == false and share) or (wasShow == false and show)
	local waitChanged = wasWait ~= nil and wasWait ~= wait
	wasShare, wasShow, wasWait = share, show, wait
	if turnedOff then
		if grouped() and shared then send(Party.Encode({}, true)) end
		lastSent, owed, shared, unitSent, doneSent = {}, nil, false, nil, nil
	end
	if not any then return forgetAll() end
	if not show and next(members) then
		members, gone = {}, {}
		progressChanged()
	end
	if waitChanged then progressChanged() end
	if not prefixed and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		prefixed = true
		diag.prefixResult = C_ChatInfo.RegisterAddonMessagePrefix(Party.PREFIX)
	end
	if turnedOn and grouped() then
		lastSent = {}
		scheduleSnapshot(true)
	end
	readRoster()
end

ns.OnLogin(Party.Apply)
ns.On("SETTING_CHANGED", function(path)
	if type(path) == "string" and (path == "" or path == "party" or path:sub(1, 6) == "party.") and ns.IsLoggedIn() then
		Party.Apply()
	end
end)

for _, msg in ipairs({ "STEP_CHANGED", "STEP_UPDATED", "GUIDE_CHANGED" }) do ns.On(msg, onStep) end















function Party.Line(goal, noMissing)
	if type(goal) ~= "table" or not goal.quest or goal.status == "skipped" then return nil end
	if not ns.Get("party.show") or not grouped() then return nil end
	local q, C = goal.quest, ns.Compat
	if goal.t == "turnin" then
		if goal.status == "done" or released[q] or not waits() or not C.IsOnQuest(q) or not C.IsQuestReadyForTurnIn(q) then return nil end
		local who, any = notDoneWith(q)
		if #who > 0 then return L["Waiting on %s"]:format(concat(who, ", ")) end
		return any and L["Everyone's ready"] or nil
	end
	if not goal.oi then return nil end
	local parts, line = {}, ns.Engine.ObjectiveLine(goal)
	local what = type(goal.subject) == "string" and goal.subject ~= "" and goal.subject or nil
	local waited = {}
	if goal.status == "done" then
		for _, w in ipairs(Party.Waiting(goal) or {}) do
			waited[w.name] = true
			local n = w.cur .. "/" .. w.max
			parts[#parts + 1] = L["Waiting on %s: %s"]:format(w.name, what and (n .. " " .. what) or n)
		end
	end
	for _, m in ipairs(Party.Members()) do
		local counts = m.quests[q]
		local c = counts and line and counts[line]
		if c and not waited[m.name] then
			if c[1] >= c[2] then
				parts[#parts + 1] = L["%s done"]:format(m.name)
			elseif goal.t == "collect" and what then
				parts[#parts + 1] = L["%s still needs %d %s"]:format(m.name, c[2] - c[1], what)
			else
				parts[#parts + 1] = m.name .. " " .. c[1] .. "/" .. c[2]
			end
		end
	end
	if not noMissing and C.IsOnQuest(q) then
		local lacking = Party.Lacking(q)
		local named = {}
		for _, e in ipairs(lacking) do
			if e.kind ~= "class" and e.kind ~= "race" then
				named[#named + 1] = e.why and L["%s (%s)"]:format(e.name, e.why) or e.name
			end
		end
		if #named > 0 then
			parts[#parts + 1] = L["Not on this quest: %s"]:format(concat(named, ", "))
		end
	end
	if #parts == 0 then return nil end
	return concat(parts, DOT)
end




local function theirStep(m, g, mine)
	local at = m.at
	if at and at.guide == g.id then
		local i = Party.StepAt(g, at.key)
		if i then return i end
	end
	local p = m.pos
	if p and p.step and p.guide == g.id and p.packVersion == mine.packVersion then return p.step end
	return nil
end


local function whoOf(m) return memberWho(m.key) end


local function workOf(goal)
	local q = type(goal) == "table" and goal.quest
	return q and ((goal.t or "") .. ":" .. q .. ":" .. (goal.oi or "")) or nil
end




local function sameWork(m, g, theirs, open)
	if not next(open) then return false end
	local step = theirs and g.steps[theirs]
	if not step then
		local at, G = m.at, ns.Guides
		local tg = at and at.guide and G and G.Get and G.Get(at.guide)
		local i = tg and Party.StepAt(tg, at.key)
		step = i and tg.steps[i]
	end
	for _, goal in ipairs(step and step.goals or {}) do
		local w = workOf(goal)
		if w and open[w] then return true end
	end
	return false
end

























function Party.StepLine(paneled)
	if not ns.Get("party.show") or not grouped() then return nil end
	local mine = Party.MyPos()
	local E = ns.Engine
	local g = mine and mine.step and E.GetGuide and E.GetGuide()
	local parts, list, with, open, marks, who = {}, Party.Members(), {}, {}, {}, {}
	local view = g and E.GetStepView(mine.step, true)
	for _, goal in ipairs(view and view.goals or {}) do
		local w = goal.status ~= "done" and goal.status ~= "skipped" and workOf(goal)
		if w then open[w] = true end
	end
	for _, m in ipairs(list) do
		who[#who + 1] = m.name
		local p = m.pos
		local theirs = g and theirStep(m, g, mine)
		local d = theirs and Party.SharedSteps(g, mine.step, theirs, whoOf(m))
		if d == 0 or (g and sameWork(m, g, theirs, open)) then
			with[#with + 1] = m.name
		elseif d == 1 then
			parts[#parts + 1] = L["%s: 1 step ahead"]:format(m.name)
			marks["ahead:" .. m.name] = true
		elseif d and d > 1 then
			parts[#parts + 1] = L["%s: %d steps ahead"]:format(m.name, d)
			marks["ahead:" .. m.name] = true
		elseif d == -1 then
			parts[#parts + 1] = L["%s: 1 step behind"]:format(m.name)
			marks["behind:" .. m.name] = true
		elseif d and d < -1 then
			parts[#parts + 1] = L["%s: %d steps behind"]:format(m.name, -d)
			marks["behind:" .. m.name] = true
		elseif p and p.guide ~= (mine and mine.guide) then
			parts[#parts + 1] = L["%s: other guide"]:format(m.name)
			marks["other:" .. m.name] = true
		end
	end
	if #with > 0 then table.insert(parts, 1, L["With %s"]:format(concat(with, ", "))) end
	local names, ready = Party.StepWait()
	local holding = names ~= nil and #names > 0
	local state = { who = concat(who, "|"), marks = marks }
	if holding then
		for _, n in ipairs(names) do marks["wait:" .. n] = true end
		parts[#parts + 1] = L["Waiting on %s"]:format(concat(names, ", "))
		if paneled then return parts[#parts], true, state end
	elseif paneled then
		return nil
	elseif ready then
		parts[#parts + 1] = L["Everyone's ready"]
	elseif mine and mine.step then
		local view = ns.Engine.GetStepView(mine.step, true)
		local still, seen = {}, {}
		for _, goal in ipairs(view and view.goals or {}) do
			local q = goal.quest
			if q and goal.oi and goal.status == "done" then
				local line = ns.Engine.ObjectiveLine(goal)
				for _, m in ipairs(list) do
					local c = line and m.quests[q] and m.quests[q][line]
					if c and c[1] < c[2] and not seen[m.name] then
						seen[m.name] = true
						still[#still + 1] = m.name
					end
				end
			end
		end
		if #still > 0 then parts[#parts + 1] = L["Still at it: %s"]:format(concat(still, ", ")) end
	end
	if #parts == 0 then return nil end
	return concat(parts, DOT), holding, state
end







local function stepNeeds(m, view)
	local out = {}
	for _, goal in ipairs(view and view.goals or {}) do
		local counts = goal.quest and goal.oi and goal.status ~= "skipped" and m.quests[goal.quest]
		local line = counts and ns.Engine.ObjectiveLine(goal)
		local c = line and counts[line]
		if c and c[1] < c[2] then out[#out + 1] = { what = goal.subject or goal.text or "", cur = c[1], max = c[2] } end
	end
	return out
end






function Party.Roster()
	local out = {}
	if not grouped() then return out end
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local live = E and E.GetLiveStep and E.GetLiveStep()
	local view = live and E.GetStepView(live, true)
	local mine = Party.MyPos() or {}
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, n do
		local unit = "party" .. i
		local key, name = memberKey(unit)
		if key and spoken[key] then
			local m = ns.Get("party.show") and (members[key] or (gone[key] and gone[key].m)) or nil
			local info = Party.UnitInfo(unit, key)
			local row = {
				name = name, unit = unit, class = info.class, level = info.level, xp = info.xp, nolvusquests = true,
				offline = (UnitIsConnected and not UnitIsConnected(unit)) and true or false,
				dead = (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)) and true or false,
				far = farAway(unit),
			}
			if m then
				local p = m.pos
				if p and g and p.guide == g.id then
					local s = theirStep(m, g, mine) or (not m.at and p.step) or nil
					local st = s and g.steps and g.steps[s]
					row.step = st and st.title or (s and L["Step %d"]:format(E.StepNumberOf and (E.StepNumberOf(g, s)) or s)) or nil
				elseif p then
					row.otherGuide = true
				end
				row.needs = stepNeeds(m, view)

				local r = m.rest
				if r and r.left == true then
					row.rest = true
				elseif r then
					local left = r.left - (GetTime() - r.at)
					row.rest = left > 0 and left or nil
				end
			end
			out[#out + 1] = row
		end
	end
	return out
end








local FOLLOW = 3
local follow
local function stopFollow()
	if follow and follow.ticker then follow.ticker:Cancel() end
	follow = nil
end



local function unitOfMember(key)
	local n = GetNumSubgroupMembers and GetNumSubgroupMembers() or 0
	for i = 1, n do
		local unit = "party" .. i
		if memberKey(unit) == key then return unit end
	end
	return nil
end

local function followTick()
	local Nav = ns.Nav
	if not follow or Nav.GetTarget() ~= follow.target then return stopFollow() end
	local unit = follow.key and unitOfMember(follow.key)
	local map, x, y
	if unit and not (UnitIsConnected and not UnitIsConnected(unit)) then map, x, y = ns.Compat.GetUnitMapPosition(unit) end
	if not map then
		stopFollow()
		if not Nav.EndTrip() then Nav.ReleaseTarget() end
		return
	end
	local t = follow.target
	if map ~= t.map or math.abs(x - t.x) + math.abs(y - t.y) > 0.5 then Nav.MoveTarget(t, map, x, y) end
end

function Party.PointAt(unit)
	local Nav = ns.Nav
	local map, x, y = ns.Compat.GetUnitMapPosition(unit)
	if not (map and Nav and Nav.SetTarget) then return false end
	local key, name = memberKey(unit)
	stopFollow()
	local target = Nav.SetTarget(map, x, y, name and L["Party: %s"]:format(name) or L["Party"])
	if not target then return false end
	Nav.StartTrip(target, name, L["Party"])
	follow = { key = key, target = target }
	if C_Timer and C_Timer.NewTicker then follow.ticker = ns.NewTicker(FOLLOW, followTick) end
	return true
end








local function youNeed(itemID, q, line)
	local Q = ns.QuestDB
	local mine = Q and Q.ObjectivesForItem and Q.ObjectivesForItem(itemID)
	for _, o in ipairs(mine or {}) do
		if not o.done then return true end
	end
	if q and line and ns.Compat.IsOnQuest(q) then
		local o = (ns.Compat.GetQuestObjectives(q) or {})[line]
		if o and o.numFulfilled < o.numRequired then return true end
	end
	return false
end






function Party.ItemNeeds(itemID)
	local out = {}
	if not itemID or not (ns.Get("party.show") and ns.Get("party.lootNeeds") and grouped()) or not next(members) then return out end
	local E = ns.Engine
	local g = E and E.GetGuide and E.GetGuide()
	local lines = {}
	for _, step in ipairs(g and g.steps or {}) do
		for _, goal in ipairs(step.goals or {}) do
			if goal.t == "collect" and goal.item == itemID and goal.quest and goal.oi and lines[goal.quest] == nil then
				lines[goal.quest] = E.ObjectiveLine(goal) or false
			end
		end
	end
	local Q = ns.QuestDB
	local qdb = Q and Q.IsLoaded and Q.IsLoaded() and Q.GetQuest
	if youNeed(itemID) then return out end
	for key, m in pairs(members) do
		for q, counts in pairs(m.quests) do
			local line = lines[q]
			if line == nil and qdb then
				local r = Q.GetQuest(q)
				if r and #r.objectives == #counts then
					for i, o in ipairs(r.objectives) do
						if o.kind == "item" and o.id == itemID then
							line = i
							break
						end
					end
				end
			end
			local c = line and counts[line]
			if c and c[1] < c[2] then
				if youNeed(itemID, q, line) then return {} end
				out[#out + 1] = { name = m.name, unit = units[key], need = c[2] - c[1] }
				break
			end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end



function Party.NeedText(e)
	local sex = e.unit and UnitSex and UnitSex(e.unit)
	if sex == 3 then return L["For %s: she still needs %d"]:format(e.name, e.need) end
	if sex == 2 then return L["For %s: he still needs %d"]:format(e.name, e.need) end
	return L["For %s: still needs %d"]:format(e.name, e.need)
end

