local ADDON, ns = ...
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local format, floor, max, min, ipairs, pairs, type, tostring, tonumber = string.format, math.floor, math.max, math.min, ipairs, pairs, type, tostring, tonumber
local tinsert, tremove, concat = table.insert, table.remove, table.concat

local SV = {}
SV.sel = { a = 0 }
UI.Studio = SV
local A = {}

local function S() return ns.Studio end

local WIN_W, WIN_H, MIN_W, MIN_H = 1200, 680, 780, 460
local TITLE_H, MENU_H, TOOL_H, STATUS_H, TABS_H = 30, 22, 26, 22, 26
local EXPL_W, SIDE_W = 200, 290
local ROW_H, MENU_ROW, MENU_MIN_W = 20, 22, 190
local DOT = "  \194\183  "
local BULLET = "\194\183"

local win
local active
local cursorPos = 0
local status = { text = nil, color = "textDim" }
local problems = {}
local showExplorer, showSide, sideTab = true, true, "sections"
local selNode
local clip
local untitledN = 0
local lastSaved

---------------------------------------------------------------------------
-- Little helpers
---------------------------------------------------------------------------

local function now() return GetTime and GetTime() or 0 end

local pendingTok = {}
local function later(key, secs, fn)
	local tok = (pendingTok[key] or 0) + 1
	pendingTok[key] = tok
	ns.After(secs, function()
		if pendingTok[key] == tok then fn() end
	end)
end

local function hex(name) return Theme.Hex and Theme.Hex(name) or "ffffffff" end
local function col(name, s) return "|c" .. hex(name) .. tostring(s) .. "|r" end
local function esc(s) return ns.EscapeText and ns.EscapeText(s) or s end
local function bb(s)
	if type(s) ~= "string" then return s end
	return S().BB(esc(s))
end

