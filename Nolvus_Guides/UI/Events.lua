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

local byEvent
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
	local from = ns.PlayerPoint()
	if key == "darkmoon" then
		local title = (onToday().darkmoon or ""):lower()
		from = (title:find("elwynn", 1, true) and FAIRE.elwynn) or (title:find("mulgore", 1, true) and FAIRE.mulgore) or from
	end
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

local hub, root, scroll, content, switcher, monthBar, createBtn
local parts, rows, cards, dayCells, weekHeads = {}, {}, {}, {}, {}
local selected, message, selectedDay, viewMonth, viewYear
local today, summary = {}, {}

local VIEWS = {
	{ key = "list", label = L["List"] },
	{ key = "stacked", label = L["Stacked"] },
	{ key = "compact", label = L["Compact"] },
	{ key = "details", label = L["Details"] },
	{ key = "calendar", label = L["Calendar"] },
}
local VIEW_OF = {}
for _, v in ipairs(VIEWS) do VIEW_OF[v.key] = v end

local function viewKey()
	local v = ns.Get("ui.eventsView")
	return VIEW_OF[v] and v or "calendar"
end

local function mainWidth()
	local w = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 0
	if w <= 0 then w = 878 end
	return w - SH.pad * 2
end

local function rerender()
	local P = UI.Picker
	if P and P.Render then P.Render() end
end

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

local function askCalendar()
	if not (C_Calendar and C_Calendar.GetNumDayEvents) then return false end
	if not calendarAsked and C_Calendar.OpenCalendar then
		calendarAsked = true
		pcall(C_Calendar.OpenCalendar)
	end
	return true
end

local function nowCal()
	if not (C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime) then return nil end
	local ok, t = pcall(C_DateAndTime.GetCurrentCalendarTime)
	return ok and t or nil
end

local function ensureMonth()
	if not askCalendar() then return nil end
	local now = nowCal()
	if not viewMonth then
		viewMonth = now and now.month or 1
		viewYear = now and now.year or 2000
	end
	if C_Calendar.GetMonthInfo then
		local ok, info = pcall(C_Calendar.GetMonthInfo, 0)
		if not (ok and info and info.month == viewMonth and info.year == viewYear) then
			if C_Calendar.SetAbsMonth then pcall(C_Calendar.SetAbsMonth, viewMonth, viewYear) end
			ok, info = pcall(C_Calendar.GetMonthInfo, 0)
		end
		return ok and info or nil
	end
	return nil
end

local function monthTitle(info)
	local names = CALENDAR_FULLDATE_MONTH_NAMES
	local name = names and info and names[info.month] or (info and tostring(info.month)) or ""
	if info and info.year then return name .. " " .. tostring(info.year) end
	return name
end

local function formatWhen(t)
	if not (t and t.monthDay) then return "" end
	local names = CALENDAR_FULLDATE_MONTH_NAMES
	local name = names and names[t.month] or tostring(t.month or "")
	local day = name .. " " .. tostring(t.monthDay)
	if type(t.hour) == "number" and type(t.minute) == "number" and (t.hour > 0 or t.minute > 0) then
		return format("%s  %d:%02d", day, t.hour, t.minute)
	end
	return day
end

local function eventRange(e)
	local a, b = formatWhen(e.startTime), formatWhen(e.endTime)
	if a ~= "" and b ~= "" and a ~= b then return a .. " – " .. b end
	return a ~= "" and a or b
end

