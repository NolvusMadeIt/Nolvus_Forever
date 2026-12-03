


























local ADDON, ns = (...), NolvusQuests
local UI, Theme, W, Anim = ns.UI, ns.Theme, ns.Widgets, ns.Anim
local L = ns.L
local max = math.max

local WN = {}
UI.WhatsNew = WN

local function cmd(text)
	return "|c" .. Theme.Hex("text") .. text .. "|r"
end



local function zone(id, english)
	return ns.Compat.GetMapName(id) or english
end





local NOTES = {
	{
		version = "0.4.4",
		notes = {
			{ glyph = "icon-craft", color = "accent", head = L["Profession guides rebuilt"], text = function()
				return L["21 guides, 7 of them pairs: simple steps, pick how to get each material, a shopping list, specialisations."]
			end },
			{ glyph = "prof-mining", color = "accent", head = L["Where to gather"], setting = "nav.gatherNodes", text = function()
				return L["Spawn points on your map and minimap; the arrow leads into areas safe at your level, or to the water's edge."]
			end },
			{ glyph = "icon-freemode", color = "accent", head = L["Free mode"], text = function()
				return L["Take any quests and Nolvus orders them and leads you. Type %s; turn it off to go back to your guide."]:format(cmd("/nolvusquests free"))
			end },
			{ glyph = "icon-dungeon", color = "accent", head = L["Dungeons, inside and out"], text = function()
				return L["Inside, a tracker shows what your quests need and which boss drops it; pick-up guides lead the work outside."]
			end },
			{ glyph = "icon-achieve", color = "accent", head = L["Dungeon Set 2"], text = function()
				return L["A Tier 0.5 guide for every class on both sides, in your class quests: what to buy, where each part drops."]
			end },
			{ glyph = "icon-hearth", color = "accent", head = L["Quicker ways there"], text = function()
				return L["The route takes your Hearthstone or class teleport, one click to cast; flight paths kept per character."]
			end },
			{ glyph = "bolt", color = "accent", head = L["Smoother play"], text = function()
				return L["Switching guide tabs takes about half the time; the minimap route line rests while you stand still."]
			end },
			{ glyph = "eye", color = "accent", head = L["Hide quest log notices"], setting = "guideWindow.questLogNotices", text = function()
				return L["Turn off the \"quests aren't part of your route\" line and the guide window's other quest log notices."]
			end },
			{ glyph = "check", color = "success", head = L["Fixes from your reports"], text = function()
				return L["Steps, floors, cave mouths and flights fixed. Found something off? Type %s."]:format(cmd("/nolvusquests report"))
			end },
		},
	},
	{
		version = "0.4.3",
		notes = {
			{ glyph = "dart", color = "accent", head = L["A smarter arrow"], text = function()
				return L["Walks that follow your own trail, boats and lifts it understands, flights it remembers, enemy towns it goes round."]
			end },
			{ glyph = "guides", color = "accent", head = L["Guides named for their zones"], text = function()
				return L["Titles name the zones you quest in, in walking order. Camping 101 is in for every start-zone profession."]
			end },
			{ glyph = "icon-group", color = "accent", head = L["Escorts are your choice"], text = function()
				return L["Do it or Skip it, with how long other players' runs take and how often they fail."]
			end },
			{ glyph = "window", color = "accent", head = L["Windows your way"], text = function()
				return L["Atlas or Standard layout; Settings and Guides have their own scale; switches for chat messages and the XP line."]
			end },
			{ glyph = "key", color = "accent", head = L["Attunements"], text = function()
				return L["Every attunement and key for your faction in the guide menu, with a progress bar and %s."]:format(L["Guide me"])
			end },
			{ glyph = "icon-talk", color = "accent", head = L["Nolvus in your language"], text = function()
				return L["Settings > General > Language shows Nolvus in another language than the game's."]
			end },
			{ glyph = "reload", color = "accent", head = L["Fewer folders"], text = function()
				return L["Quit the game fully and start it again: Nolvus is 22 folders now, not 45."]
			end },
			{ glyph = "check", color = "success", head = L["Fixes from your reports"], text = function()
				return L["Steps fixed in dozens of zones. Found something off? Type %s."]:format(cmd("/nolvusquests report"))
			end },
		},
	},
	{
		version = "0.4.0",
		notes = {
			{ glyph = "icon-forever", color = "accent", head = L["Two new zones in your route"], text = function()
				return L["%s and %s are now part of the 1 to 60 route, for both factions."]:format(zone(2548, "Riverglades"), zone(2652, "Shen'dralas"))
			end },
			{ glyph = "guides", color = "accent", head = L["Safer, smoother routes"], text = function()
				return L["Every zone reviewed: less walking back, less grinding, fewer mobs well above your level."]
			end },
			{ glyph = "icon-dungeon", color = "accent", head = L["A dungeon instead of a grind"], text = function()
				return L["Grind steps suggest a dungeon that fits you now, with the game's own level ranges."]
			end },
			{ glyph = "icon-turnin", color = "accent", head = L["Finished quests stay found"], text = function()
				return L["Handed in where the route passes their NPC; when a guide ends, it says what carries on."]
			end },
			{ glyph = "sliders", color = "accent", head = L["A new settings window"], text = function()
				return L["Live previews, search that answers questions, Undo, and a short %s for new characters."]:format(L["Install"])
			end },
			{ glyph = "palette", color = "accent", head = L["New and rebuilt skins"], setting = "ui.skin", text = function()
				return L["Nine new skins; %s, %s, %s and %s rebuilt, arrow and all."]:format(L["WoW Forever"], L["Blizzard"], L["Classic"], L["Hearth"])
			end },
			{ glyph = "qol-target", color = "accent", head = L["A target list"], setting = "qol.targetRows", text = function()
				return L["The target button lists the step's mobs and what they drop; click one to target it."]
			end },
			{ glyph = "icon-repair", color = "accent", head = L["Small helpers"], setting = "behavior.whileHereVendors", text = function()
				return L["Sell and repair reminders before you leave town; compact mode now has tabs."]
			end },
			{ glyph = "icon-talk", color = "accent", head = L["Fully translated"], text = function()
				return L["In 9 languages, now with German and Latin American Spanish guides. Thanks, translators!"]
			end },
			{ glyph = "check", color = "success", head = L["Fixes from your reports"], text = function()
				return L["Caves, cities, flights and more. Found something off? Type %s."]:format(cmd("/nolvusquests report"))
			end },
		},
	},
	{
		version = "0.3.7",
		notes = {
			{ glyph = "dart", color = "accent", head = L["A steadier arrow"], text = function()
				return L["Keeps up on slopes and ledges, takes the faster flight, and no turning back after you land."]
			end },
			{ glyph = "bolt", color = "accent", head = L["Smoother indoors"], text = function()
				return L["No more stutter in the Undercity, buildings and caves; less work in the background."]
			end },
			{ glyph = "reload", color = "accent", head = L["Update notice"], setting = "update.card", text = function()
				return L["At login, a card says when a newer Nolvus is out and how to update."]
			end },
			{ glyph = "icon-train", color = "accent", head = L["New spells"], setting = "qol.levelUpSpells", text = function()
				return L["A level-up card lists what to train; %s updates your bars."]:format(cmd(L["Upgrade"]))
			end },
			{ glyph = "icon-accept", color = "accent", head = L["Quest helpers"], setting = "qol.questLoot", text = function()
				return L["Loot that starts a quest glows on the quest item button; timed quests count down."]
			end },
			{ glyph = "emblem", color = "accent", head = L["Hide it all"], setting = "maps.minimapButton", text = function()
				return L["A click on the minimap button hides all of Nolvus; another brings it back."]
			end },
			{ glyph = "menu", color = "accent", head = L["Browse all steps"], text = function()
				return L["Click the step number to see every step of the guide (thanks TTik3r and aalejandrofer)."]
			end },
			{ glyph = "icon-craft", color = "accent", head = L["Profession guides"], text = function()
				return L["Rebuilt on Forever's trainers, and they start where your skill is."]
			end },
			{ glyph = "icon-talk", color = "accent", head = L["Fully translated"], text = function()
				return L["All of 0.3.7 in 9 languages, with thanks to our translators."]
			end },
			{ glyph = "check", color = "success", head = L["Fixes from your reports"], text = function()
				return L["Routes, trainers, dungeons and more. Found something off? Type %s."]:format(cmd("/nolvusquests report"))
			end },
		},
	},
	{
		version = "0.3.6",
		notes = {
			{ glyph = "guides", color = "accent", head = L["Every route reviewed"], text = function()
				return L["More quests and shorter grinds at 40-60, fewer walk-backs, no pointless travel steps."]
			end },
			{ glyph = "icon-turnin", color = "accent", head = L["Dynamic Questing saves trips"], text = function()
				return L["Hand in and pick up at NPCs on your way; auto-accept takes the next steps' quests."]
			end },
			{ glyph = "qol-target", color = "accent", head = L["The arrow finds your targets"], text = function()
				return L["Grinds go to the nearest spawns, past emptied camps; Target shows who, pings, marks."]
			end },
			{ glyph = "dart", color = "accent", head = L["Route lines your way"], text = function()
				return L["%s, %s or %s on map and minimap: set in Install or in Settings."]:format(L["Line"], L["Dots"], L["Sparkles"])
			end },
			{ glyph = "icon-forever", color = "accent", head = L["New in Forever"], text = function()
				return L["Quests only Forever has carry a small ∞ mark."]
			end },
			{ glyph = "window", color = "accent", head = L["Tabs and windows"], text = function()
				return L["Closed tabs reopen where you were; %s backing; floating button; Esc menu."]:format(L["Transparent"])
			end },
			{ glyph = "icon-dungeon", color = "accent", head = L["Groups and dungeons"], text = function()
				return L["%s in a party; Dungeons shows what fits your level, when more unlock."]:format(cmd(L["Sync to my guide"]))
			end },
			{ glyph = "icon-elite", color = "accent", head = L["Rares"], text = function()
				return L["Target and ping a rare right from its card."]
			end },
			{ glyph = "icon-talk", color = "accent", head = L["Fully translated"], text = function()
				return L["In 9 languages, with thanks to our translators."]
			end },
			{ glyph = "check", color = "success", head = L["Fixes from your reports"], text = function()
				return L["Gear spec, trainers, map spots and more. Found something off? Type %s."]:format(cmd("/nolvusquests report"))
			end },
		},
	},
}
WN.NOTES = NOTES
WN.LATEST = NOTES[1].version

