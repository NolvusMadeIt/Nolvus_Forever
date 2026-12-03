




local ADDON, ns = (...), NolvusQuests
local L = ns.L
local Engine = ns.Engine










BINDING_NAME_NOLVUSQUESTS_TOGGLE = L["Toggle guide window"]
BINDING_NAME_NOLVUSQUESTS_HIDE = L["Hide/show Nolvus"]
BINDING_NAME_NOLVUSQUESTS_NEXT = L["Next step"]
BINDING_NAME_NOLVUSQUESTS_PREV = L["Previous step"]
BINDING_NAME_NOLVUSQUESTS_FOCUS = L["Browse guide (gamepad)"]
BINDING_NAME_NOLVUSQUESTS_MENU = L["Open the guide menu"]
BINDING_NAME_NOLVUSQUESTS_OPTIONS = L["Open Nolvus settings"]
BINDING_NAME_NOLVUSQUESTS_REPORT = L["Report a problem"]
BINDING_NAME_NOLVUSQUESTS_NEXT_WAYPOINT = L["Next waypoint"]
BINDING_NAME_NOLVUSQUESTS_PREV_WAYPOINT = L["Previous waypoint"]
BINDING_NAME_NOLVUSQUESTS_REOPEN_TAB = L["Reopen closed tab"]
BINDING_NAME_NOLVUSQUESTS_PAUSE = L["Pause the guide"]

BINDING_NAME_NOLVUSQUESTS_MARK_JUNK = L["Mark as junk"]
BINDING_NAME_NOLVUSQUESTS_MARK_KEEP = L["Mark to keep"]



_G["BINDING_NAME_CLICK NolvusQuestsQuestItemButton:LeftButton"] = L["Use quest item"]
_G["BINDING_NAME_CLICK NolvusQuestsTargetButton:LeftButton"] = L["Target quest mob"]
_G["BINDING_NAME_CLICK NolvusQuestsTargetButton:RightButton"] = L["Target and ping"]
_G["BINDING_NAME_CLICK NolvusQuestsRareButton:LeftButton"] = L["Target rare"]
_G["BINDING_NAME_CLICK NolvusQuestsHearthButton:LeftButton"] = L["Use Hearthstone"]
_G["BINDING_NAME_CLICK NolvusQuestsStepButton:LeftButton"] = L["Use the step button"]
_G["BINDING_NAME_CLICK NolvusQuestsStepButton:RightButton"] = L["Step button and ping"]
_G["BINDING_NAME_CLICK NolvusQuestsTravelButton:LeftButton"] = L["Use the travel button"]
_G["BINDING_NAME_CLICK NolvusQuestsBagButton:LeftButton"] = L["Delete cheapest junk"]




local function unhide()
	if not ns.Hidden() then return false end
	ns.SetHidden(false)
	return true
end
ns.Bindings = {
	Toggle = function() ns.Fire("TOGGLE_FRAME") end,
	Hide = function() ns.ToggleHidden() end,
	Next = function() Engine.Next() end,
	Prev = function() Engine.Prev() end,
	Focus = function() unhide(); ns.Fire("TOGGLE_FOCUS") end,

	Menu = function() ns.Fire(unhide() and "SHOW_PICKER" or "TOGGLE_PICKER") end,
	Options = function() ns.Fire(unhide() and "SHOW_OPTIONS" or "TOGGLE_OPTIONS") end,
	Report = function() unhide(); ns.Fire("SHOW_REPORT") end,

	NextWaypoint = function() Engine.CycleWaypoint(1) end,
	PrevWaypoint = function() Engine.CycleWaypoint(-1) end,
	ReopenTab = function() ns.RunCommand("reopen") end,

	Pause = function() ns.TogglePaused() end,

	MarkJunk = function() local M = ns.QoL and ns.QoL.Marks; if M then M.Press("junk") end end,
	MarkKeep = function() local M = ns.QoL and ns.QoL.Marks; if M then M.Press("keep") end end,
}

local function needGuide()
	if Engine.GetGuide() then return true end
	ns.Print(L["No guide selected. Use /nolvusquests guides to pick one."])
	return false
end

ns.RegisterCommand("show", function() ns.Fire("SHOW_FRAME") end, L["Show the guide window"])

