-- From Nolvus 2.x (the main window and options panel). Runs on the 2.x adapter in Legacy\Shim.lua.
local ADDON, NG = ...
local ns = NG.Legacy
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local floor, max, min, ipairs, pairs, type = math.floor, math.max, math.min, ipairs, pairs, type

local SH = W.SHELL
local GAP = 24

local O = {}
UI.Options = O

local win
local pages, pageList = {}, {}
local current, currentTab
local query = ""
local seq = 0

local function percent(v) return floor(v * 100 + 0.5) .. "%" end
function O.Signed(v)
	local p = v < 0 and math.ceil(v * 100 - 0.5) or floor(v * 100 + 0.5)
	return (p > 0 and "+" or "") .. p .. "%"
end

function O.SchemeLabel()
	local key = Theme.SchemeKey()
	for _, c in ipairs(Theme.SchemeChoices()) do
		if c.value == key then return c.text end
	end
	return key
end

function O.Hardcore()
	local rules = C_GameRules
	return rules and rules.IsHardcoreActive and rules.IsHardcoreActive() and true or false
end

local function keyOf(name) return (name:lower():gsub("[^%w]+", "")) end

local function boxedLook()
	local kit = Theme.Kit()
	return kit and kit.look == "citadel"
end

---------------------------------------------------------------------------
-- The page model: page -> tabs -> sections -> controls
---------------------------------------------------------------------------

local TAIL = { [L["Recorder"]] = 1, [L["What's New"]] = 2, [L["About"]] = 3 }

local function pageOf(name, icon, order, builtin, key)
	local p = pages[name]
	if not p then
		seq = seq + 1
		p = { name = name, key = keyOf(key or name), icon = icon or "gear", order = order or 100, builtin = builtin, seq = seq, tabs = {} }
		pages[name] = p
		pageList[#pageList + 1] = p
		table.sort(pageList, function(a, b)
			local ta, tb = TAIL[a.name] or 0, TAIL[b.name] or 0
			if ta ~= tb then return ta < tb end
			if a.order ~= b.order then return a.order < b.order end
			if (a.builtin and true or false) ~= (b.builtin and true or false) then return a.builtin and true or false end
			return a.seq < b.seq
		end)
	else
		if icon and not p.builtin then p.icon = icon end
	end
	return p
end

local function tabOf(p, name)
	name = name or ""
	for _, t in ipairs(p.tabs) do if t.name == name then return t end end
	local t = { name = name, sections = {} }
	p.tabs[#p.tabs + 1] = t
	return t
end

local function sectionOf(t, name)
	name = name or ""
	for _, s in ipairs(t.sections) do if s.name == name then return s end end
	local s = { name = name, controls = {} }
	t.sections[#t.sections + 1] = s
	return s
end

local function add(spec, builtin)
	local p = pageOf(spec.page, spec.icon, spec.order, builtin, spec.key)
	if spec.subtitle then p.subtitle = spec.subtitle end
	if spec.custom then p.custom = spec.custom end
	if spec.dot then p.dot = spec.dot end
	if spec.empty then p.empty = spec.empty end
	if spec.wide then p.wide = true end
	local tab = tabOf(p, spec.tab)
	if spec.preview then tab.preview = spec.preview; p.preview = spec.preview end
	local s = sectionOf(tab, spec.section)
	for _, c in ipairs(spec.controls or {}) do
		c.page, c.tab, c.section = p, spec.tab, spec.section
		s.controls[#s.controls + 1] = c
	end
	if win and win:IsShown() then
		if current == p then
			if p.views then for _, v in pairs(p.views) do v:Hide() end end
			p.views = nil
			O.Select(p.key, currentTab and currentTab.name)
		elseif O.RefreshNav then
			O.RefreshNav()
		end
	end
end

local GUIDE, LOOK, MAP, QUESTING, DISCOVERY, QOL, REC, ABOUT =
	L["Guide"], L["Appearance"], L["Map"], L["Questing"], L["Discovery"], L["Quality of Life"], L["Recorder"], L["About"]

local function resetPositions()
	ns.Set("ui.pos", nil)
	ns.Set("party.panelPos", nil)
	if ns.Nav and ns.Nav.ResetArrowPosition then ns.Nav.ResetArrowPosition() end
	if win then
		win:ClearAllPoints()
		win:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end
	if UI.Picker and UI.Picker.frame then
		UI.Picker.frame:ClearAllPoints()
		UI.Picker.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end	if UI.TrackerPanels and UI.TrackerPanels.Mark then UI.TrackerPanels.Mark() end
end
O.ResetPositions = resetPositions

local function borderOff() return not ns.Get("ui.border") end
local function houseOnly() return true end
local function never() return false end
local function px(v) return string.format(L["%d px"], floor(v + 0.5)) end
local function H(c)
	local N = ns.Nav
	return N and N.HandoffOption and N.HandoffOption(c) or c
end

-- The 2.x settings declarations are replaced by the 3.0 settings in Settings\MainPages.lua (O.Add).
O.Add = add
O.ResetTrackerPosition = function() end

-- the game icons of the settings list and the page header, by page key (Interface\Icons)
local GAME_ICON = {
	guide = "INV_Misc_Book_11", tracker = "Ability_Tracking", appearance = "INV_Misc_Gem_Variety_02", map = "INV_Misc_Map_01",
	questing = "INV_Misc_Note_01", gear = "INV_Helmet_03", discovery = "INV_Misc_Spyglass_03",
	qualityoflife = "INV_Misc_PocketWatch_01", gamepad = "INV_Gizmo_02", integrations = "Trade_Engineering",
	guidepacks = "INV_Misc_Book_07", thanks = "INV_Misc_Gift_01", recorder = "INV_Misc_Note_02",
	whatsnew = "INV_Letter_15", about = "INV_Misc_QuestionMark", search = "INV_Misc_Spyglass_02",
}
local function gameIconOf(key)
	return "Interface\\Icons\\" .. (GAME_ICON[key] or (NG.MainGameIcons and NG.MainGameIcons[key]) or "INV_Misc_Gear_01")
end
O.GameIcon = gameIconOf

local ALIASES = {
	guidewindow = { "tracker" }, general = { "tracker" }, window = { "tracker" }, tracker = { "tracker" },
	navigation = { "guide", L["Arrow & routes"] }, nav = { "guide", L["Arrow & routes"] }, arrow = { "guide", L["Arrow & routes"] },
	automation = { "guide", L["Automation"] }, behavior = { "guide", L["Automation"] }, behaviour = { "guide", L["Automation"] },
	quests = { "questing", L["Quests"] }, gear = { "questing", L["Rewards & gear"] },
	lookup = { "discovery", L["Lookup"] }, dungeons = { "discovery", L["Dungeons"] }, rares = { "discovery", L["Rares"] },
	characters = { "discovery", L["Characters"] }, alts = { "discovery", L["Characters"] },
	look = { "appearance" }, qol = { "qualityoflife" },
}

local PREVIEW_H, MINI_W, MINI_PAD = 168, 270, 10

function O.LookPreview(view)
	local f = CreateFrame("Frame", nil, view)
	f:SetHeight(PREVIEW_H)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	f.Ground = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	f.Ground:SetTexture(Theme.Media("white"))
	f.Ground:SetAllPoints(f)
	f.Ground:SetVertexColor(0, 0, 0, 0.35)
	f.Lift = W.Tex(f, "BACKGROUND", "glow", nil, -7)
	W.Painter(f.Lift, function(t)
		local r, g, b = Theme.Color("sky")
		t:SetVertexColor(r, g, b, 0.45)
	end)
	W.Painter(f, function(self) Theme.Border(self, 0.65, 0.49, 0.27, 0.6) end)

	local label = W.Text(f, "caption", "textMuted")
	label:SetText(L["Preview"])
	label:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
	local live = W.Text(f, "small", "textMuted")
	live:SetText(L["Live"])
	live:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -12)
	local dot = W.Tex(f, "ARTWORK", "circle", "success")
	dot:SetSize(6, 6)
	dot:SetPoint("RIGHT", live, "LEFT", -6, 0)

	local gw = CreateFrame("Frame", nil, f)
	gw:SetWidth(MINI_W)
	gw.psGuide = true
	gw.psHeadInside = true
	gw.psSavanna = true  -- the live preview follows the tracker theme (Nolvo or Savanna)
	Theme.Skin(gw, "window")
	local band = Theme.Band(gw, "BACKGROUND", -5)
	if Theme.BandEmblem then Theme.BandEmblem(band, false) end
	band:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, 0)
	band:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, 0)
	band:SetHeight(48)
	band:SetTexCoord(Theme.BandCoords(MINI_W, 48))
	local tabGlyph = W.Tex(gw, "ARTWORK", "icon-level", "accent")
	tabGlyph:SetSize(10, 10)
	tabGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD, -12)
	local tab = W.Text(gw, "small", "text")
	tab:SetText(L["Tirisfal Glades"])
	tab:SetPoint("LEFT", tabGlyph, "RIGHT", 6, 0)
	local range = W.Text(gw, "small", "textMuted")
	range:SetText("(1\226\128\14713)")
	range:SetPoint("LEFT", tab, "RIGHT", 4, 0)
	local tabRule = W.Divider(gw)
	tabRule:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, -24)
	tabRule:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, -24)
	local tabBar = W.Tex(gw, "ARTWORK", nil, "accent")
	tabBar:SetHeight(2)
	tabBar:SetPoint("BOTTOMLEFT", gw, "TOPLEFT", MINI_PAD - 2, -24)
	W.Painter(tabBar, function(t) t:SetWidth(math.ceil(W.TextWidth(tab) + 10 + 6 + 4)) end)
	local title = W.Text(gw, "heading", "text")
	title:SetText(L["Garren's Haunt"])
	title:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -32)
	local zone = W.Text(gw, "small", "textMuted")
	zone:SetText(L["Tirisfal Glades"])
	zone:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
	local function goal(y, glyph, glyphColor, textColor)
		local g = W.Tex(gw, "ARTWORK", glyph, glyphColor)
		g:SetSize(11, 11)
		g:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -y)
		local t = W.Text(gw, "note", textColor)
		t:SetPoint("LEFT", g, "LEFT", 18, 0)
		t:SetWidth(MINI_W - 2 * MINI_PAD - 20)
		return g, t
	end
	local doneGlyph, done = goal(76, "check", "success", "textMuted")
	done:SetText(L["Collect Doom Weed"] .. " 10/10")
	local curGlyph, cur = goal(96, "icon-kill", "text", "text")
	W.Painter(cur, function(fs)
		fs:SetText(string.format(L["Kill %s"], "|c" .. Theme.Hex("npc") .. L["Rot Hide Mongrel"] .. "|r") .. "  2/5")
	end)
	local curBar = W.Tex(gw, "ARTWORK", nil, "accent")
	curBar:SetSize(2, 16)
	curBar:SetPoint("LEFT", gw, "LEFT", 0, 0)
	curBar:SetPoint("TOP", curGlyph, "CENTER", 0, 8)
	local progress = W.ProgressLine(gw, 3)
	progress:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -112)
	progress:SetPoint("TOPRIGHT", gw, "TOPRIGHT", -MINI_PAD, -112)
	W.SetProgress(progress, 0.38, MINI_W - 2 * MINI_PAD)
	gw:SetHeight(112 + 3 + 9)

	-- Savanna header over the same fake step data; Nolvo keeps the tab strip and band
	local svHead = CreateFrame("Frame", nil, gw)
	svHead:SetPoint("TOPLEFT", gw, "TOPLEFT", 0, 0)
	svHead:SetPoint("TOPRIGHT", gw, "TOPRIGHT", 0, 0)
	svHead:SetHeight(34)
	svHead:Hide()
	gw.psSavannaHeadTo = svHead
	local svTitle = W.Text(svHead, "svHead", "accent")
	svTitle:SetJustifyH("CENTER")
	svTitle:SetWordWrap(false)
	local svStep = W.Text(svHead, "svTiny", "textDim")
	svStep:SetWordWrap(false)
	local svLevel = W.Text(svHead, "svTiny", "textDim")
	svLevel:SetJustifyH("RIGHT")
	svLevel:SetWordWrap(false)

	local function paintTheme()
		local savanna = Theme.Savanna and Theme.Savanna() or false
		local SV = Theme.SAVANNA
		if savanna and Theme.SavannaDress then
			Theme.SavannaDress(gw, "guide", { headTo = svHead })
			if Theme.KitHide then Theme.KitHide(gw, "citadelBar") end
		elseif Theme.SavannaDress then
			Theme.SavannaDress(gw, false)
			Theme.Repaint(gw)
		end
		band:SetShown(not savanna)
		tabGlyph:SetShown(not savanna)
		tab:SetShown(not savanna)
		range:SetShown(not savanna)
		tabRule:SetShown(not savanna)
		tabBar:SetShown(not savanna)
		svHead:SetShown(savanna)
		if savanna and SV then
			local clear = SV.rightClear or 26
			local pad = SV.pad or 8
			svTitle:ClearAllPoints()
			svTitle:SetPoint("TOPLEFT", svHead, "TOPLEFT", pad, -(SV.titleTop or 5))
			svTitle:SetPoint("TOPRIGHT", svHead, "TOPRIGHT", -clear, -(SV.titleTop or 5))
			local lv = (range:GetText() or ""):gsub("[()]", "")
			svTitle:SetText((lv ~= "" and (lv .. "  ") or "") .. (tab:GetText() or ""))
			svStep:ClearAllPoints()
			svStep:SetPoint("BOTTOMLEFT", svHead, "BOTTOMLEFT", pad, SV.stepBottom or 7)
			svStep:SetText(string.format(L["Step %d of %d"], 2, 5))
			svLevel:ClearAllPoints()
			svLevel:SetPoint("BOTTOMRIGHT", svHead, "BOTTOMRIGHT", -clear, SV.stepBottom or 7)
			svLevel:SetText(string.format(L["Level %d"], UnitLevel and UnitLevel("player") or 1))
			progress:ClearAllPoints()
			progress:SetPoint("BOTTOMLEFT", svHead, "BOTTOMLEFT", pad, SV.trackBottom or 3)
			progress:SetPoint("BOTTOMRIGHT", svHead, "BOTTOMRIGHT", -clear, SV.trackBottom or 3)
			progress:SetHeight(SV.trackH or 2)
			W.SetProgress(progress, 0.38, MINI_W - pad - clear)
			title:ClearAllPoints()
			title:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -40)
			doneGlyph:ClearAllPoints()
			doneGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -62)
			curGlyph:ClearAllPoints()
			curGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -82)
			gw:SetHeight(106)
		else
			title:ClearAllPoints()
			title:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -32)
			progress:ClearAllPoints()
			progress:SetPoint("TOPLEFT", gw, "TOPLEFT", MINI_PAD, -112)
			progress:SetPoint("TOPRIGHT", gw, "TOPRIGHT", -MINI_PAD, -112)
			progress:SetHeight(3)
			W.SetProgress(progress, 0.38, MINI_W - 2 * MINI_PAD)
			doneGlyph:ClearAllPoints()
			doneGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -76)
			curGlyph:ClearAllPoints()
			curGlyph:SetPoint("LEFT", gw, "TOPLEFT", MINI_PAD + 2, -96)
			gw:SetHeight(112 + 3 + 9)
		end
	end
	Theme.OnChanged(paintTheme)
	paintTheme()

	local arrow = W.Tex(f, "ARTWORK", "dart", "arrow")
	arrow:SetSize(56, 56)
	if arrow.SetRotation then arrow:SetRotation(-0.35) end
	local dist = W.Text(f, "display", "text")
	dist:SetText(L["381 yd"])
	dist:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
	local to = W.Text(f, "small", "textDim")
	to:SetPoint("TOP", dist, "BOTTOM", 0, -2)
	W.Painter(to, function(fs)
		fs:SetText(string.format(L["Go to %s"], "|c" .. Theme.Hex("place") .. L["Brill"] .. "|r"))
	end)

	-- wide: the window and the arrow side by side; narrow (the Info Panel): the window scaled to
	-- fit, the arrow under it
	function f:Layout(width, narrow)
		paintTheme()
		self:SetWidth(width)
		f.Lift:ClearAllPoints()
		if narrow or width < MINI_W + 150 then
			local k = min(1, (width - 20) / MINI_W)
			gw:SetScale(k)
			gw:ClearAllPoints()
			gw:SetPoint("TOP", self, "TOP", 0, -56 / k)
			local below = 56 + floor(gw:GetHeight() * k + 0.5) + 12
			arrow:SetSize(44, 44)
			arrow:ClearAllPoints()
			arrow:SetPoint("TOP", self, "TOP", 0, -below)
			local h = below + 44 + 44
			f.Lift:SetSize(width, h)
			f.Lift:SetPoint("CENTER", self, "CENTER", 0, 0)
			self:SetHeight(h)
			return h
		end
		gw:SetScale(1)
		local x = max(110, floor(width * 0.255))
		gw:ClearAllPoints()
		gw:SetPoint("TOPLEFT", self, "TOPLEFT", x, -38)
		local right = x + MINI_W
		arrow:SetSize(56, 56)
		arrow:ClearAllPoints()
		arrow:SetPoint("TOP", self, "TOPLEFT", right + floor((width - right) / 2), -28)
		f.Lift:SetSize(width * 0.7, PREVIEW_H * 1.6)
		f.Lift:SetPoint("CENTER", self, "TOPLEFT", width * 0.4, -PREVIEW_H * 0.4)
		self:SetHeight(PREVIEW_H)
		return PREVIEW_H
	end
	return f
