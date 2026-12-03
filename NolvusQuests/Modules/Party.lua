-- Nolvus Guides: party progress sync (off by default).
-- Sends your guide, step and step state to your party over the hidden addon channel
-- (C_ChatInfo.SendAddonMessage), and shows theirs on the tracker's party row and in the
-- Party panel. Only progress is shared, never the guide itself. Nothing is printed to chat.
-- Each player is asked once (popup) before a party member's progress is shown.
-- One player can lead: the others are asked to follow, and then open the leader's guide and
-- move to the leader's step whenever it changes.
local _, NG = ...

local PREFIX = "NolvusGuides"
local members = {}
local lastSent, lastAt, pending = nil, 0, false
local allowed, refused, asking = {}, {}, {}
local leading, following, noFollow = false, nil, {}
local lastLeadPush, lastMine = 0, nil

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

-- in a party right now, and (with a name) that player is in it with you (#20)
local function partyNow(who)
	if not channel() then return false end
	if who == nil then return true end
	return UnitInParty and UnitInParty(who) and true or false
end

local function clean(s, n) return tostring(s or ""):gsub("|", "/"):sub(1, n) end

-- The open guide and step: the 3.0 engine first, the plugin guide object second.
local function current()
	local E = NG.Engine
	local meta = E and E.GetGuide and E.GetGuide()
	if meta and meta.id then
		local cur = E.GetLiveStep and E.GetLiveStep() or (E.view and E.view.current)
		local step = cur and E.view and E.view.steps and E.view.steps[cur]
		local st = E.StepState and cur and E.StepState(cur) or nil
		return meta.id, cur or 0, E.GetStepCount and E.GetStepCount() or 0, meta.title, step and step.title,
			st == "done" and "c" or (st == "na" or st == "hidden") and "x" or "i"
	end
	local g = NG.guide
	if not (g and g.steps and g.current) then return nil end
	local step = g.steps[g.current]
	return g.id, g.current, #g.steps, g.title, step and (step.title or step.text), "i"
end

local function raw(msg)
	local ch = channel()
	if ch and C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, ch) end
end

local function payload()
	local id, cur, total, gt, title, st = current()
	if not id then return nil end
	local _, class = UnitClass("player")
	return string.format("S|%s|%d|%d|%s|%s|%s|%d|%s|%d", clean(id, 70), tonumber(cur) or 0, tonumber(total) or 0,
		clean(gt, 50), clean(title, 50), st or "i", UnitLevel("player") or 0, class or "", leading and 1 or (following and 2 or 0))
end

-- status: on change only, at most once a second (the last change wins)
local function send(force)
	if not NG:Get("partySync") or not channel() then return end
	local msg = payload()
	if not msg or (not force and msg == lastSent) then return end
	if GetTime() - lastAt < 1 then
		if not pending then
			pending = true
			C_Timer.After(1, function() pending = false; send(false) end)
		end
		return
	end
	lastSent, lastAt = msg, GetTime()
	raw(msg)
end

local function leadMsg()
	local id, cur, _, gt = current()
	if id then raw(string.format("L|%s|%d|%s", clean(id, 70), tonumber(cur) or 0, clean(gt, 50))) end
end

local function changed()
	if NG.Legacy and NG.Legacy.Fire then NG.Legacy.Fire("PARTY_PROGRESS") end
	if NG.RefreshTracker then NG:RefreshTracker() end
	local P = NG.Legacy and NG.Legacy.UI and NG.Legacy.UI.PartyPanel
	if P and P.Refresh then P.Refresh() end
end

function NG:RefreshParty()
	send(false)
	local id, cur = current()
	local mine = tostring(id) .. ":" .. tostring(cur)
	if mine ~= lastMine then
		lastMine = mine
		if leading then leadMsg() end
		if next(allowed) then changed() end
	end
end

StaticPopupDialogs["NOLVUSQUESTS_PARTY_SYNC"] = {
	text = "%s also runs Nolvus Guides with party progress sync on.\n\nSync guide progress with them?",
	button1 = YES or "Yes",
	button2 = NO or "No",
	-- never on screen outside your party: checked as it opens, and again on a click
	OnShow = function(self, who) if not partyNow(who) then self:Hide() end end,
	OnAccept = function(_, who)
		if not who then return end
		if not partyNow(who) then asking[who] = nil; return end
		asking[who], allowed[who], refused[who] = nil, true, nil
		send(true)
		changed()
	end,
	OnCancel = function(_, who, reason)
		if not who then return end
		asking[who] = nil
		if reason == "clicked" then refused[who] = true; members[who] = nil; changed() end
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, multiple = 1, preferredIndex = 3,
}

