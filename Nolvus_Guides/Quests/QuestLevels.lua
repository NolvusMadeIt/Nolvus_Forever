local ADDON, ns = ...

local Q = ns.QuestDB
local readable = ns.Compat.Readable
local type, pairs, tostring, select, find, sub, max = type, pairs, tostring, select, string.find, string.sub, math.max

local KIND_FIXED = 1
local KIND_GOSSIP = 2
local KIND_GREETING = 3
local KIND_FLOW = 4

local enabled = false

local weak = { __mode = "k" }
local questOf = setmetatable({}, weak)
local levelOf = setmetatable({}, weak)
local kindOf = setmetatable({}, weak)
local origText = setmetatable({}, weak)
local ourText = setmetatable({}, weak)

local TAG, TAG_ELITE, PREFIX, PREFIX_ELITE = {}, {}, {}, {}

local function tags(level)
	local tag = TAG[level]
	if not tag then
		local s = tostring(level)
		tag = "[" .. s .. "]"
		TAG[level], TAG_ELITE[level] = tag, "[" .. s .. "+]"
		PREFIX[level], PREFIX_ELITE[level] = tag .. " ", "[" .. s .. "+] "
	end
	return tag, TAG_ELITE[level]
end

local LEAD = { "^|c%x%x%x%x%x%x%x%x", "^|cn[%w_]+:", "^|A.-|a", "^|T.-|t", "^|H.-|h.-|h", "^ +" }

local function bodyStart(text)
	local pos, moved = 1, true
	while moved do
		moved = false
		for i = 1, #LEAD do
			local _, e = find(text, LEAD[i], pos)
			if e then
				pos, moved = e + 1, true
				break
			end
		end
	end
	return pos
end

local function valid(level)
	return type(level) == "number" and level > 0
end

local function levelFor(obj, q)
	local level = levelOf[obj]
	if valid(level) then return level end
	local QL = C_QuestLog
	if QL and QL.GetQuestDifficultyLevel then
		level = readable(QL.GetQuestDifficultyLevel(q))
		if valid(level) then return level end
	end
	if Q.IsLoaded() then
		local r = Q.QuestRecord(q)
		level = r and r[Q.F.LEVEL]
		if valid(level) then return level end
	end
	return nil
end

local function relayout(obj, kind)
	if kind == KIND_GOSSIP then
		if obj.Resize then obj:Resize() end
	elseif kind == KIND_GREETING then
		local icon = obj.Icon
		obj:SetHeight(max((obj:GetTextHeight() or 0) + 2, icon and icon:GetHeight() or 0))
	end
end

local function apply(obj, noGrow)
	local q = questOf[obj]
	if not q then return end
	local text = readable(obj:GetText())
	if type(text) ~= "string" or text == "" or text == ourText[obj] then return end
	local level = levelFor(obj, q)
	if not level then return end
	local tag, tagElite = tags(level)
	if find(text, tag, 1, true) or find(text, tagElite, 1, true) then return end
	local QL = C_QuestLog
	local elite = QL and QL.IsEliteQuest and readable(QL.IsEliteQuest(q)) == true
	local prefix = elite and PREFIX_ELITE[level] or PREFIX[level]
	local at = bodyStart(text)
	local new = at == 1 and prefix .. text or sub(text, 1, at - 1) .. prefix .. sub(text, at)
	local kind = kindOf[obj]
	local measure = (noGrow or kind == KIND_FIXED) and (obj.GetNumLines and obj or obj.GetFontString and obj:GetFontString())
	local lines = measure and measure:GetNumLines()
	obj:SetText(new)
	if lines and measure:GetNumLines() > lines then
		obj:SetText(text)
		return
	end
	origText[obj], ourText[obj] = text, new
	relayout(obj, kind)
end

local function restore(obj)
	local ours = ourText[obj]
	if ours and readable(obj:GetText()) == ours then
		obj:SetText(origText[obj])
		relayout(obj, kindOf[obj])
	end
	ourText[obj], origText[obj] = nil, nil
end

local function mark(obj, kind, q, level)
	if not obj then return end
	ourText[obj], origText[obj] = nil, nil
	q = readable(q)
	if type(q) ~= "number" or q <= 0 then
		questOf[obj] = nil
		return
	end
	questOf[obj], kindOf[obj], levelOf[obj] = q, kind, readable(level) or false
	if enabled then apply(obj, false) end
end

---------------------------------------------------------------------------
-- Surfaces
---------------------------------------------------------------------------

local function onLogUpdate()
	local pool = QuestScrollFrame and QuestScrollFrame.titleFramePool
	if not pool then return end
	for button in pool:EnumerateActive() do
		local info = button.info
		mark(button.Text, KIND_FIXED, button.questID, info and info.difficultyLevel)
	end
