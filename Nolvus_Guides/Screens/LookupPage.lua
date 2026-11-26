-- Nolvus Guides: the Lookup page. Find any quest, NPC, item or object by name or id and see where it is,
-- who gives it, what drops or sells it; click a place for our arrow. Backed only by our own NGForeverDB
-- data (Data\QuestDB, Data\WorldData) through Screens\Data.lua. The search runs on Enter or after you
-- stop typing, over the packed text; nothing is kept once the page is closed.
local _, NG = ...
local ns = NG.Legacy
local K = NG.ScreenKit
local W = ns.Widgets
local C = ns.Codex

local page = { kind = "all", query = "" }
local LEFT_W = 330
local CAP = 60
local KINDS = {
	{ key = "all", label = "All" }, { key = "quests", label = "Quests" }, { key = "npcs", label = "NPCs" },
	{ key = "items", label = "Items" }, { key = "objects", label = "Objects" },
}
local KIND_ICON = { quests = "Interface\\GossipFrame\\AvailableQuestIcon", npcs = "Interface\\Cursor\\Speak",
	items = "Interface\\Cursor\\Pickup", objects = "Interface\\Cursor\\Interact" }
local KIND_NAME = { quests = "quest", npcs = "npc", items = "item", objects = "object" }

local function placeText(s) return string.format("%s  %.1f, %.1f", NG.ZoneName(s.map), s.x, s.y) end
local function arrowTo(map, x, y, title)
	if map and x and y and NG.AddWaypoint then NG:AddWaypoint(map, x / 100, y / 100, title) end
end
local function refRow(ref, prefix)
	local s, name = NG.BestSpawn(ref)
	local row = { text = prefix .. (name or "?"), sub = s and placeText(s) or "no known spot" }
	if s then
		row.data = { map = s.map, x = s.x, y = s.y, title = name }
		row.tip = { "Click: our arrow to " .. (name or "there") .. "." }
	end
	return row
end
local function list(v) if type(v) == "table" then return v end if v then return { v } end return {} end

