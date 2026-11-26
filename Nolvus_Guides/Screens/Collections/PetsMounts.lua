-- From Nolvus 2.x (Nolvus_Collections, GPL-3.0). Runs on the 2.x adapter (Legacy\Shim.lua, Screens\Picker.lua,
-- Screens\Data.lua): a page in the main window; sources come from our NGForeverDB data and the game's journals.
local _, NG = ...
local ns = NG.Legacy
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
if not (UI and W) then return end
local L = ns.L
local floor, max, min, format, ipairs, pairs, type, tostring = math.floor, math.max, math.min, string.format, ipairs, pairs, type, tostring

local PM = {}
UI.PetsMounts = PM
local KEY = "PetsMounts"
local CATEGORY = "Pets & Mounts"

local SH = W.SHELL or { pad = 32, side = 20, sidebar = 220 }
local DETAIL_W = 372
local MODEL_H = 210
local MODEL_TOP = 16   -- the model sits a little down from the top edge so wings and heads are not cut
local ROW_H = 28
local MAX_SPECIES = 8000
local MAX_AURAS = 255
local DOT = "  \194\183  "

local function pass(ok, ...)
	if ok then return ... end
	return nil
end
local function call(fn, ...)
	if type(fn) ~= "function" then return nil end
	return pass(pcall(fn, ...))
end
local function secret(v)
	return v ~= nil and issecretvalue ~= nil and issecretvalue(v) and true or false
end
local function str(v) return type(v) == "string" and not secret(v) and v ~= "" and v or nil end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------

local CREATURE = {
	["Black Furbolg Pet"] = 271874,
	["Brown Furbolg Pet"] = 271875,
	["Gray Furbolg Pet"] = 271876,
	["Tan Furbolg Pet"] = 271877,
	["White Furbolg Pet"] = 271878,
	["Purple Ent Pet"] = 271888,
	["Red Ent Pet"] = 271889,
	["Blue Ent Pet"] = 271890,
	["Gray Ent Pet"] = 271891,
	["Orange Ent Pet"] = 271892,
	["Yellow Ent Pet"] = 271893,
	["Blossoming Ancient"] = 71488,
	["Gill'el"] = 230834,
	["Pinky"] = 266912,
	["Black Warden Saber Mount"] = 271804,
	["Brown Warden Saber Mount"] = 271805,
	["Gray Warden Saber Mount"] = 271806,
	["White Warden Saber Mount"] = 271807,
	["Black Devilsaur Mount"] = 271845,
	["Blue Devilsaur Mount"] = 271846,
	["Green Devilsaur Mount"] = 271847,
	["Purple Devilsaur Mount"] = 271848,
	["White Devilsaur Mount"] = 271849,
	["Black Druid Moose Mount"] = 271855,
	["White Druid Moose Mount"] = 271856,
	["Green Druid Moose Mount"] = 271857,
	["Gray Druid Moose Mount"] = 271858,
}

-- These FileDataIDs are in the journal/spell/item tables but not in
-- ManifestInterfaceData, so SetTexture draws a green square.
local BADICON = {
	[874857] = true,
	[5834819] = true,
	[7889090] = true,
	[7959843] = true, [7959844] = true, [7959845] = true, [7959846] = true, [7959847] = true,
	[7929458] = true, [7929459] = true, [7929460] = true, [7929461] = true, [7929462] = true, [7929463] = true,
	[7962715] = true, [7962716] = true, [7962717] = true, [7962718] = true, [7962719] = true,
	[7949967] = true, [7949968] = true, [7949969] = true, [7949972] = true,
	[7967612] = true, [7967613] = true, [7967614] = true, [7967615] = true,
	[8426877] = true,
	[8408196] = true,
	[8517112] = true,
}

