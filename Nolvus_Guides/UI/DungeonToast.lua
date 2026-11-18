local ADDON, ns = ...
local UI, Theme = ns.UI, ns.Theme
local L = ns.L
local format, ipairs, sort, type = string.format, ipairs, table.sort, type

local DT = {}
UI.DungeonToast = DT

local LOGIN_LEVELS = 2
local MIN_OPEN = 3
local DELAY = 1.5
local SIDE = { Alliance = "A", Horde = "H" }

local function D() return ns.Dungeons end
local function CT() return UI.ClassToast end

local function seen()
	local st = ns.CharState()
	st.dungeonToastSeen = st.dungeonToastSeen or {}
	return st.dungeonToastSeen
end

local function player()
	local Lv = ns.Levels
	return Lv and Lv.Player and Lv.Player() or {}
end

local function onPage(key, id)
	for _, q in ipairs(D().Quests(key)) do
		if q.id == id then return true end
	end
	return false
end

local function on()
	local Dg = D()
	return Dg and Dg.IsEnabled and Dg.IsEnabled() and ns.Get("dungeons.headsUp") and true or false
end

function DT.Candidates(level, mode, questId)
	local Dg = D()
	if not (on() and Dg.List and Dg.PickupPlan and Dg.Quests) then return {} end
	local p = player()
	level = level or p.level
	local side = SIDE[p.faction or ""]
	if type(level) ~= "number" or not side then return {} end
	local told, out = seen(), {}
	for _, d in ipairs(Dg.List()) do
		local min, max = d.minLevel, d.maxLevel
		if d.kind == "dungeon" and (mode == "any" or not told[d.key]) and min and level >= min and (not max or level <= max)
			and (d.quests[side] or 0) > 0 and (mode ~= "login" or level - min <= LOGIN_LEVELS)
			and (mode ~= "turnin" or onPage(d.key, questId)) then
			local plan = Dg.PickupPlan(d.key)
			local take = plan and #plan.take or 0
			if take > 0 and (plan.later == 0 or take >= MIN_OPEN) then
				out[#out + 1] = { key = d.key, name = d.name, zoneName = d.zoneName, minLevel = min, maxLevel = max, take = take, level = level }
			end
		end
	end
	sort(out, function(a, b)
		if a.minLevel ~= b.minLevel then return a.minLevel > b.minLevel end
		return a.key < b.key
	end)
	return out
end

function DT.Model(c)
	local Dg = D()
	local m = { dungeon = c.key, art = Dg.Art and Dg.Art(c.key), icon = Theme.Media("icon-dungeon"), iconColor = "dungeon", titleColor = "text" }
	m.head = format(L["LEVEL %d · DUNGEON"], c.level)
	m.title = format(L["%s is open to you"], c.name)
	local quests = c.take == 1 and L["1 quest to pick up"] or format(L["%d quests to pick up"], c.take)
	local range = UI.LevelRange and UI.LevelRange(c.minLevel, c.maxLevel)
	local where = { quests }
	if range then where[#where + 1] = format(L["Levels %s"], range) end
	if c.zoneName then where[#where + 1] = c.zoneName end
	m.giver = table.concat(where, "  \194\183  ")
	local enemy = Dg.EnemyEntrance and Dg.EnemyEntrance(c.key, SIDE[player().faction or ""])
	if enemy then m.giver = m.giver .. "\n|c" .. Theme.Hex("warning") .. enemy .. "|r" end
	local LT = UI.LevelTip
	local xs = Dg.QuestXP and Dg.QuestXP(c.key)
	if xs and not xs.maxed and (xs.levels or 0) > 0 and LT and LT.Text then m.badge = LT.Text(xs.levels):upper() end
	local pick = { label = L["Pick up the quests"], run = function() return DT.PickUp(c.key) end }
	local page = { label = L["Open in Dungeons"], run = function() return DT.SeePage(c.key) end }
	if enemy then m.act, m.more = page, pick else m.act, m.more = pick, page end
	m.off = { label = L["Turn these off"], run = DT.TurnOff }
	return m
end

local hooked = false
local function toldWhenShown()
	local w = UI.GuideFrame and UI.GuideFrame.frame
	if hooked or not w then return end
	hooked = true
	w:HookScript("OnShow", function()
		local T = CT()
		local m = T and T.current
		if m and m.dungeon and T.frame and T.frame:IsShown() then seen()[m.dungeon] = true end
	end)
end

function DT.Show(c)
	local T = CT()
	if not (c and T and T.ShowCard) then return false end
	local shown = T.ShowCard(DT.Model(c))
	if shown then
		seen()[c.key] = true
	elseif T.current and T.current.dungeon == c.key then
		toldWhenShown()
	end
	return shown
end

ns.On("HEADS_UP_HIDDEN", function(m)
	if type(m) == "table" and m.dungeon then seen()[m.dungeon] = true end
end)

function DT.SeePage(key)
	local Dg = D()
	if not (Dg and Dg.Open and Dg.Open(key)) then return false end
	CT().Hide()
	return true
end

function DT.PickUp(key)
	local Dg = D()
	local gid, reason = Dg.PickUp(key)
	if gid then
		ns.Set("ui.shown", true)
		CT().Hide()
		return gid
	end
	if reason == "tabs" then
		ns.Print(L["Six tabs is the limit. Close one to open another."])
	elseif reason == "nothing" then
		ns.Print(L["Nothing to pick up"])
	else
		ns.Print(format(L["No guide could be made for this (%s)."], tostring(reason)))
	end
	return nil, reason
end

function DT.TurnOff()
	ns.Set("dungeons.headsUp", false)
	ns.Print(L["Dungeon heads-ups are off. Turn them back on under Options > Discovery > Dungeons."])
end

local pending = {}

local NO_LOAD = { login = true, turnin = true }

local function codexLoaded()
	local X = ns.Codex
	return X and X.IsLoaded and X.IsLoaded() and true or false
end

function DT.Check(level, mode, questId)
	if not on() then return false end
	if NO_LOAD[mode] and not codexLoaded() then return false end
	local C, T = ns.Compat, CT()
	if (C.InCombat and C.InCombat()) or (T and T.current) then
		for _, p in ipairs(pending) do
			if p[1] == level and p[2] == mode and p[3] == questId then return false end
		end
		pending[#pending + 1] = { level, mode, questId }
		return false
	end
	local c = DT.Candidates(level, mode, questId)[1]
	return c ~= nil and DT.Show(c) or false
end

local function retry()
	if #pending == 0 then return end
	local waiting = pending
	ns.After(0.5, function()
		if pending ~= waiting then return end
		pending = {}
		for _, p in ipairs(waiting) do
			if DT.Check(p[1], p[2], p[3]) then return end
		end
	end)
end

---------------------------------------------------------------------------
-- Events and the command
---------------------------------------------------------------------------

local loggedIn, loginDue = false, false
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if loggedIn then return end
	loggedIn = true
	ns.After(4, function()
		if codexLoaded() then
			DT.Check(nil, "login")
		else
			loginDue = true
		end
	end)
end)

ns.On("CODEX_LOADED", function()
	if not loginDue then return end
	loginDue = false
	ns.After(DELAY, function() DT.Check(nil, "login") end)
end)

ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	local n = tonumber(level)
	if not n then return end
	loginDue = false
	ns.After(DELAY, function() DT.Check(n, "levelup") end)
end)

ns.RegisterEvent("QUEST_TURNED_IN", function(_, questID)
	local id = tonumber(questID)
	if id then ns.After(DELAY, function() DT.Check(nil, "turnin", id) end) end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", retry)
ns.On("HEADS_UP_HIDDEN", retry)

ns.RegisterCommand("dungeontoast", function(rest)
	local Dg = D()
	local key = rest and rest ~= "" and Dg and Dg.Find and Dg.Find(rest) or nil
	local c
	for _, x in ipairs(DT.Candidates(nil, "any")) do
		if not key or x.key == key then c = x break end
	end
	if not c and key and Dg.Get(key) then
		local d, plan = Dg.Get(key), Dg.PickupPlan(key)
		local take, level = plan and #plan.take or 0, player().level
		if take == 0 then return ns.Print(L["Nothing to pick up"]) end
		if type(level) == "number" then
			c = { key = key, name = d.name, zoneName = d.zoneName, minLevel = d.minLevel, maxLevel = d.maxLevel, take = take, level = level }
		end
	end
	if not (c and DT.Show(c)) then ns.Print(L["No dungeon has opened up for this character."]) end
end, L["Show the dungeon heads-up again (the next one due, or a dungeon)"])