end

---------------------------------------------------------------------------
-- Controls and the grid
---------------------------------------------------------------------------

local function available(c)
	if c.needs and not c.needs() then return false end
	if c.kind == "widget" then return true end
	if c.kind == "button" then return true end
	if c.kind == "binding" then return ns.Gamepad ~= nil and ns.Gamepad.BindingRow ~= nil end
	if (c.kind == "toggle" or c.kind == "slider") and not c.key and c.get and c.set then return true end
	return ns.GetDefault and ns.GetDefault(c.key) ~= nil
end

local function labelOf(c)
	if type(c.label) == "function" then return c.label() or "" end
	return c.label
end

local function choicesOf(c)
	local out = {}
	local list = c.choices
	if type(list) == "function" then list = list() end
	for i, ch in ipairs(list or {}) do out[i] = { value = ch.value, text = ch.text or ch.label or tostring(ch.value) } end
	return out
end

local function makeControl(parent, c)
	local w
	if c.kind == "toggle" then
		w = W.Toggle(parent, labelOf(c), c.key, c.help, nil, (c.gear or c.get or c.set) and { gear = c.gear, get = c.get, set = c.set } or nil)
	elseif c.kind == "slider" then
		local opts
		if c.release or c.get or c.set then opts = { release = c.release, get = c.get, set = c.set } end
		w = W.Slider(parent, c.label, c.key, c.min or 0, c.max or 1, c.step or 0.1, c.format, c.help, nil, opts)
	elseif c.kind == "dropdown" then
		local choices = type(c.choices) == "function" and function() return choicesOf(c) end or choicesOf(c)
		w = W.Dropdown(parent, c.label, c.key, choices, c.help, nil, (c.get or c.set) and { get = c.get, set = c.set } or nil)
	elseif c.kind == "color" then
		w = W.Swatch(parent, c.label, c.key, c.help, { shown = c.shown, source = c.source, linked = c.linked })
	elseif c.kind == "button" then
		w = W.ActionRow(parent, labelOf(c), c.help, c.button or L["Run"], function()
			if not c.confirm then return c.onClick() end
			local text = c.confirmText
			if type(text) == "function" then text = text() end
			W.Modal({ title = c.confirmTitle or labelOf(c), text = text or c.help, icon = c.icon or "reset",
				action = c.confirmAction or c.button or labelOf(c), danger = true, onAccept = c.onClick })
		end, { icon = c.icon, danger = c.danger })
	elseif c.kind == "binding" then
		w = ns.Gamepad.BindingRow(parent, c)
		w.psControl = c
		return w
	end
	if c.disabled then W.SetDisabledWhen(w, c.disabled) end
	w.psControl = c
	return w