ns.RegisterCommand("hide", function(rest)
	if (rest or ""):lower() == "arrow" then
		ns.SetHideKeepsArrow(not ns.HideKeepsArrow())
		ns.Print(ns.HideKeepsArrow() and L["Hiding Nolvus keeps the arrow."] or L["Hiding Nolvus hides the arrow too."])
		return
	end
	ns.ToggleHidden()
	if ns.Hidden() then ns.Print(L["Nolvus is hidden: /nolvusquests hide or the minimap button shows it again."]) end
end, L["Hide or show everything Nolvus shows (hide arrow: keep the arrow when hidden)"], true)
ns.RegisterCommand("guides", function() ns.Fire("SHOW_PICKER") end, L["Choose a guide"])
ns.RegisterCommand("options", function(rest) ns.Fire("SHOW_OPTIONS", rest ~= "" and rest or nil) end, L["Open settings"])


ns.RegisterCommand("ask", function(rest) ns.Fire("SHOW_OPTIONS", nil, rest or "") end, L["Find a setting by asking, such as: how do I hide the arrow?"])
ns.RegisterCommand("debug", function()
	ns.debug = not ns.debug
	ns.Print(L["Debug output"], ns.debug and L["on"] or L["off"])
end, L["Toggle debug output"], true)

ns.RegisterCommand("next", function()
	if needGuide() then Engine.Next() end
end, L["Look at the next step (skips nothing)"])

ns.RegisterCommand("prev", function()
	if needGuide() then Engine.Prev() end
end, L["Look at the step before"])

ns.RegisterCommand("skip", function()
	if needGuide() and not Engine.Skip() then ns.Print(L["Nothing to skip: the guide has no step open."]) end
end, L["Skip the step shown, for good (the window offers the undo)"])

ns.RegisterCommand("reset", function()
	if not needGuide() then return end
	Engine.ResetProgress()
	ns.Print(L["Cleared ticks, skips and the step you were looking at for this guide."])
end, L["Clear ticks and skips for the current guide"])

ns.RegisterCommand("guide", function(rest)
	local id = rest and rest:match("^%s*(%S+)")
	if not id then
		local g = Engine.GetGuide()
		ns.Print(g and (L["Current guide: %s (%s)"]):format(g.title, ns.EscapeText(g.id)) or L["No guide selected."])
		return
	end

	local g = ns.Guides.Get(id) or ns.Guides.Get(id:lower())
	if not g then
		ns.Print((L["Unknown guide '%s'."]):format(id))
		return
	end
	Engine.SetGuide(g.id)
	ns.Print((L["Guide: %s"]):format(g.title))
end, L["Switch to a guide by id"])

ns.RegisterCommand("status", function()
	local g = Engine.GetGuide()
	if not g then
		ns.Print(L["No guide selected."])
		return
	end
	local done, total = Engine.GetProgress()
	local i = Engine.GetStepIndex()
	if not i then
		ns.Print((L["%s: complete (%d/%d steps)."]):format(g.title, done, total))
		return
	end
	local view = Engine.GetStepView(i)
	ns.Print((L["%s: step %d of %d (%d/%d done)"]):format(g.title, (Engine.StepNumber(i)), Engine.StepTotal(), done, total))
	for _, goal in ipairs(view.goals) do
		if goal.status ~= "na" then
			local mark = goal.status == "done" and "|cff4fd1c5[x]|r " or "[ ] "
			local progress = goal.progress and (" (%d/%d)"):format(goal.progress.cur, goal.progress.max) or ""
			DEFAULT_CHAT_FRAME:AddMessage("  " .. mark .. goal.text .. progress)
		end
	end
end, L["Show the current guide and step"], true)

ns.RegisterCommand("tabs", function()
	local list, active = Engine.GetTabs()
	if #list == 0 then
		ns.Print(L["No guide selected."])
		return
	end
	ns.Print(L["Open guides:"])
	for i, t in ipairs(list) do
		local mark = i == active and "|cff4fd1c5>|r " or "  "
		local state = t.complete and L["complete"] or (L["step %d of %d"]):format(t.stepNumber or t.stepIndex or 0, t.stepTotal or t.stepCount)
		DEFAULT_CHAT_FRAME:AddMessage(("%s%d. %s  |cff8a8f98%s|r"):format(mark, i, t.title, state))
	end
end, L["List the open guide tabs"], true)

