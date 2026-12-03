























local ADDON, ns = (...), NolvusQuests
local Dungeons = ns.Dungeons
local L = ns.L

local format, floor, tonumber, gmatch = string.format, math.floor, tonumber, string.gmatch

local marks

local function read()
	local all = Dungeons.marks
	if type(all) ~= "table" or not Dungeons.IsEnabled() then return nil end
	local s = all[UnitFactionGroup("player") == "Horde" and "H" or "A"]
	local out = {}

	for id, key, quest, crumb in gmatch(type(s) == "string" and s or "", "(%d+):([^:;]+):?(%d*):?(b?)") do
		out[tonumber(id)] = { key = key, quest = tonumber(quest), breadcrumb = crumb == "b" or nil }
	end
	return out
end

function Dungeons.MarksChanged() marks = nil end

function Dungeons.QuestMark(id)
	if type(id) ~= "number" then return nil end
	if not marks then
		marks = read()
		if not marks then return nil end
	end
	return marks[id]
end




local glyph, glyphFor
local function mark()
	local Theme = ns.Theme
	local r, g, b = Theme.Color("dungeon")
	local key = r .. "," .. g .. "," .. b
	if glyphFor ~= key then
		glyph = format("|T%s:0:0:0:0:32:32:0:32:0:32:%d:%d:%d|t", Theme.Media("icon-dungeon"), floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
		glyphFor = key
	end
	return glyph
end

function Dungeons.MarkAfter(id)
	return Dungeons.QuestMark(id) and (" " .. mark()) or ""
end

function Dungeons.MarkTooltip(id)
	local m = Dungeons.QuestMark(id)
	if not m then return nil end
	local d = Dungeons.Get(m.key)
	local name = d and d.name or m.key
	local text
	if m.quest then
		local UI, N, C = ns.UI, ns.Names, ns.Codex
		local title = (UI and UI.QuestTitle and UI.QuestTitle(m.quest)) or (N and N.Quest and N.Quest(m.quest))
		if not title and C and C.IsLoaded and C.IsLoaded() then
			local rec = C.Quest(m.quest)
			title = rec and rec.title
		end
		title = title or ("#" .. m.quest)
		text = m.breadcrumb and format(L["Leads to %s."], ns.Quoted(title)) or format(L["Needed for %s in %s"], ns.Quoted(title), name)
	else
		text = format(L["Part of the %s quests"], name)
	end
	return mark() .. " " .. text
end
