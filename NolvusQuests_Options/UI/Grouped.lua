






































local ns = NolvusQuests
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local O = UI.Options
local K = O.Kit
local SH = W.SHELL
local floor, max, min, ipairs, pairs, type = math.floor, math.max, math.min, ipairs, pairs, type

local G = {}
O.Grouped = G



















G.TREE = {
	{ key = "guiding", label = L["Guiding"], icon = "star",
		pages = { "guide", "questing", "map", "discovery" } },
	{ key = "qol", label = L["Quality of Life"], iconPage = "qualityoflife",
		pages = { "qualityoflife" } },
	{ key = "look", label = L["Look"], iconPage = "theme",
		pages = { "guidewindow", "theme", "arrow", "mappins", "routelines", "buttons", "alerts", "trackers" } },
	{ key = "setup", label = L["Setup"], iconPage = "profiles",
		pages = { "language", "profiles", "gamepad" } },


	{ key = "addons", label = L["Add-ons"], iconPage = "integrations",
		pages = { "integrations", "guidepacks", "recorder" } },


	{ key = "about", label = L["About"], iconPage = "about", foot = true,
		pages = { "about", "thanks" } },
}





local SEP = " \226\128\186 "
local WIDE = 1240
local SIDE = { MIN = 300, MAX = 400, GAP = 16, EDGE = 16 }
local PIN_MAX = 8

local SUBTITLES = {
	guidewindow = L["The guide window's frame, bars, step card, tips and progress bar."],
	guiding = L["What Nolvus does for you while you level: suggestions, quests, rewards, buttons, rares."],
	arrowmap = L["The arrow, its routes, and what Nolvus draws on the world map and the minimap."],
	look = L["The theme every Nolvus window wears, the action buttons, the alert cards and the trackers."],
	setup = L["Language, profiles and gamepad."],
	addons = L["Other addons, community guides and the recorder."],
}

local homes, dirty = nil, true



local st = { page = {}, tab = {}, filter = "all" }
local B = { views = {}, depKeys = {} }
local shown = false
local render, navSelect, hookPins, changedKeys, changedTabs, changedJump




local function previewHidden(wide)
	local v = ns.DB().optionsPreviewHidden
	if v == nil then return not wide end
	return v and true or false
end




local migrated = false
function G.MigrateSaved()
	if migrated then return end
	migrated = true
	local db = ns.DB()
	if db.optionsSideHidden ~= nil and db.optionsPreviewHidden == nil then
		db.optionsPreviewHidden = db.optionsSideHidden and true or false
	end
	db.optionsSideHidden = nil
end

function G.On()
	return ns.DB().optionsLayout == "grouped"
end

local function win() return K.window() end

local function dropViews()
	for _, v in pairs(B.views) do
		v:Hide()
		local host = rawget(v, "PreviewHost")
		if host then host:Hide() end
	end
	B.views = {}
end




