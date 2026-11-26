-- Nolvus Guides: opens the Studio Writer window (Nolvus_StudioWriter, loaded on demand: Visual and
-- Code modes on the same text, the icon picker, the read-only Example Quest under File) and lets
-- authors right-click a quest in the tracker to edit its step there. Built-in guides are never
-- edited: they are copied to Studio first (the copy is reused next time).
local _, NG = ...
local ns = NG.Legacy

local WRITER = "Nolvus_StudioWriter"

local function writer() return ns.UI and ns.UI.Studio end

local function isLoaded()
	return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(WRITER) or false
end

-- loads the writer once; nil and a reason when it cannot be
local function load()
	local SV = writer()
	if SV and SV.Show then return SV end
	if isLoaded() then return nil, "The Studio Writer did not start." end
	if InCombatLockdown and InCombatLockdown() then return nil, "Not in combat: open the Studio Writer after the fight." end
	if not (C_AddOns and C_AddOns.LoadAddOn) then return nil, "This client cannot load the Studio Writer." end
	local ok, reason = C_AddOns.LoadAddOn(WRITER)
	if not ok then
		if reason == "MISSING" then return nil, "The Nolvus_StudioWriter folder is missing from Interface\\AddOns." end
		if reason == "DISABLED" then return nil, "Nolvus Guides Studio Writer is turned off in the AddOns list." end
		return nil, "The Studio Writer could not load (" .. tostring(reason) .. ")."
	end
	SV = writer()
	if not (SV and SV.Show) then return nil, "The Studio Writer did not start." end
	return SV
end

local function lineStart(text, n)
	local pos, i = 0, 1
	while i < n do
		local j = text:find("\n", pos + 1, true)
		if not j then break end
		pos, i = j, i + 1
	end
	return pos
end

-- where a quest (or else the n-th step) is written in a guide's text
local function findSpot(text, quest, stepIndex)
	local n, steps, stepLine, questLine = 0, 0, nil, nil
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		n = n + 1
		local kw = line:match("^%s*(%a+)")
		if kw == "step" then
			steps = steps + 1
			if stepIndex and steps == stepIndex then stepLine = n end
		elseif quest and not questLine then
			local q = tonumber(line:match("^%s*%a+%s+(%d+)") or "")
			local oq = tonumber(line:match("%squest%s+(%d+)") or "")
			if (q == quest and (kw == "accept" or kw == "turnin" or kw == "complete" or kw == "abandon")) or oq == quest then questLine = n end
		end
	end
	local at = questLine or stepLine
	return at and lineStart(text, at) or nil
end

-- opens the writer, on a draft when given, with the cursor at the quest or step
function NG:OpenStudioWriter(key, quest, stepIndex)
	local SV, why = load()
	if not SV then return false, why end
	if key and SV.OpenDraft and SV.OpenDraft(key) then
		local text = ns.Studio and ns.Studio.Draft(key)
		local pos = text and findSpot(text, quest, stepIndex)
		if pos and SV.SetCursor then
			SV.SetCursor(pos)
			if SV.Visual and SV.Visual.On and SV.Visual.On() and SV.Visual.FollowCursor then pcall(SV.Visual.FollowCursor) end
		end
	else
		SV.Show()
	end
	return true
end

function NG:StudioWriterShown()
	local SV = writer()
	return SV and SV.IsShown and SV.IsShown() or false
end

-- the draft that plays as guide id, or the Studio copy of a built-in guide id
local function draftFor(id)
	local S = ns.Studio
	for _, d in ipairs(S.Drafts()) do
		local info = S.DraftInfo(d.key)
		if info and (info.published == id or info.copyOf == id) then return d.key end
	end
end

-- tracker right-click: edit this step (and quest) in the Studio Writer
function NG:EditStepInStudio(stepIndex, quest)
	local S = ns.Studio
	local id = NG.CurrentGuideId and NG:CurrentGuideId()
	if not (S and id) then return false, "No guide loaded." end
	local key = draftFor(id)
	if not key then
		if S.IsMine and S.IsMine(id) then return NG:OpenStudioWriter(nil) end
		if not (S.CanCopy and S.CanCopy(id)) then return false, "This guide cannot be copied." end
		local report
		key, report = S.CopyGuide(id)
		if not key then return false, tostring(report) end
	end
	return NG:OpenStudioWriter(key, quest, stepIndex)
end

-- the right-click menu on a tracker step
function NG:StepMenuItems(stepIndex, extra)
	local items = {}
	for _, it in ipairs(extra or {}) do items[#items + 1] = it end
	local ids = NG.StepQuestIDs and NG:StepQuestIDs(stepIndex) or {}
	local S = ns.Studio
	local id = NG.CurrentGuideId and NG:CurrentGuideId()
	local mine = S and id and S.IsMine and S.IsMine(id)
	local label = mine and "Edit in Studio" or "Edit a copy in Studio"
	local tip = mine and "Opens this step in the Studio Writer. F5 there saves and plays it again."
		or "Built-in guides stay as they are: this opens your own copy at this step. F5 there saves and plays it."
	if #ids == 0 then
		items[#items + 1] = { text = label, tip = tip, onClick = function() NG:EditStepInStudio(stepIndex) end }
	end
	for i, q in ipairs(ids) do
		if i > 4 then break end
		local title = ns.Compat and ns.Compat.GetQuestTitle and ns.Compat.GetQuestTitle(q) or ("Quest " .. q)
		items[#items + 1] = { text = label .. ": " .. tostring(title), tip = tip, onClick = function() NG:EditStepInStudio(stepIndex, q) end }
	end
	return items
end

function NG:ShowStepMenu(anchor, stepIndex, extra)
	local W = ns.Widgets
	if not (W and W.ShowMenu and anchor) then return end
	W.ShowMenu(anchor, NG:StepMenuItems(stepIndex, extra))
end

-- the writer was open at logout and "reopen what was open" is on: open it again after login
NG:AddModule("StudioWriter", function()
	local db = NG.db
	local u = type(db.studioUI) == "table" and db.studioUI or nil
	local prefs = type(db.studioPrefs) == "table" and db.studioPrefs or nil
	if not (u and u.open) or (prefs and prefs.restore == false) then return end
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		C_Timer.After(1, function()
			if InCombatLockdown and InCombatLockdown() then return end
			if not NG:StudioWriterShown() then NG:OpenStudioWriter() end
		end)
	end)
end)
