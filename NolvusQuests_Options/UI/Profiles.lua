




















local ns = NolvusQuests
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs, pairs, type, tonumber = string.format, math.floor, math.max, math.min, ipairs, pairs, type, tonumber

local PV = {}
UI.Profiles = PV

local PAGE, PROFILES, SHARE = L["Profiles"], L["Profiles"], L["Share"]

local NEW = "\0new"
local DOT = "  \194\183  "

local LINE, LIST_MAX = 22, 40


local COPY_LINES, COPY_PAD = 3, 8


local ROW, PAD, GAP, STACK_BELOW = 36, 16, 24, 760

local function Profiles() return ns.Profiles end
local function O() return UI.Options end


local views = {}
PV.views = views



local selected

local editor, editorError


local keyNote



local shareFrom
local exportPick, exportOpen = {}, nil
local exported, exportedCount, exportedFrom, exportError



local preview, refusal, importDone, importError
local importPick, importOpen = {}, nil
local undo

local busy = false



local function current()
	local P = Profiles()
	if selected and P.Exists(selected) then return selected end
	return P.Active()
end


local function lit()
	if editor and editor.mode == "new" then return NEW end
	return current()
end


local function source()
	local P = Profiles()
	if shareFrom and P.Exists(shareFrom) then return shareFrom end
	return P.Active()
end

local function bodyWidth()
	local win = O() and O().frame
	return win and win.BodyWidth or 640
end


local function relayout()
	local win = O() and O().frame
	for _, v in pairs(views) do
		if v:IsVisible() then
			local h = v.Refresh()
			v:SetHeight(h)
			if win then W.ShellBody(win, h) end
		else
			v.psDirty = true
		end
	end
end
PV.Relayout = relayout

local function text(parent, role, color)
	local fs = W.Text(parent, role, color)
	fs:SetWordWrap(true)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	return fs
end

local function count(n, one, many) return n == 1 and one or many:format(n) end


local function changedText(n)
	if not n or n == 0 then return L["Every setting at its default"] end
	return count(n, L["1 setting off its default"], L["%d settings off their defaults"])
end

local function changedOf(name)
	local _, n = Profiles().Portable(name)
	return type(n) == "number" and n or 0
end


local function field(parent, onEnter)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetAutoFocus(false)
	e:SetHeight(26)
	e:SetTextInsets(10, 10, 0, 0)
	e:SetMaxBytes(Profiles() and Profiles().LIMITS.name + 1 or 49)
	Theme.Font(e, "label")
	W.Color(e, "text")
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if onEnter then onEnter() end
	end)
	return e
end






function PV.Select(value)
	if value == NEW then return PV.Edit("new") end
	selected = value
	editor, editorError = nil, nil
	relayout()
end

function PV.Use(name)
	editor, editorError = nil, nil
	local ok, why = Profiles().Switch(name or current())
	if ok then selected = nil end
	relayout()
	return ok, why
end


function PV.Edit(mode, subject)
	local P = Profiles()
	subject = subject or current()
	editor, editorError = { mode = mode, subject = subject, from = mode == "new" and "current" or nil }, nil
	local name = ""
	if mode == "copy" then
		name = P.FreeName((L["%s (copy)"]):format(subject == P.DEFAULT and L["Default"] or subject)) or ""
	elseif mode == "rename" then
		name = subject
	end
	local v = views[PROFILES]
	if v then v.NameBox:SetText(name) end
	relayout()
	if v and v.NameBox:IsVisible() then
		v.NameBox:SetFocus()
		v.NameBox:HighlightText()
	end
end

function PV.CancelEdit()
	editor, editorError = nil, nil
	local v = views[PROFILES]
	if v then v.NameBox:ClearFocus() end
	relayout()
end


function PV.CommitEdit(name)
	if not editor then return end
	local P = Profiles()
	local v = views[PROFILES]
	name = name or (v and v.NameBox:GetText()) or ""
	local ok, why, made
	if editor.mode == "rename" then
		ok, why = P.Rename(editor.subject, name)
		made = ok and P.CleanName(name) or nil
	else
		local from = editor.mode == "copy" and editor.subject or (editor.from == "current" and P.Active()) or nil
		made, why = P.New(name, from)
		if made then ok, why = P.Switch(made) end
	end
	if ok then
		selected, editor, editorError = made, nil, nil
		if v then v.NameBox:ClearFocus() end
	else
		editorError = why
	end
	relayout()
	return ok
end



local function keyName(key)
	local G = ns.Gamepad
	if not key then return nil end
	return G and G.KeyName and G.KeyName(key) or key
end
PV.KeyName = keyName



local function keyRefusal(key)
	local G = ns.Gamepad
	if G and G.IsChord and G.IsChord(key) then return L["One key or button, not two."] end

	if G and G.IsPadKey and G.IsPadKey(key) and ns.GamepadUI and ns.GamepadUI() then
		return L["The game's gamepad setup holds the gamepad's buttons: press a keyboard key."]
	end
	local action = GetBindingAction and GetBindingAction(key, true) or ""
	if type(action) == "string" and action ~= "" and not action:find("^CLICK NolvusQuestsProfileKey") then
		local who = G and G.WhoUses and G.WhoUses(nil, key)
		local by = who and who.name or action
		return (L["%s is taken (%s): press another key, or Escape."]):format(keyName(key), by)
	end
	return nil
end



function PV.CaptureKey(name)
	local G = ns.Gamepad
	local P = Profiles()
	if not (G and G.Capture and P.SetKey and P.Exists(name)) then return false end
	keyNote = nil
	local ok = G.Capture({
		refuse = keyRefusal,
		say = function(text)
			keyNote = text
			relayout()
		end,
		done = function(key)
			PV.capturing, keyNote = nil, nil
			if key then P.SetKey(name, key) end
			relayout()
		end,
	})
	if ok then
		PV.capturing = name
		relayout()
	end
	return ok
end

function PV.Delete(name)
	local ok, why = Profiles().Delete(name or current())
	if ok then selected = nil end
	editorError = not ok and why or nil
	relayout()
	return ok, why
end


function PV.Share(name)
	shareFrom = name
	if exported and exportedFrom ~= source() then exported = nil end
	if O() and O().Select then O().Select("profiles", SHARE) else relayout() end
end

function PV.Export()
	local from = source()
	local s, n = Profiles().Export(from, { categories = exportPick })
	if s then
		exported, exportedCount, exportedFrom, exportError = s, n, from, nil
	else
		exported, exportedCount, exportedFrom, exportError = nil, nil, nil, n
	end
	local v = views[SHARE]
	if v then
		W.SetCopyText(v.CopyBox, s or "")
		W.ScrollTo(v.CopyScroll, 0)
	end
	relayout()
	if v and s and v.CopyBox:IsVisible() then W.SelectCopy(v.CopyBox) end
end



local function picked(ids)
	local t, P = {}, Profiles()
	for _, c in ipairs(P and P.CATEGORIES or {}) do t[c.id] = ids == nil or ids[c.id] == true end
	return t
end


exportPick = picked()
exportPick.positions = false


