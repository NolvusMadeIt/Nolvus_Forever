























































local ADDON, ns = (...), NolvusQuests
local UI, Theme = ns.UI, ns.Theme
local L = ns.L
local format, ipairs, pairs, sort, type = string.format, ipairs, pairs, table.sort, type

local DT = {}
UI.DungeonToast = DT

local LOGIN_LEVELS = 2
local MIN_OPEN = 3
local MIN_WORTH = 0.1
local DELAY = 1.5
local SIDE = { Alliance = "A", Horde = "H" }

local function D() return ns.Dungeons end
local function CT() return UI.ClassToast end

local function seen()
	local st = ns.CharState()
	st.dungeonToastSeen = st.dungeonToastSeen or {}
	return st.dungeonToastSeen
end




local function upgradeSeen(level)
	local st = ns.CharState()
	if st.dungeonToastBestAt then return end
	st.dungeonToastBestAt = true
	local Dg = D()
	for key, v in pairs(st.dungeonToastSeen or {}) do
		local best = v == true and Dg.BestAt(key)
		if best and level < best then st.dungeonToastSeen[key] = "later" end
	end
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




local function recent(d, level, best)
	if level - best <= LOGIN_LEVELS then return true end
	local Dg = D()
	for _, q in ipairs(Dg.Quests(d.key)) do
		local at = Dg.OfferLevel(q)
		if at <= level and level - at <= LOGIN_LEVELS then return true end
	end
	return false
end




local function tooLittle(plan, p, level)
	if p.level ~= level then p = { level = level, xp = 0, class = p.class, race = p.race, faction = p.faction } end
	local quests = {}
	for i, t in ipairs(plan.take) do
		local q = t.quest or {}
		quests[i] = { id = q.id, level = q.level, xp = q.rewards and q.rewards.xp, classes = q.classes }
	end
	local s = ns.Levels.Run(quests, p)
	return s.unknown == 0 and (s.levels or 0) < MIN_WORTH
end






function DT.Candidates(level, mode, questId)
	local Dg = D()
	if not (on() and Dg.List and Dg.PickupPlan and Dg.Quests and Dg.BestAt) then return {} end
	local p = player()
	level = level or p.level
	local side = SIDE[p.faction or ""]
	if type(level) ~= "number" or not side then return {} end
	local list = Dg.List()
	if #list > 0 then upgradeSeen(level) end
	local told, out = seen(), {}
	for _, d in ipairs(list) do



		local min, max, from = d.minLevel, d.maxLevel, d.floor or d.minLevel
		local best = d.kind == "dungeon" and (mode == "any" or told[d.key] ~= true) and from and level >= from and (not max or level <= max)
			and (d.quests[side] or 0) > 0 and not (Dg.EnemyCapital and Dg.EnemyCapital(d.key, side))
			and (mode ~= "turnin" or onPage(d.key, questId)) and math.max(Dg.BestAt(d.key) or from, from)
		if best and level >= best and (mode ~= "login" or recent(d, level, best)) then
			local plan = Dg.PickupPlan(d.key, true)
			local take = plan and #plan.take or 0
			if take > 0 and (plan.later == 0 or take >= MIN_OPEN) and not tooLittle(plan, p, level) then
				local due
				for _, t in ipairs(plan.take) do
					local at = Dg.OfferLevel(t.quest, t.rec)
					if not due or at < due then due = at end
				end
				due = math.max(best, due or best)
				if mode ~= "login" or level - due <= LOGIN_LEVELS then

					local guide = Dg.PickupPlan(d.key) or plan
					out[#out + 1] = { key = d.key, name = d.name, zoneName = d.zoneName, minLevel = min, maxLevel = max, best = best, take = #guide.take, level = level,
						due = due, pickLabel = Dg.PickupLabel and Dg.PickupLabel(guide) or nil }
				end
			end
		end
	end
	sort(out, function(a, b)
		if a.due ~= b.due then return a.due > b.due end
		return a.key < b.key
	end)
	return out
end



