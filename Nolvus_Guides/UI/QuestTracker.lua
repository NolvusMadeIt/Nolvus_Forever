local ADDON, ns = ...
local UI = ns.UI
local L = ns.L
local Theme = ns.Theme
local W = ns.Widgets

local pcall, type, ipairs, min, max, floor, format = pcall, type, ipairs, math.min, math.max, math.floor, string.format

local QT = {}
ns.QuestTracker = QT

ns.RegisterDefaults("qol", { trackerLogQuests = false })

-- spacing from FlareUI's quest tracker (Theme.FLARE QT_*, Modules/ObjectiveTracker.lua 34-41)
local FS = Theme.FLARE
local PAD, HEAD_H, LINE_GAP, BLOCK_GAP = FS.QT_PAD, 26, FS.QT_LINE_GAP, FS.QT_QUEST_GAP
local LIST_TOP, FOOT = FS.QT_LIST_TOP, FS.QT_LIST_BOTTOM
local QMIN = 96
local WHEEL = 40
local KIT_W, KIT_HEAD_H = 260, 32

local ITEM_SIZE = 22
local CHECK, putPopup
local S
local F
local rows, used = {}, 0
local collapsed = false
local folded = {}
local dirty, queued, eventsOn = false, false, false
local scanOwed, rescanned = true, false
local model = { sections = {} }
local log = { ids = {}, head = {}, onMap = {}, count = 0 }
local natural, paintedW, needPaint = 0, nil, true

local function TS() return ns.TrackerSlot end
local function GF() return UI and UI.GuideFrame end
local function kitLook() return Theme.Kit and Theme.Kit() ~= nil end

local OT_FALLBACK = { Normal = { r = 0.8, g = 0.8, b = 0.8 }, NormalHighlight = { r = 1, g = 1, b = 1 },
	Header = { r = 0.75, g = 0.61, b = 0 }, HeaderHighlight = { r = 1, g = 0.82, b = 0 },
	Complete = { r = 0.6, g = 0.6, b = 0.6 }, Failed = { r = 0.8, g = 0.1, b = 0.1 } }
local function otColor(key)
	local t = type(OBJECTIVE_TRACKER_COLOR) == "table" and OBJECTIVE_TRACKER_COLOR[key]
	if type(t) ~= "table" or type(t.r) ~= "number" then t = OT_FALLBACK[key] or OT_FALLBACK.Normal end
	return t.r, t.g, t.b
end
local function fontObj(...)
	for i = 1, select("#", ...) do
		local f = _G[(select(i, ...))]
		if type(f) == "table" and f.GetFont then return f end
	end
end

local function G_(global, fallback)
	local v = _G[global]
	return type(v) == "string" and v ~= "" and v or fallback
end

function QT.Active()
	local T = TS()
	if not (T and T.Active and T.Active()) then return false end
	if T.Editing and T.Editing() then return false end
	return true
end

function QT.Embedded()
	if not QT.Active() then return false end
	local G = GF()
	return (G and G.frame and G.frame:IsShown()) and true or false
end

---------------------------------------------------------------------------
-- What the game tracks
---------------------------------------------------------------------------

