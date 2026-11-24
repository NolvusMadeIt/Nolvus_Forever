local ADDON, ns = ...
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local floor, max, min, ipairs, pairs, tostring, type, pcall = math.floor, math.max, math.min, ipairs, pairs, tostring, type, pcall

local R = {}
UI.Report = R

R.DESC_MAX = 1000
R.DESC_MIN = 5
R.TEXT_MAX = 2000
local LINE_MAX = 100
local GOALS_MAX = 6
local ERRORS_MAX = 3
local SEP = " \194\183 "
local UI_SEP = "  \194\183  "

---------------------------------------------------------------------------
-- The report
---------------------------------------------------------------------------

local function plain(s)
	s = tostring(s or ""):gsub("||", "\1")
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
	return (s:gsub("\1", "||"))
end

local function cut(s, n)
	n = n or LINE_MAX
	if #s <= n then return s end
	return (s:sub(1, n - 3):gsub("[\192-\255][\128-\191]*$", "")) .. "..."
end

local function oneLine(s)
	return (s:gsub("%s+", " "))
end

local function where(map, x, y, f)
	if not (map and x and y) then return nil end
	return ("map %d @%.2f,%.2f%s"):format(map, x, y, f == "e" and "" or " live")
end

local MARK = { done = "[x]", skipped = "[-]", na = "[n/a]" }