local function follow(who, id, cur)
	local E = NG.Engine
	if not E then return end
	local mine = E.GetGuide and E.GetGuide()
	if not (mine and mine.id == id) then
		if E.OpenTab then E.OpenTab(id) end
		return C_Timer.After(0.5, function() if following == who then follow(who, id, cur) end end)
	end
	local at = E.GetLiveStep and E.GetLiveStep()
	if at and cur and cur ~= at and E.GoStep then E.GoStep(cur - at) end
end

StaticPopupDialogs["NOLVUSQUESTS_PARTY_FOLLOW"] = {
	text = "%s is leading the party in %s.\n\nFollow their steps? Your guide moves to their step whenever it changes.",
	button1 = YES or "Yes",
	button2 = NO or "No",
	OnShow = function(self, d) if not (d and partyNow(d.who)) then self:Hide() end end,
	OnAccept = function(_, d)
		if not d or not partyNow(d.who) then return end
		following, allowed[d.who], refused[d.who] = d.who, true, nil
		local m = members[d.who]
		follow(d.who, d.id, m and m.lead or d.cur)
		send(true)
		changed()
	end,
	OnCancel = function(_, d, reason)
		if d and reason == "clicked" then noFollow[d.who] = true end
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, multiple = 1, preferredIndex = 3,
}

local function ask(who)
	if allowed[who] or refused[who] or asking[who] then return end
	if not partyNow(who) then return end
	asking[who] = true
	local d = StaticPopup_Show("NOLVUSQUESTS_PARTY_SYNC", who, nil, who)
	if d then d.data = who else asking[who] = nil end
end

-- the sync and follow popups have no timeout: when you leave the party (or that player does) the
-- ones still open are closed, so none is left on screen solo
local POPUPS = { NOLVUSQUESTS_PARTY_SYNC = true, NOLVUSQUESTS_PARTY_FOLLOW = true }
local function dropStalePopups()
	if not partyNow() then
		if StaticPopup_Hide then
			for which in pairs(POPUPS) do StaticPopup_Hide(which) end
		end
		return
	end
	local function check(f)
		if f and f.IsShown and f:IsShown() and POPUPS[f.which] then
			local who = type(f.data) == "table" and f.data.who or f.data
			if not partyNow(who) then f:Hide() end
		end
	end
	if StaticPopup_ForEachShownDialog then
		pcall(StaticPopup_ForEachShownDialog, check)
	else
		for i = 1, (STATICPOPUP_NUMDIALOGS or 4) do check(_G["StaticPopup" .. i]) end
	end
end

local function shown(name) return allowed[name] and members[name] end

-- "Ahead" / "Behind" / "Same step" on your guide; other guides by name
local function relation(m, mine, myCur)
	if not (mine and m.id == mine) then return nil, m.guide ~= "" and m.guide or "another guide" end
	local d = (m.cur or 0) - (myCur or 0)
	return d, d == 0 and "same step" or string.format("%s%d", d > 0 and "+" or "", d)
end