local detail = {}
function detail.quest(id)
	local q = C.Quest(id)
	if not q then return "Quest " .. id, "Not in our data.", {} end
	local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id)
	local fac = q.faction == "A" and "Alliance" or q.faction == "H" and "Horde" or "Both factions"
	local sub = string.format("Quest %d  ·  level %s (from %s)  ·  %s%s", id, tostring(q.level or "?"), tostring(q.minLevel or "?"), fac, done and "  ·  done" or "")
	local rows = {}
	for _, n in ipairs(q.start.npc) do rows[#rows + 1] = refRow(n, "Starts at: ") end
	for _, o in ipairs(q.start.object) do rows[#rows + 1] = refRow(-o, "Starts at: ") end
	for _, it in ipairs(q.start.item) do rows[#rows + 1] = { text = "Starts from item: " .. (C.Name("item", it) or it), data = { item = it } } end
	for _, n in ipairs(q["end"].npc) do rows[#rows + 1] = refRow(n, "Hand in: ") end
	for _, o in ipairs(q["end"].object) do rows[#rows + 1] = refRow(-o, "Hand in: ") end
	for _, o in ipairs(q.objectives) do
		local label = (o.type == "kill" and "Kill " or o.type == "item" and "Collect " or o.type == "object" and "Use " or "Do ")
			.. (o.text or "?") .. ((o.count and o.count > 1) and (" x" .. o.count) or "")
		local row = { text = label, indent = 8 }
		if o.type == "kill" and o.id then
			local s = NG.BestSpawn(o.id)
			if s then row.sub, row.data = placeText(s), { map = s.map, x = s.x, y = s.y, title = o.text } end
		elseif o.type == "item" and o.id then
			row.data, row.sub = { item = o.id }, "where to get it"
		elseif o.type == "object" and o.id then
			local s = NG.BestSpawn(-o.id)
			if s then row.sub, row.data = placeText(s), { map = s.map, x = s.x, y = s.y, title = o.text } end
		end
		rows[#rows + 1] = row
	end
	for _, p in ipairs(q.pre) do rows[#rows + 1] = { text = "After: " .. (C.Name("quest", p) or p), data = { quest = p } } end
	return q.title, sub, rows
end
function detail.npc(id)
	local sp, name = NG.SpawnsOf(id, 12)
	if not name then return "NPC " .. id, "Not in our data.", {} end
	local rows = {}
	for _, s in ipairs(sp) do rows[#rows + 1] = { text = name, sub = placeText(s), data = { map = s.map, x = s.x, y = s.y, title = name }, tip = { "Click: our arrow here." } } end
	local S = NG.ServicesData and NG:ServicesData()
	local v = S and S.vendors and S.vendors[id]
	if v and v.items then
		rows[#rows + 1] = { text = "Sells", header = true }
		for _, it in ipairs(v.items) do rows[#rows + 1] = { text = it[2] or ("Item " .. it[1]), data = { item = it[1] }, indent = 14 } end
	end
	return name, string.format("NPC %d  ·  %d known spots", id, #sp), rows
end
function detail.object(id)
	local sp, name = NG.SpawnsOf(-id, 12)
	if not name then return "Object " .. id, "Not in our data.", {} end
	local rows = {}
	for _, s in ipairs(sp) do rows[#rows + 1] = { text = name, sub = placeText(s), data = { map = s.map, x = s.x, y = s.y, title = name } } end
	return name, string.format("Object %d", id), rows
end
function detail.item(id)
	local name = C.Name("item", id)
	if not name then return "Item " .. id, "Not in our data.", {} end
	local rows = {}
	for _, r in ipairs(ns.Lookup.Sources("item", id)) do
		rows[#rows + 1] = { text = r.label, sub = r.map and string.format("%s  %.1f, %.1f", r.detail or "", r.x, r.y) or "",
			data = r.map and { map = r.map, x = r.x, y = r.y, title = r.title } or nil, tip = r.map and { "Click: our arrow here." } or nil }
	end
	if #rows == 0 then rows[1] = { text = "No source in our data (quest rewards and world drops are not listed).", color = "textMuted" } end
	return name, string.format("Item %d", id), rows
end

local function showDetail(kind, id)
	page.sel = kind .. ":" .. id
	local title, sub, rows = detail[kind](id)
	page.Head.Title:SetText(title or "")
	page.Head.Body:SetText(sub or "")
	K.SetItems(page.Detail, rows, function(it)
		local d = it.data
		if not d then return end
		if d.map then arrowTo(d.map, d.x, d.y, d.title)
		elseif d.item then showDetail("item", d.item)
		elseif d.quest then showDetail("quest", d.quest) end
	end)
	K.SetItems(page.Results, page.items or {}, page.onResult, page.sel)
end

function page.onResult(it)
	if it.data then
		local kind, id = it.data:match("^(%a+):(%d+)$")
		showDetail(kind, tonumber(id))
	end
end

local function run()
	local q = page.query or ""
	local items = {}
	if #q >= 2 or tonumber(q) then
		local kinds = page.kind == "all" and { "quests", "npcs", "items", "objects" } or { page.kind }
		local per = page.kind == "all" and 15 or CAP
		for _, k in ipairs(kinds) do
			NG.DBSearch(k, q, per, function(id, name)
				items[#items + 1] = { text = name, sub = KIND_NAME[k] .. " " .. id, icon = KIND_ICON[k], data = KIND_NAME[k] .. ":" .. id }
			end)
		end
		if #items == 0 then items[1] = { text = "Nothing found for \"" .. q .. "\".", color = "textMuted" } end
	else
		items[1] = { text = "Type at least two letters, or an id.", color = "textMuted" }
	end
	page.items = items
	K.SetItems(page.Results, items, page.onResult, page.sel)
end

local timer
local function later()
	if timer then timer:Cancel() end
	timer = C_Timer.NewTimer(0.35, function() timer = nil run() end)
end

local function paintKinds()
	for _, b in ipairs(page.KindButtons) do
		b.psPrimary = b.psKey == page.kind or nil
		if W.RepaintButton then W.RepaintButton(b) end
	end
end

local function build(view)
	local root = CreateFrame("Frame", nil, view)
	page.root = root
	page.Search = W.SearchBox(root, "Search quests, NPCs, items and objects (name or id)", function(text)
		page.query = text or ""
		later()
	end)
	page.Search:HookScript("OnEnterPressed", function() if timer then timer:Cancel() timer = nil end run() end)
	page.Search:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	page.KindButtons = {}
	local prev
	for _, k in ipairs(KINDS) do
		local b = K.Button(root, k.label, function(self) page.kind = self.psKey paintKinds() run() end, { compact = true })
		b.psKey = k.key
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -38) end
		page.KindButtons[#page.KindButtons + 1] = b
		prev = b
	end
	page.Results = K.List(root, 24)
	page.Results:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -70)
	page.Head = K.Panel(root)
	page.Head:SetHeight(64)
	page.Detail = K.List(root, 24)
	page.Head.Title:SetText("Lookup")
	page.Head.Body:SetText("Pick a result to see where it is. Click a place for our arrow.")
	paintKinds()
	return root
end

local function layout(root, w, h)
	page.Search:SetWidth(w)
	page.Results:SetSize(LEFT_W, h - 70)
	page.Head:ClearAllPoints()
	page.Head:SetPoint("TOPLEFT", root, "TOPLEFT", LEFT_W + 16, -70)
	page.Head:SetPoint("RIGHT", root, "RIGHT", 0, 0)
	page.Detail:ClearAllPoints()
	page.Detail:SetPoint("TOPLEFT", page.Head, "BOTTOMLEFT", 0, -8)
	page.Detail:SetSize(w - LEFT_W - 16, h - 70 - 72)
end

local function show()
	if page.pending then
		page.query = page.pending
		page.pending = nil
		page.Search:SetText(page.query)
	end
	run()
end

NG.AddScreen({ key = "lookup", page = "Lookup", icon = "search", order = 70,
	subtitle = "Quests, NPCs, items and objects from our own data.", build = build, layout = layout, show = show })

-- The 2.x screens open the Lookup with a query.
function ns.UI.ShowLookup(opts)
	page.pending = type(opts) == "table" and opts.query or nil
	if ns.UI.ShowOptions then ns.UI.ShowOptions("lookup") end
end
ns.UI.Lookup = ns.UI.Lookup or {}
function ns.UI.Lookup.OpenGuide(id)
	if id and NG.LoadGuideById and NG:LoadGuideById(id) then NG:Set("showWindow", true) end
end

-- for the tests (tests/harness.lua)
NG.ScreenPages = NG.ScreenPages or {}
NG.ScreenPages.lookup = page