end
O.Control = makeControl

local ROW_INSET, CHILD_INSET, SECTION_GAP, BOX_ROW_INSET = 16, 40, 22, 6

local function helpOf(c)
	local h = c.help
	if type(h) == "function" then h = h() end
	return type(h) == "string" and h or ""
end

local function tipOf(c)
	if (c.kind == "toggle" or c.kind == "slider") and (c.key or c.set) then return L["Right-click resets it to the default."] end
	return nil
end

function O.Hover(c)
	if not (win and win.psInfoOn) then return end
	if c then
		W.ShellInfo(win, labelOf(c) or "", helpOf(c), tipOf(c))
	else
		local p = current
		if query ~= "" or not p then
			W.ShellInfo(win, L["Search"], L["Point at any setting to see what it does here."],
				L["Search at the top finds any setting by its name or by what it does."])
		else
			W.ShellInfo(win, p.name or "", p.subtitle or L["Point at any setting to see what it does here."],
				L["Search at the top finds any setting by its name or by what it does."])
		end
	end
end

-- FlareUI's settings rows (Settings/Panel.lua NewRowFrame / Build / Fill, MIT): one frame per
-- option, the label on the left (GameFontHighlight, 6 px in), the control on the right, a warm
-- rounded light under the pointer, 36 px tall. The controls are FlareUI's: the minimal checkbox,
-- Blizzard's dropdown box with its menu, Blizzard's stepper slider with the value on the right and
-- the grey-faced panel button. Colours and key bindings keep their own pickers in the same row.
local FS = ns.Theme.FLARE   -- FlareUI's style sheet (Theme.lua)
local FROW_H, FBOX_W, FBOX_HALF_W, FSLIDER_W, FSLIDER_HALF_W = FS.ROW_H, FS.BOX_W, FS.BOX_HALF_W, FS.SLIDER_W, FS.SLIDER_HALF_W
local FK = W.Flare

local function controlValue(c)
	if c.get then return c.get() end
	return ns.Get(c.key)
end
local function controlSet(c, v)
	if c.set then c.set(v) else ns.Set(c.key, v) end
end
local function sliderText(c, v)
	local fmt = c.format
	if type(fmt) == "function" then return fmt(v) end
	return string.format(fmt or "%.2f", v)
end

local function frowEnabled(f)
	return W.Enabled(f)
end