local function changesBy(list)
	local by = {}
	for _, ch in ipairs(list) do
		local t = by[ch.category]
		if not t then
			t = {}
			by[ch.category] = t
		end
		t[#t + 1] = ch
	end
	return by
end



local function takeable(id, by)
	return preview ~= nil and preview.holds[id] and ((by[id] ~= nil and #by[id] > 0) or (preview.held[id] or 0) > 0) and true or false
end

local function pickImport(ids)
	local by = changesBy(Profiles().Changes(preview))
	importPick = picked(ids)
	for id, on in pairs(importPick) do importPick[id] = on and takeable(id, by) end
end



function PV.Pick(side, ids)
	if side == "import" then
		if not preview then return end
		pickImport(ids)
	else
		exportPick = picked(ids)
		if exported then return PV.Export() end
	end
	relayout()
end


function PV.Tick(side, id, on)
	if side == "import" then
		importPick[id] = on and true or false
	else
		exportPick[id] = on and true or false
		if exported then return PV.Export() end
	end
	relayout()
end


function PV.Open(side, id)
	if side == "import" then
		importOpen = importOpen ~= id and id or nil
	else
		exportOpen = exportOpen ~= id and id or nil
	end
	relayout()
end

function PV.Check(value)
	importDone, importError, undo, importOpen = nil, nil, nil, nil
	if (value or ""):gsub("%s+", "") == "" then
		preview, refusal = nil, nil
	else
		preview, refusal = Profiles().Import(value)
		if preview then

			pickImport()
			if preview.otherScreen then importPick.positions = false end
			local v = views[SHARE]
			if v then v.ImportName:SetText(Profiles().FreeName(preview.name) or "") end
		end
	end
	relayout()
end

function PV.ClearImport()
	preview, refusal, importError, importOpen = nil, nil, nil, nil
	local v = views[SHARE]
	if v then v.PasteBox:SetText("") end
	relayout()
end

local function finishImport(line, u)
	preview, refusal, importError, importOpen = nil, nil, nil, nil
	importDone, undo = line, u
	local v = views[SHARE]
	if v then v.PasteBox:SetText("") end
	relayout()
end



local function quietly(fn, ...)
	busy = true
	local ok, a, b = pcall(fn, ...)
	busy = false
	if not ok then error(a, 0) end
	return a, b
end


function PV.ImportNew(name)
	if not preview then return end
	local P = Profiles()
	local v = views[SHARE]
	name = name or (v and v.ImportName:GetText()) or ""
	local clean, why = P.CleanName(name)
	if not clean then
		importError = why
		relayout()
		return
	end
	local ok, u = quietly(P.Apply, preview, clean, importPick)
	if not ok then
		importError = u
		relayout()
		return
	end
	quietly(P.Switch, clean)
	selected = nil
	finishImport((L["Imported as %s, now in use."]):format(P.Label(clean)), u)
end


function PV.ImportHere()
	if not preview then return end
	local P = Profiles()
	local n = #P.Changes(preview, importPick)
	if n == 0 then

		importError = select(2, P.Apply(preview, P.Active(), importPick))
		relayout()
		return
	end
	W.Modal({ title = L["Apply to the profile in use?"], icon = "check", action = L["Apply"],
		text = (L["%s takes the string's settings in the parts ticked: %s. The rest stays as it is, and Undo puts it back."]):format(
			P.Label(P.Active()), count(n, L["1 setting"], L["%d settings"])),
		onAccept = function()
			if not preview then return end
			local ok, u = quietly(P.Apply, preview, P.Active(), importPick)
			if ok then
				finishImport((L["Applied to %s: %s."]):format(P.Label(P.Active()), count(u.count, L["1 setting changed"], L["%d settings changed"])), u)
			else
				importError = u
				relayout()
			end
		end })
end



function PV.Undo()
	local u = undo
	if not u then return end
	local P = Profiles()
	local ok, why = quietly(P.Undo, u)
	undo, selected = nil, nil
	if ok and u.made then
		importDone, importError = (L["Undone: %s is gone and %s is in use again."]):format(P.Label(u.made), P.Label(P.Active())), nil
	elseif ok then
		importDone, importError = (L["Undone: %s is as it was."]):format(P.Label(u.profile)), nil
	else
		importDone, importError = nil, why
	end
	relayout()
end









local DEFAULTS = { __index = function(_, path) return ns.GetDefault(path) end }



local function valuesOf(name)
	local P = Profiles()
	if name == P.Active() then return nil end
	local vals = P.Portable(name)
	return setmetatable(type(vals) == "table" and vals or {}, DEFAULTS)
end

local function with(values, fn)
	if values then return O().WithSettings(values, fn) end
	return fn()
end


local function withPalette(pal, fn)
	local Nav = ns.Nav
	if not (pal and Nav and Nav.RGB) then return fn() end
	local rgb = Nav.RGB
	Nav.RGB = function(name)
		local c = pal[name]
		if type(c) == "table" then return c[1], c[2], c[3] end
		return rgb(name)
	end
	local ok, err = pcall(fn)
	Nav.RGB = rgb
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function artSize(art)
	local w, h = art:GetWidth(), art:GetHeight()
	if not (w and w > 0) then w = W.CARD_W - 2 end
	if not (h and h > 0) then h = W.CARD_ART end
	return w, h
end


local ARROW_AT, PIN_AT = { 0.75, 0.36 }, { 0.75, 0.76 }


local function paintWindow(art, values, w, h)
	local win = art.psWin
	if not win then
		win = CreateFrame("Frame", nil, art)
		art.psWin = win
	end
	win:SetSize(floor(w * 0.56), h - 16)
	win:ClearAllPoints()
	win:SetPoint("LEFT", art, "LEFT", 8, 0)
	local pal
	with(values, function()
		local skin = ns.Get("ui.skin")
		if not (type(skin) == "string" and Theme.PaletteFor and Theme.PaletteFor(skin)) then skin = "nolvusquests" end
		pal = Theme.PaletteFor and Theme.PaletteFor(skin)
		if UI.SkinWindow then UI.SkinWindow(win, skin) end
	end)
	return pal
end


local function paintArrow(art, values, pal, w, h)
	local A = ns.Nav and ns.Nav.arrow
	if not (A and A.BuildDial and A.PaintDial and A.ReadLook and A.StyleFor) then return end
	local c = art.psArrow
	if not c then
		local holder = CreateFrame("Frame", nil, art)
		holder:SetSize(A.WIDTH, A.HEIGHT)
		c = { holder = holder, dial = A.BuildDial(holder), look = {} }
		art.psArrow = c
	end
	local scale = 1
	with(values, function()
		A.ReadLook(c.look)
		scale = tonumber(ns.Get("nav.arrowScale")) or 1
		withPalette(pal, function()
			A.PaintDial(c.dial, c.look, A.StyleFor(ns.Get("nav.arrowStyle")), "travel", 0.7, 400)
		end)
	end)
	for _, t in ipairs({ c.dial.distText, c.dial.labelText, c.dial.etaText }) do t:Hide() end
	local s = max(0.36, min(0.7, 0.5 * scale))
	c.holder:SetScale(s)
	c.holder:ClearAllPoints()
	c.holder:SetPoint("TOP", art, "TOPLEFT", ARROW_AT[1] * w / s, -(ARROW_AT[2] * h - A.DIAL * s / 2) / s)
	c.holder:Show()
end


local function paintPin(art, values, pal, w, h)
	local Pins, Layers = ns.Pins, ns.Nav and ns.Nav.layers
	if not (Pins and Pins.BuildLook and Pins.ApplyLook and Pins.ReadLook and Pins.WorldPinSize and Layers and Layers.TargetLook) then return end
	local f = art.psPin
	if not f then
		f = CreateFrame("Frame", nil, art)
		Pins.BuildLook(f)
		art.psPin = f
	end
	with(values, function()
		Pins.ReadLook()
		local glow, _, grow, scale = Layers.TargetLook()
		local c = pal and pal.arrow
		local color = c and { c[1], c[2], c[3], 1 } or { Theme.Color("arrow") }
		local p = { icon = "map:target", color = color, glow = glow, grow = grow }
		Pins.ApplyLook(f, p, Pins.WorldPinSize(p, scale))
	end)

	Pins.ReadLook()
	local foot = tonumber(f.footPx) or 40
	local k = min(0.6, 34 / max(1, foot))
	f:SetScale(k)
	f:SetAlpha(1)
	f:ClearAllPoints()
	f:SetPoint("CENTER", art, "TOPLEFT", PIN_AT[1] * w / k, -PIN_AT[2] * h / k)
	f:Show()
end

local function paintArt(art, name)
	local values = valuesOf(name)
	local w, h = artSize(art)
	local pal = paintWindow(art, values, w, h)
	paintArrow(art, values, pal, w, h)
	paintPin(art, values, pal, w, h)
end


local function paintNew(art)
	if art.psNew then return end
	art.psNew = true
	local w, h = artSize(art)
	local plus = W.Tex(art, "ARTWORK", "plus", "textDim")
	plus:SetSize(16, 16)
	plus:SetPoint("CENTER", art, "CENTER", 0, 0)
	local inset, dash, gap = 12, 6, 4
	local function put(x, y, dw, dh)
		local t = W.Tex(art, "BORDER", "white", "textMuted")
		t:SetAlpha(0.55)
		t:SetSize(dw, dh)
		t:SetPoint("TOPLEFT", art, "TOPLEFT", x, -y)
	end
	for x = inset, w - inset - dash, dash + gap do
		put(x, inset, dash, 1)
		put(x, h - inset - 1, dash, 1)
	end
	for y = inset + dash + gap, h - inset - dash - gap, dash + gap do
		put(inset, y, 1, dash)
		put(w - inset - 1, y, 1, dash)
	end
end





local function classLabel(token)
	local names = LOCALIZED_CLASS_NAMES_MALE
	local n = type(names) == "table" and names[token]
	if type(n) == "string" then return n end
	return token:sub(1, 1) .. token:sub(2):lower()
end



local function usersOf(name)
	local classes = {}
	local map = ns.DB().classProfiles
	if type(map) == "table" then
		for token, n in pairs(map) do
			if n == name and type(token) == "string" then classes[#classes + 1] = classLabel(token) end
		end
	end
	table.sort(classes)
	return classes, Profiles().AccountProfile() == name
end


local function noteOf(name)
	if name == Profiles().Active() then return nil end
	local classes, account = usersOf(name)
	if #classes == 1 then return format(L["Every %s"], classes[1]) end
	if #classes > 1 then return format(L["%d classes"], #classes) end
	if account then return L["Whole account"] end
	return nil
end



local function whoOf(name)
	local who = {}
	if name == Profiles().Active() then who[#who + 1] = L["This character"] end
	local classes, account = usersOf(name)
	for _, c in ipairs(classes) do who[#who + 1] = format(L["Every %s"], c) end
	if account then who[#who + 1] = L["Whole account"] end
	return #who > 0 and table.concat(who, ", ") or nil
end

local function cardTip(name)
	local lines = { changedText(changedOf(name)) }
	local who = whoOf(name)
	if who then lines[#lines + 1] = format("%s: %s", L["Used by"], who) end
	lines[#lines + 1] = L["Click to see it below; Use switches to it."]
	return lines
end

local function cardChoices()
	local P = Profiles()
	local out = {}
	for i, name in ipairs(P.List()) do
		out[i] = { value = name, text = P.Label(name), note = noteOf(name) }
	end
	out[#out + 1] = { value = NEW, text = L["New profile"], draw = paintNew }
	return out
end








local PASTE_BOX_BYTES = 2500
local PASTE_MIN = 20

local function pasteBox(parent)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	e:SetMaxBytes(PASTE_BOX_BYTES)
	local parts, n, at = {}, 0, nil
	e:SetScript("OnChar", function(self, c)
		local now = GetTime()
		if now ~= at then
			at, parts, n = now, {}, 0
			self:SetScript("OnUpdate", ns.Safe(function(box)
				box:SetScript("OnUpdate", nil)
				if n < PASTE_MIN then
					PV.Check(box:GetText())
					return
				end
				local pasted = table.concat(parts, "", 1, n)
				parts, n = {}, 0
				box:SetText(format("%s\226\128\166 (%d KB)", pasted:gsub("%s", ""):sub(1, 40), math.ceil(#pasted / 1024)))
				box:ClearFocus()
				PV.Check(pasted)
			end))
		end
		n = n + 1
		parts[n] = c
	end)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetHeight(30)
	e:SetTextInsets(10, 10, 0, 0)
	Theme.Skin(e, "editbox")
	e.Hint = W.Text(e, "label", "textMuted")
	e.Hint:SetPoint("LEFT", e, "LEFT", 10, 0)
	e.Hint:SetPoint("RIGHT", e, "RIGHT", -10, 0)
	e.Hint:SetText(L["Paste a profile string here (Ctrl+V)"])
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, userInput)
		self.Hint:SetShown(self:GetText() == "")
		if userInput and at ~= GetTime() then PV.Check(self:GetText()) end
	end)
	return e
end



local function switchRow(parent, label, help, get, set, tip)
	local row = W.Toggle(parent, label, nil, help, nil, { get = get, set = function(v)
		set(v)
		relayout()
	end })
	return W.CompactRow(row, { tip = tip })
end



local function infoRow(parent, label, help)
	local row = W.CompactRow(W.InfoRow(parent, label, help))
	row.Value:ClearAllPoints()
	row.Value:SetPoint("RIGHT", row, "RIGHT", -PAD, 0)
	return row
end



local function newCard(parent, title)
	local c = W.SectionCard(parent)
	c:SetTitle(title)
	c.Count = W.Text(c.Header, "number", "textMuted")
	c.Count:SetPoint("LEFT", c.Title, "RIGHT", 8, 0)
	c.Count:Hide()
	c.Split = W.Divider(c, true)
	c.Split:Hide()
	return c
end



local function headerLink(parent, label, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	b.Label = W.Text(b, "label", "textDim")
	b.Label:SetText(label)
	b.Label:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.Chevron = W.Tex(b, "ARTWORK", "chevron-right", "textDim")
	b.Chevron:SetSize(9, 9)
	b.Chevron:SetPoint("LEFT", b.Label, "RIGHT", 4, 0)
	b:SetSize(floor(b.Label:GetStringWidth() + 13 + 0.5), 20)
	b:SetScript("OnEnter", function(self)
		W.Color(self.Label, "text")
		W.Color(self.Chevron, "text")
		W.Tooltip(self, "ANCHOR_TOP", tip)
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Label, "textDim")
		W.Color(self.Chevron, "textDim")
		W.HideTooltip(self)
	end)
	b:SetScript("OnClick", onClick)
	return b
end



local STATUS = { success = "check", danger = "close", warning = "info", info = "info" }
local function statusLine(parent)
	local s = CreateFrame("Frame", nil, parent)
	s.Icon = W.Tex(s, "ARTWORK", "check", "success")
	s.Icon:SetSize(12, 12)
	s.Icon:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -2)
	s.Text = text(s, "note", "textDim")
	s.Text:SetPoint("TOPLEFT", s, "TOPLEFT", 20, 0)
	s:Hide()
	return s
end

local function sourceLine(P)
	local source = P.Source()
	if source == "character" then return L["Only this character uses it."] end
	if source == "class" then return (L["Every %s uses it (the class's profile)."]):format(P.ClassName() or "") end
	return L["Every character on this account uses it, unless one has its own."]
end

local function profileChoices()
	local P = Profiles()
	local out = {}
	for i, name in ipairs(P.List()) do out[i] = { value = name, text = P.Label(name) } end
	return out
end

local layoutProfiles, layoutShare




local function overlay(v)
	local top = rawget(v, "TextLayer")
	if top then return top end
	top = CreateFrame("Frame", nil, v)
	top:SetAllPoints(v)
	top:SetFrameLevel(v:GetFrameLevel() + 6)
	v.TextLayer = top
	return top
end












local function partRow(v, side, c)
	local R = W.RowParts
	local row = R.settingRow(v, c.label, c.help)
	row.psId = c.id
	row.Box = W.Checkbox(row, function(box) PV.Tick(side, c.id, box:GetChecked()) end)
	row.Box:SetPoint("LEFT", row, "LEFT", PAD, 0)
	row.psExtras = { row.Box }
	row.Label:ClearAllPoints()
	row.Label:SetPoint("LEFT", row.Box, "RIGHT", 10, 0)
	row.Label:SetWordWrap(false)
	row.Chevron = W.Tex(row, "ARTWORK", "chevron-right", "textDim")
	row.Chevron:SetSize(12, 12)
	row.Chevron:SetPoint("RIGHT", row, "RIGHT", -PAD, 0)
	row.Count = W.Text(row, "label", "textMuted")
	row.Count:SetJustifyH("RIGHT")
	row.Count:SetPoint("RIGHT", row.Chevron, "LEFT", -8, 0)
	row:SetScript("OnClick", function() PV.Open(side, c.id) end)
	row:SetScript("OnEnter", W.RowEnter)
	row:SetScript("OnLeave", R.hideTip)
	row:Hide()
	return row
end

local function partRows(v, side)
	local out = {}
	for _, c in ipairs(Profiles().CATEGORIES or {}) do out[c.id] = partRow(v, side, c) end
	return out
end



local function listLine(v)
	local f = CreateFrame("Frame", nil, overlay(v))
	f:SetHeight(LINE)
	f.Name = W.Text(f, "label", "textDim")
	f.Was = W.Text(f, "label", "textMuted")
	f.Now = W.Text(f, "label", "text")
	for _, fs in ipairs({ f.Name, f.Was, f.Now }) do
		fs:SetWordWrap(false)
		fs:SetJustifyH("LEFT")
	end
	f.Arrow = W.Tex(f, "ARTWORK", "chevron-right", "textMuted")
	f.Arrow:SetSize(9, 9)
	return f
end



local PICKS = {
	{ L["All"], L["Tick every part."] },
	{ L["None"], L["Untick every part."], {} },
	{ L["Skin only"], L["Only Skin & colours."], { skin = true } },
	{ L["Skin & fonts"], L["Skin & colours and Fonts & text size."], { skin = true, fonts = true } },
}

local function pickButtons(card, side)
	local out = {}
	for i, p in ipairs(PICKS) do
		local b = W.Button(card.Header, p[1], function() PV.Pick(side, p[3]) end, { ghost = true, height = 22 })
		b.psTight = true
		W.SetButtonText(b, p[1])
		b.psTip, b.psTipLines = p[1], { p[2] }
		b:Hide()
		out[i] = b
	end
	return out
end

local function buildProfiles(v)
	local P = Profiles()

	v.ListCard = newCard(v, L["Profiles"])
	v.CharCard = newCard(v, L["This character"])
	v.CharWho = W.Text(v.CharCard.Header, "small", "textMuted")
	v.CharWho:SetPoint("RIGHT", v.CharCard.Header, "RIGHT", -PAD, 0)
	v.SelCard = newCard(v, "")
	v.SelChip = W.Chip(v.SelCard.Header)
	v.SelChip:Hide()
	v.ShareLink = headerLink(v.SelCard.Header, SHARE, L["Make a string of this profile to share it."], function() PV.Share(current()) end)

	v.CardRow = W.CompactRow(W.Cards(v, L["Profiles"], nil, cardChoices,
		L["Click a profile to see it below: Use switches to it. The last card makes a new one."], { get = lit, set = PV.Select }), { bare = true })
	v.Chips = {}

	v.Profile = W.Dropdown(v, L["Profile"], nil, profileChoices, L["The profile this character uses now."], nil,
		{ get = function() return P.Active() end, set = function(name) PV.Use(name) end })
	W.CompactRow(v.Profile, { tip = function() return { sourceLine(P), L["Pick another to switch to it."] } end })
	v.ForChar = switchRow(v, L["This character only"],
		L["This character keeps its own choice of profile. Off: it follows its class's profile, else the account's."],
		function() return P.ForCharacter() end, function(on) P.UseForCharacter(on) end)
	v.ForClass = switchRow(v, L["Whole class"],
		L["Every character of this class uses the profile in use, unless one has its own."],
		function() return P.ClassProfile() ~= nil end, function(on) P.UseForClass(on) end,
		function() return { (L["Every %s uses the profile in use, unless one has its own."]):format(P.ClassName() or "") } end)


	v.UsedBy = infoRow(v, L["Used by"], L["Who uses this profile: this character, a class (Whole class) or the whole account (every character without a profile of its own or its class's). Another character's own choice shows on that character."])
	v.Changed = infoRow(v, L["Settings changed"], L["The settings of this profile that are off their defaults."])


	v.Use = W.Button(v, L["Use"], function() PV.Use(current()) end, { primary = true, height = 24 })
	v.Use.psTip = L["Use this profile now."]
	v.Copy = W.Button(v, L["Copy"], function() PV.Edit("copy", current()) end, { height = 24 })
	v.Copy.psTip = L["Make a new profile from this one and use it."]
	v.Rename = W.Button(v, L["Rename"], function() PV.Edit("rename", current()) end, { height = 24 })
	v.Rename.psTip = L["Give this profile another name."]


	v.Key = W.Button(v, "", function(self, button)
		local name = current()
		if button == "RightButton" then
			Profiles().SetKey(name, nil)
		elseif PV.capturing then
			ns.Gamepad.StopCapture(nil)
		else
			PV.CaptureKey(name)
		end
	end, { height = 24 })
	v.Key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	v.Key.psTip = L["Its key"]
	v.Key.psTipLines = { L["Click, then press the key (or gamepad button) that switches to this profile; right-click takes it away. It works out of combat."] }
	v.Delete = W.Button(v, L["Delete"], nil, { danger = true, height = 24 })
	v.Delete.psTip = L["Delete this profile (asks first)."]
	v.Delete.psSetText = function(self, label)
		W.SetButtonText(self, label)
		self:ClearAllPoints()
		self:SetPoint("RIGHT", v, "TOPLEFT", (v.psActionsRight or 0), -(v.psActionsY or 0))
	end
	W.Confirm(v.Delete, L["Delete"], function() PV.Delete(current()) end)

	v.NameLabel = W.Text(overlay(v), "body", "rowLabel")
	v.NameLabel:SetWordWrap(false)
	v.NameBox = field(v, function() PV.CommitEdit() end)
	v.NameOK = W.Button(v, "", function() PV.CommitEdit() end, { primary = true, height = 24 })
	v.NameCancel = W.Button(v, L["Cancel"], function() PV.CancelEdit() end, { height = 24 })
	v.NameError = text(overlay(v), "note", "warning")

	v.StartFrom = W.Dropdown(v, L["Start from"], nil, function()
		return { { value = "current", text = L["Your current settings"] }, { value = "defaults", text = L["Defaults"] } }
	end, L["Your current settings: the new profile is a copy of the one in use, window positions, skin and all. Defaults: every setting at its default."], nil,
		{ get = function() return editor and editor.from or "current" end, set = function(from)
			if editor then editor.from = from end
			relayout()
		end })
	W.CompactRow(v.StartFrom)



	v.InstallCard = newCard(v, L["Install & updates"])
	v.InstallRows = {}
	local K = O().Kit
	for _, s in ipairs(v.psTab and v.psTab.sections or {}) do
		if s.name == L["Install & updates"] then
			for _, c in ipairs(s.controls) do
				if K.available(c) then
					local row = W.CompactRow(O().Control(v, c))
					v.cache[c] = row
					v.InstallRows[#v.InstallRows + 1] = row
				end
			end
		end
	end
	v.Refresh = function() return layoutProfiles(v) end
end

local function buildShare(v)
	v.MakeCard = newCard(v, L["Make a string"])
	v.ImportCard = newCard(v, L["Import"])
	v.ExportPicks = pickButtons(v.MakeCard, "export")
	v.ImportPicks = pickButtons(v.ImportCard, "import")

	v.From = W.Dropdown(v, L["From"], nil, profileChoices, L["The profile the string is made of."], nil, { get = source, set = function(name)
		shareFrom = name
		if exported then PV.Export() else relayout() end
	end })
	W.CompactRow(v.From)
	v.ExportRows = partRows(v, "export")
	v.ExportList = {}
	v.ExportNote = statusLine(v)





	v.CopyWell = CreateFrame("Frame", nil, v)
	v.CopyScroll = W.Scroll(v.CopyWell)
	v.CopyScroll:SetPoint("TOPLEFT", v.CopyWell, "TOPLEFT", 0, -COPY_PAD)
	v.CopyScroll:SetPoint("BOTTOMRIGHT", v.CopyWell, "BOTTOMRIGHT", 0, COPY_PAD)
	v.CopyScroll:EnableMouseWheel(false)
	v.CopyBox = W.ScrollChild(v.CopyScroll, W.CopyBox(v.CopyScroll, { lines = COPY_LINES, well = v.CopyWell }))
	v.CopyBox:SetTextInsets(10, 10, 0, 0)
	v.CopyWell:EnableMouse(true)
	v.CopyWell:SetScript("OnMouseUp", function() W.SelectCopy(v.CopyBox) end)
	v.CopyWell:Hide()



	v.CopyMeasure = W.Text(v, "label", "text")
	v.CopyMeasure:SetJustifyH("LEFT")
	v.CopyMeasure:SetWordWrap(true)
	v.CopyMeasure:SetNonSpaceWrap(true)
	v.CopyMeasure:Hide()
	v.Made = statusLine(v)
	v.ExportButton = W.Button(v, L["Make a string"], function() PV.Export() end, { primary = true, height = 24 })
	v.ExportButton.psTip = L["A line of text holding the parts ticked above, from the profile chosen, to paste anywhere."]

	v.PasteBox = pasteBox(v)
	v.Status = statusLine(v)
	v.ImportRows = partRows(v, "import")
	v.ImportList = {}
	v.Screen = text(overlay(v), "note", "warning")
	v.Dropped = text(overlay(v), "note", "warning")
	v.ImportNameLabel = W.Text(overlay(v), "body", "rowLabel")
	v.ImportNameLabel:SetText(L["Name"])
	v.ImportName = field(v, function() PV.ImportNew() end)
	v.ImportNew = W.Button(v, L["Import as new"], function() PV.ImportNew() end, { primary = true, height = 24 })
	v.ImportNew.psTip = L["A new profile with the string's settings in the parts ticked, every other setting at its default. Nolvus switches to it."]
	v.ImportHere = W.Button(v, L["Apply to current"], function() PV.ImportHere() end, { height = 24 })
	v.ImportHere.psTip = L["The string's settings in the parts ticked into the profile in use; everything else stays as it is. Asks first."]
	v.ImportCancel = W.Button(v, L["Clear"], function() PV.ClearImport() end, { ghost = true, height = 24 })
	v.ImportCancel.psTip = L["Empty the box."]
	v.ImportError = text(overlay(v), "note", "warning")
	v.Done = statusLine(v)
	v.UndoButton = W.Button(v, L["Undo"], function() PV.Undo() end, { ghost = true, height = 24 })
	v.UndoButton.psTight = true
	W.SetButtonText(v.UndoButton, L["Undo"])
	W.Color(v.UndoButton.Label, "accent")
	v.UndoButton.psTip, v.UndoButton.psTipLines = L["Undo"], { L["Puts back what that import changed."] }
	v.UndoButton:Hide()
	v.Refresh = function() return layoutShare(v) end
end

function PV.Build(v)
	local name = v.psTab and v.psTab.name or PROFILES
	views[name] = v
	if name == SHARE then buildShare(v) else buildProfiles(v) end
	v:HookScript("OnShow", function() if v.psDirty then relayout() end end)
end





local function place(v, region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", v, "TOPLEFT", x, -y)
end


local function line(v, fs, s, width, x, y)
	fs:SetShown(s ~= nil)
	if not s then return y end
	fs:SetText(s)
	fs:SetWidth(width - 2 * PAD)
	place(v, fs, x + PAD, y + 10)
	return y + fs:GetStringHeight() + 20
end


local function status(v, s, msg, kind, width, x, y)
	s:SetShown(msg ~= nil)
	if not msg then return y end
	local glyph = STATUS[kind]
	s.Icon:SetShown(glyph ~= nil)
	if glyph then
		s.Icon:SetTexture(Theme.Media(glyph))
		W.Color(s.Icon, kind == "info" and "textMuted" or kind)
	end
	s.Text:ClearAllPoints()
	s.Text:SetPoint("TOPLEFT", s, "TOPLEFT", glyph and 20 or 0, 0)
	s.Text:SetWidth(width - 2 * PAD - (glyph and 20 or 0))
	s.Text:SetText(msg)
	W.Color(s.Text, kind == "danger" and "danger" or "textDim")
	local h = max(14, s.Text:GetStringHeight())
	s:SetSize(width - 2 * PAD, h)
	place(v, s, x + PAD, y + 11)
	return y + h + 22
end


local function setRow(v, row, x, y, w)
	W.LayoutRow(row, w)
	if row.Refresh then row:Refresh() end
	place(v, row, x, y)
	row:Show()
end



local function halves(v, split, list, x, y, width)
	local shown = {}
	for _, r in ipairs(list) do if r == false or r:IsShown() then shown[#shown + 1] = r end end
	if #shown == 0 then
		split:Hide()
		return y
	end
	local two = width >= STACK_BELOW
	local half = two and floor((width - 1) / 2) or width
	local top = y
	for i, r in ipairs(shown) do
		local col = two and (i - 1) % 2 or 0
		if r then setRow(v, r, x + col * (half + 1), y, half) end
		if not two or col == 1 or i == #shown then y = y + ROW end
	end
	split:SetShown(two)
	if two then
		split:ClearAllPoints()
		split:SetPoint("TOPLEFT", v, "TOPLEFT", x + half, -top)
		split:SetHeight(y - top)
	end
	return y
end


local function openCard(card, title, n, x, y)
	card.psTop = y
	if title then card:SetTitle(title) end
	card.Count:SetShown(n ~= nil)
	if n then
		card.Count:SetText(n)
		card.Count:ClearAllPoints()
		card.Count:SetPoint("LEFT", card.Title, "LEFT", math.ceil(W.TextWidth(card.Title)) + 8, 0)
	end
	return y + card.RowsTop
end

local function closeCard(card, x, y, width)
	return card.psTop + card:Place(x, card.psTop, width, y - card.psTop - card.RowsTop)
end



local function decorateCards(v)
	local P = Profiles()
	local active = P.Active()
	local cards = v.CardRow.psCardBy
	for _, chip in pairs(v.Chips) do chip:Hide() end
	for _, name in ipairs(P.List()) do
		local card = cards[name]
		if card and card:IsShown() then
			card.psTipLines = cardTip(name)
			if name == active then
				local chip = v.Chips[card]
				if not chip then
					chip = W.Chip(card)
					v.Chips[card] = chip
				end
				W.SetChip(chip, L["In use"], "success")





				chip:ClearAllPoints()
				chip:SetPoint("BOTTOMLEFT", card.Art, "BOTTOMLEFT", 6, 6)
				chip:SetFrameLevel(card.Art:GetFrameLevel() + 10)
				card.Name:SetWidth(max(20, card:GetWidth() - 20))
			end
			paintArt(card.Art, name)
		end
	end
end



local function placeActions(v, P, name, x, y, width)
	local active = name == P.Active()
	local fixed = name == P.DEFAULT
	v.Use:SetShown(not active)
	v.Copy:Show()
	v.Rename:SetShown(not fixed)
	local key = P.Key and P.Key(name)
	W.SetButtonText(v.Key, PV.capturing == name and L["Press a key..."] or key and (L["Key: %s"]):format(keyName(key)) or L["Set a key"])
	v.Key:SetShown(P.SetKey ~= nil)
	v.Delete:SetShown(not fixed and not active)

	if v.psActionsFor ~= name then
		v.psActionsFor = name
		v.Delete.psArmed = nil
		W.SetButtonText(v.Delete, L["Delete"])
	end
	local left = x + PAD
	for _, b in ipairs({ v.Use, v.Copy, v.Rename, v.Key }) do
		if b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint("LEFT", v, "TOPLEFT", left, -(y + ROW / 2))
			left = left + b:GetWidth() + 8
		end
	end
	v.psActionsRight, v.psActionsY = x + width - PAD, y + ROW / 2
	v.Delete:ClearAllPoints()
	v.Delete:SetPoint("RIGHT", v, "TOPLEFT", v.psActionsRight, -v.psActionsY)
end


local function placeEditor(v, P, x, y, width)
	local action
	if editor.mode == "rename" then
		action = L["Rename"]
	elseif editor.mode == "copy" then
		action = L["Copy"]
	else
		action = L["Create"]
	end
	W.SetButtonText(v.NameOK, action)
	v.NameLabel:SetText(L["Name"])
	v.NameCancel:ClearAllPoints()
	v.NameCancel:SetPoint("RIGHT", v, "TOPLEFT", x + width - PAD, -(y + ROW / 2))
	v.NameOK:ClearAllPoints()
	v.NameOK:SetPoint("RIGHT", v.NameCancel, "LEFT", -8, 0)
	local lw = math.ceil(W.TextWidth(v.NameLabel))
	v.NameLabel:SetWidth(lw + 2)
	v.NameLabel:ClearAllPoints()
	v.NameLabel:SetPoint("LEFT", v, "TOPLEFT", x + PAD, -(y + ROW / 2))
	local buttons = v.NameOK:GetWidth() + 8 + v.NameCancel:GetWidth()
	v.NameBox:SetWidth(max(140, min(320, width - 2 * PAD - lw - 16 - buttons - 16)))
	v.NameBox:ClearAllPoints()
	v.NameBox:SetPoint("LEFT", v.NameLabel, "RIGHT", 14, 0)
end

local function layoutSelected(v, P, x, y, width)
	local card = v.SelCard
	local editing = editor ~= nil
	local name = current()
	local title
	if editing and editor.mode == "new" then
		title = L["New profile"]
	elseif editing and editor.mode == "copy" then
		title = (L["Copy of %s"]):format(P.Label(editor.subject))
	elseif editing then
		title = (L["Rename %s"]):format(P.Label(editor.subject))
	else
		title = P.Label(name)
	end
	y = openCard(card, title, nil, x, y)

	local tw = math.ceil(W.TextWidth(card.Title))
	card.Title:SetWidth(min(tw + 2, floor(width * 0.5)))
	local inUse = not editing and name == P.Active()
	v.SelChip:SetShown(inUse)
	if inUse then
		W.SetChip(v.SelChip, L["In use"], "success")
		v.SelChip:ClearAllPoints()
		v.SelChip:SetPoint("LEFT", card.Header, "LEFT", PAD + min(tw, floor(width * 0.5)) + 10, 0)
	end
	v.ShareLink:SetShown(not editing)
	v.ShareLink:ClearAllPoints()
	v.ShareLink:SetPoint("RIGHT", card.Header, "RIGHT", -PAD, 0)


	v.UsedBy:SetShown(not editing)
	v.Changed:SetShown(not editing)
	if editing then
		card.Split:Hide()

		v.StartFrom:SetShown(editor.mode == "new")
		if editor.mode == "new" then
			setRow(v, v.StartFrom, x, y, width)
			y = y + ROW
		end
	else
		v.StartFrom:Hide()
		v.UsedBy.Value:SetText(whoOf(name) or "\226\128\148")
		local n = changedOf(name)
		v.Changed.Value:SetText(n > 0 and tostring(n) or L["None"])
		y = halves(v, card.Split, { v.UsedBy, v.Changed }, x, y, width)
	end
	for _, b in ipairs({ v.Use, v.Copy, v.Rename, v.Key, v.Delete }) do b:SetShown(not editing) end
	for _, r in ipairs({ v.NameLabel, v.NameBox, v.NameOK, v.NameCancel }) do r:SetShown(editing) end
	if editing then placeEditor(v, P, x, y, width) else placeActions(v, P, name, x, y, width) end
	y = y + ROW
	y = line(v, v.NameError, editorError or keyNote, width, x, y)
	return closeCard(card, x, y, width)
end

function layoutProfiles(v)
	v.psDirty = nil
	local P = Profiles()
	if selected and not P.Exists(selected) then selected = nil end
	local width = bodyWidth()
	local x, y = SH.pad, 16
	local names = P.List()

	local card = v.ListCard
	y = openCard(card, nil, #names, x, y)
	local h = W.LayoutRow(v.CardRow, width)
	if v.CardRow.Refresh then v.CardRow:Refresh() end
	place(v, v.CardRow, x, y)
	v.CardRow:Show()
	decorateCards(v)
	y = closeCard(card, x, y + h, width) + GAP

	card = v.CharCard
	y = openCard(card, nil, nil, x, y)
	local me = UnitName and UnitName("player")
	local class = P.ClassName()
	v.CharWho:SetText(me and class and format(L["%s, %s"], me, class) or me or class or "")
	v.ForClass:SetShown(class ~= nil)
	y = halves(v, card.Split, class and { v.Profile, v.ForChar, v.ForClass, false } or { v.Profile, v.ForChar }, x, y, width)
	y = closeCard(card, x, y, width) + GAP

	y = layoutSelected(v, P, x, y, width)

	card = v.InstallCard
	card:SetShown(#v.InstallRows > 0)
	if #v.InstallRows > 0 then
		y = openCard(card, nil, nil, x, y + GAP)
		y = halves(v, card.Split, v.InstallRows, x, y, width)
		y = closeCard(card, x, y, width)
	end
	return y + 24
end


local function placePicks(card, list, shown)
	local right = -PAD
	for i = #list, 1, -1 do
		local b = list[i]
		b:SetShown(shown)
		b:ClearAllPoints()
		b:SetPoint("RIGHT", card.Header, "RIGHT", right, 0)
		right = right - b:GetWidth() - 2
	end
end


local function setPartRow(v, row, e, x, y, w)
	row:SetSize(w, ROW)
	row.Count:SetText(e.count or "")
	local right = PAD + 12 + 8 + math.ceil(W.TextWidth(row.Count)) + 12
	row.Label:SetWidth(max(20, w - PAD - row.Box:GetWidth() - 10 - right))
	row.Box:SetChecked(e.ticked and true or false)
	row.Box:SetEnabled(e.enabled ~= false)
	row:SetAlpha(e.enabled == false and 0.45 or 1)
	row.Chevron:SetTexture(Theme.Media(e.open and "chevron-down" or "chevron-right"))
	row.psOpen = e.open and true or nil
	place(v, row, x, y)
	row:Show()
end




local function listItems(paths, values)
	local P = Profiles()
	local items, names = {}, {}
	for i, path in ipairs(paths) do
		local label, where = P.LabelOf(path)
		local was, now = values(path)
		items[i] = { path = path, label = label, where = where, was = was, now = now }
		names[label] = (names[label] or 0) + 1
	end
	for _, it in ipairs(items) do
		it.name = names[it.label] > 1 and it.where and (L["%s (%s)"]):format(it.label, it.where) or it.label
	end
	table.sort(items, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		return a.path < b.path
	end)
	return items
end




local function layoutList(v, pool, items, compare, x, y, width)
	local w = width - 2 * PAD
	local wasX = floor(w * 0.44)
	local nowX = compare and floor(w * 0.72) or wasX
	local shown = min(#items, LIST_MAX)
	local n = shown + (#items > shown and 1 or 0)
	y = y + 6
	for i = 1, n do
		local f = pool[i]
		if not f then
			f = listLine(v)
			pool[i] = f
		end
		f:SetWidth(w)
		f.Name:ClearAllPoints()
		f.Name:SetPoint("LEFT", f, "LEFT", 28, 0)
		local item = items[i]
		local values = i <= shown and not item.note
		if not values then
			f.Name:SetWidth(w - 28)
			f.Name:SetText(item and item.note or (L["and %d more"]):format(#items - shown))
		else
			f.Name:SetWidth(max(20, wasX - 28 - 12))
			f.Name:SetText(item.name)
			f.Now:ClearAllPoints()
			f.Now:SetPoint("LEFT", f, "LEFT", nowX, 0)
			f.Now:SetWidth(max(20, w - nowX))
			f.Now:SetText(item.now)
			if compare then
				f.Was:ClearAllPoints()
				f.Was:SetPoint("LEFT", f, "LEFT", wasX, 0)
				f.Was:SetWidth(max(20, nowX - wasX - 24))
				f.Was:SetText(item.was)
				f.Arrow:ClearAllPoints()
				f.Arrow:SetPoint("RIGHT", f, "LEFT", nowX - 8, 0)
			end
		end
		f.Now:SetShown(values)
		f.Was:SetShown(compare and values)
		f.Arrow:SetShown(compare and values)
		place(v, f, x + PAD, y)
		f:Show()
		y = y + LINE
	end
	for i = n + 1, #pool do pool[i]:Hide() end
	return y + 6
end





local function layoutChecklist(v, card, entries, pool, items, compare, x, y, width)
	local two = width >= STACK_BELOW
	local half = two and floor((width - 1) / 2) or width
	local per = two and 2 or 1
	card.psSplits = card.psSplits or {}
	local splits, used, listed = card.psSplits, 0, false
	for i = 1, #entries, per do
		local top, open = y, false
		for k = 0, per - 1 do
			local e = entries[i + k]
			if e then
				setPartRow(v, e.row, e, x + k * (half + 1), y, half)
				open = open or e.open
			end
		end
		y = y + ROW
		if two then
			used = used + 1
			local s = splits[used]
			if not s then
				s = W.Divider(card, true)
				splits[used] = s
			end
			s:ClearAllPoints()
			s:SetPoint("TOPLEFT", v, "TOPLEFT", x + half, -top)
			s:SetHeight(ROW)
			s:Show()
		end
		if open and items then
			y = layoutList(v, pool, items, compare, x, y, width)
			listed = true
		end
	end
	for i = used + 1, #splits do splits[i]:Hide() end
	if not listed then for _, f in ipairs(pool) do f:Hide() end end
	return y
end


local function hideChecklist(card, rows, pool)
	for _, row in pairs(rows) do row:Hide() end
	for _, s in ipairs(card.psSplits or {}) do s:Hide() end
	for _, f in ipairs(pool) do f:Hide() end
end







local function layoutCopy(v, x, y, width)
	local w = width - 2 * PAD
	local bw = w - W.ScrollBarRoom(v.CopyScroll)
	local m = v.CopyMeasure
	m:SetWidth(max(1, bw - 20))
	if m:GetText() ~= exported then m:SetText(exported) end
	local line = m:GetLineHeight() or 16
	local content = floor(max(m:GetStringHeight(), line) + 0.5)
	local view = min(content, floor(COPY_LINES * line + 0.5))
	v.CopyBox:SetWidth(bw)
	v.CopyWell:SetSize(w, view + 2 * COPY_PAD)
	W.SetScrollContent(v.CopyScroll, content, view)
	v.psCopyTop = y
	place(v, v.CopyWell, x + PAD, y)
	return y + view + 2 * COPY_PAD
end





local function layoutMake(v, P, x, y, width)
	local card = v.MakeCard
	y = openCard(card, nil, nil, x, y)
	placePicks(card, v.ExportPicks, true)
	y = halves(v, card.Split, { v.From }, x, y, width)
	local mine = P.Portable(source()) or {}
	local by = {}
	for path in pairs(mine) do
		local id = P.CategoryOf(path)
		if id then
			by[id] = by[id] or {}
			by[id][#by[id] + 1] = path
		end
	end
	local entries = {}
	for _, c in ipairs(P.CATEGORIES) do
		local n = by[c.id] and #by[c.id] or 0
		entries[#entries + 1] = { row = v.ExportRows[c.id], ticked = exportPick[c.id], open = exportOpen == c.id,
			count = n > 0 and count(n, L["1 setting"], L["%d settings"]) or L["At defaults"] }
	end
	local items = exportOpen and listItems(by[exportOpen] or {}, function(path) return nil, P.ValueText(path, mine[path]) end)
	if items and #items == 0 then items = { { note = L["Every setting here is at its default, so taking this part puts the defaults back."] } } end
	y = layoutChecklist(v, card, entries, v.ExportList, items, false, x, y, width)
	y = status(v, v.ExportNote, not exportPick.positions and L["Window positions stay out unless you tick them: on another screen, frames you dragged can land in odd places."] or nil,
		"info", width, x, y)
	local made = exported ~= nil
	v.CopyWell:SetShown(made)
	if made then y = layoutCopy(v, x, y + 12, width) end

	local msg, kind
	if made then
		if exportedCount == 0 then
			msg, kind = L["No settings in it: the parts ticked are at their defaults, so taking it puts the defaults back."], "warning"
		else
			msg, kind = (L["%s of %s. Selected for you: copy it with Ctrl+C, then share it anywhere."]):format(
				count(exportedCount, L["1 setting"], L["%d settings"]), P.Label(exportedFrom)), "success"
		end
	elseif exportError then
		msg, kind = exportError, "danger"
	else
		msg = L["Tick the parts to share and pick the profile, then make the string."]
	end
	local bw = v.ExportButton:GetWidth()
	local top = y
	y = status(v, v.Made, msg, kind, width - bw - 16, x, y)
	v.ExportButton:ClearAllPoints()
	v.ExportButton:SetPoint("RIGHT", v, "TOPLEFT", x + width - PAD, -(top + ROW / 2))
	y = max(y, top + ROW)
	return closeCard(card, x, y, width)
end




local function layoutImport(v, P, x, y, width)
	local card = v.ImportCard
	y = openCard(card, nil, nil, x, y)
	local has = preview ~= nil
	placePicks(card, v.ImportPicks, has)
	v.PasteBox:SetWidth(width - 2 * PAD)
	place(v, v.PasteBox, x + PAD, y + 12)
	y = y + 12 + v.PasteBox:GetHeight()
	hideChecklist(card, v.ImportRows, v.ImportList)
	if has then
		local list = P.Changes(preview)
		local by = changesBy(list)
		local n = #list
		local active = P.Label(P.Active())
		local differ
		if n == 0 then
			differ = L["the same as yours"]
		elseif n == 1 then
			differ = (L["1 differs from %s"]):format(active)
		else
			differ = (L["%d differ from %s"]):format(n, active)
		end
		local msg = table.concat({ preview.name and P.Label(preview.name) or L["A profile"], count(preview.count, L["1 setting"], L["%d settings"]), differ }, DOT)
		y = status(v, v.Status, msg, "success", width, x, y)
		local entries = {}
		for _, id in ipairs(preview.order) do
			local k = by[id] and #by[id] or 0
			local can = takeable(id, by)
			if not can then importPick[id] = false end
			entries[#entries + 1] = { row = v.ImportRows[id], ticked = importPick[id], enabled = can, open = importOpen == id,
				count = k > 0 and count(k, L["1 change"], L["%d changes"]) or L["Same as yours"] }
		end
		local items
		if importOpen then
			local theirs, paths = {}, {}
			for i, ch in ipairs(by[importOpen] or {}) do
				paths[i] = ch.path
				theirs[ch.path] = ch.theirs
			end
			items = listItems(paths, function(path) return P.ValueText(path, ns.Get(path)), P.ValueText(path, theirs[path]) end)
			if #items == 0 then items = { { note = L["Nothing here differs from yours."] } } end
		end
		y = layoutChecklist(v, card, entries, v.ImportList, items, true, x, y, width)
		y = line(v, v.Screen, preview.otherScreen and L["The positions were made on another screen or UI scale, so Window positions starts unticked: tick it to take them anyway."] or nil,
			width, x, y)
		local dropped
		if #preview.dropped > 0 then
			local names = {}
			for i = 1, min(8, #preview.dropped) do names[i] = preview.dropped[i] end
			dropped = (L["Left out, as this Nolvus has no such setting or the value does not fit: %s"]):format(table.concat(names, ", "))
			if #preview.dropped > #names then dropped = dropped .. ", " .. (L["and %d more"]):format(#preview.dropped - #names) end
		end
		y = line(v, v.Dropped, dropped, width, x, y)

		v.ImportNameLabel:ClearAllPoints()
		v.ImportNameLabel:SetPoint("LEFT", v, "TOPLEFT", x + PAD, -(y + ROW / 2))
		v.ImportNew:ClearAllPoints()
		v.ImportNew:SetPoint("RIGHT", v, "TOPLEFT", x + width - PAD, -(y + ROW / 2))
		v.ImportHere:ClearAllPoints()
		v.ImportHere:SetPoint("RIGHT", v.ImportNew, "LEFT", -8, 0)
		v.ImportCancel:ClearAllPoints()
		v.ImportCancel:SetPoint("RIGHT", v.ImportHere, "LEFT", -8, 0)
		local buttons = v.ImportNew:GetWidth() + v.ImportHere:GetWidth() + v.ImportCancel:GetWidth() + 16
		local lw = floor(W.TextWidth(v.ImportNameLabel) + 12)
		v.ImportName:SetWidth(max(120, min(280, width - 2 * PAD - lw - buttons - 24)))
		v.ImportName:ClearAllPoints()
		v.ImportName:SetPoint("LEFT", v.ImportNameLabel, "RIGHT", 12, 0)
		y = y + ROW
	else
		for _, fs in ipairs({ v.Screen, v.Dropped }) do fs:Hide() end

		local top = y
		y = status(v, v.Status, refusal, "danger", width - v.ImportCancel:GetWidth() - 16, x, y)
		if refusal then
			v.ImportCancel:ClearAllPoints()
			v.ImportCancel:SetPoint("RIGHT", v, "TOPLEFT", x + width - PAD, -(top + ROW / 2))
			y = max(y, top + ROW)
		end
	end
	for _, r in ipairs({ v.ImportNameLabel, v.ImportName, v.ImportNew, v.ImportHere }) do r:SetShown(has) end
	v.ImportCancel:SetShown(has or refusal ~= nil)
	y = line(v, v.ImportError, importError, width, x, y)

	local canUndo = undo ~= nil and importDone ~= nil
	v.UndoButton:SetShown(canUndo)
	local top = y
	y = status(v, v.Done, importDone, "success", width - (canUndo and v.UndoButton:GetWidth() + 16 or 0), x, y)
	if canUndo then
		v.UndoButton:ClearAllPoints()
		v.UndoButton:SetPoint("RIGHT", v, "TOPLEFT", x + width - PAD, -(top + ROW / 2))
		y = max(y, top + ROW)
	end
	return closeCard(card, x, y + 4, width)
end

function layoutShare(v)
	v.psDirty = nil
	local P = Profiles()
	local width = bodyWidth()
	local x, y = SH.pad, 16
	y = layoutMake(v, P, x, y, width) + GAP
	y = layoutImport(v, P, x, y, width)
	return y + 24
end


function PV.Shown()
	local out = {}
	local v, s = views[PROFILES], views[SHARE]
	if v then
		local cards = {}
		for _, name in ipairs(Profiles().List()) do
			local card = v.CardRow.psCardBy[name]
			if card and card:IsShown() then
				local chip = v.Chips[card]
				local note = card.Note:IsShown() and card.Note:GetText() or ""
				cards[#cards + 1] = { name = card.Name:GetText(), inUse = chip ~= nil and chip:IsShown(), lit = card.Check:IsShown(),
					note = note ~= "" and note or nil }
			end
		end
		local new = v.CardRow.psCardBy[NEW]
		local actions = {}
		for _, k in ipairs({ "Use", "Copy", "Rename", "Delete" }) do
			if v[k]:IsShown() then actions[#actions + 1] = k end
		end
		out.cards, out.newCard, out.newLit = cards, new ~= nil and new:IsShown(), new ~= nil and new.Check:IsShown()
		out.inUse = v.Profile.Button.Label:GetText()
		out.source = v.Profile.psTipFn(v.Profile)[1]
		out.who = v.CharWho:GetText()
		out.selected = v.SelCard.Title:GetText()
		out.selectedInUse = v.SelChip:IsShown()
		out.usedBy = v.UsedBy:IsShown() and v.UsedBy.Value:GetText() or nil
		out.changed = v.Changed:IsShown() and v.Changed.Value:GetText() or nil
		out.actions = actions
		out.delete = v.Delete.Label:GetText()
		out.editing = editor and editor.mode or nil
		out.startFrom = v.StartFrom:IsShown() and v.StartFrom.Button.Label:GetText() or nil
		out.editorError = v.NameError:IsShown() and v.NameError:GetText() or nil
	end
	if s then

		local function parts(rows)
			local list = {}
			for _, c in ipairs(Profiles().CATEGORIES or {}) do
				local row = rows[c.id]
				if row and row:IsShown() then
					list[#list + 1] = { id = c.id, label = row.Label:GetText(), count = row.Count:GetText(), ticked = row.Box:GetChecked() and true or false,
						enabled = row.Box:IsEnabled() and true or false, open = row.psOpen or false }
				end
			end
			return list
		end

		local function lines(pool)
			local list = {}
			for _, f in ipairs(pool) do
				if f:IsShown() then
					local t = f.Name:GetText()
					if f.Now:IsShown() then t = t .. ": " .. (f.Was:IsShown() and f.Was:GetText() .. " > " or "") .. f.Now:GetText() end
					list[#list + 1] = t
				end
			end
			return list
		end
		out.from = s.From.Button.Label:GetText()
		out.exported = exported
		out.exportParts, out.exportList = parts(s.ExportRows), lines(s.ExportList)
		out.note = s.ExportNote:IsShown() and s.ExportNote.Text:GetText() or nil



		out.copy = s.CopyWell:IsShown() and { view = s.CopyScroll.psView, wellH = s.CopyWell:GetHeight(), well = s.CopyWell:GetWidth(), content = s.CopyBox:GetHeight(),
			width = s.CopyBox:GetWidth(), whole = s.CopyBox:GetText() == exported, scrolls = s.CopyScroll:GetScrollChild() == s.CopyBox and s.CopyBox:GetParent() == s.CopyScroll } or nil
		out.copyNote = s.Made:IsShown() and s.Made.Text:GetText() or nil
		out.preview = s.Status:IsShown() and not refusal and s.Status.Text:GetText() or nil
		out.importParts, out.importList = parts(s.ImportRows), lines(s.ImportList)
		out.picks = s.ImportPicks[1]:IsShown()
		out.screen = s.Screen:IsShown() and s.Screen:GetText() or nil
		out.dropped = s.Dropped:IsShown() and s.Dropped:GetText() or nil
		out.refusal = s.Status:IsShown() and refusal and s.Status.Text:GetText() or nil
		out.done = s.Done:IsShown() and s.Done.Text:GetText() or nil
		out.undo = s.UndoButton:IsShown()
		out.importName = s.ImportName:IsShown() and s.ImportName:GetText() or nil
	end
	return out
end

local function changed()
	if busy then return end
	for _, v in pairs(views) do
		if v:IsVisible() then return relayout() end
		v.psDirty = true
	end
end
ns.On("PROFILES_CHANGED", changed)



ns.On("SETTING_CHANGED", changed)
if Theme.OnChanged then Theme.OnChanged(changed) end

ns.RegisterOptions({ page = PAGE, key = "profiles", icon = "layers", order = 64, group = "setup", new = "0.3.8", tab = PROFILES,
	subtitle = L["Named sets of settings: one per character, class or the whole account, and strings to share them."],
	search = L["profile, profiles, export, import, share, string, copy settings, backup, per character, alts, class, switch, rename, delete"],
	custom = PV.Build, controls = {} })
ns.RegisterOptions({ page = PAGE, key = "profiles", tab = SHARE, controls = {} })
