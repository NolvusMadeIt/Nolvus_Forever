-- Nolvus theme, tracker, arrow and settings on top of the NolvusQuests engine.
-- Does not write NolvusQuests settings (NolvusQuestsDB stays the engine's own).
local ADDON, NG = ...

local function EC()
	return _G.NolvusQuests
end

-- NolvusQuests functions we must not lose if a Nolvus file writes onto the same table.
local originalGuidesList, originalGuidesGet, originalNavSetTarget, originalQoLGetXPStats
local listingGuides

local function rememberCore()
	local ps = EC()
	if not ps then return end
	if not originalGuidesList and ps.Guides and type(ps.Guides.List) == "function" then
		originalGuidesList = ps.Guides.List
	end
	if not originalGuidesGet and ps.Guides and type(ps.Guides.Get) == "function" then
		originalGuidesGet = ps.Guides.Get
	end
	if not originalNavSetTarget and ps.Nav and type(ps.Nav.SetTarget) == "function" then
		originalNavSetTarget = ps.Nav.SetTarget
	end
	if not originalQoLGetXPStats and ps.QoL and type(ps.QoL.GetXPStats) == "function" then
		originalQoLGetXPStats = ps.QoL.GetXPStats
	end
end

-- Attach as soon as this file loads. NolvusQuests is a TOC dependency, so it is
-- already present. Window and Tracker look up NG.Engine at call time.
local function attachEngine()
	local ps = EC()
	if not (ps and ps.Engine) then return false end
	rememberCore()
	NG.Engine = ps.Engine
	local L = NG.Legacy
	if L then
		-- Keep Nolvus Theme, Widgets, Anim, Get/Set and UI (the look).
		-- Borrow NolvusQuests systems the copied window may call through ns.*.
		-- Do not alias Guides, Nav or QoL to the engine's tables: Tracker.lua
		-- and Screens\Data.lua write List, Get, SetTarget and GetXPStats
		-- onto those names, which would replace the engine's functions and
		-- recurse through NG:GuideList (Adapter.lua:121) from RoutePlan,
		-- Data.List, Init.Safe and QoL.Coalesce.
		L.Party = L.Party or ps.Party
		L.Dungeons = L.Dungeons or ps.Dungeons
		L.Gear = L.Gear or ps.Gear
		L.RoutePlan = L.RoutePlan or ps.RoutePlan
		L.Levels = L.Levels or ps.Levels
		L.CharState = L.CharState or ps.CharState
		L.QuestTracker = L.QuestTracker or ps.QuestTracker
		if not L.FormatDistance and ps.FormatDistance then L.FormatDistance = ps.FormatDistance end
		if not L.MoneyText and ps.MoneyText then L.MoneyText = ps.MoneyText end
		if ps.Compat then
			L.Compat = L.Compat or {}
			for k, v in pairs(ps.Compat) do
				if L.Compat[k] == nil then L.Compat[k] = v end
			end
		end
	end
	return true
end

attachEngine()

-- Settings sliders (and the gear / upcoming controls) must have a number in
-- NG.defaults so MinimalSlider Init is never passed nil. These keys lived in
-- Nolvus Gear and NolvusQuests UI defaults, which this overlay does not load.
local function ensureDefaults()
	local extra = {
		["gear.enabled"] = true,
		["gear.tooltip"] = true,
		["gear.rewards"] = true,
		["gear.pickTooltip"] = true,
		["gear.bagArrows"] = true,
		["gear.hideForPawn"] = false,
		["gear.useBags"] = true,
		["gear.minUpgrade"] = 1,
		["gear.popup"] = true,
		["ui.upcoming"] = 0,
		["ui.upcomingOpen"] = false,
	}
	for k, v in pairs(extra) do
		if NG.defaults[k] == nil then NG.defaults[k] = v end
	end
end
ensureDefaults()

-- A Nolvus-owned table that falls back to NolvusQuests, never the same table.
local function ownTable(slot, coreTbl)
	local L = NG.Legacy
	if not L then return end
	if L[slot] == nil or (coreTbl and L[slot] == coreTbl) then
		L[slot] = {}
	end
	if coreTbl and L[slot] ~= coreTbl then
		setmetatable(L[slot], { __index = coreTbl })
	end
end

local function restoreCoreAndSeparate()
	local ps = EC()
	if not ps then return end
	rememberCore()
	if originalGuidesList and ps.Guides and ps.Guides.List ~= originalGuidesList then
		ps.Guides.List = originalGuidesList
	end
	if originalGuidesGet and ps.Guides and ps.Guides.Get ~= originalGuidesGet then
		ps.Guides.Get = originalGuidesGet
	end
	if originalNavSetTarget and ps.Nav and ps.Nav.SetTarget ~= originalNavSetTarget then
		ps.Nav.SetTarget = originalNavSetTarget
	end
	if originalQoLGetXPStats and ps.QoL and ps.QoL.GetXPStats ~= originalQoLGetXPStats then
		ps.QoL.GetXPStats = originalQoLGetXPStats
	end
	ownTable("Guides", ps.Guides)
	ownTable("Nav", ps.Nav)
	ownTable("QoL", ps.QoL)
	local L = NG.Legacy
	if L and L.Guides then
		L.Guides.List = function()
			return NG.GuideList and NG:GuideList() or {}
		end
		-- Prefer the engine's Get (lookup by id) over the tracker stub.
		if originalGuidesGet then L.Guides.Get = nil end
	end
end

local hooked = {}
local function hookHide(frame)
	if not frame or hooked[frame] then return end
	if not frame.Hide then return end
	hooked[frame] = true
	frame:Hide()
	if frame.HookScript then
		frame:HookScript("OnShow", function(self)
			self:Hide()
		end)
	end
end

local function hideNamed(name)
	hookHide(_G[name])
end

-- Hide the engine's own window, arrow and entry points without writing NolvusQuestsDB.
local function hideCoreVisuals()
	local ps = EC()
	hideNamed("NolvusQuestsGuideFrame")
	hideNamed("NolvusQuestsNavArrow")
	hideNamed("NolvusQuestsGameMenuButton")
	hideNamed("NolvusQuestsMinimapButton")
	hideNamed("NolvusQuestsMinimap")
	if ps and ps.UI and ps.UI.GuideFrame then
		local gf = ps.UI.GuideFrame
		hookHide(gf.frame or gf.Frame or gf.F)
		if gf.Hide then pcall(gf.Hide, gf) end
	end
	if ps and ps.Nav and ps.Nav.Arrow and ps.Nav.Arrow.GetFrame then
		hookHide(ps.Nav.Arrow.GetFrame())
	end
	if ps and ps.Maps then
		local mm = ps.Maps.MinimapButton
		if type(mm) == "table" then
			if mm.GetFrame then hookHide(mm.GetFrame()) end
			hookHide(mm.frame or mm.Frame or mm.button or mm.Button)
		end
	end
	-- Settings window from the on-demand options addon, if it was opened.
	hideNamed("NolvusQuestsOptionsFrame")
	hideNamed("NolvusQuestsOptions")
	-- NolvusQuests toasts/banners (While you're here, the toast stack). Hidden
	-- only; NolvusQuestsDB is not written.
	hideNamed("NolvusQuestsWhileHereToast")
	hideNamed("NolvusQuestsToastLine")
	local ui = ps and ps.UI
	if ui then
		local T = ui.WhileHereToast
		if T then
			hookHide(T.frame)
			if T.Show and not T._ngWrapped then
				T._ngWrapped = true
				T.Show = function()
					if T.frame then T.frame:Hide() end
				end
			end
		end
	end
end

local function guideOf()
	local E = NG.Engine
	return E and E.GetGuide and E.GetGuide() or nil
end

-- A thin view for code that still reads NG.guide.title / .steps / .current.
-- Never writes .current onto the engine's registered guide table.
local function syncGuide()
	local g = guideOf()
	if not g then
		NG.guide = nil
		return
	end
	local E = NG.Engine
	local current = E and E.GetStepIndex and E.GetStepIndex() or 1
	NG.guide = {
		id = g.id,
		title = g.title,
		name = g.name or g.title,
		steps = g.steps,
		current = current,
		faction = g.faction,
		races = g.races,
		classes = g.classes or g.class,
		group = g.group,
		kind = g.kind,
		next = g.next,
		pack = g.pack,
	}
end

function NG:GuideList()
	if listingGuides then return {} end
	if not originalGuidesList then rememberCore() end
	if not originalGuidesList then return {} end
	listingGuides = true
	local ok, out = pcall(originalGuidesList)
	listingGuides = false
	if not ok then error(out) end
	return out or {}
end

function NG:AllGuides()
	return self:GuideList()
end

function NG:GuideEntry(id)
	local ps = EC()
	if originalGuidesGet then return originalGuidesGet(id) end
	if ps and ps.Guides and ps.Guides.Get then return ps.Guides.Get(id) end
end

function NG:LoadGuideById(id)
	local ps = EC()
	if not (id and ps and ps.Engine and ps.Engine.SetGuide) then return false end
	ps.Engine.SetGuide(id)
	syncGuide()
	return true
end

function NG:CurrentGuideId()
	local g = guideOf()
	return g and g.id or nil
end

function NG:CurrentStepInfo()
	local E = NG.Engine
	if not E then return nil end
	local i = (E.GetLiveStep and E.GetLiveStep()) or (E.GetStepIndex and E.GetStepIndex())
	local view = i and E.GetStepView and E.GetStepView(i)
	if not view then return nil end
	local out = { tips = {}, items = {}, title = view.title }
	local seenTip, seenItem = {}, {}
	local function tip(t)
		if type(t) == "string" and t ~= "" and not seenTip[t] and #out.tips < 6 then
			seenTip[t] = true
			out.tips[#out.tips + 1] = t
		end
	end
	for _, g in ipairs(view.goals or {}) do
		if g and g.status ~= "done" and g.status ~= "na" and g.status ~= "skipped" and not g.folded then
			if not out.npcName and (g.npcName or g.subjectKind == "npc" and g.subject) then
				out.npcName = g.npcName or g.subject
				out.npcId = g.npc
			end
			if not out.map and g.map then
				out.map, out.x, out.y = g.map, g.x, g.y
			end
			if g.item and not seenItem[g.item] and #out.items < 3 then
				seenItem[g.item] = true
				out.items[#out.items + 1] = { id = g.item, name = g.itemName or (g.subjectKind == "item" and g.subject) }
			end
			if g.t == "note" then tip(g.text) end
			tip(g.note)
		end
	end
	tip(view.note)
	for _, grp in ipairs(view.groups or {}) do
		local open = true
		if grp.done and grp.pending ~= nil and grp.pending == 0 then open = false end
		if open and grp.kind == "object" and not out.objectName and type(grp.name) == "string" and grp.name ~= "" then
			out.objectName = grp.name
			if not out.map and grp.map then out.map, out.x, out.y = grp.map, grp.x, grp.y end
		end
	end
	if not out.npcName and not out.objectName and #out.tips == 0 and #out.items == 0 then
		-- Still useful when the step only has a place.
		if not out.map then return { title = view.title, tips = out.tips, items = out.items } end
	end
	return out
end

function NG:CurrentTargets()
	local E = NG.Engine
	if not E then return nil end
	local i = (E.GetLiveStep and E.GetLiveStep()) or (E.GetStepIndex and E.GetStepIndex())
	local view = i and E.GetStepView and E.GetStepView(i)
	if not view then return nil end
	local names, ids, any = {}, {}, false
	for _, g in ipairs(view.goals or {}) do
		if g and (g.status == "active" or g.status == "open" or g.status == "manual") then
			if g.npc then ids[g.npc] = true; any = true end
			if g.mob then ids[tonumber(g.mob) or g.mob] = true; any = true end
			local n = g.npcName or (g.subjectKind == "npc" and g.subject)
			if type(n) == "string" and n ~= "" then names[n:lower()] = true; any = true end
		end
	end
	if not any then return nil end
	return { names = names, ids = ids }
end

function NG:CurrentNpcName()
	local info = self:CurrentStepInfo()
	return info and info.npcName or nil
end

function NG:CurrentUseItem()
	local E = NG.Engine
	if not E then return nil end
	local i = (E.GetLiveStep and E.GetLiveStep()) or (E.GetStepIndex and E.GetStepIndex())
	local view = i and E.GetStepView and E.GetStepView(i)
	if not view then return nil end
	for _, g in ipairs(view.goals or {}) do
		if g and g.t == "use" and g.item and g.status ~= "done" and g.status ~= "skipped" then
			return g.item
		end
	end
end

function NG:UpcomingPoints(maxN)
	local E = NG.Engine
	if E and E.UpcomingPoints then return E.UpcomingPoints(maxN) end
	maxN = maxN or 5
	local out = {}
	if not E or not E.GetStepCount or not E.GetStepView then return out end
	local live = (E.GetLiveStep and E.GetLiveStep()) or (E.GetStepIndex and E.GetStepIndex()) or 0
	local n = E.GetStepCount() or 0
	for s = live + 1, n do
		if #out >= maxN then break end
		local view = E.GetStepView(s)
		local goal = view and view.goals and (view.current and view.goals[view.current] or view.goals[1])
		if goal and goal.map and goal.x and goal.y then
			local x, y = tonumber(goal.x), tonumber(goal.y)
			if x and y and (x > 1 or y > 1) then x, y = x / 100, y / 100 end
			if x and y then
				out[#out + 1] = { mapID = goal.map, x = x, y = y, title = view.title, step = s }
			end
		end
	end
	return out
end

-- NolvusQuests Engine/Nav store map x,y in 0-100. Nolvus arrow, pins and
-- SetStepWaypoint use the client's 0-1 range. Pins placed at 0-100 sit off
-- the map; Offset() also reads 0-1, so the arrow pointed at the wrong place.
local function mapXY(x, y)
	x, y = tonumber(x), tonumber(y)
	if not x or not y then return nil end
	if x > 1 or y > 1 then x, y = x / 100, y / 100 end
	return x, y
end

local function pointFrom(src)
	if type(src) ~= "table" then return nil end
	local map = src.mapID or src.map
	local x, y = mapXY(src.x, src.y)
	if not (map and x and y) then return nil end
	local key
	if src.stepIndex then
		key = tostring(src.stepIndex) .. ":" .. tostring(src.goalIndex or 0)
	else
		key = src.key
	end
	return {
		mapID = map,
		x = x,
		y = y,
		title = src.label or src.title,
		floor = src.f,
		radius = src.r or src.radius,
		key = key,
		icon = src.icon or src.kind,
	}
end

local function pointFromStepView()
	local E = NG.Engine
	if not E then return nil end
	local i = (E.GetLiveStep and E.GetLiveStep()) or (E.GetStepIndex and E.GetStepIndex())
	local view = i and E.GetStepView and E.GetStepView(i)
	if not view then return nil end
	for _, g in ipairs(view.goals or {}) do
		if g and g.map and g.x and g.y and g.status ~= "done" and g.status ~= "na" and g.status ~= "skipped" then
			return pointFrom({ map = g.map, x = g.x, y = g.y, title = view.title, f = g.f, r = g.r, kind = g.t, stepIndex = i })
		end
	end
end

local lastEnginePoint

local function samePoint(a, b)
	if not a or not b then return not a and not b end
	return a.mapID == b.mapID
		and math.abs((a.x or 0) - (b.x or 0)) < 0.0005
		and math.abs((a.y or 0) - (b.y or 0)) < 0.0005
		and (a.title or "") == (b.title or "")
end

local function pushWaypoint(point)
	local prev = NG.guideWaypoint
	if not point then
		if not prev then return false end
		if NG.ClearStepWaypoint then
			NG:ClearStepWaypoint()
		else
			NG.guideWaypoint = nil
			if NG.RefreshArrow then NG:RefreshArrow() end
			if NG.RefreshPins then NG:RefreshPins() end
		end
		return true
	end
	if samePoint(prev, point) then return false end
	if NG.SetStepWaypoint then
		NG:SetStepWaypoint(point.mapID, point.x, point.y, point.title, point.radius, point.key, point.icon)
	else
		NG.guideWaypoint = point
		if NG.RefreshArrow then NG:RefreshArrow() end
		if NG.RefreshPins then NG:RefreshPins() end
		if NG.RefreshZoneMap then NG:RefreshZoneMap() end
	end
	return true
end

local function syncWaypoint()
	if NG.Get and NG:Get("autoWaypoints") == false then
		lastEnginePoint = nil
		-- Leave a travel hop or a pin the player set themselves.
		if NG.guideWaypoint and NG.guideWaypoint.travel then return end
		return pushWaypoint(nil)
	end
	local E = NG.Engine
	local ps = EC()
	local wp = E and E.GetWaypoint and E.GetWaypoint()
	local point = pointFrom(wp)
	if not point and ps and ps.Nav and ps.Nav.GetTarget then
		point = pointFrom(ps.Nav.GetTarget())
	end
	if not point then point = pointFromStepView() end
	-- Travel.lua may have replaced the dest with a hop (travel=true). Keep
	-- that hop while the engine's dest is unchanged.
	if point and lastEnginePoint and samePoint(lastEnginePoint, point)
		and NG.guideWaypoint and NG.guideWaypoint.travel then
		return false
	end
	lastEnginePoint = point
	return pushWaypoint(point)
end

local function refreshUI()
	syncGuide()
	syncWaypoint()
	if NG.RefreshArrow then NG:RefreshArrow() end
	if NG.RefreshPins then NG:RefreshPins() end
	if NG.RefreshTracker then NG:RefreshTracker() end
	if NG.RefreshWindow then NG:RefreshWindow() end
	if NG.RefreshMain then NG:RefreshMain() end
	if NG.RefreshNavDisplay then NG:RefreshNavDisplay() end
	if NG.RefreshButtons then NG:RefreshButtons() end
end

local function bindEvents()
	local ps = EC()
	if not (ps and ps.On) then return end
	local evs = {
		"GUIDE_CHANGED", "STEP_CHANGED", "STEP_UPDATED", "WAYPOINT_CHANGED",
		"TABS_CHANGED", "ROUTE_CHANGED", "ROUTE_ADVANCED", "WHILE_HERE_CHANGED",
		"GUIDE_SHOWN", "GUIDES_REGISTERED", "PACKS_CHANGED",
	}
	for _, ev in ipairs(evs) do
		ps.On(ev, refreshUI)
	end
	-- Open Nolvus settings / main window instead of the engine's look pages.
	ps.On("SHOW_OPTIONS", function()
		hideCoreVisuals()
		if NG.OpenSettings then NG:OpenSettings() end
	end)
	ps.On("SHOW_PICKER", function()
		hideCoreVisuals()
		if NG.OpenMainWindow then
			NG:OpenMainWindow()
		elseif NG.OpenMainSection then
			NG:OpenMainSection("guides")
		end
	end)
	ps.On("WHILE_HERE_CHANGED", function()
		if NG.RefreshWhileHereNotice then NG:RefreshWhileHereNotice() end
	end)
end

-- Nolvus-styled notices (While you're here, supply reminders, similar alerts).
-- One stone card with a bronze edge and gold title, same colours as the
-- tracker step box. No window chrome and no second frame on top of the text.
local noticeHost, noticeCards, noticeOrder

local function themeOf()
	return NG.Legacy and NG.Legacy.Theme
end

local function hideEngineToasts()
	hideNamed("NolvusQuestsWhileHereToast")
	hideNamed("NolvusQuestsToastLine")
	local old = _G.NolvusGuidesReminder
	if old and old.Hide then old:Hide() end
end

local function noticeThemePaint(card)
	if card.SetBackdrop then pcall(card.SetBackdrop, card, nil) end
	local Theme = themeOf()
	-- A previous load may have attached window chrome; take it off.
	if Theme and Theme.TrackerBackdrop then
		pcall(Theme.TrackerBackdrop, card, false)
	end
	if card.tab then card.tab:Hide() end

	local fill = card.ngFill
	if not fill then
		fill = card:CreateTexture(nil, "BACKGROUND")
		fill:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
		if fill.SetHorizTile then fill:SetHorizTile(true); fill:SetVertTile(true) end
		card.ngFill = fill
		card.ngShade = card:CreateTexture(nil, "BACKGROUND")
		card.ngShade:SetTexture("Interface\\Buttons\\WHITE8X8")
		card.ngShade:SetAllPoints(fill)
		card.ngEdge = {}
		for i = 1, 4 do
			local e = card:CreateTexture(nil, "BORDER")
			e:SetTexture("Interface\\Buttons\\WHITE8X8")
			card.ngEdge[i] = e
		end
	end
	fill:ClearAllPoints()
	fill:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
	fill:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", 0, 0)
	local sr, sg, sb, sa = 0.55, 0.50, 0.45, 0.96
	if Theme and Theme.StoneTint then
		local r, g, b = Theme.StoneTint()
		if r then sr, sg, sb = r, g, b end
	end
	if Theme and Theme.GroundAlpha then
		sa = math.min(1, (Theme.GroundAlpha() or 0.94) / 0.94)
	end
	fill:SetVertexColor(sr, sg, sb, sa)
	fill:Show()
	card.ngShade:SetVertexColor(0, 0, 0, 0.35 * sa)
	card.ngShade:Show()
	local er, eg, eb, ea = 0.42, 0.329, 0.125, 1
	if Theme and Theme.Color then
		local r, g, b, a = Theme.Color("windowBorder")
		if not r then r, g, b, a = Theme.Color("border") end
		if r then er, eg, eb, ea = r, g, b, a or 1 end
	end
	local e = card.ngEdge
	for i = 1, 4 do
		e[i]:ClearAllPoints()
		e[i]:SetVertexColor(er, eg, eb, ea)
		e[i]:Show()
	end
	e[1]:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	e[1]:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
	e[1]:SetHeight(1)
	e[2]:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
	e[2]:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	e[2]:SetHeight(1)
	e[3]:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	e[3]:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
	e[3]:SetWidth(1)
	e[4]:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
	e[4]:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
	e[4]:SetWidth(1)

	local titleR, titleG, titleB = 0.93, 0.76, 0.18
	local textR, textG, textB = 1, 1, 1
	if Theme and Theme.Color then
		local r, g, b = Theme.Color("title")
		if r then titleR, titleG, titleB = r, g, b end
		r, g, b = Theme.Color("text")
		if r then textR, textG, textB = r, g, b end
	end
	if card.title then
		if Theme and Theme.Font then Theme.Font(card.title, "heading")
		elseif NG.StyleText then NG:StyleText(card.title, 12) end
		card.title:SetTextColor(titleR, titleG, titleB, 1)
		card.title:SetDrawLayer("OVERLAY")
	end
	if card.body then
		if Theme and Theme.Font then Theme.Font(card.body, "body")
		elseif NG.StyleText then NG:StyleText(card.body, 12) end
		card.body:SetTextColor(textR, textG, textB, 1)
		card.body:SetDrawLayer("OVERLAY")
	end
end

local function layoutNotices()
	if not noticeHost then return end
	local y, width, any = 0, 320, false
	for _, kind in ipairs(noticeOrder or {}) do
		local card = noticeCards and noticeCards[kind]
		if card and card:IsShown() then
			any = true
			card:ClearAllPoints()
			card:SetPoint("TOP", noticeHost, "TOP", 0, -y)
			width = math.max(width, card:GetWidth() or 320)
			y = y + (card:GetHeight() or 0) + 8
		end
	end
	if not any then
		noticeHost:Hide()
		return
	end
	noticeHost:SetSize(width, math.max(y, 20))
	noticeHost:Show()
end

local function ensureNoticeHost()
	if noticeHost then return noticeHost end
	local host = CreateFrame("Frame", "NolvusGuidesNoticeHost", UIParent)
	host:SetSize(320, 20)
	host:SetFrameStrata("HIGH")
	host:SetClampedToScreen(true)
	host:SetMovable(true)
	if NG.RestorePosition then NG:RestorePosition("notice", host, "TOP", 0, -80) end
	if not host:GetPoint() then host:SetPoint("TOP", UIParent, "TOP", 0, -80) end
	noticeHost, noticeCards, noticeOrder = host, {}, {}
	return host
end

local function hideNotice(kind)
	local card = noticeCards and noticeCards[kind]
	if not card then return end
	card:Hide()
	card.onClick, card.onRightClick, card.hideAt = nil, nil, nil
	layoutNotices()
end

function NG:HideNotice(kind)
	hideNotice(kind)
end

function NG:ShowNotice(kind, title, text, opts)
	if not kind or (not title and not text) then return end
	opts = opts or {}
	local host = ensureNoticeHost()
	local card = noticeCards[kind]
	if not card then
		card = CreateFrame("Button", "NolvusGuidesNotice_" .. kind, host)
		card:SetWidth(320)
		card:SetFrameStrata("HIGH")
		card:SetFrameLevel(100)
		card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		card:RegisterForDrag("LeftButton")
		card:SetClampedToScreen(true)
		card.title = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		card.title:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
		card.title:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -8)
		card.title:SetJustifyH("LEFT")
		card.title:SetWordWrap(false)
		card.body = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		card.body:SetPoint("TOPLEFT", card.title, "BOTTOMLEFT", 0, -4)
		card.body:SetWidth(296)
		card.body:SetJustifyH("LEFT")
		card.body:SetJustifyV("TOP")
		card.body:SetWordWrap(true)
		card:SetScript("OnClick", function(self, button)
			if button == "RightButton" then
				if self.onRightClick then self.onRightClick() end
			else
				if self.onClick then self.onClick() end
			end
			hideNotice(kind)
		end)
		card:SetScript("OnDragStart", function()
			if NG.Get and NG:Get("lockFrames") then return end
			host:StartMoving()
		end)
		card:SetScript("OnDragStop", function()
			host:StopMovingOrSizing()
			if NG.SavePosition then NG:SavePosition("notice", host) end
		end)
		card:SetScript("OnUpdate", function(self)
			local hideAt = self.hideAt
			if hideAt and GetTime and GetTime() >= hideAt then
				if self.holdOnHover and self:IsMouseOver() then
					self.hideAt = GetTime() + 2
					return
				end
				hideNotice(kind)
			end
		end)
		noticeCards[kind] = card
		noticeOrder[#noticeOrder + 1] = kind
	end
	hideEngineToasts()
	card.onClick, card.onRightClick = opts.onClick, opts.onRightClick
	card.holdOnHover = opts.hold ~= false
	card.title:SetText(title or "")
	card.body:SetText(text or "")
	noticeThemePaint(card)
	local function fit()
		card.body:SetWidth(math.max(40, (card:GetWidth() or 320) - 24))
		local h = 8 + (card.title:GetStringHeight() or 14) + 4 + (card.body:GetStringHeight() or 14) + 10
		card:SetHeight(math.max(40, h))
	end
	fit()
	local dur = tonumber(opts.duration) or 8
	card.hideAt = (GetTime and GetTime() or 0) + math.max(2, dur)
	card:Show()
	layoutNotices()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function() if card:IsShown() then fit(); layoutNotices() end end)
	end
	return card
end

function NG:RepaintNotices()
	if not noticeCards then return end
	for _, card in pairs(noticeCards) do
		if card:IsShown() then noticeThemePaint(card) end
	end
	layoutNotices()
end

local function hereLine(v)
	if not v then return nil end
	local ps = EC()
	local body
	if ps and ps.UI and ps.UI.HereText then
		body = ps.UI.HereText(v)
	end
	body = body or v.hereText or v.text or v.label or ""
	local dist
	if v.yards then
		if ps and ps.FormatDistance then
			dist = ps.FormatDistance(v.yards, { round = 5 })
		else
			dist = string.format("%d yd", math.floor(v.yards + 0.5))
		end
	end
	local title = "While you're here"
	if dist then title = title .. "  \194\183  " .. dist end
	return title, body
end

-- Only a new line opens the notice (same rule as NolvusQuests). Yard updates
-- refresh the text of a card already up and must not restart its timer.
local seenWhile, shownWhile = 0, nil

local function fillWhileCard(card, title, body)
	if not card then return end
	card.title:SetText(title or "")
	card.body:SetText(body or "")
	noticeThemePaint(card)
	card:SetHeight(math.max(40, 8 + (card.title:GetStringHeight() or 14) + 4 + (card.body:GetStringHeight() or 14) + 10))
	layoutNotices()
end

function NG:RefreshWhileHereNotice()
	local E = NG.Engine
	local list = E and E.GetWhileHereList and E.GetWhileHereList() or {}
	local newest, cur, newestIndex, curIndex = nil, nil, 1, 1
	for i, v in ipairs(list) do
		if (v.appeared or 0) > seenWhile and (not newest or v.appeared > newest.appeared) then
			newest, newestIndex = v, i
		end
		if shownWhile and v.appeared == shownWhile then
			cur, curIndex = v, i
		end
	end
	if not newest then
		if cur then
			local card = noticeCards and noticeCards.whilehere
			if card and card:IsShown() then
				local title, body = hereLine(cur)
				card.onClick = function()
					if E and E.AimWhileHere then E.AimWhileHere(curIndex) end
				end
				card.onRightClick = function()
					if E and E.DismissWhileHere then E.DismissWhileHere(curIndex) end
				end
				fillWhileCard(card, title, body)
			end
		else
			shownWhile = nil
			hideNotice("whilehere")
		end
		return
	end
	seenWhile = newest.appeared or seenWhile
	shownWhile = newest.appeared
	local title, body = hereLine(newest)
	NG:ShowNotice("whilehere", title, body, {
		duration = 8,
		hold = true,
		onClick = function()
			if E and E.AimWhileHere then E.AimWhileHere(newestIndex) end
		end,
		onRightClick = function()
			if E and E.DismissWhileHere then E.DismissWhileHere(newestIndex) end
		end,
	})
end

function NG:InitNotices()
	ensureNoticeHost()
	local Theme = themeOf()
	if Theme and Theme.OnChanged then
		Theme.OnChanged(function()
			NG:RepaintNotices()
		end)
	end
	if NG.RefreshWhileHereNotice then NG:RefreshWhileHereNotice() end
end

NG:AddModule("SUP80Adapter", function()
	attachEngine()
	restoreCoreAndSeparate()
	syncGuide()
	syncWaypoint()
	hideCoreVisuals()
	bindEvents()
	if NG.InitNotices then NG:InitNotices() end
	if C_Timer and C_Timer.NewTicker then
		-- Guide frame and arrow are often created just after login.
		C_Timer.NewTicker(0.5, hideCoreVisuals, 40)
		-- Waypoint can be ready only after login evaluate; a missed event
		-- would leave the Nolvus arrow empty. Cheap, and pushWaypoint no-ops
		-- when the dest has not moved.
		C_Timer.NewTicker(1, function()
			if syncWaypoint() then return end
			if NG.guideWaypoint and NG.RefreshArrow and NG.WantHudArrow and NG:WantHudArrow() then
				-- RefreshArrow is a no-op until Modules/Arrow.lua has built
				-- the frame (this module runs first).
				local arrow = _G.NolvusGuidesArrow
				if arrow and not arrow:IsShown() then NG:RefreshArrow() end
			end
		end)
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			syncWaypoint()
			if NG.RefreshArrow then NG:RefreshArrow() end
			if NG.RefreshPins then NG:RefreshPins() end
		end)
		C_Timer.After(1, function()
			syncWaypoint()
			if NG.RefreshArrow then NG:RefreshArrow() end
			if NG.RefreshPins then NG:RefreshPins() end
			hideCoreVisuals()
		end)
	end
	NG:On("ADDON_LOADED", function(_, name)
		if type(name) == "string" and name:find("NolvusQuests", 1, true) then
			hideCoreVisuals()
		end
	end)
	NG:On("PLAYER_ENTERING_WORLD", function()
		syncWaypoint()
		if NG.RefreshArrow then NG:RefreshArrow() end
		if NG.RefreshPins then NG:RefreshPins() end
		hideCoreVisuals()
		if NG.RefreshWhileHereNotice then NG:RefreshWhileHereNotice() end
	end)
	if NG.Watch then
		NG:Watch({ "autoWaypoints", "showArrow", "pinsShow" }, function()
			syncWaypoint()
			if NG.RefreshArrow then NG:RefreshArrow() end
			if NG.RefreshPins then NG:RefreshPins() end
		end)
		NG:Watch({ "theme", "font", "fontSize", "lockFrames" }, function()
			if NG.RepaintNotices then NG:RepaintNotices() end
		end)
	end
	refreshUI()
end)
