local ADDON, ns = ...
local L = ns.L
local QoL = ns.QoL

if not ns.RegisterOptions then return end

local QUESTING, QOL = L["Questing"], L["Quality of Life"]
local Flare = QoL.Flare

local function register(page, tab, section, controls)
	local ok, err = ns.RegisterOptions({ page = page, tab = tab, section = section, controls = controls })
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function help(key, text)
	local by = QoL.CoveredBy(key)
	if not by then return text end
	return text .. " " .. string.format(L["Off by default: %s does this too."], (by:gsub("^EllesmereUI", "EllesmereUI ")))
end

local function repairOff() return not QoL.On("autoRepair") end
local function markOff() return not QoL.On("markTarget") end

local function markChoices()
	local list = {}
	for i = 1, 8 do
		list[i] = { value = tostring(i), label = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i .. ":0|t " .. (_G["RAID_TARGET_" .. i] or i) }
	end
	list[9] = { value = "cycle", label = L["A new one each press"] }
	return list
end

local C = {}
function C.autoAccept()
	return { kind = "toggle", key = "behavior.autoAccept", label = L["Auto Accept Quests"], help = Flare.Help(L["New quests are accepted when you talk to the NPC. Grey, repeatable and daily quests wait for you."] .. " " .. L["Hold Shift as you talk to the NPC to read the quest first."]),
		search = "auto accept, auto quest, accept quests automatically, autoaccept, pick up quests" }
end
function C.autoTurnin()
	return { kind = "toggle", key = "behavior.autoTurnin", label = L["Auto Turn-In Quests"], help = Flare.Help(L["Finished quests are turned in when you talk to the NPC. Some always wait for you: repeatable and daily quests, a reward to choose, a gold cost, or battleground marks to hand in."] .. " " .. L["Hold Shift as you talk to the NPC to turn it in yourself."]),
		search = "auto turn in, auto complete, hand in quests automatically, turnin, autoturnin, complete quests" }
end
function C.instantQuestText()
	return { kind = "toggle", key = "qol.instantQuestText", label = L["Instant quest text"],
		help = L["Shows quest text at once instead of fading it in (Forever's own option)."], search = "quest text speed, fast text, scroll, fade, dialog",
		disabled = function() return not (QoL.Toggles and QoL.Toggles.InstantTextSupported()) end }
end
function C.skipGossip()
	return { kind = "toggle", key = "qol.skipGossip", label = L["Skip Gossip"],
		help = help("skipGossip", Flare.Help(L["Bankers, vendors, trainers, innkeepers and flight masters open their window at once when they have nothing else to say."] .. " " .. L["Hold Shift to talk normally. It never skips in dungeons or raids."])),
		search = "gossip, dialog, dialogue, chat options, skip talk, npc talk, auto gossip" }
end
function C.fastLoot()
	return { kind = "toggle", key = "qol.fastLoot", label = L["Faster Auto Loot"],
		help = help("fastLoot", Flare.Help(L["Loots everything at once, without the loot window."])), search = "autoloot, fast loot, quick loot, instant loot, looting" }
end
function C.hideErrors()
	return { kind = "toggle", key = "qol.hideErrors", label = L["Error Messages"],
		help = help("hideErrors", Flare.Help(L["Hides the red error text, like \"Not enough rage\"."] .. " " .. L["Bags full, not enough money and quest log full still show."])),
		search = "error messages, red text, ui errors, spam, mana, energy, rage, range" }
end
function C.rewardAutoPick()
	return { kind = "toggle", key = "qol.rewardAutoPick", label = L["Take the best reward"],
		help = L["Chooses that reward for you when you complete the quest. Hold Shift to choose yourself."], search = "auto pick reward, choose reward, quest reward, best item" }
end
function C.rewardEquip()
	return { kind = "toggle", key = "qol.rewardEquip", label = L["Wear reward upgrades"],
		help = L["Puts on what a turn-in gives when it is an upgrade for your spec (with Gear advice on), once it reaches your bags and you are out of combat. Hold Shift at the turn-in to skip."],
		search = "auto equip, equip upgrades, wear gear, put on" }
end
function C.hideQuestTracker()
	return { kind = "toggle", key = "qol.hideQuestTracker", label = L["Hide the game's quest tracker"],
		help = L["Hides the game's tracker on the right of the screen, with its quests, achievements and professions. Not with the gamepad interface."],
		search = "tracker, objectives, objective tracker, quest watch, watch frame" }
end
function C.itemButton()
	return { kind = "toggle", key = "qol.itemButton", label = L["Quest item button"],
		help = L["A button for the current step's quest item, with count, cooldown and range. Bind it under Key Bindings > AddOns."],
		search = "use item, quest item, keybind, hotkey, item bar" }
end
function C.stepInteract()
	return { kind = "toggle", key = "qol.stepInteract", label = L["Step key talks and loots"],
		help = L["Once the step key has targeted the step's NPC, the next press talks to it; on the corpse of the step's mob, it loots; in the step's quest window, it accepts or completes. Only out of combat, and only on the step the guide is at."],
		search = "interact, interact key, talk, loot, one button, keybind, hotkey" }
end
function C.hearthButton()
	return { kind = "toggle", key = "qol.hearthButton", label = L["Hearthstone button"],
		help = L["Shows your Hearthstone while the guide says to hearth. Bindable."], search = "hearth, hearthstone, keybind, hotkey" }
end

register(QUESTING, L["Buttons"], L["Action buttons"], {
	C.itemButton(),
	{ kind = "toggle", key = "qol.bagGlow", label = L["Highlight the step's item in your bags"],
		help = L["The item the current step uses, or a quest item it collects, glows in your bags (and in Baganator). An item a later step needs gets a lock, so you don't sell it."],
		search = "bags, glow, quest item, inventory" },
	{ kind = "toggle", key = "qol.targetButton", label = L["Target button"],
		help = L["Targets the current step's mobs by name; each click moves to the next name. Bindable."], search = "target macro, find mob, keybind, hotkey" },
	{ kind = "toggle", key = "qol.guideNameTarget", label = L["Click objectives to target"],
		help = L["Clicking an objective row or NPC heading also targets its NPC outside combat, using the same marking settings as the Target button. This replaces your current target; a failed search clears it."] },
	{ kind = "toggle", key = "qol.rareButton", label = L["Rare button"],
		help = L["Shows a button that targets a rare Nolvus Guides spotted nearby, until it dies or is out of sight. Bindable."], search = "rare elite, target rare, keybind" },
	C.hearthButton(),
	{ kind = "toggle", key = "qol.markTarget", label = L["Mark what they target"],
		help = L["The target button and the step key put a raid icon on the mob and the NPC they target; out of combat, a press that finds neither clears your target. Your party sees the icons; in a raid only the leader and assistants can set them."],
		search = "raid marker, raid icon, skull, star, mark target" },
	{ kind = "dropdown", key = "qol.markMob", label = L["Icon on mobs"], choices = markChoices, disabled = markOff,
		help = L["A new one each press skips the NPCs' icon and leaves a mob that has one as it is."], search = "raid marker, raid icon, skull" },
	{ kind = "dropdown", key = "qol.markNpc", label = L["Icon on NPCs"], choices = markChoices, disabled = markOff,
		help = L["A new one each press, so the last few NPCs keep theirs. Every press counts, even one that marks nothing."], search = "raid marker, raid icon, star" },
	C.stepInteract(),
	{ kind = "slider", key = "qol.buttonScale", label = L["Button size"], min = 0.6, max = 1.6, step = 0.05, format = function(v) return math.floor(v * 100 + 0.5) .. "%" end,
		help = L["Scale of the quest item, Hearthstone, target and rare buttons. Drag one to move them all."], search = "scale, bigger, smaller, button scale" },
	{ kind = "dropdown", key = "qol.buttonTextSide", label = L["Target name position"], help = L["Where the target's name shows around the target button: right, left, above or below."],
		choices = { { value = "right", label = L["Right"] }, { value = "left", label = L["Left"] }, { value = "above", label = L["Above"] }, { value = "below", label = L["Below"] } } },
	{ kind = "button", icon = "reset", button = L["Reset"], label = L["Reset button positions"], help = L["Put the buttons back in their default spot."],
		search = "move buttons, button position", onClick = function() if QoL.Buttons then QoL.Buttons.ResetPositions() end end },
})

register(QUESTING, L["Rewards & gear"], L["Quest rewards"], {
	{ kind = "toggle", key = "qol.rewardHighlight", label = L["Mark quest rewards"],
		help = L["On the reward choices, a green arrow marks each upgrade for your spec (with Gear advice on), a thin frame in your accent colour the one to take, and a coin the one that sells for most."],
		search = "highlight reward, best reward, vendor price, upgrade" },
	C.rewardAutoPick(),
	C.rewardEquip(),
})

register(QUESTING, L["Rewards & gear"], L["Loot and merchants"], {
	{ kind = "toggle", key = "qol.wearOffer", label = L["Offer gear upgrades"],
		help = L["When gear from a kill, a chest or a merchant is an upgrade for your spec (with Gear advice on), the guide window offers to put it on. Nothing goes on until you press Wear it; Not this one stops it asking about that item."],
		search = "equip upgrades, loot upgrade, wear gear" },
})

register(QUESTING, L["Quests"], L["Faster questing"], {
	C.autoAccept(),
	C.autoTurnin(),
	C.instantQuestText(),
	C.skipGossip(),
	{ kind = "toggle", key = "qol.stepGossip", label = L["Pick what the step asks for"],
		help = L["At the step's NPC, picks the chat option the guide names, or opens the goods or training the step needs. Only on the step the guide is at. Hold Shift to choose yourself."],
		search = "gossip, dialog, chat option, auto talk" },
	C.fastLoot(),
	C.hideErrors(),
})

register(QUESTING, L["Quests"], L["Tooltips and quest log"], {
	C.hideQuestTracker(),
	{ kind = "button", button = L["Show"], label = L["Clean up quest log"],
		help = L["Lists the quests in your log the route doesn't need: those it never hands in, and grey ones that give no XP any more. Each has an Abandon button that asks first. The guide window's menu has it too while there are any."],
		onClick = function() ns.Fire("SHOW_QUEST_ROOM") end },
})

register(QOL, L["Quests"], L["Faster questing"], { C.autoAccept(), C.autoTurnin(), C.instantQuestText(), C.skipGossip(), C.fastLoot() })
register(QOL, L["Quests"], L["Quest rewards"], { C.rewardAutoPick(), C.rewardEquip() })
register(QOL, L["Quests"], L["Action buttons"], { C.itemButton(), C.stepInteract() })
register(QOL, L["Quests"], L["Tooltips and quest log"], { C.hideQuestTracker() })

