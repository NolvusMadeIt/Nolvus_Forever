
























local ADDON, ns = (...), NolvusQuests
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
local LEFT_OUT_MAX = 5
local ERRORS_MAX = 3
local SEP = " \194\183 "
local UI_SEP = "  \194\183  "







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



local function length(s)
	local _, chars = s:gsub("[^\128-\191]", "")
	local _, astral = s:gsub("[\240-\247]", "")
	return chars + astral
end



local function where(map, x, y, f)
	if not (map and x and y) then return nil end
	return ("map %d @%.2f,%.2f%s"):format(map, x, y, f == "e" and "" or " live")
end

local MARK = { done = "[x]", skipped = "[-]", na = "[n/a]" }


local CURRENT, ARROW = "[>]", "[\226\134\146]"




local function goalLine(gv, raw, mark, wp)
	local text = gv.text
	if type(text) ~= "string" or text == "" then text = (gv.verb or "") .. " " .. tostring(gv.subject or "") end
	local head = (mark or MARK[gv.status] or "[ ]") .. " " .. plain(text):match("^%s*(.-)%s*$")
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



local function nolvusquestsVersion()
	local U = ns.Update
	return tostring(ns.version or "dev") .. (ns.stage and (" " .. ns.stage) or "") .. (U and U.Outdated() or "")
end

local function versions()
	local v, build = "?", "?"
	if GetBuildInfo then
		local a, b = GetBuildInfo()
		v, build = tostring(a or "?"), tostring(b or "?")
	end
	return cut((L["Nolvus %s"]):format(nolvusquestsVersion()) .. SEP .. (L["client %s (%s)"]):format(v, build) .. SEP .. (GetLocale and GetLocale() or "?"))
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



local function add(d, kind, line)
	if not line then return end
	local n = #d.lines + 1
	d.lines[n], d.kinds[n] = line, kind
end

