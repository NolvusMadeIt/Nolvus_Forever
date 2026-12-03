-- Nolvus Guides: helpers for Blizzard's quest tracker, through the game's own API only:
-- quest colours (a CVar), super-tracking the step's quest and matching the watch list.
-- 3.0.60: nothing here adds to, hooks or lays out the Objective Tracker any more. The old
-- "Guides" block was a module created from addon code and put into the tracker's container
-- (ObjectiveTrackerManager:SetModuleContainer), so the container's module list held an
-- addon-made entry; every tracker Update then ran tainted, and the Scenario module's
-- ShouldShowMawBuffs -> GetAuraDataByIndex and Edit Mode's anchor callbacks failed on it.
local _, NG = ...

local lastSuper, watchQueued

local function guideView()
	return NG.guide
end

local function progress()
	local g = guideView()
	if not (g and g.steps) then return 0, 0, 0 end
	local current = g.current or 1
	local listed, at = 0, 0
	for i, step in ipairs(g.steps) do
		if not step.hidden then
			listed = listed + 1
			if i <= current then at = at + 1 end
		end
	end
	local pct = listed > 0 and math.floor((at / listed) * 100 + 0.5) or 0
	return at, listed, pct
end

local function stepQuestIDs(index)
	if NG.StepQuestIDs then return NG:StepQuestIDs(index) end
	return {}
end

local function firstLogQuest(ids)
	for _, qid in ipairs(ids) do
		if C_QuestLog.GetLogIndexForQuestID(qid) then return qid end
	end
end

local function applyColorCVar()
	if not SetCVar then return end
	SetCVar("showQuestDifficultyColor", NG:Get("colorCodeQuest") and "1" or "0")
end

local function applySuperTrack()
	if not NG:Get("autoSuperTrack") then
		lastSuper = nil
		return
	end
	-- A user map pin (or corpse) is the current target, or the in-world label already
	-- super-tracks that target as a user waypoint: don't also mark the guide quest.
	if NG.ActiveUserWaypoint and NG:ActiveUserWaypoint() then return end
	if NG:Get("worldWaypointLabels") then return end
	local g = guideView()
	if not g then return end
	local qid = firstLogQuest(stepQuestIDs(g.current or 1))
	if qid and qid ~= lastSuper and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then
		lastSuper = qid
		C_SuperTrack.SetSuperTrackedQuestID(qid)
	end
end

local function applyWatch()
	if not NG:Get("syncWatchList") then return end
	if InCombatLockdown and InCombatLockdown() then
		watchQueued = true
		return
	end
	watchQueued = false
	local g = guideView()
	if not g then return end
	local ids = stepQuestIDs(g.current or 1)
	local keep = {}
	for _, qid in ipairs(ids) do
		local idx = C_QuestLog.GetLogIndexForQuestID(qid)
		if idx then
			local ok = true
			if NG:Get("autoTrackLocal") and C_QuestLog.IsOnMap and not C_QuestLog.IsOnMap(qid) then
				ok = false
			end
			if ok then
				keep[qid] = true
				if not C_QuestLog.GetQuestWatchType(qid) then
					C_QuestLog.AddQuestWatch(qid)
				end
			end
		end
	end
	if NG:Get("autoTrackLocal") then
		for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
			local info = C_QuestLog.GetInfo(i)
			if info and not info.isHeader and info.questID and C_QuestLog.GetQuestWatchType(info.questID) then
				if not keep[info.questID] and not info.isOnMap then
					C_QuestLog.RemoveQuestWatch(info.questID)
				end
			end
		end
	end
end

function NG:RefreshTracker()
	if not NG.ready then return end
	applySuperTrack()
	applyWatch()
	if NG.ApplyGameTracker then NG:ApplyGameTracker() end
end

-- Optional, off by default: hide the game's objective tracker. Only its alpha and mouse are
-- set, at login and when the setting changes; nothing is hooked, re-parented, moved or
-- written into its tables. Off never touches the frame at all.
local hideApplied, hideTries

-- Returns true when the game's tracker frame is present (it often loads after us).
local function applyGameTracker()
	local f = ObjectiveTrackerFrame
	if not (f and f.SetAlpha) then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	if NG:Get("hideGameTracker") then
		hideApplied = true
		if (f.GetAlpha and f:GetAlpha() or 1) ~= 0 then f:SetAlpha(0) end
		if f.EnableMouse then f:EnableMouse(false) end
	elseif hideApplied then
		hideApplied = false
		if (f.GetAlpha and f:GetAlpha() or 0) ~= 1 then f:SetAlpha(1) end
		if f.EnableMouse then f:EnableMouse(true) end
	end
	return true
end

function NG:ApplyGameTracker()
	applyGameTracker()
end

-- Keep trying for a short time after login so we don't miss the tracker addon loading.
-- We still never hook Show, SetAlpha, Init or the tracker's module list (that was the taint).
local function retryHide()
	if applyGameTracker() then hideTries = nil; return end
	hideTries = (hideTries or 0) + 1
	if hideTries <= 15 and C_Timer and C_Timer.After then C_Timer.After(1, retryHide) end
end

NG:AddModule("Tracker", function()
	applyColorCVar()
	NG:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() NG:RefreshTracker() end) end)
	NG:On("PLAYER_REGEN_ENABLED", function()
		if watchQueued then applyWatch() end
		if NG:Get("hideGameTracker") then applyGameTracker() end
	end)
	NG:On("ADDON_LOADED", function(_, name)
		if type(name) == "string" and name:find("ObjectiveTracker", 1, true) then applyGameTracker() end
	end)
	NG:Watch({ "colorCodeQuest" }, function() applyColorCVar() end)
	NG:Watch({
		"colorCodeQuest", "autoSuperTrack", "syncWatchList", "autoTrackLocal",
		"standby", "hideInRaid", "suppressed", "hideGameTracker",
	}, function() NG:RefreshTracker() end)
	retryHide()
end)