local function dayEvents(offset, day)
	local out = {}
	if not (C_Calendar and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent) then return out end
	local okN, n = pcall(C_Calendar.GetNumDayEvents, offset, day)
	for i = 1, (okN and tonumber(n) or 0) do
		local okE, e = pcall(C_Calendar.GetDayEvent, offset, day, i)
		if okE and e and type(e.title) == "string" and e.title ~= "" then
			e._index, e._day, e._offset = i, day, offset
			out[#out + 1] = e
		end
	end
	return out
end

local function holidayInfo(e)
	if not (e and e._index and C_Calendar and C_Calendar.GetHolidayInfo) then return nil end
	local ok, info = pcall(C_Calendar.GetHolidayInfo, e._offset or 0, e._day, e._index)
	return ok and info or nil
end

local function uniqueMonthEvents(info)
	local seen, list, byDay = {}, {}, {}
	if not info then return list, byDay end
	for day = 1, info.numDays or 0 do
		local evs = dayEvents(0, day)
		byDay[day] = evs
		for _, e in ipairs(evs) do
			local seq = e.sequenceType
			local first = (not seq or seq == "" or seq == "START" or seq == "ONGOING")
			if first and not seen[e.title] then
				seen[e.title] = true
				list[#list + 1] = e
			end
		end
	end
	return list, byDay
end

local function matchEvent(title)
	if type(title) ~= "string" then return nil end
	local low = title:lower()
	for _, ev in ipairs(EVENTS) do
		if low:find(ev.match, 1, true) then return ev end
	end
	return nil
end

local function shiftMonth(delta)
	if not viewMonth then ensureMonth() end
	viewMonth = (viewMonth or 1) + delta
	while viewMonth > 12 do viewMonth, viewYear = viewMonth - 12, (viewYear or 2000) + 1 end
	while viewMonth < 1 do viewMonth, viewYear = viewMonth + 12, (viewYear or 2000) - 1 end
	selectedDay = nil
	rerender()
end

local function setView(key)
	if VIEW_OF[key] then ns.Set("ui.eventsView", key) end
	rerender()
end

function EV.SetView(key) setView(key) end

local function paintSwitcher(width)
	local active = viewKey()
	local x, gap = 0, 4
	for i, v in ipairs(VIEWS) do
		local b = switcher.buttons[i]
		b.Label:SetText(v.label)
		local on = v.key == active
		W.Color(b.Label, on and "text" or "textDim")
		if b.psFill then
			-- highlight the selected segment
		end
		b:SetWidth(max(56, floor(b.Label:GetStringWidth() + 22 + 0.5)))
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", switcher, "TOPLEFT", x, 0)
		b:SetHeight(26)
		if on then
			W.Painter(b.Selected, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
			b.Selected:Show()
		else
			b.Selected:Hide()
		end
		x = x + b:GetWidth() + gap
	end
	switcher:SetSize(width, 26)
	return 26
end

local function newCard(parent)
	local c = CreateFrame("Button", nil, parent)
	W.Fill(c, "panel")
	W.Hover(c)
	c.Icon = c:CreateTexture(nil, "ARTWORK")
	c.Icon:SetSize(56, 56)
	c.Icon:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -8)
	c.Title = W.Text(c, "body", "text")
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", 76, -12)
	c.When = W.Text(c, "small", "textDim")
	c.When:SetPoint("TOPLEFT", c.Title, "BOTTOMLEFT", 0, -2)
	c.Type = W.Text(c, "small", "textMuted")
	c.Type:SetPoint("TOPLEFT", c.When, "BOTTOMLEFT", 0, -2)
	c.psKind = "card"
	c:SetScript("OnClick", function(self)
		if self.psGuide then
			selected = self.psGuide
			setView("details")
		end
	end)
	return c
end

local function newEventRow(parent, h)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(h or 32)
	row.Rule = W.Divider(row, false, 0.4)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Icon = row:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(16, 16)
	row.Icon:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.When = W.Text(row, "small", "textMuted")
	row.When:SetJustifyH("RIGHT")
	row.When:SetPoint("RIGHT", row, "RIGHT", -8, 0)
	row.Title = W.Text(row, "body", "text")
	row.Title:SetPoint("LEFT", row.Icon, "RIGHT", 8, 0)
	row.Title:SetPoint("RIGHT", row.When, "LEFT", -8, 0)
	row.psKind = "row"
	row:SetScript("OnClick", function(self)
		if self.psGuide then
			selected = self.psGuide
			setView("details")
		end
	end)
	return row
end

local function newDayCell(parent)
	local c = CreateFrame("Button", nil, parent)
	W.Fill(c, "panel")
	W.Hover(c)
	c.Num = W.Text(c, "small", "text")
	c.Num:SetPoint("TOPLEFT", c, "TOPLEFT", 6, -4)
	c.Line = W.Text(c, "small", "textDim")
	c.Line:SetPoint("TOPLEFT", c, "TOPLEFT", 6, -18)
	c.Line:SetJustifyV("TOP")
	c.Line:SetWordWrap(true)
	c.Today = c:CreateTexture(nil, "BACKGROUND", nil, 1)
	c.Today:SetTexture(Theme.Media("white"))
	c.Today:SetAllPoints(c)
	W.Painter(c.Today, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	c.Today:Hide()
	c:SetScript("OnClick", function(self)
		if not self.psDay then return end
		selectedDay = self.psDay
		local evs = self.psEvents
		if evs and evs[1] then
			local ev = matchEvent(evs[1].title)
			if ev then selected = ev.key end
		end
		rerender()
	end)
	return c
end

local calendarHooked = false

local function refreshFromCalendar()
	if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
	if root and root:IsVisible() then rerender() end
end

local function hookCalendarFrame()
	local frame = _G.CalendarFrame
	if calendarHooked or not frame or not frame.HookScript then return end
	calendarHooked = true
	frame:HookScript("OnHide", refreshFromCalendar)
	frame:HookScript("OnShow", function()
		if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
	end)
end

-- Opens the game's own calendar so a player can create an event there. Our page
-- rereads C_Calendar when that window closes or the calendar list changes.
-- Forever's Blizzard_Calendar_Bootstrap.lua (Interface 16001) defines ToggleCalendar:
-- it loads Blizzard_Calendar, then Calendar_Toggle shows or hides CalendarFrame.
-- Events created there appear on our page via CALENDAR_UPDATE_EVENT_LIST and the hooks below.
local function openBlizzardCalendar()
	if type(ToggleCalendar) == "function" then
		pcall(ToggleCalendar)
	else
		local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
		if type(load) == "function" then pcall(load, "Blizzard_Calendar") end
		if type(Calendar_Toggle) == "function" then pcall(Calendar_Toggle) end
	end
	hookCalendarFrame()
	if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
	local frame = _G.CalendarFrame
	if frame and frame.Raise and frame.IsShown and frame:IsShown() then frame:Raise() end
end

function EV.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)

	switcher = CreateFrame("Frame", nil, root)
	switcher.buttons = {}
	for i, v in ipairs(VIEWS) do
		local b = CreateFrame("Button", nil, switcher)
		W.Fill(b, "panel")
		W.Hover(b)
		b.Selected = b:CreateTexture(nil, "BACKGROUND", nil, 1)
		b.Selected:SetTexture(Theme.Media("white"))
		b.Selected:SetAllPoints(b)
		b.Label = W.Text(b, "small", "text")
		b.Label:SetPoint("CENTER", b, "CENTER", 0, 0)
		b:SetScript("OnClick", function() setView(v.key) end)
		switcher.buttons[i] = b
	end

	monthBar = CreateFrame("Frame", nil, root)
	monthBar:SetHeight(26)
	monthBar.Prev = W.Button(monthBar, "<", function() shiftMonth(-1) end, { compact = true, height = 24 })
	monthBar.Next = W.Button(monthBar, ">", function() shiftMonth(1) end, { compact = true, height = 24 })
	monthBar.Title = W.Text(monthBar, "body", "text")
	monthBar.Title:SetJustifyH("CENTER")

	createBtn = W.Button(root, L["Create an event"], openBlizzardCalendar, { compact = true, height = 26 })

	scroll = W.Scroll(root)
	content = scroll.Child
	parts.Open = W.Button(content, L["Open the guide"], function() if selected then EV.Open(selected) end end, { primary = true, compact = true, height = 24 })
	parts.Note = W.Text(content, "note", "textDim")
	parts.Note:SetWordWrap(true)
	parts.Note:SetJustifyV("TOP")
	parts.Message = W.Text(content, "note", "warning")
	parts.Message:SetWordWrap(true)
	parts.Message:SetJustifyV("TOP")
	parts.ListH = W.SectionHeader(content)
	parts.None = W.Text(content, "note", "textMuted")
	parts.None:SetWordWrap(true)
	parts.Desc = W.Text(content, "note", "text")
	parts.Desc:SetWordWrap(true)
	parts.Desc:SetJustifyV("TOP")
	parts.DayTitle = W.Text(content, "body", "text")
	return root
end

local function place(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
end

local function layoutChrome(width, noMonth)
	local x = SH.pad
	if createBtn and createBtn.Label then
		createBtn:SetWidth(math.max(80, math.floor((createBtn.Label:GetStringWidth() or 0) + 22 + 0.5)))
	end
	local btnW = (createBtn and createBtn:GetWidth()) or 80
	switcher:ClearAllPoints()
	switcher:SetPoint("TOPLEFT", root, "TOPLEFT", x, -8)
	createBtn:ClearAllPoints()
	createBtn:SetPoint("TOPRIGHT", root, "TOPRIGHT", -SH.pad, -8)
	createBtn:Show()
	paintSwitcher(math.max(80, width - btnW - 8))
	monthBar:ClearAllPoints()
	monthBar:SetPoint("TOPLEFT", switcher, "BOTTOMLEFT", 0, -8)
	monthBar:SetPoint("TOPRIGHT", root, "TOPRIGHT", -SH.pad, -8 - 26 - 8)
	monthBar.Prev:ClearAllPoints()
	monthBar.Prev:SetPoint("LEFT", monthBar, "LEFT", 0, 0)
	monthBar.Next:ClearAllPoints()
	monthBar.Next:SetPoint("RIGHT", monthBar, "RIGHT", 0, 0)
	monthBar.Title:ClearAllPoints()
	monthBar.Title:SetPoint("CENTER", monthBar, "CENTER", 0, 0)
	local top = noMonth and (8 + 26 + 8) or (8 + 26 + 8 + 26 + 8)
	scroll:ClearAllPoints()
	scroll:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -top)
	scroll:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 8)
	return top
end

local STATE_TEXT = { log = L["In your quest log"], open = L["Open to you"], done = L["Done"] }
local STATE_ICON = { log = "icon-complete", open = "icon-accept", done = "check", level = "lock" }
local STATE_COLOR = { log = "accent", open = "text", done = "textMuted", level = "textMuted" }

local function hideQuestBits()
	parts.Open:Hide()
	parts.ListH:Hide()
	parts.Message:Hide()
	parts.Note:Hide()
	parts.None:Hide()
	parts.Desc:Hide()
	parts.DayTitle:Hide()
	for _, r in ipairs(rows) do r:Hide() end
end

local function paintEventIcon(tex, e)
	if e and e.iconTexture then
		tex:SetTexture(e.iconTexture)
		-- holiday pictures are the calendar's day art: crop to the painted part, as the calendar does
		if e.calendarType == "HOLIDAY" then tex:SetTexCoord(0, 0.7109375, 0, 0.7109375) else tex:SetTexCoord(0, 1, 0, 1) end
		tex:Show()
		return
	end
	tex:SetTexCoord(0, 1, 0, 1)
	tex:SetTexture(Theme.Media("flag"))
	tex:Show()
end

local function renderDetails(width, x, y, ev)
	hideQuestBits()
	if not ev then
		parts.Note:SetWidth(width)
		parts.Note:SetText(L["Pick an event from the list or the calendar."])
		place(parts.Note, x, y)
		parts.Note:Show()
		return y + parts.Note:GetStringHeight() + 16
	end
	if not scan() then
		parts.Note:SetWidth(width)
		parts.Note:SetText(REASONS.nodata)
		place(parts.Note, x, y)
		parts.Note:Show()
		return y + parts.Note:GetStringHeight() + 16
	end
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
	return y
end

local function renderEventList(width, x, y, list, style)
	hideQuestBits()
	for _, c in ipairs(cards) do c:Hide() end
	if #list == 0 then
		parts.None:SetWidth(width)
		parts.None:SetText(L["No events on the calendar this month."])
		place(parts.None, x, y)
		parts.None:Show()
		return y + parts.None:GetStringHeight() + 16
	end
	for i, e in ipairs(list) do
		local ev = matchEvent(e.title)
		if style == "stacked" then
			local c = cards[i]
			if not c or c.psKind ~= "card" then
				if c then c:Hide() end
				c = newCard(content)
				cards[i] = c
			end
			c:SetWidth(width)
			c:SetHeight(72)
			paintEventIcon(c.Icon, e)
			c.Title:SetText(e.title)
			c.Title:SetWidth(width - 88)
			c.When:SetText(eventRange(e))
			c.When:SetWidth(width - 88)
			c.Type:SetText(e.calendarType == "HOLIDAY" and (_G.CALENDAR_TYPE_HOLIDAY or L["Holiday"]) or e.calendarType or "")
			c.Type:SetWidth(width - 88)
			c.psGuide = ev and ev.key
			place(c, x, y)
			c:Show()
			y = y + 72 + 8
		else
			local h = style == "compact" and 22 or 36
			local row = cards[i]
			if not row or row.psKind ~= "row" then
				if row then row:Hide() end
				row = newEventRow(content, h)
				cards[i] = row
			end
			row:SetWidth(width)
			row:SetHeight(h)
			paintEventIcon(row.Icon, e)
			row.Title:SetText(e.title)
			W.Color(row.Title, "text")
			row.When:SetText(eventRange(e))
			row.psGuide = ev and ev.key
			place(row, x, y)
			row:Show()
			y = y + h
		end
	end
	for i = #list + 1, #cards do cards[i]:Hide() end
	return y
end

local function weekdayName(i)
	local names = CALENDAR_WEEKDAY_NAMES
	return names and names[i] or tostring(i)
end

-- The calendar view is the game's own calendar, rebuilt inside our window from the same art
-- (Interface\Calendar\*) at the same sizes and texture coordinates as Blizzard_Calendar, then
-- scaled to fit: the frame border, the weekday bar, the month plaque, the paper day tiles, the
-- shaded days of the months either side, the event pictures the game gives each holiday, the
-- today glow, the selection and the hover light. It reads C_Calendar for everything it shows.
local BZ = { days = {} }
local CAL = "Interface\\Calendar\\"
local CAL_W, CAL_H = 659, 629
local DAY = 91
local HOLIDAY_TC = { 0, 0.7109375, 0, 0.7109375 }
local DARK_TC = { 90 / 512, 180 / 512, 0, 45 / 256 }

local function tex(parent, layer, file, w, h, tc, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(file)
	if w then t:SetSize(w, h) end
	if tc then t:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) end
	return t
end
local function font(parent, layer, template, fallback)
	local fs = parent:CreateFontString(nil, layer)
	if not pcall(fs.SetFontObject, fs, _G[template] or fallback) or not fs:GetFont() then
		fs:SetFontObject(GameFontNormal)
	end
	return fs
end

local function dayTooltip(self)
	local evs = self.psEvents
	if not (evs and evs[1]) then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine(self.psDate or "", 1, 1, 1)
	for _, e in ipairs(evs) do
		local when = eventRange(e)
		GameTooltip:AddDoubleLine(e.title, when, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1, 1, 1)
	end
	GameTooltip:Show()
end

local function newBlizzDay(parent, i)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(DAY, DAY)
	b:SetNormalTexture(CAL .. "CalendarBackground")
	local n = b:GetNormalTexture()
	n:SetDrawLayer("BACKGROUND")
	-- Blizzard picks one of the four paper tiles at random when the calendar is built
	local w = 90 / 256 - 0.001
	local l, t = math.random(0, 1) * w, math.random(0, 1) * w
	n:SetTexCoord(l, l + w, t, t + w)
	b:SetHighlightTexture(CAL .. "Highlights", "ADD")
	local hl = b:GetHighlightTexture()
	hl:ClearAllPoints()
	hl:SetSize(88, 88)
	hl:SetPoint("CENTER", b, "CENTER", 0, 0)
	hl:SetTexCoord(0, 0.34375, 0, 0.6875)
	hl:SetAlpha(0.5)
	b.EventTex = tex(b, "BORDER", nil, DAY, DAY, HOLIDAY_TC)
	b.EventTex:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.EventBg = tex(b, "ARTWORK", CAL .. "CalendarEventBackground", DAY, 86, { 0, 0.671875, 0, 0.671875 })
	b.EventBg:SetPoint("BOTTOM", b, "BOTTOM", 0, 0)
	b.Overlay = CreateFrame("Frame", nil, b)
	b.Overlay:SetAllPoints(b)
	b.Overlay.Tex = b.Overlay:CreateTexture(nil, "BACKGROUND")
	b.Overlay.Tex:SetAllPoints(b.Overlay)
	b.Date = CreateFrame("Frame", nil, b)
	b.Date:SetSize(23, 18)
	b.Date:SetPoint("TOPLEFT", b, "TOPLEFT", 5, -5)
	b.Date:SetFrameLevel(b.Overlay:GetFrameLevel() + 2)
	b.Date.Text = font(b.Date, "ARTWORK", "GameFontHighlight")
	b.Date.Text:SetPoint("CENTER", b.Date, "CENTER", 0, 0)
	b.Dark = CreateFrame("Frame", nil, b)
	b.Dark:SetAllPoints(b)
	b.Dark:SetFrameLevel(b.Date:GetFrameLevel() + 1)
	b.Dark.Top = tex(b.Dark, "OVERLAY", CAL .. "CalendarShadows", DAY, 45, DARK_TC)
	b.Dark.Top:SetPoint("TOP", b.Dark, "TOP", 0, 0)
	b.Dark.Top:SetAlpha(0.9)
	b.Dark.Bottom = tex(b.Dark, "OVERLAY", CAL .. "CalendarShadows", DAY, 46, DARK_TC)
	b.Dark.Bottom:SetPoint("BOTTOM", b.Dark, "BOTTOM", 0, 0)
	b.Dark.Bottom:SetAlpha(0.9)
	b.Lines = CreateFrame("Frame", nil, b)
	b.Lines:SetAllPoints(b)
	b.Lines:SetFrameLevel(b.Overlay:GetFrameLevel() + 1)
	b.Line = {}
	for k = 1, 4 do
		local t1 = font(b.Lines, "ARTWORK", "GameFontNormalSmall")
		t1:SetJustifyH("LEFT")
		t1:SetSize(83, 12)
		t1:SetWordWrap(false)
		local t2 = font(b.Lines, "ARTWORK", "GameFontHighlightSmall")
		t2:SetJustifyH("LEFT")
		t2:SetSize(83, 12)
		t2:SetWordWrap(false)
		b.Line[k] = { t1, t2 }
	end
	b.More = tex(b.Lines, "ARTWORK", CAL .. "MoreArrow", 15, 11)
	b.More:SetPoint("TOPRIGHT", b, "TOPRIGHT", -5, -7)
	b:EnableMouseWheel(true)
	b:SetScript("OnMouseWheel", function(_, d) shiftMonth(d > 0 and -1 or 1) end)
	b:SetScript("OnEnter", dayTooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self)
		if self.psOffset and self.psOffset ~= 0 then
			shiftMonth(self.psOffset)
			return
		end
		if not self.psDay then return end
		selectedDay = self.psDay
		local evs = self.psEvents
		if evs and evs[1] then
			local ev = matchEvent(evs[1].title)
			if ev then selected = ev.key end
		end
		rerender()
	end)
	return b