local function goalLine(gv, raw, isCurrent, wp)
	local text = gv.text
	if type(text) ~= "string" or text == "" then text = (gv.verb or "") .. " " .. tostring(gv.subject or "") end
	local head = (isCurrent and "[>]" or MARK[gv.status] or "[ ]") .. " " .. plain(text):match("^%s*(.-)%s*$")
	local p = gv.progress
	if p and p.cur and p.max then head = head .. (" %s/%s"):format(tostring(p.cur), tostring(p.max)) end
	local parts = { head }
	if gv.quest then parts[#parts + 1] = "quest " .. tostring(gv.quest) end
	if gv.npc then parts[#parts + 1] = "npc " .. tostring(gv.npc) end
	if gv.item then parts[#parts + 1] = "item " .. tostring(gv.item) end
	if raw and raw.object then parts[#parts + 1] = "object " .. tostring(raw.object) end
	parts[#parts + 1] = where(gv.map, gv.x, gv.y, gv.f)
	if wp and wp.goalIndex == gv.index and type(wp.spots) == "table" and wp.spot then
		parts[#parts + 1] = ("spot %d of %d"):format(wp.spot, #wp.spots)
	end
	if gv.unavailableText then parts[#parts + 1] = plain(gv.unavailableText) end
	if gv.noticeText then parts[#parts + 1] = plain(gv.noticeText) end
	return cut(table.concat(parts, SEP))
end

local function nolvusVersion()
	return tostring(ns.version or "dev") .. (ns.stage and (" " .. ns.stage) or "")
end

local function versions()
	local v, build = "?", "?"
	if GetBuildInfo then
		local a, b = GetBuildInfo()
		v, build = tostring(a or "?"), tostring(b or "?")
	end
	return cut((L["Nolvus Guides %s"]):format(nolvusVersion()) .. SEP .. (L["client %s (%s)"]):format(v, build) .. SEP .. (GetLocale and GetLocale() or "?"))
end

local function character()
	local C = ns.Compat
	local p = C and C.GetPlayerInfo and C.GetPlayerInfo()
	if type(p) ~= "table" then return nil end
	local class = type(p.class) == "string" and (p.class:sub(1, 1) .. p.class:sub(2):lower()) or "?"
	local level = (L["level %d"]):format(p.level or 0)
	if (p.xpMax or 0) > 0 then level = level .. (" (%d%%)"):format(floor((p.xp or 0) / p.xpMax * 100)) end
	return cut(table.concat({ tostring(p.race or "?") .. " " .. class, level, tostring(p.faction or "?") }, SEP))
end

local function onScreen()
	local E = ns.Engine
	local guide = E and E.GetGuide and E.GetGuide()
	if not guide then return {} end
	local index = E.GetStepIndex and E.GetStepIndex()
	return { guide = guide, title = plain(guide.title or guide.id), index = index,
		view = index and E.GetStepView and E.GetStepView(index), count = E.GetStepCount and E.GetStepCount() or 0,
		number = index and UI.StepNo(index), total = UI.StepTotal() }
end

local function context(on)
	if not on.guide then return L["No guide open"] end
	local parts = {}
	if on.view then
		parts[#parts + 1] = (L["Step %d of %d"]):format(on.number, on.total)
		if on.view.title and on.view.title ~= "" then parts[#parts + 1] = plain(on.view.title) end
	end
	parts[#parts + 1] = on.title
	return table.concat(parts, UI_SEP)
end

local function guideLines(d, on)
	local out, E, guide, index, view = d.lines, ns.Engine, on.guide, on.index, on.view
	if not guide then
		out[#out + 1] = L["Guide: none open"]
		return
	end
	local G = ns.Guides
	local pack = guide.pack and G and G.Pack and G.Pack(guide.pack)
	local line = (L["Guide: %s (%s)"]):format(on.title, plain(tostring(guide.id)))
	if pack then line = line .. SEP .. (L["pack %s"]):format(plain(pack.title or pack.id) .. (pack.version and (" " .. plain(pack.version)) or "")) end
	out[#out + 1] = cut(line)
	if not view then
		out[#out + 1] = L["Step: none, the guide is complete"]
		return
	end
	local step = (L["Step %d of %d (guide step %d): %s"]):format(on.number, on.total, index, plain(view.title or ""))
	if view.skipped then step = step .. SEP .. L["skipped"] end
	local live = E.GetLiveStep and E.GetLiveStep()
	if live and live ~= index then
		step = step .. SEP .. (L["the guide is at step %d"]):format(UI.StepNo(live))
	elseif E.GetLiveStep and not live then
		step = step .. SEP .. L["the guide is complete"]
	end
	out[#out + 1] = cut(step)
	local wp = E.GetWaypoint and E.GetWaypoint()
	local raws = guide.steps and guide.steps[index] and guide.steps[index].goals or {}
	local goals = view.goals or {}
	local shown = min(#goals, GOALS_MAX)
	d.goals = { first = #out + 1, last = #out + shown, more = #goals - shown }
	for g = 1, shown do
		if view.current == g then d.goals.current = #out + 1 end
		out[#out + 1] = goalLine(goals[g], raws[g], view.current == g, wp)
	end
	if d.goals.more > 0 then out[#out + 1] = (L["... %d more goals"]):format(d.goals.more) end
end

local function arrowLine()
	local N = ns.Nav
	local t = N and N.GetTarget and N.GetTarget()
	if not t then return L["Arrow: none"] end
	local line = (L["Arrow: %s"]):format(plain(t.label or "?"))
	local d = N.GetDistance and N.GetDistance()
	if d then line = line .. SEP .. ("%d yd"):format(floor(d + 0.5)) end
	if N.IsOverride and N.IsOverride() then
		line = line .. SEP .. L["your own waypoint"]
		local pos = where(t.map, t.x, t.y, t.f)
		if pos then line = line .. " " .. pos end
	end
	return cut(line)
end

local function playerLine()
	local C = ns.Compat
	local zone, sub
	if C and C.GetZoneText then zone, sub = C.GetZoneText() end
	local place = tostring(zone or "?") .. ((sub and sub ~= "") and (", " .. sub) or "")
	local map, x, y
	if C and C.GetPlayerMapPosition then map, x, y = C.GetPlayerMapPosition() end
	return cut((L["Where: %s"]):format(place) .. SEP .. (where(map, x, y) or L["no position"]))
end

local function routesLine()
	local style = ns.Get("nav.routeStyle")
	local parts = { (style == "fastest" or style == "roads") and style or "balanced" }
	if ns.Get("nav.navRouting") == false then parts[#parts + 1] = "real paths off" end
	if ns.Get("nav.travel") == false then parts[#parts + 1] = "travel planner off" end
	local N = ns.Nav
	if N and N.HandedOff and N.HandedOff() then parts[#parts + 1] = "handed to Shortest Path Forever" end
	return cut((L["Routes: %s"]):format(table.concat(parts, SEP)))
end

local function whileHereLine()
	local E = ns.Engine
	local st = E and E.WhileHereState and E.WhileHereState()
	if not st then return nil end
	local function step(s) return ("step %s (guide %d)"):format(tostring((E.StepNumber(s))), s) end
	if not st.on then return cut((L["While here: %s"]):format("off")) end
	local parts = {}
	if st.shown then
		local lines = {}
		for i, v in ipairs(st.shown) do
			lines[i] = table.concat({ plain(v.text or "?"), ("quest %s"):format(tostring(v.quest)), step(v.step), ("%d yd"):format(v.yards or 0) }, SEP)
		end
		parts[1] = table.concat(lines, "; ")
	else
		parts[1] = "none"
	end
	parts[#parts + 1] = ("radius %d yd"):format(st.radius)
	parts[#parts + 1] = ("%d candidates"):format(st.candidates)
	if not st.shown then
		local n = st.nearest
		local why = st.why or "?"
		parts[#parts + 1] = n and ("nearest quest %s, %s, %d yd%s: %s"):format(tostring(n.quest), step(n.step), n.yards, n.seen and ", its mob in sight" or "", why) or why
	end
	return cut((L["While here: %s"]):format(table.concat(parts, SEP)), 400)
end

local function packsLine()
	local G = ns.Guides
	if not (G and G.Packs) then return nil end
	local list = {}
	for _, r in ipairs(G.Packs()) do
		if not r.official and r.status == "on" then list[#list + 1] = plain(r.title or r.id) .. (r.version and (" " .. plain(r.version)) or "") end
	end
	if #list == 0 then return nil end
	return cut((L["Packs: %s"]):format(table.concat(list, ", ")))
end

local function installLine()
	local D = ns.Data
	local line = D and D.InstallLine and D.InstallLine()
	return line and cut((L["Install: %s"]):format(line)) or nil
end

local SUSPECT = { "quest", "guide", "map", "tomtom", "arrow", "waypoint", "nav", "route" }

local function suspect(name)
	local n = name:lower()
	for _, w in ipairs(SUSPECT) do
		if n:find(w, 1, true) then return true end
	end
	return false
end

local function otherAddons(withVersions)
	local A = C_AddOns or {}
	local count = A.GetNumAddOns or GetNumAddOns
	local info = A.GetAddOnInfo or GetAddOnInfo
	local loaded = A.IsAddOnLoaded or IsAddOnLoaded
	local meta = A.GetAddOnMetadata or GetAddOnMetadata
	local list = {}
	if not (count and info and loaded) then return list end
	for i = 1, count() do
		local name = info(i)
		if type(name) == "string" and not name:find("^Nolvus_") and loaded(name) then
			local v = withVersions and meta and meta(name, "Version")
			list[#list + 1] = { name = name, first = suspect(name),
				text = (type(v) == "string" and v ~= "") and (name .. " " .. plain(v)) or name }
		end
	end
	table.sort(list, function(a, b)
		if a.first ~= b.first then return a.first end
		return a.name:lower() < b.name:lower()
	end)
	for i, a in ipairs(list) do list[i] = a.text end
	return list
end

local function errorLines(out)
	local list, seen = {}, {}
	local function add(msg, count, seq)
		msg = tostring(msg):match("^[^\n]*"):gsub("^Interface[/\\]AddOns[/\\]", "")
		if seen[msg] then return end
		seen[msg] = true
		list[#list + 1] = { text = msg, count = count or 1, seq = seq or math.huge }
	end
	for _, e in ipairs(ns.Errors and ns.Errors() or {}) do add(e.msg, e.count, e.seq) end
	for _, b in ipairs(ns.Blocked and ns.Blocked() or {}) do
		local fn = plain(b.fn) .. (b.where and (" " .. b.where) or "")
		list[#list + 1] = { text = L["blocked in %s: %s (%s)"]:format(b.addon, fn, b.at), count = b.count, seq = b.seq }
	end
	local BG = BugGrabber
	if type(BG) == "table" and type(BG.GetDB) == "function" then
		local ok, db = pcall(BG.GetDB, BG)
		local session = type(BG.GetSessionId) == "function" and BG:GetSessionId() or nil
		if ok and type(db) == "table" then
			for _, e in ipairs(db) do
				if type(e) == "table" and type(e.message) == "string" and e.message:find("AddOns[/\\]Nolvus_")
					and (session == nil or e.session == session) then
					add(e.message, e.counter)
				end
			end
		end
	end
	if #list == 0 then
		out[#out + 1] = L["Errors: none"]
		return
	end
	for i = 1, #list do list[i].i = i end
	table.sort(list, function(a, b)
		if a.seq ~= b.seq then return a.seq < b.seq end
		return a.i < b.i
	end)
	out[#out + 1] = L["Errors:"]
	for i = max(1, #list - ERRORS_MAX + 1), #list do
		out[#out + 1] = cut(("  %dx %s"):format(list[i].count, list[i].text))
	end
end

local function questLogLine()
	local C = ns.Compat
	local ids = C.GetLogQuests and C.GetLogQuests() or {}
	local parts = {}
	for i, q in ipairs(ids) do
		if C.IsQuestReadyForTurnIn(q) then
			parts[i] = q .. " done"
		else
			local objs, met = C.GetQuestObjectives(q) or {}, 0
			for _, o in ipairs(objs) do if o.finished then met = met + 1 end end
			parts[i] = q .. " " .. met .. "/" .. #objs
		end
	end
	local cap = C.GetLogCap and C.GetLogCap() or 40
	if #ids == 0 then return nil end
	return cut(L["Quest log %d/%d: %s"]:format(#ids, cap, table.concat(parts, ", ")), LINE_MAX * 2)
end

local function settingsLine()
	local changed = {}
	local function walk(node, path)
		for k, v in pairs(node) do
			local p = path and (path .. "." .. tostring(k)) or tostring(k)
			if type(v) == "table" then
				walk(v, p)
			elseif v ~= ns.GetDefault(p) then
				changed[#changed + 1] = p .. "=" .. tostring(v)
			end
		end
	end
	local db = ns.DB and ns.DB()
	if type(db) == "table" and type(db.settings) == "table" then walk(db.settings, nil) end
	table.sort(changed)
	if #changed == 0 then return nil end
	return cut(L["Settings: %s"]:format(table.concat(changed, ", ")), LINE_MAX * 2)
end

local LOG_LINES = 5
local function logTail()
	local out = {}
	for i, line in ipairs(ns.DebugLog and ns.DebugLog(LOG_LINES) or {}) do out[i] = cut(line) end
	return out
end

function R.Details()
	local on = onScreen()
	local who = character()
	local d = { lines = { versions(), who }, context = context(on), names = otherAddons(), addons = otherAddons(true),
		key = tostring(on.guide and on.guide.id) .. ":" .. tostring(on.index) }
	local out = d.lines
	guideLines(d, on)
	out[#out + 1] = arrowLine()
	out[#out + 1] = playerLine()
	out[#out + 1] = routesLine()
	out[#out + 1] = whileHereLine()
	out[#out + 1] = packsLine()
	out[#out + 1] = installLine()
	errorLines(out)
	out[#out + 1] = questLogLine()
	out[#out + 1] = settingsLine()
	d.tail = logTail()
	if on.view then
		d.issue = { guide = oneLine(on.title), index = on.index, step = oneLine(plain(on.view.title or "")), character = who }
	end
	return d
end

local function trimmed(s)
	local prev
	s = tostring(s or "")
	repeat
		prev = s
		s = s:gsub("^%s+", ""):gsub("%s+$", "")
		s = s:gsub("^\194\160", ""):gsub("\194\160$", "")
		s = s:gsub("^\227\128\128", ""):gsub("\227\128\128$", "")
	until s == prev
	return s
end

local function described(description)
	local desc = trimmed(description)
	return desc ~= "" and desc or L["(not described)"]
end

local function bold(label, s)
	return "**" .. label .. "** " .. s
end

local function text(description, lines, spot, names, tail)
	local out = { bold(L["What went wrong:"], described(description)) }
	if spot then out[#out + 1] = bold(L["Right spot:"], cut(table.concat(spot, SEP))) end
	if names then out[#out + 1] = bold(L["Addons:"], names) end
	out[#out + 1] = "```"
	for _, line in ipairs(lines) do out[#out + 1] = line end
	if tail and #tail > 0 then
		out[#out + 1] = L["Log:"]
		for _, line in ipairs(tail) do out[#out + 1] = "> " .. line end
	end
	out[#out + 1] = "```"
	return table.concat(out, "\n")
end

local function length(s)
	local _, chars = s:gsub("[^\128-\191]", "")
	local _, astral = s:gsub("[\240-\247]", "")
	return chars + astral
end

function R.Text(description, details, spot)
	local names = #details.names > 0 and table.concat(details.names, ", ") or nil
	local tail = {}
	for i, line in ipairs(details.tail or {}) do tail[i] = line end
	local report = text(description, details.lines, spot, names, tail)
	while length(report) > R.TEXT_MAX and #tail > 0 do
		table.remove(tail, 1)
		report = text(description, details.lines, spot, names, tail)
	end
	local n = names and #names or 0
	while length(report) > R.TEXT_MAX and n > 0 do
		n = n - (length(report) - R.TEXT_MAX)
		if n < 20 then n = 0 end
		report = text(description, details.lines, spot, n > 0 and cut(names, n) or nil)
	end
	return report
end

local function encode(s)
	return (tostring(s):gsub("[^%w%-%._~]", function(c) return ("%%%02X"):format(c:byte()) end))
end

R.LINK_MAX = 6000

local function addonsHead(n)
	return ("The player has %d other addons on. The ones that fit in the link, quest, map and guide addons first:"):format(n)
end

local function addonsField(list, room)
	local all = table.concat(list, "\n")
	if #encode(all) <= room then return all end
	local head = addonsHead(#list)
	local used = #encode(head)
	if used > room then return nil end
	local lines = { head }
	for _, a in ipairs(list) do
		used = used + #encode("\n" .. a)
		if used > room then break end
		lines[#lines + 1] = a
	end
	return table.concat(lines, "\n")
end

local function fitEncoded(s, room)
	local used, n = 0, 0
	for i = 1, #s do
		used = used + (s:sub(i, i):find("^[%w%-%._~]$") and 1 or 3)
		if used > room then break end
		n = i
	end
	if n == #s then return s end
	return (s:sub(1, n):gsub("[\192-\255][\128-\191]*$", ""))
end

local function withoutGoals(details, n)
	local g, out, gone, left = details.goals, {}, {}, n
	for i = g.last, g.first, -1 do
		if left == 0 then break end
		if i ~= g.current then gone[i], left = true, left - 1 end
	end
	local moreAt = g.more > 0 and g.last + 1
	for i, line in ipairs(details.lines) do
		if not gone[i] and i ~= moreAt then out[#out + 1] = line end
		if i == g.last then out[#out + 1] = ("... %d goals left out to fit the link"):format(n + g.more) end
	end
	return out
end

local function bodyField(description, details, spot, room)
	local report = text(description, details.lines, spot)
	local g = details.goals
	local droppable = g and (g.last - g.first + 1 - (g.current and 1 or 0)) or 0
	for n = 1, droppable do
		if #encode(report) <= room then break end
		report = text(description, withoutGoals(details, n), spot)
	end
	if #encode(report) > room then
		local close = "...\n```"
		report = fitEncoded(report:sub(1, -5), room - #encode(close)) .. close
	end
	return encode(report)
end

function R.IssueURL(description, details, spot)
	local issue = spot and details.issue
	local title
	if issue then
		title = ("Wrong step: %s, step %d"):format(cut(issue.guide, 80), issue.index)
	else
		title = "Bug: " .. cut(oneLine(described(description):match("^[^\n]*")), 80)
	end
	local fields = {
		{ "template", issue and "wrong-step.yml" or "bug-report.yml" },
		{ "title", title },
		{ "version", nolvusVersion() },
	}
	local body, bodySpot = "steps", spot
	if issue then
		body, bodySpot = "wrong", nil
		fields[#fields + 1] = { "guide", cut(issue.guide) }
		fields[#fields + 1] = { "step", cut(issue.index .. ": " .. issue.step) }
		fields[#fields + 1] = { "character", issue.character }
		fields[#fields + 1] = { "where", table.concat(spot, "\n") }
	end
	local query = {}
	for _, f in ipairs(fields) do
		if f[2] and f[2] ~= "" then query[#query + 1] = f[1] .. "=" .. encode(f[2]) end
	end
	if not (type(ns.IssueURL) == "string" and ns.IssueURL:find("github%.com/.+/issues")) then return ns.LinkOrNote(ns.IssueURL) end
	local url = ns.IssueURL .. "?" .. table.concat(query, "&")
	local list = details.addons
	local reserve = #list > 0 and #"&addons=" + #encode(addonsHead(#list)) or 0
	url = url .. "&" .. body .. "=" .. bodyField(description, details, bodySpot, R.LINK_MAX - #url - #body - 2 - reserve)
	local addons = addonsField(list, R.LINK_MAX - #url - #"&addons=")
	if addons and addons ~= "" then url = url .. "&addons=" .. encode(addons) end
	return url
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local WIDTH = 440
local PAD = 24
local HEAD_H = 56
local BOX_W = WIDTH - PAD * 2
local DESC_LINES = 3
local SHOTS_MAX = 3
local QUEUE_MAX = 30
local KINDS = { "error", "bug", "idea", "suggestion", "comment" }
local KIND_NAME = { error = L["Report Error"], bug = L["Report Bug"], idea = L["Submit Idea"], suggestion = L["Suggest Idea"], comment = L["Comment"] }
local DETAILED = { error = true, bug = true }

local F

local function put(obj, x, y)
	obj:ClearAllPoints()
	obj:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
end

local function layout()
	local y = HEAD_H + 12
	put(F.Context, PAD, y)
	y = y + F.Context:GetStringHeight() + 14
	local x, kh = PAD, F.Kinds[KINDS[1]]:GetHeight()
	for _, k in ipairs(KINDS) do
		local w = F.Kinds[k]:GetWidth()
		if x > PAD and x + w > WIDTH - PAD then x, y = PAD, y + kh + 6 end
		put(F.Kinds[k], x, y)
		x = x + w + 6
	end
	y = y + kh + 14
	put(F.DescLabel, PAD, y)
	y = y + F.DescLabel:GetStringHeight() + 6
	put(F.Desc, PAD, y)
	y = y + F.Desc:GetHeight() + 12
	local detailed = DETAILED[F.kind]
	F.SpotNote:SetShown(detailed)
	F.Mark:SetShown(detailed)
	if not detailed then F.Clear:Hide() end
	F.ErrNote:SetShown(F.kind == "error")
	if F.kind == "error" then
		put(F.ErrNote, PAD, y)
		y = y + F.ErrNote:GetStringHeight() + 12
	end
	if detailed then
		put(F.SpotNote, PAD, y)
		y = y + F.SpotNote:GetStringHeight() + 8
		put(F.Mark, PAD, y)
		F.Clear:ClearAllPoints()
		F.Clear:SetPoint("LEFT", F.Mark, "RIGHT", 8, 0)
		y = y + F.Mark:GetHeight() + 16
	else
		y = y + 4
	end
	put(F.Rule, PAD, y)
	y = y + 1 + 16
	put(F.Shot, PAD, y)
	F.ShotNote:ClearAllPoints()
	F.ShotNote:SetPoint("LEFT", F.Shot, "RIGHT", 10, 0)
	y = y + F.Shot:GetHeight() + 16
	put(F.Status, PAD, y)
	F.Status:SetWidth(BOX_W - F.Submit:GetWidth() - 12)
	put(F.Submit, WIDTH - PAD - F.Submit:GetWidth(), y)
	y = y + max(F.Submit:GetHeight(), F.Status:GetStringHeight())
	F:SetHeight(floor(y + PAD + 0.5))
end

local function showSpot()
	if F.spot then
		F.SpotNote:SetText((L["Right spot marked: %s"]):format(table.concat(F.spot, SEP)))
		W.SetButtonText(F.Mark, L["Mark again"])
		F.Clear:Show()
	else
		F.Clear:Hide()
		F.SpotNote:SetText(L["Optional: is the step sending you to the wrong place? Mark the right spot and it goes in your report."])
		W.SetButtonText(F.Mark, L["Mark the right spot"])
	end
end

local function saidEnough()
	local _, chars = trimmed(F.Desc:GetText()):gsub("[^\128-\191]", "")
	return chars >= R.DESC_MIN
end

local function gate()
	local ok = saidEnough()
	for _, b in ipairs({ F.Submit }) do
		b:SetEnabled(ok)
		b:SetAlpha(ok and 1 or 0.5)
		b.psTip = not ok and L["Say what went wrong first."] or nil
		if ok then W.HideTooltip(b) end
	end
	return ok
end

local function compose()
	showSpot()
	gate()
	F.ShotNote:SetText((L["Screenshots: %d/%d"]):format(#F.shots, SHOTS_MAX))
	F.Shot:SetEnabled(#F.shots < SHOTS_MAX)
	F.Shot:SetAlpha(#F.shots < SHOTS_MAX and 1 or 0.5)
	layout()
end

local function queue()
	NolvusDB = NolvusDB or {}
	NolvusDB.feedback = NolvusDB.feedback or {}
	local q, keep = NolvusDB.feedback, {}
	for _, e in ipairs(q) do
		if type(e) == "table" and (e.at or 0) > time() - 30 * 86400 then keep[#keep + 1] = e end
	end
	while #keep >= QUEUE_MAX do table.remove(keep, 1) end
	NolvusDB.feedback = keep
	return keep
end
R.Queue = queue

local function caughtErrors()
	local list = ns.Errors and ns.Errors() or {}
	if #list == 0 then return nil, 0 end
	local out = { "", "### " .. L["Errors caught"] }
	for i = #list, 1, -1 do
		local e = list[i]
		out[#out + 1] = ("**%dx** %s%s"):format(e.count or 1, tostring(e.msg), e.at and (" (" .. date("%H:%M:%S", e.at) .. ")") or "")
		if (e.stack or "") ~= "" or (e.locals or "") ~= "" then
			out[#out + 1] = "```"
			if (e.stack or "") ~= "" then out[#out + 1] = e.stack end
			if (e.locals or "") ~= "" then out[#out + 1] = L["Locals:"]; out[#out + 1] = e.locals end
			out[#out + 1] = "```"
		end
	end
	return table.concat(out, "\n"), #list
end

local function pickKind(kind)
	F.kind = KIND_NAME[kind] and kind or "bug"
	for _, k in ipairs(KINDS) do
		local on = k == F.kind
		W.SetButtonText(F.Kinds[k], KIND_NAME[k])
		F.Kinds[k]:SetAlpha(on and 1 or 0.55)
	end
	F.DescLabel:SetText(DETAILED[F.kind] and L["What went wrong?"] or (F.kind == "comment" and L["Your comment"] or L["Your idea"]))
	local _, n = caughtErrors()
	F.ErrNote:SetText(n > 0 and (L["%d error(s) caught by Nolvus are added for you, with where they happened."]):format(n) or L["No error has been caught this session. Describe what you saw and it is sent with your details."])
end

local function submit()
	if not gate() then return end
	local desc = trimmed(F.Desc:GetText())
	local name, realm = UnitName("player"), GetRealmName and GetRealmName() or ""
	local q = queue()
	q[#q + 1] = {
		id = tostring(time()) .. "-" .. tostring(math.random(100000, 999999)),
		kind = F.kind, title = cut(oneLine(desc), 80), text = desc,
		report = DETAILED[F.kind] and (R.Text(desc, F.details, F.spot) .. (F.kind == "error" and (caughtErrors() or "") or "")) or desc,
		shots = F.shots, at = time(), char = (name or "?") .. "-" .. (realm or ""), ver = nolvusVersion(),
	}
	F.shots, F.spot = {}, nil
	F.Desc:SetText("")
	compose()
	F.Status:SetText(L["Submitted. The Nolvus app sends it to the developers after you /reload or log out. Nothing else to do."])
	layout()
end

local function takeShot()
	if #F.shots >= SHOTS_MAX then return end
	F.shooting = true
	F:Hide()
	C_Timer.After(0.1, function() Screenshot() end)
	C_Timer.After(4, function()
		if F.shooting then F.shooting = false; F:Show(); compose() end
	end)
end

local function shotDone(ok)
	if not (F and F.shooting) then return end
	F.shooting = false
	if ok then F.shots[#F.shots + 1] = time() end
	F:Show()
	F:Raise()
	compose()
	F.Status:SetText(ok and L["Screenshot taken. It goes with your report."] or L["The screenshot failed. Try again."])
	layout()
end
ns.RegisterEvent("SCREENSHOT_SUCCEEDED", function() shotDone(true) end)
ns.RegisterEvent("SCREENSHOT_FAILED", function() shotDone(false) end)

local MARK_W = 360
local M

local function backToReport()
	M:Hide()
	compose()
	F:Show()
	F:Raise()
end

local function markHere()
	local lines = ns.WhereLines()
	if not lines then
		M.Note:SetText(L["No position here: the game gives none in instances and on some maps."])
		return
	end
	F.spot = lines
	backToReport()
end

local function buildMark()
	M = CreateFrame("Frame", "NolvusMark", UIParent)
	M:SetFrameStrata("DIALOG")
	M:SetToplevel(true)
	M:SetClampedToScreen(true)
	M:EnableMouse(true)
	M:SetMovable(true)
	M:RegisterForDrag("LeftButton")
	M:SetScript("OnDragStart", M.StartMoving)
	M:SetScript("OnDragStop", M.StopMovingOrSizing)
	M:SetWidth(MARK_W)
	M:SetPoint("TOP", UIParent, "TOP", 0, -120)
	M:Hide()
	Theme.Skin(M, "window")
	W.Rim(M, { width = MARK_W * 0.7 })
	M.Title = W.Text(M, "heading", "text")
	M.Title:SetPoint("TOPLEFT", M, "TOPLEFT", PAD, -PAD)
	M.Title:SetText(L["Mark the right spot"])
	M.Note = W.Text(M, "note", "textDim")
	M.Note:SetPoint("TOPLEFT", M.Title, "BOTTOMLEFT", 0, -6)
	M.Note:SetWidth(MARK_W - PAD * 2)
	M.Note:SetJustifyH("LEFT")
	M.Note:SetWordWrap(true)
	M.Here = W.Button(M, L["Mark here"], markHere, { primary = true })
	M.Here:SetPoint("TOPLEFT", M.Note, "BOTTOMLEFT", 0, -12)
	M.Cancel = W.Button(M, L["Cancel"], backToReport)
	M.Cancel:SetPoint("LEFT", M.Here, "RIGHT", 8, 0)
	if ns.Gamepad and ns.Gamepad.Register then ns.Gamepad.Register(M, { back = backToReport }) end
end

local function startMark()
	if not M then buildMark() end
	M.Note:SetText(L["Walk to where the step should have sent you: the NPC, the object or the mobs as you found them. Then press Mark here. Your report is kept while you walk."])
	M:SetHeight(floor(PAD + M.Title:GetStringHeight() + 6 + M.Note:GetStringHeight() + 12 + M.Here:GetHeight() + PAD + 0.5))
	F:Hide()
	M:Show()
	M:Raise()
end

local function textArea()
	local e = CreateFrame("EditBox", nil, F)
	e:SetAutoFocus(false)
	e:SetMultiLine(true)
	e:SetMaxLetters(R.DESC_MAX)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetWidth(BOX_W)
	e:SetHeight(DESC_LINES * 16 + 16)
	e:SetTextInsets(10, 10, 8, 8)
	Theme.Skin(e, "editbox")
	e.Placeholder = W.Text(e, "label", "textMuted")
	e.Placeholder:SetPoint("TOPLEFT", e, "TOPLEFT", 10, -8)
	e.Placeholder:SetWidth(BOX_W - 20)
	e.Placeholder:SetJustifyH("LEFT")
	e.Placeholder:SetWordWrap(true)
	e.Placeholder:SetText(L["What the guide said, and what you found in the game."])
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self)
		self.Placeholder:SetShown((self:GetText() or "") == "")
		if F.details then compose() end
	end)
	return e
end

local function build()
	F = CreateFrame("Frame", "NolvusReport", UIParent)
	F.psDarkTips = true
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:SetWidth(WIDTH)
	F:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	F:Hide()
	Theme.Skin(F, "window")

	local head = CreateFrame("Frame", nil, F)
	head:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	head:SetHeight(HEAD_H)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() F:StartMoving() end)
	head:SetScript("OnDragStop", function() F:StopMovingOrSizing() end)
	F.Band = Theme.Band(head, "BACKGROUND", -5)
	F.Band:SetAllPoints(head)
	F.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, HEAD_H))
	W.Haze(head, { width = WIDTH * 0.9, height = HEAD_H })
	W.Rim(F, { width = WIDTH * 0.7 })
	F.Close = W.IconButton(head, "close", 28, L["Close"], function() F:Hide() end, 14)
	F.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -14)
	F.Title = W.Text(head, "title", "text")
	F.Title:SetPoint("LEFT", head, "LEFT", PAD, 0)
	F.Title:SetPoint("RIGHT", F.Close, "LEFT", -8, 0)
	F.Title:SetJustifyH("LEFT")
	F.Title:SetWordWrap(false)
	F.Title:SetText(L["Report a problem"])

	F.Context = W.Text(F, "note", "textDim")
	F.Context:SetWidth(BOX_W)
	F.Context:SetJustifyH("LEFT")
	F.Context:SetWordWrap(false)

	F.DescLabel = W.Text(F, "label", "text")
	F.DescLabel:SetText(L["What went wrong?"])
	F.Desc = textArea()
	F.SpotNote = W.Text(F, "note", "textDim")
	F.SpotNote:SetWidth(BOX_W)
	F.SpotNote:SetJustifyH("LEFT")
	F.SpotNote:SetWordWrap(true)
	F.Mark = W.Button(F, L["Mark the right spot"], startMark)
	F.Clear = W.Button(F, L["Clear mark"], function()
		F.spot = nil
		compose()
	end)
	F.Clear:Hide()

	F.Rule = W.Divider(F)
	F.Rule:SetWidth(BOX_W)
	F.ErrNote = W.Text(F, "note", "accent")
	F.ErrNote:SetWidth(BOX_W)
	F.ErrNote:SetJustifyH("LEFT")
	F.ErrNote:SetWordWrap(true)
	F.Kinds = {}
	for _, k in ipairs(KINDS) do F.Kinds[k] = W.Button(F, KIND_NAME[k], function() pickKind(k); compose() end) end
	F.shots = {}
	F.Shot = W.Button(F, L["Take screenshot"], takeShot)
	F.ShotNote = W.Text(F, "note", "textDim")
	F.Submit = W.Button(F, L["Submit"], submit, { primary = true })
	if F.Submit.SetMotionScriptsWhileDisabled then F.Submit:SetMotionScriptsWhileDisabled(true) end
	F.Status = W.Text(F, "note", "textDim")
	F.Status:SetJustifyH("LEFT")
	F.Status:SetWordWrap(true)
	F.kind = "bug"

	F:SetScript("OnShow", function(self) Anim.To(self, "alpha", 0, 1, Anim.FAST, "out") end)
	ns.CloseOnEscape("NolvusReport")
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(F, {
			initial = function(rows)
				for _, want in ipairs({ F.Submit, F.Mark }) do
					for i, w in ipairs(rows) do if w == want then return i end end
				end
			end,
		})
	end
end

function UI.ShowReport(kind)
	if M and M:IsShown() then
		backToReport()
		F.Desc:SetFocus()
		return
	end
	if not F then build() end
	F.details = R.Details()
	if F.details.key ~= F.key then
		F.Desc:SetText("")
		F.spot = nil
	end
	if M then M:Hide() end
	F.key = F.details.key
	F.Desc.Placeholder:SetShown((F.Desc:GetText() or "") == "")
	F.Context:SetText(F.details.context)
	pickKind(kind or F.kind)
	F.Status:SetText(DETAILED[F.kind] and L["Your step, quest log, settings, log, addons and version are added for you."] or L["Your character and Nolvus version are added for you."])
	compose()
	F:Show()
	F:Raise()
	F.Desc:SetFocus()
end

function UI.ShowDiscord()
	UI.ShowCopy(L["Nolvus Guides on Discord"], ns.LinkOrNote(ns.DiscordURL), {
		icon = "discord", iconColor = "discord",
		hint = L["Report problems, ask for help and hear about new guides first. The invite is selected for you: copy it with Ctrl+C (Cmd+C on a Mac) and open it in your browser."],
	})
end

function R.SidebarLink(f)
	if rawget(f, "Discord") or not rawget(f, "Sidebar") then return end
	local b = W.IconButton(f.Sidebar, "discord", 28, nil, function() UI.ShowDiscord() end, 20)
	W.Color(b.Icon, "discord")
	b:SetScript("OnEnter", function(self)
		W.Tooltip(self, "ANCHOR_RIGHT", L["Nolvus Guides on Discord"], { L["Report problems, ask for help and hear about new guides first."] })
	end)
	b:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	f.Discord = b
	if rawget(f, "Dock") and W.PlaceDock then
		W.PlaceDock(f)
	else
		b:SetPoint("RIGHT", f.Sidebar, "BOTTOMRIGHT", -(W.SHELL.side - 6), W.SHELL.foot + 7)
	end
end

ns.On("SHOW_REPORT", function() UI.ShowReport() end)
ns.On("SHOW_DISCORD", function() UI.ShowDiscord() end)