-- Replacements from ManifestInterfaceData (Interface\ICONS) in the Forever client.
local ICON = {
	m = {
		[3120] = 236192,
		[3121] = 6105005,
		[3122] = 6105006,
		[3123] = 236192,
		[3124] = 236192,
		[3126] = 2481368,
		[3127] = 1504874,
		[3128] = 1129627,
		[3129] = 1390637,
		[3115] = 132225,
		[3116] = 132242,
		[3117] = 132267,
		[3118] = 132267,
		[3168] = 132227,
		[3169] = 464162,
		[3167] = 4498800,
		[2978] = 132144,
		[2971] = 135736,
		[3112] = 7749905,
		[3113] = 132242,
		[3114] = 7749907,
	},
	p = {
		[1248] = 136036,
		[4630] = 294472,
		[5080] = 656557,
		[5140] = 4901296,
		[5141] = 4901296,
		[5142] = 4901296,
		[5143] = 4901296,
		[5144] = 4901296,
		[5145] = 136036,
		[5146] = 136036,
		[5147] = 136036,
		[5148] = 136036,
		[5149] = 136036,
		[5150] = 136036,
	},
}

local DISPLAY = {
	m = {
		[2971] = 143889,
		[2978] = 144186,
		[3112] = 146776,
		[3113] = 146777,
		[3114] = 146778,
		[3115] = 146780,
		[3116] = 146781,
		[3117] = 146782,
		[3118] = 146783,
		[3120] = 146825,
		[3121] = 146826,
		[3122] = 146827,
		[3123] = 146828,
		[3124] = 146829,
		[3126] = 146832,
		[3127] = 146833,
		[3128] = 146835,
		[3129] = 146836,
		[3167] = 148664,
		[3168] = 148665,
		[3169] = 148666,
	},
	p = {
		[1248] = 48934,
		[4630] = 120330,
		[5080] = 144924,
		[5140] = 146842,
		[5141] = 146843,
		[5142] = 146844,
		[5143] = 146845,
		[5144] = 146846,
		[5145] = 146849,
		[5146] = 146850,
		[5147] = 146851,
		[5148] = 146852,
		[5149] = 146853,
		[5150] = 146854,
	},
}

local FALLBACK_MOUNT = 132261
local FALLBACK_PET = 132599

local function goodIcon(icon)
	if type(icon) == "string" then return icon ~= "" end
	return type(icon) == "number" and icon > 0 and not BADICON[icon]
end

local function iconFor(kind, id, icon)
	local own = kind == "pet" and ICON.p[id] or ICON.m[id]
	if own then return own end
	if type(icon) == "string" and icon ~= "" then return icon end
	if type(icon) == "number" and icon > 0 and not BADICON[icon] then
		local T = C_Texture
		if T and type(T.GetFilenameFromFileDataID) == "function" then
			local name = call(T.GetFilenameFromFileDataID, icon)
			if type(name) == "string" and name ~= "" then return icon end
			return kind == "pet" and FALLBACK_PET or FALLBACK_MOUNT
		end
		return icon
	end
	return kind == "pet" and FALLBACK_PET or FALLBACK_MOUNT
end

local function displayFor(kind, id, display)
	if type(display) == "number" and display > 0 then return display end
	return kind == "pet" and DISPLAY.p[id] or DISPLAY.m[id]
end

local ownedBySpecies
local function readOwned()
	local P = C_PetJournal
	ownedBySpecies = {}
	local ids = P and call(P.GetOwnedPetIDs)
	for _, guid in ipairs(type(ids) == "table" and ids or {}) do
		local info = call(P.GetPetInfoTableByPetID, guid)
		local sid = type(info) == "table" and info.speciesID
		if type(sid) == "number" then ownedBySpecies[sid] = (ownedBySpecies[sid] or 0) + 1 end
	end
end
local function ownedCount(sid)
	local P = C_PetJournal
	if P and type(P.GetNumCollectedInfo) == "function" then return call(P.GetNumCollectedInfo, sid) end
	if not ownedBySpecies then readOwned() end
	return ownedBySpecies[sid] or 0
end

local mounts, pets