local DELAY = 3
local MAX_H = 440
local NOTES_WITH_SECTION = 200
local SITE = "nolvusquests.guide"

local F
local pending
local hookedRC
local section
local kept

local function LC() return UI.LayoutCard end


local function seen()
	local lc = LC()
	return ns.DB().whatsNewSeen == WN.LATEST and not (lc and lc.Due())
end

local function inCinematic()
	return (InCinematic and InCinematic()) or (IsInCinematicScene and IsInCinematicScene()) or false
end

local function welcomeBusy()
	local Wel = UI.Welcome
	return Wel and Wel.Busy and Wel.Busy() or false
end

local function routeChoiceUp()
	local RC = UI.RouteChoice
	return RC and RC.IsShown and RC.IsShown() or false
end

local function close()
	if F then F:Hide() end
end


local function keep()
	kept = true
	close()
end


local function openGuideList()
	keep()
	UI.ShowPicker()
	if UI.Picker and UI.Picker.SetView then UI.Picker.SetView("home") end
end

local function build()
	local K = UI.Welcome.Kit
	F = CreateFrame("Frame", "NolvusQuestsWhatsNew", ns.UIParent)
	F:SetFrameStrata("DIALOG")
	F:SetToplevel(true)
	F:SetClampedToScreen(true)
	F:EnableMouse(true)
	F:SetMovable(true)
	F:SetWidth(K.WIDTH)
	F:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	F:Hide()
	Theme.Skin(F, "window")
	local function drag(frame)
		ns.DragWindow(frame, F)
	end
	drag(F)



	local h = CreateFrame("Frame", nil, F)
	h:SetWidth(K.INNER)
	Anim.Anchor(h, "TOPLEFT", F, "TOPLEFT", 1, -1)
	if h.SetClipsChildren then h:SetClipsChildren(true) end
	drag(h)
	h.Sky = CreateFrame("Frame", nil, h)
	h.Sky:SetAllPoints(h)
	h.Night = K.night(h, h.Sky, 160, { haze = 0.8, band = 0.6, bottom = "bg" })
	K.emblem(h.Sky, 40, K.SIDE_X, K.SIDE_Y, 120, 44)
	h.Title = K.para(h.Sky, "hero", "text", K.CHERO_TEXT_W, 2)
	F.Hero = h


	local sf = W.Scroll(F)
	F.Scroll = sf
	local p = sf.Child
	p:SetWidth(K.CW)
	F.Body = p
	p.Notes = {}


	F.Close = W.IconButton(F, "close", 28, L["Close"], close, 12)
	F.Close:SetPoint("TOPRIGHT", F, "TOPRIGHT", -12, -12)
	F.Close:SetFrameLevel(F:GetFrameLevel() + 40)
	W.FrameClose(F, F.Close)


	local foot = CreateFrame("Frame", nil, F)
	foot:SetPoint("BOTTOMLEFT", F, "BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", F, "BOTTOMRIGHT", -1, 1)
	foot:SetHeight(K.FOOT_H)
	foot:SetFrameLevel(F:GetFrameLevel() + 30)
	W.Fill(foot, "footer")
	local rule = W.Divider(foot)
	rule:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
	rule:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
	F.Foot = foot
	F.Site = W.Text(foot, "note", "textMuted")
	F.Site:SetPoint("LEFT", foot, "LEFT", K.FOOT_PAD, 0)
	F.GotIt = W.Button(foot, L["Got it"], keep, { primary = true })
	F.GotIt:SetPoint("RIGHT", foot, "RIGHT", -K.FOOT_PAD, 0)
	F.GuideList = W.Button(foot, L["Open the guide list"], openGuideList)
	F.GuideList:SetPoint("RIGHT", F.GotIt, "LEFT", -8, 0)

	if W.Rim then F.Rim = W.Rim(F) end
	F:SetScript("OnShow", function(self)
		Anim.To(self, "alpha", 0, 1, Anim.BASE, "out")
		Anim.Anchor(h, "TOPLEFT", F, "TOPLEFT", 1, -1)
		Anim.To(h, "alpha", 0, 1, Anim.BASE, "out")
		Anim.To(h, "offset", -8, 0, Anim.BASE, "out")
	end)
	ns.CloseOnEscape("NolvusQuestsWhatsNew")



	F:HookScript("OnHide", function(self)
		if self:IsShown() then return end
		local lc = LC()
		if section and lc then lc.End(kept) end
		section, kept = nil, nil
		ns.Fire("WHATSNEW_CLOSED")
	end)
	WN.frame = F
	if ns.Gamepad and ns.Gamepad.Register then
		ns.Gamepad.Register(F, {
			initial = function(rows)
				for i, w in ipairs(rows) do if w == F.GotIt then return i end end
			end,
		})
	end
