-- The Studio Writer page: a section of the hub at the rail's foot, above
-- Import (UI.RegisterSection with `foot`; `/nolvus studio` and SHOW_STUDIO
-- open it). Write a guide in the guide format (Core/Studio.lua compiles and
-- plays it), with lines from what the Recorder wrote down and from where you
-- stand.
--
--   Sidebar: New guide, then your drafts (newest first).
--   Write: the draft's text; Check, Save & play, Copy text, Share string,
--     Delete; add a step, the place you stand on, your target.
--   From the recorder: your recorded play sessions. Make a new guide from
--     one, or add its quests, objectives, flights and hearths one by one at
--     the line you were on.
--   Cheat sheet: the guide format in short.

local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs = string.format, math.floor, math.max, math.min, ipairs

local SV = {}
UI.Studio = SV

local KEY = "Studio"
local DOT = "  \194\183  "
local ROW_H = 30

local hub, root
local tab = "write"
local current -- the draft shown
local cursor -- where the editor's cursor last stood
local statusText, statusColor
local sessions, sessionAt -- the recorder tab's sessions, and the one open
local pages, parts = {}, { write = {}, record = {}, help = {} }

local function S() return ns.Studio end

local function rerender()
	local P = UI.Picker
	if P and P.Render then P.Render() end
end

local function mainWidth()
	local w = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 0
	if w <= 0 then w = 878 end
	return w - SH.pad * 2
end

local function oneLine(fs)
	fs:SetWordWrap(false)
	fs:SetJustifyH("LEFT")
	return fs
end

local function wrapped(fs)
	fs:SetWordWrap(true)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	return fs
end

local function setStatus(text, color)
	statusText, statusColor = text, color or "textDim"
	local fs = parts.write.Status
	if fs then
		fs:SetText(text or "")
		W.Color(fs, statusColor)
	end
end

-- The draft shown: kept, else the newest, else a new one.
local function ensureDraft()
	local St = S()
	if not St then return nil end
	if current and St.Draft(current) then return current end
	local list = St.Drafts()
	current = list[1] and list[1].key or St.NewDraft()
	cursor = nil
	return current
end

---------------------------------------------------------------------------
-- Writing
---------------------------------------------------------------------------

local function editor() return parts.write.Edit end

