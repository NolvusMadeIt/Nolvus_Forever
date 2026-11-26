-- Nolvus Guides Studio Writer (3.0): the few 2.x helpers the writer window needs that the
-- 3.0 core does not have. Loaded with the writer, on demand, so Nolvus_Guides stays lean.
local NG = NolvusGuides
if not (NG and NG.Legacy) then return end
local ns = NG.Legacy
local UI = ns.UI
local format, floor, tostring, type = string.format, math.floor, tostring, type

-- the writer's project (folders, open tabs, active tab) for this character, in the account's saved data
function ns.CharState()
	local db = NG.db
	if type(db.studioChars) ~= "table" then db.studioChars = {} end
	local key = tostring(UnitName and UnitName("player") or "?") .. "-" .. tostring(GetRealmName and GetRealmName() or "?")
	if type(db.studioChars[key]) ~= "table" then db.studioChars[key] = {} end
	return db.studioChars[key]
end

if not ns.MoneyText then
	function ns.MoneyText(c)
		c = floor(tonumber(c) or 0)
		if GetCoinTextureString then return GetCoinTextureString(c) end
		return format("%dg %ds %dc", floor(c / 10000), floor(c / 100) % 100, c % 100)
	end
end

-- Save & play (F5): show the guide in the 3.0 tracker
if not ns.Engine then
	ns.Engine = {
		OpenTab = function(id)
			if id and NG.LoadGuideById then NG:LoadGuideById(id) end
			if NG.Set then NG:Set("showWindow", true) end
		end,
	}
end

-- the preview window's lines (the 2.x guide window's helpers, cut down to what the preview gives them)
if not UI.GoalLine then
	function UI.GoalLine(goal)
		local text = goal.text or ""
		if goal.optional and goal.status ~= "done" and goal.t ~= "note" then
			text = text .. "  |c" .. ns.Theme.Hex("warning") .. ns.L["optional"] .. "|r"
		end
		return text
	end
end
if not UI.GoalSubline then
	function UI.GoalSubline(goal)
		local parts = {}
		if goal.detail and goal.detail ~= "" then parts[#parts + 1] = goal.detail end
		if goal.note and goal.note ~= "" then parts[#parts + 1] = goal.note end
		if #parts == 0 then return nil end
		return table.concat(parts, "  \194\183  ")
	end
end
if not UI.GroupName then
	function UI.GroupName(view, group)
		if group.kind ~= "here" and type(group.name) == "string" and group.name ~= "" then return group.name end
		if view.title and view.title ~= "" then return view.title end
		for _, gi in ipairs(group.goals or {}) do
			local g = view.goals[gi]
			if g and g.text then return g.text end
		end
		return ""
	end
end