end

local function buildBlizz(parent)
	if BZ.frame then return BZ.frame end
	local f = CreateFrame("Frame", nil, parent)
	BZ.frame = f
	f:SetSize(CAL_W, CAL_H)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, d) shiftMonth(d > 0 and -1 or 1) end)
	local TB, SD = CAL .. "CalendarFrame_TopAndBottom", CAL .. "CalendarFrame_Sides"
	local tl = tex(f, "BORDER", TB, 256, 46, { 0, 1, 0.00390625, 0.16015625 })
	tl:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	local tm = tex(f, "BORDER", TB, 256, 46, { 0, 1, 0.16796875, 0.32421875 })
	tm:SetPoint("TOPLEFT", tl, "TOPRIGHT")
	local tr = tex(f, "BORDER", TB, 147, 30, { 0, 0.57421875, 0.328125, 0.4296875 })
	tr:SetPoint("TOPLEFT", tm, "TOPRIGHT", 0, -16)
	local lt = tex(f, "BORDER", SD, 12, 256, { 0, 0.09375, 0, 1 })
	lt:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
	local lm = tex(f, "BORDER", SD, 12, 256, { 0.09375, 0.1875, 0, 1 })
	lm:SetPoint("TOPLEFT", lt, "BOTTOMLEFT")
	local lb = tex(f, "BORDER", SD, 11, 62, { 0.1953125, 0.28125, 0, 0.2421875 })
	lb:SetPoint("TOPLEFT", lm, "BOTTOMLEFT", 2, 0)
	local rt = tex(f, "BORDER", SD, 13, 256, { 0.296875, 0.3984375, 0, 1 })
	rt:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT")
	local rm = tex(f, "BORDER", SD, 11, 256, { 0.3984375, 0.484375, 0, 1 })
	rm:SetPoint("TOPRIGHT", rt, "BOTTOMRIGHT")
	local rb = tex(f, "BORDER", SD, 11, 62, { 0.484375, 0.5703125, 0, 0.2421875 })
	rb:SetPoint("TOPRIGHT", rm, "BOTTOMRIGHT")
	local bl = tex(f, "BORDER", TB, 256, 9, { 0, 1, 0.43359375, 0.46875 })
	bl:SetPoint("TOPLEFT", lb, "BOTTOMLEFT")
	local bm = tex(f, "BORDER", TB, 256, 9, { 0, 1, 0.46875, 0.50390625 })
	bm:SetPoint("LEFT", bl, "RIGHT")
	local br = tex(f, "BORDER", TB, 145, 9, { 0, 0.56640625, 0.50390625, 0.5390625 })
	br:SetPoint("LEFT", bm, "RIGHT")
	BZ.week, BZ.weekName = {}, {}
	local ww, wl, wt, wh = 90 / 256 - 0.001, 0, 180 / 256, 28 / 256 - 0.001
	for i = 1, 7 do
		local bg = tex(f, "BACKGROUND", CAL .. "CalendarBackground", DAY, 28)
		local left = (i % 2) * ww + wl
		bg:SetTexCoord(left, left + ww, wt, wt + wh)
		if i == 1 then bg:SetPoint("TOPLEFT", lt, "TOPRIGHT") else bg:SetPoint("LEFT", BZ.week[i - 1], "RIGHT") end
		BZ.week[i] = bg
		local nm = font(f, "ARTWORK", "GameFontNormal")
		nm:SetPoint("CENTER", bg, "CENTER", 0, 0)
		nm:SetTextColor(1, 1, 0.6039, 1)
		BZ.weekName[i] = nm
	end
	BZ.weekSel = tex(f, "ARTWORK", CAL .. "Highlights", 85, 21, { 0, 0.33203125, 0.6953125, 0.859375 })
	BZ.weekSel:SetBlendMode("ADD")
	BZ.weekSel:Hide()
	local mb = tex(f, "OVERLAY", CAL .. "CalendarBackground", 142, 36, { 0, 0.5546875, 0.828125, 0.96875 })
	mb:SetPoint("TOP", f, "TOP", -3, -1)
	BZ.monthName = font(f, "OVERLAY", "GameFontHighlightLarge")
	BZ.monthName:SetPoint("CENTER", mb, "CENTER", 0, 0)
	local yb = tex(f, "ARTWORK", CAL .. "CalendarBackground", 47, 24, { 0, 0.5546875, 0.828125, 0.96875 })
	yb:SetPoint("TOP", mb, "BOTTOM", -2, 13)
	BZ.yearName = font(f, "OVERLAY", "GameFontNormalSmall")
	BZ.yearName:SetPoint("CENTER", yb, "CENTER", 0, -1)
	local function arrow(dir, anchor, rel)
		local b = CreateFrame("Button", nil, f)
		b:SetSize(32, 32)
		b:SetPoint(anchor, mb, rel, 0, -1)
		local base = "Interface\\Buttons\\UI-SpellbookIcon-" .. dir .. "Page-"
		b:SetNormalTexture(base .. "Up")
		b:SetPushedTexture(base .. "Down")
		b:SetDisabledTexture(base .. "Disabled")
		b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
		b:SetScript("OnClick", function() shiftMonth(dir == "Prev" and -1 or 1) end)
		return b
	end
	BZ.prev = arrow("Prev", "RIGHT", "LEFT")
	BZ.next = arrow("Next", "LEFT", "RIGHT")
	for i = 1, 42 do
		local b = newBlizzDay(f, i)
		if i == 1 then
			b:SetPoint("TOPLEFT", BZ.week[1], "BOTTOMLEFT", 0, 0)
		elseif i % 7 == 1 then
			b:SetPoint("TOPLEFT", BZ.days[i - 7], "BOTTOMLEFT", 0, 0)
		else
			b:SetPoint("TOPLEFT", BZ.days[i - 1], "TOPRIGHT", 0, 0)
		end
		BZ.days[i] = b
	end
	-- the game's "today" frame: the gold frame with its slow glow
	local td = CreateFrame("Frame", nil, f)
	td:SetSize(145, 140)
	td:SetFrameLevel(BZ.days[1]:GetFrameLevel() + 6)
	td.Tex = tex(td, "BORDER", CAL .. "CurrentDay", 145, 140, { 0.0078125, 0.57421875, 0.0390625, 0.5859375 })
	td.Tex:SetPoint("CENTER", td, "CENTER", 0, 0)
	td.Glow = tex(td, "OVERLAY", CAL .. "CurrentDay", 112, 130, { 0.5625, 1, 0, 0.5078125 })
	td.Glow:SetBlendMode("ADD")
	td.Glow:SetPoint("CENTER", td, "CENTER", 2, 15)
	if td.CreateAnimationGroup then
		local ag = td:CreateAnimationGroup()
		ag:SetLooping("BOUNCE")
		local a = ag:CreateAnimation("Alpha")
		a:SetTarget(td.Glow)
		a:SetFromAlpha(1)
		a:SetToAlpha(0)
		a:SetDuration(1.5)
		td.Anim = ag
	end
	td:Hide()
	BZ.today = td
	return f