ns.RegisterCommand("tab", function(rest)
	local n = tonumber(rest and rest:match("^%s*(%d+)"))
	local list = Engine.GetTabs()
	if not n or not list[n] then
		ns.Print((L["No tab %s; %d open."]):format(tostring(rest ~= "" and rest or "?"), #list))
		return
	end
	Engine.SelectTab(n)
end, L["Switch to guide tab <n>"])

ns.RegisterCommand("close", function()
	local _, active = Engine.GetTabs()
	if active == 0 then
		ns.Print(L["No guide selected."])
		return
	end
	Engine.CloseTab(active)
end, L["Close the current guide tab"])


ns.RegisterCommand("reopen", function()
	if Engine.ReopenClosedTab() then return end
	local closed = Engine.ClosedTabs()
	ns.Print(#closed == 0 and L["No closed tab to reopen."] or L["Six tabs is the limit. Close one to open another."])
end, L["Reopen the last guide tab you closed"])

ns.RegisterCommand("path", function()
	if not Engine.OfferRouteChoice() then
		ns.Print(L["No choice of route here: this guide has one way on."])
	end
end, L["Choose (or change) where to level next"])



local function showInstall() ns.Fire("SHOW_WELCOME") end
ns.RegisterCommand("install", showInstall, L["Set Nolvus up again, a page at a time (Install)"])
ns.RegisterCommand("welcome", showInstall, L["Opens Install, as /nolvusquests install does"])

ns.RegisterCommand("whatsnew", function()
	ns.Fire("SHOW_WHATSNEW")
end, L["Show what's new in this version"])




ns.RegisterCommand("where", function()
	local lines, xy = ns.WhereLines()
	if not lines then
		ns.Print(L["No position here: the game gives none in instances and on some maps."])
		return
	end
	for i = 1, #lines do ns.Print(lines[i]) end
	ns.Print((L["For another goal, add %s"]):format("@" .. xy))
	ns.Fire("SHOW_COPY", L["Your position"], table.concat(lines, "\n"))
end, L["Print your map and position as guide lines"])

ns.RegisterCommand("questlog", function() ns.Fire("SHOW_QUEST_ROOM") end, L["List the quests in your log the route never hands in"])

ns.RegisterCommand("report", function() ns.Fire("SHOW_REPORT") end, L["Report a problem with the step on screen"])
ns.RegisterCommand("discord", function() ns.Fire("SHOW_DISCORD") end, L["The invite to the Nolvus Discord"])





local function memoryNames()
	local A = C_AddOns or {}
	local count, info, loaded = A.GetNumAddOns or GetNumAddOns, A.GetAddOnInfo or GetAddOnInfo, A.IsAddOnLoaded or IsAddOnLoaded
	local names = { ADDON }
	if not (count and info and loaded) then return names end
	for i = 1, count() or 0 do
		local name = info(i)
		if type(name) == "string" and name ~= ADDON and name:find("^NolvusQuests_") and loaded(name) then names[#names + 1] = name end
	end
	return names
end

local function readMemory(names, into)
	UpdateAddOnMemoryUsage()
	local total = 0
	for i, name in ipairs(names) do
		into[i] = GetAddOnMemoryUsage(name) or 0
		total = total + into[i]
	end
	return total
end

local function megabytes(kib) return ("%.2f MB"):format(kib / 1024) end

ns.RegisterCommand("memory", function()
	if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return end
	local names, before, after = memoryNames(), {}, {}
	local b = readMemory(names, before)
	collectgarbage("collect")
	local a = readMemory(names, after)
	ns.Print(L["Memory before and after a full garbage collection (what is left is what Nolvus keeps):"])
	for i, name in ipairs(names) do
		if before[i] > 0 or after[i] > 0 then
			DEFAULT_CHAT_FRAME:AddMessage(("  %s  %s -> %s"):format(name, megabytes(before[i]), megabytes(after[i])))
		end
	end
	DEFAULT_CHAT_FRAME:AddMessage("  " .. (L["All of Nolvus: %s -> %s (%s was garbage)"]):format(megabytes(b), megabytes(a), megabytes(math.max(0, b - a))))
end, L["Show Nolvus's memory before and after a full garbage collection"], true)

ns.RegisterCommand("packs", function() ns.Fire("SHOW_OPTIONS", "guidepacks") end, L["Open the Community guides page"])
ns.RegisterCommand("gamepad", function() ns.Fire("SHOW_OPTIONS", "gamepad") end, L["Open the Gamepad page: button names and bindings"])