function DT.Model(c)
	local Dg = D()
	local m = { dungeon = c.key, art = Dg.Art and Dg.Art(c.key), icon = Theme.Media("icon-dungeon"), iconColor = "dungeon", titleColor = "text" }
	m.head = format(L["LEVEL %d · DUNGEON"], c.level)
	m.facts = format(L["Level %d · Dungeon"], c.level)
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
	if xs and not xs.maxed and (xs.levels or 0) > 0 and LT and LT.Text then m.badge = ns.Upper(LT.Text(xs.levels)) end
	local pick = { label = c.pickLabel or L["Pick up the quests"], run = function() return DT.PickUp(c.key) end }
	local page = { label = L["Open in Dungeons"], run = function() return DT.SeePage(c.key) end }
	if enemy then m.act, m.more = page, pick else m.act, m.more = pick, page end
	m.off = { label = L["Turn these off"], run = DT.TurnOff }

	local best = c.best or (Dg.BestAt and Dg.BestAt(c.key))
	m.later = { label = L["Later"], run = function(shown) if best and c.level < best then shown.backAtBest = true end end }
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
	if type(m) == "table" and m.dungeon then seen()[m.dungeon] = m.backAtBest and "later" or true end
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
	ns.Print(L["Dungeon heads-ups are off. Turn them back on under Settings > Discovery > Lookup."])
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



local function checkable(mode)
	if not on() or (NO_LOAD[mode] and not codexLoaded()) then return false end
	local C, T = ns.Compat, CT()
	return not ((C.InCombat and C.InCombat()) or (T and T.current))
end











local PLANS_PER_FRAME, MAX_PASSES = 2, 30


local function warmPass(level, mode, questId)
	local Nav, real = ns.Nav, ns.TravelCost
	if not (Nav and Nav.EstimateKnown and Nav.EstimateTravel and real) then return true end
	local planned, short = 0, false
	ns.TravelCost = function(from, to)
		if not Nav.EstimateKnown(from, to) then
			if planned >= PLANS_PER_FRAME then
				short = true
				return nil
			end
			planned = planned + 1
		end
		return real(from, to)
	end
	local ok, err = pcall(DT.Candidates, level, mode, questId)
	ns.TravelCost = real
	if not ok then error(err, 0) end
	return not short
end


local function checkSoon(level, mode, questId, done)
	local passes = 0
	local function pass()
		passes = passes + 1
		if passes < MAX_PASSES and checkable(mode) and not warmPass(level, mode, questId) then
			ns.After(0, pass)
			return
		end
		local shown = DT.Check(level, mode, questId)
		if done then done(shown) end
	end
	pass()
end



local function retry()
	if #pending == 0 then return end
	local waiting = pending
	ns.After(0.5, function()
		if pending ~= waiting then return end
		pending = {}
		local i = 0
		local function nextCheck(shown)
			if shown then return end
			i = i + 1
			local p = waiting[i]
			if p then checkSoon(p[1], p[2], p[3], nextCheck) end
		end
		nextCheck(false)
	end)
end









































local TOUGH = 4




local function locked(Dg, d, side)
	if (d.attune and d.attune[side] or 0) == 0 or not (Dg.Attunements and Dg.AttunementState) then return false end
	for _, a in ipairs(Dg.Attunements(d.key, side)) do
		if a.need ~= "one" then
			local st = Dg.AttunementState(a)
			if not (st and st.done) then return true end
		end
	end
	return false
end

local function continent(map)
	local C = ns.Compat
	return type(map) == "number" and C.GetContinentMap and C.GetContinentMap(map) or nil
end


local function world(p)
	if type(p) ~= "table" or not (p.map and p.x and p.y) then return nil end
	local C = ns.Compat
	if not C.MapToWorld then return nil end
	return C.MapToWorld(p.map, p.x, p.y, p.f)
end



local function nearestGiver(plan, c, x, y)
	if not c then return nil end
	local best
	for _, t in ipairs(plan.take) do
		local gc, gx, gy = world(t.giver)
		if gc == c then
			local d = math.sqrt((gx - x) ^ 2 + (gy - y) ^ 2)
			if not best or d < best then best = d end
		end
	end
	return best
end