end





local function linkNote(p, n, key)
	n.psSetting = key
	if not key then
		if n.Hit then n.Hit:Hide() end
		if n.Chevron then n.Chevron:Hide() end
		n.Link = nil
		return
	end
	if not n.Hit then
		local b = CreateFrame("Button", nil, p)
		W.Hover(b)
		b:SetScript("OnClick", function()
			local k = n.psSetting
			close()
			if k and UI.ShowSetting then UI.ShowSetting(k) end
		end)
		b:SetScript("OnEnter", function(self)
			W.Color(n.Chevron, "text")
			W.Tooltip(self, "ANCHOR_TOP", n.Head:GetText(), { L["Click to open this setting."] })
		end)
		b:SetScript("OnLeave", function(self)
			W.Color(n.Chevron, "textMuted")
			W.HideTooltip(self)
		end)
		n.Hit = b
		n.Chevron = W.Tex(p, "ARTWORK", "chevron-right", "textMuted")
		n.Chevron:SetSize(9, 9)
	end
	n.Link = n.Chevron
end


local function render()
	local K = UI.Welcome.Kit
	local entry = NOTES[1]
	local h, p = F.Hero, F.Body
	h.Title:SetText(L["What's new in Nolvus %s"]:format(entry.version))
	K.place(h.Title, K.EDGE, 40)
	local heroH = max(112, 40 + h.Title:GetStringHeight() + 28)
	h:SetHeight(heroH)

	for _, n in pairs(p.Notes) do
		K.layNote(p, n, 0, false)
		if n.Hit then n.Hit:Hide() end
	end
	local y = 0
	for i, note in ipairs(entry.notes) do
		local n = p.Notes[i]
		if not n then
			n = K.noteRow(p, note.glyph, note.color, note.head)
			p.Notes[i] = n
		end
		n.Head:SetText(note.head)
		n.Text:SetText(note.text())
		linkNote(p, n, note.setting)
		local top = y
		y = K.layNote(p, n, y, true)
		if note.setting then
			n.Hit:ClearAllPoints()
			n.Hit:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -top)
			n.Hit:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -top)
			n.Hit:SetHeight(max(1, y - top))
			n.Hit:Show()
		end
	end
	local bodyH = max(1, y - 10)


	local lc = LC()
	local S = section and lc and lc.Section(F)
	local sectionH = S and (lc.LayoutSection(K.CW) + 8) or 0
	local fixed = 1 + heroH + K.BOTTOM + K.FOOT_H + 1
	local viewH = math.min(bodyH, S and NOTES_WITH_SECTION or (MAX_H - fixed))
	local sf = F.Scroll
	sf:ClearAllPoints()
	sf:SetPoint("TOPLEFT", F, "TOPLEFT", 1 + K.EDGE, -(1 + heroH))
	sf:SetPoint("TOPRIGHT", F, "TOPRIGHT", -1, -(1 + heroH))
	sf:SetHeight(viewH)
	W.SetScrollContent(sf, viewH < bodyH and y or bodyH, viewH)
	W.ScrollTo(sf, 0)
	if S then
		S:ClearAllPoints()
		S:SetPoint("TOPLEFT", F, "TOPLEFT", 1 + K.EDGE, -(1 + heroH + viewH + 8))
		S:Show()
	end
	W.SetButtonText(F.GotIt, S and L["Keep this"] or L["Got it"])
	F.Site:SetText(L["Full notes: %s"]:format(SITE))
	F:SetHeight(math.ceil(fixed + viewH + sectionH))
	if F.Rim and W.LayoutRim then W.LayoutRim(F) end