function NG:PartyLines()
	local out = {}
	if not NG:Get("partySync") then return out end
	local mine, myCur = current()
	for name, m in pairs(members) do
		if allowed[name] then
			local _, rel = relation(m, mine, myCur)
			out[#out + 1] = string.format("%s: step %d/%d (%s)%s", name, m.cur, m.total, rel, m.title ~= "" and (" - " .. m.title) or "")
		end
	end
	table.sort(out)
	return out
end

local Party = (NG.Legacy and NG.Legacy.Party) or {}
if NG.Legacy then NG.Legacy.Party = Party end

-- Per-goal party lines are not built; callers get nothing back.
function Party.Line() return nil end

-- The tracker's party row: who is ahead, behind, on your step, or in another guide.
function Party.StepLine()
	if not NG:Get("partySync") then return nil end
	local mine, myCur = current()
	local ahead, behind, same, other = {}, {}, {}, {}
	for name in pairs(members) do
		local m = shown(name)
		if m then
			local d, rel = relation(m, mine, myCur)
			if not d then other[#other + 1] = name .. " (" .. rel .. ")"
			elseif d > 0 then ahead[#ahead + 1] = name .. " (" .. rel .. ")"
			elseif d < 0 then behind[#behind + 1] = name .. " (" .. rel .. ")"
			else same[#same + 1] = name end
		end
	end
	local parts = {}
	local function add(label, t) if #t > 0 then table.sort(t); parts[#parts + 1] = label .. table.concat(t, ", ") end end
	add("Ahead: ", ahead); add("Behind: ", behind); add("With you: ", same); add("Other guide: ", other)
	if leading then table.insert(parts, 1, "Leading") elseif following then table.insert(parts, 1, "Following " .. following) end
	if #parts == 0 then return nil end
	return table.concat(parts, "  \194\183  ")
end

---------------------------------------------------------------------------
-- The Party panel: everyone in the party, their guide and step, and lead / follow
---------------------------------------------------------------------------
local panel
local ROWS = 4

local function classColor(class)
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end

local function paintPanel()
	if not (panel and panel:IsShown()) then return end
	local mine, myCur = current()
	local names = {}
	for i = 1, (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) do
		local n = UnitName("party" .. i)
		if n then names[#names + 1] = n end
	end
	for i = 1, ROWS do
		local r, name = panel.rows[i], names[i]
		if name then
			local m = members[name]
			local _, class = UnitClass("party" .. i)
			local lvl = UnitLevel("party" .. i) or 0
			r.Name:SetText(string.format("%s%s|r  |cffaaaaaa%d|r", classColor(class), name, lvl))
			local line, state
			if not NG:Get("partySync") then line, state = "Party progress sync is off", ""
			elseif not m then line, state = "No progress received (needs Nolvus Guides with sync on)", ""
			elseif refused[name] then line, state = "Not synced (you said No)", ""
			elseif not allowed[name] then line, state = "Waiting for your answer", ""
			else
				local _, rel = relation(m, mine, myCur)
				line = string.format("%s  step %d/%d  (%s)", m.guide ~= "" and m.guide or "Guide", m.cur or 0, m.total or 0, rel)
				state = (m.state == "c" and "|cff88ff88step done|r" or m.state == "x" and "|cff888888step not for them|r" or "|cffff8888working on it|r")
					.. (m.mode == 1 and "  |cffffd100leading|r" or m.mode == 2 and "  following" or "")
				if m.title and m.title ~= "" then state = state .. "  \194\183  " .. m.title end
			end
			r.Line:SetText(line)
			r.State:SetText(state)
			r:Show()
		else
			r:Hide()
		end
	end
	panel.Empty:SetShown(#names == 0)
	panel.Lead:SetText(leading and "Stop leading" or "Lead the party")
	panel.Lead:SetEnabled(NG:Get("partySync") and channel() ~= nil and current() ~= nil)
	panel.Unfollow:SetShown(following ~= nil)
	if following then panel.Unfollow:SetText("Stop following " .. following) end
end

local function buildPanel()
	local f = CreateFrame("Frame", "NolvusGuidesPartyPanel", UIParent)
	f:SetSize(360, 96 + ROWS * 46)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() if not NG:Get("lockFrames") then f:StartMoving() end end)
	f:SetScript("OnDragStop", function() f:StopMovingOrSizing(); NG:SavePosition("partyPanel", f) end)
	f:SetPoint("CENTER")
	NG:RestorePosition("partyPanel", f, "CENTER", 0, 0)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
	close:SetScript("OnClick", function() f:Hide() end)
	local LT = NG.Legacy and NG.Legacy.Theme
	if LT and LT.Skin then
		-- dressed like the tracker: the same window skin, name row, theme and borders
		f.psGuide, f.psHeadInside, f.psSavanna = true, true, true
		f.psTitle = "Party"
		f.psDragStart = function() if not NG:Get("lockFrames") then f:StartMoving() end end
		f.psDragStop = function() f:StopMovingOrSizing(); NG:SavePosition("partyPanel", f) end
		LT.Skin(f, "window")
		close:SetFrameLevel(f:GetFrameLevel() + 600)
	else
		local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		t:SetPoint("TOP", f, "TOP", 0, -10)
		t:SetText("Party")
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 0.8)
	end
	local body = CreateFrame("Frame", nil, f)
	body:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -40)
	body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 44)
	body:SetFrameLevel(f:GetFrameLevel() + 600)
	f.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Frame", nil, body)
		r:SetHeight(44)
		r:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -(i - 1) * 46)
		r:SetPoint("RIGHT", body, "RIGHT", 0, 0)
		r.Name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		r.Name:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -2)
		r.Line = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		r.Line:SetPoint("TOPLEFT", r.Name, "BOTTOMLEFT", 0, -3)
		r.Line:SetPoint("RIGHT", r, "RIGHT", 0, 0)
		r.Line:SetJustifyH("LEFT")
		r.Line:SetWordWrap(false)
		r.State = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		r.State:SetPoint("TOPLEFT", r.Line, "BOTTOMLEFT", 0, -2)
		r.State:SetPoint("RIGHT", r, "RIGHT", 0, 0)
		r.State:SetJustifyH("LEFT")
		r.State:SetWordWrap(false)
		f.rows[i] = r
	end
	f.Empty = body:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	f.Empty:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -4)
	f.Empty:SetText("You are not in a party.")
	local foot = CreateFrame("Frame", nil, f)
	foot:SetAllPoints(f)
	foot:SetFrameLevel(f:GetFrameLevel() + 600)
	f.Lead = CreateFrame("Button", nil, foot, "UIPanelButtonTemplate")
	f.Lead:SetSize(140, 22)
	f.Lead:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 14)
	f.Lead:SetScript("OnClick", function()
		if leading then
			leading = false
			raw("U")
		else
			leading, following = true, nil
			leadMsg()
		end
		send(true)
		changed()
	end)
	f.Unfollow = CreateFrame("Button", nil, foot, "UIPanelButtonTemplate")
	f.Unfollow:SetSize(170, 22)
	f.Unfollow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 14)
	f.Unfollow:SetScript("OnClick", function()
		if following then noFollow[following] = true end
		following = nil
		send(true)
		changed()
	end)
	f:SetScript("OnShow", paintPanel)
	f:Hide()
	if UISpecialFrames then table.insert(UISpecialFrames, "NolvusGuidesPartyPanel") end
	return f