local function splitLines(text)
	local out = {}
	for line in ((text or "") .. "\n"):gmatch("([^\n]*)\n") do out[#out + 1] = line end
	return out
end

local function lineSpan(text, pos)
	pos = max(0, min(pos or 0, #text))
	local s = 1
	while true do
		local j = text:find("\n", s, true)
		if not j or j > pos then break end
		s = j + 1
	end
	local e = text:find("\n", s, true)
	return s - 1, (e and e - 1 or #text)
end

local function lineNumber(text, pos)
	local _, n = text:sub(1, max(0, pos or 0)):gsub("\n", "")
	return n + 1
end

local function lineOffset(text, n)
	local off, i = 0, 1
	while i < n do
		local j = text:find("\n", off + 1, true)
		if not j then return #text end
		off = j
		i = i + 1
	end
	return off
end

local function isStepLine(line)
	local w = line:match("^%s*(%S+)")
	return w and w:lower() == "step"
end

local function quoteSafe(s) return ((s or ""):gsub('"', "'")) end

---------------------------------------------------------------------------
-- The project (per character) and the open copies (per session)
---------------------------------------------------------------------------

local function charKey()
	local n = (UnitName and UnitName("player")) or "?"
	local r = (GetRealmName and GetRealmName()) or ""
	return n .. "-" .. r
end

local buffers = {}
local pruned = false

local function newProject()
	local p = { tree = {}, open = {}, v = 1 }
	local me = charKey()
	for _, d in ipairs(S().Drafts()) do
		local info = S().DraftInfo(d.key)
		if info and info.owner == nil then
			info.owner = me
			p.tree[#p.tree + 1] = { k = "file", key = d.key }
		end
	end
	return p
end

local function proj()
	local cs = ns.CharState()
	local p = cs.studio
	if type(p) ~= "table" then
		p = newProject()
		cs.studio = p
	end
	if type(p.tree) ~= "table" then p.tree = {} end
	if type(p.open) ~= "table" then p.open = {} end
	return p
end

local function exists(key)
	if not key then return false end
	if buffers[key] then return true end
	if key == S().EXAMPLE_KEY then return true end
	return S().Draft(key) ~= nil
end

local function sess()
	local p = proj()
	if type(p.session) ~= "table" then p.session = {} end
	if type(p.untitled) ~= "table" then p.untitled = {} end
	return p
end

local function walk(list, fn, depth, parent)
	for i = 1, #list do
		local n = list[i]
		if fn(n, list, i, depth or 0, parent) == false then return false end
		if n.k == "folder" and type(n.kids) == "table" then
			if walk(n.kids, fn, (depth or 0) + 1, n) == false then return false end
		end
	end
end

local function pruneList(list)
	for i = #list, 1, -1 do
		local n = list[i]
		if type(n) ~= "table" then
			tremove(list, i)
		elseif n.k == "folder" then
			if type(n.kids) ~= "table" then n.kids = {} end
			n.name = tostring(n.name or L["Folder"])
			pruneList(n.kids)
		elseif not exists(n.key) then
			tremove(list, i)
		end
	end
end

local function project()
	local p = proj()
	if not pruned then
		pruned = true
		for key, u in pairs(sess().untitled) do
			if type(key) == "string" and type(u) == "table" and type(u.text) == "string" and not buffers[key] then
				buffers[key] = { text = u.text, saved = nil, undo = {}, redo = {}, cursor = tonumber(u.cursor) or 0,
					scroll = tonumber(u.scroll), untitled = u.name or key, view = type(u.view) == "table" and u.view or nil }
				local n = tonumber(key:match("^u(%d+)$"))
				if n and n > untitledN then untitledN = n end
			end
		end
		pruneList(p.tree)
		for i = #p.open, 1, -1 do if not exists(p.open[i]) then tremove(p.open, i) end end
		if p.active and not exists(p.active) then p.active = nil end
	end
	return p
end

local function locate(target)
	local fl, fi, fp
	walk(project().tree, function(n, list, i, _, parent)
		if n == target then
			fl, fi, fp = list, i, parent
			return false
		end
	end)
	return fl, fi, fp
end

local function fileNode(key)
	local found
	walk(project().tree, function(n)
		if n.k == "file" and n.key == key then
			found = n
			return false
		end
	end)
	return found
end

local function within(folder, node)
	if folder == node then return true end
	if folder.k ~= "folder" then return false end
	local hit = false
	walk(folder.kids, function(n)
		if n == node then
			hit = true
			return false
		end
	end)
	return hit
end

local function targetList()
	if selNode then
		if selNode.k == "folder" then
			selNode.open = true
			return selNode.kids
		end
		local list = locate(selNode)
		if list then return list end
	end
	return project().tree
end

local function buffer(key)
	local b = buffers[key]
	if b then return b end
	local example = key == S().EXAMPLE_KEY
	local text = example and S().EXAMPLE or S().Draft(key)
	if not text then return nil end
	b = { text = text, saved = text, undo = {}, redo = {}, cursor = 0, readonly = example or nil }
	buffers[key] = b
	local st = sess().session[key]
	if type(st) == "table" then
		if not example and type(st.text) == "string" and st.text ~= text then b.text = st.text end
		b.cursor = min(tonumber(st.cursor) or 0, #b.text)
		b.scroll = tonumber(st.scroll)
		if type(st.view) == "table" then b.view = st.view end
	end
	return b
end

local function isDirty(key)
	local b = key and buffers[key]
	return b ~= nil and b.text ~= b.saved
end

local function textOf(key)
	local b = buffers[key]
	if b then return b.text end
	return S().Draft(key)
end

local function rawTitle(key)
	local t = textOf(key)
	return t and S().TitleOf(t) or nil
end

local function displayTitle(key)
	if buffers[key] and buffers[key].readonly then return L["Example Quest"] .. " |c" .. hex("textMuted") .. L["(read-only)"] .. "|r" end
	local t = rawTitle(key)
	if not t or t == "" then
		local b = buffers[key]
		return b and b.untitled or L["Untitled guide"]
	end
	return bb(t)
end

local function dirtyCount()
	local n = 0
	for k in pairs(buffers) do if isDirty(k) then n = n + 1 end end
	return n
end

local function guideIds()
	local ids = {}
	for _, d in ipairs(S().Drafts()) do
		local id = S().IdOf(S().Draft(d.key) or "")
		if id then ids[id] = true end
	end
	for k, b in pairs(buffers) do
		local id = S().IdOf(b.text)
		if id then ids[id] = true end
	end
	return ids
end

local function uniqueId(id)
	local ids = guideIds()
	local G = ns.Guides
	local function taken(x) return ids[x] or (G and G.Get(x) ~= nil) end
	if not taken(id) then return id end
	local n = 2
	while taken(id .. "-" .. n) do n = n + 1 end
	return id .. "-" .. n
end

local function setHeader(text, kw, value)
	local lines = splitLines(text)
	local firstStep
	for i, l in ipairs(lines) do if isStepLine(l) then firstStep = i break end end
	local limit = (firstStep or #lines + 1) - 1
	local found, lastHeader = nil, 0
	for i = 1, limit do
		local w = lines[i]:match("^%s*(%S+)")
		if w then
			if w:lower() == kw and not found then found = i end
			if w:sub(1, 1) ~= "#" then lastHeader = i end
		end
	end
	if value == nil or value == "" then
		if found then tremove(lines, found) end
	elseif found then
		lines[found] = kw .. " " .. value
	else
		tinsert(lines, lastHeader + 1, kw .. " " .. value)
	end
	return concat(lines, "\n")
end

local function setHeaderList(text, kw, values)
	local lines = splitLines(text)
	local firstStep
	for i, l in ipairs(lines) do if isStepLine(l) then firstStep = i break end end
	local limit = (firstStep or #lines + 1) - 1
	local at
	for i = limit, 1, -1 do
		local w = lines[i]:match("^%s*(%S+)")
		if w and w:lower() == kw then
			tremove(lines, i)
			at = i
		end
	end
	if not at then
		at = 1
		for i = 1, (firstStep or #lines + 1) - 1 do
			local w = lines[i] and lines[i]:match("^%s*(%S+)")
			if w and w:sub(1, 1) ~= "#" then at = i + 1 end
		end
	end
	for j = #values, 1, -1 do tinsert(lines, at, kw .. " " .. values[j]) end
	return concat(lines, "\n")
end

local function headerValue(text, kw)
	for _, l in ipairs(splitLines(text)) do
		if isStepLine(l) then break end
		local w, rest = l:match("^%s*(%S+)%s*(.-)%s*$")
		if w and w:lower() == kw then return rest end
	end
	return nil
end

local function headerValues(text, kw)
	local out = {}
	for _, l in ipairs(splitLines(text)) do
		if isStepLine(l) then break end
		local w, rest = l:match("^%s*(%S+)%s*(.-)%s*$")
		if w and w:lower() == kw then out[#out + 1] = rest end
	end
	return out
end

---------------------------------------------------------------------------
-- Forward declarations (the window's parts refresh one another)
---------------------------------------------------------------------------

local refreshAll, refreshTabs, refreshExplorer, refreshStatus, refreshTitle, refreshSide, refreshProblems
local setStatus, openKey, editor, scheduleSide, showSideTab, setActiveText

local Menu = { frames = {}, bar = nil }

local function menuItems(items)
	if type(items) == "function" then
		local ok, list = pcall(items)
		items = ok and list or {}
	end
	return items or {}
end

local function menuFrame(level)
	local f = Menu.frames[level]
	if f then return f end
	f = CreateFrame("Frame", nil, UIParent)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(20 + level * 10)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	W.Painter(f, function(fr)
		local g = rawget(fr, "Ground") or W.Fill(fr, "panel", "BACKGROUND")
		fr.Ground = g
		local r, gg, b = Theme.Color("panel")
		g:SetVertexColor(r, gg, b, 0.98)
		Theme.Border(fr, Theme.Wash("border"))
	end)
	f.rows, f.seps, f.level = {}, {}, level
	Menu.frames[level] = f
	return f
end

local function menuRow(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, f)
	r:SetHeight(MENU_ROW)
	r.Hi = r:CreateTexture(nil, "BACKGROUND")
	r.Hi:SetAllPoints(r)
	r.Hi:SetTexture(Theme.Media("white"))
	r.Hi:Hide()
	r.Check = W.Tex(r, "ARTWORK", "check", "accent")
	r.Check:SetSize(10, 10)
	r.Check:SetPoint("LEFT", r, "LEFT", 8, 0)
	r.Label = W.Text(r, "label", "text")
	r.Label:SetPoint("LEFT", r, "LEFT", 24, 0)
	r.Key = W.Text(r, "small", "textMuted")
	r.Key:SetPoint("RIGHT", r, "RIGHT", -22, 0)
	r.Arrow = W.Tex(r, "ARTWORK", "chevron-right", "textDim")
	r.Arrow:SetSize(10, 10)
	r.Arrow:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnEnter", function(self)
		local it = self.psItem
		self.Hi:SetVertexColor(Theme.Wash("selected"))
		self.Hi:Show()
		if it and it.sub and not it.disabled then
			Menu.Open(f.level + 1, self, it.sub)
		else
			Menu.CloseFrom(f.level + 1)
		end
		if it and it.tip then W.Tooltip(self, "ANCHOR_RIGHT", it.text, { it.tip }) end
	end)
	r:SetScript("OnLeave", function(self)
		self.Hi:Hide()
		W.HideTooltip(self)
	end)
	r:SetScript("OnClick", function(self)
		local it = self.psItem
		if not it or it.disabled then return end
		if it.sub then
			Menu.Open(f.level + 1, self, it.sub)
			return
		end
		Menu.Close()
		if it.onClick then
			local ok, err = pcall(it.onClick)
			if not ok then
				ns.Debug("studio menu: " .. tostring(err))
				setStatus(L["That did not work: "] .. tostring(err), "warning")
			end
		end
	end)
	f.rows[i] = r
	return r
end

function Menu.CloseFrom(level)
	for l = level, #Menu.frames do Menu.frames[l]:Hide() end
end

function Menu.Close()
	Menu.CloseFrom(1)
	if Menu.bar then
		Menu.bar = nil
		if win and win.MenuLabels then
			for _, b in ipairs(win.MenuLabels) do b.Hi:Hide() end
		end
	end
end

function Menu.Shown() return Menu.frames[1] ~= nil and Menu.frames[1]:IsShown() end

function Menu.Open(level, anchor, items, opts)
	items = menuItems(items)
	local f = menuFrame(level)
	Menu.CloseFrom(level)
	for _, r in ipairs(f.rows) do r:Hide() end
	for _, s in ipairs(f.seps) do s:Hide() end
	local y, nrow, nsep, width = -4, 0, 0, MENU_MIN_W
	if #items == 0 then items = { { text = L["(nothing here)"], disabled = true } } end
	for _, it in ipairs(items) do
		if it.separator then
			nsep = nsep + 1
			local s = f.seps[nsep] or W.Divider(f)
			f.seps[nsep] = s
			s:ClearAllPoints()
			s:SetPoint("TOPLEFT", f, "TOPLEFT", 8, y - 4)
			s:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, y - 4)
			s:Show()
			y = y - 9
		else
			nrow = nrow + 1
			local r = menuRow(f, nrow)
			r.psItem = it
			r.Label:SetText(it.text or "")
			W.Color(r.Label, it.disabled and "textMuted" or "text")
			r.Key:SetText(it.key or "")
			r.Arrow:SetShown(it.sub ~= nil)
			r.Check:SetShown(it.checked and true or false)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", f, "TOPLEFT", 1, y)
			r:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, y)
			r:Show()
			width = max(width, r.Label:GetStringWidth() + 24 + (it.key and (r.Key:GetStringWidth() + 28) or 0) + 30)
			y = y - MENU_ROW
		end
	end
	f:SetSize(floor(width + 0.5), -y + 4)
	f:ClearAllPoints()
	if level == 1 then
		f:SetPoint((opts and opts.point) or "TOPLEFT", anchor, (opts and opts.rel) or "BOTTOMLEFT", (opts and opts.x) or 0, (opts and opts.y) or -2)
	else
		f:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 2, 4)
		local right = anchor:GetRight()
		if right and right + f:GetWidth() + 4 > (UIParent:GetRight() or 99999) then
			f:ClearAllPoints()
			f:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -2, 4)
		end
	end
	f:Show()
	return f
end

local function overMenu()
	for _, f in ipairs(Menu.frames) do if f:IsShown() and f:IsMouseOver() then return true end end
	if win and win.MenuLabels then
		for _, b in ipairs(win.MenuLabels) do if b:IsMouseOver() then return true end end
	end
	return false
end

do
	local ev = CreateFrame("Frame")
	local ok = pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_DOWN")
	pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_UP")
	if ok then
		ev:SetScript("OnEvent", function(_, event, button)
			if event == "GLOBAL_MOUSE_DOWN" then
				if Menu.Shown() and not overMenu() then Menu.Close() end
			elseif button == "RightButton" and win and win:IsShown() and editor and editor:IsVisible()
				and editor:IsMouseOver() and not overMenu() then
				SV.ContextMenu()
			end
		end)
	end
end

local D
local DLG_W, DLG_PAD = 440, 18

local function dialogValues()
	local out = {}
	for _, fd in ipairs(D.fields) do
		if fd:IsShown() and fd.psSpec then
			local v
			if fd.psSpec.choices then v = fd.psValue else v = fd.Edit:GetText() end
			out[fd.psSpec.key] = v
		end
	end
	return out
end

local function dialogAccept()
	local spec = D.psSpec
	local values = dialogValues()
	if spec and spec.onOK then
		local ok, keep = pcall(spec.onOK, values)
		if not ok then
			setStatus(tostring(keep), "warning")
		elseif keep == true then
			return
		end
	end
	D:Hide()
end

local function choiceText(fd)
	for _, c in ipairs(fd.psSpec.choices) do if c.value == fd.psValue then return c.text end end
	return tostring(fd.psValue or "")
end

local function dialogField(i)
	local fd = D.fields[i]
	if fd then return fd end
	fd = CreateFrame("Frame", nil, D)
	fd.Label = W.Text(fd, "small", "textDim")
	fd.Label:SetPoint("TOPLEFT", fd, "TOPLEFT", 0, 0)
	fd.Box = CreateFrame("Frame", nil, fd)
	fd.Box:SetPoint("TOPLEFT", fd, "TOPLEFT", 0, -16)
	fd.Box:SetPoint("TOPRIGHT", fd, "TOPRIGHT", 0, -16)
	Theme.Skin(fd.Box, "editbox")
	fd.Scroll = CreateFrame("ScrollFrame", nil, fd.Box)
	fd.Scroll:SetPoint("TOPLEFT", fd.Box, "TOPLEFT", 6, -4)
	fd.Scroll:SetPoint("BOTTOMRIGHT", fd.Box, "BOTTOMRIGHT", -6, 4)
	local e = CreateFrame("EditBox", nil, fd.Scroll)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	Theme.Font(e, "body")
	W.Color(e, "text")
	fd.Scroll:SetScrollChild(e)
	fd.Scroll:SetScript("OnSizeChanged", function(self, w) e:SetWidth(max(40, w)) end)
	fd.Scroll:EnableMouseWheel(true)
	fd.Scroll:SetScript("OnMouseWheel", function(self, d)
		local range = max(0, e:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(max(0, min(range, self:GetVerticalScroll() - d * 20)))
	end)
	e:SetScript("OnCursorChanged", function(self, _, y, _, h)
		local sf = fd.Scroll
		local top, view = sf:GetVerticalScroll(), sf:GetHeight()
		y = -y
		if y < top then sf:SetVerticalScroll(y) elseif y + h > top + view then sf:SetVerticalScroll(y + h - view) end
	end)
	e:SetScript("OnEditFocusGained", function() Theme.SetFocused(fd.Box, true) end)
	e:SetScript("OnEditFocusLost", function() Theme.SetFocused(fd.Box, false) end)
	e:SetScript("OnEscapePressed", function() D:Hide() end)
	e:SetScript("OnEnterPressed", function(self)
		if fd.psSpec and fd.psSpec.multiline then self:Insert("\n") else dialogAccept() end
	end)
	e:SetScript("OnTabPressed", function()
		for j = i + 1, #D.fields do
			local nx = D.fields[j]
			if nx:IsShown() and nx.psSpec and not nx.psSpec.choices then nx.Edit:SetFocus() return end
		end
	end)
	e:SetScript("OnTextChanged", function(self)
		if fd.psSpec and fd.psSpec.bb then
			local t = self:GetText()
			fd.Preview:SetText(t ~= "" and (L["Shows as: "] .. bb(t)) or "")
		end
	end)
	fd.Box:EnableMouse(true)
	fd.Box:SetScript("OnMouseDown", function() e:SetFocus() end)
	fd.Edit = e
	fd.Choice = W.Button(fd, "", function(self)
		local items = {}
		for _, c in ipairs(fd.psSpec.choices) do
			items[#items + 1] = { text = c.text, checked = c.value == fd.psValue, onClick = function()
				fd.psValue = c.value
				W.SetButtonText(fd.Choice, choiceText(fd))
			end }
		end
		W.ShowMenu(self, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 180 })
	end, { height = 24 })
	fd.Choice:SetPoint("TOPLEFT", fd, "TOPLEFT", 0, -16)
	fd.Hint = W.Text(fd, "small", "textMuted")
	fd.Hint:SetWordWrap(true)
	fd.Hint:SetJustifyV("TOP")
	fd.Preview = W.Text(fd, "body", "text")
	fd.Preview:SetWordWrap(false)
	D.fields[i] = fd
	return fd
end

local function buildDialog()
	D = CreateFrame("Frame", "NolvusStudioDialog", UIParent)
	D:SetFrameStrata("DIALOG")
	D:SetToplevel(true)
	D:SetClampedToScreen(true)
	D:EnableMouse(true)
	D:SetMovable(true)
	D:SetWidth(DLG_W)
	D:Hide()
	Theme.Skin(D, "window")
	local head = CreateFrame("Frame", nil, D)
	head:SetPoint("TOPLEFT", D, "TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", D, "TOPRIGHT", -1, -1)
	head:SetHeight(40)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() D:StartMoving() end)
	head:SetScript("OnDragStop", function() D:StopMovingOrSizing() end)
	W.Fill(head, "sidebar")
	D.Title = W.Text(head, "title", "text")
	D.Title:SetPoint("LEFT", head, "LEFT", DLG_PAD, 0)
	D.Title:SetPoint("RIGHT", head, "RIGHT", -40, 0)
	D.Close = W.IconButton(head, "close", 22, L["Close"], function() D:Hide() end, 10)
	D.Close:SetPoint("RIGHT", head, "RIGHT", -10, 0)
	W.Rim(D, { width = DLG_W * 0.7, height = 60 })
	D.Text = W.Text(D, "note", "textDim")
	D.Text:SetWordWrap(true)
	D.Text:SetJustifyV("TOP")
	D.Text:SetWidth(DLG_W - 2 * DLG_PAD)
	D.Text:SetPoint("TOPLEFT", D, "TOPLEFT", DLG_PAD, -52)
	D.fields = {}
	D.OK = W.Button(D, L["OK"], dialogAccept, { primary = true, height = 26 })
	D.OK:SetPoint("BOTTOMRIGHT", D, "BOTTOMRIGHT", -DLG_PAD, 14)
	D.Cancel = W.Button(D, L["Cancel"], function() D:Hide() end, { height = 26 })
	D.Cancel:SetPoint("RIGHT", D.OK, "LEFT", -8, 0)
	D.Other = W.Button(D, "", function()
		local spec = D.psSpec
		D:Hide()
		if spec and spec.other and spec.other.fn then spec.other.fn() end
	end, { ghost = true, height = 26 })
	D.Other:SetPoint("BOTTOMLEFT", D, "BOTTOMLEFT", DLG_PAD, 14)
	D:SetScript("OnHide", function(self)
		local spec = self.psSpec
		self.psSpec = nil
		if spec and spec.onHide then spec.onHide() end
	end)
end

local function ask(spec)
	if not D then buildDialog() end
	Menu.Close()
	D.psSpec = nil
	D:Hide()
	D.psSpec = spec
	D.Title:SetText(spec.title or "")
	local y = 52
	if spec.text and spec.text ~= "" then
		D.Text:SetText(spec.text)
		D.Text:Show()
		y = y + math.ceil(D.Text:GetStringHeight()) + 12
	else
		D.Text:Hide()
	end
	local first
	for i, f in ipairs(spec.fields or {}) do
		local fd = dialogField(i)
		fd.psSpec = f
		fd:ClearAllPoints()
		fd:SetPoint("TOPLEFT", D, "TOPLEFT", DLG_PAD, -y)
		fd:SetPoint("TOPRIGHT", D, "TOPRIGHT", -DLG_PAD, -y)
		fd.Label:SetText(f.label or "")
		local h = 16
		if f.choices then
			fd.Box:Hide()
			fd.Choice:Show()
			fd.psValue = f.value
			if fd.psValue == nil and f.choices[1] then fd.psValue = f.choices[1].value end
			W.SetButtonText(fd.Choice, choiceText(fd))
			h = h + 26
		else
			fd.Choice:Hide()
			fd.Box:Show()
			local bh = f.multiline and (f.height or 72) or 26
			fd.Box:SetHeight(bh)
			fd.Edit:SetMultiLine(f.multiline and true or false)
			fd.Edit:SetHeight(f.multiline and bh - 8 or 18)
			fd.Edit:SetText(f.value or "")
			fd.Edit:SetCursorPosition(#(f.value or ""))
			fd.Scroll:SetVerticalScroll(0)
			h = h + bh
			first = first or fd
		end
		fd.Preview:ClearAllPoints()
		fd.Preview:SetPoint("TOPLEFT", fd, "TOPLEFT", 0, -(h + 4))
		fd.Preview:SetPoint("RIGHT", fd, "RIGHT", 0, 0)
		if f.bb then
			local t = f.value or ""
			fd.Preview:SetText(t ~= "" and (L["Shows as: "] .. bb(t)) or "")
			fd.Preview:Show()
			h = h + 22
		else
			fd.Preview:Hide()
		end
		fd.Hint:ClearAllPoints()
		fd.Hint:SetPoint("TOPLEFT", fd, "TOPLEFT", 0, -(h + 3))
		fd.Hint:SetWidth(DLG_W - 2 * DLG_PAD)
		if f.hint then
			fd.Hint:SetText(f.hint)
			fd.Hint:Show()
			h = h + math.ceil(fd.Hint:GetStringHeight()) + 6
		else
			fd.Hint:Hide()
		end
		fd:SetHeight(h)
		fd:Show()
		y = y + h + 10
	end
	for i = #(spec.fields or {}) + 1, #D.fields do
		D.fields[i]:Hide()
		D.fields[i].psSpec = nil
	end
	W.SetButtonText(D.OK, spec.ok or L["OK"])
	W.SetButtonText(D.Cancel, spec.cancel or L["Cancel"])
	D.Other:SetShown(spec.other ~= nil)
	if spec.other then W.SetButtonText(D.Other, spec.other.label) end
	D:SetHeight(y + 54)
	D:ClearAllPoints()
	if win and win:IsShown() then
		D:SetPoint("TOP", win, "TOP", 0, -90)
	else
		D:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
	end
	D:Show()
	D:Raise()
	if first then first.Edit:SetFocus() end
end

local function ask1(title, label, value, fn, hint, opts)
	ask({ title = title, ok = opts and opts.ok or L["Insert"], fields = { { key = "v", label = label, value = value, hint = hint, bb = opts and opts.bb } },
		onOK = function(v)
			local t = (v.v or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if t == "" and not (opts and opts.allowEmpty) then return true end
			return fn(t)
		end })
end

---------------------------------------------------------------------------
-- Opening, saving, closing
---------------------------------------------------------------------------

function setStatus(text, color)
	status.text, status.color = text, color or "textDim"
	if refreshStatus then refreshStatus() end
end

local function isOpen(key)
	for _, k in ipairs(project().open) do if k == key then return true end end
	return false
end

function openKey(key)
	if not buffer(key) then return end
	local p = project()
	if not isOpen(key) then p.open[#p.open + 1] = key end
	if active and buffers[active] and editor then SV.Remember() end
	active = key
	p.active = key
	selNode = fileNode(key) or selNode
	setActiveText()
	refreshAll()
end

function setActiveText()
	local e = editor
	if not e then return end
	local b = active and buffers[active]
	e.psKey = active
	e.psQuiet = true
	e:SetText(b and b.text or "")
	e.psQuiet = nil
	cursorPos = b and min(b.cursor or 0, #b.text) or 0
	e:SetCursorPosition(cursorPos)
	SV.sel.a, SV.sel.b = cursorPos, nil
	if win and win.Scroll then
		W.ScrollTo(win.Scroll, 0)
		local sc, key = b and b.scroll or 0, active
		if sc > 0 then
			ns.After(0, function()
				if active == key and win.Scroll then W.ScrollTo(win.Scroll, sc) end
			end)
		end
	end
	if SV.Gutter then SV.Gutter() end
	if win then
		win.EditBox:SetShown(b ~= nil)
		win.Welcome:SetShown(b == nil)
	end
	if SV.Visual and SV.Layout and win then SV.Layout() end
	if SV.Visual then SV.Visual.OnText() end
end

local function newUntitled(text, into)
	untitledN = untitledN + 1
	local key = "u" .. untitledN
	buffers[key] = { text = text, saved = nil, undo = {}, redo = {}, cursor = 0, untitled = format(L["Untitled-%d"], untitledN) }
	local list = into or targetList()
	local node = { k = "file", key = key }
	list[#list + 1] = node
	selNode = node
	openKey(key)
	return key
end

local function saveKey(key)
	local b = key and buffers[key]
	if not b or b.readonly then return nil end
	if b.saved == nil then
		sess().untitled[key] = nil
		local newKey = S().NewDraft(b.text)
		local info = S().DraftInfo(newKey)
		if info then info.owner = charKey() end
		buffers[newKey] = b
		buffers[key] = nil
		b.saved = b.text
		b.untitled = nil
		local node = fileNode(key)
		if node then node.key = newKey end
		local p = project()
		for i, k in ipairs(p.open) do if k == key then p.open[i] = newKey end end
		if active == key then active = newKey; p.active = newKey end
		if win and editor then editor.psKey = active end
		lastSaved = newKey
		return true
	end
	S().SaveDraft(key, b.text)
	b.saved = b.text
	lastSaved = key
	return true
end

function A.saveActive()
	if not active then return setStatus(L["Open a guide first."], "warning") end
	if SV.Locked() then return end
	saveKey(active)
	refreshAll()
	setStatus(format(L["Saved %s."], displayTitle(active)), "success")
end

function A.saveAll()
	local n = 0
	local keys = {}
	for k in pairs(buffers) do if isDirty(k) then keys[#keys + 1] = k end end
	for _, k in ipairs(keys) do if saveKey(k) then n = n + 1 end end
	refreshAll()
	setStatus(n == 1 and L["Saved 1 guide."] or format(L["Saved %d guides."], n), "success")
end

function A.closeTabNow(key)
	local p = project()
	sess().session[key] = nil
	sess().untitled[key] = nil
	for i = #p.open, 1, -1 do if p.open[i] == key then tremove(p.open, i) end end
	local b = buffers[key]
	if b and b.saved == nil then
		buffers[key] = nil
		local node = fileNode(key)
		if node then
			local list, i = locate(node)
			if list then tremove(list, i) end
		end
	elseif b then
		b.text = b.saved
		b.undo, b.redo = {}, {}
	end
	if active == key then
		active = p.open[#p.open]
		p.active = active
	end
	setActiveText()
	refreshAll()
end

function A.closeTab(key)
	if not key then return end
	if not isDirty(key) then return A.closeTabNow(key) end
	ask({ title = format(L["Save changes to %s?"], displayTitle(key)),
		text = L["Your changes are lost if you close it without saving."],
		ok = L["Save"], cancel = L["Cancel"],
		other = { label = L["Don't save"], fn = function() A.closeTabNow(key) end },
		onOK = function()
			saveKey(key)
			A.closeTabNow(key)
		end })
end

function A.revertActive()
	if SV.Locked() then return end
	local b = active and buffers[active]
	if not b then return end
	if b.saved == nil then return setStatus(L["This guide was never saved: there is nothing to go back to."], "warning") end
	b.undo[#b.undo + 1] = b.text
	b.text = b.saved
	setActiveText()
	refreshAll()
	setStatus(L["Back to the saved text."], "success")
end

---------------------------------------------------------------------------
-- Editing: every tool goes through apply(), so Undo takes it back
---------------------------------------------------------------------------

local UNDO_MAX = 100

local function pushUndo(b, text)
	b.undo[#b.undo + 1] = text
	if #b.undo > UNDO_MAX then tremove(b.undo, 1) end
end

function SV.Locked(b)
	b = b or (active and buffers[active])
	if b and b.readonly then
		setStatus(L["Example Quest is read-only: it is there to look at. File, New guide starts one of your own."], "warning")
		return true
	end
	return false
end

local function apply(text, cur)
	local b = active and buffers[active]
	if not b or SV.Locked(b) then return end
	pushUndo(b, b.text)
	b.redo = {}
	b.text = text
	b.t = 0
	local e = editor
	if e then
		e.psQuiet = true
		e:SetText(text)
		e.psQuiet = nil
		cursorPos = max(0, min(cur or cursorPos, #text))
		e:SetCursorPosition(cursorPos)
		if not (SV.Visual and SV.Visual.On()) then e:SetFocus() end
	end
	if SV.OnEdited then SV.OnEdited(true) end
end

function A.undo()
	if SV.Locked() then return end
	local b = active and buffers[active]
	if not (b and #b.undo > 0) then return setStatus(L["Nothing to undo."], "textDim") end
	b.redo[#b.redo + 1] = b.text
	b.text = tremove(b.undo)
	local cur = cursorPos
	setActiveText()
	if editor then editor:SetCursorPosition(min(cur, #b.text)); cursorPos = min(cur, #b.text) end
	SV.OnEdited(true)
end

function A.redo()
	if SV.Locked() then return end
	local b = active and buffers[active]
	if not (b and #b.redo > 0) then return setStatus(L["Nothing to redo."], "textDim") end
	pushUndo(b, b.text)
	b.text = tremove(b.redo)
	local cur = cursorPos
	setActiveText()
	if editor then editor:SetCursorPosition(min(cur, #b.text)); cursorPos = min(cur, #b.text) end
	SV.OnEdited(true)
end

local function need()
	local b = active and buffers[active]
	if not b then
		setStatus(L["Open or make a guide first (File, New guide)."], "warning")
		return nil
	end
	return b
end

local function insertBelow(block)
	local b = need()
	if not b then return end
	local text = b.text
	local _, le = lineSpan(text, cursorPos)
	local new, at
	if le < #text then
		new = text:sub(1, le + 1) .. block .. "\n" .. text:sub(le + 2)
		at = le + 1 + #block
	else
		local sep = (text ~= "" and text:sub(-1) ~= "\n") and "\n" or ""
		new = text .. sep .. block .. "\n"
		at = #new - 1
	end
	apply(new, at)
end

local function stepAbove(text, pos)
	local ls = lineSpan(text, pos)
	local _, le = lineSpan(text, pos)
	for _, l in ipairs(splitLines(text:sub(1, le))) do if isStepLine(l) then return true end end
	return false
end

local function addGoal(line, msg)
	local b = need()
	if not b then return end
	local text = b.text
	if not stepAbove(text, cursorPos) then
		local off = 0
		for _, l in ipairs(splitLines(text)) do
			if isStepLine(l) then
				cursorPos = off
				break
			end
			off = off + #l + 1
		end
		if not stepAbove(text, cursorPos) then
			cursorPos = #text
			insertBelow("\nstep " .. L["New step"] .. "\n  " .. line)
			if msg then setStatus(msg, "success") end
			return
		end
	end
	insertBelow("  " .. line)
	if msg then setStatus(msg, "success") end
end

local function addStepLine(line, msg) return addGoal(line, msg) end

function A.insertPair(open, close)
	local b = need()
	if not b then return end
	local t = b.text
	local lo, hi = SV.Selection()
	if lo then
		return apply(t:sub(1, lo) .. open .. t:sub(lo + 1, hi) .. close .. t:sub(hi + 1), hi + #open + #close)
	end
	local pos = max(0, min(cursorPos, #t))
	apply(t:sub(1, pos) .. open .. close .. t:sub(pos + 1), pos + #open)
end

function SV.InsertAtCursor(str)
	local b = need()
	if not b then return false end
	local t = b.text
	local lo, hi = SV.Selection()
	if not lo then
		lo = max(0, min(cursorPos, #t))
		hi = lo
	end
	apply(t:sub(1, lo) .. str .. t:sub(hi + 1), lo + #str)
	return not b.readonly
end

function A.deleteSelection()
	local b = need()
	local lo, hi = SV.Selection()
	if not (b and lo) then return end
	apply(b.text:sub(1, lo) .. b.text:sub(hi + 1), lo)
end

local function hereMod(text, pos)
	local p = S().PlayerPoint()
	if not (p and p.x) then return nil end
	local s = S().XY(p.x, p.y)
	if p.map ~= S().ZoneAt(text, pos) then s = s .. " map " .. p.map end
	return s
end

local function noPlace()
	setStatus(L["Your place on the map is not known here (in an instance or a city without a map)."], "warning")
end

local function targetNpc()
	local id = ns.Compat.GetNpcID and ns.Compat.GetNpcID("target")
	if not id then return nil end
	return id, (UnitName and UnitName("target")) or "", UnitCanAttack and UnitCanAttack("player", "target")
end

local function needTarget()
	local id, name, hostile = targetNpc()
	if not id then setStatus(L["Target an NPC first."], "warning") end
	return id, name, hostile
end

local function subzone()
	local zone, sub = ns.Compat.GetZoneText()
	return sub or zone or ""
end

function A.lineOp(op)
	local b = need()
	if not b then return end
	local t = b.text
	local ls, le = lineSpan(t, cursorPos)
	local line = t:sub(ls + 1, le)
	local col = cursorPos - ls
	if op == "dup" then
		apply(t:sub(1, le) .. "\n" .. line .. t:sub(le + 1), le + 1 + col)
	elseif op == "del" then
		local cut = le < #t and le + 1 or le
		local from = ls
		if le >= #t and ls > 0 then from = ls - 1 end
		apply(t:sub(1, from) .. t:sub(cut + 1), from)
	elseif op == "up" then
		if ls == 0 then return end
		local pls = lineSpan(t, ls - 1)
		local prev = t:sub(pls + 1, ls - 1)
		apply(t:sub(1, pls) .. line .. "\n" .. prev .. t:sub(le + 1), pls + col)
	elseif op == "down" then
		if le >= #t then return end
		local _, nle = lineSpan(t, le + 1)
		local nextL = t:sub(le + 2, nle)
		apply(t:sub(1, ls) .. nextL .. "\n" .. line .. t:sub(nle + 1), ls + #nextL + 1 + col)
	elseif op == "indent" then
		apply(t:sub(1, ls) .. "  " .. t:sub(ls + 1), cursorPos + 2)
	elseif op == "outdent" then
		local n = #(line:match("^ ? ?") or "")
		if line:sub(1, 1) == "\t" then n = 1 end
		if n == 0 then return end
		apply(t:sub(1, ls) .. t:sub(ls + 1 + n), max(ls, cursorPos - n))
	elseif op == "comment" then
		local ind, rest = line:match("^(%s*)(.*)$")
		if rest:sub(1, 1) == "#" then
			local s = rest:gsub("^#%s?", "")
			apply(t:sub(1, ls) .. ind .. s .. t:sub(le + 1), max(ls, cursorPos - (#rest - #s)))
		else
			apply(t:sub(1, ls) .. ind .. "# " .. rest .. t:sub(le + 1), cursorPos + 2)
		end
	elseif op == "optional" then
		if line:find("%f[%w]optional%f[^%w]") then return setStatus(L["This line is optional already."], "textDim") end
		local body, note = line:match("^(.-)(%s+%-%-.*)$")
		body, note = body or line, note or ""
		apply(t:sub(1, ls) .. body .. " optional" .. note .. t:sub(le + 1), ls + #body + 9)
	elseif op == "strip" then
		local s = S().BBStrip(line)
		apply(t:sub(1, ls) .. s .. t:sub(le + 1), ls + min(col, #s))
	end
end

local function gotoOffset(off)
	local e = editor
	if not (e and active) then return end
	cursorPos = max(0, min(off, #e:GetText()))
	local visual = SV.Visual and SV.Visual.On()
	if not visual then e:SetFocus() end
	e:SetCursorPosition(cursorPos)
	if visual then SV.Visual.FollowCursor() end
end

function A.gotoLine(n)
	local b = need()
	if not b then return end
	gotoOffset(lineOffset(b.text, max(1, n)))
end

local GOAL_VERBS = { accept = 1, turnin = 1, complete = 1, abandon = 1, kill = 1, collect = 1, use = 1, destroy = 1, buy = 1,
	interact = 1, talk = 1, ["goto"] = 1, explore = 1, train = 1, vendor = 1, money = 1, wait = 1, task = 1, skill = 1, learn = 1,
	cast = 1, craft = 1, rep = 1, achieve = 1, level = 1, sethome = 1, hearth = 1, die = 1, getfp = 1, fly = 1, enter = 1, note = 1 }

local function outlineOf(text)
	local steps, off, n = {}, 0, 0
	for _, line in ipairs(splitLines(text)) do
		n = n + 1
		local w = line:match("^%s*(%S+)")
		local lw = w and w:lower()
		if lw == "step" then
			steps[#steps + 1] = { line = n, off = off, title = line:match("^%s*%S+%s*(.-)%s*$"), verbs = {}, seen = {}, goals = 0 }
		elseif lw and steps[1] and GOAL_VERBS[lw] then
			local st = steps[#steps]
			st.goals = st.goals + 1
			if not st.seen[lw] and #st.verbs < 5 then
				st.seen[lw] = true
				st.verbs[#st.verbs + 1] = lw
			end
		end
		off = off + #line + 1
	end
	return steps
end

local function stepIndexAt(text, pos)
	local n, ln = 0, lineNumber(text, pos)
	local i = 0
	for _, line in ipairs(splitLines(text)) do
		i = i + 1
		if i > ln then break end
		if isStepLine(line) then n = n + 1 end
	end
	return n
end

function A.gotoStep(k)
	local b = need()
	if not b then return end
	local st = outlineOf(b.text)
	if #st == 0 then return setStatus(L["This guide has no steps yet."], "warning") end
	k = max(1, min(k, #st))
	gotoOffset(st[k].off)
	setStatus(format(L["Step %d of %d."], k, #st), "textDim")
end

---------------------------------------------------------------------------
-- The explorer's actions
---------------------------------------------------------------------------

function A.newFolder()
	ask1(L["New folder"], L["Folder name"], L["New folder"], function(name)
		local list = targetList()
		local node = { k = "folder", name = name, open = true, kids = {} }
		list[#list + 1] = node
		selNode = node
		refreshExplorer()
		setStatus(format(L["Made the folder %s."], name), "success")
	end, nil, { ok = L["Make"] })
end

function A.renameNode(node)
	node = node or selNode
	if not node then return end
	if node.k == "folder" then
		ask1(L["Rename folder"], L["Folder name"], node.name, function(name)
			node.name = name
			refreshExplorer()
		end, nil, { ok = L["Rename"] })
		return
	end
	if not buffer(node.key) then return end
	ask1(L["Rename guide"], L["Title (BB codes work)"], rawTitle(node.key) or "", function(title)
		local prev = active
		if active ~= node.key then openKey(node.key) end
		local b = buffers[node.key]
		apply(setHeader(b.text, "title", title), cursorPos)
		if prev and prev ~= node.key and buffers[prev] then openKey(prev) end
		setStatus(L["Renamed. Save to keep it."], "success")
	end, L["The title line is what the Guides list and this explorer show."], { ok = L["Rename"], bb = true })
end

function A.copyText(text)
	local title = S().TitleOf(text) or L["My guide"]
	local out = setHeader(text, "title", title .. " " .. L["copy"])
	local id = S().IdOf(text)
	if id then out = setHeader(out, "guide", uniqueId(id .. "-copy")) end
	return out
end

function A.copyFile(key, keepName)
	local text = textOf(key)
	if not text then return nil end
	local t
	if keepName then
		local id = S().IdOf(text)
		t = id and setHeader(text, "guide", uniqueId(id .. "-copy")) or text
	else
		t = A.copyText(text)
	end
	local k = S().NewDraft(t)
	local info = S().DraftInfo(k)
	if info then info.owner = charKey() end
	return { k = "file", key = k }
end

function A.copyTree(node, keepName)
	if node.k == "folder" then
		local f = { k = "folder", name = keepName and node.name or (node.name .. " " .. L["copy"]), open = true, kids = {} }
		for _, kid in ipairs(node.kids) do
			local c = A.copyTree(kid, true)
			if c then f.kids[#f.kids + 1] = c end
		end
		return f
	end
	return A.copyFile(node.key, keepName)
end

function A.duplicateInto(node, list)
	local c = A.copyTree(node, false)
	if c then list[#list + 1] = c end
	return c
end

function A.duplicate(node)
	node = node or selNode
	if not node then return setStatus(L["Pick a guide or folder in the explorer first."], "warning") end
	local list, i = locate(node)
	if not list then return end
	local made = A.duplicateInto(node, list)
	if made then
		tremove(list, #list)
		tinsert(list, i + 1, made)
		selNode = made
		if made.k == "file" then openKey(made.key) end
	end
	refreshExplorer()
	setStatus(L["Copied. The copy is saved; its id has -copy so both can play."], "success")
end

function A.copyNode(node, cut)
	node = node or selNode
	if not node then return setStatus(L["Pick a guide or folder in the explorer first."], "warning") end
	clip = { node = node, cut = cut }
	setStatus(cut and L["Cut. Paste it into a folder to move it."] or L["Copied. Paste it into a folder to make a copy."], "textDim")
end

function A.pasteNode()
	if not clip then return setStatus(L["Nothing copied yet."], "warning") end
	local list = targetList()
	local node = clip.node
	if clip.cut then
		local from, i = locate(node)
		if not from then clip = nil return end
		if selNode and selNode.k == "folder" and within(node, selNode) then
			return setStatus(L["A folder cannot go inside itself."], "warning")
		end
		tremove(from, i)
		list[#list + 1] = node
		clip = nil
		setStatus(L["Moved."], "success")
	else
		if not locate(node) then clip = nil return end
		A.duplicateInto(node, list)
		setStatus(L["Pasted a copy. It is saved; its id has -copy so both can play."], "success")
	end
	refreshExplorer()
end

function A.removeFromProject(node)
	node = node or selNode
	if not (node and node.k == "file") then return end
	local function go()
		A.closeTabNow(node.key)
		local list, i = locate(node)
		if list then tremove(list, i) end
		if selNode == node then selNode = nil end
		refreshExplorer()
		setStatus(L["Taken out of this project. It is still saved: File, Open saved guide brings it back."], "success")
	end
	if isDirty(node.key) and buffers[node.key].saved ~= nil then
		ask({ title = L["Take it out of the project?"], text = L["It has unsaved changes; they are lost. The saved text stays."], ok = L["Take out"], onOK = go })
	else
		go()
	end
end

function A.deleteNode(node)
	node = node or selNode
	if not node then return setStatus(L["Pick a guide or folder in the explorer first."], "warning") end
	if node.k == "folder" then
		ask({ title = format(L["Delete the folder %s?"], node.name),
			text = L["The folder goes; the guides in it move up a level. No guide is deleted."],
			ok = L["Delete folder"],
			onOK = function()
				local list, i = locate(node)
				if not list then return end
				tremove(list, i)
				for j = #node.kids, 1, -1 do tinsert(list, i, node.kids[j]) end
				if selNode == node then selNode = nil end
				refreshExplorer()
				setStatus(L["Folder deleted; its guides moved up."], "success")
			end })
		return
	end
	local key = node.key
	ask({ title = format(L["Delete %s?"], displayTitle(key)),
		text = L["Its saved text is removed from the Studio, and it leaves the guide menu if you played it. Guides that came with Nolvus Guides are never touched. Take it out of the project instead to keep it."],
		ok = L["Delete"],
		other = { label = L["Take out of project"], fn = function() A.removeFromProject(node) end },
		onOK = function()
			local b = buffers[key]
			A.closeTabNow(key)
			if not (b and b.saved == nil) then S().DeleteDraft(key) end
			buffers[key] = nil
			local list, i = locate(node)
			if list then tremove(list, i) end
			if selNode == node then selNode = nil end
			refreshAll()
			setStatus(L["Deleted."], "success")
		end })
end

function A.dropNode(node, target)
	if not node or node == target then return end
	if target and node.k == "folder" and within(node, target) then
		return setStatus(L["A folder cannot go inside itself."], "warning")
	end
	local from, i = locate(node)
	if not from then return end
	tremove(from, i)
	if not target then
		local tree = project().tree
		tree[#tree + 1] = node
	elseif target.k == "folder" then
		target.open = true
		target.kids[#target.kids + 1] = node
	else
		local list, j = locate(target)
		if list then tinsert(list, j, node) else from[#from + 1] = node end
	end
	selNode = node
	refreshExplorer()
end

function A.openSavedItems()
	local items = {}
	for _, d in ipairs(S().Drafts()) do
		if not fileNode(d.key) then
			local info = S().DraftInfo(d.key)
			local who = info and info.owner and info.owner ~= charKey() and ("  (" .. info.owner .. ")") or ""
			items[#items + 1] = { text = (d.title and bb(d.title) or L["Untitled guide"]) .. who, onClick = function()
				local list = targetList()
				list[#list + 1] = { k = "file", key = d.key }
				openKey(d.key)
			end }
		end
	end
	if #items == 0 then items[1] = { text = L["Every saved guide is in this project"], disabled = true } end
	return items
end

function A.pluginItems()
	local items = {}
	for _, e in ipairs(S().Plugins()) do
		items[#items + 1] = { text = bb(e.title or L["Plugin guide"]), tip = L["Opens a copy of the plugin file's text; save it to keep it in the Studio."], onClick = function()
			newUntitled(e.source)
			setStatus(L["Opened the plugin's text as a new guide."], "success")
		end }
	end
	if #items == 0 then items[1] = { text = L["No plugin files loaded (StudioPlugins\\Plugins.xml)"], disabled = true } end
	return items
end

local CATEGORY_CHOICES = {
	{ value = "Leveling", text = L["Leveling"] }, { value = "Dungeons", text = L["Dungeons"] },
	{ value = "Class", text = L["Class"] }, { value = "Professions", text = L["Professions"] },
	{ value = "Reputation", text = L["Reputation"] }, { value = "Exploration", text = L["Exploration"] },
	{ value = "Collectibles", text = L["Collectibles"] }, { value = "Miscellaneous", text = L["Miscellaneous"] },
}
local FACTION_CHOICES = {
	{ value = "Alliance", text = L["Alliance"] }, { value = "Horde", text = L["Horde"] }, { value = "", text = L["Both factions"] },
}

function A.zoneHereName()
	local p = S().PlayerPoint()
	return p and p.map and S().MapName(p.map) or ""
end

function A.zoneLineFor(typed)
	local p = S().PlayerPoint()
	if p and p.map and typed == S().MapName(p.map) then return S().ZoneLine(p.map) end
	if typed:match("^%d+$") then return "zone map " .. typed end
	return "zone " .. typed
end

function A.newGuide()
	local level = (UnitLevel and UnitLevel("player")) or 1
	local faction = UnitFactionGroup and UnitFactionGroup("player") or ""
	ask({ title = L["New guide"], text = L["What the guide is. You can change all of it later (Edit, Guide properties)."], ok = L["Make"],
		fields = {
			{ key = "title", label = L["Title (BB codes work)"], value = "", bb = true, hint = L["Shown in the Guides list, like Elwynn Forest 1-6."] },
			{ key = "levels", label = L["Levels"], value = format("%d-%d", level, level + 2) },
			{ key = "zone", label = L["Zone"], value = A.zoneHereName(), hint = L["A zone's name, or its map id."] },
			{ key = "faction", label = L["Faction"], choices = FACTION_CHOICES, value = (faction == "Alliance" or faction == "Horde") and faction or "" },
			{ key = "category", label = L["Category"], choices = CATEGORY_CHOICES, value = "Leveling" },
			{ key = "folder", label = L["Folder in the Guides list (optional)"], value = "" },
		},
		onOK = function(v)
			local title = (v.title or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if title == "" then title = L["My guide"] end
			local levels = (v.levels or ""):gsub("%s", "")
			if not (levels:match("^%d+%-%d+$") or levels:match("^%d+$")) then
				setStatus(L["Levels are two numbers, like 1-6."], "warning")
				return true
			end
			local id = uniqueId(S().AuthorId() .. "/" .. S().Slug(S().BBStrip(title)))
			local lines = {
				"guide " .. id,
				"title " .. title,
				"author " .. ((UnitName and UnitName("player")) or "me"),
				"levels " .. levels,
			}
			if v.faction and v.faction ~= "" then lines[#lines + 1] = "faction " .. v.faction end
			if v.category and v.category ~= "Leveling" then lines[#lines + 1] = "category " .. v.category end
			local zone = (v.zone or ""):gsub("^%s+", ""):gsub("%s+$", "")
			lines[#lines + 1] = zone ~= "" and A.zoneLineFor(zone) or "zone map 1429"
			if v.folder and v.folder:match("%S") then lines[#lines + 1] = "folder " .. v.folder end
			lines[#lines + 1] = "coords live"
			lines[#lines + 1] = ""
			lines[#lines + 1] = "step " .. L["Getting started"]
			lines[#lines + 1] = "  tip " .. L["Write what the player should know here."]
			local p = S().PlayerPoint()
			if p and p.x then
				lines[#lines + 1] = "  goto " .. S().XY(p.x, p.y) .. ' "' .. L["Start here"] .. '"'
			else
				lines[#lines + 1] = "  note " .. L["Add goals: Insert menu, or the toolbar."]
			end
			newUntitled(concat(lines, "\n") .. "\n")
			setStatus(L["New guide made. It is not saved yet: Save (Ctrl+S) keeps it."], "success")
		end })
end

function A.properties()
	local b = need()
	if not b then return end
	local t = b.text
	local fac = headerValue(t, "faction") or ""
	ask({ title = L["Guide properties"], ok = L["Apply"],
		fields = {
			{ key = "title", label = L["Title (BB codes work)"], value = headerValue(t, "title") or "", bb = true },
			{ key = "guide", label = L["Guide id (yourname/guide-name)"], value = headerValue(t, "guide") or "" },
			{ key = "levels", label = L["Levels"], value = headerValue(t, "levels") or "" },
			{ key = "zone", label = L["Zone"], value = (headerValue(t, "zone") or "") },
			{ key = "faction", label = L["Faction"], choices = FACTION_CHOICES, value = (fac:lower() == "alliance" and "Alliance") or (fac:lower() == "horde" and "Horde") or "" },
			{ key = "category", label = L["Category"], choices = CATEGORY_CHOICES, value = headerValue(t, "category") or "Leveling" },
			{ key = "folder", label = L["Folder in the Guides list (optional)"], value = headerValue(t, "folder") or "" },
			{ key = "next", label = L["Next guide id (optional)"], value = headerValue(t, "next") or "", hint = L["The guide offered when this one ends."] },
		},
		onOK = function(v)
			local x = t
			x = setHeader(x, "title", v.title)
			x = setHeader(x, "guide", v.guide)
			x = setHeader(x, "levels", v.levels)
			local zone = (v.zone or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if zone ~= "" then
				local zl = zone:match("^map%s+%d+$") and ("zone " .. zone) or A.zoneLineFor(zone)
				x = setHeader(x, "zone", zl:match("^zone%s+(.*)$"))
			end
			x = setHeader(x, "faction", v.faction)
			x = setHeader(x, "category", v.category ~= "Leveling" and v.category or (headerValue(t, "category") and "Leveling" or nil))
			x = setHeader(x, "folder", v.folder)
			x = setHeader(x, "next", v.next)
			apply(x, cursorPos)
			setStatus(L["Properties set. Save to keep them."], "success")
		end })
end

function A.guideNotes()
	local b = need()
	if not b then return end
	local t = b.text
	ask({ title = L["Notes for the Guides list"],
		text = L["Shown when this guide is picked in the leveling guides list: the pitch under its name, Why in its facts, then the pros and cons. BB codes work."],
		ok = L["Apply"],
		fields = {
			{ key = "pitch", label = L["Pitch (a sentence or two)"], value = headerValue(t, "pitch") or "", multiline = true, height = 54, bb = true },
			{ key = "why", label = L["Why play it"], value = headerValue(t, "why") or "", bb = true },
			{ key = "pros", label = L["Pros, one per line"], value = concat(headerValues(t, "pro"), "\n"), multiline = true, height = 54 },
			{ key = "cons", label = L["Cons, one per line"], value = concat(headerValues(t, "con"), "\n"), multiline = true, height = 54 },
		},
		onOK = function(v)
			local x = setHeader(t, "pitch", ((v.pitch or ""):gsub("%s*\n%s*", " ")))
			x = setHeader(x, "why", v.why)
			local function list(s)
				local out = {}
				for line in ((s or "") .. "\n"):gmatch("([^\n]*)\n") do
					line = line:gsub("^%s+", ""):gsub("%s+$", "")
					if line ~= "" then out[#out + 1] = line end
				end
				return out
			end
			x = setHeaderList(x, "pro", list(v.pros))
			x = setHeaderList(x, "con", list(v.cons))
			apply(x, cursorPos)
			setStatus(L["Notes set. Save & play to see them in the Guides list."], "success")
		end })
end

local T = {}

function T.Step()
	local b = need()
	if not b then return end
	ask1(L["New step"], L["Step title (BB codes work)"], "", function(title)
		local text = b.text
		local ln = lineNumber(text, cursorPos)
		local off, i, at = 0, 0, nil
		for _, l in ipairs(splitLines(text)) do
			i = i + 1
			if i > ln and isStepLine(l) then at = off break end
			off = off + #l + 1
		end
		local block = "step " .. title .. "\n  "
		if at then
			local pre = text:sub(1, at)
			apply(pre .. block .. "\n\n" .. text:sub(at + 1), at + #block)
		else
			local sep = text:sub(-1) == "\n" and "" or "\n"
			local new = text .. sep .. "\n" .. block
			apply(new, #new)
		end
		setStatus(L["Step added: write its goals on the indented line."], "success")
	end, nil, { bb = true, ok = L["Add step"] })
end

function T.StepForQuest(q)
	local b = need()
	if not b then return end
	local title = S().QuestTitle(q.id)
	local text = b.text
	local sep = text:sub(-1) == "\n" and "" or "\n"
	local new = text .. sep .. "\nstep " .. title .. "\n  accept " .. q.id .. ' "' .. quoteSafe(title) .. '"\n'
	apply(new, #new - 1)
	setStatus(L["Step added at the end with the quest's accept line."], "success")
end

function T.Quest(verb, q)
	addGoal(format('%s %d "%s"', verb, q.id, quoteSafe(q.title or S().QuestTitle(q.id))), format(L["Added: %s %s"], verb, q.title or q.id))
end

function T.QuestById(verb)
	ask1(L["Quest by id"], L["Quest id"], "", function(s)
		local q = tonumber(s)
		if not q then
			setStatus(L["A quest id is a number."], "warning")
			return true
		end
		addGoal(format('%s %d "%s"', verb, q, quoteSafe(S().QuestTitle(q))), format(L["Added: %s %s"], verb, S().QuestTitle(q)))
	end, L["The giver, the turn-in NPC and their places are filled in from the Codex when the guide is checked."])
end

function T.Objective(q, oi, o)
	addGoal(S().ObjectiveLine(q.id, oi, o), L["Objective added."])
end

function T.KillTarget()
	local id, name, hostile = needTarget()
	if not id then return end
	local b = need()
	if not b then return end
	ask1(L["Kill my target"], format(L["How many %s?"], name), "1", function(s)
		local n = tonumber(s) or 1
		local line = format('kill %d%s "%s"', id, n > 1 and (" x" .. n) or "", quoteSafe(name))
		local here = hereMod(b.text, cursorPos)
		if here then line = line .. " @" .. here end
		addGoal(line, L["Kill goal added."])
	end, L["Tip: Insert, Objective adds a quest's kill goal with its quest linked."])
end

function T.Item(verb)
	ask({ title = verb == "collect" and L["Collect an item"] or (verb == "use" and L["Use an item"] or L["Buy an item"]), ok = L["Insert"],
		fields = {
			{ key = "id", label = L["Item id"], value = "", hint = L["Shift-click an item into chat to see it; the id is in its link, or on the Lookup page."] },
			{ key = "n", label = L["How many"], value = "1" },
		},
		onOK = function(v)
			local id, n = tonumber(v.id), tonumber(v.n) or 1
			if not id then
				setStatus(L["An item id is a number."], "warning")
				return true
			end
			local line = verb .. " " .. id .. ((verb ~= "use" and n > 1) and (" x" .. n) or "")
			if verb == "buy" then
				local npc, _, hostile = targetNpc()
				if npc and not hostile then line = line .. " npc " .. npc end
			end
			addGoal(line, L["Item goal added."])
		end })
end

function T.Interact()
	ask({ title = L["Use an object"], ok = L["Insert"],
		fields = { { key = "id", label = L["Object id"], value = "" }, { key = "name", label = L["Its name (optional)"], value = "" } },
		onOK = function(v)
			local id = tonumber(v.id)
			if not id then
				setStatus(L["An object id is a number."], "warning")
				return true
			end
			local b = buffers[active]
			local line = "interact " .. id .. ((v.name or ""):match("%S") and (' "' .. quoteSafe(v.name) .. '"') or "")
			local here = b and hereMod(b.text, cursorPos)
			if here then line = line .. " @" .. here end
			addGoal(line, L["Object goal added."])
		end })
end

function T.GotoHere(withLabel)
	local b = need()
	if not b then return end
	local here = hereMod(b.text, cursorPos)
	if not here then return noPlace() end
	if not withLabel then return addGoal("goto " .. here, L["Waypoint added where you stand."]) end
	ask1(L["Go to where I stand"], L["Label shown on the arrow"], subzone(), function(label)
		addGoal("goto " .. here .. ' "' .. quoteSafe(label) .. '"', L["Waypoint added where you stand."])
	end)
end

function T.Waypoint()
	ask({ title = L["Custom waypoint"], ok = L["Insert"],
		fields = {
			{ key = "xy", label = L["Place (x,y on the zone map)"], value = "", hint = L["Like 47.6,35.1. Add map 1429 after it for another zone than the step's."] },
			{ key = "label", label = L["Label (optional)"], value = "" },
		},
		onOK = function(v)
			local xy = (v.xy or ""):gsub("%s", "")
			local x, y, rest = xy:match("^([%d%.]+),([%d%.]+)(.*)$")
			if not x then
				setStatus(L["Write the place as x,y like 47.6,35.1."], "warning")
				return true
			end
			local map = rest:match("^map(%d+)$")
			local line = "goto " .. x .. "," .. y .. (map and (" map " .. map) or "")
			if (v.label or ""):match("%S") then line = line .. ' "' .. quoteSafe(v.label) .. '"' end
			addGoal(line, L["Waypoint added."])
		end })
end

function A.placeGoal(verb, title, label, default, msg, needHere)
	local b = need()
	if not b then return end
	local here = hereMod(b.text, cursorPos)
	if needHere and not here then return noPlace() end
	ask1(title, label, default or "", function(name)
		local line = verb .. ' "' .. quoteSafe(name) .. '"'
		if here and verb ~= "fly" and verb ~= "hearth" then line = line .. " @" .. here end
		addGoal(line, msg)
	end)
end

function T.GetFP() A.placeGoal("getfp", L["Get the flight path here"], L["Flight path name"], subzone(), L["Flight path added."], false) end
function T.Fly() A.placeGoal("fly", L["Fly to"], L["Flight path to fly to"], "", L["Flight added."], false) end
function T.SetHome() A.placeGoal("sethome", L["Make this inn your home"], L["Inn's place name"], subzone(), L["Set hearth added."], false) end
function T.Hearth()
	local bind = ns.Compat.GetBindLocation and ns.Compat.GetBindLocation()
	A.placeGoal("hearth", L["Hearth to"], L["Where your hearthstone goes"], bind or "", L["Hearth added."], false)
end
function T.Die() A.placeGoal("die", L["Die and run back"], L["Graveyard name"], subzone(), L["Death run added."], true) end
function T.Enter()
	local zone = ns.Compat.GetZoneText()
	A.placeGoal("enter", L["Enter a dungeon"], L["Dungeon name"], zone or "", L["Dungeon entrance added."], false)
end
function T.Explore()
	local b = need()
	if not b then return end
	local here = hereMod(b.text, cursorPos)
	if not here then return noPlace() end
	ask1(L["Explore here"], L["Label (the place's name)"], subzone(), function(label)
		addGoal("explore " .. here .. ' "' .. quoteSafe(label) .. '"', L["Explore goal added."])
	end)
end

function A.npcGoal(verb, msg)
	local id, name = needTarget()
	if not id then return end
	local b = need()
	if not b then return end
	local line = format('%s %d "%s"', verb, id, quoteSafe(name))
	local here = hereMod(b.text, cursorPos)
	if here then line = line .. " @" .. here end
	addGoal(line, msg)
end

function T.Talk() A.npcGoal("talk", L["Talk goal added."]) end
function T.Vendor() A.npcGoal("vendor", L["Vendor goal added."]) end
function T.TrainAt() A.npcGoal("train", L["Trainer goal added."]) end
function T.TrainClass() addGoal("train class", L["Class training added (the nearest class trainer)."]) end

local PROFESSIONS = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Herbalism", "Leatherworking", "Mining",
	"Skinning", "Tailoring", "Cooking", "First Aid", "Fishing" }
local RANKS = { { value = "Apprentice", text = L["Apprentice"] }, { value = "Journeyman", text = L["Journeyman"] },
	{ value = "Expert", text = L["Expert"] }, { value = "Artisan", text = L["Artisan"] } }

function T.TrainProfession(prof)
	ask({ title = format(L["Train %s"], prof), ok = L["Insert"],
		fields = { { key = "rank", label = L["Rank"], choices = RANKS, value = "Apprentice" } },
		onOK = function(v)
			local line = format('train "%s" %s', prof, v.rank or "Apprentice")
			local npc, _, hostile = targetNpc()
			if npc and not hostile then line = line .. " npc " .. npc end
			addGoal(line, L["Profession training added."])
		end })
end

function T.Skill()
	ask({ title = L["Reach a skill level"], ok = L["Insert"],
		fields = { { key = "skill", label = L["Skill"], value = "Mining" }, { key = "n", label = L["Level"], value = "75" } },
		onOK = function(v)
			local n = tonumber(v.n)
			local sk = (v.skill or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if not n or sk == "" then return true end
			addGoal(format(sk:find("%s") and 'skill "%s" %d' or "skill %s %d", sk, n), L["Skill goal added."])
		end })
end

function T.Spell(verb)
	ask({ title = verb == "learn" and L["Learn a spell or recipe"] or L["Craft"], ok = L["Insert"],
		fields = { { key = "id", label = L["Spell id"], value = "" }, verb == "craft" and { key = "n", label = L["How many"], value = "1" } or nil },
		onOK = function(v)
			local id, n = tonumber(v.id), tonumber(v.n) or 1
			if not id then
				setStatus(L["A spell id is a number."], "warning")
				return true
			end
			addGoal(verb .. " " .. id .. ((verb == "craft" and n > 1) and (" x" .. n) or ""), L["Added."])
		end })
end

function T.Level()
	local lv = ((UnitLevel and UnitLevel("player")) or 1) + 1
	ask1(L["Reach a level"], L["Level (12, or 12.5 for half way)"], tostring(lv), function(s)
		if not s:match("^%d+%.?%d*$") then return true end
		addGoal("level " .. s, L["Level goal added."])
	end)
end

function A.titleCase(s) return s:sub(1, 1):upper() .. s:sub(2):lower() end

function T.OnlyClass()
	local _, c = UnitClass("player")
	if c then addStepLine("only " .. A.titleCase(c), L["This step now shows for your class only."]) end
end
function T.OnlyRace()
	local _, r = UnitRace("player")
	if r then addStepLine("only " .. r, L["This step now shows for your race only."]) end
end
function T.OnlyFaction()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	if f then addStepLine("only " .. f, L["This step now shows for your faction only."]) end
end
function T.WhenLevel()
	ask1(L["Only below a level"], L["Shown while the level is below"], tostring(((UnitLevel and UnitLevel("player")) or 1) + 1), function(s)
		local n = tonumber(s)
		if not n then return true end
		addStepLine("when level<" .. n, L["Condition added."])
	end)
end
function T.WhenOnQuest(q) addStepLine("when onquest " .. q.id, L["Condition added."]) end
function T.Label()
	ask1(L["Step label"], L["One word (letters, digits, - and _)"], "", function(s)
		if not s:match("^[%w_%-]+$") then return true end
		addStepLine("label " .. s, L["Label added: skipto can jump here."])
	end)
end
function T.SkipTo()
	ask({ title = L["Skip to a label"], ok = L["Insert"],
		fields = { { key = "label", label = L["Label to skip to"], value = "" }, { key = "cond", label = L["When"], value = "level>=10", hint = L["Like level>=10, turnedin 783, onquest 7, has 750 x5."] } },
		onOK = function(v)
			if not (v.label or ""):match("^[%w_%-]+$") then return true end
			addStepLine("skipto " .. v.label .. " when " .. (v.cond or ""), L["Skip added."])
		end })
end

function A.textGoal(prefix, title, label, msg, quote, wrap)
	ask1(title, label, "", function(s)
		if wrap then s = wrap[1] .. s .. wrap[2] end
		addStepLine(prefix .. (quote and ('"' .. quoteSafe(s) .. '"') or s), msg)
	end, nil, { bb = true })
end
function T.Tip() A.textGoal("tip ", L["Tip"], L["Shown with the step (BB codes work)"], L["Tip added."]) end
function T.Warn() A.textGoal("tip ", L["Warning"], L["Shown in the warning colour"], L["Warning added."], false, { "[warn]", "[/warn]" }) end
function T.Note() A.textGoal("note ", L["Note goal"], L["A line the player reads (BB codes work)"], L["Note added."]) end
function T.Task() A.textGoal("task ", L["Task"], L["Something to tick off, like Equip the new sword"], L["Task added."], true) end
function T.Comment() A.textGoal("# ", L["Author comment"], L["Yours only, never shown in the game"], L["Comment added."]) end

---------------------------------------------------------------------------
-- Run: check, play, share, export
---------------------------------------------------------------------------

function A.summary(def, warnings)
	local out = { format(L["Ready: %s"], bb(def.title)) }
	out[#out + 1] = #def.steps == 1 and L["1 step"] or format(L["%d steps"], #def.steps)
	out[#out + 1] = def.minLevel == def.maxLevel and format(L["level %d"], def.minLevel) or format(L["levels %d-%d"], def.minLevel, def.maxLevel)
	if def.zoneName then out[#out + 1] = def.zoneName end
	if warnings and #warnings > 0 then out[#out + 1] = format(L["%d notes in Problems"], #warnings) end
	return concat(out, DOT)
end

function A.check()
	local b = need()
	if not b then return end
	local def, errors, warnings = S().Compile(b.text)
	if def then
		problems = {}
		for _, w in ipairs(warnings or {}) do problems[#problems + 1] = { text = w, warn = true } end
		setStatus(A.summary(def, warnings), "success")
	else
		problems = {}
		for _, e in ipairs(errors or {}) do problems[#problems + 1] = { text = e } end
		setStatus(#problems == 1 and L["1 problem: see Problems under the text."] or format(L["%d problems: see Problems under the text."], #problems), "warning")
	end
	refreshProblems()
	return def
end

function A.play()
	if SV.Locked() then return end
	local b = need()
	if not b then return end
	if isDirty(active) or b.saved == nil then saveKey(active) end
	local ok, errors, id = S().Play(b.text, active)
	if not ok then
		problems = {}
		for _, e in ipairs(errors or {}) do problems[#problems + 1] = { text = e } end
		refreshProblems()
		refreshAll()
		return setStatus(L["Saved, but it does not play yet: see Problems."], "warning")
	end
	problems = {}
	refreshProblems()
	refreshAll()
	local G = ns.Guides and ns.Guides.Get(id)
	setStatus(format(L["Saved and playing: %s. It is in the guide menu under Imported, and comes back every time you log in."], G and G.title or id), "success")
	local E = ns.Engine
	if E and E.OpenTab then E.OpenTab(id, true) end
	ns.Fire("SHOW_FRAME")
end

function A.copyGuideText()
	if SV.Locked() then return end
	local b = need()
	if b and UI.ShowCopy then UI.ShowCopy(L["Your guide's text"], b.text) end
end

function A.shareString()
	if SV.Locked() then return end
	local b = need()
	if not b then return end
	local s, why = S().ShareString(b.text)
	if not s then return setStatus(why, "warning") end
	setStatus(L["Anyone with Nolvus Guides can paste this string on the Import page."], "success")
	if UI.ShowCopy then UI.ShowCopy(L["Import string"], s) end
end

function A.pluginFile()
	if SV.Locked() then return end
	local b = need()
	if not b then return end
	local text, file = S().PluginFile(b.text)
	if not text then
		problems = {}
		for _, e in ipairs(file or {}) do problems[#problems + 1] = { text = e } end
		refreshProblems()
		return setStatus(L["Fix the problems first: a plugin file holds a guide that plays."], "warning")
	end
	setStatus(format(L["Save the text as StudioPlugins\\%s and list it in StudioPlugins\\Plugins.xml, then /reload."], file), "success")
	if UI.ShowCopy then UI.ShowCopy(format(L["Plugin file: %s"], file), text) end
end

---------------------------------------------------------------------------
-- Recorder
---------------------------------------------------------------------------

local sessions, sessionAt

function A.getSessions()
	if not sessions then sessions = S().Sessions() end
	return sessions
end

function A.duration(s)
	local mins = floor((s.last - s.first) / 60 + 0.5)
	if mins < 60 then return format(L["%d min"], mins) end
	return format(L["%dh %02dm"], floor(mins / 60), mins % 60)
end

function A.sessionLabel(s)
	local out = { date("%b %d %H:%M", s.first), A.duration(s) }
	if s.minLevel then
		out[#out + 1] = s.minLevel == s.maxLevel and format(L["level %d"], s.minLevel) or format(L["levels %d-%d"], s.minLevel, s.maxLevel)
	end
	out[#out + 1] = format(L["%d taken, %d turned in"], s.accepts, s.turnins)
	return concat(out, DOT)
end

function A.guideFromSession(s)
	newUntitled(S().FromSession(s))
	setStatus(L["Made from your recording. Read it through, then Save (Ctrl+S) and Save & play."], "success")
end

function A.addSession(s)
	local b = need()
	if not b then return end
	insertBelow((S().FromSession(s, true, S().ZoneAt(b.text, cursorPos)):gsub("\n$", "")))
	setStatus(L["The session's steps went in under the line your cursor was on."], "success")
end

---------------------------------------------------------------------------
-- Find
---------------------------------------------------------------------------

function A.findNext(dir)
	local b = need()
	if not b or not win then return end
	local q = win.FindEdit:GetText()
	if q == "" then return end
	local hay, needle = b.text:lower(), q:lower()
	local s, e
	if dir == -1 then
		local from = max(0, cursorPos - #needle - 1)
		local last
		local i = 1
		while true do
			local a, z = hay:find(needle, i, true)
			if not a or a > from + 1 then break end
			last = { a, z }
			i = a + 1
		end
		if not last then
			i = 1
			while true do
				local a, z = hay:find(needle, i, true)
				if not a then break end
				last = { a, z }
				i = a + 1
			end
		end
		if last then s, e = last[1], last[2] end
	else
		s, e = hay:find(needle, cursorPos + 1, true)
		if not s then s, e = hay:find(needle, 1, true) end
	end
	local _, count = hay:gsub(needle:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"), "")
	win.FindCount:SetText(count == 0 and L["No results"] or format(L["%d found"], count))
	if not s then return end
	editor:SetFocus()
	editor:SetCursorPosition(e)
	editor:HighlightText(s - 1, e)
	cursorPos = e
end

function A.showFind()
	if not win then return end
	win.Find:Show()
	SV.Layout()
	win.FindEdit:SetFocus()
	win.FindEdit:HighlightText()
end

---------------------------------------------------------------------------
-- Building the window
---------------------------------------------------------------------------

local function link(parent, text, onClick, tip, menu)
	local b = W.Link(parent, text, onClick)
	b.psTip = tip
	b.psTipAnchor = "ANCHOR_BOTTOM"
	if menu then
		local c = W.Tex(b, "ARTWORK", "chevron-down", "accent")
		c:SetSize(8, 8)
		c:SetPoint("LEFT", b.Label, "RIGHT", 4, -1)
		b:SetWidth(b:GetWidth() + 12)
	end
	return b
end

local function rule(parent, vertical)
	local t = W.Divider(parent, vertical)
	return t
end

function A.saveGeometry()
	if not win then return end
	local db = ns.DB()
	local left, top = win:GetLeft(), win:GetTop()
	if not (left and top) then return end
	db.studioWindow = { w = floor(win:GetWidth() + 0.5), h = floor(win:GetHeight() + 0.5), x = floor(left + 0.5), y = floor(top + 0.5) }
end

function A.placeWindow(reset)
	local g = not reset and ns.DB().studioWindow
	win:ClearAllPoints()
	if type(g) == "table" and g.w and g.x then
		win:SetSize(max(MIN_W, g.w), max(MIN_H, g.h))
		win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", g.x, g.y)
	else
		local uw, uh = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
		local room = (ns.Get and ns.Get("ui.width") or 340) + 40
		local w = max(MIN_W, min(WIN_W, floor(uw - room - 40)))
		local h = max(MIN_H, min(WIN_H, floor(uh - 120)))
		win:SetSize(w, h)
		win:SetPoint("TOPLEFT", UIParent, "TOPLEFT", max(16, floor((uw - room - w) / 2)), -max(40, floor((uh - h) / 2)))
	end
end

local exRows = {}
local drag

local function flatRows()
	local out = {}
	local function add(list, depth)
		for _, n in ipairs(list) do
			out[#out + 1] = { node = n, depth = depth }
			if n.k == "folder" and n.open then add(n.kids, depth + 1) end
		end
	end
	add(project().tree, 0)
	return out
end

local function explorerMenu(node)
	local items = {}
	if node and node.k == "file" then
		items[#items + 1] = { text = L["Open"], onClick = function() openKey(node.key) end }
		items[#items + 1] = { text = L["Rename"], onClick = function() A.renameNode(node) end }
		items[#items + 1] = { separator = true }
	elseif node then
		items[#items + 1] = { text = L["New guide here"], onClick = function() selNode = node; A.newGuide() end }
		items[#items + 1] = { text = L["New folder here"], onClick = function() selNode = node; A.newFolder() end }
		items[#items + 1] = { text = L["Rename"], onClick = function() A.renameNode(node) end }
		items[#items + 1] = { separator = true }
	else
		items[#items + 1] = { text = L["New guide"], onClick = function() selNode = nil; A.newGuide() end }
		items[#items + 1] = { text = L["New folder"], onClick = function() selNode = nil; A.newFolder() end }
		items[#items + 1] = { text = L["Open saved guide"], sub = A.openSavedItems }
		items[#items + 1] = { separator = true }
	end
	if node then
		items[#items + 1] = { text = L["Duplicate"], key = L["copy here"], onClick = function() A.duplicate(node) end }
		items[#items + 1] = { text = L["Copy"], onClick = function() A.copyNode(node) end }
		items[#items + 1] = { text = L["Cut"], onClick = function() A.copyNode(node, true) end }
	end
	items[#items + 1] = { text = L["Paste"], disabled = clip == nil, onClick = function()
		if node then selNode = node else selNode = nil end
		A.pasteNode()
	end }
	if node then
		items[#items + 1] = { separator = true }
		if node.k == "file" then
			items[#items + 1] = { text = L["Take out of project"], tip = L["Keeps the saved guide; File, Open saved guide brings it back."], onClick = function() A.removeFromProject(node) end }
			items[#items + 1] = { text = L["Delete guide..."], onClick = function() A.deleteNode(node) end }
		else
			items[#items + 1] = { text = L["Delete folder (keeps its guides)"], onClick = function() A.deleteNode(node) end }
		end
	end
	return items
end

local function rowUnderMouse()
	for _, r in ipairs(exRows) do
		if r:IsShown() and r:IsMouseOver() then return r end
	end
	return nil
end

local function stopDrag()
	if not drag then return end
	local d = drag
	drag = nil
	d.ghost:Hide()
	d.ghost:SetScript("OnUpdate", nil)
	for _, r in ipairs(exRows) do r.Drop:Hide() end
	local r = rowUnderMouse()
	if r then
		if r.psNode ~= d.node then A.dropNode(d.node, r.psNode) end
	elseif win.ExList:IsMouseOver() then
		A.dropNode(d.node, nil)
	end
end

local function startDrag(node)
	if not win.Ghost then
		local g = CreateFrame("Frame", nil, UIParent)
		g:SetFrameStrata("TOOLTIP")
		g:SetSize(160, 20)
		W.Fill(g, "panelAlt", "BACKGROUND")
		g.Label = W.Text(g, "label", "text")
		g.Label:SetPoint("LEFT", g, "LEFT", 8, 0)
		g.Label:SetPoint("RIGHT", g, "RIGHT", -8, 0)
		g:Hide()
		win.Ghost = g
	end
	local g = win.Ghost
	drag = { node = node, ghost = g }
	g.Label:SetText(node.k == "folder" and node.name or displayTitle(node.key))
	g:Show()
	g:SetScript("OnUpdate", function(self)
		local x, y = GetCursorPosition()
		local s = UIParent:GetEffectiveScale()
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 12, y / s - 6)
		local over = rowUnderMouse()
		for _, r in ipairs(exRows) do r.Drop:SetShown(r == over and r.psNode ~= node) end
	end)
end

local function exRow(i)
	local r = exRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, win.ExList.Child)
	r:SetHeight(ROW_H)
	r.Sel = r:CreateTexture(nil, "BACKGROUND")
	r.Sel:SetAllPoints(r)
	r.Sel:SetTexture(Theme.Media("white"))
	r.Hov = r:CreateTexture(nil, "BACKGROUND", nil, 1)
	r.Hov:SetAllPoints(r)
	r.Hov:SetTexture(Theme.Media("white"))
	r.Hov:Hide()
	r.Drop = r:CreateTexture(nil, "OVERLAY")
	r.Drop:SetTexture(Theme.Media("white"))
	r.Drop:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.Drop:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
	r.Drop:SetHeight(2)
	W.Color(r.Drop, "accent")
	r.Drop:Hide()
	r.Chev = W.Tex(r, "ARTWORK", "chevron-right", "textDim")
	r.Chev:SetSize(9, 9)
	r.Icon = W.Tex(r, "ARTWORK", "icon-note", "textDim")
	r.Icon:SetSize(13, 13)
	r.Label = W.Text(r, "label", "text")
	r.Dot = W.Text(r, "small", "warning")
	r.Dot:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	r.Label:SetPoint("RIGHT", r.Dot, "LEFT", -4, 0)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:RegisterForDrag("LeftButton")
	r:SetScript("OnEnter", function(self)
		self.Hov:SetVertexColor(Theme.Wash("hover"))
		self.Hov:Show()
		if self.psNode and self.psNode.k == "file" then
			local t = textOf(self.psNode.key) or ""
			W.Tooltip(self, "ANCHOR_RIGHT", displayTitle(self.psNode.key), {
				S().IdOf(t) or "", isDirty(self.psNode.key) and L["Unsaved changes"] or L["Saved"],
				L["Drag onto a folder to move it. Right-click for more."] })
		end
	end)
	r:SetScript("OnLeave", function(self)
		self.Hov:Hide()
		W.HideTooltip(self)
	end)
	r:SetScript("OnClick", function(self, button)
		local n = self.psNode
		if drag then return end
		selNode = n
		if button == "RightButton" then
			refreshExplorer()
			Menu.Open(1, self, explorerMenu(n), { point = "TOPLEFT", rel = "BOTTOMLEFT", x = 20, y = 0 })
			return
		end
		if n.k == "folder" then
			n.open = not n.open
			refreshExplorer()
		else
			openKey(n.key)
		end
	end)
	r:SetScript("OnDragStart", function(self) if self.psNode then startDrag(self.psNode) end end)
	r:SetScript("OnDragStop", function() stopDrag() end)
	exRows[i] = r
	return r
end

function refreshExplorer()
	if not win then return end
	local list = flatRows()
	local width = win.ExList:GetWidth()
	if width <= 0 then width = EXPL_W end
	for i, it in ipairs(list) do
		local r = exRow(i)
		local n = it.node
		r.psNode = n
		r:SetWidth(width)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", win.ExList.Child, "TOPLEFT", 0, -(i - 1) * ROW_H)
		local x = 6 + it.depth * 12
		r.Chev:ClearAllPoints()
		r.Chev:SetPoint("LEFT", r, "LEFT", x, 0)
		r.Icon:ClearAllPoints()
		r.Icon:SetPoint("LEFT", r, "LEFT", x + 12, 0)
		r.Label:ClearAllPoints()
		r.Label:SetPoint("LEFT", r.Icon, "RIGHT", 6, 0)
		r.Label:SetPoint("RIGHT", r.Dot, "LEFT", -4, 0)
		if n.k == "folder" then
			r.Chev:Show()
			r.Chev:SetTexture(Theme.Media(n.open and "chevron-down" or "chevron-right"))
			r.Icon:SetTexture(Theme.Media("layers"))
			W.Color(r.Icon, "accent")
			r.Label:SetText(esc(n.name))
			r.Dot:SetText(#n.kids > 0 and tostring(#n.kids) or "")
			W.Color(r.Dot, "textMuted")
		else
			r.Chev:Hide()
			r.Icon:SetTexture(Theme.Media("icon-note"))
			W.Color(r.Icon, n.key == active and "accent" or "textDim")
			r.Label:SetText(displayTitle(n.key))
			r.Dot:SetText(isDirty(n.key) and BULLET or "")
			W.Color(r.Dot, "warning")
		end
		W.Color(r.Label, (n.k == "file" and n.key == active) and "text" or "textDim")
		r.Sel:SetVertexColor(Theme.Wash("selected"))
		r.Sel:SetShown(n == selNode)
		r:Show()
	end
	for i = #list + 1, #exRows do exRows[i]:Hide() end
	W.SetScrollContent(win.ExList, #list * ROW_H + 40)
	win.ExEmpty:SetShown(#list == 0)
end

local tabs = {}

local function tabButton(i)
	local t = tabs[i]
	if t then return t end
	t = CreateFrame("Button", nil, win.TabBar)
	t:SetHeight(TABS_H)
	t.Bg = t:CreateTexture(nil, "BACKGROUND")
	t.Bg:SetAllPoints(t)
	t.Bg:SetTexture(Theme.Media("white"))
	t.Top = t:CreateTexture(nil, "ARTWORK")
	t.Top:SetTexture(Theme.Media("white"))
	t.Top:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0)
	t.Top:SetPoint("TOPRIGHT", t, "TOPRIGHT", 0, 0)
	t.Top:SetHeight(2)
	W.Color(t.Top, "accent")
	t.Label = W.Text(t, "label", "text")
	t.Label:SetPoint("LEFT", t, "LEFT", 10, 0)
	t.Close = W.IconButton(t, "close", 16, L["Close"], function(self) A.closeTab(self:GetParent().psKey) end, 8)
	t.Close:SetPoint("RIGHT", t, "RIGHT", -4, 0)
	t.Label:SetPoint("RIGHT", t.Close, "LEFT", -4, 0)
	t.Sep = W.Divider(t, true)
	t.Sep:SetPoint("TOPRIGHT", t, "TOPRIGHT", 0, -5)
	t.Sep:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 0, 5)
	t:RegisterForClicks("LeftButtonUp", "MiddleButtonUp")
	t:SetScript("OnClick", function(self, button)
		if button == "MiddleButton" then return A.closeTab(self.psKey) end
		openKey(self.psKey)
	end)
	tabs[i] = t
	return t
end

function refreshTabs()
	if not win then return end
	local x = 0
	local p = project()
	local maxW = max(80, floor((win.TabBar:GetWidth() > 0 and win.TabBar:GetWidth() or 400) / max(1, #p.open)))
	for i, key in ipairs(p.open) do
		local t = tabButton(i)
		t.psKey = key
		local label = displayTitle(key) .. (isDirty(key) and ("  |c" .. hex("warning") .. BULLET .. "|r") or "")
		t.Label:SetText(label)
		local w = min(190, maxW, t.Label:GetStringWidth() + 44)
		t:SetWidth(max(70, w))
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", win.TabBar, "TOPLEFT", x, 0)
		local on = key == active
		if on then
			local r, g, b = Theme.Color("bg")
			t.Bg:SetVertexColor(r, g, b, 1)
		else
			t.Bg:SetVertexColor(0, 0, 0, 0)
		end
		t.Top:SetShown(on)
		W.Color(t.Label, on and "text" or "textDim")
		t:Show()
		x = x + t:GetWidth()
	end
	for i = #p.open + 1, #tabs do tabs[i]:Hide() end
end

function refreshTitle()
	if not win then return end
	local t = L["Nolvus Studio Writer"]
	if active then t = t .. "  -  " .. displayTitle(active) end
	win.TitleText:SetText(t)
	local n = dirtyCount()
	win.Unsaved:SetText(n == 0 and "" or (n == 1 and (BULLET .. " " .. L["1 unsaved"]) or format(BULLET .. " " .. L["%d unsaved"], n)))
end

function refreshStatus()
	if not win then return end
	local b = active and buffers[active]
	if b then
		local text = b.text
		local ln = lineNumber(text, cursorPos)
		local ls = lineSpan(text, cursorPos)
		local parts = { format(L["Ln %d, Col %d"], ln, cursorPos - ls + 1) }
		local st = stepIndexAt(text, cursorPos)
		if st > 0 then parts[#parts + 1] = format(L["Step %d"], st) end
		local z = S().ZoneAt(text, cursorPos)
		if z then parts[#parts + 1] = S().MapName(z) or ("map " .. z) end
		win.Pos:SetText(concat(parts, DOT))
		if b.saved == nil then
			win.Saved:SetText(L["Not saved yet"])
			W.Color(win.Saved, "warning")
		elseif b.text ~= b.saved then
			win.Saved:SetText(L["Unsaved changes"])
			W.Color(win.Saved, "warning")
		else
			win.Saved:SetText(L["Saved"])
			W.Color(win.Saved, "success")
		end
	else
		win.Pos:SetText("")
		win.Saved:SetText("")
	end
	win.Msg:SetText(status.text or "")
	W.Color(win.Msg, status.color or "textDim")
end

local probRows = {}
function refreshProblems()
	if not win then return end
	local shown = #problems > 0 and win.psProblems ~= false
	win.Problems:SetShown(shown)
	win.ProbHead:SetText(format(L["PROBLEMS  %d"], #problems))
	for i, pr in ipairs(problems) do
		local r = probRows[i]
		if not r then
			r = CreateFrame("Button", nil, win.ProbList.Child)
			r:SetHeight(18)
			r.Label = W.Text(r, "small", "warning")
			r.Label:SetPoint("LEFT", r, "LEFT", 10, 0)
			r.Label:SetPoint("RIGHT", r, "RIGHT", -10, 0)
			r:SetScript("OnClick", function(self)
				local n = tonumber((self.psText or ""):match("(%d+)"))
				if n then A.gotoLine(n) end
			end)
			r:SetScript("OnEnter", function(self) W.Color(self.Label, "text") end)
			r:SetScript("OnLeave", function(self) W.Color(self.Label, self.psWarn and "textDim" or "warning") end)
			probRows[i] = r
		end
		r.psText, r.psWarn = pr.text, pr.warn
		r.Label:SetText(pr.text)
		W.Color(r.Label, pr.warn and "textDim" or "warning")
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", win.ProbList.Child, "TOPLEFT", 0, -(i - 1) * 18)
		r:SetPoint("RIGHT", win.ProbList.Child, "RIGHT", 0, 0)
		r:Show()
	end
	for i = #problems + 1, #probRows do probRows[i]:Hide() end
	win.ProbList.Child:SetWidth(max(1, win.ProbList:GetWidth()))
	W.SetScrollContent(win.ProbList, #problems * 18 + 6)
	if SV.Layout then SV.Layout() end
end

function refreshAll()
	if not win or not win:IsShown() then return end
	refreshTitle()
	refreshTabs()
	refreshExplorer()
	refreshStatus()
	refreshSide()
end

---------------------------------------------------------------------------
-- The side panel: Outline, Preview, Recorder, Format, Help
---------------------------------------------------------------------------

local side = { rows = {}, sessRows = {}, evRows = {} }

local SIDE_TABS = {
	{ key = "add", label = L["Add to the guide"], tip = L["Visual mode: steps, goals, tips, notes, options and icons to add, by kind. Greyed out where they cannot go."] },
	{ key = "outline", label = L["Outline"], tip = L["The guide's steps; click one to go to it."] },
	{ key = "preview", label = L["Preview"], tip = L["The step under the cursor as the guide window shows it, and the notes the Guides list shows."] },
	{ key = "recorder", label = L["Recorder"], tip = L["Your recorded play sessions: make a guide from one, or add what happened."] },
	{ key = "format", label = L["Format"], tip = L["BB codes: colour names, quests, NPCs and items in your text."] },
}

local SIDE_HEAD = {
	{ key = "sections", label = L["Sections"], tip = L["Outline, Preview and Recorder: click a heading to open or close it."] },
	{ key = "format", label = L["Format"], tip = L["BB codes: colour names, quests, NPCs and items in your text."] },
}
local ACC = { "add", "outline", "preview", "recorder" }
local ACC_H = 24
local ACC_DEFAULT = { add = true, outline = true, preview = true, recorder = false }

local function accOpen(key)
	local db = ns.DB()
	local t = type(db.studioAccordion) == "table" and db.studioAccordion or nil
	if t and t[key] ~= nil then return t[key] and true or false end
	return ACC_DEFAULT[key]
end

function scheduleSide()
	if not (win and win:IsShown() and showSide) then return end
	if sideTab == "sections" or sideTab == "format" then
		later("side", (sideTab == "sections" and accOpen("preview")) and 0.8 or 0.35, function() refreshSide() end)
	end
end

local function outlineRow(i)
	local r = side.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, side.OutList.Child)
	r:SetHeight(ROW_H)
	r.Hi = r:CreateTexture(nil, "BACKGROUND")
	r.Hi:SetAllPoints(r)
	r.Hi:SetTexture(Theme.Media("white"))
	r.Num = W.Text(r, "small", "textMuted")
	r.Num:SetWidth(22)
	r.Num:SetJustifyH("RIGHT")
	r.Num:SetPoint("LEFT", r, "LEFT", 0, 0)
	r.Icons = {}
	for k = 1, 4 do
		local t = r:CreateTexture(nil, "ARTWORK")
		t:SetSize(12, 12)
		t:SetPoint("RIGHT", r, "RIGHT", -6 - (4 - k) * 14, 0)
		r.Icons[k] = t
	end
	r.Label = W.Text(r, "label", "text")
	r.Label:SetPoint("LEFT", r.Num, "RIGHT", 8, 0)
	r.Label:SetPoint("RIGHT", r, "RIGHT", -64, 0)
	r:SetScript("OnClick", function(self) if self.psOff then gotoOffset(self.psOff) end end)
	r:SetScript("OnEnter", function(self)
		W.Color(self.Label, "accent")
		if self.psVerbs then W.Tooltip(self, "ANCHOR_LEFT", self.Label:GetText(), { concat(self.psVerbs, ", ") }) end
	end)
	r:SetScript("OnLeave", function(self)
		W.Color(self.Label, self.psOn and "text" or "textDim")
		W.HideTooltip(self)
	end)
	side.rows[i] = r
	return r
end

local function renderOutline()
	local b = active and buffers[active]
	local steps = b and outlineOf(b.text) or {}
	local cur = b and stepIndexAt(b.text, cursorPos) or 0
	local width = side.OutList:GetWidth()
	side.OutList.Child:SetWidth(max(1, width))
	for i, st in ipairs(steps) do
		local r = outlineRow(i)
		r.psOff, r.psVerbs, r.psOn = st.off, st.verbs, i == cur
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", side.OutList.Child, "TOPLEFT", 0, -(i - 1) * ROW_H)
		r:SetPoint("RIGHT", side.OutList.Child, "RIGHT", 0, 0)
		r.Num:SetText(i)
		r.Label:SetText(st.title ~= "" and bb(st.title) or L["(untitled step)"])
		W.Color(r.Label, i == cur and "text" or "textDim")
		r.Hi:SetVertexColor(Theme.Wash("selected"))
		r.Hi:SetShown(i == cur)
		for k = 1, 4 do
			local v = st.verbs[k]
			if v then
				r.Icons[k]:SetTexture(Theme.VerbIcon(v))
				r.Icons[k]:SetVertexColor(Theme.Color("textDim"))
				r.Icons[k]:Show()
			else
				r.Icons[k]:Hide()
			end
		end
		r:Show()
	end
	for i = #steps + 1, #side.rows do side.rows[i]:Hide() end
	side.OutEmpty:SetShown(#steps == 0)
	side.OutEmpty:SetText(b and L["No steps yet. Insert, Step (or the Step link) adds one."] or L["Open a guide to see its steps."])
	W.SetScrollContent(side.OutList, #steps * ROW_H + 20)
end

local function goalText(g)
	local t = g.t
	local function q() return col("quest", bb(g.title or (g.quest and ("#" .. g.quest)) or "")) end
	local function npc(name) return name and col("npc", bb(name)) or "" end
	local function item() return col("item", bb(g.itemName or ("#" .. tostring(g.item)))) end
	local s
	if t == "accept" then s = L["Accept"] .. " " .. q() .. (g.npcName and (" \194\183 " .. npc(g.npcName)) or "")
	elseif t == "turnin" then s = L["Turn in"] .. " " .. q() .. (g.npcName and (" \194\183 " .. npc(g.npcName)) or "")
	elseif t == "complete" then s = L["Complete"] .. " " .. q()
	elseif t == "abandon" then s = L["Abandon"] .. " " .. q()
	elseif t == "kill" then s = L["Kill"] .. " " .. (g.count and (g.count .. " ") or "") .. npc(g.target or ("NPC " .. tostring(g.npc)))
	elseif t == "collect" then s = L["Collect"] .. " " .. (g.count or 1) .. " " .. item()
	elseif t == "use" then s = L["Use"] .. " " .. item()
	elseif t == "destroy" then s = L["Destroy"] .. " " .. item()
	elseif t == "buy" then s = L["Buy"] .. " " .. (g.count or 1) .. " " .. item() .. (g.npcName and (" \194\183 " .. npc(g.npcName)) or "")
	elseif t == "interact" then s = L["Use"] .. " " .. col("object", bb(g.objName or "?"))
	elseif t == "talk" then s = L["Talk to"] .. " " .. npc(g.npcName)
	elseif t == "goto" then s = L["Go to"] .. " " .. col("place", bb(g.text or format("%.1f, %.1f", g.x or 0, g.y or 0)))
	elseif t == "explore" then s = L["Explore"] .. " " .. col("place", bb(g.text or ""))
	elseif t == "getfp" then s = L["Get the flight path"] .. " " .. col("place", bb(g.location or ""))
	elseif t == "fly" then s = L["Fly to"] .. " " .. col("place", bb(g.location or ""))
	elseif t == "sethome" then s = L["Make your home"] .. " " .. col("place", bb(g.location or ""))
	elseif t == "hearth" then s = L["Hearth to"] .. " " .. col("place", bb(g.location or ""))
	elseif t == "die" then s = L["Die and run back to"] .. " " .. col("place", bb(g.location or ""))
	elseif t == "enter" then s = L["Enter"] .. " " .. col("dungeon", bb(g.location or ""))
	elseif t == "train" then
		s = g.class and L["Train your class skills"] or (g.profName and (L["Train"] .. " " .. col("skill", g.profName) .. (g.rank and (" (" .. g.rank .. ")") or "")))
			or (L["Train at"] .. " " .. npc(g.npcName))
	elseif t == "vendor" then s = L["Sell and repair"] .. (g.npcName and (" \194\183 " .. npc(g.npcName)) or "")
	elseif t == "skill" then s = L["Reach"] .. " " .. col("skill", tostring(g.skill)) .. " " .. tostring(g.level)
	elseif t == "learn" or t == "cast" or t == "craft" then s = L[t == "learn" and "Learn" or (t == "cast" and "Cast" or "Craft")] .. " " .. col("spell", bb(g.spellName or ""))
	elseif t == "level" then s = L["Reach level"] .. " " .. col("level", tostring(g.level) .. (g.frac and "\194\189" or ""))
	elseif t == "rep" then s = L["Reputation"] .. " " .. col("faction", bb(g.factionName or ""))
	elseif t == "wait" then s = format(L["Wait %d seconds"], g.seconds or 0)
	elseif t == "money" then s = L["Have money"]
	elseif t == "achieve" then s = col("achievement", bb(g.achievementName or ""))
	else s = bb(g.text or t) end
	if g.optional then s = s .. "  " .. col("textMuted", L["(optional)"]) end
	if g.x and g.y and t ~= "goto" then s = s .. "  " .. col("textMuted", format("%.1f, %.1f", g.x, g.y)) end
	if g.note then s = s .. "\n      " .. col("textDim", bb(g.note)) end
	local icon = Theme.VerbIcon(t)
	return "|T" .. icon .. ":14:14|t  " .. s
end

local function renderPreview()
	local b = active and buffers[active]
	local fs = side.PrevText
	if not b then
		fs:SetText(col("textDim", L["Open a guide to preview it."]))
	else
		local def, errors = S().Compile(b.text)
		local out = {}
		if not def then
			out[#out + 1] = col("warning", L["It does not compile yet:"])
			for i = 1, min(4, #errors) do out[#out + 1] = col("textDim", errors[i]) end
		else
			out[#out + 1] = col("text", bb(def.title))
			local facts = { def.minLevel == def.maxLevel and format(L["level %d"], def.minLevel) or format(L["levels %d-%d"], def.minLevel, def.maxLevel) }
			if def.zoneName then facts[#facts + 1] = def.zoneName end
			facts[#facts + 1] = def.faction or L["Both factions"]
			facts[#facts + 1] = #def.steps == 1 and L["1 step"] or format(L["%d steps"], #def.steps)
			out[#out + 1] = col("textDim", concat(facts, DOT))
			out[#out + 1] = ""
			out[#out + 1] = col("accent", L["IN THE GUIDES LIST"])
			local any = false
			if def.pitch then out[#out + 1] = bb(def.pitch); any = true end
			if def.why then out[#out + 1] = col("textDim", L["Why"] .. ": ") .. bb(def.why); any = true end
			for _, p in ipairs(def.pros or {}) do out[#out + 1] = col("success", "+ ") .. bb(p); any = true end
			for _, c in ipairs(def.cons or {}) do out[#out + 1] = col("textMuted", "- ") .. bb(c); any = true end
			if not any then out[#out + 1] = col("textMuted", L["No notes yet: Edit, Notes for the Guides list."]) end
			out[#out + 1] = ""
			local i = stepIndexAt(b.text, cursorPos)
			local st = def.steps[max(1, i)]
			if st then
				out[#out + 1] = col("accent", format(L["STEP %d OF %d"], max(1, i), #def.steps))
				out[#out + 1] = col("text", bb(st.title or ""))
				if st.note then out[#out + 1] = col("textDim", bb(st.note)) end
				for _, g in ipairs(st.goals or {}) do out[#out + 1] = goalText(g) end
			end
		end
		fs:SetText(concat(out, "\n"))
	end
	local w = side.PrevScroll:GetWidth()
	side.PrevScroll.Child:SetWidth(max(1, w))
	fs:SetWidth(max(40, w - 20))
	W.SetScrollContent(side.PrevScroll, fs:GetStringHeight() + 24)
end

local function sessRow(i, parent, list, onClick)
	local r = list[i]
	if r then return r end
	r = CreateFrame("Button", nil, parent)
	r:SetHeight(ROW_H + 2)
	r.Hi = r:CreateTexture(nil, "BACKGROUND")
	r.Hi:SetAllPoints(r)
	r.Hi:SetTexture(Theme.Media("white"))
	r.Hi:Hide()
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(13, 13)
	r.Icon:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.Label = W.Text(r, "small", "text")
	r.Label:SetPoint("LEFT", r.Icon, "RIGHT", 6, 0)
	r.Add = link(r, L["Add"], nil, L["Puts this line in under the line your cursor is on."])
	r.Add:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	r.Label:SetPoint("RIGHT", r.Add, "LEFT", -6, 0)
	r:SetScript("OnClick", onClick)
	r:SetScript("OnEnter", function(self)
		if self.psFull then W.Tooltip(self, "ANCHOR_LEFT", self.psFull) end
	end)
	r:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	list[i] = r
	return r
end

local function renderRecorder()
	local c = side.RecScroll.Child
	local width = max(60, side.RecScroll:GetWidth())
	c:SetWidth(width)
	local y = 8
	local loaded = S().RecorderLoaded()
	side.RecIntro:SetWidth(width - 20)
	side.RecIntro:SetText(loaded and L["Turn the Recorder on (Options, Recorder) and play the route. Sessions show here a minute or so after things happen."]
		or L["The Nolvus Recorder addon is not loaded: enable it in the AddOns list to record a route."])
	side.RecIntro:ClearAllPoints()
	side.RecIntro:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -y)
	y = y + side.RecIntro:GetStringHeight() + 8
	side.RecRefresh:ClearAllPoints()
	side.RecRefresh:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -y)
	y = y + 24
	local list = A.getSessions()
	if sessionAt and not list[sessionAt] then sessionAt = nil end
	for i = 1, min(#list, 12) do
		local r = sessRow(i, c, side.sessRows, function(self)
			sessionAt = self.psIndex
			renderRecorder()
		end)
		r.psIndex = i
		r.psFull = A.sessionLabel(list[i])
		r.Label:SetText(r.psFull)
		r.Icon:SetTexture(Theme.Media("record"))
		W.Color(r.Icon, i == sessionAt and "accent" or "textMuted")
		W.Color(r.Label, i == sessionAt and "text" or "textDim")
		r.Add:Hide()
		r.Hi:SetVertexColor(Theme.Wash("selected"))
		r.Hi:SetShown(i == sessionAt)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y)
		r:SetPoint("RIGHT", c, "RIGHT", 0, 0)
		r:Show()
		y = y + ROW_H + 2
	end
	for i = min(#list, 12) + 1, #side.sessRows do side.sessRows[i]:Hide() end
	if #list == 0 then
		side.RecNone:Show()
		side.RecNone:ClearAllPoints()
		side.RecNone:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -y)
		y = y + 20
	else
		side.RecNone:Hide()
	end
	local s = sessionAt and list[sessionAt]
	side.RecMake:SetShown(s ~= nil)
	side.RecAll:SetShown(s ~= nil)
	local events = s and S().Events(s) or {}
	if s then
		y = y + 8
		side.RecMake:ClearAllPoints()
		side.RecMake:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -y)
		side.RecAll:ClearAllPoints()
		side.RecAll:SetPoint("LEFT", side.RecMake, "RIGHT", 14, 0)
		y = y + 26
	end
	local shown = min(#events, 300)
	for i = 1, shown do
		local ev = events[i]
		local r = sessRow(i, c, side.evRows, nil)
		r.psFull = ev.label
		r.Label:SetText(ev.label or "")
		r.Icon:SetTexture(Theme.Media(ev.icon or "icon-note"))
		W.Color(r.Icon, "textDim")
		W.Color(r.Label, "text")
		r.Hi:Hide()
		r.Add:Show()
		r.Add:SetScript("OnClick", function()
			local b = need()
			if not b then return end
			insertBelow(S().EventLine(ev.item, S().ZoneAt(b.text, cursorPos)))
			setStatus(L["Added from the recording."], "success")
		end)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y)
		r:SetPoint("RIGHT", c, "RIGHT", 0, 0)
		r:Show()
		y = y + ROW_H + 2
	end
	for i = shown + 1, #side.evRows do side.evRows[i]:Hide() end
	W.SetScrollContent(side.RecScroll, y + 16)
end

local function renderFormat()
	local b = active and buffers[active]
	if b then
		local ls, le = lineSpan(b.text, cursorPos)
		local line = b.text:sub(ls + 1, le):gsub("^%s+", "")
		side.FmtLine:SetText(line ~= "" and bb(line) or col("textMuted", L["(an empty line)"]))
	else
		side.FmtLine:SetText(col("textMuted", L["Open a guide first."]))
	end
end

local HELP_TEXT
local function helpText()
	if HELP_TEXT then return HELP_TEXT end
	local a = function(s) return col("accent", s) end
	local m = function(s) return col("textMuted", s) end
	HELP_TEXT = concat({
		a(L["THE TOP OF A GUIDE"]),
		"guide yourname/guide-name", "title Elwynn Forest 1-6", "levels 1-6", "zone Elwynn Forest  " .. m(L["or zone map 1429"]),
		"faction Alliance", "category Leveling", "coords live",
		"pitch / why / pro / con  " .. m(L["notes the Guides list shows"]),
		"",
		a(L["STEPS"]),
		"step " .. L["A title"], "  tip " .. L["text shown with the step"], "  only Warrior,Paladin", "  when level<10",
		"  label hunt   " .. m("skipto hunt when turnedin 7"),
		"",
		a(L["GOALS (indented under a step)"]),
		"  accept 783   turnin 783   complete 783", "  kill 6 x10 quest 7.1", "  collect 750 x8 quest 33.1",
		"  talk 823   interact 1561   use 6948", "  goto 47.6,35.1 \"" .. L["Label"] .. "\"", "  getfp \"Goldshire\"   fly \"Stormwind\"",
		"  sethome \"Goldshire\"   hearth \"Goldshire\"", "  enter \"The Deadmines\" @42.6,71.8", "  train class   train \"Mining\" Apprentice",
		"  vendor 1250   buy 159 x5 npc 1250", "  skill Mining 75   learn 2550", "  level 6   note " .. L["text"] .. "   task \"" .. L["Equip it"] .. "\"",
		"",
		a(L["ON ANY GOAL"]),
		"@47.6,35.1  map 1436  optional  only Horde  x5  \"Name\"", "-- " .. L["a note shown with the goal"], "# " .. L["yours only, never shown"],
		"",
		a(L["BB CODES"]),
		"[quest]..[/quest] [npc] [item] [place] [spell] [warn] [good] [b]", "[color=gold]..[/color]  " .. m("#ff8800 too"), "[icon=INV_Misc_Bag_08]",
		"",
		a(L["KEYS (in the text)"]),
		"Ctrl+S " .. L["save"] .. "   Ctrl+Shift+S " .. L["save all"], "Ctrl+Z / Ctrl+Y " .. L["undo / redo"],
		"Ctrl+F " .. L["find"] .. "   F3 " .. L["find next"], "Ctrl+G " .. L["go to step"], "Ctrl+D " .. L["duplicate line"] .. "   Ctrl+Shift+K " .. L["delete line"],
		"Alt+Up / Alt+Down " .. L["move line"], "Ctrl+/ " .. L["comment"] .. "   Shift+Tab " .. L["outdent"],
		"F7 " .. L["check"] .. "   F5 " .. L["save & play"], "Shift+Alt+F " .. L["reformat"] .. "   " .. L["right-click: the text menu"], "Ctrl+N " .. L["new guide"] .. "   Ctrl+W " .. L["close tab"],
	}, "\n")
	return HELP_TEXT
end

function refreshSide()
	if not win then return end
	win.Side:SetShown(showSide)
	if not showSide then return end
	for _, t in ipairs(SIDE_HEAD) do
		local lk = side.links[t.key]
		local on = t.key == sideTab
		W.Color(lk.Label, on and "text" or "accent")
		lk.Line:SetShown(on)
	end
	for k, pg in pairs(side.pages) do
		if k == "format" or k == "help" or k == "sections" then pg:SetShown(k == sideTab) end
	end
	if sideTab == "sections" then
		SV.AccLayout(false)
		if accOpen("add") and SV.Visual then SV.Visual.RenderToolbox(side.pages.add) end
		if accOpen("outline") then renderOutline() end
		if accOpen("preview") then renderPreview() end
		if accOpen("recorder") then renderRecorder() end
	elseif sideTab == "format" then renderFormat()
	elseif sideTab == "help" then
		local w = side.HelpScroll:GetWidth()
		side.HelpScroll.Child:SetWidth(max(1, w))
		side.HelpText:SetWidth(max(40, w - 20))
		side.HelpText:SetText(helpText())
		W.SetScrollContent(side.HelpScroll, side.HelpText:GetStringHeight() + 24)
	end
end

function showSideTab(key)
	if key == "add" or key == "outline" or key == "preview" or key == "recorder" then
		if not accOpen(key) then SV.AccToggle(key, true) end
		key = "sections"
	end
	sideTab = key
	showSide = true
	SV.UIState().sideTab, SV.UIState().side = key, true
	if key == "recorder" then sessions = nil end
	if SV.Layout then SV.Layout() end
	refreshSide()
end

local FORMAT_TONES = {
	{ "quest", L["Quest"] }, { "npc", L["NPC"] }, { "item", L["Item"] }, { "place", L["Place"] },
	{ "spell", L["Spell"] }, { "skill", L["Skill"] }, { "warn", L["Warning"] }, { "good", L["Good"] },
}
local SWATCHES = { "gold", "yellow", "orange", "red", "pink", "purple", "blue", "green", "white", "grey" }

side.acc = {}
function SV.BuildAccordion(parent)
	local prev
	for _, key in ipairs(ACC) do
		local t
		for _, st in ipairs(SIDE_TABS) do if st.key == key then t = st end end
		local h = CreateFrame("Button", nil, parent)
		h:SetHeight(ACC_H)
		if prev then
			h:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, 0)
			h:SetPoint("TOPRIGHT", prev, "BOTTOMRIGHT", 0, 0)
		else
			h:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
			h:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
		end
		h.Hi = h:CreateTexture(nil, "BACKGROUND")
		h.Hi:SetAllPoints(h)
		h.Hi:SetTexture(Theme.Media("white"))
		W.Painter(h.Hi, function(tx) tx:SetVertexColor(Theme.Wash("hover")) end)
		h.Hi:SetAlpha(0.5)
		h.Chev = h:CreateTexture(nil, "ARTWORK")
		h.Chev:SetSize(12, 12)
		h.Chev:SetPoint("LEFT", h, "LEFT", 8, 0)
		W.Color(h.Chev, "textDim")
		h.Label = W.Text(h, "label", "text")
		h.Label:SetPoint("LEFT", h.Chev, "RIGHT", 6, 0)
		h.Label:SetText(t.label:upper())
		h.Rule = W.Divider(h)
		h.Rule:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
		h.Rule:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
		h:SetScript("OnClick", function() SV.AccToggle(key) end)
		h:SetScript("OnEnter", function(self) W.Tooltip(self, "ANCHOR_LEFT", t.label, { t.tip }) end)
		h:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		local body = CreateFrame("Frame", nil, parent)
		body:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, 0)
		body:SetPoint("TOPRIGHT", h, "BOTTOMRIGHT", 0, 0)
		body:SetHeight(0.01)
		if body.SetClipsChildren then body:SetClipsChildren(true) end
		body.psH = 0
		side.pages[key] = body
		side.acc[key] = { head = h, body = body }
		prev = body
	end
	local drv = CreateFrame("Frame", nil, parent)
	drv:Hide()
	drv:SetScript("OnUpdate", function(self, elapsed)
		self.t = (self.t or 0) + elapsed
		local k = min(1, self.t / 0.18)
		local e = 1 - (1 - k) * (1 - k)
		for _, key in ipairs(ACC) do
			local a = side.acc[key]
			local h = a.from + (a.to - a.from) * e
			a.body.psH = h
			a.body:SetHeight(max(0.01, h))
			a.body:SetShown(h > 0.5)
		end
		if k >= 1 then
			self:Hide()
			refreshSide()
		end
	end)
	side.accDriver = drv
	parent:SetScript("OnSizeChanged", function() SV.AccLayout(false) end)
end

function SV.AccLayout(animate)
	if not side.acc.outline then return end
	local parent = side.pages.sections
	local H = parent:GetHeight() or 0
	local open = 0
	for _, key in ipairs(ACC) do if accOpen(key) then open = open + 1 end end
	local each = open > 0 and max(40, floor((H - #ACC * ACC_H) / open)) or 0
	for _, key in ipairs(ACC) do
		local a = side.acc[key]
		local on = accOpen(key)
		a.head.Chev:SetTexture(Theme.Media(on and "chevron-down" or "chevron-right"))
		a.from, a.to = a.body.psH or 0, on and each or 0
		if not animate then
			a.body.psH = a.to
			a.body:SetHeight(max(0.01, a.to))
			a.body:SetShown(a.to > 0.5)
		end
	end
	if animate then
		side.accDriver.t = 0
		side.accDriver:Show()
	end
end

function SV.AccToggle(key, quiet)
	local db = ns.DB()
	if type(db.studioAccordion) ~= "table" then db.studioAccordion = {} end
	db.studioAccordion[key] = not accOpen(key)
	if key == "recorder" and db.studioAccordion[key] then sessions = nil end
	if not quiet then SV.AccLayout(true) end
end

local function buildSide(parent)
	side.links, side.pages = {}, {}
	local head = CreateFrame("Frame", nil, parent)
	head:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
	head:SetHeight(TABS_H)
	local hr = W.Divider(head)
	hr:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
	hr:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, 0)
	local x = 10
	for _, t in ipairs(SIDE_HEAD) do
		local lk = link(head, t.label, function() showSideTab(t.key) end, t.tip)
		lk:SetPoint("LEFT", head, "LEFT", x, 0)
		lk:HookScript("OnLeave", function(self)
			if sideTab == t.key then
				W.Color(self.Label, "text")
				self.Line:Show()
			end
		end)
		x = x + lk:GetWidth() + 12
		side.links[t.key] = lk
	end
	for _, key in ipairs({ "sections", "format", "help" }) do
		local page = CreateFrame("Frame", nil, parent)
		page:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
		page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
		page:Hide()
		side.pages[key] = page
	end
	SV.BuildAccordion(side.pages.sections)

	local p = side.pages.outline
	side.OutList = W.Scroll(p)
	side.OutList:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -4)
	side.OutList:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 4)
	side.OutEmpty = W.Text(p, "note", "textMuted")
	side.OutEmpty:SetWordWrap(true)
	side.OutEmpty:SetJustifyV("TOP")
	side.OutEmpty:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -12)
	side.OutEmpty:SetPoint("RIGHT", p, "RIGHT", -12, 0)

	p = side.pages.preview
	side.PrevScroll = W.Scroll(p)
	side.PrevScroll:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -4)
	side.PrevScroll:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 4)
	side.PrevText = W.Text(side.PrevScroll.Child, "note", "text")
	side.PrevText:SetWordWrap(true)
	side.PrevText:SetJustifyV("TOP")
	side.PrevText:SetSpacing(4)
	side.PrevText:SetPoint("TOPLEFT", side.PrevScroll.Child, "TOPLEFT", 12, -8)

	p = side.pages.recorder
	side.RecScroll = W.Scroll(p)
	side.RecScroll:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -2)
	side.RecScroll:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 4)
	local c = side.RecScroll.Child
	side.RecIntro = W.Text(c, "small", "textDim")
	side.RecIntro:SetWordWrap(true)
	side.RecIntro:SetJustifyV("TOP")
	side.RecRefresh = link(c, L["Refresh"], function() sessions = nil; renderRecorder() end, L["Read the Recorder's sessions again."])
	side.RecNone = W.Text(c, "small", "textMuted")
	side.RecNone:SetText(L["Nothing recorded yet."])
	side.RecMake = link(c, L["New guide from it"], function()
		local s = sessions and sessions[sessionAt]
		if s then A.guideFromSession(s) end
	end, L["Makes a new guide from this session (not saved until you save it)."])
	side.RecAll = link(c, L["Add all here"], function()
		local s = sessions and sessions[sessionAt]
		if s then A.addSession(s) end
	end, L["Puts the whole session in under the line your cursor is on."])

	p = side.pages.format
	local intro = W.Text(p, "small", "textDim")
	intro:SetWordWrap(true)
	intro:SetJustifyV("TOP")
	intro:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -10)
	intro:SetPoint("RIGHT", p, "RIGHT", -12, 0)
	intro:SetText(L["Puts a pair of codes at the cursor; type between them. They turn into colour in the guide window, the Guides list and this Preview."])
	local bw = floor((SIDE_W - 12 * 2 - 8) / 2)
	for i, tn in ipairs(FORMAT_TONES) do
		local b = W.Button(p, "", function() A.insertPair("[" .. tn[1] .. "]", "[/" .. tn[1] .. "]") end, { height = 26 })
		W.SetButtonText(b, bb("[" .. tn[1] .. "]" .. tn[2] .. "[/" .. tn[1] .. "]"))
		b:SetWidth(bw)
		local row, colm = floor((i - 1) / 2), (i - 1) % 2
		b:SetPoint("TOPLEFT", p, "TOPLEFT", 12 + colm * (bw + 8), -(52 + row * 32))
		b.psTip = "[" .. tn[1] .. "] ... [/" .. tn[1] .. "]"
	end
	local y = 52 + 4 * 32 + 6
	local bright = W.Button(p, "", function() A.insertPair("[b]", "[/b]") end, { height = 26 })
	W.SetButtonText(bright, bb("[b]" .. L["Bright"] .. "[/b]"))
	bright:SetWidth(bw)
	bright:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -y)
	local icon = W.Button(p, L["Icon..."], function()
		if SV.IconPicker then return SV.IconPicker.Show() end
		ask1(L["Game icon"], L["Icon file name"], "INV_Misc_Bag_08", function(name)
			local bf = need()
			if not bf then return end
			local pos = cursorPos
			apply(bf.text:sub(1, pos) .. "[icon=" .. name .. "]" .. bf.text:sub(pos + 1), pos + #name + 7)
		end, L["The name of a file in Interface\\Icons, like INV_Misc_Bag_08 or Ability_Rogue_Sprint."])
	end, { height = 26 })
	icon:SetWidth(bw)
	icon:SetPoint("LEFT", bright, "RIGHT", 8, 0)
	y = y + 40
	local sw = W.Text(p, "small", "textDim")
	sw:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -y)
	sw:SetText(L["Colours"])
	y = y + 18
	local size = floor((SIDE_W - 24 - 4 * 4) / 5)
	for i, name in ipairs(SWATCHES) do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(size, 24)
		local row, colm = floor((i - 1) / 5), (i - 1) % 5
		b:SetPoint("TOPLEFT", p, "TOPLEFT", 12 + colm * (size + 4), -(y + row * 28))
		local tx = b:CreateTexture(nil, "ARTWORK")
		tx:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
		tx:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
		tx:SetTexture(Theme.Media("white"))
		local h = S().BB_NAMED[name]
		tx:SetVertexColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1)
		Theme.Border(b, Theme.Color("border"))
		b:SetScript("OnClick", function() A.insertPair("[color=" .. name .. "]", "[/color]") end)
		b:SetScript("OnEnter", function(self) W.Tooltip(self, "ANCHOR_TOP", name, { "[color=" .. name .. "] ... [/color]" }) end)
		b:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
	end
	y = y + 2 * 28 + 10
	local strip = W.Button(p, L["Take the codes off this line"], function() A.lineOp("strip") end, { ghost = true, height = 24 })
	strip:SetPoint("TOPLEFT", p, "TOPLEFT", 6, -y)
	y = y + 34
	local lh = W.Text(p, "small", "textDim")
	lh:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -y)
	lh:SetText(L["This line shows as"])
	side.FmtLine = W.Text(p, "body", "text")
	side.FmtLine:SetWordWrap(true)
	side.FmtLine:SetJustifyV("TOP")
	side.FmtLine:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -(y + 18))
	side.FmtLine:SetPoint("RIGHT", p, "RIGHT", -12, 0)

	p = side.pages.help
	side.HelpScroll = W.Scroll(p)
	side.HelpScroll:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -4)
	side.HelpScroll:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 4)
	side.HelpText = W.Text(side.HelpScroll.Child, "mono", "text")
	side.HelpText:SetWordWrap(true)
	side.HelpText:SetJustifyV("TOP")
	side.HelpText:SetSpacing(3)
	side.HelpText:SetPoint("TOPLEFT", side.HelpScroll.Child, "TOPLEFT", 12, -8)
end

function SV.OnEdited()
	local b = active and buffers[active]
	if not (b and win) then return end
	local dirty = isDirty(active)
	if b.psWasDirty ~= dirty then
		b.psWasDirty = dirty
		refreshTabs()
		refreshExplorer()
	end
	refreshTitle()
	later("status", 0.12, refreshStatus)
	scheduleSide()
	if SV.FitEditor then SV.FitEditor() end
	if SV.PreviewTracker then SV.PreviewTracker.Schedule(0.4) end
	SV.Remember()
	later("gutter", 0.2, SV.Gutter)
	if SV.Visual then SV.Visual.OnEdited() end
end

function A.saveAsCopy()
	if SV.Locked() then return end
	local b = need()
	if not b then return end
	local k = S().NewDraft(A.copyText(b.text))
	local info = S().DraftInfo(k)
	if info then info.owner = charKey() end
	local node = { k = "file", key = k }
	local cur = fileNode(active)
	local list, i = nil, nil
	if cur then list, i = locate(cur) end
	if list then tinsert(list, i + 1, node) else local t = targetList(); t[#t + 1] = node end
	openKey(k)
	setStatus(L["Saved as a copy: the copy is open now."], "success")
end

function A.stepJump(dir)
	local b = need()
	if not b then return end
	local steps = outlineOf(b.text)
	if #steps == 0 then return setStatus(L["This guide has no steps yet."], "warning") end
	local cur = stepIndexAt(b.text, cursorPos)
	local onLine = cur > 0 and steps[cur].off == select(1, lineSpan(b.text, cursorPos))
	local to
	if dir > 0 then to = cur + 1 else to = (onLine or cur == 0) and cur - 1 or cur end
	A.gotoStep(max(1, min(#steps, to)))
end

function A.nextProblem()
	if #problems == 0 then
		local def = A.check()
		if def then return end
	end
	A.psProb = ((A.psProb or 0) % max(1, #problems)) + 1
	local pr = problems[A.psProb]
	local n = pr and tonumber(pr.text:match("(%d+)"))
	if n then A.gotoLine(n) end
	if pr then setStatus(pr.text, pr.warn and "textDim" or "warning") end
end

function A.goEdge(last)
	local b = need()
	if not b then return end
	gotoOffset(last and #b.text or 0)
end

function A.askStep()
	local b = need()
	if not b then return end
	ask1(L["Go to step"], format(L["Step number (1-%d)"], #outlineOf(b.text)), tostring(max(1, stepIndexAt(b.text, cursorPos))), function(s)
		local n = tonumber(s)
		if not n then return true end
		A.gotoStep(n)
	end)
end

function A.askLine()
	local b = need()
	if not b then return end
	ask1(L["Go to line"], format(L["Line number (1-%d)"], lineNumber(b.text, #b.text)), tostring(lineNumber(b.text, cursorPos)), function(s)
		local n = tonumber(s)
		if not n then return true end
		A.gotoLine(n)
	end)
end

function A.selectAll()
	if not editor then return end
	editor:SetFocus()
	editor:HighlightText()
	local b = active and buffers[active]
	SV.sel.a, SV.sel.b = 0, b and #b.text or 0
end

function A.copyBuiltin(id)
	if not (S().CanCopy and S().CanCopy(id)) then
		return setStatus(L["Only a guide that came with Nolvus Guides or a community guide is copied here; your own guides are already yours to edit."], "warning")
	end
	if win == nil or not win:IsShown() then SV.Show() end
	local key, report = S().CopyGuide(id)
	SV.lastCopy = report
	if not key then return setStatus(tostring(report or L["The guide could not be copied."]), "warning") end
	local list = targetList()
	list[#list + 1] = { k = "file", key = key }
	openKey(key)
	refreshAll()
	local kept = report and report.keptGoals or 0
	local msg = format(L["Copied: %d steps, %d goals. %d goals keep something the format has no words for as a # kept comment. The original is unchanged."],
		report and report.steps or 0, report and report.goals or 0, kept)
	if report and report.compiled then
		msg = msg .. " " .. L["The copy is in the Guides list under Copies."]
		setStatus(msg, "success")
	else
		problems = {}
		for _, e in ipairs((report and report.errors) or {}) do problems[#problems + 1] = { text = e } end
		refreshProblems()
		setStatus(msg .. " " .. L["It does not play yet: see Problems."], "warning")
	end
	return key, report
end
SV.CopyGuide = function(id) return A.copyBuiltin(id) end
function SV.OpenDraft(key)
	if not (key and S().Draft(key)) then return false end
	if win == nil or not win:IsShown() then SV.Show() end
	if not fileNode(key) then
		local list = targetList()
		list[#list + 1] = { k = "file", key = key }
	end
	openKey(key)
	refreshAll()
	return true
end

function A.builtinItems()
	local G = ns.Guides
	local cats, order = {}, {}
	for _, h in ipairs(G and G.List and G.List() or {}) do
		if S().IsBuiltIn(h.id) then
			local c = h.category or L["Other"]
			if not cats[c] then cats[c] = {}; order[#order + 1] = c end
			cats[c][#cats[c] + 1] = h
		end
	end
	table.sort(order, function(a, b) return tostring(L[a] or a) < tostring(L[b] or b) end)
	local items = {}
	for _, c in ipairs(order) do
		local list = cats[c]
		table.sort(list, function(a, b) return tostring(a.title or a.id) < tostring(b.title or b.id) end)
		local sub = {}
		for _, h in ipairs(list) do
			local range = h.minLevel and (" (" .. h.minLevel .. (h.maxLevel and h.maxLevel ~= h.minLevel and ("-" .. h.maxLevel) or "") .. ")") or ""
			sub[#sub + 1] = { text = tostring(h.title or h.id) .. range, tip = L["Makes a copy of your own to edit; the original stays as it is."], onClick = function() A.copyBuiltin(h.id) end }
		end
		items[#items + 1] = { text = L[c] or c, sub = sub }
	end
	if #items == 0 then items[1] = { text = L["No guides loaded"], disabled = true } end
	return items
end

function A.openExample()
	openKey(S().EXAMPLE_KEY)
	setStatus(L["Example Quest: a whole level 1-2 guide to read. It is read-only and its ids are placeholders."], "textDim")
end

function A.toggle(what)
	if what == "explorer" then showExplorer = not showExplorer
	elseif what == "side" then showSide = not showSide
	elseif what == "problems" then win.psProblems = win.psProblems == false end
	local u = SV.UIState()
	u.explorer, u.side, u.problems = showExplorer, showSide, win.psProblems ~= false
	SV.Layout()
	refreshAll()
	if what == "problems" then refreshProblems() end
end

function A.about()
	ask({ title = L["Nolvus Studio Writer"], ok = L["Close"],
		text = L["Write guides in the Nolvus guide format, check them, and play them in the guide window. Save (Ctrl+S) keeps a guide for every character; the project (folders, open tabs) is this character's. Unsaved changes are gone after a logout or /reload, like in a code editor.\n\nFile, Export, Plugin file gives the text of a file for Interface\\AddOns\\Nolvus_Guides\\StudioPlugins: the game cannot write files itself, so save that text there yourself and list it in StudioPlugins\\Plugins.xml."],
		onOK = function() end })
end

---------------------------------------------------------------------------
-- The menus
---------------------------------------------------------------------------

function A.reformat()
	local b = need()
	if not b then return end
	local new = S().Format(b.text)
	if new == b.text then return setStatus(L["Already in the guide layout."], "textDim") end
	local ln = lineNumber(b.text, cursorPos)
	apply(new, lineOffset(new, ln))
	setStatus(L["Reformatted: header in order, steps at the left, goals two spaces in. Ctrl+Z undoes it."], "success")
end

local CODE_FONT = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Fonts\\FiraMono-Medium.ttf"
SV.FONTS = {
	{ value = "firamono", text = "Fira Mono (monospace)", file = "FiraMono-Medium.ttf" },
	{ value = "firasans", text = "Fira Sans", file = "FiraSans-Regular.ttf" },
	{ value = "inter", text = "Inter", file = "Inter-Regular.ttf" },
	{ value = "opensans", text = "Open Sans", file = "OpenSans-Regular.ttf" },
	{ value = "game", text = "The game's font" },
}
SV.PREF_DEFAULTS = { font = "firamono", size = 12, lineNumbers = true, lineHighlight = true, restore = true, visualDefault = true }
function SV.Pref(k)
	local db = ns.DB()
	local pr = type(db.studioPrefs) == "table" and db.studioPrefs or nil
	local v = pr and pr[k]
	if v == nil then return SV.PREF_DEFAULTS[k] end
	return v
end
function SV.SetPrefs(t)
	local db = ns.DB()
	if type(db.studioPrefs) ~= "table" then db.studioPrefs = {} end
	for k, v in pairs(t) do db.studioPrefs[k] = v end
	SV.CodeFont()
	if SV.ApplyPrefs then SV.ApplyPrefs() end
end

function SV.CodeFont()
	local fo = SV.psCodeFont or CreateFont("NolvusStudioCodeFont")
	SV.psCodeFont = fo
	local size = floor((tonumber(SV.Pref("size")) or 12) * ((Theme.TextScale and Theme.TextScale()) or 1) + 0.5)
	local file = CODE_FONT
	for _, f in ipairs(SV.FONTS) do
		if f.value == SV.Pref("font") then
			file = f.file and ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Fonts\\" .. f.file) or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
		end
	end
	local ok, set = pcall(fo.SetFont, fo, file, size, "")
	if not ok or set == false or not fo:GetFont() then
		fo:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "")
	end
	fo:SetShadowOffset(1, -1)
	fo:SetShadowColor(0, 0, 0, 0.5)
	return fo
end
if Theme.OnChanged then Theme.OnChanged(function() if SV.psCodeFont then SV.CodeFont() end end) end

local M = {}

function M.questItems(fn, byIdVerb)
	local items = {}
	for _, q in ipairs(S().LogQuests()) do
		items[#items + 1] = { text = col("quest", esc(q.title or ("#" .. q.id))), onClick = function() fn(q) end }
	end
	if #items == 0 then items[1] = { text = L["Your quest log is empty"], disabled = true } end
	if byIdVerb then
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = L["By quest id..."], onClick = function() T.QuestById(byIdVerb) end }
	end
	return items
end

function M.verbQuests(verb)
	return function() return M.questItems(function(q) T.Quest(verb, q) end, verb) end
end

function M.objectiveItems()
	local items = {}
	for _, q in ipairs(S().LogQuests()) do
		local objs = {}
		for oi, o in ipairs(q.objectives or {}) do
			objs[#objs + 1] = { text = esc(o.text or ("#" .. oi)), onClick = function() T.Objective(q, oi, o) end,
				tip = L["The Codex fills in the NPC, item or object; else your target, else the objective's name."] }
		end
		if #objs == 0 then objs[1] = { text = L["Complete the quest"], onClick = function() T.Quest("complete", q) end } end
		items[#items + 1] = { text = col("quest", esc(q.title or ("#" .. q.id))), sub = objs }
	end
	if #items == 0 then items[1] = { text = L["Your quest log is empty"], disabled = true } end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = L["Kill my target..."], onClick = T.KillTarget }
	items[#items + 1] = { text = L["Collect an item..."], onClick = function() T.Item("collect") end }
	items[#items + 1] = { text = L["Use an item..."], onClick = function() T.Item("use") end }
	items[#items + 1] = { text = L["Use an object..."], onClick = T.Interact }
	return items
end

function M.targetItems()
	return {
		{ text = L["Kill my target..."], onClick = T.KillTarget },
		{ text = L["Talk to my target"], onClick = T.Talk },
		{ text = L["Sell and repair at my target"], onClick = T.Vendor },
		{ text = L["Train at my target"], onClick = T.TrainAt },
		{ text = L["Buy from my target..."], onClick = function() T.Item("buy") end },
	}
end

function M.travelItems()
	return {
		{ text = L["Go to where I stand"], onClick = function() T.GotoHere(false) end },
		{ text = L["Go to where I stand, with a label..."], onClick = function() T.GotoHere(true) end },
		{ text = L["Waypoint at x,y..."], onClick = T.Waypoint },
		{ text = L["Explore this place..."], onClick = T.Explore },
		{ separator = true },
		{ text = L["Get the flight path here..."], onClick = T.GetFP },
		{ text = L["Fly to..."], onClick = T.Fly },
		{ text = L["Make this inn your home..."], onClick = T.SetHome },
		{ text = L["Hearth..."], onClick = T.Hearth },
		{ text = L["Die and run back..."], onClick = T.Die },
		{ text = L["Enter a dungeon here..."], onClick = T.Enter },
	}
end

function M.profItems()
	local train = {}
	for _, p in ipairs(PROFESSIONS) do train[#train + 1] = { text = L[p], onClick = function() T.TrainProfession(p) end } end
	return {
		{ text = L["Train a profession"], sub = train },
		{ text = L["Train my class skills"], onClick = T.TrainClass },
		{ text = L["Reach a skill level..."], onClick = T.Skill },
		{ text = L["Learn a spell or recipe..."], onClick = function() T.Spell("learn") end },
		{ text = L["Craft..."], onClick = function() T.Spell("craft") end },
	}
end

function M.conditionItems()
	return {
		{ text = L["Only my class"], onClick = T.OnlyClass },
		{ text = L["Only my race"], onClick = T.OnlyRace },
		{ text = L["Only my faction"], onClick = T.OnlyFaction },
		{ text = L["Only below a level..."], onClick = T.WhenLevel },
		{ text = L["Only while on a quest"], sub = function() return M.questItems(T.WhenOnQuest) end },
		{ separator = true },
		{ text = L["Label this step..."], onClick = T.Label },
		{ text = L["Skip to a label when..."], onClick = T.SkipTo },
	}
end

function M.noteItems()
	return {
		{ text = L["Tip..."], onClick = T.Tip },
		{ text = L["Warning..."], onClick = T.Warn },
		{ text = L["Note goal..."], onClick = T.Note },
		{ text = L["Task to tick off..."], onClick = T.Task },
		{ text = L["Author comment..."], onClick = T.Comment },
	}
end

function M.formatItems()
	local items = {}
	for _, tn in ipairs(FORMAT_TONES) do
		local t = tn[1]
		items[#items + 1] = { text = bb("[" .. t .. "]" .. tn[2] .. "[/" .. t .. "]"), key = "[" .. t .. "]", onClick = function() A.insertPair("[" .. t .. "]", "[/" .. t .. "]") end }
	end
	items[#items + 1] = { text = bb("[b]" .. L["Bright"] .. "[/b]"), key = "[b]", onClick = function() A.insertPair("[b]", "[/b]") end }
	local colours = {}
	for _, name in ipairs(SWATCHES) do
		colours[#colours + 1] = { text = "|cff" .. S().BB_NAMED[name] .. name .. "|r", onClick = function() A.insertPair("[color=" .. name .. "]", "[/color]") end }
	end
	items[#items + 1] = { text = L["Colour"], sub = colours }
	items[#items + 1] = { text = L["Game icon..."], onClick = function() if SV.IconPicker then SV.IconPicker.Show() else showSideTab("format") end end }
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = L["Take the codes off this line"], onClick = function() A.lineOp("strip") end }
	return items
end

function M.lineItems()
	return {
		{ text = L["Duplicate line"], key = "Ctrl+D", onClick = function() A.lineOp("dup") end },
		{ text = L["Delete line"], key = "Ctrl+Shift+K", onClick = function() A.lineOp("del") end },
		{ text = L["Move line up"], key = "Alt+Up", onClick = function() A.lineOp("up") end },
		{ text = L["Move line down"], key = "Alt+Down", onClick = function() A.lineOp("down") end },
		{ text = L["Indent"], key = "Tab", onClick = function() A.lineOp("indent") end },
		{ text = L["Outdent"], key = "Shift+Tab", onClick = function() A.lineOp("outdent") end },
		{ text = L["Comment / uncomment"], key = "Ctrl+/", onClick = function() A.lineOp("comment") end },
		{ text = L["Optional goal on / off"], onClick = function() A.lineOp("optional") end },
		{ text = L["Take the BB codes off"], onClick = function() A.lineOp("strip") end },
	}
end

local PV = { rows = {}, ticks = {} }
SV.PreviewTracker = PV

PV.WHO = {
	accept = true, turnin = true, talk = true, train = true, vendor = true, sethome = true,
	getfp = true, learn = true, buy = true, interact = true,
}

local function pvName(kind, id)
	local N = ns.Names
	local f = N and N[kind]
	if type(f) ~= "function" or id == nil then return nil end
	local ok, v = pcall(f, id)
	return ok and v or nil
end

local function pvQuest(g)
	if not g.quest then return nil end
	return pvName("Quest", g.quest) or g.title or (L["Quest"] .. " " .. g.quest)
end

local function pvFmt(pat, v) return v and L[pat]:format(v) or nil end

function PV.describe(g)
	local t = g.t
	local npcName = pvName("Npc", g.npc) or g.npcName
	if t == "accept" then
		return L["Accept"], pvQuest(g), "quest", pvFmt("from %s", npcName or pvName("Object", g.object) or g.objName or pvName("Item", g.item) or g.itemName)
	elseif t == "turnin" then
		return L["Turn in"], pvQuest(g), "quest", pvFmt("at %s", npcName or pvName("Object", g.object) or g.objName)
	elseif t == "complete" then return L["Complete"], pvQuest(g), "quest", nil
	elseif t == "abandon" then return L["Abandon"], pvQuest(g), "quest", nil
	elseif t == "wait" then return L["Wait"], g.text or L["%d seconds"]:format(tonumber(g.seconds) or 0), "text", nil
	elseif t == "destroy" then return L["Destroy"], pvName("Item", g.item) or g.itemName, "item", nil
	elseif t == "kill" then
		return g.tame and L["Tame"] or L["Kill"], pvName("Npc", g.npc) or g.target, "npc", g.quest and pvFmt("for %s", pvQuest(g)) or nil
	elseif t == "collect" then
		local item = pvName("Item", g.item) or g.itemName
		if g.quest then return L["Collect"], item, "item", pvFmt("for %s", pvQuest(g)) end
		return L["Collect"], item, "item", pvFmt("from %s", npcName)
	elseif t == "goto" or t == "explore" then
		local verb = t == "goto" and L["Go to"] or L["Explore"]
		if g.text then return verb, g.text, t == "goto" and "place" or "area", nil end
		return verb, ("%.1f, %.1f"):format(g.x or 0, g.y or 0), t == "goto" and "place" or "area", nil
	elseif t == "talk" then return L["Talk to"], npcName, "npc", g.quest and pvFmt("for %s", pvQuest(g)) or nil
	elseif t == "interact" then return L["Click"], pvName("Object", g.object) or g.objName, "object", g.quest and pvFmt("for %s", pvQuest(g)) or nil
	elseif t == "use" then return L["Use"], pvName("Item", g.item) or g.itemName, "item", g.quest and pvFmt("for %s", pvQuest(g)) or nil
	elseif t == "sethome" then
		if g.location then return L["Set your home to"], g.location, "place", pvFmt("at %s", npcName) end
		return L["Set your home at"], npcName or L["the nearest inn"], npcName and "npc" or "text", nil
	elseif t == "hearth" then return L["Hearth to"], g.location, "place", nil
	elseif t == "die" then return L["Die and resurrect at"], g.location, "place", nil
	elseif t == "enter" then return L["Go to"], g.location, "place", nil
	elseif t == "getfp" then return L["Get the flight path at"], pvName("Taxi", g.node) or g.location, "place", pvFmt("from %s", npcName)
	elseif t == "fly" then return L["Fly to"], pvName("Taxi", g.node) or g.location, "place", nil
	elseif t == "train" then
		if g.profName then return L["Train"], g.profName, "skill", pvFmt("at %s", npcName) end
		if npcName then return L["Train at"], npcName, "npc", nil end
		return L["Train at"], L["your trainer"], "text", nil
	elseif t == "buy" then return L["Buy"], pvName("Item", g.item) or g.itemName, "item", pvFmt("from %s", npcName)
	elseif t == "vendor" then
		if npcName then return L["Sell and repair at"], npcName, "npc", nil end
		return L["Sell and repair at"], L["a vendor"], "text", nil
	elseif t == "level" then return L["Reach level"], tostring(g.level), "level", nil
	elseif t == "skill" then return L["Raise"], g.profName or tostring(g.skill), "skill", pvFmt("to %d", g.level)
	elseif t == "cast" then return L["Cast"], pvName("Spell", g.spell) or g.spellName, "spell", nil
	elseif t == "learn" then return L["Learn"], pvName("Spell", g.spell) or g.spellName, "spell", pvFmt("from %s", npcName)
	elseif t == "craft" then return L["Craft"], pvName("Spell", g.spell) or g.spellName, "spell", nil
	elseif t == "rep" then return L["Reputation"], pvName("Faction", g.faction) or g.factionName, "faction", nil
	elseif t == "achieve" then return L["Complete"], g.achievementName, "achievement", nil
	elseif t == "money" then return L["Have at least"], ns.MoneyText and ns.MoneyText(g.money or 0) or tostring(g.money or 0), "text", nil
	end
	return "", g.text or "", "text", nil
end

local function pvTracks(g)
	return (g.quest and g.oi) or g.t == "buy" or (g.t == "collect" and not g.quest)
end

function PV.goal(s, gi, g, current)
	local verb, subject, kind, detail = PV.describe(g)
	local done = PV.ticks[s .. ":" .. gi] and true or false
	local text
	if g.text and g.t ~= "goto" and g.t ~= "explore" then text = g.text
	elseif verb == "" then text = subject
	elseif g.t == "skill" then text = verb .. " " .. tostring(subject) .. " " .. (detail or "")
	elseif g.count and g.count > 1 and not pvTracks(g) then text = verb .. " " .. g.count .. " " .. tostring(subject)
	else text = verb .. " " .. tostring(subject) end
	local src = g.from and { name = g.from, kind = g.fromKind or "npc" } or nil
	if g.t == "collect" and subject and src and g.from ~= g.itemName then
		src.inText = true
		text = L["Collect %s from %s"]:format(subject, src.name)
	end
	local count = tonumber(g.count)
	return {
		index = gi, t = g.t,
		status = done and "done" or (current and "active" or "pending"),
		text = bb(text), verb = verb, subject = bb(subject), subjectKind = kind, detail = detail,
		progress = (count and count > 1 and pvTracks(g)) and { cur = done and count or 0, max = count, kind = "count" } or nil,
		tickable = g.t ~= "note", ticked = done or nil, optional = g.optional and true or false,
		note = g.note and bb(g.note) or nil, source = src,
		map = g.map, x = g.x, y = g.y, quest = g.quest, oi = g.oi, npc = g.npc, npcName = g.npcName, item = g.item,
	}
end

function PV.view(def, s)
	local st = def.steps[s]
	if not st then return nil end
	local v = { index = s, title = bb(st.title), note = st.note and bb(st.note) or nil, goals = {}, groups = {} }
	local cur
	for gi, g in ipairs(st.goals or {}) do
		local kind, id, name = "here", nil, nil
		if PV.WHO[g.t] then
			if g.npc or g.npcName then
				kind, id, name = "npc", g.npc or g.npcName, pvName("Npc", g.npc) or g.npcName
			elseif (g.object or g.objName) and not (g.t == "interact" and g.quest) then
				kind, id, name = "object", g.object or g.objName, pvName("Object", g.object) or g.objName
			end
		end
		if not cur or cur.kind ~= kind or cur.id ~= id then
			cur = { index = #v.groups + 1, kind = kind, id = id, name = name and bb(name) or nil, goals = {} }
			v.groups[cur.index] = cur
		end
		cur.goals[#cur.goals + 1] = gi
		if not cur.map and g.map and g.x then cur.map, cur.x, cur.y = g.map, g.x, g.y end
	end
	for _, grp in ipairs(v.groups) do
		local pending = 0
		for _, gi in ipairs(grp.goals) do
			local g = st.goals[gi]
			if g.t ~= "note" and not g.optional and not PV.ticks[s .. ":" .. gi] then pending = pending + 1 end
		end
		grp.pending, grp.done = pending, pending == 0
		if not v.focus and pending > 0 then v.focus = grp.index end
	end
	for gi, g in ipairs(st.goals or {}) do
		local grp
		for _, gr in ipairs(v.groups) do
			for _, k in ipairs(gr.goals) do if k == gi then grp = gr.index end end
		end
		v.goals[gi] = PV.goal(s, gi, g, grp == v.focus)
		v.goals[gi].group = grp
	end
	return v
end

local function pvT(parent, role, color)
	local fs = W.Text(parent, role, color)
	fs:SetJustifyH("LEFT")
	return fs
end

local function pvDrag(f)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() PV.frame:StartMoving() end)
	f:SetScript("OnDragStop", function()
		local F = PV.frame
		F:StopMovingOrSizing()
		local x, y = F:GetLeft(), F:GetTop()
		if x and y then ns.DB().studioPreview = { x = floor(x + 0.5), y = floor(y + 0.5) } end
	end)
end

function PV.build()
	local M_ = {
		PAD = Theme.Metric("guidePad", 14), TAB_H = Theme.Metric("guideTabs", 28), NAV_H = Theme.Metric("guideNav", 34),
		PROG_H = Theme.Metric("guideFoot", 26), ROW = Theme.Metric("guideRow", 24), ROW_PAD = Theme.Metric("guideRowPad", 0),
		ICON = 15,
	}
	M_.TEXT_X = M_.PAD + M_.ICON + Theme.Metric("guideIconGap", 10)
	PV.m = M_
	local F = CreateFrame("Frame", "NolvusStudioPreview", UIParent)
	PV.frame = F
	F:SetFrameStrata("HIGH")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:SetMovable(true)
	F:EnableMouse(true)
	F:SetSize(ns.Get("ui.width") or 340, 200)
	Theme.Skin(F, "window")
	PV.band = Theme.Band(F, "BACKGROUND", -5)
	PV.band:SetPoint("TOPLEFT", F, "TOPLEFT", 1, -1)
	PV.band:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -1)
	local strip = CreateFrame("Frame", nil, F)
	strip:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
	strip:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
	strip:SetHeight(M_.TAB_H)
	pvDrag(strip)
	strip.Rule = W.Divider(strip)
	strip.Rule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
	strip.Rule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	strip.Close = W.IconButton(strip, "close", 22, L["Close the preview"], function() PV.Hide() end, 11)
	strip.Close:SetPoint("RIGHT", strip, "RIGHT", -6, 0)
	strip.Label = pvT(strip, "small", "accent")
	strip.Label:SetPoint("LEFT", strip, "LEFT", M_.PAD, 0)
	strip.Label:SetPoint("RIGHT", strip.Close, "LEFT", -6, 0)
	strip.Label:SetWordWrap(false)
	F.psStrip = strip
	PV.strip = strip
	local nav = CreateFrame("Frame", nil, F)
	nav:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
	nav:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 0)
	nav:SetHeight(M_.NAV_H)
	pvDrag(nav)
	nav.Rule = W.Divider(nav)
	nav.Rule:SetPoint("BOTTOMLEFT", nav, "BOTTOMLEFT", 0, 0)
	nav.Rule:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	nav.Prev = W.IconButton(nav, "chevron-left", 24, L["Previous step"], function() A.stepJump(-1) end)
	nav.Prev:SetPoint("LEFT", nav, "LEFT", M_.PAD - 6, 0)
	nav.Count = pvT(nav, "number", "text")
	nav.Count:SetJustifyH("CENTER")
	nav.Count:SetWidth(52)
	nav.Count:SetPoint("LEFT", nav.Prev, "RIGHT", 0, 0)
	nav.Next = W.IconButton(nav, "chevron-right", 24, L["Next step"], function() A.stepJump(1) end)
	nav.Next:SetPoint("LEFT", nav.Count, "RIGHT", 0, 0)
	nav.Reset = W.IconButton(nav, "reload", 22, L["Clear the preview's ticks"], function()
		PV.ticks = {}
		PV.Render()
	end, 11)
	nav.Reset:SetPoint("RIGHT", nav, "RIGHT", -8, 0)
	nav.Title = pvT(nav, "small", "textDim")
	nav.Title:SetWordWrap(false)
	nav.Title:SetPoint("LEFT", nav.Next, "RIGHT", 6, 0)
	nav.Title:SetPoint("RIGHT", nav.Reset, "LEFT", -6, 0)
	PV.nav = nav
	local body = CreateFrame("Frame", nil, F)
	body:SetPoint("TOPLEFT", nav, "BOTTOMLEFT", 0, 0)
	body:SetPoint("TOPRIGHT", nav, "BOTTOMRIGHT", 0, 0)
	body:SetHeight(1)
	PV.body = body
	local person = CreateFrame("Frame", nil, body)
	person.Icon = person:CreateTexture(nil, "ARTWORK")
	person.Icon:SetSize(M_.ICON + 1, M_.ICON + 1)
	person.Icon:SetPoint("TOPLEFT", person, "TOPLEFT", M_.PAD - 1, -11)
	person.Name = pvT(person, "name", "personName")
	person.Name:SetPoint("TOPLEFT", person, "TOPLEFT", M_.TEXT_X, -10)
	person.Name:SetWordWrap(true)
	person.Rule = person:CreateTexture(nil, "ARTWORK")
	person.Rule:SetTexture(Theme.Media("white"))
	person.Rule:SetHeight(1)
	person.Rule:SetPoint("BOTTOMLEFT", person, "BOTTOMLEFT", M_.PAD, 0)
	person.Rule:SetPoint("BOTTOMRIGHT", person, "BOTTOMRIGHT", -M_.PAD, 0)
	W.Color(person.Rule, "separator")
	PV.person = person
	PV.tip = pvT(body, "small", "textDim")
	PV.tip:SetWordWrap(true)
	PV.after = pvT(body, "small", "textDim")
	PV.after:SetWordWrap(true)
	PV.msg = pvT(body, "small", "textDim")
	PV.msg:SetWordWrap(true)
	local foot = CreateFrame("Frame", nil, F)
	foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(M_.PROG_H)
	pvDrag(foot)
	foot.Line = W.ProgressLine(foot, 3)
	foot.Line:SetPoint("LEFT", foot, "LEFT", M_.PAD, 0)
	foot.Pct = pvT(foot, "number", "textDim")
	foot.Pct:SetJustifyH("RIGHT")
	foot.Pct:SetWidth(40)
	foot.Pct:SetPoint("RIGHT", foot, "RIGHT", -M_.PAD, 0)
	PV.foot = foot
	if ns.CloseOnEscape then ns.CloseOnEscape("NolvusStudioPreview") end
	F:Hide()
	if Theme.OnChanged then Theme.OnChanged(function() if F:IsShown() then PV.Render() end end) end
end

function PV.row(i)
	local r = PV.rows[i]
	if r then return r end
	local M_ = PV.m
	r = CreateFrame("Frame", nil, PV.body)
	r.Icon = r:CreateTexture(nil, "ARTWORK")
	r.Icon:SetSize(M_.ICON, M_.ICON)
	r.Icon:SetPoint("CENTER", r, "TOPLEFT", M_.PAD + M_.ICON / 2, -12 - M_.ROW_PAD)
	r.Text = pvT(r, "goal", "text")
	r.Text:SetWordWrap(true)
	r.Text:SetJustifyV("TOP")
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", M_.TEXT_X, -4 - M_.ROW_PAD)
	r.Sub = pvT(r, "small", "textMuted")
	r.Sub:SetWordWrap(true)
	r.Sub:SetJustifyV("TOP")
	r.Sub:SetPoint("TOPLEFT", r.Text, "BOTTOMLEFT", 0, -2)
	r.Check = W.Checkbox(r, function(c)
		local k = r.psKey
		if k then PV.ticks[k] = not PV.ticks[k] or nil end
		PV.Render()
	end)
	r.Check:SetPoint("TOPRIGHT", r, "TOPRIGHT", -M_.PAD + 2, -3 - M_.ROW_PAD)
	r.Check:SetScript("OnEnter", function(c)
		W.Tooltip(c, "ANCHOR_TOP", L["Tick it done"], { L["In the preview only: the focus moves on like the guide window's."] })
	end)
	r.Check:SetScript("OnLeave", function(c) W.HideTooltip(c) end)
	PV.rows[i] = r
	return r
end

local function pvGroupVerb(kind) return kind == "npc" and "talk" or (kind == "object" and "interact" or "goto") end

function PV.Render()
	local F = PV.frame
	if not (F and F:IsShown()) then return end
	local M_ = PV.m
	local width = F:GetWidth()
	local compact = ns.Get("ui.compact") and true or false
	local b = active and buffers[active]
	local y = 0
	local n = 0
	PV.person:Hide()
	PV.tip:Hide()
	PV.after:Hide()
	PV.msg:Hide()
	local textW = width - M_.TEXT_X - M_.PAD - 22
	local function stackText(fs, text, color, x)
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", PV.body, "TOPLEFT", x or M_.PAD, -y - 6)
		fs:SetWidth(width - (x or M_.PAD) - M_.PAD)
		fs:SetText(text)
		W.Color(fs, color)
		fs:Show()
		y = y + fs:GetStringHeight() + 10
	end
	local def, errors
	if b then def, errors = S().Compile(b.text) end
	PV.strip.Label:SetText(L["PREVIEW"] .. (def and def.title and ("  \194\183  " .. bb(def.title)) or ""))
	local s = b and max(1, stepIndexAt(b.text, cursorPos)) or 0
	local v = def and PV.view(def, s)
	local total = def and #def.steps or 0
	PV.nav.Count:SetText(def and total > 0 and format("%d / %d", min(s, total), total) or "-")
	PV.nav.Title:SetText(v and v.title or "")
	if not b then
		stackText(PV.msg, L["Open a guide in the Studio to preview it."], "textDim")
	elseif not def then
		local out = { col("warning", L["It does not compile yet:"]) }
		for i = 1, min(6, #(errors or {})) do out[#out + 1] = col("textDim", BULLET .. " " .. tostring(errors[i])) end
		stackText(PV.msg, concat(out, "\n"), "text")
	elseif not v then
		stackText(PV.msg, L["This guide has no steps yet."], "textDim")
	else
		local groups, focus = v.groups, v.focus
		local shown = focus and groups[focus] or nil
		local person = PV.person
		local head = shown or { kind = "here", goals = {} }
		person.Icon:SetTexture(Theme.VerbIcon(pvGroupVerb(head.kind)))
		W.Color(person.Icon, "textDim")
		person.Name:SetWidth(width - M_.TEXT_X - M_.PAD)
		person.Name:SetText(shown and UI.GroupName(v, shown) or (v.title or ""))
		W.Color(person.Name, head.kind == "here" and "text" or (head.kind == "object" and "object" or "npc"))
		person:ClearAllPoints()
		person:SetPoint("TOPLEFT", PV.body, "TOPLEFT", 0, -y)
		person:SetWidth(width)
		local ph = max(36, person.Name:GetStringHeight() + 20)
		person:SetHeight(ph)
		person:Show()
		y = y + ph + 4
		local list = {}
		if shown then
			for _, gi in ipairs(shown.goals) do list[#list + 1] = gi end
		else
			for gi = 1, #v.goals do list[#list + 1] = gi end
		end
		local lit = false
		for _, gi in ipairs(list) do
			local goal = v.goals[gi]
			n = n + 1
			local r = PV.row(n)
			r.psKey = s .. ":" .. gi
			local done = goal.status == "done"
			local current = not lit and not done and goal.t ~= "note"
			if current then lit = true end
			r.Icon:SetTexture(done and Theme.Media("check") or Theme.VerbIcon(goal.t))
			local gold = Theme.GameSkin and Theme.GameSkin() and (goal.t == "accept" or goal.t == "turnin")
			W.Color(r.Icon, done and "success" or ((current or gold) and "accent" or "textDim"))
			if Theme.KitRowLit then Theme.KitRowLit(r, current, nil, Theme.Metric("guideLitInset", 4)) end
			r.Text:SetWidth(textW)
			r.Text:SetText(UI.GoalLine(goal))
			W.Color(r.Text, done and "textMuted" or "text")
			local ok, sub = pcall(UI.GoalSubline, goal, nil, true, true, true)
			if not ok then sub = goal.note end
			r.Sub:SetWidth(textW)
			r.Sub:SetText(sub or "")
			r.Sub:SetShown(sub ~= nil and sub ~= "")
			r.Check:SetShown(goal.tickable and true or false)
			r.Check:SetChecked(done)
			local h = max(M_.ROW, r.Text:GetStringHeight() + 8 + (r.Sub:IsShown() and (r.Sub:GetStringHeight() + 2) or 0)) + M_.ROW_PAD * 2
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", PV.body, "TOPLEFT", 0, -y)
			r:SetSize(width, h)
			r:Show()
			y = y + h
		end
		y = y + 4
		if v.note and v.note ~= "" and ns.Get("ui.showNotes") and not compact then
			stackText(PV.tip, v.note, "textDim")
		end
		if not compact then
			local name, kind
			for gi = (focus or #groups) + 1, #groups do
				local g = groups[gi]
				if not g.done and g.kind ~= "here" then name, kind = UI.GroupName(v, g), g.kind break end
			end
			if not name then
				local nv = PV.view(def, s + 1)
				local g = nv and nv.groups[nv.focus or 1]
				if g then name, kind = UI.GroupName(nv, g), g.kind end
			end
			if name and name ~= "" then
				local h = Theme.Hex(kind == "npc" and "npc" or (kind == "object" and "object" or "textDim"))
				stackText(PV.after, L["Then:"] .. " |c" .. h .. name .. "|r", "textDim")
			end
		end
	end
	for i = n + 1, #PV.rows do PV.rows[i]:Hide() end
	PV.body:SetHeight(max(1, y))
	local frac = total > 0 and (min(s, total) - 1) / total or 0
	if v and not v.focus then frac = min(s, total) / total end
	PV.foot.Line:SetWidth(max(1, width - M_.PAD * 2 - 44))
	W.SetProgress(PV.foot.Line, frac)
	PV.foot.Pct:SetText(floor(frac * 100 + 0.5) .. "%")
	F:SetHeight(min(UIParent:GetHeight() - 40, M_.TAB_H + M_.NAV_H + y + M_.PROG_H + 6))
	if Theme.BandCoords then
		PV.band:SetHeight(M_.TAB_H + M_.NAV_H)
		PV.band:SetTexCoord(Theme.BandCoords(width - 2, M_.TAB_H + M_.NAV_H, 30))
	end
end

function PV.Schedule(secs) if PV.frame and PV.frame:IsShown() then later("preview", secs or 0.35, PV.Render) end end

function PV.place()
	local F = PV.frame
	local g = ns.DB().studioPreview
	F:ClearAllPoints()
	if type(g) == "table" and g.x then
		F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", g.x, g.y)
	elseif win and win:GetRight() and win:GetRight() + F:GetWidth() + 12 <= UIParent:GetWidth() then
		F:SetPoint("TOPLEFT", win, "TOPRIGHT", 10, 0)
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -80)
	end
end

function PV.Show()
	if not PV.frame then PV.build() end
	PV.frame:SetWidth(ns.Get("ui.width") or 340)
	PV.place()
	PV.frame:Show()
	PV.frame:Raise()
	PV.Render()
end

function PV.Hide() if PV.frame then PV.frame:Hide() end end
function PV.Toggle() if PV.frame and PV.frame:IsShown() then PV.Hide() else PV.Show() end end
function PV.IsShown() return PV.frame and PV.frame:IsShown() or false end
function A.previewTracker() PV.Toggle() end

function SV.ReadOnly()
	local b = active and buffers[active]
	return b and b.readonly and true or false
end

function M.editorItems()
	local b = active and buffers[active]
	return {
		{ text = L["Undo"], key = "Ctrl+Z", disabled = not (b and #b.undo > 0), onClick = A.undo },
		{ text = L["Redo"], key = "Ctrl+Y", disabled = not (b and #b.redo > 0), onClick = A.redo },
		{ separator = true },
		{ text = L["Select all"], key = "Ctrl+A", onClick = A.selectAll },
		{ text = L["Delete selection"], disabled = SV.Selection() == nil, onClick = A.deleteSelection },
		{ text = L["Wrap the selection in"], disabled = SV.Selection() == nil, sub = M.formatItems },
		{ text = L["Icon..."], onClick = function() if SV.IconPicker then SV.IconPicker.Show() end end },
		{ separator = true },
		{ text = L["Indent"], key = "Tab", onClick = function() A.lineOp("indent") end },
		{ text = L["Outdent"], key = "Shift+Tab", onClick = function() A.lineOp("outdent") end },
		{ text = L["Duplicate line"], key = "Ctrl+D", onClick = function() A.lineOp("dup") end },
		{ text = L["Delete line"], key = "Ctrl+Shift+K", onClick = function() A.lineOp("del") end },
		{ text = L["Comment / uncomment"], key = "Ctrl+/", onClick = function() A.lineOp("comment") end },
		{ separator = true },
		{ text = L["Reformat"], key = "Shift+Alt+F", onClick = A.reformat },
		{ text = L["Find..."], key = "Ctrl+F", onClick = A.showFind },
		{ separator = true },
		{ text = L["Format (BB codes)"], sub = M.formatItems },
		{ text = L["Insert"], sub = M.BAR[3][2] },
		{ text = L["Notes for the Guides list..."], disabled = not b, onClick = A.guideNotes },
		{ text = L["Guide properties..."], disabled = not b, onClick = A.properties },
		{ separator = true },
		{ text = L["Check"], key = "F7", onClick = A.check },
		{ text = L["Save"], key = "Ctrl+S", disabled = not b or b.readonly, onClick = A.saveActive },
		{ text = L["Preview tracker"], checked = PV.IsShown(), onClick = A.previewTracker },
	}
end

function SV.ContextMenu()
	if not (win and active) then return end
	local t = GetTime and GetTime() or 0
	if SV.psMenuAt and t - SV.psMenuAt < 0.15 then return end
	SV.psMenuAt = t
	local lo, hi = SV.Selection()
	if lo and editor then
		editor:SetFocus()
		editor:HighlightText(lo, hi)
	end
	local a = Menu.cursorAnchor
	if not a then
		a = CreateFrame("Frame", nil, UIParent)
		a:SetSize(1, 1)
		Menu.cursorAnchor = a
	end
	local x, y = GetCursorPosition()
	local s = UIParent:GetEffectiveScale()
	a:ClearAllPoints()
	a:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / s, y / s)
	Menu.Close()
	Menu.Open(1, a, M.editorItems, { point = "TOPLEFT", rel = "BOTTOMLEFT", x = 2, y = 0 })
end

function M.sessionItems()
	local items = {}
	sessions = nil
	for _, s in ipairs(A.getSessions()) do
		items[#items + 1] = { text = A.sessionLabel(s), sub = {
			{ text = L["New guide from it"], onClick = function() A.guideFromSession(s) end },
			{ text = L["Add it under the cursor"], onClick = function() A.addSession(s) end },
		} }
		if #items >= 15 then break end
	end
	if #items == 0 then items[1] = { text = S().RecorderLoaded() and L["Nothing recorded yet"] or L["The Nolvus Recorder addon is not loaded"], disabled = true } end
	return items
end

M.BAR = {
	{ L["File"], function()
		return {
			{ text = L["New guide..."], key = "Ctrl+N", onClick = A.newGuide },
			{ text = L["New folder..."], onClick = A.newFolder },
			{ text = L["Open saved guide"], sub = A.openSavedItems },
			{ text = L["Open plugin guide"], sub = A.pluginItems },
			{ text = L["Copy a Nolvus guide..."], sub = A.builtinItems },
			{ text = L["Example Quest"], onClick = A.openExample },
			{ separator = true },
			{ text = L["Save"], key = "Ctrl+S", disabled = not active or SV.ReadOnly(), onClick = A.saveActive },
			{ text = L["Save all"], key = "Ctrl+Shift+S", disabled = dirtyCount() == 0, onClick = A.saveAll },
			{ text = L["Save as a copy"], disabled = not active or SV.ReadOnly(), onClick = A.saveAsCopy },
			{ text = L["Revert to saved"], disabled = not (active and isDirty(active)), onClick = A.revertActive },
			{ separator = true },
			{ text = L["Export"], disabled = not active or SV.ReadOnly(), sub = {
				{ text = L["Copy the guide's text"], onClick = A.copyGuideText },
				{ text = L["Import string to share"], onClick = A.shareString },
				{ text = L["Plugin file (StudioPlugins)"], onClick = A.pluginFile },
			} },
			{ separator = true },
			{ text = L["Close tab"], key = "Ctrl+W", disabled = not active, onClick = function() A.closeTab(active) end },
			{ text = L["Take out of project"], disabled = not active, onClick = function() local n = fileNode(active); if n then A.removeFromProject(n) end end },
			{ text = L["Delete guide..."], disabled = not (active and buffers[active] and buffers[active].saved ~= nil), onClick = function() local n = fileNode(active); if n then A.deleteNode(n) end end },
			{ separator = true },
			{ text = L["Preferences..."], key = "Ctrl+,", onClick = A.preferences },
			{ separator = true },
			{ text = L["Close window"], key = "Esc", onClick = function() win:Hide() end },
		}
	end },
	{ L["Edit"], function()
		local b = active and buffers[active]
		return {
			{ text = L["Undo"], key = "Ctrl+Z", disabled = not (b and #b.undo > 0), onClick = A.undo },
			{ text = L["Redo"], key = "Ctrl+Y", disabled = not (b and #b.redo > 0), onClick = A.redo },
			{ separator = true },
			{ text = L["Find..."], key = "Ctrl+F", onClick = A.showFind },
			{ text = L["Find next"], key = "F3", onClick = function() A.findNext(1) end },
			{ text = L["Select all"], key = "Ctrl+A", onClick = A.selectAll },
			{ text = L["Line"], sub = M.lineItems },
			{ text = L["Reformat"], key = "Shift+Alt+F", disabled = not b, onClick = A.reformat },
			{ separator = true },
			{ text = L["Guide properties..."], disabled = not b, onClick = A.properties },
			{ text = L["Notes for the Guides list..."], disabled = not b, onClick = A.guideNotes },
		}
	end },
	{ L["Insert"], function()
		return {
			{ text = L["Step..."], onClick = T.Step },
			{ text = L["Step for a quest in my log"], sub = function() return M.questItems(T.StepForQuest) end },
			{ separator = true },
			{ text = L["Accept quest"], sub = M.verbQuests("accept") },
			{ text = L["Turn in quest"], sub = M.verbQuests("turnin") },
			{ text = L["Complete quest"], sub = M.verbQuests("complete") },
			{ text = L["Abandon quest"], sub = M.verbQuests("abandon") },
			{ text = L["Objective"], sub = M.objectiveItems },
			{ separator = true },
			{ text = L["Travel"], sub = M.travelItems },
			{ text = L["NPC (my target)"], sub = M.targetItems },
			{ text = L["Profession and training"], sub = M.profItems },
			{ text = L["Reach a level..."], onClick = T.Level },
			{ separator = true },
			{ text = L["Condition"], sub = M.conditionItems },
			{ text = L["Tip and notes"], sub = M.noteItems },
			{ text = L["Format (BB codes)"], sub = M.formatItems },
		}
	end },
	{ L["Go"], function()
		return {
			{ text = L["Go to step..."], key = "Ctrl+G", onClick = A.askStep },
			{ text = L["Go to line..."], onClick = A.askLine },
			{ text = L["Next step"], onClick = function() A.stepJump(1) end },
			{ text = L["Previous step"], onClick = function() A.stepJump(-1) end },
			{ text = L["Next problem"], onClick = A.nextProblem },
			{ separator = true },
			{ text = L["Top of the guide"], onClick = function() A.goEdge(false) end },
			{ text = L["End of the guide"], onClick = function() A.goEdge(true) end },
		}
	end },
	{ L["Run"], function()
		return {
			{ text = L["Check"], key = "F7", onClick = A.check },
			{ text = L["Save & play"], key = "F5", onClick = A.play },
			{ text = L["Preview this step"], onClick = function() showSideTab("preview") end },
			{ text = L["Preview tracker"], checked = PV.IsShown(), onClick = A.previewTracker },
			{ separator = true },
			{ text = L["Import string to share"], onClick = A.shareString },
			{ text = L["Plugin file (StudioPlugins)"], onClick = A.pluginFile },
		}
	end },
	{ L["Recorder"], function()
		return {
			{ text = L["Sessions"], sub = M.sessionItems },
			{ text = L["Open the Recorder panel"], onClick = function() showSideTab("recorder") end },
		}
	end },
	{ L["View"], function()
		local items = {
			{ text = L["Explorer"], checked = showExplorer, onClick = function() A.toggle("explorer") end },
			{ text = L["Side panel"], checked = showSide, onClick = function() A.toggle("side") end },
			{ text = L["Problems"], checked = win.psProblems ~= false, onClick = function() A.toggle("problems") end },
			{ text = L["Preview tracker"], checked = PV.IsShown(), onClick = A.previewTracker },
			{ separator = true },
		}
		for _, t in ipairs(SIDE_TABS) do
			local on = showSide and (sideTab == t.key or (sideTab == "sections" and t.key ~= "format" and accOpen(t.key)))
			items[#items + 1] = { text = t.label, checked = on, onClick = function() showSideTab(t.key) end }
		end
		items[#items + 1] = { separator = true }
		local _, vb = SV.Active()
		local visual = SV.Visual and SV.Visual.Mode(vb) == "visual"
		items[#items + 1] = { text = L["Visual mode (a form)"], checked = visual, disabled = vb == nil, onClick = function() SV.Visual.SetMode("visual") end }
		items[#items + 1] = { text = L["Code mode (the text)"], checked = vb ~= nil and not visual, disabled = vb == nil, onClick = function() SV.Visual.SetMode("code") end }
		items[#items + 1] = { text = L["Fold every step card"], disabled = not visual, onClick = function() SV.Visual.FoldAll(true) end }
		items[#items + 1] = { text = L["Unfold every step card"], disabled = not visual, onClick = function() SV.Visual.FoldAll(false) end }
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = L["Reset the window's size and place"], onClick = function() A.placeWindow(true); A.saveGeometry(); SV.Layout() end }
		return items
	end },
	{ L["Help"], function()
		return {
			{ text = L["Cheat sheet"], onClick = function() showSideTab("help") end },
			{ text = L["BB codes"], onClick = function() showSideTab("format") end },
			{ text = L["Keys"], onClick = function() showSideTab("help") end },
			{ separator = true },
			{ text = L["About the Studio Writer"], onClick = A.about },
		}
	end },
}

M.TOOLS = {
	{ L["Save"], A.saveActive, L["Save the guide (Ctrl+S)."] },
	{ L["Check"], A.check, L["Compile it and list any problems (F7)."] },
	{ L["Save & play"], A.play, L["Save it and play it in the guide window (F5)."] },
	{ L["Preview"], A.previewTracker, L["A tracker window of its own that shows the step under your cursor the way the guide window would."] },
	"|",
	{ L["Step"], T.Step, L["A new step after the one your cursor is in."] },
	{ L["Accept"], M.verbQuests("accept"), L["Accept a quest from your log, or by id."], true },
	{ L["Objective"], M.objectiveItems, L["A quest objective from your log, your target, an item or an object."], true },
	{ L["Turn in"], M.verbQuests("turnin"), L["Turn in a quest from your log, or by id."], true },
	{ L["Here"], function() T.GotoHere(false) end, L["A waypoint where you stand."] },
	{ L["Target"], M.targetItems, L["Kill, talk to, train or buy at your target."], true },
	"|",
	{ L["Notes"], A.guideNotes, L["The pitch, why and pros and cons the Guides list shows."] },
	{ L["Format"], function() showSideTab("format") end, L["BB colour codes."] },
	{ L["Share"], A.shareString, L["An import string anyone with Nolvus Guides can paste."] },
}

---------------------------------------------------------------------------
-- Building the window
---------------------------------------------------------------------------

local PROB_H, FIND_H = 112, 30

function SV.Layout()
	if not win then return end
	local top = TITLE_H + MENU_H + TOOL_H
	win.Explorer:SetShown(showExplorer)
	win.Side:SetShown(showSide)
	local c = win.Center
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", showExplorer and win.Explorer or win, showExplorer and "TOPRIGHT" or "TOPLEFT", showExplorer and 0 or 1, showExplorer and 0 or -top)
	c:SetPoint("BOTTOMRIGHT", showSide and win.Side or win, showSide and "BOTTOMLEFT" or "BOTTOMRIGHT", showSide and 0 or -1, showSide and 0 or STATUS_H)
	local y = TABS_H
	if win.Find:IsShown() then
		win.Find:ClearAllPoints()
		win.Find:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y)
		win.Find:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -y)
		y = y + FIND_H
	end
	local probs = win.Problems:IsShown()
	win.Scroll:ClearAllPoints()
	win.Scroll:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y - 2)
	win.Scroll:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2, probs and PROB_H or 2)
	win.Welcome:ClearAllPoints()
	win.Welcome:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y)
	win.Welcome:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, probs and PROB_H or 0)
	SV.FitEditor()
	if SV.Visual then SV.Visual.Layout(c, y, probs and PROB_H or 2) end
end

function SV.FitEditor()
	if not (win and editor) then return end
	local w = win.Scroll:GetWidth()
	if w and w > 0 then
		editor:SetWidth(max(50, w - 8))
		win.Scroll.Child:SetWidth(w)
		if SV.psGutW ~= w then
			SV.psGutW = w
			later("gutter", 0.05, SV.Gutter)
		end
	end
	W.SetScrollContent(win.Scroll, max(editor:GetHeight() + 40, win.Scroll:GetHeight() or 0))
end

local function menuBar(bar)
	win.MenuLabels = {}
	local x = 6
	for i, m in ipairs(M.BAR) do
		local b = CreateFrame("Button", nil, bar)
		b.Hi = b:CreateTexture(nil, "BACKGROUND")
		b.Hi:SetAllPoints(b)
		b.Hi:SetTexture(Theme.Media("white"))
		b.Hi:Hide()
		b.Label = W.Text(b, "label", "textDim")
		b.Label:SetPoint("CENTER", b, "CENTER", 0, 0)
		b.Label:SetText(m[1])
		b:SetSize(floor(b.Label:GetStringWidth() + 18), MENU_H)
		b:SetPoint("LEFT", bar, "LEFT", x, 0)
		x = x + b:GetWidth()
		b.psIndex = i
		local function open(self)
			for _, o in ipairs(win.MenuLabels) do o.Hi:Hide() end
			self.Hi:SetVertexColor(Theme.Wash("selected"))
			self.Hi:Show()
			Menu.Open(1, self, m[2], { y = 0 })
			Menu.bar = i
		end
		b:SetScript("OnClick", function(self)
			if Menu.bar == i and Menu.Shown() then Menu.Close() else open(self) end
		end)
		b:SetScript("OnEnter", function(self)
			W.Color(self.Label, "text")
			if Menu.bar and Menu.bar ~= i and Menu.Shown() then open(self) end
		end)
		b:SetScript("OnLeave", function(self) W.Color(self.Label, "textDim") end)
		win.MenuLabels[i] = b
	end
end

local function toolbar(bar)
	local x = 12
	for _, t in ipairs(M.TOOLS) do
		if t == "|" then
			local r = rule(bar, true)
			r:SetPoint("LEFT", bar, "LEFT", x + 2, 0)
			r:SetHeight(14)
			x = x + 16
		else
			local label, fn, tip, isMenu = t[1], t[2], t[3], t[4]
			local lk
			lk = link(bar, label, function()
				if isMenu then
					if Menu.Shown() and Menu.psFrom == lk then Menu.Close(); Menu.psFrom = nil; return end
					Menu.Open(1, lk, fn, { y = -4 })
					Menu.psFrom = lk
				else
					Menu.Close()
					fn()
				end
			end, tip, isMenu)
			lk:SetPoint("LEFT", bar, "LEFT", x, 0)
			x = x + lk:GetWidth() + 14
		end
	end
end

local function welcome(f)
	local box = CreateFrame("Frame", nil, f)
	box:SetSize(360, 300)
	box:SetPoint("CENTER", f, "CENTER", 0, 20)
	local logo = W.Tex(box, "ARTWORK", "icon-note", "accent")
	logo:SetSize(28, 28)
	logo:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
	local t = W.Text(box, "title", "text")
	t:SetPoint("LEFT", logo, "RIGHT", 10, 0)
	t:SetText(L["Nolvus Studio Writer"])
	local sub = W.Text(box, "note", "textDim")
	sub:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -10)
	sub:SetText(L["Write a guide, check it, play it."])
	local head = W.Text(box, "caption", "textMuted")
	head:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -20)
	head:SetText(L["START"])
	local y = 0
	local function item(text, fn, tip, menu)
		local lk
		lk = link(box, text, function()
			if menu then Menu.Open(1, lk, menu, { y = -2 }) else fn() end
		end, tip, menu ~= nil)
		lk:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -8 - y)
		y = y + 22
		return lk
	end
	item(L["New guide..."], A.newGuide, L["Title, levels, zone and faction in one form; the steps start under it."])
	item(L["Open a saved guide"], nil, L["Guides saved by this or another character."], A.openSavedItems)
	item(L["New folder..."], A.newFolder, L["Folders keep a project's guides together."])
	item(L["New guide from a recording"], nil, L["Turns a Nolvus Recorder session into a guide."], M.sessionItems)
	item(L["Open a plugin guide"], nil, L["Guides loaded from StudioPlugins files."], A.pluginItems)
	local h2 = W.Text(box, "caption", "textMuted")
	h2:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -8 - y - 14)
	h2:SetText(L["HELP"])
	local y2 = 0
	local function help(text, fn)
		local lk = link(box, text, fn)
		lk:SetPoint("TOPLEFT", h2, "BOTTOMLEFT", 0, -8 - y2)
		y2 = y2 + 22
	end
	help(L["The guide format, in short"], function() showSideTab("help") end)
	help(L["BB codes for colour"], function() showSideTab("format") end)
	help(L["About saving"], A.about)
end

local function build()
	do
		local u = SV.UIState()
		if u.explorer ~= nil then showExplorer = u.explorer and true or false end
		if u.side ~= nil then showSide = u.side and true or false end
		if u.sideTab == "sections" or u.sideTab == "format" then sideTab = u.sideTab end
	end
	win = CreateFrame("Frame", "NolvusStudioWriter", UIParent)
	win:SetFrameStrata("HIGH")
	win:SetToplevel(true)
	win:SetClampedToScreen(true)
	win:SetMovable(true)
	win:SetResizable(true)
	if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, 1600, 1100) elseif win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) end
	win:EnableMouse(true)
	win:Hide()
	Theme.Skin(win, "window")
	W.Rim(win)
	ns.CloseOnEscape("NolvusStudioWriter")

	local title = CreateFrame("Frame", nil, win)
	title:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -1)
	title:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, -1)
	title:SetHeight(TITLE_H)
	title:EnableMouse(true)
	title:RegisterForDrag("LeftButton")
	title:SetScript("OnDragStart", function() win:StartMoving() end)
	title:SetScript("OnDragStop", function() win:StopMovingOrSizing(); A.saveGeometry() end)
	local icon = W.Tex(title, "ARTWORK", "icon-note", "accent")
	icon:SetSize(14, 14)
	icon:SetPoint("LEFT", title, "LEFT", 12, 0)
	win.TitleText = W.Text(title, "heading", "text")
	win.TitleText:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	win.Unsaved = W.Text(title, "small", "warning")
	win.Close = W.IconButton(title, "close", 22, L["Close (unsaved changes stay until you log out)"], function() win:Hide() end, 10)
	win.Close:SetPoint("RIGHT", title, "RIGHT", -6, 0)
	win.Unsaved:SetPoint("RIGHT", win.Close, "LEFT", -10, 0)
	win.TitleText:SetPoint("RIGHT", win.Unsaved, "LEFT", -12, 0)
	local tl = rule(title)
	tl:SetPoint("BOTTOMLEFT", title, "BOTTOMLEFT", 0, 0)
	tl:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT", 0, 0)

	local mb = CreateFrame("Frame", nil, win)
	mb:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, 0)
	mb:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", 0, 0)
	mb:SetHeight(MENU_H)
	menuBar(mb)

	local tb = CreateFrame("Frame", nil, win)
	tb:SetPoint("TOPLEFT", mb, "BOTTOMLEFT", 0, 0)
	tb:SetPoint("TOPRIGHT", mb, "BOTTOMRIGHT", 0, 0)
	tb:SetHeight(TOOL_H)
	local tbg = W.Fill(tb, "panelAlt", "BACKGROUND")
	tbg:SetAlpha(0.5)
	toolbar(tb)
	if SV.Visual then SV.Visual.Toolbar(tb) end
	local tr = rule(tb)
	tr:SetPoint("BOTTOMLEFT", tb, "BOTTOMLEFT", 0, 0)
	tr:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", 0, 0)

	local sb = CreateFrame("Frame", nil, win)
	sb:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 1, 1)
	sb:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -1, 1)
	sb:SetHeight(STATUS_H)
	local sbg = W.Fill(sb, "panelAlt", "BACKGROUND")
	sbg:SetAlpha(0.7)
	local sr = rule(sb)
	sr:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, 0)
	sr:SetPoint("TOPRIGHT", sb, "TOPRIGHT", 0, 0)
	win.Pos = W.Text(sb, "small", "textDim")
	win.Pos:SetPoint("LEFT", sb, "LEFT", 10, 0)
	win.Saved = W.Text(sb, "small", "success")
	win.Saved:SetPoint("RIGHT", sb, "RIGHT", -24, 0)
	win.Msg = W.Text(sb, "small", "textDim")
	win.Msg:SetPoint("LEFT", win.Pos, "RIGHT", 18, 0)
	win.Msg:SetPoint("RIGHT", win.Saved, "LEFT", -14, 0)

	local grip = CreateFrame("Button", nil, win)
	grip:SetSize(14, 14)
	grip:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -3, 3)
	grip:SetFrameLevel(sb:GetFrameLevel() + 5)
	local gt = W.Tex(grip, "OVERLAY", "resize", "textDim")
	gt:SetAllPoints(grip)
	grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function()
		win:StopMovingOrSizing()
		A.saveGeometry()
		SV.Layout()
		refreshAll()
	end)
	grip:SetScript("OnEnter", function() W.Color(gt, "accent") end)
	grip:SetScript("OnLeave", function() W.Color(gt, "textDim") end)

	local top = TITLE_H + MENU_H + TOOL_H

	local ex = CreateFrame("Frame", nil, win)
	ex:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -top)
	ex:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 1, STATUS_H)
	ex:SetWidth(EXPL_W)
	Theme.Skin(ex, "sidebar")
	win.Explorer = ex
	local exr = rule(ex, true)
	exr:SetPoint("TOPRIGHT", ex, "TOPRIGHT", 0, 0)
	exr:SetPoint("BOTTOMRIGHT", ex, "BOTTOMRIGHT", 0, 0)
	local eh = W.Text(ex, "caption", "textMuted")
	eh:SetPoint("TOPLEFT", ex, "TOPLEFT", 12, -8)
	eh:SetText(L["EXPLORER"])
	local exNew = W.IconButton(ex, "plus", 18, L["New guide"], function() A.newGuide() end, 9)
	local exFolder = W.IconButton(ex, "layers", 18, L["New folder"], function() A.newFolder() end, 10)
	local exCollapse = W.IconButton(ex, "chevron-up", 18, L["Collapse all folders"], function()
		walk(project().tree, function(n) if n.k == "folder" then n.open = false end end)
		refreshExplorer()
	end, 9)
	exCollapse:SetPoint("TOPRIGHT", ex, "TOPRIGHT", -6, -4)
	exFolder:SetPoint("RIGHT", exCollapse, "LEFT", -2, 0)
	exNew:SetPoint("RIGHT", exFolder, "LEFT", -2, 0)
	local who = W.Text(ex, "small", "textDim")
	who:SetPoint("TOPLEFT", eh, "BOTTOMLEFT", 0, -6)
	who:SetPoint("RIGHT", ex, "RIGHT", -10, 0)
	who:SetText(format(L["%s's project"], (UnitName and UnitName("player")) or "?"))
	win.ExList = W.Scroll(ex)
	win.ExList:SetPoint("TOPLEFT", ex, "TOPLEFT", 0, -46)
	win.ExList:SetPoint("BOTTOMRIGHT", ex, "BOTTOMRIGHT", -1, 4)
	win.ExList.Child:SetWidth(EXPL_W)
	local catcher = CreateFrame("Button", nil, ex)
	catcher:SetAllPoints(win.ExList)
	catcher:SetFrameLevel(max(0, win.ExList:GetFrameLevel() - 1))
	catcher:RegisterForClicks("RightButtonUp", "LeftButtonUp")
	catcher:SetScript("OnClick", function(self, button)
		selNode = nil
		refreshExplorer()
		if button == "RightButton" then Menu.Open(1, self, explorerMenu(nil), { point = "TOPLEFT", rel = "TOPLEFT", x = 20, y = -30 }) end
	end)
	win.ExList:EnableMouse(false)
	win.ExEmpty = CreateFrame("Frame", nil, ex)
	win.ExEmpty:SetPoint("TOPLEFT", ex, "TOPLEFT", 12, -54)
	win.ExEmpty:SetPoint("RIGHT", ex, "RIGHT", -12, 0)
	win.ExEmpty:SetHeight(140)
	local et = W.Text(win.ExEmpty, "small", "textDim")
	et:SetWordWrap(true)
	et:SetJustifyV("TOP")
	et:SetPoint("TOPLEFT", win.ExEmpty, "TOPLEFT", 0, 0)
	et:SetPoint("RIGHT", win.ExEmpty, "RIGHT", 0, 0)
	et:SetText(L["Nothing in this character's project yet."])
	local en = link(win.ExEmpty, L["New guide"], function() A.newGuide() end)
	en:SetPoint("TOPLEFT", et, "BOTTOMLEFT", 0, -8)
	local eo
	eo = link(win.ExEmpty, L["Open saved"], function() Menu.Open(1, eo, A.openSavedItems, { y = -2 }) end, nil, true)
	eo:SetPoint("TOPLEFT", en, "BOTTOMLEFT", 0, -4)
	local ef = link(win.ExEmpty, L["New folder"], function() A.newFolder() end)
	ef:SetPoint("TOPLEFT", eo, "BOTTOMLEFT", 0, -4)

	local sd = CreateFrame("Frame", nil, win)
	sd:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, -top)
	sd:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -1, STATUS_H)
	sd:SetWidth(SIDE_W)
	Theme.Skin(sd, "sidebar")
	win.Side = sd
	local sdr = rule(sd, true)
	sdr:SetPoint("TOPLEFT", sd, "TOPLEFT", 0, 0)
	sdr:SetPoint("BOTTOMLEFT", sd, "BOTTOMLEFT", 0, 0)
	buildSide(sd)

	local c = CreateFrame("Frame", nil, win)
	win.Center = c
	win.TabBar = CreateFrame("Frame", nil, c)
	win.TabBar:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	win.TabBar:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, 0)
	win.TabBar:SetHeight(TABS_H)
	local tbb = W.Fill(win.TabBar, "panelAlt", "BACKGROUND")
	tbb:SetAlpha(0.6)
	local tbr = rule(win.TabBar)
	tbr:SetPoint("BOTTOMLEFT", win.TabBar, "BOTTOMLEFT", 0, 0)
	tbr:SetPoint("BOTTOMRIGHT", win.TabBar, "BOTTOMRIGHT", 0, 0)

	local fd = CreateFrame("Frame", nil, c)
	fd:SetHeight(FIND_H)
	fd:Hide()
	win.Find = fd
	local fe = CreateFrame("EditBox", nil, fd)
	fe:SetAutoFocus(false)
	fe:SetSize(220, 20)
	fe:SetPoint("LEFT", fd, "LEFT", 10, 0)
	fe:SetTextInsets(6, 6, 0, 0)
	Theme.Font(fe, "label")
	W.Color(fe, "text")
	Theme.Skin(fe, "editbox")
	fe:SetScript("OnEnterPressed", function() A.findNext(IsShiftKeyDown() and -1 or 1) end)
	fe:SetScript("OnEscapePressed", function(self) self:ClearFocus(); fd:Hide(); SV.Layout() end)
	fe:SetScript("OnTextChanged", function(self, user) if user then later("find", 0.3, function() win.FindCount:SetText("") end) end end)
	win.FindEdit = fe
	local fp = link(fd, L["Previous"], function() A.findNext(-1) end, L["Shift+Enter"])
	fp:SetPoint("LEFT", fe, "RIGHT", 12, 0)
	local fn = link(fd, L["Next"], function() A.findNext(1) end, L["Enter or F3"])
	fn:SetPoint("LEFT", fp, "RIGHT", 12, 0)
	win.FindCount = W.Text(fd, "small", "textDim")
	win.FindCount:SetPoint("LEFT", fn, "RIGHT", 14, 0)
	local fc = link(fd, L["Close"], function() fd:Hide(); SV.Layout() end)
	fc:SetPoint("RIGHT", fd, "RIGHT", -12, 0)
	local fr = rule(fd)
	fr:SetPoint("BOTTOMLEFT", fd, "BOTTOMLEFT", 0, 0)
	fr:SetPoint("BOTTOMRIGHT", fd, "BOTTOMRIGHT", 0, 0)

	win.Scroll = W.Scroll(c)
	win.EditBox = win.Scroll
	local well = W.Fill(c, "inputBg", "BACKGROUND")
	well:ClearAllPoints()
	well:SetAllPoints(win.Scroll)
	win.Scroll:HookScript("OnShow", function() well:Show() end)
	win.Scroll:HookScript("OnHide", function() well:Hide() end)
	local click = CreateFrame("Button", nil, c)
	click:SetAllPoints(win.Scroll)
	click:SetFrameLevel(max(0, win.Scroll:GetFrameLevel() - 1))
	click:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	click:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if active then SV.ContextMenu() end
			return
		end
		if editor and active then
			editor:SetFocus()
			editor:SetCursorPosition(#editor:GetText())
		end
	end)
	SV.BuildEditor(win.Scroll)

	win.Welcome = CreateFrame("Frame", nil, c)
	welcome(win.Welcome)

	local pr = CreateFrame("Frame", nil, c)
	pr:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, 0)
	pr:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
	pr:SetHeight(PROB_H)
	pr:Hide()
	win.Problems = pr
	local prr = rule(pr)
	prr:SetPoint("TOPLEFT", pr, "TOPLEFT", 0, 0)
	prr:SetPoint("TOPRIGHT", pr, "TOPRIGHT", 0, 0)
	win.ProbHead = W.Text(pr, "caption", "textMuted")
	win.ProbHead:SetPoint("TOPLEFT", pr, "TOPLEFT", 10, -8)
	local pc = link(pr, L["Hide"], function() A.toggle("problems") end, L["View, Problems shows them again."])
	pc:SetPoint("TOPRIGHT", pr, "TOPRIGHT", -12, -4)
	local pn = link(pr, L["Next"], A.nextProblem, L["Go to the next problem's line."])
	pn:SetPoint("RIGHT", pc, "LEFT", -14, 0)
	win.ProbList = W.Scroll(pr)
	win.ProbList:SetPoint("TOPLEFT", pr, "TOPLEFT", 0, -26)
	win.ProbList:SetPoint("BOTTOMRIGHT", pr, "BOTTOMRIGHT", -2, 4)

	win:SetScript("OnSizeChanged", function()
		SV.Layout()
		later("resize", 0.15, function()
			refreshTabs()
			refreshExplorer()
			refreshSide()
		end)
	end)
	win:SetScript("OnHide", function()
		Menu.Close()
		if drag then stopDrag() end
		if D and D:IsShown() then D:Hide() end
		if editor then editor:ClearFocus() end
		SV.Remember()
		A.saveGeometry()
		if not SV.psLoggingOut then
			local u = SV.UIState()
			u.pv = PV.IsShown() or nil
			u.open = nil
		end
		PV.Hide()
	end)
	A.placeWindow()
	if SV.UIState().problems == false then win.psProblems = false end
end

SV.INSET_T = 6

function SV.LightY(y) return y - SV.INSET_T end

function SV.TrackSelection(pos)
	local sel = SV.sel
	if IsMouseButtonDown and IsMouseButtonDown("RightButton") then return end
	local mouse = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
	if sel.click then
		sel.a, sel.b, sel.click = pos, nil, nil
	elseif mouse and sel.a then
		sel.b = pos ~= sel.a and pos or nil
	elseif IsShiftKeyDown() then
		if not sel.b then sel.a = sel.last or pos end
		sel.b = pos ~= sel.a and pos or nil
	else
		sel.a, sel.b = pos, nil
	end
	sel.last = pos
end

function SV.Selection()
	local sel = SV.sel
	local b = active and buffers[active]
	if not (b and sel.a and sel.b and sel.a ~= sel.b) then return nil end
	local lo, hi = min(sel.a, sel.b), max(sel.a, sel.b)
	return max(0, lo), min(#b.text, hi)
end

function SV.Remember()
	local key = active
	local b = key and buffers[key]
	if not b then return end
	local p = sess()
	if editor and editor.psKey == key then b.cursor = cursorPos end
	if win and win.Scroll and win:IsShown() then b.scroll = win.Scroll:GetVerticalScroll() end
	if not SV.Pref("restore") then return end
	if SV.Visual and SV.Visual.SaveView then SV.Visual.SaveView() end
	if b.saved == nil then
		p.untitled[key] = { text = b.text, name = b.untitled, cursor = b.cursor, scroll = b.scroll, view = b.view }
	else
		p.session[key] = { cursor = b.cursor, scroll = b.scroll, text = (not b.readonly and b.text ~= b.saved) and b.text or nil, view = b.view }
	end
end
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGOUT")
	f:SetScript("OnEvent", function()
		if not win then return end
		SV.psLoggingOut = true
		SV.Remember()
		A.saveGeometry()
		local u = SV.UIState()
		u.open = win:IsShown() or nil
		u.pv = (win:IsShown() and PV.IsShown()) or (not win:IsShown() and u.pv) or nil
	end)
end
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		local u = SV.UIState()
		if u.open and SV.Pref("restore") then
			ns.After(1, function()
				if InCombatLockdown and InCombatLockdown() then return end
				if not SV.IsShown() then SV.Show() end
			end)
		end
	end)
end

local gutterCache = { w = 0, f = nil, rows = {} }
function SV.GutterLines(text, width, lineH)
	local meas = SV.Measure
	local fkey = tostring(SV.Pref("font")) .. ":" .. tostring(SV.Pref("size"))
	if gutterCache.w ~= width or gutterCache.f ~= fkey then gutterCache.w, gutterCache.f, gutterCache.rows = width, fkey, {} end
	local rows = gutterCache.rows
	meas:SetWidth(width)
	local out, n = {}, 0
	for line in ((text or "") .. "\n"):gmatch("([^\n]*)\n") do
		n = n + 1
		local r = 1
		if line ~= "" then
			r = rows[line]
			if not r then
				meas:SetText(line)
				r = max(1, floor(meas:GetStringHeight() / lineH + 0.5))
				rows[line] = r
			end
		end
		out[#out + 1] = tostring(n)
		for _ = 2, r do out[#out + 1] = "" end
	end
	return concat(out, "\n"), n
end

function SV.Gutter()
	local e, gut = editor, SV.GutterText
	if not (e and gut) then return end
	local b = active and buffers[active]
	local on = SV.Pref("lineNumbers") and b and true or false
	local left = 12
	if on then
		local _, size = SV.psCodeFont:GetFont()
		size = size or 12
		local lines = 1
		for _ in b.text:gmatch("\n") do lines = lines + 1 end
		local gw = floor(#tostring(lines) * size * 0.62 + 12)
		left = gw + 10
		gut:SetWidth(gw)
		SV.Measure:SetText("A")
		local lineH = max(1, SV.Measure:GetStringHeight())
		local w = e:GetWidth() - left - 14
		if w > 20 then gut:SetText((SV.GutterLines(b.text, w, lineH))) end
	end
	gut:SetShown(on)
	e:SetTextInsets(left, 14, SV.INSET_T, 6)
end

function SV.ApplyPrefs()
	if not editor then return end
	editor:SetFontObject(SV.psCodeFont)
	if SV.GutterText then SV.GutterText:SetFontObject(SV.psCodeFont); SV.Measure:SetFontObject(SV.psCodeFont) end
	if not SV.Pref("lineHighlight") and SV.LineLight then SV.LineLight:Hide() end
	SV.Gutter()
	if SV.FitEditor then SV.FitEditor() end
end

function A.preferences()
	local yes = { { value = "on", text = L["On"] }, { value = "off", text = L["Off"] } }
	local sizes = {}
	for _, n in ipairs({ 9, 10, 11, 12, 13, 14, 15, 16, 18, 20 }) do sizes[#sizes + 1] = { value = tostring(n), text = tostring(n) } end
	local function onoff(k) return SV.Pref(k) and "on" or "off" end
	ask({ title = L["Preferences"], text = L["How the Studio's text looks and works. Kept for every character."],
		fields = {
			{ key = "font", label = L["Font"], choices = SV.FONTS, value = SV.Pref("font") },
			{ key = "size", label = L["Font size"], choices = sizes, value = tostring(SV.Pref("size")) },
			{ key = "lineNumbers", label = L["Line numbers"], choices = yes, value = onoff("lineNumbers") },
			{ key = "lineHighlight", label = L["Light the line the cursor is on"], choices = yes, value = onoff("lineHighlight") },
			{ key = "restore", label = L["Reopen my tabs where I left off"], choices = yes, value = onoff("restore") },
			{ key = "visualDefault", label = L["Visual mode by default (a form; off: the text)"], choices = yes, value = onoff("visualDefault") },
		},
		ok = L["Save"],
		onOK = function(v)
			SV.SetPrefs({ font = v.font, size = tonumber(v.size) or 12, lineNumbers = v.lineNumbers == "on",
				lineHighlight = v.lineHighlight == "on", restore = v.restore == "on", visualDefault = v.visualDefault == "on" })
			if SV.Layout then SV.Layout() end
			if SV.Visual then SV.Visual.OnText() end
			if v.restore ~= "on" then
				local p = sess()
				p.session, p.untitled = {}, {}
			end
			setStatus(L["Preferences saved."], "success")
		end })
end

function SV.BuildEditor(scroll)
	local e = CreateFrame("EditBox", nil, scroll.Child)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	e:SetMaxBytes(0)
	e:SetFontObject(SV.CodeFont())
	W.Color(e, "text")
	e:SetTextInsets(12, 14, SV.INSET_T, 6)
	e:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", 0, 0)
	e:SetWidth(400)
	editor = e
	local gut = scroll.Child:CreateFontString(nil, "ARTWORK")
	gut:SetFontObject(SV.CodeFont())
	gut:SetJustifyH("RIGHT")
	gut:SetJustifyV("TOP")
	gut:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", 0, -SV.INSET_T)
	W.Color(gut, "textMuted")
	SV.GutterText = gut
	local meas = scroll.Child:CreateFontString(nil, "ARTWORK")
	meas:SetFontObject(SV.CodeFont())
	meas:SetWordWrap(true)
	if meas.SetNonSpaceWrap then meas:SetNonSpaceWrap(true) end
	meas:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", 0, 0)
	meas:SetAlpha(0)
	SV.Measure = meas
	local hl = scroll.Child:CreateTexture(nil, "BACKGROUND")
	hl:SetTexture(Theme.Media("white"))
	W.Painter(hl, function(t) t:SetVertexColor(Theme.Wash("hover")) end)
	hl:Hide()
	SV.LineLight = hl
	e:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" or IsShiftKeyDown() then return end
		SV.sel.click = true
		ns.After(0, function()
			if SV.sel.click then
				SV.sel.click = nil
				SV.sel.a, SV.sel.b = self:GetCursorPosition(), nil
			end
		end)
	end)
	e:SetScript("OnMouseUp", function(self, button)
		if button == "RightButton" then SV.ContextMenu() end
	end)
	e:SetScript("OnSizeChanged", function() W.SetScrollContent(scroll, max(e:GetHeight() + 40, scroll:GetHeight() or 0)) end)
	scroll:HookScript("OnSizeChanged", function() SV.FitEditor() end)

	e:SetScript("OnTextChanged", function(self, user)
		if self.psQuiet then return end
		local b = active and buffers[active]
		if not b or self.psKey ~= active then return end
		local new = self:GetText()
		if new == b.text then return end
		if b.readonly then
			self.psQuiet = true
			self:SetText(b.text)
			self.psQuiet = nil
			self:SetCursorPosition(min(cursorPos, #b.text))
			SV.Locked(b)
			return
		end
		SV.sel.b = nil
		if not b.psTyping then
			pushUndo(b, b.text)
			b.redo = {}
		end
		b.psTyping = true
		later("typing", 1.2, function() b.psTyping = nil end)
		local grew = #new == #b.text + 1
		b.text = new
		if grew and user and not self.psIndenting then
			local cur = self:GetCursorPosition()
			if new:sub(cur, cur) == "\n" then
				local ls, le = lineSpan(new, cur - 1)
				local prev = new:sub(ls + 1, le)
				local ind = prev:match("^(%s*)") or ""
				if isStepLine(prev) then ind = "  " end
				if ind ~= "" then
					self.psIndenting = true
					self:Insert(ind)
					self.psIndenting = nil
					b.text = self:GetText()
				end
			end
		end
		SV.OnEdited()
	end)

	e:SetScript("OnCursorChanged", function(self, _, y, _, h)
		cursorPos = self:GetCursorPosition()
		SV.TrackSelection(cursorPos)
		if y and h and h > 0 then
			hl:ClearAllPoints()
			hl:SetPoint("TOPLEFT", self, "TOPLEFT", 0, SV.LightY(y))
			hl:SetPoint("RIGHT", self, "RIGHT", 0, 0)
			hl:SetHeight(h)
			hl:SetShown(SV.Pref("lineHighlight") and true or false)
		end
		later("status", 0.12, function()
			SV.Remember()
			refreshStatus()
			if sideTab ~= "help" then scheduleSide() end
			PV.Schedule(0.15)
		end)
		if not self:HasFocus() then return end
		local topY, view = scroll:GetVerticalScroll(), scroll:GetHeight()
		y = -y
		if y < topY then
			W.ScrollTo(scroll, y)
		elseif y + h > topY + view then
			W.ScrollTo(scroll, y + h - view + 6)
		end
	end)
	e:SetScript("OnEditFocusLost", function(self) cursorPos = self:GetCursorPosition() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTabPressed", function(self)
		if IsShiftKeyDown() then A.lineOp("outdent") else self:Insert("  ") end
	end)
	e:SetScript("OnKeyDown", function(self, key)
		local ctrl, shift, alt = IsControlKeyDown(), IsShiftKeyDown(), IsAltKeyDown()
		if key == "F3" then return A.findNext(shift and -1 or 1) end
		if key == "F5" then return A.play() end
		if key == "F7" then return A.check() end
		if ctrl and key == "," then return A.preferences() end
		if alt and shift and key == "F" then return A.reformat() end
		if alt and (key == "UP" or key == "DOWN") then
			local at = cursorPos
			ns.After(0, function()
				cursorPos = at
				A.lineOp(key == "UP" and "up" or "down")
			end)
			return
		end
		if not ctrl then return end
		if key == "S" then
			if shift then A.saveAll() else A.saveActive() end
		elseif key == "Z" then
			if shift then A.redo() else A.undo() end
		elseif key == "Y" then A.redo()
		elseif key == "F" then A.showFind()
		elseif key == "G" then A.askStep()
		elseif key == "D" then A.lineOp("dup")
		elseif key == "K" and shift then A.lineOp("del")
		elseif key == "/" or key == "SLASH" then A.lineOp("comment")
		elseif key == "A" then A.selectAll()
		elseif key == "N" then A.newGuide()
		elseif key == "W" then A.closeTab(active)
		end
	end)
	return e
end

---------------------------------------------------------------------------
-- Showing it
---------------------------------------------------------------------------

function SV.Show()
	if not S() then return end
	if SV.IconPicker then SV.IconPicker.Data() end
	if not win then build() end
	Menu.Close()
	local p = project()
	if not active or not buffers[active] then
		local want = p.active
		if want and buffer(want) then
			active = want
		else
			active = nil
			for i = #p.open, 1, -1 do if buffer(p.open[i]) then active = p.open[i] break end end
		end
		p.active = active
	end
	win:Show()
	win:Raise()
	SV.Layout()
	setActiveText()
	if SV.UIState().pv and not PV.IsShown() then ns.After(0, function() if win:IsShown() then PV.Show() end end) end
	refreshAll()
	refreshProblems()
	ns.After(0, function() if SV.FitEditor then SV.FitEditor() end end)
	if PV.IsShown() then PV.Render() end
	if not status.text then
		setStatus(active and L["Ctrl+S saves, F7 checks, F5 saves and plays. Insert has every kind of line."] or L["Start with File, New guide, or open a saved one."], "textDim")
	end
end

function SV.Hide() if win then win:Hide() end end

function SV.Toggle()
	if win and win:IsShown() then win:Hide() else SV.Show() end
end

function SV.IsShown() return win ~= nil and win:IsShown() end

ns.On("SHOW_STUDIO", SV.Show)
ns.RegisterCommand("studio", function() SV.Toggle() end, L["Open the Studio Writer: write and play your own guides"])

if UI.RegisterSection then
	UI.RegisterSection({
		key = "Studio", label = L["Studio Writer"], icon = "icon-note", order = 85, foot = true,
		open = function() SV.Show() end,
	})
end

function SV.UIState()
	local db = ns.DB()
	if type(db.studioUI) ~= "table" then db.studioUI = {} end
	return db.studioUI
end

function SV.Active() return active, active and buffers[active] or nil end
function SV.Win() return win end
function SV.Cursor() return cursorPos end
function SV.SetCursor(pos)
	local b = active and buffers[active]
	if not b then return end
	cursorPos = max(0, min(pos or 0, #b.text))
	b.cursor = cursorPos
	if editor then editor:SetCursorPosition(cursorPos) end
	scheduleSide()
	if PV.IsShown() then PV.Schedule(0.2) end
	later("status", 0.12, refreshStatus)
end
function SV.ApplyText(text, cur) apply(text, cur) end
function SV.Status(text, color) setStatus(text, color) end
function SV.Ask1(...) return ask1(...) end
function SV.RefreshSide() if win and win:IsShown() then refreshSide() end end
function SV.SidePage(key) return side.pages and side.pages[key] end
function SV.Menu(anchor, items) Menu.Open(1, anchor, items, { y = -2 }) end

function SV.Internals() return A, T, M, Menu, function() return active, buffers, cursorPos, problems end end
