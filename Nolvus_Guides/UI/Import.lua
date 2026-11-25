local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local SH = W.SHELL
local format, floor, max, min, ipairs = string.format, math.floor, math.max, math.min, ipairs

local IV = {}
UI.Import = IV

local DOT = "  \194\183  "
local KEY = "Import"

local root, scroll, content, hub
local parts = {}
local rows = {}
local preview, refusal, done

local function Import() return ns.Import end

local function mainWidth()
	local w = hub and (hub:GetWidth() - (hub.psRail or 0) - (hub.psSidebar or SH.sidebar) - 2) or 0
	if w <= 0 then w = 878 end
	return w - SH.pad * 2
end

local function text(parent, role, color)
	local fs = W.Text(parent, role, color)
	fs:SetWordWrap(true)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	return fs
end

local function oneLine(fs)
	fs:SetWordWrap(false)
	fs:SetJustifyH("LEFT")
	return fs
end

local function guidePacksURL()
	local url = ns.DocsURL and ns.DocsURL()
	return url and (url:gsub("/PACKS%.md$", "/GUIDE_PACKS.md")) or nil
end

local function count(n, one, many) return n == 1 and one or many:format(n) end

function IV.PreviewText(info)
	if info.batch then return info.summary end
	local out = { info.title }
	if info.author then out[#out + 1] = format(L["by %s"], info.author) end
	if type(info.steps) == "number" then out[#out + 1] = count(info.steps, L["1 step"], L["%d steps"]) end
	if info.minLevel and info.maxLevel then
		out[#out + 1] = info.minLevel == info.maxLevel and format(L["level %d"], info.minLevel) or format(L["levels %d\226\128\147%d"], info.minLevel, info.maxLevel)
	end
	if info.faction and ns.FactionName then
		out[#out + 1] = ns.FactionName(info.faction)
	elseif not info.locked then
		out[#out + 1] = L["Alliance and Horde"]
	end
	if info.license then out[#out + 1] = info.license end
	return table.concat(out, DOT)
end

local function stateNote(info)
	if info.batch and info.note then return info.note end
	if info.state == "update" then
		local note = format(L["You have version %s of this guide. Update replaces it and keeps your progress where its steps are unchanged."], tostring(info.have))
		if info.authorChanged then note = note .. " " .. L["The author differs from the stored guide's."] end
		if info.licenseChanged then note = note .. " " .. L["The licence differs from the stored guide's."] end
		return note
	elseif info.state == "same" then
		return L["This guide is already imported, at this version."]
	elseif info.state == "older" then
		return format(L["You have a newer version (%s) of this guide imported."], tostring(info.have))
	end
	return nil
end

local relayout
local checkSeq = 0

local function lockedPreview(pack)
	local d = pack.env and pack.env.data
	return {
		locked = true,
		pack = pack,
		entry = pack,
		id = pack.env.id,
		title = (d and d.title) or pack.env.id,
		faction = d and d.faction or nil,
		minLevel = d and d.minLevel or nil,
		maxLevel = d and d.maxLevel or nil,
		state = "new",
		expires = pack.env.exp,
	}
end

function IV.Check(value)
	done = nil
	checkSeq = checkSeq + 1
	local seq = checkSeq
	local I = Import()
	local trimmed = value and value:gsub("%s+", "") or ""
	if not I or trimmed == "" then
		preview, refusal = nil, nil
		relayout()
		return
	end
	local tokens = I.SplitStrings and I.SplitStrings(value) or {}
	if #tokens > 1 then
		preview, refusal = nil, format(L["Checking %d import strings..."] or "Checking %d import strings...", #tokens)
		relayout()
		local good, failed, lastErr = {}, 0, nil
		local idx = 0
		local function nextTok()
			if seq ~= checkSeq then return end
			idx = idx + 1
			local tok = tokens[idx]
			if not tok then
				if #good == 0 then
					preview, refusal = nil, lastErr or L["This is not a valid Nolvus guide string."]
				else
					local label = format(L["%d guides ready to import"] or "%d guides ready to import", #good)
					if #good == 1 then label = L["1 guide ready to import"] or "1 guide ready to import" end
					local note = failed > 0 and format(L["%d string(s) skipped (%s)."] or "%d string(s) skipped (%s).", failed, tostring(lastErr or "")) or nil
					preview = { batch = true, items = good, failed = failed, note = note, state = "new", title = label, summary = label }
					refusal = nil
				end
				relayout()
				return
			end
			if tok:find("^!NLVG[12]!") and I.DecodeLocked then
				I.DecodeLocked(tok, function(pack, err)
					if seq ~= checkSeq then return end
					if pack then
						good[#good + 1] = { locked = true, pack = pack }
					else
						failed = failed + 1
						lastErr = err
					end
					nextTok()
				end)
			else
				local info, err = I.Preview(tok)
				if info and (info.state == "new" or info.state == "update") then
					good[#good + 1] = { locked = false, entry = info.entry }
				elseif info then
					failed = failed + 1
					lastErr = stateNote(info) or info.title
				else
					failed = failed + 1
					lastErr = err
				end
				if C_Timer and C_Timer.After then C_Timer.After(0, nextTok) else nextTok() end
			end
		end
		nextTok()
		return
	end
	if trimmed:find("^!NLVG[12]!") and I.DecodeLocked then
		preview, refusal = nil, L["Checking your import string..."] or "Checking your import string..."
		relayout()
		I.DecodeLocked(value, function(pack, err)
			if seq ~= checkSeq then return end
			if pack then
				preview = lockedPreview(pack)
				refusal = nil
			else
				preview, refusal = nil, err
			end
			relayout()
		end)
		return
	end
	preview, refusal = I.Preview(value)
	relayout()
end

function IV.Clear()
	checkSeq = checkSeq + 1
	preview, refusal = nil, nil
	if parts.Box then parts.Box:SetText("") end
	relayout()
end

function IV.Apply()
	local I = Import()
	if not (I and preview and (preview.state == "new" or preview.state == "update")) then return end
	local info = preview
	if info.batch and info.items then
		local imported, failed, lastErr = 0, 0, nil
		for _, item in ipairs(info.items) do
			local ok, why
			if item.locked and I.SaveLocked then
				ok, why = I.SaveLocked(item.pack)
			else
				ok, why = I.Save(item.entry)
			end
			if ok then imported = imported + 1 else failed = failed + 1; lastErr = why end
		end
		if imported > 0 then
			if failed > 0 then
				done = format(L["Imported %d guides (%d failed: %s)."] or "Imported %d guides (%d failed: %s).", imported, failed, tostring(lastErr or ""))
			else
				done = format(L["Imported %d guides. Find them with your other members-only guides."] or "Imported %d guides. Find them with your other members-only guides.", imported)
			end
			preview, refusal = nil, nil
			if parts.Box then parts.Box:SetText("") end
		else
			preview, refusal = nil, lastErr
		end
		relayout()
		return
	end
	local ok, why
	if info.locked and I.SaveLocked then
		ok, why = I.SaveLocked(info.pack or info.entry)
		if ok then
			done = format(L["Imported %s. Find it with your other members-only guides."] or "Imported %s. Find it with your other members-only guides.", info.title)
			preview, refusal = nil, nil
			if parts.Box then parts.Box:SetText("") end
			relayout()
			return
		end
		preview, refusal = nil, why
		relayout()
		return
	end
	ok, why = I.Save(info.entry)
	if ok then
		done = format(info.state == "update" and L["Updated %s."] or L["Imported %s. Find it in the guide menu under Community guides."], info.title)
		preview, refusal = nil, nil
		if parts.Box then parts.Box:SetText("") end
	else
		preview, refusal = nil, why
	end
	relayout()
end

function IV.Delete(id)
	local I = Import()
	if I then I.Delete(id) end
	relayout()
end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------

local PASTE_BOX_BYTES = 2000000
local PASTE_MIN = 20

local function pasteBox(parent)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetAutoFocus(false)
	e:SetMaxLetters(0)
	e:SetMaxBytes(PASTE_BOX_BYTES)
	local parts, count, at = {}, 0, nil
	e:SetScript("OnChar", function(self, c)
		local now = GetTime()
		if now ~= at then
			at, parts, count = now, {}, 0
			self:SetScript("OnUpdate", ns.Safe(function(box)
				box:SetScript("OnUpdate", nil)
				if count < PASTE_MIN then
					IV.Check(box:GetText())
					return
				end
				local pasted = table.concat(parts, "", 1, count)
				parts, count = {}, 0
				box:SetText(format("%s\226\128\166 (%d KB)", pasted:gsub("%s", ""):sub(1, 40), math.ceil(#pasted / 1024)))
				box:ClearFocus()
				IV.Check(pasted)
			end))
		end
		count = count + 1
		parts[count] = c
	end)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetHeight(30)
	e:SetTextInsets(10, 10, 0, 0)
	Theme.Skin(e, "editbox")
	e.Hint = oneLine(W.Text(e, "label", "textMuted"))
	e.Hint:SetPoint("LEFT", e, "LEFT", 10, 0)
	e.Hint:SetPoint("RIGHT", e, "RIGHT", -10, 0)
	e.Hint:SetText(L["Paste an import string here (Ctrl+V). Official locked strings from your account page, or a community share string."])
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		IV.Apply()
	end)
	e:SetScript("OnTextChanged", function(self, userInput)
		self.Hint:SetShown(self:GetText() == "")
		if userInput and at ~= GetTime() then IV.Check(self:GetText()) end
	end)
	return e
end

local function newRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row.Rule = W.Divider(row, false, 0.6)
	row.Rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
	row.Rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
	row.Title = oneLine(W.Text(row, "body", "text"))
	row.Title:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -12)
	row.Credits = oneLine(W.Text(row, "small", "textDim"))
	row.Credits:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -34)
	row.Problem = text(row, "small", "warning")
	row.Problem:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -54)
	row.Delete = W.Button(row, L["Delete"], nil, { ghost = true, compact = true, height = 22 })
	row.Delete.psSetText = W.SetButtonText
	W.Confirm(row.Delete, L["Delete"], function() if row.psId then IV.Delete(row.psId) end end)
	row.Delete:SetPoint("TOPRIGHT", row, "TOPRIGHT", -12, -16)
	return row
end

function IV.Build(parent, shell)
	if root then return root end
	hub = shell
	root = CreateFrame("Frame", nil, parent)
	root:SetAllPoints(parent)
	scroll = W.Scroll(root)
	scroll:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -4)
	scroll:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 8)
	content = scroll.Child

	parts.Intro = text(content, "note", "textDim")
	parts.Intro:SetText(L["Two ways to bring someone else's guides into Nolvus Guides. Pick the one that fits."])
	parts.Ways = {}
	local ways = {
		{ L["Import string"], {
			L["One small guide: a quest chain, an item, a mount, an errand."],
			L["Its author shares it as text, anywhere. Paste it below."],
			L["Updates: paste the newer string, then Update."],
			(L["One guide of up to %d steps."]):format(ns.Import and ns.Import.LIMITS.steps or 60),
		} },
		{ L["Community addon"], {
			L["A whole route or a set of guides: a leveling route, every profession."],
			L["Install it like any addon, then restart the game."],
			L["Updates: your addon app updates it."],
			L["No size limit."],
		} },
	}
	for i, way in ipairs(ways) do
		local head = oneLine(W.Text(content, "label", "text"))
		head:SetText(way[1])
		local body = text(content, "note", "textDim")
		body:SetSpacing(3)
		local lines = {}
		for j, l in ipairs(way[2]) do lines[j] = "\226\128\162 " .. l end
		body:SetText(table.concat(lines, "\n"))
		parts.Ways[i] = { head = head, body = body }
	end

	parts.PasteH = W.SectionHeader(content)
	W.SetSection(parts.PasteH, L["Paste a string"])
	parts.Box = pasteBox(content)
	parts.Preview = text(content, "body", "text")
	parts.Note = text(content, "note", "textDim")
	parts.Refusal = text(content, "note", "warning")
	parts.Done = text(content, "note", "success")
	parts.Apply = W.Button(content, L["Import"], function() IV.Apply() end, { primary = true, compact = true, height = 24 })
	parts.Cancel = W.Button(content, L["Cancel"], function() IV.Clear() end, { compact = true, height = 24 })

	parts.ListH = W.SectionHeader(content)
	parts.None = text(content, "note", "textMuted")
	parts.None:SetText(L["No imported guides yet."])

	parts.MoreH = W.SectionHeader(content)
	W.SetSection(parts.MoreH, L["Want more than one guide?"])
	parts.More = text(content, "note", "textDim")
	parts.More:SetSpacing(3)
	parts.More:SetText(table.concat({
		L["A set of guides, or one too big for a string, comes as a community addon:"],
		"1. " .. L["Get it from wherever its author publishes it."],
		"2. " .. L["Install it like any addon, then restart the game."],
		"3. " .. L["Its guides appear in the guide menu under Community guides, with the author's name. Options, Community guides turns it on or off."],
	}, "\n"))
	parts.DocsLabel = oneLine(W.Text(content, "note", "text"))
	parts.Docs = W.Link(content, "", function()
		local url = guidePacksURL()
		if url then UI.ShowCopy(L["Community guides, explained"], url) end
	end, { role = "note" })
	parts.Docs.Label:SetWordWrap(false)
	return root
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------

local function place(region, x, y)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
end

local function block(fs, s, width, x, y)
	fs:SetShown(s ~= nil)
	if not s then return y end
	fs:SetText(s)
	fs:SetWidth(width)
	place(fs, x, y)
	return y + fs:GetStringHeight() + 10
end

local function layout()
	if not root then return 0 end
	local width = mainWidth()
	local x = SH.pad
	local y = 8
	content:SetWidth(width + SH.pad * 2)
	y = block(parts.Intro, parts.Intro:GetText(), width, x, y) + 4

	local gap = 24
	local colW = floor((width - gap) / 2)
	local tallest = 0
	for i, way in ipairs(parts.Ways) do
		local cx = x + (i - 1) * (colW + gap)
		way.head:SetWidth(colW)
		place(way.head, cx, y)
		way.body:SetWidth(colW)
		place(way.body, cx, y + 22)
		tallest = max(tallest, 22 + way.body:GetStringHeight())
	end
	y = y + tallest + 12

	place(parts.PasteH, x, y)
	parts.PasteH:SetWidth(width)
	y = y + 44 + 4
	parts.Box:SetWidth(width)
	place(parts.Box, x, y)
	y = y + 30 + 12

	local shown = preview and IV.PreviewText(preview) or nil
	y = block(parts.Preview, shown, width, x, y)
	y = block(parts.Note, preview and stateNote(preview) or nil, width, x, y)
	y = block(parts.Refusal, refusal, width, x, y)
	y = block(parts.Done, done, width, x, y)
	local actionable = preview and (preview.state == "new" or preview.state == "update")
	parts.Apply:SetShown(actionable or false)
	parts.Cancel:SetShown(preview ~= nil or refusal ~= nil)
	if actionable then W.SetButtonText(parts.Apply, preview.state == "update" and L["Update"] or L["Import"]) end
	if parts.Apply:IsShown() or parts.Cancel:IsShown() then
		local bx = x
		if parts.Apply:IsShown() then
			place(parts.Apply, bx, y)
			bx = bx + parts.Apply:GetWidth() + 8
		end
		place(parts.Cancel, bx, y)
		y = y + 28 + 12
	end
	y = y + 8

	local I = Import()
	local list = I and I.List() or {}
	W.SetSection(parts.ListH, L["Your imported guides"], #list)
	parts.ListH:SetWidth(width)
	place(parts.ListH, x, y)
	y = y + 44
	parts.None:SetShown(#list == 0)
	if #list == 0 then
		y = block(parts.None, parts.None:GetText(), width, x, y) + 6
	end
	for i, item in ipairs(list) do
		local row = rows[i] or newRow(content)
		rows[i] = row
		row.psId = item.id
		row:SetWidth(width)
		row.Title:SetWidth(width - 24 - 100)
		row.Title:SetText(item.title)
		local credits = {}
		if item.author then credits[#credits + 1] = format(L["By %s"], item.author) end
		if item.version then credits[#credits + 1] = format(L["version %s"], tostring(item.version)) end
		if item.license then credits[#credits + 1] = item.license end
		row.Credits:SetWidth(width - 24 - 100)
		row.Credits:SetText(table.concat(credits, DOT))
		local h = 58
		row.Problem:SetShown(item.problem ~= nil)
		if item.problem then
			row.Problem:SetWidth(width - 24)
			row.Problem:SetText(item.problem)
			h = h + row.Problem:GetStringHeight() + 8
		end
		row:SetHeight(h)
		place(row, x, y)
		row:Show()
		y = y + h
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	y = y + 16

	parts.MoreH:SetWidth(width)
	place(parts.MoreH, x, y)
	y = y + 44 + 4
	y = block(parts.More, parts.More:GetText(), width, x, y) + 4
	local url = guidePacksURL()
	place(parts.DocsLabel, x, y + 3)
	if url then
		parts.DocsLabel:SetText(L["Read more:"])
		parts.DocsLabel:SetWidth(0)
		local lw = min(floor(width / 3), parts.DocsLabel:GetStringWidth() + 2)
		parts.DocsLabel:SetWidth(lw)
		parts.Docs.Label:SetWidth(0)
		W.SetLinkText(parts.Docs, (url:gsub("^%a+://", "")))
		place(parts.Docs, x + lw + 8, y)
		parts.Docs:Show()
	else
		parts.DocsLabel:SetText(L["Read more: docs/GUIDE_PACKS.md in Nolvus Guides' source"])
		parts.DocsLabel:SetWidth(width)
		parts.Docs:Hide()
	end
	return y + 24 + 24
end

function relayout()
	if not (root and root:IsVisible()) then return end
	local h = layout()
	W.SetScrollContent(scroll, h)
end

function IV.Render()
	if not root then return end
	if hub then W.ShellTitle(hub, L["Import"], L["Paste an official locked string from your account page, or a community share string."]) end
	W.SetScrollContent(scroll, layout())
end

function IV.Shown()
	local list = {}
	for i, row in ipairs(rows) do
		if row:IsShown() then list[#list + 1] = { id = row.psId, title = row.Title:GetText(), credits = row.Credits:GetText(), problem = row.Problem:IsShown() and row.Problem:GetText() or nil } end
	end
	return {
		preview = parts.Preview and parts.Preview:IsShown() and parts.Preview:GetText() or nil,
		note = parts.Note and parts.Note:IsShown() and parts.Note:GetText() or nil,
		refusal = parts.Refusal and parts.Refusal:IsShown() and parts.Refusal:GetText() or nil,
		done = parts.Done and parts.Done:IsShown() and parts.Done:GetText() or nil,
		button = parts.Apply and parts.Apply:IsShown() and parts.Apply.Label:GetText() or nil,
		list = list,
	}
end
IV.parts = parts
IV.rows = rows

function IV.Show()
	if UI.ShowPicker then UI.ShowPicker() end
	local P = UI.Picker
	if P and P.ShowSection then P.ShowSection(KEY) end
end

ns.On("SHOW_IMPORT", IV.Show)
ns.On("PACKS_CHANGED", function() relayout() end)

if UI.RegisterSection then
	UI.RegisterSection({
		key = KEY, label = L["Import"], icon = "plus", order = 90, foot = true,
		build = IV.Build, render = IV.Render,
	})
end