local function summary(def, warnings)
	local out = { format(L["Ready: %s"], def.title) }
	out[#out + 1] = #def.steps == 1 and L["1 step"] or format(L["%d steps"], #def.steps)
	out[#out + 1] = def.minLevel == def.maxLevel and format(L["level %d"], def.minLevel) or format(L["levels %d\226\128\147%d"], def.minLevel, def.maxLevel)
	if def.zoneName then out[#out + 1] = def.zoneName end
	local s = table.concat(out, DOT)
	if warnings and warnings[1] then s = s .. "\n" .. warnings[1] .. (#warnings > 1 and format(L[" (and %d more)"], #warnings - 1) or "") end
	return s
end

local function errorText(errors)
	local shown = {}
	for i = 1, min(3, #errors) do shown[i] = errors[i] end
	local s = table.concat(shown, "\n")
	if #errors > 3 then s = s .. "\n" .. format(L["... and %d more."], #errors - 3) end
	return s
end

function SV.Check()
	local e = editor()
	if not (e and S()) then return end
	local def, errors, warnings = S().Compile(e:GetText())
	if def then setStatus(summary(def, warnings), "success") else setStatus(errorText(errors), "warning") end
end

function SV.Play()
	local e = editor()
	if not (e and S()) then return end
	local ok, errors, id = S().Play(e:GetText(), current)
	if not ok then
		setStatus(errorText(errors), "warning")
		return
	end
	local G = ns.Guides and ns.Guides.Get(id)
	setStatus(format(L["Saved and playing: %s. It is in the guide menu under Imported, and comes back every time you log in."], G and G.title or id), "success")
	local E = ns.Engine
	if E and E.OpenTab then E.OpenTab(id, true) end
	ns.Fire("SHOW_FRAME")
	rerender()
end

function SV.CopyText()
	local e = editor()
	if e and UI.ShowCopy then UI.ShowCopy(L["Your guide's text"], e:GetText()) end
end

function SV.Share()
	local e = editor()
	if not (e and S()) then return end
	local s, why = S().ShareString(e:GetText())
	if not s then
		setStatus(why, "warning")
		return
	end
	setStatus(L["Anyone with Nolvus Guides can paste this string on the Import page."], "success")
	if UI.ShowCopy then UI.ShowCopy(L["Import string"], s) end
end

function SV.Delete()
	if not (current and S()) then return end
	S().DeleteDraft(current)
	current, cursor = nil, nil
	setStatus(nil)
	rerender()
end

-- Puts lines after the line the cursor was on (or at the end).
function SV.Insert(lines)
	local e = editor()
	if not (e and current) then return end
	local text = e:GetText()
	local pos = min(cursor or #text, #text)
	local nl = text:find("\n", pos + 1, true)
	local new, at
	if nl then
		new = text:sub(1, nl) .. lines .. "\n" .. text:sub(nl + 1)
		at = nl + #lines
	else
		local sep = (text ~= "" and text:sub(-1) ~= "\n") and "\n" or ""
		new = text .. sep .. lines .. "\n"
		at = #new - 1
	end
	e:SetText(new)
	e:SetCursorPosition(at)
	cursor = at
	S().SaveDraft(current, new)
end

local function zoneHere()
	local e = editor()
	if not e then return nil end
	local text = e:GetText()
	return S().ZoneAt(text, min(cursor or #text, #text))
end

function SV.InsertHere()
	local p = S().PlayerPoint()
	if not (p and p.x) then
		setStatus(L["Your place on the map is not known here."], "warning")
		return
	end
	local line = "  goto " .. S().XY(p.x, p.y)
	if p.map ~= zoneHere() then line = line .. " map " .. p.map end
	SV.Insert(line)
end

function SV.InsertTarget()
	local guid = UnitGUID and UnitGUID("target")
	local kind, npc = guid and guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	npc = (kind == "Creature" or kind == "Vehicle") and tonumber(npc) or nil
	if not npc then
		setStatus(L["Target an NPC first."], "warning")
		return
	end
	local name = UnitName("target")
	local verb = UnitCanAttack and UnitCanAttack("player", "target") and "kill" or "talk"
	local line = format('  %s %d "%s"', verb, npc, ((name or ""):gsub('"', "'")))
	local p = S().PlayerPoint()
	if p and p.x then
		line = line .. " @" .. S().XY(p.x, p.y)
		if p.map ~= zoneHere() then line = line .. " map " .. p.map end
	end
	SV.Insert(line)
end

local function buildWrite(page)
	local p = parts.write
	p.Check = W.Button(page, L["Check"], function() SV.Check() end, { height = 26 })
	p.Play = W.Button(page, L["Save & play"], function() SV.Play() end, { primary = true, height = 26 })
	p.Copy = W.Button(page, L["Copy text"], function() SV.CopyText() end, { height = 26 })
	p.Share = W.Button(page, L["Share string"], function() SV.Share() end, { height = 26 })
	p.Delete = W.Button(page, L["Delete"], nil, { ghost = true, height = 26 })
	p.Delete.psSetText = W.SetButtonText
	W.Confirm(p.Delete, L["Delete"], function() SV.Delete() end)
	p.Play:SetPoint("TOPLEFT", page, "TOPLEFT", SH.pad, -10)
	p.Check:SetPoint("LEFT", p.Play, "RIGHT", 8, 0)
	p.Copy:SetPoint("LEFT", p.Check, "RIGHT", 8, 0)
	p.Share:SetPoint("LEFT", p.Copy, "RIGHT", 8, 0)
	p.Delete:SetPoint("TOPRIGHT", page, "TOPRIGHT", -SH.pad, -10)

	p.AddStep = W.Button(page, L["+ Step"], function() SV.Insert("\nstep " .. L["New step"]) end, { ghost = true, height = 22 })
	p.AddHere = W.Button(page, L["+ Where I stand"], function() SV.InsertHere() end, { ghost = true, height = 22 })
	p.AddTarget = W.Button(page, L["+ My target"], function() SV.InsertTarget() end, { ghost = true, height = 22 })
	p.AddStep:SetPoint("TOPLEFT", page, "TOPLEFT", SH.pad - 8, -44)
	p.AddHere:SetPoint("LEFT", p.AddStep, "RIGHT", 4, 0)
	p.AddTarget:SetPoint("LEFT", p.AddHere, "RIGHT", 4, 0)
	p.Hint = oneLine(W.Text(page, "small", "textMuted"))
	p.Hint:SetPoint("LEFT", p.AddTarget, "RIGHT", 12, 0)
	p.Hint:SetPoint("RIGHT", page, "RIGHT", -SH.pad, 0)
	p.Hint:SetText(L["Lines go in under the line your cursor is on."])

	p.Status = wrapped(W.Text(page, "note", "textDim"))
	p.Status:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", SH.pad, 10)
	p.Status:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -SH.pad, 10)
	p.Status:SetHeight(46)

	-- The text: a frame in the edit box's skin holding a scroll area, the box in it.
	-- Drawn here, not in the edit box skin: a game look's search-field art
	-- would stretch over a box this tall.
	local box = CreateFrame("Button", nil, page)
	local bg = box:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(box)
	bg:SetColorTexture(0, 0, 0, 0.45)
	local function border(focused)
		if focused then
			local r, g, b = Theme.Accent()
			Theme.Border(box, r, g, b, 0.8)
		else
			Theme.Border(box, Theme.Color("border"))
		end
	end
	border(false)
	box:SetPoint("TOPLEFT", page, "TOPLEFT", SH.pad, -72)
	box:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -SH.pad, 62)
	p.Box = box
	local scroll = W.Scroll(box)
	scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 2, -4)
	scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -2, 4)
	p.Scroll = scroll
	local e = CreateFrame("EditBox", nil, scroll.Child)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	e:SetMaxBytes(0)
	Theme.Font(e, "mono")
	W.Color(e, "text")
	e:SetTextInsets(8, 14, 4, 4)
	e:SetPoint("TOPLEFT", scroll.Child, "TOPLEFT", 0, 0)
	p.Edit = e
	local function fit()
		local h = max(e:GetHeight(), scroll:GetHeight())
		scroll.Child:SetWidth(scroll:GetWidth())
		W.SetScrollContent(scroll, h)
	end
	e:SetScript("OnSizeChanged", fit)
	scroll:HookScript("OnSizeChanged", function(self)
		e:SetWidth(max(50, self:GetWidth() - 4))
		fit()
	end)
	e:SetScript("OnTextChanged", function(self, userInput)
		if userInput and current and S() then
			local before = S().TitleOf(S().Draft(current) or "")
			S().SaveDraft(current, self:GetText())
			if S().TitleOf(self:GetText()) ~= before then rerender() end
		end
	end)
	e:SetScript("OnCursorChanged", function(self, _, y, _, h)
		cursor = self:GetCursorPosition()
		if not self:HasFocus() then return end
		local top, view = scroll:GetVerticalScroll(), scroll:GetHeight()
		y = -y
		if y < top then
			W.ScrollTo(scroll, y)
		elseif y + h > top + view then
			W.ScrollTo(scroll, y + h - view + 4)
		end
	end)
	e:SetScript("OnEditFocusGained", function() border(true) end)
	e:SetScript("OnEditFocusLost", function(self)
		cursor = self:GetCursorPosition()
		border(false)
	end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTabPressed", function(self) self:Insert("  ") end)
	box:SetScript("OnClick", function()
		e:SetFocus()
		e:SetCursorPosition(#e:GetText())
	end)
end

local function renderWrite()
	local p = parts.write
	local e = p.Edit
	if e.psKey ~= current then
		e.psKey = current
		e:SetText(S().Draft(current) or "")
		e:SetCursorPosition(0)
		W.ScrollTo(p.Scroll, 0)
	end
	if not statusText then
		statusText, statusColor = L["Write your guide, then Check or Save & play. The Cheat sheet tab has the lines you can use."], "textDim"
	end
	e:SetWidth(max(50, (p.Scroll:GetWidth() > 0 and p.Scroll:GetWidth() or mainWidth()) - 4))
	p.Status:SetText(statusText or "")
	W.Color(p.Status, statusColor or "textDim")
end

---------------------------------------------------------------------------
-- From the recorder
---------------------------------------------------------------------------

local function duration(s)
	local mins = floor((s.last - s.first) / 60 + 0.5)
	if mins < 60 then return format(L["%d min"], mins) end
	return format(L["%dh %02dm"], floor(mins / 60), mins % 60)
end

local function sessionLabel(s)
	local out = { date("%b %d  %H:%M", s.first), duration(s) }
	local who = {}
	if s.race then who[#who + 1] = s.race end
	if s.class then who[#who + 1] = s.class:sub(1, 1) .. s.class:sub(2):lower() end
	if #who > 0 then out[#out + 1] = table.concat(who, " ") end
	if s.minLevel then
		out[#out + 1] = s.minLevel == s.maxLevel and format(L["level %d"], s.minLevel) or format(L["levels %d\226\128\147%d"], s.minLevel, s.maxLevel)
	end
	out[#out + 1] = format(L["%d quests taken, %d turned in"], s.accepts, s.turnins)
	return table.concat(out, DOT)
end

local function newSessionRow(parent)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(ROW_H)
	row.Rule = W.Divider(row, false, 0.6)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Label = oneLine(W.Text(row, "body", "text"))
	row.Label:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.Label:SetPoint("RIGHT", row, "RIGHT", -10, 0)
	row:SetScript("OnClick", function(self)
		sessionAt = self.psIndex
		SV.RenderRecord()
	end)
	row:SetScript("OnEnter", function(self) if self.psIndex ~= sessionAt then W.Color(self.Label, "accent") end end)
	row:SetScript("OnLeave", function(self) W.Color(self.Label, self.psIndex == sessionAt and "accent" or "text") end)
	return row
end

local function newEventRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(ROW_H)
	row.Rule = W.Divider(row, false, 0.4)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Icon = W.Tex(row, "ARTWORK", "icon-note")
	row.Icon:SetSize(16, 16)
	row.Icon:SetPoint("LEFT", row, "LEFT", 10, 0)
	row.Add = W.Button(row, L["Add"], function(self)
		local ev = row.psEvent
		if not (ev and S()) then return end
		local text = editor() and editor():GetText() or ""
		SV.Insert(S().EventLine(ev.item, S().ZoneAt(text, min(cursor or #text, #text))))
		W.SetButtonText(self, L["Added"])
		ns.After(1.5, function() W.SetButtonText(self, L["Add"]) end)
	end, { ghost = true, height = 22 })
	row.Add:SetPoint("RIGHT", row, "RIGHT", -6, 0)
	row.Label = oneLine(W.Text(row, "body", "text"))
	row.Label:SetPoint("LEFT", row.Icon, "RIGHT", 10, 0)
	row.Label:SetPoint("RIGHT", row.Add, "LEFT", -10, 0)
	return row
end

local function buildRecord(page)
	local p = parts.record
	p.Scroll = W.Scroll(page)
	p.Scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -4)
	p.Scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 8)
	local c = p.Scroll.Child
	p.Intro = wrapped(W.Text(c, "note", "textDim"))
	p.ListH = W.SectionHeader(c)
	p.None = wrapped(W.Text(c, "note", "textMuted"))
	p.Refresh = W.Button(c, L["Refresh"], function()
		sessions = nil
		SV.RenderRecord()
	end, { ghost = true, height = 24 })
	p.SessionH = W.SectionHeader(c)
	p.Make = W.Button(c, L["Make a new guide from it"], function()
		local s = sessions and sessions[sessionAt]
		if not s then return end
		current = S().NewDraft(S().FromSession(s))
		cursor = nil
		tab = "write"
		setStatus(L["Made from your recording. Read it through: names and places come from what you did, so check each step, then Save & play."], "success")
		rerender()
	end, { primary = true, height = 26 })
	p.AddAll = W.Button(c, L["Add all to this guide"], function()
		local s = sessions and sessions[sessionAt]
		if not s then return end
		local e = editor()
		local text = e and e:GetText() or ""
		SV.Insert((S().FromSession(s, true, S().ZoneAt(text, min(cursor or #text, #text))):gsub("\n$", "")))
		tab = "write"
		setStatus(L["The session's steps went in under the line your cursor was on."], "success")
		rerender()
	end, { height = 26 })
	p.rows, p.events = {}, {}
end

local function place(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", parts.record.Scroll.Child, "TOPLEFT", x, -y)
end

function SV.RenderRecord()
	local p = parts.record
	if not p.Scroll then return end
	local St = S()
	local width = mainWidth()
	local x, y = SH.pad, 8
	local c = p.Scroll.Child
	c:SetWidth(width + SH.pad * 2)
	sessions = sessions or St.Sessions()
	if sessionAt and not sessions[sessionAt] then sessionAt = nil end

	p.Intro:SetWidth(width)
	p.Intro:SetText(St.RecorderLoaded()
		and L["Turn the Recorder on (Options, Recorder) and play the route. Your quests, kills, flights and hearths show up here, a minute or so after they happen (Refresh)."]
		or L["The Nolvus Recorder addon is not loaded: enable it in the AddOns list on the character screen to record a route. You can still write guides by hand."])
	place(p.Intro, x, y)
	y = y + p.Intro:GetStringHeight() + 12

	W.SetSection(p.ListH, L["Your recordings"], #sessions)
	p.ListH:SetWidth(width - 100)
	place(p.ListH, x, y)
	p.Refresh:ClearAllPoints()
	p.Refresh:SetPoint("TOPRIGHT", c, "TOPLEFT", x + width, -(y + 10))
	y = y + 44
	p.None:SetShown(#sessions == 0)
	if #sessions == 0 then
		p.None:SetWidth(width)
		p.None:SetText(L["Nothing recorded yet."])
		place(p.None, x, y)
		y = y + p.None:GetStringHeight() + 12
	end
	local shownRows = min(#sessions, 12)
	for i = 1, shownRows do
		local row = p.rows[i] or newSessionRow(c)
		p.rows[i] = row
		row.psIndex = i
		row:SetWidth(width)
		row.Label:SetText(sessionLabel(sessions[i]))
		W.Color(row.Label, i == sessionAt and "accent" or "text")
		place(row, x, y)
		row:Show()
		y = y + ROW_H
	end
	for i = shownRows + 1, #p.rows do p.rows[i]:Hide() end
	y = y + 12

	local s = sessionAt and sessions[sessionAt]
	p.SessionH:SetShown(s ~= nil)
	p.Make:SetShown(s ~= nil)
	p.AddAll:SetShown(s ~= nil)
	local events = s and St.Events(s) or {}
	if s then
		W.SetSection(p.SessionH, L["What happened"], #events)
		p.SessionH:SetWidth(width)
		place(p.SessionH, x, y)
		y = y + 44 + 4
		place(p.Make, x, y)
		p.AddAll:ClearAllPoints()
		p.AddAll:SetPoint("LEFT", p.Make, "RIGHT", 8, 0)
		y = y + 26 + 12
	end
	local shown = min(#events, 400)
	for i = 1, shown do
		local row = p.events[i] or newEventRow(c)
		p.events[i] = row
		local ev = events[i]
		row.psEvent = ev
		row:SetWidth(width)
		row.Icon:SetTexture(Theme.Media(ev.icon))
		row.Label:SetText(ev.label or "")
		W.SetButtonText(row.Add, L["Add"])
		place(row, x, y)
		row:Show()
		y = y + ROW_H
	end
	for i = shown + 1, #p.events do p.events[i]:Hide() end
	W.SetScrollContent(p.Scroll, y + 24)
end

---------------------------------------------------------------------------
-- Cheat sheet
---------------------------------------------------------------------------

local HELP = {
	{ L["The top of a guide"], {
		"guide yourname/guide-name   " .. L["its id: lower-case, digits and hyphens"],
		"title Elwynn Forest 1-6",
		"levels 1-6",
		"zone Elwynn Forest   " .. L["or: zone map 1429"],
		"faction Alliance   " .. L["(optional) also race, class, category, author, version"],
		"coords live   " .. L["places from your own map (the Recorder's and +Where I stand); era is the default"],
	} },
	{ L["Steps"], {
		"step " .. L["A title"] .. "   " .. L["starts a step; the lines under it are indented"],
		"  tip " .. L["text shown with the step"],
		"  only Warrior,Paladin   " .. L["also races, Alliance/Horde, !Horde"],
		"  when level<10   " .. L["also onquest 7, complete 7, turnedin 7, has 750 x5..."],
		"  zone Westfall   " .. L["switches the zone for the lines after it"],
		"  label hunt  /  along  /  skipto hunt when turnedin 7",
	} },
	{ L["Goals"], {
		"  accept 783   " .. L["giver and place filled in for you"],
		"  turnin 783",
		"  kill 6 x10 quest 7.1   " .. L["NPC id, how many, quest.objective"],
		"  collect 750 x8 quest 33.1",
		"  complete 783  /  abandon 783",
		"  talk 823  /  interact 1561  /  use 6948",
		"  goto 47.6,35.1 \"" .. L["Label"] .. "\"",
		"  getfp \"Goldshire\"  /  fly \"Stormwind\"",
		"  sethome \"Goldshire\"  /  hearth \"Goldshire\"",
		"  train class  /  vendor 1250  /  buy 159 x5",
		"  level 6  /  level 6.5   " .. L["half way through 6"],
		"  note " .. L["text"] .. "  /  task \"" .. L["Equip the new sword"] .. "\"",
	} },
	{ L["On any goal"], {
		"@47.6,35.1   " .. L["where it is"],
		"map 1436   " .. L["the zone of that place, when it is not the step's"],
		"optional  /  only Horde  /  x5  /  \"Name\"",
		"-- " .. L["a note shown with the goal"],
		"# " .. L["a line starting with # is yours only, never shown"],
	} },
}

local function buildHelp(page)
	local p = parts.help
	p.Scroll = W.Scroll(page)
	p.Scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -4)
	p.Scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 8)
	local c = p.Scroll.Child
	p.Intro = wrapped(W.Text(c, "note", "textDim"))
	p.Intro:SetText(L["The Studio Writer reads the Polestar guide format. The short of it is below; the whole format is at polestar.guide/docs/authors/cheatsheet."])
	p.blocks = {}
	for i, b in ipairs(HELP) do
		local h = W.SectionHeader(c)
		W.SetSection(h, b[1])
		local body = wrapped(W.Text(c, "mono", "text"))
		body:SetSpacing(4)
		body:SetText(table.concat(b[2], "\n"))
		p.blocks[i] = { h = h, body = body }
	end
end

local function renderHelp()
	local p = parts.help
	local width = mainWidth()
	local c = p.Scroll.Child
	c:SetWidth(width + SH.pad * 2)
	local x, y = SH.pad, 8
	p.Intro:SetWidth(width)
	p.Intro:ClearAllPoints()
	p.Intro:SetPoint("TOPLEFT", c, "TOPLEFT", x, -y)
	y = y + p.Intro:GetStringHeight() + 12
	for _, b in ipairs(p.blocks) do
		b.h:SetWidth(width)
		b.h:ClearAllPoints()
		b.h:SetPoint("TOPLEFT", c, "TOPLEFT", x, -y)
		y = y + 44 + 4
		b.body:SetWidth(width)
		b.body:ClearAllPoints()
		b.body:SetPoint("TOPLEFT", c, "TOPLEFT", x, -y)
		y = y + b.body:GetStringHeight() + 16
	end
	W.SetScrollContent(p.Scroll, y + 16)
end

---------------------------------------------------------------------------
-- The section
---------------------------------------------------------------------------

local TABS = {
	{ key = "write", label = L["Write"] },
	{ key = "record", label = L["From the recorder"] },
	{ key = "help", label = L["Cheat sheet"] },
}

function SV.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	for _, t in ipairs(TABS) do
		local f = CreateFrame("Frame", nil, root)
		f:SetAllPoints(root)
		pages[t.key] = f
	end
	buildWrite(pages.write)
	buildRecord(pages.record)
	buildHelp(pages.help)
	return root
end

function SV.Render()
	if not (root and S()) then return end
	W.ShellTitle(hub, L["Studio Writer"], L["Write your own guides, by hand or from what the Recorder saw, and play them."])
	W.ShellTabs(hub, TABS, tab, function(k)
		tab = k
		if k == "record" then sessions = nil end
		rerender()
	end)
	ensureDraft()
	for k, f in pairs(pages) do f:SetShown(k == tab) end
	if tab == "write" then
		renderWrite()
	elseif tab == "record" then
		SV.RenderRecord()
	else
		renderHelp()
	end
end

function SV.Nav()
	local St = S()
	if not St then return {}, nil end
	ensureDraft()
	local items = { { key = "+new", label = L["New guide"], icon = "plus" } }
	for _, d in ipairs(St.Drafts()) do
		local label = d.title or L["Untitled guide"]
		if d.published and St.Problem(d.published) then label = label .. "  (!)" end
		items[#items + 1] = { key = d.key, label = label, icon = "icon-note" }
	end
	return items, current
end

function SV.OnNav(key)
	local St = S()
	if not St then return end
	if key == "+new" then
		current = St.NewDraft()
	else
		current = key
	end
	cursor = nil
	tab = "write"
	setStatus(nil)
	rerender()
end

function SV.Show()
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

ns.On("SHOW_STUDIO", SV.Show)
ns.RegisterCommand("studio", function() ns.Fire("SHOW_STUDIO") end, L["Open the Studio Writer: write and play your own guides"])

if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Studio Writer"], icon = "icon-note", order = 85, foot = true,
		build = SV.Build, render = SV.Render, nav = SV.Nav, onNav = SV.OnNav,
	})
end
