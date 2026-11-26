-- From Nolvus 2.x (Nolvus_Collections, GPL-3.0). Runs on the 2.x adapter (Legacy\Shim.lua, Screens\Picker.lua,
-- Screens\Data.lua): a page in the main window; sources come from our NGForeverDB data and the game's journals.
local _, NG = ...
local ns = NG.Legacy
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
if not (UI and W) then return end
local L = ns.L
local floor, max, min, format, ipairs, pairs, type, tostring = math.floor, math.max, math.min, string.format, ipairs, pairs, type, tostring

local AS = {}
UI.ArmourSets = AS
local KEY = "ArmourSets"

local SH = W.SHELL or { pad = 32, side = 20, sidebar = 220 }
local DETAIL_W = 372
local MODEL_H = 230
local ROW_H, PIECE_H, OTHER_H = 28, 46, 16
local LIST_MAX = 300
local DOT = "  \194\183  "

local SOURCE_ICON = { [1] = "icon-kill", [2] = "icon-accept", [3] = "icon-vendor", [4] = "icon-explore", [5] = "icon-achieve", [6] = "icon-craft" }
local BOSS = 1

local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d, e, f, g, h, i, j, k = pcall(fn, ...)
	if ok then return a, b, c, d, e, f, g, h, i, j, k end
	return nil
end
local function secret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end
local function str(v) return type(v) == "string" and not secret(v) and v ~= "" and v or nil end
local function G(name, fallback)
	local v = _G[name]
	if type(v) == "string" and v ~= "" then return v end
	return fallback
end

---------------------------------------------------------------------------
-- Data (no frames: the headless tests call these)
---------------------------------------------------------------------------