local function guideLines(d, on)
	local out, E, guide, index, view = d.lines, ns.Engine, on.guide, on.index, on.view
	if not guide then
		add(d, "guide", L["Guide: none open"])
		return
	end
	local G = ns.Guides
	local pack = guide.pack and G and G.Pack and G.Pack(guide.pack)
	local line = (L["Guide: %s (%s)"]):format(on.title, plain(tostring(guide.id)))
	if pack then line = line .. SEP .. (L["pack %s"]):format(plain(pack.title or pack.id) .. (pack.version and (" " .. plain(pack.version)) or "")) end
	add(d, "guide", cut(line))


	if guide.fromBase then
		add(d, "planned", cut("[planned: " .. (guide.feeders or 0) .. " feeder steps, ~" .. floor((guide.feedCost or 0) / 60 + 0.5) .. " min]"))
		local hidden = {}
		for q, h in pairs(guide.hidden or {}) do hidden[#hidden + 1] = { q = q, h = h } end
		table.sort(hidden, function(a, b) return a.q < b.q end)
		for i, e in ipairs(hidden) do
			if i > 8 then
				add(d, "planned", "[hidden: " .. (#hidden - 8) .. " more]")
				break
			end
			local h = e.h
			local Q = ns.QuestDB
			local need = h.needTitle or (Q and Q.GetQuestTitle and Q.GetQuestTitle(h.need)) or ("#" .. tostring(h.need))
			add(d, "planned", (plain(h.title or ("#" .. e.q)) .. " [hidden: needs " .. plain(need) .. (h.from and (" from " .. plain(h.from)) or "") .. "]"))
		end
	end
	if not view then
		add(d, "step", L["Step: none, the guide is complete"])
		return
	end

	local step = (L["Step %d of %d (guide step %d): %s"]):format(on.number, on.total, index, plain(view.title or ""))
	if view.skipped then step = step .. SEP .. L["skipped"] end

	local raw = guide.steps and guide.steps[index]
	if raw and raw.feeder then
		step = step .. SEP .. "[feeder from " .. plain(tostring(raw.feeder)) .. " step " .. tostring(raw.feederStep) .. "]"
	end
	local live = E.GetLiveStep and E.GetLiveStep()
	if live and live ~= index then
		step = step .. SEP .. (L["the guide is at step %d"]):format(UI.StepNo(live))
	elseif E.GetLiveStep and not live then
		step = step .. SEP .. L["the guide is complete"]
	end
	add(d, "step", cut(step))
	local wp = E.GetWaypoint and E.GetWaypoint()


	local picked = wp and wp.stepIndex == index and wp.goalIndex ~= view.current and wp.goalIndex or nil
	local raws = guide.steps and guide.steps[index] and guide.steps[index].goals or {}
	local goals = view.goals or {}
	local shown = min(#goals, GOALS_MAX)
	d.goals = { first = #out + 1, last = #out + shown, more = #goals - shown }
	for g = 1, shown do
		if view.current == g then d.goals.current = #out + 1 end
		if picked == g then d.goals.arrow = #out + 1 end
		local mark = (view.current == g and CURRENT) or (picked == g and ARROW) or nil
		add(d, "goal", goalLine(goals[g], raws[g], mark, wp))
	end
	if d.goals.more > 0 then add(d, "more", (L["... %d more goals"]):format(d.goals.more)) end


	local outList = E.LeftOutHere and E.LeftOutHere(index) or {}
	for i, o in ipairs(outList) do
		if i > LEFT_OUT_MAX then
			add(d, "leftout", (L["Left out here: %d more"]):format(#outList - LEFT_OUT_MAX))
			break
		end
		add(d, "leftout", cut((L["Left out here: %s"]):format(plain(o.title) .. " (" .. o.quest .. ")" .. SEP .. plain(o.text))))
	end
end

local function arrowLine()
	local N = ns.Nav
	local t = N and N.GetTarget and N.GetTarget()
	if not t then return L["Arrow: none"] end
	local line = (L["Arrow: %s"]):format(plain(t.label or "?"))
	local d = N.GetDistance and N.GetDistance()


	if d then line = line .. SEP .. ("%d yd"):format(floor(d + 0.5)) end
	local own = N.IsOverride and N.IsOverride()

	if own or (N.IsHeld and N.IsHeld()) then
		if own then line = line .. SEP .. L["your own waypoint"] end
		local pos = where(t.map, t.x, t.y, t.f)
		if pos then line = line .. (own and " " or SEP) .. pos end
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
	local line = (L["Where: %s"]):format(place) .. SEP .. (where(map, x, y) or L["no position"])
	local W = ns.Nav and ns.Nav.walk
	local pc, px, py
	if W and W.Floor and C and C.GetPlayerWorldPosition then pc, px, py = C.GetPlayerWorldPosition() end
	local z = pc and W.Floor(pc, px, py)
	if type(z) == "number" then line = line .. SEP .. ("z %d"):format(floor(z + 0.5)) end
	if C and C.GetPlayerUnitPosition then C.GetPlayerUnitPosition() end
	local height = C and C.PlayerHeight and C.PlayerHeight()
	if height then line = line .. SEP .. "height " .. height end
	return cut(line)
end








local function routesLine()
	local style = ns.Get("nav.routeStyle")
	local parts = { (style == "fastest" or style == "roads") and style or "balanced" }
	if ns.Get("nav.navRouting") == false then parts[#parts + 1] = "real paths off" end
	if ns.Get("nav.travel") == false then parts[#parts + 1] = "travel planner off" end
	local N = ns.Nav
	if N and N.HandedOff and N.HandedOff() then parts[#parts + 1] = "handed to Shortest Path Forever" end

	local paused = ns.Paused and ns.Paused()
	if paused then parts[#parts + 1] = "paused " .. paused end
	return cut((L["Routes: %s"]):format(table.concat(parts, SEP)))
end







local function travelLine()
	local N = ns.Nav
	local legs, ci
	if N and N.GetRoute then legs, ci = N.GetRoute() end
	if not legs then return nil end
	local parts = {}
	for i = ci or 1, #legs do
		local leg = legs[i]
		local s = floor((leg.seconds or 0) + 0.5)
		parts[#parts + 1] = ("%s %d:%02d%s"):format(plain(leg.label or leg.kind or "?"), floor(s / 60), s % 60, leg.maybe and " (assumed)" or "")
	end

	local hint = N.FlightHint and N.FlightHint()
	if hint then parts[#parts + 1] = ("faster with the flight path at %s"):format(plain(hint.name or "?")) end
	return cut((L["Travel: %s"]):format(table.concat(parts, SEP)), 300)
end




local function walkedLine()
	local N, C = ns.Nav, ns.Compat
	local W, T = N and N.walk, N and N.travel
	local gaps = W and W.WalkedGaps and W.WalkedGaps()
	if not (gaps and #gaps > 0) then return nil end
	local parts = {}
	for i, g in ipairs(gaps) do
		local zone = T and T.ZoneOf and T.ZoneOf(nil, g.c, g.x, g.y)
		local x, y
		if zone and C and C.WorldToMap then x, y = C.WorldToMap(g.c, g.x, g.y, zone) end
		parts[i] = (where(zone, x, y) or ("continent %d %.0f,%.0f"):format(g.c, g.x, g.y)) .. (" (%d steps)"):format(g.n)
	end
	return cut("Walked where the map says blocked: " .. table.concat(parts, SEP))
end









local function flightsLine()
	local N, C = ns.Nav, ns.Compat
	if not (N and N.GetKnownTaxiNodes and N.GetTaxiNode and C and C.GetPlayerWorldPosition) then return nil end
	local c = C.GetPlayerWorldPosition()
	if c == nil then return nil end
	local names = {}
	for id in pairs(N.GetKnownTaxiNodes() or {}) do
		local node = N.GetTaxiNode(id)
		if node and node.c == c then names[#names + 1] = plain(node.name or tostring(id)) end
	end
	table.sort(names)
	local seen = N.GetTaxiSeen and (N.GetTaxiSeen() or {})[c] and "flight map opened here" or "no flight map opened here yet"
	return cut(("Flight paths: %d known here%s%s"):format(#names, SEP, seen) .. (#names > 0 and (SEP .. table.concat(names, ", ")) or ""), 400)
end







local function whileHereLine()
	local E = ns.Engine
	local st = E and E.WhileHereState and E.WhileHereState()
	if not st then return nil end
	local function step(s)


		if type(s) == "number" and s < 1 then return s == -4 and "sell or repair" or s == -3 and "gathering spot" or "flight path" end
		return ("step %s (guide %d)"):format(tostring((E.StepNumber(s))), s)
	end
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
	parts[#parts + 1] = st.turnins and ("hand-ins %d s"):format(st.turnins) or "hand-ins off"
	parts[#parts + 1] = ("%d candidates"):format(st.candidates)
	if not st.shown then
		local n = st.nearest
		local why = st.why or "?"
		parts[#parts + 1] = n and ("nearest quest %s, %s, %d yd%s%s: %s"):format(tostring(n.quest), step(n.step), n.yards,
			n.detour and (", %d s out of the way"):format(n.detour) or "", n.seen and ", its mob in sight" or "", why) or why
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
		if type(name) == "string" and not name:find("^Nolvus") and loaded(name) then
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








local function errorLines(d)
	local list, seen = {}, {}
	local function caught(msg, count, seq)
		msg = tostring(msg):match("^[^\n]*"):gsub("^Interface[/\\]AddOns[/\\]", "")
		if seen[msg] then return end
		seen[msg] = true
		list[#list + 1] = { text = msg, count = count or 1, seq = seq or math.huge }
	end
	for _, e in ipairs(ns.Errors and ns.Errors() or {}) do caught(e.msg, e.count, e.seq) end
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
				if type(e) == "table" and type(e.message) == "string" and e.message:find("AddOns[/\\]Nolvus")
					and (session == nil or e.session == session) then
					caught(e.message, e.counter)
				end
			end
		end
	end
	if #list == 0 then
		add(d, "errors", L["Errors: none"])
		return
	end

	for i = 1, #list do list[i].i = i end
	table.sort(list, function(a, b)
		if a.seq ~= b.seq then return a.seq < b.seq end
		return a.i < b.i
	end)
	add(d, "errors", L["Errors:"])
	for i = max(1, #list - ERRORS_MAX + 1), #list do
		add(d, "error", cut(("  %dx %s"):format(list[i].count, list[i].text)))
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

































R.SETTINGS_MAX = 600
R.SETTINGS_PREFIX = "!NCR1!"


local TO = "->"




local RANK_SECTION = { behavior = 1, routePlan = 1, nav = 2, dungeons = 3, party = 3, gear = 5, qol = 6 }
local RANK_KEY = {}
for rank, keys in ipairs({
	{ "qol.stepGossip", "qol.skipGossip", "qol.stepInteract", "qol.autoBind", "qol.flightAutoOpen", "qol.flightAutoTake",
		"qol.buyGoals", "qol.restock", "qol.rewardAutoPick", "qol.rewardEquip", "qol.instantQuestText" },
	{},
	{ "qol.questDB", "qol.availableQuests", "qol.lowLevelQuests", "qol.questLevelWindow", "qol.turnInMarkers",
		"qol.mapObjectives", "qol.minimapObjectives", "qol.objectiveSpots", "qol.questTooltips", "qol.questSellWarning",
		"qol.questBagMarks", "qol.questLevels", "qol.questTimerAlerts", "qol.instanceTrack", "qol.hideQuestTracker",
		"qol.guideHighlight", "qol.guideDim", "qol.nameplateIcons", "ui.newInForever" },
	{ "qol.targetButton", "qol.targetPlate", "qol.targetAnnounce", "qol.guideNameTarget", "qol.markTarget", "qol.pingTarget",
		"qol.markMob", "qol.markNpc", "qol.itemButton", "qol.questLoot", "qol.bagGlow", "qol.rareButton", "qol.hearthButton" },
	{ "qol.wearOffer", "qol.rewardHighlight" },
}) do
	for _, k in ipairs(keys) do RANK_KEY[k] = rank end
end

local function rankOf(path)
	return RANK_KEY[path] or RANK_SECTION[path:match("^[^.]+")] or 7
end







local LOOK_SECTIONS = { guideWindow = true, toasts = true, trackers = true, buttons = true, movers = true }
local LOOK_ENDS = { "pos$", "point$", "colou?r$", "size$", "scale$", "width$", "height$", "spacing$", "padding$",
	"alpha$", "opacity$", "strength$", "font$", "outline$", "shadow$", "backing$", "icon$" }
local LOOK_UNDER = { "^ui%.colors%.", "^ui%.skinVariants%.", "^nav%.sparkle" }
local LOOK_KEYS = {}
for _, k in ipairs({ "ui.skin", "ui.scheme", "ui.style", "ui.accent", "ui.brightness", "ui.band", "ui.haze", "ui.rim",
	"ui.border", "ui.borderAccent", "ui.matchAccent", "ui.classAccent", "ui.matchFont", "ui.animSpeed", "ui.reduceMotion",
	"ui.compact", "ui.growUp", "ui.barsBottom", "ui.barShown", "ui.launcherBack", "ui.notesOpen", "ui.upcomingOpen",
	"ui.pickerCollapsed", "nav.arrowStyle", "nav.lineStyle", "nav.mapIcons", "nav.arrowTurn", "nav.arrowNoTarget",
	"nav.arrowLabelLines", "nav.arrowNearRange", "nav.arrowGlow", "nav.arrowPulse", "nav.targetGlow", "nav.targetPulse",
	"nav.pulseSeconds", "nav.stepFadeTo", "nav.stepColorMode", "nav.routeChevrons", "nav.flightDash", "nav.drawIn",
	"nav.walkedFade", "nav.minimapArrowFade", "nav.journeyOpen", "maps.minimapButtonAngle", "qol.buttonTextSide",
	"qol.nameplateIconSide" }) do
	LOOK_KEYS[k] = true
end

local function lastName(path) return (path:match("([^.]+)$") or path):lower() end

local function isLook(path)
	if LOOK_KEYS[path] or LOOK_SECTIONS[path:match("^[^.]+")] then return true end
	for _, p in ipairs(LOOK_UNDER) do
		if path:find(p) then return true end
	end
	local name = lastName(path)
	for _, e in ipairs(LOOK_ENDS) do
		if name:find(e) then return true end
	end
	return false
end


local function isPlace(path, v)
	local name = lastName(path)
	return type(v) == "table" and (name:find("pos$") or name:find("point$")) ~= nil
end


local function isColour(v)
	if type(v) ~= "table" then return false end
	local n, count = #v, 0
	for _ in pairs(v) do count = count + 1 end
	if (n ~= 3 and n ~= 4) or count ~= n then return false end
	for i = 1, n do
		if type(v[i]) ~= "number" or v[i] < 0 or v[i] > 1 then return false end
	end
	return true
end

local function same(a, b)
	if type(a) == "table" and type(b) == "table" then
		for k, v in pairs(a) do
			if not same(v, b[k]) then return false end
		end
		for k in pairs(b) do
			if a[k] == nil then return false end
		end
		return true
	end
	return a == b
end

local function number(v)
	if v ~= v or v == math.huge or v == -math.huge then return "?" end
	if v == floor(v) and v > -1e9 and v < 1e9 then return ("%d"):format(v) end
	local s = ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "")
	return s == "-0" and "0" or s
end





local function valueText(v, inner)
	local t = type(v)
	if t == "boolean" then return v and "on" or "off" end
	if t == "number" then return number(v) end
	if t == "string" then return cut((v:gsub("[^%w%._%-%+/#:,]", "_")), 24) end
	if t ~= "table" then return "none" end
	if isColour(v) then
		local s = ("#%02x%02x%02x"):format(floor(v[1] * 255 + 0.5), floor(v[2] * 255 + 0.5), floor(v[3] * 255 + 0.5))
		if v[4] and v[4] < 1 then s = s .. ("%02x"):format(floor(v[4] * 255 + 0.5)) end
		return s
	end
	local parts = {}
	if not inner then
		if v[1] ~= nil then
			for i = 1, #v do parts[i] = valueText(v[i], true) end
		elseif v.x ~= nil and v.y ~= nil then
			for _, k in ipairs({ "point", "relPoint", "x", "y" }) do
				if v[k] ~= nil then parts[#parts + 1] = valueText(v[k], true) end
			end
		end
	end
	if #parts > 0 then return table.concat(parts, ",") end
	local n = 0
	for _ in pairs(v) do n = n + 1 end
	return "{" .. n .. "}"
end


local function settingText(e)
	local key = e.path:gsub("[^%w%._%-]", "_")
	if type(e.v) == "boolean" and type(e.d) == "boolean" then return key .. "=" .. valueText(e.v) end
	return key .. "=" .. valueText(e.d) .. TO .. valueText(e.v)
end






local function changedSettings()
	local out = {}
	local function walk(prefix, t, depth)
		for k, v in pairs(t) do
			if type(k) == "string" or type(k) == "number" then
				local path = prefix .. "." .. tostring(k)
				local d = ns.GetDefault(path)
				if type(v) == "table" and type(d) == "table" and not isColour(d) and depth < 4 then
					walk(path, v, depth + 1)
				elseif not same(v, d) and (d ~= nil or isLook(path)) then
					out[#out + 1] = { path = path, v = v, d = d }
				end
			end
		end
	end
	local db = ns.DB and ns.DB()
	local settings = type(db) == "table" and db.settings
	if type(settings) == "table" then
		for section, t in pairs(settings) do
			if type(section) == "string" and type(t) == "table" then walk(section, t, 1) end
		end
	end
	return out
end




local function profileName(P)
	local name = P.Active()
	if name == P.DEFAULT then return "Default" end
	local low, names = name:lower(), {}
	if UnitName then names[#names + 1] = UnitName("player") end
	names[#names + 1] = ns.Compat.RealmName()
	local db = ns.DB()
	local alts = type(db.alts) == "table" and type(db.alts.chars) == "table" and db.alts.chars or {}
	for key, e in pairs(alts) do
		if type(key) == "string" then
			for part in key:gmatch("[^%-]+") do names[#names + 1] = part end
		end
		if type(e) == "table" then
			names[#names + 1] = e.name
			names[#names + 1] = e.realm
		end
	end
	for _, n in ipairs(names) do
		if type(n) == "string" and #n >= 2 and low:find(n:lower(), 1, true) then return "custom" end
	end
	return cut(oneLine(plain(name)):gsub(SEP, " "), 24)
end



local function settingsHead(n)
	local P, parts = ns.Profiles, {}
	if P and P.Active and P.Source and (n > 0 or P.Active() ~= P.DEFAULT or P.Source() ~= "account") then
		parts[1] = ("profile %s (%s)"):format(profileName(P), P.Source())
	end
	parts[#parts + 1] = n == 0 and "all defaults" or ("%d changed"):format(n)
	return L["Settings: %s"]:format(table.concat(parts, SEP))
end



local PICKS = { { "ui.skin", "skin" }, { "ui.scheme", "scheme" }, { "ui.style", "style" }, { "ui.font", "font" }, { "ui.scale", "scale" } }

local function looksLine(looks)
	local by, picked, named, places, other = {}, {}, {}, 0, 0
	for _, e in ipairs(looks) do by[e.path] = e end
	for _, p in ipairs(PICKS) do
		local e = by[p[1]]
		if e then
			picked[#picked + 1] = p[2] .. "=" .. valueText(e.v)
			named[p[1]] = true
		end
	end
	for _, e in ipairs(looks) do
		if isPlace(e.path, e.v) then
			places = places + 1
		elseif not named[e.path] then
			other = other + 1
		end
	end
	local parts = {}
	if #picked > 0 then parts[1] = table.concat(picked, " ") end
	if places > 0 then parts[#parts + 1] = ("%d position%s moved"):format(places, places == 1 and "" or "s") end
	if other > 0 then parts[#parts + 1] = ("%d other look%s"):format(other, other == 1 and "" or "s") end
	return "looks: " .. table.concat(parts, SEP)
end



local function settingsSection(d)
	local list, looks = {}, {}
	for _, e in ipairs(changedSettings()) do
		e.text = settingText(e)
		if isLook(e.path) then
			looks[#looks + 1] = e
		else
			e.rank = rankOf(e.path)
			list[#list + 1] = e
		end
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.path < b.path
	end)
	table.sort(looks, function(a, b) return a.path < b.path end)
	local head = settingsHead(#list + #looks)
	add(d, "settings", head)
	local s = { head = #d.lines, at = #d.lines, counts = {}, more = 0 }
	d.settings = s
	if #list + #looks == 0 then return end

	local all = {}
	for i, e in ipairs(list) do all[i] = e.text end
	for _, e in ipairs(looks) do all[#all + 1] = e.text end
	local Import = ns.Import
	s.hash = Import and Import.Adler32 and Import.Adler32(table.concat(all, "\n")) or "?"
	local look = #looks > 0 and looksLine(looks) or nil
	local fixed = length(head) + 1 + (look and length(look) + 1 or 0)
	local function more(n) return ("+%d more #%s"):format(n, s.hash) end

	local total = fixed
	for _, e in ipairs(list) do total = total + length(e.text) + 1 end
	local shown = #list
	if total > R.SETTINGS_MAX then
		local room, used = R.SETTINGS_MAX - fixed - length(more(#list)) - 1, 0
		shown = 0
		for i, e in ipairs(list) do
			used = used + length(e.text) + 1
			if used > room then break end
			shown = i
		end
	end
	s.more = #list - shown
	local line, count = nil, 0
	local function flush()
		if not line then return end
		add(d, "settinglist", line)
		s.counts[#d.lines] = count
	end
	for i = 1, shown do
		local t = list[i].text
		if line and length(line) + 1 + length(t) <= LINE_MAX then
			line, count = line .. " " .. t, count + 1
		else
			flush()
			line, count = t, 1
		end
	end
	flush()
	if look then add(d, "settinglooks", look) end
	s.at = #d.lines
	if s.more > 0 then
		add(d, "settingmore", more(s.more))


		if Import and Import.Envelope then
			add(d, "settingcode", Import.Envelope(R.SETTINGS_PREFIX, table.concat(all, "\n", shown + 1)))
		end
	end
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
	local d = { lines = {}, kinds = {}, context = context(on), names = otherAddons(), addons = otherAddons(true),
		key = tostring(on.guide and on.guide.id) .. ":" .. tostring(on.index) }
	add(d, "versions", versions())
	add(d, "character", who)
	guideLines(d, on)
	add(d, "arrow", arrowLine())
	add(d, "where", playerLine())
	add(d, "routes", routesLine())
	add(d, "travel", travelLine())
	add(d, "walked", walkedLine())
	add(d, "flights", flightsLine())
	add(d, "whilehere", whileHereLine())
	add(d, "packs", packsLine())
	add(d, "install", installLine())
	errorLines(d)
	add(d, "questlog", questLogLine())

	for i, line in ipairs(ns.Perf and ns.Perf.ReportLines() or {}) do
		add(d, i == 1 and "perfhead" or "perf", cut(line, LINE_MAX * 2))
	end
	settingsSection(d)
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










local function text(description, lines, spot, names, tail, note)
	local out = { bold(L["What went wrong:"], described(description)) }
	if spot then out[#out + 1] = bold(L["Right spot:"], cut(table.concat(spot, SEP))) end
	if names then out[#out + 1] = bold(L["Addons:"], names) end
	out[#out + 1] = "```"
	for _, line in ipairs(lines) do out[#out + 1] = line end
	if tail and #tail > 0 then
		out[#out + 1] = L["Log:"]
		for _, line in ipairs(tail) do out[#out + 1] = "> " .. line end
	end
	if note then out[#out + 1] = note end
	out[#out + 1] = "```"
	return table.concat(out, "\n")
end












local function cutOrder(details)
	local kinds, order = details.kinds, {}
	local function all(kind, from, to, step)
		local list = {}
		for i = 1, #details.lines do if kinds[i] == kind then list[#list + 1] = i end end
		from, to = from or 1, to or #list
		if from < 0 then from = #list + from + 1 end
		if to < 0 then to = #list + to + 1 end
		for j = from, to, step or 1 do order[#order + 1] = list[j] end
	end
	all("settingcode")
	local g = details.goals
	if g and g.last >= g.first then
		local live = g.current or g.first
		local keep = { [live] = true, [live + 1] = true, [live + 2] = true }
		if g.arrow then keep[g.arrow] = true end
		for i = g.last, live + 1, -1 do if not keep[i] then order[#order + 1] = i end end
		for i = g.first, live - 1 do if not keep[i] then order[#order + 1] = i end end
	end
	all("settinglooks")
	all("settinglist", -1, 1, -1)
	all("packs")
	all("questlog")
	all("error", 1, -2)
	all("perf", -1, 1, -1)
	all("planned", -1, 1, -1)
	all("leftout", -1, 1, -1)
	all("flights")
	all("whilehere")
	all("travel")
	all("install")
	all("routes")
	all("perfhead")
	all("settings")
	all("error", -1, -1)
	return order
end





local function keptLines(details, gone)
	local g, s, out, goals, more = details.goals, details.settings, {}, 0, 0
	if g then
		for i = g.first, g.last do if gone[i] then goals = goals + 1 end end
	end
	if s then
		more = s.more
		for i, n in pairs(s.counts) do if gone[i] then more = more + n end end
	end
	for i, line in ipairs(details.lines) do
		local kind = details.kinds[i]
		if not gone[i] and kind ~= "settingmore" and not (goals > 0 and kind == "more") then out[#out + 1] = line end
		if goals > 0 and i == g.last then out[#out + 1] = (L["... %d more goals"]):format(goals + g.more) end
		if s and i == s.at and more > 0 and not gone[s.head] then out[#out + 1] = ("+%d more #%s"):format(more, s.hash) end
	end
	return out
end





local function fitted(description, details, spot, names, tail, note, fits)
	local lines, n, cutAny = details.lines, names and #names or 0, false
	local function build()
		return text(description, lines, spot, n > 0 and cut(names, n) or nil, tail, cutAny and note or nil)
	end
	local report = build()
	while not fits(report) and tail and #tail > 0 do
		table.remove(tail, 1)
		cutAny = true
		report = build()
	end
	while not fits(report) and n > 0 do
		n = n - (length(report) - R.TEXT_MAX)

		if n < 20 then n = 0 end
		cutAny = true
		report = build()
	end
	local order, gone = cutOrder(details), {}
	for k = 1, #order do
		if fits(report) then break end
		gone[order[k]] = true
		cutAny = true
		lines = keptLines(details, gone)
		report = build()
	end
	return report
end





function R.Text(description, details, spot)
	local names = #details.names > 0 and table.concat(details.names, ", ") or nil
	local tail = {}
	for i, line in ipairs(details.tail or {}) do tail[i] = line end
	return fitted(description, details, spot, names, tail, L["(trimmed to fit Discord)"],
		function(report) return length(report) <= R.TEXT_MAX end)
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









local function bodyField(description, details, spot, room)
	local report = fitted(description, details, spot, nil, nil, "(trimmed to fit the link)",
		function(r) return #encode(r) <= room end)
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
		{ "version", nolvusquestsVersion() },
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
	local url = ns.IssueURL .. "?" .. table.concat(query, "&")
	local list = details.addons
	local reserve = #list > 0 and #"&addons=" + #encode(addonsHead(#list)) or 0
	url = url .. "&" .. body .. "=" .. bodyField(description, details, bodySpot, R.LINK_MAX - #url - #body - 2 - reserve)
	local addons = addonsField(list, R.LINK_MAX - #url - #"&addons=")
	if addons and addons ~= "" then url = url .. "&addons=" .. encode(addons) end
	return url
end





local WIDTH = 440
local PAD = 24
local HEAD_H = 56
local BOX_W = WIDTH - PAD * 2


local DESC_LINES, DESC_LINES_MAX, LINE_H = 3, 7, 16



local WINDOW_MAX, BOX_VIEW_MIN = 720, 96
local LOGO = 32
local TEXT_X = PAD + LOGO + 12

local F

local function put(obj, x, y)
	obj:ClearAllPoints()
	obj:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
end



local function showBox(on)
	F.BoxWell:SetShown(on)
	F.Box:SetShown(on)
	F.CopyHint:SetShown(on)
	F.SettingsNote:SetShown(not on)
end



local function sizeDesc()
	local e = F.Desc

	F.DescMeasure:SetText(((e:GetText() or ""):gsub("\n$", "\n ")))
	local textH = F.DescMeasure:GetStringHeight()
	local view = min(max(textH, DESC_LINES * LINE_H), DESC_LINES_MAX * LINE_H) + 16
	local content = max(view - 16, floor(textH + 0.5))
	F.DescWell:SetHeight(view)
	e:SetHeight(content)
	W.SetScrollContent(F.DescScroll, content, view - 16)
end


local function textH(fs) return floor(fs:GetStringHeight() + 0.5) end
local function frameH(f) return floor(f:GetHeight() + 0.5) end




local function settle(h, key)
	local was = F.psLayoutH
	if was and key == F.psLayoutKey and F.psLayoutStep and h - was == -F.psLayoutStep then
		if not F.psFlipNoted then
			F.psFlipNoted = true
			ns.Log(("Report window: a layout pass undid the last one (%+d); kept the first"):format(h - was))
		end
		return was
	end
	if key ~= F.psLayoutKey then F.psLayoutStep = nil end
	if was and h ~= was then F.psLayoutStep = h - was end
	F.psLayoutH, F.psLayoutKey = h, key
	return h
end






local function fit()
	local k = UIParent:GetEffectiveScale() / F:GetEffectiveScale()
	local sw, sh = UIParent:GetWidth() * k, UIParent:GetHeight() * k
	local w, h = F:GetWidth(), F:GetHeight()
	if not F.psLeft then F.psLeft, F.psTop = (sw - w) / 2, (sh + h) / 2 + 40 end
	local left = min(max(F.psLeft, 0), max(0, sw - w))
	local top = max(min(F.psTop, sh), min(sh, h))
	local px = Theme.PixelsPerUnit(F)
	left, top = floor(left * px + 0.5) / px, floor(top * px + 0.5) / px
	if F.psAtLeft == left and F.psAtTop == top and F:GetNumPoints() == 1 then return end
	F.psAtLeft, F.psAtTop = left, top
	F:ClearAllPoints()
	F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
end




local function layout()
	local y = HEAD_H + 12
	if F.Outdated:IsShown() then
		put(F.Outdated, PAD, y)
		y = y + textH(F.Outdated) + 12
	end
	put(F.Context, PAD, y)
	y = y + textH(F.Context) + 16
	put(F.DescLabel, PAD, y)
	y = y + textH(F.DescLabel) + 6
	put(F.DescWell, PAD, y)
	y = y + frameH(F.DescWell) + 12
	put(F.SpotNote, PAD, y)
	y = y + textH(F.SpotNote) + 8
	put(F.Mark, PAD, y)
	F.Clear:ClearAllPoints()
	F.Clear:SetPoint("LEFT", F.Mark, "RIGHT", 8, 0)
	y = y + frameH(F.Mark) + 16
	put(F.Rule, PAD, y)
	y = y + 1 + 16

	put(F.Logo, PAD - 2, y - 4)
	put(F.DiscordTitle, TEXT_X, y)
	y = y + textH(F.DiscordTitle) + 4
	put(F.DiscordNote, TEXT_X, y)
	y = y + textH(F.DiscordNote) + 10
	put(F.Copy, TEXT_X, y)
	F.Invite:ClearAllPoints()
	F.Invite:SetPoint("LEFT", F.Copy, "RIGHT", 8, 0)
	y = y + frameH(F.Copy)

	local bw = F.GitHub:GetWidth()
	F.GitHubNote:SetWidth(BOX_W - bw - 12)
	local nh, bh = textH(F.GitHubNote), frameH(F.GitHub)
	local row = max(nh, bh)
	local shown = F.BoxWell:IsShown()
	if shown then
		y = y + 12
		put(F.CopyHint, PAD, y)
		y = y + textH(F.CopyHint) + 6
		put(F.BoxWell, PAD, y)
		local content = frameH(F.Box)
		local view = min(content, max(BOX_VIEW_MIN, WINDOW_MAX - y - (16 + 1 + 12 + row + PAD)))
		F.BoxWell:SetHeight(view)
		W.SetScrollContent(F.BoxScroll, content, view)
		y = y + view
	else
		y = y + 10
		put(F.SettingsNote, TEXT_X, y)
		y = y + textH(F.SettingsNote)
	end
	y = y + 16
	put(F.GitHubRule, PAD, y)
	y = y + 1 + 12

	put(F.GitHubNote, PAD, y + floor((row - nh) / 2 + 0.5))
	put(F.GitHub, WIDTH - PAD - bw, y + floor((row - bh) / 2 + 0.5))
	y = y + row
	local key = table.concat({ tostring(shown), F.Outdated:IsShown() and F.Outdated:GetText() or "", F.Context:GetText() or "",
		F.SpotNote:GetText() or "", frameH(F.DescWell), frameH(F.Box) }, "\1")
	F:SetHeight(settle(y + PAD, key))
	fit()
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
	for _, b in ipairs({ F.Copy, F.GitHub }) do
		b:SetEnabled(ok)
		b:SetAlpha(ok and 1 or 0.5)
		b.psTip = not ok and L["Say what went wrong first."] or nil
		if ok then W.HideTooltip(b) end
	end
	if not ok then showBox(false) end
	return ok
end






local function compose()
	showSpot()
	gate()
	local report = R.Text(F.Desc:GetText(), F.details, F.spot)
	if W.SetCopyText(F.Box, report) then
		F.Measure:SetText(report)
		local _, breaks = report:gsub("\n", "")
		F.Box:SetHeight(floor(max(F.Measure:GetStringHeight(), (breaks + 1) * 12) + 16 + 0.5))
		W.ScrollTo(F.BoxScroll, 0)
	end
	layout()
end


local function copyReport()
	if not gate() then return end
	showBox(true)
	layout()
	W.SelectCopy(F.Box)
end

local function openGitHub()
	if not gate() then return end
	UI.ShowCopy(L["Open on GitHub"], R.IssueURL(F.Desc:GetText(), F.details, F.spot), {
		hint = L["The link is selected for you: copy it with Ctrl+C (Cmd+C on a Mac), paste it in your browser's address bar, check the form and press Create."],
	})
end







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
	M = CreateFrame("Frame", "NolvusQuestsMark", ns.UIParent)
	M:SetFrameStrata("DIALOG")
	M:SetToplevel(true)
	M:SetClampedToScreen(true)
	M:EnableMouse(true)
	M:SetMovable(true)
	ns.DragWindow(M, M)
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
	local well = CreateFrame("Frame", nil, F)
	well:SetWidth(BOX_W)
	well:SetHeight(DESC_LINES * LINE_H + 16)
	Theme.Skin(well, "editbox")
	F.DescWell = well
	local sf = W.Scroll(well)


	sf:SetPoint("TOPLEFT", well, "TOPLEFT", 0, -8)
	sf:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", 0, 8)
	F.DescScroll = sf


	local e = W.ScrollChild(sf, CreateFrame("EditBox", nil, sf))
	well:EnableMouse(true)
	well:SetScript("OnMouseUp", function() e:SetFocus() end)
	e:SetAutoFocus(false)
	e:SetMultiLine(true)
	e:SetMaxLetters(R.DESC_MAX)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetWidth(BOX_W)
	e:SetHeight(DESC_LINES * LINE_H)
	e:SetTextInsets(10, 10, 0, 0)
	e:EnableMouseWheel(true)
	e:SetScript("OnMouseWheel", function(_, delta) sf:GetScript("OnMouseWheel")(sf, delta) end)


	F.DescMeasure = W.Text(F, "label", "text")
	F.DescMeasure:SetWidth(BOX_W - 20)
	F.DescMeasure:SetJustifyH("LEFT")
	F.DescMeasure:SetWordWrap(true)
	F.DescMeasure:SetNonSpaceWrap(true)
	F.DescMeasure:Hide()
	e.Placeholder = W.Text(e, "label", "textMuted")
	e.Placeholder:SetPoint("TOPLEFT", e, "TOPLEFT", 10, 0)
	e.Placeholder:SetWidth(BOX_W - 20)
	e.Placeholder:SetJustifyH("LEFT")
	e.Placeholder:SetWordWrap(true)
	e.Placeholder:SetText(L["What the guide said, and what you found in the game."])
	e:SetScript("OnEditFocusGained", function() Theme.SetFocused(well, true) end)
	e:SetScript("OnEditFocusLost", function() Theme.SetFocused(well, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)


	local cursorX, cursorY, cursorH, cursorText
	e:SetScript("OnCursorChanged", function(self, x, y, _, h)




		local text = self:GetText()
		if x == cursorX and y == cursorY and h == cursorH and text == cursorText then return end
		local changed = text ~= cursorText
		cursorX, cursorY, cursorH, cursorText = x, y, h, text


		if changed then sizeDesc() end
		local view, at = sf.psView or sf:GetHeight(), sf:GetVerticalScroll()
		local top, bottom = -(y or 0), -(y or 0) + (h or LINE_H)
		if top < at then
			W.ScrollTo(sf, top)
		elseif bottom > at + view then
			W.ScrollTo(sf, bottom - view)
		end
	end)





	local handled
	e:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		if text == handled then return end
		handled = text
		self.Placeholder:SetShown(text == "")
		sizeDesc()
		if F.details then compose() end
	end)
	return e
end

local function build()
	F = CreateFrame("Frame", "NolvusQuestsReport", ns.UIParent)
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:SetWidth(WIDTH)

	F:Hide()
	Theme.Skin(F, "window")

	local head = CreateFrame("Frame", nil, F)
	head:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	head:SetHeight(HEAD_H)
	ns.DragWindow(head, F, { onStop = function(f) f.psLeft, f.psTop = f:GetLeft(), f:GetTop() end })
	F.Band = Theme.Band(head, "BACKGROUND", -5)
	F.Band:SetAllPoints(head)
	F.Band:SetTexCoord(Theme.BandCoords(WIDTH - 2, HEAD_H))

	W.Haze(head, { width = WIDTH * 0.9, height = HEAD_H })
	W.Rim(F, { width = WIDTH * 0.7 })
	F.Close = W.IconButton(head, "close", 28, L["Close"], function() F:Hide() end, 14)
	F.Close:SetPoint("TOPRIGHT", head, "TOPRIGHT", -12, -14)
	W.FrameClose(F, F.Close)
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

	F.Outdated = W.Text(F, "note", "warning")
	F.Outdated:SetWidth(BOX_W)
	F.Outdated:SetJustifyH("LEFT")
	F.Outdated:SetWordWrap(true)
	F.Outdated:Hide()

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




	F.BoxWell = CreateFrame("Frame", nil, F)
	F.BoxWell:SetWidth(BOX_W)
	F.BoxScroll = W.Scroll(F.BoxWell)
	F.BoxScroll:SetAllPoints(F.BoxWell)
	F.Box = W.ScrollChild(F.BoxScroll, W.CopyBox(F.BoxScroll, { lines = 2, well = F.BoxWell }))
	Theme.Font(F.Box, "small")
	F.Box:SetWidth(BOX_W)
	F.Box:SetScript("OnTabPressed", function() F.Desc:SetFocus() end)
	F.BoxWell:EnableMouse(true)
	F.BoxWell:SetScript("OnMouseUp", function() W.SelectCopy(F.Box) end)


	F.CopyHint = W.Text(F, "note", "success")
	F.CopyHint:SetWidth(BOX_W)
	F.CopyHint:SetJustifyH("LEFT")
	F.CopyHint:SetWordWrap(true)
	F.CopyHint:SetText(W.CopyHintText())



	F.SettingsNote = W.Text(F, "note", "textDim")
	F.SettingsNote:SetWidth(WIDTH - TEXT_X - PAD)
	F.SettingsNote:SetJustifyH("LEFT")
	F.SettingsNote:SetWordWrap(true)
	F.SettingsNote:SetText(L["The report lists the settings you changed and your profile's name: no character names, chat, account or realm."])
	showBox(false)




	F.Measure = W.Text(F, "small", "text")
	F.Measure:SetWidth(BOX_W - 20)
	F.Measure:SetJustifyH("LEFT")
	F.Measure:SetWordWrap(true)
	F.Measure:SetNonSpaceWrap(true)
	F.Measure:Hide()

	F.Rule = W.Divider(F)
	F.Rule:SetWidth(BOX_W)
	F.Logo = W.Tex(F, "ARTWORK", "discord", "discord")
	F.Logo:SetSize(LOGO, LOGO)
	F.DiscordTitle = W.Text(F, "heading", "text")
	F.DiscordTitle:SetText(L["Report it on Discord"])
	F.DiscordNote = W.Text(F, "note", "textDim")
	F.DiscordNote:SetWidth(WIDTH - TEXT_X - PAD)
	F.DiscordNote:SetJustifyH("LEFT")
	F.DiscordNote:SetWordWrap(true)
	F.DiscordNote:SetText(L["1. Press Copy report, then Ctrl+C (Cmd+C on a Mac).\n2. In the Nolvus Discord, open #bugs and press New Post. Not in it yet? Get the invite.\n3. Paste the report, give it a short title and post it. A bot files it for the developers and tells you in your thread when it's fixed."])
	F.Copy = W.Button(F, L["Copy report"], copyReport, { primary = true })



	F.Invite = W.Button(F, L["Get the invite"], function() UI.ShowDiscord() end)



	F.GitHubRule = W.Divider(F)
	F.GitHubRule:SetWidth(BOX_W)
	F.GitHubNote = W.Text(F, "note", "textDim")
	F.GitHubNote:SetJustifyH("LEFT")
	F.GitHubNote:SetWordWrap(true)
	F.GitHubNote:SetText(L["Have a GitHub account? Open the issue there with everything filled in."])
	F.GitHub = W.Button(F, L["Open on GitHub"], openGitHub)

	for _, b in ipairs({ F.Copy, F.GitHub }) do
		if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
	end

	F:SetScript("OnShow", function(self) Anim.To(self, "alpha", 0, 1, Anim.FAST, "out") end)
	ns.CloseOnEscape("NolvusQuestsReport")

	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(F, {
			initial = function(rows)


				for _, want in ipairs({ F.Copy, F.Mark }) do
					for i, w in ipairs(rows) do if w == want then return i end end
				end
			end,
		})
	end
end



function UI.ShowReport()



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
	local note = ns.Update and ns.Update.ReportNote()
	F.Outdated:SetText(note or "")
	F.Outdated:SetShown(note ~= nil)
	showBox(false)
	compose()
	F:Show()
	F:Raise()
	F.Desc:SetFocus()
end


function UI.ShowDiscord()
	UI.ShowCopy(L["Nolvus on Discord"], ns.DiscordURL, {
		icon = "discord", iconColor = "discord",
		hint = L["Report problems, ask for help and hear about new guides first. The invite is selected for you: copy it with Ctrl+C (Cmd+C on a Mac) and open it in your browser."],
	})
end




function R.SidebarLink(f)
	if rawget(f, "Discord") or not rawget(f, "Sidebar") then return end
	local b = W.IconButton(f.Sidebar, "discord", 28, nil, function() UI.ShowDiscord() end, 20)
	W.Color(b.Icon, "discord")
	b:SetScript("OnEnter", function(self)
		W.Tooltip(self, "ANCHOR_RIGHT", L["Nolvus on Discord"], { L["Report problems, ask for help and hear about new guides first."] })
	end)
	b:SetScript("OnLeave", function(self) W.HideTooltip(self) end)

	b:SetPoint("RIGHT", f.Sidebar, "BOTTOMRIGHT", -(W.SHELL.side - 6), W.SHELL.foot + 7)
	f.Discord = b
end

ns.On("SHOW_REPORT", function() UI.ShowReport() end)
ns.On("SHOW_DISCORD", function() UI.ShowDiscord() end)
