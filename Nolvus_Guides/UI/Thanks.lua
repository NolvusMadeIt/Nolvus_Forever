local ADDON, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local floor, max, ipairs = math.floor, math.max, ipairs

local SH = W.SHELL
local GAP = 24
local ROW = 22
local PANEL_HEAD = 44
local PODIUM_H = 132
local DOT = "  \194\183  "

local T = {}
UI.Thanks = T

ns.RepoURL = (ns.Links and ns.Links.repo) or ""

-- The Nolvus app writes the testers into Core/LevelingGuides.lua (Q.credits). A fresh install of the
-- addon replaces that file, so the last list read is kept in NolvusDB and shown until the app writes it again.
local function appCredits()
	local Q = rawget(_G, "NolvusModuleQueue")
	local c = type(Q) == "table" and Q.credits
	local db = rawget(_G, "NolvusDB")
	if type(c) == "table" and ((type(c.contributors) == "table" and #c.contributors > 0) or (type(c.top) == "table" and #c.top > 0)) then
		if type(db) == "table" then db.appCredits = { contributors = c.contributors, top = c.top } end
		return c
	end
	local kept = type(db) == "table" and db.appCredits
	return type(kept) == "table" and kept or nil
end

local function credits()
	local c = ns.Credits or { supporters = {}, contributors = {} }
	local a = appCredits()
	if a and type(a.contributors) == "table" and #a.contributors > 0 then
		return { supporters = c.supporters, contributors = a.contributors }
	end
	return c
end

local function topNames()
	local a = appCredits()
	local out = {}
	if a and type(a.top) == "table" then
		for i = 1, math.min(5, #a.top) do
			if type(a.top[i]) == "string" and a.top[i] ~= "" then out[#out + 1] = a.top[i] end
		end
	end
	return #out > 0 and out or nil
end

local function entry(e)
	if type(e) == "string" then return e, nil end
	if type(e) == "table" and type(e.name) == "string" then
		return e.name, tonumber(e.prs)
	end
	return nil, nil
end

function T.Names()
	local c = credits()
	local sup, con = {}, {}
	for _, e in ipairs(c.supporters or {}) do
		local n = entry(e)
		if n and n ~= "" then sup[#sup + 1] = n end
	end
	for _, e in ipairs(c.contributors or {}) do
		local n = entry(e)
		if n and n ~= "" then con[#con + 1] = n end
	end
	return sup, con
end

local function contributorRows()
	local rows, counted = {}, false
	for _, e in ipairs(credits().contributors or {}) do
		local n, prs = entry(e)
		if n and n ~= "" then
			local count
			if prs then
				counted = true
				count = prs == 1 and L["1 pull request"] or L["%d pull requests"]:format(prs)
			end
			rows[#rows + 1] = { n, count }
		end
	end
	return rows, counted
end

local function esc(s) return ns.EscapeText and ns.EscapeText(s) or s end

local function bodyWidth()
	local win = UI.Options and UI.Options.frame
	return win and win.BodyWidth or 640
end

---------------------------------------------------------------------------
-- The header line
---------------------------------------------------------------------------

local last
function T.PickName(rand)
	local sup, con = T.Names()
	local all, seen = {}, {}
	for _, list in ipairs({ sup, con }) do
		for _, n in ipairs(list) do
			if not seen[n] then seen[n] = true; all[#all + 1] = n end
		end
	end
	if #all == 0 then return nil end
	if #all == 1 then return all[1] end
	rand = rand or math.random
	local n
	repeat n = all[rand(#all)] until n ~= last
	last = n
	return n
end

function T.HeaderLink(f)
	local b = CreateFrame("Button", nil, f.Header)
	b:SetHeight(20)
	b.Lead = W.Text(b, "small", "textMuted")
	b.Lead:SetText(L["Special thanks to:"])
	b.Name = W.Text(b, "small", "accent")
	b.Name:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	b.Lead:SetPoint("RIGHT", b.Name, "LEFT", -4, 0)
	b.Line = W.Tex(b, "ARTWORK")
	b.Line:SetPoint("TOPLEFT", b.Name, "BOTTOMLEFT", 0, -2)
	b.Line:SetPoint("TOPRIGHT", b.Name, "BOTTOMRIGHT", 0, -2)
	W.Painter(b.Line, function(t)
		t:SetHeight(Theme.Pixel(b))
		t:SetVertexColor(Theme.Accent())
	end)
	b.Line:Hide()
	b.psTip = L["Contributors"]
	b.psTipLines = { L["Everyone who supports Nolvus Guides and helps build it."] }
	b.psTipAnchor = "ANCHOR_BOTTOMLEFT"
	b:SetScript("OnEnter", function(self)
		W.Color(self.Name, "text")
		self.Line:Show()
		W.SimpleTip(self)
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Name, "accent")
		self.Line:Hide()
		W.HideTip(self)
	end)
	b:SetScript("OnClick", function() if UI.ShowOptions then UI.ShowOptions("thanks") end end)

	local function place()
		b:SetWidth(b.Lead:GetStringWidth() + 4 + b.Name:GetStringWidth())
		-- the window's header layout places this line clear of the title, subtitle and Menu scale
		if W.PlaceHeaderText then
			W.PlaceHeaderText(f)
			return
		end
		b:ClearAllPoints()
		local sub, title = rawget(f, "Subtitle"), rawget(f, "Title")
		local anchor = (sub and sub:IsShown()) and sub or title
		local tools = rawget(f, "HeaderTools")
		if tools and tools:IsShown() then
			b:SetPoint("TOPRIGHT", tools, "BOTTOMRIGHT", 0, -6)
		elseif anchor then
			b:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
		else
			b:SetPoint("BOTTOMLEFT", f.Header, "BOTTOMLEFT", SH.pad, 10)
		end
	end
	local function draw()
		local name = T.PickName()
		b:SetShown(name ~= nil)
		if not name then return end
		b.Name:SetText(esc(name))
		place()
	end
	f.ThanksLink, f.PlaceThanks = b, place
	f:HookScript("OnShow", draw)
	Theme.OnChanged(place)
	draw()
	return b
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local function flanked(parent, text)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(16)
	f.Text = W.Text(f, "caption", "accent")
	f.Text:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.Text:SetText(text:upper())
	f.Left = W.Tex(f, "ARTWORK", nil, "accentLine")
	f.Left:SetSize(36, 1)
	f.Left:SetPoint("RIGHT", f.Text, "LEFT", -10, 0)
	f.Right = W.Tex(f, "ARTWORK", nil, "accentLine")
	f.Right:SetSize(36, 1)
	f.Right:SetPoint("LEFT", f.Text, "RIGHT", 10, 0)
	return f
end

local function podium(parent, title)
	local p = CreateFrame("Frame", nil, parent)
	p:SetHeight(PODIUM_H)
	p.Glow = W.Tex(p, "BACKGROUND", "glow")
	p.Glow:SetSize(120, 120)
	p.Emblem = W.Tex(p, "ARTWORK", "emblem", "accent")
	p.Emblem:SetSize(36, 36)
	p.Emblem:SetPoint("TOP", p, "TOP", 0, 0)
	p.Glow:SetPoint("CENTER", p.Emblem, "CENTER", 0, 0)
	W.Painter(p.Glow, function(t) local r, g, b = Theme.Accent(); t:SetVertexColor(r, g, b, 0.14) end)
	p.Title = flanked(p, title)
	p.Title:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -44)
	p.Title:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -44)
	p.Name = W.Text(p, "hero", "text")
	p.Name:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -68)
	p.Name:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -68)
	p.Name:SetJustifyH("CENTER")
	p.Name:SetWordWrap(false)
	p.Rest = W.Text(p, "label", "textDim")
	p.Rest:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -108)
	p.Rest:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -108)
	p.Rest:SetJustifyH("CENTER")
	p.Rest:SetWordWrap(false)
	return p
end

local function fillPodium(p, names, empty)
	if #names == 0 then
		p.Name:SetText(empty)
		W.Color(p.Name, "textMuted")
		p.Rest:SetText("")
		return
	end
	W.Color(p.Name, "text")
	p.Name:SetText(esc(names[1]))
	local accent = "|c" .. Theme.Hex("accent")
	local rest = {}
	for i = 2, 3 do
		if names[i] then rest[#rest + 1] = accent .. "#" .. i .. "|r  " .. esc(names[i]) end
	end
	p.Rest:SetText(table.concat(rest, DOT))
end

local function panel(parent, title, note)
	-- FlareUI's section box (Settings/Panel.lua SectionBox and SectionHeader, MIT): black at 0.25 in
	-- the thin bronze edge, the heading in Blizzard's yellow GameFontNormalLarge 8 px over a bronze line
	-- 2 px up, the note small and grey at the heading's right
	local p = CreateFrame("Frame", nil, parent)
	W.Flare.Box(p, ns.Theme.FLARE.SECTION_BOX_ALPHA)   -- FlareUI section box, Panel.lua 1851
	p.Title = W.Flare.Text(p, "GameFontNormalLarge")
	p.Title:SetText(title)
	p.Title:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 16, -(PANEL_HEAD - 12))
	p.Note = W.Flare.Text(p, "GameFontDisableSmall", "RIGHT")
	p.Note:SetText(note)
	p.Note:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -16, -(PANEL_HEAD - 11))
	p.Rule = W.Flare.Line(p)
	p.Rule:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -(PANEL_HEAD - 6))
	p.Rule:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -(PANEL_HEAD - 6))
	p.Empty = W.Text(p, "note", "textMuted")
	p.Empty:SetWordWrap(true)
	p.Empty:SetJustifyH("LEFT")
	p.Empty:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -(PANEL_HEAD + 6))
	p.Empty:SetPoint("RIGHT", p, "RIGHT", -16, 0)
	p.rows = {}
	return p