function PM.Mounts(fresh)
	if mounts and not fresh then return mounts end
	local J = C_MountJournal
	local out = {}
	local ids = J and call(J.GetMountIDs)
	for _, id in ipairs(type(ids) == "table" and ids or {}) do
		local name, spellID, icon, _, _, _, _, _, _, hide, collected = call(J.GetMountInfoByID, id)
		if str(name) then
			out[#out + 1] = { kind = "mount", id = id, name = name, icon = iconFor("mount", id, icon), spell = spellID, collected = collected == true, other = hide == true, creature = CREATURE[name], display = DISPLAY.m[id] }
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	mounts = out
	return out
end

function PM.Pets(fresh)
	if pets and not fresh then return pets end
	local P = C_PetJournal
	local out = {}
	ownedBySpecies = nil
	if P and P.GetPetInfoBySpeciesID then
		for sid = 1, MAX_SPECIES do
			local name, icon, _, _, _, _, _, _, _, _, obtainable = call(P.GetPetInfoBySpeciesID, sid)
			if str(name) and obtainable then
				local owned = ownedCount(sid)
				out[#out + 1] = { kind = "pet", id = sid, name = name, icon = iconFor("pet", sid, icon), collected = type(owned) == "number" and owned > 0, creature = CREATURE[name], display = DISPLAY.p[sid] }
			end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	pets = out
	return out
end
function PM.Reset() mounts, pets, ownedBySpecies = nil, nil, nil end

function PM.ParseSource(text)
	text = str(text)
	if not text then return {}, {} end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "\n"):gsub("|T.-|t", "")
	local lines, pairs_ = {}, {}
	for line in (text .. "\n"):gmatch("(.-)\r?\n") do
		line = line:gsub("^%s+", ""):gsub("%s+$", "")
		if line ~= "" then
			lines[#lines + 1] = line
			local label, value = line:match("^(.-)%s*:%s*(.+)$")
			if not label then label, value = line:match("^(.-)%s*\239\188\154%s*(.+)$") end
			if label and value then pairs_[#pairs_ + 1] = { label = label, value = value } end
		end
	end
	return lines, pairs_
end

function PM.BossOf(pairs_)
	local AS = UI.ArmourSets
	if not (AS and AS.FindJournal) then return nil end
	for i, p in ipairs(pairs_) do
		local iid = AS.FindJournal(p.value, nil)
		if iid then
			for j, q in ipairs(pairs_) do
				if j ~= i then
					local _, eid = AS.FindJournal(p.value, q.value)
					if eid then return { instance = p.value, encounter = q.value } end
				end
			end
			return { instance = p.value }
		end
	end
	return nil
end

function PM.GuideFor(name)
	local G = ns.Guides
	if not (name and G and G.List) then return nil end
	local n = name:lower()
	local hold
	for _, h in ipairs(call(G.List) or {}) do
		local t = type(h.title) == "string" and h.title:lower()
		if t then
			if t == n then return h.id, h.title end
			if not hold and #n >= 4 and t:find(n, 1, true) then hold = h end
		end
	end
	if hold then return hold.id, hold.title end
	return nil
end

-- The Codex item behind a mount or pet: mounts by the spell the item teaches, pets by the game's
-- own item-to-species answer (or the exact name when the client lacks it). Built once, on demand.
local itemOf
local function codexItem(kind, id, spell, name)
	local C = ns.Codex
	if not (C and C.Each and (C.IsLoaded() or C.Load())) then return nil end
	if not itemOf then
		itemOf = { mount = {}, pet = {}, petName = {} }
		C.Each("mount", function(item)
			local rec = C.Item(item)
			if rec and rec.spell then itemOf.mount[rec.spell] = item end
		end)
		local P = C_PetJournal
		C.Each("pet", function(item, iname)
			local sid = P and call(P.GetPetInfoByItemID, item)
			if type(sid) == "number" then itemOf.pet[sid] = itemOf.pet[sid] or item end
			if type(iname) == "string" then itemOf.petName[iname:lower()] = item end
		end)
	end
	if kind == "mount" then return spell and itemOf.mount[spell] end
	return itemOf.pet[id] or (name and itemOf.petName[name:lower()])
end
PM.CodexItem = codexItem

local function spotText(r)
	local t = { r.label or "" }
	if r.detail and r.detail ~= "" then t[#t + 1] = r.detail end
	if r.x and r.y then t[#t + 1] = format("%.1f, %.1f", r.x, r.y) end
	return table.concat(t, DOT)
end

function PM.Details(e)
	if not e then return nil end
	local d = { kind = e.kind, id = e.id, name = e.name, icon = iconFor(e.kind, e.id, e.icon), collected = e.collected, other = e.other, creature = e.creature or CREATURE[e.name] }
	local source, desc
	if e.kind == "mount" then
		local J = C_MountJournal
		local display, description, src = call(J and J.GetMountInfoExtraByID, e.id)
		d.display, desc, source = displayFor("mount", e.id, display), description, src
		local _, _, _, _, _, _, _, _, _, hide, collected = call(J and J.GetMountInfoByID, e.id)
		if collected ~= nil then d.collected = collected == true end
	else
		local P = C_PetJournal
		local _, _, _, _, src, description, _, _, _, _, _, display = call(P and P.GetPetInfoBySpeciesID, e.id)
		d.display, desc, source = displayFor("pet", e.id, display), description, src
		local owned = ownedCount(e.id)
		if type(owned) == "number" then d.collected = owned > 0 end
	end
	d.description = str(desc)
	d.lines, d.pairs = PM.ParseSource(source)
	-- where to get it from our own data (the Codex), filled in from what your collector saw
	local spell = e.spell
	if e.kind == "mount" and not spell then local _, sp = call(C_MountJournal and C_MountJournal.GetMountInfoByID, e.id) spell = sp end
	local item = codexItem(e.kind, e.id, spell, e.name)
	local Lk = ns.Lookup
	if item and Lk and Lk.Sources then
		local rec = ns.Codex.Item(item)
		d.item, d.itemKind = item, rec and rec.kind or e.kind
		d.where = {}
		local list = Lk.Sources(d.itemKind, item) or {}
		for i, r in ipairs(list) do
			d.where[#d.where + 1] = { text = spotText(r), index = i, guideable = r.guideable, available = r.available, seen = r.seen }
		end
		local best = Lk.BestSource and Lk.BestSource(list)
		for i, r in ipairs(list) do if r == best then d.bestIndex = i end end
	end
	d.boss = PM.BossOf(d.pairs)
	d.guide, d.guideTitle = PM.GuideFor(e.name)
	return d
end

---------------------------------------------------------------------------
-- /nolvus mount
---------------------------------------------------------------------------

local function mountFromSpell(spellID)
	local J = C_MountJournal
	if not (J and J.GetMountFromSpell) or type(spellID) ~= "number" then return nil end
	local id = call(J.GetMountFromSpell, spellID)
	if type(id) == "number" and not secret(id) then return id end
	return nil
end

function PM.UnitMountID(unit)
	if type(unit) ~= "string" then return nil end
	local exists = call(UnitExists, unit)
	if secret(exists) or not exists then return nil end
	if call(UnitIsUnit, unit, "player") == true then
		local J = C_MountJournal
		if J and J.GetMountIDs then
			for _, id in ipairs(call(J.GetMountIDs) or {}) do
				local _, spellID, _, active = call(J.GetMountInfoByID, id)
				if active == true then return id, spellID end
			end
		end
	end
	local A = C_UnitAuras
	if A and A.GetAuraDataByIndex then
		for i = 1, MAX_AURAS do
			local ok, aura = pcall(A.GetAuraDataByIndex, unit, i, "HELPFUL")
			if not ok then break end
			if aura == nil then break end
			if not secret(aura) then
				local sid = aura.spellId
				if not secret(sid) then
					local id = mountFromSpell(sid)
					if id then return id, sid end
				end
			end
		end
	end
	return nil
end

function PM.FindMount()
	for _, u in ipairs({ "target", "mouseover", "player" }) do
		local id, sid = PM.UnitMountID(u)
		if id then return id, sid, u end
	end
	return nil
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local shell, root, list, details
local group = "mount"
local query = ""
local sel, info
local status
local rowPool = {}
local shownList = {}

local function source() return group == "pet" and PM.Pets() or PM.Mounts() end

local function filtered()
	local src = source()
	if query == "" then return src end
	local q = query:lower()
	local out = {}
	for _, e in ipairs(src) do if e.name:lower():find(q, 1, true) then out[#out + 1] = e end end
	return out
end
PM.Shown = filtered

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
	r.Icon:SetSize(18, 18)
	r.Icon:SetPoint("LEFT", r, "LEFT", 10, 0)
	r.Title = W.Text(r, "body", "text")
	r.Title:SetPoint("LEFT", r, "LEFT", 36, 0)
	r.Sub = W.Text(r, "small", "textMuted")
	r.Sub:SetJustifyH("RIGHT")
	r.Sub:SetPoint("RIGHT", r, "RIGHT", -14, 0)
	r:SetScript("OnClick", function(self) if self.psEntry then PM.Select(self.psEntry) end end)
	rowPool[i] = r
	return r
end

local TOP = 4
local function paintVisible()
	if not list then return end
	local off = list:GetVerticalScroll() or 0
	local view = list:GetHeight() or 600
	if view <= 0 then view = 600 end
	local first = max(1, floor((off - TOP) / ROW_H) + 1)
	local count = floor(view / ROW_H) + 3
	local used = 0
	for i = first, min(#shownList, first + count - 1) do
		local e = shownList[i]
		used = used + 1
		local r = row(used)
		r.psEntry = e
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", list.Child, "TOPLEFT", 12, -(TOP + (i - 1) * ROW_H))
		r:SetPoint("RIGHT", list, "RIGHT", -12, 0)
		r.Icon:SetTexture(e.icon or iconFor(e.kind, e.id, e.icon))
		r.Title:SetText(e.name)
		W.Color(r.Title, e.collected and "text" or "textMuted")
		r.Sub:SetText(e.collected and L["Collected"] or (e.other and L["Not for this character"] or ""))
		r.Selected:SetShown(sel ~= nil and sel.kind == e.kind and sel.id == e.id)
		r:Show()
	end
	for i = used + 1, #rowPool do rowPool[i]:Hide() end
end
PM.PaintVisible = paintVisible

function PM.RenderList()
	if not list then return end
	shownList = filtered()
	local h = TOP + #shownList * ROW_H + 40
	root.Status:SetShown(status ~= nil or #shownList == 0)
	root.Status:SetText(status or (query ~= "" and L["Nothing matches."] or L["The game lists none."]))
	W.SetScrollContent(list, h)
	paintVisible()
end

local function setButtons()
	local d = details
	local boss = info and info.boss
	local route = info and not boss and info.bestIndex ~= nil
	d.Primary:SetShown(info ~= nil)
	d.Secondary:SetShown(boss ~= nil)
	d.Guide:SetShown(info ~= nil and info.guide ~= nil)
	if not info then return end
	d.Primary:ClearAllPoints()
	if boss then
		d.Primary:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", SH.side, SH.side)
	else
		d.Primary:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side, SH.side)
	end
	if boss then
		W.SetButtonText(d.Primary, L["Guide me"])
		d.Primary.psTip = L["Point the arrow at the entrance of the dungeon or raid."]
	elseif route then
		W.SetButtonText(d.Primary, L["Guide me"])
		d.Primary.psTip = L["Opens a guide that takes you to the best place to get it."]
	else
		W.SetButtonText(d.Primary, L["Find a guide"])
		d.Primary.psTip = L["Search the guides for this item."]
	end
	if info.guide then
		W.SetButtonText(d.Guide, format(L["Open guide: %s"], info.guideTitle or ""))
	end
end

local function paintModel()
	local m = details and details.Model
	if not m then return end
	local creature = info and type(info.creature) == "number" and info.creature > 0 and info.creature
	local display = info and type(info.display) == "number" and info.display > 0 and info.display
	if creature or display then
		m:Show()
		call(m.ClearModel, m)
		if creature then call(m.SetCreature, m, creature) else call(m.SetDisplayInfo, m, display) end
		call(m.SetPortraitZoom, m, 0)
		-- a fresh pick starts square-on and far enough back to show the whole creature
		if m.psReset then m.psReset() else call(m.SetCamDistanceScale, m, 1.8) end
	else
		m:Hide()
	end
end

function PM.RenderDetails()
	if not details then return end
	local d = details
	if not info then
		d.Title:SetText(L["Pets & Mounts"])
		d.Sub:SetText(L["Every mount and pet in the game: pick one to see it, where it comes from and how to get there."])
		d.Body:SetText("")
		paintModel()
		setButtons()
		return
	end
	d.Title:SetText(info.name)
	local sub = { info.kind == "pet" and L["Pet"] or L["Mount"], info.collected and L["Collected"] or L["Not collected"] }
	if info.other then sub[#sub + 1] = L["Not for this character"] end
	d.Sub:SetText(table.concat(sub, DOT))
	local parts = {}
	if #info.lines > 0 then
		parts[#parts + 1] = table.concat(info.lines, "\n")
	else
		parts[#parts + 1] = L["The game gives no source for this."]
	end
	if info.where and #info.where > 0 then
		local w = { "\n" .. L["Where to get it"] }
		for i, r in ipairs(info.where) do
			if i > 6 then break end
			w[#w + 1] = (r.available and "" or "|cff8a8a8a") .. "\226\128\162 " .. r.text .. (r.available and "" or "|r")
		end
		parts[#parts + 1] = table.concat(w, "\n")
	end
	if info.boss then
		parts[#parts + 1] = format(L["In the Adventure Guide: %s"], info.boss.encounter and (info.boss.encounter .. ", " .. info.boss.instance) or info.boss.instance)
	end
	if info.description then parts[#parts + 1] = "\n" .. info.description end
	d.Body:SetText(table.concat(parts, "\n"))
	W.SetScrollContent(d.Scroll, (d.Body:GetStringHeight() or 200) + 12)
	paintModel()
	setButtons()
end

function PM.Select(e)
	sel = e
	info = PM.Details(e)
	status = nil
	if root and root:IsVisible() then
		PM.RenderList()
		PM.RenderDetails()
	end
end
function PM.Selected() return sel, info end
function PM.Status() return status end

local function bossDrop()
	local b = info and info.boss
	if not b then return nil end
	return { instance = b.instance, encounter = b.encounter }
end

local function primary()
	if not info then return end
	local AS = UI.ArmourSets
	local drop = bossDrop()
	if drop and AS then AS.GuideMe(nil, drop) return end
	local Lk = ns.Lookup
	if info.bestIndex and info.item and Lk and Lk.Guide then
		local gid = Lk.Guide(info.itemKind, info.item, info.bestIndex)
		if gid then
			ns.Set("ui.shown", true)
			if shell then shell:Hide() end
			return
		end
	end
	if UI.ShowLookup then UI.ShowLookup({ query = info.name }) end
end
local function secondary()
	local AS = UI.ArmourSets
	local drop = bossDrop()
	if drop and AS then AS.OpenJournal(nil, drop) end
end
local function openGuide()
	if not (info and info.guide) then return end
	local LK = UI.Lookup
	if LK and LK.OpenGuide then LK.OpenGuide(info.guide) end
end
PM.Primary, PM.Secondary, PM.OpenGuide = primary, secondary, openGuide

local events = CreateFrame("Frame")
local pendingRefresh = false
events:SetScript("OnEvent", function()
	if pendingRefresh then return end
	pendingRefresh = true
	ns.After(0.5, function()
		pendingRefresh = false
		if not (root and root:IsVisible()) then return end
		PM.Reset()
		if sel then PM.Select(sel) else PM.RenderList() end
	end)
end)
local EVENTS = { "NEW_MOUNT_ADDED", "COMPANION_LEARNED", "NEW_PET_ADDED", "PET_JOURNAL_LIST_UPDATE" }
local function listen(on)
	for _, e in ipairs(EVENTS) do
		if on then pcall(events.RegisterEvent, events, e) else pcall(events.UnregisterEvent, events, e) end
	end
end

function PM.Build(parent, hub)
	if root then return root end
	shell = hub
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	root.Status = W.Text(root, "note", "warning")
	root.Status:SetPoint("TOPLEFT", root, "TOPLEFT", SH.pad, -8)
	root.Status:SetWidth(360)
	root.Status:SetWordWrap(true)
	root.Status:Hide()
	list = W.Scroll(root)
	list:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -4)
	list:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -(DETAIL_W + 4), 4)
	list.Child:SetWidth(max(200, (parent:GetWidth() or 700) - DETAIL_W - 8))
	list:HookScript("OnMouseWheel", function() paintVisible() end)
	list:HookScript("OnVerticalScroll", function() paintVisible() end)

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
	local okModel, m = pcall(CreateFrame, "PlayerModel", nil, d)
	if okModel and m then
		m:SetPoint("TOPLEFT", d, "TOPLEFT", 1, -MODEL_TOP)
		m:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, -MODEL_TOP)
		m:SetHeight(MODEL_H)
		d.Model = m
		-- drag to turn, wheel to zoom, and the game's own zoom and rotate buttons
		if W.ModelControls then W.ModelControls(m, { dist = 1.8, minDist = 0.7, maxDist = 4 }) else m:EnableMouse(false) end
	end
	d.Title = W.Text(d, "display", "text")
	d.Title:SetPoint("TOPLEFT", d, "TOPLEFT", SH.side, -(MODEL_TOP + MODEL_H + 8))
	d.Title:SetWidth(DETAIL_W - 2 * SH.side)
	d.Title:SetJustifyH("LEFT")
	d.Title:SetWordWrap(false)
	d.Sub = W.Text(d, "small", "textDim")
	d.Sub:SetPoint("TOPLEFT", d.Title, "BOTTOMLEFT", 0, -4)
	d.Sub:SetWidth(DETAIL_W - 2 * SH.side)
	d.Sub:SetJustifyH("LEFT")
	d.Sub:SetWordWrap(true)
	d.Scroll = W.Scroll(d)
	d.Scroll:SetPoint("TOPLEFT", d, "TOPLEFT", SH.side, -(MODEL_TOP + MODEL_H + 56))
	d.Scroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side + 8, SH.side + 24 + 8 + 24 + 8)
	d.Scroll.Child:SetWidth(DETAIL_W - 2 * SH.side)
	d.Body = W.Text(d.Scroll.Child, "note", "text")
	d.Body:SetPoint("TOPLEFT", d.Scroll.Child, "TOPLEFT", 0, 0)
	d.Body:SetWidth(DETAIL_W - 2 * SH.side - 10)
	d.Body:SetJustifyH("LEFT")
	d.Body:SetJustifyV("TOP")
	d.Body:SetWordWrap(true)
	d.Guide = W.Button(d, L["Open guide"], openGuide, { compact = true, height = 24, icon = "guides" })
	d.Guide:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", SH.side, SH.side + 24 + 8)
	d.Guide:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -SH.side, SH.side + 24 + 8)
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

function PM.Render()
	if shell and W.ShellTitle then
		W.ShellTitle(shell, L["Pets & Mounts"], L["Every mount and pet in the game: pick one to see it, where it comes from and how to get there."])
	end
	PM.RenderList()
	PM.RenderDetails()
end

local function guideCount()
	local G = ns.Guides
	local n = 0
	for _, h in ipairs((G and G.List and call(G.List)) or {}) do if h.category == CATEGORY then n = n + 1 end end
	return n
end

function PM.Nav()
	local function have(t) local c = 0 for _, e in ipairs(t) do if e.collected then c = c + 1 end end return c end
	local m, p = PM.Mounts(), PM.Pets()
	return {
		{ key = "back", label = L["All Guides"], icon = "compact" },
		{ key = "mount", label = L["Mounts"], icon = "icon-mount", count = format("%d/%d", have(m), #m) },
		{ key = "pet", label = L["Pets"], icon = "icon-collect", count = format("%d/%d", have(p), #p) },
		{ key = "guides", label = L["Guides"], icon = "guides", count = guideCount() },
	}, group
end

function PM.OnNav(k)
	local P = UI.Picker
	if k == "back" then
		if P and P.ShowSection then P.ShowSection(nil) end
	elseif k == "guides" then
		if P and P.ShowSection then P.ShowSection(nil) end
		if P and P.SetCategory then P.SetCategory(CATEGORY) end
	elseif k == "mount" or k == "pet" then
		group = k
		if list then W.ScrollTo(list, 0) end
		if P and P.Render then P.Render() end
	end
end
function PM.Group() return group end

function PM.Search(text)
	query = type(text) == "string" and text or ""
	if list then W.ScrollTo(list, 0) PM.RenderList() end
end

PM.history = {
	key = function() return group end,
	save = function() return { group = group, query = query, sel = sel, scroll = list and list:GetVerticalScroll() or 0 } end,
	restore = function(t)
		group, query = t.group or group, t.query or ""
		sel, info, status = t.sel, t.sel and PM.Details(t.sel) or nil, nil
	end,
	scroll = function(t) if list then W.ScrollTo(list, t.scroll or 0) PM.RenderList() end end,
}
if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Pets & Mounts"], icon = "icon-mount", order = 24,
		build = PM.Build, render = PM.Render,
		nav = PM.Nav, onNav = PM.OnNav,
		search = PM.Search,
		searchPlaceholder = { L["Search mounts and pets"], L["Search"] },
		history = PM.history,
	})
end

local P = UI.Picker
if P then
	P.navExtras = P.navExtras or {}
	table.insert(P.navExtras, { key = KEY, label = L["Pets & Mounts"], icon = "icon-mount", rank = 106, replaces = CATEGORY })
end

function PM.Show(opts)
	opts = type(opts) == "table" and opts or {}
	if opts.kind then group = opts.kind end
	query = ""
	if UI.ShowPicker then UI.ShowPicker() end
	if P and P.ShowSection then P.ShowSection(KEY) end
	local found
	if opts.id then
		for _, e in ipairs(source()) do if e.id == opts.id then found = e break end end
	end
	if found then PM.Select(found) end
	status = opts.status
	if found and list then
		shownList = filtered()
		for i, e in ipairs(shownList) do
			if e == found then W.ScrollTo(list, max(0, TOP + (i - 3) * ROW_H)) break end
		end
	end
	if root and root:IsVisible() then PM.RenderList() PM.RenderDetails() end
end

function PM.ShowMount()
	local id, _, unit = PM.FindMount()
	if id then
		PM.Show({ kind = "mount", id = id })
		return true
	end
	PM.Show({ kind = "mount", status = L["No mount found on your target, your mouseover or you. Mounts of NPCs, and buffs the game hides (in combat, instances), cannot be read."] })
	return false
end

local Lk = ns.Lookup
if Lk then
	Lk.ShowMount = function() return PM.ShowMount() end
	Lk.UnitMount = function(unit)
		local id, sid = PM.UnitMountID(unit)
		if not id then return nil end
		local name, _, icon = call(C_MountJournal.GetMountInfoByID, id)
		return { spell = sid, name = name, icon = iconFor("mount", id, icon), mountID = id }
	end
end
if ns.RegisterCommand then
	ns.RegisterCommand("mount", function() PM.ShowMount() end, L["Look up your target's mount"])
	ns.RegisterCommand("pets", function() PM.Show({ kind = "pet" }) end, L["Pets & Mounts: every pet, where it comes from"])
	ns.RegisterCommand("mounts", function() PM.Show({ kind = "mount" }) end, L["Pets & Mounts: every mount, where it comes from"])
end