local function frowRefresh(f)
	local c = f.psControl
	local on = frowEnabled(f)
	local kind = c.kind
	f.psFilling = true
	if kind == "toggle" then
		f.control:SetChecked(controlValue(c) and true or false)
	elseif kind == "slider" and f.slider then
		local lo, step = c.min or 0, c.step or 0.1
		local v = controlValue(c)
		if type(v) ~= "number" then v = lo end
		if not f.psDragging then f.slider:SetValue(floor((v - lo) / step + 0.5)) end
		f.value:SetText(sliderText(c, v))
		f.slider:PaintFill()
	elseif kind == "dropdown" and f.control.GenerateMenu then
		f.control:GenerateMenu()
	elseif kind == "color" then
		local r, g, b, own = W.SwatchColor(f)
		f.Swatch:SetColorTexture(r, g, b, 1)
		local note = (not own and c.source and c.source()) or ""
		if note == "" then note = string.format("#%02X%02X%02X", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)) end
		f.Hex:SetText(note)
	elseif kind == "binding" then
		local G, b = ns.Gamepad, f.control
		if f.psWaiting then
			b:SetText(G.IsActive() and L["Press a button…"] or L["Press a key…"])
			b:LockHighlight()
		else
			b:UnlockHighlight()
			if f.psArmed then
				b:SetText("|cffff4040" .. G.KeyName(f.psArmed) .. "|r")
			else
				local keys = G.ShownKeys(f.psBinding)
				if #keys > 0 then
					b:SetText(G.KeyName(keys[1]) .. (#keys > 1 and (" " .. string.format(L["+%d"], #keys - 1)) or ""))
				else
					b:SetText("|cff808080" .. (NOT_BOUND or L["Not bound"]) .. "|r")
				end
			end
		end
		-- FlareUI's KeyButton says what went wrong in the game's error line, not in the row
		local msg = (f.psArmed and G.ConflictText(f.psArmed, f.psWho)) or f.psSay
		if msg and msg ~= f.psSaid and UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.25, 0.25) end
		f.psSaid = msg
	end
	f.psFilling = nil
	-- FlareUI's SetRowEnabled: white labels, grey when off, the control greyed with it
	if on then f.Label:SetTextColor(1, 1, 1) else f.Label:SetTextColor(0.5, 0.5, 0.5) end
	if f.control and f.control.SetEnabled then f.control:SetEnabled(on) end
	if f.slider and f.slider.SetEnabled then f.slider:SetEnabled(on) end
	if f.Gear then f.Gear:SetEnabled(on) end
	if f.Inner and f.Inner.Refresh then f.Inner:Refresh() end
	if f.ModDot then
		local mod = c.key and W.Modified(c.key) or false
		f.psModified = mod
		f.ModDot:SetShown(mod and true or false)
	end
end

local function frowEnter(f)
	f.hover:Show()
	O.Hover(f.psControl)
end
local function frowLeave(f)
	if f:IsMouseOver() then return end
	f.hover:Hide()
	O.Hover(nil)
end
local function forward(control, f)
	control:HookScript("OnEnter", function() frowEnter(f) end)
	control:HookScript("OnLeave", function() frowLeave(f) end)
end

local function frowReset(f)
	local c = f.psControl
	if not frowEnabled(f) then return end
	if c.kind == "toggle" or c.kind == "slider" or c.kind == "dropdown" or c.kind == "color" then
		if c.set then c.set(nil) elseif c.key then ns.Set(c.key, nil) end
		f:Refresh()
	elseif c.kind == "binding" then
		ns.Gamepad.BindingClick(f, "RightButton")
	end
end

local function flareRow(parent, c)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(FROW_H)
	f:EnableMouse(true)
	f.psControl, f.psDense, f.psFlare = c, true, true
	f.hover = f:CreateTexture(nil, "BACKGROUND")
	f.hover:SetAllPoints()
	FK.Rounded(f.hover, FS.ROW_HOVER[1], FS.ROW_HOVER[2], FS.ROW_HOVER[3], FS.ROW_HOVER[4])
	f.hover:Hide()
	f.Label = FK.Text(f, "GameFontHighlight")
	f.Label:SetWordWrap(true)
	f.Label:SetText(labelOf(c) or "")
	f.Help = FK.Text(f, "GameFontHighlightSmall")
	f.Help:SetTextColor(0.72, 0.70, 0.66)
	f.Help:SetWordWrap(true)
	f.Help:SetSpacing(2)
	f.psDesc = helpOf(c)
	f.Help:SetText(f.psDesc)
	f:SetScript("OnEnter", frowEnter)
	f:SetScript("OnLeave", frowLeave)
	f:SetScript("OnMouseUp", function(self, button)
		if button == "RightButton" then return frowReset(self) end
		if button ~= "LeftButton" then return end
		if c.kind == "toggle" then
			if self.control:IsEnabled() then self.control:Click() end
		elseif c.kind == "color" then
			if frowEnabled(self) then W.OpenSwatchPicker(self) end
		end
	end)
	local kind = c.kind
	if kind == "toggle" then
		local check = FK.Switch(f)
		check:SetPoint("RIGHT", -FS.ROW_CONTROL_R, 0)
		check:SetScript("OnClick", function(self)
			local on = self:GetChecked() and true or false
			PlaySound(on and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
			controlSet(c, on)
			f:Refresh()
		end)
		forward(check, f)
		f.control = check
		if c.gear then
			local g = CreateFrame("Button", nil, f)
			g:SetSize(22, 22)
			g:SetPoint("RIGHT", check, "LEFT", -6, 0)
			g:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
			g:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
			g:SetScript("OnClick", function() if c.gear.onClick then c.gear.onClick() end end)
			g:SetScript("OnEnter", function(self)
				frowEnter(f)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(c.gear.tip or "", 1, 1, 1)
				GameTooltip:Show()
			end)
			g:SetScript("OnLeave", function() GameTooltip:Hide(); frowLeave(f) end)
			g:SetMotionScriptsWhileDisabled(true)
			f.Gear = g
		end
	elseif kind == "slider" then
		local holder, slider = FK.Slider(f, FSLIDER_W)
		if not holder then return nil end
		local lo, hi, step = c.min or 0, c.max or 1, c.step or 0.1
		local n = math.max(1, floor((hi - lo) / step + 0.5))
		slider:SetMinMaxValues(0, n)
		f.value = FK.Text(f, "GameFontNormal", "RIGHT")
		f.value:SetPoint("RIGHT", -FS.VALUE_R, 0)
		f.value:SetWidth(FS.VALUE_W)
		f.value:SetWordWrap(false)
		local function valueAt(i) return lo + floor(i + 0.5) * step end
		local function commit(i)
			local v = valueAt(i)
			local cur = controlValue(c)
			if type(cur) ~= "number" or math.abs(cur - v) > 1e-6 then controlSet(c, v) end
		end
		slider:SetScript("OnMouseDown", function() f.psDragging = true end)
		slider:SetScript("OnMouseUp", function()
			f.psDragging = nil
			if c.release and frowEnabled(f) then commit(slider:GetValue()) end
		end)
		slider:SetScript("OnValueChanged", function(self, i)
			self:PaintFill()
			f.value:SetText(sliderText(c, valueAt(i)))
			if f.psFilling or not frowEnabled(f) then return end
			if c.release and f.psDragging then return end
			commit(i)
		end)
		forward(slider, f)
		if holder.Back then forward(holder.Back, f) end
		if holder.Forward then forward(holder.Forward, f) end
		f.control, f.slider = holder, slider
	elseif kind == "dropdown" then
		local dd = FK.Dropdown(f, FBOX_W)
		if not dd then return nil end
		dd:SetPoint("RIGHT", -FS.ROW_BOX_R, 0)
		dd:SetupMenu(function(_, root)
			local list = choicesOf(c)
			if #list > 20 and root.SetScrollMode then root:SetScrollMode(20 * 20) end
			for _, ch in ipairs(list) do
				root:CreateRadio(ch.text, function() return controlValue(c) == ch.value end,
					function() controlSet(c, ch.value); C_Timer.After(0, function() f:Refresh() end) end)
			end
		end)
		forward(dd, f)
		f.control = dd
	elseif kind == "button" then
		local text = c.button or L["Run"]
		local b = FK.Button(f, text, FK.ButtonWidth(text, 120), FS.BUTTON_H)
		b:SetPoint("RIGHT", -FS.ROW_CONTROL_R, 0)
		b:SetScript("OnClick", function()
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
			if not c.confirm then return c.onClick() end
			local t = c.confirmText
			if type(t) == "function" then t = t() end
			W.Modal({ title = c.confirmTitle or labelOf(c), text = t or c.help, icon = c.icon or "reset",
				action = c.confirmAction or c.button or labelOf(c), danger = true, onAccept = c.onClick })
		end)
		forward(b, f)
		f.control = b
	elseif kind == "color" then
		-- FlareUI's colour rows (ColorPicker.lua): an 18 px bronze rim round the colour, its hex small
		-- and grey beside it; a click opens Blizzard's colour picker, a right-click gives the default back
		f.psPath, f.psShown, f.psSource, f.psLinked = c.key, c.shown, c.source, c.linked
		local sw = CreateFrame("Button", nil, f)
		sw:SetSize(FS.SWATCH, FS.SWATCH)
		sw:SetPoint("RIGHT", -FS.ROW_BOX_R, 0)
		sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local rim = sw:CreateTexture(nil, "ARTWORK", nil, 1)
		rim:SetAllPoints()
		rim:SetColorTexture(FS.SWATCH_RIM_COLOR[1], FS.SWATCH_RIM_COLOR[2], FS.SWATCH_RIM_COLOR[3])
		f.Swatch = sw:CreateTexture(nil, "ARTWORK", nil, 2)
		f.Swatch:SetPoint("TOPLEFT", FS.SWATCH_RIM, -FS.SWATCH_RIM)
		f.Swatch:SetPoint("BOTTOMRIGHT", -FS.SWATCH_RIM, FS.SWATCH_RIM)
		sw:SetScript("OnClick", function(_, button)
			if not frowEnabled(f) then return end
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
			if button == "RightButton" then frowReset(f) else W.OpenSwatchPicker(f) end
		end)
		f.Hex = FK.Text(f, "GameFontDisableSmall", "RIGHT")
		f.Hex:SetPoint("RIGHT", sw, "LEFT", -6, 0)
		forward(sw, f)
		f.control = sw
	elseif kind == "binding" then
		-- FlareUI's KeyButton: Blizzard's stretch button 170 x 24 with the key, grey "Not bound" when
		-- empty; click and press a key, Escape cancels, right-click unbinds
		local G = ns.Gamepad
		if not (G and G.BindingClick) then return nil end
		f.psBinding, f.psChords = c.action, G.ChordAllowed(c.action)
		local b = CreateFrame("Button", nil, f, "UIMenuButtonStretchTemplate")
		b:SetSize(FS.KEY_W, FS.KEY_H)
		b:SetPoint("RIGHT", -FS.ROW_CONTROL_R, 0)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(_, button)
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
			G.BindingClick(f, button)
		end)
		forward(b, f)
		f.control = b
		G.TrackBindingRow(f)
	else
		return nil
	end
	if c.key and kind ~= "button" then
		-- the changed mark: after the name, on its first line's middle
		f.ModDot = W.Tex(f, "ARTWORK", "circle", "accent")
		f.ModDot:SetSize(6, 6)
		f.ModDot:Hide()
	end
	f.Refresh = frowRefresh
	-- FlareUI's FillRow: the label as wide as the room left of the control, the row as tall as it
	function f:FlareLayout(width)
		self:SetWidth(width)
		local half = width < 400
		if self.slider then
			local valueW = 48
			for _, v in ipairs({ c.min or 0, c.max or 1 }) do
				self.value:SetText(sliderText(c, v))
				valueW = math.max(valueW, math.min(96, math.ceil(self.value:GetUnboundedStringWidth() or 0) + 2))
			end
			self.value:SetWidth(valueW)
			self.control:SetWidth(half and FSLIDER_HALF_W or FSLIDER_W)
			self.control:ClearAllPoints()
			self.control:SetPoint("RIGHT", -(valueW + FS.ROW_LABEL_GAP), 0)
		elseif c.kind == "dropdown" then
			self.control:SetWidth(half and FBOX_HALF_W or FBOX_W)
		end
		-- the room left of the control (its right inset, width and FlareUI's 10 px gap, the label 6 px in)
		local used
		if self.slider then
			used = self.value:GetWidth() + FS.ROW_LABEL_GAP + self.control:GetWidth()
		elseif c.kind == "toggle" then
			used = FS.ROW_CONTROL_R + FS.SWITCH_W + (self.Gear and 28 or 0)
		elseif c.kind == "dropdown" then
			used = FS.ROW_BOX_R + self.control:GetWidth()
		elseif c.kind == "color" then
			used = FS.ROW_BOX_R + FS.SWATCH + FS.ROW_BOX_R + math.ceil(self.Hex:GetStringWidth() or 0)
		else
			used = FS.ROW_CONTROL_R + self.control:GetWidth()
		end
		local room = math.max(1, width - used - FS.ROW_LABEL_GAP - FS.ROW_LABEL_X)
		self.Label:SetWidth(room)
		local showHelp = not win.psInfoOn and (self.psDesc or "") ~= ""
		self.Help:SetShown(showHelp)
		local lh = math.ceil(self.Label:GetStringHeight())
		local h, top
		if showHelp then
			self.Help:SetWidth(room)
			local content = lh + 2 + math.ceil(self.Help:GetStringHeight())
			h = math.max(FROW_H, content + 2 * FS.ROW_LABEL_X)
			top = floor((h - content) / 2)
		else
			h = math.max(FROW_H, lh + 6)
			top = floor((h - lh) / 2)
		end
		self.Label:ClearAllPoints()
		self.Label:SetPoint("TOPLEFT", self, "TOPLEFT", FS.ROW_LABEL_X, -top)
		self.Help:ClearAllPoints()
		self.Help:SetPoint("TOPLEFT", self.Label, "BOTTOMLEFT", 0, -2)
		if self.ModDot then
			self.ModDot:ClearAllPoints()
			local x = math.min(math.ceil(self.Label:GetStringWidth() or 0), room) + 7
			self.ModDot:SetPoint("CENTER", self.Label, "TOPLEFT", x, -7)
		end
		self:SetHeight(h)
		self.psLaidH = h
		return h
	end
	if c.disabled then W.SetDisabledWhen(f, c.disabled) end
	W.Bind(f, c.key)
	return f
end

local function rowOf(view, c, cache)
	local w = cache[c]
	if not w and c.kind == "widget" then
		-- 3.0 pieces with their own frame (guide list, NPC journal, notes, status lines, colours)
		w = c.make(view)
		w.psWidget = true
		cache[c] = w
		return w
	end
	if not w then
		w = flareRow(view, c)
		if not w then
			w = makeControl(view, c)
			-- flush and tight, as FlareUI's rows: a dependent row greys out instead of indenting
			W.SetDense(w, true)
			W.RowDetails(w, { inset = BOX_ROW_INSET })
			w:HookScript("OnEnter", function() O.Hover(c) end)
			w:HookScript("OnLeave", function() O.Hover(nil) end)
		end
		cache[c] = w
	end
	if not w.psFlare then
		local help = rawget(w, "Help")
		if help then help:SetShown(not win.psInfoOn and (w.psDesc or "") ~= "") end
	end
	return w
end

function O.Rows(view, controls, y, cache, panel)
	local width = win.BodyWidth
	local top = y
	for i, c in ipairs(controls) do
		local w = rowOf(view, c, cache)
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		w:Show()
		if w.psWidget then
			w:SetWidth(width)
			if w.Refresh then w:Refresh() end
			y = y + (w:GetHeight() or 20) + 6
		else
		if w.Refresh then w:Refresh() end
		y = y + W.LayoutRow(w, width)
		end
		if W.RowNewBadge then W.RowNewBadge(w, c.key and ("opt:" .. c.key)) end
		if w.Rule then w.Rule:SetShown(i < #controls) end
	end
	if panel then
		panel:ClearAllPoints()
		panel:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -top)
		panel:SetSize(width, max(1, y - top))
		panel:SetShown(Theme.SkinKey() == "nolvus")
	end
	return y
end

local function visible(section)
	local out = {}
	for _, c in ipairs(section.controls) do
		if available(c) then out[#out + 1] = c end
	end
	return out
end

local FOLDED = {}
-- FlareUI's section boxes (Settings/Panel.lua, MIT): a 34 px heading inside the box (title 17 px gold,
-- 24 px in and 8 up, its chevron 5 px left of it, a bronze line 2 px up), rows 10 px in from the box
-- (SEC_X) with 4 px between them (ROW_GAP), half rows 8 px apart, 2 px under the heading, 10 px of box
-- under the last row and 10 px between boxes
local BOX_PAD, BOX_HEAD, COL_GAP, BOX_GAP = FS.SEC_X, FS.SECTION_H, FS.HALF_GAP, FS.SEC_GAP
local ROW_GAP, SEC_TOP, SEC_BOTTOM = FS.ROW_GAP, FS.SEC_TOP, FS.SEC_BOTTOM
-- kinds that take half a line: two to a line, as FlareUI's two columns
local HALF = { toggle = true, dropdown = true, color = true }

local function sectionBox(view, n)
	view.boxes = view.boxes or {}
	local b = view.boxes[n]
	if b then return b end
	b = CreateFrame("Frame", nil, view)
	b:SetFrameLevel(view:GetFrameLevel())
	local head = CreateFrame("Button", nil, b)
	head:SetHeight(BOX_HEAD)
	head:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	head.Title = head:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	Theme.Font(head.Title, "display")
	head.Title:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", FS.SECTION_TITLE_X, FS.SECTION_TITLE_Y)
	head.Title:SetPoint("RIGHT", head, "RIGHT", -FS.SECTION_RESET_R, 0)
	head.Title:SetJustifyH("LEFT")
	head.Title:SetWordWrap(false)
	head.Chevron = head:CreateTexture(nil, "OVERLAY")
	head.Chevron:SetSize(FS.SECTION_CHEVRON, FS.SECTION_CHEVRON)
	head.Chevron:SetPoint("RIGHT", head.Title, "LEFT", -FS.SECTION_CHEVRON_GAP, 0)
	head.Rule = head:CreateTexture(nil, "ARTWORK")
	head.Rule:SetTexture(Theme.Media("white"))
	head.Rule:SetHeight(1)
	head.Rule:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, FS.SECTION_LINE_Y)
	head.Rule:SetPoint("BOTTOMRIGHT", head, "BOTTOMRIGHT", 0, FS.SECTION_LINE_Y)
	head.Rule:SetVertexColor(FS.BRONZE[1], FS.BRONZE[2], FS.BRONZE[3], 0.6)
	-- (no hover light on the heading, as FlareUI's; the click still folds it)
	head:SetScript("OnClick", function(self)
		FOLDED[self.psKey] = not FOLDED[self.psKey] or nil
		if win and win.psOnLayout then win.psOnLayout() end
	end)
	b.Head = head
	view.boxes[n] = b
	return b
end

local function boxedSections(view, groups, y)
	for _, w in pairs(view.cache) do w:Hide() end
	for _, h in ipairs(view.headers) do h:Hide() end
	for _, pn in ipairs(view.panels) do pn:Hide() end
	local width = win.BodyWidth
	local inner = width - BOX_PAD * 2
	local colW = floor((inner - COL_GAP) / 2)
	local dark = W.DarkInk and W.DarkInk()
	local n = 0
	for gi, g in ipairs(groups) do
		n = n + 1
		local box = sectionBox(view, n)
		local key = (current and current.key or "") .. "/" .. (currentTab and currentTab.name or "") .. "/" .. (g.name or gi)
		if view.psSearch then key = "search/" .. (g.name or gi) end
		local folded = FOLDED[key] and true or false
		box.Head.psKey = key
		box.Head.Title:SetText(g.name ~= "" and g.name or (current and current.name) or "")
		-- Blizzard's own chevron: down open, right folded
		if not (Theme.KitDraw and Theme.KITS and Theme.KitDraw(box.Head.Chevron, Theme.KITS.citadel,
			folded and "uitools-icon-chevron-right" or "uitools-icon-chevron-down")) then
			box.Head.Chevron:SetTexture(Theme.Media(folded and "chevron-right" or "chevron-down"))
			box.Head.Chevron:SetTexCoord(0, 1, 0, 1)
		end
		box.Head.Chevron:SetSize(FS.SECTION_CHEVRON, FS.SECTION_CHEVRON)
		box.Head.Chevron:Show()
		if dark then
			local tr, tg, tb = Theme.Color("title")
			box.Head.Chevron:SetVertexColor(tr, tg, tb, 1)
			box.Head.Title:SetTextColor(tr, tg, tb, 1)
		else
			box.Head.Chevron:SetVertexColor(1, 0.82, 0, 1)
			box.Head.Title:SetTextColor(1, 0.82, 0, 1)
		end
		box.Head.Rule:SetShown(not folded)
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
		box:SetWidth(width)
		local top = y
		y = y + BOX_HEAD + (folded and 0 or SEC_TOP)
		if not folded then
			local i, list = 1, g.controls
			while i <= #list do
				local c = list[i]
				local nextC = list[i + 1]
				-- toggles pair with toggles, dropdowns and colours with each other; sliders take the whole line
				local pair = nextC and HALF[c.kind] and HALF[nextC.kind]
					and ((c.kind == "toggle") == (nextC.kind == "toggle"))
				if pair then
					local a, b2 = rowOf(view, c, view.cache), rowOf(view, nextC, view.cache)
					for k, w in ipairs({ a, b2 }) do
						w:ClearAllPoints()
						w:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad + BOX_PAD + (k - 1) * (colW + COL_GAP), -y)
						w:Show()
						if w.Refresh then w:Refresh() end
						if w.Rule then w.Rule:Hide() end
					end
					local h = max(W.LayoutRow(a, colW), W.LayoutRow(b2, colW))
					a:SetHeight(h); b2:SetHeight(h)
					y = y + h + ROW_GAP
					i = i + 2
				else
					local w = rowOf(view, c, view.cache)
					w:ClearAllPoints()
					w:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad + BOX_PAD, -y)
					w:Show()
					if w.Refresh then w:Refresh() end
					if w.psWidget then
						w:SetWidth(inner)
						if w.Refresh then w:Refresh() end
						y = y + (w:GetHeight() or 20) + ROW_GAP
					else
					if w.Rule then w.Rule:Hide() end
					y = y + W.LayoutRow(w, inner) + ROW_GAP
					end
					i = i + 1
				end
			end
			y = y - ROW_GAP + SEC_BOTTOM
		end
		box:SetHeight(max(BOX_HEAD, y - top))
		if dark then
			Theme.KitThinBox(box, "box", nil, 0.36, 0.25, 0.1, 0.1, 0)
		else
			-- FlareUI's Box(b, 0.25): the thin bronze edge over black at a quarter
			Theme.KitThinBox(box, "box", nil, 0, 0, 0, 0.25, 0)
		end
		box:Show()
		if gi < #groups then y = y + BOX_GAP end
	end
	if view.boxes then for i = n + 1, #view.boxes do view.boxes[i]:Hide() end end
	return y
