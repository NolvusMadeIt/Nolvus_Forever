-- Nolvus Guides: the Studio Writer page. Write a guide in the Studio language (from Nolvus 2.x),
-- save it, and Save & play loads it into the guide window like any of our guides. Built-in guides
-- cannot be edited: the Guides page has Copy to Studio, which makes an editable copy here.
-- Recorder sessions (your recordings) turn into a draft with one click.
local _, NG = ...
local ns = NG.Legacy
local K = NG.ScreenKit
local W = ns.Widgets

local S -- ns.Studio, read when the page opens
local sel, dirty
local page = {}
local LEFT_W = 250

local function studio() S = S or ns.Studio return S end

local function setStatus(text, color)
	if not page.Status then return end
	page.Status:SetText(text or "")
	W.Color(page.Status, color or "textDim")
end

local function save()
	if sel and dirty and page.Edit then
		studio().SaveDraft(sel, page.Edit:GetText())
		dirty = false
	end
end

local function listItems()
	local out = { { text = "Your guides", header = true } }
	local drafts = studio().Drafts()
	for _, d in ipairs(drafts) do
		out[#out + 1] = { text = d.title or "Untitled guide", sub = d.published and "played" or "draft", data = d.key, indent = 14,
			tip = { d.published and ("Plays as " .. d.published) or "Not played yet: Save & play to load it in the guide window." } }
	end
	if #drafts == 0 then out[#out + 1] = { text = "None yet: New guide, or Copy to Studio on the Guides page.", color = "textMuted", indent = 14 } end
	out[#out + 1] = { text = "Recorder sessions", header = true }
	local ok, sessions = pcall(studio().Sessions)
	sessions = ok and sessions or {}
	for i, s in ipairs(sessions) do
		if i > 30 then break end
		local when = s.first and date("%m-%d %H:%M", s.first) or "?"
		local lv = s.minLevel and (" lvl " .. s.minLevel .. (s.maxLevel and s.maxLevel ~= s.minLevel and ("-" .. s.maxLevel) or "")) or ""
		out[#out + 1] = { text = when .. lv, sub = string.format("%d accepted, %d turned in", s.accepts or 0, s.turnins or 0),
			data = s, indent = 14, tip = { "Click: make a draft guide from this recording." } }
	end
	if #sessions == 0 then out[#out + 1] = { text = "No recordings yet (Recorder page).", color = "textMuted", indent = 14 } end
	return out
end

local function choose(key)
	save()
	sel = key
	local text = key and studio().Draft(key) or ""
	page.Edit:SetText(text)
	page.Edit:SetCursorPosition(0)
	dirty = false
	local has = key ~= nil
	page.Play:SetEnabled(has)
	page.SaveB:SetEnabled(has)
	page.Delete:SetEnabled(has)
	setStatus(has and "" or "Pick a guide on the left, or start a new one.")
	K.SetItems(page.List, listItems(), page.onPick, sel)
end

function page.onPick(item)
	if type(item.data) == "string" then
		choose(item.data)
	elseif type(item.data) == "table" then
		local ok, text = pcall(studio().FromSession, item.data)
		if ok and type(text) == "string" then
			choose(studio().NewDraft(text))
			setStatus("Made from your recording. Read it through, then Save & play.", "success")
		else
			setStatus("That recording could not be read: " .. tostring(text), "danger")
		end
	end
end

local function play()
	if not sel then return end
	save()
	local text = studio().Draft(sel)
	local ok, errors, id = studio().Play(text, sel)
	if ok then
		local loaded = NG.LoadGuideById and NG:LoadGuideById(id)
		if loaded then NG:Set("showWindow", true) end
		setStatus(loaded and ("Playing " .. id .. " in the guide window.") or ("Saved as " .. id .. ". It loads once your quest log is ready."), "success")
	else
		setStatus(table.concat(errors or { "The guide could not be read." }, "\n"), "danger")
	end
	K.SetItems(page.List, listItems(), page.onPick, sel)
end

local function build(view)
	local root = CreateFrame("Frame", nil, view)
	page.root = root
	page.New = K.Button(root, "New guide", function() choose(studio().NewDraft()) end, { compact = true, primary = true })
	page.New:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
	page.List = K.List(root, 22)
	page.List:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -32)
	page.Play = K.Button(root, "Save & play", play, { compact = true, primary = true })
	page.SaveB = K.Button(root, "Save", function() save() setStatus("Saved.", "success") end)
	-- the full writer window (Visual and Code modes, icon picker, Example Quest), loaded on first use
	page.Writer = K.Button(root, "Open Studio Writer", function()
		save()
		local ok, why = NG:OpenStudioWriter(sel)
		if not ok then setStatus(why or "The Studio Writer could not open.", "danger") end
	end, { compact = true, primary = true })
	local function delete()
		if not sel then return end
		studio().DeleteDraft(sel)
		sel, dirty = nil, false
		choose(nil)
	end
	page.Delete = K.Button(root, "Delete", nil, { compact = true, danger = true })
	page.Delete.psSetText = function(self, t) W.SetButtonText(self, t) end
	W.Confirm(page.Delete, "Delete", delete)
	page.Help = K.Text(root, "small", "textMuted")
	page.Help:SetText("Lines: guide, title, levels, zone, faction; then step, and goals like accept 123, kill 6 \"Kobold\", collect, turnin 123, goto 47.6,35.1, tip.")
	page.Help:SetWordWrap(true)
	page.Edit = K.Editor(root)
	page.Edit.psOnChange = function(user) if user then dirty = true end end
	page.Status = K.Text(root, "body", "textDim")
	page.Status:SetWordWrap(true)
	page.Status:SetJustifyV("TOP")
	return root
