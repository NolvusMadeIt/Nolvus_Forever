local _, ns = ...
local UI, Theme, W = ns.UI, ns.Theme, ns.Widgets
local L = ns.L
local ipairs, max, floor = ipairs, math.max, math.floor

local WN = {}
UI.WhatsNew = WN

-- NEW tags: key -> the version it came in ("section:<key>" a list entry, "page:<key>" a settings page,
-- "opt:<setting>" one setting). Tagged while that version is installed, until the player opens it.
ns.NEW = ns.NEW or {}
for key, since in pairs({
	["page:whatsnew"] = "2.1.0",
	["page:thanks"] = "2.1.0",
	["page:appearance"] = "2.1.0",
	["opt:ui.menuScale"] = "2.1.0",
	["opt:maps.serviceRing"] = "2.1.2",
}) do ns.NEW[key] = since end

WN.NOTES = {
	{ version = "2.1.2", date = "2026-11-24",
		new = {
			"NPC service circles on the minimap and map can be turned on or off, resized, lightened, recoloured, switched between dashed and solid, and highlighted when you hover them, under Settings > Map > Rares & travel > NPC services. The default is the current white dashed circle.",
		},
	},
	{ version = "2.1.1", date = "2026-11-24",
		new = {
			"Guides, Tools, Create, Settings, Community and Help & news are buttons along the top. The left list shows only that category's pages. Options, What's New, Discord, and the version with Alpha sit in a fixed bar at the bottom.",
			"Nolvus Macros is in Create: pick spells, add conditions and sequences, preview the text, and save into a real macro slot.",
			"Bags & Looting, an XP bar, a new minimap, tooltips and chat, each under Quality of Life or Trackers, off by default.",
			"Pets & Mounts can be turned and zoomed. Dungeons and raids use map cards; the dungeon map can be dragged. Rares are split more evenly with markers and models. Characters use cards (duplicates removed) and open the character window. Events has list, stacked, compact, details and a calendar like the game's, plus a button that opens the real calendar to create an event.",
			"Built-in sources for most pets, mounts, and many items, recipes and tabards.",
		},
		fixed = {
			"A divider sits above Community Guides.",
		},
	},
	{ version = "2.1.0", date = "2026-11-24",
		new = {
			"One window for everything: guides, tools and every settings page share one list, in the game's own look built on FlareUI's window kit: rock and bronze, Friz Quadrata, the game's buttons, checkboxes and full-colour icons.",
			"NEW tags on anything new or changed. They clear once you have opened it.",
			"FlareUI's credits sit beside ours on the Contributors page, with its licence shipped in the addon.",
		},
		fixed = {
			"No more metal corner pieces on any window or on the guide window.",
			"Special thanks now sits under the menu scale in the header.",
		},
		heads = {
			"The older skins (Nolvus Guides, Halo, WoW Forever, Forever Classic) are retired; everyone gets the new look. The guide window keeps its look.",
		},
	},
	{ version = "2.0.10", date = "2026-11-23",
		new = {
			"Two new themes: Forever Classic, drawn like the game's own backpack and quest tracker on light parchment, and Nolvus Citadel, a stone and bronze settings window with a side panel that explains each option. Pick them under Appearance, Windows, Skin.",
			"This What's New page, with the notes for every release.",
			"Left-clicking the minimap button opens the main window.",
			"NPC & Tips is its own window, with move and resize handles.",
			"A built-in Lua errors window for Nolvus errors. It can be moved and keeps the full details on the page.",
			"World data is now a module that loads only when it is needed.",
			"Quest, item and world data rebuilt from the Forever 1.60.1 game data. ForeverDB.net is credited in About.",
		},
		fixed = {
			"A layout error in the main window's header when it opened.",
			"The Lua errors window's delayed screenshot.",
		},
		heads = {
			"The world data collector is built in and on by default.",
		},
	},
	{ version = "2.0.9", date = "2026-11-23",
		new = {
			"An opt-in world data collector.",
			"Camp Tent side guides for each starting area.",
			"Models and icons for Forever's own pets and mounts.",
			"Official guide strings can be imported in-game.",
			"Main window: grouped sidebar, Options in the sidebar, resizing and a zone map.",
			"A Gear options page and official service icons.",
		},
		fixed = {
			"Every settings page opens from the Options sidebar again.",
			"Guide items without a usable name are named from the Codex.",
			"Leftover leveling goals corrected from open Forever data.",
			"The start item for The Ancient Leaf.",
		},
	},
	{ version = "2.0.8", date = "2026-11-22",
		new = {
			"Levels 1 to 20 are always free. The rest of the guides open with an unlock code.",
		},
	},
	{ version = "2.0.7", date = "2026-11-18",
		new = {
			"WoW Forever skin: a centred gold Nolvus Guides title bar on the guide window and the tracker.",
			"Options and the big windows use one clean game backdrop per skin, with a centred title and close button.",
		},
		fixed = {
			"The Community guides page no longer shows an empty header or gap.",
		},
	},
	{ version = "2.0.6", date = "2026-11-18",
		new = {
			"A soft gold glow and a short notice when an update is ready.",
			"The arrow shows a line to the quest turn-in.",
		},
		fixed = {
			"Credits list only real testers.",
		},
	},
	{ version = "2.0.5", date = "2026-11-18",
		new = {
			"Credits come from the Nolvus app: testers, and the five who use it most.",
			"A clearer update pulse, with a tooltip.",
			"NPC & Tips shows a large model you can turn, and can be detached, moved and resized.",
		},
		heads = {
			"The arrow and route dots go straight to the target. Real paths are off by default, and always off while you are dead.",
		},
	},
	{ version = "2.0.4", date = "2026-11-18",
		new = {
			"The Report window sends through the Nolvus app, with report types, screenshots and caught errors.",
			"Your faction's banner across the top of the windows, and the tracker windows share the tracker's background.",
			"An NPC & Tips window under the tracker.",
		},
		fixed = {
			"The Chen's Empty Keg step waits until the keg is in your bags.",
		},
	},
	{ version = "2.0.3", date = "2026-11-18",
		new = {
			"A Send feedback window.",
		},
		fixed = {
			"No more Imported label on guides, and the Group pill matches the others.",
		},
	},
	{ version = "2.0.2", date = "2026-11-18",
		new = {
			"Nolvus Guides Alpha for WoW Forever.",
			"Rares, Talents, Dungeons, Collections, Studio Writer and Professions are separate modules you can add or remove.",
			"The arrow aims straight at the objective when the way is clear, and route dots are straightened.",
		},
		heads = {
			"This is an Alpha test release. A step or waypoint may be wrong now and then; please report it so it can be fixed.",
		},
	},
}