end

local function paintBlizzLines(b, evs)
	local n = #evs
	local big = n <= 2
	local shownN = big and n or min(n, 4)
	local y = 3
	for k = 1, 4 do
		local t1, t2 = b.Line[k][1], b.Line[k][2]
		t1:Hide()
		t2:Hide()
	end
	-- Blizzard stacks event buttons upward from the bottom; with more than 4 it shows 3 and an arrow
	if n > 4 then shownN = 3 end
	for k = shownN, 1, -1 do
		local e = evs[k]
		local t1, t2 = b.Line[k][1], b.Line[k][2]
		t1:SetText(e.title)
		t1:ClearAllPoints()
		if big then
			local seq = e.sequenceType
			local when = (seq == "END" and e.endTime) or e.startTime
			local hasTime = when and type(when.hour) == "number" and (seq == "START" or seq == "END" or seq == "" or seq == nil)
			t2:ClearAllPoints()
			t2:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, y)
			t2:SetText(hasTime and (GameTime_GetFormattedTime and GameTime_GetFormattedTime(when.hour, when.minute, true) or format("%d:%02d", when.hour, when.minute)) or "")
			t2:Show()
			t1:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, y + 12)
			y = y + 24 + 3
		else
			t1:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 4, y)
			y = y + 12 + 3
		end
		t1:Show()
	end
	b.More:SetShown(n > 4)
	return y