end

local function layout(root, w, h)
	page.List:SetSize(LEFT_W, h - 32)
	local x = LEFT_W + 16
	local rw = w - x
	page.Play:ClearAllPoints()
	page.Play:SetPoint("TOPLEFT", root, "TOPLEFT", x, 0)
	page.SaveB:ClearAllPoints()
	page.SaveB:SetPoint("LEFT", page.Play, "RIGHT", 6, 0)
	page.Writer:ClearAllPoints()
	page.Writer:SetPoint("LEFT", page.SaveB, "RIGHT", 6, 0)
	page.Delete:ClearAllPoints()
	page.Delete:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
	page.Help:ClearAllPoints()
	page.Help:SetPoint("TOPLEFT", root, "TOPLEFT", x, -32)
	page.Help:SetWidth(rw)
	page.Edit.Scroll:ClearAllPoints()
	page.Edit.Scroll:SetPoint("TOPLEFT", root, "TOPLEFT", x, -62)
	page.Edit:Layout(rw, h - 62 - 70)
	page.Status:ClearAllPoints()
	page.Status:SetPoint("TOPLEFT", page.Edit.Scroll, "BOTTOMLEFT", 0, -8)
	page.Status:SetWidth(rw)
	page.Status:SetHeight(60)
end

local function show()
	if not studio() then return end
	if sel and not studio().Draft(sel) then sel = nil end
	choose(sel)
end

NG.AddScreen({ key = "studiowriter", page = "Studio Writer", icon = "icon-note", order = 72,
	subtitle = "Write your own guides; built-in guides are copied here to edit.", build = build, layout = layout, show = show })

-- Copy to Studio (Guides page): an editable copy of a built-in guide, opened here.
function NG:CopyGuideToStudio(id)
	local St = studio()
	if not (St and St.CopyGuide) then return false end
	local key, report = St.CopyGuide(id)
	if not key then return false, report end
	sel = key
	if ns.UI.ShowOptions then ns.UI.ShowOptions("studiowriter") end
	local r = type(report) == "table" and report or {}
	setStatus(r.compiled and ("Copied as " .. tostring(r.id) .. ". Edit it, then Save & play.")
		or ("Copied. Fix the lines below, then Save & play. " .. table.concat(r.errors or {}, " ")), r.compiled and "success" or "warning")
	return true
end
function NG:StudioIsMine(id) local St = studio() return St and St.IsMine and St.IsMine(id) or false end

-- for the tests (tests/harness.lua)
NG.ScreenPages = NG.ScreenPages or {}
NG.ScreenPages.studio = page
