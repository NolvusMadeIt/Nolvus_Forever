-- Nolvus Guides: pages for the 3.0 screens in the main window (Shell\Options.lua).
-- NG.AddScreen(spec) adds a page whose body fills the window and keeps its own scroll.
-- UI.RegisterSection is the 2.x guide picker's section call, so the 2.x screens (Collections)
-- run unchanged: each section becomes a page, its nav() items become buttons along the top,
-- and its search() gets a search box there. Nothing is built until the page is opened.
local _, NG = ...
local ns = NG.Legacy
local UI, W = ns.UI, ns.Widgets
local O = UI.Options

local max = math.max
local TOP_H = 40

local function viewHeight()
	local win = O and O.frame
	return max(380, ((win and win.psViewH) or 540) - 6)
end
local function viewWidth()
	local win = O and O.frame
	return max(500, (win and win.BodyWidth) or 700)
end
NG.ScreenSize = function() return viewWidth(), viewHeight() end

-- spec: { key, page, icon, order, subtitle, build(view) -> root, layout(root, w, h), show(root) }
function NG.AddScreen(spec)
	if not (O and O.Add) then return end
	O.Add({
		page = spec.page, key = spec.key, icon = spec.icon, order = spec.order, subtitle = spec.subtitle, wide = true,
		custom = function(view)
			view.Refresh = function()
				local w, h = viewWidth(), viewHeight()
				if not view.psRoot then
					local ok, root = pcall(spec.build, view)
					if not ok then
						if geterrorhandler then geterrorhandler()(root) end
						root = CreateFrame("Frame", nil, view)
					end
					view.psRoot = root
					root:SetPoint("TOPLEFT", view, "TOPLEFT", 0, 0)
				end
				view.psRoot:SetSize(w, h)
				if spec.layout then pcall(spec.layout, view.psRoot, w, h) end
				if spec.show then
					local ok, err = pcall(spec.show, view.psRoot)
					if not ok and geterrorhandler then geterrorhandler()(err) end
				end
				return h
			end
		end,
	})
end

---------------------------------------------------------------------------
-- The 2.x picker section contract
---------------------------------------------------------------------------
local P = UI.Picker or {}
UI.Picker = P
P.navExtras = P.navExtras or {}
local sections, current = {}, nil

local function keyOf(s) return "screen" .. (s.key:lower():gsub("[^%w]", "")) end

local function paintTop(s, root)
	local top = root.psTop
	local items, active = {}, nil
	if s.nav then
		local ok, a, b = pcall(s.nav)
		if ok and type(a) == "table" then items, active = a, b end
	end
	local x, i = 0, 0
	for _, it in ipairs(items) do
		if it.key ~= "back" and it.key ~= "guides" then
			i = i + 1
			local b = top.psButtons[i]
			if not b then
				b = W.Button(top, "", function(self) if s.onNav then pcall(s.onNav, self.psKey) end paintTop(s, root) end, { compact = true })
				top.psButtons[i] = b
			end
			b.psKey = it.key
			b.psPrimary = it.key == active or nil
			local label = it.label or it.key
			if it.count ~= nil then label = label .. "  " .. tostring(it.count) end
			W.SetButtonText(b, label)
			if W.RepaintButton then W.RepaintButton(b) end
			b:ClearAllPoints()
			b:SetPoint("LEFT", top, "LEFT", x, 0)
			b:Show()
			x = x + b:GetWidth() + 6
		end
	end
	for j = i + 1, #top.psButtons do top.psButtons[j]:Hide() end
	if root.psSearch then
		root.psSearch:ClearAllPoints()
		root.psSearch:SetPoint("LEFT", top, "LEFT", x + 6, 0)
		root.psSearch:SetPoint("RIGHT", top, "RIGHT", 0, 0)
	end
end

local function build(s)
	return function(view)
		local root = CreateFrame("Frame", nil, view)
		local w, h = viewWidth(), viewHeight()
		root:SetSize(w, h)
		local top = CreateFrame("Frame", nil, root)
		top:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
		top:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
		top:SetHeight(TOP_H - 8)
		top.psButtons = {}
		root.psTop = top
		if s.search then
			local ph = s.searchPlaceholder
			if type(ph) == "table" then ph = ph[1] end
			root.psSearch = W.SearchBox(top, ph or "Search", function(text) pcall(s.search, text) end)
		end
		local body = CreateFrame("Frame", nil, root)
		body:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -TOP_H)
		body:SetSize(w, h - TOP_H)
		root.psBody = body
		local ok, frame = pcall(s.build, body, O.frame)
		if not ok and geterrorhandler then geterrorhandler()(frame) end
		s.psFrame = ok and frame or nil
		return root
	end
end

function UI.RegisterSection(s)
	if type(s) ~= "table" or not s.key then return end
	sections[s.key] = s
	NG.AddScreen({
		key = keyOf(s), page = s.label or s.key, icon = s.icon, order = 60 + (s.order or 0),
		build = build(s),
		layout = function(root, w, h)
			root.psBody:SetSize(w, h - TOP_H)
		end,
		show = function(root)
			current = s
			paintTop(s, root)
			if s.render then s.render() end
		end,
	})
end

function P.Section() return current end
function P.Render()
	local s = current
	if s and s.render and O.view and O.view:IsShown() then
		pcall(s.render)
		local root = rawget(O.view, "psRoot")
		if root then paintTop(s, root) end
	end
end
-- ShowSection(nil) was "back to all guides": the Guides page here.
function P.ShowSection(key)
	local s = key and sections[key]
	if UI.ShowOptions then UI.ShowOptions(s and keyOf(s) or "guides") end
end
function P.Query() return "" end
function P.SetCategory() end
function UI.ShowPicker() if UI.ShowOptions then UI.ShowOptions() end end
UI.ShowCopy = UI.ShowCopy or function() end