register(QOL, L["Travel"], L["Flight masters"], {
	{ kind = "toggle", key = "qol.flightAutoOpen", label = L["Open Flight Map at Once"],
		help = Flare.Help(L["Talking to a flight master opens the flight map at once, unless they have a quest for you."] .. " " .. L["Hold Shift to talk to them as usual."]), search = "flight, taxi, flight path, gryphon, wind rider, fly" },
	{ kind = "toggle", key = "qol.flightHighlight", label = L["Mark the route's destination"],
		help = L["Marks where the travel route flies next on the flight map. You still choose the flight."], search = "flight, taxi, flight path, highlight destination" },
	{ kind = "toggle", key = "qol.flightDestinations", label = L["Flight Destination List"],
		help = Flare.Help(L["A list beside the flight map. Search for a stop by name or zone, see its fare, and star the ones you use most."] .. " " .. L["Starred stops stay at the top of the list, for each character."] .. " " .. L["With Mark the route's destination on, the stop the guide flies to next is green and comes first."]),
		search = "flight list, destinations, search flight, favourite flight, taxi list" },
})

register(QOL, L["Travel"], L["Hearthstone"], {
	{ kind = "toggle", key = "qol.autoBind", label = L["Set your home at the guide's inn"],
		help = L["When the step sets your home and you talk to its innkeeper, binds your Hearthstone there. Never at another inn. Hold Shift to skip."],
		search = "hearth, hearthstone, bind, inn, innkeeper, home" },
	C.hearthButton(),
})

register(QOL, L["Travel"], L["Death"], {
	{ kind = "toggle", key = "qol.deathHelper", label = L["Corpse or Spirit Healer"],
		help = L["As a ghost, points the arrow at the faster way back: your corpse or the nearest Spirit Healer."], search = "death, die, dead, ghost, corpse run, graveyard, spirit healer" },
	{ kind = "toggle", key = "qol.breathWarning", label = L["Warn when out of breath"],
		help = L["Under water, a red edge round the screen, a sound and a taskbar flash with 10 seconds of breath left, and again at 4."], search = "breath, drowning, underwater, swim" },
	{ kind = "toggle", key = "qol.autoReleasePvP", label = L["Release in battlegrounds"],
		help = L["Releases your spirit at once when you die in a battleground, unless you can resurrect yourself or someone offers to. Hold Shift to stay."], search = "auto release, pvp, battleground, bg, release spirit" },
})

register(QOL, L["Social"], L["Requests"], {
	{ kind = "toggle", key = "qol.acceptSummon", label = L["Accept Summons"],
		help = Flare.Help(L["Summons are taken for you after 10 seconds. A small window says where to, so you can cancel or go at once."]), search = "summon, auto accept summon, warlock, meeting stone" },
	{ kind = "toggle", key = "qol.acceptResurrect", label = L["Accept Resurrections"],
		help = Flare.Help(L["Takes a resurrection from another player at once, so you don't have to click the pop-up."] .. " " .. L["Not while you or the caster is in a fight. Then you choose."]), search = "rez, res, resurrect, revive, auto accept" },
	{ kind = "toggle", key = "qol.acceptPartyFriends", label = L["Join friends' parties"],
		help = help("acceptPartyFriends", L["Accepts party invitations from friends, Battle.net friends and your guild, unless joining would leave a queue. Hold Shift to decide yourself."]),
		search = "invite, group, party, auto join, auto accept invite" },
})

register(QOL, L["Social"], L["Blocking"], {
	{ kind = "toggle", key = "qol.declinePartyStrangers", label = L["Decline other party invitations"],
		help = L["Declines party invitations from anyone who is not a friend or in your guild."], search = "invite, group, party, block, spam, auto decline" },
	{ kind = "toggle", key = "qol.declineGuildInvites", label = L["Decline guild invitations"],
		help = L["Declines guild invitations, except from friends."], search = "guild invite, block, spam, auto decline" },
	{ kind = "toggle", key = "qol.declineDuels", label = L["Decline duels"],
		help = L["Declines duel requests, except from friends and your guild."], search = "duel, block, spam, auto decline" },
})

register(QOL, L["Vendors"], L["Merchants"], {
	{ kind = "toggle", key = "qol.sellJunk", label = L["Auto Sell Junk"],
		help = help("sellJunk", Flare.Help(L["Sells your grey items when you open a vendor."] .. " " .. L["Hold Shift as you open the vendor to skip it."])),
		search = "bags, junk, sell grey, sell junk, autosell, vendor trash, poor items, vendor" },
	{ kind = "toggle", key = "qol.autoRepair", label = L["Auto Repair"],
		help = help("autoRepair", Flare.Help(L["Repairs your gear at vendors that can."])),
		search = "repair, auto repair, autorepair, durability, broken gear, vendor" },
	{ kind = "toggle", key = "qol.repairGuild", label = L["Repair with Guild Funds"], disabled = repairOff, child = true,
		help = help("repairGuild", L["Auto Repair uses your guild bank first, when your rank may and its daily limit covers it. Your own gold pays otherwise."]), search = "guild repair, repair" },
	{ kind = "toggle", key = "qol.buyGoals", label = L["Buy for the guide"],
		help = L["When the step asks you to buy something and the merchant sells it, buys what you still need after selling and repairing. Optional buys and anything over 50g are left to you. Hold Shift to skip."],
		search = "auto buy, purchase, shopping, vendor" },
})

local function restockSlider(kind, label, step, help)
	local R = QoL.Restock
	return { kind = "slider", label = label, min = 0, max = R.LIMITS[kind], step = step,
		format = function(v) return v > 0 and tostring(math.floor(v + 0.5)) or L["Off"] end,
		get = function() return R.Get(kind) end, set = function(v) R.Set(kind, v) end,
		disabled = function() return not QoL.On("restock") end, help = help }
end

if QoL.Restock then
	register(QOL, L["Vendors"], L["Restock"], {
		{ kind = "toggle", key = "qol.restock", label = L["Restock button"],
			help = L["At a merchant that sells what you are short of, a Restock button under its window buys up to the amounts below (this character's). Nothing is bought until you press it. Other items, such as reagents: /nolvus restock <item> <amount>."],
			search = "restock, food, water, drink, ammo, arrows, bullets, reagents, auto buy, vendor" },
		restockSlider("drink", L["Drinks"], 5, L["Keeps this many drinks in your bags. The merchant's best one for your level is bought."]),
		restockSlider("food", L["Food"], 5, L["Keeps this much food in your bags. The merchant's best one for your level is bought."]),
		restockSlider("ammo", L["Ammunition"], 100, L["Keeps this many arrows or shot for the bow, crossbow or gun you wear."]),
	})
end

register(QOL, L["Bags & Looting"], L["Bag space"], {
	{ kind = "toggle", key = "qol.bagSpace", label = L["Bag space"],
		help = L["When your bags are nearly full, a button shows the free slots and the cheapest junk in them, and while the step collects something the guide window says so too. Press twice to delete that junk: grey items, or common ones you marked as junk. Bindable."],
		search = "bags, full bags, free slots, inventory, delete junk, destroy" },
	{ kind = "slider", key = "qol.bagsLow", label = L["Nearly full at"], min = 0, max = 10, step = 1, disabled = function() return not QoL.On("bagSpace") end,
		format = function(v) return string.format(v == 1 and L["%d slot"] or L["%d slots"], math.floor(v + 0.5)) end,
		help = L["How many free slots or fewer count as nearly full."] },
	{ kind = "toggle", key = "qol.itemMarks", label = L["Junk and keep marks"],
		help = L["Ctrl+Alt-click an item in your bags to mark it as junk, again to keep it, and again to clear it. Bag space offers marked junk for deleting with the grey items; a kept item is never deleted, by Bag space or by Delete Junk When Full."],
		search = "bags, junk, mark junk, keep item, protect item, sell list" },
})

