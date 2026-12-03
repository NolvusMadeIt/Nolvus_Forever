



















local ADDON, ns = (...), NolvusQuests
local G = ns.Gamepad
local UI = ns.UI
local L = ns.L
local W = ns.Widgets

local function combat() return InCombatLockdown and InCombatLockdown() and true or false end





local F
local focusing = false
local tipped

local function itemButton()
	local Q = ns.QoL
	local B = Q and Q.Buttons
	return B and B.item or nil
end





local function itemRow(w)
	if ns.GamepadUI() then return false end
	local goal = w and w.psGoal
	local b = itemButton()
	if not (goal and b and b:IsShown() and b.itemID) then return false end
	if goal.status == "done" or goal.status == "skipped" then return false end
	return goal.item == b.itemID or goal.t == "use"
end



local function firstOpen(rows)
	for i, w in ipairs(rows) do
		if w.psDefault then return i end
	end
	for i, w in ipairs(rows) do
		local g = w.psGoal
		if g and g.status ~= "done" and g.status ~= "skipped" then return i end
	end
	for i, w in ipairs(rows) do if w.psGoal then return i end end
	return 1
end

local function leave(w)
	if not w then return end
	local fn = w:GetScript("OnLeave")
	if fn then pcall(fn, w) end
	if tipped == w then tipped = nil end
end


local function details(w)
	if not w then return end
	if tipped == w then return leave(w) end
	leave(tipped)
	local fn = w:GetScript("OnEnter")
	if fn then
		pcall(fn, w)
		tipped = w
	end
end

local function engine() return ns.Engine end

local spec = {
	rows = function() return G.Collect(F) end,
	initial = firstOpen,
	onFocus = function(w)
		if tipped and tipped ~= w then leave(tipped) end

		G.Redirect("PAD1", (itemRow(w) and "NolvusQuestsQuestItemButton") or rawget(w, "psPadRedirect") or nil)
	end,
	actionLabel = function(w)
		if itemRow(w) then return L["Use the item"] end

		local own = rawget(w, "psPadLabel")
		if type(own) == "function" then own = own(w) end
		if own then return own end
		local g = w.psGoal
		if g and g.x and g.map then return L["Point the arrow"] end
		return nil
	end,
	xLabel = function(w) return w:GetScript("OnEnter") and L["Details"] or nil end,
	x = details,


	reset = function()
		local GF = UI.GuideFrame
		local AB = UI.AuctionBuys
		if GF and GF.RegionShown and GF.RegionShown("shopping") and AB and AB.Show then
			local m = GF.RegionModel("shopping")
			if m and m.buy and m.buy[1] then
				AB.Show()
				return true
			end
		end
		G.StopFocus()
		ns.Set("ui.compact", true)
		return true
	end,
	resetLabel = function()
		local GF = UI.GuideFrame
		local m = GF and GF.RegionShown and GF.RegionShown("shopping") and GF.RegionModel("shopping")
		if m and m.buy and m.buy[1] then return L["Open list"] end
		return L["Minimize"]
	end,
	prevTab = function() local E = engine(); if E and E.Prev then E.Prev() end end,
	nextTab = function() local E = engine(); if E and E.Next then E.Next() end end,
	tabsLabel = L["Steps"],
	back = function() G.StopFocus() end,
	backLabel = L["Back to the game"],
	close = false,
}

function G.IsFocusing() return focusing end


function G.StartFocus()
	if focusing then return true end
	F = rawget(_G, "NolvusQuestsGuideFrame")
	if not F then return false end
	if combat() then return false end
	if not G.IsActive() then
		ns.Print(L["Browsing the guide needs the game's gamepad interface (Options, Gamepad, Enable Gamepad UI), or Use with the keyboard and mouse on Nolvus's Gamepad page with a gamepad plugged in."])
		return false
	end
	if not F:IsShown() then ns.Set("ui.shown", true) end
	if ns.Get("ui.compact") then ns.Set("ui.compact", false) end
	if not F:IsShown() then return false end
	if not F.psFocusHooked then
		F.psFocusHooked = true
		F:HookScript("OnHide", function() G.StopFocus() end)
	end
	focusing = true
	G.Open(F, spec, true)
	return true
end

function G.StopFocus()
	if not focusing then return end
	focusing = false
	leave(tipped)
	G.Close(F)
end



function G.ToggleFocus()
	if focusing then
		G.StopFocus()
	elseif not G.TakeWaiting() then
		G.StartFocus()
	end
end

ns.On("TOGGLE_FOCUS", G.ToggleFocus)
ns.On("GAMEPAD_COMBAT", function() G.StopFocus() end)