local function objectiveLines(questID)
	local out = {}
	local ok, list = pcall(C_QuestLog.GetQuestObjectives, questID)
	if ok and type(list) == "table" then
		for _, o in ipairs(list) do
			if type(o) == "table" and type(o.text) == "string" and o.text ~= "" then
				out[#out + 1] = { text = o.text, done = o.finished and true or false }
			end
		end
	end
	return out
end

local function questBlock(questID, kind, withLines)
	local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	if type(title) ~= "string" or title == "" then return nil end
	local b = { id = questID, kind = kind, title = title, lines = {} }
	local complete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
	local failed = C_QuestLog.IsFailed and C_QuestLog.IsFailed(questID)
	b.complete = complete and true or false
	if not withLines then return b end
	if failed then
		b.lines[1] = { text = G_("FAILED", L["Failed"]), color = "danger" }
	elseif complete then
		local idx = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)
		local text = idx and GetQuestLogCompletionText and GetQuestLogCompletionText(idx)
		b.lines[1] = { text = (type(text) == "string" and text ~= "") and text or G_("QUEST_WATCH_QUEST_READY", L["Ready for turn-in"]), color = "success" }
	else
		for _, o in ipairs(objectiveLines(questID)) do
			b.lines[#b.lines + 1] = { text = o.text, color = o.done and "success" or "textDim", check = o.done or nil }
		end
	end
	return b
end

local function scenarioSection()
	local C = C_ScenarioInfo
	if not (C and C.GetScenarioInfo) then return nil end
	local ok, info = pcall(C.GetScenarioInfo)
	if not (ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "") then return nil end
	local okS, step = pcall(C.GetScenarioStepInfo)
	local b = { title = (okS and type(step) == "table" and step.title ~= "" and step.title) or info.name, lines = {}, kind = "scenario" }
	local n = okS and type(step) == "table" and step.numCriteria or 0
	for i = 1, n do
		local okC, c = pcall(C.GetCriteriaInfo, i)
		if okC and type(c) == "table" and type(c.description) == "string" then
			local text = c.description
			if (c.totalQuantity or 0) > 1 and not c.isWeightedProgress then
				text = format("%d/%d %s", c.quantity or 0, c.totalQuantity, text)
			elseif c.isWeightedProgress then
				text = format("%s (%d%%)", text, c.quantity or 0)
			end
			b.lines[#b.lines + 1] = { text = text, color = c.failed and "danger" or (c.completed and "success" or "textDim") }
		end
	end
	return { name = info.name, blocks = { b } }
end

local function bonusSection()
	if not (GetTasksTable and GetTaskInfo) then return nil end
	local ok, tasks = pcall(GetTasksTable)
	if not (ok and type(tasks) == "table") then return nil end
	local blocks = {}
	for _, questID in ipairs(tasks) do
		local world = C_QuestLog.IsWorldQuest and C_QuestLog.IsWorldQuest(questID)
		local watched = C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(questID) ~= nil
		if not world and not watched then
			local okT, inArea, _, numObjectives, taskName = pcall(GetTaskInfo, questID)
			if okT and inArea and numObjectives then
				local b = questBlock(questID, "bonus", true)
				if b then
					if type(taskName) == "string" and taskName ~= "" then b.title = taskName end
					blocks[#blocks + 1] = b
				end
			end
		end
	end
	if #blocks == 0 then return nil end
	return { name = G_("TRACKER_HEADER_BONUS_OBJECTIVES", L["Bonus objectives"]), blocks = blocks }
end

local function worldSection()
	local n = C_QuestLog.GetNumWorldQuestWatches and C_QuestLog.GetNumWorldQuestWatches() or 0
	local blocks = {}
	for i = 1, n do
		local id = C_QuestLog.GetQuestIDForWorldQuestWatchIndex(i)
		local b = id and questBlock(id, "world", true)
		if b then blocks[#blocks + 1] = b end
	end
	if #blocks == 0 then return nil end
	return { name = G_("TRACKER_HEADER_WORLD_QUESTS", L["World quests"]), blocks = blocks }
end

local function mapOpen()
	local M = QuestMapFrame or WorldMapFrame
	return M and M.IsVisible and M:IsVisible() or false
end

local function numEntries()
	local n = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries()
	return type(n) == "number" and n or 0
end

local function infoAt(i)
	local ok, info = pcall(C_QuestLog.GetInfo, i)
	if ok and type(info) == "table" then return info end
end

local function scanLog()
	if not C_QuestLog.GetInfo then return end
	local opened, want = {}, {}
	if ExpandQuestHeader and CollapseQuestHeader then
		local i = 1
		while i <= numEntries() do
			local info = infoAt(i)
			if info and info.isHeader and info.isCollapsed then
				local key = info.headerSortKey or info.title
				if key ~= nil and not want[key] then
					want[key] = true
					opened[#opened + 1] = key
					pcall(ExpandQuestHeader, info.questLogIndex or i)
				end
			end
			i = i + 1
		end
	end
	local ids, head, onMap, cur = {}, {}, {}, ""
	for i = 1, numEntries() do
		local info = infoAt(i)
		if info then
			if info.isHeader then
				cur = type(info.title) == "string" and info.title or ""
			elseif not info.isHidden and not info.isTask and not info.isBounty
				and type(info.questID) == "number" and info.questID > 0 and not head[info.questID] then
				ids[#ids + 1] = info.questID
				head[info.questID] = cur
				onMap[info.questID] = info.isOnMap and true or nil
			end
		end
	end
	local _, count = C_QuestLog.GetNumQuestLogEntries()
	if #opened > 0 then
		local i = 1
		while i <= numEntries() do
			local info = infoAt(i)
			if info and info.isHeader and not info.isCollapsed then
				local key = info.headerSortKey or info.title
				if key ~= nil and want[key] then
					want[key] = nil
					pcall(CollapseQuestHeader, info.questLogIndex or i)
				end
			end
			i = i + 1
		end
	end
	log.ids, log.head, log.onMap = ids, head, onMap
	log.count = max(type(count) == "number" and count or 0, 0)
	if #opened > 0 and #ids < log.count and not rescanned then
		rescanned = true
		scanOwed = true
	end
end

local function logSections()
	local out, byHead = {}, {}
	local onQuest = C_QuestLog.IsOnQuest
	local watchType = C_QuestLog.GetQuestWatchType
	local isWorld = C_QuestLog.IsWorldQuest
	for _, id in ipairs(log.ids) do
		local on = not onQuest or onQuest(id)
		local watched = watchType and watchType(id) ~= nil
		if on and not watched and not (isWorld and isWorld(id)) then
			local h = log.head[id] or ""
			local sec = byHead[h]
			if not sec then
				sec = { name = h ~= "" and h or G_("TRACKER_HEADER_QUESTS", L["Quests"]), group = h, blocks = {} }
				byHead[h] = sec
				out[#out + 1] = sec
			end
			sec.n = (sec.n or 0) + 1
			if not folded[h] then
				local b = questBlock(id, "log", log.onMap[id])
				if b then sec.blocks[#sec.blocks + 1] = b end
			end
		end
	end
	return out
end

local function trackedSection()
	local n = C_QuestLog.GetNumQuestWatches and C_QuestLog.GetNumQuestWatches() or 0
	local blocks = {}
	for i = 1, n do
		local id = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
		local b = id and questBlock(id, "quest", true)
		if b then blocks[#blocks + 1] = b end
	end
	if #blocks == 0 then return nil end
	return { name = G_("TRACKER_HEADER_QUESTS", L["Quests"]), blocks = blocks }
end

local function popupSection()
	if not (GetNumAutoQuestPopUps and GetAutoQuestPopUp) then return nil end
	local blocks = {}
	for i = 1, (GetNumAutoQuestPopUps() or 0) do
		local id, kind = GetAutoQuestPopUp(i)
		local title = id and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
		if type(title) == "string" and title ~= "" and (kind == "COMPLETE" or kind == "OFFER") then
			blocks[#blocks + 1] = { id = id, kind = "popup", pop = kind, title = title, lines = {} }
		end
	end
	if #blocks == 0 then return nil end
	return { name = L["Quest ready"], popup = true, blocks = blocks }
end

local function removePopUp(id)
	local T = QuestObjectiveTracker
	if type(T) == "table" and T.RemoveAutoQuestPopUp then pcall(T.RemoveAutoQuestPopUp, T, id)
	elseif RemoveAutoQuestPopUp then pcall(RemoveAutoQuestPopUp, id) end
end

local function maxWatches()
	local C = type(Constants) == "table" and Constants.QuestWatchConsts
	return type(C) == "table" and type(C.MAX_QUEST_WATCHES) == "number" and C.MAX_QUEST_WATCHES or 25
end

local function canUntrack()
	if QuestUtil and QuestUtil.CanRemoveQuestWatch then
		local ok, can = pcall(QuestUtil.CanRemoveQuestWatch)
		if ok then return can and true or false end
	end
	return true
end

local function autoCompleteReady(id)
	if not (C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)) then return false end
	local i = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
	local info = i and C_QuestLog.GetInfo(i)
	return type(info) == "table" and info.isAutoComplete == true
end

local iconCache = {}
local function questIcon(id, kind, complete)
	if type(id) ~= "number" or not QuestUtil then return nil end
	local key = id .. (complete and "c" or "") .. (kind == "world" and "w" or "")
	local hit = iconCache[key]
	if hit ~= nil then return hit or nil end
	local asset, atlas
	if kind == "world" and QuestUtil.GetWorldQuestAtlasInfo then
		local okT, tag = pcall(C_QuestLog.GetQuestTagInfo, id)
		local ok, a = pcall(QuestUtil.GetWorldQuestAtlasInfo, id, okT and tag or nil, false)
		if ok and type(a) == "string" then asset, atlas = a, true end
	elseif QuestUtil.GetQuestIconActiveForQuestID then
		local ok, a, isAtlas = pcall(QuestUtil.GetQuestIconActiveForQuestID, id, complete and true or false)
		if ok and type(a) == "string" then asset, atlas = a, isAtlas and true or false end
	end
	iconCache[key] = asset and { asset, atlas } or false
	return asset and iconCache[key] or nil
end

local function questItem(id, complete)
	if not (GetQuestLogSpecialItemInfo and C_QuestLog.GetLogIndexForQuestID) then return nil end
	local idx = C_QuestLog.GetLogIndexForQuestID(id)
	if not idx then return nil end
	local ok, link, tex, charges, whenDone = pcall(GetQuestLogSpecialItemInfo, idx)
	if not (ok and type(link) == "string" and tex) then return nil end
	if complete and not whenDone then return nil end
	return link, tex, charges, idx
end

local function collect()
	wipe(iconCache)
	if scanOwed and not mapOpen() then
		scanOwed = false
		scanLog()
	end
	local sections = {}
	local function add(s) if s then sections[#sections + 1] = s end end
	add(popupSection())
	add(scenarioSection())
	add(bonusSection())
	add(worldSection())
	add(trackedSection())
	if ns.Get("qol.trackerLogQuests") then
		for _, s in ipairs(logSections()) do sections[#sections + 1] = s end
	end
	model.sections = sections
	needPaint = true
end

local function countText()
	local maxQ = C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept() or nil
	local n = log.count
	if n == 0 and C_QuestLog.GetNumQuestLogEntries then
		local _, q = C_QuestLog.GetNumQuestLogEntries()
		n = q or 0
	end
	return maxQ and format("%d/%d", n, maxQ) or tostring(n)
end

local function relayout()
	if QT.Embedded() then
		local G = GF()
		if G and G.Layout then G.Layout() end
	elseif F and F:IsShown() then
		QT.RenderAlone()
	end
end

function QT.Untracked(create)
	local st = ns.CharState and ns.CharState()
	if not st then return nil end
	if create and type(st.untrackedQuests) ~= "table" then st.untrackedQuests = {} end
	return type(st.untrackedQuests) == "table" and st.untrackedQuests or nil
end
QT.ours = {}

local function toggleWatch(id, kind)
	if (kind == "world" or kind == "quest") and not canUntrack() then return end
	if kind == "world" and C_QuestLog.RemoveWorldQuestWatch then
		pcall(C_QuestLog.RemoveWorldQuestWatch, id)
	elseif kind == "quest" and C_QuestLog.RemoveQuestWatch then
		QT.Untracked(true)[id] = true
		pcall(C_QuestLog.RemoveQuestWatch, id)
	elseif kind == "log" and C_QuestLog.AddQuestWatch then
		local u = QT.Untracked()
		if u then u[id] = nil end
		pcall(C_QuestLog.AddQuestWatch, id)
	end
end

local function openOnMap(id)
	if InCombatLockdown and InCombatLockdown() then return end
	if QuestMapFrame_OpenToQuestDetails then pcall(QuestMapFrame_OpenToQuestDetails, id) end
end

local function logMenuHere(owner, id)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	pcall(MenuUtil.CreateContextMenu, owner, function(_, root)
		root:SetTag("MENU_QUEST_MAP_LOG_TITLE")
		local watchedNow = C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(id) ~= nil
		if not watchedNow or canUntrack() then
			root:CreateButton(watchedNow and G_("UNTRACK_QUEST", L["Stop tracking"]) or G_("TRACK_QUEST", L["Track"]), function()
				if watchedNow then
					if canUntrack() then C_QuestLog.RemoveQuestWatch(id) end
				elseif C_QuestLog.GetNumQuestWatches() < maxWatches() then
					C_QuestLog.AddQuestWatch(id)
				end
			end)
		end
		local ST = C_SuperTrack
		if ST and ST.GetSuperTrackedQuestID and ST.GetSuperTrackedQuestID() ~= id then
			root:CreateButton(G_("SUPER_TRACK_QUEST", "Focus"), function() ST.SetSuperTrackedQuestID(id) end)
		elseif ST then
			root:CreateButton(G_("STOP_SUPER_TRACK_QUEST", "Remove Focus"), function() ST.SetSuperTrackedQuestID(0) end)
		end
		local share = root:CreateButton(G_("SHARE_QUEST", "Share Quest"), function()
			if QuestMapQuestOptions_ShareQuest then QuestMapQuestOptions_ShareQuest(id)
			elseif QuestLogPushQuest then QuestLogPushQuest(C_QuestLog.GetLogIndexForQuestID(id)) end
		end)
		if not (C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id) and IsInGroup and IsInGroup()) then share:SetEnabled(false) end
		if C_QuestLog.CanAbandonQuest and C_QuestLog.CanAbandonQuest(id) and QuestMapQuestOptions_AbandonQuest then
			root:CreateButton(G_("ABANDON_QUEST", "Abandon Quest"), function() QuestMapQuestOptions_AbandonQuest(id) end)
		end
	end)
end

local function openLogMenu(owner, id)
	owner.questID = id
	if type(QuestMapLogTitleButton_CreateContextMenu) == "function" and pcall(QuestMapLogTitleButton_CreateContextMenu, owner) then return end
	logMenuHere(owner, id)
end
QT.OpenLogMenu = openLogMenu

local function openMenu(owner, id, kind)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
	pcall(MenuUtil.CreateContextMenu, owner, function(_, root)
		if type(title) == "string" and title ~= "" then root:CreateTitle(title) end
		if (kind == "quest" or kind == "world") and canUntrack() then
			root:CreateButton(G_("OBJECTIVES_STOP_TRACKING", L["Stop tracking"]), function() toggleWatch(id, kind) end)
		elseif kind == "log" then
			root:CreateButton(G_("TRACK_QUEST", L["Track"]), function() toggleWatch(id, kind) end)
		end
		root:CreateButton(G_("OBJECTIVES_SHOW_QUEST_MAP", L["Open on map"]), function() openOnMap(id) end)
	end)
end

local function onRowClick(self, button)
	if self.psGroup then
		folded[self.psGroup] = not folded[self.psGroup] or nil
		collect()
		relayout()
		return
	end
	local id, kind = self.psQuest, self.psKind
	if not id then return end
	if kind == "popup" and button ~= "RightButton" then
		if self.psPop == "OFFER" then
			if ShowQuestOffer then pcall(ShowQuestOffer, id) end
		elseif ShowQuestComplete then
			pcall(ShowQuestComplete, id)
		end
		removePopUp(id)
		collect()
		relayout()
		return
	end
	if button ~= "RightButton" and not (IsModifiedClick and IsModifiedClick("QUESTWATCHTOGGLE")) and autoCompleteReady(id) and ShowQuestComplete then
		removePopUp(id)
		pcall(ShowQuestComplete, id)
		collect()
		relayout()
		return
	end
	if button == "RightButton" then
		if kind == "quest" or kind == "log" then openLogMenu(self, id) else openMenu(self, id, kind) end
		return
	end
	if IsModifiedClick and IsModifiedClick("QUESTWATCHTOGGLE") then
		toggleWatch(id, kind)
		return
	end
	openOnMap(id)
end

local function onRowEnter(self)
	if not (self.psQuest or self.psGroup) then return end
	if self.psLit then self.Text:SetTextColor(otColor(self.psLit)) else W.Color(self.Text, "accent") end
	if self.psGroup then
		W.Tooltip(self, "ANCHOR_LEFT", self.Text:GetText() or "", { L["Click: fold or unfold"] })
		return
	end
	if self.psKind == "popup" then
		W.Tooltip(self, "ANCHOR_LEFT", self.Text:GetText() or "", { self.psPop == "OFFER" and L["Click: see the quest"] or L["Click: complete the quest"] })
		return
	end
	local tips = { L["Click: open it on the map"] }
	if self.psKind == "log" then
		tips[2] = format("%s (%s, %s, %s, %s)", L["Right-click: menu"], G_("TRACK_QUEST", L["Track"]),
			G_("SUPER_TRACK_QUEST", "Focus"), G_("SHARE_QUEST", "Share Quest"), G_("ABANDON_QUEST", "Abandon Quest"))
		tips[3] = L["Shift-click: track it"]
	elseif self.psKind == "quest" and canUntrack() then
		tips[2] = format("%s (%s, %s, %s, %s)", L["Right-click: menu"], G_("UNTRACK_QUEST", L["Stop tracking"]),
			G_("SUPER_TRACK_QUEST", "Focus"), G_("SHARE_QUEST", "Share Quest"), G_("ABANDON_QUEST", "Abandon Quest"))
		tips[3] = L["Shift-click: stop tracking at once"]
	elseif self.psKind == "quest" or self.psKind == "world" then
		if canUntrack() then
			tips[2] = L["Right-click: menu (Stop tracking, Open on map)"]
			tips[3] = L["Shift-click: stop tracking at once"]
		else
			tips[2] = L["Right-click: menu (Open on map)"]
			tips[3] = L["The game does not let you stop tracking quests yet (new player area)."]
		end
	end
	W.Tooltip(self, "ANCHOR_LEFT", self.Text:GetText() or "", tips)
end

local function onRowLeave(self)
	if self.psRGB then self.Text:SetTextColor(otColor(self.psRGB))
	elseif self.psColor then W.Color(self.Text, self.psColor) end
	W.HideTooltip(self)
end

local function row()
	used = used + 1
	local r = rows[used]
	if not r then
		r = CreateFrame("Button", nil, S.list)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r.Text = W.Text(r, "body", "text")
		r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
		r.Text:SetWordWrap(true)
		r.Text:SetJustifyH("LEFT")
		r.Text:SetJustifyV("TOP")
		r.Mark = r:CreateTexture(nil, "ARTWORK")
		r.Mark:SetSize(4, 4)
		r.Mark:SetTexture(Theme.Media("white"))
		r.Icon = r:CreateTexture(nil, "ARTWORK")
		r.Glyph = r:CreateTexture(nil, "ARTWORK", nil, 1)
		r.Badge = r:CreateTexture(nil, "ARTWORK", nil, 2)
		r:SetScript("OnClick", onRowClick)
		r:SetScript("OnEnter", onRowEnter)
		r:SetScript("OnLeave", onRowLeave)
		rows[used] = r
	end
	r.psQuest, r.psKind, r.psColor, r.psRGB, r.psLit, r.psGroup, r.psPop = nil, nil, nil, nil, nil, nil, nil
	r.Mark:Hide()
	r.Icon:Hide(); r.Glyph:Hide(); r.Badge:Hide()
	r.psItemQuest = nil
	r:Show()
	return r
end

local ICON = 14
local function setIcon(tex, icon, size)
	tex:ClearAllPoints()
	tex:SetTexCoord(0, 1, 0, 1)
	if icon[2] then tex:SetAtlas(icon[1], false) else tex:SetTexture(icon[1]) end
	tex:SetSize(size, size)
end

local function put(y, indent, role, color, text, quest, kind, width, kit, icon, reserve)
	local r = row()
	if kit then
		if kit.font then r.Text:SetFontObject(kit.font) else Theme.Font(r.Text, role) end
		r.Text:SetTextColor(otColor(kit.ot))
		r.psRGB, r.psLit = kit.ot, kit.lit
	else
		Theme.Font(r.Text, role)
		W.Color(r.Text, color)
		r.psColor = color
	end
	r.psQuest, r.psKind = quest, kind
	r:EnableMouse(quest ~= nil)
	local w = max(40, width - indent)
	local tx = icon and (ICON + 4) or 0
	r.Text:ClearAllPoints()
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", tx, 0)
	r.Text:SetWidth(max(30, w - tx - (reserve or 0)))
	r.Text:SetText(text or "")
	local h = max(12, floor(r.Text:GetStringHeight() + 0.5))
	if icon then
		setIcon(r.Icon, icon, ICON)
		r.Icon:SetPoint("TOPLEFT", r, "TOPLEFT", 0, min(0, -(floor((min(h, 16) - ICON) / 2))) + 1)
		r.Icon:Show()
		h = max(h, ICON)
	end
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", S.list, "TOPLEFT", indent, y)
	r:SetSize(w, h)
	r.psH = h
	if kind == "objective" and not kit then
		r.Mark:ClearAllPoints()
		r.Mark:SetPoint("RIGHT", r.Text, "TOPLEFT", -5, -(h > 14 and 7 or h / 2))
		W.Color(r.Mark, color)
		r.Mark:Show()
	end
	return y - h - LINE_GAP, r
end

CHECK = { "ui-questtracker-tracker-check", true }

local PARTS, BADGE = "Interface\\QuestFrame\\AutoQuest-Parts", 34
putPopup = function(y, indent, b, width, kit, lineFont)
	local complete = b.pop == "COMPLETE"
	local what
	if complete then
		local task = C_QuestLog.IsQuestTask and C_QuestLog.IsQuestTask(b.id)
		what = task and G_("QUEST_WATCH_POPUP_CLICK_TO_COMPLETE_TASK", L["Click to complete quest"]) or G_("QUEST_WATCH_POPUP_CLICK_TO_COMPLETE", L["Click to complete quest"])
	else
		what = G_("QUEST_WATCH_POPUP_QUEST_DISCOVERED", L["Quest discovered!"]) .. " " .. G_("QUEST_WATCH_POPUP_CLICK_TO_VIEW", L["Click to view quest"])
	end
	local KP = kit and { font = lineFont, ot = "NormalHighlight", lit = "HeaderHighlight" } or nil
	local text = b.title .. "\n|cffffd100" .. what .. "|r"
	local r
	y, r = put(y, indent, "name", "text", text, b.id, "popup", width, KP)
	local w = max(40, width - indent)
	r.Text:ClearAllPoints()
	r.Text:SetPoint("LEFT", r, "LEFT", BADGE + 6, 0)
	r.Text:SetWidth(max(30, w - BADGE - 6))
	local h = max(BADGE, floor(r.Text:GetStringHeight() + 0.5))
	r:SetSize(w, h)
	local campaign = false
	if C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification and Enum and Enum.QuestClassification then
		local ok, c = pcall(C_QuestInfoSystem.GetQuestClassification, b.id)
		campaign = ok and c == Enum.QuestClassification.Campaign
	end
	local bg = r.Icon
	bg:ClearAllPoints()
	bg:SetPoint("LEFT", r, "LEFT", 0, 0)
	bg:SetSize(BADGE, BADGE)
	if campaign then
		bg:SetTexCoord(0, 1, 0, 1)
		bg:SetAtlas("AutoQuest-Badge-Campaign", false)
		r.Glyph:Hide()
	else
		bg:SetTexture(PARTS)
		bg:SetTexCoord(0.30273438, 0.41992188, 0.01562500, 0.95312500)
		local g = r.Glyph
		g:SetTexture(PARTS)
		if complete then
			g:SetTexCoord(0.17578125, 0.21289063, 0.01562500, 0.53125000)
		else
			g:SetTexCoord(0.13476563, 0.17187500, 0.01562500, 0.53125000)
		end
		g:ClearAllPoints()
		g:SetPoint("CENTER", bg, "CENTER", 0.5, 0)
		g:SetSize(floor(BADGE * 19 / 60 + 0.5), floor(BADGE * 33 / 60 + 0.5))
		g:Show()
	end
	bg:Show()
	r.psPop = b.pop
	local extra = h - (r.psH or h)
	return y - max(0, extra), r
end

local itemButtons, itemsOwed = {}, false
local function itemButton(i)
	local b = itemButtons[i]
	if b then return b end
	b = CreateFrame("Button", "NolvusQuestItemButton" .. i, S.list, "SecureActionButtonTemplate")
	b:SetSize(ITEM_SIZE, ITEM_SIZE)
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("type", "item")
	b.icon = b:CreateTexture(nil, "BORDER")
	b.icon:SetAllPoints()
	b.Count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	b.Count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	b.Cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.Cooldown:SetAllPoints()
	local n = b:CreateTexture(nil, "OVERLAY")
	n:SetAtlas("UI-QuestTrackerButton-QuestItem-Frame", false)
	n:SetPoint("CENTER")
	n:SetSize(ITEM_SIZE * 42 / 26, ITEM_SIZE * 42 / 26)
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:SetScript("OnEnter", function(self)
		if not self.psIndex then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		pcall(GameTooltip.SetQuestLogSpecialItem, GameTooltip, self.psIndex)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:Hide()
	itemButtons[i] = b
	return b
end

local function itemCooldown(b)
	if not (b.psIndex and GetQuestLogSpecialItemCooldown) then return end
	local ok, start, dur, enable = pcall(GetQuestLogSpecialItemCooldown, b.psIndex)
	if ok and start and CooldownFrame_Set then pcall(CooldownFrame_Set, b.Cooldown, start, dur, enable) end
end

local function placeItems(list)
	if InCombatLockdown and InCombatLockdown() then
		itemsOwed = true
		for _, b in ipairs(itemButtons) do if b:IsShown() then itemCooldown(b) end end
		return
	end
	itemsOwed = false
	for i, it in ipairs(list) do
		local link, tex, charges, idx = questItem(it.quest)
		local b = itemButton(i)
		if link then
			b:SetAttribute("item", link)
			b.psIndex, b.psQuest = idx, it.quest
			b.icon:SetTexture(tex)
			b.Count:SetText((charges and charges > 1) and charges or "")
			b:ClearAllPoints()
			b:SetPoint("TOPRIGHT", it.row, "TOPRIGHT", 0, 2)
			itemCooldown(b)
			b:Show()
		else
			b:Hide()
		end
	end
	for i = #list + 1, #itemButtons do
		local b = itemButtons[i]
		b:Hide()
		b:SetAttribute("item", nil)
		b.psIndex, b.psQuest = nil, nil
	end
end

local function paint(width)
	local items = {}
	local kit = kitLook()
	local lineFont = kit and fontObj("ObjectiveTrackerLineFont", "GameFontHighlight")
	local headFont = kit and fontObj("ObjectiveTrackerHeaderFont", "GameFontNormalMed2", "GameFontNormal")
	local KS = kit and { font = headFont, ot = "HeaderHighlight" } or nil
	local KG = kit and { font = headFont, ot = "Header", lit = "HeaderHighlight" } or nil
	local KD = kit and { font = lineFont, ot = "Complete" } or nil
	local BI = kit and 12 or 0
	local dash = (type(QUEST_DASH) == "string" and QUEST_DASH) or "- "
	local super = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID() or 0
	used = 0
	local y = 0
	local sections = model.sections
	if #sections == 0 then
		y = put(y, BI, "small", "textDim", (log.count or 0) > 0 and L["No tracked quests."] or L["No quests in your quest log."], nil, nil, width, KD)
	end
	for si, sec in ipairs(sections) do
		if si > 1 then y = y - FS.QT_GROUP_GAP end
		local r
		if sec.group then
			local mark = folded[sec.group] and "+ " or "- "
			y, r = put(y, 0, "caption", "textDim", format("%s%s  (%d)", mark, sec.name, sec.n or #sec.blocks), nil, nil, width, KG)
			r.psGroup = sec.group
			r:EnableMouse(true)
		else
			y = put(y, 0, "caption", "accent", sec.name, nil, nil, width, KS)
		end
		y = y - FS.QT_ZONE_GAP
		if sec.popup then
			for _, b in ipairs(sec.blocks) do
				y, r = putPopup(y, BI, b, width, kit, lineFont)
				y = y - BLOCK_GAP
			end
		end
		for _, b in ipairs(sec.popup and {} or sec.blocks) do
			local isSuper = b.id and b.id == super
			local color = isSuper and "accent" or (b.complete and "success" or "quest")
			local KT = kit and { font = lineFont, ot = isSuper and "HeaderHighlight" or (b.complete and "Complete" or "Header"), lit = "HeaderHighlight" } or nil
			local link = b.id and b.kind ~= "scenario" and questItem(b.id, b.complete)
			local icon = b.id and (b.kind == "quest" or b.kind == "log" or b.kind == "world") and questIcon(b.id, b.kind, b.complete) or nil
			y, r = put(y, BI, "name", color, b.title, b.id, b.kind, width, KT, icon, link and (ITEM_SIZE + 4) or nil)
			if link then
				r.psItemQuest = b.id
				items[#items + 1] = { row = r, quest = b.id, link = link }
			end
			if isSuper and not kit and not icon then
				r.Mark:ClearAllPoints()
				r.Mark:SetPoint("RIGHT", r.Text, "TOPLEFT", -4, -7)
				W.Color(r.Mark, "accent")
				r.Mark:Show()
			end
			-- the objectives QT_INDENT in from the title's text (FlareUI: INDENT + the title's icon room)
			local OI = BI + (icon and (ICON + 4) or 0) + FS.QT_INDENT
			for _, line in ipairs(b.lines) do
				local done = line.color == "success" and line.check
				if kit then
					local key = (line.color == "danger" and "Failed") or (line.color == "success" and "Complete") or "Normal"
					y = put(y, OI, "note", line.color, done and line.text or (dash .. line.text), nil, done and "check" or "objective", width, { font = lineFont, ot = key }, done and CHECK or nil)
				else
					y = put(y, done and OI - FS.QT_INDENT or OI, "note", line.color, line.text, nil, done and "check" or "objective", width, nil, done and CHECK or nil)
				end
			end
			y = y - BLOCK_GAP
		end
	end
	for i = used + 1, #rows do rows[i]:Hide() end
	local okI, errI = pcall(placeItems, items)
	if not okI and geterrorhandler then geterrorhandler()(errI) end
	return floor(-y + 0.5)
end

---------------------------------------------------------------------------
-- The section
---------------------------------------------------------------------------

local function thumb()
	local sc, bar = S.scroll, S.Bar
	local t = bar.Thumb
	local range = sc:GetVerticalScrollRange() or 0
	local h = sc:GetHeight() or 0
	if range <= 0.5 or h <= 0 or not sc:IsShown() then bar:Hide(); return end
	bar:Show()
	local inset = bar.psInset or 0
	local track = max(1, h - 2 * inset)
	local th = max(16, track * h / (h + range))
	local off = (track - th) * ((sc:GetVerticalScroll() or 0) / range)
	t:ClearAllPoints()
	t:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, -(inset + off))
	t:SetHeight(th)
	t:Show()
end

local function toggle()
	collapsed = not collapsed
	relayout()
end

local function build()
	if S then return S end
	S = CreateFrame("Frame", "NolvusQuestSection", UIParent)
	S:SetSize(300, HEAD_H)
	local head = CreateFrame("Frame", nil, S)
	head:SetPoint("TOPLEFT", S, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", S, "TOPRIGHT", 0, 0)
	head:SetHeight(HEAD_H)
	S.head = head
	S.Top = W.Divider(head)
	S.Top:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
	S.Top:SetPoint("TOPRIGHT", head, "TOPRIGHT", 0, 0)
	head.Bg = head:CreateTexture(nil, "BACKGROUND")
	head.Bg:SetPoint("CENTER", head, "CENTER", 0, 0)
	head.Bg:Hide()
	head.Title = W.Text(head, "title", "title")
	head.Count = W.Text(head, "number", "textDim")
	head.Toggle = W.IconButton(head, "chevron-up", 22, L["Collapse or expand the quest tracker"], toggle, 11)
	head.Toggle:SetPoint("RIGHT", head, "RIGHT", -6, 0)
	head.Min = CreateFrame("Button", nil, head)
	head.Min:SetSize(18, 19)
	head.Min:SetPoint("RIGHT", head, "RIGHT", -6, 0)
	head.Min:SetNormalAtlas("ui-questtrackerbutton-collapse-all")
	head.Min:SetPushedAtlas("ui-questtrackerbutton-collapse-all-pressed")
	head.Min:SetHighlightAtlas("ui-questtrackerbutton-red-highlight", "ADD")
	head.Min:SetScript("OnClick", toggle)
	head.Min:Hide()
	local sc = CreateFrame("ScrollFrame", nil, S)
	sc:SetPoint("TOPLEFT", head, "BOTTOMLEFT", PAD, -LIST_TOP)
	sc:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", -PAD, -LIST_TOP)
	sc:SetHeight(1)
	sc:EnableMouseWheel(true)
	sc:SetScript("OnMouseWheel", function(self, delta)
		local range = self:GetVerticalScrollRange() or 0
		self:SetVerticalScroll(max(0, min(range, (self:GetVerticalScroll() or 0) - delta * WHEEL)))
		thumb()
	end)
	S.scroll = sc
	S.list = CreateFrame("Frame", nil, sc)
	S.list:SetSize(1, 1)
	sc:SetScrollChild(S.list)
	-- a real scrollbar beside the list (the game's MinimalScrollBar art: track, thumb, arrows)
	S.Bar = CreateFrame("Frame", nil, S)
	S.Bar:SetWidth(8)
	S.Bar:SetPoint("TOPLEFT", sc, "TOPRIGHT", 2, -4)
	S.Bar:SetPoint("BOTTOMLEFT", sc, "BOTTOMRIGHT", 2, 4)
	S.Bar.psScroll = sc
	S.Bar.Thumb = S.Bar:CreateTexture(nil, "OVERLAY")
	S.Bar.psThumb = S.Bar.Thumb
	if Theme.GameScrollbar then
		Theme.GameScrollbar(S.Bar)
	else
		S.Bar.Thumb:SetColorTexture(0.6, 0.6, 0.6, 1)
		S.Bar.Thumb:SetWidth(4)
	end
	S.Bar:Hide()
	S:Hide()
	return S
end

local function paintHead(kit, alone)
	local head = S.head
	local hh = (kit and alone) and KIT_HEAD_H or HEAD_H
	head:SetHeight(hh)
	head.Title:SetText(G_("OBJECTIVES_TRACKER_LABEL", L["Objectives"]))
	head.Count:SetText(countText())
	head.Bg:SetShown(kit and alone)
	if kit and alone then head.Bg:SetAtlas("ui-questtracker-primary-objective-header", true) end
	head.Min:SetShown(kit)
	head.Toggle:SetShown(not kit)
	S.Top:SetShown(not kit and not alone)
	local btn = kit and head.Min or head.Toggle
	head.Count:ClearAllPoints()
	head.Count:SetPoint("RIGHT", btn, "LEFT", -6, 0)
	head.Title:ClearAllPoints()
	head.Title:SetPoint("LEFT", head, "LEFT", kit and FS.QT_ART_TEXT or PAD, 0)
	head.Title:SetPoint("RIGHT", head.Count, "LEFT", -6, 0)
	head.Title:SetJustifyH("LEFT")
	if kit then
		local hf = fontObj("ObjectiveTrackerHeaderFont", "GameFontNormalMed2", "GameFontNormal")
		if hf then head.Title:SetFontObject(hf) end
		head.Title:SetTextColor(otColor("HeaderHighlight"))
		local lf = fontObj("ObjectiveTrackerLineFont", "GameFontHighlight")
		if lf then head.Count:SetFontObject(lf) end
		head.Count:SetTextColor(otColor("Normal"))
		local a = collapsed and "ui-questtrackerbutton-expand-all" or "ui-questtrackerbutton-collapse-all"
		head.Min:SetNormalAtlas(a)
		head.Min:SetPushedAtlas(a .. "-pressed")
	else
		Theme.Font(head.Title, "title")
		W.Color(head.Title, "title")
		Theme.Font(head.Count, "number")
		W.Color(head.Count, "textDim")
		head.Toggle.psIconName = collapsed and "chevron-down" or "chevron-up"
		head.Toggle.Icon:SetTexture(Theme.Media(Theme.Icon(head.Toggle.psIconName)))
	end
	return hh
end

function QT.Section(parent)
	build()
	if parent and S:GetParent() ~= parent then S:SetParent(parent) end
	S:Show()
	return S
end

function QT.HideSection(parent)
	if S and (not parent or S:GetParent() == parent) then S:Hide() end
end

function QT.LayoutIn(width, avail, alone)
	build()
	local kit = kitLook()
	local hh = paintHead(kit, alone)
	local inner = max(40, floor(width - PAD * 2 + 0.5))
	if needPaint or paintedW ~= inner then
		natural = paint(inner)
		paintedW, needPaint = inner, false
	end
	S.list:SetSize(inner, max(1, natural))
	local h = hh
	if collapsed then
		S.scroll:Hide()
		S.psRoom = nil
	else
		local room = avail and max(QMIN, floor(avail - hh - LIST_TOP - FOOT)) or natural
		local shown = min(natural, room)
		S.psRoom = room
		S.scroll:SetHeight(max(1, shown))
		S.scroll:Show()
		if S.scroll.UpdateScrollChildRect then S.scroll:UpdateScrollChildRect() end
		local range = S.scroll:GetVerticalScrollRange() or 0
		if (S.scroll:GetVerticalScroll() or 0) > range then S.scroll:SetVerticalScroll(range) end
		h = hh + LIST_TOP + shown + FOOT
	end
	thumb()
	h = floor(h + 0.5)
	S:SetHeight(h)
	S.psH = h
	return h
end

---------------------------------------------------------------------------
-- On its own (the guide window hidden)
---------------------------------------------------------------------------

local function buildAlone()
	if F then return F end
	F = CreateFrame("Frame", "NolvusQuestTracker", UIParent)
	F:SetFrameStrata("MEDIUM")
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetSize(300, HEAD_H)
	F.psGuide = true
	Theme.Skin(F, "window")
	F:SetMovable(true)
	F:RegisterForDrag("LeftButton")
	F:SetScript("OnDragStart", function(self)
		if ns.Get("ui.locked") then return end
		self.psDragging = true
		self:StartMoving()
	end)
	F:SetScript("OnDragStop", function(self)
		if not self.psDragging then return end
		self.psDragging = nil
		self:StopMovingOrSizing()
		local T = TS()
		if T and T.SaveDrag then T.SaveDrag(self) end
	end)
	-- a skin's title bar drags through these too (Lock window, and the spot is saved)
	F.psDragStart = function() F:GetScript("OnDragStart")(F) end
	F.psDragStop = function() F:GetScript("OnDragStop")(F) end
	F:Hide()
	return F
end

local function aloneWidth()
	if kitLook() then return KIT_W end
	return ns.Get("ui.width") or 300
end

function QT.RenderAlone()
	if not F then return end
	local kit = kitLook()
	if (F.psBare and true or false) ~= kit then
		F.psBare = kit or nil
		Theme.Repaint(F)
	end
	local wd = aloneWidth()
	F:SetWidth(wd)
	S:ClearAllPoints()
	S:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
	S:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
	local top = F:GetTop()
	local room = top and max(120, top - 60) or 600
	F:SetHeight(QT.LayoutIn(wd, room, true))
end

local function placeAlone()
	local T = TS()
	F:SetScale(ns.Get("ui.scale") or 1)
	F:ClearAllPoints()
	if T and T.Place then
		T.Place(F)
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -64, -240)
	end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local EVENTS = { "QUEST_AUTOCOMPLETE", "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED",
	"QUEST_TURNED_IN", "SUPER_TRACKING_CHANGED", "SCENARIO_UPDATE", "SCENARIO_CRITERIA_UPDATE",
	"SCENARIO_COMPLETED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED",
	"PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN" }
local RESCAN = { QUEST_ACCEPTED = true, QUEST_REMOVED = true, QUEST_TURNED_IN = true,
	ZONE_CHANGED_NEW_AREA = true, PLAYER_ENTERING_WORLD = true }

local function flush()
	queued = false
	if not dirty then return end
	dirty = false
	if not QT.Active() then return end
	local ok, err = pcall(function()
		collect()
		if QT.Embedded() then
			if not (S and S:IsShown() and paintedW) then
				local G = GF()
				if G and G.Layout then G.Layout() end
				return
			end
			local before, room = natural, S.psRoom
			natural = paint(paintedW)
			needPaint = false
			local same = natural == before or (room and before >= room and natural >= room)
			if same and not collapsed then
				S.list:SetSize(paintedW, max(1, natural))
				if S.scroll.UpdateScrollChildRect then S.scroll:UpdateScrollChildRect() end
				paintHead(kitLook(), false)
				thumb()
			elseif collapsed then
				paintHead(kitLook(), false)
			else
				local G = GF()
				if G and G.Layout then G.Layout() end
			end
		elseif F and F:IsShown() then
			QT.RenderAlone()
		end
	end)
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function mark()
	dirty = true
	if queued then return end
	queued = true
	C_Timer.After(0.15, flush)
end
QT.Mark = mark

local function onEvent(event, questID)
	if event == "BAG_UPDATE_COOLDOWN" then
		for _, b in ipairs(itemButtons) do if b:IsShown() then itemCooldown(b) end end
		return
	end
	if event == "PLAYER_REGEN_ENABLED" then
		if not itemsOwed then return end
		needPaint = true
	end
	if event == "QUEST_AUTOCOMPLETE" and type(questID) == "number" and AddAutoQuestPopUp then
		pcall(AddAutoQuestPopUp, questID, "COMPLETE")
	end
	if RESCAN[event] then
		scanOwed = true
		rescanned = false
	end
	mark()
end

local function setEvents(on)
	if on == eventsOn then return end
	eventsOn = on
	for _, e in ipairs(EVENTS) do
		if on then ns.RegisterEvent(e, onEvent) else ns.UnregisterEvent(e, onEvent) end
	end
end

local mapHooked = false
local function hookMap()
	if mapHooked then return end
	local M = WorldMapFrame
	if not (M and M.HookScript) then return end
	mapHooked = true
	M:HookScript("OnHide", function() if scanOwed and eventsOn then mark() end end)
end

function QT.Refresh()
	if not ns.IsLoggedIn() then return end
	if not QT.Active() then
		if F then F:Hide() end
		if S then S:Hide() end
		setEvents(false)
		return
	end
	build()
	hookMap()
	setEvents(true)
	local ok, err = pcall(collect)
	if not ok and geterrorhandler then geterrorhandler()(err) end
	if QT.Embedded() then
		if F then F:Hide() end
		local G = GF()
		if G and G.Layout then G.Layout() end
	else
		buildAlone()
		S:SetParent(F)
		S:Show()
		placeAlone()
		F:Show()
		ok, err = pcall(QT.RenderAlone)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end

local function hookGuide()
	local G = GF()
	if not (G and G.frame) or QT.hooked then return end
	QT.hooked = true
	G.frame:HookScript("OnShow", function() QT.Refresh() end)
	G.frame:HookScript("OnHide", function() QT.Refresh() end)
end

local function refreshAll()
	hookGuide()
	QT.Refresh()
end

ns.On("SETTING_CHANGED", function(path)
	if not ns.IsLoggedIn() then return end
	if path == "qol.hideQuestTracker" or path == "qol.trackerLogQuests" or path == "qol" or path == "ui.shown" or path == "ui.width" or path == "ui.scale" or path == "ui" or path == "" then refreshAll() end
end)
ns.On("GUIDE_SHOWN", refreshAll)
ns.On("GUIDE_CHANGED", refreshAll)
ns.OnLogin(function() C_Timer.After(0, refreshAll) end)
Theme.OnChanged(function()
	needPaint = true
	if S and S:IsShown() then mark() end
end)

---------------------------------------------------------------------------
-- Every quest in the log is tracked
---------------------------------------------------------------------------
local AW = { owed = false, queued = false }
QT.auto = AW

local function watched(q)
	return C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(q) ~= nil
end

function AW.StepQuests()
	local out = {}
	local E = ns.Engine
	if not (E and E.GetGuide and E.GetStepIndex) then return out end
	local g, i = E.GetGuide(), E.GetStepIndex()
	local step = g and i and g.steps and g.steps[i]
	for _, goal in ipairs(step and step.goals or {}) do
		local q = goal.quest
		if type(q) == "number" and q > 0 and goal.t ~= "accept" and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q) then
			out[#out + 1] = q
		end
	end
	return out
end

local function logQuests()
	if not mapOpen() then
		scanLog()
		scanOwed = false
	end
	return log.ids
end

function AW.Run()
	AW.queued = false
	if not (C_QuestLog and C_QuestLog.AddQuestWatch and C_QuestLog.GetNumQuestWatches) then return 0 end
	if InCombatLockdown and InCombatLockdown() then
		AW.owed = true
		return 0
	end
	AW.owed = false
	local untracked = QT.Untracked() or {}
	local room = maxWatches() - (C_QuestLog.GetNumQuestWatches() or 0)
	local added, seen = 0, {}
	local function add(q, force)
		if seen[q] then return end
		seen[q] = true
		if watched(q) or (untracked[q] and not force) then return end
		if room <= 0 then return end
		QT.ours[q] = true
		local ok, did = pcall(C_QuestLog.AddQuestWatch, q)
		QT.ours[q] = nil
		if ok and did ~= false and watched(q) then
			room = room - 1
			added = added + 1
		end
	end
	for _, q in ipairs(AW.StepQuests()) do add(q, true) end
	local isWorld = C_QuestLog.IsWorldQuest
	for _, q in ipairs(logQuests()) do
		if not (isWorld and isWorld(q)) and (not C_QuestLog.IsOnQuest or C_QuestLog.IsOnQuest(q)) then add(q, false) end
	end
	local inLog = {}
	for _, q in ipairs(log.ids) do inLog[q] = true end
	for q in pairs(untracked) do
		if not inLog[q] and not (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q)) then untracked[q] = nil end
	end
	if added > 0 and QT.Active() then mark() end
	return added
end

function AW.Queue(delay)
	if AW.queued then return end
	AW.queued = true
	ns.After(delay or 0.3, function()
		local ok, err = pcall(AW.Run)
		if not ok then
			AW.queued = false
			if geterrorhandler then geterrorhandler()(err) end
		end
	end)
end

ns.RegisterEvent("QUEST_ACCEPTED", function(_, a, b)
	local q = type(b) == "number" and b or a
	local u = QT.Untracked()
	if u and type(q) == "number" then u[q] = nil end
	scanOwed = true
	AW.Queue(0.3)
end)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function() scanOwed = true AW.Queue(2) end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() if AW.owed then AW.Queue(0.5) end end)
ns.RegisterEvent("QUEST_WATCH_LIST_CHANGED", function(_, q, added)
	if type(q) ~= "number" or QT.ours[q] then return end
	if added == true then
		local u = QT.Untracked()
		if u then u[q] = nil end
		return
	end
	if added ~= false then return end
	if C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q) then
		QT.Untracked(true)[q] = true
		AW.Queue(0.3)
	end
end)
ns.On("STEP_CHANGED", function() AW.Queue(0.3) end)
ns.On("GUIDE_CHANGED", function() AW.Queue(0.3) end)