end

local function panelRow(p, i)
	local r = p.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, p)
	r:SetHeight(ROW)
	r:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -(PANEL_HEAD + 4 + (i - 1) * ROW))
	r:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -(PANEL_HEAD + 4 + (i - 1) * ROW))
	r.Rank = W.Text(r, "small", "textMuted")
	r.Rank:SetJustifyH("RIGHT")
	r.Rank:SetWidth(22)
	r.Rank:SetPoint("LEFT", r, "LEFT", 0, 0)
	r.Count = W.Text(r, "small", "textMuted")
	r.Count:SetPoint("RIGHT", r, "RIGHT", 0, 0)
	-- FlareUI's row light under the pointer
	r:EnableMouse(true)
	r.Hl = r:CreateTexture(nil, "HIGHLIGHT")
	r.Hl:SetPoint("TOPLEFT", r, "TOPLEFT", -6, 0)
	r.Hl:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 6, 0)
	W.Flare.Rounded(r.Hl, 1, 0.82, 0.45, 0.10)
	r.Name = W.Text(r, "body", "text")
	r.Name:SetWordWrap(false)
	r.Name:SetJustifyH("LEFT")
	r.Name:SetPoint("LEFT", r.Rank, "RIGHT", 10, 0)
	r.Name:SetPoint("RIGHT", r.Count, "LEFT", -8, 0)
	p.rows[i] = r
	return r