-- FlareUI modules (QoL/Flare*.lua)
register(QOL, L["Bags & Looting"], L["Looting"], {
	{ kind = "toggle", key = "qol.flareDeleteJunk", label = L["Delete Junk When Full"],
		help = Flare.Help(L["With your bags full, clicking an item in the loot window first deletes your cheapest grey item to make room."] .. " " .. L["Never an item a guide quest needs or one you marked to keep. The deleted item shows at the top of the screen."]),
		search = "delete junk, full bags, loot, destroy grey, make room" },
	{ kind = "toggle", key = "qol.skipLootConfirm", label = L["Skip Loot Confirmations"],
		help = Flare.Help(L["No \"will bind to you\" question when you:\n* Loot an item\n* Roll Need or Greed"]), search = "bind on pickup, loot confirm, roll, need, greed" },
	{ kind = "toggle", key = "qol.autoDelete", label = L["Auto Type \"delete\""],
		help = Flare.Help(L["Fills in DELETE when you destroy a valuable item."] .. " " .. L["You still press Yes yourself."]), search = "delete, destroy item, confirm" },
})
-- Bags & Looting (FlareUI's module: QoL/FlareBags.lua, FlareLootWindow.lua, FlareLootRolls.lua, FlareLootFeed.lua)
do
	local function bagsNS() return QoL.FlareNS and QoL.FlareNS.Bags end
	local function bagAddon()
		local B = bagsNS()
		return B and B.GetOtherBagAddon and B:GetOtherBagAddon() or nil
	end
	local function moduleOff() return not QoL.On("bagModule") end
	local function offOrAddon() return moduleOff() or bagAddon() ~= nil end
	local function notCombined()
		return offOrAddon() or not (GetCVarBool and GetCVarBool("combinedBags"))
	end
	local function rowsView()
		local v = ns.Get("qol.bagView")
		return v == "rows" or v == "rowsSets"
	end
	local function addonNote(text)
		local name = bagAddon()
		if name then return text .. " " .. string.format(L["%s is handling your bags: turn it off to use these options."], name) end
		return text
	end
	local function cols(n)
		local list = { { value = 0, label = L["Default"] } }
		for i = 6, 20 do list[#list + 1] = { value = i, label = tostring(i) } end
		return list
	end
	local qualities = {}
	for q = 0, 4 do qualities[#qualities + 1] = { value = q, label = q == 0 and L["All Items"] or _G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q) } end

	register(QOL, L["Bags & Looting"], L["Bag Window"], {
		{ kind = "toggle", key = "qol.bagModule", label = L["Bags & Looting"],
			help = Flare.Help(L["Your bags and what you loot."] .. " " .. L["Every option below starts off; with this off, Blizzard's bag and loot windows stay as they are."]),
			search = "bags, bag window, backpack, loot window, loot rolls, loot feed" },
		{ kind = "toggle", label = L["Combined Backpack"], child = true, disabled = offOrAddon,
			get = function() return GetCVarBool("combinedBags") and true or false end,
			set = function(on) if on == nil then on = false end SetCVar("combinedBags", on and 1 or 0) end,
			help = addonNote(L["All your bags in one window. The same as Blizzard's Use Combined Bags option."] .. " " .. L["The options below need it on."]),
			search = "combined bags, one bag, bag window, use combined bags" },
		{ kind = "dropdown", key = "qol.bagColumns", label = L["Columns"], choices = cols, child = true, disabled = notCombined,
			help = L["Slots per row in the combined backpack. Default keeps Blizzard's 10."] .. " " .. L["Needs Combined Backpack on."] },
		{ kind = "toggle", key = "qol.bagGaps", label = L["Gaps Between Bags"], child = true, disabled = notCombined,
			help = L["Each bag starts a new row in the combined backpack, with a gap above it."] .. " " .. L["Needs Combined Backpack on."] },
		{ kind = "toggle", key = "qol.bagButtons", label = L["Integrated Bag Buttons"], child = true, disabled = notCombined,
			help = L["Your bag slots down the side of the combined backpack:\n* Drag bags in and out\n* Point at one to highlight its items"] .. " " .. L["Needs Combined Backpack on."] },
		{ kind = "toggle", key = "qol.bagKeyring", label = L["Keyring in Backpack"], child = true, disabled = notCombined,
			help = L["Your keys sit at the bottom of the combined backpack instead of in a keyring window."] .. " " .. L["Needs Combined Backpack on. Shows once you've had a key."], search = "keys, keyring" },
		{ kind = "toggle", key = "qol.bagReagent", label = L["Crafting Bag in Backpack"], child = true, disabled = notCombined,
			help = L["Your crafting material bag sits at the bottom of the combined backpack instead of in its own window."] .. " " .. L["Needs Combined Backpack on."] },
		{ kind = "toggle", key = "qol.bagReverse", label = L["Reverse Bag Fill"], child = true, disabled = function() return notCombined() or rowsView() end,
			help = L["The backpack starts at the top left and fills left to right, downwards. Combine Empty Slots' slot comes last, at the bottom."] .. " " .. L["Not with Category Rows, whose headers sit above their sections."] },
		{ kind = "toggle", key = "qol.bagCombineEmpty", label = L["Combine Empty Slots"], child = true, disabled = notCombined,
			help = L["Your empty slots show as one, after your items, with the number of free slots on it."] .. " " .. L["Drop an item on it to put it in your bags."], search = "free slots, empty slots, hide empty slots, compact bags" },
		{ kind = "dropdown", key = "qol.bagView", label = L["Bag View"], child = true, disabled = offOrAddon,
			choices = { { value = "all", label = L["All Items"] }, { value = "filters", label = L["Category Filters"] },
				{ value = "rows", label = L["Category Rows"] }, { value = "rowsSets", label = L["Category Rows + Sets"] } },
			help = L["How your bags show your items:\n* Category Filters: buttons for Quest Items, Equipment, Materials and Consumables. Pick one and everything else dims\n* Category Rows: the combined backpack in sections: Quest Items, Equipment, Materials, Consumables, Junk and Other\n* Category Rows + Sets: a section for each of your equipment sets too, after Equipment"] .. " " .. L["Category Rows need the combined backpack. In a narrow backpack or separate bags, the filters sit in a drawer. Click the lit filter again, or right-click it, to clear it."],
			search = "categories, filter, sort items, equipment sets" },
	})
	register(QOL, L["Bags & Looting"], L["Item Slots"], {
		{ kind = "dropdown", key = "qol.bagSkinSlots", label = L["Skin Item Slots"], disabled = offOrAddon,
			choices = { { value = "off", label = L["Off"] }, { value = "thin", label = L["Thin Borders"] }, { value = "thick", label = L["Thick Borders"] } },
			get = function()
				if ns.Get("qol.bagSkinSlots") == false then return "off" end
				return ns.Get("qol.bagThickBorders") and "thick" or "thin"
			end,
			set = function(v)
				if v == nil then v = "thin" end
				ns.Set("qol.bagThickBorders", v == "thick")
				ns.Set("qol.bagSkinSlots", v ~= "off")
			end,
			help = L["A border round each bag slot:\n* Off: Blizzard's own slots, for example when another addon skins your bags\n* Thin Borders: a thin border\n* Thick Borders: a thicker frame"] },
		{ kind = "toggle", key = "qol.bagRarity", label = L["Colour by Rarity"], child = true,
			disabled = function() return offOrAddon() or ns.Get("qol.bagSkinSlots") == false end,
			help = L["The border in the item's quality colour."] .. " " .. L["Empty slots stay bronze, and every border is bronze with Colour by Rarity off."] },
		{ kind = "toggle", key = "qol.bagJunkIcon", label = L["Junk Coin"], disabled = offOrAddon,
			help = L["Grey items worth money show a coin all the time, not only at a vendor."] },
		{ kind = "toggle", key = "qol.bagItemLevel", label = L["Item Level"], disabled = moduleOff,
			help = L["In your bags, on the character sheet and in the inspect window, weapons and armour show their item level in the bottom left corner, in their quality colour. The inspect window also shows the player's average item level."] .. " " .. L["On the character sheet and in the inspect window it works with another bag addon too."],
			search = "ilvl, gear score, inspect item level, average item level" },
		{ kind = "toggle", key = "qol.bagUncollected", label = L["Uncollected Appearances"], disabled = offOrAddon,
			help = L["An eye in the top right corner marks gear whose appearance you haven't collected yet and can learn."], search = "transmog, appearance" },
		{ kind = "toggle", key = "qol.bagBoE", label = L["BoE Text"], disabled = offOrAddon,
			help = L["Items that bind when equipped show BoE in the top left corner, until they're bound."], search = "bind on equip, boe, soulbound" },
		{ kind = "toggle", key = "qol.bagPlainEmpty", label = L["Plain Empty Slots"], disabled = offOrAddon,
			help = L["Every empty slot in the combined backpack looks the same, instead of showing its bag's picture."] },
	})
	register(QOL, L["Bags & Looting"], L["Tweaks"], {
		{ kind = "toggle", key = "qol.bagWithCharacter", label = L["Open with Character Window"], disabled = moduleOff,
			help = L["Your bags open with the character window and close with it."] .. " " .. L["The bank and guild bank always open your bags."] },
		{ kind = "toggle", key = "qol.bagAutoSort", label = L["Sort Bags on Open"], disabled = offOrAddon,
			help = L["Tidies your bags each time you open them, as the broom button does. Bags set to Ignore This Bag are left alone."] .. " " .. L["Not in combat, and not at a vendor, mailbox, bank, auction house or in a trade."],
			search = "auto sort, clean up bags, tidy, sort bags" },
		{ kind = "toggle", key = "qol.bagAutoOpen", label = L["Auto Open Containers"], disabled = offOrAddon,
			help = L["Clams, loot bags and lockboxes you've unlocked open themselves when they land in your bags."] .. " " .. L["Not in combat, and not at a vendor, mailbox, bank, auction house or in a trade. A box that won't open is left alone."],
			search = "open clams, open containers, auto open, lockbox" },
	})
	register(QOL, L["Bags & Looting"], L["Bank Window"], {
		{ kind = "dropdown", key = "qol.bankColumns", label = L["Columns"], choices = cols, disabled = offOrAddon,
			help = addonNote(L["Slots per row in the bank. Default keeps Blizzard's 8."] .. " " .. L["The bank never gets narrower than Blizzard's. With fewer columns, the slots sit in the middle."]) },
		{ kind = "toggle", key = "qol.bankGaps", label = L["Gaps Between Bags"], disabled = offOrAddon,
			help = L["Each bank bag starts a new row in the bank, with a gap above it."] },
		{ kind = "toggle", key = "qol.bankTight", label = L["Tight Spacing"], disabled = offOrAddon,
			help = L["Bank slots sit close together, as in your backpack."] },
	})
	local function feedOff() return moduleOff() or not ns.Get("qol.lootFeed") end
	register(QOL, L["Bags & Looting"], L["Loot Windows"], {
		{ kind = "toggle", key = "qol.lootWindow", label = L["Loot Window"], disabled = moduleOff,
			help = L["A loot window replaces Blizzard's for corpses and chests:\n* How many of each item you already carry\n* The marks from your bags (item level, junk, BoE), as set under Item Slots\n* A looted item leaves a gap, so nothing moves under your mouse"] .. " " .. L["Move and scale it in Edit Mode (/nolvus move). With Blizzard's Loot Under Mouse on, it opens at your cursor. Not in the Gamepad UI."],
			search = "loot window, loot frame, corpse, chest" },
		{ kind = "toggle", key = "qol.lootWindowFreeSlots", label = L["Show Free Bag Slots"], child = true,
			disabled = function() return moduleOff() or not ns.Get("qol.lootWindow") end,
			help = L["How many bag slots you have free, at the bottom of the loot window. It turns red when your bags are full."], search = "free slots, bag space" },
		{ kind = "toggle", key = "qol.lootRolls", label = L["Loot Roll Window"], disabled = moduleOff,
			help = L["A loot roll window replaces Blizzard's roll frames:\n* Need, Greed and Pass for each item\n* Everyone's choice and roll as they come in\n* Who leads, then who won"] .. " " .. L["A roll you pass on leaves the window. The icon at the top opens Blizzard's loot history. Move and scale it in Edit Mode (/nolvus move); it can fade in combat there."] .. " " .. L["Turning it off takes effect after a reload. Not in the Gamepad UI."],
			search = "need, greed, pass, roll, group loot" },
	})
	register(QOL, L["Bags & Looting"], L["Loot Feed"], {
		{ kind = "dropdown", key = "qol.lootFeed", label = L["Loot Feed"], disabled = moduleOff,
			choices = { { value = "off", label = L["Off"] }, { value = "square", label = L["Square Icons"] }, { value = "round", label = L["Round Icons"] } },
			get = function()
				if not ns.Get("qol.lootFeed") then return "off" end
				return ns.Get("qol.lootFeedIcons") == "round" and "round" or "square"
			end,
			set = function(v)
				local on = v == "square" or v == "round"
				if on then ns.Set("qol.lootFeedIcons", v) end
				ns.Set("qol.lootFeed", on)
			end,
			help = L["What you loot floats up beside your cursor or a spot you choose, so you don't have to read the chat. Each icon has a border in the item's quality colour, square or round."],
			search = "loot feed, loot text, floating loot, money looted" },
		{ kind = "dropdown", key = "qol.lootFeedQuality", label = L["Minimum Quality"], choices = qualities, child = true, disabled = feedOff,
			help = L["Items below this quality are left out."] },
		{ kind = "toggle", key = "qol.lootFeedMoney", label = L["Show Money"], child = true, disabled = feedOff,
			help = L["Looted money shows too."] },
		{ kind = "toggle", key = "qol.lootFeedSkills", label = L["Show Skill-Ups"], child = true, disabled = feedOff,
			help = L["Skill gains show too, such as \"Mining 76\"."] },
		{ kind = "dropdown", key = "qol.lootFeedPosition", label = L["Position"], child = true, disabled = feedOff,
			choices = { { value = "cursor", label = L["At the Cursor"] }, { value = "placed", label = L["Where Placed"] } },
			help = L["Where the feed appears:\n* At the Cursor: beside the pointer, where you looted\n* Where Placed: where you put it in Edit Mode"] },
		{ kind = "dropdown", key = "qol.lootFeedAlign", label = L["Alignment"], child = true, disabled = feedOff,
			choices = { { value = "left", label = L["Left"] }, { value = "center", label = L["Centre"] }, { value = "right", label = L["Right"] } },
			help = L["How the lines line up:\n* Left: icon, then the text\n* Centre: icon and text centred (at the cursor: right above it)\n* Right: the text, then the icon, lined up on the right (at the cursor: to its left)"] },
		{ kind = "button", button = L["Edit Mode"], label = L["Move frames"], help = L["Opens Blizzard's Edit Mode, where the loot window, loot roll window and loot feed can be moved and scaled. Click one there for its settings."],
			search = "move, edit mode, position, scale", onClick = function() local F = QoL.FlareNS if F and F.LEM then F.LEM:Open() end end },
	})
end

-- Minimap (FlareUI's module: QoL/FlareMinimap.lua, FlareMinimapBag.lua, FlareMinimapEye.lua,
-- FlareMinimapVehicle.lua, FlareMinimapDurability.lua)
do
	local MAP = L["Map"]
	local function F() return QoL.FlareNS end
	local function mm() local f = F() return f and f.Minimap end
	local function off() return not QoL.On("mmEnabled") end
	local function round() return ns.Get("qol.mmStyle") == "round" end
	local function drawerOff() return off() or ns.Get("qol.mmDrawerStyle") == "disabled" end
	local BAR_TIP = L["Bags counts used and total slots. Durability is your most worn piece. Coords (Simple) drops the decimals: 45, 62 instead of 45.3, 62.1."]
	local function barChoices()
		local list = {}
		for _, c in ipairs({ { "none", L["None"] }, { "gold", L["Gold"] }, { "bags", L["Bags"] }, { "durability", L["Durability"] },
			{ "fps", L["FPS"] }, { "latency", L["Latency"] }, { "coords", L["Coords (Decimals)"] },
			{ "coordsSimple", L["Coords (Simple)"] }, { "xp", L["Experience"] } }) do
			list[#list + 1] = { value = c[1], label = c[2] }
		end
		return list
	end
	local function borderGet()
		if ns.Get("qol.mmSquareHeader") == "art" then return "header" end
		local v = ns.Get("qol.mmSquareBorder")
		return (v == "thick" or v == "thin") and v or "bronze"
	end
	local function borderSet(v)
		if v == nil then v = "bronze" end
		ns.Set("qol.mmSquareHeader", v == "header" and "art" or "headerless")
		if v ~= "header" then ns.Set("qol.mmSquareBorder", v) end
	end
	local function drawerGet()
		local v = ns.Get("qol.mmDrawerStyle")
		if v ~= "disabled" and v ~= "blizzard" then v = "sundial" end
		if v == "sundial" and ns.Get("qol.mmSundial") == false then v = "blizzard" end
		return v
	end
	local function drawerChoices()
		local list = { { value = "disabled", label = L["Off"] } }
		if ns.Get("qol.mmSundial") ~= false then list[#list + 1] = { value = "sundial", label = L["Sundial"] } end
		list[#list + 1] = { value = "blizzard", label = L["Blizzard"] }
		return list
	end

	register(QOL, MAP, L["Look"], {
		{ kind = "toggle", key = "qol.mmEnabled", label = L["Minimap"],
			help = Flare.Help(L["A square minimap in Forever's bronze, with an Info Bar, an addon button drawer and small icons on its edge."] .. " " .. L["Every option below needs it on. Turning it off takes effect after a reload."]),
			search = "minimap, square minimap, map border, drawer, addon buttons, info bar" },
		{ kind = "dropdown", key = "qol.mmStyle", label = L["Map Shape"], child = true, disabled = off,
			choices = { { value = "square", label = L["Square"] }, { value = "round", label = L["Round"] } },
			help = L["The minimap's shape. Changing it takes effect after a reload.\n* Square: a square minimap. Pick its frame under Border\n* Round: Forever's own round minimap"] },
		{ kind = "dropdown", key = "qol.mmSquareBorder", label = L["Border"], child = true,
			disabled = function() return off() or round() end, get = borderGet, set = borderSet,
			choices = { { value = "bronze", label = L["Bronze (Clean)"] }, { value = "header", label = L["Bronze (Header)"] },
				{ value = "thick", label = L["Thick"] }, { value = "thin", label = L["Thin"] } },
			help = L["The frame around the square minimap:\n* Bronze (Clean): Forever's heavy bronze, with the buttons and zone name on the map\n* Bronze (Header): Blizzard's metal frame, with the buttons and zone name in its title bar\n* Thick and Thin: a plain border, with the buttons and zone name on the map"] },
		{ kind = "button", button = L["Edit Mode"], label = L["Move frames"], disabled = off,
			help = L["The minimap moves and scales in Blizzard's Edit Mode, as before."],
			search = "move minimap, edit mode, minimap scale", onClick = function() local f = F() if f and f.LEM then f.LEM:Open() end end },
	})
	local bar = {}
	for _, side in ipairs({ { "Left", L["Left"], L["What the left side of the Info Bar shows."] },
		{ "Center", L["Centre"], L["What the middle of the Info Bar shows."] },
		{ "Right", L["Right"], L["What the right side of the Info Bar shows."] } }) do
		bar[#bar + 1] = { kind = "dropdown", key = "qol.mmBar" .. side[1], label = side[2], choices = barChoices,
			disabled = side[1] ~= "Center" and function() return off() or round() end or off,
			help = side[3] .. " " .. BAR_TIP, search = "info bar, gold, bags, durability, fps, latency, coords, experience" }
	end
	bar[#bar + 1] = { kind = "toggle", key = "qol.mmInfoBarBox", label = L["Show Box"], disabled = off,
		help = L["The plate behind the Info Bar's text. Off shows the text alone, straight on the map."] }
	bar[#bar + 1] = { kind = "toggle", key = "qol.mmInfoBarHover", label = L["Show on Mouseover"], disabled = off,
		help = L["The Info Bar shows only while you point at the minimap."] }
	bar[#bar + 1] = { kind = "toggle", key = "qol.mmInfoBarBelow", label = L["Below the Map"], disabled = off,
		help = L["The Info Bar sits under the minimap instead of over its bottom edge."] .. " " .. L["Over the map, the bar can hide the quest arrow when it points down."] }
	register(QOL, MAP, L["Info Bar"], bar)

	register(QOL, MAP, L["Tweaks"], {
		{ kind = "dropdown", key = "qol.mmAutoZoom", label = L["Auto Zoom Out"], disabled = off,
			choices = { { value = 0, label = L["Off"] }, { value = 5, label = L["5 Seconds"] }, { value = 10, label = L["10 Seconds"] }, { value = 30, label = L["30 Seconds"] } },
			help = L["Zooms the minimap back out a while after you zoom in."], search = "zoom, auto zoom, minimap zoom" },
		{ kind = "toggle", key = "qol.mmMicroMenu", label = L["Middle-Click Menu"], disabled = off,
			help = L["Middle-click the minimap for a menu of game panels: character, spellbook, talents, quest log and more."] .. " " .. L["Doesn't work in combat or in battlegrounds, where the game keeps the map's clicks."],
			search = "middle click, micro menu, panels" },
		{ kind = "toggle", key = "qol.mmClockStats", label = L["FPS/Latency on Clock"], disabled = off,
			help = L["Your framerate and latency in the clock's tooltip."], search = "fps, latency, ping, clock" },
	})

	register(QOL, MAP, L["Addon Buttons"], {
		{ kind = "dropdown", key = "qol.mmDrawerStyle", label = L["Drawer Style"], disabled = off, get = drawerGet,
			set = function(v) ns.Set("qol.mmDrawerStyle", v or "sundial") end, choices = drawerChoices,
			help = L["How you open the addon button drawer:\n* Off: no drawer. Addon buttons stay on the minimap\n* Sundial: click the day/night sundial\n* Blizzard: click the small addon button under the calendar. Its number is how many addons are in the drawer"] .. " " .. L["Off greys the other options in this section. Changes take effect after a reload."],
			search = "drawer, addon buttons, minimap buttons, button bag, sundial, compartment" },
		{ kind = "button", button = L["Choose"], label = L["Addons in the Drawer"], disabled = function() return drawerOff() or not (QoL.FlareNS and QoL.FlareNS.MinimapBag and QoL.FlareNS.MinimapBag.initialized) end,
			help = L["Which addons' minimap buttons go in the drawer. The others stay on the minimap's edge. None: every button stays on the edge."] .. "\n" .. L["* Drag buttons in the drawer to reorder them\n* Changes apply after a reload\n* New addons go in the drawer"],
			onClick = function() local f = F() if f and f.MinimapBag and f.MinimapBag.ShowChooser then f.MinimapBag.ShowChooser() end end },
		{ kind = "toggle", key = "qol.mmBagHover", label = L["Open on Mouseover"], disabled = drawerOff,
			help = L["The drawer opens while you point at the day/night badge and closes when you move away. Clicking still works."] },
		{ kind = "slider", key = "qol.mmBagButtonSize", label = L["Drawer Button Size"], min = 100, max = 150, step = 10, format = function(v) return math.floor(v + 0.5) .. "%" end, disabled = drawerOff,
			help = L["Makes the buttons in the drawer bigger. The drawer grows to fit them."] },
	})

	local function iconSet(key)
		return function(on)
			if on == nil then on = key == "mmSundial" end
			ns.Set("qol." .. key, on and true or false)
			-- Sundial off: a drawer opened from it opens from Blizzard's small addon button instead
			if key == "mmSundial" and not on and ns.Get("qol.mmDrawerStyle") == "sundial" then ns.Set("qol.mmDrawerStyle", "blizzard") end
		end
	end
	register(QOL, MAP, L["Minimap Icons"], {
		{ kind = "toggle", key = "qol.mmSundial", label = L["Sundial"], disabled = off, set = iconSet("mmSundial"), get = function() return ns.Get("qol.mmSundial") ~= false end,
			help = L["The day/night sundial at the bottom-left corner."] .. " " .. L["Changing it takes effect after a reload. Without it, a drawer that opened from the sundial opens from Blizzard's small addon button instead."] },
		{ kind = "toggle", key = "qol.mmFinderEye", label = L["Group Finder"], disabled = off,
			help = L["A small queue icon in place of Blizzard's large eye, while you're queued."], search = "queue, lfg, group finder, eye" },
		{ kind = "toggle", key = "qol.mmVehicleExit", label = L["Vehicle Exit"], disabled = off,
			help = L["Leaves a vehicle or ends a flight early, while you can."], search = "vehicle, leave vehicle, exit, flight" },
		{ kind = "toggle", key = "qol.mmDurability", label = L["Durability Warning"], disabled = off,
			help = L["Blizzard's durability figure as one icon, yellow or red when gear is about to break."], search = "durability, repair, armor, broken" },
		{ kind = "button", button = L["Reset"], label = L["Reset Minimap Icons"], disabled = off,
			help = L["Puts the sundial and the minimap's icons back in their usual spots, at their normal size."] .. " " .. L["Hold Shift and drag an icon to slide it along the minimap's edge; hold Ctrl and use the mouse wheel to resize it."],
			onClick = function() local m = mm() if m and m.ResetButtonMoves then m.ResetButtonMoves() end end },
	})
end

-- Tooltips (FlareUI's module: QoL/FlareTooltips.lua; Simplified Item Stats: QoL/FlareItemStats.lua)
do
	local TT = L["Tooltips"]
	local function off() return not QoL.On("ttEnabled") end
	local function TIP() local f = QoL.FlareNS return f and f.Tooltips end
	local function pct(lo, hi, step)
		return function(v) return math.floor(v * 100 + 0.5) .. "%" end
	end
	local SHOW = { { value = "never", label = L["Never"] }, { value = "always", label = L["Always"] }, { value = "combat", label = L["Hide in Combat"] } }
	local SHIFT = L["Hold Shift to see a hidden tooltip."]
	local function both(keys)
		return function() return ns.Get(keys[1]) end, function(v)
			for _, k in ipairs(keys) do ns.Set(k, v) end
		end
	end

	local hbGet = function()
		if ns.Get("qol.ttHideHealthBar") then return "off" end
		return ns.Get("qol.ttHealthBarPlace") == "inside" and "inside" or "below"
	end
	local hbSet = function(v)
		if v == nil then v = "off" end
		ns.Set("qol.ttHideHealthBar", v == "off")
		if v ~= "off" then ns.Set("qol.ttHealthBarPlace", v) end
	end
	register(QOL, TT, L["Look"], {
		{ kind = "toggle", key = "qol.ttEnabled", label = L["Tooltips"],
			help = Flare.Help(L["Tooltips in Forever's bronze: coloured borders, class-coloured names, a health bar, and where and when each kind shows."] .. " " .. L["Every option below needs it on. Turning it off takes effect after a reload."]),
			search = "tooltip, tooltips, tooltip border, tooltip scale, tooltip position, mouseover tooltip" },
		{ kind = "slider", key = "qol.ttScale", label = L["Scale"], min = 0.5, max = 1.5, step = 0.1, format = pct(), disabled = off,
			help = L["The size of every tooltip."] },
		{ kind = "slider", key = "qol.ttOpacity", label = L["Background Opacity"], min = 0, max = 1, step = 0.05, format = pct(), disabled = off,
			help = L["How dark the tooltips' background is."] },
		{ kind = "dropdown", key = "qol.ttHideHealthBar", label = L["Health Bar"], get = hbGet, set = hbSet, disabled = off,
			choices = { { value = "off", label = L["Off"] }, { value = "below", label = L["Below"] }, { value = "inside", label = L["Inside"] } },
			help = L["A health bar on unit tooltips:\n* Below: under the tooltip\n* Inside: at the tooltip's bottom, which grows to hold it"] .. " " .. L["Its border takes the tooltip's border colour."] },
	})

	local pos = {
		{ kind = "dropdown", key = "qol.ttCorner", label = L["Tooltip Corner"], disabled = off,
			choices = { { value = "auto", label = L["Automatic"] }, { value = "BOTTOMRIGHT", label = L["Bottom Right"] }, { value = "BOTTOMLEFT", label = L["Bottom Left"] },
				{ value = "TOPRIGHT", label = L["Top Right"] }, { value = "TOPLEFT", label = L["Top Left"] } },
			help = L["Which corner of the HUD Tooltip box the tooltip grows from. Automatic: Blizzard picks the nearest one, so the tooltip can switch sides when you move the box."] .. " " .. L["Only for tooltips in the HUD Tooltip box. Tooltips at your mouse use Offset X and Offset Y instead."],
			search = "anchor, tooltip position, hud tooltip, grow" },
	}
	for _, k in ipairs({ { "world", L["World"] }, { "frames", L["Unit Frames"] }, { "bars", L["Action/Data Bars"] },
		{ "auras", L["Buffs/Debuffs"] }, { "groupAuras", L["Party/Raid Auras"] }, { "other", L["Everything Else"] } }) do
		pos[#pos + 1] = { kind = "toggle", label = L["At the Cursor"] .. ": " .. k[2], disabled = off,
			get = function() local t = TIP() return t and t.Mouseover and t.Mouseover(k[1]) or false end,
			set = function(on) local t = TIP() if t and t.SetKindMouseover then t.SetKindMouseover(k[1], on and true or false) end end,
			help = L["Which tooltips appear at your mouse and follow it. The rest stay in Blizzard's spot, the HUD Tooltip box you move in Edit Mode."],
			search = "cursor, mouse, follow mouse, anchor, tooltip position" }
	end
	local function noCursor()
		if off() then return true end
		local t = TIP()
		if not (t and t.Mouseover) then return true end
		for _, kind in ipairs({ "world", "frames", "bars", "auras", "groupAuras", "other" }) do if t.Mouseover(kind) then return false end end
		return true
	end
	pos[#pos + 1] = { kind = "slider", key = "qol.ttCursorX", label = L["Offset X"], min = -50, max = 50, step = 2, format = "%d", disabled = noCursor,
		help = L["How far a mouseover tooltip sits from your mouse, left (-) or right (+), in pixels."] }
	pos[#pos + 1] = { kind = "slider", key = "qol.ttCursorY", label = L["Offset Y"], min = -50, max = 50, step = 2, format = "%d", disabled = noCursor,
		help = L["How far a mouseover tooltip sits from your mouse, down (-) or up (+), in pixels."] }
	register(QOL, TT, L["Position"], pos)

	local worldGet, worldSet = both({ "qol.ttVisWorldUnits", "qol.ttVisWorldObjects" })
	register(QOL, TT, L["Visibility"], {
		{ kind = "dropdown", key = "qol.ttVisWorldUnits", label = L["World"], choices = SHOW, get = worldGet, set = function(v) worldSet(v or "always") end, disabled = off,
			help = L["Units and objects in the world."] .. " " .. SHIFT },
		{ kind = "dropdown", key = "qol.ttVisFrameUnits", label = L["Unit Frames"], choices = SHOW, disabled = off,
			help = L["Your unit frames: you, your target, your party and more."] .. " " .. SHIFT },
		{ kind = "dropdown", key = "qol.ttVisActionBars", label = L["Action/Data Bars"], choices = SHOW, disabled = off,
			help = L["Action buttons and the XP bar."] .. " " .. SHIFT },
		{ kind = "dropdown", key = "qol.ttVisAuras", label = L["Buffs/Debuffs"], choices = SHOW, disabled = off,
			help = L["Buff and debuff icons."] .. " " .. SHIFT },
		{ kind = "dropdown", key = "qol.ttVisGroupAuras", label = L["Party/Raid Auras"], choices = SHOW, disabled = off,
			help = L["Tooltips on the buff and debuff icons of party and raid frames. Never: pointing at an icon counts as pointing at the frame."] .. " " .. L["While an icon shows its tooltip, mouseover macros don't reach the frame. Hide in Combat keeps them working in fights."] },
		{ kind = "dropdown", key = "qol.ttVisOther", label = L["Everything Else"], choices = SHOW, disabled = off,
			help = L["Other tooltips in Blizzard's spot: the minimap, menus and more."] .. " " .. SHIFT },
	})

	local function bordersGet() return ns.Get("qol.ttBorderByReaction") end
	register(QOL, TT, L["Tweaks"], {
		{ kind = "toggle", label = L["Coloured Borders"], disabled = off, get = bordersGet,
			set = function(on) if on == nil then on = true end for _, k in ipairs({ "qol.ttBorderByReaction", "qol.ttBorderByClass", "qol.ttBorderByQuality" }) do ns.Set(k, on and true or false) end end,
			help = L["Tooltip borders in the colour of:\n* A player's class\n* A creature's reaction\n* An item's quality"] },
		{ kind = "toggle", label = L["Class-Coloured Names"], disabled = off,
			get = function() return ns.Get("qol.ttNameColor") == "class" end,
			set = function(on) if on == nil then on = true end ns.Set("qol.ttNameColor", on and "class" or "none") end,
			help = L["Player names in their class colour."] },
		{ kind = "toggle", key = "qol.ttShowGuild", label = L["Show Guild Name"], disabled = off, help = L["The guild line on players' tooltips."] },
		{ kind = "toggle", key = "qol.ttShowGuildRank", label = L["Show Guild Ranks"], disabled = function() return off() or not ns.Get("qol.ttShowGuild") end,
			help = L["Adds the player's rank after their guild's name."] .. " " .. L["Needs Show Guild Name."] },
		{ kind = "toggle", key = "qol.ttShowPvP", label = L["Show PvP"], disabled = off,
			help = L["The \"PvP\" line on players and creatures flagged for PvP, like enemy city guards."] },
		{ kind = "toggle", key = "qol.ttShowFaction", label = L["Show Faction"], disabled = off, help = L["The Alliance or Horde line on tooltips."] },
		{ kind = "toggle", key = "qol.ttShowTarget", label = L["Show Target"], disabled = off, help = L["Adds \"Target: Name\" to unit tooltips."] },
		{ kind = "toggle", key = "qol.ttShowThreat", label = L["Show Threat"], disabled = off, help = L["Your threat on an enemy, as a percent, in its tooltip."] },
		{ kind = "toggle", label = L["Show IDs"], disabled = off, get = function() return ns.Get("qol.ttShowItemID") end,
			set = function(on) if on == nil then on = false end ns.Set("qol.ttShowItemID", on and true or false) ns.Set("qol.ttShowSpellID", on and true or false) end,
			help = L["Adds item and spell IDs."] .. " " .. L["Handy for macros and bug reports."] },
	})

	register(QOL, TT, L["Items"], {
		{ kind = "toggle", key = "qol.ttItemLevel", label = L["Show Item Level"], disabled = off,
			help = L["A weapon's or armour's item level at the bottom of its tooltip."] },
		{ kind = "toggle", key = "qol.ttCompareShift", label = L["Compare with Shift"], disabled = off,
			help = L["Your worn gear shows beside an item's tooltip only while you hold Shift."] .. " " .. L["Turning it off restores your own setting."] },
		{ kind = "toggle", key = "qol.flareItemStats", label = L["Simplified Item Stats"],
		help = Flare.Help(L["Short item stats, like \"+12 Spell Power\" instead of the long \"Equip: Increases…\" line. Set bonuses are shortened too."]),
		search = "short stats, item stats, equip lines, tooltip" },
	{ kind = "dropdown", key = "qol.flareHealDamage", label = L["Healing & Damage"],
		help = L["How Simplified Item Stats shortens lines with both healing and damage:\n* Off: the long line, unchanged\n* Spell Healing / Spell Damage: both numbers as they are\n* Spell Healing / Spell Power: the damage as Spell Power, plus the extra healing"],
		child = true, disabled = function() return not QoL.On("flareItemStats") end,
		choices = { { value = "off", label = L["Off"] }, { value = "damage", label = L["Spell Healing / Spell Damage"] }, { value = "power", label = L["Spell Healing / Spell Power"] } } },
	})
end

-- Chat (FlareUI's module: QoL/FlareChat.lua)
do
	local CH = L["Chat"]
	local function chat() local f = QoL.FlareNS return f and f.Chat end
	local function other() local c = chat() return c and c.GetOtherChatAddon and c:GetOtherChatAddon() end
	local function off() return not QoL.On("chEnabled") or other() ~= nil end
	local function pct(v) return math.floor(v * 100 + 0.5) .. "%" end
	local enabledHelp = Flare.Help(L["Blizzard's chat windows in Forever's bronze: tabs on a header, header buttons, a copy button, links you can copy, saved history, pop-out windows and tidier lines."] .. " " .. L["Every option below needs it on. Turning it off takes effect after a reload."] .. " " .. L["Off while Chattynator is loaded: it has its own chat windows."])

	register(QOL, CH, L["Frame"], {
		{ kind = "toggle", key = "qol.chEnabled", label = L["Chat"], help = enabledHelp, disabled = function() return other() ~= nil end,
			search = "chat, chat window, chat tabs, chat skin, chat frame, copy chat, chat history" },
		{ kind = "slider", key = "qol.chOpacity", label = L["Background Opacity"], min = 0, max = 1, step = 0.05, format = pct, disabled = off,
			help = L["How dark the chat's background is."] },
		{ kind = "dropdown", key = "qol.chBorderTexture", label = L["Border"], disabled = off,
			choices = { { value = "thick", label = L["Thick"] }, { value = "thin", label = L["Thin"] }, { value = "none", label = L["None"] } },
			help = L["The border around the chat. None hides it."] },
		{ kind = "toggle", label = L["Social"], disabled = off, get = function() return not ns.Get("qol.chSocialHide") end,
			set = function(on) if on == nil then on = true end ns.Set("qol.chSocialHide", not on) end,
			help = L["Buttons on the chat's header. Tick the ones you want:\n* Social: friends and Quick Join\n* Chat Channels: channels and voice chat\n* Chat Menu: emotes, languages and chat options\n* Volume: the game's master volume. Click to mute or unmute, mouse wheel for louder or quieter"], search = "header buttons, quick join, friends button" },
		{ kind = "toggle", label = L["Chat Channels"], disabled = off, get = function() return not ns.Get("qol.chChannelHide") end,
			set = function(on) if on == nil then on = true end ns.Set("qol.chChannelHide", not on) end,
			help = L["Buttons on the chat's header. Tick the ones you want:\n* Social: friends and Quick Join\n* Chat Channels: channels and voice chat\n* Chat Menu: emotes, languages and chat options\n* Volume: the game's master volume. Click to mute or unmute, mouse wheel for louder or quieter"], search = "header buttons, channels button, voice" },
		{ kind = "toggle", label = L["Chat Menu"], disabled = off, get = function() return not ns.Get("qol.chMenuHide") end,
			set = function(on) if on == nil then on = true end ns.Set("qol.chMenuHide", not on) end,
			help = L["Buttons on the chat's header. Tick the ones you want:\n* Social: friends and Quick Join\n* Chat Channels: channels and voice chat\n* Chat Menu: emotes, languages and chat options\n* Volume: the game's master volume. Click to mute or unmute, mouse wheel for louder or quieter"], search = "header buttons, chat menu, emotes, languages" },
		{ kind = "toggle", key = "qol.chShowVolume", label = L["Volume"], disabled = off,
			help = L["Buttons on the chat's header. Tick the ones you want:\n* Social: friends and Quick Join\n* Chat Channels: channels and voice chat\n* Chat Menu: emotes, languages and chat options\n* Volume: the game's master volume. Click to mute or unmute, mouse wheel for louder or quieter"], search = "header buttons, volume, mute" },
	})

	local function blizzBox() return off() or ns.Get("qol.chEditBoxStyle") == "flareui" end
	register(QOL, CH, L["Edit Box"], {
		{ kind = "slider", key = "qol.chEditBoxOpacity", label = L["Edit Box Opacity"], min = 0, max = 1, step = 0.05, format = pct, disabled = off,
			help = L["How see-through the edit box is."] },
		{ kind = "dropdown", key = "qol.chEditBoxStyle", label = L["Edit Box Style"], disabled = off,
			choices = { { value = "modern", label = L["Modern"] }, { value = "flareui", label = L["Blizzard"] } },
			help = L["How the box you type in looks:\n* Blizzard: Blizzard's own edit box, in bronze\n* Modern: a dark box with the border of your choice"] },
		{ kind = "dropdown", key = "qol.chEditBoxBorder", label = L["Edit Box Border"], disabled = blizzBox, child = true,
			choices = { { value = "none", label = L["None"] }, { value = "thick", label = L["Thick"] }, { value = "thin", label = L["Thin"] } },
			help = L["The border around the Modern edit box. None leaves the dark box without an edge."] },
		{ kind = "dropdown", key = "qol.chEditBoxPosition", label = L["Edit Box Position"], disabled = off,
			choices = { { value = "inside", label = L["Inside"] }, { value = "below", label = L["Below"] }, { value = "above", label = L["Above"] } },
			help = L["Where you type."] .. " " .. L["Below and Above keep the latest messages in view."] },
	})

	local glow = {}
	for _, k in ipairs({ { "say", L["Say"] }, { "yell", L["Yell"] }, { "party", L["Party"] }, { "raid", L["Raid"] },
		{ "guild", L["Guild"] }, { "whisper", L["Whispers"] }, { "channel", L["Channels"] } }) do
		glow[#glow + 1] = { kind = "toggle", label = L["Tab Glow"] .. ": " .. k[2], disabled = off,
			get = function()
				for token in tostring(ns.Get("qol.chUnreadGlow") or ""):gmatch("[^,]+") do if token == k[1] then return true end end
				return false
			end,
			set = function(on)
				if on == nil then on = true end
				local list = {}
				for _, kind in ipairs({ "say", "yell", "party", "raid", "guild", "whisper", "channel" }) do
					local has = false
					for token in tostring(ns.Get("qol.chUnreadGlow") or ""):gmatch("[^,]+") do if token == kind then has = true end end
					if kind == k[1] then has = on end
					if has then list[#list + 1] = kind end
				end
				ns.Set("qol.chUnreadGlow", #list > 0 and table.concat(list, ",") or "none")
			end,
			help = L["Which messages make a chat tab glow when you're on another tab. The glow takes the colour of the newest message: green for guild, blue for party and so on."] .. " " .. L["Right-click a tab and pick Mute Tab to stop only that tab glowing."],
			search = "tab glow, unread, flash tab, new message" }
	end
	glow[#glow + 1] = { kind = "dropdown", key = "qol.chWhisperSound", label = L["Whisper Sound"], disabled = off,
		choices = { { value = "off", label = L["Off"] }, { value = "raidwarning", label = L["Raid Warning"] }, { value = "alarm", label = L["Alarm"] }, { value = "whisper", label = L["Whisper"] } },
		help = L["A sound when someone whispers you. Picking one plays it."], search = "whisper sound, tell sound, alert" }
	register(QOL, CH, L["Notifications"], glow)

	register(QOL, CH, L["Tweaks"], {
		{ kind = "toggle", key = "qol.chCopyButton", label = L["Copy Chat Button"], disabled = off,
			help = L["A note icon in each chat window's top right corner. Click it to copy that window's lines."] },
		{ kind = "toggle", key = "qol.chSaveHistory", label = L["Save History"], disabled = off,
			help = L["Keeps your conversations through reloads and relogs: what players say, and your whispers."] .. " " .. L["Loot, money and system lines aren't kept. Old lines show the time they were said."] },
		{ kind = "toggle", key = "qol.chHideCombatLog", label = L["Hide Combat Log"], disabled = off,
			help = L["Removes the Combat Log tab."] .. " " .. L["Needs a reload."] },
		{ kind = "toggle", key = "qol.chHideBubblesInInstance", label = L["Hide Bubbles in Instances"], disabled = off,
			help = L["No chat bubbles in dungeons, raids and battlegrounds."] },
		{ kind = "toggle", key = "qol.chIncreaseLineHeight", label = L["Increase Line Height"], disabled = off,
			help = L["A little more space between chat lines."] },
		{ kind = "toggle", key = "qol.chTabChannel", label = L["Tab Sets Channel"], disabled = off,
			help = L["Clicking a chat tab that shows only one kind of chat, like Guild or Party, makes it the kind you type in."] .. " " .. L["A tab that shows several kinds keeps your current one. A Party or Raid tab sets Say while you're not in one."] },
		{ kind = "toggle", key = "qol.chFadeLines", label = L["Fade Old Lines"], disabled = off,
			help = L["Lines fade one by one, oldest first, a few seconds after they arrive. Pointing at the chat or typing brings them back."] },
	})

	local NOTE = " " .. L["These only work outside dungeons, raids and battlegrounds."]
	local function icon(key, label)
		return { kind = "toggle", key = key, label = label, disabled = off,
			help = L["Icons in chat:\n* Item and Spell Icons: the item's or spell's icon inside its link\n* Race Icons: the sender's race icon before their name\n* Class Icons: the sender's class icon before their name"] .. NOTE, search = "chat icons, race icon, class icon, item icon" }
	end
	register(QOL, CH, L["Formatting"], {
		{ kind = "dropdown", key = "qol.chChannelNames", label = L["Channel Names"], disabled = off,
			choices = { { value = "full", label = L["Full"] }, { value = "short", label = L["Short"] }, { value = "number", label = L["Number"] } },
			set = function(v)
				if v == nil then v = "full" end
				ns.Set("qol.chShortChannels", v ~= "full")
				ns.Set("qol.chChannelNames", v)
			end,
			help = L["How channels show in chat:\n* Full: \"[1. General - Elwynn Forest]\"\n* Short: \"[1. General]\", \"[G]\" for Guild, \"[P]\" for Party\n* Number: \"[1]\", \"[G]\", \"[P]\""] .. NOTE,
			search = "short channels, channel names, trade, general" },
		icon("qol.chLinkIcons", L["Item and Spell Icons"]),
		icon("qol.chRaceIcons", L["Race Icons"]),
		icon("qol.chClassIcons", L["Class Icons"]),
		{ kind = "toggle", key = "qol.chFormatPlayer", label = L["Better Player Names"], disabled = off,
			help = L["Player names in their class colour, without the realm. Say lines start with a clickable [Say] that switches your chat to Say."] .. NOTE },
		{ kind = "toggle", key = "qol.chFormatNPC", label = L["Better NPC Names"], disabled = off,
			help = L["NPC speech starts with an orange [Name] instead of \"Name says:\"."] .. NOTE },
		{ kind = "toggle", key = "qol.chWhisperMarkers", label = L["Whisper Markers"], disabled = off,
			help = L["A green \">\" before whispers you get and a red \"<\" before ones you send, instead of \"whispers:\" and \"To\"."] .. NOTE },
		{ kind = "toggle", key = "qol.chBetterTimestamps", label = L["Better Timestamps"], disabled = off,
			help = L["A short time in blue before each message, like <12:30>."] .. NOTE },
		{ kind = "toggle", key = "qol.chShowLevel", label = L["Level Before Names"], disabled = off,
			help = L["The sender's level before their name, when known."] .. NOTE },
	})

	local function size(key, label, text)
		return { kind = "slider", key = key, label = label, min = 8, max = 24, step = 1, format = "%d", disabled = off, help = text .. " " .. L["The game's own font, at this size."] }
	end
	register(QOL, CH, L["Fonts"], {
		size("qol.chTextSize", L["Chat Text"], L["Messages in every chat window."]),
		size("qol.chTabSize", L["Tabs"], L["Chat tab names."]),
		size("qol.chEditBoxSize", L["Edit Box"], L["What you type."]),
	})
end

register(QOL, L["Extras"], L["Fishing"], {
	{ kind = "toggle", key = "qol.flareFishCast", label = L["Double-Click to Fish"],
		help = Flare.Help(L["With a fishing pole equipped, right-click the world twice quickly to cast Fishing."] .. " " .. L["Doesn't work in combat or in the Gamepad UI."]),
		search = "fishing, fish, cast, double click, right click" },
	{ kind = "toggle", key = "qol.flareFishSound", label = L["Fishing Sounds"],
		help = Flare.Help(L["While you fish, music and ambience go down and sound effects go up, so you hear the bobber splash."] .. " " .. L["Your volumes return when you move, fight or stop fishing for a while."]),
		search = "fishing, sound, bobber, splash, volume, music" },
})


local function cameraFormat(game)
	return function(v)
		if v < game then return L["Game's own"] end
		return game < 1 and string.format("%.1f", v) or tostring(math.floor(v + 0.5))
	end
end
register(QOL, L["Extras"], L["Camera"], {
	{ kind = "slider", key = "qol.cameraMaxZoom", label = L["Max Zoom"], min = 0.9, max = 2.6, step = 0.1, format = cameraFormat(1),
		help = Flare.Help(L["How far the camera can zoom out. It starts at Blizzard's own limit."] .. " " .. L["All the way left leaves the game's own setting alone."]),
		search = "camera, zoom, distance, max zoom" },
	{ kind = "slider", key = "qol.cameraZoomSpeed", label = L["Zoom Speed"], min = 0, max = 50, step = 5, format = cameraFormat(5),
		help = Flare.Help(L["How fast the camera zooms with the mouse wheel. It starts at Blizzard's own speed."] .. " " .. L["Faster speeds also move the camera further with each turn of the wheel. In Gamepad mode the camera keeps Blizzard's speed."] .. " " .. L["All the way left leaves the game's own setting alone."]),
		search = "camera, zoom speed, mouse wheel" },
})
register(QOL, L["Extras"], L["Interface"], {
	{ kind = "toggle", key = "qol.mapFade", label = L["Fade Map While Moving"],
		help = Flare.Help(L["The world map turns see-through while you move."] .. " " .. L["Turning it off restores your own setting."]), search = "map, fade, transparent, world map" },
	{ kind = "toggle", key = "qol.keyDown", label = L["Cast on Key Press"],
		help = Flare.Help(L["Action bar spells go off when you press the key, not when you let go."] .. " " .. L["Turning it off restores your own setting."]), search = "key down, cast on press, action button" },
	{ kind = "toggle", key = "qol.alertSounds", label = L["Alert Sounds"],
		help = Flare.Help(L["Flashes the taskbar and plays a sound for:\n* Ready checks\n* Summons and resurrections\n* Group invites\n* Dungeon queues"] .. " " .. L["Heard even with sound effects off."]), search = "alert, sound, flash, ready check, invite" },
})
register(QOL, L["Extras"], L["Hide"], {
	C.hideErrors(),
	{ kind = "toggle", key = "qol.hideZoneText", label = L["Zone Text"],
		help = Flare.Help(L["Hides the big zone name when you enter a new area."]), search = "zone text, zone name, hide" },
	{ kind = "toggle", key = "qol.hidePortraitNumbers", label = L["Frame Numbers"],
		help = Flare.Help(L["Hides on Blizzard's frames:\n* Damage numbers on your portrait\n* Health and power numbers"]), search = "portrait numbers, health text, damage numbers, hide" },
	{ kind = "toggle", key = "qol.hideTips", label = L["Contextual Tips"],
		help = Flare.Help(L["Hides Blizzard's tutorial pop-ups."]), search = "tutorial, tips, help tip, hide" },
	{ kind = "toggle", key = "qol.hideLootAlerts", label = L["Loot Toasts"],
		help = Flare.Help(L["Hides Blizzard's loot toasts: items you win or loot, upgrades and money."]), search = "loot toast, alert, popup, hide" },
})

register(QOL, L["Vendors"], L["Vendor windows"], {
	{ kind = "toggle", key = "qol.merchantKnown", label = L["Grey Out Known Items"],
		help = Flare.Help(L["Recipes and items you already know are greyed out at vendors."]), search = "gray out known items, recipes, known, merchant" },
	{ kind = "toggle", key = "qol.bulkBuy", label = L["Enhanced Vendor Purchases"],
		help = Flare.Help(L["Shift-click a vendor item to buy many at once, even items that don't stack:\n* Stack: fills in one stack\n* MAX: fills in the most you can buy"] .. " " .. L["Buys a stack at a time, as far as your gold, bag space and the vendor's stock allow."]),
		search = "buy more than one stack, bulk buy, shift click, merchant" },
	{ kind = "toggle", key = "qol.merchantWide", label = L["Wider Vendor Window"],
		help = Flare.Help(L["Vendors show 20 items a page instead of 10, in four columns."] .. " " .. L["Takes effect after a reload. Not in the Gamepad UI."]),
		search = "wide merchant, vendor window, 20 items" },
	{ kind = "toggle", key = "qol.petFood", label = L["Pet Food Marker"],
		help = Flare.Help(L["A paw marks the food your hunter pet eats."]), search = "pet food, hunter, feed pet, paw" },
})

register(QOL, L["Travel"], L["Map and mail"], {
	{ kind = "toggle", key = "qol.zoneLevels", label = L["Zone Levels on the World Map"],
		help = Flare.Help(L["Point at a zone on a continent map to see its level range under its name, coloured for your level."] .. " " .. L["Cities and battlegrounds have no range."]),
		search = "zone levels, level range, world map levels" },
	{ kind = "toggle", key = "qol.mailBook", label = L["Mail Address Book"],
		help = Flare.Help(L["A button beside Send Mail's \"To:\" lists:\n* The last character you mailed\n* Your other characters here"] .. " " .. L["A character shows up once you've logged in on it."]),
		search = "mail, address book, alts, send mail" },
})

register(QOL, L["Extras"], L["Blizzard windows"], {
	{ kind = "toggle", key = "qol.moveWindows", label = L["Move Any Window"],
		help = Flare.Help(L["Move and resize any Blizzard window:\n* Drag the header: move\n* Ctrl + mouse wheel: resize (a plain wheel still zooms the camera)\n* Shift + right-click: reset the position\n* Ctrl + right-click: reset the size"] .. " " .. L["Loot rolls, toasts and battleground objectives move in Edit Mode."]),
		search = "move frames, move windows, drag, scale window, resize" },
	{ kind = "toggle", key = "qol.layoutPerMode", label = L["Edit Mode Layout per Mode"],
		help = Flare.Help(L["Remembers the Edit Mode layout you last used with keyboard and mouse and with a controller. After switching, it offers that layout back; Restore reloads your interface."]),
		search = "edit mode, layout, gamepad, keyboard" },
	{ kind = "dropdown", key = "qol.zoneTextFont", label = L["Zone Text"],
		help = Flare.Help(L["The zone name that appears as you enter a new area. Default keeps Blizzard's font. The size stays the same."]),
		search = "zone text font, zone name font",
		choices = { { value = "default", label = L["Default"] }, { value = "standard", label = L["Standard"] },
			{ value = "unit", label = L["Unit names"] }, { value = "damage", label = L["Combat text"] }, { value = "nameplate", label = L["Nameplates"] } } },
})

register(QOL, L["Extras"], L["Interface Scale"], {
	{ kind = "dropdown", key = "qol.uiScale", label = L["UI Scale"],
		help = Flare.Help(L["The size of the whole interface, for every character:\n* Off: Nolvus Guides leaves it alone, and Blizzard's UI Scale setting works\n* Pixel Perfect: one interface pixel per screen pixel. Very small on a 4K screen\n* 4K, 1440p, 1080p: pixel perfect for that screen (at 125% for Windows' 125% scaling)\n* Custom: any scale, beyond Blizzard's slider\nAny choice but Off replaces Blizzard's UI Scale each time you log in. After a change, you have 15 seconds to keep it, or the old scale comes back."] .. " " .. L["On a 4K screen, choose 1080p: everything is a normal size and stays just as sharp. Too small to click? Type /nolvus scale reset in chat."]),
		search = "ui scale, interface scale, pixel perfect, 4k, 1440p, 1080p",
		choices = { { value = "off", label = L["Off"] }, { value = "auto", label = L["Pixel Perfect"] }, { value = "custom", label = L["Custom"] },
			{ value = "4k", label = L["4K"] }, { value = "1440p", label = L["1440p"] }, { value = "1440p125", label = L["1440p at 125%"] },
			{ value = "1080p", label = L["1080p"] }, { value = "1080p125", label = L["1080p at 125%"] } } },
	{ kind = "slider", key = "qol.uiScaleCustom", label = L["Custom Scale"], min = 0.3, max = 2, step = 0.05, child = true,
		format = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
		disabled = function() return ns.Get("qol.uiScale") ~= "custom" end,
		help = Flare.Help(L["The scale Custom uses. 100% is Blizzard's default size."]), search = "custom scale, ui scale" },
})

register(QOL, L["Extras"], L["Controller"], {
	{ kind = "toggle", key = "qol.gamepadPrompt", label = L["Gamepad Mode Prompt"],
		help = Flare.Help(L["Pressing a controller button asks whether to switch to Blizzard's Gamepad UI."] .. " " .. L["/nolvus pad still switches. It never asks while ConsolePort or another controller addon is loaded."]),
		search = "gamepad, controller, switch, prompt" },
	{ kind = "toggle", key = "qol.rumbleAlerts", label = L["Rumble on Alerts"],
		help = Flare.Help(L["Your controller rumbles for:\n* Ready checks\n* Queue invites\n* Summons and resurrections\n* Group invites"] .. " " .. L["Only while you play with the controller."]),
		search = "rumble, vibration, controller, alert" },
	{ kind = "toggle", key = "qol.rumbleProcs", label = L["Rumble on Procs"],
		help = Flare.Help(L["A short rumble when a spell lights up on your action bars."] .. " " .. L["Only while you play with the controller."]),
		search = "rumble, vibration, controller, proc" },
})

register(QOL, L["Extras"], L["Sync Blizzard UI"], {
	{ kind = "toggle", key = "qol.syncUI", label = L["Sync Blizzard UI"],
		help = Flare.Help(L["Copies one character's Blizzard settings to all others:\n* Interface options\n* Edit Mode layout\n* Chat and bag settings"] .. " " .. L["The first character that logs in with this on becomes the source. A setting changed on another character stays until the source changes it."]),
		search = "sync, account wide, copy settings, cvars, alts, edit mode, chat" },
	{ kind = "toggle", key = "qol.syncHideAlerts", label = L["Hide Pop-up Alerts"], child = true,
		disabled = function() return not QoL.On("syncUI") end,
		help = Flare.Help(L["Syncs still happen, with no pop-up asking to reload. They take effect at your next reload."] .. " " .. L["For every character."]) },
	{ kind = "button", button = L["Make Source"], label = L["Make This Character the Source"],
		disabled = function() return not QoL.On("syncUI") end,
		help = Flare.Help(L["Every other character copies its settings from this one."]),
		onClick = function() if QoL.FlareSync then QoL.FlareSync.MakeSource() end end },
})

register(QOL, L["Vendors"], L["Trainers"], {
	{ kind = "toggle", key = "qol.trainAll", label = L["Train All Skills"],
		help = Flare.Help(L["A Train All button at class and profession trainers."] .. " " .. L["It learns everything you can afford; never a new profession, and not at pet trainers."]),
		search = "train, trainer, auto train, learn spells, skills, abilities, ranks" },
	{ kind = "toggle", key = "qol.ridingReminder", label = L["Riding reminder"],
		help = L["At level 40 and 60, if you have not learned riding yet, shows the cost on screen (with any Honored discount) and points the arrow at your race's riding trainer when you can afford it. Warlocks and Alliance Paladins are sent to their free-mount quest NPC instead. Once per tier per character."],
		search = "mount, riding, horse, epic mount, level 40, level 60" },
})

register(QOL, L["Trackers"], L["Experience"], {
	{ kind = "toggle", key = "qol.xpTracker", label = L["XP tracker"],
		help = L["XP per hour, time, kills and quests to level, and level splits (/nolvus xp)."], search = "experience, xp per hour, exp, leveling speed, time to level" },
	{ kind = "button", icon = "reset", button = L["Reset"], label = L["Reset session"], help = L["Start this session's XP per hour from zero."], search = "xp, experience",
		onClick = function() if QoL.XP then QoL.XP.ResetSession() end end },
})

-- XP Bar (FlareUI's: QoL/FlareXPBar.lua)
do
	local function XPB() return QoL.FlareNS and QoL.FlareNS.XPBar end
	local function barOff() return ns.Get("qol.xpBar") == "off" end
	local function has(token)
		local C = QoL.FlareNS and QoL.FlareNS.Conditions
		return C and C.Has(ns.Get("qol.xpBarText"), token) or false
	end
	-- XP Text: when (Always or Mouseover), then any of the numbers, saved as "hover,value,max"
	local function setText(when, part, on)
		local parts = {}
		for _, p in ipairs({ "percent", "value", "max", "remaining" }) do
			local keep = has(p)
			if p == part then keep = on end
			if keep then parts[#parts + 1] = p end
		end
		table.insert(parts, 1, when or (has("always") and "always" or "hover"))
		ns.Set("qol.xpBarText", table.concat(parts, ","))
	end
	local function part(token, label)
		return { kind = "toggle", label = label, child = true, disabled = barOff,
			get = function() return has(token) end,
			set = function(on)
				if on == nil then on = token == "value" or token == "max" end
				setText(nil, token, on and true or false)
			end }
	end
	local function swatch(key, label)
		return { kind = "color", key = "qol.xpColor" .. key:sub(1, 1):upper() .. key:sub(2), label = label, child = true, disabled = barOff,
			shown = function()
				local X = XPB()
				local c = X and X.DefaultColor(key) or { 1, 1, 1 }
				return c[1], c[2], c[3]
			end }
	end
	local function standing(n, fallback) return (GetText and GetText("FACTION_STANDING_LABEL" .. n, UnitSex and UnitSex("player") or 2)) or fallback end

	register(QOL, L["Trackers"], L["XP Bar"], {
		{ kind = "dropdown", key = "qol.xpBar", label = L["Bar Style"],
			choices = { { value = "off", label = L["Off"] }, { value = "single", label = L["Single"] }, { value = "split", label = L["Split"] }, { value = "double", label = L["Double"] } },
			help = Flare.Help(L["An XP bar in place of Blizzard's, with your watched reputation or honor:\n* Off: Blizzard's bars\n* Single: one bar, XP (reputation or honor at max level)\n* Split: XP and reputation side by side\n* Double: two bars, the second below the first"] .. " " .. L["Move and size it in Edit Mode (/nolvus move). Going back to Off needs a reload."]),
			search = "experience bar, exp bar, xp bar, reputation bar, honor bar" },
		{ kind = "toggle", key = "qol.xpTargetMark", label = L["Guide level on the XP bar"],
			help = L["A mark on the XP bar (this one, or Blizzard's with Bar Style Off) with the level the guide wants you to reach before it moves on, and how many levels away that is when it is more than one."],
			search = "experience bar, exp bar, target level" },
		{ kind = "dropdown", key = "qol.xpBarText", label = L["XP Text"], disabled = barOff,
			choices = { { value = "always", label = L["Always"] }, { value = "hover", label = L["Mouseover"] } },
			get = function() return has("always") and "always" or "hover" end,
			set = function(v) setText(v == "always" and "always" or "hover") end,
			help = L["The numbers in the middle of the XP bar. Pick when they show, then tick any of the numbers. They're split by \" / \"."] .. " " .. L["Reputation and honor use the same numbers."] },
		part("percent", L["Percent"]),
		part("value", L["Value"]),
		part("max", L["Max"]),
		part("remaining", L["Remaining"]),
		{ kind = "dropdown", key = "qol.xpBarQuest", label = L["Quest XP"], disabled = barOff,
			choices = { { value = "off", label = L["Off"] }, { value = "all", label = L["All Quests"] }, { value = "done", label = L["Completed Quests"] }, { value = "zone", label = L["Quests in This Zone"] } },
			help = L["The XP your quests will give, in gold on the XP bar. Quests in progress show paler. The total also shows in the bar's text."] },
		{ kind = "dropdown", key = "qol.xpBarBubbles", label = L["Separators"], disabled = barOff,
			choices = { { value = 0, label = L["Off"] }, { value = 10, label = "10" }, { value = 20, label = "20" } },
			help = L["Lines that split the XP bar into equal parts, as on the classic XP bar: 20 of 5% each, or 10 of 10%. Reputation and honor get them too."] },
		{ kind = "toggle", key = "qol.xpBarTooltip", label = L["Show Tooltip"], disabled = barOff,
			help = L["Point at the XP bar for its details: XP to the next level, rested XP, quest XP and XP per hour. Reputation and honor show theirs."] },
		{ kind = "slider", key = "qol.xpBarWidth", label = L["Width"], min = 200, max = 1200, step = 1, disabled = barOff,
			help = L["How wide the XP bar is. Edit Mode has the same slider."] },
		{ kind = "slider", key = "qol.xpBarHeight", label = L["Height"], min = 6, max = 30, step = 1, disabled = barOff,
			help = L["How tall the XP bar is. Edit Mode has the same slider."] },
		{ kind = "dropdown", key = "qol.xpBarTexture", label = L["Bar Texture"], disabled = barOff,
			choices = { { value = "blizzard", label = L["Blizzard"] }, { value = "flat", label = L["Flat"] }, { value = "raid", label = L["Raid Frames"] }, { value = "skills", label = L["Skills"] } },
			help = L["The fill of the XP bar, from the game's own bar textures."] },
		{ kind = "dropdown", key = "qol.xpBarBorder", label = L["Border"], disabled = barOff,
			choices = { { value = "none", label = L["None"] }, { value = "thin", label = L["Thin"] }, { value = "tooltip", label = L["Tooltip"] } },
			help = L["The frame round the XP bar."] },
		swatch("xp", L["XP"]),
		swatch("rested", L["Rested XP"]),
		swatch("restBonus", L["Rested Bonus"]),
		swatch("quest", L["Quest XP"]),
		swatch("repHostile", standing(2, "Hostile")),
		swatch("repUnfriendly", standing(3, "Unfriendly")),
		swatch("repNeutral", standing(4, "Neutral")),
		swatch("repFriendly", standing(5, "Friendly")),
		swatch("renown", L["Renown"]),
		swatch("honor", HONOR or "Honor"),
		{ kind = "button", button = L["Edit Mode"], label = L["Move frames"], disabled = barOff,
			help = L["Opens Blizzard's Edit Mode, where the XP bar can be moved and sized. Click it there for its settings."],
			search = "move, edit mode, position", onClick = function() local F = QoL.FlareNS if F and F.LEM then F.LEM:Open() end end },
	})
end