end

local function layoutSections(view, groups, y)
	-- every skin: FlareUI's folding section boxes with two columns
	if true then return boxedSections(view, groups, y) end
	if view.boxes then for _, b in ipairs(view.boxes) do b:Hide() end end
	for _, w in pairs(view.cache) do w:Hide() end
	local n = 0
	for gi, g in ipairs(groups) do
		n = n + 1
		local h = view.headers[n]
		if not h then
			h = W.SectionHeader(view, { plain = true })
			view.headers[n] = h
		end
		local panel = view.panels[n]
		if not panel then
			panel = W.RowPanel(view)
			view.panels[n] = panel
		end
		if g.name ~= "" then
			W.SetSection(h, g.name)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			h:SetWidth(win.BodyWidth)
			h:Show()
			y = y + W.PLAIN_SECTION_H
		else
			h:Hide()
		end
		y = O.Rows(view, g.controls, y, view.cache, panel)
		if gi < #groups then y = y + SECTION_GAP end
	end
	for i = n + 1, #view.headers do view.headers[i]:Hide() end
	for i = n + 1, #view.panels do view.panels[i]:Hide() end
	return y
end

local function buildView(p, t)
	local view = CreateFrame("Frame", nil, win.Body)
	view:SetPoint("TOPLEFT", win.Body, "TOPLEFT", 0, 0)
	view:SetPoint("RIGHT", win.Body, "RIGHT", 0, 0)
	view.cache, view.headers, view.panels = {}, {}, {}
	if p.custom then
		p.custom(view, t and t.name)
	else
		view.Refresh = function()
			local y = 16
			local groups = {}
			for _, s in ipairs(t.sections) do
				local list = visible(s)
				if #list > 0 then groups[#groups + 1] = { name = s.name, controls = list } end
			end
			if #groups == 0 then
				for _, w in pairs(view.cache) do w:Hide() end
				for _, h in ipairs(view.headers) do h:Hide() end
				for _, pn in ipairs(view.panels) do pn:Hide() end
				if rawget(view, "Preview") then view.Preview:Hide() end
				if not rawget(view, "Empty") then
					view.Empty = W.Text(view, "note", "textMuted")
					view.Empty:SetWordWrap(true)
				end
				view.Empty:SetText(p.empty or L["Nothing to set here yet: the module behind this page is not loaded."])
				view.Empty:SetWidth(win.BodyWidth)
				view.Empty:ClearAllPoints()
				view.Empty:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -24)
				view.Empty:Show()
				view.empty = true
				return 80
			end
			view.empty = false
			if rawget(view, "Empty") then view.Empty:Hide() end
			-- the live preview sits in the Info Panel on the right; in the page only with no panel
			local make = t.preview or (win.psInfoOn and p.preview)
			if make then
				if not rawget(view, "Preview") then view.Preview = make(view) end
				if not (win.psInfoOn and W.ShellInfoPreview and W.ShellInfoPreview(win, view.Preview)) then
					if W.ShellInfoPreview then W.ShellInfoPreview(win, nil) end
					if t.preview then
						view.Preview:SetParent(view)
						view.Preview:SetScale(1)
						view.Preview:ClearAllPoints()
						view.Preview:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
						view.Preview:Show()
						y = y + view.Preview:Layout(win.BodyWidth) + SECTION_GAP
					else
						view.Preview:Hide()
					end
				end
			elseif W.ShellInfoPreview then
				W.ShellInfoPreview(win, nil)
			end
			y = layoutSections(view, groups, y)
			return y + 24
		end
	end
	return view
