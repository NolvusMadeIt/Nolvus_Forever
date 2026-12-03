






















local ADDON, ns = (...), NolvusQuests
local Q = ns.QuestDB
local Slots = ns.BagSlots
local type, tonumber = type, tonumber

local ICON = "Interface/GossipFrame/ActiveQuestIcon"
local SIZE = 16
local BORDER = "Interface\\Buttons\\UI-ActionButton-Border"
local BORDER_SCALE = 1.9


local function isOn()
	return Q.IsRunning() and ns.Get("qol.questBagMarks") and not ns.Hidden() and true or false
end




function Q.IsItemNeeded(itemID)
	return Q.IsRunning() and (Q.ObjectivesForItem(itemID) ~= nil or Q.IsItemNeededAhead(itemID)) or false
end

function Q.BagMarkShown(itemID)
	return itemID ~= nil and isOn() and Q.IsItemNeeded(itemID) or false
end


function Q.IsObsoleteQuestItem(itemID)
	local client = ns.QoL and ns.QoL.Client
	if not (itemID and Q.IsRunning() and client and client.ItemClass) then return false end
	if client.ItemClass(itemID) ~= client.CLASS_QUEST or Q.IsItemNeeded(itemID) then return false end
	local kept = ns.QoL and ns.QoL.Kept
	if kept and kept(itemID) then return false end
	local log = C_QuestLog
	if not (log and log.IsOnQuest and log.IsQuestFlaggedCompleted and log.IsRepeatableQuest) then return false end
	local quests = Q.ItemQuests(itemID)
	if not quests then return false end
	for i = 1, #quests do
		local q = quests[i]
		if log.IsOnQuest(q) or not log.IsQuestFlaggedCompleted(q) or log.IsRepeatableQuest(q) ~= false then return false end
	end
	return true
end

local marks = setmetatable({}, { __mode = "k" })
local borders = setmetatable({}, { __mode = "k" })

local function borderFor(button, cache, parent)
	local t = cache[button]
	if t then return t end
	t = (parent or button):CreateTexture(nil, "OVERLAY", nil, 2)
	local w, h = button:GetSize()
	t:SetSize((w and w > 0 and w or 37) * BORDER_SCALE, (h and h > 0 and h or 37) * BORDER_SCALE)
	t:SetPoint("CENTER", button, "CENTER")
	t:SetTexture(BORDER)
	t:SetVertexColor(1, 0.12, 0.12, 1)
	t:SetBlendMode("ADD")
	cache[button] = t
	return t
end

local function markFor(button)
	local t = marks[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, 3)
	t:SetSize(SIZE, SIZE)
	t:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
	t:SetTexture(ICON)
	marks[button] = t
	return t
end





local function needed(link)
	local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
	return id and Q.IsItemNeeded(id) or false
end


local WIDGET = "nolvusquests_quest_needed"
local RED_WIDGET = "nolvusquests_quest_leftover"
local widgetBorders = setmetatable({}, { __mode = "k" })

local function showNeeded(details)
	return isOn() and needed(type(details) == "table" and details.itemLink or nil)
end

local function makeNeeded(button)
	local t = button:CreateTexture(nil, "OVERLAY")
	t:SetSize(SIZE, SIZE)
	t:SetTexture(ICON)
	return t
end

local function showLeftover(details)
	return isOn() and type(details) == "table" and Q.IsObsoleteQuestItem(details.itemID) or false
end

local function makeLeftover(button)
	local frame = CreateFrame("Frame")
	frame:SetParent(button)
	frame:SetSize(1, 1)
	borderFor(button, widgetBorders, frame)
	return frame
end




local eMarks = setmetatable({}, { __mode = "k" })
local eBorders = setmetatable({}, { __mode = "k" })

local function ellesmereMark(button)
	local t = eMarks[button]
	if t then return t end
	local host = button._textOverlay or button
	t = host:CreateTexture(nil, "OVERLAY", nil, 3)
	t:SetSize(SIZE, SIZE)
	t:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
	t:SetTexture(ICON)
	eMarks[button] = t
	return t
end

local function paintBagSlot(button, view, itemID, link)
	local id = isOn() and itemID
	local icons = view == "ellesmere" and eMarks or marks
	local edges = view == "ellesmere" and eBorders or borders
	if id and Q.IsItemNeeded(id) then
		local mark = view == "ellesmere" and ellesmereMark(button) or markFor(button)
		mark:Show()
	elseif icons[button] then
		icons[button]:Hide()
	end
	if id and Q.IsObsoleteQuestItem(id) then
		borderFor(button, edges):Show()
	elseif edges[button] then
		edges[button]:Hide()
	end
end

if Slots then
	Slots.Painter("quest-marks", paintBagSlot)
	Slots.Widget("quest-marks", WIDGET, ns.L["Nolvus quest items"], showNeeded, makeNeeded, "top_right")

	Slots.Widget("quest-marks", RED_WIDGET, ns.L["Nolvus quest leftovers"], showLeftover, makeLeftover, "top_left")
end

local tooltipOn = false
local function onItemTooltip(tt, _, itemID)
	if isOn() and Q.IsObsoleteQuestItem(itemID) then
		ns.Hooks.AddLine(tt, ns.L["Related quests completed (likely safe to delete)"])
	end
end

local function refreshTooltip()
	local H = ns.Hooks
	if not (H and H.ItemLines) then return end
	local on = isOn()
	if on == tooltipOn then return end
	tooltipOn = on
	H.ItemLines("quest-leftovers", on and onItemTooltip or nil)
end


function Q.RedrawBagMarks()
	refreshTooltip()
	if Slots then Slots.Redraw("quest-marks") end
end

ns.On("QUESTDB_UPDATED", Q.RedrawBagMarks)
ns.On("QUESTDB_STARTED", Q.RedrawBagMarks)

ns.On("QUESTDB_ITEM_QUESTS", Q.RedrawBagMarks)
ns.On("STEP_CHANGED", Q.RedrawBagMarks)
ns.On("GUIDE_CHANGED", Q.RedrawBagMarks)
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.questBagMarks" or path == "qol.questDB" or path == "qol" or path == "" then Q.RedrawBagMarks() end
end)
ns.On("NOLVUSQUESTS_HIDDEN", Q.RedrawBagMarks)
