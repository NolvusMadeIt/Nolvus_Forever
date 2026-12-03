




































































local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Theme = ns.Theme

local Timed = {}
ns.Timed = Timed

ns.RegisterDefaults("qol", {
	questTimerAlerts = true,
})

Timed.ALERTS = { 300, 60 }
Timed.WARN, Timed.DANGER = 120, 60
Timed.READ_EVERY = 5
Timed.ICON = "hourglass"

local GetTime, floor, format, pairs, ipairs, type = GetTime, math.floor, string.format, pairs, ipairs, type

local reading = {}
local deadline = {}
local prevLeft = {}
local way = {}
local hintAt = {}
local off = {}
local muted = {}
local pull = {}
local ticker, lastRead = nil, nil

function Timed.Left(q)
	local d = q and deadline[q]
	if not d then return nil end
	local left = d - GetTime()
	return left > 0 and left or 0
end

function Timed.Clock(secs)
	secs = floor((secs or 0) + 0.5)
	if secs >= 3600 then return format("%d:%02d:%02d", floor(secs / 3600), floor(secs / 60) % 60, secs % 60) end
	return format("%d:%02d", floor(secs / 60), secs % 60)
end


local function duration(secs)
	local m = math.ceil((secs or 0) / 60)
	if m < 60 then return format(L["%d min"], m < 1 and 1 or m) end
	if m % 60 == 0 then return format(L["%d h"], m / 60) end
	return format(L["%d h %d min"], floor(m / 60), m % 60)
end



local function open(goal)
	return type(goal) == "table" and goal.status ~= "done" and goal.status ~= "skipped" and goal.status ~= "na" and not goal.lost
end