end

local function paintBlizzDay(b, day, offset, evs, isToday, isSelected)
	b.psDay = offset == 0 and day or nil
	b.psOffset = offset
	b.psEvents = evs
	b.Date.Text:SetText(tostring(day))
	b.Dark:SetShown(offset ~= 0)
	local first = evs[1]
	if first then
		local top = paintBlizzLines(b, evs)
		b.EventBg:SetHeight(min(86, top + 40))
		b.EventBg:SetTexCoord(0, 0.671875, 0.671875 * (1 - min(86, top + 40) / 86), 0.671875)
		b.EventBg:Show()
		if first.iconTexture then
			b.EventTex:SetTexture(first.iconTexture)
			if first.calendarType == "HOLIDAY" then
				b.EventTex:SetTexCoord(HOLIDAY_TC[1], HOLIDAY_TC[2], HOLIDAY_TC[3], HOLIDAY_TC[4])
			else
				b.EventTex:SetTexCoord(0, 1, 0, 1)
			end
			b.EventTex:Show()
		else
			b.EventTex:Hide()
		end
	else
		paintBlizzLines(b, evs)
		b.EventBg:Hide()
		b.EventTex:Hide()
	end
	-- the long-holiday banner the game lays over every day of an event that runs more than 2 days
	local banner
	for _, e in ipairs(evs) do
		if e.calendarType == "HOLIDAY" then
			if (e.numSequenceDays or 0) > 2 and not e.dontDisplayBanner and e.iconTexture then banner = e end
			break
		end
	end
	if banner then
		b.Overlay.Tex:SetTexture(banner.iconTexture)
		b.Overlay.Tex:SetTexCoord(HOLIDAY_TC[1], HOLIDAY_TC[2], HOLIDAY_TC[3], HOLIDAY_TC[4])
		b.Overlay:Show()
	else
		b.Overlay:Hide()
	end
	b:GetHighlightTexture():SetAlpha(isSelected and 1 or 0.5)
	if isSelected then b:LockHighlight() else b:UnlockHighlight() end
	if isToday then
		BZ.today:ClearAllPoints()
		BZ.today:SetPoint("CENTER", b, "CENTER", 0, 0)
		BZ.today:Show()
		if BZ.today.Anim and not BZ.today.Anim:IsPlaying() then BZ.today.Anim:Play() end
	end
	b:Show()