end

if NG.Legacy then
	NG.Legacy.UI = NG.Legacy.UI or {}
	NG.Legacy.UI.PartyPanel = {
		Toggle = function()
			panel = panel or buildPanel()
			panel:SetShown(not panel:IsShown())
		end,
		Refresh = function() paintPanel() end,
	}
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
local function prune()
	for name in pairs(members) do
		if not (UnitInParty and UnitInParty(name)) then
			members[name] = nil
			if following == name then following = nil end
		end
	end
end

-- only your own party: the party (or instance group) channel, and the sender must be in your party
-- right now; nobody outside it is seen, even with the addon (#20)
local function inMyParty(sender, who)
	if not channel() then return false end
	if not (UnitInParty and (UnitInParty(sender) or UnitInParty(who))) then return false end
	return true
end

local function onMessage(_, prefix, text, chatType, sender)
	if prefix ~= PREFIX or not NG:Get("partySync") then return end
	if chatType ~= "PARTY" and chatType ~= "INSTANCE_CHAT" then return end
	local who = short(sender)
	if who == UnitName("player") or refused[who] then return end
	if not inMyParty(sender, who) then return end
	if text == "R" then
		send(true)
		if leading then leadMsg() end
		return
	end
	if text == "U" then
		if following == who then following = nil; send(true) end
		if members[who] then members[who].mode = 0 end
		changed()
		return
	end
	local lid, lcur, lguide = text:match("^L|([^|]*)|(%d+)|(.*)$")
	if lid then
		lcur = tonumber(lcur)
		local m = members[who]
		if m then m.lead, m.cur, m.mode = lcur, lcur, 1 end
		if leading then leading = false; send(true) end -- one leader at a time: the newest
		if following == who then
			follow(who, lid, lcur)
		elseif not noFollow[who] then
			local data = { who = who, id = lid, cur = lcur }
			local d = partyNow(who) and StaticPopup_Show("NOLVUSQUESTS_PARTY_FOLLOW", who, lguide ~= "" and lguide or "their guide", data)
			if d then d.data = data end
		end
		changed()
		return
	end
	local id, cur, total, guide, title, rest = text:match("^S|([^|]*)|(%d+)|(%d+)|([^|]*)|([^|]*)|?(.*)$")
	if not id then return end
	local st, lvl, class, mode = rest:match("^([cix])|(%d+)|([^|]*)|(%d)$")
	members[who] = { id = id, cur = tonumber(cur), total = tonumber(total), guide = guide, title = title,
		state = st or "i", level = tonumber(lvl), class = class, mode = tonumber(mode) or 0 }
	-- leader: a follower that fell behind gets the step again (at most every 5 seconds)
	if leading and members[who].mode == 2 then
		local myId, myCur = current()
		if id == myId and tonumber(cur) ~= myCur and GetTime() - lastLeadPush > 5 then
			lastLeadPush = GetTime()
			leadMsg()
		end
	end
	if allowed[who] then changed() else ask(who) end
end

NG:AddModule("Party", function()
	if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
		C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	end
	NG:On("CHAT_MSG_ADDON", onMessage)
	local function hello()
		prune()
		dropStalePopups()
		if not channel() then
			members, allowed, asking = {}, {}, {}
			leading, following = false, nil
		end
		if NG:Get("partySync") and channel() then
			raw("R")
			send(true)
			if leading then leadMsg() end
		end
		changed()
	end
	NG:On("GROUP_ROSTER_UPDATE", hello)
	NG:On("PLAYER_ENTERING_WORLD", hello)
	NG:Watch({ "partySync" }, function(_, on)
		if on then
			if channel() then raw("R") end
			send(true)
		else
			if leading then raw("U") end
			if StaticPopup_Hide then for which in pairs(POPUPS) do StaticPopup_Hide(which) end end
			members, allowed, refused, asking = {}, {}, {}, {}
			leading, following, noFollow = false, nil, {}
		end
		changed()
	end)
end)
