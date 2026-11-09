-- Events: the game's holidays and world events (Darkmoon Faire, Lunar
-- Festival, Hallow's End, Winter Veil...), a section of the hub on the rail
-- under Professions. Each event lists its quests from the quest database
-- (Nolvus_QuestDB, a quest's `holiday`): done, open to you, or for a higher
-- level; the ones the game's calendar has on today come first, marked.
--
-- "Open the guide" builds the event's guide (Lookup planner kind "event"):
-- one step per quest that is open to you, after the quests it needs
-- (Lookup.QuestChain), nearest first from where you stand; its giver, its
-- objectives and its turn-in placed from the Codex (Lookup.QuestStep), as
-- Lookup's own guides are, so the arrow and the map pins lead to each. A
-- tab of it comes back after /reload (Lookup rebuilds planner guides).

local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs, pairs, pcall, tonumber, huge = string.format, math.floor, math.max, math.min, ipairs, pairs, pcall, tonumber, math.huge

local EV = {}
UI.Events = EV

local KEY = "Events"
local KIND = "event"
local ROW_H = 28

-- The quest database's holiday numbers, by the event their quests belong to.
local EVENTS = {
	{ key = "darkmoon", name = L["Darkmoon Faire"], holidays = { 4, 5 }, match = "darkmoon" },
	{ key = "lunar", name = L["Lunar Festival"], holidays = { 7 }, match = "lunar festival" },
	{ key = "love", name = L["Love is in the Air"], holidays = { 8 }, match = "love is in the air" },
	{ key = "children", name = L["Children's Week"], holidays = { 10 }, match = "children's week" },
	{ key = "midsummer", name = L["Midsummer Fire Festival"], holidays = { 1 }, match = "midsummer" },
	{ key = "harvest", name = L["Harvest Festival"], holidays = { 11 }, match = "harvest festival" },
	{ key = "hallows", name = L["Hallow's End"], holidays = { 12 }, match = "hallow" },
	{ key = "winterveil", name = L["Feast of Winter Veil"], holidays = { 2, 21, 110 }, match = "winter veil" },
	{ key = "newyear", name = L["New Year"], holidays = { 34 }, match = "new year" },
	{ key = "fishing", name = L["Stranglethorn Fishing Extravaganza"], holidays = { 14, 15, 40 }, match = "fishing" },
	{ key = "scourge", name = L["Scourge Invasion"], holidays = { 17, 99 }, match = "scourge" },
	{ key = "aq", name = L["Ahn'Qiraj War Effort"], holidays = { 22, 52, 62, 63, 64, 85, 86 }, match = "qiraj" },
}
local OTHER = { key = "other", name = L["Other events"], holidays = {} }
local EVENT_OF, BY_KEY = {}, { other = OTHER }
for _, ev in ipairs(EVENTS) do
	BY_KEY[ev.key] = ev
	for _, h in ipairs(ev.holidays) do EVENT_OF[h] = ev end
end

-- Where the Darkmoon Faire's tents stand, for the calendar's "(Elwynn
-- Forest)" or "(Mulgore)": its quest givers stand in both places.
local FAIRE = { elwynn = { map = 1429, x = 41, y = 69 }, mulgore = { map = 1412, x = 37, y = 38 } }

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------

local function questDB()
	local Q = ns.QuestDB
	if not Q then return nil end
	if not Q.IsLoaded() and not (InCombatLockdown and InCombatLockdown()) then
		local D = ns.Data
		if D and D.Pack then pcall(D.Pack, Q.ADDON) end
	end
	return Q.IsLoaded() and Q or nil
end

local function codex()
	local C = ns.Codex
	if not C then return nil end
	if C.IsLoaded() then return C end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, loaded = pcall(C.Load)
	return ok and loaded and C or nil
end