function AS.CustomSets()
	local TC = C_TransmogCollection
	local out = {}
	local ids = TC and call(TC.GetCustomSets)
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		local name, icon = call(TC.GetCustomSetInfo, id)
		out[#out + 1] = { kind = "custom", id = id, name = str(name) or (L["Custom set"] .. " " .. tostring(id)), icon = icon }
	end
	table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
	return out
end

function AS.GameSets()
	local TS = C_TransmogSets
	local out = {}
	local all = TS and call(TS.GetAllSets)
	for _, s in ipairs(type(all) == "table" and all or {}) do
		if type(s) == "table" and s.validForCharacter ~= false and not (s.hiddenUntilCollected and not s.collected) then
			out[#out + 1] = {
				kind = "game", id = s.setID, name = str(s.name) or tostring(s.setID),
				label = str(s.label) or str(s.description), expansion = tonumber(s.expansionID) or 0,
				order = tonumber(s.uiOrder) or 0, collected = s.collected == true,
			}
		end
	end
	table.sort(out, function(a, b)
		if a.expansion ~= b.expansion then return a.expansion > b.expansion end
		if a.order ~= b.order then return a.order < b.order end
		return a.name < b.name
	end)
	return out
end

function AS.SourcesOf(set)
	local out = {}
	if not set then return out end
	if set.kind == "custom" then
		local TC = C_TransmogCollection
		local list = TC and call(TC.GetCustomSetItemTransmogInfoList, set.id)
		local none = Constants and Constants.Transmog and Constants.Transmog.NoTransmogID or 0
		local seen = {}
		for slot, info in ipairs(type(list) == "table" and list or {}) do
			for _, id in ipairs({ info.appearanceID, info.secondaryAppearanceID }) do
				if type(id) == "number" and id ~= none and id > 0 and not seen[id]
					and not call(TC.IsAppearanceHiddenVisual, id) then
					seen[id] = true
					out[#out + 1] = id
				end
			end
		end
	else
		local TS = C_TransmogSets
		local list = TS and call(TS.GetSetPrimaryAppearances, set.id)
		for _, a in ipairs(type(list) == "table" and list or {}) do
			if type(a) == "table" and type(a.appearanceID) == "number" then out[#out + 1] = a.appearanceID end
		end
	end
	return out
end

local function typeText(t)
	if type(t) ~= "number" then return L["Unknown source"] end
	return G("TRANSMOG_SOURCE_" .. t, L["Unknown source"])
end
AS.TypeText = typeText

function AS.DropText(drop)
	if type(drop) ~= "table" then return nil end
	local enc, inst = str(drop.encounter), str(drop.instance)
	if not (enc and inst) then return nil end
	local where = format(G("WARDROBE_TOOLTIP_ENCOUNTER_SOURCE", "%s in %s"), enc, inst)
	local diffs = type(drop.difficulties) == "table" and drop.difficulties or {}
	if diffs[1] then
		return format(G("WARDROBE_TOOLTIP_BOSS_DROP_FORMAT_WITH_DIFFICULTIES", "Boss Drop: %s (%s)"), where,
			table.concat(diffs, G("PLAYER_LIST_DELIMITER", ", ")))
	end
	return format(G("WARDROBE_TOOLTIP_BOSS_DROP_FORMAT", "Boss Drop: %s"), where)
end

local pieceCache = {}
function AS.Piece(sourceID)
	local hit = pieceCache[sourceID]
	if hit and hit.name then return hit end
	local TC = C_TransmogCollection
	local si = TC and call(TC.GetSourceInfo, sourceID)
	if type(si) ~= "table" then return nil end
	local ai = call(TC.GetAppearanceInfoBySource, sourceID)
	local p = {
		sourceID = sourceID, itemID = si.itemID, visualID = si.visualID, quality = si.quality,
		name = str(si.name), sourceType = si.sourceType,
		collected = (type(ai) == "table" and ai.appearanceIsCollected) or si.isCollected == true,
	}
	if not p.name and si.itemID and C_Item and C_Item.GetItemNameByID then
		p.name = str(call(C_Item.GetItemNameByID, si.itemID))
		if not p.name and C_Item.RequestLoadItemDataByID then call(C_Item.RequestLoadItemDataByID, si.itemID) end
	end
	p.icon = si.itemID and C_Item and call(C_Item.GetItemIconByID, si.itemID) or nil
	p.typeText = typeText(p.sourceType)
	p.drops = {}
	if p.sourceType == BOSS then
		local drops = call(TC.GetAppearanceSourceDrops, sourceID)
		for _, d in ipairs(type(drops) == "table" and drops or {}) do
			local t = AS.DropText(d)
			if t then p.drops[#p.drops + 1] = { text = t, instance = str(d.instance), encounter = str(d.encounter), raid = d.instanceType == 2 } end
		end
	end
	p.others = {}
	local ids = p.visualID and call(TC.GetAllAppearanceSources, p.visualID)
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		if id ~= sourceID then
			local o = call(TC.GetSourceInfo, id)
			if type(o) == "table" then
				local n = str(o.name) or (o.itemID and C_Item and str(call(C_Item.GetItemNameByID, o.itemID)))
				if n then p.others[#p.others + 1] = { name = n, typeText = typeText(o.sourceType), quality = o.quality } end
			end
		end
	end
	pieceCache[sourceID] = p
	return p
end
function AS.ClearCache() pieceCache = {} end

-- Where a piece comes from in our own data (the Codex, filled in from what your collector saw):
-- used when the game's wardrobe only names a source type, and to route you there.
local function spotText(r)
	local t = { r.label or "" }
	if r.detail and r.detail ~= "" then t[#t + 1] = r.detail end
	if r.x and r.y then t[#t + 1] = format("%.1f, %.1f", r.x, r.y) end
	return table.concat(t, DOT)
end
function AS.WhereOf(p)
	local Lk = ns.Lookup
	if not (p and p.itemID and Lk and Lk.Sources) then return end
	local list = Lk.Sources("item", p.itemID) or {}
	p.where = {}
	for i, r in ipairs(list) do
		if i > 3 then break end
		p.where[i] = { text = spotText(r), available = r.available }
	end
	local best = Lk.BestSource and Lk.BestSource(list)
	p.bestIndex = nil
	for i, r in ipairs(list) do if r == best then p.bestIndex = i end end
end

local journal = {}
function AS.FindJournal(instanceName, encounterName)
	if not instanceName then return nil end
	local k = instanceName .. "\1" .. (encounterName or "")
	if journal[k] ~= nil then return journal[k][1], journal[k][2] end
	if not (EJ_GetNumTiers and EJ_SelectTier and EJ_GetInstanceByIndex) then return nil end
	local keep = EJ_GetCurrentTier and call(EJ_GetCurrentTier)
	local iid, eid
	local tiers = call(EJ_GetNumTiers) or 0
	for tier = tiers, 1, -1 do
		call(EJ_SelectTier, tier)
		for _, raid in ipairs({ true, false }) do
			local i = 1
			while not iid do
				local id, name = call(EJ_GetInstanceByIndex, i, raid)
				if not id then break end
				if name == instanceName then iid = id end
				i = i + 1
			end
			if iid then break end
		end
		if iid then break end
	end
	if iid and encounterName and EJ_SelectInstance and EJ_GetEncounterInfoByIndex then
		call(EJ_SelectInstance, iid)
		local i = 1
		while true do
			local name, _, bossID = call(EJ_GetEncounterInfoByIndex, i, iid)
			if not name then break end
			if name == encounterName then eid = bossID break end
			i = i + 1
		end
	end
	if keep then call(EJ_SelectTier, keep) end
	journal[k] = { iid or false, eid or false }
	return iid or nil, eid or nil
end

local entrances
function AS.Entrance(journalInstanceID)
	if not journalInstanceID then return nil end
	if not entrances then
		entrances = {}
		local EJ, M = C_EncounterJournal, C_Map
		if not (EJ and EJ.GetDungeonEntrancesForMap and M and M.GetMapChildrenInfo) then return nil end
		local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
		local maps = call(M.GetMapChildrenInfo, 946, zone, true) or {}
		for _, m in ipairs(maps) do
			for _, e in ipairs(call(EJ.GetDungeonEntrancesForMap, m.mapID) or {}) do
				local id = e.journalInstanceID
				local pos = e.position
				local x, y
				if pos then
					if pos.GetXY then x, y = pos:GetXY() else x, y = pos.x, pos.y end
				end
				if id and x and y and not entrances[id] then entrances[id] = { map = m.mapID, x = x, y = y, name = str(e.name) } end
			end
		end
	end
	local e = entrances[journalInstanceID]
	if not e then return nil end
	return e.map, e.x, e.y, e.name
end
function AS.ResetEntrances() entrances = nil; journal = {} end

local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end

function AS.OpenJournal(p, drop)
	drop = drop or (p and p.drops and p.drops[1])
	if not drop then return false end
	if inCombat() then AS.note = L["The Adventure Guide opens after combat."] return false end
	if EncounterJournal_LoadUI then call(EncounterJournal_LoadUI)
	elseif C_AddOns and C_AddOns.LoadAddOn then call(C_AddOns.LoadAddOn, "Blizzard_EncounterJournal") end
	local iid, eid = AS.FindJournal(drop.instance, drop.encounter)
	if not iid or not EncounterJournal_OpenJournal then
		AS.note = format(L["%s is not in the Adventure Guide."], drop.instance or "?")
		return false
	end
	local ok = pcall(EncounterJournal_OpenJournal, nil, iid, eid, nil, nil, p and p.itemID or nil)
	return ok
end

function AS.GuideMe(p, drop)
	drop = drop or (p and p.drops and p.drops[1])
	if not drop then return false end
	local iid = AS.FindJournal(drop.instance, drop.encounter)
	local map, x, y, name = AS.Entrance(iid)
	local Nav = ns.Nav
	-- the answer goes on the page (AS.note), never into chat
	if not (map and Nav and Nav.SetTarget) then
		AS.note = format(L["No entrance found for %s."], drop.instance or "?")
		return false
	end
	Nav.SetTarget(map, x * 100, y * 100, name or drop.instance, nil, "dungeon")
	AS.note = format(L["Arrow set to the entrance of %s."], name or drop.instance)
	return true
end

function AS.FindGuide(p)
	if not (p and p.name) then return false end
	if UI.ShowLookup then UI.ShowLookup({ query = p.name }) return true end
	return false
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local shell, root, list, details
local group = "custom"
local query = ""
local sets = { custom = {}, game = {} }
local sel, selPiece
local pieces = {}
local rowPool, pieceRows = {}, {}

local function qualityRGB(q)
	local C = C_Item and C_Item.GetItemQualityColor
	if type(q) == "number" and C then
		local r, g, b = call(C, q)
		if r then return r, g, b end
	end
	return 1, 1, 1
end

local function reload()
	sets.custom = AS.CustomSets()
	sets.game = AS.GameSets()
end

local function shown()
	local src = sets[group] or {}
	if query == "" then return src end
	local q = query:lower()
	local out = {}
	for _, s in ipairs(src) do
		if s.name:lower():find(q, 1, true) then out[#out + 1] = s end
	end
	return out
end
AS.Shown = shown

local function row(i)
	local r = rowPool[i]
	if r then return r end
	r = CreateFrame("Button", nil, list.Child)
	r:SetHeight(ROW_H)
	if W.Hover then W.Hover(r) end
	r.Selected = r:CreateTexture(nil, "BACKGROUND")
	r.Selected:SetTexture(Theme.Media("white"))
	r.Selected:SetAllPoints(r)
	W.Painter(r.Selected, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(16, 16)
	r.Icon:SetPoint("LEFT", r, "LEFT", 10, 0)
	r.Title = W.Text(r, "body", "text")
	r.Title:SetPoint("LEFT", r, "LEFT", 34, 0)
	r.Sub = W.Text(r, "small", "textMuted")
	r.Sub:SetJustifyH("RIGHT")
	r.Sub:SetPoint("RIGHT", r, "RIGHT", -14, 0)
	r:SetScript("OnClick", function(self) AS.Select(self.psSet) end)
	rowPool[i] = r
	return r
end

local function pieceRow(i)
	local r = pieceRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, details.Scroll.Child)
	if W.Hover then W.Hover(r) end
	r.Selected = r:CreateTexture(nil, "BACKGROUND")
	r.Selected:SetTexture(Theme.Media("white"))
	r.Selected:SetAllPoints(r)
	W.Painter(r.Selected, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(24, 24)
	r.Icon:SetPoint("TOPLEFT", r, "TOPLEFT", 6, -6)
	r.Name = W.Text(r, "body", "text")
	r.Name:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -6)
	r.Name:SetWidth(DETAIL_W - 2 * SH.side - 120)
	r.Name:SetWordWrap(false)
	r.State = W.Text(r, "small", "textMuted")
	r.State:SetJustifyH("RIGHT")
	r.State:SetPoint("TOPRIGHT", r, "TOPRIGHT", -8, -8)
	r.Source = W.Text(r, "small", "textDim")
	r.Source:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -24)
	r.Source:SetWidth(DETAIL_W - 2 * SH.side - 46)
	r.Source:SetJustifyH("LEFT")
	r.Source:SetWordWrap(true)
	r.Others = W.Text(r, "small", "textMuted")
	r.Others:SetJustifyH("LEFT")
	r.Others:SetJustifyV("TOP")
	r.Others:SetWordWrap(true)
	r.Others:SetWidth(DETAIL_W - 2 * SH.side - 46)
	r:SetScript("OnClick", function(self) AS.SelectPiece(self.psIndex) end)
	pieceRows[i] = r
	return r
end

local function paintModel()
	local m = details and details.Model
	if not m then return end
	if not sel then m:Hide() return end
	m:Show()
	call(m.SetUnit, m, "player")
	call(m.Undress, m)
	for _, p in ipairs(pieces) do call(m.TryOn, m, p.sourceID) end
	if m.psApply then m.psApply() end
end

local function paintButtons()
	local d = details
	local p = selPiece and pieces[selPiece]
	local boss = p and p.drops and p.drops[1]
	d.Primary:SetShown(p ~= nil)
	d.Secondary:SetShown(boss ~= nil)
	d.Primary:ClearAllPoints()
	if boss then
		d.Primary:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", SH.side, SH.side)
	else
		d.Primary:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side, SH.side)
	end
	if boss then
		W.SetButtonText(d.Primary, L["Guide me"])
		d.Primary.psTip = L["Point the arrow at the entrance of the dungeon or raid."]
		d.Note:SetText(AS.note or boss.text)
	elseif p and p.bestIndex then
		W.SetButtonText(d.Primary, L["Guide me"])
		d.Primary.psTip = L["Opens a guide that takes you to the best place to get it."]
		d.Note:SetText(AS.note or (p.where[p.bestIndex] or p.where[1] or {}).text or "")
	elseif p then
		W.SetButtonText(d.Primary, L["Find a guide"])
		d.Primary.psTip = L["Search the guides for this item."]
		d.Note:SetText(format(L["The game only says: %s."], p.typeText))
	else
		d.Note:SetText(sel and L["Pick a piece to see where it comes from."] or "")
	end
end

function AS.RenderDetails()
	if not details then return end
	local d = details
	if not sel then
		d.Title:SetText(L["Armour Sets"])
		d.Sub:SetText(L["Pick a set to see it on your character and where each piece comes from."])
		for _, r in ipairs(pieceRows) do r:Hide() end
		paintModel()
		paintButtons()
		return
	end
	local have = 0
	for _, p in ipairs(pieces) do if p.collected then have = have + 1 end end
	d.Title:SetText(sel.name)
	d.Sub:SetText(format(L["%d of %d collected"], have, #pieces) .. (sel.label and (DOT .. sel.label) or ""))
	local y = 0
	local width = DETAIL_W - 2 * SH.side
	for i, p in ipairs(pieces) do
		local r = pieceRow(i)
		r.psIndex = i
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", d.Scroll.Child, "TOPLEFT", 0, -y)
		r:SetWidth(width)
		r.Icon:SetTexture(p.icon or 134400)
		r.Name:SetText(p.name or L["Loading..."])
		r.Name:SetTextColor(qualityRGB(p.quality))
		r.State:SetText(p.collected and L["Collected"] or L["Not collected"])
		W.Color(r.State, p.collected and "success" or "textMuted")
		local open = i == selPiece
		local lines = {}
		if p.drops[1] then
			for _, dr in ipairs(p.drops) do lines[#lines + 1] = dr.text end
		elseif p.where and p.where[1] then
			for j, w in ipairs(p.where) do
				if j > (open and 3 or 1) then break end
				lines[#lines + 1] = w.available and w.text or ("|cff8a8a8a" .. w.text .. "|r")
			end
		else
			lines[1] = p.typeText
		end
		r.Source:SetText(table.concat(lines, "\n"))
		local h = PIECE_H + (#lines - 1) * 14
		r.Selected:SetShown(open)
		if open and #p.others > 0 then
			local o = { G("WARDROBE_OTHER_ITEMS", L["Other items using this appearance:"]) }
			for _, it in ipairs(p.others) do o[#o + 1] = "  " .. it.name .. " (" .. it.typeText .. ")" end
			r.Others:SetText(table.concat(o, "\n"))
			r.Others:ClearAllPoints()
			r.Others:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -(h - 4))
			r.Others:Show()
			h = h + #o * OTHER_H + 4
		else
			r.Others:Hide()
		end
		r:SetHeight(h)
		r:Show()
		y = y + h + 2
	end
	for i = #pieces + 1, #pieceRows do pieceRows[i]:Hide() end
	W.SetScrollContent(d.Scroll, y + 4)
	paintButtons()
end

function AS.RenderList()
	if not list then return end
	local items = shown()
	local y = 4
	local n = min(#items, LIST_MAX)
	for i = 1, n do
		local s = items[i]
		local r = row(i)
		r.psSet = s
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", list.Child, "TOPLEFT", 12, -y)
		r:SetPoint("RIGHT", list, "RIGHT", -12, 0)
		r.Icon:SetTexture(s.icon or Theme.Media(s.kind == "custom" and "icon-collect" or "icon-achieve"))
		r.Title:SetText(s.name)
		r.Sub:SetText(s.label or "")
		r.Selected:SetShown(sel ~= nil and sel.kind == s.kind and sel.id == s.id)
		r:Show()
		y = y + ROW_H
	end
	for i = n + 1, #rowPool do rowPool[i]:Hide() end
	root.Empty:SetShown(#items == 0)
	if #items == 0 then
		root.Empty:SetText(group == "custom" and L["No custom sets yet. Make one in the game's Transmog window (Custom Sets tab)."] or L["No sets match."])
	elseif #items > LIST_MAX then
		root.Empty:Show()
		root.Empty:SetText(format(L["%d more: type in the search to narrow the list."], #items - LIST_MAX))
	end
	root.Empty:ClearAllPoints()
	root.Empty:SetPoint("TOPLEFT", list.Child, "TOPLEFT", SH.pad - 12, -(y + 8))
	W.SetScrollContent(list, y + 60)
end

function AS.Select(set)
	sel = set
	selPiece = nil
	pieces = {}
	for _, id in ipairs(AS.SourcesOf(set)) do
		local p = AS.Piece(id)
		if p then
			if not p.where then AS.WhereOf(p) end
			pieces[#pieces + 1] = p
		end
	end
	for i, p in ipairs(pieces) do if not p.collected and p.drops[1] then selPiece = i break end end
	if root and root:IsVisible() then
		AS.RenderList()
		AS.RenderDetails()
		paintModel()
	end
end
function AS.Selected() return sel, pieces, selPiece end

function AS.SelectPiece(i)
	AS.note = nil
	selPiece = (selPiece ~= i) and i or nil
	AS.RenderDetails()
end

local function primary()
	local p = selPiece and pieces[selPiece]
	if not p then return end
	AS.note = nil
	if p.drops[1] then
		AS.GuideMe(p)
		paintButtons()
		return
	end
	local Lk = ns.Lookup
	if p.bestIndex and Lk and Lk.Guide then
		local gid = Lk.Guide("item", p.itemID, p.bestIndex)
		if gid then
			ns.Set("ui.shown", true)
			if shell then shell:Hide() end
			return
		end
	end
	AS.FindGuide(p)
end
local function secondary()
	local p = selPiece and pieces[selPiece]
	AS.note = nil
	if p and p.drops[1] then AS.OpenJournal(p) paintButtons() end
end

local events = CreateFrame("Frame")
local refreshPending = false
local function refreshSoon()
	if refreshPending then return end
	refreshPending = true
	ns.After(0.3, function()
		refreshPending = false
		if not (root and root:IsVisible()) then return end
		AS.ClearCache()
		reload()
		if sel then AS.Select(sel) else AS.RenderList() AS.RenderDetails() end
	end)
end
events:SetScript("OnEvent", refreshSoon)
local EVENTS = { "TRANSMOG_COLLECTION_ITEM_UPDATE", "TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_COLLECTION_SOURCE_ADDED",
	"TRANSMOG_OUTFITS_CHANGED", "GET_ITEM_INFO_RECEIVED" }
local function listen(on)
	for _, e in ipairs(EVENTS) do
		if on then pcall(events.RegisterEvent, events, e) else pcall(events.UnregisterEvent, events, e) end
	end
end

function AS.Build(parent, hub)
	if root then return root end
	shell = hub
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	list = W.Scroll(root)
	list:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -4)
	list:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -(DETAIL_W + 4), 4)
	list.Child:SetWidth(max(200, (parent:GetWidth() or 700) - DETAIL_W - 8))
	root.Empty = W.Text(list.Child, "note", "textDim")
	root.Empty:SetWordWrap(true)
	root.Empty:SetWidth(360)
	root.Empty:Hide()

	local d = CreateFrame("Frame", nil, root)
	details = d
	d:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
	d:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
	d:SetWidth(DETAIL_W)
	d:EnableMouse(true)
	W.Fill(d, "panel")
	local rule = W.Divider(d, true)
	rule:SetPoint("TOPLEFT", d, "TOPLEFT", 0, 0)
	rule:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", 0, 0)
	local okModel, m = pcall(CreateFrame, "DressUpModel", nil, d)
	if okModel and m then
		m:SetPoint("TOPLEFT", d, "TOPLEFT", 1, 0)
		m:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, 0)
		m:SetHeight(MODEL_H)
		call(m.SetAutoDress, m, false)
		d.Model = m
		-- drag to turn, wheel to zoom, and the game's own zoom and rotate buttons
		if W.ModelControls then W.ModelControls(m, { dist = 1, minDist = 0.5, maxDist = 2.5 }) else m:EnableMouse(false) end
	end
	d.Title = W.Text(d, "display", "text")
	d.Title:SetPoint("TOPLEFT", d, "TOPLEFT", SH.side, -(MODEL_H + 8))
	d.Title:SetWidth(DETAIL_W - 2 * SH.side)
	d.Title:SetJustifyH("LEFT")
	d.Title:SetWordWrap(false)
	d.Sub = W.Text(d, "small", "textDim")
	d.Sub:SetPoint("TOPLEFT", d.Title, "BOTTOMLEFT", 0, -4)
	d.Sub:SetWidth(DETAIL_W - 2 * SH.side)
	d.Sub:SetJustifyH("LEFT")
	d.Sub:SetWordWrap(true)
	d.Scroll = W.Scroll(d)
	d.Scroll:SetPoint("TOPLEFT", d, "TOPLEFT", SH.side, -(MODEL_H + 56))
	d.Scroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side + 8, SH.side + 24 + 44)
	d.Scroll.Child:SetWidth(DETAIL_W - 2 * SH.side)
	d.Note = W.Text(d, "note", "textDim")
	d.Note:SetWordWrap(true)
	d.Note:SetJustifyH("LEFT")
	d.Note:SetJustifyV("BOTTOM")
	d.Note:SetWidth(DETAIL_W - 2 * SH.side)
	d.Note:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", SH.side, SH.side + 24 + 10)
	d.Primary = W.Button(d, L["Guide me"], primary, { primary = true, compact = true, height = 24, icon = "icon-goto" })
	d.Primary:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", SH.side, SH.side)
	d.Primary:SetScript("OnEnter", W.SimpleTip)
	d.Primary:SetScript("OnLeave", W.HideTip)
	d.Secondary = W.Button(d, L["Open Adventure Guide"], secondary, { compact = true, height = 24, icon = "icon-dungeon" })
	d.Secondary:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side, SH.side)
	d.Secondary.psTip = L["Open the game's Adventure Guide at this boss (out of combat)."]
	d.Secondary:SetScript("OnEnter", W.SimpleTip)
	d.Secondary:SetScript("OnLeave", W.HideTip)

	root:SetScript("OnShow", function() listen(true) end)
	root:SetScript("OnHide", function() listen(false) end)
	listen(true)
	return root
end

function AS.Render()
	if shell and W.ShellTitle then
		W.ShellTitle(shell, L["Armour Sets"], L["Your custom sets and the game's sets: see them on you, and where each piece comes from."])
	end
	reload()
	if sel then AS.Select(sel) else AS.RenderList() AS.RenderDetails() paintModel() end
end

function AS.Nav()
	local n1, n2 = #sets.custom, #sets.game
	return {
		{ key = "back", label = L["All Guides"], icon = "compact" },
		{ key = "custom", label = L["Custom sets"], icon = "icon-collect", count = n1 },
		{ key = "game", label = L["Game sets"], icon = "icon-achieve", count = n2 },
	}, group
end

function AS.OnNav(k)
	local P = UI.Picker
	if k == "back" then
		if P and P.ShowSection then P.ShowSection(nil) end
		return
	end
	if k == "custom" or k == "game" then
		group = k
		if P and P.Render then P.Render() end
	end
end
function AS.Group() return group end

function AS.Search(text)
	query = type(text) == "string" and text or ""
	if list then AS.RenderList() end
end
AS.SetQuery = AS.Search

AS.history = {
	key = function() return group end,
	save = function() return { group = group, query = query, sel = sel, piece = selPiece, scroll = list and list:GetVerticalScroll() or 0 } end,
	restore = function(t)
		group, query = t.group or group, t.query or ""
		sel = t.sel
	end,
	scroll = function(t)
		if t.piece and sel then selPiece = t.piece AS.RenderDetails() end
		if list then W.ScrollTo(list, t.scroll or 0) end
	end,
}
if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Armour Sets"], icon = "icon-collect", order = 25,
		build = AS.Build, render = AS.Render,
		nav = AS.Nav, onNav = AS.OnNav,
		search = AS.Search,
		searchPlaceholder = { L["Search sets"], L["Search"] },
		history = AS.history,
	})
end

local P = UI.Picker
if P then
	P.navExtras = P.navExtras or {}
	table.insert(P.navExtras, { key = KEY, label = L["Armour Sets"], icon = "icon-collect", after = "Pets & Mounts", before = "Titles", rank = 106.5 })
end

function AS.Show()
	if UI.ShowPicker then UI.ShowPicker() end
	if P and P.ShowSection then P.ShowSection(KEY) end
end
if ns.RegisterCommand then
	ns.RegisterCommand("sets", function() AS.Show() end, L["Armour Sets: where each piece of a transmog set comes from"])
end