end

local searchView
local byte, find = string.byte, string.find

local FOLD = {}
do
	local function span(from, to, out)
		for b = from, to do FOLD[string.char(195, b)] = out end
	end
	span(128, 133, "a"); span(134, 134, "ae"); span(135, 135, "c"); span(136, 139, "e"); span(140, 143, "i")
	span(144, 144, "d"); span(145, 145, "n"); span(146, 150, "o"); span(152, 152, "o"); span(153, 156, "u")
	span(157, 157, "y"); span(158, 158, "th"); span(159, 159, "ss")
	span(160, 165, "a"); span(166, 166, "ae"); span(167, 167, "c"); span(168, 171, "e"); span(172, 175, "i")
	span(176, 176, "d"); span(177, 177, "n"); span(178, 182, "o"); span(184, 184, "o"); span(185, 188, "u")
	span(189, 189, "y"); span(190, 190, "th"); span(191, 191, "y")
	FOLD["\197\146"], FOLD["\197\147"] = "oe", "oe"
	for b = 144, 159 do FOLD[string.char(208, b)] = string.char(208, b + 32) end
	for b = 160, 175 do FOLD[string.char(208, b)] = string.char(209, b - 32) end
	FOLD["\208\129"] = "\209\145"
end

local function fold(s)
	return (s:lower():gsub("[\195\197\208][\128-\191]", FOLD))
end

local SPELLING = { color = "colour", colors = "colours", gray = "grey", meter = "metre", meters = "metres",
	center = "centre", behavior = "behaviour", favorite = "favourite", coords = "coordinates" }

local FILLER = {}
for w in ("a an the of to in on at and or for my me i is it how do can turn off enable disable toggle set setting settings option options where want"):gmatch("%S+") do FILLER[w] = true end

local LABEL, KEY, TERMS, PLACE, HELP = 1, 2, 3, 4, 5
local SCORE = { { 12, 30, 80, 100 }, { 10, 25, 65, 75 }, { 10, 25, 60, 70 }, { 8, 20, 45, 50 }, { 5, 0, 35, 40 } }
local PHRASE = { 0, 10, 20, 40 }

local english
local function englishOf(s)
	if not english then
		english = {}
		for en, tr in pairs(L) do
			if type(en) == "string" and type(tr) == "string" and tr ~= en then english[tr] = en end
		end
	end
	return s and english[s]
end