end

local function fillPanel(p, rows, empty)
	for i, e in ipairs(rows) do
		local r = panelRow(p, i)
		r.Rank:SetText(i .. ".")
		W.Color(r.Rank, i <= 3 and "accent" or "textMuted")
		r.Name:SetText(esc(e[1]))
		W.Color(r.Name, i == 1 and "accent" or "text")
		r.Count:SetText(e[2] or "")
		r:Show()
	end
	for i = #rows + 1, #p.rows do p.rows[i]:Hide() end
	p.Empty:SetShown(#rows == 0)
	p.Empty:SetText(empty or "")
	if #rows == 0 then return PANEL_HEAD + 6 + p.Empty:GetStringHeight() + 18 end
	return PANEL_HEAD + 4 + #rows * ROW + 14
end

function T.Build(view)
	local lead = W.Text(view, "title", "text")
	lead:SetJustifyH("CENTER")
	lead:SetText(L["Thank you to everyone who supports Nolvus Guides and helps build it"])

	local topSup = podium(view, L["Top supporter"])
	local topCon = podium(view, L["Top contributor"])
	local divider = W.Divider(view, true)

	local supPanel = panel(view, L["Supporters"], "")
	local conPanel = panel(view, L["Contributors"], "")

	-- the other credits in the same FlareUI section boxes, left-aligned
	local FS = ns.Theme.FLARE
	local IN = FS.SEC_X + FS.ROW_LABEL_X   -- rows 10 in the box, text 6 in the row (Panel.lua 22, 766)
	local credBox = panel(view, L["Credits"], "")
	local flareBox = panel(view, L["FlareUI credits"], "")
	credBox.Empty:Hide()
	flareBox.Empty:Hide()
	local closing = W.Text(credBox, "small", "textMuted")
	closing:SetJustifyH("LEFT")
	closing:SetText(L["Thank you for making Nolvus Guides possible."])

	local CREDITS = {
		{ L["Database data from"], "ForeverDB", "https://foreverdb.net" },
		{ L["Window and UI kit from"], "FlareUI", "https://addons.wago.io/addons/O67bb0N3" },
	}
	-- FlareUI's own credits, as its Credits panel lists them (its code is MIT; see LICENSES)
	local G = "|cffffd100"
	local flareText = W.Text(flareBox, "small", "text")
	flareText:SetJustifyH("LEFT")
	flareText:SetSpacing(3)
	flareText:SetText(table.concat({
		"* " .. string.format(L["FlareUI by %s."], G .. "Malkkav|r"),
		"* " .. string.format(L["Doggie art by %s."], G .. "Clari Turela|r"),
		"* " .. string.format(L["%s for the help with aura frames."], G .. "sampconrad|r"),
		"* " .. string.format(L["%s for the settings' new look idea."], G .. "Jeor|r"),
		"* " .. string.format(L["%s for too many things to list here."], G .. "parchinskiy|r"),
		"* " .. string.format(L["%s for the loot roll window and the Cooldown Manager."], G .. "Kabaday|r"),
		"* " .. string.format(L["%s for the minimap Info Bar."], G .. "Celbrund|r"),
		"* " .. string.format(L["%s for improving the addon's testing."], G .. "Bill|r"),
	}, "\n"))
	local flareLicences = W.Text(flareBox, "small", "textMuted")
	flareLicences:SetJustifyH("LEFT")
	flareLicences:SetText(L["Check the LICENSES for all Licenses used."])
	local creditRows = {}
	for i, c in ipairs(CREDITS) do
		local label = W.Text(credBox, "small", "textMuted")
		label:SetText(c[1])
		local link = W.Link(credBox, c[2], function()
			UI.ShowCopy(c[2], c[3])
		end, { role = "small" })
		creditRows[i] = { label = label, link = link }
	end

	view.Supporters, view.Contributors = supPanel, conPanel
	view.Refresh = function()
		local width = bodyWidth()
		local cw = (width - GAP) / 2
		local x0 = SH.pad
		local y = 22
		lead:ClearAllPoints()
		lead:SetPoint("TOPLEFT", view, "TOPLEFT", x0, -y)
		lead:SetWidth(width)
		y = y + lead:GetStringHeight() + 8

		y = y + 30

		local sup, con = T.Names()
		fillPodium(topSup, sup, L["No names here yet."])
		fillPodium(topCon, topNames() or con, L["No names here yet."])
		for i, p in ipairs({ topSup, topCon }) do
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", view, "TOPLEFT", x0 + (i - 1) * (cw + GAP), -y)
			p:SetWidth(cw)
		end
		divider:ClearAllPoints()
		divider:SetPoint("TOP", view, "TOPLEFT", x0 + width / 2, -(y + 12))
		divider:SetHeight(PODIUM_H - 24)
		y = y + PODIUM_H + 16

		local supRows = {}
		for i, n in ipairs(sup) do supRows[i] = { n } end
		local conRows, counted = contributorRows()
		conPanel.Note:SetText(counted and L["on GitHub"] or "")
		local h = max(fillPanel(supPanel, supRows, L["No names here yet."]),
			fillPanel(conPanel, conRows, L["No names here yet."]))
		for i, p in ipairs({ supPanel, conPanel }) do
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", view, "TOPLEFT", x0 + (i - 1) * (cw + GAP), -y)
			p:SetSize(cw, h)
		end
		y = y + h + 18

		-- Credits box: the thanks line, then each "from" line with its link, one row each
		local inner = width - 2 * IN
		local top = PANEL_HEAD + 4
		closing:ClearAllPoints()
		closing:SetWidth(inner)
		closing:SetPoint("TOPLEFT", credBox, "TOPLEFT", IN, -top)
		local cy = top + closing:GetStringHeight() + 8
		for _, r in ipairs(creditRows) do
			W.SetLinkText(r.link, r.link.Label:GetText())
			r.label:ClearAllPoints()
			r.label:SetPoint("TOPLEFT", credBox, "TOPLEFT", IN, -(cy + 4))
			r.link:ClearAllPoints()
			r.link:SetPoint("LEFT", r.label, "RIGHT", 6, 0)
			cy = cy + ROW
		end
		credBox:ClearAllPoints()
		credBox:SetPoint("TOPLEFT", view, "TOPLEFT", x0, -y)
		credBox:SetSize(width, cy + FS.SEC_BOTTOM)
		y = y + cy + FS.SEC_BOTTOM + FS.SEC_GAP
		-- FlareUI credits box: its list, then the licences line
		flareText:ClearAllPoints()
		flareText:SetWidth(inner)
		flareText:SetPoint("TOPLEFT", flareBox, "TOPLEFT", IN, -top)
		local fy = top + flareText:GetStringHeight() + 10
		flareLicences:ClearAllPoints()
		flareLicences:SetWidth(inner)
		flareLicences:SetPoint("TOPLEFT", flareBox, "TOPLEFT", IN, -fy)
		fy = fy + flareLicences:GetStringHeight()
		flareBox:ClearAllPoints()
		flareBox:SetPoint("TOPLEFT", view, "TOPLEFT", x0, -y)
		flareBox:SetSize(width, fy + FS.SEC_BOTTOM + 4)
		y = y + fy + FS.SEC_BOTTOM + 4
		return y + 18
	end
end