-- Facade that wires the copied guide window to the 3.0 engine. In this already-loaded file so /reload is enough.
;(function(...)
-- Wires the copied pre-remake guide window to the 3.0 step engine.
-- Does not change the engine, the guides, or the droplet.
local ADDON, NG = ...
local ns = NG.Legacy

local function core()
	return NG.Engine
end

local function plain(s)
	if type(s) ~= "string" then return "" end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
	s = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return s
end

local function isClickHere(s)
	return plain(s):lower():find("click here to continue", 1, true) and true or false
end

local function isFragment(s)
	local t = plain(s)
	if t == "" then return true end
	local u = t:upper()
	if u == "NOTE:" or u == "NOTE" or u == "TIP:" or u == "TIP" or u == "WARNING:" or u == "WARNING" then return true end
	if u == "HURRY" or u == "HURRY!" or u == "HURRY." then return true end
	if #t <= 18 and not t:find(" ") then return true end
	if #t <= 24 and t:sub(-1) == ":" then return true end
	return false
end

local function lineKind(line)
	if line.header then return "header" end
	if line.note then return "note" end
	local ic = line.icon
	if ic == "note" or ic == "confirm" then
		if isClickHere(line.text) then return "confirm" end
		return ic == "confirm" and "confirm" or "note"
	end
	if type(ic) == "string" and ic ~= "" then return ic end
	if isClickHere(line.text) then return "confirm" end
	return "goto"
end

local function mergeLines(lines)
	local out, buf = {}, {}
	local function flush()
		if #buf == 0 then return end
		local parts = {}
		for _, t in ipairs(buf) do
			if t ~= "" then parts[#parts + 1] = t end
		end
		buf = {}
		if #parts == 0 then return end
		local clean, seenPart = {}, {}
		for _, t in ipairs(parts) do
			local u = plain(t):upper()
			local label = u == "NOTE:" or u == "NOTE" or u == "TIP:" or u == "TIP" or u == "WARNING:" or u == "WARNING"
			if u == "HURRY" or u == "HURRY!" or u == "HURRY." then t, u = "Hurry!", "HURRY!" end
			if not (label and #parts > 1) and not seenPart[u] then
				seenPart[u] = true
				clean[#clean + 1] = t
			end
		end
		if #clean == 0 then clean = parts end
		out[#out + 1] = { text = table.concat(clean, " "), note = true, icon = "note" }
	end
	local tips = {}
	for _, line in ipairs(lines or {}) do
		if not line then
			-- skip
		elseif line.note and line.collapsed and type(line.text) == "string" and line.text ~= "" then
			-- the step's hints: each its own grey line
			local hex = ns.Theme and ns.Theme.Hex and ns.Theme.Hex("textDim")
			if type(hex) ~= "string" or hex == "" then hex = "ff9d9d9d" end
			tips[#tips + 1] = { text = "|c" .. hex .. line.text .. "|r", note = true, icon = "note", hint = true }
		elseif line.header then
			flush()
			out[#out + 1] = line
		else
			local kind = lineKind(line)
			local text = type(line.text) == "string" and line.text or ""
			if not line.tick and (kind == "note" or isFragment(text)) then
				if text ~= "" then buf[#buf + 1] = text end
			else
				flush()
				out[#out + 1] = line
			end
		end
	end
	flush()
	-- If note fragments were split, they are now one wrapped tip line.
	if #tips > 0 then
		-- after the first job line (directions are not jobs), else after the first line
		local at, first
		for n, line in ipairs(out) do
			if not line.header and not line.note then
				first = first or n
				if line.icon ~= "goto" then at = n + 1 break end
			end
		end
		at = at or (first and first + 1) or (#out + 1)
		for k, tip in ipairs(tips) do table.insert(out, at + k - 1, tip) end
	end
	return out
end

local function progressOf(text)
	if type(text) ~= "string" then return nil end
	local cur, max = text:match("%((%d+)%s*/%s*(%d+)%)%s*$")
	if not cur then cur, max = text:match("%s(%d+)%s*/%s*(%d+)%s*$") end
	cur, max = tonumber(cur), tonumber(max)
	if cur and max and max > 1 then return { cur = cur, max = max, kind = "count" } end
	return nil
end

local function questTitleOf(row, lines)
	if type(row) == "table" then
		if type(row.questTitle) == "string" and row.questTitle ~= "" then return row.questTitle end
	end
	for _, line in ipairs(lines or {}) do
		if line and line.quest and ns.UI and ns.UI.QuestTitle then
			local title = ns.UI.QuestTitle(line.quest)
			if title and title ~= "" then return title end
		end
		local text = plain(line and line.text)
		local q = text:match("^[Aa]ccept%s+(.+)$") or text:match("^[Tt]urn in%s+(.+)$") or text:match("^[Cc]omplete%s+(.+)$")
		if q and q ~= "" and not isClickHere(q) then return q end
	end
	return nil
end

local function headerTitle(row, lines)
	local talk = type(row.title) == "string" and row.title:match("^[Tt]alk to%s+(.+)$")
	if talk and talk ~= "" then return talk, "npc" end
	if row.icon == "gossip" and type(row.title) == "string" and row.title ~= "" and not isClickHere(row.title) then
		return row.title, "npc"
	end
	local zone = row.zone
	if type(zone) == "string" and zone ~= "" and zone ~= row.title then
		-- keep for Where
	else
		zone = nil
	end
	local title = row.title or row.text
	if isClickHere(title) or (type(title) == "string" and title:match("^Step%s+%d+$")) then
		title = questTitleOf(row, lines) or zone or ""
	end
	if type(title) == "string" then title = plain(title) end
	if title == "" then title = questTitleOf(row, lines) or "" end
	return title, "here", zone
end

local function getStepView(i)
	local E = core()
	if not (E and type(i) == "number") then return nil end
	-- SUP-80: NolvusQuests already builds the step view the window draws.
	if E.GetStepView and E.GetGuide then
		return E.GetStepView(i)
	end
	local ev = E.view or NG.guide
	local row = ev and ev.steps and ev.steps[i]
	if not row then return nil end
	local raw = mergeLines(row.lines)
	if #raw == 0 and (row.text or row.title) then
		raw = { { text = row.text or row.title, icon = row.icon, done = row.done } }
	end
	-- Live objective lines already come from the engine; give them an Objectives heading when present.
	local hasObj, firstObj
	for n, line in ipairs(raw) do
		if line and not line.header and not line.note and (line.icon == "complete" or (type(line.text) == "string" and line.text:find("%d+%s*/%s*%d+"))) then
			-- only treat as an objectives block when the icon is complete (live objectives)
			if line.icon == "complete" then
				hasObj = true
				firstObj = firstObj or n
			end
		end
	end
	if hasObj and firstObj then
		local already = firstObj > 1 and raw[firstObj - 1] and raw[firstObj - 1].header
		if not already then
			table.insert(raw, firstObj, { header = true, text = "Objectives" })
		end
	end
	local name, kind, zone = headerTitle(row, raw)
	-- Do not repeat the header text as a body line.
	local headerPlain = plain(name)
	local goals, indices, seen = {}, {}, {}
	for n, line in ipairs(raw) do
		if line.header then
			-- Section labels are drawn as a goal with header=true; shownGoals lifts them out.
			goals[n] = {
				index = n, group = 1, t = "note", status = "active",
				text = line.text or "", header = true, tickable = false,
			}
			indices[#indices + 1] = n
		else
			local text = line.text or ""
			local key = plain(text):lower()
			if key ~= "" and seen[key] then
				-- skip a line the step already shows
			else
				seen[key] = true
				local t = lineKind(line)
				local status = line.done and "done" or (line.dim and "na" or "active")
				local g = {
					index = n, group = 1, t = t, status = status,
					text = text, tickable = false, optional = false,
					note = nil, quest = line.quest, progress = progressOf(text),
				}
				-- lines from the guide can be ticked, skipped or pointed at
				if line.key then
					g.key, g.ticked = line.key, (line.ticked or line.skipped) and true or nil
					g.tickable = line.tick and (status ~= "done" or g.ticked) and true or false
					g.optional = line.dim and text:find("%(optional%)%s*$") and true or false
					g.dismissed = line.skipped
					if line.skipped then g.status = "skipped" end
					if line.questSkipped then g.unavailable = "skipped" end
					g.map, g.x, g.y = line.map, line.x, line.y
				end
				goals[n] = g
				indices[#indices + 1] = n
			end
		end
	end
	-- Fill holes so ipairs stops early? We used original n as index; skipped lines leave nils.
	-- Rebuild densely so ipairs works and group.goals matches.
	local packed, packI = {}, {}
	for _, n in ipairs(indices) do
		local g = goals[n]
		if g then
			packed[#packed + 1] = g
			g.index = #packed
			packI[#packI + 1] = #packed
		end
	end
	goals, indices = packed, packI

	local current
	for _, g in ipairs(goals) do
		if g.status == "active" and not g.header then current = g.index break end
	end
	local live = E.GetLiveStep and E.GetLiveStep()
	local info
	if live == i and E.CurrentStepInfo then
		info = E.CurrentStepInfo()
	end
	if info and info.npcName and info.npcName ~= "" then
		name, kind = info.npcName, "npc"
	end
	if info and info.map and ns.UI and ns.UI.MapName then
		zone = zone or ns.UI.MapName(info.map)
	end
	if (not zone or zone == name) and type(row.zone) == "string" and row.zone ~= "" and row.zone ~= row.title then
		zone = row.zone
	end
	-- targets in the step's open lines take our accent colour: the step's quest titles, and for the
	-- live step the engine's current targets and NPC
	local accent = ns.Theme and ns.Theme.Hex and ns.Theme.Hex("accent")
	if type(accent) == "string" and accent ~= "" then
		local names, have, hexOf = {}, {}, {}
		local npcHex = ns.Theme.Hex("npc")
		local questHex = ns.Theme.Hex("quest")
		local function addName(n, hex)
			if type(n) ~= "string" then return end
			n = n:lower()
			if #n >= 3 and not have[n] then have[n] = true; names[#names + 1] = n end
			if #n >= 3 and type(hex) == "string" and hex ~= "" then hexOf[n] = hex end
		end
		if live == i and E.CurrentTargets then
			local ct = E.CurrentTargets()
			if type(ct) == "table" and type(ct.names) == "table" then
				for k, v in pairs(ct.names) do addName(type(k) == "string" and k or v) end
			end
		end
		if info then addName(info.npcName, npcHex) end
		if kind == "npc" or (row.icon == "gossip" or (type(row.title) == "string" and row.title:match("^[Tt]alk to"))) then addName(name, npcHex) end
		for _, g in ipairs(goals) do
			local who = g.t == "talk" and type(g.text) == "string" and g.text:match("^[Tt]alk to%s+(.+)$")
			if who then addName(plain(who), npcHex) end
			if g.quest and ns.UI and ns.UI.QuestTitle then
				local ok, qt = pcall(ns.UI.QuestTitle, g.quest)
				if ok then addName(qt, questHex) end
			end
			if (g.t == "accept" or g.t == "turnin") and type(g.text) == "string" then
				local qt = g.text:match("^[Aa]ccept%s+(.+)$") or g.text:match("^[Tt]urn in%s+(.+)$")
				if qt then addName((plain(qt):gsub("^%[[^%]]*%]%s*", "")), questHex) end
			end
		end
		table.sort(names, function(a, b) return #a > #b end)
		for _, g in ipairs(goals) do
			if not g.header and g.status == "active" and type(g.text) == "string" and not g.text:gsub("|cffffcd18%[%d+%]|r", ""):find("|", 1, true) then
				local low = g.text:lower()
				for _, n in ipairs(names) do
					local a, b = low:find(n, 1, true)
					if a then
						g.text = g.text:sub(1, a - 1) .. "|c" .. (hexOf[n] or accent) .. g.text:sub(a, b) .. "|r" .. g.text:sub(b + 1)
						break
					end
				end
			end
		end
	end
	-- a talk line that already names this NPC: the header box would only repeat it
	if kind == "npc" and type(name) == "string" and name ~= "" then
		local who = plain(name):lower()
		for _, g in ipairs(goals) do
			if g.t == "talk" and plain(g.text):lower():find(who, 1, true) then kind = "here" break end
		end
	end
	local groups = { {
		kind = kind == "npc" and "npc" or "here",
		name = name,
		map = info and info.map or nil, x = info and info.x or nil, y = info and info.y or nil,
		goals = indices, done = row.done and true or false,
	} }
	-- Person header uses GroupName: for kind=here it falls back to view.title.
	return {
		index = i,
		title = name,
		note = nil,
		status = row.done and "done" or (live == i and "current" or "upcoming"),
		goals = goals,
		groups = groups,
		focus = 1,
		current = (live == i) and current or nil,
		skipped = false,
		live = live == i,
		along = nil,
		label = row.label,
		zone = zone,
	}
end

-- Facade around the 3.0 engine. Existing fields on ns.Engine (SetGuide) stay.
local facade = ns.Engine or {}
ns.Engine = facade
-- Click handlers and the window call many Engine methods that this facade
-- does not bind (AimWhileHere, DismissWhileHere, AimGoal, ...). Fall through
-- to the core engine so those are never nil.
setmetatable(facade, {
	__index = function(_, name)
		local E = NG.Engine
		return E and E[name]
	end,
})

local function bind(name, fn)
	facade[name] = fn
end

bind("GetGuide", function()
	local E = core()
	return E and E.GetGuide and E.GetGuide() or nil
end)
bind("GetTabs", function()
	local E = core()
	if E and E.GetTabs then return E.GetTabs() end
	return {}, 1
end)
bind("SelectTab", function(i)
	local E = core()
	return E and E.SelectTab and E.SelectTab(i)
end)
bind("CloseTab", function(i)
	local E = core()
	return E and E.CloseTab and E.CloseTab(i)
end)
bind("OpenTab", function(id)
	local E = core()
	return E and E.OpenTab and E.OpenTab(id)
end)
-- "Hide background" and the tracker menu's "Transparent" are one setting: keep them together
NG:Watch({ "hideBackground" }, function(_, on)
	local want = on and "transparent" or "standard"
	if NG:Get("ui.style") ~= want then NG:Set("ui.style", want) end
end)
NG:Watch({ "ui.style" }, function(_, style)
	local bare = style == "transparent"
	if (NG:Get("hideBackground") and true or false) ~= bare then NG:Set("hideBackground", bare) end
end)

-- the tab menu's "Move left" / "Move right"
bind("MoveTab", function(from, to)
	local E = core()
	return E and E.MoveTab and E.MoveTab(from, to)
end)

-- "Report a problem" (the tracker's bug button and menu item): pick what it is (an error, a bug, an
-- idea, a suggestion or a comment), say what happened, add up to 3 screenshots and Submit. The
-- report is queued in the saved variables (NolvusGuidesDB.feedback); the Nolvus app sends it to the
-- developers after a /reload or log out, with your step, character and version for errors and bugs.
do
	local win
	local KINDS = { "error", "bug", "idea", "suggestion", "comment" }
	local KIND_NAME = { error = "Report Error", bug = "Report Bug", idea = "Submit Idea", suggestion = "Suggest Idea", comment = "Comment" }
	local DETAILED = { error = true, bug = true }
	local WIDTH, PAD, DESC_H, SHOTS_MAX, QUEUE_MAX, DESC_MIN = 460, 16, 96, 3, 30, 5
	local function details()
		local E = core()
		local g = E and E.GetGuide and E.GetGuide() or nil
		local shown = E and E.GetStepIndex and E.GetStepIndex() or nil
		local live = E and E.GetLiveStep and E.GetLiveStep() or nil
		local info = NG.CurrentStepInfo and NG:CurrentStepInfo() or nil
		local out = {}
		out[#out + 1] = "Nolvus Guides " .. tostring(NG.version or "?")
		if GetBuildInfo then
			local v, b = GetBuildInfo()
			out[#out + 1] = "Game: " .. tostring(v) .. " (" .. tostring(b) .. ")"
		end
		out[#out + 1] = "Guide: " .. (g and (tostring(g.title or g.id) .. " [" .. tostring(g.id) .. "]") or "none")
		out[#out + 1] = "Step shown: " .. tostring(shown) .. "   Step to do: " .. tostring(live)
		if info and info.title then out[#out + 1] = "Step title: " .. tostring(info.title) end
		if info and info.npcName then out[#out + 1] = "NPC: " .. tostring(info.npcName) .. (info.npcId and (" (" .. info.npcId .. ")") or "") end
		local race = UnitRace and select(2, UnitRace("player"))
		local class = UnitClass and select(2, UnitClass("player"))
		out[#out + 1] = "Character: level " .. tostring(UnitLevel and UnitLevel("player")) .. " " .. tostring(race) .. " " .. tostring(class)
		local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
		local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
		local mi = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		out[#out + 1] = "Where: " .. tostring(mi and mi.name or "?") .. " [" .. tostring(map) .. "]" ..
			(pos and string.format(" %.1f, %.1f", pos.x * 100, pos.y * 100) or "")
		return out
	end
	local function trimmed(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
	local function oneLine(s) return (s:gsub("%s+", " ")) end
	local function cut(s, n)
		if #s <= n then return s end
		return (s:sub(1, n - 3):gsub("[\192-\255][\128-\191]*$", "")) .. "..."
	end
	local function saidEnough()
		local _, chars = trimmed(win.Desc:GetText()):gsub("[^\128-\191]", "")
		return chars >= DESC_MIN
	end
	-- the queue the Nolvus app reads: reports from the last 30 days, at most 30
	local function queue()
		local db = NolvusGuidesDB
		if type(db) ~= "table" then return nil end
		local keep = {}
		for _, e in ipairs(type(db.feedback) == "table" and db.feedback or {}) do
			if type(e) == "table" and (e.at or 0) > time() - 30 * 86400 then keep[#keep + 1] = e end
		end
		while #keep >= QUEUE_MAX do table.remove(keep, 1) end
		db.feedback = keep
		return keep
	end
	local function layout()
		local top = (win.psGuideHeadH or 30) + 10
		local y = top
		local function put(obj, x)
			obj:ClearAllPoints()
			obj:SetPoint("TOPLEFT", win, "TOPLEFT", x or PAD, -y)
		end
		put(win.Context)
		win.Context:SetWidth(WIDTH - PAD * 2)
		y = y + win.Context:GetStringHeight() + 10
		local x, kh = PAD, win.Kinds[KINDS[1]]:GetHeight()
		for _, k in ipairs(KINDS) do
			local w = win.Kinds[k]:GetWidth()
			if x > PAD and x + w > WIDTH - PAD then x, y = PAD, y + kh + 6 end
			put(win.Kinds[k], x)
			x = x + w + 6
		end
		y = y + kh + 12
		put(win.DescLabel)
		y = y + win.DescLabel:GetStringHeight() + 6
		put(win.DescBox)
		win.DescBox:SetSize(WIDTH - PAD * 2, DESC_H)
		y = y + DESC_H + 12
		win.ErrNote:SetShown(win.kind == "error")
		if win.kind == "error" then
			put(win.ErrNote)
			win.ErrNote:SetWidth(WIDTH - PAD * 2)
			y = y + win.ErrNote:GetStringHeight() + 10
		end
		put(win.Shot)
		win.ShotNote:ClearAllPoints()
		win.ShotNote:SetPoint("LEFT", win.Shot, "RIGHT", 10, 0)
		y = y + win.Shot:GetHeight() + 12
		win.Status:SetWidth(WIDTH - PAD * 2 - win.Submit:GetWidth() - 12)
		put(win.Status)
		win.Submit:ClearAllPoints()
		win.Submit:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -y)
		y = y + math.max(win.Submit:GetHeight(), win.Status:GetStringHeight())
		win:SetHeight(math.floor(y + PAD + 0.5))
	end
	local function compose()
		local ok = saidEnough()
		win.Submit:SetEnabled(ok)
		win.Submit:SetAlpha(ok and 1 or 0.5)
		win.ShotNote:SetText(("Screenshots: %d/%d"):format(#win.shots, SHOTS_MAX))
		win.Shot:SetEnabled(#win.shots < SHOTS_MAX)
		win.Shot:SetAlpha(#win.shots < SHOTS_MAX and 1 or 0.5)
		win.Placeholder:SetShown((win.Desc:GetText() or "") == "")
		layout()
	end
	local function pickKind(kind)
		win.kind = KIND_NAME[kind] and kind or "bug"
		for _, k in ipairs(KINDS) do win.Kinds[k]:SetAlpha(k == win.kind and 1 or 0.55) end
		win.DescLabel:SetText(DETAILED[win.kind] and "What went wrong?" or (win.kind == "comment" and "Your comment" or "Your idea"))
		win.Status:SetText(DETAILED[win.kind] and "Your step, character, position and version are added for you."
			or "Your character and Nolvus version are added for you.")
	end
	local function submit()
		if not saidEnough() then return end
		local q = queue()
		if not q then return end
		local desc = trimmed(win.Desc:GetText())
		local name, realm = UnitName("player"), GetRealmName and GetRealmName() or ""
		local report = desc
		if DETAILED[win.kind] then report = desc .. "\n\n```\n" .. table.concat(details(), "\n") .. "\n```" end
		local shots = {}
		for i, t in ipairs(win.shots) do shots[i] = t end
		q[#q + 1] = {
			id = tostring(time()) .. "-" .. tostring(math.random(100000, 999999)),
			kind = win.kind, title = cut(oneLine(desc), 80), text = desc, report = report,
			shots = shots, at = time(), char = tostring(name or "?") .. "-" .. tostring(realm or ""),
			ver = tostring(NG.version or "?"),
		}
		win.shots = {}
		win.Desc:SetText("")
		win.Desc:ClearFocus()
		compose()
		win.Status:SetText("Submitted. The Nolvus app sends it to the developers after you /reload or log out. Nothing else to do.")
		layout()
	end
	local function takeShot()
		if #win.shots >= SHOTS_MAX then return end
		win.shooting = true
		win:Hide()
		C_Timer.After(0.1, function() Screenshot() end)
		C_Timer.After(4, function()
			if win.shooting then win.shooting = false; win:Show(); compose() end
		end)
	end
	local function shotDone(ok)
		if not (win and win.shooting) then return end
		win.shooting = false
		if ok then win.shots[#win.shots + 1] = time() end
		win:Show()
		win:Raise()
		compose()
		win.Status:SetText(ok and "Screenshot taken. It goes with your report." or "The screenshot failed. Try again.")
		layout()
	end
	local function build()
		local W, LT = ns.Widgets, ns.Theme
		win = CreateFrame("Frame", "NolvusGuidesReportWindow", UIParent)
		win:SetSize(WIDTH, 360)
		win:SetPoint("CENTER")
		win:SetFrameStrata("DIALOG")
		win:SetMovable(true)
		win:EnableMouse(true)
		win:SetClampedToScreen(true)
		win.psGuide, win.psHeadInside, win.psSavanna = true, true, true
		win.psTitle = "Report a problem"
		win.psDragStart = function() win:StartMoving() end
		win.psDragStop = function() win:StopMovingOrSizing() end
		win:RegisterForDrag("LeftButton")
		win:SetScript("OnDragStart", win.StartMoving)
		win:SetScript("OnDragStop", win.StopMovingOrSizing)
		if LT and LT.Skin then
			LT.Skin(win, "window")
		else
			local bg = win:CreateTexture(nil, "BACKGROUND")
			bg:SetAllPoints()
			bg:SetColorTexture(0.05, 0.05, 0.07, 0.95)
		end
		local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 2, 2)
		close:SetFrameLevel(win:GetFrameLevel() + 600)
		win.Context = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		win.Context:SetJustifyH("LEFT")
		win.Kinds = {}
		for _, k in ipairs(KINDS) do
			local b = W.Button(win, KIND_NAME[k], function() pickKind(k); compose() end, { compact = true })
			b:SetWidth(math.max(70, math.ceil(b.Label:GetStringWidth() or 60) + 20))
			win.Kinds[k] = b
		end
		win.DescLabel = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		win.DescLabel:SetJustifyH("LEFT")
		-- the description: a dark box with a scrolling multi-line edit box
		local box = CreateFrame("Frame", nil, win)
		local boxBg = box:CreateTexture(nil, "BACKGROUND")
		boxBg:SetAllPoints()
		boxBg:SetColorTexture(0, 0, 0, 0.5)
		local scroll = CreateFrame("ScrollFrame", "NolvusGuidesReportScroll", box, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", 6, -6)
		scroll:SetPoint("BOTTOMRIGHT", -26, 6)
		local desc = CreateFrame("EditBox", nil, scroll)
		desc:SetMultiLine(true)
		desc:SetAutoFocus(false)
		desc:SetMaxLetters(1000)
		desc:SetFontObject(ChatFontNormal)
		desc:SetWidth(WIDTH - PAD * 2 - 36)
		desc:SetScript("OnEscapePressed", function() win:Hide() end)
		desc:SetScript("OnTextChanged", function() if win:IsShown() then compose() end end)
		scroll:SetScrollChild(desc)
		box:EnableMouse(true)
		box:SetScript("OnMouseDown", function() desc:SetFocus() end)
		win.Placeholder = desc:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		win.Placeholder:SetPoint("TOPLEFT", 2, -2)
		win.Placeholder:SetText("Say what happened (at least 5 letters).")
		win.DescBox, win.Desc = box, desc
		win.ErrNote = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		win.ErrNote:SetJustifyH("LEFT")
		win.ErrNote:SetText("Copy the error text from the game's error window into the box if you can.")
		win.Shot = W.Button(win, "Take a screenshot", takeShot, { compact = true })
		win.Shot:SetWidth(140)
		win.ShotNote = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		win.Status = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		win.Status:SetJustifyH("LEFT")
		win.Submit = W.Button(win, "Submit", submit, { primary = true, width = 110 })
		win.Submit:SetWidth(110)
		if win.Submit.SetMotionScriptsWhileDisabled then win.Submit:SetMotionScriptsWhileDisabled(true) end
		win.shots = {}
		win.kind = "bug"
		local ev = CreateFrame("Frame")
		ev:RegisterEvent("SCREENSHOT_SUCCEEDED")
		ev:RegisterEvent("SCREENSHOT_FAILED")
		ev:SetScript("OnEvent", function(_, e) shotDone(e == "SCREENSHOT_SUCCEEDED") end)
		if UISpecialFrames then tinsert(UISpecialFrames, "NolvusGuidesReportWindow") end
	end
	ns.UI = ns.UI or {}
	ns.UI.ShowReport = function(kind)
		if not win then build() end
		local E = core()
		local g = E and E.GetGuide and E.GetGuide() or nil
		local shown = E and E.GetStepIndex and E.GetStepIndex() or nil
		win.Context:SetText(g and (tostring(g.title or g.id) .. (shown and ("  \194\183  step " .. shown) or "")) or "No guide open")
		pickKind(kind or win.kind)
		compose()
		win:Show()
		win:Raise()
		win.Desc:SetFocus()
	end
end
bind("GetLiveStep", function()
	local E = core()
	return E and E.GetLiveStep and E.GetLiveStep() or nil
end)
bind("GetStepCount", function()
	local E = core()
	return E and E.GetStepCount and E.GetStepCount() or 0
end)
bind("GetStepIndex", function()
	local E = core()
	return E and E.GetStepIndex and E.GetStepIndex() or nil
end)
bind("GetStepView", getStepView)
bind("LookAt", function(i)
	local E = core()
	if E and E.LookAt then E.LookAt(i) elseif E and E.Goto then E.Goto(i) end
end)
bind("Prev", function()
	local E = core()
	if E and E.PeekStep then E.PeekStep(-1) elseif E and E.Prev then E.Prev() end
end)
bind("Next", function()
	local E = core()
	if E and E.PeekStep then E.PeekStep(1) elseif E and E.Next then E.Next() end
end)
-- The step buttons move one step at a time through the guide's own view. Back: one step; or to
-- the last step still to do; or to the start. Forward: one step on (from the guide's step, that
-- step is left for later and the guide goes on to the next one); or on to the next step still
-- to do. A step that does not apply to you is never stopped on.
local function stepWalk(E, dir, open)
	local step = dir < 0 and E.Prev or E.Next
	local from = E.GetStepIndex()
	if not step or (dir > 0 and not from) then return false end
	for _ = 1, E.GetStepCount() do
		local was = E.GetStepIndex()
		step()
		local now = E.GetStepIndex()
		if not now or now == was then break end
		if not open then return true end
		local v = E.GetStepView and E.GetStepView(now, true)
		if now == (E.GetLiveStep and E.GetLiveStep()) or (v and v.status == "skipped") then return true end
	end
	return E.GetStepIndex() ~= from
end
bind("CanStep", function(dir)
	local E = core()
	local n = E and E.GetStepCount and E.GetStepCount() or 0
	if n == 0 then return false end
	local at = E.GetStepIndex() or (n + 1)
	for s = at + dir, dir < 0 and 1 or n, dir do
		local v = E.GetStepView and E.GetStepView(s, true)
		local hidden = false
		if E.StepNumber then hidden = select(2, E.StepNumber(s)) == true end
		if not E.GetStepView or (v and v.status ~= "na" and not hidden) then return true end
	end
	return false
end)
bind("StepBack", function(mode)
	local E = core()
	if not (E and E.Prev and E.GetStepIndex and E.GetStepCount) then return end
	if not E.GetStepIndex() and not (E.GetGuide and E.GetGuide()) then return end
	if mode == "start" then
		while stepWalk(E, -1) do end
	elseif mode == "rewind" then
		stepWalk(E, -1, true)
	else
		stepWalk(E, -1)
	end
end)
bind("StepForward", function(mode)
	local E = core()
	if not (E and E.Next and E.GetStepIndex and E.GetStepCount) then return end
	local at, live = E.GetStepIndex(), E.GetLiveStep and E.GetLiveStep()
	if not at then return end
	if live and at == live then
		if E.Skip and facade.CanStep(1) then E.Skip() end
	elseif mode == "fast" and live and at < live then
		stepWalk(E, 1, true)
	else
		stepWalk(E, 1)
	end
end)bind("Skip", function()
	local E = core()
	if E and E.Command then E.Command("skip") elseif E and E.Skip then E.Skip() end
end)
bind("StepTotal", function()
	local E = core()
	if E and E.StepTotal then return E.StepTotal() end
	return E and E.GetStepCount and E.GetStepCount() or 0
end)
bind("StepNumber", function(i)
	local E = core()
	if E and E.StepNumber then return E.StepNumber(i) end
	return i, false
end)

bind("GetWhileHereList", function()
	local E = core()
	if E and E.GetWhileHereList then return E.GetWhileHereList() end
	return nil
end)

-- Ticking, skipping and jumping from the window, saved by the engine per character.
local function goalKey(stepIndex, goalIndex)
	local v = getStepView(stepIndex)
	local g = v and v.goals and v.goals[goalIndex]
	return g and g.key, g
end
bind("ToggleGoal", function(stepIndex, goalIndex)
	local E = core()
	if E and E.ToggleGoal then return E.ToggleGoal(stepIndex, goalIndex) end
	local key, g = goalKey(stepIndex, goalIndex)
	if not (E and E.TickGoal and key and g.tickable) then return false end
	E.TickGoal(key, (not g.ticked) or nil)
	return true
end)
bind("SkipGoal", function(stepIndex, goalIndex)
	local E = core()
	local key, g = goalKey(stepIndex, goalIndex)
	if not (E and E.TickGoal and key and g.optional) then return false end
	E.TickGoal(key, (not g.dismissed) and "skip" or nil)
	return true
end)
bind("SkipQuest", function(q, on)
	local E = core()
	return E and E.SkipQuest and E.SkipQuest(q, on) or false
end)
bind("Goto", function(i)
	local E = core()
	local ev = E and (E.view or NG.guide)
	if ev and ev.onSelect and type(i) == "number" then ev.onSelect(i) end
end)

if not facade.SetGuide then
	function facade.SetGuide(id)
		if id and NG.LoadGuideById then NG:LoadGuideById(id) end
	end
end

-- Stubs the copied window may call. Safe no-ops when the 3.0 core has no equivalent.
ns.SetGuideAwayInside = ns.SetGuideAwayInside or function() end
ns.MoneyText = ns.MoneyText or function(c) return tostring(c or 0) end
function ns.IsSuppressed()
	return NG.IsSuppressed and NG:IsSuppressed() or false
end
-- Do not hang these stubs on NolvusQuests.Guides (same recursion as Data.lua:270).
local EC = _G.NolvusQuests
if ns.Guides and EC and EC.Guides and ns.Guides == EC.Guides then ns.Guides = {} end
ns.Guides = ns.Guides or {}
if not ns.Guides.Get then
	function ns.Guides.Get(id)
		local E = core()
		local m = E and E.GetGuide and E.GetGuide()
		if m and (m.id == id or id == nil) then return m end
		return m
	end
end
if not ns.Guides.List then
	function ns.Guides.List()
		if NG.AllGuides then return NG:AllGuides() end
		return {}
	end
end
ns.Compat = ns.Compat or {}
ns.Compat.IsShiftKeyDown = ns.Compat.IsShiftKeyDown or function()
	return IsShiftKeyDown and IsShiftKeyDown() or false
end
ns.Compat.IsInInstance = ns.Compat.IsInInstance or function()
	if IsInInstance then return IsInInstance() end
	return false
end

-- XP line inside the old window (same numbers as the 3.0 timer).
local xpStart, xpStartXP, xpStartLevel
local function xpStats()
	if not (UnitXP and UnitXPMax) then return nil end
	local maxXP = UnitXPMax("player") or 0
	if maxXP <= 0 then return { maxed = true } end
	if not xpStart then
		xpStart = GetTime and GetTime() or 0
		xpStartXP = UnitXP("player") or 0
		xpStartLevel = UnitLevel and UnitLevel("player") or 0
	end
	local elapsed = math.max(1, (GetTime and GetTime() or xpStart) - xpStart)
	local xp = UnitXP("player") or 0
	local gained = xp - xpStartXP
	if gained < 0 or (UnitLevel and UnitLevel("player") or 0) ~= xpStartLevel then
		xpStart = GetTime and GetTime() or xpStart
		xpStartXP = xp
		xpStartLevel = UnitLevel and UnitLevel("player") or xpStartLevel
		gained = 0
	end
	local rate = gained / elapsed * 3600
	local toGo = maxXP - xp
	local ttl = (rate > 0 and toGo > 0) and (toGo / rate * 3600) or nil
	return { rate = rate, timeToLevel = ttl, maxed = false }
end

local function duration(seconds)
	seconds = tonumber(seconds) or 0
	if seconds <= 0 then return "---" end
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor((seconds % 3600) / 60), math.floor(seconds % 60))
	end
	return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
end

if ns.QoL and _G.NolvusQuests and _G.NolvusQuests.QoL and ns.QoL == _G.NolvusQuests.QoL then ns.QoL = {} end
ns.QoL = ns.QoL or {}
ns.QoL.Duration = ns.QoL.Duration or duration
ns.QoL.XP = ns.QoL.XP or {}
ns.QoL.XP.Short = ns.QoL.XP.Short or function(n)
	n = tonumber(n) or 0
	if n >= 10000 then return string.format("%.0f", n) end
	return string.format("%.0f", n)
end
function ns.QoL.GetXPStats()
	return xpStats()
end

-- After the guide window is built, use it as NG.window and hide the remake frame.
local function hookWindow()
	local GF = ns.UI and ns.UI.GuideFrame
	if not (GF and GF.frame) then return end
	NG.window = GF.frame
	if NG.RestorePosition then
		NG:RestorePosition("window", GF.frame, "LEFT", 20, 40, true)
	end
	if GF.ApplyWidth then GF.ApplyWidth() end
	if GF.ApplyLock then GF.ApplyLock() end
	if GF.ApplyVisibility then GF.ApplyVisibility() end
	if GF.Render then GF.Render() end
	if GF.UpdateXP then GF.UpdateXP(xpStats()) end
end

ns.OnInit(function()
	C_Timer.After(0, hookWindow)
end)
ns.OnLogin(function()
	hookWindow()
end)
end)(...)

-- Copied pre-remake GuideFrame. Loaded as its own chunk (it is at Lua's local cap) from this already-loaded file so /reload is enough.
assert((loadstring or load)([====[
local ADDON, ns = ...
ns = ns.Legacy
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local floor, max, min, abs, type, ipairs = math.floor, math.max, math.min, math.abs, type, ipairs

local PAD = 14
local TAB_H = 28
local NAV_H = 34
local PROG_H = 26
local ICON = 15
local TEXT_X = PAD + 18 + ICON + 10
-- Current-step box: same tight left edge as the Up next list (icon at 10,
-- text at 31). These rows also have a tick, so tick, icon, then text,
-- without the window-chrome PAD in front.
-- Stored on UI, not as new locals: this chunk is at Lua's 200-local cap
-- (a new local here makes the chunk fail to load and the tracker go blank).
UI.STEP_TICK_X, UI.STEP_ICON_X, UI.STEP_TEXT_X = 14, 32, 44
local ROW_MIN = 24
local CHECK = 18
local ROW_PAD = 0
local CHECK_IN = 0
local CHECK_MID = false
local UP_ROW = 24
local UP_TOGGLE = 30
local COMBAT_ALPHA = 0.35
local PICTURE_MAX_H = 160
local PICTURE_ASPECT = 2

local function placeCheck(r)
	r.Check:ClearAllPoints()
	if CHECK_MID then
		r.Check:SetPoint("RIGHT", r, "RIGHT", -(PAD - 3 + CHECK_IN), 0)
	else
		r.Check:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(PAD - 3 + CHECK_IN), -3 - ROW_PAD)
	end
end

local function readMetrics()
	PAD = Theme.Metric("guidePad", 14)
	TAB_H = Theme.Metric("guideTabs", 28)
	NAV_H = Theme.Metric("guideNav", 34)
	PROG_H = Theme.Metric("guideFoot", 26)
	-- the skin's frame: the content clear of the frame's edge
	if Theme.Kit() then
		PAD = PAD + (Theme.TRACKER_STYLE and Theme.TRACKER_STYLE.kitPad or 4)
	end
	TEXT_X = PAD + 18 + ICON + Theme.Metric("guideIconGap", 10)
	ROW_MIN = Theme.Metric("guideRow", 24)
	CHECK = Theme.Metric("guideCheck", 18)
	ROW_PAD = Theme.Metric("guideRowPad", 0)
	CHECK_IN = Theme.Metric("guideCheckIn", 0)
	CHECK_MID = Theme.Metric("guideCheckMiddle", false) and true or false
	UP_ROW = Theme.Metric("guideUpRow", 24)
	UP_TOGGLE = Theme.Metric("guideUpToggle", 30)
	-- the second theme (Savanna): its header's height; the progress track sits inside the header, so the
	-- footer takes no room of its own
	if Theme.Savanna and Theme.Savanna() then
		NAV_H = Theme.SAVANNA.headH
		PROG_H = 0.01
	end
end
local TAB_MAX_W = 210

local GF = {}
-- the addon's root table (the loader passes it in); the classic window's icon set is on it
GF.Root = (select(2, ...))
GF.SIDE_TAB_W = 28
-- the tab column's width: 22 px show past the tracker's own art (its border reaches 8 past the left
-- edge, 4 past the right; a dressed or bare tracker has none), the column starts 2 px off the frame
function GF.SideW()
	local reach = 0
	local F = GF.frame
	if F and not F.psBare then
		local k = rawget(F, "psSavannaKit")
		if not (k and k.bg and k.bg:IsShown()) then reach = GF.sideRight and 4 or 8 end
	end
	return 20 + reach
end
function GF.SideHidden()
	return math.max(0, GF.SideW() - 22)
end
-- the guide tabs run down the side in the second theme (Savanna): its header has no room for them
function GF.TabsLeft()
	local pos = ns.Get("tabPosition")
	if pos == "side" then return true end
	if pos == "top" or pos == "bottom" then return false end
	return Theme.Savanna and Theme.Savanna() or false
end
-- a side tab is one fixed length: its title is cut to fit (the tooltip has it in full)
GF.SIDE_TAB_LEN = 80
function GF.VTab(b, len0)
	local title = b.psTitle or ""
	local tabLen = len0 or GF.SIDE_TAB_LEN
	b.Range:Hide()
	-- (the tab's art sits against the tracker: its contents centre on the art, not on the column)
	local shift = (GF.sideRight and 1 or -1) * floor(GF.SideHidden() / 2)
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("TOP", b, "TOP", shift, -6)
	b.Close:ClearAllPoints()
	b.Close:SetPoint("BOTTOM", b, "BOTTOM", shift, 3)
	local fs = b.Label
	fs:Show()
	fs:ClearAllPoints()
	fs:SetText(title)
	local len
	if fs.SetRotation then
		fs:SetWordWrap(false)
		len = tabLen
		fs:SetWidth(len)
		fs:SetRotation(math.pi / 2)
		-- (a turned label pivots on its LEFT point: pin that at the bottom, above the close cross,
		-- so the name reads upward inside the tab)
		fs:SetPoint("LEFT", b, "BOTTOM", shift, 22)
	else
		local chars = {}
		local most = math.max(1, math.floor(tabLen / 12))
		for ch in title:gmatch("[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
		if #chars > most then
			for i = #chars, most, -1 do chars[i] = nil end
			chars[most] = "."
		end
		fs:SetText(table.concat(chars, "\n"))
		fs:SetWordWrap(true)
		fs:SetJustifyH("CENTER")
		fs:SetWidth(16)
		len = tabLen
		fs:SetPoint("TOP", b, "TOP", shift, -26)
	end
	-- (no room for a name on a short tracker: icon and close cross only, the tooltip has the title)
	fs:SetShown(len >= 12)
	b:SetHeight(22 + len + 22)
end
GF.TAB_MIN_W = 90
GF.MORE_W = 22

function GF.MoreTabsMenu(anchor)
	if W.MenuShown(anchor) then return W.HideMenu() end
	local E = ns.Engine
	local tabs = E and E.GetTabs and E.GetTabs() or {}
	local items = {}
	for _, i in ipairs(GF.hiddenTabs or {}) do
		local t = tabs[i]
		if t then
			local b = GF.tabs[i]
			local text = t.title or t.guideId
			if b and b.psRange then text = text .. "  " .. b.psRange end
			items[#items + 1] = { text = text, icon = GF.CATEGORY_ICON and GF.CATEGORY_ICON[t.category] or "icon-level",
				onClick = function() if E.SelectTab then E.SelectTab(i) end end }
		end
	end
	if #items > 0 then W.ShowMenu(anchor, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 }) end
end

function GF.HTab(b)
	local fs = b.Label
	if fs.SetRotation then fs:SetRotation(0) end
	fs:SetWordWrap(false)
	fs:SetJustifyH("LEFT")
	b:SetHeight(TAB_H)
	b.Icon:ClearAllPoints()
	b.Icon:SetPoint("LEFT", b, "LEFT", 9, 0)
	b.Close:ClearAllPoints()
	b.Close:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", b.Icon, "RIGHT", 6, 0)
end
UI.GuideFrame = GF

local F, strip, nav, body, card, person, after, along, upnext, empty, grip, band, banner, foot, goals
local rows, upRows, alongRows, tabButtons, lines = {}, {}, {}, {}, {}
GF.rows, GF.upRows, GF.alongRows, GF.tabs, GF.lines = rows, upRows, alongRows, tabButtons, lines
local view
local focusGroup
local shownIndex, shownGuide, shownFocus
local tipOpen = false
local inCombat = false
local inInstance, openInside = false, false
local shownOnEntry = false
local state = "none"
local texts = {}
local chrome = {}

local function Engine() return ns.Engine end
local function compact() return ns.Get("ui.compact") and true or false end
-- (the second theme, Savanna, is always solid)
local function transparent() return ns.Get("ui.style") == "transparent" and not (Theme.Savanna and Theme.Savanna()) end

local function T(parent, role, color, layer)
	local fs = W.Text(parent, role, color, layer)
	texts[#texts + 1] = fs
	if F and transparent() then Theme.SetOutline(fs, true) end
	return fs
end
GF.Text = T

---------------------------------------------------------------------------
-- Targets and tooltips
---------------------------------------------------------------------------

local function targetOf()
	local nav = ns.Nav
	if nav and nav.GetTarget then return nav.GetTarget() end
	local E = Engine()
	return E and E.GetWaypoint and E.GetWaypoint() or nil
end

local function isTarget(p, t)
	if not (t and p and p.x and p.map) then return false end
	return t.map == p.map and abs((t.x or -1) - p.x) < 0.05 and abs((t.y or -1) - p.y) < 0.05
end

local function tooltipAnchor()
	local x = F:GetCenter()
	local sw = UIParent:GetWidth()
	return (x and sw and x * F:GetEffectiveScale() > sw * UIParent:GetEffectiveScale() / 2) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
end
GF.TooltipAnchor = tooltipAnchor

local function goalTooltip(row)
	local goal = row.psGoal
	if not goal then return end
	local lines = {}
	local id = "  |c" .. Theme.Hex("textMuted") .. "#"
	local detail = UI.GoalDetail(goal)
	if detail then lines[#lines + 1] = detail end
	if goal.quest then
		local title = UI.QuestTitle(goal.quest) or (goal.subjectKind == "quest" and goal.subject) or nil
		lines[#lines + 1] = { left = L["Quest"], right = title and (title .. id .. goal.quest .. "|r") or ("#" .. goal.quest) }
	end
	if goal.npc then
		local name = goal.subjectKind == "npc" and goal.subject or goal.npcName
		lines[#lines + 1] = { left = L["NPC"], right = name and (name .. id .. goal.npc .. "|r") or ("#" .. goal.npc) }
	end
	if goal.item then
		local name = goal.subjectKind == "item" and goal.subject or nil
		lines[#lines + 1] = { left = L["Item"], right = name and (name .. id .. goal.item .. "|r") or ("#" .. goal.item) }
	end
	if goal.map and goal.x then
		lines[#lines + 1] = { left = L["Location"], right = string.format("%s  %.1f, %.1f", UI.MapName(goal.map) or "", goal.x, goal.y) }
	end
	local rewards = UI.GoalRewards(goal)
	if rewards then lines[#lines + 1] = { left = L["Reward"], right = rewards } end
	if goal.quest and not (goal.t == "turnin" and goal.status == "done") then UI.UnlockLines(goal.quest, lines) end
	if goal.skippedWith then lines[#lines + 1] = L["Left out because you skipped %s"]:format(goal.skippedWith) end
	local p = goal.progress
	if type(p) == "table" and p.kind == "skill" and p.max then
		lines[#lines + 1] = { left = L["Skill"], right = string.format("%s%d/%d", p.label and (p.label .. "  ") or "", p.cur or 0, p.max) }
	elseif type(p) == "table" and p.kind == "rep" and p.max then
		local right = string.format("%s%d/%d", p.label and (p.label .. "  ") or "", p.cur or 0, p.max)
		if goal.standingName then right = right .. "  \226\128\186  " .. goal.standingName end
		lines[#lines + 1] = { left = L["Reputation"], right = right }
	else
		local text = UI.GoalProgress(goal)
		if text then lines[#lines + 1] = { left = L["Progress"], right = text } end
	end
	if goal.spell then lines[#lines + 1] = { left = L["Spell"], right = "#" .. goal.spell } end
	if goal.achievement then
		lines[#lines + 1] = { left = L["Achievement"], right = "#" .. goal.achievement .. (goal.criteria and ("  \194\183  " .. L["criterion"] .. " " .. goal.criteria) or "") }
	end
	if type(goal.alternatives) == "number" and goal.alternatives > 0 then
		lines[#lines + 1] = goal.alternatives == 1 and L["1 other nearby; the arrow button switches to it."]
			or string.format(L["%d others nearby; the arrow button switches to the next."], goal.alternatives)
	elseif type(goal.spots) == "number" and goal.spots > 1 then
		lines[#lines + 1] = string.format(L["%d spawn spots; the arrow button (or a click on the arrow) moves to the next."], goal.spots)
	end
	local ar, ag, ab = Theme.Accent()
	if goal.x and goal.map and ns.Nav and ns.Nav.SetTarget then
		lines[#lines + 1] = { L["Click to point the arrow here"], ar, ag, ab }
	end
	if goal.unavailable == "skipped" then
		lines[#lines + 1] = { L["Right-click to bring this quest back"], ar, ag, ab }
	elseif goal.quest and goal.status ~= "done" then
		lines[#lines + 1] = { L["Right-click to tick it done or skip this quest"], ar, ag, ab }
	elseif goal.tickable and goal.status ~= "skipped" then
		if goal.ticked then
			lines[#lines + 1] = { L["Right-click to untick"], ar, ag, ab }
		elseif goal.status ~= "done" then
			lines[#lines + 1] = { L["Right-click to tick it done"], ar, ag, ab }
		end
	end
	if goal.optional and goal.status ~= "done" then
		lines[#lines + 1] = goal.dismissed and L["Skipped. Undo brings it back."] or L["Optional: not needed for the route. Skip it if you pass on it."]
	end
	W.Tooltip(row, tooltipAnchor(), goal.text or "", lines)
end

local function pointAt(p, label)
	local nav = ns.Nav
	if p and p.x and p.map and nav and nav.SetTarget then
		nav.SetTarget(p.map, p.x, p.y, label, p.f, nil, p.z)
		GF.UpdateTargets()
	end
end

---------------------------------------------------------------------------
-- Goal rows
---------------------------------------------------------------------------

local function toggleGoal(row)
	local E, goal = Engine(), row.psGoal
	if E and E.ToggleGoal and goal and goal.tickable and view then E.ToggleGoal(view.index, goal.index) end
end

local function skipGoal(row)
	local E, goal = Engine(), row.psGoal
	if not (E and goal and view) then return end
	if goal.unavailable == "skipped" and E.SkipQuest then return E.SkipQuest(goal.quest, false) end
	if E.SkipGoal and goal.optional then E.SkipGoal(view.index, goal.index) end
end

local function rowMenu(row)
	local E, goal = Engine(), row.psGoal
	if not (E and goal and goal.quest and E.SkipQuest) then return false end
	if goal.unavailable == "skipped" then
		E.SkipQuest(goal.quest, false)
		return true
	end
	local items = {}
	if goal.tickable and goal.status ~= "done" or goal.ticked then
		items[#items + 1] = { text = goal.ticked and L["Untick"] or L["Tick it done"], icon = "check", onClick = function() toggleGoal(row) end }
	end
	local tip = L["This quest and the ones that follow from it are skipped, in every guide. Right-click it again to bring it back."]
	local loses = E.SkipLoses and UI.SkipLosesText(E.SkipLoses(goal.quest))
	if loses then tip = tip .. " " .. loses end
	items[#items + 1] = { text = L["Skip this quest"], icon = "skip", tip = tip,
		onClick = function() E.SkipQuest(goal.quest, true) end }
	W.ShowMenu(row, items)
	return true
end

local function rowClick(row, button)
	local goal = row.psGoal
	if not goal then return end
	if button == "RightButton" then
		if not rowMenu(row) then toggleGoal(row) end
		return
	end
	local E, nav = Engine(), ns.Nav
	if view and E and E.AimGoal and E.GetStepIndex and E.GetStepIndex() == view.index and E.AimGoal(view.index, goal.index) then
		if nav and nav.ReleaseTarget then nav.ReleaseTarget() end
		GF.UpdateTargets()
	else
		pointAt(goal, goal.text)
	end
end

local function rowEnter(row)
	local goal = row.psGoal
	if goal and ((goal.x and goal.map) or goal.tickable) then row.Hover:Show() end
	goalTooltip(row)
	GF.HoverIn()
	GF.BarWake()
end

local function rowLeave(row)
	row.Hover:Hide()
	W.HideTooltip(row)
end

-- The current-step bar: exactly on the tracker's inner left edge, touching the border (the
-- skin's fill inset), the one element that sits at the edge
-- (a UI field, not a local: this chunk is at Lua's 200-local limit)
function UI.GuideMarkEdge(m, host, top, bottom)
	local x = F and F.psFrameInset or 0
	m:ClearAllPoints()
	m:SetPoint("TOPLEFT", host, "TOPLEFT", x, top)
	m:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", x, bottom)
end

local function goalRow(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, goals.Child)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r.Hover = r:CreateTexture(nil, "BACKGROUND")
	r.Hover:SetTexture(Theme.Media("white"))
	r.Hover:SetAllPoints(r)
	W.Painter(r.Hover, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
	r.Hover:Hide()
	r.Mark = r:CreateTexture(nil, "ARTWORK")
	r.Mark:SetTexture(Theme.Media("white"))
	r.Mark:SetWidth(2)
	r.Mark:SetPoint("TOPLEFT", r, "TOPLEFT", 2, -3)
	r.Mark:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 2, 3)
	W.Color(r.Mark, "accent")
	r.Mark:Hide()
	GF.NoWash(r.Hover)
	GF.NoWash(r.Mark)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(ICON, ICON)
	r.Icon:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_ICON_X, -12 - ROW_PAD)
	r.Dot = r:CreateTexture(nil, "ARTWORK")
	r.Dot:SetTexture(GF.TICK_BOX)
	r.Dot:SetSize(GF.TICK_BOX_SIZE, GF.TICK_BOX_SIZE)
	r.Dot:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_TICK_X, -12 - ROW_PAD)
	r.Dot:SetTexCoord(0, 1, 0, 1)
	r.Text = T(r, "goal", "text")
	r.Text:SetWordWrap(true)
	r.Text:SetJustifyV("TOP")
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", UI.STEP_TEXT_X, -2 - ROW_PAD)
	r.Sub = T(r, "small", "textMuted")
	r.Sub:SetWordWrap(true)
	r.Sub:SetJustifyV("TOP")
	r.Check = W.Checkbox(r, function(c)
		c:SetChecked(c.psChecked)
		toggleGoal(r)
	end)
	r.Check:SetScript("OnEnter", function(c)
		local goal = r.psGoal
		local tip = not goal and "" or (goal.ticked and L["Untick"]) or (goal.status == "done" and L["Done"]) or L["Tick it done"]
		W.Tooltip(c, "ANCHOR_TOP", tip, goal and goal.status == "done" and not goal.ticked and { L["The game counts this one itself."] } or nil)
		GF.HoverIn()
	end)
	r.Check:SetScript("OnLeave", function(c) W.HideTooltip(c) end)
	r.Skip = CreateFrame("Button", nil, r)
	r.Skip:SetHeight(18)
	W.Hover(r.Skip, 0.7)
	r.Skip.Label = T(r.Skip, "small", "textDim")
	r.Skip.Label:SetPoint("CENTER", r.Skip, "CENTER", 0, 0)
	r.Skip:SetScript("OnClick", function() skipGoal(r) end)
	r.Skip:SetScript("OnEnter", function(b)
		W.Color(b.Label, "text")
		local goal = r.psGoal
		local back = goal and (goal.dismissed or goal.unavailable == "skipped")
		W.Tooltip(b, "ANCHOR_TOP", back and L["Bring it back"] or L["Skip this optional goal"],
			{ back and L["It leads the arrow again."] or L["The arrow moves on; Undo brings it back."] })
		GF.HoverIn()
	end)
	r.Skip:SetScript("OnLeave", function(b)
		W.Color(b.Label, "textDim")
		W.HideTooltip(b)
	end)
	r.Skip:Hide()
	r.Share = CreateFrame("Button", nil, r)
	r.Share:SetHeight(18)
	W.Hover(r.Share, 0.7)
	r.Share.Label = T(r.Share, "small", "accent")
	r.Share.Label:SetPoint("CENTER", r.Share, "CENTER", 0, 0)
	r.Share:SetScript("OnClick", function(b)
		local P, goal = ns.Party, r.psGoal
		if P and goal and goal.quest then P.Share(goal.quest) end
	end)
	r.Share:SetScript("OnEnter", function(b)
		W.Color(b.Label, "text")
		W.Tooltip(b, "ANCHOR_TOP", L["Share with your party"], { L["Not on it: %s"]:format(table.concat(b.psNames or {}, ", ")) })
		GF.HoverIn()
	end)
	r.Share:SetScript("OnLeave", function(b)
		W.Color(b.Label, "accent")
		W.HideTooltip(b)
	end)
	r.Share:Hide()
	placeCheck(r)
	r.Alt = W.IconButton(r, "reload", 20, nil, function()
		local E, goal = Engine(), r.psGoal
		if not (E and goal and view) then return end
		if type(goal.alternatives) == "number" and goal.alternatives > 0 then
			if E.CycleCandidate then E.CycleCandidate(view.index, goal.index) end
		elseif E.CycleSpot then
			E.CycleSpot(view.index, goal.index)
		end
		local nav = ns.Nav
		if nav and nav.ReleaseTarget and E.GetStepIndex and E.GetStepIndex() == view.index then
			nav.ReleaseTarget()
			GF.UpdateTargets()
		end
	end, 11)
	r.Alt.psOnEnter = function(b)
		local goal = r.psGoal
		if goal and not (type(goal.alternatives) == "number" and goal.alternatives > 0) and type(goal.spots) == "number" then
			W.Tooltip(b, "ANCHOR_TOP", L["Next spot"], { string.format(L["%d spots in this area"], goal.spots) })
		else
			local n = goal and goal.alternatives or 0
			W.Tooltip(b, "ANCHOR_TOP", L["Choose another"], { n == 1 and L["1 other nearby"] or string.format(L["%d others nearby"], n) })
		end
		GF.HoverIn()
	end
	r.Alt:Hide()
	r:SetScript("OnClick", rowClick)
	r:SetScript("OnEnter", rowEnter)
	r:SetScript("OnLeave", rowLeave)
	rows[i] = r
	return r
end

local BAR_ROW, BAR_THICK = 13, 3

local function rowBar(r)
	local b = r.psBar
	if b then return b end
	b = CreateFrame("Frame", nil, r)
	b:SetHeight(BAR_ROW)
	b.Label = T(b, "small", "textDim")
	b.Label:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.Track = b:CreateTexture(nil, "ARTWORK")
	b.Track:SetTexture(Theme.Media("white"))
	b.Track:SetHeight(BAR_THICK)
	b.Track:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	W.Painter(b.Track, function(t) t:SetVertexColor(Theme.Wash("track")) end)
	b.Fill = b:CreateTexture(nil, "OVERLAY")
	b.Fill:SetTexture(Theme.Media("white"))
	b.Fill:SetHeight(BAR_THICK)
	b.Fill:SetPoint("LEFT", b.Track, "LEFT", 0, 0)
	b.Fill:SetWidth(0.01)
	r.psBar = b
	return b
end

local function paintRow(r, goal, pop, sameStep, current, noParty, noMissing, noEscort, who, aside, questHex)
	local sameGoal = sameStep and r.psGoal and r.psGoal.index == goal.index and r.psGoal.t == goal.t
	r.psGoal = goal
	local status = goal.status
	local done = status == "done"
	local skipped = status == "skipped"
	if goal.dismissed and not done then
		r.Icon:SetTexture(Theme.Media("skip"))
		r.Icon:SetTexCoord(0, 1, 0, 1)
		W.Color(r.Icon, skipped and "textMuted" or "textDim", skipped and 0.8 or nil)
	else
		-- the game's own coloured icon for the line's type (done and skipped lines dimmed; the tick shows done)
		GF.EntryIcon(r.Icon, goal.t)
		if done or skipped then r.Icon:SetVertexColor(1, 1, 1, 0.5) end
	end
	Theme.KitRowLit(r, current and not done and not skipped and not transparent(), nil, max(Theme.Metric("guideLitInset", 4), PAD - 6))
	r.Text:SetText(UI.GoalLine(goal, questHex))
	local warn = goal.pinOpen and not done and not skipped
	W.Color(r.Text, (done or skipped) and "textMuted" or (warn and "warning" or (aside and "textDim" or "text")))
	local sub = UI.GoalSubline(goal, person.Where:IsShown() and person.psPlace and person.psPlace.map or nil, noParty, noMissing, noEscort)
	if warn then
		local open = goal.pinOpen == "along" and L["Its objectives are still open."]
			or goal.pinOpen == "ticked" and L["Ticked by you, but the game still counts its objectives open: finish them first."]
			or L["Pinned: its objectives are still open."]
		sub = sub and (open .. "\n" .. sub) or open
	end
	if who and not goal.unavailable then sub = sub and (who .. "  \194\183  " .. sub) or who end
	r.Sub:SetText(sub or "")
	r.Sub:SetShown(sub ~= nil)
	W.Color(r.Sub, (goal.unavailable or goal.noticeText) and "textDim" or "textMuted")
	if UI.GearPick then UI.GearPick.Paint(r, goal) end
	local alts = type(goal.alternatives) == "number" and goal.alternatives > 0 and Engine() and Engine().CycleCandidate
	local spots = type(goal.spots) == "number" and goal.spots > 1 and Engine() and Engine().CycleSpot
	r.Alt:SetShown((alts or spots) and not done and not skipped and true or false)
	local frac, label = UI.GoalBar(goal)
	if frac and not skipped then
		local b = rowBar(r)
		b.Label:SetText(label or "")
		b.Label:SetShown(label ~= nil)
		W.Color(b.Fill, done and "success" or "accent", status == "pending" and 0.6 or 1)
		b.psFrom = (sameGoal and b:IsShown() and b.psFrac ~= frac) and b.psFrac or nil
		b.psFrac = frac
		b:Show()
	elseif r.psBar then
		r.psBar:Hide()
	end
	r.Check:SetShown(false)
	r.Dot:SetTexture(done and GF.TICK_DONE or GF.TICK_BOX)
	r.Dot:SetTexCoord(0, 1, 0, 1)
	r.psTickDone = done
	local ds = done and GF.TICK_DONE_SIZE or GF.TICK_BOX_SIZE
	r.Dot:SetSize(ds, ds)
	r.Dot:SetAlpha(skipped and 0.4 or 1)
	r.Check.psChecked = done
	r.Check:SetChecked(done)
	local locked = done and not goal.ticked
	if locked then r.Check:Disable() else r.Check:Enable() end
	r.Check:SetAlpha(locked and 0.45 or 1)
	local questSkipped = goal.unavailable == "skipped" and goal.t == "accept"
	local canSkip = questSkipped or goal.optional and (goal.dismissed or (not done and not skipped)) and Engine() and Engine().SkipGoal
	r.Skip:SetShown(canSkip and true or false)
	if canSkip then
		r.Skip.Label:SetText((goal.dismissed or questSkipped) and L["Undo"] or L["Skip"])
		r.Skip:SetWidth(floor(r.Skip.Label:GetStringWidth() + 12 + 0.5))
	end
	local shareTo = not noMissing and ns.Party and ns.Party.ShareFor and ns.Party.ShareFor(goal) or nil
	r.Share.psNames = shareTo
	r.Share:SetShown(shareTo ~= nil)
	if shareTo then
		r.Share.Label:SetText(L["Share"])
		r.Share:SetWidth(floor(r.Share.Label:GetStringWidth() + 12 + 0.5))
	end
	if pop then
		Anim.To(r.Icon, "size", ICON * 0.55, ICON, Anim.BASE, "back")
		Anim.To(r.Icon, "alpha", 0.2, 1, Anim.FAST, "out")
	elseif not Anim.IsRunning(r.Icon, "size") then
		r.Icon:SetSize(ICON, ICON)
	end
	r.psStatus = status
end

local function layoutBar(b, tw)
	local lw = 0
	if b.Label:IsShown() then lw = floor(b.Label:GetStringWidth() + 8 + 0.5) end
	local trackW = max(24, tw - lw)
	b:SetWidth(tw)
	b.Track:SetWidth(trackW)
	local w = max(0.01, trackW * b.psFrac)
	if b.psFrom then
		Anim.To(b.Fill, "width", max(0.01, trackW * b.psFrom), w, Anim.SLOW, "out")
		b.psFrom = nil
	elseif not Anim.IsRunning(b.Fill, "width") then
		b.Fill:SetWidth(w)
	end
end

local function measureRow(r, width)
	local right = 8
	local q2026 = Theme.Nolvus2026 and Theme.Nolvus2026()
	if q2026 then right = right + 26 end
	if r.Check:IsShown() then right = right + CHECK + 4 + CHECK_IN end
	if r.Skip:IsShown() then
		r.Skip:ClearAllPoints()
		r.Skip:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -3 - ROW_PAD)
		right = right + r.Skip:GetWidth() + 2
	end
	if r.Share:IsShown() then
		r.Share:ClearAllPoints()
		r.Share:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -3 - ROW_PAD)
		right = right + r.Share:GetWidth() + 2
	end
	if r.Alt:IsShown() then
		r.Alt:ClearAllPoints()
		r.Alt:SetPoint("TOPRIGHT", r, "TOPRIGHT", -(right - 4), -2 - ROW_PAD)
		right = right + 20
	end
	local tw = max(40, width - UI.STEP_TEXT_X - right)
	r.Text:SetWidth(tw)
	-- a line: tick, icon, then the wrapped text; its height is the text's height x 1.1 + 1
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", UI.STEP_TEXT_X, -2)
	local mid = -(2 + floor((r.Text:GetLineHeight() or 12) / 2 + 0.5))
	local ds = r.psTickDone and GF.TICK_DONE_SIZE or GF.TICK_BOX_SIZE
	r.Dot:SetSize(ds, ds)
	if q2026 then
		r.Dot:SetPoint("CENTER", r, "TOPRIGHT", -16, mid)
	else
		r.Dot:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_TICK_X, mid)
	end
	r.Icon:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_ICON_X, mid)
	local h = math.ceil(r.Text:GetStringHeight() * 1.1) + 1
	local above = r.Text
	local b = r.psBar
	if b and b:IsShown() then
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", r.Text, "BOTTOMLEFT", 0, -5)
		layoutBar(b, tw)
		h = h + 5 + BAR_ROW
		above = b
	end
	if UI.GearPick then h, above = UI.GearPick.Measure(r, tw, h, above) end
	if r.Sub:IsShown() then
		r.Sub:SetWidth(tw)
		r.Sub:ClearAllPoints()
		r.Sub:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -3)
		h = h + 3 + r.Sub:GetStringHeight()
	end
	return max(1, floor(h + 0.5))
end

local CARD = {
	hold = 0.75, stagger = 0.08, time = 0.3, fade = 0.6, reducedFade = 0.2, glow = 0.6,
	lineH = 24,
	minView = 72,
	ahead = 3,
	scrollStep = 48,
	barIdle = 1.5,
}
GF.CARD = CARD

local function twoLines(fs, rowH)
	local inset = max(0, (rowH - fs:GetLineHeight()) / 2)
	return inset, max(rowH, floor(fs:GetStringHeight() + inset * 2 + 0.5))
end

local model = { folded = {}, last = {}, open = {}, doneOpen = false, doneN = 0 }

local area = { items = {}, h = {}, n = 0 }

local fit = { fixed = 0, top = 0, outer = 0, room = math.huge, below = {}, rel = {}, n = 0, h = 0 }

local MIN_BODY_H = 40
local function sizeWindow(y)
	local natural = floor(fit.outer + y + 0.5)
	local fixed = GF.FixedHeight and GF.FixedHeight()
	-- your saved height is the most the window takes by itself: shorter content sizes it down
	-- (no empty band above the footer), longer content scrolls inside
	local height, limit = fixed and min(floor(fixed + 0.5), natural) or natural, fit.limit
	if limit and height > limit then height = max(floor(limit), floor(fit.outer + MIN_BODY_H + 0.5)) end
	local cut = height < natural
	if body.SetClipsChildren then body:SetClipsChildren(cut) end
	body:SetHeight(max(1, cut and height - fit.outer or y))
	F:SetHeight(height)
end

local fold = { list = {}, n = 0, of = {}, pool = {}, last = 0, serial = 0, glowAt = 0, driver = CreateFrame("Frame") }

local wholeStep, resetModel, contentHeight, fitGoals, followCurrent, inSight, cardLine, goalsWheel
do
	function wholeStep() return ns.Get("ui.wholeStep") and true or false end

	local function refreshTargets()
		if UI.NameTargets then UI.NameTargets.Refresh() end
	end

	function contentHeight()
		local h, items, hs = 0, area.items, area.h
		for i = 1, area.n do h = h + hs[i] * (items[i].psK or 1) end
		return h
	end

	local function itemTop(f)
		local y, items, hs = 0, area.items, area.h
		for i = 1, area.n do
			local o = items[i]
			if o == f then return y end
			y = y + hs[i] * (o.psK or 1)
		end
		return nil
	end
	GF.ItemTop = itemTop

	function GF.CardItems()
		local out = {}
		for i = 1, area.n do out[i] = area.items[i] end
		return out
	end

	local barIdleAt = 0
	-- (the bar no longer fades out: it stays visible while the list scrolls)
	local function barFade() end
	local function barWake()
		if not goals.psOver then return end
		local bar = goals.Bar
		if bar:GetAlpha() < 1 then Anim.To(bar, "alpha", bar:GetAlpha(), 1, Anim.FAST, "out") end
		barIdleAt = GetTime() + CARD.barIdle
		ns.After(CARD.barIdle, barFade)
	end
	GF.BarWake = barWake

	function fitGoals()
		local content = contentHeight()
		if InCombatLockdown and InCombatLockdown() then
			GF.layoutPending = true
			local viewH = max(0.01, (card:GetHeight() or 0) - fit.fixed)
			goals:SetHeight(viewH)
			goals.psContentH, goals.psViewH = content, viewH
			W.SetScrollContent(goals, content, viewH)
			local over = content > viewH + 0.5
			if over ~= goals.psOver then
				goals.psOver = over
				goals:EnableMouseWheel(over)
				barWake()
			end
			return
		end
		local viewH = min(content, max(CARD.minView, GF.TopRoom() - fit.fixed))
		goals:SetHeight(max(0.01, viewH))
		goals.psContentH, goals.psViewH = content, viewH
		W.SetScrollContent(goals, content, viewH)
		local over = content > viewH + 0.5
		if over ~= goals.psOver then
			goals.psOver = over
			goals:EnableMouseWheel(over)
			barWake()
		end
		local cardH = fit.fixed + viewH
		card:SetHeight(cardH)
		GF.PlaceTop(cardH)
	end

	local function scrollTo(to, snap)
		local cur = goals:GetVerticalScroll()
		to = min(max(0, (goals.psContentH or 0) - (goals.psViewH or 0)), max(0, to))
		if abs(to - cur) < 0.5 then return end
		barWake()
		if snap then
			Anim.Stop(goals, "value")
			W.ScrollTo(goals, to)
			refreshTargets()
		else
			Anim.To(goals, "value", cur, to, Anim.BASE, "out", refreshTargets)
		end
	end

	function goalsWheel(self, delta)
		Anim.Stop(self, "value")
		scrollTo(self:GetVerticalScroll() - delta * CARD.scrollStep, true)
	end

	function followCurrent(top)
		if not goals.psOver then
			if goals:GetVerticalScroll() ~= 0 then W.ScrollTo(goals, 0) end
			return
		end
		if top then
			Anim.Stop(goals, "value")
			W.ScrollTo(goals, 0)
		end
		local to = goals:GetVerticalScroll()
		for i = 1, area.n do
			local o = area.items[i]
			if o.psGoal and view and o.psGoal.index == view.current and not o.psFold then
				local y, h, viewH = itemTop(o), area.h[i], goals.psViewH
				if y < to then
					to = y
				elseif y + h > to + viewH then
					to = y + h - viewH
				end
				break
			end
		end
		scrollTo(to, false)
	end

	function inSight(f)
		if not goals.psOver then return true end
		local y = itemTop(f)
		if not y then return false end
		local top = goals:GetVerticalScroll()
		return y >= top - 0.5 and y + area.h[f.psAt] <= top + goals.psViewH + 0.5
	end

	local function lineClick(self)
		local key = self.psKey
		if key == "done" then
			model.doneOpen = not model.doneOpen
		else
			model.open[key] = (not model.open[key]) or nil
		end
		W.HideTooltip(self)
		GF.Refill()
	end

	local function lineEnter(self)
		local tips, list = {}, self.psGoals
		for i = 1, list and min(#list, 12) or 0 do tips[#tips + 1] = UI.GoalLine(list[i]) end
		local open = (self.psKey == "done" and model.doneOpen) or (self.psKey ~= "done" and model.open[self.psKey])
		tips[#tips + 1] = { open and L["Click to fold them away"] or L["Click to list them"], Theme.Accent() }
		W.Tooltip(self, tooltipAnchor(), self.psTitle or "", tips)
		GF.HoverIn()
		barWake()
	end

	local function lineLeave(self) W.HideTooltip(self) end

	function cardLine(i)
		local l = lines[i]
		if l then return l end
		local lh = CARD.lineH
		l = CreateFrame("Button", nil, goals.Child)
		l:SetHeight(lh)
		l.psLine = true
		W.Hover(l, 0.7)
		l.Icon = l:CreateTexture(nil, "ARTWORK")
		l.Icon:SetSize(13, 13)
		l.Icon:SetPoint("CENTER", l, "TOPLEFT", UI.STEP_ICON_X, -lh / 2)
		l.Text = T(l, "label", "textDim")
		l.Text:SetWordWrap(true)
		l.Text:SetMaxLines(2)
		l.Text:SetJustifyH("LEFT")
		l.Text:SetPoint("TOPLEFT", l, "TOPLEFT", UI.STEP_TEXT_X, -twoLines(l.Text, lh))
		l.Chevron = l:CreateTexture(nil, "ARTWORK")
		l.Chevron:SetSize(10, 10)
		l.Chevron:SetPoint("CENTER", l, "TOPRIGHT", -8, -lh / 2)
		W.Color(l.Chevron, "textMuted")
		l:SetScript("OnClick", lineClick)
		l:SetScript("OnEnter", lineEnter)
		l:SetScript("OnLeave", lineLeave)
		lines[i] = l
		return l
	end

	local EASE_OUT = Anim.EASE.out

	function fold.step()
		local now = GetTime()
		local reduced = Anim.Reduced()
		local dur = reduced and CARD.reducedFade or CARD.time
		local list = fold.list
		local moved, landed = false, false
		local i = 1
		while i <= fold.n do
			local rec = list[i]
			local r = rec.row
			if r and r.psFold ~= rec then r = nil end
			local t = now - rec.at
			if t >= dur then
				list[i] = list[fold.n]
				list[fold.n] = nil
				fold.n = fold.n - 1
				fold.of[rec.goal] = nil
				model.folded[rec.goal] = true
				if r then
					r:SetAlpha(0)
					r.psFold = nil
				end
				rec.row = nil
				fold.pool[#fold.pool + 1] = rec
				landed = true
			else
				if t > 0 and r then
					local p = t / dur
					if reduced then
						rec.a = 1 - p
						r:SetAlpha(rec.a)
					else
						local u = 1 - p
						local k = u * u * u
						rec.k, rec.a = k, max(0, 1 - p / CARD.fade)
						r:SetAlpha(rec.a)
						r.psK = k
						r:SetHeight(max(0.01, area.h[r.psAt] * k))
						local g = fold.grow
						if rec.grow and g then
							g.psK = 1 - k
							g:SetHeight(max(0.01, CARD.lineH * (1 - k)))
							g:SetAlpha(1 - k)
						end
						moved = true
					end
				end
				i = i + 1
			end
		end
		local gl = fold.glow
		if gl then
			local p = (now - fold.glowAt) / CARD.glow
			if p >= 1 then
				W.Color(gl.Text, "textDim")
				fold.glow = nil
			else
				local e = EASE_OUT(p)
				local ar, ag, ab = Theme.Accent()
				local dr, dg, db = Theme.Color("textDim")
				gl.Text:SetTextColor(ar + (dr - ar) * e, ag + (dg - ag) * e, ab + (db - ab) * e)
			end
		end
		if moved then fitGoals() end
		if landed then GF.Refill() end
		if fold.n == 0 and not fold.glow then fold.driver:SetScript("OnUpdate", nil) end
	end

	function fold.run()
		fold.tick = fold.tick or ns.Safe(fold.step)
		if fold.driver:GetScript("OnUpdate") ~= fold.tick then fold.driver:SetScript("OnUpdate", fold.tick) end
	end

	function fold.start(gi)
		local pool = fold.pool
		local rec = pool[#pool]
		if rec then pool[#pool] = nil else rec = {} end
		local at = max(GetTime() + CARD.hold, fold.last + CARD.stagger)
		fold.last = at
		rec.goal, rec.at, rec.row, rec.grow, rec.k, rec.a, rec.pop = gi, at, nil, nil, nil, nil, true
		fold.n = fold.n + 1
		fold.list[fold.n] = rec
		fold.of[gi] = rec
		fold.run()
		return rec
	end

	function fold.drop(rec)
		local r = rec.row
		if r and r.psFold == rec then
			r.psFold, r.psK = nil, nil
			r:SetAlpha(1)
		end
		rec.row = nil
		fold.of[rec.goal] = nil
		local list = fold.list
		for i = 1, fold.n do
			if list[i] == rec then
				list[i] = list[fold.n]
				list[fold.n] = nil
				fold.n = fold.n - 1
				break
			end
		end
		fold.pool[#fold.pool + 1] = rec
	end

	function GF.Folding() return fold.driver:GetScript("OnUpdate") ~= nil end

	local function wipe(t) for k in pairs(t) do t[k] = nil end end

	function resetModel()
		while fold.n > 0 do fold.drop(fold.list[fold.n]) end
		wipe(model.folded)
		wipe(model.last)
		wipe(model.open)
		model.doneOpen, model.doneN = false, 0
		fold.grow, fold.last = nil, 0
		if fold.glow then W.Color(fold.glow.Text, "textDim") end
		fold.glow = nil
	end
end

---------------------------------------------------------------------------
-- The focus header: who to talk to now (or the field step's title)
---------------------------------------------------------------------------

local function groupPlace(group)
	if group.map and group.x then return group end
	for _, gi in ipairs(group.goals or {}) do
		local g = view.goals[gi]
		if g and g.map and g.x and g.status ~= "na" then return g end
	end
	return nil
end

local GROUP_VERB = { npc = "talk", object = "interact", here = "goto" }

local function personMarked(t)
	if person.psPerson and isTarget(person.psPlace, t) then return true end
	local hg = person.psHeaderGoal
	return hg ~= nil and hg.status ~= "done" and hg.status ~= "skipped" and isTarget(hg, t)
end

local function paintPerson(group)
	local kind = group.kind or "here"
	local verb = GROUP_VERB[kind] or "goto"
	person.Icon:SetTexture(Theme.VerbIcon(verb))
	W.Color(person.Icon, "textDim")
	person.Name:SetText(UI.GroupName(view, group))
	W.Color(person.Name, kind == "here" and "text" or (kind == "object" and "object" or "npc"))
	local place = groupPlace(group)
	local where = place and UI.MapName(place.map) or nil
	person.Where:SetText(where or "")
	person.Where:SetShown(where ~= nil)
	person.psPlace = place
	person.psLabel = UI.GroupName(view, group)
	person.psPerson = kind ~= "here"
	person.Mark:SetShown(personMarked(targetOf()))
	local hg = person.psHeaderGoal
	local pdone = group.done or (hg ~= nil and hg.status == "done")
	person.Dot:SetTexCoord(pdone and 0.25 or 0, pdone and 0.5 or 0.25, 0, 1)
end

local function personEnter(self)
	self.Hover:Show()
	local lines = {}
	if self.psPlace then
		lines[#lines + 1] = { left = L["Location"], right = string.format("%s  %.1f, %.1f", UI.MapName(self.psPlace.map) or "", self.psPlace.x, self.psPlace.y) }
		local r, g, b = Theme.Accent()
		lines[#lines + 1] = { L["Click to point the arrow here"], r, g, b }
	end
	if view and view.title and view.title ~= self.psLabel then lines[#lines + 1] = view.title end
	W.Tooltip(self, tooltipAnchor(), self.psLabel or "", lines)
	GF.HoverIn()
end

local function personLeave(self)
	self.Hover:Hide()
	W.HideTooltip(self)
end

---------------------------------------------------------------------------
-- Upcoming steps (off by default; collapsed when on)
---------------------------------------------------------------------------

local function upRow(i)
	local r = upRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, upnext.List.Child)
	r:SetHeight(UP_ROW)
	W.Hover(r)
	r.Num = T(r, "number", "textMuted")
	r.Num:SetJustifyH("RIGHT")
	r.Num:SetWidth(22)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(13, 13)
	W.Color(r.Icon, "textMuted")
	r.Text = T(r, "label", "textDim")
	r.Text:SetWordWrap(true)
	r.Text:SetMaxLines(2)
	r.Icon:Hide()
	r.Text:Hide()
	r.Lines = {}
	r:SetScript("OnClick", function(self)
		local E = Engine()
		if E and E.Goto and self.psIndex then E.Goto(self.psIndex) end
	end)
	r:SetScript("OnEnter", function(self)
		W.Tooltip(self, tooltipAnchor(), self.psSummary or "", { { L["Click to jump to this step"], Theme.Accent() } })
		GF.HoverIn()
	end)
	r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	upRows[i] = r
	return r
end

local function upcomingOpen() return ns.Get("ui.upcomingOpen") and true or false end

local ALONG_MAX = 6

local function alongRow(i)
	local r = alongRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, along)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetHeight(UP_ROW)
	W.Hover(r)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(13, 13)
	W.Color(r.Icon, "textMuted")
	r.Text = T(r, "label", "textDim")
	r.Text:SetWordWrap(true)
	r.Text:SetMaxLines(2)
	r:SetScript("OnClick", function(self, button)
		local E = Engine()
		if button == "RightButton" then
			if self.psPin and E and E.PinQuest then E.PinQuest(self.psPin, false) end
			return
		end
		if E and E.AimAlong and self.psStep then E.AimAlong(self.psStep, self.psGoal) end
	end)
	r:SetScript("OnEnter", function(self)
		local lines = {}
		if self.psPlace then lines[#lines + 1] = { L["Click to point the arrow here"], Theme.Accent() } end
		if self.psPin then lines[#lines + 1] = { L["Pinned by you. Right-click to unpin."], Theme.Color("textDim") } end
		W.Tooltip(self, tooltipAnchor(), self.psTitle or "", lines)
		GF.HoverIn()
	end)
	r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	alongRows[i] = r
	return r
end

---------------------------------------------------------------------------
-- Tab strip
---------------------------------------------------------------------------

local function tabsOf(E)
	if not (E and E.GetTabs) then return nil, nil end
	local ok, tabs, active = pcall(E.GetTabs)
	if not ok or type(tabs) ~= "table" then return nil, nil end
	return tabs, active
end

local function tabMenu(self)
	local E = Engine()
	local i = self.psIndex
	local tabs = tabsOf(E) or {}
	W.ShowMenu(self, {
		{ text = L["Choose guide"], icon = "search", onClick = function()
			if E.SelectTab and not self.psActive then E.SelectTab(i) end
			UI.ShowPicker()
		end },
		{ text = L["Close tab"], icon = "close", onClick = function() E.CloseTab(i) end },
		{ text = L["Move left"], icon = "chevron-left", disabled = i <= 1, onClick = function() E.MoveTab(i, i - 1) end },
		{ text = L["Move right"], icon = "chevron-right", disabled = i >= #tabs, onClick = function() E.MoveTab(i, i + 1) end },
	}, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 0, y = -2 })
end

local TAB_TEXT_X = 27
local TAB_RANGE_GAP = 4
local TAB_CLOSE_PAD = 20
local TAB_CLOSE_REST = 0.35
local function layoutTab(b)
	local room = b:GetWidth() - TAB_TEXT_X - TAB_CLOSE_PAD
	local rangeW = b.psRange and (floor(b.Range:GetStringWidth() + 1) + TAB_RANGE_GAP) or 0
	local fits = rangeW <= room
	local titleW = fits and min(b.psTitleW, room - rangeW) or 0
	b.Label:SetShown(titleW >= 1)
	if titleW >= 1 then b.Label:SetWidth(titleW) end
	b.Range:SetShown(b.psRange and fits or false)
	b.Range:ClearAllPoints()
	b.Range:SetPoint("LEFT", b.Icon, "RIGHT", 6 + (titleW >= 1 and titleW + TAB_RANGE_GAP or 0), 0)
end

-- (also in the quest tracker's spot: Grow upward pins the bottom there too, TrackerSlot.Place)
local function barsBottom()
	if ns.Get("tabPosition") == "bottom" then return true end
	return ns.Get("ui.growUp") and ns.Get("ui.barsBottom") and true or false
end

local function tabButton(i)
	local b = tabButtons[i]
	if b then return b end
	b = CreateFrame("Button", nil, strip)
	b:SetHeight(TAB_H)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
	b.Selected = b:CreateTexture(nil, "BACKGROUND")
	b.Selected:SetTexture(Theme.Media("white"))
	b.Selected:SetAllPoints(b)
	W.Painter(b.Selected, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
	W.Hover(b, 0.7)
	b.Bar = b:CreateTexture(nil, "OVERLAY")
	b.Bar:SetTexture(Theme.Media("white"))
	b.Bar:SetHeight(2)
	local edge = barsBottom() and "TOP" or "BOTTOM"
	b.Bar:SetPoint(edge .. "LEFT", b, edge .. "LEFT", 0, 0)
	b.Bar:SetPoint(edge .. "RIGHT", b, edge .. "RIGHT", 0, 0)
	W.Color(b.Bar, "accent")
	b.Icon = b:CreateTexture(nil, "ARTWORK")
	b.Icon:SetSize(12, 12)
	b.Icon:SetPoint("LEFT", b, "LEFT", 9, 0)
	b.Label = T(b, "small", "textDim")
	b.Label:SetPoint("LEFT", b.Icon, "RIGHT", 6, 0)
	b.Range = T(b, "small", "textMuted")
	b.Close = W.IconButton(b, "close", 16, L["Close tab"], function(self)
		local E = Engine()
		if E and E.CloseTab then E.CloseTab(self:GetParent().psIndex) end
	end, 9)
	b.Close:SetPoint("RIGHT", b, "RIGHT", -3, 0)
	-- the cross shows only while the pointer is over its tab
	b.Close:SetAlpha(1)
	b.Close:Hide()
	b.Close.psOnLeave = function(c) if not c:GetParent():IsMouseOver() then c:Hide() end end
	b:SetScript("OnClick", function(self, button)
		local E = Engine()
		if not E then return end
		if button == "RightButton" then return tabMenu(self) end
		if button == "MiddleButton" and E.CloseTab then return E.CloseTab(self.psIndex) end
		if E.SelectTab and not self.psActive then E.SelectTab(self.psIndex) end
	end)
	b:SetScript("OnEnter", function(self)
		self.Close:Show()
		local lines = {}
		if self.psMeta and self.psMeta ~= "" then lines[#lines + 1] = self.psMeta end
		if self.psProgress then lines[#lines + 1] = self.psProgress end
		lines[#lines + 1] = { L["Right-click for tab options"], Theme.Accent() }
		W.Tooltip(self, "ANCHOR_TOP", self.psTitle or "", lines)
		GF.HoverIn()
	end)
	b:SetScript("OnLeave", function(self)
		if not self.Close:IsMouseOver() then self.Close:Hide() end
		W.HideTooltip(self)
	end)
	tabButtons[i] = b
	return b
end

local CATEGORY_ICON = {
	Leveling = "icon-level", Class = "icon-train", Professions = "icon-craft", Reputation = "icon-rep", Legacy = "icon-achieve",
	Exploration = "icon-explore", Collectibles = "star", Miscellaneous = "icon-treasure", Dungeons = "icon-kill",
}
GF.CATEGORY_ICON = CATEGORY_ICON

function GF.RenderTabs()
	if not F then return end
	local tabs, active = tabsOf(Engine())
	local n = tabs and #tabs or 0
	strip.psCount = n
	local left = GF.TabsLeft() and GF.sideTabs
	if left then GF.PlaceSideTabs() end
	local host = left and GF.sideTabs or strip
	-- the first tab starts inside the frame's edge, clear of the bevelled corner
	local x0 = left and (GF.CrestDrop() + 4) or max(1, F.psFrameInset or 1)
	local avail = F:GetWidth() - (left and 2 or 2 * x0) - 30
	local fitN = left and n or max(1, floor(avail / GF.TAB_MIN_W))
	if n > fitN then
		avail = avail - GF.MORE_W
		fitN = max(1, floor(avail / GF.TAB_MIN_W))
	end
	local vis, hidden = {}, {}
	for i = 1, min(n, fitN) do vis[i] = true end
	if active and n > fitN and active > fitN then
		vis[fitN] = nil
		vis[active] = true
	end
	for i = 1, n do if not vis[i] then hidden[#hidden + 1] = i end end
	GF.hiddenTabs = hidden
	local m = n - #hidden
	-- every tab one size, whatever its title (the title is cut short; the tooltip has it in full)
	local share = m > 0 and floor(avail / m) or 0
	local activeW = min(TAB_MAX_W, share)
	local otherW = activeW
	-- side tabs share the tracker's height (under the crest, the + at the bottom): the strip runs
	-- from the tracker's top to its bottom and the tabs fill it
	local sideLen
	if left and n > 0 then
		local room = floor((F:GetHeight() or 0) - x0 - 30 - 3 * (n - 1))
		sideLen = max(0, floor(room / n) - 44)
	end
	local G = ns.Guides
	local x = x0
	for i = 1, n do
		local t = tabs[i]
		local b = tabButton(i)
		if b:GetParent() ~= host then b:SetParent(host) end
		b.psHiddenTab = not vis[i] or nil
		b.psIndex = i
		b.psActive = i == active
		b.psTitle = t.title or t.guideId
		local guide = G and G.Get and G.Get(t.guideId)
		b.psMeta = guide and UI.GuideMeta(guide) or nil
		local total = t.total or t.stepCount
		b.psProgress = (t.done and total and total > 0) and string.format(L["%d of %d steps done"], t.done, total) or nil
		b.Label:SetText(b.psTitle)
		b.Label:SetWidth(0)
		b.psTitleW = floor(b.Label:GetStringWidth() + 1)
		local lv = (guide and UI.LevelRange(guide.minLevel, guide.maxLevel))
			or ((t.minLevel or t.maxLevel) and UI.LevelRange and UI.LevelRange(t.minLevel, t.maxLevel))
		local range = lv and ("(" .. lv .. ")") or nil
		if range and b.psTitle and b.psTitle:find(range, 1, true) then range = nil end
		b.psRange = range
		b.Range:SetText(b.psRange or "")
		b.Icon:SetTexture(Theme.Media(CATEGORY_ICON[t.category] or "icon-level"))
		W.Color(b.Label, b.psActive and "text" or "textMuted")
		W.Color(b.Range, b.psActive and "textDim" or "textMuted")
		W.Color(b.Icon, b.psActive and "accent" or "textMuted")
		b.Selected:SetShown(b.psActive)
		b.Bar:SetShown(b.psActive)
		GF.PaintTab(b)
		local w = left and GF.SideW() or (b.psActive and activeW or otherW)
		b:SetWidth(w)
		if left then GF.VTab(b, min(sideLen, max(60, (b.psTitleW or 80) + 10))) else GF.HTab(b); layoutTab(b) end
		b:ClearAllPoints()
		b.Bar:ClearAllPoints()
		if left then
			-- (the lit bar runs along the edge against the tracker)
			local face = GF.sideRight and "LEFT" or "RIGHT"
			b:SetPoint("TOP" .. face, host, "TOP" .. face, 0, -x)
			b.Bar:SetPoint("TOP" .. face, b, "TOP" .. face, 0, 0)
			b.Bar:SetPoint("BOTTOM" .. face, b, "BOTTOM" .. face, 0, 0)
			b.Bar:SetWidth(3)
			x = x + b:GetHeight() + 3
		else
			b:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", x, 0)
			local edge = barsBottom() and "TOP" or "BOTTOM"
			b.Bar:SetPoint(edge .. "LEFT", b, edge .. "LEFT", 0, 0)
			b.Bar:SetPoint(edge .. "RIGHT", b, edge .. "RIGHT", 0, 0)
			b.Bar:SetHeight(2)
			if vis[i] then x = x + w end
		end
		b:SetShown(vis[i] and true or false)
	end
	for i = n + 1, #tabButtons do tabButtons[i]:Hide() end
	local more = strip.More
	if more then
		if more:GetParent() ~= host then more:SetParent(host) end
		more:ClearAllPoints()
		more:SetShown(#hidden > 0 and not left)
		if #hidden > 0 and not left then
			more:SetSize(GF.MORE_W, TAB_H)
			more:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", x, 0)
			more.psTip = (#hidden == 1 and L["1 more tab"] or string.format(L["%d more tabs"], #hidden))
			x = x + GF.MORE_W
		end
	end
	if strip.Add:GetParent() ~= host then strip.Add:SetParent(host) end
	strip.Add:ClearAllPoints()
	if left then
		strip.Add:SetPoint("TOP", host, GF.sideRight and "TOPLEFT" or "TOPRIGHT", (GF.sideRight and 1 or -1) * (GF.SideW() + GF.SideHidden()) / 2, -x)
	else
		strip.Add:SetPoint("LEFT", strip, "BOTTOMLEFT", x + 2, TAB_H / 2)
	end
	local full = n >= 6
	W.SetIconState(strip.Add, false, not full)
	strip.Add.psTip = full and L["Six tabs is the limit"] or L["Open a guide in a new tab"]
end

local SKIPPED_SECONDS = 20
local notices = { questSkip = nil, stepSkip = nil, skipped = nil, away = nil, outlevel = nil, train = nil, riding = nil, classQuest = nil }
GF.notices = notices

local function awayNotice(E, g)
	if not (E.GetLiveStep and view and g) then return nil end
	local index, live = E.GetStepIndex(), E.GetLiveStep()
	if not index or index ~= view.index or index == live then return nil end
	if not view.skipped and not live then return nil end
	local a = { guideId = g.id, index = index, live = live, skipped = view.skipped and true or false }
	if notices.away == g.id .. ":" .. index then return nil end
	return a
end

local function nearbyTrip()
	local Nearby = ns.Nav and ns.Nav.nearby
	return Nearby and Nearby.Trip and Nearby.Trip() or nil
end

function GF.EndOffer(E, g)
	if not (g and E and E.GuideEnded and E.GetLiveStep and E.GetLiveStep() ~= nil) then return nil end
	if notices.endSeen == g.id or not E.GuideEnded(g.id) then return nil end
	local G = ns.Guides
	local nextId = E.NextGuide and E.NextGuide(g.id)
	local nextGuide = nextId and G and G.Get and G.Get(nextId)
	if nextGuide then
		local lv = UI.LevelRange(nextGuide.minLevel, nextGuide.maxLevel)
		return { guideId = g.id, label = (nextGuide.title or nextId) .. (lv and (" (" .. lv .. ")") or "") }
	end
	local choice = E.GetRouteChoice and E.GetRouteChoice(g.id)
	if choice and #choice.options >= 2 then return { guideId = g.id, choose = true } end
	return nil
end

local function bannerNotice()
	local E = Engine()
	local g = E and E.GetGuide and E.GetGuide()
	local t = nearbyTrip()
	if t then return "trip", t end
	if notices.questSkip then return "questSkip", notices.questSkip end
	local c = notices.continued
	if c and g ~= nil and g.id == c.to then return "continued", c end
	local lq, ltitle
	if E and E.LostQuestion then lq, ltitle = E.LostQuestion() end
	if lq then return "lost", { quest = lq, title = ltitle } end
	local gq, gtitle
	if E and E.GroupQuestion then gq, gtitle = E.GroupQuestion() end
	if gq then return "group", { quest = gq, title = gtitle } end
	local k = notices.stepSkip
	if k and g ~= nil and g.id == k.guideId and (not view or view.index ~= k.step) then return "stepSkip", k end
	local s = notices.skipped
	if s and g ~= nil and g.id == s.guideId and E.GetStepIndex() == s.to then return "skipped", s end
	local a = E and awayNotice(E, g)
	if a then return "away", a end
	local lo = g ~= nil and view and E.GetLiveStep and view.index == E.GetLiveStep() and ns.RoutePlan and ns.RoutePlan.LogOverflow()
	if lo and notices.logSeen ~= g.id .. ":" .. view.index then
		lo.key = g.id .. ":" .. view.index
		return "log", lo
	end
	local en = GF.EndOffer(E, g)
	if en then return "ended", en end
	local o = notices.outlevel
	if o and g ~= nil and g.id == o.guideId then return "outlevel", o end
	if notices.train then return "train", notices.train end
	if notices.riding then return "riding", notices.riding end
	if notices.classQuest then return "classQuest", notices.classQuest end
	local Q = ns.QoL
	local bags = Q and Q.Space and Q.Space.Banner and Q.Space.Banner()
	if bags then return "bags", bags end
	local wear = Q and Q.Wear and Q.Wear.Offer and Q.Wear.Offer()
	if wear then return "wear", wear end
	return nil
end
GF.BannerNotice = bannerNotice

function GF.SkipStep()
	local E = Engine()
	if E and E.Skip and E.GetGuide and E.GetGuide() then E.Skip() end
end

function GF.LookAt(i)
	local E = Engine()
	if not (E and E.GetStepIndex and E.Next and E.Prev and type(i) == "number") then return end
	for _ = 1, E.GetStepCount() do
		local at = E.GetStepIndex()
		if not at or at == i then return end
		if at < i then E.Next() else E.Prev() end
		if E.GetStepIndex() == at then return end
	end
end

local SCRUB_BACK = 4
local scrubAt
function GF.Scrub(delta)
	local E = Engine()
	if not (E and E.GetStepIndex and E.GetLiveStep and E.GetStepIndex()) then return end
	local n = ns.Compat.IsShiftKeyDown() and 10 or 1
	GF.LookAt(math.max(1, math.min(E.GetStepCount(), E.GetStepIndex() + (delta > 0 and -n or n))))
	local at = E.GetStepIndex()
	scrubAt = at
	ns.After(SCRUB_BACK, function()
		local live = E.GetLiveStep()
		if scrubAt == at and E.GetStepIndex() == at and live and at ~= live then
			scrubAt = nil
			GF.LookAt(live)
		end
	end)
end

local OVERVIEW_BEFORE, OVERVIEW_AFTER = 5, 10
function GF.ShowOverview(anchor)
	local E = Engine()
	local at = E and E.GetStepIndex and E.GetStepIndex()
	if not at then return end
	scrubAt = nil
	local live, count, items = E.GetLiveStep(), E.GetStepCount(), {}
	for i = math.max(1, at - OVERVIEW_BEFORE), math.min(count, at + OVERVIEW_AFTER) do
		local v = not UI.StepHidden(i) and E.GetStepView(i)
		if v and v.status ~= "na" then
			local no = UI.StepNo(i)
			local title = (v.title and v.title ~= "") and v.title or string.format(L["Step %d"], no)
			items[#items + 1] = {
				text = no .. "  " .. title,
				icon = i == live and "chevron-right" or nil,
				checked = v.status == "done" or nil,
				color = (v.status == "done" or v.status == "skipped") and "textMuted" or (i == at and "accent" or nil),
				onClick = function() GF.LookAt(i) end,
			}
		end
	end
	if #items > 0 then W.ShowMenu(anchor, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 260 }) end
end

ns.On("PLAYER_SKIPPED_STEP", function(guideId, step)
	if not F or type(step) ~= "number" then return end
	local G = ns.Guides
	local g = G and G.Get and G.Get(guideId)
	local st = g and g.steps and g.steps[step]
	local notice = { guideId = guideId, step = step, title = st and st.title }
	notices.stepSkip = notice
	if ns.IsLoggedIn() then GF.Layout() end
	ns.After(SKIPPED_SECONDS, function()
		if notices.stepSkip == notice then
			notices.stepSkip = nil
			if F and ns.IsLoggedIn() then GF.Layout() end
		end
	end)
end)

ns.On("PLAYER_SKIPPED_QUEST", function(questID, title)
	if not F or type(questID) ~= "number" then return end
	local notice = { quest = questID, title = title }
	notices.questSkip = notice
	if ns.IsLoggedIn() then GF.Layout() end
	ns.After(SKIPPED_SECONDS, function()
		if notices.questSkip == notice then
			notices.questSkip = nil
			if F and ns.IsLoggedIn() then GF.Layout() end
		end
	end)
end)

local function trainerPlace(t)
	local zone = t.map and UI.MapName(t.map) or nil
	if t.npcName and zone then return t.npcName .. ", " .. zone end
	return t.npcName or zone
end

local function placeLink(link, text, x, y)
	link.Label:SetText(text)
	link:SetWidth(floor(link.Label:GetStringWidth() + 16 + 0.5))
	link:ClearAllPoints()
	link:SetPoint("TOPLEFT", banner.Text, "BOTTOMLEFT", x, y)
	link:Show()
	return link:GetWidth()
end

function GF.LayoutBanner(width)
	local kind, n = bannerNotice()
	banner.psKind = kind
	banner.Jump.psDefault = (kind == "group" or kind == "lost") or nil
	banner.Text:SetWidth(width - PAD * 2 - 21 - 24)
	banner.Later:Hide()
	if kind == "skipped" then
		banner.Icon:SetTexture(Theme.Media("skip"))
		local lines = {}
		for i, k in ipairs(n.skips) do
			lines[i] = string.format(L["Skipped %s"], k.title or "") .. (k.text and ("  \194\183  " .. k.text) or "")
		end
		banner.Text:SetText(table.concat(lines, "\n"))
		banner.Jump:Hide()
		banner.Close:Show()
		local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
		banner:SetHeight(h)
		return h
	elseif kind == "continued" then
		banner.Icon:SetTexture(Theme.Media("check"))
		banner.Text:SetText(string.format(L["%s complete \226\128\148 continuing with %s"], n.fromTitle, n.toTitle))
		banner.Jump:Hide()
		banner.Close:Show()
		local h = floor(9 + banner.Text:GetStringHeight() + 9 + 0.5)
		banner:SetHeight(h)
		return h
	elseif kind == "questSkip" then
		banner.Icon:SetTexture(Theme.Media("skip"))
		banner.Text:SetText(string.format(L["Skipped %s"], n.title or L["the quest"]) .. "  \194\183  " .. L["and the quests that follow from it"])
		placeLink(banner.Jump, L["Undo"], 0, -4)
		banner.Close:Show()
	elseif kind == "lost" then
		banner.Icon:SetTexture(Theme.Media("icon-accept"))
		banner.Text:SetText(string.format(L["%s is no longer in your quest log."], n.title or L["the quest"]) .. "\n" .. L["The guide stays here until you choose."])
		local w = placeLink(banner.Jump, L["Go back for it"], 0, -4)
		placeLink(banner.Later, L["Skip it and what follows"], w + 10, -4)
		banner.Close:Hide()
	elseif kind == "log" then
		banner.Icon:SetTexture(Theme.Media("icon-accept"))
		local text = string.format(L["Quest log full: this step takes %d, and there is room for %d."], n.take, n.free)
		local names = {}
		for i, d in ipairs(n.drop) do names[i] = d.title or ("#" .. d.quest) end
		if #names > 0 then text = text .. "\n" .. string.format(L["Room to make: %s"], table.concat(names, ", ")) end
		banner.Text:SetText(text)
		placeLink(banner.Jump, L["Make room"], 0, -4)
		banner.Close:Show()
	elseif kind == "group" then
		banner.Icon:SetTexture(Theme.Media("icon-kill"))
		banner.Text:SetText(string.format(L["Group quest: %s"], n.title or "") .. "\n" .. L["It needs a group. Skip it and the guide keeps to the solo route."])
		local w = placeLink(banner.Jump, L["Skip it"], 0, -4)
		placeLink(banner.Later, L["Do it with a group"], w + 10, -4)
		banner.Close:Hide()
	elseif kind == "stepSkip" then
		banner.Icon:SetTexture(Theme.Media("skip"))
		local what = string.format(L["Step %d"], UI.StepNo(n.step))
		if n.title and n.title ~= "" then what = what .. "  \194\183  " .. n.title end
		banner.Text:SetText(string.format(L["Skipped %s"], what))
		placeLink(banner.Jump, L["Undo"], 0, -4)
		banner.Close:Show()
	elseif kind == "away" then
		banner.Icon:SetTexture(Theme.Media(n.skipped and "skip" or (n.live and n.index > n.live and "chevron-right" or "chevron-left")))
		if n.skipped then
			banner.Text:SetText(L["You skipped this step."])
			placeLink(banner.Jump, L["Unskip it"], 0, -4)
		else
			local live = UI.StepNo(n.live)
			banner.Text:SetText(string.format(n.index > n.live and L["Looking ahead. The guide is at step %d."]
				or L["Looking back. The guide is at step %d."], live))
			placeLink(banner.Jump, string.format(L["Back to step %d"], live), 0, -4)
		end
		banner.Close:Show()
	elseif kind == "trip" then
		banner.Icon:SetTexture(Theme.Media("icon-goto"))
		banner.Text:SetText(string.format(L["On the way to %s (%s)."], n.name or "", n.label or ""))
		placeLink(banner.Jump, L["Back to the guide"], 0, -4)
		banner.Close:Hide()
	elseif kind == "ended" then
		banner.Icon:SetTexture(Theme.Media("check"))
		banner.Text:SetText(L["You've reached the end of this guide."])
		placeLink(banner.Jump, n.choose and L["Choose where to go next"] or string.format(L["Start %s"], n.label), 0, -4)
		banner.Close:Show()
	elseif kind == "outlevel" then
		banner.Icon:SetTexture(Theme.Media("icon-level"))
		banner.Text:SetText(L["You have outlevelled this guide."])
		local E = Engine()
		n.choiceFrom = n.to and E and E.RouteChoiceFor and E.RouteChoiceFor(n.to) or nil
		placeLink(banner.Jump, n.choiceFrom and L["Choose where to level next"] or string.format(L["Jump to %s"], n.title or ""), 0, -4)
		banner.Close:Show()
	elseif kind == "train" then
		banner.Icon:SetTexture(Theme.Media("icon-train"))
		local class = UI.PlayerClass and UI.PlayerClass() or nil
		local parts = { string.format(L["Level %d"], n.level or 0),
			class and string.format(L["new %s skills"], class) or L["new class skills"] }
		local place = n.trainer and trainerPlace(n.trainer)
		if place then parts[#parts + 1] = place end
		local text = table.concat(parts, "  \194\183  ")
		local E = Engine()
		local steps, title
		if E and E.GuideTrainStop then steps, title = E.GuideTrainStop() end
		if steps == false then
			text = text .. "\n" .. L["The guide has no class training ahead."]
		elseif steps and steps > 1 then
			text = text .. "\n" .. string.format(L["The guide trains you in %d steps"], steps)
				.. (title and title ~= "" and (" (" .. title .. ")") or "") .. "."
		end
		banner.Text:SetText(text)
		local w = placeLink(banner.Jump, L["Show"], 0, -4)
		placeLink(banner.Later, L["Later"], w + 10, -4)
		banner.Close:Hide()
	elseif kind == "riding" then
		banner.Icon:SetTexture(Theme.Media("icon-mount"))
		local copper = GetMoney and GetMoney() or 0
		local cost = n.cost or 0
		local canAfford = n.classKind ~= nil or copper >= cost
		local DOT = "  \194\183  "
		local title, body
		if n.classKind == "WARLOCK" then
			title = L["Level 40: class mount (Warlock)"]
			body  = L["Summon Felsteed quest chain (Strahad Farsan, Ratchet); riding trainer otherwise."]
		elseif n.classKind == "PALADIN" then
			title = L["Level 40: class mount (Paladin)"]
			body  = L["Tome of Nobility quest chain (Lord Grayson Shadowbreaker, Stormwind); riding trainer otherwise."]
		else
			title = n.tier == 1 and L["Level 40: you can learn to ride"] or L["Level 60: Journeyman Riding"]
			local tierName = n.tier == 1 and L["Apprentice Riding"] or L["Journeyman Riding"]
			local baseGold = n.tier == 1 and L["100 g"] or L["1,000 g"]
			local bodyParts = { tierName .. DOT .. baseGold }
			local C = ns.Compat
			local standing = n.factionID and C and C.GetFactionStanding and C.GetFactionStanding(n.factionID)
			if standing and standing >= 5 then
				local discountedGold = n.tier == 1 and 90 or 900
				bodyParts[#bodyParts + 1] = string.format(L["Honored: %d g"], discountedGold)
			else
				bodyParts[#bodyParts + 1] = L["10% off at Honored"]
			end
			bodyParts[#bodyParts + 1] = string.format(L["You have %d g."], floor(copper / 10000))
			body = table.concat(bodyParts, DOT)
		end
		banner.Text:SetText(title .. "\n" .. body)
		if canAfford then
			placeLink(banner.Jump, L["Take me there"], 0, -4)
		else
			banner.Jump:Hide()
		end
		banner.Later:Hide()
		banner.Close:Show()
	elseif kind == "classQuest" then
		banner.Icon:SetTexture(Theme.Media("icon-train"))
		local title = string.format(L["Class quest ready: %s"], n.title or "")
		banner.Text:SetText(n.why and (title .. "\n" .. n.why) or title)
		local w = placeLink(banner.Jump, L["Open in a tab"], 0, -4)
		placeLink(banner.Later, L["Later"], w + 10, -4)
		banner.Close:Show()
	elseif kind == "bags" then
		banner.Icon:SetTexture(Theme.Media("icon-collect"))
		local title = n.free == 0 and L["Your bags are full."]
			or string.format(n.free == 1 and L["Bags nearly full: %d slot left."] or L["Bags nearly full: %d slots left."], n.free)
		local j, Q = n.junk, ns.QoL
		if j then
			local worth = j.value < math.huge and Q.Money(j.value) or "?"
			banner.Text:SetText(title .. "\n" .. string.format(L["Cheapest junk: %s (%s)"], Q.Space.ItemText(j), worth))
			placeLink(banner.Jump, n.armed and L["Click again to delete it"] or L["Delete it"], 0, -4)
		else
			banner.Text:SetText(title .. "\n" .. L["No junk to make room with. Ctrl+Alt-click an item to mark it as junk."])
			banner.Jump:Hide()
		end
		banner.Close:Show()
	elseif kind == "wear" then
		banner.Icon:SetTexture(Theme.Media("icon-use"))
		local G = ns.Gear
		local parts = { string.format(L["Upgrade: %s"], n.link or "") }
		local gain = n.pct and G and G.GainText and G.GainText(n.pct)
		if gain then parts[#parts + 1] = gain end
		local slot = G and G.SlotName and G.SlotName(n.slot)
		if slot then parts[#parts + 1] = slot end
		banner.Text:SetText(table.concat(parts, "  \194\183  "))
		local w = placeLink(banner.Jump, L["Wear it"], 0, -4)
		placeLink(banner.Later, L["Not this one"], w + 10, -4)
		banner.Close:Show()
	end
	local h = floor(9 + banner.Text:GetStringHeight() + 4 + 18 + 9 + 0.5)
	banner:SetHeight(h)
	return h
end

function GF.TakeBanner()
	local kind, n = bannerNotice()
	local E = Engine()
	if kind == "trip" then
		ns.Nav.nearby.EndTrip()
	elseif kind == "questSkip" then
		notices.questSkip = nil
		if E and E.SkipQuest then E.SkipQuest(n.quest, false) end
	elseif kind == "lost" then
		if E and E.AnswerLost then E.AnswerLost(n.quest, "back") end
	elseif kind == "log" then
		if UI.ShowQuestRoom then UI.ShowQuestRoom() end
	elseif kind == "group" then
		if E and E.AnswerGroup then E.AnswerGroup(n.quest, "skip") end
	elseif kind == "stepSkip" then
		notices.stepSkip = nil
		if E and E.Unskip then E.Unskip(n.step) end
	elseif kind == "away" then
		if n.skipped then
			if E and E.Unskip then E.Unskip(n.index) end
		elseif E and n.live then
			-- back to the guide's step: only the view returns, progress is left as it is
			if E.LookAt then E.LookAt(n.live) elseif E.Goto then E.Goto(n.live) end
		end
	elseif kind == "ended" then
		if n.choose then
			UI.ShowRouteChoice(n.guideId)
		elseif E and E.StartNext then
			E.StartNext(n.guideId)
		end
	elseif kind == "outlevel" then
		notices.outlevel = nil
		if not (n.choiceFrom and UI.ShowRouteChoice(n.choiceFrom)) and E and n.to then
			if E.OpenNextTab then E.OpenNextTab(n.to) elseif E.SetGuide then E.SetGuide(n.to) end
		end
	elseif kind == "train" then
		notices.train = nil
		local t, nav2 = n.trainer, ns.Nav
		if t and t.map and t.x and nav2 and nav2.SetTarget then
			nav2.SetTarget(t.map, t.x, t.y, t.npcName or L["Class trainer"], t.f, "trainer", t.z)
		end
	elseif kind == "riding" then
		notices.riding = nil
		local t, nav2 = n.trainer, ns.Nav
		if t and t.map and t.x and nav2 and nav2.SetTarget then
			nav2.SetTarget(t.map, t.x, t.y, t.npcName or L["Riding trainer"], t.f, "trainer")
		end
		local R = ns.QoL and ns.QoL.Riding
		if R and R.OnResolve then R.OnResolve(n.tier) end
	elseif kind == "classQuest" then
		notices.classQuest = nil
		if E and E.OpenTab then E.OpenTab(n.guideId) end
		local CQ = ns.QoL and ns.QoL.ClassQuests
		if CQ and CQ.Resolve then CQ.Resolve(n.guideId) end
	elseif kind == "bags" then
		ns.QoL.Space.Press()
	elseif kind == "wear" then
		ns.QoL.Wear.Take()
	end
	GF.Layout()
end

function GF.LaterBanner()
	local kind, n = bannerNotice()
	local E = Engine()
	if kind == "group" then
		if E and E.AnswerGroup then E.AnswerGroup(n.quest, "do") end
		GF.Layout()
	elseif kind == "lost" then
		if E and E.AnswerLost then E.AnswerLost(n.quest, "skip") end
		GF.Layout()
	elseif kind == "wear" then
		ns.QoL.Wear.Decline()
		GF.Layout()
	else
		GF.DismissBanner(true)
	end
end

function GF.DismissBanner(later)
	local kind, n = bannerNotice()
	if kind == "trip" then
		ns.Nav.nearby.EndTrip()
	elseif kind == "away" then
		notices.away = n.guideId .. ":" .. n.index
	elseif kind == "group" or kind == "lost" then
	elseif kind == "log" then
		notices.logSeen = n.key
	elseif kind == "riding" then
		local R = ns.QoL and ns.QoL.Riding
		if R and R.OnResolve then R.OnResolve(n.tier) end
		notices.riding = nil
	elseif kind == "classQuest" then
		notices.classQuest = nil
		local CQ = ns.QoL and ns.QoL.ClassQuests
		if CQ and CQ.Resolve then CQ.Resolve(n.guideId, later == true) end
	elseif kind == "bags" then
		ns.QoL.Space.Dismiss()
	elseif kind == "wear" then
		ns.QoL.Wear.Dismiss()
	elseif kind == "ended" then
		notices.endSeen = n.guideId
	elseif kind then
		notices[kind] = nil
	end
	GF.Layout()
end

GF.LOOK = {
	fill = { 0, 0, 0, 0.35 },
	bar = { 0, 0, 0, 0.5 },
	edge = { 0.42, 0.329, 0.125, 1 },
	tab = { 0.93, 0.76, 0.18, 1 },
	tabText = { 0.10, 0.08, 0.02, 1 },
	margin = 6,
}

-- a thin-bordered dark box drawn on a frame (the cards of the content)
GF.ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
-- a step box: lines + BOX_TOP + BOX_BOTTOM (= lines + 18); boxes stack BOX_GAP apart
GF.BOX_TOP, GF.BOX_BOTTOM, GF.BOX_GAP = 4, 4, 3
GF.UP_GAP = 3
-- the step lines' tick: the game's check box, and its ready-check tick once done
GF.TICK_BOX, GF.TICK_DONE = "Interface\\Buttons\\UI-CheckBox-Up", "Interface\\RaidFrame\\ReadyCheck-Ready"
GF.TICK_BOX_SIZE, GF.TICK_DONE_SIZE = 18, 14
function GF.NoWash(tex)
	local function off(self)
		if Theme.Nolvus2026 and Theme.Nolvus2026() then self:Hide() end
	end
	hooksecurefunc(tex, "Show", off)
	hooksecurefunc(tex, "SetShown", off)
 end

function GF.Box(f, fill, l, r, t, b, stone)
	local k = f.psLook
	if not k then
		k = { edge = {} }
		k.fill = f:CreateTexture(nil, "BACKGROUND", nil, -1)
		k.fill:SetTexture(Theme.Media("white"))
		k.shade = f:CreateTexture(nil, "BACKGROUND", nil, 0)
		k.shade:SetTexture(Theme.Media("white"))
		k.shade:SetAllPoints(k.fill)
		for i = 1, 4 do
			k.edge[i] = f:CreateTexture(nil, "BORDER")
			k.edge[i]:SetTexture(Theme.Media("white"))
		end
		f.psLook = k
	end
	local c = GF.LOOK.edge
	k.fill:ClearAllPoints()
	k.fill:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
	k.fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, b)
	if stone then
		-- our stone: the window skin's rock, tiled, tinted and shaded the way GameSkins does it
		local a = min(1, ((F and F.psBgAlpha) or (Theme.GroundAlpha and Theme.GroundAlpha()) or 0.94) / 0.94)
		k.fill:SetTexture(GF.ROCK, "REPEAT", "REPEAT")
		if k.fill.SetHorizTile then k.fill:SetHorizTile(true); k.fill:SetVertTile(true) end
		local sr, sg, sb = 0.55, 0.5, 0.45
		if Theme.StoneTint then sr, sg, sb = Theme.StoneTint() end
		k.fill:SetVertexColor(sr, sg, sb, a)
		k.shade:SetVertexColor(0, 0, 0, 0.35 * a)
		k.shade:Show()
	else
		k.fill:SetTexture(Theme.Media("white"))
		if k.fill.SetHorizTile then k.fill:SetHorizTile(false); k.fill:SetVertTile(false) end
		k.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4])
		k.shade:Hide()
	end
	k.fill:Show()
	local e = k.edge
	for i = 1, 4 do
		e[i]:ClearAllPoints()
		e[i]:SetVertexColor(c[1], c[2], c[3], c[4])
		e[i]:Show()
	end
	e[1]:SetPoint("TOPLEFT", k.fill, "TOPLEFT", 0, 0)
	e[1]:SetPoint("TOPRIGHT", k.fill, "TOPRIGHT", 0, 0)
	e[1]:SetHeight(1)
	e[2]:SetPoint("BOTTOMLEFT", k.fill, "BOTTOMLEFT", 0, 0)
	e[2]:SetPoint("BOTTOMRIGHT", k.fill, "BOTTOMRIGHT", 0, 0)
	e[2]:SetHeight(1)
	e[3]:SetPoint("TOPLEFT", k.fill, "TOPLEFT", 0, 0)
	e[3]:SetPoint("BOTTOMLEFT", k.fill, "BOTTOMLEFT", 0, 0)
	e[3]:SetWidth(1)
	e[4]:SetPoint("TOPRIGHT", k.fill, "TOPRIGHT", 0, 0)
	e[4]:SetPoint("BOTTOMRIGHT", k.fill, "BOTTOMRIGHT", 0, 0)
	e[4]:SetWidth(1)
end

-- the content's look: the current step in boxes (a top box, a "Step N" card with a gold tab),
-- then a header bar and a scrolling list of the steps to come
function GF.LookPaint()
	if not (F and card and person and goals and upnext) then return end
	local C = GF.LOOK
	local m = C.margin
	local tab = card.Tab
	if not tab then
		tab = CreateFrame("Frame", nil, card)
		tab:EnableMouse(false)
		tab:SetHeight(15)
		tab.Bg = tab:CreateTexture(nil, "BACKGROUND")
		tab.Bg:SetTexture(Theme.Media("white"))
		tab.Bg:SetAllPoints(tab)
		tab.Text = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		tab.Text:SetPoint("CENTER", tab, "CENTER", 0, 0)
		card.Tab = tab
	end
	if state ~= "steps" or not view or goals:GetHeight() < 8 then
		tab:Hide()
	else
		tab:ClearAllPoints()
		tab:SetHeight(17)
		local sk = GF.topSkin
		if sk and sk:IsShown() then
			-- in the frame's top bar, on its left side with a small inset from the border (#33)
			local S = Theme.TRACKER_STYLE
			local y = (S and S.titleY and S.titleH) and -(S.titleY + S.titleH / 2) or -(GF.TopHeadH() / 2)
			tab:SetPoint("LEFT", sk, "TOPLEFT", (sk.psFrameInset or 8) + 6, y)
			tab:SetFrameLevel(sk:GetFrameLevel() + 520)
		else
			tab:SetPoint("TOPLEFT", goals, "TOPLEFT", m + 7, GF.BOX_TOP + 5)
			tab:SetFrameLevel(goals:GetFrameLevel() + 5)
		end
		-- the tab in the boxes' own stone with our bronze edge, its label in our gold
		tab.Bg:Hide()
		GF.Box(tab, C.fill, 0, 0, 0, 0, true)
		tab.Text:SetTextColor(C.tab[1], C.tab[2], C.tab[3], C.tab[4])
		local no = UI.StepNo(view.index)
		local n = tonumber(no)
		tab.Text:SetText(n and string.format(L["Step %d"], n) or ("Step " .. tostring(no)))
		tab:SetWidth(floor(tab.Text:GetStringWidth() + 10 + 0.5))
		tab:Show()
	end
	if person:IsShown() then GF.Box(person, C.fill, m, m, 0, 0, true) end
	GF.Box(goals, C.fill, m, m, -GF.BOX_TOP, -GF.BOX_BOTTOM, true)
	if card.Tip and card.Tip:IsShown() then GF.Box(card.Tip, C.fill, m, m, 0, 0, true) end
	if upnext:IsShown() then
		GF.Box(upnext.Toggle, C.bar, 0, 0, 0, 0)
		GF.Box(upnext.List, C.fill, 0, 0, 0, 0)
	end
	if Theme.Nolvus2026 and Theme.Nolvus2026() then
		for _, f in ipairs({ person, goals, card.Tip, upnext.Toggle, upnext.List }) do
			local k = f and f.psLook
			if k then
				k.fill:Hide()
				k.shade:Hide()
				for n = 1, 4 do k.edge[n]:Hide() end
			end
		end
	end
end

local function stripShown()
	return strip.psHasTabs and not compact()
end

local function layoutCard(width)
	local y = 0
	local cw = width - 16
	local CC = UI.ClassCard
	if CC then y = CC.Layout(width) end
	if person:IsShown() then
		local nameW = cw - 18 - ICON - 10
		person.Name:SetWidth(nameW)
		person.Where:SetWidth(nameW)
		person.Why:SetWidth(nameW)
		person.Level:SetWidth(nameW)
		local h = 6 + person.Name:GetStringHeight()
		local above = person.Where:IsShown() and person.Where or person.Name
		if person.Where:IsShown() then h = h + 3 + person.Where:GetStringHeight() end
		if person.Why:IsShown() then
			person.Why:ClearAllPoints()
			person.Why:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -3)
			h = h + 3 + person.Why:GetStringHeight()
			above = person.Why
		end
		if person.Level:IsShown() then
			person.Level:ClearAllPoints()
			person.Level:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -3)
			h = h + 3 + person.Level:GetStringHeight()
		end
		h = floor(h + 8 + 0.5)
		person:SetHeight(h)
		person:ClearAllPoints()
		person:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
		person:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
		UI.GuideMarkEdge(person.Mark, person, -6, 4)
		y = y + h
	end
	goals:ClearAllPoints()
	y = y + (person:IsShown() and GF.BOX_GAP or 0) + GF.BOX_TOP
	goals:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
	goals:SetPoint("TOPRIGHT", card, "TOPRIGHT", 0, -y)
	goals.Child:SetWidth(width)
	local prev = goals.Child
	for i = 1, area.n do
		local f = area.items[i]
		local h
		if f.psLine then
			f.Text:SetWidth(max(40, width - UI.STEP_TEXT_X - 10))
			local inset
			inset, h = twoLines(f.Text, CARD.lineH)
			f.Text:SetPoint("TOPLEFT", f, "TOPLEFT", UI.STEP_TEXT_X, -inset)
		else
			h = measureRow(f, width)
		end
		area.h[i] = h
		f:SetHeight(max(0.01, h * (f.psK or 1)))
		f:ClearAllPoints()
		local edge = prev == goals.Child and "TOP" or "BOTTOM"
		f:SetPoint("TOPLEFT", prev, edge .. "LEFT", 0, 0)
		f:SetPoint("TOPRIGHT", prev, edge .. "RIGHT", 0, 0)
		if f.Mark then UI.GuideMarkEdge(f.Mark, f, -3, 3) end
		prev = f
	end
	local tail = GF.BOX_BOTTOM
	local tip = card.Tip
	if tip:IsShown() then
		tip.Text:SetWidth(max(40, width - UI.STEP_TEXT_X - 10))
		tip.Text:SetWordWrap(tipOpen)
		tip.psOpen = tipOpen
		local th = tipOpen and tip.Text:GetStringHeight() or min(tip.Text:GetStringHeight(), tip.Text:GetLineHeight())
		local h = floor(6 + th + 6 + 0.5)
		local pic = tipOpen and tip.psImage or nil
		if pic then
			local aspect = (pic.w and pic.h) and pic.w / pic.h or PICTURE_ASPECT
			local iw = max(1, width - UI.STEP_TEXT_X - 10)
			local ih = iw / aspect
			if ih > PICTURE_MAX_H then ih, iw = PICTURE_MAX_H, PICTURE_MAX_H * aspect end
			iw, ih = floor(iw + 0.5), floor(ih + 0.5)
			tip.Image:SetSize(iw, ih)
			tip.Image:ClearAllPoints()
			tip.Image:SetPoint("TOPLEFT", tip, "TOPLEFT", UI.STEP_TEXT_X, -h)
			tip.Image:Show()
			h = h + ih + 6
		else
			tip.Image:Hide()
		end
		tip:SetHeight(h)
		tip:ClearAllPoints()
		tip:SetPoint("TOPLEFT", goals, "BOTTOMLEFT", 0, -(GF.BOX_BOTTOM + GF.BOX_GAP))
		tip:SetPoint("TOPRIGHT", goals, "BOTTOMRIGHT", 0, -(GF.BOX_BOTTOM + GF.BOX_GAP))
		y = y + GF.BOX_BOTTOM + GF.BOX_GAP + h
		tail = 0
	end
	return y + tail
end

local function layoutAfter(width)
	after.Text:SetWidth(width - PAD * 2 - after.Count:GetStringWidth() - 12)
	local _, h = twoLines(after.Text, 28)
	after:SetHeight(h)
	return h
end

GF.HERE_H = 28
GF.HERE_TINT = 0.22
GF.HERE_CLEAR = 0.18
function GF.PaintHerePanel(t)
	if transparent() then
		local r, g, b = Theme.Accent()
		t:SetVertexColor(r, g, b, GF.HERE_CLEAR)
	else
		t:SetVertexColor(Theme.AccentGround(GF.HERE_TINT))
	end
end
function GF.LayoutHere(width)
	local here = GF.here
	local hb = here.Body
	local top = 3 + 6
	here.Label:ClearAllPoints()
	here.Label:SetPoint("TOPLEFT", hb, "TOPLEFT", PAD, -top)
	local y = top + floor(here.Label:GetStringHeight() + 0.5) + ROW_PAD
	for _, r in ipairs(here.Rows) do
		if r:IsShown() then
			local closeW = r.Close:GetWidth()
			local right = PAD - 4 + closeW + 4 + floor(r.Dist:GetStringWidth() + 1) + 8
			r.Icon:ClearAllPoints()
			r.Icon:SetPoint("CENTER", r, "TOPLEFT", PAD + 18 + ICON / 2, -16)
			r.Close:ClearAllPoints()
			r.Close:SetPoint("CENTER", r, "TOPRIGHT", -(PAD - 4 + closeW / 2), -16)
			r.Dist:ClearAllPoints()
			r.Dist:SetPoint("RIGHT", r.Close, "LEFT", -4, 0)
			r.Text:ClearAllPoints()
			r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", TEXT_X, -8)
			local tw = max(40, width - TEXT_X - right)
			r.Text:SetWidth(tw)
			r.Sub:ClearAllPoints()
			r.Sub:SetPoint("TOPLEFT", r.Text, "BOTTOMLEFT", 0, -2)
			r.Sub:SetWidth(tw)
			local h = 8 + max(16, floor(r.Text:GetStringHeight() + 0.5)) + 4
			if r.Sub:IsShown() then h = h + 2 + floor(r.Sub:GetStringHeight() + 0.5) end
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", hb, "TOPLEFT", 0, -y)
			r:SetSize(width, h)
			y = y + h
		end
	end
	local h = max(GF.HERE_H, y + 3 + 3)
	hb:SetSize(width, h)
	here:SetHeight(h)
	return h
end

-- the gap clears the skin's frame art, which reaches past the window (Theme.TRACKER_BORDER_OUT)
GF.TOP_GAP = ((Theme.TRACKER_BORDER_OUT and Theme.TRACKER_BORDER_OUT.t) or 16) + 2
GF.BOTTOM_GAP = ((Theme.TRACKER_BORDER_OUT and Theme.TRACKER_BORDER_OUT.b) or 3) + 5
function GF.TopRoom()
	if not F then return 300 end
	return UIParent:GetHeight() * UIParent:GetEffectiveScale() / max(0.01, F:GetEffectiveScale()) * 0.42
end
-- the current-step boxes sit in their own frame on top of the window, growing upward; when there is no
-- room above they flip under the window, growing downward. The window's clamp includes them.
-- the step box frame's top bar height (the window skin's head row); 0 while it has no frame
function GF.TopHeadH()
	local sk = GF.topSkin
	if not sk then return 0 end
	return sk.psGuideHeadH or 30
end

function GF.PlaceTop(h)
	local top = GF.top
	if not top then return end
	h = max(0.01, floor(h + 0.5))
	top:SetHeight(h)
	if not F then return end
	-- "Current step position": above the window (Top) or under it (Bottom); either flips to the
	-- other side when there is no room on screen for it
	local wantBelow = ns.Get("stepAnchor") == "bottom"
	local below = wantBelow
	if h > 1 then
		local ft, fb, ut = F:GetTop(), F:GetBottom(), UIParent:GetTop()
		local fs, us = F:GetEffectiveScale(), UIParent:GetEffectiveScale()
		if ft and fb and ut and fs and us and fs > 0 then
			if wantBelow then
				below = fb >= h + GF.BOTTOM_GAP + GF.TopHeadH()
			else
				below = ut * us / fs - ft < h + GF.TOP_GAP + GF.TopHeadH()
			end
		end
	end
	if below ~= top.psBelow or not top.psPlaced then
		top.psBelow, top.psPlaced = below, true
		top:ClearAllPoints()
		if below then
			-- under the window: the frame's top bar fits between the window and the boxes
			top:SetPoint("TOPLEFT", F, "BOTTOMLEFT", 0, -(GF.BOTTOM_GAP + GF.TopHeadH()))
			top:SetPoint("TOPRIGHT", F, "BOTTOMRIGHT", 0, -(GF.BOTTOM_GAP + GF.TopHeadH()))
		else
			top:SetPoint("BOTTOMLEFT", F, "TOPLEFT", 0, GF.TOP_GAP)
			top:SetPoint("BOTTOMRIGHT", F, "TOPRIGHT", 0, GF.TOP_GAP)
		end
	end
	if GF.topSkin then GF.topSkin:SetShown(h > 8) end
	if F.SetClampRectInsets then
		if h <= 1 then
			F:SetClampRectInsets(0, 0, 0, 0)
		elseif below then
			F:SetClampRectInsets(0, 0, 0, -(h + GF.BOTTOM_GAP + 2))
		else
			F:SetClampRectInsets(0, 0, h + GF.TOP_GAP + 2, 0)
		end
	end
end

function GF.Squash(s)
	s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%s+", " ")
	return (s:gsub("^ ", ""):gsub(" $", "")):lower()
end
-- true when one of the step's own lines already says what the header says
function GF.HeaderIsDuplicate(name)
	local n = GF.Squash(name)
	if n == "" then return true end
	if not view then return false end
	for _, g in ipairs(view.goals or {}) do
		if not g.header and g.status ~= "na" then
			local t = GF.Squash(g.text)
			if t ~= "" and (t == n or t:find(n, 1, true) or (#t >= 8 and n:find(t, 1, true))) then return true end
		end
	end
	return false
end

function GF.EntryLine(r, k)
	local ln = r.Lines[k]
	if not ln then
		ln = { Icon = r:CreateTexture(nil, "ARTWORK"), Text = T(r, "label", "textDim") }
		ln.Icon:SetSize(13, 13)
		W.Color(ln.Icon, "textMuted")
		ln.Text:SetWordWrap(true)
		ln.Text:SetJustifyH("LEFT")
		ln.Text:SetJustifyV("TOP")
		r.Lines[k] = ln
	end
	return ln
end

-- the Up next lines take the game's own coloured icons: the paths the classic window uses (Window.lua
-- ICONS, shared as NG.StepIconPath); a type it has no icon for takes its note icon, as Theme.VerbIcon does
GF.ICON_ALIAS = { enter = "goto", cast = "use" }
function GF.EntryIcon(tex, t)
	local get = GF.Root and GF.Root.StepIconPath
	local path, crop
	if get then
		path, crop = get(GF.ICON_ALIAS[t] or t)
		if not path then path, crop = get("note") end
	end
	if path then
		W.Uncolor(tex)
		tex:SetTexture(path)
		if crop then tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) else tex:SetTexCoord(0, 1, 0, 1) end
		tex:SetVertexColor(1, 1, 1, 1)
	else
		tex:SetTexture(Theme.VerbIcon(t))
		tex:SetTexCoord(0, 1, 0, 1)
		W.Color(tex, "textMuted")
	end
end

-- an entry of the Up next list: every line of the step, each with its icon, the step number bottom-right
function GF.FillEntry(r, v, warn)
	local n = 0
	for _, g in ipairs(v.goals or {}) do
		if not g.header and g.status ~= "na" then
			local ok, text = pcall(UI.GoalLine, g)
			if not ok or type(text) ~= "string" or text == "" then text = g.text or "" end
			if text ~= "" then
				n = n + 1
				local ln = GF.EntryLine(r, n)
				GF.EntryIcon(ln.Icon, g.t)
				ln.Text:SetText(text)
				W.Color(ln.Text, warn and "warning" or "textDim")
			end
		end
	end
	if n == 0 then
		n = 1
		local ln = GF.EntryLine(r, 1)
		GF.EntryIcon(ln.Icon, UI.FirstVerb(v))
		ln.Text:SetText(r.psSummary or "")
		W.Color(ln.Text, warn and "warning" or "textDim")
	end
	r.psLineN = n
	for k = 1, #r.Lines do
		r.Lines[k].Icon:SetShown(k <= n)
		r.Lines[k].Text:SetShown(k <= n)
	end
end

function GF.EntryLayout(r, width)
	local tx, right = 31, 46
	local y = 4
	r.Num:ClearAllPoints()
	r.Num:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -18, 4)
	if not r.psRowBg then
		r.psRowBg = r:CreateTexture(nil, "BACKGROUND", nil, -2)
		r.psRowBg:SetTexture(Theme.Media("white"))
		r.psRowBg:SetAllPoints(r)
	end
	local rf = GF.LOOK.fill
	r.psRowBg:SetVertexColor(rf[1], rf[2], rf[3], (Theme.Nolvus2026 and Theme.Nolvus2026()) and 0 or rf[4])
	local nl = r.psLineN or 0
	for k = 1, nl do
		local ln = r.Lines[k]
		ln.Text:SetWidth(max(40, width - tx - right))
		ln.Text:ClearAllPoints()
		ln.Text:SetPoint("TOPLEFT", r, "TOPLEFT", tx, -y)
		local lh = floor(ln.Text:GetLineHeight() + 0.5)
		local th = max(lh, floor(ln.Text:GetStringHeight() + 0.5))
		ln.Icon:ClearAllPoints()
		ln.Icon:SetPoint("TOPLEFT", r, "TOPLEFT", 10, -(y + max(0, floor((lh - 13) / 2))))
		y = y + th + (k < nl and 2 or 0)
	end
	-- row height = text + 8 (4 above, 4 below)
	local h = max(1, y + 4)
	r:SetHeight(h)
	return h
end
local layoutUpnext, layoutAlong
do
	local function placeRow(r, parent, y, width)
		local isUp = r.Num ~= nil and parent == upnext.List.Child
		if isUp then
			r.Num:ClearAllPoints()
			r.Num:SetPoint("RIGHT", r, "TOPRIGHT", -18, -UP_ROW / 2)
		end
		local h
		if isUp then
			h = GF.EntryLayout(r, width)
		else
			local ix = isUp and 10 or TEXT_X - 2
		local tx = isUp and 31 or TEXT_X - 2 + 13 + 9
		r.Icon:SetPoint("LEFT", r, "TOPLEFT", ix, -UP_ROW / 2)
		r.Text:SetWidth(isUp and max(40, width - tx - 46) or (width - TEXT_X - 14 - PAD))
		local inset; inset, h = twoLines(r.Text, UP_ROW)
		r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", tx, -inset)
		r:SetHeight(h)
		end
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
		r:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, y)
		-- (rows are separated by a 3px gap, not a rule)
		if isUp and r.Sep then r.Sep:Hide() end
		return h
	end

	function layoutUpnext(width, above)
		local toggle, list = upnext.Toggle, upnext.List
		toggle:ClearAllPoints()
		toggle:SetPoint("TOPLEFT", upnext, "TOPLEFT", 6, 0)
		toggle:SetPoint("TOPRIGHT", upnext, "TOPRIGHT", -6, 0)
		toggle.Rule:Hide()
		if not (upcomingOpen() and (upnext.psCount or 0) > 0) then
			list:Hide()
			upnext:SetHeight(UP_TOGGLE + 4)
			return UP_TOGGLE + 4
		end
		local lw = width - 12
		local y = 0
		for i = 1, #upRows do
			local r = upRows[i]
			if r:IsShown() then y = y - placeRow(r, list.Child, y, lw) - GF.UP_GAP end
		end
		if y < 0 then y = y + GF.UP_GAP end
		list.Child:SetWidth(lw)
		local content = -y
		local outer = (F.psGuideHeadH or 0) + (strip:IsShown() and TAB_H or 0) + NAV_H + PROG_H
		-- (the list fills the window down to the footer: what sits above it in the body counts, and no
		-- spare strip is left under it; the footer's own top leaves the small gap above the bar)
		-- (and the party and XP strips that stack under it keep their room)
		local below = 0
		if state == "steps" and not compact() then
			if GF.party and GF.party.psText then below = below + (GF.party:GetHeight() or 0) end
			if GF.xp and GF.xp.psHas then below = below + (GF.xp:GetHeight() or 0) end
		end
		local cap = max(UP_ROW * 5, (GF.FixedHeight() or GF.CapHeight() or 420) - outer - (above or 0) - UP_TOGGLE - below)
		local view = min(content, cap)
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", upnext, "TOPLEFT", 6, -UP_TOGGLE)
		list:SetPoint("TOPRIGHT", upnext, "TOPRIGHT", -6, -UP_TOGGLE)
		list:SetHeight(max(0.01, view))
		W.SetScrollContent(list, content, view)
		list:Show()
		local h = UP_TOGGLE + view
		upnext:SetHeight(h)
		return h
	end

	function layoutAlong(width)
		local y = -UP_TOGGLE
		for i = 1, #alongRows do
			local r = alongRows[i]
			if r:IsShown() then y = y - placeRow(r, along, y, width) end
		end
		y = y - 6
		along:SetHeight(-y)
		return -y
	end
end

local function layoutEmpty(width)
	local cw = width - PAD * 4
	local y = -26
	empty.Glyph:ClearAllPoints()
	empty.Glyph:SetPoint("TOP", empty, "TOP", 0, y)
	y = y - 36 - 14
	empty.Title:SetWidth(cw)
	empty.Title:ClearAllPoints()
	empty.Title:SetPoint("TOP", empty, "TOP", 0, y)
	y = y - empty.Title:GetStringHeight() - 8
	empty.Text:SetWidth(cw)
	empty.Text:ClearAllPoints()
	empty.Text:SetPoint("TOP", empty, "TOP", 0, y)
	y = y - empty.Text:GetStringHeight() - 18
	if empty.Primary:IsShown() then
		empty.Primary:ClearAllPoints()
		empty.Primary:SetPoint("TOP", empty, "TOP", 0, y)
		y = y - empty.Primary:GetHeight() - 8
	end
	if empty.Secondary:IsShown() then
		empty.Secondary:ClearAllPoints()
		empty.Secondary:SetPoint("TOP", empty, "TOP", 0, y)
		y = y - empty.Secondary:GetHeight()
	end
	y = y - 24
	empty:SetHeight(-y)
	return -y
end

function GF.SlimEmpty()
	if state ~= "noguides" and state ~= "noguide" then return false end
	local QT = ns.QuestTracker
	return (QT and QT.Embedded and QT.Embedded()) and true or false
end

function GF.LayoutSlim(width)
	local s = GF.slim
	if not s then
		s = CreateFrame("Frame", nil, body)
		s.Text = W.Text(s, "label", "textDim")
		s.Text:SetJustifyH("LEFT")
		s.Text:SetWordWrap(false)
		s.Link = W.Link(s, "", function(self) if self.psAction then self.psAction() end end)
		GF.slim = s
	end
	local P = empty.Primary
	local action, label
	if P:IsShown() and P.psAction then action, label = P.psAction, P.Label:GetText() end
	if not action then
		action = function() if UI.ShowPicker then UI.ShowPicker() end end
		label = L["Browse guides"]
	end
	s.Link.psAction = action
	s.Link.psTip = nil
	W.SetLinkText(s.Link, label)
	s.Link:ClearAllPoints()
	s.Link:SetPoint("RIGHT", s, "RIGHT", -PAD, 0)
	s.Text:SetText(empty.Title:GetText() or "")
	s.Text:ClearAllPoints()
	s.Text:SetPoint("LEFT", s, "LEFT", PAD, 0)
	s.Text:SetPoint("RIGHT", s.Link, "LEFT", -8, 0)
	s:SetHeight(28)
	s:Show()
	return 28
end

local function stack(frame, y, h)
	frame:ClearAllPoints()
	local x = frame.psStackX or 0
	frame:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
	frame:SetPoint("TOPRIGHT", body, "TOPRIGHT", -x, -y)
	if fit.from then
		fit.n = fit.n + 1
		fit.below[fit.n], fit.rel[fit.n] = frame, y - fit.from
	end
	return y + h
end

local function capHeight()
	local share = tonumber(ns.Get("ui.maxHeight")) or 0.45
	local screen = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	return screen * share / max(0.01, F:GetEffectiveScale())
end
GF.MIN_HEIGHT = 140
function GF.MaxHeight()
	return UIParent:GetHeight() * UIParent:GetEffectiveScale() * 0.95 / max(0.01, F:GetEffectiveScale())
end
function GF.FixedHeight()
	local h = GF.dragHeight or tonumber(ns.Get("ui.height")) or 0
	if h < GF.MIN_HEIGHT then
		-- no height of your own: keep the size the window was saved at, never grow with the text
		local db = ns.DB and ns.DB()
		local p = db and db.positions and db.positions.window
		h = type(p) == "table" and tonumber(p[6]) or 0
	end
	if h < GF.MIN_HEIGHT then return nil end
	return min(h, GF.MaxHeight())
end
GF.CapHeight = function() return F and capHeight() or nil end
-- How far below the window's top the crest reaches where it hangs off its edge (0 when it
-- does not): tabs on that edge start under it.
function GF.CrestDrop()
	local em = GF.crestArt
	if not (F and em and em:IsShown()) then return 0 end
	-- (its centre sits 22 below the window's top corner)
	return floor(22 + (em:GetHeight() or 0) / 2 + 4 + 0.5)
end
-- true when the edge facing the screen centre is the window's right one (it sits on the left half)
function GF.InwardRight()
	local cx = F and F.GetCenter and F:GetCenter()
	local sw = UIParent and UIParent.GetWidth and UIParent:GetWidth()
	if not (cx and sw and sw > 0) then return true end
	local s = (F:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	return cx * s <= sw / 2
end
-- true while the guide's tabs run down the tracker's side (the crest, the tabs and the other slide-out
-- tabs all place themselves from this, never from a widget that has not been laid out yet)
function GF.SideTabsOn()
	return (stripShown() and GF.TabsLeft() and GF.sideTabs) and true or false
end
-- the tabs' column on the edge facing the screen centre; true when that edge changed since last time
function GF.PlaceSideTabs()
	local st = GF.sideTabs
	if not (F and st) then return false end
	local right = GF.InwardRight()
	local changed = GF.sideRight ~= nil and GF.sideRight ~= right
	GF.sideRight = right
	st:SetWidth(GF.SideW())
	st:ClearAllPoints()
	if right then
		st:SetPoint("TOPLEFT", F, "TOPRIGHT", 2, 0)
		st:SetPoint("BOTTOMLEFT", F, "BOTTOMRIGHT", 2, 0)
	else
		st:SetPoint("TOPRIGHT", F, "TOPLEFT", -2, 0)
		st:SetPoint("BOTTOMRIGHT", F, "BOTTOMLEFT", -2, 0)
	end
	return changed
end
-- The tracker changed halves of the screen (dragged, restored, scaled, moved by a setting): the
-- crest, the tabs and the slide-out tabs go to the edge now facing the centre.
function GF.SyncSide(animate)
	if not F or not F:IsShown() or F.psDragging then return end
	if not (F.GetCenter and F:GetCenter()) then return end
	local right = GF.InwardRight()
	if GF.sideSeen == right then return end
	GF.sideSeen = right
	GF.PlaceCrest(animate)
	GF.Layout()
	if GF.Root and GF.Root.RefreshStatistics then GF.Root:RefreshStatistics() end
end
-- The crest hangs off the edge facing the screen centre. A change of edge slides it across with a
-- short fade (OnUpdate only while it moves); otherwise it is just set in place.
GF.CREST_SLIDE = 0.25
function GF.PlaceCrest(animate)
	local c, parts = GF.crest, GF.crestParts
	if not (F and c and parts) then return end
	local right = GF.InwardRight()
	local function goal()
		return c.psCrestRight and ((F:GetWidth() or 0) + 10) or -10
	end
	local function set(x)
		c.psCrestX = x
		for _, t in ipairs(parts) do
			t:ClearAllPoints()
			t:SetPoint("CENTER", F, "TOPLEFT", x, -22)
		end
	end
	local moved = c.psCrestRight ~= nil and c.psCrestRight ~= right
	c.psCrestRight = right
	if not moved then
		if not c.psAnim then set(goal()) end
		return
	end
	if not animate or ns.Get("ui.reduceMotion") then
		c.psAnim = nil
		c:SetScript("OnUpdate", nil)
		c:SetAlpha(1)
		set(goal())
		return
	end
	local from = c.psCrestX or goal()
	c.psAnim = 0
	c:SetScript("OnUpdate", function(self, e)
		self.psAnim = (self.psAnim or 0) + e
		local k = min(1, self.psAnim / GF.CREST_SLIDE)
		local sm = k * k * (3 - 2 * k)
		set(from + (goal() - from) * sm)
		self:SetAlpha(1 - 0.7 * math.sin(math.pi * k))
		if k >= 1 then
			self.psAnim = nil
			self:SetAlpha(1)
			self:SetScript("OnUpdate", nil)
		end
	end)
end

local function stackJourney(y, width)
	local J = UI.JourneyPanel
	local jf = J and J.frame
	if not jf then return y end
	if jf.psHas and not compact() then
		jf:Show()
		return stack(jf, y, J.Layout(width))
	end
	jf:Hide()
	return y
end

local function placeBars(showFoot)
	local flip = barsBottom()
	strip:ClearAllPoints()
	nav:ClearAllPoints()
	body:ClearAllPoints()
	foot:ClearAllPoints()
	band:ClearAllPoints()
	strip.Rule:ClearAllPoints()
	nav.Rule:ClearAllPoints()
	local edge = flip and "TOP" or "BOTTOM"
	strip.Rule:SetPoint(edge .. "LEFT", strip, edge .. "LEFT", 0, 0)
	strip.Rule:SetPoint(edge .. "RIGHT", strip, edge .. "RIGHT", 0, 0)
	nav.Rule:SetPoint(edge .. "LEFT", nav, edge .. "LEFT", 0, 0)
	nav.Rule:SetPoint(edge .. "RIGHT", nav, edge .. "RIGHT", 0, 0)
	local hh = F.psGuideHeadH or 0
	if flip then
		strip:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
		strip:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
		nav:SetPoint("BOTTOMLEFT", strip, "TOPLEFT", 0, 0)
		nav:SetPoint("BOTTOMRIGHT", strip, "TOPRIGHT", 0, 0)
		foot:SetPoint("BOTTOMLEFT", nav, "TOPLEFT", 0, 0)
		foot:SetPoint("BOTTOMRIGHT", nav, "TOPRIGHT", 0, 0)
		body:SetPoint("TOPLEFT", F, "TOPLEFT", 0, -hh)
		body:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, -hh)
		band:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 1, 1)
		band:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
	else
		strip:SetPoint("TOPLEFT", F, "TOPLEFT", 0, -hh)
		strip:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, -hh)
		nav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
		nav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
		body:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, 0)
		body:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", 0, 0)
		foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
		foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
		band:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
		band:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	end
	for _, b in ipairs(tabButtons) do
		b.Bar:ClearAllPoints()
		b.Bar:SetPoint(edge .. "LEFT", b, edge .. "LEFT", 0, 0)
		b.Bar:SetPoint(edge .. "RIGHT", b, edge .. "RIGHT", 0, 0)
	end
end

local function roomAbove()
	if not ns.Get("ui.growUp") then return nil end
	local top = UIParent:GetTop()
	local scale, uiScale = F:GetEffectiveScale(), UIParent:GetEffectiveScale()
	if not (top and scale and uiScale and scale > 0) then return nil end
	local point, rel, relPoint, _, bottom = F:GetPoint(1)
	if not (rel == UIParent and type(point) == "string" and point:find("^BOTTOM") and type(relPoint) == "string" and relPoint:find("^BOTTOM")) then
		bottom = F:GetBottom()
	end
	if type(bottom) ~= "number" then return nil end
	return top * uiScale / scale - bottom
end

function GF.Layout()
	if not F then return end
	if InCombatLockdown and InCombatLockdown() then
		GF.layoutPending = true
		if state == "steps" and view then
			fit.fixed = layoutCard(F:GetWidth())
			fitGoals()
		end
		return
	end
	GF.layoutPending = nil
	local width = F:GetWidth()
	local isCompact = compact()
	local showSide = GF.SideTabsOn()
	local showStrip = stripShown() and not showSide
	if GF.sideTabs then GF.sideTabs:SetShown(showSide) end
	strip:SetShown(showStrip)
	strip:SetHeight(showStrip and TAB_H or 0.01)
	local steps = nav.Steps:IsShown()
	-- (not a second copy of the name the title row already shows)
	local navTitle = nav.Title:GetText()
	nav.Title:SetShown((not (showStrip or showSide) or not steps) and navTitle ~= nil and navTitle ~= ""
		and not (F.psGuideHeadH and navTitle == L["Nolvus Guides"]))
	local skipW = nav.Skip:IsShown() and nav.Skip:GetWidth() + 4 or 0
	local reportW = nav.Report:IsShown() and nav.Report:GetWidth() or 0
	local nearbyW = nav.Nearby:IsShown() and nav.Nearby:GetWidth() or 0
	nav.Title:SetWidth(max(40, width - PAD - (steps and nav.Steps:GetWidth() + 16 or 0) - 24 - 10 - 16 - skipW - reportW - nearbyW))
	card:SetWidth(width)

	local y = 0
	if bannerNotice() and state ~= "noguide" and state ~= "noguides" then
		y = stack(banner, y, GF.LayoutBanner(width))
		banner:Show()
		-- (the second theme, Savanna: the notice in its brown card; the default theme: nothing added)
		if Theme.SavannaDress then Theme.SavannaDress(banner, "alert") end
	else
		banner:Hide()
		banner.Jump.psDefault = nil
	end
	fit.n = 0
	local content = 0
	if state == "steps" then
		if GF.slim then GF.slim:Hide() end
		fit.fixed = layoutCard(width)
		fit.top = 0
		if Anim.IsRunning(card, "offset") then
			card.psAnchor[5] = 0
		else
			Anim.Anchor(card, "TOPLEFT", GF.top, "TOPLEFT", 0, 0)
		end
		content = contentHeight()
		fitGoals()
		y = stackJourney(y, width)
		if GF.here:IsShown() then y = stack(GF.here, y, GF.LayoutHere(width)) end
		if after:IsShown() then y = stack(after, y, layoutAfter(width)) end
		if along:IsShown() then y = stack(along, y, layoutAlong(width)) end
		if upnext:IsShown() then y = stack(upnext, y, layoutUpnext(width, y)) end
	else
		GF.PlaceTop(0)
		if GF.SlimEmpty() then
			empty:Hide()
			local slimH = GF.LayoutSlim(width)
			y = stack(GF.slim, y, slimH)
		else
			if GF.slim then GF.slim:Hide() end
			empty:Show()
			y = stack(empty, y, layoutEmpty(width))
		end
		y = stackJourney(y, width)
	end
	if GF.party.psText and not isCompact and state == "steps" then
		GF.party:Show()
		y = stack(GF.party, y, GF.party:GetHeight())
	else
		GF.party:Hide()
	end
	if GF.xp.psHas and not isCompact and state == "steps" then
		GF.xp:Show()
		y = stack(GF.xp, y, GF.xp:GetHeight())
	else
		GF.xp:Hide()
	end
	local QT = ns.QuestTracker
	if QT and QT.Embedded and QT.Embedded() then
		local outer = (F.psGuideHeadH or 0) + (showStrip and TAB_H or 0) + NAV_H + ((state == "steps" or state == "complete") and PROG_H or 0)
		local cap = min(GF.FixedHeight() or capHeight(), roomAbove() or math.huge)
		-- (clear of the frame's edges: its header and list in from both sides, its scrollbar off the right)
		local qs = QT.Section(body)
		local edge = (Theme.Kit() and not transparent()) and 8 or 0
		qs.psStackX = edge
		y = stack(qs, y, QT.LayoutIn(width - 2 * edge, cap - outer - y))
	elseif QT and QT.HideSection then
		QT.HideSection(body)
	end
	local showFoot = state == "steps" or state == "complete"
	foot:SetShown(showFoot)
	local stripH = showStrip and TAB_H or 0
	fit.outer = (F.psGuideHeadH or 0) + stripH + NAV_H + (showFoot and PROG_H or 0)
	fit.limit = roomAbove()
	sizeWindow(y)
	placeBars(showFoot)
	band:SetHeight(stripH + NAV_H)
	local x0, x1, y0, y1 = Theme.BandCoords(width - 2, stripH + NAV_H, 30)
	if barsBottom() then y0, y1 = y1, y0 end
	band:SetTexCoord(x0, x1, y0, y1)
	local sideFlipped = false
	if showSide and GF.sideTabs then
		-- the tracker's own top to its bottom (the tabs start under the crest, RenderTabs)
		sideFlipped = GF.PlaceSideTabs()
	end
	GF.PlaceCrest(false)
	if showStrip or showSide then GF.RenderTabs() end
	if sideFlipped and GF.Root and GF.Root.RefreshStatistics then GF.Root:RefreshStatistics() end
	GF.LookPaint()
	GF.SavannaHeader()
	GF.PaintProgress(false)
	if UI.NameTargets then UI.NameTargets.Refresh() end
end

---------------------------------------------------------------------------
-- Progress
---------------------------------------------------------------------------

local function progress()
	local E = Engine()
	if not (E and E.GetProgress and E.GetGuide and E.GetGuide()) then return 0, 0 end
	local done, total = E.GetProgress()
	return done or 0, total or 0
end

-- The footer bar is the game's experience bar (the bottom status-tracking bar, Blizzard's ExpBar
-- and ExhaustionTick): the same numbers (UnitXP / UnitXPMax, GetXPExhaustion, GetRestState), the
-- same colours (purple, blue while rested) and the rested stretch past the fill. At max level, or
-- with XP turned off, it shows the guide's progress instead (#38).
GF.XP_COLOR = { normal = { 0.58, 0.0, 0.55 }, rested = { 0.0, 0.39, 0.88 } }
function GF.XPState()
	if not (UnitXP and UnitXPMax) then return nil end
	if IsXPUserDisabled and IsXPUserDisabled() then return nil end
	local maxLv = GetMaxPlayerLevel and GetMaxPlayerLevel()
	if maxLv and (UnitLevel("player") or 0) >= maxLv then return nil end
	local cur, mx = UnitXP("player") or 0, UnitXPMax("player") or 0
	if mx <= 0 then return nil end
	local rest = GetXPExhaustion and GetXPExhaustion() or 0
	local state = GetRestState and GetRestState()
	return { cur = cur, max = mx, level = UnitLevel("player") or 0, rest = rest or 0, rested = state == 1 }
end

function GF.PaintProgress(animate)
	local done, total = progress()
	local frac = total > 0 and min(1, done / total) or 0
	local xp = GF.XPState()
	foot.psXP = xp
	if xp then frac = min(1, xp.cur / xp.max) end
	GF.GameXPBar(xp ~= nil and F:IsShown())
	foot.Pct:SetText(floor(frac * 100 + 0.5) .. "%")
	local w = F:GetWidth() - PAD * 2 - 44
	if Theme.Savanna and Theme.Savanna() then w = F:GetWidth() - Theme.SAVANNA.pad - Theme.SAVANNA.rightClear end
	foot.Line:SetWidth(max(1, w))
	W.SetProgress(foot.Line, frac, w, animate)
	GF.PaintStatus(frac, foot.Pct:GetText())
	foot.psDone, foot.psTotal = done, total
end

---------------------------------------------------------------------------
-- Render
---------------------------------------------------------------------------

local function pickupKey(guide)
	local lk, Dg = guide and guide.lookup, ns.Dungeons
	if not (lk and lk.kind == "pickup" and Dg and Dg.HandinPlan and UI.DungeonsSection) then return nil end
	local plan = Dg.HandinPlan(lk.id)
	if not plan or #plan.hand + #plan.unfinished + #plan.inside + #plan.unplaced == 0 then return nil end
	return lk.id
end

function GF.ClassReturn(id)
	local E = Engine()
	local st = ns.CharState()
	local from = st.classReturn and st.classReturn[id]
	if not (from and E and E.GetTabs) then return nil end
	local list = E.GetTabs()
	for i, t in ipairs(list or {}) do
		if t.guideId == from then return { id = from, title = t.title or from, tab = i } end
	end
	return nil
end

function GF.CloseAndReturn(id)
	local E = Engine()
	local back = GF.ClassReturn(id)
	if not (back and E and E.GetTabs and E.CloseTab) then return end
	local list, active = E.GetTabs()
	local mine = list and list[active] and list[active].guideId == id and active
	ns.CharState().classReturn[id] = nil
	if mine then E.CloseTab(mine) end
	if E.SetGuide then E.SetGuide(back.id) end
end

local function setEmpty(kind)
	state = kind
	local E, G = Engine(), ns.Guides
	empty.Primary:Hide()
	empty.Secondary:Hide()
	local glyph, color = "emblem", "accent"
	if kind == "noguides" and UI.Packs and UI.Packs.OursSwitchedOff() then
		empty.Title:SetText(L["No guides shown"])
		empty.Text:SetText(L["Nolvus Guides' own guides are switched off on the Community guides page (/nolvus packs)."])
		W.SetButtonText(empty.Primary, L["Show Nolvus Guides' guides"])
		empty.Primary.psAction = function()
			if G and G.SetPackShown then G.SetPackShown("guides", true) end
		end
		empty.Primary:Show()
		W.SetButtonText(empty.Secondary, L["Community guides"])
		empty.Secondary.psAction = function() UI.ShowOptions("guidepacks") end
		empty.Secondary:Show()
	elseif kind == "noguides" and UI.Packs and UI.Packs.AnySwitchedOff() then
		empty.Title:SetText(L["No guides shown"])
		empty.Text:SetText(L["The community addons are switched off. Turn one on under Options, Community guides (/nolvus packs)."])
		W.SetButtonText(empty.Primary, L["Community guides"])
		empty.Primary.psAction = function() UI.ShowOptions("guidepacks") end
		empty.Primary:Show()
	elseif kind == "noguides" then
		empty.Title:SetText(L["Choose your guides"])
		empty.Text:SetText(L["No guides are chosen yet. Open the Nolvus launcher, go to the Addons tab, install the Alliance or Horde guides, then type /reload."])
	elseif kind == "noguide" then
		local id = E and E.StartingGuide and E.StartingGuide() or (G and G.Suggest and G.Suggest())
		local suggested = id and G.Get(id)
		empty.Title:SetText(L["No guide open"])
		if suggested then
			empty.Text:SetText(L["Suggested for you"] .. ": |c" .. Theme.Hex("text") .. suggested.title .. "|r")
			W.SetButtonText(empty.Primary, L["Start guide"])
			empty.Primary.psAction = function()
				if E and E.StartGuide then E.StartGuide() elseif E and E.OpenTab then E.OpenTab(id) elseif E and E.SetGuide then E.SetGuide(id) end
			end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Browse guides"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		else
			empty.Text:SetText(L["Pick a guide to start."])
			W.SetButtonText(empty.Primary, L["Choose a guide"])
			empty.Primary.psAction = function() UI.ShowPicker() end
			empty.Primary:Show()
		end
	elseif kind == "notyet" then
		glyph = "icon-level"
		local guide = E and E.GetGuide and E.GetGuide()
		local gate = guide and E.StartGate and E.StartGate(guide.id) or {}
		local lines = {}
		if gate.giver then
			local zone = gate.map and UI.MapName(gate.map) or nil
			lines[1] = string.format(L["%s starts it."], zone and (gate.giver .. ", " .. zone) or gate.giver)
		end
		if gate.level then
			empty.Title:SetText(string.format(L["Available from level %d"], gate.level))
			lines[#lines + 1] = string.format(L["Come back at level %d: the guide picks up by itself then."], gate.level)
		else
			empty.Title:SetText(L["Not available yet"])
			lines[#lines + 1] = string.format(L["Finish %s first: the guide picks up by itself then."], gate.preTitle or "")
		end
		empty.Text:SetText(table.concat(lines, "\n"))
		W.SetButtonText(empty.Primary, L["Choose a guide"])
		empty.Primary.psAction = function() UI.ShowPicker() end
		empty.Primary:Show()
	elseif kind == "away" then
		glyph = "icon-goto"
		local guide = E and E.GetGuide and E.GetGuide()
		local away = guide and E.AwayStart and E.AwayStart(guide.id) or {}
		local zone = (away.zone and UI.MapName(away.zone)) or away.zoneName or ""
		empty.Title:SetText(L["Another race's starting zone"])
		empty.Text:SetText(string.format(L["This is the %s starting zone. Nolvus Guides won't guide you there: make your own way to %s, and the guide picks up when you arrive."],
			UI.RaceList(away.races) or "", zone) .. "\n" .. L["Your class trainer may be elsewhere (check your capital)."])
		W.SetButtonText(empty.Primary, L["Choose a guide"])
		empty.Primary.psAction = function() UI.ShowPicker() end
		empty.Primary:Show()
	elseif kind == "complete" then
		glyph, color = "check", "success"
		local guide = E and E.GetGuide and E.GetGuide()
		local nextId = guide and (E.NextGuide and E.NextGuide(guide.id) or not E.NextGuide and guide.next)
		local nextGuide = nextId and G and G.Get and G.Get(nextId)
		local choiceFrom = guide and E.PendingRouteChoice and E.PendingRouteChoice()
		local afterRun = not choiceFrom and pickupKey(guide)
		local back = guide and not choiceFrom and not afterRun and GF.ClassReturn(guide.id)
		empty.Title:SetText(L["Guide complete"])
		if back then
			empty.Text:SetText(string.format(L["Your class quest is done. Back to %s."], "|c" .. Theme.Hex("text") .. back.title .. "|r"))
			W.SetButtonText(empty.Primary, L["Close and return"])
			empty.Primary.psAction = function() GF.CloseAndReturn(guide.id) end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Browse guides"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		elseif choiceFrom then
			empty.Text:SetText(L["Choose where to level next."])
			W.SetButtonText(empty.Primary, L["Choose your path"])
			empty.Primary.psAction = function() UI.ShowRouteChoice(choiceFrom) end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Browse guides"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		elseif afterRun then
			empty.Text:SetText(L["After the run: a guide to where this dungeon's quests are turned in, and the follow-ups there."])
			W.SetButtonText(empty.Primary, L["Hand in the quests"])
			empty.Primary.psAction = function() UI.DungeonsSection.HandIn(afterRun) end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Choose a guide"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		elseif nextGuide then
			empty.Text:SetText(L["Up next"] .. ": |c" .. Theme.Hex("text") .. nextGuide.title .. "|r")
			W.SetButtonText(empty.Primary, L["Continue"])
			empty.Primary.psAction = function()
				if E.OpenNextTab then E.OpenNextTab(nextGuide.id) else E.SetGuide(nextGuide.id) end
			end
			empty.Primary:Show()
			W.SetButtonText(empty.Secondary, L["Browse guides"])
			empty.Secondary.psAction = function() UI.ShowPicker() end
			empty.Secondary:Show()
		else
			empty.Text:SetText(L["Nice work. Pick your next guide to keep going."])
			W.SetButtonText(empty.Primary, L["Choose a guide"])
			empty.Primary.psAction = function() UI.ShowPicker() end
			empty.Primary:Show()
		end
	end
	empty.Glyph:SetTexture(Theme.Media(glyph))
	if glyph == "emblem" then
		W.Uncolor(empty.Glyph)
		empty.Glyph:SetVertexColor(1, 1, 1, 1)
	else
		W.Color(empty.Glyph, color)
	end
	empty.Glyph:SetSize(36, 36)
	W.Color(empty.Glyph.Glow, color, 0.16)
end

function GF.PaintSkip(shown, enabled)
	local b = nav.Skip
	b:SetShown(shown and true or false)
	if enabled then b:Enable() else b:Disable() end
	local a = enabled and 1 or 0.35
	W.Color(b.Icon, "textDim", a)
	W.Color(b.Label, "textDim", a)
	if Theme.Savanna and Theme.Savanna() then GF.SavannaHeader() end
end

local function anchorSkip()
	nav.Skip:ClearAllPoints()
	nav.Skip:SetPoint("RIGHT", nav.Nearby:IsShown() and nav.Nearby or nav.Report, "LEFT", -8, 0)
end

local function navigatorFor(guide, index)
	GF.svGuide = guide
	local count = guide and UI.StepTotal() or 0
	if guide then
		if GF.catchingUp ~= "guides" then
			nav.Steps.Count:SetText(string.format("%d / %d", index and UI.StepNo(index) or count, count))
			nav.Title:SetText(guide.title or guide.id)
		end
		nav.psMeta = UI.GuideMeta(guide)
	else
		nav.Steps.Count:SetText("")
		nav.Title:SetText(L["Nolvus Guides"])
		nav.psMeta = nil
	end
	local NE = guide and Engine()
	local canBack = guide ~= nil and (not (NE and NE.CanStep) or NE.CanStep(-1))
	local canOn = guide ~= nil and index ~= nil and (not (NE and NE.CanStep) or NE.CanStep(1))
	W.SetIconState(nav.Prev, false, canBack)
	W.SetIconState(nav.Next, false, canOn)
	GF.PaintSkip(guide ~= nil, guide ~= nil and index ~= nil)
	nav.Report:SetShown(guide ~= nil)
	nav.Nearby:ClearAllPoints()
	nav.Nearby:SetPoint("RIGHT", guide and nav.Report or nav.Menu, "LEFT", -4, 0)
	anchorSkip()
	nav.Steps:SetShown(guide ~= nil)
	nav.Title:ClearAllPoints()
	if guide then
		nav.Title:SetPoint("LEFT", nav.Steps, "RIGHT", 12, 0)
	else
		nav.Title:SetPoint("LEFT", nav, "LEFT", PAD, 0)
	end
	if Theme.Savanna and Theme.Savanna() then GF.SavannaHeader() end
	if GF.catchingUp == "guides" then return end
	local cw = max(floor(nav.Steps.Count:GetStringWidth() + 0.5), 40)
	nav.Steps.Count:SetWidth(cw)
	nav.Steps:SetWidth(24 + cw + 24)
end

---------------------------------------------------------------------------
-- The second theme's (Savanna) header: the same nav row, buttons, texts and progress line, placed
-- from the style table (Theme.SAVANNA): tools top-left, the title centred between them and prev / next,
-- "Step X of Y" under it, the level bottom-right, the thin class-coloured track along the bottom, our
-- round logo on the right with the menu button as its gear badge. Only places things; every button,
-- tooltip, wheel and click handler is the one the default theme uses. Going back to the default
-- theme puts every anchor back where the default layout has it.
---------------------------------------------------------------------------
function GF.svText(key, role, color, justify)
	local fs = rawget(nav, key)
	if not fs then
		fs = W.Text(nav, role, color)
		fs:SetWordWrap(false)
		fs:SetJustifyV("MIDDLE")
		nav[key] = fs
	end
	fs:SetJustifyH(justify)
	return fs
end

function GF.svRestore()
	GF.svLaid = false
	local guideShown = nav.Steps:IsShown()
	local gap = Theme.Metric("guideNavGap", 0)
	nav.Prev:ClearAllPoints()
	nav.Prev:SetPoint("LEFT", nav.Steps, "LEFT", 0, 0)
	nav.Steps.Count:ClearAllPoints()
	nav.Steps.Count:SetPoint("LEFT", nav.Prev, "RIGHT", gap, 0)
	nav.Steps.Count:Show()
	nav.Next:ClearAllPoints()
	nav.Next:SetPoint("LEFT", nav.Steps.Count, "RIGHT", gap, 0)
	nav.Menu:ClearAllPoints()
	nav.Menu:SetPoint("RIGHT", nav, "RIGHT", -10, 0)
	nav.Menu:SetFrameLevel(nav:GetFrameLevel() + 1)
	W.SetIcon(nav.Menu, (Theme.Nolvus2026 and Theme.Nolvus2026()) and "gear" or "menu")
	nav.Report:ClearAllPoints()
	nav.Report:SetPoint("RIGHT", nav.Menu, "LEFT", -4, 0)
	nav.Nearby:ClearAllPoints()
	nav.Nearby:SetPoint("RIGHT", guideShown and nav.Report or nav.Menu, "LEFT", -4, 0)
	anchorSkip()
	nav.Title:ClearAllPoints()
	if guideShown then
		nav.Title:SetPoint("LEFT", nav.Steps, "RIGHT", 12, 0)
	else
		nav.Title:SetPoint("LEFT", nav, "LEFT", PAD, 0)
	end
	nav.Steps.Hit:ClearAllPoints()
	nav.Steps.Hit:SetAllPoints(nav.Steps.Count)
	foot.Line:ClearAllPoints()
	foot.Line:SetPoint("LEFT", foot, "LEFT", PAD, 0)
	for _, key in ipairs({ "SvTitle", "SvStep", "SvLevel" }) do
		local fs = rawget(nav, key)
		if fs then fs:Hide() end
	end
end

function GF.SavannaHeader()
	if not F then return end
	if not (Theme.Savanna and Theme.Savanna()) then
		if GF.svLaid then GF.svRestore() end
		return
	end
	GF.svLaid = true
	local SV = Theme.SAVANNA
	local guideShown = nav.Steps:IsShown()
	local logo = rawget(F, "psSavannaKit") and F.psSavannaKit.logo
	-- buttons: prev / next top-right, clear of the logo
	for _, b in ipairs({ nav.Prev, nav.Next, nav.Report, nav.Nearby }) do
		b:SetSize(SV.btn, SV.btn)
		b.Icon:SetSize(SV.btnIcon, SV.btnIcon)
	end
	nav.Skip:SetHeight(SV.btn)
	nav.Next:ClearAllPoints()
	nav.Next:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -SV.rightClear, -SV.btnY)
	nav.Prev:ClearAllPoints()
	nav.Prev:SetPoint("RIGHT", nav.Next, "LEFT", -SV.btnGap, 0)
	-- the menu button is the gear badge on the logo's corner
	nav.Menu:SetSize(SV.cogBg, SV.cogBg)
	nav.Menu.Icon:SetSize(SV.cog, SV.cog)
	W.SetIcon(nav.Menu, "gear")
	nav.Menu:ClearAllPoints()
	if logo then
		nav.Menu:SetPoint("CENTER", logo, "BOTTOMRIGHT", SV.cogX, SV.cogY)
		nav.Menu:SetFrameLevel(logo:GetFrameLevel() + 5)
	else
		nav.Menu:SetPoint("RIGHT", nav, "RIGHT", -10, 0)
	end
	-- the tools (skip, nearby, report) in a row at the top-left
	local x, last = SV.pad, false
	for _, b in ipairs({ nav.Skip, nav.Nearby, nav.Report }) do
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", nav, "TOPLEFT", x, -SV.btnY)
		if b:IsShown() then
			x = x + b:GetWidth() + SV.btnGap
			last = true
		end
	end
	local left = last and (x - SV.btnGap + SV.clusterGap) or SV.pad
	-- title (levels and name), centred between the tools and prev
	local title = GF.svText("SvTitle", "svHead", "accent", "CENTER")
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", nav, "TOPLEFT", left, -SV.titleTop)
	title:SetPoint("TOPRIGHT", nav.Prev, "TOPLEFT", -SV.titleGap, SV.btnY - SV.titleTop)
	local sg = GF.svGuide
	local range = sg and UI.LevelRange(sg.minLevel, sg.maxLevel)
	title:SetText((range and range ~= "" and (range .. "  ") or "") .. (nav.Title:GetText() or ""))
	title:Show()
	nav.Title:Hide()
	-- "Step X of Y" under it, from the count the navigator already shows
	local step = GF.svText("SvStep", "svTiny", "textDim", "LEFT")
	step:ClearAllPoints()
	step:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", left, SV.stepBottom)
	step:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", -(SV.rightClear + SV.levelW), SV.stepBottom)
	local cur, total = (nav.Steps.Count:GetText() or ""):match("(%d+)%s*/%s*(%d+)")
	step:SetText(cur and string.format(L["Step %d of %d"], tonumber(cur), tonumber(total)) or "")
	step:SetShown(guideShown)
	nav.Steps.Count:Hide()
	nav.Steps.Hit:ClearAllPoints()
	nav.Steps.Hit:SetAllPoints(step)
	-- the player's level, bottom-right
	local lvl = GF.svText("SvLevel", "svTiny", "textDim", "RIGHT")
	lvl:ClearAllPoints()
	lvl:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", -SV.rightClear, SV.stepBottom)
	lvl:SetText(string.format(L["Level %d"], UnitLevel and UnitLevel("player") or 1))
	lvl:SetShown(guideShown)
	-- the thin class-coloured track along the header's bottom; the footer is a strip over it
	-- (so its hover and drag work there), the bar's percent text is left out
	foot:ClearAllPoints()
	foot:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(SV.footH)
	foot.Pct:Hide()
	if rawget(foot, "Status") then foot.Status:Hide() end
	foot.Line:ClearAllPoints()
	foot.Line:SetPoint("BOTTOMLEFT", foot, "BOTTOMLEFT", SV.pad, SV.trackBottom)
	foot.Line:SetHeight(SV.trackH)
	foot.Line:Show()
end

ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	if F and Theme.Savanna and Theme.Savanna() then
		local lvl = rawget(nav, "SvLevel")
		if lvl then lvl:SetText(string.format(L["Level %d"], tonumber(level) or UnitLevel("player") or 1)) end
	end
end)

local function fillUpcoming(E, index)
	local open = upcomingOpen()
	local cap = tonumber(ns.Get("ui.upcoming")) or 2
	local want = not compact() and ns.Get("showStepList") ~= false and cap > 0
	if not want then
		for i = 1, #upRows do upRows[i]:Hide() end
		upnext.psCount = 0
		GF.listKey = nil
		upnext:Hide()
		return
	end
	local guide = E.GetGuide and E.GetGuide()
	local count = E.GetStepCount and E.GetStepCount() or 0
	local key = (guide and guide.id or "") .. ":" .. index .. ":" .. count .. ":" .. cap
	if GF.listKey ~= key then
		GF.listKey = key
		if upnext.List then W.ScrollTo(upnext.List, 0) end
		for i = 1, #upRows do upRows[i]:Hide() end
		local n, i = 0, index + 1
		while n < cap and i <= count do
			local v = E.GetStepView(i)
			if v and v.status ~= "na" and not v.along and not UI.StepHidden(i) then
				n = n + 1
				local r = upRow(n)
				r.psIndex = i
				r.psSummary = UI.StepSummary(v)
				local warn = false
				for _, gv in ipairs(v.goals) do
					if gv.pinOpen then warn = warn == true or gv.pinOpen end
				end
				if warn then r.psSummary = r.psSummary .. " (" .. (warn == true and L["pinned, still open"] or L["still open"]) .. ")" end
				r.Num:SetText(UI.StepNo(i))
				GF.FillEntry(r, v, warn)
			end
			i = i + 1
		end
		upnext.psCount = n
	end
	local n = upnext.psCount or 0
	for i = 1, n do upRows[i]:SetShown(open) end
	upnext.Toggle.Label:SetText(n == 1 and L["Up next \194\183 1 step"] or string.format(L["Up next \194\183 %d steps"], n))
	upnext.Toggle.Icon:SetTexture(Theme.Media(open and "chevron-up" or "chevron-down"))
	upnext:SetShown(n > 0)
end

local function nextOf(E, index, groups, focus)
	for gi = (focus or 0) + 1, #groups do
		local g = groups[gi]
		if not g.done then return UI.GroupName(view, g), g.kind end
	end
	local count = E.GetStepCount and E.GetStepCount() or 0
	for s = index + 1, count do
		local v = E.GetStepView(s)
		if v and v.status ~= "na" and not v.along and not UI.StepHidden(s) then
			local gs, f = UI.StepGroups(v)
			local g = gs[f or 1] or gs[1]
			if g then return UI.GroupName(v, g), g.kind end
			return nil
		end
	end
	return nil
end

local function alongKeys(g)
	local a = g.quest and g.oi and ("q" .. g.quest .. ":" .. g.oi) or nil
	local id = g.npc or g.item or g.object
	local b = id and ((g.t or "") .. ":" .. id .. ":" .. (g.quest or "")) or nil
	return a, b
end

local function fillAlong(E)
	for i = 1, #alongRows do alongRows[i]:Hide() end
	if compact() or not E.GetAlong then
		along:Hide()
		return
	end
	local inStep = {}
	for _, g in ipairs(view and view.goals or {}) do
		if g.status ~= "na" then
			local a, b = alongKeys(g)
			if a then inStep[a] = true end
			if b then inStep[b] = true end
		end
	end
	local n, untilStep, mixed = 0, nil, false
	for _, s in ipairs(E.GetAlong()) do
		for _, gv in ipairs(s.goals) do
			local a, b = alongKeys(gv)
			if n < ALONG_MAX and not ((a and inStep[a]) or (b and inStep[b])) then
				n = n + 1
				if not s.untilStep or (untilStep and untilStep ~= s.untilStep) then mixed = true end
				untilStep = untilStep or s.untilStep
				local r = alongRow(n)
				r.psStep, r.psGoal, r.psTitle, r.psPin = gv.step or s.index, gv.index, s.title or UI.GoalLine(gv), s.pin
				r.psPlace = gv.map and gv.x and gv.y and true or nil
				r.Icon:SetTexture(Theme.VerbIcon(gv.t))
				r.Text:SetText(UI.GoalLine(gv))
				r:Show()
			end
		end
	end
	along.Label:SetText((untilStep and not mixed) and string.format(L["Along the way, until step %d"], UI.StepNo(untilStep)) or L["Along the way"])
	along:SetShown(n > 0)
end

GF.HERE_DIST = { round = 5 }

function GF.FillHere(E)
	-- Hide when the current engine has no While-here list (or the list is empty),
	-- so the panel never sits on the window as an empty box.
	local list = E and E.GetWhileHereList and E.GetWhileHereList() or nil
	local tight = compact()
	local here = GF.here
	if not here then return end
	local body = here.Body
	if not (list and list[1]) then
		here.psKey = nil
		if here.Rows then
			for _, r in ipairs(here.Rows) do r.psView = nil; r:Hide() end
		end
		here:Hide()
		return
	end
	local keys = {}
	for i, v in ipairs(list) do
		local r = GF.HereRow(i)
		r.psView = v
		keys[i] = v.step .. ":" .. v.index
		r.Icon:SetTexture(Theme.VerbIcon(v.here == "turnin" and "turnin" or v.t))
		r.Text:SetText(v.here == "turnin" and (v.hereText or "") or UI.GoalLine(v))
		r.Sub:SetText(string.format(L["Step %d"], UI.StepNo(v.step)))
		r.Sub:SetShown(not tight)
		r.Dist:SetText(v.yards and ns.FormatDistance(v.yards, GF.HERE_DIST) or "")
		r:Show()
	end
	for i = #list + 1, #here.Rows do
		here.Rows[i].psView = nil
		here.Rows[i]:Hide()
	end
	local fresh = here.psKey == nil
	local wasShown = here:IsShown()
	here.psKey = table.concat(keys, " ")
	here:Show()
	if fresh and F:IsVisible() and not GF.catchingUp then
		Anim.To(body, "alpha", wasShown and body:GetAlpha() or 0, 1, Anim.BASE, "out")
		Anim.To(body, "offsetX", -8, 0, Anim.BASE, "out")
	elseif not Anim.IsRunning(body, "alpha") then
		body:SetAlpha(1)
		Anim.Anchor(body, "TOPLEFT", here, "TOPLEFT", 0, 0)
	end
end

function GF.HereChanged()
	if not F or state ~= "steps" or not view then return end
	GF.FillHere(Engine())
	GF.Layout()
end

function GF.HereMoved(yards, i)
	local here = GF.here
	local r = here and here.Rows[i or 1]
	if not (F and r and r.psView and type(yards) == "number") then return end
	r.Dist:SetText(ns.FormatDistance(yards, GF.HERE_DIST))
	if here:IsShown() then
		local was = here:GetHeight()
		if GF.LayoutHere(F:GetWidth()) ~= was then GF.Layout() end
	end
end

local function fillAfter(E, index, groups, focus)
	if compact() then
		after:Hide()
		return
	end
	local whole = wholeStep() or not focus
	if not whole then
		for gi = focus + 1, #groups do
			if not groups[gi].done then
				after:Hide()
				return
			end
		end
	end
	local persons, at = 0, nil
	for gi, g in ipairs(groups) do
		if g.kind ~= "here" then
			persons = persons + 1
			if gi == focus then at = persons end
		end
	end
	if not whole then at = nil end
	local name, kind = nextOf(E, index, groups, focus)
	if name and name ~= "" then
		local hex = Theme.Hex(kind == "npc" and "npc" or (kind == "object" and "object" or "textDim"))
		after.Text:SetText(L["Then:"] .. " |c" .. hex .. name .. "|r")
	else
		after.Text:SetText("")
	end
	if at and persons > 1 then
		after.Count:SetText(string.format(L["Person %d of %d"], at, persons))
	else
		after.Count:SetText("")
	end
	after:SetShown((name and name ~= "") or (at and persons > 1) and true or false)
end

local function shownGroup(v, groups, focus)
	if focus and groups[focus] then return groups[focus] end
	local all = {}
	for i in ipairs(v.goals) do all[#all + 1] = i end
	return { kind = "here", goals = all, done = true }
end

local function shownGoals(v, group)
	local list, others = {}, 0
	for _, gi in ipairs(group.goals or {}) do
		local goal = v.goals[gi]
		if goal and goal.status ~= "na" and not goal.folded then
			list[#list + 1] = UI.ReadingGoal(v, goal)
			if not goal.header then others = others + 1 end
		end
	end
	if others == 0 then return list, nil end
	local out, header = {}, nil
	for _, goal in ipairs(list) do
		if goal.header then header = header or goal else out[#out + 1] = goal end
	end
	return out, header
end

local function cardGoals(v, groups, focus)
	local _, header = shownGoals(v, shownGroup(v, groups, focus))
	local CC, E = UI.ClassCard, Engine()
	local fold = CC and E and E.GetGuide and CC.Fold(E.GetGuide(), v)
	local list = {}
	for gi, goal in ipairs(v.goals) do
		if goal.status ~= "na" and not goal.folded and gi ~= fold and not (header and header.index == gi) then
			list[#list + 1] = UI.ReadingGoal(v, goal)
		end
	end
	return list, header
end

local function rowWho(goal, groups, focus)
	local grp = focus and goal.group ~= focus and groups[goal.group]
	if not grp or not grp.name or grp.name == "" or (grp.kind ~= "npc" and grp.kind ~= "object") then return nil end
	return "|c" .. Theme.Hex(grp.kind) .. grp.name .. "|r"
end

local function countsOf(list, here)
	if here then
		local kills, items, other, gotos = 0, 0, 0, 0
		for _, g in ipairs(list) do
			if g.status ~= "done" and g.status ~= "skipped" then
				if g.t == "kill" then
					kills = kills + 1
				elseif g.t == "collect" then
					items = items + 1
				elseif g.t == "goto" then
					gotos = gotos + 1
				else
					other = other + 1
				end
			end
		end
		local all = kills + items + other
		if all == 0 then all = gotos end
		if all == 0 then return nil end
		if other > 0 or kills + items == 0 then return all == 1 and L["1 goal"] or string.format(L["%d goals"], all) end
		if items == 0 then return kills == 1 and L["1 kill"] or string.format(L["%d kills"], kills) end
		if kills == 0 then return items == 1 and L["1 item"] or string.format(L["%d items"], items) end
		return string.format(L["%d kills and items"], all)
	end
	local n, kinds = { quest = 0, handin = 0, task = 0 }, {}
	for _, g in ipairs(list) do
		if g.status ~= "done" and g.status ~= "skipped" then
			local k = (g.t == "accept" and "quest") or (g.t == "turnin" and "handin") or "task"
			if n[k] == 0 then kinds[#kinds + 1] = k end
			n[k] = n[k] + 1
		end
	end
	if #kinds == 0 then return nil end
	for i, k in ipairs(kinds) do
		local c = n[k]
		if k == "quest" then
			kinds[i] = c == 1 and L["1 quest"] or string.format(L["%d quests"], c)
		elseif k == "handin" then
			kinds[i] = c == 1 and L["1 hand-in"] or string.format(L["%d hand-ins"], c)
		else
			kinds[i] = c == 1 and L["1 task"] or string.format(L["%d tasks"], c)
		end
	end
	return table.concat(kinds, ", ")
end

local function paintLine(l, key, icon, iconColor, text, list, title, open)
	l.psKey, l.psGoals, l.psTitle = key, list, title
	l.Icon:SetTexture(icon == "check" and Theme.Media("check") or Theme.VerbIcon(icon))
	W.Color(l.Icon, iconColor)
	l.Text:SetText(text)
	if l ~= fold.glow then W.Color(l.Text, "textDim") end
	l.Chevron:SetTexture(Theme.Media(open and "chevron-up" or "chevron-down"))
	l.psK = nil
	l:SetAlpha(1)
	l:Show()
end

local DOT = "  \194\183  "

function GF.LevelText(v)
	if v % 1 == 0 then return string.format("%d", v) end
	return string.format("%.1f", floor(v * 10) / 10)
end

local function fillCard(sameFocus)
	local groups, focus = UI.StepGroups(view)
	local g = shownGroup(view, groups, focus)
	focusGroup = g
	if not sameFocus then resetModel() end
	local _, header = shownGoals(view, g)
	person.psHeaderGoal = header
	paintPerson(g)
	local why = view.why
	person.Why:SetText(why or "")
	person.Why:SetShown(why ~= nil)
	local Lv = ns.Levels
	local hint = Lv and Lv.StepHint and Lv.StepHint(view.index)
	if hint then
		person.Level:SetText(string.format(L["Level %d quest: you're %s"], hint.level, GF.LevelText(hint.you)))
		W.Color(person.Level, hint.level - floor(hint.you) >= 5 and "danger" or "warning")
	end
	person.Level:SetShown(hint ~= nil)
	-- a header that only repeats the step's own first line is left out (no second copy of the text)
	person.psHidden = (not person.psPerson) and not why and not hint and GF.HeaderIsDuplicate(person.Name:GetText())
	if person.psHidden then person.Where:SetShown(false) end
	person:SetShown(not person.psHidden)
	local CC, E = UI.ClassCard, Engine()
	local guide = E and E.GetGuide and E.GetGuide()
	local step = guide and guide.steps and guide.steps[view.index]
	local classHex = CC and CC.Fill(guide, view.index, view) or nil
	local classFold = CC and guide and CC.Fold(guide, view)
	local t = targetOf()
	local n, m = 0, 0
	area.n = 0
	local partySaid = {}
	local missingSaid = {}
	local escortSaid = false
	local function addRow(goal, who, aside, rec)
		n = n + 1
		local r = goalRow(n)
		local last = model.last[goal.index]
		local pop = (rec and rec.pop) or (not rec and sameFocus and goal.status == "done" and last ~= nil and last ~= "done")
		if rec then rec.pop = nil end
		local isCurrent = view.current ~= nil and goal.index == view.current and goal.status == "active"
		local party = UI.GroupLine(goal)
		local escort = UI.EscortLine(goal) ~= nil
		local raw = classHex and step and step.goals[goal.index]
		local hex = raw and CC.Colours(raw) and classHex or nil
		paintRow(r, goal, pop and true or false, sameFocus, isCurrent, party and partySaid[party], goal.quest and missingSaid[goal.quest], escort and escortSaid, who, aside, hex)
		if party then partySaid[party] = true end
		if escort then escortSaid = true end
		if goal.quest and goal.oi and goal.status ~= "skipped" then missingSaid[goal.quest] = true end
		r.Mark:SetShown(goal.status ~= "done" and goal.status ~= "skipped" and isTarget(goal, t) and not person.Mark:IsShown())
		r.psFold = rec
		if rec then
			rec.row = r
			r.psK = rec.k
			r:SetAlpha(rec.a or 1)
		else
			r.psK = nil
			r:SetAlpha(1)
		end
		r:Show()
		area.n = area.n + 1
		area.items[area.n], r.psAt = r, area.n
	end
	local function addLine(key, icon, iconColor, text, list, title, open)
		m = m + 1
		local l = cardLine(m)
		paintLine(l, key, icon, iconColor, text, list, title, open)
		area.n = area.n + 1
		area.items[area.n], l.psAt = l, area.n
		return l
	end
	local function goalsOf(grp)
		local list = shownGoals(view, grp)
		if classFold then
			for i = #list, 1, -1 do
				if list[i].index == classFold then table.remove(list, i) end
			end
		end
		return list
	end
	local function nameHex(grp)
		return Theme.Hex((grp.kind == "npc" or grp.kind == "object") and grp.kind or "text")
	end
	local function personOf(grp)
		if grp.kind == "npc" and grp.npc then return "npc:" .. grp.npc end
		if grp.kind == "object" and grp.object then return "object:" .. grp.object end
		return nil
	end
	fold.grow = nil
	if wholeStep() or not focus then
		for _, goal in ipairs(cardGoals(view, groups, focus)) do
			addRow(goal, rowWho(goal, groups, focus), focus ~= nil and goal.group ~= focus)
		end
	else
		local me, mine = personOf(g), {}
		if me then
			for gi = focus + 1, #groups do
				local who = personOf(groups[gi])
				if not who then break end
				if who == me then mine[gi] = true end
			end
			for gi = focus - 1, 1, -1 do
				local who = personOf(groups[gi])
				if not who then break end
				if who == me then mine[gi] = true end
			end
		end
		local mineBefore, mineAfter = {}, {}
		local later, laterOf = {}, {}
		for gi = focus + 1, #groups do
			local grp = groups[gi]
			local list2 = goalsOf(grp)
			if #list2 > 0 then
				local who = personOf(grp)
				local e = who and laterOf[who]
				if mine[gi] then
					for _, goal in ipairs(list2) do mineAfter[#mineAfter + 1] = goal end
				elseif e then
					for _, goal in ipairs(list2) do e.list[#e.list + 1] = goal end
				else
					e = { gi = gi, list = list2, prev = groups[gi - 1].kind }
					later[#later + 1] = e
					if who then laterOf[who] = e end
				end
			end
		end
		local before, names, named, early = {}, {}, {}, {}
		for gi = 1, focus - 1 do
			local grp = groups[gi]
			local list = goalsOf(grp)
			local who = personOf(grp)
			local e = who and laterOf[who]
			if #list > 0 and mine[gi] then
				for _, goal in ipairs(list) do mineBefore[#mineBefore + 1] = goal end
			elseif #list > 0 and e then
				local into = early[e]
				if not into then
					into = {}
					early[e] = into
				end
				for _, goal in ipairs(list) do into[#into + 1] = goal end
			elseif #list > 0 then
				for _, goal in ipairs(list) do before[#before + 1] = goal end
				if not (who and named[who]) then
					names[#names + 1] = "|c" .. nameHex(grp) .. UI.GroupName(view, grp) .. "|r"
					if who then named[who] = true end
				end
			end
		end
		for e, into in pairs(early) do
			for _, goal in ipairs(e.list) do into[#into + 1] = goal end
			e.list = into
		end
		if #before > 0 then
			addLine("before", "check", "success", table.concat(names, ", "), before, L["Done"], model.open.before)
			if model.open.before then
				for _, goal in ipairs(before) do addRow(goal, rowWho(goal, groups, focus), true) end
			end
		end
		fold.serial = fold.serial + 1
		local list = mineBefore
		for _, goal in ipairs(goalsOf(g)) do list[#list + 1] = goal end
		for _, goal in ipairs(mineAfter) do list[#list + 1] = goal end
		local kept, doneList, first = {}, {}, nil
		for i, goal in ipairs(list) do
			local gi = goal.index
			local rec = fold.of[gi]
			if goal.status == "done" then
				if not rec and not model.folded[gi] then
					local last = model.last[gi]
					if sameFocus and last and last ~= "done" then
						rec = fold.start(gi)
					else
						model.folded[gi] = true
					end
				end
				if rec then
					rec.seen = fold.serial
					if not first or rec.at < first.at then first = rec end
				else
					doneList[#doneList + 1] = goal
				end
				kept[i] = rec or false
			else
				model.folded[gi] = nil
				if rec then fold.drop(rec) end
				kept[i] = true
			end
		end
		for i = fold.n, 1, -1 do
			if fold.list[i].seen ~= fold.serial then fold.drop(fold.list[i]) end
		end
		local done = #doneList
		if done > 0 or first then
			local l = addLine("done", "check", "success", string.format(L["%d done"], max(done, 1)), doneList, L["Done"], model.doneOpen)
			for i = 1, fold.n do fold.list[i].grow = nil end
			if done == 0 then
				fold.grow = l
				first.grow = true
				local k = first.k or 1
				l.psK = 1 - k
				l:SetAlpha(1 - k)
			elseif sameFocus and done > model.doneN and not Anim.Reduced() then
				fold.glow, fold.glowAt = l, GetTime()
				W.Color(l.Text, "accent")
				fold.run()
			end
		end
		model.doneN = done
		for i, goal in ipairs(list) do
			local k = kept[i]
			if k == true then
				addRow(goal, nil, false)
			elseif k then
				addRow(goal, nil, false, k)
			elseif model.doneOpen then
				addRow(goal, nil, false)
			end
		end
		local shown = #later > CARD.ahead + 1 and CARD.ahead or #later
		local function namesOf(list2)
			local open, places = {}, {}
			for _, goal in ipairs(list2) do
				if goal.status ~= "done" and goal.status ~= "skipped" then
					local into = goal.t == "goto" and places or open
					into[#into + 1] = goal
				end
			end
			if #open == 0 then open = places end
			if #open == 0 or #open > 2 then return nil end
			local said = UI.GoalText(open[1])
			if open[2] then said = said .. ", " .. UI.GoalText(open[2]) end
			return said
		end
		local function groupLine(e)
			local gi, grp, list2 = e.gi, groups[e.gi], e.list
			local open = model.open[gi]
			local here = grp.kind ~= "npc" and grp.kind ~= "object"
			local counts = countsOf(list2, here)
			local said = counts and namesOf(list2)
			local name = UI.GroupName(view, grp)
			local muted = Theme.Hex("textMuted")
			if counts and here then
				local prev = e.prev == "npc" or e.prev == "object"
				local label = open and (prev and L["Then out here"] or L["Out here"])
					or ((prev and L["Then out here:"] or L["Out here:"]) .. " " .. (said or counts))
				addLine(gi, "goto", "textDim", label, list2, name, open)
			elseif counts then
				local tail = said and ("|c" .. muted .. DOT .. "|r" .. said) or ("|c" .. muted .. DOT .. counts .. "|r")
				addLine(gi, GROUP_VERB[grp.kind], "textDim", L["Then:"] .. " |c" .. nameHex(grp) .. name .. "|r" .. (open and "" or tail), list2, name, open)
			else
				addLine(gi, "check", "success", "|c" .. nameHex(grp) .. name .. "|r", list2, name, open)
			end
			if open then
				for _, goal in ipairs(list2) do addRow(goal, nil, true) end
			end
		end
		for i = 1, shown do groupLine(later[i]) end
		if shown < #later then
			local rest = {}
			for i = shown + 1, #later do
				for _, goal in ipairs(later[i].list) do rest[#rest + 1] = goal end
			end
			local counts = countsOf(rest, false)
			local text = string.format(L["+ %d more people"], #later - shown)
			if counts then text = text .. "|c" .. Theme.Hex("textMuted") .. DOT .. counts .. "|r" end
			addLine("more", "talk", "textDim", text, rest, L["Later in this step"], model.open.more)
			if model.open.more then
				for i = shown + 1, #later do groupLine(later[i]) end
			end
		end
	end
	for gi, goal in ipairs(view.goals) do model.last[gi] = goal.status end
	for i = n + 1, #rows do
		local r = rows[i]
		r:Hide()
		r.psGoal, r.psStatus, r.psFold, r.psK = nil, nil, nil, nil
	end
	for i = m + 1, #lines do lines[i]:Hide() end
	local i = area.n + 1
	while area.items[i] do
		area.items[i] = nil
		i = i + 1
	end
	local shown = ns.Get("ui.showNotes") and not compact()
	local note = shown and view.note or nil
	if note == "" then note = nil end
	local pic = shown and view.image and view.image.texture and view.image or nil
	if pic and not card.Tip.Image:SetTexture(pic.texture) then pic = nil end
	if not pic then card.Tip.Image:SetTexture(nil) end
	card.Tip.psImage = pic
	card.Tip.Text:SetText(note or (pic and L["Picture of this spot"]) or "")
	card.Tip:SetShown(note ~= nil or pic ~= nil)
	W.SetIcon(card.Tip.Toggle, tipOpen and "chevron-up" or "chevron-down")
	return groups, focus
end

local function showSteps(show)
	card:SetShown(show)
	after:SetShown(show and after:IsShown())
	along:SetShown(show and along:IsShown())
	GF.here:SetShown(show and GF.here:IsShown())
	upnext:SetShown(show and upnext:IsShown())
	empty:SetShown(not show)
end

function GF.Render()
	if not F or not ns.IsLoggedIn() then return end
	local E, G = Engine(), ns.Guides
	strip.psHasTabs = GF.TabsOf(E) ~= nil
	local guide = E and E.GetGuide and E.GetGuide()
	local list = G and G.List and G.List()
	if not guide then
		navigatorFor(nil)
		view, shownIndex, shownGuide, shownFocus = nil, nil, nil, nil
		setEmpty((list and #list > 0) and "noguide" or "noguides")
		showSteps(false)
		GF.Layout()
		return
	end
	local index = GF.catchUpIndex or (E.GetStepIndex and E.GetStepIndex())
	navigatorFor(guide, index)
	local k = notices.stepSkip
	if k and k.guideId == guide.id then
		local sv = E.GetStepView(k.step)
		if not (sv and sv.skipped) then notices.stepSkip = nil end
	end
	local v = index and E.GetStepView(index)
	if not v then
		view, shownIndex, shownGuide, shownFocus = nil, nil, guide.id, nil
		setEmpty("complete")
		showSteps(false)
		GF.Layout()
		GF.PaintProgress(true)
		return
	end
	local live = index == (E.GetLiveStep and E.GetLiveStep())
	local notice = live and ((E.StartGate and E.StartGate(guide.id) and "notyet") or (E.AwayStart and E.AwayStart(guide.id) and "away"))
	if notice then
		view, shownIndex, shownGuide, shownFocus = nil, nil, guide.id, nil
		setEmpty(notice)
		showSteps(false)
		GF.Layout()
		return
	end
	local stepChanged = shownGuide ~= guide.id or shownIndex ~= index
	if stepChanged then tipOpen = ns.Get("ui.notesOpen") and true or false end
	view = v
	if v.skipped then GF.PaintSkip(true, false) end
	state = "steps"
	local _, f0 = UI.StepGroups(v)
	local focusChanged = stepChanged or shownFocus ~= f0
	local groups, focus = fillCard(not focusChanged)
	if after then after:Hide() end
	if along then along:Hide() end
	if upnext then upnext:Hide() end
	GF.FillHere(E)
	fillUpcoming(E, index)
	showSteps(true)
	GF.Layout()
	followCurrent(focusChanged)
	GF.PaintProgress(shownGuide == guide.id)
	if focusChanged and F:IsVisible() and not GF.catchingUp then
		Anim.To(card, "alpha", 0, 1, Anim.BASE, "out")
		Anim.To(card, "offset", -6, 0, Anim.BASE, "out")
	end
	if F:IsVisible() and not GF.catchingUp and UI.ClassCard then UI.ClassCard.Celebrate() end
	shownIndex, shownGuide, shownFocus = index, guide.id, focus
end

function GF.ShownStep() return shownIndex end

function GF.Update()
	if not F or state ~= "steps" or not view then return GF.Render() end
	local E = Engine()
	local index = E.GetStepIndex and E.GetStepIndex()
	if index ~= shownIndex then return GF.Render() end
	local v = E.GetStepView(index)
	if not v then return GF.Render() end
	local groups, focus = UI.StepGroups(v)
	if focus ~= shownFocus then return GF.Render() end
	view = v
	fillCard(true)
	if after then after:Hide() end
	if along then along:Hide() end
	if upnext then fillUpcoming(E, index) end
	GF.FillHere(E)
	GF.Layout()
	GF.PaintProgress(true)
	followCurrent(false)
end

function GF.Refill()
	if not F or state ~= "steps" or not view then return end
	fillCard(true)
	GF.Layout()
	followCurrent(false)
end

function GF.UpdateTargets()
	if not F or state ~= "steps" or not focusGroup then return end
	local t = targetOf()
	person.Mark:SetShown(personMarked(t))
	for i = 1, #rows do
		local r = rows[i]
		if r:IsShown() and r.psGoal then
			r.Mark:SetShown(r.psGoal.status ~= "done" and r.psGoal.status ~= "skipped" and isTarget(r.psGoal, t) and not person.Mark:IsShown())
		end
	end
end

function GF.TabsOf(E) return tabsOf(E) end

---------------------------------------------------------------------------
-- Transparent mode: chrome on hover
---------------------------------------------------------------------------

local watcher = CreateFrame("Frame")
local hovering = false

local function chromeAlpha()
	if not transparent() then return 1 end
	return hovering and 1 or 0
end

local function fadeChrome(to)
	for i = 1, #chrome do
		local c = chrome[i]
		if to == 1 then
			Anim.To(c, "alpha", c:GetAlpha(), 1, Anim.FAST, "out")
		else
			Anim.To(c, "alpha", c:GetAlpha(), 0, Anim.BASE, "out")
		end
	end
end

local function watch()
	if F:IsMouseOver(4, -4, -4, 4) then return end
	hovering = false
	watcher:SetScript("OnUpdate", nil)
	if transparent() then fadeChrome(0) end
end

function GF.HoverIn()
	if not F or hovering then return end
	hovering = true
	if transparent() then
		fadeChrome(1)
		watcher:SetScript("OnUpdate", ns.Safe(watch))
	end
end

function GF.IsHovering() return hovering end

local function paintTrack(t)
	local r, g, b, a = Theme.Wash("progress")
	if Theme.Savanna and Theme.Savanna() then
		-- (the reference's black track at 55%, blended solid onto the header)
		local h = Theme.SAVANNA.head
		r, g, b, a = h[1] * 0.45, h[2] * 0.45, h[3] * 0.45, 1
	end
	t:SetVertexColor(r, g, b, transparent() and 0.15 or a)
end

function GF.ApplyStyle()
	if not F then return end
	local clear = transparent()
	F.psBare = clear
	Theme.Repaint(F)
	local skin = Theme.SkinKey()
	band:SetShown(not clear and skin == "nolvus")
	-- the crest is not part of the band's strip art: it stays up with any skin while the band paints it
	if band.psFaction and band.psEmblemOpt ~= false and band.psEmblem and band.psEmblemShadow then
		band.psEmblemShadow:Show()
		band.psEmblem:Show()
	end
	nav.TitleBar:SetShown(not clear and skin == "hearth")
	Theme.KitStrip(strip, not clear)
	Theme.KitHeader(person, not clear)
	if GF.sideTabs then
		-- the side tabs stand on their own: no frame behind them
		if Theme.SavannaDress then Theme.SavannaDress(GF.sideTabs, false) end
	end
	strip.Rule:SetShown(not clear)
	nav.Rule:SetShown(not clear)
	foot:SetAlpha(1)
	W.Painter(foot.Line.Track, paintTrack)
	if GF.here then W.Painter(GF.here.Panel, GF.PaintHerePanel) end
	for i = 1, #texts do Theme.SetOutline(texts[i], clear) end
	if not clear then
		watcher:SetScript("OnUpdate", nil)
		hovering = false
	end
	for i = 1, #chrome do
		Anim.Stop(chrome[i], "alpha")
		chrome[i]:SetAlpha(chromeAlpha())
	end
	GF.Layout()
end

---------------------------------------------------------------------------
-- Window state from settings
---------------------------------------------------------------------------

local function targetAlpha()
	local a = ns.Get("ui.opacity") or 1
	if inCombat and ns.Get("ui.combat") == "fade" then a = a * COMBAT_ALPHA end
	return a
end

local function hiddenInside()
	return inInstance and not openInside and ns.Get("ui.instance") == "hide"
end

function GF.ApplyVisibility()
	ns.SetGuideAwayInside(hiddenInside() and ns.Get("ui.shown"))
	if not F then return end
	local suppressed = ns.IsSuppressed and ns.IsSuppressed()
	local show = ns.Get("ui.shown") and not suppressed and not (inCombat and ns.Get("ui.combat") == "hide") and not hiddenInside()
	F:SetShown(show and true or false)
end

function GF.ToggleInside()
	if not (inInstance and shownOnEntry and ns.Get("ui.instance") == "hide" and ns.Get("ui.shown")) then return false end
	openInside = not openInside
	GF.ApplyVisibility()
	return true
end

function GF.ApplyAlpha(animate)
	if not F then return end
	if animate then
		Anim.To(F, "alpha", F:GetAlpha(), targetAlpha(), Anim.SLOW, "out")
	else
		Anim.Stop(F, "alpha")
		F:SetAlpha(targetAlpha())
	end
end

local function pinCorner()
	if ns.Get("ui.growUp") then return "BOTTOMLEFT", F:GetBottom() end
	return "TOPLEFT", F:GetTop()
end

function GF.Docked()
	local TS = ns.TrackerSlot
	return TS and TS.Docked and TS.Docked() or false
end

function GF.ApplyPosition()
	if not F then return end
	if GF.Docked() and ns.TrackerSlot.Place(F) then return end
	local pos = ns.Get("ui.pos")
	F:ClearAllPoints()
	if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then
		F:SetPoint(ns.Get("ui.growUp") and "BOTTOMLEFT" or "TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
	elseif ns.Get("ui.growUp") then
		F:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -64, 240)
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -64, -240)
	end
end

function GF.SavePosition()
	if not F then return end
	if GF.Docked() then return end
	local l = F:GetLeft()
	local _, y = pinCorner()
	if l and y then ns.Set("ui.pos", { floor(l + 0.5), floor(y + 0.5) }) end
end

function GF.ApplyLock()
	if not F then return end
	local locked = ns.Get("ui.locked") and true or false
	if locked then
		if F.psDragging then GF.DragStop() end
		if grip:GetScript("OnUpdate") then grip:GetScript("OnMouseUp")(grip) end
	end
	grip:SetShown(not locked)
	-- not movable while locked: nothing (a skin's title bar included) can start a move
	F:SetMovable(not locked)
end

function GF.ApplyWidth()
	if not F then return end
	local w = ns.Get("ui.width") or 340
	F:SetWidth(min(UI.MAX_WIDTH, max(UI.MIN_WIDTH, w)))
	GF.Layout()
end

function GF.ApplyCompact()
	if not F then return end
	GF.Render()
	GF.Layout()
end

-- While the Tracker scale slider is dragged: the scale alone, the pinned corner kept where it is.
-- No setting is written and nothing is repainted or laid out again; the release does that once.
function GF.PreviewScale(new)
	if not F or type(new) ~= "number" or new <= 0 then return end
	local old = F:GetScale()
	if math.abs(old - new) < 1e-4 then return end
	F.psScalePreview = true
	if GF.Docked() then
		F:SetScale(new)
		GF.ApplyPosition()
		return
	end
	local l = F:GetLeft()
	local corner, y = pinCorner()
	F:SetScale(new)
	if l and y then
		F:ClearAllPoints()
		F:SetPoint(corner, UIParent, "BOTTOMLEFT", l * old / new, y * old / new)
	end
end

function GF.ApplyScale()
	local new = ns.Get("ui.scale") or 1
	local old = F:GetScale()
	if old == new then
		-- after a live preview the scale is already there: save the spot and repaint once
		if F.psScalePreview then
			F.psScalePreview = nil
			if not GF.Docked() and type(ns.Get("ui.pos")) == "table" then
				local l = F:GetLeft()
				local _, y = pinCorner()
				if l and y then ns.Set("ui.pos", { floor(l + 0.5), floor(y + 0.5) }) end
			end
			Theme.Refresh()
		end
		return
	end
	F.psScalePreview = nil
	if GF.Docked() then
		F:SetScale(new)
		GF.ApplyPosition()
		Theme.Refresh()
		return
	end
	local l = F:GetLeft()
	local corner, y = pinCorner()
	F:SetScale(new)
	if l and y and type(ns.Get("ui.pos")) == "table" then
		F:ClearAllPoints()
		F:SetPoint(corner, UIParent, "BOTTOMLEFT", l * old / new, y * old / new)
		ns.Set("ui.pos", { floor(l * old / new + 0.5), floor(y * old / new + 0.5) })
	end
	Theme.Refresh()
end

local APPLY = {
	["ui.shown"] = function()
		if inInstance and ns.Get("ui.shown") then openInside = true end
		GF.ApplyVisibility()
	end,
	["ui.instance"] = function() GF.ApplyVisibility() end,
	["ui.scale"] = function() GF.ApplyScale() end,
	["ui.opacity"] = function() GF.ApplyAlpha(false) end,
	["ui.bgOpacity"] = function() GF.ApplyStyle() end,
	["ui.style"] = function() GF.ApplySkin(); GF.ApplyStyle() end,
	["ui.theme"] = function() GF.ApplySkin(); GF.ApplyStyle() end,
	["ui.locked"] = function() GF.ApplyLock() end,
	["ui.compact"] = function() GF.ApplyCompact() end,
	["ui.width"] = function() GF.ApplyWidth() end,
	["ui.pos"] = function() GF.ApplyPosition(); if ns.Get("ui.growUp") then GF.Layout() end end,
	["ui.growUp"] = function()
		-- in the quest tracker's spot: pin it where it is now (top, or bottom for Grow upward)
		local TS = ns.TrackerSlot
		if GF.Docked() and TS and TS.SaveDrag then TS.SaveDrag(F) else GF.SavePosition() end
		GF.Layout()
	end,
	["ui.barsBottom"] = function() GF.Layout() end,
	["ui.upcoming"] = function() GF.Render() end,
	["ui.upcomingOpen"] = function() GF.Render() end,
	["ui.showNotes"] = function() GF.Render() end,
	["ui.notesOpen"] = function() tipOpen = ns.Get("ui.notesOpen") and true or false; GF.Render(); GF.Layout() end,
	["ui.maxHeight"] = function() GF.Layout() end,
	["ui.height"] = function() GF.Layout() end,
	["ui.wholeStep"] = function() resetModel(); GF.Render() end,
	["ui.combat"] = function() GF.ApplyVisibility(); GF.ApplyAlpha(false) end,
	["ui.font"] = function() GF.Layout() end,
	["stepAnchor"] = function() if GF.top then GF.top.psPlaced = nil end; GF.Layout() end,
	["nav.nearbyButton"] = function()
		nav.Nearby:SetShown(ns.Get("nav.nearbyButton") ~= false)
		anchorSkip()
		GF.Layout()
	end,
}

local skinShown

-- a side tab's own body, drawn the way the tracker draws itself: the same stone and shade, the same
-- border colour, rounded corners. It runs 12 px under the tracker's edge (below the tracker's own art)
GF.SIDE_UNDER = 12
function GF.SidePaint(body)
	local b = body.psTab
	local active = b.psActive and true or false
	local F = GF.frame
	local sav = Theme.Savanna and Theme.Savanna() and Theme.SAVANNA
	if sav then
		body.Rock:Hide()
		body.Shade:Hide()
		body.Flat:SetColorTexture(sav.bg[1], sav.bg[2], sav.bg[3], 1)
		body.Flat:Show()
	else
		local a = min(1, ((F and F.psBgAlpha) or Theme.GroundAlpha()) / 0.94)
		local sr, sg, sb = Theme.StoneTint()
		body.Flat:Hide()
		body.Rock:SetVertexColor(sr, sg, sb, a)
		body.Rock:Show()
		body.Shade:SetColorTexture(0, 0, 0, 0.35 * a)
		body.Shade:Show()
	end
	body.Lit:SetShown(active)
	if body.Plate.SetBackdropBorderColor then
		local r, g, bl
		if sav then
			r, g, bl = sav.edge[1], sav.edge[2], sav.edge[3]
		else
			local _, br, bg, bb
			if Theme.KitBorderArt then _, br, bg, bb = Theme.KitBorderArt(true) end
			if br then r, g, bl = min(1, br * 1.25), min(1, bg * 1.25), min(1, bb * 1.25) else r, g, bl = 0.72, 0.54, 0.26 end
		end
		local k = active and 1 or 0.78
		body.Plate:SetBackdropBorderColor(min(1, r * (active and 1.15 or 1)) * k, min(1, g * (active and 1.15 or 1)) * k, min(1, bl * (active and 1.15 or 1)) * k, 1)
	end
	if active then
		b.Label:SetTextColor(1, 0.82, 0.2, 1)
		b.Icon:SetVertexColor(1, 0.82, 0.2, 1)
	else
		b.Label:SetTextColor(0.86, 0.8, 0.68, 1)
		b.Icon:SetVertexColor(0.8, 0.72, 0.55, 1)
	end
end
function GF.SideTabArt(b, active, towardRight)
	local body = rawget(b, "psSide")
	if not body then
		body = CreateFrame("Frame", nil, b)
		body:EnableMouse(false)
		body.psTab = b
		body.Rock = body:CreateTexture(nil, "BACKGROUND", nil, -7)
		body.Rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
		if body.Rock.SetHorizTile then body.Rock:SetHorizTile(true); body.Rock:SetVertTile(true) end
		body.Flat = body:CreateTexture(nil, "BACKGROUND", nil, -7)
		body.Shade = body:CreateTexture(nil, "BACKGROUND", nil, -5)
		body.Lit = body:CreateTexture(nil, "BACKGROUND", nil, -4)
		body.Lit:SetColorTexture(1, 0.8, 0.3, 0.12)
		for _, t in ipairs({ body.Rock, body.Flat, body.Shade, body.Lit }) do
			t:SetPoint("TOPLEFT", body, "TOPLEFT", 3, -3)
			t:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -3, 3)
		end
		body.Plate = CreateFrame("Frame", nil, body, BackdropTemplateMixin and "BackdropTemplate" or nil)
		body.Plate:SetAllPoints(body)
		body.Plate:EnableMouse(false)
		if body.Plate.SetBackdrop then
			body.Plate:SetBackdrop({
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				edgeSize = 14,
				insets = { left = 4, right = 4, top = 4, bottom = 4 },
			})
		end
		b.psSide = body
		W.Painter(body, GF.SidePaint)
	end
	local lvl = max(0, ((GF.frame and GF.frame:GetFrameLevel()) or 1) - 1)
	body:SetFrameLevel(lvl)
	body.Plate:SetFrameLevel(lvl)
	body:ClearAllPoints()
	if towardRight then
		body:SetPoint("TOPLEFT", b, "TOPLEFT", -GF.SIDE_UNDER, 0)
		body:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	else
		body:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		body:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", GF.SIDE_UNDER, 0)
	end
	b.Label:SetDrawLayer("OVERLAY", 7)
	GF.SidePaint(body)
	body:Show()
end

function GF.PaintTab(b)
	-- (bottom tabs look like the top ones; side tabs have a plate of their own)
	local turn = (GF.TabsLeft() and GF.sideTabs) and (GF.sideRight and "right" or "left") or nil
	if turn then
		local fr = rawget(b, "psFrameTex")
		if fr then fr:Hide() end
		Theme.KitRowLit(b, false, "rowLit", 0)
		Theme.KitHide(b, "tabTurn")
		Theme.KitHide(b, "tab")
		GF.SideTabArt(b, b.psActive, turn == "right")
		b.Selected:Hide()
		b.Bar:Hide()
		return
	end
	local side = rawget(b, "psSide")
	if side then side:Hide() end
	Theme.KitHide(b, "tabTurn")
	Theme.KitRowLit(b, false, "rowLit", 0)
	local kit = Theme.KitTab(b, b.psActive, nil, true)
	local bliz = Theme.SkinKey() == "hearth"
	local f = rawget(b, "psFrameTex")
	if bliz and not f then
		f = b:CreateTexture(nil, "BACKGROUND", nil, -7)
		f:SetTexture(Theme.Media("white"))
		b.psFrameTex = f
	end
	if f then
		f:SetShown(bliz)
		f:ClearAllPoints()
		f:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
		f:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
		f:SetHeight(b.psActive and 24 or 21)
		local top = b.psActive and { 0.231, 0.176, 0.078 } or { 0.122, 0.094, 0.047 }
		local bottom = b.psActive and { 0.09, 0.067, 0.039 } or { 0.051, 0.039, 0.02 }
		if f.SetGradient and CreateColor then
			f:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 1), CreateColor(top[1], top[2], top[3], 1))
		else
			f:SetVertexColor(top[1], top[2], top[3], 1)
		end
	end
	if bliz or kit then
		b.Selected:Hide()
		b.Bar:Hide()
		W.Color(b.Label, b.psActive and "title" or "tabRest")
	end
end

-- flat: one plain tinted texture, no bevel or gloss (#38)
local STATUS_BAR = "Interface\\Buttons\\WHITE8X8"

-- The game's own XP bar (the main status-tracking bar at the bottom of the screen) is hidden while
-- ours shows XP, and given back when ours is hidden or stops showing XP. Only its alpha and mouse
-- change (no hooks, nothing else touched); outside combat only, retried when combat ends.
function GF.GameXPBar(hide)
	local bar = _G.MainStatusTrackingBarContainer
	if not bar then return end
	hide = hide and true or false
	if GF.psGameXPHidden == hide then return end
	if InCombatLockdown and InCombatLockdown() then return end
	GF.psGameXPHidden = hide
	if hide then
		GF.psGameXPAlpha = bar:GetAlpha()
		bar:SetAlpha(0)
	else
		bar:SetAlpha(GF.psGameXPAlpha or 1)
	end
	local function mouse(f, depth)
		if depth > 3 then return end
		for _, c in ipairs({ f:GetChildren() }) do
			if c.EnableMouse and c.IsMouseEnabled then
				if hide then
					c.psNGMouse = c:IsMouseEnabled()
					c:EnableMouse(false)
				elseif c.psNGMouse ~= nil then
					c:EnableMouse(c.psNGMouse)
					c.psNGMouse = nil
				end
			end
			mouse(c, depth + 1)
		end
	end
	pcall(mouse, bar, 1)
end
local function footBar()
	local b = rawget(foot, "Status")
	if b then return b end
	b = CreateFrame("StatusBar", nil, foot)
	b:SetStatusBarTexture(STATUS_BAR)
	b:SetMinMaxValues(0, 1)
	-- the box around the fill: its dark ground and thin border sit 2 px outside the fill on every
	-- side, under it, so the fill never runs over the border and a dark gap shows all round (#38)
	local box = CreateFrame("Frame", nil, foot)
	box:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
	box:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
	box:SetFrameLevel(foot:GetFrameLevel() + 1)
	b:SetFrameLevel(foot:GetFrameLevel() + 3)
	b.Box = box
	b.Bg = box:CreateTexture(nil, "BACKGROUND")
	b.Bg:SetTexture(Theme.Media("white"))
	b.Bg:SetAllPoints(box)
	b.Bg:SetVertexColor(0, 0, 0, 0.75)
	Theme.Border(box, 0.42, 0.329, 0.125, 1)
	b:HookScript("OnShow", function() box:Show() end)
	b:HookScript("OnHide", function() box:Hide() end)
	b.PctLayer = CreateFrame("Frame", nil, b)
	b.PctLayer:SetAllPoints(b)
	b.PctLayer:SetFrameLevel(b:GetFrameLevel() + 6)
	b.Pct = b.PctLayer:CreateFontString(nil, "OVERLAY")
	Theme.Font(b.Pct, "small")
	b.Pct:SetPoint("LEFT", b, "RIGHT", 8, 0)
	b.Pct:SetJustifyH("LEFT")
	b.Pct:SetTextColor(1, 1, 1, 1)
	b.Pct:SetShadowColor(0, 0, 0, 1)
	b.Pct:SetShadowOffset(1, -1)
	foot.Status = b
	return b
end

GF.FOOT_PCT_W = 34
function GF.PaintStatus(frac, pctText)
	local b = rawget(foot, "Status")
	if not b or not b:IsShown() then return end
	b:SetValue(frac or 0)
	local t = b:GetStatusBarTexture()
	local xp = foot.psXP
	if not b.Rest then
		b.Rest = b:CreateTexture(nil, "ARTWORK", nil, -1)
		b.Rest:SetTexture(STATUS_BAR)
		b.Rest:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
		b.Rest:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	end
	if xp then
		local c = xp.rested and GF.XP_COLOR.rested or GF.XP_COLOR.normal
		if t then
			if t.SetGradient and CreateColor then t:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], 1), CreateColor(c[1], c[2], c[3], 1)) end
			t:SetVertexColor(c[1], c[2], c[3], 1)
		end
		-- the rested stretch: from the fill to current + rested XP, faint, in the bar's colour
		local w = b:GetWidth() or 0
		local upto = min(1, (xp.cur + xp.rest) / xp.max)
		if xp.rest > 0 and w > 0 and upto > 0 then
			b.Rest:SetVertexColor(c[1], c[2], c[3], 0.3)
			b.Rest:SetWidth(max(1, upto * w))
			b.Rest:Show()
		else
			b.Rest:Hide()
		end
		b.Pct:SetText(pctText or "")
		return
	end
	b.Rest:Hide()
	if b.psKitDrawn then
	elseif t and t.SetGradient and CreateColor then
		t:SetGradient("VERTICAL", CreateColor(0.91, 0.722, 0, 1), CreateColor(0.91, 0.722, 0, 1))
	elseif t then
		t:SetVertexColor(0.91, 0.722, 0, 1)
	end
	b.Pct:SetText(pctText or "")
end

function GF.ApplySkin()
	if not F then return end
	readMetrics()
	local skin = Theme.SkinKey()
	skinShown = skin
	F.psGuide = true
	Theme.Repaint(F)
	strip:SetHeight(TAB_H)
	nav:SetHeight(NAV_H)
	foot:SetHeight(PROG_H)
	local nb, ni = Theme.Metric("guideNavBtn", 24), Theme.Metric("guideNavIcon", 14)
	for _, b in ipairs({ nav.Prev, nav.Next }) do
		b:SetSize(nb, nb)
		b.Icon:SetSize(ni, ni)
		W.SetFramed(b, "red")
	end
	local gap = Theme.Metric("guideNavGap", 0)
	nav.Steps.Count:SetPoint("LEFT", nav.Prev, "RIGHT", gap, 0)
	nav.Next:SetPoint("LEFT", nav.Steps.Count, "RIGHT", gap, 0)
	local iw, ih, ig = Theme.Metric("guideIconBtnW", 24), Theme.Metric("guideIconBtnH", 24), Theme.Metric("guideIcon", 14)
	for _, key in ipairs({ "Menu", "Report", "Nearby" }) do
		local b = rawget(nav, key)
		if b then
			b:SetSize(iw, ih)
			b.Icon:SetSize(ig, ig)
			W.SetFramed(b, "icon")
		end
	end
	nav.Skip:SetHeight(nb)
	nav.Steps:SetHeight(nb)
	nav.Steps:SetPoint("LEFT", nav, "LEFT", PAD - 6, 0)
	W.Painter(nav.Rule, function(t)
		local k = Theme.SkinKey()
		if k == "halo" then
			t:SetVertexColor(Theme.Color("accentLine"))
		elseif k == "hearth" then
			t:SetVertexColor(Theme.Color("titleLine"))
		elseif Theme.Kit() then
			t:SetVertexColor(Theme.Color("separator"))
		else
			t:SetVertexColor(Theme.Wash("divider"))
		end
		t:SetHeight(Theme.Pixel(nav))
	end)
	person.Rule:SetShown(skin == "hearth")
	person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", UI.STEP_ICON_X - ICON / 2, -7)
	person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", UI.STEP_TEXT_X, -6)
	card.Tip.Text:SetPoint("TOPLEFT", card.Tip, "TOPLEFT", UI.STEP_TEXT_X, -6)
	card.Tip.Toggle:SetPoint("TOPLEFT", card.Tip, "TOPLEFT", 6, -3)
	for _, part in ipairs({ after, upnext.Toggle, GF.xp }) do
		part.Rule:SetPoint("TOPLEFT", part, "TOPLEFT", PAD, 0)
		part.Rule:SetPoint("TOPRIGHT", part, "TOPRIGHT", -PAD, 0)
	end
	after.Text:SetPoint("LEFT", after, "LEFT", PAD, 0)
	after.Count:SetPoint("RIGHT", after, "RIGHT", -PAD, 0)
	upnext.Toggle:SetHeight(UP_TOGGLE)
	upnext.Toggle.Label:SetPoint("LEFT", upnext.Toggle, "LEFT", PAD, 0)
	upnext.Toggle.Icon:SetPoint("RIGHT", upnext.Toggle, "RIGHT", -PAD, 0)
	GF.xp.Icon:SetPoint("LEFT", GF.xp, "LEFT", PAD, -1)
	GF.party.Icon:SetPoint("LEFT", GF.party, "LEFT", PAD, -1)
	banner.Icon:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD, -10)
	banner.Text:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD + 21, -9)
	for _, l in ipairs(lines) do
		local lh = CARD.lineH
		l.Icon:SetPoint("CENTER", l, "TOPLEFT", UI.STEP_ICON_X, -lh / 2)
		l.Text:SetPoint("TOPLEFT", l, "TOPLEFT", UI.STEP_TEXT_X, -twoLines(l.Text, lh))
		l.Chevron:SetPoint("CENTER", l, "TOPRIGHT", -8, -lh / 2)
	end
	for _, r in ipairs(rows) do
		r.Icon:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_ICON_X, -12 - ROW_PAD)
		r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", UI.STEP_TEXT_X, -2 - ROW_PAD)
		r.Dot:SetPoint("CENTER", r, "TOPLEFT", UI.STEP_TICK_X, -12 - ROW_PAD)
		r.Check:SetSize(CHECK, CHECK)
		placeCheck(r)
		Theme.Repaint(r.Check)
	end
	local bliz = Theme.GameSkin()
	foot.Line:SetHeight(3)
	foot.Line:SetPoint("LEFT", foot, "LEFT", PAD, 0)
	foot.Pct:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
	foot.Line:SetShown(not bliz)
	foot.Pct:SetShown(not bliz)
	if bliz then
		-- the footer: our own bar inside the window's frame with the percent inside it (the game's
		-- progress-bar art drew an empty gold-rimmed band with the text spilling out under it)
		local b = footBar()
		b:ClearAllPoints()
		local S = Theme.TRACKER_STYLE
		local il = Theme.Kit() and ((S and S.inset or 7) + 3) or 2
		local ir = Theme.Kit() and ((S and S.fill or 2) + 6) or 2
		-- a skinny flat bar (7 px) inside the strip, clear of its border on every side, with the
		-- percent beside it on the right where it stays readable (#38)
		b:SetPoint("LEFT", foot, "LEFT", il + 6, 1)
		b:SetPoint("RIGHT", foot, "RIGHT", -(ir + 6 + GF.FOOT_PCT_W), 1)
		b:SetHeight(7)
		b:Show()
		-- (the gap round the fill stays dark, whatever the theme's bar colour)
		b.Bg:SetVertexColor(0, 0, 0, 0.75)
		b.Box:SetShown(true)
		b.Pct:SetTextColor(Theme.Color("text"))
		if b.psKitDrawn then
			b:SetStatusBarTexture(STATUS_BAR)
			b:GetStatusBarTexture():SetTexCoord(0, 1, 0, 1)
			b.Bg:SetTexture(Theme.Media("white"))
			b.Bg:SetTexCoord(0, 1, 0, 1)
			if b.Bg.SetDesaturated then b.Bg:SetDesaturated(false) end
			b.Bg:SetVertexColor(0, 0, 0, 0.75)
			Theme.Border(b.Box, 0.42, 0.329, 0.125, 1)
			b.psKitDrawn = nil
		end
	elseif rawget(foot, "Status") then
		foot.Status:Hide()
	end
	local side = GF.SideTabsOn()
	for _, b in ipairs(tabButtons) do
		if not side then b:SetHeight(TAB_H) end
		GF.PaintTab(b)
	end
	if side then GF.RenderTabs() end
end

Theme.OnChanged(function()
	if F and skinShown and skinShown ~= Theme.SkinKey() then
		GF.ApplySkin()
		GF.ApplyStyle()
	end
end)

local function applyAll()
	GF.ApplySkin()
	F:SetScale(ns.Get("ui.scale") or 1)
	GF.ApplyPosition()
	GF.ApplyLock()
	GF.ApplyWidth()
	GF.ApplyAlpha(false)
	GF.ApplyStyle()
	GF.ApplyCompact()
	GF.ApplyVisibility()
end

---------------------------------------------------------------------------
-- Move and resize
---------------------------------------------------------------------------

local savePosition = GF.SavePosition

local function dragStart()
	if ns.Get("ui.locked") or not F:IsMovable() then return end
	if InCombatLockdown and InCombatLockdown() and F:IsProtected() then return end
	F.psDragging = true
	F:StartMoving()
end

local dragStop
GF.DragStart = function() dragStart() end
GF.DragStop = function() dragStop() end
function dragStop()
	if not F.psDragging then return end
	F.psDragging = nil
	F:StopMovingOrSizing()
	if GF.Docked and GF.Docked() and ns.TrackerSlot and ns.TrackerSlot.SaveDrag then
		ns.TrackerSlot.SaveDrag(F)
	else
		savePosition()
	end
	if UI.ClassToast and UI.ClassToast.Place then UI.ClassToast.Place(false) end
	if GF.top then GF.PlaceTop(GF.top:GetHeight()) end
	-- the crest, the side tabs and the Statistics tab move to the edge now facing the screen centre
	GF.sideSeen = GF.InwardRight()
	GF.PlaceCrest(true)
	GF.Layout()
	if GF.Root and GF.Root.RefreshStatistics then GF.Root:RefreshStatistics() end
end

local function resizeUpdate(self)
	local cx, cy = GetCursorPosition()
	local s = F:GetEffectiveScale()
	local x, y = cx / s, cy / s
	local changed = false
	local w = min(UI.MAX_WIDTH, max(UI.MIN_WIDTH, floor(self.psStartW + (x - self.psStartX) + 0.5)))
	if w ~= floor(F:GetWidth() + 0.5) then
		F:SetWidth(w)
		changed = true
	end
	if not self.psSized and abs(self.psStartY - y) >= 4 then self.psSized = true end
	if self.psSized then
		local h = floor(min(GF.MaxHeight(), max(GF.MIN_HEIGHT, self.psStartH + (self.psStartY - y))) + 0.5)
		if h ~= GF.dragHeight then
			GF.dragHeight = h
			changed = true
		end
	end
	if changed then GF.Layout() end
end

local function resizeStart(self, button)
	if ns.Get("ui.locked") then return end
	if button == "RightButton" then
		GF.dragHeight = nil
		ns.Set("ui.height", 0)
		return
	end
	local l, t = F:GetLeft(), F:GetTop()
	if l and t then
		F:ClearAllPoints()
		F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
	end
	local cx, cy = GetCursorPosition()
	local s = F:GetEffectiveScale()
	self.psStartX, self.psStartY = cx / s, cy / s
	self.psStartW, self.psStartH = F:GetWidth(), F:GetHeight()
	self.psSized = false
	self:SetScript("OnUpdate", ns.Safe(resizeUpdate))
end

local function resizeStop(self)
	if not self:GetScript("OnUpdate") then return end
	self:SetScript("OnUpdate", nil)
	ns.Set("ui.width", floor(F:GetWidth() + 0.5))
	if self.psSized and GF.dragHeight then ns.Set("ui.height", GF.dragHeight) end
	GF.dragHeight = nil
	savePosition()
	GF.ApplyPosition()
end

---------------------------------------------------------------------------
-- Menu
---------------------------------------------------------------------------

local function openMenu(button)
	if W.MenuShown(button) then return W.HideMenu() end
	local E = Engine()
	local hasGuide = E and E.GetGuide and E.GetGuide()
	local clear = transparent()
	local items = {
		{ text = L["Choose guide"], icon = "search", onClick = function() UI.ShowPicker() end },
		{ text = L["Open in new tab"], icon = "plus", disabled = not (E and E.OpenTab), onClick = function() UI.ShowPicker({ newTab = true }) end },
		{ text = L["Skip this step"], icon = "skip", disabled = not hasGuide, onClick = function() GF.SkipStep() end },
		{ text = L["Report a problem"], icon = "bug", onClick = function() UI.ShowReport() end },
		{ separator = true },
	}
	local pins = GF.PinItems(view)
	for _, it in ipairs(pins) do items[#items + 1] = it end
	if #pins > 0 then items[#items + 1] = { separator = true } end
	local unneeded = ns.RoutePlan and ns.RoutePlan.Unneeded() or nil
	if unneeded and #unneeded > 0 then
		table.insert(items, 5, { text = L["Clean up quest log (%d)"]:format(#unneeded), icon = "cross", onClick = function() UI.ShowQuestRoom() end })
	end
	for _, it in ipairs({
		{ text = L["Compact mode"], icon = "compact", checked = compact(), onClick = function() ns.Set("ui.compact", not compact()) end },
		{ text = L["Transparent"], icon = "layers", checked = clear, psSolidTheme = true, onClick = function() ns.Set("ui.style", clear and "standard" or "transparent") end },
		{ text = L["Lock window"], icon = "lock", checked = ns.Get("ui.locked") and true or false, onClick = function() ns.Set("ui.locked", not ns.Get("ui.locked")) end },
		{ separator = true },
		{ text = L["Reset guide progress"], icon = "reset", confirm = true, disabled = not hasGuide, tip = L["Clears your manual check-offs and skipped steps for this guide."],
			onClick = function() if E and E.ResetProgress then E.ResetProgress() end end },
		{ text = L["Options"], icon = "gear", onClick = function() UI.ShowOptions() end },
		{ text = L["Hide window"], icon = "close", onClick = function()
			ns.Set("ui.shown", false)
			ns.Print(L["Guide window hidden. Type /nolvus to bring it back."])
		end },
	}) do
		-- (Transparent is not offered in the second theme, Savanna: it is always solid)
		if not (it.psSolidTheme and Theme.Savanna and Theme.Savanna()) then items[#items + 1] = it end
	end
	if type(NolvusRecorder_Command) == "function" then
		table.insert(items, 5, { text = L["Recorder window"], icon = "record", onClick = function() NolvusRecorder_Command("ui") end })
	end
	W.ShowMenu(button, items)
end

GF.OpenMenu = openMenu

function GF.PinItems(v)
	local E, C, out, seen = Engine(), ns.Compat, {}, {}
	if not (v and v.goals and E and E.PinQuest) then return out end
	for _, gv in ipairs(v.goals) do
		local q = gv.quest
		if q and not seen[q] and C.IsOnQuest(q) and (E.IsPinned(q) or not C.IsQuestReadyForTurnIn(q)) then
			seen[q] = true
			local title = C.GetQuestTitle(q) or (L["Quest"] .. " " .. q)
			local pinned = E.IsPinned(q)
			out[#out + 1] = { text = string.format(pinned and L["Unpin %s"] or L["Pin %s as along the way"], title), icon = "pin",
				checked = pinned, onClick = function() E.PinQuest(q, not pinned) end }
		end
	end
	return out
end

local openNearby

local function openWeapons(button, entry)
	local Nearby = ns.Nav.nearby
	local fight = InCombatLockdown and InCombatLockdown()
	local items = {
		{ text = L["Back"], icon = "chevron-left", onClick = function() openNearby(button) end },
		{ separator = true },
	}
	for _, w in ipairs(entry.weapons) do
		local text, off = w.label, fight
		if w.known then
			text, off = string.format(L["%s (known)"], w.label), true
		elseif w.level then
			text, off = string.format(L["%s (from level %d)"], w.label, w.level), true
		end
		local line = w.line
		items[#items + 1] = { text = text, disabled = off, onClick = function() Nearby.Go("weapon", line) end }
	end
	W.ShowMenu(button, items)
end

local function openPage(button, entry)
	local Nearby = ns.Nav.nearby
	local fight = InCombatLockdown and InCombatLockdown()
	local items = {
		{ text = L["Back"], icon = "chevron-left", onClick = function() openNearby(button) end },
		{ separator = true },
	}
	for _, p in ipairs(entry.page) do
		local key = p.key
		items[#items + 1] = { text = p.label, disabled = fight, onClick = function() Nearby.Go(key) end }
	end
	W.ShowMenu(button, items)
end

function openNearby(button)
	if W.MenuShown(button) then return W.HideMenu() end
	local Nearby = ns.Nav and ns.Nav.nearby
	if not (Nearby and Nearby.MenuItems) then return end
	local fight = InCombatLockdown and InCombatLockdown()
	local items = {}
	if Nearby.Trip and Nearby.Trip() then
		items[1] = { text = L["Back to the guide"], icon = "chevron-left", onClick = function() Nearby.EndTrip() end }
		items[2] = { separator = true }
	end
	for _, e in ipairs(Nearby.MenuItems()) do
		if e.separator then
			items[#items + 1] = e
		elseif e.page then
			items[#items + 1] = { text = e.label .. "  \226\128\186", icon = e.icon, disabled = fight,
				onClick = function() openPage(button, e) end }
		elseif e.weapons then
			items[#items + 1] = { text = e.label .. "  \226\128\186", icon = e.icon, disabled = fight,
				onClick = function() openWeapons(button, e) end }
		else
			local key, line = e.key, e.line
			items[#items + 1] = { text = e.label, icon = e.icon, disabled = fight,
				onClick = function() Nearby.Go(key, line) end }
		end
	end
	W.ShowMenu(button, items)
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------

local function hoverable(frame)
	frame:HookScript("OnEnter", function() GF.HoverIn() end)
	return frame
end

local function draggable(frame)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", dragStart)
	frame:SetScript("OnDragStop", dragStop)
	return hoverable(frame)
end

function GF.HereRow(i)
	local here = GF.here
	local r = here.Rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, here.Body)
	r.psAt = i
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	W.Hover(r)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(ICON, ICON)
	W.Color(r.Icon, "accent")
	r.Close = W.IconButton(r, "close", 18, L["Not now (right-click)"], function()
		local E = Engine()
		if E then E.DismissWhileHere(r.psAt) end
	end)
	r.Dist = T(r, "small", "textMuted")
	r.Dist:SetJustifyH("RIGHT")
	r.Text = T(r, "goal", "text")
	r.Text:SetWordWrap(true)
	r.Text:SetJustifyV("TOP")
	r.Sub = T(r, "small", "textMuted")
	r:SetScript("OnClick", function(self, button)
		local E = Engine()
		if not E then return end
		if button == "RightButton" then E.DismissWhileHere(self.psAt) else E.AimWhileHere(self.psAt) end
	end)
	r:SetScript("OnEnter", function(self)
		local v = self.psView
		if not v then return end
		W.Tooltip(self, tooltipAnchor(), L["While you're here:"] .. " " .. (v.hereText or ""), {
			string.format(L["Step %d does this later; done now, that step is shorter or skipped when you get there."], UI.StepNo(v.step)),
			{ L["Click to point the arrow here"], Theme.Accent() },
			{ L["Right-click: not now, around here (twice: for the rest of this zone)."], Theme.Color("textDim") },
		})
		GF.HoverIn()
	end)
	r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	here.Rows[i] = r
	return r
end

function GF.BuildHere()
	local here = CreateFrame("Frame", nil, body)
	GF.here = here
	here.Rows = {}
	here:SetHeight(GF.HERE_H)
	local hb = CreateFrame("Frame", nil, here)
	hb:SetSize(300, GF.HERE_H)
	Anim.Anchor(hb, "TOPLEFT", here, "TOPLEFT", 0, 0)
	here.Body = hb
	here.Panel = hb:CreateTexture(nil, "BACKGROUND", nil, -6)
	here.Panel:SetTexture(Theme.Media("white"))
	W.Painter(here.Panel, GF.PaintHerePanel)
	here.Panel:SetPoint("TOPLEFT", hb, "TOPLEFT", PAD - 6, -3)
	here.Panel:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", -(PAD - 6), 3)
	here.Edge = hb:CreateTexture(nil, "ARTWORK")
	here.Edge:SetTexture(Theme.Media("white"))
	W.Color(here.Edge, "accent", 0.9)
	here.Edge:SetPoint("TOPLEFT", here.Panel, "TOPLEFT", 0, 0)
	here.Edge:SetPoint("BOTTOMLEFT", here.Panel, "BOTTOMLEFT", 0, 0)
	here.Edge:SetWidth(2)
	here.Label = T(hb, "small", "accent")
	here.Label:SetText(L["While you're here"])
	here:Hide()
end

local function build()
	readMetrics()
	F = CreateFrame("Frame", "NolvusGuideFrame", UIParent)
	F:SetFrameStrata("MEDIUM")
	F:SetClampedToScreen(true)
	F:SetMovable(not ns.Get("ui.locked"))
	F:EnableMouse(true)
	F:SetSize(ns.Get("ui.width") or 340, 200)
	-- every drag of the window (its strips, a skin's title bar) goes through the lock-aware handlers
	F.psDragStart, F.psDragStop = GF.DragStart, GF.DragStop
	F.psHeadInside = true   -- the window's name sits inside its frame's top, not above it
	F.psSavanna = true      -- part of the tracker: the second theme (Savanna) dresses it when chosen
	Theme.Skin(F, "window")
	F:SetScript("OnEnter", function() GF.HoverIn() end)
	GF.frame = F

	band = Theme.Band(F, "BACKGROUND", -5)
	band:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	-- The faction crest (the band's emblem: Alliance lion or Horde, same art and size) hangs off
	-- the window's edge facing the screen centre by the title, on its own layer above the border
	-- art and step boxes.
	GF.crest = CreateFrame("Frame", nil, F)
	GF.crest:EnableMouse(false)
	GF.crest:SetAllPoints(F)
	GF.crest:SetFrameLevel(F:GetFrameLevel() + 900)
	GF.crestArt = band.psEmblem
	if band.psEmblem and band.psEmblemShadow then
		band.psEmblemShadow:SetParent(GF.crest)
		band.psEmblem:SetParent(GF.crest)
		band.psEmblemShadow:SetDrawLayer("OVERLAY", 6)
		band.psEmblem:SetDrawLayer("OVERLAY", 7)
		for _, t in ipairs({ band.psEmblemShadow, band.psEmblem }) do
			t:ClearAllPoints()
			t:SetPoint("CENTER", F, "TOPRIGHT", 10, -22)
		end
		GF.crestParts = { band.psEmblemShadow, band.psEmblem }
	end

	strip = CreateFrame("Frame", nil, F)
	strip:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
	strip:SetHeight(TAB_H)
	draggable(strip)
	strip.Rule = W.Divider(strip)
	strip.Rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
	strip.Rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	strip.Add = W.IconButton(strip, "plus", 24, L["Open a guide in a new tab"], function()
		UI.ShowPicker({ newTab = true })
	end, 12)
	hoverable(strip.Add)
	strip.More = CreateFrame("Button", nil, strip)
	strip.More:SetSize(GF.MORE_W, TAB_H)
	W.Hover(strip.More, 0.7)
	strip.More.Label = T(strip.More, "title", "textDim")
	strip.More.Label:SetPoint("CENTER", strip.More, "CENTER", 0, 1)
	strip.More.Label:SetText(":")
	strip.More:SetScript("OnClick", function(self) GF.MoreTabsMenu(self) end)
	strip.More:SetScript("OnEnter", function(self)
		W.Color(self.Label, "text")
		W.Tooltip(self, "ANCHOR_TOP", self.psTip or "", { { L["Click to list them"], Theme.Accent() } })
		GF.HoverIn()
	end)
	strip.More:SetScript("OnLeave", function(self)
		W.Color(self.Label, "textDim")
		W.HideTooltip(self)
	end)
	strip.More:Hide()
	chrome[#chrome + 1] = strip
	F.psStrip = strip
	GF.sideTabs = CreateFrame("Frame", nil, F)
	GF.sideTabs:SetPoint("TOPRIGHT", F, "TOPLEFT", -2, 0)
	GF.sideTabs:SetSize(GF.SideW(), TAB_H)
	GF.sideTabs.psSavanna = true
	GF.sideTabs:Hide()
	F.psSideTabs = GF.sideTabs

	nav = CreateFrame("Frame", nil, F)
	nav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
	nav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	nav:SetHeight(NAV_H)
	F.psSavannaHeadTo = nav  -- (the second theme's header shade ends under the step row)
	draggable(nav)
	nav.Rule = W.Divider(nav)
	nav.Rule:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", 0, 0)
	nav.Rule:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	nav.TitleBar = nav:CreateTexture(nil, "BACKGROUND", nil, -4)
	nav.TitleBar:SetTexture(Theme.Media("white"))
	nav.TitleBar:SetPoint("TOPLEFT", nav, "TOPLEFT", 4, 0)
	nav.TitleBar:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", -4, 1)
	W.Painter(nav.TitleBar, function(t)
		local top, bottom = { Theme.Color("sky") }, { Theme.Color("skyBottom") }
		if t.SetGradient and CreateColor then
			t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 1), CreateColor(top[1], top[2], top[3], 1))
		else
			t:SetVertexColor(top[1], top[2], top[3], 1)
		end
	end)
	nav.TitleBar:Hide()
	nav.Steps = CreateFrame("Frame", nil, nav)
	nav.Steps:SetSize(100, 24)
	nav.Steps:SetPoint("LEFT", nav, "LEFT", PAD - 6, 0)
	nav.Prev = W.IconButton(nav.Steps, "chevron-left", 24, L["Previous step"], function(_, button)
		local E = Engine()
		if not (E and E.StepBack) then return end
		local ctrl = IsControlKeyDown and IsControlKeyDown() and not (IsAltKeyDown and IsAltKeyDown())
		E.StepBack(ctrl and "start" or (button == "RightButton" and "rewind") or nil)
	end)
	nav.Prev:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	nav.Prev.psTipLines = {
		{ L["Click: back one step"], Theme.Accent() },
		{ L["Right-click: back to the last step still to do"], Theme.Accent() },
		{ L["Ctrl-click: back to the start of the guide"], Theme.Accent() },
	}
	nav.Prev:SetPoint("LEFT", nav.Steps, "LEFT", 0, 0)
	nav.Steps.Count = T(nav.Steps, "number", "text")
	nav.Steps.Count:SetJustifyH("CENTER")
	nav.Steps.Count:SetPoint("LEFT", nav.Prev, "RIGHT", 0, 0)
	nav.Next = W.IconButton(nav.Steps, "chevron-right", 24, L["Next step"], function(_, button)
		local E = Engine()
		if E and E.StepForward then E.StepForward(button == "RightButton" and "fast" or nil) end
	end)
	nav.Next:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	nav.Next.psTipLines = {
		{ L["Click: on one step"], Theme.Accent() },
		{ L["Right-click: on to the next step still to do"], Theme.Accent() },
	}
	nav.Next:SetPoint("LEFT", nav.Steps.Count, "RIGHT", 0, 0)
	nav.Menu = W.IconButton(nav, "menu", 24, L["Menu"], openMenu)
	nav.Menu:SetPoint("RIGHT", nav, "RIGHT", -10, 0)
	GF.menuButton = nav.Menu
	nav.Report = W.IconButton(nav, "bug", 24, L["Report a problem"], function() UI.ShowReport() end)
	nav.Report.psTipLines = { L["Report an error or bug, or send an idea. The Nolvus app sends it after a /reload."] }
	nav.Report:SetPoint("RIGHT", nav.Menu, "LEFT", -4, 0)
	nav.Report:Hide()
	nav.Nearby = W.IconButton(nav, "icon-goto", 24, L["Nearby services"], openNearby)
	nav.Nearby.psTipLines = { L["Points the arrow at the nearest vendor, repair, inn, flight master or trainer."] }
	nav.Nearby:SetPoint("RIGHT", nav.Report, "LEFT", -4, 0)
	nav.Nearby:SetShown(ns.Get("nav.nearbyButton") ~= false)
	GF.nearbyButton = nav.Nearby
	local skip = CreateFrame("Button", nil, nav)
	skip:SetHeight(24)
	W.Hover(skip, 0.7)
	skip.Icon = W.Tex(skip, "ARTWORK", "skip", "textDim")
	skip.Icon:SetSize(11, 11)
	skip.Icon:SetPoint("LEFT", skip, "LEFT", 7, 0)
	skip.Label = T(skip, "small", "textDim")
	skip.Label:SetPoint("LEFT", skip.Icon, "RIGHT", 5, 0)
	skip.Label:SetText(L["Skip"])
	skip:SetWidth(floor(7 + 11 + 5 + skip.Label:GetStringWidth() + 8 + 0.5))
	skip:SetScript("OnClick", function() GF.SkipStep() end)
	skip:SetScript("OnEnter", function(self)
		if self:IsEnabled() then
			W.Color(self.Icon, "text")
			W.Color(self.Label, "text")
		end
		local lines = { L["The guide moves on and remembers it. Undo in the banner, or go back to the step to unskip it."] }
		local E = Engine()
		local loses = self:IsEnabled() and E and E.SkipLoses and UI.SkipLosesText(E.SkipLoses())
		if loses then lines[#lines + 1] = { loses, Theme.Color("text") } end
		W.Tooltip(self, "ANCHOR_BOTTOM", L["Skip this step"], lines)
		GF.HoverIn()
	end)
	skip:SetScript("OnLeave", function(self)
		GF.PaintSkip(self:IsShown(), self:IsEnabled())
		W.HideTooltip(self)
	end)
	skip:Hide()
	nav.Skip = skip
	anchorSkip()
	nav.Title = T(nav, "small", "textDim")
	local countHit = CreateFrame("Frame", nil, nav.Steps)
	countHit:SetAllPoints(nav.Steps.Count)
	countHit:EnableMouse(true)
	countHit:SetScript("OnEnter", function(self)
		local lines = {}
		if view and view.title and view.title ~= "" then lines[#lines + 1] = view.title end
		if nav.psMeta and nav.psMeta ~= "" then lines[#lines + 1] = nav.psMeta end
		W.Tooltip(self, tooltipAnchor(), nav.Title:GetText() or "", lines)
		GF.HoverIn()
	end)
	countHit:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	nav.Steps.Hit = countHit
	countHit:EnableMouseWheel(true)
	countHit:SetScript("OnMouseWheel", function(_, delta) GF.Scrub(delta) end)
	countHit:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" then GF.ShowOverview(self) end
	end)
	for _, b in ipairs({ nav.Menu, nav.Report, nav.Nearby, nav.Next, nav.Prev, nav.Skip }) do hoverable(b) end
	for _, c in ipairs({ nav.Menu, nav.Report, nav.Nearby, nav.Skip, nav.Steps, nav.Title }) do chrome[#chrome + 1] = c end

	body = CreateFrame("Frame", nil, F)
	body:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, 0)
	body:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	body:SetHeight(100)

	GF.top = CreateFrame("Frame", nil, F)
	GF.top:SetPoint("BOTTOMLEFT", F, "TOPLEFT", 0, GF.TOP_GAP)
	GF.top:SetPoint("BOTTOMRIGHT", F, "TOPRIGHT", 0, GF.TOP_GAP)
	GF.top:SetHeight(0.01)
	-- above the skin's border art (GameSkins puts it at the window's level + 500)
	GF.top:SetFrameLevel(F:GetFrameLevel() + 600)
	-- the current step box wears the tracker's own window look (frame, background, borders, theme
	-- colours), behind its boxes (its border art stays under them: level + 1, art at + 500)
	GF.topSkin = CreateFrame("Frame", nil, F)
	GF.topSkin:SetFrameLevel(F:GetFrameLevel() + 1)
	GF.topSkin:EnableMouse(false)
	GF.topSkin.psGuide, GF.topSkin.psHeadInside, GF.topSkin.psSavanna = true, true, true
	GF.topSkin.psTitle = ""
	Theme.Skin(GF.topSkin, "window")
	-- a whole frame like NPC & Tips (#33): its top bar sits above the boxes (the skin's head height),
	-- the Step tab in that bar, the bottom just under the boxes, exactly the boxes' width
	GF.topSkin:SetPoint("TOPLEFT", GF.top, "TOPLEFT", 0, GF.TopHeadH())
	GF.topSkin:SetPoint("BOTTOMRIGHT", GF.top, "BOTTOMRIGHT", 0, -4)
	GF.topSkin:Hide()
	GF.topSkin.psQuestMember = true
	F.psQuestPartner = GF.topSkin
	card = CreateFrame("Frame", nil, GF.top)
	Anim.Anchor(card, "TOPLEFT", GF.top, "TOPLEFT", 0, 0)

	goals = W.Scroll(card)
	W.ScrollBarInset(goals, 11)  -- (off the frame's right edge)
	goals:SetHeight(0.01)
	goals:EnableMouseWheel(false)
	goals:SetScript("OnMouseWheel", goalsWheel)
	goals.psOnValue = W.ScrollTo
	-- a real scrollbar: track and thumb always shown while there is more to scroll
	goals.Bar:SetAlpha(1)
	goals.Bar:HookScript("OnEnter", function() GF.BarWake() end)
	goals.Bar:HookScript("OnLeave", function() GF.BarWake() end)

	person = CreateFrame("Button", nil, card)
	person:RegisterForClicks("LeftButtonUp")
	person.Hover = person:CreateTexture(nil, "BACKGROUND")
	person.Hover:SetTexture(Theme.Media("white"))
	person.Hover:SetAllPoints(person)
	W.Painter(person.Hover, function(t)
		local r, g, b, a = Theme.Wash("hover")
		t:SetVertexColor(r, g, b, a * 0.7)
	end)
	person.Hover:Hide()
	person.Mark = person:CreateTexture(nil, "ARTWORK")
	person.Mark:SetTexture(Theme.Media("white"))
	person.Mark:SetWidth(2)
	person.Mark:SetPoint("TOPLEFT", person, "TOPLEFT", 0, -6)
	person.Mark:SetPoint("BOTTOMLEFT", person, "BOTTOMLEFT", 0, 4)
	W.Color(person.Mark, "accent")
	person.Mark:Hide()
	GF.NoWash(person.Hover)
	GF.NoWash(person.Mark)
	person.Icon = person:CreateTexture(nil, "ARTWORK")
	person.Icon:SetSize(ICON + 1, ICON + 1)
	person.Dot = person:CreateTexture(nil, "ARTWORK")
	person.Dot:SetTexture("Interface\\Buttons\\UI-RadioButton")
	person.Dot:SetSize(16, 16)
	person.Dot:SetPoint("CENTER", person, "TOPLEFT", UI.STEP_TICK_X, -15)
	person.Dot:SetTexCoord(0, 0.25, 0, 1)
	person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", UI.STEP_ICON_X - ICON / 2, -7)
	person.Name = T(person, "name", "personName")
	person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", UI.STEP_TEXT_X, -6)
	person.Where = T(person, "small", "textDim")
	person.Where:SetPoint("TOPLEFT", person.Name, "BOTTOMLEFT", 0, -3)
	person.Why = T(person, "small", "textDim")
	person.Why:SetJustifyH("LEFT")
	person.Why:SetWordWrap(true)
	person.Why:Hide()
	person.Level = T(person, "small", "warning")
	person.Level:SetJustifyH("LEFT")
	person.Level:SetWordWrap(true)
	person.Level:Hide()
	person.Rule = person:CreateTexture(nil, "ARTWORK")
	person.Rule:SetTexture(Theme.Media("white"))
	person.Rule:SetHeight(1)
	person.Rule:SetPoint("BOTTOMLEFT", person, "BOTTOMLEFT", PAD, 0)
	person.Rule:SetPoint("BOTTOMRIGHT", person, "BOTTOMRIGHT", -PAD, 0)
	W.Color(person.Rule, "separator")
	person.Rule:Hide()
	person:SetScript("OnClick", function(self) pointAt(self.psPlace, self.psLabel) end)
	person:SetScript("OnEnter", personEnter)
	person:SetScript("OnLeave", personLeave)
	person:SetScript("OnHide", personLeave)

	local tip = CreateFrame("Button", nil, card)
	W.Hover(tip, 0.6)
	tip.Text = T(tip, "note", "textDim")
	tip.Text:SetJustifyV("TOP")
	tip.Text:SetSpacing(3)
	tip.Text:SetPoint("TOPLEFT", tip, "TOPLEFT", UI.STEP_TEXT_X, -6)
	tip.Toggle = W.IconButton(tip, "chevron-down", 18, nil, nil, 10)
	tip.Image = tip:CreateTexture(nil, "ARTWORK")
	tip.Image:Hide()
	tip.Toggle:EnableMouse(false)
	tip.Toggle:SetPoint("TOPLEFT", tip, "TOPLEFT", PAD - 2, -3)
	tip:SetScript("OnClick", function()
		ns.Set("ui.notesOpen", not tipOpen)
	end)
	tip:SetScript("OnEnter", function() GF.HoverIn() end)
	card.Tip = tip

	after = CreateFrame("Frame", nil, body)
	after:SetHeight(28)
	after.Rule = W.Divider(after)
	after.Rule:SetPoint("TOPLEFT", after, "TOPLEFT", PAD, 0)
	after.Rule:SetPoint("TOPRIGHT", after, "TOPRIGHT", -PAD, 0)
	after.Text = T(after, "label", "textDim")
	after.Text:SetWordWrap(true)
	after.Text:SetMaxLines(2)
	after.Text:SetPoint("LEFT", after, "LEFT", PAD, 0)
	after.Count = T(after, "small", "textMuted")
	after.Count:SetJustifyH("RIGHT")
	after.Count:SetPoint("RIGHT", after, "RIGHT", -PAD, 0)

	along = CreateFrame("Frame", nil, body)
	along.Rule = W.Divider(along)
	along.Rule:SetPoint("TOPLEFT", along, "TOPLEFT", PAD, 0)
	along.Rule:SetPoint("TOPRIGHT", along, "TOPRIGHT", -PAD, 0)
	along.Label = T(along, "small", "textMuted")
	along.Label:SetPoint("LEFT", along, "TOPLEFT", PAD, -UP_TOGGLE / 2)
	along:Hide()
	GF.BuildHere()

	upnext = CreateFrame("Frame", nil, body)
	local toggle = CreateFrame("Button", nil, upnext)
	toggle:SetHeight(UP_TOGGLE)
	W.Hover(toggle, 0.7)
	toggle.Rule = W.Divider(toggle)
	toggle.Rule:SetPoint("TOPLEFT", toggle, "TOPLEFT", PAD, 0)
	toggle.Rule:SetPoint("TOPRIGHT", toggle, "TOPRIGHT", -PAD, 0)
	toggle.Label = T(toggle, "small", "textMuted")
	toggle.Label:SetPoint("LEFT", toggle, "LEFT", PAD, 0)
	toggle.Icon = toggle:CreateTexture(nil, "ARTWORK")
	toggle.Icon:SetSize(12, 12)
	toggle.Icon:SetPoint("RIGHT", toggle, "RIGHT", -PAD, 0)
	toggle.Icon:SetTexture(Theme.Media("chevron-down"))
	W.Color(toggle.Icon, "textMuted")
	toggle:SetScript("OnClick", function() ns.Set("ui.upcomingOpen", not upcomingOpen()) end)
	toggle:SetScript("OnEnter", function(self) W.Color(self.Label, "textDim"); GF.HoverIn() end)
	toggle:SetScript("OnLeave", function(self) W.Color(self.Label, "textMuted") end)
	upnext.Toggle = toggle
	upnext.List = W.Scroll(upnext)
	W.ScrollBarInset(upnext.List, 2)
	upnext.psCount = 0

	local xp = CreateFrame("Frame", nil, body)
	xp:SetHeight(28)
	xp:EnableMouse(true)
	xp.Rule = W.Divider(xp)
	xp.Rule:SetPoint("TOPLEFT", xp, "TOPLEFT", PAD, 0)
	xp.Rule:SetPoint("TOPRIGHT", xp, "TOPRIGHT", -PAD, 0)
	xp.Icon = W.Tex(xp, "ARTWORK", "icon-level", "textMuted")
	xp.Icon:SetSize(11, 11)
	xp.Icon:SetPoint("LEFT", xp, "LEFT", PAD, -1)
	xp.Text = T(xp, "small", "textDim")
	xp.Text:SetPoint("LEFT", xp.Icon, "RIGHT", 7, 0)
	xp.Text:SetPoint("RIGHT", xp, "RIGHT", -PAD, 0)
	xp.Text:SetJustifyH("LEFT")
	xp.Text:SetWordWrap(false)
	xp:SetScript("OnEnter", function(self)
		if self.psSummary or self.psLine then W.Tooltip(self, tooltipAnchor(), L["Experience"], { self.psLine, self.psSummary }) end
		GF.HoverIn()
	end)
	xp:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	xp:Hide()
	GF.xp = xp

	local party = CreateFrame("Button", nil, body)
	party:SetHeight(28)
	party.Rule = W.Divider(party)
	party.Rule:SetPoint("TOPLEFT", party, "TOPLEFT", PAD, 0)
	party.Rule:SetPoint("TOPRIGHT", party, "TOPRIGHT", -PAD, 0)
	party.Icon = W.Tex(party, "ARTWORK", "icon-talk", "textMuted")
	party.Icon:SetSize(11, 11)
	party.Icon:SetPoint("LEFT", party, "LEFT", PAD, -1)
	party.GoOn = W.Link(party, L["Go on without them"], function()
		if ns.Party and ns.Party.GoOn then ns.Party.GoOn() end
	end, { role = "small" })
	party.GoOn.psTip = L["The step stops waiting for the party and moves on as usual."]
	party.GoOn:SetPoint("RIGHT", party, "RIGHT", -PAD, -1)
	party.GoOn:Hide()
	party.Text = T(party, "small", "textDim")
	party.Text:SetPoint("LEFT", party.Icon, "RIGHT", 7, 0)
	party.Text:SetPoint("RIGHT", party, "RIGHT", -PAD, 0)
	party.Text:SetJustifyH("LEFT")
	party.Text:SetWordWrap(false)
	party:SetScript("OnClick", function()
		if UI.PartyPanel then UI.PartyPanel.Toggle() end
	end)
	party:SetScript("OnEnter", function(self)
		W.Tooltip(self, tooltipAnchor(), L["Party"], { L["Click to show or hide the party panel."] })
		GF.HoverIn()
	end)
	party:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	party:Hide()
	GF.party = party

	banner = CreateFrame("Frame", nil, body)
	banner.Fill = banner:CreateTexture(nil, "BACKGROUND")
	banner.Fill:SetTexture(Theme.Media("white"))
	banner.Fill:SetAllPoints(banner)
	W.Painter(banner.Fill, function(t) local r, g, b = Theme.Accent(); t:SetVertexColor(r, g, b, 0.1) end)
	banner.Rule = W.Divider(banner)
	banner.Rule:SetPoint("BOTTOMLEFT", banner, "BOTTOMLEFT", 0, 0)
	banner.Rule:SetPoint("BOTTOMRIGHT", banner, "BOTTOMRIGHT", 0, 0)
	banner.Icon = W.Tex(banner, "ARTWORK", "icon-level", "accent")
	banner.Icon:SetSize(13, 13)
	banner.Icon:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD, -10)
	banner.Text = T(banner, "label", "text")
	banner.Text:SetWordWrap(true)
	banner.Text:SetJustifyV("TOP")
	banner.Text:SetPoint("TOPLEFT", banner, "TOPLEFT", PAD + 21, -9)
	banner.Jump = CreateFrame("Button", nil, banner)
	banner.Jump:SetHeight(18)
	banner.Jump.Label = T(banner.Jump, "label", "accent")
	banner.Jump.Label:SetPoint("LEFT", banner.Jump, "LEFT", 0, 0)
	banner.Jump.Arrow = W.Tex(banner.Jump, "ARTWORK", "chevron-right", "accent")
	banner.Jump.Arrow:SetSize(11, 11)
	banner.Jump.Arrow:SetPoint("LEFT", banner.Jump.Label, "RIGHT", 3, 0)
	banner.Jump:SetScript("OnClick", function() GF.TakeBanner() end)
	banner.Jump:SetScript("OnEnter", function(self) W.Color(self.Label, "text"); GF.HoverIn() end)
	banner.Jump:SetScript("OnLeave", function(self) W.Color(self.Label, "accent") end)
	banner.Later = CreateFrame("Button", nil, banner)
	banner.Later:SetHeight(18)
	banner.Later.Label = T(banner.Later, "label", "textDim")
	banner.Later.Label:SetPoint("LEFT", banner.Later, "LEFT", 0, 0)
	banner.Later:SetScript("OnClick", function() GF.LaterBanner() end)
	banner.Later:SetScript("OnEnter", function(self) W.Color(self.Label, "text"); GF.HoverIn() end)
	banner.Later:SetScript("OnLeave", function(self) W.Color(self.Label, "textDim") end)
	banner.Close = W.IconButton(banner, "close", 24, L["Dismiss"], function() GF.DismissBanner() end, 12)
	banner.Close:SetPoint("TOPRIGHT", banner, "TOPRIGHT", -5, -3)
	banner:Hide()

	empty = CreateFrame("Frame", nil, body)
	empty.Glyph = empty:CreateTexture(nil, "ARTWORK")
	empty.Glyph:SetSize(36, 36)
	empty.Glyph.Glow = empty:CreateTexture(nil, "BACKGROUND")
	empty.Glyph.Glow:SetTexture(Theme.Media("glow"))
	empty.Glyph.Glow:SetSize(84, 84)
	empty.Glyph.Glow:SetPoint("CENTER", empty.Glyph, "CENTER", 0, 0)
	empty.Title = T(empty, "display", "text")
	empty.Title:SetJustifyH("CENTER")
	empty.Text = T(empty, "note", "textDim")
	empty.Text:SetJustifyH("CENTER")
	empty.Text:SetWordWrap(true)
	empty.Text:SetSpacing(3)
	local function act(b) if b.psAction then b.psAction() end end
	empty.Primary = W.Button(empty, "", act, { primary = true, width = 168 })
	empty.Secondary = W.Button(empty, "", act, { width = 168 })

	foot = CreateFrame("Frame", nil, F)
	foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(PROG_H)
	draggable(foot)
	GF.parts = { strip = strip, nav = nav, body = body, foot = foot }
	foot.Line = W.ProgressLine(foot, 3)
	foot.Line:SetPoint("LEFT", foot, "LEFT", PAD, 0)
	foot.Pct = T(foot, "number", "textDim")
	foot.Pct:SetJustifyH("RIGHT")
	foot.Pct:SetWidth(40)
	foot.Pct:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
	foot:SetScript("OnEnter", function(self)
		local xp = self.psXP
		local guideLine = self.psTotal and self.psTotal > 0 and string.format(L["Guide: %d of %d steps done"], self.psDone or 0, self.psTotal) or nil
		if xp then
			local lines = { string.format(L["Level %d: %s / %s XP (%d%%)"], xp.level, BreakUpLargeNumbers and BreakUpLargeNumbers(xp.cur) or xp.cur,
				BreakUpLargeNumbers and BreakUpLargeNumbers(xp.max) or xp.max, floor(xp.cur / xp.max * 100 + 0.5)) }
			lines[#lines + 1] = string.format(L["%s XP to level %d"], BreakUpLargeNumbers and BreakUpLargeNumbers(xp.max - xp.cur) or (xp.max - xp.cur), xp.level + 1)
			if xp.rest > 0 then lines[#lines + 1] = string.format(L["Rested: %s XP (%d%% of the level)"], BreakUpLargeNumbers and BreakUpLargeNumbers(xp.rest) or xp.rest, floor(xp.rest / xp.max * 100 + 0.5)) end
			if guideLine then lines[#lines + 1] = guideLine end
			W.Tooltip(self, tooltipAnchor(), L["Experience"], lines)
		elseif guideLine then
			W.Tooltip(self, tooltipAnchor(), L["Guide progress"], { string.format(L["%d of %d steps done"], self.psDone or 0, self.psTotal) })
		end
		GF.HoverIn()
	end)
	foot:SetScript("OnLeave", function(self) W.HideTooltip(self) end)

	grip = CreateFrame("Button", nil, F)
	grip:SetSize(22, 22)
	grip:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel(F:GetFrameLevel() + 10)
	grip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	grip.Icon = grip:CreateTexture(nil, "OVERLAY")
	grip.Icon:SetTexture(Theme.Media("resize"))
	grip.Icon:SetSize(15, 15)
	grip.Icon:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -2, 2)
	W.Color(grip.Icon, "textDim", 0.95)
	grip:SetScript("OnEnter", function(self)
		W.Color(self.Icon, "accent")
		GF.HoverIn()
		W.Tooltip(self, "ANCHOR_RIGHT", L["Resize"], { L["Drag to make the window wider or taller."], L["Right-click: fit the height to the step again."] })
	end)
	grip:SetScript("OnLeave", function(self)
		W.Color(self.Icon, "textDim", 0.95)
		W.HideTooltip(self)
	end)
	grip:SetScript("OnMouseDown", resizeStart)
	grip:SetScript("OnMouseUp", resizeStop)
	grip:SetScript("OnHide", resizeStop)
	GF.grip = grip
	chrome[#chrome + 1] = grip

	GF.parts = {
		strip = strip, nav = nav, body = body, card = card, person = person, tip = tip, after = after,
		along = along, upnext = upnext, empty = empty, band = band, banner = banner, foot = foot, line = foot.Line, here = GF.here,
		goals = goals,
	}
	GF.chrome = chrome

	F:SetScript("OnShow", function()
		GF.UpdateXP()
		GF.Render()
	end)
	F:HookScript("OnHide", function() GF.GameXPBar(false) end)
	F:HookScript("OnSizeChanged", function(_, _, h)
		h = floor((h or 0) + 0.5)
		if h == GF.sideTabsH or not GF.SideTabsOn() then return end
		GF.sideTabsH = h
		GF.RenderTabs()
	end)
	local sideWatch, sideClock = CreateFrame("Frame", nil, F), 0
	sideWatch:SetScript("OnUpdate", function(_, e)
		sideClock = sideClock + e
		if sideClock < 0.25 then return end
		sideClock = 0
		GF.SyncSide(true)
	end)
	-- the footer's XP follows the same events as the game's bar
	local xpEvents = CreateFrame("Frame")
	for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP",
		"PLAYER_UPDATE_RESTING", "ENABLE_XP_GAIN", "DISABLE_XP_GAIN", "PLAYER_REGEN_ENABLED" }) do
		pcall(xpEvents.RegisterEvent, xpEvents, ev)
	end
	xpEvents:SetScript("OnEvent", function()
		if F and F:IsShown() then GF.PaintProgress(true) else GF.GameXPBar(false) end
	end)
	if UI.NameTargets then
		UI.NameTargets.Bind(F, function()
			local entries = {}
			if state ~= "steps" or not view then return entries end
			if person:IsShown() and focusGroup and focusGroup.kind == "npc" then
				entries[#entries + 1] = { owner = person, region = person.Name,
					goal = { t = "talk", npc = focusGroup.npc, npcName = focusGroup.name } }
			end
			local E = Engine()
			local g = E and E.GetGuide and E.GetGuide()
			local raw = g and g.steps and g.steps[view.index]
			for _, row in ipairs(rows) do
				if row:IsShown() and row.psGoal and inSight(row) then
					entries[#entries + 1] = { owner = row, region = row, wholeRow = true, goal = row.psGoal, right = true,
						controls = { row.Check, row.Skip, row.Alt, row.psGearPick },
						raw = raw and raw.goals and raw.goals[row.psGoal.index] }
				end
			end
			return entries
		end)
	end
	Theme.OnChanged(function() if ns.IsLoggedIn() then GF.Render() end end)
end

---------------------------------------------------------------------------
-- Wiring
---------------------------------------------------------------------------

local function whenReady(fn)
	return function(...)
		if F and F:IsShown() and ns.IsLoggedIn() then fn(...) end
	end
end

ns.OnInit(function()
	build()
	applyAll()
end)

local function combatNow()
	local C = ns.Compat
	if C and C.InCombat then
		local ok, v = pcall(C.InCombat)
		if ok then return v and true or false end
	end
	return InCombatLockdown and InCombatLockdown() and true or false
end

ns.OnLogin(function()
	inCombat = combatNow()
	applyAll()
	GF.Render()
end)

ns.On("GUIDE_CHANGED", whenReady(GF.Render))
ns.On("STEP_CHANGED", whenReady(GF.Render))
ns.On("STEP_UPDATED", whenReady(GF.Update))
ns.On("PARTY_PROGRESS", whenReady(GF.Update))
ns.On("GUIDES_REGISTERED", whenReady(GF.Render))
ns.On("PACKS_CHANGED", whenReady(GF.Render))
ns.On("GUIDE_COMPLETED", whenReady(GF.Render))
ns.On("WAYPOINT_CHANGED", whenReady(GF.UpdateTargets))
ns.On("WHILE_HERE_CHANGED", whenReady(GF.HereChanged))
ns.On("WHILE_HERE_MOVED", whenReady(GF.HereMoved))
ns.RegisterEvent("DISPLAY_SIZE_CHANGED", whenReady(function() GF.Layout() end))
ns.RegisterEvent("UI_SCALE_CHANGED", whenReady(function() GF.Layout() end))

function GF.PaceText(stats)
	local Lv = ns.Levels
	local pace = Lv and Lv.Pace and Lv.Pace()
	if not pace then return nil end
	local Q = ns.QoL
	local rate = type(stats) == "table" and type(stats.rate) == "number" and stats.rate > 0 and stats.rate or nil
	local function grind(xp)
		if not (rate and type(xp) == "number" and xp > 0 and Q and Q.Duration) then return nil end
		return Q.Duration(xp / rate * 3600)
	end
	local level = pace.target % 1 == 0 and string.format("%d", pace.target) or string.format("%.1f", pace.target)
	local stepNo = UI.StepNo(pace.step)
	local h, text = pace.hard, nil
	if h then
		local name, at, you, time = h.title or L["Quest"], UI.StepNo(h.step), GF.LevelText(h.reach), grind(h.xp)
		if h.step == pace.live then
			text = time and string.format(L["Behind: %s (%d) at step %d, you're %s; grind ~%s first"], name, h.level, at, you, time)
				or string.format(L["Behind: %s (%d) at step %d, you're %s; reach %d first"], name, h.level, at, you, h.need)
		else
			text = time and string.format(L["Behind: %s (%d) at step %d, you'll be %s; grind ~%s first"], name, h.level, at, you, time)
				or string.format(L["Behind: %s (%d) at step %d, you'll be %s; reach %d first"], name, h.level, at, you, h.need)
		end
	elseif pace.bars == 0 then
		return string.format(L["On pace for level %s by step %d"], level, stepNo)
	else
		local bars = pace.bars
		local by = pace.short >= 1 and string.format(L["%s levels"], string.format("%.1f", pace.short))
			or (bars == 1 and L["1 bar"] or string.format(L["%d bars"], bars))
		local time = grind(pace.xp)
		if pace.kind == "goal" then
			return time and string.format(L["Behind by %s: step %d grinds to level %s (~%s)"], by, stepNo, level, time)
				or string.format(L["Behind by %s: step %d grinds to level %s"], by, stepNo, level)
		end
		text = time and string.format(L["Behind by %s for level %s by step %d: grind ~%s before then"], by, level, stepNo, time)
			or string.format(L["Behind by %s for level %s by step %d, and no grind step ahead"], by, level, stepNo)
	end
	return "|c" .. Theme.Hex("warning") .. text .. "|r"
end

function GF.UpdateXP(stats)
	if not GF.xp then return end
	local Q = ns.QoL
	if stats == nil and Q and Q.GetXPStats then
		local ok, s = pcall(Q.GetXPStats)
		stats = ok and s or nil
	end
	local parts = {}
	if type(stats) == "table" and not stats.maxed and Q then
		local short = Q.XP and Q.XP.Short
		if type(stats.rate) == "number" and stats.rate > 0 and short then
			parts[#parts + 1] = string.format(L["%s XP/h"], short(stats.rate))
		end
		if type(stats.timeToLevel) == "number" and Q.Duration then
			parts[#parts + 1] = string.format(L["%s to level"], Q.Duration(stats.timeToLevel))
		end
	end
	-- "On pace" is left out of the window (current-step body only).
	local had = GF.xp.psHas
	GF.xp.psHas = #parts > 0
	if GF.xp.psHas then
		local line = table.concat(parts, "  \194\183  ")
		GF.xp.Text:SetText(line)
		GF.xp.psLine = line
		local ok, summary = pcall(function() return Q.XP and Q.XP.Summary and Q.XP.Summary(stats) end)
		GF.xp.psSummary = ok and summary or nil
	end
	if had ~= GF.xp.psHas then GF.Layout() end
end

ns.On("QOL_XP_UPDATED", whenReady(function(stats) GF.UpdateXP(stats) end))
ns.OnLogin(function() GF.UpdateXP() end)
ns.On("STEP_CHANGED", whenReady(function() GF.UpdateXP() end))

function GF.UpdateParty()
	if not GF.party then return end
	local P = ns.Party
	local text, holding
	if P and P.StepLine then text, holding = P.StepLine() end
	local had = GF.party.psText ~= nil
	GF.party.psText, GF.party.psHolding = text, holding and true or false
	if text then GF.party.Text:SetText(text) end
	local goOn = GF.party.GoOn
	goOn:SetShown(holding and true or false)
	GF.party.Text:SetPoint("RIGHT", holding and goOn or GF.party, holding and "LEFT" or "RIGHT", holding and -8 or -PAD, 0)
	if had ~= (text ~= nil) then GF.Layout() end
end
for _, msg in ipairs({ "PARTY_PROGRESS", "STEP_CHANGED", "STEP_UPDATED", "GUIDE_CHANGED" }) do
	ns.On(msg, whenReady(function() GF.UpdateParty() end))
end

ns.On("TABS_CHANGED", whenReady(function()
	local has = tabsOf(Engine()) ~= nil
	if has ~= strip.psHasTabs then
		strip.psHasTabs = has
		GF.Layout()
	elseif stripShown() then
		GF.RenderTabs()
	end
end))

ns.On("STEP_SKIPPED", function(_, to, skips)
	if not F or type(skips) ~= "table" or #skips == 0 then return end
	local E = Engine()
	local g = E and E.GetGuide and E.GetGuide()
	if not g then return end
	local n = { guideId = g.id, to = to, skips = skips }
	notices.skipped = n
	if not F:IsShown() then
		for _, k in ipairs(skips) do
			ns.Print(string.format(L["Skipped %s"], k.title or "") .. (k.text and (": " .. k.text) or ""))
		end
	end
	ns.After(SKIPPED_SECONDS, function()
		if notices.skipped ~= n then return end
		notices.skipped = nil
		if F:IsShown() and ns.IsLoggedIn() then GF.Layout() end
	end)
end)

local CATCH_GUIDE = 0.35
GF.catchUpState = { entered = false }

local function catchUpDone()
	GF.catchingUp, GF.catchUpIndex = nil, nil
	ns.Fire("CATCH_UP", false)
	GF.Render()
end

function GF.PlayCatchUp(guideId, step, chain)
	local cs = GF.catchUpState
	if not cs.entered then
		cs.queued = { guideId, step, chain }
		return
	end
	local passed = chain and #chain or 0
	if not (F and F:IsShown() and ns.IsLoggedIn()) or Anim.Reduced() then return end
	if not step or (step <= 2 and passed == 0) then return end
	local Count = nav.Steps.Count
	ns.Fire("CATCH_UP", true)
	local function roll()
		GF.catchingUp = "steps"
		local shown
		Count.psOnValue = function(_, v)
			local i = max(1, min(step - 1, floor(v)))
			if i ~= shown and not UI.StepHidden(i) then
				shown = i
				GF.catchUpIndex = i
				GF.Render()
			end
		end
		local dur = min(2.5, 0.5 + 0.06 * (step - 1))
		Anim.To(Count, "value", 1, step - 0.001, dur, "in", catchUpDone)
	end
	if passed == 0 then return roll() end
	GF.catchingUp = "guides"
	local titles = {}
	for i, id in ipairs(chain) do
		local g = ns.Guides.Get(id)
		titles[i] = { g and (g.title or g.id) or id, g and #g.steps or 0 }
	end
	Count.psOnValue = function(o, v)
		local t = titles[min(passed, floor(v) + 1)]
		nav.Title:SetText(t[1])
		o:SetText(string.format("%d / %d", t[2], t[2]))
	end
	Anim.To(Count, "value", 0, passed - 0.001, min(1.2, CATCH_GUIDE * passed), "linear", function()
		if step > 1 then return roll() end
		catchUpDone()
	end)
end

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	local cs = GF.catchUpState
	if cs.entered then return end
	cs.entered = true
	local q = cs.queued
	cs.queued = nil
	if q and F then GF.PlayCatchUp(q[1], q[2], q[3]) end
end)

ns.On("GUIDE_PLACED", function(guideId, step, chain)
	if F then GF.PlayCatchUp(guideId, step, chain) end
end)

ns.On("GUIDE_OUTLEVELED", function(guideId, suggestedId)
	if not F then return end
	local G = ns.Guides
	local target = suggestedId and G and G.Get and G.Get(suggestedId)
	if not target then return end
	notices.outlevel = { guideId = guideId, to = suggestedId, title = target.title or suggestedId }
	if ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("GUIDE_CONTINUED", function(fromId, toId)
	local G = ns.Guides
	local from, to = G and G.Get and G.Get(fromId), G and G.Get and G.Get(toId)
	if not (from and to) then return end
	local n = { to = toId, fromTitle = from.title or fromId, toTitle = to.title or toId }
	if not (F and F:IsShown()) then
		ns.Print(string.format(L["%s complete \226\128\148 continuing with %s"], n.fromTitle, n.toTitle))
	end
	if not F then return end
	notices.continued = n
	if ns.IsLoggedIn() then GF.Layout() end
	ns.After(SKIPPED_SECONDS, function()
		if notices.continued ~= n then return end
		notices.continued = nil
		if F:IsShown() and ns.IsLoggedIn() then GF.Layout() end
	end)
end)

ns.On("TRAIN_DUE", function(level, trainer)
	if not F then return end
	notices.train = { level = level, trainer = type(trainer) == "table" and trainer or nil }
	if ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("RIDING_DUE", function(notice)
	if not F then return end
	notices.riding = notice
	if ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("CLASS_QUEST_READY", function(notice)
	if not F then return end
	notices.classQuest = notice
	if ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("RIDING_MONEY", function()
	if F and notices.riding and ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("CLASS_TRAINED", function()
	if not F or not notices.train then return end
	notices.train = nil
	if ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("NEARBY_TRIP", function()
	if F and ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("BAG_SPACE", function()
	if F and ns.IsLoggedIn() then GF.Layout() end
end)
ns.On("WEAR_OFFER", function()
	if F and ns.IsLoggedIn() then GF.Layout() end
end)

ns.On("SETTING_CHANGED", function(path)
	if not F then return end
	local fn = APPLY[path]
	if fn then
		fn()
	elseif path == "" or path == "ui" then
		applyAll()
	end
end)

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
	inCombat = true
	W.HideMenu()
	GF.ApplyVisibility()
	GF.ApplyAlpha(true)
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	inCombat = false
	GF.ApplyVisibility()
	GF.ApplyAlpha(true)
	if GF.layoutPending then GF.Layout() end
end)

local INSTANCE_KINDS = { party = true, raid = true, pvp = true, arena = true }
local function instanceNow()
	local C = ns.Compat
	if not (C and C.IsInInstance) then return false end
	local ok, inside, kind = pcall(C.IsInInstance)
	return (ok and inside and INSTANCE_KINDS[kind]) and true or false
end

local function sayHiddenOnce()
	local db = ns.DB()
	if db.instanceHideTold then return end
	db.instanceHideTold = true
	ns.Print(L["The guide window hides in dungeons and battlegrounds. Type /nolvus to show it here, or change it in Options > Guide > Window."])
end

local function checkInstance()
	local now = instanceNow()
	local entered = now and not inInstance
	if now ~= inInstance then
		openInside = false
		shownOnEntry = ns.Get("ui.shown") and true or false
	end
	inInstance = now
	GF.ApplyVisibility()
	if entered and hiddenInside() and ns.Get("ui.shown") then sayHiddenOnce() end
end
ns.RegisterEvent("PLAYER_ENTERING_WORLD", checkInstance)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", checkInstance)
]====], "NolvusGuideFrame"))(...)