local function addWords(words, fields, text, field, join)
	if type(text) ~= "string" or text == "" then return end
	local prev
	for word in fold(text):gmatch("[%w\128-\255]+") do
		local w = SPELLING[word] or word
		words[#words + 1], fields[#fields + 1] = w, field
		if join and prev then words[#words + 1], fields[#fields + 1] = prev .. w, field end
		prev = w
	end
end

local function searchTokens(c)
	local label = labelOf(c) or ""
	local s = c.psFind
	if s and s.label == label then return s end
	s = { label = label, words = {}, fields = {} }
	local w, f = s.words, s.fields
	addWords(w, f, label, LABEL, true)
	addWords(w, f, c.search, TERMS, true)
	if type(c.key) == "string" then addWords(w, f, (c.key:match("[^.]+$"):gsub("(%l)(%u)", "%1 %2")), KEY, true) end
	addWords(w, f, englishOf(label), TERMS, true)
	addWords(w, f, c.section, PLACE, true)
	addWords(w, f, c.tab, PLACE, true)
	addWords(w, f, c.page and c.page.name, PLACE, true)
	addWords(w, f, c.help, HELP, false)
	c.psFind = s
	return s
end

local rowA, rowB, rowC, tb = {}, {}, {}, {}
local function distance(qb, lq, t, cap)
	local lt = #t
	if lt - lq > cap or lq - lt > cap then return cap + 1 end
	for j = 1, lt do tb[j] = byte(t, j) end
	local r0, r1, r2 = rowA, rowB, rowC
	for j = 0, lt do r1[j] = j end
	for i = 1, lq do
		local a, low = qb[i], i
		r2[0] = i
		for j = 1, lt do
			local b = tb[j]
			local v = r1[j - 1] + (a == b and 0 or 1)
			if r1[j] + 1 < v then v = r1[j] + 1 end
			if r2[j - 1] + 1 < v then v = r2[j - 1] + 1 end
			if i > 1 and j > 1 and a == tb[j - 1] and qb[i - 1] == b and r0[j - 2] + 1 < v then v = r0[j - 2] + 1 end
			r2[j] = v
			if v < low then low = v end
		end
		if low > cap then return cap + 1 end
		r0, r1, r2 = r1, r2, r0
	end
	return r1[lt]
end

local memo, memoCount = {}, 0
local function wordMemo(q)
	local m = memo[q]
	if m then return m end
	if memoCount >= 64 then memo, memoCount = {}, 0 end
	local qb = {}
	for i = 1, #q do qb[i] = byte(q, i) end
	m = { q = q, qb = qb, n = #q, cap = #q >= 8 and 2 or 1, nonAscii = find(q, "[\128-\255]") ~= nil, kinds = {} }
	memo[q], memoCount = m, memoCount + 1
	return m
end

local function kindOf(m, t)
	local k = m.kinds[t]
	if k then return k end
	local q, lq = m.q, m.n
	if t == q then
		k = 4
	elseif #t > lq and find(t, q, 1, true) == 1 then
		k = 3
	elseif lq >= 4 and distance(m.qb, lq, t, m.cap) <= m.cap then
		k = 2
	elseif (lq >= 4 or m.nonAscii) and find(t, q, 1, true) then
		k = 1
	else
		k = 0
	end
	m.kinds[t] = k
	return k
end

local qwords, qfiller, qpairs, seen = {}, {}, {}, {}

local function parseQuery(q)
	local n, needed, prev = 0, 0, nil
	for word in fold(q or ""):gmatch("[%w\128-\255]+") do
		local w = SPELLING[word] or word
		n = n + 1
		qwords[n], qfiller[n] = wordMemo(w), FILLER[w] or false
		qpairs[n] = prev and wordMemo(prev .. w) or false
		if not FILLER[w] then needed = needed + 1 end
		prev = w
	end
	if needed == 0 then
		for i = 1, n do qfiller[i] = false end
	end
	return n
end

local function scoreOf(c, nw)
	local s = searchTokens(c)
	local tw, tf = s.words, s.fields
	local total = 0
	for i = 1, nw do
		local m, filler, best, phrase = qwords[i], qfiller[i], 0, 0
		local pair = qpairs[i]
		for j = 1, #tw do
			local k = kindOf(m, tw[j])
			if k == 4 or (k > 0 and not filler) then
				local v = SCORE[tf[j]][k]
				if v > best then best = v end
			end
			if pair and tf[j] ~= HELP then
				local pk = PHRASE[kindOf(pair, tw[j])] or 0
				if pk > phrase then phrase = pk end
			end
		end
		if best == 0 and not filler then return 0 end
		total = total + best + phrase
	end
	return total
end

local function byScore(a, b)
	if a.psScore ~= b.psScore then return a.psScore > b.psScore end
	return a.psOrder < b.psOrder
end

local function byBest(a, b)
	if a.best ~= b.best then return a.best > b.best end
	return a.order < b.order
end

local function suggest(nw)
	local list = {}
	for _, p in ipairs(pageList) do
		for _, t in ipairs(p.tabs) do
			for _, sec in ipairs(t.sections) do
				for _, c in ipairs(sec.controls) do
					if available(c) then
						local s = searchTokens(c)
						local total = 0
						for i = 1, nw do
							local m = qwords[i]
							if not qfiller[i] and m.n >= 3 then
								local cap, best = math.max(1, floor(m.n / 2)), 0
								for j = 1, #s.words do
									if s.fields[j] ~= HELP then
										local k, v = kindOf(m, s.words[j]), 0
										if k >= 2 then
											v = SCORE[s.fields[j]][k]
										else
											local d = distance(m.qb, m.n, s.words[j], cap)
											if d <= cap then v = 10 - floor(10 * d / (cap + 1)) end
										end
										if v > best then best = v end
									end
								end
								total = total + best
							end
						end
						if total > 0 then list[#list + 1] = { label = s.label, score = total, order = #list } end
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.order < b.order
	end)
	local out, named = {}, {}
	for _, e in ipairs(list) do
		if #out == 3 then break end
		if e.label ~= "" and not named[e.label] then
			named[e.label] = true
			out[#out + 1] = e.label
		end
	end
	return out
end

function O.Search(q)
	local groups, count = {}, 0
	local nw = parseQuery(q)
	if nw == 0 then return groups, 0 end
	for k in pairs(seen) do seen[k] = nil end
	local order = 0
	for _, p in ipairs(pageList) do
		for _, t in ipairs(p.tabs) do
			local list, best
			for _, s in ipairs(t.sections) do
				for _, c in ipairs(s.controls) do
					order = order + 1
					if available(c) and not (c.key and seen[c.key]) then
						local score = scoreOf(c, nw)
						if score > 0 then
							if c.key then seen[c.key] = true end
							c.psScore, c.psOrder = score, order
							list = list or {}
							list[#list + 1] = c
							if not best or score > best then best = score end
						end
					end
				end
			end
			if list then
				table.sort(list, byScore)
				groups[#groups + 1] = { title = t.name ~= "" and (p.name .. "  \194\183  " .. t.name) or p.name, controls = list, best = best, order = #groups + 1 }
				count = count + #list
			end
		end
	end
	if count == 0 then return groups, 0, suggest(nw) end
	table.sort(groups, byBest)
	return groups, count
end

local function renderSearch()
	if not searchView then
		searchView = CreateFrame("Frame", nil, win.Body)
		searchView:SetPoint("TOPLEFT", win.Body, "TOPLEFT", 0, 0)
		searchView:SetPoint("RIGHT", win.Body, "RIGHT", 0, 0)
		searchView.cache, searchView.headers, searchView.panels = {}, {}, {}
		searchView.psSearch = true
		searchView.Empty = W.Text(searchView, "note", "textMuted")
		searchView.Hint = W.Text(searchView, "note", "textMuted")
		searchView.Hint:SetText(L["Did you mean:"])
		searchView.Links = {}
	end
	local groups, count, suggestions = O.Search(query)
	local sections = {}
	for i, g in ipairs(groups) do sections[i] = { name = g.title, controls = g.controls } end
	local y = layoutSections(searchView, sections, 16)
	searchView.Empty:SetShown(count == 0)
	local links = searchView.Links
	local shown = count == 0 and suggestions and #suggestions or 0
	searchView.Hint:SetShown(shown > 0)
	if count == 0 then
		searchView.Empty:SetText(string.format(L["No settings match \226\128\156%s\226\128\157."], query))
		searchView.Empty:ClearAllPoints()
		searchView.Empty:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -24)
		y = 80
		if shown > 0 then
			searchView.Hint:ClearAllPoints()
			searchView.Hint:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -56)
			for i = 1, shown do
				local link = links[i]
				if not link then
					link = W.Link(searchView, "", function(self)
						win.Search:SetText(self.psQuery)
						O.SetQuery(self.psQuery)
					end)
					link.psTip = nil
					links[i] = link
				end
				link.psQuery = suggestions[i]
				W.SetLinkText(link, suggestions[i])
				link:ClearAllPoints()
				link:SetPoint("TOPLEFT", searchView, "TOPLEFT", SH.pad, -(56 + 24 * i))
				link:Show()
			end
			y = 56 + 24 * shown + 32
		end
	end
	for i = shown + 1, #links do links[i]:Hide() end
	W.ShellTitle(win, L["Search"], count == 1 and L["1 setting matches"] or string.format(L["%d settings match"], count), L["Options"] .. "  /  " .. L["Search"])
	W.ShellTabs(win, nil)
	searchView:Show()
	W.ShellBody(win, y + 16)
	O.results = { groups = groups, count = count, suggestions = suggestions }
	return groups, count
end

---------------------------------------------------------------------------
-- Selection and rendering
---------------------------------------------------------------------------

local function tabHasControls(t)
	for _, s in ipairs(t.sections) do
		for _, c in ipairs(s.controls) do
			if available(c) then return true end
		end
	end
	return false
end

local function shownTabs(p)
	if p.custom then return p.tabs end
	local out = {}
	for _, t in ipairs(p.tabs) do
		if tabHasControls(t) then out[#out + 1] = t end
	end
	if #out == 0 then out[1] = p.tabs[1] end
	return out
end

-- the main window can name the only pages it lists (NG.MainWindowPages); others stay built, just not listed
local function windowHides(p)
	local only = NG.MainWindowPages
	return type(only) == "table" and not only[p.key]
end
local function pageShown(p)
	if windowHides(p) then return false end
	if p.custom or p.empty then return true end
	for _, t in ipairs(p.tabs) do
		if tabHasControls(t) then return true end
	end
	return false
end

local NAV_GROUPS = { L["Settings"], L["Community"], L["Help & news"] }
-- the band's category keys for the three groups (the hub's are guides, tools and create)
local CATS = { "settings", "community", "help" }
local CAT_GROUP = { settings = 1, community = 2, help = 3 }

local function navGroup(p)
	if p.key == "about" or p.key == "whatsnew" then return 3 end
	return p.order >= 65 and 2 or 1
end

-- cat: only that category's pages (the band shows the categories); nil: every page, each group
-- under its heading
local function navItems(cat)
	local items, group = {}, nil
	local only = cat and CAT_GROUP[cat]
	for _, p in ipairs(pageList) do
		local g = navGroup(p)
		if (pageShown(p) or (p == current and not windowHides(p))) and (not only or g == only) then
			if not only then
				local kit = Theme.Kit()
				if kit and kit.plainHeadings or not cat then
					if g ~= group then items[#items + 1] = { heading = true, label = NAV_GROUPS[g] } end
				elseif group and g ~= group then
					items[#items + 1] = { separator = true }
				end
			end
			group = g
			items[#items + 1] = { key = p.key, label = p.name, icon = p.icon, gameIcon = gameIconOf(p.key), dot = p.dot and p.dot() or nil, newKey = "page:" .. p.key,
				newAny = function() return O.PageHasNew(p) end }
			-- the tracker's own settings window, listed under the guide's page (it opens beside this one)
			if p.key == "guide" and UI.ShowTrackerSettings then
				items[#items + 1] = { key = "tracker", label = L["Tracker settings"], icon = "window", gameIcon = gameIconOf("tracker"), psOwn = true,
					onClick = function() UI.ShowTrackerSettings() end }
			end
		end
	end
	return items
end

function O.IsCategory(cat) return CAT_GROUP[cat] ~= nil end

-- the page a category button opens: the one last open in it, else its first
local lastPage = {}
local function categoryPage(g)
	local p = lastPage[g]
	if p and pageShown(p) then return p end
	for _, q in ipairs(pageList) do
		if navGroup(q) == g and pageShown(q) then return q end
	end
end

function O.Categories()
	local out = {}
	for g, cat in ipairs(CATS) do
		if categoryPage(g) then
			out[#out + 1] = { key = cat, label = NAV_GROUPS[g], onClick = function()
				local p = categoryPage(g)
				if p then UI.ShowOptions(p.key) end
			end }
		end
	end
	return out
end

-- the open page's category
function O.Category()
	local p = current or pageList[1]
	return p and CATS[navGroup(p)] or "settings"
end

-- a page with a NEW setting on it
function O.PageHasNew(p)
	if not (W.IsNew and next(ns.NEW or {})) then return false end
	for _, t in ipairs(p.tabs) do
		for _, sec in ipairs(t.sections) do
			for _, c in ipairs(sec.controls) do
				if c.key and W.IsNew("opt:" .. c.key) then return true end
			end
		end
	end
	return false
end

local function markPageSeen(p)
	if not (p and W.MarkSeen) then return end
	W.MarkSeen("page:" .. p.key)
	for _, t in ipairs(p.tabs) do
		for _, sec in ipairs(t.sections) do
			for _, c in ipairs(sec.controls) do
				if c.key then W.MarkSeen("opt:" .. c.key) end
			end
		end
	end
end
O.MarkPageSeen = markPageSeen

-- the settings pages for the one list both views share (guides and tools above, settings below)
function O.NavItems(cat)
	local list = navItems(cat)
	for _, it in ipairs(list) do
		if not it.separator and not it.heading and not it.psOwn then
			local key = it.key
			it.onClick = function() UI.ShowOptions(key) end
		end
	end
	return list
end

local function paintNav(activeKey)
	if not win then return end
	local P = UI.Picker
	local list
	if P and P.HubItems then
		-- guides and tools first (they open in place), then these pages
		list = P.HubItems({ category = P.Banded and P.Banded(win) and O.Category() or nil, onSection = function(key)
			if UI.ShowPicker then UI.ShowPicker() end
			if P.ShowSection then P.ShowSection(key) end
		end })
	else
		list = navItems(P and P.Banded and P.Banded(win) and O.Category() or nil)
	end
	for _, it in ipairs(list) do
		if not it.separator and not it.heading and it.newKey and it.newKey:sub(1, 5) == "page:" then
			local key = it.key
			it.onClick = function() O.Select(key) end
		end
	end
	if W.ShellDock then W.ShellDock(win, UI.DockItems(), current and current.key == "whatsnew" and "WhatsNew" or "Options") end
	if W.ShellBandTabs then W.ShellBandTabs(win, UI.BandTabs(), O.Category()) end
	W.ShellNav(win, list, query == "" and activeKey or nil, function(k) O.Select(k) end)

	if win.NavScroll and win.Dock and win.NavScroll.SetFrameLevel and win.Dock.GetFrameLevel then
		win.NavScroll:SetFrameLevel(win.Dock:GetFrameLevel() + 4)
	end
end

function O.RefreshNav()
	paintNav(current and current.key)
end

local function pageByKey(key)
	key = key and keyOf(key)
	for _, p in ipairs(pageList) do
		if p.key == key then return p end
	end
	local alias = key and ALIASES[key]
	if not alias then return nil end
	for _, p in ipairs(pageList) do
		if p.key == alias[1] then return p, alias[2] end
	end
end

local function hideViews()
	for _, p in ipairs(pageList) do
		if p.views then for _, v in pairs(p.views) do v:Hide() end end
	end
	if searchView then searchView:Hide() end
end

local function pageKeys(p)
	local keys = {}
	for _, t in ipairs(p.tabs) do
		for _, s in ipairs(t.sections) do
			for _, c in ipairs(s.controls) do
				if c.key and available(c) then keys[#keys + 1] = c.key end
			end
		end
	end
	return keys
end

local function renderFooter(p)
	local left = {}
	if p and #pageKeys(p) > 0 then
		left[#left + 1] = { label = L["Reset page"], opts = { icon = "reset", ghost = true }, onClick = function()
			W.Modal({ title = L["Reset this page?"], icon = "reset", danger = true, action = L["Reset page"],
				text = string.format(L["Every setting on %s goes back to its default."], p.name),
				onAccept = function() O.ResetPage(p) end })
		end }
	end
	left[#left + 1] = { label = L["Reload UI"], onClick = function() if ReloadUI then ReloadUI() end end, opts = { icon = "reload", ghost = true } }
	W.ShellFooter(win, left, { { label = L["Close"], onClick = function() win:Hide() end } })
end

function O.ResetPage(p)
	for _, key in ipairs(pageKeys(p)) do ns.Set(key, nil) end
	for _, t in ipairs(p.tabs) do
		for _, s in ipairs(t.sections) do
			for _, c in ipairs(s.controls) do
				if (c.kind == "toggle" or c.kind == "slider") and not c.key and c.set and available(c) then c.set(nil) end
			end
		end
	end
	for _, v in pairs(p.views or {}) do
		for _, w in pairs(v.cache or {}) do
			if w.psControl and not w.psControl.key and w.Refresh then w:Refresh() end
		end
	end
end

function O.Select(key, tabName)
	if not win then return end
	local p, aliasTab = pageByKey(key)
	if not p then
		if key ~= nil then return end
		p = pageList[1]
	end
	if not p then return end
	tabName = tabName or aliasTab
	current = p
	lastPage[navGroup(p)] = p
	markPageSeen(p)
	W.HideMenu()
	hideViews()
	if win.Content then win.Content:Show() end
	if query ~= "" then
		win.Search:SetText("")
		query = ""
	end
	local list = shownTabs(p)
	local t
	for _, tt in ipairs(list) do if tt.name == tabName then t = tt end end
	t = t or list[1]
	currentTab = t
	p.views = p.views or {}
	local wide = p.wide and true or false
	if (win.psWide and true or false) ~= wide then
		win.psWide = wide or nil
		W.ShellLayout(win)
	end
	local view = p.views[t.name]
	if not view then
		view = buildView(p, t)
		p.views[t.name] = view
	end
	paintNav(p.key)
	if W.ShellPageIcon then W.ShellPageIcon(win, p.icon, gameIconOf(p.key)) end
	if W.ShellInfoPicture then W.ShellInfoPicture(win, gameIconOf(p.key)) end
	if W.ShellInfoPreview then W.ShellInfoPreview(win, nil) end
	O.Hover(nil)
	local tabs
	if #list > 1 or (list[1] and list[1].name ~= "") then
		tabs = {}
		for i, tt in ipairs(list) do tabs[i] = { key = tt.name, label = tt.name } end
	end
	W.ShellTabs(win, tabs, t.name, function(name) O.Select(p.key, name) end)
	W.ShellTitle(win, p.name, p.subtitle, L["Options"] .. "  /  " .. p.name)
	local h = view.Refresh()
	view:SetHeight(h)
	view:Show()
	W.ScrollTo(win.Scroll, 0)
	W.ShellBody(win, h)
	renderFooter(p)
	Anim.To(view, "alpha", 0, 1, Anim.FAST, "out")
	O.page, O.view = p, view
end

function O.SetQuery(text)
	query = text or ""
	if not win then return end
	if query == "" then
		O.Select(current and current.key, currentTab and currentTab.name)
		return
	end
	hideViews()
	if win.psWide then
		win.psWide = nil
		W.ShellLayout(win)
	end
	paintNav(nil)
	if W.ShellPageIcon then W.ShellPageIcon(win, "search", gameIconOf("search")) end
	if W.ShellInfoPicture then W.ShellInfoPicture(win, gameIconOf("search")) end
	if W.ShellInfoPreview then W.ShellInfoPreview(win, nil) end
	renderSearch()
	renderFooter(nil)
end

function O.StepTab(delta)
	if not win then return end
	local list, at = {}, nil
	for _, p in ipairs(pageList) do
		if pageShown(p) then
			for _, t in ipairs(shownTabs(p)) do
				list[#list + 1] = { p.key, t.name }
				if p == current and t == currentTab then at = #list end
			end
		end
	end
	local to = list[(at or 0) + delta]
	if to then O.Select(to[1], to[2]) end
end

local function build()
	win = W.Shell("NolvusOptions", {
		rail = true, title = GUIDE, scalePath = "ui.menuScale", searchPlaceholder = L["Search settings"], info = true,
		onSearch = function(text)
			if (text or "") == query then return end
			O.SetQuery(text)
		end,
	})
	O.frame = win
	win.psOnLayout = function()
		if not (win and win:IsShown()) then return end
		if query ~= "" then
			renderSearch()
			return
		end
		local view = O.view
		if view and view:IsShown() and view.Refresh then
			local h = view.Refresh()
			view:SetHeight(h)
			W.ShellBody(win, h)
		end
	end
	if W.ShellResize then
		W.ShellResize(win, { widthKey = "ui.pickerW", heightKey = "ui.pickerH", minW = 900, minH = 540 })
	end
	UI.Report.SidebarLink(win)
	UI.Thanks.HeaderLink(win)
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(win, {
			initial = function(rows)
				for i, w in ipairs(rows) do if ns.Gamepad.Within(w, win.Body) then return i end end
			end,
			prevTab = function() O.StepTab(-1) end,
			nextTab = function() O.StepTab(1) end,
		})
	end
end

local function renderRail()
	paintNav(current and current.key)
end

-- the categories along the top (UI/Picker.lua lists them: Guides, Tools, Create, then the settings groups)
function UI.BandTabs()
	local P = UI.Picker
	if P and P.Categories then return P.Categories() end
	return O.Categories()
end

-- the bar under the list: always there, in the same place on every page
function UI.DockItems()
	return {
		{ key = "Options", label = L["Options"], icon = "sliders", tip = L["Options"], onClick = function()
			local p = O.page
			UI.ShowOptions(p and p.key or (pageList[1] and pageList[1].key))
		end },
	}
end

local shownSkin
Theme.OnChanged(function()
	local skin = Theme.SkinKey()
	if skin == shownSkin then return end
	shownSkin = skin
	if not (win and win:IsShown()) then return end
	if query ~= "" then
		paintNav(nil)
		renderSearch()
		return
	end
	if current then O.Select(current.key, currentTab and currentTab.name) end
end)

function UI.ShowOptions(section)
	local alias = section and ALIASES[section]
	if alias and alias[1] == "tracker" and UI.ShowTrackerSettings then return UI.ShowTrackerSettings() end
	if not win then build() end
	local hub = UI.Picker and UI.Picker.frame
	if hub and hub:IsShown() then
		if not win:IsShown() then UI.Picker.TakePlace(win, hub) end
		W.psQuiet = true
		win:Show()
		hub:Hide()
	end
	renderRail()
	win:Show()
	W.psQuiet = nil
	local first = pageList[1]
	for _, p in ipairs(pageList) do if pageShown(p) then first = p; break end end
	O.Select(section or (current and pageShown(current) and current.key) or first.key)
end

W.OnFontChanged(function()
	if not (win and win:IsShown()) then return end
	renderRail()
	if query ~= "" then
		paintNav(nil)
		renderSearch()
		return
	end
	O.RefreshNav()
	local view = O.view
	if view and view:IsShown() and view.Refresh then
		local h = view.Refresh()
		view:SetHeight(h)
		W.ShellBody(win, h)
	end
end)

function O.Controls(key, tabName)
	local p = pageByKey(key)
	local out = {}
	if not p or not p.views then return out end
	for name, view in pairs(p.views) do
		if not tabName or name == tabName then
			for c, w in pairs(view.cache) do
				if c.key then out[c.key] = w else out[labelOf(c) or c] = w end
			end
		end
	end
	return out
end

function O.Pages()
	local out = {}
	for _, p in ipairs(pageList) do
		if pageShown(p) then
			local tabs = {}
			for j, t in ipairs(shownTabs(p)) do tabs[j] = t.name end
			out[#out + 1] = { name = p.name, key = p.key, builtin = p.builtin and true or false, tabs = tabs }
		end
	end
	return out
end

W.OnOptionsRegistered(function(spec) add(spec, false) end)

local function registerSettingsCategory()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
	local canvas = CreateFrame("Frame")
	canvas:Hide()
	local emblem = W.Tex(canvas, "ARTWORK", "emblem", "accent")
	emblem:SetSize(48, 48)
	emblem:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16 - 7, -16)
	local word = W.Tex(canvas, "ARTWORK", "wordmark", "text")
	word:SetSize(256, 32)
	word:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66 - 3, -14)
	local tag = W.Text(canvas, "note", "textDim")
	tag:SetText(L["A community project"])
	tag:SetPoint("TOPLEFT", canvas, "TOPLEFT", 66, -48)
	local stage = W.Chip(canvas)
	stage:SetPoint("LEFT", tag, "RIGHT", 8, 0)
	W.SetStageChip(stage)
	local sub = W.Text(canvas, "note", "textDim")
	sub:SetText(L["Leveling guides for World of Warcraft: Forever."])
	sub:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16, -80)
	local open = W.Button(canvas, L["Open Nolvus Guides settings"], function()
		local panel = SettingsPanel
		if panel and panel.IsShown and panel:IsShown() and HideUIPanel then
			if ns.GamepadUI() then
				ns.Print(L["Close the game menu to see Nolvus Guides' settings."])
			elseif InCombatLockdown and InCombatLockdown() then
				ns.Print(L["Close the game menu to see Nolvus Guides' settings (it cannot be closed for you in combat)."])
			else
				HideUIPanel(panel)
			end
		end
		UI.ShowOptions()
	end, { primary = true })
	open:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -16)
	local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, "Nolvus Guides")
	if ok and category then
		pcall(Settings.RegisterAddOnCategory, category)
		UI.settingsCategory = category
	end
end

ns.OnInit(registerSettingsCategory)