local byEvent -- event key -> { quest id, ... }, read once
local function scan()
	if byEvent then return byEvent end
	local Q = questDB()
	if not Q then return nil end
	local H = Q.F.HOLIDAY
	local out = {}
	for _, id in ipairs(Q.QuestIds()) do
		local r = Q.QuestRecord(id)
		local h = r and tonumber(r[H])
		if h then
			local ev = EVENT_OF[h] or OTHER
			local list = out[ev.key]
			if not list then
				list = {}
				out[ev.key] = list
			end
			list[#list + 1] = id
		end
	end
	byEvent = out
	return out
end

-- The events on today, from the game's calendar: { [event key] = its title }.
local calendarAsked = false
local function onToday()
	local out = {}
	if not (C_Calendar and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent and C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime) then return out end
	if not calendarAsked and C_Calendar.OpenCalendar then
		calendarAsked = true
		pcall(C_Calendar.OpenCalendar)
	end
	local ok, t = pcall(C_DateAndTime.GetCurrentCalendarTime)
	if not (ok and t and t.monthDay) then return out end
	local okN, n = pcall(C_Calendar.GetNumDayEvents, 0, t.monthDay)
	for i = 1, (okN and tonumber(n) or 0) do
		local okE, e = pcall(C_Calendar.GetDayEvent, 0, t.monthDay, i)
		local title = okE and e and e.title
		if type(title) == "string" then
			local low = title:lower()
			for _, ev in ipairs(EVENTS) do
				if low:find(ev.match, 1, true) then out[ev.key] = title end
			end
		end
	end
	return out
end

-- An event's quests for this character: { { id, title, level, rec, state } }
-- (state "open" | "done" | "level" | "log"), the ones not for them left out,
-- and the counts { open, done, level }.
local function questsOf(key, p)
	local lists = scan()
	local C, Lk, Q = codex(), ns.Lookup, ns.QuestDB
	local out, counts = {}, { open = 0, done = 0, level = 0 }
	if not (lists and Lk and Lk.QuestBlock) then return out, counts end
	for _, id in ipairs(lists[key] or {}) do
		local rec = C and C.Quest(id)
		local why
		if rec then why = Lk.QuestBlock(rec, p) end
		if not (why == "faction" or why == "race" or why == "class") then
			local state = (why == "done" and "done") or (why == "level" and "level") or "open"
			if state == "open" and ns.Compat.IsOnQuest(id) then state = "log" end
			counts[state == "log" and "open" or state] = counts[state == "log" and "open" or state] + 1
			out[#out + 1] = {
				id = id, rec = rec, state = state,
				title = (rec and rec.title) or (Q and Q.GetQuestTitle(id)) or (L["Quest"] .. " " .. id),
				level = rec and (rec.level or rec.minLevel), minLevel = rec and rec.minLevel,
			}
		end
	end
	local RANK = { log = 1, open = 2, level = 3, done = 4 }
	table.sort(out, function(a, b)
		if RANK[a.state] ~= RANK[b.state] then return RANK[a.state] < RANK[b.state] end
		if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
		return a.title < b.title
	end)
	return out, counts
end

---------------------------------------------------------------------------
-- The guide
---------------------------------------------------------------------------

local function world(pt)
	if not (pt and pt.map and pt.x and pt.y) then return nil end
	local ok, c, wx, wy = pcall(ns.Compat.MapToWorld, pt.map, pt.x, pt.y, pt.f)
	if ok and c then return c, wx, wy end
	return nil
end

-- Yards between two points; far apart when on two continents, unknown last.
local function distance(a, b)
	local ca, ax, ay = world(a)
	local cb, bx, by = world(b)
	if not (ca and cb) then return 1e12 end
	if ca ~= cb then return 1e9 end
	return ((ax - bx) ^ 2 + (ay - by) ^ 2) ^ 0.5
end

local function lastPoint(step)
	for i = #(step.goals or {}), 1, -1 do
		local g = step.goals[i]
		if g.map and g.x then return { map = g.map, x = g.x, y = g.y, f = g.f } end
	end
	return nil
end

function EV.BuildGuide(key)
	local ev = BY_KEY[key]
	if not ev then return nil, "unknown" end
	if not scan() then return nil, "nodata" end
	local C, Lk = codex(), ns.Lookup
	if not (C and Lk and Lk.QuestStep and Lk.QuestEnd and Lk.QuestChain) then return nil, "missing" end
	local p = Lk.PlayerInfo()
	local open = {}
	for _, q in ipairs(questsOf(key, p)) do
		if q.rec and (q.state == "open" or q.state == "log") then open[#open + 1] = q.rec end
	end
	if #open == 0 then return nil, "none" end
	-- Start where you stand, or where the calendar puts the faire.
	local from = ns.PlayerPoint()
	if key == "darkmoon" then
		local title = (onToday().darkmoon or ""):lower()
		from = (title:find("elwynn", 1, true) and FAIRE.elwynn) or (title:find("mulgore", 1, true) and FAIRE.mulgore) or from
	end
	-- Nearest first: each next quest the one whose giver is closest to the last.
	local giver, left = {}, {}
	for i, rec in ipairs(open) do
		local e = Lk.QuestEnd(rec.start, from)
		giver[rec] = e and e.spawn or nil
		left[i] = rec
	end
	local ordered, here = {}, from
	while #left > 0 do
		local best, bestD = 1, huge
		for i, rec in ipairs(left) do
			local d = distance(here, giver[rec])
			if d < bestD then best, bestD = i, d end
		end
		local rec = table.remove(left, best)
		ordered[#ordered + 1] = rec
		here = giver[rec] or here
	end
	-- Each quest after the ones it needs, once.
	local seen, steps, at = {}, {}, from
	for _, rec in ipairs(ordered) do
		for _, q in ipairs(Lk.QuestChain(rec.id, p) or { rec }) do
			if not seen[q.id] then
				seen[q.id] = true
				local step = Lk.QuestStep(q, at)
				if step and step.goals and #step.goals > 0 then
					steps[#steps + 1] = step
					at = lastPoint(step) or at
				end
			end
		end
	end
	if #steps == 0 then return nil, "none" end
	return { title = format(L["Event: %s"], ev.name), category = "Events", steps = steps }
end

if ns.Lookup and ns.Lookup.RegisterPlanner then
	ns.Lookup.RegisterPlanner(KIND, function(key) return EV.BuildGuide(key) end)
end

local REASONS = {
	none = L["None of this event's quests is open to you right now."],
	nodata = L["The quest database is not loaded: enable Nolvus_QuestDB in the AddOns list, then restart the game."],
	missing = L["The Codex is not loaded: enable Nolvus_Codex in the AddOns list, then restart the game."],
	tabs = L["Every guide tab is in use: close one, then try again."],
	login = L["Try again in a moment."],
}

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local hub, root, scroll, content
local parts, rows = {}, {}
local selected, message
local today, summary = {}, {}

local function mainWidth()
	local w = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 0
	if w <= 0 then w = 878 end
	return w - SH.pad * 2
end

local function rerender()
	local P = UI.Picker
	if P and P.Render then P.Render() end
end

-- The events in the order shown: on today first, then the calendar's year.
local function ordered()
	local out = {}
	for _, ev in ipairs(EVENTS) do if today[ev.key] then out[#out + 1] = ev end end
	for _, ev in ipairs(EVENTS) do if not today[ev.key] then out[#out + 1] = ev end end
	local lists = byEvent
	if lists and lists.other and #lists.other > 0 then out[#out + 1] = OTHER end
	return out
end

function EV.Open(key)
	local Lk = ns.Lookup
	if not (Lk and Lk.Guide) then return end
	local gid, reason = Lk.Guide(KIND, key)
	if gid then
		message = nil
		ns.Fire("SHOW_FRAME")
	else
		message = REASONS[reason] or tostring(reason)
	end
	rerender()
end

local function newRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(ROW_H)
	row.Rule = W.Divider(row, false, 0.4)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Icon = W.Tex(row, "ARTWORK", "icon-accept")
	row.Icon:SetSize(14, 14)
	row.Icon:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.State = W.Text(row, "small", "textDim")
	row.State:SetJustifyH("RIGHT")
	row.State:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row.Title = W.Text(row, "body", "text")
	row.Title:SetPoint("LEFT", row.Icon, "RIGHT", 10, 0)
	row.Title:SetPoint("RIGHT", row.State, "LEFT", -10, 0)
	return row
end

function EV.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	scroll = W.Scroll(root)
	scroll:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -4)
	scroll:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 8)
	content = scroll.Child
	parts.Open = W.Button(content, L["Open the guide"], function() if selected then EV.Open(selected) end end, { primary = true, height = 28 })
	parts.Note = W.Text(content, "note", "textDim")
	parts.Note:SetWordWrap(true)
	parts.Note:SetJustifyV("TOP")
	parts.Message = W.Text(content, "note", "warning")
	parts.Message:SetWordWrap(true)
	parts.Message:SetJustifyV("TOP")
	parts.ListH = W.SectionHeader(content)
	parts.None = W.Text(content, "note", "textMuted")
	parts.None:SetWordWrap(true)
	return root
end

local function place(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
end

local STATE_TEXT = { log = L["In your quest log"], open = L["Open to you"], done = L["Done"] }
local STATE_ICON = { log = "icon-complete", open = "icon-accept", done = "check", level = "lock" }
local STATE_COLOR = { log = "accent", open = "text", done = "textMuted", level = "textMuted" }

function EV.Render()
	if not root then return end
	local width = mainWidth()
	local x, y = SH.pad, 8
	content:SetWidth(width + SH.pad * 2)
	local ev = selected and BY_KEY[selected]
	if not scan() then
		W.ShellTitle(hub, L["Events"], L["The game's holidays and world events, with their quests."])
		parts.Open:Hide()
		parts.ListH:Hide()
		parts.Message:Hide()
		for _, r in ipairs(rows) do r:Hide() end
		parts.Note:SetWidth(width)
		parts.Note:SetText(REASONS.nodata)
		place(parts.Note, x, y)
		parts.Note:Show()
		parts.None:Hide()
		W.SetScrollContent(scroll, y + parts.Note:GetStringHeight() + 24)
		return
	end
	if not ev then return end
	local p = ns.Lookup and ns.Lookup.PlayerInfo and ns.Lookup.PlayerInfo() or {}
	local list, counts = questsOf(ev.key, p)
	local sub = {}
	sub[#sub + 1] = today[ev.key] and L["On today"] or L["Not on today"]
	sub[#sub + 1] = format(L["%d open to you"], counts.open)
	if counts.done > 0 then sub[#sub + 1] = format(L["%d done"], counts.done) end
	if counts.level > 0 then sub[#sub + 1] = format(L["%d for a higher level"], counts.level) end
	W.ShellTitle(hub, ev.name, table.concat(sub, "  \194\183  "))

	parts.Open:SetShown(counts.open > 0)
	if counts.open > 0 then
		place(parts.Open, x, y)
		y = y + 28 + 12
	end
	parts.Note:SetWidth(width)
	parts.Note:SetText(counts.open > 0
		and L["The guide takes you to each open quest, nearest first, with the quests it needs before it: the giver, what to do and where, then the turn-in. The arrow and the map pins show the way."]
		or L["Nothing to do here for you right now. Quests show up here as they open to you."])
	place(parts.Note, x, y)
	parts.Note:Show()
	y = y + parts.Note:GetStringHeight() + 10
	parts.Message:SetShown(message ~= nil)
	if message then
		parts.Message:SetWidth(width)
		parts.Message:SetText(message)
		place(parts.Message, x, y)
		y = y + parts.Message:GetStringHeight() + 10
	end
	y = y + 6

	W.SetSection(parts.ListH, L["Quests"], #list)
	parts.ListH:SetWidth(width)
	place(parts.ListH, x, y)
	parts.ListH:Show()
	y = y + 44
	parts.None:SetShown(#list == 0)
	if #list == 0 then
		parts.None:SetWidth(width)
		parts.None:SetText(L["This event has no quests for your side."])
		place(parts.None, x, y)
		y = y + parts.None:GetStringHeight() + 12
	end
	for i, q in ipairs(list) do
		local row = rows[i] or newRow(content)
		rows[i] = row
		row:SetWidth(width)
		row.Icon:SetTexture(Theme.Media(STATE_ICON[q.state] or "icon-accept"))
		row.Title:SetText(q.level and format("[%d] %s", q.level, q.title) or q.title)
		W.Color(row.Title, STATE_COLOR[q.state] or "text")
		row.State:SetText(q.state == "level" and format(L["Level %d"], q.minLevel or q.level or 0) or STATE_TEXT[q.state] or "")
		place(row, x, y)
		row:Show()
		y = y + ROW_H
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	W.SetScrollContent(scroll, y + 24)
end

-- The sidebar: the events, on today first, each with what is open to you.
function EV.Nav()
	if not scan() then return {}, nil end
	today = onToday()
	local p = ns.Lookup and ns.Lookup.PlayerInfo and ns.Lookup.PlayerInfo() or {}
	local items = {}
	for _, ev in ipairs(ordered()) do
		local _, counts = questsOf(ev.key, p)
		summary[ev.key] = counts
		local label = ev.name
		if today[ev.key] then label = label .. "  \194\183  " .. L["On today"] end
		items[#items + 1] = { key = ev.key, label = label, icon = today[ev.key] and "star" or "flag", count = counts.open }
	end
	if not (selected and BY_KEY[selected]) then selected = items[1] and items[1].key end
	return items, selected
end

function EV.OnNav(key)
	selected, message = key, nil
	if scroll then W.ScrollTo(scroll, 0) end
	rerender()
end

function EV.Show(key)
	if key then selected = key end
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

local function visible() return root and root:IsVisible() end
for _, e in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "CALENDAR_UPDATE_EVENT_LIST" }) do
	ns.RegisterEvent(e, function() if visible() then rerender() end end)
end
ns.On("SHOW_EVENTS", EV.Show)
ns.RegisterCommand("events", function() ns.Fire("SHOW_EVENTS") end, L["Open Events: the holidays and world events and their quests"])

if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Events"], icon = "flag", order = 60,
		build = EV.Build, render = EV.Render, nav = EV.Nav, onNav = EV.OnNav,
	})
end
