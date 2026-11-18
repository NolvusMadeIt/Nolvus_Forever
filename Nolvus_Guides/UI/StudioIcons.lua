local ADDON, ns = ...
local L, Theme, W, UI = ns.L, ns.Theme, ns.Widgets, ns.UI
local SV = UI and UI.Studio
if not SV then return end
local format, floor, max, min, tostring, tonumber = string.format, math.floor, math.max, math.min, tostring, tonumber
local concat = table.concat

local IP = { cells = {}, rows = {}, cache = {} }
SV.IconPicker = IP

local COLS, VIS_ROWS, CELL = 10, 7, 40
local LIST_ROWS = 14

function IP.Data()
	if ns.StudioData then return ns.StudioData end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
	if load and not IP.psTried then
		IP.psTried = true
		pcall(load, "Nolvus_StudioData")
	end
	return ns.StudioData
end

local function gameList(fnName)
	local fn = _G[fnName]
	if type(fn) ~= "function" then return nil end
	local t = {}
	local ok, n = pcall(fn, t)
	if not ok then return nil end
	if #t == 0 and type(n) == "number" and type(GetMacroIconInfo) == "function" then
		for i = 1, n do t[#t + 1] = GetMacroIconInfo(i) end
	end
	local out, seen = {}, {}
	for _, v in ipairs(t) do
		if v and not seen[v] then
			seen[v] = true
			out[#out + 1] = { icon = v, name = type(v) == "string" and v or nil }
		end
	end
	return #out > 0 and out or nil
end

function IP.Categories()
	if IP.cats then return IP.cats end
	local cats = {}
	local function add(c) if c then cats[#cats + 1] = c end end
	add(gameList("GetMacroIcons") and { key = "game", label = L["Spell and ability icons (game)"], list = function() return gameList("GetMacroIcons") end })
	add(gameList("GetMacroItemIcons") and { key = "gameitems", label = L["Item icons (game)"], list = function() return gameList("GetMacroItemIcons") end })
	local D = IP.Data()
	if D and D.iconGroups then
		for _, g in ipairs(D.iconGroups) do
			local grp = g
			add({ key = "d:" .. grp.key, label = grp.label, list = function()
				local out = {}
				for icon, item, names in ("\n" .. grp.icons):gmatch("\n([^\t\n]+)\t(%d*)\t([^\n]*)") do
					out[#out + 1] = { icon = tonumber(icon) or icon, item = tonumber(item), name = names }
				end
				return out
			end })
		end
	end
	if D and D.npcs then
		add({ key = "npcs", label = L["NPCs"], npc = true, list = function()
			local out = {}
			for id, name, kind in ("\n" .. D.npcs):gmatch("\n(%d+)\t([^\t\n]*)\t([^\n]*)") do
				out[#out + 1] = { npc = tonumber(id), name = name, kind = kind ~= "" and kind or nil }
			end
			return out
		end })
	end
	IP.cats = cats
	return cats
end

local function listOf(cat)
	local l = IP.cache[cat.key]
	if not l then
		l = cat.list() or {}
		IP.cache[cat.key] = l
	end
	return l
end

local function matches(e, words)
	local hay = e.psHay
	if not hay then
		hay = ((e.name or "") .. " " .. tostring(e.icon or "") .. " " .. tostring(e.item or "") .. " " .. tostring(e.npc or "")):lower()
		e.psHay = hay
	end
	for _, w in ipairs(words) do
		if not hay:find(w, 1, true) then return false end
	end
	return true
end

function IP.Filter()
	local cat = IP.cat
	if not cat then return {} end
	local q = (IP.Search and IP.Search:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local all = listOf(cat)
	if q == "" then return all end
	local words = {}
	for w in q:gmatch("%S+") do words[#words + 1] = w end
	local out, exact = {}, {}
	local num = tonumber(q)
	for _, e in ipairs(all) do
		if num and (e.icon == num or e.item == num or e.npc == num) then
			exact[#exact + 1] = e
		elseif matches(e, words) then
			out[#out + 1] = e
		end
	end
	for i = #exact, 1, -1 do table.insert(out, 1, exact[i]) end
	if not cat.npc and (num or (q:find("_", 1, true) and q:match("^[%w_%-]+$"))) and q:len() >= 3 then
		local typed = num and tostring(num) or q
		local has = false
		for i = 1, min(#out, 50) do if tostring(out[i].icon):lower() == typed then has = true end end
		if not has then table.insert(out, 1, { icon = num or (IP.Search:GetText():gsub("^%s+", ""):gsub("%s+$", "")), typed = true, name = L["As typed"] }) end
	end
	return out
end

function IP.Code(e, tip)
	if not e then return nil end
	if e.npc then return "[npc]" .. (e.name or ("NPC " .. e.npc)) .. "[/npc]" end
	local spec = tostring(e.icon)
	tip = tip and tip:gsub("[%]%[]", ""):gsub("^%s+", ""):gsub("%s+$", "") or ""
	if tip ~= "" then return "[icon=" .. spec .. ":" .. tip .. "]" end
	return "[icon=" .. spec .. "]"
end

local function texOf(e)
	if type(e.icon) == "number" then return e.icon end
	if type(e.icon) == "string" then
		if e.icon:find("\\", 1, true) then return e.icon end
		return "Interface\\Icons\\" .. e.icon
	end
	return nil
end

function IP.Select(e)
	IP.sel = e
	local f = IP.frame
	if not e then
		f.Pick:SetTexture(nil)
		f.PickName:SetText(L["Pick an icon"])
		f.Insert:Disable()
		return
	end
	if e.npc then
		local face = UnitExists and UnitExists("target") and UnitName("target") == e.name and SetPortraitTexture
		if face then SetPortraitTexture(f.Pick, "target") else f.Pick:SetTexture(Theme.VerbIcon("talk")) end
		f.PickName:SetText((e.name or "") .. "  |c" .. Theme.Hex("textMuted") .. "#" .. e.npc .. (e.kind and ("  " .. e.kind) or "") .. "|r")
	else
		f.Pick:SetTexture(texOf(e))
		local id = type(e.icon) == "number" and (L["icon"] .. " " .. e.icon) or tostring(e.icon)
		f.PickName:SetText((e.name and e.name ~= "" and (e.name .. "  ") or "") .. "|c" .. Theme.Hex("textMuted") .. id .. (e.item and ("  " .. L["item"] .. " " .. e.item) or "") .. "|r")
	end
	f.Insert:Enable()
	IP.Paint()
end

local function saved()
	local db = ns.DB and ns.DB()
	if not db then return {} end
	if type(db.studioIcons) ~= "table" then db.studioIcons = {} end
	return db.studioIcons
end
IP.Saved = saved

function IP.InsertSel()
	local code = IP.Code(IP.sel, IP.frame.Tip:GetText())
	if not code then return end
	if IP.onPick then
		if IP.onPick(code) then IP.frame.Status:SetText(L["Put in: "] .. code) end
		return
	end
	if SV.InsertAtCursor(code) then
		IP.frame.Status:SetText(L["Put in: "] .. code)
	end
end

function IP.Paint()
	local f = IP.frame
	if not (f and f:IsShown()) then return end
	local list = IP.list or {}
	local npc = IP.cat and IP.cat.npc
	local total = npc and #list or math.ceil(#list / COLS)
	local vis = npc and LIST_ROWS or VIS_ROWS
	IP.top = max(0, min(IP.top or 0, max(0, total - vis)))
	for i = 1, COLS * VIS_ROWS do
		local c = IP.cells[i]
		local e = not npc and list[IP.top * COLS + i] or nil
		c.psEntry = e
		if e then
			c.Tex:SetTexture(texOf(e))
			c.Sel:SetShown(IP.sel == e)
			c:Show()
		else
			c:Hide()
		end
	end
	for i = 1, LIST_ROWS do
		local r = IP.rows[i]
		local e = npc and list[IP.top + i] or nil
		r.psEntry = e
		if e then
			r.Label:SetText((e.name or "") .. "  |c" .. Theme.Hex("textMuted") .. "#" .. e.npc .. (e.kind and ("  " .. e.kind) or "") .. "|r")
			r.Sel:SetShown(IP.sel == e)
			r:Show()
		else
			r:Hide()
		end
	end
	local shown = npc and min(#list, IP.top + LIST_ROWS) or min(#list, (IP.top + VIS_ROWS) * COLS)
	f.Count:SetText(#list == 0 and L["Nothing matches."] or format(L["%d-%d of %d"], npc and IP.top + 1 or IP.top * COLS + 1, shown, #list))
end

function IP.Refresh()
	IP.list = IP.Filter()
	IP.top = 0
	IP.Paint()
end

function IP.ShowCat(cat)
	IP.cat = cat
	if cat and cat.key then saved().cat = cat.key end
	for _, b in ipairs(IP.catButtons) do
		local on = b.psCat == cat
		b.Hi:SetShown(on)
		W.Color(b.Label, on and "text" or "textDim")
	end
	IP.Refresh()
end

local function build()
	local f = CreateFrame("Frame", "NolvusStudioIcons", UIParent)
	IP.frame = f
	f:SetSize(170 + COLS * CELL + 30, 120 + VIS_ROWS * CELL + 110)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	local at = saved()
	if type(at.x) == "number" and type(at.y) == "number" then
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at.x, at.y)
	else
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end
	Theme.Skin(f, "window")
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local x, y = self:GetLeft(), self:GetTop()
		if x and y then saved().x, saved().y = math.floor(x + 0.5), math.floor(y + 0.5) end
	end)
	if ns.CloseOnEscape then ns.CloseOnEscape("NolvusStudioIcons") end
	f.Title = W.Text(f, "label", "text")
	f.Title:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
	f.Title:SetText(L["Icons"])
	f.Close = W.IconButton(f, "close", 22, L["Close"], function() f:Hide() end, 10)
	f.Close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -8)
	local box = CreateFrame("Frame", nil, f)
	box:SetPoint("TOPLEFT", f, "TOPLEFT", 170, -40)
	box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -40)
	box:SetHeight(26)
	Theme.Skin(box, "editbox")
	local s = CreateFrame("EditBox", nil, box)
	s:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -4)
	s:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -8, 4)
	s:SetAutoFocus(false)
	Theme.Font(s, "body")
	W.Color(s, "text")
	s:SetScript("OnTextChanged", function()
		local tok = (IP.psTok or 0) + 1
		IP.psTok = tok
		ns.After(0.2, function() if IP.psTok == tok then IP.Refresh() end end)
		saved().search = s:GetText()
	end)
	s:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	s:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:EnableMouse(true)
	box:SetScript("OnMouseDown", function() s:SetFocus() end)
	IP.Search = s
	f.SearchHint = W.Text(box, "small", "textMuted")
	f.SearchHint:SetPoint("LEFT", box, "LEFT", 10, 0)
	f.SearchHint:SetText(L["Search: name, part of it, file name or id"])
	s:HookScript("OnTextChanged", function(self) f.SearchHint:SetShown(self:GetText() == "") end)
	IP.catButtons = {}
	local y = -40
	for _, cat in ipairs(IP.Categories()) do
		local b = CreateFrame("Button", nil, f)
		b:SetSize(146, 22)
		b:SetPoint("TOPLEFT", f, "TOPLEFT", 12, y)
		b.Hi = b:CreateTexture(nil, "BACKGROUND")
		b.Hi:SetAllPoints(b)
		b.Hi:SetTexture(Theme.Media("white"))
		W.Painter(b.Hi, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
		b.Hi:Hide()
		b.Label = W.Text(b, "small", "textDim")
		b.Label:SetPoint("LEFT", b, "LEFT", 6, 0)
		b.Label:SetPoint("RIGHT", b, "RIGHT", -4, 0)
		b.Label:SetJustifyH("LEFT")
		b.Label:SetWordWrap(false)
		b.Label:SetText(cat.label)
		b.psCat = cat
		b:SetScript("OnClick", function() IP.ShowCat(cat) end)
		IP.catButtons[#IP.catButtons + 1] = b
		y = y - 24
	end
	if #IP.catButtons == 0 then
		local none = W.Text(f, "small", "warning")
		none:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -44)
		none:SetWidth(146)
		none:SetWordWrap(true)
		none:SetText(L["No icon lists: the game gave none and Nolvus_StudioData is not loaded. Type an icon name or id in the search."])
	end
	local grid = CreateFrame("Frame", nil, f)
	grid:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -8)
	grid:SetSize(COLS * CELL, VIS_ROWS * CELL)
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", function(_, d)
		IP.top = (IP.top or 0) - d * ((IP.cat and IP.cat.npc) and 3 or 1)
		IP.Paint()
	end)
	for i = 1, COLS * VIS_ROWS do
		local c = CreateFrame("Button", nil, grid)
		c:SetSize(CELL - 4, CELL - 4)
		c:SetPoint("TOPLEFT", grid, "TOPLEFT", ((i - 1) % COLS) * CELL, -floor((i - 1) / COLS) * CELL)
		c.Tex = c:CreateTexture(nil, "ARTWORK")
		c.Tex:SetAllPoints(c)
		c.Sel = c:CreateTexture(nil, "OVERLAY")
		c.Sel:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 2)
		c.Sel:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 2, -2)
		c.Sel:SetTexture(Theme.Media("white"))
		W.Color(c.Sel, "accent", 0.35)
		c.Sel:Hide()
		c:SetScript("OnClick", function(self) IP.Select(self.psEntry) end)
		c:SetScript("OnDoubleClick", function(self) IP.Select(self.psEntry); IP.InsertSel() end)
		c:SetScript("OnEnter", function(self)
			local e = self.psEntry
			if not e then return end
			local lines = {}
			if e.name and e.name ~= "" then lines[#lines + 1] = e.name end
			lines[#lines + 1] = (type(e.icon) == "number" and (L["icon"] .. " " .. e.icon) or tostring(e.icon)) .. (e.item and ("  " .. L["item"] .. " " .. e.item) or "")
			W.Tooltip(self, "ANCHOR_TOP", IP.Code(e), lines)
		end)
		c:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		IP.cells[i] = c
	end
	for i = 1, LIST_ROWS do
		local r = CreateFrame("Button", nil, grid)
		r:SetHeight(20)
		r:SetPoint("TOPLEFT", grid, "TOPLEFT", 0, -(i - 1) * 20)
		r:SetPoint("RIGHT", grid, "RIGHT", 0, 0)
		r.Sel = r:CreateTexture(nil, "BACKGROUND")
		r.Sel:SetAllPoints(r)
		r.Sel:SetTexture(Theme.Media("white"))
		W.Color(r.Sel, "accent", 0.25)
		r.Sel:Hide()
		r.Label = W.Text(r, "small", "text")
		r.Label:SetPoint("LEFT", r, "LEFT", 6, 0)
		r:SetScript("OnClick", function(self) IP.Select(self.psEntry) end)
		r:SetScript("OnDoubleClick", function(self) IP.Select(self.psEntry); IP.InsertSel() end)
		r:Hide()
		IP.rows[i] = r
	end
	f.Count = W.Text(f, "small", "textMuted")
	f.Count:SetPoint("TOPRIGHT", grid, "BOTTOMRIGHT", 0, -4)
	f.Pick = f:CreateTexture(nil, "ARTWORK")
	f.Pick:SetSize(40, 40)
	f.Pick:SetPoint("TOPLEFT", grid, "BOTTOMLEFT", 0, -22)
	f.PickName = W.Text(f, "small", "text")
	f.PickName:SetPoint("TOPLEFT", f.Pick, "TOPRIGHT", 10, 0)
	f.PickName:SetPoint("RIGHT", f, "RIGHT", -16, 0)
	f.PickName:SetJustifyH("LEFT")
	f.PickName:SetWordWrap(false)
	local tb = CreateFrame("Frame", nil, f)
	tb:SetPoint("TOPLEFT", f.PickName, "BOTTOMLEFT", 0, -6)
	tb:SetSize(COLS * CELL - 50 - 110, 24)
	Theme.Skin(tb, "editbox")
	local te = CreateFrame("EditBox", nil, tb)
	te:SetPoint("TOPLEFT", tb, "TOPLEFT", 8, -3)
	te:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", -8, 3)
	te:SetAutoFocus(false)
	Theme.Font(te, "body")
	W.Color(te, "text")
	te:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	te:SetScript("OnEnterPressed", function(self) self:ClearFocus(); IP.InsertSel() end)
	tb:EnableMouse(true)
	tb:SetScript("OnMouseDown", function() te:SetFocus() end)
	f.Tip = te
	f.TipHint = W.Text(tb, "small", "textMuted")
	f.TipHint:SetPoint("LEFT", tb, "LEFT", 10, 0)
	f.TipHint:SetText(L["Tooltip (optional): shown when the goal is hovered"])
	te:SetScript("OnTextChanged", function(self) f.TipHint:SetShown(self:GetText() == "") end)
	f.Insert = W.Button(f, L["Insert"], function() IP.InsertSel() end, { primary = true, height = 24 })
	f.Insert:SetWidth(100)
	f.Insert:SetPoint("LEFT", tb, "RIGHT", 8, 0)
	f.Status = W.Text(f, "small", "textDim")
	f.Status:SetPoint("TOPLEFT", tb, "BOTTOMLEFT", 0, -6)
	f.Status:SetPoint("RIGHT", f, "RIGHT", -16, 0)
	f.Status:SetJustifyH("LEFT")
	f:Hide()
end

function IP.Show(onPick)
	IP.onPick = type(onPick) == "function" and onPick or nil
	local first = not IP.frame
	if first then build() end
	IP.frame:Show()
	IP.frame:Raise()
	local sv = saved()
	if first and type(sv.search) == "string" and sv.search ~= "" then IP.Search:SetText(sv.search) end
	if not IP.cat and sv.cat then
		for _, b in ipairs(IP.catButtons) do if b.psCat and b.psCat.key == sv.cat then IP.cat = b.psCat end end
		if IP.cat then IP.ShowCat(IP.cat) end
	end
	if not IP.cat and IP.catButtons[1] then IP.ShowCat(IP.catButtons[1].psCat) else IP.Refresh() end
	IP.Select(IP.sel)
	IP.Search:SetFocus()
end

if UI.GoalDetail and not UI.psIconTips then
	UI.psIconTips = true
	local base = UI.GoalDetail
	UI.GoalDetail = function(goal)
		local d = base(goal)
		local tips = ns.Studio and ns.Studio.IconTips
		if goal.unavailable or not (tips and next(tips)) then return d end
		local parts
		for _, s in ipairs({ goal.text or "", goal.note or "", goal.subject or "" }) do
			if type(s) == "string" then
				for tex in s:gmatch("|T[^|]*|t") do
					local t = tips[tex]
					if t then
						parts = parts or {}
						parts[#parts + 1] = tex .. " " .. t
					end
				end
			end
		end
		if not parts then return d end
		local extra = concat(parts, "\n")
		return d and (d .. "\n" .. extra) or extra
	end
end