local GOLD = "|cffffd100"
local BULLET = "\226\128\162  "
local PAD, GAP, SUB = 14, 12, 6

local function card(view, i)
	view.cards = view.cards or {}
	local c = view.cards[i]
	if c then return c end
	c = CreateFrame("Frame", nil, view)
	c.Title = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	c.Title:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, -PAD)
	c.Date = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	c.Date:SetPoint("BOTTOMLEFT", c.Title, "BOTTOMRIGHT", 10, 1)
	c.Lines = {}
	view.cards[i] = c
	return c
end

local function line(c, i, font)
	local fs = c.Lines[i]
	if not fs then
		fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		fs:SetJustifyH("LEFT")
		fs:SetJustifyV("TOP")
		fs:SetWordWrap(true)
		fs:SetSpacing(2)
		c.Lines[i] = fs
	end
	fs:SetFontObject(font)
	fs:Show()
	return fs
end

local function paintCard(c)
	local kit = Theme.Kit()
	if kit and Theme.KitThinBox then
		Theme.KitThinBox(c, "noteBox", nil, 0.05, 0.042, 0.032, 0.78, -1)
		Theme.KitHide(c, "noteFill")
		return
	end
	Theme.KitHide(c, "noteBox")
	local k = c.psFill
	if not k then
		k = c:CreateTexture(nil, "BACKGROUND")
		k:SetAllPoints(c)
		k:SetTexture(Theme.Media("white"))
		c.psFill = k
	end
	k:SetVertexColor(Theme.Wash("hover"))
	Theme.Border(c, Theme.Wash("border"))