end


function WN.Relayout()
	if F and F:IsShown() then render() end
end

local try



local function afterRouteChoice()
	local RC = UI.RouteChoice
	if not hookedRC and RC and RC.frame then
		hookedRC = true
		RC.frame:HookScript("OnHide", function(self) if not self:IsShown() then try() end end)
	end
end



local function open(why)
	if ns.Compat.InCombat() or inCinematic() then
		pending = pending == "asked" and "asked" or why
		return
	end
	if why == "login" then
		if ns.Compat.IsInInstance() or welcomeBusy() then
			pending = "login"
			return
		end
		if routeChoiceUp() then
			pending = "login"
			afterRouteChoice()
			return
		end
	end
	pending = nil
	ns.DB().whatsNewSeen = WN.LATEST
	if not F then build() end


	if not F:IsShown() then
		local lc = LC()
		section, kept = lc ~= nil and lc.Offered(), nil
		if section then
			lc.Section(F)
			lc.Begin()
		end
	end
	render()
	F:Show()
	F:Raise()
end

function try()
	if pending == "asked" or (pending == "login" and not seen()) then open(pending) end
end

function WN.Show()
	open("asked")
end

function WN.Hide()
	pending = nil
	close()
end

function WN.IsShown()
	return F ~= nil and F:IsShown()
end


ns.OnInit(function()
	local db = ns.DB()
	if db.whatsNewSeen == nil and ns.IsNewAccount() then db.whatsNewSeen = WN.LATEST end
end)

ns.OnLogin(function()
	if seen() then return end
	pending = "login"
	if C_Timer and C_Timer.After then ns.After(DELAY, try) else try() end
end)

ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() try() end)
ns.RegisterEvent("CINEMATIC_STOP", function()
	if C_Timer and C_Timer.After then ns.After(1, try) else try() end
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
	if pending and C_Timer and C_Timer.After then ns.After(DELAY, try) end
end)
ns.On("WELCOME_CLOSED", function() try() end)
ns.On("SHOW_WHATSNEW", function() WN.Show() end)
Theme.OnChanged(function()
	if F and F:IsShown() then render() end
end)