ns.On("STEP_UPDATED", function()
	if focusing and G.entry and G.entry.frame == F then spec.onFocus(G.Focused(F)) end
end)








local bindingRows = setmetatable({}, { __mode = "k" })
local ARM_SECONDS = 5

local function howTo(row)
	if G.IsActive() then
		local a, y, b = G.ButtonName("PAD1"), G.ButtonName("PAD4"), G.ButtonName("PAD2")
		if row.psChords then
			return string.format(L["%s, then press a button, or hold one and press another. Tap %s to cancel, hold it to bind %s. %s unbinds."], a, b, b, y)
		end
		return string.format(L["%s, then press a button. Tap %s to cancel, hold it to bind %s. %s unbinds."], a, b, b, y)
	end
	return L["Click, then press a key; Escape cancels. Right-click unbinds."]
end

local function refreshRow(row)
	local v = row.Value
	row.psTipLines = { row.psDesc, howTo(row) }
	if row.psWaiting or row.psSay or row.psArmed then
		row.Keys:Hide()
		v:ClearAllPoints()
		v:SetPoint("RIGHT", row, "RIGHT", -12, 0)
		if row.psArmed then
			v:SetText(G.ConflictText(row.psArmed, row.psWho))
			W.Color(v, "danger")
		elseif row.psSay then
			v:SetText(row.psSay)
			W.Color(v, "warning")
		else
			v:SetText(G.IsActive() and L["Press a button…"] or L["Press a key…"])
			W.Color(v, "accent")
		end
		return
	end
	local keys = G.ShownKeys(row.psBinding)
	if #keys > 0 then
		local w = row.Keys:SetKeys(keys[1])
		row.Keys:Show()
		v:ClearAllPoints()
		v:SetPoint("RIGHT", row, "RIGHT", -12 - w - (#keys > 1 and 6 or 0), 0)
		v:SetText(#keys > 1 and string.format(L["+%d"], #keys - 1) or "")
		W.Color(v, "textMuted")
	else
		row.Keys:Hide()
		v:ClearAllPoints()
		v:SetPoint("RIGHT", row, "RIGHT", -12, 0)
		v:SetText(L["Not bound"])
		W.Color(v, "textMuted")
	end
end

local function disarm(row)
	row.psArmed, row.psWho = nil, nil
	row:Refresh()
end

local function bindingClick(row, button)
	if combat() then return end
	if button == "RightButton" then
		if G.IsCapturing() then return G.StopCapture(nil) end
		row.psArmed, row.psWho, row.psSay = nil, nil, nil
		G.Unbind(row.psBinding)
		row:Refresh()
		return
	end
	if row.psArmed then
		local key = row.psArmed
		disarm(row)
		if not G.Bind(row.psBinding, key) then row.psSay = L["The game refused that key."] end
		row:Refresh()
		return
	end
	row.psWaiting, row.psSay = true, nil
	row:Refresh()
	G.Capture({
		chords = row.psChords,
		say = function(text)
			row.psSay = text
			row:Refresh()
		end,
		done = function(key)
			row.psWaiting, row.psSay = nil, nil
			if key then
				local who = G.WhoUses(row.psBinding, key)
				if who then
					row.psArmed, row.psWho = key, who
					local armed = key
					if C_Timer and C_Timer.After then
						ns.After(ARM_SECONDS, function() if row.psArmed == armed then disarm(row) end end)
					end
				elseif not G.Bind(row.psBinding, key) then
					row.psSay = L["The game refused that key."]
				end
			end
			row:Refresh()
			G.UpdateDriver()
		end,
	})
end


function G.BindingRow(parent, c)
	local row = W.InfoRow(parent, c.label, c.help)
	row.psBinding = c.action
	row.psChords = G.ChordAllowed(c.action)
	ns.Theme.Font(row.Value, "small")
	row.Keys = G.Glyph(row)
	row.Keys:SetPoint("RIGHT", row, "RIGHT", -12, 0)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:SetScript("OnClick", bindingClick)
	row.Refresh = refreshRow
	bindingRows[row] = true
	row:Refresh()
	return row
end

local function refreshRows()
	for row in pairs(bindingRows) do row:Refresh() end
end
ns.On("GAMEPAD_BINDINGS_CHANGED", refreshRows)
ns.On("GAMEPAD_CHANGED", refreshRows)
ns.RegisterEvent("UPDATE_BINDINGS", refreshRows)
ns.On("SETTING_CHANGED", function(path)
	if path == "gamepad.glyphs" or path == "gamepad" or path == "" then refreshRows() end
end)
