-- Nolvus Guides: party progress sync (off by default).
-- Sends your guide and step number to your party over the hidden addon channel
-- (C_ChatInfo.SendAddonMessage), and shows theirs in the Guides tracker block.
-- Only progress is shared, never the guide itself. Nothing is printed to chat.
local _, NG = ...

local PREFIX = "NolvusGuides"
local members = {}
local lastSent, lastAt = nil, 0

local function short(name)
	if Ambiguate then return Ambiguate(name, "short") end
	return (name or ""):match("^[^-]+") or name
end

local function channel()
	if not (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) then return nil end
	if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not IsInGroup(LE_PARTY_CATEGORY_HOME) then
		return "INSTANCE_CHAT"
	end
	return "PARTY"
end

local function payload()
	local g = NG.guide
	if not (g and g.steps and g.current) then return nil end
	local step = g.steps[g.current]
	local title = (step and (step.title or step.text) or ""):gsub("|", "/"):sub(1, 80)
	local gt = (g.title or ""):gsub("|", "/"):sub(1, 60)
	return string.format("S|%s|%d|%d|%s|%s", (g.id or ""):sub(1, 80), g.current, #g.steps, gt, title)
end

local function send(force)
	if not NG:Get("partySync") then return end
	local ch = channel()
	if not (ch and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
	local msg = payload()
	if not msg then return end
	if not force and msg == lastSent then return end
	if GetTime() - lastAt < 2 then
		-- Throttle: try again shortly with the latest step.
		C_Timer.After(2, function() send(false) end)
		return
	end
	lastSent, lastAt = msg, GetTime()
	pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, ch)
end

function NG:RefreshParty() send(false) end

function NG:PartyLines()
	local out = {}
	if not NG:Get("partySync") then return out end
	local mine = NG.guide and NG.guide.id
	for name, m in pairs(members) do
		local same = mine and m.id == mine
		out[#out + 1] = string.format("%s: step %d/%d%s%s", name, m.cur, m.total,
			same and "" or (" in " .. (m.guide ~= "" and m.guide or "another guide")),
			m.title ~= "" and (" - " .. m.title) or "")
	end
	table.sort(out)
	return out
end

local function prune()
	for name in pairs(members) do
		if not (UnitInParty and UnitInParty(name)) then members[name] = nil end
	end
end

local function onMessage(_, prefix, text, _, sender)
	if prefix ~= PREFIX or not NG:Get("partySync") then return end
	local who = short(sender)
	if who == UnitName("player") then return end
	if text == "R" then
		send(true)
		return
	end
	local id, cur, total, guide, title = text:match("^S|([^|]*)|(%d+)|(%d+)|([^|]*)|(.*)$")
	if not id then return end
	members[who] = { id = id, cur = tonumber(cur), total = tonumber(total), guide = guide, title = title }
	if NG.RefreshTracker then NG:RefreshTracker() end
end

NG:AddModule("Party", function()
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	end
	NG:On("CHAT_MSG_ADDON", onMessage)
	NG:On("GROUP_ROSTER_UPDATE", function()
		prune()
		if NG:Get("partySync") and channel() then
			local ch = channel()
			pcall(C_ChatInfo.SendAddonMessage, PREFIX, "R", ch)
			send(true)
		end
		if NG.RefreshTracker then NG:RefreshTracker() end
	end)
	NG:Watch({ "partySync" }, function(_, on)
		if on then
			local ch = channel()
			if ch then pcall(C_ChatInfo.SendAddonMessage, PREFIX, "R", ch) end
			send(true)
		else
			members = {}
		end
		if NG.RefreshTracker then NG:RefreshTracker() end
	end)
end)
