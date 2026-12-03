

local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local UI, W, L = ns.UI, ns.Widgets, ns.L
	local Engine, compact, transparent, tabsOf = GF.Engine, GF.Compact, GF.Transparent, GF.TabsOf

	local PIN_ICON = "Interface\\AddOns\\" .. ADDON .. "\\Engine\\Media\\Map\\icon-pin-small"




	local function inHeader(key)
		local nav = GF.menuButton and GF.menuButton:GetParent()
		local b = nav and nav[key]
		return b ~= nil and b:IsVisible() and true or false
	end





	local function windowBar(clear)
		local paused = ns.Paused() ~= nil
		return { caption = paused and L["Nolvus is paused"] or nil, captionColor = paused and "warning" or nil, bar = {
			{ text = L["Compact mode"], icon = "compact", checked = compact(), onClick = function() ns.Set("ui.compact", not compact()) end },
			{ text = L["Transparent"], icon = "layers", checked = clear, onClick = function() ns.Set("ui.style", clear and "standard" or "transparent") end },
			{ text = L["Lock window"], icon = "lock", checked = ns.Get("ui.locked") and true or false, onClick = function() ns.Set("ui.locked", not ns.Get("ui.locked")) end },

			{ text = L["Pause"], icon = "pause", checked = paused, onClick = function() ns.TogglePaused() end },
		} }
	end





	local openMenu




	local function openTabsPage(button)
		local items = {
			{ text = L["Back"], icon = "chevron-left", onClick = function() openMenu(button) end },
			{ separator = true },
		}
		for _, it in ipairs(GF.TabListItems()) do items[#items + 1] = it end
		W.ShowMenu(button, items, { current = true })
	end

	function openMenu(button)
		if W.MenuShown(button) then return W.HideMenu() end
		local E = Engine()
		local hasGuide = E and E.GetGuide and E.GetGuide()
		local clear = transparent()



		local open = tabsOf(E)
		local several = open and #open >= 2



		local items = {
			windowBar(clear),
			{ separator = true },
		}
		if not inHeader("ChooseGuide") then
			items[#items + 1] = { text = L["Choose guide"], icon = "search", onClick = function() UI.ShowPicker() end }
		end
		items[#items + 1] = several and { text = string.format(L["Open tabs (%d)"], #open) .. "  \226\128\186", icon = "guides", onClick = function() openTabsPage(button) end }
				or { text = L["Open in new tab"], icon = "plus", disabled = not (E and E.OpenTab), onClick = function() UI.ShowPicker({ newTab = true }) end }
		local function add(it) items[#items + 1] = it end
		local function group() if #items > 0 and not items[#items].separator then add({ separator = true }) end end



		local K = ns.GuideKinds
		local kind = E and E.GuideKind and E.GuideKind() or "leveling"
		local function has(entry) return not K or K.Menu(kind, entry) end
		local lead = {}
		for _, entry in ipairs(K and K.Lead(kind) or {}) do
			if entry == "trainer" then
				local Nearby = ns.Nav and ns.Nav.nearby

				for _, line in ipairs({ K.SkillLine(hasGuide) }) do
					if Nearby and Nearby.Go then
						lead[#lead + 1] = { text = string.format(L["Nearest %s trainer"], Nearby.ProfessionName(line)), icon = "icon-skill",
							onClick = function() Nearby.Go("trainer", line) end }
					end
				end
			end
		end
		if #lead > 0 then

			for i, it in ipairs(lead) do table.insert(items, 2 + i, it) end
			table.insert(items, 3 + #lead, { separator = true })
		end
		local reopen = not several and GF.ReopenItem()
		if reopen then add(reopen) end

		if has("free") then
			for _, it in ipairs(ns.Free and ns.Free.MenuItems() or {}) do add(it) end
		end

		if not inHeader("Lookup") then
			add({ text = L["Lookup"], icon = "search", onClick = function() UI.ShowLookup() end })
		end


		if not inHeader("Nearby") then
			add({ text = L["Nearby services"] .. "  \226\128\186", icon = "icon-goto", onClick = function() GF.OpenNearby(button) end })
		end
		if hasGuide and UI.StepList and not inHeader("AllSteps") then
			add({ text = L["All steps"], icon = "layers", checked = UI.StepList.On() or nil, onClick = function() UI.StepList.Toggle() end })
		end
		group()

		if not inHeader("Skip") then
			add({ text = L["Skip this step"], icon = "skip", disabled = not (hasGuide and E.GetStepIndex and E.GetStepIndex()), onClick = function() GF.SkipStep() end })
		end
		group()

		for _, it in ipairs(GF.PinItems(GF.View())) do add(it) end




		if has("handins") and not inHeader("HandIn") then
			local ready = ns.Handins and ns.Handins.Ready()
			if ready and #ready > 0 then
				add({ text = L["Hand in finished quests (%d)"]:format(#ready), icon = "icon-turnin", onClick = function() UI.GuideCarried() end })
			else
				add({ text = L["None to hand in"], icon = "icon-turnin", disabled = true })
			end
		end

		if has("questLog") then
			local unneeded = ns.RoutePlan and ns.RoutePlan.Unneeded() or nil
			if unneeded and #unneeded > 0 then
				add({ text = L["Clean up quest log (%d)"]:format(#unneeded), icon = "cross", onClick = function() UI.ShowQuestRoom() end })
			else
				add({ text = L["Quest log is clean"], icon = "cross", disabled = true })
			end
		end

		local ah = UI.AuctionBuys and UI.AuctionBuys.MenuItem()
		if ah then add(ah) end
		group()

		if UI.QuickSettings and not inHeader("QuickSettings") then
			add({ text = L["Quick settings"], icon = "sliders", onClick = function() UI.QuickSettings.Show(button) end })
		end
		if not inHeader("Settings") then
			add({ text = L["Settings"], icon = "gear", onClick = function() UI.ShowOptions() end })
		end

		add({ text = L["Reset window size"], icon = "reset", disabled = not GF.SizeChanged(), onClick = function() GF.ResetSize() end })
		if not inHeader("Report") then
			add({ text = L["Report a problem"], icon = "bug", onClick = function() UI.ShowReport() end })
		end

		local game = ns.Arcade and ns.Arcade.MenuGame()
		if game then
			add({ text = game.play, icon = "gamepad", onClick = function() ns.Arcade.Open(game.id) end })
		end

		if type(NolvusQuestsRecorder_Command) == "function" then
			add({ text = L["Recorder window"], icon = "record", onClick = function() NolvusQuestsRecorder_Command("ui") end })
		end
		group()
		add({ text = L["Reset guide progress"], icon = "reset", color = "danger", confirm = true, disabled = not hasGuide, tip = L["Clears your manual check-offs and skipped steps in this guide from your last quest progress on. The guide stays where your quests put you."],
			onClick = function() if E and E.ResetProgress then E.ResetProgress() end end })


		GF.Hook("guideMenu", items, button)

		if items[#items] and items[#items].separator then items[#items] = nil end

		W.ShowMenu(button, items, { short = true })
	end



	function GF.ReopenItem()
		local E = Engine()
		local list = E and E.ClosedTabs and E.ClosedTabs()
		local last = list and list[1]
		if not last then return nil end
		local tabs = tabsOf(E) or {}
		return { text = L["Reopen closed tab"], icon = "reset", tip = last.title, disabled = #tabs >= (E.MAX_TABS or 6),
			onClick = function() E.ReopenClosedTab() end }
	end



	function GF.PinItems(v)
		local E, C, out, seen = Engine(), ns.Compat, {}, {}
		if not (v and v.goals and E and E.PinQuest) then return out end
		for _, gv in ipairs(v.goals) do
			local q = gv.quest
			if q and not seen[q] and C.IsOnQuest(q) and (E.IsPinned(q) or not C.IsQuestReadyForTurnIn(q)) then
				seen[q] = true
				local title = ns.Quoted(C.GetQuestTitle(q) or (L["Quest"] .. " " .. q))
				local pinned = E.IsPinned(q)
				out[#out + 1] = { text = string.format(pinned and L["Unpin %s"] or L["Pin %s as along the way"], title), icon = PIN_ICON,
					checked = pinned, onClick = function() E.PinQuest(q, not pinned) end }
			end
		end
		return out
	end




	if GF.live then
		ns.OnLogin(function()
			if ns.GamepadUI() or not (Menu and Menu.ModifyMenu) then return end
			Menu.ModifyMenu("MENU_QUEST_MAP_LOG_TITLE", function(owner, root)
				local q = owner and owner.questID
				local E = Engine()
				if ns.Hidden() or type(q) ~= "number" or not (E and E.PinQuest) then return end
				local pinned = E.IsPinned(q)
				root:CreateDivider()
				root:CreateButton(pinned and L["Unpin from along the way"] or L["Pin as along the way"], function() E.PinQuest(q, not pinned) end)
			end)
		end)
	end



	local openNearby




	local function openWeapons(button, entry)
		local Nearby = ns.Nav.nearby
		local fight = InCombatLockdown and InCombatLockdown()
		local items = {
			{ text = L["Back"], icon = "chevron-left", onClick = function() openNearby(button) end },
			{ separator = true },
		}
		for _, w in ipairs(entry.weapons) do
			local text, off = w.label, fight
			if w.known then
				text, off = string.format(L["%s (known)"], w.label), true
			elseif w.level then
				text, off = string.format(L["%s (from level %d)"], w.label, w.level), true
			end
			local line = w.line
			items[#items + 1] = { text = text, disabled = off, onClick = function() Nearby.Go("weapon", line) end }
		end
		W.ShowMenu(button, items)
	end




	local function openPage(button, entry)
		local Nearby = ns.Nav.nearby
		local fight = InCombatLockdown and InCombatLockdown()
		local items = {
			{ text = L["Back"], icon = "chevron-left", onClick = function() openNearby(button) end },
			{ separator = true },
		}
		for _, p in ipairs(entry.page) do
			local key = p.key
			items[#items + 1] = { text = p.label, disabled = fight, onClick = function() Nearby.Go(key) end }
		end
		W.ShowMenu(button, items)
	end

	function openNearby(button)
		if W.MenuShown(button) then return W.HideMenu() end
		local Nearby = ns.Nav and ns.Nav.nearby
		if not (Nearby and Nearby.MenuItems) then return end
		local fight = InCombatLockdown and InCombatLockdown()
		local items = {}
		if ns.Nav.Trip() then
			items[1] = { text = L["Back to the guide"], icon = "chevron-left", onClick = function() ns.Nav.EndTrip() end }
			items[2] = { separator = true }
		end
		for _, e in ipairs(Nearby.MenuItems()) do
			if e.separator then
				items[#items + 1] = e
			elseif e.page then

				items[#items + 1] = { text = e.label .. "  \226\128\186", icon = e.icon, disabled = fight,
					onClick = function() openPage(button, e) end }
			elseif e.weapons then

				items[#items + 1] = { text = e.label .. "  \226\128\186", icon = e.icon, disabled = fight,
					onClick = function() openWeapons(button, e) end }
			else
				local key, line = e.key, e.line
				items[#items + 1] = { text = e.label, icon = e.icon, disabled = fight,
					onClick = function() Nearby.Go(key, line) end }
			end
		end
		W.ShowMenu(button, items)
	end

	GF.OpenMenu, GF.OpenNearby = openMenu, openNearby
end)