local tree
function G.Tree()
	if tree then return tree end
	local byKey, placed, at, out = {}, {}, {}, {}
	for _, p in ipairs(K.pages) do byKey[p.key] = p end
	for _, spec in ipairs(G.TREE) do
		local g = { key = spec.key, label = spec.label, icon = spec.icon, foot = spec.foot, pages = {} }
		if not g.icon and spec.iconPage and byKey[spec.iconPage] then g.icon = byKey[spec.iconPage].icon end
		for _, k in ipairs(spec.pages or {}) do
			local p = byKey[k]
			if p and not placed[p] then
				placed[p] = true
				g.pages[#g.pages + 1] = p
			end
		end
		out[#out + 1] = g
		at[g.key] = at[g.key] or g
	end
	for _, p in ipairs(K.pages) do
		if not placed[p] then
			local gk = K.groupOf(p)
			local g = at[gk]
			if not g then
				g = { key = gk, pages = {} }
				for _, cg in ipairs(K.groups) do if cg.key == gk then g.label = cg.label end end
				out[#out + 1] = g
				at[gk] = g
			end
			g.pages[#g.pages + 1] = p
		end
	end
	local built = {}
	for _, g in ipairs(out) do
		if #g.pages > 0 then
			g.label = g.label or g.pages[1].name
			g.icon = g.icon or g.pages[1].icon or "gear"
			built[#built + 1] = g
		end
	end
	tree = built
	return tree
end




local function pageTabs(p)
	local tabs = K.shownTabs(p)
	local e = G.EssentialsTab and G.EssentialsTab(p)
	if not e then return tabs end
	local out = { e }
	for _, t in ipairs(tabs) do
		if t.name ~= e.name then out[#out + 1] = t end
	end
	return out
end
G.Tabs = pageTabs


local function groupOfPage(p, tree)
	for _, g in ipairs(tree or G.Tree()) do
		for _, gp in ipairs(g.pages) do if gp == p then return g end end
	end
end



local function flatPage(g)
	if g.foot or #g.pages ~= 1 then return nil end
	local p = g.pages[1]
	if p.custom or p.empty or #pageTabs(p) < 2 then return nil end
	return p
end


local function tabKey(p, t) return "t:" .. p.key .. "\t" .. t.name end

local function groupBy(key, tree)
	for _, g in ipairs(tree or G.Tree()) do if g.key == key then return g end end
end

local function rowsOf(sec)
	local out = {}
	for _, c in ipairs(sec.controls) do if K.available(c) then out[#out + 1] = c end end
	return out
end


local function homeRows(sec)
	local out = {}
	for _, c in ipairs(sec.controls) do
		if K.available(c) and not rawget(c, "ref") then out[#out + 1] = c end
	end
	return out
end

local function secShown(sec)
	if not K.sectionShown(sec) then return false end
	if #rowsOf(sec) > 0 then return true end
	return sec.toggle ~= nil and K.available(sec.toggle)
end

local function tabVisible(t)
	for _, sec in ipairs(t.sections) do if secShown(sec) then return true end end
	return false
end



local function pageShown(p)
	if p.custom or p.empty then return true end
	for _, t in ipairs(p.tabs) do if tabVisible(t) then return true end end
	return false
end






local function toggleHomes()
	if dirty or not homes then
		homes = {}
		for _, g in ipairs(G.Tree()) do
			for _, p in ipairs(g.pages) do
				for _, t in ipairs(p.tabs) do
					for _, sec in ipairs(t.sections) do
						local tg = sec.toggle
						if tg and tg.key and not rawget(tg, "ref") and not homes[tg.key] then homes[tg.key] = { page = p, tab = t, section = sec } end
					end
				end
			end
		end
		dirty = false
		dropViews()
	end
	return homes
end




function G.Invalidate()
	dirty, tree = true, nil
end
W.OnOptionsRegistered(function() G.Invalidate() end)

local function eachSetting(c, fn)
	fn(c)
	for _, e in ipairs(c.extras or {}) do fn(e) end
	for _, m in ipairs(c.more or {}) do eachSetting(m, fn) end
end

local function modified(x)
	return x.key ~= nil and x.kind ~= "button" and x.kind ~= "binding" and K.available(x) and W.Modified(x.key) and true or false
end



local function toggleChanged(sec)
	local t = sec.toggle
	if not (t and t.key and modified(t)) then return false end
	local h = toggleHomes()[t.key]
	if not (h and h.section == sec) then return false end
	for _, c in ipairs(homeRows(sec)) do if c.key == t.key then return false end end
	return true
end

local function rowChanged(c)
	local hit = false
	eachSetting(c, function(x) if modified(x) then hit = true end end)
	return hit
end


local function unseen(c)
	if not (c.new and c.page) then return false end
	local seen = K.seenTable()
	return K.newer(c.new, seen[c.page.key]) and K.newer(c.new, seen["*"])
end



local function eachPageShown(p, fn)
	if p.custom then return end
	for _, t in ipairs(p.tabs) do
		for _, sec in ipairs(t.sections) do
			if K.sectionShown(sec) then fn(sec, homeRows(sec), p, t) end
		end
	end
end

local function eachShown(g, fn)
	for _, p in ipairs(g.pages) do eachPageShown(p, fn) end
end

local function countsOf(walk, x)
	local changed, fresh = 0, 0
	walk(x, function(sec, rows)
		if toggleChanged(sec) then changed = changed + 1 end
		for _, c in ipairs(rows) do
			if rowChanged(c) then changed = changed + 1 end
			if unseen(c) then fresh = fresh + 1 end
		end
	end)
	return changed, fresh
end
local function eachTabShown(x, fn)
	for _, sec in ipairs(x[2].sections) do
		if K.sectionShown(sec) then fn(sec, homeRows(sec), x[1], x[2]) end
	end
end
local function groupCounts(g) return countsOf(eachShown, g) end
local function tabCounts(p, t) return countsOf(eachTabShown, { p, t }) end
local function pageCounts(p) return countsOf(eachPageShown, p) end



local function homeOf(c)
	local root = c
	while root.psOwner do root = root.psOwner end
	if rawget(root, "ref") then root = O.HomeOf(root) or root end
	local sec = rawget(root, "psSection")
	local p = rawget(root, "page")
	if not (sec and p and sec.psTab) then return nil, root end
	return { page = p, tab = sec.psTab, section = sec }, root
end



local function headOf(at)
	local g = groupOfPage(at.page)
	if not g or g.label:lower() == at.page.name:lower() then return at.page.name end
	return g.label .. SEP .. at.page.name
end


local function pathOf(at)
	local out = headOf(at)
	if #pageTabs(at.page) > 1 and at.tab.name ~= "" then out = out .. SEP .. at.tab.name end
	local name = at.section.name
	if name and name ~= "" then out = out .. SEP .. name end
	return out
end
G.PathOf = function(c)
	local at = homeOf(c)
	return at and pathOf(at) or nil
end





local search = O.Search


local function searchHits(q, tree)
	local hits = {}
	local groups = search(q) or {}
	for _, gr in ipairs(groups) do
		for _, c in ipairs(gr.controls or {}) do
			local at = homeOf(c)
			local g = at and groupOfPage(at.page, tree)
			if g then hits[g.key] = (hits[g.key] or 0) + 1 end
		end
	end
	return hits
end



local function hitTitle(at)
	local tab = at.tab.name
	if not tab or tab == "" then tab = at.section.name end
	if not tab or tab == "" then
		return headOf(at)
	end
	return at.page.name .. SEP .. tab
end


function O.Search(q)
	local groups, count, suggestions, page = search(q)
	if G.On() and type(groups) == "table" then
		for _, gr in ipairs(groups) do
			local c = gr.controls and gr.controls[1]
			local at = c and homeOf(c)
			if at then gr.title = hitTitle(at) end
		end
	end
	return groups, count, suggestions, page
end







local function pins()
	local db = ns.DB()
	if type(db.optionsPins) ~= "table" then db.optionsPins = {} end
	return db.optionsPins
end

local function pinnedAt(key)
	for i, k in ipairs(pins()) do if k == key then return i end end
end
G.Pinned = function(key) return pinnedAt(key) ~= nil end




local function navAll() return ns.DB().optionsNavAll == true end
local function railOn() return ns.DB().optionsRail == true end


local PINNABLE = { toggle = true, slider = true, dropdown = true, font = true }



local function moduleOff(c)
	local at, root = homeOf(c)
	local t = at and at.section.toggle
	if not (t and t ~= root and t.key and K.available(t)) then return false end
	return not ns.Get(t.key)
end



local function pinDisabled(c)
	local rowOff = K.disabledOf(c)
	return function() return rowOff() or moduleOff(c) end
end




local function marksTip(changed, new)
	if changed and changed > 0 and new then
		return L["Settings on this page changed from their default"] .. "\n" .. L["New settings on this page"]
	end
	if changed and changed > 0 then return L["Settings on this page changed from their default"] end
	if new then return L["New settings on this page"] end
	return nil
end







function G.NavItems()
	local items, q = {}, K.query()
	local tree = G.Tree()
	local hits = q ~= "" and searchHits(q, tree) or nil
	local rail, all = railOn(), navAll()
	local foot = {}
	for _, g in ipairs(tree) do
		if g.foot and not rail then
			for _, p in ipairs(g.pages) do
				if pageShown(p) or p == B.page then foot[#foot + 1] = p end
			end
		else
			local open = not hits and shown and not rail and (all or g.key == st.group)
			local it = { key = "b:" .. g.key, label = g.label, icon = g.icon, open = open or nil, rowH = rail and 48 or 44 }
			if hits then
				it.count = hits[g.key] or 0
			else
				local _, fresh = groupCounts(g)
				it.new = fresh > 0 or nil
				it.markTip = it.new and L["New settings in this group"] or nil
			end
			if rail then
				it.open = (not hits and shown and g.key == st.group) or nil
				local fly = { { heading = true, label = g.label } }
				local fp = flatPage(g)
				if fp then
					for _, t in ipairs(pageTabs(fp)) do fly[#fly + 1] = { key = tabKey(fp, t), label = t.name } end
				else
					for _, p in ipairs(g.pages) do
						if pageShown(p) or p == B.page then fly[#fly + 1] = { key = p.key, label = p.name } end
					end
				end
				it.flyout = fly
			end
			items[#items + 1] = it

			local fp = open and flatPage(g)
			if fp then
				for _, t in ipairs(pageTabs(fp)) do
					local n, fresh = tabCounts(fp, t)
					local new = (not hits and fresh > 0) or nil
					items[#items + 1] = { key = tabKey(fp, t), label = t.name, indent = true,
						count = n > 0 and n or nil, dot = n == 0 and G.TabDot(t) or nil, new = new, markTip = marksTip(n, new) }
				end
			elseif open then
				for _, p in ipairs(g.pages) do
					if pageShown(p) or p == B.page then
						local n, fresh = pageCounts(p)
						local new = (not hits and fresh > 0) or nil
						items[#items + 1] = { key = p.key, label = p.name, indent = true,
							count = n > 0 and n or nil, dot = p.dot and p.dot() or nil, new = new, markTip = marksTip(n, new) }
					end
				end
			end
		end
	end
	if rail then return items end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { heading = true, label = L["Pinned"] }




	local any, hidden = false, 0
	for _, key in ipairs(pins()) do
		local c = O.ControlByKey(key)
		if c and K.available(c) then
			any = true
			items[#items + 1] = { part = "pin", pin = key, key = "p:" .. key, control = c, label = K.labelOf(c) or key, disabled = pinDisabled(c),
				choices = function() return K.choicesOf(c) end }
		else
			hidden = hidden + 1
		end
	end
	if not any and hidden > 0 then
		items[#items + 1] = { heading = true, label = string.format(L["Pinned, not available here: %d"], hidden) }
		items[#items + 1] = { key = "pins:clear", label = L["Clear"], icon = "flag" }
	elseif not any then
		items[#items + 1] = { heading = true, label = L["Pin a setting with the flag on its row."] }
	end


	local names, active = K.profileNames()
	if #foot > 0 or names then items[#items + 1] = { part = "fill", fill = true } end
	if #foot > 0 then
		items[#items + 1] = { separator = true }
		for _, p in ipairs(foot) do
			local n, fresh = pageCounts(p)
			local new = (not hits and fresh > 0) or nil
			items[#items + 1] = { key = p.key, label = p.name, icon = p.icon,
				count = n > 0 and n or nil, new = new, markTip = marksTip(n, new) }
		end
	end
	if names then
		local name = K.profileLabel(active)
		items[#items + 1] = { separator = true }
		items[#items + 1] = { part = "profile", profile = name, key = "profile", label = name, caption = L["Profile"], action = L["Switch"],
			tip = string.format(L["Profile: %s"], name) }
	end
	return items
end


function G.NavKey()
	if not (shown and G.On()) or K.query() ~= "" then return nil end
	return B.navKey
end



local function clearHiddenPins()
	W.Modal({ title = L["Clear the pins not available here?"], icon = "flag", danger = true, action = L["Clear"],
		text = L["They come off the list on every character. The pins you see here stay."],
		onAccept = function()
			local gone = {}
			for _, key in ipairs(pins()) do
				local c = O.ControlByKey(key)
				if not (c and K.available(c)) then gone[#gone + 1] = key end
			end
			for _, key in ipairs(gone) do G.Pin(key, false) end
		end })
end




function navSelect(key)
	if type(key) ~= "string" then O.Select(key) return true end
	if key == "pins:clear" then
		clearHiddenPins()
		return true
	end
	if key == "profile" then
		local card = rawget(win(), "NavProfile")
		if card and card:IsShown() then K.profileMenu(card.Action) end
		return true
	end
	if key:sub(1, 2) == "p:" then
		local c = O.ControlByKey(key:sub(3))
		if c then G.Jump(c) end
		return true
	end
	if key:sub(1, 2) == "t:" then
		local pk, tn = key:match("^t:([^\t]*)\t(.*)$")
		if pk then
			O.Select(pk, tn)
			return true
		end
	end
	O.Select(key)
	return true
end
G.NavSelect = function(key)
	if not (shown and G.On()) then return false end
	return navSelect(key)
end


local function redrawNav()
	if shown and win() then W.ShellNav(win(), G.NavItems(), G.NavKey(), navSelect) end
end


function G.Pin(key, on)
	if type(key) ~= "string" then return false end
	local list, at = pins(), pinnedAt(key)
	if on == nil then on = not at end
	if on and not at then
		if #list >= PIN_MAX then return false end
		list[#list + 1] = key
	elseif not on and at then
		table.remove(list, at)
	end
	redrawNav()
	return true
end






local function navHead()
	if B.Head then return B.Head end
	local side = win().Sidebar
	local h = {}
	h.Rail = W.IconButton(side, "chevron-left", 22, L["Fold the sidebar to icons"], function() G.SetRail(not railOn()) end, 12)
	W.SetFramed(h.Rail, "icon")
	h.Expand = W.Button(side, L["Expand all"], function() G.SetNavAll(not navAll()) end,
		{ height = 22, ghost = true, icon = "chevron-down" })
	h.Expand.psTight = true
	h.Expand.psTip = L["Expand all"]
	B.Head = h
	return h
end
G._navHead = function() return B.Head end

local function paintHead()
	local w = win()
	if not w then return end
	local h, side, rail, all = navHead(), w.Sidebar, railOn(), navAll()
	h.Rail:ClearAllPoints()
	h.Expand:ClearAllPoints()




	local cy = SH.header + SH.tabs - 16
	if rail then
		h.Rail:SetPoint("CENTER", side, "TOP", 0, -cy)
	else
		h.Rail:SetPoint("CENTER", side, "TOPRIGHT", -(SH.side - 4) - 11, -cy)
		h.Expand:SetPoint("LEFT", side, "TOPLEFT", SH.side - 8, -cy)
	end
	W.SetIcon(h.Rail, rail and "chevron-right" or "chevron-left")
	h.Rail.psTip = rail and L["Show the sidebar"] or L["Fold the sidebar to icons"]
	W.SetButtonText(h.Expand, all and L["Collapse all"] or L["Expand all"])
	h.Expand.Icon:SetTexture(Theme.Media(all and "chevron-up" or "chevron-down"))
	h.Expand.psTip = all and L["Collapse all"] or L["Expand all"]
	h.Rail:Show()
	h.Expand:SetShown(not rail)
end


local function sidebarMode(on)
	local w = win()
	if not w then return end
	W.ShellNavRail(w, on and railOn())
	if not (on and railOn()) then W.ShellFlyoutHide(w) end
	if on then
		paintHead()
	elseif B.Head then
		B.Head.Rail:Hide()
		B.Head.Expand:Hide()
	end
end



function G.SetNavAll(on)
	ns.DB().optionsNavAll = on and true or nil
	if shown then
		paintHead()
		redrawNav()
	end
end



function G.SetRail(on)
	ns.DB().optionsRail = on and true or nil
	if not on then W.ShellFlyoutHide(win()) end
	if shown then render({ keep = true }) end
end


G._flyout = function() return W.ShellFlyoutFrame() end






local function bandButton()
	local w = win()
	local b = CreateFrame("Button", nil, w.TabRow)
	b:SetHeight(24)
	b.Ground = W.Tex(b, "BACKGROUND")
	b.Ground:SetAllPoints(b)
	W.Color(b.Ground, "shade", 0.22)
	b.Edge = W.Divider(b)
	b.Edge:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	b.Edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	b.Dot = W.Tex(b, "ARTWORK", "circle", "accent")
	b.Dot:SetSize(5, 5)
	b.Label = W.Text(b, "label", "textDim")
	b.Count = W.Text(b, "number", "textMuted")
	b.Chevron = W.Tex(b, "ARTWORK", "chevron-down", "textDim")
	b.Chevron:SetSize(9, 9)
	b:SetScript("OnClick", function(self) if self.psClick then self.psClick(self) end end)
	b:SetScript("OnEnter", function(self)
		if not self.psOn then W.Color(self.Label, "text") end
		if self.psTip then W.Tooltip(self, "ANCHOR_BOTTOM", self.psTip, self.psTipLines) end
	end)
	b:SetScript("OnLeave", function(self)
		if not self.psOn then W.Color(self.Label, "textDim") end
		W.HideTooltip(self)
	end)
	return b
end



local function filterButton(i)
	B.filters = B.filters or {}
	local b = B.filters[i]
	if b then return b end
	b = bandButton()
	B.filters[i] = b
	return b
end


local function dressFilter(b, label, count, on, dot, chevron, icon)
	b.psOn = on and true or false
	b.Ground:SetShown(on and true or false)
	b.Edge:SetShown(on and true or false)
	W.Color(b.Label, on and "text" or "textDim")
	b.Label:SetText(label)
	b.Count:SetText(count or "")
	b.Count:SetShown(count ~= nil)
	b.Dot:SetShown(dot and true or false)
	if icon then
		b.Dot:SetTexture(Theme.Media(icon))
		b.Dot:SetSize(12, 12)
		W.Color(b.Dot, "textDim")
	else
		b.Dot:SetTexture(Theme.Media("circle"))
		b.Dot:SetSize(5, 5)
		W.Color(b.Dot, "accent")
	end
	b.Chevron:SetShown(chevron and true or false)
	local x = 8
	b.Dot:ClearAllPoints()
	if b.Dot:IsShown() then
		b.Dot:SetPoint("LEFT", b, "LEFT", x, 0)
		x = x + b.Dot:GetWidth() + 6
	end
	b.Label:ClearAllPoints()
	b.Label:SetPoint("LEFT", b, "LEFT", x, 0)
	x = x + b.Label:GetStringWidth()
	if count ~= nil then
		b.Count:ClearAllPoints()
		b.Count:SetPoint("LEFT", b, "LEFT", x + 5, 0)
		x = x + 5 + b.Count:GetStringWidth()
	end
	if chevron then
		b.Chevron:ClearAllPoints()
		b.Chevron:SetPoint("LEFT", b, "LEFT", x + 5, 0)
		x = x + 5 + 9
	end
	local wd = floor(x + 8 + 0.5)
	b:SetWidth(wd)
	b:Show()
	return wd
end

local FILTERS = { "all", "changed" }
local function filterLabel(f)
	return f == "changed" and L["Changed"] or L["All"]
end



function G.ChangedPages()
	local out = {}
	for _, g in ipairs(G.Tree()) do
		for _, p in ipairs(g.pages) do
			local n = pageCounts(p)
			if n > 0 then out[#out + 1] = { page = p, count = n, group = g } end
		end
	end
	return out
end

local function changedTotal()
	local n = 0
	for _, e in ipairs(G.ChangedPages()) do n = n + e.count end
	return n
end


local function pickFilter(f)
	if f == "changed" then G.Filter("changed") else G.Back() end
end


local function drawFilter(g, wide, from)
	local w = win()
	local counts = { all = nil, changed = changedTotal() }
	local right = w.psMainW - SH.pad + 8
	local start = from or 0
	local used, n = start, 0
	local function put(b, wd)
		b:ClearAllPoints()
		b:SetPoint("BOTTOMRIGHT", w.TabRow, "BOTTOMLEFT", right - used, 6)
		used = used + wd + 4
	end
	if wide then
		for i = #FILTERS, 1, -1 do
			local f = FILTERS[i]
			n = n + 1
			local b = filterButton(n)
			local wd = dressFilter(b, filterLabel(f), counts[f], st.filter == f, f ~= "all" and (counts[f] or 0) > 0)
			b.psClick = function() pickFilter(f) end
			put(b, wd)
		end
	else
		n = n + 1
		local b = filterButton(n)
		local f = st.filter
		local wd = dressFilter(b, filterLabel(f), counts[f], f ~= "all", f ~= "all", true)
		b.psClick = function(self)
			local items = {}
			for _, ff in ipairs(FILTERS) do
				local text = filterLabel(ff) .. (counts[ff] and ("  " .. counts[ff]) or "")
				items[#items + 1] = { text = text, checked = st.filter == ff, onClick = function() pickFilter(ff) end }
			end
			W.ShowMenu(self, items)
		end
		put(b, wd)
	end
	for i = n + 1, #(B.filters or {}) do B.filters[i]:Hide() end
	return used - start
end

function G._filters() return B.filters or {} end



function G.HasPreview(p)
	if not p or p.custom then return false end
	for _, t in ipairs(pageTabs(p)) do
		if t.preview then return true end
	end
	return false
end



local function previewTabOf(p, t)
	if t and t.preview then return t end
	if not (p and not p.custom) then return nil end
	for _, pt in ipairs(pageTabs(p)) do
		if pt.preview then return pt end
	end
end




local function drawPreview(g, wide, from)
	local w = win()
	local b = B.PreviewBtn
	if not b then
		b = bandButton()
		b:SetScript("OnClick", function(self)
			W.HideTooltip(self)
			G.SetPreviewHidden(self.psOn)
		end)
		B.PreviewBtn = b
	end
	if st.filter == "changed" or not G.HasPreview(B.page) then
		b:Hide()
		return 0
	end
	local open = not previewHidden(wide)
	b.psTip = open and L["Hide preview"] or L["Show preview"]
	b.psTipLines = { open and L["The rows take the full width. Nolvus keeps this for all your characters."]
		or L["A live view of what these settings change, beside the rows."] }
	local wd = dressFilter(b, L["Preview"], nil, open, true, nil, "eye")
	b:ClearAllPoints()
	b:SetPoint("BOTTOMRIGHT", w.TabRow, "BOTTOMLEFT", w.psMainW - SH.pad + 8 - (from or 0), 6)
	return wd + 4
end

function G.PreviewButton() return B.PreviewBtn end




local RIGHT_END = { drawFilter, drawPreview }
local function drawRightEnd(g, wide)
	local used = 0
	for _, fn in ipairs(RIGHT_END) do used = used + fn(g, wide, used) end
	return used
end





G.TAB_ICONS = { "sliders", "window", "menu", "gear", "layers", "star", "flag", "info", "eye", "palette", "bolt", "plug", "check" }

local function sectionPageIcon(t)
	local sec = t.sections and t.sections[1]
	local c = sec and sec.controls[1]
	if not c then return nil end
	local home = rawget(c, "ref") and O.HomeOf(c) or c
	local hp = home and rawget(home, "page")
	return hp and hp.icon
end


function G.TabIcon(p, t)
	local used = {}
	for _, x in ipairs(pageTabs(p)) do
		local pick
		for _, cand in ipairs({ rawget(x, "icon") or false, p.icon or false, sectionPageIcon(x) or false }) do
			if cand and not used[cand] then pick = cand break end
		end
		if not pick then
			for _, cand in ipairs(G.TAB_ICONS) do
				if not used[cand] then pick = cand break end
			end
		end
		pick = pick or "gear"
		if x == t then return pick end
		used[pick] = true
	end
	return rawget(t, "icon") or p.icon or "gear"
end




function G.TabDot(t)
	local hidden = false
	for _, sec in ipairs(t and t.sections or {}) do
		if K.sectionShown(sec) then
			if toggleChanged(sec) then return "filled" end
			for _, c in ipairs(homeRows(sec)) do
				if rowChanged(c) then
					local parent = rawget(c, "psChildOf")
					if parent and not O.KidsOpen(parent) then hidden = true else return "filled" end
				end
			end
		end
	end
	return hidden and "hollow" or nil
end




local function drawCrumb(group, page, desc)
	B.crumb = { group, page }
	local text = group and page and (group:lower() == page:lower() and page or group .. SEP .. page) or group or page or ""
	W.ShellTitle(win(), text, desc)
end
function G.Crumb()
	local c = B.crumb or {}
	return c[1], c[2]
end



local function side()
	if B.Side then return B.Side end
	local w = win()
	local f = CreateFrame("Frame", nil, w.Content)
	f:SetFrameStrata(w:GetFrameStrata())
	f:SetFrameLevel(w.Scroll:GetFrameLevel() + 6)
	f:EnableMouse(true)

	f.psMenu = true
	Theme.Skin(f, "panel")
	f.Close = W.IconButton(f, "close", 22, L["Close"], function() G.SetPreviewHidden(true) end, 11)
	f.Close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
	f.Close:SetFrameLevel(f:GetFrameLevel() + 4)
	f:Hide()
	B.Side = f
	return f
end
G._side = function() return B.Side end



local function pinTip(b)
	local key = b.psKey
	if pinnedAt(key) then
		b.psTip, b.psTipLines = L["Unpin from the sidebar"], nil
	elseif #pins() >= PIN_MAX then
		b.psTip, b.psTipLines = L["Pin to the sidebar"], { L["The sidebar holds eight pinned settings: unpin one first."] }
	else
		b.psTip, b.psTipLines = L["Pin to the sidebar"], nil
	end
end

local function paintPin(b)
	b.psActive = pinnedAt(b.psKey) ~= nil
	W.Color(b.Icon, b.psActive and "accent" or "icon")
	pinTip(b)
end


local function over(f)
	return f and f.IsMouseOver and f:IsMouseOver() == true
end
local function pinHeld(b)
	return over(b) or over(b:GetParent())
end

local function pinButton()
	if B.Pin then return B.Pin end
	local b = W.IconButton(win().Body, "flag", 18, L["Pin to the sidebar"], function(self)
		if G.Pin(self.psKey) then paintPin(self) end
		W.SimpleTip(self)
	end, 11)




	b:HookScript("OnLeave", function(self)
		if not pinHeld(self) then self:Hide() end
	end)
	b:SetScript("OnUpdate", function(self)
		if not pinHeld(self) then self:Hide() end
	end)
	b:Hide()
	B.Pin = b
	return b
end

local function placePin(row, c)
	if not (shown and c.key) then return end
	local b = pinButton()
	b.psKey = c.key
	b:SetParent(row)
	b:SetFrameLevel(row:GetFrameLevel() + 4)
	b:ClearAllPoints()
	local label = rawget(row, "Label")
	if label then


		b:SetPoint("RIGHT", label, "LEFT", -14 - (rawget(row, "psIndent") or 0), 0)
	else
		b:SetPoint("RIGHT", row, "LEFT", -4, 0)
	end
	paintPin(b)
	b:Show()
end
G._placePin = placePin



function hookPins(view)
	for c, row in pairs(view and view.cache or {}) do
		if type(c) == "table" and c.key and PINNABLE[c.kind] and not rawget(row, "psPinHook") then
			row.psPinHook = true
			row:HookScript("OnEnter", function(self) placePin(self, c) end)
			row:HookScript("OnLeave", function(self)
				local b = B.Pin
				if b and b:GetParent() == self and not pinHeld(b) then b:Hide() end
			end)
		end
	end
end


function G.SetPreviewHidden(hidden)
	ns.DB().optionsPreviewHidden = hidden and true or false
	if shown then render({ keep = true }) end
end


local function scrollRoom()
	local w = win()
	local sf = w.Scroll
	if not rawget(sf, "psGroupedSetPoint") then
		local set = sf.SetPoint
		sf.psGroupedSetPoint = set
		sf.SetPoint = function(self, point, rel, relPoint, x, y)
			if point == "BOTTOMRIGHT" and (B.room or 0) > 0 then x = -(4 + B.room) end
			return set(self, point, rel, relPoint, x, y)
		end
	end
	sf:ClearAllPoints()
	local ph = w.psPreviewH or 0
	sf:SetPoint("TOPLEFT", w.Content, "TOPLEFT", 0, -(4 + ph))
	sf:SetPoint("BOTTOMRIGHT", w.Content, "BOTTOMRIGHT", -4, 4)
end





local function newView()
	local v = CreateFrame("Frame", nil, win().Body)
	v:SetPoint("TOPLEFT", win().Body, "TOPLEFT", 0, 0)
	v:SetPoint("RIGHT", win().Body, "RIGHT", 0, 0)
	K.viewTables(v)
	return v
end

local function emptyNote(v, text, button)
	local w = win()
	for _, x in pairs(v.cache) do x:Hide() end
	for _, card in ipairs(v.cards) do card:Hide() end
	for _, m in ipairs(v.mids) do m:Hide() end
	if not rawget(v, "Empty") then
		v.Empty = W.Text(v, "body", "textDim")
		v.Empty:SetWordWrap(true)
		v.Empty:SetJustifyH("CENTER")
		v.EmptyIcon = W.Tex(v, "ARTWORK", "check", "textMuted")
		v.EmptyIcon:SetSize(18, 18)
		v.EmptyAll = W.Button(v, L["All"], function() G.Back() end)
	end
	v.Empty:SetText(text)
	v.Empty:SetWidth(w.BodyWidth)
	v.Empty:ClearAllPoints()
	v.Empty:SetPoint("TOP", v, "TOPLEFT", SH.pad + w.BodyWidth / 2, -96)
	v.Empty:Show()
	v.EmptyIcon:ClearAllPoints()
	v.EmptyIcon:SetPoint("BOTTOM", v.Empty, "TOP", 0, 12)
	v.EmptyIcon:SetShown(button and true or false)
	v.EmptyAll:ClearAllPoints()
	v.EmptyAll:SetPoint("TOP", v.Empty, "BOTTOM", 0, -16)
	v.EmptyAll:SetShown(button and true or false)
	return 220
end

local function hideEmpty(v)
	if rawget(v, "Empty") then
		v.Empty:Hide()
		v.EmptyIcon:Hide()
		v.EmptyAll:Hide()
	end
end










local function holds(sec, key)
	if sec.toggle and sec.toggle.key == key then return true end
	for _, x in ipairs(sec.controls) do
		local found = false
		eachSetting(x, function(y) if y.key == key then found = true end end)
		if found then return true end
	end
	return false
end

local function dependency(sec)
	local found
	for _, c in ipairs(sec.controls) do
		local h = rawget(c, "ref") and O.HomeOf(c)
		local hs = h and rawget(h, "psSection")
		if hs and hs ~= sec and h.page and hs.psTab then

			local chain = {}
			local parent, seen = rawget(h, "psParent"), { [h] = true }
			while parent and not seen[parent] do
				seen[parent] = true
				if not holds(sec, parent.key) then chain[#chain + 1] = parent end
				parent = rawget(parent, "psParent")
			end
			if hs.toggle then chain[#chain + 1] = hs.toggle end
			for _, tg in ipairs(chain) do
				if tg.key and tg.kind == "toggle" and K.available(tg) then
					local held = false
					eachSetting(c, function(x) if x.key == tg.key then held = true end end)
					if not held then
						B.depKeys[tg.key] = true
						if not found and not ns.Get(tg.key) then
							local ts = rawget(tg, "psSection") or hs
							found = { toggle = tg, home = { page = rawget(tg, "page") or h.page, tab = ts.psTab or hs.psTab, section = ts } }
						end
					end
				end
			end
		end
	end
	return found
end

G._dependency = dependency



local depRows = {}
local function depRow(sec)
	local d = dependency(sec)
	if not d then return nil end
	local row = depRows[sec]
	local label = string.format(L["Turn on %s first."], K.labelOf(d.toggle) or "")
	local button = headOf(d.home)
	if not row or row.label ~= label or row.button ~= button then
		row = { kind = "button", wide = true, label = label, button = button, help = pathOf(d.home),
			onClick = function() G.ShowSection(d.home) end }
		depRows[sec] = row
	end
	return row
end







local function tabView(p, t)
	if p.custom then
		p.views = p.views or {}
		local v = p.views[t.name]
		if not v then
			v = K.buildView(p, t)
			p.views[t.name] = v
		end
		return v
	end
	local id = p.key .. "\1" .. t.name
	local v = B.views[id]
	if v and v.psTab == t then return v end
	if v then v:Hide() end
	v = K.buildView(p, t, { lead = depRow, legend = true })
	local refresh = v.Refresh
	v.Refresh = function()
		v.psReveal = B.reveal

		if rawget(t, "psEssentials") and G.EssentialsLinks then G.EssentialsLinks(v, t) end
		for _, sec in ipairs(t.sections) do
			local tg = sec.toggle
			if tg and tg.key then B.depKeys[tg.key] = true end
		end
		local h = refresh()
		local groups, total = {}, 0
		for _, sec in ipairs(t.sections) do
			if secShown(sec) then
				groups[#groups + 1] = { section = sec }
				total = total + #rowsOf(sec)
			end
		end
		v.psGroups, v.psRows = groups, total
		return h
	end
	B.views[id] = v
	return v
end




local function changedRows(p)
	local list, settings, tabOf = {}, {}, {}
	eachPageShown(p, function(sec, rows, _, t)
		local function add(c)
			list[#list + 1] = c
			tabOf[c] = t
			eachSetting(c, function(x) settings[#settings + 1] = x end)
		end
		if toggleChanged(sec) then add(sec.toggle) end
		for _, c in ipairs(rows) do if rowChanged(c) then add(c) end end
	end)
	return list, settings, tabOf
end



local function tabPrefix(v, c, t, many)
	local w = K.rowOf(v, c)
	local label = rawget(w, "Label")
	if not label then return end
	local base = rawget(w, "psBaseLabel") or w.psLabel or label:GetText() or ""
	w.psBaseLabel = base
	local text = base
	if many and t and t.name ~= "" then text = t.name .. SEP .. base end
	w.psLabel = text
	label:SetText(text)
end


local function openLink(card)
	local b = rawget(card, "Open")
	if not b then
		b = W.Link(card, L["Open"] .. " \226\128\186", function(self)
			local p = self.psPage
			if p then O.Select(p.key) end
		end)
		card.Open = b
	end
	return b
end




local function changedView()
	local v = B.views.changed
	if not v then
		v = newView()

		v.psFlat = true
		B.views.changed = v
	end
	v.Refresh = function()
		local groups, rows = {}, {}
		for _, e in ipairs(G.ChangedPages()) do
			local p = e.page
			local list, settings, tabOf = changedRows(p)
			if #list > 0 then
				local many = #K.shownTabs(p) > 1
				for _, c in ipairs(list) do
					rows[#rows + 1] = c
					tabPrefix(v, c, tabOf[c], many)
				end
				local title = e.group.label:lower() == p.name:lower() and p.name or e.group.label .. SEP .. p.name
				groups[#groups + 1] = { name = title, controls = list, settings = settings, count = #list, page = p,
					onReset = function()



						local seq = B.renders
						O.ResetPage(p)
						if shown and B.renders == seq then render({ keep = true }) end
					end,
					lead = function(card)
						local b = openLink(card)
						b.psPage, b.psTip = p, title
						return b
					end }
			end
		end
		v.psTab = { name = filterLabel("changed"), sections = {} }
		v.psShownSig = nil
		v.psGroups, v.psRows, v.psFiltered = groups, #rows, rows
		if #groups == 0 then
			for _, card in ipairs(v.cards) do card.psPage = nil end
			return emptyNote(v, L["Every setting at its default"], true)
		end
		hideEmpty(v)
		local h = K.layoutSections(v, groups, 16, { legend = true }) + 24
		for i, gr in ipairs(groups) do v.cards[i].psPage = gr.page end
		for i = #groups + 1, #v.cards do v.cards[i].psPage = nil end
		return h
	end
	return v
end
G.ChangedView = function() return changedView() end









local function onKey(self, key)
	local back = key == "ESCAPE" and st.filter == "changed" and shown and not (InCombatLockdown and InCombatLockdown())
	if self.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then self:SetPropagateKeyboardInput(not back) end
	if back then G.Back() end
end

function changedKeys(on)
	local w = win()
	if not w then return end
	if on and not rawget(w, "psChangedKeys") then
		w.psChangedKeys = true
		w:SetScript("OnKeyDown", onKey)
		local close = rawget(w, "Close")
		local click = close and close:GetScript("OnClick")
		if click then
			close:SetScript("OnClick", function(self, ...)
				if st.filter == "changed" and shown and G.On() then return G.Back() end
				return click(self, ...)
			end)
		end
	end
	if rawget(w, "psChangedKeys") and not (InCombatLockdown and InCombatLockdown()) then

		if on and w.SetPropagateKeyboardInput then w:SetPropagateKeyboardInput(true) end
		w:EnableKeyboard(on and true or false)
	end
end


local function hideChrome()
	local w = win()
	if not w then return end
	for _, b in ipairs(B.filters or {}) do b:Hide() end
	if rawget(w, "FolderTabs") then w.FolderTabs:Hide() end
	if B.Side then B.Side:Hide() end
	if B.PreviewBtn then B.PreviewBtn:Hide() end
	if B.Pin then B.Pin:Hide() end
	if B.host then
		B.host:Hide()
		B.host = nil
	end
	for _, v in pairs(B.views) do
		v:Hide()
		local host = rawget(v, "PreviewHost")
		if host then host:Hide() end
	end
	changedKeys(false)
	w.psKeepTabRow, w.psTabRoom = nil, nil
	W.ShellTabs(w, nil)
	B.room, B.sideMode = 0, nil
	W.ShellLayout(w)
end


function G.Searching()
	if shown then
		hideChrome()
		W.ShellPreview(win(), nil)
	end
end

local function leave()
	hideChrome()
	sidebarMode(false)
	W.ShellFlyoutHide(win())
	shown = false
end



local function markSeen(controls)
	local seen = K.seenTable()
	for _, c in ipairs(controls) do
		if c.new and c.page and K.newer(c.new, seen[c.page.key]) then seen[c.page.key] = c.new end
	end
end









local function newTools()
	local w = win()
	if B.Menu then return end
	B.Reload = W.IconButton(w.Header, "reload", 24, L["Reload UI"], function() if ReloadUI then ReloadUI() end end, W.HEAD_GLYPH)
	B.Menu = W.HeaderMenu(w.Header, function() return G.MenuItems() end)
	w.HeaderMenu, w.ReloadButton = B.Menu, B.Reload
	w.psHeadTools = w.psHeadTools or {}
	table.insert(w.psHeadTools, 1, B.Menu)
	table.insert(w.psHeadTools, 2, B.Reload)
end


local function headerMode(on)
	local w = win()
	if not w then return end
	if on then
		newTools()
	elseif not (rawget(w, "psSearchFirst") or rawget(w, "psNoFooter")) then
		return
	end
	W.ShellSetFooter(w, not on)
	w.psSearchFirst = on or nil
	B.Menu:SetShown(on)
	B.Reload:SetShown(on)
	local move = rawget(w, "MoveButton")
	if move then move:SetShown(not on) end
	if rawget(w, "HeaderTools") then w.HeaderTools.Place() end
	O.UndoAnchor(w)
	if not on then K.renderFooter(nil) end
end





local MENU_SCALE = { kind = "slider", key = "ui.menuScale", label = L["Settings scale"], icon = "sliders",
	min = 0.7, max = 1.4, step = 0.05, release = true, format = function(v) return floor(v * 100 + 0.5) .. "%" end }
function G.MenuItems()
	local M = ns.Movers
	local p = G.Current() or O.page


	local hidden = st.filter == "changed"
	return {
		{ text = L["Settings scale"], slider = MENU_SCALE },
		{ text = L["Move frames"], icon = "resize", disabled = not (M and M.Unlock) or nil, onClick = function() O.MoveFrame(nil) end },
		{ text = L["Reset this page\226\128\166"], icon = "reset", danger = true,
			disabled = (hidden or not (p and K.pageShowsSetting(p))) or nil, onClick = function() O.AskResetPage(p) end },
		{ text = L["Reset all settings\226\128\166"], icon = "reset", danger = true, onClick = function() O.AskResetAll() end },
	}
end




function changedTabs(view)
	local used = { sliders = true }
	local list = { { key = "all", label = L["All"], icon = "sliders" } }
	local keys = {}
	for i, card in ipairs(view.cards) do
		local p = card:IsShown() and card.psPage
		local gr = view.psGroups and view.psGroups[i]
		if p and gr then
			local icon = p.icon
			if not icon or used[icon] then
				icon = nil
				for _, cand in ipairs(G.TAB_ICONS) do
					if not used[cand] then icon = cand break end
				end
			end
			icon = icon or "gear"
			used[icon] = true
			local key = "j:" .. p.key
			keys[key] = true
			list[#list + 1] = { key = key, label = p.name .. " " .. gr.count, icon = icon }
		end
	end
	if not (B.jump and keys[B.jump]) then B.jump = list[2] and list[2].key or nil end
	return list, B.jump
end



function changedJump(view, key)
	if key == "all" then return G.Back() end
	for _, card in ipairs(view.cards) do
		if card:IsShown() and card.psPage and "j:" .. card.psPage.key == key then
			B.jump = key
			local w = win()
			if rawget(w, "FolderTabs") then w.FolderTabs:Set(w.FolderTabs.psList, key) end
			W.ScrollTo(w.Scroll, max(0, (card.psTop or 0) - W.LEGEND.H / 2 - 12))
			return card
		end
	end
end




function render(opts)
	opts = opts or {}
	B.renders = (B.renders or 0) + 1
	local w = win()
	if not w then return end
	local scroll = opts.keep and w.Scroll:GetVerticalScroll() or 0


	if not W.MenuShown(B.Menu) then W.HideMenu() end
	O.HideMore()
	if O.Dropdown then O.Dropdown.Hide() end
	K.hideViews()
	toggleHomes()
	for _, v in pairs(B.views) do v:Hide() end
	K.clearQuery()
	local tree = G.Tree()
	local p = opts.page or B.page
	local g = p and groupOfPage(p, tree)
	if not g then
		g = tree[1]
		p = g.pages[1]
		for _, gp in ipairs(g.pages) do if pageShown(gp) then p = gp break end end
	end
	st.group, st.page[g.key] = g.key, p.key
	local tabs = pageTabs(p)
	local tab = opts.tab or (opts.keep and B.tab) or st.tab[p.key]
	local pick
	for _, t in ipairs(tabs) do if t == tab or t.name == tab then pick = t end end
	tab = pick or tabs[1]
	st.tab[p.key] = tab.name
	B.page, B.tab, B.group = p, tab, g
	if not opts.keep then B.reveal = opts.reveal end
	shown = true
	B.depKeys = {}
	headerMode(true)
	sidebarMode(true)
	W.ShellLayout(w)


	local filtering = st.filter == "changed"
	if not filtering then B.from = nil end
	local previewTab = not filtering and G.HasPreview(p) and previewTabOf(p, tab) or nil


	local wide = w:GetWidth() >= WIDE
	local sideW = min(SIDE.MAX, max(SIDE.MIN, floor(w.psMainW * 0.34)))
	local hidden = previewHidden(wide)
	local beside = previewTab ~= nil and wide and not hidden
	local over = previewTab ~= nil and not wide and not hidden
	B.sideMode = (beside or over) and "preview" or nil
	B.room = beside and (sideW + SIDE.GAP + SIDE.EDGE - 4) or 0
	local fullW = w.BodyWidth
	if beside then
		w.BodyWidth = w.psMainW - SH.pad - sideW - SIDE.GAP - SIDE.EDGE
	end


	w.psKeepTabRow = true
	W.ShellTabs(w, nil)
	local rightW = drawRightEnd(g, wide)
	local list, active
	local view = filtering and changedView() or tabView(p, tab)
	if filtering then
		drawCrumb(nil, filterLabel("changed"), nil)
	else
		drawCrumb(g.label, flatPage(g) and tab.name or p.name, p.subtitle or SUBTITLES[p.key])
	end
	local h = view.Refresh()
	view:SetHeight(h)
	view:Show()
	if filtering then

		list, active = changedTabs(view)
	elseif flatPage(g) then

		list, active = nil, nil
	elseif #tabs > 1 or tabs[1].name ~= "" then
		list, active = {}, tab.name
		for i, t in ipairs(tabs) do
			list[i] = { key = t.name, label = t.name, icon = G.TabIcon(p, t), dot = G.TabDot(t) }
		end
	end
	local folder = { active = active, width = w.psMainW, rightWidth = rightW > 0 and (rightW + SH.pad - 8) or 0,
		onSelect = function(key)
			if filtering then return changedJump(view, key) end
			st.filter = "all"
			render({ page = p, tab = key })
		end }
	if rawget(w, "FolderTabs") then
		w.FolderTabs:Set(list, active, folder)
	else
		w.FolderTabs = W.FolderTabs(w.TabRow, list, folder)
	end
	w.FolderTabs:Show()
	W.ShellPreview(w, nil)

	local f = side()
	if B.host then
		B.host:Hide()
		B.host = nil
	end
	if B.sideMode then
		local ph = w.psPreviewH or 0
		f:ClearAllPoints()
		f:SetPoint("TOPRIGHT", w.Content, "TOPRIGHT", -SIDE.EDGE, -(ph + 12))
		f:SetPoint("BOTTOMRIGHT", w.Content, "BOTTOMRIGHT", -SIDE.EDGE, 12)
		f:SetWidth(sideW)
		f.Close:SetShown(over and true or false)
		f:Show()
		local room = f:GetHeight()
		if not room or room <= 0 then room = w:GetHeight() - SH.header - SH.tabs - (rawget(w, "psNoFooter") and 0 or SH.footer) - ph - 24 end
		UI.Preview.Place(w, view, previewTab, sideW - 24, max(80, room - 24) / UI.Preview.MAX)
		local host = rawget(view, "PreviewHost")
		local hh = w.psPreviewH or 0
		W.ShellPreview(w, nil)
		if host and host.Frame and hh > 0 and not view.empty then
			host:SetParent(f)
			host:ClearAllPoints()
			host:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
			host:SetSize(sideW - 24, hh)
			host:Show()
			B.host = host
		else


			f:Hide()
			B.sideMode, B.room = nil, 0
			if beside then
				w.BodyWidth = fullW
				h = view.Refresh()
				view:SetHeight(h)
			end
		end
	else
		f:Hide()
	end
	scrollRoom()
	W.ShellBody(w, h)
	W.ScrollTo(w.Scroll, scroll)

	if not filtering and not p.custom then
		local all = {}
		for _, sec in ipairs(tab.sections) do for _, c in ipairs(sec.controls) do all[#all + 1] = c end end
		markSeen(all)
	end

	B.navKey = not filtering and (flatPage(g) and tabKey(p, tab) or p.key) or nil
	W.ShellNav(w, G.NavItems(), B.navKey, navSelect)
	changedKeys(filtering)
	hookPins(view)
	O.UndoAnchor(w)


	K.setCurrent(p, tab)
	O.page, O.view = p, view
	if not opts.keep then Anim.To(view, "alpha", 0, 1, Anim.FAST, "out") end
	if B.Switch then B.Switch.Sw:Refresh() end
end
G.Render = render


function G.Current()
	return B.page, B.tab
end



function G.Filter(f)
	if f ~= "changed" then return G.Back() end
	if st.filter ~= "changed" then
		B.from, B.jump = { page = B.page, tab = B.tab }, nil
	end
	st.filter = "changed"
	if shown then render({}) end
end


function G.Back()
	local from = B.from
	B.from = nil
	st.filter = "all"
	if not shown then return end
	render({ page = from and from.page or B.page, tab = from and from.tab or B.tab })
end



function G.Select(key, tabName)
	if not G.On() then
		if shown then leave() end
		headerMode(false)
		return false
	end
	if type(key) == "string" and key:sub(1, 2) == "b:" then
		st.filter = "all"
		local tree = G.Tree()
		local g = groupBy(key:sub(3), tree)
		local p
		if g then
			for _, gp in ipairs(g.pages) do if gp.key == st.page[g.key] then p = gp end end
			if not p then
				for _, gp in ipairs(g.pages) do if not p and pageShown(gp) then p = gp end end
			end
		end
		render({ page = p, tab = tabName })
		return true
	end
	local p, aliasTab = nil, nil
	if key then p, aliasTab = K.pageByKey(key) end
	if p then st.filter = "all" end
	render({ page = p, tab = tabName or aliasTab })
	return true
end



function G.Relayout()
	if not (G.On() and shown) then return false end
	render({ keep = true })
	return true
end



function G.StepTab(delta)
	if not G.On() then return false end
	local list, at = {}, nil
	local from = st.filter == "changed" and B.from or { page = B.page, tab = B.tab }
	for _, g in ipairs(G.Tree()) do
		for _, p in ipairs(g.pages) do
			if pageShown(p) then
				for _, t in ipairs(pageTabs(p)) do
					list[#list + 1] = { p, t }

					if p == from.page and from.tab and t.name == from.tab.name then at = #list end
				end
			end
		end
	end
	local to = list[(at or 0) + delta]
	if to then
		st.filter = "all"
		render({ page = to[1], tab = to[2] })
	end
	return true
end



function G.ShowSection(at)
	st.filter = "all"
	render({ page = at.page, tab = at.tab })
	local view = O.view
	for _, card in ipairs(view and view.cards or {}) do
		if card:IsShown() and card.psSection == at.section then
			W.ScrollTo(win().Scroll, max(0, (card.psTop or 0) - 16))
			O.Flash(card.psLegend and card or card.Header)
			return card
		end
	end
end



function G.Jump(c)
	local at, root = homeOf(c)
	if not at then return nil end
	st.filter = "all"

	local line = root
	while rawget(line, "psChildOf") do line = line.psChildOf end
	render({ page = at.page, tab = at.tab, reveal = { [line] = true } })
	local view = O.view
	if not (view and view.cache) then return nil end
	local w, top = view.cache[root], nil
	local pill = rawget(view, "psPills") and view.psPills[c]

	local kidOf = rawget(root, "psChildOf")
	if kidOf and not (w and w:IsShown()) and view.cache[kidOf] then w = view.cache[kidOf] end
	if w then
		top = w.psTop
	elseif pill then

		w = pill:GetParent():GetParent()
		top = w.psTop
	elseif view.extras[c] then
		w = view.extras[c]:GetParent()
		top = w:GetParent().psTop
	else
		for _, card in ipairs(view.cards or {}) do
			if card:IsShown() and card.psSection == at.section then w, top = card.psLegend and card or card.Header, card.psTop end
		end
	end
	if not (w and w:IsShown()) then return nil end
	W.ScrollTo(win().Scroll, max(0, (top or 0) - 40))
	O.Flash(w)
	return w
end



ns.On("SETTING_CHANGED", function()
	if shown and G.On() and st.filter == "changed" and K.query() == "" and not ns.SettingLive() and win() and win():IsShown() then
		render({ keep = true })
	end
end)







G.RELOAD_PAGES = { guidewindow = true, theme = true, buttons = true, alerts = true, trackers = true }
local reloadAsk = false
ns.On("SETTING_CHANGED", function(path)
	if not (shown and G.On() and type(path) == "string") then return end
	local c = O.HomeControl(path)
	if c and c.page and G.RELOAD_PAGES[c.page.key] then reloadAsk = true end
end)

local function offerReload()
	if not reloadAsk then return end
	local M = ns.Movers
	local w = win()
	if (w and w:IsShown()) or (M and M.IsUnlocked and M.IsUnlocked()) then return end
	reloadAsk = false
	W.Modal({ title = L["Reload to finish?"], icon = "reload", action = L["Reload UI"], cancel = L["Not now"],
		text = L["Some guide window and look changes only show in full after a reload. Recommended."],
		onAccept = function() if ReloadUI then ReloadUI() end end })
end
G._offerReload = offerReload



ns.On("SETTING_CHANGED", function(path)
	if not (G.On() and type(path) == "string" and win() and win():IsShown()) then return end
	if K.query() == "" then
		if shown and B.depKeys[path] then G.Relayout() end
		return
	end
	local sv = K.searchView()
	for t, p in pairs(sv and rawget(sv, "psPills") or {}) do
		if t.key == path and p:IsVisible() then return O.SetQuery(K.query()) end
	end
end)





local SWITCH_ROOM, fitSwitch = 1000, nil




local function placeSwitch()
	local w, b = win(), B.Switch
	if not (w and b) then return end
	b.psHeadAfterScale = not G.On() or nil
	local list = rawget(w, "psHeadTools")
	if not list then return end
	for i = #list, 1, -1 do if list[i] == b then table.remove(list, i) end end
	local at = #list + 1
	if G.On() then
		for i, t in ipairs(list) do if t == rawget(w, "Search") then at = i break end end
	end
	table.insert(list, at, b)
end
function G.Switch() return B.Switch end


function G.NewPageText(root)
	local out = {}
	local function walk(f)
		if f.IsShown and not f:IsShown() then return end
		for _, r in ipairs({ f:GetRegions() }) do
			if r.GetText and r:IsShown() then
				local t = r:GetText()
				if type(t) == "string" and t ~= "" then out[#out + 1] = t end
			end
		end
		for _, c in ipairs({ f:GetChildren() }) do walk(c) end
	end
	walk(root)
	return out
end

function G.SetOn(on)
	local w = win()
	local was = G.On()
	ns.DB().optionsLayout = on and "grouped" or nil
	if B.Switch then B.Switch.Sw:Refresh() end
	placeSwitch()
	if not (w and w:IsShown()) or was == (on and true or false) then return end
	if on then
		local current, currentTab = K.current()
		O.Select(current and current.key, currentTab and currentTab.name)
	else


		local key, tabName = B.page and B.page.key, B.tab and B.tab.name
		st.filter, B.from = "all", nil
		leave()

		headerMode(false)
		O.Select(key, tabName)
	end
	fitSwitch()
end



function fitSwitch()
	local w, b = win(), B.Switch
	if not (w and b) then return end
	local room = (tonumber(rawget(w, "psMainW")) or 0) >= SWITCH_ROOM
	b.Label:SetShown(room)
	b:SetWidth(floor(b.Sw:GetWidth() + (room and (4 + b.Label:GetStringWidth()) or 0) + 0.5))
	if rawget(w, "HeaderTools") then w.HeaderTools.Place() end
end

local function ensureSwitch()
	G.MigrateSaved()
	local w = win()
	if not w or B.Switch then return end
	local b = CreateFrame("Button", nil, w.Header)
	b:SetHeight(24)
	b.Sw = W.Switch(b, G.On, function(v) G.SetOn(v) end)
	b.Sw:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.Label = W.Text(b, "label", "textDim")
	b.Label:SetText(L["New settings page"])
	b.Label:SetPoint("LEFT", b.Sw, "RIGHT", 4, 0)
	b:SetWidth(floor(b.Sw:GetWidth() + 4 + b.Label:GetStringWidth() + 0.5))
	local lines = { L["A preview of the settings in groups, with tabs, a filter and a preview beside the rows. The same settings; switch it off for the current page."] }
	b.Sw.psTip, b.Sw.psTipLines = L["New settings page"], lines
	b:SetScript("OnClick", function() G.SetOn(not G.On()) end)
	b:SetScript("OnEnter", function(self)
		W.Color(self.Label, "text")
		W.Tooltip(self, "ANCHOR_BOTTOM", L["New settings page"], lines)
	end)
	b:SetScript("OnLeave", function(self)
		W.Color(self.Label, "textDim")
		W.HideTooltip(self)
	end)
	B.Switch = b
	w.psHeadTools = w.psHeadTools or {}
	w.psHeadTools[#w.psHeadTools + 1] = b
	placeSwitch()
	fitSwitch()
	w:HookScript("OnSizeChanged", fitSwitch)

	local grip = rawget(w, "Grip")
	if grip then grip:HookScript("OnMouseUp", function() if shown then G.Relayout() end end) end

	w:HookScript("OnHide", function()
		if ns.After then ns.After(0, offerReload) else offerReload() end
	end)
end

local show = UI.ShowOptions
function UI.ShowOptions(...)

	G.MigrateSaved()
	local r = show(...)
	ensureSwitch()
	if B.Switch then B.Switch.Sw:Refresh() placeSwitch() fitSwitch() end
	return r
end