end

local function onTrackerUpdate(module, quest)
	if not (quest and quest.GetID and module.GetExistingBlock) then return end
	local q = readable(quest:GetID())
	if type(q) ~= "number" then return end
	local block = module:GetExistingBlock(q)
	if block and block.HeaderText then mark(block.HeaderText, KIND_FIXED, q, nil) end
end

local function onGossipSetup(button, questInfo)
	if type(questInfo) ~= "table" then return end
	mark(button, KIND_GOSSIP, questInfo.questID, questInfo.questLevel)
end

local function onGreetingShow()
	local pool = QuestFrameGreetingPanel and QuestFrameGreetingPanel.titleButtonPool
	if not pool then return end
	for button in pool:EnumerateActive() do
		local i = button:GetID()
		local q
		if button.isActive == 1 then
			q = GetActiveQuestID and GetActiveQuestID(i)
		elseif GetAvailableQuestInfo then
			q = select(5, GetAvailableQuestInfo(i))
		end
		mark(button, KIND_GREETING, q, nil)
	end
end

local function onInfoDisplay(template)
	local elements = type(template) == "table" and template.elements
	if type(elements) ~= "table" or not QuestInfoTitleHeader then return end
	local hasTitle = false
	for i = 1, #elements, 3 do
		if elements[i] == QuestInfo_ShowTitle then
			hasTitle = true
			break
		end
	end
	if not hasTitle then return end
	local q
	if template.questLog then
		q = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
	else
		q = GetQuestID and GetQuestID()
	end
	mark(QuestInfoTitleHeader, KIND_FLOW, q, nil)
end

local SURFACES = {
	{
		ready = function()
			return type(QuestLogQuests_Update) == "function" and QuestScrollFrame ~= nil
		end,
		install = function() hooksecurefunc("QuestLogQuests_Update", onLogUpdate) end,
	},
	{
		ready = function() return type(QuestObjectiveTracker) == "table" and QuestObjectiveTracker.UpdateSingle ~= nil end,
		install = function() hooksecurefunc(QuestObjectiveTracker, "UpdateSingle", onTrackerUpdate) end,
	},
	{
		ready = function()
			return type(CampaignQuestObjectiveTracker) == "table" and CampaignQuestObjectiveTracker.UpdateSingle ~= nil
		end,
		install = function() hooksecurefunc(CampaignQuestObjectiveTracker, "UpdateSingle", onTrackerUpdate) end,
	},
	{
		ready = function()
			return type(GossipAvailableQuestButtonMixin) == "table" and type(GossipActiveQuestButtonMixin) == "table"
		end,
		install = function()
			hooksecurefunc(GossipAvailableQuestButtonMixin, "Setup", onGossipSetup)
			hooksecurefunc(GossipActiveQuestButtonMixin, "Setup", onGossipSetup)
		end,
	},
	{
		ready = function()
			return QuestFrameGreetingPanel ~= nil and type(QuestFrameGreetingPanel_OnShow) == "function"
		end,
		install = function()
			QuestFrameGreetingPanel:HookScript("OnShow", onGreetingShow)
			hooksecurefunc("QuestFrameGreetingPanel_OnShow", onGreetingShow)
		end,
	},
	{
		ready = function() return type(QuestInfo_Display) == "function" end,
		install = function() hooksecurefunc("QuestInfo_Display", onInfoDisplay) end,
	},
}

local pending = #SURFACES

local function installReady()
	for i = 1, #SURFACES do
		local s = SURFACES[i]
		if not s.done and s.ready() then
			s.done = true
			pending = pending - 1
			s.install()
		end
	end
	return pending == 0
end

local function onAddonLoaded()
	if installReady() then ns.UnregisterEvent("ADDON_LOADED", onAddonLoaded) end
end

---------------------------------------------------------------------------
-- Setting
---------------------------------------------------------------------------

local function sync()
	local on = ns.Get("qol.questLevels") and true or false
	if on == enabled then return end
	enabled = on
	if on then
		for obj in pairs(kindOf) do apply(obj, true) end
	else
		for obj in pairs(ourText) do restore(obj) end
	end
end

ns.On("SETTING_CHANGED", function(path)
	if path == "qol.questLevels" or path == "qol" or path == "" then sync() end
end)

ns.OnInit(function()
	enabled = ns.Get("qol.questLevels") and true or false
	if ns.GamepadUI() then return end
	if not installReady() then ns.RegisterEvent("ADDON_LOADED", onAddonLoaded) end
end)