end

local function renderCalendar(width, x, y, info, byDay)
	hideQuestBits()
	for _, c in ipairs(cards) do c:Hide() end
	local f = buildBlizz(content)
	local scale = min(1, width / CAL_W)
	f:SetScale(scale)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", content, "TOPLEFT", (x + max(0, (width - CAL_W * scale) / 2)) / scale, -y / scale)
	f:Show()
	local names = CALENDAR_MONTH_NAMES
	BZ.monthName:SetText(names and names[info.month or 1] or monthTitle(info))
	BZ.yearName:SetText(tostring(info.year or ""))
	local firstDay = CALENDAR_FIRST_WEEKDAY or 1
	for i = 1, 7 do
		local wd = (i - 2 + firstDay) % 7 + 1
		BZ.weekName[i]:SetText(weekdayName(wd))
	end
	BZ.today:Hide()
	BZ.weekSel:Hide()
	local now = nowCal()
	local isThis = now and now.month == info.month and now.year == info.year
	local okP, prev = pcall(C_Calendar.GetMonthInfo, -1)
	local prevDays = okP and prev and prev.numDays or 31
	local lead = ((info.firstWeekday or 1) - firstDay + 7) % 7
	local idx = 1
	local fmtDate = function(m, d) local mn = CALENDAR_FULLDATE_MONTH_NAMES; return (mn and mn[m] or tostring(m)) .. " " .. d end
	for d = prevDays - lead + 1, prevDays do
		local b = BZ.days[idx]
		b.psDate = fmtDate(prev and prev.month or 0, d)
		paintBlizzDay(b, d, -1, dayEvents(-1, d), false, false)
		idx = idx + 1
	end
	for d = 1, info.numDays or 0 do
		local b = BZ.days[idx]
		local isToday = isThis and now.monthDay == d
		local sel = selectedDay == d
		b.psDate = fmtDate(info.month, d)
		paintBlizzDay(b, d, 0, byDay[d] or {}, isToday, sel)
		if sel then
			BZ.weekSel:ClearAllPoints()
			BZ.weekSel:SetPoint("CENTER", BZ.week[(idx - 1) % 7 + 1], "CENTER", 0, 0)
			BZ.weekSel:Show()
		end
		idx = idx + 1
	end
	local okN, nxt = pcall(C_Calendar.GetMonthInfo, 1)
	local d = 1
	while idx <= 42 do
		local b = BZ.days[idx]
		b.psDate = fmtDate(okN and nxt and nxt.month or 0, d)
		paintBlizzDay(b, d, 1, dayEvents(1, d), false, false)
		d, idx = d + 1, idx + 1
	end
	y = y + floor(CAL_H * scale + 0.5) + 12
	if selectedDay and byDay[selectedDay] then
		local evs = byDay[selectedDay]
		parts.DayTitle:SetText(format("%s %d", monthTitle(info), selectedDay))
		place(parts.DayTitle, x, y)
		parts.DayTitle:Show()
		y = y + 22
		for i, e in ipairs(evs) do
			local ev = matchEvent(e.title)
			local holiday = holidayInfo(e)
			local row = cards[i]
			if not row or row.psKind ~= "row" then
				if row then row:Hide() end
				row = newEventRow(content, 36)
				cards[i] = row
			end
			row:SetWidth(width)
			row:SetHeight(36)
			paintEventIcon(row.Icon, e)
			row.Title:SetText(e.title)
			row.When:SetText(eventRange(e))
			row.psGuide = ev and ev.key
			place(row, x, y)
			row:Show()
			y = y + 36
			if holiday and holiday.description and holiday.description ~= "" then
				parts.Desc:SetWidth(width)
				parts.Desc:SetText(holiday.description)
				place(parts.Desc, x, y)
				parts.Desc:Show()
				y = y + parts.Desc:GetStringHeight() + 8
			end
		end
		for i = #evs + 1, #cards do cards[i]:Hide() end
	end
	return y