end

local SECTIONS = { { "new", "New" }, { "fixed", "Fixed" }, { "heads", "Heads up" } }

local function layoutCard(c, note, width)
	c:SetWidth(width)
	c.Title:SetText(GOLD .. L["Version"] .. " " .. note.version .. "|r")
	c.Date:SetText(note.date or "")
	c.Date:SetTextColor(0.64, 0.6, 0.54, 1)
	local y = PAD + max(18, c.Title:GetStringHeight()) + 10
	local n = 0
	for _, sec in ipairs(SECTIONS) do
		local list = note[sec[1]]
		if list and #list > 0 then
			n = n + 1
			local head = line(c, n, GameFontNormal)
			head:SetText(L[sec[2]])
			head:SetTextColor(1, 0.82, 0, 1)
			head:ClearAllPoints()
			head:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, -y)
			head:SetWidth(width - PAD * 2)
			y = y + head:GetStringHeight() + SUB
			for _, text in ipairs(list) do
				n = n + 1
				local fs = line(c, n, GameFontHighlight)
				fs:SetText(BULLET .. text)
				fs:SetTextColor(0.93, 0.91, 0.87, 1)
				fs:ClearAllPoints()
				fs:SetPoint("TOPLEFT", c, "TOPLEFT", PAD + 6, -y)
				fs:SetWidth(width - PAD * 2 - 6)
				y = y + fs:GetStringHeight() + 4
			end
			y = y + SUB
		end
	end
	for i = n + 1, #c.Lines do c.Lines[i]:Hide() end
	local h = floor(y + PAD - SUB + 0.5)
	c:SetHeight(h)
	paintCard(c)
	return h
end

local function loginGet() return not ns.Get("ui.whatsNewLogin") end
local function loginSet(v)
	if v == nil then ns.Set("ui.whatsNewLogin", nil) else ns.Set("ui.whatsNewLogin", not v) end
end

function WN.Build(view)
	local SH = W.SHELL
	view.Login = W.Toggle(view, L["Don't Show on Login"], nil, nil, nil, { get = loginGet, set = loginSet })
	view.Note = view:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	view.Note:SetJustifyH("LEFT")
	view.Note:SetWordWrap(true)
	view.Note:SetText(L["After an update, this page opens once while Nolvus Citadel is your theme."])
	view.Note:SetTextColor(0.64, 0.6, 0.54, 1)
	view.Refresh = function()
		local win = UI.Options and UI.Options.frame
		local width = (win and win.BodyWidth) or 600
		local y = 12
		for i, note in ipairs(WN.NOTES) do
			local c = card(view, i)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -y)
			c:Show()
			y = y + layoutCard(c, note, width) + GAP
		end
		view.Login:ClearAllPoints()
		view.Login:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad, -(y + 4))
		view.Login:Show()
		if view.Login.Refresh then view.Login:Refresh() end
		y = y + 4 + W.LayoutRow(view.Login, width)
		view.Note:ClearAllPoints()
		view.Note:SetPoint("TOPLEFT", view, "TOPLEFT", SH.pad + 12, -y)
		view.Note:SetWidth(width - 12)
		y = y + view.Note:GetStringHeight() + 4
		return y + 24
	end
end

function WN.Due()
	if not ns.Get("ui.whatsNewLogin") then return false end
	if Theme.SkinKey() ~= "citadel" then return false end
	return ns.Get("ui.whatsNewSeen") ~= tostring(ns.version or "")
end

local function onLogin()
	ns.After(4, function()
		if not WN.Due() then return end
		if InCombatLockdown and InCombatLockdown() then return end
		ns.Set("ui.whatsNewSeen", tostring(ns.version or ""))
		if UI.ShowOptions then UI.ShowOptions("whatsnew") end
	end)
end

ns.OnLogin(onLogin)