function DT.GrindPick(level, side, spot, note)
	local Dg = D()
	if type(level) ~= "number" or not side or not (on() and codexLoaded() and Dg.List and Dg.BestAt) then return nil end
	local here = continent(spot and spot.map)
	local wc, wx, wy = world(spot)
	local list = {}
	for _, d in ipairs(Dg.List()) do
		local from, top = d.floor or d.minLevel, d.maxLevel or d.minLevel
		local q = d.quests
		if d.kind == "dungeon" and from and level >= from and level <= top
			and ((q[side] or 0) > 0 or ((q.A or 0) == 0 and (q.H or 0) == 0))
			and not (Dg.EnemyCapital and Dg.EnemyCapital(d.key, side)) then
			local best = math.max(Dg.BestAt(d.key) or from, from)
			if level > best - TOUGH and not locked(Dg, d, side) then
				local plan = (q[side] or 0) > 0 and Dg.PickupPlan and Dg.PickupPlan(d.key, true) or nil
				d.take = plan and plan.take and #plan.take or 0
				d.near = d.take > 0 and nearestGiver(plan, wc, wx, wy) or math.huge
				local there = d.entrance and continent(d.entrance.map)
				d.enemy = Dg.EnemyEntrance and Dg.EnemyEntrance(d.key, side) or nil
				d.rank = (d.take > 0 and 0 or 8) + (type(note) == "string" and note:find(d.name, 1, true) and 0 or 4)
				d.after = ((here and there and here ~= there) and 2 or 0) + (d.enemy and 1 or 0)
				d.gap = math.abs(best - level)
				list[#list + 1] = d
			end
		end
	end
	if #list == 0 then return nil end
	sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if a.near ~= b.near then return a.near < b.near end
		if a.after ~= b.after then return a.after < b.after end
		if a.gap ~= b.gap then return a.gap < b.gap end
		return a.key < b.key
	end)
	local pick = list[1]
	local range = UI.LevelRange(pick.minLevel, pick.maxLevel)
	local text
	if pick.take == 1 then
		text = format(L["Or run %s (%s) with a group: 1 quest to pick up first."], pick.name, range)
	elseif pick.take > 1 then
		text = format(L["Or run %s (%s) with a group: %d quests to pick up first."], pick.name, range, pick.take)
	else
		text = format(L["Or run %s (%s) with a group for a faster climb."], pick.name, range)
	end
	return { key = pick.key, name = pick.name, minLevel = pick.minLevel, maxLevel = pick.maxLevel, zoneName = pick.zoneName, take = pick.take, enemy = pick.enemy, text = text }
end



local grind = {}
local grindGen, grindSeen = 0, 0

local function classOnly(t)
	return type(t) == "table" and type(t.only) == "table" and t.only.classes ~= nil
end

function DT.GrindLine(guide, view, goal)
	if goal.t ~= "level" or view.status ~= "current" or goal.handInFirst then return nil end
	local st = goal.status
	if st == "done" or st == "skipped" or st == "na" then return nil end
	if not (type(guide) == "table" and guide.category == "Leveling") then return nil end
	local step = guide.steps and guide.steps[view.index]
	if classOnly(step) or classOnly(step and step.goals and step.goals[goal.index]) then return nil end

	local now = UnitLevel and UnitLevel("player") or nil
	local live = on() and codexLoaded()
	local c = grind
	if c.guide == guide and c.step == view.index and c.goal == goal.index and c.now == now and c.live == live and c.gen == grindGen then
		return c.pick
	end
	c.guide, c.step, c.goal, c.now, c.live, c.gen = guide, view.index, goal.index, now, live, grindGen
	c.pick = nil
	if live then
		local p = player()

		local spot = goal.map and goal.x and goal.y and goal or nil
		if not spot and ns.Compat.GetPlayerMapPosition then
			local map, x, y = ns.Compat.GetPlayerMapPosition()
			spot = map and { map = map, x = x, y = y } or nil
		end
		c.pick = DT.GrindPick(math.max(p.level or 1, grindSeen), SIDE[p.faction or ""], spot, view.note)
	end
	return c.pick
end

function DT.GrindOpen(key)
	local Dg = D()
	return Dg and Dg.Open and Dg.Open(key) or false
end





local function grindAgain()
	grindGen = grindGen + 1
	local GF, E = UI.GuideFrame, ns.Engine
	if not (grind.guide and GF and GF.Refill and GF.ShownStep and E and E.GetGuide) then return end
	if GF.ShownStep() == grind.step and E.GetGuide() == grind.guide then GF.Refill() end
end
ns.On("CODEX_LOADED", grindAgain)
ns.On("NAMES_LOADED", grindAgain)
ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	grindSeen = math.max(grindSeen, tonumber(level) or 0)
	grindAgain()
end)
ns.On("SETTING_CHANGED", function(path)
	if path == "dungeons.headsUp" or path == "dungeons.enabled" or path == "" then grindAgain() end
end)







local loggedIn, loginDue = false, false
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if loggedIn then return end
	loggedIn = true
	ns.After(4, function()
		if codexLoaded() then
			checkSoon(nil, "login")
		else
			loginDue = true
		end
	end)
end)

ns.On("CODEX_LOADED", function()
	if not loginDue then return end
	loginDue = false
	ns.After(DELAY, function() checkSoon(nil, "login") end)
end)


ns.RegisterEvent("PLAYER_LEVEL_UP", function(_, level)
	local n = tonumber(level)
	if not n then return end
	loginDue = false
	ns.After(DELAY, function() checkSoon(n, "levelup") end)
end)


ns.RegisterEvent("QUEST_TURNED_IN", function(_, questID)
	local id = tonumber(questID)
	if id then ns.After(DELAY, function() checkSoon(nil, "turnin", id) end) end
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