local function glass(role)
	local r, g, b = Theme.Color(role)
	return format("|T%s:0:0:0:0:128:128:0:128:0:128:%d:%d:%d|t", Theme.Media(Timed.ICON), floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

function Timed.Countdown(q)
	local left = Timed.Left(q)
	if not left or (ns.Compat and ns.Compat.IsQuestFailed and ns.Compat.IsQuestFailed(q)) then return nil end
	local role = left < Timed.DANGER and "danger" or left < Timed.WARN and "warning" or "text"
	return glass(role) .. " |c" .. Theme.Hex(role) .. format(L["%s left"], Timed.Clock(left)) .. "|r"
end

function Timed.Soonest()
	local best, bestAt
	for q, d in pairs(deadline) do
		if not bestAt or d < bestAt then best, bestAt = q, d end
	end
	return best
end

local function byDeadline(a, b) return deadline[a] < deadline[b] end

function Timed.Running(out)
	out = out or {}
	for i = #out, 1, -1 do out[i] = nil end
	for q in pairs(deadline) do out[#out + 1] = q end
	table.sort(out, byDeadline)
	return out
end

function Timed.Way(q)
	local w = q and way[q]
	return w and w.secs or nil
end

function Timed.Pulling()
	local best, bestAt
	for q in pairs(pull) do
		local d = deadline[q]
		if d and (not bestAt or d < bestAt) then best, bestAt = q, d end
	end
	return best
end

function Timed.Pulled(q)
	local p = q and pull[q]
	if not p then return nil end
	return p[1], p[2]
end

function Timed.Badge(goal)
	if not open(goal) then return nil end
	return Timed.Countdown(goal.quest)
end

function Timed.LimitText(goal)
	if not (open(goal) and goal.t == "accept" and type(goal.limit) == "number" and goal.limit > 0) or Timed.Left(goal.quest) then return nil end
	return glass("textDim") .. " " .. format(L["Timed: %s once accepted"], duration(goal.limit))
end

function Timed.Hint(goal)
	if not open(goal) then return nil end
	local q = goal.quest
	local left, w = Timed.Left(q), way[q]
	if not (left and w and w.secs > left and hintAt[q] == goal.index) then return nil end
	return "|c" .. Theme.Hex("danger") .. format(L["The way to %s takes about %s, longer than the time left"], w.name, duration(w.secs)) .. "|r"
end





local function title(q)
	local C = ns.Compat
	return ns.Quoted((C and C.GetQuestTitle and C.GetQuestTitle(q)) or ("#" .. q))
end

local function alert(text)
	if not ns.Get("qol.questTimerAlerts") then return end
	ns.Print(text)
	if SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(ns.PlaySound, SOUNDKIT.RAID_WARNING, "Master") end
end

local function passed(q, mark)
	if mark >= 120 then
		alert(format(L["%s: %d minutes left"], title(q), floor(mark / 60)))
	else
		alert(format(L["%s: 1 minute left"], title(q)))
	end
end







local function turninOf(E, guide, q, anyPlace)
	for i = E.GetLiveStep() or 1, #guide.steps do
		for g, goal in ipairs(guide.steps[i].goals) do
			if goal.t == "turnin" and goal.quest == q and (anyPlace or (goal.map and goal.x and goal.y)) and E.Applies(i, g) then return goal end
		end
	end
	return nil
end







local function offPlace(q, nav)
	local o = off[q]
	if o == nil then
		local Codex, Lk, C = ns.Codex, ns.Lookup, ns.Compat
		local rec = Codex and Codex.Quest and Codex.Quest(q)
		if not rec then
			if Codex and Codex.IsLoaded and Codex.IsLoaded() then off[q] = false end
			return
		end
		local e = Lk and Lk.QuestEnd and Lk.QuestEnd(rec["end"], ns.PlayerPoint and ns.PlayerPoint() or nil, nil, true)
		local s = e and e.spawn
		if not (s and s.map and s.x and s.y) then
			off[q] = false
			return
		end
		local z = s.z
		if z == nil and Lk.SpawnZ then z = Lk.SpawnZ(e.npc and "npc" or "object", e.npc or e.object, s) end
		o = { name = e.name or "", map = s.map, x = s.x, y = s.y, f = s.f, z = z, zone = C and C.MapName and C.MapName(s.map) or "" }
		off[q] = o
	end
	if not (o and nav and nav.EstimateTravel) then return end
	local ok, secs, busy = pcall(nav.EstimateTravel, nil, { map = o.map, x = o.x, y = o.y, f = o.f }, true)
	if ok and type(secs) == "number" then
		o.secs = secs
	elseif not (ok and busy == "busy") then
		o.secs = nil
	end
end



local function hintGoal(guide, shown, q)
	local step = shown and guide.steps[shown]
	if not step then return nil end
	local last
	for g, goal in ipairs(step.goals) do
		if goal.quest == q then
			if goal.t == "turnin" then return g end
			last = g
		end
	end
	return last
end



local function pulls(E, q)
	local C, w, left = ns.Compat, way[q], Timed.Left(q)
	if muted[q] or not (w and left and w.secs <= left and E.RouteSeconds) then return nil end
	if not (C and C.IsQuestReadyForTurnIn and C.IsQuestReadyForTurnIn(q)) or (C.IsQuestFailed and C.IsQuestFailed(q)) then return nil end
	local secs, s, g = E.RouteSeconds(q)
	if not (secs and secs > left) then return nil end
	return s, g
end

local function measure()
	local E, nav = ns.Engine, ns.Nav
	local guide = E and E.GetGuide and E.GetGuide()
	local was = next(pull) ~= nil and Timed.Pulling()
	for q in pairs(way) do
		if not deadline[q] then way[q] = nil end
	end
	for q in pairs(off) do
		if not deadline[q] then off[q], muted[q] = nil, nil end
	end
	for q in pairs(hintAt) do hintAt[q] = nil end
	for q in pairs(pull) do pull[q] = nil end
	for q in pairs(muted) do
		if not deadline[q] then muted[q] = nil end
	end
	if not (guide and E.GetLiveStep and E.GetLiveStep()) then
		for q in pairs(off) do off[q] = nil end
		if was then ns.Fire("TIMED_PULL") end
		return
	end
	local shown = E.GetStepIndex and E.GetStepIndex()
	for q in pairs(deadline) do
		hintAt[q] = hintGoal(guide, shown, q)
		if not turninOf(E, guide, q, true) then
			way[q] = nil
			offPlace(q, nav)
		else
			off[q] = nil
			local goal = nav and nav.EstimateTravel and turninOf(E, guide, q)
			if goal then
				local ok, secs, busy = pcall(nav.EstimateTravel, nil, { map = goal.map, x = goal.x, y = goal.y, f = goal.f }, true)
				if ok and type(secs) == "number" then
					way[q] = { secs = secs, name = (goal.npc and ns.Names and ns.Names.Npc and ns.Names.Npc(goal.npc)) or goal.npcName or "" }
				elseif not (ok and busy == "busy") then
					way[q] = nil
				end
				local s, g = pulls(E, q)
				if s then pull[q] = { s, g } end
			else
				way[q] = nil
			end
		end
	end
	local now = next(pull) ~= nil and Timed.Pulling()
	if now ~= was then ns.Fire("TIMED_PULL") end
end





function Timed.OffRoute(out)
	out = out or {}
	for i = #out, 1, -1 do out[i] = nil end
	local C = ns.Compat
	for q, o in pairs(off) do
		if o and deadline[q] and not muted[q] and not (C and C.IsQuestFailed and C.IsQuestFailed(q)) then out[#out + 1] = q end
	end

	for q in pairs(pull) do
		if deadline[q] and not muted[q] then out[#out + 1] = q end
	end
	table.sort(out, byDeadline)
	return out
end

function Timed.OffText(q)
	local o, countdown = off[q], Timed.Countdown(q)
	local w = pull[q] and way[q]
	if not ((o or w) and countdown) then return nil end
	local C = ns.Compat
	local name = (C and C.GetQuestTitle and C.GetQuestTitle(q)) or ("#" .. q)
	if w then


		return name .. " " .. countdown, format(L["%s %s · go now, the route gets there too late"], w.name, Theme.Approx() .. duration(w.secs))
	end
	local place = o.zone ~= "" and o.zone or o.name
	local sub
	if o.secs then

		sub = format(L["%s %s · this guide doesn't go there"], place, Theme.Approx() .. duration(o.secs))

		if o.secs > (Timed.Left(q) or 0) then sub = "|c" .. Theme.Hex("danger") .. sub .. "|r" end
	else
		sub = format(L["%s · this guide doesn't go there"], place)
	end

	return name .. " " .. countdown, sub
end

function Timed.AimOff(q)

	if q and pull[q] then
		ns.Fire("TIMED_PULL")
		return true
	end
	local o, nav = off[q], ns.Nav
	if not (o and nav and nav.SetTarget) then return false end
	local C = ns.Compat
	local label = o.name ~= "" and o.name or (C and C.GetQuestTitle and C.GetQuestTitle(q)) or nil
	return nav.SetTarget(o.map, o.x, o.y, label, o.f, nil, o.z) and true or false
end

function Timed.MuteOff(q)
	if not (q and (off[q] or pull[q])) then return false end
	muted[q] = true

	if pull[q] then
		pull[q] = nil
		ns.Fire("TIMED_PULL")
	end
	return true
end





local tick




local function limitOf(q)
	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	if guide then
		for _, step in ipairs(guide.steps) do
			for _, goal in ipairs(step.goals) do
				if goal.t == "accept" and goal.quest == q and type(goal.limit) == "number" and goal.limit > 0 then return goal.limit end
			end
		end
	end
	local Q = ns.QuestDB
	local limit = Q and Q.TimeLimit and Q.TimeLimit(q)
	return type(limit) == "number" and limit > 0 and limit or nil
end









Timed.GRACE = 30
local function accepts()
	local st = ns.CharState()
	if type(st.timedAccepts) ~= "table" then st.timedAccepts = {} end
	return st.timedAccepts
end

local function fromData(C, QL)
	local list, now = accepts(), GetServerTime()
	for q, rec in pairs(list) do
		local left = type(rec) == "table" and type(rec.at) == "number" and type(rec.limit) == "number" and rec.limit - (now - rec.at)
		if not left or (not C.IsOnQuest(q) and now - rec.at > 5) or (QL and QL.IsFailed and QL.IsFailed(q)) or left < -Timed.GRACE then
			list[q] = nil
		elseif reading[q] == nil and C.IsOnQuest(q) then
			reading[q] = left > 0 and left or 0
		end
	end
end

local function read()
	local C = ns.Compat
	if not (C and C.QuestTimers) then return end
	lastRead = GetTime()
	C.QuestTimers(reading)
	local QL = C_QuestLog
	fromData(C, QL)
	for q in pairs(deadline) do
		if not reading[q] then

			local failed = QL and QL.IsFailed and QL.IsFailed(q)
			if failed == nil and deadline[q] <= lastRead then failed = C.IsOnQuest(q) end
			if failed then alert(format(L["%s failed: its time ran out. Abandon it in the quest log and take it again."], title(q))) end
			deadline[q], prevLeft[q], way[q], off[q], muted[q] = nil, nil, nil, nil, nil
		end
	end
	for q, left in pairs(reading) do
		local d = lastRead + left
		if not deadline[q] or d < deadline[q] then deadline[q] = d end
	end
	if next(deadline) and not ticker then ticker = ns.NewTicker(1, tick) end
end



local lastMeasure
local function measureDue(now)
	if not next(deadline) then return end
	if now or not lastMeasure or GetTime() - lastMeasure >= Timed.READ_EVERY then
		lastMeasure = GetTime()
		measure()
	end
end

tick = function()
	if not lastRead or GetTime() - lastRead >= Timed.READ_EVERY then read() end
	if not next(deadline) then
		if ticker then ticker:Cancel() end
		ticker = nil

		ns.Fire("QUEST_TIMER")
		return
	end
	measureDue()
	for q in pairs(deadline) do
		local left = Timed.Left(q)
		local prev = prevLeft[q]
		if prev then
			for _, mark in ipairs(Timed.ALERTS) do
				if prev > mark and left <= mark then passed(q, mark) end
			end
		end
		prevLeft[q] = left
	end
	ns.Fire("QUEST_TIMER")
end

function Timed.Update()
	local had = next(deadline) ~= nil
	read()
	if had or next(deadline) then tick() end
end


ns.On("STEP_CHANGED", function() measureDue(true) end)




ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = type(b) == "number" and b > 0 and b or a
	if type(q) == "number" then
		deadline[q], prevLeft[q], off[q], muted[q] = nil, nil, nil, nil
		local limit = limitOf(q)
		accepts()[q] = limit and { at = GetServerTime(), limit = limit } or nil
	end
	lastMeasure = nil
	Timed.Update()
end)
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_REMOVED", "PLAYER_ENTERING_WORLD" }) do
	ns.RegisterEvent(event, function() Timed.Update() end)
end
