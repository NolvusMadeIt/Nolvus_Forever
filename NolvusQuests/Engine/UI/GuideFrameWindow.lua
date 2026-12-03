


local ADDON, ns = (...), NolvusQuests
ns.UI.GuideFrame.Part(function(GF)
	local UI, Theme, W, Anim, L, floor, max, min = ns.UI, ns.Theme, ns.Widgets, ns.Anim, ns.L, math.floor, math.max, math.min
	local resetModel, anchorSkip = GF.ResetModel, GF.AnchorSkip


	local F, nav, grip
	GF.Bind(function(p, m)
		F, nav, grip = p.F, p.nav, p.grip
	end)
	local inCombat = false
	local inInstance, openInside = false, false
	local shownOnEntry = false





	local function targetAlpha()
		local a = ns.Get("ui.opacity") or 1
		if inCombat and ns.Get("ui.combat") == "fade" then a = a * GF.Num("combatAlpha") end

		if not GF.IsHovering() then a = a * GF.Num("idleAlpha") end
		return a
	end





	local function hiddenInside()
		return inInstance and not openInside and ns.Get("ui.instance") == "hide"
	end





	function GF.RulesHide()
		return (inCombat and ns.Get("ui.combat") == "hide") or hiddenInside() or GF.OnTaxi()
	end
	function GF.OnTaxi()
		return ns.Get("guideWindow.hideTaxi") and UnitOnTaxi and UnitOnTaxi("player") and true or false
	end



	function GF.ApplyVisibility()
		ns.SetGuideAwayInside(hiddenInside() and ns.Get("ui.shown"))
		ns.Fire("GUIDE_VISIBILITY")
		if not F then return end
		local show = ns.Get("ui.shown") and not GF.RulesHide() and not ns.PauseHides("window")
		F:SetShown(show and true or false)
	end






	function GF.ToggleInside()
		if not (inInstance and shownOnEntry and ns.Get("ui.instance") == "hide" and ns.Get("ui.shown")) then return false end
		openInside = not openInside
		GF.ApplyVisibility()
		return true
	end

	function GF.ApplyAlpha(animate)
		if not F then return end
		if animate then
			Anim.To(F, "alpha", F:GetAlpha(), targetAlpha(), Anim.SLOW, "out")
		else
			Anim.Stop(F, "alpha")
			F:SetAlpha(targetAlpha())
		end
	end




	local function pinCorner()
		if ns.Get("ui.growUp") then return "BOTTOMLEFT", F:GetBottom() end
		return "TOPLEFT", F:GetTop()
	end

	function GF.ApplyPosition()
		if not F then return end
		local pos = ns.Get("ui.pos")
		F:ClearAllPoints()
		if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then
			F:SetPoint(ns.Get("ui.growUp") and "BOTTOMLEFT" or "TOPLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
		elseif ns.Get("ui.growUp") then
			F:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -64, 240)
		else
			F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -64, -240)
		end
	end



	function GF.SavePosition()
		if not F then return end
		local l = F:GetLeft()
		local _, y = pinCorner()
		if l and y then ns.Set("ui.pos", { l, y }) end
	end

	function GF.ApplyLock()
		if not F then return end
		grip:SetShown(not ns.Get("ui.locked"))
	end

	function GF.ApplyWidth()
		if not F then return end
		local w = ns.Get("ui.width") or 340
		F:SetWidth(min(UI.MAX_WIDTH, max(UI.MIN_WIDTH, w)))
		GF.Layout()
	end

	function GF.ApplyCompact()
		if not F then return end
		GF.Render()
		GF.Layout()
	end








	local function scaleSetting()
		return min(UI.MAX_SCALE, max(UI.MIN_SCALE, tonumber(ns.Get("ui.scale")) or 1))
	end
	GF.ScaleSetting = scaleSetting

	function GF.ApplyScale()
		local new = scaleSetting()
		local old = GF.scale or F:GetScale()
		if old == new then return end
		local l = F:GetLeft()
		local corner, y = pinCorner()
		F:SetScale(new)
		GF.scale = new
		if l and y and type(ns.Get("ui.pos")) == "table" then
			F:ClearAllPoints()
			F:SetPoint(corner, UIParent, "BOTTOMLEFT", l * old / new, y * old / new)
			ns.Set("ui.pos", { l * old / new, y * old / new })
		end
		Theme.Refresh()
	end

	local APPLY = {

		["ui.shown"] = function()




			if ns.Get("ui.shown") and ns.IsLoggedIn() and ns.PauseHides("window") then ns.SetPaused(false, "window") end
			if inInstance and ns.Get("ui.shown") then openInside = true end
			GF.ApplyVisibility()
		end,
		["ui.instance"] = function() GF.ApplyVisibility() end,
		["ui.scale"] = function() GF.ApplyScale() end,
		["ui.opacity"] = function() GF.ApplyAlpha(false) end,
		["ui.bgOpacity"] = function() GF.ApplyStyle() end,
		["ui.style"] = function() GF.ApplyStyle() end,
		["ui.barShown"] = function() GF.ApplyStyle() end,
		["ui.backing"] = function() GF.ApplyStyle() end,
		["ui.locked"] = function() GF.ApplyLock() end,
		["ui.compact"] = function() GF.ApplyCompact() end,
		["ui.width"] = function() GF.ApplyWidth() end,

		["ui.pos"] = function() GF.ApplyPosition(); if ns.Get("ui.growUp") or ns.Get("ui.heightMode") == "auto" then GF.Layout() end end,

		["ui.growUp"] = function() GF.SavePosition(); GF.Layout() end,
		["ui.barsBottom"] = function() GF.Layout() end,
		["ui.upcoming"] = function() GF.Render() end,
		["ui.upcomingOpen"] = function() GF.Render() end,
		["ui.showNotes"] = function() GF.Render() end,
		["ui.notesOpen"] = function() GF.SetTipOpen(ns.Get("ui.notesOpen") and true or false); GF.Render() end,
		["ui.newInForever"] = function() GF.Render() end,

		["toasts.classcard.mode"] = function() GF.Render() end,

		["ui.maxHeight"] = function() if ns.Get("ui.heightMode") == "auto" then ns.Set("ui.heightMode", "fixed") else GF.Layout() end end,
		["ui.heightMode"] = function() GF.Layout() end,
		["ui.footAt"] = function() GF.Layout() end,

		["ui.wholeStep"] = function() resetModel(); GF.Render() end,
		["ui.combat"] = function() GF.ApplyVisibility(); GF.ApplyAlpha(false) end,
		["ui.font"] = function() GF.Layout() end,
		["nav.nearbyButton"] = function()
			GF.ApplyHeader()
			GF.Layout()
		end,
	}




	function GF.ApplyHeader()
		nav.Lookup:SetShown(GF.On("lookupButton"))
		nav.Nearby:SetShown(ns.Get("nav.nearbyButton") ~= false)
		nav.Settings:SetShown(GF.On("settingsButton"))
		nav.QuickSettings:SetShown(UI.QuickSettings ~= nil and GF.On("quickSettingsButton"))
		nav.HandIn:SetShown(GF.On("handInButton"))
		nav.ChooseGuide:SetShown(GF.On("chooseGuideButton"))
		anchorSkip()
	end



	local function applyAll()
		GF.ApplySkin()
		if GF.live then
			GF.scale = scaleSetting()
			F:SetScale(GF.scale)
			GF.ApplyPosition()
		end
		GF.ApplyLock()
		GF.ApplyHeader()
		GF.ApplyWidth()
		GF.ApplyAlpha(false)
		GF.ApplyStyle()
		GF.ApplyCompact()
		if GF.live then GF.ApplyVisibility() end
	end




	function GF.Draw()
		GF.UpdateXP()
		applyAll()
		GF.MouseOff()
	end




	function GF.MouseOff()
		local function off(f)
			f:EnableMouse(false)
			f:EnableMouseWheel(false)
			for _, c in ipairs({ f:GetChildren() }) do off(c) end
		end
		for _, c in ipairs({ F:GetChildren() }) do off(c) end
	end





	local savePosition = GF.SavePosition


	local function dragStop()
		savePosition()

		if UI.ClassToast and UI.ClassToast.Place then UI.ClassToast.Place(false) end
	end

	local function resizeUpdate(self)
		local x = GetCursorPosition() / F:GetEffectiveScale()
		local w = min(UI.MAX_WIDTH, max(UI.MIN_WIDTH, floor(self.psStartW + (x - self.psStartX) + 0.5)))


		local SL = UI.StepList
		local h = self.psStartH
		if h and SL and SL.open then
			local y = select(2, GetCursorPosition()) / F:GetEffectiveScale()
			local dy = ns.Get("ui.growUp") and y - self.psStartY or self.psStartY - y
			h = max(120, floor(h + dy + 0.5))
		else
			h = nil




			local mode = ns.Get("ui.heightMode")
			local y = select(2, GetCursorPosition()) / F:GetEffectiveScale()
			local dy = (self.psStartY - y) * (ns.Get("ui.growUp") and -1 or 1)
			if (mode == "fixed" or mode == "auto") and self.psStartCap and (self.psSized or math.abs(dy) >= 3) then
				self.psSized = true

				local screen = UIParent:GetHeight() * Theme.PixelsPerUnit(UIParent)
				local px = floor((self.psStartCap + dy) * Theme.PixelsPerUnit(F) + 0.5)
				local share = min(1, max(0.3, px / screen))
				if mode == "auto" then ns.Set("ui.heightMode", "fixed") end
				if share ~= GF.dragShare then
					GF.dragShare = share
					GF.Layout()
				end
				GF.ShowLimit(true)
			end
		end
		if w ~= floor(F:GetWidth() + 0.5) or (h and h ~= SL.height) then
			F:SetWidth(w)
			if h then SL.height = h end
			GF.Layout()
		end
	end

	local function resizeStart(self)
		if ns.Get("ui.locked") then return end

		local l = F:GetLeft()
		local corner, y = pinCorner()
		if l and y then
			F:ClearAllPoints()
			F:SetPoint(corner, UIParent, "BOTTOMLEFT", l, y)
		end
		self.psStartX = GetCursorPosition() / F:GetEffectiveScale()
		self.psStartW = F:GetWidth()
		local SL = UI.StepList
		self.psStartH = SL and SL.open and (SL.height or F:GetHeight()) or nil
		self.psStartY = select(2, GetCursorPosition()) / F:GetEffectiveScale()
		self.psStartCap = GF.CapHeight and GF.CapHeight() or nil
		self.psSized = false
		self:SetScript("OnUpdate", ns.Safe(resizeUpdate))
	end

	local function resizeStop(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		GF.ShowLimit(false)
		local share = GF.dragShare
		GF.dragShare = nil
		if share then ns.Set("ui.maxHeight", share) end
		ns.Set("ui.width", floor(F:GetWidth() + 0.5))
		local SL = UI.StepList
		if self.psStartH and SL and SL.open and SL.height then ns.Set("ui.stepListHeight", SL.height) end
		self.psStartH = nil
		savePosition()
	end


	local function combatNow()
		local C = ns.Compat
		if C and C.InCombat then
			local ok, v = pcall(C.InCombat)
			if ok then return v and true or false end
		end
		return InCombatLockdown and InCombatLockdown() and true or false
	end

	if GF.live then
		ns.OnLogin(function()
			inCombat = combatNow()
			applyAll()
			GF.Render()
		end)



		local LIVE = { ["guideWindow.bgOpacity"] = true, ["guideWindow.bgColor"] = true }
		ns.On("SETTING_CHANGED", function(path)
			if not F then return end
			if ns.SettingLive() then
				if LIVE[path] then return GF.ApplyGround() end
				if Theme.LivePaints(path) then return end
			end
			local fn = APPLY[path]
			if fn then
				fn()
			elseif path == "" or path == "ui" then



				applyAll()
				GF.SetTipOpen(ns.Get("ui.notesOpen") and true or false)
				resetModel()
				if path == "" then GF.ApplyLook() end
				GF.Render()
			elseif path == "guideWindow" then
				GF.ApplyLook()
			elseif type(path) == "string" and path:sub(1, 12) == "guideWindow." then
				GF.ApplyLook(path:sub(13))
			end
		end)
		ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
			inCombat = true
			W.HideMenu()
			GF.ApplyVisibility()
			GF.ApplyAlpha(true)
		end)
		ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
			inCombat = false
			GF.ApplyVisibility()
			GF.ApplyAlpha(true)

			if ns.Timed and ns.IsLoggedIn() then GF.HereChanged() end
		end)
	end

	local INSTANCE_KINDS = { party = true, raid = true, pvp = true, arena = true }
	local function instanceNow()
		local C = ns.Compat
		if not (C and C.IsInInstance) then return false end
		local ok, inside, kind = pcall(C.IsInInstance)
		return (ok and inside and INSTANCE_KINDS[kind]) and true or false
	end





	function GF.HowToShow()
		local button = ns.Get("maps.minimapButton")
		local key = GetBindingKey and GetBindingKey("NOLVUSQUESTS_TOGGLE")
		if key == "" then key = nil end
		local named = key and GetBindingText and GetBindingText(key)
		if type(named) == "string" and named ~= "" then key = named end
		if button and key then return L["Press %s, or right-click the minimap button and pick Guide window, to show it."]:format(key) end
		if button then return L["Right-click the minimap button and pick Guide window to show it."] end
		if ns.GamepadUI() then
			if key then return L["Press %s to show it."]:format(key) end
			return L["Turn on the minimap button or bind a key to show it."]
		end
		if key then return L["Press %s or type /nolvusquests to show it."]:format(key) end
		return L["Type /nolvusquests to show it."]
	end








	local function hintHiddenOnce()
		local db = ns.DB()
		if db.instanceHint or ns.Hidden() or ns.Paused() then return end
		db.instanceHint = true
		db.instanceHideTold = nil
		local howTo = GF.HowToShow()
		local alerts = ns.Nav and ns.Nav.alerts
		if alerts and alerts.ShowNotice then alerts.ShowNotice(L["Nolvus is hidden here"], howTo, 12) end
		ns.Print(L["The guide window hides in dungeons and battlegrounds. %s Change it in Settings > Guide window."]:format(howTo))
	end


	if GF.live then
		ns.On("GUIDE_SHOWN", function(shown)
			local alerts = ns.Nav and ns.Nav.alerts
			if shown and alerts and alerts.HideNotice then alerts.HideNotice() end
		end)
	end



	local function checkInstance()
		local now = instanceNow()
		local entered = now and not inInstance
		if now ~= inInstance then
			openInside = false
			shownOnEntry = ns.Get("ui.shown") and true or false
		end
		inInstance = now
		GF.ApplyVisibility()
		if entered and hiddenInside() and ns.Get("ui.shown") then hintHiddenOnce() end
	end
	if GF.live then
		ns.RegisterEvent("PLAYER_ENTERING_WORLD", checkInstance)
		ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", checkInstance)

		ns.On("NOLVUSQUESTS_PAUSED", function() GF.ApplyVisibility() end)
	end



	GF.WINDOW_SIZE_KEYS = { "ui.width", "ui.scale", "ui.maxHeight" }
	function GF.SizeChanged()
		for _, path in ipairs(GF.WINDOW_SIZE_KEYS) do
			if ns.GetStored(path) ~= nil then return true end
		end
		return false
	end
	function GF.ResetSize()
		ns.Batch(function()
			for _, path in ipairs(GF.WINDOW_SIZE_KEYS) do ns.Set(path, ns.GetDefault(path)) end
		end)
	end

	GF.ApplyAll = applyAll
	GF.DragStop, GF.ResizeStart, GF.ResizeStop = dragStop, resizeStart, resizeStop


	function GF.InCombat() return inCombat end
end)
