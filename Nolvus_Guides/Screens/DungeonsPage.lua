-- Nolvus Guides: the Dungeons page. Every dungeon and raid with its levels, entrance (click for our
-- arrow), the quests for it (who gives them, click for our arrow to the giver) and who is inside.
-- From our own NGForeverDB data (Data\Dungeons\Dungeons.lua, built on first use).
local _, NG = ...
local ns = NG.Legacy
local K = NG.ScreenKit
local W = ns.Widgets
local C = ns.Codex

local page = {}
local LEFT_W = 290
local data

local function load()
	if data == nil then
		local fn = NG.Lazy and NG.Lazy.dungeons
		data = false
		if fn then
			NG.Lazy.dungeons = nil
			local ok, t = pcall(fn)
			data = ok and t or false
			if data then table.sort(data, function(a, b) return (a.minLevel or 99) < (b.minLevel or 99) end) end
		end
	end
	return data or {}
end
NG.DungeonList = load

local function levels(d)
	if d.maxLevel and d.maxLevel ~= d.minLevel then return d.minLevel .. "-" .. d.maxLevel end
	return tostring(d.minLevel or "?") .. (d.maxLevel and "" or "+")
end

local function levelColor(d)
	local me = UnitLevel and UnitLevel("player") or 1
	if (d.maxLevel or d.minLevel or 60) < me - 4 then return "textMuted" end
	if (d.minLevel or 1) > me + 2 then return "danger" end
	return "success"
end

local function myFaction()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

local function questState(id)
	local QL = C_QuestLog
	if QL and QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(id) then return "done", "textMuted" end
	if QL and QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(id) then return "in your log", "accent" end
	return nil, "text"
end

local function showDungeon(d)
	page.sel = d
	local p = d.pos[1]
	page.Head.Title:SetText(d.name)
	page.Head.Body:SetText(string.format("%s  ·  level %s  ·  entrance: %s %.1f, %.1f", d.raid and "Raid" or "Dungeon", levels(d),
		NG.ZoneName(p[1]), p[2], p[3]))
	local rows = {}
	for _, e in ipairs(d.pos) do
		rows[#rows + 1] = { text = "Entrance", sub = string.format("%s  %.1f, %.1f", NG.ZoneName(e[1]), e[2], e[3]),
			data = { map = e[1], x = e[2], y = e[3], title = d.name }, tip = { "Click: our arrow to the entrance." } }
	end
	local fac = myFaction()
	local shown = 0
	rows[#rows + 1] = { text = "Quests", header = true }
	for _, qid in ipairs(d.quests) do
		local q = C.Quest(qid)
		if q and (not q.faction or not fac or q.faction == fac) then
			shown = shown + 1
			local state, color = questState(qid)
			local giver = q.start.npc[1] and q.start.npc[1] or (q.start.object[1] and -q.start.object[1])
			local s, gname = nil, nil
			if giver then s, gname = NG.BestSpawn(giver) end
			local sub = string.format("level %s%s", tostring(q.level or "?"), state and ("  ·  " .. state) or "")
			if s and gname then sub = sub .. "  ·  " .. gname .. ", " .. NG.ZoneName(s.map) end
			rows[#rows + 1] = { text = q.title, sub = sub, color = color, indent = 14,
				data = s and { map = s.map, x = s.x, y = s.y, title = gname } or { quest = qid },
				tip = { s and ("Click: our arrow to " .. gname .. ".") or "Click: open it in the Lookup.", "Right-click: open it in the Lookup." }, quest = qid }
		end
	end
	if shown == 0 then rows[#rows + 1] = { text = "None in our data for your faction.", color = "textMuted", indent = 14 } end
	if #d.bosses > 0 then
		rows[#rows + 1] = { text = "Bosses and rare foes", header = true }
		for _, n in ipairs(d.bosses) do rows[#rows + 1] = { text = C.Name("npc", n) or ("NPC " .. n), indent = 14 } end
	end
	if #d.npcs > 0 then
		rows[#rows + 1] = { text = "Also inside", header = true }
		for _, n in ipairs(d.npcs) do rows[#rows + 1] = { text = C.Name("npc", n) or ("NPC " .. n), indent = 14, color = "textDim" } end
	end
	K.SetItems(page.Detail, rows, function(it, button)
		if button == "RightButton" and it.quest then
			if ns.UI.ShowLookup then ns.UI.ShowLookup({ query = tostring(it.quest) }) end
			return
		end
		local t = it.data
		if t and t.map and NG.AddWaypoint then NG:AddWaypoint(t.map, t.x / 100, t.y / 100, t.title)
		elseif t and t.quest and ns.UI.ShowLookup then ns.UI.ShowLookup({ query = tostring(t.quest) }) end
	end)
	page.paintList()
end

function page.paintList()
	local items = {}
	for _, raid in ipairs({ false, true }) do
		items[#items + 1] = { text = raid and "Raids" or "Dungeons", header = true }
		for _, d in ipairs(load()) do
			if d.raid == raid then
				items[#items + 1] = { text = d.name, sub = levels(d), color = levelColor(d), data = d, indent = 14 }
			end
		end
	end
	K.SetItems(page.List, items, function(it) if it.data then showDungeon(it.data) end end, page.sel)
end

local function build(view)
	local root = CreateFrame("Frame", nil, view)
	page.List = K.List(root, 22)
	page.List:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	page.Head = K.Panel(root)
	page.Head:SetHeight(64)
	page.Head.Title:SetText("Dungeons and raids")
	page.Head.Body:SetText("Pick one on the left: its entrance, its quests and who is inside. Green: your level.")
	page.Detail = K.List(root, 24)
	return root
end

local function layout(root, w, h)
	page.List:SetSize(LEFT_W, h)
	page.Head:ClearAllPoints()
	page.Head:SetPoint("TOPLEFT", root, "TOPLEFT", LEFT_W + 16, 0)
	page.Head:SetPoint("RIGHT", root, "RIGHT", 0, 0)
	page.Detail:ClearAllPoints()
	page.Detail:SetPoint("TOPLEFT", page.Head, "BOTTOMLEFT", 0, -8)
	page.Detail:SetSize(w - LEFT_W - 16, h - 72)
end

local function show()
	if page.sel then showDungeon(page.sel) else page.paintList() end
end

NG.AddScreen({ key = "dungeons", page = "Dungeons", icon = "icon-dungeon", order = 64,
	subtitle = "Every dungeon and raid: entrance, quests and who is inside.", build = build, layout = layout, show = show })

-- for the tests (tests/harness.lua)
NG.ScreenPages = NG.ScreenPages or {}
NG.ScreenPages.dungeons = page