end

local searchQuery = ""

local function matchesQuery(title)
	if searchQuery == "" then return true end
	return type(title) == "string" and title:lower():find(searchQuery, 1, true) and true or false
end

function EV.Render()
	if not root then return end
	local width = mainWidth()
	local x, y = SH.pad, 8
	content:SetWidth(width + SH.pad * 2)
	local view = viewKey()
	layoutChrome(width, view == "calendar")
	local info = ensureMonth()
	monthBar.Title:SetText(info and monthTitle(info) or L["Events"])
	local list, byDay = uniqueMonthEvents(info)
	if searchQuery ~= "" then
		local filtered = {}
		for _, e in ipairs(list) do
			if matchesQuery(e.title) then filtered[#filtered + 1] = e end
		end
		list = filtered
		for day, evs in pairs(byDay) do
			local keep = {}
			for _, e in ipairs(evs) do
				if matchesQuery(e.title) then keep[#keep + 1] = e end
			end
			byDay[day] = keep
		end
	end
	W.ShellTitle(hub, L["Events"], L["The in-game calendar, in our own way."])

	for _, c in ipairs(dayCells) do c:Hide() end
	for _, h in ipairs(weekHeads) do h:Hide() end
	if BZ.frame then BZ.frame:Hide() end
	monthBar:SetShown(view ~= "calendar")
	for _, c in ipairs(cards) do c:Hide() end

	if not askCalendar() then
		hideQuestBits()
		parts.Note:SetWidth(width)
		parts.Note:SetText(L["This client has no C_Calendar, so the month view cannot be filled from the game calendar."])
		place(parts.Note, x, y)
		parts.Note:Show()
		W.SetScrollContent(scroll, y + parts.Note:GetStringHeight() + 24)
		return
	end

	if view == "details" then
		local ev = selected and BY_KEY[selected]
		y = renderDetails(width, x, y, ev)
	elseif view == "calendar" then
		y = renderCalendar(width, x, y, info or {}, byDay)
	else
		y = renderEventList(width, x, y, list, view)
	end
	W.SetScrollContent(scroll, y + 24)
end

function EV.Search(text)
	searchQuery = type(text) == "string" and text:lower() or ""
	if root and root:IsVisible() then rerender() end
end

function EV.OnSearch(key)
	if BY_KEY[key] then
		selected = key
		setView("details")
		return
	end
	setView("list")
end

function EV.Nav()
	if not scan() then
		-- still allow the calendar views without quest data
		today = onToday()
		return {}, selected
	end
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
	if viewKey() ~= "details" then ns.Set("ui.eventsView", "details") end
	rerender()
end

function EV.Show(key)
	if key then selected = key end
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

local function visible() return root and root:IsVisible() end
for _, evName in ipairs({
	"QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "PLAYER_LEVEL_UP",
	"CALENDAR_UPDATE_EVENT_LIST", "CALENDAR_UPDATE_EVENT", "CALENDAR_UPDATE_INVITE_LIST",
	"CALENDAR_UPDATE_GUILD_EVENTS", "CALENDAR_UPDATE_PENDING_INVITES",
	"CALENDAR_OPEN_EVENT", "CALENDAR_CLOSE_EVENT", "CALENDAR_ACTION_PENDING",
}) do
	local ev = evName
	ns.RegisterEvent(ev, function()
		if ev:find("CALENDAR_", 1, true) and C_Calendar and C_Calendar.OpenCalendar then
			pcall(C_Calendar.OpenCalendar)
		end
		if visible() then rerender() end
	end)
end
ns.On("SHOW_EVENTS", EV.Show)
ns.RegisterCommand("events", function() ns.Fire("SHOW_EVENTS") end, L["Open Events: the holidays and world events and their quests"])

if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Events"], icon = "flag", order = 62,
		build = EV.Build, render = EV.Render, nav = EV.Nav, onNav = EV.OnNav,
		search = EV.Search, onSearch = EV.OnSearch,
	})
end
